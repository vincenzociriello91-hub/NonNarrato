extends Node2D
# Stanza, parte comune (riga 63, passo 4: file diviso in una catena, ogni file estende il precedente).
# Qui: atmosfera: corvi, meteo, nebbia, raggi, primo piano, sagome, qualità, luci.

const LARGHEZZA := 2880
const CRIPTA := 1344               # la cripta finisce qui, poi comincia la galleria
const PAVIMENTO := 480
const FONDO := 528
const CIELO := -288                # quota più alta che la telecamera può mostrare
const RIQUADRO := 96
# Muro di fondo della cripta, un carattere per riquadro da 96 pixel (righe da y 0 a 480).
const MURO: Array[String] = [
	"mcmmomgmmomcmm",
	"mmgmowmrmomgmm",   # v, w = brecce verso gli strati lontani (riga 55), mai dietro pietra disegnata davanti
	"cmmmomammomkmm",
	"mmcmomgmcommmc",
	"mmmmomcmmommmm",
]
# Muro di fondo della galleria (da x 1344, righe da y -288 a 480).
const MURO_GALLERIA: Array[String] = [
	"mmomvmmomgmmocwm",
	"cmomgmvomammovmc",
	"mmvmcmgomcvmommm",
	"mgommmcovmmgomcm",
	"mmocmamomvcmommm",
	"cmomwmgomcmmomma",
	"mmomrmcommmaommm",
	"mcommmmmopmmocmm",   # niente finestra dietro la scure del pendolo (revisione 0.1.48)
]
# Piattaforme attraversabili dal basso: x, y, larghezza.
const PIATTAFORME := [[300, 412, 96], [430, 344, 96], [580, 290, 192], [840, 356, 96], [980, 432, 96]]
# Galleria: piattaforme attraversabili (x, y, larghezza) e lastre che crollano (nome, x sinistra, y).
const PIATTAFORME_GALLERIA := [[2016, 312, 64]]
const FRAGILI := [["crollo1", 1920, 248], ["crollo2", 2024, 184]]
const PULVISCOLO := 170
const CENERE := 70               # fiocchi di cenere che cadono (riga 12b)
const PAVIMENTO_SOTTO := 1040
const FONDO_SOTTO := 1300
const LARGHEZZA_SOTTO := 1344
# "immersione": [x da, x a, quota dei piedi] = tratto sotto l'arco di roccia, da fare con i piedi sotto quella quota.
const ACQUE := [{"nome": "vasca", "rett": Rect2(560, 1056, 520, 184), "superficie": 1056.0, "immersione": [688.0, 992.0, 1168.0]}]
var giocatore: Giocatore
var meccanismi := {}               # nome -> porta, leva, piastra, forziere, lastra fragile, enigma
# Campo largo della telecamera da regista (Regia): le parti alte e ampie della galleria, dove conviene vedere
# di più. La torre (lastre che crollano, montacarichi, forziere in cima) e il salone (balconata con arciere e
# bestione, mago in alto, bracieri e nicchia segreta) sono alti 770 px: a zoom 1 se ne vede un terzo. La cripta
# e il corridoio della galleria (alti solo 480 e stretti) restano a zoom normale.
const GRANDEZZE_SAGOME := [1.0, 1.3, 0.85]   # rocce in primo piano sul bordo basso, di grandezze diverse
const GRUPPO_SAGOME := "sagome_primo_piano"
const ALFA_SAGOME := 0.94
var _sagome_sopra: Array = []      # sagome in primo piano della stanza e del sotterraneo (vedi _primo_piano)
var _sagome_sotto: Array = []
var _torce: Array = []
const MURO_FONDO := "muro_fondo"   # gruppo: ciò che riceve le ombre corte di muri e pilastri
var _nebbie: Array = []
# Riga 12b (guida di stile): una sola tinta d'accento per zona, nella nebbia e nel pulviscolo. La cripta è blu notte, la
# galleria (le fiaccole, il tesoro) arancio di brace spenta, il sotterraneo (l'acqua ferma, il Dormiente vicino) verde malato.
const COLORI_ZONA := {"cripta": Color(0.30, 0.36, 0.58), "galleria": Color(0.66, 0.36, 0.17), "sotterraneo": Color(0.22, 0.52, 0.30),
	# Controllo da capo (#23/#24): il tema di ogni livello ha i suoi colori (il Mondo 1 aggiungerà i suoi qui).
	"cuore": Color(0.42, 0.24, 0.36), "rifugio": Color(0.6, 0.42, 0.26), "ossario": Color(0.5, 0.48, 0.42),
	"pozzo": Color(0.26, 0.42, 0.36), "cappella": Color(0.36, 0.32, 0.56)}
var zona_tinta := ""
var _colore_strati: Color = COLORI_ZONA["cripta"]
var sfondo_3d: Sfondo3D   # riga 56b: lo sfondo lontano in 3D (se c'è, niente strati 2D)
var _dove_tinta := Vector2.ZERO
var _cenere: GPUParticles2D        # riga 58: sulla scheda video (Effetti.su_scheda_video)
var _pulviscolo: GPUParticles2D
var _rett_solidi: Array[Rect2] = []   # blocchi di pietra (i raggi non escono da una finestra coperta)
var raggi: Array[Node2D] = []         # raggi di luce dalle finestre (0.1.36)
var strati_lontani: Array[Parallax2D] = []   # riga 55: cielo e strati lontani (Profondita)
var _tempo := 0.0
var _t_luci := 0.0
var _t_ultima_lotta := -99.0       # la musica di lotta resta qualche secondo dopo l'ultimo nemico vicino
var sotto_terra := false           # la telecamera mostra il sotterraneo
# Livello costruito dai dati (fase 14.1, Livello.costruisci): se è vuoto la stanza è quella di prova scritta qui.
var livello: Dictionary = {}
func zona_di(punto: Vector2) -> String:
	if not livello.is_empty():
		var tema := String(livello.get("tema", "cripta"))
		return tema if COLORI_ZONA.has(tema) else "cripta"   # ogni livello ha il suo tema (#23/#24)
	if sotto_terra or (punto.y > float(PAVIMENTO) + 20.0 and punto.x < LARGHEZZA_SOTTO):
		return "sotterraneo"
	return "cripta" if punto.x < CRIPTA else "galleria"


