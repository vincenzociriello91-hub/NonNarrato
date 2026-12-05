extends "res://test/prove/sistema.gd"
# Prove: il bot e i suoi controlli.

func _prova_riparo_bot() -> void:
	# 0.1.52 (rapporto del Pixel 0.1.49: due morti contro il mago della cripta): ferito, il bot si ripara da chi tira da
	# lontano dove non lo vede, invece di allontanarsi allo scoperto. Nella sala della cripta non c'è riparo raggiungibile
	# dal mago della balconata (pilastri solo disegnati, balconata che si attraversa, sotto la terrazza l'alcova chiusa):
	# lì il bot si allontana tirando. Qui si cercano nella stanza i posti dove un riparo c'è, e ogni riparo trovato deve
	# essere davvero nascosto e sullo stesso piano.
	var bot: Bot = _principale.bot
	var trovati := 0
	var sbagliati: Array = []
	var mago := _bersaglio_colpi("mago", 200.0)
	for x in range(200, int(Stanza.LARGHEZZA) - 200, 80):
		for dx: float in [-260.0, 260.0]:
			_g().global_position = Vector2(x, Stanza.PAVIMENTO)
			mago.global_position = Vector2(x + dx, Stanza.PAVIMENTO)
			var riparo: float = bot.call("_riparo_da", mago)
			if is_nan(riparo):
				continue
			trovati += 1
			var raggio := PhysicsRayQueryParameters2D.create(mago.centro(), Vector2(riparo, Stanza.PAVIMENTO - 22.0), Effetti.S_MONDO)
			if _g().get_world_2d().direct_space_state.intersect_ray(raggio).is_empty():
				sbagliati.append(Vector2(x, riparo))
	mago.queue_free()
	_g().global_position = Stanza.INIZIO
	_g().velocity = Vector2.ZERO
	_verifica("bot: ferito trova i ripari dai maghi, e sono davvero nascosti", trovati > 0 and sbagliati.is_empty(),
			"trovati %d, sbagliati %s" % [trovati, str(sbagliati)])
	await _fotogrammi(30)


func _prova_navigatore_impara() -> void:
	# 0.1.52 (rapporti del Pixel 0.1.41: punto di stacco che oscillava di ±18 px): uno scarto che riesce resta anche
	# dopo un errore isolato, e un errore causato da un colpo nemico non cambia niente. Arco finto, tolto alla fine:
	# l'esperienza vera del bot non cambia.
	var nav := Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali())
	var arco := {"da": "prova_a", "a": "prova_b", "tipo": "salto", "stacco": 100.0, "verso": 1, "altezza": 0.0}
	var k := nav.chiave(arco)
	nav.esito(arco, true)
	nav.esito(arco, true)
	nav.esito(arco, false)
	var dopo_un_errore := float(nav.esperienza[k]["scarto"])
	nav.esito(arco, false, true)
	var dopo_un_colpo := float(nav.esperienza[k]["scarto"])
	nav.esito(arco, false)
	nav.esito(arco, false)
	var dopo_tre := float(nav.esperienza[k]["scarto"])
	nav.esperienza.erase(k)
	nav.call("_salva")
	_verifica("bot: il punto di stacco che riesce resta dopo un errore isolato e dopo un colpo nemico",
			dopo_un_errore == 0.0 and dopo_un_colpo == 0.0 and dopo_tre != 0.0,
			"%s %s %s" % [dopo_un_errore, dopo_un_colpo, dopo_tre])
	# Issue #11 (revisione di Gemini): con lo scarto 0 riuscito una volta su due e gli altri mai provati, dopo l'errore se
	# ne prova uno nuovo (a parità vince il meno provato; prima restava sempre 0).
	nav.esito(arco, true)
	nav.esito(arco, false)
	var a_parita := float(nav.esperienza[k]["scarto"])
	nav.esperienza.erase(k)
	nav.call("_salva")
	_verifica("bot: a parità il navigatore prova uno scarto mai provato", a_parita != 0.0, str(a_parita))


