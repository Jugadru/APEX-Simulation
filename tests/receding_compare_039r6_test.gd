extends SceneTree
const Model=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("RECEDING_COMPARE_039R6_FAIL ",label)
func arm(v: float,a: float,j: float) -> Dictionary:
	return {"within_proxy_limits":true,"initial_speed_mps":v,"initial_accel_mps2":a,"jerk_proxy_mps3":j}
func forecast(gap: float,radius: float) -> Dictionary:
	var fs: Array=[]
	for t in [0.4,1.0,2.0]:
		fs.append({"horizon_s":t,"cv_gap_m":gap,"ca_gap_m":gap,"cv_radius_m":radius,"ca_radius_m":radius})
	return {"forecasts":fs}
func run() -> void:
	var old: Dictionary=arm(60.0,0.0,0.0)
	var fresh: Dictionary=arm(60.0,0.0,0.0)
	var peers: Array=[forecast(20.0,1.0)]
	var r: Dictionary=Model.compare(old,fresh,60.0,1.0,0.0,peers,0)
	check(r.comparable and r.splice_compatible,"constant exact seam")
	check(r.points[1].fixed_distance_from_observed_m==60.0 and r.points[1].fresh_distance_from_observed_m==60.0,"constant equal horizon")
	check(r.fixed_screen.status=="no_sampled_veto" and r.fresh_screen.status=="no_sampled_veto","same evidence")
	check(not r.motion_authorized and not r.sporting_ready,"passive")
	r=Model.compare(old,arm(58.0,-2.0,-1.0),58.0,1.0,0.0,[forecast(12.0,1.0)],0)
	check(not r.splice_compatible and r.seam_error.position_m==2.0 and r.seam_error.speed_mps==2.0 and r.seam_error.accel_mps2==2.0,"observed mismatch visible")
	check(r.fixed_screen.status=="veto" and r.fresh_screen.status=="no_sampled_veto","updated brake vs stale")
	check(r.points[1].fixed_distance_from_observed_m==62.0,"fixed origin preserved")
	check(absf(r.points[1].fresh_distance_from_observed_m-56.8333333333333)<0.000001,"fresh polynomial")
	r=Model.compare(arm(60.0,-5.0,0.0),arm(55.0,-3.0,0.0),57.5,1.0,1.0,peers,0)
	check(not r.fixed_within_latest_proxy_limits and r.fresh_within_latest_proxy_limits,"wet envelope changed")
	check(Model.compare(old,fresh,60.0,1.0,0.0,[],0).fixed_screen.status=="unknown","no rival unknown")
	check(Model.compare(old,fresh,60.0,1.0,0.0,peers,1).fresh_screen.status=="unknown","missing peer unknown")
	check(Model.compare(old,fresh,60.0,1.0,0.0,[forecast(8.0,0.0)],1).fixed_screen.status=="veto","known veto dominates")
	check(not Model.compare(old,fresh,60.0,1.1,0.0,peers,0).comparable,"no extrapolation past fixed horizon")
	check(not Model.compare(old,{"within_proxy_limits":false},60.0,1.0,0.0,peers,0).comparable,"invalid fresh arm")
	var raw: PackedByteArray=var_to_bytes(peers)
	for dt in [0.2,0.4,1.0]:
		for a in [-2.0,0.0,2.0]:
			for j in [-1.0,0.0,1.0]:
				var initial: Dictionary=arm(60.0,a,j)
				var seam: Dictionary=Model.point(initial,dt)
				var next: Dictionary=arm(seam.v,seam.a,j)
				var result: Dictionary=Model.compare(initial,next,seam.s,dt,0.0,peers,0)
				check(result.comparable and result.splice_compatible,"analytic C2 seam")
				for p in result.points:
					check(absf(p.fixed_distance_from_observed_m-p.fresh_distance_from_observed_m)<0.000001,"shifted polynomial position")
					check(absf(p.fixed_speed_mps-p.fresh_speed_mps)<0.000001 and absf(p.fixed_accel_mps2-p.fresh_accel_mps2)<0.000001,"shifted derivatives")
				check(var_to_bytes(result)==var_to_bytes(Model.compare(initial,next,seam.s,dt,0.0,peers,0)),"deterministic bytes")
	check(var_to_bytes(peers)==raw,"no mutation")
	print("RECEDING_COMPARE_039R6_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"sporting_ready":false}))
	if failures.is_empty(): print("RECEDING_COMPARE_039R6_PASS")
	quit(0 if failures.is_empty() else 1)
