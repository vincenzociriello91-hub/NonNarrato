shader_type canvas_item;
// Ultimo passaggio sull'immagine del gioco: porta ogni colore al più vicino della palette fissa.
// Lavora dopo luci, nebbia e particelle, così tutto resta coerente anche con le luci dinamiche.
// La tabella (lut) ha 32 fette da 32x32 affiancate: rosso in orizzontale, verde in verticale, blu = fetta.

uniform sampler2D schermo : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D lut : filter_nearest, repeat_disable;
uniform float forza : hint_range(0.0, 1.0) = 0.7;
uniform float retino : hint_range(0.0, 0.2) = 0.03;

global uniform float hdr_2d;   // riga 56c: 1 = lo schermo del mondo è lineare (HDR)

const float LATO = 32.0;

vec3 a_schermo(vec3 c) {
	// Lineare -> schermo con la curva 2,2, come vista.gdshader.
	return pow(max(c, vec3(0.0)), vec3(1.0 / 2.2));
}

vec3 a_lineare(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}


float bayer2(vec2 a) {
	a = floor(a);
	return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

float bayer4(vec2 a) {
	return bayer2(0.5 * a) * 0.25 + bayer2(a);
}

void fragment() {
	vec3 c = texture(schermo, SCREEN_UV).rgb;
	vec3 oltre = vec3(0.0);
	if (hdr_2d > 0.5) {
		// In HDR lo schermo è lineare e può superare il bianco: la palette lavora in sRGB come sempre, e ciò che supera
		// il bianco (fuochi, magie) torna intero dopo, così il bagliore del motore lo trova ancora.
		c = a_schermo(c);
		oltre = max(c - 1.0, vec3(0.0));
		c = min(c, vec3(1.0));
	}
	// Retino ordinato: trasforma le sfumature in una trama di pixel, come nella pixel art.
	vec3 d = clamp(c + (bayer4(FRAGCOORD.xy) - 0.5) * retino, 0.0, 1.0);
	vec3 i = floor(d * (LATO - 1.0) + 0.5);
	vec2 uv = vec2((i.b * LATO + i.r + 0.5) / (LATO * LATO), (i.g + 0.5) / LATO);
	vec3 q = texture(lut, uv).rgb;
	if (hdr_2d > 0.5) {
		// La tabella è un sampler senza source_color: anche in HDR arriva coi suoi numeri (provato), come prima.
		COLOR = vec4(a_lineare(mix(c, q, forza) + oltre), 1.0);
	} else {
		COLOR = vec4(mix(c, q, forza), 1.0);
	}
}
