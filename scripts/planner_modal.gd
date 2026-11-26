class_name PlannerModal
extends Control

signal schedule_confirmed
signal closed
signal state_changed

const SCHEDULE_CELL_SCENE = preload("res://scenes/components/schedule_cell.tscn")
const EVENT_PILL_SCENE = preload("res://scenes/components/event_pill.tscn")
const ACTION_ROW_SCENE = preload("res://scenes/components/planner_action_row.tscn")
const STUDY_ROW_SCENE = preload("res://scenes/components/planner_study_row.tscn")
const TASK_CARD_SCENE = preload("res://scenes/components/planner_task_card.tscn")
const SKILL_CARD_SCENE = preload("res://scenes/components/planner_skill_card.tscn")

const SLOT_STYLES := {
	GameData.SlotType.EMPTY: preload("res://resources/styles/slot_empty.tres"),
	GameData.SlotType.CLASS: preload("res://resources/styles/slot_class.tres"),
	GameData.SlotType.COMMUTE: preload("res://resources/styles/slot_commute.tres"),
	GameData.SlotType.STUDY: preload("res://resources/styles/slot_study.tres"),
	GameData.SlotType.TASK: preload("res://resources/styles/slot_task.tres"),
	GameData.SlotType.REST: preload("res://resources/styles/slot_rest.tres"),
	GameData.SlotType.SLEEP: preload("res://resources/styles/slot_sleep.tres"),
}
const STYLE_SELECTED: StyleBoxFlat = preload("res://resources/styles/slot_selected.tres")
const STYLE_CRITICAL: StyleBoxFlat = preload("res://resources/styles/slot_critical.tres")
const BTN_MAIN_STYLE: StyleBoxTexture = preload("res://resources/styles/btn_main.tres")
const BTN_MAIN_HOVER: StyleBoxTexture = preload("res://resources/styles/btn_main_hover.tres")
const BTN_YES_STYLE: StyleBoxTexture = preload("res://resources/styles/btn_yes.tres")
const BTN_YES_HOVER: StyleBoxTexture = preload("res://resources/styles/btn_yes_hover.tres")
const BTN_NEUTRAL_STYLE: StyleBoxTexture = preload("res://resources/styles/btn_neutral.tres")
const BTN_NEUTRAL_HOVER: StyleBoxTexture = preload("res://resources/styles/btn_neutral_hover.tres")

var _state: GameState = null
var _sfx: Sfx = null
var _read_only: bool = false
var _cells: Dictionary = {} # Vector2i(day, hour) -> {"panel": PanelContainer, "label": Label}
var _selected_cells: Array[Vector2i] = []
var _hovered_cell: Vector2i = Vector2i(-1, -1)
var _is_dragging: bool = false
var _drag_anchor: Vector2i = Vector2i(-1, -1)
var _cached_pred: Dictionary = {}

var _pending_action: int = -1
var _pending_substat: String = ""
var _pending_task_id: String = ""
var _sub_mode: String = ""

var _tut_step: int = 0
var _tut_dismissed: bool = false

@onready var _week_label: Label = $MainVBox/BodyMargin/BodyVBox/TopRow/WeekLabel
@onready var _sleep_fill_btn: Button = $MainVBox/BodyMargin/BodyVBox/TopRow/SleepFillBtn
@onready var _rest_fill_btn: Button = $MainVBox/BodyMargin/BodyVBox/TopRow/RestFillBtn
@onready var _clear_btn: Button = $MainVBox/BodyMargin/BodyVBox/TopRow/ClearBtn
@onready var _close_btn: Button = $MainVBox/BodyMargin/BodyVBox/TopRow/CloseBtn
@onready var _event_badges_box: HBoxContainer = $MainVBox/BodyMargin/BodyVBox/EventBadgesBox

@onready var _tut_banner: PanelContainer = $MainVBox/BodyMargin/BodyVBox/TutBanner
@onready var _tut_title: Label = $MainVBox/BodyMargin/BodyVBox/TutBanner/HBox/TextVBox/TutTitle
@onready var _tut_text: Label = $MainVBox/BodyMargin/BodyVBox/TutBanner/HBox/TextVBox/TutText
@onready var _tut_skip_btn: Button = $MainVBox/BodyMargin/BodyVBox/TutBanner/HBox/Btns/TutSkipBtn
@onready var _tut_next_btn: Button = $MainVBox/BodyMargin/BodyVBox/TutBanner/HBox/Btns/TutNextBtn

@onready var _scroll: ScrollContainer = $MainVBox/BodyMargin/BodyVBox/TableFrame/TableVBox/Scroll
@onready var _grid: GridContainer = $MainVBox/BodyMargin/BodyVBox/TableFrame/TableVBox/Scroll/Grid
@onready var _phase_warn_label: Label = $MainVBox/BodyMargin/BodyVBox/UnderTable/PhaseWarnLabel
@onready var _save_btn: Button = $MainVBox/BodyMargin/BodyVBox/UnderTable/SaveBtn

@onready var _bar_energy: Label = $MainVBox/BottomBar/HBox/BarEnergy
@onready var _bar_sanity: Label = $MainVBox/BottomBar/HBox/BarSanity
@onready var _bar_focus: Label = $MainVBox/BottomBar/HBox/BarFocus
@onready var _bar_iq: Label = $MainVBox/BottomBar/HBox/SubFrame/SubGroup/BarIQ
@onready var _bar_eq: Label = $MainVBox/BottomBar/HBox/SubFrame/SubGroup/BarEQ
@onready var _bar_sq: Label = $MainVBox/BottomBar/HBox/SubFrame/SubGroup/BarSQ
@onready var _bar_lab: Label = $MainVBox/BottomBar/HBox/SubFrame/SubGroup/BarLab
@onready var _skill_toggle_btn: Button = $MainVBox/BottomBar/HBox/SkillToggleBtn

