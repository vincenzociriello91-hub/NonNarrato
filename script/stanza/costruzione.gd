extends "res://script/stanza/atmosfera.gd"
# Stanza: costruzione: muri, piattaforme, decorazioni, oggetti, galleria, nemici.

const SIGLE := {
	"m": "muro", "c": "muro_crepe", "a": "muro_arco", "g": "muro_grata",
	"r": "muro_rotto", "k": "muro_cancello", "p": "muro_porta", "o": "muro_colonna", "v": "muro_varco", "w": "muro_varco2",
}
const TORCE := [
	Vector2(268, 420), Vector2(560, 250), Vector2(884, 420), Vector2(1180, 330),
	Vector2(1420, 350), Vector2(1700, 410), Vector2(1960, 360), Vector2(2160, 300), Vector2(2420, 420),
	Vector2(2560, 300), Vector2(2752, 420), Vector2(2394, 70), Vector2(2712, 80), Vector2(2604, -84),
	Vector2(290, 990), Vector2(1150, 990), Vector2(116, 650), Vector2(560, 990),
	Vector2(2120, 100),   # il bordo del forziere della torre era al buio (revisione 0.1.49)
	Vector2(1880, 60),    # metà sinistra della cima della torre al buio (revisione 0.1.49)
	Vector2(668, 985),    # sopra la vasca era tutto buio (revisione 0.1.49; 0.1.56: a 38 px dalla torcia di 560)
]
# Arredi (0.1.41): [foglio, piedi, maschera della luce, z]. Solo aspetto: nessun corpo, il bot non li vede.
const ARREDI := [
	["ossa", Vector2(520, 480), Effetti.L_DAVANTI, -22], ["sarcofago", Vector2(640, 480), Effetti.L_DAVANTI, -24],
	["piedistallo", Vector2(1262, 1040), Effetti.L_DAVANTI, -25], ["statua", Vector2(1262, 1028), Effetti.L_DAVANTI, -24], ["libri", Vector2(284, 480), Effetti.L_DAVANTI, -22],
	["gabbia", Vector2(810, 250), Effetti.L_DAVANTI, -30], ["lampadario", Vector2(480, 210), Effetti.L_DAVANTI, -30],
	["rampicante", Vector2(470, 420), Effetti.L_DAVANTI, -44], ["rampicante_corto", Vector2(700, 380), Effetti.L_DAVANTI, -44],
	["catena", Vector2(1620, 480), Effetti.L_DAVANTI, -22], ["piedistallo", Vector2(1945, 480), Effetti.L_DAVANTI, -25], ["statua", Vector2(1945, 468), Effetti.L_DAVANTI, -24],
	["rampicante", Vector2(2050, 380), Effetti.L_DAVANTI, -44], ["libreria", Vector2(2620, 120), Effetti.L_DAVANTI, -24],
	["libri_fila", Vector2(2800, 120), Effetti.L_DAVANTI, -22], ["gabbia", Vector2(2210, 60), Effetti.L_DAVANTI, -30],
	["monete_mucchio", Vector2(2712, 480), Effetti.L_DAVANTI, -22], ["monete", Vector2(2856, 480), Effetti.L_DAVANTI, -22],
	["rocce", Vector2(470, 1040), Effetti.L_DAVANTI, -22], ["ossa_mucchio", Vector2(380, 1120), Effetti.L_DAVANTI, -22],
	["sarcofago", Vector2(1170, 1040), Effetti.L_DAVANTI, -24], ["rocce", Vector2(100, 1040), Effetti.L_DAVANTI, -22],
	["rampicante_corto", Vector2(1030, 700), Effetti.L_DAVANTI, -44],
	# Sotterraneo meno vuoto (revisione 0.1.48): ossa sulla lastra sopra lo stanzino, una catena caduta prima della vasca,
	# monete accanto al sarcofago della camera est.
	["ossa", Vector2(262, 1040), Effetti.L_DAVANTI, -22], ["catena", Vector2(528, 1040), Effetti.L_DAVANTI, -22],
	["monete", Vector2(1100, 1040), Effetti.L_DAVANTI, -22],
	# Gabbia appesa sopra l'acqua (revisione 0.1.56: due catene finivano nel vuoto).
	["gabbia", Vector2(1050, 990), Effetti.L_DAVANTI, -30],
]
const POSTI_BRACIERI := [2480, 2570, 2660]
const COLORE_FIAMMA := Color(1.0, 0.62, 0.32)
const RAGGIO_TORCIA := 250.0
const FIAMMA_TORCIA := 14.0   # altezza della fiamma sopra il piede della torcia (0.1.45: torcia in scala, alta 13 px)
const ENERGIA_TORCIA := 2.3
# Sotterraneo (0.1.18): da y 600 (sotto il pavimento) a 1300, da x 0 a 1344.
const SOTTO := 600
# Pareti ruvide su cui arrampicarsi: zona in cui deve stare il centro del corpo, lato della parete
# (1 = a destra di chi si arrampica, -1 = a sinistra).
const SCALABILI := [
	{"nome": "pozzo_ovest", "rett": Rect2(84, 470, 16, 570), "lato": -1},
	{"nome": "pozzo_est", "rett": Rect2(132, 470, 16, 520), "lato": 1},
	{"nome": "pilastro_uscita", "rett": Rect2(1236, 470, 16, 490), "lato": -1},
]
var ondata := 1
var _posti: Array = []             # i posti dei nemici: {tipo, dove, dorme, verso, id}
var _mondo: StaticBody2D
var scalabili_extra: Array = []            # riga 41: pareti in più (catene calate delle scorciatoie)   # riga 39: sulla terrazza, lontano da casse e forzieri
func _lontano() -> void:
	# Riga 55: quel che si vede dai varchi del muro sono più strati lontani (cielo, rovine, colonnati, archi), ognuno con
	# la sua velocità, più sbiaditi e sfocati quanto più sono lontani (Profondita). Prima: un solo abisso con colonne.
	# Riga 56b: con Forward+ (o Mobile) e il profilo che lo permette, una vera scena 3D; altrimenti gli strati 2D.
	if Sfondo3D.disponibile() and bool(Dispositivo.profilo.get("sfondo_3d", false)):
		sfondo_3d = Sfondo3D.new()
		var pavimenti: Array = [PAVIMENTO, PAVIMENTO_SOTTO] if livello.is_empty() else [estensione().end.y]
		add_child(sfondo_3d)
		sfondo_3d.costruisci(estensione(), pavimenti, COLORI_ZONA["cripta"], Dispositivo.livello == "ultra")
		return
	strati_lontani = Profondita.costruisci(self, estensione(), COLORI_ZONA["cripta"])


func _muro_di_fondo() -> void:
	for r in MURO.size():
		for c in MURO[r].length():
			var nome: String = SIGLE[MURO[r][c]]
			var s := _sprite(nome, Vector2(c * RIQUADRO + RIQUADRO * 0.5, (r + 1) * RIQUADRO), Effetti.L_SFONDO, -50)
			s.modulate = Color(0.66, 0.66, 0.76)
	for r in MURO_GALLERIA.size():
		for c in MURO_GALLERIA[r].length():
			var nome: String = SIGLE[MURO_GALLERIA[r][c]]
			var dove := Vector2(CRIPTA + c * RIQUADRO + RIQUADRO * 0.5, CIELO + (r + 1) * RIQUADRO)
			var s := _sprite(nome, dove, Effetti.L_SFONDO, -50)
			s.modulate = Color(0.62, 0.64, 0.74)


func _solidi() -> void:
	# Pavimento, con due buchi: il pozzo nella stanzetta segreta (x 84-148) e la botola dell'alcova (1236-1300).
	_blocco(Rect2(0, PAVIMENTO, 84, SOTTO - PAVIMENTO), true, false)
	_blocco(Rect2(148, PAVIMENTO, 1088, SOTTO - PAVIMENTO), true, false)
	_blocco(Rect2(1300, PAVIMENTO, LARGHEZZA - 1300, 120), true, false)
	_blocco(Rect2(0, CIELO - 48, 48, PAVIMENTO - CIELO + 48), false, false)   # parete sinistra
	_blocco(Rect2(LARGHEZZA - 48, CIELO - 48, 48, PAVIMENTO - CIELO + 48), false, false)   # parete destra
	_blocco(Rect2(48, 392, 152, 18), true, true)                              # ripiano alto a sinistra (vuoto dentro)
	_blocco(Rect2(1104, 384, 384, 36), true, true)                            # terrazza, poi passerella nella galleria
	_blocco(Rect2(1104, 420, 96, 34), false, true)                            # sotto resta un cunicolo alto 26
	_blocco(Rect2(1296, CIELO - 48, 48, 368 - CIELO), false, false)           # muro fra cripta e galleria (varco sopra la terrazza)
	for p: Array in PIATTAFORME:
		_piattaforma(p[0], p[1], p[2])
	# Galleria.
	_blocco(Rect2(2112, 384, 96, 96), true, true)                             # zoccolo della torre
	_blocco(Rect2(2080, 136, 128, 36), true, true)                            # torre ovest
	_blocco(Rect2(2352, 120, 480, 36), true, true)                            # salone in alto
	_blocco(Rect2(2480, 352, 160, 36), true, true)                            # balconata della sala
	_blocco(Rect2(2680, 156, 152, 232), false, true)                          # pietra sopra la stanza del tesoro
	_blocco(Rect2(2600, -48, 168, 36), true, true)                            # nicchia segreta
	for p: Array in PIATTAFORME_GALLERIA:
		_piattaforma(p[0], p[1], p[2])


