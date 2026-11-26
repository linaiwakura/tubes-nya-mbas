extends Control

const TEX_SANITY_1 = preload("res://assets/ui/sanity_lvl1.png")
const TEX_SANITY_2 = preload("res://assets/ui/sanity_lvl2.png")
const TEX_SANITY_3 = preload("res://assets/ui/sanity_lvl3.png")
const TEX_PHONE_BRIGHT = preload("res://assets/ui/phone_bright.png")
const TEX_PHONE_MUTED = preload("res://assets/ui/phone_muted.png")
const FLOATING_BADGE_SCENE = preload("res://scenes/components/floating_badge.tscn")

@onready var room_bg: ColorRect = $RoomBG
@onready var room_bg_img: TextureRect = $RoomBG/RoomBGImg
@onready var room_bg_label: Label = $RoomBG/RoomBGLabel
@onready var majah_placeholder: ColorRect = $MajahPlaceholder
@onready var majah_sprite: TextureRect = $MajahPlaceholder/MajahSprite
@onready var majah_label: Label = $MajahPlaceholder/MajahLabel
@onready var filter_lighten: TextureRect = $SanityFilters/FilterLighten
@onready var filter_hard_light: TextureRect = $SanityFilters/FilterHardLight
@onready var overlay_gloom: TextureRect = $SanityFilters/OverlayGloom

@onready var sanity_face_icon: TextureRect = $StatsHUD/SanityFace
@onready var energy_val_label: Label = $StatsHUD/EnergyVal
@onready var sanity_val_label: Label = $StatsHUD/SanityVal
@onready var focus_val_label: Label = $StatsHUD/FocusVal
@onready var iq_val_label: Label = $StatsHUD/IQVal
@onready var eq_val_label: Label = $StatsHUD/EQVal
@onready var sq_val_label: Label = $StatsHUD/SQVal
@onready var extra_stat_label: Label = $StatsHUD/ExtraStats

@onready var planner_btn: TextureButton = $DeskGroup/PlannerBtn
@onready var tasks_done_note: Label = $DeskGroup/PlannerBtn/TasksDoneNote
@onready var weeks_left_note: Label = $DeskGroup/PlannerBtn/WeeksLeftNote
@onready var phone_btn: TextureButton = $DeskGroup/PhoneBtn
@onready var phone_badge_label: Label = $DeskGroup/PhoneBtn/PhoneBadge
@onready var report_btn: TextureButton = $DeskGroup/ReportBtn

@onready var top_bar_title: Label = $TopRightPanel/VBox/WeekPhaseLabel
@onready var clock_label: Label = $TopRightPanel/VBox/ClockLabel
@onready var activity_label: Label = $TopRightPanel/VBox/ActivityLabel
@onready var delta_label: Label = $TopRightPanel/VBox/DeltaLabel
@onready var plan_controls: HBoxContainer = $TopRightPanel/VBox/PlanControls
@onready var exec_controls: HBoxContainer = $TopRightPanel/VBox/ExecControls
@onready var open_planner_btn: Button = $TopRightPanel/VBox/PlanControls/OpenPlannerBtn
@onready var open_tasks_btn: Button = $TopRightPanel/VBox/PlanControls/OpenTasksBtn
@onready var open_report_btn: Button = $TopRightPanel/VBox/PlanControls/OpenReportBtn
@onready var _menu_btn: Button = $TopRightPanel/VBox/PlanControls/MenuBtn
@onready var _pause_exec_btn: Button = $TopRightPanel/VBox/ExecControls/PauseExecBtn
@onready var speed_1x_btn: Button = $TopRightPanel/VBox/ExecControls/Speed1xBtn
@onready var speed_2x_btn: Button = $TopRightPanel/VBox/ExecControls/Speed2xBtn
@onready var speed_4x_btn: Button = $TopRightPanel/VBox/ExecControls/Speed4xBtn
@onready var skip_week_btn: Button = $TopRightPanel/VBox/ExecControls/SkipWeekBtn
@onready var _exec_progress_bar: ProgressBar = $TopRightPanel/VBox/ExecProgressBar

@onready var _floating_layer: Control = $FloatingLayer
@onready var modal_layer: Control = $ModalLayer
@onready var _planner_modal: PlannerModal = $ModalLayer/PlannerModal
@onready var _main_menu: MainMenuUI = $ModalLayer/MainMenu
@onready var _info_modal: InfoModalUI = $ModalLayer/InfoModal
@onready var _dialogue_overlay: DialogueOverlay = $ModalLayer/DialogueOverlay

