extends "res://script/principale/riscaldo.gd"
# Scena d'avvio. Il gioco è disegnato in una "tela" a bassa risoluzione (circa 640x360),
# poi ingrandito di un numero intero di volte: così la pixel art resta nitida su ogni schermo.
# L'interfaccia (vita, tasti a schermo, menu) è invece disegnata alla risoluzione piena.

# avvio, titolo, pausa, bot: la scena d'avvio

var bot: Bot
var _al_titolo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().quit_on_go_back = false
	Bot.ripara_se_interrotto()  # se l'ultima volta il bot non ha finito, rimette le scelte di chi gioca

	var fondo := ColorRect.new()
	fondo.color = Color(0.027, 0.024, 0.043)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fondo)

	mondo = SubViewport.new()
	mondo.process_mode = Node.PROCESS_MODE_PAUSABLE
	mondo.disable_3d = true
	mondo.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	mondo.snap_2d_transforms_to_pixel = true
	mondo.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	mondo.gui_disable_input = true
	add_child(mondo)

	# Bagliore: un quarto della tela, legge l'immagine del mondo (del fotogramma prima: niente ritorno su sé stesso,
	# perché il bagliore si somma solo nella vista, dopo).
	bagliore = SubViewport.new()
	bagliore.disable_3d = true
	bagliore.render_target_update_mode = SubViewport.UPDATE_DISABLED
	bagliore.gui_disable_input = true
	add_child(bagliore)
	_bagliore_quadro = TextureRect.new()
	_bagliore_quadro.texture = mondo.get_texture()
	_bagliore_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bagliore_quadro.stretch_mode = TextureRect.STRETCH_SCALE
	_bagliore_quadro.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var materiale_bagliore := ShaderMaterial.new()
	materiale_bagliore.shader = load("res://shader/bagliore.gdshader")
	materiale_bagliore.set_shader_parameter("immagine", mondo.get_texture())
	_bagliore_quadro.material = materiale_bagliore
	bagliore.add_child(_bagliore_quadro)

	_vista = TextureRect.new()
	_vista.texture = mondo.get_texture()
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.stretch_mode = TextureRect.STRETCH_SCALE
	_vista.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vista)

	# Filtro "palette fissa": ultimo passaggio sulla tela del gioco.
	var strato := CanvasLayer.new()
	strato.layer = 100
	mondo.add_child(strato)
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://shader/palette.gdshader")
	materiale.set_shader_parameter("lut", load("res://arte/ambiente/lut_palette.png"))
	_filtro = ColorRect.new()
	_filtro.material = materiale
	_filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato.add_child(_filtro)

	hud = Hud.new()
	hud.pausa_richiesta.connect(_pausa_da_utente)
	add_child(hud)

	var strato_velo := CanvasLayer.new()
	strato_velo.layer = 15
	add_child(strato_velo)
	_velo = ColorRect.new()
	_velo.color = Color(0.027, 0.024, 0.043, 1.0)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strato_velo.add_child(_velo)
	# La frase del risveglio sta sopra il velo nero: nell'HUD (sotto il velo) non si vedeva mai.
	_scritta_velo = Label.new()
	_scritta_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scritta_velo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_scritta_velo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_scritta_velo.add_theme_font_size_override("font_size", 34)
	_scritta_velo.add_theme_color_override("font_color", Color(0.82, 0.78, 0.92))
	_scritta_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scritta_velo.modulate.a = 0.0
	strato_velo.add_child(_scritta_velo)

	menu = Menu.new()
	menu.chiuso.connect(_riprendi)
	menu.bot_richiesto.connect(avvia_bot)
	menu.bot_partita_richiesto.connect(func() -> void: avvia_bot(["partita"], "menu"))
	menu.titolo_richiesto.connect(torna_al_titolo)
	add_child(menu)

	titolo = Titolo.new()
	titolo.continua.connect(continua_partita)
	titolo.nuovo_sogno.connect(nuovo_sogno)
	titolo.impostazioni.connect(func() -> void: menu.apri(true))
	titolo.sviluppatore.connect(func() -> void: menu.apri_sviluppatore(true))   # riga 62d
	titolo.bot.connect(avvia_bot)
	titolo.esci.connect(func() -> void: get_tree().quit())
	add_child(titolo)
	dialogo = Dialogo.new()
	add_child(dialogo)
	Lingua.applica()   # riga 45b
	Impostazioni.cambiata.connect(func(chiave: String) -> void:
		if chiave == "gioco/lingua":
			Lingua.applica())
	hud.add_child(Consigli.new())   # riga 44
	if Partita.esiste():
		sogno = int(Partita.dati.get("sogno", 1))

	_materiale_vista = ShaderMaterial.new()
	_materiale_vista.shader = load("res://shader/vista.gdshader")
	get_window().size_changed.connect(_ridimensiona)
	Impostazioni.cambiata.connect(_su_impostazione)
	_applica_testo()
	_ridimensiona()
	Dispositivo.profilo_cambiato.connect(_applica_profilo)
	_applica_profilo()
	_applica_vista()
	Effetti.applica_velocita()
	_nuova_stanza()
	_riscalda()
	Rapporto.contesto = _contesto
	Rapporto.velo_chiuso = velo_chiuso
	Rapporto.evento("avvio", {"sogno": sogno, "comandi": Controlli.nome_modo()})

	if Dispositivo.in_prova:
		var codice := load("res://test/prova.gd") as GDScript
		if codice == null or not codice.can_instantiate():
			# Revisione 62 (06 C-21): un errore di scrittura nella prova la fermava senza dirlo e il gioco restava acceso.
			print("PROVA FALLITA: test/prova.gd non si legge (errore di scrittura)")
			print("PROVA FINE falliti: 1")
			get_tree().quit(1)
			return
		add_child(codice.new())
	elif not argomenti_bot().is_empty():
		get_tree().create_timer(1.5).timeout.connect(func() -> void: avvia_bot(fasi_da_argomenti(argomenti_bot()), "avvio"))
	else:
		# Chi gioca parte dalla schermata iniziale (Continua / Nuovo sogno). Prima mezzo secondo a gioco acceso
		# dietro il velo nero: gli effetti di _riscalda devono disegnarsi, altrimenti il telefono li prepara a metà partita.
		_titolo_dopo_il_riscaldo()
		return

	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_property(_velo, "color:a", 0.0, 0.6)
	hud.messaggio("Il Dormiente ti sogna.", 2.4)