func pareti_scalabili() -> Array:
	return SCALABILI if livello.is_empty() else livello.get("scalabili", [])


func zona_scalabile(punto: Vector2) -> Dictionary:
	# La parete ruvida a cui ci si può aggrappare con il centro del corpo in "punto" ({} se nessuna).
	for z: Dictionary in (SCALABILI if livello.is_empty() else livello.get("scalabili", [])) + scalabili_extra:
		if (z["rett"] as Rect2).has_point(punto):
			return z
	return {}


func _maree() -> void:
	# Riga 16: l'acqua che sale e scende del livello; la sua acqua entra fra quelle che acqua_in() conosce.
	if not livello.has("acque"):
		livello["acque"] = []
	for d: Dictionary in livello.get("maree", []):
		var m := Marea.new()
		m.dati = d
		add_child(m)
		(livello["acque"] as Array).append(m.acqua)
	for r: Rect2 in livello.get("sacche", []):
		var bolle := CPUParticles2D.new()   # una sacca d'aria: bolle che salgono, qui si riprende fiato anche sott'acqua
		bolle.position = r.get_center()
		bolle.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		bolle.emission_rect_extents = r.size * 0.5
		bolle.amount = Effetti.quantita(14)
		bolle.lifetime = 1.6
		bolle.direction = Vector2.UP
		bolle.spread = 10.0
		bolle.initial_velocity_min = 14.0
		bolle.initial_velocity_max = 26.0
		bolle.gravity = Vector2.ZERO
		bolle.scale_amount_min = 1.0
		bolle.scale_amount_max = 2.0
		bolle.color = Color(0.75, 0.85, 0.9, 0.7)
		bolle.material = Effetti.materiale_luminoso()
		bolle.z_index = 16
		add_child(Effetti.su_scheda_video(bolle))   # controllo da capo: sulla scheda video (riga 58)


var forze_extra: Array = []   # forze aggiunte da codice (prove, stanza di prova); quelle dei livelli stanno in livello["forze"]


func forza_su(punto: Vector2, in_acqua: bool) -> Vector2:
	# Riga 17: corrente (spinge in una direzione), trazione (tira verso un punto), gorgo (tira e fa girare), rete (sott'acqua
	# trascina giù). Somma di tutte le forze che toccano il punto, in pixel al secondo al quadrato.
	var f := Vector2.ZERO
	for z: Dictionary in livello.get("forze", []) + forze_extra:
		var r: Rect2 = z["rett"]
		if not r.has_point(punto):
			continue
		var forza := float(z["forza"])
		match String(z["tipo"]):
			"corrente":
				f += (z["verso"] as Vector2).normalized() * forza
			"trazione":
				f += ((z["centro"] as Vector2) - punto).normalized() * forza
			"gorgo":
				var d: Vector2 = (z["centro"] as Vector2) - punto
				f += d.normalized() * forza * 0.7 + Vector2(-d.y, d.x).normalized() * forza * 0.5
			"rete":
				if in_acqua:
					f += Vector2(0.0, forza)
	return f


func _forze_visibili() -> void:
	# Ogni forza si vede: polvere o bolle che corrono nella sua direzione (o girano, nel gorgo).
	for z: Dictionary in livello.get("forze", []):
		var r: Rect2 = z["rett"]
		var p := CPUParticles2D.new()
		p.position = r.get_center()
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = r.size * 0.5
		p.amount = Effetti.quantita(int(clampf(r.size.x * r.size.y / 900.0, 8.0, 40.0)))
		p.lifetime = 1.4
		p.gravity = Vector2.ZERO
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.0
		p.color = Color(0.7, 0.72, 0.78, 0.5) if String(z["tipo"]) != "rete" else Color(0.6, 0.75, 0.8, 0.5)
		p.light_mask = Effetti.L_DAVANTI
		p.z_index = 20
		match String(z["tipo"]):
			"corrente":
				p.direction = (z["verso"] as Vector2).normalized()
				p.spread = 6.0
				p.initial_velocity_min = 60.0
				p.initial_velocity_max = 110.0
			"rete":
				_maglie_rete(r)
				p.direction = Vector2.DOWN
				p.spread = 8.0
				p.initial_velocity_min = 30.0
				p.initial_velocity_max = 50.0
			_:
				p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
				p.position = z["centro"]
				p.emission_sphere_radius = minf(r.size.x, r.size.y) * 0.45
				p.radial_accel_min = -60.0
				p.radial_accel_max = -40.0
				p.tangential_accel_min = 40.0 if String(z["tipo"]) == "gorgo" else 0.0
				p.tangential_accel_max = 60.0 if String(z["tipo"]) == "gorgo" else 0.0
		add_child(Effetti.su_scheda_video(p))   # controllo da capo: sulla scheda video (riga 58)


var _caso_rete := RandomNumberGenerator.new()

func _maglie_rete(r: Rect2) -> void:
	# La rete si vede: maglie di corda a rombi (senza luci, come catene e corde: si leggono anche al buio).
	var nodo := Node2D.new()
	nodo.z_index = 19
	nodo.material = Catena.materiale()
	_caso_rete.seed = int(r.position.x * 31.0 + r.position.y)
	var passo := 20.0
	var x := r.position.x - r.size.y
	while x < r.end.x:
		for verso in [1.0, -1.0]:
			var da := Vector2(x, r.position.y) if verso > 0.0 else Vector2(x + r.size.y, r.position.y)
			var a := da + Vector2(r.size.y * verso, r.size.y)
			# tagliate dentro il rettangolo
			var t0 := clampf((r.position.x - da.x) / (a.x - da.x), 0.0, 1.0) if a.x != da.x else 0.0
			var t1 := clampf((r.end.x - da.x) / (a.x - da.x), 0.0, 1.0) if a.x != da.x else 1.0
			var lo := minf(t0, t1)
			var hi := maxf(t0, t1)
			if hi - lo < 0.02:
				continue
			var linea := Line2D.new()
			# Corda annodata a mano, non rete metallica: maglie storte e spessori diversi, un nodo a metà.
			var p0 := da.lerp(a, lo) + Vector2(_caso_rete.randf_range(-3.0, 3.0), 0.0)
			var p1 := da.lerp(a, hi) + Vector2(_caso_rete.randf_range(-3.0, 3.0), 0.0)
			var meta := p0.lerp(p1, 0.5) + Vector2(_caso_rete.randf_range(-2.5, 2.5), _caso_rete.randf_range(0.0, 3.0))
			linea.points = PackedVector2Array([p0, meta, p1])
			linea.width = _caso_rete.randf_range(0.9, 1.7)
			linea.use_parent_material = true
			linea.default_color = Color(0.36, 0.31, 0.24, 0.7)
			nodo.add_child(linea)
		x += passo
	# Tesa fra due pali piantati a terra: la corda di sopra e i pali di legno.
	var bordo := Line2D.new()
	bordo.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	bordo.width = 2.0
	bordo.use_parent_material = true
	bordo.default_color = Color(0.34, 0.28, 0.21, 0.95)
	nodo.add_child(bordo)
	for px in [r.position.x, r.end.x]:
		var palo := Line2D.new()
		palo.points = PackedVector2Array([Vector2(px, r.end.y), Vector2(px, r.position.y - 6.0)])
		palo.width = 4.0
		palo.use_parent_material = true
		palo.default_color = Color(0.27, 0.21, 0.16)
		nodo.add_child(palo)
	add_child(nodo)


func sacca_in(punto: Vector2) -> bool:
	for r: Rect2 in livello.get("sacche", []):
		if r.has_point(punto):
			return true
	return false


