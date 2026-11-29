class_name Struttura
extends StaticBody2D
# Una parte della stanza che si può rompere a colpi (spada, tiri): un muro crepato che nasconde
# una stanza segreta, assi di legno sopra un sottopassaggio, un ripiano di legno.
# Si vede che è fragile (crepe o assi), a ogni colpo si crepa di più; rotta, sparisce e scopre
# quello che nascondeva ("veli": nodi che svaniscono). Si ricostruisce solo con una stanza nuova.

signal rotta

const COLORE_LEGNO := Color(0.33, 0.27, 0.22)   # come il legno dei fogli (armonia 0.1.46)
const COLORE_LEGNO_SCURO := Color(0.13, 0.1, 0.08)
# Legno vecchio e grigio come la pietra del sotterraneo intorno, solo sulle assi: i mensoloni di pietra restano chiari
# (revisione 0.1.48: lastre arancioni, poi mensoloni spariti al buio).
const LEGNO_VECCHIO := Color(0.6, 0.58, 0.66)

var nome := ""
var tipo := "muro"                 # "muro" (pietra) o "legno"
var misura := Vector2(12, 70)      # rettangolo, con l'angolo in alto a sinistra in "position"
var vita := 3
var veli: Array[CanvasItem] = []   # cosa sparisce quando si rompe (il buio davanti alla stanza segreta)
var integra := true
var da_sotto := false              # ripiano in alto: si rompe da sotto con un tiro (salendoci sopra non lo si colpisce)

var _vita_iniziale := 3
var _disegno: Node2D
var _crepe: Line2D
var _bersaglio: Area2D
var _occlusore: LightOccluder2D
var _forma: CollisionShape2D


func _ready() -> void:
	collision_layer = Effetti.S_MONDO
	collision_mask = 0
	_vita_iniziale = vita
	var r := RectangleShape2D.new()
	r.size = misura
	_forma = CollisionShape2D.new()
	_forma.shape = r
	_forma.position = misura * 0.5
	add_child(_forma)
	_disegno = Node2D.new()
	add_child(_disegno)
	if tipo == "legno":
		_disegna_legno()
	else:
		_disegna_muro()
	_crepe = Line2D.new()
	_crepe.width = 1.0
	_crepe.default_color = Color(0.05, 0.04, 0.06) if tipo == "muro" else COLORE_LEGNO_SCURO
	_crepe.light_mask = Effetti.L_DAVANTI
	_crepe.z_index = 1
	_disegno.add_child(_crepe)
	_aggiorna_crepe()
	# I colpi la trovano come i barili: un'area "bersaglio".
	_bersaglio = Area2D.new()
	_bersaglio.collision_layer = Effetti.S_BERSAGLI
	_bersaglio.collision_mask = 0
	_bersaglio.monitoring = false
	_bersaglio.set_meta("bersaglio", self)
	var rb := RectangleShape2D.new()
	rb.size = misura + Vector2(6, 6)
	var fb := CollisionShape2D.new()
	fb.shape = rb
	fb.position = misura * 0.5
	_bersaglio.add_child(fb)
	add_child(_bersaglio)
	if tipo == "muro":
		_occlusore = Effetti.occlusore(self, Rect2(Vector2.ZERO, misura), false)   # niente ombra: strisce dalle torce
	add_to_group("strutture")


func _disegna_muro() -> void:
	# Pietra come le fondamenta, un po' più chiara, con un bordo che la stacca dal resto.
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, "fondamenta", Rect2(Vector2(7, 3), misura))
	s.light_mask = Effetti.L_DAVANTI
	s.modulate = Color(1.08, 1.04, 1.0)
	_disegno.add_child(s)
	var bordo := Line2D.new()
	bordo.width = 1.0
	bordo.default_color = Color(0.12, 0.1, 0.14)
	bordo.points = PackedVector2Array([Vector2.ZERO, Vector2(0, misura.y), misura, Vector2(misura.x, 0), Vector2.ZERO])
	bordo.light_mask = Effetti.L_DAVANTI
	_disegno.add_child(bordo)