func _process(_delta: float) -> void:
	if Crescita.momento_cupo and not _in_transizione and not Dispositivo.bot_attivo:
		Crescita.momento_cupo = false
		if not Dispositivo.in_prova:
			momento_cupo()   # riga 46d: qualcosa di grave è appena successo (le prove lo chiamano da sé)
	# A ogni nuova ondata la partita si salva (Continua riparte da lì).
	if Partita.attiva and Engine.get_process_frames() % 180 == 0:
		for nome_traguardo: String in Traguardi.controlla():   # riga 45
			hud.messaggio("Traguardo: %s" % nome_traguardo, 3.0)
	if Partita.attiva and is_instance_valid(stanza) and stanza.ondata != _ultima_ondata:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)


# ------------------------------------------------------------------ schermata iniziale

func continua_partita() -> void:
	await _entra(true)


# Gli strumenti delle foto (strumenti/) entrano come «Nuovo sogno» ma scrivono in user://strumenti/: i salvataggi, la
# crescita e la memoria veri di chi gioca restano come sono (revisione 62, grave 15).
func entra_per_strumento() -> void:
	Salvataggio.usa_cartella(Salvataggio.CARTELLA_STRUMENTI)
	Crescita.introduzione_vista = true   # le foto partono dal gioco, non dalle pagine dell'introduzione
	await _entra(false)


func torna_al_titolo() -> void:
	# Dal menu di pausa: si salva il sogno e si torna alla schermata iniziale (il gioco resta in pausa).
	if Partita.attiva:
		Partita.salva(self)
	_al_titolo = true
	menu.chiudi()
	_al_titolo = false
	mostra_titolo()


