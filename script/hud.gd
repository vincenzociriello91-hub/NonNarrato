class_name Hud
extends CanvasLayer
# Interfaccia sopra il gioco: vita, tasti a schermo (solo se si gioca col tocco),
# messaggi e la schermata di debug con FPS e dati del dispositivo.

signal pausa_richiesta


# Stile dell'interfaccia (guida di stile, punto 10): nero, argento consumato, un solo accento (il cremisi della vita).
const ARGENTO := Color(0.72, 0.7, 0.78)
const ARGENTO_SCURO := Color(0.4, 0.38, 0.45)
const FONDO := Color(0.025, 0.02, 0.04, 0.86)
const TESTO := Color(0.9, 0.88, 0.94)
const ACCENTO := Color(0.74, 0.14, 0.18)
const OSSO := Color(0.8, 0.76, 0.64)        # stamina
const ACQUA := Color(0.56, 0.7, 0.84)       # respiro


static func tremolio(tipo: String, t: float) -> float:
	# Riga 58: -1..1, come una fiammella. Tre onde di velocità diverse e una fase per ogni icona (dal nome), così le
	# icone accanto non respirano tutte insieme.
	var f := float(tipo.hash() % 628) * 0.01
	return 0.5 * sin(t * 9.0 + f) + 0.3 * sin(t * 15.7 + f * 2.3) + 0.2 * sin(t * 4.1 + f * 0.7)


static func disegna_icona(c: CanvasItem, tipo: String, centro: Vector2, colore: Color) -> void:
	# Icone semplici disegnate a mano, leggibili a 16 pixel.
	if colore.get_luminance() > 0.12:   # non per le ombre nere sotto le icone
		# Riga 58: un piccolo alone caldo che vibra come una fiamma e la luce dell'icona che sale e scende un poco.
		var tr := tremolio(tipo, Time.get_ticks_msec() * 0.001)
		# Alone caldo (non grigio: revisione), con un cuore più chiaro; la fiamma cambia il raggio, non solo la forza.
		var caldo := colore.lerp(Color(1.0, 0.62, 0.3), 0.45)
		c.draw_circle(centro, 9.0 + 1.6 * tr, Color(caldo, colore.a * (0.07 + 0.03 * tr)))
		c.draw_circle(centro, 5.0 + 0.8 * tr, Color(caldo.lightened(0.2), colore.a * (0.08 + 0.04 * tr)))
		colore = colore.lightened(0.07 * tr) if tr > 0.0 else colore.darkened(-0.05 * tr)
	match tipo:
		"vita":
			var r := 6.0
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -r), centro + Vector2(r, 0),
					centro + Vector2(0, r), centro + Vector2(-r, 0)]), colore)
		"stamina":
			c.draw_polyline(PackedVector2Array([centro + Vector2(2, -7), centro + Vector2(-3, 1), centro + Vector2(2, 0),
					centro + Vector2(-2, 7)]), colore, 2.2)
		"respiro":
			c.draw_arc(centro, 5.5, 0.0, TAU, 16, colore, 2.0)
			c.draw_circle(centro + Vector2(-2, -2), 1.4, colore)
		"monete":
			# Riga 42: due monete sovrapposte.
			c.draw_circle(centro + Vector2(-2, 2), 4.5, colore)
			c.draw_circle(centro + Vector2(2, -2), 4.5, colore)
			c.draw_arc(centro + Vector2(2, -2), 4.5, 0.0, TAU, 12, FONDO, 1.0)
		"fiasca":
			# Riga 41: una fiasca panciuta col collo stretto.
			c.draw_circle(centro + Vector2(0, 2), 5.0, colore)
			c.draw_rect(Rect2(centro + Vector2(-1.5, -7), Vector2(3, 5)), colore)
			c.draw_rect(Rect2(centro + Vector2(-2.5, -8), Vector2(5, 1.5)), colore)
		"sogno":
			c.draw_circle(centro, 6.5, colore)
			c.draw_circle(centro + Vector2(3.2, -2.2), 5.6, FONDO)
		"magia":
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(2, -2), centro + Vector2(7, 0),
					centro + Vector2(2, 2), centro + Vector2(0, 7), centro + Vector2(-2, 2), centro + Vector2(-7, 0),
					centro + Vector2(-2, -2)]), colore)
		"dardi":
			# Dardo di balestra: corto e grosso, punta larga, coda squadrata.
			c.draw_line(centro + Vector2(-4, 4), centro + Vector2(2, -2), colore, 3.2)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(6, -6), centro + Vector2(-1, -4), centro + Vector2(4, 1)]), colore)
			c.draw_line(centro + Vector2(-6, 2), centro + Vector2(-2, 6), colore, 2.2)
		"ascia":
			# Ascia da lancio: manico corto in diagonale, lama a mezzaluna in cima.
			c.draw_line(centro + Vector2(-6, 6), centro + Vector2(3, -3), colore, 2.0)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(0, -7), centro + Vector2(5, -6), centro + Vector2(7, -1),
					centro + Vector2(6, 3), centro + Vector2(2, -2)]), colore)
		"frecce":
			# Freccia: asta lunga e sottile, punta piccola, due penne a tacca sulla coda (non una seconda punta).
			c.draw_line(centro + Vector2(-7, 7), centro + Vector2(5, -5), colore, 1.4)
			c.draw_colored_polygon(PackedVector2Array([centro + Vector2(7, -7), centro + Vector2(2, -5.5), centro + Vector2(5.5, -2)]), colore)
			c.draw_line(centro + Vector2(-8, 4), centro + Vector2(-5, 7), colore, 1.4)
			c.draw_line(centro + Vector2(-6, 2), centro + Vector2(-3, 5), colore, 1.4)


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


