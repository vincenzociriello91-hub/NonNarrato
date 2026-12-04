extends Node
# Principale, parte comune (riga 63, passo 4: file diviso in una catena, ogni file estende il precedente).
# Qui: vista: ridimensiona, filtro, bagliore, HDR, carboncino.

var mondo: SubViewport
var hud: Hud
var _vista: TextureRect
var _filtro: ColorRect
var _scala := 3.0
var _materiale_vista: ShaderMaterial
var bagliore: SubViewport               # tela piccola delle parti luminose (vedi shader/bagliore.gdshader)
var _bagliore_quadro: TextureRect
# Riga 56c: con Forward+ e il profilo "hdr" l'immagine del mondo passa da un viewport HDR ("luce"): il mondo resta
# identico, solo le parti quasi bianche (fuochi, magie) vanno oltre il bianco e il motore ci fa il glow (shader/luce_hdr).
# Il glow del 2D passa dal disegno 3D del motore: mondo 3D suo (vuoto), una Camera3D e lo sfondo "canvas".
var hdr_attivo := false
var luce_hdr: SubViewport
var _luce_quadro: TextureRect
var _ambiente_hdr: Environment
var carboncino := 0.0   # riga 46d: quanto il mondo è disegnato a carboncino adesso (0-1)


func momento_cupo(secondi: float = 3.5) -> void:
	# Riga 46d (spunti da This War of Mine): quando succede qualcosa di grave (un ospite se ne va, un gradino di crudeltà)
	# il mondo per qualche secondo si spegne in un disegno a carboncino, poi torna.
	Rapporto.conta("momenti_cupi")
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)   # anche mentre un dialogo tiene fermo il gioco
	tw.tween_method(_imposta_carboncino, carboncino, 1.0, 0.6)
	tw.tween_interval(maxf(0.0, secondi - 1.8))
	tw.tween_method(_imposta_carboncino, 1.0, 0.0, 1.2)


func _imposta_carboncino(v: float) -> void:
	var prima := carboncino
	carboncino = v
	if _materiale_vista != null:
		_materiale_vista.set_shader_parameter("carboncino", v)
	if (prima <= 0.0) != (v <= 0.0):
		_applica_vista()   # senza materiale il carboncino non si vedrebbe (e a zero si torna senza, se non serve)


func schermo_da_mondo(punto: Vector2) -> Vector2:
	# Un punto del mondo in unità dell'interfaccia (dove cade sullo schermo): serve ai tasti a schermo.
	var nel_mondo := mondo.get_canvas_transform() * punto   # in pixel di gioco ("dimensione")
	return _vista.position + nel_mondo * (_vista.size / _filtro.size)


func _ridimensiona() -> void:
	var finestra := get_window().size
	if finestra.x <= 0 or finestra.y <= 0:
		return
	var interna := Dispositivo.risoluzione_interna(finestra)
	_scala = interna["scala"]
	var dimensione: Vector2i = interna["dimensione"]
	var resa: Vector2i = interna["resa"]
	var area: Vector2i = interna["area"]
	# Figure in doppia definizione (0.1.37): i fogli "_x2" e la figura viva a 192 pixel, nel mondo disegnato al doppio.
	var densita: int = interna["densita"]
	if densita != SpriteAnimato.densita_figure:
		SpriteAnimato.densita_figure = densita
		get_tree().call_group(SpriteAnimato.GRUPPO_DENSE, "aggiorna_densita")
		SpriteAnimato.aggiorna_tele(get_tree())
	# Il mondo si disegna a "resa" ma mostra sempre "dimensione" pixel di gioco
	# (risoluzione interna più bassa = meno pixel da calcolare, poi il filtro lo ingrandisce).
	mondo.size = resa
	mondo.size_2d_override = dimensione if resa != dimensione else Vector2i.ZERO
	mondo.size_2d_override_stretch = resa != dimensione
	if luce_hdr != null:
		luce_hdr.size = resa
		_luce_quadro.size = Vector2(resa)
	# Unità dell'interfaccia -> pixel veri dello schermo.
	var visibile := get_viewport().get_visible_rect().size
	var fattore := float(finestra.x) / maxf(1.0, visibile.x)
	var mostrata := Vector2(dimensione) * _scala
	var bordo := (Vector2(finestra) - Vector2(area)) * 0.5
	_vista.position = bordo / fattore
	_vista.size = mostrata / fattore
	_filtro.position = Vector2.ZERO
	_filtro.size = Vector2(dimensione)
	bagliore.size = Vector2i(maxi(8, dimensione.x / 4), maxi(8, dimensione.y / 4))
	_bagliore_quadro.size = Vector2(bagliore.size)
	Rapporto.grafica("finestra", [finestra.x, finestra.y])
	Rapporto.grafica("risoluzione_interna", [dimensione.x, dimensione.y])
	Rapporto.grafica("resa", [resa.x, resa.y])
	Rapporto.grafica("scala", snappedf(_scala, 0.01))
	Rapporto.grafica("densita_figure", densita)
	hud.misure(dimensione, _scala)
	_applica_vista()


