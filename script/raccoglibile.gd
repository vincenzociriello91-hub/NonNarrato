class_name Raccoglibile
extends Area2D
# Da raccogliere passandoci sopra: un fascio di dardi, una faretra di frecce o una pozione (piccola,
# media o grande: salute, stamina, mana, velocità). Le lasciano i barili rotti, i nemici forti e i
# forzieri (vedi Bottino); dopo un po' svaniscono, tranne quelle uscite da un forziere.

const DURATA := 14.0
const DURATA_POZIONE := 22.0
const ATTESA := 0.35               # appena lanciata non si raccoglie: si vede volare fuori
const GRAVITA := 640.0
const RAGGIO_ATTRAZIONE := 50.0     # riga 48a (Vincenzo): entro 2 metri (25 px al metro) il bottino vola verso chi gioca
const VELOCITA_ATTRAZIONE := 260.0

var cosa := "dardi"                # "dardi", "frecce", "pozione", "essenza" (riga 28) o "monete" (riga 42)
var quante := 3
var tipo_pozione := ""             # solo per le pozioni
var taglia := ""
var lancio := Vector2.ZERO         # velocità con cui salta fuori (poi cade fino a terra)

var _t := 0.0
var _t_attesa := 0.0
var _sprite: SpriteAnimato
var _preso := false
var _avviso_pieno := -100000   # riga 46a: "zaino pieno" al massimo ogni 4 s


func _ready() -> void:
	collision_layer = 0
	collision_mask = Effetti.S_GIOCATORE
	monitorable = false
	var rett := RectangleShape2D.new()
	rett.size = Vector2(18, 18)
	var forma := CollisionShape2D.new()
	forma.shape = rett
	forma.position = Vector2(0, -9)
	add_child(forma)
	_sprite = SpriteAnimato.new()
	var colore_luce := Color(1.0, 0.82, 0.5)
	if cosa == "pozione":
		_sprite.carica("pozione_" + tipo_pozione)
		_sprite.riproduci(taglia if taglia != "" else "piccola")
		colore_luce = Bottino.COLORI_POZIONE.get(tipo_pozione, colore_luce)
	elif cosa == "materiale":
		_sprite.carica("ossa")   # riga 30b: ossa e cenere di un nemico forte, per migliorare le armi
		_sprite.scale = Vector2.ONE * _sprite.scala_base * 0.55
		colore_luce = Color(0.85, 0.82, 0.75)
	elif cosa == "monete":
		_sprite.carica("monete")   # riga 42: un mucchietto di monete
		_sprite.scale = Vector2.ONE * _sprite.scala_base * 0.6
		colore_luce = Color(1.0, 0.82, 0.4)
	elif cosa == "essenza":
		# Un frammento pallido che pulsa (senza foglio: una scheggia di luce).
		var scheggia := Polygon2D.new()
		scheggia.polygon = PackedVector2Array([Vector2(0, -12), Vector2(4, -7), Vector2(0, -2), Vector2(-4, -7)])
		scheggia.color = Color(0.82, 0.8, 1.0)
		scheggia.material = Effetti.materiale_luminoso()
		scheggia.light_mask = 0
		add_child(scheggia)
		colore_luce = Color(0.7, 0.72, 1.0)
	else:
		_sprite.carica("munizioni_" + cosa)
	_sprite.light_mask = Effetti.L_DAVANTI
	_sprite.set_process(false)
	if cosa != "essenza":
		add_child(_sprite)
	if Dispositivo.profilo.get("luci_doppie", true):
		var bagliore := Effetti.luce(colore_luce, 34.0, 0.8, 14.0)   # si nota anche al buio
		bagliore.position = Vector2(0, -10)
		add_child(bagliore)
	z_index = 3
	Ombra.aggiungi(self, null, 14.0)
	if lancio != Vector2.ZERO:
		_t_attesa = ATTESA
	body_entered.connect(_su_corpo)
	add_to_group("raccoglibili")


var permanente := false           # quelli messi nella stanza (per esempio sul ripiano di legno) non spariscono


func puo_essere_preso(g: Giocatore) -> bool:
	# Quello che chi gioca non può prendere (munizioni già piene, zaino pieno) non lo segue: resta dov'è.
	if cosa == "materiale":
		return Dispositivo.bot_attivo or Rifugio.spazio_zaino() > 0
	if cosa in Giocatore.MUNIZIONI_MASSIME:
		return int(g.munizioni[cosa]) < g.munizioni_massime(cosa)
	return true


func _attira(delta: float) -> bool:
	# Riga 48a: tutto ciò che si raccoglie entro RAGGIO_ATTRAZIONE vola verso chi gioca, sempre più veloce. Vero mentre
	# lo sta seguendo. Issue #29: anche ciò che non sparisce (pozioni dei forzieri, dardi del ripiano: `permanente`), ma
	# mai attraverso la pietra (un ripiano intero, un muro): serve la strada libera fino a chi gioca.
	if _preso or _t_attesa > 0.0:
		return false
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g == null or g.vita <= 0:
		return false
	var meta := g.global_position + Vector2(0, -14)
	var d := global_position.distance_to(meta)
	var strada := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -6), meta, Effetti.S_MONDO)
	if d > RAGGIO_ATTRAZIONE or not puo_essere_preso(g) or not get_world_2d().direct_space_state.intersect_ray(strada).is_empty():
		if _in_volo:
			_in_volo = false
			lancio = Vector2(0.0, 10.0)   # lasciato a metà volo (troppo lontano o dietro la pietra): ricade invece di restare sospeso
		return false
	_in_volo = true
	lancio = Vector2.ZERO
	global_position = global_position.move_toward(meta, VELOCITA_ATTRAZIONE * (1.6 - d / RAGGIO_ATTRAZIONE) * delta)
	attirato = true
	return true


