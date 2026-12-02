class_name Proiettile
extends Area2D
# Colpi che volano. Dei nemici: la sfera di luce del mago, la freccia delle balestre e dell'arciere
# (feriscono chi gioca e si spezzano con un colpo di spada). Di chi gioca: magia, dardo e freccia
# (feriscono nemici, rompono barili, accendono bracieri, spengono i colpi nemici).
# Tutti si spengono contro i muri.

const COLORE := Color(0.42, 0.86, 1.0)
const COLORE_MAGIA := Color(0.74, 0.52, 1.0)
const COLORE_CERCANTE := Color(0.58, 0.72, 0.86)   # azzurro spento, più freddo e meno acceso della sfera dritta
const AMICI := ["magia_eroe", "dardo", "freccia_eroe", "ascia_eroe"]
# Frecce e dardi cadono un po' mentre volano (traiettoria a parabola) e puntano sempre dove vanno.
# Le sfere di magia volano dritte. Le balestre murate (senza autore) tirano dritto.
const GRAVITA_TIPO := {"freccia": 150.0, "dardo": 90.0, "freccia_eroe": 140.0, "piuma": 60.0}
const LUNGHI := ["freccia", "dardo", "freccia_eroe", "piuma"]

var tipo := "sfera"               # "sfera", "freccia", oppure di chi gioca: "magia_eroe", "dardo", "freccia_eroe"
var velocita := Vector2.ZERO
var danno := 1
var autore: Node                  # chi l'ha lanciata: saprà se è andata a segno
var tattica := ""
var raggio_esplosione := 0.0      # magia caricata: esplode e colpisce tutti attorno
var perfora := 0                  # freccia a carica piena: quanti altri nemici può ancora attraversare
var gravita := -1.0               # -1 = quella del tipo (GRAVITA_TIPO); 0 = dritto
var cerca: Node2D                 # sfera che insegue del mago (riga 10c): vira verso chi gioca
var virata := 0.0                 # radianti al secondo
var durata := -1.0                # -1 = quella del tipo
var _giro: Node2D                 # schegge che girano attorno alla sfera che insegue
var pesante := false
# Riga 19 (fase 15.7): comportamenti che si sommano a ogni tipo.
var rimbalzi := 0                 # quante volte rimbalza sui muri prima di spegnersi
var ritorna := false              # torna da chi l'ha lanciato (passa attraverso i nemici, uno per volta per tratto)
var piccolo := false              # passa fra le sbarre delle grate
var andata := 0.42                # secondi prima di tornare indietro (se non sbatte prima)
var tornando := false
var _rimbalza_ora := false
var _pos_prima := Vector2.ZERO              # dardo mirato del balestriere: più spesso, con la scia
var _gia_colpiti: Array = []
var _vita := 3.5
var _spenta := false
var _colpito := false
var _materiale_colpito := ""	  # di cosa era fatto ciò che ha colpito: dà il tipo di schegge (vedi _svanisci)


static func gravita_di(tipo_colpo: String) -> float:
	return float(GRAVITA_TIPO.get(tipo_colpo, 0.0))


static func lancio(da: Vector2, a: Vector2, velocita_tiro: float, g: float) -> Vector2:
	# Velocità di partenza per arrivare in "a" cadendo con gravità g: un po' più in alto della linea dritta.
	var tempo := maxf(da.distance_to(a) / maxf(velocita_tiro, 1.0), 0.01)
	return (a - da) / tempo - Vector2(0.0, 0.5 * g * tempo)


