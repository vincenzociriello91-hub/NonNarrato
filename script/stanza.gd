class_name Stanza
extends Node2D
# La stanza di prova, in due parti.
#  - La cripta: più piani, torce che fanno ombra, oggetti da rompere e da spingere, due tipi di nemico
#    e un cunicolo in cui si passa solo rotolando.
#  - La galleria, oltre la terrazza: trappole (spuntoni a tempo, sega a pendolo, balestra con piastra),
#    una torre con un montacarichi e lastre che crollano, una sala con l'enigma della cassa sulla piastra,
#    un salone con l'enigma dei bracieri, forzieri, una grata che si apre con una leva, e i nemici nuovi
#    (pipistrelli, saltatore, bestione, arciere).
#  - Il sotterraneo (sotto la cripta): dietro il muro crepato del ripiano c'è una stanzetta segreta con
#    un pozzo che scende; sotto, una camera con assi di legno da rompere (sotto c'è una fossa e un
#    cunicolo da fare rotolando fino a uno stanzino con un forziere), un ripiano di legno, una vasca
#    allagata da passare sott'acqua sotto un arco di roccia, e una parete da scalare che riporta su
#    nell'alcova attraverso una botola.
# Tutto è costruito da codice, così ogni misura sta in un posto solo.

const LARGHEZZA := 2880
const CRIPTA := 1344               # la cripta finisce qui, poi comincia la galleria
const PAVIMENTO := 480
const FONDO := 528
const CIELO := -288                # quota più alta che la telecamera può mostrare
const RIQUADRO := 96
const INIZIO := Vector2(250, 480)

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
const SIGLE := {
	"m": "muro", "c": "muro_crepe", "a": "muro_arco", "g": "muro_grata",
	"r": "muro_rotto", "k": "muro_cancello", "p": "muro_porta", "o": "muro_colonna", "v": "muro_varco", "w": "muro_varco2",
}
# Piattaforme attraversabili dal basso: x, y, larghezza.
const PIATTAFORME := [[300, 412, 96], [430, 344, 96], [580, 290, 192], [840, 356, 96], [980, 432, 96]]
const TORCE := [
	Vector2(268, 420), Vector2(560, 250), Vector2(884, 420), Vector2(1180, 330),
	Vector2(1420, 350), Vector2(1700, 410), Vector2(1960, 360), Vector2(2160, 300), Vector2(2420, 420),
	Vector2(2560, 300), Vector2(2752, 420), Vector2(2394, 70), Vector2(2712, 80), Vector2(2604, -84),
	Vector2(290, 990), Vector2(1150, 990), Vector2(116, 650), Vector2(560, 990),
	Vector2(2120, 100),   # il bordo del forziere della torre era al buio (revisione 0.1.49)
	Vector2(1880, 60),    # metà sinistra della cima della torre al buio (revisione 0.1.49)
	Vector2(668, 985),    # sopra la vasca era tutto buio (revisione 0.1.49; 0.1.56: a 38 px dalla torcia di 560)
]
# Arredi (0.1.41): [foglio, piedi, maschera della luce, z]. Solo aspetto: nessun corpo, il bot non li vede.
const ARREDI := [
	["ossa", Vector2(520, 480), Effetti.L_DAVANTI, -22], ["sarcofago", Vector2(640, 480), Effetti.L_DAVANTI, -24],
	["piedistallo", Vector2(1262, 1040), Effetti.L_DAVANTI, -25], ["statua", Vector2(1262, 1028), Effetti.L_DAVANTI, -24], ["libri", Vector2(284, 480), Effetti.L_DAVANTI, -22],
	["gabbia", Vector2(810, 250), Effetti.L_DAVANTI, -30], ["lampadario", Vector2(480, 210), Effetti.L_DAVANTI, -30],
	["rampicante", Vector2(470, 420), Effetti.L_DAVANTI, -44], ["rampicante_corto", Vector2(700, 380), Effetti.L_DAVANTI, -44],
	["catena", Vector2(1620, 480), Effetti.L_DAVANTI, -22], ["piedistallo", Vector2(1945, 480), Effetti.L_DAVANTI, -25], ["statua", Vector2(1945, 468), Effetti.L_DAVANTI, -24],
	["rampicante", Vector2(2050, 380), Effetti.L_DAVANTI, -44], ["libreria", Vector2(2620, 120), Effetti.L_DAVANTI, -24],
	["libri_fila", Vector2(2800, 120), Effetti.L_DAVANTI, -22], ["gabbia", Vector2(2210, 60), Effetti.L_DAVANTI, -30],
	["monete_mucchio", Vector2(2712, 480), Effetti.L_DAVANTI, -22], ["monete", Vector2(2856, 480), Effetti.L_DAVANTI, -22],
	["rocce", Vector2(470, 1040), Effetti.L_DAVANTI, -22], ["ossa_mucchio", Vector2(380, 1120), Effetti.L_DAVANTI, -22],
	["sarcofago", Vector2(1170, 1040), Effetti.L_DAVANTI, -24], ["rocce", Vector2(100, 1040), Effetti.L_DAVANTI, -22],
	["rampicante_corto", Vector2(1030, 700), Effetti.L_DAVANTI, -44],
	# Sotterraneo meno vuoto (revisione 0.1.48): ossa sulla lastra sopra lo stanzino, una catena caduta prima della vasca,
	# monete accanto al sarcofago della camera est.
	["ossa", Vector2(262, 1040), Effetti.L_DAVANTI, -22], ["catena", Vector2(528, 1040), Effetti.L_DAVANTI, -22],
	["monete", Vector2(1100, 1040), Effetti.L_DAVANTI, -22],
	# Gabbia appesa sopra l'acqua (revisione 0.1.56: due catene finivano nel vuoto).
	["gabbia", Vector2(1050, 990), Effetti.L_DAVANTI, -30],
]
# Galleria: piattaforme attraversabili (x, y, larghezza) e lastre che crollano (nome, x sinistra, y).
const PIATTAFORME_GALLERIA := [[2016, 312, 64]]
const FRAGILI := [["crollo1", 1920, 248], ["crollo2", 2024, 184]]
const POSTI_BRACIERI := [2480, 2570, 2660]
const COLORE_FIAMMA := Color(1.0, 0.62, 0.32)
const RAGGIO_TORCIA := 250.0
const FIAMMA_TORCIA := 14.0   # altezza della fiamma sopra il piede della torcia (0.1.45: torcia in scala, alta 13 px)
const ENERGIA_TORCIA := 2.3
const PULVISCOLO := 170
const CENERE := 70               # fiocchi di cenere che cadono (riga 12b)
# Sotterraneo (0.1.18): da y 600 (sotto il pavimento) a 1300, da x 0 a 1344.
const SOTTO := 600
const PAVIMENTO_SOTTO := 1040
const FONDO_SOTTO := 1300
const LARGHEZZA_SOTTO := 1344
# Pareti ruvide su cui arrampicarsi: zona in cui deve stare il centro del corpo, lato della parete
# (1 = a destra di chi si arrampica, -1 = a sinistra).
const SCALABILI := [
	{"nome": "pozzo_ovest", "rett": Rect2(84, 470, 16, 570), "lato": -1},
	{"nome": "pozzo_est", "rett": Rect2(132, 470, 16, 520), "lato": 1},
	{"nome": "pilastro_uscita", "rett": Rect2(1236, 470, 16, 490), "lato": -1},
]
# Mensole a metà parete (si attraversano salendo, ci si posa sopra lasciando la parete): per riprendere fiato.
const MENSOLE := [Rect2(126, 760, 22, 10), Rect2(84, 700, 22, 10), Rect2(1236, 760, 26, 10)]
# "immersione": [x da, x a, quota dei piedi] = tratto sotto l'arco di roccia, da fare con i piedi sotto quella quota.
const ACQUE := [{"nome": "vasca", "rett": Rect2(560, 1056, 520, 184), "superficie": 1056.0, "immersione": [688.0, 992.0, 1168.0]}]
const MURO_SOTTO: Array[String] = [
	"mmcvmomgmmomcm",
	"cmmgmommmomgmm",
	"mmmmomammomkmc",
	"mgmmomcmmommmm",
	"mmcmomgmcommmm",
	"cmmmommmmomgmm",
	"mmgmomcmmommcm",
	"mmmcommmmommmm",
]

var giocatore: Giocatore
var meccanismi := {}               # nome -> porta, leva, piastra, forziere, lastra fragile, enigma
# Campo largo della telecamera da regista (Regia): le parti alte e ampie della galleria, dove conviene vedere
# di più. La torre (lastre che crollano, montacarichi, forziere in cima) e il salone (balconata con arciere e
# bestione, mago in alto, bracieri e nicchia segreta) sono alti 770 px: a zoom 1 se ne vede un terzo. La cripta
# e il corridoio della galleria (alti solo 480 e stretti) restano a zoom normale.
const GRANDEZZE_SAGOME := [1.0, 1.3, 0.85]   # rocce in primo piano sul bordo basso, di grandezze diverse
# Un punto per ogni zona della mappa: foto del controllo da giocatore (strumenti/foto_zone.gd) e prova dello schermo.
const ZONE_FOTO := [
	["cripta_ingresso", Vector2(250, 480)], ["cripta_sala", Vector2(560, 480)], ["cripta_mensole", Vector2(186, 392)],
	["cripta_terrazza", Vector2(1130, 384)], ["cripta_balconata", Vector2(640, 289)], ["alcova", Vector2(1260, 480)],
	["galleria", Vector2(1450, 480)], ["galleria_trappole", Vector2(1760, 480)], ["torre", Vector2(2050, 312)],
	["torre_cima", Vector2(2160, 136)], ["salone", Vector2(2440, 480)], ["salone_balconata", Vector2(2520, 120)],
	["salone_tesoro", Vector2(2760, 480)], ["sotterraneo_pozzo", Vector2(116, 1040)], ["sotterraneo_sala", Vector2(400, 1040)],
	["sotterraneo_acqua", Vector2(620, 1040)], ["sott_acqua", Vector2(820, 1150)], ["sotterraneo_est", Vector2(1200, 1040)],
]
# Scala unica (issue #3, 0.1.45): 25 pixel di gioco per metro; un umano (protagonista, nemici umani) è alto circa
# 1,8 m = 45 px. Ogni foglio ha un'altezza ammessa in metri (la prova la controlla): una cosa nuova = una riga qui.
const PIXEL_PER_METRO := 25.0
const MISURE_VERE := {
	"mago": [1.6, 2.0], "arciere": [1.6, 2.0], "bestione": [2.1, 2.6], "scheletro": [1.3, 2.0], "saltatore": [0.8, 1.6],
	"penitenza": [2.0, 2.6], "velata": [1.5, 2.4], "corvo": [0.15, 0.6], "mimic": [0.7, 1.1], "pipistrello": [0.4, 1.0], "granchio": [0.6, 1.1], "gigante": [2.6, 3.6], "arpia": [0.9, 1.8], "pesce_abissale": [0.7, 1.3], "medusa": [0.8, 1.6], "tentacolo": [1.8, 3.2], "collo_idra": [1.8, 3.4], "corpo_idra": [0.9, 2.2], "forziere": [0.7, 1.1], "forziere_oro": [0.7, 1.1],
	"cassa": [1.1, 1.6], "barile": [0.9, 1.3], "barile_grande": [1.3, 1.8], "braciere": [1.2, 1.7], "libreria": [1.9, 2.6],
	"torcia": [0.4, 0.8], "candele": [0.5, 1.0], "statua": [2.0, 3.5], "piedistallo": [0.3, 0.8], "sarcofago": [0.8, 1.5], "leva": [0.8, 1.8],
	"tavoletta": [0.8, 1.5], "libri": [0.2, 0.6], "pozione_salute": [0.25, 0.5], "pilastro": [3.5, 4.5],
	"grata_bassa": [2.2, 3.0], "stendardo": [1.8, 2.6], "ossa": [0.2, 0.6], "rocce": [0.4, 1.0], "maceria": [0.2, 0.7],
	"munizioni_frecce": [0.5, 0.9], "munizioni_dardi": [0.3, 0.55],   # riga 50: faretra e fascio di dardi a misura vera
	# Riga 62c: gli arredi del rifugio (Quaternius, Fantasy Props MegaKit).
	"tavolo_crescita": [0.6, 1.1], "banco_mercante": [2.0, 2.8], "letto": [0.6, 1.3], "letto_disfatto": [0.6, 1.3],
	"panca": [0.3, 0.6], "sgabello": [0.4, 0.8], "incudine": [0.4, 0.7], "leggio_libro": [1.2, 1.6], "barile_mele": [0.8, 1.1],
	"mensola_bottiglie": [0.5, 0.8], "candela_alta": [1.1, 1.5], "focolare": [0.3, 0.8],
}
const GRUPPO_SAGOME := "sagome_primo_piano"
const ALFA_SAGOME := 0.94
const ZONE_LARGHE := [Rect2(1900, CIELO, 440, PAVIMENTO - CIELO + 24), Rect2(2340, CIELO, 540, PAVIMENTO - CIELO + 24)]
const ONDATE := 4                  # in ogni sogno i caduti si rialzano tre volte, ogni volta più esperti
const ATTESA_ONDATA := 4.0
var ondata := 1
var sogno_completato := false
var _sagome_sopra: Array = []      # sagome in primo piano della stanza e del sotterraneo (vedi _primo_piano)
var _sagome_sotto: Array = []
var _posti: Array = []             # i posti dei nemici: {tipo, dove, dorme, verso, id}
var _t_ondata := -1.0              # conto alla rovescia verso la prossima ondata (-1 = nessuno)
var _t_controllo_ondata := 0.0
var ondate_attive := true          # il bot le ferma mentre prova enigmi e meccanismi

var _mondo: StaticBody2D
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
var _t_tensione := 0.0
var _t_ultima_lotta := -99.0       # la musica di lotta resta qualche secondo dopo l'ultimo nemico vicino
var tensione_automatica := true    # le prove la fermano per comandare la musica a mano
var sotto_terra := false           # la telecamera mostra il sotterraneo
# Livello costruito dai dati (fase 14.1, Livello.costruisci): se è vuoto la stanza è quella di prova scritta qui.
var livello: Dictionary = {}
var _stanza_vista: Dictionary = {}    # la stanza del livello che la telecamera mostra adesso
var _pezzi: Array = []                # fase 14.2: per stanza del livello il suo pezzo costruito (null = non ancora)
var _nemici_stanza: Array = []        # per stanza: i suoi nemici (fermi e nascosti quando la stanza è lontana)
var _stanza_pezzi := 0                # la stanza attorno a cui sono accesi i pezzi
var _quote_piani := {}                # quote dei piani (lì il blocco ha la lastra di pietra)
var _tempi_stanze := {}               # nome -> [secondi, fotogrammi, peggiore]
var pezzi_costruiti := 0


func _ready() -> void:
	_lontano()
	var buio := CanvasModulate.new()
	buio.color = Color(0.27, 0.27, 0.4)
	add_child(buio)
	_mondo = StaticBody2D.new()
	_mondo.collision_layer = Effetti.S_MONDO
	_mondo.collision_mask = 0
	add_child(_mondo)
	if not livello.is_empty():
		_costruisci_livello()
		Dispositivo.profilo_cambiato.connect(_applica_profilo)
		_applica_profilo()
		return
	_muro_di_fondo()
	_solidi()
	_decorazioni()
	call_deferred("_vento")   # dopo tutti gli arredi (anche quelli della galleria e dei livelli)
	_luci()
	_oggetti()
	_galleria()
	_sotterraneo()
	_appendi_edera()
	_forzieri_a_caso()
	_nemici()
	_crea_giocatore()
	_meteo.call_deferred()   # riga 34
	_resti_e_fantasmi()
	_segreti_della_cripta()
	_atmosfera()
	_raggi()
	_primo_piano()
	_corvi()
	_topi_e_gocce()   # riga 58
	_occhi_nel_buio()
	Dispositivo.profilo_cambiato.connect(_applica_profilo)
	_applica_profilo()


