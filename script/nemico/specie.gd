extends "res://script/nemico/mosse.gd"
# Nemico: creature dell'acqua, figure a più pezzi, arpia, ambiente come arma.

# Pezzi di ogni figura (riga 11b): [tipo, spostamento dal capo]. Il kraken è sotto il pavimento (non si vede), l'idra è
# il corpo da cui escono i colli.
const PEZZI_FIGURA := {
	"kraken": [["tentacolo", Vector2(-130, 0)], ["tentacolo", Vector2(0, 0)], ["tentacolo", Vector2(130, 0)]],
	"idra": [["testa_idra", Vector2(-22, -12)], ["testa_idra", Vector2(2, -20)], ["testa_idra", Vector2(24, -10)]],
}
const RICRESCITA_IDRA := 7.0   # una testa tagliata ricresce una volta dopo tanti secondi, se ne resta un'altra viva
const LANTERNA := Vector2(22, -8)        # lanterna sulla fronte del pesce abissale rispetto al centro (foglio pesce_abissale, a destra): si accende
const MIRA_PESCE := 0.65                 # il pesce si ferma e la lanterna lampeggia tanto prima di scattare (il suo segnale)
const SCATTO_PESCE := 1.0                # quanto dura lo scatto al massimo
const PORTATA_SCATTO := 130.0            # scatta solo da così vicino (165 px/s per SCATTO_PESCE: arriva sempre)
const RIPOSO_PESCE := 2.4                # dopo un assalto torna a girare per tanto
const CICLO_MEDUSA := 1.7                # una pulsazione: spinta in su, poi lenta discesa
const RIPOSO_MEDUSA := 1.2               # fra una puntura e l'altra
const MARGINE_ACQUA := 10.0              # resta così lontana dalla superficie e dal fondo
const TINTA_ACQUATICI := Color(0.82, 0.88, 1.0)
const TINTA_PESCE := Color(0.8, 0.85, 0.98)   # scuro ma leggibile senza la luce degli occhi (riga 48: chiaro sembrava uno squalo qualunque)
const LUCE_LANTERNA := 0.45
const LUCE_MEDUSA := 0.35
const AVVISO_MEDUSA := 0.65              # i tentacoli si accendono di rosso tanto prima di pungere
const COLORE_PUNTURA := Color(0.85, 0.16, 0.2)

var _acqua := Rect2()                    # il rettangolo d'acqua dove vive (non ne esce mai)
var _assalto := ""                       # pesce: "" (gira), "mira", "scatto", "torna"
var _t_assalto := 0.0
var _t_riposo := 0.0
var _dir_scatto := Vector2.ZERO
var _fase_medusa := 0.0


func _prepara_acquatico() -> void:
	var stanza := get_parent() as Stanza
	if stanza != null:
		_acqua = stanza.acqua_in(position).get("rett", Rect2())
	_fase_medusa = _caso.randf() * CICLO_MEDUSA
	_ombra.visible = false   # nell'acqua niente ombra sul muro
	if ombra != null:
		ombra.visible = false
	# Sopra il velo dell'acqua come chi nuota (Giocatore.Z_SOTT_ACQUA), con la stessa tinta: altrimenti al buio spariscono.
	z_index = Giocatore.Z_SOTT_ACQUA
	sprite.self_modulate = TINTA_ACQUATICI if tipo == "medusa" else TINTA_PESCE   # non più chiari di chi nuota
	if tipo == "pesce":
		_lume = Effetti.luce(Color(0.95, 0.9, 0.62), 30.0, LUCE_LANTERNA, 14.0)   # piccola
		_lume.range_item_cull_mask = Effetti.L_SFONDO   # rischiara l'acqua e il muro, non il suo corpo (che resta scuro)
		_lume.position = Vector2(LANTERNA.x * verso, LANTERNA.y)
		# La lampadina della lanterna si vede da sola, anche lontano dalle torce: un punto chiaro senza luci.
		var punto := Node2D.new()
		punto.name = "Lampadina"
		var alone := Sprite2D.new()   # alone morbido (la forma delle luci del gioco), non un disco pieno
		alone.texture = Effetti.texture_luce()
		alone.scale = Vector2.ONE * (10.0 / 64.0)
		alone.modulate = Color(1.0, 0.9, 0.55, 0.5)
		var somma := CanvasItemMaterial.new()   # additiva: la texture delle luci ha il fondo nero
		somma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		somma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		alone.material = somma
		var nucleo := Polygon2D.new()
		nucleo.polygon = Proiettile.cerchio(1.8)
		nucleo.color = Color(1.0, 0.98, 0.8)
		var senza_luci := CanvasItemMaterial.new()
		senza_luci.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		punto.material = senza_luci
		nucleo.use_parent_material = true
		punto.add_child(alone)
		punto.add_child(nucleo)
		_lume.add_child(punto)
	else:
		_lume = Effetti.luce(Color(0.6, 0.68, 0.8), 26.0, LUCE_MEDUSA, 14.0)
	add_child(_lume)


func nuota_in(g: Giocatore) -> bool:
	# Chi gioca è nella sua stessa acqua (e nuota): solo allora il pesce lo assale.
	return g != null and g.stato == Giocatore.Stato.NUOTO and _acqua.has_point(g.global_position + Vector2(0, -12))


func assalto_imminente() -> bool:
	# Il pesce ha visto chi nuota e sta per scattare (o scatta): il bot lo legge qui.
	return tipo == "pesce" and _assalto in ["mira", "scatto"]


