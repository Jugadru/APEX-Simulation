extends RefCounted
## Fixed-cadence scalar laboratory tube. No sporting or geometric authority.
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const E14=preload("res://scripts/experimental/race_robust_tracking_e14.gd")
const N=50
const PAD=1e-8

static func support(gens: Array, v: float, a: float) -> float:
	var s: float=0.0
	for g in gens: s+=absf(v*g[0]+a*g[1])
	return s

static func quadratic_max(v: float,a: float,j: float,t: float) -> float:
	var m: float=maxf(absf(v),absf(v+a*t+0.5*j*t*t))
	if j!=0.0:
		var root: float=-a/j
		if root>0.0 and root<t: m=maxf(m,absf(v+a*root+0.5*j*root*root))
	return m

# Error e = actual minus nominal; control j = u - K*(estimate - nominal).
# Observation propagates bounded error for at most lag ticks, fixed dt.
# F=A-BK has two stable poles. Z=sum_{k=0}^{N-1} F^k B D + T,
# with eigenbox T satisfying F*T + F^N B D subset T. No sampled proof.
static func certificate(dt: float,wet: float,lag: int,nv: float=0.2,na: float=0.1,w: float=0.1) -> Dictionary:
	var lim: Dictionary=L.limits(wet)
	if lim.is_empty() or not is_finite(dt) or dt<0.05 or dt>1.0 or lag<0 or lag>2: return {}
	for q in [nv,na,w]:
		if not is_finite(q) or q<0.0 or q>1.0: return {}
	var t: float=dt*lag
	var ev: float=nv+t*na+0.5*w*t*t
	var ea: float=na+w*t
	var p: float=exp(-0.4*dt)
	var q: float=exp(-dt)
	var kv: float=(1.0-p)*(1.0-q)/(dt*dt)
	var ka: float=(2.0-p-q)/dt-0.5*dt*kv
	var b0: float=0.5*dt*dt
	var b1: float=dt
	var f00: float=1.0-b0*kv
	var f01: float=dt-b0*ka
	var f10: float=-b1*kv
	var f11: float=1.0-b1*ka
	var e1: float=(p-f00)/f01
	var e2: float=(q-f00)/f01
	var n: float=kv*ev+ka*ea
	var d: float=w+n
	var g: Array=[b0*d,b1*d]
	var gs: Array=[]
	for i in range(N):
		gs.append(g)
		g=[f00*g[0]+f01*g[1],f10*g[0]+f11*g[1]]
	var c1: float=(g[1]-e2*g[0])/(e1-e2)
	var c2: float=g[0]-c1
	var h1: float=absf(c1)/(1.0-p)+PAD
	var h2: float=absf(c2)/(1.0-q)+PAD
	gs.append([h1,e1*h1])
	gs.append([h2,e2*h2])
	# Full original two-second requested arm; actual disturbance only over dt.
	# Bound continuous speed via analytic maxima of each generator's polynomial.
	var mv: float=0.0
	for z in gs: mv+=quadratic_max(z[0],z[1],-kv*z[0]-ka*z[1],2.0)
	mv+=2.0*n+0.5*dt*dt*w+PAD
	# Acceleration support is convex in time, so endpoints suffice.
	var ma: float=maxf(support(gs,0.0,1.0),support(gs,-2.0*kv,1.0-2.0*ka)+2.0*n)
	ma=maxf(ma,support(gs,-dt*kv,1.0-dt*ka)+dt*(n+w))+PAD
	var mj: float=support(gs,kv,ka)+n+w+PAD
	var jmax: float=float(lim.max_jerk)-mj
	var lo: float=maxf(float(lim.min_a)+ma,-2.0*jmax)
	var hi: float=minf(float(lim.max_a)-ma,2.0*jmax)
	if jmax<=0.0 or lo>0.0 or hi<0.0 or mv>=60.0: return {}
	var normals: Array=[]
	for gen in gs:
		var norm: float=absf(gen[0])+absf(gen[1])
		if norm>0.0:
			var nx: float=-gen[1]/norm
			var ny: float=gen[0]/norm
			normals.append([nx,ny,support(gs,nx,ny)])
	return {"normals":normals,"dt":dt,"wet":wet,"lag":lag,"nv":nv,"na":na,"w":w,"ev":ev,"ea":ea,"kv":kv,"ka":ka,"p":p,"q":q,"gens":gs,"mv":mv,"ma":ma,"mj":mj,"lo":lo,"hi":hi,"jmax":jmax}

