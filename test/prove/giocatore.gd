extends "res://test/prove/stanza.gd"
# Prove: giocatore, colpi, tiri, armi, stati, combattimento.

func _prova_giu_salto_direzione() -> void:
	# Revisione 62 (grave 6): giù + salto tenendo una direzione: si scende attraverso la piattaforma passante senza
	# riprenderla con le mani, e dopo le piattaforme passanti reggono di nuovo.
	var calmi: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			calmi.append(n)
	var esiti: Array = []
	for verso: int in [1, -1]:
		await _sposta(Vector2(640, 280), verso)
		await _fotogrammi(20)
		var g := _g()
		var su: bool = g.is_on_floor() and g.call("_su_piattaforma")
		var y0 := g.global_position.y
		var scavalchi := Rapporto.contatore("scavalchi") + Rapporto.contatore("issate")
		Input.action_press("giu")
		Input.action_press("destra" if verso > 0 else "sinistra")
		await _fotogrammi(2)
		await _tocca("salta")
		await _fotogrammi(60)
		_rilascia_tutto()
		await _fotogrammi(30)
		var sceso := g.global_position.y > y0 + 40.0
		var regge := g.get_collision_mask_value(2)
		var ripreso := Rapporto.contatore("scavalchi") + Rapporto.contatore("issate") > scavalchi
		if not (su and sceso and regge and not ripreso):
			esiti.append("verso %d: sopra %s, sceso %s (%.0f -> %.0f), piattaforme %s, ripresa %s" % [verso, su, sceso, y0,
					g.global_position.y, regge, ripreso])
	_verifica("giù + salto con una direzione: si scende dalla piattaforma passante e poi le piattaforme reggono", esiti.is_empty(),
			str(esiti))
	for n: Node in calmi:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _prova_mosse_speciali() -> void:
	# Controllo da capo (riga 29): giù + Attacca = la mossa in più della famiglia d'arma. Si sblocca trovando un'arma di
	# quella famiglia (non quelle di partenza); costa stamina; ognuna ha i suoi numeri (stordisce, rompe, spinge, allunga).
	var aspetto := Equipaggiamento.stato()
	var crescita_prima := Crescita.stato()
	# Lo sblocco (fuori dalle prove): senza armi trovate niente; trovata la lama dei sepolti, la spada sì, l'ascia no.
	Crescita.ripristina_stato({}, false)
	Dispositivo.in_prova = false
	var nessuna := Armi.speciale_sbloccata("spada")
	Crescita.sbloccati.append("lama_sepolti")
	var spada := Armi.speciale_sbloccata("spada")
	var ascia := Armi.speciale_sbloccata("ascia")
	Dispositivo.in_prova = true
	Crescita.ripristina_stato(crescita_prima)
	_verifica("mosse speciali: si sbloccano trovando un'arma di quella famiglia", not nessuna and spada and not ascia,
			"%s %s %s" % [nessuna, spada, ascia])
	var mancano: Array = []
	var g := _g()
	for fam: String in Armi.SPECIALI:
		var id := ""
		for a: String in Armi.FAMIGLIA_DI:
			if Armi.famiglia(a) == fam and Equipaggiamento.OGGETTI.has(a):
				id = a
				break
		if id == "":
			mancano.append(fam + ": nessuna arma")
			continue
		Equipaggiamento.indossa("arma", id)
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g = _g()
		_rilascia_tutto()
		await _fotogrammi(6)
		g.stamina = Giocatore.STAMINA_MASSIMA
		var n := _bersaglio_colpi("scheletro", 34.0)
		n.vita = 20
		await _fotogrammi(2)
		var prima := Rapporto.contatore("speciale_" + fam)
		Input.action_press("giu")
		await _tocca("attacca")
		await _fotogrammi(2)
		var colpo := g.colpo_attuale()
		var stamina_dopo := g.stamina   # subito: a terra torna in fretta
		Input.action_release("giu")
		await _fotogrammi(40)
		var dati: Dictionary = Armi.SPECIALI[fam]
		var ok := String(colpo.get("speciale", "")) == String(dati["nome"]) and Rapporto.contatore("speciale_" + fam) == prima + 1 \
				and stamina_dopo <= Giocatore.STAMINA_MASSIMA - Armi.STAMINA_SPECIALE * 0.8 and n.vita < 20
		if dati.has("stordisce") and not n.stordito() and n.vita > 0:
			ok = ok and float(n.get("_t_stordito")) > 0.0 or ok and n.stato == Nemico.Stato.COLPITO
		if not ok:
			mancano.append("%s: colpo %s, vita %d, stamina %.0f" % [fam, str(colpo.get("speciale", "")), n.vita, stamina_dopo])
		n.queue_free()
		await _fotogrammi(20)
	Equipaggiamento.ripristina_stato(aspetto)
	_verifica("mosse speciali: giù + Attacca fa la mossa della famiglia, ferisce e costa stamina (tutte le famiglie)",
			mancano.is_empty(), str(mancano))
	# Senza fiato non parte: resta il colpo normale.
	g = _g()
	g.stamina = 5.0
	Input.action_press("giu")
	await _tocca("attacca")
	await _fotogrammi(2)
	var senza := g.colpo_attuale()
	Input.action_release("giu")
	await _fotogrammi(40)
	_verifica("mosse speciali: senza stamina parte il colpo normale", not senza.has("speciale"), str(senza))
	g.stamina = Giocatore.STAMINA_MASSIMA


func _prova_da_giocatore() -> void:
	# Le cose trovate guardando il gioco come un giocatore esigente (0.1.23).
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	_verifica("da giocatore: il riquadro tecnico parte spento", Impostazioni.PREDEFINITE["gioco/debug"] == false)
	# Nessun nemico parte dentro un forziere.
	var dentro := []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		for f: Node in get_tree().get_nodes_in_group("forzieri"):
			var fz := f as Node2D
			if absf(fz.global_position.y - e.global_position.y) < 12.0 \
					and absf(fz.global_position.x - e.global_position.x) < e.mezza_larghezza() + Nemico.FORZIERE_MEZZO:
				dentro.append("%s@%s" % [e.tipo, str(e.global_position.round())])
	_verifica("da giocatore: nessun nemico parte dentro un forziere", dentro.is_empty(), str(dentro))
	# Un nemico fermo dentro un forziere se ne scosta da solo.
	var mago: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mago" and (n as Nemico).global_position.x < 1000:
			mago = n
	var forziere := stanza.meccanismi["forziere_cripta"] as Node2D
	_g().global_position = Vector2(2700, Stanza.PAVIMENTO)   # lontano: il mago resta fermo
	mago.global_position = forziere.global_position + Vector2(4, 0)
	mago.velocity = Vector2.ZERO
	await _fotogrammi(90)
	var distanza := absf(mago.global_position.x - forziere.global_position.x)
	_verifica("da giocatore: un nemico fermo esce dal forziere", distanza >= mago.mezza_larghezza() + Nemico.FORZIERE_MEZZO - 1.0,
			"%.1f px" % distanza)
	# Nessun nemico cammina sul posto contro un corpo (bug del 26/11/2026, dopo i corpi solidi della 0.1.22).
	await _prova_sul_posto(stanza)
	stanza = _principale.stanza   # la prova ricomincia la stanza
	# Frecce e dardi: puntano dove volano e, mirando, arrivano sul bersaglio nonostante la caduta.
	for tipo_colpo: String in ["freccia", "dardo", "freccia_eroe"]:
		var g_tiro := Proiettile.gravita_di(tipo_colpo)
		var da := Vector2(100, 400)
		var meta := Vector2(260, 330)
		var v := Proiettile.lancio(da, meta, 300.0, g_tiro)
		var p := da
		var migliore := 9999.0
		for passo in 120:
			v.y += g_tiro / 60.0
			p += v / 60.0
			migliore = minf(migliore, p.distance_to(meta))
		_verifica("da giocatore: %s arriva dove mira" % tipo_colpo, g_tiro > 0.0 and migliore < 6.0, "%.1f px" % migliore)
	var freccia := Proiettile.new()
	freccia.tipo = "freccia"
	freccia.autore = _g()
	freccia.velocita = Vector2(-200, 150)
	freccia.position = Vector2(300, 200)
	stanza.add_child(freccia)
	await _fotogrammi(2)
	if is_instance_valid(freccia):
		var punta := Vector2.LEFT.rotated(freccia.rotation)
		_verifica("da giocatore: la freccia nemica punta dove vola", punta.dot(freccia.velocita.normalized()) > 0.98,
				"%.2f" % punta.dot(freccia.velocita.normalized()))
		freccia.queue_free()
	# Il bot ricomincia la stanza dietro il velo nero (prima sembrava teletrasportarsi).
	var stanza_prima: Node = _principale.stanza
	var velo := _principale.get("_velo") as ColorRect
	var nero_visto := false
	var attesa: Signal = get_tree().process_frame
	_principale.ricomincia_con_velo("prova")
	for i in 120:
		await attesa
		nero_visto = nero_visto or velo.color.a > 0.95
	_verifica("da giocatore: la stanza ricomincia dietro il velo nero", nero_visto and _principale.stanza != stanza_prima
			and velo.color.a < 0.05 and not bool(_principale.get("_in_transizione")), "velo %.2f" % velo.color.a)
	stanza = _principale.stanza
	# Personaggio e nemici non fanno ombra: le loro ombre erano strisce scure dalle torce.
	var ombre := 0
	for n: Node in [_g()] + get_tree().get_nodes_in_group("nemici"):
		for o: Node in n.get_children():
			if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
				ombre += 1
	_verifica("da giocatore: personaggi senza strisce d'ombra", ombre == 0, str(ombre))
	# Neanche oggetti e meccanismi fanno ombra, e in automatico le torce non ne proiettano a nessun livello.
	var ombre_oggetti: Array = []
	for gruppo in ["rompibili", "casse", "interagibili"]:
		for n: Node in get_tree().get_nodes_in_group(gruppo):
			for o: Node in n.get_children():
				if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
					ombre_oggetti.append(n.name)
	for n: Node in stanza.find_children("*", "", true, false):
		if not (n is Struttura or n is Porta or n is EnigmaBracieri):
			continue
		for o: Node in n.get_children():
			if o is LightOccluder2D and (o as LightOccluder2D).occluder_light_mask != 0:
				ombre_oggetti.append(n.name)
	_verifica("da giocatore: oggetti senza strisce d'ombra", ombre_oggetti.is_empty(), str(ombre_oggetti))
	# Le torce non usano più le ombre del motore (coni neri fino al soffitto): le ombre dei muri le fa il materiale.
	var coni: Array = stanza.find_children("*", "PointLight2D", true, false).filter(
			func(l: PointLight2D) -> bool: return l.shadow_enabled)
	_verifica("da giocatore: nessuna luce con le ombre del motore (coni neri)", coni.is_empty(), str(coni.map(func(l: Node) -> String: return l.get_path())))
	# I messaggi stanno in alto e la frase del risveglio sopra il velo nero.
	var hud: Hud = _principale.hud
	var area: Vector2 = hud.get_viewport().get_visible_rect().size
	var msg := hud.get("_messaggio") as Label
	_verifica("da giocatore: i messaggi stanno in alto", msg.position.y < area.y * 0.2, "%.0f su %.0f" % [msg.position.y, area.y])
	var scritta := _principale.get("_scritta_velo") as Label
	_verifica("da giocatore: la frase del risveglio sta sopra il velo", scritta != null
			and (scritta.get_parent() as CanvasLayer).layer > hud.layer)
	# Interruttori del menu disegnati apposta (quelli di serie non si vedevano).
	var tema := (_principale.menu.get("_fondo") as Control).theme
	_verifica("da giocatore: interruttori del menu leggibili", tema.has_icon("checked", "CheckButton")
			and tema.has_icon("unchecked", "CheckButton") and tema.has_icon("checked", "CheckBox"))
	# La vendetta dice il nome di chi tornerà.
	var prima_memoria := Memoria.stato()
	var frase := ""
	for i in 40:
		var finto := Nemico.new()
		finto.tipo = "scheletro"
		frase = Memoria.nemico_sconfitto(finto, "spada")
		finto.free()
		if frase.begins_with("Vendetta"):
			break
	_verifica("da giocatore: la vendetta dice il nome", frase.begins_with("Vendetta: tornerà come ")
			and frase.length() > 28, frase)
	Memoria.ripristina_stato(prima_memoria)
	# Sotto terra le sagome della stanza spariscono (cadevano in mezzo al sotterraneo).
	_g().global_position = Vector2(600, Stanza.PAVIMENTO_SOTTO - 2)
	_g().velocity = Vector2.ZERO
	await _fotogrammi(60)
	var sopra: Array = stanza.get("_sagome_sopra")
	var sotto: Array = stanza.get("_sagome_sotto")
	_verifica("da giocatore: sotto terra le sagome della stanza spariscono", stanza.sotto_terra
			and sopra.all(func(c: CanvasItem) -> bool: return not c.visible)
			and sotto.all(func(c: CanvasItem) -> bool: return c.visible))
	# Sott'acqua il personaggio si disegna sopra il velo dell'acqua.
	var vasca: Rect2 = Stanza.ACQUE[0]["rett"]
	_g().global_position = Vector2(vasca.get_center().x, vasca.end.y - 30.0)
	_g().velocity = Vector2.ZERO
	await _fotogrammi(4)
	_verifica("da giocatore: sott'acqua il personaggio si vede", _g().sott_acqua and _g().z_index == Giocatore.Z_SOTT_ACQUA,
			"sott'acqua %s, z %d" % [str(_g().sott_acqua), _g().z_index])
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	_verifica("da giocatore: fuori dall'acqua torna normale", _g().z_index == Giocatore.Z_NORMALE)


