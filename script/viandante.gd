class_name Viandante
extends Node2D
# Riga 46c: un viandante ferito nel sogno (non sempre: Scelte.viandante_in_questo_sogno). Non attacca. Chiede un sorso:
# dargli una fiasca (lascerà qualcosa al rifugio), lasciarlo stare, o derubarlo. Chi ha la fama di ladro (più viandanti
# derubati che aiutati) lo trova spaventato: non chiede niente e scappa via.

var sprite: SpriteAnimato
var _in_corso := false
var vita: Npc.Vita   # riga 59


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("viandanti")
	sprite = SpriteAnimato.new()
	sprite.carica("penitenza")
	sprite.posa("inginocchio", 0.7)   # in ginocchio, ferito
	sprite.modulate = Color(0.95, 0.84, 0.7)
	sprite.scale = Vector2.ONE * sprite.scala_base * 0.78   # un uomo, non il mid boss
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	Ombra.aggiungi(self, sprite, 16.0)
	var candela := SpriteAnimato.new()   # revisione: una candela accesa accanto = chi non attacca (i nemici non ne hanno)
	candela.carica("candele")
	candela.position = Vector2(18, 0)
	candela.scale = Vector2.ONE * candela.scala_base * 0.7
	candela.light_mask = Effetti.L_DAVANTI
	add_child(candela)
	var luce := Effetti.luce(Color(1.0, 0.75, 0.45), 56.0, 0.7, 20.0)
	luce.position = Vector2(14, -14)
	add_child(luce)
	# Riga 59: vivo e ferito. Il foglio in ginocchio ha una posa sola: il resto lo fanno respiro e inclinazione
	# (si stringe la ferita, si accascia, crolla nel sonno, alza la testa per chiamare).
	vita = Npc.Vita.new(self, sprite)
	vita.pose = {
		"attesa": {"anim": "inginocchio", "da": 0.7, "periodo": 3.0, "inclina": 0.03},
		"lavora": {"anim": "inginocchio", "da": 0.7, "periodo": 1.3, "chino": 0.08, "inclina": 0.06},
		"siede": {"anim": "inginocchio", "da": 0.7, "periodo": 4.0, "chino": 0.18},
		"dorme": {"anim": "inginocchio", "da": 1.0, "periodo": 4.6, "chino": 0.4},
	}
	vita.frasi = func() -> Array: return _frasi("paura" if Scelte.viandanti_hanno_paura() else "comuni")
	vita.saluto = func() -> String:
		var e := _frasi("saluti")
		return String(e[randi() % e.size()]) if not e.is_empty() else ""
	vita.freddo = func() -> bool: return Scelte.viandanti_hanno_paura()   # chi deruba i viandanti lo spaventa
	vita.occupato = func() -> bool: return _in_corso
	add_child(vita)


static func _frasi(chiave: String) -> Array:
	return ((Dialogo.testi().get("frasi_npc", {}) as Dictionary).get("viandante", {}) as Dictionary).get(chiave, [])


func puo_interagire() -> bool:
	return not _in_corso


func etichetta() -> String:
	return "Parla"


func _riga(testo: String) -> Dictionary:
	return {"chi": "Un viandante", "verso": "verso_voce", "testo": testo}


func interagisci(g: Node) -> void:
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var gio := g as Giocatore
	if d == null or _in_corso:
		return
	_in_corso = true
	var t: Dictionary = Dialogo.testi().get("viandante", {})
	if Scelte.viandanti_hanno_paura():
		await d.mostra([_riga(String(t.get("paura", "...")))])
		Rapporto.conta("viandanti_spaventati")
		_vai_via()
		return
	await d.mostra([_riga(String(t.get("chiede", "...")))])
	var opzioni: Array = ["Dagli un sorso della fiasca%s" % ("" if gio != null and gio.fiasche > 0 else " (è vuota)"), "Derubalo", "Lascialo stare"]
	var scelta := await d.scegli(_riga(String(t.get("domanda", "..."))), opzioni)
	if scelta == 0 and Scelte.aiuta_viandante(gio):
		await d.mostra([_riga(String(t.get("grazie", "...")))])
		Crescita.scrivi_diario("Ho diviso la fiasca con un viandante ferito. Mi ha guardato come si guarda un amico.")
		_vai_via()
		return
	if scelta == 1:
		Scelte.deruba_viandante(gio)
		await d.mostra([_riga(String(t.get("derubato", "...")))])
		Crescita.scrivi_diario("Ho preso le monete di un uomo ferito. Pesavano più di quanto valessero.")
		_vai_via()
		return
	if scelta == 0:
		await d.mostra([_riga("La fiasca è vuota? Allora vai. Non è colpa tua.")])
	_in_corso = false
	Rapporto.conta("viandanti_lasciati")


func _vai_via() -> void:
	remove_from_group("interagibili")
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 1.0)
	tw.tween_callback(queue_free)
