class_name Menu
extends "res://script/menu/schede.gd"
# Menu di pausa. A sinistra, sempre visibili: Riprendi, l'anteprima animata del personaggio e i tasti
# per l'aspetto, il bot e il rapporto. A destra le impostazioni, divise in cinque schede che si scelgono
# con le linguette in alto: Gioco, Schermo, Grafica, Audio, Accessibilità (con un controller: LB e RB).
# Il gioco sceglie da solo i valori di partenza in base al dispositivo; ogni scheda ha il suo
# "Ripristina i valori consigliati". Le scelte "Automatica" dicono tra parentesi cosa sta usando.

# costruzione generale, apertura, chiusura e input: la classe Menu

signal bot_richiesto
signal bot_partita_richiesto   # solo la partita vera, senza prove tecniche (issue #13)
signal titolo_richiesto

const SCHEDE := [["gioco", "Gioco"], ["schermo", "Schermo"], ["grafica", "Grafica"], ["audio", "Audio"], ["accessibilita", "Accessibilità"]]
const SCHEDE_SOGNO := [["sogno", "Mappa"], ["crescita", "Crescita"], ["inventario", "Inventario"], ["diario", "Diario"]]   # riga 62d
const SCHEDE_SVILUPPATORE := [["strumenti", "Strumenti e misure"], ["aspetto", "Aspetto e mosse"]]   # riga 62d
var _al_titolo: Button
func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_costruisci()
	_fondo.visible = false
	Impostazioni.cambiata.connect(func(chiave: String) -> void:
		_carica_valori()
		if chiave == "gioco/sviluppatore" and not sviluppatore_aperto() and aperto and vista == "sviluppatore":
			_richiudi_sviluppatore.call_deferred())
	Dispositivo.profilo_cambiato.connect(_carica_valori)
	Dispositivo.audio_cambiato.connect(_carica_valori)
	Equipaggiamento.cambiato.connect(_carica_valori)
	Aggiornatore.cambiato.connect(_su_aggiornatore)
	if not Dispositivo.in_prova and Impostazioni.leggi("gioco/controlla_aggiornamenti"):
		Aggiornatore.controlla.call_deferred()


# ------------------------------------------------------------------ costruzione

