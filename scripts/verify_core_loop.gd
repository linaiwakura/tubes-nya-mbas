extends SceneTree

# Self-check lengkap di Godot 4.7.2:
# & "D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --script res://scripts/verify_core_loop.gd


func _initialize() -> void:
	_test_modular_assets_and_scenes()
	_test_script_and_temp_assets()
	_test_fixed_schedule_and_tutorial()
	_test_jd_exhaustion_and_pingsan()
	_test_substat_score_table()
	_test_lab_progression_curve()
	_test_chaotic_noise_focus_mitigation()
	_test_skills_and_exact_task_preview()
	_test_full_15_week_story_mode()
	_test_endless_mode_gameover()
	await _test_live_main_scene_and_planner_input()
	print("ALL FULL-GAME & SCENE UI CHECKS PASSED!")
	quit(0)


func _test_modular_assets_and_scenes() -> void:
	for json_path in [
		"res://data/subjects_and_skills.json",
		"res://data/assignments_and_exams.json",
		"res://data/dialogues.json",
	]:
		assert(FileAccess.file_exists(json_path), "JSON data tidak ditemukan: %s" % json_path)
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
		assert(parsed is Dictionary, "JSON data gagal diparse sebagai Dictionary: %s" % json_path)

	assert(load("res://resources/ui_theme.tres") != null, "Theme utama gagal dimuat")
	for style_name in [
		"card_cream", "modal_white", "dialogue_box", "majah_frame",
		"bar_bg", "bar_current", "bar_preview",
		"slot_empty", "slot_class", "slot_commute", "slot_study",
		"slot_task", "slot_rest", "slot_sleep", "slot_selected", "slot_critical",
		"btn_main", "btn_main_hover", "btn_neutral", "btn_neutral_hover",
		"btn_yes", "btn_yes_hover", "btn_no", "btn_no_hover",
	]:
		var sp := "res://resources/styles/%s.tres" % style_name
		assert(load(sp) != null, "StyleBox resource gagal dimuat: %s" % sp)

	var real_assets := [
		"res://assets/backgrounds/bg_kost_phase1.png",
		"res://assets/backgrounds/bg_kost_phase2.png",
		"res://assets/backgrounds/bg_kost_phase3.png",
		"res://assets/backgrounds/bg_class_phase1.png",
		"res://assets/backgrounds/bg_class_phase2.png",
		"res://assets/backgrounds/bg_class_phase3.png",
		"res://assets/backgrounds/bg_lab_phase1.png",
		"res://assets/backgrounds/bg_lab_phase2.png",
		"res://assets/backgrounds/bg_lab_phase3.png",
		"res://assets/backgrounds/bg_kost_blur.png",
		"res://assets/backgrounds/bg_class_blur.png",
		"res://assets/backgrounds/bg_lab_blur.png",
		"res://assets/cutscenes/cutscene_1_0.png",
		"res://assets/cutscenes/cutscene_1_1.png",
		"res://assets/filters/filter1_lighten.png",
		"res://assets/filters/filter3_hard_light.png",
		"res://assets/filters/bg3_overlay.png",
		"res://assets/ui/desk.png",
		"res://assets/ui/planner_desk.png",
		"res://assets/ui/report_book.png",
		"res://assets/ui/phone_bright.png",
		"res://assets/ui/phone_muted.png",
		"res://assets/ui/stats_hud.png",
		"res://assets/ui/sanity_lvl1.png",
		"res://assets/ui/sanity_lvl2.png",
		"res://assets/ui/sanity_lvl3.png",
		"res://assets/ui/buttons/btn_main.png",
		"res://assets/ui/buttons/btn_neutral.png",
		"res://assets/ui/buttons/btn_yes.png",
		"res://assets/ui/buttons/btn_no.png",
		"res://assets/ui/buttons/btn_pause.png",
	]
	for ap in real_assets:
		assert(load(ap) != null, "Aset Drive gagal dimuat: %s" % ap)

	for bk in Sfx.BGM_TRACKS.keys():
		var bp: String = str(Sfx.BGM_TRACKS[bk])
		var bs := load(bp) as AudioStream
		assert(bs != null, "Aset BGM (%s) gagal dimuat: %s" % [bk, bp])
	for sk in Sfx.SFX_STREAMS.keys():
		var sp_sfx: String = str(Sfx.SFX_STREAMS[sk])
		var ss := load(sp_sfx) as AudioStream
		assert(ss != null, "Aset SFX (%s) gagal dimuat: %s" % [sk, sp_sfx])

	for speaker in GameData.CHARACTER_EXPRESSIONS.keys():
		var expr_dict: Dictionary = GameData.CHARACTER_EXPRESSIONS[speaker]
		for expr_key in expr_dict.keys():
			var ep: String = str(expr_dict[expr_key])
			assert(load(ep) != null, "Sprite karakter %s (%s) gagal dimuat: %s" % [speaker, expr_key, ep])

	for old_path in [
		"res://assets/backgrounds/bg_kos.jpeg",
		"res://assets/backgrounds/bg_kelas.png",
		"res://assets/backgrounds/bg_lab.jpg",
		"res://assets/characters/char_majah.jpeg",
		"res://assets/characters/char_pak_renald.png",
	]:
		assert(not FileAccess.file_exists(old_path), "Placeholder lama seharusnya sudah dihapus: %s" % old_path)

	assert(GameData.get_background_path("Kos", 1) == "res://assets/backgrounds/bg_kost_phase1.png")
	assert(GameData.get_background_path("Kos", 2) == "res://assets/backgrounds/bg_kost_phase2.png")
	assert(GameData.get_background_path("Kos", 3) == "res://assets/backgrounds/bg_kost_phase3.png")
	assert(GameData.get_background_path("Kos", 1, true) == "res://assets/backgrounds/bg_kost_blur.png")
	assert(GameData.get_visual_condition_level(76.0, 1, 0) == 1, "Stamina 76 & Waras harus selalu memakai Phase 1 terang")
	assert(GameData.get_visual_condition_level(0.0, 3, 8) == 3, "Pingsan/Kena Mental harus memakai Phase 3")
	assert(GameData.get_majah_room_sprite_path("Kos", 1) == "res://assets/characters/majah/majah_idle_1_home.png")
	assert(GameData.get_majah_room_sprite_path("Laboratorium", 3) == "res://assets/characters/majah/majah_3_lab.png")
	assert(load(GameData.get_character_sprite_path("Kak Nadia", "smirk", "Laboratorium")) != null)

	for ui_scene in [
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/dialogue_overlay.tscn",
		"res://scenes/ui/info_modal.tscn",
		"res://scenes/ui/planner_modal.tscn",
	]:
		var ps := load(ui_scene) as PackedScene
		assert(ps != null, "UI screen scene gagal dimuat: %s" % ui_scene)

	for comp_scene in [
		"res://scenes/components/schedule_cell.tscn",
		"res://scenes/components/event_pill.tscn",
		"res://scenes/components/planner_action_row.tscn",
		"res://scenes/components/planner_study_row.tscn",
		"res://scenes/components/planner_task_card.tscn",
		"res://scenes/components/planner_skill_card.tscn",
		"res://scenes/components/task_info_card.tscn",
		"res://scenes/components/upgrade_row_card.tscn",
		"res://scenes/components/floating_badge.tscn",
	]:
		var cs := load(comp_scene) as PackedScene
		assert(cs != null, "Component scene gagal dimuat: %s" % comp_scene)

	for k in GameData.SCENE_BACKGROUNDS.keys():
		assert("drive-download-" not in str(GameData.SCENE_BACKGROUNDS[k]), "Masih ada path lama di SCENE_BACKGROUNDS")
	for k in GameData.CHARACTER_SPRITES.keys():
		assert("drive-download-" not in str(GameData.CHARACTER_SPRITES[k]), "Masih ada path lama di CHARACTER_SPRITES")


