extends VBoxContainer
## Native Atlantic Midnight workspace. Detached views; explicit watchlist intent only.
signal watch_requested(target: String, follow: bool)
const BG := Color("#151D28")
const PANEL := Color("#253447")
const BLUE := Color("#477DAD")
const TEXT := Color("#E5EDF5")
const ACCENT := Color("#FF8547")
const MUTED := Color("#B4C8DB")
const DEPARTMENTS := {"direction":"Direção","technical":"Técnica","competition":"Competição","operations":"Operações","management":"Gestão"}
const Scouting = preload("res://scripts/core/staff_scouting_052.gd")
const FILTERS := ["all","direction","technical","competition","operations","management","people","scouting","watchlist"]
const STATES := {"occupied":"Com titular","vacant":"Vaga disponível","not_supported":"Planejado · indisponível","unknown":"Dados indisponíveis"}
var view: Dictionary = {}
var identities: Dictionary = {}
var market: Dictionary = {}
var watchlist: Dictionary = {}
var scouting_history: Dictionary = {}
var watch_button: Button
var watch_message: Label
var watch_target := ""
var current_team := ""
var selected_key := ""
var filter: OptionButton
var listing: ItemList
var summary: Label
var heading: Label
var details: Label
var context: Label

static func box(color: Color, padding: int = 8) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.border_color = BLUE
    style.set_border_width_all(1)
    style.set_corner_radius_all(4)
    style.set_content_margin_all(padding)
    return style

static func midnight() -> Theme:
    var t := Theme.new()
    t.default_font_size = 18
    t.set_color("font_color","Label",TEXT)
    t.set_color("font_color","ItemList",TEXT)
    t.set_color("font_selected_color","ItemList",TEXT)
    t.set_stylebox("panel","ItemList",box(BG))
    t.set_stylebox("selected","ItemList",box(PANEL,3))
    t.set_stylebox("selected_focus","ItemList",box(PANEL,3))
    t.set_constant("v_separation","ItemList",12)
    t.set_stylebox("panel","PanelContainer",box(PANEL))
    t.set_stylebox("panel","TabContainer",box(BG))
    t.set_stylebox("tab_selected","TabContainer",box(PANEL,10))
    t.set_stylebox("tab_unselected","TabContainer",box(BG,10))
    t.set_stylebox("tab_hovered","TabContainer",box(PANEL,10))
    t.set_color("font_selected_color","TabContainer",TEXT)
    t.set_color("font_unselected_color","TabContainer",MUTED)
    for kind in ["Button","OptionButton"]:
        for state in ["normal","hover","pressed","disabled"]:
            var style := box(PANEL if state != "disabled" else BG)
            if state == "pressed" or state == "hover":
                style.border_color = ACCENT
            t.set_stylebox(state,kind,style)
        var focus := box(Color.TRANSPARENT,0)
        focus.border_color = ACCENT
        focus.set_border_width_all(2)
        t.set_stylebox("focus",kind,focus)
        t.set_color("font_color",kind,TEXT)
        t.set_color("font_pressed_color",kind,TEXT)
        t.set_color("font_disabled_color",kind,MUTED)
    return t

func label(parent: Node, value: String, size_px: int, color: Color = TEXT) -> Label:
    var l := Label.new()
    l.text = value
    l.add_theme_color_override("font_color",color)
    l.add_theme_font_size_override("font_size",size_px)
    l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    parent.add_child(l)
    return l

