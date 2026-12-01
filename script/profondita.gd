class_name Profondita
extends RefCounted
# Riga 55 (issue #25, profondità del mondo): gli strati lontani dietro il muro di fondo, ognuno con la sua velocità.
# Regole studiate (solo come riferimento): i lontani scorrono lenti, sono più sbiaditi, meno contrastati e tendono al
# colore della nebbia (prospettiva atmosferica); il più lontano è sfocato; fra uno strato e l'altro una fascia di nebbia,
# così nessuno sembra incollato sull'altro (Massé, Dead Cells: "i colori dello sfondo sfumano uno nell'altro senza
# stacchi"). I pezzi sono fogli resi da modelli 3D (pilastri, sarcofagi, ossa, rocce, statue).
#
# Uno strato = {"scorre": velocità rispetto al gioco (0-1), "giro": [largo, alto] della tessera che si ripete, "fogli": [nomi],
# "passo": px fra un pezzo e l'altro, "alto": quota dei piedi rispetto al fondo della tessera, "scala": grandezza, "nebbia": 0-1 quanto va verso il colore
# della nebbia, "sfoca": raggio della sfocatura in pixel del foglio}. Il primo strato dell'elenco è il più lontano.

const STRATI := [
	{"scorre": 0.18, "giro": [1680, 210], "fogli": ["rocce", "statua", "rocce"], "passo": 210.0, "alto": -4.0, "scala": 2.6, "nebbia": 0.82, "sfoca": 2.4},
	{"scorre": 0.32, "giro": [1520, 240], "fogli": ["pilastro", "pilastro", "statua"], "passo": 170.0, "alto": -10.0, "scala": 1.45, "nebbia": 0.66, "sfoca": 1.5},
	{"scorre": 0.48, "giro": [1380, 270], "fogli": ["pilastro", "sarcofago", "pilastro", "ossa_mucchio"], "passo": 150.0, "alto": -18.0, "scala": 1.2, "nebbia": 0.5, "sfoca": 0.8},
	{"scorre": 0.66, "giro": [1240, 300], "fogli": ["pilastro", "statua", "pilastro", "rocce"], "passo": 130.0, "alto": -26.0, "scala": 1.0, "nebbia": 0.34, "sfoca": 0.0},
]
const BUIO := Color(0.03, 0.03, 0.06)
static var _sfocatura: Shader
static var _texture_bianca: ImageTexture