func _process(delta: float) -> void:
	Sogno.avanza(delta)   # revisione 62 (01 C-09)
	_dormiente(delta)   # riga 34
	_controlla_uscita()   # riga 36
	if Engine.get_physics_frames() % 30 == 0:
		esplora_mappa()   # riga 33
	_tempo += delta
	for fascio: Node2D in raggi:
		if fascio.visible:   # nuvole che passano davanti alla luna: il raggio respira piano
			fascio.modulate.a = 0.7 + 0.3 * sin(_tempo * 0.5 + float(fascio.get_meta("fase")))
	if nel_rifugio():
		RifugioScena.anima(self, _tempo)
	_t_tensione -= delta
	if _t_tensione <= 0.0 and tensione_automatica:
		_t_tensione = 0.25
		Suoni.imposta_livello(String(livello.get("nome", "")))   # riga 14: il tono del livello
		Suoni.imposta_rifugio(nel_rifugio())   # riga 62c: il tema e l'ambiente del rifugio
		var hud_m := get_tree().get_first_node_in_group("hud")
		Suoni.imposta_boss(hud_m != null and float(hud_m.get("boss_vita")) >= 0.0)   # riga 14: la barra di un boss = musica del boss
		Suoni.imposta_tensione(tensione_musicale())
		if is_instance_valid(giocatore):
			var soglia := int((Suoni.musica_dati().get("pericolo", {}) as Dictionary).get("vita", 2))
			Suoni.imposta_pericolo(giocatore.vita <= soglia and giocatore.stato != Giocatore.Stato.MORTO)
	for t: Dictionary in _torce:
		if float(t.get("spenta", 0.0)) > 0.0:
			t["spenta"] = float(t["spenta"]) - delta
			if float(t["spenta"]) <= 0.0:
				_accendi_torcia(t, true)
			continue
		var fase: float = t["fase"]
		var tremolio := sin(_tempo * 13.0 + fase) * 0.5 + sin(_tempo * 7.3 + fase * 2.0) * 0.3 + sin(_tempo * 23.0 + fase * 3.0) * 0.2
		var energia: float = float(t["energia"]) * (0.9 + 0.1 * tremolio)
		(t["muro"] as PointLight2D).energy = energia
		(t["davanti"] as PointLight2D).energy = energia
	_t_luci -= delta
	if _t_luci <= 0.0:
		_t_luci = 0.25
		_aggiorna_luci()
		_tinta_per_zona()
	_controlla_ondate(delta)
	_zona_telecamera()
	if not _stanza_vista.is_empty():
		var t: Array = _tempi_stanze.get(_stanza_vista["nome"], [0.0, 0, 0.0])
		_tempi_stanze[_stanza_vista["nome"]] = [float(t[0]) + delta, int(t[1]) + 1, maxf(float(t[2]), delta)]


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


func _zona_telecamera() -> void:
	# Sopra: tutta la stanza fino al pavimento. Sotto (pozzi e sotterraneo): solo il sotterraneo.
	# Una piccola isteresi evita il tremolio sul bordo del pozzo.
	if not is_instance_valid(giocatore):
		return
	if not livello.is_empty():
		_telecamera_del_livello()
		return
	var y := giocatore.global_position.y
	var sotto := sotto_terra
	if not sotto_terra and y > float(PAVIMENTO) + 20.0 and giocatore.global_position.x < LARGHEZZA_SOTTO:
		sotto = true
	elif sotto_terra and y <= float(PAVIMENTO) + 10.0:
		sotto = false
	if sotto == sotto_terra:
		return
	sotto_terra = sotto
	_sagome_per_zona(sotto)
	giocatore.camera.limit_smoothed = true
	if sotto:
		giocatore.limiti(Rect2i(0, 400, LARGHEZZA_SOTTO, FONDO_SOTTO - 400), false)
		Rapporto.conta("discese_nel_sotterraneo")
	else:
		giocatore.limiti(Rect2i(0, CIELO, LARGHEZZA, FONDO - CIELO), false)


func _telecamera_del_livello() -> void:
	# Una stanza alla volta (fase 14.1): i limiti sono quelli della stanza dove sta chi gioca, muri compresi.
	# Si cambia stanza solo quando il centro del corpo è passato oltre il varco (niente avanti e indietro sul confine).
	var centro := giocatore.global_position + Vector2(0, -20)
	if not _stanza_vista.is_empty() and (_stanza_vista["rett"] as Rect2).grow_individual(12.0, 400.0, Livello.MURO + 12.0, 400.0).has_point(centro):
		return
	var st := Livello.stanza_di(livello, centro)
	if st.is_empty() or st == _stanza_vista:
		return
	var prima := _stanza_vista.is_empty()
	_stanza_vista = st
	_aggiorna_pezzi(st)
	giocatore.camera.limit_smoothed = true
	var vista := (st["rett"] as Rect2).grow(Livello.MURO)
	if nel_rifugio():   # revisione 62c: i due piani interi, non un quarto di schermo di fondamenta sotto il pavimento
		vista.end.y = (st["rett"] as Rect2).end.y - 10.0
	giocatore.limiti(Rect2i(vista), prima)
	Rapporto.conta("stanze_attraversate")


func zone_foto() -> Array:
	# Un punto per ogni zona da fotografare: le zone della stanza di prova, o una per stanza del livello.
	if livello.is_empty():
		return ZONE_FOTO
	var zone: Array = []
	for st: Dictionary in livello["stanze"]:
		zone.append([st["nome"], st["punto"]])
	return zone


func superfici_qui() -> Array:
	return superfici() if livello.is_empty() else livello["superfici"]


func passaggi_qui() -> Array:
	return passaggi_speciali() if livello.is_empty() else []


func estensione() -> Rect2:
	# Tutto ciò che la telecamera può mostrare.
	return Rect2(0, CIELO, LARGHEZZA, FONDO - CIELO) if livello.is_empty() else livello["limiti"]


func _costruisci_livello() -> void:
	# Le stanze scelte dal costruttore, con gli stessi pezzi della stanza di prova (fase 14.1). Fase 14.2: ogni stanza
	# è un pezzo che si costruisce quando chi gioca ci arriva vicino; quelle lontane restano nascoste e i loro nemici
	# fermi. I nemici e i forzieri si creano subito (servono alle ondate e al bot), ma dormono finché la stanza è lontana.
	var n: int = livello["stanze"].size()
	_pezzi = []
	_pezzi.resize(n)
	_nemici_stanza = []
	for st: Dictionary in livello["stanze"]:
		_nemici_stanza.append([])
	for sup: Dictionary in livello["superfici"]:
		if not sup["passante"]:
			_quote_piani[roundi(float(sup["y"]))] = true
	var da_mettere := {}
	for tipo: String in Nemico.TIPI:
		da_mettere[tipo] = Memoria.nemesi_per(tipo)
	var caso_forzieri := RandomNumberGenerator.new()
	caso_forzieri.seed = int(Memoria.sogni) * 104729 + int(livello.get("seme", 0))
	for i in n:
		var st: Dictionary = livello["stanze"][i]
		for nm: Array in st["nemici"]:
			# Revisione 62 (02 C-07): id con la stanza e la posizione dentro la stanza, uguale in ogni sogno (le stanze si
			# mescolano e cambiano x): i veterani dei livelli crescono come quelli della stanza di prova.
			var locale: Vector2 = nm[1] - (st["rett"] as Rect2).position
			_nemici_stanza[i].append(_nemico(nm[0], nm[1], nm[2], -1, da_mettere,
					"%s:%s/%s@%d,%d" % [livello["nome"], st.get("nome", ""), nm[0], roundi(locale.x), roundi(locale.y)]))
		for f: Vector2 in st["forzieri"]:
			var forziere := _forziere("forziere_%d" % meccanismi.size(), f, false, true)
			forziere.mimic = caso_forzieri.randf() < Bottino.MIMIC_PROBABILITA
	_maree()
	_forze_visibili()
	for d: Dictionary in livello.get("eventi", []):
		aggiungi_evento(d)
	for fi: Dictionary in livello.get("finti", []):
		aggiungi_finto(String(fi["tipo"]), fi["rett"], String(fi.get("foglio", "scheletro")))
	for v: Vector2 in livello.get("veggenti", []):
		aggiungi_veggente(v)
	for ar: Dictionary in livello.get("arene", []):
		var arena := aggiungi_arena(ar)
		if ar.has("lapide"):
			var lapide := Segreto.new()   # riga 33: la sfida comincia leggendo la lapide
			lapide.tipo = "lapide"
			lapide.arena = arena
			lapide.position = ar["lapide"]
			add_child(lapide)
	for al: Vector2 in livello.get("altari", []):
		aggiungi_altare(al)
	if nel_rifugio():
		Rifugio.origine = (livello["stanze"][0]["rett"] as Rect2).position   # riga 62c: prima degli ospiti (la loro giornata)
	for po: Array in livello.get("postazioni", []):
		_postazione(String(po[0]), po[1])
	_metti_elementi(livello.get("elementi", []))   # controllo da capo: segreti, altari, NPC, ospiti... anche nei livelli
	for sc: Array in livello.get("scale", []):
		_scala_di_legno(sc[0], sc[1])
	for ri: Array in livello.get("ricordi", []):
		if not Crescita.ricordi.has(String(ri[0])):
			var r := Ricordo.new()   # riga 47b
			r.id = String(ri[0])
			r.position = ri[1]
			add_child(r)
	_crea_giocatore(livello["inizio"])
	if String(livello.get("nome", "")) != "rifugio":
		_meteo.call_deferred()   # controllo da capo: il meteo del sogno anche nei livelli (non nel rifugio, al coperto)
		_resti_e_fantasmi()   # controllo da capo: essenza persa e fantasmi anche nei livelli
	_atmosfera()
	_primo_piano()
	_corvi()
	_topi_e_gocce()   # riga 58
	_occhi_nel_buio()
	_aggiorna_pezzi(Livello.stanza_di(livello, livello["inizio"] + Vector2(0, -20)), true)
	if nel_rifugio():
		RifugioScena.costruisci(self, Livello.carica("rifugio")["stanze"][0])   # riga 62c: il rifugio che cambia con chi gioca


func nel_rifugio() -> bool:
	return String(livello.get("nome", "")) == "rifugio"


func stanze_vicine() -> int:
	# Quante stanze per lato restano costruite e accese attorno a quella dove si sta (legato al profilo del telefono).
	return int(Dispositivo.profilo.get("stanze_vicine", 1))


func _aggiorna_pezzi(st: Dictionary, subito: bool = false) -> void:
	# La stanza dove si sta si costruisce subito (ci si cammina sopra); le vicine un fotogramma per volta, così entrare
	# in una stanza non costa tutto insieme. Le lontane: nascoste, e i loro nemici fermi.
	var qui: int = livello["stanze"].find(st)
	if qui < 0:
		return
	_stanza_pezzi = qui
	_costruisci_pezzo(qui)
	var vicine := stanze_vicine()
	for i in _pezzi.size():
		var vicina := absi(i - qui) <= vicine
		if vicina and _pezzi[i] == null:
			if subito:
				_costruisci_pezzo(i)
			else:
				_costruisci_pezzo.call_deferred(i)
		if _pezzi[i] != null:
			(_pezzi[i] as Node2D).visible = vicina
		for e: Variant in _nemici_stanza[i]:
			# Non process_mode DISABLED: un corpo fisico così esce dallo spazio della fisica (errori "get_space() is null").
			if is_instance_valid(e):
				# Revisione 62 (03 C-05): conta dove il nemico è adesso (chi ha inseguito chi gioca non sparisce).
				var dove: int = livello["stanze"].find(Livello.stanza_di(livello, (e as Nemico).global_position))
				var acceso := absi((dove if dove >= 0 else i) - qui) <= vicine
				(e as Nemico).set_physics_process(acceso)
				(e as Nemico).set_process(acceso)
				(e as Nemico).visible = acceso


func _costruisci_pezzo(i: int) -> void:
	if not is_inside_tree() or _pezzi[i] != null:
		return
	var st: Dictionary = livello["stanze"][i]
	var inizio_figli := get_child_count()
	var inizio_solidi := _rett_solidi.size()
	_disegni = {}   # rettangoli disegnati propri della stanza: si spostano con lei
	_mondo = StaticBody2D.new()
	_mondo.collision_layer = Effetti.S_MONDO
	_mondo.collision_mask = 0
	add_child(_mondo)
	var caso := RandomNumberGenerator.new()
	caso.seed = int(livello.get("seme", 0)) + i * 7919
	for b: Rect2 in st["blocchi"]:
		_blocco(b, _quote_piani.has(roundi(b.position.y)), b.size.y > 60.0)
	# Dopo i blocchi (revisione 62c): i raggi delle finestre si fermano al primo piano di pietra sotto, e lo trovano
	# solo se i blocchi della stanza ci sono già (prima nel rifugio attraversavano il pavimento del piano di sopra).
	_muro_della_stanza(st["muro"]["rett"], caso, st["muro"].get("sigle", ""))
	for p: Array in st["piattaforme"]:
		if p.size() > 3 and p[3]:
			continue   # riga 20: la muove un evento (beccheggio)
		_piattaforma(p[0], p[1], p[2])
	for a: Array in st["arredi"]:
		_arredo(a[0], a[1])
	_luci(st["torce"])
	_appendi_edera(inizio_solidi)
	var pezzo := Node2D.new()
	pezzo.name = "Pezzo_%d" % i
	var nuovi := get_children().slice(inizio_figli)
	add_child(pezzo)
	for nodo: Node in nuovi:
		nodo.reparent(pezzo, false)
	_pezzi[i] = pezzo
	_vento(pezzo)   # riga 62c: anche drappi, edera e lampadari dei livelli (prima solo nella stanza di prova)
	pezzo.visible = absi(i - _stanza_pezzi) <= stanze_vicine()
	pezzi_costruiti += 1
	if Dispositivo.profilo_cambiato.is_connected(_applica_profilo):   # dopo la prima costruzione
		_applica_profilo()   # revisione 62 (05 C-06): torce, muri e acque della stanza nuova prendono il profilo grafico


func misure_pezzi() -> Dictionary:
	# Fotogrammi in ogni stanza del livello (per il rapporto): FPS medi e fotogramma peggiore.
	var fuori := {}
	for nome: String in _tempi_stanze:
		var t: Array = _tempi_stanze[nome]
		fuori[nome] = {"fps": snappedf(float(t[1]) / maxf(float(t[0]), 0.001), 0.1), "peggiore_ms": roundi(float(t[2]) * 1000.0),
				"secondi": snappedf(float(t[0]), 0.1)}
	return fuori


