extends Node
# Scena d'avvio. Il gioco è disegnato in una "tela" a bassa risoluzione (circa 640x360),
# poi ingrandito di un numero intero di volte: così la pixel art resta nitida su ogni schermo.
# L'interfaccia (vita, tasti a schermo, menu) è invece disegnata alla risoluzione piena.

var mondo: SubViewport
var stanza: Stanza
var hud: Hud
var menu: Menu
var sogno := 1
var bot: Bot
var titolo: Titolo
var dialogo: Dialogo   # riga 35: riquadro dei dialoghi e introduzione

var _vista: TextureRect
var _filtro: ColorRect
var _velo: ColorRect
var _scritta_velo: Label
var _scala := 3.0
var _in_transizione := false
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
var _ultima_ondata := -1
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

func mostra_titolo() -> void:
	# Il gioco resta in pausa dietro, in penombra; la musica continua a pieno volume.
	Partita.attiva = false
	get_tree().paused = true
	Suoni.imposta_tensione(0)
	hud.visible = false
	hud.in_pausa(true)
	titolo.mostra()
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 0.45, 0.8)
	Rapporto.evento("titolo", {"partita": Partita.descrizione()})


func continua_partita() -> void:
	await _entra(true)


func nuovo_sogno() -> void:
	await _entra(false)


# Gli strumenti delle foto (strumenti/) entrano come «Nuovo sogno» ma scrivono in user://strumenti/: i salvataggi, la
# crescita e la memoria veri di chi gioca restano come sono (revisione 62, grave 15).
func entra_per_strumento() -> void:
	Salvataggio.usa_cartella(Salvataggio.CARTELLA_STRUMENTI)
	Crescita.introduzione_vista = true   # le foto partono dal gioco, non dalle pagine dell'introduzione
	await _entra(false)


func _entra(riprendi: bool) -> void:
	if _in_transizione:
		return
	_in_transizione = true
	titolo.nascondi()
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.3)
	await tw.finished
	var frase := "Il Dormiente ti sogna."
	var prima_volta := false   # riga 35: il primissimo sogno comincia con l'introduzione
	# Revisione 62 (grave 2): entrando dal titolo la scena riparte pulita; rifugio e altare li rimette il salvataggio.
	in_rifugio = false
	in_area_segreta = false
	_ritorno = {}
	punto_riposo = null
	# Revisione 62 (01 C-06): anche a ondate finite si riprende lo stesso sogno (prima ne partiva uno nuovo).
	if riprendi and Partita.esiste():
		sogno = int(Partita.dati.get("sogno", 1))
		# Riga 36: si riprende dal livello raggiunto (salvataggio a metà mondo).
		mondo_attuale = int(Partita.dati.get("mondo", 0))
		livello_attuale = int(Partita.dati.get("livello", 0))
		if not Percorso.esiste(mondo_attuale, livello_attuale):
			mondo_attuale = 0
			livello_attuale = 0
		seme_livello = int(Partita.dati.get("seme", 0))
		livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
		var spedizione := String(Partita.dati.get("spedizione", ""))   # revisione 62 (01 C-05): si era in spedizione
		if spedizione != "":
			var l := Luoghi.costruisci(spedizione, sogno * 100 + 7, true)
			if not l.is_empty():
				livello_attivo = l
		if bool(Partita.dati.get("rifugio", false)):
			vai_al_rifugio(false)   # riga 42: si era nel rifugio (grave 1: riprendere non fa passare un'altra notte)
		else:
			_nuova_stanza(clampi(int(Partita.dati.get("ondata", 1)), 1, Stanza.ONDATE))
			if livello_attivo.has("spedizione"):
				stanza.ondate_attive = false
			if bool(Partita.dati.get("completato", false)):
				stanza.sogno_completato = true
				stanza.set("_penitenza_chiamata", true)
		area_finita_nel_sogno = int(Partita.dati.get("area_finita", -1))
		var r: Variant = Partita.dati.get("riposo", [])
		if r is Array and (r as Array).size() == 2:
			punto_riposo = Vector2(float(r[0]), float(r[1]))   # riga 41: l'altare resta anche dopo un'altra ripresa
		Partita.applica(stanza)
		frase = "Il Dormiente ti sogna ancora."
	else:
		# Nuovo sogno (o quello salvato era già finito): come rinascere, i nemici ricordano.
		# Revisione 62 (scelta 3): introduzione e numero del sogno sono del posto di salvataggio; la memoria dei nemici è una sola.
		prima_volta = not Partita.esiste() and not Crescita.introduzione_vista and not Dispositivo.bot_attivo and not Dispositivo.in_prova
		_al_primo_livello()
		if Partita.esiste() or Memoria.sogni > 0:
			Memoria.nuovo_sogno()
		sogno = int(Partita.dati.get("sogno", Crescita.ultimo_sogno)) + 1 if Partita.esiste() or Crescita.ultimo_sogno > 0 else 1
		_nuova_stanza()
		var sussurri: Array = Dialogo.testi().get("sussurri", [])
		if not sussurri.is_empty() and not prima_volta:
			frase = String(sussurri[sogno % sussurri.size()])   # riga 52: più storia, una frase diversa a ogni sogno
	if prima_volta:
		Crescita.introduzione_vista = true
		Crescita.salva()
		await dialogo.introduzione()
	Rapporto.evento("partita", {"riprende": riprendi, "sogno": sogno, "ondata": stanza.ondata})
	get_tree().paused = false
	hud.visible = true
	hud.in_pausa(false)
	Partita.attiva = true
	_ultima_ondata = stanza.ondata
	Partita.salva(self)
	var tw2 := create_tween()
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	hud.messaggio(frase, 2.4)
	await tw2.finished
	if prima_volta:
		await dialogo.mostra(Dialogo.dialogo("primo_risveglio"))
	_in_transizione = false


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
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.35)
	await tw.finished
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


