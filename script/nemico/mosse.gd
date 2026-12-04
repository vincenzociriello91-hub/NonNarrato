extends "res://script/nemico/percezione.gd"
# Nemico: mosse comuni, saltatore, pipistrello, tiratori, mago, arciere, ghoul.

const LANCIO_DURATA := 0.83
const LANCIO_MOMENTO := 0.45
const RICARICA_MAGO := 2.4
const VELOCITA_SFERA := 115.0
const VELOCITA_DARDO := 185.0
const BALZO_DURATA := 0.86
const CARICA_BALZO := 0.2   # il ghoul resta accucciato tanto prima di lanciarsi (il segnale del balzo)
var _t_ombra := 0.0                # passo d'ombra del mago in corso (secondi passati; 0 = no)
var _ombra_meta := Vector2.ZERO    # dove riappare
var _t_passo_ombra := 0.0          # attesa prima del prossimo passo d'ombra
var _t_salto_tiro := 0.0           # arciere: attesa prima del prossimo salto indietro tirando
var _t_chiodi := 0.0               # arciere: attesa prima di gettare altri chiodi
var _t_tana := 0.0
var _t_tana_attesa := 0.0          # attesa prima di scavare di nuovo
var tana_punto := Vector2.INF      # dove sta per uscire (il bot lo legge)
var _tumulo: Node2D                # la terra che si muove sopra di lui
var _strati_tana := 0              # strati di collisione messi da parte mentre è sotto terra
var _cercante: Proiettile          # la sfera che insegue lanciata da questo mago (una alla volta)
var _cercante_pronta := 0.0        # _t_vivo da cui può lanciarne un'altra (scheda: "attesa"; issue #17)

var _lanciato := false
var _secondo := false
var _casa := Vector2.ZERO        # pipistrello: dove torna a volare
var _meta_volo := Vector2.ZERO
var ombra: Ombra                 # ombra corta sul pavimento (macchia e sagome)
var _t_bloccato := 0.0
func portata_pericolo() -> float:
	# Fin dove arriva il colpo in corso (il bot la legge per sapere quando difendersi): la stoccata allunga.
	var base := 92.0 if tipo == "bestione" else 72.0
	if stato == Stato.ATTACCO and mossa == "stoccata":
		base += 50.0
	elif stato == Stato.ATTACCO and mossa == "mazzata":
		base = float(MosseNemici.mossa(tipo, "mazzata").get("raggio", 150.0)) + 10.0
	return base


func _fine_rotolata() -> void:
	if stato == Stato.MORTO:
		return
	Memoria.esito_tattica(tipo, "mossa:rotolata", vita == _vita_rotola)
	velocity.x = 0.0
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null:
		verso = 1 if g.global_position.x > global_position.x else -1   # si gira: è alle spalle di chi gioca
	_verso_mostrato = verso   # niente mezzo giro: si rialza già girato
	_t_ricarica = 0.0         # e colpisce subito


func _saltatore(g: Giocatore, delta: float, dx: float, dy: float, visto: bool) -> void:
	# Ti segue saltando; da vicino ti balza addosso.
	if tattica == "":
		_scegli_tattica()
	if not visto:
		_insegui(g, delta, dx, dy, visto)
		return
	if absf(dx) > 4.0:
		verso = 1 if dx > 0.0 else -1
	if not is_on_floor():
		sprite.riproduci("salto")
		return
	var distanza := absf(dx)
	var pronto := _t_ricarica <= 0.0
	# Sei più in alto e vicino: salta su (le piattaforme si attraversano dal basso).
	if dy < -40.0 and distanza < 150.0 and pronto:
		velocity = Vector2(verso * 90.0, -430.0)
		_t_ricarica = 0.6
		Rapporto.conta("salti_saltatore")
		return
	# Sei più in basso: agguato, ti piomba addosso dal bordo.
	if dy > 40.0 and distanza < 120.0 and tattica == "agguato" and pronto:
		_inizia_balzo(g, true)
		return
	# Mosse cresciute del ghoul (riga 10e): frenesia (firma), tana sotto terra, artigliata da vicino.
	if tipo == "saltatore" and _mosse_del_ghoul(g, dx, dy, distanza, pronto):
		return
	match tattica:
		"zig":
			if pronto and distanza < 150.0 and distanza > 40.0:
				if _t_tattica < 0.8:
					velocity = Vector2(-verso * 110.0, -200.0)   # saltello indietro, poi il balzo
					_t_tattica = 0.8
					_t_ricarica = 0.35
				else:
					_inizia_balzo(g, false)
			elif distanza <= 40.0:
				# Troppo vicino per il saltello: prima ti passava attraverso, coi corpi solidi restava
				# a camminarti contro all'infinito. Ora salta indietro per prendere la rincorsa, o morde.
				if pronto and absf(dy) < 60.0:
					velocity = Vector2(-verso * 140.0, -220.0)
					_t_tattica = 0.8
					_t_ricarica = 0.35
				else:
					velocity.x = 0.0
					sprite.riproduci("fermo")
			else:
				_cammina(float(_dati["corsa"]))
		_:
			if pronto and distanza < 140.0 and distanza > 30.0 and absf(dy) < 60.0:
				_inizia_balzo(g, false)
			elif distanza > 30.0:
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_balzo(g, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")


func _balzo(g: Giocatore) -> void:
	if tipo in SALTANO and _spinta_balzo != Vector2.ZERO:
		velocity.x = 0.0
		if _t_stato < CARICA_BALZO:
			return   # accucciato: sta per lanciarsi
		velocity = _spinta_balzo
		_spinta_balzo = Vector2.ZERO
		_deforma(Vector2(-0.12, 0.14))
	if _t_stato > 0.08 + (CARICA_BALZO if tipo in SALTANO else 0.0):
		var danno := 2 if tipo == "mimic" else 1
		if mossa == "frenesia" and _salti_frenesia <= 1:
			danno = int(MosseNemici.mossa(tipo, "frenesia").get("danno_ultimo", 2))   # l'ultimo balzo della frenesia morde forte
		_colpisci_a_contatto(g, danno, 200.0 if tipo == "mimic" else 170.0)
	if is_on_floor() and _t_stato > 0.12 + (CARICA_BALZO if tipo in SALTANO else 0.0):
		velocity.x = move_toward(velocity.x, 0.0, 30.0)
		if tipo == "saltatore":
			_scosta_da_chi_gioca(g)   # a terra non scivola dentro chi gioca
	if _t_stato >= BALZO_DURATA and (is_on_floor() or in_acqua):   # 03 C-04: in acqua non tocca mai terra
		_in_balzo = false
		_verifica_attacco()
		_scosta_da_chi_gioca(g)
		if mossa == "frenesia" and _salti_frenesia > 1 and g != null and g.stato != Giocatore.Stato.MORTO:
			_salti_frenesia -= 1   # frenesia: subito un altro balzo
			verso = 1 if g.global_position.x > global_position.x else -1
			_deforma(Vector2(0.1, -0.1))
			_inizia_balzo(g, false)
			return
		_scosta_da_chi_gioca(g)   # atterrando non resta dentro chi gioca
		if mossa == "frenesia":
			mossa = "colpo"
			_salti_frenesia = 0
			_t_pausa = 0.6   # dopo la frenesia resta scoperto più a lungo
		_t_ricarica = maxf(0.3, 0.8 - 0.08 * potere) + (0.4 if tipo == "mimic" else 0.0)
		_t_pausa = 0.7 if tipo == "mimic" else 0.35   # atterrato: scoperto (il mimic pesa: ci mette di più)
		_cambia(Stato.INSEGUE)


# ------------------------------------------------------------------ pipistrello

func _pipistrello(g: Giocatore, delta: float, dx: float, dy: float, allerta: bool) -> void:
	if stato == Stato.DORME:
		velocity = Vector2.ZERO
		if g != null and ((absf(dx) < 110.0 and absf(dy) < 220.0 and _vede(g)) or (allerta and absf(dx) < 160.0)):
			stato = Stato.INSEGUE
			_fase_volo = "giro"
			_bersaglio.set_deferred("monitorable", true)
			_ombra.visible = true
			sprite.riproduci("vola")
			velocity = Vector2(0, 60)
			Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})
		return
	_t_senza_vista = 0.0 if allerta else _t_senza_vista + delta
	if g == null or (_t_senza_vista > 3.0 and _fase_volo == "giro"):
		# Non ti vede da un po': torna a girare attorno a dove dormiva.
		sprite.riproduci("vola")
		_vola_verso(_casa + Vector2(sin(_t_tattica * 1.3) * 40.0, cos(_t_tattica * 2.1) * 12.0), 60.0, delta)
		return
	stato = Stato.INSEGUE
	if tattica == "":
		_scegli_tattica()
	var corpo := g.global_position + Vector2(0, -22)
	match _fase_volo:
		"scende":
			sprite.riproduci("picchiata")
			velocity = velocity.move_toward((_meta_volo - global_position).normalized() * float(_dati["corsa"]), 900.0 * delta)
			_colpisci_a_contatto(g, 1, 120.0)
			if _t_stato > 0.9 or global_position.distance_to(_meta_volo) < 8.0 or _colpo_dato or is_on_floor() or is_on_wall():
				_fase_volo = "risale"
				_cambia(Stato.INSEGUE)
				_verifica_attacco()
		"risale":
			sprite.riproduci("vola")
			var su := Vector2(global_position.x - verso * 40.0, corpo.y - 80.0)
			_vola_verso(su, 110.0, delta)
			if global_position.y < corpo.y - 70.0 or _t_stato > 1.2:
				_fase_volo = "giro"
				_t_ricarica = maxf(0.6, 1.4 - 0.15 * potere)
				_cambia(Stato.INSEGUE)
		_:
			sprite.riproduci("vola")
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			# Si tiene sopra di te, un po' di lato; con "aggira" va dalla parte dove non guardi.
			var lato := -g.verso if tattica == "aggira" else (-1 if dx > 0.0 else 1)
			var posto := corpo + Vector2(lato * 46.0, -74.0 + sin(_t_tattica * 3.0) * 6.0)
			_vola_verso(posto, 95.0 * (1.0 + 0.1 * potere), delta)
			# Se il posto è irraggiungibile (sotto un soffitto) non resta a girare per sempre: scende lo stesso.
			if global_position.distance_to(posto) >= 40.0:
				_t_bloccato += delta
			else:
				_t_bloccato = 0.0
			var pronto := _t_ricarica <= 0.0 and (global_position.distance_to(posto) < 40.0 or _t_bloccato > 1.2)
			var scoperto := _t_finestra > 0.0 or g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.TIRO, Giocatore.Stato.USA, Giocatore.Stato.CARICA]
			if pronto and (tattica != "attesa" or scoperto or _t_tattica > 3.0):
				_fase_volo = "scende"
				_colpo_dato = false
				_meta_volo = corpo + Vector2(g.velocity.x * 0.25, 4.0)
				_t_bloccato = 0.0
				_cambia(Stato.INSEGUE)
				Rapporto.conta("picchiate_pipistrello")