func _muro_della_stanza(r: Rect2, caso: RandomNumberGenerator, sigle: Variant = "") -> void:
	# Muro di fondo a riquadri da 96, con qualche variante (crepe, grate) scelta col seme del sogno.
	# Riga 62c: una stanza disegnata a mano (il rifugio) scrive le sigle riga per riga ("muro" nel JSON, Stanza.SIGLE):
	# la riga 0 è quella in alto, la colonna 0 è centrata sul bordo sinistro della stanza; "." = scelta col seme.
	# Niente archi e porte (senza un pavimento sotto sarebbero varchi nel vuoto) e niente colonne (un riquadro solo
	# fa un fusto che comincia e finisce a metà parete: revisione 0.1.58). Le grate mai nella fila in basso (una
	# finestra appoggiata al pavimento) e mai dietro una torcia.
	var varianti := "mmmmmmccg"
	var finestre: Array = []
	var colonne := ceili((r.size.x + 2.0 * Livello.MURO) / RIQUADRO)
	var righe := ceili((r.size.y + Livello.MURO) / RIQUADRO)
	for riga in righe:
		for c in colonne:
			var sigla := varianti[caso.randi() % varianti.length()]
			if sigle is Array and riga < (sigle as Array).size() and c < String(sigle[riga]).length() and String(sigle[riga])[c] != ".":
				sigla = String(sigle[riga])[c]
			var dove := Vector2(r.position.x - Livello.MURO + c * RIQUADRO + RIQUADRO * 0.5, r.position.y - Livello.MURO + (riga + 1) * RIQUADRO)
			if sigla == "g" and (riga >= righe - 2 or livello["torce"].any(func(t: Vector2) -> bool:
					return absf(t.x - dove.x) < RIQUADRO and t.y > dove.y - RIQUADRO - 40.0 and t.y < dove.y + 40.0)):
				sigla = "m"
			var sp := _sprite(SIGLE[sigla], dove, Effetti.L_SFONDO, -50)
			sp.modulate = Color(0.66, 0.66, 0.76)
			if sigla == "g" and sigle is Array:
				finestre.append(dove - Vector2(0, RIQUADRO * 0.62))
	if not finestre.is_empty():
		_raggi(finestre)   # riga 62c: le finestre di un muro disegnato fanno entrare la luna come nella cripta


# ------------------------------------------------------------------ ondate

func nemici_vivi() -> int:
	# Quelli del sotterraneo non contano per le ondate: si incontrano solo se lo si scopre.
	var vivi := 0
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.get_parent() == self and (n as Nemico).stato != Nemico.Stato.MORTO and not n.has_meta("sotterraneo") \
				and not n.has_meta("arena"):   # quelli delle arene hanno le loro ondate
			vivi += 1
	return vivi


func _controlla_ondate(delta: float) -> void:
	# Revisione 62 (grave 4, scelta 6): nei livelli (percorso, area segreta, rifugio, spedizioni) niente ondate: i caduti
	# restano caduti. Le ondate restano nella stanza di prova; le arene hanno le loro.
	if sogno_completato or not ondate_attive or not livello.is_empty() or not is_instance_valid(giocatore) or giocatore.stato == Giocatore.Stato.MORTO:
		return
	if _t_ondata >= 0.0:
		_t_ondata -= delta
		if _t_ondata < 0.0:
			_nuova_ondata()
		return
	_t_controllo_ondata -= delta
	if _t_controllo_ondata > 0.0:
		return
	_t_controllo_ondata = 0.5
	if nemici_vivi() > 0:
		return
	if ondata >= ONDATE and livello.is_empty() and not _penitenza_chiamata:
		_penitenza_chiamata = true
		chiama_penitenza()
		return
	if ondata >= ONDATE:
		sogno_completato = true
		Memoria.sogno_completato()
		Rapporto.conta("sogni_completati")
		Rapporto.evento("sogno_completato", {"ondate": ondata})
		get_tree().call_group("hud", "messaggio", "Il sogno si quieta. Per ora.", 4.0)
		Suoni.suona("sogno_quieto")
		return
	_t_ondata = ATTESA_ONDATA
	var nomi := ["", "Seconda", "Terza", "Ultima"]
	var curati := giocatore.cura(2)   # un respiro fra un'ondata e l'altra
	get_tree().call_group("hud", "messaggio", "%s ondata: i caduti si rialzano, e ricordano.%s" % [nomi[ondata],
			"\nIl sogno ti ridà un po' di forza." if curati > 0 else ""], 3.5)


var _penitenza_chiamata := false
const POSTO_PENITENZA := Vector2(720, 480)
const POSTO_VELATA := Vector2(1165, 384)
const POSTO_SOGLIA := Vector2(2600, 480)   # riga 40: nel salone
const POSTO_RIPOSO := Vector2(576, 480)    # riga 41: l'altare del riposo nella sala della cripta (non sotto la lapide: Afferra sceglierebbe a caso)
const CATENA_TORRE := Vector2(2216, 138)   # riga 41: in cima alla torre ovest; la catena scende lungo lo zoccolo
var scalabili_extra: Array = []            # riga 41: pareti in più (catene calate delle scorciatoie)   # riga 39: sulla terrazza, lontano da casse e forzieri
const AIUTO_VELATA := 6.0                  # secondi dopo l'arrivo del mid boss


func chiama_penitenza() -> Nemico:
	# Riga 32: il mid boss della stanza di prova, in ginocchio al centro della cripta, si alza quando arrivi.
	var n := Nemico.new()
	n.tipo = "penitenza"
	n.position = POSTO_PENITENZA
	n.add_to_group("nemici")
	add_child(n)
	n.call_deferred("_cambia", Nemico.Stato.INSEGUE)
	Effetti.scoppio(self, POSTO_PENITENZA + Vector2(0, -30), Color(1.0, 0.85, 0.55, 0.8), 30, 80.0, 1.0, -30.0)
	Suoni.suona("tamburo", POSTO_PENITENZA, 0.0, 0.6)
	var preparata := ""
	if n.contromisura != "":
		preparata = "\nConosce le tue abitudini: %s." % String(Boss.SPIEGA.get(n.contromisura, ""))
	get_tree().call_group("hud", "messaggio", "La Penitenza: una leggenda che non è mai finita.%s" % preparata, 3.5)
	Rapporto.conta("mid_boss")
	if Npc.salvata() and not Npc.tradita():
		_aiuto_della_velata(n)   # riga 39: l'NPC salvato aiuta contro il boss
	return n


func _aiuto_della_velata(boss: Nemico) -> void:
	await get_tree().create_timer(AIUTO_VELATA, false).timeout
	if not is_instance_valid(boss) or boss.stato == Nemico.Stato.MORTO:
		return
	boss.apri_guardia(2.5)
	Effetti.scoppio(self, boss.centro(), Npc.COLORE, 24, 90.0, 0.8, -30.0)
	get_tree().call_group("hud", "messaggio", "La Velata alza la mano: %s vacilla." % boss.nome_da_mostrare(), 2.5)
	Rapporto.conta("aiuti_npc")


func _nuova_ondata() -> void:
	ondata += 1
	Suoni.suona("ondata")
	Rapporto.conta("ondate")
	Rapporto.evento("ondata", {"numero": ondata})
	var da_mettere := {}
	for tipo: String in Nemico.TIPI:
		da_mettere[tipo] = Memoria.nemesi_per(tipo)
	for posto: Dictionary in _posti:
		# Si rialzano tutti svegli (nessuno dorme più), dove erano caduti la prima volta.
		var n := _nemico(posto["tipo"], posto["dove"], false, posto["verso"], da_mettere, posto["id"])
		Effetti.scoppio(self, n.position + Vector2(0, -10), Color(0.6, 0.55, 0.75, 0.8), 14, 60.0, 0.6, -40.0, false)


# ------------------------------------------------------------------ costruzione

func _lontano() -> void:
	# Riga 55: quel che si vede dai varchi del muro sono più strati lontani (cielo, rovine, colonnati, archi), ognuno con
	# la sua velocità, più sbiaditi e sfocati quanto più sono lontani (Profondita). Prima: un solo abisso con colonne.
	# Riga 56b: con Forward+ (o Mobile) e il profilo che lo permette, una vera scena 3D; altrimenti gli strati 2D.
	if Sfondo3D.disponibile() and bool(Dispositivo.profilo.get("sfondo_3d", false)):
		sfondo_3d = Sfondo3D.new()
		var pavimenti: Array = [PAVIMENTO, PAVIMENTO_SOTTO] if livello.is_empty() else [estensione().end.y]
		add_child(sfondo_3d)
		sfondo_3d.costruisci(estensione(), pavimenti, COLORI_ZONA["cripta"], Dispositivo.livello == "ultra")
		return
	strati_lontani = Profondita.costruisci(self, estensione(), COLORI_ZONA["cripta"])


func _muro_di_fondo() -> void:
	for r in MURO.size():
		for c in MURO[r].length():
			var nome: String = SIGLE[MURO[r][c]]
			var s := _sprite(nome, Vector2(c * RIQUADRO + RIQUADRO * 0.5, (r + 1) * RIQUADRO), Effetti.L_SFONDO, -50)
			s.modulate = Color(0.66, 0.66, 0.76)
	for r in MURO_GALLERIA.size():
		for c in MURO_GALLERIA[r].length():
			var nome: String = SIGLE[MURO_GALLERIA[r][c]]
			var dove := Vector2(CRIPTA + c * RIQUADRO + RIQUADRO * 0.5, CIELO + (r + 1) * RIQUADRO)
			var s := _sprite(nome, dove, Effetti.L_SFONDO, -50)
			s.modulate = Color(0.62, 0.64, 0.74)


func _solidi() -> void:
	# Pavimento, con due buchi: il pozzo nella stanzetta segreta (x 84-148) e la botola dell'alcova (1236-1300).
	_blocco(Rect2(0, PAVIMENTO, 84, SOTTO - PAVIMENTO), true, false)
	_blocco(Rect2(148, PAVIMENTO, 1088, SOTTO - PAVIMENTO), true, false)
	_blocco(Rect2(1300, PAVIMENTO, LARGHEZZA - 1300, 120), true, false)
	_blocco(Rect2(0, CIELO - 48, 48, PAVIMENTO - CIELO + 48), false, false)   # parete sinistra
	_blocco(Rect2(LARGHEZZA - 48, CIELO - 48, 48, PAVIMENTO - CIELO + 48), false, false)   # parete destra
	_blocco(Rect2(48, 392, 152, 18), true, true)                              # ripiano alto a sinistra (vuoto dentro)
	_blocco(Rect2(1104, 384, 384, 36), true, true)                            # terrazza, poi passerella nella galleria
	_blocco(Rect2(1104, 420, 96, 34), false, true)                            # sotto resta un cunicolo alto 26
	_blocco(Rect2(1296, CIELO - 48, 48, 368 - CIELO), false, false)           # muro fra cripta e galleria (varco sopra la terrazza)
	for p: Array in PIATTAFORME:
		_piattaforma(p[0], p[1], p[2])
	# Galleria.
	_blocco(Rect2(2112, 384, 96, 96), true, true)                             # zoccolo della torre
	_blocco(Rect2(2080, 136, 128, 36), true, true)                            # torre ovest
	_blocco(Rect2(2352, 120, 480, 36), true, true)                            # salone in alto
	_blocco(Rect2(2480, 352, 160, 36), true, true)                            # balconata della sala
	_blocco(Rect2(2680, 156, 152, 232), false, true)                          # pietra sopra la stanza del tesoro
	_blocco(Rect2(2600, -48, 168, 36), true, true)                            # nicchia segreta
	for p: Array in PIATTAFORME_GALLERIA:
		_piattaforma(p[0], p[1], p[2])


func pareti_scalabili() -> Array:
	return SCALABILI if livello.is_empty() else livello.get("scalabili", [])


func zona_scalabile(punto: Vector2) -> Dictionary:
	# La parete ruvida a cui ci si può aggrappare con il centro del corpo in "punto" ({} se nessuna).
	for z: Dictionary in (SCALABILI if livello.is_empty() else livello.get("scalabili", [])) + scalabili_extra:
		if (z["rett"] as Rect2).has_point(punto):
			return z
	return {}


func _maree() -> void:
	# Riga 16: l'acqua che sale e scende del livello; la sua acqua entra fra quelle che acqua_in() conosce.
	if not livello.has("acque"):
		livello["acque"] = []
	for d: Dictionary in livello.get("maree", []):
		var m := Marea.new()
		m.dati = d
		add_child(m)
		(livello["acque"] as Array).append(m.acqua)
	for r: Rect2 in livello.get("sacche", []):
		var bolle := CPUParticles2D.new()   # una sacca d'aria: bolle che salgono, qui si riprende fiato anche sott'acqua
		bolle.position = r.get_center()
		bolle.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		bolle.emission_rect_extents = r.size * 0.5
		bolle.amount = Effetti.quantita(14)
		bolle.lifetime = 1.6
		bolle.direction = Vector2.UP
		bolle.spread = 10.0
		bolle.initial_velocity_min = 14.0
		bolle.initial_velocity_max = 26.0
		bolle.gravity = Vector2.ZERO
		bolle.scale_amount_min = 1.0
		bolle.scale_amount_max = 2.0
		bolle.color = Color(0.75, 0.85, 0.9, 0.7)
		bolle.material = Effetti.materiale_luminoso()
		bolle.z_index = 16
		add_child(Effetti.su_scheda_video(bolle))   # controllo da capo: sulla scheda video (riga 58)


var forze_extra: Array = []   # forze aggiunte da codice (prove, stanza di prova); quelle dei livelli stanno in livello["forze"]


func forza_su(punto: Vector2, in_acqua: bool) -> Vector2:
	# Riga 17: corrente (spinge in una direzione), trazione (tira verso un punto), gorgo (tira e fa girare), rete (sott'acqua
	# trascina giù). Somma di tutte le forze che toccano il punto, in pixel al secondo al quadrato.
	var f := Vector2.ZERO
	for z: Dictionary in livello.get("forze", []) + forze_extra:
		var r: Rect2 = z["rett"]
		if not r.has_point(punto):
			continue
		var forza := float(z["forza"])
		match String(z["tipo"]):
			"corrente":
				f += (z["verso"] as Vector2).normalized() * forza
			"trazione":
				f += ((z["centro"] as Vector2) - punto).normalized() * forza
			"gorgo":
				var d: Vector2 = (z["centro"] as Vector2) - punto
				f += d.normalized() * forza * 0.7 + Vector2(-d.y, d.x).normalized() * forza * 0.5
			"rete":
				if in_acqua:
					f += Vector2(0.0, forza)
	return f


func _forze_visibili() -> void:
	# Ogni forza si vede: polvere o bolle che corrono nella sua direzione (o girano, nel gorgo).
	for z: Dictionary in livello.get("forze", []):
		var r: Rect2 = z["rett"]
		var p := CPUParticles2D.new()
		p.position = r.get_center()
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = r.size * 0.5
		p.amount = Effetti.quantita(int(clampf(r.size.x * r.size.y / 900.0, 8.0, 40.0)))
		p.lifetime = 1.4
		p.gravity = Vector2.ZERO
		p.scale_amount_min = 1.0
		p.scale_amount_max = 2.0
		p.color = Color(0.7, 0.72, 0.78, 0.5) if String(z["tipo"]) != "rete" else Color(0.6, 0.75, 0.8, 0.5)
		p.light_mask = Effetti.L_DAVANTI
		p.z_index = 20
		match String(z["tipo"]):
			"corrente":
				p.direction = (z["verso"] as Vector2).normalized()
				p.spread = 6.0
				p.initial_velocity_min = 60.0
				p.initial_velocity_max = 110.0
			"rete":
				_maglie_rete(r)
				p.direction = Vector2.DOWN
				p.spread = 8.0
				p.initial_velocity_min = 30.0
				p.initial_velocity_max = 50.0
			_:
				p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
				p.position = z["centro"]
				p.emission_sphere_radius = minf(r.size.x, r.size.y) * 0.45
				p.radial_accel_min = -60.0
				p.radial_accel_max = -40.0
				p.tangential_accel_min = 40.0 if String(z["tipo"]) == "gorgo" else 0.0
				p.tangential_accel_max = 60.0 if String(z["tipo"]) == "gorgo" else 0.0
		add_child(Effetti.su_scheda_video(p))   # controllo da capo: sulla scheda video (riga 58)


