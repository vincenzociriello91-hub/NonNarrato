shader_type canvas_item;
render_mode unshaded;
// Riga 63c, punto 1: aria che ondeggia sopra ciò che è finto (miraggi, vedi Finto): l'immagine dietro si sposta piano
// piano seguendo un rumore, come l'aria calda.
// Adattato da "Yoshi's Island Shimmer - Heat Haze Distortion" di Gerardo LCDF
// (godotshaders.com/shader/yoshis-island-shimmer-heat-haze-distortion/, CC0).
// Cambiato: lo spostamento è in pixel dello schermo (non in frazione dello schermo) e scende a zero sui bordi del
// rettangolo, così non resta nessuna cucitura fra la zona che ondeggia e il resto.

uniform sampler2D rumore : repeat_enable, filter_linear;
uniform sampler2D schermo : hint_screen_texture, filter_linear_mipmap;
uniform float forza = 3.0;                     // spostamento massimo, in pixel dello schermo di gioco
uniform vec2 velocita = vec2(0.12, 0.05);
uniform float scala = 1.0;                     // quante volte il rumore si ripete nel rettangolo

void fragment() {
	vec2 n = texture(rumore, UV * scala + TIME * velocita).xy * 2.0 - 1.0;
	vec2 b = min(UV, 1.0 - UV);
	float bordo = smoothstep(0.0, 0.2, b.x) * smoothstep(0.0, 0.2, b.y);
	COLOR = vec4(textureLod(schermo, SCREEN_UV + n * forza * bordo * SCREEN_PIXEL_SIZE, 0.0).rgb, 1.0);
}
