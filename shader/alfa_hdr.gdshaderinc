// Riga 56c: trasparenza "come prima" quando il mondo è disegnato in HDR.
// In HDR il canvas mescola in lineare: un velo scuro mezzo trasparente (ombre, sagome in primo piano, bordi) scurirebbe
// molto meno di prima, e un velo chiaro schiarirebbe di più. Si cambia l'alfa perché il risultato a schermo resti quello
// di prima: esatto per i veli neri (qualunque cosa ci sia sotto), stimato su un fondo scuro tipico per gli altri.
global uniform float hdr_2d;

float alfa_come_prima(vec3 colore_lineare, float alfa) {
	if (hdr_2d < 0.5 || alfa <= 0.0 || alfa >= 0.999) {
		return alfa;
	}
	const float FONDO = 0.15;   // fondo tipico a schermo (muri in penombra)
	float s = pow(max(dot(colore_lineare, vec3(0.2126, 0.7152, 0.0722)), 0.0), 1.0 / 2.2);
	float lf = pow(FONDO, 2.2);
	float ls = pow(s, 2.2);
	if (abs(ls - lf) < 0.002) {
		return alfa;
	}
	return clamp((pow(FONDO * (1.0 - alfa) + s * alfa, 2.2) - lf) / (ls - lf), 0.0, 1.0);
}
