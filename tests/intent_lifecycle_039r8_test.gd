extends SceneTree
const Model=preload("res://scripts/experimental/race_intent_lifecycle_039r8.gd")
var checks: int=0
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("INTENT_LIFECYCLE_039R8_FAIL ",label)
func sig(rival: int=1,kind: String="attack",ready: bool=true,seam: bool=true,reason: String="qualified") -> Dictionary:
	return {"rival_id":rival,"kind":kind,"ready":ready,"continuation_compatible":seam,"reason":reason}
func step(s: Dictionary,tick: int,stride: int,input_row: Dictionary) -> Dictionary:
	var r: Dictionary=Model.advance(s,tick,stride,input_row)
	check(r.ok,"accepted tick")
	return r.state
func run() -> void:
	for stride in [1,2,5]:
		var s: Dictionary=Model.initial(0)
		var start: int=stride
		s=step(s,start,stride,sig())
		check(s.phase=="building" and s.opened==0,"first evidence no immediate opening")
		while s.phase=="building": s=step(s,int(s.last_tick)+stride,stride,sig())
		check(s.phase=="active" and s.opened==1 and int(s.last_tick)-start>=5,"fresh evidence required")
		var raw: PackedByteArray=var_to_bytes(s)
		check(not Model.advance(s,int(s.last_tick),stride,sig()).ok and var_to_bytes(s)==raw,"duplicate atomic")
		check(not Model.advance(s,int(s.last_tick)+2*stride,stride,sig()).ok,"skipped tick rejected")
		s=step(s,int(s.last_tick)+stride,stride,sig())
		check(s.phase=="active" and s.opened==1,"retained compatible")
		s=step(s,int(s.last_tick)+stride,stride,sig(1,"attack",true,false))
		var cancelled_at: int=s.last_tick
		check(s.phase=="cooldown" and s.cancelled==1 and s.rival_id==-1 and s.last_cancel=="incompatible_continuation","seam cancel")
		while int(s.last_tick)+stride<int(s.blocked_until):
			s=step(s,int(s.last_tick)+stride,stride,sig(2,"defense"))
			check(s.phase=="cooldown","cooldown blocks new rival")
		s=step(s,int(s.last_tick)+stride,stride,sig(2,"defense"))
		check(s.phase=="building" and int(s.since_tick)>=cancelled_at+5,"new evidence after cooldown")
		while s.phase=="building": s=step(s,int(s.last_tick)+stride,stride,sig(2,"defense"))
		check(s.phase=="active" and s.opened==2 and s.rival_id==2 and int(s.last_tick)>=cancelled_at+10,"controlled recovery")
		s=step(s,int(s.last_tick)+stride,stride,sig(3,"defense"))
		check(s.phase=="cooldown" and s.cancelled==2 and s.last_cancel=="rival_or_intent_changed","rival change cancel no replacement")
		check(not s.motion_authorized and not s.sporting_ready,"passive")
	for reason in ["loss_of_evidence","forecast_veto","conflicting_intents","invalid_context","unavailable_plan"]:
		var s: Dictionary=Model.initial(0)
		s=step(s,5,5,sig())
		s=step(s,10,5,sig())
		s=step(s,15,5,sig(1,"attack",false,true,reason))
		check(s.phase=="cooldown" and s.cancelled==1 and s.last_cancel==reason,"explicit abort reason")
	var oscillating: Dictionary=Model.initial(0)
	for tick in range(1,101):
		var input_row: Dictionary=sig(1 if tick%2==0 else 2)
		var snapshot: PackedByteArray=var_to_bytes(oscillating)
		var a: Dictionary=Model.advance(oscillating,tick,1,input_row)
		check(a.ok and var_to_bytes(a)==var_to_bytes(Model.advance(oscillating,tick,1,input_row)) and var_to_bytes(oscillating)==snapshot,"deterministic read-only")
		oscillating=a.state
	check(oscillating.opened==0 and oscillating.cancelled==0 and oscillating.resets>0,"oscillation suppressed")
	print("INTENT_LIFECYCLE_039R8_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"sporting_ready":false}))
	if failures.is_empty(): print("INTENT_LIFECYCLE_039R8_PASS")
	quit(0 if failures.is_empty() else 1)
