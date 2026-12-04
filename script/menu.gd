class_name Menu
extends CanvasLayer
# Menu di pausa. A sinistra, sempre visibili: Riprendi, l'anteprima animata del personaggio e i tasti
# per l'aspetto, il bot e il rapporto. A destra le impostazioni, divise in cinque schede che si scelgono
# con le linguette in alto: Gioco, Schermo, Grafica, Audio, Accessibilità (con un controller: LB e RB).
# Il gioco sceglie da solo i valori di partenza in base al dispositivo; ogni scheda ha il suo
# "Ripristina i valori consigliati". Le scelte "Automatica" dicono tra parentesi cosa sta usando.

signal chiuso
signal bot_richiesto
signal bot_partita_richiesto   # solo la partita vera, senza prove tecniche (issue #13)
signal titolo_richiesto

const SCHEDE := [["gioco", "Gioco"], ["schermo", "Schermo"], ["grafica", "Grafica"], ["audio", "Audio"], ["accessibilita", "Accessibilità"]]
const SCHEDE_SOGNO := [["sogno", "Mappa"], ["crescita", "Crescita"], ["inventario", "Inventario"], ["diario", "Diario"]]   # riga 62d
const SCHEDE_SVILUPPATORE := [["strumenti", "Strumenti e misure"], ["aspetto", "Aspetto e mosse"]]   # riga 62d
const TOCCHI_SEGRETI := 7          # sulla versione, come le opzioni sviluppatore di Android
const TOCCHI_ENTRO := 1.6          # secondi fra un tocco e l'altro
const SI_NO_AUTO := [[-1, "Automatico"], [0, "No"], [1, "Sì"]]

var aperto := false
var scheda := "gioco"
var vista := "radice"             # riga 62d: radice (le voci della pausa), impostazioni, sogno, licenze, sviluppatore
var voci := {}                    # voce della pausa -> Button (le usano le prove)

var _fondo: ColorRect
var _pannello: PanelContainer
var _scorri: ScrollContainer
var occhio: Occhio
var _riprendi: Button
var _al_titolo: Button
var dal_titolo := false           # aperto dalla schermata iniziale: "Indietro" invece di "Riprendi"
var _titolo_menu: Label
var _linguette := {}              # scheda -> Button
var _linguette_svil := {}         # scheda del pannello sviluppatore -> Button
var _linguette_sogno := {}        # scheda del sogno -> Button
var _barra_sogno: HBoxContainer
var _radice: CenterContainer
var _vista_pannello: CenterContainer
var _barra: HBoxContainer
var _barra_svil: HBoxContainer
var _colonna_svil: ScrollContainer
var _indietro: Button
var _aiuto_schede: Label
var _segno_svil: Label
var _luogo: Label
var tasto_versione: Button        # sette tocchi aprono il menu sviluppatore
static var _tocchi := 0
static var _t_tocco := -100.0
var _pagine := {}                 # scheda (o "aspetto") -> VBoxContainer
var _controlli := {}              # chiave -> {"tipo", "nodo", "opzioni", ...}
var _info := {}                   # nome -> Label con testo che cambia
var _esito: Label
var _esito_versione: Label
var _aggiorna: Button
var _stato_aggiornamento: Label
var _novita: Label
var _anteprima: TextureRect
var _scelte_oggetto := {}         # posto -> OptionButton
var _scelte_colore := {}          # posto -> OptionButton
var _scelta_mosse: OptionButton
var _griglia_prove: GridContainer
var _azione_in_prova: Label
var _dote_arma: Label
var tasti_prova := {}             # azione -> Button (li usa anche il bot)
var vetrina: FiguraViva           # figura animata dell'anteprima, anche a gioco in pausa
var _prova_corrente := "fermo"

const AZIONI_DI_GIOCO := [
	["fermo", "Fermo"], ["corsa", "Corsa"], ["salto", "Salto"], ["aria", "In aria"], ["atterra", "Atterraggio"],
	["attacco1", "Attacco 1"], ["attacco2", "Attacco 2"], ["schivata", "Scatto indietro"], ["scatto", "Scatto avanti"],
	["rotolata", "Rotolata"], ["rotolata_indietro", "Rotolo indietro"], ["scavalco", "Scavalcare"],
	["presa", "Afferrare"], ["spinge", "Spingere"], ["tira", "Tirare"], ["usa", "Usare"], ["tiro_magia", "Magia"],
	["tiro_dardo", "Dardo"], ["tiro_freccia", "Freccia"], ["colpito", "Colpito"], ["morte", "Morte"],
	["arrampica", "Arrampicata"], ["appeso", "Appeso"], ["nuota", "Nuoto"], ["galleggia", "Galleggia"],
]
var _in_caricamento := false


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


func _linguetta_barra(dove: VBoxContainer, schede: Array, gruppo: ButtonGroup, elenco: Dictionary) -> HBoxContainer:
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	dove.add_child(barra)
	var scelta := StyleBoxFlat.new()   # linguetta della scheda aperta: filo cremisi sotto, fondo appena scaldato
	scelta.bg_color = Color(0.2, 0.05, 0.07, 0.55)
	scelta.border_color = Stile.CREMISI
	scelta.border_width_bottom = 3
	scelta.set_corner_radius_all(1)
	var fuoco := StyleBoxFlat.new()   # riga 62d: col controller la linguetta col fuoco ha solo un contorno, non sembra aperta
	fuoco.draw_center = false
	fuoco.border_color = Color(Stile.OSSO, 0.55)
	fuoco.set_border_width_all(1)
	fuoco.set_corner_radius_all(1)
	for coppia: Array in schede:
		var b := Button.new()
		b.text = coppia[1]
		b.toggle_mode = true
		b.button_group = gruppo
		b.add_theme_stylebox_override("pressed", scelta)
		b.add_theme_stylebox_override("hover_pressed", scelta)
		b.add_theme_stylebox_override("focus", fuoco)
		b.custom_minimum_size = Vector2(0, 52)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
		b.pressed.connect(mostra_scheda.bind(String(coppia[0])))
		barra.add_child(b)
		elenco[coppia[0]] = b
	return barra


func _voce(dove: Node, testo: String, azione: Callable, grandezza: int = 26) -> Button:
	# Una voce della pausa: solo testo, la fiammella e il filo quando è scelta (Stile.voce).
	var b := Button.new()
	b.text = testo
	Stile.voce(b, grandezza)
	b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
	b.pressed.connect(azione)
	dove.add_child(b)
	return b


func _costruisci_sogno() -> void:
	# Riga 43, riga 62d: il sogno, dalla voce "Mappa e inventario", in quattro schede. Crescita e abilità erano nella
	# scheda Gioco delle impostazioni; l'equipaggiamento mostra solo ciò che hai trovato.
	var p: VBoxContainer = _pagine["sogno"]
	_mappa = Control.new()
	_mappa.custom_minimum_size = Vector2(0, 300)
	_mappa.draw.connect(_disegna_mappa)
	p.add_child(_mappa)
	_nota(p, "Si disegna dove passi; il punto di domanda segna un muro che suona vuoto. Il cerchio dorato: un frammento di sigillo trovato.")
	p = _pagine["crescita"]
	_info["crescita"] = _nota(p, "")
	for chiave: String in Crescita.STATISTICHE:
		_crescita_pulsanti[chiave] = _pulsante(p, "", _assegna.bind(chiave))
	_migliora_pulsante = _pulsante(p, "", _migliora_arma)   # riga 30b
	_sezione(p, "Abilità")
	_nota(p, "Quattro rami da mescolare: ogni abilità costa un punto, come le statistiche.")
	for ramo: String in Crescita.ALBERO:
		_abilita_pulsanti[ramo] = _pulsante(p, "", _sblocca.bind(ramo))
	p = _pagine["inventario"]
	_sezione(p, "Equipaggiamento")
	_nota(p, "Solo ciò che hai già trovato nel sogno; a destra il colore di ogni pezzo. L'arma si cambia anche col tasto Arma.")
	_righe_equipaggiamento(p, _equip_oggetto, _equip_colore)
	_sezione(p, "Inventario")
	_info["inventario"] = _nota(p, "")
	p = _pagine["diario"]
	_sezione(p, "Diario del Non Narrato")
	_info["diario"] = _nota(p, "")
	_sezione(p, "Cosa i nemici sanno di te")
	_info["abitudini"] = _nota(p, "")
	_sezione(p, "Bestiario")
	_info["bestiario"] = _nota(p, "")
	_sezione(p, "Statistiche e traguardi")   # riga 45
	_info["statistiche"] = _nota(p, "")
	_info["traguardi"] = _nota(p, "")


func _costruisci_licenze(p: VBoxContainer) -> void:
	# Riga 45: le licenze dentro il gioco (quella di Godot va mostrata per forza) e i crediti dei pacchetti liberi.
	_sezione(p, "Riconoscimenti")
	var crediti: Array = Dialogo.testi().get("titoli_di_coda", [])
	_nota(p, "\n".join(crediti))
	_sezione(p, "Godot Engine (licenza MIT)")
	_nota(p, Engine.get_license_text())
	_sezione(p, "Componenti di terze parti di Godot")
	var nomi: Array = []
	for parte: Dictionary in Engine.get_copyright_info():
		nomi.append(String(parte.get("name", "")))
	_nota(p, ", ".join(nomi) + ".\nI testi completi delle loro licenze sono nel motore (Engine.get_license_info).")


func _sposta_tasti() -> void:
	# Riga 45b: si chiude il menu e i tasti a schermo si trascinano e si ingrandiscono; "Fatto" riapre il menu.
	chiudi(false)   # revisione 62 (grave 7): il gioco resta in pausa mentre si spostano i tasti
	get_tree().call_group("hud", "modifica_tasti", true)


var _ascolto := ""
var _tasti_comandi := {}


func _sezione_tasti(p: VBoxContainer) -> void:
	# Riga 45: ogni azione col suo tasto e il suo pulsante; toccandola si preme il tasto nuovo (o il pulsante).
	_sezione(p, "Tasti e pulsanti")
	for azione: String in Controlli.RIASSEGNABILI:
		_tasti_comandi[azione] = _pulsante(p, "", _ascolta.bind(azione))
	_pulsante(p, "Tasti predefiniti", func() -> void:
		Controlli.ripristina_comandi()
		_aggiorna_tasti())
	_aggiorna_tasti()


