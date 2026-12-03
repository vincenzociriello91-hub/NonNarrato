extends Node
# Riconosce il dispositivo su cui gira il gioco, sceglie il livello di qualità
# e lo abbassa da solo se il dispositivo scalda, se il gioco va a scatti o se il telefono
# è in risparmio energetico (o nella modalità gioco "batteria" di Android).
# Sul telefono il plugin legge memoria, processore, versione di Android, classe di prestazioni,
# spazio libero e sensori (infoDispositivo) e lo stato dell'energia (statoEnergia).
# Regola fissa: la salute del dispositivo viene prima della grafica.

signal profilo_cambiato
signal audio_cambiato

const ALTEZZA_BASE := 360
const LIVELLI: Array[String] = ["bassa", "media", "alta", "ultra"]
const PROFILI := {
	# Ombre delle torce: le ombre del motore facevano strisce scure fino al soffitto (Vincenzo, 26/11/2026) e furono
	# spente; dalla 0.1.32 le fa il materiale del muro, corte e sfumate (Effetti.materiale_muro): "luci_con_ombra" 0/1.
	# I corpi hanno ombre corte e sfumate (Ombra): "ombre_corpi" = quante luci danno la sagoma (0 = solo la macchia).
	# "figure" (0.1.37): personaggi e nemici in doppia definizione, con il mondo disegnato al doppio (vedi densita_figure).
	# "campo_largo" (0.1.43): la telecamera da regista allarga l'inquadratura nei saloni alti (solo con le figure doppie).
	# "hdr" (riga 56c): con Forward+ il mondo si disegna in HDR (luci oltre il bianco) col bagliore del motore.
	"bassa": {"luci_con_ombra": 0, "ombre_corpi": 0, "ombre_morbide": false, "luci_doppie": false, "particelle": 0.4, "nebbia": false, "figura_normali": false, "bagliore": 0, "raggi": false, "toni": false, "figure": true, "campo_largo": false, "riflessi": false, "sfondo_3d": false, "hdr": false, "stanze_vicine": 1},
	"media": {"luci_con_ombra": 1, "ombre_corpi": 1, "ombre_morbide": false, "luci_doppie": true, "particelle": 0.7, "nebbia": true, "figura_normali": true, "bagliore": 1, "raggi": true, "toni": true, "figure": true, "campo_largo": false, "riflessi": true, "sfondo_3d": false, "hdr": false, "stanze_vicine": 1},
	"alta": {"luci_con_ombra": 1, "ombre_corpi": 2, "ombre_morbide": true, "luci_doppie": true, "particelle": 1.0, "nebbia": true, "figura_normali": true, "bagliore": 1, "raggi": true, "toni": true, "figure": true, "campo_largo": true, "riflessi": true, "sfondo_3d": false, "hdr": true, "stanze_vicine": 1},   # misura del bot sul Pixel, 0.1.126 (issue #27): sfondo 3D 59 -> 45 FPS, di serie solo in ultra; HDR 59,4 -> 59,2, acceso
	# Ultra (0.1.36): solo per i telefoni più potenti del Pixel 8 Pro (il più debole su cui tutto deve girare bene in "alta").
	"ultra": {"luci_con_ombra": 1, "ombre_corpi": 2, "ombre_morbide": true, "luci_doppie": true, "particelle": 1.4, "nebbia": true, "figura_normali": true, "bagliore": 2, "raggi": true, "toni": true, "figure": true, "campo_largo": true, "riflessi": true, "sfondo_3d": true, "hdr": true, "stanze_vicine": 2},
}
# Grafica da "ultra": più potente di quella del Pixel 8 Pro (Mali-G715), con molta memoria.
# Schede dei telefoni di punta dal 2024 (Snapdragon 8 Gen 3 e successivi, Dimensity 9300 e successivi, Exynos 2500 e
# 2600, Tensor G5). shortcut: nomi commerciali, la sigla esatta che danno i driver di Mali-G1, Xclipse 9x0 e PowerVR non
# l'abbiamo vista su un telefono vero; per chi sfugge resta la classe di prestazioni di Android (CLASSE_ULTRA).
const GPU_ULTRA: Array[String] = ["adreno (tm) 75", "adreno 75", "adreno (tm) 8", "adreno 8", "immortalis-g72",
		"immortalis-g92", "immortalis-g93", "mali-g1", "mali-g2", "xclipse 95", "xclipse 96", "xclipse 97", "dxt-48",
		"powervr d"]
# Classe di prestazioni di Android dei telefoni usciti con Android 15 o successivo (il Pixel 8 Pro dichiara 34).
const CLASSE_ULTRA := 35
const GPU_FORTI: Array[String] = [
	"adreno (tm) 7", "adreno (tm) 8", "adreno 7", "adreno 8", "immortalis",
	"mali-g71", "mali-g72", "mali-g78", "mali-g9", "mali-g1", "mali-g2", "xclipse 9", "powervr d", "dxt-",
	"apple", "nvidia", "geforce", "radeon rx",
]
# Nomi commerciali dei processori più comuni (Android dà solo la sigla).
const NOMI_PROCESSORI := {
	"SM8750": "Snapdragon 8 Elite", "SM8650": "Snapdragon 8 Gen 3", "SM8635": "Snapdragon 8s Gen 3",
	"SM8550": "Snapdragon 8 Gen 2", "SM8475": "Snapdragon 8+ Gen 1", "SM8450": "Snapdragon 8 Gen 1",
	"SM8350": "Snapdragon 888", "SM8250": "Snapdragon 865", "SM7675": "Snapdragon 7+ Gen 3",
	"SM7550": "Snapdragon 7 Gen 3", "SM6450": "Snapdragon 6 Gen 1",
	"GS101": "Google Tensor", "GS201": "Google Tensor G2", "ZUMA": "Google Tensor G3", "ZUMAPRO": "Google Tensor G4",
	"GS301": "Google Tensor G3", "GS401": "Google Tensor G4", "LAGUNA": "Google Tensor G5",
}
const MODI_GIOCO := {0: "non disponibile", 1: "normale", 2: "prestazioni", 3: "batteria", 4: "personalizzata"}
const SEGNO_JNI := "user://lettura_android_in_corso"
const SEGNO_FREQUENZA := "user://frequenza_in_corso"
const TASTO_COLPO_MM := 13.0      # diametro voluto del tasto principale a schermo

