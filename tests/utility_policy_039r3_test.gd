extends SceneTree
const Utility=preload("res://scripts/experimental/race_utility_policy_039r3.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("UTILITY_POLICY_039R3_FAIL ",label)
func row(rival: int,closing: float=7.0,caution: float=0.0,gap: float=20.0,evidence: float=2.0,screened: bool=false) -> Dictionary:
	return {"car_id":0,"rival_id":rival,"planning_ready":true,"opportunity":true,"center_gap_m":gap,"closing_mps":closing,"linear_eta_to_min_gap_s":(gap-8.0)/closing,"evidence_s":evidence,"policy":{"caution":caution,"required_closing_mps":0.5+1.5*caution,"required_evidence_s":0.4+1.6*caution},"longitudinally_screened":screened,"intervening_ids":[1] if screened else [],"unscreened_ready":not screened}
func view(pairs: Array) -> Dictionary:
	return {"valid":true,"baseline":[{"car_id":0,"rival_id":1,"planning_ready":true}],"pairs":pairs,"motion_authorized":false,"sporting_ready":false}
func run() -> void:
	var strong: Dictionary=row(1)
	var cautious: Dictionary=row(1,7.0,1.0)
	var marginal: Dictionary=row(1,1.0,0.0,12.0,0.4)
	var a: Dictionary=Utility.score_pair(strong)
	var b: Dictionary=Utility.score_pair(cautious)
	check(a.eligible and a.score_milli==957,"pinned strong utility")
	check(b.score_milli<a.score_milli,"caution penalty")
	check(not Utility.score_pair(marginal).eligible,"hold beats marginal")
	check(not Utility.score_pair(row(2,12.0,0.0,24.0,2.0,true)).eligible,"screen veto high reward")
	check(Utility.score_pair(row(1,7.0,0.0,8.0)).score_milli<a.score_milli,"near-gap penalty")
	var altered: Dictionary=strong.duplicate(true)
	altered.planning_ready=false
	check(not Utility.score_pair(altered).eligible,"planning veto")
	altered=strong.duplicate(true)
	altered.evidence_s=0.1
	check(not Utility.score_pair(altered).eligible,"insufficient evidence")
	altered=strong.duplicate(true)
	altered.closing_mps=INF
	check(not Utility.score_pair(altered).eligible,"nonfinite closing")
	altered=strong.duplicate(true)
	altered.linear_eta_to_min_gap_s=0.0
	check(not Utility.score_pair(altered).eligible,"inconsistent eta")
	altered=strong.duplicate(true)
	altered.intervening_ids=[2]
	check(not Utility.score_pair(altered).eligible,"inconsistent screen")
	altered=strong.duplicate(true)
	altered.unscreened_ready=false
	check(not Utility.score_pair(altered).eligible,"unscreened prerequisite")
	var source: Dictionary=view([row(2,12.0,0.0,24.0,2.0,true),strong])
	var original: PackedByteArray=var_to_bytes(source)
	var result: Dictionary=Utility.evaluate(source)
	check(result.valid and result.decisions.size()==1,"valid decision")
	check(result.decisions[0].selected_rival==1,"screened faster rival not selected")
	check(var_to_bytes(source)==original,"no input mutation")
	check(not result.motion_authorized and not result.sporting_ready and not result.decisions[0].motion_authorized,"no authority")
	var reverse: Dictionary=source.duplicate(true)
	reverse.pairs.reverse()
	check(var_to_bytes(result)==var_to_bytes(Utility.evaluate(reverse)),"pair permutation invariance")
	check(Utility.evaluate(view([marginal])).decisions[0].intent=="hold","explicit hold")
	check(Utility.evaluate(view([])).decisions[0].selected_rival==-1,"empty pairs hold")
	check(not Utility.evaluate(view([strong,strong])).valid,"duplicate pair rejected")
	altered=source.duplicate(true)
	altered.motion_authorized=true
	check(not Utility.evaluate(altered).valid,"authority rejected")
	altered=source.duplicate(true)
	altered.pairs[0].car_id=5
	check(not Utility.evaluate(altered).valid,"unknown actor rejected")
	var tie: Dictionary=Utility.evaluate(view([row(3),row(2)]))
	check(tie.decisions[0].selected_rival==2,"stable tie by rival id (abstract policy fixture)")
	for i in range(30):
		check(var_to_bytes(Utility.evaluate(source))==var_to_bytes(result),"repeat deterministic")
	var previous: int=1001
	for i in range(11):
		var score: Dictionary=Utility.score_pair(row(1,7.0,float(i)/10.0))
		check(int(score.score_milli)<=previous,"monotonic caution")
		previous=int(score.score_milli)
	print("UTILITY_POLICY_039R3_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"strong_score":a.score_milli,"cautious_score":b.score_milli,"sporting_ready":false}))
	if failures.is_empty(): print("UTILITY_POLICY_039R3_PASS")
	quit(0 if failures.is_empty() else 1)