@onready var _popup_dimmer: ColorRect = $PopupDimmer
@onready var _action_popup: PanelContainer = $ActionPopup
@onready var _action_title: Label = $ActionPopup/VBox/TitleLabel
@onready var _action_cond_label: Label = $ActionPopup/VBox/CondLabel
@onready var _action_rows_box: VBoxContainer = $ActionPopup/VBox/RowsBox
@onready var _action_clear_btn: Button = $ActionPopup/VBox/Footer/ClearSelBtn
@onready var _action_cancel_btn: Button = $ActionPopup/VBox/Footer/CancelBtn

@onready var _sub_popup: PanelContainer = $SubPopup
@onready var _sub_title: Label = $SubPopup/VBox/TitleLabel
@onready var _sub_cond_label: Label = $SubPopup/VBox/CondLabel
@onready var _sub_list: VBoxContainer = $SubPopup/VBox/Scroll/SubList
@onready var _sub_back_btn: Button = $SubPopup/VBox/Footer/BackBtn

@onready var _skill_popup: PanelContainer = $SkillPopup
@onready var _skill_xp_label: Label = $SkillPopup/VBox/Hdr/XpLabel
@onready var _skill_close_btn: Button = $SkillPopup/VBox/Hdr/CloseBtn
@onready var _skill_list: VBoxContainer = $SkillPopup/VBox/Scroll/SkillList

@onready var _confirm_save_popup: PanelContainer = $ConfirmSavePopup
@onready var _confirm_save_msg: Label = $ConfirmSavePopup/VBox/MsgLabel
@onready var _confirm_fix_btn: Button = $ConfirmSavePopup/VBox/Footer/FixBtn
@onready var _confirm_force_btn: Button = $ConfirmSavePopup/VBox/Footer/ForceBtn


func _ready() -> void:
	_populate_schedule_grid()
	_wire_signals()
	hide()


func _wire_signals() -> void:
	_sleep_fill_btn.pressed.connect(func() -> void:
		if _state != null:
			_play_click()
			_state.auto_fill_night_sleep()
			if _state.week == 0 and _tut_step <= 2:
				_tut_step = 3
			_recompute_and_refresh()
	)
	_rest_fill_btn.pressed.connect(func() -> void:
		if _state != null:
			_play_click()
			_state.auto_fill_class_breaks()
			if _state.week == 0 and _tut_step <= 2:
				_tut_step = 3
			_recompute_and_refresh()
	)
	_clear_btn.pressed.connect(_on_clear_pressed)
	_close_btn.pressed.connect(func() -> void:
		_play_click()
		_close_all_popups()
		hide()
		closed.emit()
	)
	_tut_skip_btn.pressed.connect(func() -> void:
		_play_click()
		_tut_dismissed = true
		_tut_banner.hide()
	)
	_tut_next_btn.pressed.connect(func() -> void:
		_play_click()
		var steps: Array[Dictionary] = GameData.get_tutorial_planner_steps()
		_tut_step = mini(steps.size() - 1, _tut_step + 1)
		_refresh_tutorial_banner()
	)
	_save_btn.pressed.connect(_on_save_pressed)
	_skill_toggle_btn.pressed.connect(_toggle_skill_popup)

	_popup_dimmer.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_all_popups()
			_selected_cells.clear()
			_refresh_grid_visuals()
	)
	_action_clear_btn.pressed.connect(func() -> void:
		_play_click()
		_apply_to_selection(GameData.make_slot())
	)
	_action_cancel_btn.pressed.connect(func() -> void:
		_play_click()
		_close_all_popups()
		_selected_cells.clear()
		_refresh_grid_visuals()
	)

	_sub_back_btn.pressed.connect(func() -> void:
		_play_click()
		_sub_popup.hide()
		_action_popup.show()
	)
	_skill_close_btn.pressed.connect(_close_all_popups)

	_confirm_fix_btn.pressed.connect(_close_all_popups)
	_confirm_force_btn.pressed.connect(func() -> void:
		_play_confirm()
		_close_all_popups()
		hide()
		schedule_confirmed.emit()
	)


func _populate_schedule_grid() -> void:
	var time_style: StyleBoxFlat = (SLOT_STYLES[GameData.SlotType.EMPTY] as StyleBoxFlat).duplicate()
	time_style.bg_color = Color("#f9fafc")

	for h in range(GameData.HOURS_PER_DAY):
		var time_cell: PanelContainer = SCHEDULE_CELL_SCENE.instantiate() as PanelContainer
		time_cell.custom_minimum_size = Vector2(112, 36)
		time_cell.size_flags_horizontal = Control.SIZE_FILL
		time_cell.add_theme_stylebox_override("panel", time_style)
		var time_lbl: Label = time_cell.get_node("Label") as Label
		time_lbl.text = "%02d:00" % h
		_grid.add_child(time_cell)

		for d in range(GameData.DAYS.size()):
			var coord := Vector2i(d, h)
			var cell_panel: PanelContainer = SCHEDULE_CELL_SCENE.instantiate() as PanelContainer
			cell_panel.gui_input.connect(_on_cell_gui_input.bind(coord))
			cell_panel.mouse_entered.connect(_on_cell_hover.bind(coord, true))
			cell_panel.mouse_exited.connect(_on_cell_hover.bind(coord, false))
			_grid.add_child(cell_panel)

			var cell_lbl: Label = cell_panel.get_node("Label") as Label
			_cells[coord] = {"panel": cell_panel, "label": cell_lbl}


func setup_sfx(sfx_node: Sfx) -> void:
	_sfx = sfx_node


