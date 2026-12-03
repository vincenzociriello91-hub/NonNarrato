extends Node
# Comandi del gioco: tastiera, controller (integrato o Bluetooth) e tasti a schermo.
# Capisce da solo quale si sta usando e avvisa l'interfaccia quando cambia.

signal modo_cambiato(touch: bool)

const ZONA_MORTA := 0.35

var touch := false           # true = si gioca con i tasti a schermo
var controller := ""         # nome del controller collegato, se c'è
var cambi_modo := 0
var ritmi_chiesti := {}      # nome del ritmo -> quante volte (anche con la vibrazione spenta: serve a prove e rapporto)
var _sequenza := 0           # numero del ritmo in corso: un ritmo nuovo interrompe quello vecchio

# Vibrazione a ritmi (0.1.43): ogni evento ha il suo disegno, [forza 0-1, durata s, pausa dopo s] per passo.
# Colpi leggeri = un tocco corto e debole; pesanti = più lunghi; parata perfetta = doppio colpetto;
# esecuzione = tre colpi che crescono e uno lungo.
const RITMI := {
	"colpo_leggero": [[0.3, 0.05, 0.0]],
	"colpo_medio": [[0.5, 0.08, 0.0]],
	"colpo_pesante": [[0.85, 0.07, 0.04], [0.55, 0.12, 0.0]],
	"colpo_caricato": [[0.5, 0.05, 0.04], [1.0, 0.16, 0.05], [0.5, 0.1, 0.0]],
	"carica_piena": [[0.35, 0.04, 0.05], [0.6, 0.06, 0.0]],
	"parata": [[0.45, 0.06, 0.0]],
	"parata_perfetta": [[0.9, 0.04, 0.06], [0.9, 0.04, 0.0]],
	"deviazione": [[0.6, 0.03, 0.05], [0.35, 0.07, 0.0]],
	"esecuzione": [[0.3, 0.05, 0.04], [0.5, 0.06, 0.04], [0.75, 0.08, 0.05], [1.0, 0.22, 0.0]],
	"ferito": [[0.8, 0.2, 0.0]],
	"atterraggio": [[0.2, 0.05, 0.0]],
	"atterraggio_pesante": [[0.55, 0.1, 0.04], [0.3, 0.1, 0.0]],
	"ultimo_nemico": [[0.4, 0.08, 0.07], [0.7, 0.14, 0.08], [0.3, 0.3, 0.0]],
	"morte": [[1.0, 0.25, 0.08], [0.7, 0.4, 0.0]],
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_definisci_azioni()
	_ricorda_predefiniti()
	_carica_comandi()   # riga 45: i comandi riassegnati da chi gioca
	Input.joy_connection_changed.connect(_su_controller)
	var collegati := Input.get_connected_joypads()
	if not collegati.is_empty():
		controller = Input.get_joy_name(collegati[0])
		touch = false
	else:
		touch = DisplayServer.is_touchscreen_available()
	Impostazioni.cambiata.connect(_su_impostazione)
	_applica_zona_morta()
	_applica_modo()


func _su_impostazione(chiave: String) -> void:
	if chiave == "controlli/zona_morta":
		_applica_zona_morta()
	elif chiave == "controlli/modo":
		_applica_modo()


func _applica_zona_morta() -> void:
	var zona: float = clampf(Impostazioni.leggi("controlli/zona_morta"), 0.05, 0.9)
	for nome in ["sinistra", "destra", "su", "giu"]:
		if InputMap.has_action(nome):
			InputMap.action_set_deadzone(nome, zona)


func modo_forzato() -> String:
	# "auto" = si capisce da solo; "touch" o "controller" = scelto nelle impostazioni.
	return String(Impostazioni.leggi("controlli/modo"))


func _applica_modo() -> void:
	var forzato := modo_forzato()
	var nuovo := touch
	if forzato == "touch":
		nuovo = true
	elif forzato == "controller":
		nuovo = false
	if nuovo != touch:
		touch = nuovo
		cambi_modo += 1
		modo_cambiato.emit(touch)


func _definisci_azioni() -> void:
	# Nomi dei pulsanti secondo lo schema Xbox: A=0, B=1, X=2, Y=3.
	_azione("sinistra", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_azione("destra", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_azione("su", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_azione("giu", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_azione("salta", [KEY_SPACE], [JOY_BUTTON_A])
	_azione("attacca", [KEY_J], [JOY_BUTTON_X])
	_azione("rotola", [KEY_K], [JOY_BUTTON_B])
	_azione("schiva", [KEY_L], [JOY_BUTTON_Y])
	_azione("afferra", [KEY_E], [JOY_BUTTON_LEFT_SHOULDER])
	_azione("ancora", [KEY_F], [JOY_BUTTON_LEFT_STICK])   # riga 17: tenuto premuto resiste a correnti, gorghi e reti
	_azione("fantasma", [KEY_G], [JOY_BUTTON_RIGHT_STICK])
	_azione("fiasca", [KEY_R], [JOY_BUTTON_BACK])   # riga 41: la fiasca di cura (riga 45: Back; la croce su era anche "su")   # riga 28: chiama il fantasma del Non Narrato tenuto da parte
	_azione("tira", [KEY_I], [JOY_BUTTON_RIGHT_SHOULDER], JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_azione("cambia_arma", [KEY_Q], [], JOY_AXIS_TRIGGER_LEFT, 1.0)
	_azione("pausa", [KEY_ESCAPE], [JOY_BUTTON_START])
	_azione("debug", [KEY_F3], [])


func _azione(nome: String, tasti: Array, pulsanti: Array, asse: int = -1, verso: float = 0.0) -> void:
	if not InputMap.has_action(nome):
		InputMap.add_action(nome, ZONA_MORTA)
	for tasto: int in tasti:
		var e := InputEventKey.new()
		e.physical_keycode = tasto as Key
		e.device = -1
		InputMap.action_add_event(nome, e)
	for pulsante: int in pulsanti:
		var e := InputEventJoypadButton.new()
		e.button_index = pulsante as JoyButton
		e.device = -1
		InputMap.action_add_event(nome, e)
	if asse >= 0:
		var e := InputEventJoypadMotion.new()
		e.axis = asse as JoyAxis
		e.axis_value = verso
		e.device = -1
		InputMap.action_add_event(nome, e)


func _input(evento: InputEvent) -> void:
	# Vale l'ultimo comando usato: tocco lo schermo -> tasti a schermo; premo un tasto fisico -> spariscono.
	if modo_forzato() != "auto":
		return
	var nuovo := touch
	if evento is InputEventScreenTouch or evento is InputEventScreenDrag:
		nuovo = true
	elif evento is InputEventJoypadButton:
		nuovo = false
	elif evento is InputEventJoypadMotion:
		if absf((evento as InputEventJoypadMotion).axis_value) > 0.5:
			nuovo = false
	elif evento is InputEventKey and not evento.is_echo():
		nuovo = false
	if nuovo != touch:
		touch = nuovo
		cambi_modo += 1
		modo_cambiato.emit(touch)
		Rapporto.evento("comandi", {"modo": nome_modo()})


func _su_controller(dispositivo: int, collegato: bool) -> void:
	if modo_forzato() != "auto":
		controller = Input.get_joy_name(dispositivo) if collegato else ""
		Rapporto.evento("controller", {"collegato": collegato, "nome": Input.get_joy_name(dispositivo), "guid": Input.get_joy_guid(dispositivo)})
		return
	if collegato:
		controller = Input.get_joy_name(dispositivo)
		if touch:
			touch = false
			cambi_modo += 1
			modo_cambiato.emit(touch)
	else:
		var rimasti := Input.get_connected_joypads()
		controller = Input.get_joy_name(rimasti[0]) if not rimasti.is_empty() else ""
		if rimasti.is_empty() and DisplayServer.is_touchscreen_available() and not touch:
			touch = true
			cambi_modo += 1
			modo_cambiato.emit(touch)
	Rapporto.evento("controller", {"collegato": collegato, "nome": Input.get_joy_name(dispositivo), "guid": Input.get_joy_guid(dispositivo)})


func nome_modo() -> String:
	if touch:
		return "touch"
	return "controller" if controller != "" else "tastiera"


func vibra(forza: float, durata: float) -> void:
	if not Impostazioni.leggi("controlli/vibrazione"):
		return
	forza *= clampf(Impostazioni.leggi("controlli/forza_vibrazione"), 0.1, 1.0)
	if touch:
		Input.vibrate_handheld(int(durata * 1000.0), clampf(forza, 0.05, 1.0))
	else:
		for dispositivo in Input.get_connected_joypads():
			Input.start_joy_vibration(dispositivo, forza * 0.6, forza, durata)


func vibra_ritmo(nome: String) -> void:
	# Un ritmo di RITMI. Si conta sempre (anche a vibrazione spenta: il bot la spegne); suona passo dopo passo
	# con timer che non risentono del rallentatore né della pausa.
	ritmi_chiesti[nome] = int(ritmi_chiesti.get(nome, 0)) + 1
	if not RITMI.has(nome) or not Impostazioni.leggi("controlli/vibrazione"):
		return
	_sequenza += 1
	var mia := _sequenza
	var passi: Array = RITMI[nome]
	for i in passi.size():
		var passo: Array = passi[i]
		vibra(float(passo[0]), float(passo[1]))
		var attesa := float(passo[1]) + float(passo[2])
		if i == passi.size() - 1:
			return
		await get_tree().create_timer(attesa, true, false, true).timeout
		if mia != _sequenza:
			return   # è arrivato un ritmo più recente


func elenco_controller() -> Array:
	var elenco: Array = []
	for dispositivo in Input.get_connected_joypads():
		elenco.append({"id": dispositivo, "nome": Input.get_joy_name(dispositivo), "guid": Input.get_joy_guid(dispositivo)})
	return elenco


# ------------------------------------------------------------------ comandi riassegnabili (riga 45)

const RIASSEGNABILI := ["salta", "attacca", "rotola", "schiva", "afferra", "tira", "cambia_arma", "fiasca", "ancora", "fantasma"]
const NOMI_AZIONI := {"salta": "Salto", "attacca": "Colpo", "rotola": "Rotola", "schiva": "Schiva", "afferra": "Afferra",
	"tira": "Tira", "cambia_arma": "Cambia arma", "fiasca": "Fiasca", "ancora": "Àncora", "fantasma": "Fantasma"}
const NOMI_PULSANTI := {0: "A", 1: "B", 2: "X", 3: "Y", 4: "Back", 5: "Guida", 6: "Start", 7: "Levetta sinistra",
	8: "Levetta destra", 9: "LB", 10: "RB", 11: "Croce su", 12: "Croce giù", 13: "Croce sinistra", 14: "Croce destra"}
var _predefiniti := {}


func _ricorda_predefiniti() -> void:
	for azione: String in RIASSEGNABILI:
		_predefiniti[azione] = InputMap.action_get_events(azione).duplicate()


func tasto_di(azione: String, del_controller: bool) -> String:
	for e: InputEvent in InputMap.action_get_events(azione):
		if del_controller and e is InputEventJoypadButton:
			return String(NOMI_PULSANTI.get((e as InputEventJoypadButton).button_index, "Pulsante %d" % (e as InputEventJoypadButton).button_index))
		if not del_controller and e is InputEventKey:
			return OS.get_keycode_string((e as InputEventKey).physical_keycode)
	return "—"


func riassegna(azione: String, evento: InputEvent) -> bool:
	# Un tasto (o pulsante) nuovo per l'azione; se era di un'altra azione riassegnabile, quella prende il vecchio.
	if not RIASSEGNABILI.has(azione) or not (evento is InputEventKey or evento is InputEventJoypadButton):
		return false
	var nuovo: InputEvent
	if evento is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = (evento as InputEventKey).physical_keycode if (evento as InputEventKey).physical_keycode != 0 else (evento as InputEventKey).keycode
		k.device = -1
		nuovo = k
	else:
		var b := InputEventJoypadButton.new()
		b.button_index = (evento as InputEventJoypadButton).button_index
		b.device = -1
		nuovo = b
	if usato_altrove(nuovo):
		return false   # revisione 62 (07 C-04): movimento, pausa e debug non si regalano a un'altra azione
	var vecchio: InputEvent = null
	for e: InputEvent in InputMap.action_get_events(azione):
		if e.get_class() == nuovo.get_class():
			vecchio = e
			InputMap.action_erase_event(azione, e)
	for altra: String in RIASSEGNABILI:
		if altra == azione:
			continue
		for e: InputEvent in InputMap.action_get_events(altra):
			if _uguali(e, nuovo):
				InputMap.action_erase_event(altra, e)
				if vecchio != null:
					InputMap.action_add_event(altra, vecchio)   # scambio
	InputMap.action_add_event(azione, nuovo)
	_salva_comandi()
	return true


func usato_altrove(evento: InputEvent) -> bool:
	# Vero se il tasto (o il pulsante) serve già a un'azione che non si riassegna (movimento, pausa, debug).
	for azione: StringName in InputMap.get_actions():
		if String(azione).begins_with("ui_") or RIASSEGNABILI.has(String(azione)):
			continue
		for e: InputEvent in InputMap.action_get_events(azione):
			if e is InputEventKey and evento is InputEventKey:
				var k := e as InputEventKey
				var n := evento as InputEventKey
				var ce := k.physical_keycode if k.physical_keycode != 0 else k.keycode
				var cn := n.physical_keycode if n.physical_keycode != 0 else n.keycode
				if ce == cn:
					return true
			elif _uguali(e, evento):
				return true
	return false


func _uguali(a: InputEvent, b: InputEvent) -> bool:
	if a is InputEventKey and b is InputEventKey:
		return (a as InputEventKey).physical_keycode == (b as InputEventKey).physical_keycode
	if a is InputEventJoypadButton and b is InputEventJoypadButton:
		return (a as InputEventJoypadButton).button_index == (b as InputEventJoypadButton).button_index
	return false


func ripristina_comandi() -> void:
	for azione: String in RIASSEGNABILI:
		for e: InputEvent in InputMap.action_get_events(azione):
			if e is InputEventKey or e is InputEventJoypadButton:
				InputMap.action_erase_event(azione, e)
		for e: InputEvent in _predefiniti.get(azione, []):
			if e is InputEventKey or e is InputEventJoypadButton:
				InputMap.action_add_event(azione, e)
	Salvataggio.cancella(Salvataggio.file("comandi.cfg"))


func _salva_comandi() -> void:
	var cfg := ConfigFile.new()
	for azione: String in RIASSEGNABILI:
		var tasti: Array = []
		var pulsanti: Array = []
		for e: InputEvent in InputMap.action_get_events(azione):
			if e is InputEventKey:
				tasti.append((e as InputEventKey).physical_keycode)
			elif e is InputEventJoypadButton:
				pulsanti.append((e as InputEventJoypadButton).button_index)
		cfg.set_value("comandi", azione, {"tasti": tasti, "pulsanti": pulsanti})
	Salvataggio.scrivi_cfg(cfg, Salvataggio.file("comandi.cfg"))


func _carica_comandi() -> void:
	var cfg := ConfigFile.new()
	if Salvataggio.leggi_cfg(cfg, Salvataggio.file("comandi.cfg")) != OK:
		return
	for azione: String in RIASSEGNABILI:
		var v: Variant = cfg.get_value("comandi", azione, null)
		if not v is Dictionary:
			continue
		for e: InputEvent in InputMap.action_get_events(azione):
			if e is InputEventKey or e is InputEventJoypadButton:
				InputMap.action_erase_event(azione, e)
		for k: Variant in (v as Dictionary).get("tasti", []):
			var ek := InputEventKey.new()
			ek.physical_keycode = int(k) as Key
			ek.device = -1
			InputMap.action_add_event(azione, ek)
		for b: Variant in (v as Dictionary).get("pulsanti", []):
			var eb := InputEventJoypadButton.new()
			eb.button_index = int(b) as JoyButton
			eb.device = -1
			InputMap.action_add_event(azione, eb)