static func costruisci(genitore: Node, e: Rect2, nebbia: Color, strati: Array = STRATI) -> Array[Parallax2D]:
	# Il cielo (gradiente dal buio al colore della nebbia) e gli strati sopra, dal più lontano al più vicino. Ogni strato è una
	# tessera ("giro": larghezza, altezza) con pochi pezzi e la sua fascia di nebbia ai piedi, ripetuta da Parallax2D in tutte e
	# due le direzioni (repeat_size): da ogni finestra e da ogni arco, a qualunque quota, si vedono gallerie lontane una sopra
	# l'altra, con una ventina di nodi in tutto.
	var fatti: Array[Parallax2D] = []
	var cielo := Parallax2D.new()
	cielo.scroll_scale = Vector2(0.1, 0.4)
	cielo.z_index = -110
	genitore.add_child(cielo)
	var fondo := Polygon2D.new()
	fondo.polygon = PackedVector2Array([Vector2(e.position.x - 600, e.position.y - 600), Vector2(e.end.x + 600, e.position.y - 600),
			Vector2(e.end.x + 600, e.end.y + 400), Vector2(e.position.x - 600, e.end.y + 400)])
	var basso := BUIO.lerp(nebbia, 0.45)
	fondo.vertex_colors = PackedColorArray([BUIO, BUIO, basso, basso])
	fondo.material = Effetti.materiale_piatto()
	fondo.light_mask = 0
	cielo.add_child(fondo)
	fatti.append(cielo)
	for i in strati.size():
		var d: Dictionary = strati[i]
		var giro: Vector2 = Vector2(d["giro"][0], d["giro"][1])
		var strato := Parallax2D.new()
		strato.scroll_scale = Vector2(float(d["scorre"]), lerpf(0.5, 0.9, float(d["scorre"])))
		strato.repeat_size = giro
		strato.repeat_times = 1   # la tessera si rimette sotto la vista da sola: una copia per lato basta (anche col campo largo)
		strato.z_index = -108 + i * 2
		strato.set_meta("nebbia", float(d["nebbia"]))
		genitore.add_child(strato)
		var fogli: Array = d["fogli"]
		var materiale := _materiale(float(d["sfoca"]))
		strato.set_meta("materiale", materiale)
		# Fascia di nebbia ai piedi dei pezzi (prima dei pezzi: sta dietro le loro basi più chiare, davanti al cielo).
		var velo := Polygon2D.new()
		# Bordo alto ondulato (niente fasce dritte da un lato all'altro): sale e scende piano lungo la tessera.
		var punti := PackedVector2Array()
		var colori := PackedColorArray()
		var c := Color(nebbia.lerp(BUIO, 0.55), 0.0)
		var c2 := Color(c, 0.25 + 0.25 * float(d["nebbia"]))
		var passi := 12
		for j in passi + 1:
			var px := giro.x * float(j) / float(passi)
			var onda := sin(float(j) / float(passi) * TAU * 2.0 + float(i)) * 22.0 + sin(float(j) * 1.7 + float(i) * 3.0) * 10.0
			punti.append(Vector2(px, giro.y - 120.0 + onda))
			colori.append(c)
		punti.append(Vector2(giro.x, giro.y))
		punti.append(Vector2(0, giro.y))
		colori.append(c2)
		colori.append(c2)
		velo.polygon = punti
		velo.vertex_colors = colori
		velo.material = Effetti.materiale_piatto()
		velo.light_mask = 0
		strato.add_child(velo)
		# Pavimento della galleria lontana: i pezzi poggiano su qualcosa (con la mappa a gradiente del suo strato).
		var piano := Polygon2D.new()
		var sotto := float(d["alto"]) + 2.0
		piano.polygon = PackedVector2Array([Vector2(0, giro.y + sotto), Vector2(giro.x, giro.y + sotto), Vector2(giro.x, giro.y + sotto + 9.0),
				Vector2(0, giro.y + sotto + 9.0)])
		piano.material = materiale
		piano.texture = _bianco()
		piano.light_mask = 0
		strato.add_child(piano)
		var k := 0
		var x := fmod(float(i) * 57.0, float(d["passo"]) * 0.5)
		while x < giro.x - float(d["passo"]) * 0.4:
			var s := SpriteAnimato.new()
			s.carica(String(fogli[k % fogli.size()]))
			s.position = Vector2(x, giro.y + float(d["alto"]) + (k % 3) * 6.0)
			s.scale = s.scala_base * float(d["scala"]) * (1.0 + (k % 2) * 0.12)
			if String(fogli[k % fogli.size()]) == "pilastro":
				# I pilastri vanno da una tessera all'altra: colonnati che salgono senza teste mozze nel vuoto.
				s.position.y = giro.y + float(d["alto"])
				s.scale.y = s.scala_base.y * (giro.y + 8.0) / float(s.dimensione().y)
			s.flip_h = k % 2 == 1
			s.material = materiale
			s.light_mask = 0
			s.set_process(false)
			strato.add_child(s)
			x += float(d["passo"]) * (0.8 + 0.4 * float((k * 7) % 5) / 4.0)
			k += 1
		# Riga 58 (vita lontana): negli strati di mezzo un corvo attraversa la tessera ogni tanto, sbiadito come lo strato.
		if i == 1 or i == 2:
			var corvo := SpriteAnimato.new()
			corvo.carica("corvo")
			corvo.material = materiale
			corvo.light_mask = 0
			corvo.scale = corvo.scala_base * (0.8 if i == 1 else 1.0)
			corvo.position = Vector2(-30.0, giro.y * (0.35 + 0.15 * float(i)))
			strato.add_child(corvo)
			corvo.riproduci("vola")
			corvo.add_to_group("vita_lontana")
			var volo := corvo.create_tween().set_loops()
			volo.tween_property(corvo, "position:x", giro.x + 30.0, 16.0 + 6.0 * float(i))
			volo.tween_property(corvo, "position:x", -30.0, 0.0)
			volo.tween_interval(4.0 + 3.0 * float(i))
		# Raggi di luce fredda che passano fra uno strato e l'altro (uno per tessera, negli strati pari): additivi, tenui.
		if i % 2 == 0:
			var raggio := Polygon2D.new()
			var x0 := giro.x * (0.35 + 0.2 * float(i))
			raggio.polygon = PackedVector2Array([Vector2(x0, 0), Vector2(x0 + 26.0, 0), Vector2(x0 - 30.0, giro.y), Vector2(x0 - 100.0, giro.y)])
			var chiaro := Color(nebbia.lerp(Color.WHITE, 0.5), 0.07 + 0.03 * float(i))
			raggio.vertex_colors = PackedColorArray([chiaro, chiaro, Color(chiaro, 0.0), Color(chiaro, 0.0)])
			var somma := CanvasItemMaterial.new()
			somma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			somma.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
			raggio.material = somma
			raggio.light_mask = 0
			strato.add_child(raggio)
		fatti.append(strato)
	colora(fatti, nebbia)
	return fatti