func _test_script_and_temp_assets() -> void:
	for k in GameData.SCENE_BACKGROUNDS.keys():
		var path: String = str(GameData.SCENE_BACKGROUNDS[k])
		assert(load(path) != null, "Aset scene latar harus termuat: %s" % path)
	for k in GameData.CHARACTER_SPRITES.keys():
		var path: String = str(GameData.CHARACTER_SPRITES[k])
		assert(load(path) != null, "Aset sprite karakter harus termuat: %s" % path)

	var exams: Array[Dictionary] = GameData.get_exams_catalog()
	assert(exams.size() == 16, "Harus ada 16 ujian/kuis di katalog")
	for ex in exams:
		assert(str(ex.get("description", "")) != "", "Ujian %s harus punya description" % str(ex["id"]))
		assert(str(ex.get("note", "")) != "", "Ujian %s harus punya Catatan Majah" % str(ex["id"]))

	var intro: Array[Dictionary] = GameData.get_tutorial_intro_dialogue()
	var has_title := false
	for line in intro:
		if str(line.get("scene_mode", "")) == "title":
			has_title = true
	assert(has_title, "Intro tutorial harus menampilkan title card TUBES")
	assert(GameData.get_tutorial_planner_steps().size() == 6, "Panduan Planner Minggu 0 harus punya 6 langkah statis (+ Langkah 6 dinamis)")

	var final_lines: Array[Dictionary] = GameData.get_final_dialogue_and_credits(3.8)
	var credit_count := 0
	for fl in final_lines:
		if str(fl.get("scene_mode", "")) == "credit":
			credit_count += 1
	assert(credit_count >= 6, "Credit Roll harus punya minimal 6 slide puisi & Thanks To, dapat %d" % credit_count)