static func passaggi_speciali() -> Array:
	# Passaggi che il bot non può dedurre dalle superfici: il cunicolo (solo rotolando), le grate
	# (solo se aperte), il montacarichi. "vietato": niente passaggio automatico fra le due superfici.
	return [
		{"da": "pavimento", "a": "alcova", "tipo": "rotola", "stacco": 1078.0, "verso": 1},
		{"da": "alcova", "a": "pavimento", "tipo": "rotola", "stacco": 1222.0, "verso": -1},
		{"da": "alcova", "a": "galleria", "tipo": "passa", "stacco": 1300.0, "verso": 1, "meta": 1360.0, "condizione": "porta:porta_alcova"},
		{"da": "galleria", "a": "alcova", "tipo": "passa", "stacco": 1345.0, "verso": -1, "meta": 1262.0, "condizione": "porta:porta_alcova"},
		{"da": "sala", "a": "tesoro", "tipo": "passa", "stacco": 2672.0, "verso": 1, "meta": 2745.0, "condizione": "porta:porta_tesoro"},
		{"da": "tesoro", "a": "sala", "tipo": "passa", "stacco": 2722.0, "verso": -1, "meta": 2645.0, "condizione": "porta:porta_tesoro"},
		{"da": "sala", "a": "salone", "tipo": "ascensore", "stacco": 2320.0, "verso": 1, "meta": 2385.0},
		{"da": "salone", "a": "sala", "tipo": "ascensore", "stacco": 2320.0, "verso": -1, "meta": 2262.0},
		{"da": "salone", "a": "sala", "tipo": "vietato"},
		# Sotterraneo.
		{"da": "pavimento", "a": "stanza_segreta", "tipo": "passa", "stacco": 214.0, "verso": -1, "meta": 168.0, "condizione": "rotto:muro_ripiano"},
		{"da": "stanza_segreta", "a": "pavimento", "tipo": "passa", "stacco": 172.0, "verso": 1, "meta": 226.0, "condizione": "rotto:muro_ripiano"},
		{"da": "stanza_segreta", "a": "camera_ovest", "tipo": "passa", "stacco": 158.0, "verso": -1, "meta": 112.0},
		{"da": "camera_ovest", "a": "stanza_segreta", "tipo": "arrampica", "stacco": 136.0, "verso": 1},
		{"da": "camera_ovest", "a": "camera_ovest_est", "tipo": "passa", "stacco": 320.0, "verso": 1, "meta": 452.0, "condizione": "intera:assi"},
		{"da": "camera_ovest_est", "a": "camera_ovest", "tipo": "passa", "stacco": 440.0, "verso": -1, "meta": 308.0, "condizione": "intera:assi"},
		{"da": "camera_ovest", "a": "camera_ovest_est", "tipo": "salto", "stacco": 326.0, "verso": 1, "condizione": "rotto:assi"},
		{"da": "camera_ovest_est", "a": "camera_ovest", "tipo": "salto", "stacco": 434.0, "verso": -1, "condizione": "rotto:assi"},
		{"da": "camera_ovest", "a": "fossa", "tipo": "passa", "stacco": 320.0, "verso": 1, "meta": 380.0, "condizione": "rotto:assi"},
		{"da": "fossa", "a": "camera_ovest", "tipo": "salto", "stacco": 348.0, "verso": -1},
		{"da": "fossa", "a": "camera_ovest_est", "tipo": "salto", "stacco": 412.0, "verso": 1},
		{"da": "fossa", "a": "stanzino", "tipo": "rotola", "stacco": 346.0, "verso": -1},
		{"da": "stanzino", "a": "fossa", "tipo": "rotola", "stacco": 226.0, "verso": 1},
		{"da": "camera_ovest_est", "a": "camera_est", "tipo": "nuota", "stacco": 548.0, "verso": 1, "meta": 1096.0, "immersione": ACQUE[0]["immersione"]},
		{"da": "camera_est", "a": "camera_ovest_est", "tipo": "nuota", "stacco": 1090.0, "verso": -1, "meta": 544.0, "immersione": ACQUE[0]["immersione"]},
		{"da": "camera_est", "a": "alcova", "tipo": "arrampica", "stacco": 1250.0, "verso": -1},
		{"da": "alcova", "a": "camera_est", "tipo": "attraversa", "stacco": 1282.0, "verso": 1},   # oltre la mensola sotto la botola
	]


func _blocco(rett: Rect2, con_lastra: bool, fa_ombra: bool) -> void:
	_rett_solidi.append(rett)
	var misura := RectangleShape2D.new()
	misura.size = rett.size
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = rett.get_center()
	_mondo.add_child(forma)
	var pieno := rett
	if con_lastra:
		pieno = Rect2(rett.position.x, rett.position.y + 6.0, rett.size.x, rett.size.y - 6.0)
	_riempi("fondamenta", pieno, Effetti.L_DAVANTI, -10)
	_bordi(rett, not con_lastra)
	if con_lastra:
		_lastre(rett.position.x, rett.end.x, rett.position.y, -9)
	if fa_ombra and rett.size.y > 60.0:
		# Solo i muri alti fanno ombra: lastre e balconate viste di taglio facevano strisce scure
		# dalla torcia fino al soffitto.
		Effetti.occlusore(self, rett)


func _scala_di_legno(basso: Vector2, alto: Vector2) -> void:
	# Controllo da capo (riga 48, "scala senza pioli"): i gradini della scala riparata del rifugio erano ripiani sospesi.
	# Sotto ci va la struttura: una trave obliqua dal pavimento al piano di sopra e i montanti che la reggono. Solo
	# disegno, dietro a chi gioca (si passa sotto la scala).
	var asse := (alto - basso).normalized()
	var normale := Vector2(-asse.y, asse.x) * 5.0
	var trave := Polygon2D.new()   # revisione 62c: con la texture delle assi la trave si leggeva come un filo di 2 px
	trave.polygon = PackedVector2Array([basso - normale, alto - normale, alto + normale, basso + normale])
	trave.color = Color(0.36, 0.25, 0.17)
	trave.light_mask = Effetti.L_DAVANTI
	trave.z_index = -9
	add_child(trave)
	var filo := Line2D.new()   # spigolo chiaro sopra la trave
	filo.points = PackedVector2Array([basso - normale, alto - normale])
	filo.width = 1.0
	filo.default_color = Color(0.62, 0.5, 0.4, 0.8)
	filo.light_mask = Effetti.L_DAVANTI
	filo.z_index = -9
	add_child(filo)
	for k in [0.33, 0.66]:   # due montanti dalla trave al pavimento
		var punto := basso.lerp(alto, k)
		var montante := Polygon2D.new()
		montante.polygon = PackedVector2Array([punto + Vector2(-3, 0), punto + Vector2(3, 0), Vector2(punto.x + 3, basso.y),
				Vector2(punto.x - 3, basso.y)])
		montante.color = Color(0.3, 0.21, 0.15)
		montante.light_mask = Effetti.L_DAVANTI
		montante.z_index = -10
		add_child(montante)
	# Revisione 62c ("pianerottoli che galleggiano"): sotto ogni pianerottolo della scala due pali fino al pavimento.
	var da_x := minf(basso.x, alto.x) - 40.0
	var a_x := maxf(basso.x, alto.x) + 40.0
	for p: Array in (livello.get("piattaforme", []) if not livello.is_empty() else []):
		var cx := float(p[0]) + float(p[2]) * 0.5
		if cx < da_x or cx > a_x:
			continue
		var y_linea := lerpf(basso.y, alto.y, clampf((cx - basso.x) / (alto.x - basso.x), 0.0, 1.0))
		if absf(y_linea - float(p[1])) > 40.0:
			continue
		for x: float in [float(p[0]) + 6.0, float(p[0]) + float(p[2]) - 6.0]:
			var palo := Polygon2D.new()
			palo.polygon = PackedVector2Array([Vector2(x - 2.5, float(p[1]) + 6.0), Vector2(x + 2.5, float(p[1]) + 6.0),
					Vector2(x + 2.5, basso.y), Vector2(x - 2.5, basso.y)])
			palo.color = Color(0.3, 0.21, 0.15)
			palo.light_mask = Effetti.L_DAVANTI
			palo.z_index = -10
			add_child(palo)
			Rapporto.conta("pali_scala")