const TASTO_SOPRA_QUALCUNO := 0.22   # trasparenza di un tasto con un nemico o chi gioca sotto: il nemico si deve vedere
const TASTO_PRINCIPALE_SOPRA := 0.45  # Colpo e Salto servono in combattimento: sbiadiscono meno (a 0,25 sparivano)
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
var _coperti := 0
var _stanza: Stanza
var _sogno := 1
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
var _t_debug := 0.0
var _tela := Vector2i(640, 360)
var _scala := 3.0
var _didascalie: VBoxContainer
var _pozioni: Pozioni
var _oggetto: Label
var _avviso_oggetto: Tween
var _lampo_armi: Tween
var _pausa := false
var _avviso_messaggio: Tween


func _ready() -> void:
	layer = 10
	add_to_group("hud")  # i nemici ci scrivono le loro frasi
	_carica_disposizione()   # riga 45b
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)

	# Velo scuro sfumato dietro l'angolo in alto a sinistra: sopra una torcia accesa le scritte piccole non si leggevano
	# (controllo da giocatore, 0.1.23).
	_velo = TextureRect.new()
	var sfumatura := GradientTexture2D.new()
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.02, 0.68))
	g.set_color(1, Color(0.0, 0.0, 0.02, 0.0))
	sfumatura.gradient = g
	sfumatura.fill = GradientTexture2D.FILL_RADIAL
	sfumatura.fill_from = Vector2(0.0, 0.0)
	sfumatura.fill_to = Vector2(1.0, 1.0)
	sfumatura.width = 128
	sfumatura.height = 64
	_velo.texture = sfumatura
	_velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_velo.stretch_mode = TextureRect.STRETCH_SCALE
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false   # riga 48a (Vincenzo: niente sfondo nero sotto l'HUD): si legge col contorno e l'ombra delle scritte
	_radice.add_child(_velo)

	_gruppo = Control.new()
	_gruppo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(_gruppo)
	_barre = Barre.new()
	_barre.size = Vector2(Barre.X + Barre.LARGO, _barre.altezza())
	_barre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_barre)
	_risorse = Risorse.new()
	_risorse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_risorse)
	_pozioni = Pozioni.new()
	_pozioni.size = Vector2(132, 30)
	_pozioni.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gruppo.add_child(_pozioni)
	_oggetto = _etichetta(15, TESTO)
	_oggetto.modulate.a = 0.0
	_gruppo.add_child(_oggetto)

	_debug = _etichetta(14, Color(0.86, 0.9, 0.86))
	var sfondo := StyleBoxFlat.new()
	sfondo.bg_color = Color(0.02, 0.02, 0.04, 0.6)
	sfondo.set_content_margin_all(8)
	sfondo.set_corner_radius_all(6)
	_debug.add_theme_stylebox_override("normal", sfondo)
	_radice.add_child(_debug)

	_messaggio = _etichetta(GRANDEZZA_MESSAGGIO, TESTO)
	_messaggio.add_theme_constant_override("outline_size", 7)
	# Riga 48a (Vincenzo: niente sfondo nero sotto le scritte): al posto della fascia scura, contorno più spesso e ombra
	# morbida, così si legge anche sopra i mattoni chiari e i lampadari.
	_messaggio.add_theme_constant_override("outline_size", 9)
	_messaggio.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	_messaggio.add_theme_constant_override("shadow_offset_y", 2)
	_messaggio.add_theme_constant_override("shadow_outline_size", 12)
	_messaggio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_messaggio.modulate.a = 0.0
	_radice.add_child(_messaggio)

	# Didascalie dei suoni (accessibilità): in alto a destra sotto la pausa, ognuna larga quanto il suo testo. Prima
	# erano fasce larghe metà schermo in alto al centro e coprivano il messaggio e la scritta del bot (issue #8).
	_didascalie = VBoxContainer.new()
	_didascalie.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_didascalie.alignment = BoxContainer.ALIGNMENT_BEGIN
	_didascalie.add_theme_constant_override("separation", 4)
	_radice.add_child(_didascalie)

	_crea_touch()
	get_viewport().size_changed.connect(_disponi)
	Controlli.modo_cambiato.connect(func(_tocco: bool) -> void: _aggiorna_touch())
	Impostazioni.cambiata.connect(func(_chiave: String) -> void: _disponi())
	_disponi()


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

