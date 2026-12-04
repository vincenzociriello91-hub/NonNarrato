extends "res://test/prove/grafica.gd"
# Prove: crescita, dialoghi, NPC, ospiti, interfaccia, menu.

func _prova_interfaccia_62() -> void:
	# Revisione 62, interfaccia (06 C-06, 07 C-03, 07 C-04, 07 C-07, 06 C-07).
	var d: Dialogo = _principale.dialogo
	var menu: Menu = _principale.menu
	# Pausa sopra un dialogo che aspetta chi gioca: il menu non si apre e il gioco resta fermo; chiuso il dialogo riparte.
	d.forza_attesa = true
	d.mostra([{"chi": "Voce sotto la pietra", "testo": "Aspetta.", "verso": "verso_voce"}])
	await _fotogrammi(4)
	_principale.call("_pausa_da_utente")
	await _fotogrammi(2)
	var menu_sopra := menu.aperto
	_principale.call("_riprendi")
	var ancora_fermo := get_tree().paused
	if menu.aperto:
		menu.chiudi()
	for k in 6:
		if d.in_corso():
			d.avanza()
		await _fotogrammi(2)
	d.forza_attesa = false
	await _fotogrammi(3)
	_verifica("interfaccia: niente menu di pausa sopra un dialogo, il gioco resta fermo finché si legge",
			not menu_sopra and ancora_fermo and not get_tree().paused, "menu %s, fermo %s, dopo %s" % [menu_sopra, ancora_fermo, get_tree().paused])
	# Riassegnazione: Esc annulla, un tasto del movimento non si prende, chiudendo il menu l'ascolto finisce.
	var eventi_prima := {}
	for az: String in Controlli.RIASSEGNABILI:
		eventi_prima[az] = InputMap.action_get_events(az).size()
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	var tasto_a := InputEventKey.new()
	tasto_a.keycode = KEY_A
	tasto_a.physical_keycode = KEY_A
	tasto_a.pressed = true
	menu.call("_ascolta", "salta")
	menu.riassegna_in_ascolto(esc)
	var esc_preso := false
	var a_preso := false
	for e: InputEvent in InputMap.action_get_events("salta"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_ESCAPE:
			esc_preso = true
	menu.call("_ascolta", "salta")
	menu.riassegna_in_ascolto(tasto_a)
	for e: InputEvent in InputMap.action_get_events("salta"):
		if e is InputEventKey and (e as InputEventKey).physical_keycode == KEY_A:
			a_preso = true
	menu.apri()
	await _fotogrammi(2)
	menu.call("_ascolta", "attacca")
	menu.chiudi()
	await _fotogrammi(2)
	var ascolto_finito := String(menu.get("_ascolto")) == ""
	if esc_preso or a_preso:
		Controlli.ripristina_comandi()
	_verifica("interfaccia: riassegnando i tasti Esc annulla, il movimento non si prende, chiudendo il menu l'ascolto finisce",
			not esc_preso and not a_preso and ascolto_finito, "esc %s, A %s, ascolto finito %s" % [esc_preso, a_preso, ascolto_finito])
	# Grandezza dei testi: i dialoghi non si ingrandiscono una seconda volta (lo fa già tutta l'interfaccia).
	var testo_prima: float = Impostazioni.leggi("acc/testo")
	Impostazioni.scrivi("acc/testo", 1.5)
	d.call("_grandezze")
	var corpo := (d.get("_testo") as Label).get_theme_font_size("font_size")
	Impostazioni.scrivi("acc/testo", testo_prima)
	d.call("_grandezze")
	_verifica("interfaccia: con la grandezza dei testi al 150% i dialoghi non si ingrandiscono due volte", corpo == 25, "carattere %d" % corpo)
	# A schermo nero niente colpi; una morte durante un'altra transizione non si perde.
	await _sposta(Vector2(600, Stanza.PAVIMENTO))   # a terra: il segnale della morte arriva dopo la caduta
	var g := _g()
	var velo: ColorRect = _principale.get("_velo")
	var alfa := velo.color.a
	velo.color.a = 1.0
	var colpito_al_buio := g.subisci(1, g.global_position + Vector2(20, 0), 0.0)
	velo.color.a = alfa
	var sogno_prima: int = _principale.sogno
	_principale.set("_in_transizione", true)
	g.set("_t_protetto", 0.0)
	g.vita = 1
	var segnale := [false]
	g.morto.connect(func() -> void: segnale[0] = true)
	var preso := g.subisci(5, g.global_position + Vector2(20, 0), 0.0)
	for i in 400:   # il segnale della morte arriva dopo la caduta: si aspetta quello, ancora "in transizione"
		if segnale[0]:
			break
		await _fotogrammi(1)
	await _fotogrammi(5)
	var a_terra := g.stato == Giocatore.Stato.MORTO
	_principale.set("_in_transizione", false)
	await _fotogrammi(30)
	await _aspetta_transizione()
	await _fotogrammi(10)
	_verifica("interfaccia: a schermo nero niente colpi; una morte durante un cambio di stanza non si perde",
			not colpito_al_buio and _principale.sogno == sogno_prima + 1 and _g().stato != Giocatore.Stato.MORTO,
			"colpito al buio %s, preso %s, a terra %s, segnale %s, sogno %d -> %d" % [colpito_al_buio, preso, a_terra, segnale[0],
			sogno_prima, _principale.sogno])


func _prova_suoni_14() -> void:
	# Riga 14: suoni veri con le varianti (Kenney, CC0), battito e musica ovattata quando si è quasi morti, tamburo, musica
	# come dati per zona.
	var colpo: AudioStream = Suoni.call("_flusso", "colpo")
	var passo: AudioStream = Suoni.call("_flusso", "passo")
	var varianti := colpo is AudioStreamRandomizer and (colpo as AudioStreamRandomizer).streams_count >= 5 \
			and passo is AudioStreamRandomizer
	_verifica("suoni: colpi e passi veri, ogni volta una variante diversa", varianti,
			"colpo %s, passo %s" % [colpo, passo])
	_verifica("suoni: battito e tamburo esistono e hanno la didascalia", Suoni.ha_suono("battito") and Suoni.ha_suono("tamburo")
			and Suoni.DIDASCALIE.has("battito") and Suoni.DIDASCALIE.has("tamburo"))
	var bus := AudioServer.get_bus_index("Musica")
	var g := _g()
	g.vita = 1   # come in partita: è la stanza a vedere che la vita è poca
	await _fotogrammi(80)
	var ovattata := AudioServer.is_bus_effect_enabled(bus, 0)
	var battiti := Suoni.ultimi.count("battito")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(30)
	_verifica("suoni: quasi morti il cuore batte e la musica si fa lontana", ovattata and battiti >= 1
			and not AudioServer.is_bus_effect_enabled(bus, 0), "ovattata %s, battiti %d" % [ovattata, battiti])
	var zone: Dictionary = Suoni.musica_dati().get("zone", {})
	_verifica("suoni: la musica è descritta come dati per zona", zone.has("cripta") and zone.has("sotto")
			and (zone["sotto"] as Dictionary).has("strati"), str(zone.keys()))
	# Controllo da capo (riga 14): anche per livello e per boss. Il livello cambia il tono; un boss lo abbassa ancora, mette
	# la lotta piena e prima fa un silenzio.
	var tono_base := Suoni.tono_voluto()
	Suoni.imposta_livello("cripta_cuore")
	var tono_livello := Suoni.tono_voluto()
	var silenzi := Rapporto.contatore("silenzi_prima_del_boss")
	Suoni.imposta_boss(true)
	Suoni.imposta_tensione(0)
	var tono_boss := Suoni.tono_voluto()
	var lotta := Suoni.tensione == 2
	for i in 30:
		Suoni.call("_process", 0.1)
	var strato_boss := float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS])
	await _fotogrammi(20)
	var zitta: bool = (Suoni.get("_musica") as AudioStreamPlayer).volume_db < -20.0
	Suoni.imposta_boss(false)
	Suoni.imposta_livello("")
	await _fotogrammi(150)
	var tornata: bool = (Suoni.get("_musica") as AudioStreamPlayer).volume_db > -1.0
	for i in 60:
		Suoni.call("_process", 0.1)
	_verifica("suoni: coi boss entra lo strato del boss (coro, colpi, campana), poi se ne va",
			strato_boss > 0.9 and float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS]) < 0.1
			and String((Suoni.musica_dati().get("boss", {}) as Dictionary).get("strato", "")) == "musica_boss",
			"strato %.2f, dopo %.2f" % [strato_boss, float(Suoni.guadagni_musica()[Suoni.STRATO_BOSS])])
	_verifica("suoni: tono per livello e per boss, lotta piena e un silenzio prima del boss (riga 14)", tono_livello < tono_base
			and tono_boss < tono_livello and lotta and zitta and tornata and Rapporto.contatore("silenzi_prima_del_boss") == silenzi + 1,
			"toni %.2f %.2f %.2f, lotta %s, silenzio %s, tornata %s" % [tono_base, tono_livello, tono_boss, lotta, zitta, tornata])


