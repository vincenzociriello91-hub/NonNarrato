class_name Catena
# Catene di ferro a maglie (0.1.48, revisione): ovali di faccia e maglie di taglio alternate, sotto le luci della stanza.
# Le usano la leva (fino alla carrucola sopra la porta), la gabbia e il lampadario (fino al soffitto).

const PASSO := 3.0
# Colori senza luci, già quelli dello schermo (la penombra della stanza non li tocca): grigio ferro scuro sia al buio
# sia sotto la torcia (revisione 0.1.48: con le luci lontano dalle torce sparivano, vicino diventavano perline beige).
const FACCIA := Color(0.27, 0.26, 0.29)
const TAGLIO := Color(0.17, 0.165, 0.19)
const STAFFA := Color(0.2, 0.19, 0.215)
const BUCO := Color(0.08, 0.075, 0.09)

static var _materiale: CanvasItemMaterial


static func materiale() -> CanvasItemMaterial:
	if _materiale == null:
		_materiale = CanvasItemMaterial.new()
		_materiale.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _materiale


static func disegna(genitore: Node, punti: PackedVector2Array, z: int = -1) -> int:
	# Maglie lungo la spezzata; restituisce quante ne ha messe.
	var resto := 0.0
	var conta := 0
	# Tutte le maglie in un solo nodo (issue #9: un Polygon2D per maglia faceva centinaia di nodi nella stanza).
	var maglie := Rettangoli.new()
	maglie.material = materiale()
	maglie.z_index = z
	genitore.add_child(maglie)
	for i in punti.size() - 1:
		var da := punti[i]
		var a := punti[i + 1]
		var lungo := da.distance_to(a)
		var dir := (a - da) / maxf(lungo, 0.001)
		var lato := Vector2(-dir.y, dir.x)
		var d := resto
		while d < lungo:
			var faccia := conta % 2 == 0
			var l := 2.1 if faccia else 1.8   # maglie che si toccano: una catena, non perline staccate
			var w := 1.3 if faccia else 1.0
			var centro := da + dir * d
			var p := PackedVector2Array()
			for q in 8:
				var ang := TAU * q / 8.0
				p.append(centro + dir * cos(ang) * l + lato * sin(ang) * w)
			maglie.aggiungi_poligono(p, FACCIA if faccia else TAGLIO)
			conta += 1
			d += PASSO
		resto = d - lungo
	return conta


static func carrucola(genitore: Node, dove: Vector2, raggio: float = 4.5) -> void:
	# Ruota di ferro su una staffa murata: cerchione, raggi e mozzo.
	var staffa := Polygon2D.new()
	staffa.polygon = PackedVector2Array([Vector2(-2, -raggio - 5), Vector2(2, -raggio - 5), Vector2(2, 0), Vector2(-2, 0)])
	staffa.color = STAFFA
	staffa.position = dove
	staffa.material = materiale()
	genitore.add_child(staffa)
	var cerchione := Polygon2D.new()
	var fuori := PackedVector2Array()
	for k in 12:
		fuori.append(Vector2(raggio, 0).rotated(TAU * k / 12.0))
	cerchione.polygon = fuori
	cerchione.color = TAGLIO
	cerchione.position = dove
	cerchione.material = materiale()
	genitore.add_child(cerchione)
	var dentro := Polygon2D.new()
	var buco := PackedVector2Array()
	for k in 12:
		buco.append(Vector2(raggio - 1.5, 0).rotated(TAU * k / 12.0))
	dentro.polygon = buco
	dentro.color = BUCO
	dentro.position = dove
	dentro.material = materiale()
	genitore.add_child(dentro)
	for k in 3:
		var raggio_ruota := Line2D.new()
		raggio_ruota.width = 1.0
		raggio_ruota.default_color = TAGLIO
		var a := TAU * k / 3.0
		raggio_ruota.points = PackedVector2Array([Vector2(raggio - 1.5, 0).rotated(a), Vector2(raggio - 1.5, 0).rotated(a + PI)])
		raggio_ruota.position = dove
		raggio_ruota.material = materiale()
		genitore.add_child(raggio_ruota)