func _piattaforma(x: float, y: float, larghezza: float) -> void:
	var corpo := StaticBody2D.new()
	corpo.collision_layer = Effetti.S_PIATTAFORME
	corpo.collision_mask = 0
	var misura := RectangleShape2D.new()
	misura.size = Vector2(larghezza, 8.0)
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = Vector2(x + larghezza * 0.5, y + 4.0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 4.0
	corpo.add_child(forma)
	add_child(corpo)
	_lastre(x, x + larghezza, y, -8)   # niente ombra: vista di taglio era una striscia scura
	# Piano di pietra, spigolo chiaro, testate e ombra sotto sul muro (revisione 0.1.49: la faccia aveva il tono del
	# muro e il piano a strisce, la piattaforma sembrava trasparente).
	var piano := Sprite2D.new()
	piano.centered = false
	piano.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(piano, "fondamenta", Rect2(0, 0, larghezza, 8))
	piano.position = Vector2(x, y - 8.0)
	piano.modulate = Color(1.15, 1.15, 1.2)
	piano.light_mask = Effetti.L_DAVANTI
	piano.z_index = -7
	add_child(piano)
	for pezzo: Array in [[Rect2(x, y - 8.0, larghezza, 1), Color(1, 1, 1, 0.18)], [Rect2(x, y - 8.0, 1, 22), Color(0, 0, 0, 0.5)],
			[Rect2(x + larghezza - 1.0, y - 8.0, 1, 22), Color(0, 0, 0, 0.5)], [Rect2(x, y + 11.0, larghezza, 3), Color(0, 0, 0, 0.45)],
			[Rect2(x + 2.0, y + 14.0, larghezza - 4.0, 4), Color(0, 0, 0, 0.18)], [Rect2(x + 4.0, y + 18.0, larghezza - 8.0, 4), Color(0, 0, 0, 0.09)]]:
		_rettangolo(pezzo[0], pezzo[1], -7)


func _lastre(x0: float, x1: float, y: float, z: int) -> void:
	# Lastre di pietra in fila: sono il piano su cui si cammina.
	var x := x0
	while x < x1 - 1.0:
		var s := Sprite2D.new()
		s.centered = false
		SpriteAnimato.tela(s, "lastra", Rect2(0.0, 0.0, minf(98.0, x1 - x + 2.0), 23.0))
		s.position = Vector2(x - 1.0, y - 9.0)
		s.light_mask = Effetti.L_DAVANTI
		s.z_index = z
		add_child(s)
		x += 96.0


func _riempi(nome: String, rett: Rect2, maschera: int, z: int) -> void:
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, nome, Rect2(Vector2.ZERO, rett.size))
	s.position = rett.position
	s.light_mask = maschera
	s.z_index = z
	add_child(s)


var _pilastri: Array[Vector2] = []   # x e quota del pavimento sotto


func _alza_pilastri(sostegni: Array[Rect2]) -> void:
	# Ogni pilastro regge qualcosa (revisione 0.1.49: tutti alti uguali, finivano a mezz'aria): il fusto sale con gli
	# stessi conci dei blocchi solidi fino al primo bordo o piattaforma sopra, o al soffitto, con un capitello sotto.
	for pil: Vector2 in _pilastri:
		var x := pil.x
		var cima := pil.y   # un solo fusto dal pavimento (revisione 0.1.49: colonna sotto e fusto sopra non combaciavano)
		var sopra := 0.0 if x < CRIPTA else float(CIELO)
		if pil.y > SOTTO:
			sopra = float(SOTTO)
		for b: Rect2 in sostegni:
			if b.end.y <= cima + 2.0 and b.position.x <= x - 8.0 and b.end.x >= x + 8.0:
				sopra = maxf(sopra, b.end.y)
		var fusto := Sprite2D.new()
		fusto.centered = false
		fusto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(fusto, "fondamenta", Rect2(0, 0, 20, cima - sopra))
		fusto.position = Vector2(x - 10.0, sopra)
		fusto.light_mask = Effetti.L_DAVANTI
		fusto.z_index = -21
		add_child(fusto)
		for lato: float in [x - 10.0, x + 9.0]:   # contorno come la parte di sotto
			_rettangolo(Rect2(lato, sopra, 1, cima - sopra), Color(0, 0, 0, 0.5), -20)
		var capitello := Sprite2D.new()
		capitello.centered = false
		capitello.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(capitello, "fondamenta", Rect2(0, 0, 30, 7))
		capitello.position = Vector2(x - 15.0, sopra)
		capitello.modulate = Color(1.3, 1.3, 1.35)
		capitello.light_mask = Effetti.L_DAVANTI
		capitello.z_index = -20
		add_child(capitello)
		var base := Sprite2D.new()   # zoccolo
		base.centered = false
		base.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(base, "fondamenta", Rect2(0, 0, 28, 8))
		base.position = Vector2(x - 14.0, pil.y - 8.0)
		base.modulate = Color(1.2, 1.2, 1.25)
		base.light_mask = Effetti.L_DAVANTI
		base.z_index = -20
		add_child(base)
		Effetti.occlusore(self, Rect2(x - 11.0, sopra, 22.0, pil.y - sopra))


var porte_murate: Array[Vector2] = []   # archi e porte del muro diventati muro (le prove li controllano)


func _porte_senza_pavimento(sostegni: Array[Rect2]) -> void:
	# Archi e porte del muro di fondo alti come una persona stanno solo dove sotto c'è un pavimento o un bordo
	# (revisione 0.1.49: porte a metà muro che non portano da nessuna parte). Le altre diventano muro.
	for n: Node in get_children():
		var t := n as SpriteAnimato
		if t == null or not str(t._nome) in ["muro_arco", "muro_porta"]:
			continue
		var piede := t.position.y
		var poggia := false
		for b: Rect2 in sostegni:
			if absf(b.position.y - piede) <= 8.0 and b.position.x <= t.position.x - 20.0 and b.end.x >= t.position.x + 20.0:
				poggia = true
				break
		if not poggia:
			t.carica("muro")
			porte_murate.append(t.position)


func _pilastrino(x: float, cima: float, base: float) -> void:
	var fusto := Sprite2D.new()
	fusto.centered = false
	fusto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(fusto, "fondamenta", Rect2(0, 0, 16, base - cima))
	fusto.position = Vector2(x - 8.0, cima)
	fusto.light_mask = Effetti.L_DAVANTI
	fusto.z_index = -21
	add_child(fusto)
	for pezzo: Array in [[Rect2(x - 8.0, cima, 1, base - cima), 0.5], [Rect2(x + 7.0, cima, 1, base - cima), 0.5]]:
		_rettangolo(pezzo[0], Color(0, 0, 0, pezzo[1]), -20)
	var capitello := Sprite2D.new()
	capitello.centered = false
	capitello.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(capitello, "fondamenta", Rect2(0, 0, 24, 5))
	capitello.position = Vector2(x - 12.0, cima)
	capitello.modulate = Color(1.3, 1.3, 1.35)
	capitello.light_mask = Effetti.L_DAVANTI
	capitello.z_index = -20
	add_child(capitello)


func _chiudi_blocchi_appesi(da: int = 0) -> void:
	# Muri stretti e pilastri che scendono dalla volta e finiscono a mezz'aria: in fondo una mensola di pietra più
	# larga, col bordo chiaro e l'ombra sotto (revisione 0.1.49: finivano con un taglio dritto, come una toppa).
	for r: Rect2 in _rett_solidi.slice(da):   # da: solo i blocchi nuovi (le stanze di un livello si costruiscono a pezzi)
		if r.size.x > 64.0 or r.size.y < 60.0:
			continue
		var appoggiato := false
		for altro: Rect2 in _rett_solidi:
			if altro != r and absf(altro.position.y - r.end.y) <= 4.0 and altro.position.x < r.end.x and altro.end.x > r.position.x:
				appoggiato = true
				break
		if appoggiato:
			continue
		# Mensola a tronco di piramide: larga sotto il muro, si stringe verso il basso (finisce su qualcosa che regge).
		var m := Polygon2D.new()
		var l0 := r.position.x - 5.0
		var l1 := r.end.x + 5.0
		m.polygon = PackedVector2Array([Vector2(l0, r.end.y - 6.0), Vector2(l1, r.end.y - 6.0), Vector2(l1, r.end.y + 2.0),
				Vector2(r.end.x - 4.0, r.end.y + 12.0), Vector2(r.position.x + 4.0, r.end.y + 12.0), Vector2(l0, r.end.y + 2.0)])
		m.texture = SpriteAnimato.foglio("fondamenta")["texture"]
		m.uv = m.polygon
		m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		m.color = Color(1.3, 1.3, 1.35)
		m.light_mask = Effetti.L_DAVANTI
		m.z_index = -8
		add_child(m)
		var ombra := Polygon2D.new()
		ombra.polygon = PackedVector2Array([Vector2(r.position.x + 4.0, r.end.y + 12.0), Vector2(r.end.x - 4.0, r.end.y + 12.0),
				Vector2(r.end.x - 6.0, r.end.y + 16.0), Vector2(r.position.x + 6.0, r.end.y + 16.0)])
		ombra.color = Color(0, 0, 0, 0.35)
		ombra.z_index = -8
		add_child(ombra)


const CANDELE_LAMPADARIO := [-19.0, -14.0, -1.0, 14.0, 19.0]   # punte delle candele dal punto d'aggancio (foglio "lampadario")
var _disegni := {}   # "z|maschera" -> Rettangoli (issue #9: un nodo per livello di disegno invece di un ColorRect a pezzo)