var _state: GameState
var _sfx: Sfx

var _is_executing: bool = false
var _is_paused: bool = false
var _exec_day: int = 0
var _exec_hour: int = 0
var _exec_speed: float = 2.0
var _exec_timer: float = 0.0
var _current_location: String = "Kos"
var _majah_base_pos: Vector2
var _bg_cache: Dictionary = {}
var _char_cache: Dictionary = {}
var _tutorial_prima_shown: bool = false


func _ready() -> void:
	_majah_base_pos = majah_placeholder.position

	_sfx = Sfx.new()
	add_child(_sfx)

	_state = GameState.new()

	_exec_progress_bar.max_value = float(GameData.DAYS.size() * GameData.HOURS_PER_DAY)

	_planner_modal.setup_sfx(_sfx)
	_planner_modal.schedule_confirmed.connect(_start_execution)
	_planner_modal.closed.connect(_refresh_all_ui)
	_planner_modal.state_changed.connect(_refresh_all_ui)

	_info_modal.setup_sfx(_sfx)

	_dialogue_overlay.setup_sfx(_sfx)
	_dialogue_overlay.location_changed.connect(func(loc: String) -> void:
		_current_location = loc
		_refresh_all_ui()
	)

	_main_menu.play_requested.connect(_begin_game)
	_main_menu.shop_requested.connect(func() -> void:
		_sfx.play_click()
		_open_meta_shop_modal()
	)
	_main_menu.notes_requested.connect(func() -> void:
		_sfx.play_click()
		_open_past_notes_modal()
	)
	_main_menu.volume_changed.connect(func(val: float) -> void:
		_sfx.set_volume_percent(val)
	)

	_wire_buttons()
	_refresh_all_ui()
	_show_main_menu()


func _wire_buttons() -> void:
	planner_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_planner_modal.open_for_state(_state, _is_executing)
	)
	phone_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_open_tasks_modal()
	)
	report_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_open_report_modal()
	)

	open_planner_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_planner_modal.open_for_state(_state, false)
	)
	open_tasks_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_open_tasks_modal()
	)
	open_report_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_open_report_modal()
	)
	_menu_btn.pressed.connect(func() -> void:
		_sfx.play_click()
		_show_main_menu()
	)

	_pause_exec_btn.pressed.connect(_toggle_pause_execution)
	speed_1x_btn.pressed.connect(func() -> void: _set_speed(1.0))
	speed_2x_btn.pressed.connect(func() -> void: _set_speed(2.0))
	speed_4x_btn.pressed.connect(func() -> void: _set_speed(4.0))
	skip_week_btn.pressed.connect(_skip_execution_week)


func _show_main_menu() -> void:
	_is_executing = false
	_is_paused = false
	_planner_modal.hide()
	_info_modal.hide()
	_dialogue_overlay.hide()
	_main_menu.refresh_stats(_state.meta)
	_main_menu.show()
	_sfx.stop_sfx_stream()
	_sfx.play_bgm("main_menu")


func _update_gameplay_bgm() -> void:
	if _main_menu != null and _main_menu.visible:
		_sfx.play_bgm("main_menu")
		return
	if _dialogue_overlay != null and _dialogue_overlay.visible:
		return
	if _current_location == "Laboratorium":
		_sfx.play_bgm("lab")
		return
	var cond_lvl: int = GameData.get_visual_condition_level(_state.energy, _state.get_sanity_level(), _state.faint_hours)
	var week_phase: int = GameData.get_visual_phase(_state.week, _state.mode)
	if cond_lvl == 3:
		_sfx.play_bgm("three_deficiencies")
	elif cond_lvl == 2 or week_phase == 3:
		_sfx.play_bgm("two_deficiencies")
	else:
		_sfx.play_bgm("normal")


func _get_bg_tex(loc: String) -> Texture2D:
	var cond_lvl: int = GameData.get_visual_condition_level(_state.energy, _state.get_sanity_level(), _state.faint_hours)
	var path: String = GameData.get_background_path(loc, cond_lvl)
	if _bg_cache.has(path):
		return _bg_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D
	_bg_cache[path] = tex
	return tex


func _get_char_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _char_cache.has(path):
		return _char_cache[path] as Texture2D
	var tex: Texture2D = load(path) as Texture2D
	_char_cache[path] = tex
	return tex


