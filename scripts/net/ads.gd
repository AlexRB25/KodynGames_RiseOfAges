extends Node
## Anuncios (autoload "Ads"), copiado de Zombie War. Solo para quien NO tiene el
## Game Pass Premium de la temporada:
## - Entre partidas: uno de pantalla completa cada INTERSTITIAL_EVERY partidas, al
##   volver a la pantalla principal (nunca a media partida ni en el tutorial).
## - Con premio: el jugador decide ver un video y gana monedas. Las entrega Supabase
##   (roa_ad_reward, supabase/anuncios.sql), que pone el tope diario; el juego no suma nada.
## Dónde se muestran:
## - Android/iOS: AdMob con el plugin de Poing Studios v5.1 (addons/admob), con el
##   aviso de consentimiento de Google (UMP). Solo en el AAB (perfil "Android Play", Gradle).
## - Web: anuncios de Google para juegos HTML5 (H5 Games Ads, de AdSense), si hay
##   "web_client" en la configuración.
## - PC: ninguno.
## - "simulate": true (o --ads-test): un anuncio falso de 3 s para probar el flujo.
## La configuración está en "ads" dentro de res://data/online.json (docs/ANUNCIOS.md).

signal finished(shown: bool)               # pantalla completa terminado (o no había)
signal reward_finished(message: String)    # "" si se entregó el premio

const INTERSTITIAL_EVERY := 3
const SIMULATED_SEC := 3.0
const ADMOB_TEST_IDS := {
	"android_interstitial": "ca-app-pub-3940256099942544/1033173712",
	"android_rewarded": "ca-app-pub-3940256099942544/5224354917",
	"ios_interstitial": "ca-app-pub-3940256099942544/4411468910",
	"ios_rewarded": "ca-app-pub-3940256099942544/1712485313",
}

var config := {}
var simulate := false
var matches_since_ad := 0
var showing := false

var _backend := ""          # "admob", "web", "sim" o "" (sin anuncios)
var _admob_interstitial: Object
var _admob_rewarded: Object
var _web_poll := false
var _sim_layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if DisplayServer.get_name() == "headless":
		return
	_load_config()
	simulate = simulate or "--ads-test" in OS.get_cmdline_user_args()
	if simulate:
		_backend = "sim"
	elif OS.has_feature("web") and String(config.get("web_client", "")) != "":
		_setup_web()
	elif OS.has_feature("android") or OS.has_feature("ios"):
		_setup_admob()


func _load_config() -> void:
	if not FileAccess.file_exists(Account.CONFIG_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(Account.CONFIG_PATH).trim_prefix("﻿"))
	if data is Dictionary and data.get("ads") is Dictionary:
		config = data["ads"]
		simulate = config.get("simulate", false)


## Lo llama la partida al empezar (no cuenta el tutorial).
func match_started() -> void:
	matches_since_ad += 1


## ¿Este jugador ve anuncios? Sin Premium, y en una plataforma con anuncios.
func for_this_player() -> bool:
	return _backend != "" and not Economy.premium()


func rewarded_available() -> bool:
	return _backend == "sim" or _backend == "web" or (_backend == "admob" and _admob_rewarded != null)


## Al volver a la pantalla principal: muestra el de pantalla completa si ya tocaba.
func maybe_interstitial() -> void:
	if not for_this_player() or showing or matches_since_ad < INTERSTITIAL_EVERY:
		return
	matches_since_ad = 0
	_show_interstitial()


## Video con premio. Al terminar emite reward_finished ("" = monedas entregadas).
func show_rewarded() -> void:
	if showing:
		return
	match _backend:
		"sim":
			_simulate(Lang.t("ANUNCIO DE PRUEBA (con premio)"), func() -> void: _grant_reward())
		"web":
			_web_show("reward")
		"admob":
			_admob_show_rewarded()
		_:
			reward_finished.emit(Lang.t("En esta plataforma no hay anuncios"))


func _show_interstitial() -> void:
	match _backend:
		"sim":
			_simulate(Lang.t("ANUNCIO DE PRUEBA"), func() -> void: finished.emit(true))
		"web":
			_web_show("next")
		"admob":
			_admob_show_interstitial()


func _grant_reward() -> void:
	reward_finished.emit(await Economy.ad_reward())


