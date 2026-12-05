extends "res://script/hud/tasti.gd"
# Hud: contenuti: armi, vita, didascalie, boss, messaggi.

const TASTO_SOPRA_QUALCUNO := 0.22   # trasparenza di un tasto con un nemico o chi gioca sotto: il nemico si deve vedere
const TASTO_PRINCIPALE_SOPRA := 0.45  # Colpo e Salto servono in combattimento: sbiadiscono meno (a 0,25 sparivano)
var _coperti := 0
var _giro_sotto_i_tasti := 0   # 63 passo 8: il controllo gira un fotogramma su tre (la dissolvenza avanza tre volte più in fretta)
var _stanza: Stanza
var _sogno := 1
var _avviso_oggetto: Tween
var _lampo_armi: Tween
var _avviso_messaggio: Tween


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


func _scopri_sotto_i_tasti() -> void:
	# Un nemico (o chi gioca) sotto un tasto a schermo non deve restare nascosto: quel tasto si fa quasi trasparente
	# finché c'è qualcuno sotto (issue #7: "Salto" copriva un nemico in basso a destra).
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
