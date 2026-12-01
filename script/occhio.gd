class_name Occhio
extends Control
# Riga 60 (issue #25 punto 12): l'occhio del Dormiente, lo stesso nell'avvio, nel menu e nel titolo.
# Ambiguo: simmetrico a destra e a sinistra, né destro né sinistro, né maschile né femminile.
# Quasi umano ma sbagliato: pupilla storta che si fa fessura o si stringe a scatti, iride di rumore che scorre come fumo,
# battiti a ritmo strano, seconda palpebra trasparente dai due angoli, un riflesso di cose che non ci sono. Segue il dito.
# Cambia con chi gioca (leggi_stato): morti, scelte morali, nemesi vive, tempo passato lontano dal gioco.
# Riga 58: si guarda intorno, sbatte e respira. Si disegna in pixel, alla densità delle figure del gioco (un SubViewport
# piccolo ingrandito senza filtro); l'alone dietro è un gradiente continuo a piena risoluzione. Non prende tocchi.

const ATTESA_SGUARDO := 2.5    # secondi senza tocchi, poi torna a guardarsi intorno
const MEMBRANA_DURA := 1.2
const RIFLESSO_DURA := 1.4
const SGUARDO_X := 30.0        # quanto si sposta l'iride (pixel a grandezza 1)
const SGUARDO_Y := 10.0
const FREGIO_IN_PIU := 30.0    # menu e titolo: quanto si alza il fregio per far posto all'occhio
const RIGHE_PIXEL := 672.0     # un pixel dell'occhio = 1/672 dell'altezza: come le figure (densità 2 su 336 righe)
const SPESSORE_SOPRA := 12.0   # carne delle palpebre (pixel a grandezza 1)
const SPESSORE_SOTTO := 9.0
const VELO_ARRIVA := 0.42      # quanto entra dall'angolo (frazione della larghezza); le due non si toccano
const ALONE := Color(0.3, 0.045, 0.06)   # sempre cremisi scuro: il colore dello stato sta solo nell'iride
const ALONE_SHADER := """
shader_type canvas_item;
// Alone dietro l'occhio: un solo gradiente continuo, con un filo di rumore che scioglie le bande degli 8 bit.
uniform vec2 misura;
uniform vec2 centro;
uniform vec2 raggio;
uniform vec4 colore : source_color;
uniform float forza;
float caso(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 d = (UV * misura - centro) / raggio;
	float r2 = dot(d, d);
	float a = forza * exp(-2.6 * r2) * (1.0 - smoothstep(0.55, 1.0, r2));
	a += (caso(FRAGCOORD.xy) - 0.5) * (1.5 / 255.0);
	COLOR = vec4(colore.rgb, clamp(a, 0.0, 1.0));
}
"""
const BAYER := """
float bayer(vec2 p) {
	ivec2 i = ivec2(mod(floor(p), 4.0));
	int m[16] = int[](0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5);
	return float(m[i.y * 4 + i.x]) / 16.0 - 0.5;
}
"""
const SCLERA_SHADER := """
shader_type canvas_item;
// Bianco dell'occhio: un gradiente continuo (più scuro verso il bordo e sotto la palpebra di sopra), dithering a pixel.
uniform vec2 centro;
uniform vec3 semi;
uniform vec4 colore : source_color;
uniform float ombra;
%s
void fragment() {
	vec2 d = FRAGCOORD.xy - centro;
	float yn = d.y / (d.y < 0.0 ? semi.y : semi.z);
	float e = length(vec2(d.x / semi.x, yn));
	float luce = 1.0 - 0.42 * smoothstep(0.3, 1.05, e);
	luce *= 1.0 - ombra * smoothstep(0.15, 1.0, -yn);
	luce *= 1.0 - 0.12 * smoothstep(0.5, 1.0, yn);
	COLOR = vec4(colore.rgb * luce + bayer(FRAGCOORD.xy) * (1.5 / 255.0), 1.0);
}
"""
const VELO_SHADER := """
shader_type canvas_item;
// Seconda palpebra: alfa continua che cresce verso l'angolo; il bordo interno è una curva (lente), mai dritto.
uniform vec2 centro;
uniform vec3 semi;
uniform float x0;
uniform float gobba;
uniform float sfuma;
uniform float forza;
%s
void fragment() {
	vec2 d = FRAGCOORD.xy - centro;
	float v = clamp(d.y / (d.y < 0.0 ? semi.y : semi.z), -1.0, 1.0);
	float bordo = x0 - gobba * (1.0 - v * v);
	float a = forza * smoothstep(0.0, sfuma, abs(d.x) - bordo) + bayer(FRAGCOORD.xy) * (2.0 / 255.0);
	COLOR = vec4(0.8, 0.84, 0.88, clamp(a, 0.0, 1.0));
}
"""
const CARNE_SHADER := """
shader_type canvas_item;
// Carne delle palpebre: chiara sul bordo dell'apertura, più scura verso fuori, senza gradini.
uniform vec2 centro;
uniform vec3 semi;
uniform vec2 spessore;
uniform vec4 chiaro : source_color;
uniform vec4 scuro : source_color;
%s
void fragment() {
	vec2 d = FRAGCOORD.xy - centro;
	float xn = clamp(d.x / semi.x, -1.0, 1.0);
	float apre = (d.y < 0.0 ? semi.y : semi.z) * sqrt(1.0 - xn * xn);
	float t = clamp((abs(d.y) - apre) / (d.y < 0.0 ? spessore.x : spessore.y), 0.0, 1.0);
	COLOR = vec4(mix(chiaro.rgb, scuro.rgb, smoothstep(0.0, 1.0, t)) + bayer(FRAGCOORD.xy) * (1.5 / 255.0), 1.0);
}
"""
const IRIDE_SHADER := """
shader_type canvas_item;
// Iride: rumore frattale che scorre e si torce come fumo nell'acqua; pupilla storta, un po' ovale e bassa.
uniform vec4 colore : source_color;
uniform float tempo;
uniform vec2 pupilla_c;
uniform vec2 pupilla_m;
uniform float storta;
uniform vec2 occhio_c;      // centro dell'apertura, in raggi dell'iride
uniform vec3 occhio_semi;   // mezza larghezza, altezza sopra e sotto dell'apertura: fuori non si disegna
float caso(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float rumore(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(caso(i), caso(i + vec2(1.0, 0.0)), u.x), mix(caso(i + vec2(0.0, 1.0)), caso(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) { v += a * rumore(p); p = p * 2.03 + vec2(1.7, 9.2); a *= 0.5; }
	return v;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 o = p - occhio_c;
	vec2 oe = o / vec2(occhio_semi.x, o.y < 0.0 ? occhio_semi.y : occhio_semi.z);
	if (r > 1.0 || dot(oe, oe) > 1.0) { COLOR = vec4(0.0); } else {
		vec2 w = p * 2.2;
		vec2 storto = vec2(fbm(w + vec2(tempo * 0.13, 0.0)), fbm(w + vec2(5.2, -tempo * 0.1)));
		float n = fbm(w + 2.4 * storto + vec2(0.0, tempo * 0.06));
		vec3 col = mix(colore.rgb * 0.38, colore.rgb * 1.45, smoothstep(0.25, 0.8, n));
		col *= mix(1.0, 0.25, smoothstep(0.72, 0.98, r));
		vec2 d = p - pupilla_c;
		float ang = atan(d.y, d.x);
		float onda = 1.0 + storta * (0.2 * sin(ang * 3.0 + tempo * 13.0) + 0.12 * sin(ang * 2.0 - tempo * 7.0));
		float e = length(d / pupilla_m) / onda;
		col *= 1.0 + 0.35 * (1.0 - smoothstep(1.0, 1.7, e));
		if (e < 1.0) { col = vec3(0.012, 0.006, 0.01); }
		COLOR = vec4(col, 1.0);
	}
}
"""

