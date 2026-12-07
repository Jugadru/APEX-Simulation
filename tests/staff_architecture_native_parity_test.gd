extends SceneTree
## Differential test against the verified original staff modules.
## The control never calls the bridge; the treatment calls it at every checkpoint.
const Bridge = preload("res://scripts/core/staff_architecture_bridge.gd")
const Market = preload("res://scripts/core/staff_market_0648.gd")
const Contracts = preload("res://scripts/core/staff_contracts.gd")
const Soul = preload("res://scripts/core/staff_soul_0650.gd")
var passed := 0
var failed := 0
var cases := 0
var counts := {}
var failures: Array[String] = []
func check(ok: bool, group: String, detail: String) -> void:
    if not counts.has(group): counts[group] = {"passed":0,"failed":0}
    if ok:
        passed += 1
        counts[group]["passed"] += 1
    else:
        failed += 1
        counts[group]["failed"] += 1
        if failures.size() < 100: failures.append(group + ": " + detail)
func state() -> Dictionary:
    var s := {"budget":12000000,"staff_roster":{},"staff_payroll_keys":{},"staff_log":[],"staff_soul":{},
        "staff_levels":{"Estrategista":1,"Engenheiro":0},"crew_levels":{"Agilidade":1,"Precisão":2,"Coordenação":0}}
    Soul.ensure(s)
    return s
func effects(s: Dictionary) -> Array:
    return [Market.effective_levels(s),Market.effective_crew(s),Market.aero_research_factor(s,"Asa"),Market.aero_research_factor(s,"Motor")]
func inspect_pair(a: Dictionary,b: Dictionary, label: String) -> void:
    var before := JSON.stringify(b)
    var view := Bridge.project("atlantic_test",b)
    var slots: Array = view["slots"]
    check(a == b and before == JSON.stringify(b),"state_parity",label)
    check(view == Bridge.project("atlantic_test",b),"projection_determinism",label)
    check(effects(a) == effects(b),"legacy_effects",label)
    check(view["diagnostics"].is_empty() and slots.size() == 7,"projection_shape",label)
    var occupied := 0
    var wages := 0
    var expected_wages := 0
    for i in range(Market.ROLES.size()):
        var role: String = Market.ROLES[i]
        var slot: Dictionary = slots[i]
        if a["staff_roster"].has(role):
            var p: Dictionary = a["staff_roster"][role]
            var actual: Dictionary = slot.get("person",{}) if slot.get("person") is Dictionary else {}
            var terms: Dictionary = slot.get("contract",{}) if slot.get("contract") is Dictionary else {}
            check(slot["status"] == "occupied" and actual.get("id") == p["id"] and slot["legacy_role"] == role,"identity",label+role)
            var same := true
            for field in Bridge.PUBLIC_TEXT:
                same = same and actual.get(field) == p.get(field)
            check(same,"profile",label+role)
            same = true
            for field in Bridge.CONTRACT_FIELDS:
                same = same and terms.get(field) == p.get(field)
            check(same,"contract_terms",label+role)
            check(not actual.has("skill") and not actual.has("energy") and not actual.has("morale") and not actual.has("trust"),"ratings_hidden",label+role)
            occupied += 1
            wages += int(terms.get("salary",0))
            expected_wages += int(p["salary"])
            actual["name"] = "mutated output"
            terms["salary"] = -1
        else:
            check(slot["status"] == "vacant" and slot["person"] == null and slot["contract"] == null,"vacancy",label+role)
    check(occupied == a["staff_roster"].size() and wages == expected_wages,"payroll_projection",label)
    check(slots[1]["assignment"] == "team","legacy_engineer_scope",label)
    check(slots[4]["status"] == "not_supported" and slots[5]["status"] == "not_supported" and slots[6]["status"] == "not_supported" and slots[4]["person"] == null and slots[5]["person"] == null and slots[6]["person"] == null,"planned_authority",label)
    check(before == JSON.stringify(b) and a == b,"alias_isolation",label)
func hire_pair(a: Dictionary,b: Dictionary,role: String,id: String,serial: int,round_index: int) -> void:
    var c := Market.candidate(role,id)
    var r1 := Contracts.hire(a,role,c,serial,round_index)
    var r2 := Contracts.hire(b,role,c,serial,round_index)
    check(r1 == r2 and r1["changed"],"hire",role+id)
    inspect_pair(a,b,"hire:"+role+id)
func round_pair(a: Dictionary,b: Dictionary,r: int,position: int) -> void:
    var s1 := Soul.settle_round(a,1,r,position)
    var s2 := Soul.settle_round(b,1,r,position)
    check(s1 == s2,"soul_round",str(r))
    inspect_pair(a,b,"soul:"+str(r))
    var p1 := Contracts.settle_round(a,1,r)
    var p2 := Contracts.settle_round(b,1,r)
    check(p1 == p2,"payroll_round",str(r))
    inspect_pair(a,b,"payroll:"+str(r))
    var before := a.duplicate(true)
    var again1 := Contracts.settle_round(a,1,r)
    var again2 := Contracts.settle_round(b,1,r)
    check(again1 == again2 and again1["paid"] == 0 and a == before and b == before,"payroll_idempotence",str(r))
    var s3 := Soul.settle_round(a,1,r,position)
    var s4 := Soul.settle_round(b,1,r,position)
    check(s3 == s4 and not s3["updated"] and a == before and b == before,"soul_idempotence",str(r))
