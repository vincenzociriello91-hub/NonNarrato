class_name Arena
extends Node2D
# Riga 22 (fase 15.10): arena che si chiude e stanza a ondate. Dati (Stanza.aggiungi_arena, o "arena" nella stanza del
# livello): "rett" = dove si entra; "porte" = [[x, y, alto]] grate di ferro che salgono dal pavimento e chiudono le
# uscite finché non si vince; "ondate" = [[[tipo, x, y], ...], ...] i nemici di ogni ondata (la successiva arriva quando
# l'ultimo della precedente cade, annunciata); "stringe" = {"lato": 1/-1, "x": dove parte il muro, "fino": dove si
# ferma, "velocita"} una parete che avanza mentre si combatte (la camera che si stringe: non schiaccia, toglie spazio);
# "custode": true = le porte le tiene chiuse il primo nemico della prima ondata (porte chiuse dai nemici: battuto lui
# si aprono, anche se gli altri sono vivi).

signal finita

var dati := {}
var stato := "attesa"          # attesa, chiusa, finita
var ondata := 0
var _vivi: Array = []
var _porte: Array = []
var _muro: AnimatableBody2D
var _muro_x := 0.0
var _custode: Nemico
var _t_prossima := -1.0
var _t_sfida := 0.0
var _vita_inizio := 0
var esito := ""                 # riga 33, sfide: "vinta" o "fallita"


func _ready() -> void:
	add_to_group("arene")
	for p: Array in dati.get("porte", []):
		var porta := Porta.new()
		porta.nome = "arena_%d" % _porte.size()
		porta.position = Vector2(float(p[0]), float(p[1]))
		# Grate di ferro (le stesse delle porte della cripta): una lastra di pietra si confondeva col muro e non si vedeva.
		var alta := float(p[2]) > 70.0
		porta.foglio = "grata" if alta else "grata_bassa"
		porta.misura = Vector2(20.0, 92.0 if alta else 60.0)
		porta.spostamento = Vector2(0.0, porta.misura.y + 6.0)   # aperta = dentro il pavimento
		porta.velocita = 260.0
		porta.z_index = -11   # scorre dietro la pietra del pavimento
		get_parent().add_child.call_deferred(porta)
		porta.ready.connect(porta.apri_subito, CONNECT_ONE_SHOT)
		_porte.append(porta)


func _physics_process(delta: float) -> void:
	match stato:
		"attesa":
			var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
			if not bool(dati.get("su_richiesta", false)) and g != null and (dati["rett"] as Rect2).has_point(g.global_position + Vector2(0, -10)) \
					and g.stato != Giocatore.Stato.MORTO:
				comincia()
		"chiusa":
			if dati.has("regola") and _sfida_fallita(delta):
				_fallisci()
				return
			_vivi = _vivi.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as Nemico).stato != Nemico.Stato.MORTO)
			if bool(dati.get("custode", false)) and _custode != null and (not is_instance_valid(_custode) or _custode.stato == Nemico.Stato.MORTO):
				_custode = null
				_apri_porte()   # battuto chi teneva chiuse le porte
				Rapporto.conta("custodi_battuti")
			if _muro != null:
				var st: Dictionary = dati["stringe"]
				var lato := int(st["lato"])
				_muro_x = move_toward(_muro_x, float(st["fino"]), float(st.get("velocita", 8.0)) * delta)
				_muro.position.x = _muro_x + lato * 12.0
			if _vivi.is_empty():
				if _t_prossima < 0.0:
					_t_prossima = 1.6
				_t_prossima -= delta
				if _t_prossima <= 0.0:
					_t_prossima = -1.0
					if ondata < (dati["ondate"] as Array).size():
						_ondata_nuova()
					else:
						_vinta()
		"finita":
			if _muro != null:
				var st: Dictionary = dati["stringe"]
				_muro_x = move_toward(_muro_x, float(st["x"]), 60.0 * delta)
				_muro.position.x = _muro_x + int(st["lato"]) * 12.0
				if is_equal_approx(_muro_x, float(st["x"])):
					# 62e: tornata al suo posto la parete se ne va (rientra nella pietra). Prima restava lì, solida fra
					# l'arena e la porta d'uscita: il bot è rimasto chiuso dentro 700 s nel Cuore della cripta.
					Effetti.scoppio(get_parent(), _muro.position + Vector2(0, -40), Color(0.5, 0.45, 0.55, 0.8), 10, 40.0, 0.5, 0.0, false, 1.4)
					_muro.queue_free()
					_muro = null


func comincia() -> void:
	if stato != "attesa":
		return
	stato = "chiusa"
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	_vita_inizio = g.vita if g != null else 0
	_t_sfida = 0.0
	for p: Porta in _porte:
		p.chiudi()
	if dati.has("stringe"):
		_crea_muro()
	_annuncia({"tempo": "Sfida: battili prima che la candela si spenga", "senza_danni": "Sfida: non farti toccare",
			"arco": "Sfida: solo le frecce li feriscono"}.get(String(dati.get("regola", "")), "Non c'è via d'uscita"))
	Rapporto.conta("arene")
	_ondata_nuova()


