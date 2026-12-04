class_name Hud
extends "res://script/hud/contenuti.gd"
# Interfaccia sopra il gioco: vita, tasti a schermo (solo se si gioca col tocco),
# messaggi e la schermata di debug con FPS e dati del dispositivo.

# costruzione e fotogramma: la classe Hud

signal pausa_richiesta


static func tremolio(tipo: String, t: float) -> float:
	# Riga 58: -1..1, come una fiammella. Tre onde di velocità diverse e una fase per ogni icona (dal nome), così le
	# icone accanto non respirano tutte insieme.
	var f := float(tipo.hash() % 628) * 0.01
	return 0.5 * sin(t * 9.0 + f) + 0.3 * sin(t * 15.7 + f * 2.3) + 0.2 * sin(t * 4.1 + f * 0.7)


static func disegna_icona(c: CanvasItem, tipo: String, centro: Vector2, colore: Color) -> void:
	# Icone semplici disegnate a mano, leggibili a 16 pixel.
	if colore.get_luminance() > 0.12:   # non per le ombre nere sotto le icone
		# Riga 58: un piccolo alone caldo che vibra come una fiamma e la luce dell'icona che sale e scende un poco.
		var tr := tremolio(tipo, Time.get_ticks_msec() * 0.001)
		# Alone caldo (non grigio: revisione), con un cuore più chiaro; la fiamma cambia il raggio, non solo la forza.
		var caldo := colore.lerp(Color(1.0, 0.62, 0.3), 0.45)
		c.draw_circle(centro, 9.0 + 1.6 * tr, Color(caldo, colore.a * (0.07 + 0.03 * tr)))
		c.draw_circle(centro, 5.0 + 0.8 * tr, Color(caldo.lightened(0.2), colore.a * (0.08 + 0.04 * tr)))
		colore = colore.lightened(0.07 * tr) if tr > 0.0 else colore.darkened(-0.05 * tr)
	match tipo:
		"vita":
			var r := 6.0
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r), centro + Vector2(r, 0),
					centro + Vector2(0, r), centro + Vector2(-r, 0)]), colore)
		"stamina":
			c.draw_polyline(PackedVector2Array([centro + Vector2(2, -7), centro + Vector2(-3, 1), centro + Vector2(2, 0),
					centro + Vector2(-2, 7)]), colore, 2.2)
		"respiro":
			c.draw_arc(centro, 5.5, 0.0, TAU, 16, colore, 2.0)
			c.draw_circle(centro + Vector2(-2, -2), 1.4, colore)
		"monete":
			# Riga 42: due monete sovrapposte.
			c.draw_circle(centro + Vector2(-2, 2), 4.5, colore)
			c.draw_circle(centro + Vector2(2, -2), 4.5, colore)
			c.draw_arc(centro + Vector2(2, -2), 4.5, 0.0, TAU, 12, FONDO, 1.0)
		"fiasca":
			# Riga 41: una fiasca panciuta col collo stretto.
			c.draw_circle(centro + Vector2(0, 2), 5.0, colore)
			c.draw_rect(Rect2(centro + Vector2(-1.5, -7), Vector2(3, 5)), colore)
			c.draw_rect(Rect2(centro + Vector2(-2.5, -8), Vector2(5, 1.5)), colore)
		"sogno":
			c.draw_circle(centro, 6.5, colore)
			c.draw_circle(centro + Vector2(3.2, -2.2), 5.6, FONDO)
		"magia":
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(2, -2), centro + Vector2(7, 0),
					centro + Vector2(2, 2), centro + Vector2(0, 7), centro + Vector2(-2, 2), centro + Vector2(-7, 0),
					centro + Vector2(-2, -2)]), colore)
		"dardi":
			# Dardo di balestra: corto e grosso, punta larga, coda squadrata.
			c.draw_line(centro + Vector2(-4, 4), centro + Vector2(2, -2), colore, 3.2)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(6, -6), centro + Vector2(-1, -4), centro + Vector2(4, 1)]), colore)
			c.draw_line(centro + Vector2(-6, 2), centro + Vector2(-2, 6), colore, 2.2)
		"ascia":
			# Ascia da lancio: manico corto in diagonale, lama a mezzaluna in cima.
			c.draw_line(centro + Vector2(-6, 6), centro + Vector2(3, -3), colore, 2.0)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(5, -6), centro + Vector2(7, -1),
					centro + Vector2(6, 3), centro + Vector2(2, -2)]), colore)
		"frecce":
			# Freccia: asta lunga e sottile, punta piccola, due penne a tacca sulla coda (non una seconda punta).
			c.draw_line(centro + Vector2(-7, 7), centro + Vector2(5, -5), colore, 1.4)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(7, -7), centro + Vector2(2, -5.5), centro + Vector2(5.5, -2)]), colore)
			c.draw_line(centro + Vector2(-8, 4), centro + Vector2(-5, 7), colore, 1.4)
			c.draw_line(centro + Vector2(-6, 2), centro + Vector2(-3, 5), colore, 1.4)