func _ascolta(azione: String) -> void:
	_annulla_ascolto()   # revisione 62 (07 C-04): una voce sola alla volta
	_ascolto = azione
	(_tasti_comandi[azione] as Button).text = "%s: premi il tasto o il pulsante nuovo…" % String(Controlli.NOMI_AZIONI[azione])


func _aggiorna_tasti() -> void:
	for azione: String in _tasti_comandi:
		(_tasti_comandi[azione] as Button).text = "%s: %s · %s" % [String(Controlli.NOMI_AZIONI[azione]),
				Controlli.tasto_di(azione, false), Controlli.tasto_di(azione, true)]


func _annulla_ascolto() -> void:
	if _ascolto != "":
		_ascolto = ""
		_aggiorna_tasti()


func riassegna_in_ascolto(evento: InputEvent) -> bool:
	if _ascolto == "" or not evento.is_pressed():
		return false
	if not (evento is InputEventKey or evento is InputEventJoypadButton):
		return false
	if evento.is_action("pausa") or evento.is_action("ui_cancel"):
		_annulla_ascolto()   # revisione 62 (07 C-04): Esc, Start e Indietro annullano invece di diventare un comando
		return true
	var fatto := Controlli.riassegna(_ascolto, evento)
	_annulla_ascolto()
	return fatto or Controlli.usato_altrove(evento)   # un tasto rifiutato non fa anche la sua azione nel menu


func testo_inventario() -> String:
	var righe: Array = []
	if Crescita.reliquia != "":
		var r: Array = Crescita.RELIQUIE.get(Crescita.reliquia, [Crescita.reliquia, ""])
		righe.append("Reliquia: %s (%s)" % [String(r[0]), String(r[1])])
	else:
		righe.append("Nessuna reliquia in questo sogno.")
	if Crescita.patti_sogno > 0:
		righe.append("Patti accettati: %d (un cuore in meno ciascuno)" % Crescita.patti_sogno)
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null:
		righe.append("Fiasche: %d di %d · Monete: %d · Essenza: %d" % [g.fiasche, g.fiasche_massime(), g.monete, Crescita.essenza])
	righe.append("Zaino: %d materiali di %d · al sicuro: %d" % [Crescita.zaino, Rifugio.capacita_zaino(), Crescita.materiali])   # riga 46a
	righe.append("Ricordi trovati: %d di %d" % [Crescita.ricordi.size(), Ricordo.tutti().size()])   # riga 46d
	if Crescita.veglia != "":
		righe.append("Veglia: %s (%s)" % [String(Rifugio.VEGLIE[Crescita.veglia][0]), String(Rifugio.VEGLIE[Crescita.veglia][1])])
	righe.append("Sigilli: %d%s" % [Crescita.sigilli.size(), (" (" + ", ".join(Crescita.sigilli) + ")") if not Crescita.sigilli.is_empty() else ""])
	var abilita: Array = []
	for ramo: String in Crescita.ALBERO:
		for voce: Array in Crescita.ALBERO[ramo]:
			if Crescita.ha(String(voce[0])):
				abilita.append(String(voce[1]))
	righe.append("Abilità e magie: %s" % (", ".join(abilita) if not abilita.is_empty() else "nessuna"))
	var speciali: Array = []   # controllo da capo (riga 29): le mosse in più delle armi trovate
	for fam: String in Armi.SPECIALI:
		if Armi.speciale_sbloccata(fam):
			speciali.append("%s (%s)" % [String(Armi.SPECIALI[fam]["nome"]), String(Armi.FAMIGLIE[fam]["nome"]).to_lower()])
	righe.append("Mosse delle armi (giù + Attacca): %s" % (", ".join(speciali) if not speciali.is_empty()
			else "nessuna; trova un'arma nel sogno per impararne una"))
	var trovati := 0
	for id: String in Equipaggiamento.OGGETTI:
		if Crescita.sbloccato(id):
			trovati += 1
	righe.append("Armi, armature ed elmi trovati: %d di %d" % [trovati, Equipaggiamento.OGGETTI.size()])
	return "\n".join(righe)


func testo_bestiario() -> String:
	var righe: Array = []
	var tipi: Array = Memoria.battuti_per_tipo.keys()
	tipi.sort_custom(func(a: String, b: String) -> bool: return int(Memoria.battuti_per_tipo[a]) > int(Memoria.battuti_per_tipo[b]))
	for tipo: String in tipi:
		righe.append("%s · battuti: %d · li conosci %s" % [Nemico.nome_tipo(tipo), int(Memoria.battuti_per_tipo[tipo]),
				["poco", "abbastanza", "bene", "a memoria"][clampi(Memoria.maestria(tipo), 0, 3)]])
		var regola := Memoria.regola_in_parole(tipo)   # riga 24: il loro quaderno, a parole
		if regola != "":
			righe.append("    " + regola + ".")
	var parole_ferite := {"braccio": "braccio ferito", "occhio": "un occhio cieco", "ustione": "ustionato"}
	for rec: Dictionary in Memoria.nemesi:
		# Riga 52: qui i dettagli che non stanno più nelle scritte a comparsa.
		var parti: Array = ["Nemesi: %s (%s)" % [Memoria.nome_completo(rec).strip_edges(), Nemico.nome_tipo(String(rec.get("tipo", "")))]]
		var vinte := int(rec.get("vittorie", 0))
		var perse := int(rec.get("sconfitte", 0))
		if vinte > 0:
			parti.append("ti ha battuto %d %s" % [vinte, "volta" if vinte == 1 else "volte"])
		if perse > 0:
			parti.append("l'hai battuto %d %s" % [perse, "volta" if perse == 1 else "volte"])
		var ferite: Array = (rec.get("ferite", []) as Array).map(func(f: String) -> String: return String(parole_ferite.get(f, f)))
		if not ferite.is_empty():
			parti.append(", ".join(ferite))
		var sa := Memoria.dettagli_nemesi(rec)
		righe.append(", ".join(parti) + ((". " + sa) if sa != "" else "."))
	return "\n".join(righe) if not righe.is_empty() else "Ancora nessun nemico battuto."


func _costruisci_gioco(p: VBoxContainer) -> void:
	# Riga 62d: solo ciò che serve a chi gioca. Crescita, abilità e "cosa i nemici sanno di te" sono passate nel sogno
	# (Mappa e inventario); debug e dispositivo nel menu sviluppatore.
	_sezione(p, "Comandi")
	_info["comandi"] = _nota(p, "")
	_scelta(p, "Tipo di comandi", "controlli/modo", [["auto", "Automatico"], ["touch", "Tasti a schermo"], ["controller", "Controller o tastiera"]],
			"Automatico: il gioco passa da solo ai tasti a schermo quando tocchi lo schermo e li nasconde quando usi un controller.")
	_cursore(p, "Grandezza tasti a schermo", "controlli/dimensione_touch", 0.7, 1.8, 0.05, "×%.2f", true)
	_cursore(p, "Visibilità tasti a schermo", "controlli/opacita_touch", 0.2, 1.0, 0.05, "%d%%", false, 100.0)
	_pulsante(p, "Sposta i tasti a schermo", _sposta_tasti)
	_interruttore(p, "Mancini: leva a destra, tasti a sinistra", "controlli/mancino")
	_cursore(p, "Zona morta delle leve", "controlli/zona_morta", 0.15, 0.6, 0.05, "%d%%", false, 100.0,
			"Quanto bisogna spingere la leva prima che il personaggio si muova.")
	_interruttore(p, "Vibrazione", "controlli/vibrazione")
	_cursore(p, "Forza della vibrazione", "controlli/forza_vibrazione", 0.2, 1.0, 0.1, "%d%%", false, 100.0)
	_sezione_tasti(p)   # riga 45
	_sezione(p, "Partita")
	_scelta(p, "Lingua", "gioco/lingua", Lingua.LINGUE)   # riga 45b
	_cursore(p, "Velocità del testo dei dialoghi", "gioco/velocita_testo", 0.5, 3.0, 0.25, "×%.2f", true)
	_interruttore(p, "Consigli sui comandi (riaccesi ricominciano da capo)", "gioco/consigli")
	_interruttore(p, "Frasi delle nemesi e messaggi della storia", "gioco/messaggi")
	_interruttore(p, "Numeri dei danni sopra i nemici", "gioco/numeri_danno")
	_interruttore(p, "Telecamera da regista", "gioco/regia")
	_nota(p, "Un piccolo zoom sui colpi forti, il tempo che rallenta all'ultimo nemico e, nei saloni più alti, più mondo in vista.")
	_sezione(p, "Vita e munizioni sullo schermo")
	_cursore(p, "Grandezza", "gioco/dimensione_hud", 0.7, 1.4, 0.05, "×%.2f", true)
	_cursore(p, "Visibilità", "gioco/opacita_hud", 0.3, 1.0, 0.05, "%d%%", false, 100.0)
	_sezione(p, "Aggiornamenti")
	tasto_versione = Button.new()   # riga 62d: sette tocchi qui aprono il menu sviluppatore (anche col controller)
	tasto_versione.flat = true
	tasto_versione.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tasto_versione.custom_minimum_size = Vector2(0, 44)
	tasto_versione.add_theme_color_override("font_color", Stile.ARGENTO)
	tasto_versione.add_theme_font_size_override("font_size", 17)
	tasto_versione.pressed.connect(_su_tocco_versione)
	p.add_child(tasto_versione)
	_esito_versione = _nota(p, "")
	_interruttore(p, "Controlla gli aggiornamenti all'avvio", "gioco/controlla_aggiornamenti")
	_aggiorna = _pulsante(p, "Cerca aggiornamenti", Aggiornatore.aggiorna)
	_stato_aggiornamento = _nota(p, "")
	_novita = _nota(p, "")
	_sezione(p, "Altro")
	_pulsante(p, "Licenze e crediti", mostra_scheda.bind("licenze"))   # riga 45
	_pulsante(p, "Ripristina i valori consigliati di questa scheda", Impostazioni.ripristina_scheda.bind("gioco"))
	_pulsante(p, "Ripristina tutte le impostazioni", Impostazioni.ripristina)


