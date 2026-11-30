extends SceneTree
const S=preload("res://scripts/core/race_switchback_074.gd")
const Audit=preload("res://tests/switchback_sequence_audit_074.gd")
const L=preload("res://scripts/core/race_longitudinal_069.gd")
const Space=preload("res://scripts/core/race_space_0655.gd")
const Race=preload("res://scripts/race_engine.gd")
const Replay=preload("res://scripts/core/race_replay_0660.gd")
const Codec=preload("res://scripts/core/race_state_codec_0660.gd")
var failures: Array[String]=[]
func _initialize() -> void: call_deferred("run")
func check(ok: bool,label: String) -> void:
	if not ok: failures.append(label);printerr("SWITCHBACK_074_FAIL ",label)
func car(id: int,p: float,lane: float) -> Dictionary:
	return {"id":id,"progress":p,"race_lane":lane,"pit_left":0.0,"finished":false,"skill":90.0,"spatial_awareness":90.0,"risk_tolerance":55.0,"defense_aggression":0.0,"attack_charge":0.0,"combat_state":"clear","combat_target_id":-1,"combat_attempts":0,"combat_pass_pending":false,"combat_hesitation_s":0.0,"wear":0.0,"combat_cooldown":0.0,"race_defending_against":-1,"race_defense_line":lane,"tire":"Médio",L.KEY:60.0}
func metric(p: float) -> Dictionary:
	return {"target":83.333333,"decision_pace":83.333333,"line_load":0.5,"ahead_load":0.3,"line_ratio":-0.5,L.KEY:{"legacy_factor":1.0,"load":0.5,"ahead_load":0.3,"mean":0.3,"progress":p,"corners":[{"apex":0.4,"severity":0.8,"direction":1.0,"brake_bins":16.0,"exit_bins":16.0}]}}