func _scena_di_partenza() -> void:
	_al_primo_livello()
	in_rifugio = false
	in_area_segreta = false
	_ritorno = {}
	punto_riposo = null


func _al_primo_livello() -> void:
	mondo_attuale = 0
	livello_attuale = 0
	seme_livello = 0
	livello_attivo = {}


func _scordati_il_riposo() -> void:
	punto_riposo = null


func vai_al_rifugio(passa_la_notte: bool = true, come: String = "morte") -> void:
	# Riga 42: il rifugio fra un sogno e l'altro (dopo una morte di chi gioca). Niente ondate: si cresce, si legge il
	# diario, si parla con chi è stato salvato, e dal portale si sceglie il mondo da cui ripartire.
	in_rifugio = true
	in_area_segreta = false
	_ritorno = {}
	var notizie: Array = []
	var notte := {}
	if passa_la_notte and not Dispositivo.in_prova:   # le prove chiamano Rifugio.notte_passata da sé (a caso cambierebbe i materiali)
		notte = Rifugio.notte_passata()   # riga 47a: passa una notte; a volte qualcosa visita il rifugio
		notizie.append("Notte %d al rifugio." % int(notte["notte"]))
		if String(notte["testo"]) != "":
			notizie.append(String(notte["testo"]))
	# Riga 62c: l'ora dell'arrivo e ciò che è successo (giornata e frasi degli ospiti); la notte prima della stanza, così
	# il rifugio si costruisce com'è dopo la notte (letti, ragnatele).
	Rifugio.entra(come if passa_la_notte else "", notte)
	livello_attivo = Livello.costruisci(Rifugio.definizione(), 0)   # riga 46a: com'è adesso (riparazioni)
	_nuova_stanza()
	stanza.ondate_attive = false
	var dono := Scelte.ritira_dono()   # riga 46c: i viandanti aiutati lasciano qualcosa davanti alla porta
	if dono > 0:
		notizie.append("Davanti alla porta qualcuno ha lasciato %d materiali. Un viandante ricorda." % dono)
	if not notizie.is_empty():
		get_tree().call_group("hud", "messaggio", " ".join(notizie), 4.0)