func _disegna_legno() -> void:
	# Assi in fila, con le fessure scure: si capisce subito che sono di legno. Il legno è il foglio "assi"
	# (stesso modello e stessi colori del montacarichi; prima era un colore piatto arancione, fuori stile).
	var orizzontali := misura.x >= misura.y
	var assi := maxi(1, int((misura.x if orizzontali else misura.y) / 16.0))
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, "assi", Rect2(Vector2.ZERO, misura))
	s.modulate = LEGNO_VECCHIO
	s.light_mask = Effetti.L_DAVANTI
	_disegno.add_child(s)
	if orizzontali:
		# Faccia di sopra come quella delle lastre di pietra (9 px sopra il piano su cui si cammina): senza, le assi
		# sembravano 9-17 px più basse della pietra accanto (revisione della 0.1.47).
		var sopra := Sprite2D.new()
		sopra.centered = false
		sopra.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(sopra, "assi", Rect2(0, 0, misura.x, 9))
		sopra.position = Vector2(0, -9)
		sopra.modulate = LEGNO_VECCHIO * 1.45   # la faccia di sopra prende più luce: si vede lo spessore
		sopra.light_mask = Effetti.L_DAVANTI
		_disegno.add_child(sopra)
		if nome.begins_with("ripiano"):
			for x: float in [12.0, misura.x - 12.0]:   # mensoloni di pietra: la mensola poggia su qualcosa
				var mensolone := Polygon2D.new()
				mensolone.polygon = PackedVector2Array([Vector2(-7, misura.y), Vector2(7, misura.y), Vector2(4, misura.y + 13), Vector2(-3, misura.y + 13)])
				mensolone.texture = SpriteAnimato.foglio("fondamenta")["texture"]
				mensolone.uv = mensolone.polygon
				mensolone.position = Vector2(x, 0)
				mensolone.light_mask = Effetti.L_DAVANTI
				_disegno.add_child(mensolone)
	for i in range(1, assi):
		var fessura := Line2D.new()
		fessura.width = 1.0
		fessura.default_color = COLORE_LEGNO_SCURO
		if orizzontali:
			var x := roundf(misura.x / assi * i) - 0.5
			fessura.points = PackedVector2Array([Vector2(x, 0), Vector2(x, misura.y)])
		else:
			var y := roundf(misura.y / assi * i) - 0.5
			fessura.points = PackedVector2Array([Vector2(0, y), Vector2(misura.x, y)])
		fessura.light_mask = Effetti.L_DAVANTI
		_disegno.add_child(fessura)
	var chiodi := Line2D.new()
	chiodi.width = 1.0
	chiodi.default_color = COLORE_LEGNO_SCURO
	chiodi.points = PackedVector2Array([Vector2(0, 1), Vector2(misura.x, 1)])
	chiodi.light_mask = Effetti.L_DAVANTI
	_disegno.add_child(chiodi)
	# Bordo scuro sotto e chiodi di ferro a ogni asse: legno vecchio, inchiodato, con uno spessore (revisione 0.1.48:
	# lastre arancioni piatte, le cose più accese del sotterraneo).
	var bordo := Line2D.new()
	bordo.width = 2.0
	bordo.default_color = COLORE_LEGNO_SCURO
	bordo.points = PackedVector2Array([Vector2(0, misura.y - 1.0), Vector2(misura.x, misura.y - 1.0)])
	bordo.light_mask = Effetti.L_DAVANTI
	_disegno.add_child(bordo)
	if orizzontali:
		# Chiodi messi a mano: un po' storti e non tutti uguali (revisione 0.1.48: troppo regolari), sempre gli stessi per
		# ogni struttura (seme dal nome), tutti in un solo nodo.
		var caso := RandomNumberGenerator.new()
		caso.seed = hash(nome + "chiodi")
		var chiodi_nodo := Rettangoli.new()
		chiodi_nodo.light_mask = Effetti.L_DAVANTI
		_disegno.add_child(chiodi_nodo)
		for i in assi:
			var mezzo := (misura.x / assi) * (i + 0.5)
			for y: float in [3.0, misura.y - 4.0]:
				if caso.randf() < 0.15:
					continue   # un chiodo perso
				var dove := Vector2(roundf(mezzo + caso.randf_range(-2.5, 2.5)), y + float(caso.randi_range(-1, 1)))
				var tono := caso.randf_range(0.28, 0.42)
				chiodi_nodo.aggiungi(Rect2(dove, Vector2(1, 1)), Color(tono, tono * 0.92, tono * 0.9))
				if caso.randf() < 0.3:
					chiodi_nodo.aggiungi(Rect2(dove + Vector2(1, 0), Vector2(1, 1)), Color(0.25, 0.17, 0.12, 0.8))   # ruggine



func _aggiorna_crepe() -> void:
	# Più colpi ha preso, più crepe si vedono (sempre le stesse: seme dal nome).
	var caso := RandomNumberGenerator.new()
	caso.seed = hash(nome)
	var punti := PackedVector2Array()
	var rami := 2 + (_vita_iniziale - vita) * 2
	for i in rami:
		var da := Vector2(caso.randf_range(0.2, 0.8) * misura.x, caso.randf_range(0.1, 0.9) * misura.y)
		var a := da + Vector2(caso.randf_range(-0.5, 0.5) * misura.x, caso.randf_range(-0.3, 0.3) * misura.y)
		punti.append(da)
		punti.append(a.clamp(Vector2.ZERO, misura))
	_crepe.points = punti


func materiale() -> String:
	return "pietra" if tipo == "muro" else "legno"


func subisci(danno: int, da: Vector2, _spinta: float) -> bool:
	if not integra:
		return false
	vita -= maxi(1, danno)
	var lato := signf(global_position.x + misura.x * 0.5 - da.x)
	Effetti.impatto(get_parent(), centro(), materiale(), lato, 0.7)   # schegge e polvere della crepa
	if vita <= 0:
		_rompi.call_deferred()
	else:
		Suoni.suona("crepa", centro())
		_aggiorna_crepe()
		Rapporto.conta("colpi_su_strutture")
	return true


func _rompi() -> void:
	if not integra:
		return
	integra = false
	_forma.set_deferred("disabled", true)
	_bersaglio.set_deferred("monitorable", false)
	if _occlusore != null:
		_occlusore.queue_free()
	Effetti.scoppio(get_parent(), centro(), Color(0.5, 0.46, 0.44, 0.9) if tipo == "muro" else COLORE_LEGNO, 22, 120.0, 0.7, 400.0, false, 1.4)
	Suoni.suona("muro_rotto" if tipo == "muro" else "legno_rotto", centro())
	Controlli.vibra(0.4, 0.12)
	var tw := create_tween()
	tw.tween_property(_disegno, "modulate:a", 0.0, 0.25)
	for velo in veli:
		if is_instance_valid(velo):
			var t2 := velo.create_tween()
			t2.tween_property(velo, "modulate:a", 0.0, 0.6)
			t2.tween_callback(velo.hide)
	Rapporto.conta("strutture_rotte")
	Rapporto.evento("struttura_rotta", {"nome": nome, "tipo": tipo})
	rotta.emit()


func centro() -> Vector2:
	return global_position + misura * 0.5
