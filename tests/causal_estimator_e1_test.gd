extends SceneTree
const Model=preload("res://scripts/experimental/race_causal_estimator_e1.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("CAUSAL_ESTIMATOR_E1_FAIL ",label)
func truth(t: float,v: float,a: float,profile: String) -> Dictionary:
	var s: float=100.0+v*t+0.5*a*t*t
	var vv: float=v+a*t
	var aa: float=a
	if profile=="variable_jerk":
		s+=1.2*(t-sin(2.0*t)/2.0)
		vv+=1.2*(1.0-cos(2.0*t))
		aa+=2.4*sin(2.0*t)
	if profile=="abrupt":
		var d: float=maxf(0.0,t-2.35)
		s-=2.5*d*d
		vv-=5.0*d
		if t>=2.35: aa-=5.0
	return {"s":s,"v":vv,"a":aa}
func run() -> void:
	var reports: Array=[]
	for profile in ["constant","variable_jerk","abrupt","noise","interrupted"]:
		for dt in [0.2,0.4,1.0]:
			var stats: Dictionary={}
			for name in Model.METHODS: stats[name]={"count":0,"abs_s":0.0,"abs_v":0.0,"abs_a":0.0,"max_v":0.0,"common_count":0,"common_abs_s":0.0,"common_abs_v":0.0,"common_abs_a":0.0}
			var attempts: int=0
			var abstentions: int=0
			for v in [30.0,60.0,90.0]:
				for a in [-4.0,-2.0,0.0,2.0,4.0]:
					var history: Array=[]
					for k in range(int(round(6.0/dt))+1):
						var t: float=k*dt
						var ref: Dictionary=truth(t,v,a,profile)
						var x: float=ref.s
						if profile=="noise":
							x+=0.025*sin(17.0*t+v)+0.012*cos(31.0*t+a)
							if k%11==0: x+=0.12
						var active: bool=not (profile=="interrupted" and k==int(round(2.0/dt)))
						history.append({"t":t,"x":x,"active":active})
						while history.size()>11 or t-float(history[0].t)>2.000001: history.pop_front()
						attempts+=1
						var out: Dictionary=Model.estimate(history)
						check(not out.motion_authorized and not out.sporting_ready,"passive")
						if not active: check(not out.valid,"inactive abstention")
						if not out.valid:
							abstentions+=1
							continue
						check(out.observed_until_s==t and out.sample_count>=3,"causal cutoff")
						for name in Model.METHODS:
							var state: Dictionary=out.methods[name]
							if not state.valid: continue
							var err_s: float=absf(state.s-ref.s)
							var err_v: float=absf(state.v-ref.v)
							var err_a: float=absf(state.a-ref.a)
							var d: Dictionary=stats[name]
							d.count+=1
							d.abs_s+=err_s
							d.abs_v+=err_v
							d.abs_a+=err_a
							d.max_v=maxf(d.max_v,err_v)
							if out.methods.cubic.valid:
								d.common_count+=1
								d.common_abs_s+=err_s
								d.common_abs_v+=err_v
								d.common_abs_a+=err_a
							if profile in ["constant","interrupted"] and name!="baseline":
								check(err_s<1e-8 and err_v<1e-8 and err_a<1e-8,"constant analytic exact")
			reports.append({"profile":profile,"dt":dt,"attempts":attempts,"abstentions":abstentions,"stats":stats})
	var valid: Array=[{"t":0.0,"x":0.0,"active":true},{"t":0.4,"x":20.0,"active":true},{"t":0.8,"x":40.0,"active":true}]
	var frozen: PackedByteArray=var_to_bytes(valid)
	var original: PackedByteArray=var_to_bytes(Model.estimate(valid))
	check(var_to_bytes(valid)==frozen and var_to_bytes(Model.estimate(valid))==original,"deterministic nonmutation")
	var future: Array=valid.duplicate(true)
	future.append({"t":1.2,"x":62.0,"active":true})
	check(var_to_bytes(Model.estimate(future.slice(0,3)))==original,"future excluded")
	for key in ["t","x"]:
		var bad: Array=valid.duplicate(true)
		bad[1][key]=NAN
		check(not Model.estimate(bad).valid,"nonfinite")
	var gap: Array=valid.duplicate(true)
	gap[2].t=2.0
	check(not Model.estimate(gap).valid,"gap rejected")
	var interrupted: Array=valid.duplicate(true)
	interrupted[1].active=false
	check(not Model.estimate(interrupted).valid,"no bridge across inactive")
	var shifted: Array=valid.duplicate(true)
	for p in shifted: p.x+=10000.0
	var shift: Dictionary=Model.estimate(shifted)
	check(absf(shift.methods.endpoint.v-50.0)<1e-8,"origin invariant")
	var bad_motion: Array=valid.duplicate(true)
	bad_motion[2].x=10.0
	check(not Model.estimate(bad_motion).valid,"negative interval veto")
	var duplicate: Array=valid.duplicate(true)
	duplicate[2].t=duplicate[1].t
	check(not Model.estimate(duplicate).valid,"duplicate time")
	var older_bad: Array=[{"t":0.0,"x":50.0,"active":true},{"t":0.4,"x":0.0,"active":true},{"t":0.8,"x":20.0,"active":true},{"t":1.2,"x":40.0,"active":true}]
	var clipped: Dictionary=Model.estimate(older_bad)
	check(clipped.valid and clipped.extended_sample_count==3 and not clipped.methods.cubic.valid,"fit does not bridge older reverse motion")
	print("CAUSAL_ESTIMATOR_E1_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"matrix":reports,"sporting_ready":false}))
	if failures.is_empty(): print("CAUSAL_ESTIMATOR_E1_PASS")
	quit(0 if failures.is_empty() else 1)