func parti_in_spedizione(id: String) -> void:
	# Riga 47b: una spedizione breve dalla mappa dei sogni. L'uscita in fondo riporta al rifugio (torna_al_rifugio).
	if _in_transizione or not in_rifugio:
		return
	var l := Luoghi.costruisci(id, sogno * 100 + 7)
	if l.is_empty():
		return
	_in_transizione = true
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.5)
	await tw.finished
	in_rifugio = false
	punto_riposo = null   # revisione 62 (05 C-03)
	Luoghi.visita(id)
	livello_attivo = l
	_scritta_velo.text = String(Luoghi.cerca(id).get("nome", ""))
	_scritta_velo.modulate.a = 1.0
	_nuova_stanza(Luoghi.ondata_iniziale())   # più notti sono passate, più forti partono i nemici
	stanza.ondate_attive = false
	Crescita.scrivi_diario("Sono sceso in %s." % String(Luoghi.cerca(id).get("nome", "")).to_lower())
	var tw2 := create_tween()
	tw2.tween_interval(1.0)
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	await tw2.finished
	_in_transizione = false


func torna_al_rifugio() -> void:
	# Riga 47a: da un altare del riposo si torna al rifugio senza morire. Lo zaino arriva a casa, le monete restano;
	# il sogno finisce (come una morte: bisogni nuovi degli ospiti, reliquia e patti sciolti, una notte che passa).
	if _in_transizione or in_rifugio or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var monete := stanza.giocatore.monete
	Rifugio.deposita()
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.6)
	await tw.finished
	Crescita.scrivi_diario("Sono tornato al rifugio con le mie gambe, prima che il sogno mi prendesse.")
	sogno += 1
	Memoria.nuovo_sogno()
	punto_riposo = null
	if mondo_attuale != 0 or livello_attuale != 0 or in_area_segreta:
		in_area_segreta = false
		_ritorno = {}
		_al_primo_livello()
	_scritta_velo.text = "Torni al rifugio prima dell'alba."
	_scritta_velo.modulate.a = 1.0
	vai_al_rifugio(true, "ritorno")
	stanza.giocatore.monete = monete
	stanza.giocatore.armi_cambiate.emit()
	if Partita.attiva:
		Partita.salva(self)
	Rapporto.conta("ritorni_al_rifugio")
	var tw2 := create_tween()
	tw2.tween_interval(1.2)
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	await tw2.finished
	_in_transizione = false


var carboncino := 0.0   # riga 46d: quanto il mondo è disegnato a carboncino adesso (0-1)
var momenti_cupi := 0   # per le prove


func momento_cupo(secondi: float = 3.5) -> void:
	# Riga 46d (spunti da This War of Mine): quando succede qualcosa di grave (un ospite se ne va, un gradino di crudeltà)
	# il mondo per qualche secondo si spegne in un disegno a carboncino, poi torna.
	momenti_cupi += 1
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


func rifai_rifugio() -> void:
	# Riga 46a: una stanza riparata: il rifugio si rifà com'è adesso, chi gioca resta dov'era (con quello che aveva).
	if not in_rifugio or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	var g := stanza.giocatore
	var dove := g.global_position
	var verso := g.verso
	var porta := _cosa_porta(g)
	livello_attivo = Livello.costruisci(Rifugio.definizione(), 0)
	_nuova_stanza()
	stanza.ondate_attive = false
	var nuovo := stanza.giocatore
	nuovo.global_position = dove
	nuovo.verso = verso
	_porta_con_te(porta)


func parti_dal_rifugio(mondo: int) -> void:
	if _in_transizione or not in_rifugio:
		return
	_in_transizione = true
	var porta := _cosa_porta(stanza.giocatore) if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore) else {}
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.5)
	await tw.finished
	in_rifugio = false
	punto_riposo = null   # revisione 62 (05 C-03): gli altari valgono per il loro livello
	mondo_attuale = clampi(mondo, 0, maxi(0, Percorso.mondi().size() - 1))
	livello_attuale = 0
	seme_livello = sogno * 100
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_scritta_velo.text = Percorso.nome(mondo_attuale, livello_attuale)
	_scritta_velo.modulate.a = 1.0
	_nuova_stanza()
	_porta_con_te(porta)   # scelta 1 di Vincenzo: le monete del rifugio partono con te
	Rapporto.conta("partenze_dal_rifugio")
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	await _togli_velo()


