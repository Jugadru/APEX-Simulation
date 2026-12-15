extends RefCounted
## Passive defensive judgement; no defensive line, command or commitment.
const EARLY_MIN: float=11.5
const EARLY_MAX: float=36.0

static func _bounded(x: Variant,lo: float,hi: float) -> bool:
	return (x is int or x is float) and is_finite(float(x)) and float(x)>=lo and float(x)<=hi

static func evaluate(row: Dictionary,policy: Dictionary) -> Dictionary:
	var out: Dictionary={"intent":"monitor","reason":"invalid_context","motion_authorized":false,"sporting_ready":false}
	if not _bounded(row.get("gap_m"),0.0,60.0) or not row.get("screened") is bool or not row.get("position_target") is bool: return out
	var gap: float=float(row.gap_m)
	if gap<=EARLY_MIN:
		out.intent="hold_line"
		out.reason="late_or_overlap"
		return out
	if row.screened:
		out.reason="intervening_pursuer"
		return out
	if not row.position_target:
		out.reason="non_position_target"
		return out
	if not _bounded(row.get("closing_mps"),-120.0,120.0) or not _bounded(row.get("evidence_s"),0.0,2.000001):
		out.reason="insufficient_motion"
		return out
	if gap>=EARLY_MAX or float(row.closing_mps)<0.5:
		out.intent="hold_line"
		out.reason="outside_early_window_or_not_closing"
		return out
	if not _bounded(policy.get("caution"),0.0,1.0) or not _bounded(policy.get("required_closing_mps"),0.5,2.0) or not _bounded(policy.get("required_evidence_s"),0.4,2.0):
		out.reason="invalid_individual_policy"
		return out
	if float(row.closing_mps)<float(policy.required_closing_mps) or float(row.evidence_s)+0.000000001<float(policy.required_evidence_s):
		out.reason="build_individual_evidence"
		return out
	if (gap-8.0)/float(row.closing_mps)>8.0:
		out.reason="outside_approach_horizon"
		return out
	var lower: Variant=row.get("lower_gap_m")
	if not (lower is int or lower is float) or not is_finite(float(lower)):
		out.reason="forecast_unavailable"
		return out
	if float(lower)<=8.0:
		out.intent="hold_line"
		out.reason="forecast_uncertainty_veto"
		return out
	out.intent="consider_early_defense"
	out.reason="diagnostic_only"
	return out