func _prova_movimenti() -> void:
	# Movimenti fluidi e naturali (0.1.33): base Dead Cells, peso Blasphemous, issate alla Prince of Persia.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var g := _g()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)   # controlli del movimento sul computer: nessun nemico in mezzo
	_verifica("movimenti: densità dei fotogrammi", SpriteAnimato.densita(10, 15.0, 24.0) == 2 and SpriteAnimato.densita(9, 8.0, 24.0) == 3
			and SpriteAnimato.densita(1, 8.0, 24.0) == 1 and SpriteAnimato.densita(9, 24.0, 24.0) == 1)
	# Tutte le animazioni ad almeno 24 fotogrammi al secondo, personaggio e nemici, senza cambiare le durate.
	var lente: Array = []
	var sprite_da_guardare: Array = [g.sprite]
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		sprite_da_guardare.append((n as Nemico).sprite)
	for sp: SpriteAnimato in sprite_da_guardare:
		var tutte: Dictionary = sp.get("_dati").get("animazioni", {})
		for nome: String in tutte:
			if (tutte[nome]["frame"] as Array).size() > 1 and float(tutte[nome]["fps"]) < 23.9:
				lente.append("%s:%s %.0f" % [sp.get("_dati").get("cella", ""), nome, float(tutte[nome]["fps"])])
	_verifica("movimenti: animazioni ad almeno 24 fotogrammi al secondo", lente.is_empty(), str(lente.slice(0, 6)))
	var durate_ok := is_equal_approx(g.sprite.durata("attacco1"), 9.0 / 24.0) and is_equal_approx(g.sprite.durata("rotolata"), 8.0 / 20.0) \
			and is_equal_approx(g.sprite.durata("corsa"), 10.0 / 15.0) and is_equal_approx(g.sprite.durata("issata"), 12.0 / 26.0)
	_verifica("movimenti: le durate delle mosse non cambiano", durate_ok and absf(g.sprite.durata("issata") - Giocatore.ISSATA_DURATA) < 0.01,
			"attacco1 %.3f, issata %.3f" % [g.sprite.durata("attacco1"), g.sprite.durata("issata")])
	# In aria la posa segue la velocità: slancio, raccolta in cima, gambe tese prima di atterrare.
	g.global_position = Vector2(1700, Stanza.PAVIMENTO - 150.0)
	g.velocity = Vector2.ZERO
	await _fotogrammi(1)
	var indici: Array = []
	for vy: float in [-Giocatore.SALTO, 0.0, 300.0]:
		g.velocity.y = vy
		g.call("_aggiorna_aspetto")
		indici.append(g.sprite.fotogramma)
	var ultimo: int = (g.sprite.get("_anim")["frame"] as Array).size() - 1
	_verifica("movimenti: salto ad arco guidato dalla velocità", g.sprite.animazione == "arco" and indici[0] == 0
			and indici[1] > 0 and indici[1] < ultimo and indici[2] == ultimo, str(indici))
	# In cima al salto, tenendo premuto, la gravità pesa meno.
	g.velocity.y = -10.0
	Input.action_press("salta")
	g.call("_gravita", 1.0 / 60.0)
	Input.action_release("salta")
	_verifica("movimenti: sospensione in cima al salto", absf(g.velocity.y - (-10.0 + Giocatore.GRAVITA_SU * Giocatore.APICE_GRAVITA / 60.0)) < 0.01,
			"%.2f" % g.velocity.y)
	await _fotogrammi(60)
	# Leva appena inclinata = si cammina; la falcata segue la velocità; ci si piega nello slancio e nella frenata.
	await _sposta(Vector2(490, Stanza.PAVIMENTO), 1)   # nella cripta, fra i barili e la cassa: lontano dalle trappole
	await _fotogrammi(20)
	Input.action_press("destra", 0.4)
	await _fotogrammi(20)
	var cammina := g.sprite.animazione == "passo" and absf(g.velocity.x) < Giocatore.VELOCITA * 0.5
	var come_cammina := "%s %.0f px/s, leva %.2f" % [g.sprite.animazione, g.velocity.x, Input.get_axis("sinistra", "destra")]
	Input.action_release("destra")
	await _fotogrammi(20)
	var piega_max := 0.0
	var piega_min := 0.0
	var falcata_lenta := false
	Input.action_press("destra")
	for i in 8:
		await _fotogrammi(1)
		piega_max = maxf(piega_max, float(g.sprite.get("piega")))
		falcata_lenta = falcata_lenta or (g.sprite.animazione == "corsa" and g.sprite.velocita < 0.95)
	await _fotogrammi(20)
	Input.action_release("destra")
	for i in 10:
		await _fotogrammi(1)
		piega_min = minf(piega_min, float(g.sprite.get("piega")))
	_verifica("movimenti: si cammina con la leva appena inclinata", cammina, come_cammina)
	_verifica("movimenti: la falcata segue la velocità", falcata_lenta)
	_verifica("movimenti: ci si piega in avanti nello slancio e indietro nella frenata", piega_max > deg_to_rad(1.5) and piega_min < -deg_to_rad(1.5),
			"%.1f / %.1f gradi" % [rad_to_deg(piega_max), rad_to_deg(piega_min)])
	await _fotogrammi(20)
	# Testa contro lo spigolo di un ripiano per pochi pixel: si scivola di lato e si sale lo stesso.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var x0 := g.global_position.x
	var blocco := StaticBody2D.new()
	blocco.collision_layer = Effetti.S_MONDO
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = Vector2(40.0, 10.0)
	forma.shape = rett
	blocco.add_child(forma)
	blocco.global_position = Vector2(x0 - Giocatore.ALTO.x * 0.5 + 3.0 - 20.0, Stanza.PAVIMENTO - 60.0 - 5.0)   # copre 3 px della testa
	stanza.add_child(blocco)
	await _fotogrammi(2)
	var spigoli_prima := Rapporto.contatore("spigoli_scansati")
	Input.action_press("salta")
	var piu_alto := g.global_position.y
	for i in 40:
		await _fotogrammi(1)
		piu_alto = minf(piu_alto, g.global_position.y)
	Input.action_release("salta")
	blocco.queue_free()
	_verifica("movimenti: spigolo sopra la testa scansato", piu_alto < Stanza.PAVIMENTO - 64.0 and Rapporto.contatore("spigoli_scansati") > spigoli_prima,
			"piedi saliti fino a %.0f px" % (Stanza.PAVIMENTO - piu_alto))
	await _fotogrammi(40)
	# Bordo alto preso in aria: ci si appende e ci si issa (animazione "issata"), poi si è sopra.
	var terrazza := Rect2(1104, 384, 384, 36)
	g.global_position = Vector2(terrazza.position.x - Giocatore.ALTO.x * 0.5 - 2.0, terrazza.position.y + 46.0)
	g.velocity = Vector2.ZERO
	Input.action_press("destra")
	await _fotogrammi(3)
	var issata: bool = g.stato == Giocatore.Stato.SCAVALCO and bool(g.get("_issata")) and g.sprite.animazione == "issata"
	var y_min := g.global_position.y
	var y_max := g.global_position.y
	for i in int(Giocatore.ISSATA_DURATA * 60.0) + 10:
		await _fotogrammi(1)
		y_min = minf(y_min, g.global_position.y)
		y_max = maxf(y_max, g.global_position.y)
	Input.action_release("destra")
	_verifica("movimenti: bordo alto preso in aria = issata, poi sopra", issata and g.stato == Giocatore.Stato.NORMALE
			and absf(g.global_position.y - terrazza.position.y) < 3.0 and g.global_position.x > terrazza.position.x
			and y_max - terrazza.position.y <= Giocatore.APPESO_SOTTO + 1.0,
			"issata %s, arrivo %s, più in basso %.0f" % [str(issata), str(g.global_position.round()), y_max - terrazza.position.y])
	# Ostacolo basso da terra: si scavalca come prima (niente issata).
	_verifica("movimenti: da terra si scavalca senza issata", Giocatore.SCAVALCO_DA_TERRA <= 40.0 and Giocatore.ISSATA_DA >= 30.0)
	# Nemici: camminando partono e si fermano in un attimo, la camminata segue la velocità.
	var scheletro: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "scheletro" and (n as Nemico).is_on_floor() and (n as Nemico).stato != Nemico.Stato.MORTO:
			scheletro = n
			break
	if scheletro != null:
		scheletro.tregua(false)
		scheletro.stato = Nemico.Stato.PATTUGLIA
		scheletro.sprite.riproduci("cammina", true, 1.0)
		scheletro.set("_vx_passo", 0.0)
		scheletro.velocity.x = 30.0
		scheletro.call("_ammorbidisci_passo", 1.0 / 60.0)
		_verifica("movimenti: i nemici partono senza scatti e con passi lenti", absf(scheletro.velocity.x - Nemico.ACCELERAZIONE_PASSO / 60.0) < 0.01
				and scheletro.sprite.velocita < 0.5, "%.2f px/s, passo %.2f" % [scheletro.velocity.x, scheletro.sprite.velocita])
		# Al limite della distanza di attesa: si avvicina una volta sola e poi resta fermo (prima: passettini sul posto).
		await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
		g.verso = 1
		scheletro.tattica = "attesa"
		scheletro.stato = Nemico.Stato.INSEGUE
		scheletro.global_position = Vector2(560.0 + float(Nemico.TIPI["scheletro"]["portata"]) + 16.0 + 8.0 + 1.5, Stanza.PAVIMENTO)
		scheletro.velocity = Vector2.ZERO
		scheletro.set("_vx_passo", 0.0)
		var partenze := 0
		var prima_anim := "fermo"
		var x_inizio := scheletro.global_position.x
		for i in 100:
			await _fotogrammi(1)
			g.global_position = Vector2(560, Stanza.PAVIMENTO)
			g.velocity = Vector2.ZERO
			if scheletro.stato != Nemico.Stato.INSEGUE:
				break
			var anim := scheletro.sprite.animazione
			if anim == "cammina" and prima_anim != "cammina":
				partenze += 1
			prima_anim = anim
		_verifica("movimenti: al limite della distanza il nemico non fa passettini", partenze <= 1 and x_inizio - scheletro.global_position.x >= 4.0,
				"partenze %d, avanzato %.1f px, stato %d" % [partenze, x_inizio - scheletro.global_position.x, scheletro.stato])
		# Mezzo giro dei nemici: cambiando verso passa di fronte (fotogrammi "giro") e poi guarda dall'altra parte.
		g.global_position = Vector2(2700, Stanza.PAVIMENTO)   # lontano: altrimenti lo vede e si rigira verso di lui
		g.velocity = Vector2.ZERO
		scheletro.stato = Nemico.Stato.PATTUGLIA
		scheletro.sprite.riproduci("cammina")
		await _fotogrammi(10)
		var verso_prima := scheletro.verso
		scheletro.verso = -verso_prima
		await _fotogrammi(4)
		var a_meta := scheletro.sprite.animazione == "giro"
		await _fotogrammi(int(Nemico.GIRO_NEMICO * 60.0) + 4)
		_verifica("movimenti: i nemici si girano passando di fronte", a_meta and scheletro.sprite.flip_h == (scheletro.verso < 0),
				"giro visto %s, verso %d, specchiato %s" % [str(a_meta), scheletro.verso, str(scheletro.sprite.flip_h)])
	else:
		_verifica("movimenti: c'è uno scheletro per la prova", false)
	# Arrampicata (0.1.35, prima "da burattino"): il corpo sale a strattoni, a ogni presa, in un ciclo vero.
	var somma := 0.0
	var minimo := 9.0
	var massimo := 0.0
	for i in 100:
		var v := Giocatore.profilo_scalata(float(i) / 100.0)
		somma += v
		minimo = minf(minimo, v)
		massimo = maxf(massimo, v)
	_verifica("movimenti: arrampicata a strattoni con la stessa velocità media", absf(somma / 100.0 - 1.0) < 0.02 and minimo < 0.3 and massimo > 1.7,
			"media %.2f, min %.2f, max %.2f" % [somma / 100.0, minimo, massimo])
	g.global_position = Vector2(1246, 950)
	g.velocity = Vector2.ZERO
	g.stamina = Giocatore.STAMINA_MASSIMA
	Input.action_press("sinistra")
	await _fotogrammi(4)
	Input.action_release("sinistra")
	var aggrappato := g.stato == Giocatore.Stato.ARRAMPICATA
	Input.action_press("su")
	var vy_min := 9999.0
	var vy_max := 0.0
	var pose := {}
	var y0 := g.global_position.y
	for i in int(Giocatore.CICLO_SCALATA * 60.0):
		await _fotogrammi(1)
		if g.stato != Giocatore.Stato.ARRAMPICATA:
			break
		vy_min = minf(vy_min, absf(g.velocity.y))
		vy_max = maxf(vy_max, absf(g.velocity.y))
		pose[g.sprite.fotogramma] = true
	Input.action_release("su")
	await _fotogrammi(10)
	var fermo_in_posa: bool = g.stato == Giocatore.Stato.ARRAMPICATA and g.sprite.animazione == "arrampica" and absf(g.velocity.y) < 1.0
	_verifica("movimenti: arrampicata con un ciclo vero e spinte a ogni presa", aggrappato and pose.size() >= 16
			and vy_min < Giocatore.ARRAMPICATA_VELOCITA * 0.4 and vy_max > Giocatore.ARRAMPICATA_VELOCITA * 1.5 and y0 - g.global_position.y > 30.0,
			"pose %d, velocità %.0f-%.0f, salito %.0f px" % [pose.size(), vy_min, vy_max, y0 - g.global_position.y])
	_verifica("movimenti: fermi sulla parete si resta nella posa del ciclo", fermo_in_posa)
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	# Pose di passaggio: da un'azione all'altra il corpo sfuma invece di scattare.
	g = _g()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	await _sposta(Vector2(490, Stanza.PAVIMENTO), 1)
	await _fotogrammi(30)
	var fusioni_prima: int = g.sprite.get("fusioni")
	Input.action_press("destra")
	await _fotogrammi(3)
	var in_fusione: bool = float(g.sprite.get("_fusione")) < 1.0
	await _fotogrammi(12)
	var finita: bool = float(g.sprite.get("_fusione")) >= 1.0
	Input.action_release("destra")
	_verifica("movimenti: da un'azione all'altra il corpo sfuma (niente scatti)", int(g.sprite.get("fusioni")) > fusioni_prima and in_fusione and finita)
	# Girarsi: il corpo passa di fronte a chi guarda.
	await _fotogrammi(30)
	Input.action_press("sinistra")
	await _fotogrammi(int(Giocatore.GIRO_VISIVO * 30.0))
	var di_fronte: float = g.sprite.get("_gira")
	await _fotogrammi(int(Giocatore.GIRO_VISIVO * 60.0) + 4)
	Input.action_release("sinistra")
	_verifica("movimenti: girandosi il personaggio passa di fronte", di_fronte > 30.0 and float(g.sprite.get("_gira")) < 0.5 and g.sprite.flip_h,
			"%.0f gradi a metà" % di_fronte)
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