func _tinta_per_zona(subito: bool = false) -> void:
	if not is_instance_valid(giocatore):
		return
	# Dalla telecamera (quel che si vede), non dai piedi di chi gioca: le foto delle zone spostano solo la vista.
	var cam := giocatore.camera
	var dove := cam.get_screen_center_position() if is_instance_valid(cam) else giocatore.global_position
	var zona := zona_di(dove)
	if zona == zona_tinta:
		return
	subito = subito or zona_tinta == "" or dove.distance_to(_dove_tinta) > 500.0   # salto di colpo (velo, stanza nuova)
	_dove_tinta = dove
	zona_tinta = zona
	var c: Color = COLORI_ZONA[zona]
	for velo: ColorRect in _nebbie:
		var m := velo.material as ShaderMaterial
		var letto: Variant = m.get_shader_parameter("colore")
		var da: Color = letto if letto != null else COLORI_ZONA["cripta"]   # mai impostato: il valore di serie dello shader
		if subito:
			m.set_shader_parameter("colore", c)
		else:
			var tw := velo.create_tween()
			tw.tween_method(func(x: Color) -> void: m.set_shader_parameter("colore", x), da, c, 1.6)
	# Riga 55: anche gli strati lontani prendono il colore della zona (56b: e la nebbia dello sfondo 3D).
	if is_instance_valid(sfondo_3d):
		sfondo_3d.colora(c)
	if subito:
		Profondita.colora(strati_lontani, c)
	elif not strati_lontani.is_empty():
		var tw_strati := create_tween()
		tw_strati.tween_method(func(x: Color) -> void: Profondita.colora(strati_lontani, x), _colore_strati, c, 1.6)
	_colore_strati = c
	var luce := c.lerp(Color.WHITE, 0.55)
	if is_instance_valid(_pulviscolo):
		var pm := _pulviscolo.process_material as ParticleProcessMaterial
		pm.color = Color(luce, pm.color.a)


func superfici_qui() -> Array:
	return superfici() if livello.is_empty() else livello["superfici"]


func estensione() -> Rect2:
	# Tutto ciò che la telecamera può mostrare.
	return Rect2(0, CIELO, LARGHEZZA, FONDO - CIELO) if livello.is_empty() else livello["limiti"]


func nel_rifugio() -> bool:
	return String(livello.get("nome", "")) == "rifugio"


func acqua_in(punto: Vector2) -> Dictionary:
	# L'acqua in cui sta "punto" ({} se è all'asciutto). La parte alta del rettangolo è la superficie.
	for a: Dictionary in (ACQUE if livello.is_empty() else livello.get("acque", [])):
		if (a["rett"] as Rect2).has_point(punto):
			return a
	return {}


static func superfici() -> Array:
	# Dove si può stare in piedi (per il bot). Le misure vengono dagli stessi blocchi di _solidi().
	# "isolata": ci si entra solo dai passaggi speciali; "condizione": esiste solo quando è vera
	# (una lastra fragile non crollata, un gradino segreto alzato).
	var elenco: Array = [
		{"id": "pavimento", "x0": 200.0, "x1": 1104.0, "y": float(PAVIMENTO), "passante": false},
		{"id": "alcova", "x0": 1200.0, "x1": 1310.0, "y": float(PAVIMENTO), "passante": false, "isolata": true},
		{"id": "ripiano", "x0": 48.0, "x1": 200.0, "y": 392.0, "passante": false},
		{"id": "terrazza", "x0": 1104.0, "x1": 1488.0, "y": 384.0, "passante": false},
		{"id": "galleria", "x0": 1338.0, "x1": 2112.0, "y": float(PAVIMENTO), "passante": false},
		{"id": "zoccolo", "x0": 2112.0, "x1": 2208.0, "y": 384.0, "passante": false},
		{"id": "torre_ovest", "x0": 2080.0, "x1": 2208.0, "y": 136.0, "passante": false},
		{"id": "sala", "x0": 2208.0, "x1": 2680.0, "y": float(PAVIMENTO), "passante": false},
		{"id": "salone", "x0": 2352.0, "x1": 2784.0, "y": 120.0, "passante": false},
		{"id": "balconata", "x0": 2480.0, "x1": 2640.0, "y": 352.0, "passante": false},
		{"id": "tesoro", "x0": 2712.0, "x1": 2832.0, "y": float(PAVIMENTO), "passante": false, "isolata": true},
		{"id": "gradino", "x0": 2784.0, "x1": 2832.0, "y": 40.0, "passante": false, "condizione": "porta:gradino"},
		{"id": "nicchia", "x0": 2600.0, "x1": 2768.0, "y": -48.0, "passante": false},
		# Sotterraneo: tutte "isolate", i passaggi sono in passaggi_speciali().
		{"id": "stanza_segreta", "x0": 148.0, "x1": 188.0, "y": float(PAVIMENTO), "passante": false, "isolata": true},
		{"id": "camera_ovest", "x0": 90.0, "x1": 330.0, "y": float(PAVIMENTO_SOTTO), "passante": false, "isolata": true},
		{"id": "fossa", "x0": 330.0, "x1": 430.0, "y": 1120.0, "passante": false, "isolata": true, "condizione": "rotto:assi"},
		{"id": "stanzino", "x0": 150.0, "x1": 240.0, "y": 1120.0, "passante": false, "isolata": true},
		{"id": "camera_ovest_est", "x0": 430.0, "x1": 560.0, "y": float(PAVIMENTO_SOTTO), "passante": false, "isolata": true},
		{"id": "camera_est", "x0": 1080.0, "x1": 1300.0, "y": float(PAVIMENTO_SOTTO), "passante": false, "isolata": true},
	]
	for i in PIATTAFORME.size():
		var p: Array = PIATTAFORME[i]
		elenco.append({"id": "p%d" % i, "x0": float(p[0]), "x1": float(p[0] + p[2]), "y": float(p[1]), "passante": true})
	for p: Array in PIATTAFORME_GALLERIA:
		elenco.append({"id": "scalino", "x0": float(p[0]), "x1": float(p[0] + p[2]), "y": float(p[1]), "passante": true})
	for f: Array in FRAGILI:
		elenco.append({"id": f[0], "x0": float(f[1]), "x1": float(f[1]) + PiattaformaFragile.LARGHEZZA, "y": float(f[2]),
				"passante": true, "fragile": true, "condizione": "fragile:" + String(f[0])})
	return elenco


func condizione(nome: String) -> bool:
	# Per il bot: "porta:<nome>" è del tutto aperta? "fragile:<nome>" è al suo posto?
	var parti := nome.split(":")
	if parti.size() != 2 or not meccanismi.has(parti[1]):
		return true
	var m: Node = meccanismi[parti[1]]
	if parti[0] == "porta":
		return (m as Porta).del_tutto_aperta()
	if parti[0] == "fragile":
		return (m as PiattaformaFragile).presente
	if parti[0] == "rotto":
		return not (m as Struttura).integra
	if parti[0] == "intera":
		return (m as Struttura).integra
	return true


