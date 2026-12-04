extends "res://script/nemico/corpo.gd"
# Nemico: percezione, comportamenti, routine, fumetti.

const FINTA_MOMENTO := 0.22
const AFFONDO_VELOCITA := 95.0
const UDITO := 150.0
const RICERCA_MASSIMA := 3.5
const GIRO_BESTIONE := 0.8      # secondi che il bestione impiega a girarsi
const PARATA_NEMICO := 0.45

var annunciato := false
var _verso_rotola := 1
var _vita_rotola := 0
var _t_firma := 0.0               # attesa prima di poter ripensare alla mossa firma
var _t_scudo := 0.0                # attesa prima di ripensare al colpo di scudo
var _spinta_balzo := Vector2.ZERO  # ghoul: la spinta del balzo, data dopo l'accucciata     # il secondo artiglio dell'artigliata è già arrivato
var _t_senza_vista := 0.0
var _t_incastrato := 0.0          # cammina ma non si sposta (vedi _controlla_incastro)
var _x_prima := 0.0
var _verso_mostrato := 1          # verso in cui è disegnato (per accorgersi che si gira)
var _f_fuori_marcia := 0          # fotogrammi di fila senza camminare (finestra di _controlla_incastro)
var _vx_passo := 0.0              # velocità orizzontale vera del fotogramma prima (avvio e frenata morbidi)
var _x_inizio_incastro := 0.0
var _segno_incastro := 0.0
var _x_lungo := 0.0                # dove stava all'ultimo spostamento vero di 6 px (camminare sul posto, ogni stato)
var _f_lungo := 0                  # fotogrammi di camminata senza quello spostamento
var _giri_ronda: Array = []        # fotogrammi degli ultimi giri della ronda (ronda chiusa in pochi pixel)
var _t_routine := 0.0
var _durata_routine := 0.0
var _t_cerca_routine := 0.0
var _parla_pari := false           # chi ha cominciato parla nei turni pari, l'altro nei dispari
var _turno_parola := -1
var _cibo := Vector2.INF
var _mangia_contato := false
var _ultimo_incastro := -100000   # fotogramma dell'ultimo incastro (ronda chiusa da due parti: 1,5 s = 90)
var _t_balzo := 0.0
var _t_finestra := 0.0           # chi gioca ha appena finito un rotolo/uno scatto: è il momento
var _t_schiva := 0.0
var _t_giro := 0.0
var _stato_giocatore_prima := -1
var _colpo: Area2D
var _t_ricarica_parata := 0.0
var _fianco := 0                 # -1/1: ti sta girando attorno per prenderti dall'altra parte
var _t_fianco := 0.0
var _furioso := false
var _rinforzi_chiamati := false
const ISTERESI_PASSO := 6.0        # avvicinandosi ci si ferma tanto dentro la distanza voluta (vedi _lontano)
const SOTTO_DI_TE := 16.0          # chi gioca è sopra o sotto entro tanto in orizzontale: si aspetta fermi
const ACCELERAZIONE_PASSO := 520.0   # camminando si parte e ci si ferma in circa un decimo di secondo...
const ACCELERAZIONE_PESANTE := 260.0 # ...il bestione ci mette il doppio: pesa
func _vede(g: Giocatore) -> bool:
	# Niente vista attraverso i muri.
	var da := global_position + (Vector2.ZERO if tipo in VOLANTI or tipo in ACQUATICI else Vector2(0, -30))
	var a := g.global_position + Vector2(0, -22)
	var domanda := PhysicsRayQueryParameters2D.create(da, a, Effetti.S_MONDO)
	return get_world_2d().direct_space_state.intersect_ray(domanda).is_empty()


func _sente(g: Giocatore, dx: float, dy: float) -> bool:
	# Colpi, rotoli, scatti e scavalchi fanno rumore.
	var rumore := g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA, Giocatore.Stato.SCAVALCO, Giocatore.Stato.TIRO, Giocatore.Stato.CARICA]
	return rumore and absf(dx) < UDITO and absf(dy) < 90.0


func _osserva_giocatore(g: Giocatore) -> void:
	# Appena finisce un rotolo o uno scatto, chi gioca è scoperto per un attimo.
	var ora := int(g.stato)
	if _stato_giocatore_prima in [Giocatore.Stato.ROTOLATA, Giocatore.Stato.SCHIVATA] and ora == Giocatore.Stato.NORMALE:
		_t_finestra = 0.4
	_stato_giocatore_prima = ora


func _annuncia() -> void:
	annunciato = true
	var testo := Memoria.incontro(nemesi)
	Suoni.suona("nemesi", global_position)
	if testo != "":
		get_tree().call_group("hud", "messaggio", testo, 4.0, true)


func _schiva_tiri() -> bool:
	# Chi ha imparato che colpisci da lontano scansa i tuoi tiri (il bestione no: si fida della corazza).
	if tipo == "bestione" or _t_schiva > 0.0 or _lezione() != "schiva_tiri":
		return false
	for t: Node in get_tree().get_nodes_in_group("tiri_eroe"):
		var tiro := t as Proiettile
		var d := global_position + Vector2(0, -16) - tiro.global_position
		if d.length() < 80.0 and d.dot(tiro.velocita) > 0.0 and absf(d.y) < 40.0:
			_t_schiva = 1.2
			var via := signf(d.x) if d.x != 0.0 else float(-verso)
			if tipo in VOLANTI:
				velocity = Vector2(via * 60.0, -170.0)
			elif is_on_floor():
				velocity = Vector2(via * 120.0, -230.0)
			else:
				return false
			Rapporto.conta("tiri_schivati_dai_nemici")
			return true
	return false


# ------------------------------------------------------------------ comportamenti

func _pattuglia(allerta: bool) -> void:
	if allerta:
		_cambia(Stato.FERMO if tipo in TIRATORI else Stato.INSEGUE)
		return
	if _t_pausa > 0.0:
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return
	if _routine(get_physics_process_delta_time()):
		return
	if _di_guardia(get_physics_process_delta_time()):
		return
	velocity.x = verso * float(_dati["passo"])
	var chiuso := false
	if is_on_floor() and (is_on_wall() or _vuoto_davanti() or _corpo_davanti()):
		_segna_svolta()
		verso = -verso   # anche contro un compagno: si torna indietro invece di spingerlo sul posto
		# Tre giri in un secondo e mezzo = ronda chiusa in pochi pixel (saltatore fra il bordo della balconata e il
		# mago, 0.1.58; issue #12): si sta fermi invece di camminare sul posto girandosi avanti e indietro.
		_giri_ronda.append(Engine.get_physics_frames())
		while not _giri_ronda.is_empty() and Engine.get_physics_frames() - int(_giri_ronda[0]) > 90:
			_giri_ronda.pop_front()
		if _giri_ronda.size() >= 3:
			_giri_ronda.clear()
			velocity.x = 0.0
			_t_pausa = 1.5
			sprite.riproduci("fermo")
			return
		velocity.x = verso * float(_dati["passo"])
		if _vuoto_davanti() or _corpo_davanti() or test_move(global_transform, Vector2(verso * 2.0, 0.0)):
			# Chiuso da tutte e due le parti (fra un barile e chi gioca, per esempio): si sta fermi
			# invece di girarsi a ogni fotogramma camminando sul posto.
			verso = -verso
			velocity.x = 0.0
			chiuso = true
			_t_pausa = 1.0   # chiuso da due parti: resta fermo davvero, poi riprova
	sprite.riproduci("fermo" if chiuso else "cammina")


# Controllo da capo (02/12/2026): nella partita del bot sul Pixel 149-325 "incastri" a partita; sul computer 400, di cui
# 271 di un solo balestriere su una balconata larga pochi passi: la ronda andava avanti e indietro su 36 px e la regola
# anti-incastro (giusta per chi trema contro un ostacolo) la fermava di continuo. Chi ha uno spazio di ronda più corto
# di RONDA_MINIMA sta di guardia: fermo, e ogni GUARDIA_GIRO secondi si gira a guardare dall'altra parte.
const RONDA_MINIMA := 72.0
const GUARDIA_GIRO := 2.6
var _t_guardia := 0.0
var _x_guardia := 0.0