func _vola_verso(dove: Vector2, velocita_voluta: float, delta: float) -> void:
	var d := dove - global_position
	var voluta := d.normalized() * minf(velocita_voluta, d.length() * 4.0)
	velocity = velocity.move_toward(voluta, 500.0 * delta)


# ------------------------------------------------------------------ tiratori (mago, arciere)

func _tiratore(g: Giocatore, dx: float, dy: float, visto: bool, delta: float) -> void:
	velocity.x = 0.0
	sprite.riproduci("fermo")
	if not visto or g == null:
		_t_senza_vista += delta
		if _t_senza_vista > 2.0:
			_t_senza_vista = 0.0
			_cambia(Stato.PATTUGLIA)
		return
	_t_senza_vista = 0.0
	if absf(dx) > 4.0:
		verso = 1 if dx > 0.0 else -1
	# Tiene le distanze: se ti avvicini troppo sulla sua quota, arretra (il mago cresciuto sparisce e riappare lontano).
	if absf(dx) < (90.0 if tipo == "arciere" else 70.0) and absf(dy) < 30.0:
		if tipo == "mago" and ha_mossa("passo_ombra") and _t_passo_ombra <= 0.0 and _inizia_passo_ombra(g):
			return
		if tipo == "arciere" and ha_mossa("salto_indietro") and _t_salto_tiro <= 0.0 and _inizia_salto_tiro(g):
			return
		verso = -verso
		_cammina(float(_dati["passo"]) * 1.4)
		verso = -verso
	if tipo == "arciere" and _dietro_al_compagno(g, dx):
		return   # si sposta dietro a chi tiene chi gioca a distanza (riga 25)
	if tipo == "mago" and _t_ricarica <= 0.0 and _t_cura <= 0.0 and _inizia_cura():
		return
	if _t_ricarica <= 0.0:
		if tattica == "" or _caso.randf() < 0.35:
			_scegli_tattica()
		_lanciato = false
		_secondo = false
		mossa = "raffica" if tattica == "raffica" else "sfera"
		if tipo == "mago":
			mossa = _mossa_del_mago(g, dx, dy)
		elif tipo == "arciere":
			mossa = _mossa_dell_arciere(g, dx, dy)
		_cambia(Stato.LANCIA)
		sprite.riproduci(String(MosseNemici.mossa(tipo, mossa).get("animazione", "lancia")), true)
		if mossa == "colonna":
			_inizia_colonna(g)
		elif mossa == "mira":
			_inizia_mira(g)


func _lancia(g: Giocatore) -> void:
	if tipo == "arciere" and mossa == "salto_indietro":
		_salto_tiro(g)   # in volo all'indietro: la velocità resta
		return
	velocity.x = 0.0
	if tipo == "arciere" and mossa == "chiodi":
		_getta_chiodi(g)
		return
	if tipo == "arciere" and mossa == "mira":
		_mira(g)
		return
	if tipo == "mago" and mossa == "colonna":
		_colonna(g)
		return
	if tipo == "mago" and mossa == "cura":
		_cura()
		return
	var momento := LANCIO_MOMENTO
	var durata := LANCIO_DURATA
	if tipo == "mago" and mossa == "sfera_cercante":
		var tempi_m := MosseNemici.tempi(tipo, mossa)
		durata = float(tempi_m[0])
		momento = float(tempi_m[1])
	if tipo == "mago" and not _luce_data:
		# Il segnale dei tiri: la luce cresce dove partirà il colpo (sulla mano; per la sfera che insegue sulla punta
		# del bastone, che resta ferma in avanti mentre la luce si raccoglie).
		_luce_data = true
		var ferma := float(MosseNemici.mossa(tipo, mossa).get("punta_ferma", 0.0))
		_raccogli_luce(PUNTA_RICHIAMO if mossa == "sfera_cercante" else MANO_LANCIO, momento - ferma, ferma)
	if not _lanciato and _t_stato >= momento:
		_lanciato = true
		if mossa == "sfera_cercante":
			_lancia_cercante(g)
		else:
			_tira(g)
	if tipo == "arciere" and tattica == "doppio" and _lanciato and not _secondo and _t_stato >= LANCIO_MOMENTO + 0.22:
		_secondo = true
		_tira(g)
	if _t_stato >= durata:
		var ricarica := RICARICA_MAGO * (1.0 - 0.06 * potere) * (1.0 - 0.03 * _forza)
		if tipo == "mago" and tattica == "raffica":
			ricarica += 0.8
		elif tipo == "arciere":
			ricarica = 2.6 * (1.0 - 0.06 * potere) * (1.0 - 0.03 * _forza) + (0.7 if tattica == "doppio" else 0.0)
		_t_ricarica = ricarica * (0.6 if _furioso else 1.0)
		_cambia(Stato.FERMO)


func _tira(g: Giocatore, etichetta: String = "") -> void:
	var da := global_position + Vector2(verso * 16.0, -30.0 if tipo == "arciere" else -34.0)
	var velocita := (VELOCITA_DARDO if tipo == "arciere" else VELOCITA_SFERA) * (1.0 + 0.05 * potere)
	var mira := da + Vector2(verso * 100.0, 0.0)
	if g != null:
		mira = g.global_position + Vector2(0.0, -22.0)
		if tattica == "anticipo":
			# Mira dove andrai, non dove sei.
			var tempo := da.distance_to(mira) / velocita
			mira += Vector2(g.velocity.x, clampf(g.velocity.y, -200.0, 200.0)) * tempo * 0.85
	var direzione := (mira - da).normalized()
	var arco := Proiettile.gravita_di("freccia") if tipo == "arciere" else 0.0
	var angoli := [0.0]
	if tipo == "mago" and tattica == "raffica":
		angoli = [-0.2, 0.0, 0.2]
	for a: float in angoli:
		var colpo := Proiettile.new()
		colpo.tipo = "freccia" if tipo == "arciere" else "sfera"
		colpo.position = da
		colpo.velocita = direzione.rotated(a) * velocita
		if arco > 0.0:
			colpo.velocita = Proiettile.lancio(da, mira, velocita, arco)   # la freccia cade: si mira più in alto
		colpo.autore = self
		colpo.tattica = etichetta if etichetta != "" else tattica
		get_parent().add_child(colpo)
	Suoni.suona("dardo" if tipo == "arciere" else "sfera_nemica", da, -3.0, 0.85 if tipo == "arciere" else 1.0)
	if tipo == "arciere":
		Suoni.suona("dardo_nemico", da)  # solo didascalia (nessun file con questo nome)
	Rapporto.conta("dardi_nemici" if tipo == "arciere" else "magie_lanciate")