const LUCI_ATMOSFERA := "luci_atmosfera"   # luci che non vengono da una fiamma: legate al profilo (luce di riempimento)
const CORVI := 4   # quanti corvi posati per stanza (riga 12b)


func _corvi() -> void:
	# Su piani rialzati e larghi abbastanza (non il pavimento, dove si combatte), lontano dall'inizio; col seme del sogno.
	var caso := RandomNumberGenerator.new()
	caso.seed = int(Memoria.sogni) * 7919 + 13
	var adatti: Array = []
	var inizio := giocatore.global_position if is_instance_valid(giocatore) else Vector2.ZERO
	for sup: Dictionary in superfici_qui():
		var largo := float(sup["x1"]) - float(sup["x0"])
		var x := (float(sup["x0"]) + float(sup["x1"])) * 0.5
		if largo < 60.0 or sup.get("isolata", false) or sup.has("condizione") or String(sup.get("id", "")).contains("pavimento"):
			continue
		if Vector2(x, float(sup["y"])).distance_to(inizio) < 200.0:
			continue
		# Solo sporgenze rialzate: almeno 60 px sopra il piano più basso sotto di loro (sul pavimento ci sono bracieri e casse).
		var piu_basso := float(sup["y"])
		for altra: Dictionary in superfici_qui():
			if float(altra["x1"]) > float(sup["x0"]) and float(altra["x0"]) < float(sup["x1"]):
				piu_basso = maxf(piu_basso, float(altra["y"]))
		if piu_basso - float(sup["y"]) < 60.0:
			continue
		adatti.append(sup)
	for k in mini(CORVI, adatti.size()):
		var sup: Dictionary = adatti.pop_at(caso.randi() % adatti.size())
		# Non sopra un oggetto: si provano più punti della sporgenza e si prende il primo lontano da tutti (spostarlo da un
		# oggetto alla volta poteva metterlo sopra il vicino: corvo dentro il forziere della torre).
		var oggetti: Array = get_tree().get_nodes_in_group("interagibili") + get_tree().get_nodes_in_group("casse")
		var posto := Vector2.INF
		for tentativo in 10:
			var p := Vector2(caso.randf_range(float(sup["x0"]) + 16.0, float(sup["x1"]) - 16.0), float(sup["y"]))
			var libero := true
			for cosa: Node in oggetti:
				if cosa is Node2D and (cosa as Node2D).global_position.distance_to(p) < 40.0:
					libero = false
					break
			if libero:
				posto = p
				break
		if posto == Vector2.INF:
			continue
		var corvo := Corvo.new()
		corvo.position = posto
		corvo.verso = 1 if caso.randf() < 0.5 else -1
		add_child(corvo)


const TOPI := 3        # riga 58: topi sui pavimenti (stanza di prova e livelli)
const GOCCE := 6       # punti da cui gocciola il soffitto


func _topi_e_gocce() -> void:
	# Riga 58 (issue #25 punto 10): topi che zampettano sui pavimenti larghi lontano dall'inizio, gocce che cadono da sotto
	# i blocchi di pietra sopra un pavimento. Col seme del sogno: stessi posti nello stesso sogno.
	var caso := RandomNumberGenerator.new()
	caso.seed = int(Memoria.sogni) * 104729 + 7
	var inizio := giocatore.global_position if is_instance_valid(giocatore) else Vector2.ZERO
	var larghi: Array = []
	for sup: Dictionary in superfici_qui():
		if float(sup["x1"]) - float(sup["x0"]) >= 160.0 and not sup.get("isolata", false) and not sup.has("condizione"):
			larghi.append(sup)
	for k in mini(TOPI, larghi.size()):
		var sup: Dictionary = larghi.pop_at(caso.randi() % larghi.size())
		var topo := Topo.new()
		topo.da = float(sup["x0"]) + 10.0
		topo.a = float(sup["x1"]) - 10.0
		topo.position = Vector2(caso.randf_range(topo.da, topo.a), float(sup["y"]))
		if topo.position.distance_to(inizio) < 120.0:
			topo.position.x = topo.a
		add_child(topo)
	# Gocce: sotto un blocco solido, sopra un piano a meno di 220 px.
	var punti: Array = []
	for b: Rect2 in _rett_solidi:
		if b.size.x < 40.0:
			continue
		var x := b.position.x + caso.randf_range(10.0, b.size.x - 10.0)
		var sotto := b.end.y
		var piano := INF
		for sup: Dictionary in superfici_qui():
			if float(sup["x0"]) <= x and float(sup["x1"]) >= x and float(sup["y"]) > sotto + 30.0:
				piano = minf(piano, float(sup["y"]))
		if piano - sotto < 220.0:
			punti.append([Vector2(x, sotto), piano - sotto])
	for k in mini(GOCCE, punti.size()):
		var p: Array = punti.pop_at(caso.randi() % punti.size())
		add_child(_gocciolio(p[0], p[1], caso.randf()))


func _gocciolio(dove: Vector2, caduta: float, fase: float) -> GPUParticles2D:
	# Una goccia ogni due o tre secondi; sparisce quando tocca il piano (la caduta dura sqrt(2h/g)).
	var g := 520.0
	var dura := sqrt(2.0 * caduta / g)
	var c := CPUParticles2D.new()
	c.position = dove + Vector2(0, 2)
	c.amount = 1
	c.lifetime = 2.2 + fase
	c.direction = Vector2.DOWN
	c.spread = 0.0
	c.initial_velocity_min = 0.0
	c.initial_velocity_max = 0.0
	c.gravity = Vector2(0, g)
	var goccia := Image.create(1, 3, false, Image.FORMAT_RGBA8)
	goccia.fill(Color(1, 1, 1, 1))
	c.texture = ImageTexture.create_from_image(goccia)
	var vita := Gradient.new()
	var fine := clampf(dura / c.lifetime, 0.05, 0.95)
	vita.offsets = PackedFloat32Array([0.0, fine * 0.98, fine, 1.0])
	vita.colors = PackedColorArray([Color(0.7, 0.8, 0.9, 0.9), Color(0.7, 0.8, 0.9, 0.9), Color(0.7, 0.8, 0.9, 0.0), Color(0.7, 0.8, 0.9, 0.0)])
	c.color_ramp = vita
	c.material = Effetti.materiale_luminoso()
	c.light_mask = 0
	c.z_index = 5
	var gpu := Effetti.su_scheda_video(c)
	gpu.add_to_group("gocce")
	return gpu


const OCCHI_BUIO := 5   # coppie di occhi nel buio nella stanza di prova; nei livelli una ogni due stanze (riga 48)