func _segna_svolta() -> void:
	_svolte_x.append(global_position.x)
	if _svolte_x.size() > 4:
		_svolte_x.pop_front()
	if _svolte_x.size() >= 3:
		var da: float = _svolte_x.min()
		var a: float = _svolte_x.max()
		if a - da < RONDA_MINIMA:
			_guardia = true
			_t_guardia = GUARDIA_GIRO
			_x_guardia = (da + a) * 0.5   # di guardia nel mezzo del suo tratto, non sul bordo
			Rapporto.conta("ronde_di_guardia")


func _di_guardia(delta: float) -> bool:
	if not _guardia:
		return false
	var dx := _x_guardia - global_position.x
	if absf(dx) > 3.0:
		verso = int(signf(dx))
		velocity.x = verso * float(_dati["passo"]) * 0.6
		sprite.riproduci("cammina")
		return true
	velocity.x = 0.0
	_t_guardia -= delta
	if _t_guardia <= 0.0:
		_t_guardia = GUARDIA_GIRO + randf() * 1.2
		verso = -verso
	sprite.riproduci("fermo")
	return true


# ------------------------------------------------------------------ routine (riga 58, issue #25)
# Finché non si accorge di chi gioca un nemico vive la sua vita: due compagni vicini parlano fra loro, il ghoul mangia
# le ossa. Solo dentro la ronda: vista, rumore o un colpo lo fanno uscire subito (`_pattuglia` e `_cambia`).

const PARLANO := ["scheletro", "mago", "arciere", "bestione"]
const PARLA_DISTANZA := 70.0
const TURNO_PAROLA := 2.4          # secondi per battuta
const GESTI := {"scheletro": ["parata", 0.3], "bestione": ["parata", 0.25], "mago": ["giro", 0.45], "arciere": ["giro", 0.45]}
const CIBO_DISTANZA := 90.0
const COLORE_BRICIOLE := Color(0.5, 0.42, 0.36, 0.9)


func _libero_per_routine() -> bool:
	return stato == Stato.PATTUGLIA and not _allertato and routine == "" and _t_riposo_routine <= 0.0 and is_on_floor() \
			and not in_acqua and not aggrappato and _t_fuga <= 0.0 and not has_meta("arena")


func _routine(delta: float) -> bool:
	# Vero = la routine ha deciso il fotogramma (niente ronda).
	_t_riposo_routine = maxf(0.0, _t_riposo_routine - delta)
	if routine == "":
		_t_cerca_routine -= delta
		if _t_cerca_routine > 0.0 or not _libero_per_routine():
			return false
		_t_cerca_routine = 0.5   # si cerca due volte al secondo: le domande alla fisica costano
		if tipo in PARLANO:
			_cerca_chi_parla()
		elif tipo == "saltatore":
			_cerca_cibo()
		if routine == "":
			return false
	_t_routine += delta
	if routine == "parla":
		return _parla()
	return _mangia(delta)


func _in_vista_libera(punto: Vector2) -> bool:
	var domanda := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -20), punto + Vector2(0, -20), Effetti.S_MONDO)
	return get_world_2d().direct_space_state.intersect_ray(domanda).is_empty()


func _cerca_chi_parla() -> void:
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or altro.tipo not in PARLANO or not altro._libero_per_routine():
			continue
		var dx := altro.global_position.x - global_position.x
		if absf(dx) > PARLA_DISTANZA or absf(dx) < 16.0 or absf(altro.global_position.y - global_position.y) > 12.0:
			continue
		if not _in_vista_libera(altro.global_position):
			continue
		var durata := _caso.randf_range(7.0, 12.0)
		_comincia_a_parlare(altro, durata, true)
		altro._comincia_a_parlare(self, durata, false)
		Rapporto.conta("nemici_parlano")
		return


func _comincia_a_parlare(altro: Nemico, durata: float, primo: bool) -> void:
	routine = "parla"
	compagno_routine = altro
	_durata_routine = durata
	_t_routine = 0.0
	_parla_pari = primo
	_turno_parola = -1
	velocity.x = 0.0
	verso = 1 if altro.global_position.x > global_position.x else -1   # si guardano in faccia


func _parla() -> bool:
	var altro := compagno_routine
	if not is_instance_valid(altro) or altro.routine != "parla" or altro.compagno_routine != self or _t_routine > _durata_routine:
		_fine_routine(_caso.randf_range(8.0, 12.0), true)
		return false
	velocity.x = 0.0
	verso = 1 if altro.global_position.x > global_position.x else -1
	var turno := int(_t_routine / TURNO_PAROLA)
	var nel_turno := fmod(_t_routine, TURNO_PAROLA)
	var parlo := (turno % 2 == 0) == _parla_pari
	if parlo and turno != _turno_parola:
		_turno_parola = turno
		_mostra_fumetto()
		if turno % 2 == 0 or _caso.randf() < 0.5:
			Suoni.suona("verso_voce", global_position, -16.0, 0.55 if tipo == "bestione" else 0.75)   # un borbottio
	var gesto: Array = GESTI.get(tipo, ["fermo", 0.0])
	if parlo and nel_turno > 0.3 and nel_turno < 1.0 and sprite.ha(String(gesto[0])):
		sprite.posa(String(gesto[0]), float(gesto[1]))   # un gesto mentre parla
	else:
		sprite.riproduci("fermo")
	return true


func _cerca_cibo() -> void:
	var meglio := Vector2.INF
	for n: Node in get_tree().get_nodes_in_group("ossa"):
		var o := n as Node2D
		if o == null or not o.is_visible_in_tree():
			continue
		var p := o.global_position
		if absf(p.y - global_position.y) > 14.0 or absf(p.x - global_position.x) > CIBO_DISTANZA:
			continue
		if absf(p.x - global_position.x) < absf(meglio.x - global_position.x) and _in_vista_libera(p):
			meglio = p
	if meglio != Vector2.INF:
		routine = "mangia"
		_cibo = meglio
		_t_routine = 0.0
		_durata_routine = _caso.randf_range(10.0, 16.0)
		_mangia_contato = false


func _mangia(delta: float) -> bool:
	if _t_routine > _durata_routine:
		_fine_routine(_caso.randf_range(8.0, 12.0), true)
		return false
	var dx := _cibo.x - global_position.x
	if absf(dx) > 16.0:   # si ferma accanto alle ossa, non sopra: le mani ci arrivano e le ossa restano in vista
		# Va alle ossa con le stesse regole della ronda: davanti un muro, un vuoto o un corpo = lascia perdere.
		verso = 1 if dx > 0.0 else -1
		if is_on_wall() or _vuoto_davanti() or _corpo_davanti() or _t_routine > 6.0:
			_fine_routine(6.0, false)
			return false
		velocity.x = verso * float(_dati["passo"])
		sprite.riproduci("cammina")
		return true
	velocity.x = 0.0
	if not _mangia_contato:
		_mangia_contato = true
		Rapporto.conta("nemici_mangiano")
	# Accucciato sulle ossa: la fine di "scava" (mani a terra) avanti e indietro, e qualche briciola che salta via.
	sprite.posa("scava", 0.6 + 0.4 * (0.5 + 0.5 * sin(_t_routine * 7.0)))
	if fmod(_t_routine, 0.45) < delta:
		Effetti.scoppio(get_parent(), global_position + Vector2(verso * 10.0, -6.0), COLORE_BRICIOLE, 3, 40.0, 0.4, 260.0, false,
				0.6, Vector2.UP, 70.0)
	return true


func _mostra_fumetto() -> void:
	if not is_instance_valid(_fumetto):
		_fumetto = Fumetto.new()
		add_child(_fumetto)
	_fumetto.position = Vector2(verso * 7.0, _altezza_stelle() - 6.0)
	(_fumetto as Fumetto).mostra()


