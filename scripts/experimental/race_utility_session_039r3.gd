extends "res://scripts/experimental/race_multi_rival_039r2.gd"
## No runtime caller, new memory, RNG, or mutation of inherited state.
const UtilityPolicy=preload("res://scripts/experimental/race_utility_policy_039r3.gd")

static func assess_utility(frames: Array) -> Dictionary:
	return UtilityPolicy.evaluate(assess_multiple(frames))

func utility_view() -> Dictionary:
	var result: Dictionary=UtilityPolicy.evaluate(multi_view())
	result["epoch"]=_key
	result["last_tick"]=_tick
	return result