var attirato := false   # per le prove
var _in_volo := false


func _physics_process(delta: float) -> void:
	if _attira(delta):
		return
	# Saltata fuori da un nemico o da un forziere: vola e cade finché non tocca terra (o una piattaforma).
	if lancio == Vector2.ZERO:
		return
	lancio.y = minf(lancio.y + GRAVITA * delta, 420.0)
	var arrivo := global_position + lancio * delta
	var q := PhysicsRayQueryParameters2D.create(global_position, arrivo, Effetti.S_MONDO | (Effetti.S_PIATTAFORME if lancio.y > 0.0 else 0))
	var colpo := get_world_2d().direct_space_state.intersect_ray(q)
	if colpo.is_empty():
		global_position = arrivo
		return
	var normale: Vector2 = colpo["normal"]
	if normale.y < -0.5:
		global_position = colpo["position"]
		lancio = Vector2.ZERO
		if cosa == "pozione":
			Suoni.suona("pozione_cade", global_position, -8.0)
	else:
		lancio.x = -lancio.x * 0.3   # contro un muro: rimbalza appena
		if normale.y > 0.5:
			lancio.y = 0.0


func _process(delta: float) -> void:
	if _t_attesa > 0.0:
		_t_attesa -= delta
		if _t_attesa <= 0.0:
			for corpo: Node2D in get_overlapping_bodies():
				_su_corpo(corpo)
	if permanente:
		_t = fmod(_t + delta, 2.0 * PI)
		_sprite.position.y = -2.0 - absf(sin(_t * 3.0)) * 3.0
		return
	_t += delta
	_sprite.position.y = -2.0 - absf(sin(_t * 3.0)) * 3.0   # saltella per farsi notare
	var durata := DURATA_POZIONE if cosa == "pozione" else DURATA
	if _t > durata - 2.0:
		_sprite.visible = int(_t * 8.0) % 2 == 0
	if _t > durata:
		queue_free()


func _su_corpo(corpo: Node2D) -> void:
	if not corpo is Giocatore or _t_attesa > 0.0 or _preso:
		return
	if cosa == "pozione":
		_preso = true
		(corpo as Giocatore).bevi(tipo_pozione, taglia)
		Effetti.scoppio(get_parent(), global_position + Vector2(0, -8), Bottino.COLORI_POZIONE.get(tipo_pozione, Color.WHITE),
				10, 60.0, 0.45, -50.0)
		queue_free()
		return
	if cosa == "materiale":
		if not Dispositivo.bot_attivo:   # la crescita è di chi gioca (il bot la rimette com'era)
			# Riga 46a: nello zaino, finché non si mettono al sicuro (altare, livello superato). Pieno: restano a terra.
			var dentro := Rifugio.metti_nello_zaino(quante)
			if dentro <= 0:
				if Time.get_ticks_msec() - _avviso_pieno > 4000:
					_avviso_pieno = Time.get_ticks_msec()
					get_tree().call_group("hud", "messaggio", "Lo zaino è pieno: metti al sicuro i materiali all'altare.", 2.5)
				return
			quante -= dentro
			Rapporto.conta("materiali_raccolti", dentro)
			if quante > 0:
				return   # il resto non entra: resta a terra
		else:
			Rapporto.conta("materiali_raccolti", quante)
		_preso = true
		Suoni.suona("raccogli", global_position, -2.0, 0.8)
		queue_free()
		return
	if cosa == "monete":
		_preso = true
		(corpo as Giocatore).monete += quante
		(corpo as Giocatore).armi_cambiate.emit()
		Rapporto.conta("monete_raccolte", quante)
		Suoni.suona("raccogli", global_position, -2.0, 1.4)
		queue_free()
		return
	if cosa == "essenza":
		_preso = true
		var livelli := Crescita.raccogli_essenza(Crescita.essenza_con_reliquia(quante))
		Rapporto.conta("essenza_raccolta", quante)
		Effetti.scoppio(get_parent(), global_position + Vector2(0, -8), Color(0.8, 0.8, 1.0), 8, 50.0, 0.4, -60.0)
		if livelli > 0:
			Suoni.suona("carica_piena", global_position, -2.0, 1.2)
			get_tree().call_group("hud", "messaggio", "Livello %d: un punto da assegnare (menu, scheda Gioco)" % Crescita.livello, 2.5)
		queue_free()
		return
	var prese := (corpo as Giocatore).raccogli(cosa, quante)
	if prese <= 0:
		return   # già piene: restano lì
	Rapporto.conta("munizioni_raccolte", prese)
	Effetti.scoppio(get_parent(), global_position + Vector2(0, -8), Color(0.95, 0.85, 0.6), 8, 50.0, 0.4, -40.0)
	queue_free()
