extends "res://test/prove/base.gd"
# Prove: titolo, salvataggi, impostazioni, suoni, aggiornamento, dispositivo, controlli dopo il bot.

func _prova_entra_pulito(titolo: Titolo) -> void:
	# Revisione 62, gravi 1 e 2: entrando dal titolo la scena riparte pulita (né il rifugio né l'area segreta di prima,
	# l'altare del riposo dal salvataggio) e riprendere nel rifugio non fa passare un'altra notte.
	var altare := Vector2(700, Stanza.PAVIMENTO)
	_principale.set("in_rifugio", false)
	_principale.set("punto_riposo", altare)
	Partita.salva(_principale)
	_principale.set("in_rifugio", true)
	_principale.set("in_area_segreta", true)
	_principale.set("punto_riposo", null)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var riposo: Variant = _principale.get("punto_riposo")
	var pulito: bool = not _principale.in_rifugio and not _principale.in_area_segreta and riposo == altare \
			and (Partita.dati.get("riposo", []) as Array).size() == 2
	_verifica("titolo: Continua riparte pulito (niente rifugio né area segreta di prima, l'altare dal salvataggio)", pulito,
			"rifugio %s area %s riposo %s salvato %s" % [_principale.in_rifugio, _principale.in_area_segreta, riposo,
			Partita.dati.get("riposo", [])])
	# Revisione 62 (01 C-06): a ondate finite Continua riprende lo stesso sogno (col varco aperto), non uno nuovo.
	_principale.stanza.sogno_completato = true
	var sogno_prima: int = _principale.sogno
	Partita.salva(_principale)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	_verifica("titolo: a ondate finite Continua riprende lo stesso sogno", _principale.sogno == sogno_prima
			and _principale.stanza.sogno_completato, "sogno %d (era %d), completato %s" % [_principale.sogno, sogno_prima,
			_principale.stanza.sogno_completato])
	_principale.vai_al_rifugio()
	await _fotogrammi(10)
	Partita.salva(_principale)   # "rifugio": true
	var notti := Crescita.notti
	Dispositivo.in_prova = false   # solo qui: nelle prove la notte non passa mai e il controllo non potrebbe fallire
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var nel_rifugio: bool = _principale.in_rifugio
	var dopo_ripresa := Crescita.notti
	_principale.vai_al_rifugio()   # come dopo una morte: qui la notte passa
	await _fotogrammi(4)
	var dopo_ritorno := Crescita.notti
	Dispositivo.in_prova = true
	_verifica("rifugio: Continua non fa passare un'altra notte, un ritorno vero sì", nel_rifugio and dopo_ripresa == notti
			and dopo_ritorno == notti + 1, "rifugio %s notti %d -> %d -> %d" % [nel_rifugio, notti, dopo_ripresa, dopo_ritorno])
	_principale.set("in_rifugio", false)
	_principale.call("_al_primo_livello")


