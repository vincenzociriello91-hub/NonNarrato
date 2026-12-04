extends CanvasLayer
# Menu, parte comune (riga 63, passo 4: file diviso in una catena, ogni file estende il precedente).
# Qui: mattoni dell'interfaccia e dati.

var _controlli := {}              # chiave -> {"tipo", "nodo", "opzioni", ...}
var _in_caricamento := false


func _sezione(dove: Node, testo: String) -> void:
	var e := Label.new()
	e.text = testo
	Stile.titolo(e, 19)
	dove.add_child(e)
	dove.add_child(HSeparator.new())


func _nota(dove: Node, testo: String) -> Label:
	var e := Label.new()
	e.text = testo
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.add_theme_font_size_override("font_size", 17)
	e.add_theme_color_override("font_color", Stile.ARGENTO)
	e.custom_minimum_size = Vector2(200, 0)
	dove.add_child(e)
	return e


func _pulsante(dove: Node, testo: String, azione: Callable) -> Button:
	var b := Button.new()
	b.text = testo
	b.custom_minimum_size = Vector2(0, 52)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT   # revisione 62d: in fila con le altre voci (centrati sembravano scritte)
	b.pressed.connect(func() -> void: Suoni.suona("ui_tocco"))
	b.pressed.connect(azione)
	dove.add_child(b)
	return b


func _riga(dove: Node, testo: String, controllo: Control) -> void:
	var riga := HBoxContainer.new()
	var e := Label.new()
	e.text = testo
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riga.add_child(e)
	controllo.custom_minimum_size = Vector2(300, 50)
	riga.add_child(controllo)
	dove.add_child(riga)


func _scelta(dove: Node, testo: String, chiave: String, opzioni: Array, spiega: String = "") -> Dictionary:
	var o := OptionButton.new()
	o.clip_text = true
	var voce := {"tipo": "scelta", "nodo": o, "opzioni": opzioni.duplicate(true)}
	_riempi_scelta(voce)
	o.item_selected.connect(func(i: int) -> void:
		if _in_caricamento:
			return
		Suoni.suona("ui_tocco")
		var elenco: Array = voce["opzioni"]
		if i < 0 or i >= elenco.size():
			return
		if voce.get("livello", false):
			Impostazioni.scegli_qualita(String(elenco[i][0]))
		else:
			Impostazioni.scrivi(chiave, elenco[i][0]))
	_riga(dove, testo, o)
	if spiega != "":
		_nota(dove, spiega)
	_controlli[chiave] = voce
	return voce


func _riempi_scelta(voce: Dictionary) -> void:
	var o: OptionButton = voce["nodo"]
	o.clear()
	for coppia: Array in voce["opzioni"]:
		o.add_item(String(coppia[1]))


static func _disegna_interruttore(acceso: bool, spento_del_tutto: bool) -> ImageTexture:
	# Interruttore ben leggibile: quelli di serie erano un pallino grigio su un binario quasi invisibile.
	var w := 56
	var h := 30
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var binario := Color(0.52, 0.11, 0.14) if acceso else Color(0.2, 0.19, 0.22)   # riga 48: cremisi acceso
	var bordo := Color(0.86, 0.78, 0.62) if acceso else Color(0.46, 0.44, 0.48)
	var pallino := Color(0.98, 0.93, 0.8) if acceso else Color(0.58, 0.56, 0.6)
	if spento_del_tutto:
		binario.a = 0.45
		bordo.a = 0.45
		pallino.a = 0.45
	var r := h / 2.0
	var centro_p := Vector2(w - r, r) if acceso else Vector2(r, r)
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5)
			var cx := clampf(p.x, r, w - r)
			var d := p.distance_to(Vector2(cx, r))
			var c := Color(0, 0, 0, 0)
			if d <= r:
				c = bordo if d > r - 2.0 else binario
			var dp := p.distance_to(centro_p)
			if dp <= r - 5.0:
				c = pallino
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)


static func _disegna_casella(spuntata: bool) -> ImageTexture:
	var n := 28
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var fondo := Color(0.52, 0.11, 0.14) if spuntata else Color(0.14, 0.13, 0.16)
	var bordo := Color(0.86, 0.78, 0.62) if spuntata else Color(0.5, 0.48, 0.52)
	for y in n:
		for x in n:
			var c := bordo if (x < 2 or y < 2 or x >= n - 2 or y >= n - 2) else fondo
			im.set_pixel(x, y, c)
	if spuntata:   # segno di spunta
		var punti := [Vector2(7, 14), Vector2(12, 19), Vector2(21, 8)]
		for i in 2:
			var a: Vector2 = punti[i]
			var b: Vector2 = punti[i + 1]
			for k in 40:
				var q := a.lerp(b, k / 39.0)
				for oy in range(-1, 2):
					for ox in range(-1, 2):
						im.set_pixel(clampi(int(q.x) + ox, 0, n - 1), clampi(int(q.y) + oy, 0, n - 1), Color(1, 1, 1))
	return ImageTexture.create_from_image(im)