func _acquatico(g: Giocatore, delta: float) -> void:
	if _acqua.size == Vector2.ZERO:
		velocity = Vector2.ZERO
		return
	_t_riposo = maxf(0.0, _t_riposo - delta)
	if tipo == "pesce":
		_pesce(g, delta)
		if _assalto != "scatto" and g != null and nuota_in(g):
			var lontano := global_position - (g.global_position + Vector2(0, -12))
			if lontano.length() < 30.0:   # mai sopra chi nuota: si scosta
				velocity += lontano.normalized() * 80.0
	else:
		_medusa(g, delta)
	sprite.flip_h = verso < 0
	if tipo == "pesce" and is_instance_valid(_lume):
		_lume.position = Vector2(LANTERNA.x * verso, LANTERNA.y)


func _pesce(g: Giocatore, delta: float) -> void:
	if _assalto != "scatto":
		sprite.scale = sprite.scala_base   # anche dopo un colpo subito a metà scatto
	var dentro := nuota_in(g)
	var bersaglio := g.global_position + Vector2(0, -12) if g != null else global_position
	match _assalto:
		"":
			# Gira avanti e indietro nella parte bassa dell'acqua, ondeggiando.
			var limite_s := _acqua.position.x + 24.0
			var limite_d := _acqua.end.x - 24.0
			if (verso < 0 and global_position.x < limite_s) or (verso > 0 and global_position.x > limite_d) or is_on_wall():
				verso = -verso
			var quota := _casa.y + sin(_t_vivo * 1.3) * 10.0
			velocity = Vector2(verso * float(_dati["passo"]), clampf((quota - global_position.y) * 2.0, -30.0, 30.0))
			if sprite.animazione != "nuota":
				sprite.riproduci("nuota")
			_lume.energy = LUCE_LANTERNA
			_lampadina(1.0)
			var vicino := dentro and _t_riposo <= 0.0 and global_position.distance_to(bersaglio) < float(_dati["vista"]) and _vede(g)
			if vicino and global_position.distance_to(bersaglio) > PORTATA_SCATTO:
				# Ti ha visto ma sei lontano: si avvicina piano, la lanterna avanti.
				var verso_te := (bersaglio - global_position).normalized()
				velocity = verso_te * float(_dati["passo"]) * 1.8
				verso = 1 if verso_te.x > 0.0 else -1
			elif vicino:
				_assalto = "mira"
				_t_assalto = MIRA_PESCE
				verso = 1 if bersaglio.x > global_position.x else -1
				sprite.riproduci("slancio", true)
				Suoni.suona("risveglio", global_position, -10.0, 1.6)
				Rapporto.conta("assalti_pesce")
		"mira":
			# Si ferma e arretra caricandosi, la lanterna lampeggia forte e si gonfia: poi scatta dove sei adesso.
			_t_assalto -= delta
			velocity = velocity.move_toward(Vector2(-verso * 34.0, 0.0), 260.0 * delta)
			verso = 1 if bersaglio.x > global_position.x else -1
			var lampo := 1.0 if fmod(_t_assalto, 0.16) < 0.09 else 0.35
			var cresce := 1.0 - _t_assalto / MIRA_PESCE   # la lampadina si gonfia fino allo scatto
			_lume.energy = LUCE_LANTERNA + 2.4 * lampo
			_lampadina((1.2 + 1.8 * cresce) * lampo + 1.0 - lampo)
			if _t_assalto <= 0.0:
				_assalto = "scatto"
				_t_assalto = SCATTO_PESCE
				_dir_scatto = (bersaglio - global_position).normalized() if dentro else Vector2(verso, 0)
				_colpo_dato = false
				_forma_colpo.position = Vector2(12.0 * verso, 0.0)
				_lampadina(1.0)
				sprite.riproduci("scatto")
				sprite.scale = Vector2(1.22, 0.86) * sprite.scala_base   # allungato nello scatto
		"scatto":
			# Dritto con la bocca avanti; si ferma al contatto (mai dentro chi gioca) e lì morde.
			_t_assalto -= delta
			var davanti := (bersaglio - global_position).dot(_dir_scatto)
			velocity = _dir_scatto * float(_dati["corsa"])
			_forma_colpo.position = Vector2(12.0 * verso, 0.0)
			_colpisci_a_contatto(g, 1, 170.0)
			if Engine.get_physics_frames() % 3 == 0:   # scia di bolle dietro la coda
				Effetti.scoppio(get_parent(), global_position - _dir_scatto * 14.0, Color(0.7, 0.8, 0.9, 0.7), 3, 25.0, 0.5, -30.0, false, 1.2)
			var passato := davanti < 2.0   # arrivato alla sua altezza senza averlo preso: non lo attraversa
			if _colpo_dato or _t_assalto <= 0.0 or passato or is_on_wall():   # sul fondo o sotto la volta scivola e continua
				if _colpo_dato:
					sprite.riproduci("morso", true)
				velocity = -_dir_scatto * 90.0   # rimbalza indietro: i due corpi si separano
				sprite.scale = Vector2.ONE * sprite.scala_base
				_assalto = "torna"
				_t_assalto = 1.0
				_t_riposo = RIPOSO_PESCE
				_registra_assalto("mossa:morso", _colpo_dato)
		"torna":
			_t_assalto -= delta
			var verso_casa := (_casa - global_position)
			velocity = velocity.move_toward(verso_casa.normalized() * float(_dati["passo"]) * 1.5, 260.0 * delta)
			if absf(verso_casa.x) > 4.0:
				verso = 1 if verso_casa.x > 0.0 else -1
			if _t_assalto <= 0.0 and (sprite.animazione != "morso" or not sprite.in_corso):
				_assalto = ""
				sprite.riproduci("nuota")


