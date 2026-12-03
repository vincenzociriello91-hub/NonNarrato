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
# Riga 38: la porta si apre coi tre sigilli (un simbolo per sigillo), oltre c'è l'area segreta.
const SIGILLI_PORTA := ["sigillo_cripta", "sigillo_sotto", "sigillo_torre"]
var sigilli_richiesti: Array = SIGILLI_PORTA
var area := "area_segreta"
var _simboli: Array = []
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
				# Revisione 0.1.107: bordi scheggiati e pietra scura (liscia e chiara sembrava un'icona del menu).
				bordo.polygon = PackedVector2Array([Vector2(-11, h - 11), Vector2(-4, h - 12), Vector2(11, h - 10), Vector2(12, h + 4),
						Vector2(11, h + 18), Vector2(-12, h + 18), Vector2(-13, h + 6)])
				bordo.color = Color(0.12, 0.11, 0.14)
				bordo.light_mask = Effetti.L_DAVANTI
				add_child(bordo)
				var lastra := Polygon2D.new()
				lastra.polygon = PackedVector2Array([Vector2(-9, h - 9), Vector2(-3, h - 10), Vector2(9, h - 8), Vector2(10, h + 5),
						Vector2(9, h + 16), Vector2(-10, h + 16), Vector2(-11, h + 4)])
				lastra.color = Color(0.25, 0.23, 0.27)
				lastra.light_mask = Effetti.L_DAVANTI
				add_child(lastra)
			_segno = Polygon2D.new()   # una runa incisa: un tratto con due rami (revisione 0.1.107: due barre sembravano un "=")
			_segno.polygon = PackedVector2Array([Vector2(-1, h - 4), Vector2(1, h - 4), Vector2(1, h - 1), Vector2(5, h - 4),
					Vector2(6, h - 3), Vector2(1, h + 1), Vector2(1, h + 3), Vector2(5, h + 6), Vector2(4, h + 7), Vector2(1, h + 5),
					Vector2(1, h + 9), Vector2(-1, h + 9), Vector2(-1, h + 2), Vector2(-5, h - 1), Vector2(-4, h - 2), Vector2(-1, h)])
			_segno.color = Color(0.58, 0.53, 0.42, 0.85) if arena == null else Color(0.7, 0.24, 0.22, 0.9)
			_segno.material = Effetti.materiale_piatto()   # incise, non accese: col bagliore erano due barre luminose
			_segno.light_mask = 0
			add_child(_segno)
		"frammento":
			_segno = Polygon2D.new()   # una scheggia di sigillo spezzata (revisione 0.1.107: il mezzo disco pieno sembrava un sole)
			_segno.polygon = PackedVector2Array([Vector2(-5, -6), Vector2(-1, -16), Vector2(2, -12), Vector2(5, -15), Vector2(6, -7),
					Vector2(2, -4), Vector2(-2, -5)])
			_segno.color = Color(0.3, 0.26, 0.22)   # pietra del sigillo, scura; solo il filo del taglio è d'oro
			_segno.material = Effetti.materiale_piatto()   # sotto la sua luce diventava una fiamma gialla piena
			var taglio := Line2D.new()
			taglio.points = PackedVector2Array([Vector2(-1, -16), Vector2(2, -12), Vector2(5, -15), Vector2(6, -7)])
			taglio.width = 1.0
			taglio.default_color = Color(0.85, 0.68, 0.36, 0.85)
			taglio.material = Effetti.materiale_piatto()
			_segno.add_child(taglio)
			add_child(_segno)
			_luce = Effetti.luce(Color(1.0, 0.8, 0.45), 40.0, 0.35)
			_luce.position = Vector2(0, -10)
			add_child(_luce)
			if Crescita.sigilli.has(sigillo):
				queue_free()   # già preso in un sogno passato
		"porta":
			var arco := Polygon2D.new()   # un arco murato con un cerchio inciso al centro
			var punti := PackedVector2Array([Vector2(-22, 0), Vector2(-22, -44), Vector2(-14, -58), Vector2(0, -64), Vector2(14, -58),
					Vector2(22, -44), Vector2(22, 0)])
			arco.polygon = punti
			# Controllo da capo (riga 48): conci veri della cripta al posto del colore piatto, come i blocchi di pietra.
			arco.texture = SpriteAnimato.foglio("fondamenta")["texture"]
			arco.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			var uv := PackedVector2Array()
			for q: Vector2 in punti:
				uv.append(q + Vector2(30, 70))
			arco.uv = uv
			arco.color = Color(0.62, 0.58, 0.66)
			arco.light_mask = Effetti.L_DAVANTI
			add_child(arco)
			var bordo := Line2D.new()   # la cornice dell'arco, un filo più chiaro sopra e scuro ai lati
			bordo.points = punti
			bordo.width = 2.0
			bordo.default_color = Color(0.1, 0.09, 0.11, 0.9)
			add_child(bordo)
			_segno = Polygon2D.new()
			var cerchio := PackedVector2Array()
			for k in 16:
				cerchio.append(Vector2(cos(TAU * k / 16.0), sin(TAU * k / 16.0)) * 9.0 + Vector2(0, -34))
			_segno.polygon = cerchio
			# Tre simboli incisi sopra il cerchio, uno per sigillo: cerchio pieno, triangolo, rombo.
			var forme := [
				[Vector2(-12, -50), Vector2(-9, -53), Vector2(-6, -50), Vector2(-9, -47)],
				[Vector2(0, -57), Vector2(4, -50), Vector2(-4, -50)],
				[Vector2(9, -54), Vector2(12, -50), Vector2(9, -46), Vector2(6, -50)]]
			# Incisi nella pietra (riga 48: erano forme lisce): un solco scuro, il labbro chiaro sotto, il simbolo dentro.
			for f: Array in forme + [Array(cerchio)]:
				var solco := Polygon2D.new()
				var largo := PackedVector2Array()
				var centro := Vector2.ZERO
				for q: Vector2 in f:
					centro += q
				centro /= f.size()
				for q: Vector2 in f:
					largo.append(centro + (q - centro) * 1.35 + (q - centro).normalized() * 0.6)
				var labbro := Polygon2D.new()
				labbro.polygon = largo
				labbro.position = Vector2(0, 1)
				labbro.color = Color(0.5, 0.47, 0.52)
				labbro.material = Effetti.materiale_piatto()
				add_child(labbro)
				solco.polygon = largo
				solco.color = Color(0.06, 0.05, 0.07)
				solco.material = Effetti.materiale_piatto()
				add_child(solco)
			for f: Array in forme:
				var sim := Polygon2D.new()
				sim.polygon = PackedVector2Array(f)
				sim.material = Effetti.materiale_luminoso()
				sim.light_mask = 0
				add_child(sim)
				_simboli.append(sim)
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
		si = true
		for i in sigilli_richiesti.size():
			var preso := Crescita.sigilli.has(String(sigilli_richiesti[i]))
			si = si and preso
			if i < _simboli.size():
				(_simboli[i] as Polygon2D).color = Color(1.0, 0.82, 0.45) if preso else Color(0.15, 0.14, 0.17)
		_segno.color = Color(1.0, 0.82, 0.45) if si else Color(0.13, 0.12, 0.15)
		_luce.energy = 1.0 if si else 0.0
	return si


