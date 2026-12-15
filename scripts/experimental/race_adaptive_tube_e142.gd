extends RefCounted
## Discrete switched scalar laboratory tube. No sporting authority.
const T=preload("res://scripts/experimental/race_invariant_tube_e141.gd")
const R=preload("res://scripts/experimental/race_robust_tracking_e14.gd")
const B=preload("res://scripts/experimental/race_closed_loop_e13.gd")
const L=preload("res://scripts/experimental/race_longitudinal_candidates_039r5.gd")
const HS=[0.2,0.4,1.0]
const W=0.1
const PAD=1e-8
const RATES=[[0.1, 0.65], [0.085, 0.585]]
const NORMALS=[[1.0, 0.0], [0.9807852804032304, 0.3901806440322565], [0.9238795325112867, 0.7653668647301796], [0.8314696123025452, 1.1111404660392044], [0.7071067811865476, 1.414213562373095], [0.5555702330196023, 1.6629392246050905], [0.38268343236508984, 1.8477590650225735], [0.19509032201612833, 1.9615705608064609], [6.123233995736766e-17, 2.0], [-0.1950903220161282, 1.9615705608064609], [-0.3826834323650897, 1.8477590650225735], [-0.555570233019602, 1.662939224605091], [-0.7071067811865475, 1.4142135623730951], [-0.8314696123025453, 1.1111404660392044], [-0.9238795325112867, 0.7653668647301798], [-0.9807852804032304, 0.3901806440322572], [-1.0, 2.4492935982947064e-16], [-0.9807852804032304, -0.3901806440322567], [-0.9238795325112868, -0.7653668647301793], [-0.8314696123025455, -1.111140466039204], [-0.7071067811865477, -1.414213562373095], [-0.5555702330196022, -1.6629392246050905], [-0.38268343236509034, -1.847759065022573], [-0.19509032201612866, -1.9615705608064606], [-1.8369701987210297e-16, -2.0], [0.1950903220161283, -1.9615705608064609], [0.38268343236509, -1.8477590650225733], [0.5555702330196018, -1.662939224605091], [0.7071067811865474, -1.4142135623730954], [0.8314696123025452, -1.1111404660392044], [0.9238795325112865, -0.7653668647301808], [0.9807852804032303, -0.39018064403225744]]
const H=[7.586661304313112, 7.44084671967569, 7.009084568476048, 6.307967228049781, 5.364438244598339, 4.21475690781861, 2.9031048267343156, 1.4798880552385645, 2.008702041411666, 3.083882438847822, 4.170828157930126, 5.185691826701644, 6.065733863002356, 6.7517563607472, 7.236329325295055, 7.51867640018289, 7.5866613043131075, 7.440846719675687, 7.009084568476046, 6.307967228049781, 5.36443824459834, 4.214756907818609, 2.903104826734321, 1.47988805523857, 2.0087020414116665, 3.0838824388478243, 4.170828157930134, 5.18569182670165, 6.065733863002359, 6.751756360747205, 7.2363293252950625, 7.518676400182895]

# Polygon reconstructed from all supporting line intersections; no reliance on
# a sampled state grid or a precomputed list of interior points.
static func vertices() -> Array:
	var vs: Array=[]
	for i in range(H.size()):
		for l in range(i+1,H.size()):
			var n: Array=NORMALS[i]
			var m: Array=NORMALS[l]
			var det: float=n[0]*m[1]-n[1]*m[0]
			if absf(det)<1e-10: continue
			var x: float=(H[i]*m[1]-n[1]*H[l])/det
			var y: float=(n[0]*H[l]-H[i]*m[0])/det
			if inside(x,y,1.0): vs.append([x,y])
	return vs
static func inside(v: float,a: float,radius: float) -> bool:
	if not is_finite(v) or not is_finite(a) or not is_finite(radius) or radius<0.0 or radius>1.0: return false
	for i in range(H.size()):
		if NORMALS[i][0]*v+NORMALS[i][1]*a>radius*H[i]+1e-9: return false
	return true
static func gains(h: float,g: int) -> Array:
	var p: float=exp(-RATES[g][0]*h)
	var q: float=exp(-RATES[g][1]*h)
	var kv: float=(1.0-p)*(1.0-q)/(h*h)
	return [kv,(2.0-p-q)/h-0.5*h*kv]