var _caso_rete := RandomNumberGenerator.new()

func _maglie_rete(r: Rect2) -> void:
	# La rete si vede: maglie di corda a rombi (senza luci, come catene e corde: si leggono anche al buio).
	var nodo := Node2D.new()
	nodo.z_index = 19
	nodo.material = Catena.materiale()
	_caso_rete.seed = int(r.position.x * 31.0 + r.position.y)
	var passo := 20.0
	var x := r.position.x - r.size.y
	while x < r.end.x:
		for verso in [1.0, -1.0]:
			var da := Vector2(x, r.position.y) if verso > 0.0 else Vector2(x + r.size.y, r.position.y)
			var a := da + Vector2(r.size.y * verso, r.size.y)
			# tagliate dentro il rettangolo
			var t0 := clampf((r.position.x - da.x) / (a.x - da.x), 0.0, 1.0) if a.x != da.x else 0.0
			var t1 := clampf((r.end.x - da.x) / (a.x - da.x), 0.0, 1.0) if a.x != da.x else 1.0
			var lo := minf(t0, t1)
			var hi := maxf(t0, t1)
			if hi - lo < 0.02:
				continue
			var linea := Line2D.new()
			# Corda annodata a mano, non rete metallica: maglie storte e spessori diversi, un nodo a metà.
			var p0 := da.lerp(a, lo) + Vector2(_caso_rete.randf_range(-3.0, 3.0), 0.0)
			var p1 := da.lerp(a, hi) + Vector2(_caso_rete.randf_range(-3.0, 3.0), 0.0)
			var meta := p0.lerp(p1, 0.5) + Vector2(_caso_rete.randf_range(-2.5, 2.5), _caso_rete.randf_range(0.0, 3.0))
			linea.points = PackedVector2Array([p0, meta, p1])
			linea.width = _caso_rete.randf_range(0.9, 1.7)
			linea.use_parent_material = true
			linea.default_color = Color(0.36, 0.31, 0.24, 0.7)
			nodo.add_child(linea)
		x += passo
	# Tesa fra due pali piantati a terra: la corda di sopra e i pali di legno.
	var bordo := Line2D.new()
	bordo.points = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y)])
	bordo.width = 2.0
	bordo.use_parent_material = true
	bordo.default_color = Color(0.34, 0.28, 0.21, 0.95)
	nodo.add_child(bordo)
	for px in [r.position.x, r.end.x]:
		var palo := Line2D.new()
		palo.points = PackedVector2Array([Vector2(px, r.end.y), Vector2(px, r.position.y - 6.0)])
		palo.width = 4.0
		palo.use_parent_material = true
		palo.default_color = Color(0.27, 0.21, 0.16)
		nodo.add_child(palo)
	add_child(nodo)


func sacca_in(punto: Vector2) -> bool:
	for r: Rect2 in livello.get("sacche", []):
		if r.has_point(punto):
			return true
	return false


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


static func passaggi_speciali() -> Array:
	# Passaggi che il bot non può dedurre dalle superfici: il cunicolo (solo rotolando), le grate
	# (solo se aperte), il montacarichi. "vietato": niente passaggio automatico fra le due superfici.
	return [
		{"da": "pavimento", "a": "alcova", "tipo": "rotola", "stacco": 1078.0, "verso": 1},
		{"da": "alcova", "a": "pavimento", "tipo": "rotola", "stacco": 1222.0, "verso": -1},
		{"da": "alcova", "a": "galleria", "tipo": "passa", "stacco": 1300.0, "verso": 1, "meta": 1360.0, "condizione": "porta:porta_alcova"},
		{"da": "galleria", "a": "alcova", "tipo": "passa", "stacco": 1345.0, "verso": -1, "meta": 1262.0, "condizione": "porta:porta_alcova"},
		{"da": "sala", "a": "tesoro", "tipo": "passa", "stacco": 2672.0, "verso": 1, "meta": 2745.0, "condizione": "porta:porta_tesoro"},
		{"da": "tesoro", "a": "sala", "tipo": "passa", "stacco": 2722.0, "verso": -1, "meta": 2645.0, "condizione": "porta:porta_tesoro"},
		{"da": "sala", "a": "salone", "tipo": "ascensore", "stacco": 2320.0, "verso": 1, "meta": 2385.0},
		{"da": "salone", "a": "sala", "tipo": "ascensore", "stacco": 2320.0, "verso": -1, "meta": 2262.0},
		{"da": "salone", "a": "sala", "tipo": "vietato"},
		# Sotterraneo.
		{"da": "pavimento", "a": "stanza_segreta", "tipo": "passa", "stacco": 214.0, "verso": -1, "meta": 168.0, "condizione": "rotto:muro_ripiano"},
		{"da": "stanza_segreta", "a": "pavimento", "tipo": "passa", "stacco": 172.0, "verso": 1, "meta": 226.0, "condizione": "rotto:muro_ripiano"},
		{"da": "stanza_segreta", "a": "camera_ovest", "tipo": "passa", "stacco": 158.0, "verso": -1, "meta": 112.0},
		{"da": "camera_ovest", "a": "stanza_segreta", "tipo": "arrampica", "stacco": 136.0, "verso": 1},
		{"da": "camera_ovest", "a": "camera_ovest_est", "tipo": "passa", "stacco": 320.0, "verso": 1, "meta": 452.0, "condizione": "intera:assi"},
		{"da": "camera_ovest_est", "a": "camera_ovest", "tipo": "passa", "stacco": 440.0, "verso": -1, "meta": 308.0, "condizione": "intera:assi"},
		{"da": "camera_ovest", "a": "camera_ovest_est", "tipo": "salto", "stacco": 326.0, "verso": 1, "condizione": "rotto:assi"},
		{"da": "camera_ovest_est", "a": "camera_ovest", "tipo": "salto", "stacco": 434.0, "verso": -1, "condizione": "rotto:assi"},
		{"da": "camera_ovest", "a": "fossa", "tipo": "passa", "stacco": 320.0, "verso": 1, "meta": 380.0, "condizione": "rotto:assi"},
		{"da": "fossa", "a": "camera_ovest", "tipo": "salto", "stacco": 348.0, "verso": -1},
		{"da": "fossa", "a": "camera_ovest_est", "tipo": "salto", "stacco": 412.0, "verso": 1},
		{"da": "fossa", "a": "stanzino", "tipo": "rotola", "stacco": 346.0, "verso": -1},
		{"da": "stanzino", "a": "fossa", "tipo": "rotola", "stacco": 226.0, "verso": 1},
		{"da": "camera_ovest_est", "a": "camera_est", "tipo": "nuota", "stacco": 548.0, "verso": 1, "meta": 1096.0, "immersione": ACQUE[0]["immersione"]},
		{"da": "camera_est", "a": "camera_ovest_est", "tipo": "nuota", "stacco": 1090.0, "verso": -1, "meta": 544.0, "immersione": ACQUE[0]["immersione"]},
		{"da": "camera_est", "a": "alcova", "tipo": "arrampica", "stacco": 1250.0, "verso": -1},
		{"da": "alcova", "a": "camera_est", "tipo": "attraversa", "stacco": 1282.0, "verso": 1},   # oltre la mensola sotto la botola
	]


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


func _blocco(rett: Rect2, con_lastra: bool, fa_ombra: bool) -> void:
	_rett_solidi.append(rett)
	var misura := RectangleShape2D.new()
	misura.size = rett.size
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = rett.get_center()
	_mondo.add_child(forma)
	var pieno := rett
	if con_lastra:
		pieno = Rect2(rett.position.x, rett.position.y + 6.0, rett.size.x, rett.size.y - 6.0)
	_riempi("fondamenta", pieno, Effetti.L_DAVANTI, -10)
	_bordi(rett, not con_lastra)
	if con_lastra:
		_lastre(rett.position.x, rett.end.x, rett.position.y, -9)
	if fa_ombra and rett.size.y > 60.0:
		# Solo i muri alti fanno ombra: lastre e balconate viste di taglio facevano strisce scure
		# dalla torcia fino al soffitto.
		Effetti.occlusore(self, rett)


func _scala_di_legno(basso: Vector2, alto: Vector2) -> void:
	# Controllo da capo (riga 48, "scala senza pioli"): i gradini della scala riparata del rifugio erano ripiani sospesi.
	# Sotto ci va la struttura: una trave obliqua dal pavimento al piano di sopra e i montanti che la reggono. Solo
	# disegno, dietro a chi gioca (si passa sotto la scala).
	var asse := (alto - basso).normalized()
	var normale := Vector2(-asse.y, asse.x) * 5.0
	var trave := Polygon2D.new()   # revisione 62c: con la texture delle assi la trave si leggeva come un filo di 2 px
	trave.polygon = PackedVector2Array([basso - normale, alto - normale, alto + normale, basso + normale])
	trave.color = Color(0.36, 0.25, 0.17)
	trave.light_mask = Effetti.L_DAVANTI
	trave.z_index = -9
	add_child(trave)
	var filo := Line2D.new()   # spigolo chiaro sopra la trave
	filo.points = PackedVector2Array([basso - normale, alto - normale])
	filo.width = 1.0
	filo.default_color = Color(0.62, 0.5, 0.4, 0.8)
	filo.light_mask = Effetti.L_DAVANTI
	filo.z_index = -9
	add_child(filo)
	for k in [0.33, 0.66]:   # due montanti dalla trave al pavimento
		var punto := basso.lerp(alto, k)
		var montante := Polygon2D.new()
		montante.polygon = PackedVector2Array([punto + Vector2(-3, 0), punto + Vector2(3, 0), Vector2(punto.x + 3, basso.y),
				Vector2(punto.x - 3, basso.y)])
		montante.color = Color(0.3, 0.21, 0.15)
		montante.light_mask = Effetti.L_DAVANTI
		montante.z_index = -10
		add_child(montante)
	# Revisione 62c ("pianerottoli che galleggiano"): sotto ogni pianerottolo della scala due pali fino al pavimento.
	var da_x := minf(basso.x, alto.x) - 40.0
	var a_x := maxf(basso.x, alto.x) + 40.0
	for p: Array in (livello.get("piattaforme", []) if not livello.is_empty() else []):
		var cx := float(p[0]) + float(p[2]) * 0.5
		if cx < da_x or cx > a_x:
			continue
		var y_linea := lerpf(basso.y, alto.y, clampf((cx - basso.x) / (alto.x - basso.x), 0.0, 1.0))
		if absf(y_linea - float(p[1])) > 40.0:
			continue
		for x: float in [float(p[0]) + 6.0, float(p[0]) + float(p[2]) - 6.0]:
			var palo := Polygon2D.new()
			palo.polygon = PackedVector2Array([Vector2(x - 2.5, float(p[1]) + 6.0), Vector2(x + 2.5, float(p[1]) + 6.0),
					Vector2(x + 2.5, basso.y), Vector2(x - 2.5, basso.y)])
			palo.color = Color(0.3, 0.21, 0.15)
			palo.light_mask = Effetti.L_DAVANTI
			palo.z_index = -10
			add_child(palo)
			Rapporto.conta("pali_scala")


func _piattaforma(x: float, y: float, larghezza: float) -> void:
	var corpo := StaticBody2D.new()
	corpo.collision_layer = Effetti.S_PIATTAFORME
	corpo.collision_mask = 0
	var misura := RectangleShape2D.new()
	misura.size = Vector2(larghezza, 8.0)
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = Vector2(x + larghezza * 0.5, y + 4.0)
	forma.one_way_collision = true
	forma.one_way_collision_margin = 4.0
	corpo.add_child(forma)
	add_child(corpo)
	_lastre(x, x + larghezza, y, -8)   # niente ombra: vista di taglio era una striscia scura
	# Piano di pietra, spigolo chiaro, testate e ombra sotto sul muro (revisione 0.1.49: la faccia aveva il tono del
	# muro e il piano a strisce, la piattaforma sembrava trasparente).
	var piano := Sprite2D.new()
	piano.centered = false
	piano.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(piano, "fondamenta", Rect2(0, 0, larghezza, 8))
	piano.position = Vector2(x, y - 8.0)
	piano.modulate = Color(1.15, 1.15, 1.2)
	piano.light_mask = Effetti.L_DAVANTI
	piano.z_index = -7
	add_child(piano)
	for pezzo: Array in [[Rect2(x, y - 8.0, larghezza, 1), Color(1, 1, 1, 0.18)], [Rect2(x, y - 8.0, 1, 22), Color(0, 0, 0, 0.5)],
			[Rect2(x + larghezza - 1.0, y - 8.0, 1, 22), Color(0, 0, 0, 0.5)], [Rect2(x, y + 11.0, larghezza, 3), Color(0, 0, 0, 0.45)],
			[Rect2(x + 2.0, y + 14.0, larghezza - 4.0, 4), Color(0, 0, 0, 0.18)], [Rect2(x + 4.0, y + 18.0, larghezza - 8.0, 4), Color(0, 0, 0, 0.09)]]:
		_rettangolo(pezzo[0], pezzo[1], -7)


func _lastre(x0: float, x1: float, y: float, z: int) -> void:
	# Lastre di pietra in fila: sono il piano su cui si cammina.
	var x := x0
	while x < x1 - 1.0:
		var s := Sprite2D.new()
		s.centered = false
		SpriteAnimato.tela(s, "lastra", Rect2(0.0, 0.0, minf(98.0, x1 - x + 2.0), 23.0))
		s.position = Vector2(x - 1.0, y - 9.0)
		s.light_mask = Effetti.L_DAVANTI
		s.z_index = z
		add_child(s)
		x += 96.0


func _riempi(nome: String, rett: Rect2, maschera: int, z: int) -> void:
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, nome, Rect2(Vector2.ZERO, rett.size))
	s.position = rett.position
	s.light_mask = maschera
	s.z_index = z
	add_child(s)


var _pilastri: Array[Vector2] = []   # x e quota del pavimento sotto


func _alza_pilastri(sostegni: Array[Rect2]) -> void:
	# Ogni pilastro regge qualcosa (revisione 0.1.49: tutti alti uguali, finivano a mezz'aria): il fusto sale con gli
	# stessi conci dei blocchi solidi fino al primo bordo o piattaforma sopra, o al soffitto, con un capitello sotto.
	for pil: Vector2 in _pilastri:
		var x := pil.x
		var cima := pil.y   # un solo fusto dal pavimento (revisione 0.1.49: colonna sotto e fusto sopra non combaciavano)
		var sopra := 0.0 if x < CRIPTA else float(CIELO)
		if pil.y > SOTTO:
			sopra = float(SOTTO)
		for b: Rect2 in sostegni:
			if b.end.y <= cima + 2.0 and b.position.x <= x - 8.0 and b.end.x >= x + 8.0:
				sopra = maxf(sopra, b.end.y)
		var fusto := Sprite2D.new()
		fusto.centered = false
		fusto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(fusto, "fondamenta", Rect2(0, 0, 20, cima - sopra))
		fusto.position = Vector2(x - 10.0, sopra)
		fusto.light_mask = Effetti.L_DAVANTI
		fusto.z_index = -21
		add_child(fusto)
		for lato: float in [x - 10.0, x + 9.0]:   # contorno come la parte di sotto
			_rettangolo(Rect2(lato, sopra, 1, cima - sopra), Color(0, 0, 0, 0.5), -20)
		var capitello := Sprite2D.new()
		capitello.centered = false
		capitello.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(capitello, "fondamenta", Rect2(0, 0, 30, 7))
		capitello.position = Vector2(x - 15.0, sopra)
		capitello.modulate = Color(1.3, 1.3, 1.35)
		capitello.light_mask = Effetti.L_DAVANTI
		capitello.z_index = -20
		add_child(capitello)
		var base := Sprite2D.new()   # zoccolo
		base.centered = false
		base.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(base, "fondamenta", Rect2(0, 0, 28, 8))
		base.position = Vector2(x - 14.0, pil.y - 8.0)
		base.modulate = Color(1.2, 1.2, 1.25)
		base.light_mask = Effetti.L_DAVANTI
		base.z_index = -20
		add_child(base)
		Effetti.occlusore(self, Rect2(x - 11.0, sopra, 22.0, pil.y - sopra))