func _prova_npc_vivi(g: Giocatore) -> void:
	# Riga 59 (issue #25 punto 11): gli NPC non sono statuine. Si guarda solo ciò che si vede: posa, scala, verso,
	# posizione e scritta sopra la testa.
	var npc := get_tree().get_first_node_in_group("npc") as Npc
	_verifica("npc vivi: la Velata è nella cripta, viva", npc != null and npc.vita != null)
	if npc == null or npc.vita == null:
		return
	var v := npc.vita
	var quaderno_vero: Dictionary = Npc.quaderno().duplicate(true)
	var crescita_vera := Crescita.stato()
	var vita_vera := g.vita
	Crescita.ripristina_stato({})
	Memoria.quaderni[Npc.ID] = {"visite": 1}
	var testi: Dictionary = Dialogo.testi().get("frasi_npc", {})
	var vt: Dictionary = testi.get("velata", {})
	var lontano := npc.global_position + Vector2(-320, -4)
	g.position = lontano
	g.velocity = Vector2.ZERO
	g.vita = g.vita_massima()
	# Sveglia e tranquilla (nel giro breve il sogno è lungo e la routine può averla messa a dormire: una sola posa).
	v.stato = "attesa"
	v._t_stato = 10.0
	v._t_paura = 0.0
	await _fotogrammi(20)
	# 1. Da sola cambia nel tempo: fotogrammi e respiro.
	var fotogrammi := {}
	var scala_min := 99.0
	var scala_max := -99.0
	for i in 180:
		await _fotogrammi(1)
		fotogrammi[npc.sprite.fotogramma] = true
		scala_min = minf(scala_min, npc.sprite.scale.y / npc.sprite.scala_base.y)
		scala_max = maxf(scala_max, npc.sprite.scale.y / npc.sprite.scala_base.y)
	_verifica("npc vivi: la Velata da sola respira e si muove", fotogrammi.size() >= 4 and scala_max - scala_min > 0.02,
			"fotogrammi diversi %d, respiro %.3f" % [fotogrammi.size(), scala_max - scala_min])
	# 2. Routine (accelerata): cambia attività, resta vicina al suo posto.
	v.velocita_routine = 40.0
	var attivita := {}
	var animazioni := {}
	var piu_lontano := 0.0
	for i in 600:
		await _fotogrammi(1)
		attivita[v.stato] = true
		animazioni[npc.sprite.animazione] = true
		piu_lontano = maxf(piu_lontano, absf(npc.position.x - v.casa.x))
	v.velocita_routine = 1.0
	_verifica("npc vivi: routine (cambia attività e posa) senza allontanarsi dal suo posto",
			attivita.size() >= 3 and animazioni.size() >= 3 and piu_lontano <= Npc.Vita.LONTANO_DA_CASA + 1.0,
			"attività %s, animazioni %s, lontano %.0f px" % [attivita.keys(), animazioni.keys(), piu_lontano])
	# 3. Chi arriva: si gira verso di lui e lo saluta (la prima volta).
	v._ultimo_saluto = -1000.0
	var saluti0 := v.saluti
	g.position = npc.global_position + Vector2(60, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(15)
	var verso_destra := not npc.sprite.flip_h
	var saluto := v.testo_visibile()
	await _scatta("npc_vivi_saluto")
	g.position = npc.global_position + Vector2(-40, -4)   # la terrazza finisce 60 px a sinistra della Velata
	g.velocity = Vector2.ZERO
	await _fotogrammi(8)
	var verso_sinistra := npc.sprite.flip_h
	# Controllo da capo (Vincenzo, 01/12): accanto alla Velata la spada si abbassa (posa "calmo") e la sua frase sta
	# sullo strato dell'interfaccia (leggibile anche vicino alla torcia), sopra la sua testa sullo schermo.
	# Revisione 62 (10 C-12): i nemici svegli lì vicino si tolgono per un momento dal gruppo (prima, con uno che inseguiva,
	# il controllo passava senza guardare la posa).
	var tolti: Array = []
	for e: Node in get_tree().get_nodes_in_group("nemici"):
		var n := e as Nemico
		if n != null and n.stato not in [Nemico.Stato.DORME, Nemico.Stato.MORTO] \
				and n.global_position.distance_to(g.global_position) < maxf(Giocatore.CALMO_NEMICI, Giocatore.CALMO_SVEGLI) + 40.0:
			n.remove_from_group("nemici")
			tolti.append(n)
	for i in 30:   # la posa si decide ogni quarto di secondo
		await _fotogrammi(1)
		if g.calmo:
			break
	await _fotogrammi(2)
	var calma: bool = g.calmo and g.sprite.animazione == "calmo" and g.sprite.ha("calmo")
	for n: Variant in tolti:
		if is_instance_valid(n):
			(n as Node).add_to_group("nemici")
	_verifica("npc vivi: accanto alla Velata la spada si abbassa (posa calmo), non resta puntata contro di lei", calma,
			"calmo %s animazione %s, nemici tolti %d" % [g.calmo, g.sprite.animazione, tolti.size()])
	var testa_schermo := v.frase_su_schermo() if _principale.has_method("schermo_da_mondo") else true
	_verifica("npc vivi: la frase della Velata sta sullo strato dell'interfaccia, non nel mondo", testa_schermo)
	_verifica("npc vivi: si gira verso chi arriva e lo saluta con una frase", verso_destra and verso_sinistra
			and v.saluti == saluti0 + 1 and (vt.get("saluti", []) as Array).has(saluto),
			"destra %s sinistra %s saluti %d scritta «%s»" % [verso_destra, verso_sinistra, v.saluti - saluti0, saluto])
	g.position = npc.global_position + Vector2(60, -4)
	g.velocity = Vector2.ZERO
	# 4. Restando vicino, una frase d'ambiente entro una finestra di tempo (prima frase fra 4 e 8 s).
	var frasi0 := v.frasi_dette
	var attesa := 0
	while v.frasi_dette == frasi0 and attesa < 60 * 12:
		await _fotogrammi(10)
		attesa += 10
	await _fotogrammi(20)   # la scritta compare in un quarto di secondo
	var comuni: Array = vt.get("comuni", [])
	_verifica("npc vivi: vicino dice una frase d'ambiente breve, presto ma non subito",
			v.frasi_dette > frasi0 and attesa >= 60 * 3 and comuni.has(v.testo_visibile()) and v.testo_visibile().length() <= 45,
			"dopo %.1f s: «%s»" % [attesa / 60.0, v.testo_visibile()])
	# 5. Chi arriva armato e ferito: passo indietro, niente saluto.
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	v._ultimo_saluto = -1000.0
	saluti0 = v.saluti
	var passi0 := v.passi_indietro
	g.vita = 1
	npc.position.x = v.casa.x   # dopo la routine può essere a uno dei suoi posti
	var x0 := npc.position.x
	var libero := v._pavimento(x0 - Npc.Vita.PASSO_INDIETRO)
	g.position = npc.global_position + Vector2(50, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(40)
	var spostata := npc.position.x - x0
	_verifica("npc vivi: davanti a chi è armato e ferito fa un passo indietro", g.famiglia_arma() != "mani_nude"
			and v.passi_indietro == passi0 + 1 and v.saluti == saluti0 and (spostata <= -10.0 if libero else absf(spostata) > 2.0),
			"arma %s, spostata %.1f px (spazio dietro %s)" % [g.famiglia_arma(), spostata, libero])
	# 6. Tradita: fredda (niente saluto, si scosta) e frasi fredde.
	g.vita = g.vita_massima()
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	npc.position.x = v.casa.x
	Npc.quaderno()["tradito"] = true
	v._ultimo_saluto = -1000.0
	saluti0 = v.saluti
	passi0 = v.passi_indietro
	g.position = npc.global_position + Vector2(50, -4)
	g.velocity = Vector2.ZERO
	await _fotogrammi(30)
	v._t_frase = 0.0
	await _fotogrammi(20)
	await _scatta("npc_vivi_fredda")
	_verifica("npc vivi: tradita non saluta, si scosta e parla fredda", v.saluti == saluti0 and v.passi_indietro == passi0 + 1
			and (vt.get("fredde", []) as Array).has(v.testo_visibile()), "saluti %d passi %d «%s»" % [v.saluti - saluti0,
			v.passi_indietro - passi0, v.testo_visibile()])
	g.position = lontano
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	npc.position.x = v.casa.x
	# 7. Ospite del rifugio: chi sta male resta seduto e chino; chi sta bene no.
	var o := Ospite.new()
	o.id = "cantore"
	o.nel_rifugio = true
	o.position = npc.position + Vector2(0, 0)
	_principale.stanza.add_child(o)
	await _fotogrammi(5)
	var medie := []
	for umore: int in [80, 10]:
		Ospiti.stato("cantore")["umore"] = umore
		o.vita.stato = "attesa"
		o.vita._t_stato = 100.0
		await _fotogrammi(60)
		medie.append([o.sprite.animazione, o.sprite.fotogramma, absf(o.sprite.rotation)])
	_verifica("npc vivi: l'ospite triste resta seduto e chino", medie[1][1] < medie[0][1] and medie[1][2] > medie[0][2] + 0.05,
			"contento %s, triste %s" % [medie[0], medie[1]])
	o.queue_free()
	# 8. Il viandante ferito (una sola posa nel foglio): respira e si stringe la ferita.
	var w := Viandante.new()
	w.position = npc.position
	_principale.stanza.add_child(w)
	await _fotogrammi(5)
	var rot := []
	for i in 120:
		await _fotogrammi(1)
		rot.append(w.sprite.rotation)
	_verifica("npc vivi: il viandante ferito non è una statua", (rot.max() as float) - (rot.min() as float) > 0.03,
			"oscillazione %.3f rad" % [(rot.max() as float) - (rot.min() as float)])
	w.queue_free()
	Memoria.quaderni[Npc.ID] = quaderno_vero
	Crescita.ripristina_stato(crescita_vera)
	g.vita = vita_vera
	await _fotogrammi(2)


func _prova_scritte_brevi(_g_: Giocatore) -> void:
	# Riga 52 (issue #25): le scritte a comparsa sui nemici sono una riga breve; i dettagli si leggono nel bestiario.
	var rec := {"id": "prova52", "nome": "Ossa", "titolo": "lo Sfregiato", "tipo": "scheletro", "esito": "sconfitta",
			"incontri": 0, "lezione": "aspetta", "arma_nemica": "spada", "capacita": ["parata", "combo"], "potere": 2,
			"vittorie": 1, "sconfitte": 1}
	Memoria.nemesi.append(rec)
	var testo := Memoria.incontro(rec)
	var bestiario: String = _principale.menu.call("testo_bestiario")
	Memoria.nemesi.erase(rec)
	_verifica("scritte: l'incontro con una nemesi è una riga breve (nome, frase, cosa ha imparato in poche parole)",
			not testo.contains("\n") and testo.length() <= 90 and testo.contains("colpisce due volte"), "%d: %s" % [testo.length(), testo])
	_verifica("scritte: i dettagli della nemesi restano nel bestiario", bestiario.contains("Ha imparato a parare")
			and bestiario.contains("difende meglio da: spada"), bestiario.right(200))
	var piu_lunga := 0
	for tipo: String in Memoria.FRASI["vittoria"]:
		for esito: String in ["vittoria", "sconfitta"]:
			for f: String in Memoria.FRASI[esito].get(tipo, []):
				piu_lunga = maxi(piu_lunga, f.length())
	_verifica("scritte: le frasi delle nemesi sono corte (al massimo 36 lettere)", piu_lunga <= 36, str(piu_lunga))
	# Il caso peggiore: il nome più lungo, il titolo più lungo, la frase più lunga e l'"imparato" più lungo in una riga.
	var nome_max := 0
	for a: String in Memoria.NOMI_A:
		for b: String in Memoria.NOMI_B:
			nome_max = maxi(nome_max, ("%s %s" % [a, b]).length())
	var titolo_max := 0
	for t: String in Memoria.TITOLI_VINCITORE + Memoria.TITOLI_VINTO:
		titolo_max = maxi(titolo_max, t.length())
	var imparato_max := 0
	for v: String in Memoria.IMPARATO_BREVE.values():
		imparato_max = maxi(imparato_max, v.length())
	var peggiore := nome_max + 3 + piu_lunga + 4 + imparato_max
	_verifica("scritte: anche col nome più lungo la scritta della nemesi resta corta (al massimo 85 lettere)", peggiore <= 85, str(peggiore))
	var sussurri: Array = Dialogo.testi().get("sussurri", [])
	_verifica("scritte: a ogni sogno nuovo un sussurro diverso del Dormiente (più storia)", sussurri.size() >= 30
			and sussurri.all(func(x: String) -> bool: return x.length() <= 70), str(sussurri.size()))


func _prova_crescita(g: Giocatore) -> void:
	# Riga 28 (fase 7.1): l'essenza fa salire di livello e i punti cambiano le statistiche; morendo l'essenza non spesa resta
	# lì; ritrovata si riprende, oppure si libera il fantasma, che chiamato combatte e poi svanisce. La crescita di chi gioca
	# si rimette com'era alla fine.
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var l0 := Crescita.livello
	Crescita.raccogli_essenza(Crescita.costo_livello() + 3)
	var salito := Crescita.livello == l0 + 1 and Crescita.punti == 1 and Crescita.essenza == 3
	var v0 := Crescita.moltiplicatore_velocita()
	Crescita.assegna("agilita")
	var piu_veloce := Crescita.moltiplicatore_velocita() > v0 and Crescita.punti == 0
	# Revisione 62 (10 C-17): anche vita e mente, misurate su chi gioca (vita massima, costo della magia).
	var vita_max0 := g.vita_massima()
	var magia0 := g.costo_magia()
	Crescita.punti = 3
	Crescita.assegna("vita")
	Crescita.assegna("vita")
	Crescita.assegna("mente")
	var vita_su := g.vita_massima() == vita_max0 + 1
	var magia_giu := g.costo_magia() < magia0
	Crescita.punti = 0
	_verifica("crescita: due punti di vita danno un cuore in più, la mente fa costare meno la magia", vita_su and magia_giu,
			"vita massima %d -> %d, magia %.2f -> %.2f" % [vita_max0, g.vita_massima(), magia0, g.costo_magia()])
	# Morte: l'essenza resta dove si è morti, poi la si riprende.
	Crescita.morte(Vector2(500, Stanza.PAVIMENTO), 1, true)
	var resto_ok := int(Crescita.resto.get("quante", 0)) == 3 and Crescita.essenza == 0 and Crescita.morti_passate.size() == 1
	Crescita.riprendi_resto()
	var ripresa := Crescita.essenza == 3 and Crescita.resto.is_empty()
	# Libera il fantasma e chiamalo contro un nemico.
	Crescita.essenza = 40
	Crescita.morte(Vector2(500, Stanza.PAVIMENTO), 1, true)
	Crescita.libera_fantasma()
	var tenuto := Crescita.fantasma == 40
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var bersaglio := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(3)
	var vita0 := bersaglio.vita
	var chiamato := g.chiama_fantasma()
	var fantasma: Node = null
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if fantasma == null:
			fantasma = get_tree().get_first_node_in_group("fantasmi")
			if fantasma != null:
				var resto_foto := RestoEssenza.new()   # solo per la foto: la sagoma dell'essenza persa accanto
				resto_foto.quante = 5
				resto_foto.position = g.global_position + Vector2(-60, 0)
				_principale.stanza.add_child(resto_foto)
				var scheggia := Raccoglibile.new()
				scheggia.cosa = "essenza"
				scheggia.quante = 0
				scheggia.position = g.global_position + Vector2(-100, -2)
				_principale.stanza.add_child(scheggia)
				await _fotogrammi(20)
				await _scatta("fantasma")
				resto_foto.queue_free()
				scheggia.queue_free()
		if not is_instance_valid(bersaglio) or bersaglio.vita < vita0:
			break
	var colpisce := not is_instance_valid(bersaglio) or bersaglio.vita < vita0
	if is_instance_valid(bersaglio):
		bersaglio.queue_free()
	for f: Node in get_tree().get_nodes_in_group("fantasmi"):
		f.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("crescita: l'essenza fa salire di livello, i punti contano, morendo resta lì, si riprende o diventa un fantasma che combatte",
			salito and piu_veloce and resto_ok and ripresa and tenuto and chiamato and fantasma != null and colpisce,
			"salito %s, più veloce %s, resto %s, ripresa %s, tenuto %s, chiamato %s, colpisce %s" % [salito, piu_veloce, resto_ok, ripresa,
			tenuto, chiamato, colpisce])


func _prova_abilita(g: Giocatore) -> void:
	# Riga 29 (fase 7.2): le abilità si sbloccano in ordine nel ramo e costano un punto; i rami si mescolano; l'arma si
	# evolve con l'uso (colpo finale, poi carica più rapida).
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	Crescita.punti = 3
	var fuori_ordine := not Crescita.sblocca("furia")           # prima va "portata"
	var primo := Crescita.sblocca("portata")
	var altro_ramo := Crescita.sblocca("faretra")
	var faretra := g.munizioni_massime("frecce") == int(Giocatore.MUNIZIONI_MASSIME["frecce"]) + 3
	var punti_ok := Crescita.punti == 1
	var colpi0 := (Armi.attuali()["colpi"] as Array).size()
	var fam := String(Armi.attuali()["famiglia"])
	var carica0 := Armi.tempo_carica(fam)
	Crescita.usi_armi[fam] = Crescita.EVOLUZIONE[0] - 1
	var nuova := Crescita.registra_uso(fam, true)
	var colpi1 := (Armi.attuali()["colpi"] as Array).size()
	Crescita.usi_armi[fam] = Crescita.EVOLUZIONE[1]
	var carica1 := Armi.tempo_carica(fam)
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("abilità: si sbloccano in ordine pagando un punto, i rami si mescolano, l'arma si evolve con l'uso",
			fuori_ordine and primo and altro_ramo and faretra and punti_ok and nuova == 1 and colpi1 == colpi0 + 1 and carica1 < carica0,
			"fuori ordine rifiutata %s, portata %s, faretra %s/%s, punti %s, evoluta %d, colpi %d -> %d, carica %.2f -> %.2f" % [
			fuori_ordine, primo, altro_ramo, faretra, punti_ok, nuova, colpi0, colpi1, carica0, carica1])


func _prova_abilita_effetti(g: Giocatore) -> void:
	# Controllo da capo (riga 29): ogni abilità si misura nel gioco (con e senza), non leggendo la tabella.
	var vera := Crescita.stato()
	var aspetto_prima := Equipaggiamento.stato()   # le frecce mettono l'arco in mano: alla fine si rimette tutto com'era
	var arma_prima: String = g.arma_distanza
	var esiti := {}
	# Rotolata lunga: più strada nella stessa rotolata.
	var strade := []
	for con in [false, true]:
		Crescita.abilita = ["rotolata_lunga"] if con else []
		# Prova completa della 0.1.130: a x 600 la rotolata finiva contro qualcosa lasciato dalle prove prima (57 contro 59
		# px): si rotola dove il pavimento è libero e verso il centro della sala.
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.set("_t_pausa_rotolata", 0.0)
		await _tocca("rotola")
		var v_max := 0.0
		for i in 20:
			await _fotogrammi(1)
			if g.stato == Giocatore.Stato.ROTOLATA:
				v_max = maxf(v_max, absf(g.velocity.x))
		strade.append(v_max)   # la spinta della rotolata (la strada fatta dipende da cosa c'è davanti)
	esiti["rotolata_lunga"] = strade[1] > strade[0] * 1.08
	# Scatto rapido: dopo la schivata si è pronti prima.
	var pause := []
	for con in [false, true]:
		Crescita.abilita = ["scatto_rapido"] if con else []
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.set("_t_pausa_schivata", 0.0)
		await _tocca("schiva")
		var f := 0
		for i in 120:
			await _fotogrammi(1)
			f += 1
			if g.stato == Giocatore.Stato.NORMALE and float(g.get("_t_pausa_schivata")) <= 0.0:
				break
		pause.append(f)
	esiti["scatto_rapido"] = pause[1] < pause[0]
	# Riserva: in un secondo torna più magia.
	var ricarica := []
	for con in [false, true]:
		Crescita.abilita = ["riserva"] if con else []
		g.energia = 0.0
		await _fotogrammi(30)
		ricarica.append(g.energia)
	esiti["riserva"] = ricarica[1] > ricarica[0] * 1.15
	# Sfera veloce: la magia vola più in fretta. Mira ferma: l'arco si carica prima.
	var velocita := []
	g.arma_distanza = "magia"
	for con in [false, true]:
		Crescita.abilita = ["sfera_veloce"] if con else []
		g.energia = Giocatore.ENERGIA_MASSIMA
		var prima_tiri: Array = get_tree().get_nodes_in_group("tiri_eroe")
		g.call("_spara")
		await _fotogrammi(2)
		var v := 0.0
		# revisione 62 (10 C-12): conta solo la sfera nuova (prima: contati dopo il queue_free, sempre vero; e i tiri vecchi
		# che spariscono intanto non devono nasconderla)
		var partito := false
		for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
			if not prima_tiri.has(t):
				partito = true
				v = maxf(v, (t as Proiettile).velocita.length())
			t.queue_free()
		velocita.append(v if partito else 0.0)
	esiti["sfera_veloce"] = velocita[1] > velocita[0] * 1.2
	g.arma_distanza = "frecce"
	var dati: Dictionary = Giocatore.ARMI_DISTANZA["frecce"]
	Crescita.abilita = []
	var carica0: float = g.call("_carica_arma", dati)
	Crescita.abilita = ["mira_ferma"]
	var carica1: float = g.call("_carica_arma", dati)
	esiti["mira_ferma"] = carica1 < carica0
	Equipaggiamento.ripristina_stato(aspetto_prima)
	Crescita.ripristina_stato(vera)
	var mancati: Array = esiti.keys().filter(func(k: String) -> bool: return not esiti[k])
	_verifica("abilità: rotolata lunga, scatto rapido, riserva, sfera veloce e mira ferma si sentono davvero nel gioco",
			mancati.is_empty(), "mancano %s (strade %s, pause %s, ricarica %s, velocità %s)" % [mancati, strade, pause, ricarica, velocita])


func _prova_oggetti(g: Giocatore) -> void:
	# Riga 30a (fase 7.3): all'inizio si ha poco; i forzieri danno armi e armature nuove (restano); le armature hanno
	# effetti (una corazza toglie il 20% dei danni e rallenta); la reliquia cambia le regole fino al sogno nuovo; il patto
	# toglie un cuore e dà +1 da vicino.
	var vera := Crescita.stato()
	var aspetto := Equipaggiamento.stato()
	Crescita.ripristina_stato({})
	var base := Crescita.sbloccato("spada_viandante") and not Crescita.sbloccato("spadone")
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var trovato := Crescita.trova_oggetto(caso)
	# Controllo da capo (riga 30): in tasca finché non arriva a un altare; morendo prima si perde.
	var in_tasca := trovato != "" and not Crescita.sbloccato(trovato) and Crescita.in_tasca.has(trovato)
	Rifugio.deposita()
	var resta := trovato != "" and Crescita.sbloccato(trovato) and Crescita.in_tasca.is_empty()
	var perso_trovato := Crescita.trova_oggetto(caso)
	Rifugio.perdi_zaino()
	var perso := perso_trovato != "" and not Crescita.sbloccato(perso_trovato) and Crescita.in_tasca.is_empty()
	_verifica("oggetti: il trovato resta in tasca, si salva a un altare e si perde morendo prima (riga 30)", in_tasca and resta and perso,
			"in tasca %s, resta %s, perso %s" % [in_tasca, resta, perso])
	Equipaggiamento.effetti_in_prova = true
	Equipaggiamento.indossa("busto", "corazza_cavaliere")
	var rid := Equipaggiamento.effetto("riduzione")
	var lento := g.moltiplicatore_velocita() < 1.0
	g.vita = g.vita_massima()
	g.set("_resto_danni", 0.0)
	var tolti := 0
	for i in 10:
		var v := g.vita
		g.set("_t_protetto", 0.0)
		g.subisci(1, g.global_position + Vector2(20, 0), 0.0, null)
		tolti += v - g.vita
		g.vita = g.vita_massima()
	Equipaggiamento.effetti_in_prova = false
	Equipaggiamento.ripristina_stato(aspetto)
	Crescita.nuova_reliquia(caso)
	var con_reliquia := Crescita.reliquia != ""
	var v0 := g.vita_massima()
	var altare: Node = _principale.stanza.aggiungi_altare(g.global_position + Vector2(30, 0))
	await _fotogrammi(20)
	await _scatta("altare")
	altare.interagisci(g)
	var patto: bool = g.vita_massima() == v0 - 1 and Crescita.patti_sogno == 1 and not altare.puo_interagire()
	Crescita.nuovo_sogno()
	var sciolti := Crescita.reliquia == "" and Crescita.patti_sogno == 0 and g.vita_massima() == v0
	altare.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("oggetti: si trovano e restano, la corazza toglie il 20% dei danni e rallenta, reliquia e patto durano un sogno",
			base and resta and is_equal_approx(rid, 0.2) and lento and tolti == 8 and con_reliquia and patto and sciolti,
			"base %s, trovato %s, riduzione %.2f, lento %s, 10 colpi tolgono %d, reliquia %s, patto %s, sciolti %s" % [base, trovato, rid,
			lento, tolti, con_reliquia, patto, sciolti])


func _prova_segreti(g: Giocatore) -> void:
	# Riga 33 (fase 8.2): il frammento di sigillo accende la sua porta; la mappa si disegna esplorando; una sfida a tempo
	# fallisce se il tempo finisce e premia se vinta; nella sfida con l'arco la spada non ferisce.
	var st: Stanza = _principale.stanza
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var porta := Segreto.new()
	porta.tipo = "porta"
	porta.position = g.global_position + Vector2(200, 0)
	porta.sigilli_richiesti = ["sigillo_cripta"]   # riga 38: la porta della cripta ne vuole tre; qui se ne prova uno
	st.add_child(porta)
	var fr := Segreto.new()
	fr.tipo = "frammento"
	fr.position = g.global_position + Vector2(40, 0)
	st.add_child(fr)
	await _fotogrammi(2)
	var spenta := not porta.accesa()
	fr.interagisci(g)
	await _fotogrammi(2)
	var accesa := porta.accesa() and Crescita.sigilli.has("sigillo_cripta")
	porta.queue_free()
	var nuova := Crescita.esplora(Vector2(5000, 5000))
	var gia := not Crescita.esplora(Vector2(5010, 5010))
	var vista := Crescita.vista(Vector2(5100, 5000))
	# Sfida a tempo persa.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var a := st.aggiungi_arena({"rett": Rect2(200, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[180.0, float(Stanza.PAVIMENTO), 60.0]],
			"ondate": [[["scheletro", 520.0, float(Stanza.PAVIMENTO)]]], "evocati": true, "su_richiesta": true, "regola": "tempo", "tempo": 1.0})
	var lapide := Segreto.new()
	lapide.tipo = "lapide"
	lapide.arena = a
	lapide.position = g.global_position + Vector2(20, 0)
	st.add_child(lapide)
	await _fotogrammi(10)
	var aspetta := a.stato == "attesa"
	lapide.interagisci(g)
	for i in 160:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato == "finita":
			break
	var persa := a.esito == "fallita" and not a.porte_chiuse()
	# Sfida con l'arco vinta: la spada non ferisce, le frecce sì; vinta dà un forziere d'oro.
	var b := st.aggiungi_arena({"rett": Rect2(200, Stanza.PAVIMENTO - 200, 400, 200), "porte": [], "ondate": [[["scheletro", 520.0,
			float(Stanza.PAVIMENTO)]]], "evocati": true, "su_richiesta": true, "regola": "arco"})
	await _fotogrammi(5)
	b.comincia()
	await _fotogrammi(5)
	var bersaglio: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("solo_arco"):
			bersaglio = n
	var spada_no := bersaglio != null and not bersaglio.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	if bersaglio != null:
		bersaglio.subisci(99, g.global_position, 0.0, "tiro", {"munizione": "frecce"})
	var forzieri0 := st.meccanismi.size()
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if b.stato == "finita":
			break
	var vinta := b.esito == "vinta" and st.meccanismi.size() > forzieri0
	for nodo: Node in [a, b, lapide]:
		nodo.queue_free()
	for p: Node in get_tree().get_nodes_in_group("porte"):
		if String(p.get("nome")).begins_with("arena_"):
			p.queue_free()
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("segreti: il frammento accende la porta del sigillo, la mappa si disegna, la sfida persa riapre le porte, quella vinta premia",
			spenta and accesa and nuova and gia and vista and aspetta and persa and spada_no and vinta,
			"porta %s->%s, mappa %s/%s/%s, attesa %s, persa %s, spada respinta %s, vinta %s" % [spenta, accesa, nuova, gia, vista, aspetta,
			persa, spada_no, vinta])
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_sogno() -> void:
	# Riga 34 (fase 8.3): il meteo cambia coi sogni (nelle prove sereno), il Dormiente si agita col tempo, le statistiche di
	# fine sogno dicono chi ti ha preso, il diario resta.
	# Revisione 62 (10 C-06): il meteo si prende da Sogno.comincia fuori dalle prove (prima la prova copiava la formula e
	# non chiamava mai il gioco), per 40 sogni: almeno 4 meteo diversi, tutti fra quelli del gioco, e uguali a meteo_del_sogno.
	var sereno_in_prova := Sogno.meteo == "sereno"
	var meteo := {}
	var dentro := true
	Dispositivo.in_prova = false
	var bot_prima := Dispositivo.bot_attivo
	Dispositivo.bot_attivo = false
	for n in range(1, 41):
		Sogno.comincia(n)
		meteo[Sogno.meteo] = true
		dentro = dentro and Sogno.METEO.has(Sogno.meteo) and Sogno.meteo == Sogno.meteo_del_sogno(n)
	Dispositivo.bot_attivo = bot_prima
	Dispositivo.in_prova = true
	Sogno.comincia(_principale.sogno)
	sereno_in_prova = sereno_in_prova and Sogno.meteo == "sereno"
	var vari := meteo.size() >= 4 and dentro
	var ag := Sogno.agitazione(0.0) == 0 and Sogno.agitazione(Sogno.MINUTI_PER_AGITAZIONE * 60.0 + 1.0) == 1 \
			and Sogno.agitazione(9999.0) == 3
	var testo := Sogno.riassunto("il Sepolto")
	# Foto: la pioggia di sangue (solo per guardarla; poi di nuovo sereno).
	var luci_prima := {}
	for cm: Node in _principale.stanza.get_children():
		if cm is CanvasModulate:
			luci_prima[cm] = (cm as CanvasModulate).color
	Sogno.meteo = "sangue"
	_principale.stanza.call("_meteo")
	await _fotogrammi(60)
	await _scatta("meteo_sangue")
	var pioggia: Node = _principale.stanza.giocatore.camera.get_node_or_null("Pioggia")
	if pioggia != null:
		pioggia.queue_free()
	for cm: CanvasModulate in luci_prima:
		cm.color = luci_prima[cm]
	Sogno.meteo = "sereno"
	# Revisione 62 (10 C-06): il diario si scrive con Crescita.scrivi_diario (fuori dalla prova) e si rilegge dal file.
	var vera := Crescita.stato()
	Crescita.ripristina_stato({})
	Dispositivo.in_prova = false
	Crescita.scrivi_diario("Prova del diario.")
	Dispositivo.in_prova = true
	Crescita.ripristina_stato({}, false)   # in memoria vuoto: quello che conta è il file
	Crescita._caricata = false
	Crescita.carica()
	var resta: bool = Crescita.diario.size() == 1 and String(Crescita.diario[0]).contains("Prova del diario.")
	Crescita.ripristina_stato(vera)
	Crescita.salva()
	_verifica("sogno: meteo diversi fra i sogni (sereno nelle prove), il Dormiente si agita col tempo, le statistiche e il diario",
			vari and sereno_in_prova and ag and testo.contains("Caduto per mano di: il Sepolto") and resta, "meteo %s, testo %s" % [meteo.keys(), testo])
	# Revisione 62 (01 C-09): l'orologio del sogno non conta la pausa e non riparte con una stanza nuova dello stesso sogno.
	Sogno.comincia(_principale.sogno)
	await _fotogrammi(60)
	var giocato := Sogno.secondi()
	get_tree().paused = true
	await get_tree().create_timer(1.5, true).timeout
	get_tree().paused = false
	var in_pausa := Sogno.secondi() - giocato
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	var dopo_la_stanza := Sogno.secondi()
	_verifica("sogno: l'orologio conta solo il tempo giocato e non riparte con una stanza nuova dello stesso sogno",
			giocato > 0.7 and in_pausa < 0.2 and dopo_la_stanza >= giocato, "giocato %.2f, in pausa +%.2f, dopo la stanza %.2f" % [
			giocato, in_pausa, dopo_la_stanza])