static func mode(h: float,g: int,vs: Array) -> Dictionary:
	var k: Array=gains(h,g)
	var sv: float=0.0
	var sa0: float=0.0
	var sa2: float=0.0
	var sah: float=0.0
	var sj: float=0.0
	var f_support: Array=[]
	var b_support: Array=[]
	var slack: float=INF
	for i in range(H.size()):
		var n: Array=NORMALS[i]
		var f: float=-INF
		var b: float=absf(n[0]*0.5*h*h+n[1]*h)
		for x in vs:
			var j: float=-k[0]*x[0]-k[1]*x[1]
			var y: Array=T.propagate(x[0],x[1],j,h)
			f=maxf(f,n[0]*y[0]+n[1]*y[1])
		f_support.append(f)
		b_support.append(b)
		slack=minf(slack,H[i]-f-b*(W+0.6*k[0]+0.3*k[1]))
	for x in vs:
		var j: float=-k[0]*x[0]-k[1]*x[1]
		sv=maxf(sv,T.quadratic_max(x[0],x[1],j,2.0))
		sa0=maxf(sa0,absf(x[1]))
		sa2=maxf(sa2,absf(x[1]+2.0*j))
		sah=maxf(sah,absf(x[1]+h*j))
		sj=maxf(sj,absf(j))
	return {"h":h,"g":g,"k":k,"f":f_support,"b":b_support,"slack":slack,"sv":sv,"sa0":sa0,"sa2":sa2,"sah":sah,"sj":sj}
static func margins(m: Dictionary,alpha: float,ev: float,ea: float) -> Array:
	var n: float=m.k[0]*ev+m.k[1]*ea
	var h: float=m.h
	return [alpha*m.sv+2.0*n+0.5*h*h*W+PAD,maxf(alpha*m.sa0,maxf(alpha*m.sa2+2.0*n,alpha*m.sah+h*(n+W)))+PAD,alpha*m.sj+n+W+PAD]
static func tightened(wet: float,ms: Array) -> Dictionary:
	var lim: Dictionary=L.limits(wet)
	if lim.is_empty(): return {}
	var j: float=lim.max_jerk-ms[2]
	var lo: float=maxf(lim.min_a+ms[1],-2.0*j)
	var hi: float=minf(lim.max_a-ms[1],2.0*j)
	if j<=0.0 or lo>0.0 or hi<0.0 or ms[0]>=60.0: return {}
	return {"mv":ms[0],"lo":lo,"hi":hi,"jmax":j}
static func certificate(wet_floor: float) -> Dictionary:
	if wet_floor!=0.0 and wet_floor!=1.0: return {}
	var vs: Array=vertices()
	if vs.size()<3: return {}
	var modes: Array=[]
	var ms: Array=[0.0,0.0,0.0]
	for h in HS:
		for g in range(RATES.size()):
			var m: Dictionary=mode(h,g,vs)
			if m.slack<=PAD: return {}
			modes.append(m)
			var q: Array=margins(m,1.0,0.6,0.3)
			for i in range(3): ms[i]=maxf(ms[i],q[i])
	var common: Dictionary=tightened(wet_floor,ms)
	if common.is_empty(): return {}
	return {"wet_floor":wet_floor,"modes":modes,"common":common,"margins":ms,"vertices":vs}
static func observation(v: float,a: float,commands: Array,elapsed: Array) -> Dictionary:
	if not is_finite(v) or not is_finite(a) or commands.size()!=elapsed.size() or elapsed.size()>2: return {}
	var t: float=0.0
	for i in range(elapsed.size()):
		if not HS.has(elapsed[i]) or not L._num(commands[i]): return {}
		var z: Array=T.propagate(v,a,commands[i],elapsed[i])
		v=z[0]; a=z[1]; t+=elapsed[i]
	return {"v":v,"a":a,"ev":0.2+0.1*t+0.5*W*t*t,"ea":0.1+W*t,"t":t}
