class_name Evento
extends Node2D
# Riga 20 (fase 15.8): eventi di livello, dati in una stanza del livello (chiave "eventi"). Ogni evento si annuncia prima
# di fare male (regola "difficile ma giusto"):
# - terremoto: la terra rimbomba e trema, cade polvere dal soffitto e a terra compaiono le ombre dei sassi; poi i sassi
#   cadono (feriscono chi gioca e i nemici, come una trappola) e restano un poco come macerie;
# - faro: un fascio di luce che passa avanti e indietro; illumina chi ci sta dentro (nemici compresi) e conta come luce
#   per la vista (Stanza.illuminato);
# - beccheggio: un ponte di assi appeso che, annunciato da uno scricchiolio e dalle corde che vibrano, si inclina e
#   ondeggia per qualche secondo, poi si calma.

var dati := {}
var tipo := ""
var _t := 0.0
var _fase := "quieto"
var _caso := RandomNumberGenerator.new()
var _prossimo := 0.0
# terremoto
var _cadute: Array = []          # [{x, terra, ombra, sasso, y, v, grande}]
var _colpiti := {}
# faro
var _fascio: Polygon2D
var _luce: PointLight2D
var angolo := 0.0
# beccheggio
var ponte: AnimatableBody2D
var _corde: Array = []
var _base := Vector2.ZERO


func _ready() -> void:
	tipo = String(dati["tipo"])
	_caso.seed = hash(str(dati.get("rett", dati.get("centro", dati.get("ponte", "")))))
	match tipo:
		"terremoto":
			_prossimo = _caso.randf_range(float(dati["ogni"][0]), float(dati["ogni"][1]))
			add_to_group("trappole")   # bot e nemici la trattano come una trappola: aspettano o escono dalle ombre
		"faro":
			_prepara_faro()
		"beccheggio":
			_prepara_ponte()
			_prossimo = float(dati.get("periodo", 7.0))


func _physics_process(delta: float) -> void:
	_t += delta
	match tipo:
		"terremoto":
			_terremoto(delta)
		"faro":
			_faro()
		"beccheggio":
			_beccheggio(delta)


# ------------------------------------------------------------------ terremoto

func scuoti_ora() -> void:
	# Per le prove e gli eventi a comando: parte subito l'avviso.
	_prossimo = 0.0
	_t = 0.0


func in_avviso() -> bool:
	return tipo == "terremoto" and _fase == "avviso"


func punti_di_caduta() -> Array:
	var punti: Array = []
	for c: Dictionary in _cadute:
		punti.append(Vector2(float(c["x"]), float(c["terra"])))
	return punti


func zona() -> Rect2:
	# Dove cadranno i sassi (dall'avviso finché non sono a terra); fuori dal terremoto un rettangolo lontano.
	if tipo != "terremoto" or _fase not in ["avviso", "cade"] or _cadute.is_empty():
		return Rect2(-100000, -100000, 1, 1)
	var x0 := INF
	var x1 := -INF
	var y := -INF
	for c: Dictionary in _cadute:
		x0 = minf(x0, float(c["x"]) - 16.0)
		x1 = maxf(x1, float(c["x"]) + 16.0)
		y = maxf(y, float(c["terra"]))
	return Rect2(x0, y - 48.0, x1 - x0, 48.0)


func _pericolo_a(x: float, tra: float) -> bool:
	# Fra "tra" secondi un sasso cade sulla verticale di x? (finestra: dalla fine dell'avviso finché non tocca terra)
	if tipo != "terremoto" or _fase not in ["avviso", "cade"]:
		return false
	var resta_avviso := maxf(0.0, float(dati.get("avviso", 1.4)) - _t) if _fase == "avviso" else 0.0
	for c: Dictionary in _cadute:
		if bool(c.get("giu", false)) or absf(float(c["x"]) - x) > 16.0:
			continue
		var caduta := sqrt(2.0 * maxf(1.0, float(c["terra"]) - float(c["y"])) / 900.0) + 0.1
		if tra >= resta_avviso - 0.1 and tra <= resta_avviso + caduta:
			return true
	return false


