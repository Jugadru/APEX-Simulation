import os
import subprocess
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from run_strategy_native_047 import plan,command,isolated_env,verify,sha256_file,execute,generated_uids,mango_summary,mango_config
from compare_strategy_native_047 import InvalidReport
from types import SimpleNamespace
from analyze_renderdoc_047 import summarize_actions, execute as execute_renderdoc
from run_renderer_nvidia_047 import parse_query, summarize, PHASES, validate_markers, execute as execute_nvidia

from run_linux_perf_047 import parse_stat, perf_argv, EVENTS, execute as execute_perf

class NativeRunner(unittest.TestCase):
    def test_alternating_order(self):
        self.assertEqual(plan("control","compact",3,False),
            [(1,"control",False),(1,"compact",False),(2,"compact",False),(2,"control",False),(3,"control",False),(3,"compact",False)])
        for args in (("control","compact",2,False),("compact","control",3,False),("control","adaptive",13,False)):
            with self.assertRaises(InvalidReport): plan(*args)
    def test_isolated_paths_and_flags(self):
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ,{"APEX_FAST_LAB":"1","GODOT_TEST_OVERRIDE":"bad","MANGOHUD":"1","MANGOHUD_CONFIG":"fps_limit=1"}):
            root=Path(tmp)
            env=isolated_env(root,"adaptive",True)
            self.assertNotIn("APEX_FAST_LAB",env)
            self.assertNotIn("GODOT_TEST_OVERRIDE",env)
            self.assertNotIn("MANGOHUD",env)
            self.assertNotIn("MANGOHUD_CONFIG",env)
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
    def test_generated_uids_in_real_git_checkout(self):
        # Real Git status, not a mocked clean status. No Godot or GPU launch.
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            def git(*args):
                return subprocess.check_output(["git","-C",str(root),*args],text=True).strip()
            git("init","-q")
            (root/"project.godot").write_text("synthetic project\n")
            (root/"script space.gd").write_text("extends Node\n")
            git("add","--","project.godot","script space.gd")
            git("-c","user.name=Test","-c","user.email=test@example.invalid","commit","-qm","fixture")
            commit=git("rev-parse","HEAD")
            # Trusted executable outside the checkout.
            exe=Path(sys.executable)
            digest=sha256_file(exe)
            verify(root,exe,commit,digest)
            self.assertEqual(generated_uids(root),{})
            sidecar=root/"script space.gd.uid"
            sidecar.write_text("uid://abc123\n")
            captured=generated_uids(root)
            self.assertEqual(captured,{sidecar.name:sha256_file(sidecar)})
            verify(root,exe,commit,digest,captured)
            with self.assertRaisesRegex(InvalidReport,"worktree not clean"):
                verify(root,exe,commit,digest)
            sidecar.write_text("uid://abc124\n")
            with self.assertRaisesRegex(InvalidReport,"UID set or contents changed"):
                verify(root,exe,commit,digest,captured)
            sidecar.write_text("malformed\n")
            with self.assertRaisesRegex(InvalidReport,"invalid generated UID contents"):
                generated_uids(root)
            sidecar.write_text("uid://abc123\n")
            unexpected=root/"untracked.gd.uid"
            unexpected.write_text("uid://abc123\n")
            with self.assertRaisesRegex(InvalidReport,"unexpected untracked file"):
                generated_uids(root)
            unexpected.unlink()
            unexpected=root/"extra.txt"
            unexpected.write_text("unexpected\n")
            with self.assertRaisesRegex(InvalidReport,"unexpected untracked file"):
                generated_uids(root)
            unexpected.unlink()
            (root/"script space.gd").write_text("extends Resource\n")
            with self.assertRaisesRegex(InvalidReport,"tracked source changed"):
                generated_uids(root)
    def test_mangohud_csv(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);p=root/"sample.csv"
            header=("os,cpu,gpu,ram,kernel,driver,cpuscheduler\n"
                    "Linux Mint 22.3,i5-7500,GeForce GTX 1650,16321628,kernel,driver,performance\n"
                    "fps,frametime,cpu_load,gpu_load,cpu_temp,gpu_temp,gpu_core_clock,gpu_mem_clock,gpu_vram_used,gpu_power,ram_used,elapsed\n")
            rows=[f"60,16.6,42,11,54,37,1410,6000,0.59,0,7.3,{i*100000000}\n" for i in range(50)]
            p.write_text(header+"".join(rows))
            (root/"sample_summary.csv").write_text("ignored\n")
            result=mango_summary(root)
            self.assertEqual(result["samples"],50)
            self.assertEqual(result["span_seconds"],4.9)
            self.assertEqual(result["median_sample_interval_ms"],100)
            self.assertEqual(result["sampled_metrics"]["gpu_load"]["median"],11)
            self.assertEqual(result["sha256"],sha256_file(p))
            for broken in (header+"".join(rows[:-1]), header+"".join(rows[:-1]+[rows[0]]),
                           header+"".join(rows).replace("60,16.6","nan,16.6",1),
                           header.replace("GTX 1650","llvmpipe")+"".join(rows)):
                p.write_text(broken)
                with self.assertRaises(InvalidReport): mango_summary(root)
            p.write_text(header+"".join(rows))
            (root/"extra.csv").touch()
            with self.assertRaises(InvalidReport): mango_summary(root)
            self.assertIn("log_interval=100",mango_config(root))
            self.assertIn("permit_upload=0",mango_config(root))
            with self.assertRaises(InvalidReport): mango_config(root/"bad,path")
    def test_nvidia_phase_telemetry(self):
        raw="GPU-ce32093a-108d-aecc-cfc1-8c4dc302fb1a, NVIDIA GeForce GTX 1650, 595.99.02, 4096, 1234, 50, 20, 44, 1410, 6000, [N/A], P2"
        gpu=parse_query(raw)
        self.assertIsNone(gpu["power.draw"])
        self.assertEqual(gpu["memory.used"],1234)
        for invalid in (raw.replace("4096","8192"),raw.replace("50, 20","101, 20"),raw.replace("44,","nan,"),raw+"\n"+raw):
            with self.assertRaises(InvalidReport): parse_query(invalid)
        times=[1000,3000,7000,8000,9000,10000,12000,16000]
        markers=[{"name":name,"uptime_ms":ms,"ticks_usec":ms*1000} for name,ms in zip(PHASES,times)]
        samples=[{"start_ns":ms*1000000,"end_ns":ms*1000000+10000000,"metrics":gpu.copy()} for ms in range(500,16500,500)]
        report=summarize(samples,markers,500000000,16500000000)
        capture=report["phase_metrics"]["capture"]
        self.assertEqual(capture["queries"],7)
        self.assertEqual(capture["metrics"]["utilization.gpu"]["samples"],5)
        self.assertIsNone(capture["metrics"]["power.draw"]["median"])
        self.assertEqual(report["phase_metrics"]["first_update_done"]["status"],"INSUFFICIENT_SAMPLES")
        with self.assertRaises(InvalidReport): summarize(samples[:10],markers,500000000,16500000000)
        broken=[dict(m) for m in markers];broken[2]["ticks_usec"]+=1000000
        with self.assertRaises(InvalidReport): validate_markers(broken,500000000,16500000000)
        with patch("run_renderer_nvidia_047.subprocess.Popen") as launch:
            with self.assertRaisesRegex(InvalidReport,"explicit Linux idle"):
                execute_nvidia(SimpleNamespace(approve_idle_hardware=False))
            launch.assert_not_called()
    def test_renderdoc_action_tree(self):
        flags=SimpleNamespace(Drawcall=1,Dispatch=2,Copy=4,Clear=8,Resolve=16,Present=32)
        def action(event,name,flag,children=()):
            return SimpleNamespace(eventId=event,name=name,flags=flag,children=children,numIndices=12,numInstances=1)
        tree=[action(1,"Pass",0,[action(2,"Draw",1),action(3,"Draw",1),action(4,"Compute",2)]),action(5,"Present",32)]
        result=summarize_actions(tree,flags,lambda a:a.name)
        self.assertEqual(result["action_count"],5)
        self.assertEqual(result["counts"]["Drawcall"],2)
        self.assertEqual(result["counts"]["Dispatch"],1)
        self.assertEqual(result["draw_groups"],{"Pass":2})
        self.assertEqual(result["actions"][1]["parents"],["Pass"])
        with self.assertRaises(InvalidReport): summarize_actions([action(1,"Empty",0)],flags,lambda a:a.name)
        with patch("analyze_renderdoc_047.inspect") as replay:
            with self.assertRaisesRegex(InvalidReport,"explicit local replay"):
                execute_renderdoc(SimpleNamespace(approve_local_replay=False))
            replay.assert_not_called()
    def test_no_implicit_execution(self):
        with patch("run_strategy_native_047.sys.platform","linux"), patch("run_strategy_native_047.subprocess.run") as launch:
            with self.assertRaisesRegex(InvalidReport,"explicit idle"):
                execute(SimpleNamespace(approve_idle_hardware=False))
            launch.assert_not_called()

    def test_linux_perf_liquorix_operator_probe(self):
        # Exact eight counter rows supplied by operator, not an APEX run.
        raw="""48.56;msec;task-clock:u;48561754;100.00;;
0;;context-switches:u;48561754;100.00;;
0;;cpu-migrations:u;48561754;100.00;;
873;;page-faults:u;48561754;100.00;;
158606452;;cycles:u;48561754;100.00;;
423344362;;instructions:u;48561754;100.00;;
78029092;;branches:u;48561754;100.00;;
360212;;branch-misses:u;48561754;100.00;;"""
        report=parse_stat(raw)
        self.assertEqual(set(report["counters"]),set(EVENTS))
        self.assertEqual(report["counters"]["task-clock"]["count"],48.56)
        self.assertEqual(report["counters"]["task-clock"]["raw_event"],"task-clock:u")
        self.assertEqual(report["counters"]["context-switches"]["count"],0)
        self.assertEqual(report["counters"]["page-faults"]["count"],873)
        self.assertAlmostEqual(report["ipc"],423344362/158606452)
        self.assertAlmostEqual(report["branch_miss_fraction"],360212/78029092)
        for broken in (raw+"\n"+raw.splitlines()[0].replace("task-clock:u","task-clock"),
                       raw.replace("task-clock:u","task-clock:k"),
                       raw.replace("cycles:u","cycles"),
                       raw.replace("100.00","94.99",1),
                       raw.replace("873;;","<not counted>;;")):
            with self.assertRaises(InvalidReport):
                parse_stat(broken)

    def test_linux_perf_stat_contract(self):
        raw="\n".join(f"{value};{unit};{event};100000000;100.00;;" for event,value,unit in
                      zip(EVENTS,[100.5,2,0,10,200000,300000,1000,20],["msec"]+[""]*7))
        report=parse_stat(raw)
        self.assertEqual(report["ipc"],1.5)
        self.assertEqual(report["branch_miss_fraction"],.02)
        self.assertEqual(report["counters"]["cpu-migrations"]["count"],0)
        self.assertEqual(parse_stat("# comment\n"+raw+"\n;;;;;1.5;IPC"),report)
        for broken in (raw.replace("200000","<not counted>"),raw.replace("300000","<not supported>"),
                       raw.replace("100.00","94.99",1),raw.replace("100000000","0",1),
                       raw.replace("300000","nan"),raw.replace("100.5;msec","100.5;seconds"),
                       raw.replace("20;;branch-misses","2000;;branch-misses"),
                       raw+"\n"+raw.splitlines()[0],"\n".join(raw.splitlines()[:-1])):
            with self.assertRaises(InvalidReport):
                parse_stat(broken)
        argv=perf_argv(Path("/tmp/result.csv"),["godot","--headless"])
        self.assertEqual(argv[-3:],["--","godot","--headless"])
        self.assertNotIn("-a",argv)
        self.assertIn("{cycles:u,instructions:u,branches:u,branch-misses:u}",argv[-4])
        with patch("run_linux_perf_047.subprocess.Popen") as launch:
            with self.assertRaisesRegex(InvalidReport,"explicit Linux idle"):
                execute_perf(SimpleNamespace(approve_idle_hardware=False))
            launch.assert_not_called()

if __name__=="__main__":
    unittest.main()