func _test_fixed_schedule_and_tutorial() -> void:
	var tut := GameState.new(false)
	tut.start_new_run(GameData.GameMode.STORY, true)
	assert(tut.week == 0, "Tutorial harus mulai di Minggu 0")
	assert(tut.get_active_tasks().size() == 3, "Minggu 0 harus punya 3 Tugas Tutorial")

	var st := GameState.new(false)
	assert(not st.is_slot_editable(1, 8), "Senin 08:00 MTK harus terkunci")
	assert(not st.is_slot_editable(1, 7), "Senin 07:00 Berangkat harus terkunci")
	assert(st.is_slot_editable(1, 12), "Senin 12:00 jeda harus bisa diedit")
	assert(st.schedule[4][9]["subject"] == "lab_fisika", "Minggu ganjil harus Lab Fisika")
	assert(GameData.build_empty_week_schedule(2)[4][9]["subject"] == "lab_kimia", "Minggu genap harus Lab Kimia")

	st.auto_fill_night_sleep()
	st.auto_fill_class_breaks()
	assert(int(st.schedule[1][23]["type"]) == GameData.SlotType.SLEEP)
	assert(int(st.schedule[1][12]["type"]) == GameData.SlotType.REST)
	assert(int(st.schedule[1][8]["type"]) == GameData.SlotType.CLASS, "Auto-fill tidak boleh menimpa jam kuliah")


func _test_jd_exhaustion_and_pingsan() -> void:
	var st := GameState.new(false)
	st.chaotic_Noise_enabled = false
	for h in range(12):
		assert(st.set_slot(0, h, GameData.make_slot(GameData.SlotType.STUDY, "", "IQ", "", "Belajar IQ")))

	# Verifikasi tiap baris JD 1..12 sesuai Tabel Tab 2 (Logika Perhitungan)
	var expected := [
		[1, 90.0, 95.0, 95.0, 18.0, 18.0, 1.0],
		[2, 80.0, 90.0, 90.0, 18.0, 36.0, 2.0],
		[3, 70.0, 85.0, 85.0, 18.0, 54.0, 3.0],
		[4, 60.0, 80.0, 80.0, 18.0, 72.0, 4.0],
		[5, 50.0, 75.0, 75.0, 15.0, 87.0, 5.0],
		[6, 40.0, 70.0, 70.0, 15.0, 102.0, 6.0],
		[7, 30.0, 65.0, 65.0, 15.0, 117.0, 7.0],
		[8, 20.0, 60.0, 60.0, 15.0, 132.0, 8.0],
		[9, 10.0, 55.0, 50.0, 8.0, 140.0, 8.5],
		[10, 0.0, 50.0, 40.0, 8.0, 148.0, 9.0],
		[11, 0.0, 25.0, 0.0, 5.0, 153.0, 9.1],
		[12, 0.0, 0.0, 0.0, 5.0, 158.0, 9.2],
	]
	var fainted_at := -1
	for h in range(12):
		var res: Dictionary = st.step_hour(0, h)
		var exp_row: Array = expected[h]
		assert(is_equal_approx(st.energy, float(exp_row[1])), "JD %d Energy salah: %.1f" % [h + 1, st.energy])
		assert(is_equal_approx(st.sanity, float(exp_row[2])), "JD %d Sanity salah: %.1f" % [h + 1, st.sanity])
		assert(is_equal_approx(st.focus, float(exp_row[3])), "JD %d Focus salah: %.1f" % [h + 1, st.focus])
		assert(is_equal_approx(float(res["d_xp"]), float(exp_row[4])), "JD %d d_xp salah: %.1f" % [h + 1, float(res["d_xp"])])
		assert(is_equal_approx(st.xp, float(exp_row[5])), "JD %d Total XP salah: %.1f" % [h + 1, st.xp])
		assert(is_equal_approx(float(st.substats["IQ"]), float(exp_row[6])), "JD %d IQ salah: %.2f" % [h + 1, float(st.substats["IQ"])])
		if bool(res["fainted"]):
			fainted_at = h + 1
	assert(fainted_at == 12, "Harus Pingsan tepat pada JD 12, dapat: %d" % fainted_at)
	assert(st.faint_hours == 8, "Durasi Pingsan harus 8 jam")

	# Verifikasi Pingsan pada jam kuliah biasa (Senin 08:00-09:00 MTK) otomatis skip & mencatat nilai 0 sekali per sesi
	var st_skip := GameState.new(false)
	st_skip.chaotic_Noise_enabled = false
	st_skip.faint_hours = 4
	st_skip.step_hour(1, 8)
	st_skip.step_hour(1, 9)
	assert(st_skip.class_skip_records.size() == 1, "Skip kelas MTK 2 jam harus dicatat 1 sesi, dapat %d" % st_skip.class_skip_records.size())
	var mtk_grade := st_skip.calculate_subject_grade("mtk")
	assert(bool(mtk_grade["has_grade"]) and is_zero_approx(float(mtk_grade["score"])), "Skip kelas karena pingsan harus memberi nilai otomatis 0")


