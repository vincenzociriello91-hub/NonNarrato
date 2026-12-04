extends CanvasLayer
# Hud, parte comune (riga 63, passo 4: file diviso in una catena, ogni file estende il precedente).
# Qui: tasti a schermo: disposizione, misure, scritte, spostamento.

# Stile dell'interfaccia (guida di stile, punto 10): nero, argento consumato, un solo accento (il cremisi della vita).
const ARGENTO := Color(0.72, 0.7, 0.78)
const ARGENTO_SCURO := Color(0.4, 0.38, 0.45)
const FONDO := Color(0.025, 0.02, 0.04, 0.86)
const TESTO := Color(0.9, 0.88, 0.94)
const ACCENTO := Color(0.74, 0.14, 0.18)
const OSSO := Color(0.8, 0.76, 0.64)        # stamina
const ACQUA := Color(0.56, 0.7, 0.84)       # respiro


class Barre extends Control:
	# Vita, stamina e respiro: tre barre uguali, una sotto l'altra, con la stessa cornice d'argento e la stessa icona a
	# sinistra (issue #8). La vita è a tacche (una per punto). Quando un valore cala resta per un attimo una scia chiara
	# della parte persa: la perdita si vede. Stamina e respiro compaiono solo quando servono, sempre nello stesso posto.
	const LARGO := 156.0
	const ALTO := 10.0
	const PASSO := 18.0
	const X := 22.0
	const ATTESA_SCIA := 0.35
	const CALO_SCIA := 0.8
	var vita := 5
	var massima := 5
	var esausto := false
	var soglia_pericolo := 2     # come la musica: a questa vita o meno il cuore batte (dati/musica.json)
	var battito := 0.0           # 0..1, il colpo del cuore della barra della vita in pericolo
	var k := 1.0                 # grandezza (disegnata già grande: niente sfocatura)
	var _voci := {
		"vita": {"valore": 1.0, "scia": 1.0, "attesa": 0.0, "alfa": 1.0},
		"stamina": {"valore": 1.0, "scia": 1.0, "attesa": 0.0, "alfa": 0.0},
		"respiro": {"valore": 1.0, "scia": 1.0, "attesa": 0.0, "alfa": 0.0},
	}
	var _tempo := 0.0
	var _t_fiamma := 0.0

	func pulsa() -> bool:
		return vita > 0 and vita <= soglia_pericolo

	func imposta(nome: String, valore: float) -> void:
		var v: Dictionary = _voci[nome]
		valore = clampf(valore, 0.0, 1.0)
		if valore < float(v["valore"]) - 0.0001:
			# Un calo nuovo (la scia aveva raggiunto il valore) aspetta un attimo; durante un calo continuo (arrampicata,
			# apnea) la scia continua a scendere: prima ripartiva l'attesa a ogni fotogramma e la barra sembrava piena.
			if float(v["scia"]) <= float(v["valore"]) + 0.001:
				v["scia"] = float(v["valore"])
				v["attesa"] = ATTESA_SCIA
		elif valore > float(v["valore"]):
			v["scia"] = maxf(float(v["scia"]), valore)
		v["valore"] = valore

	func valore(nome: String) -> float:
		return float(_voci[nome]["valore"])

	func visibile(nome: String) -> bool:
		return float(_voci[nome]["alfa"]) > 0.02

	func scia(nome: String) -> float:
		return float(_voci[nome]["scia"])

	func avanza(delta: float) -> void:
		_tempo += delta
		# Cuore in pericolo: due colpi ravvicinati e una pausa, al ritmo del battito della musica (1,05 s).
		var fase := fmod(_tempo / 1.05, 1.0)
		battito = 0.0
		if pulsa():
			if fase < 0.3:
				battito = sin(fase / 0.3 * PI)
			elif fase < 0.6:
				battito = 0.6 * sin((fase - 0.3) / 0.3 * PI)
		_t_fiamma += delta
		var ridisegna := pulsa() or esausto
		if _t_fiamma >= 0.05:   # le icone tremano come fiamme: venti ridisegni al secondo bastano
			_t_fiamma = 0.0
			ridisegna = true
		for nome: String in _voci:
			var v: Dictionary = _voci[nome]
			var val := float(v["valore"])
			if float(v["attesa"]) > 0.0:
				v["attesa"] = float(v["attesa"]) - delta
			elif float(v["scia"]) > val:
				v["scia"] = maxf(val, float(v["scia"]) - CALO_SCIA * delta)
				ridisegna = true
			if nome != "vita":
				var voluta := 1.0 if val < 0.999 or float(v["scia"]) > val + 0.001 else 0.0
				var a := move_toward(float(v["alfa"]), voluta, delta * 4.0)
				if a != float(v["alfa"]):
					v["alfa"] = a
					ridisegna = true
		if ridisegna:
			queue_redraw()

	func altezza() -> float:
		return (PASSO * 2.0 + ALTO) * k

	func altezza_visibile() -> float:
		# Controllo da capo (riga 48, "vuoto nell'HUD"): stamina e respiro spenti non lasciano il loro posto vuoto; le
		# righe accese scorrono su e giù con la loro trasparenza, e sotto le risorse le seguono.
		var h := ALTO
		for nome: String in ["stamina", "respiro"]:
			h += PASSO * float(_voci[nome]["alfa"])
		return h * k

	func _y_riga(i: int) -> float:
		var y := 0.0
		var nomi := ["vita", "stamina", "respiro"]
		for j in i:
			y += PASSO * (1.0 if j == 0 else float(_voci[nomi[j]]["alfa"]))
		return y

	func _draw() -> void:
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
		var righe := [["vita", ACCENTO], ["stamina", ACCENTO if esausto else OSSO], ["respiro", ACQUA]]
		for i in righe.size():
			var nome: String = righe[i][0]
			var colore: Color = righe[i][1]
			var v: Dictionary = _voci[nome]
			var alfa := float(v["alfa"])
			if alfa <= 0.0:
				continue
			var y := _y_riga(i)
			var critica := nome == "vita" and pulsa()
			if critica:
				colore = colore.lerp(Color(0.98, 0.22, 0.24), battito * (1.0 if vita <= 1 else 0.7))
			elif nome == "stamina" and esausto:
				colore = colore.lerp(OSSO, 0.5 + 0.5 * sin(_tempo * 9.0))
			var ombra := Color(0, 0, 0, 0.55 * alfa)
			Hud.disegna_icona(self, nome, Vector2(8, y + ALTO * 0.5 + 1), ombra)
			Hud.disegna_icona(self, nome, Vector2(8, y + ALTO * 0.5), Color(colore, alfa))
			var cornice := Rect2(X, y, LARGO, ALTO)
			if critica:   # a ogni colpo la barra si gonfia e un bagliore cremisi le sfugge attorno
				draw_rect(cornice.grow(1.0 + 3.0 * battito), Color(ACCENTO, 0.38 * battito * alfa))
				cornice = cornice.grow(0.8 * battito)
			draw_rect(cornice.grow(1.0), Color(0, 0, 0, 0.6 * alfa))
			draw_rect(cornice, Color(FONDO, FONDO.a * alfa))
			var dentro := cornice.grow(-2.0)
			var scia_v := float(v["scia"])
			var val := float(v["valore"])
			if scia_v > val:
				draw_rect(Rect2(dentro.position.x + dentro.size.x * val, dentro.position.y, dentro.size.x * (scia_v - val), dentro.size.y),
						Color(0.95, 0.9, 0.86, 0.38 * alfa))
			draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * val, dentro.size.y)), Color(colore, alfa))
			draw_rect(Rect2(dentro.position, Vector2(dentro.size.x * val, 2.0)), Color(1, 1, 1, 0.18 * alfa))
			if nome == "vita" and massima > 1:
				for t in range(1, massima):
					var x := dentro.position.x + dentro.size.x * float(t) / float(massima)
					draw_line(Vector2(x, dentro.position.y), Vector2(x, dentro.end.y), Color(FONDO, alfa), 2.0)
			var allarme := critica or (nome == "stamina" and esausto)
			var ritmo := 0.5 + 0.5 * sin(_tempo * 9.0) if nome == "stamina" else battito
			# Il cremisi è solo della vita (un solo accento): la stamina sfinita lampeggia color osso.
			var bordo := (OSSO.lerp(Color.WHITE, ritmo) if nome == "stamina" else ACCENTO.lerp(Color(1, 0.4, 0.4), ritmo)) if allarme else ARGENTO
			draw_rect(cornice, Color(bordo, 0.9 * alfa), false, 1.5 if allarme else 1.0)