func chiudi_velo(secondi: float = 0.3) -> void:
	# Riga 46 (rapporti del Pixel 0.1.104): il bot cambia le impostazioni grafiche all'inizio e le rimette alla fine;
	# il telefono prepara gli effetti nuovi (circa 95 alla volta, scatti di 100-150 ms): si fa dietro il velo nero.
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_velo, "color:a", 1.0, secondi)
	await tw.finished


func apri_velo(secondi: float = 0.4) -> void:
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_velo, "color:a", 0.0, secondi)
	await tw.finished


func dopo_il_bot() -> void:
	# Il bot ha finito (o è stato fermato): stanza pulita e di nuovo il titolo, da cui si riprende il proprio sogno.
	while _in_transizione:   # revisione 62 (grave 10): fermato durante un velo o una morte, si aspetta che finisca
		await get_tree().process_frame
	_in_transizione = true
	_scena_di_partenza()
	await _vela(0.35)
	_nuova_stanza()
	_in_transizione = false
	mostra_titolo()


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_WM_GO_BACK_REQUEST:
		if is_instance_valid(avvio):   # riga 48: sulla schermata d'avvio Indietro sveglia come un tocco
			if avvio.pronto:
				avvio.premi()
			return
		if is_node_ready() and titolo.visible and not menu.aperto:
			if titolo.indietro():
				get_tree().quit()
			return
		_pausa_da_utente()
	elif cosa == NOTIFICATION_APPLICATION_PAUSED:
		# Il gioco va in secondo piano: al ritorno lo si trova in pausa (e il bot si ferma).
		if bot != null and bot.in_corso:
			bot.ferma()
		elif is_node_ready() and not menu.aperto and not titolo.visible and not Dispositivo.in_prova and not is_instance_valid(avvio) \
				and not lettura_in_corso():
			_alterna_pausa()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("pausa"):
		_pausa_da_utente()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("debug"):
		Impostazioni.scrivi("gioco/debug", not Impostazioni.leggi("gioco/debug"))


func _pausa_da_utente() -> void:
	# Mentre gioca il bot, la pausa di chi tiene in mano il telefono lo ferma.
	if is_instance_valid(avvio):
		return   # riga 48: sulla schermata d'avvio niente pausa
	if bot != null and bot.in_corso:
		bot.ferma()
		return
	if titolo.visible:
		if menu.aperto and not menu.indietro():   # riga 62d: Indietro torna su di un livello, poi chiude
			menu.chiudi()
		return
	if menu.aperto and menu.indietro():
		return
	if lettura_in_corso() and not menu.aperto:
		return   # revisione 62 (06 C-06, 07 C-03): dialoghi, scelte e mappa fermano già il gioco; il menu sopra lo farebbe ripartire
	_alterna_pausa()


func lettura_in_corso() -> bool:
	# Un dialogo, una scelta, l'introduzione o la mappa dei sogni: il gioco è già fermo e i tocchi vanno a loro.
	return (is_instance_valid(dialogo) and dialogo.aspetta_chi_gioca()) or get_tree().get_first_node_in_group("mappa_sogni") != null


static func argomenti_bot() -> PackedStringArray:
	# Argomenti dell'avvio del bot (issue #13): sul computer `-- --bot` o `-- --bot-partita`, sulla Odin
	# `am start ... --es nonnarrato_bot partita` (vedi CLAUDE.md). Si guardano anche gli argomenti prima di "--".
	var tutti := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	# Su Android Godot scarta command_line_params (attività esportata): l'extra "nonnarrato_bot" lo legge il plugin.
	if Dispositivo.avvio_bot == "partita":
		tutti.append("--bot-partita")
	elif Dispositivo.avvio_bot != "":
		tutti.append("--bot")
	return tutti if tutti.has("--bot") or tutti.has("--bot-partita") else PackedStringArray()


