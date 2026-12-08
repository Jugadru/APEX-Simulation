extends SceneTree
## Actual main scene and real Garage. Optional native viewport captures.
var passed := 0
var failed := 0
func check(ok: bool, label: String) -> void:
    if ok:
        passed += 1
    else:
        failed += 1
        printerr("ATLANTIC_041_FAIL " + label)
func _initialize() -> void:
    call_deferred("_run")
func files(path: String) -> Array:
    var result := []
    for suffix in ["",".bak",".tmp",".pre0651"]:
        result.append(FileAccess.get_file_as_bytes(path+suffix) if FileAccess.file_exists(path+suffix) else null)
    return result
func select_filter(org, index: int) -> void:
    org.filter.select(index)
    org.filter.item_selected.emit(index)
func select_position(org, key: String) -> bool:
    for i in range(org.listing.item_count):
        if org.listing.get_item_metadata(i)["data"].get("position_key") == key:
            org.listing.select(i)
            org.listing.item_selected.emit(i)
            return true
    return false
func _run() -> void:
    var capture_dir := ""
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--capture-dir="):
            capture_dir = arg.trim_prefix("--capture-dir=")
    root.size = Vector2i(1366,768)
    var game = (load("res://scenes/main.tscn") as PackedScene).instantiate()
    root.add_child(game)
    await process_frame
    game._open_staff()
    await process_frame
    var tabs: TabContainer = game.staff_card.find_child("StaffWorkspace",true,false)
    var org = tabs.get_child(0)
    check(game.staff_root.visible and not game.menu_root.visible,"real menu route")
    check(tabs.current_tab==0 and org.is_visible_in_tree(),"organization default")
    check(org.listing.item_count==20 and org.summary.text.contains("16 posições planejadas"),"actual catalogue")
    var state: Dictionary = game.garage.team_data.duplicate(true)
    var before := files(game.garage.save_path)
    check(select_position(org,"race_engineer_car_1"),"select planned car position")
    check(org.details.text.contains("Carro 1") and org.details.text.contains("indisponíveis"),"scope and unavailable state")
    check(select_position(org,"performance_engineer"),"select shared position")
    check(org.details.text.contains("Dois carros"),"shared scope")
    for pair in [[1,1],[2,4],[3,7],[4,4],[5,4],[6,0],[0,20]]:
        select_filter(org,pair[0])
        check(org.listing.item_count==pair[1],"department or directory count %d" % pair[0])
    check(game.garage.team_data==state and files(game.garage.save_path)==before,"selection and filtering read-only")
    tabs.current_tab=1
    await process_frame
    check(game.staff_market_buttons["eng_b"].is_visible_in_tree(),"legacy hire accessible")
    check(not game.staff_market_buttons["eng_b"].text.contains("Hab."),"no overall skill on market")
    var budget: int = game.garage.get_team(game.selected_team)["budget"]
    game.staff_market_buttons["eng_b"].pressed.emit()
    check(game.garage.get_team(game.selected_team)["budget"]==budget-440000,"actual hire economics")
    check(game.staff_roster_labels["Engenheiro"].text.contains("Clara") and not game.staff_roster_labels["Engenheiro"].text.contains("Habilidade"),"actual holder without rating")
    tabs.current_tab=0
    check(select_position(org,"legacy_team_engineer"),"legacy position selected")
    check(org.details.text.contains("Clara Ferreira") and org.details.text.contains("105000") and org.details.text.contains("8"),"actual holder and terms")
    var stable: String = org.selected_key
    game._refresh_staff()
    check(org.selected_key==stable,"selection stable on refresh")
    for size in [Vector2i(1366,768),Vector2i(1920,1080),Vector2i(2560,1440)]:
        root.size = size
        for _i in range(5):
            await process_frame
        game._layout_ui()
        for _i in range(5):
            await process_frame
        var card: Control = game.staff_card
        var bounds: Vector2 = game.get_viewport_rect().size
        check(card.position.x>=0 and card.position.y>=0 and card.position.x+card.size.x<=bounds.x+1 and card.position.y+card.size.y<=bounds.y+1,"card fits %s" % size)
        check(org.listing.size.x>=300 and org.listing.size.y>=100 and org.details.is_visible_in_tree(),"workspace useful %s" % size)
        if not capture_dir.is_empty():
            var img: Image = root.get_texture().get_image()
            var window_size := DisplayServer.window_get_size()
            var texture_size := root.get_texture().get_size()
            var scale_factor := minf(float(window_size.x)/float(root.content_scale_size.x),float(window_size.y)/float(root.content_scale_size.y))
            var expected := Vector2i(int(float(root.content_scale_size.x)*scale_factor),int(float(root.content_scale_size.y)*scale_factor))
            print("ATLANTIC_041_CAPTURE requested=",size," window=",window_size," canvas=",root.content_scale_size," texture=",texture_size," captured=",img.get_size()," expected=",expected)
            check(window_size==size and img != null and img.get_size()==expected,"native capture dimensions follow canvas scaling")
            if img != null:
                check(img.save_png(capture_dir+"/midnight_%d.png" % size.x)==OK,"native capture")
    tabs.current_tab=1
    game.staff_release_buttons["Engenheiro"].pressed.emit()
    tabs.current_tab=0
    check(org.details.text.contains("Vaga disponível") and org.selected_key==stable,"released position stays")
    select_filter(org,6)
    check(org.listing.item_count==1 and org.heading.text.contains("Clara") and org.details.text.contains("Sem contrato ativo"),"departed identity available")
    # 0.5.1: existing UI must not imply that a transferred employee is free.
    var person_id: String = org.selected_key
    var rival := "QA rival"
    check(game.garage.staff_hire_candidate(rival,"Engenheiro","eng_b",2,0).contains("Clara"),"rival hires same released professional")
    game._refresh_staff()
    check(org.details.text.contains(rival) and not org.details.text.contains("Sem contrato ativo"),"directory displays actual observed employer")
    # 0.5.2: scouting is an evidence view, not a command or a talent score.
    var scouting_state: Dictionary = game.garage.team_data.duplicate(true)
    var scouting_files := files(game.garage.save_path)
    select_filter(org,7)
    check(org.listing.item_count==12,"scouting catalogue accessible")
    var found := false
    for i in range(org.listing.item_count):
        if org.listing.get_item_metadata(i)["key"]=="catalog:eng_b":
            org.listing.select(i)
            org.listing.item_selected.emit(i)
            found=true
            break
    check(found and org.heading.text.contains("Clara"),"scouting dossier")
    check(org.details.text.contains(rival) and org.details.text.contains("Declaração do catálogo"),"observed employer and declared source")
    check(org.details.text.contains("Não avaliados: desempenho, potencial, personalidade"),"explicit unknown talent")
    game._refresh_staff()
    check(org.selected_key=="catalog:eng_b","scouting selection retained")
    check(game.garage.team_data==scouting_state and files(game.garage.save_path)==scouting_files,"scouting read-only")
    # 0.5.2.1: watch only by explicit user intent, preserve person across employers.
    check(org.watch_button.visible and not org.watch_button.disabled and org.watch_target=="person:"+person_id,"explicit stable watch target")
    var watch_budget: int = game.garage.get_team(game.selected_team).budget
    org.watch_button.pressed.emit()
    check(game.garage.staff_watchlist_snapshot(game.selected_team).targets==["person:"+person_id],"watch action persists")
    check(game.garage.get_team(game.selected_team).budget==watch_budget,"watch no charge")
    select_filter(org,8)
    check(org.listing.item_count==1 and org.details.text.contains(rival) and org.details.text.contains("Pessoa identificada"),"watchlist shows actual employer")
    check(org.watch_button.text.contains("Deixar"),"remove contextual action")
    check(org.details.text.contains("nenhuma registrada"),"no invented previous observations")
    check(game.garage.staff_observe_completed_gp(game.selected_team,2,1).changed,"capture a GP fixture")
    game._refresh_staff()
    check(org.details.text.contains("Temporada 2 · GP 1") and org.details.text.contains("histórico, não situação atual"),"history shown with provenance")
    var observation_state: Dictionary = game.garage.team_data.duplicate(true)
    var observation_files := files(game.garage.save_path)
    game._refresh_staff()
    check(game.garage.team_data==observation_state and files(game.garage.save_path)==observation_files,"history read-only")
    tabs.current_tab=1
    check(game.staff_market_buttons["eng_b"].disabled and game.staff_market_buttons["eng_b"].tooltip_text.contains("contrato ativo"),"market button blocks employed professional")
    var blocked_state: Dictionary = game.garage.team_data.duplicate(true)
    var blocked_files := files(game.garage.save_path)
    game.staff_market_buttons["eng_b"].pressed.emit()
    check(game.garage.team_data==blocked_state and files(game.garage.save_path)==blocked_files,"stale UI command rejected by Garage")
    game.garage.staff_release(rival,"Engenheiro")
    game._refresh_staff()
    check(not game.staff_market_buttons["eng_b"].disabled,"release re-enables candidate")
    game.staff_market_buttons["eng_b"].pressed.emit()
    check(game.garage.staff_identity_snapshot(game.selected_team).active_by_role.Engenheiro==person_id,"UI rehire retains ID")
    tabs.current_tab=0
    check(org.details.text.contains(game.selected_team) and org.watch_target=="person:"+person_id,"watch target follows rehire")
    check(org.details.text.contains("Temporada 2 · GP 1") and org.details.text.contains(rival),"past employer remains distinct from current employer")
    org.watch_button.pressed.emit()
    check(org.listing.item_count==0 and not org.watch_button.visible and game.garage.staff_watchlist_snapshot(game.selected_team).targets.is_empty(),"remove through UI")
    game._show_menu()
    check(not game.staff_root.visible and game.menu_root.visible,"return to menu")
    print("ATLANTIC_041_RESULT passed=",passed," failed=",failed)
    if failed==0:
        print("ATLANTIC_041_PASS")
    quit(0 if failed==0 else 1)
