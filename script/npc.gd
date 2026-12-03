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
var vita: Vita   # riga 59: respiro, routine, sguardo, saluti e frasi d'ambiente


func _ready() -> void:
	add_to_group("interagibili")
	add_to_group("npc")
	sprite = SpriteAnimato.new()
	sprite.carica("velata")   # revisione della riga 59: col foglio del mago si confondeva con l'Eremita nemico
	sprite.riproduci("fermo")
	sprite.flip_h = true
	sprite.modulate = Color(1.08, 1.0, 0.92)   # i colori stanno nel foglio "velata" (cappuccio scuro, veste d'osso)
	sprite.light_mask = Effetti.L_DAVANTI
	sprite.luce_di_taglio(0.6)   # la sagoma si stacca dal muro anche lontano dalla torcia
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
	# Riga 59: viva. Bastone e mantello del mago: in piedi, il rito col bastone alzato, accucciata, addormentata.
	vita = Vita.new(self, sprite)
	vita.pose = {
		"attesa": {"anim": "fermo", "da": -1.0},
		"lavora": {"anim": "evoca", "da": 0.2, "a": 0.6, "periodo": 2.6},
		"siede": {"anim": "svanisce", "da": 0.7, "a": 0.8, "periodo": 4.0, "chino": 0.05},
		"dorme": {"anim": "svanisce", "da": 1.0, "chino": 0.25},
		"gesto": {"anim": "svanisce", "da": 0.0, "a": 0.3},
		"paura": {"anim": "svanisce", "da": 0.3, "a": 0.45, "periodo": 0.8},   # rannicchiata, bastone basso: mai il rito davanti a chi la spaventa   # un piccolo inchino (con "richiamo" puntava il bastone: sembrava una minaccia)
	}
	vita.cammina = "cammina"
	vita.posti = [0.0, -22.0, 18.0]
	vita.frasi = _frasi_d_ambiente
	vita.saluto = _saluto_breve
	vita.freddo = func() -> bool: return fredda()
	vita.occupato = func() -> bool: return _parla_in_corso
	add_child(vita)


static func fredda() -> bool:
	# Riga 59: tradita, o davanti a chi è diventato crudele, non saluta e si scosta.
	return tradita() or Scelte.livello() >= 2


static func _frasi(chiave: String) -> Array:
	return ((Dialogo.testi().get("frasi_npc", {}) as Dictionary).get("velata", {}) as Dictionary).get(chiave, [])


func _saluto_breve() -> String:
	var elenco := _frasi("saluti_amici" if visite() > 3 or salvata() else "saluti")
	return String(elenco[randi() % elenco.size()]) if not elenco.is_empty() else ""


func _frasi_d_ambiente() -> Array:
	if fredda():
		return _frasi("fredde")
	var elenco := _frasi("comuni").duplicate()
	match String(quaderno().get("missione", "")):
		"in_corso":
			elenco.append_array(_frasi("missione"))
		"compiuta":
			elenco.append_array(_frasi("salvata"))
	return elenco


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
	var p := maxi(1, roundi(float(base) * (1.0 - minf(SCONTO_MASSIMO, SCONTO_PER_VISITA * visite()))))
	return p * 2 if tradita() else p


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
	Memoria.salva()   # revisione 62 (02 C-03): il tradimento resta anche chiudendo il gioco subito dopo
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
	Memoria.salva()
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
		Memoria.salva()   # revisione 62 (02 C-03): altrimenti la missione si faceva pagare due volte
		Rapporto.conta("npc_salvati")
		get_tree().call_group("hud", "messaggio", "La Velata è libera: +50 essenza. Ti aiuterà contro il mid boss.", 3.5)


func _process(_delta: float) -> void:
	if _luce != null:
		_luce.energy = 0.8 + 0.15 * sin(Time.get_ticks_msec() * 0.002)



# ------------------------------------------------------------------ riga 59: NPC vivi (issue #25 punto 11)
# "Sembravano belle statuine sullo sfondo": una vita sola per Velata, ospiti e viandante. Respirano, cambiano posa,
# seguono una routine (attesa, lavoro, seduti, sonno, qualche passo fra 2-3 posti vicini), si girano verso chi arriva,
# salutano o fanno un passo indietro, dicono una frase breve sopra la testa. Mai un corpo fisico: non bloccano niente.