func esito_sfera(tattica_sfera: String, colpito: bool) -> void:
	if tattica_sfera.begins_with("mossa:"):
		Memoria.esito_tattica(tipo, tattica_sfera, colpito)   # mosse cresciute (salto indietro, chiodi, tiro mirato)
		return
	if tattica_sfera == "cercante":
		Memoria.esito_tattica(tipo, "mossa:sfera_cercante", colpito)
		return
	Memoria.esito_tattica(tipo, tattica_sfera, colpito)
	if tipo == "mago":
		Memoria.esito_tattica(tipo, "mossa:" + ("raffica" if tattica_sfera == "raffica" else "sfera"), colpito)
	elif tipo == "arciere":
		Memoria.esito_tattica(tipo, "mossa:" + ("doppio" if tattica_sfera == "doppio" else "dardo"), colpito)


# ------------------------------------------------------------------ mosse del mago (ROADMAP riga 10c, issue #16)
# Eremita: sfere e raffica di base; crescendo il passo d'ombra (sparisce quando gli vai addosso e riappare lontano),
# la sfera che insegue (lenta, si spezza con un colpo) e la colonna di luce (firma: un segno a terra sotto chi gioca,
# che lo segue per un attimo e poi si ferma; poco dopo la colonna esce da terra).

const OMBRA_SPARISCE := 0.36   # secondi per svanire (si accuccia, poi sbiadisce: il segnale)
const OMBRA_ASSENTE := 0.3     # secondi senza corpo
const OMBRA_RIAPPARE := 0.3    # secondi per tornare (accucciato che si rialza); poi aspetta un attimo prima di tirare
const SIGILLO := Color(0.66, 0.76, 0.86)   # azzurro spento della colonna e del suo sigillo (non l'accento)
const COLONNA_LARGA := 40.0   # poco più del corpo di chi gioca: la zona che fa male si legge
const COLONNA_ALTA := 150.0


func in_ombra() -> bool:
	return _t_ombra > 0.0


func _mossa_del_mago(g: Giocatore, dx: float, dy: float) -> String:
	# Le sfere di base restano la scelta più comune; fra le mosse grandi sceglie quella che ha funzionato di più
	# (a volte una a caso, per imparare).
	var base := "raffica" if tattica == "raffica" else "sfera"
	var candidate: Array = [base]
	if ha_mossa("colonna") and _t_firma <= 0.0 and g != null and g.is_on_floor() and absf(dx) < 260.0 and absf(dy) < 120.0:
		candidate.append("colonna")
	if ha_mossa("sfera_cercante") and not is_instance_valid(_cercante) and _t_vivo >= _cercante_pronta:
		candidate.append("sfera_cercante")
	if candidate.size() == 1 or _caso.randf() < 0.4:
		return base   # issue #19: niente più dose (la 0.1.67 la abbassava al 45%)
	if candidate.has("colonna") and _caso.randf() < 0.5:
		return "colonna"   # la firma, quando c'è l'occasione (prima vinceva sempre la sfera che insegue: colonna usata 1 volta su 15)
	return MosseNemici.preferita(candidate, Memoria.tattiche.get(tipo, {}), _caso, tipo)


func _pavimento_sotto(punto: Vector2) -> Vector2:
	var domanda := PhysicsRayQueryParameters2D.create(punto + Vector2(0.0, -30.0), punto + Vector2(0.0, 60.0),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	var esito := get_world_2d().direct_space_state.intersect_ray(domanda)
	return Vector2.INF if esito.is_empty() else (esito["position"] as Vector2)


func _nella_pietra(punto: Vector2) -> bool:
	var domanda := PhysicsPointQueryParameters2D.new()
	domanda.position = punto
	domanda.collision_mask = Effetti.S_MONDO
	return not get_world_2d().direct_space_state.intersect_point(domanda, 1).is_empty()


func _posto_per_ombra(g: Giocatore) -> Vector2:
	# Dove riapparire: sullo stesso piano, lontano da chi gioca (prima dalla sua parte, poi alle sue spalle), in vista,
	# fuori dalla pietra e dalle trappole.
	var via := signf(global_position.x - g.global_position.x)
	if via == 0.0:
		via = float(-verso)
	var spazio := get_world_2d().direct_space_state
	for lato: float in [via, -via]:
		for distanza: float in [160.0, 130.0, 100.0]:
			var p := _pavimento_sotto(Vector2(g.global_position.x + lato * distanza, global_position.y))
			if p == Vector2.INF or absf(p.y - global_position.y) > 40.0:
				continue
			if _nella_pietra(p + Vector2(0.0, -20.0)) or _nella_pietra(p + Vector2(0.0, -40.0)):
				continue
			var vista := PhysicsRayQueryParameters2D.create(g.global_position + Vector2(0.0, -22.0), p + Vector2(0.0, -22.0), Effetti.S_MONDO)
			if not spazio.intersect_ray(vista).is_empty():
				continue
			var in_trappola := false
			for t: Node in get_tree().get_nodes_in_group("trappole"):
				if t.has_method("zona") and (t.zona() as Rect2).grow(12.0).has_point(p + Vector2(0.0, -4.0)):
					in_trappola = true
					break
			if not in_trappola:
				return p
	return Vector2.INF


func _fumo(dove: Vector2) -> void:
	# Fumo d'ombra: chiazze scure viola-nere di grandezze diverse che si gonfiano, qualche bordo più chiaro.
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -22.0), Color(0.14, 0.11, 0.18, 0.92), 16, 40.0, 0.6, -25.0, false, 2.6)
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -16.0), Color(0.24, 0.2, 0.3, 0.85), 16, 55.0, 0.5, -35.0, false, 1.7)
	Effetti.scoppio(get_parent(), dove + Vector2(0.0, -20.0), Color(0.5, 0.48, 0.58, 0.7), 8, 70.0, 0.35, -20.0, false, 1.0)


func _inizia_passo_ombra(g: Giocatore) -> bool:
	var meta := _posto_per_ombra(g)
	if meta == Vector2.INF:
		_t_passo_ombra = 1.0   # nessun posto buono: per ora arretra a piedi
		return false
	var dati_m := MosseNemici.mossa(tipo, "passo_ombra")
	_t_passo_ombra = float(dati_m.get("attesa", 4.0))
	_ombra_meta = meta
	_t_ombra = 0.0001
	_ombra_sparito = false
	velocity.x = 0.0
	sprite.riproduci(String(dati_m.get("animazione", "svanisce")), true)
	_fumo(global_position)
	Suoni.suona("sfera_nemica", global_position, -6.0, 0.5)
	Suoni.suona("ombra", global_position)   # solo didascalia
	Rapporto.conta("mossa_passo_ombra")
	return true