func _prova_dialoghi(g: Giocatore) -> void:
	# Riga 35: testi della storia, riquadro dei dialoghi (testo che scorre, pausa, tocchi), introduzione, incisioni.
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	_verifica("dialoghi: il riquadro esiste", d != null)
	if d == null:
		return
	var pagine := Dialogo.pagine_introduzione()
	var righe := Dialogo.dialogo("primo_risveglio")
	var complete := righe.size() >= 2
	for r: Variant in righe:
		complete = complete and r is Dictionary and String(r.get("chi", "")) != "" and String(r.get("testo", "")) != "" \
				and Suoni.ha_suono(String(r.get("verso", "")))
	var nomina := " ".join(pagine).contains("Dormiente") and " ".join(pagine).contains("Non Narrato")
	_verifica("dialoghi: introduzione (almeno 5 pagine, nomina il Dormiente e il Non Narrato) e primo risveglio con chi, testo e verso",
			pagine.size() >= 5 and nomina and complete and Suoni.ha_suono("pagina") and Suoni.ha_suono("verso_incisione"),
			"pagine %d, righe %d" % [pagine.size(), righe.size()])
	g.position = Vector2(400, 400)
	await _fotogrammi(10)
	# Col bot e nelle prove le righe vanno da sole, senza fermare il gioco.
	var prima := d.righe_mostrate
	d.mostra(righe)
	await _fotogrammi(2)
	var non_ferma := d.in_corso() and not get_tree().paused
	var attesa := 0
	while d.in_corso() and attesa < 900:
		await _fotogrammi(1)
		attesa += 1
	_verifica("dialoghi: nelle prove le righe vanno avanti da sole senza fermare il gioco",
			non_ferma and not d.in_corso() and d.righe_mostrate - prima == righe.size(), "fotogrammi %d" % attesa)
	# Con chi gioca: gioco fermo, il testo scorre, un tocco finisce la riga, il secondo passa alla prossima.
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	d.forza_attesa = true
	d.mostra([{"chi": "Voce sotto la pietra", "testo": "Le ossa di questa cripta ricordano chi le ha battute.", "verso": "verso_voce"},
			Dialogo.riga_incisione("Chi scende senza luce torna senza nome.")])
	await _fotogrammi(6)
	var fermo := get_tree().paused and d.pause_messe > 0
	var parziale := d.testo_visibile().length()
	var scorre := parziale > 0 and not d.riga_completa()
	await _scatta("dialogo")
	d.avanza()
	var completa := d.riga_completa() and d.testo_visibile() == "Le ossa di questa cripta ricordano chi le ha battute."
	await _fotogrammi(4)
	var ancora: bool = d.riga_attuale().get("chi", "") == "Voce sotto la pietra"
	d.avanza()
	await _fotogrammi(2)
	var incisione := String(d.riga_attuale().get("chi", "")) == "Incisione"
	Impostazioni.scrivi("gioco/velocita_testo", 3.0)
	await _fotogrammi(2)
	var istantanea := d.riga_completa()
	d.avanza()
	await _fotogrammi(3)
	var ripreso := not d.in_corso() and not get_tree().paused
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	_verifica("dialoghi: gioco fermo, testo che scorre, primo tocco = riga intera, secondo = prossima, velocità massima = subito, poi il gioco riparte",
			fermo and scorre and completa and ancora and incisione and istantanea and ripreso,
			"fermo %s, scorre %s (%d), completa %s, ancora %s, incisione %s, istantanea %s, ripreso %s" % [fermo, scorre, parziale,
			completa, ancora, incisione, istantanea, ripreso])
	# Revisione 62 (grave 8): un tocco vero sullo schermo (che il motore manda anche come clic simulato) passa una riga sola.
	Impostazioni.scrivi("gioco/velocita_testo", 3.0)
	d.mostra([{"chi": "Uno", "testo": "Prima riga.", "verso": "verso_voce"}, {"chi": "Due", "testo": "Seconda riga.", "verso": "verso_voce"},
			{"chi": "Tre", "testo": "Terza riga.", "verso": "verso_voce"}])
	await _fotogrammi(6)
	var tocco := InputEventScreenTouch.new()
	tocco.index = 0
	tocco.position = Vector2(get_viewport().get_visible_rect().size) * 0.5
	tocco.pressed = true
	Input.parse_input_event(tocco)
	var clic := InputEventMouseButton.new()   # sul telefono il motore manda lo stesso tocco anche come clic simulato
	clic.device = InputEvent.DEVICE_ID_EMULATION
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.position = tocco.position
	clic.pressed = true
	Input.parse_input_event(clic)
	await _fotogrammi(2)
	var lasciato := tocco.duplicate() as InputEventScreenTouch
	lasciato.pressed = false
	Input.parse_input_event(lasciato)
	var clic_su := clic.duplicate() as InputEventMouseButton
	clic_su.pressed = false
	Input.parse_input_event(clic_su)
	await _fotogrammi(4)
	var dopo_un_tocco := String(d.riga_attuale().get("chi", ""))
	while d.in_corso():
		d.avanza()
		await _fotogrammi(2)
	Impostazioni.scrivi("gioco/velocita_testo", 1.0)
	_verifica("dialoghi: un tocco sullo schermo passa una riga sola (non due)", dopo_un_tocco == "Due", "dopo un tocco: %s" % dopo_un_tocco)
	# Introduzione: pagine sul nero, una dopo l'altra.
	d.forza_attesa = false
	var p0 := d.pagine_mostrate
	d.introduzione()
	await _fotogrammi(50)
	await _scatta("introduzione")
	attesa = 0
	while d.in_corso() and attesa < 1200:
		await _fotogrammi(1)
		attesa += 1
	_verifica("dialoghi: l'introduzione mostra tutte le pagine e poi si chiude", d.pagine_mostrate - p0 == pagine.size() and not d.in_corso(),
			"pagine %d di %d" % [d.pagine_mostrate - p0, pagine.size()])
	# Le lapidi con un indizio si leggono nel riquadro.
	var lapide := Segreto.new()
	lapide.tipo = "lapide"
	lapide.testo = "Prova."
	lapide.position = g.position
	g.get_parent().add_child(lapide)
	await _fotogrammi(2)
	var r0 := d.righe_mostrate
	lapide.interagisci(g)
	await _fotogrammi(2)
	var letta := d.righe_mostrate == r0 + 1 and String(d.riga_attuale().get("chi", "")) == "Incisione"
	while d.in_corso():
		await _fotogrammi(1)
	lapide.queue_free()
	_verifica("dialoghi: una lapide con un indizio si legge nel riquadro", letta)