static func observation_contract(obs: Dictionary) -> bool:
	for key in ["v","a","ev","ea","t"]:
		if not L._num(obs.get(key)): return false
	var t: float=obs.t
	var possible_time: bool=absf(t)<1e-12
	for h in HS:
		if absf(t-h)<1e-12: possible_time=true
		for h2 in HS:
			if absf(t-h-h2)<1e-12: possible_time=true
	return possible_time and t>=0.0 and t<=2.0 and absf(obs.ev-(0.2+0.1*t+0.5*W*t*t))<1e-12 and absf(obs.ea-(0.1+W*t))<1e-12

static func radius_for_box(ev: float,ea: float) -> float:
	var r: float=0.0
	for i in range(H.size()): r=maxf(r,(absf(NORMALS[i][0])*ev+absf(NORMALS[i][1])*ea)/H[i])
	return r
static func recover(v: float,a: float,ev: float,ea: float,c: Dictionary) -> Dictionary:
	var out: Dictionary={"ok":false,"motion_authorized":false,"sporting_ready":false}
	if c.is_empty() or not is_finite(ev) or not is_finite(ea) or ev<0.0 or ea<0.0 or ev>0.6 or ea>0.3 or not T.viable(v,a,c.common): return out
	var rad: float=radius_for_box(ev,ea)+PAD
	if rad>1.0: return out
	out.merge({"ok":true,"z":[v,a],"alpha":rad,"new_segment":true},true)
	return out
static func radius_next(m: Dictionary,alpha: float,ev: float,ea: float) -> float:
	var n: float=m.k[0]*ev+m.k[1]*ea
	var r: float=0.0
	for i in range(H.size()): r=maxf(r,(alpha*m.f[i]+m.b[i]*(W+n))/H[i])
	return r+PAD
static func possible(v: float,a: float,alpha: float,ev: float,ea: float) -> bool:
	for i in range(H.size()):
		var n: Array=NORMALS[i]
		if n[0]*v+n[1]*a>alpha*H[i]+absf(n[0])*ev+absf(n[1])*ea+PAD: return false
	return true
# Causal trend filter; no prediction of future reference from the fixture.
# Two consistent finite differences are required, avoiding extrapolation
# across a newly observed step. This changes only the nominal objective.
static func guarded_slope(current: float,previous: float,hprev: float) -> float:
	if not is_finite(current) or not is_finite(previous) or not HS.has(hprev): return 0.0
	if absf(current)>2.0 or absf(previous)>2.0 or current*previous<=0.0 or absf(current-previous)>0.35: return 0.0
	return 0.5*(current+previous)

static func targets(r: float,v: float,a: float,slope: float,c: Dictionary,adaptive: bool) -> Array:
	var ts: Array=T.grid(r,v,a,c)
	if adaptive:
		ts.append(clampf(slope,c.lo,c.hi))
		ts.append(clampf(2.0*(r-v)+slope,c.lo,c.hi))
	return ts