func sicura_per(secondi: float) -> bool:
	var t := 0.0
	while t <= secondi:
		for c: Dictionary in _cadute:
			if _pericolo_a(float(c["x"]), t):
				return false
		t += 0.05
	return true


func attraversabile(x: float, verso: int, velocita: float, ritardo: float = 0.0) -> bool:
	return _passaggio(x, verso, velocita, ritardo) and _passaggio(x, verso, Giocatore.VELOCITA, 0.0)


func _passaggio(x: float, verso: int, velocita: float, ritardo: float) -> bool:
	var z := zona()
	var t := 0.0
	var px := x
	var fine := z.end.x + 12.0 if verso > 0 else z.position.x - 12.0
	while (fine - px) * verso > 0.0 and t < 4.0:
		if _pericolo_a(px, t):
			return false
		t += 0.02
		if t > ritardo:
			px += verso * velocita * 0.02
	return true


func _terremoto(delta: float) -> void:
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	var r: Rect2 = dati["rett"]
	match _fase:
		"quieto":
			if _t >= _prossimo:
				_t = 0.0
				_fase = "avviso"
				_prepara_cadute(r)
				Suoni.suona("crollo", r.get_center(), -10.0, 0.45)
				Rapporto.conta("terremoti")
		"avviso":
			# Rimbomba e trema; polvere dal soffitto proprio sopra dove cadranno i sassi; le ombre a terra crescono.
			if g != null and r.grow(160.0).has_point(g.global_position):
				g.scuoti(0.6)
			if Engine.get_physics_frames() % 6 == 0:
				for c: Dictionary in _cadute:
					Effetti.scoppio(get_parent(), Vector2(float(c["x"]), r.position.y + 2.0), Color(0.62, 0.58, 0.54, 0.8), 3, 20.0, 0.6,
							260.0, false, 1.2, Vector2.DOWN, 20.0)
			var k := clampf(_t / float(dati.get("avviso", 1.4)), 0.0, 1.0)
			for c: Dictionary in _cadute:
				(c["ombra"] as Polygon2D).modulate.a = 0.2 + 0.6 * k
				(c["ombra"] as Polygon2D).scale = Vector2.ONE * (0.6 + 0.4 * k)
			if _t >= float(dati.get("avviso", 1.4)):
				_t = 0.0
				_fase = "cade"
				for c: Dictionary in _cadute:
					(c["sasso"] as Node2D).visible = true
		"cade":
			var tutti_giu := true
			for c: Dictionary in _cadute:
				if bool(c.get("giu", false)):
					continue
				c["v"] = float(c["v"]) + 900.0 * delta
				c["y"] = float(c["y"]) + float(c["v"]) * delta
				var sasso := c["sasso"] as Node2D
				sasso.position = Vector2(float(c["x"]), float(c["y"]))
				sasso.rotation += delta * 3.0
				_ferisci_sotto(c)
				if float(c["y"]) >= float(c["terra"]) - 4.0:
					c["giu"] = true
					sasso.position.y = float(c["terra"]) - 4.0
					(c["ombra"] as Node2D).visible = false
					Effetti.scoppio(get_parent(), Vector2(float(c["x"]), float(c["terra"])), Color(0.6, 0.56, 0.5, 0.9), 10, 70.0, 0.5, 300.0,
							false, 1.4, Vector2.UP, 70.0)
					Suoni.suona("crollo", Vector2(float(c["x"]), float(c["terra"])), -6.0, 1.3 if not bool(c["grande"]) else 0.8)
					Rapporto.conta("detriti_caduti")
					if bool(c["grande"]):
						_lascia_maceria(c)
				else:
					tutti_giu = false
			if tutti_giu:
				_t = 0.0
				_fase = "macerie"
		"macerie":
			if _t >= 4.0:
				for c: Dictionary in _cadute:
					var s := c["sasso"] as Node2D
					s.modulate.a = maxf(0.0, s.modulate.a - delta * 1.5)
			if _t >= 4.8:
				for c: Dictionary in _cadute:
					(c["sasso"] as Node).queue_free()
					(c["ombra"] as Node).queue_free()
				_cadute.clear()
				_fase = "quieto"
				_t = 0.0
				_prossimo = _caso.randf_range(float(dati["ogni"][0]), float(dati["ogni"][1]))