func _prova_npc() -> void:
	# Riga 39: la Velata ricorda le visite (prezzi), vende, racconta delle nemesi, insegna una magia, dà una missione,
	# ricorda il tradimento e, salvata, aiuta contro il mid boss.
	var npc := get_tree().get_first_node_in_group("npc") as Npc
	_verifica("npc: la Velata è nella cripta", npc != null)
	if npc == null:
		return
	var memoria_vera := Memoria.stato()
	var crescita_vera := Crescita.stato()
	Memoria.quaderni.erase(Npc.ID)
	Crescita.ripristina_stato({})
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var g := _g()
	g.position = npc.global_position + Vector2(-30, -4)
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(20)
	await _scatta("velata")
	var p0 := Npc.prezzo(Npc.PREZZO_POZIONE)
	g.monete = 200
	d.prossime_scelte = [0]   # compra una pozione
	await npc.interagisci(g)
	var pagato := g.monete < 200 and g.monete >= 200 - p0 and g.effetti.has("salute")   # prezzo della prima visita (riga 42: in monete)
	for i in 5:
		d.prossime_scelte = [5]
		await npc.interagisci(g)
	var sconto := Npc.prezzo(Npc.PREZZO_POZIONE) < p0
	_verifica("npc: vende per monete e chi torna spesso paga meno", pagato and sconto and Npc.visite() == 6,
			"prezzo %d -> %d, visite %d" % [p0, Npc.prezzo(Npc.PREZZO_POZIONE), Npc.visite()])
	Memoria.nemesi = [{"id": "nprova", "tipo": "scheletro", "nome": "Osso Lento", "titolo": "il Paziente", "potere": 2, "vittorie": 3,
			"sconfitte": 0, "lezione": "aspetta che tu finisca di rotolare", "capacita": ["parata"]}]
	var voci := npc.voci()
	var info := npc.informazioni_nemesi()
	var magia := Crescita.prossima("mistico")
	d.prossime_scelte = [3]
	await npc.interagisci(g)
	var insegnata := not magia.is_empty() and Crescita.ha(String(magia[0]))
	_verifica("npc: voci sulle nemesi, informazioni sulla nemesi e una magia insegnata", voci.contains("Osso Lento")
			and info.contains("rotolare") and info.contains("parata") and insegnata, "%s | %s | magia %s" % [voci, info, insegnata])
	d.prossime_scelte = [4]   # accetta la missione
	await npc.interagisci(g)
	var accettata := String(Npc.quaderno().get("missione", "")) == "in_corso"
	Memoria.battuti_per_tipo["scheletro"] = int(Memoria.battuti_per_tipo.get("scheletro", 0)) + Npc.MISSIONE_SCHELETRI
	var essenza_prima := Crescita.essenza
	d.prossime_scelte = [5]
	await npc.interagisci(g)
	var compiuta := Npc.salvata() and Crescita.essenza == essenza_prima + 50
	# Revisione 62 (02 C-03): la missione compiuta è già sul disco (prima arrivava solo col prossimo nemico battuto).
	var su_disco := func(chiave: String) -> Variant:
		var cfg := ConfigFile.new()
		cfg.load(Salvataggio.file("memoria.cfg"))
		return ((cfg.get_value("memoria", "quaderni", {}) as Dictionary).get(Npc.ID, {}) as Dictionary).get(chiave, "")
	var missione_salvata := String(su_disco.call("missione")) == "compiuta"
	var st: Stanza = _principale.stanza
	g.position = Vector2(500, Stanza.PAVIMENTO)
	g.camera.reset_smoothing()
	await _fotogrammi(4)
	var boss := st.chiama_penitenza()
	var aiuti := Rapporto.contatore("aiuti_npc")
	await get_tree().create_timer(Stanza.AIUTO_VELATA + 0.5).timeout
	var aiutato := Rapporto.contatore("aiuti_npc") == aiuti + 1
	_verifica("npc: la missione si accetta e si compie, e la Velata salvata aiuta contro il mid boss", accettata and compiuta and aiutato,
			"accettata %s, compiuta %s, aiuto %s" % [accettata, compiuta, aiutato])
	if is_instance_valid(boss):
		boss.subisci(999, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(4)
	var prezzo_prima := Npc.prezzo(Npc.PREZZO_POZIONE)
	npc.subisci(1, g.global_position, 0.0)
	await _fotogrammi(4)
	while d.in_corso():
		await _fotogrammi(1)
	var tradita := Npc.tradita() and Npc.prezzo(Npc.PREZZO_POZIONE) == prezzo_prima * 2
	_verifica("npc: ricorda il tradimento (prezzi doppi)", tradita, "prezzo %d -> %d" % [prezzo_prima, Npc.prezzo(Npc.PREZZO_POZIONE)])
	var tradimento_salvato: bool = su_disco.call("tradito") is bool and su_disco.call("tradito")
	Npc.quaderno()["visite"] = 77
	Memoria.notification(NOTIFICATION_APPLICATION_PAUSED)   # il gioco va in secondo piano
	_verifica("npc: missione, tradimento e visite della Velata arrivano subito sul disco (anche andando in secondo piano)",
			missione_salvata and tradimento_salvato and int(su_disco.call("visite")) == 77, "missione %s tradimento %s visite %s" % [
			missione_salvata, tradimento_salvato, su_disco.call("visite")])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	Memoria.ripristina_stato(memoria_vera)
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_ospiti() -> void:
	# Riga 46b: le leggende da salvare nel sogno, ospiti del rifugio con bisogni e umore; contente danno un dono,
	# trascurate se ne vanno; l'epilogo di ognuna nel finale.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 20})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var trovati := {}
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		trovati[(o as Ospite).id] = o
	var nel_sogno := trovati.has("cantore") and trovati.has("lavandaia")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var cantore: Ospite = trovati.get("cantore")
	if cantore != null:
		_g().global_position = cantore.global_position + Vector2(-30, 0)
		await _fotogrammi(60)
		await _scatta("ospite_cantore")
		d.prossime_scelte = [0]
		await cantore.interagisci(_g())
	var lavandaia: Ospite = trovati.get("lavandaia")
	if lavandaia != null:
		_g().global_position = lavandaia.global_position + Vector2(-30, 0)
		await _fotogrammi(60)
		await _scatta("ospite_lavandaia")
		d.prossime_scelte = [2]   # "Resta qui": resta nel sogno
		await lavandaia.interagisci(_g())
	await _fotogrammi(60)
	var salvato := Ospiti.salvato("cantore") and not is_instance_valid(cantore) and Ospiti.da_incontrare("lavandaia") and is_instance_valid(lavandaia)
	_verifica("ospiti: nel sogno si parla con le leggende e si portano al rifugio (o si lasciano lì)", nel_sogno and salvato,
			"nel sogno %s, salvato %s" % [nel_sogno, salvato])
	# Rifugio: c'è, ha un bisogno, dandoglielo l'umore sale; contento, il dono.
	var caso := RandomNumberGenerator.new()
	caso.seed = 3
	Ospiti.nuovo_sogno(0, caso)
	var b := Ospiti.bisogno("cantore")
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var ospite: Ospite = null
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		if (o as Ospite).nel_rifugio:
			ospite = o
	await _scatta("ospite_rifugio")
	var g := _g()
	g.monete = 20
	Crescita.essenza = 20
	var u0 := int(Ospiti.stato("cantore")["umore"])
	d.prossime_scelte = [0]
	if ospite != null:
		await ospite.interagisci(g)
	var aiutato := b != "" and Ospiti.bisogno("cantore") == "" and int(Ospiti.stato("cantore")["umore"]) == u0 + Ospiti.AIUTO
	var dono := Ospiti.contento("cantore") and is_equal_approx(Ospiti.rallenta_agitazione(), 1.5) and Sogno.agitazione(Sogno.MINUTI_PER_AGITAZIONE * 60.0 * 1.2) == 0
	_verifica("ospiti: nel rifugio chiedono qualcosa; dandoglielo l'umore sale e, contenti, danno il loro dono",
			ospite != null and aiutato and dono, "ospite %s, bisogno %s, aiutato %s, dono %s" % [ospite != null, b, aiutato, dono])
	# Trascurato: a ogni sogno col bisogno lasciato lì e dopo i sogni agitati l'umore cala; a zero se ne va.
	var giri := 0
	while Ospiti.salvato("cantore") and giri < 20:
		Ospiti.nuovo_sogno(2, caso)
		giri += 1
	var andato := String(Ospiti.stato("cantore")["stato"]) == "andato" and giri > 3 and Crescita.momento_cupo
	Crescita.momento_cupo = false
	var pag := Finale.pagine("sogno")
	var epiloghi := Ospiti.epiloghi()
	var con_epiloghi := epiloghi.size() == 3 and pag.has(epiloghi[0]) and String(epiloghi[0]).contains("Cantore")
	_verifica("ospiti: trascurati se ne vanno per sempre; ognuno (e la Velata) ha il suo epilogo nel finale",
			andato and con_epiloghi, "andato %s dopo %d sogni, epiloghi %d" % [andato, giri, epiloghi.size()])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_scelte() -> void:
	# Riga 46c: scelte morali senza punti. Chi scappa si lascia andare o si finisce; il viandante si aiuta (lascia un
	# dono al rifugio), si ignora o si deruba (e i viandanti dopo hanno paura); la crudeltà cambia il risveglio, l'umore
	# degli ospiti e una pagina del finale.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	Memoria.quaderno("viandanti").clear()
	var g := _g()
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	# Chi scappa.
	var finito := _bersaglio_colpi("scheletro", 40.0)
	finito.set("_t_fuga", 1.0)
	finito.subisci(99, g.global_position, 0.0, "mischia", {})
	await _fotogrammi(5)
	var crudele := Crescita.crudelta == 1
	var lasciato := _bersaglio_colpi("scheletro", 80.0)
	lasciato.set("_t_fuga", 0.5)
	lasciato.call("_fuggi", g, 1.0)
	var pieta := Crescita.misericordia == 1
	for n: Nemico in [finito, lasciato]:
		if is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	_verifica("scelte: chi scappa ferito, finito è una crudeltà, lasciato andare una pietà", crudele and pieta,
			"crudelta %d, misericordia %d" % [Crescita.crudelta, Crescita.misericordia])
	# Il viandante aiutato.
	var v := Viandante.new()
	v.position = g.global_position + Vector2(30, 0)
	_principale.stanza.add_child(v)
	await _fotogrammi(5)
	await _scatta("viandante")
	g.fiasche = 2
	d.prossime_scelte = [0]
	await v.interagisci(g)
	var aiutato := g.fiasche == 1 and Crescita.dono_in_arrivo == Scelte.DONO_VIANDANTE and int(Scelte.quaderno_viandanti().get("aiutati", 0)) == 1
	# Il viandante derubato (due volte: poi i viandanti hanno paura).
	var monete0 := g.monete
	for i in 2:
		var v2 := Viandante.new()
		v2.position = g.global_position + Vector2(30, 0)
		_principale.stanza.add_child(v2)
		await _fotogrammi(2)
		d.prossime_scelte = [1]
		await v2.interagisci(g)
	var derubato := g.monete == monete0 + 2 * Scelte.MONETE_RUBATE and Crescita.crudelta == 5 and Scelte.viandanti_hanno_paura()
	var v3 := Viandante.new()
	v3.position = g.global_position + Vector2(30, 0)
	_principale.stanza.add_child(v3)
	await _fotogrammi(2)
	var scelte0 := d.scelte_fatte
	await v3.interagisci(g)
	var paura := d.scelte_fatte == scelte0 and Rapporto.contatore("viandanti_spaventati") >= 1
	_verifica("scelte: il viandante si aiuta con un sorso (dono in arrivo) o si deruba; i ladri li spaventano",
			aiutato and derubato and paura, "aiutato %s, derubato %s, paura %s" % [aiutato, derubato, paura])
	# Il segno: risveglio, finale, ospiti, dono al rifugio.
	var frase := Scelte.livello() == 2 and Scelte.frase_del_risveglio() != "" and Finale.pagine("sogno").has(Scelte.pagina_del_finale())
	Ospiti.salva_ospite("cantore")
	Scelte.crudele(1, "prova")
	var umore := int(Ospiti.stato("cantore")["umore"]) == Ospiti.UMORE_INIZIO + Scelte.UMORE_PER_CRUDELTA
	var mat0 := Crescita.materiali
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var dono := Crescita.materiali == mat0 + Scelte.DONO_VIANDANTE and Crescita.dono_in_arrivo == 0
	_verifica("scelte: la crudeltà cambia il risveglio, l'umore degli ospiti e il finale; il dono del viandante arriva al rifugio",
			frase and umore and dono, "frase %s, umore %s, dono %s" % [frase, umore, dono])
	Crescita.momento_cupo = false
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_racconto() -> void:
	# Riga 46d: i ricordi si trovano nel sogno e si rileggono al leggio; il diario racconta (e cambia con la crudeltà);
	# i momenti gravi si vedono a carboncino per qualche secondo.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var ricordi := get_tree().get_nodes_in_group("ricordi")
	var nella_stanza := Ricordo.tutti().filter(func(c: String) -> bool: return (Ricordo.dati(c).get("posto", []) as Array).size() == 2).size()
	var tutti := ricordi.size() == nella_stanza and ricordi.size() >= 3   # gli altri stanno nelle spedizioni (riga 47b)
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var r0 := d.righe_mostrate
	var primo: Ricordo = ricordi[0] if not ricordi.is_empty() else null
	var id_primo := primo.id if primo != null else ""
	if primo != null:
		_g().global_position = primo.global_position + Vector2(-24, 0)
		await _fotogrammi(60)
		await _scatta("ricordo")
		await primo.interagisci(_g())
	await _fotogrammi(50)
	var letto := d.righe_mostrate >= r0 + 3 and Crescita.ricordi.has(id_primo) and not is_instance_valid(primo)
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var leggio: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "leggio":
			leggio = p
	var r1 := d.righe_mostrate
	d.prossime_scelte = [1]
	if leggio != null:
		await leggio.interagisci(_g())
	var riletto := d.righe_mostrate >= r1 + 3
	_verifica("racconto: i ricordi si trovano nel sogno, si leggono e si rileggono al leggio del rifugio",
			tutti and letto and riletto, "tutti %s (%d), letto %s, riletto %s" % [tutti, ricordi.size(), letto, riletto])
	# Diario.
	var semplice := Crescita.voce_diario("Ho battuto un Sepolto.", 0) == "Ho battuto un Sepolto."
	Crescita.crudelta = 5
	var cupo := Crescita.voce_diario("Ho battuto un Sepolto.", 0).length() > "Ho battuto un Sepolto.".length() \
			and Crescita.voce_diario("Ho battuto un Sepolto.", 1) == "Ho battuto un Sepolto."
	_verifica("racconto: il diario cambia voce con la crudeltà (una pagina su tre)", semplice and cupo)
	# Carboncino.
	var mat0: Material = _principale._vista.material
	var fermo := get_tree().paused
	_principale.momento_cupo(2.4)
	await get_tree().create_timer(0.9).timeout
	await _scatta("carboncino")
	var valore: float = _principale.carboncino
	var acceso: bool = valore > 0.9 and float(_principale._materiale_vista.get_shader_parameter("carboncino")) > 0.9 \
			and (_principale._vista.material != null or DisplayServer.get_name() == "headless")
	await get_tree().create_timer(2.2).timeout
	var spento: bool = is_zero_approx(_principale.carboncino) and _principale._vista.material == mat0
	_verifica("racconto: un momento grave si vede a carboncino per qualche secondo, poi il mondo torna com'era",
			acceso and spento, "acceso %s (%s, in pausa %s), spento %s" % [acceso, valore, fermo, spento])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_schermate() -> void:
	# Riga 43: la pagina "Mappa e diario" del menu: mappa, inventario (con la reliquia), bestiario (con le nemesi e le loro
	# ferite), diario.
	var memoria_vera := Memoria.stato()
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"reliquia": "dente_lupo", "sigilli": ["penitenza"], "diario": ["Sogno 1. Una pagina di prova."]})
	Memoria.battuti_per_tipo = {"scheletro": 12, "mago": 3}
	Memoria.nemesi = [{"id": "nprova2", "tipo": "scheletro", "nome": "Osso Lento", "titolo": "il Paziente", "potere": 2, "vittorie": 2,
			"sconfitte": 1, "lezione": "", "capacita": [], "ferite": ["occhio"]}]
	var menu: Menu = _principale.menu
	menu.apri()
	menu.mostra_scheda("sogno")
	await _fotogrammi(10)
	await _scatta("mappa_e_diario")
	var inv := menu.testo_inventario()
	var best := menu.testo_bestiario()
	var ok := menu.pagina_visibile("sogno") and inv.contains("Dente di lupo") and inv.contains("Sigilli: 1") \
			and best.contains("Sepolto") and best.contains("battuti: 12") and best.contains("Osso Lento") and best.contains("occhio")
	menu.mostra_scheda("gioco")
	menu.chiudi()
	_verifica("schermate: la pagina Mappa e diario ha mappa, inventario, bestiario (nemesi e ferite) e diario", ok, inv + " | " + best)
	Memoria.ripristina_stato(memoria_vera)
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _fotogrammi(4)


