class_name MainMenuUI
extends Control

signal play_requested(mode_choice: int, with_tutorial: bool)
signal shop_requested
signal notes_requested
signal volume_changed(val: float)

@onready var _records_label: Label = $MenuCard/VBox/RecordsLabel
@onready var _coins_label: Label = $MenuCard/VBox/CoinsLabel
@onready var _btn_tut: Button = $MenuCard/VBox/BtnTutorial
@onready var _btn_story: Button = $MenuCard/VBox/BtnStory
@onready var _btn_endless: Button = $MenuCard/VBox/BtnEndless
@onready var _btn_shop: Button = $MenuCard/VBox/MetaRow/BtnShop
@onready var _btn_notes: Button = $MenuCard/VBox/MetaRow/BtnNotes
@onready var _vol_label: Label = $MenuCard/VBox/VolRow/VolLabel
@onready var _vol_slider: HSlider = $MenuCard/VBox/VolRow/VolSlider


func _ready() -> void:
	_btn_tut.pressed.connect(func() -> void: play_requested.emit(GameData.GameMode.STORY, true))
	_btn_story.pressed.connect(func() -> void: play_requested.emit(GameData.GameMode.STORY, false))
	_btn_endless.pressed.connect(func() -> void: play_requested.emit(GameData.GameMode.ENDLESS, false))
	_btn_shop.pressed.connect(func() -> void: shop_requested.emit())
	_btn_notes.pressed.connect(func() -> void: notes_requested.emit())
	_vol_slider.value_changed.connect(func(val: float) -> void:
		_vol_label.text = "Volume Suara : %d%%" % int(roundf(val))
		volume_changed.emit(val)
	)


func refresh_stats(meta: Dictionary) -> void:
	var best_ipk: float = float(meta.get("best_ipk", 0.0))
	var best_end: int = int(meta.get("best_endless_weeks", 0))
	var runs: int = int(meta.get("runs_played", 0))
	var coins: int = int(meta.get("coins", 0))
	_records_label.text = "Rekor Story IPK: %.2f   |   Rekor Endless: %d Minggu   |   Total Run: %d" % [
		best_ipk, best_end, runs
	]
	_coins_label.text = "Koin Semester Tersedia: %d Koin" % coins