# Silencio mientras se ve el anuncio.
func _begin() -> void:
	showing = true
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), true)


func _end() -> void:
	showing = false
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"), false)


# --- Simulado (pruebas en PC) -------------------------------------------------------

func _simulate(title: String, done: Callable) -> void:
	_begin()
	_sim_layer = CanvasLayer.new()
	_sim_layer.layer = 120
	add_child(_sim_layer)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.05, 0.08)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sim_layer.add_child(bg)
	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 40)
	_sim_layer.add_child(lbl)
	var left := SIMULATED_SEC
	while left > 0.0:
		lbl.text = "%s\n%d" % [title, ceili(left)]
		await get_tree().create_timer(0.25, true, false, true).timeout
		left -= 0.25
	_sim_layer.queue_free()
	_end()
	done.call()


# --- Web: H5 Games Ads ----------------------------------------------------------------

func _setup_web() -> void:
	var test := "on" if config.get("test", true) else "off"
	JavaScriptBridge.eval("""
		(function () {
			if (window.roaAds) return;
			window.roaAds = {state: 'idle', type: ''};
			var s = document.createElement('script');
			s.async = true;
			s.src = 'https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=%s';
			s.setAttribute('data-ad-client', %s);
			s.setAttribute('data-adbreak-test', '%s');
			s.setAttribute('data-ad-frequency-hint', '60s');
			s.crossOrigin = 'anonymous';
			document.head.appendChild(s);
			window.adsbygoogle = window.adsbygoogle || [];
			window.adBreak = window.adConfig = function (o) { window.adsbygoogle.push(o); };
			window.adConfig({preloadAdBreaks: 'on', sound: 'on'});
			window.roaShowAd = function (type) {
				var a = window.roaAds;
				a.state = 'waiting'; a.type = type; a.rewarded = false;
				var o = {
					type: type, name: type === 'reward' ? 'monedas' : 'entre_partidas',
					beforeAd: function () { a.state = 'showing'; },
					afterAd: function () {},
					adBreakDone: function (info) { a.status = info && info.breakStatus; a.state = 'done'; }
				};
				if (type === 'reward') {
					o.beforeReward = function (showAdFn) { showAdFn(); };
					o.adDismissed = function () { a.rewarded = false; };
					o.adViewed = function () { a.rewarded = true; };
				}
				window.adBreak(o);
			};
		})();
	""" % [String(config["web_client"]).uri_encode(), JSON.stringify(config["web_client"]), test], true)
	_backend = "web"


func _web_show(type: String) -> void:
	_begin()
	JavaScriptBridge.eval("window.roaShowAd(%s);" % JSON.stringify(type), true)
	_web_poll = true


func _process(_delta: float) -> void:
	if not _web_poll:
		return
	if JavaScriptBridge.eval("window.roaAds.state", true) != "done":
		return
	_web_poll = false
	var type: String = JavaScriptBridge.eval("window.roaAds.type", true)
	var rewarded: bool = JavaScriptBridge.eval("!!window.roaAds.rewarded", true)
	var status = JavaScriptBridge.eval("String(window.roaAds.status || '')", true)
	JavaScriptBridge.eval("window.roaAds.state = 'idle';", true)
	_end()
	if type == "reward":
		if rewarded:
			_grant_reward()
		else:
			reward_finished.emit(Lang.t("No hay anuncio disponible ahora, intenta más tarde") if status != "viewed" and status != "dismissed"
				else Lang.t("Cerraste el anuncio antes de terminar"))
	else:
		finished.emit(status == "viewed")


# --- Android/iOS: AdMob (plugin de Poing Studios v5.1, addons/admob) ------------------
# Las clases del plugin se buscan por nombre: la Web no lleva el plugin y así el juego
# compila igual sin él.
# Orden: aviso de consentimiento (UMP; solo sale en Europa/Reino Unido y donde la ley
# lo pide) -> MobileAds.initialize -> se cargan los dos anuncios.

func _plugin_script(name: String) -> Script:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == name:
			return load(c["path"])
	return null


func _plugin_class(name: String) -> Object:
	var s := _plugin_script(name)
	return s.new() if s else null


func _unit(kind: String) -> String:
	var key := ("ios_" if OS.has_feature("ios") else "android_") + kind
	if config.get("test", true):
		return ADMOB_TEST_IDS[key]
	return config.get(key, "")