var porte_murate: Array[Vector2] = []   # archi e porte del muro diventati muro (le prove li controllano)


func _porte_senza_pavimento(sostegni: Array[Rect2]) -> void:
	# Archi e porte del muro di fondo alti come una persona stanno solo dove sotto c'è un pavimento o un bordo
	# (revisione 0.1.49: porte a metà muro che non portano da nessuna parte). Le altre diventano muro.
	for n: Node in get_children():
		var t := n as SpriteAnimato
		if t == null or not str(t._nome) in ["muro_arco", "muro_porta"]:
			continue
		var piede := t.position.y
		var poggia := false
		for b: Rect2 in sostegni:
			if absf(b.position.y - piede) <= 8.0 and b.position.x <= t.position.x - 20.0 and b.end.x >= t.position.x + 20.0:
				poggia = true
				break
		if not poggia:
			t.carica("muro")
			porte_murate.append(t.position)


func _pilastrino(x: float, cima: float, base: float) -> void:
	var fusto := Sprite2D.new()
	fusto.centered = false
	fusto.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(fusto, "fondamenta", Rect2(0, 0, 16, base - cima))
	fusto.position = Vector2(x - 8.0, cima)
	fusto.light_mask = Effetti.L_DAVANTI
	fusto.z_index = -21
	add_child(fusto)
	for pezzo: Array in [[Rect2(x - 8.0, cima, 1, base - cima), 0.5], [Rect2(x + 7.0, cima, 1, base - cima), 0.5]]:
		_rettangolo(pezzo[0], Color(0, 0, 0, pezzo[1]), -20)
	var capitello := Sprite2D.new()
	capitello.centered = false
	capitello.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(capitello, "fondamenta", Rect2(0, 0, 24, 5))
	capitello.position = Vector2(x - 12.0, cima)
	capitello.modulate = Color(1.3, 1.3, 1.35)
	capitello.light_mask = Effetti.L_DAVANTI
	capitello.z_index = -20
	add_child(capitello)


func _chiudi_blocchi_appesi(da: int = 0) -> void:
	# Muri stretti e pilastri che scendono dalla volta e finiscono a mezz'aria: in fondo una mensola di pietra più
	# larga, col bordo chiaro e l'ombra sotto (revisione 0.1.49: finivano con un taglio dritto, come una toppa).
	for r: Rect2 in _rett_solidi.slice(da):   # da: solo i blocchi nuovi (le stanze di un livello si costruiscono a pezzi)
		if r.size.x > 64.0 or r.size.y < 60.0:
			continue
		var appoggiato := false
		for altro: Rect2 in _rett_solidi:
			if altro != r and absf(altro.position.y - r.end.y) <= 4.0 and altro.position.x < r.end.x and altro.end.x > r.position.x:
				appoggiato = true
				break
		if appoggiato:
			continue
		# Mensola a tronco di piramide: larga sotto il muro, si stringe verso il basso (finisce su qualcosa che regge).
		var m := Polygon2D.new()
		var l0 := r.position.x - 5.0
		var l1 := r.end.x + 5.0
		m.polygon = PackedVector2Array([Vector2(l0, r.end.y - 6.0), Vector2(l1, r.end.y - 6.0), Vector2(l1, r.end.y + 2.0),
				Vector2(r.end.x - 4.0, r.end.y + 12.0), Vector2(r.position.x + 4.0, r.end.y + 12.0), Vector2(l0, r.end.y + 2.0)])
		m.texture = SpriteAnimato.foglio("fondamenta")["texture"]
		m.uv = m.polygon
		m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		m.color = Color(1.3, 1.3, 1.35)
		m.light_mask = Effetti.L_DAVANTI
		m.z_index = -8
		add_child(m)
		var ombra := Polygon2D.new()
		ombra.polygon = PackedVector2Array([Vector2(r.position.x + 4.0, r.end.y + 12.0), Vector2(r.end.x - 4.0, r.end.y + 12.0),
				Vector2(r.end.x - 6.0, r.end.y + 16.0), Vector2(r.position.x + 6.0, r.end.y + 16.0)])
		ombra.color = Color(0, 0, 0, 0.35)
		ombra.z_index = -8
		add_child(ombra)


const CANDELE_LAMPADARIO := [-19.0, -14.0, -1.0, 14.0, 19.0]   # punte delle candele dal punto d'aggancio (foglio "lampadario")
const LUCI_ATMOSFERA := "luci_atmosfera"   # luci che non vengono da una fiamma: legate al profilo (luce di riempimento)
var _disegni := {}   # "z|maschera" -> Rettangoli (issue #9: un nodo per livello di disegno invece di un ColorRect a pezzo)


func _rettangolo(r: Rect2, colore: Color, z: int, maschera: int = 1) -> void:
	var chiave := "%d|%d" % [z, maschera]
	var d: Rettangoli = _disegni.get(chiave)
	if d == null:
		d = Rettangoli.new()
		d.name = "Rettangoli_%d_%d" % [z + 100, maschera]
		d.z_index = z
		d.light_mask = maschera
		add_child(d)
		_disegni[chiave] = d
	d.aggiungi(r, colore)


func _bordi(r: Rect2, labbro: bool) -> void:
	# Un blocco solido si stacca dal muro di fondo (revisione 0.1.49: a filo del muro sembrava una toppa): ombra
	# morbida sul muro tutto intorno, contorno scuro, labbro chiaro in cima e fascia scura sotto.
	for k in 3:
		_rettangolo(Rect2(r.position - Vector2.ONE * (2.0 + 2.0 * k), r.size + Vector2.ONE * (4.0 + 4.0 * k)), Color(0, 0, 0, 0.13), -12)
	for linea: Rect2 in [Rect2(r.position.x, r.position.y, 1, r.size.y), Rect2(r.end.x - 1.0, r.position.y, 1, r.size.y),
			Rect2(r.position.x, r.end.y - 4.0, r.size.x, 4)]:
		_rettangolo(linea, Color(0, 0, 0, 0.45 if linea.size.y > 4.0 else 0.32), -9)
	if labbro:
		var cima := Sprite2D.new()
		cima.centered = false
		cima.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(cima, "fondamenta", Rect2(0, 0, r.size.x, 3))
		cima.position = r.position
		cima.modulate = Color(1.6, 1.6, 1.65)
		cima.light_mask = Effetti.L_DAVANTI
		cima.z_index = -9
		add_child(cima)


func _sostegni() -> Array[Rect2]:
	# Ciò da cui può pendere qualcosa: blocchi di pietra e piattaforme.
	var r: Array[Rect2] = _rett_solidi.duplicate()
	for p: Array in (PIATTAFORME + PIATTAFORME_GALLERIA if livello.is_empty() else livello["piattaforme"]):
		r.append(Rect2(p[0], p[1], p[2], 12))
	return r


func _catena_al_soffitto(s: SpriteAnimato, sostegni: Array[Rect2]) -> void:
	# Gabbia e lampadario pendono da una catena che arriva al primo sostegno sopra o al soffitto, con un gancio
	# murato (0.1.48, revisione: prima un'asta che finiva a metà muro).
	var cima := s.position.y - s.piedi().y + 2.0
	var soffitto := 0.0 if s.position.x < CRIPTA else float(CIELO)
	if not livello.is_empty():
		soffitto = estensione().position.y
	elif s.position.y > SOTTO:
		soffitto = float(SOTTO)   # nel sotterraneo la volta è a SOTTO, non il cielo della cripta
	for b: Rect2 in sostegni:
		if b.end.y <= cima and b.position.x < s.position.x and b.end.x > s.position.x:
			soffitto = maxf(soffitto, b.end.y)
	Catena.disegna(self, PackedVector2Array([Vector2(s.position.x, soffitto + 4.0), Vector2(s.position.x, cima)]), s.z_index + 1)
	var gancio := Polygon2D.new()
	gancio.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(3, 5), Vector2(-3, 5)])
	gancio.color = Catena.STAFFA
	gancio.position = Vector2(s.position.x, soffitto)
	gancio.material = Catena.materiale()
	gancio.z_index = s.z_index + 1
	add_child(gancio)


func _appendi_edera(da_solido: int = 0) -> void:
	# L'edera pende da un bordo di pietra o da una piattaforma (0.1.48, revisione: ciuffi a metà muro, attaccati a
	# niente). Si alza fino al primo sostegno sopra (al massimo 160 px); le sagome in primo piano restano dove sono.
	var sostegni := _sostegni()
	_chiudi_blocchi_appesi(da_solido)   # anche gli architravi dei varchi fra le stanze di un livello (revisione 0.1.58)
	if livello.is_empty():   # pilastri e porte murate della stanza di prova
		_alza_pilastri(sostegni)
		_porte_senza_pavimento(sostegni)
		for x: float in [1290.0, 1452.0]:   # la terrazza (36 di spessore, larga 384) poggia su due pilastrini (revisione 0.1.49)
			_pilastrino(x, 420.0, PAVIMENTO)
	for n: Node in get_children():
		var s := n as SpriteAnimato
		if s != null and str(s._nome) in ["gabbia", "lampadario"]:
			_catena_al_soffitto(s, sostegni)
			continue
		if s == null or not str(s._nome).begins_with("rampicante") or s.is_in_group(GRUPPO_SAGOME):
			continue
		var cima := s.position.y - s.piedi().y
		var mezzo := float(s.dimensione().x) * 0.25
		var meglio := -INF
		for b: Rect2 in sostegni:
			if b.end.y <= cima + 2.0 and b.end.y >= cima - 160.0 and b.position.x < s.position.x + mezzo and b.end.x > s.position.x - mezzo:
				meglio = maxf(meglio, b.end.y)
		if meglio > -INF:
			s.position.y += meglio - cima


const MOSSI_DAL_VENTO := {"stendardo": 1.0, "stendardo_scudo": 0.7, "rampicante": 0.8, "rampicante_corto": 0.6,
		"gabbia": 0.5, "lampadario": 0.35}   # riga 58: quanto oscilla ognuno (le gabbie pesano di più dei drappi)


func _vento(radice: Node = self) -> void:
	# Riga 58 (issue #25 punto 10, "niente di fermo nel mondo"): drappi, edera, gabbie e lampadari mossi dall'aria.
	# Fuori dal gruppo del muro di fondo (avevano il materiale delle ombre dei muri, che si perde per loro).
	var n := 0
	for figlio: Node in radice.find_children("*", "SpriteAnimato", true, false):
		var s := figlio as SpriteAnimato
		var nome := str(s._nome)
		if not MOSSI_DAL_VENTO.has(nome) or s.is_in_group("mossi_dal_vento") or s.is_in_group(GRUPPO_SAGOME) or s.get_parent() is Parallax2D:
			continue
		var r := s.get_rect()   # anche l'edera capovolta pende dal bordo in alto del rettangolo: la cima resta ferma
		s.remove_from_group(MURO_FONDO)
		s.material = Effetti.materiale_vento(r.position.y, r.size.y, fmod(s.global_position.x * 0.031 + s.global_position.y * 0.017, TAU),
				float(MOSSI_DAL_VENTO[nome]))
		s.add_to_group("mossi_dal_vento")
		n += 1
	Rapporto.conta("mossi_dal_vento", n)


func _decorazioni() -> void:
	# Arredi (0.1.41): solo aspetto, niente corpi. Davanti al muro, dietro a personaggi e oggetti.
	for a: Array in ARREDI:
		_arredo(a[0], a[1], a[2], a[3])
	for x: float in [236.0, 716.0, 1124.0]:   # 1124: a 1052 stava dietro la piattaforma (revisione 0.1.49)
		_pilastri.append(Vector2(x, PAVIMENTO))
	var stendardi := [["stendardo", Vector2(336, 330)], ["stendardo_scudo", Vector2(628, 150)], ["stendardo", Vector2(912, 300)]]
	for voce: Array in stendardi:
		var s := _sprite(voce[0], voce[1], Effetti.L_SFONDO, -45)
		s.modulate = Color(0.8, 0.8, 0.86)
	# Candele sul ripiano di sinistra, con una piccola luce.
	_sprite("candele", Vector2(72, 393), Effetti.L_DAVANTI, 0)
	var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 90.0, 1.3, 50.0)
	lume.position = Vector2(72, 376)
	add_child(Ombra.luce(lume))
	_fiamma(Vector2(72, 376), 0.5)   # in cima al candelabro (0.1.45: alto 18 px, prima 29)


const Z_ARREDI := {"sarcofago": -24, "statua": -24, "libreria": -24, "piedistallo": -25, "gabbia": -30, "lampadario": -30,
		"rampicante": -44, "rampicante_corto": -44,
		# Riga 62c: gli arredi bassi del rifugio davanti al bordo del pavimento (a -22 il labbro della lastra li copriva).
		"panca": -8, "sgabello": -8, "barile_mele": -8, "cassetta_mele": -8, "secchio": -8, "incudine": -8, "candela_alta": -8}


func _arredo(foglio: String, dove: Vector2, maschera: int = Effetti.L_DAVANTI, z: int = 1000) -> void:
	# Un arredo (solo aspetto): stessi fogli, livelli di disegno e luci per la stanza di prova e i livelli costruiti.
	if z == 1000:
		z = Z_ARREDI.get(foglio, -22)
	var s := _sprite(foglio, dove, maschera, z)
	if str(foglio).begins_with("ossa"):
		s.add_to_group("ossa")   # riga 58: il ghoul che non ti ha visto ci si ferma a mangiare
	if str(foglio).begins_with("rampicante"):
		# Capovolta: folta sotto il bordo e sfrangiata in basso, come l'edera che pende (revisione 0.1.48: larga in
		# basso e piatta sembrava un cespuglio). La cella è ritagliata sul disegno: l'aggancio non cambia.
		s.flip_v = true
	if foglio == "lampadario":
		# Candele accese (revisione 0.1.48: erano spente) e la luce alla loro altezza, non sopra il lampadario.
		for dx: float in CANDELE_LAMPADARIO:
			_fiamma(dove + Vector2(dx, 31.0), 0.3)
		var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 120.0, 1.1, 50.0)
		lume.position = dove + Vector2(0, 26)
		add_child(Ombra.luce(lume))
	elif maschera == Effetti.L_SFONDO:
		s.modulate = Color(0.8, 0.8, 0.86)