class Risorse extends Control:
	# Riga sotto le barre: il numero del sogno e le armi a distanza come icona e numero (issue #8). L'arma scelta ha
	# una cornice d'argento ed è piena; le altre sono più tenui. Un'arma scarica ha il numero nel colore d'accento.
	const GRANDEZZA := 16
	var k := 1.0
	var sogno := 1
	var voci: Array = []          # [arma, colpi, scelta, puo_tirare]
	var _caselle: Array = []      # Rect2 per voce (per le prove)
	var _t_fiamma := 0.0

	func _process(delta: float) -> void:
		_t_fiamma += delta
		if _t_fiamma >= 0.05 and is_visible_in_tree():   # le icone tremano come fiamme (riga 58)
			_t_fiamma = 0.0
			queue_redraw()

	func grandezza() -> int:
		return roundi(GRANDEZZA * k)

	func larghezza_testo(t: String) -> float:
		return ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, grandezza()).x

	func ricalcola() -> void:
		var x := 0.0
		_caselle.clear()
		x += 18.0 * k + larghezza_testo(str(sogno)) + 18.0 * k
		for v: Array in voci:
			var largo := 26.0 * k + larghezza_testo(str(v[1])) + 6.0 * k
			_caselle.append(Rect2(x, 0, largo, 22.0 * k))
			x += largo + 6.0 * k
		size = Vector2(x, 22.0 * k)
		queue_redraw()

	func _icona(tipo: String, centro: Vector2, colore: Color) -> void:
		draw_set_transform(centro, 0.0, Vector2(k, k))
		# Contorno scuro tutto intorno (revisione della riga 58: davanti a una fiamma l'icona si perdeva). Niente velo
		# sotto l'HUD (decisione di Vincenzo, riga 48a): solo l'icona ripetuta scura, spostata di un pixel per lato.
		var scura := Color(0.0, 0.0, 0.0, 0.85 * colore.a)
		for d: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			Hud.disegna_icona(self, tipo, d, scura)
		Hud.disegna_icona(self, tipo, Vector2.ZERO, colore)
		draw_set_transform(Vector2.ZERO)

	func casella_scelta() -> Rect2:
		for i in voci.size():
			if bool(voci[i][2]):
				return _caselle[i]
		return Rect2()

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		_icona("sogno", Vector2(8, 12) * k, Color(0, 0, 0, 0.55))
		_icona("sogno", Vector2(8, 11) * k, ARGENTO)
		_testo(font, Vector2(18, 17) * k, str(sogno), ARGENTO)
		var sep := 18.0 * k + larghezza_testo(str(sogno)) + 9.0 * k
		draw_line(Vector2(sep, 3.0 * k), Vector2(sep, 19.0 * k), ARGENTO_SCURO, 1.0)
		for i in voci.size():
			var v: Array = voci[i]
			var r: Rect2 = _caselle[i]
			var scelta := bool(v[2])
			var colore := TESTO if scelta else Color(ARGENTO, 0.85)
			if scelta:
				draw_rect(r, ARGENTO, false, 1.5)   # riga 48a: solo la cornice, senza il riquadro scuro
				# Riga 51: una sola voce (l'arma in mano): niente riga cremisi, che sembrava un avviso.
			var ci := r.position + Vector2(14, 11) * k
			_icona(String(v[0]), ci + Vector2(0, k), Color(0, 0, 0, 0.55))
			_icona(String(v[0]), ci, colore)
			var numero := colore if int(v[1]) > 0 or bool(v[3]) else ACCENTO.lightened(0.25)
			_testo(font, r.position + Vector2(26, 17) * k, str(v[1]), numero)

	func _testo(font: Font, dove: Vector2, t: String, colore: Color) -> void:
		draw_string_outline(font, dove, t, HORIZONTAL_ALIGNMENT_LEFT, -1, grandezza(), roundi(4 * k), Color(0, 0, 0, 0.85))
		draw_string(font, dove, t, HORIZONTAL_ALIGNMENT_LEFT, -1, grandezza(), colore)