func open_for_state(state: GameState, read_only: bool = false) -> void:
	_state = state
	_read_only = read_only
	_selected_cells.clear()
	_hovered_cell = Vector2i(-1, -1)
	_is_dragging = false
	if _state.week == 0 and not read_only:
		_tut_step = 0
		_tut_dismissed = false
	_close_all_popups()

	_sleep_fill_btn.visible = not read_only
	_rest_fill_btn.visible = not read_only
	_clear_btn.visible = not read_only
	_save_btn.visible = not read_only

	var phase: Dictionary = GameData.get_phase_info(_state.week, _state.mode)
	var suffix := "  (View Only)" if read_only else "  —  %s" % str(phase["name"])
	if _state.week == 0:
		_week_label.text = "Minggu 0%s" % suffix
	else:
		_week_label.text = "Week - %d%s" % [_state.week, suffix]

	_rebuild_event_strip()
	_recompute_and_refresh()
	show()
	await get_tree().process_frame
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 250


func _rebuild_event_strip() -> void:
	for c in _event_badges_box.get_children():
		c.queue_free()
	if _state == null:
		return

	var hint := Label.new()
	hint.text = "Klik/seret sel putih untuk isi jadwal (klik kanan: hapus)  |"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("#4a5568"))
	_event_badges_box.add_child(hint)

	var active := _state.get_active_tasks()
	var due_now := 0
	var new_now := 0
	for t in active:
		if int(t["spawn_week"]) == _state.week:
			new_now += 1
		if int(t["deadline_week"]) == _state.week:
			due_now += 1

	if new_now > 0:
		_add_pill("%d Tugas Baru" % new_now, GameData.CALENDAR_COLORS["tugas_baru"], Color.WHITE)
	if due_now > 0:
		_add_pill("%d Deadline Minggu Ini!" % due_now, GameData.CALENDAR_COLORS["deadline"], Color.WHITE)

	for ex in GameData.get_exams_for_week(_state.week, _state.mode):
		var is_major: bool = str(ex["category"]) != "kuis"
		var col: Color = GameData.CALENDAR_COLORS["ujian"] if is_major else GameData.CALENDAR_COLORS["kuis"]
		var fg: Color = Color.WHITE if is_major else Color("#1e1e1e")
		_add_pill(str(ex["title"]), col, fg)


func _add_pill(txt: String, bg: Color, fg: Color) -> void:
	var pill: PanelContainer = EVENT_PILL_SCENE.instantiate() as PanelContainer
	var sb: StyleBoxFlat = (pill.get_theme_stylebox("panel") as StyleBoxFlat).duplicate()
	sb.bg_color = bg
	pill.add_theme_stylebox_override("panel", sb)
	var lbl: Label = pill.get_node("Label") as Label
	lbl.text = " " + txt + " "
	lbl.add_theme_color_override("font_color", fg)
	_event_badges_box.add_child(pill)


# ==============================================================================
# INPUT KLIK & SERET (Langsung pada sel dalam koordinat lokal Grid)
# ==============================================================================
func _has_open_popup() -> bool:
	return _action_popup.visible or _sub_popup.visible or _skill_popup.visible or _confirm_save_popup.visible


func _cell_at_grid_pos(pos_in_grid: Vector2) -> Vector2i:
	for coord in _cells.keys():
		var panel: Control = _cells[coord]["panel"]
		if panel.get_rect().has_point(pos_in_grid):
			return coord
	return Vector2i(-1, -1)


func _on_cell_hover(coord: Vector2i, entered: bool) -> void:
	if _is_dragging or _read_only or _state == null:
		return
	if entered:
		_hovered_cell = coord
	elif _hovered_cell == coord:
		_hovered_cell = Vector2i(-1, -1)
	_refresh_grid_visuals()
	_update_status_line()


func _on_cell_gui_input(event: InputEvent, coord: Vector2i) -> void:
	if _read_only or _state == null or _has_open_popup():
		return

	var origin_panel: Control = _cells[coord]["panel"]

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if _state.is_slot_editable(coord.x, coord.y):
				_play_click()
				_state.set_slot(coord.x, coord.y, GameData.make_slot())
				_selected_cells.clear()
				_recompute_and_refresh()
			origin_panel.accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if not _state.is_slot_editable(coord.x, coord.y):
					if _sfx != null:
						_sfx.play_warn()
					_phase_warn_label.text = "Slot kuliah wajib & berangkat/pulang terkunci dan tidak bisa diubah!"
					_phase_warn_label.add_theme_color_override("font_color", Color("#b82c2c"))
					origin_panel.accept_event()
					return
				_play_click()
				_is_dragging = true
				_drag_anchor = coord
				_selected_cells.clear()
				_selected_cells.append(coord)
				_phase_warn_label.text = "Memilih %s %02d:00 (1 jam) — seret ke jam/hari lain, lepas klik untuk pilih kegiatan." % [
					GameData.DAYS[coord.x], coord.y
				]
				_phase_warn_label.add_theme_color_override("font_color", Color("#1d5fa7"))
				_refresh_grid_visuals()
				origin_panel.accept_event()
			elif _is_dragging:
				_is_dragging = false
				origin_panel.accept_event()
				if _selected_cells.size() > 0:
					_open_action_popup()
			return

	if event is InputEventMouseMotion and _is_dragging:
		var mm := event as InputEventMouseMotion
		var target := _cell_at_grid_pos(origin_panel.position + mm.position)
		if target.x >= 0:
			_selected_cells.clear()
			var x0 := mini(_drag_anchor.x, target.x)
			var x1 := maxi(_drag_anchor.x, target.x)
			var y0 := mini(_drag_anchor.y, target.y)
			var y1 := maxi(_drag_anchor.y, target.y)
			for dx in range(x0, x1 + 1):
				for dy in range(y0, y1 + 1):
					if _state.is_slot_editable(dx, dy):
						_selected_cells.append(Vector2i(dx, dy))
			_phase_warn_label.text = "Memilih %d jam — lepas klik kiri untuk menentukan kegiatan." % _selected_cells.size()
			_phase_warn_label.add_theme_color_override("font_color", Color("#1d5fa7"))
			_refresh_grid_visuals()
		origin_panel.accept_event()


