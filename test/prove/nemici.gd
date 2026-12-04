extends "res://test/prove/giocatore.gd"
# Prove: nemici, mosse, creature, boss, memoria.

func _prova_mimic_si_accuccia() -> void:
	# Revisione 62 (scelta 5): anche il mimic si accuccia prima del balzo (il suo morso da 2 si vede arrivare).
	var g := _g()
	var m := _bersaglio_colpi("mimic", 90.0)
	await _fotogrammi(2)
	for i in 3:
		m.call("_physics_process", 1.0 / 60.0)   # il primo passo lo sistema sul pavimento
		await _fotogrammi(1)
	m.velocity = Vector2.ZERO
	var x0 := m.global_position.x
	var vita0 := g.vita
	m.call("_inizia_balzo", g, false)
	var fermo := true
	for i in int(Nemico.CARICA_BALZO * 60.0) - 2:
		m.call("_physics_process", 1.0 / 60.0)
		await _fotogrammi(1)
		if absf(m.global_position.x - x0) > 1.0 or g.vita < vita0:
			fermo = false
	for i in 30:
		m.call("_physics_process", 1.0 / 60.0)
		await _fotogrammi(1)
	var partito := absf(m.global_position.x - x0) > 10.0
	m.queue_free()
	g.vita = vita0
	await _fotogrammi(5)
	_verifica("mimic: si accuccia prima del balzo (fermo e innocuo), poi si lancia", fermo and partito,
			"fermo %s, partito %s (%.0f -> %.0f)" % [fermo, partito, x0, m.global_position.x if is_instance_valid(m) else -1.0])


func _prova_nemici_62() -> void:
	# Revisione 62, nemici (03 C-01, C-02, C-03, C-04, C-06, C-07): frenesia interrotta che ricomincia intera, Penitenza
	# scoperta 1,2 s dopo il giuramento interrotto, Boia non scoperto per una pausa davanti a un ostacolo, balzo che finisce
	# in acqua, colpi con l'animazione giusta (ghoul che nuota, Sepolto aggrappato).
	var g := _g()
	var gh := _bersaglio_colpi("saltatore", 60.0)
	await _fotogrammi(2)
	gh.vita = 20
	gh.mosse = (gh.mosse as Array) + ["frenesia"]
	gh.call("_inizia_frenesia")
	gh.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	var frenesia_azzerata := gh.mossa != "frenesia" and int(gh.get("_salti_frenesia")) == 0
	# Balzo che finisce in acqua.
	gh.call("_cambia", Nemico.Stato.ATTACCO)
	gh.set("_in_balzo", true)
	gh.in_acqua = true
	gh.set("_t_stato", Nemico.BALZO_DURATA + Nemico.CARICA_BALZO + 0.1)
	gh.call("_balzo", g)
	var balzo_chiuso := not bool(gh.get("_in_balzo"))
	# Il ghoul che nuota colpisce con gli artigli.
	gh.set("_t_stato", 0.0)
	gh.call("_inizia_attacco", false, false)
	var artigli := gh.sprite.animazione in ["artigli", "colpo_parete"]
	gh.queue_free()
	var pe := _bersaglio_colpi("penitenza", 70.0)
	await _fotogrammi(2)
	pe.vita = 30
	pe.set("_giuramento", 1.0)
	pe.subisci(1, g.global_position, 0.0, "mischia", {"famiglia": "spada"})
	for i in 36:   # 0,6 s: il barcollare normale sarebbe già finito
		pe.call("_physics_process", 1.0 / 60.0)
	var scoperta := pe.stordito()
	pe.queue_free()
	var bo := _bersaglio_colpi("bestione", 70.0)
	await _fotogrammi(2)
	bo.call("_cambia", Nemico.Stato.INSEGUE)
	bo.set("_t_pausa", 1.0)   # fermo davanti a un compagno o a una cassa
	var non_scoperto := not bo.esposto()
	bo.queue_free()
	var se := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	se.aggrappato = true
	se.set("_lato_muro", 1)
	se.call("_inizia_attacco", false, false, false, "colpo")
	var carica := float(MosseNemici.mossa("scheletro", "colpo").get("carica", 0.0))
	se.set("_t_stato", carica + 0.02)
	se.call("_attacca", g)
	var parte := se.sprite.animazione == "colpo_parete" and se.sprite.in_corso
	se.queue_free()
	await _fotogrammi(3)
	_verifica("nemici: frenesia interrotta da capo, Penitenza scoperta, Boia non scoperto per un ostacolo, balzo in acqua, colpi animati",
			frenesia_azzerata and scoperta and non_scoperto and balzo_chiuso and artigli and parte,
			"frenesia %s, penitenza %s, boia %s, balzo %s, artigli %s, parete %s" % [frenesia_azzerata, scoperta, non_scoperto,
			balzo_chiuso, artigli, parte])


func _prova_lunga_portata() -> void:
	# Revisione 62 (02 C-11): il boss che "colpisce più lontano" si ferma più lontano: il suo colpo deve arrivare a chi gioca.
	var abitudini: Dictionary = Memoria.abitudini.duplicate()
	Memoria.abitudini["rotolate"] = 1000.0
	var b := _bersaglio_colpi("penitenza", 200.0)
	await _fotogrammi(2)
	var forma := (b.get("_forma_colpo") as CollisionShape2D).shape as RectangleShape2D
	var arriva := forma.size.x * 1.1 + Giocatore.SPAZIO * 0.5   # centro a 0,6 della forma, più mezza forma, più mezzo corpo
	var ferma := float(b.get("_dati")["portata"]) - 6.0
	_verifica("boss: con la lunga portata il colpo arriva dove il boss si ferma", b.contromisura == "lunga_portata" and arriva >= ferma,
			"contromisura %s, arriva %.1f, si ferma a %.1f" % [b.contromisura, arriva, ferma])
	b.queue_free()
	Memoria.abitudini = abitudini
	await _fotogrammi(2)


func _prova_memoria_campi() -> void:
	# Riga 63, passo 6: i 15 campi della memoria passano tutti da stato, ripristino e file, con i valori scritti a mano qui.
	var vera := Memoria.stato()
	var d := {"nemesi": [{"id": 7}], "abitudini": {"a": 2.0}, "tattiche": {"t": {"x": [1, 2]}}, "sogni": 4, "contatore": 9,
			"armi": {"spada": 1.5}, "veterani": {"p": {"xp": 3}}, "sogni_completati": 2, "abitudini_totali": {"b": 3.0},
			"morti_con_aiuto": 5, "armi_totali": {"arco": 2.0}, "cronaca": [{"c": 1}], "quaderni": {"q": {"r": 1}},
			"esecuzioni_totali": 6, "battuti_per_tipo": {"mago": 8}}
	Memoria.ripristina_stato(d)
	var s := Memoria.stato()
	_verifica("memoria: stato rende tutti e 15 i campi come scritti", s.size() == 15 and s == d, "%d campi" % s.size())
	(Memoria.abitudini as Dictionary)["a"] = 99.0
	_verifica("memoria: stato è una copia, non il dizionario vivo", float((s["abitudini"] as Dictionary)["a"]) == 2.0)
	var cfg := ConfigFile.new()
	var letto := Salvataggio.leggi_cfg(cfg, Salvataggio.file("memoria.cfg")) == OK
	var uguali := letto
	for chiave: String in d:
		if letto and cfg.get_value("memoria", chiave, null) != d[chiave]:
			uguali = false
	_verifica("memoria: il file salvato ha tutti i campi", uguali)
	Memoria.ripristina_stato(vera)


func _prova_memoria_62() -> void:
	# Revisione 62, memoria (02 C-04, C-05, C-06, C-08): un colpo parato non è "riuscito"; contro il bot invincibile non si
	# scrive niente; una vendetta non butta fuori una nemesi forte; la leggenda conta le nemesi messe a riposo.
	var vera := Memoria.stato()
	var dispositivo := [Dispositivo.bot_attivo, Dispositivo.bot_invincibile]
	var n := _bersaglio_colpi("scheletro", 200.0)
	await _fotogrammi(2)
	n.tattica = "dritto"
	var prima: Array = (Memoria.tattiche.get("scheletro", {}) as Dictionary).get("dritto", [0, 0])
	n.set("_colpo_dato", true)
	n.set("_mancato", true)   # arrivato, ma chi gioca ha parato
	n.call("_verifica_attacco")
	var dopo: Array = Memoria.tattiche["scheletro"]["dritto"]
	var parato_non_conta := int(dopo[0]) == int(prima[0]) + 1 and int(dopo[1]) == int(prima[1])
	Dispositivo.bot_attivo = true
	Dispositivo.bot_invincibile = true
	Memoria.esito_tattica("scheletro", "dritto", true)
	var invincibile_non_conta: bool = Memoria.tattiche["scheletro"]["dritto"] == dopo
	Dispositivo.bot_attivo = dispositivo[0]
	Dispositivo.bot_invincibile = dispositivo[1]
	# Tre nemesi forti: trenta nemici normali battuti non ne buttano fuori nessuna.
	Memoria.nemesi = []
	for i in Memoria.MAX_NEMESI:
		Memoria.nemesi.append({"id": "forte_%d" % i, "tipo": "scheletro", "nome": "Forte %d" % i, "potere": 3, "titolo": "",
				"esito": "vittoria", "sconfitte": 0})
	for i in 30:
		Memoria.nemico_sconfitto(n, "spada")
	var restano := Memoria.nemesi.size() == Memoria.MAX_NEMESI and Memoria.nemesi.all(func(r: Dictionary) -> bool: return String(r["id"]).begins_with("forte_"))
	var l0 := Memoria.leggenda()
	Memoria.cronaca.append({"nome": "A", "fine": "riposa per sempre"})
	Memoria.cronaca.append({"nome": "B", "fine": "riposa per sempre"})
	var leggenda_sale := Memoria.leggenda() == mini(3, l0 + 1)
	n.queue_free()
	Memoria.ripristina_stato(vera)
	_verifica("memoria: colpo parato non riuscito, bot invincibile non conta, vendette senza buttare fuori le forti, leggenda e nemesi a riposo",
			parato_non_conta and invincibile_non_conta and restano and leggenda_sale, "parato %s, invincibile %s, restano %s, leggenda %s" % [
			parato_non_conta, invincibile_non_conta, restano, leggenda_sale])


