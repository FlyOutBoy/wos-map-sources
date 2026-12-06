"""Validate authored Ricardo MDX payloads and their Warcraft lifecycle data."""
from io import BytesIO
import re
import struct
import unittest
import math

import numpy as np
from PIL import Image

import build_ricardo_effects as effects
import mdx800
import mdx800_anim
from particle_opt import mdx as particle_mdx
from test_crocodile import JassState
from install_altair_test_assets import model_textures


class RicardoEffects(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.payloads = effects.files()

    def test_generation_is_deterministic(self):
        self.assertEqual(self.payloads, effects.files())

    def test_textures_preserve_rgba_and_fit_texture_budget(self):
        for name in effects.TEXTURES:
            original = effects.texture(name)
            decoded = Image.open(BytesIO(self.payloads[effects.PREFIX+name+'.tga'])).convert('RGBA')
            self.assertEqual((128, 128), decoded.size)
            self.assertEqual(original.tobytes(), decoded.tobytes())

    def test_mesh_skinning_and_material_texture_indices(self):
        for name, payload in self.payloads.items():
            if not name.endswith('.mdx'):
                continue
            with self.subTest(model=name):
                model = mdx800_anim.Model(payload)
                chunks = dict(model.chunks)
                geosets = mdx800_anim.parse_geosets(chunks[b'GEOS'])
                materials = []
                offset = 0
                while offset < len(chunks[b'MTLS']):
                    size = struct.unpack_from('<I', chunks[b'MTLS'], offset)[0]
                    self.assertGreaterEqual(size, 48)
                    materials.append(struct.unpack_from('<I', chunks[b'MTLS'], offset+32)[0])
                    offset += size
                self.assertEqual(offset, len(chunks[b'MTLS']))
                self.assertEqual(len(geosets), len(materials))
                count = len(effects.TEXTURES) + (1 if 'VendettaMark' in name or 'GoldImpact' in name else 0)  # + MARK/GOLD_TEXTURE
                self.assertTrue(all(index < count for index in materials))
                for texture in model_textures(payload):
                    self.assertIn(texture, self.payloads)
                for time in (0, 100, 450, 899, 1000, 1700, 2399, 3000, 3300):
                    start, end = (0, 900) if time<1000 else ((1000, 2400) if time<3000 else (3000, 3300))
                    world = model.world(time, start, end)
                    for geoset in geosets:
                        self.assertLess(int(geoset['tri'].max()), len(geoset[b'VRTX']))
                        self.assertTrue(np.isfinite(mdx800_anim.skin(geoset, world)).all())

    def test_bursts_end_and_charge_retains_a_visible_stand(self):
        for name, data in self.payloads.items():
            if not name.endswith('.mdx'):
                continue
            chunks = dict(mdx800.read_chunks(data))
            body = chunks[b'GEOA']
            looping = 'HairCharge' in name or 'VendettaMark' in name
            seqs = [chunks[b'SEQS'][i:i+80].rstrip(b'\0').decode() for i in range(0, len(chunks[b'SEQS']), 132)]
            # 2026-12-02: one-shot bursts have only 'Death' (0..900), played at once by DestroyEffect.
            self.assertEqual(['Birth', 'Stand', 'Death'] if looping else ['Death'], seqs)
            offset = 0
            peak = 0.
            while offset<len(body):
                size = struct.unpack_from('<I', body, offset)[0]
                alpha, _ = mdx800.Track.parse(body, offset+28)
                if looping:  # stays visible in Stand, fades out in Death
                    self.assertEqual(0., mdx800_anim.eval_track(alpha, 3300, 3000, 3300, (1.,))[0])
                    self.assertGreater(mdx800_anim.eval_track(alpha, 1700, 1000, 2400, (1.,))[0], 0.)
                else:  # visible inside Death, gone by its end
                    self.assertEqual(0., mdx800_anim.eval_track(alpha, 900, 0, 900, (1.,))[0])
                    peak = max(peak, max(mdx800_anim.eval_track(alpha, t, 0, 900, (1.,))[0] for t in range(0, 900, 20)))
                offset += size
            if not looping:
                self.assertGreater(peak, .5)

    def test_every_new_model_is_referenced_by_the_hero(self):
        source = (effects.ROOT/'test_map/heroes/Ricardo.j').read_text('utf8-sig')
        paths = {name.replace('\\\\', '\\') for name in re.findall(r'"([^"]+\.mdx)"', source)}
        models = {name for name in self.payloads if name.endswith('.mdx')}
        self.assertTrue(models.issubset(paths))

    def test_particle_lifetimes_texture_ids_and_pivots(self):
        for name, payload in self.payloads.items():
            if not name.endswith('.mdx'):
                continue
            chunks = dict(mdx800.read_chunks(payload))
            if b'PRE2' not in chunks:
                continue
            emitters = particle_mdx.pre2(chunks[b'PRE2'], 0, len(chunks[b'PRE2']), 800)
            for emitter in emitters:
                with self.subTest(model=name, emitter=emitter['name']):
                    self.assertLess(emitter['tex'], len(effects.TEXTURES))
                    self.assertGreater(emitter['life'], 0.)
                    node, _ = mdx800.Node.parse(chunks[b'PRE2'], emitter['start']+4)
                    self.assertLess(node.oid, len(chunks[b'PIVT'])//12)
                    emission = emitter['anim']['KP2E']
                    if 'HairCharge' not in name:
                        self.assertGreater(emission[0][1], 0.)
                        self.assertTrue(all(value == 0. for time, value, _ in emission if time >= 100))
                    self.assertEqual(0., emission[-1][1])

    def test_sweeps_follow_attack_direction_and_charges_follow_world_position(self):
        source = (effects.ROOT/'test_map/heroes/Ricardo.j').read_text('utf8-sig')
        vm = JassState(source)
        caster, target = vm.unit(), vm.unit()
        caster.x, caster.y = 120., -80.
        target.x, target.y = 120., 200.
        spawns, positions, rotations = [], [], []
        vm.g.update(GAngle=lambda a,b: math.atan2(b.y-a.y,b.x-a.x),
                    Cos=math.cos, Sin=math.sin, bj_RADTODEG=180/math.pi, bj_DEGTORAD=math.pi/180,
                    RicardoWorldFx=lambda *args: spawns.append(args) or 'fx',
                    MyRemoveEff=lambda *_: None,
                    GetUnitX=lambda u:u.x, GetUnitY=lambda u:u.y,
                    BlzGetUnitZ=lambda _:37., GetUnitFacing=lambda _:90.,
                    BlzSetSpecialEffectPosition=lambda *args:positions.append(args),
                    BlzSetSpecialEffectYaw=lambda *args:rotations.append(args))
        vm.run('RicardoSweep',(caster,target,'sweep.mdx',1.1,75.))
        self.assertAlmostEqual(120., spawns[0][1])
        self.assertAlmostEqual(-20., spawns[0][2])
        self.assertAlmostEqual(90., spawns[0][3])
        self.assertEqual((1.4,1.1,75.), spawns[0][4:])
        vm.run('RicardoFollowFx',('fx',caster))
        self.assertEqual([('fx',120.,-80.,37.)],positions)
        self.assertAlmostEqual(math.pi/2,rotations[0][1])


if __name__ == '__main__':
    unittest.main()