# ==============================================================================
# POP-UP FLOW (Instansiasi dari scenes/components/*.tscn)
# ==============================================================================
func _close_all_popups() -> void:
	_popup_dimmer.hide()
	_action_popup.hide()
	_sub_popup.hide()
	_skill_popup.hide()
	_confirm_save_popup.hide()


func _get_selection_condition() -> Dictionary:
	var hs: Dictionary = _cached_pred.get("hour_states", {})
	if not _selected_cells.is_empty():
		var first_coord: Vector2i = _selected_cells[0]
		if hs.has(first_coord):
			return hs[first_coord]
	return {
		"energy": _state.energy,
		"sanity": _state.sanity,
		"focus": _state.focus,
		"xp": _state.xp,
		"faint_hours": _state.faint_hours,
		"IQ": float(_state.substats["IQ"]),
		"EQ": float(_state.substats["EQ"]),
		"SQ": float(_state.substats["SQ"]),
		"LAB": float(_state.substats["LAB"]),
	}


func _format_condition_summary(cond: Dictionary) -> String:
	var ce := float(cond["energy"])
	var cs := float(cond["sanity"])
	var cf := float(cond["focus"])
	var prima_tag := "  [★ Prima +20% XP]" if _state.is_prima_at(cs, cf) else ""
	return "Kondisi jam terpilih -> E:%d  |  S:%d (%s)  |  F:%d (%s)%s" % [
		int(roundf(ce)),
		int(roundf(cs)), _state.sanity_label_for(cs),
		int(roundf(cf)), _state.focus_label_for(cf),
		prima_tag,
	]


func _open_action_popup() -> void:
	_pending_action = -1
	_action_title.text = "Kamu mau ngapain? (%d jam)" % _selected_cells.size()
	_rebuild_action_rows()
	_popup_dimmer.show()
	_action_popup.show()


func _rebuild_action_rows() -> void:
	for child in _action_rows_box.get_children():
		child.queue_free()

	var cond := _get_selection_condition()
	var ce := float(cond["energy"])
	var cs := float(cond["sanity"])
	var cf := float(cond["focus"])
	_action_cond_label.text = _format_condition_summary(cond)

	var p_study: Dictionary = _state.get_action_stat_preview_at(GameData.SlotType.STUDY, ce, cs, cf)
	var p_task: Dictionary = _state.get_action_stat_preview_at(GameData.SlotType.TASK, ce, cs, cf)
	var p_rest: Dictionary = _state.get_action_stat_preview_at(GameData.SlotType.REST, ce, cs, cf)
	var p_sleep: Dictionary = _state.get_action_stat_preview_at(GameData.SlotType.SLEEP, ce, cs, cf)

	var rows := [
		[GameData.SlotType.STUDY, "Belajar", Color("#ea580c"), Color("#9a3412"), p_study],
		[GameData.SlotType.TASK, "Nugas", Color("#2563eb"), Color("#1e40af"), p_task],
		[GameData.SlotType.REST, "Istirahat", Color("#16a34a"), Color("#166534"), p_rest],
		[GameData.SlotType.SLEEP, "Tidur", Color("#7c3aed"), Color("#5b21b6"), p_sleep],
	]

	for r in rows:
		var stype: int = int(r[0])
		var label_txt: String = str(r[1])
		var bg_col: Color = r[2]
		var border_col: Color = r[3]
		var stats: Dictionary = r[4]

		var row: HBoxContainer = ACTION_ROW_SCENE.instantiate() as HBoxContainer
		_action_rows_box.add_child(row)

		var pick_btn: Button = row.get_node("PickBtn") as Button
		pick_btn.text = label_txt
		var sb := _make_box(bg_col, border_col, 2, 10, 8)
		pick_btn.add_theme_stylebox_override("normal", sb)
		var sb_h := sb.duplicate() as StyleBoxFlat
		sb_h.bg_color = bg_col.darkened(0.14)
		pick_btn.add_theme_stylebox_override("hover", sb_h)
		pick_btn.add_theme_stylebox_override("pressed", sb_h)
		pick_btn.pressed.connect(func() -> void:
			_pending_action = stype
			_on_action_confirm()
		)

		var e_val: int = int(stats["energy"])
		var s_val: int = int(stats["sanity"])
		var f_val: int = int(stats["focus"])
		var has_heavy_penalty := (stype == GameData.SlotType.STUDY or stype == GameData.SlotType.TASK) and (s_val < -5 or f_val < -5 or e_val < -10)
		var stat_lbl: Label = row.get_node("StatLabel") as Label
		stat_lbl.text = "E:%+d   S:%+d   F:%+d" % [e_val, s_val, f_val]
		stat_lbl.add_theme_color_override("font_color", Color("#b82c2c") if has_heavy_penalty else Color("#0f172a"))


func _on_action_confirm() -> void:
	_play_confirm()
	match _pending_action:
		GameData.SlotType.STUDY:
			_open_study_picker()
		GameData.SlotType.TASK:
			_open_task_picker()
		GameData.SlotType.REST:
			_apply_to_selection(GameData.make_slot(GameData.SlotType.REST, "", "", "", "Istirahat"))
		GameData.SlotType.SLEEP:
			_apply_to_selection(GameData.make_slot(GameData.SlotType.SLEEP, "", "", "", "Tidur"))


func _open_study_picker() -> void:
	_action_popup.hide()
	_sub_mode = "study"
	_pending_substat = ""
	_sub_title.text = "Belajar apa?"
	_rebuild_study_rows()
	_sub_popup.show()