func _begin_game(mode_choice: int, with_tutorial: bool) -> void:
	_sfx.play_confirm()
	_main_menu.hide()
	_tutorial_prima_shown = false
	_state.start_new_run(mode_choice, with_tutorial)
	_refresh_all_ui()

	if with_tutorial and _state.week == 0:
		_run_dialogue(GameData.get_tutorial_intro_dialogue(), func() -> void:
			_enter_planning_phase(true)
		)
	else:
		_enter_planning_phase(true)


func _run_dialogue(lines: Array[Dictionary], on_done: Callable) -> void:
	for conn in _dialogue_overlay.finished.get_connections():
		_dialogue_overlay.finished.disconnect(conn["callable"])
	_dialogue_overlay.finished.connect(on_done, CONNECT_ONE_SHOT)
	_dialogue_overlay.play_dialogue(lines)


# ==============================================================================
# GAMEPLAY LOOP (PERENCANAAN -> EKSEKUSI -> REKAP -> DIALOG/ULANG)
# ==============================================================================
func _process(delta: float) -> void:
	if not _is_executing or _is_paused:
		return
	var step_interval := 0.24 / _exec_speed
	_exec_timer += delta
	while _exec_timer >= step_interval and _is_executing and not _is_paused:
		_exec_timer -= step_interval
		_advance_execution_hour()


func _enter_planning_phase(auto_open_planner: bool) -> void:
	_is_executing = false
	_is_paused = false
	_current_location = "Kos"
	majah_placeholder.position = _majah_base_pos
	plan_controls.show()
	exec_controls.hide()
	_exec_progress_bar.hide()
	clock_label.text = "Minggu, 00:00  (Fase Perencanaan)"
	activity_label.text = "Susun jadwal 24 jam sebelum minggu berjalan."
	delta_label.text = "Klik buku Planner di meja atau tombol 'Atur Jadwal'."
	_refresh_all_ui()
	if auto_open_planner:
		_planner_modal.open_for_state(_state, false)


func _start_execution() -> void:
	_is_executing = true
	_is_paused = false
	_tutorial_prima_shown = false
	_pause_exec_btn.text = "Pause"
	_exec_day = 0
	_exec_hour = 0
	_exec_timer = -0.6 if _state.week == 0 else 0.0
	_set_speed(2.0)
	plan_controls.hide()
	exec_controls.show()
	_exec_progress_bar.value = 0.0
	_exec_progress_bar.show()
	_info_modal.hide()
	_refresh_all_ui()
	if _state.week == 0:
		activity_label.text = "Pak Renald: \"Sekarang kamu cuma menonton. Rasanya aneh? Memang.\""
		delta_label.text = "Begitulah rasanya menyerahkan nasib pada jadwalmu sendiri."


func _toggle_pause_execution() -> void:
	_sfx.play_click()
	_is_paused = not _is_paused
	_pause_exec_btn.text = "Lanjut ▶" if _is_paused else "Pause"


func _set_speed(mult: float) -> void:
	_sfx.play_click()
	_is_paused = false
	_pause_exec_btn.text = "Pause"
	_exec_speed = mult
	speed_1x_btn.disabled = is_equal_approx(mult, 1.0)
	speed_2x_btn.disabled = is_equal_approx(mult, 2.0)
	speed_4x_btn.disabled = is_equal_approx(mult, 4.0)


