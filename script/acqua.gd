class_name Acqua
extends Node2D
# Acqua ferma (la vasca del sotterraneo): un velo blu trasparente con la superficie che ondeggia,
# un riflesso chiaro sul pelo dell'acqua e una luce fredda. Chi ci entra nuota (vedi Giocatore):
# le regole stanno in Stanza.ACQUE, qui c'è solo l'aspetto.

const SHADER := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 colore_alto : source_color = vec4(0.16, 0.3, 0.4, 0.3);
uniform vec4 colore_basso : source_color = vec4(0.03, 0.07, 0.13, 0.7);   // torbida in fondo: il muro dietro sparisce piano (revisione 0.1.49)
uniform vec2 misura = vec2(100.0, 100.0);
uniform sampler2D schermo : hint_screen_texture, filter_nearest;
uniform float riflessi = 1.0;   // riga 21: ciò che sta sopra il pelo si specchia (i miraggi stanno sopra l'acqua: no)
#include "res://shader/alfa_hdr.gdshaderinc"
// Riga 56c: col mondo in HDR i colori e lo schermo arrivano in lineare; i conti si fanno in valori di schermo come
// prima (a_schermo) e il risultato torna in lineare alla fine.
vec3 a_schermo(vec3 c) {
	return hdr_2d > 0.5 ? pow(max(c, vec3(0.0)), vec3(1.0 / 2.2)) : c;
}
void fragment() {
	vec2 p = UV * misura;
	// Riga 56: onde su tre scale (lunga, media e increspature veloci), più vive di prima.
	float onda = 3.0 + sin(p.x * 0.09 + TIME * 2.0) * 1.2 + sin(p.x * 0.23 - TIME * 1.3) * 0.6 + sin(p.x * 0.61 + TIME * 3.7) * 0.35;
	if (p.y < onda) {
		discard;
	}
	vec4 c = mix(vec4(a_schermo(colore_alto.rgb), colore_alto.a), vec4(a_schermo(colore_basso.rgb), colore_basso.a), smoothstep(0.0, 150.0, p.y));   // il muro sparisce entro 90 px sotto il pelo (revisione 0.1.49)
	float bordo = 1.0 - clamp((p.y - onda) / 2.5, 0.0, 1.0);
	c.rgb += vec3(0.32, 0.42, 0.46) * bordo;
	c.a = max(c.a, bordo * 0.75);
	float luce = sin(p.x * 0.05 + p.y * 0.08 + TIME) * sin(p.x * 0.07 - p.y * 0.05 - TIME * 0.7);
	c.rgb += vec3(0.03, 0.05, 0.06) * max(luce, 0.0);
	// Riga 12b: una fascia di luce fredda appena sotto il pelo, con riflessi che si muovono (la vasca era un buco nero).
	float sotto = p.y - onda;
	float fascia = 1.0 - smoothstep(3.0, 46.0, sotto);
	float guizzi = 0.5 + 0.5 * sin(p.x * 0.31 + TIME * 1.7) * sin(p.x * 0.13 - TIME * 0.9 + sotto * 0.2);
	c.rgb += vec3(0.10, 0.17, 0.21) * fascia * (0.55 + 0.45 * guizzi);
	// Schiuma dove l'acqua tocca i muri: pochi pixel chiari che respirano sul pelo.
	float muro = max(1.0 - smoothstep(0.0, 7.0, p.x), 1.0 - smoothstep(0.0, 7.0, misura.x - p.x));
	float schiuma = muro * (1.0 - smoothstep(0.0, 9.0, sotto)) * (0.6 + 0.4 * sin(TIME * 2.3 + p.y * 0.7));
	// Riga 56: luce che danza sul fondo e sui muri sommersi (caustiche), più forte a mezz'acqua, nulla vicino al pelo.
	// Reticolo di linee curve che si muovono (dove una delle due onde incrociate passa per lo zero): non strisce parallele.
	float w1 = sin(p.x * 0.09 + sin(p.y * 0.11 + TIME * 0.9) * 1.6 + TIME * 0.7);
	float w2 = sin(p.y * 0.10 + sin(p.x * 0.08 - TIME * 0.8) * 1.6 - TIME * 0.5);
	float caustiche = pow(1.0 - abs(w1 * w2), 10.0) * smoothstep(8.0, 40.0, sotto) * (1.0 - smoothstep(110.0, 240.0, sotto));
	c.rgb += vec3(0.05, 0.09, 0.1) * caustiche;
	// Creste: un filo chiaro che corre sulle onde (dove l'increspatura sale), non una riga fissa.
	float cresta = (1.0 - smoothstep(0.0, 1.6, p.y - onda)) * smoothstep(0.2, 0.9, 0.5 + 0.5 * sin(p.x * 0.61 + TIME * 3.7 + 1.2));
	c.rgb += vec3(0.25, 0.32, 0.36) * cresta;
	if (riflessi > 0.5) {
		// k = quanto vale un pixel della stanza nelle coordinate dello schermo (in verticale e in orizzontale).
		float k = dFdy(SCREEN_UV.y) / max(dFdy(p.y), 0.0001);
		float kx = dFdx(SCREEN_UV.x) / max(dFdx(p.x), 0.0001);
		// Rifrazione (riga 56): quel che sta dietro e sotto l'acqua si vede mosso dalle onde, tinto e scurito con la
		// profondità (prima era solo trasparenza, senza movimento).
		vec2 piega = vec2(sin(p.y * 0.12 + TIME * 1.6) * 1.4 + sin(p.x * 0.05 + TIME * 0.9) * 0.8, sin(p.x * 0.08 - TIME * 1.2) * 0.8);
		vec3 dietro = a_schermo(texture(schermo, SCREEN_UV + vec2(piega.x * kx, piega.y * k)).rgb) * vec3(0.55, 0.78, 0.86);
		c.rgb = mix(dietro, c.rgb, clamp(c.a, 0.0, 1.0));
		c.a = 1.0;
		// Il riflesso: lo schermo specchiato attorno al pelo dell'acqua, mosso dalle onde, forte sotto il pelo e poi
		// sempre più tenue fino a sparire senza gradini (entro 90 px).
		vec2 uv = SCREEN_UV - vec2(sin(p.y * 0.35 + TIME * 2.4) * 0.0015, 2.0 * sotto * k);
		float forza = (1.0 - smoothstep(0.0, 110.0, sotto));
		forza = forza * forza * 0.26 * smoothstep(0.0, 0.05, uv.y);   // niente taglio dove il riflesso uscirebbe dallo schermo
		// Più scuro del vero e sempre più scuro scendendo: il riflesso non deve schiarire la fascia sotto il pelo.
		vec3 riflesso = a_schermo(texture(schermo, clamp(uv, vec2(0.0), vec2(1.0))).rgb) * vec3(0.62, 0.74, 0.8) * (1.0 - 0.4 * smoothstep(0.0, 110.0, sotto));
		c.rgb = mix(c.rgb, riflesso, forza);
	}
	c.rgb = mix(c.rgb, vec3(0.72, 0.8, 0.84), schiuma * 0.6);
	c.a = max(c.a, schiuma * 0.8);
	if (hdr_2d > 0.5) {
		c.rgb = pow(max(c.rgb, vec3(0.0)), vec3(2.2));
		c.a = alfa_come_prima(c.rgb, clamp(c.a, 0.0, 1.0));
	}
	COLOR = c;
}
"""

var rett := Rect2()                # da superficie (in alto) al fondo
var pericolo := false              # riga 16: un "pericolo che sale" (fuoco rosso), non acqua
var _velo: ColorRect
var _materiale: ShaderMaterial
var _luce: PointLight2D
var _foschia: ColorRect
var _copia: BackBufferCopy   # riga 56c


func _ready() -> void:
	z_index = 15
	var s := Shader.new()
	s.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = s
	var velo := ColorRect.new()
	velo.position = rett.position - Vector2(0, 3)
	velo.size = rett.size + Vector2(0, 3)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	velo.material = m
	m.set_shader_parameter("misura", velo.size)
	imposta_riflessi.call_deferred(bool(Dispositivo.profilo.get("riflessi", true)) and not pericolo)
	if pericolo:
		m.set_shader_parameter("colore_alto", Color(0.9, 0.3, 0.12, 0.45))
		m.set_shader_parameter("colore_basso", Color(0.35, 0.05, 0.02, 0.8))
	# Riga 56c: in HDR l'acqua legge lo schermo dietro di sé; una copia fresca del suo riquadro subito prima.
	_copia = Effetti.copia_schermo(Rect2(velo.position, velo.size), 0)
	add_child(_copia)
	add_child(velo)
	_velo = velo
	_materiale = m
	var luce := Effetti.luce(Color(0.45, 0.7, 0.85), rett.size.x * 0.8, 1.0, 30.0)   # più forte: intorno alla vasca era tutto buio (revisione 0.1.49)
	luce.add_to_group(Stanza.LUCI_ATMOSFERA)
	luce.position = rett.get_center()
	if pericolo:
		Effetti.colora_luce(luce, Color(1.0, 0.45, 0.2))
	_luce = luce
	luce.range_item_cull_mask = Effetti.L_SFONDO | Effetti.L_DAVANTI
	add_child(luce)
	# Nebbia bassa sul pelo dell'acqua (revisione 0.1.49: sopra la vasca non c'era niente, tutto piatto).
	var foschia := ColorRect.new()
	var mf := ShaderMaterial.new()
	mf.shader = Effetti.shader_mondo("nebbia")
	mf.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
	mf.set_shader_parameter("densita", 0.3)
	mf.set_shader_parameter("ripetizioni", Vector2(6, 1))
	foschia.material = mf
	foschia.position = rett.position - Vector2(0, 34)
	foschia.size = Vector2(rett.size.x, 44)
	foschia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foschia.z_index = 1   # relativo all'acqua: sopra il velo
	add_child(foschia)
	_foschia = foschia
	add_to_group("acque")


func imposta_riflessi(si: bool) -> void:
	if _materiale != null:
		_materiale.set_shader_parameter("riflessi", 1.0 if si and not pericolo else 0.0)


func riflessi() -> bool:
	return _materiale != null and float(_materiale.get_shader_parameter("riflessi")) > 0.5


func imposta(r: Rect2) -> void:
	# Riga 16: l'acqua che sale e scende (Marea) cambia forma: velo, luce e foschia la seguono.
	rett = r
	if _velo == null:
		return
	_velo.position = r.position - Vector2(0, 3)
	_velo.size = r.size + Vector2(0, 3)
	_materiale.set_shader_parameter("misura", _velo.size)
	_copia.set("giro", Rect2(_velo.position, _velo.size))
	_luce.position = r.get_center()
	_foschia.position = r.position - Vector2(0, 34)
	_foschia.size = Vector2(r.size.x, 44)

