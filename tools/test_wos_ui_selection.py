"""Execute the actual selected-unit UI callbacks with native mocks, not the game engine."""
from types import SimpleNamespace
import unittest
from test_wos_ui import load_source

class Selection(unittest.TestCase):
 def setUp(self):
  self.vm=load_source('DefaultArmorChangeStable_Copy.j');self.pid=0;self.unit=None;self.local=0;self.render=[]
  self.vm.g['UNITSTAT_LayoutGold']=lambda:None
  self.vm.g.update({'UNITSTAT_PickCount':0,'UNITSTAT_PickFree':0,'bj_MAX_PLAYER_SLOTS':4,'PLAYER_SLOT_STATE_PLAYING':'playing','MAP_CONTROL_USER':'human','UNIT_TYPE_DEAD':'dead','Player':lambda i:i,'GetPlayerId':lambda p:p,'GetTriggerPlayer':lambda:self.pid,'GetTriggerUnit':lambda:self.unit,'GetUnitTypeId':lambda u:u.type if u else 0,'IsUnitSelected':lambda u,p:p in u.selected,'IsUnitHidden':lambda u:u.hidden,'IsUnitType':lambda u,t:u.dead if t=='dead' else False,'GetWidgetLife':lambda u:u.life,'GetPlayerSlotState':lambda p:'playing','GetPlayerController':lambda p:'human','GetLocalPlayer':lambda:self.local,'UNITSTAT_Render':lambda u,p:self.render.append((u,p)),'WUI_CacheGroupButtons':lambda:None,'WUI_PlaceGroupButtons':lambda:None})
 def u(self,name):return SimpleNamespace(name=name,type=1,selected=set(),hidden=False,dead=False,life=100.)
 # own=True: the event is processed on the selecting player's own client (16.11: the pick list
 # is local-only, each client keeps only its own player's list); own=False: observed by self.local.
 def _event(self,p,u,fn,own):
  saved=self.local
  if own:self.local=p
  self.pid=p;self.unit=u;self.vm.run(fn);self.local=saved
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
  count,free=self.vm.g['UNITSTAT_PickCount'],self.vm.g['UNITSTAT_PickFree']
  illusions=[self.u('illusion%d'%k) for k in range(3)]
  for x in illusions:self.select(1,x,own=False)
  for x in illusions:self.deselect(1,x,own=False)
  self.assertEqual((count,free),(self.vm.g['UNITSTAT_PickCount'],self.vm.g['UNITSTAT_PickFree']))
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
  self.assertEqual(self.vm.g['UNITSTAT_PickCount'],2);self.assertIs(self.resolve(0),a)
  self.deselect(0,a);self.assertIs(self.resolve(0),b)
 def test_held_f1_does_not_invalidate_hud_or_change_stat_timer(self):
  self.vm.g.update(WUI_ShopRenderSerial=0,UNITSTAT_StatsTicks=3)
  u=self.u('hero');self.select(0,u);revision=self.vm.g['WUI_ShopRenderSerial']
  for _ in range(1000):self.select(0,u)
  self.assertEqual(1,self.vm.g['UNITSTAT_PickCount'])
  self.assertEqual(revision,self.vm.g['WUI_ShopRenderSerial'])
  self.assertEqual(3,self.vm.g['UNITSTAT_StatsTicks'])
  self.assertIs(self.vm.g['UNITSTAT_Picked'][0],u)
 def test_removed_without_deselected_prunes_and_reuses(self):
  a,b=self.u('a'),self.u('b');self.select(0,a);a.type=0
  self.assertIsNone(self.resolve(0));self.select(1,b)
  self.assertEqual(self.vm.g['UNITSTAT_PickCount'],1);self.assertIs(self.resolve(1),b)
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
