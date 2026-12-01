class_name Rettangoli
extends Node2D
# Tanti rettangoli di colore disegnati da un solo nodo (bordi, contorni e ombre di blocchi, piattaforme e pilastri).
# Prima ognuno era un ColorRect: 5-7 nodi per blocco, che con stanze e mondi grandi pesano (revisione di Gemini,
# issue #9). Un nodo per ogni livello di disegno (z_index) e maschera di luce, come prima per ciascun ColorRect.

var _voci: Array = []   # [Rect2, Color] oppure [PackedVector2Array, Color]


func _ready() -> void:
	if material == null:
		material = Effetti.materiale_velo()   # riga 56c: ombre e bordi mezzo trasparenti coprono come prima anche in HDR


func aggiungi(r: Rect2, colore: Color) -> void:
	_voci.append([r, colore])
	queue_redraw()


func aggiungi_poligono(punti: PackedVector2Array, colore: Color) -> void:
	# Anche le maglie delle catene: prima un Polygon2D per maglia, centinaia di nodi in una stanza.
	_voci.append([punti, colore])
	queue_redraw()


func quanti() -> int:
	return _voci.size()


func _draw() -> void:
	for v: Array in _voci:
		if v[0] is Rect2:
			draw_rect(v[0], v[1])
		else:
			draw_colored_polygon(v[0], v[1])