func _ready() -> void:
	z_index = 12
	if gravita < 0.0:
		gravita = gravita_di(tipo) if (amico() or autore != null) else 0.0
	if amico():
		collision_layer = Effetti.S_COLPI_GIOCATORE
		collision_mask = Effetti.S_MONDO | Effetti.S_BERSAGLI
		add_to_group("tiri_eroe")  # i nemici che hanno imparato a schivarli li guardano arrivare
		match tipo:
			"magia_eroe":
				_vita = 1.6
				_aspetto_sfera(COLORE_MAGIA, 8.0 if raggio_esplosione > 0.0 else 5.0)
			"dardo":
				_vita = 0.9
				_aspetto_lungo("dardo", Vector2(12, 4))
			"ascia_eroe":
				_vita = 4.0
				_aspetto_lungo("ascia_lancio", Vector2(12, 12))
			_:
				_vita = 1.4
				_aspetto_lungo("freccia", Vector2(16, 4))
	else:
		collision_layer = Effetti.S_BERSAGLI
		collision_mask = Effetti.S_MONDO | Effetti.S_BERSAGLIO_GIOCATORE
		set_meta("bersaglio", self)
		add_to_group("sfere")  # il bot le guarda arrivare
		if tipo == "freccia":
			_aspetto_freccia()
		elif tipo == "piuma":
			_aspetto_piuma()
		elif cerca != null:
			_aspetto_cercante()   # più grande, con le schegge attorno: si riconosce da quelle dritte
			add_to_group("sfere_cercanti")
		else:
			_aspetto_sfera(COLORE, 4.0)
	if durata > 0.0:
		_vita = durata
	body_entered.connect(func(corpo: Node2D) -> void:
		if piccolo and corpo is Porta and (corpo as Porta).foglio != "":
			return   # piccolo: passa fra le sbarre della grata
		if ritorna and not tornando:
			if corpo is Struttura:
				_colpisci_nemico(corpo)   # crepa il muro o le assi, poi torna
			_torna()   # sbatte su un muro: torna indietro
			return
		if ritorna:
			return
		if rimbalzi > 0 and not corpo is Struttura:
			_rimbalza_ora = true   # il rimbalzo si calcola al passo dopo (durante i contatti non si interroga la fisica)
			return
		if amico() and corpo is Struttura:
			_colpisci_nemico(corpo)   # un muro crepato o un ripiano di legno: anche un tiro lo crepa
		elif _materiale_colpito == "":
			_materiale_colpito = "pietra"   # un muro: schegge di pietra
		_svanisci())
	area_entered.connect(_su_area)


func amico() -> bool:
	return AMICI.has(tipo)


func _aspetto_sfera(colore: Color, raggio: float) -> void:
	var cerchio := CircleShape2D.new()
	cerchio.radius = raggio
	var forma := CollisionShape2D.new()
	forma.shape = cerchio
	add_child(forma)

	# Tonda, a tre toni freddi dal bordo al centro (prima un rombo bianco liscio: revisione della 0.1.63).
	for strato in [[raggio, colore.darkened(0.35), 0.75], [raggio * 0.68, colore, 0.95], [maxf(1.5, raggio * 0.32), colore.lerp(Color.WHITE, 0.7), 1.0]]:
		var disco := Polygon2D.new()
		disco.polygon = Proiettile.cerchio(float(strato[0]))
		disco.color = Color(strato[1] as Color, float(strato[2]))
		disco.material = Effetti.materiale_luminoso()
		disco.light_mask = 0
		add_child(disco)

	var scia := CPUParticles2D.new()
	scia.amount = Effetti.quantita(10)
	scia.lifetime = 0.35
	scia.local_coords = false
	scia.spread = 180.0
	scia.initial_velocity_min = 2.0
	scia.initial_velocity_max = 10.0
	scia.gravity = Vector2.ZERO
	scia.color = colore
	scia.color_ramp = Effetti.sfumatura()
	scia.material = Effetti.materiale_luminoso()
	scia.light_mask = 0
	add_child(scia)

	if Dispositivo.livello != "bassa":
		add_child(Effetti.luce(colore, 62.0, 0.9, 20.0))


static func cerchio(r: float) -> PackedVector2Array:
	# Un cerchio a pochi lati, arrotondato al mezzo pixel: tondo ma con il passo dei pixel.
	var punti := PackedVector2Array()
	var lati := clampi(int(r * 2.0), 6, 14)
	for k in lati:
		punti.append((Vector2.from_angle(TAU * k / lati) * r * 2.0).round() * 0.5)
	return punti


func _aspetto_cercante() -> void:
	# La sfera che insegue: grande, con tre schegge che le girano attorno e una crepa (si spezza con un colpo).
	_aspetto_sfera(COLORE_CERCANTE, 7.0)
	_giro = Node2D.new()
	add_child(_giro)
	for k in 3:
		var scheggia := Polygon2D.new()
		scheggia.polygon = PackedVector2Array([Vector2(-1.5, 0), Vector2(0, -2.5), Vector2(1.5, 0), Vector2(0, 2.5)])
		scheggia.position = Vector2.from_angle(TAU * k / 3.0) * 11.0
		scheggia.rotation = TAU * k / 3.0
		scheggia.color = COLORE_CERCANTE.lerp(Color.WHITE, 0.4)
		scheggia.material = Effetti.materiale_luminoso()
		scheggia.light_mask = 0
		_giro.add_child(scheggia)
	var crepa := Line2D.new()
	crepa.points = PackedVector2Array([Vector2(-3, -4), Vector2(0, -1), Vector2(-1, 2), Vector2(2, 5)])
	crepa.width = 1.0
	crepa.default_color = COLORE_CERCANTE.darkened(0.6)
	add_child(crepa)
	var pulsa := create_tween().set_loops()
	pulsa.tween_property(self, "scale", Vector2.ONE * 1.15, 0.4)
	pulsa.tween_property(self, "scale", Vector2.ONE * 0.92, 0.4)