var centro_rel := Vector2(0.5, 0.5)   # dove sta l'occhio dentro il rettangolo
var scala := 0.0               # grandezza (1 = l'occhio grande dell'avvio a 720 righe); 0 = quanto entra nel rettangolo
var apertura := 1.0            # l'avvio lo apre e lo chiude; 0 = chiuso
var alone := false             # bagliore dietro
var raggio_alone := Vector2.ZERO   # semiassi dell'alone; zero = quanto entra nel rettangolo
var solo_stato_forte := false  # occhio piccolo: si vede solo lo stato più forte (morti oppure scelte), mai due insieme
var tempo := 0.0
var sguardo := Vector2.ZERO    # dove guarda l'iride, in pixel a grandezza 1, sempre in movimento
var palpebra := 1.0            # 1 = aperto, scende verso 0 quando sbatte
var membrana := 0.0            # seconda palpebra trasparente, 0..1 dai due angoli verso il centro
var fessura := 0.0             # 0 pupilla tonda, 1 fessura
var stretta := 0.0             # pupilla che si stringe male
var riflesso := ""             # cosa compare nella pupilla adesso ("" = la finestra di sempre)
var riflessi_visti: Array = []
var rossore := 0.0             # dalle morti: vene, crepe, colore della sclera
var pesantezza := 0.0          # dalle morti: palpebra di sopra calata, occhiaie
var pendenza := 0.0            # -1 verso il Dormiente (crudeltà), +1 verso il sigillo (pietà e frammenti)
var assenza := 0.0             # 0..1: da quanto non si gioca (occhio più aperto)
var nemesi_riflesse: Array = []   # [nome, tipo] delle nemesi vive
var _occhio_c := Vector2.ZERO
var _mira := Vector2.ZERO      # dove sta il dito, nelle coordinate dello schermo
var _t_mira := 99.0
var _guarda_verso := Vector2.ZERO
var _t_sguardo := 1.0
var _battiti: Array = []       # [inizio, durata, chiusura]
var _t_battito := 1.8
var _t_membrana := 3.0
var _membrana_da := -1.0
var _t_pupilla := 2.0
var _pupilla_da := -1.0
var _pupilla_tipo := ""
var _pupille := 0
var _t_riflesso := 2.5
var _riflesso_da := -1.0
var _riflesso_forma := ""
var _riflessi := 0
var _gonfio := 1.0
var _fiato := 0.0
var _vene: Array = []          # tracciati in coordinate dell'occhio (-1..1), a coppie specchiate
var _crepe: Array = []
var _caso_occhio := RandomNumberGenerator.new()
var _alone_rett: ColorRect
var _vista: SubViewport        # l'occhio in pixel
var _sotto: Control            # carne, sclera, vene, crepe
var _iride: ColorRect          # iride e pupilla (shader)
var _bianco: Control           # sclera (shader a gradiente)
var _venature: Control         # vene e crepe
var _velo_c: Control           # seconda palpebra (shader)
var _carne: Control            # carne delle palpebre (shader a gradiente)
var _sopra: Control            # riflesso, seconda palpebra, ombra e carne delle palpebre, ciglia
var _immagine: TextureRect


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS   # vive anche col gioco in pausa (menu, titolo)
	_caso_occhio.randomize()
	_prepara_vene()
	_alone_rett = ColorRect.new()
	_alone_rett.set_anchors_preset(Control.PRESET_FULL_RECT)
	_alone_rett.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ma := ShaderMaterial.new()
	ma.shader = Shader.new()
	ma.shader.code = ALONE_SHADER
	_alone_rett.material = ma
	add_child(_alone_rett)
	_vista = SubViewport.new()
	_vista.transparent_bg = true
	_vista.disable_3d = true
	_vista.size = Vector2i(2, 2)
	_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vista)
	_sotto = Control.new()
	_sotto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sotto.draw.connect(_disegna_sotto)
	_vista.add_child(_sotto)
	_bianco = _strato(SCLERA_SHADER % BAYER, _disegna_bianco)
	_venature = _strato("", _disegna_vene)
	_iride = ColorRect.new()
	_iride.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mi := ShaderMaterial.new()
	mi.shader = Shader.new()
	mi.shader.code = IRIDE_SHADER
	_iride.material = mi
	_sotto.add_child(_iride)
	_velo_c = _strato(VELO_SHADER % BAYER, _disegna_velo)
	_carne = _strato(CARNE_SHADER % BAYER, _disegna_carne)
	_sopra = Control.new()
	_sopra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sopra.draw.connect(_disegna_sopra)
	_sotto.add_child(_sopra)
	_immagine = TextureRect.new()
	_immagine.set_anchors_preset(Control.PRESET_FULL_RECT)
	_immagine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_immagine.texture = _vista.get_texture()
	_immagine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_immagine.stretch_mode = TextureRect.STRETCH_SCALE
	_immagine.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # pixel netti, come il gioco
	add_child(_immagine)
	leggi_stato()   # menu e titolo lo rileggono quando si aprono