func _advance_execution_hour() -> void:
	var step: Dictionary = _state.step_hour(_exec_day, _exec_hour)
	_current_location = str(step["location"])
	var total_step_idx: int = _exec_day * GameData.HOURS_PER_DAY + _exec_hour + 1
	_exec_progress_bar.value = float(total_step_idx)

	clock_label.text = "%s, %02d:00  (Eksekusi %dx)" % [
		GameData.DAYS[_exec_day], _exec_hour, int(_exec_speed)
	]
	activity_label.text = str(step["action_text"])

	var parts: Array[String] = []
	var de := float(step["d_energy"])
	var ds := float(step["d_sanity"])
	var df := float(step["d_focus"])
	var dxp := float(step["d_xp"])
	if not is_zero_approx(de):
		parts.append("E %+d" % int(roundf(de)))
	if not is_zero_approx(ds):
		parts.append("S %+d" % int(roundf(ds)))
	if not is_zero_approx(df):
		parts.append("F %+d" % int(roundf(df)))
	if dxp > 0.0:
		parts.append("+%.0f XP" % dxp)
	var sk := str(step["d_substat_key"])
	var sv := float(step["d_substat"])
	if sk != "" and sv > 0.0:
		parts.append("+%.2f %s" % [sv, sk])
	if bool(step["is_prima"]):
		parts.append("★ PRIMA +20% XP")
	delta_label.text = "  |  ".join(parts) if not parts.is_empty() else "Stabil"

	# Efek visual & suara untuk momen penting (XP ting, Prima, Chaotic Noise, Pingsan)
	var events: Array = step["events"]
	if bool(step["fainted"]) or str(step["chaotic"]) != "":
		_sfx.play_warn()
		_shake_majah()
		_spawn_floating_badge(
			"PINGSAN 8 JAM!" if bool(step["fainted"]) else str(step["chaotic"]).split("(")[0],
			Color("#c53030")
		)
	elif not events.is_empty():
		_sfx.play_ting()
		_spawn_floating_badge(str(events[0]), Color("#276749"))
	elif bool(step["is_prima"]) and _state.week == 0 and not _tutorial_prima_shown:
		_tutorial_prima_shown = true
		_sfx.play_ting()
		_spawn_floating_badge("★ Prima: XP +20% — Menjaga diri itu menguntungkan!", Color("#2b6cb0"))
	elif dxp >= 12.0 and (_exec_hour % 2 == 0):
		var badge_txt := ("★ PRIMA +%d XP" % int(roundf(dxp))) if bool(step["is_prima"]) else ("+%d XP" % int(roundf(dxp)))
		_spawn_floating_badge(badge_txt, Color("#2b6cb0"))

	# Efek getar halus saat Kena Mental (Chaotic stress visual)
	if _state.get_sanity_level() == 3:
		majah_placeholder.position = _majah_base_pos + Vector2(randf_range(-4.0, 4.0), randf_range(-3.0, 3.0))
	else:
		majah_placeholder.position = _majah_base_pos

	_refresh_all_ui()

	_exec_hour += 1
	if _exec_hour >= GameData.HOURS_PER_DAY:
		_exec_hour = 0
		_exec_day += 1
		if _exec_day >= GameData.DAYS.size():
			_finish_execution_week()


func _shake_majah() -> void:
	majah_placeholder.position = _majah_base_pos + Vector2(-10.0, 0.0)


func _spawn_floating_badge(txt: String, col: Color) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var lbl := FLOATING_BADGE_SCENE.instantiate() as Label
	lbl.text = txt
	lbl.position = Vector2(1220.0, 225.0)
	lbl.add_theme_color_override("font_color", col)
	_floating_layer.add_child(lbl)
	var tw := create_tween()
	tw.tween_property(lbl, "position:y", 170.0, 0.75)
	tw.parallel().tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.tween_callback(lbl.queue_free)


func _skip_execution_week() -> void:
	_sfx.play_click()
	_is_paused = false
	while _is_executing:
		_advance_execution_hour()


func _build_report_card_data(title: String, subtitle: String, ipk: float) -> Dictionary:
	var subj_rows: Array[Dictionary] = []
	for subj_id in GameData.SUBJECTS.keys():
		var info: Dictionary = GameData.SUBJECTS[subj_id]
		var g: Dictionary = _state.calculate_subject_grade(subj_id)
		subj_rows.append({
			"name": str(info["name"]),
			"sks": int(info["sks"]),
			"score": float(g["score"]),
			"letter": str(g["letter"]),
			"has_grade": bool(g["has_grade"]),
		})
	var ending: Dictionary = GameData.ipk_to_ending(ipk)
	return {
		"title": title,
		"subtitle": subtitle,
		"ipk": ipk,
		"overall_grade": str(ending["grade"]),
		"subjects": subj_rows,
	}


