class_name Effetti
extends RefCounted
# Piccoli aiuti per luci, scintille e polvere, usati da giocatore, nemici, oggetti e stanza.

# Strati della fisica (gli stessi nomi di project.godot).
const S_MONDO := 1
const S_PIATTAFORME := 2
const S_GIOCATORE := 4
const S_NEMICI := 8
const S_OGGETTI := 16
const S_COLPI_GIOCATORE := 32
const S_COLPI_NEMICI := 64
const S_BERSAGLI := 128
const S_BERSAGLIO_GIOCATORE := 256

# Maschere delle luci: il muro di fondo riceve le ombre, ciò che sta davanti no.
const L_SFONDO := 1
const L_DAVANTI := 2

static var _contorni := {}
static var _muro: ShaderMaterial
static var _luce: GradientTexture2D
static var _luminoso: CanvasItemMaterial
static var _piatto: CanvasItemMaterial
static var _sfuma: Gradient
static var fattore_regia := 1.0   # rallentatore della telecamera da regista (vedi Regia.rallenta): 1 = nessuno

# Materiali dei colpi (0.1.43): schizzi e scintille diversi per ciò che si colpisce (vedi impatto).
const MATERIALI := ["ossa", "carne", "stoffa", "metallo", "pietra", "legno"]
# Due strati per materiale: [colore, quanti, velocità, durata, gravità, luminoso, grandezza, apertura, verso]
# verso: 1 = nella direzione del colpo, -1 = indietro verso chi colpisce, 0 = tutto attorno (verso l'alto).
const IMPATTI := {
	"ossa": [
		[Color(0.9, 0.86, 0.72), 7, 130.0, 0.38, 380.0, false, 1.5, 75.0, 1],       # schegge color osso
		[Color(0.74, 0.7, 0.62, 0.6), 6, 38.0, 0.55, -6.0, false, 1.8, 140.0, 0],    # polverina
	],
	"carne": [
		[Color(0.56, 0.05, 0.08), 9, 125.0, 0.5, 560.0, false, 1.6, 62.0, 1],       # schizzi che cadono
		[Color(0.34, 0.03, 0.06), 4, 60.0, 0.45, 620.0, false, 2.2, 120.0, 1],      # gocce più scure e grosse
	],
	"stoffa": [
		[Color(0.4, 0.32, 0.4), 7, 50.0, 0.9, 75.0, false, 2.0, 110.0, 1],          # brandelli lenti, color malva spento
		[Color(0.5, 0.44, 0.46, 0.5), 6, 30.0, 0.7, -14.0, false, 2.2, 150.0, 0],   # polvere
	],
	"metallo": [
		[Color(1.0, 0.86, 0.4), 6, 230.0, 0.28, 430.0, true, 1.0, 80.0, -1],        # scintille gialle, poche e sottili
		[Color(1.0, 0.52, 0.16), 4, 160.0, 0.34, 380.0, true, 1.0, 140.0, -1],      # arancio
	],
	"pietra": [
		[Color(0.58, 0.57, 0.62), 7, 115.0, 0.42, 460.0, false, 1.6, 80.0, 1],      # schegge grigie
		[Color(0.5, 0.5, 0.52, 0.55), 7, 34.0, 0.7, -8.0, false, 2.3, 150.0, 0],    # polvere
	],
	"legno": [
		[Color(0.5, 0.33, 0.18), 8, 125.0, 0.44, 430.0, false, 1.7, 80.0, 1],       # schegge marroni
		[Color(0.7, 0.53, 0.33), 3, 90.0, 0.4, 450.0, false, 1.3, 100.0, 1],        # schegge chiare di taglio
	],
}


static func texture_luce() -> Texture2D:
	# Alone rotondo che sfuma: è la forma di ogni luce del gioco.
	if _luce == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 0.65, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1), Color(0.55, 0.55, 0.55), Color(0.16, 0.16, 0.16), Color(0, 0, 0)])
		_luce = GradientTexture2D.new()
		_luce.gradient = g
		_luce.width = 128
		_luce.height = 128
		_luce.fill = GradientTexture2D.FILL_RADIAL
		_luce.fill_from = Vector2(0.5, 0.5)
		_luce.fill_to = Vector2(1.0, 0.5)
	return _luce