func _strato(codice: String, disegna: Callable) -> Control:
	# Un livello dell'occhio dentro il SubViewport: disegna i suoi poligoni, con uno shader se serve.
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if codice != "":
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = codice
		c.material = m
	c.draw.connect(disegna)
	_sotto.add_child(c)
	return c


static func nel_fregio(fregio: Control) -> Occhio:
	# Menu e titolo: un occhio piccolo al centro del fregio sotto il titolo (copre il rombo, i fili restano ai lati).
	fregio.custom_minimum_size.y += FREGIO_IN_PIU
	var o := Occhio.new()
	o.name = "Occhio"
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.alone = true
	o.solo_stato_forte = true
	fregio.add_child(o)
	return o


func _process(delta: float) -> void:
	var vivo := is_visible_in_tree()
	if _vista != null:
		_vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if vivo else SubViewport.UPDATE_DISABLED
	if not vivo:
		return
	tempo += delta
	_anima_occhio(delta)
	_fiato = sin(tempo * 1.3)
	_gonfio = 1.0 + 0.025 * _fiato
	_prepara_disegno()


func _input(evento: InputEvent) -> void:
	if evento is InputEventScreenDrag or evento is InputEventScreenTouch or evento is InputEventMouse:
		_mira = evento.get("position")   # l'occhio segue il dito o il mouse
		_t_mira = 0.0


func _k() -> float:
	# Senza una scala data, la più grande che fa stare tutto (palpebre, occhiaie, respiro) nel rettangolo.
	if scala > 0.0:
		return scala
	var mezzo_alto := 64.0 * aperto() * 1.03 * 1.16 + SPESSORE_SOTTO * (1.0 + _pes()) * 1.16 + 10.0 * _pes() + 9.0
	return minf(size.x / 340.0, size.y / (2.0 * mezzo_alto))


func _r() -> float:
	# Morti da mostrare: nell'occhio piccolo solo se sono lo stato più forte.
	return 0.0 if solo_stato_forte and rossore < absf(pendenza) else rossore


func _p() -> float:
	return 0.0 if solo_stato_forte and absf(pendenza) <= rossore else pendenza


func _pes() -> float:
	return pesantezza if _r() > 0.0 else 0.0


func _calo() -> float:
	# La palpebra di sopra cala con le morti (fino a un terzo in più della di sotto).
	return 1.0 - 0.4 * _pes()


func ingombro() -> Rect2:
	# Dove disegna l'occhio a palpebre aperte, col respiro al massimo: carne delle palpebre e occhiaie.
	var k := _k()
	var vero := palpebra
	var gonfio := _gonfio
	palpebra = 1.0
	_gonfio = 1.025
	var punti := Array(_contorno(_occhio_c, SPESSORE_SOPRA * k * (1.0 + 0.5 * _pes()), SPESSORE_SOTTO * k * (1.0 + _pes())))
	punti.append_array(Array(_occhiaia(_occhio_c, k)))
	palpebra = vero
	_gonfio = gonfio
	var r := Rect2(punti[0], Vector2.ZERO)
	for p: Vector2 in punti:
		r = r.expand(p)
	return r.grow_individual(0, 3.0 * k, 0, 3.0 * k)


func _largo() -> float:
	return 160.0 * _k() * (1.0 + (_gonfio - 1.0) * 0.4)


func _alto() -> float:
	return 64.0 * _k() * apertura * aperto() * palpebra * _gonfio


func centro_sullo_schermo() -> Vector2:
	return get_global_transform_with_canvas() * _occhio_c