func _rebuild_study_rows() -> void:
	for child in _sub_list.get_children():
		child.queue_free()

	var cond := _get_selection_condition()
	var cs := float(cond["sanity"])
	var cf := float(cond["focus"])
	_sub_cond_label.text = _format_condition_summary(cond)

	var opts := [
		["IQ", "MTK, Fisika, Kimia"],
		["EQ", "B. Indonesia, B. Inggris"],
		["SQ", "Agama, PKN"],
	]
	for opt in opts:
		var st_key: String = str(opt[0])
		var desc: String = str(opt[1])
		var sprev: Dictionary = _state.get_study_preview_at(st_key, cs, cf)
		var xp_hr: float = float(sprev["xp"])
		var sub_gain: float = float(sprev["sub_gain"])
		var lab_spill: float = float(sprev["lab_spill"])
		var gain_str := "+%.2f %s" % [sub_gain, st_key] if not is_equal_approx(sub_gain, roundf(sub_gain * 10.0) / 10.0) else "+%.1f %s" % [sub_gain, st_key]
		if lab_spill > 0.0:
			gain_str += " (+%.2f Lab)" % lab_spill

		var row_btn: Button = STUDY_ROW_SCENE.instantiate() as Button
		row_btn.text = "  %s   |   +%d Exp   |   %s   |   %s" % [
			st_key, int(roundf(xp_hr)), gain_str, desc
		]
		row_btn.add_theme_stylebox_override("normal", _make_box(Color("#f1f5f9"), Color("#64748b"), 2, 10, 12))
		row_btn.add_theme_stylebox_override("hover", _make_box(Color("#dbeafe"), Color("#2563eb"), 2, 10, 12))
		row_btn.add_theme_stylebox_override("pressed", _make_box(Color("#bfdbfe"), Color("#1d4ed8"), 2, 10, 12))
		row_btn.pressed.connect(func() -> void:
			_pending_substat = st_key
			_on_sub_confirm()
		)
		_sub_list.add_child(row_btn)


func _open_task_picker() -> void:
	_action_popup.hide()
	_sub_mode = "task"
	_pending_task_id = ""
	_sub_title.text = "Nugas apa? (%d jam dipilih)" % _selected_cells.size()
	_sub_cond_label.text = "Arahkan kursor untuk lihat preview bar hijau, lalu klik 1x tugas untuk langsung menerapkan."
	_rebuild_task_rows()
	_sub_popup.show()


func _rebuild_task_rows() -> void:
	for child in _sub_list.get_children():
		child.queue_free()

	var active: Array[Dictionary] = _state.get_active_tasks()
	if active.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Tidak ada tugas aktif saat ini."
		empty_lbl.add_theme_font_size_override("font_size", 18)
		empty_lbl.add_theme_color_override("font_color", Color("#334155"))
		_sub_list.add_child(empty_lbl)
		return

	var previews: Dictionary = _cached_pred.get("task_previews", {})
	for t in active:
		var tid: String = str(t["id"])
		var cur_pct := clampf((float(t["progress"]) / float(t["required"])) * 100.0, 0.0, 100.0)
		var sched_pct: float = float(previews.get(tid, cur_pct))
		var est_total: float = _state.predict_task_with_extra_slots(_selected_cells, tid)

		var card: PanelContainer = TASK_CARD_SCENE.instantiate() as PanelContainer
		var normal_sb := _make_box(Color("#f8fafc"), Color("#94a3b8"), 2, 10, 14)
		var hover_sb := _make_box(Color("#eff6ff"), Color("#2563eb"), 2, 10, 14)
		card.add_theme_stylebox_override("panel", normal_sb)
		_sub_list.add_child(card)

		(card.get_node("VBox/TopRow/TitleLabel") as Label).text = "%s  [%s]" % [str(t["title"]), str(t["kind"])]
		var dl: Label = card.get_node("VBox/TopRow/DeadlineLabel") as Label
		dl.text = "deadline : M-%d" % int(t["deadline_week"])
		dl.add_theme_color_override("font_color", Color("#b82c2c") if int(t["deadline_week"]) == _state.week else Color("#1e293b"))

		var bar_preview: ProgressBar = card.get_node("VBox/BarRow/BarStack/BarPreview") as ProgressBar
		bar_preview.value = est_total
		var bar_current: ProgressBar = card.get_node("VBox/BarRow/BarStack/BarCurrent") as ProgressBar
		bar_current.value = sched_pct
		var pct_lbl: Label = card.get_node("VBox/BarRow/PctLabel") as Label

		var update_preview_vis := func(show_prev: bool) -> void:
			bar_preview.visible = show_prev
			card.add_theme_stylebox_override("panel", hover_sb if show_prev else normal_sb)
			if show_prev:
				pct_lbl.text = "%d%% -> %d%%" % [int(roundf(sched_pct)), int(roundf(est_total))]
				pct_lbl.add_theme_color_override("font_color", Color("#15803d") if est_total >= 100.0 else Color("#1d4ed8"))
			else:
				pct_lbl.text = "%d%%" % int(roundf(sched_pct))
				pct_lbl.add_theme_color_override("font_color", Color("#1e293b"))

		update_preview_vis.call(false)

		card.mouse_entered.connect(func() -> void: update_preview_vis.call(true))
		card.mouse_exited.connect(func() -> void: update_preview_vis.call(false))
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				card.accept_event()
				_pending_task_id = tid
				_on_sub_confirm()
		)


func _on_sub_confirm() -> void:
	_play_confirm()
	if _sub_mode == "study" and _pending_substat != "":
		_apply_to_selection(GameData.make_slot(GameData.SlotType.STUDY, "", _pending_substat, "", "Belajar " + _pending_substat))
	elif _sub_mode == "task" and _pending_task_id != "":
		var t: Dictionary = _state.get_task_by_id(_pending_task_id)
		if not t.is_empty():
			var subj_info: Dictionary = GameData.SUBJECTS[t["subject"]]
			var st_key: String = str(subj_info["substat"])
			_apply_to_selection(GameData.make_slot(
				GameData.SlotType.TASK, str(t["subject"]), st_key, _pending_task_id, "Nugas " + str(subj_info["short"])
			))


