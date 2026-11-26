class_name DialogueOverlay
extends Control

signal finished
signal location_changed(loc: String)

var _lines: Array[Dictionary] = []
var _index: int = 0
var _sfx: Sfx = null
var _tex_cache: Dictionary = {}
var _report_populated: bool = false

@onready var _bg_img: TextureRect = $BGImg
@onready var _bg_dim: ColorRect = $BGDim
@onready var _stage_panel: PanelContainer = $StagePanel
@onready var _stage_label: Label = $StagePanel/StageLabel

@onready var _portrait_left: TextureRect = $PortraitLeft
@onready var _portrait_right: TextureRect = $PortraitRight
@onready var _portrait_solid: ColorRect = $PortraitSolid
@onready var _portrait_solid_label: Label = $PortraitSolid/PortraitSolidLabel

@onready var _dialog_box: PanelContainer = $DialogBox
@onready var _speaker_label: Label = $DialogBox/VBox/Hdr/SpeakerLabel
@onready var _step_label: Label = $DialogBox/VBox/Hdr/StepLabel
@onready var _body_label: Label = $DialogBox/VBox/BodyLabel
@onready var _skip_btn: Button = $DialogBox/VBox/Footer/SkipBtn
@onready var _next_btn: Button = $DialogBox/VBox/Footer/NextBtn

@onready var _report_layer: Control = $ReportRecapLayer
@onready var _report_title: Label = $ReportRecapLayer/ReportSheet/VBox/Hdr/TitleLabel
@onready var _report_ipk: Label = $ReportRecapLayer/ReportSheet/VBox/Hdr/IPKBadge
@onready var _report_rows: VBoxContainer = $ReportRecapLayer/ReportSheet/VBox/RowsScroll/RowsVBox
@onready var _report_subtitle: Label = $ReportRecapLayer/ReportSheet/VBox/BottomSummary/HBox/SubtitleLabel
@onready var _report_big_grade: Label = $ReportRecapLayer/ReportSheet/VBox/BottomSummary/HBox/BigGradeLabel
@onready var _report_margin: MarginContainer = $ReportRecapLayer/ReportBottomBar/ContentMargin
@onready var _report_speaker: Label = $ReportRecapLayer/ReportBottomBar/ContentMargin/VBox/Hdr/ReportSpeakerLabel
@onready var _report_step: Label = $ReportRecapLayer/ReportBottomBar/ContentMargin/VBox/Hdr/ReportStepLabel
@onready var _report_body: Label = $ReportRecapLayer/ReportBottomBar/ContentMargin/VBox/ReportBodyLabel
@onready var _report_skip_btn: Button = $ReportRecapLayer/ReportBottomBar/ContentMargin/VBox/Footer/ReportSkipBtn
@onready var _report_next_btn: Button = $ReportRecapLayer/ReportBottomBar/ContentMargin/VBox/Footer/ReportNextBtn
@onready var _portrait_circle: TextureRect = $ReportRecapLayer/PortraitCircle

@onready var _center_panel: VBoxContainer = $CenterPanel
@onready var _center_title_label: Label = $CenterPanel/CenterTitleLabel
@onready var _center_body_label: Label = $CenterPanel/CenterBodyLabel
@onready var _center_step_label: Label = $CenterPanel/CenterFooter/CenterStepLabel
@onready var _center_skip_btn: Button = $CenterPanel/CenterFooter/CenterSkipBtn
@onready var _center_next_btn: Button = $CenterPanel/CenterFooter/CenterNextBtn


func _ready() -> void:
	_skip_btn.pressed.connect(_finish_now)
	_next_btn.pressed.connect(_advance)
	_report_skip_btn.pressed.connect(_finish_now)
	_report_next_btn.pressed.connect(_advance)
	_center_skip_btn.pressed.connect(_finish_now)
	_center_next_btn.pressed.connect(_advance)
	hide()


func setup_sfx(sfx_node: Sfx) -> void:
	_sfx = sfx_node


func play_dialogue(lines: Array[Dictionary]) -> void:
	if lines.is_empty():
		finished.emit()
		return
	_lines = lines
	_index = 0
	_report_populated = false
	show()
	_render_current()


func _get_tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _tex_cache.has(path):
		return _tex_cache[path] as Texture2D
	var res: Texture2D = load(path) as Texture2D
	_tex_cache[path] = res
	return res


func _grade_color(letter: String) -> Color:
	match letter:
		"A":
			return Color("#15803d")
		"B":
			return Color("#1d4ed8")
		"C":
			return Color("#b45309")
		_:
			return Color("#b91c1c")


func _make_report_cell(txt: String, font_size: int, col: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, min_w: float = 0.0, expand: bool = false) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	if min_w > 0.0:
		lbl.custom_minimum_size = Vector2(min_w, 34)
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return lbl