static func colora(fatti: Array, nebbia: Color) -> void:
	# Mappa a gradiente (Massé, Dead Cells: sfondi in scala di grigi ricolorati): la luminosità del pezzo va da "ombra" a
	# "luce". Più lo strato è lontano, più tutti e due tendono al colore della nebbia e al blu, e meno sono distanti fra loro
	# (meno contrasto). La stanza la richiama quando cambia il colore della zona.
	for strato: Node in fatti:
		if not strato.has_meta("materiale"):
			continue
		var c := colori_per(nebbia, float(strato.get_meta("nebbia")))
		var m := strato.get_meta("materiale") as ShaderMaterial
		m.set_shader_parameter("ombra", c[0])
		m.set_shader_parameter("luce", c[1])


static func _bianco() -> ImageTexture:
	# Il pavimento passa dallo stesso shader dei pezzi: serve una texture piena, la sua luminosità sceglie il tono.
	if _texture_bianca == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.34, 0.34, 0.34))   # luminosità del pavimento nella mappa a gradiente
		_texture_bianca = ImageTexture.create_from_image(img)
	return _texture_bianca


static func colori_per(nebbia: Color, quanto: float) -> Array[Color]:
	# Prospettiva atmosferica: vicino = scuro e contrastato, lontano = sbiadito, chiaro, verso la nebbia e il blu.
	var q := clampf(quanto, 0.0, 1.0)
	var blu := nebbia.lerp(Color(0.5, 0.58, 0.82), 0.45)
	var ombra := BUIO.lerp(blu, 0.03 + 0.34 * q)
	var luce := Color(0.22, 0.22, 0.27).lerp(blu * 0.58, q)
	return [ombra, luce]


static func _materiale(raggio: float) -> ShaderMaterial:
	# Sfocatura leggera (cinque campioni, solo con raggio > 0) e mappa a gradiente; trasparenza dal foglio.
	if _sfocatura == null:
		_sfocatura = Shader.new()
		_sfocatura.code = """shader_type canvas_item;
render_mode unshaded;
uniform float raggio = 0.0;
uniform vec4 ombra : source_color = vec4(0.05, 0.05, 0.08, 1.0);
uniform vec4 luce : source_color = vec4(0.4, 0.42, 0.55, 1.0);
void fragment() {
	vec2 p = TEXTURE_PIXEL_SIZE * raggio;
	vec4 somma = texture(TEXTURE, UV) * 0.36;
	somma += texture(TEXTURE, UV + vec2(p.x, 0.0)) * 0.16;
	somma += texture(TEXTURE, UV - vec2(p.x, 0.0)) * 0.16;
	somma += texture(TEXTURE, UV + vec2(0.0, p.y)) * 0.16;
	somma += texture(TEXTURE, UV - vec2(0.0, p.y)) * 0.16;
	float a = somma.a;
	vec3 colore = a > 0.001 ? somma.rgb / a : vec3(0.0);
	float l = clamp(dot(colore, vec3(0.3, 0.55, 0.15)) * 1.3, 0.0, 1.0);
	COLOR = vec4(mix(ombra.rgb, luce.rgb, l), a);
}"""
	var m := ShaderMaterial.new()
	m.shader = _sfocatura
	m.set_shader_parameter("raggio", raggio)
	return m