func _initialize() -> void:
    # 4 choices (vacant or each of 3 real candidates) for each of 4 roles.
    for combo in range(256):
        var a := state()
        var b := state()
        cases += 1
        inspect_pair(a,b,"empty")
        var code := combo
        for role in Market.ROLES:
            var choice := code % 4
            code = code >> 2
            if choice > 0:
                var candidate: Dictionary = Market.MARKET[role][choice-1]
                hire_pair(a,b,role,candidate["id"],1,0)
        for r in range(1,9):
            if not a["staff_roster"].is_empty():
                var action: String = ["briefing","recovery","integration"][r%3]
                var result_a := Soul.apply_action(a,action,1,r,20)
                var result_b := Soul.apply_action(b,action,1,r,20)
                check(result_a == result_b,"team_actions",str(combo)+":"+str(r))
                inspect_pair(a,b,"action:"+str(r))
            round_pair(a,b,r,[1,8,18][r%3])
        check(a["staff_roster"].is_empty() and b["staff_roster"].is_empty(),"expiry",str(combo))
    # Explicit release, replacement, late hire and JSON serialization of a snapshot.
    for role in Market.ROLES:
        for c in Market.MARKET[role]:
            var a := state()
            var b := state()
            hire_pair(a,b,role,c["id"],1,3)
            var before := a.duplicate(true)
            var p1 := Contracts.settle_round(a,1,3)
            var p2 := Contracts.settle_round(b,1,3)
            check(p1 == p2 and p1["paid"] == 0 and a == before and b == before,"late_hire",c["id"])
            var reject_a := Contracts.hire(a,role,c,1,3)
            var reject_b := Contracts.hire(b,role,c,1,3)
            check(reject_a == reject_b and not reject_a["changed"] and a == before and b == before,"occupied_reject",c["id"])
            var bytes := JSON.stringify(b)
            var decoded: Dictionary = JSON.parse_string(bytes)
            var roundtrip := Bridge.project("atlantic_test",decoded)
            check(roundtrip == Bridge.project("atlantic_test",b),"json_roundtrip",c["id"])
            check(JSON.stringify(b) == bytes,"serialization_immutable",c["id"])
            round_pair(a,b,4,2)
            var rel_a := Contracts.release(a,role)
            var rel_b := Contracts.release(b,role)
            check(rel_a == rel_b and rel_a["changed"],"release",c["id"])
            inspect_pair(a,b,"release:"+c["id"])
            var other: Dictionary = Market.MARKET[role][(Market.MARKET[role].find(c)+1)%3]
            hire_pair(a,b,role,other["id"],1,4)
            var budget_before: int = a["budget"]
            var duplicate_a := Contracts.settle_round(a,1,4)
            var duplicate_b := Contracts.settle_round(b,1,4)
            check(duplicate_a == duplicate_b and duplicate_a["paid"] == 0 and a["budget"] == budget_before,"replacement_no_recharge",role)
            inspect_pair(a,b,"replacement:"+role)
    var poor_a := state()
    poor_a["budget"] = 0
    var poor_b := poor_a.duplicate(true)
    var c := Market.candidate("Engenheiro","eng_b")
    var poor_before := poor_a.duplicate(true)
    var x := Contracts.hire(poor_a,"Engenheiro",c,1,0)
    var y := Contracts.hire(poor_b,"Engenheiro",c,1,0)
    check(x == y and not x["changed"] and poor_a == poor_before and poor_b == poor_before,"budget_reject","no money")
    inspect_pair(poor_a,poor_b,"rejected hire")
    for role in Market.ROLES:
        check(Market.candidate(role,"missing_id").is_empty(),"unknown_candidate",role)
    var numeric := {"staff_roster":{"Engenheiro":{"id":"eng_b","salary":105000.0,"remaining_gps":8.0,"hired_serial":1.0,"hired_round":-1.0}}}
    var numeric_before := numeric.duplicate(true)
    var terms: Dictionary = Bridge.project("test",numeric).slots[1].contract
    for field in Bridge.CONTRACT_FIELDS:
        check(typeof(terms[field]) == TYPE_INT,"numeric_canonicalization",field)
    check(terms["hired_round"] == -1 and terms["salary"] == 105000 and numeric == numeric_before,"numeric_canonicalization","exact values and source preserved")
    for bad in [NAN,INF,-INF,1.5,1.0e30,9007199254740992.0,"1000",true,null]:
        numeric.staff_roster.Engenheiro.salary = bad
        var output: Dictionary = Bridge.project("test",numeric).slots[1].contract
        check(not output.has("salary"),"numeric_invalid_omitted",str(bad))
    var max_safe: int = 9007199254740991
    numeric.staff_roster.Engenheiro.salary = float(max_safe)
    check(int(numeric.staff_roster.Engenheiro.salary) == max_safe and Bridge.project("test",numeric).slots[1].contract.get("salary") == max_safe,"numeric_canonicalization","safe boundary")
    print("NATIVE_PARITY_RESULT ",JSON.stringify({"passed":passed,"failed":failed,"roster_combinations":cases,"groups":counts,"failure_examples":failures}))
    if failed == 0 and cases == 256 and passed == 156284:
        print("STAFF_ARCHITECTURE_NATIVE_PARITY_PASS")
    else:
        quit(1)
        return
    quit(0)