var info := {}
var livello_consigliato := "media"
var livello := "media"
var profilo := {}
var fps_obiettivo := 60
var stato_termico := -1          # 0 nessuno ... 6 spegnimento; -1 = non disponibile
var margine_termico := -1.0      # 1.0 = soglia "grave"; -1 = non disponibile
var batteria := -1
var in_carica := false
const BATTERIA_BASSA := 15        # riga 23: sotto questa carica (e non in carica) si risparmia come col risparmio energetico
var riduzione_caldo := 0
var riduzione_scatti := 0
var letture_android := false
var forzato := ""                # livello imposto da riga di comando (prove)
var in_prova := false
var bot_attivo := false          # mentre gioca il bot la qualità non si adatta da sola (misure pulite)
var bot_invincibile := false     # riga 48a: modalità invincibile solo per il bot (se non riesce a finire la partita)
var sdk := 0                     # livello delle API di Android (0 = non Android)

var _frequenza_chiesta := 0
var _esito_frequenza := ""
var plugin: Object = null        # plugin Android di NonNarrato (vedi android_plugin/), se c'è
var avvio_bot := ""              # extra "nonnarrato_bot" dell'avvio Android: "partita" o "intero" (issue #13)
var modi_schermo: Array = []     # [{id, w, h, hz}] letti da Android
var modo_attuale := 0
var hdr := false
var uscita_audio := ""           # altoparlante, cuffie, bluetooth, usb, hdmi, altro ("" = non si sa)
var suoneria := -1               # 0 silenzioso, 1 vibrazione, 2 normale, -1 non si sa
var _modo_chiesto := -1
var risparmio_energetico := -1   # 1 = attivo, 0 = no, -1 = non si sa
var modalita_gioco := 0          # vedi MODI_GIOCO
var riduzione_energia := 0       # 1 = risparmio energetico o modalità "batteria": qualità e FPS più bassi
var motivo_consiglio := ""       # perché il gioco ha scelto quel livello (si legge nel menu)

var _tempo := 0.0
var _fotogrammi := 0
var _finestre_lente := 0
var _attesa_iniziale := 8.0
var _fps_prima_di_ridurre := 0.0
var _finestre_di_verifica := 0
var _adattamento_fermo := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--qualita="):
			forzato = arg.trim_prefix("--qualita=")
		elif arg == "--prova":
			in_prova = true
	_leggi_hardware()
	if Engine.has_singleton("NonNarratoAndroid"):
		plugin = Engine.get_singleton("NonNarratoAndroid")
	_prepara_letture_android()
	_leggi_android()
	var scelta := consiglia_da(info)
	livello_consigliato = scelta[0]
	motivo_consiglio = scelta[1]
	# Revisione 62 (06 C-14): solo grafica e schermo cambiano il profilo (volume o opacità dell'HUD no).
	Impostazioni.cambiata.connect(func(chiave: String) -> void:
		if chiave.begins_with("grafica/") or chiave.begins_with("schermo/"):
			applica())
	applica()
	var timer := Timer.new()
	timer.wait_time = 8.0
	timer.autostart = true
	timer.timeout.connect(_controllo_periodico)
	add_child(timer)


func _leggi_hardware() -> void:
	var memoria := OS.get_memory_info()
	var ram: int = int(memoria.get("physical", -1))
	var schermo := DisplayServer.screen_get_size()
	var sicura := DisplayServer.get_display_safe_area()
	var ritagli: Array = []
	for r: Rect2 in DisplayServer.get_display_cutouts():
		ritagli.append([int(r.position.x), int(r.position.y), int(r.size.x), int(r.size.y)])
	info = {
		"sistema": OS.get_name(),
		"distribuzione": OS.get_distribution_name(),
		"versione_sistema": OS.get_version(),
		"modello": OS.get_model_name(),
		"processore": OS.get_processor_name(),
		"core": OS.get_processor_count(),
		"ram_mb": int(ram / 1048576.0) if ram > 0 else -1,
		"gpu": RenderingServer.get_video_adapter_name(),
		"gpu_produttore": RenderingServer.get_video_adapter_vendor(),
		"gpu_api": RenderingServer.get_video_adapter_api_version(),
		"renderer": RenderingServer.get_current_rendering_method(),
		"driver_grafico": RenderingServer.get_current_rendering_driver_name(),
		"schermo": [schermo.x, schermo.y],
		"dpi": DisplayServer.screen_get_dpi(),
		"hz": _frequenza_schermo(),
		"touch": DisplayServer.is_touchscreen_available(),
		"area_sicura": [sicura.position.x, sicura.position.y, sicura.size.x, sicura.size.y],
		"ritagli": ritagli,
		"lingua": OS.get_locale_language(),
	}