func passa_livello() -> void:
	# Riga 36: dal varco al livello dopo, dietro il velo col nome del livello. Chi gioca porta con sé vita, energia,
	# munizioni e arma; la memoria dei nemici segue da sola (Memoria). Dopo l'ultimo livello il sogno è finito: si
	# ricomincia dal primo, un sogno più avanti.
	if _in_transizione or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var g := stanza.giocatore
	var porta := _cosa_porta(g)
	var dopo := Percorso.prossimo(mondo_attuale, livello_attuale)
	Rifugio.deposita()   # riga 46a: superato un livello, i materiali dello zaino sono al sicuro
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.5)
	await tw.finished
	if dopo.x < 0:
		dopo = Vector2i(0, 0)
		sogno += 1
		Memoria.sogno_completato()
		Memoria.nuovo_sogno()
		porta = {"monete": porta["monete"]}   # sogno nuovo: si riparte da capo, le monete restano (si perdono solo morendo)
	mondo_attuale = dopo.x
	livello_attuale = dopo.y
	seme_livello = sogno * 100 + livello_attuale
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_scritta_velo.text = Percorso.nome(mondo_attuale, livello_attuale)
	_scritta_velo.modulate.a = 0.0
	var tw1 := create_tween()
	tw1.tween_property(_scritta_velo, "modulate:a", 1.0, 0.5)
	_nuova_stanza()
	_porta_con_te(porta)
	hud.messaggio(String(Percorso.livello(mondo_attuale, livello_attuale).get("nome", "")), 2.5)   # copre quello del varco
	punto_riposo = null   # gli altari valgono per il loro livello
	livelli_passati += 1
	Rapporto.conta("livelli_passati")
	Rapporto.evento("livello", {"mondo": mondo_attuale, "livello": livello_attuale, "sogno": sogno})
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	await tw1.finished
	var tw2 := create_tween()
	tw2.tween_interval(1.2)
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	await tw2.finished
	_in_transizione = false


func entra_area_segreta(nome: String, porta: Vector2) -> void:
	# Riga 38: oltre la porta dei sigilli, un livello a parte (area segreta). Si ricorda da dove si viene per tornarci.
	if _in_transizione or in_area_segreta or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	_in_transizione = true
	var g := stanza.giocatore
	_ritorno = {"mondo": mondo_attuale, "livello": livello_attuale, "seme": seme_livello, "porta": porta, "ondata": stanza.ondata,
			"completato": stanza.sogno_completato}
	_ritorno.merge(_cosa_porta(g))
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.5)
	await tw.finished
	_scritta_velo.text = "Oltre la porta dei sigilli"
	_scritta_velo.modulate.a = 1.0
	livello_attivo = Livello.costruisci(Livello.carica(nome), sogno * 100 + 77)
	livello_attivo["ritorno"] = true
	in_area_segreta = true
	_nuova_stanza()
	_porta_con_te(_ritorno)
	Rapporto.evento("area_segreta", {"nome": nome, "sogno": sogno})
	await _togli_velo()


func torna_dall_area_segreta() -> void:
	if _in_transizione or not in_area_segreta:
		return
	_in_transizione = true
	var porta := _cosa_porta(stanza.giocatore)
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.5)
	await tw.finished
	_scritta_velo.text = ""
	in_area_segreta = false
	mondo_attuale = int(_ritorno.get("mondo", 0))
	livello_attuale = int(_ritorno.get("livello", 0))
	seme_livello = int(_ritorno.get("seme", 0))
	livello_attivo = Percorso.costruisci(mondo_attuale, livello_attuale, seme_livello)
	_nuova_stanza(int(_ritorno.get("ondata", 1)))
	if bool(_ritorno.get("completato", false)):
		stanza.sogno_completato = true
		stanza.set("_penitenza_chiamata", true)
	if _ritorno.has("porta"):
		stanza.giocatore.position = (_ritorno["porta"] as Vector2) + Vector2(40, 0)
		stanza.giocatore.camera.reset_smoothing()
	_porta_con_te(porta)
	_ritorno = {}
	area_finita_nel_sogno = sogno   # si esce solo col boss battuto (l'uscita resta chiusa finché è vivo)
	await _togli_velo()


# Revisione 62 (grave 3, scelta 1 di Vincenzo): fra una stanza e l'altra dello stesso sogno si porta tutto ciò che chi
# gioca ha addosso: vita, energia, munizioni, monete, fiasche (si riempiono solo all'altare), pozioni in corso, rinascita.
func _cosa_porta(g: Giocatore) -> Dictionary:
	return {"vita": g.vita, "energia": g.energia, "munizioni": g.munizioni.duplicate(), "monete": g.monete, "fiasche": g.fiasche,
			"effetti": g.effetti.duplicate(true), "rinascita_usata": bool(g.get("_rinascita_usata")),
			"uccisi_reliquia": int(g.get("_uccisi_reliquia"))}   # revisione 62 (04 C-05): la reliquia conta per tutto il sogno