func _luci(elenco: Array = TORCE) -> void:
	for dove: Vector2 in elenco:
		var nodo := Node2D.new()
		nodo.position = dove
		nodo.z_index = -30
		add_child(nodo)
		_sprite("torcia", Vector2.ZERO, Effetti.L_DAVANTI, 0, nodo)
		# Due luci per torcia: una per il muro di fondo (con le ombre), una per ciò che sta davanti.
		var muro := Effetti.luce(COLORE_FIAMMA, RAGGIO_TORCIA, ENERGIA_TORCIA, 90.0)
		muro.position = Vector2(0, -FIAMMA_TORCIA)
		muro.range_item_cull_mask = Effetti.L_SFONDO
		muro.shadow_item_cull_mask = Effetti.L_SFONDO
		Ombra.luce(muro)   # ombre corte dei corpi vicini
		nodo.add_child(muro)
		var davanti := Effetti.luce(COLORE_FIAMMA, RAGGIO_TORCIA, ENERGIA_TORCIA, 90.0)
		davanti.position = Vector2(0, -FIAMMA_TORCIA)
		davanti.range_item_cull_mask = Effetti.L_DAVANTI
		nodo.add_child(davanti)
		var fuoco := _fiamma(dove + Vector2(0, -FIAMMA_TORCIA), 1.0)
		_torce.append({"nodo": nodo, "muro": muro, "davanti": davanti, "fase": randf() * 10.0, "energia": ENERGIA_TORCIA,
				"fuoco": fuoco, "dove": dove + Vector2(0, -FIAMMA_TORCIA), "spenta": 0.0})


func _fiamma(dove: Vector2, grandezza: float) -> Array:
	var colori := Gradient.new()
	colori.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	colori.colors = PackedColorArray([Color(1.0, 0.95, 0.7, 1.0), Color(1.0, 0.65, 0.2, 0.95), Color(0.85, 0.25, 0.08, 0.7), Color(0.4, 0.05, 0.02, 0.0)])
	# Alone caldo dietro la fiamma.
	var alone := Sprite2D.new()
	alone.texture = Effetti.texture_luce()
	alone.position = dove + Vector2(0, -3)
	alone.scale = Vector2.ONE * 0.3 * grandezza
	alone.modulate = Color(1.0, 0.55, 0.2, 0.55)
	alone.material = Effetti.materiale_luminoso()
	alone.light_mask = 0
	alone.z_index = -29
	add_child(alone)
	var f := CPUParticles2D.new()
	f.position = dove
	f.amount = maxi(12, Effetti.quantita(int(45 * grandezza)))   # riga 54: più particelle, più piccole
	f.lifetime = 0.5
	f.direction = Vector2.UP
	f.spread = 16.0
	f.initial_velocity_min = 14.0 * grandezza
	f.initial_velocity_max = 40.0 * grandezza
	f.gravity = Vector2(0, -30)
	f.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	f.emission_sphere_radius = 3.0 * grandezza
	# Riga 54 (revisione della scala ×2): a 3,6 px di gioco le scintille erano quadrettoni accanto ai pixel fini della torcia.
	f.scale_amount_min = 0.75
	f.scale_amount_max = 1.8 * grandezza
	f.color_ramp = colori
	f.material = Effetti.materiale_luminoso()
	f.light_mask = 0
	f.z_index = -29
	var scintille := Effetti.su_scheda_video(f)   # riga 58: sempre accese, sulla scheda video
	add_child(scintille)
	var pezzi: Array = [alone, scintille]
	if int(Dispositivo.profilo.get("bagliore", 1)) > 0:
		# Riga 56: la fiamma accende la foschia attorno (nebbia illuminata); spenta col bagliore (qualità bassa, caldo).
		var foschia := ColorRect.new()
		var lato := 260.0 * maxf(grandezza, 0.45)
		foschia.size = Vector2(lato, lato)
		foschia.position = dove - foschia.size * 0.5
		var m := ShaderMaterial.new()
		m.shader = load("res://shader/foschia.gdshader")
		m.set_shader_parameter("rumore", load("res://arte/ambiente/rumore.png"))
		m.set_shader_parameter("fase", fmod(dove.x * 0.013 + dove.y * 0.007, 1.0))
		m.set_shader_parameter("forza", 0.26 * minf(grandezza, 1.0) + 0.05)
		foschia.material = m
		foschia.light_mask = 0
		foschia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foschia.z_index = -29
		foschia.add_to_group("foschie")
		add_child(foschia)
		pezzi.append(foschia)
	return pezzi


func _oggetti() -> void:
	_cassa(Vector2(350, PAVIMENTO))
	_cassa(Vector2(770, PAVIMENTO))
	var barili := [
		["barile", Vector2(432, PAVIMENTO), 1], ["barile", Vector2(461, PAVIMENTO), 1], ["barile", Vector2(812, PAVIMENTO), 1],
		["barile_grande", Vector2(118, 392), 2], ["barile", Vector2(162, 392), 1],   # quello dell'alcova non c'è più: solido, chiudeva la risalita dal pilastro
	]
	for voce: Array in barili:
		var b := Rompibile.new()
		b.foglio = voce[0]
		b.vita = voce[2]
		b.position = voce[1]
		b.add_to_group("rompibili")
		add_child(b)


func _cassa(dove: Vector2) -> RigidBody2D:
	var cassa := RigidBody2D.new()
	cassa.collision_layer = Effetti.S_OGGETTI
	cassa.collision_mask = Effetti.S_MONDO | Effetti.S_PIATTAFORME | Effetti.S_OGGETTI
	cassa.lock_rotation = true
	cassa.mass = 6.0
	cassa.linear_damp = 1.5
	var attrito := PhysicsMaterial.new()
	attrito.friction = 0.9
	cassa.physics_material_override = attrito
	cassa.position = dove
	cassa.z_index = 1
	var misura := RectangleShape2D.new()
	misura.size = Vector2(34, 32)
	var forma := CollisionShape2D.new()
	forma.shape = misura
	forma.position = Vector2(0, -16)
	cassa.add_child(forma)
	Ombra.aggiungi(cassa, _sprite("cassa", Vector2.ZERO, Effetti.L_DAVANTI, 0, cassa), 38.0)
	Effetti.occlusore(cassa, Rect2(-17, -32, 34, 32), false)   # niente ombra: strisce dalle torce
	cassa.add_to_group("casse")
	cassa.set_meta("materiale", "legno")
	add_child(cassa)
	return cassa


func _galleria() -> void:
	# Decorazioni.
	for x: float in [1495.0, 2382.0]:   # 1495: prima a 1530 dentro il forziere; 2382: fuori dal pozzo del montacarichi
		_pilastri.append(Vector2(x, PAVIMENTO))
	for voce: Array in [["stendardo", Vector2(1880, 300)], ["stendardo_scudo", Vector2(2560, 15)], ["stendardo", Vector2(2196, 330)]]:
		var s := _sprite(voce[0], voce[1], Effetti.L_SFONDO, -45)
		s.modulate = Color(0.8, 0.8, 0.86)

	# Grata dell'alcova: si apre dalla galleria con una leva (una scorciatoia per tornare indietro).
	var grata := _porta("porta_alcova", Vector2(1321, PAVIMENTO), Vector2(20, 60), Vector2(0, 64), "grata_bassa")
	var leva := Leva.new()
	leva.nome = "leva_alcova"
	leva.bersaglio = grata
	leva.position = Vector2(1400, PAVIMENTO)
	add_child(leva)
	meccanismi["leva_alcova"] = leva
	_forziere("forziere_alcova", Vector2(1262, PAVIMENTO), false)

	# Trappole lungo la galleria.
	var punte := Spuntoni.new()
	punte.position = Vector2(1632, PAVIMENTO)
	add_child(punte)
	meccanismi["spuntoni"] = punte
	var pendolo := Pendolo.new()
	pendolo.position = Vector2(1840, PAVIMENTO - 172)
	pendolo.pavimento = PAVIMENTO
	pendolo.fase = 0.4
	add_child(pendolo)
	meccanismi["pendolo"] = pendolo
	var balestra := Balestra.new()
	balestra.verso = -1
	balestra.position = Vector2(2104, PAVIMENTO - 24)
	add_child(balestra)
	meccanismi["balestra"] = balestra
	var piastra_freccia := _piastra("piastra_freccia", Vector2(2010, PAVIMENTO), "scatto", balestra)
	piastra_freccia.ritardo = 0.0

	# La torre: lastre che crollano verso la torre ovest (con un forziere), montacarichi verso il salone.
	for f: Array in FRAGILI:
		var lastra := PiattaformaFragile.new()
		lastra.nome = f[0]
		lastra.position = Vector2(float(f[1]) + PiattaformaFragile.LARGHEZZA * 0.5, float(f[2]))
		add_child(lastra)
		meccanismi[f[0]] = lastra
	_forziere("forziere_torre", Vector2(2150, 136), false)
	var montacarichi := PiattaformaMobile.new()
	montacarichi.position = Vector2(2320, PAVIMENTO)
	montacarichi.basso = PAVIMENTO
	montacarichi.alto = 120.0
	montacarichi.carrucola = 30.0
	add_child(montacarichi)
	meccanismi["montacarichi"] = montacarichi
	# La fessura del montacarichi nel pavimento: in basso lo spessore delle assi ci sta dentro (revisione 0.1.48: le assi
	# sembravano piantate nella pietra); quando sale resta il vano scuro, bordato di ferro.
	var mezzo_vano := PiattaformaMobile.LARGHEZZA * 0.5 + 2.0
	# Dentro si vede la pietra del vano che si perde nel buio (revisione 0.1.56: era un rettangolo quasi nero pieno).
	var vano := Rect2(montacarichi.position.x - mezzo_vano, PAVIMENTO - 1.0, mezzo_vano * 2.0, 11.0)
	var fondo_vano := Polygon2D.new()
	fondo_vano.polygon = PackedVector2Array([vano.position, Vector2(vano.end.x, vano.position.y), vano.end,
			Vector2(vano.position.x, vano.end.y)])
	var bordo_vano := Color(0.5, 0.48, 0.56)
	var fondo_scuro := Color(0.2, 0.19, 0.23)
	fondo_vano.vertex_colors = PackedColorArray([bordo_vano, bordo_vano, fondo_scuro, fondo_scuro])
	fondo_vano.texture = SpriteAnimato.foglio("fondamenta")["texture"]
	fondo_vano.uv = fondo_vano.polygon
	fondo_vano.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo_vano.material = Catena.materiale()
	fondo_vano.z_index = -8
	add_child(fondo_vano)
	_rettangolo(Rect2(vano.position.x, vano.position.y, vano.size.x, 1.0), Color(0.36, 0.35, 0.4), -8, Effetti.L_DAVANTI)
	for lato: float in [-mezzo_vano - 1.0, mezzo_vano]:
		_rettangolo(Rect2(montacarichi.position.x + lato, PAVIMENTO - 2.0, 1.0, 12.0), Color(0.3, 0.29, 0.33), -8, Effetti.L_DAVANTI)
	# Trave di legno con due carrucole di ferro, una per corda (0.1.48, revisione: prima una barra grigia liscia).
	var trave := Sprite2D.new()
	trave.centered = false
	trave.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(trave, "assi", Rect2(0, 0, 76, 8))
	trave.position = Vector2(2320 - 38, 22)
	trave.light_mask = Effetti.L_DAVANTI
	add_child(trave)
	for lato: float in [-1.0, 1.0]:   # mensoloni di pietra che reggono la trave
		var mensolone := Polygon2D.new()
		mensolone.polygon = PackedVector2Array([Vector2(-9, 0), Vector2(9, 0), Vector2(5, 16), Vector2(-4, 16)])
		mensolone.texture = SpriteAnimato.foglio("fondamenta")["texture"]
		mensolone.uv = mensolone.polygon
		mensolone.modulate = Color(1.5, 1.5, 1.55)   # revisione 0.1.48: piccoli e bui, la trave sembrava appesa a niente
		mensolone.position = Vector2(2320 + lato * 34.0, 30)
		mensolone.light_mask = Effetti.L_DAVANTI
		add_child(mensolone)
	for x: float in [2320.0 - 26.0, 2320.0 + 26.0]:
		Catena.carrucola(self, Vector2(x, 31), 5.0)
	# Argano murato a sinistra: la corda passa sopra le due carrucole e scende a lui (revisione 0.1.48: le corde
	# finivano sulle carrucole e non si capiva come si muove il montacarichi).
	var argano := Vector2(2262, 82)
	var corda := Line2D.new()
	corda.width = 2.0
	corda.default_color = Color(0.3, 0.26, 0.21)
	corda.texture = PiattaformaMobile._corda()
	corda.texture_mode = Line2D.LINE_TEXTURE_TILE
	corda.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	corda.material = Catena.materiale()
	corda.points = PackedVector2Array([Vector2(2346, 26), Vector2(2294, 26), Vector2(2289, 31), argano + Vector2(0, -7)])
	add_child(corda)
	Catena.carrucola(self, argano, 7.0)
	var manovella := Line2D.new()
	manovella.width = 2.0
	manovella.default_color = Catena.FACCIA
	manovella.material = Catena.materiale()
	manovella.points = PackedVector2Array([argano, argano + Vector2(-9, 8), argano + Vector2(-13, 8)])
	add_child(manovella)

	# La sala: la cassa sulla balconata va spinta giù e poi sulla piastra, che tiene aperta la grata del tesoro.
	meccanismi["cassa_enigma"] = _cassa(Vector2(2566, 352))
	var grata_tesoro := _porta("porta_tesoro", Vector2(2696, PAVIMENTO), Vector2(20, 92), Vector2(0, -96), "grata")
	var piastra := _piastra("piastra_tesoro", Vector2(2400, PAVIMENTO), "tenuta", grata_tesoro)
	piastra.premuta.connect(func(da_cassa: bool) -> void:
		if da_cassa and not piastra.has_meta("risolto"):
			piastra.set_meta("risolto", true)
			Rapporto.conta("enigmi_risolti")
			Rapporto.evento("enigma", {"nome": "cassa"})
			get_tree().call_group("hud", "messaggio", "La grata resta alzata.", 2.0))
	_forziere("forziere_tesoro", Vector2(2810, PAVIMENTO), false)

	# Il salone: tre bracieri da accendere nell'ordine della tavoletta; si alza un gradino verso la nicchia
	# segreta, dove c'è il forziere d'oro.
	var gradino := _porta("gradino", Vector2(2808, 200), Vector2(48, 80), Vector2(0, -80), "")
	gradino.velocita = 70.0
	var enigma := EnigmaBracieri.new()
	enigma.position = Vector2(0, 120)
	enigma.posti = POSTI_BRACIERI
	enigma.tavoletta = Vector2(2412, -26)
	enigma.bersaglio = gradino
	add_child(enigma)
	meccanismi["bracieri"] = enigma
	_forziere("forziere_oro", Vector2(2662, -48), true)

	# Barili.
	for voce: Array in [["barile", Vector2(2150, 384), 1], ["barile", Vector2(2460, PAVIMENTO), 1],
			["barile", Vector2(2742, 120), 1], ["barile", Vector2(2752, PAVIMENTO), 1]]:   # nel salone uno piccolo: si scavalca
		var b := Rompibile.new()
		b.foglio = voce[0]
		b.vita = voce[2]
		b.position = voce[1]
		b.add_to_group("rompibili")
		add_child(b)


func _porta(nome: String, dove: Vector2, misura: Vector2, spostamento: Vector2, foglio: String) -> Porta:
	var p := Porta.new()
	p.nome = nome
	p.position = dove
	p.misura = misura
	p.spostamento = spostamento
	p.foglio = foglio
	p.z_index = -11              # scorre dietro la pietra (nel pavimento o nel muro)
	add_child(p)
	meccanismi[nome] = p
	if foglio.begins_with("grata"):
		_cornice_grata(dove, misura)
	return p