func _test_substat_score_table() -> void:
	var st := GameState.new(false)
	var rows := [
		[0.0, 65, 55, 45],
		[10.0, 70, 59, 49],
		[20.0, 75, 64, 52],
		[30.0, 81, 68, 56],
		[40.0, 86, 73, 59],
		[50.0, 91, 77, 63],
		[60.0, 96, 81, 67],
		[70.0, 100, 86, 70],
		[80.0, 100, 90, 74],
		[90.0, 100, 95, 77],
		[100.0, 100, 99, 81],
	]
	for r in rows:
		var sv: float = float(r[0])
		assert(int(st._compute_score(65.0, sv, false, 1, false, false)) == int(r[1]))
		assert(int(st._compute_score(55.0, sv, false, 1, true, true)) == int(r[2]))
		assert(int(st._compute_score(45.0, sv, false, 1, true, true)) == int(r[3]))

	# Verifikasi di Minggu 8 (UTS) & Minggu 15 (UAS), nilai ujian tetap presisi sesuai tabel Doc 2
	st.week = 8
	assert(int(st._compute_score(55.0, 50.0, false, 1, true, true)) == 77, "UTS M-8 Sub-Stat 50 harus 77")
	st.week = 15
	assert(int(st._compute_score(45.0, 100.0, false, 1, true, true)) == 81, "UAS M-15 Sub-Stat 100 harus 81")
	assert(int(st._compute_score(65.0, 50.0, false, 1, false, false)) == 81, "Tugas M-15 kena debuff -15%%: 65*(1+0.40-0.15)=81")

	# Verifikasi preview dinamis kondisi (Gambar 2 & Gambar 3)
	var p_low := st.get_action_stat_preview_at(GameData.SlotType.STUDY, 5.0, 50.0, 50.0)
	assert(int(p_low["energy"]) == -10 and int(p_low["sanity"]) == -25 and int(p_low["focus"]) == -30)
	var sp_dist := st.get_study_preview_at("IQ", 50.0, 50.0)
	assert(is_equal_approx(float(sp_dist["xp"]), 8.0) and is_equal_approx(float(sp_dist["sub_gain"]), 0.5))


func _test_lab_progression_curve() -> void:
	# Verifikasi catatan Doc 2: 15 minggu praktikum (3 jam/minggu = +4/minggu) + 8 laprak (~4 jam/laprak = 32 JD? 20 poin / 5 = 4 JD * 2 = +8/laprak -> 64, atau ~16-20 JD) + limpahan IQ tembus 85-100 di M14-15, tidak prematur mentok di M7!
	var st := GameState.new(false)
	st.chaotic_Noise_enabled = false
	for _w in range(7):
		st.auto_fill_night_sleep()
		st.auto_fill_class_breaks()
		for d in range(7):
			for h in range(24):
				st.step_hour(d, h)
		st.finish_week()
	assert(float(st.substats["LAB"]) < 60.0, "Sub-Stat Lab tidak boleh mentok 100 di Minggu 7 (dapat %.1f)" % float(st.substats["LAB"]))


