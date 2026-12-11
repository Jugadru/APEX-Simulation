extends "res://scripts/experimental/race_safe_abort_session_039r8.gd"
## No feedback into the sporting engine or any inherited individual decision.
const Graph=preload("res://scripts/experimental/race_interaction_graph_039r9.gd")
var _graph_cache: Dictionary={}
var _local_rows: Dictionary={}
var _local_rear: Dictionary={}

func _invalidate_graph() -> void:
	_graph_cache={}
	_local_rows={}
	_local_rear={}

func begin(session: Object,epoch: String,stride: int=5) -> Dictionary:
	var result: Dictionary=super.begin(session,epoch,stride)
	if result.ok: _invalidate_graph()
	return result

func sample(session: Object,epoch: String) -> Dictionary:
	var result: Dictionary=super.sample(session,epoch)
	if result.ok: _invalidate_graph()
	return result

func _prepare_graph() -> void:
	if not _graph_cache.is_empty(): return
	var lifecycle: Dictionary=abort_view()
	# 39R.8 already computes defense on each accepted sample.
	# Read its cache once; do not rerun perception, prediction or replan.
	var rear: Dictionary=defense_view()
	_local_rows=_index_rows(lifecycle.drivers)
	_local_rear=_index_rows(rear.drivers)
	_graph_cache=Graph.build(lifecycle.drivers,rear.drivers) if lifecycle.valid and rear.valid else Graph._invalid()
	_graph_cache["epoch"]=_key
	_graph_cache["last_tick"]=_tick
	_graph_cache["audit_only"]=true
	_graph_cache["geometry_status"]="blocked_unverified_metric_pose"
	_graph_cache["lateral_coverage"]=false

func graph_view() -> Dictionary:
	_prepare_graph()
	return _graph_cache.duplicate(true)

func local_agent_view(id: int) -> Dictionary:
	_prepare_graph()
	var rows: Array=[_local_rows[id]] if _local_rows.has(id) else []
	var rear: Array=[_local_rear[id]] if _local_rear.has(id) else []
	var out: Dictionary=Graph.local_view(id,rows,rear)
	out["rear_observed"]=_local_rear.has(id)
	out["epoch"]=_key
	out["last_tick"]=_tick
	out["geometry_status"]="blocked_unverified_metric_pose"
	return out