func _cornice_grata(dove: Vector2, misura: Vector2) -> void:
	# Una grata chiude un passaggio (0.1.48, revisione: prima era incollata al muro pieno): dietro c'è un
	# varco ad arco buio, ai lati stipiti di pietra, sopra un arco di conci. La grata scorre fra gli stipiti.
	var meta := misura.x * 0.5 + 7.0
	var alto := misura.y + 4.0
	# Se sopra la grata c'è un blocco di pietra che l'arco taglierebbe (revisione 0.1.49: tesoro del salone),
	# il varco è dritto e il blocco stesso fa da architrave.
	for b: Rect2 in _rett_solidi:
		if b.position.x < dove.x + meta and b.end.x > dove.x - meta and b.end.y >= dove.y - alto - 8.0 \
				and b.end.y <= dove.y - misura.y + 2.0:
			_cornice_dritta(dove, meta, dove.y - b.end.y)
			return
	var centro := Vector2(0, -alto + meta)
	var punti := PackedVector2Array([Vector2(meta, 0), Vector2(-meta, 0)])
	var colori := PackedColorArray([Color(0.16, 0.15, 0.19), Color(0.16, 0.15, 0.19)])
	for k in 13:
		var a := PI + PI * k / 12.0
		var p := centro + Vector2(cos(a), sin(a)) * meta
		punti.append(p)
		colori.append(Color(0.05, 0.045, 0.06))
	var varco := Polygon2D.new()
	varco.polygon = punti
	varco.vertex_colors = colori
	varco.position = dove
	varco.z_index = -13
	varco.light_mask = 0
	add_child(varco)
	for lato: float in [-1.0, 1.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 6, alto - meta + 2.0))
		stipite.position = dove + Vector2(lato * meta - (6.0 if lato < 0 else 0.0), -alto + meta - 2.0)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -10
		add_child(stipite)
	# Conci di pietra con la texture delle fondamenta, separati da giunti (prima una fascia piatta color pesca).
	var pietra: Texture2D = SpriteAnimato.foglio("fondamenta")["texture"]
	var conci := 7
	for k in conci:
		var a0 := PI + PI * k / conci + 0.03
		var a1 := PI + PI * (k + 1) / conci - 0.03
		var punti_concio := PackedVector2Array()
		for a: float in [a0, a1]:
			punti_concio.append(centro + Vector2(cos(a), sin(a)) * meta)
		for a: float in [a1, a0]:
			punti_concio.append(centro + Vector2(cos(a), sin(a)) * (meta + 6.0))
		var concio := Polygon2D.new()
		concio.polygon = punti_concio
		concio.texture = pietra
		concio.uv = punti_concio
		concio.position = dove
		concio.z_index = -10
		concio.light_mask = Effetti.L_DAVANTI
		add_child(concio)


func _cornice_dritta(dove: Vector2, meta: float, alto: float) -> void:
	# Varco dritto sotto un blocco di pietra: buio dietro e stipiti fino al blocco, che fa da architrave.
	var varco := Polygon2D.new()
	varco.polygon = PackedVector2Array([Vector2(meta, 0), Vector2(-meta, 0), Vector2(-meta, -alto), Vector2(meta, -alto)])
	varco.vertex_colors = PackedColorArray([Color(0.16, 0.15, 0.19), Color(0.16, 0.15, 0.19), Color(0.05, 0.045, 0.06), Color(0.05, 0.045, 0.06)])
	varco.position = dove
	varco.z_index = -13
	varco.light_mask = 0
	add_child(varco)
	for lato: float in [-1.0, 1.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 6, alto))
		stipite.position = dove + Vector2(lato * meta - (6.0 if lato < 0 else 0.0), -alto)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -10
		add_child(stipite)


func _piastra(nome: String, dove: Vector2, modo: String, bersaglio: Node) -> Piastra:
	var p := Piastra.new()
	p.nome = nome
	p.modo = modo
	p.bersaglio = bersaglio
	p.position = dove
	add_child(p)
	meccanismi[nome] = p
	return p


func _forzieri_a_caso() -> void:
	# Due forzieri senza storia, solo oggetti a caso: a ogni sogno ognuno può essere un mimic.
	var caso := RandomNumberGenerator.new()
	caso.seed = int(Memoria.sogni) * 104729 + 17
	for voce: Array in [["forziere_cripta", Vector2(724, 290)], ["forziere_galleria", Vector2(1544, PAVIMENTO)]]:
		var f := _forziere(voce[0], voce[1], false, true)
		f.mimic = caso.randf() < Bottino.MIMIC_PROBABILITA


func sveglia_mimic(f: Forziere) -> Nemico:
	# Un forziere che era un mimic: al suo posto un nemico che si sveglia aprendo la bocca.
	var n := Nemico.new()
	n.tipo = "mimic"
	n.id_posto = "mimic:" + f.nome
	n.verso = 1 if is_instance_valid(giocatore) and giocatore.global_position.x > f.global_position.x else -1
	n.position = f.position
	n.ondata = ondata
	n.rialzato = true   # parte dall'animazione di risveglio (la bocca che si spalanca)
	n.add_to_group("nemici")
	add_child(n)
	return n


func _forziere(nome: String, dove: Vector2, oro: bool, casuale: bool = false) -> Forziere:
	var f := Forziere.new()
	f.nome = nome
	f.oro = oro
	f.casuale = casuale
	f.position = dove
	add_child(f)
	meccanismi[nome] = f
	return f


func _nemici() -> void:
	# Le nemesi che il sogno ricorda prendono il posto dei nemici dello stesso tipo
	# (prima quelli svegli, che s'incontrano a viso aperto).
	var da_mettere := {}
	for tipo: String in Nemico.TIPI:
		da_mettere[tipo] = Memoria.nemesi_per(tipo)
	_nemico("scheletro", Vector2(940, PAVIMENTO), false, -1, da_mettere)
	_nemico("scheletro", Vector2(640, PAVIMENTO), true, -1, da_mettere)
	# Il mago della balconata sta lontano dal forziere (prima ci stava davanti, dentro il forziere);
	# l'id resta quello di prima, così i veterani di quel posto non si perdono.
	_nemico("mago", Vector2(656, 290), false, -1, da_mettere, "mago@700,290")
	# Galleria: uno scheletro e un pipistrello addormentati sotto la terrazza, un saltatore sullo scalino
	# della torre, un bestione nella sala, un arciere sulla balconata e un pipistrello appeso sotto di lei,
	# un mago nel salone.
	# Steso a terra lontano dal forziere (prima ci stava sopra); l'id resta quello di prima per i veterani.
	_nemico("scheletro", Vector2(1462, PAVIMENTO), true, -1, da_mettere, "scheletro@1480,%d" % roundi(PAVIMENTO))
	_nemico("pipistrello", Vector2(1420, 434), true, -1, da_mettere)
	_nemico("saltatore", Vector2(2048, 312), false, -1, da_mettere)
	_nemico("bestione", Vector2(2500, PAVIMENTO), false, -1, da_mettere)
	_nemico("arciere", Vector2(2622, 352), false, -1, da_mettere)
	_nemico("pipistrello", Vector2(2590, 398), true, -1, da_mettere)
	_nemico("mago", Vector2(2610, 120), false, -1, da_mettere)
	_nemici_sotto()


func _nemici_sotto() -> void:
	# Nel sotterraneo: uno scheletro che dorme nella camera ovest e un pipistrello appeso nella camera est;
	# un granchio gigante sveglio sulla riva est, un pesce abissale nel fondo della vasca e una medusa vicino
	# alla riva est (riga 11a). Non tornano con le ondate e non contano per finirle (vedi nemici_vivi).
	for voce: Array in [["scheletro", Vector2(510, PAVIMENTO_SOTTO), -1, true], ["pipistrello", Vector2(1150, 636), 1, true],
			["granchio", Vector2(1108, PAVIMENTO_SOTTO), -1, false], ["pesce", Vector2(840, 1206), 1, false],
			["medusa", Vector2(1000, 1122), -1, false]]:
		var n := _nemico(voce[0], voce[1], voce[3], voce[2], {}, "sotto:" + String(voce[0]))
		n.set_meta("sotterraneo", true)


func _nemico(tipo: String, dove: Vector2, addormentato: bool, verso: int, nemesi_libere: Dictionary = {},
		id: String = "") -> Nemico:
	var n := Nemico.new()
	if id == "":
		id = "%s@%d,%d" % [tipo, roundi(dove.x), roundi(dove.y)]
	if not id.begins_with("sotto:") and not _posti.any(func(q: Dictionary) -> bool: return q["id"] == id):
		# quelli del sotterraneo non tornano con le ondate; chi rinasce in un'ondata è già nell'elenco
		_posti.append({"tipo": tipo, "dove": dove, "dorme": addormentato, "verso": verso, "id": id})
	n.id_posto = id
	var libere: Array = nemesi_libere.get(tipo, [])
	if not libere.is_empty():
		n.nemesi = (libere.pop_front() as Dictionary).duplicate()
		addormentato = false  # una nemesi non dorme: ti aspetta
	n.tipo = tipo
	n.dorme = addormentato
	n.verso = verso
	n.position = dove
	n.ondata = ondata
	n.add_to_group("nemici")
	n.rialzato = ondata > 1
	add_child(n)
	return n


# ------------------------------------------------------------------ sotterraneo