func _occhi_nel_buio() -> void:
	# Riga 48: occhi che si aprono dove le torce non arrivano, mai sulla pietra davanti né vicino a dove si comincia.
	if not livello.is_empty() and livello.get("nome", "") == "rifugio":
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = int(Memoria.sogni) * 104729 + 7
	var e := estensione()
	var inizio := giocatore.global_position if is_instance_valid(giocatore) else Vector2.ZERO
	var quanti := OCCHI_BUIO if livello.is_empty() else maxi(1, (livello["stanze"] as Array).size() / 2)
	var messi: Array[Vector2] = []
	for prova in 400:
		if messi.size() >= quanti:
			break
		var p := Vector2(caso.randf_range(e.position.x + 40.0, e.end.x - 40.0), caso.randf_range(e.position.y + 40.0, e.end.y - 60.0))
		if not posto_per_occhi(p, inizio, messi):
			continue
		var occhi := OcchiNelBuio.new()
		occhi.position = p
		add_child(occhi)
		messi.append(p)


func posto_per_occhi(p: Vector2, inizio: Vector2, altri: Array[Vector2]) -> bool:
	if p.distance_to(inizio) < 300.0 or illuminato(p):
		return false
	for t: Dictionary in _torce:
		if t.has("dove") and (t["dove"] as Vector2).distance_to(p) < LUCE_TORCIA + 60.0:
			return false   # anche le torce spente: si riaccendono
	for r: Rect2 in _rett_solidi:
		if r.grow(10.0).has_point(p):
			return false
	if acqua_in(p).size() > 0:
		return false
	for q: Vector2 in altri:
		if q.distance_to(p) < 260.0:
			return false
	return true


var _t_tremito := 30.0
var _t_strano := 90.0


func _meteo() -> void:
	# Riga 34: il meteo del sogno. Nebbia: più fitta; pioggia e sangue: gocce che cadono davanti (rosse col sangue, con
	# la luce che si arrossa); silenzio: la musica tace.
	match Sogno.meteo:
		"nebbia":
			for velo: ColorRect in _nebbie:
				var m := velo.material as ShaderMaterial
				if m != null:
					m.set_shader_parameter("densita", float(m.get_shader_parameter("densita")) * 1.8)
		"pioggia", "sangue":
			var p := CPUParticles2D.new()
			p.name = "Pioggia"
			p.amount = Effetti.quantita(160)
			p.lifetime = 0.9
			p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			p.emission_rect_extents = Vector2(420, 10)
			p.direction = Vector2(-0.15, 1)
			p.spread = 2.0
			p.gravity = Vector2.ZERO
			p.initial_velocity_min = 380.0
			p.initial_velocity_max = 460.0
			p.scale_amount_min = 1.0
			p.scale_amount_max = 1.6
			p.color = Color(0.6, 0.68, 0.82, 0.55) if Sogno.meteo == "pioggia" else Color(0.75, 0.12, 0.14, 0.6)
			var goccia := Image.create(1, 9, false, Image.FORMAT_RGBA8)   # gocce lunghe: un punto solo non si vedeva
			for y in 9:
				goccia.set_pixel(0, y, Color(1, 1, 1, float(y + 1) / 9.0))
			p.texture = ImageTexture.create_from_image(goccia)
			p.material = Effetti.materiale_luminoso()
			p.z_index = 18
			p.position = Vector2(0, -230)
			if is_instance_valid(giocatore) and giocatore.camera != null:
				giocatore.camera.add_child(Effetti.su_scheda_video(p))   # segue la vista
			if Sogno.meteo == "sangue":
				for cm: Node in get_children():
					if cm is CanvasModulate:
						(cm as CanvasModulate).color = (cm as CanvasModulate).color.lerp(Color(0.5, 0.18, 0.2), 0.35)
		"silenzio":
			Suoni.imposta_tensione(0)
			Suoni.silenzio_del_sogno = true
			Suoni.applica()
	if Sogno.meteo != "sereno" and not Dispositivo.in_prova:
		get_tree().call_group("hud", "messaggio", Sogno.NOMI_METEO[Sogno.meteo], 3.0)


var _agitazione_raccontata := 0


func _dormiente(delta: float) -> void:
	# Riga 34: più si resta nel sogno, più il Dormiente si agita: il mondo trema (dal primo livello) e arrivano nemici
	# strani, pallidi e più duri (dal secondo). Nelle prove no.
	if Dispositivo.in_prova or not is_instance_valid(giocatore) or giocatore.stato == Giocatore.Stato.MORTO:
		return
	if String(livello.get("nome", "")) == "rifugio":
		return   # revisione 62 (05 C-09): il rifugio è il posto sicuro
	var livello_ag := Sogno.agitazione()
	if livello_ag > _agitazione_raccontata:
		# Riga 24: il quaderno del Dormiente ricorda quando si è agitato e in quale sogno.
		_agitazione_raccontata = livello_ag
		Memoria.racconta("dormiente", {"agitazione": livello_ag, "sogno": Sogno.numero, "minuto": int(Sogno.secondi() / 60.0)})
	if livello_ag <= 0:
		return
	_t_tremito -= delta
	if _t_tremito <= 0.0:
		_t_tremito = 50.0 - 10.0 * livello_ag
		giocatore.scuoti(2.0 + livello_ag)
		Suoni.suona("crollo", giocatore.global_position + Vector2(0, -200), -10.0, 0.4)
		Effetti.scoppio(self, giocatore.global_position + Vector2(0, -180), Color(0.6, 0.56, 0.5, 0.6), 12, 30.0, 1.0, 200.0, false, 1.2,
				Vector2.DOWN, 80.0)
		Rapporto.conta("tremiti_del_dormiente")
	if livello_ag >= 2:
		_t_strano -= delta
		if _t_strano <= 0.0:
			_t_strano = 140.0 - 30.0 * livello_ag
			_nemico_strano()


func _nemico_strano() -> void:
	var tipi := ["scheletro", "saltatore", "mago"]
	var n := Nemico.new()
	n.tipo = tipi[randi() % tipi.size()]
	n.evocato = true
	n.set_meta("strano", true)
	var lato := -1.0 if randf() < 0.5 else 1.0
	n.position = giocatore.global_position
	n.add_to_group("nemici")
	add_child(n)
	# Revisione 62 (05 C-10): mai dentro la pietra né oltre un vuoto (come chi nasce accanto a un altro); prima dalla parte
	# scelta, poi dall'altra se lì c'è un muro vicino.
	var posto := n.posto_vicino(Vector2(lato * 180.0, 0.0), false)
	if absf(posto.x - giocatore.global_position.x) < 60.0:
		posto = n.posto_vicino(Vector2(-lato * 180.0, 0.0), false)
	n.global_position = posto
	if sotto_terra:
		n.set_meta("sotterraneo", true)
	n.vita += 2
	n.set("_vita_massima", n.vita)
	n.modulate = Color(0.75, 0.7, 1.0, 0.85)   # pallido: viene dal sonno del Dormiente
	n.call_deferred("_cambia", Nemico.Stato.INSEGUE)
	Effetti.scoppio(self, n.position + Vector2(0, -20), Color(0.7, 0.6, 1.0, 0.8), 20, 60.0, 0.8, -20.0)
	Rapporto.conta("nemici_strani")