const MACERIE_MASSIME := 3   # per terremoto: il soffitto crolla e resta, ma la stanza non si chiude del tutto


func _lascia_maceria(c: Dictionary) -> void:
	# Riga 20 (controllo da capo): il masso grande resta a terra come maceria, un ostacolo basso che si scavalca o si
	# rompe a colpi (come un barile, ma di pietra). Prima tutte le macerie sparivano dopo 4 s.
	if not bool(dati.get("resta", true)):
		return
	var dove := Vector2(float(c["x"]), float(c["terra"]))
	var vive := get_tree().get_nodes_in_group("macerie").filter(func(m: Node) -> bool: return m.get_meta("evento", null) == self)
	if vive.size() >= MACERIE_MASSIME:
		return
	for m: Node in get_tree().get_nodes_in_group("macerie"):
		if (m as Node2D).global_position.distance_to(dove) < 40.0:
			return   # mai una sopra l'altra
	var r := Rompibile.new()
	r.foglio = "maceria"
	r.vita = 2
	r.materiale = "pietra"
	r.con_munizioni = false
	r.position = dove
	r.set_meta("evento", self)
	r.add_to_group("rompibili")
	r.add_to_group("macerie")
	get_parent().add_child(r)
	(c["sasso"] as Node2D).visible = false
	Rapporto.conta("macerie_rimaste")


func macerie() -> Array:
	return get_tree().get_nodes_in_group("macerie").filter(func(m: Node) -> bool: return m.get_meta("evento", null) == self)


func _prepara_cadute(r: Rect2) -> void:
	var quanti := int(dati.get("detriti", 4))
	var spazio := get_world_2d().direct_space_state
	for i in quanti:
		# Punti sparsi lungo la zona, uno per fascia: mai due sassi uno sopra l'altro.
		var fascia := r.size.x / quanti
		var x := r.position.x + fascia * (i + _caso.randf_range(0.2, 0.8))
		var q := PhysicsRayQueryParameters2D.create(Vector2(x, r.position.y + 4.0), Vector2(x, r.end.y + 400.0),
				Effetti.S_MONDO | Effetti.S_PIATTAFORME)
		var colpo := spazio.intersect_ray(q)
		var terra: float = (colpo["position"] as Vector2).y if not colpo.is_empty() else r.end.y
		var grande := i == quanti / 2   # uno più grosso, che fa più male
		var ombra := Polygon2D.new()
		var punti := PackedVector2Array()
		for k in 12:
			var a := TAU * k / 12.0
			punti.append(Vector2(cos(a) * (14.0 if grande else 9.0), sin(a) * 3.0))
		ombra.polygon = punti
		ombra.color = Color(0, 0, 0, 0.7)
		ombra.position = Vector2(x, terra - 1.0)
		ombra.modulate.a = 0.2
		ombra.z_index = 4
		get_parent().add_child(ombra)
		var sasso := _sasso(grande)
		sasso.position = Vector2(x, r.position.y)
		sasso.visible = false
		get_parent().add_child(sasso)
		_cadute.append({"x": x, "terra": terra, "ombra": ombra, "sasso": sasso, "y": r.position.y, "v": 0.0, "grande": grande})


func _sasso(grande: bool) -> Node2D:
	# Un pezzo di volta: poligono irregolare di pietra con un lato chiaro (senza luci: si legge anche al buio).
	var nodo := Node2D.new()
	nodo.z_index = 6
	var raggio := 11.0 if grande else 7.0
	var punti := PackedVector2Array()
	for k in 7:
		var a := TAU * k / 7.0
		punti.append(Vector2(cos(a), sin(a)) * raggio * _caso.randf_range(0.7, 1.15))
	var corpo := Polygon2D.new()
	corpo.polygon = punti
	corpo.color = Color(0.36, 0.34, 0.37)
	corpo.material = Catena.materiale()
	nodo.add_child(corpo)
	var luce := Polygon2D.new()
	luce.polygon = PackedVector2Array([punti[5], punti[6], punti[0], Vector2.ZERO])
	luce.color = Color(0.52, 0.5, 0.52)
	luce.material = Catena.materiale()
	nodo.add_child(luce)
	return nodo