func _punto_bordo(t: float, alto: float, largo: float, f: float, alza: float, c: Vector2) -> Vector2:
	# Simmetrico a destra e a sinistra (né occhio destro né sinistro): solo coseni di 2t e seni di t, niente caruncola.
	var storto := 1.0 + 0.035 * cos(t * 2.0) + 0.02 * sin(t)
	var y := sin(t) * (alto * f + alza) * (1.0 - 0.22 * absf(cos(t))) * storto
	if sin(t) < 0.0:
		y *= 1.12 * _calo()   # la palpebra di sopra è più gonfia, e cala con le morti
	return c + Vector2(cos(t) * largo * (0.94 + 0.06 * f) * storto, y)


func forma_occhio(f: float, alza: float) -> PackedVector2Array:
	var punti := PackedVector2Array()
	var alto := _alto()
	var largo := _largo()
	for i in 40:
		punti.append(_punto_bordo(float(i) / 40.0 * TAU, alto, largo, f, alza, _occhio_c))
	return punti


func _contorno(c: Vector2, sopra: float, sotto: float) -> PackedVector2Array:
	# Bordo esterno delle palpebre: carne più spessa sopra.
	var punti := PackedVector2Array()
	var alto := _alto()
	var largo := _largo()
	for i in 48:
		var t := float(i) / 48.0 * TAU
		punti.append(_punto_bordo(t, alto, largo, 1.0, sopra if sin(t) < 0.0 else sotto, c))
	return punti


func _occhiaia(c: Vector2, k: float) -> PackedVector2Array:
	# Mezzaluna scura attaccata sotto la palpebra di sotto (con le morti).
	var punti := PackedVector2Array()
	var alto := _alto()
	var largo := _largo()
	var sotto := SPESSORE_SOTTO * k * (1.0 + _pes())
	for i in 13:
		var t := PI * (0.12 + 0.76 * float(i) / 12.0)
		punti.append(_punto_bordo(t, alto, largo * 0.86, 1.0, sotto, c))
	for i in 13:
		var t := PI * (0.88 - 0.76 * float(i) / 12.0)
		punti.append(_punto_bordo(t, alto, largo * 0.74, 1.0, sotto + (4.0 + 12.0 * _pes()) * k, c))
	return punti


func vene() -> Array:
	# Le vene visibili adesso, nelle coordinate del rettangolo (sono di più e più marcate con le morti).
	var largo := _largo()
	var alto := _alto()
	var elenco: Array = []
	for i in mini(_vene.size(), 2 * (4 + int(_r() * 8.0))):
		var linea := PackedVector2Array()
		for p: Vector2 in _vene[i]:
			linea.append(_occhio_c + Vector2(p.x * largo, p.y * alto))
		elenco.append(linea)
	return elenco


func crepe() -> int:
	return int(clampf((_r() - 0.35) / 0.65, 0.0, 1.0) * float(_crepe.size()))


func aperto() -> float:
	# Le morti appesantiscono le palpebre, la crudeltà le stringe; chi torna dopo tanto trova l'occhio spalancato.
	return (1.0 - 0.22 * _pes()) * (1.0 - 0.18 * maxf(0.0, -_p())) * (1.0 + 0.35 * assenza)


func colore_iride() -> Color:
	var base := Color(0.36, 0.06, 0.08)
	return base.lerp(Stile.ORO_SIGILLO, _p()) if _p() > 0.0 else base.lerp(Stile.VERDE_DORMIENTE, -_p())


func colore_sclera() -> Color:
	var base := Color(0.6, 0.53, 0.41)
	base = base.lerp(Stile.SCLERA_SIGILLO if _p() > 0.0 else Stile.SCLERA_DORMIENTE, absf(_p()) * 0.9)
	return base.lerp(Stile.SCLERA_STANCA, _r() * 0.55)


func colore_vene() -> Color:
	# Rosse; verso il Dormiente verde marcio.
	var rosse := Color(0.55 + 0.2 * _r(), 0.1, 0.1)
	return rosse.lerp(Color(0.32, 0.42, 0.1), maxf(0.0, -_p()))


func pupilla() -> Dictionary:
	# Pupilla storta: un po' ovale, un po' bassa; più grande verso il Dormiente; a fessura o stretta a scatti.
	var r := 0.38 * (1.0 - 0.35 * stretta) * (1.0 + 0.45 * maxf(0.0, -_p()))
	var m := Vector2(r * 0.92 * lerpf(1.0, 0.16, fessura), lerpf(r * 1.06, 0.93, fessura))
	var c := Vector2(0.0, 0.07 + 0.05 * stretta * sin(tempo * 17.0))   # si sposta a scatti mentre si stringe
	return {"centro": c, "semiassi": m}


func velo_bordo(lato: float, quanto: float = 0.9) -> PackedVector2Array:
	# Bordo interno della seconda palpebra: una lente che segue le palpebre (curvo, mai dritto).
	var largo := _largo()
	var alto := _alto()
	var bordo := PackedVector2Array()
	var x0 := largo * (1.0 - quanto * VELO_ARRIVA * 2.0)
	for i in 17:
		var v := lerpf(-1.0, 1.0, float(i) / 16.0)
		var gobba := (1.0 - v * v) * largo * 0.16 * quanto
		var y := v * alto * (1.12 * _calo() if v < 0.0 else 1.0) * 0.98
		bordo.append(_occhio_c + Vector2(lato * (x0 - gobba), y))
	return bordo