func _prova_menu_pulito() -> void:
	# Riga 62d (issue #37): pausa con quattro voci, impostazioni senza voci tecniche, menu sviluppatore nascosto che si
	# apre con sette tocchi sulla versione o con le due levette, e si richiude solo da sé.
	var menu: Menu = _principale.menu
	var titolo: Titolo = _principale.titolo
	var svil_prima: bool = Impostazioni.leggi("gioco/sviluppatore")
	Impostazioni.scrivi("gioco/sviluppatore", false)
	menu.apri()
	await _fotogrammi(8)
	var voci_viste: Array = []
	for b: Button in (menu.get("_radice") as Node).find_children("*", "Button", true, false):
		if b.is_visible_in_tree():
			voci_viste.append(b.text)
	_verifica("menu pulito: in pausa solo Riprendi, Mappa e inventario, Impostazioni, Salva e torna al titolo",
			voci_viste == ["Riprendi", "Mappa e inventario", "Impostazioni", "Salva e torna al titolo"] and menu.vista == "radice",
			str(voci_viste))
	await _scatta("menu_pausa")
	# Mappa e inventario: quattro schede (mappa, crescita, inventario con l'equipaggiamento trovato, diario).
	(menu.voci["sogno"] as Button).pressed.emit()
	await _fotogrammi(16)
	await _scatta("menu_mappa")
	var schede_sogno: bool = menu.vista == "sogno" and menu.pagina_visibile("sogno")
	for nome: String in ["crescita", "inventario", "diario"]:
		(menu.get("_linguette_sogno")[nome] as Button).pressed.emit()
		await _fotogrammi(16)
		schede_sogno = schede_sogno and menu.pagina_visibile(nome) and menu.vista == "sogno"
		await _scatta("menu_" + nome)
	_verifica("menu pulito: Mappa e inventario in quattro schede (mappa, crescita, inventario, diario)", schede_sogno and menu.indietro())
	await _fotogrammi(2)
	# Le voci tecniche stanno nel pannello sviluppatore, le altre nella pagina della loro scheda.
	var tecniche := ["gioco/debug", "gioco/sviluppatore", "schermo/scala", "schermo/adatta", "schermo/modo", "schermo/vsync",
			"grafica/figure", "grafica/ombre_morbide", "grafica/atlante_ombre", "grafica/luci_doppie", "grafica/normali_figura",
			"grafica/toni", "grafica/primo_piano", "grafica/palette"]
	var fuori_posto: Array = []
	for chiave: String in Impostazioni.PREDEFINITE:
		var attesa := "strumenti" if chiave in tecniche else Impostazioni.scheda_di(chiave)
		if menu.pagina_del_controllo(chiave) != attesa:
			fuori_posto.append("%s in %s" % [chiave, menu.pagina_del_controllo(chiave)])
	_verifica("menu pulito: ogni impostazione nella sua scheda, quelle tecniche nel menu sviluppatore", fuori_posto.is_empty(), str(fuori_posto))
	(menu.voci["impostazioni"] as Button).pressed.emit()
	await _fotogrammi(6)
	var di_servizio: Array = []
	for nome: String in ["gioco", "schermo", "grafica", "audio", "accessibilita"]:
		menu.mostra_scheda(nome)
		await _fotogrammi(2)
		if nome != "gioco":
			await _fotogrammi(14)   # la pagina entra sfumando
			await _scatta("menu_impostazioni_" + nome)
		for b: BaseButton in menu.find_children("*", "BaseButton", true, false):
			var testo := String(b.get("text")) if b.get("text") != null else ""
			if b.is_visible_in_tree() and (testo.contains("bot") or testo.contains("rapporto") or testo.contains("debug") or testo == "Aspetto e mosse"):
				di_servizio.append(testo)
	menu.mostra_scheda("gioco")
	await _fotogrammi(16)
	await _scatta("menu_impostazioni_gioco")
	_verifica("menu pulito: nelle impostazioni niente bot, rapporti, debug né aspetto", di_servizio.is_empty(), str(di_servizio))
	menu.mostra_scheda("licenze")
	var dalle_licenze := menu.indietro() and menu.vista == "impostazioni" and menu.scheda == "gioco"
	var alla_pausa := menu.indietro() and menu.vista == "radice"
	_verifica("menu pulito: Indietro torna su di un livello (licenze, impostazioni, pausa)", dalle_licenze and alla_pausa and not menu.indietro())
	# Sette tocchi sulla versione: sei non bastano.
	menu.mostra_scheda("gioco")
	for i in 6:
		menu.tasto_versione.pressed.emit()
	var sei_chiuso: bool = not Impostazioni.leggi("gioco/sviluppatore")
	menu.tasto_versione.pressed.emit()
	var sette_aperto: bool = Impostazioni.leggi("gioco/sviluppatore")
	menu.indietro()
	await _fotogrammi(4)
	var voce_svil: Button = menu.voci["sviluppatore"]
	_verifica("menu sviluppatore: si apre con sette tocchi sulla versione (sei non bastano) e compare in pausa",
			sei_chiuso and sette_aperto and voce_svil.is_visible_in_tree() and (menu.get("_segno_svil") as Label).is_visible_in_tree())
	voce_svil.pressed.emit()
	await _fotogrammi(8)
	var anteprima := menu.get("_anteprima") as Control
	var dentro := menu.vista == "sviluppatore" and menu.pagina_visibile("strumenti") and anteprima.is_visible_in_tree() \
			and menu.testo_info("dispositivo").contains("Processore")
	await _scatta("menu_sviluppatore")
	menu.mostra_scheda("aspetto")
	await _fotogrammi(6)
	dentro = dentro and menu.pagina_visibile("aspetto") and menu.tasti_prova.size() >= 20
	await _scatta("menu_sviluppatore_aspetto")
	_verifica("menu sviluppatore: strumenti, dispositivo, aspetto e mosse con l'anteprima", dentro)
	# Ripristinare le impostazioni non lo richiude; spegnere l'interruttore sì, e si torna alla pausa.
	Impostazioni.ripristina()
	var resta: bool = Impostazioni.leggi("gioco/sviluppatore")
	menu.mostra_scheda("strumenti")
	menu.scegli("gioco/sviluppatore", false)
	await _fotogrammi(4)
	_verifica("menu sviluppatore: resta aperto finché non lo si richiude da lì, poi si torna alla pausa",
			resta and not Impostazioni.leggi("gioco/sviluppatore") and menu.vista == "radice" and not voce_svil.is_visible_in_tree())
	menu.chiudi()
	# Col controller: le due levette insieme (azioni "ancora" e "fantasma").
	Input.action_press("fantasma")
	var ev := InputEventAction.new()
	ev.action = &"ancora"
	ev.pressed = true
	var da_controller := Menu.combinazione_segreta(ev) and bool(Impostazioni.leggi("gioco/sviluppatore"))
	Input.action_release("fantasma")
	var ev_sola := InputEventAction.new()
	ev_sola.action = &"ancora"
	ev_sola.pressed = true
	Impostazioni.scrivi("gioco/sviluppatore", false)
	var una_sola := not Menu.combinazione_segreta(ev_sola) and not bool(Impostazioni.leggi("gioco/sviluppatore"))
	_verifica("menu sviluppatore: col controller si apre con le due levette insieme (una sola no)", da_controller and una_sola)
	# Schermata iniziale: Continua, Nuovo sogno, Impostazioni (Esci sul computer); bot e sviluppatore solo se aperto.
	# Come Principale.mostra_titolo (senza mettere in pausa né lasciare la stanza): niente HUD e il velo della penombra.
	var hud_visibile: bool = _principale.hud.visible
	var velo := _principale.get("_velo") as ColorRect
	var velo_prima := velo.color.a
	_principale.hud.visible = false
	velo.color.a = 0.45
	titolo.mostra()
	await _fotogrammi(60)   # la colonna entra sfumando in 0,8 s
	var nascosti: bool = not (titolo.tasti["bot"] as Button).visible and not (titolo.tasti["sviluppatore"] as Button).visible
	await _scatta("titolo_pulito")
	_principale.hud.visible = hud_visibile
	velo.color.a = velo_prima
	Impostazioni.scrivi("gioco/sviluppatore", true)
	titolo.nascondi()
	titolo.mostra()
	await _fotogrammi(4)
	var compaiono: bool = (titolo.tasti["bot"] as Button).visible and (titolo.tasti["sviluppatore"] as Button).visible
	titolo.nascondi()
	_verifica("titolo pulito: bot e sviluppatore solo col menu sviluppatore aperto", nascosti and compaiono)
	Impostazioni.scrivi("gioco/sviluppatore", svil_prima)
	await _fotogrammi(2)