static var _vento: Shader


static func materiale_vento(cima: float, alto: float, fase: float, forza: float = 1.0) -> ShaderMaterial:
	# Riga 58: drappi, edera, gabbie e lampadari mossi dall'aria. La cima resta ferma, il fondo oscilla piano (due onde
	# lente sommate, mai uguali fra un oggetto e l'altro). Le luci e le normali del foglio restano come prima.
	if _vento == null:
		_vento = Shader.new()
		_vento.code = """shader_type canvas_item;
uniform float cima = 0.0;
uniform float alto = 32.0;
uniform float fase = 0.0;
uniform float forza = 1.0;
void vertex() {
	float giu = clamp((VERTEX.y - cima) / max(alto, 1.0), 0.0, 1.0);
	float onda = sin(TIME * 1.1 + fase) * 0.7 + sin(TIME * 2.3 + fase * 1.7) * 0.3;
	VERTEX.x += onda * forza * 2.2 * giu * giu;
}"""
	var m := ShaderMaterial.new()
	m.shader = _vento
	m.set_shader_parameter("cima", cima)
	m.set_shader_parameter("alto", alto)
	m.set_shader_parameter("fase", fase)
	m.set_shader_parameter("forza", forza)
	return m


static func su_scheda_video(cpu: CPUParticles2D) -> GPUParticles2D:
	# Riga 58 (issue #27): le particelle d'ambiente che restano sempre accese le muove la scheda video. Si configurano come
	# prima su un CPUParticles2D (più comodo) e il motore le traduce (convert_from_particles: quantità, vita, direzione,
	# colori, scale, texture); qui si portano anche posto, nome, materiale e strati di luce. Le esplosioni brevi restano
	# sul processore (poche particelle per pochi istanti).
	var g := GPUParticles2D.new()
	g.convert_from_particles(cpu)
	if not String(cpu.name).is_empty():
		g.name = cpu.name
	g.position = cpu.position
	g.z_index = cpu.z_index
	g.material = cpu.material
	g.light_mask = cpu.light_mask
	g.emitting = cpu.emitting
	cpu.free()
	return g


static func materiale_luminoso() -> CanvasItemMaterial:
	# Per ciò che brilla al buio (fiamme, scintille, magie): non risente dell'oscurità.
	if _luminoso == null:
		_luminoso = CanvasItemMaterial.new()
		_luminoso.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		_luminoso.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return _luminoso


static func materiale_piatto() -> CanvasItemMaterial:
	if _piatto == null:
		_piatto = CanvasItemMaterial.new()
		_piatto.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _piatto


static func sfumatura() -> Gradient:
	if _sfuma == null:
		_sfuma = Gradient.new()
		_sfuma.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
		_sfuma.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	return _sfuma


static func quantita(base: int) -> int:
	var fattore: float = Dispositivo.profilo.get("particelle", 1.0)
	return maxi(1, roundi(base * fattore))


static var _punto: ImageTexture


static func punto_tondo() -> ImageTexture:
	# Un granello tondo e sfumato ai bordi, 6×6 px (bianco: lo colora la particella).
	if _punto == null:
		var img := Image.create(6, 6, false, Image.FORMAT_RGBA8)
		for y in 6:
			for x in 6:
				var d := Vector2(x - 2.5, y - 2.5).length() / 3.0
				img.set_pixel(x, y, Color(1, 1, 1, clampf(1.3 - d * 1.3, 0.0, 1.0)))
		_punto = ImageTexture.create_from_image(img)
	return _punto