func build() -> void:
    name = "Organization"
    add_theme_constant_override("separation",10)
    size_flags_vertical = Control.SIZE_EXPAND_FILL
    summary = label(self,"",18,ACCENT)
    filter = OptionButton.new()
    filter.name = "DepartmentFilter"
    filter.custom_minimum_size.y = 42
    for f in FILTERS:
        if f == "scouting":
            filter.add_item("Scouting — relatórios")
        elif f == "watchlist":
            filter.add_item("Scouting — acompanhados")
        else:
            filter.add_item("Todas as posições" if f == "all" else ("Pessoas registradas" if f == "people" else DEPARTMENTS[f]))
    add_child(filter)
    filter.item_selected.connect(_filter_changed)
    var body := HSplitContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    add_child(body)
    listing = ItemList.new()
    listing.name = "OrganizationList"
    listing.custom_minimum_size.x = 320
    listing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    listing.item_selected.connect(_select)
    body.add_child(listing)
    var panel := PanelContainer.new()
    panel.custom_minimum_size.x = 300
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    body.add_child(panel)
    var scroller := ScrollContainer.new()
    scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    panel.add_child(scroller)
    var column := VBoxContainer.new()
    column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    column.add_theme_constant_override("separation",12)
    scroller.add_child(column)
    context = label(column,"ORGANIZAÇÃO / PERFIL",13,ACCENT)
    heading = label(column,"",30)
    details = label(column,"",19)
    details.name = "OrganizationDetails"
    watch_button = Button.new()
    watch_button.name = "WatchlistAction"
    watch_button.hide()
    watch_button.pressed.connect(_watch_pressed)
    column.add_child(watch_button)
    watch_message = label(column,"",15,MUTED)
    watch_message.hide()
    label(self,"Planejado não significa vaga aberta. Contratos e decisões existentes continuam na aba Gestão.",15,MUTED)

func refresh(team: String, positions: Dictionary, people: Dictionary, observed_market: Dictionary, watched: Dictionary, history: Dictionary) -> void:
    if current_team != team:
        selected_key = ""
        filter.select(0)
    current_team = team
    view = positions.duplicate(true)
    identities = people.duplicate(true)
    market = observed_market.duplicate(true)
    watchlist = watched.duplicate(true)
    scouting_history = history.duplicate(true)
    var occupied := 0
    var vacant := 0
    var planned := 0
    for p in view.get("positions",[]):
        match p["status"]:
            "occupied": occupied += 1
            "vacant": vacant += 1
            "not_supported": planned += 1
    if view.get("status") != "ok":
        summary.text = team + "  /  Registro indisponível — ocupação não confirmada"
    else:
        summary.text = "%s  /  %d titulares  ·  %d vagas  ·  %d posições planejadas" % [team,occupied,vacant,planned]
    _populate()

func _filter_changed(_index: int) -> void:
    selected_key = ""
    _populate()

func _append(key: String, title: String, data: Dictionary) -> void:
    var i := listing.add_item(title)
    listing.set_item_metadata(i,{"key":key,"data":data})

func _observed_employment(id: String, local_role: String) -> String:
    if not local_role.is_empty():
        return local_role + " · " + current_team
    if market.get("status") != "ok":
        return "Situação de mercado desconhecida"
    for person in market.get("people", []):
        if person["person_id"] == id:
            if person["employment"] == "observed_active":
                return str(person["legacy_role"]) + " · " + str(person["employer_team_key"])
            return "Sem contrato ativo observado"
    return "Situação de mercado desconhecida"