func _frequenza_schermo() -> float:
	# Alcuni sistemi non la dichiarano: in quel caso -1.
	var hz := DisplayServer.screen_get_refresh_rate()
	if not is_finite(hz) or hz <= 0.0:
		return -1.0
	return snappedf(hz, 0.1)


func _prepara_letture_android() -> void:
	# Batteria e temperatura si leggono parlando direttamente con Android.
	# Se una lettura non finisce (il gioco si è chiuso a metà), al riavvio non riprovo.
	letture_android = false
	if OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	if segno_valido(SEGNO_JNI):
		info["letture_android"] = "saltate: la volta scorsa non sono finite"
		return
	letture_android = true
	info["letture_android"] = "attive"


const LETTURA_LENTA_MS := 12.0   # sopra, la lettura periodica entra nel rapporto con il tempo di ogni sua parte


func _leggi_android() -> void:
	if not letture_android:
		return
	# 62e (rapporto del Pixel 0.1.140): scatti di 63-114 ms ogni 8 s, il ritmo di questa lettura. Si misura ogni parte
	# (file-segnale, chiamate Java, plugin) prima di correggere: il prossimo rapporto dice quale pesa.
	var t0 := Time.get_ticks_usec()
	scrivi_segno(SEGNO_JNI)
	var t1 := Time.get_ticks_usec()
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var attivita: Variant = runtime.call("getActivity")
	if attivita != null:
		if sdk == 0:
			var versione: Variant = JavaClassWrapper.wrap("android.os.Build$VERSION").get("SDK_INT")
			sdk = versione if typeof(versione) == TYPE_INT else 0
			info["sdk"] = sdk
		var gestore_batteria: Variant = attivita.call("getSystemService", "batterymanager")
		if gestore_batteria != null:
			var carica: Variant = gestore_batteria.call("getIntProperty", 4)  # BATTERY_PROPERTY_CAPACITY
			if typeof(carica) == TYPE_INT:
				batteria = carica
			var carica_ora: Variant = gestore_batteria.call("isCharging")
			if typeof(carica_ora) == TYPE_BOOL:
				in_carica = carica_ora
		if not info.has("poca_memoria"):
			# Android dichiara da sé se il dispositivo è "a poca memoria".
			var gestore_attivita: Variant = attivita.call("getSystemService", "activity")
			if gestore_attivita != null:
				var poca: Variant = gestore_attivita.call("isLowRamDevice")
				info["poca_memoria"] = poca if typeof(poca) == TYPE_BOOL else false
		var gestore_energia: Variant = attivita.call("getSystemService", "power")
		if gestore_energia != null and sdk >= 29:
			var stato: Variant = gestore_energia.call("getCurrentThermalStatus")
			if typeof(stato) == TYPE_INT:
				stato_termico = stato
			if sdk >= 30:
				var margine: Variant = gestore_energia.call("getThermalHeadroom", 0)
				if typeof(margine) == TYPE_FLOAT and not is_nan(margine):
					margine_termico = margine
	var t2 := Time.get_ticks_usec()
	if plugin != null:
		_leggi_plugin()
	var t3 := Time.get_ticks_usec()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SEGNO_JNI))
	var parti := {"segno": (t1 - t0) / 1000.0, "java": (t2 - t1) / 1000.0, "plugin": (t3 - t2) / 1000.0,
			"togli_segno": (Time.get_ticks_usec() - t3) / 1000.0}
	var totale: float = parti.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	info["lettura_android_ms_max"] = maxf(float(info.get("lettura_android_ms_max", 0.0)), snappedf(totale, 0.1))
	if totale > LETTURA_LENTA_MS:
		for k: String in parti:
			parti[k] = snappedf(parti[k], 0.1)
		_evento("lettura_android_lenta", parti)


func _leggi_plugin() -> void:
	# Modi dello schermo (una volta sola), uscita del suono e suoneria (a ogni controllo).
	if modi_schermo.is_empty():
		var testo := String(plugin.call("modiSchermo"))
		var parti := testo.split("|")
		for voce in parti[0].split(";", false):
			var v := voce.split(",")
			if v.size() == 4:
				modi_schermo.append({"id": v[0].to_int(), "w": v[1].to_int(), "h": v[2].to_int(), "hz": snappedf(v[3].to_float(), 0.1)})
		if parti.size() >= 3:
			modo_attuale = parti[1].to_int()
			hdr = parti[2] == "1"
		info["modi_schermo"] = modi_schermo
		info["hdr"] = hdr
		info["installatore"] = String(plugin.call("installatore"))
		avvio_bot = String(plugin.call("avvioBot"))   # am start ... --es nonnarrato_bot partita (issue #13)
		_unisci_info(String(plugin.call("infoDispositivo")))
	var energia := String(plugin.call("statoEnergia")).split("|")
	if energia.size() == 2:
		aggiorna_energia(energia[0].to_int(), energia[1].to_int())
	var uscita := String(plugin.call("uscitaAudio"))
	var squillo := int(plugin.call("suoneria"))
	if uscita != uscita_audio or squillo != suoneria:
		var prima := uscita_audio
		uscita_audio = uscita
		suoneria = squillo
		info["uscita_audio"] = uscita
		if prima != "":
			_evento("uscita_audio", {"uscita": uscita, "suoneria": squillo})
		audio_cambiato.emit()