static func scoppio(genitore: Node, dove: Vector2, colore: Color, quanti: int, velocita: float,
		durata: float = 0.4, gravita: float = 300.0, luminoso: bool = true, grandezza: float = 1.0,
		direzione: Vector2 = Vector2.UP, apertura: float = 180.0) -> CPUParticles2D:
	# Getto di particelle che si spegne da solo (scintille, schegge, polvere).
	var p := CPUParticles2D.new()
	p.position = dove
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = quantita(quanti)
	p.lifetime = durata
	p.direction = direzione
	p.spread = apertura
	p.initial_velocity_min = velocita * 0.35
	p.initial_velocity_max = velocita
	p.gravity = Vector2(0.0, gravita)
	# Controllo da capo (riga 11a): granelli tondi, non quadratini. Il punto è largo 6 px: la scala lo riporta alla
	# grandezza di prima (1-2 px per grandezza 1).
	p.texture = punto_tondo()
	p.scale_amount_min = grandezza * 0.25
	p.scale_amount_max = grandezza * 0.5
	p.color = colore
	p.color_ramp = sfumatura()
	p.material = materiale_luminoso() if luminoso else materiale_piatto()
	p.light_mask = 0
	p.z_index = 20
	genitore.add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p


static func materiale_di(nodo: Object) -> String:
	# Di cosa è fatto ciò che si colpisce: metodo materiale(), poi meta "materiale", altrimenti pietra.
	if nodo != null and is_instance_valid(nodo):
		var m := ""
		if nodo.has_method("materiale"):
			m = String(nodo.call("materiale"))
		elif nodo.has_meta("materiale"):
			m = String(nodo.get_meta("materiale"))
		if MATERIALI.has(m):
			return m
	return "pietra"


static func impatto(genitore: Node, dove: Vector2, materiale: String, verso: float, forza: float = 1.0) -> void:
	# Schizzi e scintille di un colpo andato a segno: ogni materiale si riconosce subito (ossa = schegge chiare,
	# carne = schizzi scuri che cadono, stoffa = brandelli lenti, metallo = scintille, pietra = schegge grigie
	# e polvere, legno = schegge marroni). "verso" = direzione del colpo (+1 / -1); forza 1 = colpo normale.
	if genitore == null or not is_instance_valid(genitore):
		return
	var strati: Array = IMPATTI.get(materiale, IMPATTI["pietra"])
	var lato := 1.0 if verso >= 0.0 else -1.0
	for s: Array in strati:
		var v := int(s[8])
		var dir := Vector2(lato * v, -0.45).normalized() if v != 0 else Vector2(lato * 0.3, -1.0).normalized()
		scoppio(genitore, dove, s[0], maxi(1, roundi(float(s[1]) * forza)), float(s[2]) * (0.8 + 0.2 * forza),
				float(s[3]), float(s[4]), bool(s[5]), float(s[6]), dir, float(s[7]))


static func cenere(genitore: Node, dove: Vector2, quanta: int = 24) -> void:
	# Fiocchi grigio scuro che salgono piano e svaniscono: la dissoluzione dell'esecuzione. Nascono su tutta
	# la sagoma di un corpo (non in un mucchietto) e a più riprese.
	if genitore == null or not is_instance_valid(genitore):
		return
	for strato: Array in [[Color(0.5, 0.48, 0.51, 0.95), quanta, 26.0, 1.5, -22.0, 1.8, 45.0],
			[Color(0.28, 0.27, 0.3, 0.9), maxi(1, quanta / 2), 14.0, 1.7, -12.0, 2.4, 70.0]]:
		var p := scoppio(genitore, dove, strato[0], strato[1], strato[2], strato[3], strato[4], false, strato[5], Vector2.UP, strato[6])
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(8.0, 15.0)
		p.explosiveness = 0.35


static func velocita_base() -> float:
	# Velocità del gioco scelta in Accessibilità (1 = normale). Nelle prove resta sempre 1.
	if Dispositivo.bot_attivo and Bot.spettatore and not Dispositivo.in_prova:
		return 2.0   # riga 34: bot spettatore, a velocità doppia
	if Dispositivo.in_prova or Dispositivo.bot_attivo:
		return 1.0
	return clampf(Impostazioni.leggi("acc/velocita"), 0.5, 1.0)


static func applica_velocita() -> void:
	Engine.time_scale = velocita_base() * fattore_regia


