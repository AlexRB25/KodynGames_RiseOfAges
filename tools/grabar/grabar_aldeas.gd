## Grabaciones para redes (no va en el juego: tools/* está excluido de la exportación).
## 4 bots (mexica, maya, purépecha, zapoteca) en un mapa sin niebla, sin HUD.
##   -- --grabar=recorrido : pasa por la ciudad de cada civilización ya crecida (≈5 s cada una)
##   -- --grabar=timelapse : la aldea mexica a los 0, 2, 5, 10 y 18 minutos
## Uso: Godot --path . --fixed-fps 30 --write-movie out.avi res://tools/grabar/grabar_aldeas.tscn -- --grabar=recorrido
extends Node

const CIVS := ["mexica", "maya", "purepecha", "zapoteca"]
const POR_CIV := 5.0
const SALTOS := [0.0, 120.0, 180.0, 300.0, 480.0]   # segundos de juego que se adelantan antes de cada toma
const POR_TOMA := 4.0

var game: Game
var modo := "recorrido"
var t := 0.0
var _listo := false
var _paso := -1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grabar="):
			modo = a.get_slice("=", 1)
	Setup.players = []
	for i in CIVS.size():
		Setup.players.append({"name": CIVS[i].capitalize(), "civ": CIVS[i], "team": i + 1, "color": i, "bot": true, "difficulty": "normal"})
	Setup.local_player = 0
	Setup.map_size = "mediano"
	Setup.map_type = "valle"
	Setup.seed_value = 777
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)


func _ocultar_ui() -> void:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	for n in get_tree().root.find_children("*", "Control", true, false):
		if n.get_parent() is CanvasLayer or n.get_parent() == game:
			n.visible = false


func _preparar() -> void:
	game.fog.reveal_all = true
	game._update_fog()
	game.camera.edge_scroll = false
	game.camera.pitch = deg_to_rad(40.0)
	game.camera.dist = 26.0
	game.camera.target_dist = 26.0
	if modo == "recorrido":
		game.run_seconds(900.0)
	_listo = true


func _process(delta: float) -> void:
	t += delta
	if not _listo:
		if t > 1.5 and game.camera:
			_preparar()
		return
	_ocultar_ui()
	var cam := game.camera
	if modo == "recorrido":
		var i := int((t - 1.5) / POR_CIV)
		if i >= CIVS.size():
			get_tree().quit()
			return
		if i != _paso:
			_paso = i
			var c := game.main_center(i)
			if c:
				cam.focus(c.center())
			cam.yaw = deg_to_rad(30.0 + 70.0 * i)
		cam.yaw += delta * 0.18
		cam.dist = lerpf(30.0, 20.0, fmod(t - 1.5, POR_CIV) / POR_CIV)
		cam.target_dist = cam.dist
		cam._apply()
	else:
		var i := int((t - 1.5) / POR_TOMA)
		if i >= SALTOS.size():
			get_tree().quit()
			return
		if i != _paso:
			_paso = i
			game.run_seconds(SALTOS[i])
			game._update_fog()
			var c := game.main_center(0)
			if c:
				cam.focus(c.center())
			cam.yaw = deg_to_rad(45.0)
		cam.yaw += delta * 0.12
		cam.dist = 28.0
		cam.target_dist = 28.0
		cam._apply()
