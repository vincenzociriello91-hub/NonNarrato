shader_type canvas_item;
// Ultimo passaggio sull'immagine del gioco, quando viene ingrandita sullo schermo:
//  - filtro di ingrandimento: 0 nitido (pixel pieni), 1 liscio (bordi dei pixel ammorbiditi),
//    2 SGSR (Snapdragon Game Super Resolution 1 di Qualcomm, ingrandimento con recupero dei bordi);
//    3 FSR 1 di AMD (EASU, con l'affilatura RCAS sui pixel di partenza), riga 61;
//  - luminosità (gamma) e contrasto;
//  - correzione per il daltonismo (1 protanopia, 2 deuteranopia, 3 tritanopia);
//  - bagliore (0.1.36): le parti luminose sfocate dalla tela piccola di bagliore.gdshader, sommate;
//  - colori del film (0.1.36): ombre fredde, luci calde, un po' meno saturazione, bordi più scuri, grana di pellicola nel buio.
// L'immagine arriva in "sorgente" (la imposta principale.gd): le funzioni non possono ricevere TEXTURE.
//
// La parte SGSR è un adattamento di sgsr1_shader_mobile.frag:
// Copyright (c) 2023, 2025, Qualcomm Innovation Center, Inc. All rights reserved.
// SPDX-License-Identifier: BSD-3-Clause (testo completo della licenza in CREDITS.md).

uniform sampler2D sorgente : filter_linear, repeat_disable;
uniform int filtro = 0;
uniform float nitidezza = 2.0;
uniform float gamma_scelta = 1.0;
uniform float contrasto = 1.0;
uniform int daltonismo = 0;
uniform sampler2D bagliore_tex : filter_linear, repeat_disable;
uniform float bagliore = 0.0;
uniform bool toni = false;
uniform float carboncino = 0.0;   // riga 46d: momenti gravi a carboncino (0 = niente, 1 = tutto disegnato a matita)
uniform bool hdr = false;   // riga 56c: "sorgente" è il viewport HDR della luce (lineare, oltre il bianco)