# Nominal common K is kept throughout. Only current arm tightening shrinks
# with certified radius and measured delay. The objective alone uses extrapolation.
static func command(z: Array,obs: Dictionary,r: float,slope: float,h: float,wet: float,alpha: float,c: Dictionary,adaptive: bool,backup: bool=false) -> Dictionary:
	var out: Dictionary={"ok":false,"motion_authorized":false,"sporting_ready":false,"reason":"unavailable"}
	if c.is_empty() or not HS.has(h) or (wet!=0.0 and wet!=1.0) or wet>c.wet_floor or not T.viable(z[0],z[1],c.common) or not is_finite(r) or r<0.0 or r>120.0 or not is_finite(slope) or not is_finite(alpha) or alpha<0.0 or alpha>1.0: return out
	for key in ["v","a","ev","ea","t"]:
		if not L._num(obs.get(key)): return out
	if not observation_contract(obs): return out
	if not possible(obs.v-z[0],obs.a-z[1],alpha,obs.ev,obs.ea): return out
	var g: int=1 if adaptive and obs.t>0.4 else 0
	var m: Dictionary=c.modes[2*HS.find(h)+g]
	var rad: float=alpha if adaptive else 1.0
	var ev: float=obs.ev if adaptive else 0.6
	var ea: float=obs.ea if adaptive else 0.3
	var next_alpha: float=radius_next(m,rad,ev,ea) if adaptive else 1.0
	if next_alpha>1.0: return out
	var arm: Dictionary=tightened(c.wet_floor,margins(m,rad,ev,ea))
	if arm.is_empty(): return out
	var sp: float=clampf(slope,-2.0,2.0) if adaptive else 0.0
	var r1: float=clampf(r+sp*h,0.0,120.0)
	var r2: float=clampf(r+sp*(h+1.0),0.0,120.0)
	var best: float=INF
	for t in ([0.0] if backup else targets(r1,z[0],z[1],sp,arm,adaptive)):
		var u: float=(t-z[1])/2.0
		if not T.nominal_arm(z[0],z[1],u,arm): continue
		var z1: Array=T.propagate(z[0],z[1],u,h)
		if not T.viable(z1[0],z1[1],c.common): continue
		for t2 in ([0.0] if backup else targets(r2,z1[0],z1[1],sp,c.common,adaptive)):
			var u2: float=(t2-z1[1])/2.0
			if not T.nominal_arm(z1[0],z1[1],u2,c.common): continue
			var z2: Array=T.propagate(z1[0],z1[1],u2,1.0)
			if not T.viable(z2[0],z2[1],c.common): continue
			var cost: float=h*(pow(z1[0]-r1,2)+0.15*pow(z1[1]-sp,2)+0.03*u*u)+3.0*pow(z2[0]-r2,2)+1.5*pow(z2[1]-sp,2)+0.03*u2*u2
			if cost<best-1e-10:
				best=cost
				var j: float=u-m.k[0]*(obs.v-z[0])-m.k[1]*(obs.a-z[1])
				out.merge({"ok":true,"u":u,"u2":u2,"j":j,"next_z":z1,"next_alpha":next_alpha,"gain":g,"cost":cost,"r1":r1,"r2":r2,"arm":arm,"reason":"backup" if backup else "adaptive_grid"},true)
	return out
# True state only for privileged lab verification, never for controller choice.
static func execute(x: Dictionary,z: Array,obs: Dictionary,cmd: Dictionary,h: float,wet: float,alpha: float,c: Dictionary,d: float,adaptive: bool) -> Dictionary:
	var reject: Dictionary={"ok":false,"state":x.duplicate(true),"motion_authorized":false,"sporting_ready":false,"reason":"certificate_veto"}
	if c.is_empty() or not HS.has(h) or wet>c.wet_floor or (wet!=0.0 and wet!=1.0) or cmd.get("ok")!=true or not B._valid_state(x) or not is_finite(d) or absf(d)>W or not T.viable(z[0],z[1],c.common): return reject
	for key in ["u","j","next_alpha","gain"]:
		if not L._num(cmd.get(key)): return reject
	for key in ["v","a","ev","ea","t"]:
		if not L._num(obs.get(key)): return reject
	if not observation_contract(obs) or not inside(x.v-z[0],x.a-z[1],alpha) or absf(obs.v-x.v)>obs.ev+1e-10 or absf(obs.a-x.a)>obs.ea+1e-10: return reject
	var g: int=1 if adaptive and obs.t>0.4 else 0
	var m: Dictionary=c.modes[2*HS.find(h)+g]
	var rad: float=alpha if adaptive else 1.0
	var ev: float=obs.ev if adaptive else 0.6
	var ea: float=obs.ea if adaptive else 0.3
	var na: float=radius_next(m,rad,ev,ea) if adaptive else 1.0
	var arm: Dictionary=tightened(c.wet_floor,margins(m,rad,ev,ea))
	var z1: Array=T.propagate(z[0],z[1],cmd.u,h)
	if na>1.0 or cmd.next_alpha!=na or cmd.gain!=g or cmd.get("next_z")!=z1 or cmd.j!=cmd.u-m.k[0]*(obs.v-z[0])-m.k[1]*(obs.a-z[1]) or arm.is_empty() or not T.nominal_arm(z[0],z[1],cmd.u,arm) or not T.viable(z1[0],z1[1],c.common): return reject
	var actual: Dictionary=R.execute(x,{"ok":true,"j":cmd.j,"observed_a":obs.a,"target":obs.a+2.0*cmd.j},h,wet,d)
	if not actual.ok: return actual
	if not inside(actual.state.v-z1[0],actual.state.a-z1[1],na): return reject
	return actual