func _prova_titolo_e_salvataggi() -> void:
	# Scrittura sicura: .tmp poi rinomina, copia .bak, lettura dalla copia se il file è rovinato.
	var file := "user://prova_salvataggio.cfg"
	Salvataggio.cancella(file)
	var cfg := ConfigFile.new()
	cfg.set_value("a", "b", 1)
	var primo := Salvataggio.scrivi_cfg(cfg, file)
	cfg.set_value("a", "b", 2)
	var secondo := Salvataggio.scrivi_cfg(cfg, file)
	_verifica("salvataggi: scrittura sicura con copia di riserva", primo and secondo and FileAccess.file_exists(file)
			and FileAccess.file_exists(file + ".bak") and not FileAccess.file_exists(file + ".tmp"))
	var rovinato := FileAccess.open(file, FileAccess.WRITE)
	rovinato.store_string("[a\nb = = = \"")
	rovinato.close()
	var recuperati := Salvataggio.recuperati
	var letto := ConfigFile.new()
	var esito := Salvataggio.leggi_cfg(letto, file)
	_verifica("salvataggi: un file rovinato si riprende dalla copia", esito == OK and int(letto.get_value("a", "b", 0)) == 1
			and Salvataggio.recuperati == recuperati + 1, "esito %d, valore %s" % [esito, str(letto.get_value("a", "b", 0))])
	# Revisione 62 (grave 9): un file rimasto vuoto (spegnimento brusco, disco pieno) non vale come buono: si legge la copia,
	# e scrivendo dopo la copia buona non viene sostituita da quello vuoto.
	cfg.set_value("a", "b", 3)
	Salvataggio.scrivi_cfg(cfg, file)   # file = 3 (la copia resta l'ultima buona)
	var prima_copia := ConfigFile.new()
	prima_copia.load(file + ".bak")
	var buona := int(prima_copia.get_value("a", "b", -1))
	FileAccess.open(file, FileAccess.WRITE).close()   # il file principale resta vuoto
	var letto_vuoto := ConfigFile.new()
	var esito_vuoto := Salvataggio.leggi_cfg(letto_vuoto, file)
	cfg.set_value("a", "b", 4)
	Salvataggio.scrivi_cfg(cfg, file)
	var copia := ConfigFile.new()
	copia.load(file + ".bak")
	_verifica("salvataggi: un file vuoto non vale come buono e non rovina la copia", esito_vuoto == OK
			and buona > 0 and int(letto_vuoto.get_value("a", "b", 0)) == buona and int(copia.get_value("a", "b", 0)) == buona,
			"copia buona %d, letto %s, copia dopo %s" % [buona, letto_vuoto.get_value("a", "b", 0), copia.get_value("a", "b", 0)])
	Salvataggio.cancella(file)
	_verifica("salvataggi: si cancellano anche le copie", not FileAccess.file_exists(file) and not FileAccess.file_exists(file + ".bak"))

	# Partita in corso: si salva e si riprende.
	var memoria_prima := Memoria.stato()
	var percorso_vero := Partita.percorso
	Partita.percorso = "user://prova_partita.cfg"
	Partita.cancella()
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondata = 3
	_g().vita = 5
	_g().munizioni["dardi"] = 3
	_g().arma_distanza = "frecce"
	_principale.set("sogno", 4)
	var salvata := Partita.salva(_principale)
	Partita.carica()
	_verifica("partita: si salva e si rilegge", salvata and Partita.esiste() and int(Partita.dati["ondata"]) == 3
			and int(Partita.dati["vita"]) == 5 and Partita.descrizione() == "Sogno 4 · terza ondata", Partita.descrizione())

	# Schermata iniziale: Continua riporta il sogno salvato.
	var titolo: Titolo = _principale.titolo
	_principale.mostra_titolo()
	await _fotogrammi(30)
	await _scatta("titolo")
	var hud: Hud = _principale.hud
	_verifica("titolo: si apre sopra il gioco in pausa", titolo.visible and get_tree().paused and not hud.visible
			and (titolo.tasti["continua"] as Button).visible and not Partita.attiva)
	_principale.ricomincia_stanza()   # come all'avvio: la stanza dietro il titolo è nuova
	await get_tree().process_frame
	(titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	stanza = _principale.stanza
	_verifica("titolo: Continua riprende ondata, vita, munizioni e arma", not titolo.visible and not get_tree().paused
			and hud.visible and Partita.attiva and stanza.ondata == 3 and _g().vita == 5 and int(_g().munizioni["dardi"]) == 3
			and _g().arma_distanza == "frecce" and int(_principale.get("sogno")) == 4,
			"ondata %d vita %d dardi %d arma %s sogno %d" % [stanza.ondata, _g().vita, _g().munizioni["dardi"], _g().arma_distanza, _principale.get("sogno")])
	# Dal menu di pausa si salva e si torna al titolo.
	_g().vita = 6
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	var menu: Menu = _principale.menu
	menu.get("_al_titolo").visible = true
	(menu.get("_al_titolo") as Button).pressed.emit()
	await _fotogrammi(4)
	Partita.carica()
	_verifica("pausa: \"Salva e torna al titolo\" salva e mostra il titolo", titolo.visible and get_tree().paused and not menu.aperto
			and int(Partita.dati.get("vita", 0)) == 6 and not Partita.attiva, str(Partita.dati))
	# Impostazioni aperte dal titolo: chiudendole si resta al titolo.
	(titolo.tasti["impostazioni"] as Button).pressed.emit()
	await _fotogrammi(4)
	# Dalla 62d dal titolo si aprono subito le impostazioni (niente voci della pausa).
	var aperto_bene: bool = menu.aperto and menu.vista == "impostazioni" and not (menu.get("_al_titolo") as Button).is_visible_in_tree()
	menu.chiudi()
	await _fotogrammi(4)
	_verifica("titolo: le impostazioni si aprono e si torna al titolo", aperto_bene and titolo.visible and get_tree().paused)
	# Tasto Indietro: la prima volta avvisa, la seconda chiude (qui non si chiude davvero).
	var prima_volta := titolo.indietro()
	var seconda_volta := titolo.indietro()
	_verifica("titolo: Indietro due volte per uscire", not prima_volta and seconda_volta)
	# Nuovo sogno con una partita salvata: prima la conferma, poi un sogno nuovo dall'inizio.
	(titolo.tasti["nuovo"] as Button).pressed.emit()
	await _fotogrammi(2)
	var chiede := titolo.in_conferma()
	(titolo.tasti["conferma_si"] as Button).pressed.emit()
	await _aspetta_transizione()
	stanza = _principale.stanza
	_verifica("titolo: Nuovo sogno chiede conferma e riparte da capo", chiede and not titolo.visible and int(_principale.get("sogno")) == 5
			and stanza.ondata == 1 and _g().vita == Giocatore.VITA_MASSIMA and int(Partita.dati.get("sogno", 0)) == 5,
			"sogno %d ondata %d vita %d" % [_principale.get("sogno"), stanza.ondata, _g().vita])
	# Una nuova ondata salva la partita.
	var quante := Partita.salvataggi
	stanza.ondata = 2
	await _fotogrammi(3)
	_verifica("partita: una nuova ondata la salva", Partita.salvataggi > quante and int(Partita.dati.get("ondata", 0)) == 2)
	# Revisione 62 (01 C-07): Continua non taglia i cuori in più (statistica Vita) né la faretra (+3 dardi).
	var crescita := Crescita.stato()
	Crescita.stat["vita"] = 4
	if not Crescita.abilita.has("faretra"):
		Crescita.abilita.append("faretra")
	var vm := _g().vita_massima()
	Partita.dati["vita"] = vm
	Partita.dati["munizioni"] = {"dardi": _g().munizioni_massime("dardi")}
	Partita.applica(stanza)
	var tenuti := vm > Giocatore.VITA_MASSIMA and _g().vita == vm and int(_g().munizioni["dardi"]) == _g().munizioni_massime("dardi") \
			and _g().munizioni_massime("dardi") > int(Giocatore.MUNIZIONI_MASSIME["dardi"])
	_verifica("titolo: Continua tiene i cuori in più e la faretra", tenuti, "vita %d su %d, dardi %d" % [_g().vita, vm, _g().munizioni["dardi"]])
	Crescita.ripristina_stato(crescita)
	await _prova_entra_pulito(titolo)
	Partita.attiva = false
	Partita.cancella()
	Partita.percorso = percorso_vero
	Partita.carica()
	Memoria.ripristina_stato(memoria_prima)
	_principale.set("sogno", 1)
	_principale.ricomincia_stanza()
	await _fotogrammi(10)


func _prova_controlli_del_bot() -> void:
	# Revisione 62 (09 C-10, 08 C-15, 08 C-18): i controlli del bot che prima non potevano fallire, provati su un bot nuovo
	# (non avviato). Le cose si guardano nel gioco: niente formule copiate dal bot.
	var b := Bot.new()
	_principale.add_child(b)
	b.set_process(false)   # non avviato: niente navigatore, il suo _process non deve girare
	b.set_physics_process(false)
	await _fotogrammi(2)
	# 08 C-15: un controllo fallito PRIMA di un combattimento è un errore vero; uno fallito DOPO è "disturbato".
	b.set("_in_tentativo", true)
	var inizio: Dictionary = b.call("_contatori_disturbo") if b.has_method("_contatori_disturbo") else {}
	b.call("_verifica", "controllo finto prima del combattimento", false)
	b.set("_lotte", int(b.get("_lotte")) + 1)
	b.call("_verifica", "controllo finto dopo il combattimento", false)
	b.set("_in_tentativo", false)
	var t: Array = b.get("_tentativo")
	var per_controllo := b.has_method("_disturbata_prima") and t.size() == 2 and not bool(b.call("_disturbata_prima", t[0], inizio)) \
			and bool(b.call("_disturbata_prima", t[1], inizio))
	b.set("_tentativo", [])
	_verifica("bot: un controllo fallito prima di un combattimento resta un errore (disturbato solo se il disturbo viene prima)",
			per_controllo, str(t))
	# 08 C-18: un nemico fermato in altro modo (fisica spenta) mentre si vede conta come una pausa, non solo la tregua.
	# Gli altri nemici della stanza li tiene in tregua la prova stessa: per un momento fuori dal gruppo, così conta solo questo.
	var altri_nemici: Array = get_tree().get_nodes_in_group("nemici")
	for a: Node in altri_nemici:
		a.remove_from_group("nemici")
	var fermo := _bersaglio_colpi("scheletro", 120.0)   # _bersaglio_colpi gli spegne la fisica
	await _fotogrammi(2)
	b.call("_controlla_pause")
	var pausa_vista := int(b.get("_pause_viste")) > 0
	fermo.set_physics_process(true)
	fermo.stato = Nemico.Stato.MORTO
	b.set("_pause_viste", 0)
	b.call("_controlla_pause")
	var morto_no := int(b.get("_pause_viste")) == 0
	fermo.remove_from_group("nemici")
	fermo.queue_free()
	for a: Node in altri_nemici:
		if is_instance_valid(a):
			a.add_to_group("nemici")
	_verifica("bot: un nemico fermo (fisica spenta) che si vede conta come in pausa", pausa_vista and morto_no,
			"vista %s, morto ignorato %s" % [pausa_vista, morto_no])
	# 08 C-18: un cambio d'arma dal menu che non riesce non si conta.
	b.set("_in_partita", true)
	var cambi0 := int(b.get("_cambi_dal_menu"))
	var riuscito: bool = await b.call("_cambia_dal_menu", "arma", "arma_che_non_esiste")
	b.set("_in_partita", false)
	if _principale.menu.aperto:
		_principale.menu.chiudi()
	get_tree().paused = false
	_verifica("bot: un cambio d'arma dal menu non riuscito non si conta", not riuscito and int(b.get("_cambi_dal_menu")) == cambi0,
			"riuscito %s, cambi %d -> %d" % [riuscito, cambi0, int(b.get("_cambi_dal_menu"))])
	# 09 C-10: fermato a metà, il bot lascia a chi gioca una stanza nuova col titolo, e nessun nemico resta in tregua.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var vecchia: Node = _principale.stanza
	var in_tregua := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if in_tregua < 2 and vecchia.is_ancestor_of(n) and (n as Nemico).stato != Nemico.Stato.MORTO:
			(n as Nemico).tregua(true)   # come il difetto del 26/11: nemici rimasti fermi e intoccabili
			in_tregua += 1
	Dispositivo.in_prova = false   # solo qui: nelle prove _lascia_la_stanza_a_chi_gioca non fa niente
	b.call("_lascia_la_stanza_a_chi_gioca")
	Dispositivo.in_prova = true
	await _aspetta_transizione()
	await _fotogrammi(10)
	var titolo: Titolo = _principale.titolo
	var nuova: bool = is_instance_valid(_principale.stanza) and _principale.stanza != vecchia
	var con_titolo := titolo.visible
	var fermi: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.is_queued_for_deletion() or not _principale.stanza.is_ancestor_of(nemico):
			continue
		if nemico.stato != Nemico.Stato.MORTO and (nemico.in_tregua or not nemico.is_physics_processing()):
			fermi.append("%s %s" % [nemico.tipo, nemico.global_position])
	titolo.nascondi()
	get_tree().paused = false
	_principale.hud.visible = true
	_principale.hud.in_pausa(false)
	(_principale.get("_velo") as ColorRect).color.a = 0.0
	await _fotogrammi(10)
	_verifica("bot fermato: stanza nuova, titolo, e i nemici tornano a muoversi e a farsi colpire", in_tregua == 2 and nuova
			and con_titolo and fermi.is_empty(), "in tregua prima %d, stanza nuova %s, titolo %s, fermi %s" % [in_tregua, nuova,
			con_titolo, fermi])
	b.queue_free()
	await _fotogrammi(2)


func _prova_lezione_fallita() -> void:
	# Una lezione che non funziona mai viene messa da parte: il mago non insiste con la raffica.
	var salvata := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.tattiche["mago"] = {"raffica": [9, 0], "anticipo": [3, 1], "dritto": [1, 0]}
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var raffiche := 0
	for i in 200:
		if Memoria.scegli_tattica("mago", "arretra", caso) == "raffica":
			raffiche += 1
	_verifica("la lezione che fallisce sempre viene lasciata", raffiche < 30, "raffica %d su 200" % raffiche)
	Memoria.ripristina_stato(salvata)


func _prova_impostazioni_suoni_aggiornamenti() -> void:
	# Impostazioni (schede, valori consigliati, effetti sul gioco), suoni e aggiornamento dall'app.
	Impostazioni.ripristina()
	var senza_scheda: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		if Impostazioni.scheda_di(chiave) == "":
			senza_scheda.append(chiave)
	_verifica("impostazioni: ogni chiave sta in una scheda", senza_scheda.is_empty(), str(senza_scheda))
	var menu: Menu = _principale.menu
	var senza_controllo: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		if not (menu.get("_controlli") as Dictionary).has(chiave):
			senza_controllo.append(chiave)
	_verifica("impostazioni: ogni chiave ha il suo controllo nel menu", senza_controllo.is_empty(), str(senza_controllo))
	Impostazioni.scrivi("audio/musica", 0.1)
	Impostazioni.scrivi("acc/danni", 0.5)
	Impostazioni.ripristina_scheda("audio")
	_verifica("impostazioni: il ripristino di una scheda tocca solo quella", is_equal_approx(Impostazioni.leggi("audio/musica"), 0.55)
			and is_equal_approx(Impostazioni.leggi("acc/danni"), 0.5))
	# Revisione 62 (06 C-14): il volume non riapplica la grafica, il ripristino avvisa solo per le chiavi cambiate, e un
	# cursore trascinato scrive il file una volta sola, dopo.
	var avvisi: Array = []
	var profili: Array = [0]
	var su_avviso := func(k: String) -> void: avvisi.append(k)
	var su_profilo := func() -> void: profili[0] += 1
	Impostazioni.cambiata.connect(su_avviso)
	Dispositivo.profilo_cambiato.connect(su_profilo)
	Impostazioni.salva_ora()
	for v: float in [0.31, 0.32, 0.33, 0.34]:
		Impostazioni.scrivi("audio/musica", v)
	var letto := ConfigFile.new()
	letto.load(Impostazioni.PERCORSO)
	var non_subito := not is_equal_approx(float(letto.get_value("audio", "musica", 0.0)), 0.34)
	await _fotogrammi(45)
	letto.load(Impostazioni.PERCORSO)
	var poi_scritto := is_equal_approx(float(letto.get_value("audio", "musica", 0.0)), 0.34)
	var profili_audio: int = profili[0]
	avvisi.clear()
	Impostazioni.ripristina()
	Impostazioni.cambiata.disconnect(su_avviso)
	Dispositivo.profilo_cambiato.disconnect(su_profilo)
	Impostazioni.scrivi("acc/danni", 0.5)   # come prima del controllo: lo usa la prova dei danni qui sotto
	_verifica("impostazioni: il volume non riapplica la grafica, il ripristino avvisa solo per ciò che cambia, il file si scrive dopo",
			profili_audio == 0 and avvisi.size() == 2 and avvisi.has("audio/musica") and avvisi.has("acc/danni") and non_subito
			and poi_scritto, "profili %d, avvisi %s, non subito %s, poi scritto %s" % [profili_audio, avvisi, non_subito, poi_scritto])
	# Danni ricevuti a metà: due colpi da 1 tolgono un cuore solo.
	var g := _g()
	if g.stato == Giocatore.Stato.MORTO:
		await _fotogrammi(200)
		g = _g()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_resto_danni", 0.0)
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	_verifica("accessibilità: danni a metà", g.vita == Giocatore.VITA_MASSIMA - 1, "vita %d" % g.vita)
	Impostazioni.scrivi("acc/danni", 0.0)
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	g.subisci(3, g.global_position + Vector2(30, 0), 0.0)
	_verifica("accessibilità: invincibile", g.vita == Giocatore.VITA_MASSIMA - 1, "vita %d" % g.vita)
	Impostazioni.ripristina_scheda("accessibilita")
	g.vita = Giocatore.VITA_MASSIMA
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	await _fotogrammi(40)
	Impostazioni.scrivi("acc/mira", 0)
	_verifica("accessibilità: mira assistita spenta", g.cono_mira() == 0.0 and g.bersaglio_tiro(false) == null)
	Impostazioni.scrivi("acc/mira", 2)
	_verifica("accessibilità: mira assistita forte", g.cono_mira() > Giocatore.MIRA_CONO)
	Impostazioni.scrivi("acc/contorni", true)
	var senza_contorno := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and (n as Nemico).sprite.material == null:
			senza_contorno += 1
	_verifica("accessibilità: contorni chiari sui nemici", senza_contorno == 0, "senza contorno %d" % senza_contorno)
	Impostazioni.ripristina_scheda("accessibilita")
	# Risoluzione interna e grandezza del mondo.
	var finestra := Vector2i(2992, 1344)
	var base := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: Pixel 8 Pro a ×4 come prima", int(base["scala"]) == 4 and base["dimensione"] == Vector2i(748, 336), str(base))
	Impostazioni.scrivi("schermo/scala", 3)
	var tre := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: grandezza ×3 scelta a mano", int(tre["scala"]) == 3 and (tre["dimensione"] as Vector2i).y == 448, str(tre))
	Impostazioni.scrivi("schermo/proporzioni", "16:9")
	var bande := Dispositivo.risoluzione_interna(finestra)
	_verifica("schermo: 16:9 con bande", (bande["area"] as Vector2i) == Vector2i(2389, 1344), str(bande))
	Impostazioni.scrivi("grafica/risoluzione", 0.5)
	var meta := Dispositivo.risoluzione_interna(finestra)
	_verifica("grafica: risoluzione interna 50%", (meta["resa"] as Vector2i) * 2 - (meta["dimensione"] as Vector2i) == Vector2i.ZERO
			or ((meta["resa"] as Vector2i) * 2 - (meta["dimensione"] as Vector2i)).length() <= 2.0, str(meta))
	Impostazioni.ripristina_scheda("schermo")
	Impostazioni.ripristina_scheda("grafica")
	_verifica("schermo: limiti FPS sempre con 30 e 60", Dispositivo.fps_possibili().has(30) and Dispositivo.fps_possibili().has(60))
	# Suoni: ogni file c'è, i canali esistono, suonare conta, le didascalie compaiono.
	var mancanti: Array = []
	for nome in ["passo", "salto", "fendente", "colpo", "colpito", "magia", "esplosione", "forziere", "porta", "ondata", "ui_tocco"]:
		if not Suoni.ha_suono(nome):
			mancanti.append(nome)
	for nome: String in Suoni.STRATI + Suoni.AMBIENTI:
		if not ResourceLoader.exists(Suoni.CARTELLA + nome + ".ogg"):
			mancanti.append(nome)
	_verifica("suoni: file presenti", mancanti.is_empty(), str(mancanti))
	# Musica a strati: stessi 64 s per tutti (suonano insieme), si ripetono senza fine.
	var lunghezze: Array = []
	var ripetuti := true
	for nome: String in Suoni.STRATI.slice(0, 5):
		var b := load(Suoni.CARTELLA + nome + ".ogg") as AudioStreamOggVorbis
		lunghezze.append(snappedf(b.get_length(), 0.01))
		ripetuti = ripetuti and (Suoni.get("_strati") as AudioStreamSynchronized).get_sync_stream(Suoni.STRATI.find(nome)).loop
	_verifica("musica: gli strati (anche quello dei boss) lunghi uguali e ripetuti", lunghezze.all(func(l: float) -> bool: return is_equal_approx(l, 64.0)) and ripetuti,
			str(lunghezze))
	# Brani esterni CC0 (63c punto 3): lunghi, ripetuti, con la loro licenza scritta, spenti nel rifugio e nella quiete salgono a metà.
	var esterni_ok := true
	for nome: String in Suoni.STRATI.slice(5):
		var e := load(Suoni.CARTELLA + nome + ".ogg") as AudioStreamOggVorbis
		esterni_ok = esterni_ok and e.get_length() > 60.0 and (Suoni.get("_strati") as AudioStreamSynchronized).get_sync_stream(Suoni.STRATI.find(nome)).loop
	var licenza := FileAccess.get_file_as_string(Suoni.CARTELLA + "LICENZA_MUSICA_ESTERNA.txt")
	for nome: String in Suoni.STRATI.slice(5):
		esterni_ok = esterni_ok and licenza.contains(nome + ".ogg") and licenza.contains("| CC0 |")
	_verifica("musica: brani esterni CC0 lunghi, ripetuti e con la licenza scritta", esterni_ok and Suoni.STRATI.size() == Suoni.MIX_RIFUGIO.size()
			and Suoni.MIX_RIFUGIO[5] == 0.0 and Suoni.MIX_RIFUGIO[6] == 0.0 and (Suoni.LIVELLI_TENSIONE as Array).all(func(l: Array) -> bool: return l.size() == Suoni.STRATI.size()))
	# La tensione alza e abbassa gli strati: la lotta entra in fretta ed esce piano.
	_principale.stanza.tensione_automatica = false
	Suoni.imposta_tensione(2)
	for i in 17:
		Suoni.call("_process", 0.1)
	var in_lotta: Array = Suoni.guadagni_musica()
	Suoni.imposta_tensione(0)
	for i in 10:
		Suoni.call("_process", 0.1)
	var appena_dopo: Array = Suoni.guadagni_musica()
	for i in 30:
		Suoni.call("_process", 0.1)
	var quiete: Array = Suoni.guadagni_musica()
	_principale.stanza.tensione_automatica = true
	_verifica("musica: la lotta entra in fretta ed esce piano", float(in_lotta[2]) > 0.95 and float(appena_dopo[2]) > 0.5
			and float(quiete[2]) < 0.05 and float(quiete[0]) > 0.95, "%s %s %s" % [in_lotta, appena_dopo, quiete])
	# Nemico sveglio che insegue vicino = tensione 2; nessuno = 0.
	var vicino := Nemico.new()
	vicino.tipo = "scheletro"
	vicino.position = g.global_position + Vector2(120, 0)
	_principale.stanza.add_child(vicino)
	await _fotogrammi(2)
	vicino.stato = Nemico.Stato.INSEGUE
	var con_nemico: int = _principale.stanza.tensione_musicale()
	vicino.queue_free()
	await _fotogrammi(2)
	_principale.stanza.set("_t_ultima_lotta", -99.0)
	_verifica("musica: un nemico addosso è tensione di lotta", con_nemico == 2, "tensione %d" % con_nemico)
	# Scossa della telecamera: trauma che cala da solo e sposta la vista con un rumore morbido.
	g.set("_scossa", 0.6)
	g.call("_process", 0.1)
	var spostata := g.camera.offset.length() > 0.0
	var dopo_un_attimo: float = g.trauma()
	for i in 6:
		g.call("_process", 0.1)
	_verifica("scossa: trauma che sposta la vista e cala da solo", spostata and absf(dopo_un_attimo - 0.42) < 0.01
			and g.trauma() == 0.0 and g.camera.offset == Vector2.ZERO, "%.2f %s" % [dopo_un_attimo, g.camera.offset])
	# Atterraggio pesante: il personaggio si schiaccia un attimo e torna com'era.
	g.set("_velocita_caduta", 620.0)
	g.call("_atterrato")
	var forma_vista := g.sprite.scale / g.sprite.scala_base   # senza la metà della doppia definizione
	var schiacciato := forma_vista.x > 1.1 and forma_vista.y < 0.9
	await get_tree().create_timer(0.25).timeout
	_verifica("atterraggio: schiacciato e poi di nuovo dritto", schiacciato and g.sprite.scale.is_equal_approx(g.sprite.scala_base), str(g.sprite.scale))
	# Sotterraneo: ambiente dell'acqua ed eco più lunga; sott'acqua tutto ovattato.
	Suoni.imposta_zona(true)
	for i in 22:
		Suoni.call("_process", 0.1)
	var amb: Array = Suoni.guadagni_ambiente()
	Suoni.imposta_sott_acqua(true)
	var ovattato := AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Effetti"), 0)
	Suoni.stanza_tolta()
	_verifica("suoni: sotterraneo con il suo ambiente, sott'acqua ovattato", float(amb[1]) > 0.95 and float(amb[0]) < 0.05 and ovattato
			and not AudioServer.is_bus_effect_enabled(AudioServer.get_bus_index(&"Effetti"), 0) and Suoni.zona == "cripta", str(amb))
	var canali := ["Musica", "Effetti", "Ambiente", "Interfaccia"].all(func(b: String) -> bool: return AudioServer.get_bus_index(b) > 0)
	_verifica("suoni: canali musica, effetti, ambiente, interfaccia", canali)
	var prima: int = Suoni.suonati
	await _tocca("salta")
	await _fotogrammi(30)
	g.position.x += 1.0
	Suoni.suona("forziere", g.global_position)
	_verifica("suoni: si sentono salto e forziere", Suoni.suonati > prima and Suoni.ultimi.has("salto") and Suoni.ultimi.has("forziere"),
			str(Suoni.ultimi.slice(-6)))
	Impostazioni.scrivi("acc/didascalie", true)
	Suoni.suona("crollo", g.global_position + Vector2(200, 0))
	await _fotogrammi(2)
	_verifica("accessibilità: didascalia con la direzione", _principale.hud.didascalie_visibili() > 0)
	Impostazioni.ripristina_scheda("accessibilita")
	Impostazioni.scrivi("audio/generale", 0.0)
	_verifica("audio: generale a zero = tutto muto", AudioServer.is_bus_mute(0))
	Impostazioni.ripristina_scheda("audio")
	_verifica("audio: modalità notte automatica solo sul telefono", Suoni.notte_attiva() == false)
	# Aggiornamento: confronto delle versioni e controllo dell'impronta del file scaricato.
	_verifica("aggiornamento: confronto delle versioni", Aggiornatore.confronta("0.1.17", "0.1.9") > 0
			and Aggiornatore.confronta("0.1.16", "0.1.16") == 0 and Aggiornatore.confronta("0.1.2", "0.1.10") < 0)
	var prova_apk := "user://prova_impronta.bin"
	var f := FileAccess.open(prova_apk, FileAccess.WRITE)
	f.store_string("NonNarrato")
	f.close()
	var giusta := FileAccess.get_sha256(prova_apk)
	_verifica("aggiornamento: impronta giusta accettata, sbagliata rifiutata", Aggiornatore.impronta_valida(prova_apk, giusta)
			and not Aggiornatore.impronta_valida(prova_apk, "0".repeat(64)))
	# Revisione 62 (06 C-17): senza impronta (richiesta fallita) il file non si installa.
	_verifica("aggiornamento: senza impronta il file non passa", not Aggiornatore.impronta_valida(prova_apk, ""))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prova_apk))
	# Revisione 62 (06 C-13): un file-segnale rimasto da una versione vecchia non blocca più le letture da Android.
	var segno_prova := "user://prova_segno.txt"
	var vecchio := FileAccess.open(segno_prova, FileAccess.WRITE)
	vecchio.store_string("0.0.1")
	vecchio.close()
	var vecchio_ignorato: bool = not bool(Dispositivo.call("segno_valido", segno_prova)) and not FileAccess.file_exists(segno_prova)
	Dispositivo.call("scrivi_segno", segno_prova)
	var nuovo_vale: bool = bool(Dispositivo.call("segno_valido", segno_prova))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(segno_prova))
	_verifica("dispositivo: un file-segnale di un'altra versione si ignora, uno di questa no", vecchio_ignorato and nuovo_vale)
	# Issue #28: l'errore del motore di quando Android toglie lo schermo si riconosce dal codice di Vulkan, gli altri no.
	_verifica("rapporto: lo schermo tolto da Android si conta a parte, gli altri errori no",
			Rapporto.RegistroMotore.e_schermo_perso("ERRORE rendering_device_driver_vulkan.cpp:3692 (swap_chain_resize) Couldn't get Vulkan surface capabilities (VkResult error -1000000000).")
			and not Rapporto.RegistroMotore.e_schermo_perso("ERRORE rendering_device_driver_vulkan.cpp:3692 (swap_chain_resize) Couldn't get Vulkan surface capabilities (VkResult error -4).")
			and not Rapporto.RegistroMotore.e_schermo_perso("ERRORE rid_owner.h:250 (free) Attempted to free invalid ID"))
	# Issue #28: lo scaricamento tagliato andando in secondo piano (esito 4 sul Pixel) riprende da solo; un file
	# sbagliato o un server che risponde male no (quelli restano errori da mostrare).
	_verifica("aggiornamento: una connessione caduta riprende da sola, gli altri errori no",
			Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_CONNECTION_ERROR) and Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_TIMEOUT)
			and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_SUCCESS) and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR)
			and not Aggiornatore.riprende_da_solo(HTTPRequest.RESULT_BODY_SIZE_LIMIT_EXCEEDED))
	var stato_prima: String = Aggiornatore.stato
	Aggiornatore.stato = "interrotto"
	var pulsante_interrotto := Aggiornatore.testo_pulsante()
	Aggiornatore.stato = stato_prima
	_verifica("aggiornamento: interrotto, il tasto resta \"Aggiorna\"", pulsante_interrotto.begins_with("Aggiorna") or pulsante_interrotto.begins_with("Cerca"), pulsante_interrotto)
	_verifica("aggiornamento: senza plugin sul computer (Android lo ha)", Aggiornatore.plugin == null and Aggiornatore.testo_pulsante() != "")
	# Issue #28 (controllo da capo): ripresa dal punto in cui si era fermato e un limite di tentativi con attese crescenti.
	var cartella := OS.get_user_data_dir() + "/prova_ripresa"
	DirAccess.make_dir_recursive_absolute(cartella)
	var apk := cartella + "/a.apk"
	var parte := cartella + "/a.apk.parte"
	var f1 := FileAccess.open(apk, FileAccess.WRITE)
	f1.store_buffer("ABCDE".to_utf8_buffer())
	f1.close()
	var f2 := FileAccess.open(parte, FileAccess.WRITE)
	f2.store_buffer("FGH".to_utf8_buffer())
	f2.close()
	var unito_206 := Aggiornatore.unisci_parti(apk, parte, 206) and FileAccess.get_file_as_string(apk) == "ABCDEFGH" \
			and not FileAccess.file_exists(parte)
	f2 = FileAccess.open(parte, FileAccess.WRITE)
	f2.store_buffer("TUTTO".to_utf8_buffer())
	f2.close()
	var unito_200 := Aggiornatore.unisci_parti(apk, parte, 200) and FileAccess.get_file_as_string(apk) == "TUTTO"
	DirAccess.remove_absolute(apk)
	DirAccess.remove_absolute(cartella)
	var attese_crescono := Aggiornatore.attesa_ripresa(1) < Aggiornatore.attesa_ripresa(2) \
			and Aggiornatore.attesa_ripresa(2) < Aggiornatore.attesa_ripresa(4)
	# Il ciclo: con la rete che cade sempre si riprova TENTATIVI_MASSIMI volte, poi resta un errore da mostrare.
	var in_secondo := bool(Aggiornatore.get("_in_secondo_piano"))
	Aggiornatore.set("_in_secondo_piano", true)   # niente timer veri (sul computer riaprirebbero la pagina)
	Aggiornatore.set("_tentativi", 0)
	Aggiornatore.set("_gia_scaricati", 0)
	var interrotti := 0
	for i in Aggiornatore.TENTATIVI_MASSIMI + 2:
		Aggiornatore.call("_su_scaricato", HTTPRequest.RESULT_CONNECTION_ERROR, 0, PackedStringArray(), PackedByteArray())
		if Aggiornatore.stato == "interrotto":
			interrotti += 1
		else:
			break
	var finito_in_errore: bool = Aggiornatore.stato == "errore"
	Aggiornatore.set("_in_secondo_piano", in_secondo)
	Aggiornatore.set("_tentativi", 0)
	Aggiornatore.stato = stato_prima
	_verifica("aggiornamento: riprende dal punto giusto (Range), attese crescenti, al massimo %d tentativi poi un errore" %
			Aggiornatore.TENTATIVI_MASSIMI, unito_206 and unito_200 and attese_crescono and interrotti == Aggiornatore.TENTATIVI_MASSIMI
			and finito_in_errore, "206 %s 200 %s attese %s interrotti %d errore %s" % [unito_206, unito_200, attese_crescono,
			interrotti, finito_in_errore])
	Impostazioni.ripristina()


