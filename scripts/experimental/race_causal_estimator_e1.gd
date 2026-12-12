extends RefCounted
## E1: causal progress-equivalent estimation; no sporting authority.
const METHODS: Array[String]=["baseline","endpoint","quadratic","cubic","abg"]
const SEAM_TOL: float=0.000001

static func _num(x: Variant) -> bool:
	return (x is int or x is float) and is_finite(float(x))

static func _state(s: float,v: float,a: float) -> Dictionary:
	return {"valid":is_finite(s) and is_finite(v) and is_finite(a),"s":s,"v":v,"a":a}

static func _fit(samples: Array,degree: int) -> Dictionary:
	if samples.size()<degree+1: return {"valid":false}
	var n: int=degree+1
	var end: Dictionary=samples[-1]
	var scale: float=float(end.t)-float(samples[0].t)
	var m: Array=[]
	for i in range(n):
		var row: Array=[]
		for j in range(n+1): row.append(0.0)
		m.append(row)
	for p in samples:
		var u: float=(float(p.t)-float(end.t))/scale
		var y: float=float(p.x)-float(end.x)
		for i in range(n):
			for j in range(n): m[i][j]+=pow(u,i+j)
			m[i][n]+=pow(u,i)*y
	for i in range(n):
		var pivot: int=i
		for j in range(i+1,n):
			if absf(m[j][i])>absf(m[pivot][i]): pivot=j
		if absf(m[pivot][i])<1e-12: return {"valid":false}
		var tmp: Array=m[i]
		m[i]=m[pivot]
		m[pivot]=tmp
		var divisor: float=m[i][i]
		for j in range(i,n+1): m[i][j]/=divisor
		for k in range(n):
			if k==i: continue
			var factor: float=m[k][i]
			for j in range(i,n+1): m[k][j]-=factor*m[i][j]
	return _state(float(end.x)+float(m[0][n]),float(m[1][n])/scale,2.0*float(m[2][n])/(scale*scale))

static func _three(samples: Array,offset: int) -> Dictionary:
	var p: Dictionary=samples[offset]
	var q: Dictionary=samples[offset+1]
	var r: Dictionary=samples[offset+2]
	var d0: float=float(q.t)-float(p.t)
	var d1: float=float(r.t)-float(q.t)
	var v0: float=(float(q.x)-float(p.x))/d0
	var v1: float=(float(r.x)-float(q.x))/d1
	var a: float=(v1-v0)/(0.5*(d0+d1))
	return {"s":float(r.x),"v":v1,"a":a,"dt":d1,"raw_ok":v0>=0.0 and v0<=120.0 and v1>=0.0 and v1<=120.0}

static func estimate(history: Array) -> Dictionary:
	var out: Dictionary={"valid":false,"reason":"invalid_history","methods":{},"motion_authorized":false,"sporting_ready":false}
	if history.size()<1 or history.size()>11: return out
	var last: float=0.0
	for i in range(history.size()):
		var p: Variant=history[i]
		if not p is Dictionary or not _num(p.get("t")) or not _num(p.get("x")) or not p.get("active") is bool: return out
		var t: float=float(p.t)
		if i>0 and (t-last<0.05-1e-9 or t-last>1.000001): return out
		last=t
	var suffix: Array=[]
	for i in range(history.size()-1,-1,-1):
		var p: Dictionary=history[i]
		if not p.active or last-float(p.t)>2.000001: break
		suffix.push_front(p)
	out.reason="insufficient_contiguous_history"
	if suffix.size()<3: return out
	var b: Dictionary=_three(suffix,suffix.size()-3)
	if not b.raw_ok:
		out.reason="invalid_ego_motion"
		return out
	out.valid=true
	out.reason="diagnostic_only"
	out["observed_until_s"]=last
	out["sample_count"]=suffix.size()
	out.methods["baseline"]=_state(b.s,b.v,b.a)
	out.methods["endpoint"]=_state(b.s,b.v+0.5*b.a*b.dt,b.a)
	# Never fit across a negative or out-of-range older observed interval.
	# Last-three baseline/endpoint remain unchanged.
	var extended: Array=suffix.duplicate()
	while extended.size()>3:
		var bad: int=-1
		for i in range(1,extended.size()):
			var interval: float=float(extended[i].t)-float(extended[i-1].t)
			var speed: float=(float(extended[i].x)-float(extended[i-1].x))/interval
			if not is_finite(speed) or speed<0.0 or speed>120.0: bad=i
		if bad<0: break
		extended=extended.slice(bad)
	out["extended_sample_count"]=extended.size()
	out.methods["quadratic"]=_fit(extended,2)
	out.methods["cubic"]=_fit(extended,3)
	var first: Dictionary=_three(extended,0)
	var s: float=first.s
	var v: float=first.v+0.5*first.a*first.dt
	var a: float=first.a
	# Fixed, untuned alpha-beta-gamma gains; restart on every bounded suffix.
	for i in range(3,extended.size()):
		var dt: float=float(extended[i].t)-float(extended[i-1].t)
		s+=v*dt+0.5*a*dt*dt
		v+=a*dt
		var residual: float=float(extended[i].x)-s
		s+=0.65*residual
		v+=0.35*residual/dt
		a+=2.0*0.08*residual/(dt*dt)
	out.methods["abg"]=_state(s,v,a)
	return out