func _applica_vista() -> void:
	# Filtro di ingrandimento (nitido, liscio, SGSR), luminosità, contrasto e correzione dei colori.
	if _vista == null or _materiale_vista == null:
		return
	var filtro := ["nitido", "liscio", "sgsr", "fsr"].find(Impostazioni.leggi("grafica/filtro"))
	var intera := is_equal_approx(_scala, roundf(_scala)) and mondo.size_2d_override == Vector2i.ZERO
	if intera:
		filtro = 0   # a scala intera il pixel pieno è già la ricostruzione perfetta: gli altri filtri non servono
	var daltonismo := ["no", "protanopia", "deuteranopia", "tritanopia"].find(Impostazioni.leggi("acc/daltonismo"))
	var luce: float = Impostazioni.leggi("schermo/luminosita")
	var contrasto: float = Impostazioni.leggi("schermo/contrasto")
	var forza_bagliore: int = int(Dispositivo.profilo.get("bagliore", 0))
	var toni: bool = Dispositivo.profilo.get("toni", false)
	var serve := filtro > 0 or daltonismo > 0 or not is_equal_approx(luce, 1.0) or not is_equal_approx(contrasto, 1.0) \
			or forza_bagliore > 0 or toni or carboncino > 0.0 or hdr_attivo
	_vista.material = _materiale_vista if serve else null
	bagliore.render_target_update_mode = SubViewport.UPDATE_ALWAYS if forza_bagliore > 0 else SubViewport.UPDATE_DISABLED
	(_bagliore_quadro.material as ShaderMaterial).set_shader_parameter("raggio", 1.6 if forza_bagliore >= 2 else 1.0)
	_materiale_vista.set_shader_parameter("bagliore_tex", bagliore.get_texture())
	_materiale_vista.set_shader_parameter("bagliore", [0.0, 0.9, 1.25][clampi(forza_bagliore, 0, 2)])
	_materiale_vista.set_shader_parameter("toni", toni)
	_materiale_vista.set_shader_parameter("hdr", hdr_attivo)
	_materiale_vista.set_shader_parameter("sorgente", luce_hdr.get_texture() if hdr_attivo else mondo.get_texture())
	_vista.texture = luce_hdr.get_texture() if hdr_attivo else mondo.get_texture()
	_materiale_vista.set_shader_parameter("filtro", maxi(0, filtro))
	_materiale_vista.set_shader_parameter("nitidezza", lerpf(1.0, 3.0, Impostazioni.leggi("grafica/nitidezza")))
	_materiale_vista.set_shader_parameter("gamma_scelta", luce)
	_materiale_vista.set_shader_parameter("contrasto", contrasto)
	_materiale_vista.set_shader_parameter("daltonismo", maxi(0, daltonismo))
	Rapporto.grafica("filtro_vista", ["nitido", "liscio", "sgsr", "fsr"][maxi(0, filtro)] if serve else "nessuno")


func _applica_profilo() -> void:
	_filtro.visible = Dispositivo.profilo.get("palette", true)
	_applica_hdr()
	_ridimensiona()   # la doppia definizione delle figure cambia la resa; poi bagliore e colori del film (_applica_vista)


static func hdr_possibile() -> bool:
	# Riga 56c: solo con Forward+ (con Compatibility e Mobile il mondo resta come prima).
	return RenderingServer.get_current_rendering_method() == "forward_plus"


func _applica_hdr() -> void:
	var si := hdr_possibile() and bool(Dispositivo.profilo.get("hdr", false))
	if si and luce_hdr == null:
		luce_hdr = SubViewport.new()
		luce_hdr.name = "LuceHDR"
		luce_hdr.use_hdr_2d = true
		luce_hdr.world_3d = World3D.new()   # un mondo 3D vuoto solo per il glow: quello della finestra (HUD, menu) non si tocca
		luce_hdr.gui_disable_input = true
		luce_hdr.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(luce_hdr)
		move_child(luce_hdr, mondo.get_index() + 1)   # si disegna subito dopo il mondo, nello stesso fotogramma
		_luce_quadro = TextureRect.new()
		_luce_quadro.texture = mondo.get_texture()
		_luce_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_luce_quadro.stretch_mode = TextureRect.STRETCH_SCALE
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/luce_hdr.gdshader")
		_luce_quadro.material = m
		luce_hdr.add_child(_luce_quadro)
		var camera := Camera3D.new()
		luce_hdr.add_child(camera)
		camera.current = true
		_ambiente_hdr = Environment.new()
		_ambiente_hdr.background_mode = Environment.BG_CANVAS
		_ambiente_hdr.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_ambiente_hdr.glow_enabled = true
		_ambiente_hdr.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		_ambiente_hdr.glow_hdr_threshold = 1.0   # solo ciò che supera il bianco
		_ambiente_hdr.glow_hdr_scale = 1.0
		_ambiente_hdr.glow_bloom = 0.0
		for i in 7:
			_ambiente_hdr.set_glow_level(i, LIVELLI_GLOW[i])
		luce_hdr.world_3d.environment = _ambiente_hdr
	if luce_hdr != null:
		luce_hdr.render_target_update_mode = SubViewport.UPDATE_ALWAYS if si else SubViewport.UPDATE_DISABLED
		_ambiente_hdr.glow_intensity = GLOW_FORZA[clampi(int(Dispositivo.profilo.get("bagliore", 1)), 0, 2)]
	hdr_attivo = si
	Rapporto.grafica("hdr", si)


const LIVELLI_GLOW := [0.0, 1.0, 0.6, 0.25, 0.0, 0.0, 0.0]   # aloni stretti attorno al cuore dei fuochi (la fiamma resta visibile)
const GLOW_FORZA := [0.0, 0.5, 0.75]                 # dal profilo "bagliore": no, leggero, forte