vec3 da_lineare(vec3 c) {
	// Codifica sRGB esatta (l'inverso della decodifica che il motore fa entrando nel viewport HDR): sotto il bianco ogni
	// pixel torna identico a prima. Oltre il bianco (fuochi, magie) si tiene la tinta: il canale più forte va a 1.
	c = max(c, vec3(0.0));
	c = mix(c * 12.92, 1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
	float m = max(max(c.r, c.g), c.b);
	return m > 1.0 ? c / m : c;
}

float luma(ivec2 p, ivec2 massimo, sampler2D tex) {
	// Come il modo "RGBA" di SGSR: il verde fa da luminosità.
	return texelFetch(tex, clamp(p, ivec2(0), massimo), 0).g;
}

float lanczos2_veloce(float x) {
	float wa = x - 4.0;
	float wb = x * wa - wa;
	wa *= wa;
	return wb * wa;
}

vec2 peso(float dx, float dy, float c, float std) {
	float x = (dx * dx + dy * dy) * 0.55 + clamp(abs(c) * std, 0.0, 1.0);
	float w = lanczos2_veloce(x);
	return vec2(w, w * c);
}

vec3 sgsr(sampler2D tex, vec2 uv) {
	vec3 colore = texture(tex, uv).rgb;
	ivec2 dim = textureSize(tex, 0);
	ivec2 massimo = dim - ivec2(1);
	vec2 punto = uv * vec2(dim) - 0.5;
	vec2 base = floor(punto);
	vec2 pl = punto - base;
	ivec2 p = ivec2(base);
	// I 12 campioni attorno al punto (vedi la versione originale con textureGather).
	float l_x = luma(p + ivec2(-1, 1), massimo, tex);
	float l_y = luma(p + ivec2(0, 1), massimo, tex);
	float l_z = luma(p, massimo, tex);
	float l_w = luma(p + ivec2(-1, 0), massimo, tex);
	float c = colore.g;
	float voto = abs(l_z - l_y) + abs(c - l_y) + abs(c - l_z);
	if (voto <= 8.0 / 255.0) {
		return colore;
	}
	float r_x = luma(p + ivec2(1, 1), massimo, tex);
	float r_y = luma(p + ivec2(2, 1), massimo, tex);
	float r_z = luma(p + ivec2(2, 0), massimo, tex);
	float r_w = luma(p + ivec2(1, 0), massimo, tex);
	float u_x = luma(p + ivec2(0, -1), massimo, tex);
	float u_y = luma(p + ivec2(1, -1), massimo, tex);
	float u_z = luma(p + ivec2(1, 2), massimo, tex);
	float u_w = luma(p + ivec2(0, 2), massimo, tex);
	float media = (l_y + l_z + r_x + r_w) * 0.25;
	vec4 sx = vec4(l_x, l_y, l_z, l_w) - media;
	vec4 dx = vec4(r_x, r_y, r_z, r_w) - media;
	vec4 su = vec4(u_x, u_y, u_z, u_w) - media;
	float cw = c - media;
	float somma = abs(sx.x) + abs(sx.y) + abs(sx.z) + abs(sx.w) + abs(dx.x) + abs(dx.y) + abs(dx.z) + abs(dx.w)
		+ abs(su.x) + abs(su.y) + abs(su.z) + abs(su.w);
	float std = 2.181818 / max(somma, 1e-4);
	vec2 a = peso(pl.x, pl.y + 1.0, su.x, std);
	a += peso(pl.x - 1.0, pl.y + 1.0, su.y, std);
	a += peso(pl.x - 1.0, pl.y - 2.0, su.z, std);
	a += peso(pl.x, pl.y - 2.0, su.w, std);
	a += peso(pl.x + 1.0, pl.y - 1.0, sx.x, std);
	a += peso(pl.x, pl.y - 1.0, sx.y, std);
	a += peso(pl.x, pl.y, sx.z, std);
	a += peso(pl.x + 1.0, pl.y, sx.w, std);
	a += peso(pl.x - 1.0, pl.y - 1.0, dx.x, std);
	a += peso(pl.x - 2.0, pl.y - 1.0, dx.y, std);
	a += peso(pl.x - 2.0, pl.y, dx.z, std);
	a += peso(pl.x - 1.0, pl.y, dx.w, std);
	float finale = a.y / a.x;
	float massimo_y = max(max(sx.y, sx.z), max(dx.x, dx.w));
	float minimo_y = min(min(sx.y, sx.z), min(dx.x, dx.w));
	finale = clamp(nitidezza * finale, minimo_y, massimo_y);
	float delta = clamp(finale - cw, -23.0 / 255.0, 23.0 / 255.0);
	return clamp(colore + vec3(delta), 0.0, 1.0);
}

// Riga 61: AMD FidelityFX Super Resolution 1 (FSR 1), parte EASU (ingrandimento con ricostruzione dei bordi), portata
// da ffx_fsr1.h (Copyright (c) 2021 Advanced Micro Devices, Inc., licenza MIT: testo in CREDITS.md). Al posto delle
// "gather" dell'originale si leggono i 12 pixel con texelFetch; stessi pesi, stessa direzione, stesso antialone.
// RCAS (l'affilatura di FSR) va dopo l'ingrandimento a piena risoluzione: un secondo passaggio così sul telefono costa
// troppo, quindi si affila prima, sui pixel di partenza, con la stessa formula (vedi fsr_rcas_sorgente).
vec3 _fsr_px(sampler2D tex, ivec2 p, ivec2 m) {
	return texelFetch(tex, clamp(p, ivec2(0), m), 0).rgb;
}

void _fsr_tap(inout vec3 a_c, inout float a_w, vec2 off, vec2 dir, vec2 len, float lob, float clp, vec3 c) {
	vec2 v = vec2(off.x * dir.x + off.y * dir.y, off.x * -dir.y + off.y * dir.x);
	v *= len;
	float d2 = min(dot(v, v), clp);
	float w_b = 2.0 / 5.0 * d2 - 1.0;
	float w_a = lob * d2 - 1.0;
	w_b *= w_b;
	w_a *= w_a;
	w_b = 25.0 / 16.0 * w_b - (25.0 / 16.0 - 1.0);
	float w = w_b * w_a;
	a_c += c * w;
	a_w += w;
}

void _fsr_set(inout vec2 dir, inout float len, float w, float l_a, float l_b, float l_c, float l_d, float l_e) {
	float dc = l_d - l_c;
	float cb = l_c - l_b;
	float len_x = 1.0 / max(max(abs(dc), abs(cb)), 1e-5);
	float dir_x = l_d - l_b;
	dir.x += dir_x * w;
	len_x = clamp(abs(dir_x) * len_x, 0.0, 1.0);
	len += len_x * len_x * w;
	float ec = l_e - l_c;
	float ca = l_c - l_a;
	float len_y = 1.0 / max(max(abs(ec), abs(ca)), 1e-5);
	float dir_y = l_e - l_a;
	dir.y += dir_y * w;
	len_y = clamp(abs(dir_y) * len_y, 0.0, 1.0);
	len += len_y * len_y * w;
}

vec3 fsr_rcas_sorgente(sampler2D tex, ivec2 p, ivec2 m, float forza) {
	// RCAS sul pixel di partenza: la croce attorno, nitidezza limitata per non creare aloni (stessa formula di FsrRcasF).
	vec3 b = _fsr_px(tex, p + ivec2(0, -1), m);
	vec3 d = _fsr_px(tex, p + ivec2(-1, 0), m);
	vec3 e = _fsr_px(tex, p, m);
	vec3 f = _fsr_px(tex, p + ivec2(1, 0), m);
	vec3 h = _fsr_px(tex, p + ivec2(0, 1), m);
	vec3 mn4 = min(min(b, d), min(f, h));
	vec3 mx4 = max(max(b, d), max(f, h));
	vec3 hit_min = min(mn4, e) / max(4.0 * mx4, vec3(1e-5));
	vec3 hit_max = (1.0 - max(mx4, e)) / min(4.0 * mn4 - 4.0, vec3(-1e-5));
	vec3 lobe_rgb = max(-hit_min, hit_max);
	float lobe = max(-0.1875, min(max(lobe_rgb.r, max(lobe_rgb.g, lobe_rgb.b)), 0.0)) * forza;
	return (lobe * (b + d + h + f) + e) / (4.0 * lobe + 1.0);
}

vec3 fsr(sampler2D tex, vec2 uv, float forza) {
	ivec2 dim = textureSize(tex, 0);
	ivec2 m = dim - ivec2(1);
	vec2 pp = uv * vec2(dim) - 0.5;
	vec2 fp = floor(pp);
	pp -= fp;
	ivec2 q = ivec2(fp);
	//    b c
	//  e f g h
	//  i j k l
	//    n o
	vec3 b = fsr_rcas_sorgente(tex, q + ivec2(0, -1), m, forza);
	vec3 c = fsr_rcas_sorgente(tex, q + ivec2(1, -1), m, forza);
	vec3 e = fsr_rcas_sorgente(tex, q + ivec2(-1, 0), m, forza);
	vec3 f = fsr_rcas_sorgente(tex, q, m, forza);
	vec3 g = fsr_rcas_sorgente(tex, q + ivec2(1, 0), m, forza);
	vec3 h = fsr_rcas_sorgente(tex, q + ivec2(2, 0), m, forza);
	vec3 i = fsr_rcas_sorgente(tex, q + ivec2(-1, 1), m, forza);
	vec3 j = fsr_rcas_sorgente(tex, q + ivec2(0, 1), m, forza);
	vec3 k = fsr_rcas_sorgente(tex, q + ivec2(1, 1), m, forza);
	vec3 l = fsr_rcas_sorgente(tex, q + ivec2(2, 1), m, forza);
	vec3 n = fsr_rcas_sorgente(tex, q + ivec2(0, 2), m, forza);
	vec3 o = fsr_rcas_sorgente(tex, q + ivec2(1, 2), m, forza);
	// Luminosità approssimata (verde più metà di rosso e blu), come nell'originale.
	float bl = b.b * 0.5 + (b.r * 0.5 + b.g);
	float cl = c.b * 0.5 + (c.r * 0.5 + c.g);
	float el = e.b * 0.5 + (e.r * 0.5 + e.g);
	float fl = f.b * 0.5 + (f.r * 0.5 + f.g);
	float gl = g.b * 0.5 + (g.r * 0.5 + g.g);
	float hl = h.b * 0.5 + (h.r * 0.5 + h.g);
	float il = i.b * 0.5 + (i.r * 0.5 + i.g);
	float jl = j.b * 0.5 + (j.r * 0.5 + j.g);
	float kl = k.b * 0.5 + (k.r * 0.5 + k.g);
	float ll = l.b * 0.5 + (l.r * 0.5 + l.g);
	float nl = n.b * 0.5 + (n.r * 0.5 + n.g);
	float ol = o.b * 0.5 + (o.r * 0.5 + o.g);
	vec2 dir = vec2(0.0);
	float len = 0.0;
	_fsr_set(dir, len, (1.0 - pp.x) * (1.0 - pp.y), bl, el, fl, gl, jl);
	_fsr_set(dir, len, pp.x * (1.0 - pp.y), cl, fl, gl, hl, kl);
	_fsr_set(dir, len, (1.0 - pp.x) * pp.y, fl, il, jl, kl, nl);
	_fsr_set(dir, len, pp.x * pp.y, gl, jl, kl, ll, ol);
	vec2 dir2 = dir * dir;
	float dir_r = dir2.x + dir2.y;
	bool zero = dir_r < 1.0 / 32768.0;
	dir_r = zero ? 1.0 : inversesqrt(dir_r);
	dir.x = zero ? 1.0 : dir.x;
	dir *= dir_r;
	len = len * 0.5;
	len *= len;
	float stretch = dot(dir, dir) / max(max(abs(dir.x), abs(dir.y)), 1e-5);
	vec2 len2 = vec2(1.0 + (stretch - 1.0) * len, 1.0 - 0.5 * len);
	float lob = 0.5 + ((1.0 / 4.0 - 0.04) - 0.5) * len;
	float clp = 1.0 / lob;
	vec3 min4 = min(min(f, g), min(j, k));
	vec3 max4 = max(max(f, g), max(j, k));
	vec3 a_c = vec3(0.0);
	float a_w = 0.0;
	_fsr_tap(a_c, a_w, vec2(0.0, -1.0) - pp, dir, len2, lob, clp, b);
	_fsr_tap(a_c, a_w, vec2(1.0, -1.0) - pp, dir, len2, lob, clp, c);
	_fsr_tap(a_c, a_w, vec2(-1.0, 1.0) - pp, dir, len2, lob, clp, i);
	_fsr_tap(a_c, a_w, vec2(0.0, 1.0) - pp, dir, len2, lob, clp, j);
	_fsr_tap(a_c, a_w, vec2(0.0, 0.0) - pp, dir, len2, lob, clp, f);
	_fsr_tap(a_c, a_w, vec2(-1.0, 0.0) - pp, dir, len2, lob, clp, e);
	_fsr_tap(a_c, a_w, vec2(1.0, 1.0) - pp, dir, len2, lob, clp, k);
	_fsr_tap(a_c, a_w, vec2(2.0, 1.0) - pp, dir, len2, lob, clp, l);
	_fsr_tap(a_c, a_w, vec2(2.0, 0.0) - pp, dir, len2, lob, clp, h);
	_fsr_tap(a_c, a_w, vec2(1.0, 0.0) - pp, dir, len2, lob, clp, g);
	_fsr_tap(a_c, a_w, vec2(1.0, 2.0) - pp, dir, len2, lob, clp, o);
	_fsr_tap(a_c, a_w, vec2(0.0, 2.0) - pp, dir, len2, lob, clp, n);
	return min(max4, max(min4, a_c / a_w));
}

vec3 liscio(sampler2D tex, vec2 uv) {
	// "Sharp bilinear": dentro il pixel colore pieno, solo il bordo si sfuma (largo un pixel dello schermo).
	vec2 dim = vec2(textureSize(tex, 0));
	vec2 pix = uv * dim;
	vec2 cucitura = floor(pix + 0.5);
	vec2 passo = max(fwidth(pix), vec2(1e-4));
	pix = cucitura + clamp((pix - cucitura) / passo, -0.5, 0.5);
	return texture(tex, pix / dim).rgb;
}

vec3 daltonizza(vec3 c, int tipo) {
	float l = 17.8824 * c.r + 43.5161 * c.g + 4.11935 * c.b;
	float m = 3.45565 * c.r + 27.1554 * c.g + 3.86714 * c.b;
	float s = 0.0299566 * c.r + 0.184309 * c.g + 1.46709 * c.b;
	if (tipo == 1) {
		l = 2.02344 * m - 2.52581 * s;
	} else if (tipo == 2) {
		m = 0.494207 * l + 1.24827 * s;
	} else {
		s = -0.395913 * l + 0.801109 * m;
	}
	vec3 visto = vec3(
		0.0809444479 * l - 0.130504409 * m + 0.116721066 * s,
		-0.0102485335 * l + 0.0540193266 * m - 0.113614708 * s,
		-0.000365296938 * l - 0.00412161469 * m + 0.693511405 * s);
	vec3 errore = c - visto;
	// Sposta ciò che non si distingue verso i colori che si vedono bene.
	return clamp(c + vec3(0.0, 0.7 * errore.r + errore.g, 0.7 * errore.r + errore.b), 0.0, 1.0);
}

vec3 nitido(sampler2D tex, vec2 uv) {
	ivec2 dim = textureSize(tex, 0);
	return texelFetch(tex, clamp(ivec2(floor(uv * vec2(dim))), ivec2(0), dim - ivec2(1)), 0).rgb;
}

// Grana di pellicola più forte dove l'immagine è più buia (riga 63c, punto 1).
// Adattata da "Darkness-Weighted Film Grain Effect" di Joshulties (godotshaders.com/shader/darkness-weighted-film-grain-effect/,
// CC0, a sua volta da "Grain (Old Movie)" di zuwiwano). Cambiato: niente inversione finale dell'immagine, il tempo gira su
// 50 secondi (con TIME grande i numeri perdono precisione), forza ed esponente tarati sul buio del gioco.
vec3 grana_nel_buio(vec3 c, vec2 uv, float t) {
	float buio = 1.0 - dot(c, vec3(0.299, 0.587, 0.114));
	float x = (uv.x + 4.0) * (uv.y + 4.0) * (mod(t, 50.0) * 10.0 + 1.0);
	float grano = mod(mod(x, 13.0) * mod(x, 123.0), 0.01) - 0.005;
	return c + grano * pow(max(buio, 0.0), 8.0) * 20.0;
}

vec3 colori_del_film(vec3 c, vec2 uv) {
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c *= mix(vec3(0.86, 0.93, 1.1), vec3(1.07, 1.0, 0.9), smoothstep(0.12, 0.65, l));   // ombre fredde, luci calde
	c = mix(vec3(l), c, 0.8);   // riga 12b: base più spenta, l'accento della zona spicca                                                          // colori più uniformi
	vec2 d = uv - 0.5;
	c *= 1.0 - dot(d, d) * 0.6;                                                         // bordi più scuri
	return c;
}

void fragment() {
	vec3 c;
	if (filtro == 3) {
		c = fsr(sorgente, UV, clamp((nitidezza - 1.0) * 0.5, 0.0, 1.0));
	} else if (filtro == 2) {
		c = sgsr(sorgente, UV);
	} else if (filtro == 1) {
		c = liscio(sorgente, UV);
	} else {
		c = nitido(sorgente, UV);
	}
	if (hdr) {
		c = da_lineare(c);
	}
	if (bagliore > 0.0) {
		c += texture(bagliore_tex, UV).rgb * bagliore;
	}
	if (toni) {
		c = colori_del_film(c, UV);
		c = grana_nel_buio(c, FRAGCOORD.xy * SCREEN_PIXEL_SIZE, TIME);
	}
	if (daltonismo > 0) {
		c = daltonizza(clamp(c, 0.0, 1.0), daltonismo);
	}
	c = pow(max(c, vec3(0.0)), vec3(1.0 / gamma_scelta));
	c = clamp((c - 0.5) * contrasto + 0.5, 0.0, 1.0);
	if (carboncino > 0.0) {
		// Carta grezza e carboncino: luminosità a toni di grafite, tratteggio obliquo nelle ombre, grana, bordi scuri.
		float l = dot(c, vec3(0.3, 0.59, 0.11));
		vec2 px = floor(FRAGCOORD.xy * 0.5);
		float grana = fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453);
		float tratto = step(mod(px.x + px.y, 3.0), 0.5) * (1.0 - smoothstep(0.12, 0.45, l));   // passo intero: niente bande larghe
		float v = clamp(l * 1.25 + 0.04 - 0.1 * tratto + (grana - 0.5) * 0.09, 0.0, 1.0);
		vec3 carta = mix(vec3(0.07, 0.065, 0.06), vec3(0.8, 0.76, 0.68), v);
		carta *= 1.0 - 0.55 * smoothstep(0.3, 0.75, length(UV - 0.5) * 1.3);
		c = mix(c, carta, clamp(carboncino, 0.0, 1.0));
	}
	COLOR = vec4(c, 1.0);
}
