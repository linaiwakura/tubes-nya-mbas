class_name GameState
extends RefCounted

const META_SAVE_PATH := "user://tubes_meta.json"

var mode: int = GameData.GameMode.STORY
var week: int = 1
var energy: float = 100.0
var sanity: float = 100.0
var focus: float = 100.0
var xp: float = 0.0

var substats: Dictionary = {
	"IQ": 0.0,
	"EQ": 0.0,
	"SQ": 0.0,
	"LAB": 0.0,
}

var skills: Dictionary = {
	"stamina": 0,
	"mindfulness": 0,
	"deep_work": 0,
	"akademik": 0,
}

var faint_hours: int = 0
var tasks: Array[Dictionary] = []
var exam_records: Array[Dictionary] = []
var class_skip_records: Array[Dictionary] = []
var _penalized_class_sessions: Dictionary = {}
var schedule: Array = []
var week_log: Array[String] = []
var chaotic_Noise_enabled: bool = true
var rng_seed: int = 1515

# Meta-progresi antar-run (Koin Semester & "Catatan Semester Lalu" dari Doc 1)
var meta: Dictionary = {
	"coins": 0,
	"runs_played": 0,
	"best_ipk": 0.0,
	"best_endless_weeks": 0,
	"seen_weeks": [], # Minggu yang pernah dilewati untuk buka bocoran di Catatan Semester Lalu
	"upgrades": {
		"bekal_xp": 0,
		"mental_baja": 0,
		"fokus_tenang": 0,
	},
}


func _init(load_disk_meta: bool = true) -> void:
	if load_disk_meta:
		load_meta()
	start_new_run(GameData.GameMode.STORY, false)


func start_new_run(run_mode: int = GameData.GameMode.STORY, start_with_tutorial: bool = false) -> void:
	mode = run_mode
	week = 0 if (run_mode == GameData.GameMode.STORY and start_with_tutorial) else 1
	energy = 100.0
	sanity = 100.0
	focus = 100.0

	var upg: Dictionary = meta["upgrades"]
	var start_xp: float = float(int(upg.get("bekal_xp", 0))) * 75.0
	var start_sub: float = float(int(upg.get("mental_baja", 0))) * 4.0
	xp = start_xp
	substats = {
		"IQ": start_sub,
		"EQ": start_sub,
		"SQ": start_sub,
		"LAB": start_sub,
	}
	skills = {"stamina": 0, "mindfulness": 0, "deep_work": 0, "akademik": 0}
	faint_hours = 0
	tasks.clear()
	exam_records.clear()
	class_skip_records.clear()
	_penalized_class_sessions.clear()
	week_log.clear()
	_spawn_tasks_for_week(week)
	schedule = GameData.build_empty_week_schedule(week)


func reset() -> void:
	start_new_run(mode, false)


func clone() -> GameState:
	var copy := GameState.new(false)
	copy.mode = mode
	copy.week = week
	copy.energy = energy
	copy.sanity = sanity
	copy.focus = focus
	copy.xp = xp
	copy.substats = substats.duplicate(true)
	copy.skills = skills.duplicate(true)
	copy.faint_hours = faint_hours
	copy.chaotic_Noise_enabled = false # Prediksi jadwal bersifat deterministik tanpa RNG
	copy.rng_seed = rng_seed
	copy.meta = meta.duplicate(true)
	copy.tasks.clear()
	for t in tasks:
		copy.tasks.append(t.duplicate(true))
	copy.exam_records.clear()
	for e in exam_records:
		copy.exam_records.append(e.duplicate(true))
	copy.class_skip_records.clear()
	for c in class_skip_records:
		copy.class_skip_records.append(c.duplicate(true))
	copy._penalized_class_sessions = _penalized_class_sessions.duplicate(true)
	copy.schedule = schedule.duplicate(true)
	copy.week_log.assign(week_log)
	return copy