func _porta_con_te(d: Dictionary) -> void:
	if d.is_empty() or not is_instance_valid(stanza) or not is_instance_valid(stanza.giocatore):
		return
	var nuovo := stanza.giocatore
	if d.has("vita"):
		nuovo.vita = clampi(int(d["vita"]), 1, nuovo.vita_massima())
		nuovo.energia = float(d["energia"])
		nuovo.munizioni = (d["munizioni"] as Dictionary).duplicate()
		nuovo.fiasche = clampi(int(d["fiasche"]), 0, nuovo.fiasche_massime())
		nuovo.effetti = (d["effetti"] as Dictionary).duplicate(true)
		nuovo.set("_rinascita_usata", bool(d["rinascita_usata"]))
	if d.has("uccisi_reliquia"):
		nuovo.set("_uccisi_reliquia", int(d["uccisi_reliquia"]))
	nuovo.monete = int(d.get("monete", nuovo.monete))
	nuovo.armi_cambiate.emit()


func _togli_velo() -> void:
	var tw2 := create_tween()
	tw2.tween_interval(0.8)
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.6)
	await tw2.finished
	_in_transizione = false


func finale(nome: String, al_titolo: bool = true) -> void:
	# Riga 40: il finale scelto alla soglia: pagine sul nero, titoli di coda, poi il ciclo dopo (più duro) dal titolo.
	if _in_transizione:
		return
	_in_transizione = true
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 1.2)
	await tw.finished
	Rapporto.evento("finale", {"nome": nome, "sogno": sogno})
	await dialogo.mostra_pagine(Finale.pagine(nome))
	Finale.conclude(nome)
	Crescita.scrivi_diario("Ho visto un finale: %s." % String(Finale.FINALI.get(nome, nome)))
	_in_transizione = false
	if al_titolo:
		Partita.cancella()
		_al_primo_livello()
		mostra_titolo()
	else:
		var tw2 := create_tween()
		tw2.tween_property(_velo, "color:a", 0.0, 0.6)
		await tw2.finished


func ricomincia_stanza() -> void:
	# Stessa stanza da capo (per il bot), senza contare un nuovo sogno.
	_nuova_stanza()


func ricomincia_con_velo(testo: String = "") -> void:
	# Come ricomincia_stanza, ma dietro il velo nero con una scritta: senza, chi guardava il bot lo vedeva
	# "teletrasportarsi" all'inizio della stanza a ogni prova (segnalazione di Vincenzo del 26/11/2026).
	if _in_transizione:
		ricomincia_stanza()
		return
	_in_transizione = true
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.35)
	await tw.finished
	_scritta_velo.text = testo
	_scritta_velo.modulate.a = 1.0 if testo != "" else 0.0
	ricomincia_stanza()
	await get_tree().create_timer(0.7).timeout
	var tw2 := create_tween()
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.3)
	tw2.parallel().tween_property(_velo, "color:a", 0.0, 0.4)
	await tw2.finished
	_in_transizione = false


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


func _nuova_stanza(ondata_iniziale: int = 1) -> void:
	if stanza != null:
		Suoni.stanza_tolta()
		stanza.queue_free()
	stanza = Stanza.new()
	Sogno.continua(sogno)   # riga 34; revisione 62 (01 C-09): riparte solo quando cambia il numero del sogno
	stanza.livello = livello_attivo
	stanza.ondata = ondata_iniziale   # riprendendo un sogno: i caduti tornano già con l'esperienza di quell'ondata
	mondo.add_child(stanza)
	stanza.giocatore.morto.connect(_su_morte)
	hud.collega(stanza, sogno)