func _ondata_nuova() -> void:
	var gruppo: Array = (dati["ondate"] as Array)[ondata]
	ondata += 1
	if ondata > 1:
		_annuncia("Ondata %d" % ondata)
	for voce: Array in gruppo:
		var n := Nemico.new()
		n.tipo = String(voce[0])
		n.position = Vector2(float(voce[1]), float(voce[2]))
		if _muro != null:   # revisione 62 (grave 5): mai dietro o dentro la parete che avanza, l'arena non finirebbe più
			var lato := int((dati["stringe"] as Dictionary)["lato"])
			n.position.x = minf(n.position.x, _muro_x - 32.0) if lato > 0 else maxf(n.position.x, _muro_x + 32.0)
		n.evocato = bool(dati.get("evocati", false))
		n.set_meta("arena", true)
		if String(dati.get("regola", "")) == "arco":
			n.set_meta("solo_arco", true)
		n.add_to_group("nemici")
		get_parent().add_child(n)
		n.call_deferred("_cambia", Nemico.Stato.INSEGUE)   # sanno già dove sei
		Effetti.scoppio(get_parent(), n.position + Vector2(0, -20), Color(0.5, 0.45, 0.55, 0.8), 14, 50.0, 0.6, 0.0, false, 1.6)
		_vivi.append(n)
		if _custode == null and ondata == 1:
			_custode = n
	Suoni.suona("tamburo", (dati["rett"] as Rect2).get_center(), -2.0)
	Rapporto.conta("ondate_arena")


func _vinta() -> void:
	stato = "finita"
	esito = "vinta"
	_apri_porte()
	if dati.has("regola"):
		# Sfida vinta: un forziere d'oro (premio raro) al centro dell'arena.
		var st := get_parent() as Stanza
		if st != null:
			var r: Rect2 = dati["rett"]
			st.call("_forziere", "forziere_sfida_%d" % get_instance_id(), Vector2(r.get_center().x, r.end.y), true)
		Rapporto.conta("sfide_vinte")
	_annuncia("Le porte si aprono")
	Rapporto.conta("arene_vinte")
	finita.emit()


func _sfida_fallita(delta: float) -> bool:
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	_t_sfida += delta
	match String(dati["regola"]):
		"tempo":
			return _t_sfida > float(dati.get("tempo", 40.0))
		"senza_danni":
			return g != null and g.vita < _vita_inizio
	return g == null or g.stato == Giocatore.Stato.MORTO


func _fallisci() -> void:
	stato = "finita"
	esito = "fallita"
	for n: Variant in _vivi:
		if is_instance_valid(n):
			Effetti.cenere(get_parent(), (n as Nemico).centro(), 20)
			(n as Node).queue_free()
	_vivi.clear()
	_apri_porte()
	_annuncia("Sfida fallita")
	Rapporto.conta("sfide_fallite")


func tempo_restante() -> float:
	return maxf(0.0, float(dati.get("tempo", 0.0)) - _t_sfida)


func _apri_porte() -> void:
	for p: Porta in _porte:
		p.apri()


func _crea_muro() -> void:
	# La parete che avanza: pietra alta quanto l'arena, con un bordo di punte di ferro che si vede arrivare.
	var st: Dictionary = dati["stringe"]
	var r: Rect2 = dati["rett"]
	_muro_x = float(st["x"])
	_muro = AnimatableBody2D.new()
	_muro.collision_layer = Effetti.S_MONDO
	_muro.collision_mask = 0
	_muro.sync_to_physics = true
	_muro.position = Vector2(_muro_x + int(st["lato"]) * 12.0, r.end.y)
	var forma := CollisionShape2D.new()
	var rett := RectangleShape2D.new()
	rett.size = Vector2(24.0, r.size.y)
	forma.shape = rett
	forma.position = Vector2(0, -r.size.y * 0.5)
	_muro.add_child(forma)
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, "fondamenta", Rect2(0, 0, 24.0, r.size.y))
	s.position = Vector2(-12.0, -r.size.y)
	s.light_mask = Effetti.L_DAVANTI
	_muro.add_child(s)
	get_parent().add_child(_muro)
	Suoni.suona("porta", _muro.position, 0.0, 0.6)


func larghezza_libera() -> float:
	# Per le prove: quanto spazio resta fra la parete che avanza e l'altro lato dell'arena.
	var r: Rect2 = dati["rett"]
	if _muro == null:
		return r.size.x
	return absf(_muro_x - (r.position.x if int(dati["stringe"]["lato"]) > 0 else r.end.x))


func porte_chiuse() -> bool:
	return _porte.any(func(p: Porta) -> bool: return not p.aperta)


func _annuncia(testo: String) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("messaggio"):
		hud.call("messaggio", testo, 2.0)