class Pozioni extends Control:
	# Pozioni in corso: un cerchio del loro colore che si svuota col tempo; la forza (se sommate) in un piccolo numero.
	var voci: Array = []           # [tipo, forza, frazione rimasta]
	var k := 1.0

	func _draw() -> void:
		var x := 0.0
		for v: Array in voci:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(k, k))
			var c := Vector2(x + 11.0, 11.0)
			# Colore smorzato verso l'argento: si distingue il tipo senza aggiungere accenti accesi.
			var colore: Color = (Bottino.COLORI_POZIONE.get(v[0], Color.WHITE) as Color).lerp(ARGENTO, 0.4)
			draw_circle(c, 11.0, Color(0, 0, 0, 0.6))
			draw_circle(c, 10.0, FONDO)
			draw_arc(c, 7.5, -PI * 0.5, -PI * 0.5 + TAU * clampf(float(v[2]), 0.0, 1.0), 24, colore, 3.0)
			draw_circle(c, 3.5, colore)
			draw_arc(c, 10.0, 0.0, TAU, 24, ARGENTO, 1.0)
			draw_set_transform(Vector2.ZERO)
			if float(v[1]) >= 2.0:
				var t := "×%d" % int(v[1])
				var dove := Vector2(x + 17.0, 30.0) * k
				var g := roundi(13 * k)
				draw_string_outline(ThemeDB.fallback_font, dove, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, roundi(3 * k), Color(0, 0, 0, 0.9))
				draw_string(ThemeDB.fallback_font, dove, t, HORIZONTAL_ALIGNMENT_LEFT, -1, g, TESTO)
			x += 34.0