func _populate_report_card(rdata: Dictionary, animate: bool) -> void:
	for c in _report_rows.get_children():
		_report_rows.remove_child(c)
		c.queue_free()

	_report_title.text = str(rdata.get("title", "Rekap Nilai"))
	var ipk: float = float(rdata.get("ipk", 0.0))
	var overall: String = str(rdata.get("overall_grade", "D"))
	_report_ipk.text = "IPK: %.2f" % ipk
	_report_subtitle.text = str(rdata.get("subtitle", "Indeks Prestasi Kumulatif"))
	_report_big_grade.text = overall
	_report_big_grade.add_theme_color_override("font_color", _grade_color(overall))

	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 12)
	hdr_row.add_child(_make_report_cell("Mata Kuliah", 18, Color("#334155"), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true))
	hdr_row.add_child(_make_report_cell("SKS", 18, Color("#334155"), HORIZONTAL_ALIGNMENT_CENTER, 70.0))
	hdr_row.add_child(_make_report_cell("Skor", 18, Color("#334155"), HORIZONTAL_ALIGNMENT_RIGHT, 95.0))
	hdr_row.add_child(_make_report_cell("Indeks", 18, Color("#334155"), HORIZONTAL_ALIGNMENT_CENTER, 85.0))
	_report_rows.add_child(hdr_row)

	var subjects: Array = rdata.get("subjects", [])
	var is_headless := DisplayServer.get_name() == "headless"
	for idx in range(subjects.size()):
		var item: Dictionary = subjects[idx]
		var row_pc := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#f1f5f9") if idx % 2 == 0 else Color("#ffffff")
		sb.border_color = Color("#cbd5e1")
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		sb.content_margin_left = 14
		sb.content_margin_right = 14
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		row_pc.add_theme_stylebox_override("panel", sb)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		row_pc.add_child(hb)

		var g_letter: String = str(item.get("letter", "-"))
		var has_g: bool = bool(item.get("has_grade", false))
		var score_txt := "%.1f" % float(item.get("score", 0.0)) if has_g else "-"
		hb.add_child(_make_report_cell(str(item.get("name", "")), 19, Color("#0f172a"), HORIZONTAL_ALIGNMENT_LEFT, 0.0, true))
		hb.add_child(_make_report_cell(str(int(item.get("sks", 0))), 18, Color("#334155"), HORIZONTAL_ALIGNMENT_CENTER, 70.0))
		hb.add_child(_make_report_cell(score_txt, 19, Color("#0f172a"), HORIZONTAL_ALIGNMENT_RIGHT, 95.0))
		hb.add_child(_make_report_cell(g_letter if has_g else "-", 20, _grade_color(g_letter) if has_g else Color("#64748b"), HORIZONTAL_ALIGNMENT_CENTER, 85.0))

		_report_rows.add_child(row_pc)
		if animate and not is_headless:
			row_pc.modulate = Color(1, 1, 1, 0)
			var tw := create_tween()
			tw.tween_interval(float(idx) * 0.05)
			tw.tween_property(row_pc, "modulate:a", 1.0, 0.18)

	if animate and not is_headless:
		_report_big_grade.modulate = Color(1, 1, 1, 0)
		var g_tw := create_tween()
		g_tw.tween_interval(float(subjects.size()) * 0.05)
		g_tw.tween_property(_report_big_grade, "modulate:a", 1.0, 0.28)