func _prova_sensazioni() -> void:
	# Libreria delle sensazioni (0.1.43): impatti per materiale, ritmi di vibrazione, telecamera da regista,
	# stelle dello stordimento, suoni nuovi.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	var g := _g()
	var regia_prima: Variant = Impostazioni.leggi("gioco/regia")
	var vibrazione_prima: Variant = Impostazioni.leggi("controlli/vibrazione")
	Impostazioni.scrivi("gioco/regia", true)
	Impostazioni.scrivi("controlli/vibrazione", true)
	# --- Impatti: ogni materiale fa particelle, e si distinguono (colore del primo strato, scintille luminose).
	var banco := Node2D.new()
	stanza.add_child(banco)
	var primi := {}
	var conteggi := {}
	var luminosi: Array = []
	for m: String in Effetti.MATERIALI:
		var prima := banco.get_child_count()
		Effetti.impatto(banco, Vector2(0, -20), m, 1.0, 1.0)
		conteggi[m] = banco.get_child_count() - prima
		var p0 := banco.get_child(prima) as CPUParticles2D
		if p0.texture != Effetti.punto_tondo():
			luminosi.append("quadratini:" + m)   # riga 11a: i granelli sono tondi (fa fallire il controllo sotto)
		primi[m] = p0.color.to_html()
		if p0.material == Effetti.materiale_luminoso():
			luminosi.append(m)
	var distinti := {}
	for m: String in primi:
		distinti[primi[m]] = true
	_verifica("sensazioni: ogni materiale fa particelle (almeno due strati)", conteggi.values().all(func(c: int) -> bool: return c >= 2), str(conteggi))
	_verifica("sensazioni: i sei materiali hanno colori diversi", distinti.size() == Effetti.MATERIALI.size() and Effetti.MATERIALI.size() == 6, str(primi))
	_verifica("sensazioni: solo il metallo ha scintille luminose", luminosi == ["metallo"], str(luminosi))
	var prima_cenere := banco.get_child_count()
	Effetti.cenere(banco, Vector2(0, -20), 24)
	_verifica("sensazioni: la cenere fa particelle grigie", banco.get_child_count() - prima_cenere >= 2
			and (banco.get_child(prima_cenere) as CPUParticles2D).color.s < 0.15)
	var sconosciuto := banco.get_child_count()
	Effetti.impatto(banco, Vector2.ZERO, "inesistente", -1.0)
	_verifica("sensazioni: un materiale sconosciuto vale pietra", banco.get_child_count() > sconosciuto)
	banco.queue_free()
	# --- materiale_di: nemici, barile, cassa, struttura, forziere, grata, sconosciuto.
	var attesi := {"scheletro": "ossa", "mago": "stoffa", "arciere": "stoffa", "saltatore": "carne", "pipistrello": "carne",
			"bestione": "carne", "mimic": "legno"}
	var sbagliati: Array = []
	for tipo: String in attesi:
		var n := Nemico.new()
		n.tipo = tipo
		if Effetti.materiale_di(n) != attesi[tipo]:
			sbagliati.append("%s %s" % [tipo, Effetti.materiale_di(n)])
		if tipo == "bestione":
			n.set("_t_parata", 0.3)
			if Effetti.materiale_di(n) != "metallo":
				sbagliati.append("bestione che para")
		n.free()
	_verifica("sensazioni: materiale dei nemici (il bestione che para è di metallo)", sbagliati.is_empty(), str(sbagliati))
	var oggetti_ok := true
	var oggetti: Array = []
	for gruppo: String in ["rompibili", "casse", "forzieri"]:
		var nodi := get_tree().get_nodes_in_group(gruppo)
		oggetti_ok = oggetti_ok and not nodi.is_empty() and Effetti.materiale_di(nodi[0]) == "legno"
		oggetti.append("%s %s" % [gruppo, Effetti.materiale_di(nodi[0]) if not nodi.is_empty() else "-"])
	_verifica("sensazioni: barili, casse e forzieri sono di legno", oggetti_ok, str(oggetti))
	var strutture := {}
	for n: Node in get_tree().get_nodes_in_group("strutture"):
		strutture[(n as Struttura).tipo] = Effetti.materiale_di(n)
	_verifica("sensazioni: le strutture sono di pietra o di legno secondo il tipo", strutture.get("muro", "") == "pietra" and strutture.get("legno", "") == "legno", str(strutture))
	_verifica("sensazioni: grate e bracieri sono di metallo, il resto pietra", Effetti.materiale_di(stanza.meccanismi["porta_alcova"]) == "metallo"
			and Effetti.materiale_di(stanza.meccanismi["gradino"]) == "pietra" and Effetti.materiale_di(null) == "pietra"
			and Effetti.materiale_di(Node.new()) == "pietra")
	# --- Ritmi di vibrazione.
	var nomi_ritmi := ["colpo_leggero", "colpo_medio", "colpo_pesante", "colpo_caricato", "carica_piena", "parata", "parata_perfetta",
			"deviazione", "esecuzione", "ferito", "atterraggio", "atterraggio_pesante", "ultimo_nemico", "morte"]
	var ritmi_male: Array = []
	for nome: String in nomi_ritmi:
		var passi: Variant = Controlli.RITMI.get(nome, [])
		if not passi is Array or (passi as Array).is_empty():
			ritmi_male.append(nome + " manca")
			continue
		for passo: Array in passi:
			if passo.size() != 3 or float(passo[0]) <= 0.0 or float(passo[0]) > 1.0 or float(passo[1]) <= 0.0 or float(passo[2]) < 0.0:
				ritmi_male.append(nome + " passo")
	_verifica("sensazioni: c'è un ritmo valido per ogni evento", ritmi_male.is_empty() and Controlli.RITMI.size() >= nomi_ritmi.size(), str(ritmi_male))
	var contati := true
	for nome: String in nomi_ritmi:
		var prima := int(Controlli.ritmi_chiesti.get(nome, 0))
		Controlli.vibra_ritmo(nome)
		contati = contati and int(Controlli.ritmi_chiesti.get(nome, 0)) == prima + 1
	Impostazioni.scrivi("controlli/vibrazione", false)
	var prima_spenta := int(Controlli.ritmi_chiesti.get("parata", 0))
	Controlli.vibra_ritmo("parata")
	Impostazioni.scrivi("controlli/vibrazione", vibrazione_prima)
	_verifica("sensazioni: ogni ritmo si conta, anche a vibrazione spenta", contati and int(Controlli.ritmi_chiesti.get("parata", 0)) == prima_spenta + 1)
	var lunghezze := {}
	for nome: String in ["colpo_leggero", "colpo_pesante", "esecuzione"]:
		var tot := 0.0
		for passo: Array in Controlli.RITMI[nome]:
			tot += float(passo[1]) + float(passo[2])
		lunghezze[nome] = tot
	_verifica("sensazioni: colpo leggero corto, pesante più lungo, esecuzione la più lunga",
			lunghezze["colpo_leggero"] < lunghezze["colpo_pesante"] and lunghezze["colpo_pesante"] < lunghezze["esecuzione"], str(lunghezze))
	# Essere feriti chiede il ritmo "ferito" e dà un colpetto di zoom.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var regia := g.regia
	_verifica("regia: figlia del giocatore col nome Regia", regia != null and g.get_node_or_null("Regia") == regia)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	await _fotogrammi(20)
	_verifica("regia: a riposo zoom 1 e nessuno spostamento", is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE and regia.spostamento == Vector2.ZERO)
	var feriti := int(Controlli.ritmi_chiesti.get("ferito", 0))
	g.subisci(1, g.global_position + Vector2(30, 0), 0.0)
	await _fotogrammi(3)
	_verifica("regia: essere feriti dà il ritmo \"ferito\" e un colpetto di zoom", int(Controlli.ritmi_chiesti.get("ferito", 0)) == feriti + 1 and regia.zoom_ora > 1.0,
			"zoom %.3f" % regia.zoom_ora)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	g.stato = Giocatore.Stato.NORMALE
	await _fotogrammi(40)
	# --- Zoom del colpo: sale, non supera 1,10 anche con tanti colpi, torna a 1.
	var zoom_conti := Rapporto.contatore("regia_zoom")
	regia.colpo(2.0)
	await _fotogrammi(2)
	var salito := regia.zoom_ora
	for i in 6:
		regia.colpo(3.0)
	await _fotogrammi(2)
	var massimo := regia.zoom_ora
	await _fotogrammi(40)
	_verifica("regia: il colpetto porta lo zoom sopra 1, mai oltre 1,10, e torna a 1", salito > 1.0 and massimo <= 1.1001 and massimo > salito
			and is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE and Rapporto.contatore("regia_zoom") == zoom_conti + 7,
			"salito %.3f, massimo %.3f, dopo %.3f" % [salito, massimo, regia.zoom_ora])
	# --- Primo piano: zoom e telecamera verso il punto, poi torna; con i limiti della stanza rispettati.
	var piani := Rapporto.contatore("regia_primi_piani")
	regia.primo_piano(g.global_position + Vector2(60, -20), 1.2, 0.3)
	var picco_zoom := 0.0
	var picco_spostamento := Vector2.ZERO
	var offset_visto := false
	for i in 24:
		await _fotogrammi(1)
		picco_zoom = maxf(picco_zoom, regia.zoom_ora)
		if regia.spostamento.length() > picco_spostamento.length():
			picco_spostamento = regia.spostamento
		offset_visto = offset_visto or g.camera.offset.length() > 1.0
	await _fotogrammi(45)
	_verifica("regia: il primo piano ingrandisce, sposta la vista verso il punto e torna a riposo",
			picco_zoom > 1.15 and picco_zoom <= 1.2001 and picco_spostamento.x > 5.0 and offset_visto
			and is_equal_approx(regia.zoom_ora, 1.0) and regia.spostamento == Vector2.ZERO and Rapporto.contatore("regia_primi_piani") == piani + 1,
			"zoom %.3f, spostamento %s" % [picco_zoom, str(picco_spostamento)])
	await _sposta(Vector2(100, Stanza.PAVIMENTO), -1)
	regia.primo_piano(Vector2(-400, Stanza.PAVIMENTO), 1.2, 0.3)
	await _fotogrammi(20)
	var meta_vista := g.camera.get_viewport_rect().size / (g.camera.zoom * 2.0)
	_verifica("regia: la vista del primo piano non esce dai limiti della stanza",
			g.camera.get_screen_center_position().x - meta_vista.x >= float(g.camera.limit_left) - 1.0,
			"centro %s, mezza vista %s" % [str(g.camera.get_screen_center_position()), str(meta_vista)])
	await _fotogrammi(50)
	# --- Rallentatore: in prova il tempo non cambia, ma si conta.
	var rallentatori := Rapporto.contatore("rallentatori")
	var velocita := Engine.time_scale
	regia.rallenta(0.3, 0.5)
	_verifica("regia: in prova il rallentatore non cambia il tempo ma conta", is_equal_approx(Engine.time_scale, velocita)
			and Rapporto.contatore("rallentatori") == rallentatori + 1, "tempo %.2f" % Engine.time_scale)
	# Fuori dalla prova: il rallentatore rallenta davvero, un fermo immagine non lo rovina, e alla fine la velocità è giusta.
	Dispositivo.in_prova = false
	var fermo_visto := false
	var rallentato_visto := false
	var normale_dopo := false
	var pausa_dopo := false
	var meno_lampi_ok := false
	if not Dispositivo.bot_attivo:
		var in_secondi := func(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
		Effetti.fermo_immagine(g, 0.1)   # fermo immagine in corso...
		fermo_visto = is_equal_approx(Engine.time_scale, 0.05)
		regia.rallenta(0.3, 0.4)         # ...e subito un rallentatore
		await in_secondi.call(0.2)       # il fermo è finito: resta il rallentatore, non la velocità piena
		rallentato_visto = is_equal_approx(Engine.time_scale, 0.3) and Effetti.fattore_regia < 1.0
		Effetti.fermo_immagine(g, 0.1)   # un fermo durante il rallentatore non fa niente
		await in_secondi.call(0.4)
		normale_dopo = is_equal_approx(Engine.time_scale, Effetti.velocita_base()) and is_equal_approx(Effetti.fattore_regia, 1.0)
		# Il rallentatore e la pausa del gioco (il menu): la velocità torna giusta anche se si mette in pausa.
		regia.rallenta(0.3, 0.3)
		get_tree().paused = true
		await in_secondi.call(0.5)
		get_tree().paused = false
		pausa_dopo = is_equal_approx(Engine.time_scale, Effetti.velocita_base()) and is_equal_approx(Effetti.fattore_regia, 1.0)
		# "Meno lampi": niente rallentatore.
		Impostazioni.scrivi("acc/meno_lampi", true)
		regia.rallenta(0.3, 0.3)
		meno_lampi_ok = is_equal_approx(Engine.time_scale, Effetti.velocita_base())
		Impostazioni.scrivi("acc/meno_lampi", false)
	Engine.time_scale = 1.0
	Effetti.fattore_regia = 1.0
	Dispositivo.in_prova = true
	if not Dispositivo.bot_attivo:
		_verifica("regia: rallentatore vero, compatibile con il fermo immagine, torna alla velocità giusta anche in pausa e con meno lampi",
				fermo_visto and rallentato_visto and normale_dopo and pausa_dopo and meno_lampi_ok,
				"fermo %s, rallentato %s, normale %s, pausa %s, meno lampi %s" % [fermo_visto, rallentato_visto, normale_dopo, pausa_dopo, meno_lampi_ok])
	# L'ultimo nemico: rallentatore (contato) + zoom + ritmo.
	var r_ultimo := Rapporto.contatore("rallentatori")
	var v_ultimo := int(Controlli.ritmi_chiesti.get("ultimo_nemico", 0))
	regia.ultimo_nemico()
	await _fotogrammi(2)
	_verifica("regia: ultimo nemico = rallentatore contato, zoom e ritmo", Rapporto.contatore("rallentatori") == r_ultimo + 1 and regia.zoom_ora > 1.0
			and int(Controlli.ritmi_chiesti.get("ultimo_nemico", 0)) == v_ultimo + 1)
	await _fotogrammi(50)
	# Muore davvero l'ultimo nemico dell'ondata: la regia lo sa (quelli del sotterraneo non contano).
	var da_uccidere: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and n.get_parent() == stanza:
			da_uccidere.append(n)
	var sotterranei := da_uccidere.filter(func(n: Node) -> bool: return n.has_meta("sotterraneo"))
	var in_ondata := da_uccidere.filter(func(n: Node) -> bool: return not n.has_meta("sotterraneo"))
	var ultimi := Rapporto.contatore("rallentatori")
	var tutti_prima := true
	for i in in_ondata.size():
		var n := in_ondata[i] as Nemico
		n.vita = 0
		n.call("_muori", 1.0)
		if i < in_ondata.size() - 1 and Rapporto.contatore("rallentatori") != ultimi:
			tutti_prima = false   # non deve scattare prima dell'ultimo
	_verifica("regia: il rallentatore scatta solo alla morte dell'ultimo nemico dell'ondata", tutti_prima and not in_ondata.is_empty()
			and Rapporto.contatore("rallentatori") == ultimi + 1, "nemici %d, sotterranei %d" % [in_ondata.size(), sotterranei.size()])
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	stanza = _principale.stanza
	g = _g()
	regia = g.regia
	# --- Regia spenta: niente zoom, niente rallentatore.
	Impostazioni.scrivi("gioco/regia", false)
	var conti_spenta := [Rapporto.contatore("regia_zoom"), Rapporto.contatore("regia_primi_piani"), Rapporto.contatore("rallentatori")]
	regia.colpo(5.0)
	regia.primo_piano(g.global_position + Vector2(60, 0))
	regia.rallenta(0.3, 0.5)
	await _fotogrammi(4)
	_verifica("regia: con \"gioco/regia\" spento lo zoom resta 1 e non conta niente", is_equal_approx(regia.zoom_ora, 1.0) and g.camera.zoom == Vector2.ONE
			and conti_spenta == [Rapporto.contatore("regia_zoom"), Rapporto.contatore("regia_primi_piani"), Rapporto.contatore("rallentatori")])
	Impostazioni.scrivi("gioco/regia", true)
	# --- Campo largo: solo con il profilo giusto e le figure in doppia definizione.
	var senza_chiave: Array = []
	for livello: String in Dispositivo.LIVELLI:
		if not (Dispositivo.PROFILI[livello] as Dictionary).has("campo_largo"):
			senza_chiave.append(livello)
	var d := Dispositivo.PROFILI
	_verifica("regia: campo largo solo nei livelli alta e ultra", senza_chiave.is_empty() and not d["bassa"]["campo_largo"] and not d["media"]["campo_largo"]
			and d["alta"]["campo_largo"] and d["ultra"]["campo_largo"], str(senza_chiave))
	var zone_ok := not Stanza.ZONE_LARGHE.is_empty()
	for r: Rect2 in Stanza.ZONE_LARGHE:
		zone_ok = zone_ok and r.position.x >= 0.0 and r.end.x <= float(Stanza.LARGHEZZA) and r.position.y >= float(Stanza.CIELO)
	_verifica("regia: le zone larghe stanno dentro la stanza", zone_ok)
	var densita_prima := SpriteAnimato.densita_figure
	var campo_prima: Variant = Dispositivo.profilo.get("campo_largo", false)
	Dispositivo.profilo["campo_largo"] = true
	SpriteAnimato.densita_figure = 1
	await _sposta(Vector2(2000, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_dens1 := regia.zoom_ora
	var largo_dens1 := regia.in_campo_largo
	var conti_largo := Rapporto.contatore("regia_campo_largo")
	SpriteAnimato.densita_figure = 2
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_dentro := regia.zoom_ora
	var contato := Rapporto.contatore("regia_campo_largo") == conti_largo + 1
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_fuori := regia.zoom_ora
	Dispositivo.profilo["campo_largo"] = false
	await _sposta(Vector2(2000, Stanza.PAVIMENTO), 1)
	await _fotogrammi(70)
	await _senza_scatto_di_colpo(regia)   # un colpo preso proprio lì allarga lo zoom per un attimo (141b: 1,043)
	var zoom_spento := regia.zoom_ora
	Dispositivo.profilo["campo_largo"] = campo_prima
	SpriteAnimato.densita_figure = densita_prima
	_verifica("regia: campo largo 0,85 nelle zone larghe solo con profilo e doppia definizione, 1 fuori",
			is_equal_approx(zoom_dens1, 1.0) and not largo_dens1 and absf(zoom_dentro - Regia.ZOOM_LARGO) < 0.005 and contato
			and is_equal_approx(zoom_fuori, 1.0) and is_equal_approx(zoom_spento, 1.0),
			"densità 1: %.3f, dentro %.3f, fuori %.3f, profilo spento %.3f" % [zoom_dens1, zoom_dentro, zoom_fuori, zoom_spento])
	# Il caldo spegne il campo largo.
	var livello_prima: String = Impostazioni.leggi("grafica/qualita")
	var caldo_prima := Dispositivo.riduzione_caldo
	Impostazioni.scegli_qualita("ultra")
	Dispositivo.riduzione_caldo = 0
	Dispositivo.applica()
	var largo_freddo: bool = Dispositivo.profilo.get("campo_largo", false)
	Dispositivo.riduzione_caldo = 1
	Dispositivo.applica()
	var largo_caldo: bool = Dispositivo.profilo.get("campo_largo", true)
	Dispositivo.riduzione_caldo = caldo_prima
	Impostazioni.scegli_qualita(livello_prima)
	_verifica("regia: il caldo spegne il campo largo", largo_freddo and not largo_caldo, "freddo %s, caldo %s" % [largo_freddo, largo_caldo])
	# --- L'impostazione ha scheda e interruttore nel menu.
	_verifica("regia: \"gioco/regia\" è nella scheda Gioco, accesa di base, col suo interruttore", Impostazioni.PREDEFINITE.get("gioco/regia", false) == true
			and Impostazioni.scheda_di("gioco/regia") == "gioco" and (_principale.menu.get("_controlli") as Dictionary).has("gioco/regia"))
	# --- Stelle dello stordimento.
	var stelle := Stordimento.new()
	_verifica("stordimento: da creato è nascosto", not stelle.visible)
	g.add_child(stelle)
	stelle.position = Vector2(0, -60)
	stelle.mostra(true)
	await _fotogrammi(5)
	var gialle := stelle.visible and stelle.is_processing() and stelle.z_index >= 20 and stelle.light_mask == 0
	stelle.mostra(true, true)
	await _fotogrammi(3)
	var rosse: bool = stelle.visible and bool(stelle.get("_rosse"))
	stelle.mostra(false)
	_verifica("stordimento: si crea, si mostra gialle e rosse e si nasconde", gialle and rosse and not stelle.visible and not stelle.is_processing())
	stelle.queue_free()
	# --- Suoni nuovi: i file ci sono e le didascalie pure.
	var suoni_nuovi := ["carica", "carica_piena", "colpo_pesante", "parata_perfetta", "esecuzione", "stordito"]
	var senza_file: Array = []
	var senza_didascalia: Array = []
	for nome: String in suoni_nuovi:
		if not Suoni.ha_suono(nome):
			senza_file.append(nome)
		if not Suoni.DIDASCALIE.has(nome):
			senza_didascalia.append(nome)
	_verifica("sensazioni: i sei suoni nuovi esistono e hanno la didascalia", senza_file.is_empty() and senza_didascalia.is_empty(), "%s %s" % [senza_file, senza_didascalia])
	var suonati := int(Suoni.suonati)
	for nome: String in suoni_nuovi:
		Suoni.suona(nome, g.global_position)
	_verifica("sensazioni: i suoni nuovi suonano", int(Suoni.suonati) == suonati + suoni_nuovi.size())
	Impostazioni.scrivi("gioco/regia", regia_prima)
	Impostazioni.scrivi("controlli/vibrazione", vibrazione_prima)
	Impostazioni.scrivi("acc/meno_lampi", false)


func _prova_combattimento_62() -> void:
	# Revisione 62: (04 C-02) il tasto Arma non vale a metà di un tiro (prima lo stato TIRO non finiva più); (04 C-06) forza e
	# migliorie danno tutto il danno in più che spetta, non al massimo +1 a colpo; (04 C-05) il conto della reliquia passa
	# fra le stanze del sogno.
	# Nella prova completa le prove prima lasciano chi gioca girato o in un altro punto: si parte da un posto noto, girati
	# verso il bersaglio, con la stamina piena.
	await _sposta(Vector2(600, Stanza.PAVIMENTO))
	var g := _g()
	g.stamina = Giocatore.STAMINA_MASSIMA
	var aspetto := Equipaggiamento.stato()
	g.arma_distanza = "frecce"   # impugna l'arco
	g.munizioni["frecce"] = 5
	var arco: String = Equipaggiamento.indossati["arma"]
	Input.action_press("tira")
	await _fotogrammi(8)
	var in_tiro := g.stato == Giocatore.Stato.TIRO
	await _tocca("cambia_arma")
	var stessa: bool = Equipaggiamento.indossati["arma"] == arco
	Input.action_release("tira")
	await _fotogrammi(90)
	var finito := g.stato == Giocatore.Stato.NORMALE
	_verifica("combattimento: il tasto Arma non cambia arma a metà di un tiro, e il tiro finisce", in_tiro and stessa and finito,
			"in tiro %s, stessa arma %s, finito %s (stato %d, a terra %s, frecce %d, posto %s)" % [in_tiro, stessa, finito, g.stato,
			g.is_on_floor(), int(g.munizioni.get("frecce", 0)), str(g.global_position)])
	Equipaggiamento.ripristina_stato(aspetto)
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _fotogrammi(5)
	var n := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(3)
	var danni: Array = []
	for resto: float in [0.0, 2.5]:
		n.vita = 20
		n.apri_guardia(3.0)
		g.set("_resto_maestria", resto)
		_rilascia_tutto()
		await _tocca("attacca")
		await _fotogrammi(70)
		danni.append(20 - n.vita)
	n.queue_free()
	_verifica("combattimento: il danno in più messo da parte arriva tutto (non al massimo +1 a colpo)", int(danni[1]) - int(danni[0]) >= 2,
			"danni %s" % [danni])
	g.set("_uccisi_reliquia", 5)
	var porta: Dictionary = _principale.call("_cosa_porta", g)
	_verifica("combattimento: il conto della reliquia passa da una stanza all'altra del sogno", int(porta.get("uccisi_reliquia", 0)) == 5)
	g.set("_uccisi_reliquia", 0)
	Equipaggiamento.ripristina_stato(aspetto)
	await _fotogrammi(5)


func _prova_colpi() -> void:
	# Colpi che si sentono (0.1.43): colpo caricato, parata a tempo, deviazione, stordimento, esecuzione, barcollare.
	var memoria := Memoria.stato()
	var aspetto := Equipaggiamento.stato()
	var regia_prima: Variant = Impostazioni.leggi("gioco/regia")
	Impostazioni.scrivi("gioco/regia", true)
	# I danni si contano da uno stato neutro: forza, abilità, migliorie e maestria salvate sul computer li cambiavano
	# (prova che falliva girando da sola). Alla fine si rimette tutto com'era.
	var crescita_prima := Crescita.stato()
	Crescita.ripristina_stato({}, false)
	Memoria.battuti_per_tipo = {}
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		n.remove_from_group("nemici")
		n.queue_free()   # nessuno in mezzo: un nemico alla volta
	Equipaggiamento.indossa("arma", "spada_viandante")
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var spada: Array = Armi.colpi("spada", "mano_vuota")
	# 1. Un tocco di Attacca: il colpo di sempre, con gli stessi tempi, e nessuna carica.
	var attacchi := Rapporto.contatore("attacchi")
	Input.action_press("attacca")
	var in_attacco := 0
	var carica_vista := false
	for i in 60:
		await _fotogrammi(1)
		if i == 1:
			Input.action_release("attacca")
		if g.stato == Giocatore.Stato.ATTACCO:
			in_attacco += 1
		carica_vista = carica_vista or g.stato == Giocatore.Stato.CARICA
		if i > 3 and g.stato == Giocatore.Stato.NORMALE:
			break
	_verifica("colpi: un tocco di Attacca = colpo normale con gli stessi tempi, niente carica",
			not carica_vista and absf(in_attacco / 60.0 - float(spada[0]["t"])) <= 2.0 / 60.0 and Rapporto.contatore("attacchi") == attacchi + 1,
			"%d fotogrammi (%.2f s attesi)" % [in_attacco, float(spada[0]["t"])])
	await _fotogrammi(20)
	# 2. Tenendo premuto: CARICA, la carica sale fino a 1 nel tempo della spada, la luce cresce; lasciando parte il colpo pesante.
	var piene := Rapporto.contatore("cariche_piene")
	var caricati := Rapporto.contatore("colpi_caricati")
	var ritmi_piena := int(Controlli.ritmi_chiesti.get("carica_piena", 0))
	Input.action_press("attacca")
	var fotogramma_carica := -1
	var fotogramma_piena := -1
	var luce_inizio := 0.0
	var luce_piena := 0.0
	for i in 90:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA and fotogramma_carica < 0:
			fotogramma_carica = i
		if fotogramma_carica >= 0 and i == fotogramma_carica + 1 and is_instance_valid(g.get("_luce_carica")):
			luce_inizio = (g.get("_luce_carica") as PointLight2D).energy
		if g.carica_colpo() >= 1.0 and fotogramma_piena < 0:
			fotogramma_piena = i
			await _fotogrammi(1)
			if is_instance_valid(g.get("_luce_carica")):
				luce_piena = (g.get("_luce_carica") as PointLight2D).energy
			break
	var tempo_piena := (fotogramma_piena + 1) / 60.0
	_verifica("colpi: tenendo premuto si carica e la carica è piena nel tempo della spada, con la luce che cresce",
			fotogramma_carica > 0 and absf(tempo_piena - Armi.tempo_carica("spada")) <= 3.0 / 60.0 and luce_piena > luce_inizio
			and Rapporto.contatore("cariche_piene") == piene + 1 and int(Controlli.ritmi_chiesti.get("carica_piena", 0)) == ritmi_piena + 1,
			"in carica dal fotogramma %d, piena a %.2f s, luce %.2f -> %.2f" % [fotogramma_carica, tempo_piena, luce_inizio, luce_piena])
	var bersaglio := _bersaglio_colpi("scheletro", 32.0)
	var vita_bersaglio := bersaglio.vita
	await _fotogrammi(2)
	Input.action_release("attacca")
	await _fotogrammi(2)
	var pesante := g.colpo_attuale()
	var luce_spenta := not is_instance_valid(g.get("_luce_carica"))
	await _fotogrammi(20)
	_verifica("colpi: il colpo pesante rompe, fa un danno in più e stordisce; la luce si spegne",
			bool(pesante.get("caricato", false)) and bool(pesante.get("rompe", false)) and int(pesante.get("d", 0)) == int(spada[-1]["d"]) + 1
			and Rapporto.contatore("colpi_caricati") == caricati + 1 and luce_spenta
			and bersaglio.vita == vita_bersaglio - int(spada[-1]["d"]) - 1 and bersaglio.stordito(),
			"colpo %s, vita %d -> %d" % [str(pesante), vita_bersaglio, bersaglio.vita])
	bersaglio.queue_free()
	await _fotogrammi(30)
	# Lasciando sotto il 60% non parte niente.
	Input.action_press("attacca")
	for i in 60:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA:
			break
	g.set("_t_carica_colpo", 0.05)
	attacchi = Rapporto.contatore("attacchi")
	caricati = Rapporto.contatore("colpi_caricati")
	Input.action_release("attacca")
	await _fotogrammi(3)
	_verifica("colpi: lasciando la carica sotto il 60% non parte nessun colpo", g.stato == Giocatore.Stato.NORMALE
			and Rapporto.contatore("attacchi") == attacchi and Rapporto.contatore("colpi_caricati") == caricati
			and not is_instance_valid(g.get("_luce_carica")), Giocatore.Stato.keys()[g.stato])
	await _fotogrammi(20)
	# 3. Un colpo caricato rompe la parata di uno scheletro e lo lascia stordito, con le stelle.
	Input.action_press("attacca")
	for i in 90:
		await _fotogrammi(1)
		if g.carica_colpo() >= 1.0:
			break
	var parante := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	parante.set("_t_parata", 0.4)
	var rotte := Rapporto.contatore("guardie_rotte")
	Input.action_release("attacca")
	await _fotogrammi(20)
	var stelle := parante.get("_stelle") as Stordimento
	_verifica("colpi: il colpo caricato rompe la parata e lascia stordito (stelle visibili)",
			Rapporto.contatore("guardie_rotte") == rotte + 1 and parante.stordito() and stelle != null and stelle.visible
			and stelle.position.y < -36.0 and stelle.position.y > -56.0,
			"stordito %s, stelle %s" % [parante.stordito(), str(stelle.position) if stelle != null else "-"])
	parante.queue_free()
	await _fotogrammi(30)
	# 4. Colpiti mentre si carica: la carica si annulla.
	Input.action_press("attacca")
	for i in 60:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.CARICA:
			break
	g.set("_t_protetto", 0.0)
	g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 100.0)
	await _fotogrammi(2)
	_verifica("colpi: colpiti in carica la carica si annulla e la luce sparisce", g.stato == Giocatore.Stato.COLPITO
			and not is_instance_valid(g.get("_luce_carica")) and g.carica_colpo() == 0.0, Giocatore.Stato.keys()[g.stato])
	Input.action_release("attacca")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(70)
	# 5. Parata a tempo con lo scudo: guardia aperta per 1,6 s. In ritardo: parata normale, nessuno stordito.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	var perfette := Rapporto.contatore("parate_perfette")
	var assalitore := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(1)
	g.call("_inizia_parata")
	var passato := g.subisci(1, assalitore.global_position + Vector2(0, -20), 100.0, assalitore)
	var subito_stordito := assalitore.stordito()
	var libero := g.stato == Giocatore.Stato.NORMALE   # guardia aperta: si può colpire subito
	g.global_position.x -= 120.0   # lontano: finito lo stordimento non deve trovarlo addosso
	assalitore.set_physics_process(true)
	await _fotogrammi(84)
	var ancora := assalitore.stordito()
	await _fotogrammi(18)
	var finito := not assalitore.stordito()
	_verifica("colpi: parata perfetta = nemico stordito per circa 1,6 s, e chi gioca è subito libero di colpire", not passato
			and subito_stordito and libero and ancora and finito and Rapporto.contatore("parate_perfette") == perfette + 1,
			"subito %s, a 1,4 s %s, a 1,7 s finito %s" % [subito_stordito, ancora, finito])
	assalitore.queue_free()
	await _fotogrammi(30)
	var tardivo := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(1)
	g.call("_inizia_parata")
	g.set("_t_stato", 0.2)
	var passato_tardi := g.subisci(1, tardivo.global_position + Vector2(0, -20), 100.0, tardivo)
	_verifica("colpi: parata in ritardo = parata normale, chi colpisce barcolla ma non è stordito", not passato_tardi
			and not tardivo.stordito() and tardivo.stato == Nemico.Stato.COLPITO and Rapporto.contatore("parate_perfette") == perfette + 1)
	g.call("_inizia_parata")
	g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 150.0, null)   # una sfera parata a tempo
	_verifica("colpi: una sfera parata a tempo non stordisce nessuno", Rapporto.contatore("parate_perfette") == perfette + 2
			and not tardivo.stordito())
	tardivo.queue_free()
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	await _fotogrammi(40)
	# 6. Deviazione: il colpo arriva mentre il suo sta per partire: niente danno a chi gioca, nemico stordito.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	var deviazioni := Rapporto.contatore("deviazioni")
	var duellante := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	var tempi := duellante.tempi_attacco()
	duellante.stato = Nemico.Stato.ATTACCO
	duellante.set("_t_stato", float(tempi[1]) - 0.14)
	duellante.set("_colpo_dato", false)
	var vita_duellante := duellante.vita
	duellante.set_physics_process(true)
	await _tocca("attacca")
	await _fotogrammi(16)
	_verifica("colpi: deviazione = il suo colpo non arriva, il nemico è stordito, il tuo colpo fa danno",
			Rapporto.contatore("deviazioni") == deviazioni + 1 and g.vita == Giocatore.VITA_MASSIMA and duellante.stordito()
			and duellante.vita == vita_duellante - 1, "vita %d, stordito %s, deviazioni +%d" % [g.vita, duellante.stordito(),
			Rapporto.contatore("deviazioni") - deviazioni])
	duellante.queue_free()
	await _fotogrammi(30)
	var presto := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	presto.stato = Nemico.Stato.ATTACCO
	presto.set("_t_stato", 0.05)
	presto.set("_colpo_dato", false)
	var imminente_presto := presto.colpo_imminente()
	await _tocca("attacca")
	await _fotogrammi(16)
	_verifica("colpi: fuori dalla finestra niente deviazione", not imminente_presto and Rapporto.contatore("deviazioni") == deviazioni + 1
			and not presto.stordito())
	presto.queue_free()
	await _fotogrammi(30)
	# 7. Esecuzione: stordito e allo stremo muore sul colpo; sopra la soglia +1 danno; non stordito colpo normale.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g = _g()
	var condannato := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	condannato.vita = condannato.soglia_esecuzione()
	condannato.apri_guardia(5.0)
	g.vita = Giocatore.VITA_MASSIMA - 1
	var esecuzioni := Rapporto.contatore("esecuzioni")
	var primi_piani := Rapporto.contatore("regia_primi_piani")
	var ceneri_prima := stanza.get_children().filter(func(c: Node) -> bool:
			return c is CPUParticles2D and (c as CPUParticles2D).emission_shape == CPUParticles2D.EMISSION_SHAPE_RECTANGLE).size()
	var rosse: bool = int(condannato.get("_stelle_come")) == 2
	await _tocca("attacca")
	await _fotogrammi(10)
	var ceneri := stanza.get_children().filter(func(c: Node) -> bool:
			return c is CPUParticles2D and (c as CPUParticles2D).emission_shape == CPUParticles2D.EMISSION_SHAPE_RECTANGLE).size()
	_verifica("colpi: esecuzione = muore sul colpo, cenere, primo piano, +1 vita a chi gioca", condannato.stato == Nemico.Stato.MORTO
			and Rapporto.contatore("esecuzioni") == esecuzioni + 1 and g.vita == Giocatore.VITA_MASSIMA and ceneri > ceneri_prima
			and Rapporto.contatore("regia_primi_piani") == primi_piani + 1 and rosse and condannato.soglia_esecuzione() == 2
			and g.intoccabile() and float(g.get("_t_protetto")) <= 0.0,
			"stato %s, vita %d, ceneri %d -> %d, stelle rosse %s" % [Nemico.Stato.keys()[condannato.stato], g.vita, ceneri_prima, ceneri, rosse])
	await _fotogrammi(30)
	var robusto := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	robusto.apri_guardia(5.0)
	var su_storditi := Rapporto.contatore("colpi_su_storditi")
	await _tocca("attacca")
	await _fotogrammi(10)
	_verifica("colpi: stordito sopra la soglia = un danno in più, non muore, resta stordito con le stelle rosse",
			robusto.vita == 4 - 2 and robusto.stato != Nemico.Stato.MORTO and robusto.stordito() and Rapporto.contatore("colpi_su_storditi") == su_storditi + 1
			and int(robusto.get("_stelle_come")) == 2 and Rapporto.contatore("esecuzioni") == esecuzioni + 1, "vita %d" % robusto.vita)
	robusto.queue_free()
	await _fotogrammi(30)
	var sveglio := _bersaglio_colpi("scheletro", 32.0)
	await _fotogrammi(1)
	sveglio.vita = sveglio.soglia_esecuzione()
	await _tocca("attacca")
	await _fotogrammi(10)
	_verifica("colpi: non stordito sotto la soglia = colpo normale", sveglio.vita == 1 and sveglio.stato != Nemico.Stato.MORTO
			and Rapporto.contatore("esecuzioni") == esecuzioni + 1)
	sveglio.queue_free()
	await _fotogrammi(30)
	# 8. Barcollare secondo l'arma: pugnale, spada, spadone.
	var esiti := {}
	for famiglia: String in ["pugnale", "spada", "spadone"]:
		var colpito := _bersaglio_colpi("scheletro", -60.0)   # fra i barili (432, 461) e chi gioca, lontano dalla cassa (770)
		await _fotogrammi(2)
		colpito.vita = 99
		var x0 := colpito.global_position.x
		colpito.subisci(1, colpito.global_position + Vector2(30.0, -20.0), 150.0, "mischia", {"famiglia": famiglia})
		colpito.set_physics_process(true)
		var fotogrammi := 0
		for i in 60:
			if colpito.stato != Nemico.Stato.COLPITO:
				break
			await _fotogrammi(1)
			fotogrammi += 1
		esiti[famiglia] = [fotogrammi / 60.0, absf(colpito.global_position.x - x0)]
		colpito.queue_free()
		await _fotogrammi(4)
	_verifica("colpi: si barcolla 0,18 / 0,3 / 0,5 s con pugnale, spada, spadone, e il pesante sposta di più",
			absf(float(esiti["pugnale"][0]) - 0.18) <= 0.04 and absf(float(esiti["spada"][0]) - 0.3) <= 0.04
			and absf(float(esiti["spadone"][0]) - 0.5) <= 0.04 and float(esiti["spadone"][1]) > float(esiti["spada"][1])
			and float(esiti["spada"][1]) > float(esiti["pugnale"][1]), str(esiti))
	# 9. Il pipistrello non si stordisce; il bestione stordito si ferisce anche da davanti.
	var pipistrello := _bersaglio_colpi("pipistrello", 60.0)
	await _fotogrammi(1)
	pipistrello.apri_guardia(1.6)
	_verifica("colpi: il pipistrello non si stordisce", not pipistrello.stordito() and float(pipistrello.get("_t_stordito")) == 0.0)
	pipistrello.queue_free()
	var bestione := _bersaglio_colpi("bestione", 60.0)
	await _fotogrammi(1)
	var davanti := bestione.global_position + Vector2(-30.0, -20.0)
	var parato := not bestione.subisci(1, davanti, 100.0, "mischia", {"famiglia": "spada"})
	bestione.apri_guardia(2.0)
	var vita_b := bestione.vita
	var ferito := bestione.subisci(1, davanti, 100.0, "mischia", {"famiglia": "spada"})
	_verifica("colpi: il bestione para da davanti, ma stordito si ferisce (con un danno in più)", parato and bestione.esposto() and ferito
			and bestione.vita == vita_b - 2, "vita %d -> %d" % [vita_b, bestione.vita])
	bestione.queue_free()
	await _fotogrammi(10)
	# 9 bis. Uno stordito resta dov'è anche accanto a una cassa o a un forziere (prima scivolava via di lato con le
	# stelle in testa, e il colpo caricato non lo raggiungeva).
	var fermo := _bersaglio_colpi("scheletro", 120.0)
	var mobile := RigidBody2D.new()   # una cassa finta, senza forma: conta solo il posto
	mobile.freeze = true
	mobile.position = fermo.position + Vector2(6.0, 0.0)
	mobile.add_to_group("casse")
	_principale.stanza.add_child(mobile)
	fermo.set_physics_process(true)
	await _fotogrammi(3)
	fermo.apri_guardia(2.0)
	var x_fermo := fermo.global_position.x
	await _fotogrammi(45)
	_verifica("colpi: un nemico stordito non scivola via da casse e forzieri", fermo.stordito()
			and absf(fermo.global_position.x - x_fermo) < 1.0, "spostato di %.1f px" % absf(fermo.global_position.x - x_fermo))
	fermo.queue_free()
	mobile.queue_free()
	await _fotogrammi(4)
	# 10. Stato pulito.
	Equipaggiamento.ripristina_stato(aspetto)
	Impostazioni.scrivi("gioco/regia", regia_prima)
	Memoria.ripristina_stato(memoria)
	Crescita.ripristina_stato(crescita_prima)
	_rilascia_tutto()
	_verifica("colpi: tutto rimesso com'era (aspetto, memoria, velocità del gioco)", Equipaggiamento.stato() == aspetto
			and Memoria.stato() == memoria and is_equal_approx(Engine.time_scale, 1.0) and is_equal_approx(Effetti.fattore_regia, 1.0))
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


func _secondi_sul_posto_lento(n: Nemico, fotogrammi: int) -> float:
	# Come la partita del bot: cammina ma in un secondo non si è spostato di 3 px (anche girandosi avanti e indietro).
	var storia: Array = []
	var di_fila := 0
	var massimo := 0
	for i in fotogrammi:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			break
		storia.append(n.global_position.x)
		if storia.size() > 60:
			storia.pop_front()
		var cammina := n.sprite.animazione == "cammina" and absf(n.velocity.x) > 5.0
		if cammina and storia.size() == 60 and absf(float(storia[0]) - n.global_position.x) < 3.0:
			di_fila += 1
			massimo = maxi(massimo, di_fila)
		else:
			di_fila = 0
	return massimo / 60.0


func _secondi_sul_posto(n: Nemico, fotogrammi: int) -> float:
	# Quanto tempo, al massimo di fila, il nemico ha l'animazione di camminata senza spostarsi.
	var di_fila := 0
	var massimo := 0
	var prima := n.global_position
	for i in fotogrammi:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			break
		var cammina := n.sprite.animazione == "cammina" and absf(n.velocity.x) > 5.0
		if cammina and n.global_position.distance_to(prima) < 0.2:
			di_fila += 1
			massimo = maxi(massimo, di_fila)
		else:
			di_fila = 0
		prima = n.global_position
	return massimo / 60.0


func _prova_sul_posto(stanza: Stanza) -> void:
	var tutti: Array = get_tree().get_nodes_in_group("nemici")
	for n: Nemico in tutti:
		n.tregua(true)
	var g := _g()
	g.global_position = Vector2(700, Stanza.PAVIMENTO)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	# Saltatore attaccato a chi gioca con la tattica "zig": prima ci camminava contro all'infinito.
	var saltatore: Nemico = null
	var scheletri: Array = []
	for n: Nemico in tutti:
		if n.tipo == "saltatore" and saltatore == null:
			saltatore = n
		if n.tipo == "scheletro" and n.global_position.y < 500.0:
			scheletri.append(n)
	saltatore.tregua(false)
	saltatore.global_position = Vector2(724, Stanza.PAVIMENTO)
	saltatore.velocity = Vector2.ZERO
	saltatore.tattica = "zig"
	saltatore._t_tattica = 0.0
	var fermo_saltatore := await _secondi_sul_posto(saltatore, 180)
	_verifica("da giocatore: il saltatore vicino non cammina sul posto", fermo_saltatore < 0.5, "%.2f s" % fermo_saltatore)
	saltatore.tregua(true)
	saltatore.global_position = Vector2(2048, 312)
	# Due scheletri in fila: quello dietro non spinge sul posto quello davanti.
	if scheletri.size() >= 2:
		var davanti: Nemico = scheletri[0]
		var dietro: Nemico = scheletri[1]
		davanti.tregua(false)
		dietro.tregua(false)
		davanti.global_position = Vector2(740, Stanza.PAVIMENTO)
		davanti.set_physics_process(false)   # fermo, col suo corpo
		dietro.global_position = Vector2(800, Stanza.PAVIMENTO)
		dietro.dorme = false
		dietro.stato = Nemico.Stato.INSEGUE
		dietro.tattica = "finta"
		var fermo_dietro := await _secondi_sul_posto(dietro, 180)
		_verifica("da giocatore: un nemico dietro un compagno non cammina sul posto", fermo_dietro < 0.5,
				"%.2f s" % fermo_dietro)
		davanti.set_physics_process(true)
	# Ronda chiusa in pochi pixel (prova completa della 0.1.58, issue #12): saltatore fra il bordo della balconata e il
	# mago fermo. Prima si girava avanti e indietro camminando sul posto per 1,5 s e più.
	var mago_b: Nemico = null
	for n: Nemico in tutti:
		if n.tipo == "mago" and mago_b == null:
			mago_b = n
	if mago_b != null:
		g.global_position = Vector2(2700, Stanza.PAVIMENTO)
		mago_b.global_position = Vector2(623, 290)
		mago_b.set_physics_process(false)
		saltatore.tregua(false)
		saltatore.global_position = Vector2(594, 290)
		saltatore.velocity = Vector2.ZERO
		saltatore.dorme = false
		saltatore.stato = Nemico.Stato.PATTUGLIA
		var fermo_ronda := await _secondi_sul_posto_lento(saltatore, 300)
		_verifica("da giocatore: una ronda chiusa fra un bordo e un compagno non cammina sul posto", fermo_ronda < 1.0,
				"%.2f s, stato %s" % [fermo_ronda, Nemico.Stato.keys()[saltatore.stato]])
		mago_b.set_physics_process(true)
		saltatore.tregua(true)
	# Contro una cassa o un compagno non trema: niente camminata/fermo alternati a ogni fotogramma.
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var cassa: RigidBody2D = null
	for c: Node in get_tree().get_nodes_in_group("casse"):
		if (c as Node2D).global_position.y > 400.0 and (c as Node2D).global_position.x < 1200.0:
			cassa = c
	var sch: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "scheletro" and sch == null:
			sch = n
	_g().global_position = Vector2(cassa.global_position.x + 60.0, Stanza.PAVIMENTO)
	sch.tregua(false)
	sch.dorme = false
	sch.stato = Nemico.Stato.INSEGUE
	sch.tattica = "diretto"
	sch.global_position = Vector2(cassa.global_position.x - 60.0, Stanza.PAVIMENTO)
	var cambi := 0
	var prima_anim := sch.sprite.animazione
	var prima_giro := sch.sprite.flip_h
	for i in 180:
		await _fotogrammi(1)
		if not is_instance_valid(sch):
			break
		var a := sch.sprite.animazione
		if (a == "cammina" and prima_anim == "fermo") or (a == "fermo" and prima_anim == "cammina") or sch.sprite.flip_h != prima_giro:
			cambi += 1
		prima_anim = a
		prima_giro = sch.sprite.flip_h
	_verifica("da giocatore: contro una cassa il nemico non trema", cambi <= 6, "%d cambi in 3 s" % cambi)
	_principale.ricomincia_stanza()
	await _fotogrammi(20)


func _prova_compenetrazioni() -> void:
	# Personaggio, nemici e barili non si attraversano; il rotolo sì; l'arma si disegna sopra al corpo.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	var scheletro: Nemico = null
	var altri: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.tipo == "scheletro" and nemico.stato != Nemico.Stato.DORME and scheletro == null and nemico.global_position.y < 500:
			scheletro = nemico
		else:
			altri.append(nemico)
	for n: Nemico in altri:
		n.tregua(true)
	scheletro.global_position = Vector2(900, Stanza.PAVIMENTO)
	scheletro.set_physics_process(false)   # fermo, ma col suo corpo
	await _sposta(Vector2(880, Stanza.PAVIMENTO), 1)
	var g := _g()
	Input.action_press("destra")
	await _fotogrammi(40)
	Input.action_release("destra")
	var distanza := absf(scheletro.global_position.x - g.global_position.x)
	_verifica("compenetrazioni: il personaggio non entra nel nemico", distanza >= Giocatore.SPAZIO + scheletro.mezza_larghezza() - 1.5, "distanza %.1f" % distanza)
	await _scatta("contro_il_nemico")
	await _sposta(Vector2(scheletro.global_position.x - 40.0, Stanza.PAVIMENTO), 1)
	await _tocca("rotola")
	await _fotogrammi(40)
	_verifica("compenetrazioni: col rotolo gli si passa attraverso", _g().global_position.x > scheletro.global_position.x + 10.0,
			"%.0f contro %.0f" % [_g().global_position.x, scheletro.global_position.x])
	# Due nemici nello stesso punto si separano.
	var secondo := altri.filter(func(n: Nemico) -> bool: return n.tipo == "scheletro")[0] as Nemico
	secondo.tregua(false)
	secondo.stato = Nemico.Stato.FERMO
	secondo.set_physics_process(true)
	scheletro.set_physics_process(true)
	await _sposta(Vector2(1040, Stanza.PAVIMENTO), 1)   # dalla parte senza barili (inseguendo lo sfonderebbe)
	secondo.global_position = scheletro.global_position + Vector2(2, 0)
	await _fotogrammi(20)
	var fra_loro := absf(secondo.global_position.x - scheletro.global_position.x)
	_verifica("compenetrazioni: due nemici non stanno uno dentro l'altro", fra_loro >= scheletro.mezza_larghezza() * 2.0 - 2.0, "%.1f" % fra_loro)
	secondo.tregua(true)
	scheletro.set_physics_process(false)
	# Barile solido: non si attraversa; un nemico che ci finisce contro lo sfonda.
	# Il barile a terra più vicino a 812 ancora intero (inseguendo, uno scheletro può averlo già sfondato).
	var barile: Rompibile = null
	for b: Node in get_tree().get_nodes_in_group("rompibili"):
		var r := b as Rompibile
		if r.vita > 0 and absf(r.global_position.y - Stanza.PAVIMENTO) < 2.0 and r.global_position.x < 1200.0 \
				and (barile == null or absf(r.global_position.x - 812.0) < absf(barile.global_position.x - 812.0)):
			barile = r
	var bx := barile.global_position.x
	scheletro.set_physics_process(false)   # intanto lo scheletro non si muove (lo sfonderebbe lui)
	scheletro.global_position = Vector2(bx + 120.0, Stanza.PAVIMENTO)
	await _sposta(Vector2(bx - 30.0, Stanza.PAVIMENTO), 1)
	Input.action_press("destra")
	await _fotogrammi(40)
	Input.action_release("destra")
	_verifica("compenetrazioni: il barile non si attraversa", is_instance_valid(barile) and _g().global_position.x < barile.global_position.x - 12.0,
			"%.0f" % _g().global_position.x)
	await _sposta(Vector2(bx - 70.0, Stanza.PAVIMENTO), 1)
	scheletro.global_position = Vector2(bx + 30.0, Stanza.PAVIMENTO)
	scheletro.stato = Nemico.Stato.INSEGUE
	scheletro.set_physics_process(true)
	for i in 240:
		await _fotogrammi(1)
		if not is_instance_valid(barile) or barile.vita <= 0:
			break
	_verifica("compenetrazioni: il nemico sfonda il barile sulla sua strada", not is_instance_valid(barile) or barile.vita <= 0)
	# L'arma in mano si disegna sopra al corpo (anche nelle normali).
	var figura := _g().sprite as FiguraViva
	var pezzi: Dictionary = figura.get("_pezzi")
	var arma_ok := false
	for nome: String in pezzi:
		if figura.pezzo_sopra(nome):
			var coppia: Array = pezzi[nome]
			arma_ok = (coppia[0] as MeshInstance3D).get_surface_override_material(0).render_priority == FiguraViva.PRIORITA_SOPRA \
					and (coppia[1] as MeshInstance3D).get_surface_override_material(0).render_priority == FiguraViva.PRIORITA_SOPRA
			break
	_verifica("compenetrazioni: l'arma si disegna sopra a testa e busto", arma_ok and not figura.pezzo_sopra("Viandante__Giubba"))
	_principale.ricomincia_stanza()
	await _fotogrammi(30)


func _prova_colpi_in_stato(g: Giocatore) -> void:
	# Riga 18a (fase 15.4): si colpisce nuotando e aggrappati alla parete, senza lasciare lo stato.
	var mancano: Array = []
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/figure/protagonista.json"))
	var nomi: Array = []
	for a: Dictionary in (d as Dictionary).get("animazioni", []):
		nomi.append(a["nome"])
	for n in ["colpo_nuoto", "colpo_parete"]:
		if not nomi.has(n):
			mancano.append(n)
	var lettore: AnimationPlayer = g.sprite.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if lettore == null:
		mancano.append("lettore delle animazioni del manichino")   # revisione 62 (10 C-12): prima il controllo si saltava
	for c in ["KK_Colpo_Nuoto", "KK_Colpo_Parete"]:
		if lettore != null and not lettore.has_animation(c):
			mancano.append(c)
	_verifica("colpi in stato: animazioni del colpo nuotando e aggrappati nel manichino", mancano.is_empty(), str(mancano))
	# Nuotando: un nemico davanti nell'acqua prende il colpo e chi gioca resta a nuotare.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.set("respiro", Giocatore.RESPIRO_MASSIMO)
	var bersaglio := _bersaglio_colpi("pesce", 34.0)
	bersaglio.global_position = g.global_position + Vector2(34.0, -14.0)
	await _fotogrammi(2)
	var vita0 := bersaglio.vita
	await _tieni("attacca", 2)
	var restato := true
	for i in 40:
		await _fotogrammi(1)
		if i == 6:
			await _scatta("colpo_nuoto")
		if g.stato != Giocatore.Stato.NUOTO:
			restato = false
	_verifica("colpi in stato: nuotando si colpisce chi è davanti e si resta a nuotare", bersaglio.vita < vita0 and restato
			and not g.colpo_in_stato(), "vita %d -> %d, stato %s" % [vita0, bersaglio.vita, Giocatore.Stato.keys()[g.stato]])
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	# Aggrappati: sulla parete del pozzo un nemico accanto, verso fuori, prende il colpo; si resta sulla parete e
	# la stamina cala di più del solo restare appesi.
	var muro: Dictionary = Stanza.SCALABILI[1]
	var r: Rect2 = muro["rett"]
	var lato := int(muro["lato"])
	await _sposta(Vector2(r.position.x + (r.size.x * 0.5) - lato * 9.0, r.position.y + 260.0), lato)
	g.set("stamina", Giocatore.STAMINA_MASSIMA)
	g.call("_inizia_arrampicata")
	await _fotogrammi(20)
	var su_parete := g.aggrappato()
	var bat := _bersaglio_colpi("scheletro", -lato * 40.0)
	bat.global_position = g.global_position + Vector2(-lato * 40.0, 10.0)
	await _fotogrammi(2)
	var vita_b := bat.vita
	var stamina0 := g.stamina
	await _tieni("attacca", 2)
	var aggrappato := true
	for i in 40:
		await _fotogrammi(1)
		if i == 8:
			await _scatta("colpo_parete")
		if not g.aggrappato():
			aggrappato = false
	_verifica("colpi in stato: aggrappati si colpisce verso fuori, si resta sulla parete e costa stamina", su_parete and aggrappato
			and bat.vita < vita_b and stamina0 - g.stamina >= Giocatore.STAMINA_COLPO_PARETE,
			"sulla parete %s/%s, vita %d -> %d, stamina %.0f -> %.0f" % [su_parete, aggrappato, vita_b, bat.vita, stamina0, g.stamina])
	if is_instance_valid(bat):
		bat.queue_free()
	g.call("_stacca", false)
	await _fotogrammi(30)


func _misura_tiro(colpo: Proiettile) -> Vector2:
	# Ingombro disegnato di un tiro (sprite e poligoni figli diretti, non scie né particelle), in metri.
	var r := Vector2.ZERO
	for f in colpo.get_children():
		var q := Vector2.ZERO
		if f is SpriteAnimato:
			var sp := f as SpriteAnimato
			q = Vector2(sp.dimensione()) * Vector2(absf(sp.scale.x / sp.scala_base.x), absf(sp.scale.y / sp.scala_base.y))
		elif f is Polygon2D:
			var pts := (f as Polygon2D).polygon
			var b := Rect2(pts[0], Vector2.ZERO)
			for pt in pts:
				b = b.expand(pt)
			q = b.size * (f as Polygon2D).scale.abs()
		r = r.max(q)
	return r / Stanza.PIXEL_PER_METRO


func _prova_tiri_con_arma(g: Giocatore) -> void:
	# Riga 51 (issue #25): si tira solo con l'arma giusta in mano; il tasto Arma cambia l'arma; l'HUD mostra solo il suo tiro;
	# con l'arco la sinistra non tiene lo scudo; forzieri e barili danno solo le munizioni dell'arma in mano.
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")
	var mano_prima: String = Equipaggiamento.indossati.get("mano_sinistra", "")
	var hud = _principale.hud
	var attesi := {"spada_viandante": "", "spadone": "", "pugnale": "", "bipenne": "ascia", "mani_nude": "", "ascia": "ascia",
			"bastone": "magia", "bacchetta": "magia", "balestra": "dardi", "arco": "frecce"}
	var sbagliati: Array = []
	for id: String in attesi:
		Equipaggiamento.indossa("arma", id)
		hud.call("_su_armi")
		var testo := String(hud.testo_armi())
		var tira_visibile: bool = ((hud.get("_pulsanti") as Dictionary)["tira"]["nodo"] as TouchScreenButton).visible
		var ok: bool = g.arma_distanza == attesi[id] and (attesi[id] != "" or not g.puo_tirare()) \
				and (testo.contains("[") == (attesi[id] != "")) and tira_visibile == (attesi[id] != "")
		if not ok:
			sbagliati.append("%s -> %s (%s)" % [id, g.arma_distanza, testo])
	_verifica("tiri: solo con l'arma giusta in mano (bastone e bacchetta magia, balestra dardi, arco frecce, ascia l'ascia)",
			sbagliati.is_empty(), str(sbagliati))
	# Controllo da capo (riga 51): si tira davvero, col tasto. Con la balestra parte un dardo, con la spada niente.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var partiti := {}
	for id: String in ["balestra", "spada_viandante"]:
		Equipaggiamento.indossa("arma", id)
		g.munizioni["dardi"] = 6
		g.energia = Giocatore.ENERGIA_MASSIMA
		for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
			t.queue_free()
		await _fotogrammi(2)
		_rilascia_tutto()
		await _tocca("tira")
		var visti := 0
		for i in 40:
			await _fotogrammi(1)
			visti = maxi(visti, get_tree().get_nodes_in_group("tiri_eroe").size())
		partiti[id] = visti
	_verifica("tiri: col tasto Tira la balestra tira un dardo, la spada niente", partiti["balestra"] >= 1 and partiti["spada_viandante"] == 0,
			str(partiti))
	Equipaggiamento.indossa("arma", "spada_viandante")
	var prima: String = Equipaggiamento.indossati["arma"]
	g.cambia_arma()
	var piccoli: Array = []
	for fam: String in Armi.FAMIGLIE:
		hud.call("_scrivi_tasto", "cambia_arma", Armi.NOMI_TASTO[fam])
		var scritta := ((hud.get("_pulsanti") as Dictionary)["cambia_arma"]["nodo"] as TouchScreenButton).get_child(0) as Label
		if scritta.get_theme_font_size("font_size") < 26:
			piccoli.append("%s %d" % [Armi.NOMI_TASTO[fam], scritta.get_theme_font_size("font_size")])
	_verifica("tiri: ogni arma ha un nome corto sul tasto Arma, leggibile (carattere almeno 26)", piccoli.is_empty(), str(piccoli))
	hud.call("_su_armi")
	_verifica("tiri: il tasto Arma cambia l'arma in mano", Equipaggiamento.indossati["arma"] != prima
			and g.armi_a_disposizione().has(Equipaggiamento.indossati["arma"]), "%s -> %s" % [prima, Equipaggiamento.indossati["arma"]])
	g.arma_distanza = "frecce"
	_verifica("tiri: chi sceglie le frecce impugna l'arco", Equipaggiamento.indossati["arma"] == "arco")
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	var scudo_con_arco := Equipaggiamento.mano_sinistra()
	Equipaggiamento.indossa("arma", "spada_viandante")
	_verifica("tiri: con l'arco in mano lo scudo resta riposto", scudo_con_arco == "mano_vuota"
			and Equipaggiamento.mano_sinistra() == "scudo_tondo", scudo_con_arco)
	var caso := RandomNumberGenerator.new()
	caso.seed = 51
	var munizioni_sbagliate := 0
	for i in 200:
		for voce: Dictionary in Bottino.per_forziere(i % 2 == 0, caso, "dardi"):
			if voce["cosa"] == "frecce":
				munizioni_sbagliate += 1
		for voce: Dictionary in Bottino.per_forziere(false, caso, ""):
			if voce["cosa"] in ["dardi", "frecce"]:
				munizioni_sbagliate += 1
	_verifica("tiri: i forzieri danno solo le munizioni dell'arma in mano", munizioni_sbagliate == 0, str(munizioni_sbagliate))
	Equipaggiamento.indossa("arma", arma_prima)
	Equipaggiamento.indossa("mano_sinistra", mano_prima)
	hud.call("_su_armi")


func _prova_misure_proiettili(g: Giocatore) -> void:
	# Riga 50 (issue #25: "sembrano missili lanciati da un carro armato"): ogni tiro a misura vera rispetto a chi gioca
	# (alto 1,8 m = 45 px). [tipo, autore, pesante, cerca, carica, lunghezza minima e massima in metri, spessore massimo].
	var casi := [["freccia_eroe", null, false, false, 0.0, 0.65, 0.85, 0.2], ["dardo", null, false, false, 0.0, 0.32, 0.48, 0.2],
			["freccia", g, false, false, 0.0, 0.32, 0.48, 0.2], ["freccia", g, true, false, 0.0, 0.32, 0.48, 0.3],
			["freccia", null, false, false, 0.0, 0.32, 0.48, 0.2], ["ascia_eroe", null, false, false, 0.0, 0.15, 0.55, 0.55],
			["magia_eroe", null, false, false, 0.0, 0.15, 0.45, 0.45], ["magia_eroe", null, false, false, 30.0, 0.15, 0.7, 0.7],
			["sfera", g, false, false, 0.0, 0.15, 0.45, 0.45], ["sfera", g, false, true, 0.0, 0.15, 0.6, 0.6],
			["piuma", g, false, false, 0.0, 0.2, 0.5, 0.2]]
	var storte: Array = []
	var viste: Array = []
	for c: Array in casi:
		var colpo := Proiettile.new()
		colpo.tipo = c[0]
		colpo.autore = c[1]
		colpo.pesante = c[2]
		if c[3]:
			colpo.cerca = g
		colpo.raggio_esplosione = c[4]
		colpo.velocita = Vector2(-100, 0)
		colpo.position = g.position + Vector2(0, -400)
		_principale.stanza.add_child(colpo)
		var m := _misura_tiro(colpo)
		colpo.queue_free()
		var nome := "%s%s%s" % [c[0], " pesante" if c[2] else (" cercante" if c[3] else ""), " carica" if c[4] > 0.0 else ""]
		viste.append("%s %.2fx%.2f" % [nome, m.x, m.y])
		if maxf(m.x, m.y) < float(c[5]) or maxf(m.x, m.y) > float(c[6]) or minf(m.x, m.y) > float(c[7]):
			storte.append(viste[-1])
	_verifica("tiri a misura vera rispetto a chi gioca (freccia 70-80 cm, dardi 35-45 cm, sottili; sfere, ascia e piuma piccole)",
			storte.is_empty(), "storte %s; tutte %s" % [storte, viste])


func _prova_proiettili(g: Giocatore) -> void:
	# Riga 19 (fase 15.7): l'ascia da lancio colpisce e torna in mano; il dardo rimbalza sui muri e passa fra le sbarre
	# delle grate; nuotando si tira senza smettere di nuotare.
	var st: Stanza = _principale.stanza
	var mancano: Array = []
	for nome in ["ascia_lancio", "ascia_lancio_x2"]:
		if not FileAccess.file_exists("res://arte/sprite/%s.png" % nome):
			mancano.append(nome)
	_verifica("proiettili: foglio dell'ascia in volo", mancano.is_empty(), str(mancano))
	# Ascia: parte, colpisce, e mentre vola non se ne tira un'altra; poi torna in mano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")   # riga 51: si rimette l'arma in mano
	g.arma_distanza = "ascia"
	g.ascia_in_volo = false
	var bersaglio := _bersaglio_colpi("scheletro", 110.0)
	await _fotogrammi(3)
	var vita0 := bersaglio.vita
	await _tieni("tira", 2)
	var in_volo := false
	var bloccata := false
	var tornata := false
	for i in 300:
		await _fotogrammi(1)
		if g.ascia_in_volo:
			in_volo = true
			if not g.puo_tirare():
				bloccata = true
		elif in_volo:
			tornata = true
			break
	_verifica("proiettili: l'ascia colpisce, non se ne tira un'altra finché vola, poi torna in mano", in_volo and bloccata
			and tornata and is_instance_valid(bersaglio) and bersaglio.vita < vita0 and g.puo_tirare("ascia"),
			"in volo %s, bloccata %s, tornata %s, vita %d -> %d" % [in_volo, bloccata, tornata, vita0,
			bersaglio.vita if is_instance_valid(bersaglio) else -1])
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	Equipaggiamento.indossa("arma", arma_prima)
	# Dardo che rimbalza: lanciato contro un muro torna indietro invece di spegnersi.
	var rimbalzi0 := Rapporto.contatore("rimbalzi_tiri")
	var d := Proiettile.new()
	d.tipo = "dardo"
	d.rimbalzi = 1
	d.gravita = 0.0
	d.autore = g
	d.velocita = Vector2(380, 0)
	d.position = Vector2(2050, 440)   # contro lo zoccolo della torre (blocco da x 2112, y 384-480)
	st.add_child(d)
	var tornato := false
	for i in 40:
		await _fotogrammi(1)
		if is_instance_valid(d) and d.velocita.x < 0.0:
			tornato = true
			break
	_verifica("proiettili: il dardo rimbalza sul muro", tornato and Rapporto.contatore("rimbalzi_tiri") > rimbalzi0,
			"tornato %s, rimbalzi %d" % [tornato, Rapporto.contatore("rimbalzi_tiri") - rimbalzi0])
	# Piccolo: passa fra le sbarre di una grata chiusa; una freccia invece si ferma.
	var grata: Porta = null
	for m: Variant in st.meccanismi.values():
		if m is Porta and (m as Porta).foglio != "" and not (m as Porta).aperta:
			grata = m
			break
	if grata == null:
		_verifica("proiettili: una grata chiusa per la prova", false, "nessuna grata chiusa")
	else:
		var y := grata.global_position.y - grata.misura.y * 0.5
		var piccolo := Proiettile.new()
		piccolo.tipo = "dardo"
		piccolo.piccolo = true
		piccolo.gravita = 0.0
		piccolo.autore = g
		piccolo.velocita = Vector2(300, 0)
		piccolo.position = Vector2(grata.global_position.x - 40.0, y)
		var freccia := Proiettile.new()
		freccia.tipo = "freccia_eroe"
		freccia.gravita = 0.0
		freccia.autore = g
		freccia.velocita = Vector2(300, 0)
		freccia.position = Vector2(grata.global_position.x - 40.0, y + 6.0)
		st.add_child(piccolo)
		st.add_child(freccia)
		var oltre := false
		var freccia_oltre := false
		for i in 30:
			await _fotogrammi(1)
			if is_instance_valid(piccolo) and piccolo.global_position.x > grata.global_position.x + 14.0:
				oltre = true
			if is_instance_valid(freccia) and freccia.global_position.x > grata.global_position.x + 14.0:
				freccia_oltre = true
		_verifica("proiettili: il dardo passa fra le sbarre della grata, la freccia no", oltre and not freccia_oltre,
				"dardo oltre %s, freccia oltre %s (grata %s)" % [oltre, freccia_oltre, grata.nome])
	# Nuotando si tira e si resta a nuotare.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.set("respiro", Giocatore.RESPIRO_MASSIMO)
	g.arma_distanza = "magia"
	g.energia = Giocatore.ENERGIA_MASSIMA
	var tiri0 := Rapporto.contatore("tiri_nuoto")
	await _fotogrammi(30)   # la pausa fra due tiri (0,4 s) e l'ingresso in acqua
	await _tieni("tira", 2)
	await _fotogrammi(3)
	var partito := Rapporto.contatore("tiri_nuoto") > tiri0
	_verifica("proiettili: nuotando si tira e si resta a nuotare", partito and g.stato == Giocatore.Stato.NUOTO,
			"tiro partito %s, stato %s" % [partito, Giocatore.Stato.keys()[g.stato]])
	Equipaggiamento.indossa("arma", arma_prima)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_aiuto(g: Giocatore) -> void:
	# Riga 23 (fase 5.4): la modalità che aiuta toglie il 20% dei danni, +2% a ogni morte, al massimo l'80%; la batteria
	# bassa senza caricatore fa risparmiare come il risparmio energetico (la modalità "prestazioni" vince).
	var curva := is_equal_approx(Memoria.aiuto_per(0), 0.2) and is_equal_approx(Memoria.aiuto_per(10), 0.4) \
			and is_equal_approx(Memoria.aiuto_per(100), 0.8)
	var prima: Variant = Impostazioni.leggi("acc/aiuto")
	var morti0 := Memoria.morti_con_aiuto
	Impostazioni.scrivi("acc/aiuto", true)
	Memoria.morti_con_aiuto = 0
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_resto_danni", 0.0)
	g.set("_t_protetto", 0.0)
	var tolti := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.set("_t_giustizia", 0.0)
		g.subisci(1, g.global_position + Vector2(20, 0), 0.0, null)
		tolti += v - g.vita
		g.vita = Giocatore.VITA_MASSIMA
	Impostazioni.scrivi("acc/aiuto", prima)
	Memoria.morti_con_aiuto = morti0
	_verifica("aiuto: la modalità che aiuta toglie il 20% dei danni e cresce con le morti fino all'80%", curva and tolti == 8,
			"curva %s, 10 colpi da 1 tolgono %d" % [curva, tolti])
	var e := Dispositivo.energia_da(0, 1, 10, false) == 1 and Dispositivo.energia_da(0, 1, 10, true) == 0 \
			and Dispositivo.energia_da(0, 1, 60, false) == 0 and Dispositivo.energia_da(0, 2, 5, false) == 0 \
			and Dispositivo.energia_da(1, 1, 90, true) == 1 and Dispositivo.energia_da(0, 0, -1, false) == 0
	_verifica("aiuto: batteria bassa senza caricatore = risparmio, la modalità prestazioni vince", e)


func _prova_effetti_armi(g: Giocatore) -> void:
	# Controllo da capo (riga 30): la lama dei sepolti fa sanguinare, il bastone dei sepolti avvelena (e rallenta),
	# l'esplosione della magia brucia; i danni arrivano nel tempo senza far barcollare il nemico.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var aspetto := Equipaggiamento.stato()
	var esiti := {}
	for coppia: Array in [["lama_sepolti", "sanguinamento"], ["bastone_sepolti", "veleno"]]:
		Equipaggiamento.indossa("arma", String(coppia[0]))
		var n := _bersaglio_colpi("scheletro", 30.0)
		n.set_physics_process(true)
		await _fotogrammi(3)
		n.vita = 20
		n.apri_guardia(3.0)   # stordito: non para né schiva il colpo che deve avvelenare (in compilazione a volte parava)
		var stato_prima := n.stato
		_rilascia_tutto()
		await _tocca("attacca")
		await _fotogrammi(25)
		var vita_dopo_colpo := n.vita
		var attivo := n.effetti_colpo.has(String(coppia[1]))
		var lento := n.lento_per_veleno() < 1.0
		await _fotogrammi(60 * 4)
		var tick := vita_dopo_colpo - n.vita
		esiti[coppia[1]] = attivo and tick >= 1 and (lento if coppia[1] == "veleno" else true)
		if not esiti[coppia[1]]:
			print("  %s: colpito %s (vita %d -> %d), attivo %s, danno nel tempo %d, lento %s, stato %d" % [coppia[1],
					vita_dopo_colpo < 20, 20, vita_dopo_colpo, attivo, tick, lento, stato_prima])
		n.queue_free()
		await _fotogrammi(2)
	Equipaggiamento.ripristina_stato(aspetto)
	var m := _bersaglio_colpi("scheletro", 90.0)
	await _fotogrammi(2)
	m.vita = 20
	Proiettile._esplodi(_principale.stanza, m.centro(), 1, 40.0, g, [])
	esiti["fuoco"] = m.effetti_colpo.has("fuoco")
	m.queue_free()
	var mancati: Array = esiti.keys().filter(func(k: String) -> bool: return not esiti[k])
	_verifica("armi: sanguinamento, veleno (che rallenta) e fuoco della magia fanno danno nel tempo (riga 30)", mancati.is_empty(),
			"mancano %s" % [mancati])


func _prova_stati(g: Giocatore) -> void:
	# Riga 31 (fase 15.3): rallentato, confuso (sinistra e destra scambiate), fermo, trascinato; una resistenza al fuoco
	# toglie la sua parte; il Giuramento fa rinascere una volta sola.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var v0 := g.moltiplicatore_velocita()
	g.applica_stato("rallentato", 1.0)
	var lento := g.moltiplicatore_velocita() < v0 * 0.7
	g.stati_effetto.clear()
	g.applica_stato("confuso", 1.5)
	await _fotogrammi(8)
	await _scatta("stato_confuso")
	var x0 := g.global_position.x
	await _tieni("destra", 30)
	var confuso := g.global_position.x < x0 - 10.0
	g.stati_effetto.clear()
	await _fotogrammi(5)
	g.applica_stato("fermo", 1.0)
	x0 = g.global_position.x
	await _tieni("destra", 30)
	var fermo := absf(g.global_position.x - x0) < 2.0
	g.stati_effetto.clear()
	await _fotogrammi(5)
	g.applica_stato("trascinato", 1.0, {"verso": Vector2.LEFT, "forza": 300.0})
	x0 = g.global_position.x
	await _fotogrammi(40)
	var trascinato := g.global_position.x < x0 - 10.0
	g.stati_effetto.clear()
	# Resistenza al fuoco: il cappello dell'eremita toglie il 20%.
	var aspetto := Equipaggiamento.stato()
	Equipaggiamento.effetti_in_prova = true
	Equipaggiamento.indossa("copricapo", "cappello_eremita")
	var res := g.resistenza("fuoco")
	# Controllo da capo (riga 31): il danno da fuoco vero (come la marea di fuoco) pesa davvero meno col cappello.
	var persi_con := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.ferita_ambiente(1, "fuoco")
		persi_con += v - g.vita
		g.vita = g.vita_massima()
	Equipaggiamento.effetti_in_prova = false
	Equipaggiamento.ripristina_stato(aspetto)
	g.set("_resto_danni", 0.0)
	var persi_senza := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.ferita_ambiente(1, "fuoco")
		persi_senza += v - g.vita
		g.vita = g.vita_massima()
	g.set("_resto_danni", 0.0)
	g.set("_t_protetto", 0.0)
	# Giuramento: la prima morte non arriva, la seconda sì (la vita si rimette subito).
	var vera := Crescita.stato()
	Crescita.reliquia = "giuramento"
	g.set("_rinascita_usata", false)
	g.vita = 1
	g.set("_t_protetto", 0.0)
	g.subisci(5, g.global_position + Vector2(20, 0), 0.0, null)
	var rinato := g.stato != Giocatore.Stato.MORTO and g.vita > 0
	var una_volta := bool(g.get("_rinascita_usata"))
	var seconda_no: bool = not g.call("_rinasci_se_puoi")   # la seconda morte del sogno arriva davvero
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("stati: rallentato, confuso, fermo e trascinato funzionano; la resistenza al fuoco toglie la sua parte; il Giuramento fa rinascere",
			lento and confuso and fermo and trascinato and is_equal_approx(res, 0.8) and rinato and una_volta and seconda_no
			and persi_con < persi_senza, "lento %s, confuso %s, fermo %s, trascinato %s, resistenza %.2f, fuoco %d contro %d, rinato %s, seconda %s"
			% [lento, confuso, fermo, trascinato, res, persi_con, persi_senza, rinato, seconda_no])
	g.set("_rinascita_usata", false)


func _senza_scatto_di_colpo(regia: Node) -> void:
	for i in 240:
		if float(regia.get("_t_colpo")) <= 0.0 and not bool(regia.get("_pp_attivo")):   # niente colpo né primo piano in corso
			return
		await _fotogrammi(1)
