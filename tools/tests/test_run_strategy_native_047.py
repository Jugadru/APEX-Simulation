import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from run_strategy_native_047 import plan,command,isolated_env,verify,sha256_file,execute
from compare_strategy_native_047 import InvalidReport
from types import SimpleNamespace

class NativeRunner(unittest.TestCase):
    def test_alternating_order(self):
        self.assertEqual(plan("control","compact",3,False),
            [(1,"control",False),(1,"compact",False),(2,"compact",False),(2,"control",False),(3,"control",False),(3,"compact",False)])
        for args in (("control","compact",2,False),("compact","control",3,False),("control","adaptive",13,False)):
            with self.assertRaises(InvalidReport): plan(*args)
    def test_isolated_paths_and_flags(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ,{"APEX_FAST_LAB":"1","GODOT_TEST_OVERRIDE":"bad"}):
            root=Path(tmp)
            env=isolated_env(root,"adaptive",True)
            self.assertNotIn("APEX_FAST_LAB",env)
            self.assertNotIn("GODOT_TEST_OVERRIDE",env)
            for key in ("XDG_DATA_HOME","XDG_CONFIG_HOME","XDG_CACHE_HOME","XDG_STATE_HOME"):
                self.assertEqual(Path(env[key]).parent,root)
                self.assertTrue(Path(env[key]).is_dir())
            self.assertEqual(env["APEX_STRATEGY_BENCH_PROFILE"],"1")
            self.assertEqual(env["APEX_STRATEGY_BENCH_VARIANT"],"adaptive")
            self.assertEqual(env["APEX_STRATEGY_BENCH_APPROVED"],"1")
            self.assertIn("vulkan",command(root/"godot",root))
            self.assertNotIn("--headless",command(root/"godot",root))
    def test_provenance(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);exe=root/"godot";exe.write_bytes(b"synthetic")
            exe.chmod(0o700);(root/"project.godot").touch()
            commit="a"*40; digest=sha256_file(exe)
            with patch("run_strategy_native_047.git",side_effect=[commit,""]):
                verify(root,exe,commit,digest)
            with patch("run_strategy_native_047.git",return_value="b"*40):
                with self.assertRaisesRegex(InvalidReport,"source commit mismatch"):
                    verify(root,exe,commit,digest)
            with patch("run_strategy_native_047.git",side_effect=[commit," M game"]):
                with self.assertRaisesRegex(InvalidReport,"worktree not clean"):
                    verify(root,exe,commit,digest)
            with patch("run_strategy_native_047.git",side_effect=[commit,""]):
                with self.assertRaisesRegex(InvalidReport,"binary digest mismatch"):
                    verify(root,exe,commit,"f"*64)
    def test_no_implicit_execution(self):
        with patch("run_strategy_native_047.sys.platform","linux"), patch("run_strategy_native_047.subprocess.run") as launch:
            with self.assertRaisesRegex(InvalidReport,"explicit idle"):
                execute(SimpleNamespace(approve_idle_hardware=False))
            launch.assert_not_called()

if __name__=="__main__":
    unittest.main()
