shader_type canvas_item;
render_mode unshaded, blend_add;
#include "res://shader/somma_hdr.gdshaderinc"
// Riga 56c: la stessa di foschia.gdshader per il mondo in HDR (Effetti.imposta_hdr la mette al suo posto).
// Riga 56: foschia illuminata attorno a una fiamma (nebbia "volumetrica"): la nuvola della nebbia, solo dentro un cerchio
// che sfuma, calda e tremolante. Additiva: schiarisce soltanto, come la luce che attraversa il fumo.

uniform sampler2D rumore : repeat_enable, filter_linear;
uniform vec4 colore : source_color = vec4(1.0, 0.55, 0.22, 1.0);
uniform float forza = 0.16;
uniform float fase = 0.0;

void fragment() {
	vec2 d = UV - vec2(0.5);
	float r = length(d) * 2.0;
	float cerchio = 1.0 - smoothstep(0.15, 1.0, r);
	float a = texture(rumore, UV * 1.6 + vec2(TIME * 0.02 + fase, -TIME * 0.035)).r;
	float b = texture(rumore, UV * 0.9 - vec2(TIME * 0.015, TIME * 0.02) + vec2(0.31, fase)).r;
	float n = smoothstep(0.15, 0.85, a * b * 2.0);
	float tremolio = 0.85 + 0.15 * sin(TIME * 7.0 + fase * 13.0) * sin(TIME * 3.1 + fase * 5.0);
	COLOR = vec4(somma_come_prima(colore.rgb, cerchio * cerchio * (0.35 + 0.65 * n) * forza * tremolio, SCREEN_UV), 1.0);
}
