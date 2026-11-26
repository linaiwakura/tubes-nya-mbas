class_name DialogueOverlay
extends Control

signal finished
signal location_changed(loc: String)

var _lines: Array[Dictionary] = []
var _index: int = 0
var _sfx: Sfx = null
var _tex_cache: Dictionary = {}

@onready var _bg_img: TextureRect = $BGImg
@onready var _bg_dim: ColorRect = $BGDim
@onready var _stage_panel: PanelContainer = $StagePanel
@onready var _stage_label: Label = $StagePanel/StageLabel

@onready var _portrait_recap: TextureRect = $PortraitRecap
@onready var _portrait_sprite: TextureRect = $PortraitAnchor/PortraitSprite
@onready var _portrait_solid: ColorRect = $PortraitAnchor/PortraitSolid
@onready var _portrait_solid_label: Label = $PortraitAnchor/PortraitSolid/PortraitSolidLabel

@onready var _dialog_box: PanelContainer = $DialogBox
@onready var _speaker_label: Label = $DialogBox/VBox/Hdr/SpeakerLabel
@onready var _step_label: Label = $DialogBox/VBox/Hdr/StepLabel
@onready var _body_label: Label = $DialogBox/VBox/BodyLabel
@onready var _skip_btn: Button = $DialogBox/VBox/Footer/SkipBtn
@onready var _next_btn: Button = $DialogBox/VBox/Footer/NextBtn

@onready var _center_panel: VBoxContainer = $CenterPanel
@onready var _center_title_label: Label = $CenterPanel/CenterTitleLabel
@onready var _center_body_label: Label = $CenterPanel/CenterBodyLabel
@onready var _center_step_label: Label = $CenterPanel/CenterFooter/CenterStepLabel
@onready var _center_skip_btn: Button = $CenterPanel/CenterFooter/CenterSkipBtn
@onready var _center_next_btn: Button = $CenterPanel/CenterFooter/CenterNextBtn


func _ready() -> void:
	_skip_btn.pressed.connect(_finish_now)
	_next_btn.pressed.connect(_advance)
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


func _render_current() -> void:
	var item: Dictionary = _lines[_index]
	var speaker: String = str(item.get("speaker", "Narator"))
	var loc: String = str(item.get("location", ""))
	var scene_mode: String = str(item.get("scene_mode", "normal"))
	var bg_override: String = str(item.get("bg_override", ""))
	var stage_note: String = str(item.get("stage_note", ""))
	var body_text: String = str(item.get("text", ""))
	var hide_portrait: bool = bool(item.get("hide_portrait", false))
	var expression: String = str(item.get("expression", "idle"))
	var recap_portrait: String = str(item.get("recap_portrait", ""))
	var is_last: bool = (_index >= _lines.size() - 1)

	if loc != "":
		location_changed.emit(loc)
		if bg_override == "":
			_bg_img.texture = _get_tex(GameData.get_background_path(loc))
	if bg_override != "":
		_bg_img.texture = _get_tex(bg_override)

	if stage_note != "":
		_stage_label.text = stage_note
		_stage_panel.show()
	else:
		_stage_panel.hide()

	_portrait_sprite.hide()
	_portrait_recap.hide()
	_portrait_solid.hide()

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
		_bg_dim.color = Color(0.05, 0.07, 0.10, 0.24)

	_speaker_label.text = speaker
	_step_label.text = "%d / %d" % [_index + 1, _lines.size()]
	_body_label.text = body_text
	_next_btn.text = "Selesai ✓" if is_last else "Lanjut ▶"

	if hide_portrait or speaker == "Narator":
		return

	var sprite_path: String = GameData.get_character_sprite_path(speaker, expression, loc)
	if sprite_path != "":
		_portrait_sprite.texture = _get_tex(sprite_path)
		_portrait_sprite.show()
	else:
		_portrait_solid.color = GameData.CHARACTER_COLORS.get(speaker, Color("#5b7391"))
		_portrait_solid_label.text = speaker
		_portrait_solid.show()

	if recap_portrait != "":
		_portrait_recap.texture = _get_tex(recap_portrait)
		_portrait_recap.show()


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
		_sfx.play_confirm()
	hide()
	finished.emit()