func fixture() -> void:
	var c: Dictionary=car(1,0.390,-1.6)
	var d: Dictionary=car(2,0.406,1.6)
	var order: Array=[c,d]
	var intent: Dictionary={"state":"closing","target":2,"defending":-1,"lane":-1.6,"goal":-1.6,"pace":83.333333,"independent_memory":{"wanted":-1.6,"aim":-1.6,"velocity":0.0}}
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var armed: Dictionary=S.decide(c,d,intent,metric(c.progress),order,2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(armed.get("phase",""))=="ARMED","entry observes defender inside")
	c[S.KEY]=armed
	# Externally supplied successive observations are a controlled fixture:
	# opponent has opened the inside exit, no scripted movement inside plan.
	c.progress=0.410;d.progress=0.426;d.race_lane=-1.6
	var crossing: Dictionary=S.decide(c,d,intent,metric(c.progress),order,2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(crossing.get("phase",""))=="CROSS" and float(crossing.get("goal",0.0))>0.0,"exit opens delayed inside line")
	check(S.decide(c,d,intent,metric(c.progress),order,2.95,true,false,1000.0,5000.0,dry,0.2).is_empty(),"narrowing veto")
	check(S.decide(c,d,intent,metric(c.progress),order,2.95,false,true,1000.0,5000.0,dry,0.2).is_empty(),"occupied duel veto")
	check(S.decide(c,d,intent,metric(c.progress),order,2.95,false,false,1000.0,5000.0,{"wetness_factor":0.8},0.2).is_empty(),"heavy rain veto")
	var third: Dictionary=car(3,0.408,1.6)
	var blocked: Dictionary=S.decide(c,d,intent,metric(c.progress),[c,d,third],2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(blocked.get("phase",""))=="WAIT_EXIT" and str(blocked.get("reason",""))=="forecast_blocked","third car veto retains passive observation only")
	var unchanged: Dictionary=intent.duplicate(true)
	S.apply({1:blocked},{1:intent},0.2,dry)
	check(intent==unchanged,"blocked wait does not command movement")
	var unsafe: Dictionary=d.duplicate();unsafe.progress=0.416
	check(S.decide(c,unsafe,intent,metric(c.progress),[c,unsafe],2.95,false,false,1000.0,5000.0,dry,0.2).is_empty(),"body clearance veto")
	var not_open: Dictionary=d.duplicate();not_open.race_lane=1.6
	var wait: Dictionary=S.decide(c,not_open,intent,metric(c.progress),[c,not_open],2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(wait.get("reason",""))=="defender_not_open","wait for observed opening")
	c[S.KEY]=wait
	var partly_open: Dictionary=d.duplicate();partly_open.race_lane=1.0
	var resumed: Dictionary=S.decide(c,partly_open,intent,metric(c.progress),[c,partly_open],2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(resumed.get("phase",""))=="WAIT_EXIT" and str(resumed.get("reason",""))=="no_full_exit_corridor","partial opening without full destination corridor must wait")
	c[S.KEY]=armed
	var original_pace: float=float(intent.pace)
	S.apply({1:crossing},{1:intent},0.2,dry)
	check(float(intent.pace)==original_pace and float(intent.independent_memory.wanted)>-1.6,"bounded lateral movement only")
	var metrics: Dictionary={1:metric(c.progress),2:metric(d.progress)}
	var track: Dictionary={"code":"LAB_CUTBACK","lap_km":5.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var frozen: PackedByteArray=var_to_bytes([order,metrics])
	var base: Dictionary=Space.plan(order,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true,false)
	var candidate: Dictionary=Space.plan(order,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true,true)
	check(var_to_bytes([order,metrics])==frozen,"frozen inputs")
	var actual: Dictionary=candidate[1].states.get(S.KEY,{})
	check(str(actual.get("phase",""))=="CROSS" and float(actual.get("actual_step",0.0))>0.0,"real RaceSpace executes cutback")
	check(bool(actual.get("effective_cross",false)) and float(candidate[1].states.race_lane)>float(base[1].states.race_lane),"actual movement differs from unmodified 048 intent")
	check(not base[1].states.has(S.KEY),"048 unchanged")
	check(float(candidate[1].progress)>=float(c.progress) and str(candidate[1].event)!="attack","no fake pass or reverse")
	print("SWITCHBACK_074_FIXTURE ",JSON.stringify({"armed":armed,"exit":actual,"base_lane":base[1].states.race_lane,"candidate_lane":candidate[1].states.race_lane}))
# Audit classifier fixture only; supplied observations are not an engine pass.
func audit_fixture() -> void:
	var c: Dictionary=car(1,0.390,-0.1)
	var d: Dictionary=car(2,0.400,-1.6)
	var old: Dictionary=c.duplicate(true)
	var old_d: Dictionary=d.duplicate(true)
	c.race_lane=0.1
	c[S.KEY]={"rival":2,"direction":1.0,"entry_lane":-1.6,"effective_cross":true,"actual_step":0.2,"apex":0.38}
	var pending: Dictionary={}
	var out: Dictionary=Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,1)
	check(str(out.get("event",""))=="center_cross","audit recognizes physical center crossing")
	old=c.duplicate(true);old_d=d.duplicate(true)
	c.erase(S.KEY);c.progress=0.401;c.race_lane=1.6
	out=Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,2)
	check(str(out.get("event",""))=="order_cross","audit recognizes actual order crossing")
	old=c.duplicate(true);c.progress=0.408
	out=Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,3)
	check(str(out.get("event",""))=="completed" and pending.is_empty(),"audit confirms body clearance once")
	check(Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,4).is_empty(),"no duplicate completion")
	c.progress=0.390;c.race_lane=0.1
	old=c.duplicate(true);old.race_lane=-0.1
	c[S.KEY]={"rival":2,"direction":1.0,"entry_lane":-1.6,"effective_cross":false,"actual_step":0.2,"apex":0.38}
	check(Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,5).is_empty(),"ordinary movement cannot start switch sequence")
	c[S.KEY].effective_cross=true
	Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,6)
	d.pit_left=1.0
	out=Audit.observe(pending,c,old,{1:c,2:d},{1:old,2:old_d},1000.0,7)
	check(str(out.get("event",""))=="interrupted" and pending.is_empty(),"pit interrupts sequence")