func _prova_trappole_bot() -> void:
	# 0.1.52 (rapporto del Pixel 0.1.49: 4 colpi degli spuntoni in 4 secondi): combattendo il bot esce dagli spuntoni
	# che stanno per scattare, dal lato più vicino.
	var sp: Spuntoni = null
	for n: Node in get_tree().get_nodes_in_group("trappole"):
		if n is Spuntoni:
			sp = n
			break
	if sp == null:
		_verifica("bot: esce dagli spuntoni che stanno per scattare", false, "nessuno spuntone")
		return
	for i in 600:
		if not sp.sicura_per(0.6) and sp.sicura_per(0.15):
			break
		await _fotogrammi(1)
	var g := _g()
	g.global_position = sp.global_position
	g.velocity = Vector2.ZERO
	await _fotogrammi(1)
	var bot: Bot = _principale.bot
	var uscito: bool = await bot.call("_esci_dalla_trappola")
	var z := sp.zona()
	_verifica("bot: esce dagli spuntoni che stanno per scattare", uscito and not z.grow(4.0).has_point(_g().global_position),
			"uscito %s, posto %s, zona %s" % [uscito, str(_g().global_position.round()), str(z)])
	await _fotogrammi(60)


func _prova_ritirata_bot() -> void:
	# 0.1.72: chiuso contro il bordo con 1 di vita, la ritirata non spostava il bot ma risultava riuscita: scelta 87854 volte
	# di fila (1481 s fermo). Ora, se non ci si allontana, la ritirata è fallita (e dopo due volte si cambia scelta).
	var g := _g()
	await _sposta(Vector2(60, Stanza.PAVIMENTO), -1)
	var n := _bersaglio_colpi("scheletro", -40.0)   # il bordo è a sinistra: il nemico sta fra il bot e... il bordo stesso
	n.global_position = g.global_position + Vector2(50.0, 0.0)
	n.verso = -1
	await _fotogrammi(3)
	g.global_position = Vector2(60, Stanza.PAVIMENTO)
	var bot: Bot = _principale.bot
	var riuscita: bool = await bot.call("_ritirata", n)
	_verifica("bot: la ritirata chiusa contro il bordo non conta come riuscita", not riuscita,
			"riuscita %s, posto %s" % [riuscita, str(_g().global_position.round())])
	n.queue_free()
	await _fotogrammi(10)