static func fasi_da_argomenti(argomenti: PackedStringArray) -> Array:
	# "--bot-partita" oppure "--bot --fasi=partita": solo la partita vera, senza prove tecniche (issue #13).
	if argomenti.has("--bot-partita"):
		return ["partita"]
	for a: String in argomenti:
		if a.begins_with("--fasi="):
			return Array(a.trim_prefix("--fasi=").split(",", false))
	return []


func avvia_bot(fasi: Array = [], origine: String = "menu") -> Bot:
	# origine (issue #22): "menu" (tasto del menu o del titolo), "avvio" (riga di comando o extra Android).
	_origine_bot = origine
	if bot != null and bot.in_corso:
		return bot
	if bot != null:
		bot.queue_free()
	if Partita.attiva:
		Partita.salva(self)   # il sogno di chi gioca resta salvato: dopo il bot si riprende dal titolo
	Partita.attiva = false
	if titolo.visible:
		titolo.nascondi()
		get_tree().paused = false
		hud.visible = true
		hud.in_pausa(false)
		create_tween().tween_property(_velo, "color:a", 0.0, 0.4)
	bot = Bot.new()
	bot.solo_fasi = fasi
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--durata-partita="):
			bot.durata_partita = float(a.trim_prefix("--durata-partita="))
		elif a.begins_with("--seme="):
			bot.seme = int(a.trim_prefix("--seme="))
	_scena_di_partenza()   # revisione 62 (grave 12): il bot parte sempre dalla stanza di prova, anche dal rifugio
	add_child(bot)
	if not Dispositivo.in_prova:
		bot.avvia()
	return bot


func _alterna_pausa() -> void:
	if menu.aperto:
		menu.chiudi()
	else:
		get_tree().paused = true
		hud.in_pausa(true)
		Suoni.in_pausa(true)
		menu.apri()
		Rapporto.evento("pausa")


func _riprendi() -> void:
	if titolo.visible or _al_titolo:
		titolo.riprendi_focus()   # menu aperto dalla schermata iniziale: si torna lì, il gioco resta in pausa
		return
	if not lettura_in_corso():   # revisione 62 (06 C-06): un dialogo o la mappa ancora aperti tengono fermo il gioco
		get_tree().paused = false
	hud.in_pausa(false)
	Suoni.in_pausa(false)


func _su_impostazione(chiave: String) -> void:
	if chiave in ["schermo/scala", "schermo/adatta", "schermo/proporzioni", "grafica/risoluzione"]:
		_ridimensiona()
	elif chiave == "acc/testo":
		_applica_testo()
		_ridimensiona()
	if chiave.begins_with("schermo/") or chiave in ["grafica/filtro", "grafica/nitidezza", "acc/daltonismo"]:
		_applica_vista()
	if chiave == "acc/velocita":
		Effetti.applica_velocita()


func _applica_testo() -> void:
	# Grandezza di testi e interfaccia (accessibilità): ingrandisce tutto ciò che non è il mondo di gioco.
	if not Dispositivo.in_prova:
		get_window().content_scale_factor = clampf(Impostazioni.leggi("acc/testo"), 0.8, 1.5)


var _origine_bot := ""
func velo_chiuso() -> bool:
	# Schermo tutto nero (cambio di stanza, rinascita, avvio): i fotogrammi lenti lì chi gioca non li vede.
	return _velo != null and _velo.color.a > 0.99


func _contesto() -> Dictionary:
	# Cosa succede in partita: finisce nel rapporto accanto a ogni fotogramma lento.
	if not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return {}
	var g := stanza.giocatore
	return {
		"stato": Giocatore.Stato.keys()[g.stato],
		"x": roundi(g.position.x),
		"y": roundi(g.position.y),
		"torce_con_ombra": stanza.torce_con_ombra(),
		"nemici": get_tree().get_nodes_in_group("nemici").size(),
		"menu": menu.aperto,
		"foto_figura": int(g.sprite.get("disegni")) if "disegni" in g.sprite else 0,
		"bot": bot.fase_nome if bot != null and bot.in_corso else "",
	}
