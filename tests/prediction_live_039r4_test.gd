extends SceneTree
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
const Session=preload("res://scripts/experimental/race_prediction_session_039r4.gd")
const Utility=preload("res://scripts/experimental/race_utility_session_039r3.gd")
const Observer=preload("res://scripts/experimental/race_opportunity_observer.gd")
var failures: Array[String]=[]
var checks: int=0
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures.append(label)
		printerr("PREDICTION_LIVE_039R4_FAIL ",label)
func make_session(data: Dictionary,track: Dictionary,seed: int,climate: String):
	var race=Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session=Replay.new()
	session.attach(race,{},{},false)
	session.recorded_simulation_revision=Replay.BRAKING_INTELLIGENCE_SIMULATION_REVISION
	session.racecraft_audit_enabled=false
	return session
func metric() -> Dictionary:
	return {"issued":0,"scored":0,"censored":0,"cv_abs":0.0,"ca_abs":0.0,"cv_sq":0.0,"ca_sq":0.0,"cv_covered":0,"ca_covered":0,"cv_radius":0.0,"ca_radius":0.0}
func score_due(rows: Array,frame: Dictionary,metrics: Dictionary,lap_m: float) -> void:
	var indexed: Dictionary=Observer._index(frame)
	for row in rows:
		var f: Dictionary=row.forecast
		var m: Dictionary=metrics[int(roundf(float(f.horizon_s)*5.0))]
		if not indexed.has(row.car_id) or not indexed.has(row.rival_id) or not Observer._active(indexed[row.car_id]) or not Observer._active(indexed[row.rival_id]):
			m.censored+=1
			continue
		var actual: float=(float(indexed[row.rival_id].progress)-float(indexed[row.car_id].progress))*lap_m
		check(is_finite(actual),"finite future gap")
		var cv: float=absf(actual-float(f.cv_gap_m))
		var ca: float=absf(actual-float(f.ca_gap_m))
		m.scored+=1
		m.cv_abs+=cv
		m.ca_abs+=ca
		m.cv_sq+=cv*cv
		m.ca_sq+=ca*ca
		m.cv_covered+=int(cv<=float(f.cv_radius_m))
		m.ca_covered+=int(ca<=float(f.ca_radius_m))
		m.cv_radius+=float(f.cv_radius_m)
		m.ca_radius+=float(f.ca_radius_m)