func _atmosfera() -> void:
	var nuvola: Texture2D = load("res://arte/ambiente/rumore.png")
	var shader: Shader = load("res://shader/nebbia.gdshader")
	# Nebbia alta, dietro ai personaggi, e una fascia bassa davanti a tutto.
	var veli: Array = [[Rect2(0, CIELO + 60, LARGHEZZA, PAVIMENTO - CIELO - 50), -40, 0.2, Vector2(13, 4.6)],
			[Rect2(0, 396, LARGHEZZA, 130), 30, 0.26, Vector2(11, 1)]]
	if not livello.is_empty():
		# Stessa densità della stanza di prova: le ripetizioni seguono la larghezza (13 su 2880 px).
		var e := estensione()
		veli = [[e, -40, 0.2, Vector2(13.0 * e.size.x / LARGHEZZA, 4.6 * e.size.y / 768.0)]]
		for st: Dictionary in livello["stanze"]:
			var r: Rect2 = st["rett"]
			veli.append([Rect2(r.position.x, r.end.y - 84.0, r.size.x, 130), 30, 0.26, Vector2(11.0 * r.size.x / LARGHEZZA, 1)])
	for dati: Array in veli:
		var materiale := ShaderMaterial.new()
		materiale.shader = shader
		materiale.set_shader_parameter("rumore", nuvola)
		materiale.set_shader_parameter("densita", dati[2])
		materiale.set_shader_parameter("ripetizioni", dati[3])
		var velo := ColorRect.new()
		velo.material = materiale
		velo.position = (dati[0] as Rect2).position
		velo.size = (dati[0] as Rect2).size
		velo.z_index = dati[1]
		velo.light_mask = 0
		velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(velo)
		_nebbie.append(velo)

	# Pulviscolo sospeso nell'aria.
	var respiro := Gradient.new()
	respiro.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	respiro.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var pulviscolo := CPUParticles2D.new()
	var zona := Rect2(0, CIELO, LARGHEZZA, PAVIMENTO - CIELO) if livello.is_empty() else estensione()
	pulviscolo.position = zona.get_center()
	pulviscolo.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	pulviscolo.emission_rect_extents = zona.size * 0.5
	pulviscolo.amount = Effetti.quantita(PULVISCOLO)
	pulviscolo.lifetime = 6.0
	pulviscolo.preprocess = 6.0
	pulviscolo.spread = 180.0
	pulviscolo.initial_velocity_min = 2.0
	pulviscolo.initial_velocity_max = 7.0
	pulviscolo.gravity = Vector2(0, -1)
	pulviscolo.color = Color(0.8, 0.72, 0.6, 0.3)
	pulviscolo.color_ramp = respiro
	pulviscolo.material = Effetti.materiale_luminoso()
	pulviscolo.light_mask = 0
	pulviscolo.z_index = 25
	_pulviscolo = Effetti.su_scheda_video(pulviscolo)
	add_child(_pulviscolo)
	var cenere := CPUParticles2D.new()
	cenere.name = "Cenere"
	cenere.position = Vector2(zona.get_center().x, zona.position.y)
	cenere.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cenere.emission_rect_extents = Vector2(zona.size.x * 0.5, 4.0)
	cenere.amount = Effetti.quantita(CENERE)
	cenere.lifetime = maxf(8.0, zona.size.y / 14.0)
	cenere.preprocess = cenere.lifetime
	cenere.direction = Vector2(0.15, 1.0)
	cenere.spread = 12.0
	cenere.initial_velocity_min = 9.0
	cenere.initial_velocity_max = 16.0
	cenere.gravity = Vector2(0, 1.5)
	cenere.angular_velocity_min = -40.0
	cenere.angular_velocity_max = 40.0
	cenere.scale_amount_min = 1.0
	cenere.scale_amount_max = 2.0
	cenere.color = Color(0.74, 0.72, 0.74, 0.8)
	cenere.color_ramp = respiro
	cenere.light_mask = Effetti.L_DAVANTI
	cenere.z_index = 24
	_cenere = Effetti.su_scheda_video(cenere)
	add_child(_cenere)
	_tinta_per_zona(true)