class Fumetto extends Node2D:
	# Nuvoletta "…" sopra chi parla: senza luci (la penombra non la tocca), si legge anche al buio.
	const FONDO := Color(0.13, 0.12, 0.15, 0.88)
	const PUNTI := Color(0.86, 0.82, 0.74)
	var _tween: Tween

	func _init() -> void:
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = m
		z_index = 6
		modulate.a = 0.0

	func mostra() -> void:
		if _tween != null:
			_tween.kill()
		modulate.a = 0.0
		_tween = create_tween()
		_tween.tween_property(self, "modulate:a", 1.0, 0.15)
		_tween.tween_interval(1.1)
		_tween.tween_property(self, "modulate:a", 0.0, 0.35)

	func _draw() -> void:
		draw_circle(Vector2(-4, 0), 4.5, FONDO)
		draw_circle(Vector2(4, 0), 4.5, FONDO)
		draw_rect(Rect2(-4, -4.5, 8, 9), FONDO)
		draw_colored_polygon(PackedVector2Array([Vector2(-2, 4), Vector2(2, 4), Vector2(-4, 8)]), FONDO)
		for x: float in [-4.0, 0.0, 4.0]:
			draw_circle(Vector2(x, 0.5), 1.1, PUNTI)


func _insegui(g: Giocatore, delta: float, dx: float, dy: float, visto: bool) -> void:
	if tipo in TIRATORI:
		# Issue #19: un mago o un balestriere che finiva qui (svegliato dal sonno) inseguiva a piedi e non tirava più.
		_cambia(Stato.FERMO)
		return
	if _t_rotola > 0.0:
		_rotola()
		return
	if tattica == "":
		_scegli_tattica()
	if not visto:
		# Non ti vede: va a cercarti dove ti ha visto (o sentito) l'ultima volta, poi si arrende.
		_t_senza_vista += delta
		if not _ha_ricordo or _t_senza_vista > RICERCA_MASSIMA:
			_ha_ricordo = false
			_t_senza_vista = 0.0
			_cambia(Stato.PATTUGLIA)
			return
		var verso_ricordo := _ultimo_visto.x - global_position.x
		if absf(verso_ricordo) < 10.0:
			_ha_ricordo = false
		else:
			verso = 1 if verso_ricordo > 0.0 else -1
		_cammina(float(_dati["passo"]) * 1.3)
		return
	_t_senza_vista = 0.0
	if _t_balzo > 0.0:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		return
	if absf(dx) > 4.0 and not _carica:
		var voluto := 1 if dx > 0.0 else -1
		if tipo == "bestione" and voluto != verso:
			# Pesante: ci mette un attimo a girarsi, e alle spalle lo si può colpire.
			_t_giro += delta
			if _t_giro >= GIRO_BESTIONE:
				verso = voluto
				_t_giro = 0.0
		else:
			verso = voluto
			_t_giro = 0.0
	var distanza := absf(dx)
	var portata := float(_dati["portata"])
	var stessa_quota := absf(dy) < 44.0
	# Accerchiare: se un compagno ti è già addosso da questa parte, si passa dall'altra.
	if stessa_quota and not _carica and _accerchia(g, dx):
		return

	if _t_prep_carica > 0.0:
		# Prima della carica raspa il terreno a testa bassa, scudo avanti (il suo segnale); poi parte.
		_t_prep_carica -= delta
		velocity.x = 0.0
		sprite.riproduci("raspa" if sprite.ha("raspa") else "fermo")
		if Engine.get_physics_frames() % 6 == 0:   # il piede dietro gratta il terreno: sbuffi a ogni grattata
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 4.0, -2.0), Color(0.72, 0.68, 0.62, 0.85), 7, 55.0, 0.45,
					120.0, false, 1.8, Vector2(-verso, -0.6), 35.0)   # dal piede che striscia, lanciata all'indietro
		if _t_prep_carica <= 0.0:
			_carica = true
			_colpo_dato = false
			_forma_colpo.position.x = 20.0 * verso
			_t_tattica = 0.0
		return
	# Carica del bestione: corre dritto finché non ti raggiunge, sbatte o passa il tempo.
	if _carica:
		_colpisci_a_contatto(g, 1, 260.0)
		velocity.x = verso * 165.0
		if sprite.ha("carica"):
			if sprite.animazione != "carica":
				sprite.riproduci("carica", true)   # di spalla, scudo avanti
			if Engine.get_physics_frames() % 5 == 0:
				Effetti.scoppio(get_parent(), global_position + Vector2(-verso * 10.0, -2.0), Color(0.66, 0.62, 0.58, 0.7), 4, 35.0, 0.35,
						100.0, false, 1.4, Vector2(-verso, -0.4), 30.0)
		else:
			sprite.riproduci("cammina", false, 2.2)
		if _t_tattica > 0.9 or is_on_wall() or _vuoto_davanti() or _colpo_dato or _corpo_davanti():
			_carica = false
			_t_pausa = 0.5        # dopo la carica resta scoperto un attimo
			_t_scoperto = 0.5
			_verifica_attacco()
		return

	# Difesa: se attacchi da vicino, a volte balza indietro (di più se ha imparato che attacchi per primo).
	# Issue #19: anche mentre si riprende dal suo colpo (prima solo a ricarica finita, e allora attaccava subito: non si
	# difendeva quasi mai e la rotolata non compariva).
	if (tipo == "scheletro" or riflesso == "schivata") and g.attacco_in_carica() and distanza < 46.0 + (24.0 if riflesso != "" else 0.0) \
			and is_on_floor() and _t_pausa <= 0.0:
		var p := 0.12 + 0.12 * potere + (0.3 if nemesi.get("lezione", "") == "arretra" else 0.0)
		if _caso.randf() < p:
			var scelta := "schivata"
			if ha_mossa("rotolata") and _spazio_dietro(g):
				scelta = MosseNemici.preferita(["schivata", "rotolata"], Memoria.tattiche.get(tipo, {}), _caso, tipo)
			if scelta == "rotolata":
				_inizia_rotolata()
			else:
				_schiva_indietro(150.0, -110.0, 0.3)
				_t_ricarica = 0.35
				Rapporto.conta("balzi_nemici")
			return

	if _t_pausa > 0.0:
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return
	if not stessa_quota and distanza < SOTTO_DI_TE:
		# Chi gioca è proprio sopra (o sotto): andare avanti e indietro sotto di lui non serve a niente
		# (con l'avvio morbido del passo diventava un dondolio sul posto). Si ferma e lo aspetta.
		velocity.x = 0.0
		sprite.riproduci("fermo")
		return

	var pronto := _t_ricarica <= 0.0 and is_on_floor() and stessa_quota and _posto_per_attaccare()
	# Mossa firma (stoccata): da un passo e mezzo, quando ha funzionato più spesso; ci ripensa ogni 2,5 s.
	if pronto and ha_mossa("stoccata") and _t_firma <= 0.0:
		var allungo := float(MosseNemici.mossa(tipo, "stoccata").get("portata", 30.0))
		if distanza > portata + 4.0 and distanza < portata + allungo + 60.0:   # issue #19: finestra più larga (si vedeva di rado)
			_t_firma = float(MosseNemici.mossa(tipo, "stoccata").get("attesa", 2.5))
			# Issue #19 (gioco difficile come i Souls): la dose della 0.1.67 (0,2 + 0,35 e 4,5 s) è tolta.
			if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "stoccata", tipo):
				_inizia_attacco(false, false, false, "stoccata")
				return
	# Bestione: colpo di scudo a chi gli sta addosso; mazzata a terra (firma) quando sei a portata dell'onda.
	if pronto and ha_mossa("colpo_scudo") and distanza < portata - 6.0 and _t_scudo <= 0.0:
		_t_scudo = 1.5
		if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "colpo_scudo", tipo):
			_inizia_attacco(false, false, false, "colpo_scudo")
			return
	if pronto and ha_mossa("mazzata") and _t_firma <= 0.0:
		if distanza < float(MosseNemici.mossa(tipo, "mazzata").get("raggio", 150.0)) * 0.85:
			_t_firma = 3.0
			if _caso.randf() < 0.3 + 0.5 * MosseNemici.riuscita(Memoria.tattiche.get(tipo, {}), "mazzata", tipo):
				_inizia_attacco(false, false, false, "mazzata")
				return
	match tattica:
		"attesa":
			# Resta appena fuori portata e colpisce quando sei scoperto (o dopo un po').
			var voluta := portata + 16.0
			if _lontano(distanza, voluta + 8.0):
				_cammina(float(_dati["corsa"]))
			elif distanza < portata - 6.0:
				verso = -verso
				_cammina(float(_dati["passo"]))
				verso = -verso
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
			var scoperto: bool = _t_finestra > 0.0 or g.attacco_scoperto()
			if pronto and distanza <= portata + 20.0 and (scoperto or _t_tattica > 2.2):
				_inizia_attacco(distanza > portata - 2.0, false)
		"affondo":
			if _lontano(distanza, portata + 34.0):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(true, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		"finta":
			if _lontano(distanza, portata):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, true)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		"carica":
			# Bestione: da lontano carica, da vicino colpisce.
			if pronto and distanza > 80.0 and distanza < 220.0 and _t_tattica > 0.6:
				_t_prep_carica = float(MosseNemici.mossa(tipo, "carica").get("preparazione", 0.0))
				if _t_prep_carica > 0.0:
					Suoni.suona("ruggito", global_position, -6.0, 1.15)
					Rapporto.conta("preparazioni_carica")
				else:
					_carica = true
					_colpo_dato = false
					_forma_colpo.position.x = 20.0 * verso
				_t_tattica = 0.0
				Rapporto.conta("cariche_bestione")
			elif _lontano(distanza, portata):
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")
		_:
			if _lontano(distanza, portata) or not stessa_quota:
				_cammina(float(_dati["corsa"]))
			elif pronto:
				_inizia_attacco(false, false)
			else:
				velocity.x = 0.0
				sprite.riproduci("fermo")