func _aspetto_freccia() -> void:
	# Una freccia di balestra murata arriva poco oltre la piastra; quella dell'arciere va più lontano.
	_vita = 1.6 if autore != null else 0.75
	var rett := RectangleShape2D.new()
	rett.size = Vector2(16, 4)
	var forma := CollisionShape2D.new()
	forma.shape = rett
	add_child(forma)
	var s := SpriteAnimato.new()
	s.carica("dardo")   # riga 50: balestre murate e balestriere tirano dardi da 40 cm, sottili (prima un foglio lungo 1,3 m)
	s.light_mask = Effetti.L_DAVANTI
	s.set_process(false)
	add_child(s)
	if autore != null:
		# Dardo del balestriere: legno e ferro scuri. Il dardo mirato è più spesso e lascia una scia.
		if pesante:
			s.scale = s.scale * Vector2(1.0, 1.5)
		s.modulate = Color(0.42, 0.38, 0.38) if pesante else Color(0.68, 0.58, 0.52)
		rett.size = Vector2(10, 4)
		if pesante:
			var scia := Line2D.new()
			scia.points = PackedVector2Array([Vector2(5, 0), Vector2(40, 0)])   # dietro: lo sprite punta a sinistra
			scia.width = 3.0
			scia.gradient = Gradient.new()
			scia.gradient.set_color(0, Color(0.95, 0.9, 0.8, 0.95))
			scia.gradient.set_color(1, Color(0.95, 0.9, 0.8, 0.0))
			scia.material = Catena.materiale()
			add_child(scia)
	rotation = (-velocita).angle()   # lo sprite guarda a sinistra: punta dove vola (prima restava orizzontale)


func _aspetto_piuma() -> void:
	# Piuma dell'arpia (riga 11d; riga 50: lunga 40 cm, prima 76): penna scura con il bordo chiaro, senza luci (si vede anche al buio), che punta dove vola.
	_vita = 1.8
	var rett := RectangleShape2D.new()
	rett.size = Vector2(12, 4)   # il colpo resta largo com'era: cambia solo il disegno
	var forma := CollisionShape2D.new()
	forma.shape = rett
	add_child(forma)
	var bordo := Polygon2D.new()
	bordo.polygon = PackedVector2Array([Vector2(-5.5, 0), Vector2(-1.1, -1.43), Vector2(3.3, -1.1), Vector2(4.95, 0), Vector2(3.3, 1.1), Vector2(-1.1, 1.43)])   # appuntita
	bordo.color = Color(0.46, 0.42, 0.44)
	bordo.material = Catena.materiale()
	add_child(bordo)
	var lama := Polygon2D.new()
	lama.polygon = PackedVector2Array([Vector2(-3.58, 0), Vector2(-0.83, -1.1), Vector2(3.03, -0.77), Vector2(3.58, 0), Vector2(3.03, 0.77), Vector2(-0.83, 1.1)])
	lama.color = Color(0.17, 0.14, 0.17)
	lama.material = Catena.materiale()
	add_child(lama)
	var stelo := Line2D.new()
	stelo.points = PackedVector2Array([Vector2(-5.5, 0), Vector2(-1.65, 0)])   # solo la punta
	stelo.width = 1.0
	stelo.default_color = Color(0.86, 0.8, 0.74)   # il filo di luce: si vede al buio
	stelo.material = Catena.materiale()
	add_child(stelo)
	rotation = (-velocita).angle()   # come le frecce: il lato sinistro punta dove vola


