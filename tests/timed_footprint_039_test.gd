extends SceneTree
const T=preload("res://scripts/experimental/race_timed_footprint_039.gd")
const F=preload("res://scripts/experimental/race_footprint_contract_039.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void:
	call_deferred("_run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("TIMED_FOOTPRINT_FAIL ",label)
func segment(lo: int,hi: int,x: Array,y: Array,yaw: Array=[0.0,0.0,0.0,0.0]) -> Dictionary:
	return {"start_ms":lo,"end_ms":hi,"curve":{"x":x,"y":y,"yaw_rad":yaw,"unit":"laboratory_m","provenance":"synthetic timed"}}
func flat(y: float) -> Array:
	return [y,y,y,y]
func car(id: String,body: Dictionary,segments: Array) -> Dictionary:
	return {"id":id,"body":body,"segments":segments}
func value(v: Array,t: float) -> float:
	var u: float=1.0-t
	return u*u*u*float(v[0])+3.0*u*u*t*float(v[1])+3.0*u*t*t*float(v[2])+t*t*t*float(v[3])
func at(c: Dictionary,t: int) -> Dictionary:
	for s in c.segments:
		if t>=s.start_ms and t<=s.end_ms:
			var u: float=float(t-int(s.start_ms))/float(int(s.end_ms)-int(s.start_ms))
			var h: float=value(s.curve.yaw_rad,u)
			return {"x":value(s.curve.x,u),"y":value(s.curve.y,u),"tx":cos(h),"ty":sin(h)}
	return {}
func _run() -> void:
	var small: Dictionary=F.laboratory_body(5.0,2.0,"small synthetic")
	var large: Dictionary=F.laboratory_body(6.5,2.5,"large synthetic")
	var a: Dictionary=car("A",small,[segment(0,1000,[0.0,3.0,9.0,12.0],[0.0,2.0,2.0,0.0])])
	var b: Dictionary=car("B",large,[segment(0,400,[0.0,1.0,3.0,4.0],flat(8.0)),segment(400,1000,[4.0,6.0,10.0,12.0],flat(8.0))])
	var c: Dictionary=car("C",small,[segment(0,700,[0.0,2.0,6.0,8.0],flat(16.0)),segment(700,1000,[8.0,9.0,11.0,12.0],flat(16.0))])
	var roster: Array=[a,b,c]
	var ids: Array=["A","B","C"]
	var frozen: PackedByteArray=var_to_bytes([roster,ids])
	var good: Dictionary=T.audit(roster,ids,0,1000)
	check(bool(good.certified) and good.pairs_completed==3 and good.pairs_expected==3,"all three unequal pairs certified")
	check(good.intervals>=7,"different segment boundaries synchronized")
	var oracle: float=INF
	for t in range(1001):
		for i in range(3):
			for j in range(i+1,3):
				oracle=minf(oracle,F.margin(at(roster[i],t),at(roster[j],t),roster[i].body,roster[j].body))
	check(oracle>0.0 and good.minimum_margin_lower_m<=oracle+0.000001,"independent absolute time oracle")
	check(T.audit([c,a,b],["C","B","A"],0,1000)==good,"roster and ID order invariant")
	check(var_to_bytes([roster,ids])==frozen,"immutable roster")
	check(not bool(good.motion_authorized) and not bool(good.sporting_ready),"never sporting authority")
	var fourth: Dictionary=car("D",large,[segment(0,1000,[0.0,3.0,9.0,12.0],flat(24.0))])
	var four: Dictionary=T.audit([a,b,c,fourth],["A","B","C","D"],0,1000)
	check(bool(four.certified) and four.pairs_completed==6,"all six four-car pairs")
	var intruder: Dictionary=car("C",small,[segment(0,400,[0.0,1.0,3.0,4.0],flat(16.0)),segment(400,700,[4.0,5.0,7.0,8.0],[16.0,6.0,6.0,16.0]),segment(700,1000,[8.0,9.0,11.0,12.0],flat(16.0))])
	var veto: Dictionary=T.audit([a,b,intruder],ids,0,1000)
	check(bool(T.audit([a,b],["A","B"],0,1000).certified),"primary pair alone clear")
	check(not bool(veto.certified) and veto.veto_pair==["B","C"] and veto.veto_window_ms==[400,700],"third car veto on correct pair and time")
	check(veto.pairs_completed==2,"no partial roster approval")
	check(str(T.audit([a,b],ids,0,1000).status)=="invalid","missing declared car")
	check(str(T.audit([a,b,c],["A","B","B"],0,1000).status)=="invalid","duplicate expected ID")
	check(str(T.audit([a,b,b],ids,0,1000).status)=="invalid","duplicate roster ID")
	var broken: Dictionary=b.duplicate(true)
	broken.segments[1].start_ms=401
	check(str(T.audit([a,broken,c],ids,0,1000).status)=="invalid","time gap rejected")
	broken=b.duplicate(true)
	broken.segments[1].start_ms=399
	check(str(T.audit([a,broken,c],ids,0,1000).status)=="invalid","time overlap rejected")
	broken=b.duplicate(true)
	broken.segments[1].curve.x[0]=4.1
	check(str(T.audit([a,broken,c],ids,0,1000).status)=="invalid","position jump rejected")
	broken=b.duplicate(true)
	broken.segments[1].curve.yaw_rad[0]=0.1
	check(str(T.audit([a,broken,c],ids,0,1000).status)=="invalid","yaw jump rejected")
	check(str(T.audit(roster,ids,0,1001).status)=="invalid","missing horizon rejected")
	check(not bool(T.audit(roster,ids,0,1000,0.5,14,1).certified),"global work budget fails closed")
	check(str(T.audit(roster,ids,0,1000,-0.1).status)=="invalid","negative clearance rejected")
	broken=b.duplicate(true)
	broken.segments[0].curve.unit="presentation_world_unit"
	check(str(T.audit([a,broken,c],ids,0,1000).status)=="invalid","visual units rejected")
	# Independent polynomial restriction on a nontrivial subinterval.
	var restricted: Dictionary=T._crop(a.segments[0],123,876)
	var err: float=0.0
	for i in range(101):
		var u: float=float(i)/100.0
		for key in ["x","y","yaw_rad"]:
			err=maxf(err,absf(value(restricted[key],u)-value(a.segments[0].curve[key],(123.0+753.0*u)/1000.0)))
	check(err<0.0000000001,"crop matches original cubic without refit")
	print("METRIC_TIMED_FOOTPRINT_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"pairs":good.pairs_completed,"four_car_pairs":four.pairs_completed,"intervals":good.intervals,"sampled_minimum_m":oracle,"minimum_margin_lower_m":good.minimum_margin_lower_m,"crop_error":err,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_TIMED_FOOTPRINT_PASS")
	quit(0 if failures.is_empty() else 1)