func _toggle_skill_popup() -> void:
	_play_click()
	if _skill_popup.visible:
		_close_all_popups()
		return
	_close_all_popups()
	_rebuild_skill_popup()
	_popup_dimmer.show()
	_skill_popup.show()


func _rebuild_skill_popup() -> void:
	var cur_xp: int = int(roundf(_state.xp))
	_skill_xp_label.text = "Upgrade Skill  —  Global XP : %d" % cur_xp
	for child in _skill_list.get_children():
		child.queue_free()

	for branch in ["stamina", "mindfulness", "deep_work", "akademik"]:
		var sdata: Dictionary = GameData.SKILLS[branch]
		var lvl: int = int(_state.skills[branch])
		var tiers: Array = sdata["tiers"]
		var cost: int = _state.get_skill_cost(branch)
		var can_buy: bool = _state.can_upgrade_skill(branch)

		var card: PanelContainer = SKILL_CARD_SCENE.instantiate() as PanelContainer
		_skill_list.add_child(card)

		var seg_box: HBoxContainer = card.get_node("VBox/BarRow/SegmentsBox") as HBoxContainer
		for ti in range(tiers.size()):
			var seg := PanelContainer.new()
			seg.custom_minimum_size = Vector2(0, 26)
			seg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			seg.add_theme_stylebox_override("panel", _make_box(Color("#2b6cb0") if ti < lvl else Color("#ffffff"), Color("#1e1e1e"), 2, 3, 0))
			seg_box.add_child(seg)

		var plus_btn: Button = card.get_node("VBox/BarRow/PlusBtn") as Button
		plus_btn.text = "MAX" if cost < 0 else ("● +" if can_buy else "+")
		plus_btn.disabled = not can_buy
		plus_btn.add_theme_color_override("font_color", Color.WHITE)
		plus_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		if can_buy:
			plus_btn.add_theme_stylebox_override("normal", BTN_YES_STYLE)
			plus_btn.add_theme_stylebox_override("hover", BTN_YES_HOVER)
			plus_btn.add_theme_stylebox_override("pressed", BTN_YES_HOVER)
		else:
			plus_btn.add_theme_stylebox_override("normal", BTN_NEUTRAL_STYLE)
		plus_btn.pressed.connect(func() -> void:
			if _state.upgrade_skill(branch):
				_play_confirm()
				_recompute_and_refresh()
				_rebuild_skill_popup()
				state_changed.emit()
		)

		var exp_txt := "%s  —  MAX" % str(sdata["name"]) if cost < 0 else "%s  |  Exp needed : %d, now : %d" % [
			str(sdata["name"]), cost, cur_xp
		]
		(card.get_node("VBox/TitleLabel") as Label).text = exp_txt
		(card.get_node("VBox/DescLabel") as Label).text = str(tiers[lvl]["desc"]) if lvl < tiers.size() else "Semua tier cabang ini sudah terbuka!"


func _apply_to_selection(slot: Dictionary) -> void:
	for coord in _selected_cells:
		_state.set_slot(coord.x, coord.y, slot)
	var applied_type: int = int(slot.get("type", GameData.SlotType.EMPTY))
	var applied_sub: String = str(slot.get("substat", ""))
	_selected_cells.clear()
	_close_all_popups()
	if _state.week == 0:
		if (applied_type == GameData.SlotType.SLEEP or applied_type == GameData.SlotType.REST) and _tut_step <= 2:
			_tut_step = 3
		elif applied_type == GameData.SlotType.STUDY and applied_sub == "IQ" and _tut_step <= 3:
			_tut_step = 4
	_recompute_and_refresh()


func _on_clear_pressed() -> void:
	if _state == null:
		return
	_play_click()
	_state.clear_free_slots()
	_selected_cells.clear()
	_recompute_and_refresh()


func _on_save_pressed() -> void:
	if _state == null:
		return
	var crit_cells: Dictionary = _cached_pred.get("critical_cells", {})
	var previews: Dictionary = _cached_pred.get("task_previews", {})
	var unfinished_due: Array[String] = []
	for t in _state.get_active_tasks():
		if int(t["deadline_week"]) <= _state.week:
			var pct: float = float(previews.get(str(t["id"]), 0.0))
			if pct < 99.9:
				unfinished_due.append("%s (%d%%)" % [str(t["title"]), int(roundf(pct))])

	if _state.week == 0 and not unfinished_due.is_empty():
		if _sfx != null:
			_sfx.play_warn()
		_phase_warn_label.text = "Pak Renald: Selesaikan dulu ke-3 Tugas Tutorial sampai 100% sebelum mengunci jadwal!"
		_phase_warn_label.add_theme_color_override("font_color", Color("#b82c2c"))
		return

	if not unfinished_due.is_empty() or crit_cells.size() > 0:
		var msgs: Array[String] = []
		if not unfinished_due.is_empty():
			msgs.append("• Tugas deadline minggu ini belum beres: " + ", ".join(unfinished_due))
		if crit_cells.size() > 0:
			msgs.append("• Ada %d jam dengan Energi kritis (< %d) yang berisiko menurunkan Sanity & Fokus drastis." % [
				crit_cells.size(), int(_state.get_energy_critical_threshold())
			])
		_confirm_save_msg.text = "\n".join(msgs) + "\n\nYakin ingin tetap mengunci jadwal?"
		if _sfx != null:
			_sfx.play_warn()
		_popup_dimmer.show()
		_confirm_save_popup.show()
		return

	_play_confirm()
	_close_all_popups()
	hide()
	schedule_confirmed.emit()