func _ferisci_sotto(c: Dictionary) -> void:
	var dove := Vector2(float(c["x"]), float(c["y"]))
	var largo := 16.0 if bool(c["grande"]) else 11.0
	for chi: Node in get_tree().get_nodes_in_group("giocatore") + get_tree().get_nodes_in_group("nemici"):
		var corpo := chi as Node2D
		if corpo == null or (chi is Nemico and (chi as Nemico).tipo in Nemico.VOLANTI):
			continue
		var piedi := corpo.global_position
		if absf(piedi.x - dove.x) < largo and dove.y > piedi.y - 48.0 and dove.y < piedi.y:
			Spuntoni.ferisci(chi, dove, _colpiti, _t + Time.get_ticks_msec() / 1000.0, "detriti")


# ------------------------------------------------------------------ faro

func _prepara_faro() -> void:
	var centro: Vector2 = dati["centro"]
	position = centro
	if dati.has("aggancio"):
		var catena := Line2D.new()   # appesa al soffitto
		catena.points = PackedVector2Array([Vector2(0.0, float(dati["aggancio"]) - centro.y), Vector2(0, -6)])
		catena.width = 2.0
		catena.default_color = Catena.FACCIA
		catena.material = Catena.materiale()
		add_child(catena)
	var lanterna := Polygon2D.new()
	lanterna.polygon = PackedVector2Array([Vector2(-7, -6), Vector2(7, -6), Vector2(9, 6), Vector2(-9, 6)])
	lanterna.color = Color(0.3, 0.27, 0.24)
	lanterna.material = Catena.materiale()
	add_child(lanterna)
	_fascio = Polygon2D.new()
	_fascio.material = Effetti.materiale_luminoso()
	_fascio.color = Color(1.0, 0.86, 0.6, 0.1)
	_fascio.light_mask = 0
	_fascio.z_index = 3
	add_child(_fascio)
	_luce = Effetti.luce(Color(1.0, 0.85, 0.6), 90.0, 1.1)   # la chiazza di luce dove arriva il fascio: mostra chi c'è
	add_child(_luce)


func _faro() -> void:
	# Il fascio va avanti e indietro (giù a sinistra, giù a destra) in "periodo" secondi; acceso per "accesa" s su "periodo".
	var periodo := float(dati.get("periodo", 8.0))
	var raggio := float(dati.get("raggio", 300.0))
	var mezzo := float(dati.get("apertura", 0.2))
	angolo = PI * 0.5 + sin(TAU * _t / periodo) * float(dati.get("ampiezza", 0.9))
	var dir := Vector2.RIGHT.rotated(angolo)
	_fascio.polygon = PackedVector2Array([Vector2.ZERO, dir.rotated(-mezzo) * raggio, dir * raggio * 1.04, dir.rotated(mezzo) * raggio])
	_luce.position = dir * raggio * 0.6


func illumina(punto: Vector2) -> bool:
	# Dentro il fascio (per Stanza.illuminato: la vista al buio, chi si vede).
	if tipo != "faro":
		return false
	var d := punto - global_position
	if d.length() > float(dati.get("raggio", 300.0)):
		return false
	return absf(angle_difference(d.angle(), angolo)) < float(dati.get("apertura", 0.2))


# ------------------------------------------------------------------ beccheggio