var _t_debug := 0.0
func _ready() -> void:
	layer = 10
	add_to_group("hud")  # i nemici ci scrivono le loro frasi
	_carica_disposizione()   # riga 45b
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)

	# Velo scuro sfumato dietro l'angolo in alto a sinistra: sopra una torcia accesa le scritte piccole non si leggevano
	# (controllo da giocatore, 0.1.23).
	_velo = TextureRect.new()
	var sfumatura := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.02, 0.68))
	g.set_color(1, Color(0.0, 0.0, 0.02, 0.0))
	sfumatura.gradient = g
	sfumatura.fill = GradientTexture2D.FILL_RADIAL
	sfumatura.fill_from = Vector2(0.0, 0.0)
	sfumatura.fill_to = Vector2(1.0, 1.0)
	sfumatura.width = 128
	sfumatura.height = 64
	_velo.texture = sfumatura
	_velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_velo.stretch_mode = TextureRect.STRETCH_SCALE
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false   # riga 48a (Vincenzo: niente sfondo nero sotto l'HUD): si legge col contorno e l'ombra delle scritte
	_radice.add_child(_velo)

	_gruppo = Control.new()
	_gruppo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(_gruppo)
	_barre = Barre.new()
	_barre.size = Vector2(Barre.X + Barre.LARGO, _barre.altezza())
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_barre)
	_risorse = Risorse.new()
	_risorse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_risorse)
	_pozioni = Pozioni.new()
	_pozioni.size = Vector2(132, 30)
	_pozioni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_pozioni)
	_oggetto = _etichetta(15, TESTO)
	_oggetto.modulate.a = 0.0
	_gruppo.add_child(_oggetto)

	_debug = _etichetta(14, Color(0.86, 0.9, 0.86))
	var sfondo := StyleBoxFlat.new()
	sfondo.bg_color = Color(0.02, 0.02, 0.04, 0.6)
	sfondo.set_content_margin_all(8)
	sfondo.set_corner_radius_all(6)
	_debug.add_theme_stylebox_override("normal", sfondo)
	_radice.add_child(_debug)

	_messaggio = _etichetta(GRANDEZZA_MESSAGGIO, TESTO)
	_messaggio.add_theme_constant_override("outline_size", 7)
	# Riga 48a (Vincenzo: niente sfondo nero sotto le scritte): al posto della fascia scura, contorno più spesso e ombra
	# morbida, così si legge anche sopra i mattoni chiari e i lampadari.
	_messaggio.add_theme_constant_override("outline_size", 9)
	_messaggio.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_messaggio.add_theme_constant_override("shadow_offset_y", 2)
	_messaggio.add_theme_constant_override("shadow_outline_size", 12)
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.modulate.a = 0.0
	_radice.add_child(_messaggio)

	# Didascalie dei suoni (accessibilità): in alto a destra sotto la pausa, ognuna larga quanto il suo testo. Prima
	# erano fasce larghe metà schermo in alto al centro e coprivano il messaggio e la scritta del bot (issue #8).
	_didascalie = VBoxContainer.new()
	_didascalie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_didascalie.alignment = BoxContainer.ALIGNMENT_BEGIN
	_didascalie.add_theme_constant_override("separation", 4)
	_radice.add_child(_didascalie)

	_crea_touch()
	get_viewport().size_changed.connect(_disponi)
	Controlli.modo_cambiato.connect(func(_tocco: bool) -> void: _aggiorna_touch())
	Impostazioni.cambiata.connect(func(_chiave: String) -> void: _disponi())
	_disponi()