func simboli_accesi() -> int:
	var n := 0
	for s: String in sigilli_richiesti:
		if Crescita.sigilli.has(s):
			n += 1
	return n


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
		"porta":
			return "Entra" if accesa() and not dorme() else "Tocca"
	return "Tocca"


func dorme() -> bool:
	# Revisione 62, scelta 7: battuto il Custode, la porta dei sigilli resta chiusa fino al sogno dopo.
	var p := get_tree().current_scene
	return p != null and p.get("area_finita_nel_sogno") != null and int(p.get("area_finita_nel_sogno")) == int(p.get("sogno"))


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
			var porte := get_tree().get_nodes_in_group("segreti").filter(func(s: Node) -> bool: return String(s.get("tipo")) == "porta")
			var accesi := (porte[0] as Segreto).simboli_accesi() if not porte.is_empty() else 0
			get_tree().call_group("hud", "messaggio", "Un frammento di sigillo (%d di 3). Da qualche parte un simbolo si è acceso." % accesi, 3.5, true)
			for s: Node in get_tree().get_nodes_in_group("segreti"):
				if s != self and String(s.get("tipo")) == "porta":
					s.call("accesa")
			Rapporto.conta("sigilli_trovati")
			queue_free()
		"porta":
			if accesa() and dorme():
				get_tree().call_group("hud", "messaggio", "I tre simboli ardono, ma la porta dorme. Il Custode tornerà nel prossimo sogno.", 3.0)
				return
			if accesa():
				Rapporto.conta("aree_segrete")
				var p := get_tree().current_scene
				if p != null and p.has_method("entra_area_segreta"):
					p.call_deferred("entra_area_segreta", area, global_position)
				return
			get_tree().call_group("hud", "messaggio", "Una porta murata. Tre simboli spenti, %d accesi: servono tutti e tre." % simboli_accesi(), 3.0)


func _process(_delta: float) -> void:
	if tipo == "frammento" and _luce != null:
		_luce.energy = 0.7 + 0.25 * sin(Time.get_ticks_msec() * 0.004)
