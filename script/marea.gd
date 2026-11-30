class_name Marea
extends Node2D
# Acqua che sale e scende (ROADMAP riga 16, fase 15.1): un solo sistema per tutti i livelli. A fasi: bassa (ferma), avviso
# (risacca: si sente, la superficie trema e ribolle, il segno sulla parete lampeggia), sale, alta (ferma), scende. Sotto il
# pavimento della stanza l'acqua resta nel pozzo; sopra, allaga la stanza intera. Con "danno" diventa un pericolo che sale
# e ferisce (il fuoco rosso di Colapesce). Le grate legate alla marea sono aperte solo quando l'acqua è bassa.
# I dati vengono dal livello (chiave "marea" di una stanza): vedi Livello e Stanza._maree().

signal cambiata(fase: String)

const FASI := ["bassa", "avviso", "sale", "alta", "scende"]

var dati := {}                     # nome, stanza (Rect2), pozzo [x0, x1], pavimento, fondo, basso, alto, tempi [5], danno
var acqua := {}                    # il dizionario che Stanza.acqua_in() trova: "rett" e "superficie" cambiano qui
var fase := "bassa"
var livello_acqua := 0.0           # quota della superficie adesso
var _t := 0.0
var _vista: Acqua
var _segno: Line2D
var _grate: Array = []
var _t_danno := 0.0


func _ready() -> void:
	add_to_group("maree")
	livello_acqua = float(dati["basso"])
	acqua = {"nome": "marea:" + String(dati["nome"]), "rett": _rett(livello_acqua), "superficie": livello_acqua,
			"immersione": [0.0, 0.0, 0.0], "marea": self}
	_vista = Acqua.new()
	_vista.rett = acqua["rett"]
	if float(dati.get("danno", 0.0)) > 0.0:
		_vista.pericolo = true
	add_child(_vista)
	# Il segno sulla parete: fin dove arriva l'acqua alta (si vede sempre; lampeggia all'avviso).
	var st: Rect2 = dati["stanza"]
	_segno = Line2D.new()
	_segno.points = PackedVector2Array([Vector2(st.position.x + 8.0, float(dati["alto"])), Vector2(st.end.x - 8.0, float(dati["alto"]))])
	_segno.width = 2.0
	_segno.default_color = Color(0.55, 0.62, 0.66, 0.35)
	_segno.material = Catena.materiale()
	_segno.z_index = -20
	add_child(_segno)
	for g: Dictionary in dati.get("grate", []):
		var p := Porta.new()
		p.nome = "grata_marea"
		p.foglio = ""   # un blocco di pietra della misura giusta (il disegno della grata dei muri è alto il doppio)
		p.misura = Vector2(20, float(g["alto"]))
		p.spostamento = Vector2(0, float(g["alto"]) - 4.0)   # aperta: scende sotto il fondo
		p.position = g["dove"]
		add_child(p)
		_grate.append(p)
	_aggiorna_grate()


func _rett(quota: float) -> Rect2:
	# Sotto il pavimento l'acqua sta nel pozzo; sopra allaga tutta la stanza.
	var st: Rect2 = dati["stanza"]
	var x0: float = float(dati["pozzo"][0]) if quota > float(dati["pavimento"]) else st.position.x
	var x1: float = float(dati["pozzo"][1]) if quota > float(dati["pavimento"]) else st.end.x
	return Rect2(x0, quota, x1 - x0, float(dati["fondo"]) - quota)


func durata(nome_fase: String) -> float:
	return float((dati.get("tempi", [12, 2.5, 4, 6, 4]) as Array)[FASI.find(nome_fase)])


func bassa() -> bool:
	# Per il bot e le grate: si può passare dal fondo (bassa, o appena all'avviso).
	return fase in ["bassa", "avviso"]


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= durata(fase):
		_t = 0.0
		fase = FASI[(FASI.find(fase) + 1) % FASI.size()]
		cambiata.emit(fase)
		_aggiorna_grate()
		if fase == "avviso":
			Suoni.suona("bolle", Vector2((acqua["rett"] as Rect2).get_center().x, livello_acqua), 0.0, 0.6)   # la risacca
			Suoni.suona("crollo", Vector2((acqua["rett"] as Rect2).get_center().x, livello_acqua), -10.0, 0.5)
			Rapporto.conta("maree_avviso")
	var basso := float(dati["basso"])
	var alto := float(dati["alto"])
	match fase:
		"sale":
			livello_acqua = lerpf(basso, alto, clampf(_t / durata("sale"), 0.0, 1.0))
		"scende":
			livello_acqua = lerpf(alto, basso, clampf(_t / durata("scende"), 0.0, 1.0))
		"alta":
			livello_acqua = alto
		_:
			livello_acqua = basso
	var tremito := 0.0
	if fase == "avviso":
		tremito = sin(_t * 30.0) * 2.0   # la superficie trema: sta per salire
		_segno.default_color.a = 0.35 + 0.5 * absf(sin(_t * 8.0))
	else:
		_segno.default_color.a = 0.35
	var r := _rett(livello_acqua + tremito)
	acqua["rett"] = r
	acqua["superficie"] = r.position.y
	_vista.imposta(r)
	if float(dati.get("danno", 0.0)) > 0.0:
		_ferisci(delta, r)


func _ferisci(delta: float, r: Rect2) -> void:
	# Pericolo che sale (fuoco): chi ci sta dentro perde vita ogni tanto.
	_t_danno -= delta
	if _t_danno > 0.0:
		return
	var g := get_tree().get_first_node_in_group("giocatore") as Giocatore
	if g != null and r.has_point(g.global_position + Vector2(0, -10)):
		_t_danno = 1.0
		g.ferita_ambiente(int(dati["danno"]), "fuoco")


func _aggiorna_grate() -> void:
	for p: Porta in _grate:
		if bassa():
			p.apri()
		else:
			p.chiudi()