func _aspetto_lungo(foglio: String, misura: Vector2) -> void:
	# Dardo o freccia di chi gioca: sprite che guarda a sinistra, girato verso dove vola.
	var rett := RectangleShape2D.new()
	rett.size = misura
	var forma := CollisionShape2D.new()
	forma.shape = rett
	add_child(forma)
	var s := SpriteAnimato.new()
	s.carica(foglio)
	s.light_mask = Effetti.L_DAVANTI
	s.set_process(false)
	add_child(s)
	rotation = (-velocita).angle()   # lo sprite punta a sinistra: lo giro nella direzione del volo


func _physics_process(delta: float) -> void:
	if _giro != null:
		_giro.rotation += 3.0 * delta
	if virata > 0.0 and is_instance_valid(cerca):
		var voluta := (cerca.global_position + Vector2(0.0, -22.0) - global_position).angle()
		velocita = velocita.rotated(clampf(angle_difference(velocita.angle(), voluta), -virata * delta, virata * delta))
	if _rimbalza_ora:
		_rimbalza()
	if ritorna:
		_vola_e_torna(delta)
		if _spenta:
			return
	velocita.y += gravita * delta
	_pos_prima = global_position
	position += velocita * delta
	if amico() and Engine.get_physics_frames() % 2 == 0:
		var stanza := get_parent() as Stanza
		if stanza != null and stanza.spegni_torce_vicino(global_position, 10.0) > 0:
			_svanisci()   # riga 15: un tiro sulla fiamma spegne la torcia
			return
	if tipo == "ascia_eroe":
		rotation += -signf(velocita.x if velocita.x != 0.0 else 1.0) * 16.0 * delta   # gira in volo
	elif LUNGHI.has(tipo) and velocita.length_squared() > 1.0:
		rotation = (-velocita).angle()
	_vita -= delta
	if _vita <= 0.0:
		_svanisci()


func _su_area(area: Area2D) -> void:
	var chi: Variant = area.get_meta("bersaglio", null)
	if amico():
		_colpisci_nemico(chi)
		return
	if chi is Giocatore and (chi as Giocatore).sta_parando(global_position):
		(chi as Giocatore).subisci(danno, global_position, 150.0, null)   # parato dallo scudo: si spegne qui
		_materiale_colpito = "metallo"
		_svanisci()
		return
	if chi is Giocatore and (chi as Giocatore).subisci(danno, global_position, 150.0, autore if is_instance_valid(autore) else null):   # chi ha tirato può essere già morto
		_colpito = true
		_materiale_colpito = "carne"
		if tipo == "freccia" and autore == null:
			Rapporto.conta("trappole_subite")
			Rapporto.evento("trappola", {"cosa": "freccia", "x": roundi(global_position.x)})
		_svanisci()


func _colpisci_nemico(chi: Variant) -> void:
	# Tiro di chi gioca: nemici, barili, bracieri, colpi nemici (che si spengono insieme al tiro).
	if chi == null or not is_instance_valid(chi) or chi is Giocatore or (chi is Proiettile and (chi as Proiettile).amico()):
		return
	if not chi.has_method("subisci"):
		return
	if _gia_colpiti.has(chi):
		return
	_gia_colpiti.append(chi)
	var a_segno := false
	if chi is Nemico:
		a_segno = (chi as Nemico).subisci(danno, global_position - velocita.normalized() * 10.0, 110.0,
				"magia" if tipo == "magia_eroe" else "tiro",
				{"munizione": "magia" if tipo == "magia_eroe" else ("dardi" if tipo == "dardo" else ("ascia" if tipo == "ascia_eroe" else "frecce"))})
		if a_segno:
			Rapporto.conta("tiri_a_segno")
	else:
		a_segno = chi.subisci(danno, global_position, 110.0)
	if a_segno:
		_materiale_colpito = Effetti.materiale_di(chi)
	if a_segno and is_instance_valid(autore) and autore.has_method("scuoti"):
		autore.call("scuoti", 1.5)
	if ritorna:
		return   # passa attraverso e prosegue (o torna)
	if chi is Nemico and perfora > 0:
		perfora -= 1   # trapassa e prosegue
		Rapporto.conta("nemici_trapassati")
		return
	_svanisci()


