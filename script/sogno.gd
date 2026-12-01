class_name Sogno
# Riga 34 (fase 8.3): il sogno in corso. Quanto dura, quanti nemici sono caduti, il meteo (nebbia, pioggia, sangue,
# silenzio o sereno) e quanto si agita il Dormiente (più si resta, più il mondo trema e arrivano nemici strani).

const METEO := ["sereno", "sereno", "nebbia", "pioggia", "sangue", "silenzio"]
const NOMI_METEO := {"sereno": "", "nebbia": "Una nebbia fitta sale dal fondo.", "pioggia": "Nel sogno piove.",
	"sangue": "Il cielo del sogno sanguina.", "silenzio": "Un silenzio innaturale: nemmeno la musica osa."}
const MINUTI_PER_AGITAZIONE := 4.0

static var numero := 1
static var meteo := "sereno"
static var _inizio_ms := 0
static var _uccisi_inizio := 0


static func comincia(n: int) -> void:
	numero = n
	_inizio_ms = Time.get_ticks_msec()
	_uccisi_inizio = Rapporto.contatore("nemici_uccisi")
	# Nelle prove e col bot sempre sereno: il meteo cambierebbe luce e suoni che le prove misurano.
	meteo = "sereno" if Dispositivo.in_prova or Dispositivo.bot_attivo else METEO[absi(hash(n * 7919 + 13)) % METEO.size()]


static func secondi() -> float:
	return (Time.get_ticks_msec() - _inizio_ms) / 1000.0


static func uccisi() -> int:
	return Rapporto.contatore("nemici_uccisi") - _uccisi_inizio


static func agitazione(sec: float = -1.0) -> int:
	# 0-3: ogni MINUTI_PER_AGITAZIONE minuti il Dormiente si agita di più.
	var s := secondi() if sec < 0.0 else sec
	return clampi(int(s / (MINUTI_PER_AGITAZIONE * 60.0 * Ospiti.rallenta_agitazione())), 0, 3)   # riga 46b: il Cantore


static func riassunto(chi_ha_ucciso: String) -> String:
	# Le statistiche di fine sogno: quanto è durato, chi ti ha preso, cosa hanno imparato i nemici.
	var minuti := int(secondi() / 60.0)
	var righe: Array = ["Sogno %d · %d min · nemici caduti: %d" % [numero, minuti, uccisi()]]
	if chi_ha_ucciso != "":
		righe.append("Ti ha preso: %s" % chi_ha_ucciso)
	var lezione := Memoria.lezione_attuale()
	var spiegazioni := {"aspetta": "che rotoli spesso: ora ti aspettano", "affondo": "che ti allontani: ora affondano",
		"anticipa": "che salti: ora anticipano", "arretra": "che attacchi per primo: ora arretrano", "schiva_tiri": "che tiri da lontano: ora schivano"}
	if spiegazioni.has(lezione):
		righe.append("I nemici hanno capito %s" % spiegazioni[lezione])
	for rec: Dictionary in Memoria.nemesi:   # riga 52: le nemesi e cosa sanno, in breve
		var breve := Memoria.imparato_breve(rec)
		if breve != "":
			righe.append("%s: %s" % [Memoria.nome_completo(rec).strip_edges(), breve])
	return "\n".join(righe.slice(0, 6))