func _unisci_info(testo: String) -> void:
	# Quello che legge il plugin prende il posto dei valori vuoti di Godot (memoria, processore).
	var dati: Variant = JSON.parse_string(testo)
	if typeof(dati) != TYPE_DICTIONARY:
		info["info_plugin"] = "illeggibile"
		return
	var d: Dictionary = dati
	for chiave: String in d:
		if chiave in ["modello", "core"]:
			continue
		info[chiave] = d[chiave]
	if int(d.get("core", 0)) > 0:
		info["core"] = int(d["core"])
	if String(d.get("modello", "")) != "":
		info["modello"] = "%s %s" % [String(d.get("produttore", "")).capitalize(), d["modello"]]
	info["ram_mb"] = int(d.get("ram_mb", info.get("ram_mb", -1)))
	info["processore"] = nome_processore(d)
	info["versione_sistema"] = "Android %s" % d.get("android", "?")
	var scelta := consiglia_da(info)
	livello_consigliato = scelta[0]
	motivo_consiglio = scelta[1]


static func nome_processore(d: Dictionary) -> String:
	var sigla := String(d.get("soc_modello", "")).strip_edges()
	if sigla == "" or sigla == "unknown":
		sigla = String(d.get("hardware", "")).strip_edges()
	var nome: String = NOMI_PROCESSORI.get(sigla.to_upper(), "")
	var produttore := String(d.get("soc_produttore", "")).strip_edges()
	if nome != "":
		return "%s (%s)" % [nome, sigla]
	if produttore != "" and produttore.to_lower() != "unknown":
		return "%s %s" % [produttore, sigla]
	return sigla


static func consiglia_da(dati: Dictionary) -> Array:
	# [livello, motivo]. Poca memoria o pochi core: bassa. Grafica forte (o classe di prestazioni alta di
	# Android) con memoria sufficiente: alta. Il resto: media.
	var gpu := String(dati.get("gpu", "")).to_lower()
	var ram: int = int(dati.get("ram_mb", -1))
	var core: int = int(dati.get("core", 4))
	var classe: int = int(dati.get("classe_prestazioni", 0))
	if dati.get("poca_memoria", false):
		return ["bassa", "Android lo dichiara un dispositivo a poca memoria"]
	if ram > 0 and ram < 3500:
		return ["bassa", "memoria di %.1f GB" % (ram / 1024.0)]
	if core <= 4:
		return ["bassa", "%d core" % core]
	var memoria_ok := ram < 0 or ram >= 5500
	for chiave in GPU_ULTRA:
		if gpu.contains(chiave) and ram >= 11000:
			return ["ultra", "grafica molto potente (%s), %.0f GB" % [dati.get("gpu", "?"), ram / 1024.0]]
	if classe >= CLASSE_ULTRA and ram >= 11000:
		return ["ultra", "Android lo dichiara di classe prestazioni %d, %.0f GB" % [classe, ram / 1024.0]]
	for chiave in GPU_FORTI:
		if gpu.contains(chiave) and memoria_ok:
			return ["alta", "grafica potente (%s)%s" % [dati.get("gpu", "?"), (", %.0f GB" % (ram / 1024.0)) if ram > 0 else ""]]
	if classe >= 33 and memoria_ok:
		return ["alta", "Android lo dichiara di classe prestazioni %d" % classe]
	return ["media", "dispositivo di fascia media"]


static func energia_da(risparmio: int, modo: int, carica: int, caricando: bool) -> int:
	# 1 = si risparmia: risparmio energetico, modalità gioco "batteria" o batteria sotto BATTERIA_BASSA senza caricatore.
	# La modalità "prestazioni" scelta per il gioco vince su tutto.
	if modo == 2:
		return 0
	if risparmio == 1 or modo == 3:
		return 1
	if carica >= 0 and carica <= BATTERIA_BASSA and not caricando:
		return 1
	return 0


func aggiorna_energia(risparmio: int, modo: int) -> void:
	# Risparmio energetico o modalità gioco "batteria": un livello in meno e 30 FPS (solo con le scelte
	# automatiche). La modalità "prestazioni" scelta per il gioco vince sul risparmio.
	var nuova := energia_da(risparmio, modo, batteria, in_carica)
	var cambiato := risparmio != risparmio_energetico or modo != modalita_gioco
	risparmio_energetico = risparmio
	modalita_gioco = modo
	info["risparmio_energetico"] = risparmio
	info["modalita_gioco"] = MODI_GIOCO.get(modo, str(modo))
	if nuova != riduzione_energia:
		riduzione_energia = nuova
		_evento("energia", {"risparmio": risparmio, "modalita_gioco": info["modalita_gioco"], "riduzione": nuova})
		applica()
	elif cambiato:
		profilo_cambiato.emit()


