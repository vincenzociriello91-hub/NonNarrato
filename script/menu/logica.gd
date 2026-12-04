extends "res://script/menu/mattoni.gd"
# Menu: schede, valori, testi informativi, vetrina e aggiornamenti.

signal chiuso
const TOCCHI_SEGRETI := 7          # sulla versione, come le opzioni sviluppatore di Android
const TOCCHI_ENTRO := 1.6          # secondi fra un tocco e l'altro
var aperto := false
var scheda := "gioco"
var vista := "radice"             # riga 62d: radice (le voci della pausa), impostazioni, sogno, licenze, sviluppatore
var voci := {}                    # voce della pausa -> Button (le usano le prove)

var _fondo: ColorRect
var _pannello: PanelContainer
var _scorri: ScrollContainer
var occhio: Occhio
var _riprendi: Button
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
var _info := {}                   # nome -> Label con testo che cambia
var _esito: Label
var _esito_versione: Label
var _aggiorna: Button
var _stato_aggiornamento: Label
var _novita: Label
var _scelte_oggetto := {}         # posto -> OptionButton
var _scelte_colore := {}          # posto -> OptionButton
var _scelta_mosse: OptionButton
var _griglia_prove: GridContainer
var _azione_in_prova: Label
var _dote_arma: Label
var tasti_prova := {}             # azione -> Button (li usa anche il bot)
var vetrina: FiguraViva           # figura animata dell'anteprima, anche a gioco in pausa
var _prova_corrente := "fermo"

var _ascolto := ""
var _tasti_comandi := {}


func _aggiorna_tasti() -> void:
	for azione: String in _tasti_comandi:
		(_tasti_comandi[azione] as Button).text = "%s: %s · %s" % [String(Controlli.NOMI_AZIONI[azione]),
				Controlli.tasto_di(azione, false), Controlli.tasto_di(azione, true)]


func _annulla_ascolto() -> void:
	if _ascolto != "":
		_ascolto = ""
		_aggiorna_tasti()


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