# ==============================================================================
# RENDER TABEL, BOTTOM BAR, & PANDUAN TUTORIAL
# ==============================================================================
func _recompute_and_refresh() -> void:
	if _state == null:
		return
	_cached_pred = _state.predict_week()
	if _state.week == 0 and _all_tutorial_tasks_ready() and _tut_step < 5:
		_tut_step = 5
	_refresh_grid_visuals()
	_refresh_bottom_bar()
	_refresh_tutorial_banner()


func _refresh_grid_visuals() -> void:
	if _state == null:
		return
	var crit_cells: Dictionary = _cached_pred.get("critical_cells", {})

	var exam_subjects: Dictionary = {}
	for ex in GameData.get_exams_for_week(_state.week, _state.mode):
		exam_subjects[str(ex["subject"])] = str(ex["category"]).to_upper()

	for d in range(GameData.DAYS.size()):
		for h in range(GameData.HOURS_PER_DAY):
			var coord := Vector2i(d, h)
			var cell: Dictionary = _cells[coord]
			var panel: PanelContainer = cell["panel"]
			var lbl: Label = cell["label"]
			var slot: Dictionary = _state.schedule[d][h]
			var stype: int = int(slot["type"])
			var is_sel := _selected_cells.has(coord)
			var is_crit := crit_cells.has(coord)

			var same_above := (h > 0) and _is_same_visual_block(_state.schedule[d][h - 1], slot)
			var same_below := (h < GameData.HOURS_PER_DAY - 1) and _is_same_visual_block(_state.schedule[d][h + 1], slot)

			var txt := str(slot["label"])
			if stype == GameData.SlotType.CLASS:
				var subj_id: String = str(slot["subject"])
				if exam_subjects.has(subj_id):
					txt += " [%s]" % str(exam_subjects[subj_id])
			elif stype == GameData.SlotType.COMMUTE:
				txt = ""

			if same_above and not is_crit:
				txt = ""
			if is_crit:
				txt = "! " + (txt if txt != "" else str(slot["label"]))

			var base_style: StyleBoxFlat = SLOT_STYLES.get(stype, SLOT_STYLES[GameData.SlotType.EMPTY])
			var editable: bool = _state.is_slot_editable(d, h)
			panel.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if (editable and not _read_only) else Control.CURSOR_ARROW

			var sb: StyleBoxFlat = base_style.duplicate()
			if same_above and not is_crit and not is_sel:
				sb.border_width_top = 0
			if same_below and not is_crit and not is_sel:
				sb.border_width_bottom = 0

			if is_crit:
				sb.border_color = STYLE_CRITICAL.border_color
				sb.set_border_width_all(2)
			if (not is_sel) and editable and (not _read_only) and _hovered_cell == coord:
				sb.bg_color = sb.bg_color.blend(Color(0.2, 0.52, 0.95, 0.14))
			if is_sel:
				sb.bg_color = sb.bg_color.blend(Color(0.18, 0.52, 0.96, 0.35))
				sb.border_color = STYLE_SELECTED.border_color
				sb.set_border_width_all(2)

			lbl.text = txt
			lbl.add_theme_color_override("font_color", Color.WHITE if stype == GameData.SlotType.COMMUTE else Color("#1e1e1e"))
			panel.add_theme_stylebox_override("panel", sb)


func _refresh_bottom_bar() -> void:
	_bar_energy.text = "Energy : %d" % int(roundf(_state.energy))
	_bar_sanity.text = "Sanity : %d" % int(roundf(_state.sanity))
	_bar_focus.text = "Focus : %d" % int(roundf(_state.focus))
	_bar_iq.text = "IQ : %d" % int(floorf(float(_state.substats["IQ"])))
	_bar_eq.text = "EQ : %d" % int(floorf(float(_state.substats["EQ"])))
	_bar_sq.text = "SQ : %d" % int(floorf(float(_state.substats["SQ"])))
	_bar_lab.text = "Lab : %d" % int(floorf(float(_state.substats["LAB"])))

	var any_upgrade := false
	for b in ["stamina", "mindfulness", "deep_work", "akademik"]:
		if _state.can_upgrade_skill(b):
			any_upgrade = true
			break
	_skill_toggle_btn.text = "● ▲" if any_upgrade else "▲"
	_skill_toggle_btn.add_theme_color_override("font_color", Color.WHITE)
	_skill_toggle_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	_skill_toggle_btn.add_theme_stylebox_override("normal", BTN_YES_STYLE if any_upgrade else BTN_NEUTRAL_STYLE)
	_skill_toggle_btn.add_theme_stylebox_override("hover", BTN_YES_HOVER if any_upgrade else BTN_NEUTRAL_HOVER)
	_skill_toggle_btn.add_theme_stylebox_override("pressed", BTN_YES_HOVER if any_upgrade else BTN_NEUTRAL_HOVER)

	if _state.week == 0 and not _read_only:
		var all_ready: bool = _all_tutorial_tasks_ready()
		_save_btn.disabled = not all_ready
		_save_btn.add_theme_color_override("font_color", Color.WHITE)
		_save_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		_save_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		if all_ready:
			_save_btn.add_theme_stylebox_override("normal", BTN_MAIN_STYLE)
			_save_btn.add_theme_stylebox_override("hover", BTN_MAIN_HOVER)
			_save_btn.add_theme_stylebox_override("pressed", BTN_MAIN_HOVER)
			_save_btn.tooltip_text = "Semua Tugas Tutorial sudah 100%! Klik untuk Kunci Jadwal."
		else:
			_save_btn.tooltip_text = "Selesaikan ke-3 Tugas Tutorial sampai 100% dulu untuk menyalakan Kunci Jadwal."
	else:
		_save_btn.disabled = false
		_save_btn.add_theme_color_override("font_color", Color.WHITE)
		_save_btn.add_theme_color_override("font_hover_color", Color.WHITE)
		_save_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
		_save_btn.add_theme_stylebox_override("normal", BTN_YES_STYLE)
		_save_btn.add_theme_stylebox_override("hover", BTN_YES_HOVER)
		_save_btn.add_theme_stylebox_override("pressed", BTN_YES_HOVER)
		_save_btn.tooltip_text = "Kunci jadwal minggu ini dan mulai simulasi."

	_update_status_line()