func applica() -> void:
	var scelta: String = Impostazioni.leggi("grafica/qualita")
	if forzato != "":
		scelta = forzato
	var automatica := scelta == "auto"
	var indice := LIVELLI.find(livello_consigliato if automatica else scelta)
	if indice < 0:
		indice = 1
	# Il caldo abbassa sempre la qualità; gli scatti solo se la scelta è automatica.
	indice -= riduzione_caldo
	if automatica:
		indice -= riduzione_scatti + riduzione_energia
	livello = LIVELLI[maxi(0, indice)]
	profilo = (PROFILI[livello] as Dictionary).duplicate()
	profilo["primo_piano"] = livello != "bassa"
	profilo["atlante_ombre"] = 2048 if livello in ["alta", "ultra"] else 1024
	# Dettagli scelti a mano (-1 = come il livello). Il caldo vince sempre: con il dispositivo caldo
	# le ombre scelte a mano si riducono comunque.
	var scelti := {
		"luci_con_ombra": int(Impostazioni.leggi("grafica/luci_ombra")),
		"ombre_corpi": int(Impostazioni.leggi("grafica/ombre_corpi")),
		"ombre_morbide": int(Impostazioni.leggi("grafica/ombre_morbide")),
		"luci_doppie": int(Impostazioni.leggi("grafica/luci_doppie")),
		"figura_normali": int(Impostazioni.leggi("grafica/normali_figura")),
		"nebbia": int(Impostazioni.leggi("grafica/nebbia")),
		"primo_piano": int(Impostazioni.leggi("grafica/primo_piano")),
		"atlante_ombre": int(Impostazioni.leggi("grafica/atlante_ombre")),
		"bagliore": int(Impostazioni.leggi("grafica/bagliore")),
		"raggi": int(Impostazioni.leggi("grafica/raggi")),
		"riflessi": int(Impostazioni.leggi("grafica/riflessi")),
		"sfondo_3d": int(Impostazioni.leggi("grafica/sfondo_3d")),
		"hdr": int(Impostazioni.leggi("grafica/hdr")),
		"toni": int(Impostazioni.leggi("grafica/toni")),
		"figure": int(Impostazioni.leggi("grafica/figure")),
	}
	for chiave: String in scelti:
		var v: int = scelti[chiave]
		if v < 0:
			continue
		if chiave in ["luci_con_ombra", "ombre_corpi", "atlante_ombre", "bagliore"]:
			profilo[chiave] = mini(v, 1) if chiave == "luci_con_ombra" else v
		else:
			profilo[chiave] = v == 1
	var particelle: float = Impostazioni.leggi("grafica/particelle")
	if particelle > 0.0:
		profilo["particelle"] = particelle
	if riduzione_caldo > 0:
		profilo["luci_con_ombra"] = mini(int(profilo["luci_con_ombra"]), 2 - mini(riduzione_caldo, 2))
		profilo["ombre_corpi"] = mini(int(profilo["ombre_corpi"]), 2 - mini(riduzione_caldo, 2))
		profilo["particelle"] = minf(float(profilo["particelle"]), 0.7 if riduzione_caldo == 1 else 0.4)
		profilo["bagliore"] = mini(int(profilo["bagliore"]), 2 - mini(riduzione_caldo, 2))
		profilo["raggi"] = bool(profilo["raggi"]) and riduzione_caldo < 2
		profilo["riflessi"] = bool(profilo.get("riflessi", true)) and riduzione_caldo < 2
		profilo["sfondo_3d"] = false   # riga 56b: la scena 3D lontana costa: col caldo tornano gli strati 2D
		profilo["hdr"] = false   # riga 56c: la luce HDR e il bagliore del motore costano: col caldo torna il bagliore a mano
		profilo["figure"] = false   # il mondo al doppio costa: col caldo si torna alla definizione normale
		profilo["campo_largo"] = false   # e la telecamera larga con lui (vedi Regia)
	profilo["palette"] = Impostazioni.leggi("grafica/palette")
	RenderingServer.canvas_set_shadow_texture_size(int(profilo["atlante_ombre"]))
	var limite: int = Impostazioni.leggi("grafica/limite_fps")
	fps_obiettivo = limite if limite > 0 else fps_consigliati()
	if limite <= 0 and riduzione_energia > 0:
		fps_obiettivo = 30   # risparmio energetico: il telefono va trattato con riguardo
	if riduzione_caldo >= 2:
		fps_obiettivo = mini(fps_obiettivo, 30)
	elif riduzione_caldo == 1:
		fps_obiettivo = mini(fps_obiettivo, 60)
	if not in_prova:
		Engine.max_fps = fps_obiettivo
		_applica_schermo()
	_richiedi_frequenza.call_deferred()
	profilo_cambiato.emit()


func _applica_schermo() -> void:
	# V-Sync, orientamento, schermo sempre acceso e, se scelto, un modo dello schermo (risoluzione e Hz).
	var vsync: bool = Impostazioni.leggi("schermo/vsync")
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	DisplayServer.screen_set_keep_on(Impostazioni.leggi("schermo/sempre_acceso"))
	if OS.get_name() == "Android":
		var verso: String = Impostazioni.leggi("schermo/orientamento")
		var orientamento := DisplayServer.SCREEN_SENSOR_LANDSCAPE
		if verso == "normale":
			orientamento = DisplayServer.SCREEN_LANDSCAPE
		elif verso == "capovolto":
			orientamento = DisplayServer.SCREEN_REVERSE_LANDSCAPE
		DisplayServer.screen_set_orientation(orientamento)
	var modo: int = Impostazioni.leggi("schermo/modo")
	if plugin != null and letture_android and modo != _modo_chiesto and (modo > 0 or _modo_chiesto > 0):
		var hz := 0.0
		for m: Dictionary in modi_schermo:
			if int(m["id"]) == modo:
				hz = float(m["hz"])
		plugin.call("chiediModo", modo, hz)
		_modo_chiesto = modo
		_evento("modo_schermo", {"modo": modo, "hz": hz})


