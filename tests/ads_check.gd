extends Node
## Anuncios con el anuncio simulado (sin internet ni AdMob), con ventana:
## godot --path . res://tests/ads_check.tscn -- --demo-tienda --ads-test

var fails := 0


func check(c: bool, msg: String) -> void:
	print(("OK   " if c else "FAIL ") + msg)
	if not c:
		fails += 1


func _ready() -> void:
	await get_tree().process_frame
	check(Economy.demo and Ads.simulate, "demostración con anuncio simulado")
	check(Ads.for_this_player(), "sin Premium ve anuncios")
	check(Ads.rewarded_available() and Economy.ads_left() > 0, "hay video con premio")
	var c0 := Economy.coins()
	Ads.show_rewarded()
	var msg: String = await Ads.reward_finished
	check(msg == "" and Economy.coins() == c0 + Economy.ad_coins(), "el video da %d monedas" % Economy.ad_coins())
	Ads.matches_since_ad = 1
	Ads.maybe_interstitial()
	check(not Ads.showing, "con 1 partida no sale el de pantalla completa")
	Ads.matches_since_ad = Ads.INTERSTITIAL_EVERY
	Ads.maybe_interstitial()
	check(Ads.showing, "a las %d partidas sale el de pantalla completa" % Ads.INTERSTITIAL_EVERY)
	var shown: bool = await Ads.finished
	check(shown and Ads.matches_since_ad == 0 and not Ads.showing, "termina y vuelve a contar")
	Economy.status["premium"] = true
	check(not Ads.for_this_player(), "con Premium no hay anuncios")
	print("TODO BIEN" if fails == 0 else "FALLAS: %d" % fails)
	get_tree().quit(fails)