func _rettangolo(r: Rect2, colore: Color, z: int, maschera: int = 1) -> void:
	var chiave := "%d|%d" % [z, maschera]
	var d: Rettangoli = _disegni.get(chiave)
	if d == null:
		d = Rettangoli.new()
		d.name = "Rettangoli_%d_%d" % [z + 100, maschera]
		d.z_index = z
		d.light_mask = maschera
		add_child(d)
		_disegni[chiave] = d
	d.aggiungi(r, colore)


func _bordi(r: Rect2, labbro: bool) -> void:
	# Un blocco solido si stacca dal muro di fondo (revisione 0.1.49: a filo del muro sembrava una toppa): ombra
	# morbida sul muro tutto intorno, contorno scuro, labbro chiaro in cima e fascia scura sotto.
	for k in 3:
		_rettangolo(Rect2(r.position - Vector2.ONE * (2.0 + 2.0 * k), r.size + Vector2.ONE * (4.0 + 4.0 * k)), Color(0, 0, 0, 0.13), -12)
	for linea: Rect2 in [Rect2(r.position.x, r.position.y, 1, r.size.y), Rect2(r.end.x - 1.0, r.position.y, 1, r.size.y),
			Rect2(r.position.x, r.end.y - 4.0, r.size.x, 4)]:
		_rettangolo(linea, Color(0, 0, 0, 0.45 if linea.size.y > 4.0 else 0.32), -9)
	if labbro:
		var cima := Sprite2D.new()
		cima.centered = false
		cima.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(cima, "fondamenta", Rect2(0, 0, r.size.x, 3))
		cima.position = r.position
		cima.modulate = Color(1.6, 1.6, 1.65)
		cima.light_mask = Effetti.L_DAVANTI
		cima.z_index = -9
		add_child(cima)


func _sostegni() -> Array[Rect2]:
	# Ciò da cui può pendere qualcosa: blocchi di pietra e piattaforme.
	var r: Array[Rect2] = _rett_solidi.duplicate()
	for p: Array in (PIATTAFORME + PIATTAFORME_GALLERIA if livello.is_empty() else livello["piattaforme"]):
		r.append(Rect2(p[0], p[1], p[2], 12))
	return r


func _catena_al_soffitto(s: SpriteAnimato, sostegni: Array[Rect2]) -> void:
	# Gabbia e lampadario pendono da una catena che arriva al primo sostegno sopra o al soffitto, con un gancio
	# murato (0.1.48, revisione: prima un'asta che finiva a metà muro).
	var cima := s.position.y - s.piedi().y + 2.0
	var soffitto := 0.0 if s.position.x < CRIPTA else float(CIELO)
	if not livello.is_empty():
		soffitto = estensione().position.y
	elif s.position.y > SOTTO:
		soffitto = float(SOTTO)   # nel sotterraneo la volta è a SOTTO, non il cielo della cripta
	for b: Rect2 in sostegni:
		if b.end.y <= cima and b.position.x < s.position.x and b.end.x > s.position.x:
			soffitto = maxf(soffitto, b.end.y)
	Catena.disegna(self, PackedVector2Array([Vector2(s.position.x, soffitto + 4.0), Vector2(s.position.x, cima)]), s.z_index + 1)
	var gancio := Polygon2D.new()
	gancio.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, 5), Vector2(-3, 5)])
	gancio.color = Catena.STAFFA
	gancio.position = Vector2(s.position.x, soffitto)
	gancio.material = Catena.materiale()
	gancio.z_index = s.z_index + 1
	add_child(gancio)


func _appendi_edera(da_solido: int = 0) -> void:
	# L'edera pende da un bordo di pietra o da una piattaforma (0.1.48, revisione: ciuffi a metà muro, attaccati a
	# niente). Si alza fino al primo sostegno sopra (al massimo 160 px); le sagome in primo piano restano dove sono.
	var sostegni := _sostegni()
	_chiudi_blocchi_appesi(da_solido)   # anche gli architravi dei varchi fra le stanze di un livello (revisione 0.1.58)
	if livello.is_empty():   # pilastri e porte murate della stanza di prova
		_alza_pilastri(sostegni)
		_porte_senza_pavimento(sostegni)
		for x: float in [1290.0, 1452.0]:   # la terrazza (36 di spessore, larga 384) poggia su due pilastrini (revisione 0.1.49)
			_pilastrino(x, 420.0, PAVIMENTO)
	for n: Node in get_children():
		var s := n as SpriteAnimato
		if s != null and str(s._nome) in ["gabbia", "lampadario"]:
			_catena_al_soffitto(s, sostegni)
			continue
		if s == null or not str(s._nome).begins_with("rampicante") or s.is_in_group(GRUPPO_SAGOME):
			continue
		var cima := s.position.y - s.piedi().y
		var mezzo := float(s.dimensione().x) * 0.25
		var meglio := -INF
		for b: Rect2 in sostegni:
			if b.end.y <= cima + 2.0 and b.end.y >= cima - 160.0 and b.position.x < s.position.x + mezzo and b.end.x > s.position.x - mezzo:
				meglio = maxf(meglio, b.end.y)
		if meglio > -INF:
			s.position.y += meglio - cima


const MOSSI_DAL_VENTO := {"stendardo": 1.0, "stendardo_scudo": 0.7, "rampicante": 0.8, "rampicante_corto": 0.6,
		"gabbia": 0.5, "lampadario": 0.35}   # riga 58: quanto oscilla ognuno (le gabbie pesano di più dei drappi)


func _vento(radice: Node = self) -> void:
	# Riga 58 (issue #25 punto 10, "niente di fermo nel mondo"): drappi, edera, gabbie e lampadari mossi dall'aria.
	# Fuori dal gruppo del muro di fondo (avevano il materiale delle ombre dei muri, che si perde per loro).
	var n := 0
	for figlio: Node in radice.find_children("*", "SpriteAnimato", true, false):
		var s := figlio as SpriteAnimato
		var nome := str(s._nome)
		if not MOSSI_DAL_VENTO.has(nome) or s.is_in_group("mossi_dal_vento") or s.is_in_group(GRUPPO_SAGOME) or s.get_parent() is Parallax2D:
			continue
		var r := s.get_rect()   # anche l'edera capovolta pende dal bordo in alto del rettangolo: la cima resta ferma
		s.remove_from_group(MURO_FONDO)
		s.material = Effetti.materiale_vento(r.position.y, r.size.y, fmod(s.global_position.x * 0.031 + s.global_position.y * 0.017, TAU),
				float(MOSSI_DAL_VENTO[nome]))
		s.add_to_group("mossi_dal_vento")
		n += 1
	Rapporto.conta("mossi_dal_vento", n)


func _decorazioni() -> void:
	# Arredi (0.1.41): solo aspetto, niente corpi. Davanti al muro, dietro a personaggi e oggetti.
	for a: Array in ARREDI:
		_arredo(a[0], a[1], a[2], a[3])
	for x: float in [236.0, 716.0, 1124.0]:   # 1124: a 1052 stava dietro la piattaforma (revisione 0.1.49)
		_pilastri.append(Vector2(x, PAVIMENTO))
	var stendardi := [["stendardo", Vector2(336, 330)], ["stendardo_scudo", Vector2(628, 150)], ["stendardo", Vector2(912, 300)]]
	for voce: Array in stendardi:
		var s := _sprite(voce[0], voce[1], Effetti.L_SFONDO, -45)
		s.modulate = Color(0.8, 0.8, 0.86)
	# Candele sul ripiano di sinistra, con una piccola luce.
	_sprite("candele", Vector2(72, 393), Effetti.L_DAVANTI, 0)
	var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 90.0, 1.3, 50.0)
	lume.position = Vector2(72, 376)
	add_child(Ombra.luce(lume))
	_fiamma(Vector2(72, 376), 0.5)   # in cima al candelabro (0.1.45: alto 18 px, prima 29)


const Z_ARREDI := {"sarcofago": -24, "statua": -24, "libreria": -24, "piedistallo": -25, "gabbia": -30, "lampadario": -30,
		"rampicante": -44, "rampicante_corto": -44,
		# Riga 62c: gli arredi bassi del rifugio davanti al bordo del pavimento (a -22 il labbro della lastra li copriva).
		"panca": -8, "sgabello": -8, "barile_mele": -8, "cassetta_mele": -8, "secchio": -8, "incudine": -8, "candela_alta": -8}