func fps_consigliati() -> int:
	# Riga 61: in "ultra" tutto al massimo, anche la frequenza (la più alta che lo schermo regge, fino a 120); negli altri
	# livelli 60. Il risparmio energetico e il caldo la abbassano comunque (vedi applica).
	if livello != "ultra":
		return 60
	var migliore := 60
	for f: int in fps_possibili():
		if f <= 120:
			migliore = maxi(migliore, f)
	return migliore


func fps_possibili() -> Array[int]:
	# Limiti di FPS che lo schermo regge davvero (30 e 60 sempre, 90 e 120 solo se il pannello li ha).
	var massimo := 60.0
	for m: Dictionary in modi_schermo:
		massimo = maxf(massimo, float(m["hz"]))
	var hz_info: float = info.get("hz", 60.0)
	massimo = maxf(massimo, hz_info)
	var elenco: Array[int] = [30, 60]
	for f in [90, 120, 144]:
		if massimo >= f - 1.0:
			elenco.append(f)
	return elenco


func risoluzioni_schermo() -> Array:
	# Una voce per ogni risoluzione del pannello, con la frequenza più alta: [{id, w, h, hz}].
	var per_dimensione := {}
	for m: Dictionary in modi_schermo:
		var chiave := "%dx%d" % [int(m["w"]), int(m["h"])]
		if not per_dimensione.has(chiave) or float(m["hz"]) > float(per_dimensione[chiave]["hz"]):
			per_dimensione[chiave] = m
	var elenco: Array = per_dimensione.values()
	elenco.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["w"]) * int(a["h"]) > int(b["w"]) * int(b["h"]))
	return elenco


# Controllo da capo (issue #28): in secondo piano Android toglie la superficie dello schermo; un disegno partito in quel
# momento dà l'errore Vulkan "swap_chain_resize". Il disegno si ferma alla pausa dell'app e riparte al ritorno (anche al
# ritorno del fuoco, per non restare mai a schermo nero). La logica del gioco continua (es. l'aggiornamento che scarica).
var ferma_disegno_in_pausa := OS.get_name() == "Android"
var disegno_fermo := false


func _notification(cosa: int) -> void:
	if ferma_disegno_in_pausa:
		if cosa == NOTIFICATION_APPLICATION_PAUSED and not disegno_fermo:
			disegno_fermo = true
			RenderingServer.render_loop_enabled = false
		elif cosa in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN] and disegno_fermo:
			disegno_fermo = false
			RenderingServer.render_loop_enabled = true
	if cosa == NOTIFICATION_APPLICATION_RESUMED and _frequenza_chiesta > 0:
		# Tornando dal secondo piano Android può aver rifatto la superficie: richiedo di nuovo.
		_frequenza_chiesta = 0
		get_tree().create_timer(1.0).timeout.connect(_richiedi_frequenza)


# ------------------------------------------------------------------ frequenza dello schermo

func _richiedi_frequenza() -> void:
	# Su Android 15 e successivi (Pixel compresi) i giochi restano a 60 Hz finché non chiedono di più.
	# La richiesta parte solo se l'utente ha scelto più di 60 FPS, o per tornare a 60 dopo averne chiesti di più.
	if not letture_android or sdk < 30:
		return
	if fps_obiettivo == _frequenza_chiesta or (fps_obiettivo <= 60 and _frequenza_chiesta == 0):
		return
	if segno_valido(SEGNO_FREQUENZA):
		info["frequenza"] = "saltata: la volta scorsa la richiesta non è finita"
		return
	var runtime: Object = Engine.get_singleton("AndroidRuntime")
	var attivita: Variant = runtime.call("getActivity")
	if attivita == null:
		return
	scrivi_segno(SEGNO_FREQUENZA)
	_frequenza_chiesta = fps_obiettivo
	_esito_frequenza = ""
	var hz := float(fps_obiettivo)
	var livello_api := sdk
	# Le viste di Android si toccano solo dal loro thread: la richiesta passa da runOnUiThread.
	var lavoro := func() -> void:
		_esito_frequenza = _imposta_frequenza(attivita, hz, livello_api)
		_togli_segno_frequenza.call_deferred()   # revisione 62 (06 C-13): finita la richiesta il segno si toglie subito
	attivita.call("runOnUiThread", runtime.call("createRunnableFromGodotCallable", lavoro))
	get_tree().create_timer(2.5).timeout.connect(_dopo_frequenza)


static func _imposta_frequenza(attivita: Variant, hz: float, livello_api: int) -> String:
	var finestra: Variant = attivita.call("getWindow")
	if finestra == null:
		return "finestra non trovata"
	var superficie_vista: Variant = _cerca_superficie(finestra.call("getDecorView"), 0)
	if superficie_vista == null:
		return "superficie non trovata"
	var contenitore: Variant = superficie_vista.call("getHolder")
	var superficie: Variant = contenitore.call("getSurface") if contenitore != null else null
	if superficie == null:
		return "superficie non pronta"
	if livello_api >= 31:
		superficie.call("setFrameRate", hz, 0, 1)  # compatibilità predefinita, cambio sempre permesso
	else:
		superficie.call("setFrameRate", hz, 0)
	var errore: Variant = JavaClassWrapper.get_exception()
	if errore != null:
		return "errore: " + str(errore.call("toString")).left(200)
	return "chiesti %d Hz" % int(hz)