func collega(stanza: Stanza, sogno: int) -> void:
	_stanza = stanza
	_sogno = sogno
	var g := stanza.giocatore
	g.vita_cambiata.connect(_su_vita)
	_su_vita(g.vita, g.vita_massima())   # la vita massima vera (crescita, ospiti, patti)
	g.armi_cambiate.connect(_su_armi)
	if not Equipaggiamento.cambiato.is_connected(_su_armi):
		Equipaggiamento.cambiato.connect(_su_armi)   # riga 51: cambiando l'arma dal menu cambia anche il tiro
	_su_armi()
	_risorse.sogno = sogno
	_risorse.ricalcola()
	# Riga 62c: una stanza nuova non si porta dietro la frase della stanza di prima (la nemesi della cripta nel rifugio).
	if _avviso_messaggio != null and _avviso_messaggio.is_valid():
		_avviso_messaggio.kill()
	if _messaggio != null:
		_messaggio.modulate.a = 0.0


func _su_armi() -> void:
	# Armi a distanza: icona e colpi rimasti; la scelta incorniciata; un lampo rosso se è scarica.
	if not is_instance_valid(_stanza) or not is_instance_valid(_stanza.giocatore):
		return
	var g := _stanza.giocatore
	var parti := PackedStringArray()
	var voci: Array = [["fiasca", g.fiasche, false, g.fiasche > 0], ["monete", g.monete, false, true]]   # righe 41 e 42
	# Riga 51: solo le munizioni dell'arma in mano (con spada, ascia senza lancio o mani nude non si tira: niente).
	var arma: String = g.arma_distanza
	if arma != "":
		parti.append("[%s %d]" % [Giocatore.ARMI_DISTANZA[arma]["nome"], g.colpi_rimasti(arma)])
		voci.append([arma, g.colpi_rimasti(arma), true, g.puo_tirare(arma)])
	_testo_armi = "   ".join(parti)
	_risorse.voci = voci
	_risorse.ricalcola()
	if _pulsanti.has("cambia_arma"):
		# Il tasto Arma dice l'arma in mano; Tira c'è solo se quell'arma tira.
		_scrivi_tasto("cambia_arma", String(Armi.NOMI_TASTO.get(g.famiglia_arma(), "Arma")))
	if _pulsanti.has("tira"):
		(_pulsanti["tira"]["nodo"] as TouchScreenButton).visible = arma != ""
	if arma != "" and not g.puo_tirare():
		# Un solo lampo alla volta (revisione di Gemini, issue #9): cambiando arma in fretta più tween insieme facevano
		# tremare il colore o lo lasciavano rosso.
		if _lampo_armi != null and _lampo_armi.is_valid():
			_lampo_armi.kill()
		_risorse.modulate = Color(1.0, 0.45, 0.45)
		_lampo_armi = create_tween()
		_lampo_armi.tween_property(_risorse, "modulate", Color.WHITE, 0.5)


