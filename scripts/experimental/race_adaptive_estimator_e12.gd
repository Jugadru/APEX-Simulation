extends RefCounted
## E1.2 experimental causal selector. Prediction error is not physical clearance.
const E1=preload("res://scripts/experimental/race_causal_estimator_e1.gd")
const MIN_SCORES: int=3
const WIN_STREAK: int=2
const IMPROVEMENT: float=0.15
const MARGIN_M: float=0.002

# Twice modified Gram-Schmidt on normalized time. SVD reference in Python.
static func qr_fit(samples: Array, degree: int) -> Dictionary:
	if degree not in [2,3] or samples.size()<degree+1 or samples.size()>11: return {"valid":false}
	var end: Dictionary=samples[-1]
	var span: float=float(end.t)-float(samples[0].t)
	if span<=0.0 or not is_finite(span): return {"valid":false}
	var n: int=degree+1
	var q: Array=[]
	var r: Array=[]
	var y: Array=[]
	for p in samples: y.append(float(p.x)-float(end.x))
	for i in range(n):
		var row: Array=[]
		row.resize(n)
		row.fill(0.0)
		r.append(row)
	for j in range(n):
		var col: Array=[]
		for p in samples: col.append(pow((float(p.t)-float(end.t))/span,j))
		for pass_id in range(2):
			for i in range(j):
				var dot: float=0.0
				for k in range(col.size()): dot+=float(q[i][k])*float(col[k])
				r[i][j]+=dot
				for k in range(col.size()): col[k]-=dot*float(q[i][k])
		var norm: float=0.0
		for x in col: norm+=float(x)*float(x)
		norm=sqrt(norm)
		if not is_finite(norm) or norm<1e-10: return {"valid":false}
		r[j][j]=norm
		for k in range(col.size()): col[k]/=norm
		q.append(col)
	var c: Array=[]
	c.resize(n)
	c.fill(0.0)
	for i in range(n-1,-1,-1):
		var rhs: float=0.0
		for k in range(y.size()): rhs+=float(q[i][k])*float(y[k])
		for j in range(i+1,n): rhs-=float(r[i][j])*float(c[j])
		c[i]=rhs/float(r[i][i])
	var residuals: Array=[]
	for p in samples:
		var u: float=(float(p.t)-float(end.t))/span
		var value: float=0.0
		for j in range(n): value+=float(c[j])*pow(u,j)
		residuals.append(absf(float(p.x)-float(end.x)-value))
	residuals.sort()
	var m: int=residuals.size()
	var med: float=0.5*(float(residuals[floori(float(m-1)/2.0)])+float(residuals[floori(float(m)/2.0)]))
	var out: Dictionary=E1._state(float(end.x)+float(c[0]),float(c[1])/span,2.0*float(c[2])/(span*span))
	out["median_abs_fit_residual_m"]=med
	return out

static func initial() -> Dictionary:
	return {"t":null,"raw_x":null,"keys":[],"prior":{},"scores":{},"count":0,"incumbent":"baseline","challenger":"","streak":0,"switches":0}

static func _rank(keys: Array,scores: Dictionary,incumbent: String) -> String:
	var best: String=incumbent
	for k in keys:
		if float(scores[k])<float(scores[best]): best=k
	return best

# Selection based only on realized one-step position prediction errors.
# Reset evidence on availability change or interruption; no future or truth input.
static func choose(s: Dictionary) -> void:
	if int(s.count)<MIN_SCORES:
		s.challenger=""
		s.streak=0
		return
	var best: String=_rank(s.keys,s.scores,s.incumbent)
	if best==s.incumbent or float(s.scores[best])+MARGIN_M>=(1.0-IMPROVEMENT)*float(s.scores[s.incumbent]):
		s.challenger=""
		s.streak=0
		return
	if best==s.challenger: s.streak+=1
	else:
		s.challenger=best
		s.streak=1
	if s.streak>=WIN_STREAK:
		s.incumbent=best
		s.switches+=1
		s.challenger=""
		s.streak=0

static func advance(previous: Dictionary, history: Array) -> Dictionary:
	var out: Dictionary={"ok":true,"valid":false,"qualified":false,"selected":"","methods":{},"state":initial(),"motion_authorized":false,"sporting_ready":false}
	if previous.t!=null and not history.is_empty() and history[-1] is Dictionary and E1._num(history[-1].get("t")) and float(history[-1].t)<=float(previous.t):
		out.ok=false
		out.state=previous.duplicate(true)
		return out
	var base: Dictionary=E1.estimate(history)
	if not base.valid: return out
	var t: float=float(history[-1].t)
	var raw: float=float(history[-1].x)
	var extended: Array=history.slice(history.size()-int(base.extended_sample_count))
	var methods: Dictionary={"baseline":base.methods.baseline,"endpoint":base.methods.endpoint,"qr2":qr_fit(extended,2),"qr3":qr_fit(extended,3),"abg":base.methods.abg}
	var keys: Array=[]
	for k in methods:
		if methods[k].valid: keys.append(k)
	var s: Dictionary=initial()
	var continuous: bool=previous.t!=null and extended.size()>=3 and absf(float(history[-2].t)-float(previous.t))<=1e-9 and float(history[-2].x)==float(previous.raw_x)
	if continuous:
		s.switches=previous.switches
		if previous.keys==keys:
			s=previous.duplicate(true)
			var dt: float=t-float(previous.t)
			for k in keys:
				var p: Dictionary=previous.prior[k]
				var prediction: float=float(p.s)+float(p.v)*dt+0.5*float(p.a)*dt*dt
				var error: float=absf(raw-prediction)
				s.scores[k]=error if int(s.count)==0 else 0.65*float(s.scores[k])+0.35*error
			s.count+=1
			choose(s)
	# Otherwise a new validation episode starts from baseline, not a guessed winner.
	s.t=t
	s.raw_x=raw
	s.keys=keys
	s.prior={}
	for k in keys: s.prior[k]=methods[k].duplicate(true)
	out.valid=true
	out.qualified=int(s.count)>=MIN_SCORES
	out.selected=s.incumbent
	out.methods=methods
	out.state=s
	out["selected_state"]=methods[s.incumbent].duplicate(true)
	out["noise_proxy_m"]=methods.qr2.get("median_abs_fit_residual_m") if extended.size()>=4 else null
	out["motion_change_proxy_mps2"]=null
	if extended.size()>=4:
		var old: Dictionary=E1._three(extended,extended.size()-4)
		out.motion_change_proxy_mps2=absf(float(base.methods.baseline.a)-float(old.a))
	return out
