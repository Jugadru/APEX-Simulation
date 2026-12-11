extends SceneTree
const Model=preload("res://scripts/experimental/race_causal_estimator_e1.gd")
const Longitudinal=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const Compare=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CAUSAL_SEAM_E1_FAIL ",label)
func observe(t: float,v: float,a: float,profile: String,k: int,dt: float) -> Dictionary:
	var x: float=100.0+v*t+0.5*a*t*t
	if profile=="variable_jerk": x+=1.2*(t-sin(2.0*t)/2.0)
	if profile=="abrupt": x-=2.5*pow(maxf(0.0,t-2.35),2)
	if profile=="noise":
		x+=0.025*sin(17.0*t+v)+0.012*cos(31.0*t+a)
		if k%11==0: x+=0.12
	return {"t":t,"x":x,"active":not (profile=="interrupted" and k==int(round(2.0/dt)))}
func window(t: float,dt: float,v: float,a: float) -> Array:
	var h: Array=[]
	for k in range(4):
		var u: float=t-float(3-k)*dt
		h.append({"t":u,"x":100.0+v*u+0.5*a*u*u,"active":true})
	while t-float(h[0].t)>2.000001: h.pop_front()
	return h
func run() -> void:
	check(Compare.SEAM_TOL==0.000001 and Model.SEAM_TOL==Compare.SEAM_TOL,"unchanged C2 tolerance")
	var witnesses: Dictionary={}
	for name in Model.METHODS: witnesses[name]={"comparable":0,"compatible":0,"unavailable":0}
	for dt in [0.2,0.4,1.0]:
		for v in [30.0,60.0,90.0]:
			for a in [-3.0,-1.5,0.0,1.5,3.0]:
				var before: Dictionary=Model.estimate(window(3.0,dt,v,a))
				var after: Dictionary=Model.estimate(window(3.0+dt,dt,v,a))
				var advance: float=(v+3.0*a)*dt+0.5*a*dt*dt
				for name in Model.METHODS:
					var x: Dictionary=before.methods[name]
					var y: Dictionary=after.methods[name]
					var w: Dictionary=witnesses[name]
					if not x.valid or not y.valid:
						w.unavailable+=1
						continue
					# Positive control: deliberately choose a constant-acceleration
					# continuation identical to analytic truth, not a sporting policy.
					var old: Dictionary=Longitudinal.candidate(x.v,x.a,a,0.0)
					var fresh: Dictionary=Longitudinal.candidate(y.v,y.a,a,0.0)
					var result: Dictionary=Compare.compare(old,fresh,advance,dt,0.0,[],0)
					check(result.comparable,"analytic witness comparable")
					if not result.comparable: continue
					w.comparable+=1
					w.compatible+=int(result.splice_compatible)
					check(result.splice_compatible==(name!="baseline" or a==0.0),"analytic seam witness")
					check(result.fresh_screen.status=="unknown" and not result.motion_authorized and not result.sporting_ready,"no authority from exact seam")
	var old: Dictionary=Longitudinal.candidate(60.0,0.0,0.0,0.0)
	var fresh: Dictionary=Longitudinal.candidate(60.0,0.0,0.0,0.0)
	check(Compare.compare(old,fresh,60.0+0.5e-6,1.0,0.0,[],0).splice_compatible,"within position tolerance")
	check(not Compare.compare(old,fresh,60.0+2e-6,1.0,0.0,[],0).splice_compatible,"position veto")
	check(not Compare.compare(old,Longitudinal.candidate(60.0+2e-6,0.0,0.0,0.0),60.0,1.0,0.0,[],0).splice_compatible,"speed veto")
	check(not Compare.compare(old,Longitudinal.candidate(60.0,2e-6,0.0,0.0),60.0,1.0,0.0,[],0).splice_compatible,"acceleration veto")
	check(not Compare.compare(Longitudinal.candidate(60.0,0.0,2.0,0.0),fresh,60.0,1.0,0.0,[],0).splice_compatible,"unexecuted old plan mismatch remains")
	check(not Longitudinal.candidate(60.0,3.0,0.0,1.0).within_proxy_limits,"wet limit unchanged")
	check(not Longitudinal.candidate(120.0,1.0,2.0,0.0).within_proxy_limits,"continuous speed gate unchanged")
	var f: Array=[]
	for h in [0.4,1.0,2.0]: f.append({"horizon_s":h,"cv_gap_m":8.0,"ca_gap_m":8.0,"cv_radius_m":1.0,"ca_radius_m":1.0})
	var pred: Array=[{"valid":true,"forecasts":f}]
	check(Longitudinal.screen(fresh,pred,0).status=="veto","sampled veto unchanged")
	var veto: Dictionary=Compare.compare(old,fresh,60.0,1.0,0.0,pred,0)
	check(veto.splice_compatible and veto.fresh_screen.status=="veto" and not veto.motion_authorized,"exact seam cannot override forecast")
	var matrix: Array=[]
	for profile in ["constant","variable_jerk","abrupt","noise","interrupted"]:
		for dt in [0.2,0.4,1.0]:
			var stats: Dictionary={}
			for name in Model.METHODS: stats[name]={"attempted":0,"unavailable":0,"comparable":0,"compatible":0,"abs_s":0.0,"abs_v":0.0,"abs_a":0.0}
			for wet in [0.0,1.0]:
				var lim: Dictionary=Longitudinal.limits(wet)
				for v in [30.0,60.0,90.0]:
					for a in [-4.0,-2.0,0.0,2.0,4.0]:
						var history: Array=[]
						var prior: Dictionary={}
						var previous_x: float=0.0
						for k in range(int(round(6.0/dt))+1):
							var t: float=k*dt
							var p: Dictionary=observe(t,v,a,profile,k,dt)
							history.append(p)
							while history.size()>11 or t-float(history[0].t)>2.000001: history.pop_front()
							var current: Dictionary=Model.estimate(history)
							if k>0:
								for name in Model.METHODS:
									var d: Dictionary=stats[name]
									for target in [lim.brake_target,0.0,lim.gain_target]:
										d.attempted+=1
										if not prior.get("valid",false) or not current.valid or not prior.methods[name].valid or not current.methods[name].valid:
											d.unavailable+=1
											continue
										var x: Dictionary=prior.methods[name]
										var y: Dictionary=current.methods[name]
										# Always anchor to raw observed advance, not a fitted/forecast position.
										var first: Dictionary=Longitudinal.candidate(x.v,x.a,target,wet)
										var second: Dictionary=Longitudinal.candidate(y.v,y.a,target,wet)
										var c: Dictionary=Compare.compare(first,second,float(p.x)-previous_x,dt,wet,[],0)
										if not c.comparable:
											d.unavailable+=1
											continue
										d.comparable+=1
										d.compatible+=int(c.splice_compatible)
										d.abs_s+=absf(c.seam_error.position_m)
										d.abs_v+=absf(c.seam_error.speed_mps)
										d.abs_a+=absf(c.seam_error.accel_mps2)
										check(c.splice_compatible==(absf(c.seam_error.position_m)<=Compare.SEAM_TOL and absf(c.seam_error.speed_mps)<=Compare.SEAM_TOL and absf(c.seam_error.accel_mps2)<=Compare.SEAM_TOL),"exact C2 gate")
										check(not c.motion_authorized and not c.sporting_ready and c.fresh_screen.status=="unknown","no physical authorization")
							prior=current
							previous_x=float(p.x)
			for name in Model.METHODS:
				var d: Dictionary=stats[name]
				check(d.attempted==d.comparable+d.unavailable and d.compatible<=d.comparable,"accounting")
			matrix.append({"profile":profile,"dt":dt,"stats":stats})
	print("CAUSAL_SEAM_E1_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"witnesses":witnesses,"matrix":matrix,"sporting_ready":false}))
	if failures.is_empty(): print("CAUSAL_SEAM_E1_PASS")
	quit(0 if failures.is_empty() else 1)