func _passo_ombra(delta: float) -> void:
	if not _ombra_sparito and stato in [Stato.COLPITO, Stato.MORTO]:
		_t_ombra = 0.0   # colpito mentre svaniva: resta dov'è
		sprite.modulate.a = 1.0
		return
	_t_ombra += delta
	velocity.x = 0.0
	if not _ombra_sparito:
		sprite.modulate.a = clampf(1.0 - (_t_ombra - OMBRA_SPARISCE * 0.4) / (OMBRA_SPARISCE * 0.6), 0.0, 1.0)
		if _t_ombra >= OMBRA_SPARISCE:
			_ombra_sparito = true
			sprite.visible = false
			_ombra.visible = false
			_bersaglio.set_deferred("monitorable", false)
			Effetti.scoppio(get_parent(), _ombra_meta + Vector2(0.0, -14.0), Color(0.18, 0.14, 0.22, 0.7), 8, 18.0, OMBRA_ASSENTE + 0.2,
					-15.0, false, 1.6)   # un fumo debole dove riapparirà: si capisce dove guardare
			global_position = _ombra_meta
			velocity = Vector2.ZERO
		return
	if _t_ombra < OMBRA_SPARISCE + OMBRA_ASSENTE:
		return
	if not sprite.visible:
		sprite.visible = true
		_ombra.visible = true
		_bersaglio.set_deferred("monitorable", true)
		_fumo(global_position)
		var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
		if g != null:
			verso = 1 if g.global_position.x > global_position.x else -1
			_verso_mostrato = verso
			sprite.flip_h = verso < 0
	var t := _t_ombra - OMBRA_SPARISCE - OMBRA_ASSENTE
	sprite.modulate.a = clampf(t / (OMBRA_RIAPPARE * 0.5), 0.0, 1.0)
	sprite.posa("svanisce", clampf(1.0 - t / OMBRA_RIAPPARE, 0.0, 1.0))   # riappare accucciato e si rialza
	if t >= OMBRA_RIAPPARE:
		sprite.riproduci("fermo", true)
		_t_ombra = 0.0
		_ombra_sparito = false
		sprite.modulate.a = 1.0
		_t_ricarica = maxf(_t_ricarica, 0.45)   # appena riapparso non tira subito: si ha il tempo di girarsi
		_cambia(Stato.FERMO)


# Punte misurate sui fogli (pixel rossi della punta del bastone rispetto ai piedi, verso 1).
const PUNTA_RICHIAMO := Vector2(30.0, -46.0)   # bastone spinto avanti nel richiamo
const PUNTA_EVOCA := Vector2(12.0, -48.0)      # bastone alzato nell'evoca
const MANO_LANCIO := Vector2(16.0, -34.0)      # mano che lancia la sfera


func _raccogli_luce(dove: Vector2, durata: float, ritardo: float = 0.0) -> void:
	# Il segnale dei tiri del mago: una luce che cresce dove partirà il colpo, con granelli che ci convergono.
	var punto := Vector2(dove.x * verso, dove.y)
	var luce := Polygon2D.new()
	luce.polygon = Proiettile.cerchio(6.0)
	luce.color = Proiettile.COLORE.lerp(Color.WHITE, 0.5)
	luce.material = Effetti.materiale_luminoso()
	luce.light_mask = 0
	luce.position = punto
	luce.z_index = 3
	luce.scale = Vector2.ONE * 0.3
	luce.visible = ritardo <= 0.0
	add_child(luce)
	var tw := luce.create_tween()
	if ritardo > 0.0:
		tw.tween_interval(ritardo)
		tw.tween_callback(func() -> void: luce.visible = true)
	tw.tween_property(luce, "scale", Vector2.ONE, durata * 0.9)
	tw.tween_property(luce, "modulate:a", 0.0, durata * 0.1 + 0.05)
	tw.tween_callback(luce.queue_free)
	var granelli := CPUParticles2D.new()
	granelli.amount = Effetti.quantita(10)
	granelli.lifetime = 0.3
	granelli.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	granelli.emission_sphere_radius = 16.0
	granelli.radial_accel_min = -220.0
	granelli.radial_accel_max = -160.0
	granelli.gravity = Vector2.ZERO
	granelli.color = Proiettile.COLORE.lerp(Color.WHITE, 0.3)
	granelli.color_ramp = Effetti.sfumatura()
	granelli.material = Effetti.materiale_luminoso()
	granelli.light_mask = 0
	granelli.position = punto
	add_child(granelli)
	granelli.emitting = ritardo <= 0.0
	var fine := granelli.create_tween()
	if ritardo > 0.0:
		fine.tween_interval(ritardo)
		fine.tween_callback(func() -> void: granelli.emitting = true)
	fine.tween_interval(durata * 0.8)
	fine.tween_callback(func() -> void: granelli.emitting = false)
	fine.tween_interval(0.35)
	fine.tween_callback(granelli.queue_free)


func _lancia_cercante(g: Giocatore) -> void:
	var dati_m := MosseNemici.mossa(tipo, "sfera_cercante")
	var da := global_position + Vector2(PUNTA_RICHIAMO.x * verso, PUNTA_RICHIAMO.y)   # dalla punta del bastone, lontano dalla testa
	var mira := da + Vector2(verso * 100.0, 0.0) if g == null else g.global_position + Vector2(0.0, -22.0)
	var colpo := Proiettile.new()
	colpo.tipo = "sfera"
	colpo.position = da
	colpo.velocita = (mira - da).normalized() * float(dati_m.get("velocita", 95.0))
	colpo.cerca = g
	colpo.virata = float(dati_m.get("virata", 2.2))
	colpo.durata = float(dati_m.get("durata", 4.0))
	colpo.danno = int(dati_m.get("danno", 1))
	colpo.autore = self
	_cercante_pronta = _t_vivo + float(dati_m.get("attesa", 0.0)) + float(dati_m.get("durata", 3.2))
	colpo.tattica = "cercante"
	get_parent().add_child(colpo)
	_cercante = colpo
	Suoni.suona("sfera_nemica", da, -2.0, 0.7)
	Rapporto.conta("mossa_sfera_cercante")


func _inizia_colonna(g: Giocatore) -> void:
	_colpo_dato = false
	_segnale_dato = false
	colonna_fissata = false
	colonna_punto = _pavimento_sotto(g.global_position) if g != null else Vector2.INF
	if colonna_punto == Vector2.INF:
		colonna_punto = g.global_position if g != null else global_position
	_togli_segno()
	# Il sigillo: un'ellisse spessa con il fondo che pulsa; la metà davanti si disegna sopra i piedi di chi gioca.
	_segno = Node2D.new()
	_segno.z_index = 4
	_segno.material = Catena.materiale()
	_segno.position = colonna_punto
	var fondo := Polygon2D.new()
	var ellisse := PackedVector2Array()
	for a in 20:
		ellisse.append((Vector2(cos(TAU * a / 20.0) * 21.0, sin(TAU * a / 20.0) * 6.0 - 1.0) * 2.0).round() * 0.5)
	fondo.polygon = ellisse
	fondo.color = Color(SIGILLO, 0.28)
	fondo.use_parent_material = true
	fondo.name = "Fondo"
	_segno.add_child(fondo)
	var davanti := Node2D.new()
	davanti.z_as_relative = false
	davanti.z_index = Giocatore.Z_NORMALE + 2
	davanti.use_parent_material = true
	davanti.name = "Davanti"
	_segno.add_child(davanti)
	for meta in 2:   # 0 = metà dietro (sotto i piedi), 1 = metà davanti (sopra i piedi)
		for k in 2:   # bordo esterno spesso e anello interno sottile
			var arco := Line2D.new()
			arco.width = 2.0 - k * 1.0
			arco.default_color = SIGILLO.lerp(Color.WHITE, 0.15 + k * 0.25)
			arco.use_parent_material = true
			var r := Vector2(21.0, 6.0) - Vector2(8.0, 2.4) * k
			for a in 11:
				var ang := PI + PI * a / 10.0 if meta == 0 else PI * a / 10.0
				arco.add_point(Vector2(cos(ang) * r.x, sin(ang) * r.y - 1.0))
			(davanti if meta == 1 else _segno).add_child(arco)
	for k in 4:   # quattro tacche, come rune
		var tacca := Polygon2D.new()
		var x := (-1.0 if k < 2 else 1.0) * (9.0 + 8.0 * (k % 2))
		tacca.polygon = PackedVector2Array([Vector2(x - 1.5, 0.0), Vector2(x, -5.0), Vector2(x + 1.5, 0.0)])
		tacca.color = SIGILLO.lerp(Color.WHITE, 0.4)
		tacca.use_parent_material = true
		davanti.add_child(tacca)
	_segno.modulate.a = 0.7
	_raccogli_luce(PUNTA_EVOCA, float(MosseNemici.tempi(tipo, "colonna")[1]) - 0.3, 0.3)   # la punta del bastone alzato si carica
	get_parent().add_child(_segno)
	Suoni.suona("carica", global_position, -4.0, 0.6)
	Suoni.suona("colonna", colonna_punto)   # solo didascalia
	Rapporto.conta("mossa_colonna")