func _populate() -> void:
    listing.clear()
    var f: String = FILTERS[filter.selected]
    if f == "watchlist":
        for entry in watchlist.get("entries", []):
            var name_text: String = str(entry["name"]) if entry["name"] != null else "Alvo indisponível"
            var kind: String = "Pessoa" if entry["target_kind"] == "person" else "Catálogo"
            _append(entry["report_id"], "%s — %s" % [name_text,kind], entry)
    elif f == "scouting":
        for report in Scouting.from_market(market)["reports"]:
            _append(report["report_id"], "%s — %s" % [report["name"] if report["name"] != null else "Nome não registrado", _scouting_status(report["status"])], report)
    elif f == "people":
        if identities.get("status") == "ok":
            var people: Dictionary = identities["registry"]["persons"]
            var active: Dictionary = identities["active_by_role"]
            var ids := people.keys()
            ids.sort()
            for id in ids:
                var person: Dictionary = people[id]
                var role := str(active.find_key(id)) if active.values().has(id) else ""
                var employment := _observed_employment(id, role)
                _append(id,"%s — %s" % [person.get("name","Nome indisponível"),employment],{"person":person,"role":role,"employment":employment})
    else:
        for p in view.get("positions",[]):
            if f != "all" and p["department"] != f:
                continue
            var state: String = STATES.get(p["status"],"Indisponível")
            if p["status"] == "occupied":
                state = str(p["person"].get("name","Com titular"))
            _append(p["position_id"],"%s  |  %s" % [p["label"],state],p)
            if p["status"] == "not_supported":
                listing.set_item_custom_fg_color(listing.item_count-1,MUTED)
    var selected := -1
    for i in range(listing.item_count):
        if listing.get_item_metadata(i)["key"] == selected_key:
            selected = i
            break
    if selected < 0 and not f in ["people","scouting","watchlist"]:
        for preferred in ["occupied","vacant"]:
            for i in range(listing.item_count):
                if listing.get_item_metadata(i)["data"]["status"] == preferred:
                    selected = i
                    break
            if selected >= 0:
                break
    if selected < 0 and listing.item_count > 0:
        selected = 0
    if selected >= 0:
        listing.select(selected)
        _select(selected)
        listing.ensure_current_is_visible()
    else:
        selected_key = ""
        context.text = "ORGANIZAÇÃO / PERFIL"
        heading.text = "Nenhum registro disponível"
        details.text = "Não há informações confirmadas para esta seleção."
        if f == "watchlist":
            details.text = "Nenhum alvo acompanhado." if watchlist.get("status") == "ok" else "Lista indisponível: registro não reconhecido."
        _set_watch_action("")

func _select(index: int) -> void:
    if index < 0 or index >= listing.item_count:
        return
    var item: Dictionary = listing.get_item_metadata(index)
    selected_key = item["key"]
    var data: Dictionary = item["data"]
    _set_watch_action("")
    if FILTERS[filter.selected] == "watchlist":
        _show_scouting(data)
        context.text = "SCOUTING NETWORK / ACOMPANHAMENTO"
        details.text += "\n\nAlvo: " + ("Pessoa identificada" if data["target_kind"] == "person" else "Entrada de catálogo (não uma identidade individual)")
        details.text += _history_text(data["report_id"])
        _set_watch_action(data["report_id"])
        return
    if FILTERS[filter.selected] == "scouting":
        _show_scouting(data)
        var target: String = data["report_id"]
        if data["observations"].size() == 1:
            target = "person:" + str(data["observations"][0]["person_id"])
        _set_watch_action(target)
        return
    if FILTERS[filter.selected] == "people":
        var person: Dictionary = data["person"]
        context.text = "PERSONNEL DIRECTORY"
        heading.text = str(person.get("name","Nome indisponível"))
        details.text = "Especialidade: %s\n\nVínculo observado: %s\n\nOrigem do registro: %s\n\nTrajetória anterior, ambições e perfil ampliado: ainda não disponíveis." % [person.get("specialty","Não registrada"),data["employment"],person["origin_team_key"]]
        _set_watch_action("person:" + selected_key)
        return
    context.text = str(DEPARTMENTS.get(data["department"],data["department"])).to_upper() + " / POSIÇÃO"
    heading.text = data["label"]
    var supervisor := "Não definido nesta revisão"
    for p in view.get("positions",[]):
        if not str(data["proposed_reports_to"]).is_empty() and p["position_id"] == data["proposed_reports_to"]:
            supervisor = p["label"]
    var scopes := {"team":"Escuderia","car_1":"Carro 1","car_2":"Carro 2","both_cars":"Dois carros"}
    var lines := PackedStringArray([
        STATES.get(data["status"],"Indisponível"),
        "Responsabilidade: " + str(data["responsibility"]),
        "Escopo: " + str(scopes.get(data["scope"],data["scope"])),
        "Reporta-se a (proposta): " + supervisor
    ])
    if data["status"] == "occupied":
        var p: Dictionary = data["person"]
        var c: Dictionary = data["contract"]
        lines.append("Titular: " + str(p.get("name","Nome indisponível")))
        lines.append("Especialidade: " + str(p.get("specialty","Não registrada")))
        if c.has("salary"):
            lines.append("Salário por GP: R$ " + str(c["salary"]))
        if c.has("remaining_gps"):
            lines.append("GPs restantes: " + str(c["remaining_gps"]))
    elif data["status"] == "not_supported":
        lines.append("Contratação e atribuição ainda indisponíveis.")
    lines.append("Nenhuma nova autoridade operacional concedida.")
    details.text = "\n\n".join(lines)