func vita_pulsa() -> bool:
	return _barre.pulsa()


func _su_vita(vita: int, massima: int) -> void:
	_barre.soglia_pericolo = int((Suoni.musica_dati().get("pericolo", {}) as Dictionary).get("vita", 2))
	_barre.vita = vita
	_barre.massima = massima
	_barre.imposta("vita", float(vita) / float(maxi(1, massima)))
	_barre.queue_redraw()


func didascalia(testo: String, colore: Color = Color(0.95, 0.92, 0.8)) -> void:
	# Scritta per un suono importante (attivabile in Accessibilità). Restano al massimo 3 righe.
	if not Impostazioni.leggi("acc/didascalie") or _didascalie == null:
		return
	for vecchia in _didascalie.get_children():
		if (vecchia as Label).text == testo:
			vecchia.queue_free()
	var e := _etichetta(17, colore)
	e.text = testo
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Larga quanto il testo, appoggiata al bordo destro dello schermo.
	e.size_flags_horizontal = Control.SIZE_SHRINK_END
	var sfondo := StyleBoxFlat.new()
	sfondo.bg_color = Color(0, 0, 0, 0)   # riga 48a: niente riquadro scuro, resta il filo d'argento a destra
	sfondo.border_color = ARGENTO_SCURO
	sfondo.set_border_width_all(0)
	sfondo.border_width_right = 2
	sfondo.content_margin_left = 8
	sfondo.content_margin_right = 8
	sfondo.content_margin_top = 2
	sfondo.content_margin_bottom = 2
	e.add_theme_stylebox_override("normal", sfondo)
	_didascalie.add_child(e)
	while _didascalie.get_child_count() > 3:
		var prima := _didascalie.get_child(0)
		_didascalie.remove_child(prima)
		prima.queue_free()
	var tw := e.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(e, "modulate:a", 0.0, 0.5)
	tw.tween_callback(e.queue_free)


func didascalie_visibili() -> int:
	return _didascalie.get_child_count() if _didascalie != null else 0


var _barra_boss: Control
var boss_nome := ""
var boss_sottotitolo := ""   # riga 37: la virtù fatta vizio, accanto al nome
var boss_vita := -1.0


func barra_boss(nome_boss: String, frazione: float, sottotitolo: String = "") -> void:
	boss_sottotitolo = sottotitolo
	# Riga 32: nome e vita del mid boss, in basso al centro (frazione < 0 = nascosta).
	boss_nome = nome_boss if frazione >= 0.0 else ""
	boss_vita = frazione
	if _barra_boss == null:
		_barra_boss = Control.new()
		_barra_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_barra_boss.set_anchors_preset(Control.PRESET_FULL_RECT)
		_barra_boss.draw.connect(_disegna_barra_boss)
		add_child(_barra_boss)
	_barra_boss.visible = frazione >= 0.0
	_barra_boss.queue_redraw()