func _raggi(da_finestre: Array = []) -> void:
	# Raggi di luce fredda dalle finestre a grata della cripta e della galleria (0.1.36): fasci obliqui che
	# sfumano verso il pavimento, con la polvere che ci danza dentro. Additivi: schiariscono soltanto.
	# Riga 62c: un muro disegnato a mano (il rifugio) passa le sue finestre (centro della grata).
	var finestre: Array = da_finestre.duplicate()
	for r in (MURO.size() if da_finestre.is_empty() else 0):
		for c in MURO[r].length():
			if MURO[r][c] == "g":
				finestre.append(Vector2(c * RIQUADRO + RIQUADRO * 0.5, (r + 1) * RIQUADRO - RIQUADRO * 0.62))
	for r in (MURO_GALLERIA.size() if da_finestre.is_empty() else 0):
		for c in MURO_GALLERIA[r].length():
			if MURO_GALLERIA[r][c] == "g":
				finestre.append(Vector2(CRIPTA + c * RIQUADRO + RIQUADRO * 0.5, CIELO + (r + 1) * RIQUADRO - RIQUADRO * 0.62))
	var respiro := Gradient.new()
	respiro.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	respiro.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	for dove: Vector2 in finestre:
		if _rett_solidi.any(func(b: Rect2) -> bool: return b.grow(6.0).has_point(dove)):
			continue   # finestra coperta da un blocco di pietra
		var fascio := Node2D.new()
		fascio.position = dove
		fascio.z_index = 22
		fascio.set_meta("fase", randf() * TAU)
		# Il fascio scende fino al primo blocco di pietra sotto (pavimento, ripiano), non lo attraversa.
		var pendenza := tan(deg_to_rad(16.0))   # verso il basso a destra
		var lungo := 240.0
		for b: Rect2 in _rett_solidi:
			var x_arrivo := dove.x + (b.position.y - dove.y) * pendenza
			if b.position.y > dove.y + 20.0 and x_arrivo >= b.position.x and x_arrivo <= b.end.x:
				lungo = minf(lungo, b.position.y - dove.y + 4.0)
		var storto := lungo * pendenza
		# Tre strati sempre più larghi e tenui: il bordo del fascio sfuma invece di essere netto.
		for k in 3:
			var largo := 10.0 + 9.0 * k
			var poligono := Polygon2D.new()
			poligono.polygon = PackedVector2Array([Vector2(-largo * 0.5, 0), Vector2(largo * 0.5, 0),
					Vector2(storto + largo * 1.4, lungo), Vector2(storto - largo * 1.4, lungo)])
			var a := 0.26 - 0.08 * k   # la penombra della stanza (CanvasModulate) li smorza molto
			var luce := Color(0.55, 0.66, 0.95)
			poligono.vertex_colors = PackedColorArray([Color(luce, a), Color(luce, a), Color(luce, 0.0), Color(luce, 0.0)])
			poligono.material = Effetti.materiale_luminoso()
			poligono.light_mask = 0
			fascio.add_child(poligono)
		var polvere := CPUParticles2D.new()
		polvere.position = Vector2(storto * 0.45, lungo * 0.45)
		polvere.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		polvere.emission_rect_extents = Vector2(12.0, lungo * 0.4)
		polvere.amount = Effetti.quantita(10)
		polvere.lifetime = 5.0
		polvere.preprocess = 5.0
		polvere.direction = Vector2(0.3, 1.0)
		polvere.spread = 40.0
		polvere.initial_velocity_min = 2.0
		polvere.initial_velocity_max = 6.0
		polvere.gravity = Vector2(0.0, 1.0)
		polvere.color = Color(0.8, 0.86, 1.0, 0.55)
		polvere.color_ramp = respiro
		polvere.material = Effetti.materiale_luminoso()
		polvere.light_mask = 0
		fascio.add_child(Effetti.su_scheda_video(polvere))
		add_child(fascio)
		raggi.append(fascio)


func _primo_piano() -> void:
	# Sagome scure vicinissime, che scorrono più in fretta del resto: danno profondità.
	var strato := Parallax2D.new()
	strato.scroll_scale = Vector2(1.35, 1.0)
	strato.z_index = 60
	strato.name = "PrimoPiano"
	add_child(strato)
	# Stanno solo ai margini (edera che pende in alto, rocce in basso): non coprono mai l'azione.
	# Forme irregolari: dalla 0.1.41 "pilastro" e "stendardo" erano una colonna dritta e un drappo col braccio di legno,
	# e in controluce diventavano rettangoli neri pieni sul bordo dello schermo (issue #7).
	var e := estensione()
	# Nel rifugio niente edera che pende in primo piano (revisione 62c): sotto il soffitto di casa, con la telecamera che
	# mostra i due piani, se ne vedeva solo la punta, una macchia nera piena in alto.
	for i in (0 if nel_rifugio() else ceili(e.size.x / 560.0)):
		var edera := _sagoma(["rampicante", "rampicante_corto"][i % 2], Vector2(e.position.x + 300.0 + i * 560.0, e.position.y + 30.0), 2.0, strato)
		edera.flip_h = i % 2 == 1
	if not livello.is_empty():
		var k := 0
		for st: Dictionary in livello["stanze"]:   # una roccia sul bordo basso di ogni stanza
			var r: Rect2 = st["rett"]
			_sagome_sopra.append(_roccia_sagoma(Vector2(r.position.x + r.size.x * (0.2 + 0.6 * float(k % 2)), r.end.y + Livello.MURO), GRANDEZZE_SAGOME[k % 3], k, strato))
			if k % 2 == 1:   # riga 48: un tentacolo ogni due stanze, dalla parte opposta alla roccia
				_sagome_sopra.append(_tentacolo_sagoma(Vector2(r.position.x + r.size.x * 0.25, r.end.y + Livello.MURO + 6.0), 1.0, k, strato))
			k += 1
		return
	# Le sagome in basso della stanza cadono in mezzo al sotterraneo: quando la telecamera scende
	# spariscono e compaiono quelle in fondo al sotterraneo.
	var i := 0
	for x: float in [140.0, 640.0, 1180.0, 1600.0, 2150.0, 2700.0, 3250.0, 3800.0]:
		_sagome_sopra.append(_roccia_sagoma(Vector2(x, FONDO), GRANDEZZE_SAGOME[i % 3], i, strato))
		i += 1
	for x: float in [900.0, 2450.0, 3520.0]:   # riga 48: tentacoli che salgono dalle rocce, fra un cumulo e l'altro
		_sagome_sopra.append(_tentacolo_sagoma(Vector2(x, FONDO + 6.0), 1.0 + 0.2 * float(i % 3), i, strato))
		i += 1
	for x: float in [140.0, 760.0, 1380.0]:
		var sagoma := _roccia_sagoma(Vector2(x, FONDO_SOTTO), GRANDEZZE_SAGOME[i % 3], i, strato)
		sagoma.modulate.a = 0.0
		sagoma.visible = false
		_sagome_sotto.append(sagoma)
		i += 1


func _roccia_sagoma(base: Vector2, grandezza: float, seme: int, strato: Node) -> Polygon2D:
	# Cumulo di rocce frastagliato disegnato a punti (sempre irregolare: niente cime piatte né spigoli dritti).
	var caso := RandomNumberGenerator.new()
	caso.seed = 7919 * (seme + 1)
	var largo := 150.0 * grandezza
	var alto := 30.0 * grandezza
	var punti := PackedVector2Array([Vector2(-largo * 0.5, 60.0)])
	# Più punti e tacche alternate (revisione 0.1.56: con 11 punti da lontano era un triangolo liscio).
	var passi := 26
	for k in passi + 1:
		var t := float(k) / passi
		var picco := sin(t * PI) * (0.5 + 0.5 * caso.randf())   # più alto al centro, a sbalzi
		if k % 2 == 1:
			picco *= caso.randf_range(0.55, 0.85)   # fessura fra due massi
		var x := -largo * 0.5 + largo * t + caso.randf_range(-2.5, 2.5) * grandezza
		punti.append(Vector2(x, -alto * picco))
	punti.append(Vector2(largo * 0.5, 60.0))
	var roccia := Polygon2D.new()
	roccia.polygon = punti
	roccia.position = base
	roccia.color = Color(0.03, 0.03, 0.05, ALFA_SAGOME)
	roccia.material = Effetti.materiale_piatto()
	roccia.add_to_group(GRUPPO_SAGOME)
	strato.add_child(roccia)
	return roccia