func _prepara_vene() -> void:
	# Tracciati in coordinate dell'occhio (-1..1), sempre a coppie specchiate; l'ordine sparpaglia le prime coppie.
	var cv := RandomNumberGenerator.new()
	cv.seed = 7
	for i: int in [0, 6, 3, 9, 1, 7, 4, 10, 2, 8, 5, 11]:
		var a := PI * 0.5 + (float(i) + 0.5) / 12.0 * PI + cv.randf_range(-0.08, 0.08)
		var p := Vector2(cos(a) * 0.9, sin(a) * 0.78)
		var meta := Vector2(cos(a) * 0.42, sin(a) * 0.7)
		var linea: Array = [p]
		for j in 5:
			linea.append(p.lerp(meta, float(j + 1) / 6.0) + Vector2(cv.randf_range(-0.035, 0.035), cv.randf_range(-0.08, 0.08)))
		_vene.append(linea)
		_vene.append(_specchia(linea))
	for i in 3:   # crepe: dal bordo verso l'iride, spezzate
		var p := Vector2(-0.86 + 0.05 * i, cv.randf_range(-0.35, 0.35))
		var linea: Array = [p]
		for j in 4:
			p += Vector2(cv.randf_range(0.06, 0.12), cv.randf_range(-0.18, 0.18))
			linea.append(p)
		_crepe.append(linea)
		_crepe.append(_specchia(linea))


func _specchia(linea: Array) -> Array:
	var copia: Array = []
	for q: Vector2 in linea:
		copia.append(Vector2(-q.x, q.y))
	return copia


func leggi_stato() -> void:
	# L'occhio cambia con chi gioca: le morti (arrossato, stanco, crepato), le scelte (oro verso il sigillo, verde malato
	# verso il Dormiente), le nemesi vive (riflesse nella pupilla), quanto tempo è passato dall'ultima partita.
	Crescita.carica()
	rossore = clampf((float(Memoria.sogni) - 3.0) / 45.0, 0.0, 1.0)   # ogni morte è un sogno nuovo
	pesantezza = rossore * 0.8
	var pieta := minf(float(Crescita.misericordia + 2 * Crescita.sigilli.size()), 9.0) / 9.0
	pendenza = clampf(pieta - float(Scelte.livello()) / 3.0, -1.0, 1.0)
	nemesi_riflesse.clear()
	for rec: Dictionary in Memoria.nemesi:
		nemesi_riflesse.append([String(rec.get("nome", "")), String(rec.get("tipo", ""))])
	assenza = 0.0
	var quando := float(Partita.dati.get("quando", 0.0))
	if quando > 0.0:   # l'ora dell'ultimo salvataggio della partita
		assenza = clampf(((Time.get_unix_time_from_system() - quando) / 86400.0 - 1.0) / 20.0, 0.0, 1.0)


func _anima_occhio(delta: float) -> void:
	_occhio_c = size * centro_rel
	# Segue il dito (o il mouse); senza tocchi si guarda intorno: scivola verso un punto, poi ne sceglie un altro.
	_t_mira += delta
	_t_sguardo -= delta
	if _t_sguardo <= 0.0:
		_t_sguardo = _caso_occhio.randf_range(1.2, 3.2)
		_guarda_verso = Vector2(_caso_occhio.randf_range(-26.0, 26.0), _caso_occhio.randf_range(-6.0, 6.0))
	if _t_mira < ATTESA_SGUARDO:
		var alto_schermo := maxf(1.0, get_viewport_rect().size.y * 0.4)
		var d := ((_mira - centro_sullo_schermo()) / alto_schermo).limit_length(1.0)
		sguardo = sguardo.lerp(Vector2(d.x * SGUARDO_X, d.y * SGUARDO_Y), 1.0 - exp(-delta * 7.0))
	else:
		sguardo = sguardo.lerp(_guarda_verso, 1.0 - exp(-1.6 * delta))
	# Palpebre a ritmo strano: battiti semplici, doppi con una chiusura a metà, oppure lenti e incompleti.
	# Non mentre si apre o si chiude (riga 58).
	if tempo >= _t_battito and apertura > 0.97:
		match _caso_occhio.randi() % 3:
			0:
				_battiti.append([tempo, 0.18, 0.96])
			1:
				_battiti.append_array([[tempo, 0.12, 0.96], [tempo + 0.2, 0.12, 0.96], [tempo + 0.55, 0.3, 0.7]])
			_:
				_battiti.append([tempo, 1.1, 0.6])
		_t_battito = tempo + _caso_occhio.randf_range(1.4, 5.5)
	var chiusura := 0.0
	for b: Array in _battiti.duplicate():
		var f := (tempo - float(b[0])) / float(b[1])
		if f > 1.0:
			_battiti.erase(b)
		elif f >= 0.0:
			chiusura = maxf(chiusura, float(b[2]) * sin(PI * f))
	palpebra = 1.0 - chiusura
	# Seconda palpebra trasparente: dai due angoli verso il centro, e torna indietro.
	if tempo >= _t_membrana:
		_membrana_da = tempo
		_t_membrana = tempo + _caso_occhio.randf_range(4.5, 9.0)
	membrana = 0.0
	if _membrana_da >= 0.0 and tempo - _membrana_da < MEMBRANA_DURA:
		membrana = 0.9 * pow(sin(PI * (tempo - _membrana_da) / MEMBRANA_DURA), 0.6)
	# Pupilla: una volta diventa fessura di scatto (e si riapre piano), la volta dopo si stringe male, a scatti.
	if tempo >= _t_pupilla:
		_pupilla_da = tempo
		_pupilla_tipo = "fessura" if _pupille % 2 == 0 else "stretta"
		_pupille += 1
		_t_pupilla = tempo + _caso_occhio.randf_range(2.5, 5.0)
	fessura = 0.0
	stretta = 0.0
	if _pupilla_da >= 0.0:
		var d := tempo - _pupilla_da
		if _pupilla_tipo == "fessura" and d < 1.6:
			fessura = clampf(d / 0.12, 0.0, 1.0) * clampf((1.6 - d) / 0.5, 0.0, 1.0)
		elif _pupilla_tipo == "stretta" and d < 0.9:
			stretta = sin(PI * d / 0.9) * (0.7 + 0.3 * signf(sin(d * 40.0)))
	# Riflessi di cose che non ci sono; con le nemesi vive, una volta su due c'è una di loro.
	if tempo >= _t_riflesso:
		_riflesso_da = tempo
		if not nemesi_riflesse.is_empty() and _riflessi % 2 == 1:
			var n: Array = nemesi_riflesse[(_riflessi / 2) % nemesi_riflesse.size()]
			riflesso = "nemesi:" + String(n[0])
			_riflesso_forma = String(n[1])
		else:
			riflesso = ["figura", "porta", "candela"][_caso_occhio.randi() % 3]
			_riflesso_forma = riflesso
		riflessi_visti.append(riflesso)
		_riflessi += 1
		_t_riflesso = tempo + _caso_occhio.randf_range(3.5, 7.0)
	if _riflesso_da >= 0.0 and tempo - _riflesso_da > RIFLESSO_DURA:
		riflesso = ""
		_riflesso_da = -1.0




