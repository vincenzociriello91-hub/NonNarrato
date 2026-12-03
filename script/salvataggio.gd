class_name Salvataggio
extends RefCounted
# Scrittura sicura dei salvataggi in user:// (impostazioni, aspetto, memoria del Dormiente, partita in corso).
# Su Android il sistema può chiudere il gioco in qualsiasi momento: un file scritto a metà sarebbe illeggibile
# e si perderebbe tutto. Per questo:
# 1. si scrive su "<file>.tmp" e lo si rilegge per controllare che sia intero (uguale a ciò che si voleva scrivere);
# 2. il file buono di prima viene copiato in "<file>.bak" (l'originale non si tocca; un file vuoto non è buono);
# 3. solo alla fine il .tmp prende il posto dell'originale con una rinomina, che è istantanea.
# In lettura, se il file manca o è rovinato si usa il .bak.

static var scritture := 0      # per le prove e il rapporto
static var recuperati := 0     # letture riuscite solo grazie al .bak


static func scrivi_cfg(cfg: ConfigFile, percorso: String) -> bool:
	var tmp := percorso + ".tmp"
	if cfg.save(tmp) != OK:
		push_warning("Salvataggio: impossibile scrivere %s" % tmp)
		return false
	var verifica := ConfigFile.new()
	if verifica.load(tmp) != OK or not _stesse_chiavi(verifica, cfg):   # revisione 62 (grave 9): vuoto o tagliato
		push_warning("Salvataggio: %s scritto male, il file buono resta quello di prima" % tmp)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
		return false
	var vero := ProjectSettings.globalize_path(percorso)
	if _buono(percorso):
		DirAccess.copy_absolute(vero, vero + ".bak")
	var esito := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), vero)
	if esito != OK:
		# Alcuni sistemi non rinominano sopra un file che esiste: lo si toglie (il .bak c'è già) e si riprova.
		DirAccess.remove_absolute(vero)
		esito = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), vero)
	if esito == OK:
		scritture += 1
	return esito == OK


static func leggi_cfg(cfg: ConfigFile, percorso: String) -> int:
	# OK se il file (o la sua copia .bak) si legge; altrimenti l'errore del file principale.
	var esito := cfg.load(percorso) if FileAccess.file_exists(percorso) else ERR_FILE_NOT_FOUND
	var copia := percorso + ".bak"
	if esito == OK and (not cfg.get_sections().is_empty() or not _buono(copia)):
		return OK
	if esito == OK:
		esito = ERR_FILE_CORRUPT   # vuoto, ma la copia ha i dati (revisione 62, grave 9)
	if FileAccess.file_exists(copia):
		cfg.clear()
		if cfg.load(copia) == OK:
			recuperati += 1
			if esito != ERR_FILE_NOT_FOUND:
				push_warning("Salvataggio: %s rovinato, ripreso dalla copia" % percorso)
			return OK
	cfg.clear()
	return esito


static func _stesse_chiavi(a: ConfigFile, b: ConfigFile) -> bool:
	# Un file tagliato perde le ultime chiavi, uno vuoto tutte. Il testo non si confronta: i decimali riletti possono
	# cambiare nell'ultima cifra (Godot scrive 16 cifre, non 17) e la memoria non si salverebbe mai.
	if a.get_sections() != b.get_sections():
		return false
	for sezione: String in b.get_sections():
		if a.get_section_keys(sezione) != b.get_section_keys(sezione):
			return false
	return true


static func _buono(percorso: String) -> bool:
	# Un file che si legge e ha almeno una sezione: solo così diventa la copia di riserva (un file vuoto non lo è).
	if not FileAccess.file_exists(percorso):
		return false
	var c := ConfigFile.new()
	return c.load(percorso) == OK and not c.get_sections().is_empty()