func _medusa(g: Giocatore, delta: float) -> void:
	# Pulsa: una spinta in su e una lenta discesa; va alla deriva attorno a casa, verso chi nuota vicino.
	_fase_medusa = fmod(_fase_medusa + delta, CICLO_MEDUSA)
	var su := _fase_medusa < CICLO_MEDUSA * 0.35
	var vy := -34.0 if su else 13.0
	if global_position.y < _casa.y - 26.0:
		vy = maxf(vy, 6.0)
	elif global_position.y > _casa.y + 26.0:
		vy = minf(vy, -10.0)
	var meta_x := _casa.x + sin(_t_vivo * 0.35) * 40.0
	if nuota_in(g) and g.global_position.distance_to(global_position) < float(_dati["vista"]):
		meta_x = g.global_position.x
	var vx := clampf((meta_x - global_position.x) * 0.5, -float(_dati["corsa"]), float(_dati["corsa"]))
	velocity = velocity.move_toward(Vector2(vx, vy), 90.0 * delta)
	if absf(vx) > 2.0:
		verso = 1 if vx > 0.0 else -1
	# Chi le arriva vicino: i tentacoli si accendono di rosso (il suo segnale), poi punge chi la tocca e riposa.
	var vicino := nuota_in(g) and g.global_position.distance_to(global_position) < 46.0
	if nuota_in(g):
		var via := global_position - (g.global_position + Vector2(0, -12))
		if via.length() < 24.0:   # mai sopra chi nuota: si scosta (non è solida, ma una figura dentro l'altra non si legge)
			velocity += via.normalized() * 70.0
	if _t_riposo <= 0.0 and _t_assalto <= 0.0 and vicino:
		_t_assalto = AVVISO_MEDUSA
		_lume.color = COLORE_PUNTURA
	if _t_assalto > 0.0:
		_t_assalto -= delta
		_lume.energy = LUCE_MEDUSA + 1.6 * (1.0 - _t_assalto / AVVISO_MEDUSA)
		sprite.self_modulate = TINTA_ACQUATICI.lerp(Color(1.4, 0.6, 0.65), 1.0 - _t_assalto / AVVISO_MEDUSA)
		if _t_assalto <= 0.0:
			sprite.riproduci("punge", true)   # tentacoli tesi verso il basso: la puntura
			_colpo_dato = false
			_colpisci_a_contatto(g, 1, 130.0)
			if _colpo_dato:   # lo schizzo sul punto colpito, poi si stacca e risale
				Effetti.scoppio(get_parent(), g.global_position + Vector2(0, -12), Color(0.9, 0.2, 0.25, 0.95), 10, 60.0, 0.35, -20.0, false,
						1.4, Vector2.UP, 120.0)
			velocity = Vector2(0, -70)
			_t_riposo = RIPOSO_MEDUSA
			_registra_assalto("mossa:puntura", _colpo_dato)
			if _colpo_dato:
				Rapporto.conta("punture_medusa")
				g.applica_stato("rallentato", 2.5)   # riga 31: il veleno della medusa
			var tw := create_tween().set_parallel()
			tw.tween_property(_lume, "energy", LUCE_MEDUSA, 0.6)
			tw.tween_property(_lume, "color", Color(0.6, 0.68, 0.8), 0.6)
			tw.tween_property(sprite, "self_modulate", TINTA_ACQUATICI, 0.6)
	if not sprite.in_corso or sprite.animazione != "punge":
		if sprite.animazione != "nuota":
			sprite.riproduci("nuota")


func avviso_medusa() -> bool:
	return tipo == "medusa" and _t_assalto > 0.0


func _lampadina(scala: float) -> void:
	var punto := _lume.get_node_or_null("Lampadina") as Node2D if is_instance_valid(_lume) else null
	if punto != null:
		punto.scale = Vector2.ONE * scala


func _registra_assalto(nome: String, riuscito: bool) -> void:
	# Come le altre mosse: i conti in Memoria.tattiche (il pesce sceglierà quando scattare, più avanti).
	Memoria.esito_tattica(tipo, nome, riuscito)


func _resta_in_acqua(delta: float) -> void:
	# Non esce mai dall'acqua: né sopra la superficie (da morto ci arriva e galleggia) né oltre i bordi.
	if _acqua.size == Vector2.ZERO:
		return
	var p := global_position + velocity * delta
	var alto := _acqua.position.y + (2.0 if stato == Stato.MORTO else MARGINE_ACQUA)
	if p.y < alto and velocity.y < 0.0:
		velocity.y = 0.0 if stato == Stato.MORTO else absf(velocity.y) * 0.3
	if p.y > _acqua.end.y - MARGINE_ACQUA and velocity.y > 0.0:
		velocity.y = 0.0
	if (p.x < _acqua.position.x + 8.0 and velocity.x < 0.0) or (p.x > _acqua.end.x - 8.0 and velocity.x > 0.0):
		velocity.x = 0.0


# ------------------------------------------------------------------ figure a più pezzi (riga 11b, fase 15.6)

var _morte_pezzo: Array = []       # capo: quando è morto il pezzo di ogni posto (-1 = vivo)
var _ricresciuti: Array = []       # idra: quante volte è ricresciuta la testa di ogni posto
var capo_figura: Nemico = null     # pezzo: il suo capo
var _t_figura := 0.0