func _lontano(distanza: float, soglia: float) -> bool:
	# Isteresi: chi sta già avanzando verso chi gioca si ferma qualche pixel dentro la soglia, chi è fermo
	# parte solo oltre la soglia. Senza, al limite della soglia il nemico faceva passettini da un pixel
	# (parti, fermati, parti): con l'avvio morbido del passo sembrava camminare sul posto.
	return distanza > soglia - (ISTERESI_PASSO if _vx_passo * float(verso) > 1.0 else 0.0)


func _deforma(quanto: Vector2) -> void:
	# Schiaccia o allunga lo sprite (perno ai piedi) e lo rimette subito a posto: peso nei salti (0.1.35).
	sprite.scale = sprite.scala_base * (Vector2.ONE + quanto)
	sprite.create_tween().tween_property(sprite, "scale", sprite.scala_base, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _ammorbidisci_passo(delta: float) -> void:
	# Movimenti naturali (0.1.33): camminando si parte e ci si ferma in un attimo, non di colpo, e la camminata
	# segue la velocità vera (niente piedi che scivolano). Solo per il passo: colpi, spinte, balzi e affondi
	# restano secchi, come devono.
	if tipo in VOLANTI or not is_on_floor() or _t_salto_cassa > 0.0 \
			or stato not in [Stato.PATTUGLIA, Stato.INSEGUE, Stato.FERMO] or sprite.animazione not in ["cammina", "fermo"]:
		return
	var voluta := velocity.x
	velocity.x = move_toward(_vx_passo, voluta, (ACCELERAZIONE_PESANTE if tipo in ["bestione", "gigante"] else ACCELERAZIONE_PASSO) * delta)
	if sprite.animazione == "cammina" and absf(voluta) > 1.0:
		sprite.velocita *= clampf(absf(velocity.x) / absf(voluta), 0.35, 1.0)
	if tipo == "gigante" and sprite.animazione == "cammina":
		# Il peso del gigante (revisione 0.1.70): a ogni passo polvere ai piedi e la terra che trema per chi è vicino.
		var fase := sprite.fotogramma * 2 / maxi(1, (sprite._anim.get("frame", []) as Array).size())   # due passi per giro
		if fase != _passo_gigante:
			_passo_gigante = fase
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 8.0, -1.0), Color(0.42, 0.39, 0.36, 0.8), 5, 40.0, 0.4,
					200.0, false, 1.2, Vector2.UP, 70.0)
			var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
			if g != null and g.global_position.distance_to(global_position) < 220.0:
				g.scuoti(0.6)
	elif sprite.animazione == "fermo" and absf(velocity.x) > 8.0:
		# Sta ancora frenando: gli ultimi passi, sempre più lenti, invece di scivolare in posa da fermo.
		sprite.riproduci("cammina", false, clampf(absf(velocity.x) / float(_dati["passo"]), 0.35, 1.0))


var _verso_tratto := 0
var _x_tratto := 0.0


func _controlla_incastro(delta: float) -> void:
	# Ultima difesa contro il "camminare sul posto": se vuole camminare ma per 0,4 s non si sposta
	# (un angolo, una cassa, un corpo che le altre regole non vedono), smette: la ronda si gira,
	# chi insegue si ferma un attimo a guardare invece di pestare i piedi.
	# Si misura lo spostamento su tutta la finestra: contro una cassa il corpo trema avanti e indietro
	# (si sposta un po' a ogni fotogramma) ma in mezzo secondo non va da nessuna parte.
	# Ultima difesa per ogni stato (prove complete 0.1.58 e 0.1.60: saltatore in ronda spinto dal mago, scheletro in
	# "attesa" che arretrava contro chi gioca): cammina ma in 0,9 s (54 fotogrammi) non si è spostato di 6 px, anche
	# girandosi avanti e indietro. Le regole sotto guardano finestre più corte e si azzerano quando cambia verso.
	# Anche con la velocità quasi a zero (frenata dolce, attesa sotto chi gioca): se l'animazione è la camminata conta
	# (compilazione 110: scheletro che inseguiva fermo con le gambe in movimento per 1,75 s).
	var in_marcia := sprite.animazione == "cammina" and (absf(velocity.x) > 5.0 or is_on_floor())
	# 12 px di avanzamento vero (compilazioni 110 e 111): chi trema avanti e indietro di 6 px azzerava la finestra a ogni
	# oscillazione e camminava sul posto per 1,75 s.
	# Fuori marcia conta solo se dura (prova completa della 0.1.128): lo scheletro in "attesa" alternava a ogni
	# fotogramma arretrare e frenare (cammina, fermo, cammina...) e quel fotogramma da fermo azzerava la finestra.
	_f_fuori_marcia = 0 if in_marcia else _f_fuori_marcia + 1
	# Controllo da capo (prova completa 132b: 368 "incastri", quasi tutti ronde che si giravano a fine giro): una svolta
	# dopo un tratto vero di cammino (almeno 24 px) azzera la finestra; chi trema avanti e indietro a passettini no.
	var svolta := verso != _verso_tratto
	if svolta:
		if absf(global_position.x - _x_tratto) >= 24.0:
			_x_lungo = global_position.x
			_f_lungo = 0
		_verso_tratto = verso
		_x_tratto = global_position.x
	if _f_fuori_marcia > 20 or absf(global_position.x - _x_lungo) >= 12.0:
		_x_lungo = global_position.x
		_f_lungo = 0
	else:
		_f_lungo += 1
		if _f_lungo > 54:
			_f_lungo = 0
			Rapporto.conta("nemici_incastrati")
			_registra_incastro("lunga")
			_t_pausa = maxf(_t_pausa, 1.5 if stato == Stato.PATTUGLIA else 0.8)
			velocity.x = 0.0
			sprite.riproduci("fermo")
			return
	var vuole := absf(velocity.x) > 5.0 and sprite.animazione == "cammina" and is_on_floor()
	if not vuole or signf(velocity.x) != _segno_incastro:
		# Anche quando cambia direzione: una ronda che si gira contro un muro non è incastrata
		# (prima la finestra scavalcava la svolta e il bestione della sala faceva avanti e indietro sul posto).
		_t_incastrato = 0.0
		_segno_incastro = signf(velocity.x) if vuole else 0.0
		if not vuole:
			return
	if _t_incastrato == 0.0:
		_x_inizio_incastro = _x_prima
	_t_incastrato += delta
	if _t_incastrato < 0.4:
		return
	var fermo := absf(global_position.x - _x_inizio_incastro) < 3.0
	_t_incastrato = 0.0
	if not fermo:
		return
	Rapporto.conta("nemici_incastrati")
	_registra_incastro("breve")
	var adesso := Engine.get_physics_frames()   # tempo di gioco (nelle prove il gioco va più veloce dell'orologio)
	if stato == Stato.PATTUGLIA and adesso - _ultimo_incastro < 90:
		# Incastrato anche dall'altra parte (Odin 0.1.53, issue #12: saltatore in ronda sul posto 2 s fra due ostacoli
		# che le altre regole non vedono): si sta fermi un secondo invece di girarsi avanti e indietro.
		_t_pausa = maxf(_t_pausa, 1.0)
	elif stato == Stato.PATTUGLIA:
		verso = -verso
	else:
		_t_pausa = maxf(_t_pausa, 0.6)
		_ha_ricordo = false   # se cercava dove ti aveva visto, lì non ci arriva: smette di cercare
	_ultimo_incastro = adesso
	velocity.x = 0.0
	sprite.riproduci("fermo")


