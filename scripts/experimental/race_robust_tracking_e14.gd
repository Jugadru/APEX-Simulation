extends RefCounted
## Isolated finite-grid receding horizon research. No sporting authority.
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const E13=preload("res://scripts/experimental/race_closed_loop_e13.gd")

# K: v and v+2a in [0,120], a within proxy limits. Nominal backup j=-a/2
# keeps K invariant for dt in (0,1], because a retains sign and v+2a changes by -a*dt^2/4.
static func viable(v: float,a: float,lim: Dictionary) -> bool:
	return v>=0.0 and v<=120.0 and v+2.0*a>=0.0 and v+2.0*a<=120.0 and a>=float(lim.min_a) and a<=float(lim.max_a)

# Continuous bounds, including interior speed extremum. No clamping plant state.
static func interval(v: float,a: float,j: float,t: float,lim: Dictionary) -> bool:
	var av: float=a+j*t
	var vv: float=v+a*t+0.5*j*t*t
	if absf(j)>float(lim.max_jerk) or minf(a,av)<float(lim.min_a) or maxf(a,av)>float(lim.max_a) or minf(v,vv)<0.0 or maxf(v,vv)>120.0: return false
	if j!=0.0:
		var root: float=-a/j
		if root>0.0 and root<t:
			var ext: float=v+a*root+0.5*j*root*root
			if ext<0.0 or ext>120.0: return false
	return true

# Check every corner of bounded errors and first-interval jerk disturbance.
# At any time, speed and acceleration are affine in these errors, so corners suffice.
static func robust_first(v: float,a: float,j: float,t: float,lim: Dictionary,ev: float,ea: float,w: float) -> bool:
	for sv in [-1.0,1.0]:
		for sa in [-1.0,1.0]:
			var x: float=v+sv*ev
			var y: float=a+sa*ea
			# Preserve the original two-second nominal arm for every state in the box.
			if not interval(x,y,j,2.0,lim): return false
			for sw in [-1.0,1.0]:
				var d: float=j+sw*w
				if not interval(x,y,d,t,lim): return false
				if not viable(x+y*t+0.5*d*t*t,y+d*t,lim): return false
	return true

static func targets(v: float,a: float,r: float,lim: Dictionary) -> Array[float]:
	var out: Array[float]=[0.0,clampf(2.0*(r-v)-2.0*a,float(lim.min_a),float(lim.max_a))]
	for i in range(9): out.append(lerpf(float(lim.min_a),float(lim.max_a),i/8.0))
	return out

# Current reference only, held over prediction horizon. Two independently chosen
# commands (first dt, then 1s). Exact finite-grid search, not a continuous QP.
static func command(kind: String,v: float,a: float,r: float,dt: float,wet: float,ev: float=0.0,ea: float=0.0,w: float=0.0) -> Dictionary:
	var out: Dictionary={"ok":false,"reason":"no_feasible_candidate","motion_authorized":false,"sporting_ready":false}
	var lim: Dictionary=L.limits(wet)
	if lim.is_empty() or not is_finite(v) or not is_finite(a) or not is_finite(r) or r<0.0 or r>120.0 or not is_finite(dt) or dt<0.05 or dt>1.0 or not is_finite(ev) or not is_finite(ea) or not is_finite(w) or minf(ev,minf(ea,w))<0.0: return out
	if kind=="e13" or kind=="damped":
		var target: float=clampf(0.5*(r-v) if kind=="e13" else 2.0*(r-v)-2.0*a,float(lim.min_a),float(lim.max_a))
		var p: Dictionary=L.candidate(v,a,target,wet)
		if p.within_proxy_limits: out.merge({"ok":true,"j":p.jerk_proxy_mps3,"target":target,"observed_a":a,"reason":"feedback"},true)
		return out
	if kind!="mpc": return out
	var best: float=INF
	for target in targets(v,a,r,lim):
		var j: float=(target-a)/2.0
		if not robust_first(v,a,j,dt,lim,ev,ea,w): continue
		var v1: float=v+a*dt+0.5*j*dt*dt
		var a1: float=a+j*dt
		for t2 in targets(v1,a1,r,lim):
			var j2: float=(t2-a1)/2.0
			if not interval(v1,a1,j2,2.0,lim): continue
			var v2: float=v1+a1+0.5*j2
			var a2: float=a1+j2
			if not viable(v2,a2,lim): continue
			var cost: float=dt*(pow(v1-r,2)+0.15*a1*a1+0.03*j*j)+3.0*pow(v2-r,2)+1.5*a2*a2+0.03*j2*j2
			if cost<best-1e-10:
				best=cost
				out.merge({"ok":true,"j":j,"j2":j2,"target":target,"observed_a":a,"cost":cost,"reason":"mpc_grid"},true)
	return out

# Privileged laboratory gate, NOT a controller input. Keep the chosen jerk;
# do not clip, reset state, or bypass original exact-arm/actual-interval veto.
static func execute(x: Dictionary,c: Dictionary,dt: float,wet: float,d: float) -> Dictionary:
	if c.get("ok")!=true: return {"ok":false,"reason":"controller_unavailable","state":x.duplicate(true),"motion_authorized":false,"sporting_ready":false}
	var target: float=float(c.target) if float(c.observed_a)==float(x.a) else float(x.a)+2.0*float(c.j)
	var arm: Dictionary=L.candidate(x.v,x.a,target,wet)
	var result: Dictionary=E13.execute(x,arm,dt,wet,d)
	result["arm"]=arm
	return result