const SCRITTA_MASSIMA := 112.0   # larghezza utile della scritta in un tasto (il cerchio è 128)
const PULSANTI := [
	["attacca", "Colpo", 46.0], ["salta", "Salto", 42.0], ["rotola", "Rotola", 36.0],
	["schiva", "Schiva", 36.0], ["afferra", "Afferra", 34.0], ["tira", "Tira", 34.0],
	["cambia_arma", "Arma", 32.0], ["ancora", "Àncora", 34.0], ["fantasma", "Fantasma", 30.0], ["fiasca", "Fiasca", 32.0], ["pausa", "II", 28.0],
]

var _centri := {}
# Riga 45b: tasti a schermo spostati e ingranditi uno per uno da chi gioca (user://tasti.cfg).
var disposizione := {}           # azione -> {"sposta": Vector2 (in unità della grandezza dei tasti), "scala": float}
var modifica := false
var _scelto := ""
var _pannello_modifica: Control
var _radice: Control
var _gruppo: Control           # angolo in alto a sinistra (barre, risorse, pozioni, oggetto): grandezza e trasparenza regolabili
var _barre: Barre
var _risorse: Risorse
var _testo_armi := ""
var _debug: Label
var _messaggio: Label
var _velo: TextureRect
var _touch: Control
var _leva: VirtualJoystick
var _pulsanti := {}
var _tela := Vector2i(640, 360)
var _scala := 3.0
var _didascalie: VBoxContainer
var _pozioni: Pozioni
var _oggetto: Label
var _pausa := false
func _etichetta(grandezza: int, colore: Color) -> Label:
	var e := Label.new()
	e.add_theme_font_size_override("font_size", grandezza)
	e.add_theme_color_override("font_color", colore)
	e.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	e.add_theme_constant_override("outline_size", 6)
	e.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))   # riga 48a: si legge senza sfondi neri
	e.add_theme_constant_override("shadow_offset_y", 2)
	e.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return e


func _crea_touch() -> void:
	_touch = Control.new()
	_touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(_touch)

	# Leva virtuale: compare dove si appoggia il pollice, nella metà sinistra dello schermo.
	_leva = VirtualJoystick.new()
	_leva.joystick_mode = VirtualJoystick.JOYSTICK_DYNAMIC
	_leva.visibility_mode = VirtualJoystick.VISIBILITY_ALWAYS
	_leva.action_left = &"sinistra"
	_leva.action_right = &"destra"
	_leva.action_up = &"su"
	_leva.action_down = &"giu"
	_touch.add_child(_leva)

	var normale := _cerchio(0.16)
	var premuto := _cerchio(0.45)
	for dati: Array in PULSANTI:
		var p := TouchScreenButton.new()
		p.texture_normal = normale
		p.texture_pressed = premuto
		var forma := CircleShape2D.new()
		forma.radius = 64.0
		p.shape = forma
		p.shape_centered = true
		p.action = dati[0]
		var scritta := Label.new()
		scritta.text = dati[1]
		scritta.size = Vector2(128, 128)
		scritta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		scritta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		scritta.add_theme_font_size_override("font_size", 34)
		scritta.add_theme_color_override("font_color", TESTO)
		scritta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		scritta.add_theme_constant_override("outline_size", 6)
		scritta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if dati[0] == "pausa":
			scritta.add_theme_font_size_override("font_size", 52)   # il segno "II" era alto 6 pixel
		else:
			_adatta_scritta(scritta)   # anche la scritta iniziale entra nel cerchio ("Afferra" a 34 usciva)
		p.add_child(scritta)
		_touch.add_child(p)
		_pulsanti[dati[0]] = {"nodo": p, "raggio": dati[2]}


