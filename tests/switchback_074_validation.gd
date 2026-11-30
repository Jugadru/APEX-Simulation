extends SceneTree
## Revision-specific A/B, deterministic archive and full-distance validation.
const P = preload("res://scripts/core/race_side_by_side_074.gd")
const S = preload("res://scripts/core/race_switchback_074.gd")
const Audit = preload("res://tests/switchback_sequence_audit_074.gd")
const Race = preload("res://scripts/race_engine.gd")
const Replay = preload("res://scripts/core/race_replay_0660.gd")
const Codec = preload("res://scripts/core/race_state_codec_0660.gd")
const Space = preload("res://scripts/core/race_space_0655.gd")
const Merge = preload("res://scripts/core/race_merge_traffic_0669174.gd")
var failures: Array[String] = []
func _initialize() -> void: call_deferred("run")
func check(ok: bool, label: String) -> void:
	if not ok:
		if failures.size()<30: failures.append(label)
		printerr("SWITCH074_VALIDATION_FAIL ",label)
func session_for(data: Dictionary, track: Dictionary, climate: String, seed: int, revision: String, record: bool):
	var race = Race.new(data.teams,"Ferrari",seed,{},track,{})
	race.configure_weather(climate)
	var session = Replay.new()
	session.attach(race,{}, {},record)
	session.recorded_simulation_revision=revision
	session.racecraft_audit_enabled=false
	return session