static func fermo_immagine(nodo: Node, durata: float) -> void:
	# Un istante di "fermo" quando un colpo va a segno: dà peso all'impatto (spento con "meno lampi").
	var base := velocita_base()
	if Dispositivo.in_prova or Engine.time_scale < base or Impostazioni.leggi("acc/meno_lampi"):
		return
	Engine.time_scale = 0.05
	await nodo.get_tree().create_timer(durata, true, false, true).timeout
	applica_velocita()   # torna alla velocità giusta, rallentatore della regia compreso


static func occlusore(genitore: Node, rett: Rect2, fa_ombra: bool = true) -> LightOccluder2D:
	# Sagoma che proietta ombra sul muro di fondo. fa_ombra = false: il nodo c'è ma non fa ombra
	# (personaggi e nemici: le loro ombre erano lunghe strisce che partivano dalle torce).
	var forma := OccluderPolygon2D.new()
	forma.polygon = PackedVector2Array([
		rett.position, Vector2(rett.end.x, rett.position.y), rett.end, Vector2(rett.position.x, rett.end.y),
	])
	var o := LightOccluder2D.new()
	o.occluder = forma
	o.occluder_light_mask = L_SFONDO if fa_ombra else 0
	o.sdf_collision = fa_ombra   # solo muri e pilastri fanno ombra sul muro di fondo (vedi materiale_muro)
	genitore.add_child(o)
	return o


static func materiale_muro() -> ShaderMaterial:
	# Muro di fondo con ombre corte e sfumate (0.1.32). Le ombre del motore arrivavano fino al bordo
	# della luce: coni neri dalla torcia al soffitto (spente nella 0.1.28). Qui la luce cerca l'ostacolo
	# verso la fiamma nel campo di distanze degli occlusori (SDF): l'ombra c'è solo vicino a muri e
	# pilastri e sparisce entro "lunghezza" pixel, con il bordo che si sfuma allontanandosi.
	if _muro == null:
		var s := Shader.new()
		s.code = """
shader_type canvas_item;
uniform float lunghezza = 56.0;   // 0 = niente ombre
uniform float morbidezza = 4.0;   // più basso = bordo più sfumato
uniform float forza = 0.85;
uniform int passi = 10;
void light() {
	float cNdotL = max(0.0, dot(NORMAL, LIGHT_DIRECTION));
	vec4 luce = vec4(LIGHT_COLOR.rgb * COLOR.rgb * LIGHT_ENERGY * cNdotL, LIGHT_COLOR.a);   // la luce di serie
	if (lunghezza > 0.0 && !LIGHT_IS_DIRECTIONAL) {
		vec2 uv_px = SCREEN_UV / FRAGCOORD.xy;
		vec2 p = screen_uv_to_sdf(SCREEN_UV);
		vec2 v = screen_uv_to_sdf(LIGHT_POSITION.xy * uv_px) - p;
		float d = length(v);
		vec2 dir = v / max(d, 0.001);
		float fine = min(d - 4.0, lunghezza);
		float ombra = 0.0;
		float t = 1.0;
		for (int i = 0; i < passi; i++) {
			if (t >= fine) {
				break;
			}
			float h = texture_sdf(p + dir * t);
			float vicino = 1.0 - smoothstep(lunghezza * 0.35, lunghezza, t);   // piena vicino all'ostacolo, poi svanisce
			ombra = max(ombra, (1.0 - clamp(morbidezza * h / t, 0.0, 1.0)) * vicino);
			if (h < 0.5) {
				break;
			}
			t += max(h, 2.0);
		}
		luce.rgb *= 1.0 - ombra * forza;
	}
	LIGHT = luce;
}
"""
		_muro = ShaderMaterial.new()
		_muro.shader = s
	return _muro


static func applica_ombre_muri(profilo: Dictionary) -> void:
	# Dal profilo: accese o no, sfumatura (ombre morbide) e passi della ricerca (dettaglio delle ombre).
	var m := materiale_muro()
	m.set_shader_parameter("lunghezza", 56.0 if int(profilo.get("luci_con_ombra", 0)) > 0 else 0.0)
	# Riga 56: bordi più sfumati e ombra meno nera (la revisione vedeva rettangoli di luce tagliati di netto sul muro).
	m.set_shader_parameter("morbidezza", 1.4 if profilo.get("ombre_morbide", false) else 2.6)
	m.set_shader_parameter("forza", 0.62)
	m.set_shader_parameter("passi", {512: 6, 1024: 10, 2048: 14}.get(int(profilo.get("atlante_ombre", 1024)), 10))