func _cerchio(pieno: float) -> ImageTexture:
	# Tasto nello stile dell'interfaccia: anello d'argento consumato con un filo scuro intorno, fondo scuro trasparente
	# (premuto: fondo d'argento). Prima era un anello bianco su fondo bianco tenue, che sulla pietra chiara spariva.
	var lato := 128
	var img := Image.create(lato, lato, false, Image.FORMAT_RGBA8)
	var centro := Vector2(63.5, 63.5)
	var fondo := Color(ARGENTO, pieno) if pieno > 0.3 else Color(0.02, 0.02, 0.04, 0.58)
	for y in lato:
		for x in lato:
			var d := Vector2(x, y).distance_to(centro)
			var c := Color(0, 0, 0, 0)
			if d <= 62.5:
				if d >= 60.0:
					c = Color(0, 0, 0, 0.7 * clampf(62.5 - d, 0.0, 1.0))
				elif d >= 55.0:
					c = Color(ARGENTO, 0.92)
				elif d >= 53.5:
					c = Color(0, 0, 0, 0.6)
				else:
					c = fondo
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ disposizione

func _margini() -> Array:
	# Spazio da lasciare libero per notch e bordi curvi: sinistra, alto, destra, basso.
	# "Margini" nelle impostazioni dello schermo: -1 = area sicura del telefono, altrimenti una quota in più.
	var area := get_viewport().get_visible_rect().size
	var extra: float = Impostazioni.leggi("schermo/margini")
	var aggiunta := maxf(0.0, extra) * area.x
	if not OS.has_feature("mobile"):
		return [aggiunta, aggiunta * 0.5, aggiunta, aggiunta * 0.5]
	var finestra := Vector2(get_window().size)
	var sicura := DisplayServer.get_display_safe_area()
	var fattore := finestra.x / maxf(1.0, area.x)
	return [
		maxf(0.0, sicura.position.x) / fattore + aggiunta,
		maxf(0.0, sicura.position.y) / fattore + aggiunta * 0.5,
		maxf(0.0, finestra.x - sicura.end.x) / fattore + aggiunta,
		maxf(0.0, finestra.y - sicura.end.y) / fattore + aggiunta * 0.5,
	]


const LARGO_ANGOLO := 290.0          # larghezza delle scritte dell'angolo in alto a sinistra (a grandezza 1)
const SCALA_HUD_CONSIGLIATA := 1.45   # vita e munizioni leggibili sul telefono (1496x672 come il Pixel)


func scala_hud() -> float:
	# Grandezza dell'angolo in alto a sinistra: la consigliata per la scelta del menu (-1 = consigliata = ×1).
	var scelta: float = Impostazioni.leggi("gioco/dimensione_hud")
	return SCALA_HUD_CONSIGLIATA * (clampf(scelta, 0.7, 1.4) if scelta > 0.0 else 1.0)


