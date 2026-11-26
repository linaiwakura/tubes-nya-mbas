class_name GameData
extends RefCounted

const TOTAL_WEEKS := 15
const ENDLESS_MAX_FAILED := 5
const DAYS: Array[String] = ["Minggu", "Senin", "Selasa", "Rabu", "Kamis", "Jumat", "Sabtu"]
const HOURS_PER_DAY := 24

enum GameMode {
	STORY,
	ENDLESS,
}

enum SlotType {
	EMPTY,
	CLASS,
	COMMUTE,
	STUDY,
	TASK,
	REST,
	SLEEP,
}

const BASE_SCORES := {
	"tugas": 65.0,
	"tubes": 65.0,
	"kuis": 55.0,
	"uts": 55.0,
	"uas": 45.0,
}

const TASK_POINTS := {
	"Tutorial": 30.0,
	"Ringan": 20.0,
	"Sedang": 35.0,
	"Tubes": 60.0,
}

# Warna kalender sesuai legenda Doc 1 halaman 18
const CALENDAR_COLORS := {
	"tugas_baru": Color("#4caf50"),
	"deadline": Color("#e53935"),
	"kuis": Color("#fdd835"),
	"ujian": Color("#1e88e5"),
}

# Placeholder 1 warna polos sesuai kesepakatan (menunggu aset final tim visual art).
const ROOM_COLORS := {
	"Kos": Color("#e6dfd3"),
	"Kelas": Color("#d5dfe6"),
	"Laboratorium": Color("#d7e8e3"),
	"Perjalanan": Color("#dcdad5"),
}

const CHARACTER_COLORS := {
	"Majah": Color("#5b7391"),
	"Pak Renald": Color("#6d5947"),
	"Kak Nadia": Color("#b57c8e"),
	"Narator": Color("#3d4451"),
}

const SCENE_BACKGROUNDS := {
	"Kos": "res://assets/backgrounds/bg_kost_phase1.png",
	"Kelas": "res://assets/backgrounds/bg_class_phase1.png",
	"Laboratorium": "res://assets/backgrounds/bg_lab_phase1.png",
	"Perjalanan": "res://assets/backgrounds/bg_class_phase1.png",
}

const SCENE_BACKGROUNDS_BY_PHASE := {
	"Kos": [
		"res://assets/backgrounds/bg_kost_phase1.png",
		"res://assets/backgrounds/bg_kost_phase2.png",
		"res://assets/backgrounds/bg_kost_phase3.png",
	],
	"Kelas": [
		"res://assets/backgrounds/bg_class_phase1.png",
		"res://assets/backgrounds/bg_class_phase2.png",
		"res://assets/backgrounds/bg_class_phase3.png",
	],
	"Laboratorium": [
		"res://assets/backgrounds/bg_lab_phase1.png",
		"res://assets/backgrounds/bg_lab_phase2.png",
		"res://assets/backgrounds/bg_lab_phase3.png",
	],
	"Perjalanan": [
		"res://assets/backgrounds/bg_class_phase1.png",
		"res://assets/backgrounds/bg_class_phase2.png",
		"res://assets/backgrounds/bg_class_phase3.png",
	],
}

const BLUR_BACKGROUNDS := {
	"Kos": "res://assets/backgrounds/bg_kost_blur.png",
	"Kelas": "res://assets/backgrounds/bg_class_blur.png",
	"Laboratorium": "res://assets/backgrounds/bg_lab_blur.png",
}

const CUTSCENES := {
	"cutscene_1_0": "res://assets/cutscenes/cutscene_1_0.png",
	"cutscene_1_1": "res://assets/cutscenes/cutscene_1_1.png",
}

const CHARACTER_SPRITES := {
	"Majah": "res://assets/characters/majah/majah_idle_1.png",
	"Pak Renald": "res://assets/characters/pak_renald/pak_renald_idle.png",
	"Kak Nadia": "res://assets/characters/kak_nadia/kak_nadia_idle.png",
}