func _colonna(g: Giocatore) -> void:
	# Mossa firma del mago: il bastone alzato, il segno segue chi gioca per un attimo, poi si ferma e si accende;
	# la colonna esce da terra e colpisce chi è ancora sopra il segno.
	var dati_m := MosseNemici.mossa(tipo, "colonna")
	var tempi := MosseNemici.tempi(tipo, "colonna")
	var segue := float(dati_m.get("segue", 0.45))
	if not colonna_fissata:
		if _t_stato < segue and g != null:
			var sotto := _pavimento_sotto(g.global_position)
			if sotto != Vector2.INF and absf(sotto.y - colonna_punto.y) < 50.0:
				colonna_punto = colonna_punto.move_toward(sotto, 160.0 * get_physics_process_delta_time())
			if is_instance_valid(_segno):
				_segno.position = colonna_punto
				_segno.modulate.a = 0.6 + 0.2 * sin(_t_stato * 24.0)
				(_segno.get_node("Fondo") as Polygon2D).color.a = 0.2 + 0.12 * sin(_t_stato * 24.0)
		else:
			colonna_fissata = true
			if is_instance_valid(_segno):
				# Si ferma: si accende di colpo, si stringe, manda scintille in su e un filo di luce sale.
				_segno.modulate = Color(1.6, 1.6, 1.6, 1.0)
				(_segno.get_node("Fondo") as Polygon2D).color.a = 0.5
				var tw := _segno.create_tween()
				tw.tween_property(_segno, "scale", Vector2(0.8, 0.9), 0.1)
				tw.parallel().tween_property(_segno, "modulate", Color(1.15, 1.15, 1.15, 1.0), 0.25)
				var filo := Line2D.new()
				filo.points = PackedVector2Array([Vector2.ZERO, Vector2(0.0, -2.0)])
				filo.width = 2.0
				filo.default_color = Color(SIGILLO.lerp(Color.WHITE, 0.4), 0.8)
				filo.use_parent_material = true
				_segno.add_child(filo)
				var sale := filo.create_tween()
				sale.tween_method(func(h: float) -> void: filo.set_point_position(1, Vector2(0.0, -h)), 2.0, 26.0,
						maxf(0.1, float(tempi[1]) - _t_stato))
			Effetti.scoppio(get_parent(), colonna_punto + Vector2(0.0, -2.0), Color(SIGILLO.lerp(Color.WHITE, 0.4), 0.95), 10,
					70.0, 0.4, -40.0, true, 1.0, Vector2.UP, 35.0)
			Suoni.suona("carica", colonna_punto, -6.0, 1.2)
	if not _segnale_dato and _t_stato >= float(tempi[1]):
		_segnale_dato = true
		_erutta()
	if _segnale_dato and not _colpo_dato and _t_stato <= float(tempi[2]) and g != null:
		var d := g.global_position - colonna_punto
		if absf(d.x) < COLONNA_LARGA * 0.5 + 6.0 and d.y > -COLONNA_ALTA and d.y < 10.0:
			_colpo_dato = true
			if g.subisci(int(dati_m.get("danno", 2)), colonna_punto + Vector2(0.0, 20.0), float(dati_m.get("spinta", 200.0)), self):
				_danno_inflitto += int(dati_m.get("danno", 2))
			else:
				_mancato = true
				Rapporto.conta("colpiti_dalla_colonna")
	if _t_stato >= float(tempi[0]):
		Memoria.esito_tattica(tipo, "mossa:colonna", _colpo_dato)
		_t_firma = float(dati_m.get("attesa", 6.0))
		_t_ricarica = RICARICA_MAGO * (1.0 - 0.03 * _forza)
		_cambia(Stato.FERMO)


func _erutta() -> void:
	# La colonna: un fascio freddo dai bordi frastagliati con strisce chiare dentro, granelli e schegge di pietra
	# che salgono; poi si ritira in terra lasciando braci (senza ombre, si legge anche al buio).
	_togli_segno()
	var p := colonna_punto
	var caso := RandomNumberGenerator.new()
	caso.seed = int(p.x * 7.0 + p.y)
	var colonna := Node2D.new()
	colonna.z_index = 11
	colonna.position = p
	colonna.scale = Vector2(0.4, 0.15)
	get_parent().add_child(colonna)
	var mezzo := COLONNA_LARGA * 0.5
	var sinistra := PackedVector2Array()
	var destra := PackedVector2Array()
	var passi := 10
	for k in passi + 1:
		var y := -COLONNA_ALTA * k / passi
		var stringe := 1.0 - 0.3 * k / passi
		sinistra.append(Vector2(roundf(-mezzo * stringe + caso.randf_range(-3.0, 3.0)), y))
		destra.append(Vector2(roundf(mezzo * stringe + caso.randf_range(-3.0, 3.0)), y))
	var corpo := Polygon2D.new()
	var punti := sinistra.duplicate()
	var colori := PackedColorArray()
	for k in passi + 1:
		colori.append(Color(SIGILLO.darkened(0.35), 0.3 * (1.0 - float(k) / passi)))   # tenue: il bagliore la schiarisce già
	destra.reverse()
	punti.append_array(destra)
	var colori_destra := colori.duplicate()
	colori_destra.reverse()
	colori.append_array(colori_destra)
	corpo.polygon = punti
	corpo.vertex_colors = colori
	corpo.material = Effetti.materiale_luminoso()
	corpo.light_mask = 0
	colonna.add_child(corpo)
	var nucleo := Polygon2D.new()   # nucleo chiaro dal bordo netto, fino alla cima
	nucleo.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(-3, -COLONNA_ALTA), Vector2(3, -COLONNA_ALTA), Vector2(4, 0)])
	var bianco := SIGILLO.lerp(Color.WHITE, 0.6)
	nucleo.vertex_colors = PackedColorArray([Color(bianco, 0.7), Color(bianco, 0.2), Color(bianco, 0.2), Color(bianco, 0.7)])
	nucleo.material = corpo.material
	nucleo.light_mask = 0
	colonna.add_child(nucleo)
	for k in 4:   # strisce chiare verticali dentro il fascio
		var x := roundf(caso.randf_range(-mezzo * 0.55, mezzo * 0.55))
		var alta := COLONNA_ALTA * caso.randf_range(0.5, 0.95)
		var striscia := Polygon2D.new()
		striscia.polygon = PackedVector2Array([Vector2(x - 1.0, 0), Vector2(x - 0.5, -alta), Vector2(x + 0.5, -alta), Vector2(x + 1.0, 0)])
		var chiaro := SIGILLO.lerp(Color.WHITE, 0.5)
		striscia.vertex_colors = PackedColorArray([Color(chiaro, 0.55), Color(chiaro, 0.0), Color(chiaro, 0.0), Color(chiaro, 0.55)])
		striscia.material = corpo.material
		striscia.light_mask = 0
		colonna.add_child(striscia)
	var tw := colonna.create_tween()
	tw.tween_property(colonna, "scale", Vector2.ONE, 0.07)
	tw.tween_interval(0.16)
	tw.tween_property(colonna, "scale", Vector2(0.6, 0.0), 0.25).set_ease(Tween.EASE_IN)   # si ritira in terra
	tw.parallel().tween_property(colonna, "modulate:a", 0.3, 0.25)
	tw.tween_callback(func() -> void:
		Effetti.scoppio(get_parent(), p + Vector2(0.0, -2.0), Color(0.95, 0.6, 0.35, 0.9), 6, 30.0, 0.6, 60.0, true, 1.0)   # braci
		colonna.queue_free())
	if Dispositivo.profilo.get("luci_doppie", true):
		var luce := Effetti.luce(SIGILLO, 80.0, 0.7, 24.0)
		luce.position = Vector2(0.0, -40.0)
		colonna.add_child(luce)
	Effetti.scoppio(get_parent(), p + Vector2(0.0, -4.0), Color(SIGILLO.lerp(Color.WHITE, 0.3), 0.9), 16, 150.0, 0.5, -40.0, true, 1.0, Vector2.UP, 12.0)
	Effetti.scoppio(get_parent(), p + Vector2(0.0, -2.0), Color(0.42, 0.4, 0.44), 8, 120.0, 0.6, 380.0, false, 1.4, Vector2.UP, 40.0)   # schegge di pietra
	Suoni.suona("esplosione", p, -6.0, 1.4)
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(p) < 200.0:
		g.scuoti(3.0)


