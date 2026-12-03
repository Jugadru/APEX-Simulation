extends RefCounted
## Stage39 REV4: complete declared laboratory roster, synchronized cubic pieces.
## Integer millisecond time contract; no runtime or sporting authorization.
const Q=preload("res://scripts/experimental/race_curved_footprint_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
const C=preload("res://scripts/experimental/race_continuous_footprint_039.gd")
const MAX_TIME_MS: int=86400000
const MAX_SEGMENTS: int=128
const MAX_WORK: int=262144

static func _result(status: String,reason: String,pairs: int,expected: int,work: int,lower: float,veto: Array,window: Array) -> Dictionary:
	return {"status":status,"reason":reason,"certified":status=="separated","pairs_completed":pairs,"pairs_expected":expected,"intervals":work,"minimum_margin_lower_m":lower,"veto_pair":veto,"veto_window_ms":window,"motion_authorized":false,"sporting_ready":false,"unit":"laboratory_m"}

static func _valid_car(car: Dictionary,start_ms: int,end_ms: int) -> bool:
	if not car.get("id",null) is String or str(car.id).strip_edges().is_empty() or not car.get("body",null) is Dictionary or not car.get("segments",null) is Array:
		return false
	if not F._valid_body(car.body) or float(car.body.length_m)>C.MAX_LAB_MAGNITUDE_M or float(car.body.width_m)>C.MAX_LAB_MAGNITUDE_M or car.segments.is_empty() or car.segments.size()>MAX_SEGMENTS:
		return false
	var cursor: int=start_ms
	var previous: Dictionary={}
	for raw in car.segments:
		if not raw is Dictionary:
			return false
		var s: Dictionary=raw
		if not s.get("start_ms",null) is int or not s.get("end_ms",null) is int or not s.get("curve",null) is Dictionary:
			return false
		if s.start_ms!=cursor or s.end_ms<=cursor or s.end_ms>end_ms or not Q._valid_curve(s.curve):
			return false
		if not previous.is_empty():
			# Exact C0 position and explicit unwrapped yaw continuity.
			for key in ["x","y","yaw_rad"]:
				if float(previous[key][3])!=float(s.curve[key][0]):
					return false
		previous=s.curve
		cursor=s.end_ms
	return cursor==end_ms

static func _split(v: Array,t: float) -> Array:
	var a: float=lerpf(float(v[0]),float(v[1]),t)
	var b: float=lerpf(float(v[1]),float(v[2]),t)
	var c: float=lerpf(float(v[2]),float(v[3]),t)
	var d: float=lerpf(a,b,t)
	var e: float=lerpf(b,c,t)
	var m: float=lerpf(d,e,t)
	return [[float(v[0]),a,d,m],[m,e,c,float(v[3])]]

# Restrict the original polynomial to an absolute time subinterval, with
# identical normalized time on both bodies. No refitting or sampling.
static func _crop(s: Dictionary,lo: int,hi: int) -> Dictionary:
	var a: float=float(lo-int(s.start_ms))/float(int(s.end_ms)-int(s.start_ms))
	var b: float=float(hi-int(s.start_ms))/float(int(s.end_ms)-int(s.start_ms))
	var result: Dictionary={"unit":"laboratory_m","provenance":s.curve.provenance}
	for key in ["x","y","yaw_rad"]:
		var v: Array=s.curve[key]
		var left: Array=v if b==1.0 else _split(v,b)[0]
		result[key]=left.duplicate() if a==0.0 else _split(left,a/b)[1]
	return result

# Additional scale-aware reserve for finite precision in restriction.
# This is an engineering guard, not directed-rounding arithmetic.
static func _crop_guard(a: Dictionary,b: Dictionary) -> float:
	var scale: float=1.0
	for car in [a,b]:
		var body: Dictionary=car.body
		var radius: float=0.5*sqrt(float(body.length_m)*float(body.length_m)+float(body.width_m)*float(body.width_m))
		scale+=radius
		for s in car.segments:
			for i in range(4):
				scale+=absf(float(s.curve.x[i]))+absf(float(s.curve.y[i]))+radius*absf(float(s.curve.yaw_rad[i]))
	return 0.0000001+0.000000000001*scale

# Caller supplies independently expected IDs; completeness is relative to
# that declared set only. Audit every unordered pair over the full horizon.
# No pruning, no partial acceptance, no extrapolation or discontinuous seams.
static func audit(roster: Array,expected_ids: Array,start_ms: int,end_ms: int,gap_m: float=0.5,max_depth: int=14,work_budget: int=MAX_WORK) -> Dictionary:
	var invalid: Dictionary=_result("invalid","input_contract",0,0,0,-INF,[],[])
	if start_ms<0 or end_ms>MAX_TIME_MS or end_ms<=start_ms or roster.size()<2 or roster.size()>24 or expected_ids.size()!=roster.size():
		return invalid
	if not is_finite(gap_m) or gap_m<0.0 or gap_m>C.MAX_LAB_MAGNITUDE_M or max_depth<0 or max_depth>C.MAX_DEPTH or work_budget<1 or work_budget>MAX_WORK:
		return invalid
	var by_id: Dictionary={}
	for raw in roster:
		if not raw is Dictionary or not _valid_car(raw,start_ms,end_ms):
			return invalid
		if by_id.has(raw.id):
			return invalid
		by_id[raw.id]=raw
	var ids: Array=[]
	for id in expected_ids:
		if not id is String or not by_id.has(id) or id in ids:
			return invalid
		ids.append(id)
	ids.sort()
	var expected: int=ids.size()*(ids.size()-1)>>1
	var completed: int=0
	var work: int=0
	var minimum: float=INF
	for i in range(ids.size()):
		for j in range(i+1,ids.size()):
			var a: Dictionary=by_id[ids[i]]
			var b: Dictionary=by_id[ids[j]]
			var pair: Array=[ids[i],ids[j]]
			var ia: int=0
			var ib: int=0
			var lo: int=start_ms
			var reserve: float=_crop_guard(a,b)
			if gap_m+reserve>C.MAX_LAB_MAGNITUDE_M:
				return _result("uncertified","numeric_domain",completed,expected,work,-INF,pair,[lo,end_ms])
			while lo<end_ms:
				var sa: Dictionary=a.segments[ia]
				var sb: Dictionary=b.segments[ib]
				var hi: int=mini(int(sa.end_ms),int(sb.end_ms))
				if work>=work_budget:
					return _result("uncertified","work_budget",completed,expected,work,-INF,pair,[lo,hi])
				var verdict: Dictionary=Q.certify(_crop(sa,lo,hi),_crop(sb,lo,hi),a.body,b.body,gap_m+reserve,max_depth,mini(Q.MAX_INTERVALS,work_budget-work))
				work+=int(verdict.intervals)
				if not bool(verdict.certified):
					return _result("uncertified",str(verdict.reason),completed,expected,work,-INF,pair,[lo,hi])
				minimum=minf(minimum,float(verdict.minimum_margin_lower_m))
				lo=hi
				if lo==int(sa.end_ms):
					ia+=1
				if lo==int(sb.end_ms):
					ib+=1
			completed+=1
	return _result("separated","all_declared_pairs",completed,expected,work,minimum,[],[])