func _finish_execution_week() -> void:
	_is_executing = false
	_is_paused = false
	majah_placeholder.position = _majah_base_pos
	exec_controls.hide()
	_exec_progress_bar.hide()

	var summary: Dictionary = _state.finish_week()
	_refresh_all_ui()

	# Urutan cutscene naratif sesuai Doc 3 & Referensi 2:
	# - Selesai Minggu 0 Tutorial -> Dialog Rekap Pak Renald -> Modal Rekap (Upgrade Skill) -> Pengenalan Lab Kak Nadia
	# - Selesai Minggu 8 UTS -> Animasi Rekap Nilai + Ekspresi Majah & Pak Renald -> Modal Rekap
	# - Selesai Minggu 15 UAS (Story) -> Animasi Rekap Nilai Akhir + Ekspresi Majah & Pak Renald + Credit Roll -> Menu Utama
	if bool(summary["was_tutorial"]):
		_run_dialogue(GameData.get_tutorial_recap_dialogue(), func() -> void:
			_show_week_recap_modal(summary)
		)
	elif bool(summary["is_midterm"]):
		var ipk_mid: float = float(summary["ipk"])
		var rdata_mid: Dictionary = _build_report_card_data(
			"Rekap Nilai Tengah Semester (UTS — Minggu 8)",
			"Rata-rata IPK Sementara",
			ipk_mid
		)
		var seq_mid: Array[Dictionary] = [{
			"speaker": "Rekap Nilai", "location": "Kelas", "scene_mode": "report_card",
			"hide_portrait": true, "report_data": rdata_mid,
			"text": "Kartu Hasil Tengah Semester (UTS) telah keluar. Klik Lanjut untuk melihat tanggapan Majah & Pak Renald.",
		}]
		for ln in GameData.get_midterm_dialogue(ipk_mid):
			var d_mid: Dictionary = ln.duplicate(true)
			d_mid["report_data"] = rdata_mid
			seq_mid.append(d_mid)
		_run_dialogue(seq_mid, func() -> void:
			_show_week_recap_modal(summary)
		)
	elif bool(summary["is_finished"]) and _state.mode == GameData.GameMode.STORY:
		var ipk_fin: float = float(summary["ipk"])
		var ending_fin: Dictionary = GameData.ipk_to_ending(ipk_fin)
		var coins_won: int = int(summary.get("coins_earned", 0))
		var rdata_fin: Dictionary = _build_report_card_data(
			"Rekap Nilai Akhir Semester (UAS) — %s" % str(ending_fin["title"]),
			"Hadiah Semester: +%d Koin Semester  |  IPK Akhir: %.2f" % [coins_won, ipk_fin],
			ipk_fin
		)
		var seq_fin: Array[Dictionary] = [{
			"speaker": "Rekap Nilai Akhir", "location": "Kelas", "scene_mode": "report_card",
			"hide_portrait": true, "report_data": rdata_fin,
			"text": "%s  Klik Lanjut untuk melihat tanggapan Majah & Pak Renald." % str(ending_fin["summary"]),
		}]
		for ln in GameData.get_final_dialogue_and_credits(ipk_fin):
			var d_fin: Dictionary = ln.duplicate(true)
			if str(d_fin.get("scene_mode", "")) == "report_react":
				d_fin["report_data"] = rdata_fin
			seq_fin.append(d_fin)
		_run_dialogue(seq_fin, func() -> void:
			_show_main_menu()
		)
	else:
		_show_week_recap_modal(summary)