func _registra_incastro(regola: String) -> void:
	# Controllo da capo (Vincenzo, 01/12): 149-325 incastri per partita sul Pixel. Il rapporto dice chi, in che stato,
	# dove (riquadri di 160 px) e contro cosa, per correggere la causa e non solo fermarli.
	var cosa := "niente"
	if _corpo_davanti():
		cosa = "corpo"
	elif is_on_wall():
		var c := get_last_slide_collision()
		var altro := c.get_collider() if c != null else null
		var oggetto: bool = altro is CollisionObject2D and ((altro as CollisionObject2D).collision_layer & Effetti.S_OGGETTI) != 0
		cosa = "oggetto" if oggetto else "muro"
	elif is_on_floor() and not _pavimento_davanti():
		cosa = "bordo"
	var nome_stato: String = Stato.keys()[stato]
	Rapporto.conta("incastro|%s|%s|%s|%s|%d,%d" % [tipo, nome_stato, regola, cosa,
			int(floor(global_position.x / 160.0)) * 160, int(floor(global_position.y / 160.0)) * 160])


func _pavimento_davanti() -> bool:
	var spazio := get_world_2d().direct_space_state
	var da := global_position + Vector2(float(verso) * (mezza_larghezza() + 6.0), -4.0)
	var q := PhysicsRayQueryParameters2D.create(da, da + Vector2(0, 24), Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	return not spazio.intersect_ray(q).is_empty()


func _attacca(g: Giocatore) -> void:
	if mossa == "frenesia":
		_frenesia(g)   # l'ululato, poi i balzi
		return
	var tempi := tempi_attacco()
	velocity.x = 0.0
	if tipo == "gigante" and mossa in ["colpo", "mazzata"]:
		# Pugno caricato dietro la spalla: contorno cremisi senza luci che pulsa (revisione 0.1.70: la tinta su tutto il corpo
		# si confondeva con la luce della torcia), poi torna com'era quando il colpo parte.
		var acceso := _t_stato < float(tempi[1]) - (0.0 if mossa == "colpo" else 0.08)
		if acceso != _contorno_rosso:
			_contorno_rosso = acceso
			if acceso:
				sprite.material = Effetti.materiale_contorno(Color(0.86, 0.1, 0.14), sprite.densita_px)
			else:
				_applica_contorno()
		sprite.self_modulate = Color.WHITE.lerp(Color(1.15, 0.9, 0.9), absf(sin(_t_stato * 14.0))) if acceso else Color.WHITE
		if mossa == "colpo" and _t_stato >= float(tempi[1]) and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 50.0, -44.0), Color(0.5, 0.46, 0.42, 0.85), 6, 60.0, 0.35,
					120.0, false, 2.0, Vector2(verso, -0.3), 40.0)
	elif tipo in ["granchio", "tentacolo", "testa_idra"]:
		# Chele alzate (o tentacolo e collo che si tirano indietro): si accendono di cremisi fino al colpo (il suo segnale), poi tornano scure.
		var carica_k := clampf(_t_stato / maxf(0.01, float(tempi[1])), 0.0, 1.0)
		var rosso := Color(1.3, 0.86, 0.86) if tipo == "testa_idra" else Color(1.45, 0.86, 0.9)
		sprite.self_modulate = Color.WHITE.lerp(rosso, carica_k) if _t_stato < float(tempi[1]) else Color.WHITE
		if tipo == "testa_idra":
			# L'idra non diventa un palo rosso: si accende la testa (bagliore cremisi dove sta la testa nel foglio).
			_bagliore_testa(carica_k if _t_stato < float(tempi[1]) else 0.0)
		if _t_stato >= float(tempi[1]) and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			# Le chele calano: polvere e schegge di pietra dove battono (l'impatto si vede anche se va a vuoto).
			Effetti.scoppio(get_parent(), global_position + Vector2(verso * 30.0, -2.0), Color(0.72, 0.68, 0.62, 0.85), 10, 70.0, 0.4,
					220.0, false, 1.6, Vector2.UP, 70.0)
	if _affondo and _t_stato < float(tempi[1]) and not (is_on_wall() or _vuoto_davanti()):
		velocity.x = verso * AFFONDO_VELOCITA  # passo in avanti mentre carica il colpo
	var dati_m := MosseNemici.mossa(tipo, mossa)
	# Mosse con preparazione ("carica" nella scheda): la posa ferma della lama alzata, poi il colpo vero.
	var carica := float(dati_m.get("carica", 0.0)) * (COMBO_VELOCE if _veloce else 1.0)
	var anim := _anim_attacco if _anim_attacco != "" else String(dati_m.get("animazione", "attacco"))   # 03 C-06: anche sulla parete
	if carica > 0.0 and _t_stato >= carica and sprite.animazione == anim and not sprite.in_corso and sprite.fotogramma == 0:
		sprite.riproduci(anim, true, 1.0 / COMBO_VELOCE if _veloce else 1.0)
	if mossa == "stoccata":
		_stoccata(dati_m, tempi)
	elif mossa == "mazzata":
		_mazzata(g, dati_m, tempi)
	if _finta and _t_stato >= FINTA_MOMENTO:
		# Finta: interrompe, aspetta che tu reagisca, poi colpisce davvero.
		_finta = false
		_cambia(Stato.INSEGUE)
		_t_pausa = 0.3
		_t_ricarica = 0.0
		_inizia_attacco_dopo_finta()
		return
	if not _colpo_dato and _t_stato >= float(tempi[1]) and _t_stato <= float(tempi[2]):
		for area in _colpo.get_overlapping_areas():
			if area.get_meta("bersaglio", null) == g and g != null:
				_colpo_dato = true
				var danno := int(dati_m.get("danno", 2 if tipo == "bestione" else 1)) + int(_dati.get("danno_extra", 0))   # capobanda
				var spinta := float(dati_m.get("spinta", 240.0 if tipo == "bestione" else 190.0))
				if g.subisci(danno, global_position, spinta, self):
					_danno_inflitto += danno
				else:
					_mancato = true
		if tipo == "bestione" and mossa != "colpo_scudo" and _t_stato - get_physics_process_delta_time() < float(tempi[1]):
			_scossa_ascia()
	if mossa == "artigliata":
		_secondo_artiglio_colpisce(g, dati_m)
	if _t_stato >= float(tempi[0]):
		_verifica_attacco()
		# Combinazione: se sei ancora a portata, un altro colpo subito.
		if _combo_rimasti > 0 and g != null and g.stato != Giocatore.Stato.MORTO:
			var dx := g.global_position.x - global_position.x
			if absf(dx) < float(_dati["portata"]) + 26.0 and absf(g.global_position.y - global_position.y) < 40.0:
				_combo_rimasti -= 1
				verso = 1 if dx > 0.0 else -1
				Rapporto.conta("combo_nemici")
				_inizia_attacco(false, false, true)
				return
		_combo_rimasti = 0
		_veloce = false
		_t_ricarica = maxf(0.25, (0.9 if tipo == "bestione" else 0.5) - 0.06 * potere - 0.02 * _forza)
		if mossa == "stoccata":
			_t_ricarica += 0.4   # la firma lascia scoperti: chi la schiva ha il tempo di rispondere
		if _furioso:
			_t_ricarica *= 0.6
		_cambia(Stato.INSEGUE)