static func _icone_interruttori(tema: Theme) -> void:
	tema.set_icon("checked", "CheckButton", _disegna_interruttore(true, false))
	tema.set_icon("unchecked", "CheckButton", _disegna_interruttore(false, false))
	tema.set_icon("checked_mirrored", "CheckButton", _disegna_interruttore(true, false))
	tema.set_icon("unchecked_mirrored", "CheckButton", _disegna_interruttore(false, false))
	tema.set_icon("checked_disabled", "CheckButton", _disegna_interruttore(true, true))
	tema.set_icon("unchecked_disabled", "CheckButton", _disegna_interruttore(false, true))
	tema.set_icon("checked_disabled_mirrored", "CheckButton", _disegna_interruttore(true, true))
	tema.set_icon("unchecked_disabled_mirrored", "CheckButton", _disegna_interruttore(false, true))
	tema.set_icon("checked", "CheckBox", _disegna_casella(true))
	tema.set_icon("unchecked", "CheckBox", _disegna_casella(false))
	# Il testo dell'interruttore parte dal bordo, come le altre voci (prima era rientrato).
	var vuoto := StyleBoxEmpty.new()
	vuoto.content_margin_left = 0
	vuoto.content_margin_right = 4
	for stato in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:   # "focus" resta: serve col controller
		tema.set_stylebox(stato, "CheckButton", vuoto)
		tema.set_stylebox(stato, "CheckBox", vuoto)   # revisione 62d: la casella "Auto" sembrava una voce scelta


func _interruttore(dove: Node, testo: String, chiave: String) -> CheckButton:
	var c := CheckButton.new()
	c.text = testo
	c.custom_minimum_size = Vector2(0, 48)
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.toggled.connect(func(acceso: bool) -> void:
		if _in_caricamento:
			return
		Suoni.suona("ui_tocco")
		Impostazioni.scrivi(chiave, acceso))
	dove.add_child(c)
	_controlli[chiave] = {"tipo": "interruttore", "nodo": c}
	return c


func _cursore(dove: Node, testo: String, chiave: String, minimo: float, massimo: float, passo: float,
		formato: String, con_auto: bool = false, moltiplica: float = 1.0, spiega: String = "") -> HSlider:
	# Un cursore con il valore scritto accanto. con_auto: c'è anche la casella "Auto" (valore -1).
	var riga := HBoxContainer.new()
	riga.add_theme_constant_override("separation", 8)
	var e := Label.new()
	e.text = testo
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	riga.add_child(e)
	var valore := Label.new()
	valore.custom_minimum_size = Vector2(70, 0)
	valore.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	valore.add_theme_font_size_override("font_size", 18)
	riga.add_child(valore)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = massimo
	s.step = passo
	s.custom_minimum_size = Vector2(230 if con_auto else 300, 50)
	riga.add_child(s)
	var auto: CheckBox = null
	if con_auto:
		auto = CheckBox.new()
		auto.text = "Auto"
		riga.add_child(auto)
		auto.toggled.connect(func(si: bool) -> void:
			if _in_caricamento:
				return
			Suoni.suona("ui_tocco")
			Impostazioni.scrivi(chiave, -1.0 if si else s.value))
	s.value_changed.connect(func(v: float) -> void:
		valore.text = formato % (v * moltiplica)
		if not _in_caricamento:
			Impostazioni.scrivi(chiave, v))
	dove.add_child(riga)
	if spiega != "":
		_nota(dove, spiega)
	_controlli[chiave] = {"tipo": "cursore", "nodo": s, "auto": auto, "valore": valore, "formato": formato, "moltiplica": moltiplica}
	return s


func scegli(chiave: String, valore: Variant) -> bool:
	# Usato dal bot: sceglie una voce dal menu come farebbe chi gioca (true se la voce esiste).
	if not _controlli.has(chiave):
		return false
	var voce: Dictionary = _controlli[chiave]
	match voce["tipo"]:
		"scelta":
			var elenco: Array = voce["opzioni"]
			for i in elenco.size():
				if typeof(elenco[i][0]) == typeof(valore) and elenco[i][0] == valore:
					(voce["nodo"] as OptionButton).select(i)
					(voce["nodo"] as OptionButton).item_selected.emit(i)
					return true
			return false
		"interruttore":
			(voce["nodo"] as CheckButton).button_pressed = bool(valore)
			return true
		"cursore":
			(voce["nodo"] as HSlider).value = float(valore)
			return true
	return false