func _mossa_dell_arciere(g: Giocatore, dx: float, dy: float) -> String:
	var base := "doppio" if tattica == "doppio" else "dardo"
	var candidate: Array = [base]
	if ha_mossa("mira") and _t_firma <= 0.0 and g != null and absf(dx) > 70.0:
		candidate.append("mira")
	# Issue #17: anche dalla balconata, giù sul pavimento di chi gioca (prima solo sullo stesso piano: il Balestriere sta
	# sempre in alto e i chiodi non comparivano mai).
	if ha_mossa("chiodi") and _t_chiodi <= 0.0 and g != null and g.is_on_floor() and absf(dx) > 50.0 and absf(dx) < 200.0 \
			and dy > -30.0 and dy < 160.0 and _punto_chiodi(g) != Vector2.INF:
		candidate.append("chiodi")
	if candidate.size() == 1 or _caso.randf() < 0.4:
		return base
	if candidate.has("mira") and _caso.randf() < 0.5:
		return "mira"   # la firma, quando c'è l'occasione (issue #17: tiro mirato mai visto in partita)
	return MosseNemici.preferita(candidate, Memoria.tattiche.get(tipo, {}), _caso, tipo)


func _inizia_salto_tiro(g: Giocatore) -> bool:
	# Balza all'indietro (via da chi gioca) solo se dietro c'è pavimento e niente muro.
	var dati_m := MosseNemici.mossa(tipo, "salto_indietro")
	var via := -1.0 if g.global_position.x > global_position.x else 1.0
	var arrivo := _pavimento_sotto(global_position + Vector2(via * 70.0, 0.0))
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -20.0), global_position + Vector2(via * 80.0, -20.0), Effetti.S_MONDO)
	if arrivo == Vector2.INF or absf(arrivo.y - global_position.y) > 30.0 or not get_world_2d().direct_space_state.intersect_ray(muro).is_empty():
		_t_salto_tiro = 1.0
		return false
	verso = int(-via)   # guarda chi gioca mentre salta indietro
	_verso_mostrato = verso
	sprite.flip_h = verso < 0
	var v: Array = dati_m.get("velocita", [150, 210])
	velocity = Vector2(via * float(v[0]), -float(v[1]))
	_t_salto_tiro = float(dati_m.get("attesa", 3.0))
	mossa = "salto_indietro"
	_lanciato = false
	_cambia(Stato.LANCIA)
	sprite.riproduci(String(dati_m.get("animazione", "salto_tiro")), true)
	_deforma(Vector2(-0.1, 0.12))
	Suoni.suona("balzo", global_position, -6.0, 1.2)
	Rapporto.conta("mossa_salto_indietro")
	return true


func _salto_tiro(g: Giocatore) -> void:
	var tempi := MosseNemici.tempi(tipo, "salto_indietro")
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		_tira(g, "mossa:salto_indietro")   # il dardo parte in volo
		Rapporto.conta("dardi_in_volo")
	if (is_on_floor() and _t_stato > 0.2) or _t_stato > 1.5:
		velocity.x = 0.0
		_t_ricarica = maxf(_t_ricarica, 1.0)
		_cambia(Stato.FERMO)


class Chiodi extends Node2D:
	# Chiodi di ferro gettati a terra dal balestriere: per qualche secondo pungono chi ci cammina sopra (a terra).
	# Per il bot è una trappola come le altre (zona, sicura_per, attraversabile).
	var larghezza := 44.0
	var durata := 4.0
	var danno := 1
	var autore: Node
	var colpito := false
	var _t := 0.0
	var _attesa_colpo := 0.0

	func _ready() -> void:
		add_to_group("trappole")
		z_index = 3
		var disegno := Rettangoli.new()
		disegno.material = Catena.materiale()
		var caso := RandomNumberGenerator.new()
		caso.seed = int(global_position.x * 13.0)
		# Triboli sparsi: ferro quasi nero con un filo di luce sul bordo, distanze e quote irregolari, tre forme.
		var ferro := Color(0.2, 0.18, 0.2)
		var bordo := Color(0.62, 0.6, 0.62)
		var x := -larghezza * 0.5 + caso.randf_range(2.0, 5.0)
		while x < larghezza * 0.5 - 3.0:
			var c := Vector2(x, -1.5 + caso.randf_range(-2.0, 1.5))
			var forma := caso.randi() % 3
			var su := Vector2.from_angle(-PI * 0.5 + caso.randf_range(-0.8, 0.8)) * caso.randf_range(3.5, 6.0)
			var punte: Array = [su, Vector2(-3.5, 1.0), Vector2(3.5, 1.0)]
			if forma == 1:
				punte = [su, Vector2(-2.5, 1.5), Vector2(4.0, 0.0), Vector2(0.5, 2.0)]
			elif forma == 2:
				punte = [Vector2(-4.0, 0.5), Vector2(4.0, -0.5), su * 0.6]
			for p: Vector2 in punte:
				var lato := p.orthogonal().normalized() * 1.1
				disegno.aggiungi_poligono(PackedVector2Array([c - lato, c + p, c + lato]), ferro)
				disegno.aggiungi(Rect2((c + p).round() - Vector2(0.5, 0.5), Vector2(1, 1)), bordo)
			x += caso.randf_range(5.0, 10.0)
		add_child(disegno)
		scale = Vector2(0.4, 0.4)
		create_tween().tween_property(self, "scale", Vector2.ONE, 0.12)

	func zona() -> Rect2:
		return Rect2(global_position + Vector2(-larghezza * 0.5, -14.0), Vector2(larghezza, 14.0))

	func attivi() -> bool:
		return _t < durata

	func sicura_per(_secondi: float) -> bool:
		return not attivi()

	func attraversabile(_x: float, _verso: int, _velocita: float, _ritardo: float = 0.0) -> bool:
		return _t >= durata - 0.3

	func _physics_process(delta: float) -> void:
		_t += delta
		_attesa_colpo -= delta
		var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
		if attivi() and g != null and g.is_on_floor() and _attesa_colpo <= 0.0 and zona().grow(2.0).has_point(g.global_position):
			_attesa_colpo = 0.8
			g.set_meta("modo_colpo", "chiodi")
			if g.subisci(danno, global_position, 140.0, autore if is_instance_valid(autore) else null):
				colpito = true
				Rapporto.conta("colpiti_dai_chiodi")
			if g.has_meta("modo_colpo"):
				g.remove_meta("modo_colpo")   # colpo non andato a segno (protetto, parata): non vale per il prossimo
		if _t >= durata - 1.0 and _t < durata:
			modulate = Color(1.6, 1.6, 1.6, 1.0) if fmod(_t, 0.2) < 0.1 else Color.WHITE   # stanno per sparire: lampeggiano chiari
		if _t >= durata:
			modulate = Color(0.5, 0.5, 0.5, clampf(1.0 - (_t - durata) / 0.5, 0.0, 1.0))   # si scuriscono...
			scale.y = clampf(1.0 - (_t - durata) / 0.5, 0.1, 1.0)   # ...e si abbassano
			if _t >= durata + 0.5:
				if is_instance_valid(autore) and autore.has_method("esito_sfera"):
					autore.call("esito_sfera", "mossa:chiodi", colpito)
				queue_free()


func _punto_chiodi(g: Giocatore) -> Vector2:
	# Dove cadono: davanti a sé sullo stesso piano, o sul pavimento di chi gioca se lui sta più in basso.
	var dati_m := MosseNemici.mossa(tipo, "chiodi")
	if g != null and g.global_position.y - global_position.y > 30.0:
		return _pavimento_sotto(Vector2(g.global_position.x - verso * 10.0, g.global_position.y))
	return _pavimento_sotto(global_position + Vector2(verso * float(dati_m.get("distanza", 50.0)), 0.0))


func _getta_chiodi(g: Giocatore) -> void:
	var dati_m := MosseNemici.mossa(tipo, "chiodi")
	var tempi := MosseNemici.tempi(tipo, "chiodi")
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		var dove := _punto_chiodi(g)
		if dove != Vector2.INF:
			# Cinque triboli partono dalla mano (lampo) e volano ognuno col suo arco; dove toccano terra, polvere.
			var mano := global_position + Vector2(verso * 10.0, -14.0)
			Effetti.scoppio(get_parent(), mano, Color(1.0, 0.95, 0.85, 0.9), 6, 40.0, 0.18, 0.0, true, 0.9)
			var larga := float(dati_m.get("larghezza", 44.0))
			for k in 5:
				var meta := dove + Vector2((k - 2) * larga * 0.2 + _caso.randf_range(-3.0, 3.0), 0.0)
				var pezzo := Polygon2D.new()
				pezzo.polygon = PackedVector2Array([Vector2(-2.5, 1), Vector2(0, -3), Vector2(2.5, 1), Vector2(0, 2.5)])
				pezzo.color = Color(0.3, 0.28, 0.3)
				pezzo.material = Catena.materiale()
				pezzo.z_index = 4
				pezzo.position = mano
				get_parent().add_child(pezzo)
				var volo := pezzo.create_tween()
				volo.tween_method(_volo_chiodi.bind(pezzo, mano, meta, 18.0 + 8.0 * float(k % 3)), 0.0, 1.0, CADUTA_CHIODI + 0.03 * k)
				volo.tween_callback(_atterra_tribolo.bind(pezzo, meta))
			get_tree().create_timer(CADUTA_CHIODI + 0.12).timeout.connect(_posa_chiodi.bind(dove, dati_m, null))
		Rapporto.conta("mossa_chiodi")
	if _t_stato >= float(tempi[0]):
		_t_chiodi = float(dati_m.get("attesa", 6.0))
		_t_ricarica = 1.2
		_cambia(Stato.FERMO)