func _prepara_figura() -> void:
	collision_mask = 0   # fermi e senza fisica: non cadono, non spingono
	collision_layer = 0
	_ombra.visible = false
	if tipo == "kraken":
		sprite.visible = false   # il kraken è sotto il pavimento: si vedono solo i tentacoli
		if ombra != null:
			ombra.visible = false
	if tipo in CAPI:
		_bersaglio.set_deferred("monitorable", false)   # invulnerabile finché ha pezzi vivi
		_crea_pezzi.call_deferred()
	else:
		# Il buco nel pavimento da cui esce (tentacolo) o il punto del corpo da cui parte il collo.
		if tipo == "tentacolo":
			sprite.visible = false   # dentro il buco finché non arrivi
			_bersaglio.set_deferred("monitorable", false)
			var buco := Polygon2D.new()
			var punti := PackedVector2Array()
			for i in 14:
				var a := TAU * float(i) / 14.0
				punti.append(Vector2(cos(a) * 21.0 * (0.85 + 0.15 * sin(a * 3.0)), sin(a) * 5.0 + 1.0))
			buco.polygon = punti
			buco.color = Color(0.06, 0.05, 0.07)
			buco.z_index = -1
			buco.show_behind_parent = true
			add_child(buco)
			# Un velo freddo nel fondo del buco e le schegge della lastra rotta davanti alla base (il tentacolo esce da sotto).
			var fondo := Polygon2D.new()
			fondo.polygon = PackedVector2Array([Vector2(-9, 1), Vector2(-4, -1), Vector2(4, -1), Vector2(9, 1), Vector2(4, 3), Vector2(-4, 3)])
			fondo.color = Color(0.22, 0.28, 0.36, 0.55)
			fondo.z_index = -1
			fondo.show_behind_parent = true
			add_child(fondo)
			var caso := RandomNumberGenerator.new()
			caso.seed = hash(id_posto) + int(position.x)
			var schegge := Node2D.new()
			schegge.z_index = 1   # davanti alla base del tentacolo
			for k in 7:
				var x := -22.0 + k * 7.0 + caso.randf_range(-1.5, 1.5)
				var h := caso.randf_range(2.0, 5.0)
				var w := caso.randf_range(3.5, 6.0)
				var pietra := Polygon2D.new()
				pietra.polygon = PackedVector2Array([Vector2(x, 3), Vector2(x + w * 0.2, 3 - h), Vector2(x + w * 0.8, 3 - h - caso.randf_range(-1.0, 1.0)), Vector2(x + w, 3)])
				pietra.color = Color(0.46, 0.44, 0.5).darkened(caso.randf_range(0.0, 0.25))
				schegge.add_child(pietra)
			add_child(schegge)
			# Crepe nella lastra attorno al buco: si vede che sotto c'è qualcosa anche quando il tentacolo è dentro.
			var crepe := Node2D.new()
			crepe.z_index = -1
			crepe.show_behind_parent = true
			for k in 5:
				var linea := Line2D.new()
				linea.width = 1.2
				linea.default_color = Color(0.08, 0.07, 0.09)
				var dir := -1.0 if k % 2 == 0 else 1.0
				var x0 := dir * caso.randf_range(18.0, 22.0)
				linea.add_point(Vector2(x0, caso.randf_range(-1.0, 2.0)))
				linea.add_point(Vector2(x0 + dir * caso.randf_range(6.0, 10.0), caso.randf_range(-2.0, 3.0)))
				linea.add_point(Vector2(x0 + dir * caso.randf_range(12.0, 18.0), caso.randf_range(-1.0, 3.0)))
				crepe.add_child(linea)
			add_child(crepe)


func _crea_pezzi() -> void:
	var elenco: Array = PEZZI_FIGURA.get(tipo, [])
	for i in elenco.size():
		pezzi_figura.append(null)
		_morte_pezzo.append(-1.0)
		_ricresciuti.append(0)
		_nasci_pezzo(i, false)