class Vita extends Node:
	const VICINO_X := 120.0
	const VICINO_Y := 70.0
	const SALUTO_OGNI := 45.0       # secondi prima di salutare di nuovo
	const FRASE_OGNI := [12.0, 25.0]
	const PRIMA_FRASE := [4.0, 8.0]
	const FRASE_DURA := 3.5
	const PASSO_INDIETRO := 36.0   # revisione: a 16-20 px il passo indietro non si vedeva
	const LONTANO_DA_CASA := 40.0   # mai lontano da dove il gioco li aspetta
	const LOTTA_RECENTE := 4.0
	const GESTO := 0.9
	const LAVORO_LONTANO := 150.0
	const ALTEZZA_FRASE := 62.0     # sopra la testa, in pixel di gioco

	var figura: Node2D
	var sprite: SpriteAnimato
	var pose := {}                  # stato -> {anim, da, a, periodo, chino, inclina}; da < 0 = animazione a ciclo
	var cammina := ""               # animazione per camminare ("" = si sposta piano restando nella posa)
	var posti: Array = [0.0]        # spostamenti in x da casa
	var frasi := Callable()         # -> Array di frasi d'ambiente
	var saluto := Callable()        # -> frase del saluto ("" = non saluta)
	var freddo := Callable()        # -> vero = niente saluto, passo indietro sempre
	var triste := Callable()        # -> vero = posa seduta e china
	var occupato := Callable()      # -> vero mentre si parla con lui
	var nel_rifugio := false
	var velocita_routine := 1.0     # le prove la accelerano
	# Riga 62c: la giornata (nel rifugio): -> {"stato", "dove"} (coordinate del genitore) secondo l'ora; vuota = a caso.
	var giornata := Callable()
	var percorso := Callable()      # (da, a) -> tappe (le scale fra un piano e l'altro)
	var viaggi := 0
	var _tappe: Array = []
	var _giornata_vista := ""

	var stato := "attesa"
	var vicino := false
	var saluti := 0
	var passi_indietro := 0
	var frasi_dette := 0
	var ultima_frase := ""
	var casa := Vector2.ZERO
	var verso_iniziale := false     # flip_h quando nessuno lo guarda

	var _k := 1.0
	var _t := 0.0
	var _t_stato := 4.0
	var _t_frase := 0.0
	var _t_gesto := 0.0
	var _t_paura := 0.0
	var _t_lotta := 0.0
	var _vita_vista := -1
	var _ultimo_saluto := -1000.0
	var _meta_x := 0.0
	var _etichetta: Label
	var _tw_frase: Tween
	var _hud: CanvasLayer
	var _principale: Node

	func _init(chi: Node2D, s: SpriteAnimato) -> void:
		figura = chi
		sprite = s

	func _ready() -> void:
		casa = figura.position
		_meta_x = casa.x
		_k = sprite.scale.x / sprite.scala_base.x
		verso_iniziale = sprite.flip_h
		_t = randf() * 10.0
		_t_stato = randf_range(3.0, 7.0)
		_etichetta = Label.new()
		_etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_etichetta.add_theme_color_override("font_color", Stile.TESTO)
		Stile.testo_su_scena(_etichetta)
		_etichetta.modulate.a = 0.0
		_etichetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Controllo da capo (Vincenzo, 01/12): nel mondo la frase era piccola, a metà risoluzione, e accanto alla torcia
		# il bagliore e la nebbia la sbiadivano. Sta sullo strato dell'interfaccia (HUD) e segue la testa sullo schermo.
		var p: Node = figura.get_parent()   # si risale fino al gioco (Principale): vale anche negli strumenti delle foto
		while p != null and not p.has_method("schermo_da_mondo"):
			p = p.get_parent()
		_hud = p.get("hud") as CanvasLayer if p != null else null
		if _hud != null and p.has_method("schermo_da_mondo"):
			_principale = p
			_metti_nell_hud.call_deferred()
			figura.tree_exiting.connect(_etichetta.queue_free)
		else:
			_etichetta.size = Vector2(240, 14)
			_etichetta.position = Vector2(-120, -72)
			_etichetta.add_theme_font_size_override("font_size", 9)
			_etichetta.add_theme_constant_override("outline_size", 4)   # a 9 px il contorno di serie mangia le lettere
			_etichetta.material = Effetti.materiale_piatto()   # leggibile anche al buio
			_etichetta.z_index = 40
			figura.add_child.call_deferred(_etichetta)
		_mostra_posa()

	func _segui_etichetta() -> void:
		# Sopra la testa, in pixel dello schermo: grandezza dal rapporto fra schermo e mondo.
		if _principale == null or not is_instance_valid(_etichetta) or _etichetta.modulate.a <= 0.0:
			return
		var testa := figura.global_position + Vector2(0, -ALTEZZA_FRASE)
		var a: Vector2 = _principale.schermo_da_mondo(testa)
		var px: float = (_principale.schermo_da_mondo(testa + Vector2(10, 0)) - a).x / 10.0
		var grande := clampi(int(round(9.0 * px)), 13, 44)
		if _etichetta.get_theme_font_size("font_size") != grande:
			_etichetta.add_theme_font_size_override("font_size", grande)
			_etichetta.add_theme_constant_override("outline_size", maxi(4, grande / 4))
			_etichetta.add_theme_constant_override("shadow_offset_y", maxi(2, grande / 10))
		_etichetta.size = Vector2(grande * 26, round(grande * 1.6))
		# pixel interi: a metà pixel le lettere si staccano ("so tto")
		_etichetta.position = (a - Vector2(_etichetta.size.x * 0.5, _etichetta.size.y)).round()

	func _metti_nell_hud() -> void:
		if not is_instance_valid(_hud) or not is_instance_valid(_etichetta):
			return
		_hud.add_child(_etichetta)
		_hud.move_child(_etichetta, 0)   # sotto barre, scritte e tasti a schermo

	func frase_su_schermo() -> bool:
		return _principale != null and is_instance_valid(_etichetta) and _etichetta.get_parent() == _hud

	func testo_visibile() -> String:
		return _etichetta.text if _etichetta != null and _etichetta.modulate.a > 0.5 else ""

	func di(testo: String) -> void:
		# Una frase breve sopra la testa (le scritte lunghe restano ai dialoghi).
		if testo == "" or _etichetta == null:
			return
		ultima_frase = testo
		_etichetta.text = testo
		if _tw_frase != null:
			_tw_frase.kill()
		_tw_frase = _etichetta.create_tween()
		_tw_frase.tween_property(_etichetta, "modulate:a", 1.0, 0.25)
		_tw_frase.tween_interval(FRASE_DURA)
		_tw_frase.tween_property(_etichetta, "modulate:a", 0.0, 0.5)

	func _giocatore() -> Giocatore:
		return get_tree().get_first_node_in_group("giocatore") as Giocatore

	func _dialogo_aperto() -> bool:
		var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
		return (d != null and d.in_corso()) or (occupato.is_valid() and occupato.call())

	func _process(delta: float) -> void:
		_t += delta
		_segui_etichetta()
		_t_gesto = maxf(0.0, _t_gesto - delta)
		_t_paura = maxf(0.0, _t_paura - delta)
		_t_lotta = maxf(0.0, _t_lotta - delta)
		var g := _giocatore()
		var era_vicino := vicino
		vicino = false
		if g != null and g.stato != Giocatore.Stato.MORTO:
			_osserva(g)
			var dd := g.global_position - figura.global_position
			vicino = absf(dd.x) < VICINO_X and absf(dd.y) < VICINO_Y
		if _dialogo_aperto():
			if _tw_frase != null:
				_tw_frase.kill()
			if _etichetta != null:
				_etichetta.modulate.a = 0.0
			if g != null:
				sprite.flip_h = g.global_position.x < figura.global_position.x
			_anima_posa()
			_respira()
			return
		if vicino:
			if not era_vicino:
				_arriva(g)
			sprite.flip_h = g.global_position.x < figura.global_position.x
			_anima_posa()
			_t_frase -= delta
			if _t_frase <= 0.0:
				_t_frase = randf_range(FRASE_OGNI[0], FRASE_OGNI[1])
				_frase()
		else:
			_routine(delta)
		_respira()

	func _osserva(g: Giocatore) -> void:
		# Dopo una lotta (colpi dati o presi) chi arriva fa paura per qualche secondo.
		if g.stato in [Giocatore.Stato.ATTACCO, Giocatore.Stato.CARICA, Giocatore.Stato.TIRO, Giocatore.Stato.COLPITO]:
			_t_lotta = LOTTA_RECENTE
		if _vita_vista >= 0 and g.vita < _vita_vista:
			_t_lotta = LOTTA_RECENTE
		_vita_vista = g.vita

	func _arriva(g: Giocatore) -> void:
		_t_frase = randf_range(PRIMA_FRASE[0], PRIMA_FRASE[1])
		if stato in ["dorme", "cammina"]:
			stato = "attesa"   # chi dormiva si sveglia, chi camminava si ferma a guardare
			_t_stato = randf_range(4.0, 8.0)
			_meta_x = figura.position.x
			_mostra_posa()
		var armato := g.famiglia_arma() != "mani_nude"
		var ferito := g.vita <= int(ceil(float(g.vita_massima()) * 0.4))
		var gelo: bool = freddo.is_valid() and freddo.call()
		if gelo or (armato and ferito) or _t_lotta > 0.0:
			_passo_indietro(g)
		elif _t - _ultimo_saluto > SALUTO_OGNI:
			var s: String = saluto.call() if saluto.is_valid() else ""
			if s != "":
				_ultimo_saluto = _t
				saluti += 1
				_t_gesto = GESTO
				di(s)
				Rapporto.conta("npc_saluti")

	func _passo_indietro(g: Giocatore) -> void:
		_t_paura = 3.0
		passi_indietro += 1
		Rapporto.conta("npc_passi_indietro")
		var verso := signf(figura.global_position.x - g.global_position.x)
		if verso == 0.0:
			verso = 1.0
		var x := figura.position.x + verso * PASSO_INDIETRO
		if absf(x - casa.x) > LONTANO_DA_CASA or not _pavimento(x):
			return   # contro un bordo resta dov'è: la paura si vede dal tremito e dal respiro svelto
		_meta_x = x
		var tw := figura.create_tween()
		tw.tween_property(figura, "position:x", x, 0.35).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	func _pavimento(x: float) -> bool:
		var p := figura.get_parent() as Node2D
		if p == null:
			return false
		var q := PhysicsRayQueryParameters2D.create(p.to_global(Vector2(x, casa.y - 6.0)), p.to_global(Vector2(x, casa.y + 10.0)),
				Effetti.S_MONDO | Effetti.S_PIATTAFORME)
		return not figura.get_world_2d().direct_space_state.intersect_ray(q).is_empty()

	func _frase() -> void:
		var elenco: Array = frasi.call() if frasi.is_valid() else []
		if elenco.is_empty() or stato == "dorme":
			return
		var scelta := String(elenco[randi() % elenco.size()])
		if scelta == ultima_frase and elenco.size() > 1:
			scelta = String(elenco[(elenco.find(scelta) + 1) % elenco.size()])
		frasi_dette += 1
		Rapporto.conta("npc_frasi")
		di(scelta)

	func _notte() -> float:
		# Rifugio: ci si torna di notte. Nel sogno il sonno viene col tempo, e sparisce se il Dormiente si agita.
		if nel_rifugio:
			return 2.0 + float(Crescita.notti % 2)
		if Sogno.agitazione() >= 2:
			return 0.0
		return clampf(Sogno.secondi() / 600.0, 0.0, 1.0) * 1.5

	func _routine(delta: float) -> void:
		_t_stato -= delta * velocita_routine
		if giornata.is_valid():
			_segui_giornata(delta)
			return
		if stato == "cammina":
			var dx := _meta_x - figura.position.x
			var passo := (28.0 if cammina != "" else 12.0) * delta * velocita_routine
			if absf(dx) <= passo:
				figura.position.x = _meta_x
				stato = "attesa"
				_t_stato = randf_range(4.0, 8.0)
				sprite.flip_h = verso_iniziale
				_mostra_posa()
			else:
				figura.position.x += signf(dx) * passo
				sprite.flip_h = dx < 0.0
				if cammina == "":
					_anima_posa()
			return
		if _t_stato > 0.0:
			_anima_posa()
			return
		var pesi := {"attesa": 3.0, "lavora": 2.0, "siede": 1.5, "dorme": _notte(), "cammina": 1.5 if posti.size() > 1 else 0.0}
		if Sogno.agitazione() >= 2 and not nel_rifugio:
			pesi["cammina"] *= 2.0   # irrequieti
			pesi["siede"] *= 0.5
		if triste.is_valid() and triste.call():
			pesi["siede"] *= 2.0
			pesi["lavora"] *= 0.5
		pesi[stato] = float(pesi.get(stato, 0.0)) * 0.3   # di rado la stessa cosa due volte
		var totale := 0.0
		for v: float in pesi.values():
			totale += v
		var r := randf() * totale
		var nuovo := "attesa"
		for k: String in pesi:
			r -= float(pesi[k])
			if r <= 0.0:
				nuovo = k
				break
		stato = nuovo
		_t_stato = randf_range(14.0, 24.0) if nuovo == "dorme" else randf_range(6.0, 12.0)
		if nuovo == "cammina":
			var candidati: Array = []
			for o: float in posti:
				if absf(casa.x + o - figura.position.x) > 4.0 and _pavimento(casa.x + o):
					candidati.append(casa.x + o)
			if candidati.is_empty():
				stato = "attesa"
			else:
				_meta_x = candidati[randi() % candidati.size()]
				if cammina != "":
					sprite.riproduci(cammina)
				return
		sprite.flip_h = verso_iniziale
		_mostra_posa()

	func _segui_giornata(delta: float) -> void:
		# Riga 62c: ognuno ha la sua giornata (Ospiti, dati/ospiti.json): dove sta e cosa fa a quell'ora. Quando l'ora
		# cambia ci va a piedi (anche per le scale); se chi gioca l'ha svegliato, dopo un poco torna a quel che faceva.
		if not _tappe.is_empty():
			var meta: Vector2 = _tappe[0]
			var passo := (28.0 if cammina != "" else 14.0) * delta * velocita_routine
			var d := meta - figura.position
			if d.length() <= passo:
				figura.position = meta
				_tappe.pop_front()
				if _tappe.is_empty():
					var g: Dictionary = giornata.call()
					stato = String(g["stato"])
					_t_stato = randf_range(6.0, 10.0)
					sprite.flip_h = verso_iniziale
					_mostra_posa()
			else:
				figura.position += d.normalized() * passo
				if absf(d.x) > 0.5:
					sprite.flip_h = d.x < 0.0
				if cammina != "":
					if sprite.animazione != cammina:
						sprite.riproduci(cammina)
				else:
					_anima_posa()
			return
		var g: Dictionary = giornata.call()
		var dove: Vector2 = g["dove"]
		var chiave := "%s@%d,%d" % [g["stato"], roundi(dove.x), roundi(dove.y)]
		if chiave != _giornata_vista:
			_giornata_vista = chiave
			casa = dove
			_meta_x = dove.x
			if figura.position.distance_to(dove) > 4.0:
				_tappe = percorso.call(figura.position, dove) if percorso.is_valid() else [dove]
				stato = "cammina"
				viaggi += 1
				Rapporto.conta("ospiti_spostati")
				return
		if stato != String(g["stato"]) and _t_stato <= 0.0:
			stato = String(g["stato"])
			sprite.flip_h = verso_iniziale
			_mostra_posa()
		_anima_posa()

	func _posa_attuale() -> Dictionary:
		var nome := stato
		if nome == "cammina" or not pose.has(nome):
			nome = "attesa"
		if _t_paura > 0.0 and pose.has("paura"):
			return pose["paura"]
		if nome == "lavora":
			var g := _giocatore()
			if g != null and g.global_position.distance_to(figura.global_position) < LAVORO_LONTANO:
				nome = "attesa"   # revisione: il rito col bastone alzato vicino a chi gioca sembrava un attacco
		if nome == "attesa" and triste.is_valid() and triste.call() and pose.has("siede"):
			nome = "siede"   # chi sta male resta seduto e chino
		return pose.get(nome, {})

	func _mostra_posa() -> void:
		var p := _posa_attuale()
		if not p.is_empty() and float(p.get("da", -1.0)) < 0.0:
			sprite.riproduci(String(p["anim"]))
		else:
			_anima_posa()

	func _anima_posa() -> void:
		var p := _posa_attuale()
		if p.is_empty():
			return
		if _t_gesto > 0.0 and pose.has("gesto"):
			var gs: Dictionary = pose["gesto"]
			sprite.posa(String(gs["anim"]), lerpf(float(gs["da"]), float(gs["a"]), sin((1.0 - _t_gesto / GESTO) * PI)))
			return
		if float(p.get("da", -1.0)) < 0.0:
			if sprite.animazione != String(p["anim"]) or not sprite.in_corso:
				sprite.riproduci(String(p["anim"]), true)
			return
		var k := 0.5 - 0.5 * cos(_t * TAU / float(p.get("periodo", 3.0)))
		sprite.posa(String(p["anim"]), lerpf(float(p["da"]), float(p.get("a", p["da"])), k))

	func _respira() -> void:
		# Respiro (più lento nel sonno, svelto nella paura), peso che si sposta, inclinazione della posa.
		var periodo := 4.6 if stato == "dorme" else (1.5 if _t_paura > 0.0 else 3.2)
		var b := 0.022 * sin(_t * TAU / periodo)
		sprite.scale = sprite.scala_base * _k * Vector2(1.0 - b * 0.5, 1.0 + b)
		var p := _posa_attuale()
		var lato := -1.0 if sprite.flip_h else 1.0
		var chino := float(p.get("chino", 0.0)) + float(p.get("inclina", 0.0)) * sin(_t * TAU / float(p.get("periodo", 3.0)))
		var gesto := sin((1.0 - _t_gesto / GESTO) * PI) if _t_gesto > 0.0 else 0.0
		chino -= 0.08 * gesto   # alza la testa per salutare
		if _t_paura > 0.0:
			chino += -0.07 + 0.02 * sin(_t * 40.0)   # il busto si tira indietro e trema
		sprite.rotation = chino * lato
		sprite.position = Vector2(0.6 * sin(_t * 0.7), -1.5 * gesto)