func _disegna_barra_boss() -> void:
	var area := _barra_boss.size
	var k := scala_hud()
	var largo := minf(area.x * 0.5, 520.0 * k)
	var alto := 10.0 * k
	var x := (area.x - largo) * 0.5
	var y := area.y - 46.0 * k
	_barra_boss.draw_rect(Rect2(x - 2.0, y - 2.0, largo + 4.0, alto + 4.0), ARGENTO_SCURO)
	_barra_boss.draw_rect(Rect2(x, y, largo, alto), FONDO)
	_barra_boss.draw_rect(Rect2(x, y, largo * clampf(boss_vita, 0.0, 1.0), alto), ACCENTO)
	var font := ThemeDB.fallback_font
	var dim := roundi(18.0 * k)
	var w := font.get_string_size(boss_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim).x
	_barra_boss.draw_string(font, Vector2((area.x - w) * 0.5, y - 8.0 * k), boss_nome, HORIZONTAL_ALIGNMENT_LEFT, -1, dim, TESTO)
	if boss_sottotitolo != "":
		var dim2 := roundi(13.0 * k)
		var w2 := font.get_string_size(boss_sottotitolo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim2).x
		_barra_boss.draw_string(font, Vector2((area.x - w2) * 0.5, y + alto + 16.0 * k), boss_sottotitolo, HORIZONTAL_ALIGNMENT_LEFT, -1, dim2,
				Color(TESTO, 0.7))


const GRANDEZZA_MESSAGGIO := 26
const GRANDEZZA_MESSAGGIO_MINIMA := 20


func messaggio(testo: String, durata: float, storia: bool = false) -> void:
	if storia and not Impostazioni.leggi("gioco/messaggi"):
		return  # frasi delle nemesi spente; restano i messaggi che servono per giocare
	_messaggio.text = testo
	_scosta_messaggio()
	# Riga 52: le frasi delle nemesi stanno su una riga: se serve il carattere si stringe un poco (fino a 20 su 26).
	var grandezza := GRANDEZZA_MESSAGGIO
	if storia:
		var font := _messaggio.get_theme_font("font")
		while grandezza > GRANDEZZA_MESSAGGIO_MINIMA and font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, grandezza).x > _messaggio.size.x - 12.0:
			grandezza -= 1
	_messaggio.add_theme_font_size_override("font_size", grandezza)
	_messaggio.size.y = 0.0   # la fascia si adatta alle righe del messaggio nuovo
	if _avviso_messaggio != null and _avviso_messaggio.is_valid():
		_avviso_messaggio.kill()
	_avviso_messaggio = create_tween()
	_avviso_messaggio.tween_property(_messaggio, "modulate:a", 1.0, 0.4)
	_avviso_messaggio.tween_interval(durata)
	_avviso_messaggio.tween_property(_messaggio, "modulate:a", 0.0, 0.6)


func didascalia_oggetto(testo: String, colore: Color = Color(0.95, 0.9, 0.8)) -> void:
	# Cosa hai appena preso (una pozione, e se si è sommata a quella in corso).
	if _oggetto == null:
		return
	_oggetto.text = testo
	_oggetto.add_theme_color_override("font_color", TESTO.lerp(colore, 0.25))
	if _avviso_oggetto != null and _avviso_oggetto.is_valid():
		_avviso_oggetto.kill()
	_oggetto.modulate.a = 1.0
	_avviso_oggetto = create_tween()
	_avviso_oggetto.tween_interval(2.2)
	_avviso_oggetto.tween_property(_oggetto, "modulate:a", 0.0, 0.5)


func pozioni_visibili() -> int:
	return _pozioni.voci.size() if _pozioni != null else 0


func fiato_visibile() -> bool:
	return _barre != null and (_barre.visibile("stamina") or _barre.visibile("respiro"))


var _giro_sotto_i_tasti := 0