func _tentacolo_sagoma(base: Vector2, grandezza: float, seme: int, strato: Node) -> Polygon2D:
	# Riga 48: un tentacolo scuro che sale dal bordo basso e si piega, stretto verso la punta, con le ventose a tacche.
	# Sta nel primo piano come le rocce: non copre l'azione (alto al massimo 110 px, sul bordo).
	var caso := RandomNumberGenerator.new()
	caso.seed = 104729 * (seme + 3)
	var alto := 42.0 * grandezza   # revisione: a 95 px (e a 58) copriva torce, forzieri e i tasti a schermo
	var piega := caso.randf_range(0.6, 1.1) * (1.0 if caso.randf() < 0.5 else -1.0)
	var sinistra := PackedVector2Array()
	var destra := PackedVector2Array()
	var passi := 22
	for k in passi + 1:
		var t := float(k) / passi
		var centro := Vector2(sin(t * PI * 0.9) * 18.0 * piega * grandezza + t * t * 14.0 * piega, -alto * t)
		var largo := lerpf(11.0, 1.0, pow(t, 0.8)) * grandezza
		var tacca := 0.75 if k % 3 == 1 and t < 0.85 else 1.0   # ventose: il bordo interno a tacche
		sinistra.append(centro + Vector2(-largo * tacca, 0))
		destra.append(centro + Vector2(largo, 0))
	destra.reverse()
	var punti := PackedVector2Array([Vector2(-17.0 * grandezza, 60.0)])
	punti.append_array(sinistra)
	punti.append_array(destra)
	punti.append(Vector2(17.0 * grandezza, 60.0))
	var tentacolo := Polygon2D.new()
	tentacolo.polygon = punti
	tentacolo.position = base
	tentacolo.color = Color(0.05, 0.04, 0.06, 0.88)   # non nero pieno: si legge come carne nel buio
	tentacolo.material = Effetti.materiale_piatto()
	tentacolo.add_to_group(GRUPPO_SAGOME)
	tentacolo.add_to_group("tentacoli_sagoma")
	var filo := Line2D.new()   # un filo di luce fredda sul dorso, come la luce di taglio delle figure
	var dorso := PackedVector2Array()
	for k in range(destra.size() - 1, 2, -1):
		dorso.append(destra[k] + Vector2(-0.6, 0))
	filo.points = dorso
	filo.width = 1.2
	filo.default_color = Color(0.32, 0.26, 0.34, 0.55)
	filo.material = Effetti.materiale_piatto()
	tentacolo.add_child(filo)
	strato.add_child(tentacolo)
	return tentacolo


func _sagoma(foglio: String, dove: Vector2, grandezza: float, strato: Node, girata: bool = false) -> SpriteAnimato:
	var sagoma := _sprite(foglio, dove, 0, 0, strato)
	sagoma.material = Effetti.materiale_piatto()
	sagoma.modulate = Color(0.03, 0.03, 0.05, ALFA_SAGOME)
	sagoma.scale = sagoma.scala_base * grandezza
	sagoma.flip_h = girata
	sagoma.add_to_group(GRUPPO_SAGOME)
	return sagoma


func tensione_musicale() -> int:
	# Quanta tensione deve avere la musica: 2 = un nemico ti sta addosso, 1 = nemici svegli nei paraggi, 0 = quiete.
	if not is_instance_valid(giocatore) or giocatore.stato == Giocatore.Stato.MORTO:
		return 0
	var presenza := false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var e := n as Nemico
		if e == null or e.in_tregua or e.stato in [Nemico.Stato.DORME, Nemico.Stato.MORTO]:
			continue
		var d := e.global_position.distance_to(giocatore.global_position)
		if d < 300.0 and e.stato in [Nemico.Stato.INSEGUE, Nemico.Stato.ATTACCO, Nemico.Stato.LANCIA, Nemico.Stato.COLPITO]:
			_t_ultima_lotta = _tempo
		elif d < 460.0:
			presenza = true
	if _tempo - _t_ultima_lotta < 3.0:
		return 2
	return 1 if presenza else 0


func _sagome_per_zona(sotto: bool) -> void:
	Suoni.imposta_zona(sotto)
	# Riga 48 (revisione): la pioggia del meteo non arriva sotto terra né nell'acqua del sotterraneo.
	if is_instance_valid(giocatore) and giocatore.camera != null:
		var pioggia := giocatore.camera.get_node_or_null("Pioggia") as GPUParticles2D
		if pioggia != null:
			pioggia.emitting = not sotto
	for gruppo: Array in [[_sagome_sopra, not sotto], [_sagome_sotto, sotto]]:
		for sagoma: CanvasItem in gruppo[0]:
			var mostra: bool = gruppo[1]
			if mostra:
				sagoma.visible = true
			var tw := sagoma.create_tween()
			tw.tween_property(sagoma, "modulate:a", ALFA_SAGOME if mostra else 0.0, 0.35)
			if not mostra:
				tw.tween_callback(sagoma.hide)


func _sprite(nome: String, dove: Vector2, maschera: int, z: int, genitore: Node = self) -> SpriteAnimato:
	var s := SpriteAnimato.new()
	s.carica(nome)
	s.position = dove
	s.light_mask = maschera
	s.z_index = z
	s.set_process(false)
	if nome == "muro_crepe":
		s.flip_h = int(dove.x / RIQUADRO + dove.y / RIQUADRO) % 2 == 1   # revisione 0.1.56: la stessa crepa in due posti
	if maschera == Effetti.L_SFONDO:
		s.add_to_group(MURO_FONDO)   # ombre corte di muri e pilastri (materiale in _applica_profilo)
	genitore.add_child(s)
	return s


# ------------------------------------------------------------------ qualità