func _nasci_pezzo(i: int, ricresce: bool) -> void:
	var voce: Array = PEZZI_FIGURA[tipo][i]
	var n: Nemico = load("res://script/nemico.gd").new()
	n.tipo = voce[0]
	n.evocato = true   # niente esperienza né bottino: li ha il capo
	n.capo_figura = self
	n.position = position + (voce[1] as Vector2)
	n.verso = verso if tipo == "idra" else (1 if i % 2 == 0 else -1)
	n.ondata = ondata
	if has_meta("sotterraneo"):
		n.set_meta("sotterraneo", true)
	n.add_to_group("nemici")
	get_parent().add_child(n)
	if tipo == "idra":
		n.z_index = z_index + (1 if i == 1 else -1)   # la testa di mezzo davanti, le altre dietro il corpo
	pezzi_figura[i] = n
	_morte_pezzo[i] = -1.0
	if ricresce:
		# Una testa nuova esce dal moncone: cresce dal basso, con un getto scuro.
		var piena := n.sprite.scale
		n.sprite.scale = Vector2(piena.x, 0.05)
		n.sprite.create_tween().tween_property(n.sprite, "scale", piena, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Effetti.scoppio(get_parent(), n.global_position + Vector2(0, -6), Color(0.3, 0.34, 0.28, 0.9), 12, 70.0, 0.5, 200.0, false, 1.6)
		Rapporto.conta("teste_ricresciute")


func _capo(delta: float) -> void:
	velocity = Vector2.ZERO
	_t_figura += delta
	if pezzi_figura.is_empty():
		return
	for i in pezzi_figura.size():
		var n: Variant = pezzi_figura[i]
		var morto := not is_instance_valid(n) or (n as Nemico).stato == Stato.MORTO
		if morto and _morte_pezzo[i] < 0.0:
			_morte_pezzo[i] = _t_figura
	var vivi := pezzi_vivi()
	if vivi == 0:
		# Tutti i pezzi tagliati: la figura muore (bottino, esperienza e memoria come un nemico qualsiasi).
		vita = 0
		_ultima_arma = "mischia"
		_muori(0.0)
		if tipo == "idra":
			Effetti.cenere(get_parent(), global_position + Vector2(0, -20), 48)
		return
	if tipo == "idra":
		# Ogni testa tagliata ricresce una volta, se nel frattempo non sono state tagliate tutte.
		for i in pezzi_figura.size():
			if _morte_pezzo[i] < 0.0:
				continue
			_moncone(i, true)
			var manca: float = RICRESCITA_IDRA - (_t_figura - float(_morte_pezzo[i]))
			var ferita := (_monconi[i] as Node).get_node("Ferita") as Polygon2D
			var luce_m := (_monconi[i] as Node).get_node("Luce") as PointLight2D
			if _ricresciuti[i] == 0 and manca < 2.0:
				# Sta per ricrescere: la ferita pulsa forte di cremisi e gocciola (il segnale: è ora di allontanarsi).
				var battito := absf(sin(_t_figura * 6.0))
				ferita.color = Color(0.42, 0.08, 0.12).lerp(Color(0.85, 0.2, 0.24), battito)
				luce_m.energy = 1.2 * battito
				(_monconi[i] as Node2D).scale = Vector2.ONE * (1.0 + 0.12 * battito)
				if Engine.get_physics_frames() % 20 == 0:
					Effetti.scoppio(get_parent(), (_monconi[i] as Node2D).global_position + Vector2(0, -26), Color(0.7, 0.12, 0.16, 0.9),
							3, 30.0, 0.5, 260.0, false, 1.2, Vector2.UP, 40.0)
			if _ricresciuti[i] == 0 and manca <= 0.0:
				_ricresciuti[i] = 1
				_moncone(i, false)
				_nasci_pezzo(i, true)


func _radicato(g: Giocatore, dx: float, dy: float) -> void:
	# Fermo dove è nato: guarda chi gioca e, quando è a portata, lo sferza (tentacolo) o lo morde (testa).
	velocity = Vector2.ZERO
	if g == null:
		return
	if tipo == "tentacolo":
		# Esce dal buco quando arrivi (mai se ci sei sopra), rientra quando te ne vai.
		if not _emerso:
			if absf(dx) < 190.0 and absf(dx) > 26.0 and absf(dy) < 90.0:
				emergi()
			return
		if absf(dx) > 340.0 and _t_ricarica <= 0.0:
			_rientra()
			return
	if absf(dx) > 2.0:
		verso = 1 if dx > 0.0 else -1
	if sprite.animazione != "fermo":
		sprite.riproduci("fermo")
	if stato != Stato.INSEGUE:
		_cambia(Stato.INSEGUE)
	var portata := float(_dati["portata"])
	if _t_ricarica <= 0.0 and absf(dx) < portata and dy > -70.0 and dy < 30.0 and _posto_per_attaccare():
		var scelte: Array = MosseNemici.attive(tipo, 0, 1, [], _caso)
		var m: String = MosseNemici.preferita(scelte, Memoria.tattiche.get(tipo, {}), _caso, tipo)
		_inizia_attacco(false, false, false, m)
		_t_ricarica = 1.1 + _caso.randf() * 0.6


var _monconi := {}         # idra: posto -> moncone disegnato mentre la testa ricresce


func emergi() -> void:
	if _emerso or stato == Stato.MORTO:
		return
	_emerso = true
	sprite.visible = true
	_bersaglio.set_deferred("monitorable", true)
	var piena := sprite.scala_base
	sprite.scale = Vector2(piena.x, piena.y * 0.05)
	sprite.create_tween().tween_property(sprite, "scale", piena, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -2), Color(0.45, 0.42, 0.4, 0.9), 12, 90.0, 0.45, 260.0, false,
			1.8, Vector2.UP, 50.0)   # schegge della lastra
	_t_ricarica = 0.5   # appena uscito non colpisce subito: si vede prima
	Rapporto.conta("tentacoli_emersi")


func _rientra() -> void:
	_emerso = false
	_bersaglio.set_deferred("monitorable", false)
	var tw := sprite.create_tween()
	tw.tween_property(sprite, "scale", Vector2(sprite.scala_base.x, sprite.scala_base.y * 0.05), 0.35)
	tw.tween_callback(func() -> void: sprite.visible = false)