func drive(session, ticks: int, stop_at_v21: bool=false) -> Dictionary:
	var race = session.race
	var actor: int = int(race.player_cars()[0].id)
	var initial_stops: int = int(race.player_cars()[0].stops)
	var saw_v4: bool = false
	var pit_lap: int = -1
	var overlaps: int = 0
	var reverse: int = 0
	var stationary: int = 0
	var samples: int = 0
	var reasons: Dictionary = {}
	var pending_outside: Dictionary={}
	var pending_switch: Dictionary={}
	var switch_examples: Array=[]
	var last_pair_line: Dictionary={}
	var times: Array[float] = []
	var memory_peak: int = 0
	var timed_ticks: int = 0
	var timed_us: int = 0
	var rapid: int = 0
	var last_dir: Dictionary = {}
	var last_tick: Dictionary = {}
	# One bounded observed episode at a time, no changes to sporting inputs.
	var trace_id: int=-1
	var trace_rival: int=-1
	var trace_start: int=-1
	var trace_counts: Dictionary={}
	var trace_rows: Array=[]
	var trace_samples: Array=[]
	var matched_rows: Array=[]
	var trace_enabled: bool=OS.get_environment("APEX_SWITCH074_TRACK")=="JPN" and OS.get_environment("APEX_SWITCH074_MODE")=="full" and session.recorded_simulation_revision==Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION
	for tick in range(ticks):
		if race.finished: break
		var before: Dictionary = {}
		for c in race.cars: before[c.id]=c.duplicate(false)
		if trace_enabled:
			if trace_id<0:
				for actor_id in pending_switch:
					var episode: Dictionary=pending_switch[actor_id]
					if bool(episode.center):
						trace_id=int(actor_id)
						trace_rival=int(episode.rival)
						trace_start=tick
						trace_rows=[]
						break
			race.set_meta(&"switchback_diagnostics",{"target_id":trace_id,"rival_id_expected":trace_rival,"counterfactual":matched_rows.size()<180 and tick%5==0} if trace_id>=0 else {})
		var start: int = Time.get_ticks_usec()
		if not session.step_tick():
			check(false,"tick rejected");break
		var elapsed: int = Time.get_ticks_usec()-start
		if tick>=120:
			timed_ticks+=1;timed_us+=elapsed
			if tick%5==0: times.append(float(elapsed))
		if tick%100==0: memory_peak=maxi(memory_peak,int(Performance.get_monitor(Performance.MEMORY_STATIC)))
		var active: Array = []
		var current: Dictionary={}
		for car in race.cars: current[int(car.id)]=car
		if trace_enabled and trace_id>=0 and current.has(trace_id) and current.has(trace_rival):
			var diag: Dictionary=race.get_meta(&"switchback_diagnostics",{})
			var own: Dictionary=current[trace_id]
			var rival: Dictionary=current[trace_rival]
			var cut_now: Dictionary=own.get(S.KEY,{})
			if diag.has("matched_tick") and not diag.matched_tick.is_empty():
				matched_rows.append({"tick":tick,"driver":trace_id,"rival":trace_rival,"prior_gap_units":(float(before[trace_id].progress)-float(before[trace_rival].progress))*float(race.space_profile.length),"prior_phase":before[trace_id].get(S.KEY,{}).get("phase",""),"arms":diag.matched_tick.duplicate(true)})
			var why: String=str(diag.get("exit_evidence_reason","no_tactical_target"))
			trace_counts[why]=int(trace_counts.get(why,0))+1
			var prep: Dictionary=diag.get("preparation",{})
			var final_tactic: Dictionary=diag.get("final_tactic",{})
			var label: String=why+"|"+str(prep.get("reason",""))+"|"+str(final_tactic.get("commit",false))+"|"+str(cut_now.get("phase",""))+"|"+str(diag.has("voluntary_cap"))+"|"+str(diag.has("swept_cap"))
			if trace_rows.size()<24 and (trace_rows.is_empty() or str(trace_rows.back().label)!=label or tick%10==0):
				trace_rows.append({"tick":tick,"label":label,"gap":(float(own.progress)-float(rival.progress))*float(race.space_profile.length),"sep":absf(float(own.race_lane)-float(rival.race_lane)),"own_mps":own.get("longitudinal_069_mps",0.0),"rival_mps":rival.get("longitudinal_069_mps",0.0),"charge":own.get("attack_charge",0.0),"combat":own.get("combat_state",""),"diag":diag.duplicate(true)})
		for c in race.cars:
			var id: int=int(c.id)
			var old: Dictionary=before[id]
			var plan: Dictionary=c.get(P.KEY,{})
			if not plan.is_empty():
				samples+=1
				var reason: String="hold_changed" if bool(plan.hold_changed) else "hold_unchanged"
				reasons["max_duration_s"]=maxf(float(reasons.get("max_duration_s",0.0)),float(plan.duration_s))
				check(float(plan.gap_units)<=P.RELEASE_GAP+0.000001,"pair releases beyond envelope")
				check(float(plan.clear_s)<P.CLEAR_GRACE_S+0.000001,"no stale non-overlap lock")
				reasons["max_clear_s"]=maxf(float(reasons.get("max_clear_s",0.0)),float(plan.clear_s))
				reasons["max_overlap_s"]=maxf(float(reasons.get("max_overlap_s",0.0)),float(plan.overlap_s))
				if str(plan.line) in ["inside","outside"] and absf(float(plan.path_distance_delta_m))>0.000001:
					var line: String=str(plan.line)+"_motion"
					reasons[line]=int(reasons.get(line,0))+1
				reasons[reason]=int(reasons.get(reason,0))+1
			# Track the same rival and actual order crossing, then body clearance.
			# Pair observations alone do not establish a completed outside pass.
			if not plan.is_empty() and current.has(int(plan.rival)) and before.has(int(plan.rival)) and Space.active(c) and Space.active(old):
				var rival: Dictionary=current[int(plan.rival)]
				var rival_old: Dictionary=before[int(plan.rival)]
				if Space.active(rival) and Space.active(rival_old):
					var signed_gap: float=(float(c.progress)-float(rival.progress))*float(race.space_profile.length)
					var old_gap: float=float(old.progress)-float(rival_old.progress)
					if old_gap<=0.0 and signed_gap>0.0 and str(plan.line)=="outside" and float(plan.overlap_s)>0.0:
						pending_outside[id]={"rival":int(plan.rival),"tick":tick}
						reasons["outside_crossings"]=int(reasons.get("outside_crossings",0))+1
					var previous_line: Dictionary=last_pair_line.get(id,{})
					if float(plan.overlap_s)>0.2 and int(previous_line.get("rival",-1))==int(plan.rival) and str(previous_line.get("line","")) in ["inside","outside"] and str(plan.line) in ["inside","outside"] and str(previous_line.line)!=str(plan.line):
						reasons["continuous_direction_changes"]=int(reasons.get("continuous_direction_changes",0))+1
					if float(plan.overlap_s)>0.0 and str(plan.line) in ["inside","outside"]: last_pair_line[id]={"rival":int(plan.rival),"line":str(plan.line)}
					elif float(plan.overlap_s)<=0.0: last_pair_line.erase(id)
			else: last_pair_line.erase(id)
			if pending_outside.has(id):
				var p: Dictionary=pending_outside[id]
				var rival: Dictionary=current.get(int(p.rival),{})
				if rival.is_empty() or not Space.active(c) or not Space.active(rival) or tick-int(p.tick)>50:
					pending_outside.erase(id)
				else:
					var clearance: float=(float(c.progress)-float(rival.progress))*float(race.space_profile.length)
					if clearance>=P.BODY:
						reasons["outside_completed"]=int(reasons.get("outside_completed",0))+1
						pending_outside.erase(id)
					elif clearance<=0.0: pending_outside.erase(id)
			var cut: Dictionary=c.get(S.KEY,{})
			if not cut.is_empty():
				var phase: String=str(cut.phase)
				reasons["switch_"+phase]=int(reasons.get("switch_"+phase,0))+1
				if phase in ["CROSS","READY"] and absf(float(cut.actual_step))>0.000001: reasons["switch_motion"]=int(reasons.get("switch_motion",0))+1
				if bool(cut.get("effective_cross",false)): reasons["switch_effective_cross"]=int(reasons.get("switch_effective_cross",0))+1
				var why: String="switch_reason_"+str(cut.get("reason","unknown"))
				reasons[why]=int(reasons.get(why,0))+1
				check(float(cut.age_s)<=S.MAX_AGE+0.000001,"bounded switch memory")
				if phase=="HANDOFF": check(float(cut.handoff_age_s)<=S.HANDOFF_MAX_S+0.000001,"bounded accepted attack handoff")
			if session.recorded_simulation_revision==Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION:
				var sequence: Dictionary=Audit.observe(pending_switch,c,old,current,before,float(race.space_profile.length),tick)
				if not sequence.is_empty():
					var sequence_key: String="switch_sequence_"+str(sequence.event)
					reasons[sequence_key]=int(reasons.get(sequence_key,0))+1
					if str(sequence.event)=="completed" and switch_examples.size()<8: switch_examples.append(sequence)
					if str(sequence.event)=="expired" and bool(sequence.get("center",false)):
						reasons["switch_expired_after_center"]=int(reasons.get("switch_expired_after_center",0))+1
						if bool(sequence.get("attack_seen",false)): reasons["switch_expired_after_attack"]=int(reasons.get("switch_expired_after_attack",0))+1
						if not reasons.has("switch_closest_expired_gap"): reasons["switch_closest_expired_gap"]=float(sequence.closest_gap_units)
						else: reasons["switch_closest_expired_gap"]=maxf(float(reasons.switch_closest_expired_gap),float(sequence.closest_gap_units))
			if session.recorded_simulation_revision==Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION:
				check(not c.has(S.KEY),"048 state unchanged")
			if race.clock<24.0 or not Space.active(c) or not Space.active(old):
				last_dir.erase(id);last_tick.erase(id);continue
			active.append(c)
			var delta: float=float(c.progress)-float(old.progress)
			if delta < -0.00000001: reverse+=1
			if delta <= 0.00000001: stationary+=1
			var lane_delta: float=float(c.race_lane)-float(old.race_lane)
			if absf(lane_delta)>0.025:
				var direction: float=signf(lane_delta)
				if last_dir.has(id) and float(last_dir[id])!=direction and tick-int(last_tick[id])<=10: rapid+=1
				last_dir[id]=direction;last_tick[id]=tick
		if trace_enabled and trace_id>=0 and (not pending_switch.has(trace_id) or tick-trace_start>=75):
			if trace_samples.size()<12: trace_samples.append({"driver":trace_id,"rival":trace_rival,"start":trace_start,"end":tick,"rows":trace_rows})
			trace_id=-1
			trace_rival=-1
		for i in range(active.size()):
			for j in range(i+1,active.size()):
				var gap: float=absf(Merge.relative_gap(float(active[i].progress),float(active[j].progress),float(race.space_profile.length)))
				if gap<6.39999 and absf(float(active[i].race_lane)-float(active[j].race_lane))<2.94999: overlaps+=1
		if stop_at_v21:
			var player: Dictionary=race.player_cars()[0]
			var lap: int=int(floor(maxf(0.0,float(player.progress))))+1
			if lap==4: saw_v4=true
			if int(player.stops)>initial_stops:
				pit_lap=lap
				check(saw_v4 and lap==21 and int(player.pit_scheduled_lap)==0,"manual pit must execute on V21")
				break
			if tick>=3 and int(player.pit_scheduled_lap)!=21:
				check(false,"manual V21 lost");break
			if bool(player.finished) or lap>21: break
	if trace_enabled:
		race.remove_meta(&"switchback_diagnostics")
		print("SWITCH074_NATURAL_TRACE ",JSON.stringify({"counts":trace_counts,"samples":trace_samples,"coverage":"one selected post-center episode at a time; first 12 completed traces, no claim of exhaustive sampling"}))
		print("SWITCH074_MATCHED_TICKS ",JSON.stringify({"samples":matched_rows,"coverage":"every fifth tick of selected post-center episodes; at most 180; same frozen inputs; one tick only, not an enduring causal pass"}))
	var attempts: int=0
	var passes: int=0
	var finished: int=0
	for c in race.cars:
		attempts+=int(c.get("combat_attempts",0))
		passes+=int(c.get("combat_passes",0))
		if bool(c.finished): finished+=1
	times.sort()
	var p95: float=times[int(floor(0.95*float(times.size()-1)))] if not times.is_empty() else 0.0
	return {"ticks":session.tick,"hash":Codec.sporting_hash(race,session.policy),"samples":samples,"reasons":reasons,"switch_examples":switch_examples,"overlaps":overlaps,"reverse":reverse,"stationary":stationary,"rapid_reversals":rapid,"attempts":attempts,"passes":passes,"finished":race.finished,"finished_cars":finished,"pit_lap":pit_lap,"mean_tick_us":float(timed_us)/maxi(1,timed_ticks),"p95_sample_us":p95,"peak_static_bytes_sampled":memory_peak}