func _scossa_ascia() -> void:
	Effetti.scoppio(get_parent(), global_position + Vector2(verso * 30.0, -2.0), Color(0.55, 0.52, 0.5, 0.7), 8, 60.0, 0.4, 200.0, false)
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and g.global_position.distance_to(global_position) < 200.0:
		g.scuoti(3.0)


func _colpisci_a_contatto(g: Giocatore, danno: int, spinta: float) -> void:
	if g == null or _colpo_dato:
		return
	for area in _bersaglio_giocatore_vicino():
		if area.get_meta("bersaglio", null) == g:
			_colpo_dato = g.subisci(danno, global_position, spinta, self)
			if _colpo_dato:
				_danno_inflitto += danno
			return


func _bersaglio_giocatore_vicino() -> Array:
	_colpo.monitoring = true
	return _colpo.get_overlapping_areas()


func _inizia_attacco_dopo_finta() -> void:
	tattica = "finta_colpo"  # dopo la pausa colpisce senza altre finte
	await get_tree().create_timer(0.3, false).timeout
	if is_instance_valid(self) and stato == Stato.INSEGUE:
		_inizia_attacco(false, false)
		tattica = "finta"


func rotola() -> bool:
	return _t_rotola > 0.0


func _schiva_indietro(velocita: float, salto: float, durata: float) -> void:
	velocity = Vector2(-verso * velocita, salto)
	_t_balzo = durata
	_schivata_in_corso = true
	if sprite.ha("schiva"):
		sprite.riproduci("schiva", true)


func _spazio_dietro(g: Giocatore) -> bool:
	# Dietro chi gioca c'è pavimento e niente muro, cassa o barile per tutta la strada: ci si può rotolare.
	var m := MosseNemici.mossa(tipo, "rotolata")
	var corsa := float(m.get("velocita", 190.0)) * float(m.get("durata", 0.4)) + mezza_larghezza() + 4.0
	if verso * (g.global_position.x - global_position.x) + 20.0 > corsa:
		return false   # chi gioca è troppo lontano: la rotolata finirebbe davanti a lui
	var spazio := get_world_2d().direct_space_state
	var arrivo := Vector2(global_position.x + verso * corsa, global_position.y)
	var muro := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -16), arrivo + Vector2(verso * 10.0, -16),
			Effetti.S_MONDO | Effetti.S_OGGETTI)
	muro.exclude = [get_rid()]
	if not spazio.intersect_ray(muro).is_empty():
		return false
	var terra := PhysicsRayQueryParameters2D.create(arrivo + Vector2(0, -16), arrivo + Vector2(0, 24),
			Effetti.S_MONDO | Effetti.S_PIATTAFORME)
	return not spazio.intersect_ray(terra).is_empty()


func _inizia_rotolata() -> void:
	var m := MosseNemici.mossa(tipo, "rotolata")
	_t_rotola = float(m.get("durata", 0.4))
	_verso_rotola = verso
	_vita_rotola = vita
	_t_parata = 0.0
	sprite.riproduci("rotola", true)
	Rapporto.conta("mossa_rotolata")
	_rotola()


func _rotola() -> void:
	var m := MosseNemici.mossa(tipo, "rotolata")
	verso = _verso_rotola
	velocity.x = 0.0 if is_on_wall() or _vuoto_davanti() else _verso_rotola * float(m.get("velocita", 190.0))


func _stella_stoccata(dove: Vector2, durata: float) -> void:
	# Il segnale della stoccata: una stella bianca sulla punta della lama, che si accende e si spegne durante la
	# preparazione. Senza luci (CanvasItemMaterial senza ombre): si legge anche al buio, come la scia di una lama.
	var stella := Polygon2D.new()
	var punti := PackedVector2Array()
	for k in 8:
		var r := 7.0 if k % 2 == 0 else 1.6
		punti.append(Vector2.from_angle(TAU * k / 8.0 + PI / 4.0 * float(k % 2 == 0)) * r)
	stella.polygon = punti
	stella.color = Color(1.0, 0.97, 0.9)
	stella.material = Catena.materiale()
	stella.position = dove
	stella.z_index = 3
	stella.scale = Vector2.ONE * 0.2
	add_child(stella)
	var tw := stella.create_tween()
	tw.tween_property(stella, "scale", Vector2.ONE * 1.2, durata * 0.45)
	tw.parallel().tween_property(stella, "rotation", PI / 4.0, durata * 0.9)
	tw.tween_property(stella, "scale", Vector2.ONE * 0.6, durata * 0.45)
	tw.parallel().tween_property(stella, "modulate:a", 0.0, durata * 0.45)
	tw.tween_callback(stella.queue_free)


const VELOCITA_ONDA := 480.0   # px/s del fronte dell'onda della mazzata: 150 px in 0,31 s, il tempo di saltare


func _crepa(dove: Vector2) -> void:
	# Lampo e crepa sul pavimento dove l'ascia tocca terra (senza luci: si vede anche al buio).
	var crepa := Rettangoli.new()
	crepa.material = Catena.materiale()
	crepa.z_index = 4
	crepa.position = dove
	for k in 5:
		crepa.aggiungi(Rect2(-18.0 + k * 8.0, -1.0 - float(k % 2), 6.0, 2.0), Color(0.95, 0.92, 0.85))
	get_parent().add_child(crepa)
	var tw := crepa.create_tween()
	tw.tween_property(crepa, "modulate:a", 0.0, 0.5)
	tw.tween_callback(crepa.queue_free)


func _mazzata(g: Giocatore, dati_m: Dictionary, tempi: Array) -> void:
	# Mossa firma del bestione: l'ascia alta dietro la testa con la stella (il segnale), poi giù a terra: un'onda corre
	# lungo il pavimento e colpisce chi ci sta sopra entro il raggio. Si evita saltando (o rotolando).
	var carica := float(dati_m.get("carica", 0.5))
	if _t_stato < carica:
		velocity.x = 0.0
		if not _segnale_dato:
			_segnale_dato = true
			_stella_stoccata(Vector2(-verso * 16.0, -float(TESTA.get(tipo, 50.0)) - 16.0) if tipo != "gigante" else Vector2(0.0, -104.0), carica)
			Suoni.suona("carica", global_position, -4.0, 0.75)
			Rapporto.conta("segnali_mazzata")
		return
	velocity.x = 0.0
	var raggio := float(dati_m.get("raggio", 150.0))
	if not _onda_data and _t_stato >= float(tempi[1]):
		_onda_data = true
		_crepa(global_position + Vector2(verso * 26.0, 0.0))
		if g != null and g.global_position.distance_to(global_position) < 260.0:
			g.scuoti(5.0)
		Rapporto.conta("onde_mazzata")
	if not _onda_data:
		return
	# L'onda corre a velocità costante dai due lati: colpisce quando il suo fronte arriva a chi è a terra.
	var fronte := (_t_stato - float(tempi[1])) * VELOCITA_ONDA
	if fronte <= raggio:
		for lato in [-1.0, 1.0]:
			# Polvere scura a filo del pavimento (revisione 0.1.70: quella color crema saliva al bacino e sembrava scintille).
			Effetti.scoppio(get_parent(), global_position + Vector2(lato * maxf(fronte, 14.0), -2.0), Color(0.5, 0.46, 0.42, 0.9), 9,
					60.0, 0.45, 260.0, false, 1.2, Vector2(lato * 0.5, -1.0), 30.0)
	if not _colpo_dato and g != null and g.is_on_floor() and fronte <= raggio + 16.0 \
			and absf(g.global_position.x - global_position.x) <= fronte and absf(g.global_position.x - global_position.x) > fronte - 40.0 \
			and absf(g.global_position.y - global_position.y) < 26.0:
		_colpo_dato = true
		if g.subisci(int(dati_m.get("danno", 2)), global_position, float(dati_m.get("spinta", 260.0)), self):
			_danno_inflitto += int(dati_m.get("danno", 2))
			Rapporto.conta("colpiti_dall_onda")
		else:
			_mancato = true