func _prova_riscaldo() -> void:
	# 0.1.52 (rapporti del Pixel): all'avvio la telecamera passa da ogni zona dietro il velo, poi torna al personaggio;
	# i fotogrammi lenti a velo chiuso si contano a parte (chi gioca non li vede).
	var cam: Camera2D = _principale.mondo.get_camera_2d()
	_verifica("avvio: giro delle zone finito e telecamera di nuovo sul personaggio",
			bool(_principale.get("_riscaldo_finito")) and cam == _g().camera, str(cam))
	_verifica("rapporto: sa quando il velo nero è chiuso", Rapporto.velo_chiuso.is_valid() and not _principale.velo_chiuso())
	# Issue #22 (controllo da capo): ogni foglio del gioco è già pronto dopo la preparazione dietro il velo, anche quelli
	# arrivati dopo (Velata, fantasmi...): la prima volta che compaiono non devono fermare il gioco.
	var non_pronti: Array = []
	for f: String in DirAccess.get_files_at("res://arte/sprite"):
		if not f.ends_with(".json") or f.ends_with("_x2.json"):
			continue
		var nome_f := f.get_basename()
		var fogli_pronti: Dictionary = SpriteAnimato._fogli
		if not fogli_pronti.has(nome_f) and not fogli_pronti.has(nome_f + "_x2"):
			non_pronti.append(nome_f)
	_verifica("avvio: tutti i fogli sono preparati dietro il velo (issue #22)", non_pronti.is_empty(), str(non_pronti))
	# Issue #9 (revisione di Gemini): bordi, contorni e maglie delle catene disegnati da pochi nodi (prima un nodo per
	# rettangolo e per maglia: 2176 nodi nella stanza; dalla 0.1.55 circa 1400). Il controllo tiene il margine.
	var nodi: int = _principale.stanza.find_children("*", "", true, false).size()
	var rettangoli_soli: int = _principale.stanza.find_children("*", "ColorRect", true, false).size()
	_verifica("prestazioni: la stanza resta sotto i 1700 nodi e i bordi non sono più un nodo a pezzo", nodi < 1700 and rettangoli_soli < 40,
			"nodi %d, ColorRect %d" % [nodi, rettangoli_soli])
	# Issue #11 (revisione di Gemini): se la stanza cambia durante il giro, il giro si ferma, non tocca la stanza nuova,
	# rimette la telecamera del personaggio e non lascia errori nel registro del motore.
	var errori_prima: int = int((Rapporto.get("_registro") as Object).get("totale"))
	var interrotti: int = int(_principale.get("giri_interrotti"))
	_principale.call("_giro_delle_zone")   # senza await, come fa _riscalda
	await _fotogrammi(3)
	_principale.ricomincia_stanza()
	await _fotogrammi(40)
	_verifica("avvio: stanza cambiata durante il giro delle zone, giro fermato senza errori",
			int(_principale.get("giri_interrotti")) > interrotti and _principale.mondo.get_camera_2d() == _g().camera
			and int((Rapporto.get("_registro") as Object).get("totale")) == errori_prima,
			"interrotti %d, errori %d -> %d" % [int(_principale.get("giri_interrotti")) - interrotti, errori_prima,
			int((Rapporto.get("_registro") as Object).get("totale"))])