var _riscaldo_finito := false
var livello_attivo: Dictionary = {}   # livello costruito dai dati (fase 14.1); vuoto = la stanza di prova
var mondo_attuale := 0     # riga 36: dove si è nella strada della partita (Percorso)
var livello_attuale := 0
var seme_livello := 0
var livelli_passati := 0
var in_area_segreta := false   # riga 38
var in_rifugio := false   # riga 42
var _origine_bot := ""
var punto_riposo: Variant = null   # riga 41: l'ultimo altare del riposo (Continua riparte da lì); morendo si perde
var _ritorno: Dictionary = {}
var area_finita_nel_sogno := -1   # revisione 62, scelta 7: battuto il Custode, la porta dei sigilli dorme fino al sogno dopo
var giri_interrotti := 0   # giri delle zone interrotti perché la stanza è cambiata (per le prove)
signal riscaldo_finito


func _giro_delle_zone() -> void:
	# Dietro il velo nero la telecamera passa un attimo da ogni zona: il telefono prepara lì i disegni, le luci e le
	# texture del sotterraneo e della galleria. Prima la prima discesa nel sotterraneo dava tre scatti di fila
	# (92, 117 e 73 ms sul Pixel, rapporto della 0.1.49).
	# La stanza può cambiare durante il giro (il bot e le prove partono subito): si tiene quella di partenza e, se viene
	# sostituita, il giro si interrompe senza toccare quella nuova (revisione di Gemini, issue #11).
	var la_stanza: Stanza = stanza
	var occhio := Camera2D.new()
	mondo.add_child(occhio)
	occhio.make_current()
	la_stanza.call("_sagome_per_zona", true)
	for z: Array in la_stanza.zone_foto():
		occhio.global_position = (z[1] as Vector2) + Vector2(0, -60)
		await get_tree().process_frame
		if not is_instance_valid(la_stanza) or la_stanza != stanza:
			giri_interrotti += 1
			break
	if is_instance_valid(la_stanza) and la_stanza == stanza:
		la_stanza.call("_sagome_per_zona", false)
	if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore):
		stanza.giocatore.camera.make_current()
		stanza.giocatore.camera.reset_smoothing()
	occhio.queue_free()
	_riscaldo_finito = true
	riscaldo_finito.emit()


func _titolo_dopo_il_riscaldo() -> void:
	# La schermata iniziale arriva dopo mezzo secondo di gioco acceso dietro il velo e dopo il giro delle zone.
	# Riga 48: intanto c'è la schermata d'avvio (Avvio); il titolo arriva quando chi gioca la tocca.
	avvio = Avvio.new()
	add_child(avvio)
	await get_tree().create_timer(0.6).timeout
	if not _riscaldo_finito:
		await riscaldo_finito
	get_tree().paused = true   # pronto: la stanza dietro si ferma (nessun nemico si muove mentre si guarda l'avvio)
	avvio.pronto = true
	await avvio.finito
	mostra_titolo()


var avvio: Avvio