func _scopri_sotto_i_tasti() -> void:
	# Un nemico (o chi gioca) sotto un tasto a schermo non deve restare nascosto: quel tasto si fa quasi trasparente
	# finché c'è qualcuno sotto (issue #7: "Salto" copriva un nemico in basso a destra).
	# Ogni 3 fotogrammi (revisione 62, 07 P-06): il passo dello sbiadire è triplo, la velocità resta quella di prima a 60 FPS.
	_giro_sotto_i_tasti += 1
	if _giro_sotto_i_tasti % 3 != 0:
		return
	_coperti = 0
	var principale := get_parent()
	if not _touch.visible or not is_instance_valid(_stanza) or not principale.has_method("schermo_da_mondo"):
		return
	var sotto: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		# Solo nemici in piedi: quelli stesi a terra (morti o non ancora risvegliati) non fanno sbiadire i tasti.
		if e != null and e.stato not in [Nemico.Stato.MORTO, Nemico.Stato.DORME] and e.is_visible_in_tree():
			sotto.append(principale.schermo_da_mondo(e.centro()))
			for lato: float in [-12.0, 12.0]:   # riga 54
				sotto.append(principale.schermo_da_mondo(e.centro() + Vector2(lato, 0)))
			if float(Nemico.TESTA.get(e.tipo, 0.0)) > 60.0:
				# I nemici alti (il gigante): anche testa e piedi, non solo il centro (revisione 0.1.70).
				sotto.append(principale.schermo_da_mondo(e.global_position + Vector2(0, -float(Nemico.TESTA[e.tipo]))))
				sotto.append(principale.schermo_da_mondo(e.global_position + Vector2(0, -6)))
	if is_instance_valid(_stanza.giocatore):
		for alto: float in [-4.0, -24.0, -44.0]:   # piedi, centro e testa (revisione 0.1.73: "Schiva" e "Salto" restavano pieni)
			for lato: float in [-12.0, 0.0, 12.0]:   # riga 54: anche spalle e arma (con la scala ×2 il corpo è più largo sullo schermo)
				sotto.append(principale.schermo_da_mondo(_stanza.giocatore.global_position + Vector2(lato, alto)))
	# Anche forzieri, bracieri e leve ancora da usare (revisione 0.1.56: «Colpo» copriva il forziere del salone).
	for n: Node in get_tree().get_nodes_in_group("interagibili"):
		var o := n as Node2D
		if o != null and o.is_visible_in_tree() and o.has_method("puo_interagire") and o.call("puo_interagire"):
			for lato: float in [-12.0, 0.0, 12.0]:
				sotto.append(principale.schermo_da_mondo(o.global_position + Vector2(lato, -12)))
	for gruppo: String in ["casse", "rompibili", "porte"]:   # revisioni 0.1.56 e 0.1.58: cassa, barile e grate sotto i tasti
		for n: Node in get_tree().get_nodes_in_group(gruppo):
			var o := n as Node2D
			if o != null and o.is_visible_in_tree():
				sotto.append(principale.schermo_da_mondo(o.global_position + Vector2(0, -12)))
	for azione: String in _pulsanti:
		var nodo := _pulsanti[azione]["nodo"] as TouchScreenButton
		if not nodo.visible:   # anche la pausa: in una salita copriva un nemico in alto a destra (revisione 0.1.58)
			continue
		var coperto := false
		for punto: Vector2 in sotto:
			if tasto_sopra(azione, punto):
				coperto = true
				break
		var minimo := TASTO_PRINCIPALE_SOPRA if azione in ["attacca", "salta"] else TASTO_SOPRA_QUALCUNO
		var alfa := minimo if coperto else 1.0
		if not is_equal_approx(nodo.modulate.a, alfa):
			nodo.modulate.a = move_toward(nodo.modulate.a, alfa, 0.36)
		if coperto:
			_coperti += 1
	# Revisione 62c: anche la leva a riposo copriva per intero l'altare del rifugio e i lumini davanti.
	var centro_leva := _leva.position + _leva.size * _leva.initial_offset_ratio
	var leva_coperta := false
	for punto: Vector2 in sotto:
		if punto.distance_to(centro_leva) < _leva.joystick_size * 0.5 + 18.0:
			leva_coperta = true
			break
	var alfa_leva := TASTO_SOPRA_QUALCUNO if leva_coperta else 1.0
	if not is_equal_approx(_leva.modulate.a, alfa_leva):
		_leva.modulate.a = move_toward(_leva.modulate.a, alfa_leva, 0.36)