static func viable(v: float,a: float,c: Dictionary) -> bool:
	return not c.is_empty() and is_finite(v) and is_finite(a) and v>=c.mv and v<=120.0-c.mv and v+2.0*a>=c.mv and v+2.0*a<=120.0-c.mv and a>=c.lo and a<=c.hi

static func nominal_arm(v: float,a: float,j: float,c: Dictionary) -> bool:
	if absf(j)>c.jmax or minf(a,a+2.0*j)<c.lo or maxf(a,a+2.0*j)>c.hi: return false
	var s0: float=v
	var s1: float=v+2.0*a+2.0*j
	var low: float=minf(s0,s1)
	var high: float=maxf(s0,s1)
	if j!=0.0:
		var t: float=-a/j
		if t>0.0 and t<2.0:
			var x: float=v+a*t+0.5*j*t*t
			low=minf(low,x)
			high=maxf(high,x)
	return low>=c.mv and high<=120.0-c.mv

static func propagate(v: float,a: float,j: float,t: float) -> Array:
	return [v+a*t+0.5*j*t*t,a+j*t]

# Causal compensation only using actually issued commands (no future states).
static func estimate(v: float,a: float,commands: Array,c: Dictionary) -> Dictionary:
	if c.is_empty() or not is_finite(v) or not is_finite(a) or commands.size()>c.lag: return {}
	for j in commands:
		if not L._num(j): return {}
		var n: Array=propagate(v,a,float(j),c.dt)
		v=n[0]
		a=n[1]
	return {"v":v,"a":a}

# 2D zonotope halfspaces: normals perpendicular to generators. Check an
# entire axis-aligned observation-error box, not just its center.
static func contains_box(v: float,a: float,ev: float,ea: float,c: Dictionary) -> bool:
	if c.is_empty() or not is_finite(v) or not is_finite(a) or not is_finite(ev) or not is_finite(ea) or minf(ev,ea)<0.0: return false
	for h in c.normals:
		if absf(h[0]*v+h[1]*a)+absf(h[0])*ev+absf(h[1])*ea>h[2]+1e-12: return false
	return true

# Recovery may start an independent diagnostic segment, not splice old plans.
# The estimate box must fit in the certified tube at the proposed center.
static func recover(v: float,a: float,ev: float,ea: float,c: Dictionary) -> Dictionary:
	if not viable(v,a,c) or ev>c.ev or ea>c.ea or not contains_box(0.0,0.0,ev,ea,c): return {"ok":false,"motion_authorized":false,"sporting_ready":false}
	return {"ok":true,"v":v,"a":a,"new_segment":true,"motion_authorized":false,"sporting_ready":false}

# Membership in the Minkowski sum Z + measurement-error box. Reject
# inconsistent observations without consulting the true plant state.
static func possible_observation(v: float,a: float,c: Dictionary) -> bool:
	if absf(v)>support(c.gens,1.0,0.0)+c.ev+1e-12 or absf(a)>support(c.gens,0.0,1.0)+c.ea+1e-12: return false
	for h in c.normals:
		if absf(h[0]*v+h[1]*a)>h[2]+absf(h[0])*c.ev+absf(h[1])*c.ea+1e-12: return false
	return true