func _moncone(i: int, mostra: bool) -> void:
	# Idra: al posto della testa tagliata il moncone del collo (stesso tono, contorno scuro) con la carne aperta cremisi,
	# che pulsa forte e gocciola prima della ricrescita.
	if not mostra:
		if _monconi.has(i):
			(_monconi[i] as Node).queue_free()
			_monconi.erase(i)
		return
	if _monconi.has(i):
		return
	var m := Node2D.new()
	var forma := PackedVector2Array([Vector2(-7, 2), Vector2(-6, -14), Vector2(-5, -26), Vector2(-2, -23), Vector2(0, -28),
			Vector2(3, -24), Vector2(5, -27), Vector2(6, -14), Vector2(7, 2)])
	var contorno := Polygon2D.new()
	var piu_grande := PackedVector2Array()
	for p: Vector2 in forma:
		piu_grande.append(p * 1.18 + Vector2(0, 0.5))
	contorno.polygon = piu_grande
	contorno.color = Color(0.05, 0.05, 0.05)
	var base := Polygon2D.new()
	base.polygon = forma
	base.color = Color(0.11, 0.12, 0.11)   # colori dello schermo (senza luci): sotto la sua luce rossa diventava un blocco chiaro
	m.material = Catena.materiale()
	for n: CanvasItem in [contorno, base]:
		n.use_parent_material = true
	var ferita := Polygon2D.new()
	ferita.polygon = PackedVector2Array([Vector2(-5, -23), Vector2(-4, -26), Vector2(-2, -24), Vector2(0, -27), Vector2(3, -24),
			Vector2(5, -26), Vector2(5, -22), Vector2(0, -20)])
	ferita.color = Color(0.42, 0.08, 0.12)
	ferita.name = "Ferita"
	ferita.use_parent_material = true
	var luce := Effetti.luce(Color(0.95, 0.18, 0.22), 22.0, 0.0, 10.0)
	luce.name = "Luce"
	luce.position = Vector2(0, -24)
	m.add_child(contorno)
	m.add_child(base)
	m.add_child(ferita)
	m.add_child(luce)
	m.position = (PEZZI_FIGURA[tipo][i][1] as Vector2)
	m.show_behind_parent = true   # esce dal dorso come i colli, non sta davanti al corpo
	add_child(m)
	_monconi[i] = m


const ARPIA_SOPRA := 92.0        # quanto sta sopra il centro di chi gioca mentre gira
const ARPIA_LATO := 84.0         # quanto sta di lato
const ARPIA_RISALITA := 70.0     # velocità della risalita dopo la picchiata: lenta, scoperta
const ARPIA_ARTIGLI_LATO := 38.0   # da che distanza di lato graffia (non entra nel corpo di chi gioca)
const ARPIA_OCCHI := Vector2(18, -6)   # dove stanno gli occhi nel foglio (che guarda a destra), dal centro del corpo
var _picchiate_di_fila := 0
var _t_piume := 0.0
var _t_doppia := 0.0
var _piume_lanciate := false


func _arpia(g: Giocatore, delta: float, dx: float, dy: float, allerta: bool) -> void:
	_t_piume = maxf(0.0, _t_piume - delta)
	_t_doppia = maxf(0.0, _t_doppia - delta)
	match stato:
		Stato.DORME:
			velocity = Vector2.ZERO
			if g != null and ((absf(dx) < 200.0 and absf(dy) < 160.0 and _vede(g)) or (allerta and absf(dx) < 240.0)):
				_cambia(Stato.RISVEGLIO)
				sprite.riproduci("risveglio", true)
				Suoni.suona("pipistrello", global_position, -2.0, 0.5)
				Rapporto.evento("risveglio", {"x": roundi(global_position.x), "tipo": tipo})
			return
		Stato.RISVEGLIO:
			velocity = velocity.move_toward(Vector2(0, -70), 300.0 * delta)
			if _t_stato >= sprite.durata("risveglio"):
				_bersaglio.set_deferred("monitorable", true)
				_ombra.visible = true
				_fase_volo = "giro"
				_cambia(Stato.INSEGUE)
			return
		Stato.ATTACCO:
			_artigli_arpia(g, delta)
			return
		Stato.LANCIA:
			_piume_arpia(g, delta)
			return
	_t_senza_vista = 0.0 if allerta else _t_senza_vista + delta
	if g == null or (_t_senza_vista > 4.0 and _fase_volo == "giro"):
		sprite.riproduci("vola")
		_vola_verso(_casa + Vector2(sin(_t_tattica * 0.9) * 60.0, -30.0 + cos(_t_tattica * 1.7) * 10.0), 70.0, delta)
		return
	stato = Stato.INSEGUE
	if tattica == "":
		_scegli_tattica()
	var corpo := g.global_position + Vector2(0, -22)
	match _fase_volo:
		"strido":
			velocity = velocity.move_toward(Vector2.ZERO, 700.0 * delta)
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			sprite.riproduci("strido")
			var dati_s := MosseNemici.mossa(tipo, mossa)
			var dur := float(dati_s.get("strido", 0.6))
			_accendi_occhi(clampf(_t_stato / dur, 0.0, 1.0))
			if _t_stato >= dur:
				# La linea si fissa alla fine del grido e va oltre chi gioca: chi si sposta in tempo la evita.
				var punto := corpo + Vector2(g.velocity.x * 0.12, 0.0)
				var dir := (punto - global_position).normalized()
				if dir == Vector2.ZERO:
					dir = Vector2(verso, 1.0).normalized()
				_meta_volo = global_position + dir * (global_position.distance_to(punto) + 70.0)
				_fase_volo = "scende"
				_colpo_dato = false
				_accendi_occhi(0.0)
				_cambia(Stato.INSEGUE)
				Rapporto.conta("mossa_" + mossa)
		"scende":
			sprite.riproduci("picchiata")
			var dati_p := MosseNemici.mossa(tipo, "picchiata")
			var dir := (_meta_volo - global_position)
			velocity = dir.normalized() * float(dati_p.get("velocita", 330.0)) if dir.length() > 6.0 else Vector2.ZERO
			if dir.x != 0.0:
				verso = 1 if dir.x > 0.0 else -1
			# Punta su chi gioca: il corpo si inclina lungo la linea della picchiata (artigli avanti).
			var dir_vista := dir if verso > 0 else -dir
			sprite.rotation = clampf(dir_vista.angle(), -1.1, 1.1)
			_colpisci_a_contatto(g, int(dati_p.get("danno", 2)), float(dati_p.get("spinta", 240.0)))
			if _t_stato > 1.4 or dir.length() < 8.0 or _colpo_dato or is_on_floor() or is_on_wall() or is_on_ceiling():
				sprite.rotation = 0.0
				Memoria.esito_tattica(tipo, "mossa:" + mossa, _colpo_dato)
				if is_on_floor() or is_on_wall():
					Effetti.scoppio(get_parent(), global_position + Vector2(0, 8), Color(0.62, 0.58, 0.55, 0.8), 8, 60.0, 0.35, 60.0,
							false, 1.2, Vector2.UP, 60.0)
				if ha_mossa("doppia") and _t_doppia <= 0.0 and _picchiate_di_fila == 0 and not _colpo_dato:
					# La firma: non risale, grida ancora (più breve) e riparte dall'altra parte.
					_picchiate_di_fila = 1
					_t_doppia = float(MosseNemici.mossa(tipo, "doppia").get("attesa", 6.0))
					mossa = "doppia"
					_fase_volo = "strido"
					velocity = Vector2(0, -60)
					Suoni.suona("pipistrello", global_position, -1.0, 0.45)
				else:
					_picchiate_di_fila = 0
					mossa = "picchiata"
					_fase_volo = "risale"
					velocity = Vector2(-verso * 0.8, -0.6) * ARPIA_RISALITA   # frena di colpo e si stacca da chi gioca: resta lì, scoperta
				_cambia(Stato.INSEGUE)
		"risale":
			sprite.riproduci("vola")
			var su := Vector2(global_position.x - verso * 30.0, corpo.y - ARPIA_SOPRA)
			_vola_verso(su, ARPIA_RISALITA, delta)
			if global_position.y < corpo.y - ARPIA_SOPRA + 14.0 or _t_stato > 1.8:
				_fase_volo = "giro"
				_t_ricarica = maxf(0.9, 1.8 - 0.15 * potere)
				_cambia(Stato.INSEGUE)
		_:
			sprite.riproduci("vola")
			if absf(dx) > 4.0:
				verso = 1 if dx > 0.0 else -1
			var lato := -g.verso if tattica == "aggira" else (-1 if dx > 0.0 else 1)
			var posto := corpo + Vector2(lato * ARPIA_LATO, -ARPIA_SOPRA + sin(_t_tattica * 2.4) * 8.0)
			_vola_verso(posto, float(_dati["corsa"]) * 0.45, delta)
			if global_position.distance_to(posto) >= 40.0:
				_t_bloccato += delta
			else:
				_t_bloccato = 0.0
			var vicino := corpo - global_position
			if _t_ricarica <= 0.0 and absf(vicino.x) < 44.0 and absf(vicino.y) < 36.0:
				_inizia_artigli()   # chi le arriva sotto (o salta fino a lei) viene graffiato
				return
			var pronto := _t_ricarica <= 0.0 and (global_position.distance_to(posto) < 40.0 or _t_bloccato > 1.4)
			if not pronto or not _vede(g):
				return
			if ha_mossa("piume") and _t_piume <= 0.0 and _caso.randf() < 0.4:
				_inizia_piume()
				return
			var scoperto := _t_finestra > 0.0 or g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.TIRO, Giocatore.Stato.USA, Giocatore.Stato.CARICA]
			if tattica != "attesa" or scoperto or _t_tattica > 3.0:
				_inizia_strido()