# ==============================================================================
# REFRESH HUD & DESK ASSETS
# ==============================================================================
func _refresh_all_ui() -> void:
	room_bg.color = GameData.ROOM_COLORS.get(_current_location, GameData.ROOM_COLORS["Kos"])
	room_bg_img.texture = _get_bg_tex(_current_location)
	room_bg_label.text = "Lokasi: %s" % _current_location

	var s_lvl: int = _state.get_sanity_level()
	var cond_lvl: int = GameData.get_visual_condition_level(_state.energy, s_lvl, _state.faint_hours)
	majah_placeholder.color = Color(1.0, 1.0, 1.0, 0.0)
	majah_sprite.texture = _get_char_tex(GameData.get_majah_room_sprite_path(_current_location, cond_lvl))
	majah_sprite.modulate = Color(1.0, 0.88, 0.88, 1.0) if cond_lvl == 3 else Color.WHITE
	majah_label.text = "MAJAH  |  %s • %s" % [
		_state.get_sanity_label(), _state.get_focus_label()
	]

	filter_lighten.visible = (cond_lvl == 1)
	filter_hard_light.visible = (cond_lvl == 3)
	overlay_gloom.visible = false

	match s_lvl:
		1:
			sanity_face_icon.texture = TEX_SANITY_1
		2:
			sanity_face_icon.texture = TEX_SANITY_2
		_:
			sanity_face_icon.texture = TEX_SANITY_3

	energy_val_label.text = "%d" % int(roundf(_state.energy))
	sanity_val_label.text = "%d (%s)" % [int(roundf(_state.sanity)), _state.get_sanity_label()]
	focus_val_label.text = "%d (%s)" % [int(roundf(_state.focus)), _state.get_focus_label()]
	iq_val_label.text = "%.1f" % float(_state.substats["IQ"])
	eq_val_label.text = "%.1f" % float(_state.substats["EQ"])
	sq_val_label.text = "%.1f" % float(_state.substats["SQ"])

	if _state.mode == GameData.GameMode.ENDLESS:
		extra_stat_label.text = "Lab: %.1f  |  XP: %d  |  Gagal: %d/%d" % [
			float(_state.substats["LAB"]), int(roundf(_state.xp)),
			_state.get_failed_task_count(), GameData.ENDLESS_MAX_FAILED
		]
	else:
		extra_stat_label.text = "Keterampilan Lab: %.1f   |   Global XP: %d   |   IPK: %.2f" % [
			float(_state.substats["LAB"]), int(roundf(_state.xp)), _state.calculate_ipk()
		]

	var phase: Dictionary = GameData.get_phase_info(_state.week, _state.mode)
	if _state.mode == GameData.GameMode.ENDLESS:
		top_bar_title.text = "Endless Minggu %d — %s" % [_state.week, str(phase["name"])]
		weeks_left_note.text = "∞"
	elif _state.week == 0:
		top_bar_title.text = "Minggu 0 — Masa Orientasi (Tutorial)"
		weeks_left_note.text = "15"
	else:
		var disp_w: int = mini(_state.week, GameData.TOTAL_WEEKS)
		top_bar_title.text = "Minggu %d / %d — %s" % [disp_w, GameData.TOTAL_WEEKS, str(phase["name"])]
		weeks_left_note.text = "%d" % maxi(0, GameData.TOTAL_WEEKS - disp_w + 1)

	var active_count: int = _state.get_active_tasks().size()
	tasks_done_note.text = "%d" % _state.get_completed_task_count()
	phone_btn.texture_normal = TEX_PHONE_BRIGHT if s_lvl < 3 else TEX_PHONE_MUTED
	phone_badge_label.text = "%d Tugas\nAktif" % active_count
	open_tasks_btn.text = "Tugas (%d)" % active_count
	open_report_btn.text = "Rapor & Skill (%d XP)" % int(roundf(_state.xp))
	_update_gameplay_bgm()


# ==============================================================================
# MODAL SERBAGUNA (InfoModalUI: HP / Rapor & Skill / Rekap / Toko Koin / Catatan)
# ==============================================================================
func _open_tasks_modal() -> void:
	_info_modal.clear_body()
	_info_modal.set_title("Handphone — Tugas Aktif, Ujian & Catatan Semester Lalu")
	_info_modal.configure_buttons(true, "Catatan Semester Lalu", _open_past_notes_modal, false, "", Callable(), true)

	var active: Array[Dictionary] = _state.get_active_tasks()
	if active.is_empty():
		_info_modal.add_body_label("Belum ada tugas aktif minggu ini.", 17, Color("#4a453f"))
	else:
		for t in active:
			var pct := int(roundf(clampf((float(t["progress"]) / float(t["required"])) * 100.0, 0.0, 100.0)))
			_info_modal.add_task_card(
				"%s  [%s]  —  Deadline: Minggu %d  |  Progress: %d%%" % [
					str(t["title"]), str(t["kind"]), int(t["deadline_week"]), pct
				],
				Color("#1f1e1c"),
				str(t["description"]),
				str(t["note"])
			)

	var exams_now: Array[Dictionary] = GameData.get_exams_for_week(_state.week, _state.mode)
	if not exams_now.is_empty():
		_info_modal.add_body_label("\nUjian / Kuis Minggu Ini (otomatis di jam kuliah matkul terkait):", 18, Color("#1d5fa7"))
		for ex in exams_now:
			_info_modal.add_task_card(
				"%s  [%s]" % [str(ex["title"]), str(ex["category"]).to_upper()],
				Color("#1d5fa7"),
				str(ex.get("description", "")),
				str(ex.get("note", ""))
			)

	_info_modal.show()