func _process(delta: float) -> void:
	_scopri_sotto_i_tasti()
	_barre.avanza(delta)
	var kh_r := scala_hud()
	var y_risorse := _barre.altezza_visibile() + 10.0 * kh_r
	if absf(_risorse.position.y - y_risorse) > 0.01:
		_risorse.position.y = y_risorse
		_oggetto.position.y = y_risorse + 28.0 * kh_r
	if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var g := _stanza.giocatore
		_barre.imposta("stamina", g.stamina / Giocatore.STAMINA_MASSIMA)
		_barre.imposta("respiro", g.respiro / Giocatore.RESPIRO_MASSIMO)
		_barre.esausto = g.get("_esausto")
		if not g.effetti.is_empty() or not _pozioni.voci.is_empty():
			var voci: Array = []
			for tipo: String in Bottino.TIPI_POZIONE:
				if g.effetti.has(tipo):
					var e: Dictionary = g.effetti[tipo]
					voci.append([tipo, float(e["forza"]), float(e["tempo"]) / maxf(0.1, float(e["durata"]))])
			_pozioni.voci = voci
			_pozioni.queue_redraw()
	if _pulsanti.has("ancora") and is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		(_pulsanti["ancora"]["nodo"] as TouchScreenButton).visible = _stanza.giocatore.in_forza
	if _pulsanti.has("fantasma"):
		(_pulsanti["fantasma"]["nodo"] as TouchScreenButton).visible = Crescita.fantasma > 0
	if _pulsanti.has("fiasca") and is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var gf := _stanza.giocatore
		(_pulsanti["fiasca"]["nodo"] as TouchScreenButton).visible = gf.fiasche > 0 and gf.vita < gf.vita_massima()
	# "Afferra" serve solo accanto a una cassa, a una leva o a un forziere, e dice cosa fa.
	if _pulsanti.has("afferra"):
		var cosa := ""
		if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
			cosa = _stanza.giocatore.cosa_vicina()
		var tasto := _pulsanti["afferra"]["nodo"] as TouchScreenButton
		tasto.visible = cosa != ""
		if cosa != "":
			_scrivi_tasto("afferra", cosa)
	if not _debug.visible:
		return
	_t_debug -= delta
	if _t_debug > 0.0:
		return
	_t_debug = 0.25
	var fps := Engine.get_frames_per_second()
	var righe := PackedStringArray()
	righe.append("NonNarrato %s   %d FPS (%.1f ms)" % [
		ProjectSettings.get_setting("application/config/version", "?"), fps, 1000.0 / maxf(1.0, fps)])
	righe.append_array(Dispositivo.righe_debug())
	var ombre := 0
	if is_instance_valid(_stanza):
		ombre = _stanza.torce_con_ombra()
	righe.append("Tela %dx%d ×%s   torce con ombra: %d" % [_tela.x, _tela.y, str(snappedf(_scala, 0.01)), ombre])
	righe.append("Comandi: %s %s" % [Controlli.nome_modo(), Controlli.controller])
	if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var g := _stanza.giocatore
		righe.append("%s  pos %d,%d  vel %d,%d" % [
			Giocatore.Stato.keys()[g.stato], roundi(g.position.x), roundi(g.position.y), roundi(g.velocity.x), roundi(g.velocity.y)])
	righe.append("Rapporto in Download: %s" % Rapporto.esito_download)
	_debug.text = "\n".join(righe)


# ------------------------------------------------------------------ controlli per le prove (issue #8)