func tasto_sopra(azione: String, punto: Vector2) -> bool:
	# Il tasto copre quel punto dello schermo (con mezzo corpo di margine)?
	var nodo := _pulsanti[azione]["nodo"] as TouchScreenButton
	return punto.distance_to(nodo.position + Vector2(64, 64) * nodo.scale) < 64.0 * nodo.scale.x + 18.0


func qualcuno_sotto_i_tasti() -> int:
	# Per le prove: quanti tasti hanno sotto un nemico o chi gioca (e quindi sono quasi trasparenti).
	return _coperti


func tasto_trasparenza(azione: String) -> float:
	return (_pulsanti[azione]["nodo"] as TouchScreenButton).modulate.a if _pulsanti.has(azione) else 1.0


func _process(delta: float) -> void:
	_scopri_sotto_i_tasti()
	_barre.avanza(delta)
	var kh_r := scala_hud()
	var y_risorse := _barre.altezza_visibile() + 10.0 * kh_r
	if absf(_risorse.position.y - y_risorse) > 0.01:
		_risorse.position.y = y_risorse
		_oggetto.position.y = y_risorse + 28.0 * kh_r
	if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var g := _stanza.giocatore
		_barre.imposta("stamina", g.stamina / Giocatore.STAMINA_MASSIMA)
		_barre.imposta("respiro", g.respiro / Giocatore.RESPIRO_MASSIMO)
		_barre.esausto = g.get("_esausto")
		if not g.effetti.is_empty() or not _pozioni.voci.is_empty():
			var voci: Array = []
			for tipo: String in Bottino.TIPI_POZIONE:
				if g.effetti.has(tipo):
					var e: Dictionary = g.effetti[tipo]
					voci.append([tipo, float(e["forza"]), float(e["tempo"]) / maxf(0.1, float(e["durata"]))])
			_pozioni.voci = voci
			_pozioni.queue_redraw()
	if _pulsanti.has("ancora") and is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		(_pulsanti["ancora"]["nodo"] as TouchScreenButton).visible = _stanza.giocatore.in_forza
	if _pulsanti.has("fantasma"):
		(_pulsanti["fantasma"]["nodo"] as TouchScreenButton).visible = Crescita.fantasma > 0
	if _pulsanti.has("fiasca") and is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var gf := _stanza.giocatore
		(_pulsanti["fiasca"]["nodo"] as TouchScreenButton).visible = gf.fiasche > 0 and gf.vita < gf.vita_massima()
	# "Afferra" serve solo accanto a una cassa, a una leva o a un forziere, e dice cosa fa.
	if _pulsanti.has("afferra"):
		var cosa := ""
		if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
			cosa = _stanza.giocatore.cosa_vicina()
		var tasto := _pulsanti["afferra"]["nodo"] as TouchScreenButton
		tasto.visible = cosa != ""
		if cosa != "":
			_scrivi_tasto("afferra", cosa)
	if not _debug.visible:
		return
	_t_debug -= delta
	if _t_debug > 0.0:
		return
	_t_debug = 0.25
	var fps := Engine.get_frames_per_second()
	var righe := PackedStringArray()
	righe.append("NonNarrato %s   %d FPS (%.1f ms)" % [
		ProjectSettings.get_setting("application/config/version", "?"), fps, 1000.0 / maxf(1.0, fps)])
	righe.append_array(Dispositivo.righe_debug())
	var ombre := 0
	if is_instance_valid(_stanza):
		ombre = _stanza.torce_con_ombra()
	righe.append("Tela %dx%d ×%s   torce con ombra: %d" % [_tela.x, _tela.y, str(snappedf(_scala, 0.01)), ombre])
	righe.append("Comandi: %s %s" % [Controlli.nome_modo(), Controlli.controller])
	if is_instance_valid(_stanza) and is_instance_valid(_stanza.giocatore):
		var g := _stanza.giocatore
		righe.append("%s  pos %d,%d  vel %d,%d" % [
			Giocatore.Stato.keys()[g.stato], roundi(g.position.x), roundi(g.position.y), roundi(g.velocity.x), roundi(g.velocity.y)])
	righe.append("Rapporto in Download: %s" % Rapporto.esito_download)
	_debug.text = "\n".join(righe)


