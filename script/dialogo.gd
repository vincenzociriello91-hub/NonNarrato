class_name Dialogo
extends CanvasLayer
# Riga 35 (fase 9.0): riquadro dei dialoghi e introduzione. Niente voci: ogni battuta ha un verso al posto della voce.
# - mostra(righe): battute {chi, testo, verso} una dopo l'altra. Il testo scorre (gioco/velocita_testo); un tocco o
#   Afferra/Salto/Attacca finisce la riga, il secondo passa alla prossima. Chi gioca legge a gioco fermo.
#   Col bot e nelle prove niente pausa e niente attesa: le righe vanno avanti da sole (il bot non legge).
# - introduzione(): pagine a tutto schermo sul nero, all'inizio del primo sogno.
# I testi stanno in res://dati/testi.json.

signal finito

const PERCORSO := "res://dati/testi.json"
const CARATTERI_AL_SECONDO := 40.0
const VELOCITA_ISTANTANEA := 3.0      # gioco/velocita_testo al massimo = riga intera subito
const SVANISCE_PAGINA := 0.6
const AUTO_PER_CARATTERE := 0.02      # righe che vanno da sole: tempo per carattere (minimo AUTO_MINIMO)
const AUTO_MINIMO := 0.8
const AUTO_PAGINA := 0.6
const COLORE_PAGINA := Color(0.84, 0.8, 0.7)   # riga 48: pergamena, non più lilla

static var _testi: Dictionary = {}

var forza_attesa := false             # prove: si comporta come con chi gioca (pausa, attesa dei tocchi)
var prossime_scelte: Array = []       # riga 39: col bot e nelle prove le scelte da fare, in ordine (vuoto = l'ultima opzione)
var scelte_fatte := 0
signal scelto(indice: int)
var _scelte: VBoxContainer
var _scelta_in_corso := false
var righe_mostrate := 0
var pagine_mostrate := 0
var pause_messe := 0

var _radice: Control
var _riquadro: Panel
var _nome: Label
var _testo: Label
var _segno: Label
var _velo: ColorRect
var _pagina: Label
var _righe: Array = []
var _indice := -1
var _visibili := 0.0
var _attivo := false
var _intro := false
var _automatico := false
var _pausa_messa := false
var _t_riga := 0.0


static func testi() -> Dictionary:
	if _testi.is_empty():
		var letti: Variant = JSON.parse_string(FileAccess.get_file_as_string(PERCORSO))
		_testi = letti if letti is Dictionary else {}
	return _testi


static func dialogo(id: String) -> Array:
	return (testi().get("dialoghi", {}) as Dictionary).get(id, [])


static func pagine_introduzione() -> Array:
	return testi().get("introduzione", [])


static func riga_incisione(testo: String) -> Dictionary:
	return {"chi": String(testi().get("chi_incisione", "Incisione")), "testo": testo, "verso": "verso_incisione"}


func _ready() -> void:
	layer = 19  # sopra il velo (15) e il titolo (18), sotto il menu (20)
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("dialogo")
	_radice = Control.new()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_radice)
	_velo = ColorRect.new()
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(0, 0, 0)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.visible = false
	_radice.add_child(_velo)
	_pagina = Label.new()
	_pagina.anchor_left = 0.15
	_pagina.anchor_right = 0.85
	_pagina.anchor_top = 0.2
	_pagina.anchor_bottom = 0.8
	_pagina.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pagina.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pagina.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pagina.add_theme_color_override("font_color", COLORE_PAGINA)
	_velo.add_child(_pagina)
	_riquadro = Panel.new()
	_riquadro.anchor_left = 0.27   # revisione 0.1.107: fra la leva a schermo (a sinistra) e i tasti (a destra)
	_riquadro.anchor_right = 0.76
	_riquadro.anchor_top = 0.7
	_riquadro.anchor_bottom = 0.95
	_riquadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Riga 48: niente riquadro nero; una fascia che sfuma dal trasparente e un filo con un rombo sopra il nome.
	_riquadro.add_theme_stylebox_override("panel", Stile.velo_basso())
	_radice.theme = Stile.tema()   # anche i pulsanti delle scelte
	_riquadro.visible = false
	_radice.add_child(_riquadro)
	_nome = Label.new()
	_nome.position = Vector2(40, 20)
	Stile.titolo(_nome, 20, Stile.OSSO)
	_riquadro.add_child(_nome)
	var fregio := Stile.ornamento(420.0)   # revisione: allineato al nome e al testo, non al centro dello schermo
	fregio.offset_left = 40
	fregio.offset_right = 460
	fregio.offset_top = 4
	_riquadro.add_child(fregio)
	_testo = Label.new()
	_testo.anchor_right = 1.0
	_testo.anchor_bottom = 1.0
	_testo.offset_left = 40
	_testo.offset_right = -56
	_testo.offset_top = 44
	_testo.offset_bottom = -12
	_testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_testo.add_theme_color_override("font_color", Stile.TESTO)
	Stile.testo_su_scena(_testo)
	_riquadro.add_child(_testo)
	_segno = Label.new()
	_segno.text = "▸"
	_segno.anchor_left = 1.0
	_segno.anchor_right = 1.0
	_segno.anchor_top = 1.0
	_segno.anchor_bottom = 1.0
	_segno.offset_left = -30
	_segno.offset_top = -34
	_segno.add_theme_color_override("font_color", Hud.ACCENTO)
	_riquadro.add_child(_segno)
	_grandezze()