func _applica_profilo() -> void:
	var profilo: Dictionary = Dispositivo.profilo
	var doppie: bool = profilo.get("luci_doppie", true)
	for t: Dictionary in _torce:
		var muro: PointLight2D = t["muro"]
		var davanti: PointLight2D = t["davanti"]
		muro.range_item_cull_mask = Effetti.L_SFONDO if doppie else (Effetti.L_SFONDO | Effetti.L_DAVANTI)
		davanti.visible = doppie
	# Ombre corte di muri e pilastri (le ombre del motore facevano coni neri). Senza, niente materiale:
	# così il motore non calcola nemmeno il campo di distanze (SDF), che costa anche quando non si usa.
	Effetti.applica_ombre_muri(profilo)
	var materiale: ShaderMaterial = Effetti.materiale_muro() if int(profilo.get("luci_con_ombra", 0)) > 0 else null
	for n: Node in get_tree().get_nodes_in_group(MURO_FONDO):
		if is_ancestor_of(n):   # la stanza vecchia può essere ancora nell'albero
			(n as CanvasItem).material = materiale
	# Luci d'atmosfera aggiunte nella 0.1.49 (pozzi, vasca): con la luce di riempimento, spente in "bassa" (issue #9).
	for l: Node in get_tree().get_nodes_in_group(LUCI_ATMOSFERA):
		if is_ancestor_of(l):
			(l as PointLight2D).visible = doppie
	for velo: ColorRect in _nebbie:
		velo.visible = profilo.get("nebbia", true)
	for fascio: Node2D in raggi:
		fascio.visible = profilo.get("raggi", true)
	for a: Node in get_tree().get_nodes_in_group("acque"):
		if is_ancestor_of(a):
			a.call("imposta_riflessi", bool(profilo.get("riflessi", true)))
	var primo := get_node_or_null("PrimoPiano") as CanvasItem
	if primo != null:
		primo.visible = profilo.get("primo_piano", true)
	# Cambiare amount fa ripartire le particelle: solo quando cambia davvero (lo si richiama a ogni stanza costruita).
	if _pulviscolo != null and _pulviscolo.amount != Effetti.quantita(PULVISCOLO):
		_pulviscolo.amount = Effetti.quantita(PULVISCOLO)
	if _cenere != null and _cenere.amount != Effetti.quantita(CENERE):
		_cenere.amount = Effetti.quantita(CENERE)
	_aggiorna_luci()


func _aggiorna_luci() -> void:
	# Accende solo le torce vicine alla vista (le ombre dei muri le fa il materiale del muro, vedi Effetti.materiale_muro).
	var telecamera := get_viewport().get_camera_2d()
	if telecamera == null:
		return
	var centro := telecamera.get_screen_center_position()
	var mezza := get_viewport_rect().size * 0.5 + Vector2(200.0, 200.0)
	for t: Dictionary in _torce:
		var d := ((t["nodo"] as Node2D).position - centro).abs()
		var accesa := d.x < mezza.x and d.y < mezza.y and float(t.get("spenta", 0.0)) <= 0.0
		(t["muro"] as PointLight2D).enabled = accesa
		(t["davanti"] as PointLight2D).enabled = accesa


const TORCIA_SPENTA := 25.0   # secondi prima che una torcia spenta si riaccenda da sola (riga 15)
const LUCE_TORCIA := 200.0    # entro questa distanza da una torcia accesa si è "alla luce"


func spegni_torce_vicino(punto: Vector2, raggio: float) -> int:
	# Riga 15: un colpo o un tiro sulla fiamma spegne la torcia; al buio i nemici vedono meno (Nemico._vista_efficace).
	var spente := 0
	for t: Dictionary in _torce:
		if float(t.get("spenta", 0.0)) > 0.0 or not t.has("dove"):
			continue
		if (t["dove"] as Vector2).distance_to(punto) <= raggio:
			_accendi_torcia(t, false)
			spente += 1
	if spente > 0:
		Rapporto.conta("torce_spente")
	return spente


func _accendi_torcia(t: Dictionary, si: bool) -> void:
	t["spenta"] = 0.0 if si else TORCIA_SPENTA
	for pezzo: Node in t.get("fuoco", []):
		if pezzo is CPUParticles2D or pezzo is GPUParticles2D:
			pezzo.set("emitting", si)
		elif pezzo is CanvasItem:
			(pezzo as CanvasItem).visible = si
	if not si:
		(t["muro"] as PointLight2D).enabled = false
		(t["davanti"] as PointLight2D).enabled = false
		Effetti.scoppio(self, t["dove"], Color(0.35, 0.33, 0.36, 0.8), 10, 30.0, 1.2, -40.0, false, 1.2, Vector2.UP, 30.0)   # fumo
		Suoni.suona("tiro_vuoto", t["dove"], -6.0, 0.7)


var eventi: Array = []   # riga 20: eventi di livello (Evento)


func aggiungi_finto(tipo_finto: String, r: Rect2, foglio: String = "scheletro") -> Finto:
	# Riga 21: una cosa finta (piattaforma o muro: r = dove si disegna; figura: r.position = piedi, r.size.x < 0 = girata).
	var f := Finto.new()
	f.tipo = tipo_finto
	f.rett = r
	f.foglio = foglio
	add_child(f)
	return f


func aggiungi_veggente(dove: Vector2) -> Veggente:
	var v := Veggente.new()
	v.position = dove
	add_child(v)
	return v


func rivela_finti(secondi: float) -> int:
	# Per qualche secondo ciò che è finto si vede per quello che è (pietra veggente, Sasso di Morgana).
	var quanti := 0
	for f: Node in get_tree().get_nodes_in_group("finti"):
		if is_ancestor_of(f):
			(f as Finto).rivela(secondi)
			quanti += 1
	return quanti


func aggiungi_altare(dove: Vector2) -> Altare:
	var a := Altare.new()
	a.position = dove
	add_child(a)
	return a


func aggiungi_arena(d: Dictionary) -> Arena:
	# Riga 22: un'arena che si chiude con le sue ondate (vedi Arena).
	var a := Arena.new()
	a.dati = d
	add_child(a)
	return a


func aggiungi_evento(d: Dictionary) -> Evento:
	var e := Evento.new()
	e.dati = d
	add_child(e)
	eventi.append(e)
	return e


func illuminato(punto: Vector2) -> bool:
	for e: Evento in eventi:
		if is_instance_valid(e) and e.illumina(punto):
			return true   # dentro il fascio del faro
	for t: Dictionary in _torce:
		if float(t.get("spenta", 0.0)) <= 0.0 and t.has("dove") and (t["dove"] as Vector2).distance_to(punto) < LUCE_TORCIA:
			return true
	return false


func riscalda_luci(durata: float) -> void:
	# All'avvio, dietro il velo nero: tutte le luci accese (anche con le ombre dei muri), così il dispositivo
	# prepara subito ciò che servirà, invece di farlo quando una torcia entra in vista.
	_t_luci = durata
	for t: Dictionary in _torce:
		for chiave in ["muro", "davanti"]:
			(t[chiave] as PointLight2D).enabled = true


func torce_con_ombra() -> int:
	# Torce accese che fanno ombre (corte) su muri e pilastri: 0 se le ombre dei muri sono spente.
	if float(Effetti.materiale_muro().get_shader_parameter("lunghezza")) <= 0.0:
		return 0
	var n := 0
	for t: Dictionary in _torce:
		if (t["muro"] as PointLight2D).enabled:
			n += 1
	return n


# ------------------------------------------------------------------ uscita (riga 36)