func _inizia_strido() -> void:
	mossa = "picchiata"
	_picchiate_di_fila = 0
	_fase_volo = "strido"
	_t_bloccato = 0.0
	_cambia(Stato.INSEGUE)
	Suoni.suona("pipistrello", global_position, -1.0, 0.5)   # il grido: si sente prima che scenda


func strido_in_corso() -> bool:
	# Per il bot e le prove: sta gridando, la picchiata arriva alla fine del grido.
	return tipo == "arpia" and _fase_volo == "strido" and stato == Stato.INSEGUE


func in_picchiata() -> bool:
	return tipo == "arpia" and _fase_volo == "scende" and stato == Stato.INSEGUE


func _accendi_occhi(k: float) -> void:
	# Il segnale della picchiata: gli occhi si accendono di cremisi mentre grida (senza luci: si vede anche al buio).
	if _luce_strido == null:
		if k <= 0.0:
			return
		_luce_strido = Effetti.luce(Color(0.95, 0.16, 0.2), 30.0, 0.0, 12.0)
		add_child(_luce_strido)
	_luce_strido.position = Vector2(ARPIA_OCCHI.x * float(verso), ARPIA_OCCHI.y)
	_luce_strido.energy = 2.6 * k
	sprite.self_modulate = Color.WHITE.lerp(Color(1.35, 0.85, 0.88), k * (0.6 + 0.4 * absf(sin(_t_stato * 16.0))))


func _inizia_artigli() -> void:
	mossa = "artigli"
	_colpo_dato = false
	_cambia(Stato.ATTACCO)
	sprite.riproduci("artigli", true)
	Rapporto.conta("mossa_artigli")