func _prova_avvio_bot() -> void:
	# Giro "solo partita" del bot (issue #13): argomenti dell'avvio da `am start` e tasto nel menu.
	var solo: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot-partita"]))
	var con_fasi: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot", "--fasi=partita"]))
	var intero: Array = _principale.fasi_da_argomenti(PackedStringArray(["--bot"]))
	_verifica("avvio del bot: --bot-partita e --bot --fasi=partita fanno solo la partita, --bot il giro intero",
			solo == ["partita"] and con_fasi == ["partita"] and intero.is_empty(), "%s %s %s" % [solo, con_fasi, intero])
	# Sulla Odin l'avvio arriva dall'extra letto dal plugin all'avvio di Dispositivo, prima di Principale._ready (issue #15).
	var avvio_prima: String = Dispositivo.avvio_bot
	Dispositivo.avvio_bot = "partita"
	var da_extra: Array = _principale.fasi_da_argomenti(_principale.argomenti_bot())
	Dispositivo.avvio_bot = avvio_prima
	_verifica("avvio del bot: l'extra nonnarrato_bot=partita del plugin fa solo la partita", da_extra == ["partita"], str(da_extra))
	var tasto: Button = null
	for b: Node in _principale.menu.find_children("*", "Button", true, false):
		if (b as Button).text == "Bot: solo partita":
			tasto = b
	_verifica("avvio del bot: nel menu c'è «Bot: solo partita», collegato all'avvio", tasto != null
			and _principale.menu.bot_partita_richiesto.get_connections().size() >= 1)