func _prova_bot_contro_tiratore() -> void:
	# Controllo da capo (prova completa 133a): camminando sotto un mago che tira da una piattaforma, il bot schivava per un
	# minuto senza mai affrontarlo, finché moriva. Ora dopo quattro schivate dallo stesso tiratore lo va ad affrontare.
	var bot: Bot = _principale.bot
	var bot_di_prova := bot == null
	if bot_di_prova:
		bot = Bot.new()
		_principale.add_child(bot)
		bot.set("_nav", Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali()))
		(bot.get("_nav") as Navigatore).condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
		(bot.get("_caso") as RandomNumberGenerator).seed = 4242
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var mago := _bersaglio_colpi("mago", 0.0)
	mago.global_position = Vector2(640, 290)
	await _fotogrammi(2)
	mago.set_physics_process(true)
	mago.call("_cambia", Nemico.Stato.FERMO)
	var prima := Rapporto.contatore("bot_affronta_chi_tira")
	await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
	g = _g()
	for giro in 40:   # come nel caso vero: il bot aspetta lì sotto, difendendosi (fino a 40 s)
		if Rapporto.contatore("bot_affronta_chi_tira") > prima or not is_instance_valid(mago):
			break
		g.vita = Giocatore.VITA_MASSIMA
		await bot.call("_veglia", 60)
	var affrontato := Rapporto.contatore("bot_affronta_chi_tira") > prima
	_rilascia_tutto()
	_verifica("bot: sotto un mago che tira, dopo qualche schivata lo va ad affrontare invece di schivare per sempre", affrontato,
			"affrontato %s, mago %s" % [affrontato, "battuto" if not is_instance_valid(mago) or mago.stato == Nemico.Stato.MORTO else "vivo"])
	if is_instance_valid(mago):
		mago.queue_free()
	if bot_di_prova:
		bot.queue_free()
	for n: Variant in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	_g().vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_bot_ambiente() -> void:
	# Controllo da capo (riga 15): il bot usa l'ambiente come chi gioca. Sa cosa c'è dietro al nemico (trappola, acqua, vuoto)
	# e, combattendo davanti agli spuntoni, prova a spingerci il nemico con un colpo caricato.
	var bot: Bot = _principale.bot
	var bot_di_prova := bot == null   # girando da sola (--solo-prova) non c'è il bot: uno minimo, senza avviarlo
	if bot_di_prova:
		bot = Bot.new()
		_principale.add_child(bot)
		bot.set("_nav", Navigatore.new(Stanza.superfici(), Stanza.passaggi_speciali()))
		(bot.get("_nav") as Navigatore).condizione = func(nome: String) -> bool: return _principale.stanza.condizione(nome)
		(bot.get("_caso") as RandomNumberGenerator).seed = 4242
	var punte: Spuntoni = _principale.stanza.meccanismi["spuntoni"]
	var z := punte.zona()
	var finto := _bersaglio_colpi("scheletro", 40.0)
	finto.global_position = Vector2(z.position.x - 20.0, Stanza.PAVIMENTO)
	var davanti_trappola: String = bot.call("_ambiente_dietro", finto, 1)
	finto.global_position = Vector2(600, Stanza.PAVIMENTO)
	var aperto: String = bot.call("_ambiente_dietro", finto, 1)
	finto.global_position = Vector2(2492, 352)
	var bordo: String = bot.call("_ambiente_dietro", finto, -1)
	finto.queue_free()
	_verifica("bot e ambiente: sa cosa c'è dietro al nemico (trappola, niente, vuoto)", davanti_trappola == "trappola"
			and aperto == "" and bordo == "caduta", "%s, %s, %s" % [davanti_trappola, aperto, bordo])
	# Combattendo davanti agli spuntoni ci prova davvero (la voglia di base è alta; qui la si mette al massimo).
	var mosse_prima: Dictionary = (bot.get("_mosse") as Dictionary).duplicate(true)
	(bot.get("_mosse") as Dictionary)["scheletro"] = {"ambiente": [0, 40]}
	await _sposta(Vector2(z.position.x - 70.0, Stanza.PAVIMENTO), 1)
	var g := _g()
	var spinte := Rapporto.contatore("bot_spinte_ambiente")
	# Il Sepolto è sveglio e reagisce (para, schiva, colpisce): un incontro può finire senza l'occasione buona. Fino a cinque
	# incontri, ognuno da capo (in compilazione uno solo a volte non bastava; con tre falliva ancora ogni tanto, 05/12).
	for tentativo in 5:
		if Rapporto.contatore("bot_spinte_ambiente") > spinte:
			break
		await _sposta(Vector2(z.position.x - 70.0, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		var n := _bersaglio_colpi("scheletro", 40.0)
		n.global_position = Vector2(z.position.x - 22.0, Stanza.PAVIMENTO)
		n.verso = -1
		await _fotogrammi(2)
		n.set_physics_process(true)
		n.call("_cambia", Nemico.Stato.INSEGUE)
		await bot.call("_combatti_contro", n, 420)
		_rilascia_tutto()
		if is_instance_valid(n):
			n.queue_free()
		await _fotogrammi(2)
	_verifica("bot e ambiente: davanti agli spuntoni prova a spingerci il nemico", Rapporto.contatore("bot_spinte_ambiente") > spinte,
			"spinte +%d, critici del bot %d" % [Rapporto.contatore("bot_spinte_ambiente") - spinte, Rapporto.contatore("bot_critici_ambiente")])
	bot.set("_mosse", mosse_prima)
	if bot_di_prova:
		bot.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(20)


func _prova_bot_giocatore() -> void:
	# 62e (issue #36): i pezzi nuovi del cervello del bot, su un bot nuovo non avviato. La partita intera (livelli,
	# rifugio, portale, persone, segreti) la controlla il bot stesso nella prova completa.
	var b := Bot.new()
	_principale.add_child(b)
	b.set_process(false)
	b.set_physics_process(false)
	await _fotogrammi(2)
	var g := _g()
	var monete := g.monete
	var fiasche := g.fiasche
	g.monete = 0
	_verifica("62e: senza monete il bot dal mercante sceglie «Niente»", int(b.call("_scelta_dal_banco", g)) == Postazione.MERCE.size())
	g.monete = 999
	g.fiasche = 0
	var i := int(b.call("_scelta_dal_banco", g))
	var compra_bene := i >= 0 and i < Postazione.MERCE.size() and Postazione.scorta(String(Postazione.MERCE[i][2])) > 0
	_verifica("62e: con le monete compra una cosa che il banco ha ancora", compra_bene, "scelta %d" % i)
	g.fiasche = g.fiasche_massime()
	i = int(b.call("_scelta_dal_banco", g))
	_verifica("62e: a fiasche piene non compra una fiasca", i >= Postazione.MERCE.size() or String(Postazione.MERCE[i][2]) != "fiasca",
			"scelta %d" % i)
	g.monete = monete
	g.fiasche = fiasche
	# Un nemico che non si raggiunge si lascia stare, e ogni volta più a lungo (fino a sei volte): niente giri senza fine.
	var raro := Nemico.new()
	var durate: Array = []
	for volta in 8:
		b.call("_ignora", raro, 10)
		durate.append(int((b.get("_ignorati") as Dictionary)[raro.get_instance_id()]) - Engine.get_physics_frames())
	_verifica("63: un nemico irraggiungibile si ignora sempre più a lungo, fino a sei volte",
			absi(int(durate[0]) - 600) <= 2 and absi(int(durate[1]) - 1200) <= 2 and absi(int(durate[5]) - 3600) <= 2 and absi(int(durate[7]) - 3600) <= 2,
			str(durate))
	raro.free()
	# Ogni cosa interagibile della stanza ha un nome che il rapporto capisce (non il nome di classe di Godot).
	var sconosciuti: Array = []
	for n: Node in get_tree().get_nodes_in_group("interagibili"):
		var tipo := String(b.call("_tipo_interagibile", n))
		if tipo == n.get_class().to_lower():
			sconosciuti.append(n.name)
	_verifica("62e: il bot riconosce ogni cosa interagibile della stanza", sconosciuti.is_empty(), str(sconosciuti))
	# Il resoconto dei posti dice cosa c'era e non è stato toccato.
	b.set("_luoghi", {"posto": {"presenti": {"npc": 1, "ricordo": 2, "soglia": 1}, "usati": {"npc": 1}}})
	var r: Dictionary = b.call("_resoconto_luoghi")
	_verifica("62e: il rapporto elenca ciò che resta mai toccato (la soglia dei finali no)",
			(r["posto"]["mai_toccati"] as Array) == ["ricordo"], str(r))
	b.queue_free()
	await _fotogrammi(2)


func _prova_bot_fermato_bene() -> void:
	# Revisione 62 (gravi 10, 12, 13): fermato durante un velo nero il bot aspetta che finisca e poi rimette la stanza di
	# prova e il titolo (prima non succedeva niente e la partita di chi gioca non si salvava più); riparando un bot
	# interrotto la crescita di chi gioca torna nel suo posto, non nel primo.
	var titolo: Titolo = _principale.titolo
	_principale.set("in_rifugio", true)
	_principale.set("_in_transizione", true)   # un velo nero in corso (cambio di stanza, morte)
	_principale.dopo_il_bot()
	await _fotogrammi(30)
	var aspetta := not titolo.visible
	_principale.set("_in_transizione", false)
	await _fotogrammi(60)
	var pulito: bool = titolo.visible and not _principale.in_rifugio and _principale.livello_attivo.is_empty()
	titolo.nascondi()
	get_tree().paused = false
	_principale.hud.visible = true
	_principale.hud.in_pausa(false)
	(_principale.get("_velo") as ColorRect).color.a = 0.0
	await _fotogrammi(10)
	_verifica("bot fermato durante un velo: aspetta, poi stanza di prova e titolo", aspetta and pulito,
			"aspetta %s, titolo e stanza di prova %s" % [aspetta, pulito])
	var crescita := Crescita.stato()
	var posto_prima := Salvataggio.posto()
	Salvataggio.cambia_posto(2)
	Crescita.percorso = Crescita.PERCORSO   # come all'avvio, prima che qualcuno abbia letto la crescita
	Crescita._caricata = false
	var stato_bot := {"crescita": Crescita.stato()}
	Crescita.percorso = Crescita.PERCORSO
	Crescita._caricata = false
	(stato_bot["crescita"] as Dictionary)["essenza"] = 555
	var impronta_primo := FileAccess.get_md5(Crescita.PERCORSO) if FileAccess.file_exists(Crescita.PERCORSO) else ""
	Bot._rimetti(stato_bot)
	var primo_intatto := (FileAccess.get_md5(Crescita.PERCORSO) if FileAccess.file_exists(Crescita.PERCORSO) else "") == impronta_primo
	var nel_posto := Crescita.percorso == Salvataggio.nel_posto("crescita.cfg", 2)
	var letto := ConfigFile.new()
	letto.load(Salvataggio.nel_posto("crescita.cfg", 2))
	var scritta := int((letto.get_value("crescita", "stato", {}) as Dictionary).get("essenza", 0)) == 555
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 2))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 2))
	Salvataggio.cambia_posto(posto_prima)
	Crescita.ripristina_stato(crescita)
	_verifica("bot interrotto col posto 2: riparando, la crescita torna nel posto 2 (il posto 1 non si tocca)", nel_posto
			and scritta and primo_intatto, "percorso %s, scritta %s, posto 1 intatto %s" % [Crescita.percorso, scritta, primo_intatto])
