extends SceneTree
const Model=preload("res://scripts/experimental/race_adaptive_estimator_e12.gd")
const Longitudinal=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const Compare=preload("res://scripts/experimental/race_receding_compare_039r6.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("ADAPTIVE_ESTIMATOR_E12_FAIL ",label)

func truth(t: float,v: float,profile: String) -> Dictionary:
	var s: float=100.0+v*t-0.5*t*t
	var vv: float=v-t
	var a: float=-1.0
	if profile=="chirp":
		var w: float=0.7*t+0.15*t*t
		var dw: float=0.7+0.3*t
		s+=0.65*sin(w)
		vv+=0.65*cos(w)*dw
		a+=0.65*(-sin(w)*dw*dw+0.3*cos(w))
	if profile=="double_brake":
		for item in [[1.37,-4.0],[2.83,5.0],[4.41,-2.0]]:
			var d: float=maxf(0.0,t-float(item[0]))
			s+=0.5*float(item[1])*d*d
			vv+=float(item[1])*d
			if t>=float(item[0]): a+=float(item[1])
	if profile=="cubic_truth":
		s+=0.15*t*t*t
		vv+=0.45*t*t
		a+=0.9*t
	return {"s":s,"v":vv,"a":a}

func run() -> void:
	var fixture: Array=[{"t":0.0,"x":0.0,"active":true},{"t":0.13,"x":6.5,"active":true},{"t":0.41,"x":20.5,"active":true},{"t":0.9,"x":45.0,"active":true}]
	var q: Dictionary=Model.qr_fit(fixture,3)
	check(q.valid and absf(q.v-50.0)<1e-8 and absf(q.a)<1e-8,"irregular linear exact")
	var rank: Dictionary=Model.initial()
	rank.keys=["baseline","endpoint"]
	rank.scores={"baseline":1.0,"endpoint":0.2}
	rank.count=3
	Model.choose(rank)
	check(rank.incumbent=="baseline" and rank.streak==1,"one win cannot switch")
	Model.choose(rank)
	check(rank.incumbent=="endpoint" and rank.switches==1,"two wins switch")
	rank.scores={"baseline":0.19,"endpoint":0.2}
	Model.choose(rank)
	check(rank.incumbent=="endpoint" and rank.streak==0,"margin prevents switch")
	var old_state: Dictionary=Model.advance(Model.initial(),fixture).state
	var dup: Array=fixture.duplicate(true)
	dup[0].x=NAN
	var rejected: Dictionary=Model.advance(old_state,dup)
	check(not rejected.ok and rejected.state==old_state,"invalid duplicate atomic")
	var future: Array=fixture.duplicate(true)
	future.append({"t":1.2,"x":61.0,"active":true})
	check(var_to_bytes(Model.advance(Model.initial(),fixture))==var_to_bytes(Model.advance(Model.initial(),future.slice(0,4))),"future prefix excluded")
	var gap: Array=fixture.duplicate(true)
	gap[-1].t=2.5
	check(not Model.advance(old_state,gap).valid,"oversized interval reset")
	var reports: Array=[]
	var oracle: Array=[]
	for profile in ["chirp","double_brake","mixed_noise","dropout","cubic_truth"]:
		for cadence in ["fast","medium","slow","irregular"]:
			var stat: Dictionary={"attempts":0,"invalid":0,"unqualified":0,"qualified":0,"switches":0,"methods":{},"noise_sum":0.0,"noise_count":0,"change_count":0,"change_sum":0.0}
			for name in ["baseline","endpoint","qr2","qr3","abg","adaptive"]:
				stat.methods[name]={"count":0,"abs_s":0.0,"abs_v":0.0,"abs_a":0.0,"chosen":0}
			for v in [36.0,57.0,83.0]:
				for seed_id in [7,19,41]:
					var history: Array=[]
					var state: Dictionary=Model.initial()
					var t: float=0.0
					var k: int=0
					while t<=6.000001:
						var ref: Dictionary=truth(t,v,profile)
						var x: float=ref.s
						if profile=="mixed_noise":
							x+=0.04*sin(23.0*t+seed_id)+0.03*cos(9.0*t-seed_id)
							if (k+seed_id)%13==0: x-=0.19
						var active: bool=not (profile=="dropout" and t>=2.1 and t<2.7)
						history.append({"t":t,"x":x,"active":active})
						while history.size()>11 or t-float(history[0].t)>2.000001: history.pop_front()
						var raw: PackedByteArray=var_to_bytes(history)
						var prior: PackedByteArray=var_to_bytes(state)
						var out: Dictionary=Model.advance(state,history)
						check(out.ok and not out.motion_authorized and not out.sporting_ready,"passive accepted")
						check(var_to_bytes(history)==raw and var_to_bytes(state)==prior,"no mutation")
						check(var_to_bytes(out)==var_to_bytes(Model.advance(state,history)),"repeat deterministic")
						stat.attempts+=1
						if not active: check(not out.valid and out.state.t==null,"dropout reset")
						if not out.valid: stat.invalid+=1
						else:
							if out.state.switches>state.switches:
								stat.switches+=1
								check(out.state.switches==state.switches+1 and state.streak==1 and out.state.incumbent==state.challenger,"hysteretic transition")
							if state.t!=null:
								var repeat: Dictionary=Model.advance(out.state,history)
								check(not repeat.ok and var_to_bytes(repeat.state)==var_to_bytes(out.state),"duplicate atomic")
							if not out.qualified: stat.unqualified+=1
							else:
								stat.qualified+=1
								check(out.state.count>=Model.MIN_SCORES and out.selected_state==out.methods[out.selected],"qualified selection")
								check((out.noise_proxy_m==null)==(out.motion_change_proxy_mps2==null),"features require residual degrees of freedom")
								stat.methods[out.selected].chosen+=1
								if out.noise_proxy_m!=null:
									stat.noise_count+=1
									stat.noise_sum+=float(out.noise_proxy_m)
								if out.motion_change_proxy_mps2!=null:
									stat.change_count+=1
									stat.change_sum+=float(out.motion_change_proxy_mps2)
								for name in stat.methods:
									var m: Dictionary=out.selected_state if name=="adaptive" else out.methods[name]
									if not m.valid: continue
									var d: Dictionary=stat.methods[name]
									d.count+=1
									d.abs_s+=absf(m.s-ref.s)
									d.abs_v+=absf(m.v-ref.v)
									d.abs_a+=absf(m.a-ref.a)
							if v==36.0 and seed_id==7 and k%3==0:
								var extended: Array=history.slice(history.size()-int(Model.E1.estimate(history).extended_sample_count))
								oracle.append({"history":extended,"qr2":out.methods.qr2,"qr3":out.methods.qr3})
						state=out.state
						var dt: float=0.2 if cadence=="fast" else (0.4 if cadence=="medium" else 1.0)
						if cadence=="irregular": dt=[0.11,0.37,0.19,0.51,0.23][k%5]
						t+=dt
						k+=1
			check(stat.attempts==stat.invalid+stat.unqualified+stat.qualified,"sample accounting")
			check(stat.methods.adaptive.count==stat.methods.baseline.count and stat.methods.adaptive.count==stat.qualified,"common selected support")
			stat["profile"]=profile
			stat["cadence"]=cadence
			reports.append(stat)
	check(Compare.SEAM_TOL==0.000001,"original tolerance")
	var arm: Dictionary=Longitudinal.candidate(60.0,0.0,0.0,0.0)
	check(Compare.compare(arm,arm,60.0,1.0,0.0,[],0).splice_compatible,"positive seam")
	check(not Compare.compare(arm,arm,60.000002,1.0,0.0,[],0).splice_compatible,"strict position veto")
	check(not Compare.compare(arm,Longitudinal.candidate(60.000002,0.0,0.0,0.0),60.0,1.0,0.0,[],0).splice_compatible,"strict speed veto")
	check(not Compare.compare(arm,Longitudinal.candidate(60.0,0.000002,0.0,0.0),60.0,1.0,0.0,[],0).splice_compatible,"strict accel veto")
	check(not Longitudinal.candidate(60.0,3.0,0.0,1.0).within_proxy_limits,"wet limit")
	print("ADAPTIVE_ESTIMATOR_E12_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"matrix":reports,"oracle":oracle,"sporting_ready":false}))
	if failures.is_empty(): print("ADAPTIVE_ESTIMATOR_E12_PASS")
	quit(0 if failures.is_empty() else 1)