func _test_chaotic_noise_focus_mitigation() -> void:
	var high_f := GameState.new(false)
	high_f.focus = 100.0
	high_f.sanity = 100.0
	var low_f := GameState.new(false)
	low_f.focus = 10.0
	low_f.sanity = 100.0

	# Cari seed yang memicu event negatif
	for s in range(1, 500):
		high_f.rng_seed = s
		high_f.sanity = 100.0
		high_f.focus = 100.0
		var msg_hi := high_f._maybe_trigger_chaotic_noise(2)
		if msg_hi != "" and high_f.sanity < 100.0:
			low_f.rng_seed = s
			low_f.sanity = 100.0
			low_f.focus = 10.0
			low_f._maybe_trigger_chaotic_noise(2)
			assert(high_f.sanity >= low_f.sanity, "Fokus tinggi harus meredam dampak negatif Chaotic Noise")
			break


func _test_skills_and_exact_task_preview() -> void:
	var st := GameState.new(false)
	st.xp = 650.0
	assert(st.upgrade_skill("akademik") and st.upgrade_skill("akademik"))
	assert(int(st._compute_score(55.0, 50.0, false, 1, true)) == 82)

	var active := st.get_active_tasks()
	var tid: String = str(active[0]["id"])
	var cells: Array[Vector2i] = [Vector2i(0, 10), Vector2i(0, 11), Vector2i(0, 12), Vector2i(0, 13)]
	var pct := st.predict_task_with_extra_slots(cells, tid)
	assert(is_equal_approx(pct, 100.0), "4 jam x 5 poin pada tugas Ringan (20 poin) harus prediksi 100%%, dapat %.1f" % pct)
	assert(is_zero_approx(float(st.get_task_by_id(tid)["progress"])), "Preview tidak boleh memutasi tugas asli")


func _test_full_15_week_story_mode() -> void:
	var st := GameState.new(false)
	st.chaotic_Noise_enabled = false
	var last_summary: Dictionary = {}
	for _w in range(GameData.TOTAL_WEEKS):
		st.auto_fill_night_sleep()
		st.auto_fill_class_breaks()
		var active: Array[Dictionary] = st.get_active_tasks()
		var t_idx := 0
		for d in range(GameData.DAYS.size()):
			for h in [18, 19, 20, 21]:
				if not st.is_slot_editable(d, h):
					continue
				if t_idx < active.size():
					var t: Dictionary = active[t_idx]
					var subj: String = str(t["subject"])
					var st_key: String = str(GameData.SUBJECTS[subj]["substat"])
					st.set_slot(d, h, GameData.make_slot(GameData.SlotType.TASK, subj, st_key, str(t["id"]), "Nugas"))
					if h == 21:
						t_idx += 1
				else:
					var pick_st: String = ["IQ", "EQ", "SQ"][d % 3]
					st.set_slot(d, h, GameData.make_slot(GameData.SlotType.STUDY, "", pick_st, "", "Belajar " + pick_st))

		for d in range(GameData.DAYS.size()):
			for h in range(GameData.HOURS_PER_DAY):
				st.step_hour(d, h)
		last_summary = st.finish_week()
		for b in ["stamina", "mindfulness", "deep_work", "akademik"]:
			if st.can_upgrade_skill(b):
				st.upgrade_skill(b)

	assert(bool(last_summary["is_finished"]), "Story Mode harus tamat di akhir Minggu 15")
	assert(st.calculate_ipk() >= 2.5, "Jadwal teratur harus menghasilkan IPK layak, dapat %.2f" % st.calculate_ipk())
	assert(st.has_seen_week(8) and st.has_seen_week(15), "Catatan Semester Lalu harus merekam minggu yang dilewati")


func _test_endless_mode_gameover() -> void:
	var st := GameState.new(false)
	st.start_new_run(GameData.GameMode.ENDLESS, false)
	st.chaotic_Noise_enabled = false
	var guard := 0
	var summary: Dictionary = {}
	while guard < 25:
		guard += 1
		st.auto_fill_night_sleep()
		# Sengaja tidak mengerjakan tugas agar gagal >= 5 tugas
		for d in range(GameData.DAYS.size()):
			for h in range(GameData.HOURS_PER_DAY):
				st.step_hour(d, h)
		summary = st.finish_week()
		if bool(summary["is_finished"]):
			break
	assert(bool(summary.get("is_endless_over", false)), "Endless Mode harus Game Over saat gagal >= 5 tugas")
	assert(st.get_failed_task_count() >= GameData.ENDLESS_MAX_FAILED)


