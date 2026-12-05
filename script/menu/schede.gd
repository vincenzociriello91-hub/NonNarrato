extends "res://script/menu/logica.gd"
# Menu: costruzione delle schede.

const SI_NO_AUTO := [[-1, "Automatico"], [0, "No"], [1, "Sì"]]

var _anteprima: TextureRect
const AZIONI_DI_GIOCO := [
	["fermo", "Fermo"], ["corsa", "Corsa"], ["salto", "Salto"], ["aria", "In aria"], ["atterra", "Atterraggio"],
	["attacco1", "Attacco 1"], ["attacco2", "Attacco 2"], ["schivata", "Scatto indietro"], ["scatto", "Scatto avanti"],
	["rotolata", "Rotolata"], ["rotolata_indietro", "Rotolo indietro"], ["scavalco", "Scavalcare"],
	["presa", "Afferrare"], ["spinge", "Spingere"], ["tira", "Tirare"], ["usa", "Usare"], ["tiro_magia", "Magia"],
	["tiro_dardo", "Dardo"], ["tiro_freccia", "Freccia"], ["colpito", "Colpito"], ["morte", "Morte"],
	["arrampica", "Arrampicata"], ["appeso", "Appeso"], ["nuota", "Nuoto"], ["galleggia", "Galleggia"],
]
func _linguetta_barra(dove: VBoxContainer, schede: Array, gruppo: ButtonGroup, elenco: Dictionary) -> HBoxContainer:
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", 6)
	dove.add_child(barra)
	var scelta := StyleBoxFlat.new()   # linguetta della scheda aperta: filo cremisi sotto, fondo appena scaldato
	scelta.bg_color = Stile.voce_accesa(0.55)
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
	_scelta(p, "Colori del film", "grafica/toni", SI_NO_AUTO, "Ombre fredde, luci calde, bordi dello schermo più scuri e un po' di grana di pellicola nel buio.")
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
