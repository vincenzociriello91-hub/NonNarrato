shader_type canvas_item;
render_mode unshaded;
// Riga 56c: passaggio HDR dopo il mondo. Il mondo si disegna come sempre (stessa luce, pixel per pixel); qui la sua
// immagine entra in un viewport HDR (il motore la porta in lineare con la decodifica sRGB vera) e solo le parti quasi
// bianche (fuochi, magie, scintille: il canale più forte sopra "soglia") vanno oltre il bianco. Il glow del motore
// prende solo quelle (soglia 1); vista.gdshader torna allo schermo con la codifica sRGB esatta, quindi sotto la soglia
// l'immagine resta identica, e i pixel oltre il bianco tornano al loro colore (stessa tinta, canale più forte a 1).

uniform float soglia = 0.85;   // a schermo: da qui in su la luce comincia a superare il bianco
uniform float forza = 3.0;     // quanto oltre il bianco va un pixel bianco pieno (1 + forza)

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float m = pow(max(max(c.r, c.g), c.b), 1.0 / 2.4);   // il canale più forte, circa a schermo
	float k = smoothstep(soglia, 1.0, m);
	// La spinta cresce coi canali forti (colore normalizzato al quadrato): il glow di una fiamma resta arancio, non giallo.
	vec3 tinta = c / max(max(max(c.r, c.g), c.b), 0.0001);
	COLOR = vec4(c * (1.0 + forza * k * k * tinta * tinta), 1.0);
}