func _disponi() -> void:
	if _radice == null:
		return
	var area := get_viewport().get_visible_rect().size
	var m := _margini()
	var kh := scala_hud()
	_gruppo.position = Vector2(m[0] + 16.0, m[1] + 14.0)
	_gruppo.modulate.a = clampf(Impostazioni.leggi("gioco/opacita_hud"), 0.3, 1.0)
	_barre.k = kh
	_barre.size = Vector2(Barre.X + Barre.LARGO, Barre.PASSO * 2.0 + Barre.ALTO) * kh
	_barre.position = Vector2.ZERO
	_barre.queue_redraw()
	_risorse.k = kh
	_risorse.ricalcola()
	_risorse.position = Vector2(2.0, _barre.altezza_visibile() + 10.0 * kh)
	_pozioni.k = kh
	_pozioni.size = Vector2(4 * 34.0, 30.0) * kh
	_pozioni.position = Vector2((Barre.X + Barre.LARGO + 14.0) * kh, -2.0 * kh)
	_pozioni.queue_redraw()
	_oggetto.add_theme_font_size_override("font_size", roundi(15 * kh))
	_oggetto.position = Vector2(2.0, _risorse.position.y + 28.0 * kh)
	_velo.position = Vector2(m[0], m[1])
	_velo.size = Vector2(500.0, 210.0) * kh
	_debug.position = Vector2(m[0] + 16.0, m[1] + 14.0 + 130.0 * kh)
	_debug.visible = Impostazioni.leggi("gioco/debug")
	_oggetto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_oggetto.custom_minimum_size = Vector2.ZERO
	_oggetto.size = Vector2(LARGO_ANGOLO * kh, 0.0)

	var k := Dispositivo.scala_touch()
	var mancino: bool = Impostazioni.leggi("controlli/mancino")
	_touch.modulate.a = Impostazioni.leggi("controlli/opacita_touch")
	_leva.deadzone_ratio = clampf(Impostazioni.leggi("controlli/zona_morta"), 0.05, 0.9)
	# Per chi è mancino la leva va a destra e i tasti a sinistra (disposizione specchiata).
	_leva.position = Vector2(area.x * 0.58 if mancino else m[0], area.y * 0.36)
	_leva.size = Vector2(area.x * 0.42 - (m[2] if mancino else m[0]), area.y * 0.64 - m[3])
	_leva.joystick_size = 150.0 * k
	_leva.tip_size = 64.0 * k
	var bx: float = area.x - m[2]
	var by: float = area.y - m[3]
	var posti := {
		"attacca": Vector2(bx - 96.0 * k, by - 96.0 * k),
		"salta": Vector2(bx - 215.0 * k, by - 78.0 * k),
		"rotola": Vector2(bx - 84.0 * k, by - 212.0 * k),
		"schiva": Vector2(bx - 200.0 * k, by - 186.0 * k),
		"afferra": Vector2(bx - 350.0 * k, by - 104.0 * k),  # compare solo accanto a casse, leve e forzieri
		"tira": Vector2(bx - 318.0 * k, by - 212.0 * k),
		"cambia_arma": Vector2(bx - 112.0 * k, by - 306.0 * k),
		"ancora": Vector2(bx - 236.0 * k, by - 300.0 * k),   # compare solo dentro una corrente, un gorgo o una rete
		"fantasma": Vector2(bx - 350.0 * k, by - 310.0 * k),
		"fiasca": Vector2(bx - 470.0 * k, by - 40.0 * k),   # riga 41: compare solo con la fiasca piena e la vita non piena   # compare solo col fantasma del Non Narrato tenuto da parte
		"pausa": Vector2(bx - 44.0, m[1] + 44.0),
	}
	if mancino:
		for azione: String in posti:
			if azione != "pausa":
				var p: Vector2 = posti[azione]
				posti[azione] = Vector2(m[0] + (bx - p.x), p.y)
	for azione: String in disposizione:   # riga 45b: come li ha messi chi gioca, sempre dentro lo schermo
		if posti.has(azione):
			var d: Dictionary = disposizione[azione]
			var p2: Vector2 = posti[azione] + (d.get("sposta", Vector2.ZERO) as Vector2) * k
			posti[azione] = Vector2(clampf(p2.x, m[0] + 40.0, area.x - m[2] - 40.0), clampf(p2.y, m[1] + 40.0, area.y - m[3] - 40.0))
	# In alto a destra, sotto il tasto di pausa e sopra i tasti a schermo: non coprono mai il personaggio né il messaggio.
	# Anche per chi è mancino: lì a destra c'è solo la leva, più in basso.
	var larghe := maxf(260.0, area.x * 0.22)   # basta per le didascalie più lunghe; il resto va al messaggio
	_didascalie.size = Vector2(larghe, 0.0)
	_didascalie.position = Vector2(area.x - m[2] - 16.0 - larghe, m[1] + 80.0)
	# Il messaggio ha una fascia sua in alto al centro, fra l'angolo di sinistra e le didascalie di destra: le frasi
	# lunghe vanno a capo dentro la fascia. Al 26% copriva il personaggio; largo 60% copriva la scritta del forziere.
	var sinistra: float = m[0] + 16.0 + LARGO_ANGOLO * kh + 16.0
	var destra: float = _didascalie.position.x - 16.0
	var alto: float = maxf(area.y * 0.12, m[1] + 64.0)
	if destra - sinistra < area.x * 0.32:
		# Schermo stretto o angolo molto grande: la fascia accanto all'angolo sarebbe troppo stretta (il messaggio andava a
		# capo cinque volte su 1280 con l'HUD al massimo). Il messaggio scende sotto l'angolo e si allarga.
		sinistra = area.x * 0.18
		alto = maxf(alto, _gruppo.position.y + _oggetto.position.y + 72.0 * kh)
	_messaggio.position = Vector2(sinistra, alto)
	_messaggio.size = Vector2(maxf(200.0, destra - sinistra), 0.0)   # alta quanto le sue righe
	_messaggio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_destra_messaggio = destra
	_scosta_messaggio()
	_centri = posti
	for azione: String in _pulsanti:
		var voce: Dictionary = _pulsanti[azione]
		var nodo: TouchScreenButton = voce["nodo"]
		var raggio: float = float(voce["raggio"]) * (1.0 if azione == "pausa" else k) \
				* float((disposizione.get(azione, {}) as Dictionary).get("scala", 1.0))
		nodo.scale = Vector2.ONE * (raggio / 64.0)
		nodo.position = (posti[azione] as Vector2) - Vector2(64, 64) * nodo.scale
	_aggiorna_touch()