static func _cerca_superficie(vista: Variant, profondita: int) -> Variant:
	if vista == null or profondita > 8:
		return null
	if vista.has_java_method("getHolder"):
		return vista
	if not vista.has_java_method("getChildCount"):
		return null
	var quanti: Variant = vista.call("getChildCount")
	if typeof(quanti) != TYPE_INT:
		return null
	for i in quanti:
		var trovata: Variant = _cerca_superficie(vista.call("getChildAt", i), profondita + 1)
		if trovata != null:
			return trovata
	return null


static func scrivi_segno(percorso: String) -> void:
	# File-segnale di una lettura da Android: dice la versione del gioco. Se il gioco si chiude a metà, al riavvio quella
	# lettura si salta; con una versione nuova (un aggiornamento) si riprova (revisione 62, 06 C-13).
	var segno := FileAccess.open(percorso, FileAccess.WRITE)
	if segno != null:
		segno.store_string(String(ProjectSettings.get_setting("application/config/version", "?")))
		segno.close()


static func segno_valido(percorso: String) -> bool:
	# Vero se c'è un file-segnale di questa versione (la lettura della volta scorsa non è finita): allora si salta.
	if not FileAccess.file_exists(percorso):
		return false
	if FileAccess.get_file_as_string(percorso).strip_edges() == String(ProjectSettings.get_setting("application/config/version", "?")):
		return true
	DirAccess.remove_absolute(ProjectSettings.globalize_path(percorso))   # segno di una versione vecchia: si riprova
	return false


func _togli_segno_frequenza() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SEGNO_FREQUENZA))


func _dopo_frequenza() -> void:
	_togli_segno_frequenza()
	info["frequenza"] = _esito_frequenza if _esito_frequenza != "" else "nessuna risposta"
	info["hz"] = _frequenza_schermo()
	_evento("frequenza", {"richiesta": _frequenza_chiesta, "esito": info["frequenza"], "hz_schermo": info["hz"]})


# ------------------------------------------------------------------ tasti a schermo

func scala_touch() -> float:
	# Grandezza dei tasti a schermo: quella scelta dall'utente, oppure quella adatta allo schermo.
	var scelta: float = Impostazioni.leggi("controlli/dimensione_touch")
	return scelta if scelta > 0.0 else scala_touch_consigliata()


func scala_touch_consigliata() -> float:
	# Il tasto "Colpo" deve misurare circa 13 mm sul vetro, qualunque sia il telefono.
	var dpi := float(DisplayServer.screen_get_dpi())
	var finestra := Vector2(DisplayServer.window_get_size())
	if dpi <= 0.0 or finestra.y <= 0.0 or not DisplayServer.is_touchscreen_available():
		return 1.0
	var base := Vector2(ProjectSettings.get_setting("display/window/size/viewport_width", 1280),
			ProjectSettings.get_setting("display/window/size/viewport_height", 720))
	var pixel_per_unita := minf(finestra.x / base.x, finestra.y / base.y)
	var mm_per_unita := pixel_per_unita / dpi * 25.4
	var diametro := 92.0 * mm_per_unita
	return clampf(snappedf(TASTO_COLPO_MM / maxf(diametro, 0.1), 0.05), 1.0, 1.6)


func area_di_gioco(finestra: Vector2i) -> Vector2i:
	# Con "16:9" il gioco resta in 16:9 e ai lati (o sopra e sotto) restano bande scure.
	if Impostazioni.leggi("schermo/proporzioni") != "16:9" or finestra.y <= 0:
		return finestra
	var voluto := 16.0 / 9.0
	if float(finestra.x) / float(finestra.y) > voluto:
		return Vector2i(roundi(finestra.y * voluto), finestra.y)
	return Vector2i(finestra.x, roundi(finestra.x / voluto))


func scala_consigliata(area: Vector2i) -> int:
	# Riga 54 (issue #25, scala ×2): il mondo si disegna a metà esatta della risoluzione dello schermo e si ingrandisce ×2.
	# Dove la metà ha almeno 500 righe (Pixel 8 Pro 1344, Odin 1080) i fogli sono a doppia definizione (48 px per unità):
	# un pixel di gioco = 4 pixel dello schermo (Pixel 748×336, Odin 480×270 di gioco = mondo 1496×672 e 960×540).
	# Sugli schermi più piccoli (720p) densità 1: un pixel di gioco = 2 pixel dello schermo.
	return 4 if area.y >= 1000 else (2 if area.y >= 480 else 1)


func scale_possibili(area: Vector2i) -> Array[int]:
	# Scale intere che lasciano fra 240 e 560 righe di gioco (sotto si vede troppo poco, sopra è minuscolo).
	var elenco: Array[int] = []
	for s in range(1, 9):
		var righe := float(area.y) / s
		if righe >= 240.0 and righe <= 560.0:
			elenco.append(s)
	if elenco.is_empty():
		elenco.append(scala_consigliata(area))
	return elenco