func run() -> void:
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var code: String=OS.get_environment("APEX_SWITCH074_TRACK")
	var climate: String=OS.get_environment("APEX_SWITCH074_CLIMATE")
	var seed: int=int(OS.get_environment("APEX_SWITCH074_SEED"))
	var mode: String=OS.get_environment("APEX_SWITCH074_MODE")
	var track: Dictionary={}
	for t in data.tracks:
		if str(t.code)==code: track=t;break
	if track.is_empty() or seed<=0 or climate.is_empty():
		printerr("SWITCH074_VALIDATION_FAIL invalid matrix inputs");quit(1);return
	# Isolated profiling: exactly ONE sporting session in this Godot process.
	if mode in ["perf_short","perf_full"]:
		var revision_code: String=OS.get_environment("APEX_SWITCH074_REVISION")
		if revision_code not in ["048","049"]:
			printerr("SWITCH074_VALIDATION_FAIL invalid performance revision");quit(1);return
		var revision: String=Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION if revision_code=="048" else Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION
		var isolated = session_for(data,track,climate,seed,revision,false)
		var measured: Dictionary=drive(isolated,45000 if mode=="perf_full" else 1800)
		check(int(measured.reverse)==0,"isolated no reverse")
		if revision_code=="048": check(int(measured.reasons.get("switch_motion",0))==0,"historical switch state untouched")
		if mode=="perf_full": check(bool(measured.finished) and int(measured.finished_cars)==24,"isolated full GP")
		print("SWITCH074_ISOLATED_REPORT ",JSON.stringify({"revision":revision_code,"track":code,"climate":climate,"seed":seed,"mode":mode,"result":measured}))
		if failures.is_empty(): print("SWITCHBACK_074_VALIDATION_PASS")
		quit(0 if failures.is_empty() else 1)
		return
	var baseline = session_for(data,track,climate,seed,Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION,false)
	var candidate = session_for(data,track,climate,seed,Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION,false)
	if mode=="v21":
		var actor: int=int(candidate.race.player_cars()[0].id)
		var compounds: Array=candidate.race.available_pit_compounds()
		var compound: String="Chuva" if compounds.has("Chuva") else str(compounds[0])
		check(candidate.enqueue("schedule_pit",[actor,compound,21],3),"V21 enqueue")
		var result: Dictionary=drive(candidate,26000,true)
		check(int(result.pit_lap)==21,"V21 actually reached")
		check(int(result.reverse)==0,"candidate without reverse progress")
		print("SWITCH074_V21_REPORT ",JSON.stringify(result))
	else:
		var full: bool=mode=="full"
		var ticks: int=45000 if full else 1800
		var old: Dictionary=drive(baseline,ticks)
		var new: Dictionary=drive(candidate,ticks)
		if code=="JPN" and full:
			check(int(new.samples)>0 and float(new.reasons.get("max_overlap_s",0.0))>=2.0 and int(new.reasons.get("hold_changed",0))>0,"Suzuka sustained physical overlap")
			check(int(new.reasons.get("inside_motion",0))>0 and int(new.reasons.get("outside_motion",0))>0,"Suzuka differentiated paths actually active")
			check(int(new.reasons.get("outside_completed",0))>0,"Suzuka natural outside crossing completed to body clearance")
			check(int(new.reasons.get("continuous_direction_changes",0))>0,"Suzuka physical overlap survives signed corner transitions")
			if seed==42 and climate=="Seco":
				check(str(old.hash)=="1e3a5b9cd7b923d4ef5fa610e6442d4a3d32f4e4e070287ecda906222d5b6bfe","048 Suzuka full historical hash")
			if seed==123 and climate=="Seco":
				check(str(old.hash)=="322302bcf5b938cf23bb922d002570f4a9f9c88ff568a9c598a6f26e4ce9170c","048 Suzuka seed123 full historical hash")
				# 049 candidate changed intentionally; 048 reference stays pinned.
			check(int(new.reasons.get("switch_motion",0))>0,"natural switchback lateral effect in Suzuka")
			check(int(new.reasons.get("switch_effective_cross",0))>0,"natural switchback actually changes resolved trajectory versus base intent")
			check(int(new.reasons.get("switch_sequence_completed",0))>0,"natural same-rival cutback sequence completed to body clearance")
		check(int(new.reverse)==0,"no reverse progress")
		check(int(new.overlaps)<=int(old.overlaps),"overlap regression")
		check(int(new.stationary)<=int(old.stationary)+maxi(2,ceili(float(old.stationary)*0.10)),"stationary regression")
		check(int(new.rapid_reversals)<=int(old.rapid_reversals)+maxi(3,ceili(float(old.rapid_reversals)*0.10)),"rapid steering regression")
		if full:
			if code=="ITA":
				check(str(old.hash)=="7cab2de479477f5b39041cf11af02f5561139e410482ad302e3719ddc9766d62","048 Monza full historical hash")
				# 049 candidate changed intentionally; 048 reference stays pinned.
			check(bool(old.finished) and bool(new.finished) and int(new.finished_cars)==24,"full race to flag")
		else:
			var rec = session_for(data,track,climate,seed,Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION,true)
			var live = session_for(data,track,climate,seed,Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION,false)
			var actor: int=int(rec.race.player_cars()[0].id)
			for session in [rec,live]:
				check(session.enqueue("set_pace",[actor,"Conservar"],135),"pace command")
				check(session.enqueue("set_pace",[actor,"Atacar"],235),"pace command")
			for i in range(330):
				if not rec.step_tick() or not live.step_tick():
					check(false,"record/live tick");break
			var expected: String=Codec.sporting_hash(rec.race,rec.policy)
			check(expected==Codec.sporting_hash(live.race,live.policy),"record/live equivalence")
			var archive=Replay.new()
			var loaded: bool=archive.load_data(rec.export_data())
			check(loaded,"049 archive import")
			if loaded:
				check(archive.seek(330) and archive.seek(150) and archive.seek(330) and archive.first_divergence<0,"049 seek roundtrip")
				check(Codec.sporting_hash(archive.race,archive.policy)==expected,"049 archive sporting hash")
		print("SWITCH074_AB_REPORT ",JSON.stringify({"track":code,"climate":climate,"seed":seed,"mode":mode,"048":old,"049":new,"mean_ratio":float(new.mean_tick_us)/maxf(1.0,float(old.mean_tick_us)),"timing":"advisory shared runner, no FPS claim"}))
	if failures.is_empty(): print("SWITCHBACK_074_VALIDATION_PASS")
	quit(0 if failures.is_empty() else 1)