func _arredo(foglio: String, dove: Vector2, maschera: int = Effetti.L_DAVANTI, z: int = 1000) -> void:
	# Un arredo (solo aspetto): stessi fogli, livelli di disegno e luci per la stanza di prova e i livelli costruiti.
	if z == 1000:
		z = Z_ARREDI.get(foglio, -22)
	var s := _sprite(foglio, dove, maschera, z)
	if str(foglio).begins_with("ossa"):
		s.add_to_group("ossa")   # riga 58: il ghoul che non ti ha visto ci si ferma a mangiare
	if str(foglio).begins_with("rampicante"):
		# Capovolta: folta sotto il bordo e sfrangiata in basso, come l'edera che pende (revisione 0.1.48: larga in
		# basso e piatta sembrava un cespuglio). La cella è ritagliata sul disegno: l'aggancio non cambia.
		s.flip_v = true
	if foglio == "lampadario":
		# Candele accese (revisione 0.1.48: erano spente) e la luce alla loro altezza, non sopra il lampadario.
		for dx: float in CANDELE_LAMPADARIO:
			_fiamma(dove + Vector2(dx, 31.0), 0.3)
		var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 120.0, 1.1, 50.0)
		lume.position = dove + Vector2(0, 26)
		add_child(Ombra.luce(lume))
	elif maschera == Effetti.L_SFONDO:
		s.modulate = Color(0.8, 0.8, 0.86)


func _luci(elenco: Array = TORCE) -> void:
	for dove: Vector2 in elenco:
		var nodo := Node2D.new()
		nodo.position = dove
		nodo.z_index = -30
		add_child(nodo)
		_sprite("torcia", Vector2.ZERO, Effetti.L_DAVANTI, 0, nodo)
		# Due luci per torcia: una per il muro di fondo (con le ombre), una per ciò che sta davanti.
		var muro := Effetti.luce(COLORE_FIAMMA, RAGGIO_TORCIA, ENERGIA_TORCIA, 90.0)
		muro.position = Vector2(0, -FIAMMA_TORCIA)
		muro.range_item_cull_mask = Effetti.L_SFONDO
		muro.shadow_item_cull_mask = Effetti.L_SFONDO
		Ombra.luce(muro)   # ombre corte dei corpi vicini
		nodo.add_child(muro)
		var davanti := Effetti.luce(COLORE_FIAMMA, RAGGIO_TORCIA, ENERGIA_TORCIA, 90.0)
		davanti.position = Vector2(0, -FIAMMA_TORCIA)
		davanti.range_item_cull_mask = Effetti.L_DAVANTI
		nodo.add_child(davanti)
		var fuoco := _fiamma(dove + Vector2(0, -FIAMMA_TORCIA), 1.0)
		_torce.append({"nodo": nodo, "muro": muro, "davanti": davanti, "fase": randf() * 10.0, "energia": ENERGIA_TORCIA,
				"fuoco": fuoco, "dove": dove + Vector2(0, -FIAMMA_TORCIA), "spenta": 0.0})


func _fiamma(dove: Vector2, grandezza: float) -> Array:
	var colori := Gradient.new()
	colori.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	colori.colors = PackedColorArray([Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.65, 0.2, 0.95), Color(0.85, 0.25, 0.08, 0.7), Color(0.4, 0.05, 0.02, 0.0)])
	# Alone caldo dietro la fiamma.
	var alone := Sprite2D.new()
	alone.texture = Effetti.texture_luce()
	alone.position = dove + Vector2(0, -3)
	alone.scale = Vector2.ONE * 0.3 * grandezza
	alone.modulate = Color(1.0, 0.55, 0.2, 0.55)
	alone.material = Effetti.materiale_luminoso()
	alone.light_mask = 0
	alone.z_index = -29
	add_child(alone)
	var f := CPUParticles2D.new()
	f.position = dove
	f.amount = maxi(12, Effetti.quantita(int(45 * grandezza)))   # riga 54: più particelle, più piccole
	f.lifetime = 0.5
	f.direction = Vector2.UP
	f.spread = 16.0
	f.initial_velocity_min = 14.0 * grandezza
	f.initial_velocity_max = 40.0 * grandezza
	f.gravity = Vector2(0, -30)
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 3.0 * grandezza
	# Riga 54 (revisione della scala ×2): a 3,6 px di gioco le scintille erano quadrettoni accanto ai pixel fini della torcia.
	f.scale_amount_min = 0.75
	f.scale_amount_max = 1.8 * grandezza
	f.color_ramp = colori
	f.material = Effetti.materiale_luminoso()
	f.light_mask = 0
	f.z_index = -29
	var scintille := Effetti.su_scheda_video(f)   # riga 58: sempre accese, sulla scheda video
	add_child(scintille)
	var pezzi: Array = [alone, scintille]
	if int(Dispositivo.profilo.get("bagliore", 1)) > 0:
		# Riga 56: la fiamma accende la foschia attorno (nebbia illuminata); spenta col bagliore (qualità bassa, caldo).
		var foschia := ColorRect.new()
		var lato := 260.0 * maxf(grandezza, 0.45)
		foschia.size = Vector2(lato, lato)
		foschia.position = dove - foschia.size * 0.5
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/foschia.gdshader")
		m.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
		m.set_shader_parameter("fase", fmod(dove.x * 0.013 + dove.y * 0.007, 1.0))
		m.set_shader_parameter("forza", 0.26 * minf(grandezza, 1.0) + 0.05)
		foschia.material = m
		foschia.light_mask = 0
		foschia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foschia.z_index = -29
		foschia.add_to_group("foschie")
		add_child(foschia)
		pezzi.append(foschia)
	return pezzi


func _oggetti() -> void:
	_cassa(Vector2(350, PAVIMENTO))
	_cassa(Vector2(770, PAVIMENTO))
	var barili := [
		["barile", Vector2(432, PAVIMENTO), 1], ["barile", Vector2(461, PAVIMENTO), 1], ["barile", Vector2(812, PAVIMENTO), 1],
		["barile_grande", Vector2(118, 392), 2], ["barile", Vector2(162, 392), 1],   # quello dell'alcova non c'è più: solido, chiudeva la risalita dal pilastro
	]
	for voce: Array in barili:
		var b := Rompibile.new()
		b.foglio = voce[0]
		b.vita = voce[2]
		b.position = voce[1]
		b.add_to_group("rompibili")
		add_child(b)


func _cassa(dove: Vector2) -> RigidBody2D:
	var cassa := RigidBody2D.new()
	cassa.collision_layer = Effetti.S_OGGETTI
	cassa.collision_mask = Effetti.S_MONDO | Effetti.S_PIATTAFORME | Effetti.S_OGGETTI
	cassa.lock_rotation = true
	cassa.mass = 6.0
	cassa.linear_damp = 1.5
	var attrito := PhysicsMaterial.new()
	attrito.friction = 0.9
	cassa.physics_material_override = attrito
	cassa.position = dove
	cassa.z_index = 1
	var misura := RectangleShape2D.new()
	misura.size = Vector2(34, 32)
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = Vector2(0, -16)
	cassa.add_child(forma)
	Ombra.aggiungi(cassa, _sprite("cassa", Vector2.ZERO, Effetti.L_DAVANTI, 0, cassa), 38.0)
	Effetti.occlusore(cassa, Rect2(-17, -32, 34, 32), false)   # niente ombra: strisce dalle torce
	cassa.add_to_group("casse")
	cassa.set_meta("materiale", "legno")
	add_child(cassa)
	return cassa


