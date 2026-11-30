class_name Npc
extends Node2D
# Riga 39 (fase 9.4): la Velata, l'NPC di prova. Figura velata e calda, si parla con Afferra ("Parla"): mercante con i
# prezzi che cambiano se torni spesso, voci di corridoio sulle nemesi, informazioni sulla nemesi a pagamento, una magia
# insegnata, una missione che ricorda se l'hai tradita. Salvata (missione compiuta) ti aiuta contro il mid boss.
# Ricorda tutto nel suo quaderno (Memoria.quaderno("npc:velata"), come i nemici): visite, missione, tradimento.
# Si paga in monete (quelle del sogno, Giocatore.monete: riga 42); l'essenza fa crescere.

const ID := "npc:velata"
const NOME := "La Velata"
const PREZZO_POZIONE := 12
const PREZZO_NEMESI := 8
const PREZZO_MAGIA := 25
const SCONTO_PER_VISITA := 0.05   # chi torna spesso paga meno (fino a SCONTO_MASSIMO)
const SCONTO_MASSIMO := 0.3
const MISSIONE_SCHELETRI := 3     # "Riporta a dormire tre Sepolti"
const COLORE := Color(1.0, 0.72, 0.42)

var sprite: SpriteAnimato
var _luce: PointLight2D
var _area: Area2D
var _uccisi_all_inizio := 0
var _parla_in_corso := false
var _cliente: Giocatore


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("npc")
	sprite = SpriteAnimato.new()
	sprite.carica("mago")
	sprite.riproduci("fermo")
	sprite.flip_h = true
	sprite.modulate = Color(1.25, 0.92, 0.68)   # velata e calda: tinte calde sul mantello scuro
	sprite.light_mask = Effetti.L_DAVANTI
	add_child(sprite)
	_luce = Effetti.luce(COLORE, 70.0, 0.9, 30.0)
	_luce.position = Vector2(0, -30)
	add_child(_luce)
	Ombra.aggiungi(self, sprite, 18.0)
	_area = Area2D.new()
	_area.collision_layer = Effetti.S_BERSAGLI
	_area.collision_mask = 0
	_area.monitoring = false
	_area.set_meta("bersaglio", self)
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(20, 44)
	forma.shape = r
	forma.position = Vector2(0, -22)
	_area.add_child(forma)
	add_child(_area)
	var q := quaderno()
	if String(q.get("missione", "")) == "in_corso":
		_uccisi_all_inizio = int(q.get("uccisi_all_inizio", 0))


static func quaderno() -> Dictionary:
	return Memoria.quaderno(ID)


static func visite() -> int:
	return int(quaderno().get("visite", 0))


static func tradita() -> bool:
	return bool(quaderno().get("tradito", false))


static func salvata() -> bool:
	return String(quaderno().get("missione", "")) == "compiuta"


static func prezzo(base: int) -> int:
	# Chi torna spesso paga meno; chi l'ha tradita paga il doppio.
	var p := float(base) * (1.0 - minf(SCONTO_MASSIMO, SCONTO_PER_VISITA * visite()))
	if tradita():
		p *= 2.0
	return maxi(1, roundi(p))


func puo_interagire() -> bool:
	return not _parla_in_corso


func etichetta() -> String:
	return "Parla"


func subisci(_danno: int, _da: Vector2, _spinta: float) -> bool:
	# Colpirla è tradirla: se ne ricorda per sempre (prezzi doppi, la missione salta).
	var q := quaderno()
	if bool(q.get("tradito", false)) or Dispositivo.bot_attivo:
		return false   # il bot non la tradisce: la memoria è una sola, e la Velata è di chi gioca
	q["tradito"] = true
	if String(q.get("missione", "")) == "in_corso":
		q["missione"] = "tradita"
	Memoria.racconta(ID, {"fatto": "tradita"})
	Effetti.impatto(get_parent(), global_position + Vector2(0, -24), "carne", 1.0, 0.6)
	get_tree().call_group("dialogo", "mostra", [{"chi": NOME, "verso": "verso_voce", "testo": "Ricorderò questo colpo più a lungo di te."}])
	Rapporto.conta("npc_traditi")
	return true


func voci() -> String:
	# Voci di corridoio: chi ti dà la caccia (le nemesi vive).
	var vive: Array = Memoria.nemesi.filter(func(r: Dictionary) -> bool: return int(r.get("sconfitte", 0)) < 3)
	if vive.is_empty():
		return "Nessuno ti cerca, per ora. Ma le ossa parlano, e parlano di te."
	var r: Dictionary = vive[0]
	return "Si dice che %s ti cerchi. Ti ha già battuto %d volte." % [Memoria.nome_completo(r), int(r.get("vittorie", 0))]


func informazioni_nemesi() -> String:
	# Il mercante della nemesi: cosa ha imparato e cosa sa fare.
	var vive: Array = Memoria.nemesi.filter(func(r: Dictionary) -> bool: return int(r.get("sconfitte", 0)) < 3)
	if vive.is_empty():
		return "Non c'è nessuno di cui valga la pena parlare."
	var r: Dictionary = vive[0]
	var sa: Array = r.get("capacita", [])
	var lezione := String(r.get("lezione", ""))
	return "%s ha imparato %s. Sa fare: %s." % [Memoria.nome_completo(r), lezione if lezione != "" else "poco di te",
			", ".join(sa) if not sa.is_empty() else "solo ciò che sapeva"]


