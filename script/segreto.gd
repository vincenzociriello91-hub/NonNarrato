class_name Segreto
extends Node2D
# Riga 33 (fase 8.2): i pezzi del sistema dei boss segreti, da mettere nelle stanze:
# - "lapide": un indizio inciso (Afferra = "Leggi"), oppure l'inizio di una sfida ("Sfida", con "arena");
# - "frammento": un frammento di sigillo nascosto (Afferra = "Prendi"): resta per sempre (Crescita.sigilli);
# - "porta": la porta del sigillo, spenta finché il frammento non è preso, poi si accende (oltre, il boss segreto: riga 38).

var tipo := "lapide"
var testo := ""                 # lapide: l'indizio
var sigillo := "sigillo_cripta"
var arena: Arena                 # lapide di una sfida: la fa cominciare
var murale := false              # lapide incisa nel muro (senza piedistallo)
var _luce: PointLight2D
var _segno: Polygon2D


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("segreti")
	match tipo:
		"lapide":
			if not murale:
				var s := SpriteAnimato.new()
				s.carica("piedistallo")
				s.light_mask = Effetti.L_DAVANTI
				add_child(s)
			var h := -40.0 if murale else -16.0
			if murale:
				# Una lastra murata, più chiara della parete e col bordo scuro: le tacche ci stanno incise sopra.
				var bordo := Polygon2D.new()
				bordo.polygon = PackedVector2Array([Vector2(-12, h - 10), Vector2(12, h - 10), Vector2(12, h + 18), Vector2(-12, h + 18)])
				bordo.color = Color(0.12, 0.11, 0.14)
				bordo.light_mask = Effetti.L_DAVANTI
				add_child(bordo)
				var lastra := Polygon2D.new()
				lastra.polygon = PackedVector2Array([Vector2(-10, h - 8), Vector2(9, h - 9), Vector2(10, h + 16), Vector2(-10, h + 16)])
				lastra.color = Color(0.42, 0.39, 0.44)
				lastra.light_mask = Effetti.L_DAVANTI
				add_child(lastra)
			_segno = Polygon2D.new()   # tre tacche incise che brillano appena
			_segno.polygon = PackedVector2Array([Vector2(-6, h), Vector2(6, h), Vector2(6, h + 2), Vector2(-6, h + 2), Vector2(-6, h + 4),
					Vector2(4, h + 4), Vector2(4, h + 6), Vector2(-6, h + 6)])
			_segno.color = Color(0.75, 0.7, 0.55) if arena == null else Color(0.85, 0.35, 0.3)
			_segno.material = Effetti.materiale_luminoso()
			_segno.light_mask = 0
			add_child(_segno)
		"frammento":
			_segno = Polygon2D.new()   # una scheggia di sigillo: mezzo cerchio con un taglio
			var punti := PackedVector2Array()
			for k in 9:
				var a := PI + PI * k / 8.0
				punti.append(Vector2(cos(a), sin(a)) * 7.0 + Vector2(0, -10))
			_segno.polygon = punti
			_segno.color = Color(0.95, 0.82, 0.45)
			_segno.material = Effetti.materiale_luminoso()
			_segno.light_mask = 0
			add_child(_segno)
			_luce = Effetti.luce(Color(1.0, 0.8, 0.45), 40.0, 0.8)
			_luce.position = Vector2(0, -10)
			add_child(_luce)
			if Crescita.sigilli.has(sigillo):
				queue_free()   # già preso in un sogno passato
		"porta":
			var arco := Polygon2D.new()   # un arco murato con un cerchio inciso al centro
			var punti := PackedVector2Array([Vector2(-22, 0), Vector2(-22, -44), Vector2(-14, -58), Vector2(0, -64), Vector2(14, -58),
					Vector2(22, -44), Vector2(22, 0)])
			arco.polygon = punti
			arco.color = Color(0.16, 0.14, 0.18)
			arco.light_mask = Effetti.L_DAVANTI
			add_child(arco)
			_segno = Polygon2D.new()
			var cerchio := PackedVector2Array()
			for k in 16:
				cerchio.append(Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0)) * 9.0 + Vector2(0, -34))
			_segno.polygon = cerchio
			_segno.material = Effetti.materiale_luminoso()
			_segno.light_mask = 0
			add_child(_segno)
			_luce = Effetti.luce(Color(1.0, 0.8, 0.45), 70.0, 0.0)
			_luce.position = Vector2(0, -34)
			add_child(_luce)
			accesa()


func accesa() -> bool:
	# La porta del sigillo si accende quando il suo frammento è stato preso.
	var si := Crescita.sigilli.has(sigillo)
	if tipo == "porta":
		_segno.color = Color(1.0, 0.82, 0.45) if si else Color(0.22, 0.2, 0.24)
		_luce.energy = 1.0 if si else 0.0
	return si


func puo_interagire() -> bool:
	match tipo:
		"lapide":
			return arena == null or arena.stato == "attesa"
		"frammento":
			return true
	return true


func etichetta() -> String:
	match tipo:
		"lapide":
			return "Sfida" if arena != null else "Leggi"
		"frammento":
			return "Prendi"
	return "Tocca"


func interagisci(_g: Node) -> void:
	match tipo:
		"lapide":
			if arena != null:
				arena.comincia()
				Rapporto.conta("sfide_cominciate")
			else:
				get_tree().call_group("dialogo", "mostra", [Dialogo.riga_incisione(testo)])
				Rapporto.conta("indizi_letti")
		"frammento":
			Crescita.prendi_sigillo(sigillo)
			Crescita.scrivi_diario("Ho trovato un frammento di sigillo dietro una pietra che suonava vuota.")
			Effetti.scoppio(get_parent(), global_position + Vector2(0, -10), Color(1.0, 0.85, 0.5, 0.9), 24, 90.0, 0.8, -40.0)
			Suoni.suona("carica_piena", global_position, 0.0, 0.9)
			get_tree().call_group("hud", "messaggio", "Un frammento di sigillo. Da qualche parte una porta si è accesa.", 3.5, true)
			for s: Node in get_tree().get_nodes_in_group("segreti"):
				if s != self and String(s.get("tipo")) == "porta":
					s.call("accesa")
			Rapporto.conta("sigilli_trovati")
			queue_free()
		"porta":
			get_tree().call_group("hud", "messaggio", "Il sigillo è acceso. Oltre, qualcuno aspetta da molto tempo." if accesa()
					else "Una porta murata con un cerchio spento al centro.", 3.0)


func _process(_delta: float) -> void:
	if tipo == "frammento" and _luce != null:
		_luce.energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