const CADUTA_CHIODI := 0.22   # secondi di volo del mucchietto di chiodi


func _volo_chiodi(k: float, pezzo: Node2D, mano: Vector2, dove: Vector2, alto: float) -> void:
	if is_instance_valid(pezzo):
		pezzo.position = mano.lerp(dove, k) + Vector2(0.0, -alto * 4.0 * k * (1.0 - k))
		pezzo.rotation = k * 8.0


func _atterra_tribolo(pezzo: Node, dove: Vector2) -> void:
	if is_instance_valid(pezzo):
		pezzo.queue_free()
	if is_inside_tree():
		Effetti.scoppio(get_parent(), dove + Vector2(0.0, -1.0), Color(0.55, 0.52, 0.5, 0.85), 4, 35.0, 0.3, 250.0, false, 0.9, Vector2.UP, 60.0)


func _posa_chiodi(dove: Vector2, dati_m: Dictionary, mucchio: Node) -> void:
	if is_instance_valid(mucchio):
		mucchio.queue_free()
	if not is_inside_tree():
		return
	var chiodi := Chiodi.new()
	chiodi.larghezza = float(dati_m.get("larghezza", 44.0))
	chiodi.durata = float(dati_m.get("durata", 4.0))
	chiodi.danno = int(dati_m.get("danno", 1))
	chiodi.autore = self
	chiodi.position = dove
	get_parent().add_child(chiodi)
	Suoni.suona("dardo", dove, -8.0, 1.6)
	Suoni.suona("chiodi", dove)   # solo didascalia


const PUNTA_BALESTRA := Vector2(16.0, -30.0)   # da dove parte il dardo (verso 1)
const COLORE_MIRA := Color(0.92, 0.86, 0.74)


func _inizia_mira(g: Giocatore) -> void:
	_lanciato = false
	mira_fissata = false
	mira_punto = g.global_position + Vector2(0.0, -22.0) if g != null else global_position + Vector2(verso * 200.0, -22.0)
	_linea_mira = Line2D.new()
	_linea_mira.width = 2.0
	_linea_mira.default_color = Color(COLORE_MIRA, 0.65)
	_linea_mira.material = Catena.materiale()
	_linea_mira.z_index = 4
	_linea_mira.points = PackedVector2Array([Vector2(PUNTA_BALESTRA.x * verso, PUNTA_BALESTRA.y), mira_punto - global_position])
	add_child(_linea_mira)
	Suoni.suona("mira", global_position)   # solo didascalia
	Rapporto.conta("mossa_mira")


func _mira(g: Giocatore) -> void:
	# Mossa firma dell'arciere: il filo segue chi gioca per un attimo, poi si ferma e lampeggia; il dardo parte lungo il filo.
	var dati_m := MosseNemici.mossa(tipo, "mira")
	var tempi := MosseNemici.tempi(tipo, "mira")
	var da := global_position + Vector2(PUNTA_BALESTRA.x * verso, PUNTA_BALESTRA.y)
	if not mira_fissata:
		if _t_stato < float(dati_m.get("segue", 0.6)) and g != null:
			mira_punto = mira_punto.move_toward(g.global_position + Vector2(0.0, -22.0), 220.0 * get_physics_process_delta_time())
			if is_instance_valid(_linea_mira):
				_linea_mira.default_color.a = 0.6 + 0.15 * sin(_t_stato * 30.0)
		else:
			mira_fissata = true
			if is_instance_valid(_linea_mira):
				_linea_mira.width = 2.5
			Suoni.suona("carica", global_position, -6.0, 1.7)
	if mira_fissata and is_instance_valid(_linea_mira):
		_linea_mira.default_color = Color(COLORE_MIRA, 0.9 if fmod(_t_stato, 0.12) < 0.07 else 0.45)   # lampeggia: sta per partire
	if is_instance_valid(_linea_mira):
		# Il filo arriva oltre il bersaglio, fino al primo muro: si vede tutta la strada del dardo.
		var dir := (mira_punto - da).normalized()
		var fine := da + dir * 420.0
		var urto := get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(da, fine, Effetti.S_MONDO))
		if not urto.is_empty():
			fine = urto["position"]
		_linea_mira.points = PackedVector2Array([da - global_position, fine - global_position])
	if not _lanciato and _t_stato >= float(tempi[1]):
		_lanciato = true
		if is_instance_valid(_linea_mira):
			_linea_mira.queue_free()
		_linea_mira = null
		var colpo := Proiettile.new()
		colpo.tipo = "freccia"
		colpo.position = da
		colpo.velocita = (mira_punto - da).normalized() * float(dati_m.get("velocita", 560.0))
		colpo.gravita = 0.0   # dritto lungo il filo
		colpo.danno = int(dati_m.get("danno", 2))
		colpo.autore = self
		colpo.tattica = "mossa:mira"
		colpo.pesante = true
		get_parent().add_child(colpo)
		Effetti.scoppio(get_parent(), da, Color(1.0, 0.95, 0.85, 0.9), 8, 90.0, 0.25, 0.0, true, 1.0, Vector2(verso, 0.0), 25.0)
		Suoni.suona("dardo", da, 0.0, 0.7)
		Rapporto.conta("dardi_mirati")
	if _t_stato >= float(tempi[0]):
		_t_firma = float(dati_m.get("attesa", 6.0))
		_t_ricarica = 1.5
		_cambia(Stato.FERMO)


# ------------------------------------------------------------------ mosse del ghoul (ROADMAP riga 10e, issue #16)
# Ghoul: balzo e saltello di base; crescendo l'artigliata (due artigli di fila da vicino), la tana (scava, la terra si
# muove sotto il pavimento verso chi gioca, si ferma e trema, poi esce di colpo) e la frenesia (firma: ulula a testa
# all'indietro con gli occhi accesi, poi tre balzi di fila; l'ultimo morde forte).

func _mosse_del_ghoul(g: Giocatore, dx: float, dy: float, distanza: float, pronto: bool) -> bool:
	# Tana: anche mentre si riprende da un balzo (issue #19: a ricarica finita era quasi sempre già addosso e non scavava mai).
	if ha_mossa("tana") and _t_tana_attesa <= 0.0 and distanza > 90.0 and distanza < 260.0 and absf(dy) < 30.0 and _caso.randf() < 0.04:
		_inizia_tana()
		return true
	if not pronto:
		return false
	if ha_mossa("frenesia") and _t_firma <= 0.0 and distanza > 60.0 and distanza < 200.0 and absf(dy) < 40.0 and _caso.randf() < 0.04:
		_inizia_frenesia()
		return true
	if ha_mossa("artigliata") and distanza <= 40.0 and absf(dy) < 30.0:
		_inizia_attacco(false, false, false, "artigliata")
		return true
	return false


func _scosta_da_chi_gioca(g: Giocatore) -> void:
	if g == null or not g.is_inside_tree():
		return
	var dx := global_position.x - g.global_position.x
	var minimo := float(SPAZIO.get(tipo, 12.0)) + Giocatore.SPAZIO - 4.0
	if absf(dx) < minimo and absf(global_position.y - g.global_position.y) < 30.0:
		var via := signf(dx) if dx != 0.0 else float(-verso)
		move_and_collide(Vector2(via * (minimo - absf(dx)), 0.0))