# ------------------------------------------------------------------ controlli per le prove (issue #8)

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


func rettangoli() -> Dictionary:
	# Dove sta ogni parte visibile dell'HUD, in unità dell'interfaccia: barre, risorse, pozioni, scritta dell'oggetto,
	# didascalie, messaggio (solo le righe scritte), tasti a schermo.
	var r := {}
	r["barre"] = _barre.get_global_rect()
	r["risorse"] = _risorse.get_global_rect()
	if not _pozioni.voci.is_empty():
		r["pozioni"] = Rect2(_pozioni.global_position, Vector2(_pozioni.voci.size() * 34.0 * _pozioni.k, 30.0 * _pozioni.k))
	if _oggetto.modulate.a > 0.01 and _oggetto.text != "":
		r["oggetto"] = _oggetto.get_global_rect()
	if _didascalie.get_child_count() > 0:
		var tutte := Rect2()
		for e: Control in _didascalie.get_children():
			tutte = e.get_global_rect() if tutte.size == Vector2.ZERO else tutte.merge(e.get_global_rect())
		r["didascalie"] = tutte
	if _messaggio.modulate.a > 0.01 and _messaggio.text != "":
		r["messaggio"] = _messaggio.get_global_rect()
	if _touch.visible:
		for azione: String in _pulsanti:
			var nodo := _pulsanti[azione]["nodo"] as TouchScreenButton
			if nodo.visible:
				var lato := 128.0 * nodo.scale.x
				r["tasto_" + azione] = Rect2(nodo.position, Vector2(lato, lato))
	return r


func sovrapposizioni() -> Array:
	# Coppie di parti dell'HUD che si coprono (i tasti fra loro sono già controllati dalla loro disposizione).
	var r := rettangoli()
	var nomi := r.keys()
	var coppie: Array = []
	for i in nomi.size():
		for j in range(i + 1, nomi.size()):
			var a: String = nomi[i]
			var b: String = nomi[j]
			if a.begins_with("tasto_") and b.begins_with("tasto_"):
				continue
			if (r[a] as Rect2).grow(-1.0).intersects((r[b] as Rect2).grow(-1.0)):
				coppie.append("%s/%s" % [a, b])
	return coppie


func fuori_schermo() -> Array:
	var area := Rect2(Vector2.ZERO, get_viewport().get_visible_rect().size)
	var fuori: Array = []
	var r := rettangoli()
	for nome: String in r:
		if not area.encloses((r[nome] as Rect2).grow(-1.0)):
			fuori.append("%s %s" % [nome, r[nome]])
	return fuori


func scritte_tagliate() -> Array:
	# Scritte dell'HUD più larghe dello spazio che hanno (oltre ai tasti, controllati da tasti_tagliati()).
	var tagliate: Array = []
	if _oggetto.text != "" and _oggetto.get_line_count() > 3:
		tagliate.append("oggetto: " + _oggetto.text)
	if _messaggio.text != "" and _messaggio.get_line_count() > 4:
		tagliate.append("messaggio: " + _messaggio.text)
	for e: Control in _didascalie.get_children():
		var l := e as Label
		if l != null and l.get_minimum_size().x > _didascalie.size.x + 1.0:
			tagliate.append("didascalia: " + l.text)
	return tagliate


func barre_scia(nome: String) -> float:
	return _barre.scia(nome) - _barre.valore(nome)


func scelta_evidenziata() -> Rect2:
	return _risorse.casella_scelta()