func _grandezze() -> void:
	var k := 1.0   # revisione 62 (07 C-07): "acc/testo" ingrandisce già tutta l'interfaccia (content_scale_factor), non due volte
	_nome.add_theme_font_size_override("font_size", int(20 * k))
	_testo.add_theme_font_size_override("font_size", int(25 * k))
	_segno.add_theme_font_size_override("font_size", int(22 * k))
	_pagina.add_theme_font_size_override("font_size", int(32 * k))
	_testo.offset_top = 24 + 28 * k
	Stile.titolo(_nome, int(20 * k), Stile.OSSO)


func in_corso() -> bool:
	return _attivo


func aspetta_chi_gioca() -> bool:
	# Revisione 62 (06 C-06): righe, introduzione o scelta che aspettano i tocchi di chi gioca (col bot e nelle prove vanno da sole).
	return (_attivo and not _automatico) or _scelta_in_corso


func riga_attuale() -> Dictionary:
	return _righe[_indice] if _attivo and _indice >= 0 and _indice < _righe.size() and _righe[_indice] is Dictionary else {}


func testo_visibile() -> String:
	if not _attivo:
		return ""
	if _intro:
		return _pagina.text
	return _testo.text if _testo.visible_characters < 0 else _testo.text.left(_testo.visible_characters)


func riga_completa() -> bool:
	return _attivo and (_intro or _testo.visible_characters < 0)


func mostra(righe: Array) -> void:
	if righe.is_empty():
		return
	if _attivo:
		_righe.append_array(righe)  # un'altra battuta mentre se ne legge una: si mette in coda
		return
	_comincia(righe, false)
	await finito


func introduzione() -> void:
	await mostra_pagine(pagine_introduzione())


func mostra_pagine(pagine: Array) -> void:
	# Pagine a tutto schermo sul nero (introduzione, finali, titoli di coda).
	if pagine.is_empty() or _attivo:
		return
	_comincia(pagine, true)
	await finito


func scegli(riga: Dictionary, opzioni: Array) -> int:
	# Riga 39: una domanda con le risposte da scegliere (tocco o tasti su/giù e Afferra). Col bot e nelle prove si
	# prende la prossima di prossime_scelte (o l'ultima opzione, di solito "Niente"), senza fermare il gioco.
	if _attivo:
		await finito
	var automatica := (Dispositivo.bot_attivo or Dispositivo.in_prova) and not forza_attesa
	if automatica:
		var i := int(prossime_scelte.pop_front()) if not prossime_scelte.is_empty() else opzioni.size() - 1
		scelte_fatte += 1
		await get_tree().process_frame
		return clampi(i, 0, opzioni.size() - 1)
	_grandezze()
	_nome.text = String(riga.get("chi", ""))
	_testo.text = String(riga.get("testo", ""))
	_testo.visible_characters = -1
	_riquadro.visible = true
	if _scelte == null:
		_scelte = VBoxContainer.new()
		_scelte.anchor_left = 0.3
		_scelte.anchor_right = 0.7
		_scelte.anchor_bottom = 0.68
		_scelte.anchor_top = 0.2
		_scelte.alignment = BoxContainer.ALIGNMENT_END
		_radice.add_child(_scelte)
	for c: Node in _scelte.get_children():
		c.queue_free()
	var k := 1.0   # revisione 62 (07 C-07): "acc/testo" ingrandisce già tutta l'interfaccia (content_scale_factor), non due volte
	for i in opzioni.size():
		var b := Button.new()
		b.text = String(opzioni[i])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART   # riga 46a: le veglie hanno risposte lunghe
		b.add_theme_font_size_override("font_size", int(20 * k))
		b.pressed.connect(func() -> void: scelto.emit(i))
		_scelte.add_child(b)
	_scelte.visible = true
	var pausa := not get_tree().paused
	if pausa:
		get_tree().paused = true
	_scelta_in_corso = true
	await get_tree().process_frame
	(_scelte.get_child(0) as Button).grab_focus()
	var indice: int = await scelto
	_scelta_in_corso = false
	_scelte.visible = false
	_riquadro.visible = false
	scelte_fatte += 1
	if pausa:
		await get_tree().process_frame
		get_tree().paused = false
	return indice