func _magia_da_insegnare() -> Array:
	return Crescita.prossima("mistico")


func interagisci(g: Node) -> void:
	if _parla_in_corso:
		return
	_parla_in_corso = true
	await _conversazione(g as Giocatore)
	_parla_in_corso = false


func _conversazione(g: Giocatore) -> void:
	var q := quaderno()
	q["visite"] = visite() + 1
	Memoria.racconta(ID, {"fatto": "visita"})
	Rapporto.conta("npc_visite")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	if d == null:
		return
	var saluto := "Sei tornato. Ti faccio un prezzo da vecchio amico." if visite() > 3 else "Una leggenda senza fine. Ne ho viste poche."
	if tradita():
		saluto = "Ricordo il tuo colpo. I prezzi, per te, sono doppi."
	await d.mostra([{"chi": NOME, "verso": "verso_voce", "testo": saluto}])
	_controlla_missione(q)
	var magia := _magia_da_insegnare()
	_cliente = g
	var opzioni := ["Pozione di salute (%d monete)" % prezzo(PREZZO_POZIONE), "Voci di corridoio",
			"Della mia nemesi (%d monete)" % prezzo(PREZZO_NEMESI),
			("Insegnami: %s (%d monete)" % [String(magia[1]), prezzo(PREZZO_MAGIA)]) if not magia.is_empty() else "Non ho più niente da insegnarti",
			_testo_missione(q), "Niente"]
	var scelta := await d.scegli({"chi": NOME, "verso": "verso_voce", "testo": "Hai %d monete. Cosa cerchi?" % g.monete}, opzioni)
	var risposta := ""
	match scelta:
		0:
			if _paga(prezzo(PREZZO_POZIONE)):
				g.bevi("salute", "media")
				risposta = "Bevi piano. Il sogno brucia in gola."
				Rapporto.conta("npc_acquisti")
			else:
				risposta = "Non ti bastano le monete."
		1:
			risposta = voci()
		2:
			risposta = informazioni_nemesi() if _paga(prezzo(PREZZO_NEMESI)) else "Le informazioni costano."
		3:
			if magia.is_empty():
				risposta = "Sai già tutto quello che so io."
			elif _paga(prezzo(PREZZO_MAGIA)):
				Crescita.insegna(String(magia[0]))
				risposta = "%s: %s. Ora è tua." % [String(magia[1]), String(magia[2])]
				Rapporto.conta("npc_magie")
			else:
				risposta = "Non ti bastano le monete."
		4:
			risposta = _missione(q)
		_:
			risposta = "Torna quando vuoi. Io resto qui, finché il sogno regge."
	await d.mostra([{"chi": NOME, "verso": "verso_voce", "testo": risposta}])


func _paga(quanto: int) -> bool:
	if _cliente == null or _cliente.monete < quanto:
		return false
	_cliente.monete -= quanto
	_cliente.armi_cambiate.emit()
	return true


func _testo_missione(q: Dictionary) -> String:
	match String(q.get("missione", "")):
		"":
			return "Hai bisogno di qualcosa?"
		"in_corso":
			return "La missione (%d di %d)" % [mini(MISSIONE_SCHELETRI, _uccisi()), MISSIONE_SCHELETRI]
		"compiuta":
			return "Come stai?"
	return "La missione"


func _uccisi() -> int:
	return int(Memoria.battuti_per_tipo.get("scheletro", 0)) - int(quaderno().get("uccisi_all_inizio", 0))


func _missione(q: Dictionary) -> String:
	match String(q.get("missione", "")):
		"":
			if tradita():
				return "A chi mi ha colpita non chiedo niente."
			q["missione"] = "in_corso"
			q["uccisi_all_inizio"] = int(Memoria.battuti_per_tipo.get("scheletro", 0))
			Rapporto.conta("npc_missioni")
			return "Tre Sepolti mi tengono qui. Riportali a dormire, e io sarò libera di aiutarti."
		"in_corso":
			return "Ancora %d. Le loro ossa mi tengono la veste." % maxi(0, MISSIONE_SCHELETRI - _uccisi())
		"compiuta":
			return "Quando la Penitenza arriverà, io ci sarò."
		"tradita":
			return "Mi hai colpita mentre ti aiutavo. Non lo dimentico."
	return ""


func _controlla_missione(q: Dictionary) -> void:
	if String(q.get("missione", "")) == "in_corso" and _uccisi() >= MISSIONE_SCHELETRI:
		q["missione"] = "compiuta"
		Crescita.essenza += 50
		Crescita.salva()
		Memoria.racconta(ID, {"fatto": "salvata"})
		Rapporto.conta("npc_salvati")
		get_tree().call_group("hud", "messaggio", "La Velata è libera: +50 essenza. Ti aiuterà contro il mid boss.", 3.5)


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.002)