func _prova_consigli() -> void:
	# Riga 44: un consiglio alla volta, che sparisce quando la mossa è usata; spenti non compaiono; riaccesi ricominciano.
	var c := get_tree().get_first_node_in_group("consigli") as Consigli
	_verifica("consigli: ci sono", c != null)
	if c == null:
		return
	var imparate_vere: Array = c.imparate.duplicate()
	var contatori := {}
	for l: Array in Consigli.LEZIONI:
		for k: String in l[3]:
			contatori[k] = Rapporto.contatore(k)
			Rapporto._contatori[k] = 0
	c.ricomincia()
	c.attivo_in_prova = true
	await _fotogrammi(10)
	var primo := c.attuale() == "muovi"
	await _scatta("consiglio")
	c.impara("muovi")
	await _fotogrammi(3)
	var secondo := c.attuale() == "salta"
	Rapporto.conta("salti")
	await _fotogrammi(3)
	var terzo := c.attuale() == "attacca"
	Impostazioni.scrivi("gioco/consigli", false)
	await _fotogrammi(3)
	var spenti := c.attuale() == ""
	Impostazioni.scrivi("gioco/consigli", true)
	await _fotogrammi(3)
	var da_capo := not c.imparate.has("muovi") and c.attuale() == "muovi"   # le mosse già fatte (contatori) tornano imparate da sole
	_verifica("consigli: uno alla volta, spariscono quando la mossa è usata, spenti non compaiono, riaccesi ricominciano",
			primo and secondo and terzo and spenti and da_capo, "primo %s, secondo %s, terzo %s, spenti %s, da capo %s" % [primo, secondo, terzo, spenti, da_capo])
	# Controllo da capo: "tira" solo con un'arma da tiro in mano; i tasti scritti seguono la riassegnazione; il nuoto
	# solo in acqua.
	var g := _g()
	c.imparate = ["muovi", "salta", "attacca", "rotola", "scatta", "cambia_arma"]
	var arma_prima: String = Equipaggiamento.indossati.get("arma", "")
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _fotogrammi(3)
	var niente_tira := c.attuale() != "tira"
	g.arma_distanza = "frecce"
	await _fotogrammi(3)
	var con_arco := c.attuale() == "tira"
	Equipaggiamento.indossa("arma", arma_prima if arma_prima != "" else "spada_viandante")
	_verifica("consigli: «tira» solo con un'arma da tiro in mano (riga 51)", niente_tira and con_arco,
			"con la spada %s, con l'arco %s" % [c.attuale() if not niente_tira else "-", con_arco])
	var touch_prima := Controlli.touch
	var pad_prima := Controlli.controller
	Controlli.touch = false
	Controlli.controller = ""
	var k := InputEventKey.new()
	k.physical_keycode = KEY_U
	Controlli.riassegna("salta", k)
	var riga_salto: Array = Consigli.LEZIONI.filter(func(l: Array) -> bool: return l[0] == "salta")[0]
	var col_tasto_nuovo := c.testo_di(riga_salto).begins_with("U ")
	Controlli.ripristina_comandi()
	var col_tasto_vecchio := not c.testo_di(riga_salto).begins_with("U ")
	Controlli.touch = touch_prima
	Controlli.controller = pad_prima
	_verifica("consigli: i tasti scritti seguono la riassegnazione (riga 45a)", col_tasto_nuovo and col_tasto_vecchio,
			c.testo_di(riga_salto))
	var nuota_fuori: bool = not c.call("_serve", "nuota", g)
	g.in_acqua = true
	var scatta_in_acqua: bool = c.call("_serve", "scatta", g)
	g.in_acqua = false
	_verifica("consigli: sott'acqua non si consiglia di scattare o rotolare", not scatta_in_acqua)
	_verifica("consigli: la lezione del nuoto compare solo in acqua", nuota_fuori and not g.in_acqua)
	# Revisione della 0.1.128: in basso il consiglio copriva il nome del boss. Con la barra accesa sale in alto.
	var hud_c := c.get_parent()
	hud_c.call("barra_boss", "Prova", 1.0)
	await _fotogrammi(2)
	var su := c.anchor_top < 0.5
	hud_c.call("barra_boss", "", -1.0)
	await _fotogrammi(2)
	_verifica("consigli: con la barra di un boss il consiglio non sta in basso sopra la barra", su and c.anchor_top > 0.8,
			"con boss %s, senza %.2f" % [su, c.anchor_top])
	c.attivo_in_prova = false
	for k2: String in contatori:
		Rapporto._contatori[k2] = contatori[k2]
	c.imparate = imparate_vere
	c.call("_salva")
	await _fotogrammi(4)


