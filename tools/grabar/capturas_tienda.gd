## Capturas para la ficha de Google Play (no va en el juego: tools/* está excluido).
## 4 bots 2 vs 2 en un mapa sin niebla; el jugador 0 también es bot, así su pueblo crece.
## Uso: Godot --path . --resolution 1920x1080 res://tools/grabar/capturas_tienda.tscn -- --salida=C:/ruta/carpeta
extends Node

const CIVS := ["mexica", "maya", "purepecha", "zapoteca"]

var game: Game
var salida := "user://"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--salida="):
			salida = a.get_slice("=", 1)
	Setup.players = []
	for i in CIVS.size():
		Setup.players.append({"name": CIVS[i].capitalize(), "civ": CIVS[i], "team": 1 + i % 2, "color": i, "bot": true, "difficulty": "dificil"})
	Setup.local_player = 0
	Setup.map_size = "mediano"
	Setup.map_type = "valle"
	Setup.seed_value = 4242
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	_tomas()


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _shot(name: String) -> void:
	await _wait(1.2)
	game.hud.notes.visible = false
	await _wait(0.2)
	var path := salida.path_join(name)
	get_viewport().get_texture().get_image().save_png(path)
	print("captura: ", path)


func _look(at: Vector2, dist: float, yaw_deg: float) -> void:
	var cam := game.camera
	cam.focus(at)
	cam.yaw = deg_to_rad(yaw_deg)
	cam.dist = dist
	cam.target_dist = dist
	cam._apply()


## El punto con más militares de equipos enemigos juntos.
func _battle_spot() -> Vector2:
	var best := Vector2.INF
	var best_n := 0
	for u in game.units:
		if not is_instance_valid(u) or u.dead or not u.is_military():
			continue
		var n := 0
		var foes := 0
		for v in game.units:
			if is_instance_valid(v) and not v.dead and v.is_military() and v.pos.distance_to(u.pos) < 7.0:
				n += 1
				if game.is_enemy(u.owner_id, v.owner_id):
					foes += 1
		if foes > 0 and n > best_n and n >= 8:
			best_n = n
			best = u.pos
	print("batalla: ", best_n, " militares")
	return best


func _tomas() -> void:
	await _wait(2.0)
	game.fog.reveal_all = true
	game._update_fog()
	game.camera.edge_scroll = false
	game.camera.pitch = deg_to_rad(42.0)
	if "--batallas" in OS.get_cmdline_user_args():
		# Solo batallas, ya con ejércitos grandes.
		game.run_seconds(960.0)
		for i in 14:
			game.run_seconds(30.0)
			var b := _battle_spot()
			if b != Vector2.INF:
				_look(b, 14.0, 45.0 + 25.0 * i)
				await _shot("5-batalla-%d.png" % i)
		get_tree().quit()
		return
	# Pueblo temprano.
	game.run_seconds(300.0)
	_look(game.main_center(0).center(), 18.0, 45.0)
	await _shot("2-aldea.png")
	# Batallas: cada minuto busca la pelea más grande.
	for i in 10:
		game.run_seconds(60.0)
		var p := _battle_spot()
		if p != Vector2.INF:
			_look(p, 15.0, 45.0)
			await _shot("5-batalla-%d.png" % i)
	# Ciudades: las de las civilizaciones que van más avanzadas.
	var ids := range(CIVS.size())
	ids.sort_custom(func(a, b): return game.players[a].age > game.players[b].age)
	for k in 3:
		var c := game.main_center(ids[k])
		if c:
			_look(c.center(), 22.0, 40.0 + 90.0 * k)
			await _shot("3-ciudad-%s-era%d.png" % [CIVS[ids[k]], game.players[ids[k]].age])
	get_tree().quit()