func _costruisci() -> void:
	# Riga 62d (issue #37): due livelli soli. In pausa poche voci al centro (Riprendi, Mappa e inventario, Impostazioni,
	# Salva e torna al titolo); ogni voce apre un pannello con «Indietro». Le cose da sviluppatore (bot, aspetto e mosse,
	# debug, misure, dispositivo) stanno in un pannello nascosto, aperto da un gesto segreto (sette tocchi sulla versione,
	# oppure le due levette premute insieme). Riferimenti studiati: Hollow Knight (poche voci, segno sulla scelta),
	# Blasphemous (toni scuri, carattere inciso), Elden Ring (impostazioni a schede leggibili), Clair Obscur (passaggi
	# morbidi), Little Nightmares (l'atmosfera dietro); linee guida Xbox (menu poco profondi, testi semplici).
	_fondo = ColorRect.new()
	_fondo.color = Color(0.01, 0.008, 0.015, 0.78)   # riga 48: la stanza resta appena visibile dietro
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	_fondo.add_child(Stile.atmosfera())   # riga 58: nebbia e braci mosse dal vento dietro il pannello

	var tema := Stile.tema()   # riga 48: lo stesso aspetto di titolo, dialoghi e mappa
	_icone_interruttori(tema)
	_fondo.theme = tema

	# --- Le voci della pausa, al centro.
	_radice = CenterContainer.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(_radice)
	var colonna := VBoxContainer.new()
	colonna.custom_minimum_size = Vector2(460, 0)
	colonna.add_theme_constant_override("separation", 10)
	_radice.add_child(colonna)
	var nome_pausa := Label.new()
	nome_pausa.text = "Pausa"
	Stile.titolo(nome_pausa, 46)
	nome_pausa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	colonna.add_child(nome_pausa)
	var fregio := Stile.ornamento(300.0)
	fregio.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	colonna.add_child(fregio)
	occhio = Occhio.nel_fregio(fregio)   # riga 60: lo stesso occhio dell'avvio, piccolo, al centro del fregio
	_luogo = Label.new()
	_luogo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_luogo.add_theme_font_size_override("font_size", 20)
	_luogo.add_theme_color_override("font_color", Stile.ARGENTO)
	Stile.testo_su_scena(_luogo)
	colonna.add_child(_luogo)
	var spazio := Control.new()
	spazio.custom_minimum_size = Vector2(0, 10)
	colonna.add_child(spazio)
	_riprendi = _voce(colonna, "Riprendi", chiudi)
	voci["sogno"] = _voce(colonna, "Mappa e inventario", mostra_scheda.bind("sogno"))
	voci["impostazioni"] = _voce(colonna, "Impostazioni", mostra_scheda.bind("gioco"))
	_al_titolo = _voce(colonna, "Salva e torna al titolo", func() -> void: titolo_richiesto.emit())
	voci["riprendi"] = _riprendi
	voci["titolo"] = _al_titolo
	voci["sviluppatore"] = _voce(colonna, "Sviluppatore", mostra_scheda.bind("strumenti"), 19)
	voci["sviluppatore"].modulate.a = 0.6

	# --- Il pannello delle voci (impostazioni, sogno, licenze, sviluppatore).
	_vista_pannello = CenterContainer.new()
	_vista_pannello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fondo.add_child(_vista_pannello)
	_pannello = PanelContainer.new()
	_pannello.custom_minimum_size = Vector2(1180, 0)
	_pannello.add_theme_stylebox_override("panel", Stile.pannello(0.95))
	_vista_pannello.add_child(_pannello)
	var corpo := VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 8)
	_pannello.add_child(corpo)
	_titolo_menu = Label.new()
	Stile.titolo(_titolo_menu, 30)
	_titolo_menu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(_titolo_menu)
	var filo := Stile.ornamento(360.0)
	filo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	corpo.add_child(filo)
	var gruppo := ButtonGroup.new()
	_barra = _linguetta_barra(corpo, SCHEDE, gruppo, _linguette)
	_barra_sogno = _linguetta_barra(corpo, SCHEDE_SOGNO, ButtonGroup.new(), _linguette_sogno)
	_barra_svil = _linguetta_barra(corpo, SCHEDE_SVILUPPATORE, ButtonGroup.new(), _linguette_svil)
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 20)
	corpo.add_child(riga)

	# A sinistra, solo nel pannello sviluppatore: anteprima del personaggio e prove automatiche.
	var sinistra := VBoxContainer.new()
	sinistra.custom_minimum_size = Vector2(290, 0)
	sinistra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sinistra.add_theme_constant_override("separation", 6)
	_colonna_svil = ScrollContainer.new()   # riga 48: la colonna scorre (sul Pixel l'ultimo tasto usciva dallo schermo)
	_colonna_svil.custom_minimum_size = Vector2(300, 470)
	_colonna_svil.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_colonna_svil.add_child(sinistra)
	riga.add_child(_colonna_svil)

	var destra := VBoxContainer.new()
	destra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	destra.add_theme_constant_override("separation", 8)
	riga.add_child(destra)
	_scorri = ScrollContainer.new()
	_scorri.custom_minimum_size = Vector2(820, 470)
	_scorri.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	destra.add_child(_scorri)
	var margine := MarginContainer.new()   # revisione 62d: i controlli non toccano la barra di scorrimento
	margine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margine.add_theme_constant_override("margin_right", 28)
	_scorri.add_child(margine)
	var pagine := VBoxContainer.new()
	pagine.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margine.add_child(pagine)
	for nome: String in ["gioco", "schermo", "grafica", "audio", "accessibilita", "aspetto", "strumenti", "sogno", "crescita",
			"inventario", "diario", "licenze"]:
		var p := VBoxContainer.new()
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.add_theme_constant_override("separation", 8)
		p.visible = false
		pagine.add_child(p)
		_pagine[nome] = p

	# In fondo: Indietro e, col controller, come si cambia scheda.
	var piede := HBoxContainer.new()
	piede.add_theme_constant_override("separation", 16)
	corpo.add_child(piede)
	_indietro = _pulsante(piede, "Indietro", func() -> void:
		if not indietro():
			chiudi())
	_indietro.custom_minimum_size = Vector2(240, 52)
	_aiuto_schede = _nota(piede, "")
	_aiuto_schede.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aiuto_schede.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	_costruisci_aspetto(sinistra, _pagine["aspetto"])
	_pulsante(sinistra, "Fai giocare il bot", func() -> void:
		chiudi()
		bot_richiesto.emit())
	_pulsante(sinistra, "Bot: solo partita", func() -> void:
		chiudi()
		bot_partita_richiesto.emit())
	_pulsante(sinistra, "Guarda il bot (veloce)", func() -> void:
		chiudi()
		Bot.spettatore = true
		bot_partita_richiesto.emit())
	_pulsante(sinistra, "Copia il rapporto", _copia_rapporto)
	_esito = _nota(sinistra, "")

	# Il segno discreto del menu sviluppatore aperto, in basso a sinistra.
	_segno_svil = Label.new()
	_segno_svil.text = "◆ sviluppatore"
	_segno_svil.add_theme_font_size_override("font_size", 16)
	_segno_svil.add_theme_color_override("font_color", Stile.TESTO_SPENTO)
	_segno_svil.anchor_left = 1.0
	_segno_svil.anchor_right = 1.0
	_segno_svil.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_segno_svil.offset_right = -22.0
	_segno_svil.offset_top = 12.0
	_segno_svil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fondo.add_child(_segno_svil)

	_costruisci_gioco(_pagine["gioco"])
	_costruisci_schermo(_pagine["schermo"])
	_costruisci_grafica(_pagine["grafica"])
	_costruisci_audio(_pagine["audio"])
	_costruisci_accessibilita(_pagine["accessibilita"])
	_costruisci_strumenti(_pagine["strumenti"])
	_costruisci_sogno()
	_costruisci_licenze(_pagine["licenze"])
	_mostra_radice()