func _inizia_frenesia() -> void:
	var dati_m := MosseNemici.mossa(tipo, "frenesia")
	mossa = "frenesia"
	_salti_frenesia = int(dati_m.get("salti", 3))
	_segnale_dato = false
	_in_balzo = false
	_colpo_dato = false
	velocity.x = 0.0
	_t_firma = float(dati_m.get("attesa", 7.0))
	_cambia(Stato.ATTACCO)
	sprite.riproduci(String(dati_m.get("animazione", "ulula")), true)
	Rapporto.conta("mossa_frenesia")


func _inizia_tana() -> void:
	_tana_fase = "scava"
	_t_tana = 0.0
	velocity.x = 0.0
	sprite.riproduci(String(MosseNemici.mossa(tipo, "tana").get("animazione", "scava")), true)
	Suoni.suona("crollo", global_position, -12.0, 1.5)
	Suoni.suona("tana", global_position)   # solo didascalia
	Rapporto.conta("mossa_tana")


func _annulla_tana() -> void:
	_tana_fase = ""
	tana_punto = Vector2.INF
	sprite.scale = sprite.scala_base
	sprite.visible = true
	_ombra.visible = true
	if _strati_tana != 0:
		collision_layer = _strati_tana
		_strati_tana = 0
	_bersaglio.set_deferred("monitorable", true)
	if is_instance_valid(_tumulo):
		_tumulo.queue_free()
	_tumulo = null


func _tana(delta: float) -> void:
	var dati_m := MosseNemici.mossa(tipo, "tana")
	if _tana_fase == "scava" and stato in [Stato.COLPITO, Stato.MORTO]:
		_annulla_tana()   # colpito mentre scavava: resta fuori
		return
	_t_tana += delta
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	match _tana_fase:
		"scava":
			velocity.x = 0.0
			var scava := float(dati_m.get("scava", 0.4))
			var k := clampf((_t_tana - 0.12) / (scava - 0.12), 0.0, 1.0)
			sprite.scale = Vector2(sprite.scala_base.x, sprite.scala_base.y * (1.0 - 0.92 * k))   # affonda nel pavimento
			if fmod(_t_tana, 0.1) < delta:
				Effetti.scoppio(get_parent(), global_position + Vector2(0.0, -2.0), Color(0.4, 0.34, 0.3, 0.9), 6, 60.0, 0.4, 260.0, false, 1.4, Vector2.UP, 70.0)
			if _t_tana >= scava:
				sprite.visible = false
				_ombra.visible = false
				_bersaglio.set_deferred("monitorable", false)
				_strati_tana = collision_layer
				collision_layer = 0
				_tumulo = _crea_tumulo()
				_tana_fase = "sotto"
				_t_tana = 0.0
		"sotto":
			velocity.x = 0.0
			if g != null:
				var dx := g.global_position.x - global_position.x
				var passo := signf(dx) * minf(absf(dx), float(dati_m.get("velocita", 150.0)) * delta)
				var dopo := _pavimento_sotto(global_position + Vector2(passo + signf(dx) * 6.0, 0.0))
				var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -6.0), global_position + Vector2(passo + signf(dx) * 8.0, -6.0), Effetti.S_MONDO)
				if dopo != Vector2.INF and absf(dopo.y - global_position.y) < 6.0 and get_world_2d().direct_space_state.intersect_ray(muro).is_empty():
					global_position.x += passo   # sotto il pavimento, solo dove il pavimento continua
				if absf(dx) < 8.0:
					_t_tana = maxf(_t_tana, float(dati_m.get("sotto", 1.4)))
			if is_instance_valid(_tumulo):
				_tumulo.global_position = global_position
				_tumulo.rotation = sin(_t_tana * 30.0) * 0.06
			if fmod(_t_tana, 0.08) < delta:
				Effetti.scoppio(get_parent(), global_position + Vector2(0.0, -3.0), Color(0.5, 0.44, 0.38, 0.9), 6, 50.0, 0.4, 260.0, false, 1.6, Vector2.UP, 60.0)
			if _t_tana >= float(dati_m.get("sotto", 1.4)):
				_tana_fase = "avviso"
				_t_tana = 0.0
				tana_punto = global_position
				Suoni.suona("crepa", global_position, -6.0, 0.8)
		"avviso":
			# Si ferma e trema, la terra si alza: si ha il tempo di spostarsi.
			velocity.x = 0.0
			if is_instance_valid(_tumulo):
				_tumulo.scale = Vector2(1.0 + 0.15 * sin(_t_tana * 50.0), 1.0 + _t_tana * 1.2)
				_tumulo.position.x = global_position.x + sin(_t_tana * 70.0) * 1.0
			if fmod(_t_tana, 0.08) < delta:
				for lato in [-1.0, 1.0]:   # zolle che saltano ai lati del corpo di chi gioca: l'avviso si vede
					Effetti.scoppio(get_parent(), global_position + Vector2(lato * 16.0, -4.0), Color(0.36, 0.32, 0.32, 0.95), 3, 90.0, 0.35, 320.0, false, 1.4, Vector2(lato * 0.3, -1.0), 25.0)
			if _t_tana >= float(dati_m.get("avviso", 0.4)):
				_erompi(g, dati_m)


func _crea_tumulo() -> Node2D:
	# Pezzi di lastra e mattoni che si sollevano sul pavimento, terra scura fra loro e crepe ai lati (niente contorno
	# liscio). Disegnato sopra chi gioca: quando gli arriva sotto i piedi l'avviso resta visibile.
	var t := Node2D.new()
	t.z_as_relative = false
	t.z_index = Giocatore.Z_NORMALE + 2
	var terra := Rettangoli.new()
	terra.material = Catena.materiale()
	terra.aggiungi_poligono(PackedVector2Array([Vector2(-15, 1), Vector2(-9, -3), Vector2(0, -5), Vector2(9, -3), Vector2(15, 1)]), Color(0.22, 0.18, 0.16))
	var pietra := Color(0.34, 0.32, 0.36)
	var lastre := [[Vector2(-13, 0), Vector2(-11, -6), Vector2(-5, -8), Vector2(-4, -2)], [Vector2(-3, -3), Vector2(-1, -10), Vector2(5, -9), Vector2(4, -2)],
			[Vector2(5, -1), Vector2(8, -7), Vector2(13, -5), Vector2(14, 0)]]
	for l: Array in lastre:
		terra.aggiungi_poligono(PackedVector2Array(l), pietra)
		terra.aggiungi_poligono(PackedVector2Array([l[1], l[2], (l[2] as Vector2) + Vector2(0, 1.0), (l[1] as Vector2) + Vector2(0, 1.0)]), pietra.lightened(0.15))   # spigolo alto
	for x in [-20.0, -17.0, 17.0, 20.0]:
		terra.aggiungi(Rect2(x, -1.0, 2.0, 1.0), Color(0.1, 0.08, 0.08))   # crepe nel pavimento
	t.add_child(terra)
	t.global_position = global_position
	get_parent().add_child(t)
	return t


func _erompi(g: Giocatore, dati_m: Dictionary) -> void:
	var colpito := false
	var punto := global_position
	_annulla_tana()
	velocity = Vector2(0.0, -180.0)
	sprite.riproduci("erompe", true)
	_deforma(Vector2(-0.15, 0.2))
	Effetti.scoppio(get_parent(), punto + Vector2(0.0, -4.0), Color(0.3, 0.25, 0.22, 0.95), 16, 170.0, 0.55, 380.0, false, 1.8, Vector2.UP, 50.0)
	Effetti.scoppio(get_parent(), punto + Vector2(0.0, -4.0), Color(0.48, 0.45, 0.5, 0.95), 10, 200.0, 0.6, 420.0, false, 2.4, Vector2.UP, 40.0)   # pezzi di lastra
	Suoni.suona("crollo", punto, -6.0, 1.3)
	if g != null and absf(g.global_position.x - punto.x) < 24.0 and absf(g.global_position.y - punto.y) < 40.0:
		if g.subisci(int(dati_m.get("danno", 2)), punto + Vector2(0.0, 20.0), float(dati_m.get("spinta", 220.0)), self, "schiacciamento"):
			colpito = true
			_danno_inflitto += int(dati_m.get("danno", 2))
			Rapporto.conta("colpiti_dalla_tana")
	if g != null:
		g.scuoti(2.5)
	Memoria.esito_tattica(tipo, "mossa:tana", colpito)
	_t_tana_attesa = float(dati_m.get("attesa", 6.0))
	_t_ricarica = 0.8
	_t_pausa = 0.5   # uscito da terra resta scoperto un attimo
	_cambia(Stato.INSEGUE)



# ------------------------------------------------------------------ creature dell'acqua (riga 11a, fase 15.6)