func _prova_dispositivo() -> void:
	# Riconoscimento del dispositivo: livello consigliato, nome del processore, dati del plugin, energia.
	var d := Dispositivo
	_verifica("dispositivo: poca memoria = qualità bassa", d.consiglia_da({"ram_mb": 2048, "core": 8})[0] == "bassa"
			and d.consiglia_da({"poca_memoria": true, "ram_mb": 8000, "core": 8})[0] == "bassa")
	_verifica("dispositivo: grafica potente e memoria = alta", d.consiglia_da({"gpu": "Adreno (TM) 740", "ram_mb": 12000, "core": 8})[0] == "alta"
			and d.consiglia_da({"gpu": "Mali-G57", "ram_mb": 6000, "core": 8, "classe_prestazioni": 33})[0] == "alta")
	_verifica("dispositivo: fascia media = media", d.consiglia_da({"gpu": "Mali-G57", "ram_mb": 4000, "core": 8})[0] == "media")
	_verifica("dispositivo: nome commerciale del processore", d.nome_processore({"soc_modello": "SM8550", "soc_produttore": "QTI"}) == "Snapdragon 8 Gen 2 (SM8550)"
			and d.nome_processore({"soc_modello": "MT6985", "soc_produttore": "Mediatek"}) == "Mediatek MT6985",
			d.nome_processore({"soc_modello": "SM8550", "soc_produttore": "QTI"}))
	# Dati come li darebbe il plugin sulla Odin.
	var salvate: Dictionary = d.info.duplicate(true)
	var prima := [d.livello_consigliato, d.motivo_consiglio]
	d.call("_unisci_info", JSON.stringify({"produttore": "AYN", "modello": "Odin2 Portal", "android": "13", "sdk": 33,
			"soc_modello": "SM8550", "soc_produttore": "QTI", "core": 8, "ram_mb": 7680, "ram_libera_mb": 3100,
			"classe_prestazioni": 0, "spazio_libero_mb": 90000, "spazio_totale_mb": 120000, "giroscopio": true,
			"vibrazione": true, "vibrazione_dosabile": true, "frequenza_max_mhz": 3187}))
	_verifica("dispositivo: i dati del plugin riempiono memoria e processore", int(d.info["ram_mb"]) == 7680
			and String(d.info["processore"]).begins_with("Snapdragon 8 Gen 2") and d.info["modello"] == "Ayn Odin2 Portal"
			and d.info["versione_sistema"] == "Android 13", str(d.info))
	_principale.menu.call("_testi_informativi")
	var testo: String = _principale.menu.testo_info("dispositivo")
	_verifica("dispositivo: il menu dice cosa ha riconosciuto", testo.contains("Snapdragon 8 Gen 2") and testo.contains("7.5 GB")
			and testo.contains("3.19 GHz") and testo.contains("giroscopio"), testo)
	# Risparmio energetico: in automatico un livello in meno e 30 FPS; la modalità "prestazioni" vince.
	Impostazioni.scrivi("grafica/qualita", "auto")
	Impostazioni.scrivi("grafica/limite_fps", 0)
	d.livello_consigliato = "alta"
	d.aggiorna_energia(0, 1)
	d.applica()
	var normale := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(1, 1)
	var risparmio := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(1, 2)
	var prestazioni := [d.livello, d.fps_obiettivo]
	d.aggiorna_energia(0, 3)
	var batteria := [d.livello, d.fps_obiettivo]
	_verifica("dispositivo: risparmio energetico = un livello in meno e 30 FPS", normale == ["alta", 60] and risparmio == ["media", 30]
			and prestazioni == ["alta", 60] and batteria == ["media", 30], "%s %s %s %s" % [normale, risparmio, prestazioni, batteria])
	d.aggiorna_energia(-1, 0)
	d.info = salvate
	d.applica()
	d.livello_consigliato = prima[0]
	d.motivo_consiglio = prima[1]
	Impostazioni.ripristina()
