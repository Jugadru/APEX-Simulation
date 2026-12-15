extends SceneTree
## Stage38: passive full-distance observation of the EXISTING 047/048
## sporting engine. No metric-to-runtime mapping, no commands, no modified
## grid, coefficients, laps or driver traits. Historical hashes are fixed.
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const Side=preload("res://scripts/core/race_side_by_side_074.gd")
const Observer=preload("res://scripts/experimental/race_opportunity_observer.gd")
const Judgement=preload("res://scripts/experimental/race_driver_judgement_033.gd")
const EXPECTED={
	"ITA/047":{"hash":"52cd5478caa30f0da93809570c41f57cb5f749b8f143407a9fa6981a08e4aeda","ticks":24120,"passes":50,"outside":0},
	"ITA/048":{"hash":"7cab2de479477f5b39041cf11af02f5561139e410482ad302e3719ddc9766d62","ticks":24050,"passes":45,"outside":9},
	"JPN/047":{"hash":"8043639a3063c918f13370b1c83fc27bbbca0e0c573d62488bd3431dc157cafe","ticks":26753,"passes":93,"outside":0},
	"JPN/048":{"hash":"1e3a5b9cd7b923d4ef5fa610e6442d4a3d32f4e4e070287ecda906222d5b6bfe","ticks":26737,"passes":103,"outside":64}}
# Exact native Stage38 observations; preserved in future diagnostic changes.
const EXPECTED_COUNTS={
	"ITA/047":[4798,2496,2488,1033,39,988,6,0,0],
	"ITA/048":[4784,2280,2270,968,29,934,5,0,0],
	"JPN/047":[5325,3198,3048,1352,79,1265,8,0,0],
	"JPN/048":[5322,3846,3731,1657,82,1567,8,0,0]}
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok:
		if failures.size()<30: failures.append(label)
		printerr("NATURAL038_FAIL ",label)

func eligible(c: Dictionary) -> bool:
	return not c.is_empty() and not bool(c.get("finished",false)) and not bool(c.get("disqualified",false)) and not bool(c.get("pit_request",false)) and float(c.get("pit_left",0.0))<=0.0 and float(c.get("progress",-1.0))>=0.0