func _stoccata(dati_m: Dictionary, tempi: Array) -> void:
	# Mossa firma del Sepolto: lama tirata indietro e un lampo (il suo segnale), poi un affondo lungo.
	var carica := float(dati_m.get("carica", 0.38))
	if _t_stato < carica:
		velocity.x = 0.0
		if not _segnale_dato:   # dal primo fotogramma della preparazione
			_segnale_dato = true
			var punta := global_position + Vector2(verso * 14.0, -22.0)   # la mano che stringe la lama
			_stella_stoccata(Vector2(verso * 22.0, -30.0), carica)   # punta della lama, mano accanto alla testa
			Effetti.scoppio(get_parent(), punta, Color(1.0, 0.98, 0.94), 12, 55.0, 0.35, 0.0, true, 1.3)
			Suoni.suona("carica", global_position, -6.0, 1.5)
			if Dispositivo.profilo.get("luci_doppie", true):
				var lampo := Effetti.luce(Color(1.0, 0.97, 0.92), 30.0, 1.8, 12.0)
				lampo.position = punta - global_position
				add_child(lampo)
				var tw := lampo.create_tween()
				tw.tween_property(lampo, "energy", 0.0, 0.35)
				tw.tween_callback(lampo.queue_free)
			Rapporto.conta("segnali_stoccata")
		return
	if _t_stato < float(tempi[1]) + 0.05 and not (is_on_wall() or _vuoto_davanti() or _corpo_davanti()):
		velocity.x = verso * float(dati_m.get("affondo", 160.0))

# ------------------------------------------------------------------ saltatore

func _inizia_balzo(g: Giocatore, dall_alto: bool) -> void:
	_colpo_dato = false
	_in_balzo = true
	_affondo = false
	_finta = false
	var dx := g.global_position.x - global_position.x if g != null else verso * 80.0
	if absf(dx) > 2.0:
		verso = 1 if dx > 0.0 else -1   # si lancia guardando chi gioca (revisione 0.1.65: a volte volava girato)
		_verso_mostrato = verso
		sprite.flip_h = verso < 0
	var salto := -200.0 if dall_alto else (-250.0 if mossa == "frenesia" else -310.0)
	velocity = Vector2(clampf(dx * 2.0, -260.0, 260.0), salto)
	if tipo in SALTANO:
		# Il ghoul si accuccia prima di lanciarsi (revisione 0.1.65: partiva senza segnale): la spinta arriva dopo. Anche
		# il mimic (revisione 62, scelta 5: "difficile ma giusto", il suo morso da 2 si vede arrivare).
		_spinta_balzo = velocity
		velocity = Vector2.ZERO
	_forma_colpo.position.x = 12.0 * verso
	_cambia(Stato.ATTACCO)
	sprite.riproduci("balzo", true)
	if tipo in SALTANO:
		_deforma(Vector2(0.16, -0.14))   # accucciato: lo slancio arriva con la spinta (in _balzo)
	else:
		_deforma(Vector2(-0.12, 0.14))   # slancio: un attimo allungato verso l'alto
	Rapporto.conta("balzi_saltatore")


func _chiama_compagni(g: Giocatore) -> void:
	# Ti ha visto: lo dice ai compagni vicini (anche a chi dorme).
	var chiamati := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var altro := n as Nemico
		if altro == null or altro == self or altro.stato == Stato.MORTO:
			continue
		if altro.global_position.distance_to(global_position) > RICHIAMO:
			continue
		if altro.abbandonato_da.has(get_instance_id()):
			Rapporto.conta("richiami_ignorati")   # riga 25: mi hai lasciato solo, ora arrangiati
			continue
		if altro.stato in [Stato.DORME, Stato.PATTUGLIA, Stato.FERMO]:
			altro._sveglia_da_richiamo(g.global_position)
			chiamati += 1
	if chiamati > 0:
		Rapporto.conta("richiami")
	# Una nemesi con "rinforzi" non viene da sola.
	if capacita.has("rinforzi") and not _rinforzi_chiamati and not evocato:
		_rinforzi_chiamati = true
		var aiuto := Nemico.new()
		aiuto.tipo = "saltatore" if tipo != "saltatore" else "scheletro"
		aiuto.evocato = true
		aiuto.ondata = ondata
		aiuto.position = posto_vicino(Vector2(-verso * 30.0, -4.0 if tipo not in VOLANTI else 30.0), false)
		aiuto.add_to_group("nemici")
		get_parent().add_child.call_deferred(aiuto)
		Rapporto.conta("rinforzi")


func _accerchia(g: Giocatore, dx: float) -> bool:
	# Vero se in questo fotogramma si sta spostando per prenderti dall'altra parte.
	if tipo not in CORPO_A_CORPO or tipo in SALTANO or _forza < 1:
		return false   # ad accerchiare si impara: dalla seconda ondata, o da veterani
	var mio_lato := -1 if dx > 0.0 else 1    # da che parte di te sono
	if _t_fianco <= 0.0:
		_t_fianco = 0.6
		var prima := _fianco
		_fianco = 0
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			var altro := n as Nemico
			if altro == null or altro == self or altro.tipo not in CORPO_A_CORPO or altro.stato in [Stato.MORTO, Stato.DORME]:
				continue
			var sua := altro.global_position.x - g.global_position.x
			if signf(sua) == float(mio_lato) and absf(sua) < 70.0 and absf(sua) < absf(dx) \
					and absf(altro.global_position.y - global_position.y) < 40.0:
				_fianco = -mio_lato
				if prima == 0:
					Rapporto.conta("accerchiamenti")
				break
	if _fianco == 0 or mio_lato == _fianco:
		return false
	var meta := g.global_position.x + _fianco * 40.0
	var verso_prima := verso
	verso = 1 if meta > global_position.x else -1
	if _corpo_davanti():
		# Coi corpi solidi non si passa attraverso chi gioca o un compagno: niente giro, si combatte da qui.
		verso = verso_prima
		_fianco = 0
		return false
	_cammina(float(_dati["corsa"]) * 1.15)
	return true