func _prova_comandi_e_traguardi() -> void:
	# Riga 45a: un'azione si riassegna (tastiera e controller, scambio col tasto già usato), i predefiniti tornano; le
	# licenze ci sono (Godot per forza); i traguardi si leggono da ciò che il gioco ricorda.
	var salto_prima := Controlli.tasto_di("salta", false)
	var k := InputEventKey.new()
	k.physical_keycode = KEY_J   # J era di "attacca": si scambiano
	k.pressed = true
	var menu: Menu = _principale.menu
	menu.call("_ascolta", "salta")
	var preso := menu.riassegna_in_ascolto(k)
	var scambio := Controlli.tasto_di("salta", false) == "J" and Controlli.tasto_di("attacca", false) == salto_prima
	var b := InputEventJoypadButton.new()
	b.button_index = JOY_BUTTON_Y
	b.pressed = true
	Controlli.riassegna("fiasca", b)
	var pulsante := Controlli.tasto_di("fiasca", true) == "Y" and Controlli.tasto_di("schiva", true) == "Back"
	Controlli.ripristina_comandi()
	var tornati := Controlli.tasto_di("salta", false) == salto_prima and Controlli.tasto_di("fiasca", true) == "Back"
	var su_libero := true
	for e: InputEvent in InputMap.action_get_events("fiasca"):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == JOY_BUTTON_DPAD_UP:
			su_libero = false
	_verifica("comandi: si riassegnano (anche col controller, con lo scambio) e tornano ai predefiniti; la fiasca non è più sulla croce su",
			preso and scambio and pulsante and tornati and su_libero, "scambio %s, pulsante %s, tornati %s" % [scambio, pulsante, tornati])
	menu.apri()
	menu.mostra_scheda("licenze")
	await _fotogrammi(6)
	await _scatta("licenze")
	# Revisione 62 (10 C-05): "A and B or C" era sempre vero per C. La pagina si apre e mostra davvero il testo della licenza di Godot.
	var nella_pagina := false
	var pagina_licenze: Control = (menu.get("_pagine") as Dictionary).get("licenze")
	if pagina_licenze != null:
		for e: Node in pagina_licenze.find_children("*", "Label", true, false):
			if (e as Label).text.contains("Permission is hereby granted") and (e as Label).is_visible_in_tree():
				nella_pagina = true
	var licenze := menu.pagina_visibile("licenze") and nella_pagina
	menu.mostra_scheda("gioco")
	menu.chiudi()
	var memoria_vera := Memoria.stato()
	Memoria.battuti_per_tipo = {"scheletro": 120}
	var vale := Traguardi.vale("primo_sangue") and Traguardi.vale("cento_ossa") and not Traguardi.vale("il_nome")
	var nessuno_in_prova := Traguardi.controlla().is_empty()   # nelle prove non si segnano
	var stat := Traguardi.statistiche().contains("Nemici battuti: 120")
	Memoria.ripristina_stato(memoria_vera)
	_verifica("comandi: licenze e crediti nel gioco; traguardi dalla memoria (non segnati nelle prove) e statistiche",
			licenze and vale and nessuno_in_prova and stat, Traguardi.statistiche())