# A matched frozen-state handoff: only the candidate may use observed
# relative SI speed for judgement; the original pace and solver remain.
func handoff_fixture() -> void:
	var c: Dictionary=car(1,0.410,1.6)
	var d: Dictionary=car(2,0.426,-1.6)
	c[L.KEY]=62.0
	c.attack_charge=1.5
	c.combat_target_id=2
	c["overtaking_preparation_073"]={"target":2,"stable_s":2.0,"relative_pace_s":0.7}
	c[S.KEY]={"rival":2,"apex":0.4,"direction":1.0,"center_crossed":true,"exit_age_s":0.2,"age_s":2.0,"phase":"CROSS","entry_lane":-1.6,"defender_entry_lane":1.6,"goal":2.95,"last_delta":0.01,"tail_s":0.0}
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var order: Array=[c,d]
	var m: Dictionary=metric(c.progress)
	var advantage: float=S.exit_advantage(c,d,m,16.0,2.95,false,order,1000.0,5000.0,dry,0.0)
	check(advantage>0.0 and advantage<=S.MAX_OBSERVED_ADVANTAGE_S,"real closing speed supports bounded exit judgement")
	var slower: Dictionary=c.duplicate(true);slower[L.KEY]=59.0
	check(S.exit_advantage(slower,d,m,16.0,2.95,false,[slower,d],1000.0,5000.0,dry,0.0)==0.0,"slower driver gets no artificial advantage")
	check(S.exit_advantage(c,d,m,16.0,2.95,true,order,1000.0,5000.0,dry,0.0)==0.0,"narrowing prevents exit judgement")
	check(S.exit_advantage(c,d,m,16.0,2.95,false,order,1000.0,5000.0,{"wetness_factor":0.8},0.0)==0.0,"heavy rain prevents exit judgement")
	var third: Dictionary=car(3,0.408,1.6)
	check(S.exit_advantage(c,d,m,16.0,2.95,false,[c,d,third],1000.0,5000.0,dry,0.0)==0.0,"third car prevents exit judgement")
	var intent: Dictionary={"state":"closing","target":2,"defending":-1,"lane":1.6,"goal":0.0,"pace":83.333333,"independent_memory":{"wanted":1.5,"aim":0.0,"velocity":-0.5}}
	var held: Dictionary=S.decide(c,d,intent,m,order,2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(held.get("phase",""))=="EXIT_HOLD" and float(held.get("goal",0.0))==float(c.race_lane),"clear exit corridor holds actual line")
	var track: Dictionary={"code":"LAB_HANDOFF","lap_km":5.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var metrics: Dictionary={1:m,2:metric(d.progress)}
	var frozen: PackedByteArray=var_to_bytes([order,metrics])
	var base: Dictionary=Space.plan(order,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true,false)
	var candidate: Dictionary=Space.plan(order,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true,true)
	check(var_to_bytes([order,metrics])==frozen,"handoff frozen inputs")
	check(str(base[1].event)!="attack" and str(candidate[1].event)=="attack" and int(candidate[1].states.combat_target_id)==2,"real attack handoff on same rival through normal gates")
	check(float(candidate[1].progress)>=float(c.progress),"handoff no reverse")
	print("SWITCHBACK_074_HANDOFF ",JSON.stringify({"observed_advantage_s":advantage,"base_event":base[1].event,"candidate_event":candidate[1].event,"base_lane":base[1].states.race_lane,"candidate_lane":candidate[1].states.race_lane}))

# Real swept-solver counterfactual from an explicitly seeded post-center
# state, no scripted positions or lane changes after initial setup.
# Both cars retain their real pace ceilings and SI acceleration; sustainable
# tactical pace is identical, as with a transient energy/exit advantage.
func handoff_endurance(faster: bool, enabled: bool) -> Dictionary:
	var c: Dictionary=car(1,0.410,0.5)
	var d: Dictionary=car(2,0.422,-1.6)
	c[L.KEY]=62.0 if faster else 59.0
	d[L.KEY]=60.0
	c.attack_charge=1.5
	c.combat_target_id=2
	c["overtaking_preparation_073"]={"target":2,"stable_s":2.0,"relative_pace_s":0.7}
	c[S.KEY]={"rival":2,"apex":0.4,"direction":1.0,"center_crossed":true,"exit_age_s":0.2,"age_s":2.0,"phase":"CROSS","entry_lane":-1.6,"defender_entry_lane":1.6,"goal":2.95,"last_delta":0.01,"tail_s":0.0}
	var grid: Array=[c,d]
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var track: Dictionary={"code":"LAB_HANDOFF","lap_km":5.0,"race_width_m":14.0,"overtake_zones":[[0.0,1.0]]}
	var attacked: bool=false
	var crossed: bool=false
	var completed: bool=false
	var safe: bool=true
	var held: int=0
	var trace: Array=[]
	var last_phase: String=""
	for tick in range(75):
		var metrics: Dictionary={}
		for actor in grid:
			var m: Dictionary=metric(float(actor.progress))
			m.target=68.0 if int(actor.id)==1 and faster else 90.0
			m.decision_pace=83.333333
			m.line_ratio=-0.6
			metrics[int(actor.id)]=m
		var prev: float=float(c.progress)-float(d.progress)
		var diagnosis: Dictionary={"target_id":1}
		var result: Dictionary=Space.plan(grid,metrics,0.2,track,{"length":1000.0},dry,false,false,true,false,30.0,false,false,true,true,true,false,true,false,false,false,false,false,false,true,true,true,enabled,diagnosis)
		attacked=attacked or str(result[1].event)=="attack"
		for actor in grid:
			var row: Dictionary=result[int(actor.id)]
			if float(row.progress)<float(actor.progress)-0.00000001: safe=false
			actor.progress=row.progress
			actor.merge(row.states,true)
		var cut: Dictionary=c.get(S.KEY,{})
		var phase: String=str(cut.get("phase",""))
		if phase=="HANDOFF": held+=1
		var gap: float=(float(c.progress)-float(d.progress))*1000.0
		var sep: float=absf(float(c.race_lane)-float(d.race_lane))
		if tick<16 or (phase!=last_phase and trace.size()<30):
			trace.append({"tick":tick,"gap":gap,"separation":sep,"lane":c.race_lane,"rival_lane":d.race_lane,"own_mps":c.get(L.KEY,0.0),"rival_mps":d.get(L.KEY,0.0),"phase":phase,"reason":cut.get("reason",""),"evidence":cut.get("observed_advantage_s",0.0),"combat":c.combat_state,"target":c.combat_target_id,"charge":c.attack_charge,"preparation":c.get("overtaking_preparation_073",{}),"blocked":c.get("race_space_blocked",false),"event":result[1].event,"diagnosis":diagnosis})
		last_phase=phase
		if absf(gap)<S.BODY-0.00001 and sep<S.WIDTH-0.00001: safe=false
		if prev<=0.0 and gap>0.0 and sep>=S.WIDTH-0.000001: crossed=true
		if crossed and gap>=S.BODY:
			completed=true
			break
	print("SWITCHBACK_074_TICK_TRACE ",JSON.stringify({"faster":faster,"enabled":enabled,"trace":trace}))
	return {"attacked":attacked,"crossed":crossed,"completed":completed,"safe":safe,"handoff_ticks":held,"final_gap_units":(float(c.progress)-float(d.progress))*1000.0}

# Controlled forecast counterfactual: no motion or race state is modified.
func sweep_fixture() -> void:
	var c: Dictionary=car(1,0.410,0.596)
	var d: Dictionary=car(2,0.4218138941,-1.6)
	c[L.KEY]=63.07
	d[L.KEY]=55.76470588
	c["racecraft_memory"]={"velocity":0.48}
	var dry: float=0.0
	var frozen: PackedByteArray=var_to_bytes([c,d])
	check(S.safe_corridor(c,d,[c,d],2.95,1000.0,5000.0,dry),"phased forecast permits actual lateral clearance before closing reserve")
	check(var_to_bytes([c,d])==frozen,"phased forecast does not mutate observations")
	var closing: Dictionary=d.duplicate(true)
	closing["racecraft_memory"]={"velocity":0.7}
	check(not S.safe_corridor(c,closing,[c,closing],2.95,1000.0,5000.0,dry),"adverse rival drift veto")
	var near: Dictionary=d.duplicate(true)
	near.progress=0.4185
	check(not S.safe_corridor(c,near,[c,near],2.95,1000.0,5000.0,dry),"insufficient rear reserve veto")
	var third: Dictionary=car(3,0.416,2.95)
	check(not S.safe_corridor(c,d,[c,d,third],2.95,1000.0,5000.0,dry),"third car full horizon veto")

# A real previously observed center crossing may retain passive exit memory
# below rear reserve. It cannot authorize an overlapping lateral sweep.
func exit_memory_fixture() -> void:
	var c: Dictionary=car(1,0.410,1.7)
	var d: Dictionary=car(2,0.417,-1.6)
	var dry: Dictionary={"grip_factor":1.0,"wetness_factor":0.0}
	var intent: Dictionary={"state":"closing","target":2,"defending":-1,"lane":1.7,"goal":1.7,"pace":83.333333,"independent_memory":{"wanted":1.7,"aim":1.7,"velocity":0.0}}
	c[S.KEY]={"rival":2,"apex":0.4,"direction":1.0,"center_crossed":true,"exit_age_s":0.2,"age_s":2.0,"phase":"CROSS","entry_lane":-1.6,"defender_entry_lane":1.6,"goal":2.95,"last_delta":0.01,"tail_s":0.0}
	var held: Dictionary=S.decide(c,d,intent,metric(c.progress),[c,d],2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(held.get("phase",""))=="EXIT_HOLD" and is_equal_approx(float(held.get("goal",0.0)),1.7),"observed separate exit survives short rear gap")
	c.race_lane=0.6
	intent.lane=0.6
	intent.goal=0.6
	intent.independent_memory={"wanted":0.6,"aim":0.6,"velocity":0.0}
	var blocked: Dictionary=S.decide(c,d,intent,metric(c.progress),[c,d],2.95,false,false,1000.0,5000.0,dry,0.2)
	check(str(blocked.get("phase",""))=="WAIT_EXIT" and str(blocked.get("reason",""))=="rear_reserve_wait","short rear gap cannot authorize fresh sweep")
	var frozen: PackedByteArray=var_to_bytes(intent)
	S.apply({1:blocked},{1:intent},0.2,dry)
	check(var_to_bytes(intent)==frozen,"rear reserve wait never commands motion")
	var stale: Dictionary=c[S.KEY].duplicate()
	stale.exit_age_s=3.1
	c[S.KEY]=stale
	check(S.decide(c,d,intent,metric(c.progress),[c,d],2.95,false,false,1000.0,5000.0,dry,0.2).is_empty(),"expired exit memory cannot reopen")
	c[S.KEY].exit_age_s=0.2
	var wrong: Dictionary=d.duplicate()
	wrong.id=3
	intent.target=3
	check(S.decide(c,wrong,intent,metric(c.progress),[c,wrong],2.95,false,false,1000.0,5000.0,dry,0.2).is_empty(),"short gap memory never transfers to another rival")

# The independent baseline may brake/reset its steering proposal. The
# switchback forecast and requested crossing share the actual prior speed.
func steering_consistency_fixture() -> void:
	var dry: Dictionary={"wetness_factor":0.0}
	var lane: float=0.5
	var goal: float=2.95
	var plan: Dictionary={"phase":"CROSS","goal":goal,"direction":1.0,"sweep_start_velocity":0.48}
	var intent: Dictionary={"lane":lane,"goal":lane,"pace":90.0,"independent_memory":{"wanted":lane,"aim":lane,"velocity":0.0}}
	S.apply({1:plan},{1:intent},0.2,dry)
	check(is_equal_approx(float(intent.independent_memory.velocity),0.96),"crossing starts from settled velocity despite baseline reset")
	check(is_equal_approx(float(intent.independent_memory.wanted),lane+0.192),"crossing advances once under existing acceleration")
	var other: Dictionary={"lane":lane,"goal":goal,"pace":90.0,"independent_memory":{"wanted":lane+0.36,"aim":goal,"velocity":1.8}}
	S.apply({1:plan.duplicate(true)},{1:other},0.2,dry)
	check(is_equal_approx(float(other.independent_memory.wanted),float(intent.independent_memory.wanted)),"forecast and command independent of baseline proposal")
	check(is_equal_approx(float(other.pace),90.0),"steering correction does not change pace")
	check(is_equal_approx(S.crossing_velocity(1.8,2.0,0.2,0.0),1.8),"existing dry steering speed cap")
	check(is_equal_approx(S.crossing_velocity(-0.48,2.0,0.2,0.0),0.0),"opposite settled velocity must brake before reversal")
	var car_before: Dictionary=car(1,0.41,lane)
	var settled: Dictionary=S.settle(car_before,{1:plan},{1:{"states":{"race_lane":lane}}})
	check(not settled.has("sweep_start_velocity"),"transient controller input excluded from persisted memory")
	check(not bool(settled.effective_cross),"solver blocked movement cannot count as crossing")

# Preserve the existing global observation limit even if an ordinary
# attack is accepted late. Never clamp/freeze time or cancel that attack.
func handoff_age_fixture() -> void:
	var c: Dictionary=car(1,0.410,1.7)
	var d: Dictionary=car(2,0.426,-1.6)
	c[L.KEY]=62.0
	c.combat_state="duel"
	c.combat_target_id=2
	c[S.KEY]={"rival":2,"apex":0.4,"direction":1.0,"center_crossed":true,"exit_age_s":0.2,"age_s":7.8,"phase":"CROSS","entry_lane":-1.6,"defender_entry_lane":1.6,"goal":2.95,"last_delta":0.01,"tail_s":0.0}
	var intent: Dictionary={"state":"duel","target":2,"goal":2.95,"pace":83.333333}
	var frozen: PackedByteArray=var_to_bytes([c,intent])
	var accepted: Dictionary=S.handoff(c,intent,0.2)
	check(not accepted.is_empty() and is_equal_approx(float(accepted.get("age_s",0.0)),S.MAX_AGE),"late handoff allowed only through original wall-clock boundary")
	check(var_to_bytes([c,intent])==frozen,"handoff does not mutate source or ordinary attack")
	if accepted.is_empty(): return
	c[S.KEY]=accepted
	check(S.handoff(c,intent,0.2).is_empty(),"late established handoff cannot exceed total memory budget")
	var diagnostic: Dictionary={"target_id":1}
	check(S.exit_advantage(c,d,metric(c.progress),16.0,2.95,false,[c,d],1000.0,5000.0,{"wetness_factor":0.0},0.1,diagnostic)==0.1 and str(diagnostic.get("exit_evidence_reason",""))=="handoff_expired","expired handoff supplies no extra decision evidence")
	check(str(intent.state)=="duel" and float(intent.pace)==83.333333,"ordinary accepted attack remains untouched")
	c[S.KEY].phase="CROSS"
	c[S.KEY].age_s=7.9
	check(S.handoff(c,intent,0.2).is_empty(),"fresh acceptance cannot overflow original memory budget")
	c[S.KEY].phase="HANDOFF"
	c[S.KEY].age_s=3.0
	c[S.KEY].handoff_age_s=8.0
	check(S.handoff(c,intent,0.2).is_empty(),"independent handoff bound still enforced")

func run() -> void:
	fixture()
	handoff_age_fixture()
	steering_consistency_fixture()
	sweep_fixture()
	exit_memory_fixture()
	audit_fixture()
	handoff_fixture()
	var positive: Dictionary=handoff_endurance(true,true)
	var disabled: Dictionary=handoff_endurance(true,false)
	var negative: Dictionary=handoff_endurance(false,true)
	check(bool(positive.safe) and bool(disabled.safe) and bool(negative.safe),"handoff counterfactuals maintain physical safety")
	check(bool(positive.attacked) and bool(positive.completed) and int(positive.handoff_ticks)>0,"observed-speed handoff reaches actual body clearance via real solver")
	check(not bool(negative.completed),"slower control cannot complete cutback")
	check(not bool(disabled.attacked),"ordinary equal nominal pace does not authorize an attack")
	check(not bool(disabled.completed),"disabled matched-state control does not achieve full clearance")
	print("SWITCHBACK_074_ENDURANCE_FIXTURE ",JSON.stringify({"enabled":positive,"disabled":disabled,"slower":negative}))
	var data: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_2012.json"))
	var track: Dictionary={}
	for t in data.tracks:
		if str(t.code)=="JPN": track=t;break
	check(not track.is_empty(),"Suzuka available")
	if track.is_empty(): quit(1);return
	var sessions: Array=[]
	for i in range(3):
		var session=Replay.new()
		session.attach(Race.new(data.teams,"Ferrari",74,{},track,{}),{}, {},i==0)
		session.recorded_simulation_revision=Replay.SWITCHBACK_EXPERIMENTAL_SIMULATION_REVISION if i<2 else Replay.SIDE_BY_SIDE_EXPERIMENTAL_SIMULATION_REVISION
		sessions.append(session)
	var observed: int=0
	var moved: int=0
	var shadow_samples: int=0
	for tick in range(650):
		if tick>=150 and tick%10==0:
			sessions[0].race.set_meta(&"switchback_diagnostics",{"target_id":1,"rival_id_expected":2,"counterfactual":true})
		else:
			sessions[0].race.remove_meta(&"switchback_diagnostics")
		for session in sessions:
			if not session.step_tick(): check(false,"tick rejected")
		if sessions[0].race.has_meta(&"switchback_diagnostics"):
			var observer: Dictionary=sessions[0].race.get_meta(&"switchback_diagnostics")
			if observer.has("matched_tick") and not observer.matched_tick.is_empty(): shadow_samples+=1
		for c in sessions[0].race.cars:
			var p: Dictionary=c.get(S.KEY,{})
			if not p.is_empty():
				observed+=1
				if bool(p.get("effective_cross",false)): moved+=1
		for c in sessions[2].race.cars: check(not c.has(S.KEY),"048 state unchanged")
	sessions[0].race.remove_meta(&"switchback_diagnostics")
	check(shadow_samples>0,"matched-state observer executed on live race")
	var expected: String=Codec.sporting_hash(sessions[0].race,sessions[0].policy)
	check(expected==Codec.sporting_hash(sessions[1].race,sessions[1].policy),"049 record/live")
	var archive=Replay.new()
	var loaded: bool=archive.load_data(sessions[0].export_data())
	check(loaded,"049 archive import")
	if loaded:
		check(archive.seek(650) and archive.seek(150) and archive.seek(650) and archive.first_divergence<0,"049 seek")
		check(Codec.sporting_hash(archive.race,archive.policy)==expected,"049 archive hash")
	print("SWITCHBACK_074_SMOKE ",JSON.stringify({"observed":observed,"moved":moved,"hash":expected}))
	if failures.is_empty(): print("SWITCHBACK_074_PASS")
	quit(0 if failures.is_empty() else 1)