func _sotterraneo() -> void:
	# Roccia: parete sinistra fin giù, pareti del pozzo, pavimenti, vasca, arco, pilastro, parete est.
	_blocco(Rect2(0, SOTTO, 48, FONDO_SOTTO - SOTTO), false, false)        # parete sinistra
	_blocco(Rect2(48, SOTTO, 36, PAVIMENTO_SOTTO - SOTTO), false, true)    # pozzo: lato ovest
	_blocco(Rect2(148, SOTTO, 52, 390), false, true)                         # pozzo: lato est (fino a 990, sotto si passa)
	_blocco(Rect2(48, PAVIMENTO_SOTTO, 102, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)   # pavimento sotto il pozzo
	_blocco(Rect2(150, PAVIMENTO_SOTTO, 180, 20), true, false)              # lastra sopra stanzino e cunicolo
	_blocco(Rect2(240, 1060, 90, 26), false, false)                          # soffitto del cunicolo (alto 34: si passa rotolando)
	_blocco(Rect2(150, 1120, 280, FONDO_SOTTO - 1120), true, false)         # fondo di stanzino, cunicolo e fossa
	_blocco(Rect2(430, PAVIMENTO_SOTTO, 130, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)   # pavimento prima della vasca
	_blocco(Rect2(560, 1240, 520, FONDO_SOTTO - 1240), false, false)        # fondo della vasca
	# Una colonna che sale dal fondo della vasca fino alla volta: la camera sopra l'acqua era un muro vuoto
	# (revisione 0.1.49). Solo aspetto: sott'acqua ci si passa accanto.
	_pilastri.append(Vector2(632, 1240))
	# Una catena con l'uncino pende dalla volta sopra l'acqua, accanto alla gabbia (revisione 0.1.56: prima due catene
	# che finivano nel vuoto).
	Catena.disegna(self, PackedVector2Array([Vector2(1010, SOTTO), Vector2(1010, 1000)]), -15)
	var uncino := Line2D.new()
	uncino.points = PackedVector2Array([Vector2(0, 0), Vector2(0, 7), Vector2(-2, 10), Vector2(-5, 10), Vector2(-6, 7)])
	uncino.width = 2.0
	uncino.default_color = Catena.STAFFA
	uncino.position = Vector2(1010, 1000)
	uncino.material = Catena.materiale()
	uncino.z_index = -15
	add_child(uncino)
	_blocco(Rect2(700, SOTTO, 280, 500), false, true)                        # arco di roccia: si passa solo sott'acqua
	_blocco(Rect2(1080, PAVIMENTO_SOTTO, 220, FONDO_SOTTO - PAVIMENTO_SOTTO), true, false)  # pavimento della camera est
	_blocco(Rect2(1200, SOTTO, 36, 360), false, true)                        # pilastro della risalita (fino a 960)
	_blocco(Rect2(1300, SOTTO, LARGHEZZA_SOTTO - 1300, FONDO_SOTTO - SOTTO), false, false)  # parete est
	for m: Rect2 in MENSOLE:
		_piattaforma(m.position.x, m.position.y, m.size.x)
	_piattaforma(1236, PAVIMENTO, 64)                                          # botola dell'alcova (dal basso si passa)
	# Muro di fondo del sotterraneo, più scuro, e il fondo dei buchi nel pavimento.
	for r in MURO_SOTTO.size():
		for c in MURO_SOTTO[r].length():
			var sigla: String = MURO_SOTTO[r][c]
			var riquadro := Rect2(c * RIQUADRO, SOTTO + r * RIQUADRO, RIQUADRO, RIQUADRO)
			# Niente aperture sopra o dentro l'acqua: erano porte con le sbarre su cui non si arriva (revisione 0.1.47).
			if sigla in ["g", "k", "a", "p"] and ACQUE.any(func(q: Dictionary) -> bool:
					return riquadro.end.x > (q["rett"] as Rect2).position.x and riquadro.position.x < (q["rett"] as Rect2).end.x \
							and riquadro.end.y > float(q["superficie"]) - 110.0):
				sigla = "m"
			var t := _sprite(SIGLE[sigla], Vector2(c * RIQUADRO + RIQUADRO * 0.5, SOTTO + (r + 1) * RIQUADRO), Effetti.L_SFONDO, -50)
			t.modulate = Color(0.46, 0.48, 0.6)
	for buco: Rect2 in [Rect2(84, PAVIMENTO, 64, SOTTO - PAVIMENTO), Rect2(1236, PAVIMENTO + 8, 64, SOTTO - PAVIMENTO - 8)]:
		_buco(buco)
	# Stanzetta segreta dentro il ripiano: dietro il muro crepato, al buio finché non lo si rompe.
	_fondo_scuro(Rect2(48, 410, 140, 70), -45, 0.5)
	_sprite("candele", Vector2(66, PAVIMENTO), Effetti.L_DAVANTI, 0)
	var lume := Effetti.luce(Color(1.0, 0.72, 0.4), 70.0, 1.1, 40.0)
	lume.position = Vector2(66, 462)
	add_child(Ombra.luce(lume))
	var velo_stanza := _velo(Rect2(48, 410, 140, 70), 12, 0.62)
	_struttura("muro_ripiano", "muro", Vector2(188, 410), Vector2(12, 70), 3, [velo_stanza])
	# Camera ovest: assi di legno sopra la fossa (dentro, il cunicolo e lo stanzino col forziere).
	var velo_fossa := _velo(Rect2(150, 1050, 280, 96), 12, 0.62)   # copre anche il pavimento dello stanzino (revisione 0.1.49)
	_struttura("assi", "legno", Vector2(330, PAVIMENTO_SOTTO), Vector2(100, 10), 2, [velo_fossa])
	_forziere("forziere_sotto", Vector2(196, 1120), false)
	# Ripiano di legno con dei dardi sopra: rompendolo (per esempio con un tiro verso l'alto) cadono a terra.
	var ripiano := _struttura("ripiano_legno", "legno", Vector2(440, 960), Vector2(100, 10), 2, [])
	ripiano.da_sotto = true
	var dardi := Raccoglibile.new()
	dardi.cosa = "dardi"
	dardi.quante = 4
	dardi.permanente = true
	dardi.position = Vector2(490, 960)
	add_child(dardi)
	# Il lambda non cattura "dardi" ma un riferimento debole: se i dardi sono già stati raccolti (e liberati) prima che il
	# ripiano si rompa, catturarli dava "Lambda capture at index 0 was freed" (visto in una partita del bot, 04/12/2026).
	var dardi_deboli: WeakRef = weakref(dardi)
	ripiano.rotta.connect(func() -> void:
		var d := dardi_deboli.get_ref() as Raccoglibile
		if d != null:
			var tw := d.create_tween()
			tw.tween_property(d, "position:y", float(PAVIMENTO_SOTTO), 0.35).set_ease(Tween.EASE_IN))
	# Vasca allagata.
	for a: Dictionary in ACQUE:
		var acqua := Acqua.new()
		acqua.rett = a["rett"]
		add_child(acqua)


func _buco(r: Rect2) -> void:
	# Un buco nel pavimento visto di fronte: buio che si fa più nero scendendo, stipiti di pietra ai lati
	# (revisione 0.1.49: era un rettangolo nero col bordo dritto). In fondo, la luce fredda che scende nel pozzo.
	var fondo := Polygon2D.new()
	fondo.polygon = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var alto := Color(0.42, 0.4, 0.48)
	var basso := Color(0.04, 0.035, 0.05)
	fondo.vertex_colors = PackedColorArray([alto, alto, basso, basso])
	fondo.texture = SpriteAnimato.foglio("fondamenta")["texture"]   # pietra delle pareti del pozzo, che si perde nel buio
	fondo.uv = fondo.polygon
	fondo.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fondo.material = Catena.materiale()
	fondo.z_index = -45
	add_child(fondo)
	for x: float in [r.position.x, r.end.x - 4.0]:
		var stipite := Sprite2D.new()
		stipite.centered = false
		stipite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		SpriteAnimato.tela(stipite, "fondamenta", Rect2(0, 0, 4, r.size.y))
		stipite.position = Vector2(x, r.position.y)
		stipite.modulate = Color(0.8, 0.8, 0.85)
		stipite.light_mask = Effetti.L_DAVANTI
		stipite.z_index = -44
		add_child(stipite)
	var luce := Effetti.luce(Color(0.5, 0.6, 0.85), 220.0, 1.0, 40.0)
	luce.add_to_group(LUCI_ATMOSFERA)
	luce.position = Vector2(r.get_center().x, SOTTO + 120.0)
	luce.range_item_cull_mask = Effetti.L_SFONDO | Effetti.L_DAVANTI
	add_child(luce)


func _velo(rett: Rect2, z: int, luce: float) -> Polygon2D:
	# Muratura che copre una stanza segreta finché non si rompe il muro: bordo spezzato come pietra rotta
	# (revisione 0.1.49: un rettangolo scuro a bordi netti sembrava un errore di disegno).
	var caso := RandomNumberGenerator.new()
	caso.seed = int(rett.position.x * 31.0 + rett.position.y)
	var punti := PackedVector2Array()
	var passo := 6.0
	var lati := [[rett.position, Vector2(rett.end.x, rett.position.y)], [Vector2(rett.end.x, rett.position.y), rett.end],
			[rett.end, Vector2(rett.position.x, rett.end.y)], [Vector2(rett.position.x, rett.end.y), rett.position]]
	for lato: Array in lati:
		var da: Vector2 = lato[0]
		var a: Vector2 = lato[1]
		var n := maxi(1, int(da.distance_to(a) / passo))
		var dentro := (rett.get_center() - (da + a) * 0.5).normalized()
		for k in n:
			var p := da.lerp(a, float(k) / n)
			punti.append(p + dentro * caso.randf_range(0.0, 5.0))
	var v := Polygon2D.new()
	v.polygon = punti
	v.texture = SpriteAnimato.foglio("fondamenta")["texture"]
	v.uv = punti
	v.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	v.light_mask = Effetti.L_DAVANTI
	v.z_index = z
	v.color = Color(luce, luce, luce * 1.08)
	add_child(v)
	return v


func _fondo_scuro(rett: Rect2, z: int, luce: float) -> Sprite2D:
	# Roccia scura (fondamenta) per riempire un buco o coprire una stanza segreta.
	var s := Sprite2D.new()
	s.centered = false
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	SpriteAnimato.tela(s, "fondamenta", Rect2(Vector2.ZERO, rett.size))
	s.position = rett.position
	s.light_mask = Effetti.L_SFONDO if z < 0 else Effetti.L_DAVANTI
	if z < 0:
		s.add_to_group(MURO_FONDO)
	s.z_index = z
	s.modulate = Color(luce, luce, luce * 1.08)
	add_child(s)
	return s


func _struttura(nome: String, tipo: String, dove: Vector2, misura: Vector2, vita: int, veli: Array) -> Struttura:
	var st := Struttura.new()
	st.nome = nome
	st.tipo = tipo
	st.position = dove
	st.misura = misura
	st.vita = vita
	for v: CanvasItem in veli:
		st.veli.append(v)
	st.z_index = 2
	add_child(st)
	meccanismi[nome] = st
	return st


func _segreti_della_cripta() -> void:
	# Righe 33, 38-41, 46b-46d: segreti, altare, scorciatoia, soglia, Velata, ospiti e viandante della stanza di prova.
	# Controllo da capo (02/12/2026): sono gli stessi "elementi" che ogni livello può avere nei suoi dati
	# (`_metti_elementi`): un solo sistema per la stanza di prova e per i mondi.
	var elenco: Array = [
		{"cosa": "lapide", "murale": true, "pos": Vector2(516, PAVIMENTO),   # a 60 px dall'altare: a 16 Afferra le confondeva
			"testo": "«Dove le candele non si spengono, dietro la pietra che suona vuota, dorme un pezzo del sigillo.»"},
		{"cosa": "frammento", "pos": Vector2(110, PAVIMENTO)},
		{"cosa": "frammento", "sigillo": "sigillo_sotto", "pos": Vector2(1240, PAVIMENTO_SOTTO)},
		{"cosa": "lapide", "murale": true, "pos": Vector2(400, PAVIMENTO_SOTTO),
			"testo": "«Sotto l'acqua c'è un arco. Oltre l'arco, dove il buio finisce, il secondo pezzo.»"},
		{"cosa": "frammento", "sigillo": "sigillo_torre", "pos": Vector2(2100, 136)},   # non fra il forziere e la catena
		{"cosa": "lapide", "murale": true, "pos": Vector2(1450, PAVIMENTO),
			"testo": "«Il terzo pezzo sta dove la torre tocca il cielo. Ci arriva solo chi sale.»"},
		{"cosa": "riposo", "pos": POSTO_RIPOSO},
		{"cosa": "scorciatoia", "id": "catena_torre", "pos": CATENA_TORRE, "fondo": PAVIMENTO - 10.0},
		{"cosa": "soglia", "pos": POSTO_SOGLIA},
		{"cosa": "npc", "pos": POSTO_VELATA},
		{"cosa": "viandante", "pos": Scelte.posto_viandante(Sogno.numero)},
		{"cosa": "porta", "pos": Vector2(2030, PAVIMENTO)},
	]
	for id: String in Ospiti.ELENCO:
		elenco.append({"cosa": "ospite", "id": id, "pos": Ospiti.ELENCO[id][3]})
	_metti_elementi(elenco)
	for chi: String in Ricordo.tutti():   # riga 46d: i ricordi di chi c'era prima, finché non si leggono
		var posto: Array = Ricordo.dati(chi).get("posto", [])
		if posto.size() == 2 and not Crescita.ricordi.has(chi):
			var r := Ricordo.new()
			r.id = chi
			r.position = Vector2(posto[0], posto[1])
			add_child(r)


func _metti_elementi(elenco: Array) -> void:
	# Elementi di una stanza come dati: {"cosa", "pos", ...}. Nei livelli li porta nel mondo `Livello` (chiave
	# "elementi" della stanza, coordinate locali "x", "y"; "fondo" per le scorciatoie).
	for e: Dictionary in elenco:
		var pos: Vector2 = e["pos"]
		var nodo: Node2D = null
		match String(e["cosa"]):
			"lapide", "frammento", "porta":
				var seg := Segreto.new()
				seg.tipo = String(e["cosa"])
				seg.testo = String(e.get("testo", ""))
				seg.murale = bool(e.get("murale", false))
				if e.has("sigillo"):
					seg.sigillo = String(e["sigillo"])
				if e.has("sigilli"):
					seg.sigilli_richiesti = e["sigilli"]
				if e.has("area"):
					seg.area = String(e["area"])
				if seg.tipo == "porta":
					seg.z_index = -12
				nodo = seg
			"riposo":
				nodo = Riposo.new()   # riga 41
			"scorciatoia":
				var sc := Scorciatoia.new()
				sc.id = String(e.get("id", "scorciatoia_%d_%d" % [roundi(pos.x), roundi(pos.y)]))
				sc.fondo = float(e.get("fondo", pos.y + 200.0))
				sc.lato = int(e.get("lato", -1))
				nodo = sc
			"soglia":
				nodo = Soglia.new()   # riga 40
			"npc":
				nodo = Npc.new()   # riga 39: la Velata
			"ospite":
				if Ospiti.da_incontrare(String(e["id"])):   # riga 46b: finché non si è deciso che fare di loro
					var o := Ospite.new()
					o.id = String(e["id"])
					nodo = o
			"viandante":
				# Riga 46c: in certi sogni un viandante ferito (le prove lo mettono da sé).
				if Scelte.attive() and not Dispositivo.in_prova and Scelte.viandante_in_questo_sogno(Sogno.numero):
					nodo = Viandante.new()
		if nodo != null:
			nodo.position = pos
			add_child(nodo)


func esplora_mappa() -> void:
	# Riga 33: la mappa si disegna dove passa chi gioca. Controllo da capo: anche nei livelli (`luogo_mappa`).
	if is_instance_valid(giocatore):
		Crescita.esplora(giocatore.global_position + Vector2(0, -20), luogo_mappa())


func luogo_mappa() -> String:
	return "" if livello.is_empty() else "%s@%d" % [String(livello.get("nome", "")), int(livello.get("seme", 0))]


func sospetti() -> Array:
	# I muri crepati ancora interi vicino alle parti già viste: la mappa li segna con un punto di domanda.
	var elenco: Array = []
	for s: Node in get_tree().get_nodes_in_group("strutture"):
		var st := s as Struttura
		if st != null and st.integra and is_ancestor_of(st) and Crescita.vista(st.global_position, luogo_mappa()):
			elenco.append(st.global_position + st.misura * 0.5)
	return elenco


func _resti_e_fantasmi() -> void:
	# Riga 28: dove sei morto resta l'essenza (RestoEssenza); dove sei morto le volte prima, una sagoma pallida che si
	# sfalda avvicinandosi (i fantasmi delle partite passate). Controllo da capo: anche nei livelli (`dove_fu`).
	var resto: Dictionary = Crescita.resto
	var punto_resto := dove_fu(resto) if int(resto.get("quante", 0)) > 0 else Vector2.INF
	if punto_resto != Vector2.INF:
		var r := RestoEssenza.new()
		r.quante = int(resto["quante"])
		r.position = punto_resto
		add_child(r)
	for p: Array in Crescita.morti_passate:
		var voce := {"x": p[0], "y": p[1]}
		if p.size() >= 6:
			voce.merge({"livello": p[2], "stanza": p[3], "lx": p[4], "ly": p[5]})
		var dove := dove_fu(voce, false)
		if dove == Vector2.INF or (punto_resto != Vector2.INF and dove.distance_to(punto_resto) < 4.0):
			continue
		var f := aggiungi_finto("figura", Rect2(dove, Vector2(-1 if (int(p[0]) % 2) == 0 else 1, 0)), "protagonista")
		f.colore = Color(0.72, 0.78, 1.0, 0.32)


func luogo_di(punto: Vector2) -> Dictionary:
	# Dove si trova un punto in un livello: nome del livello, della stanza e posizione dentro la stanza ({} fuori).
	if livello.is_empty():
		return {}
	var st := Livello.stanza_di(livello, punto)
	if st.is_empty():
		return {}
	return {"livello": String(livello.get("nome", "")), "stanza": String(st["nome"]),
			"locale": punto - (st["rett"] as Rect2).position}


func dove_fu(voce: Dictionary, anche_altrove: bool = true) -> Vector2:
	# Il punto di un resto o di una morte passata in questa stanza o livello (INF = non è qui). Nei livelli le stanze si
	# rimescolano: si cerca la stessa stanza; se nel sogno di adesso non c'è, il resto (non i fantasmi) aspetta
	# all'ingresso del livello, così l'essenza non si perde per un rimescolamento.
	if livello.is_empty():
		return Vector2(float(voce["x"]), float(voce["y"])) if not voce.has("livello") else Vector2.INF
	if String(voce.get("livello", "")) != String(livello.get("nome", "")):
		return Vector2.INF
	for st: Dictionary in livello["stanze"]:
		if String(st["nome"]) == String(voce.get("stanza", "")):
			return (st["rett"] as Rect2).position + Vector2(float(voce["lx"]), float(voce["ly"]))
	return (livello["inizio"] as Vector2) + Vector2(48, 0) if anche_altrove else Vector2.INF


func _crea_giocatore(dove: Vector2 = INIZIO) -> void:
	giocatore = Giocatore.new()
	giocatore.position = dove
	giocatore.add_to_group("giocatore")
	add_child(giocatore)
	giocatore.limiti(Rect2i(estensione()))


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

const USCITA_PROVA := Vector2(715, 480)   # nella stanza di prova: nella sala della cripta, fra il sarcofago e la cassa
var uscita: Uscita


func _controlla_uscita() -> void:
	# Il varco per il livello dopo: nei livelli costruiti sull'uscita dell'ultima stanza e sempre aperto; nella stanza di
	# prova si apre quando il sogno si quieta (ondate e mid boss superati).
	if uscita == null:
		if livello.is_empty():
			uscita = Uscita.new()
			uscita.position = USCITA_PROVA
			uscita.aperta = false
		elif livello.has("uscita"):
			uscita = Uscita.new()
			uscita.position = livello["uscita"]
			if bool(livello.get("ritorno", false)):
				uscita.ritorno = true   # riga 38: dall'area segreta si torna da dove si è venuti, a boss battuto
				uscita.aperta = false
		else:
			return
		add_child(uscita)
	if not uscita.aperta and uscita.ritorno and not _boss_vivi():
		uscita.apri(true)
		get_tree().call_group("hud", "messaggio", "Il varco si riapre: si torna indietro.", 3.0)
	if not uscita.aperta and sogno_completato and not uscita.ritorno:
		uscita.apri(true)
		get_tree().call_group("hud", "messaggio", "Un varco si apre nel sogno, nella sala della cripta.", 3.5)


func _boss_vivi() -> bool:
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nem := n as Nemico
		if nem != null and nem.stato != Nemico.Stato.MORTO and Boss.e_boss(nem.tipo):
			return true
	return false


func _postazione(tipo: String, dove: Vector2) -> void:
	# Riga 42: le postazioni del rifugio (altare del riposo, la Velata se è stata salvata, tavolo, leggio, portale).
	match tipo:
		"altare":
			var r := Riposo.new()
			r.position = dove
			add_child(r)
		"velata":
			if Npc.salvata() and not Npc.tradita():
				var v := Npc.new()
				v.position = dove
				add_child(v)
		_ when tipo.begins_with("ospite:"):   # riga 46b: una leggenda salvata, ospite del rifugio
			var o := Ospite.new()
			o.id = tipo.trim_prefix("ospite:")
			o.nel_rifugio = true
			o.position = dove
			add_child(o)
		_:
			var p := Postazione.new()
			p.tipo = tipo
			p.position = dove
			add_child(p)