func _galleria() -> void:
	# Decorazioni.
	for x: float in [1495.0, 2382.0]:   # 1495: prima a 1530 dentro il forziere; 2382: fuori dal pozzo del montacarichi
		_pilastri.append(Vector2(x, PAVIMENTO))
	for voce: Array in [["stendardo", Vector2(1880, 300)], ["stendardo_scudo", Vector2(2560, 15)], ["stendardo", Vector2(2196, 330)]]:
		var s := _sprite(voce[0], voce[1], Effetti.L_SFONDO, -45)
		s.modulate = Color(0.8, 0.8, 0.86)

	# Grata dell'alcova: si apre dalla galleria con una leva (una scorciatoia per tornare indietro).
	var grata := _porta("porta_alcova", Vector2(1321, PAVIMENTO), Vector2(20, 60), Vector2(0, 64), "grata_bassa")
	var leva := Leva.new()
	leva.nome = "leva_alcova"
	leva.bersaglio = grata
	leva.position = Vector2(1400, PAVIMENTO)
	add_child(leva)
	meccanismi["leva_alcova"] = leva
	_forziere("forziere_alcova", Vector2(1262, PAVIMENTO), false)

	# Trappole lungo la galleria.
	var punte := Spuntoni.new()
	punte.position = Vector2(1632, PAVIMENTO)
	add_child(punte)
	meccanismi["spuntoni"] = punte
	var pendolo := Pendolo.new()
	pendolo.position = Vector2(1840, PAVIMENTO - 172)
	pendolo.pavimento = PAVIMENTO
	pendolo.fase = 0.4
	add_child(pendolo)
	meccanismi["pendolo"] = pendolo
	var balestra := Balestra.new()
	balestra.verso = -1
	balestra.position = Vector2(2104, PAVIMENTO - 24)
	add_child(balestra)
	meccanismi["balestra"] = balestra
	var piastra_freccia := _piastra("piastra_freccia", Vector2(2010, PAVIMENTO), "scatto", balestra)
	piastra_freccia.ritardo = 0.0

	# La torre: lastre che crollano verso la torre ovest (con un forziere), montacarichi verso il salone.
	for f: Array in FRAGILI:
		var lastra := PiattaformaFragile.new()
		lastra.nome = f[0]
		lastra.position = Vector2(float(f[1]) + PiattaformaFragile.LARGHEZZA * 0.5, float(f[2]))
		add_child(lastra)
		meccanismi[f[0]] = lastra
	_forziere("forziere_torre", Vector2(2150, 136), false)
	var montacarichi := PiattaformaMobile.new()
	montacarichi.position = Vector2(2320, PAVIMENTO)
	montacarichi.basso = PAVIMENTO
	montacarichi.alto = 120.0
	montacarichi.carrucola = 30.0
	add_child(montacarichi)
	meccanismi["montacarichi"] = montacarichi
	# La fessura del montacarichi nel pavimento: in basso lo spessore delle assi ci sta dentro (revisione 0.1.48: le assi
	# sembravano piantate nella pietra); quando sale resta il vano scuro, bordato di ferro.
	var mezzo_vano := PiattaformaMobile.LARGHEZZA * 0.5 + 2.0
	# Dentro si vede la pietra del vano che si perde nel buio (revisione 0.1.56: era un rettangolo quasi nero pieno).
	var vano := Rect2(montacarichi.position.x - mezzo_vano, PAVIMENTO - 1.0, mezzo_vano * 2.0, 11.0)
	var fondo_vano := Polygon2D.new()
	fondo_vano.polygon = PackedVector2Array([vano.position, Vector2(vano.end.x, vano.position.y), vano.end,
			Vector2(vano.position.x, vano.end.y)])
	var bordo_vano := Color(0.5, 0.48, 0.56)
	var fondo_scuro := Color(0.2, 0.19, 0.23)
	fondo_vano.vertex_colors = PackedColorArray([bordo_vano, bordo_vano, fondo_scuro, fondo_scuro])
	fondo_vano.texture = SpriteAnimato.foglio("fondamenta")["texture"]
	fondo_vano.uv = fondo_vano.polygon
	fondo_vano.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo_vano.material = Catena.materiale()
	fondo_vano.z_index = -8
	add_child(fondo_vano)
	_rettangolo(Rect2(vano.position.x, vano.position.y, vano.size.x, 1.0), Color(0.36, 0.35, 0.4), -8, Effetti.L_DAVANTI)
	for lato: float in [-mezzo_vano - 1.0, mezzo_vano]:
		_rettangolo(Rect2(montacarichi.position.x + lato, PAVIMENTO - 2.0, 1.0, 12.0), Color(0.3, 0.29, 0.33), -8, Effetti.L_DAVANTI)
	# Trave di legno con due carrucole di ferro, una per corda (0.1.48, revisione: prima una barra grigia liscia).
	var trave := Sprite2D.new()
	trave.centered = false
	trave.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(trave, "assi", Rect2(0, 0, 76, 8))
	trave.position = Vector2(2320 - 38, 22)
	trave.light_mask = Effetti.L_DAVANTI
	add_child(trave)
	for lato: float in [-1.0, 1.0]:   # mensoloni di pietra che reggono la trave
		var mensolone := Polygon2D.new()
		mensolone.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(5, 16), Vector2(-4, 16)])
		mensolone.texture = SpriteAnimato.foglio("fondamenta")["texture"]
		mensolone.uv = mensolone.polygon
		mensolone.modulate = Color(1.5, 1.5, 1.55)   # revisione 0.1.48: piccoli e bui, la trave sembrava appesa a niente
		mensolone.position = Vector2(2320 + lato * 34.0, 30)
		mensolone.light_mask = Effetti.L_DAVANTI
		add_child(mensolone)
	for x: float in [2320.0 - 26.0, 2320.0 + 26.0]:
		Catena.carrucola(self, Vector2(x, 31), 5.0)
	# Argano murato a sinistra: la corda passa sopra le due carrucole e scende a lui (revisione 0.1.48: le corde
	# finivano sulle carrucole e non si capiva come si muove il montacarichi).
	var argano := Vector2(2262, 82)
	var corda := Line2D.new()
	corda.width = 2.0
	corda.default_color = Color(0.3, 0.26, 0.21)
	corda.texture = PiattaformaMobile._corda()
	corda.texture_mode = Line2D.LINE_TEXTURE_TILE
	corda.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	corda.material = Catena.materiale()
	corda.points = PackedVector2Array([Vector2(2346, 26), Vector2(2294, 26), Vector2(2289, 31), argano + Vector2(0, -7)])
	add_child(corda)
	Catena.carrucola(self, argano, 7.0)
	var manovella := Line2D.new()
	manovella.width = 2.0
	manovella.default_color = Catena.FACCIA
	manovella.material = Catena.materiale()
	manovella.points = PackedVector2Array([argano, argano + Vector2(-9, 8), argano + Vector2(-13, 8)])
	add_child(manovella)

	# La sala: la cassa sulla balconata va spinta giù e poi sulla piastra, che tiene aperta la grata del tesoro.
	meccanismi["cassa_enigma"] = _cassa(Vector2(2566, 352))
	var grata_tesoro := _porta("porta_tesoro", Vector2(2696, PAVIMENTO), Vector2(20, 92), Vector2(0, -96), "grata")
	var piastra := _piastra("piastra_tesoro", Vector2(2400, PAVIMENTO), "tenuta", grata_tesoro)
	piastra.premuta.connect(func(da_cassa: bool) -> void:
		if da_cassa and not piastra.has_meta("risolto"):
			piastra.set_meta("risolto", true)
			Rapporto.conta("enigmi_risolti")
			Rapporto.evento("enigma", {"nome": "cassa"})
			get_tree().call_group("hud", "messaggio", "La grata resta alzata.", 2.0))
	_forziere("forziere_tesoro", Vector2(2810, PAVIMENTO), false)

	# Il salone: tre bracieri da accendere nell'ordine della tavoletta; si alza un gradino verso la nicchia
	# segreta, dove c'è il forziere d'oro.
	var gradino := _porta("gradino", Vector2(2808, 200), Vector2(48, 80), Vector2(0, -80), "")
	gradino.velocita = 70.0
	var enigma := EnigmaBracieri.new()
	enigma.position = Vector2(0, 120)
	enigma.posti = POSTI_BRACIERI
	enigma.tavoletta = Vector2(2412, -26)
	enigma.bersaglio = gradino
	add_child(enigma)
	meccanismi["bracieri"] = enigma
	_forziere("forziere_oro", Vector2(2662, -48), true)

	# Barili.
	for voce: Array in [["barile", Vector2(2150, 384), 1], ["barile", Vector2(2460, PAVIMENTO), 1],
			["barile", Vector2(2742, 120), 1], ["barile", Vector2(2752, PAVIMENTO), 1]]:   # nel salone uno piccolo: si scavalca
		var b := Rompibile.new()
		b.foglio = voce[0]
		b.vita = voce[2]
		b.position = voce[1]
		b.add_to_group("rompibili")
		add_child(b)


func _porta(nome: String, dove: Vector2, misura: Vector2, spostamento: Vector2, foglio: String) -> Porta:
	var p := Porta.new()
	p.nome = nome
	p.position = dove
	p.misura = misura
	p.spostamento = spostamento
	p.foglio = foglio
	p.z_index = -11              # scorre dietro la pietra (nel pavimento o nel muro)
	add_child(p)
	meccanismi[nome] = p
	if foglio.begins_with("grata"):
		_cornice_grata(dove, misura)
	return p