func _render_current() -> void:
	var item: Dictionary = _lines[_index]
	var speaker: String = str(item.get("speaker", "Narator"))
	var loc: String = str(item.get("location", ""))
	var scene_mode: String = str(item.get("scene_mode", "normal"))
	var bg_override: String = str(item.get("bg_override", ""))
	var stage_note: String = str(item.get("stage_note", ""))
	var body_text: String = str(item.get("text", ""))
	var hide_portrait: bool = bool(item.get("hide_portrait", false))
	var recap_portrait: String = str(item.get("recap_portrait", ""))
	var is_last: bool = (_index >= _lines.size() - 1)

	if _sfx != null:
		_sfx.stop_sfx_stream()
		var sfx_key: String = str(item.get("sfx", ""))
		if sfx_key != "":
			_sfx.play_sfx_stream(sfx_key)
		var bgm_key: String = str(item.get("bgm", ""))
		if bgm_key != "":
			_sfx.play_bgm(bgm_key)
		elif loc == "Laboratorium":
			_sfx.play_bgm("lab")
		elif scene_mode in ["cutscene", "title", "credit", "report_card", "report_react"] or loc != "":
			_sfx.play_bgm("cutscene")

	if loc != "":
		location_changed.emit(loc)
		if bg_override == "":
			_bg_img.texture = _get_tex(GameData.get_background_path(loc, 1))
	if bg_override != "":
		_bg_img.texture = _get_tex(bg_override)

	if stage_note != "":
		_stage_label.text = stage_note
		_stage_panel.show()
	else:
		_stage_panel.hide()

	_portrait_left.hide()
	_portrait_right.hide()
	_portrait_solid.hide()
	_portrait_circle.hide()
	_report_layer.hide()

	if scene_mode == "report_card" or scene_mode == "report_react":
		_stage_panel.hide()
		_dialog_box.hide()
		_center_panel.hide()
		_report_layer.show()

		var rdata: Dictionary = item.get("report_data", {})
		if not rdata.is_empty() and not _report_populated:
			_report_populated = true
			_populate_report_card(rdata, scene_mode == "report_card")

		_report_speaker.text = speaker
		_report_step.text = "%d / %d" % [_index + 1, _lines.size()]
		_report_body.text = body_text
		_report_next_btn.text = "Selesai ✓" if is_last else "Lanjut ▶"

		if scene_mode == "report_react" and recap_portrait != "":
			_report_margin.add_theme_constant_override("margin_right", 430)
			_portrait_circle.texture = _get_tex(recap_portrait)
			_portrait_circle.show()
			if DisplayServer.get_name() != "headless":
				_portrait_circle.modulate = Color(1, 1, 1, 0)
				var c_tw := create_tween()
				c_tw.tween_property(_portrait_circle, "modulate:a", 1.0, 0.22)
		else:
			_report_margin.add_theme_constant_override("margin_right", 40)
		return

	if scene_mode == "title":
		_bg_img.visible = true
		_bg_dim.color = Color(0.05, 0.07, 0.11, 0.72)
		_dialog_box.hide()
		_center_panel.show()
		_center_title_label.show()
		_center_title_label.text = "TUBES"
		_center_body_label.text = "%s\n\nMinggu 0 — Masa Orientasi" % body_text
		_center_body_label.add_theme_font_size_override("font_size", 32)
		_center_step_label.text = "%d / %d" % [_index + 1, _lines.size()]
		_center_next_btn.text = "Selesai ✓" if is_last else "Lanjut ▶"
		return

	if scene_mode == "credit":
		_bg_img.visible = true
		_bg_dim.color = Color(0.051, 0.067, 0.090, 0.88)
		_stage_panel.hide()
		_dialog_box.hide()
		_center_panel.show()
		_center_title_label.hide()
		_center_body_label.text = body_text
		_center_body_label.add_theme_font_size_override("font_size", 28)
		_center_step_label.text = "%d / %d" % [_index + 1, _lines.size()]
		_center_next_btn.text = "Selesai ✓" if is_last else "Lanjut ▶"
		return

	_center_panel.hide()
	_dialog_box.show()
	_bg_img.visible = true
	if scene_mode == "cutscene":
		_bg_dim.color = Color(0.0, 0.0, 0.0, 0.08)
	elif scene_mode == "black_wake":
		_bg_dim.color = Color(0.02, 0.02, 0.03, 0.92)
	else:
		_bg_dim.color = Color(0.05, 0.07, 0.10, 0.18)

	_speaker_label.text = speaker
	_step_label.text = "%d / %d" % [_index + 1, _lines.size()]
	_body_label.text = body_text
	_next_btn.text = "Selesai ✓" if is_last else "Lanjut ▶"

	if hide_portrait or speaker == "Narator":
		return

	var left_char: String = str(item.get("left_char", ""))
	var right_char: String = str(item.get("right_char", ""))
	var left_expr: String = str(item.get("left_expr", "idle"))
	var right_expr: String = str(item.get("right_expr", "idle"))
	var expression: String = str(item.get("expression", "idle"))

	if left_char == "" and right_char == "":
		if speaker == "Majah":
			right_char = "Majah"
			right_expr = expression
		elif GameData.CHARACTER_EXPRESSIONS.has(speaker):
			left_char = speaker
			left_expr = expression
		else:
			_portrait_solid.color = GameData.CHARACTER_COLORS.get(speaker, Color("#5b7391"))
			_portrait_solid_label.text = speaker
			_portrait_solid.show()
			return

	if left_char != "":
		var lp: String = GameData.get_character_sprite_path(left_char, left_expr, loc)
		if lp != "":
			_portrait_left.texture = _get_tex(lp)
			_portrait_left.modulate = Color.WHITE if speaker == left_char else Color(0.76, 0.78, 0.82, 0.92)
			_portrait_left.show()

	if right_char != "":
		var rp: String = GameData.get_character_sprite_path(right_char, right_expr, loc)
		if rp != "":
			_portrait_right.texture = _get_tex(rp)
			_portrait_right.modulate = Color.WHITE if speaker == right_char else Color(0.76, 0.78, 0.82, 0.92)
			_portrait_right.show()


func _advance() -> void:
	if _sfx != null:
		_sfx.play_click()
	_index += 1
	if _index >= _lines.size():
		_finish_now()
	else:
		_render_current()


func _finish_now() -> void:
	if _sfx != null:
		_sfx.stop_sfx_stream()
		_sfx.play_confirm()
	hide()
	finished.emit()