func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var reports: Array=[]
	for scenario in [{"code":"ITA","seed":42,"climate":"Seco","selected":26,"holds":550},{"code":"JPN","seed":123,"climate":"Chuva intensa","selected":1,"holds":575}]:
		var track: Dictionary={}
		for t in data.tracks:
			if t.code==scenario.code: track=t
		if track.is_empty():
			check(false,"missing track")
			continue
		var control=make_session(data,track,scenario.seed,scenario.climate)
		var candidate=make_session(data,track,scenario.seed,scenario.climate)
		var old=Utility.new()
		var observer=Session.new()
		var mirror=Session.new()
		var epoch: String="lab-"+str(scenario.code)
		var samples: int=0
		var selected: int=0
		var holds: int=0
		var forecast_pairs: int=0
		var abstentions: int=0
		var elapsed: int=0
		var forecast_calls: int=0
		var max_bytes: int=0
		var pending: Dictionary={}
		var metrics: Dictionary={2:metric(),5:metric(),10:metric()}
		for i in range(240):
			var ok_a: bool=control.step_tick()
			var ok_b: bool=candidate.step_tick()
			check(ok_a and ok_b,"paired step")
			if not ok_a or not ok_b: break
			# Only the test evaluator reads later observations, from independent control.
			if pending.has(control.tick):
				score_due(pending[control.tick],control.race.get_state_snapshot(),metrics,float(track.lap_km)*1000.0)
				pending.erase(control.tick)
			if candidate.tick<120 or candidate.tick%5!=0: continue
			var snapshot: PackedByteArray=var_to_bytes(candidate.race.get_state_snapshot())
			var rng: int=candidate.race.rng.state
			var before: String=Codec.sporting_hash(candidate.race,candidate.policy)
			var a: Dictionary=old.begin(candidate,epoch) if samples==0 else old.sample(candidate,epoch)
			var b: Dictionary=observer.begin(candidate,epoch) if samples==0 else observer.sample(candidate,epoch)
			var c: Dictionary=mirror.begin(candidate,epoch) if samples==0 else mirror.sample(candidate,epoch)
			check(a.ok and b.ok and c.ok,"accepted sample")
			check(var_to_bytes(old.view())==var_to_bytes(observer.view()),"memory identical")
			if samples>0:
				var prior: Dictionary=old.utility_view()
				check(var_to_bytes(prior)==var_to_bytes(observer.utility_view()),"utility identical")
				for d in prior.decisions:
					if d.intent=="observe_candidate": selected+=1
					else: holds+=1
				if candidate.tick<=230:
					var start: int=Time.get_ticks_usec()
					var prediction: Dictionary=observer.prediction_view()
					elapsed+=Time.get_ticks_usec()-start
					forecast_calls+=1
					check(prediction.valid and prediction.last_tick==candidate.tick and not prediction.motion_authorized and not prediction.sporting_ready,"valid causal view")
					var raw: PackedByteArray=var_to_bytes(prediction)
					check(raw==var_to_bytes(mirror.prediction_view()),"deterministic prediction")
					max_bytes=maxi(max_bytes,raw.size())
					var observed: Dictionary=observer.multi_view()
					check(prediction.predictions.size()+prediction.abstentions.size()==observed.pairs.size(),"all pairs accounted")
					forecast_pairs+=prediction.predictions.size()
					abstentions+=prediction.abstentions.size()
					for p in prediction.predictions:
						check(absf(float(p.observed_until_s)-float(candidate.race.get_state_snapshot().time))<0.000001,"no future sample")
						for f in p.forecasts:
							var step: int=int(roundf(float(f.horizon_s)*5.0))
							var due: int=int(candidate.tick)+step
							check(due>candidate.tick and due<=240,"future evaluation date")
							var m: Dictionary=metrics[step]
							m.issued+=1
							if not pending.has(due): pending[due]=[]
							pending[due].append({"car_id":p.car_id,"rival_id":p.rival_id,"forecast":f.duplicate(true)})
			check(var_to_bytes(candidate.race.get_state_snapshot())==snapshot and candidate.race.rng.state==rng and Codec.sporting_hash(candidate.race,candidate.policy)==before,"no mutation")
			samples+=1
		var end_hash: String=Codec.sporting_hash(candidate.race,candidate.policy)
		check(end_hash==Codec.sporting_hash(control.race,control.policy),"sporting A/B hash")
		var pinned: String="f51cf368bef6efc47d1abac4b393bcb9a09162b749aa74443ffc4ac2853deb91" if scenario.code=="ITA" else "67766fe4326f61a5e9684261a9e03a5d5375a2d7e70eca1cdc82bc95b9c841eb"
		check(end_hash==pinned,"historical hash")
		check(samples==25 and observer.view().drivers.size()==24,"complete matrix")
		check(selected==scenario.selected and holds==scenario.holds,"39R3 pinned intentions")
		check(pending.is_empty() and forecast_pairs>0 and forecast_calls==22,"complete forecast evaluation")
		var horizon_reports: Array=[]
		for step in [2,5,10]:
			var m: Dictionary=metrics[step]
			check(m.issued==forecast_pairs and m.issued==m.scored+m.censored and m.scored>0,"horizon accounting")
			var n: float=maxf(1.0,float(m.scored))
			horizon_reports.append({"horizon_s":float(step)*0.2,"issued":m.issued,"scored":m.scored,"censored":m.censored,"cv_mae_m":float(m.cv_abs)/n,"ca_mae_m":float(m.ca_abs)/n,"cv_rmse_m":sqrt(float(m.cv_sq)/n),"ca_rmse_m":sqrt(float(m.ca_sq)/n),"cv_coverage":float(m.cv_covered)/n,"ca_coverage":float(m.ca_covered)/n,"cv_mean_radius_m":float(m.cv_radius)/n,"ca_mean_radius_m":float(m.ca_radius)/n})
		reports.append({"track":scenario.code,"seed":scenario.seed,"climate":scenario.climate,"samples":samples,"selected":selected,"holds":holds,"forecast_pairs":forecast_pairs,"abstentions":abstentions,"mean_view_usec":float(elapsed)/maxf(1.0,float(forecast_calls)),"max_output_bytes":max_bytes,"horizons":horizon_reports,"hash":end_hash})
	print("PREDICTION_LIVE_039R4_REPORT ",JSON.stringify({"checks":checks,"failures":failures.size(),"scenarios":reports,"sporting_ready":false}))
	if failures.is_empty(): print("PREDICTION_LIVE_039R4_PASS")
	quit(0 if failures.is_empty() else 1)