func _prepara_ponte() -> void:
	# Ponte di assi appeso a due corde dal soffitto: si attraversa (anche da sotto) come una piattaforma.
	var p: Array = dati["ponte"]   # [x, y, larghezza] nel mondo, y = piano su cui si cammina
	_base = Vector2(float(p[0]) + float(p[2]) * 0.5, float(p[1]))
	ponte = AnimatableBody2D.new()
	ponte.collision_layer = Effetti.S_PIATTAFORME
	ponte.collision_mask = 0
	ponte.sync_to_physics = true
	ponte.position = _base
	var rett := RectangleShape2D.new()
	rett.size = Vector2(float(p[2]), 8.0)
	var forma := CollisionShape2D.new()
	forma.shape = rett
	forma.position = Vector2(0, 4)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 4.0
	ponte.add_child(forma)
	# Assi di legno disegnate senza luci (come corde e catene: al buio della fossa la tela di legno spariva): tavole con
	# le fessure scure, lo spigolo chiaro sopra e l'ombra sotto.
	var largo := float(p[2])
	var assi := Rettangoli.new()
	assi.material = Catena.materiale()
	assi.aggiungi(Rect2(-largo * 0.5, 0, largo, 8), Color(0.27, 0.2, 0.15))
	assi.aggiungi(Rect2(-largo * 0.5, 0, largo, 1), Color(0.56, 0.45, 0.33))
	assi.aggiungi(Rect2(-largo * 0.5, 8, largo, 2), Color(0.12, 0.09, 0.07, 0.8))
	var x := -largo * 0.5 + 14.0
	while x < largo * 0.5 - 4.0:
		assi.aggiungi(Rect2(x, 1, 1, 7), Color(0.16, 0.12, 0.09))
		x += 14.0
	ponte.add_child(assi)
	add_child(ponte)
	for lato in [-1.0, 1.0]:
		var corda := Line2D.new()
		corda.width = 2.0
		corda.default_color = Color(0.3, 0.26, 0.21)
		corda.material = Catena.materiale()
		corda.z_index = -1
		add_child(corda)
		_corde.append([corda, lato])
	_aggiorna_corde()


func in_onda() -> bool:
	return tipo == "beccheggio" and _fase == "onda"


func in_avviso_onda() -> bool:
	return tipo == "beccheggio" and _fase == "avviso"


func _beccheggio(delta: float) -> void:
	var largo := float((dati["ponte"] as Array)[2])
	var ampiezza := float(dati.get("ampiezza", 10.0))
	match _fase:
		"quieto":
			ponte.transform = Transform2D(lerpf(ponte.rotation, 0.0, minf(1.0, 4.0 * delta)), ponte.position.lerp(_base, minf(1.0, 4.0 * delta)))
			if _t >= _prossimo:
				_t = 0.0
				_fase = "avviso"
				Suoni.suona("presa", _base, -4.0, 0.6)   # scricchiola
				Rapporto.conta("onde_ponte")
		"avviso":
			# Le corde vibrano e il ponte trema appena: sta per arrivare l'onda.
			ponte.position = _base + Vector2(0.0, sin(_t * 60.0) * 1.0)
			if Engine.get_physics_frames() % 8 == 0:
				Effetti.scoppio(get_parent(), _base + Vector2(_caso.randf_range(-largo * 0.5, largo * 0.5), 0.0), Color(0.55, 0.48, 0.4, 0.7),
						2, 18.0, 0.5, 200.0, false, 1.0, Vector2.DOWN, 30.0)
			if _t >= float(dati.get("avviso", 1.2)):
				_t = 0.0
				_fase = "onda"
				Suoni.suona("presa", _base, -2.0, 0.45)
		"onda":
			var durata := float(dati.get("durata", 3.0))
			var smorza := 1.0 - _t / durata
			# Posizione e inclinazione insieme: con sync_to_physics due assegnazioni separate perdevano la prima.
			ponte.transform = Transform2D(sin(_t * TAU / 1.4 + 0.8) * deg_to_rad(float(dati.get("inclina", 7.0))) * smorza,
					_base + Vector2(0.0, sin(_t * TAU / 1.4) * ampiezza * smorza))
			if _t >= durata:
				_t = 0.0
				_fase = "quieto"
				_prossimo = float(dati.get("periodo", 7.0))
	_aggiorna_corde()


func _aggiorna_corde() -> void:
	var largo := float((dati["ponte"] as Array)[2])
	var su := float(dati.get("aggancio", _base.y - 160.0))
	for c: Array in _corde:
		var corda := c[0] as Line2D
		var lato: float = c[1]
		var capo := ponte.position + Vector2(lato * (largo * 0.5 - 4.0), 0.0).rotated(ponte.rotation)
		corda.points = PackedVector2Array([Vector2(_base.x + lato * (largo * 0.5 - 4.0), su), capo])