func _aggiorna_touch() -> void:
	_touch.visible = (Controlli.touch and not _pausa) or modifica


func _carica_disposizione() -> void:
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, Salvataggio.file("tasti.cfg")) == OK:
		disposizione = cfg.get_value("tasti", "disposizione", {})


func _salva_disposizione() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("tasti", "disposizione", disposizione)
	Salvataggio.scrivi_cfg(cfg, Salvataggio.file("tasti.cfg"))


func sposta_tasto(azione: String, di: Vector2) -> void:
	var d: Dictionary = disposizione.get(azione, {"sposta": Vector2.ZERO, "scala": 1.0})
	d["sposta"] = (d.get("sposta", Vector2.ZERO) as Vector2) + di / Dispositivo.scala_touch()
	disposizione[azione] = d
	_disponi()


func scala_tasto(azione: String, fattore: float) -> void:
	var d: Dictionary = disposizione.get(azione, {"sposta": Vector2.ZERO, "scala": 1.0})
	d["scala"] = clampf(float(d.get("scala", 1.0)) * fattore, 0.6, 1.8)
	disposizione[azione] = d
	_disponi()


func ripristina_tasti() -> void:
	disposizione = {}
	_salva_disposizione()
	_disponi()


func raggio_tasto(azione: String) -> float:
	return 64.0 * ((_pulsanti[azione]["nodo"] as TouchScreenButton).scale.x) if _pulsanti.has(azione) else 0.0


func modifica_tasti(si: bool) -> void:
	# Riga 45b: modo per spostare (trascinando) e ingrandire (+ e −) i tasti a schermo, uno per uno.
	modifica = si
	_scelto = ""
	if _pannello_modifica == null:
		_pannello_modifica = VBoxContainer.new()
		_pannello_modifica.process_mode = Node.PROCESS_MODE_ALWAYS
		_pannello_modifica.position = Vector2(40, 120)
		var spiega := Label.new()
		spiega.text = "Trascina un tasto per spostarlo; + e − ingrandiscono quello scelto."
		spiega.add_theme_font_size_override("font_size", 20)
		_pannello_modifica.add_child(spiega)
		for voce: Array in [["+", func() -> void: _scala_scelto(1.1)], ["−", func() -> void: _scala_scelto(1.0 / 1.1)],
				["Ripristina", ripristina_tasti], ["Fatto", func() -> void:
					modifica_tasti(false)
					var p := get_tree().current_scene
					if p != null and "menu" in p:
						(p.get("menu") as Node).call("apri")]]:
			var b := Button.new()
			b.text = String(voce[0])
			b.custom_minimum_size = Vector2(160, 48)
			b.pressed.connect(voce[1])
			_pannello_modifica.add_child(b)
		add_child(_pannello_modifica)
	_pannello_modifica.visible = si
	process_mode = Node.PROCESS_MODE_ALWAYS if si else Node.PROCESS_MODE_INHERIT
	if not si:
		_salva_disposizione()
	_aggiorna_touch()