func _riscalda() -> void:
	# Mostra subito, dietro il velo nero, gli effetti che compariranno più tardi:
	# il dispositivo li prepara ora e non a metà di un combattimento.
	var dove := Stanza.INIZIO + Vector2(0, -130)
	Effetti.scoppio(stanza, dove, Color(1, 0.9, 0.7), 4, 30.0, 0.2, 100.0, true)
	Effetti.scoppio(stanza, dove, Color(0.5, 0.5, 0.5), 4, 30.0, 0.2, 100.0, false)
	var sfera := Proiettile.new()
	sfera.position = dove
	sfera.set("_vita", 0.25)
	stanza.add_child(sfera)
	# Anche i tiri di chi gioca, la freccia dei nemici e le munizioni a terra.
	for i in 4:
		var tiro := Proiettile.new()
		tiro.tipo = ["magia_eroe", "dardo", "freccia_eroe", "freccia"][i]
		tiro.position = dove + Vector2(20.0 + 14.0 * i, 0.0)
		stanza.add_child(tiro)
		tiro.set("_vita", 0.25)   # dopo add_child: _ready dà a ogni tipo la sua durata
	# Catena e attacco della sega a pendolo (linea e poligono illuminati): prima comparivano solo in galleria
	# e il telefono preparava lì il loro disegno, con uno scatto di 133 ms.
	var catena := Line2D.new()
	catena.width = 2.0
	catena.light_mask = Effetti.L_DAVANTI
	catena.points = PackedVector2Array([dove, dove + Vector2(0, 20)])
	var attacco := Polygon2D.new()
	attacco.polygon = PackedVector2Array([dove + Vector2(-7, -4), dove + Vector2(7, -4), dove + Vector2(4, 3)])
	attacco.light_mask = Effetti.L_DAVANTI
	for pezzo: Node2D in [catena, attacco]:
		stanza.add_child(pezzo)
		get_tree().create_timer(0.5).timeout.connect(pezzo.queue_free)
	var pacco := Raccoglibile.new()
	pacco.position = dove + Vector2(-30.0, 0.0)
	stanza.add_child(pacco)
	pacco.set("_t", Raccoglibile.DURATA - 0.3)
	# Lampo bianco del colpo ricevuto, scia della spada e frammenti dei barili.
	Effetti.lampo(stanza.giocatore.sprite, 0.3)
	stanza.giocatore.call("_fendente")
	var barile := Rompibile.new()
	barile.silenzioso = true
	barile.position = dove + Vector2(40, 0)
	stanza.add_child(barile)
	barile.subisci(9, dove, 0.0)
	# Tutte le torce accese con le ombre per qualche fotogramma, poi si torna alla regola normale.
	stanza.riscalda_luci(0.6)
	# Fogli che compaiono solo più avanti (il mimic quando si apre un forziere, le pozioni lasciate dai nemici) e la
	# cenere dei nemici battuti: sul Pixel il primo mimic e il primo bottino davano scatti di 66 e 98 ms.
	for i in Bottino.TIPI_POZIONE.size() + 1:
		var s := SpriteAnimato.new()
		s.carica("mimic" if i == 0 else "pozione_" + String(Bottino.TIPI_POZIONE[i - 1]))
		s.position = dove + Vector2(-60.0 - 16.0 * i, 0.0)
		s.modulate.a = 0.02
		stanza.add_child(s)
		get_tree().create_timer(0.5).timeout.connect(s.queue_free)
	Effetti.cenere(stanza, dove, 6)
	# Issue #22 (Pixel, 0.1.90: FPS a 36-46 nei primi 20 s di partita): anche i fogli e gli oggetti arrivati con le
	# righe 11-45 (creature, boss, NPC, altari, monete, essenza, piume e ascia) si preparano qui, dietro il velo.
	var fogli := ["penitenza", "granchio", "pesce_abissale", "medusa", "tentacolo", "collo_idra", "corpo_idra", "gigante",
			"arpia", "corvo", "ascia_lancio", "monete", "braciere", "piedistallo", "candele", "libri", "libreria",
			"velata", "protagonista", "munizioni_frecce", "munizioni_dardi", "ossa", "ossa_mucchio", "maceria",
			# riga 62c: arredi del rifugio (la prima volta che si entra non devono fermare il gioco)
			"tavolo_crescita", "banco_mercante", "letto", "letto_disfatto", "panca", "sgabello", "incudine", "credenza",
			"leggio_libro", "barile_mele", "rastrelliera_armi", "mensola_bottiglie", "secchio", "pentola", "candela_alta",
			"cassetta_mele", "focolare"]   # controllo da capo: fantasmi, resti, bottino, macerie
	for i in fogli.size():
		var f := SpriteAnimato.new()
		f.carica(String(fogli[i]))
		f.position = dove + Vector2(-60.0 - 12.0 * i, -20.0)
		f.modulate.a = 0.02
		stanza.add_child(f)
		get_tree().create_timer(0.5).timeout.connect(f.queue_free)
	for cosa: String in ["essenza", "monete"]:
		var r := Raccoglibile.new()
		r.cosa = cosa
		r.position = dove + Vector2(60.0, 0.0)
		stanza.add_child(r)
		r.set("_t", Raccoglibile.DURATA - 0.3)
	for tipo_tiro: String in ["piuma", "ascia_eroe"]:
		var t := Proiettile.new()
		t.tipo = tipo_tiro
		t.position = dove + Vector2(80.0, 0.0)
		stanza.add_child(t)
		t.set("_vita", 0.25)
	for materiale: String in ["carne", "ossa", "metallo", "legno"]:
		Effetti.impatto(stanza, dove, materiale, 1.0, 0.3)
	_giro_delle_zone()
	# L'anteprima del menu si prepara ora: aprire la pausa la prima volta non dà più uno scatto.
	menu.prepara_vetrina()
	# Tutti i pezzi del manichino per un attimo: i loro shader sono pronti prima di cambiare aspetto.
	if stanza.giocatore.sprite.has_method("riscalda"):
		stanza.giocatore.sprite.call("riscalda")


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