func _open_report_modal(return_to_recap: Callable = Callable()) -> void:
	_info_modal.clear_body()
	_info_modal.set_title("Report — Nilai Matkul & Upgrade Skill (Global XP: %d)" % int(roundf(_state.xp)))
	if return_to_recap.is_valid():
		_info_modal.configure_buttons(false, "", Callable(), true, "Kembali ke Rekap", return_to_recap, false)
	else:
		_info_modal.configure_buttons(false, "", Callable(), false, "", Callable(), true)

	_info_modal.add_body_label("Upgrade 4 Cabang Skill (Global XP tersedia: %d)" % int(roundf(_state.xp)), 19, Color("#1f1e1c"))
	for branch in ["stamina", "mindfulness", "deep_work", "akademik"]:
		var sdata: Dictionary = GameData.SKILLS[branch]
		var lvl: int = int(_state.skills[branch])
		var tiers: Array = sdata["tiers"]
		var desc_txt: String = ("Tier %d: %s" % [lvl + 1, str(tiers[lvl]["desc"])]) if lvl < tiers.size() else "Sudah maksimal!"
		var cost: int = _state.get_skill_cost(branch)
		var can_buy: bool = _state.can_upgrade_skill(branch)
		_info_modal.add_upgrade_card(
			"%s  (Tier %d / %d)" % [str(sdata["name"]), lvl, tiers.size()],
			desc_txt,
			"MAX" if cost < 0 else "Upgrade (%d XP)" % cost,
			can_buy,
			func() -> void:
				if _state.upgrade_skill(branch):
					_sfx.play_confirm()
					_refresh_all_ui()
					_open_report_modal(return_to_recap)
		)

	_info_modal.add_body_label("\nRapor 9 Mata Kuliah (Estimasi IPK: %.2f)" % _state.calculate_ipk(), 19, Color("#1f1e1c"))
	for subj_id in GameData.SUBJECTS.keys():
		var info: Dictionary = GameData.SUBJECTS[subj_id]
		var g: Dictionary = _state.calculate_subject_grade(subj_id)
		var grade_str := "Belum ada nilai"
		if bool(g["has_grade"]):
			grade_str = "%.1f  (%s)" % [float(g["score"]), str(g["letter"])]
		_info_modal.add_body_label(
			"• %s (%d SKS, %s):  %s" % [str(info["name"]), int(info["sks"]), str(info["substat"]), grade_str],
			16, Color("#2c2a29")
		)

	_info_modal.show()


func _open_meta_shop_modal() -> void:
	_info_modal.clear_body()
	var coins: int = int(_state.meta.get("coins", 0))
	_info_modal.set_title("Toko Koin Semester — Bekal Run Berikutnya (%d Koin)" % coins)
	_info_modal.configure_buttons(false, "", Callable(), false, "", Callable(), true)

	_info_modal.add_body_label("Koin diperoleh setiap kali menyelesaikan Story Mode atau Endless Mode.", 16, Color("#4a5568"))
	for key in GameData.META_UPGRADES.keys():
		var cfg: Dictionary = GameData.META_UPGRADES[key]
		var lvl: int = int(_state.meta["upgrades"].get(key, 0))
		var max_lvl: int = int(cfg["max_level"])
		var cost: int = _state.get_meta_upgrade_cost(key)
		var can_buy: bool = _state.can_buy_meta_upgrade(key)
		_info_modal.add_upgrade_card(
			"%s  (Level %d / %d)" % [str(cfg["name"]), lvl, max_lvl],
			str(cfg["desc"]),
			"MAX" if cost < 0 else "Beli (%d Koin)" % cost,
			can_buy,
			func() -> void:
				if _state.buy_meta_upgrade(key):
					_sfx.play_confirm()
					_main_menu.refresh_stats(_state.meta)
					_open_meta_shop_modal()
		)

	_info_modal.show()


func _open_past_notes_modal() -> void:
	_info_modal.clear_body()
	_info_modal.set_title("Catatan Semester Lalu (Deja Vu)")
	_info_modal.configure_buttons(false, "", Callable(), false, "", Callable(), true)

	_info_modal.add_body_label("Minggu yang sudah pernah kamu lewati di run sebelumnya akan membuka bocoran Kuis, UTS/UAS, dan Tubes:", 16, Color("#4a5568"))
	for w in range(1, GameData.TOTAL_WEEKS + 1):
		if not _state.has_seen_week(w):
			_info_modal.add_body_label("• Minggu %d :  [ ??? Belum pernah dilewati ]" % w, 15, Color("#8a8a8a"))
			continue
		var items: Array[String] = []
		for ex in GameData.get_exams_for_week(w, GameData.GameMode.STORY):
			items.append("[Ujian] " + str(ex["title"]))
		for t in GameData.get_assignments_catalog():
			if int(t["spawn_week"]) == w and (str(t["kind"]) == "Tubes" or str(t["category"]) == "tubes"):
				items.append("[Tubes] " + str(t["title"]))
		var info_txt := ", ".join(items) if not items.is_empty() else "Minggu kuliah & tugas reguler"
		_info_modal.add_body_label("• Minggu %d :  %s" % [w, info_txt], 15, Color("#1f1e1c"))

	_info_modal.show()