func _test_live_main_scene_and_planner_input() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	assert(packed != null, "main.tscn harus berhasil dimuat")
	var main_node: Control = packed.instantiate() as Control
	root.add_child(main_node)
	await process_frame
	await process_frame

	assert(main_node._main_menu.visible, "Main Menu harus tampil saat game pertama dibuka")
	assert(main_node._sfx.get_current_bgm() == "chill", "Main Menu harus memutar BGM chill")

	# 1. Uji alur Minggu 0 Tutorial + Cutscene & Potret Kiri/Kanan + Rekap Nilai Animasi + Panduan Pak Renald
	main_node._begin_game(GameData.GameMode.STORY, true)
	await process_frame
	assert(main_node._dialogue_overlay.visible, "Intro Tutorial harus memutar dialog scene Kos/Kelas")
	assert(main_node._sfx.get_current_bgm() == "cutscene", "Cutscene/Dialog intro harus memutar BGM cutscene")
	assert(main_node._dialogue_overlay._bg_img.texture != null, "Cutscene 1.0 harus memuat texture")
	assert(not main_node._dialogue_overlay._portrait_left.visible and not main_node._dialogue_overlay._portrait_right.visible, "Cutscene penuh tidak boleh menampilkan portrait overlay")
	for _i in range(4):
		main_node._dialogue_overlay._advance()
	await process_frame
	assert(main_node._dialogue_overlay._portrait_left.visible and main_node._dialogue_overlay._portrait_right.visible, "Percakapan Kelas harus menampilkan Pak Renald (kiri) dan Majah (kanan)")
	main_node._dialogue_overlay._finish_now()
	await process_frame
	await process_frame

	# Pastikan kondisi stamina aman di Minggu 14 tetap memakai bg_kost_phase1 terang & BGM tense (fase akhir aman) -> lab -> panic
	main_node._state.week = 1
	main_node._state.energy = 100.0
	main_node._state.sanity = 100.0
	main_node._state.faint_hours = 0
	main_node._current_location = "Kos"
	main_node._refresh_all_ui()
	assert(main_node._sfx.get_current_bgm() == "chill", "Minggu 1 kondisi aman di Kos harus memutar BGM chill")

	main_node._state.week = 14
	main_node._state.energy = 76.0
	main_node._state.sanity = 100.0
	main_node._state.faint_hours = 0
	main_node._current_location = "Kos"
	main_node._refresh_all_ui()
	assert(main_node.room_bg_img.texture.resource_path == "res://assets/backgrounds/bg_kost_phase1.png", "Bug latar Minggu 14 kondisi aman harus menampilkan phase1 terang")
	assert(main_node._sfx.get_current_bgm() == "tense", "Minggu 14 kondisi aman harus memutar BGM tense")

	main_node._state.sanity = 25.0
	main_node._refresh_all_ui()
	assert(main_node._sfx.get_current_bgm() == "panic", "Saat Kena Mental harus memutar BGM panic")

	main_node._current_location = "Laboratorium"
	main_node._refresh_all_ui()
	assert(main_node._sfx.get_current_bgm() == "lab", "Di Laboratorium harus memutar BGM lab")

	main_node._state.sanity = 100.0
	main_node._current_location = "Kos"
	main_node._state.week = 0
	main_node._refresh_all_ui()

	# Pastikan dialog tutorial_lab memunculkan Kak Nadia (kiri) & Majah (kanan)
	main_node._dialogue_overlay.play_dialogue(GameData.get_tutorial_lab_dialogue())
	await process_frame
	assert(main_node._dialogue_overlay.visible and main_node._dialogue_overlay._portrait_left.visible and main_node._dialogue_overlay._portrait_right.visible, "Tutorial Lab harus tampil kiri (Kak Nadia) dan kanan (Majah)")
	assert(main_node._sfx.get_current_bgm() == "lab", "Dialog tutorial_lab harus memutar BGM lab")
	main_node._dialogue_overlay._finish_now()
	await process_frame
	await process_frame

	# Uji storyboard Rekap Nilai (Frame 1 Tabel Rapor -> Frame 2 Bulatan Majah -> Frame 3 Bulatan Pak Renald)
	var test_rdata: Dictionary = main_node._build_report_card_data("Rekap Nilai Akhir Semester (UAS)", "IPK Akhir: 3.75", 3.75)
	var seq_report: Array[Dictionary] = [{
		"speaker": "Rekap Nilai", "location": "Kelas", "scene_mode": "report_card",
		"hide_portrait": true, "report_data": test_rdata,
		"text": "Rekap nilai keluar.",
	}]
	for rl in GameData.get_final_dialogue_and_credits(3.75):
		if str(rl.get("scene_mode", "")) == "report_react":
			var copy_l: Dictionary = rl.duplicate(true)
			copy_l["report_data"] = test_rdata
			seq_report.append(copy_l)
	main_node._dialogue_overlay.play_dialogue(seq_report)
	await process_frame
	assert(main_node._dialogue_overlay._report_layer.visible, "Frame 1 Rekap Nilai harus menampilkan ReportRecapLayer")
	assert(main_node._dialogue_overlay._report_rows.get_child_count() >= 10, "Tabel rapor harus memuat header + 9 mata kuliah")
	assert(not main_node._dialogue_overlay._portrait_circle.visible, "Frame 1 tidak menampilkan lingkaran ekspresi")
	assert(not main_node._dialogue_overlay._portrait_left.visible and not main_node._dialogue_overlay._portrait_right.visible, "Rekap Nilai tidak boleh menumpuk karakter penuh")

	main_node._dialogue_overlay._advance()
	await process_frame
	assert(main_node._dialogue_overlay._portrait_circle.visible and main_node._dialogue_overlay._portrait_circle.texture != null, "Frame 2 harus menampilkan lingkaran ekspresi Majah")
	assert(not main_node._dialogue_overlay._portrait_left.visible and not main_node._dialogue_overlay._portrait_right.visible)

	main_node._dialogue_overlay._advance()
	await process_frame
	assert(main_node._dialogue_overlay._portrait_circle.visible and main_node._dialogue_overlay._portrait_circle.texture != null, "Frame 3 harus menampilkan lingkaran ekspresi Pak Renald")
	assert(not main_node._dialogue_overlay._portrait_left.visible and not main_node._dialogue_overlay._portrait_right.visible)
	main_node._dialogue_overlay._finish_now()
	await process_frame
	await process_frame

	var planner: PlannerModal = main_node._planner_modal
	assert(planner.visible, "Planner harus terbuka setelah dialog intro Tutorial")
	assert(planner._tut_banner.visible, "Panel panduan 7 langkah Pak Renald harus tampil di Minggu 0")
	assert(planner._save_btn.text == "Kunci Jadwal", "Tombol konfirmasi jadwal harus bernama 'Kunci Jadwal'")
	assert(planner._save_btn.disabled, "Tombol 'Kunci Jadwal' di M0 harus redup/nonaktif s/d 3 tugas tutorial 100%")

	main_node._state.auto_fill_night_sleep()
	main_node._state.auto_fill_class_breaks()
	var tut_tasks: Array[Dictionary] = main_node._state.get_active_tasks()
	var day_picks := [0, 4, 5] # Minggu, Jumat, Sabtu
	for ti in range(tut_tasks.size()):
		var tt: Dictionary = tut_tasks[ti]
		var subj_id: String = str(tt["subject"])
		var st_key: String = str(GameData.SUBJECTS[subj_id]["substat"])
		var d_pick: int = int(day_picks[ti])
		for hh in range(14, 20): # 6 jam x 5 poin = 30 poin (100%)
			main_node._state.set_slot(d_pick, hh, GameData.make_slot(GameData.SlotType.TASK, subj_id, st_key, str(tt["id"]), "Nugas"))
	planner._recompute_and_refresh()
	assert(not planner._save_btn.disabled, "Tombol 'Kunci Jadwal' harus aktif setelah ke-3 Tugas Tutorial diprediksi 100%")
	assert(planner._tut_step == 5, "Panduan harus otomatis maju ke Langkah 7 (Kunci Jadwal) saat 3 tugas siap")

	# 2. Mulai Story Mode langsung Minggu 1 & uji interaksi tabel + Pop-up Gambar 2-5
	main_node._begin_game(GameData.GameMode.STORY, false)
	await process_frame
	await process_frame

	assert(planner.visible, "Planner harus terbuka di awal Minggu 1")
	assert(not planner._tut_banner.visible, "Panel panduan tutorial harus tersembunyi di Minggu 1")
	assert(not planner._save_btn.disabled, "Tombol 'Kunci Jadwal' di Minggu 1 harus selalu dapat diklik")
	assert(planner.size.x >= 1000.0 and planner.size.y >= 600.0, "Planner harus berukuran layar penuh, dapat: %s" % str(planner.size))

	# Simulasikan klik kiri tekan -> seret 3 jam -> lepas pada Minggu 18:00..20:00
	var p18: Control = planner._cells[Vector2i(0, 18)]["panel"]
	var p20: Control = planner._cells[Vector2i(0, 20)]["panel"]
	assert(p18.size.x > 40.0 and p18.size.y >= 30.0, "Sel jadwal harus punya ukuran nyata, dapat: %s" % str(p18.size))

	var ev_press := InputEventMouseButton.new()
	ev_press.button_index = MOUSE_BUTTON_LEFT
	ev_press.pressed = true
	ev_press.position = Vector2(10, 10)
	planner._on_cell_gui_input(ev_press, Vector2i(0, 18))
	assert(planner._is_dragging and planner._selected_cells.size() == 1)

	var ev_drag := InputEventMouseMotion.new()
	ev_drag.position = (p20.position - p18.position) + Vector2(10, 10)
	planner._on_cell_gui_input(ev_drag, Vector2i(0, 18))
	assert(planner._selected_cells.size() == 3, "Seret Minggu 18..20 harus memilih 3 jam, dapat %d" % planner._selected_cells.size())

	var ev_rel := InputEventMouseButton.new()
	ev_rel.button_index = MOUSE_BUTTON_LEFT
	ev_rel.pressed = false
	ev_rel.position = ev_drag.position
	planner._on_cell_gui_input(ev_rel, Vector2i(0, 18))
	assert(planner._action_popup.visible, "Lepas klik harus membuka pop-up 'Kamu mau ngapain?'")

	assert(planner._action_popup.get_node_or_null("VBox/Footer/ConfirmBtn") == null, "ActionPopup tidak boleh memiliki tombol ConfirmBtn")
	assert(planner._sub_popup.get_node_or_null("VBox/Footer/ConfirmBtn") == null, "SubPopup tidak boleh memiliki tombol ConfirmBtn")

	# Klik 1x langsung tombol Tidur pada ActionPopup (tanpa ConfirmBtn)
	var rows_box: VBoxContainer = planner._action_popup.get_node("VBox/RowsBox") as VBoxContainer
	assert(rows_box.get_child_count() == 4, "ActionPopup harus punya 4 baris aksi")
	var sleep_btn: Button = rows_box.get_child(3).get_node("PickBtn") as Button
	sleep_btn.pressed.emit()
	assert(not planner._action_popup.visible, "Klik 1x Tidur harus langsung menerapkan dan menutup ActionPopup")
	assert(int(main_node._state.schedule[0][18]["type"]) == GameData.SlotType.SLEEP)
	assert(int(main_node._state.schedule[0][19]["type"]) == GameData.SlotType.SLEEP)
	assert(int(main_node._state.schedule[0][20]["type"]) == GameData.SlotType.SLEEP)

	# Uji alur 1-klik Belajar ('Belajar apa?') dan 'Nugas apa?', serta panel Upgrade Skill
	planner._selected_cells = [Vector2i(0, 10), Vector2i(0, 11)]
	planner._open_action_popup()
	var study_btn: Button = rows_box.get_child(0).get_node("PickBtn") as Button
	study_btn.pressed.emit()
	assert(planner._sub_popup.visible and planner._sub_list.get_child_count() == 3, "Klik 1x Belajar harus langsung buka Pop-up 'Belajar apa?' dengan 3 opsi")
	var iq_btn: Button = planner._sub_list.get_child(0) as Button
	iq_btn.pressed.emit()
	assert(not planner._sub_popup.visible, "Klik 1x IQ harus langsung menerapkan dan menutup SubPopup")
	assert(int(main_node._state.schedule[0][10]["type"]) == GameData.SlotType.STUDY)

	planner._selected_cells = [Vector2i(0, 14)]
	planner._open_task_picker()
	assert(planner._sub_popup.visible and planner._sub_list.get_child_count() > 0, "Pop-up Nugas apa? harus menampilkan kartu tugas")
	planner._close_all_popups()

	main_node._state.xp = 200.0
	planner._recompute_and_refresh()
	assert(planner._skill_toggle_btn.text == "● ▲", "Tombol ▲ harus menyala hijau saat XP cukup")
	planner._toggle_skill_popup()
	assert(planner._skill_popup.visible and planner._skill_list.get_child_count() == 4, "Panel Upgrade Skill harus punya 4 cabang")
	planner._close_all_popups()

	main_node.queue_free()
	await process_frame