static func grid(r: float,v: float,a: float,c: Dictionary) -> Array:
	var ts: Array=[0.0,clampf(2.0*(r-v)-2.0*a,c.lo,c.hi)]
	for i in range(9): ts.append(lerpf(c.lo,c.hi,i/8.0))
	return ts

# Nominal two-move MPC with tightened constraints and recursively feasible
# backup u=-a/2. The nominal center is propagated, never reset per observation.
static func command(v: float,a: float,vh: float,ah: float,r: float,c: Dictionary,backup: bool=false) -> Dictionary:
	var out: Dictionary={"ok":false,"motion_authorized":false,"sporting_ready":false,"reason":"unavailable"}
	if not viable(v,a,c) or not is_finite(vh) or not is_finite(ah) or not is_finite(r) or r<0.0 or r>120.0: return out
	if not possible_observation(vh-v,ah-a,c): return out
	var best: float=INF
	var ts: Array=[0.0] if backup else grid(r,v,a,c)
	for target in ts:
		var u: float=(target-a)/2.0
		if not nominal_arm(v,a,u,c): continue
		var z: Array=propagate(v,a,u,c.dt)
		if not viable(z[0],z[1],c): continue
		var ts2: Array=[0.0] if backup else grid(r,z[0],z[1],c)
		for t2 in ts2:
			var u2: float=(t2-z[1])/2.0
			if not nominal_arm(z[0],z[1],u2,c): continue
			var z2: Array=propagate(z[0],z[1],u2,1.0)
			if not viable(z2[0],z2[1],c): continue
			var cost: float=c.dt*(pow(z[0]-r,2)+0.15*z[1]*z[1]+0.03*u*u)+3.0*pow(z2[0]-r,2)+1.5*z2[1]*z2[1]+0.03*u2*u2
			if cost<best-1e-10:
				best=cost
				out.merge({"ok":true,"u":u,"u2":u2,"cost":cost,"next_v":z[0],"next_a":z[1],"j":u-c.kv*(vh-v)-c.ka*(ah-a),"observed_a":ah,"target":ah+2.0*(u-c.kv*(vh-v)-c.ka*(ah-a)),"reason":"backup" if backup else "tube_grid"},true)
	return out

# Privileged lab oracle: original E14/E13 gate remains authoritative. Actual
# error/envelope violations are fail-closed, not a sensor available in game.
static func execute(x: Dictionary,v: float,a: float,vh: float,ah: float,cmd: Dictionary,c: Dictionary,d: float) -> Dictionary:
	var reject: Dictionary={"ok":false,"state":x.duplicate(true),"motion_authorized":false,"sporting_ready":false,"reason":"certificate_veto"}
	if c.is_empty() or cmd.get("ok")!=true or not is_finite(d) or absf(d)>c.w or not viable(v,a,c) or not B._valid_state(x) or not is_finite(vh) or not is_finite(ah): return reject
	for key in ["u","next_v","next_a","j"]:
		if not L._num(cmd.get(key)): return reject
	if not contains_box(float(x.v)-v,float(x.a)-a,0.0,0.0,c) or absf(vh-float(x.v))>c.ev+1e-10 or absf(ah-float(x.a))>c.ea+1e-10: return reject
	if not nominal_arm(v,a,cmd.u,c): return reject
	var z: Array=propagate(v,a,cmd.u,c.dt)
	if not viable(z[0],z[1],c) or cmd.next_v!=z[0] or cmd.next_a!=z[1] or cmd.j!=cmd.u-c.kv*(vh-v)-c.ka*(ah-a): return reject
	# Preserve exact original gate, not rounded/rebased state.
	var arm: Dictionary={"ok":true,"j":cmd.j,"observed_a":ah,"target":ah+2.0*cmd.j}
	var step: Dictionary=E14.execute(x,arm,c.dt,c.wet,d)
	if not step.ok: return step
	if not contains_box(float(step.state.v)-z[0],float(step.state.a)-z[1],0.0,0.0,c): return reject
	return step
