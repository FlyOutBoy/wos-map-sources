"""Execute the actual selected-unit UI callbacks with native mocks, not the game engine."""
from collections import defaultdict
from types import SimpleNamespace
import unittest
from test_wos_ui import ROOT, load_source

SYSTEMS = (ROOT / 'triggers/Systems/Systems2.j').read_text(encoding='utf-8-sig')
SELECTION_FUNCTIONS = SYSTEMS.split('    private function GearSelectionRemove', 1)[1].split(
    '    function StopSpellUnit ', 1)[0]
SELECTION_SOURCE = '    private function GearSelectionRemove' + SELECTION_FUNCTIONS

class Selection(unittest.TestCase):
 def setUp(self):
  self.vm=load_source('DefaultArmorChangeStable_Copy.j', SELECTION_SOURCE);self.pid=0;self.unit=None;self.local=0;self.render=[]
  self.event = None
  self.vm.g['UNITSTAT_LayoutGold']=lambda:None
  self.vm.g.update({'GearSelectionCount':0,'GearSelectionFree':0,'bj_MAX_PLAYER_SLOTS':4,'PLAYER_SLOT_STATE_PLAYING':'playing','MAP_CONTROL_USER':'human','UNIT_TYPE_DEAD':'dead','Player':lambda i:i,'GetPlayerId':lambda p:p,'GetTriggerPlayer':lambda:self.pid,'GetTriggerUnit':lambda:self.unit,'GetUnitTypeId':lambda u:u.type if u else 0,'IsUnitSelected':lambda u,p:p in u.selected,'IsUnitHidden':lambda u:u.hidden,'IsUnitType':lambda u,t:u.dead if t=='dead' else False,'GetWidgetLife':lambda u:u.life,'GetPlayerSlotState':lambda p:'playing','GetPlayerController':lambda p:'human','GetLocalPlayer':lambda:self.local,'UNITSTAT_Render':lambda u,p:self.render.append((u,p)),'WUI_CacheGroupButtons':lambda:None,'WUI_PlaceGroupButtons':lambda:None})
  self.vm.g.update(GetTriggerEventId=lambda: self.event, EVENT_PLAYER_UNIT_DESELECTED='deselect',
                   Hero=defaultdict(lambda: None), TestMode=False, TestUnit=None, TestAllyUnit=None,
                   GearSelectionHead=defaultdict(int), GearSelectionNext=defaultdict(int),
                   GearSelectionUnit=defaultdict(lambda: None))
 def u(self,name):return SimpleNamespace(name=name,type=1,selected=set(),hidden=False,dead=False,life=100.)
 # own=True: the event is processed on the selecting player's own client (16.11: the pick list
 # is local-only, each client keeps only its own player's list); own=False: observed by self.local.
 def _event(self,p,u,fn,own):
  saved=self.local
  if own:self.local=p
  self.pid=p;self.unit=u
  self.event = 'deselect' if fn == 'UNITSTAT_OnDeselectVoice' else 'select'
  self.vm.run('GearSelectionChanged')
  self.vm.run(fn)
  self.local=saved
 def select(self,p,u,own=True):u.selected.add(p);self._event(p,u,'UNITSTAT_OnSelectVoice',own)
 def deselect(self,p,u,own=True):u.selected.discard(p);self._event(p,u,'UNITSTAT_OnDeselectVoice',own)
 def resolve(self,p):return self.vm.run('UNITSTAT_ResolvePicked',(p,))
 def test_portrait_camera_follows_selected_ally_enemy_and_not_own_hero(self):
  centers=[]
  self.vm.g.update(UNITSTAT_VoiceOn={0:False},UNITSTAT_Hover=-1,GetUnitX=lambda u:u.x,GetUnitY=lambda u:u.y,
    PanCameraToTimed=lambda *a:centers.append(a),BlzFrameSetVisible=lambda *_:None,
    WUI_ResetClickedButtonFocus=lambda:None,UNITSTAT_PortraitTip='portrait',UNITSTAT_Tooltip='tip')
  for name,x,y in [('own',10,20),('ally',300,400),('enemy',-200,800)]:
   u=self.u(name);u.x=x;u.y=y;self.select(0,u);self.vm.run('UNITSTAT_OnPortraitClick')
   self.assertEqual((x,y,.15),centers[-1])
   self.deselect(0,u)
  self.vm.run('UNITSTAT_OnPortraitClick');self.assertEqual(3,len(centers))
  self.local=1;u=self.u('other-client');u.x=1;u.y=2;self.select(0,u)
  self.vm.run('UNITSTAT_OnPortraitClick');self.assertEqual(3,len(centers))
 def test_changed_local_hero_repins_portrait_but_held_selection_does_not(self):
  calls=[];self.vm.g['WUI_PinNativePortrait']=lambda:calls.append(self.local)
  erza,kirito=self.u('erza'),self.u('kirito')
  self.select(0,erza);self.assertEqual([0],calls)
  self.select(0,kirito);self.assertEqual([0,0],calls)
  for _ in range(20):self.select(0,kirito)
  self.assertEqual([0,0],calls)
  self.deselect(0,kirito);self.assertEqual([0,0,0],calls)
  self.select(1,self.u('foreign'),own=False);self.assertEqual([0,0,0],calls)
 def test_foreign_selection_events_do_not_touch_this_clients_pick_list(self):
  # Desync hardening 16.11: another player's (multi-)selection never mutates shared state here.
  a=self.u('a');self.select(0,a)
  count,free=self.vm.g['GearSelectionCount'],self.vm.g['GearSelectionFree']
  illusions=[self.u('illusion%d'%k) for k in range(3)]
  for x in illusions:self.select(1,x,own=False)
  for x in illusions:self.deselect(1,x,own=False)
  self.assertEqual((count,free),(self.vm.g['GearSelectionCount'],self.vm.g['GearSelectionFree']))
  self.assertIs(self.vm.g['UNITSTAT_VoiceUnit'][1],None)
  self.assertIs(self.resolve(0),a)
 def test_timer_never_reads_another_players_selection(self):
  seen=[];self.vm.g['IsUnitSelected']=lambda u,p:seen.append(p) or True
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(1,b)
  self.local=0;self.vm.run('UNITSTAT_Update')
  self.assertEqual(set(seen),{0})
 def test_independent_two_players(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(1,b)
  self.assertIs(self.resolve(0),a);self.assertIs(self.resolve(1),b)
  self.deselect(1,b);self.assertIs(self.resolve(0),a);self.assertIsNone(self.resolve(1))
 def test_multi_fallback_and_voice_original(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(0,b);self.deselect(0,b)
  self.assertIs(self.resolve(0),a);self.assertIsNone(self.vm.g['UNITSTAT_VoiceUnit'][0])
 def test_deselect_other_does_not_clear_picked(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(0,b);self.deselect(0,a)
  self.assertIs(self.resolve(0),b);self.assertIs(self.vm.g['UNITSTAT_VoiceUnit'][0],b)
 def test_duplicate_select_no_duplicate_record(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(0,b);self.select(0,a)
  self.assertEqual(self.vm.g['GearSelectionCount'],2);self.assertIs(self.resolve(0),a)
  self.deselect(0,a);self.assertIs(self.resolve(0),b)
 def test_held_f1_does_not_invalidate_hud_or_change_stat_timer(self):
  self.vm.g.update(WUI_ShopRenderSerial=0,UNITSTAT_StatsTicks=3)
  u=self.u('hero');self.select(0,u);revision=self.vm.g['WUI_ShopRenderSerial']
  for _ in range(1000):self.select(0,u)
  self.assertEqual(1,self.vm.g['GearSelectionCount'])
  self.assertEqual(revision,self.vm.g['WUI_ShopRenderSerial'])
  self.assertEqual(3,self.vm.g['UNITSTAT_StatsTicks'])
  self.assertIs(self.vm.g['UNITSTAT_Picked'][0],u)
 def test_removed_without_deselected_prunes_and_reuses(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);a.type=0
  self.assertIsNone(self.resolve(0));self.select(1,b)
  self.assertEqual(self.vm.g['GearSelectionCount'],1);self.assertIs(self.resolve(1),b)
 def test_hidden_dead_and_unreported_deselection(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(0,b)
  b.hidden=True;self.assertIs(self.resolve(0),a)
  b.hidden=False;b.dead=True;self.assertIs(self.resolve(0),a)
  b.dead=False;b.life=.4;self.assertIs(self.resolve(0),a)
  b.life=100.;b.selected.clear();self.assertIs(self.resolve(0),a)
  a.selected.clear();self.assertIsNone(self.resolve(0))
 def test_timer_only_renders_matching_player_and_null(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);self.select(1,b)
  for local,u in [(0,a),(1,b),(2,None)]:
   self.local=local;self.render=[];self.vm.run('UNITSTAT_Update');self.assertEqual(self.render,[(u,local)])
 def test_local_delivery_uses_only_ui_state(self):
  a=self.u('a');self.select(0,a);self.local=1
  self.vm.run('UNITSTAT_Update');self.assertEqual(self.render,[(None,1)])
 def test_starrk_and_natsu_click_each_other_and_read_a_shared_attack_speed_snapshot(self):
  starrk, natsu = self.u('Starrk'), self.u('Natsu')
  starrk.owner, natsu.owner = 0, 1
  starrk.type, natsu.type = 'H01X', 'H001'
  starrk.inventory = ('I00O', 'I024', 'I08B', 'I087', 'I04E', 'I040')
  natsu.inventory = ('I079', 'I01V', 'I087', 'I051', 'I044', 'I01L')
  for viewer, enemy in ((0, natsu), (1, starrk)):
   client = Selection()
   client.setUp()
   client.local = viewer
   scans = []
   client.vm.g.update(
    Hero={0: starrk, 1: natsu}, GetOwningPlayer=lambda hero: hero.owner,
    GetAS=lambda hero: scans.append(hero.type) or (1.5 if hero is starrk else 1.8),
    WUI_AutoSelectHero={0: True, 1: True},
    ClearSelection=lambda: self.fail('selection handler issued a selection order'),
    SelectUnit=lambda *_: self.fail('selection handler issued a selection order'))
   client.select(0, natsu, own=False)
   client.select(1, starrk, own=False)
   self.assertEqual([], scans)
   self.assertIs(client.resolve(viewer), enemy)
   self.assertIsNone(client.resolve(1-viewer))
   client.vm.run('UNITSTAT_SampleAttackSpeed')
   self.assertEqual(['H01X', 'H001'], scans)
   self.assertEqual(1.5 if enemy is starrk else 1.8,
                    client.vm.run('UNITSTAT_ReadAttackSpeed', (enemy,)))
   self.assertEqual(['H01X', 'H001'], scans)
 def test_three_modes_local_geometry_only(self):
  shifts=[];glyphs=[]
  self.vm.g.update({'WUI_HudMode':2,'WUI_HudShift':0.,'WUI_HudLeft':0.,'WUI_SetHud':lambda shift,left:shifts.append((shift,left)),'WUI_SetToggleGlyph':lambda frame,glyph:glyphs.append(glyph),'WUI_Place':lambda *_:None,'BlzFrameSetEnable':lambda *_:None,'BlzFrameSetSize':lambda *_:None,'BlzFrameSetVisible':lambda *_:None,'I2S':str})
  self.pid=1;self.local=0;self.vm.run('UNITSTAT_OnModeClick');self.assertEqual(self.vm.g['WUI_HudMode'],2);self.assertEqual(shifts,[(0.,0.)]);self.assertEqual(self.vm.g['WUI_HudModeOf'][1],3)
  self.local=1
  modes=[]
  for _ in range(3):self.vm.run('UNITSTAT_OnModeClick');modes.append(self.vm.g['WUI_HudMode'])
  self.assertEqual(modes,[1,2,3]);self.assertEqual(len(shifts),4);self.assertEqual(len(glyphs),4)


if __name__ == '__main__':
 unittest.main()
