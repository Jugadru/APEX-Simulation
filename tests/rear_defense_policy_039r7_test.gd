extends SceneTree
const Policy=preload("res://scripts/experimental/race_rear_defense_policy_039r7.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("REAR_DEFENSE_POLICY_039R7_FAIL ",label)
func policy(c: float) -> Dictionary:
	return {"caution":c,"required_closing_mps":0.5+1.5*c,"required_evidence_s":0.4+1.6*c}
func run() -> void:
	var row: Dictionary={"gap_m":25.0,"screened":false,"position_target":true,"closing_mps":4.0,"evidence_s":1.0,"lower_gap_m":15.0}
	var original: PackedByteArray=var_to_bytes(row)
	var r: Dictionary=Policy.evaluate(row,policy(0.0))
	check(r.intent=="consider_early_defense","low caution early")
	check(Policy.evaluate(row,policy(1.0)).intent=="monitor","high caution needs evidence")
	check(not r.motion_authorized and not r.sporting_ready,"no authority")
	for key in ["screened","position_target"]:
		var changed: Dictionary=row.duplicate(true)
		changed[key]=not changed[key]
		check(Policy.evaluate(changed,policy(0.0)).intent=="monitor","identity or screening veto")
	for gap in [0.0,8.0,11.5,36.0,60.0]:
		var changed: Dictionary=row.duplicate(true)
		changed.gap_m=gap
		check(Policy.evaluate(changed,policy(0.0)).intent=="hold_line","strict window")
	for lower in [-1.0,8.0,7.9]:
		var changed: Dictionary=row.duplicate(true)
		changed.lower_gap_m=lower
		check(Policy.evaluate(changed,policy(0.0)).reason=="forecast_uncertainty_veto","forecast veto")
	for lower in [null,INF,NAN]:
		var changed: Dictionary=row.duplicate(true)
		changed.lower_gap_m=lower
		check(Policy.evaluate(changed,policy(0.0)).reason=="forecast_unavailable","missing forecast")
	var changed: Dictionary=row.duplicate(true)
	changed.closing_mps=0.0
	check(Policy.evaluate(changed,policy(0.0)).intent=="hold_line","nonclosing")
	changed.closing_mps=1.0
	check(Policy.evaluate(changed,policy(0.0)).reason=="outside_approach_horizon","long ETA")
	check(Policy.evaluate(row,{}).reason=="invalid_individual_policy","invalid policy")
	for c in range(11):
		var p: Dictionary=policy(float(c)/10.0)
		var result: Dictionary=Policy.evaluate(row,p)
		check((result.intent=="consider_early_defense")== (1.0+0.000000001>=float(p.required_evidence_s)),"individual threshold")
	for i in range(40): check(var_to_bytes(Policy.evaluate(row,policy(0.0)))==var_to_bytes(r),"deterministic")
	check(var_to_bytes(row)==original,"no input mutation")
	print("REAR_DEFENSE_POLICY_039R7_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"sporting_ready":false}))
	if failures.is_empty(): print("REAR_DEFENSE_POLICY_039R7_PASS")
	quit(0 if failures.is_empty() else 1)