func _prova_rifiniture() -> void:
	# Riga 45b: tasti a schermo spostati e ingranditi (e rimessi), tre posti di salvataggio separati, l'inglese.
	var hud: Hud = _principale.hud
	var prima: Dictionary = hud.disposizione.duplicate(true)
	hud.ripristina_tasti()
	var c0 := hud.centro_tasto("salta")
	var r0 := hud.raggio_tasto("salta")
	hud.sposta_tasto("salta", Vector2(-60, -30))
	hud.scala_tasto("salta", 1.3)
	var spostato := hud.centro_tasto("salta").distance_to(c0) > 20.0 and hud.raggio_tasto("salta") > r0 * 1.2
	# Revisione 62 (grave 7): dal menu di pausa, come chi gioca: mentre si spostano i tasti il gioco resta fermo, e
	# "Fatto" riapre il menu sempre in pausa.
	var menu_p: Menu = _principale.menu
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	menu_p.call("_sposta_tasti")
	await _fotogrammi(4)
	await _scatta("tasti_in_modifica")
	var modo := hud.modifica and get_tree().paused and not menu_p.aperto
	var fatto: Button = null
	for b: Node in (hud.get("_pannello_modifica") as Node).find_children("*", "Button", true, false):
		if (b as Button).text == "Fatto":
			fatto = b
	if fatto != null:
		fatto.pressed.emit()
	await _fotogrammi(4)
	var riaperto := fatto != null and not hud.modifica and menu_p.aperto and get_tree().paused
	_principale.call("_alterna_pausa")
	await _fotogrammi(4)
	_verifica("rifiniture: spostando i tasti il gioco resta in pausa e \"Fatto\" riapre il menu in pausa", modo and riaperto
			and not get_tree().paused, "in modifica e fermo %s, riaperto in pausa %s" % [modo, riaperto])
	hud.ripristina_tasti()
	var rimesso := hud.centro_tasto("salta").distance_to(c0) < 1.0 and is_equal_approx(hud.raggio_tasto("salta"), r0)
	hud.disposizione = prima
	hud.call("_salva_disposizione")
	hud.call("_disponi")
	_verifica("rifiniture: i tasti a schermo si spostano e si ingrandiscono uno per uno, poi tornano al loro posto",
			spostato and modo and rimesso, "spostato %s, modo %s, rimesso %s" % [spostato, modo, rimesso])
	var posto_vero := Salvataggio.posto()
	var partita_vera := Partita.percorso
	var crescita_vera := Crescita.percorso
	var dati_crescita := Crescita.stato()
	var p2 := Salvataggio.nel_posto("partita.cfg", 2)
	var separati := Salvataggio.nel_posto("partita.cfg", 1) == Salvataggio.file("partita.cfg") and p2.ends_with("/posto_2/partita.cfg")
	_verifica("rifiniture: tre posti di salvataggio (il primo usa i file di sempre)", separati and Salvataggio.POSTI == 3, p2)
	# Controllo da capo (45b): cambiare posto davvero. Il posto 3 (vuoto) non prende i dati del posto 1, ciò che si
	# scrive nel 3 resta lì, e tornando al posto di prima ritornano i suoi dati intatti.
	Crescita.essenza = 321   # un valore riconoscibile nel posto di partenza (poi si rimette lo stato vero)
	Crescita.salva()
	var essenza_vera := Crescita.essenza
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	Salvataggio.cambia_posto(3)
	var vuoto := Crescita.essenza == 0 and Crescita.percorso.ends_with("/posto_3/crescita.cfg")
	Crescita.essenza = 777
	Crescita.salva()
	Salvataggio.cambia_posto(posto_vero)
	var tornati := Crescita.essenza == essenza_vera
	Salvataggio.cambia_posto(3)
	var restato := Crescita.essenza == 777
	Salvataggio.cambia_posto(posto_vero)
	Salvataggio.cancella(Salvataggio.nel_posto("crescita.cfg", 3))
	Salvataggio.cancella(Salvataggio.nel_posto("partita.cfg", 3))
	_verifica("rifiniture: cambiando posto i dati di ogni posto restano i suoi (45b)", vuoto and tornati and restato
			and Crescita.essenza == essenza_vera, "vuoto %s tornati %s restato %s" % [vuoto, tornati, restato])
	await _prova_posti_propri(posto_vero)
	Partita.percorso = partita_vera
	Crescita.percorso = crescita_vera
	Crescita.ripristina_stato(dati_crescita)
	var it := tr("Riprendi")
	TranslationServer.set_locale("en")
	Lingua.carica()
	var en := tr("Riprendi")
	var menu: Menu = _principale.menu
	menu.apri()
	await _fotogrammi(4)
	await _scatta("menu_in_inglese")
	menu.chiudi()
	Lingua.applica()
	_verifica("rifiniture: le scritte cambiano lingua (inglese da dati/lingue/en.json), in italiano restano italiane", en == "Resume"
			and it == "Riprendi" and tr("Riprendi") == "Riprendi",
			"%s / %s" % [it, en])
	# Controllo da capo (riga 45b): ogni frase di dati/testi.json (dialoghi, pagine, ricordi, sussurri) ha l'inglese.
	var inglese: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/lingue/en.json"))
	var frasi: Array = []
	var da_vedere: Array = [JSON.parse_string(FileAccess.get_file_as_string("res://dati/testi.json"))]
	while not da_vedere.is_empty():
		var x: Variant = da_vedere.pop_back()
		if x is Dictionary:
			for k: String in (x as Dictionary):
				if not k.begins_with("_"):
					da_vedere.append(x[k])
		elif x is Array:
			da_vedere.append_array(x)
		elif x is String and " " in String(x) and not "%" in String(x):
			frasi.append(x)
	var senza: Array = frasi.filter(func(f: String) -> bool: return not inglese.has(f))
	_verifica("rifiniture: ogni frase dei testi (dialoghi, pagine, ricordi) ha la traduzione inglese", senza.is_empty(),
			"%d su %d senza: %s" % [senza.size(), frasi.size(), str(senza.slice(0, 3))])


func _prova_materiali() -> void:
	# Riga 30b: i materiali si raccolgono e migliorano l'arma (tre livelli), le magie crescono con l'uso, i boss lasciano
	# materiali secondo il grado.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	var g := _g()
	var m := Raccoglibile.new()
	m.cosa = "materiale"
	m.quante = 3
	m.position = g.global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(40)
	var raccolti := Crescita.zaino == 3 and Crescita.materiali == 0 and Rifugio.deposita() == 3 and Crescita.materiali == 3   # riga 46a: prima nello zaino
	Crescita.materiali = 40
	var l1 := Crescita.migliora("spada") and Crescita.livello_miglioria("spada") == 1 and Crescita.materiali == 35
	Crescita.migliora("spada")
	Crescita.migliora("spada")
	var massimo := Crescita.livello_miglioria("spada") == 3 and not Crescita.migliora("spada") and is_equal_approx(Crescita.moltiplicatore_arma("spada"), 1.3)
	var costo0 := g.costo_magia()
	for i in Crescita.EVOLUZIONE_MAGIA[0]:
		Crescita.registra_uso("magia", true)
	var magia := Crescita.evoluzione("magia") == 1 and g.costo_magia() < costo0
	_verifica("materiali: si raccolgono, migliorano l'arma fino al terzo livello, le magie crescono con l'uso",
			raccolti and l1 and massimo and magia, "raccolti %s, l1 %s, massimo %s, magia %s" % [raccolti, l1, massimo, magia])
	Crescita.materiali = 0
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p: Nemico = _principale.stanza.chiama_penitenza()
	await _fotogrammi(5)
	p.subisci(999, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(10)
	var dal_boss := Crescita.materiali == int(Crescita.MATERIALI_BOSS["mid"])
	_verifica("materiali: un mid boss ne lascia secondo il suo grado", dal_boss, "materiali %d" % Crescita.materiali)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