func _prova_mosse_nemici() -> void:
	# Moveset del Sepolto (0.1.61, ROADMAP riga 10a, issue #16): scheda come dati, sblocchi, tetto, mosse nel gioco.
	var scheda := MosseNemici.di("scheletro")
	var mosse: Dictionary = scheda.get("mosse", {})
	var base := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("base", false))
	var firme := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("firma", false))
	_verifica("mosse: la scheda del Sepolto si legge, con mosse di base, una firma e un tetto",
			base.has("colpo") and base.has("schivata") and base.has("parata") and firme.size() == 1 and int(scheda.get("tetto", 0)) >= 1,
			"base %s, firma %s" % [base, firme])
	# Ogni mossa ha la sua animazione nei due fogli; i tempi dei colpi stanno dentro l'animazione (non la tagliano).
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["scheletro", "scheletro_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"]) + float(m.get("carica", 0.0))
				if not (float(t[1]) < float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	_verifica("mosse: ogni mossa ha la sua animazione nei fogli", mancano.is_empty(), str(mancano))
	_verifica("mosse: i tempi dei colpi stanno nell'animazione", tempi_storti.is_empty(), str(tempi_storti))
	# Sblocchi crescendo e tetto.
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var nuovo := MosseNemici.attive("scheletro", 0, 1, [], caso)
	var liv2 := MosseNemici.attive("scheletro", 2, 1, [], caso)
	var ond3 := MosseNemici.attive("scheletro", 0, 3, [], caso)
	var tutto := MosseNemici.attive("scheletro", 9, 4, ["combo"], caso)
	var nemesi := MosseNemici.attive("scheletro", 0, 1, ["combo"], caso)
	var tetto := int(scheda.get("tetto", 0))
	_verifica("mosse: un Sepolto nuovo sa solo le mosse di base", nuovo.size() == base.size(), str(nuovo))
	_verifica("mosse: crescendo (veterano, ondata, capacità della nemesi) se ne sbloccano altre",
			liv2.has("fendente") and ond3.has("rotolata") and nemesi.has("stoccata"), "%s / %s / %s" % [liv2, ond3, nemesi])
	_verifica("mosse: mai più del tetto e la mossa firma resta", tutto.size() == base.size() + tetto and tutto.has(firme[0]), str(tutto))
	var conti := {"mossa:rotolata": [10, 9], "mossa:fendente": [10, 1]}
	var scelte := {}
	for i in 200:
		var m := MosseNemici.preferita(["fendente", "rotolata"], conti, caso)
		scelte[m] = int(scelte.get(m, 0)) + 1
	var migliori := MosseNemici.attive("scheletro", 9, 4, [], caso, conti)
	_verifica("mosse: sceglie quelle che hanno funzionato (con un po' di esplorazione)",
			int(scelte.get("rotolata", 0)) > 150 and int(scelte.get("fendente", 0)) > 5 and migliori.has("rotolata") and not migliori.has("fendente"),
			"%s, attive %s" % [scelte, migliori])

	# Nel gioco: un Sepolto che sa tutto davanti a chi gioca.
	var memoria := Memoria.stato()
	_principale.ricomincia_stanza()
	await _fotogrammi(20)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		n.remove_from_group("nemici")
		n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	s.mosse = base + ["fendente", "rotolata", "stoccata"]
	# Fendente: nelle combinazioni si alterna al colpo, con la sua animazione e i suoi tempi.
	s.mossa = "colpo"
	s.call("_inizia_attacco", false, false, true)
	var primo := [s.mossa, s.sprite.animazione, s.tempi_attacco()]
	s.call("_inizia_attacco", false, false, true)
	_verifica("mosse: il fendente si alterna al colpo nelle combinazioni, con animazione e tempi suoi",
			primo[0] == "fendente" and primo[1] == "attacco2" and s.mossa == "colpo"
			and absf(float(primo[2][0]) - float(MosseNemici.tempi("scheletro", "fendente")[0]) * Nemico.COMBO_VELOCE) < 0.001,
			"%s poi %s" % [primo, s.mossa])
	# Schivata: balzo indietro con la sua animazione.
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.call("_schiva_indietro", 150.0, -110.0, 0.3)
	_verifica("mosse: la schivata ha la sua animazione", s.sprite.animazione == "schiva", s.sprite.animazione)
	s.queue_free()
	await _fotogrammi(2)
	# Rotolata: passa attraverso chi gioca, non si lascia colpire, si rialza alle sue spalle già girato.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	s = _bersaglio_colpi("scheletro", 30.0)
	s.mosse = base + ["rotolata"]
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.call("_inizia_rotolata")
	await _fotogrammi(6)
	var attraversabile := not s.solido()
	var schivato := not s.subisci(1, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	for i in 40:
		await _fotogrammi(1)
		if not s.rotola():
			break
	await _fotogrammi(1)
	var dietro := s.global_position.x < g.global_position.x - 4.0
	var girato := s.verso == 1
	_verifica("mosse: la rotolata passa attraverso chi gioca senza farsi colpire e si rialza alle spalle, girata",
			attraversabile and schivato and dietro and girato and s.vita == s.get("_vita_massima"),
			"attraversabile %s, schivato %s, x %.0f contro %.0f, verso %d" % [attraversabile, schivato, s.global_position.x, g.global_position.x, s.verso])
	s.queue_free()
	await _fotogrammi(2)
	# Stoccata (firma): segnale, affondo lungo, danno 2, portata di pericolo più lunga; la memoria la conta.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	s = _bersaglio_colpi("scheletro", 95.0)
	s.mosse = base + ["stoccata"]
	await _fotogrammi(2)
	var segnali := Rapporto.contatore("segnali_stoccata")
	var prove_prima := int(((Memoria.tattiche.get("scheletro", {}) as Dictionary).get("mossa:stoccata", [0, 0]))[0])
	var x0 := s.global_position.x
	var vita0 := g.vita
	s.set_physics_process(true)
	s.call("_inizia_attacco", false, false, false, "stoccata")
	var portata := s.portata_pericolo()
	var posa_ferma := s.sprite.animazione == "stoccata" and not s.sprite.in_corso
	for i in 90:
		await _fotogrammi(1)
		if s.stato != Nemico.Stato.ATTACCO:
			break
	var prove_dopo := int(((Memoria.tattiche.get("scheletro", {}) as Dictionary).get("mossa:stoccata", [0, 0]))[0])
	_verifica("mosse: la stoccata si annuncia, affonda, colpisce forte da lontano e la memoria la conta",
			Rapporto.contatore("segnali_stoccata") == segnali + 1 and posa_ferma and x0 - s.global_position.x > 20.0
			and vita0 - g.vita == 2 and portata > 100.0 and prove_dopo == prove_prima + 1,
			"segnale %d, avanzato %.0f px, danno %d, portata %.0f, prove %d -> %d" % [Rapporto.contatore("segnali_stoccata") - segnali,
			x0 - s.global_position.x, vita0 - g.vita, portata, prove_prima, prove_dopo])
	s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)
	Memoria.ripristina_stato(memoria)
	await _fotogrammi(2)


func _prova_mosse_bestione(g: Giocatore) -> void:
	# Bestione, il Boia (0.1.62, ROADMAP riga 10b): ascia e scudo, carica di spalla, colpo di scudo, mazzata a terra.
	var scheda := MosseNemici.di("bestione")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["bestione", "bestione_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"]) + float(m.get("carica", 0.0))
				if not (float(t[1]) < float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var tutte := MosseNemici.attive("bestione", 9, 4, ["furia"], caso)
	var base := MosseNemici.attive("bestione", 0, 1, [], caso)
	_verifica("bestione: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("bestione: di base colpo, parata e carica; crescendo colpo di scudo e mazzata (tetto 3)",
			base.size() == 3 and base.has("carica") and tutte.has("colpo_scudo") and tutte.has("mazzata")
			and tutte.size() <= base.size() + int(scheda.get("tetto", 0)), "%s / %s" % [base, tutte])
	# Carica di spalla: prima raspa il terreno (il segnale), poi corre.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var b := _bersaglio_colpi("bestione", 150.0)
	await _fotogrammi(2)
	b.set_physics_process(true)
	b.call("_cambia", Nemico.Stato.INSEGUE)
	b.tattica = "carica"
	b.set("_t_tattica", 1.0)
	b.set("_t_ricarica", 0.0)
	var vista_prep := false
	var raspa := false
	var partita := false
	var corre_prima := false
	for i in 60:
		await _fotogrammi(1)
		if float(b.get("_t_prep_carica")) > 0.0:
			vista_prep = true
			raspa = raspa or b.sprite.animazione == "raspa"
			corre_prima = corre_prima or bool(b.get("_carica"))
		if bool(b.get("_carica")):
			partita = true
			break
	await _fotogrammi(3)
	var f0 := b.sprite.fotogramma
	await _fotogrammi(8)
	var animata := b.sprite.animazione == "carica" and b.sprite.in_corso and b.sprite.fotogramma != f0
	_verifica("bestione: prima della carica raspa il terreno, poi parte di spalla e la corsa si anima",
			vista_prep and raspa and partita and not corre_prima and animata,
			"preparazione %s (raspa %s), carica %s, animazione %s in corso %s" % [vista_prep, raspa, partita, b.sprite.animazione, animata])
	b.queue_free()
	await _fotogrammi(2)
	# Mazzata: l'onda prende chi sta a terra entro il raggio, non chi salta.
	for in_aria in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		b = _bersaglio_colpi("bestione", 120.0)
		b.mosse = b.mosse + ["mazzata"]
		await _fotogrammi(2)
		var vita0 := g.vita
		var onde := Rapporto.contatore("onde_mazzata")
		b.set_physics_process(true)
		b.call("_inizia_attacco", false, false, false, "mazzata")
		var tempi := b.tempi_attacco()
		for i in 120:
			await _fotogrammi(1)
			if in_aria and float(b.get("_t_stato")) >= float(tempi[1]) - 0.06 and g.is_on_floor():
				g.velocity.y = -330.0
			if b.stato != Nemico.Stato.ATTACCO:
				break
		if in_aria:
			_verifica("bestione: chi salta evita l'onda della mazzata", g.vita == vita0 and Rapporto.contatore("onde_mazzata") == onde + 1,
					"vita %d -> %d" % [vita0, g.vita])
		else:
			_verifica("bestione: l'onda della mazzata colpisce chi resta a terra lontano dall'ascia", vita0 - g.vita == 2,
					"vita %d -> %d a 120 px" % [vita0, g.vita])
		b.queue_free()
		await _fotogrammi(20)
	# Colpo di scudo: da vicino, respinge lontano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	b = _bersaglio_colpi("bestione", 34.0)
	b.mosse = b.mosse + ["colpo_scudo"]
	await _fotogrammi(2)
	var x0 := g.global_position.x
	var vita1 := g.vita
	b.set_physics_process(true)
	b.call("_inizia_attacco", false, false, false, "colpo_scudo")
	for i in 50:
		await _fotogrammi(1)
	_verifica("bestione: il colpo di scudo ferisce poco e respinge lontano", vita1 - g.vita == 1 and x0 - g.global_position.x > 20.0,
			"vita %d -> %d, respinto di %.0f px" % [vita1, g.vita, x0 - g.global_position.x])
	b.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_mosse_mago(g: Giocatore) -> void:
	# Mago, l'Eremita (0.1.63, ROADMAP riga 10c): passo d'ombra, sfera che insegue, colonna di luce.
	var scheda := MosseNemici.di("mago")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["mago", "mago_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 12
	var tutte := MosseNemici.attive("mago", 9, 4, ["furia"], caso)
	var base := MosseNemici.attive("mago", 0, 1, [], caso)
	_verifica("mago: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("mago: di base sfera e raffica; crescendo passo d'ombra, sfera che insegue e colonna (tetto 2, la firma resta)",
			base.size() == 2 and base.has("sfera") and base.has("raffica") and tutte.has("colonna")
			and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("mago", 2, 1, [], caso).has("passo_ombra")
			and MosseNemici.attive("mago", 3, 1, [], caso).has("sfera_cercante"), "%s / %s" % [base, tutte])
	# Passo d'ombra: andandogli addosso sparisce (intoccabile, senza corpo) e riappare lontano sullo stesso piano.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var m := _bersaglio_colpi("mago", 50.0)
	m.mosse = m.mosse + ["passo_ombra"]
	await _fotogrammi(2)
	m.set_physics_process(true)
	m.call("_cambia", Nemico.Stato.FERMO)
	var sparito := false
	var intoccabile := false
	var senza_corpo := false
	for i in 90:
		await _fotogrammi(1)
		if bool(m.get("_ombra_sparito")) and not sparito:
			sparito = true
			intoccabile = not m.subisci(1, g.global_position, 50.0, "mischia")
			senza_corpo = not m.solido() and not m.bersagliabile()
		if sparito and not m.in_ombra():
			break
	var dist := absf(m.global_position.x - g.global_position.x)
	_verifica("mago: col passo d'ombra sparisce quando gli vai addosso e riappare lontano, intoccabile nel mezzo",
			sparito and intoccabile and senza_corpo and not m.in_ombra() and dist >= 90.0 and absf(m.global_position.y - g.global_position.y) < 40.0
			and m.sprite.visible and m.sprite.modulate.a > 0.99 and m.stato == Nemico.Stato.FERMO,
			"sparito %s, intoccabile %s, senza corpo %s, ora a %.0f px, stato %s" % [sparito, intoccabile, senza_corpo, dist, Nemico.Stato.keys()[m.stato]])
	m.queue_free()
	await _fotogrammi(2)
	# Sfera che insegue: vira verso chi gioca, colpisce chi resta fermo, si spezza con un colpo.
	var sfera := Proiettile.new()
	sfera.tipo = "sfera"
	sfera.position = g.global_position + Vector2(-120.0, -60.0)
	sfera.velocita = Vector2(0.0, -95.0)
	sfera.cerca = g
	sfera.virata = 2.2
	sfera.durata = 4.0
	sfera.autore = null
	_principale.stanza.add_child(sfera)
	var verso_te := (g.global_position + Vector2(0, -22) - sfera.global_position).angle()
	var scarto0 := absf(angle_difference(sfera.velocita.angle(), verso_te))
	await _fotogrammi(30)
	var scarto1 := absf(angle_difference(sfera.velocita.angle(), (g.global_position + Vector2(0, -22) - sfera.global_position).angle()))
	var spezzata := is_instance_valid(sfera) and sfera.subisci(1, g.global_position, 0.0)
	await _fotogrammi(2)
	_verifica("mago: la sfera che insegue vira verso chi gioca e si spezza con un colpo",
			scarto1 < scarto0 - 0.6 and spezzata and not is_instance_valid(sfera), "scarto %.2f -> %.2f rad" % [scarto0, scarto1])
	g.vita = Giocatore.VITA_MASSIMA
	m = _bersaglio_colpi("mago", 150.0)
	m.mosse = m.mosse + ["sfera_cercante"]
	await _fotogrammi(2)
	var vita0 := g.vita
	m.call("_lancia_cercante", g)
	var nata: Proiettile = m.get("_cercante")
	var dalla_testa := nata.global_position.distance_to(m.global_position + Vector2(0.0, -Nemico.TESTA["mago"]))
	_verifica("mago: la sfera che insegue nasce davanti al bastone, non sulla testa del mago", dalla_testa > 20.0,
			"a %.0f px dalla testa" % dalla_testa)
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	_verifica("mago: la sfera che insegue colpisce chi resta fermo", vita0 - g.vita == 1, "vita %d -> %d" % [vita0, g.vita])
	m.queue_free()
	await _fotogrammi(40)
	# Colonna di luce: il segno segue, si ferma, la colonna colpisce chi resta sopra; chi esce di lato si salva.
	for esce in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		m = _bersaglio_colpi("mago", 150.0)
		m.mosse = m.mosse + ["colonna"]
		await _fotogrammi(2)
		var prove_prima := int(((Memoria.tattiche.get("mago", {}) as Dictionary).get("mossa:colonna", [0, 0]))[0])
		var vita1 := g.vita
		m.mossa = "colonna"
		m.call("_cambia", Nemico.Stato.LANCIA)
		m.call("_inizia_colonna", g)
		m.set_physics_process(true)
		var tempi := MosseNemici.tempi("mago", "colonna")
		var segno_visto := false
		var fissata := false
		var segno: Node2D = m.get("_segno")
		if not esce:
			# Revisione 0.1.63: il sigillo era un filo di un pixel nascosto dai piedi. Metà davanti sopra chi gioca, bordo spesso.
			var davanti := segno.get_node_or_null("Davanti") as Node2D
			var spesso := false
			for figlio in segno.get_children():
				spesso = spesso or (figlio is Line2D and (figlio as Line2D).width >= 2.0)
			_verifica("mago: il sigillo della colonna ha il bordo spesso e la metà davanti sopra i piedi di chi gioca",
					davanti != null and not davanti.z_as_relative and davanti.z_index > g.z_index and spesso,
					"davanti %s, spesso %s" % [davanti != null, spesso])
		for i in 150:
			await _fotogrammi(1)
			segno_visto = segno_visto or is_instance_valid(m.get("_segno"))
			fissata = fissata or m.colonna_fissata
			if esce and m.colonna_fissata and float(m.get("_t_stato")) > float(tempi[1]) - 0.4 and absf(g.global_position.x - m.colonna_punto.x) < 30.0:
				g.position.x -= 70.0
			if m.stato != Nemico.Stato.LANCIA:
				break
		var prove_dopo := int(((Memoria.tattiche.get("mago", {}) as Dictionary).get("mossa:colonna", [0, 0]))[0])
		if esce:
			_verifica("mago: chi esce dal segno della colonna non è colpito", g.vita == vita1 and fissata,
					"vita %d -> %d, fissata %s" % [vita1, g.vita, fissata])
		else:
			_verifica("mago: la colonna di luce si annuncia col segno a terra e colpisce forte chi resta sopra",
					segno_visto and fissata and vita1 - g.vita == 2 and prove_dopo == prove_prima + 1
					and not is_instance_valid(m.get("_segno")) and m.colonna_punto == Vector2.INF,
					"segno %s, fissata %s, danno %d, prove %d -> %d" % [segno_visto, fissata, vita1 - g.vita, prove_prima, prove_dopo])
		m.queue_free()
		await _fotogrammi(40)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_mosse_arciere(g: Giocatore) -> void:
	# Arciere, il Balestriere (0.1.63, ROADMAP riga 10d): salto indietro tirando, chiodi a terra, tiro mirato.
	var scheda := MosseNemici.di("arciere")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["arciere", "arciere_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) < float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 13
	var tutte := MosseNemici.attive("arciere", 9, 4, ["rinforzi"], caso)
	var base := MosseNemici.attive("arciere", 0, 1, [], caso)
	_verifica("arciere: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("arciere: di base dardo e doppio; crescendo salto indietro, chiodi e tiro mirato (tetto 2, la firma resta)",
			base.size() == 2 and base.has("dardo") and base.has("doppio") and tutte.has("mira")
			and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("arciere", 2, 1, [], caso).has("salto_indietro")
			and MosseNemici.attive("arciere", 3, 1, [], caso).has("chiodi"), "%s / %s" % [base, tutte])
	# Revisione 0.1.64: il dardo del balestriere era lungo più di un metro (il foglio delle balestre murate) e sembrava un'ascia.
	var prova_dardo := Proiettile.new()
	prova_dardo.tipo = "freccia"
	prova_dardo.autore = g   # un autore qualsiasi: è il dardo a mano, non quello delle balestre murate
	prova_dardo.velocita = Vector2(-100, 0)
	_principale.stanza.add_child(prova_dardo)
	var lungo := 0.0
	for f in prova_dardo.get_children():
		if f is SpriteAnimato:
			lungo = (f as SpriteAnimato).dimensione().x * absf((f as SpriteAnimato).scale.x / (f as SpriteAnimato).scala_base.x)
	prova_dardo.queue_free()
	_verifica("arciere: il dardo in volo è lungo come un dardo (circa 40 cm), non più di un metro", lungo > 6.0 and lungo < 0.6 * Stanza.PIXEL_PER_METRO,
			"%.1f px" % lungo)
	# Salto indietro tirando: gli vai addosso, balza via e il dardo parte mentre è in aria.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var a := _bersaglio_colpi("arciere", 50.0)
	a.mosse = a.mosse + ["salto_indietro"]
	await _fotogrammi(2)
	var x0 := a.global_position.x
	var dardi := Rapporto.contatore("dardi_in_volo")
	a.set_physics_process(true)
	a.call("_cambia", Nemico.Stato.FERMO)
	var in_aria_al_tiro := false
	var salto_visto := false
	for i in 90:
		await _fotogrammi(1)
		salto_visto = salto_visto or (a.mossa == "salto_indietro" and a.stato == Nemico.Stato.LANCIA)
		if Rapporto.contatore("dardi_in_volo") > dardi and not in_aria_al_tiro:
			in_aria_al_tiro = not a.is_on_floor()
			break
	for i in 40:
		await _fotogrammi(1)
	_verifica("arciere: col salto indietro balza via da chi gli va addosso e tira in volo",
			salto_visto and in_aria_al_tiro and a.global_position.x - x0 > 30.0,
			"salto %s, tiro in aria %s, arretrato di %.0f px" % [salto_visto, in_aria_al_tiro, a.global_position.x - x0])
	a.queue_free()
	await _fotogrammi(20)
	# Chiodi a terra: compaiono davanti a lui, pungono chi ci sta sopra, per il bot sono una trappola.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	a = _bersaglio_colpi("arciere", 120.0)
	a.mosse = a.mosse + ["chiodi"]
	await _fotogrammi(2)
	var vita0 := g.vita
	a.mossa = "chiodi"
	a.set("_lanciato", false)
	a.call("_cambia", Nemico.Stato.LANCIA)
	a.set_physics_process(true)
	var chiodi: Node2D = null
	for i in 80:
		await _fotogrammi(1)
		for t: Node in get_tree().get_nodes_in_group("trappole"):
			if t is Nemico.Chiodi:
				chiodi = t
		if chiodi != null:
			break
	var trappola_vera := chiodi != null and not bool(chiodi.call("sicura_per", 0.5)) and not bool(chiodi.call("attraversabile", 0.0, 1, 100.0))
	if chiodi != null:
		g.position = chiodi.global_position
		g.velocity = Vector2.ZERO
		for i in 20:
			await _fotogrammi(1)
	var davanti := chiodi != null and (chiodi.global_position.x - a.global_position.x) * a.verso > 20.0
	_verifica("arciere: i chiodi cadono davanti a lui, pungono chi ci sta sopra e per il bot sono una trappola",
			chiodi != null and davanti and trappola_vera and vita0 - g.vita == 1,
			"chiodi %s, davanti %s, trappola %s, vita %d -> %d" % [chiodi != null, davanti, trappola_vera, vita0, g.vita])
	# Issue #17: il colpo dei chiodi nel rapporto è "chiodi", non una trappola qualsiasi né un colpo da vicino.
	var modo_chiodi := ""
	for ev: Dictionary in Rapporto._eventi:
		if ev.get("tipo", "") == "colpito":
			modo_chiodi = String(ev.get("modo", ""))
	_verifica("arciere: nel rapporto il colpo dei chiodi si chiama chiodi", modo_chiodi == "chiodi", "ultimo colpo: %s" % modo_chiodi)
	# Issue #17: dalla balconata i chiodi cadono giù, sul pavimento di chi gioca (prima solo sullo stesso piano: mai visti).
	a.global_position = Vector2(2622, 352)
	g.global_position = Vector2(2520, Stanza.PAVIMENTO)
	a.verso = -1
	var giu: Vector2 = a.call("_punto_chiodi", g)
	_verifica("arciere: dalla balconata i chiodi cadono sul pavimento di chi gioca", giu != Vector2.INF
			and absf(giu.y - Stanza.PAVIMENTO) < 6.0 and absf(giu.x - g.global_position.x) < 30.0, str(giu))
	a.queue_free()
	g.position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(320)   # i chiodi finiscono e spariscono
	# Tiro mirato: il filo segue, si ferma; chi resta fermo è colpito forte, chi salta lo evita.
	for salta in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		a = _bersaglio_colpi("arciere", 180.0)
		a.mosse = a.mosse + ["mira"]
		await _fotogrammi(2)
		var vita1 := g.vita
		a.mossa = "mira"
		a.call("_cambia", Nemico.Stato.LANCIA)
		a.call("_inizia_mira", g)
		a.set_physics_process(true)
		var tempi := MosseNemici.tempi("arciere", "mira")
		var filo := false
		var fissata := false
		for i in 120:
			await _fotogrammi(1)
			filo = filo or is_instance_valid(a.get("_linea_mira"))
			fissata = fissata or a.mira_fissata
			if salta and a.mira_fissata and float(a.get("_t_stato")) >= float(tempi[1]) - 0.12 and g.is_on_floor():
				g.velocity.y = -330.0
			if a.stato != Nemico.Stato.LANCIA and i > 30:
				break
		for i in 40:
			await _fotogrammi(1)
		if salta:
			_verifica("arciere: chi salta quando il filo si ferma evita il dardo mirato", g.vita == vita1 and fissata,
					"vita %d -> %d" % [vita1, g.vita])
		else:
			_verifica("arciere: il tiro mirato si annuncia col filo, si ferma e colpisce forte chi resta fermo",
					filo and fissata and vita1 - g.vita == 2 and not is_instance_valid(a.get("_linea_mira")),
					"filo %s, fissata %s, danno %d" % [filo, fissata, vita1 - g.vita])
		a.queue_free()
		await _fotogrammi(20)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_difficile_ma_giusto() -> void:
	# Controllo da capo (#19): su tutta la scheda delle mosse, ogni colpo che fa danno si vede arrivare (preparazione di
	# almeno 0,18 s contando la posa caricata) e lascia il nemico scoperto dopo (almeno 0,12 s); i colpi forti (danno 2 o
	# più) si annunciano per almeno 0,35 s. Per i tiri lo scoperto conta dal lancio.
	const TIRI_MOSSE := ["piume", "chiodi", "sfera_cercante", "mira", "colonna", "dardo", "doppio", "sfera", "raffica"]
	var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mosse_nemici.json"))
	var ingiuste: Array = []
	var contate := 0
	for tipo: String in (dati as Dictionary):
		var scheda: Variant = dati[tipo]
		if not scheda is Dictionary or not (scheda as Dictionary).has("mosse"):
			continue
		for nome: String in scheda["mosse"]:
			var m: Dictionary = scheda["mosse"][nome]
			var t: Array = m.get("tempi", [])
			if t.size() < 3 or int(m.get("danno", 0)) <= 0:
				continue
			contate += 1
			var segnale := float(t[1]) + float(m.get("carica", 0.0)) + float(m.get("preparazione", 0.0)) + float(m.get("segue", 0.0))
			var scoperto := float(t[0]) - (float(t[1]) if nome in TIRI_MOSSE else float(t[2]))
			if segnale < 0.18 or scoperto < 0.12 or (int(m.get("danno", 0)) >= 2 and segnale < 0.35):
				ingiuste.append("%s/%s segnale %.2f scoperto %.2f" % [tipo, nome, segnale, scoperto])
	_verifica("difficile ma giusto: ogni colpo della scheda si vede arrivare e lascia scoperti (%d mosse)" % contate,
			contate >= 20 and ingiuste.is_empty(), str(ingiuste))
	# #17-#19: ogni mossa si sblocca per la via normale (veterano fino al livello 7 o ondate 1-4, senza capacità di nemesi).
	var irraggiungibili: Array = []
	var caso := RandomNumberGenerator.new()
	for tipo: String in ["scheletro", "bestione", "mago", "arciere", "saltatore"]:
		var mosse: Dictionary = MosseNemici.di(tipo).get("mosse", {})
		for nome: String in mosse:
			var vista := false
			for livello in range(0, 8):
				for ondata in range(1, 5):
					for semente in 6:
						caso.seed = semente
						if MosseNemici.attive(tipo, livello, ondata, [], caso).has(nome):
							vista = true
			if not vista:
				irraggiungibili.append("%s/%s" % [tipo, nome])
	_verifica("mosse: ognuna si sblocca in una partita normale (veterani fino al livello 7, ondate 1-4)", irraggiungibili.is_empty(),
			str(irraggiungibili))


func _prova_mosse_in_partita(g: Giocatore) -> void:
	# Issue #19: ogni mossa che un nemico sa fare deve comparire nel gioco vero, scelta dal suo cervello e non chiamata a
	# mano. Un nemico che conosce solo le mosse di base più quella da provare combatte chi gioca, che ogni 2,5 s si sposta
	# a una distanza a caso sullo stesso pavimento, a volte addosso attaccando (come chi gioca davvero); la mossa deve
	# partire entro 60 s.
	var caso := RandomNumberGenerator.new()
	caso.seed = 19
	var casse := {}   # i nemici spingono le casse: alla fine si rimettono dov'erano (le prove dopo le danno per ferme)
	for c: Node in get_tree().get_nodes_in_group("casse"):
		casse[c] = (c as Node2D).global_position
	var mai: Array = []
	var provate := 0
	for tipo: String in ["scheletro", "bestione", "mago", "arciere", "saltatore"]:
		var mosse: Dictionary = MosseNemici.di(tipo).get("mosse", {})
		var base: Array = []
		for nome: String in mosse:
			if bool((mosse[nome] as Dictionary).get("base", false)):
				base.append(nome)
		for nome: String in mosse:
			if base.has(nome):
				continue
			provate += 1
			await _sposta(Vector2(560, Stanza.PAVIMENTO), 1)
			var n := _bersaglio_colpi(tipo, 140.0)
			await _fotogrammi(2)
			n.mosse = base + [nome]
			n.stato = Nemico.Stato.INSEGUE
			n.set_physics_process(true)
			var conto := Rapporto.contatore("mossa_" + nome)
			var vista := false
			var stati := {}
			var addosso := false
			for f in 3600:
				g.vita = Giocatore.VITA_MASSIMA
				if is_instance_valid(n):
					stati[n.stato] = int(stati.get(n.stato, 0)) + 1
					n.vita = maxi(n.vita, 50)   # chi gioca attacca ma il nemico non deve morire prima di aver provato tutto
				if f % 150 == 149 and is_instance_valid(n):
					# Prova completa della 0.1.129: lo scheletro era salito su una cassa e da lassù aspettava (chi gioca è sotto
					# di lui) senza mai poter rotolare. La prova vuole la scelta del cervello sul pavimento: lo si rimette giù.
					if n.global_position.y < Stanza.PAVIMENTO - 8.0 and n.tipo not in Nemico.VOLANTI and n.is_on_floor():
						n.global_position = Vector2(clampf(g.global_position.x + (120.0 if g.global_position.x < 740.0 else -120.0), 380.0,
								1100.0), Stanza.PAVIMENTO)
					# Come chi gioca: a volte resta a distanza, a volte va addosso e attacca.
					addosso = caso.randf() < 0.5
					var lato := -1.0 if caso.randf() < 0.5 else 1.0
					var d := caso.randf_range(36.0, 50.0) if addosso else caso.randf_range(30.0, 230.0)
					var x := clampf(n.global_position.x + lato * d, 380.0, 1100.0)
					g.position = Vector2(x, Stanza.PAVIMENTO)
					g.velocity = Vector2.ZERO
					g.verso = 1 if n.global_position.x > x else -1
				if addosso and f % 30 == 0:
					Input.action_press("attacca")
				elif f % 30 == 2:
					Input.action_release("attacca")
				await _fotogrammi(1)
				if Rapporto.contatore("mossa_" + nome) > conto:
					vista = true
					break
				if not is_instance_valid(n) or n.stato == Nemico.Stato.MORTO:
					break
			Input.action_release("attacca")
			if not vista:
				mai.append("%s:%s" % [tipo, nome])
				print("MOSSA MAI VISTA %s:%s stato=%s pos=%s chi gioca=%s mosse=%s stati=%s" % [tipo, nome, n.stato if is_instance_valid(n) else -1,
						n.global_position if is_instance_valid(n) else Vector2.ZERO, g.global_position, n.mosse if is_instance_valid(n) else [], stati])
			if is_instance_valid(n):
				n.queue_free()
			await _fotogrammi(10)
	for c: Node in casse:
		if is_instance_valid(c):
			(c as RigidBody2D).linear_velocity = Vector2.ZERO
			(c as Node2D).global_position = casse[c]
	await _fotogrammi(5)
	g.vita = Giocatore.VITA_MASSIMA
	_verifica("issue #19: ogni mossa dei nemici parte da sola nel gioco vero (scelta dal cervello, chi gioca si muove)",
			mai.is_empty() and provate >= 14, "mai viste: %s su %d" % [mai, provate])


func _prova_mosse_saltatore(g: Giocatore) -> void:
	# Saltatore, il Ghoul (0.1.65, ROADMAP riga 10e): artigliata, tana sotto terra, frenesia.
	var scheda := MosseNemici.di("saltatore")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["saltatore", "saltatore_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			if t.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(t[1]) <= float(t[2]) and float(t[2]) <= float(t[0]) and absf(dur - float(t[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	var caso := RandomNumberGenerator.new()
	caso.seed = 14
	var tutte := MosseNemici.attive("saltatore", 9, 4, ["pelle_dura"], caso)
	var base := MosseNemici.attive("saltatore", 0, 1, [], caso)
	_verifica("ghoul: ogni mossa ha la sua animazione e i tempi stanno nell'animazione",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	_verifica("ghoul: di base balzo e saltello; crescendo artigliata, tana e frenesia (tetto 2, la firma resta)",
			base.size() == 2 and tutte.has("frenesia") and tutte.size() == base.size() + int(scheda.get("tetto", 0))
			and MosseNemici.attive("saltatore", 2, 1, [], caso).has("artigliata")
			and MosseNemici.attive("saltatore", 3, 1, [], caso).has("tana"), "%s / %s" % [base, tutte])
	# Artigliata: da vicino due artigli di fila.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("saltatore", 26.0)
	s.mosse = s.mosse + ["artigliata"]
	await _fotogrammi(2)
	var vita0 := g.vita
	var secondi := Rapporto.contatore("secondi_artigli")
	s.set_physics_process(true)
	s.call("_inizia_attacco", false, false, false, "artigliata")
	var protezione_tolta := false
	for i in 60:
		await _fotogrammi(1)
		if g.vita < vita0 and not protezione_tolta:
			protezione_tolta = true
			g.set("_t_protetto", 0.0)   # dopo un colpo chi gioca è protetto 0,9 s: qui si prova che il secondo artiglio arriva
			g.position.x -= 10.0         # e che col suo passo avanti prende chi arretra
	_verifica("ghoul: l'artigliata colpisce due volte di fila da vicino (il secondo artiglio con un passo avanti)", vita0 - g.vita == 2 and Rapporto.contatore("secondi_artigli") == secondi + 1,
			"vita %d -> %d, secondi artigli %d" % [vita0, g.vita, Rapporto.contatore("secondi_artigli") - secondi])
	s.queue_free()
	await _fotogrammi(20)
	# Tana: sparisce sotto terra (intoccabile, senza corpo), la terra arriva sotto chi gioca, trema ed esce; chi si sposta si salva.
	for scappa in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		s = _bersaglio_colpi("saltatore", 150.0)
		s.mosse = s.mosse + ["tana"]
		await _fotogrammi(2)
		var vita1 := g.vita
		var x0 := s.global_position.x
		s.set_physics_process(true)
		s.call("_inizia_tana")
		var sotto := false
		var intoccabile := false
		var tumulo := false
		var avvicinato := 0.0
		var avvisato := false
		for i in 200:
			await _fotogrammi(1)
			if s.sotto_terra() and not sotto:
				sotto = true
				intoccabile = not s.subisci(1, g.global_position, 50.0, "mischia") and not s.solido() and not s.bersagliabile()
			tumulo = tumulo or is_instance_valid(s.get("_tumulo"))
			if s.sotto_terra():
				avvicinato = maxf(avvicinato, x0 - s.global_position.x)
			if s.tana_punto != Vector2.INF and not avvisato:
				avvisato = true
				if scappa:
					g.position.x -= 70.0
			if avvisato and s.tana_punto == Vector2.INF:
				break
		for i in 20:
			await _fotogrammi(1)
		if scappa:
			_verifica("ghoul: chi si sposta quando la terra trema non è colpito dalla tana", g.vita == vita1 and avvisato, "vita %d -> %d" % [vita1, g.vita])
		else:
			_verifica("ghoul: la tana lo porta sotto terra (intoccabile), la terra arriva sotto chi gioca, trema ed esce mordendo",
					sotto and intoccabile and tumulo and avvicinato > 100.0 and avvisato and vita1 - g.vita == 2 and s.sprite.visible,
					"sotto %s, intoccabile %s, terra %s, avvicinato %.0f px, avviso %s, danno %d" % [sotto, intoccabile, tumulo, avvicinato, avvisato, vita1 - g.vita])
		s.queue_free()
		await _fotogrammi(20)
	# Frenesia: ulula (segnale), poi tre balzi di fila.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	s = _bersaglio_colpi("saltatore", 110.0)
	s.mosse = s.mosse + ["frenesia"]
	await _fotogrammi(2)
	var balzi := Rapporto.contatore("balzi_saltatore")
	s.set_physics_process(true)
	s.call("_inizia_frenesia")
	var ululato := false
	for i in 240:
		await _fotogrammi(1)
		ululato = ululato or s.sprite.animazione == "ulula"
		if s.mossa != "frenesia" and i > 40:
			break
	_verifica("ghoul: la frenesia comincia con l'ululato e fa tre balzi di fila", ululato and Rapporto.contatore("balzi_saltatore") - balzi == 3,
			"ululato %s, balzi %d" % [ululato, Rapporto.contatore("balzi_saltatore") - balzi])
	s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)


func _prova_creature(g: Giocatore) -> void:
	# Creature non umane dai modelli 3D (0.1.66, ROADMAP riga 11a, fase 15.6): granchio, pesce abissale, medusa.
	var mancano: Array = []
	var attese := {"granchio": ["fermo", "cammina", "attacco", "colpito", "morte"],
		"pesce_abissale": ["nuota", "scatto", "slancio", "morso", "colpito", "morte"], "medusa": ["nuota", "punge", "colpito", "morte"]}
	for foglio: String in attese:
		for nome in [foglio, foglio + "_x2"]:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
			if d == null:
				mancano.append(nome)
				continue
			for anim: String in attese[foglio]:
				var a: Dictionary = (d as Dictionary).get("animazioni", {}).get(anim, {})
				if a.is_empty() or (a.get("frame", []) as Array).size() < 1:
					mancano.append("%s:%s" % [nome, anim])
	for f in ["granchio.glb", "pesce_esox.glb", "LICENZA.txt"]:
		if not FileAccess.file_exists("res://sorgenti3d/creature/" + f):
			mancano.append(f)
	var licenza := FileAccess.get_file_as_string("res://sorgenti3d/creature/LICENZA.txt")
	_verifica("creature: fogli con le loro animazioni, modelli CC0 con la licenza", mancano.is_empty() and licenza.contains("CC0"), str(mancano))
	var vasca: Rect2 = Stanza.ACQUE[0]["rett"]
	# Le creature vere della vasca si tolgono: si prova una alla volta.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo in Nemico.ACQUATICI:
			n.remove_from_group("nemici")
			n.queue_free()
	await _fotogrammi(2)
	# Pesce: vede chi nuota, si ferma (la lanterna lampeggia), poi scatta e morde; non esce mai dall'acqua.
	await _sposta(Vector2(625, 1170), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var pesce := _bersaglio_colpi("pesce", 150.0)
	pesce.global_position = Vector2(780, 1205)
	pesce.set("_casa", pesce.global_position)
	pesce.set_physics_process(true)
	var vita0 := g.vita
	var segnale := false
	var segnale_prima := false
	var fuori := 0
	Input.action_press("giu")
	for i in 300:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if pesce.call("assalto_imminente") and String(pesce.get("_assalto")) == "mira":
			segnale = true
		if g.vita < vita0 and not segnale_prima:
			segnale_prima = segnale
		if not vasca.has_point(pesce.global_position):
			fuori += 1
		if g.vita < vita0 and i > 120:
			break
	Input.action_release("giu")
	_verifica("creature: il pesce abissale vede chi nuota, si annuncia con la lanterna e poi morde", g.stato != Giocatore.Stato.MORTO
			and vita0 - g.vita >= 1 and segnale_prima, "vita %d -> %d, segnale prima del morso %s, stato %s" % [vita0, g.vita, segnale_prima, g.stato])
	# Fuori dall'acqua chi gioca non lo interessa; colpito a morte sale a galla e resta nell'acqua.
	await _sposta(Vector2(500, Stanza.PAVIMENTO_SOTTO), 1)
	await _fotogrammi(90)
	var calmo: bool = not pesce.call("assalto_imminente")
	pesce.subisci(10, pesce.global_position + Vector2(-20, 0), 0.0, "tiro")
	var y_colpito := pesce.global_position.y
	var y_morto := pesce.global_position.y
	for i in 320:
		await _fotogrammi(1)
		if not is_instance_valid(pesce):
			break
		y_morto = pesce.global_position.y
		if not vasca.has_point(pesce.global_position):
			fuori += 1
	_verifica("creature: il pesce lascia stare chi è a riva, non esce mai dall'acqua, morto sale a galla", calmo and fuori == 0
			and (y_morto < vasca.position.y + 20.0 or y_morto < y_colpito - 40.0), "calmo %s, fotogrammi fuori %d, y morto %.0f -> %.0f (superficie %.0f)" % [calmo, fuori,
			y_colpito, y_morto, vasca.position.y])
	if is_instance_valid(pesce):
		pesce.queue_free()
	# Medusa: va alla deriva, punge chi la tocca e poi riposa; non è un corpo solido.
	await _sposta(Vector2(625, 1170), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var medusa := _bersaglio_colpi("medusa", 0.0)
	medusa.global_position = Vector2(628, 1160)
	medusa.set("_casa", medusa.global_position)
	medusa.set_physics_process(true)
	vita0 = g.vita
	var punture := Rapporto.contatore("punture_medusa")
	fuori = 0
	for i in 120:
		# Chi resta accanto alla medusa (sotto i tentacoli) viene punto dopo l'avviso; chi si allontana no (vedi sotto).
		g.global_position = medusa.global_position + Vector2(0, 30)
		g.velocity = Vector2.ZERO
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if not vasca.has_point(medusa.global_position):
			fuori += 1
	_verifica("creature: la medusa punge chi la tocca (una volta per volta), non è solida e resta nell'acqua",
			vita0 - g.vita >= 1 and Rapporto.contatore("punture_medusa") > punture and not medusa.solido() and fuori == 0,
			"vita %d -> %d, punture %d, solida %s, fuori %d" % [vita0, g.vita, Rapporto.contatore("punture_medusa") - punture, medusa.solido(), fuori])
	# Chi si allontana durante l'avviso rosso non viene punto.
	await _fotogrammi(90)
	g.vita = Giocatore.VITA_MASSIMA
	var vita_via := g.vita
	medusa.set("_t_riposo", 0.0)
	g.global_position = medusa.global_position + Vector2(0, 30)
	var avvisata := false
	for i in 60:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if medusa.call("avviso_medusa") and not avvisata:
			avvisata = true
			g.global_position = medusa.global_position + Vector2(-110, 30)
		if avvisata:
			g.global_position.x = medusa.global_position.x - 110.0
			g.velocity = Vector2.ZERO
	_verifica("creature: chi si allontana quando la medusa si accende di rosso non viene punto", avvisata and g.vita == vita_via,
			"avviso %s, vita %d -> %d" % [avvisata, vita_via, g.vita])
	medusa.queue_free()
	# Granchio: cammina verso chi gioca, chiude le chele, si ferisce e muore.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var granchio := _bersaglio_colpi("granchio", 110.0)
	await _fotogrammi(1)
	granchio.tattica = "diretto"   # con "attesa" aspetta che chi gioca si scopra: qui chi gioca sta fermo
	granchio.set_physics_process(true)
	vita0 = g.vita
	var attacco := false
	var avvicinato := false
	for i in 360:
		await _fotogrammi(1)
		if granchio.stato == Nemico.Stato.ATTACCO:
			attacco = true
		if absf(granchio.global_position.x - g.global_position.x) < 60.0:
			avvicinato = true
		if attacco and g.vita < vita0:
			break
	var morto := granchio.subisci(20, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(2)
	_verifica("creature: il granchio si avvicina, chiude le chele e muore ai colpi", avvicinato and attacco and vita0 - g.vita >= 1
			and granchio.stato == Nemico.Stato.MORTO, "avvicinato %s, attacco %s, vita %d -> %d, stato %s (%s)" % [avvicinato, attacco, vita0,
			g.vita, granchio.stato, morto])
	granchio.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(2)



func _prova_modo_colpo(g: Giocatore) -> void:
	# Issue #20: chiodi che pungono durante una rotolata (colpo evitato), poi un colpo di mischia: il secondo colpo deve
	# risultare "mischia" nel rapporto, non "chiodi".
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var n := _bersaglio_colpi("scheletro", 30.0)
	await _fotogrammi(2)
	g.set_meta("modo_colpo", "chiodi")
	g.set("_t_protetto", 1.0)   # intoccabile come in una rotolata
	var evitato := not g.subisci(1, g.global_position, 100.0, null)
	g.set("_t_protetto", 0.0)
	var prima: int = (Rapporto.get("_eventi") as Array).size()
	var preso := g.subisci(1, n.global_position, 100.0, n)
	var modo := ""
	var eventi: Array = Rapporto.get("_eventi")
	for i in range(eventi.size() - 1, prima - 1, -1):
		if (eventi[i] as Dictionary).get("tipo", "") == "colpito":
			modo = String((eventi[i] as Dictionary).get("modo", ""))
			break
	_verifica("issue #20: dopo dei chiodi evitati il colpo seguente resta di mischia nel rapporto",
			evitato and preso and modo == "mischia" and not g.has_meta("modo_colpo"), "evitato %s, preso %s, modo %s" % [evitato, preso, modo])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_gigante(g: Giocatore) -> void:
	# Gigante (0.1.70, riga 11c): fatto col manichino Quaternius ingrandito, pugno annunciato dal cremisi, schianto con l'onda.
	var scheda := MosseNemici.di("gigante")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["gigante", "gigante_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome in ["fermo", "cammina", "giro", "colpito", "morte"]:
			if not anims.has(nome):
				mancano.append("%s:%s" % [foglio, nome])
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var t: Array = m.get("tempi", [])
			var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
			if not (float(t[1]) <= float(t[2]) and float(t[2]) <= float(t[0]) and absf(dur - float(t[0])) < 0.15):
				tempi_storti.append("%s %.2f/%s" % [nome, dur, t])
	_verifica("gigante: fogli con tutte le animazioni e tempi delle mosse dentro le animazioni",
			mancano.is_empty() and tempi_storti.is_empty(), "%s %s" % [mancano, tempi_storti])
	var stanze := 0
	for st: Dictionary in Livello.carica("cripta_prova").get("stanze", []):
		for n: Array in st.get("nemici", []):
			if n[0] == "gigante":
				stanze += 1
	_verifica("gigante: c'è una stanza col gigante nel livello di prova", stanze >= 1, str(stanze))
	# Pugno: prima si accende di cremisi (il segnale), poi colpisce forte.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var n := _bersaglio_colpi("gigante", 56.0)
	await _fotogrammi(2)
	g.set("_t_protetto", 0.0)
	var vita0 := g.vita
	n.set_physics_process(true)
	n.call("_inizia_attacco", false, false, false, "colpo")
	var acceso := false
	for i in 80:
		await _fotogrammi(1)
		if g.vita == vita0 and bool(n.get("_contorno_rosso")):
			acceso = true
		if g.vita < vita0:
			break
	_verifica("gigante: il pugno si accende di cremisi prima di colpire e toglie 2 di vita", acceso and vita0 - g.vita == 2,
			"cremisi %s, vita %d -> %d" % [acceso, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(60)
	# Schianto: l'onda prende chi resta a terra, non chi salta.
	for salta in [false, true]:
		await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
		g.vita = Giocatore.VITA_MASSIMA
		g.set("_t_protetto", 0.0)
		n = _bersaglio_colpi("gigante", 130.0)
		await _fotogrammi(2)
		vita0 = g.vita
		n.set_physics_process(true)
		n.call("_inizia_attacco", false, false, false, "mazzata")
		var tempi: Array = MosseNemici.mossa("gigante", "mazzata")["tempi"]
		var saltato := false
		for i in 110:
			await _fotogrammi(1)
			if salta and not saltato and float(n.get("_t_stato")) >= float(tempi[1]) - 0.05:
				saltato = true
				Input.action_press("salta")
		Input.action_release("salta")
		await _fotogrammi(40)
		if salta:
			_verifica("gigante: chi salta lo schianto non è colpito", g.vita == vita0, "vita %d -> %d" % [vita0, g.vita])
		else:
			_verifica("gigante: lo schianto colpisce chi resta a terra", g.vita < vita0, "vita %d -> %d" % [vita0, g.vita])
		n.queue_free()
		await _fotogrammi(30)
	# Muore ai colpi (vita alta: ne servono molti).
	n = _bersaglio_colpi("gigante", 60.0)
	await _fotogrammi(2)
	var vita_g := n.vita
	n.subisci(int(vita_g) + 2, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(2)
	_verifica("gigante: vita alta e muore ai colpi", vita_g >= 12 and n.stato == Nemico.Stato.MORTO, "vita %d, stato %s" % [vita_g, n.stato])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _arpia_sopra(g: Giocatore, dorme: bool = false) -> Nemico:
	var n := Nemico.new()
	n.tipo = "arpia"
	n.evocato = true
	n.dorme = dorme
	n.position = g.global_position + Vector2(84.0, -114.0)
	n.verso = -1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	return n


func _prova_arpia(g: Giocatore) -> void:
	# Arpia (0.1.71, riga 11d): corpo d'uccello Mesh2Motion e testa umana; grido col segnale cremisi, poi picchiata su una
	# linea fissata; risale piano (scoperta); artigli da vicino, piume e doppia picchiata quando cresce.
	var scheda := MosseNemici.di("arpia")
	var mosse: Dictionary = scheda.get("mosse", {})
	var mancano: Array = []
	var tempi_storti: Array = []
	for foglio in ["arpia", "arpia_x2"]:
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		var anims: Dictionary = d.get("animazioni", {})
		for nome in ["dorme", "risveglio", "vola", "colpito", "morte"]:
			if not anims.has(nome):
				mancano.append("%s:%s" % [foglio, nome])
		for nome: String in mosse:
			var m: Dictionary = mosse[nome]
			var anim := String(m.get("animazione", ""))
			if not anims.has(anim):
				mancano.append("%s:%s" % [foglio, anim])
				continue
			var tm: Array = m.get("tempi", [])
			if tm.size() == 3:
				var dur := float((anims[anim]["frame"] as Array).size()) / float(anims[anim]["fps"])
				if not (float(tm[1]) <= float(tm[2]) and float(tm[2]) <= float(tm[0]) and absf(dur - float(tm[0])) < 0.15):
					tempi_storti.append("%s %.2f/%s" % [nome, dur, tm])
	var firme := mosse.keys().filter(func(k: String) -> bool: return (mosse[k] as Dictionary).get("firma", false))
	_verifica("arpia: fogli con tutte le animazioni, tempi dentro le animazioni, una firma",
			mancano.is_empty() and tempi_storti.is_empty() and firme.size() == 1, "%s %s %s" % [mancano, tempi_storti, firme])
	var stanze := 0
	for st: Dictionary in Livello.carica("cripta_prova").get("stanze", []):
		for e: Array in st.get("nemici", []):
			if e[0] == "arpia":
				stanze += 1
	_verifica("arpia: c'è una stanza con l'arpia nel livello di prova", stanze >= 1, str(stanze))
	# Picchiata su chi resta fermo: prima il grido (occhi accesi) per almeno mezzo secondo, poi scende e toglie 2 di vita.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	var n := _arpia_sopra(g)
	await _fotogrammi(2)
	n.tattica = "picchiata"
	var vita0 := g.vita
	var grido := 0
	var occhi := false
	var picchiata := false
	for i in 480:
		await _fotogrammi(1)
		if n.strido_in_corso():
			grido += 1
			var luce: PointLight2D = n.get("_luce_strido")
			if luce != null and luce.energy > 0.5:
				occhi = true
		if n.in_picchiata():
			picchiata = true
		if g.vita < vita0:
			break
	_verifica("arpia: grida con gli occhi accesi prima della picchiata, che toglie 2 di vita",
			grido >= 30 and occhi and picchiata and vita0 - g.vita == 2, "grido %d fotogrammi, occhi %s, picchiata %s, vita %d -> %d" % [grido, occhi, picchiata, vita0, g.vita])
	# Dopo la picchiata risale piano: resta bassa e lenta per un po' (il momento di colpirla).
	var lenta := 0
	for i in 60:
		await _fotogrammi(1)
		if n.get("_fase_volo") == "risale" and n.velocity.length() <= Nemico.ARPIA_RISALITA + 1.0:
			lenta += 1
	_verifica("arpia: dopo la picchiata risale piano", lenta >= 30, "%d fotogrammi lenti" % lenta)
	n.queue_free()
	await _fotogrammi(30)
	# La linea si fissa alla fine del grido: chi si sposta quando parte non viene preso (la picchiata non insegue).
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.tattica = "picchiata"
	vita0 = g.vita
	var spostato := false
	for i in 480:
		await _fotogrammi(1)
		if n.in_picchiata() and not spostato:
			spostato = true
			g.position.x -= 140.0
			g.velocity = Vector2.ZERO
		if spostato and n.get("_fase_volo") == "risale":
			break
	_verifica("arpia: la picchiata non insegue chi si sposta quando parte", spostato and g.vita == vita0,
			"spostato %s, vita %d -> %d" % [spostato, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Artigli: chi le sta sotto viene graffiato, dopo il cremisi.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.position = g.global_position + Vector2(10.0, -40.0)
	n.set("_t_ricarica", 0.0)
	n.set("_fase_volo", "giro")
	vita0 = g.vita
	var artigli := false
	for i in 90:
		n.position = g.global_position + Vector2(10.0, -40.0)
		await _fotogrammi(1)
		if n.mossa == "artigli" and n.stato == Nemico.Stato.ATTACCO:
			artigli = true
		if g.vita < vita0:
			break
	_verifica("arpia: graffia con gli artigli chi le sta sotto", artigli and vita0 - g.vita == 1, "artigli %s, vita %d -> %d" % [artigli, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Piume (cresciuta): un ventaglio di tre piume verso chi gioca.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.mosse.append("piume")
	vita0 = g.vita
	n.call("_inizia_piume")
	var piume := 0
	for i in 120:
		await _fotogrammi(1)
		var ora := 0
		for p: Node in get_tree().get_nodes_in_group("sfere"):
			if (p as Proiettile).tipo == "piuma":
				ora += 1
		piume = maxi(piume, ora)
		if g.vita < vita0:
			break
	_verifica("arpia: le piume partono a ventaglio e feriscono", piume == 3 and g.vita < vita0, "piume %d, vita %d -> %d" % [piume, vita0, g.vita])
	n.queue_free()
	await _fotogrammi(30)
	# Doppia (la firma): mancata la prima picchiata, grida ancora e riparte senza risalire.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	g.set("_t_protetto", 0.0)
	n = _arpia_sopra(g)
	await _fotogrammi(2)
	n.mosse.append("doppia")
	n.tattica = "picchiata"
	var prima := false
	var doppia := false
	for i in 600:
		await _fotogrammi(1)
		if n.in_picchiata() and n.mossa == "picchiata" and not prima:
			prima = true
			g.position.x -= 140.0
			g.velocity = Vector2.ZERO
		if prima and n.strido_in_corso() and n.mossa == "doppia":
			doppia = true
			break
		if prima and n.get("_fase_volo") == "risale":
			break
	_verifica("arpia: mancata la picchiata, grida ancora e ripete (doppia)", prima and doppia, "prima %s, doppia %s" % [prima, doppia])
	n.queue_free()
	await _fotogrammi(30)
	# Appollaiata: dorme, si sveglia vedendo chi gioca, prende il volo; muore ai colpi e cade.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	n = _arpia_sopra(g, true)
	var dormiva := n.stato == Nemico.Stato.DORME   # subito: vedendo chi gioca si sveglia in pochi fotogrammi
	var in_volo := false
	for i in 180:
		await _fotogrammi(1)
		if n.stato == Nemico.Stato.INSEGUE:
			in_volo = true
			break
	_verifica("arpia: dorme appollaiata e prende il volo quando ti vede", dormiva and in_volo, "dormiva %s, in volo %s" % [dormiva, in_volo])
	var y0 := n.global_position.y
	n.subisci(n.vita + 2, g.global_position, 100.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(40)
	_verifica("arpia: muore ai colpi e cade", n.stato == Nemico.Stato.MORTO and n.global_position.y > y0 + 10.0,
			"stato %s, y %.0f -> %.0f" % [n.stato, y0, n.global_position.y])
	n.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)


func _prova_taglio(g: Giocatore) -> void:
	# Riga 12a: i nemici hanno la luce di taglio (un filo freddo sui bordi alti, senza luci), che segue fotogramma e verso.
	var n := _bersaglio_colpi("scheletro", 60.0)
	await _fotogrammi(3)
	n.set_physics_process(true)
	n.sprite.riproduci("cammina", true)
	n.sprite.flip_h = true
	await _fotogrammi(12)
	var t := n.sprite.get_node_or_null("Taglio") as Sprite2D
	var uguale := t != null and t.region_rect == n.sprite.region_rect and t.offset == n.sprite.offset \
			and t.flip_h == n.sprite.flip_h and t.texture == n.sprite.texture
	var senza_luci := t != null and t.material is ShaderMaterial \
			and String((t.material as ShaderMaterial).shader.code).contains("unshaded")
	_verifica("luce di taglio: i nemici hanno il filo chiaro che segue fotogramma e verso, senza luci", uguale and senza_luci,
			"taglio %s, uguale %s, senza luci %s" % [t != null, uguale, senza_luci])
	n.queue_free()
	await _fotogrammi(5)


func _prova_figure_13(g: Giocatore) -> void:
	# Riga 13: i nemici morti si dissolvono in cenere; dopo la rinascita si è in ginocchio e ci si alza al primo comando.
	var n := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(2)
	n.set_physics_process(true)
	n.subisci(n.vita + 3, g.global_position, 80.0, "mischia", {"famiglia": "spada"})
	var scuro := false
	var sparito := false
	var senza_filo := false
	for i in 300:
		await _fotogrammi(1)
		if not is_instance_valid(n):
			sparito = true
			break
		if n.sprite.self_modulate.r < 0.6:
			scuro = true
		var filo := n.sprite.get_node_or_null("Taglio") as CanvasItem
		if i == 40:
			senza_filo = filo == null or filo.modulate.a < 0.05
	_verifica("figure: il nemico morto si scurisce e si dissolve in cenere", scuro and sparito, "scuro %s, sparito %s" % [scuro, sparito])
	_verifica("figure: steso a terra il nemico non ha più il filo chiaro della luce di taglio (riga 48)", senza_filo)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	g.inginocchia(2.0)
	await _fotogrammi(10)
	var in_ginocchio := g.sprite.animazione == "inginocchio"
	await _tieni("destra", 6)
	await _fotogrammi(4)
	_verifica("figure: in ginocchio dopo la rinascita, ci si alza al primo comando", in_ginocchio and g.in_ginocchio <= 0.0
			and g.sprite.animazione != "inginocchio", "in ginocchio %s, poi %s" % [in_ginocchio, g.sprite.animazione])
	_rilascia_tutto()
	await _fotogrammi(10)


func _prova_figure_composte(g: Giocatore) -> void:
	# Figure a più pezzi (0.1.68, ROADMAP riga 11b): il kraken (tentacoli da sotto il pavimento) e l'idra (tre teste).
	var mancano: Array = []
	var attese := {"tentacolo": ["fermo", "sferza", "schianto", "punta", "colpito", "morte"],
		"collo_idra": ["fermo", "morso", "affondo", "colpito", "morte"], "corpo_idra": ["base"]}
	for foglio: String in attese:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % foglio))
		if d == null:
			mancano.append(foglio)
			continue
		for anim: String in attese[foglio]:
			if not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
				mancano.append("%s:%s" % [foglio, anim])
	var licenza := FileAccess.get_file_as_string("res://sorgenti3d/creature/LICENZA.txt")
	_verifica("figure a più pezzi: fogli del tentacolo, del collo e del corpo dell'idra, modello CC0 con la licenza",
			mancano.is_empty() and FileAccess.file_exists("res://sorgenti3d/creature/tentacolo.glb") and licenza.contains("tentacolo"), str(mancano))
	var livello: Dictionary = Livello.carica("cripta_prova")
	var nomi_stanze: Array = (livello.get("stanze", []) as Array).map(func(st: Dictionary) -> String: return String(st["nome"]))
	_verifica("figure a più pezzi: il livello di prova ha la voragine del kraken e la tana dell'idra",
			nomi_stanze.has("voragine") and nomi_stanze.has("tana_idra"), str(nomi_stanze))
	# Idra: tre teste, il corpo non si colpisce finché ne ha una; una testa tagliata ricresce una volta; tutte = morta.
	await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var idra := _bersaglio_colpi("idra", 230.0)
	idra.set_physics_process(true)
	await _fotogrammi(10)
	var teste_all_inizio: int = idra.pezzi_vivi()
	var invulnerabile := not idra.bersagliabile()
	# Chi si avvicina viene morso.
	var vita0 := g.vita
	g.global_position.x = idra.global_position.x - 70.0
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	var morso := g.vita < vita0
	g.global_position.x = idra.global_position.x - 240.0
	g.vita = Giocatore.VITA_MASSIMA
	var testa: Nemico = idra.pezzi_figura[0]
	testa.subisci(10, testa.global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	await _fotogrammi(4)
	var dopo_taglio: int = idra.pezzi_vivi()
	var ricresciute := Rapporto.contatore("teste_ricresciute")
	for i in int(Nemico.RICRESCITA_IDRA * 60.0) + 60:
		await _fotogrammi(1)
	var ricresciuta: bool = idra.pezzi_vivi() == 3 and Rapporto.contatore("teste_ricresciute") == ricresciute + 1
	_verifica("idra: tre teste, corpo invulnerabile, morde chi si avvicina, una testa tagliata ricresce",
			teste_all_inizio == 3 and invulnerabile and morso and dopo_taglio == 2 and ricresciuta,
			"teste %d, invulnerabile %s, morso %s, dopo il taglio %d, ricresciuta %s" % [teste_all_inizio, invulnerabile, morso, dopo_taglio, ricresciuta])
	for n: Variant in idra.pezzi_figura:
		if is_instance_valid(n):
			(n as Nemico).subisci(10, (n as Nemico).global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	for i in 30:
		await _fotogrammi(1)
	_verifica("idra: tagliate tutte le teste insieme, muore", is_instance_valid(idra) and idra.stato == Nemico.Stato.MORTO,
			"stato %s" % (idra.stato if is_instance_valid(idra) else -1))
	await _fotogrammi(200)
	# Kraken: tre tentacoli dal pavimento, invisibile e invulnerabile lui; sferzano chi passa; tagliati tutti, muore.
	await _sposta(Vector2(420, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var kraken := _bersaglio_colpi("kraken", 240.0)
	kraken.set_physics_process(true)
	await _fotogrammi(10)
	var tentacoli: int = kraken.pezzi_vivi()
	# Nascosto nel buco non si vede e non si colpisce; chi sta sopra il buco non lo fa uscire.
	var centrale: Nemico = kraken.pezzi_figura[1]
	g.global_position.x = centrale.global_position.x + 4.0
	await _fotogrammi(40)
	var non_esce_sotto: bool = not centrale.sprite.visible and not centrale.subisci(1, centrale.global_position, 0.0, "mischia")
	g.global_position.x = kraken.global_position.x - 240.0
	await _fotogrammi(10)
	vita0 = g.vita
	g.global_position.x = kraken.global_position.x - 60.0
	for i in 240:
		await _fotogrammi(1)
		if g.vita < vita0:
			break
	var sferzato := g.vita < vita0
	var uscito: bool = centrale.sprite.visible
	for n: Variant in kraken.pezzi_figura:
		if is_instance_valid(n):
			(n as Nemico).emergi()
			await _fotogrammi(2)
			(n as Nemico).subisci(10, (n as Nemico).global_position + Vector2(-20, 0), 0.0, "mischia", {"famiglia": "spada"})
	for i in 30:
		await _fotogrammi(1)
	_verifica("kraken: tre tentacoli, nascosto e invulnerabile, sferza chi passa, muore coi tentacoli",
			tentacoli == 3 and not kraken.sprite.visible and sferzato and kraken.stato == Nemico.Stato.MORTO,
			"tentacoli %d, visibile %s, sferzato %s, stato %s" % [tentacoli, kraken.sprite.visible, sferzato, kraken.stato])
	_verifica("kraken: il tentacolo resta nel buco (e non si colpisce) se chi gioca ci sta sopra, esce quando arriva accanto",
			non_esce_sotto and uscito, "non esce da sotto %s, uscito %s" % [non_esce_sotto, uscito])
	await _fotogrammi(200)
	g.vita = Giocatore.VITA_MASSIMA


func _prova_nemici_acqua_parete(g: Giocatore) -> void:
	# Riga 18b (fase 15.4, issue #16): il Sepolto insegue chi nuota e chi si arrampica, e lo colpisce da lì.
	var mancano: Array = []
	for foglio in ["scheletro", "saltatore"]:
		for nome in [foglio, foglio + "_x2"]:
			var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
			for anim in ["nuota", "arrampica", "colpo_parete"]:
				if d == null or not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
					mancano.append("%s:%s" % [nome, anim])
	_verifica("nemici in acqua e sulla parete: fogli del Sepolto e del ghoul con nuoto, scalata e colpo dalla parete",
			mancano.is_empty(), str(mancano))
	# In acqua: chi gioca nuota fermo, il Sepolto entra, nuota verso di lui e lo colpisce.
	await _sposta(Vector2(625, 1170), 1)
	for i in 30:
		await _fotogrammi(1)
		if g.stato == Giocatore.Stato.NUOTO:
			break
	g.vita = Giocatore.VITA_MASSIMA
	var s := _bersaglio_colpi("scheletro", 110.0)
	s.global_position = g.global_position + Vector2(110.0, -10.0)
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	var vita0 := g.vita
	var nuoto_visto := false
	var in_acqua_sempre := true
	var d0 := absf(s.global_position.x - g.global_position.x)
	var d_min := d0
	for i in 360:
		await _fotogrammi(1)
		g.set("respiro", Giocatore.RESPIRO_MASSIMO)
		if not is_instance_valid(s):
			break
		if i > 10 and not s.in_acqua:
			in_acqua_sempre = false
		if s.sprite.animazione == "nuota":
			if not nuoto_visto:
				await _fotogrammi(20)
				await _scatta("sepolto_nuota")
			nuoto_visto = true
		d_min = minf(d_min, absf(s.global_position.x - g.global_position.x))
		if g.vita < vita0:
			break
	_verifica("nemici in acqua: il Sepolto nuota verso chi nuota e lo colpisce in acqua", nuoto_visto and in_acqua_sempre
			and d_min < d0 - 30.0 and g.vita < vita0, "nuota %s, sempre in acqua %s, distanza %.0f -> %.0f, vita %d -> %d" % [
			nuoto_visto, in_acqua_sempre, d0, d_min, vita0, g.vita])
	if is_instance_valid(s):
		s.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	# Sulla parete: chi gioca è aggrappato in alto sul pozzo; il Sepolto va alla parete, ci salta, sale e colpisce.
	var muro: Dictionary = Stanza.SCALABILI[1]
	var r: Rect2 = muro["rett"]
	var lato := int(muro["lato"])
	await _sposta(Vector2(r.get_center().x - lato * 9.0, r.position.y + 300.0), lato)
	g.set("stamina", Giocatore.STAMINA_MASSIMA)
	g.call("_inizia_arrampicata")
	await _fotogrammi(10)
	var s2 := _bersaglio_colpi("scheletro", 0.0)
	s2.global_position = Vector2(r.get_center().x - lato * 30.0, Stanza.PAVIMENTO_SOTTO)
	await _fotogrammi(2)
	s2.set_physics_process(true)
	s2.call("_cambia", Nemico.Stato.INSEGUE)
	var y0 := s2.global_position.y
	var salito := false
	var colpo_parete := false
	vita0 = g.vita
	for i in 600:
		await _fotogrammi(1)
		g.set("stamina", Giocatore.STAMINA_MASSIMA)
		if not g.aggrappato():
			g.call("_inizia_arrampicata")
		if not is_instance_valid(s2):
			break
		if s2.aggrappato and s2.global_position.y < y0 - 60.0:
			if not salito:
				await _scatta("sepolto_scala")
			salito = true
		if s2.sprite.animazione == "colpo_parete":
			if not colpo_parete:
				await _fotogrammi(5)
				await _scatta("sepolto_colpo_parete")
			colpo_parete = true
		if salito and g.vita < vita0:
			break
	_verifica("nemici sulla parete: il Sepolto si arrampica dietro a chi gioca e lo colpisce dalla parete", salito and colpo_parete
			and g.vita < vita0, "salito %s, colpo dalla parete %s, vita %d -> %d" % [salito, colpo_parete, vita0, g.vita])
	if is_instance_valid(s2):
		s2.queue_free()
	g.call("_stacca", false)
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(30)


func _prova_fuori_dal_mondo() -> void:
	# Controllo dei rapporti (Pixel 0.1.133): 1) i rinforzi chiamati accanto a un muro sottile nascono dalla parte di chi li
	# chiama, su un pavimento (prima a 30 px fissi, anche oltre la parete est del sotterraneo, larga 44 px, dove c'è il
	# vuoto); 2) un nemico che finisce sotto il fondo della stanza torna dove stava in piedi e il rapporto lo conta.
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	var s := _bersaglio_colpi("saltatore", 0.0)
	s.global_position = Vector2(1290.0, Stanza.PAVIMENTO_SOTTO)   # camera est del sotterraneo, contro la parete est
	await _fotogrammi(2)
	var dietro := s.posto_vicino(Vector2(30.0, -4.0), false)   # verso la parete: oltre c'è il vuoto
	var davanti := s.posto_vicino(Vector2(-30.0, -4.0), false)
	_verifica("i rinforzi nascono dalla parte giusta del muro, su un pavimento",
			dietro.x < 1300.0 and absf(dietro.y - (Stanza.PAVIMENTO_SOTTO - 4.0)) < 2.0
			and absf(davanti.x - 1260.0) < 1.0 and absf(davanti.y - (Stanza.PAVIMENTO_SOTTO - 4.0)) < 2.0,
			"verso la parete %s, verso la stanza %s" % [dietro, davanti])
	s.queue_free()
	var c := _bersaglio_colpi("scheletro", 0.0)
	c.global_position = Vector2(1500.0, Stanza.PAVIMENTO)
	await _fotogrammi(1)
	c.set_physics_process(true)
	await _fotogrammi(20)   # in piedi sul pavimento della galleria
	var prima := Rapporto.contatore("nemici_fuori_dal_mondo")
	c.global_position = Vector2(1500.0, Stanza.FONDO_SOTTO + 400.0)   # sotto il fondo, dove non c'è più niente
	await _fotogrammi(3)
	var tornato := is_instance_valid(c) and c.global_position.y <= Stanza.PAVIMENTO + 1.0 and absf(c.global_position.x - 1500.0) < 40.0
	_verifica("un nemico caduto fuori dal mondo torna dove stava in piedi, e il rapporto lo dice",
			tornato and Rapporto.contatore("nemici_fuori_dal_mondo") == prima + 1,
			"posizione %s, conteggio %d -> %d" % [c.global_position if is_instance_valid(c) else Vector2.INF, prima,
			Rapporto.contatore("nemici_fuori_dal_mondo")])
	if is_instance_valid(c):
		c.queue_free()
	for n: Node in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _blocco_di_prova(st: Stanza, x: float, largo: float, alto: float) -> StaticBody2D:
	# Un blocco di pietra solo fisico (senza disegno), appoggiato sul pavimento della cripta.
	var blocco := StaticBody2D.new()
	blocco.collision_layer = Effetti.S_MONDO
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = Vector2(largo, alto)
	forma.shape = rett
	blocco.add_child(forma)
	blocco.position = Vector2(x + largo * 0.5, Stanza.PAVIMENTO - alto * 0.5)
	st.add_child(blocco)
	return blocco


func _prova_bordi_nemici() -> void:
	# Controllo da capo (riga 18): i nemici che scalano si aggrappano ai bordi. 1) Chi gioca sta su un gradino alto 70 px:
	# il Sepolto ci arriva sotto, salta, afferra il bordo e si issa. 2) Un salto corto verso un muro di 110 px: afferra il
	# bordo in aria. 3) Colpito mentre si issa, cade.
	# Niente stanza nuova (le prove dopo usano questa): i nemici si fermano per la prova e poi tornano com'erano.
	var st: Stanza = _principale.stanza
	var fermati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermati.append(n)
	var gradino := _blocco_di_prova(st, 700.0, 120.0, 70.0)
	await _fotogrammi(2)
	var g := _g()
	g.global_position = Vector2(770, Stanza.PAVIMENTO - 70.0)
	g.velocity = Vector2.ZERO
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(10)
	var s := _bersaglio_colpi("scheletro", -170.0)
	s.global_position = Vector2(560, Stanza.PAVIMENTO)
	await _fotogrammi(2)
	s.set_physics_process(true)
	s.call("_cambia", Nemico.Stato.INSEGUE)
	s.set("_ultimo_visto", g.global_position)   # l'ha visto salire sul gradino
	s.set("_ha_ricordo", true)
	var presi := Rapporto.contatore("bordi_presi_dai_nemici")
	var salti := Rapporto.contatore("salti_verso_un_bordo")
	var sopra := false
	var foto := false
	for i in 400:
		await _fotogrammi(1)
		g.global_position = Vector2(770, Stanza.PAVIMENTO - 70.0)   # chi gioca resta sul gradino
		g.velocity = Vector2.ZERO
		g.vita = Giocatore.VITA_MASSIMA
		if s.issata_in_corso() and not foto:
			foto = true
			await _fotogrammi(6)
			await _scatta("sepolto_issata")
		if s.is_on_floor() and s.global_position.y < Stanza.PAVIMENTO - 60.0 and not s.issata_in_corso():
			sopra = true
			break
	_verifica("nemici e bordi: il Sepolto salta verso il gradino di chi gioca, afferra il bordo e ci sale",
			sopra and Rapporto.contatore("salti_verso_un_bordo") > salti and Rapporto.contatore("bordi_presi_dai_nemici") > presi,
			"sopra %s, salti +%d, prese +%d, a %s" % [sopra, Rapporto.contatore("salti_verso_un_bordo") - salti,
			Rapporto.contatore("bordi_presi_dai_nemici") - presi, str(s.global_position.round())])
	s.queue_free()
	gradino.queue_free()
	await _fotogrammi(4)
	# 2) Salto corto contro un muro alto 110: in aria afferra il bordo.
	var muro := _blocco_di_prova(st, 700.0, 120.0, 110.0)
	g.global_position = Vector2(500, Stanza.PAVIMENTO)
	await _fotogrammi(4)
	var s2 := _bersaglio_colpi("scheletro", 0.0)
	s2.global_position = Vector2(700.0 - 8.0, Stanza.PAVIMENTO)
	s2.verso = 1
	await _fotogrammi(2)
	s2.set_physics_process(true)
	s2.call("_cambia", Nemico.Stato.INSEGUE)
	s2.set("_ultimo_visto", Vector2(800, Stanza.PAVIMENTO - 110.0))
	s2.set("_ha_ricordo", true)
	s2.velocity = Vector2(50.0, -390.0)
	var preso := false
	var colpito_cade := false
	for i in 90:
		await _fotogrammi(1)
		g.global_position = Vector2(800, Stanza.PAVIMENTO - 110.0)
		g.velocity = Vector2.ZERO
		if s2.issata_in_corso():
			preso = true
			# 3) Colpito mentre si issa: lascia il bordo e cade.
			s2.subisci(1, s2.global_position + Vector2(-20, -20), 100.0, "mischia", {"devia": true})   # devia: niente parata
			await _fotogrammi(30)
			colpito_cade = not s2.issata_in_corso() and s2.global_position.y > Stanza.PAVIMENTO - 20.0
			break
	_verifica("nemici e bordi: un salto corto afferra il bordo in aria; colpito mentre si issa, cade", preso and colpito_cade,
			"preso %s, colpito e caduto %s, a %s" % [preso, colpito_cade, str(s2.global_position.round())])
	if is_instance_valid(s2):
		s2.queue_free()
	muro.queue_free()
	await _fotogrammi(2)
	# 4) Salito, deve anche saper scendere: sul gradino con chi gioca sotto, scende e lo insegue (prima restava lassù per
	# sempre e la sua ondata non finiva più).
	var gradino2 := _blocco_di_prova(st, 700.0, 120.0, 70.0)
	await _fotogrammi(2)
	var s3 := _bersaglio_colpi("scheletro", 0.0)
	s3.global_position = Vector2(780.0, Stanza.PAVIMENTO - 70.0)
	s3.verso = -1
	await _fotogrammi(2)
	s3.set_physics_process(true)
	s3.call("_cambia", Nemico.Stato.INSEGUE)
	var sceso := false
	for i in 300:
		await _fotogrammi(1)
		g.global_position = Vector2(560, Stanza.PAVIMENTO)
		g.velocity = Vector2.ZERO
		g.vita = Giocatore.VITA_MASSIMA
		s3.set("_ultimo_visto", g.global_position)
		s3.set("_ha_ricordo", true)
		if s3.is_on_floor() and s3.global_position.y > Stanza.PAVIMENTO - 4.0:
			sceso = true
			break
	_verifica("nemici e bordi: salito su un gradino, inseguendo chi sta sotto ne scende", sceso, str(s3.global_position.round()))
	s3.queue_free()
	gradino2.queue_free()
	await _fotogrammi(2)
	for n: Variant in fermati:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	g.vita = Giocatore.VITA_MASSIMA


func _prova_quaderni() -> void:
	# Riga 24 (fase 6.1): le regole si scrivono per situazione e cambiano la scelta; la storia resta; tutto torna dopo
	# un salvataggio (stato e ripristino). Su una memoria di prova (quella vera si rimette com'era).
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.abitudini = {"rotolate": 20.0}   # chi gioca rotola spesso
	var quando := Memoria.situazione()
	for i in 4:
		Memoria.esito_tattica("prova_q", "mossa:alfa", false)
		Memoria.esito_tattica("prova_q", "mossa:beta", true)
	var conti: Dictionary = Memoria.tattiche.get("prova_q", {})
	var regola_letta := int(Memoria.regola("prova_q", quando, "mossa:beta")[1]) == 4
	var caso := RandomNumberGenerator.new()
	var scelte := {"alfa": 0, "beta": 0}
	for i in 200:
		caso.seed = i
		scelte[MosseNemici.preferita(["alfa", "beta"], conti, caso, "prova_q")] += 1
	# In un'altra situazione la regola non vale: si torna ai conti di sempre (qui uguali per le due mosse? no: anche lì beta).
	Memoria.racconta("prova_q", {"esito": "battuto da chi gioca"})
	var storia := (Memoria.quaderno("prova_q")["storia"] as Array).size() == 1 and int(Memoria.quaderno("prova_q")["incontri"]) == 1
	var righe := Memoria.regole_lette("prova_q")
	var in_parole := Memoria.regola_in_parole("prova_q")
	Memoria.battuti_per_tipo["prova_q"] = 3
	var nel_bestiario := (_principale.menu as Menu).testo_bestiario().contains(in_parole)
	_verifica("quaderni: il bestiario dice a parole la regola che funziona meglio (riga 24)", in_parole.contains("rotoli spesso")
			and in_parole.contains("«beta»") and nel_bestiario, in_parole)
	Sogno.riassunto("Sepolto")
	var quaderno_sogno := (Memoria.quaderno("sogno")["storia"] as Array).size() >= 1 \
			and String((Memoria.quaderno("sogno")["storia"] as Array).back().get("caduto_per", "")) == "Sepolto"
	_verifica("quaderni: anche il Sogno ha il suo quaderno (sogni finiti e chi li ha chiusi)", quaderno_sogno)
	var salvato := Memoria.stato()
	Memoria.ripristina_stato({})
	Memoria.ripristina_stato(salvato)
	var tornato := int(Memoria.regola("prova_q", quando, "mossa:beta")[0]) == 4
	Memoria.ripristina_stato(vera)
	_verifica("quaderni: la regola scritta per la situazione si rilegge e fa scegliere la mossa che riesce; storia e regole restano",
			quando == "rotolate" and regola_letta and scelte["beta"] > scelte["alfa"] * 3 and storia and righe.size() == 2 and tornato,
			"situazione %s, scelte %s, righe %s, tornato %s" % [quando, scelte, righe, tornato])


func _prova_osservatori(g: Giocatore) -> void:
	# Controllo da capo (riga 25): un debole che ti vede corre ad avvisare un compagno lontano che non sa niente; il
	# compagno si sveglia solo quando l'altro arriva e grida.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var vedetta := _bersaglio_colpi("scheletro", 140.0)
	var lontano := _bersaglio_colpi("scheletro", 140.0 + Nemico.RICHIAMO + 160.0)
	vedetta.evocato = false
	await _fotogrammi(3)
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	var rng := RandomNumberGenerator.new()
	for semente in 200:
		rng.seed = semente
		if rng.randf() < Nemico.OSSERVATORE_PROB:
			break
	rng.state = rng.state   # (stesso seme ritrovato sotto)
	var scelto := RandomNumberGenerator.new()
	scelto.seed = rng.seed
	vedetta.set("_caso", scelto)
	vedetta.call("_forse_osservatore")
	var parte: bool = vedetta.sta_dando_allarme() and vedetta.get("_da_avvisare") == lontano
	var sveglio_subito := bool(lontano.get("_allertato"))
	vedetta.set_physics_process(true)
	vedetta.call("_cambia", Nemico.Stato.INSEGUE)
	var avvisato := false
	for i in 300:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if bool(lontano.get("_allertato")):
			avvisato = true
			break
	for n: Node in [vedetta, lontano]:
		if is_instance_valid(n):
			n.queue_free()
	_verifica("gruppo: la vedetta corre ad avvisare un compagno lontano, che si sveglia solo quando arriva (riga 25)",
			parte and not sveglio_subito and avvisato, "parte %s, sveglio subito %s, avvisato %s" % [parte, sveglio_subito, avvisato])


func _prova_gruppo(g: Giocatore) -> void:
	# Riga 25 (fase 6.2): il mago cura un compagno ferito; un debole ferito e solo scappa e torna chiamando gli altri;
	# chi è stato abbandonato non risponde al richiamo di chi l'ha lasciato.
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var mago := _bersaglio_colpi("mago", 220.0)
	var ferito := _bersaglio_colpi("scheletro", 160.0)
	await _fotogrammi(3)
	ferito.vita = 1
	mago.set_physics_process(true)
	mago.call("_cambia", Nemico.Stato.FERMO)
	var curato := false
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if mago.mossa == "cura" and i % 20 == 10:
			await _scatta("mago_cura")
		if ferito.vita > 1:
			curato = true
			break
	_verifica("gruppo: il mago cura il compagno ferito", curato, "vita del ferito %d" % ferito.vita)
	for n: Nemico in [mago, ferito]:
		n.queue_free()
	await _fotogrammi(3)
	# Fuga: solo, ferito, scappa; poi chiama un compagno che dormiva lontano.
	var debole := _bersaglio_colpi("scheletro", 60.0)
	var lontano := _bersaglio_colpi("scheletro", 380.0)
	await _fotogrammi(3)
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	debole.evocato = false   # gli evocati non scappano
	debole.vita = 2
	debole.set_physics_process(true)
	debole.call("_cambia", Nemico.Stato.INSEGUE)
	debole.subisci(1, g.global_position, 0.0, "tiro")
	var scappa := debole.in_fuga()
	var x0 := debole.global_position.x
	var richiamato := false
	for i in 240:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if lontano.stato == Nemico.Stato.INSEGUE:
			richiamato = true
			break
	var allontanato := absf(debole.global_position.x - g.global_position.x) > absf(x0 - g.global_position.x) + 20.0
	_verifica("gruppo: il debole ferito e solo scappa, poi torna chiamando gli altri", scappa and allontanato and richiamato,
			"scappa %s, allontanato %s, richiamato %s" % [scappa, allontanato, richiamato])
	# Rivalità: chi è stato abbandonato non risponde.
	lontano.call("_cambia", Nemico.Stato.PATTUGLIA)
	lontano.abbandonato_da.append(debole.get_instance_id())
	debole.call("_chiama_compagni", g)
	_verifica("gruppo: chi è stato abbandonato non risponde al richiamo di chi l'ha lasciato", lontano.stato == Nemico.Stato.PATTUGLIA)
	for n: Nemico in [debole, lontano]:
		if is_instance_valid(n):
			n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _scatta_verso(nome: String, punto: Vector2) -> void:
	# Foto di un punto lontano da chi gioca (solo con --schermate: la telecamera si sposta e torna).
	if _cartella == "" or DisplayServer.get_name() == "headless":
		return
	var g := _g()
	g.camera.position.x = punto.x - g.global_position.x
	g.camera.reset_smoothing()
	await _fotogrammi(3)
	await _scatta(nome)
	g.camera.position.x = 0.0
	g.camera.reset_smoothing()


func _nemico_libero(tipo: String, dove: Vector2, verso: int) -> Nemico:
	# Un nemico vero (col suo cervello), sveglio e di ronda, che non ha ancora visto chi gioca.
	var n := Nemico.new()
	n.tipo = tipo
	n.evocato = true   # niente esperienza né bottino: è solo un controllo
	n.position = dove
	n.verso = verso
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	return n


func _prova_routine_nemici(g: Giocatore) -> void:
	# Riga 58 (issue #25): finché non vedono chi gioca i nemici fanno la loro vita. Si guarda cosa fanno, non come decidono:
	# due Sepolti vicini si fermano uno di fronte all'altro e uno alla volta mostrano la nuvoletta; il ghoul va alle ossa
	# della cripta e ci resta accucciato; appena vedono chi gioca lasciano tutto e gli vanno addosso.
	await _sposta(Vector2(200, Stanza.PAVIMENTO), -1)
	var parlano0 := Rapporto.contatore("nemici_parlano")
	var a := _nemico_libero("scheletro", Vector2(800, Stanza.PAVIMENTO), 1)
	var b := _nemico_libero("scheletro", Vector2(852, Stanza.PAVIMENTO), -1)
	var fermi := 0
	var nuvolette := {}
	var xa := a.global_position.x
	var xb := b.global_position.x
	for i in 420:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		var dx := b.global_position.x - a.global_position.x
		var di_fronte := absf(dx) < 80.0 and (a.verso > 0) == (dx > 0.0) and (b.verso > 0) == (dx < 0.0) \
				and a.sprite.flip_h == (a.verso < 0) and b.sprite.flip_h == (b.verso < 0)
		var immobili := absf(a.global_position.x - xa) < 1.0 and absf(b.global_position.x - xb) < 1.0
		fermi = fermi + 1 if di_fronte and immobili else 0
		xa = a.global_position.x
		xb = b.global_position.x
		for n: Nemico in [a, b]:
			for f: Node in n.get_children():
				if f is Nemico.Fumetto and (f as Node2D).modulate.a > 0.5:
					if nuvolette.size() == 1 and not nuvolette.has(n.get_instance_id()):
						await _scatta_verso("routine_parlano", a.global_position)   # la seconda battuta
					nuvolette[n.get_instance_id()] = true
		if fermi > 120 and nuvolette.size() == 2:
			break
	_verifica("routine: due Sepolti vicini si fermano uno di fronte all'altro e parlano a turno (nuvoletta su tutti e due)",
			fermi > 120 and nuvolette.size() == 2 and Rapporto.contatore("nemici_parlano") > parlano0,
			"fermi di fronte %d fotogrammi, nuvolette su %d, stati %s/%s" % [fermi, nuvolette.size(), a.stato, b.stato])
	# Chi gioca entra in vista: smettono subito e lo inseguono.
	await _sposta(Vector2(a.global_position.x - 70.0, Stanza.PAVIMENTO), 1)
	var reagito := false
	for i in 60:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO] and a.routine == "" and b.routine == "":
			reagito = true
			break
	var nuvoletta_rimasta := false
	for n: Nemico in [a, b]:
		for f: Node in n.get_children():
			nuvoletta_rimasta = nuvoletta_rimasta or (f is Nemico.Fumetto and not f.is_queued_for_deletion())
	_verifica("routine: visto chi gioca, il Sepolto smette di parlare e lo insegue", reagito and not nuvoletta_rimasta,
			"stato %s, routine %s/%s" % [a.stato, a.routine, b.routine])
	for n: Nemico in [a, b]:
		n.queue_free()
	await _fotogrammi(3)
	# Il ghoul e le ossa della cripta (arredo "ossa" vero, non messo dalla prova).
	var ossa: Node2D = null
	for o: Node in get_tree().get_nodes_in_group("ossa"):
		if absf((o as Node2D).global_position.y - Stanza.PAVIMENTO) < 2.0 and (o as Node2D).global_position.x < 1200.0:
			ossa = o
	_verifica("routine: le ossa della cripta sono segnate per il ghoul", ossa != null)
	if ossa == null:
		return
	await _sposta(Vector2(ossa.global_position.x + 560.0, Stanza.PAVIMENTO), 1)
	var mangiano0 := Rapporto.contatore("nemici_mangiano")
	var gh := _nemico_libero("saltatore", ossa.global_position + Vector2(60, 0), -1)
	var accucciato := 0
	var xg := gh.global_position.x
	for i in 480:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		var sopra := absf(gh.global_position.x - ossa.global_position.x) < 20.0
		accucciato = accucciato + 1 if sopra and gh.sprite.animazione == "scava" and absf(gh.global_position.x - xg) < 1.0 else 0
		xg = gh.global_position.x
		if accucciato == 100:
			await _scatta_verso("routine_mangia", gh.global_position)
		if accucciato > 120:
			break
	_verifica("routine: il ghoul va alle ossa e ci resta accucciato a mangiare", accucciato > 120
			and Rapporto.contatore("nemici_mangiano") > mangiano0,
			"accucciato %d fotogrammi, x %d (ossa %d), animazione %s" % [accucciato, gh.global_position.x, ossa.global_position.x, gh.sprite.animazione])
	await _sposta(Vector2(gh.global_position.x + 70.0, Stanza.PAVIMENTO), -1)
	reagito = false
	for i in 60:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if gh.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO] and gh.routine == "":
			reagito = true
			break
	_verifica("routine: visto chi gioca, il ghoul lascia le ossa e lo attacca", reagito, "stato %s" % gh.stato)
	gh.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_nemesi_profonde(g: Giocatore) -> void:
	# Riga 26 (fase 6.3): tre vittorie = capobanda (più vita, più grande, colpisce più forte); battuta con un tiro la nemesi
	# torna con l'occhio ferito (cicatrice visibile, para a volte i tiri); la leggenda sale con le imprese.
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	var s := _bersaglio_colpi("scheletro", 80.0)
	await _fotogrammi(2)
	for i in 3:
		Memoria.nemico_ha_ucciso(s)
		s.nemesi = Memoria.nemesi_per("scheletro")[0]
	var rec: Dictionary = Memoria.nemesi_per("scheletro")[0]
	var capo := String(rec.get("grado", "")) == "capobanda"
	s.queue_free()
	# Battuta con un tiro: ferita all'occhio.
	var s2 := _bersaglio_colpi("scheletro", 80.0)
	s2.nemesi = rec.duplicate()
	await _fotogrammi(2)
	s2.subisci(99, g.global_position, 0.0, "tiro")
	await _fotogrammi(2)
	rec = Memoria.nemesi_per("scheletro")[0] if not Memoria.nemesi_per("scheletro").is_empty() else {}
	var occhio := (rec.get("ferite", []) as Array).has("occhio")
	# Torna: più vita di una nemesi uguale senza grado, cicatrice sul volto.
	var senza := rec.duplicate()
	senza.erase("grado")
	senza["ferite"] = []
	var s3 := _nemesi_di_prova(rec.duplicate(), 80.0)
	var normale := _nemesi_di_prova(senza, 120.0)
	await _fotogrammi(3)
	await _scatta("capobanda")
	var piu_vita := s3.vita >= normale.vita + 4
	var segno := s3.get_node_or_null("Cicatrice_occhio") != null
	var parati := 0
	for i in 40:
		if not s3.subisci(0, g.global_position, 0.0, "tiro"):
			parati += 1
		s3.set("_t_protetto", 0.0)
		s3.call("_cambia", Nemico.Stato.INSEGUE)
	var leggenda0 := Memoria.leggenda()
	Memoria.esecuzioni_totali = 30
	var leggenda1 := Memoria.leggenda()
	for n: Node in [s3, normale]:
		n.queue_free()
	# Controllo da capo (riga 26, "evita il fuoco se l'hai bruciato"): battuta spingendola sugli spuntoni, torna e lì il
	# colpo non è più critico (un normale ne prende 3).
	var s4 := _nemesi_di_prova(rec.duplicate(), 80.0)
	await _fotogrammi(2)
	s4.vita = 50
	s4.critico_ambiente(3, s4.global_position, "spuntoni")
	s4.set("_t_protetto", 0.0)
	s4.vita = 1
	s4.critico_ambiente(3, s4.global_position, "spuntoni")
	await _fotogrammi(2)
	var rec4: Dictionary = Memoria.nemesi_per("scheletro")[0] if not Memoria.nemesi_per("scheletro").is_empty() else {}
	var evita := String(rec4.get("evita", "")) == "spuntoni"
	var s5 := _nemesi_di_prova(rec4.duplicate(), 120.0)
	await _fotogrammi(2)
	var vita5 := s5.vita
	var vendette := Rapporto.contatore("vendette_ambiente")
	s5.critico_ambiente(3, s5.global_position, "spuntoni")
	var non_ci_ricasca := s5.vita == vita5 - 1 and Rapporto.contatore("vendette_ambiente") == vendette + 1
	var detto := Memoria.dettagli_nemesi(rec4).contains("spuntoni")
	s5.queue_free()
	_verifica("nemesi profonde: battuta sugli spuntoni torna e non ci ricasca, e il bestiario lo dice (riga 26)",
			evita and non_ci_ricasca and detto, "evita %s, non ci ricasca %s (vita %d -> %d), detto %s" % [evita, non_ci_ricasca,
			vita5, s5.vita, detto])
	Memoria.ripristina_stato(vera)
	_verifica("nemesi profonde: tre vittorie fanno un capobanda, la ferita resta (cicatrice, para a volte i tiri), la leggenda sale",
			capo and occhio and piu_vita and segno and parati > 3 and parati < 30 and leggenda1 == leggenda0 + 1,
			"capobanda %s, occhio %s, più vita %s, cicatrice %s, parati %d su 40, leggenda %d -> %d" % [capo, occhio, piu_vita, segno,
			parati, leggenda0, leggenda1])


func _nemesi_di_prova(rec: Dictionary, dx: float) -> Nemico:
	# Come _bersaglio_colpi, ma con la nemesi già data prima che entri nella stanza (vita e aspetto si decidono in _ready).
	var n := Nemico.new()
	n.tipo = String(rec.get("tipo", "scheletro"))
	n.nemesi = rec
	n.evocato = true
	n.position = _g().global_position + Vector2(dx, 0.0)
	n.verso = -1 if dx > 0.0 else 1
	n.add_to_group("nemici")
	_principale.stanza.add_child(n)
	n.set_physics_process(false)
	return n


func _prova_impara(g: Giocatore) -> void:
	# Riga 27 (fase 6.4): maestria per tipo (soglie 10/30/80), colpi in più contro chi si conosce, lampo all'inizio dei
	# loro attacchi, abitudini lette senza numeri.
	var vera := Memoria.stato()
	Memoria.ripristina_stato({})
	var m0 := Memoria.maestria("scheletro")
	Memoria.battuti_per_tipo = {"scheletro": 80}
	var m3 := Memoria.maestria("scheletro")
	Memoria.abitudini = {"rotolate": 14.0, "salti": 2.0}
	var lette := Memoria.abitudini_lette()
	var lampi0 := Rapporto.contatore("lampi_maestria")
	var s := _bersaglio_colpi("scheletro", 80.0)
	await _fotogrammi(2)
	s.call("_cambia", Nemico.Stato.ATTACCO)
	var lampo := Rapporto.contatore("lampi_maestria") > lampi0
	s.queue_free()
	# Revisione 62 (10 C-17): i colpi in più contro chi si conosce, misurati nel gioco (cinque colpi di spada senza maestria e
	# con la maestria piena: con la piena qualche punto in più, e il contatore lo dice).
	var aspetto_prima := Equipaggiamento.stato()
	Equipaggiamento.indossa("arma", "spada_viandante")
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var danni_maestria := []
	var maestria_conti := Rapporto.contatore("colpi_da_maestria")
	for battuti in [0, 80]:
		Memoria.battuti_per_tipo = {"scheletro": battuti}
		var bersaglio := _bersaglio_colpi("scheletro", 30.0)
		await _fotogrammi(3)
		bersaglio.vita = 40
		g.set("_resto_maestria", 0.0)
		var arrivati := 0
		for colpo in 5:
			bersaglio.apri_guardia(3.0)
			_rilascia_tutto()
			var vita_prima := bersaglio.vita
			await _tocca("attacca")
			await _fotogrammi(70)
			if bersaglio.vita < vita_prima:
				arrivati += 1
		# Danno medio per colpo arrivato: un colpo che manca il bersaglio non deve decidere l'esito.
		danni_maestria.append(snappedf(float(40 - bersaglio.vita) / maxf(1.0, float(arrivati)), 0.01))
		bersaglio.queue_free()
		await _fotogrammi(2)
	var piu_danno := float(danni_maestria[1]) > float(danni_maestria[0]) and float(danni_maestria[0]) > 0.0 \
			and Rapporto.contatore("colpi_da_maestria") > maestria_conti
	Equipaggiamento.ripristina_stato(aspetto_prima)
	_verifica("impara: contro chi conosci bene i colpi fanno di più", piu_danno, "danno medio per colpo senza / con maestria %s" % [danni_maestria])
	Memoria.ripristina_stato(vera)
	_verifica("impara: la maestria cresce coi nemici battuti, il loro attacco si vede prima, le abitudini si leggono senza numeri",
			m0 == 0 and m3 == 3 and lampo and lette.size() == 1 and String(lette[0]).begins_with("Rotoli spesso") and not String(lette[0]).contains("14"),
			"maestria %d -> %d, lampo %s, lette %s" % [m0, m3, lampo, lette])


func _prova_penitenza(g: Giocatore) -> void:
	# Riga 32 (fase 8.1): dopo l'ultima ondata arriva La Penitenza (barra in basso); a metà vita si inginocchia e si cura;
	# colpita si interrompe e resta scoperta; battuta la barra sparisce.
	var st: Stanza = _principale.stanza
	var mancano: Array = []
	for nome in ["penitenza", "penitenza_x2"]:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://arte/sprite/%s.json" % nome))
		for anim in ["fermo", "cammina", "attacco", "stoccata", "mazzata", "inginocchio", "risveglio", "colpito", "morte"]:
			if d == null or not ((d as Dictionary).get("animazioni", {}) as Dictionary).has(anim):
				mancano.append("%s:%s" % [nome, anim])
	_verifica("penitenza: foglio del cavaliere con tutte le sue animazioni", mancano.is_empty(), str(mancano))
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p := st.chiama_penitenza()
	await _fotogrammi(10)
	await _scatta("penitenza_arriva")
	var hud: Node = _principale.hud
	var barra := String(hud.get("boss_nome")) == "La Penitenza" and is_equal_approx(float(hud.get("boss_vita")), 1.0)
	p.set_physics_process(false)
	p.subisci(p.vita - p._vita_massima / 2, g.global_position, 0.0, "tiro")
	await _fotogrammi(3)
	p.set_physics_process(true)
	await _fotogrammi(40)
	var vita_prima := p.vita
	var giura := float(p.get("_giuramento")) > 0.0
	await _scatta("penitenza_giuramento")
	await _fotogrammi(40)
	var si_cura := p.vita > vita_prima
	p.subisci(1, g.global_position, 0.0, "tiro")
	var interrotta := float(p.get("_giuramento")) <= 0.0 and p.stordito()
	p.subisci(99, g.global_position, 0.0, "tiro")
	await _fotogrammi(5)
	var nascosta := float(hud.get("boss_vita")) < 0.0
	_verifica("penitenza: barra in basso, giuramento a metà vita che cura, colpita si interrompe, battuta la barra sparisce",
			barra and giura and si_cura and interrotta and nascosta, "barra %s, giuramento %s, si cura %s, interrotta %s, nascosta %s" % [
			barra, giura, si_cura, interrotta, nascosta])
	if is_instance_valid(p):
		p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_incastro_alterno() -> void:
	# Prova completa della 0.1.128: uno scheletro in "attesa" alternava arretrare e frenare (camminata, posa da fermo,
	# camminata...) senza spostarsi e la regola anti-incastro si azzerava a ogni posa da fermo: 2 s sul posto.
	var n := Nemico.new()
	n.tipo = "scheletro"
	n.position = Vector2(400, Stanza.PAVIMENTO)
	n.set_physics_process(false)
	_principale.stanza.add_child(n)
	await _fotogrammi(2)
	var prima := Rapporto.contatore("nemici_incastrati")
	var fermato_a := -1
	for i in 90:
		n.sprite.riproduci("cammina" if i % 2 == 0 else "fermo")
		n.velocity.x = -17.0
		n.call("_controlla_incastro", 1.0 / 60.0)
		if Rapporto.contatore("nemici_incastrati") > prima:
			fermato_a = i
			break
	n.queue_free()
	_verifica("incastri: chi alterna camminata e posa da fermo senza spostarsi viene fermato entro un secondo",
			fermato_a >= 0 and fermato_a <= 60, "fermato al fotogramma %d" % fermato_a)


func _prova_ronda_senza_incastri() -> void:
	# Controllo da capo (prova completa 132b: 368 "incastri", quasi tutti ronde normali che si giravano a fine giro e
	# venivano fermate 1,5 s): una ronda libera per 15 s gira avanti e indietro senza contare incastri.
	var g := _g()
	var x_g := g.global_position
	var n := _bersaglio_colpi("granchio", 0.0)
	n.global_position = Vector2(1180, Stanza.PAVIMENTO_SOTTO)
	await _fotogrammi(2)
	n.set_physics_process(true)
	n.call("_cambia", Nemico.Stato.PATTUGLIA)
	var prima := Rapporto.contatore("nemici_incastrati")
	var x_min := n.global_position.x
	var x_max := n.global_position.x
	for i in 900:
		await _fotogrammi(1)
		g.global_position = Vector2(250, Stanza.PAVIMENTO)
		g.velocity = Vector2.ZERO
		x_min = minf(x_min, n.global_position.x)
		x_max = maxf(x_max, n.global_position.x)
	var incastri := Rapporto.contatore("nemici_incastrati") - prima
	_verifica("nemici: una ronda libera gira a fine giro senza contare incastri", incastri == 0 and x_max - x_min > 60.0,
			"incastri %d, ronda da %.0f a %.0f" % [incastri, x_min, x_max])
	n.queue_free()
	g.global_position = x_g
	await _fotogrammi(10)


func _prova_guardia() -> void:
	# Controllo da capo: il balestriere sulla balconata (36 px di ronda) camminava avanti e indietro e la regola
	# anti-incastro lo fermava di continuo (271 "incastri" su 400 in una partita). Ora sta di guardia, fermo nel mezzo.
	_principale.ricomincia_stanza()
	await _fotogrammi(5)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var arciere: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "arciere" and (n as Node2D).global_position.distance_to(Vector2(2622, 352)) < 120:
			arciere = n
	var incastri := Rapporto.contatore("nemici_incastrati")
	for i in 60 * 14:
		await _fotogrammi(1)
		if arciere != null and is_instance_valid(arciere) and arciere.get("_guardia") and absf(arciere.velocity.x) < 1.0 \
				and arciere.sprite.animazione == "fermo":
			break
	_verifica("guardia: il balestriere della balconata sta di guardia invece di camminare sul posto", arciere != null
			and bool(arciere.get("_guardia")) and Rapporto.contatore("nemici_incastrati") - incastri <= 3,
			"guardia %s, incastri nuovi %d" % [arciere.get("_guardia") if arciere != null else null,
			Rapporto.contatore("nemici_incastrati") - incastri])


func _prova_boss(g: Giocatore) -> void:
	# Riga 37: boss come dati, sottotitolo (virtù fatta vizio), fasi, preparazione alle abitudini, alleati, ricompensa
	# e sigillo.
	var st: Stanza = _principale.stanza
	var dati_ok := Boss.e_boss("penitenza") and Boss.sottotitolo("penitenza") == "la Fede fatta Fanatismo" \
			and Boss.fase_per(1.0, [0.5]) == 1 and Boss.fase_per(0.5, [0.5]) == 2 and Boss.fase_per(0.2, [0.66, 0.33]) == 3
	_verifica("boss: voci nei dati, virtù fatta vizio, fasi per soglie di vita", dati_ok, Boss.sottotitolo("penitenza"))
	var abitudini_vere: Dictionary = Memoria.abitudini.duplicate()
	var crescita_vera := Crescita.stato()
	var memoria_boss := Memoria.stato()
	# Controllo da capo (alleanze): una nemesi che ti conosce, perché risponda alla chiamata del boss.
	var da_nemesi := _bersaglio_colpi("arciere", 300.0)
	await _fotogrammi(2)
	var id_prima: Array = Memoria.nemesi.map(func(r: Dictionary) -> String: return str(r.get("id", "")))
	Memoria.nemico_ha_ucciso(da_nemesi)
	da_nemesi.queue_free()
	# Nella prova completa le nemesi di prima possono essere già nella stanza (e non si sdoppiano): conta solo quella nuova
	# (la memoria si rimette com'era alla fine).
	Memoria.nemesi = Memoria.nemesi.filter(func(r: Dictionary) -> bool: return not id_prima.has(str(r.get("id", ""))))
	Memoria.abitudini["tiri"] = 100.0
	await _sposta(Vector2(500, Stanza.PAVIMENTO), 1)
	var p := st.chiama_penitenza()
	await _fotogrammi(10)
	await _scatta("boss_preparato")
	var preparato := p.contromisura == "para_tiri"
	p.set_physics_process(false)
	var parate0 := Rapporto.contatore("parate_del_boss")
	for i in 30:
		p.vita = p._vita_massima
		p.subisci(1, g.global_position, 0.0, "tiro")
	p.vita = p._vita_massima
	await _fotogrammi(2)
	var parate := Rapporto.contatore("parate_del_boss") - parate0
	var evocati0 := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato:
			evocati0 += 1
	p.subisci(p.vita - p._vita_massima / 2, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(6)
	var evocati := -evocati0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato:
			evocati += 1
	await _scatta("boss_alleati")
	var alleata := false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).has_meta("alleata_del_boss") and not (n as Nemico).nemesi.is_empty():
			alleata = true
	_verifica("boss: nella seconda fase la nemesi più forte risponde alla sua chiamata (alleanza)", alleata)
	# Controllo da capo (riga 32): il riflesso. Chi tira (o non rotola né scatta) la trova che para; chi rotola, che schiva.
	_verifica("boss: nella seconda fase copia la difesa da chi gioca (riflesso del Non Narrato)", p.riflesso == "parata"
			and Nemico.RIFLESSI.get("rotolate", "") == "schivata" and p.sprite.ha("parata") and p.sprite.ha("schiva"), p.riflesso)
	_verifica("boss: si prepara alle tue abitudini (para parte dei tiri) e nella seconda fase chiama gli alleati",
			preparato and parate > 5 and parate < 25 and evocati == 2 and p.fase_boss == 2,
			"contromisura %s, parate %d su 30, alleati %d, fase %d" % [p.contromisura, parate, evocati, p.fase_boss])
	var pozioni0 := get_tree().get_nodes_in_group("raccoglibili").size()
	p.subisci(99, g.global_position, 0.0, "mischia", {"rompe": true})
	await _fotogrammi(10)
	var grandi := p.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v.get("taglia", "") == "grande").size()
	var sigillo := Crescita.sigilli.has("penitenza")
	var lasciato := get_tree().get_nodes_in_group("raccoglibili").size() > pozioni0
	_verifica("boss: battuto lascia pozioni grandi ed essenza e spezza il suo sigillo", grandi >= 1 and sigillo and lasciato,
			"grandi %d, sigillo %s" % [grandi, sigillo])
	# Pulizia: alleati, pozioni ed essenza lasciati qui non devono toccare le prove dopo.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if ((n as Nemico).evocato or (n as Nemico).has_meta("alleata_del_boss")) and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	for r: Node in get_tree().get_nodes_in_group("raccoglibili"):
		if (r as Node2D).global_position.distance_to(p.global_position) < 300.0:
			r.queue_free()
	Memoria.ripristina_stato(memoria_boss)
	Memoria.abitudini = abitudini_vere
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _fotogrammi(4)
	# Controllo da capo (riga 14): un boss che sparisce senza morire (stanza nuova) spegne la barra e la musica del boss.
	var via := st.chiama_penitenza()
	await _fotogrammi(20)
	var hud_b := get_tree().get_first_node_in_group("hud")
	var accesa := float(hud_b.get("boss_vita")) >= 0.0
	via.remove_from_group("nemici")
	via.queue_free()
	await _fotogrammi(20)
	_verifica("boss: se sparisce senza morire la barra si spegne e la musica del boss finisce", accesa
			and float(hud_b.get("boss_vita")) < 0.0 and not Suoni.boss_attivo, "accesa %s, vita barra %.2f, musica del boss %s"
			% [accesa, float(hud_b.get("boss_vita")), Suoni.boss_attivo])


func _prova_boss_segreto() -> void:
	# Riga 38: tre frammenti coi loro indizi, la porta coi tre simboli, l'area segreta col Custode, il ritorno.
	var st: Stanza = _principale.stanza
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	st = _principale.stanza
	var frammenti := {}
	var indizi := 0
	var porta: Segreto = null
	for s: Node in get_tree().get_nodes_in_group("segreti"):
		var seg := s as Segreto
		match seg.tipo:
			"frammento":
				frammenti[seg.sigillo] = true
			"lapide":
				if seg.arena == null and seg.testo != "":
					indizi += 1
			"porta":
				porta = seg
	var tre := frammenti.size() == 3 and indizi >= 3 and porta != null
	var chiusa := porta != null and not porta.accesa() and porta.etichetta() == "Tocca"
	Crescita.prendi_sigillo("sigillo_cripta")
	Crescita.prendi_sigillo("sigillo_sotto")
	var due := porta != null and not porta.accesa() and porta.simboli_accesi() == 2
	Crescita.prendi_sigillo("sigillo_torre")
	var aperta := porta != null and porta.accesa() and porta.etichetta() == "Entra"
	_verifica("boss segreto: tre frammenti coi loro indizi, la porta si apre solo coi tre simboli",
			tre and chiusa and due and aperta, "frammenti %s, indizi %d, chiusa %s, due %s, aperta %s" % [frammenti.keys(), indizi, chiusa, due, aperta])
	if porta == null:
		Crescita.ripristina_stato(crescita_vera)
		return
	var g := _g()
	g.position = porta.global_position + Vector2(40, -4)
	g.velocity = Vector2.ZERO
	g.camera.reset_smoothing()
	await _fotogrammi(20)
	await _scatta("porta_dei_sigilli")
	porta.interagisci(g)
	var attesa := 0
	while not _principale.in_area_segreta and attesa < 400:
		await _fotogrammi(1)
		attesa += 1
	while _principale._in_transizione and attesa < 800:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	var custode: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "custode":
			custode = n
	var area_ok: bool = _principale.in_area_segreta and custode != null and _principale.stanza.uscita != null \
			and not _principale.stanza.uscita.aperta
	if custode != null:
		_g().position = custode.global_position + Vector2(-120, -4)
		_g().camera.reset_smoothing()
		await _fotogrammi(30)
		await _scatta("custode")
		custode.set_physics_process(false)
		for i in 12:
			if custode.stato == Nemico.Stato.MORTO:
				break
			custode.subisci(6, _g().global_position, 0.0, "mischia", {"rompe": true, "devia": true})
			await _fotogrammi(8)
	await _fotogrammi(20)
	var battuto := custode != null and custode.stato == Nemico.Stato.MORTO and Crescita.sigilli.has("custode")
	var riaperta: bool = _principale.stanza.uscita != null and _principale.stanza.uscita.aperta
	# Revisione 62 (grave 4): battuto, il Custode non si rialza: nell'area segreta non ci sono ondate. Gli alleati che ha
	# chiamato si tolgono, come se chi gioca li avesse battuti (con loro vivi l'ondata non partirebbe comunque).
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n != custode and (n as Nemico).stato != Nemico.Stato.MORTO:
			n.remove_from_group("nemici")
			n.queue_free()
	await _fotogrammi(360)
	var rialzati: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).stato != Nemico.Stato.MORTO and not (n as Nemico).evocato:
			rialzati.append((n as Nemico).tipo)
	_verifica("boss segreto: battuto, il Custode non si rialza (niente ondate nell'area segreta)", custode != null
			and rialzati.is_empty() and _principale.stanza.ondata == 1, "vivi %s, ondata %d" % [rialzati, _principale.stanza.ondata])
	# Controllo da capo (riga 38): la ricompensa leggendaria (solo dal Custode, mai dai forzieri) e la pagina segreta.
	var leggendaria := Crescita.sbloccato("lama_del_nome")
	# Revisione 62 (10 C-12): la pagina segreta si legge in cima al diario del menu (prima: has_method("apri"), sempre vero).
	var menu_p: Menu = _principale.menu
	menu_p.apri()
	menu_p.mostra_scheda("sogno")
	await _fotogrammi(3)
	var nel_diario := String(((menu_p.get("_info") as Dictionary)["diario"] as Label).text)
	menu_p.chiudi()
	get_tree().paused = false
	var pagina := Crescita.pagina_segreta != "" and nel_diario.begins_with(Crescita.pagina_segreta)
	var mai_nei_forzieri := true
	var caso_f := RandomNumberGenerator.new()
	var sbloccati_prima: Array = Crescita.sbloccati.duplicate()
	Crescita.sbloccati = Crescita.sbloccati.filter(func(x: String) -> bool: return x != "lama_del_nome")
	for i in 80:
		caso_f.seed = i
		if Crescita.trova_oggetto(caso_f) == "lama_del_nome":
			mai_nei_forzieri = false
	Crescita.sbloccati = sbloccati_prima
	_verifica("boss segreto: lascia la Lama del Nome (che i forzieri non danno) e la pagina segreta del diario",
			leggendaria and pagina and mai_nei_forzieri, "lama %s, pagina %s, mai nei forzieri %s" % [leggendaria, pagina, mai_nei_forzieri])
	_verifica("boss segreto: oltre la porta l'area segreta col Custode; battuto, spezza il suo sigillo e il varco si riapre",
			area_ok and battuto and riaperta, "area %s, battuto %s, riaperta %s" % [area_ok, battuto, riaperta])
	var tornato := false
	if riaperta:
		_principale.stanza.uscita.interagisci(_g())
		attesa = 0
		while (_principale.in_area_segreta or _principale._in_transizione) and attesa < 800:
			await _fotogrammi(1)
			attesa += 1
		await _fotogrammi(5)
		tornato = _principale.stanza.livello.is_empty() and absf(_g().global_position.x - porta_x()) < 80.0
	_verifica("boss segreto: il varco riporta davanti alla porta dei sigilli", tornato, str(_g().global_position))
	# Revisione 62 (scelta 7): il Custode una volta per sogno: la porta dorme fino al sogno dopo.
	var porta2: Segreto = null
	for s: Node in get_tree().get_nodes_in_group("segreti"):
		if (s as Segreto).tipo == "porta":
			porta2 = s
	var dorme_ora := porta2 != null and porta2.accesa() and porta2.dorme() and porta2.etichetta() == "Tocca"
	if porta2 != null:
		porta2.interagisci(_g())
	await _fotogrammi(5)
	var resta_fuori: bool = not _principale.in_area_segreta and not _principale._in_transizione
	_principale.sogno += 1
	var sveglia := porta2 != null and not porta2.dorme() and porta2.etichetta() == "Entra"
	_principale.sogno -= 1
	_verifica("boss segreto: battuto il Custode la porta dorme fino al sogno dopo", dorme_ora and resta_fuori and sveglia,
			"dorme %s, resta fuori %s, sveglia al sogno dopo %s" % [dorme_ora, resta_fuori, sveglia])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).evocato and is_instance_valid(n):
			n.remove_from_group("nemici")
			n.queue_free()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func porta_x() -> float:
	return 2030.0 + 40.0


func _prova_finali() -> void:
	# Riga 40: la soglia apre i finali coi sigilli (Il Sogno coi boss, Il Dormiente anche coi segreti), le pagine del
	# finale e i titoli di coda, il ciclo più duro, il colore del finale, il pacchetto per il cloud.
	var crescita_vera := Crescita.stato()
	var colori_veri: Array = Equipaggiamento.trovati.duplicate()
	Crescita.ripristina_stato({})
	var soglia := get_tree().get_first_node_in_group("soglie") as Soglia
	var nessuno := Finale.disponibili().is_empty()
	for s: String in Finale.sigilli_per(["mid", "boss"]):
		Crescita.prendi_sigillo(s)
	var solo_sogno := Finale.disponibili() == ["sogno"]
	for s: String in Finale.sigilli_per(["segreto"]):
		Crescita.prendi_sigillo(s)
	var tutti_e_due := Finale.disponibili() == ["sogno", "dormiente"]
	_verifica("finali: la soglia c'è; Il Sogno coi sigilli dei boss, Il Dormiente anche con quelli dei boss segreti",
			soglia != null and nessuno and solo_sogno and tutti_e_due and not Finale.pagine("dormiente").is_empty(),
			"sogno %s, dormiente %s" % [Finale.sigilli_per(["mid", "boss"]), Finale.sigilli_per(["segreto"])])
	if soglia != null:
		soglia.aggiorna()
		var g := _g()
		g.position = soglia.global_position + Vector2(-50, -4)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(20)
		await _scatta("soglia")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var p0 := d.pagine_mostrate
	await _principale.finale("dormiente", false)
	var pagine_ok := d.pagine_mostrate - p0 == Finale.pagine("dormiente").size()
	var ciclo := Crescita.ciclo == 1 and Crescita.finali.has("dormiente")
	var colore := Equipaggiamento.disponibile(Equipaggiamento.COLORE_FINALE)
	# Revisione 62 (10 C-12): un Sepolto nello stesso punto a ciclo 0 e a ciclo 1 (prima: la formula del gioco copiata, "o" più vita
	# per qualunque motivo).
	var vite := []
	var ciclo_vero := Crescita.ciclo
	for c in [0, ciclo_vero]:
		Crescita.ciclo = c
		var n := Nemico.new()
		n.tipo = "scheletro"
		n.position = Vector2(400, Stanza.PAVIMENTO)
		n.add_to_group("nemici")
		_principale.stanza.add_child(n)
		vite.append(n._vita_massima)
		n.remove_from_group("nemici")
		n.queue_free()
	Crescita.ciclo = ciclo_vero
	var vita_ciclo: bool = int(vite[1]) > int(vite[0])
	_verifica("finali: le pagine del finale e i titoli di coda, poi il ciclo dopo più duro e il colore del finale",
			pagine_ok and ciclo and colore and vita_ciclo, "pagine %s, ciclo %s, colore %s, vita %s" % [pagine_ok, ciclo, colore, vite])
	# Revisione 62 (scelta 4 di Vincenzo): dopo un finale la soglia si richiude; si riapre ribattendo i boss del ciclo.
	var chiusa_dopo := Finale.disponibili().is_empty()
	for s: String in Finale.sigilli_per(["mid", "boss"]):
		Crescita.prendi_sigillo(s)
	var riaperta := Finale.disponibili() == ["sogno"]
	_verifica("finali: dopo un finale la soglia si richiude finché non si ribattono i boss del ciclo", chiusa_dopo and riaperta,
			"chiusa %s, riaperta %s" % [chiusa_dopo, riaperta])
	var pac := Salvataggio.pacchetto()
	var testo := JSON.stringify(pac)
	var riletto: Variant = JSON.parse_string(testo)
	var cartella := "user://prova_cloud"
	var scritto := riletto is Dictionary and Salvataggio.da_pacchetto(riletto, cartella)
	var uguale := scritto and FileAccess.file_exists(cartella.path_join("crescita.cfg")) \
			and FileAccess.get_file_as_string(cartella.path_join("crescita.cfg")) == String((pac["file"] as Dictionary).get("crescita.cfg", ""))
	var rifiuta := not Salvataggio.da_pacchetto({"versione": 99, "file": {}}, cartella)
	_verifica("finali: il pacchetto per il cloud si scrive e si rilegge uguale (formato sconosciuto rifiutato)",
			(pac["file"] as Dictionary).size() >= 2 and uguale and rifiuta and not Salvataggio.invia_al_cloud(pac),
			"file " + str((pac["file"] as Dictionary).keys()))
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Equipaggiamento.trovati = colori_veri
	Equipaggiamento.call("_salva")
	await _fotogrammi(4)
