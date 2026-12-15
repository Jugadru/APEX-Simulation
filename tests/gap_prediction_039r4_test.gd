extends SceneTree
const Model=preload("res://scripts/experimental/race_gap_prediction_039r4.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("GAP_PREDICTION_039R4_FAIL ",label)
func history(gaps: Array) -> Array:
	var out: Array=[]
	for i in range(gaps.size()): out.append({"time":float(i),"gap_m":float(gaps[i])})
	return out
func run() -> void:
	var h: Array=history([40.0,36.0,32.0])
	var bytes: PackedByteArray=var_to_bytes(h)
	var r: Dictionary=Model.predict(h)
	check(r.valid and not r.motion_authorized and not r.sporting_ready,"valid passive")
	check(var_to_bytes(h)==bytes,"no mutation")
	check(r.relative_speed_mps==-4.0 and r.relative_accel_mps2==0.0,"constant relative speed")
	for f in r.forecasts:
		check(absf(f.cv_gap_m-(32.0-4.0*f.horizon_s))<0.000001,"CV analytic")
		check(f.cv_gap_m==f.ca_gap_m,"CA equals CV")
		check(f.cv_radius_m>0.0 and f.ca_radius_m>=f.cv_radius_m,"positive uncertainty")
	check(r.forecasts[2].cv_radius_m>r.forecasts[1].cv_radius_m and r.forecasts[1].cv_radius_m>r.forecasts[0].cv_radius_m,"uncertainty grows")
	var accelerated: Array=history([40.0,36.0,30.0])
	var a: Dictionary=Model.predict(accelerated)
	check(a.relative_accel_mps2==-2.0,"causal acceleration")
	check(a.forecasts[1].cv_gap_m==24.0 and a.forecasts[1].ca_gap_m==23.0,"pinned one second predictions")
	check(absf(a.forecasts[1].ca_gap_m-22.0)<absf(a.forecasts[1].cv_gap_m-22.0),"accelerating example improves")
	check(a.forecasts[1].cv_radius_m>r.forecasts[1].cv_radius_m,"variation widens uncertainty")
	var surprise: float=30.0
	check(absf(a.forecasts[1].ca_gap_m-surprise)>absf(a.forecasts[1].cv_gap_m-surprise),"abrupt future can favor baseline")
	var frozen: PackedByteArray=var_to_bytes(a)
	accelerated.append({"time":3.0,"gap_m":surprise})
	check(var_to_bytes(Model.predict(accelerated.slice(0,3)))==frozen,"future not in prefix")
	var abrupt: Dictionary=Model.predict(history([50.0,49.0,15.0]))
	check(abrupt.valid and abrupt.accel_clamped and abrupt.relative_accel_mps2==-8.0,"acceleration clamp")
	check(abrupt.forecasts[2].cv_gap_m<0.0,"signed gap not clamped to pass")
	for bad in [[],history([30.0,20.0]),history([40.0,40.0,0.0]),history([61.0,50.0,40.0]),history([40.0,NAN,30.0]),history([40.0,39.0,38.0,37.0]),[{"time":0.0,"gap_m":40.0},{"time":0.0,"gap_m":39.0},{"time":1.0,"gap_m":38.0}],[{"time":0.0,"gap_m":60.0},{"time":0.1,"gap_m":20.0},{"time":0.2,"gap_m":10.0}]]:
		check(not Model.predict(bad).valid,"invalid input")
	var irregular: Array=[{"time":0.0,"gap_m":40.0},{"time":0.4,"gap_m":38.4},{"time":1.2,"gap_m":35.2}]
	var irr: Dictionary=Model.predict(irregular)
	check(irr.valid and absf(irr.relative_accel_mps2)<0.000001,"irregular cadence")
	for i in range(40):
		check(var_to_bytes(Model.predict(history([40.0,36.0,30.0])))==frozen,"deterministic bytes")
	var benchmark: Array=[]
	for scenario in ["constant","accelerated","abrupt","oscillatory"]:
		var series: Array=[]
		for i in range(41):
			var t: float=float(i)*0.2
			var g: float=45.0-3.0*t
			match scenario:
				"accelerated": g=55.0-0.5*t-0.55*t*t
				"abrupt": g=48.0-6.0*t if t<=4.0 else 24.0+5.0*(t-4.0)
				"oscillatory": g=40.0+3.0*sin(3.0*t)
			series.append({"time":t,"gap_m":g})
		for step in [2,5,10]:
			var count: int=0
			var cv_abs: float=0.0
			var ca_abs: float=0.0
			var cv_sq: float=0.0
			var ca_sq: float=0.0
			var cv_hits: int=0
			var ca_hits: int=0
			var cv_width: float=0.0
			var ca_width: float=0.0
			for i in range(10,31):
				var prediction: Dictionary=Model.predict(series.slice(i-10,i+1))
				check(prediction.valid and absf(prediction.observed_until_s-float(series[i].time))<0.000001,"causal walk-forward")
				var f: Dictionary=prediction.forecasts[0 if step==2 else (1 if step==5 else 2)]
				var actual: float=float(series[i+step].gap_m)
				var cv: float=absf(actual-float(f.cv_gap_m))
				var ca: float=absf(actual-float(f.ca_gap_m))
				count+=1
				cv_abs+=cv
				ca_abs+=ca
				cv_sq+=cv*cv
				ca_sq+=ca*ca
				cv_hits+=int(cv<=float(f.cv_radius_m))
				ca_hits+=int(ca<=float(f.ca_radius_m))
				cv_width+=2.0*float(f.cv_radius_m)
				ca_width+=2.0*float(f.ca_radius_m)
			check(count==21,"equal paired horizons")
			if scenario=="constant": check(cv_abs<0.000001 and ca_abs<0.000001,"constant analytic holdout")
			if scenario=="accelerated": check(ca_abs<cv_abs,"accelerated holdout improves")
			benchmark.append({"scenario":scenario,"horizon_s":float(step)*0.2,"count":count,"cv_mae_m":cv_abs/count,"ca_mae_m":ca_abs/count,"cv_rmse_m":sqrt(cv_sq/count),"ca_rmse_m":sqrt(ca_sq/count),"cv_coverage":float(cv_hits)/count,"ca_coverage":float(ca_hits)/count,"cv_mean_width_m":cv_width/count,"ca_mean_width_m":ca_width/count})
	print("GAP_PREDICTION_WALK_FORWARD_039R4_REPORT ",JSON.stringify({"rows":benchmark,"sporting_ready":false}))
	print("GAP_PREDICTION_039R4_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"cv_example_m":a.forecasts[1].cv_gap_m,"ca_example_m":a.forecasts[1].ca_gap_m,"sporting_ready":false}))
	if failures.is_empty(): print("GAP_PREDICTION_039R4_PASS")
	quit(0 if failures.is_empty() else 1)