func _artigli_arpia(g: Giocatore, delta: float) -> void:
	var tempi := tempi_attacco()
	if g != null:
		# Graffia di lato e dall'alto, senza entrare nel corpo di chi gioca (revisione 0.1.71).
		var lato := -1.0 if g.global_position.x > global_position.x else 1.0
		var posto := g.global_position + Vector2(lato * ARPIA_ARTIGLI_LATO, -40.0)
		_vola_verso(posto, 160.0, delta)
		verso = -int(lato)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	var dati_a := MosseNemici.mossa(tipo, "artigli")
	if _t_stato >= float(tempi[1]) and _t_stato - delta < float(tempi[1]):
		_graffio_arpia()
	# Gli artigli si accendono di cremisi fino al colpo, come chele e pugni.
	var k := clampf(_t_stato / maxf(0.01, float(tempi[1])), 0.0, 1.0)
	sprite.self_modulate = Color.WHITE.lerp(Color(1.4, 0.86, 0.9), k) if _t_stato < float(tempi[1]) else Color.WHITE
	if _t_stato >= float(tempi[1]) and _t_stato <= float(tempi[2]):
		_colpisci_a_contatto(g, int(dati_a.get("danno", 1)), float(dati_a.get("spinta", 140.0)))
	if _t_stato >= float(tempi[0]):
		sprite.self_modulate = Color.WHITE
		Memoria.esito_tattica(tipo, "mossa:artigli", _colpo_dato)
		_fase_volo = "risale"
		_t_ricarica = 0.8
		_cambia(Stato.INSEGUE)


func _graffio_arpia() -> void:
	# Tre righe chiare d'artiglio dove arrivano le zampe (senza luci: si leggono anche al buio).
	var segno := Node2D.new()
	segno.z_index = 6
	segno.position = global_position + Vector2(verso * 14.0, 22.0)
	for k in 3:
		var riga := Line2D.new()
		var x := (float(k) - 1.0) * 5.0
		riga.points = PackedVector2Array([Vector2(x - verso * 6.0, -10.0), Vector2(x + verso * 8.0, 12.0)])
		riga.width = 2.0
		riga.default_color = Color(0.95, 0.88, 0.86, 0.95)
		riga.material = Catena.materiale()
		segno.add_child(riga)
	get_parent().add_child(segno)
	var tw := segno.create_tween()
	tw.tween_property(segno, "modulate:a", 0.0, 0.3)
	tw.tween_callback(segno.queue_free)


func _inizia_piume() -> void:
	mossa = "piume"
	_piume_lanciate = false
	_t_piume = float(MosseNemici.mossa(tipo, "piume").get("attesa", 5.0))
	_cambia(Stato.LANCIA)
	sprite.posa("piume", 0.0)   # ali spalancate e ferme: il segnale, poi il colpo d'ali
	Suoni.suona("pipistrello", global_position, -4.0, 0.7)


func _piume_arpia(g: Giocatore, delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
	var dati_p := MosseNemici.mossa(tipo, "piume")
	var tempi: Array = dati_p.get("tempi", [0.75, 0.5, 0.75])
	var ferma := float(dati_p.get("ferma", 0.25))
	if _t_stato < ferma:
		sprite.self_modulate = Color.WHITE.lerp(Color(1.25, 1.2, 1.15), absf(sin(_t_stato * 24.0)) * 0.6)
	elif _t_stato - delta < ferma:
		sprite.self_modulate = Color.WHITE
		sprite.riproduci("piume", true)
	# Le ali si aprono all'indietro (il segnale), poi un colpo d'ali lancia il ventaglio verso chi gioca.
	if not _piume_lanciate and _t_stato >= float(tempi[1]):
		_piume_lanciate = true
		var mira := (g.global_position + Vector2(0, -18)) if g != null else global_position + Vector2(verso * 100.0, 80.0)
		var dir := (mira - global_position).normalized()
		var n := int(dati_p.get("piume", 3))
		for i in n:
			var a := (float(i) - float(n - 1) * 0.5) * 0.22
			var p := Proiettile.new()
			p.tipo = "piuma"
			p.danno = int(dati_p.get("danno", 1))
			p.position = global_position + dir * 12.0
			p.velocita = dir.rotated(a) * float(dati_p.get("velocita", 210.0))
			p.autore = self
			p.tattica = "mossa:piume"
			get_parent().add_child(p)
		Suoni.suona("sfera_nemica", global_position, -6.0, 1.4)
		Rapporto.conta("mossa_piume")
	if _t_stato >= float(tempi[0]):
		_fase_volo = "giro"
		_t_ricarica = 0.8
		_cambia(Stato.INSEGUE)


# ------------------------------------------------------------------ ambiente come arma (ROADMAP riga 15)

const VISTA_AL_BUIO := 0.65      # lontano dalle torce accese i nemici vedono meno
func spinto_da_chi_gioca() -> bool:
	return _t_spinto > 0.0


func critico_ambiente(danno: int, dove: Vector2, causa: String) -> void:
	# Spinto in una trappola, in acqua o giù di sotto da un tuo colpo: fa molto più male, e si vede e si sente.
	_t_spinto = 0.0
	if String(nemesi.get("evita", "")) == causa:
		# Riga 26: la nemesi che ci è già morta non ci ricasca: un colpo qualunque, niente critico.
		Rapporto.conta("vendette_ambiente")
		subisci(1, dove, 30.0, "trappola")
		return
	_causa_ambiente = causa
	Rapporto.conta("critici_ambiente")
	Rapporto.conta("critici_" + causa)
	Effetti.scoppio(get_parent(), dove, Color(0.95, 0.85, 0.6, 0.95), 12, 90.0, 0.35, 120.0, true, 1.4)
	Suoni.suona("colpo_pesante", dove, -2.0)
	subisci(danno, dove, 60.0, "trappola", {"critico": true})


func _vista_efficace(g: Giocatore) -> float:
	var vista := float(_dati["vista"])
	var st := get_parent() as Stanza
	if st != null and is_instance_valid(g) and not st.illuminato(g.global_position) and not st.illuminato(global_position):
		vista *= VISTA_AL_BUIO
	if Crescita.reliquia == "occhio_chiuso":
		vista *= 0.8   # riga 30
	return vista