func _setup_admob() -> void:
	var ump := _plugin_script("UserMessagingPlatform")
	var params := _plugin_class("ConsentRequestParameters")
	if _plugin_script("MobileAds") == null:
		return  # plugin no instalado: sin anuncios
	if ump == null or params == null:
		_admob_start()
		return
	var info: Object = ump.get("consent_information")
	info.call("update", params,
		func():
			if info.call("get_is_consent_form_available"):
				ump.call("load_consent_form",
					func(form: Object):
						# 2 = REQUIRED: hay que preguntar antes de mostrar anuncios.
						if int(info.call("get_consent_status")) == 2:
							form.call("show", func(_err): _admob_start())
						else:
							_admob_start(),
					func(_err): _admob_start())
			else:
				_admob_start(),
		func(_err): _admob_start())


func _admob_start() -> void:
	if _backend == "admob":
		return
	var mobile_ads := _plugin_script("MobileAds")
	var conf := _plugin_class("RequestConfiguration")
	if conf:
		conf.set("max_ad_content_rating", "T")  # juego para 13+: nada de anuncios para adultos
		mobile_ads.call("set_request_configuration", conf)
	mobile_ads.call("initialize")
	_backend = "admob"
	_admob_load_interstitial()
	_admob_load_rewarded()


## En Europa la ley pide un botón para cambiar el consentimiento (va en Configuración).
func privacy_options_required() -> bool:
	var ump := _plugin_script("UserMessagingPlatform") if _backend == "admob" else null
	if ump == null:
		return false
	return int(ump.get("consent_information").call("get_privacy_options_requirement_status")) == 2


func show_privacy_options() -> void:
	var ump := _plugin_script("UserMessagingPlatform")
	if ump:
		ump.call("show_privacy_options_form", func(_err): pass)


func _admob_load_interstitial() -> void:
	var loader := _plugin_class("InterstitialAdLoader")
	var cb := _plugin_class("InterstitialAdLoadCallback")
	if loader == null or cb == null or _unit("interstitial") == "":
		return
	cb.set("on_ad_loaded", func(ad: Object): _admob_interstitial = ad)
	cb.set("on_ad_failed_to_load", func(_err): _admob_interstitial = null)
	loader.call("load", _unit("interstitial"), _plugin_class("AdRequest"), cb)


func _admob_load_rewarded() -> void:
	var loader := _plugin_class("RewardedAdLoader")
	var cb := _plugin_class("RewardedAdLoadCallback")
	if loader == null or cb == null or _unit("rewarded") == "":
		return
	cb.set("on_ad_loaded", func(ad: Object): _admob_rewarded = ad)
	cb.set("on_ad_failed_to_load", func(_err): _admob_rewarded = null)
	loader.call("load", _unit("rewarded"), _plugin_class("AdRequest"), cb)


func _admob_callbacks(on_closed: Callable) -> Object:
	var fs := _plugin_class("FullScreenContentCallback")
	fs.set("on_ad_dismissed_full_screen_content", on_closed)
	fs.set("on_ad_failed_to_show_full_screen_content", func(_err): on_closed.call())
	return fs


func _admob_show_interstitial() -> void:
	if _admob_interstitial == null:
		_admob_load_interstitial()
		finished.emit(false)
		return
	var ad := _admob_interstitial
	_admob_interstitial = null
	_begin()
	ad.set("full_screen_content_callback", _admob_callbacks(func():
		_end()
		ad.call("destroy")
		_admob_load_interstitial()
		finished.emit(true)))
	ad.call("show")


func _admob_show_rewarded() -> void:
	if _admob_rewarded == null:
		_admob_load_rewarded()
		reward_finished.emit(Lang.t("No hay anuncio disponible ahora, intenta más tarde"))
		return
	var ad := _admob_rewarded
	_admob_rewarded = null
	var earned := [false]
	_begin()
	ad.set("full_screen_content_callback", _admob_callbacks(func():
		_end()
		ad.call("destroy")
		_admob_load_rewarded()
		if earned[0]:
			_grant_reward()
		else:
			reward_finished.emit(Lang.t("Cerraste el anuncio antes de terminar"))))
	var listener := _plugin_class("OnUserEarnedRewardListener")
	listener.set("on_user_earned_reward", func(_item): earned[0] = true)
	ad.call("show", listener)
