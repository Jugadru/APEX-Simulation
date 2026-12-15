extends RefCounted
## Observer-only interaction graph. Never fed back to individual decisions.
static func _key(a: int,b: int) -> String:
	return str(a)+":"+str(b)

static func _invalid() -> Dictionary:
	return {"valid":false,"edges":[],"proposals":[],"conflicts":[],"groups":[],"motion_authorized":false,"sporting_ready":false}

static func _id_order(a: Dictionary,b: Dictionary) -> bool:
	return int(a.car_id)<int(b.car_id)

static func _threat_order(a: Dictionary,b: Dictionary) -> bool:
	return int(a.pursuer_id)<int(b.pursuer_id)

static func _conflict(a: Dictionary,b: Dictionary) -> String:
	if a.car_id==b.rival_id and b.car_id==a.rival_id: return "reciprocal"
	if a.rival_id==b.rival_id: return "shared_target"
	if a.car_id==b.rival_id or b.car_id==a.rival_id: return "chain"
	return ""

# Trusted, detached 39R.8 and 39R.7 views of the SAME accepted tick.
# All graph links are observational or diagnostic, not collision certificates.
static func build(rows: Array,rear: Array) -> Dictionary:
	if rows.size()<2 or rows.size()>40 or rear.size()!=rows.size(): return _invalid()
	var indexed: Dictionary={}
	for row in rows:
		if not row is Dictionary or not row.get("car_id") is int or int(row.car_id)<0 or indexed.has(row.car_id): return _invalid()
		if not row.get("input") is Dictionary or not row.get("phase") in ["idle","building","active","cooldown"]: return _invalid()
		indexed[row.car_id]=row
	var ids: Array=indexed.keys()
	ids.sort()
	var observed: Dictionary={}
	var neighbors: Dictionary={}
	for id in ids: neighbors[id]=[]
	var ordered: Array=rear.duplicate()
	for d in ordered:
		if not d is Dictionary or not d.get("car_id") is int or not indexed.has(d.car_id) or not d.get("threats") is Array or d.threats.size()>39 or observed.has(d.car_id): return _invalid()
		observed[d.car_id]=true
	ordered.sort_custom(_id_order)
	var edges: Array=[]
	var edge_keys: Dictionary={}
	for d in ordered:
		var threats: Array=d.threats.duplicate()
		for t in threats:
			if not t is Dictionary or not t.get("pursuer_id") is int or not indexed.has(t.pursuer_id) or t.pursuer_id==d.car_id: return _invalid()
			if not (t.get("gap_m") is int or t.get("gap_m") is float) or not is_finite(float(t.gap_m)) or float(t.gap_m)<0.0 or float(t.gap_m)>60.0: return _invalid()
			for flag in ["forecast_available","screened","position_target"]:
				if not t.get(flag) is bool: return _invalid()
		threats.sort_custom(_threat_order)
		for t in threats:
			var key: String=_key(t.pursuer_id,d.car_id)
			if edge_keys.has(key): return _invalid()
			edge_keys[key]=true
			edges.append({"pursuer_id":t.pursuer_id,"defender_id":d.car_id,"gap_m":float(t.gap_m),"forecast_available":t.forecast_available,"screened":t.screened,"position_target":t.position_target})
			neighbors[t.pursuer_id].append(d.car_id)
			neighbors[d.car_id].append(t.pursuer_id)
	var proposals: Array=[]
	var qualified: Array=[]
	var incidence: Dictionary={}
	for id in ids: incidence[id]=[]
	for id in ids:
		var row: Dictionary=indexed[id]
		var input_row: Dictionary=row.input
		var kind: String=str(input_row.get("kind",""))
		if kind.is_empty(): continue
		var rival: Variant=input_row.get("rival_id")
		if not kind in ["attack","defense"] or not rival is int or not indexed.has(rival) or rival==id or not input_row.get("ready") is bool: return _invalid()
		var key: String=_key(id,rival) if kind=="attack" else _key(rival,id)
		var p: Dictionary={"car_id":id,"rival_id":rival,"kind":kind,"phase":row.phase,"upstream_ready":input_row.ready,"observed_pair":edge_keys.has(key),"reason":str(input_row.get("reason","unknown"))}
		p["qualified_for_audit"]=p.upstream_ready and p.observed_pair
		proposals.append(p)
		if p.qualified_for_audit:
			var i: int=qualified.size()
			qualified.append(p)
			incidence[id].append(i)
			incidence[rival].append(i)
	# Each pair shares at least one endpoint; index rather than all-pairs scan.
	var conflicts: Array=[]
	var checks: int=0
	for i in range(qualified.size()):
		var a: Dictionary=qualified[i]
		var candidates: Dictionary={}
		for id in [a.car_id,a.rival_id]:
			for j in incidence[id]:
				if int(j)>i: candidates[j]=true
		var js: Array=candidates.keys()
		js.sort()
		for j in js:
			checks+=1
			var b: Dictionary=qualified[j]
			var label: String=_conflict(a,b)
			if not label.is_empty():
				conflicts.append({"actor_a":a.car_id,"actor_b":b.car_id,"kind":label,"physical_conflict_certified":false})
	var groups: Array=[]
	var seen: Dictionary={}
	var isolated: int=0
	for id in ids:
		if seen.has(id): continue
		var members: Array=[id]
		seen[id]=true
		var cursor: int=0
		while cursor<members.size():
			for peer in neighbors[members[cursor]]:
				if not seen.has(peer):
					seen[peer]=true
					members.append(peer)
			cursor+=1
		members.sort()
		if members.size()==1: isolated+=1
		else: groups.append(members)
	return {"valid":true,"edges":edges,"proposals":proposals,"conflicts":conflicts,"groups":groups,"isolated":isolated,"qualified_proposals":qualified.size(),"indexed_pair_checks":checks,"all_pairs_reference_checks":int(float(qualified.size()*(qualified.size()-1))/2.0),"motion_authorized":false,"sporting_ready":false}

# Local read: the caller's own diagnostic state and own rear observations.
# Never disclose any other driver's proposal, phase, policy, or conflict graph.
static func local_view(id: int,rows: Array,rear: Array) -> Dictionary:
	var own: Dictionary={}
	var threats: Array=[]
	for row in rows:
		if row.car_id==id: own=row.duplicate(true)
	if own.is_empty(): return {"valid":false,"motion_authorized":false,"sporting_ready":false}
	for d in rear:
		if d.car_id!=id: continue
		for t in d.threats:
			threats.append({"pursuer_id":t.pursuer_id,"gap_m":t.gap_m,"forecast_available":t.forecast_available,"screened":t.screened,"position_target":t.position_target})
	threats.sort_custom(_threat_order)
	return {"valid":true,"car_id":id,"own":own,"rear_observations":threats,"motion_authorized":false,"sporting_ready":false}