func _reagisci_al_colpo(g: Giocatore, dx: float, dy: float) -> bool:
	# Legge il tuo attacco. Vero se in questo fotogramma sta reagendo (parata o passo indietro).
	if _t_parata > 0.0:
		velocity.x = 0.0
		return true
	if _t_rotola > 0.0 or _t_balzo > 0.0:
		return false
	if stato not in [Stato.INSEGUE, Stato.FERMO, Stato.PATTUGLIA] or not g.attacco_in_carica():
		return false
	if absf(dy) > 40.0 or absf(dx) > 72.0 or signf(dx) != float(verso) or _t_ricarica_parata > 0.0:
		return false
	_t_ricarica_parata = 0.9
	var famiglia := g.famiglia_arma()
	var lezione := Memoria.lezione_arma() if nemesi.is_empty() else ""
	# Contro un'arma lenta: un passo indietro mentre carichi, poi si risponde subito.
	if lezione == "punisce_lente" and Armi.LENTE.has(famiglia) and tipo in CORPO_A_CORPO and is_on_floor() \
			and _caso.randf() < 0.3 + 0.04 * _forza:
		_schiva_indietro(170.0, -90.0, 0.25)
		_t_ricarica = 0.0
		_schivate += 1
		Rapporto.conta("letture_arma")
		return true
	# Parata: lo scheletro per natura, gli altri se l'hanno imparata.
	if tipo == "scheletro" or riflesso == "parata" or (capacita.has("parata") and tipo in CORPO_A_CORPO):
		var p := 0.06 + 0.03 * _forza + (0.25 if capacita.has("parata") else 0.0) + (0.2 if riflesso == "parata" else 0.0)
		if lezione == "para_rapide" and Armi.RAPIDE.has(famiglia):
			p += 0.25
		if _caso.randf() < p:
			_t_parata = PARATA_NEMICO
			velocity.x = 0.0
			sprite.riproduci("parata" if sprite.ha("parata") else "fermo", true)
			Rapporto.conta("parate_nemici")
			if ha_mossa("parata"):
				Memoria.esito_tattica(tipo, "mossa:parata", false)   # diventa riuscita se para davvero (_parato)
			return true
	return false


func _controlla_furia() -> void:
	if _furioso or not capacita.has("furia") or vita > maxi(1, int(int(_dati["vita"]) * 0.4)):
		return
	_furioso = true
	_dati["corsa"] = float(_dati["corsa"]) * 1.3
	sprite.modulate = sprite.modulate * Color(1.15, 0.75, 0.7)
	Rapporto.conta("furie")


# ------------------------------------------------------------------ danni

func _graffio(alto: bool) -> void:
	# Il segno dell'artiglio: un arco chiaro che svanisce (si distinguono i due colpi: uno dall'alto, uno dal basso).
	var segno := Node2D.new()   # tre righe d'artiglio, larghe: si leggono anche sul telefono
	segno.z_index = 4
	var y0 := -44.0 if alto else -10.0
	var y1 := -10.0 if alto else -44.0
	for k in 3:
		var arco := Line2D.new()
		var o := Vector2(k * 3.0 * verso, k * 2.0 - 2.0)
		arco.points = PackedVector2Array([Vector2(verso * 6.0, y0) + o, Vector2(verso * 26.0, (y0 + y1) * 0.5) + o, Vector2(verso * 16.0, y1) + o])
		arco.width = 3.0 if k == 1 else 2.0
		arco.default_color = Color(0.9, 0.93, 0.98, 0.95)
		arco.material = Catena.materiale()
		segno.add_child(arco)
	add_child(segno)
	var tw := segno.create_tween()
	tw.tween_interval(0.08)
	tw.tween_property(segno, "modulate:a", 0.0, 0.16)
	tw.tween_callback(segno.queue_free)


func _secondo_artiglio_colpisce(g: Giocatore, dati_m: Dictionary) -> void:
	# Il secondo artiglio prende chi ha schivato il primo arretrando: prima un passo avanti.
	var sec: Array = dati_m.get("secondo", [])
	var tempi_m: Array = dati_m.get("tempi", [0.7, 0.3, 0.42])
	var prima := _t_stato - get_physics_process_delta_time()
	if prima < float(tempi_m[1]) and _t_stato >= float(tempi_m[1]):
		_graffio(true)
	if sec.size() == 2 and prima < float(sec[0]) and _t_stato >= float(sec[0]):
		_graffio(false)
	var contatto := float(SPAZIO.get(tipo, 12.0)) + Giocatore.SPAZIO
	if sec.size() == 2 and _t_stato > float(sec[0]) - 0.1 and _t_stato < float(sec[0]) and not (is_on_wall() or _vuoto_davanti()) \
			and g != null and absf(g.global_position.x - global_position.x) > contatto:
		velocity.x = verso * 140.0   # solo fino al contatto: mai dentro chi gioca
	if g == null or _secondo_artiglio or sec.size() != 2 or _t_stato < float(sec[0]) or _t_stato > float(sec[1]):
		return
	for area in _colpo.get_overlapping_areas():
		if area.get_meta("bersaglio", null) == g:
			_secondo_artiglio = true
			var danno := int(dati_m.get("danno", 1))
			if g.subisci(danno, global_position, float(dati_m.get("spinta", 150.0)), self):
				_danno_inflitto += danno
				_colpo_dato = true
				Rapporto.conta("secondi_artigli")
			return


func _frenesia(g: Giocatore) -> void:
	velocity.x = 0.0
	var tempi := MosseNemici.tempi(tipo, "frenesia")
	if not _segnale_dato:
		# Il segnale: ulula a testa all'indietro, gli occhi si accendono (senza luci: si legge anche al buio).
		_segnale_dato = true
		Suoni.suona("ruggito", global_position, -2.0, 1.35)
		Suoni.suona("frenesia", global_position)   # solo didascalia
		var occhi := Rettangoli.new()   # occhi rossi con un alone, che lampeggiano
		occhi.material = Catena.materiale()
		occhi.aggiungi_poligono(Proiettile.cerchio(7.0), Color(0.7, 0.1, 0.08, 0.3))
		occhi.aggiungi_poligono(Proiettile.cerchio(4.0), Color(0.85, 0.15, 0.1, 0.45))
		occhi.aggiungi(Rect2(-2.5, -1.0, 2.0, 2.0), Color(1.0, 0.4, 0.3))
		occhi.aggiungi(Rect2(0.5, -1.0, 2.0, 2.0), Color(1.0, 0.4, 0.3))
		occhi.position = Vector2(verso * 1.0, -TESTA["saltatore"] + 2.0)
		occhi.z_index = 3
		add_child(occhi)
		var tw := occhi.create_tween().set_loops(3)
		tw.tween_property(occhi, "modulate:a", 0.3, float(tempi[0]) / 6.0)
		tw.tween_property(occhi, "modulate:a", 1.0, float(tempi[0]) / 6.0)
		get_tree().create_timer(float(tempi[0])).timeout.connect(occhi.queue_free)

	if _t_stato >= float(tempi[0]):
		if g != null:
			verso = 1 if g.global_position.x > global_position.x else -1
		_inizia_balzo(g, false)


var _passo_gigante := -1
const TESTA_IDRA := Vector2(-13, -58)   # dove sta la testa nella posa da fermo (foglio collo_idra, che guarda a sinistra)
var _luce_testa: PointLight2D


func _bagliore_testa(k: float) -> void:
	if _luce_testa == null:
		_luce_testa = Effetti.luce(Color(0.95, 0.18, 0.22), 26.0, 0.0, 12.0)
		add_child(_luce_testa)
	# Il foglio guarda a sinistra quando sprite.flip_h è falso: la testa sta dalla parte del verso.
	_luce_testa.position = Vector2(-TESTA_IDRA.x * float(verso), TESTA_IDRA.y)
	_luce_testa.energy = 2.2 * k


# ------------------------------------------------------------------ arpia (ROADMAP riga 11d)
# Corpo d'uccello (Mesh2Motion, CC0) con la testa di una donna (Quaternius): l'arpia antica. Dorme appollaiata, si alza
# in volo quando ti vede e gira sopra di te. La picchiata ha il suo segnale: si ferma, alza le ali e grida, gli occhi si
# accendono di cremisi; alla fine del grido la linea è fissata e scende dritta (si evita rotolando o scattando via).
# Dopo la picchiata risale piano: è il momento di colpirla. Da vicino graffia con gli artigli; cresciuta lancia un
# ventaglio di piume (piume) e ripete la picchiata dall'altra parte senza risalire (doppia, la sua firma).