func _show_week_recap_modal(summary: Dictionary) -> void:
	_info_modal.clear_body()
	var w: int = int(summary["week"])
	var ipk: float = float(summary["ipk"])
	var is_finished: bool = bool(summary["is_finished"])

	if is_finished:
		var coins_won: int = int(summary["coins_earned"])
		if bool(summary["is_endless_over"]):
			_info_modal.set_title("Endless Mode Berakhir! — Bertahan %d Minggu" % w)
			_info_modal.add_body_label("Majah gagal menyelesaikan 5 tugas di tengah semester abadi.", 18, Color("#b82c2c"))
			_info_modal.add_body_label("Skor Akhir: %d Minggu  |  Hadiah: +%d Koin Semester" % [w, coins_won], 17, Color("#276749"))
		else:
			var ending: Dictionary = GameData.ipk_to_ending(ipk)
			_info_modal.set_title("%s  (IPK Akhir: %.2f)" % [str(ending["title"]), ipk])
			_info_modal.add_body_label(str(ending["summary"]), 18, Color("#1f1e1c"))
			_info_modal.add_body_label("Hadiah Penyelesaian Semester: +%d Koin Semester!" % coins_won, 17, Color("#276749"))
			_info_modal.add_body_label("\nRekap Indeks 9 Mata Kuliah:", 18, Color("#1f1e1c"))
			for subj_id in GameData.SUBJECTS.keys():
				var info: Dictionary = GameData.SUBJECTS[subj_id]
				var g: Dictionary = _state.calculate_subject_grade(subj_id)
				var g_txt := "%.1f (%s)" % [float(g["score"]), str(g["letter"])] if bool(g["has_grade"]) else "-"
				_info_modal.add_body_label("• %s (%d SKS): %s" % [str(info["name"]), int(info["sks"]), g_txt], 16, Color("#2c2a29"))

		_info_modal.configure_buttons(
			false, "", Callable(),
			true, "Kembali ke Menu Utama", func() -> void: _show_main_menu(),
			false
		)
	else:
		if bool(summary["was_tutorial"]):
			_info_modal.set_title("Masa Orientasi Selesai! Siap Masuk Minggu 1")
			_info_modal.add_body_label("XP dan Sub-Stat yang kamu kumpulkan selama Orientasi tetap terbawa ke Minggu 1!", 17, Color("#276749"))
		else:
			_info_modal.set_title("Rekap Akhir Minggu %d  (Estimasi IPK: %.2f)" % [w, ipk])

		var log_entries: Array = summary["log"]
		if log_entries.is_empty():
			_info_modal.add_body_label("Minggu berjalan tenang tanpa insiden khusus.", 16, Color("#3a3734"))
		else:
			for line in log_entries:
				_info_modal.add_body_label("• " + str(line), 15, Color("#2c2a29"))

		_info_modal.add_body_label(
			"\nStatus Saat Ini: Energi %d | Sanity %d (%s) | Fokus %d (%s) | Global XP %d" % [
				int(roundf(_state.energy)),
				int(roundf(_state.sanity)), _state.get_sanity_label(),
				int(roundf(_state.focus)), _state.get_focus_label(),
				int(roundf(_state.xp)),
			],
			16, Color("#1f1e1c")
		)

		var sec_cb := func() -> void:
			_open_report_modal(func() -> void: _show_week_recap_modal(summary))

		if bool(summary["was_tutorial"]):
			_info_modal.configure_buttons(
				true, "Upgrade Skill (%d XP)" % int(roundf(_state.xp)), sec_cb,
				true, "Lanjut Pengenalan Lab ▶", func() -> void:
					_run_dialogue(GameData.get_tutorial_lab_dialogue(), func() -> void:
						_enter_planning_phase(true)
					),
				false
			)
		else:
			_info_modal.configure_buttons(
				true, "Upgrade Skill (%d XP)" % int(roundf(_state.xp)), sec_cb,
				true, "Lanjut Minggu %d (Susun Jadwal)" % _state.week, func() -> void:
					_enter_planning_phase(true),
				true
			)

	_info_modal.show()
