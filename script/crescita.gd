class_name Crescita
# Riga 28 (fase 7.1): essenza, livelli e statistiche di chi gioca. Livelli e statistiche restano dopo la morte (file a
# parte, mai azzerato); l'essenza non ancora diventata livello si perde morendo e resta dove si è morti (RestoEssenza):
# ritrovata si riprende tutta, oppure si libera il fantasma del Non Narrato, da chiamare quando serve (Fantasma).

const PERCORSO := "user://crescita.cfg"
const STATISTICHE := ["vita", "forza", "agilita", "resistenza", "mente"]
const NOMI := {"vita": "Vita", "forza": "Forza", "agilita": "Agilità", "resistenza": "Resistenza", "mente": "Mente"}
const SPIEGA := {"vita": "un cuore in più ogni due punti", "forza": "colpi più forti", "agilita": "più veloce",
	"resistenza": "meno stamina per arrampicarsi e ancorarsi", "mente": "la magia costa meno"}
const MORTI_RICORDATE := 6

static var livello := 1
static var punti := 0                 # punti da assegnare
static var stat := {"vita": 0, "forza": 0, "agilita": 0, "resistenza": 0, "mente": 0}
static var essenza := 0               # verso il prossimo livello: si perde morendo
static var resto := {}                # l'essenza persa: {"x", "y", "quante", "sogno"} ({} = nessuna)
static var fantasma := 0              # forza del fantasma del Non Narrato tenuto da parte (0 = nessuno)
static var morti_passate: Array = []  # dove si è morti nelle partite passate (per i fantasmi pallidi)
static var percorso := PERCORSO       # le prove ne usano uno a parte
static var _caricata := false


static func costo_livello() -> int:
	return 10 + 6 * (livello - 1)


static func essenza_di(tipo: String, nemesi: bool) -> int:
	# Quanta essenza lascia un nemico: di più i forti e le nemesi (i boss avranno la loro).
	if nemesi:
		return 8
	if tipo in ["bestione", "gigante", "mago", "arpia", "mimic"]:
		return 3
	if tipo in ["pipistrello", "medusa"]:
		return 1
	return 2


static func carica() -> void:
	if _caricata:
		return
	_caricata = true
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, percorso) != OK:
		return
	ripristina_stato(cfg.get_value("crescita", "stato", {}))


static func salva() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("crescita", "stato", stato())
	Salvataggio.scrivi_cfg(cfg, percorso)


static func stato() -> Dictionary:
	carica()
	return {"livello": livello, "punti": punti, "stat": stat.duplicate(), "essenza": essenza, "resto": resto.duplicate(),
			"fantasma": fantasma, "morti_passate": morti_passate.duplicate(true)}


static func ripristina_stato(s: Dictionary) -> void:
	_caricata = true
	livello = int(s.get("livello", 1))
	punti = int(s.get("punti", 0))
	stat = {"vita": 0, "forza": 0, "agilita": 0, "resistenza": 0, "mente": 0}
	for k: String in (s.get("stat", {}) as Dictionary):
		if stat.has(k):
			stat[k] = int(s["stat"][k])
	essenza = int(s.get("essenza", 0))
	resto = (s.get("resto", {}) as Dictionary).duplicate()
	fantasma = int(s.get("fantasma", 0))
	morti_passate = (s.get("morti_passate", []) as Array).duplicate(true)


static func raccogli_essenza(n: int) -> int:
	# Restituisce quanti livelli si sono guadagnati.
	carica()
	essenza += n
	var nuovi := 0
	while essenza >= costo_livello():
		essenza -= costo_livello()
		livello += 1
		punti += 1
		nuovi += 1
	salva()
	return nuovi


static func assegna(chiave: String) -> bool:
	carica()
	if punti <= 0 or not stat.has(chiave):
		return false
	punti -= 1
	stat[chiave] = int(stat[chiave]) + 1
	salva()
	return true


static func morte(dove: Vector2, sogno: int, nella_stanza_di_prova: bool) -> void:
	# L'essenza non spesa resta lì (una sola alla volta, come nei Souls: la vecchia si perde); il punto si ricorda.
	carica()
	if nella_stanza_di_prova:
		morti_passate.append([dove.x, dove.y])
		while morti_passate.size() > MORTI_RICORDATE:
			morti_passate.pop_front()
		resto = {"x": dove.x, "y": dove.y, "quante": essenza, "sogno": sogno} if essenza > 0 else {}
	essenza = 0
	salva()


static func riprendi_resto() -> int:
	var q := int(resto.get("quante", 0))
	resto = {}
	raccogli_essenza(q)
	return q


static func libera_fantasma() -> int:
	var q := int(resto.get("quante", 0))
	resto = {}
	fantasma = maxi(fantasma, q)
	salva()
	return q


static func chiama_fantasma() -> int:
	var q := fantasma
	fantasma = 0
	salva()
	return q


# Effetti delle statistiche (piccoli: la crescita è lenta).
static func bonus_vita() -> int:
	carica()
	return int(stat["vita"]) / 2


static func moltiplicatore_danno() -> float:
	carica()
	return 1.0 + 0.1 * int(stat["forza"])


static func moltiplicatore_velocita() -> float:
	carica()
	return 1.0 + 0.03 * int(stat["agilita"])


static func risparmio_stamina() -> float:
	carica()
	return clampf(1.0 - 0.05 * int(stat["resistenza"]), 0.5, 1.0)


static func risparmio_magia() -> float:
	carica()
	return clampf(1.0 - 0.05 * int(stat["mente"]), 0.5, 1.0)
