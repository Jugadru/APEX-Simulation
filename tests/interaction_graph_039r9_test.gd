extends SceneTree
const Model=preload("res://scripts/experimental/race_interaction_graph_039r9.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("INTERACTION_GRAPH_039R9_FAIL ",label)
func row(id: int,rival: int=-1,kind: String="attack",ready: bool=true) -> Dictionary:
	return {"car_id":id,"phase":"building" if rival>=0 else "idle","input":{"kind":kind if rival>=0 else "","rival_id":rival,"ready":ready,"reason":"fixture"}}
func threat(id: int,gap: float=20.0) -> Dictionary:
	return {"pursuer_id":id,"gap_m":gap,"forecast_available":true,"screened":false,"position_target":true}
func rear(id: int,ts: Array=[]) -> Dictionary:
	return {"car_id":id,"threats":ts}
func reference(proposals: Array) -> Array:
	var out: Array=[]
	for i in range(proposals.size()):
		var a: Dictionary=proposals[i]
		if not a.qualified_for_audit: continue
		for j in range(i+1,proposals.size()):
			var b: Dictionary=proposals[j]
			if not b.qualified_for_audit: continue
			var label: String=""
			if a.car_id==b.rival_id and b.car_id==a.rival_id: label="reciprocal"
			elif a.rival_id==b.rival_id: label="shared_target"
			elif a.car_id==b.rival_id or b.car_id==a.rival_id: label="chain"
			if not label.is_empty(): out.append({"actor_a":a.car_id,"actor_b":b.car_id,"kind":label,"physical_conflict_certified":false})
	return out
func run() -> void:
	var rows: Array=[row(0,1),row(1,0,"defense"),row(2,1),row(3,2,"defense")]
	var peers: Array=[rear(0),rear(1,[threat(0),threat(2)]),rear(2,[threat(3)]),rear(3,[threat(2)])]
	var g: Dictionary=Model.build(rows,peers)
	check(g.valid and not g.motion_authorized and not g.sporting_ready,"passive valid")
	check(g.edges.size()==4 and g.groups==[[0,1,2,3]] and g.isolated==0,"four agents group")
	check(g.proposals.size()==4 and g.qualified_proposals==4,"qualified all")
	check(g.conflicts.size()==4 and g.conflicts==reference(g.proposals),"reference conflicts")
	check(g.conflicts[0].kind=="reciprocal" and g.conflicts[1].kind=="shared_target","reciprocal shared target")
	var rr: Array=rows.duplicate(true)
	var pp: Array=peers.duplicate(true)
	rr.reverse()
	pp.reverse()
	for p in pp: p.threats.reverse()
	check(var_to_bytes(g)==var_to_bytes(Model.build(rr,pp)),"permutation identical")
	var local: Dictionary=Model.local_view(1,rows,peers)
	check(local.valid and local.own.car_id==1 and local.rear_observations.size()==2 and not local.has("conflicts"),"partial local read")
	check(var_to_bytes(local)==var_to_bytes(Model.local_view(1,rr,pp)),"local permutation")
	rr[0].input.ready=false
	rr[0].input.reason="changed private intention"
	check(var_to_bytes(local)==var_to_bytes(Model.local_view(1,rr,peers)),"other private intention not visible")
	local.own.input.clear()
	check(not rows[1].input.is_empty(),"detached local")
	check(not Model.local_view(99,rows,peers).valid,"unknown driver")
	var missing: Array=peers.duplicate(true)
	missing[3].threats=[]
	var m: Dictionary=Model.build(rows,missing)
	check(m.valid and m.qualified_proposals==3 and not m.proposals[3].observed_pair,"missing pair not qualified")
	var dup: Array=peers.duplicate(true)
	dup[1].threats.append(threat(0))
	check(not Model.build(rows,dup).valid,"duplicate edge")
	check(not Model.build(rows,peers.slice(0,3)).valid,"missing roster")
	var bad: Array=rows.duplicate(true)
	bad[0].input.rival_id=99
	check(not Model.build(bad,peers).valid,"unknown rival")
	var reports: Array=[]
	for n in [2,3,4,12,24,40]:
		for pattern in [0,1,2]:
			var actors: Array=[]
			var observations: Array=[]
			for id in range(n):
				var target: int=(id+1)%n if pattern==0 else (0 if id!=0 else 1)
				if pattern==2: target=id+1 if id%2==0 and id+1<n else -1
				actors.append(row(id,target))
				observations.append(rear(id))
			for a in actors:
				if a.input.rival_id>=0: observations[a.input.rival_id].threats.append(threat(a.car_id))
			var x: Dictionary=Model.build(actors,observations)
			check(x.valid and x.conflicts==reference(x.proposals),"indexed matches exhaustive")
			check(x.indexed_pair_checks==x.conflicts.size() and x.indexed_pair_checks<=x.all_pairs_reference_checks,"no repeated pair checks")
			var raw: PackedByteArray=var_to_bytes(x)
			var start: int=Time.get_ticks_usec()
			for i in range(10): check(var_to_bytes(Model.build(actors,observations))==raw,"repeat deterministic")
			var fast: float=float(Time.get_ticks_usec()-start)/10.0
			start=Time.get_ticks_usec()
			for i in range(10): check(reference(x.proposals)==x.conflicts,"exhaustive reference")
			var ref_time: float=float(Time.get_ticks_usec()-start)/10.0
			reports.append({"cars":n,"pattern":pattern,"qualified":x.qualified_proposals,"indexed_checks":x.indexed_pair_checks,"exhaustive_checks":x.all_pairs_reference_checks,"graph_and_serialize_usec":fast,"reference_conflict_only_usec":ref_time})
	var dense_rows: Array=[]
	var dense_rear: Array=[]
	for id in range(40):
		dense_rows.append(row(id))
		var ts: Array=[]
		for j in range(id): ts.append(threat(j,float(id-j)))
		dense_rear.append(rear(id,ts))
	var dense: Dictionary=Model.build(dense_rows,dense_rear)
	check(dense.valid and dense.edges.size()==780 and dense.groups.size()==1 and dense.groups[0].size()==40,"dense all edges")
	check(dense.proposals.is_empty() and dense.conflicts.is_empty(),"no fabricated intentions")
	print("INTERACTION_GRAPH_039R9_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"patterns":reports,"sporting_ready":false}))
	if failures.is_empty(): print("INTERACTION_GRAPH_039R9_PASS")
	quit(0 if failures.is_empty() else 1)