const CHARACTER_EXPRESSIONS := {
	"Majah": {
		"idle": "res://assets/characters/majah/majah_idle_1.png",
		"idle_home": "res://assets/characters/majah/majah_idle_1_home.png",
		"idle_lab": "res://assets/characters/majah/majah_idle_1_lab.png",
		"lvl2": "res://assets/characters/majah/majah_2.png",
		"lvl2_home": "res://assets/characters/majah/majah_2_home.png",
		"lvl2_lab": "res://assets/characters/majah/majah_2_lab.png",
		"lvl3": "res://assets/characters/majah/majah_3.png",
		"lvl3_home": "res://assets/characters/majah/majah_3_home.png",
		"lvl3_lab": "res://assets/characters/majah/majah_3_lab.png",
		"talk": "res://assets/characters/majah/majah_talk.png",
		"talk_lab": "res://assets/characters/majah/majah_talk_lab.png",
		"laugh": "res://assets/characters/majah/majah_laugh.png",
		"nervous": "res://assets/characters/majah/majah_nervous.png",
		"awkward_lab": "res://assets/characters/majah/majah_awkward_lab.png",
		"rekap_a": "res://assets/characters/majah/majah_rekap_a.png",
		"rekap_bc": "res://assets/characters/majah/majah_rekap_bc.png",
		"rekap_d": "res://assets/characters/majah/majah_rekap_d.png",
	},
	"Pak Renald": {
		"idle": "res://assets/characters/pak_renald/pak_renald_idle.png",
		"talk": "res://assets/characters/pak_renald/pak_renald_talk.png",
		"laugh": "res://assets/characters/pak_renald/pak_renald_laugh.png",
		"sigh": "res://assets/characters/pak_renald/pak_renald_sigh.png",
		"rekap_a": "res://assets/characters/pak_renald/pak_renald_rekap_a.png",
		"rekap_bc": "res://assets/characters/pak_renald/pak_renald_rekap_bc.png",
		"rekap_d": "res://assets/characters/pak_renald/pak_renald_rekap_d.png",
	},
	"Kak Nadia": {
		"idle": "res://assets/characters/kak_nadia/kak_nadia_idle.png",
		"talk": "res://assets/characters/kak_nadia/kak_nadia_talk.png",
		"laugh": "res://assets/characters/kak_nadia/kak_nadia_laugh.png",
		"smirk": "res://assets/characters/kak_nadia/kak_nadia_smirk.png",
	},
}

static var _json_cache: Dictionary = {}

# Konten statis dimuat dari res://data/*.json agar terpisah dari logika mekanik
static var SUBJECTS: Dictionary = _get_subjects_data().get("subjects", {})
static var SKILLS: Dictionary = _get_subjects_data().get("skills", {})
static var META_UPGRADES: Dictionary = _get_subjects_data().get("meta_upgrades", {})
static var CHAOTIC_EVENTS: Array[Dictionary] = _to_dict_array(_get_subjects_data().get("chaotic_events", []))
static var TUTORIAL_STEP6_ENERGY_WARN: String = str(_get_dialogues_data().get("tutorial_step6_energy_warn", ""))


static func _load_json_dict(path: String) -> Dictionary:
	if _json_cache.has(path):
		return _json_cache[path] as Dictionary
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("GameData gagal membaca file JSON: %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameData JSON tidak valid pada: %s" % path)
		return {}
	var d: Dictionary = parsed
	_json_cache[path] = d
	return d


