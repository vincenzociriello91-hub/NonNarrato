// Riga 56c: somma additiva "come prima" quando il mondo è disegnato in HDR.
// In HDR il canvas somma in lineare: sopra un fondo già chiaro una nebbia, una foschia o un alone sommati così
// schiarirebbero molto meno di prima (e sul nero molto di più). Qui si legge il fondo (lineare), si somma come
// faceva il canvas senza HDR (in valori di schermo, curva 2,2) e si restituisce solo l'aumento in lineare, da usare
// con blend_add e alfa 1. Dove prima la somma si tagliava al bianco ora va oltre: è lì che nasce il bagliore.
uniform sampler2D schermo_hdr : hint_screen_texture, filter_nearest, repeat_disable;

vec3 somma_come_prima(vec3 colore_lineare, float alfa, vec2 uv_schermo) {
	vec3 fondo = max(texture(schermo_hdr, uv_schermo).rgb, vec3(0.0));
	vec3 fondo_schermo = pow(fondo, vec3(1.0 / 2.2));
	vec3 colore_schermo = pow(max(colore_lineare, vec3(0.0)), vec3(1.0 / 2.2));
	return max(pow(fondo_schermo + colore_schermo * alfa, vec3(2.2)) - fondo, vec3(0.0));
}
