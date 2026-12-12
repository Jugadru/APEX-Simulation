import copy
import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from compare_strategy_native_047 import compare, validate, official_prefix, InvalidReport

class NativeReceipts(unittest.TestCase):
    def setUp(self):
        self.prefix=official_prefix()
    def receipt(self,variant,idx,profile=False):
        # Synthetic receipts exercise the parser only; never physical evidence.
        frames=[[10000,i,1] for i in range(1,641)]
        elapsed=6410000
        r={"schema":2,"fixture":"stock_ui_v1","mode":"render","full_race":False,
           "track":"ITA","seed":660,"laps":53,"cars":24,"requested_ticks":640,
           "observed_ticks":640,"exact_endpoint":True,"official_prefix_checked":144,
           "commands_consumed":2,"sync_mismatches":0,"renderer":"forward_plus",
           "viewport":[1920,1080],"world_viewport":[1280,720],"variant":variant,
           "profile":profile,"compact_exercised":variant!="control","godot":"4.7.2.stable",
           "display":"X11","adapter":"NVIDIA GTX 1650","hashes":self.prefix+["a"*64]*496,
           "initial_hash":"b"*64,"command_hash":"c"*64,"pid":100+idx,"process_start_ticks":100+idx,
           "elapsed_usec":elapsed,"start_uptime_ms":idx*10000,"end_uptime_ms":idx*10000+6410,
           "frames":frames,"first_draw_tick":0,"first_draw_elapsed_usec":10000,
           "last_draw_elapsed_usec":elapsed,"world_draw_frames":641,"sync_checked":640,
           "memory_samples":[{"elapsed_usec":0,"rss_kib":100,"hwm_kib":100},
                             {"elapsed_usec":elapsed,"rss_kib":110,"hwm_kib":120}],
           "spike_rows":[]}
        if profile:
            r["spike_rows"]=[{"tick":i,"interval_us":10000,"sections":{},"counters":{}} for i in range(400,531)]
        return r
    def pairs(self,profile=False):
        return [(self.receipt("control",2*i+(i%2),profile),
                 self.receipt("adaptive",2*i+(1-i%2),profile)) for i in range(3)]
    def test_valid(self):
        r=compare(self.pairs(),self.prefix)
        self.assertEqual(r["status"],"COMPARABLE_RECEIPTS")
        self.assertEqual(r["medians"]["reference"]["p99_ms"],10)
        self.assertEqual(r["candidate_delta_percent"]["elapsed_ms"],0)
    def test_measured_startup_and_unobserved_tail(self):
        # Synthetic reconstruction of the operator's aggregate values.
        # It does not establish the actual location of the missing time.
        r=self.receipt("control",0)
        total=18521440
        n=587
        q,remainder=divmod(total,n)
        r["frames"]=[[q+int(i<remainder),1+639*(i+1)//n,1] for i in range(n)]
        r.update(elapsed_usec=22826038,first_draw_tick=1,world_draw_frames=588,
                 sync_checked=588,first_draw_elapsed_usec=4304598,
                 last_draw_elapsed_usec=22826038)
        r["memory_samples"][-1]["elapsed_usec"]=r["elapsed_usec"]
        result=validate(r,self.prefix)
        self.assertAlmostEqual(result["draw_to_draw_coverage_percent"],81.1417206963381)
        self.assertEqual(result["coverage_percent"],100)
        self.assertEqual(result["max_ms"],4304.598)
        self.assertAlmostEqual(result["fps_intervals"],31.693000112302283)
        self.assertAlmostEqual(result["fps_window"],588*1e6/22826038)
        # Same aggregate gap at the unobserved tail must remain rejected.
        r["first_draw_elapsed_usec"]=10000
        r["last_draw_elapsed_usec"]=total+10000
        with self.assertRaisesRegex(InvalidReport,"frame time coverage below 95%"):
            validate(r,self.prefix)
        # False timestamps cannot reconcile with raw intervals.
        r["last_draw_elapsed_usec"]+=1
        with self.assertRaisesRegex(InvalidReport,"draw interval accounting mismatch"):
            validate(r,self.prefix)
        r["schema"]=1
        with self.assertRaisesRegex(InvalidReport,"incompatible schema"):
            validate(r,self.prefix)
    def test_profile(self):
        r=compare(self.pairs(True),self.prefix)
        self.assertEqual(r["observations"][0]["candidate"]["historical_ticks"]["446"]["interval_us"],10000)
    def schema3(self,variant,idx,profile=True):
        r=self.receipt(variant,idx,profile)
        r.update(schema=3,pipeline_baseline=[],pipeline_samples=[],first_draw_profile={})
        # Inject a long frame outside both windows, keeping exact time accounting.
        r["frames"][299][0]=110000
        r["elapsed_usec"]+=100000
        r["last_draw_elapsed_usec"]+=100000
        r["memory_samples"][-1]["elapsed_usec"]+=100000
        r["end_uptime_ms"]+=100
        if profile:
            r["spike_rows"]=[{"tick":tick,"interval_us":duration,"sections":{},"counters":{}}
                             for duration,tick,_ in r["frames"]
                             if tick<=160 or 400<=tick<=530 or duration>=100000]
            r["first_draw_profile"]={"tick":0,"interval_us":10000,"sections":{},"counters":{}}
            r["pipeline_baseline"]=[0,0,0,0,0]
            r["pipeline_samples"]=[[0,0,0,int(i>=300),0] for i in range(641)]
        return r
    def test_schema3_early_hitch_and_pipeline_contract(self):
        r=self.schema3("compact",0)
        v=validate(r,self.prefix)
        self.assertEqual(v["top_frames"][0]["tick"],300)
        self.assertEqual(v["top_frames"][0]["pipeline_delta"]["draw"],1)
        self.assertEqual(v["steady_hitches"]["100000"],{"count":1,"total_ms":110})
        self.assertEqual(v["historical_ticks"]["446"]["interval_us"],10000)
        self.assertEqual(v["first_draw_profile"]["tick"],0)
        self.assertEqual(v["pipeline_summary"]["window_delta"]["draw"],1)
        r["pipeline_samples"][-1][3]=0
        # Decreases are disclosed, not clamped or passed off as compile durations.
        r["pipeline_samples"][0][0]=1
        r["pipeline_baseline"][0]=2
        self.assertIsNone(validate(r,self.prefix)["first_draw_profile"]["pipeline_delta"]["canvas"])
        for field in ("spike_rows","pipeline_samples"):
            bad=copy.deepcopy(r)
            bad[field].pop(0)
            with self.assertRaises(InvalidReport): validate(bad,self.prefix)
        bad=copy.deepcopy(r);bad["pipeline_samples"][0][0]=-1
        with self.assertRaises(InvalidReport): validate(bad,self.prefix)
        bad=copy.deepcopy(r);bad["first_draw_profile"]["interval_us"]=1
        with self.assertRaises(InvalidReport): validate(bad,self.prefix)
        quiet=self.schema3("control",0,False)
        self.assertEqual(validate(quiet,self.prefix)["pipeline_summary"],{})
        quiet["pipeline_samples"]=[[0,0,0,0,0]]
        with self.assertRaises(InvalidReport): validate(quiet,self.prefix)
    def test_no_mixed_receipt_schemas(self):
        pairs=self.pairs()
        pairs[0]=(pairs[0][0],self.schema3("adaptive",1,False))
        with self.assertRaisesRegex(InvalidReport,"pair sporting or environment divergence"):
            compare(pairs,self.prefix)
    def test_invalid_receipts(self):
        changes={"observed_ticks":641,"exact_endpoint":False,"mode":"headless_smoke",
                 "sync_mismatches":1,"world_draw_frames":640,"sync_checked":639,
                 "adapter":"llvmpipe","viewport":[1600,900],"elapsed_usec":9000000,
                 "compact_exercised":False,"frames":[],"godot":"4.7.1",
                 "memory_samples":[]}
        for field,value in changes.items():
            with self.subTest(field=field):
                r=self.receipt("adaptive",0)
                r[field]=value
                with self.assertRaises(InvalidReport): validate(r,self.prefix)
    def test_hash_and_scope_tamper(self):
        for field in ("hashes","spike_rows"):
            r=self.receipt("adaptive",0,True)
            r[field].pop()
            with self.assertRaises(InvalidReport): validate(r,self.prefix)
        r=self.receipt("adaptive",0)
        r["hashes"][0]="f"*64
        with self.assertRaises(InvalidReport): validate(r,self.prefix)
    def test_pair_rejects_divergence_and_reuse(self):
        for field,value in (("hashes",self.prefix+["f"*64]*496),("command_hash","f"*64),
                            ("initial_hash","f"*64),("world_viewport",[900,600])):
            p=self.pairs()
            p[1][1][field]=value
            with self.assertRaises(InvalidReport): compare(p,self.prefix)
        # Rebuild the immutable pair; never fail before exercising compare().
        p=self.pairs()
        p[2]=(copy.deepcopy(p[0][0]),p[2][1])
        with self.assertRaisesRegex(InvalidReport,"reused process or overlapping/out-of-order windows"):
            compare(p,self.prefix)
        # Isolate duplicate process identity from the separate chronology guard.
        p=self.pairs()
        p[2][0]["pid"]=p[0][0]["pid"]
        p[2][0]["process_start_ticks"]=p[0][0]["process_start_ticks"]
        with self.assertRaisesRegex(InvalidReport,"reused process or overlapping/out-of-order windows"):
            compare(p,self.prefix)
        with self.assertRaises(InvalidReport): compare(self.pairs()[:2],self.prefix)
    def test_order_and_overlap(self):
        p=[(self.receipt("control",2*i),self.receipt("adaptive",2*i+1)) for i in range(3)]
        with self.assertRaises(InvalidReport): compare(p,self.prefix)
        p=self.pairs();p[0][1]["start_uptime_ms"]=1
        with self.assertRaises(InvalidReport): compare(p,self.prefix)

if __name__=="__main__":
    unittest.main()
