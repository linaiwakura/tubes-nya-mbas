class_name InfoModalUI
extends Control

const TASK_INFO_CARD_SCENE = preload("res://scenes/components/task_info_card.tscn")
const UPGRADE_ROW_CARD_SCENE = preload("res://scenes/components/upgrade_row_card.tscn")

var _sfx: Sfx = null
var _primary_cb: Callable = Callable()
var _secondary_cb: Callable = Callable()

@onready var _title_label: Label = $CardPanel/Outer/TitleLabel
@onready var _body_vbox: VBoxContainer = $CardPanel/Outer/BodyScroll/BodyVBox
@onready var _secondary_btn: Button = $CardPanel/Outer/BtnRow/SecondaryBtn
@onready var _primary_btn: Button = $CardPanel/Outer/BtnRow/PrimaryBtn
@onready var _close_btn: Button = $CardPanel/Outer/BtnRow/CloseBtn


func _ready() -> void:
	_secondary_btn.pressed.connect(func() -> void:
		if _sfx != null:
			_sfx.play_click()
		if _secondary_cb.is_valid():
			_secondary_cb.call()
	)
	_primary_btn.pressed.connect(func() -> void:
		if _sfx != null:
			_sfx.play_confirm()
		if _primary_cb.is_valid():
			var cb := _primary_cb
			_primary_cb = Callable()
			hide()
			cb.call()
	)
	_close_btn.pressed.connect(func() -> void:
		if _sfx != null:
			_sfx.play_click()
		hide()
	)
	hide()


func setup_sfx(sfx_node: Sfx) -> void:
	_sfx = sfx_node


func set_title(txt: String) -> void:
	_title_label.text = txt


func clear_body() -> void:
	for child in _body_vbox.get_children():
		child.queue_free()


func add_body_label(txt: String, font_size: int, col: Color) -> void:
	var l := Label.new()
	l.text = txt
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	_body_vbox.add_child(l)


func add_task_card(title_txt: String, title_col: Color, desc_txt: String, note_txt: String) -> void:
	var card: PanelContainer = TASK_INFO_CARD_SCENE.instantiate() as PanelContainer
	_body_vbox.add_child(card)
	var title_lbl: Label = card.get_node("VBox/TitleLabel") as Label
	var desc_lbl: Label = card.get_node("VBox/DescLabel") as Label
	var note_lbl: Label = card.get_node("VBox/NoteLabel") as Label

	title_lbl.text = title_txt
	title_lbl.add_theme_color_override("font_color", title_col)
	if desc_txt != "":
		desc_lbl.text = desc_txt
		desc_lbl.show()
	else:
		desc_lbl.hide()
	if note_txt != "":
		note_lbl.text = note_txt
		note_lbl.show()
	else:
		note_lbl.hide()


func add_upgrade_card(
	title_txt: String,
	desc_txt: String,
	btn_txt: String,
	enabled: bool,
	on_pressed: Callable
) -> void:
	var card: PanelContainer = UPGRADE_ROW_CARD_SCENE.instantiate() as PanelContainer
	_body_vbox.add_child(card)
	(card.get_node("HBox/TextVBox/TitleLabel") as Label).text = title_txt
	(card.get_node("HBox/TextVBox/DescLabel") as Label).text = desc_txt
	var btn: Button = card.get_node("HBox/ActionBtn") as Button
	btn.text = btn_txt
	btn.disabled = not enabled
	btn.pressed.connect(on_pressed)


func configure_buttons(
	show_sec: bool, sec_txt: String, sec_cb: Callable,
	show_pri: bool, pri_txt: String, pri_cb: Callable,
	show_close: bool
) -> void:
	_secondary_btn.visible = show_sec
	_secondary_btn.text = sec_txt
	_secondary_cb = sec_cb
	_primary_btn.visible = show_pri
	_primary_btn.text = pri_txt
	_primary_cb = pri_cb
	_close_btn.visible = show_close