static func numero_danno(genitore: Node, dove: Vector2, danno: int) -> void:
	# Numero del danno che sale e sparisce (impostazione "numeri dei danni", spenta di base).
	if not Impostazioni.leggi("gioco/numeri_danno") or genitore == null:
		return
	var e := Label.new()
	e.text = str(danno)
	e.add_theme_font_size_override("font_size", 10)
	e.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	e.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.06))
	e.add_theme_constant_override("outline_size", 3)
	e.position = dove + Vector2(randf_range(-6.0, 2.0), 0.0)
	e.z_index = 40
	e.material = materiale_piatto()
	genitore.add_child(e)
	var tw := e.create_tween()
	tw.set_parallel(true)
	tw.tween_property(e, "position:y", e.position.y - 16.0, 0.7)
	tw.tween_property(e, "modulate:a", 0.0, 0.7).set_delay(0.3)
	tw.chain().tween_callback(e.queue_free)


static var _shader_contorno: Shader
const CONTORNO_SHADER := """
shader_type canvas_item;
uniform vec4 contorno : source_color;
uniform float spessore = 1.0;
varying vec4 tinta;
void vertex() {
	tinta = COLOR;   // in fragment() COLOR contiene già la texture: la tinta del nodo si prende qui
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) {
		vec2 p = TEXTURE_PIXEL_SIZE;
		float v = 0.0;
		for (float k = 1.0; k <= spessore; k += 1.0) {
			v = max(v, max(max(texture(TEXTURE, UV + vec2(p.x * k, 0.0)).a, texture(TEXTURE, UV - vec2(p.x * k, 0.0)).a),
					max(texture(TEXTURE, UV + vec2(0.0, p.y * k)).a, texture(TEXTURE, UV - vec2(0.0, p.y * k)).a)));
		}
		if (v < 0.5) {
			discard;
		}
		COLOR = vec4(contorno.rgb, contorno.a * tinta.a);
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
	} else {
		COLOR = c * tinta;
	}
}
"""


static func materiale_contorno(colore: Color, spessore: int = 1) -> ShaderMaterial:
	# Accessibilità "contorni chiari": linea di 1 pixel di gioco del colore scelto attorno allo sprite
	# ("spessore" pixel del foglio: 2 nella doppia definizione).
	var chiave := "%s/%d" % [colore.to_html(), spessore]
	if not _contorni.has(chiave):
		if _shader_contorno == null:   # uno shader solo per tutti i colori e gli spessori (07 P-19)
			_shader_contorno = Shader.new()
			_shader_contorno.code = CONTORNO_SHADER
		var m := ShaderMaterial.new()
		m.shader = _shader_contorno
		m.set_shader_parameter("contorno", colore)
		m.set_shader_parameter("spessore", float(spessore))
		_contorni[chiave] = m
	return _contorni[chiave]


static func lampo(sprite: CanvasItem, durata: float = 0.08) -> void:
	# Lo sprite appare per un attimo a piena luce: segnala il colpo ricevuto (più breve con "meno lampi").
	if Impostazioni.leggi("acc/meno_lampi"):
		durata *= 0.4
	if sprite.has_method("lampo"):
		sprite.call("lampo", durata)  # la figura viva ha il suo materiale e lo rimette da sola
		return
	var prima := sprite.material if sprite.material != materiale_piatto() else sprite.get_meta("materiale_prima", null) as Material
	sprite.set_meta("materiale_prima", prima)
	sprite.material = materiale_piatto()
	await sprite.get_tree().create_timer(durata).timeout
	if is_instance_valid(sprite):
		sprite.material = sprite.get_meta("materiale_prima", null) as Material


static func luce(colore: Color, raggio: float, energia: float, altezza: float = 40.0) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = texture_luce()
	l.texture_scale = raggio / 64.0
	l.color = colore
	l.energy = energia
	l.height = altezza
	l.range_item_cull_mask = 3
	return l
