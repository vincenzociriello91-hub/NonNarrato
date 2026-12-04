class_name Stanza
extends "res://script/stanza/sotterraneo.gd"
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

# la classe Stanza: livello, pezzi, ondate, uscita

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
const ZONE_LARGHE := [Rect2(1900, CIELO, 440, PAVIMENTO - CIELO + 24), Rect2(2340, CIELO, 540, PAVIMENTO - CIELO + 24)]
const ONDATE := 4                  # in ogni sogno i caduti si rialzano tre volte, ogni volta più esperti
const ATTESA_ONDATA := 4.0
var sogno_completato := false
var _t_ondata := -1.0              # conto alla rovescia verso la prossima ondata (-1 = nessuno)
var _t_controllo_ondata := 0.0
var ondate_attive := true          # il bot le ferma mentre prova enigmi e meccanismi

var _t_tensione := 0.0
var tensione_automatica := true    # le prove la fermano per comandare la musica a mano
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


func passaggi_qui() -> Array:
	return passaggi_speciali() if livello.is_empty() else []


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