func _prepara_disegno() -> void:
	# Grandezza del SubViewport (pixel dell'occhio), alone, rettangolo dell'iride e parametri dello shader.
	var vh := maxf(1.0, get_viewport_rect().size.y)
	var lato := Vector2i(maxi(2, roundi(size.x * RIGHE_PIXEL / vh)), maxi(2, roundi(size.y * RIGHE_PIXEL / vh)))
	if _vista.size != lato:
		_vista.size = lato
	for strato: Control in [_sotto, _sopra, _bianco, _venature, _velo_c, _carne]:
		strato.size = Vector2(lato)
	var s := _scala_pixel()
	var k := _k()
	var c := _centro_vivo()
	_alone_rett.visible = alone and apertura > 0.0
	if _alone_rett.visible:
		var ra := raggio_alone
		if ra == Vector2.ZERO:   # nel fregio: largo e schiacciato, dentro il rettangolo
			ra = Vector2(minf(size.x * 0.5, 330.0 * k), size.y * 0.5)
		var m := _alone_rett.material as ShaderMaterial
		m.set_shader_parameter("misura", size)
		m.set_shader_parameter("centro", c)
		m.set_shader_parameter("raggio", ra)
		m.set_shader_parameter("colore", ALONE)
		m.set_shader_parameter("forza", 0.32 * apertura)
	var g := c + sguardo * k
	var ri := minf(72.0 * k, _alto() * 1.2)
	_iride.visible = _alto() >= 2.0 * k
	_iride.position = (g - Vector2(ri, ri)) * s
	_iride.size = Vector2(ri, ri) * 2.0 * s
	var mi := _iride.material as ShaderMaterial
	var pu := pupilla()
	mi.set_shader_parameter("colore", colore_iride())
	mi.set_shader_parameter("tempo", tempo)
	mi.set_shader_parameter("pupilla_c", pu["centro"])
	mi.set_shader_parameter("pupilla_m", pu["semiassi"])
	mi.set_shader_parameter("storta", stretta)
	var su := _alto() * 1.12 * _calo() * 0.95
	mi.set_shader_parameter("occhio_c", (c - g) / maxf(ri, 0.001))
	mi.set_shader_parameter("occhio_semi", Vector3(_largo() * 0.9, su, _alto() * 0.97) / maxf(ri, 0.001))
	# Gli shader lavorano in pixel dell'occhio (FRAGCOORD del SubViewport).
	var semi := Vector3(_largo() * 0.94 * s.x, _alto() * 1.12 * _calo() * s.y, _alto() * s.y)
	var cp := c * s
	for strato: Control in [_bianco, _velo_c, _carne]:
		var m := strato.material as ShaderMaterial
		m.set_shader_parameter("centro", cp)
		m.set_shader_parameter("semi", semi)
	var mb := _bianco.material as ShaderMaterial
	mb.set_shader_parameter("colore", colore_sclera())
	mb.set_shader_parameter("ombra", 0.32 + 0.15 * _pes())
	var mv := _velo_c.material as ShaderMaterial
	mv.set_shader_parameter("x0", _largo() * (1.0 - membrana * VELO_ARRIVA * 2.0) * s.x)
	mv.set_shader_parameter("gobba", _largo() * 0.16 * membrana * s.x)
	mv.set_shader_parameter("sfuma", _largo() * 0.35 * s.x)
	mv.set_shader_parameter("forza", 0.36 * minf(1.0, membrana / 0.9))
	var mc := _carne.material as ShaderMaterial
	mc.set_shader_parameter("spessore", Vector2(SPESSORE_SOPRA * k * (1.0 + 0.5 * _pes()), SPESSORE_SOTTO * k * (1.0 + _pes())) * s.y)
	mc.set_shader_parameter("chiaro", Color(0.25, 0.155, 0.14))
	mc.set_shader_parameter("scuro", Color(0.1, 0.065, 0.065))
	for strato: Control in [_sotto, _sopra, _bianco, _venature, _velo_c, _carne]:
		strato.queue_redraw()


