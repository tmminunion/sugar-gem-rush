extends Control
# Main.gd — Entry point & router layar Kilara (Splash -> Lobby -> Gameplay) dengan transisi smooth 0%->100%.

const StartupSplashScript = preload("res://scripts/StartupSplash.gd")
const MainLobbyScript = preload("res://scripts/MainLobby.gd")
const GameBoardScript = preload("res://scripts/GameBoard.gd")

var _screen_host: Control = null
var _overlay_host: Control = null
var _active_screen: Control = null
var _is_transitioning: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = EsportsTheme.BG_DARK
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	if ResourceLoader.exists("res://assets/bg_sweet_916.jpg"):
		var bg_tex := TextureRect.new()
		bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg_tex.texture = load("res://assets/bg_sweet_916.jpg") as Texture2D
		bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg_tex)

	_screen_host = Control.new()
	_screen_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_screen_host)

	_overlay_host = Control.new()
	_overlay_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_host.z_index = 100
	add_child(_overlay_host)

	_show_splash()

func _clear_screen() -> void:
	if _active_screen != null and is_instance_valid(_active_screen):
		_active_screen.queue_free()
	_active_screen = null

func _show_splash() -> void:
	_clear_screen()
	var splash: Control = StartupSplashScript.new()
	_screen_host.add_child(splash)
	_active_screen = splash
	splash.connect("finished", Callable(self, "_on_splash_finished"))

func _on_splash_finished() -> void:
	_show_lobby()

func _show_lobby() -> void:
	_show_lobby_after_clear(-1, -1)

func _show_lobby_after_clear(from_lv: int, to_lv: int) -> void:
	_clear_screen()
	var lobby: Control = MainLobbyScript.new()
	_screen_host.add_child(lobby)
	_active_screen = lobby
	lobby.connect("play_level_requested", Callable(self, "_launch_level"))
	lobby.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(lobby, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if from_lv > 0 and to_lv > from_lv and lobby.has_method("play_level_advance_animation"):
		lobby.call_deferred("play_level_advance_animation", from_lv, to_lv)

func _launch_level(level_id: int) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	var lv_def: Dictionary = LevelCatalog.get_level(level_id)
	var ov: Control = _create_loading_overlay(lv_def)
	await get_tree().process_frame
	if not is_inside_tree():
		_is_transitioning = false
		return

	await _animate_loading(ov, 0.22, "Memuat level...", 0.14)
	_clear_screen()

	await _animate_loading(ov, 0.56, "Menata kristal...", 0.16)
	var board: Control = GameBoardScript.new()
	_screen_host.add_child(board)
	_active_screen = board
	board.connect("back_to_lobby", Callable(self, "_show_lobby"))
	board.connect("level_completed_to_lobby", Callable(self, "_show_lobby_after_clear"))
	board.connect("replay_level", Callable(self, "_launch_level"))
	board.connect("next_level", Callable(self, "_launch_level"))
	board.call("start_level", lv_def)

	await _animate_loading(ov, 1.0, "Siap bermain!", 0.18)
	await get_tree().process_frame
	_is_transitioning = false

	if ov != null and is_instance_valid(ov):
		var tw := create_tween()
		tw.tween_property(ov, "modulate:a", 0.0, 0.24).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.finished.connect(func():
			if is_instance_valid(ov):
				ov.queue_free()
		)

func _create_loading_overlay(lv_def: Dictionary) -> Control:
	var ov := Control.new()
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay_host.add_child(ov)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.82, 0.93, 0.98, 0.97)
	ov.add_child(bg)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	card.add_theme_stylebox_override("panel", EsportsTheme.panel_box(Color(1.0, 0.98, 0.99), Color(0.95, 0.24, 0.55), 30, 2, 28.0, 26.0))
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var tier_s: String = String(lv_def.get("tier", "ROOKIE"))
	vb.add_child(EsportsTheme.make_label("Level %d  ·  %s" % [int(lv_def.get("id", 1)), tier_s.capitalize()], 16, Color(0.36, 0.38, 0.58), HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(EsportsTheme.make_label(String(lv_def.get("name", "Kilara Stage")), 32, Color(0.95, 0.24, 0.55), HORIZONTAL_ALIGNMENT_CENTER))

	var track := Panel.new()
	track.custom_minimum_size = Vector2(460, 14)
	track.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	track.add_theme_stylebox_override("panel", EsportsTheme.panel_box(Color(0.96, 0.92, 0.98), Color(0.95, 0.24, 0.55), 7, 2, 0.0, 0.0))
	vb.add_child(track)

	var fill := ColorRect.new()
	fill.color = Color(0.95, 0.24, 0.55)
	fill.position = Vector2(3, 3)
	fill.size = Vector2(0, 8)
	track.add_child(fill)

	var row := HBoxContainer.new()
	row.custom_minimum_size = Vector2(460, 22)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(row)

	var sub_lbl := EsportsTheme.make_label("Menyiapkan papan...", 14, Color(0.30, 0.16, 0.42))
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(sub_lbl)

	var pct_lbl := EsportsTheme.make_label("0%", 14, Color(0.95, 0.24, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(pct_lbl)

	ov.set_meta("track", track)
	ov.set_meta("fill", fill)
	ov.set_meta("sub_lbl", sub_lbl)
	ov.set_meta("pct_lbl", pct_lbl)
	ov.set_meta("progress", 0.0)
	ov.modulate.a = 0.0
	var fi := ov.create_tween()
	fi.tween_property(ov, "modulate:a", 1.0, 0.12)
	return ov

func _animate_loading(ov: Control, target: float, txt: String, dur: float) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	var sl: Label = ov.get_meta("sub_lbl", null) as Label
	if sl != null:
		sl.text = txt
	var from_r: float = float(ov.get_meta("progress", 0.0))
	var to_r: float = clampf(maxf(from_r, target), 0.0, 1.0)
	var tw := ov.create_tween()
	tw.tween_method(func(v: float):
		if not is_instance_valid(ov):
			return
		ov.set_meta("progress", v)
		var tr: Panel = ov.get_meta("track", null) as Panel
		var fl: ColorRect = ov.get_meta("fill", null) as ColorRect
		var pl: Label = ov.get_meta("pct_lbl", null) as Label
		if fl != null and tr != null:
			var max_w: float = maxf(0.0, (tr.size.x if tr.size.x > 10.0 else 460.0) - 6.0)
			fl.size.x = max_w * v
			fl.color = Color(0.95, 0.24, 0.55).lerp(Color(1.0, 0.66, 0.16), v * 0.7)
		if pl != null:
			pl.text = "%d%%" % clampi(int(round(v * 100.0)), 0, 100)
	, from_r, to_r, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