# ==============================================================================
# META-PROGRESI & CATATAN SEMESTER LALU (user://tubes_meta.json)
# ==============================================================================
func load_meta() -> void:
	if not FileAccess.file_exists(META_SAVE_PATH):
		return
	var f := FileAccess.open(META_SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		var d: Dictionary = parsed
		meta["coins"] = int(d.get("coins", 0))
		meta["runs_played"] = int(d.get("runs_played", 0))
		meta["best_ipk"] = float(d.get("best_ipk", 0.0))
		meta["best_endless_weeks"] = int(d.get("best_endless_weeks", 0))
		if d.has("seen_weeks") and typeof(d["seen_weeks"]) == TYPE_ARRAY:
			var sw: Array = []
			for w in d["seen_weeks"]:
				sw.append(int(w))
			meta["seen_weeks"] = sw
		if d.has("upgrades") and typeof(d["upgrades"]) == TYPE_DICTIONARY:
			for k in meta["upgrades"].keys():
				meta["upgrades"][k] = int(d["upgrades"].get(k, 0))


func save_meta() -> void:
	var f := FileAccess.open(META_SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(meta, "\t"))


func get_meta_upgrade_cost(key: String) -> int:
	var cfg: Dictionary = GameData.META_UPGRADES[key]
	var lvl: int = int(meta["upgrades"].get(key, 0))
	if lvl >= int(cfg["max_level"]):
		return -1
	return int(cfg["base_cost"]) * (lvl + 1)


func can_buy_meta_upgrade(key: String) -> bool:
	var cost := get_meta_upgrade_cost(key)
	return cost > 0 and int(meta["coins"]) >= cost


func buy_meta_upgrade(key: String) -> bool:
	if not can_buy_meta_upgrade(key):
		return false
	var cost := get_meta_upgrade_cost(key)
	meta["coins"] = int(meta["coins"]) - cost
	meta["upgrades"][key] = int(meta["upgrades"].get(key, 0)) + 1
	save_meta()
	return true


func mark_week_seen(w: int) -> void:
	if w <= 0:
		return
	var sw: Array = meta["seen_weeks"]
	if not sw.has(w):
		sw.append(w)
		sw.sort()


func has_seen_week(w: int) -> bool:
	var sw: Array = meta["seen_weeks"]
	return sw.has(w)


func award_end_of_run_coins(weeks_survived: int, ipk_val: float) -> int:
	var earned := maxi(1, int(floor(float(get_completed_task_count()) / 4.0)) + int(floor(ipk_val)))
	if mode == GameData.GameMode.ENDLESS:
		earned = maxi(1, int(floor(float(weeks_survived) / 2.0)))
		if weeks_survived > int(meta["best_endless_weeks"]):
			meta["best_endless_weeks"] = weeks_survived
	else:
		if ipk_val > float(meta["best_ipk"]):
			meta["best_ipk"] = ipk_val
	meta["coins"] = int(meta["coins"]) + earned
	meta["runs_played"] = int(meta["runs_played"]) + 1
	save_meta()
	return earned


# ==============================================================================
# GETTERS STATUS & FASE
# ==============================================================================
func sanity_level_for(val: float) -> int:
	if val > 60.0:
		return 1
	if val > 40.0:
		return 2
	return 3


func sanity_label_for(val: float) -> String:
	match sanity_level_for(val):
		1:
			return "Waras"
		2:
			return "Lelah"
		_:
			return "Kena Mental"


func focus_level_for(val: float) -> int:
	if val > 60.0:
		return 1
	if val > 40.0:
		return 2
	return 3


func focus_label_for(val: float) -> String:
	match focus_level_for(val):
		1:
			return "Fokus"
		2:
			return "Terdistraksi"
		_:
			return "Gagal Fokus"


func get_sanity_level() -> int:
	return sanity_level_for(sanity)


func get_sanity_label() -> String:
	return sanity_label_for(sanity)


func get_focus_level() -> int:
	return focus_level_for(focus)


func get_focus_label() -> String:
	return focus_label_for(focus)


func get_energy_critical_threshold() -> float:
	return 5.0 if int(skills["stamina"]) >= 3 else 10.0


func get_prima_threshold() -> float:
	return 70.0 if int(skills["deep_work"]) >= 3 else 80.0


func is_prima_at(s_val: float, f_val: float) -> bool:
	var thresh := get_prima_threshold()
	return s_val > thresh and f_val > thresh


func is_prima() -> bool:
	return is_prima_at(sanity, focus)


func get_weekly_debuff() -> float:
	var raw_debuff: float = float(GameData.get_phase_info(week, mode)["debuff"])
	if int(skills["akademik"]) >= 1:
		return maxf(0.0, raw_debuff - 0.05)
	return raw_debuff


func get_active_tasks() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for t in tasks:
		if t["status"] == "active":
			result.append(t)
	return result


func get_completed_task_count() -> int:
	var count := 0
	for t in tasks:
		if t["status"] == "completed":
			count += 1
	return count


func get_failed_task_count() -> int:
	var count := 0
	for t in tasks:
		if t["status"] == "failed":
			count += 1
	return count


func get_task_by_id(task_id: String) -> Dictionary:
	for t in tasks:
		if t["id"] == task_id:
			return t
	return {}


# ==============================================================================
# MANIPULASI JADWAL & HELPER ISI CEPAT
# ==============================================================================
func is_slot_editable(day: int, hour: int) -> bool:
	var slot_type: int = int(schedule[day][hour]["type"])
	return slot_type != GameData.SlotType.CLASS and slot_type != GameData.SlotType.COMMUTE


func set_slot(day: int, hour: int, slot: Dictionary) -> bool:
	if not is_slot_editable(day, hour):
		return false
	schedule[day][hour] = slot.duplicate(true)
	return true


func clear_free_slots() -> void:
	for d in range(GameData.DAYS.size()):
		for h in range(GameData.HOURS_PER_DAY):
			if is_slot_editable(d, h):
				schedule[d][h] = GameData.make_slot()


func auto_fill_night_sleep() -> void:
	# Mengisi slot kosong jam 23:00 dan 00:00-05:00 dengan Tidur (7 jam/hari) tanpa menimpa pilihan yang sudah diisi.
	for d in range(GameData.DAYS.size()):
		for h in [0, 1, 2, 3, 4, 5, 23]:
			if is_slot_editable(d, h) and int(schedule[d][h]["type"]) == GameData.SlotType.EMPTY:
				schedule[d][h] = GameData.make_slot(GameData.SlotType.SLEEP, "", "", "", "Tidur")


func auto_fill_class_breaks() -> void:
	# Mengisi jeda di antara jam kuliah & sepulang kuliah dengan Istirahat jika masih kosong.
	for d in [1, 2, 3, 4]:
		for h in [12, 13, 16, 17]:
			if is_slot_editable(d, h) and int(schedule[d][h]["type"]) == GameData.SlotType.EMPTY:
				schedule[d][h] = GameData.make_slot(GameData.SlotType.REST, "", "", "", "Istirahat")


# ==============================================================================
# SKILL UPGRADE (DALAM RUN VIA GLOBAL XP)
# ==============================================================================
func get_skill_cost(branch: String) -> int:
	var lvl: int = int(skills[branch])
	var tiers: Array = GameData.SKILLS[branch]["tiers"]
	if lvl >= tiers.size():
		return -1
	return int(tiers[lvl]["cost"])


func can_upgrade_skill(branch: String) -> bool:
	var cost := get_skill_cost(branch)
	return cost > 0 and xp >= float(cost)


func upgrade_skill(branch: String) -> bool:
	if not can_upgrade_skill(branch):
		return false
	xp -= float(get_skill_cost(branch))
	skills[branch] = int(skills[branch]) + 1
	return true


func _compute_jd_drains(slot_type: int, cur_e: float, cur_s: float, cur_f: float) -> Dictionary:
	# Stamina Tier 1: -9 / JD khusus Belajar & Tugas; Kelas tetap -10 / JD sesuai tabel Skill Doc 2.
	var is_self_study_or_task := (slot_type == GameData.SlotType.STUDY or slot_type == GameData.SlotType.TASK)
	var e_drain := 9.0 if (is_self_study_or_task and int(skills["stamina"]) >= 1) else 10.0
	var s_drain := 4.0 if int(skills["mindfulness"]) >= 1 else 5.0
	var f_drain := 5.0

	var low_e := cur_e < get_energy_critical_threshold()
	var s_lvl := sanity_level_for(cur_s)
	var f_lvl := focus_level_for(cur_f)

	if low_e:
		s_drain += 20.0
		f_drain += 20.0

	if s_lvl == 2:
		f_drain += 2.0 if int(skills["mindfulness"]) >= 3 else 5.0
	elif s_lvl == 3:
		var km_base := 14.0 if int(skills["mindfulness"]) >= 1 else 15.0
		s_drain = km_base + (20.0 if low_e else 0.0)
		e_drain += cur_e * 0.20
		f_drain += cur_f * 0.20

	if f_lvl == 3:
		f_drain += 10.0

	return {
		"e_drain": e_drain,
		"s_drain": s_drain,
		"f_drain": f_drain,
	}


func get_action_stat_preview_at(slot_type: int, cur_e: float, cur_s: float, cur_f: float) -> Dictionary:
	match slot_type:
		GameData.SlotType.STUDY, GameData.SlotType.TASK, GameData.SlotType.CLASS:
			var dr := _compute_jd_drains(slot_type, cur_e, cur_s, cur_f)
			return {
				"energy": -roundf(float(dr["e_drain"])),
				"sanity": -roundf(float(dr["s_drain"])),
				"focus": -roundf(float(dr["f_drain"])),
			}
		GameData.SlotType.REST:
			var s_gain := 13.0 if int(skills["mindfulness"]) >= 2 else 10.0
			return {"energy": 2.0, "sanity": s_gain, "focus": 10.0}
		GameData.SlotType.SLEEP:
			var e_gain := 14.0 if int(skills["stamina"]) >= 2 else 12.0
			return {"energy": e_gain, "sanity": 3.0, "focus": 6.0}
		_:
			return {"energy": 0.0, "sanity": 0.0, "focus": 0.0}


func get_action_stat_preview(slot_type: int) -> Dictionary:
	return get_action_stat_preview_at(slot_type, energy, sanity, focus)


func get_study_preview_at(substat_key: String, cur_s: float, cur_f: float) -> Dictionary:
	var f_lvl := focus_level_for(cur_f)
	var base_xp := 15.0
	if f_lvl == 2:
		base_xp = 8.0
	elif f_lvl == 3:
		base_xp = 5.0
	var prima_flag := is_prima_at(cur_s, cur_f)
	if prima_flag:
		base_xp *= 1.20

	var sub_mult := 1.0
	if f_lvl == 2:
		sub_mult = 0.50
	elif f_lvl == 3:
		sub_mult = 0.10
	var study_base := 1.15 if int(skills["deep_work"]) >= 1 else 1.0
	var sub_gain := study_base * sub_mult
	var lab_spill := (0.25 * study_base * sub_mult) if substat_key == "IQ" else 0.0
	return {
		"xp": base_xp,
		"sub_gain": sub_gain,
		"lab_spill": lab_spill,
		"prima": prima_flag,
	}


func get_study_xp_preview() -> float:
	return float(get_study_preview_at("IQ", sanity, focus)["xp"])


# ==============================================================================
# EKSEKUSI PER-JAM (1 JD) & CHAOTIC NOISE
# ==============================================================================
func step_hour(day: int, hour: int) -> Dictionary:
	var slot: Dictionary = schedule[day][hour]
	var prev_e := energy
	var prev_s := sanity
	var prev_f := focus
	var prev_xp := xp

	var events: Array[String] = []
	var location := "Kos"
	var action_text := "Waktu luang di kos"
	var d_substat_key := ""
	var d_substat := 0.0
	var prima_now := false
	var triggered_faint := false
	var chaotic_title := ""

	# Chaotic Noise harian (1x peluang kecil di jam 18:00 pada Minggu >= 2, tidak aktif di Tutorial/clone)
	if chaotic_Noise_enabled and week >= 2 and hour == 18 and faint_hours <= 0:
		var ev_msg := _maybe_trigger_chaotic_noise(day)
		if ev_msg != "":
			chaotic_title = ev_msg
			events.append(ev_msg)

	# Pingsan: paksa istirahat 8 jam, matkul & ujian di rentang waktu ini otomatis skip & nilai 0.
	if faint_hours > 0:
		faint_hours -= 1
		location = "Kos"
		action_text = "Pingsan (paksa istirahat, sisa %d jam)" % faint_hours
		if int(slot["type"]) == GameData.SlotType.CLASS:
			var skip_msg := _penalize_skipped_class_session(day, hour, str(slot["subject"]))
			if skip_msg != "":
				events.append(skip_msg)
		_apply_rest_recovery()
	else:
		match int(slot["type"]):
			GameData.SlotType.EMPTY:
				location = "Kos"
				action_text = "Waktu luang di kos"
			GameData.SlotType.COMMUTE:
				location = "Perjalanan"
				action_text = str(slot["label"]) + " kampus"
			GameData.SlotType.REST:
				location = "Kos"
				action_text = "Istirahat"
				_apply_rest_recovery()
			GameData.SlotType.SLEEP:
				location = "Kos"
				action_text = "Tidur"
				_apply_sleep_recovery()
			GameData.SlotType.CLASS:
				var subj_id: String = str(slot["subject"])
				location = "Laboratorium" if subj_id.begins_with("lab_") else "Kelas"
				action_text = "Kuliah %s" % str(GameData.SUBJECTS[subj_id]["name"])
				var exam_msg := _check_and_grade_exam(subj_id, false)
				if exam_msg != "":
					events.append(exam_msg)
				var res := _apply_active_jd(GameData.SlotType.CLASS, str(slot["substat"]), "")
				prima_now = bool(res["prima"])
				d_substat_key = str(res["substat_key"])
				d_substat = float(res["substat_gain"])
			GameData.SlotType.STUDY:
				location = "Kos"
				var st_key: String = str(slot["substat"])
				action_text = "Belajar %s" % st_key
				var res := _apply_active_jd(GameData.SlotType.STUDY, st_key, "")
				prima_now = bool(res["prima"])
				d_substat_key = str(res["substat_key"])
				d_substat = float(res["substat_gain"])
			GameData.SlotType.TASK:
				location = "Kos"
				var t := get_task_by_id(str(slot["task_id"]))
				if t.is_empty() or t["status"] != "active":
					action_text = "Tugas sudah beres — santai sejenak"
				else:
					var subj_id: String = str(t["subject"])
					var st_key: String = str(GameData.SUBJECTS[subj_id]["substat"])
					action_text = "Nugas: %s" % str(t["title"])
					var res := _apply_active_jd(GameData.SlotType.TASK, st_key, str(t["id"]))
					prima_now = bool(res["prima"])
					d_substat_key = str(res["substat_key"])
					d_substat = float(res["substat_gain"])
					if str(res["completed_msg"]) != "":
						events.append(str(res["completed_msg"]))

		if energy <= 0.0 and sanity <= 0.0 and focus <= 0.0:
			faint_hours = 8
			triggered_faint = true
			events.append("PINGSAN! Energi, Sanity, & Fokus menyentuh 0. Dipaksa istirahat 8 jam!")

	for ev in events:
		week_log.append("[%s %02d:00] %s" % [GameData.DAYS[day], hour, ev])

	return {
		"day": day,
		"hour": hour,
		"location": location,
		"action_text": action_text,
		"d_energy": energy - prev_e,
		"d_sanity": sanity - prev_s,
		"d_focus": focus - prev_f,
		"d_xp": xp - prev_xp,
		"d_substat_key": d_substat_key,
		"d_substat": d_substat,
		"is_prima": prima_now,
		"fainted": triggered_faint,
		"chaotic": chaotic_title,
		"events": events,
	}


func _maybe_trigger_chaotic_noise(day: int) -> String:
	# Sekitar 22% peluang per hari (rata-rata ~1-2 event per minggu)
	rng_seed = int((rng_seed * 1103515245 + 12345 + day * 97 + week * 31) & 0x7fffffff)
	if (rng_seed % 100) >= 22:
		return ""
	var idx: int = (rng_seed / 100) % GameData.CHAOTIC_EVENTS.size()
	var ev: Dictionary = GameData.CHAOTIC_EVENTS[idx]
	var mult := 1.0
	if bool(ev["negative"]):
		# Doc 1: Stat Fokus tinggi mengurangi dampak Chaotic Noise, ditambah meta-upgrade Headphone
		var focus_reduction := clampf((focus / 100.0) * 0.45, 0.0, 0.45)
		var meta_reduction := float(int(meta["upgrades"].get("fokus_tenang", 0))) * 0.20
		mult = clampf(1.0 - focus_reduction - meta_reduction, 0.15, 1.0)

	var de := roundf(float(ev["d_energy"]) * mult)
	var ds := roundf(float(ev["d_sanity"]) * mult)
	var df := roundf(float(ev["d_focus"]) * mult)
	energy = clampf(energy + de, 0.0, 100.0)
	sanity = clampf(sanity + ds, 0.0, 100.0)
	focus = clampf(focus + df, 0.0, 100.0)
	return "[Chaotic Noise] %s (%s) [E%+d S%+d F%+d]" % [
		str(ev["title"]), str(ev["desc"]), int(de), int(ds), int(df)
	]


func predict_week() -> Dictionary:
	var sim := clone()
	var critical_cells: Dictionary = {}
	var hour_states: Dictionary = {}
	for d in range(GameData.DAYS.size()):
		for h in range(GameData.HOURS_PER_DAY):
			var coord := Vector2i(d, h)
			hour_states[coord] = {
				"energy": sim.energy,
				"sanity": sim.sanity,
				"focus": sim.focus,
				"xp": sim.xp,
				"faint_hours": sim.faint_hours,
				"IQ": float(sim.substats["IQ"]),
				"EQ": float(sim.substats["EQ"]),
				"SQ": float(sim.substats["SQ"]),
				"LAB": float(sim.substats["LAB"]),
			}
			var slot: Dictionary = sim.schedule[d][h]
			var is_active: bool = int(slot["type"]) in [
				GameData.SlotType.CLASS,
				GameData.SlotType.STUDY,
				GameData.SlotType.TASK,
			]
			sim.step_hour(d, h)
			if is_active and sim.energy < sim.get_energy_critical_threshold():
				critical_cells[coord] = true
	var task_previews: Dictionary = {}
	for t in sim.tasks:
		task_previews[t["id"]] = clampf((float(t["progress"]) / float(t["required"])) * 100.0, 0.0, 100.0)
	return {
		"end_energy": sim.energy,
		"end_sanity": sim.sanity,
		"end_focus": sim.focus,
		"end_xp": sim.xp,
		"end_substats": sim.substats,
		"critical_cells": critical_cells,
		"task_previews": task_previews,
		"hour_states": hour_states,
	}


func predict_task_with_extra_slots(cells_to_test: Array[Vector2i], task_id: String) -> float:
	var t := get_task_by_id(task_id)
	if t.is_empty():
		return 0.0
	var sim := clone()
	var subj_id: String = str(t["subject"])
	var subj_info: Dictionary = GameData.SUBJECTS[subj_id]
	var st_key: String = str(subj_info["substat"])
	var test_slot := GameData.make_slot(GameData.SlotType.TASK, subj_id, st_key, task_id, "Nugas")
	for coord in cells_to_test:
		sim.set_slot(coord.x, coord.y, test_slot)
	for d in range(GameData.DAYS.size()):
		for h in range(GameData.HOURS_PER_DAY):
			sim.step_hour(d, h)
	var sim_task := sim.get_task_by_id(task_id)
	if sim_task.is_empty():
		return 0.0
	return clampf((float(sim_task["progress"]) / float(sim_task["required"])) * 100.0, 0.0, 100.0)


func finish_week() -> Dictionary:
	var finished_week := week
	mark_week_seen(finished_week)

	var failed_this_week: Array[String] = []
	for t in tasks:
		if t["status"] == "active" and int(t["deadline_week"]) <= finished_week:
			t["status"] = "failed"
			t["score"] = 0.0
			failed_this_week.append(str(t["title"]))
			week_log.append("[DEADLINE LEWAT] Gagal menyelesaikan %s (Nilai: 0)" % str(t["title"]))

	for exam in GameData.get_exams_for_week(finished_week, mode):
		if not _has_exam_record(str(exam["id"])):
			_record_exam(exam, 0.0, true)

	# Minggu 0 (Tutorial) tidak ikut dihitung ke rapor semester asli Minggu 1-15
	if finished_week == 0:
		tasks.clear()
		exam_records.clear()
		class_skip_records.clear()
		_penalized_class_sessions.clear()
		energy = 100.0
		sanity = 100.0
		focus = 100.0

	var total_failed := get_failed_task_count()
	var is_endless_over := (mode == GameData.GameMode.ENDLESS and total_failed >= GameData.ENDLESS_MAX_FAILED)
	var is_story_over := (mode == GameData.GameMode.STORY and finished_week >= GameData.TOTAL_WEEKS)
	var is_finished := is_story_over or is_endless_over

	var ipk_now := calculate_ipk()
	var coins_earned := 0
	if is_finished:
		coins_earned = award_end_of_run_coins(finished_week, ipk_now)
	else:
		save_meta()

	var summary := {
		"week": finished_week,
		"was_tutorial": finished_week == 0,
		"failed_tasks": failed_this_week,
		"total_failed": total_failed,
		"log": week_log.duplicate(),
		"ipk": ipk_now,
		"is_midterm": (mode == GameData.GameMode.STORY and finished_week == 8),
		"is_finished": is_finished,
		"is_endless_over": is_endless_over,
		"coins_earned": coins_earned,
	}

	week += 1
	week_log.clear()
	if not is_finished:
		_spawn_tasks_for_week(week)
		schedule = GameData.build_empty_week_schedule(week)

	return summary


func calculate_subject_grade(subject_id: String) -> Dictionary:
	var info: Dictionary = GameData.SUBJECTS[subject_id]
	var weights: Dictionary = info["weights"]

	var buckets := {
		"tugas": [],
		"tubes": [],
		"kuis": [],
		"uts": [],
		"uas": [],
	}
	for t in tasks:
		if t["subject"] == subject_id and t["status"] != "active" and int(t["spawn_week"]) >= 1:
			buckets[t["category"]].append(float(t["score"]))
	for c_skip in class_skip_records:
		if str(c_skip["subject"]) == subject_id and int(c_skip["week"]) >= 1:
			buckets["tugas"].append(0.0)
	for e in exam_records:
		if e["subject"] == subject_id:
			buckets[e["category"]].append(float(e["score"]))

	var weighted_sum := 0.0
	var used_weight := 0.0
	for cat in weights.keys():
		var arr: Array = buckets[cat]
		if arr.size() > 0:
			var total := 0.0
			for v in arr:
				total += float(v)
			var avg := total / float(arr.size())
			var w: float = float(weights[cat])
			weighted_sum += avg * w
			used_weight += w

	if used_weight <= 0.0:
		return {"has_grade": false, "score": 0.0, "letter": "-", "point": 0.0}

	var final_score := weighted_sum / used_weight
	var letter := GameData.score_to_letter(final_score)
	return {
		"has_grade": true,
		"score": final_score,
		"letter": letter,
		"point": GameData.letter_to_point(letter),
	}


func calculate_ipk() -> float:
	var total_points := 0.0
	var total_sks := 0
	for subj_id in GameData.SUBJECTS.keys():
		var g := calculate_subject_grade(subj_id)
		if bool(g["has_grade"]):
			var sks: int = int(GameData.SUBJECTS[subj_id]["sks"])
			total_points += float(sks) * float(g["point"])
			total_sks += sks
	if total_sks == 0:
		return 0.0
	return total_points / float(total_sks)


func _spawn_tasks_for_week(target_week: int) -> void:
	var source: Array[Dictionary] = []
	if target_week == 0:
		source = GameData.get_tutorial_assignments()
	elif target_week <= GameData.TOTAL_WEEKS:
		for item in GameData.get_assignments_catalog():
			if int(item["spawn_week"]) == target_week:
				source.append(item)
	elif mode == GameData.GameMode.ENDLESS:
		source = GameData.generate_endless_tasks_for_week(target_week)

	for item in source:
		var kind: String = str(item["kind"])
		var req: float = float(GameData.TASK_POINTS[kind])
		var raw_dl: int = target_week + int(item["duration"]) - 1
		var dl_week: int = mini(GameData.TOTAL_WEEKS, raw_dl) if (mode == GameData.GameMode.STORY and target_week >= 1) else raw_dl
		tasks.append({
			"id": item["id"],
			"subject": item["subject"],
			"title": item["title"],
			"category": item["category"],
			"kind": kind,
			"required": req,
			"progress": 0.0,
			"spawn_week": target_week,
			"deadline_week": dl_week,
			"status": "active",
			"score": 0.0,
			"description": item["description"],
			"note": item["note"],
		})


func _apply_rest_recovery() -> void:
	var s_gain := 13.0 if int(skills["mindfulness"]) >= 2 else 10.0
	energy = clampf(energy + 2.0, 0.0, 100.0)
	sanity = clampf(sanity + s_gain, 0.0, 100.0)
	focus = clampf(focus + 10.0, 0.0, 100.0)


func _apply_sleep_recovery() -> void:
	var e_gain := 14.0 if int(skills["stamina"]) >= 2 else 12.0
	energy = clampf(energy + e_gain, 0.0, 100.0)
	sanity = clampf(sanity + 3.0, 0.0, 100.0)
	focus = clampf(focus + 6.0, 0.0, 100.0)


func _apply_active_jd(slot_type: int, substat_key: String, task_id: String) -> Dictionary:
	var zero_energy := energy <= 0.0
	var s_lvl := get_sanity_level()
	var f_lvl := get_focus_level()
	var prima_now := is_prima()

	# --- 1. Hitung XP ---
	var base_xp := 0.0
	match slot_type:
		GameData.SlotType.STUDY:
			base_xp = 15.0
		GameData.SlotType.CLASS:
			base_xp = 8.0
		GameData.SlotType.TASK:
			base_xp = 5.0
	if f_lvl == 2:
		base_xp = minf(base_xp, 8.0)
	elif f_lvl == 3:
		base_xp = minf(base_xp, 5.0)
	if prima_now:
		base_xp *= 1.20
	xp += base_xp

	# --- 2. Hitung Sub-Stat ---
	var sub_mult := 1.0
	if f_lvl == 2:
		sub_mult = 0.50
	elif f_lvl == 3:
		sub_mult = 0.10

	var sub_gain := 0.0
	if substat_key == "LAB":
		if slot_type == GameData.SlotType.CLASS:
			# 1 sesi praktikum Kamis (3 jam) = total +4.0 Keterampilan, sehingga 15 minggu + 8 laprak + limpahan IQ tembus 85-100 di M14-15 sesuai Doc 2.
			sub_gain = (4.0 / 3.0) * sub_mult
		elif slot_type == GameData.SlotType.TASK:
			sub_gain = 2.0 * sub_mult
	else:
		match slot_type:
			GameData.SlotType.STUDY:
				var study_base := 1.15 if int(skills["deep_work"]) >= 1 else 1.0
				sub_gain = study_base * sub_mult
				if substat_key == "IQ":
					var lab_spill := 0.25 * study_base * sub_mult
					substats["LAB"] = clampf(float(substats["LAB"]) + lab_spill, 0.0, 100.0)
			GameData.SlotType.CLASS:
				sub_gain = 0.5 * sub_mult
			GameData.SlotType.TASK:
				sub_gain = 0.3 * sub_mult

	if substat_key != "":
		substats[substat_key] = clampf(float(substats[substat_key]) + sub_gain, 0.0, 100.0)

	# --- 3. Hitung Progress Tugas (Nilai dihitung sekali saat progress mencapai 100% sesuai Tab 2) ---
	var completed_msg := ""
	if slot_type == GameData.SlotType.TASK and task_id != "":
		var t := get_task_by_id(task_id)
		if not t.is_empty() and t["status"] == "active":
			var sub_val: float = float(substats[substat_key])
			var speed := 5.0 + floorf(sub_val / 10.0) * 0.5
			var penalty := get_weekly_debuff()
			if zero_energy:
				penalty += 0.30
			if s_lvl == 3:
				penalty += 0.10
			if f_lvl == 2:
				penalty += 0.10
			elif f_lvl == 3:
				penalty += 0.25
			var bonus := 0.20 if int(skills["deep_work"]) >= 2 else 0.0
			var speed_mult := maxf(0.10, 1.0 + bonus - penalty)
			t["progress"] = float(t["progress"]) + speed * speed_mult
			if float(t["progress"]) >= float(t["required"]):
				t["progress"] = float(t["required"])
				t["status"] = "completed"
				var final_score := _compute_score(
					float(GameData.BASE_SCORES[t["category"]]),
					sub_val,
					zero_energy,
					f_lvl,
					false,
					false
				)
				t["score"] = final_score
				completed_msg = "Selesai %s! Nilai: %d (%s)" % [
					str(t["title"]),
					int(roundf(final_score)),
					GameData.score_to_letter(final_score),
				]

	# --- 4. Kurangi Stat Utama (Energi, Sanity, Fokus) ---
	var dr := _compute_jd_drains(slot_type, energy, sanity, focus)
	energy = clampf(energy - float(dr["e_drain"]), 0.0, 100.0)
	sanity = clampf(sanity - float(dr["s_drain"]), 0.0, 100.0)
	focus = clampf(focus - float(dr["f_drain"]), 0.0, 100.0)

	return {
		"prima": prima_now,
		"substat_key": substat_key,
		"substat_gain": sub_gain,
		"completed_msg": completed_msg,
	}


func _compute_score(
	base_score: float,
	substat_val: float,
	zero_energy: bool,
	focus_level: int,
	is_major_exam: bool,
	is_exam: bool = false
) -> float:
	if is_major_exam:
		is_exam = true
	var sub_bonus := floorf(substat_val / 10.0) * 0.08
	# Debuff fase mingguan (-5% / -15%) berlaku pada kesulitan tugas mingguan, bukan ujian murni (sesuai tabel Sub-Stat & Skill 4 Tier 1).
	var penalty := 0.0 if is_exam else get_weekly_debuff()
	if zero_energy:
		penalty += 0.20
	if focus_level == 2:
		penalty += 0.10
	elif focus_level == 3:
		penalty += 0.25

	var score := base_score * maxf(0.10, 1.0 + sub_bonus - penalty)
	if is_major_exam and int(skills["akademik"]) >= 2:
		score += 5.0
	return clampf(roundf(score), 0.0, 100.0)


func _penalize_skipped_class_session(day: int, hour: int, subject_id: String) -> String:
	var start_h := hour
	while start_h > 0:
		var prev_slot: Dictionary = schedule[day][start_h - 1]
		if int(prev_slot["type"]) == GameData.SlotType.CLASS and str(prev_slot["subject"]) == subject_id:
			start_h -= 1
		else:
			break
	var session_key := "w%d_d%d_h%d_%s" % [week, day, start_h, subject_id]
	if _penalized_class_sessions.has(session_key):
		return ""
	_penalized_class_sessions[session_key] = true

	for exam in GameData.get_exams_for_week(week, mode):
		if str(exam["subject"]) == subject_id:
			var ex_id := str(exam["id"])
			for rec in exam_records:
				if str(rec["id"]) == ex_id:
					rec["score"] = 0.0
					rec["skipped"] = true
					return "SKIP %s karena pingsan! Nilai otomatis: 0 (D)" % str(exam["title"])
			_record_exam(exam, 0.0, true)
			return "SKIP %s karena pingsan! Nilai otomatis: 0 (D)" % str(exam["title"])

	if week >= 1:
		class_skip_records.append({
			"id": session_key,
			"subject": subject_id,
			"week": week,
			"day": day,
			"score": 0.0,
		})
	var subj_name: String = str(GameData.SUBJECTS[subject_id]["name"]) if GameData.SUBJECTS.has(subject_id) else subject_id
	return "SKIP matkul %s karena pingsan! Nilai otomatis: 0" % subj_name


func _has_exam_record(exam_id: String) -> bool:
	for rec in exam_records:
		if str(rec["id"]) == exam_id:
			return true
	return false


func _record_exam(exam: Dictionary, score: float, skipped: bool) -> void:
	exam_records.append({
		"id": exam["id"],
		"subject": exam["subject"],
		"title": exam["title"],
		"category": exam["category"],
		"week": exam["week"],
		"score": score,
		"skipped": skipped,
	})


func _check_and_grade_exam(subject_id: String, skipped: bool) -> String:
	for exam in GameData.get_exams_for_week(week, mode):
		if str(exam["subject"]) == subject_id and not _has_exam_record(str(exam["id"])):
			if skipped:
				_record_exam(exam, 0.0, true)
				return "SKIP %s karena pingsan! Nilai otomatis: 0 (D)" % str(exam["title"])
			var substat_key: String = str(GameData.SUBJECTS[subject_id]["substat"])
			var cat: String = str(exam["category"])
			var score := _compute_score(
				float(GameData.BASE_SCORES[cat]),
				float(substats[substat_key]),
				energy <= 0.0,
				get_focus_level(),
				cat == "uts" or cat == "uas",
				true
			)
			_record_exam(exam, score, false)
			return "Ujian %s selesai! Nilai: %d (%s)" % [
				str(exam["title"]),
				int(roundf(score)),
				GameData.score_to_letter(score),
			]
	return ""