func risoluzione_interna(finestra: Vector2i) -> Dictionary:
	# Ogni pixel del gioco occupa un numero intero di pixel dello schermo ("intera"):
	# così la pixel art resta nitida su qualsiasi risoluzione. Con "riempi" il gioco ha sempre 360 righe
	# e la scala non è intera (il filtro di ingrandimento decide come appare).
	# "resa" è la risoluzione a cui si disegna davvero: più bassa con la risoluzione interna sotto il 100%.
	var area := area_di_gioco(finestra)
	var scala := float(scala_consigliata(area))
	if Impostazioni.leggi("schermo/adatta") == "riempi":
		scala = maxf(0.5, float(area.y) / float(ALTEZZA_BASE))
	else:
		var scelta: int = Impostazioni.leggi("schermo/scala")
		if scelta > 0 and scale_possibili(area).has(scelta):
			scala = float(scelta)
	var dimensione := Vector2i(ceili(float(area.x) / scala), ceili(float(area.y) / scala))
	var quota: float = clampf(Impostazioni.leggi("grafica/risoluzione"), 0.25, 1.0)
	# Doppia definizione delle figure (0.1.37): il mondo si disegna al doppio, così una figura col doppio
	# dei pixel si vede intera. Solo se lo schermo ha almeno 2 pixel veri per pixel di gioco e la risoluzione
	# interna è piena (al 50% i pixel in più andrebbero persi).
	var densita := 2 if bool(profilo.get("figure", false)) and scala >= 4.0 and quota >= 1.0 else 1   # riga 54: mondo a metà schermo
	var resa := Vector2i(maxi(1, roundi(dimensione.x * quota * densita)), maxi(1, roundi(dimensione.y * quota * densita)))
	return {"scala": scala, "dimensione": dimensione, "resa": resa, "area": area, "densita": densita}


func _process(delta: float) -> void:
	if _attesa_iniziale > 0.0:
		_attesa_iniziale -= delta
		return
	if in_prova or bot_attivo or _adattamento_fermo or get_tree().paused:
		return
	_tempo += delta
	_fotogrammi += 1
	if _tempo < 4.0:
		return
	var medio := float(_fotogrammi) / _tempo
	_tempo = 0.0
	_fotogrammi = 0
	if _finestre_di_verifica > 0:
		# Ho appena abbassato la qualità: se non è servito, il problema non è la grafica.
		_finestre_di_verifica -= 1
		if _finestre_di_verifica == 0 and medio < _fps_prima_di_ridurre * 1.1:
			riduzione_scatti = maxi(0, riduzione_scatti - 1)
			_adattamento_fermo = true
			_evento("qualita_ripristinata", {"fps_prima": snappedf(_fps_prima_di_ridurre, 0.1), "fps_dopo": snappedf(medio, 0.1)})
			applica()
		return
	var hz: float = info.get("hz", 60.0)
	var atteso := float(fps_obiettivo)
	if hz > 1.0:
		atteso = minf(atteso, hz)
	if medio < atteso * 0.75:
		_finestre_lente += 1
	else:
		_finestre_lente = 0
	if _finestre_lente < 2:
		return
	_finestre_lente = 0
	if Impostazioni.leggi("grafica/qualita") != "auto" or not Impostazioni.leggi("grafica/adattamento") \
			or forzato != "" or LIVELLI.find(livello) <= 0:
		return
	_fps_prima_di_ridurre = medio
	_finestre_di_verifica = 2
	riduzione_scatti += 1
	_evento("qualita_ridotta", {"motivo": "scatti", "fps": snappedf(medio, 0.1)})
	applica()


func _controllo_periodico() -> void:
	if not letture_android:
		return
	_leggi_android()
	var nuova := 0
	if stato_termico >= 3:
		nuova = 2
	elif stato_termico == 2:
		nuova = 1
	var rapporto := get_node_or_null("/root/Rapporto")
	if rapporto != null:
		rapporto.lettura_termica(stato_termico, margine_termico, batteria)
	if nuova != riduzione_caldo:
		riduzione_caldo = nuova
		_evento("termico", {"stato": stato_termico, "margine": snappedf(margine_termico, 0.01), "riduzione": nuova})
		applica()
	aggiorna_energia(risparmio_energetico, modalita_gioco)   # riga 23: la batteria che cala conta come il risparmio


func _evento(tipo: String, dati: Dictionary) -> void:
	var rapporto := get_node_or_null("/root/Rapporto")
	if rapporto != null:
		rapporto.evento(tipo, dati)


func righe_debug() -> PackedStringArray:
	var righe := PackedStringArray()
	righe.append("%s  %s %s" % [info.get("modello", "?"), info.get("distribuzione", ""), info.get("versione_sistema", "")])
	var ram: int = info.get("ram_mb", -1)
	var testo_ram := ("%d MB" % ram) if ram > 0 else "memoria n.d."
	righe.append(("%s  (%d core, %s)" % [info.get("processore", ""), info.get("core", 0), testo_ram]).strip_edges())
	righe.append("%s  [%s/%s]" % [info.get("gpu", "?"), info.get("renderer", "?"), info.get("driver_grafico", "?")])
	var schermo: Array = info.get("schermo", [0, 0])
	righe.append("Schermo %dx%d  %s Hz  %d dpi" % [schermo[0], schermo[1], str(info.get("hz", 0)), info.get("dpi", 0)])
	var termico := "n.d."
	if stato_termico >= 0:
		termico = str(stato_termico)
		if margine_termico >= 0.0:
			termico += " (margine %.2f)" % margine_termico
	righe.append("Qualità %s (consigliata %s)  obiettivo %d FPS%s" % [livello, livello_consigliato, fps_obiettivo,
			"  risparmio energetico" if riduzione_energia > 0 else ""])
	righe.append("Calore %s  batteria %s" % [termico, (str(batteria) + "%") if batteria >= 0 else "n.d."])
	return righe