func _cornice_grata(dove: Vector2, misura: Vector2) -> void:
	# Una grata chiude un passaggio (0.1.48, revisione: prima era incollata al muro pieno): dietro c'è un
	# varco ad arco buio, ai lati stipiti di pietra, sopra un arco di conci. La grata scorre fra gli stipiti.
	var meta := misura.x * 0.5 + 7.0
	var alto := misura.y + 4.0
	# Se sopra la grata c'è un blocco di pietra che l'arco taglierebbe (revisione 0.1.49: tesoro del salone),
	# il varco è dritto e il blocco stesso fa da architrave.
	for b: Rect2 in _rett_solidi:
		if b.position.x < dove.x + meta and b.end.x > dove.x - meta and b.end.y >= dove.y - alto - 8.0 \
				and b.end.y <= dove.y - misura.y + 2.0:
			_cornice_dritta(dove, meta, dove.y - b.end.y)
			return
	var centro := Vector2(0, -alto + meta)
	var punti := PackedVector2Array([Vector2(meta, 0), Vector2(-meta, 0)])
	var colori := PackedColorArray([Color(0.16, 0.15, 0.19), Color(0.16, 0.15, 0.19)])
	for k in 13:
		var a := PI + PI * k / 12.0
		var p := centro + Vector2(cos(a), sin(a)) * meta
		punti.append(p)
		colori.append(Color(0.05, 0.045, 0.06))
	var varco := Polygon2D.new()
	varco.polygon = punti
	varco.vertex_colors = colori
	varco.position = dove
	varco.z_index = -13
	varco.light_mask = 0
	add_child(varco)
	for lato: float in [-1.0, 1.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 6, alto - meta + 2.0))
		stipite.position = dove + Vector2(lato * meta - (6.0 if lato < 0 else 0.0), -alto + meta - 2.0)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -10
		add_child(stipite)
	# Conci di pietra con la texture delle fondamenta, separati da giunti (prima una fascia piatta color pesca).
	var pietra: Texture2D = SpriteAnimato.foglio("fondamenta")["texture"]
	var conci := 7
	for k in conci:
		var a0 := PI + PI * k / conci + 0.03
		var a1 := PI + PI * (k + 1) / conci - 0.03
		var punti_concio := PackedVector2Array()
		for a: float in [a0, a1]:
			punti_concio.append(centro + Vector2(cos(a), sin(a)) * meta)
		for a: float in [a1, a0]:
			punti_concio.append(centro + Vector2(cos(a), sin(a)) * (meta + 6.0))
		var concio := Polygon2D.new()
		concio.polygon = punti_concio
		concio.texture = pietra
		concio.uv = punti_concio
		concio.position = dove
		concio.z_index = -10
		concio.light_mask = Effetti.L_DAVANTI
		add_child(concio)


func _cornice_dritta(dove: Vector2, meta: float, alto: float) -> void:
	# Varco dritto sotto un blocco di pietra: buio dietro e stipiti fino al blocco, che fa da architrave.
	var varco := Polygon2D.new()
	varco.polygon = PackedVector2Array([Vector2(meta, 0), Vector2(-meta, 0), Vector2(-meta, -alto), Vector2(meta, -alto)])
	varco.vertex_colors = PackedColorArray([Color(0.16, 0.15, 0.19), Color(0.16, 0.15, 0.19), Color(0.05, 0.045, 0.06), Color(0.05, 0.045, 0.06)])
	varco.position = dove
	varco.z_index = -13
	varco.light_mask = 0
	add_child(varco)
	for lato: float in [-1.0, 1.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 6, alto))
		stipite.position = dove + Vector2(lato * meta - (6.0 if lato < 0 else 0.0), -alto)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -10
		add_child(stipite)


func _piastra(nome: String, dove: Vector2, modo: String, bersaglio: Node) -> Piastra:
	var p := Piastra.new()
	p.nome = nome
	p.modo = modo
	p.bersaglio = bersaglio
	p.position = dove
	add_child(p)
	meccanismi[nome] = p
	return p


func _forzieri_a_caso() -> void:
	# Due forzieri senza storia, solo oggetti a caso: a ogni sogno ognuno può essere un mimic.
	var caso := RandomNumberGenerator.new()
	caso.seed = int(Memoria.sogni) * 104729 + 17
	for voce: Array in [["forziere_cripta", Vector2(724, 290)], ["forziere_galleria", Vector2(1544, PAVIMENTO)]]:
		var f := _forziere(voce[0], voce[1], false, true)
		f.mimic = caso.randf() < Bottino.MIMIC_PROBABILITA


func sveglia_mimic(f: Forziere) -> Nemico:
	# Un forziere che era un mimic: al suo posto un nemico che si sveglia aprendo la bocca.
	var n := Nemico.new()
	n.tipo = "mimic"
	n.id_posto = "mimic:" + f.nome
	n.verso = 1 if is_instance_valid(giocatore) and giocatore.global_position.x > f.global_position.x else -1
	n.position = f.position
	n.ondata = ondata
	n.rialzato = true   # parte dall'animazione di risveglio (la bocca che si spalanca)
	n.add_to_group("nemici")
	add_child(n)
	return n


func _forziere(nome: String, dove: Vector2, oro: bool, casuale: bool = false) -> Forziere:
	var f := Forziere.new()
	f.nome = nome
	f.oro = oro
	f.casuale = casuale
	f.position = dove
	add_child(f)
	meccanismi[nome] = f
	return f


func _nemici() -> void:
	# Le nemesi che il sogno ricorda prendono il posto dei nemici dello stesso tipo
	# (prima quelli svegli, che s'incontrano a viso aperto).
	var da_mettere := {}
	for tipo: String in Nemico.TIPI:
		da_mettere[tipo] = Memoria.nemesi_per(tipo)
	_nemico("scheletro", Vector2(940, PAVIMENTO), false, -1, da_mettere)
	_nemico("scheletro", Vector2(640, PAVIMENTO), true, -1, da_mettere)
	# Il mago della balconata sta lontano dal forziere (prima ci stava davanti, dentro il forziere);
	# l'id resta quello di prima, così i veterani di quel posto non si perdono.
	_nemico("mago", Vector2(656, 290), false, -1, da_mettere, "mago@700,290")
	# Galleria: uno scheletro e un pipistrello addormentati sotto la terrazza, un saltatore sullo scalino
	# della torre, un bestione nella sala, un arciere sulla balconata e un pipistrello appeso sotto di lei,
	# un mago nel salone.
	# Steso a terra lontano dal forziere (prima ci stava sopra); l'id resta quello di prima per i veterani.
	_nemico("scheletro", Vector2(1462, PAVIMENTO), true, -1, da_mettere, "scheletro@1480,%d" % roundi(PAVIMENTO))
	_nemico("pipistrello", Vector2(1420, 434), true, -1, da_mettere)
	_nemico("saltatore", Vector2(2048, 312), false, -1, da_mettere)
	_nemico("bestione", Vector2(2500, PAVIMENTO), false, -1, da_mettere)
	_nemico("arciere", Vector2(2622, 352), false, -1, da_mettere)
	_nemico("pipistrello", Vector2(2590, 398), true, -1, da_mettere)
	_nemico("mago", Vector2(2610, 120), false, -1, da_mettere)
	_nemici_sotto()


func _nemici_sotto() -> void:
	# Nel sotterraneo: uno scheletro che dorme nella camera ovest e un pipistrello appeso nella camera est;
	# un granchio gigante sveglio sulla riva est, un pesce abissale nel fondo della vasca e una medusa vicino
	# alla riva est (riga 11a). Non tornano con le ondate e non contano per finirle (vedi nemici_vivi).
	for voce: Array in [["scheletro", Vector2(510, PAVIMENTO_SOTTO), -1, true], ["pipistrello", Vector2(1150, 636), 1, true],
			["granchio", Vector2(1108, PAVIMENTO_SOTTO), -1, false], ["pesce", Vector2(840, 1206), 1, false],
			["medusa", Vector2(1000, 1122), -1, false]]:
		var n := _nemico(voce[0], voce[1], voce[3], voce[2], {}, "sotto:" + String(voce[0]))
		n.set_meta("sotterraneo", true)


func _nemico(tipo: String, dove: Vector2, addormentato: bool, verso: int, nemesi_libere: Dictionary = {},
		id: String = "") -> Nemico:
	var n := Nemico.new()
	if id == "":
		id = "%s@%d,%d" % [tipo, roundi(dove.x), roundi(dove.y)]
	if not id.begins_with("sotto:") and not _posti.any(func(q: Dictionary) -> bool: return q["id"] == id):
		# quelli del sotterraneo non tornano con le ondate; chi rinasce in un'ondata è già nell'elenco
		_posti.append({"tipo": tipo, "dove": dove, "dorme": addormentato, "verso": verso, "id": id})
	n.id_posto = id
	var libere: Array = nemesi_libere.get(tipo, [])
	if not libere.is_empty():
		n.nemesi = (libere.pop_front() as Dictionary).duplicate()
		addormentato = false  # una nemesi non dorme: ti aspetta
	n.tipo = tipo
	n.dorme = addormentato
	n.verso = verso
	n.position = dove
	n.ondata = ondata
	n.add_to_group("nemici")
	n.rialzato = ondata > 1
	add_child(n)
	return n


# ------------------------------------------------------------------ sotterraneo