static func _esplodi(dove: Node, punto: Vector2, danno_esplosione: int, raggio: float, chi: Node, esclusi: Array) -> void:
	# Sfera caricata: colpisce tutti i nemici attorno. Statica e chiamata dopo: il proiettile è già sparito.
	if not is_instance_valid(dove):
		return
	var colpiti := 0
	for n: Node in dove.get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico == null or esclusi.has(nemico) or not nemico.bersagliabile():
			continue
		if nemico.centro().distance_to(punto) <= raggio:
			if nemico.subisci(danno_esplosione, punto, 160.0, "magia", {"effetto": "fuoco"}):   # riga 30: l'esplosione brucia
				colpiti += 1
	Rapporto.conta("esplosioni")
	Suoni.suona("esplosione", punto)
	if colpiti > 1:
		Rapporto.conta("esplosioni_multiple")
	Effetti.scoppio(dove, punto, COLORE_MAGIA, 24, 160.0, 0.45, 0.0)
	if is_instance_valid(chi) and chi.has_method("scuoti"):
		chi.call("scuoti", 3.0)


func _torna() -> void:
	tornando = true
	_gia_colpiti.clear()   # al ritorno può colpire di nuovo chi ha già colpito
	collision_mask = Effetti.S_BERSAGLI   # tornando non si ferma sui muri: arriva sempre in mano
	Suoni.suona("fendente", global_position, -8.0, 1.4)


func _vola_e_torna(delta: float) -> void:
	# Come un boomerang: dritto per "andata" secondi, poi frena e torna verso chi l'ha lanciato, sempre più veloce.
	if not is_instance_valid(autore):
		_svanisci()
		return
	if not tornando:
		andata -= delta
		if andata <= 0.0:
			_torna()
		return
	var mano: Vector2 = (autore as Node2D).global_position + Vector2(0.0, -26.0)
	var verso_mano := mano - global_position
	if verso_mano.length() < 16.0:
		if autore.has_method("riprendi_lancio"):
			autore.call("riprendi_lancio")
		_spenta = true
		queue_free()
		return
	var v := maxf(velocita.length(), 260.0) + 300.0 * delta
	velocita = velocita.lerp(verso_mano.normalized() * v, minf(1.0, 6.0 * delta))
	_vita = maxf(_vita, 0.5)   # tornando non scade


func _rimbalza() -> void:
	_rimbalza_ora = false
	var dir := velocita.normalized()
	var q := PhysicsRayQueryParameters2D.create(_pos_prima - dir * 4.0, global_position + dir * 10.0, Effetti.S_MONDO)
	var r := get_world_2d().direct_space_state.intersect_ray(q)
	if r.is_empty():
		return
	var normale: Vector2 = r["normal"]
	velocita = velocita.bounce(normale) * 0.8
	global_position = (r["position"] as Vector2) + normale * 3.0
	rimbalzi -= 1
	Effetti.scoppio(get_parent(), global_position, Color(0.9, 0.8, 0.6, 0.9), 4, 50.0, 0.2, 0.0)
	Suoni.suona("impatto_tiro", global_position, -8.0, 1.5)
	Rapporto.conta("rimbalzi_tiri")


func subisci(_danno: int, _da: Vector2, _spinta: float) -> bool:
	Rapporto.conta("frecce_spezzate" if tipo == "freccia" else "magie_spezzate")
	_svanisci()
	return true


func _svanisci() -> void:
	if _spenta:
		return
	_spenta = true
	if raggio_esplosione > 0.0:
		Proiettile._esplodi.call_deferred(get_parent(), global_position, danno, raggio_esplosione, autore, _gia_colpiti.duplicate())
	if is_instance_valid(autore) and autore.has_method("esito_sfera"):
		autore.esito_sfera(tattica, _colpito)
	if raggio_esplosione <= 0.0:
		Suoni.suona("impatto_tiro", global_position, -6.0, 0.8 if tipo in ["sfera", "magia_eroe"] else 1.2)
	match tipo:
		"freccia", "freccia_eroe", "dardo":
			if _materiale_colpito != "":
				# Schegge di ciò che ha colpito, nella direzione del volo (a metà forza: sono colpi piccoli).
				Effetti.impatto(get_parent(), global_position, _materiale_colpito, signf(velocita.x), 0.6)
			else:
				Effetti.scoppio(get_parent(), global_position, Color(0.6, 0.5, 0.4, 0.8), 6, 60.0, 0.3, 200.0, false)
		"magia_eroe":
			Effetti.scoppio(get_parent(), global_position, COLORE_MAGIA, 10, 80.0, 0.35, 0.0)
		_:
			Effetti.scoppio(get_parent(), global_position, COLORE, 8, 70.0, 0.3, 0.0)
	queue_free()