func _scala_pixel() -> Vector2:
	return Vector2(_vista.size) / Vector2(maxf(1.0, size.x), maxf(1.0, size.y))


func _centro_vivo() -> Vector2:
	return _occhio_c + Vector2(0, _fiato * 3.0 * _k())   # col respiro sale e scende di qualche pixel


func _disegna_sotto() -> void:
	# Carne di base e occhiaia (sclera, vene, velo e fasce di carne sono livelli a parte), in pixel dell'occhio.
	var s := _scala_pixel()
	_sotto.draw_set_transform(Vector2.ZERO, 0.0, s)
	var px := 1.0 / s.y   # un pixel dell'occhio, nelle coordinate del rettangolo
	var k := _k()
	var c := _centro_vivo()
	var largo := _largo()
	var alto := _alto()
	var sopra := SPESSORE_SOPRA * k * (1.0 + 0.5 * _pes())
	var sotto := SPESSORE_SOTTO * k * (1.0 + _pes())
	if _pes() > 0.0:
		Occhio.poligono(_sotto, _occhiaia(c, k), Color(0.2, 0.08, 0.08, 0.35 + 0.55 * _pes()))
	Occhio.poligono(_sotto, _contorno(c, sopra, sotto), Color(0.13, 0.085, 0.085))
	if alto < 2.0 * k:   # chiuso: resta la fessura fra le palpebre
		_sotto.draw_line(c - Vector2(largo * 0.94, 0), c + Vector2(largo * 0.94, 0), Color(0.04, 0.02, 0.02), maxf(px, 1.5 * k))
		return


func _bordo_aperto(c: Vector2) -> PackedVector2Array:
	var punti := PackedVector2Array()
	for i in 64:
		punti.append(_punto_bordo(float(i) / 64.0 * TAU, _alto(), _largo(), 1.0, 0.0, c))
	return punti


func _disegna_bianco() -> void:
	if _alto() < 2.0 * _k():
		return
	_bianco.draw_set_transform(Vector2.ZERO, 0.0, _scala_pixel())
	Occhio.poligono(_bianco, _bordo_aperto(_centro_vivo()), Color.WHITE)   # il colore lo fa lo shader


func _disegna_vene() -> void:
	var k := _k()
	if _alto() < 2.0 * k:
		return
	var s := _scala_pixel()
	_venature.draw_set_transform(Vector2.ZERO, 0.0, s)
	var px := 1.0 / s.y
	var c := _centro_vivo()
	var spostato := Transform2D(0.0, c - _occhio_c)
	var cv := colore_vene()
	for linea: PackedVector2Array in vene():
		_venature.draw_polyline(spostato * linea, Color(cv, 0.4 + 0.45 * _r() + 0.3 * maxf(0.0, -_p())), maxf(px, (0.9 + 0.5 * _r()) * k))
	var sclera := colore_sclera()
	for i in (crepe() if k >= 0.6 else 0):   # fessure nere sottili con un bordo chiaro; nell'occhio piccolo sarebbero scarabocchi
		var crepa := PackedVector2Array()
		for p: Vector2 in _crepe[i]:
			crepa.append(c + Vector2(p.x * _largo(), p.y * _alto()))
		_venature.draw_polyline(crepa, Color(sclera.lightened(0.35), 0.9), maxf(2.0 * px, 2.2 * k))
		_venature.draw_polyline(crepa, Color(0.02, 0.01, 0.01), maxf(px, 1.0 * k))


func _disegna_velo() -> void:
	if membrana <= 0.02 or _alto() < 2.0 * _k():
		return
	_velo_c.draw_set_transform(Vector2.ZERO, 0.0, _scala_pixel())
	Occhio.poligono(_velo_c, _bordo_aperto(_centro_vivo()), Color.WHITE)


func _disegna_carne() -> void:
	# Le due fasce di carne che coprono quello che esce dall'apertura (l'iride resta dentro).
	_carne.draw_set_transform(Vector2.ZERO, 0.0, _scala_pixel())
	var k := _k()
	var c := _centro_vivo()
	var alto := _alto()
	var largo := _largo()
	var sopra := SPESSORE_SOPRA * k * (1.0 + 0.5 * _pes())
	var sotto := SPESSORE_SOTTO * k * (1.0 + _pes())
	for meta in 2:
		var fascia := PackedVector2Array()
		var da := PI if meta == 0 else 0.0
		for i in 25:
			fascia.append(_punto_bordo(da + float(i) / 24.0 * PI, alto, largo, 1.0, 0.0, c))
		for i in 25:
			fascia.append(_punto_bordo(da + PI - float(i) / 24.0 * PI, alto, largo, 1.0, sopra if meta == 0 else sotto, c))
		Occhio.poligono(_carne, fascia, Color.WHITE)