func run() -> void:
	var code: String=OS.get_environment("APEX_038_TRACK")
	var revision: String=OS.get_environment("APEX_038_REVISION")
	var key: String=code+"/"+revision
	if not EXPECTED.has(key):
		check(false,"unknown fixed matrix case")
		quit(1)
		return
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary={}
	for entry in data.tracks:
		if str(entry.code)==code:
			track=entry
			break
	if track.is_empty():
		check(false,"missing original circuit")
		quit(1)
		return
	var race=Race.new(data.teams,"Ferrari",42,{},track,{})
	race.configure_weather("Seco")
	var session=Replay.new()
	session.attach(race,{}, {},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION if revision=="047" else Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	var history: Array=[]
	var pending: Dictionary={}
	var outside_pending: Dictionary={}
	var counts: Dictionary={"observed_intervals":0,"opportunity_samples":0,"planning_ready_samples":0,"episode_started":0,"episode_clearance":0,"episode_expired":0,"episode_ineligible":0,"episode_recross":0,"episode_open":0,"outside_crossings":0,"outside_completed":0}
	var evidence: Array=[]
	var reverse: int=0
	var lap_m: float=float(track.lap_km)*1000.0
	var expected: Dictionary=EXPECTED[key]
	for index in range(45000):
		if race.finished: break
		var before: Dictionary={}
		for car in race.cars: before[int(car.id)]=car.duplicate(false)
		if not session.step_tick():
			check(false,"sporting tick rejected")
			break
		var current: Dictionary={}
		for car in race.cars: current[int(car.id)]=car
		for car in race.cars:
			var id: int=int(car.id)
			var old: Dictionary=before[id]
			var delta: float=float(car.progress)-float(old.progress)
			if race.clock>=24.0 and Space.active(car) and Space.active(old) and delta< -0.00000001: reverse+=1
			# Reproduce the historical 074 outside-pass observation exactly,
			# distinct from the stricter Stage30/33 same-rival episode.
			var side_plan: Dictionary=car.get(Side.KEY,{})
			if not side_plan.is_empty() and current.has(int(side_plan.rival)) and before.has(int(side_plan.rival)) and Space.active(car) and Space.active(old):
				var rival: Dictionary=current[int(side_plan.rival)]
				var prior_rival: Dictionary=before[int(side_plan.rival)]
				if Space.active(rival) and Space.active(prior_rival):
					var signed_gap: float=(float(car.progress)-float(rival.progress))*float(race.space_profile.length)
					var old_gap: float=float(old.progress)-float(prior_rival.progress)
					if old_gap<=0.0 and signed_gap>0.0 and str(side_plan.line)=="outside" and float(side_plan.overlap_s)>0.0:
						outside_pending[id]={"rival":int(side_plan.rival),"tick":index}
						counts.outside_crossings+=1
			if outside_pending.has(id):
				var outside: Dictionary=outside_pending[id]
				var other: Dictionary=current.get(int(outside.rival),{})
				if other.is_empty() or not Space.active(car) or not Space.active(other) or index-int(outside.tick)>50:
					outside_pending.erase(id)
				else:
					var clearance: float=(float(car.progress)-float(other.progress))*float(race.space_profile.length)
					if clearance>=Side.BODY:
						counts.outside_completed+=1
						outside_pending.erase(id)
					elif clearance<=0.0: outside_pending.erase(id)
		# Follow only the SAME rival from a naturally observed readiness
		# sample. Track each physical tick; pit/finish/recross cannot count.
		for actor in pending.keys():
			var episode: Dictionary=pending[actor]
			var rival_id: int=int(episode.rival_id)
			var a: Dictionary=current.get(actor,{})
			var b: Dictionary=current.get(rival_id,{})
			var pa: Dictionary=before.get(actor,{})
			var pb: Dictionary=before.get(rival_id,{})
			var terminal: String=""
			if not eligible(a) or not eligible(b) or not eligible(pa) or not eligible(pb):
				terminal="episode_ineligible"
			elif int(a.get("stops",0))!=int(episode.actor_stops) or int(b.get("stops",0))!=int(episode.rival_stops):
				terminal="episode_ineligible"
			elif int(session.tick)-int(episode.start_tick)>40:
				terminal="episode_expired"
			else:
				var da: float=(float(a.progress)-float(pa.progress))*lap_m
				var db: float=(float(b.progress)-float(pb.progress))*lap_m
				var relative: float=(float(a.progress)-float(b.progress))*lap_m
				var old_relative: float=(float(pa.progress)-float(pb.progress))*lap_m
				if not is_finite(relative) or da< -0.000001 or db< -0.000001 or da>24.000001 or db>24.000001:
					terminal="episode_ineligible"
				else:
					if old_relative<=0.0 and relative>0.0: episode.crossed=true
					if bool(episode.crossed) and relative<=0.0:
						terminal="episode_recross"
					elif bool(episode.crossed) and relative>=5.5:
						terminal="episode_clearance"
						# These are longitudinal progress witnesses, not
						# oriented metric-body or actual sporting clearance.
						if evidence.size()<30:
							evidence.append({"actor":actor,"rival":rival_id,"start_tick":episode.start_tick,"end_tick":session.tick,"initial_gap_m":episode.initial_gap_m,"final_relative_m":relative})
			if terminal!="":
				counts[terminal]=int(counts[terminal])+1
				pending.erase(actor)
		# 1s passive snapshots and a 2s history, matching Stage33's maximum
		# required evidence. Skip launch; do not alter race cadence or RNG.
		if race.finished or race.clock<24.0 or int(session.tick)%5!=0: continue
		var frame: Dictionary=race.get_state_snapshot()
		history.append(frame)
		if history.size()>3: history.pop_front()
		if history.size()<2: continue
		var state_before: int=race.rng.state
		var obs: Dictionary=Observer.observe(history[-2],history[-1])
		var judgement: Dictionary=Judgement.assess(history)
		check(bool(obs.get("valid",false)) and bool(judgement.get("valid",false)),"valid real consecutive observations")
		check(not bool(obs.get("motion_authorized",true)) and not bool(judgement.get("motion_authorized",true)),"no observer command")
		check(race.rng.state==state_before,"observer RNG unchanged")
		if not bool(obs.get("valid",false)) or not bool(judgement.get("valid",false)): continue
		counts.observed_intervals+=1
		var observations: Dictionary={}
		for item in obs.observations:
			observations[int(item.car_id)]=item
			if bool(item.opportunity): counts.opportunity_samples+=1
		for result in judgement.judgements:
			if not bool(result.planning_ready): continue
			counts.planning_ready_samples+=1
			var actor: int=int(result.car_id)
			var rival_id: int=int(result.rival_id)
			if pending.has(actor): continue
			var row: Dictionary=observations.get(actor,{})
			check(bool(row.get("opportunity",false)) and int(row.get("rival_id",-1))==rival_id,"same-rival readiness provenance")
			var a: Dictionary=current.get(actor,{})
			var b: Dictionary=current.get(rival_id,{})
			if not eligible(a) or not eligible(b): continue
			pending[actor]={"rival_id":rival_id,"start_tick":session.tick,"initial_gap_m":float(row.center_gap_m),"actor_stops":int(a.get("stops",0)),"rival_stops":int(b.get("stops",0)),"crossed":false}
			counts.episode_started+=1
	counts.episode_open=pending.size()
	var passes: int=0
	var finished: int=0
	for car in race.cars:
		passes+=int(car.get("combat_passes",0))
		if bool(car.finished): finished+=1
	var final_hash: String=Codec.sporting_hash(race,session.policy)
	check(race.finished and finished==24 and int(session.tick)==int(expected.ticks),"original full race to flag")
	check(final_hash==str(expected.hash),"exact historical sporting hash; no observer side effects")
	check(passes==int(expected.passes) and counts.outside_completed==int(expected.outside),"historical sporting and 074 natural outside counts")
	check(reverse==0,"no reverse progress")
	check(counts.observed_intervals>0 and counts.opportunity_samples>0,"actual natural opportunity observations")
	check(counts.episode_started==counts.episode_clearance+counts.episode_expired+counts.episode_ineligible+counts.episode_recross+counts.episode_open,"episode complete accounting")
	check(counts.episode_started<=counts.planning_ready_samples and counts.planning_ready_samples<=counts.opportunity_samples,"no manufactured episode")
	var pinned: Array=EXPECTED_COUNTS[key]
	var actual: Array=[counts.observed_intervals,counts.opportunity_samples,counts.planning_ready_samples,counts.episode_started,counts.episode_clearance,counts.episode_expired,counts.episode_ineligible,counts.episode_recross,counts.episode_open]
	check(actual==pinned,"stage38 exact native natural-observer regression")
	print("METRIC_NATURAL_OVERTAKING_REPORT ",JSON.stringify({"track":code,"revision":revision,"seed":42,"climate":"Seco","full_distance":true,"finished":race.finished,"finished_cars":finished,"ticks":session.tick,"hash":final_hash,"historical_hash_match":final_hash==str(expected.hash),"engine_passes":passes,"reverse":reverse,"counts":counts,"progress_witnesses":evidence,"metric_mapping":false,"motion_authorized":false,"sporting_ready":false}))
	if failures.is_empty(): print("METRIC_NATURAL_OVERTAKING_PASS")
	quit(0 if failures.is_empty() else 1)