func _scala_scelto(fattore: float) -> void:
	if _scelto != "":
		scala_tasto(_scelto, fattore)


func _unhandled_input(evento: InputEvent) -> void:
	if not modifica or evento.device == InputEvent.DEVICE_ID_EMULATION:
		return   # revisione 62 (grave 8): il clic simulato da un tocco sposterebbe il tasto del doppio
	var punto := Vector2.INF
	if evento is InputEventScreenTouch and (evento as InputEventScreenTouch).pressed:
		punto = (evento as InputEventScreenTouch).position
	elif evento is InputEventMouseButton and (evento as InputEventMouseButton).pressed:
		punto = (evento as InputEventMouseButton).position
	if punto != Vector2.INF:
		_scelto = ""
		var migliore := 90.0
		for azione: String in _centri:
			var dd := (_centri[azione] as Vector2).distance_to(punto)
			if dd < migliore:
				migliore = dd
				_scelto = azione
		return
	if _scelto == "":
		return
	if evento is InputEventScreenDrag:
		sposta_tasto(_scelto, (evento as InputEventScreenDrag).relative)
	elif evento is InputEventMouseMotion and ((evento as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		sposta_tasto(_scelto, (evento as InputEventMouseMotion).relative)


func misure(tela: Vector2i, scala: float) -> void:
	_tela = tela
	_scala = scala


func in_pausa(v: bool) -> void:
	_pausa = v
	_aggiorna_touch()


func centro_tasto(azione: String) -> Vector2:
	# Dove sta il tasto a schermo (in unità dell'interfaccia): serve al bot per "toccarlo".
	return _centri.get(azione, Vector2.ZERO)


func tasto_visibile(azione: String) -> bool:
	return _touch.visible and _pulsanti.has(azione) and (_pulsanti[azione]["nodo"] as TouchScreenButton).visible


func testo_armi() -> String:
	# Le armi come le mostra la riga delle risorse, in parole (per il bot e le prove): la scelta tra parentesi.
	return _testo_armi


func testo_tasto(azione: String) -> String:
	if not _pulsanti.has(azione):
		return ""
	return ((_pulsanti[azione]["nodo"] as TouchScreenButton).get_child(0) as Label).text


func _scrivi_tasto(azione: String, testo: String) -> void:
	# La scritta entra sempre nel cerchio: se è lunga il carattere si rimpicciolisce invece di tagliarla.
	var scritta := (_pulsanti[azione]["nodo"] as TouchScreenButton).get_child(0) as Label
	if scritta.text == testo:
		return
	scritta.text = testo
	_adatta_scritta(scritta)


func _adatta_scritta(scritta: Label) -> void:
	var grandezza := 34
	while grandezza > 16 and _larghezza_scritta(scritta.text, grandezza) > SCRITTA_MASSIMA:
		grandezza -= 2
	scritta.add_theme_font_size_override("font_size", grandezza)


func _larghezza_scritta(testo: String, grandezza: int) -> float:
	return ThemeDB.fallback_font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, grandezza).x


func tasti_tagliati() -> Array:
	# Per le prove: tasti la cui scritta non entra nel cerchio.
	var tagliati: Array = []
	for azione: String in _pulsanti:
		var scritta := (_pulsanti[azione]["nodo"] as TouchScreenButton).get_child(0) as Label
		if _larghezza_scritta(scritta.text, scritta.get_theme_font_size("font_size")) > SCRITTA_MASSIMA:
			tagliati.append(azione + ": " + scritta.text)
	return tagliati


func tasti_a_schermo_visibili() -> bool:
	return _touch.visible


# ------------------------------------------------------------------ contenuti

var _destra_messaggio := 0.0


func _scosta_messaggio() -> void:
	# Riga 48: la fila delle risorse dipende dal carattere e dai numeri; il messaggio comincia sempre dopo, se sono sulla
	# stessa altezza (con Alegreya la fila era più larga di LARGO_ANGOLO e il messaggio la copriva).
	var r := _risorse.get_global_rect()
	if _destra_messaggio <= 0.0 or r.end.y < _messaggio.position.y:
		return
	var sinistra := maxf(_messaggio.position.x, r.end.x + 16.0)
	_messaggio.position.x = sinistra
	_messaggio.size.x = maxf(200.0, _destra_messaggio - sinistra)