func avanza() -> void:
	if not _attivo:
		return
	if not _intro and _testo.visible_characters >= 0:
		_testo.visible_characters = -1  # primo tocco: la riga intera
		return
	_prossima()


func _comincia(righe: Array, intro: bool) -> void:
	_grandezze()
	_righe = righe.duplicate()
	_indice = -1
	_attivo = true
	_intro = intro
	_automatico = (Dispositivo.bot_attivo or Dispositivo.in_prova) and not forza_attesa
	_velo.visible = intro
	_riquadro.visible = not intro
	if not intro and not _automatico and not get_tree().paused:
		get_tree().paused = true
		_pausa_messa = true
		pause_messe += 1
	_prossima()


func _prossima() -> void:
	_indice += 1
	_t_riga = 0.0
	if _indice >= _righe.size():
		_chiudi()
		return
	var riga: Variant = _righe[_indice]
	if _intro:
		_pagina.text = String(riga)
		_pagina.modulate.a = 0.0
		pagine_mostrate += 1
		Suoni.suona("pagina")
		return
	var d: Dictionary = riga if riga is Dictionary else {"testo": String(riga)}
	_nome.text = String(d.get("chi", ""))
	_nome.visible = _nome.text != ""
	_testo.text = String(d.get("testo", ""))
	_visibili = 0.0
	_testo.visible_characters = 0
	righe_mostrate += 1
	var verso := String(d.get("verso", ""))
	if verso != "" and Suoni.ha_suono(verso):
		Suoni.suona(verso)


func _chiudi() -> void:
	_attivo = false
	_velo.visible = false
	_riquadro.visible = false
	if _pausa_messa:
		_pausa_messa = false
		# Un fotogramma dopo: il tocco che chiude il dialogo non deve diventare anche un salto o un colpo.
		await get_tree().process_frame
		get_tree().paused = false
	finito.emit()


func _process(delta: float) -> void:
	if not _attivo:
		return
	_t_riga += delta
	if _intro:
		_pagina.modulate.a = minf(1.0, _t_riga / SVANISCE_PAGINA)
		if _automatico and _t_riga >= AUTO_PAGINA:
			_prossima()
		return
	if _testo.visible_characters >= 0:
		var velocita := float(Impostazioni.leggi("gioco/velocita_testo"))
		_visibili += delta * CARATTERI_AL_SECONDO * velocita
		if velocita >= VELOCITA_ISTANTANEA or int(_visibili) >= _testo.text.length():
			_testo.visible_characters = -1
		else:
			_testo.visible_characters = int(_visibili)
	_segno.modulate.a = (0.5 + 0.5 * sin(_t_riga * 5.0)) if _testo.visible_characters < 0 else 0.0
	if _automatico and _t_riga >= maxf(AUTO_MINIMO, _testo.text.length() * AUTO_PER_CARATTERE):
		_prossima()


func _input(event: InputEvent) -> void:
	if _scelta_in_corso and event.is_action_pressed("afferra", false):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button:
			get_viewport().set_input_as_handled()
			(f as Button).pressed.emit()
		return
	if not _attivo or _automatico:
		return
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return   # revisione 62 (grave 8): sul telefono ogni tocco arriva anche come clic simulato: conta una volta sola
	var premuto := false
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		premuto = event.pressed
	else:
		for azione in ["afferra", "salta", "attacca", "ui_accept"]:
			if event.is_action_pressed(azione, false):
				premuto = true
	if premuto:
		get_viewport().set_input_as_handled()
		avanza()