func _costruisci_schermo(p: VBoxContainer) -> void:
	# Riga 62d: grandezza del mondo, adattamento, risoluzione del pannello, V-Sync e la scheda tecnica dello schermo
	# sono nel menu sviluppatore.
	_sezione(p, "Immagine")
	_cursore(p, "Luminosità", "schermo/luminosita", 0.6, 1.6, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Contrasto", "schermo/contrasto", 0.8, 1.3, 0.05, "%d%%", false, 100.0)
	_scelta(p, "Proporzioni", "schermo/proporzioni", [["riempi", "Tutto lo schermo"], ["16:9", "16:9 con bande"]])
	_cursore(p, "Margini dai bordi", "schermo/margini", 0.0, 0.08, 0.01, "+%d%%", true, 100.0,
			"Auto: il gioco evita da solo il foro della fotocamera e gli angoli arrotondati.")
	_sezione(p, "Fluidità")
	_scelta(p, "Limite FPS", "grafica/limite_fps", [[0, "Consigliato"]],
			"Più immagini al secondo rendono tutto più fluido, ma consumano più batteria e scaldano il telefono.")
	_sezione(p, "Dispositivo")
	_scelta(p, "Orientamento", "schermo/orientamento", [["sensore", "Si gira da solo"], ["normale", "Orizzontale"], ["capovolto", "Orizzontale capovolto"]])
	_interruttore(p, "Schermo sempre acceso durante il gioco", "schermo/sempre_acceso")
	_pulsante(p, "Ripristina i valori consigliati di questa scheda", Impostazioni.ripristina_scheda.bind("schermo"))


func _costruisci_grafica(p: VBoxContainer) -> void:
	# Riga 62d: il livello, gli effetti che si vedono e l'ingrandimento; i dettagli tecnici nel menu sviluppatore.
	_sezione(p, "Qualità")
	_info["grafica_breve"] = _nota(p, "")
	var q := _scelta(p, "Livello", "grafica/qualita", [["auto", "Automatico"], ["bassa", "Basso"], ["media", "Medio"], ["alta", "Alto"], ["ultra", "Ultra"]],
			"Scegliere un livello rimette in automatico tutti gli effetti qui sotto.")
	q["livello"] = true   # vedi _scelta: usa Impostazioni.scegli_qualita
	_interruttore(p, "Riduci da solo la qualità se il gioco va a scatti", "grafica/adattamento")
	_sezione(p, "Effetti")
	_scelta(p, "Ombre di personaggi e oggetti", "grafica/ombre_corpi", [[-1, "Automatico"], [0, "Solo a terra"], [1, "Dalla luce più vicina"], [2, "Dalle due luci più vicine"]],
			"Ombre corte e sfumate sul pavimento, dalla parte opposta alle torce.")
	_scelta(p, "Ombre di muri e pilastri", "grafica/luci_ombra", SI_NO_AUTO)
	_scelta(p, "Nebbia", "grafica/nebbia", SI_NO_AUTO)
	_scelta(p, "Bagliore di fiamme e magie", "grafica/bagliore", [[-1, "Automatico"], [0, "No"], [1, "Leggero"], [2, "Forte"]])
	_scelta(p, "Luce HDR", "grafica/hdr", SI_NO_AUTO, "Fuochi e magie più luminosi del bianco.")
	_scelta(p, "Raggi di luce", "grafica/raggi", SI_NO_AUTO, "Dalle finestre, con la polvere che ci danza dentro.")
	_scelta(p, "Riflessi nell'acqua", "grafica/riflessi", SI_NO_AUTO, "Le cose vere si specchiano nell'acqua; i miraggi no.")
	_scelta(p, "Sfondo lontano in 3D", "grafica/sfondo_3d", SI_NO_AUTO, "Sale di colonne in prospettiva dietro la stanza. No = strati disegnati, più leggeri.")
	_cursore(p, "Particelle", "grafica/particelle", 0.2, 1.0, 0.1, "%d%%", true, 100.0)
	_sezione(p, "Ingrandimento (come DLSS e FSR)")
	_scelta(p, "Risoluzione interna", "grafica/risoluzione", [[1.0, "100% (nitida)"], [0.75, "75%"], [0.5, "50% (massime prestazioni)"]],
			"Sotto il 100% il gioco calcola meno pixel e li ingrandisce col filtro qui sotto: consuma meno, ma i pixel si ammorbidiscono.")
	_scelta(p, "Filtro di ingrandimento", "grafica/filtro", [["nitido", "Nitido"], ["liscio", "Liscio"], ["sgsr", "SGSR (Qualcomm)"], ["fsr", "FSR 1 (AMD)"]],
			"Serve solo quando la risoluzione interna è sotto il 100%: SGSR e FSR 1 sono i cugini di DLSS e FSR fatti per i telefoni.")
	_cursore(p, "Nitidezza del filtro", "grafica/nitidezza", 0.0, 1.0, 0.1, "%d%%", false, 100.0)
	_pulsante(p, "Ripristina i valori consigliati di questa scheda", Impostazioni.ripristina_scheda.bind("grafica"))


func _costruisci_strumenti(p: VBoxContainer) -> void:
	# Riga 62d (issue #37): il menu sviluppatore. Tutto ciò che è tecnico, spostato dalle schede di chi gioca.
	_sezione(p, "Menu sviluppatore")
	_nota(p, "Resta aperto finché non lo richiudi qui. Si riapre con sette tocchi sulla versione (Impostazioni, scheda Gioco) o con le due levette premute insieme.")
	_interruttore(p, "Menu sviluppatore aperto", "gioco/sviluppatore")
	_interruttore(p, "Schermata di debug (FPS e dispositivo)", "gioco/debug")
	_sezione(p, "Il tuo dispositivo")
	_info["dispositivo"] = _nota(p, "")
	_sezione(p, "Schermo")
	_info["schermo"] = _nota(p, "")
	_scelta(p, "Grandezza del mondo", "schermo/scala", [[0, "Automatica"]],
			"Quanti pixel dello schermo fa ogni pixel del gioco: con un numero più piccolo vedi più mondo.")
	_scelta(p, "Adattamento", "schermo/adatta", [["intera", "Pixel perfetti"], ["riempi", "Sempre 360 righe"]],
			"Pixel perfetti: ingrandimento intero, bordi netti. Sempre 360 righe: il mondo riempie lo schermo con un ingrandimento non intero.")
	_scelta(p, "Risoluzione del pannello", "schermo/modo", [[0, "Scelta da Android"]],
			"Solo per i telefoni che lo permettono: risoluzione e frequenza dello schermo.")
	_interruttore(p, "V-Sync (niente righe spezzate)", "schermo/vsync")
	_sezione(p, "Grafica")
	_info["grafica"] = _nota(p, "")
	_scelta(p, "Figure dettagliate", "grafica/figure", SI_NO_AUTO,
			"Personaggio e nemici col doppio dei pixel: il mondo si disegna al doppio della risoluzione.")
	_scelta(p, "Ombre morbide", "grafica/ombre_morbide", SI_NO_AUTO)
	_scelta(p, "Dettaglio delle ombre", "grafica/atlante_ombre", [[-1, "Automatico"], [512, "Basso"], [1024, "Medio"], [2048, "Alto"]])
	_scelta(p, "Luce di riempimento", "grafica/luci_doppie", SI_NO_AUTO)
	_scelta(p, "Rilievo del personaggio", "grafica/normali_figura", SI_NO_AUTO)
	_scelta(p, "Colori del film", "grafica/toni", SI_NO_AUTO, "Ombre fredde, luci calde e bordi dello schermo più scuri.")
	_scelta(p, "Sagome in primo piano", "grafica/primo_piano", SI_NO_AUTO)
	_interruttore(p, "Filtro pixel art (palette fissa)", "grafica/palette")


func _costruisci_audio(p: VBoxContainer) -> void:
	_sezione(p, "Dove ascolti")
	_info["audio"] = _nota(p, "")
	_sezione(p, "Volumi")
	_cursore(p, "Generale", "audio/generale", 0.0, 1.0, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Musica", "audio/musica", 0.0, 1.0, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Effetti", "audio/effetti", 0.0, 1.0, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Ambiente", "audio/ambiente", 0.0, 1.0, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Interfaccia", "audio/interfaccia", 0.0, 1.0, 0.05, "%d%%", false, 100.0)
	_sezione(p, "Suono")
	_scelta(p, "Modalità notte", "audio/notte", SI_NO_AUTO,
			"Avvicina i suoni forti a quelli deboli: utile con l'altoparlante del telefono o a volume basso. Automatico: accesa sull'altoparlante, spenta in cuffia.")
	_scelta(p, "Bassi", "audio/bassi", [[-1, "Automatici"], [0, "Ridotti"], [1, "Normali"], [2, "Forti"]],
			"Automatici: ridotti sull'altoparlante del telefono (non li riproduce bene), normali in cuffia.")
	_interruttore(p, "Mono (stesso suono nelle due orecchie)", "audio/mono")
	_interruttore(p, "Silenzio quando il telefono è silenzioso", "audio/silenzioso")
	_interruttore(p, "Musica più bassa durante la pausa", "audio/pausa_attenua")
	_pulsante(p, "Prova il suono", func() -> void: Suoni.suona("raccogli"))
	_pulsante(p, "Ripristina i valori consigliati di questa scheda", Impostazioni.ripristina_scheda.bind("audio"))


func _costruisci_accessibilita(p: VBoxContainer) -> void:
	_sezione(p, "Difficoltà su misura")
	_interruttore(p, "Modalità che aiuta (danni ricevuti ridotti del %d%%, che crescono a ogni morte)" % roundi(
			Memoria.aiuto_per(Memoria.morti_con_aiuto) * 100.0), "acc/aiuto")
	_cursore(p, "Velocità del gioco", "acc/velocita", 0.5, 1.0, 0.1, "%d%%", false, 100.0,
			"Rallenta tutto (nemici, trappole, personaggio) per avere più tempo per reagire.")
	_scelta(p, "Danni ricevuti", "acc/danni", [[1.0, "Normali"], [0.75, "75%"], [0.5, "Metà"], [0.25, "Un quarto"], [0.0, "Nessuno (invincibile)"]])
	_scelta(p, "Aiuto alla mira", "acc/mira", [[1, "Normale"], [2, "Forte"], [0, "Spento"]])
	_scelta(p, "Tiri da caricare", "acc/carica", [["tieni", "Tieni premuto"], ["alterna", "Premi una volta, poi di nuovo"]])
	_interruttore(p, "Stamina infinita (arrampicarsi senza stancarsi)", "acc/stamina_infinita")
	_interruttore(p, "Respiro infinito sott'acqua", "acc/respiro_infinito")
	_sezione(p, "Vista")
	_cursore(p, "Grandezza di testi e interfaccia", "acc/testo", 0.8, 1.5, 0.05, "%d%%", false, 100.0)
	_cursore(p, "Scosse dello schermo", "acc/scuotimento", 0.0, 1.0, 0.1, "%d%%", false, 100.0)
	_interruttore(p, "Meno lampi (niente fermo immagine, lampi più brevi)", "acc/meno_lampi")
	_interruttore(p, "Contorni chiari attorno a personaggio e nemici", "acc/contorni")
	_scelta(p, "Colori per il daltonismo", "acc/daltonismo", [["no", "Nessuna correzione"], ["protanopia", "Protanopia (rosso)"],
			["deuteranopia", "Deuteranopia (verde)"], ["tritanopia", "Tritanopia (blu)"]])
	_sezione(p, "Udito")
	_interruttore(p, "Didascalie dei suoni importanti", "acc/didascalie")
	_pulsante(p, "Ripristina i valori consigliati di questa scheda", Impostazioni.ripristina_scheda.bind("accessibilita"))


func _costruisci_aspetto(sinistra: VBoxContainer, colonna: VBoxContainer) -> void:
	# Cosa indossa il Non Narrato: per ogni posto un oggetto e un colore. L'arma e la mano sinistra
	# decidono anche come si combatte (vedi Armi): la scritta sotto lo spiega.
	_anteprima = TextureRect.new()
	_anteprima.custom_minimum_size = Vector2(260, 260)
	_anteprima.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_anteprima.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_anteprima.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anteprima.material = FiguraViva.materiale_anteprima()
	_anteprima.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sinistra.add_child(_anteprima)
	_azione_in_prova = Label.new()
	_azione_in_prova.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_azione_in_prova.add_theme_font_size_override("font_size", 17)
	_azione_in_prova.add_theme_color_override("font_color", Stile.ARGENTO)
	_azione_in_prova.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sinistra.add_child(_azione_in_prova)
	_sezione(colonna, "Aspetto")
	_scelta_mosse = OptionButton.new()
	_scelta_mosse.add_item("Automatiche")
	_scelta_mosse.set_item_metadata(0, "auto")
	for id: String in Equipaggiamento.MOSSE:
		_scelta_mosse.add_item(String(Equipaggiamento.MOSSE[id]))
		_scelta_mosse.set_item_metadata(_scelta_mosse.item_count - 1, id)
	_scelta_mosse.item_selected.connect(func(i: int) -> void:
		Equipaggiamento.scegli_mosse(String(_scelta_mosse.get_item_metadata(i))))
	_riga(colonna, "Mosse", _scelta_mosse)
	_dote_arma = _nota(colonna, "")
	_dote_arma.add_theme_color_override("font_color", Stile.OSSO)
	_righe_equipaggiamento(colonna, _scelte_oggetto, _scelte_colore)
	var tasti := HBoxContainer.new()
	tasti.add_theme_constant_override("separation", 10)
	colonna.add_child(tasti)
	for coppia: Array in [["Casuale", func() -> void: Equipaggiamento.casuale()], ["Ripristina aspetto", Equipaggiamento.ripristina]]:
		var b := _pulsante(tasti, coppia[0], coppia[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	_sezione(colonna, "Prova le mosse")
	_griglia_prove = GridContainer.new()
	_griglia_prove.columns = 4
	_griglia_prove.add_theme_constant_override("h_separation", 6)
	_griglia_prove.add_theme_constant_override("v_separation", 6)
	colonna.add_child(_griglia_prove)
	for coppia: Array in AZIONI_DI_GIOCO:
		_tasto_prova(coppia[0], coppia[1])
	# Le azioni extra arrivano dal file della figura, quando la vetrina è pronta (_prepara_vetrina).


func _righe_equipaggiamento(colonna: VBoxContainer, oggetti: Dictionary, colori: Dictionary) -> void:
	# Per ogni posto un oggetto e un colore. Le stesse righe stanno nell'aspetto dello sviluppatore (tutto libero) e
	# nel sogno di chi gioca (solo ciò che è stato trovato: vedi _aggiorna_sbloccati).
	for posto in Equipaggiamento.POSTI:
		var riga := HBoxContainer.new()
		riga.add_theme_constant_override("separation", 8)
		var e := Label.new()
		e.text = Equipaggiamento.NOMI_POSTI[posto]
		e.custom_minimum_size = Vector2(150, 0)
		e.add_theme_font_size_override("font_size", 19)
		riga.add_child(e)
		var oggetto := OptionButton.new()
		oggetto.custom_minimum_size = Vector2(250, 48)
		oggetto.size_flags_horizontal = Control.SIZE_EXPAND_FILL   # riga 62d: i nomi lunghi si leggono interi
		oggetto.clip_text = true
		oggetto.fit_to_longest_item = false   # riga 62d: con i nomi lunghi il pannello usciva dallo schermo
		for id: String in Equipaggiamento.oggetti_del_posto(posto):
			oggetto.add_item(Equipaggiamento.nome(id))
			oggetto.set_item_metadata(oggetto.item_count - 1, id)
		oggetto.item_selected.connect(func(i: int) -> void:
			Equipaggiamento.indossa(posto, String(oggetto.get_item_metadata(i))))
		riga.add_child(oggetto)
		var colore := OptionButton.new()
		colore.custom_minimum_size = Vector2(150, 48)
		colore.clip_text = true
		colore.fit_to_longest_item = false
		for c: String in Equipaggiamento.COLORI:
			colore.add_item(String(Equipaggiamento.COLORI[c][0]))
			colore.set_item_metadata(colore.item_count - 1, c)
		colore.item_selected.connect(func(i: int) -> void:
			Equipaggiamento.colora(posto, String(colore.get_item_metadata(i))))
		riga.add_child(colore)
		colonna.add_child(riga)
		oggetti[posto] = oggetto
		colori[posto] = colore


func _tasto_prova(azione: String, etichetta: String) -> void:
	var b := Button.new()
	b.text = etichetta
	b.clip_text = true
	b.custom_minimum_size = Vector2(0, 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 17)
	b.pressed.connect(prova_azione.bind(azione))
	_griglia_prove.add_child(b)
	tasti_prova[azione] = b


# ------------------------------------------------------------------ mattoni dell'interfaccia

func _sezione(dove: Node, testo: String) -> void:
	var e := Label.new()
	e.text = testo
	Stile.titolo(e, 19)
	dove.add_child(e)
	dove.add_child(HSeparator.new())


func _nota(dove: Node, testo: String) -> Label:
	var e := Label.new()
	e.text = testo
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_font_size_override("font_size", 17)
	e.add_theme_color_override("font_color", Stile.ARGENTO)
	e.custom_minimum_size = Vector2(200, 0)
	dove.add_child(e)
	return e


func _pulsante(dove: Node, testo: String, azione: Callable) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size = Vector2(0, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT   # revisione 62d: in fila con le altre voci (centrati sembravano scritte)
	b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
	b.pressed.connect(azione)
	dove.add_child(b)
	return b


func _riga(dove: Node, testo: String, controllo: Control) -> void:
	var riga := HBoxContainer.new()
	var e := Label.new()
	e.text = testo
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riga.add_child(e)
	controllo.custom_minimum_size = Vector2(300, 50)
	riga.add_child(controllo)
	dove.add_child(riga)


func _scelta(dove: Node, testo: String, chiave: String, opzioni: Array, spiega: String = "") -> Dictionary:
	var o := OptionButton.new()
	o.clip_text = true
	var voce := {"tipo": "scelta", "nodo": o, "opzioni": opzioni.duplicate(true)}
	_riempi_scelta(voce)
	o.item_selected.connect(func(i: int) -> void:
		if _in_caricamento:
			return
		Suoni.suona("ui_tocco")
		var elenco: Array = voce["opzioni"]
		if i < 0 or i >= elenco.size():
			return
		if voce.get("livello", false):
			Impostazioni.scegli_qualita(String(elenco[i][0]))
		else:
			Impostazioni.scrivi(chiave, elenco[i][0]))
	_riga(dove, testo, o)
	if spiega != "":
		_nota(dove, spiega)
	_controlli[chiave] = voce
	return voce


func _riempi_scelta(voce: Dictionary) -> void:
	var o: OptionButton = voce["nodo"]
	o.clear()
	for coppia: Array in voce["opzioni"]:
		o.add_item(String(coppia[1]))


static func _disegna_interruttore(acceso: bool, spento_del_tutto: bool) -> ImageTexture:
	# Interruttore ben leggibile: quelli di serie erano un pallino grigio su un binario quasi invisibile.
	var w := 56
	var h := 30
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var binario := Color(0.52, 0.11, 0.14) if acceso else Color(0.2, 0.19, 0.22)   # riga 48: cremisi acceso
	var bordo := Color(0.86, 0.78, 0.62) if acceso else Color(0.46, 0.44, 0.48)
	var pallino := Color(0.98, 0.93, 0.8) if acceso else Color(0.58, 0.56, 0.6)
	if spento_del_tutto:
		binario.a = 0.45
		bordo.a = 0.45
		pallino.a = 0.45
	var r := h / 2.0
	var centro_p := Vector2(w - r, r) if acceso else Vector2(r, r)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, r, w - r)
			var d := p.distance_to(Vector2(cx, r))
			var c := Color(0, 0, 0, 0)
			if d <= r:
				c = bordo if d > r - 2.0 else binario
			var dp := p.distance_to(centro_p)
			if dp <= r - 5.0:
				c = pallino
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)


static func _disegna_casella(spuntata: bool) -> ImageTexture:
	var n := 28
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fondo := Color(0.52, 0.11, 0.14) if spuntata else Color(0.14, 0.13, 0.16)
	var bordo := Color(0.86, 0.78, 0.62) if spuntata else Color(0.5, 0.48, 0.52)
	for y in n:
		for x in n:
			var c := bordo if (x < 2 or y < 2 or x >= n - 2 or y >= n - 2) else fondo
			im.set_pixel(x, y, c)
	if spuntata:   # segno di spunta
		var punti := [Vector2(7, 14), Vector2(12, 19), Vector2(21, 8)]
		for i in 2:
			var a: Vector2 = punti[i]
			var b: Vector2 = punti[i + 1]
			for k in 40:
				var q := a.lerp(b, k / 39.0)
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						im.set_pixel(clampi(int(q.x) + ox, 0, n - 1), clampi(int(q.y) + oy, 0, n - 1), Color(1, 1, 1))
	return ImageTexture.create_from_image(im)


static func _icone_interruttori(tema: Theme) -> void:
	tema.set_icon("checked", "CheckButton", _disegna_interruttore(true, false))
	tema.set_icon("unchecked", "CheckButton", _disegna_interruttore(false, false))
	tema.set_icon("checked_mirrored", "CheckButton", _disegna_interruttore(true, false))
	tema.set_icon("unchecked_mirrored", "CheckButton", _disegna_interruttore(false, false))
	tema.set_icon("checked_disabled", "CheckButton", _disegna_interruttore(true, true))
	tema.set_icon("unchecked_disabled", "CheckButton", _disegna_interruttore(false, true))
	tema.set_icon("checked_disabled_mirrored", "CheckButton", _disegna_interruttore(true, true))
	tema.set_icon("unchecked_disabled_mirrored", "CheckButton", _disegna_interruttore(false, true))
	tema.set_icon("checked", "CheckBox", _disegna_casella(true))
	tema.set_icon("unchecked", "CheckBox", _disegna_casella(false))
	# Il testo dell'interruttore parte dal bordo, come le altre voci (prima era rientrato).
	var vuoto := StyleBoxEmpty.new()
	vuoto.content_margin_left = 0
	vuoto.content_margin_right = 4
	for stato in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:   # "focus" resta: serve col controller
		tema.set_stylebox(stato, "CheckButton", vuoto)
		tema.set_stylebox(stato, "CheckBox", vuoto)   # revisione 62d: la casella "Auto" sembrava una voce scelta


func _interruttore(dove: Node, testo: String, chiave: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = testo
	c.custom_minimum_size = Vector2(0, 48)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.toggled.connect(func(acceso: bool) -> void:
		if _in_caricamento:
			return
		Suoni.suona("ui_tocco")
		Impostazioni.scrivi(chiave, acceso))
	dove.add_child(c)
	_controlli[chiave] = {"tipo": "interruttore", "nodo": c}
	return c


func _cursore(dove: Node, testo: String, chiave: String, minimo: float, massimo: float, passo: float,
		formato: String, con_auto: bool = false, moltiplica: float = 1.0, spiega: String = "") -> HSlider:
	# Un cursore con il valore scritto accanto. con_auto: c'è anche la casella "Auto" (valore -1).
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var e := Label.new()
	e.text = testo
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riga.add_child(e)
	var valore := Label.new()
	valore.custom_minimum_size = Vector2(70, 0)
	valore.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	valore.add_theme_font_size_override("font_size", 18)
	riga.add_child(valore)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = passo
	s.custom_minimum_size = Vector2(230 if con_auto else 300, 50)
	riga.add_child(s)
	var auto: CheckBox = null
	if con_auto:
		auto = CheckBox.new()
		auto.text = "Auto"
		riga.add_child(auto)
		auto.toggled.connect(func(si: bool) -> void:
			if _in_caricamento:
				return
			Suoni.suona("ui_tocco")
			Impostazioni.scrivi(chiave, -1.0 if si else s.value))
	s.value_changed.connect(func(v: float) -> void:
		valore.text = formato % (v * moltiplica)
		if not _in_caricamento:
			Impostazioni.scrivi(chiave, v))
	dove.add_child(riga)
	if spiega != "":
		_nota(dove, spiega)
	_controlli[chiave] = {"tipo": "cursore", "nodo": s, "auto": auto, "valore": valore, "formato": formato, "moltiplica": moltiplica}
	return s


func scegli(chiave: String, valore: Variant) -> bool:
	# Usato dal bot: sceglie una voce dal menu come farebbe chi gioca (true se la voce esiste).
	if not _controlli.has(chiave):
		return false
	var voce: Dictionary = _controlli[chiave]
	match voce["tipo"]:
		"scelta":
			var elenco: Array = voce["opzioni"]
			for i in elenco.size():
				if typeof(elenco[i][0]) == typeof(valore) and elenco[i][0] == valore:
					(voce["nodo"] as OptionButton).select(i)
					(voce["nodo"] as OptionButton).item_selected.emit(i)
					return true
			return false
		"interruttore":
			(voce["nodo"] as CheckButton).button_pressed = bool(valore)
			return true
		"cursore":
			(voce["nodo"] as HSlider).value = float(valore)
			return true
	return false


func opzioni_di(chiave: String) -> Array:
	# Le voci di una scelta (valore, scritta): per le prove.
	if not _controlli.has(chiave) or _controlli[chiave]["tipo"] != "scelta":
		return []
	return (_controlli[chiave]["opzioni"] as Array).duplicate(true)


func testo_info(nome: String) -> String:
	return (_info[nome] as Label).text if _info.has(nome) else ""


func controlli_scheda(nome: String) -> int:
	# Quanti controlli ha la pagina di una scheda (per le prove).
	var pagina: VBoxContainer = _pagine.get(nome)
	if pagina == null:
		return 0
	return pagina.find_children("*", "BaseButton", true, false).size() + pagina.find_children("*", "Range", true, false).size()


func pagina_del_controllo(chiave: String) -> String:
	# Riga 62d: in quale pagina sta il controllo di un'impostazione (per le prove).
	if not _controlli.has(chiave):
		return ""
	var nodo: Node = _controlli[chiave]["nodo"]
	for nome: String in _pagine:
		if (_pagine[nome] as Node).is_ancestor_of(nodo):
			return nome
	return ""


func pagina_visibile(nome: String) -> bool:
	return _pagine.has(nome) and (_pagine[nome] as Control).visible


func mostra_scheda(nome: String) -> void:
	# Apre una pagina e il pannello che la contiene: le cinque schede delle impostazioni, il sogno, le licenze, le due
	# schede dello sviluppatore. Il bot e le prove la chiamano anche direttamente (come chi gioca coi tasti).
	_annulla_ascolto()
	var prima := vista
	scheda = nome
	if nome in ["aspetto", "strumenti"]:
		vista = "sviluppatore"
	elif nome == "licenze":
		vista = nome
	elif nome in ["sogno", "crescita", "inventario", "diario"]:
		vista = "sogno"
	else:
		vista = "impostazioni"
	for chiave: String in _pagine:
		(_pagine[chiave] as Control).visible = chiave == nome
	for chiave: String in _linguette:
		(_linguette[chiave] as Button).set_pressed_no_signal(chiave == nome)
	for chiave: String in _linguette_svil:
		(_linguette_svil[chiave] as Button).set_pressed_no_signal(chiave == nome)
	for chiave: String in _linguette_sogno:
		(_linguette_sogno[chiave] as Button).set_pressed_no_signal(chiave == nome)
	_radice.visible = false
	_vista_pannello.visible = true
	_barra.visible = vista == "impostazioni"
	_barra_svil.visible = vista == "sviluppatore"
	_barra_sogno.visible = vista == "sogno"
	_colonna_svil.visible = vista == "sviluppatore"
	_titolo_menu.text = {"impostazioni": "Impostazioni", "sogno": "Il sogno", "licenze": "Licenze e crediti",
			"sviluppatore": "Sviluppatore"}[vista]
	_aiuto_schede.text = "LB / RB: cambia scheda" if vista in ["impostazioni", "sviluppatore", "sogno"] and Controlli.nome_modo() != "touch" else ""
	if _scorri != null:
		_scorri.scroll_vertical = 0
	_adatta_al_display()
	_carica_valori()
	# Passaggi morbidi (riga 62d, come Clair Obscur): il pannello sfuma entrando, la pagina nuova sfuma dentro.
	var pagina: Control = _pagine.get(nome)
	if pagina != null and aperto:
		var tw := create_tween()
		if prima != vista:
			_pannello.modulate.a = 0.0
			tw.tween_property(_pannello, "modulate:a", 1.0, 0.18)
		else:
			pagina.modulate.a = 0.0
			tw.tween_property(pagina, "modulate:a", 1.0, 0.16)
	# Revisione 62d: se il fuoco del controller era su una linguetta, passa a quella aperta (prima restava sulla prima).
	var fuoco := get_viewport().gui_get_focus_owner()
	var su_linguetta := fuoco != null and (_linguette.values().has(fuoco) or _linguette_sogno.values().has(fuoco)
			or _linguette_svil.values().has(fuoco))
	if aperto and (prima != vista or su_linguetta):
		_fuoco_nel_pannello.call_deferred()


func _fuoco_nel_pannello() -> void:
	if Controlli.nome_modo() == "touch":
		return   # col dito il fuoco non serve e sembrerebbe una seconda scelta
	var primo: Button = null
	if vista == "impostazioni":
		primo = _linguette.get(scheda)
	elif vista == "sviluppatore":
		primo = _linguette_svil.get(scheda)
	elif vista == "sogno":
		primo = _linguette_sogno.get(scheda)
	if primo == null:
		primo = _indietro
	if primo != null and primo.is_visible_in_tree():
		primo.grab_focus()


func _mostra_radice() -> void:
	_annulla_ascolto()
	vista = "radice"
	_radice.visible = true
	_vista_pannello.visible = false
	for chiave: String in _pagine:
		(_pagine[chiave] as Control).visible = false
	var sviluppatore: bool = Impostazioni.leggi("gioco/sviluppatore")
	(voci["sviluppatore"] as Button).visible = sviluppatore
	_segno_svil.visible = sviluppatore
	_luogo.text = Partita.descrizione() if Partita.esiste() else ""
	_luogo.visible = _luogo.text != ""
	if aperto:
		_radice.modulate.a = 0.0
		create_tween().tween_property(_radice, "modulate:a", 1.0, 0.2)
		_riprendi.grab_focus.call_deferred()


func indietro() -> bool:
	# Indietro di un livello (tasto del pannello, Indietro di Android, Esc): torna vero se il menu resta aperto.
	if not aperto:
		return false
	if _ascolto != "":
		_annulla_ascolto()
		return true
	if vista == "licenze":
		mostra_scheda("gioco")
		Suoni.suona("ui_indietro")
		return true
	if vista == "radice" or dal_titolo:
		return false
	_mostra_radice()
	Suoni.suona("ui_indietro")
	return true


func _richiudi_sviluppatore() -> void:
	# Spento l'interruttore "Menu sviluppatore aperto": si torna dove si era (pausa o schermata iniziale).
	if dal_titolo:
		chiudi()
	else:
		_mostra_radice()


func sviluppatore_aperto() -> bool:
	return bool(Impostazioni.leggi("gioco/sviluppatore"))


static func tocco_segreto() -> int:
	# Riga 62d: un tocco sul numero della versione. Torna quanti tocchi mancano (0 = aperto adesso, -1 = era già aperto).
	if Impostazioni.leggi("gioco/sviluppatore"):
		return -1
	var adesso := Time.get_ticks_msec() / 1000.0
	_tocchi = _tocchi + 1 if adesso - _t_tocco <= TOCCHI_ENTRO else 1
	_t_tocco = adesso
	if _tocchi < TOCCHI_SEGRETI:
		return TOCCHI_SEGRETI - _tocchi
	_tocchi = 0
	Impostazioni.scrivi("gioco/sviluppatore", true)
	Rapporto.conta("menu_sviluppatore_aperto")
	Suoni.suona("ui_apri")
	return 0


static func combinazione_segreta(evento: InputEvent) -> bool:
	# Col controller: le due levette premute insieme (sulla tastiera F e G). Apre il menu sviluppatore.
	if evento.is_echo() or Impostazioni.leggi("gioco/sviluppatore"):
		return false
	var giusta := (evento.is_action_pressed("ancora") and Input.is_action_pressed("fantasma")) \
			or (evento.is_action_pressed("fantasma") and Input.is_action_pressed("ancora"))
	if giusta:
		Impostazioni.scrivi("gioco/sviluppatore", true)
		Rapporto.conta("menu_sviluppatore_aperto")
		Suoni.suona("ui_apri")
	return giusta


static func testo_tocchi(mancano: int) -> String:
	match mancano:
		-1:
			return "Il menu sviluppatore è già aperto"
		0:
			return "Menu sviluppatore aperto"
	return "Ancora %d tocchi per il menu sviluppatore" % mancano if mancano <= 3 else ""


func _su_tocco_versione() -> void:
	var mancano := tocco_segreto()
	var testo := testo_tocchi(mancano)
	if testo != "":
		_esito_versione.text = testo
	if mancano == 0 and vista == "impostazioni":
		_carica_valori()


# ------------------------------------------------------------------ vetrina del personaggio

func prepara_vetrina() -> void:
	_prepara_vetrina()
	vetrina.process_mode = Node.PROCESS_MODE_DISABLED if not aperto else Node.PROCESS_MODE_INHERIT


func _prepara_vetrina() -> void:
	if vetrina != null:
		return
	vetrina = FiguraViva.new()
	vetrina.usa_normali = false
	vetrina.densita_fissa = 2       # l'anteprima è grande: sempre in doppia definizione
	vetrina.visible = false         # si vede solo nell'anteprima del menu
	add_child(vetrina)
	vetrina.carica("protagonista")
	vetrina.finita.connect(_dopo_prova)
	for coppia: Array in vetrina.prove():
		_tasto_prova(coppia[0], coppia[1])


func prova_azione(azione: String) -> void:
	# L'anteprima ripete l'azione scelta finché non se ne sceglie un'altra.
	if vetrina == null:
		return
	_prova_corrente = azione
	vetrina.riproduci(azione, true)
	var etichetta: String = tasti_prova[azione].text if tasti_prova.has(azione) else azione
	_azione_in_prova.text = "%s · mosse: %s" % [etichetta, Equipaggiamento.MOSSE.get(vetrina.mosse, vetrina.mosse)]
	Rapporto.conta("mosse_provate")


func _dopo_prova(azione: String) -> void:
	await get_tree().create_timer(0.6).timeout
	if aperto and vetrina != null and azione == _prova_corrente and not vetrina.in_corso:
		vetrina.riproduci(azione, true)


# ------------------------------------------------------------------ apertura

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


func chiudi(riprendi_il_gioco: bool = true) -> void:
	if not aperto:
		return
	aperto = false
	_annulla_ascolto()
	_fondo.visible = false
	Suoni.suona("ui_indietro")
	if vetrina != null:
		vetrina.process_mode = Node.PROCESS_MODE_DISABLED  # a menu chiuso non si muove e non disegna
	if riprendi_il_gioco:
		chiuso.emit()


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


func _adatta_al_display() -> void:
	# Il pannello sta sempre dentro lo schermo, anche con i testi ingranditi.
	var area := get_viewport().get_visible_rect().size
	_pannello.custom_minimum_size.x = minf(1180.0, area.x - 30.0)
	var largo := _pannello.custom_minimum_size.x - 44.0 - (320.0 if vista == "sviluppatore" else 0.0)
	var alto := maxf(240.0, area.y - (250.0 if vista in ["impostazioni", "sviluppatore", "sogno"] else 190.0))
	_scorri.custom_minimum_size = Vector2(maxf(420.0, largo), alto)
	_colonna_svil.custom_minimum_size.y = alto


func _aggiorna_opzioni_dispositivo() -> void:
	# Le voci che dipendono dal telefono: grandezze possibili, limiti FPS, risoluzioni del pannello.
	var finestra := get_window().size
	var area := Dispositivo.area_di_gioco(finestra)
	var consigliata := Dispositivo.scala_consigliata(area)
	var scale: Array = [[0, "Automatica (×%d)" % consigliata]]
	for s: int in Dispositivo.scale_possibili(area):
		scale.append([s, "×%d — %d righe" % [s, roundi(float(area.y) / s)]])
	_imposta_opzioni("schermo/scala", scale)
	var fps: Array = [[0, "Consigliato (%d)" % Dispositivo.fps_consigliati()]]
	for f: int in Dispositivo.fps_possibili():
		fps.append([f, str(f)])
	_imposta_opzioni("grafica/limite_fps", fps)
	var modi: Array = [[0, "Scelta da Android"]]
	for m: Dictionary in Dispositivo.risoluzioni_schermo():
		modi.append([int(m["id"]), "%d×%d (%d Hz)" % [int(m["w"]), int(m["h"]), roundi(float(m["hz"]))]])
	_imposta_opzioni("schermo/modo", modi)
	(_controlli["schermo/modo"]["nodo"] as OptionButton).disabled = modi.size() <= 2


func _imposta_opzioni(chiave: String, opzioni: Array) -> void:
	var voce: Dictionary = _controlli[chiave]
	voce["opzioni"] = opzioni
	_riempi_scelta(voce)


func _carica_valori() -> void:
	# A menu chiuso non c'è niente da rifare (07 P-01): lo si rifà aprendolo e a ogni scheda mostrata.
	if _in_caricamento or _riprendi == null or not aperto:
		return
	_in_caricamento = true
	for chiave: String in _controlli:
		var voce: Dictionary = _controlli[chiave]
		var v: Variant = Impostazioni.leggi(chiave)
		match voce["tipo"]:
			"scelta":
				var o: OptionButton = voce["nodo"]
				var elenco: Array = voce["opzioni"]
				var trovato := -1
				for i in elenco.size():
					var x: Variant = elenco[i][0]
					if typeof(x) in [TYPE_FLOAT, TYPE_INT] and typeof(v) in [TYPE_FLOAT, TYPE_INT]:
						if is_equal_approx(float(x), float(v)):
							trovato = i
					elif typeof(x) == typeof(v) and x == v:
						trovato = i
				o.select(maxi(0, trovato))
			"interruttore":
				(voce["nodo"] as CheckButton).set_pressed_no_signal(bool(v))
			"cursore":
				var s: HSlider = voce["nodo"]
				var auto: CheckBox = voce["auto"]
				var automatico := auto != null and float(v) < 0.0
				var mostrato := _valore_automatico(chiave) if automatico else float(v)
				s.set_value_no_signal(mostrato)
				s.editable = not automatico
				(voce["valore"] as Label).text = String(voce["formato"]) % (mostrato * float(voce["moltiplica"]))
				if auto != null:
					auto.set_pressed_no_signal(automatico)
	_etichette_automatiche()
	_testi_informativi()
	_carica_aspetto()
	_su_aggiornatore()
	_in_caricamento = false


func _valore_automatico(chiave: String) -> float:
	match chiave:
		"controlli/dimensione_touch":
			return Dispositivo.scala_touch_consigliata()
		"gioco/dimensione_hud":
			return 1.0
		"grafica/particelle":
			return float(Dispositivo.profilo.get("particelle", 1.0))
	return 0.0


func _etichette_automatiche() -> void:
	# Le voci "Automatico" dicono cosa sta usando il gioco in questo momento.
	var profilo := Dispositivo.profilo
	var nomi := {
		"grafica/luci_ombra": "Automatico (%s)" % _si_no(int(profilo.get("luci_con_ombra", 0)) > 0),
		"grafica/ombre_corpi": "Automatico (%s)" % ["solo a terra", "una luce", "due luci"][clampi(int(profilo.get("ombre_corpi", 1)), 0, 2)],
		"grafica/ombre_morbide": "Automatico (%s)" % _si_no(profilo.get("ombre_morbide", false)),
		"grafica/atlante_ombre": "Automatico (%s)" % {512: "basso", 1024: "medio", 2048: "alto"}.get(int(profilo.get("atlante_ombre", 1024)), "medio"),
		"grafica/luci_doppie": "Automatico (%s)" % _si_no(profilo.get("luci_doppie", true)),
		"grafica/normali_figura": "Automatico (%s)" % _si_no(profilo.get("figura_normali", true)),
		"grafica/nebbia": "Automatico (%s)" % _si_no(profilo.get("nebbia", true)),
		"grafica/bagliore": "Automatico (%s)" % ["no", "leggero", "forte"][clampi(int(profilo.get("bagliore", 1)), 0, 2)],
		"grafica/raggi": "Automatico (%s)" % _si_no(profilo.get("raggi", true)),
		"grafica/sfondo_3d": "Automatico (%s)" % _si_no(profilo.get("sfondo_3d", false)),
		"grafica/hdr": "Automatico (%s)" % _si_no(profilo.get("hdr", false)),
		"grafica/riflessi": "Automatico (%s)" % _si_no(profilo.get("riflessi", true)),
		"grafica/toni": "Automatico (%s)" % _si_no(profilo.get("toni", true)),
		"grafica/figure": "Automatico (%s)" % _si_no(profilo.get("figure", false)),
		"grafica/primo_piano": "Automatico (%s)" % _si_no(profilo.get("primo_piano", true)),
		"audio/notte": "Automatico (%s)" % _si_no(Suoni.notte_attiva()),
		"audio/bassi": "Automatici (%s)" % ["ridotti", "normali", "forti"][clampi(Suoni.bassi_scelti(), 0, 2)],
		"controlli/modo": "Automatico (ora: %s)" % _nome_comandi(),
	}
	for chiave: String in nomi:
		if _controlli.has(chiave):
			(_controlli[chiave]["nodo"] as OptionButton).set_item_text(0, nomi[chiave])
	var q: OptionButton = _controlli["grafica/qualita"]["nodo"]
	q.set_item_text(0, "Automatico (%s)" % Dispositivo.livello)
	if Impostazioni.personalizzata():
		q.set_item_text(q.selected, q.get_item_text(q.selected) + " + personalizzata")


func _si_no(v: Variant) -> String:
	return "sì" if bool(v) else "no"


func _nome_comandi() -> String:
	return {"touch": "tasti a schermo", "controller": "controller", "tastiera": "tastiera"}.get(Controlli.nome_modo(), "")


func _testi_informativi() -> void:
	var d := Dispositivo
	var schermo: Array = d.info.get("schermo", [0, 0])
	var interna := d.risoluzione_interna(get_window().size)
	var dim: Vector2i = interna["dimensione"]
	var resa: Vector2i = interna["resa"]
	var hz_letti := float(d.info.get("hz", -1.0))
	var testo_hz := ("%d Hz" % roundi(hz_letti)) if hz_letti > 0.0 else "frequenza non letta"
	var testo := "%s · schermo %d×%d · %s · %d dpi%s" % [d.info.get("modello", "?"), schermo[0], schermo[1],
			testo_hz, int(d.info.get("dpi", 0)), " · HDR" if d.hdr else ""]
	testo += "\nMondo di gioco %d×%d ingrandito ×%s" % [dim.x, dim.y, str(snappedf(float(interna["scala"]), 0.01))]
	if resa != dim:
		testo += " (disegnato a %d×%d)" % [resa.x, resa.y]
	if not d.modi_schermo.is_empty():
		var hz: Array = []
		for m: Dictionary in d.modi_schermo:
			if not hz.has(roundi(float(m["hz"]))):
				hz.append(roundi(float(m["hz"])))
		hz.sort()
		testo += "\nFrequenze del pannello: %s Hz" % ", ".join(hz.map(func(h: int) -> String: return str(h)))
	(_info["schermo"] as Label).text = testo
	var calore := "normale" if d.riduzione_caldo == 0 else ("caldo: qualità ridotta" if d.riduzione_caldo == 1 else "molto caldo: qualità ridotta di più")
	var testo_grafica := "In uso: qualità %s (consigliata per il tuo dispositivo: %s) · obiettivo %d FPS\n%s · calore %s" % [
			d.livello, d.livello_consigliato, d.fps_obiettivo, d.info.get("gpu", "?"), calore]
	if d.motivo_consiglio != "":
		testo_grafica += "\nPerché %s: %s" % [d.livello_consigliato, d.motivo_consiglio]
	if d.riduzione_energia > 0:
		testo_grafica += "\nRisparmio energetico attivo: in automatico un livello in meno e 30 FPS."
	(_info["grafica"] as Label).text = testo_grafica
	(_info["dispositivo"] as Label).text = _testo_dispositivo()
	_testi_crescita()
	_aggiorna_sbloccati()
	if _mappa != null:
		_mappa.queue_redraw()
	var pagine: Array = Crescita.diario.slice(-8)
	pagine.reverse()
	if Crescita.pagina_segreta != "":
		pagine.push_front(Crescita.pagina_segreta)   # riga 38: la pagina del Custode sta sempre in cima
	(_info["diario"] as Label).text = "\n".join(pagine) if not pagine.is_empty() else "Ancora nessuna pagina: il diario si scrive da solo, sogno dopo sogno."
	(_info["inventario"] as Label).text = testo_inventario()   # riga 43
	(_info["statistiche"] as Label).text = Traguardi.statistiche()   # riga 45
	(_info["traguardi"] as Label).text = Traguardi.elenco_testo()
	(_info["bestiario"] as Label).text = testo_bestiario()
	var lette := Memoria.abitudini_lette()
	(_info["abitudini"] as Label).text = "\n".join(lette) if not lette.is_empty() else "Ancora niente: i tuoi movimenti non hanno un'abitudine che spicca."
	var uscite := {"altoparlante": "altoparlante del telefono", "cuffie": "cuffie con il filo", "bluetooth": "dispositivo Bluetooth",
			"usb": "uscita USB", "hdmi": "schermo esterno (HDMI)", "altro": "altra uscita", "": ""}
	var suonerie := {0: "silenziosa", 1: "vibrazione", 2: "normale", -1: "non rilevata"}
	# Revisione 62d: senza lettura del telefono (computer) niente parole tecniche: si dice solo ciò che si sa.
	var uscita := String(uscite.get(d.uscita_audio, d.uscita_audio))
	var testo_audio := ("Il suono esce da: %s" % uscita) if uscita != "" else "Il suono esce dall'uscita del dispositivo."
	if d.suoneria >= 0:
		testo_audio += " · suoneria %s" % suonerie.get(d.suoneria, "?")
	if Suoni.silenziato():
		testo_audio += "\nIl telefono è silenzioso: il gioco tace (lo puoi cambiare qui sotto)."
	if d.uscita_audio == "bluetooth":
		testo_audio += "\nCon il Bluetooth i suoni arrivano con un leggero ritardo: dipende dal dispositivo, non dal gioco."
	(_info["audio"] as Label).text = testo_audio
	# Revisione 62d: "In uso" ripeteva la tendina qui sotto; resta solo il nome del controller collegato.
	(_info["comandi"] as Label).text = ("Controller collegato: %s" % Controlli.controller) if Controlli.controller != "" else ""
	(_info["comandi"] as Label).visible = Controlli.controller != ""
	if tasto_versione != null:
		tasto_versione.text = "Versione installata: %s" % Aggiornatore.versione_attuale
	(_info["grafica_breve"] as Label).text = "In uso: qualità %s (consigliata per il tuo dispositivo: %s)" % [d.livello, d.livello_consigliato]
	_segno_svil.visible = sviluppatore_aperto() and aperto
	(voci["sviluppatore"] as Button).visible = sviluppatore_aperto()


var _crescita_pulsanti := {}
var _mappa: Control


func _disegna_mappa() -> void:
	# Riga 33: il posto dove si è, visto dall'alto, celle viste in grigio. Controllo da capo: misure prese dal posto
	# (stanza di prova o livello, `Stanza.estensione()`), non più fisse sulla stanza di prova.
	var area := _mappa.size
	var gioc := get_tree().get_first_node_in_group("giocatore") as Node
	var stanza: Stanza = gioc.get_parent() as Stanza if gioc != null else null
	var limiti := stanza.estensione() if stanza != null else Rect2(0, -288, 2880, 1588)
	var luogo := stanza.luogo_mappa() if stanza != null else ""
	var k := minf(area.x / limiti.size.x, area.y / limiti.size.y)
	var ox := (area.x - limiti.size.x * k) * 0.5
	var trasforma := func(p: Vector2) -> Vector2: return Vector2(ox + (p.x - limiti.position.x) * k, (p.y - limiti.position.y) * k)
	_mappa.draw_rect(Rect2(ox, 0, limiti.size.x * k, limiti.size.y * k), Color(0.05, 0.04, 0.07, 0.8))
	var celle := Crescita.celle_mappa(luogo)
	for c: Vector2i in celle:
		var p: Vector2 = trasforma.call(Vector2(c) * Crescita.CELLA_MAPPA)
		_mappa.draw_rect(Rect2(p, Vector2(Crescita.CELLA_MAPPA * k, Crescita.CELLA_MAPPA * k)), Color(0.45, 0.43, 0.5, 0.85))
	var font := ThemeDB.fallback_font
	if stanza != null:
		if stanza.livello.is_empty():
			for s: Vector2 in stanza.sospetti():
				_mappa.draw_string(font, trasforma.call(s) + Vector2(-4, 6), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.95, 0.85, 0.5))
			if Crescita.sigilli.has("sigillo_cripta"):
				_mappa.draw_arc(trasforma.call(Vector2(110, 460)), 6.0, 0.0, TAU, 16, Color(1.0, 0.82, 0.45), 2.0)
		if is_instance_valid(stanza.giocatore):
			_mappa.draw_circle(trasforma.call(stanza.giocatore.global_position), 4.0, Color(0.85, 0.2, 0.25))
	if celle.is_empty():   # revisione: vuota sembrava una funzione rotta
		var scritta := tr("Non hai ancora esplorato nulla qui.")
		var largo := font.get_string_size(scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		_mappa.draw_string(font, Vector2((area.x - largo) * 0.5, area.y - 12.0), scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Stile.ARGENTO)


var _equip_oggetto := {}          # riga 62d: posto -> OptionButton nel sogno di chi gioca
var _equip_colore := {}


func _aggiorna_sbloccati() -> void:
	# Riga 30: chi gioca sceglie solo fra ciò che è già stato trovato (col bot tutto); gli effetti nel nome. Riga 62d:
	# nell'aspetto dello sviluppatore tutto è libero.
	for libero_sempre: bool in [false, true]:
		var elenco: Dictionary = _scelte_oggetto if libero_sempre else _equip_oggetto
		for posto: String in elenco:
			var o: OptionButton = elenco[posto]
			for i in o.item_count:
				var id := String(o.get_item_metadata(i))
				var libero := libero_sempre or Crescita.sbloccato(id) or Dispositivo.bot_attivo
				var effetti := Equipaggiamento.descrivi_effetti(id)
				var testo_chiuso := "— da portare a un altare —" if Crescita.in_tasca.has(id) else "— da trovare nel sogno —"
				o.set_item_text(i, (Equipaggiamento.nome(id) + (" (%s)" % effetti if effetti != "" else "")) if libero else testo_chiuso)
				o.set_item_disabled(i, not libero)


var _abilita_pulsanti := {}


func _sblocca(ramo: String) -> void:
	var p := Crescita.prossima(ramo)
	if not p.is_empty():
		Crescita.sblocca(String(p[0]))
	_testi_crescita()


func _assegna(chiave: String) -> void:
	Crescita.assegna(chiave)
	_testi_crescita()


var _migliora_pulsante: Button


func _arma_in_mano() -> String:
	return String(Armi.attuali().get("famiglia", "spada")) if not Armi.attuali().is_empty() else "spada"


func _migliora_arma() -> void:
	Crescita.migliora(_arma_in_mano())
	_testi_crescita()


func _testi_crescita() -> void:
	# Riga 28: livello, essenza verso il prossimo, punti da assegnare e cosa fa ogni statistica.
	if not _info.has("crescita"):
		return
	var testo := "Livello %d · essenza %d su %d" % [Crescita.livello, Crescita.essenza, Crescita.costo_livello()]
	testo += " · punti da assegnare: %d" % Crescita.punti if Crescita.punti > 0 else \
			"\nNessun punto da assegnare: l'essenza dei nemici battuti fa salire di livello, e ogni livello dà un punto."
	if Crescita.reliquia != "":
		testo += "\nReliquia: %s — %s" % Crescita.RELIQUIE[Crescita.reliquia]
	if Crescita.patti_sogno > 0:
		testo += "\nPatti: %d (un cuore in meno e +%d da vicino, fino al prossimo sogno)" % [Crescita.patti_sogno, Crescita.patti_sogno]
	if Crescita.fantasma > 0:
		testo += "\nIl fantasma del Non Narrato ti aspetta: chiamalo col tasto Fantasma (G)."
	var fam := _arma_in_mano()
	testo += "\nMateriali: %d · %s migliorata %d di 3 · magia: %s" % [Crescita.materiali, fam.capitalize(), Crescita.livello_miglioria(fam),
			["come all'inizio", "costa meno", "costa meno ed esplode più larga"][Crescita.evoluzione("magia")]]
	(_info["crescita"] as Label).text = testo
	if _migliora_pulsante != null:
		var c := Crescita.costo_miglioria(fam)
		_migliora_pulsante.text = "Migliora l'arma in mano (%d materiali)" % c if c > 0 else "Arma in mano migliorata al massimo"
		_migliora_pulsante.disabled = c < 0 or Crescita.materiali < c
	for chiave: String in _crescita_pulsanti:
		var b: Button = _crescita_pulsanti[chiave]
		b.text = "%s %d — %s%s" % [Crescita.NOMI[chiave], int(Crescita.stat[chiave]), Crescita.SPIEGA[chiave], "  (+)" if Crescita.punti > 0 else ""]
		b.disabled = Crescita.punti <= 0
	for ramo: String in _abilita_pulsanti:
		var bb: Button = _abilita_pulsanti[ramo]
		var p := Crescita.prossima(ramo)
		var fatte := (Crescita.ALBERO[ramo] as Array).size() - (0 if p.is_empty() else (Crescita.ALBERO[ramo] as Array).find(p))
		if p.is_empty():
			bb.text = "%s: ramo completo" % ramo.capitalize()
			bb.disabled = true
		else:
			bb.text = "%s (%d/3): %s — %s" % [ramo.capitalize(), (Crescita.ALBERO[ramo] as Array).find(p), p[1], p[2]]
			bb.disabled = Crescita.punti <= 0


func _testo_dispositivo() -> String:
	# Quello che il gioco ha riconosciuto del telefono (sul computer resta quel poco che dice Godot).
	var i: Dictionary = Dispositivo.info
	var righe: Array[String] = []
	righe.append("%s · %s" % [i.get("modello", "?"), i.get("versione_sistema", "?")])
	var processore := String(i.get("processore", ""))
	var cpu := "%s%d core" % [(processore + ", ") if processore != "" else "", int(i.get("core", 0))]
	if int(i.get("frequenza_max_mhz", -1)) > 0:
		cpu += " fino a %.2f GHz" % (int(i["frequenza_max_mhz"]) / 1000.0)
	righe.append("Processore: " + cpu)
	var ram := int(i.get("ram_mb", -1))
	if ram > 0:
		var memoria := "Memoria: %.1f GB" % (ram / 1024.0)
		if int(i.get("ram_libera_mb", -1)) > 0:
			memoria += " (libera %.1f GB)" % (int(i["ram_libera_mb"]) / 1024.0)
		righe.append(memoria)
	righe.append("Grafica: %s" % i.get("gpu", "?"))
	if int(i.get("classe_prestazioni", 0)) > 0:
		righe.append("Classe di prestazioni di Android: %d" % int(i["classe_prestazioni"]))
	if int(i.get("spazio_libero_mb", -1)) > 0:
		righe.append("Spazio libero: %.1f GB su %.0f" % [int(i["spazio_libero_mb"]) / 1024.0, int(i.get("spazio_totale_mb", 0)) / 1024.0])
	if Dispositivo.risparmio_energetico >= 0:
		righe.append("Risparmio energetico: %s · modalità gioco di Android: %s" % [
				"attivo" if Dispositivo.risparmio_energetico == 1 else "spento", Dispositivo.MODI_GIOCO.get(Dispositivo.modalita_gioco, "?")])
	var sensori: Array[String] = []
	if i.get("giroscopio", false):
		sensori.append("giroscopio")
	if i.get("vibrazione_dosabile", false):
		sensori.append("vibrazione dosabile")
	elif i.get("vibrazione", false):
		sensori.append("vibrazione")
	if not sensori.is_empty():
		righe.append("Sensori: " + ", ".join(sensori))
	return "\n".join(righe)


func _carica_aspetto() -> void:
	if _dote_arma != null:
		_dote_arma.text = Armi.descrizione(Equipaggiamento.indossati.get("arma", ""), Equipaggiamento.indossati.get("mano_sinistra", ""))
	for i in _scelta_mosse.item_count:
		if _scelta_mosse.get_item_metadata(i) == Equipaggiamento.mosse_scelte:
			_scelta_mosse.select(i)
	_scelta_mosse.set_item_text(0, "Automatiche (%s)" % Equipaggiamento.MOSSE[Equipaggiamento.mosse_automatiche()])
	if vetrina != null and _azione_in_prova != null:
		var etichetta: String = tasti_prova[_prova_corrente].text if tasti_prova.has(_prova_corrente) else _prova_corrente
		_azione_in_prova.text = "%s · mosse: %s" % [etichetta, Equipaggiamento.MOSSE.get(Equipaggiamento.mosse_attive(), "")]
	for coppia: Array in [[_scelte_oggetto, _scelte_colore], [_equip_oggetto, _equip_colore]]:
		for posto: String in coppia[0]:
			var oggetto: OptionButton = coppia[0][posto]
			for i in oggetto.item_count:
				if oggetto.get_item_metadata(i) == Equipaggiamento.indossati[posto]:
					oggetto.select(i)
			var colore: OptionButton = coppia[1][posto]
			for i in colore.item_count:
				var c: String = colore.get_item_metadata(i)
				# I colori rari si vedono solo dopo averli trovati in un forziere d'oro.
				var libero := Equipaggiamento.disponibile(c)
				colore.set_item_disabled(i, not libero)
				colore.set_item_text(i, String(Equipaggiamento.COLORI[c][0]) if libero else "??? (forziere d'oro)")
				if c == Equipaggiamento.colori[posto]:
					colore.select(i)


# ------------------------------------------------------------------ rapporto e aggiornamenti

func _copia_rapporto() -> void:
	var testo := Rapporto.salva("richiesta")
	DisplayServer.clipboard_set(testo)
	var dove := Rapporto.percorso_download if Rapporto.percorso_download != "" else Rapporto.ultimo_percorso
	_esito.text = "Rapporto copiato negli appunti (%d caratteri).\nSalvato anche in: %s" % [testo.length(), dove]


func _su_aggiornatore() -> void:
	if _aggiorna == null:
		return
	_aggiorna.text = Aggiornatore.testo_pulsante()
	_aggiorna.disabled = Aggiornatore.stato in ["controllo", "scarico", "verifica", "installo", "permesso"]
	_stato_aggiornamento.text = Aggiornatore.messaggio
	_novita.text = ("Novità della versione %s:\n%s" % [Aggiornatore.versione_nuova, Aggiornatore.note.left(700)]) \
			if Aggiornatore.versione_nuova != "" and Aggiornatore.note != "" else ""