static func _to_dict_array(raw: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	var arr: Array = raw
	for item in arr:
		if typeof(item) == TYPE_DICTIONARY:
			out.append((item as Dictionary).duplicate(true))
	return out


static func _get_subjects_data() -> Dictionary:
	return _load_json_dict("res://data/subjects_and_skills.json")


static func _get_assignments_data() -> Dictionary:
	return _load_json_dict("res://data/assignments_and_exams.json")


static func _get_dialogues_data() -> Dictionary:
	return _load_json_dict("res://data/dialogues.json")


static func get_phase_info(week: int, mode: int = GameMode.STORY) -> Dictionary:
	if week == 0:
		return {"name": "Masa Orientasi (Tutorial)", "debuff": 0.0}
	if mode == GameMode.ENDLESS and week > TOTAL_WEEKS:
		var extra_steps: int = mini(4, int(floor(float(week - TOTAL_WEEKS) / 3.0)))
		return {
			"name": "Semester Abadi (M-%d)" % week,
			"debuff": 0.15 + float(extra_steps) * 0.03,
		}
	if week <= 5:
		return {"name": "Masih Santai", "debuff": 0.0}
	if week <= 10:
		return {"name": "Mulai Berantakan", "debuff": 0.05}
	return {"name": "Mode Bertahan", "debuff": 0.15}


static func get_lab_subject_for_week(week: int) -> String:
	return "lab_fisika" if (maxi(1, week) % 2 == 1) else "lab_kimia"


static func get_visual_phase(week: int, mode: int = GameMode.STORY) -> int:
	if mode == GameMode.ENDLESS and week > 10:
		return 3
	if week <= 5:
		return 1
	if week <= 10:
		return 2
	return 3


static func get_visual_condition_level(energy: float, sanity_level: int, faint_hours: int = 0) -> int:
	if sanity_level >= 3 or faint_hours > 0 or energy <= 0.0:
		return 3
	if sanity_level == 2 or energy < 30.0:
		return 2
	return 1


static func get_background_path(loc: String, condition_level: int = 1, blurred: bool = false) -> String:
	if blurred and BLUR_BACKGROUNDS.has(loc):
		return str(BLUR_BACKGROUNDS[loc])
	var arr: Array = SCENE_BACKGROUNDS_BY_PHASE.get(loc, SCENE_BACKGROUNDS_BY_PHASE["Kos"])
	var idx: int = clampi(condition_level - 1, 0, arr.size() - 1)
	return str(arr[idx])


static func get_majah_room_sprite_path(loc: String, sanity_level: int) -> String:
	var majah_map: Dictionary = CHARACTER_EXPRESSIONS["Majah"]
	var suffix := ""
	if loc == "Kos":
		suffix = "_home"
	elif loc == "Laboratorium":
		suffix = "_lab"
	var prefix := "idle"
	if sanity_level == 2:
		prefix = "lvl2"
	elif sanity_level >= 3:
		prefix = "lvl3"
	return str(majah_map.get(prefix + suffix, majah_map["idle"]))


static func get_character_sprite_path(speaker: String, expression: String = "idle", loc: String = "") -> String:
	if not CHARACTER_EXPRESSIONS.has(speaker):
		return ""
	var char_map: Dictionary = CHARACTER_EXPRESSIONS[speaker]
	var key := expression if expression != "" else "idle"
	if speaker == "Majah":
		if loc == "Laboratorium" and char_map.has(key + "_lab"):
			key = key + "_lab"
		elif loc == "Kos" and char_map.has(key + "_home"):
			key = key + "_home"
	return str(char_map.get(key, CHARACTER_SPRITES.get(speaker, "")))


static func make_slot(
	slot_type: int = SlotType.EMPTY,
	subject_id: String = "",
	substat: String = "",
	task_id: String = "",
	label: String = ""
) -> Dictionary:
	return {
		"type": slot_type,
		"subject": subject_id,
		"substat": substat,
		"task_id": task_id,
		"label": label,
	}


static func build_empty_week_schedule(week: int) -> Array:
	var grid: Array = []
	for _d in range(DAYS.size()):
		var day_slots: Array = []
		for _h in range(HOURS_PER_DAY):
			day_slots.append(make_slot())
		grid.append(day_slots)

	# Minggu 0 (Masa Orientasi): simulasi kelas ringan Senin-Rabu agar tutorial fokus ke jadwal
	if week == 0:
		grid[1][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
		for h in [8, 9]:
			grid[1][h] = make_slot(SlotType.CLASS, "mtk", "IQ", "", "Orientasi MTK")
		grid[1][10] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

		grid[2][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
		for h in [8, 9]:
			grid[2][h] = make_slot(SlotType.CLASS, "fisika", "IQ", "", "Orientasi Fisika")
		grid[2][10] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

		grid[3][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
		for h in [8, 9]:
			grid[3][h] = make_slot(SlotType.CLASS, "kimia", "IQ", "", "Orientasi Kimia")
		grid[3][10] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")
		return grid

	# Senin (1): 07 berangkat, 08-09 MTK, 10-11 B. Indo, 13-14 Agama, 15 pulang
	grid[1][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
	for h in [8, 9]:
		grid[1][h] = make_slot(SlotType.CLASS, "mtk", "IQ", "", "MTK")
	for h in [10, 11]:
		grid[1][h] = make_slot(SlotType.CLASS, "bindo", "EQ", "", "B. Indo")
	for h in [13, 14]:
		grid[1][h] = make_slot(SlotType.CLASS, "agama", "SQ", "", "Agama")
	grid[1][15] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

	# Selasa (2): 07 berangkat, 08-09 B. Inggris, 10-12 Fisika, 14-15 PKN, 16 pulang
	# shortcut: jam pulang 16:00 ditambahkan mengikuti pola Senin/Rabu/Kamis karena wireframe Doc 2 terpotong di 15:00.
	grid[2][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
	for h in [8, 9]:
		grid[2][h] = make_slot(SlotType.CLASS, "bing", "EQ", "", "B. Inggris")
	for h in [10, 11, 12]:
		grid[2][h] = make_slot(SlotType.CLASS, "fisika", "IQ", "", "Fisika")
	for h in [14, 15]:
		grid[2][h] = make_slot(SlotType.CLASS, "pkn", "SQ", "", "PKN")
	grid[2][16] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

	# Rabu (3): 07 berangkat, 08-10 Kimia, 13-14 MTK, 15 pulang
	grid[3][7] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
	for h in [8, 9, 10]:
		grid[3][h] = make_slot(SlotType.CLASS, "kimia", "IQ", "", "Kimia")
	for h in [13, 14]:
		grid[3][h] = make_slot(SlotType.CLASS, "mtk", "IQ", "", "MTK")
	grid[3][15] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

	# Kamis (4): 08 berangkat, 09-11 Lab Fisika / Lab Kimia bergantian per minggu, 12 pulang
	var lab_id := get_lab_subject_for_week(week)
	var lab_label: String = str(SUBJECTS[lab_id]["short"])
	grid[4][8] = make_slot(SlotType.COMMUTE, "", "", "", "Berangkat")
	for h in [9, 10, 11]:
		grid[4][h] = make_slot(SlotType.CLASS, lab_id, "LAB", "", lab_label)
	grid[4][12] = make_slot(SlotType.COMMUTE, "", "", "", "Pulang")

	return grid


static func get_tutorial_assignments() -> Array[Dictionary]:
	return _to_dict_array(_get_assignments_data().get("tutorial_assignments", []))


static func get_assignments_catalog() -> Array[Dictionary]:
	return _to_dict_array(_get_assignments_data().get("assignments", []))


static func generate_endless_tasks_for_week(week: int) -> Array[Dictionary]:
	var generated: Array[Dictionary] = []
	var keys: Array = SUBJECTS.keys()
	var lab_id := get_lab_subject_for_week(week)
	generated.append({
		"id": "end_lab_%d" % week,
		"subject": lab_id,
		"title": "%s Laprak M-%d" % [str(SUBJECTS[lab_id]["name"]), week],
		"category": "tugas",
		"kind": "Ringan",
		"spawn_week": week,
		"duration": 1,
		"description": "Laporan praktikum mingguan semester abadi.",
		"note": "Minggu berganti, laprak tetap abadi.",
	})

	var subj_a: String = str(keys[(week * 2) % 7])
	var kind_a := "Tubes" if (week % 3 == 0) else "Sedang"
	var cat_a := "tubes" if (kind_a == "Tubes" and (SUBJECTS[subj_a]["weights"] as Dictionary).has("tubes")) else "tugas"
	generated.append({
		"id": "end_a_%d" % week,
		"subject": subj_a,
		"title": "%s %s M-%d" % [str(SUBJECTS[subj_a]["short"]), kind_a, week],
		"category": cat_a,
		"kind": kind_a,
		"spawn_week": week,
		"duration": 2 if kind_a != "Tubes" else 3,
		"description": "Tugas lanjutan di semester yang tak kunjung berakhir.",
		"note": "Kapan semester ini selesai...?",
	})

	if week % 2 == 1:
		var subj_b: String = str(keys[(week * 3 + 1) % 7])
		generated.append({
			"id": "end_b_%d" % week,
			"subject": subj_b,
			"title": "%s Tugas M-%d" % [str(SUBJECTS[subj_b]["short"]), week],
			"category": "tugas",
			"kind": "Ringan",
			"spawn_week": week,
			"duration": 2,
			"description": "Latihan tambahan mingguan.",
			"note": "Satu selesai, tumbuh dua lagi.",
		})
	return generated


static func get_exams_for_week(week: int, mode: int = GameMode.STORY) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if week <= 0:
		return result
	if week <= TOTAL_WEEKS:
		for ex in get_exams_catalog():
			if int(ex["week"]) == week:
				result.append(ex)
		return result
	if mode == GameMode.ENDLESS:
		if week % 4 == 0:
			for s_id in ["mtk", "fisika", "kimia"]:
				result.append({
					"id": "end_exam_%s_%d" % [s_id, week],
					"subject": s_id,
					"title": "%s Ujian M-%d" % [str(SUBJECTS[s_id]["short"]), week],
					"category": "uts",
					"week": week,
					"description": "Evaluasi menyeluruh materi semester abadi minggu ke-%d." % week,
					"note": "Ujian lagi? Baru kemarin rasanya megang kertas soal...",
				})
		elif week % 2 == 0:
			var q_subj: String = ["mtk", "fisika", "kimia"][int(week / 2) % 3]
			result.append({
				"id": "end_quiz_%s_%d" % [q_subj, week],
				"subject": q_subj,
				"title": "%s Kuis M-%d" % [str(SUBJECTS[q_subj]["short"]), week],
				"category": "kuis",
				"week": week,
				"description": "Kuis mendadak semester abadi minggu ke-%d." % week,
				"note": "Kuis terus, semoga Focus masih aman!",
			})
	return result


static func get_exams_catalog() -> Array[Dictionary]:
	return _to_dict_array(_get_assignments_data().get("exams", []))


static func get_tutorial_intro_dialogue() -> Array[Dictionary]:
	return _to_dict_array(_get_dialogues_data().get("tutorial_intro", []))


static func get_tutorial_planner_steps() -> Array[Dictionary]:
	return _to_dict_array(_get_dialogues_data().get("tutorial_planner_steps", []))


static func get_tutorial_recap_dialogue() -> Array[Dictionary]:
	return _to_dict_array(_get_dialogues_data().get("tutorial_recap", []))


static func get_tutorial_lab_dialogue() -> Array[Dictionary]:
	return _to_dict_array(_get_dialogues_data().get("tutorial_lab", []))


static func get_midterm_dialogue(ipk: float) -> Array[Dictionary]:
	var letter := "D"
	if ipk >= 3.50:
		letter = "A"
	elif ipk >= 3.00:
		letter = "B"
	elif ipk >= 2.00:
		letter = "C"
	var mid: Dictionary = _get_dialogues_data().get("midterm", {})
	return _to_dict_array(mid.get(letter, []))


static func get_final_dialogue_and_credits(ipk: float) -> Array[Dictionary]:
	var ending := ipk_to_ending(ipk)
	var grade: String = str(ending["grade"])
	var dialogues: Dictionary = _get_dialogues_data()
	var uas_dict: Dictionary = dialogues.get("final_uas", {})
	var lines: Array[Dictionary] = _to_dict_array(uas_dict.get(grade, []))
	lines.append_array(_to_dict_array(dialogues.get("credits", [])))
	return lines


static func score_to_letter(score: float) -> String:
	if score >= 80.0:
		return "A"
	if score >= 70.0:
		return "B"
	if score >= 60.0:
		return "C"
	return "D"


static func letter_to_point(letter: String) -> float:
	match letter:
		"A":
			return 4.0
		"B":
			return 3.0
		"C":
			return 2.0
		_:
			return 1.0


static func ipk_to_ending(ipk: float) -> Dictionary:
	if ipk >= 3.50:
		return {
			"grade": "A",
			"title": "Ending A — Lulus dengan Bangga",
			"summary": "Semua tugas beres dengan sangat baik (IPK 3.50 - 4.00). Majah lulus semester satu dengan bangga!",
		}
	if ipk >= 3.00:
		return {
			"grade": "B",
			"title": "Ending B — Cukup Baik",
			"summary": "Hasil cukup baik (IPK 3.00 - 3.49), ada beberapa kekurangan namun Majah berhasil menjaga ritme.",
		}
	if ipk >= 2.00:
		return {
			"grade": "C",
			"title": "Ending C — Lolos, Tapi Nyaris Tumbang",
			"summary": "Lolos dari semester satu (IPK 2.00 - 2.99), meski tenaga dan kewarasan nyaris habis di garis akhir.",
		}
	return {
		"grade": "D",
		"title": "Ending D — Harus Mengulang Beberapa Mata Kuliah",
		"summary": "IPK di bawah 2.00 — harus mengulang beberapa mata kuliah, tapi bertahan hidup tetaplah pencapaian.",
	}
