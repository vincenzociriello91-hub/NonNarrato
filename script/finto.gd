class_name Finto
extends Node2D
# Riga 21 (fase 15.9): cose finte (miraggi). Si vedono come quelle vere ma non lo sono: una piattaforma che non regge,
# un muro che si attraversa, una figura che svanisce quando ci si avvicina. Si disegnano sopra l'acqua (z 16): l'acqua
# riflette solo ciò che c'è davvero (vedi Acqua), quindi un miraggio non ha riflesso. La pietra veggente (Veggente) le
# rivela per qualche secondo: tremano, diventano trasparenti e prendono una tinta viola.

const TINTA_RIVELATO := Color(0.72, 0.55, 1.0, 0.45)

var tipo := "piattaforma"          # "piattaforma", "muro", "figura"
var rett := Rect2()                # piattaforma e muro: dove si disegnano (nel mondo)
var foglio := "scheletro"          # figura: il foglio del nemico che imita
var colore := Color.WHITE          # tinta di base (i fantasmi delle partite passate sono pallidi e trasparenti)
var _t_rivelato := 0.0
var _svanisce := false
var _figura: SpriteAnimato
var _calore: ColorRect             # aria che ondeggia sopra il miraggio (si ferma quando la pietra veggente lo rivela)


func _ready() -> void:
	z_index = 16
	add_to_group("finti")
	match tipo:
		"piattaforma", "muro":
			var s := Sprite2D.new()
			s.centered = false
			s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			SpriteAnimato.tela(s, "fondamenta", Rect2(0, 0, rett.size.x, rett.size.y))
			s.position = rett.position
			s.light_mask = Effetti.L_DAVANTI
			if tipo == "piattaforma":
				s.modulate = Color(1.15, 1.15, 1.2)   # come il piano delle piattaforme vere
			add_child(s)
			var bordo := Rettangoli.new()
			bordo.aggiungi(Rect2(rett.position, Vector2(rett.size.x, 1)), Color(1, 1, 1, 0.18))
			bordo.aggiungi(Rect2(rett.position.x, rett.end.y, rett.size.x, 3), Color(0, 0, 0, 0.4))
			add_child(bordo)
		"figura":
			_figura = SpriteAnimato.new()
			_figura.carica(foglio)
			_figura.riproduci("fermo")
			_figura.light_mask = Effetti.L_DAVANTI
			_figura.position = rett.position
			_figura.flip_h = rett.size.x < 0.0
			add_child(_figura)
	# Riga 63c: l'aria ondeggia sopra ciò che è finto (con le altre cose d'atmosfera: si spegne con nebbia spenta o col caldo).
	if Dispositivo.profilo.get("nebbia", false):
		_calore = ColorRect.new()
		_calore.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_calore.color = Color.WHITE
		var area := rett if tipo != "figura" else Rect2(rett.position + Vector2(-26, -64), Vector2(52, 68))
		_calore.position = area.position
		_calore.size = area.size
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/miraggio.gdshader")
		m.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
		m.set_shader_parameter("scala", clampf(maxf(area.size.x, area.size.y) / 96.0, 0.6, 4.0))
		_calore.material = m
		add_child(_calore)


func rivela(secondi: float) -> void:
	_t_rivelato = maxf(_t_rivelato, secondi)


func rivelato() -> bool:
	return _t_rivelato > 0.0


func _process(delta: float) -> void:
	var g := get_tree().get_first_node_in_group("giocatore") as Node2D
	if _calore != null:
		_calore.visible = _t_rivelato <= 0.0 and not _svanisce
	if _t_rivelato > 0.0:
		_t_rivelato -= delta
		modulate = TINTA_RIVELATO
		position.x = sin(Time.get_ticks_msec() * 0.03) * 1.0   # trema: non è vero
	else:
		position.x = 0.0
		modulate = colore
		# Un muro finto attraversato si vede appena (come i veli delle stanze segrete).
		if tipo == "muro" and g != null and rett.grow(4.0).has_point(g.global_position + Vector2(0, -20)):
			modulate.a = 0.45
	if tipo == "figura" and g != null and not _svanisce and g.global_position.distance_to(rett.position) < 46.0:
		_svanisce = true   # avvicinandosi la figura si sfalda in nebbia: era un miraggio
		Effetti.scoppio(get_parent(), rett.position + Vector2(0, -22), Color(0.6, 0.55, 0.7, 0.6), 14, 30.0, 0.9, -20.0, false, 1.6)
		Rapporto.conta("miraggi_svaniti")
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.6)
		tw.tween_callback(func() -> void: visible = false)