func _su_morte() -> void:
	if _in_transizione:
		# Revisione 62 (06 C-07): morti durante un'altra transizione (dietro il velo): si aspetta che finisca, poi si
		# rinasce se è ancora quel giocatore e se è ancora a terra. Prima la morte si perdeva e restava a terra per sempre.
		var caduto: Giocatore = stanza.giocatore if is_instance_valid(stanza) else null
		while _in_transizione:
			await get_tree().process_frame
		if caduto == null or not is_instance_valid(caduto) or not is_instance_valid(stanza) or stanza.giocatore != caduto \
				or caduto.stato != Giocatore.Stato.MORTO:
			return
	_in_transizione = true
	var chi := ""
	if is_instance_valid(stanza) and is_instance_valid(stanza.giocatore):
		var c: Variant = stanza.giocatore.get("_colpito_da")
		if c is Nemico and is_instance_valid(c):
			chi = (c as Nemico).nome_da_mostrare()
	var riassunto := Sogno.riassunto(chi)   # riga 34: le statistiche di fine sogno
	var del_bot := Dispositivo.bot_attivo or Dispositivo.in_prova   # revisione 62 (grave 10): deciso adesso, non dopo il velo
	# Riga 46d: la pagina della morte raccontata (chi, quanto, com'era il sogno).
	var com_era := {"nebbia": " C'era una nebbia che non lasciava vedere le mani.", "pioggia": " Pioveva, dentro la pietra.",
		"sangue": " Il cielo sanguinava.", "silenzio": " Non si sentiva niente, nemmeno il mio cuore."}
	Crescita.scrivi_diario("Sono caduto%s, dopo %d minuti.%s" % [" per mano di " + chi if chi != "" else "", int(Sogno.secondi() / 60.0),
			String(com_era.get(Sogno.meteo, ""))])
	sogno += 1
	Rapporto.evento("nuovo_sogno", {"sogno": sogno})
	var tw := create_tween()
	tw.tween_property(_velo, "color:a", 1.0, 0.6)
	await tw.finished
	_scritta_velo.text = riassunto + "\n\nIl Dormiente ti sogna di nuovo."
	Memoria.nuovo_sogno()
	var frase := Scelte.frase_del_risveglio() if Scelte.attive() else ""   # riga 46c: il Non Narrato ricorda quello che ha fatto
	if frase != "":
		_scritta_velo.text += "\n" + frase
	var persi := 0 if del_bot and not Dispositivo.bot_attivo and not Dispositivo.in_prova else Rifugio.perdi_zaino()   # riga 46a (bot fermato nel velo: lo zaino di chi gioca non si tocca)
	if persi > 0:
		_scritta_velo.text += "\nNello zaino avevi %d materiali: sono rimasti laggiù." % persi
	var al_rifugio := not del_bot   # riga 42: chi gioca si risveglia nel rifugio
	punto_riposo = null   # riga 41: morendo si rinasce all'inizio del mondo, non all'altare
	if mondo_attuale != 0 or livello_attuale != 0 or in_area_segreta:
		in_area_segreta = false
		_ritorno = {}
		_al_primo_livello()   # riga 36: morendo si ricomincia dal primo livello (le prove e il bot non passano di qui)
	if al_rifugio:
		vai_al_rifugio()
	else:
		_nuova_stanza()
	stanza.giocatore.inginocchia(3.2)   # riga 13b: ci si risveglia in ginocchio, appoggiati alla spada; al primo comando ci si alza
	if Partita.attiva:
		_ultima_ondata = stanza.ondata
		Partita.salva(self)
	var tw2 := create_tween()
	tw2.tween_property(_scritta_velo, "modulate:a", 1.0, 0.4)
	tw2.tween_interval(2.6)   # riga 34: il tempo di leggere le statistiche
	tw2.tween_property(_scritta_velo, "modulate:a", 0.0, 0.4)
	tw2.tween_property(_velo, "color:a", 0.0, 0.7)
	await tw2.finished
	_in_transizione = false