func _disegna_sopra() -> void:
	# Riflesso, bordo dell'apertura, ciglia, umido sul bordo basso.
	var s := _scala_pixel()
	_sopra.draw_set_transform(Vector2.ZERO, 0.0, s)
	var px := 1.0 / s.y
	var k := _k()
	var c := _centro_vivo()
	var largo := _largo()
	var alto := _alto()
	var sopra := SPESSORE_SOPRA * k * (1.0 + 0.5 * _pes())
	if alto < 2.0 * k:
		return
	_riflesso(c + sguardo * k, minf(72.0 * k, alto * 1.2))
	# Bordo dell'apertura: scuro sopra, umido (un filo di luce) sotto.
	var bordo := PackedVector2Array()
	for i in 25:
		bordo.append(_punto_bordo(PI + float(i) / 24.0 * PI, alto, largo, 1.0, 0.0, c))
	_sopra.draw_polyline(bordo, Color(0.05, 0.02, 0.02), maxf(px, 1.6 * k))
	var umido := PackedVector2Array()
	for i in 17:
		umido.append(_punto_bordo(PI * (0.2 + 0.6 * float(i) / 16.0), alto, largo, 0.97, 0.0, c))
	_sopra.draw_polyline(umido, Color(0.95, 0.9, 0.86, 0.38), maxf(px, 0.9 * k))
	# Poche ciglia, rade, uguali ai due lati.
	for u: float in [0.32, 0.5, 0.68]:
		for lato: float in [-1.0, 1.0]:
			var t := PI * (1.5 + lato * (0.5 - u) * 0.9)
			var radice := _punto_bordo(t, alto, largo, 1.0, sopra * 0.85, c)
			var verso := Vector2(lato * 0.45 * (1.0 - u) + lato * 0.1, -1.0).normalized()
			_sopra.draw_line(radice, radice + verso * (5.0 + 3.0 * (1.0 - absf(u - 0.5) * 2.0)) * k, Color(0.06, 0.03, 0.03), maxf(px, 1.1 * k))


func _riflesso(g: Vector2, ri: float) -> void:
	# Un solo riflesso, a sagoma, piegato sulla curva dell'iride: di solito una finestra ad arco; ogni tanto altro
	# (una figura, una porta, una candela, la sagoma di una nemesi) che non c'è.
	var forma := _riflesso_forma if riflesso != "" else "finestra"
	var forza := 1.0
	if riflesso != "":
		var d := tempo - _riflesso_da
		forza = clampf(minf(d, RIFLESSO_DURA - d) / 0.35, 0.0, 1.0)
	var luce := Color(0.86, 0.82, 0.76, (0.5 if forma == "finestra" else 0.42) * maxf(forza, 0.0))
	var dove := Vector2(0.0, -0.4) - sguardo / SGUARDO_X * 0.12   # in alto al centro, scivola un po' quando guarda
	var piega := func(q: Vector2) -> Vector2:   # q in raggi dell'iride; vicino al bordo si schiaccia (iride curva)
		var u := dove + q
		return g + u * (1.0 - 0.22 * u.length_squared()) * ri
	var poligono := func(pts: Array) -> PackedVector2Array:
		var p := PackedVector2Array()
		for q: Vector2 in pts:
			p.append(piega.call(q))
		return p
	match forma:
		"finestra", "porta":
			var arco: Array = []
			var w := 0.1 if forma == "finestra" else 0.12
			arco.append(Vector2(-w, 0.18))
			for i in 9:
				var a := PI + float(i) / 8.0 * PI
				arco.append(Vector2(cos(a) * w, -0.02 + sin(a) * w))
			arco.append(Vector2(w, 0.18))
			Occhio.poligono(_sopra, poligono.call(arco), luce)
			if forma == "finestra":   # la croce scura della finestra
				_sopra.draw_line(piega.call(Vector2(0, -0.1)), piega.call(Vector2(0, 0.18)), Color(0.02, 0.01, 0.01, 0.7 * forza), maxf(1.0 / _scala_pixel().y, 0.8))
		"candela":
			Occhio.poligono(_sopra, poligono.call([Vector2(-0.03, 0.0), Vector2(0.03, 0.0), Vector2(0.03, 0.18), Vector2(-0.03, 0.18)]), luce)
			Occhio.poligono(_sopra, poligono.call([Vector2(0, -0.1), Vector2(0.035, -0.02), Vector2(0, 0.01), Vector2(-0.035, -0.02)]), Color(0.98, 0.78, 0.45, 0.6 * forza))
		"mago":
			Occhio.poligono(_sopra, poligono.call([Vector2(0, -0.16), Vector2(0.08, 0.18), Vector2(-0.08, 0.18)]), luce)
		"bestione":
			Occhio.poligono(_sopra, poligono.call([Vector2(-0.12, -0.02), Vector2(0.12, -0.02), Vector2(0.12, 0.18), Vector2(-0.12, 0.18)]), luce)
			Occhio.poligono(_sopra, poligono.call([Vector2(-0.04, -0.11), Vector2(0.04, -0.11), Vector2(0.04, -0.03), Vector2(-0.04, -0.03)]), luce)
		_:   # figura in piedi (anche le nemesi umane)
			Occhio.poligono(_sopra, poligono.call([Vector2(-0.025, -0.15), Vector2(0.025, -0.15), Vector2(0.03, -0.09), Vector2(-0.03, -0.09)]), luce)
			Occhio.poligono(_sopra, poligono.call([Vector2(-0.06, -0.07), Vector2(0.06, -0.07), Vector2(0.04, 0.18), Vector2(-0.04, 0.18)]), luce)


static func poligono(canvas: CanvasItem, forma, colore: Color) -> void:
	# Con la palpebra chiusa (battito, fessura) alcune forme si schiacciano a zero: il motore non le sa dividere in
	# triangoli e scrive un errore a ogni fotogramma ("triangulation failed"). Quelle forme non si vedono: si saltano.
	var punti := PackedVector2Array(forma)
	if punti.size() >= 3 and not Geometry2D.triangulate_polygon(punti).is_empty():
		canvas.draw_colored_polygon(punti, colore)