func _scouting_status(status: String) -> String:
    return str({"unobserved":"Sem observação", "employed":"Contrato ativo observado",
        "unassigned":"Sem vínculo observado", "ambiguous_legacy":"Identidades distintas",
        "observed_only":"Fora do catálogo", "unknown":"Situação desconhecida"}.get(status,"Situação desconhecida"))

func _show_scouting(report: Dictionary) -> void:
    context.text = "SCOUTING NETWORK / DOSSIÊ"
    heading.text = str(report["name"]) if report["name"] != null else "Nome não registrado"
    var lines := PackedStringArray([
        "Fonte do perfil: " + str({"catalog_declaration":"Declaração do catálogo","observed_identity":"Registro profissional observado"}.get(report["profile_source"],"Não disponível")),
        "Especialidade: " + (str(report["specialty"]) if report["specialty"] != null else "Não registrada"),
        "Situação: " + _scouting_status(report["status"]),
        "Escopo: equipes registradas neste save, não toda a liga."
    ])
    if report["observations"].is_empty():
        lines.append("Nenhum registro profissional observado.")
    for record in report["observations"]:
        var employment := "Vínculo não confirmado"
        if record["employment"] == "observed_active":
            employment = "Contrato ativo em " + str(record["employer_team_key"])
        elif record["employment"] == "observed_unassigned":
            employment = "Sem contrato ativo observado"
        lines.append("Origem: " + str(record["origin_team_key"]) + " · " + employment)
    lines.append("Não avaliados: desempenho, potencial, personalidade, ambições, interesse em propostas e trajetória cronológica.")
    lines.append("Especialidade declarada não é comprovação de competência. Sem promessa de contratação.")
    details.text = "\n\n".join(lines)

func _set_watch_action(target: String) -> void:
    watch_target = target
    watch_button.visible = not target.is_empty()
    watch_message.hide()
    if target.is_empty():
        return
    var following: bool = watchlist.get("targets", []).has(target)
    watch_button.disabled = watchlist.get("status") != "ok" or (not following and market.get("status") != "ok")
    var kind := "pessoa" if target.begins_with("person:") else "catálogo"
    watch_button.text = ("Deixar de acompanhar " if following else "Acompanhar ") + kind

func _watch_pressed() -> void:
    if not watch_target.is_empty() and not watch_button.disabled:
        watch_requested.emit(watch_target, not watchlist.get("targets", []).has(watch_target))

func show_watch_result(message: String) -> void:
    watch_message.text = message
    watch_message.show()

func _history_text(target: String) -> String:
    if scouting_history.get("status") != "ok":
        return "\n\nObservações de GP: registro indisponível."
    var history: Array = scouting_history.get("by_target", {}).get(target, [])
    if history.is_empty():
        return "\n\nObservações de GP: nenhuma registrada. Não reconstruímos GPs antigos."
    var lines := PackedStringArray(["Observações de GP: %d (histórico, não situação atual)." % history.size()])
    for i in range(history.size() - 1, maxi(-1, history.size() - 4), -1):
        var frame: Dictionary = history[i]
        var line := "Temporada %d · GP %d: %s" % [frame["season_serial"], frame["round"], _scouting_status(frame["status"])]
        for obs in frame["observations"]:
            if obs["employment"] == "observed_active":
                line += " · " + str(obs["employer_team_key"])
        lines.append(line)
    return "\n\n" + "\n".join(lines)
