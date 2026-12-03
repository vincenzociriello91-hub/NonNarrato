class_name Sogno
# Riga 34 (fase 8.3): il sogno in corso. Quanto dura, quanti nemici sono caduti, il meteo (nebbia, pioggia, sangue,
# silenzio o sereno) e quanto si agita il Dormiente (più si resta, più il mondo trema e arrivano nemici strani).

const METEO := ["sereno", "sereno", "nebbia", "pioggia", "sangue", "silenzio"]
const NOMI_METEO := {"sereno": "", "nebbia": "Una nebbia fitta sale dal fondo.", "pioggia": "Nel sogno piove.",
	"sangue": "Il cielo del sogno sanguina.", "silenzio": "Un silenzio innaturale: nemmeno la musica osa."}
const MINUTI_PER_AGITAZIONE := 4.0

static var numero := 1
static var meteo := "sereno"
static var _giocati := 0.0   # revisione 62 (01 C-09): solo il tempo giocato (pausa, menu, dialoghi e secondo piano no)
static var _cominciato := false
static var _uccisi_inizio := 0


static func comincia(n: int) -> void:
	numero = n
	_cominciato = true
	_giocati = 0.0
	_uccisi_inizio = Rapporto.contatore("nemici_uccisi")
	# Nelle prove e col bot sempre sereno: il meteo cambierebbe luce e suoni che le prove misurano.
	meteo = "sereno" if Dispositivo.in_prova or Dispositivo.bot_attivo else meteo_del_sogno(n)


static func meteo_del_sogno(n: int) -> String:
	# Revisione 62 (10 C-06): il meteo che spetta al sogno n (fuori dalle prove e dal bot); la prova chiama questa, non una copia.
	return METEO[absi(hash(n * 7919 + 13)) % METEO.size()]


static func continua(n: int) -> void:
	# Una stanza nuova dello stesso sogno (livello dopo, area segreta, rifugio riparato): l'orologio non riparte.
	if not _cominciato or n != numero:
		comincia(n)


static func avanza(delta: float) -> void:
	_giocati += delta   # lo chiama la stanza, che a gioco fermo non corre


static func secondi() -> float:
	return _giocati


static func uccisi() -> int:
	return Rapporto.contatore("nemici_uccisi") - _uccisi_inizio


static func agitazione(sec: float = -1.0) -> int:
	# 0-3: ogni MINUTI_PER_AGITAZIONE minuti il Dormiente si agita di più.
	var s := secondi() if sec < 0.0 else sec
	# Controllo da capo (riga 47b): più notti passano, più il Dormiente è inquieto fin dall'inizio (un grado ogni 12 notti, al
	# massimo uno).
	var dalle_notti := mini(1, floori(Crescita.notti / 12.0))
	return clampi(int(s / (MINUTI_PER_AGITAZIONE * 60.0 * Ospiti.rallenta_agitazione())) + dalle_notti, 0, 3)   # riga 46b: il Cantore


static func riassunto(chi_ha_ucciso: String) -> String:
	# Le statistiche di fine sogno: quanto è durato, chi ti ha preso, cosa hanno imparato i nemici.
	var minuti := int(secondi() / 60.0)
	var durata := "meno di un minuto" if minuti < 1 else "%d min" % minuti
	var righe: Array = ["Sogno %d · %s · nemici caduti: %d" % [numero, durata, uccisi()]]
	# Controllo da capo (riga 24): anche il Sogno ha il suo quaderno, coi sogni finiti e chi li ha chiusi.
	Memoria.racconta("sogno", {"sogno": numero, "minuti": minuti, "uccisi": uccisi(), "caduto_per": chi_ha_ucciso,
			"agitazione": agitazione()})
	if chi_ha_ucciso != "":
		righe.append("Caduto per mano di: %s" % chi_ha_ucciso)
	var lezione := Memoria.lezione_attuale()
	var spiegazioni := {"aspetta": "che rotoli spesso: ora ti aspettano", "affondo": "che ti allontani: ora ti raggiungono",
		"anticipa": "che salti: ora mirano dove atterri", "arretra": "che attacchi per primo: ora arretrano e rispondono",
		"schiva_tiri": "che tiri da lontano: ora schivano i tuoi tiri"}
	if spiegazioni.has(lezione):
		righe.append("I nemici hanno capito %s" % spiegazioni[lezione])
	var lezione_arma := Memoria.lezione_arma()
	if Memoria.SPIEGA_LEZIONE_ARMA.has(lezione_arma):
		righe.append(String(Memoria.SPIEGA_LEZIONE_ARMA[lezione_arma]))
	for rec: Dictionary in Memoria.nemesi:   # riga 52: le nemesi e cosa sanno, in breve
		var breve := Memoria.imparato_breve(rec)
		if breve != "":
			righe.append("%s: %s" % [Memoria.nome_completo(rec).strip_edges(), breve])
	return "\n".join(righe.slice(0, 6))
