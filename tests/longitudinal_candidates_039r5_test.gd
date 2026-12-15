extends SceneTree
const Model=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("LONGITUDINAL_039R5_FAIL ",label)
func forecast(gap: float,radius: float) -> Dictionary:
	var fs: Array=[]
	for t in Model.HORIZONS: fs.append({"horizon_s":t,"cv_gap_m":gap,"ca_gap_m":gap,"cv_radius_m":radius,"ca_radius_m":radius})
	return {"valid":true,"forecasts":fs}
func run() -> void:
	var brake: Dictionary=Model.candidate(60.0,0.0,-4.0,0.0)
	var neutral: Dictionary=Model.candidate(60.0,0.0,0.0,0.0)
	var gain: Dictionary=Model.candidate(60.0,0.0,2.0,0.0)
	check(brake.within_proxy_limits and neutral.within_proxy_limits and gain.within_proxy_limits,"three admissible proxy arms")
	check(absf(brake.points[-1].progress_distance_m-117.333333333333)<0.000001,"brake distance")
	check(neutral.points[-1].progress_distance_m==120.0,"neutral distance")
	check(absf(gain.points[-1].progress_distance_m-121.333333333333)<0.000001,"gain distance")
	check(brake.points[-1].speed_proxy_mps==56.0 and gain.points[-1].speed_proxy_mps==62.0,"end speeds")
	check(brake.points[0].accel_proxy_mps2==0.0 and brake.points[-1].accel_proxy_mps2==-4.0,"continuous accel ramp")
	check(not Model.candidate(119.9,2.0,-2.0,0.0).within_proxy_limits,"interior speed maximum veto")
	check(not Model.candidate(0.1,-2.0,2.0,0.0).within_proxy_limits,"interior negative speed veto")
	check(not Model.candidate(60.0,-5.0,0.0,1.0).within_proxy_limits,"wet initial acceleration veto")
	check(not Model.candidate(60.0,0.0,4.0,1.0).within_proxy_limits,"wet target veto")
	check(not Model.candidate(60.0,NAN,0.0,0.0).within_proxy_limits,"nonfinite veto")
	check(not Model.candidate(60.0,0.0,0.0,1.1).within_proxy_limits,"invalid wetness")
	var wet: Dictionary=Model.candidate(60.0,0.0,Model.limits(1.0).brake_target,1.0)
	check(wet.within_proxy_limits and wet.points[-1].progress_distance_m>brake.points[-1].progress_distance_m,"wet brake weaker")
	var near: Array=[forecast(9.0,1.0)]
	check(Model.screen(neutral,near,0).status=="veto","reference gap equality veto")
	check(Model.screen(gain,near,0).status=="veto","gain veto")
	check(Model.screen(brake,near,0).status=="no_sampled_veto","lift improves diagnostic gap")
	check(Model.screen(brake,near,1).status=="unknown","missing evidence blocks positive diagnostic")
	check(Model.screen(gain,near,1).status=="veto","known veto survives missing")
	check(Model.screen(neutral,[],0).status=="unknown","no rival not clearance")
	var stress: Dictionary=forecast(20.0,1.0)
	stress.forecasts[2].ca_gap_m=7.0
	check(Model.screen(neutral,[stress],0).status=="veto","CA stress veto")
	var bytes: PackedByteArray=var_to_bytes(near)
	check(not Model.screen(brake,near,0).motion_authorized and var_to_bytes(near)==bytes,"read only")
	for wetness in [0.0,0.5,1.0]:
		for v in [0.0,1.0,30.0,60.0,119.0,120.0]:
			for a in [-4.0,0.0,2.0]:
				for target in [-2.0,0.0,1.0]:
					var arm: Dictionary=Model.candidate(v,a,target,wetness)
					check(var_to_bytes(arm)==var_to_bytes(Model.candidate(v,a,target,wetness)),"deterministic grid")
					if not arm.within_proxy_limits: continue
					var lim: Dictionary=Model.limits(wetness)
					for i in range(101):
						var p: Dictionary=Model.point(v,a,arm.jerk_proxy_mps3,float(i)*0.02)
						check(p.speed_proxy_mps>=-0.000001 and p.speed_proxy_mps<=120.000001 and p.accel_proxy_mps2>=float(lim.min_a)-0.000001 and p.accel_proxy_mps2<=float(lim.max_a)+0.000001,"sampled witness within analytic bounds")
	print("LONGITUDINAL_039R5_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"sporting_ready":false}))
	if failures.is_empty(): print("LONGITUDINAL_039R5_PASS")
	quit(0 if failures.is_empty() else 1)