func apri(da_titolo: bool = false) -> void:
	# Dalla pausa si vedono le voci; dalla schermata iniziale si apre subito il pannello delle impostazioni.
	dal_titolo = da_titolo
	aperto = true
	occhio.leggi_stato()   # riga 60: morti, scelte e nemesi di adesso
	_prepara_vetrina()
	vetrina.process_mode = Node.PROCESS_MODE_INHERIT
	_anteprima.texture = vetrina.anteprima()
	prova_azione("fermo")
	_aggiorna_opzioni_dispositivo()
	_carica_valori()
	_fondo.visible = true
	_pannello.modulate.a = 1.0
	if da_titolo:
		vista = ""
		mostra_scheda("gioco")
	else:
		_mostra_radice()
		_adatta_al_display()
		_carica_valori()
	Suoni.suona("ui_apri")


func apri_sviluppatore(da_titolo: bool = true) -> void:
	apri(da_titolo)
	mostra_scheda("strumenti")


func _input(evento: InputEvent) -> void:
	if aperto and riassegna_in_ascolto(evento):   # riga 45: il tasto nuovo di un'azione
		get_viewport().set_input_as_handled()
		return
	if not aperto or evento.is_echo():
		return
	if combinazione_segreta(evento):   # riga 62d: le due levette insieme aprono il menu sviluppatore
		if vista == "radice":
			_mostra_radice()
		else:
			_carica_valori()
		get_viewport().set_input_as_handled()
		return
	# Con un controller o la tastiera: LB/RB (E/I) cambiano scheda dentro il pannello.
	var schede: Array = {"impostazioni": SCHEDE, "sviluppatore": SCHEDE_SVILUPPATORE, "sogno": SCHEDE_SOGNO}.get(vista, [])
	if schede.is_empty():
		return
	var verso := 0
	if evento.is_action_pressed("afferra"):
		verso = -1
	elif evento.is_action_pressed("tira"):
		verso = 1
	if verso == 0:
		return
	var nomi: Array = schede.map(func(c: Array) -> String: return c[0])
	var i := nomi.find(scheda)
	mostra_scheda(nomi[wrapi(i + verso, 0, nomi.size())])
	Suoni.suona("ui_tocco")
	get_viewport().set_input_as_handled()