func _all_tutorial_tasks_ready() -> bool:
	if _state == null:
		return false
	var previews: Dictionary = _cached_pred.get("task_previews", {})
	var active: Array[Dictionary] = _state.get_active_tasks()
	if active.is_empty():
		return false
	for t in active:
		var pct: float = float(previews.get(str(t["id"]), 0.0))
		if pct < 99.9:
			return false
	return true


func _refresh_tutorial_banner() -> void:
	if _state == null or _state.week != 0 or _read_only or _tut_dismissed:
		_tut_banner.hide()
		return
	_tut_banner.show()
	var crit_cells: Dictionary = _cached_pred.get("critical_cells", {})
	if crit_cells.size() > 0:
		_tut_banner.add_theme_stylebox_override("panel", _make_box(Color("#fff5f5"), Color("#c53030"), 2, 8, 10))
		_tut_title.text = "Langkah 6 — Peringatan Energi (< 10)"
		_tut_title.add_theme_color_override("font_color", Color("#c53030"))
		_tut_text.text = "Pak Renald: \"%s\"" % GameData.TUTORIAL_STEP6_ENERGY_WARN
		_tut_next_btn.hide()
		return

	var steps: Array[Dictionary] = GameData.get_tutorial_planner_steps()
	var idx: int = clampi(_tut_step, 0, steps.size() - 1)
	var step_info: Dictionary = steps[idx]
	_tut_banner.add_theme_stylebox_override("panel", _make_box(Color("#fffaf0"), Color("#2b6cb0"), 2, 8, 10))
	_tut_title.text = str(step_info["title"])
	_tut_title.add_theme_color_override("font_color", Color("#1d4ed8"))
	_tut_text.text = str(step_info["text"])
	_tut_next_btn.visible = (idx < steps.size() - 1)


func _update_status_line() -> void:
	if _state == null:
		return
	var hs: Dictionary = _cached_pred.get("hour_states", {})
	if _hovered_cell.x >= 0 and hs.has(_hovered_cell):
		var hc: Dictionary = hs[_hovered_cell]
		var he := float(hc["energy"])
		var hs_val := float(hc["sanity"])
		var hf := float(hc["focus"])
		var slot: Dictionary = _state.schedule[_hovered_cell.x][_hovered_cell.y]
		var slot_lbl := str(slot["label"]) if str(slot["label"]) != "" else "Kosong"
		var faint_tag := "  [PINGSAN %dj]" % int(hc["faint_hours"]) if int(hc["faint_hours"]) > 0 else ""
		var prima_tag := "  [★Prima]" if _state.is_prima_at(hs_val, hf) else ""
		_phase_warn_label.text = "%s %02d:00 (%s) -> Kondisi awal jam: E:%d | S:%d (%s) | F:%d (%s)%s%s" % [
			GameData.DAYS[_hovered_cell.x], _hovered_cell.y, slot_lbl,
			int(roundf(he)),
			int(roundf(hs_val)), _state.sanity_label_for(hs_val),
			int(roundf(hf)), _state.focus_label_for(hf),
			prima_tag, faint_tag,
		]
		var is_bad := (he < _state.get_energy_critical_threshold() or hs_val <= 40.0 or hf <= 40.0 or int(hc["faint_hours"]) > 0)
		_phase_warn_label.add_theme_color_override("font_color", Color("#b82c2c") if is_bad else Color("#1d5fa7"))
		return

	var crit_cells: Dictionary = _cached_pred.get("critical_cells", {})
	if crit_cells.size() > 0:
		_phase_warn_label.text = "Peringatan: %d slot diprediksi Energi kritis (< %d). Prediksi akhir minggu -> E:%d  S:%d  F:%d" % [
			crit_cells.size(), int(_state.get_energy_critical_threshold()),
			int(roundf(float(_cached_pred["end_energy"]))),
			int(roundf(float(_cached_pred["end_sanity"]))),
			int(roundf(float(_cached_pred["end_focus"]))),
		]
		_phase_warn_label.add_theme_color_override("font_color", Color("#b82c2c"))
	else:
		_phase_warn_label.text = "Prediksi akhir minggu -> E:%d  S:%d  F:%d  |  XP: %d -> %d  |  Lab: %.1f" % [
			int(roundf(float(_cached_pred["end_energy"]))),
			int(roundf(float(_cached_pred["end_sanity"]))),
			int(roundf(float(_cached_pred["end_focus"]))),
			int(roundf(_state.xp)), int(roundf(float(_cached_pred["end_xp"]))),
			float(_state.substats["LAB"]),
		]
		_phase_warn_label.add_theme_color_override("font_color", Color("#2d3748"))


func _is_same_visual_block(a: Dictionary, b: Dictionary) -> bool:
	var ta: int = int(a["type"])
	var tb: int = int(b["type"])
	if ta != tb or ta == GameData.SlotType.EMPTY:
		return false
	return str(a["subject"]) == str(b["subject"]) and str(a["substat"]) == str(b["substat"]) and str(a["task_id"]) == str(b["task_id"])


func _play_click() -> void:
	if _sfx != null:
		_sfx.play_click()


func _play_confirm() -> void:
	if _sfx != null:
		_sfx.play_confirm()


func _make_box(bg: Color, border: Color, border_w: int, radius: int, pad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(pad)
	return sb