static func cancella(percorso: String) -> void:
	for p: String in [percorso, percorso + ".bak", percorso + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ------------------------------------------------------------------ salvataggio nel cloud (riga 40: solo il formato)
# Tutto ciò che un giocatore porterebbe da un telefono all'altro, in un solo pacchetto JSON. Il gioco resta offline
# (decisione di Vincenzo): invia_al_cloud è il punto d'aggancio per un servizio futuro e oggi non fa niente.

const FILE_CLOUD := ["partita.cfg", "memoria.cfg", "crescita.cfg", "equipaggiamento.cfg", "impostazioni.cfg"]
const VERSIONE_CLOUD := 1


static func pacchetto(cartella: String = "user://") -> Dictionary:
	var file := {}
	for nome: String in FILE_CLOUD:
		var percorso := cartella.path_join(nome)
		if FileAccess.file_exists(percorso):
			file[nome] = FileAccess.get_file_as_string(percorso)
	return {"versione": VERSIONE_CLOUD, "quando": int(Time.get_unix_time_from_system()), "gioco": "NonNarrato", "file": file}


static func da_pacchetto(p: Dictionary, cartella: String = "user://") -> bool:
	# Riscrive i file del pacchetto (scrittura sicura: prima .tmp, poi al suo posto). Formato sconosciuto = niente.
	if int(p.get("versione", 0)) < 1 or int(p.get("versione", 0)) > VERSIONE_CLOUD or not p.get("file") is Dictionary:
		return false
	DirAccess.make_dir_recursive_absolute(cartella)
	for nome: String in (p["file"] as Dictionary):
		if not FILE_CLOUD.has(nome):
			continue
		var tmp := cartella.path_join(nome + ".tmp")
		var f := FileAccess.open(tmp, FileAccess.WRITE)
		if f == null:
			return false
		f.store_string(String(p["file"][nome]))
		f.close()
		DirAccess.rename_absolute(tmp, cartella.path_join(nome))
	return true


static func invia_al_cloud(_p: Dictionary) -> bool:
	return false   # punto d'aggancio: nessun server (tutto offline)


# ------------------------------------------------------------------ posti di salvataggio (riga 45b)
# Tre posti: in ognuno il sogno in corso (partita) e la crescita (livelli, abilità, oggetti trovati, sigilli). La memoria
# dei nemici resta una sola per tutti (regola di Vincenzo: una sola memoria, mai cancellata); aspetto e impostazioni
# sono del telefono. Il posto 1 usa i file di sempre (i salvataggi di prima restano lì).

const POSTI := 3
static var _posto := 0

# Revisione 62, grave 15: prove e strumenti del computer scrivono i file di chi gioca (memoria, crescita, partita, posti,
# comandi, tasti, consigli, traguardi) in una cartella a parte. Una prova fermata a metà non lascia mai sul disco dati di
# prova al posto di quelli veri; si legge sempre dai file veri all'avvio.
const CARTELLA_VERA := "user://"
const CARTELLA_PROVE := "user://prove/"
const CARTELLA_STRUMENTI := "user://strumenti/"
static var cartella := CARTELLA_VERA


static func file(nome: String) -> String:
	return cartella + nome


static func usa_cartella(c: String) -> void:
	Crescita.carica()   # quella vera resta in memoria: cambia solo dove si scrive
	cartella = c
	DirAccess.make_dir_recursive_absolute(c)
	_posto = 0
	Partita.percorso = nel_posto("partita.cfg")
	Crescita.percorso = nel_posto("crescita.cfg")


static func posto() -> int:
	if _posto == 0:
		var cfg := ConfigFile.new()
		_posto = clampi(int(cfg.get_value("posto", "attuale", 1)) if leggi_cfg(cfg, file("posto.cfg")) == OK else 1, 1, POSTI)
	return _posto


static func nel_posto(nome: String, numero: int = 0) -> String:
	var n := numero if numero > 0 else posto()
	if n == 1:
		return file(nome)
	DirAccess.make_dir_recursive_absolute(file("posto_%d" % n))
	return file("posto_%d/%s" % [n, nome])


static func cambia_posto(numero: int) -> void:
	_posto = clampi(numero, 1, POSTI)
	var cfg := ConfigFile.new()
	cfg.set_value("posto", "attuale", _posto)
	scrivi_cfg(cfg, file("posto.cfg"))
	Partita.percorso = nel_posto("partita.cfg")
	Partita.carica()
	Crescita.percorso = nel_posto("crescita.cfg")
	Crescita.ripristina_stato({}, false)   # azzera senza scrivere: il file del posto nuovo si legge subito dopo
	Crescita._caricata = false
	Crescita.carica()
	# Revisione 62 (scelta 3): ciò che il posto nuovo non ha trovato torna quello di partenza.
	for p: String in Equipaggiamento.indossati.keys():
		if not Crescita.sbloccato(String(Equipaggiamento.indossati[p])) and Equipaggiamento.PREDEFINITO.has(p):
			Equipaggiamento.indossa(p, Equipaggiamento.PREDEFINITO[p])
