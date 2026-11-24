"""Native candidates use validated trees; restore/menu paths use cached frames."""
import unittest,re
from pathlib import Path
import test_wos_ui as ui
import test_wos_ui_multiplayer as multi
ROOT=Path(__file__).resolve().parents[1]
class TopInput(unittest.TestCase):
 def test_no_clock_listener_experiment_remains(self):
  source=(ROOT/'triggers/WOS_Start/WOSUI.j').read_text(encoding='utf-8-sig')
  self.assertNotIn('WUI_ClockListener', source)
  self.assertNotIn('WUI_CacheClockListener', source)
  self.assertNotIn('WUI_TEST_CLOCK_TOOLTIP', source)
 def test_restore_and_hide_ui_do_not_lookup_or_show_blockers(self):
  helper=multi.MultiplayerFrames();helper._testMethodName='runTest'
  for pid in [0,1]:
   f,_,v=helper.client(pid);g=f.vm.g
   g['BlzFrameGetName']=lambda *_:self.fail('Runtime name lookup')
   for name in ['WUI_ShowNativeMenu','WUI_RestoreCompactNative']:f.vm.run(name,(pid,))
   f.vm.run('WUI_ShowTopControls',(False,));f.vm.run('WUI_ShowTopControls',(True,))
   self.assertTrue(v[g['WUI_SystemBar']])
 def test_folded_menu_style_matches_hide_text_button_without_creating_again(self):
  helper=multi.MultiplayerFrames();helper._testMethodName='runTest';f,_,v=helper.client(0);g=f.vm.g
  f.vm.run('WUI_ShowTopControls',(False,));self.assertTrue(v[g['WUI_MenuBack']]);self.assertTrue(v[g['WUI_MenuCompactStyle']]);self.assertFalse(v[g['WUI_MenuIcon']])
  self.assertIn(('BlzFrameSetScale',(g['WUI_MenuLabel'],g['WUI_TOP_ROW_TEXT'])),f.calls)
  self.assertIn(('BlzFrameSetTexture',(g['WUI_MenuBack'],g['WUI_FILL_SELECTED'],0,True)),f.calls)
  f.vm.run('WUI_ShowTopControls',(True,));self.assertFalse(v[g['WUI_MenuBack']]);self.assertFalse(v[g['WUI_MenuCompactStyle']]);self.assertTrue(v[g['WUI_MenuIcon']])
 def test_exclusive_window_transitions_respect_hidden_music_button(self):
  for hidden in (False,True):
   for local in (0,1):
    vm=ui.load_source('WOSUI.j');visible={'music':False}
    vm.g.update(GetLocalPlayer=lambda:local,BlzFrameSetVisible=lambda f,v:visible.update({f:v}),WUI_TopVisible=not hidden)
    vm.g['WUI_WindowPart'][4]='player';vm.g['WUI_WindowPart'][8]='music'
    for kind in (1,-1,0,3):
     vm.run('WUI_EnterExclusiveWindow',(kind,0))
     self.assertEqual(local==0 and not hidden,visible['music'])
 def test_closing_music_player_does_not_restore_hidden_top_button(self):
  from test_crocodile import JassState
  text=(ROOT/'triggers/WOS_Start/MusicPlayer.j').read_text(encoding='utf-8-sig')
  body=re.search(r'private function LMP_SetVisible takes.*?endfunction',text,re.S)[0]
  for hidden in (False,True):
   vm=JassState(body);visible={}
   vm.g.update(lmpVisible={},GetPlayerId=lambda p:p,GetLocalPlayer=lambda:0,
    lmpPanel='panel',lmpSeek='seek',lmpSeekBlocker='blocker',lmpVolumeSlider='slider',lmpOpenButton='music',
    WUI_TopShown=lambda:not hidden,BlzFrameSetVisible=lambda f,v:visible.update({f:v}))
   vm.run('LMP_SetVisible',(0,False));self.assertEqual(not hidden,visible['music'])

if __name__=='__main__':unittest.main()
