extends "res://test/prove/bot.gd"
# Prove: stanza di prova, meccanismi, livelli, rifugio, partita, ambiente, arene.

func _prova_armi_e_bestione() -> void:
	# Munizioni raccolte passandoci sopra, aiuto alla mira, corazza del bestione.
	var g := _g()
	if g.stato == Giocatore.Stato.MORTO:
		await _fotogrammi(200)
		g = _g()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var salvate: Dictionary = g.munizioni.duplicate()
	g.munizioni["dardi"] = 2
	var pacco := Raccoglibile.new()
	pacco.cosa = "dardi"
	pacco.quante = 3
	pacco.position = g.global_position
	_principale.stanza.add_child(pacco)
	await _fotogrammi(6)
	_verifica("passando sopra le munizioni si raccolgono", int(g.munizioni["dardi"]) == 5 and not is_instance_valid(pacco),
			"dardi %d" % g.munizioni["dardi"])
	g.munizioni = salvate

	# Aiuto alla mira: un nemico poco sopra, davanti, viene preso anche tirando dritto; dietro no.
	# (Gli altri nemici, se ce ne sono ancora, per un attimo non contano.)
	var altri := get_tree().get_nodes_in_group("nemici")
	for n: Node in altri:
		n.remove_from_group("nemici")
	var bersaglio := Nemico.new()
	bersaglio.tipo = "arciere"
	bersaglio.position = g.global_position + Vector2(150.0, -40.0)
	bersaglio.set_physics_process(false)
	bersaglio.add_to_group("nemici")
	_principale.stanza.add_child(bersaglio)
	await _fotogrammi(2)
	var dritto := g.bersaglio_tiro(false)
	var direzione := g.direzione_tiro(false)
	bersaglio.position = g.global_position + Vector2(-150.0, -40.0)
	await _fotogrammi(2)
	var dietro := g.bersaglio_tiro(false)
	_verifica("aiuto alla mira: prende il nemico nel cono davanti, non quello alle spalle", dritto == bersaglio and dietro == null
			and direzione.y < -0.05, "direzione %s" % str(direzione))
	bersaglio.queue_free()
	for n: Node in altri:
		if is_instance_valid(n):
			n.add_to_group("nemici")

	# Corazza del bestione: da davanti para la spada, la magia passa; alle spalle la spada passa.
	var bestione := Nemico.new()
	bestione.tipo = "bestione"
	bestione.position = g.global_position + Vector2(80.0, 0.0)
	bestione.set_physics_process(false)
	_principale.stanza.add_child(bestione)
	await _fotogrammi(2)
	bestione.verso = -1
	var parate := Rapporto.contatore("parate_bestione")
	var davanti := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0)
	var magia := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0, "magia")
	bestione.stato = Nemico.Stato.PATTUGLIA
	var spalle := bestione.subisci(1, bestione.global_position + Vector2(30.0, -20.0), 100.0)
	var rotta := bestione.subisci(1, bestione.global_position + Vector2(-30.0, -20.0), 100.0, "mischia", {"rompe": true})
	_verifica("lo spadone e le asce rompono la corazza del bestione", rotta)
	_verifica("il bestione para da davanti, non la magia né i colpi alle spalle", not davanti and magia and spalle
			and Rapporto.contatore("parate_bestione") == parate + 1, "davanti %s, magia %s, spalle %s" % [davanti, magia, spalle])
	bestione.queue_free()
	await _fotogrammi(2)

	# Scudo: da davanti para (e chi colpisce barcolla), da dietro no.
	Equipaggiamento.indossa("mano_sinistra", "scudo_tondo")
	g = _g()
	var vita := g.vita
	g.call("_inizia_parata")
	var colpito_davanti := g.subisci(1, g.global_position + Vector2(g.verso * 30.0, -20.0), 100.0)
	g.call("_inizia_parata")
	var colpito_dietro := g.subisci(1, g.global_position + Vector2(-g.verso * 30.0, -20.0), 100.0)
	_verifica("lo scudo para i colpi da davanti, non quelli alle spalle", not colpito_davanti and colpito_dietro,
			"vita %d -> %d" % [vita, g.vita])
	Equipaggiamento.indossa("mano_sinistra", "mano_vuota")
	g.vita = Giocatore.VITA_MASSIMA
	await _fotogrammi(60)
	# Le combinazioni: la seconda arma aggiunge un colpo ed è più veloce.
	var spada: Array = Armi.colpi("spada", "mano_vuota")
	var doppia: Array = Armi.colpi("spada", "seconda_spada")
	_verifica("seconda arma: un colpo in più e più veloce", doppia.size() == spada.size() + 1
			and float(doppia[0]["t"]) < float(spada[0]["t"]))


func _prova_nemesi_e_veterani() -> void:
	# Il bot non muore più apposta: qui si prova sul computer che chi ti uccide diventa nemesi, che a ogni
	# ritorno impara qualcosa, che ricorda l'arma che l'ha battuta, e che i veterani salgono di livello.
	var salvata := Memoria.stato()
	Memoria.ripristina_stato({})
	var finto := Nemico.new()
	finto.tipo = "scheletro"
	finto.id_posto = "prova@1"
	Memoria.nemico_ha_ucciso(finto)
	var rec: Array = Memoria.nemesi_per("scheletro")
	_verifica("chi ti uccide diventa una nemesi", rec.size() == 1 and int(rec[0]["vittorie"]) == 1)
	finto.nemesi = (rec[0] as Dictionary).duplicate()
	Memoria.nemico_ha_ucciso(finto)
	rec = Memoria.nemesi_per("scheletro")
	_verifica("la nemesi che vince ancora cresce e impara una capacità", int(rec[0]["potere"]) >= 2
			and (rec[0]["capacita"] as Array).size() == 1, str(rec[0]))
	finto.nemesi = (rec[0] as Dictionary).duplicate()
	Memoria.nemico_sconfitto(finto, "ascia")
	rec = Memoria.nemesi_per("scheletro")
	_verifica("battuta, la nemesi ricorda l'arma e impara ancora", rec[0]["arma_nemica"] == "ascia"
			and (rec[0]["capacita"] as Array).size() == 2 and Memoria.dettagli_nemesi(rec[0]).contains("ascia"), str(rec[0]))   # riga 52: nei dettagli
	# La nemesi in stanza: più vita del normale, e para spesso l'arma che l'ha battuta.
	var forte := Nemico.new()
	forte.tipo = "scheletro"
	forte.nemesi = (rec[0] as Dictionary).duplicate()
	forte.set_physics_process(false)
	_principale.stanza.add_child(forte)
	await _fotogrammi(2)
	_verifica("la nemesi torna più forte", forte.vita > int(Nemico.TIPI["scheletro"]["vita"]), "vita %d" % forte.vita)
	forte.queue_free()
	# Veterani: ogni morte dà esperienza, il livello sale piano.
	for i in 10:
		Memoria.veterano_morto("prova@1", 6.0, 2)
	var livello := Memoria.livello_veterano("prova@1")
	var veterano := Nemico.new()
	veterano.tipo = "scheletro"
	veterano.id_posto = "prova@1"
	veterano.ondata = 3
	veterano.set_physics_process(false)
	_principale.stanza.add_child(veterano)
	await _fotogrammi(2)
	_verifica("i veterani salgono di livello e tornano più forti", livello >= 2 and veterano.livello == livello
			and veterano.vita > int(Nemico.TIPI["scheletro"]["vita"]), "livello %d, vita %d" % [livello, veterano.vita])
	veterano.queue_free()
	finto.free()   # mai entrato nella scena
	await _fotogrammi(2)
	Memoria.ripristina_stato(salvata)


func _prova_meccanismi() -> void:
	# Il bot ora gioca libero (risolve enigmi e apre forzieri solo se gli va): qui ogni meccanismo
	# della galleria si prova a colpo sicuro, in una stanza nuova a nemici fermi.
	var salvati := Equipaggiamento.stato()
	Equipaggiamento.azzera_tesori()
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var m := stanza.meccanismi
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	stanza.ondate_attive = false
	var g := _g()
	# Leva e grata, forziere (vita, frecce, frammento).
	(m["leva_alcova"] as Leva).interagisci(g)
	await _fotogrammi(80)
	_verifica("la leva apre la grata dell'alcova", (m["porta_alcova"] as Porta).del_tutto_aperta())
	g.vita = 3
	g.arma_distanza = "frecce"   # dalla riga 51 il forziere ridà le munizioni dell'arma in mano: si impugna l'arco
	g.munizioni["frecce"] = 0
	var forziere := m["forziere_alcova"] as Forziere
	forziere.interagisci(g)
	await _fotogrammi(40)   # il coperchio si apre, poi esce il premio
	_verifica("il forziere cura, ridà le frecce e ha un frammento", forziere.aperto and g.vita > 3
			and int(g.munizioni["frecce"]) > 0 and forziere.contenuto.has("frammento"), str(forziere.contenuto))
	# Piastra e balestra.
	var scoccate := Rapporto.contatore("frecce_scoccate")
	await _sposta(Vector2((m["piastra_freccia"] as Node2D).global_position.x, Stanza.PAVIMENTO), -1)
	await _fotogrammi(60)
	_verifica("la piastra fa scattare la balestra", Rapporto.contatore("frecce_scoccate") > scoccate)
	# Spuntoni: chi ci resta sopra si ferisce.
	g.vita = Giocatore.VITA_MASSIMA
	var subite := Rapporto.contatore("trappole_subite")
	await _sposta(Vector2((m["spuntoni"] as Node2D).global_position.x, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	for i in 300:
		if Rapporto.contatore("trappole_subite") > subite:
			break
		await _fotogrammi(1)
	_verifica("gli spuntoni feriscono chi ci resta sopra", Rapporto.contatore("trappole_subite") > subite)
	await _sposta(Vector2(1500, Stanza.PAVIMENTO), 1)
	await _fotogrammi(60)
	g.vita = Giocatore.VITA_MASSIMA
	# Lastra fragile: crolla poco dopo che ci si sale, poi torna.
	var lastra := m["crollo1"] as PiattaformaFragile
	var crolli := Rapporto.contatore("piattaforme_crollate")
	await _sposta(lastra.global_position + Vector2(PiattaformaFragile.LARGHEZZA * 0.5, -2.0), 1)
	_rilascia_tutto()
	await _fotogrammi(150)
	var crollata := Rapporto.contatore("piattaforme_crollate") > crolli
	await _sposta(Vector2(1900, Stanza.PAVIMENTO), 1)
	await _fotogrammi(240)
	_verifica("la lastra fragile crolla e poi torna", crollata and lastra.presente)
	# Montacarichi: sale e scende da solo.
	var montacarichi := m["montacarichi"] as Node2D
	var quote := {}
	for i in 12:
		quote[roundi(montacarichi.global_position.y / 40.0)] = true
		await _fotogrammi(40)
	_verifica("il montacarichi sale e scende", quote.size() >= 3, str(quote.keys()))
	# Cassa sulla piastra: la grata del tesoro resta alzata.
	var cassa := m["cassa_enigma"] as RigidBody2D
	var piastra := m["piastra_tesoro"] as Piastra
	cassa.global_position = Vector2(piastra.global_position.x, Stanza.PAVIMENTO - 2.0)
	cassa.linear_velocity = Vector2.ZERO
	await _fotogrammi(120)
	_verifica("la cassa sulla piastra tiene alzata la grata del tesoro", piastra.da_cassa and (m["porta_tesoro"] as Porta).del_tutto_aperta())
	# Bracieri: ordine sbagliato si spengono; ordine giusto alza il gradino; il forziere d'oro dà un colore.
	var enigma := m["bracieri"] as EnigmaBracieri
	var sbagli := Rapporto.contatore("enigmi_sbagliati")
	var sbagliato: int = enigma.ordine[1]
	enigma.accendi(enigma.bracieri[sbagliato])
	await _fotogrammi(90)
	_verifica("bracieri: nell'ordine sbagliato si spengono", Rapporto.contatore("enigmi_sbagliati") > sbagli and enigma.accesi.is_empty())
	for i: int in enigma.ordine:
		enigma.accendi(enigma.bracieri[i])
	await _fotogrammi(160)
	_verifica("bracieri: nell'ordine giusto si alza il gradino segreto", enigma.soluzione and (m["gradino"] as Porta).del_tutto_aperta())
	var oro := m["forziere_oro"] as Forziere
	oro.interagisci(g)
	await _fotogrammi(40)
	_verifica("il forziere d'oro dà un colore nuovo", oro.aperto and oro.contenuto.has("colore"), str(oro.contenuto))
	Equipaggiamento.ripristina_stato(salvati)
	g.vita = Giocatore.VITA_MASSIMA


func _prova_ondate() -> void:
	# Stanza vuota -> i caduti si rialzano (più forti), quattro volte; dopo la quarta il sogno si quieta.
	var salvata := Memoria.stato()
	_principale.ricomincia_stanza()   # una stanza nuova: si parte dalla prima ondata
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	var ondata_prima := stanza.ondata
	var forze: Array = []
	for giro in Stanza.ONDATE:
		if stanza.sogno_completato:
			break
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			var nemico := n as Nemico
			if nemico.get_parent() == stanza and nemico.stato != Nemico.Stato.MORTO:
				nemico.vita = 0
				nemico.call("_muori", 1.0)
		_g().vita = Giocatore.VITA_MASSIMA
		await _fotogrammi(int((Stanza.ATTESA_ONDATA + 1.0) * 60.0))
		var massima := 0
		for n: Node in get_tree().get_nodes_in_group("nemici"):
			if (n as Nemico).stato != Nemico.Stato.MORTO:
				massima = maxi(massima, int(n.get("_forza")))
		forze.append(massima)
	# Riga 32: dopo l'ultima ondata arriva La Penitenza; battuta lei, il sogno si quieta.
	var penitenza := false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		var nemico := n as Nemico
		if nemico.get_parent() == stanza and nemico.stato != Nemico.Stato.MORTO:
			penitenza = penitenza or nemico.tipo == "penitenza"
			nemico.vita = 0
			nemico.call("_muori", 1.0)
	await _fotogrammi(60)
	_verifica("ondate: dopo l'ultima ondata arriva La Penitenza", penitenza)
	_verifica("ondate: i caduti tornano, ogni volta più forti, e dopo la quarta il sogno si quieta",
			stanza.sogno_completato and stanza.ondata == Stanza.ONDATE and stanza.nemici_vivi() == 0
			and forze.size() >= 3 and int(forze[1]) > int(forze[0]) and int(forze[2]) > int(forze[1]),
			"ondata %d -> %d, forza per ondata %s" % [ondata_prima, stanza.ondata, str(forze)])
	Memoria.ripristina_stato(salvata)


func _prova_interagibili_distanti() -> void:
	# Controllo da capo (02/12): due cose da usare con Afferra troppo vicine si confondono (la lapide a 16 px dall'altare del
	# riposo: Afferra prendeva la lapide e il bot non tornava mai al rifugio). Fra due cose alla stessa quota ci vuole la
	# distanza d'uso più mezzo corpo: stando accanto a una (a 14 px) l'altra resta più lontana.
	var vicine: Array = []
	var cose: Array = []
	for n: Node in get_tree().get_nodes_in_group("interagibili"):   # (una lambda su più righe non si legge: ciclo)
		if n is Node2D and not n is Raccoglibile and n.get_parent() == _principale.stanza:
			cose.append(n)
	for i in cose.size():
		for j in range(i + 1, cose.size()):
			var a: Node2D = cose[i]
			var b: Node2D = cose[j]
			if absf(a.global_position.y - b.global_position.y) < 14.0 \
					and absf(a.global_position.x - b.global_position.x) < Giocatore.USO_DISTANZA + 14.0:
				vicine.append("%s@%s / %s@%s" % [(a.get_script() as Script).resource_path.get_file().get_basename(), a.global_position,
						(b.get_script() as Script).resource_path.get_file().get_basename(), b.global_position])
	_verifica("stanza: due cose da usare con Afferra non stanno così vicine da confondersi", vicine.is_empty(), str(vicine))


func _prova_livelli() -> void:
	# Fase 14.1: livelli come dati. Il costruttore rispetta la traccia (slot fissi nello stesso ordine), mescola le stanze
	# solo dentro il livello, rifà lo stesso livello con lo stesso seme, e ogni livello costruito si attraversa.
	var def := Livello.carica("cripta_prova")
	var traccia: Array = def["traccia"]
	var sequenze := {}
	var difetti: Array = []
	var senza_strada: Array = []
	var fuori_traccia: Array = []
	for seme in range(1, 41):
		var l := Livello.costruisci(def, seme)
		difetti.append_array(Livello.controlla(l).map(func(e: String) -> String: return "%d: %s" % [seme, e]))
		if l.is_empty():
			continue
		var tipi: Array = l["stanze"].map(func(st: Dictionary) -> String: return st["tipo"])
		if tipi != traccia:
			fuori_traccia.append(seme)
		sequenze[str(l["stanze"].map(func(st: Dictionary) -> String: return st["nome"]))] = true
		var nav := Navigatore.new(l["superfici"], [])
		var da := nav.superficie_per(l["inizio"])
		var a := nav.superficie_per(l["uscita"])
		if da == "" or a == "" or (da != a and nav.percorso(da, a).is_empty()):
			senza_strada.append(seme)
	_verifica("livelli: 40 sogni, nessun difetto (stanze sovrapposte, cose nella pietra, inizio e uscita)", difetti.is_empty(), str(difetti.slice(0, 6)))
	_verifica("livelli: la traccia resta la stessa (ingresso, frammento, uscita sempre al loro posto)", fuori_traccia.is_empty(), str(fuori_traccia))
	_verifica("livelli: da ogni ingresso si arriva all'uscita", senza_strada.is_empty(), "semi senza strada %s" % [senza_strada])
	_verifica("livelli: le stanze si mescolano (almeno 10 livelli diversi su 40)", sequenze.size() >= 10, "%d diversi" % sequenze.size())
	_verifica("livelli: stesso seme, stesso livello", str(Livello.costruisci(def, 7)) == str(Livello.costruisci(def, 7)))
	var senza_uscita := def.duplicate(true)
	senza_uscita["stanze"] = (senza_uscita["stanze"] as Array).filter(func(st: Dictionary) -> bool: return st["tipo"] != "uscita")
	_verifica("livelli: se manca un tipo di stanza il costruttore non inventa niente", Livello.costruisci(senza_uscita, 1).is_empty())
	# Telecamera per stanza: in ogni stanza i limiti sono quelli della stanza (muri compresi).
	var l := Livello.costruisci(def, 3)
	_principale.livello_attivo = l
	# Revisione 62 (05 C-06): in "bassa" le luci doppie delle torce sono spente anche nelle stanze costruite dopo.
	var forzato_prima: String = Dispositivo.forzato
	Dispositivo.forzato = "bassa"
	Dispositivo.applica()
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	# Fase 14.2: all'inizio solo l'ingresso e le stanze vicine sono costruite; i nemici lontani sono fermi e nascosti.
	var st0: Stanza = _principale.stanza
	var vicine := st0.stanze_vicine()
	var costruiti_inizio := st0.pezzi_costruiti
	var lontani_fermi := true
	for i in range(vicine + 1, l["stanze"].size()):
		for nm: Nemico in st0.get("_nemici_stanza")[i]:
			if nm.is_physics_processing() or nm.visible:
				lontani_fermi = false
	_verifica("livelli a pezzi: all'inizio costruite solo le stanze vicine, nemici lontani fermi", costruiti_inizio == vicine + 1
			and lontani_fermi, "costruite %d (attese %d), lontani fermi %s" % [costruiti_inizio, vicine + 1, lontani_fermi])
	var sbagliate: Array = []
	for st: Dictionary in l["stanze"]:
		await _sposta(st["punto"])
		await _fotogrammi(6)
		var cam := _g().camera
		var atteso := Rect2i((st["rett"] as Rect2).grow(Livello.MURO))
		var visto := Rect2i(cam.limit_left, cam.limit_top, cam.limit_right - cam.limit_left, cam.limit_bottom - cam.limit_top)
		if visto != atteso:
			sbagliate.append("%s %s invece di %s" % [st["nome"], visto, atteso])
	_verifica("livelli: la telecamera mostra la stanza dove sei", sbagliate.is_empty(), str(sbagliate))
	# Arrivati all'uscita: tutte costruite (si è passati da ognuna), accese solo le vicine all'ultima.
	var pezzi: Array = st0.get("_pezzi")
	var accese: Array = []
	for i in pezzi.size():
		if pezzi[i] != null and (pezzi[i] as Node2D).visible:
			accese.append(i)
	_verifica("livelli a pezzi: in fondo al livello accese solo le stanze vicine", pezzi.all(func(x: Variant) -> bool: return x != null)
			and accese == range(pezzi.size() - 1 - vicine, pezzi.size()), "accese %s" % [accese])
	var nodi_pezzo := 0
	for n: Node in st0.find_children("Pezzo_*", "", false, false):
		nodi_pezzo += n.find_children("*", "", true, false).size()
	_verifica("livelli a pezzi: misure dei fotogrammi per stanza nel rapporto", st0.misure_pezzi().size() >= l["stanze"].size() - 1,
			str(st0.misure_pezzi().keys()))
	_verifica("livelli: zone da fotografare = una per stanza", _principale.stanza.zone_foto().size() == l["stanze"].size())
	var torce_accese: Array = []
	for t: Dictionary in st0.get("_torce"):
		if (t["davanti"] as PointLight2D).visible:
			torce_accese.append(Vector2i((t["nodo"] as Node2D).global_position))
	_verifica("livelli a pezzi: anche le stanze costruite dopo l'ingresso seguono la qualità grafica", torce_accese.is_empty(),
			"luci doppie accese in bassa %s" % [torce_accese.slice(0, 4)])
	Dispositivo.forzato = forzato_prima
	Dispositivo.applica()
	# Revisione 62 (02 C-07): l'id dei veterani dei livelli dice la stanza e la posizione dentro la stanza (uguale in ogni sogno).
	var id_buoni := true
	for i in l["stanze"].size():
		var nome_st := String(l["stanze"][i].get("nome", ""))
		for nm: Variant in st0.get("_nemici_stanza")[i]:
			if is_instance_valid(nm) and not String((nm as Nemico).id_posto).contains(":%s/" % nome_st):
				id_buoni = false
	_verifica("livelli: i veterani hanno un posto legato alla stanza, non alla x del mondo", id_buoni)
	# Revisione 62 (03 C-05): un nemico nato all'inizio che ha seguito chi gioca fino in fondo resta acceso e visibile.
	var inseguitore: Nemico = null
	var ultima_i: int = l["stanze"].size() - 1
	for i in maxi(0, ultima_i - vicine - 1):
		for nm: Variant in st0.get("_nemici_stanza")[i]:
			if inseguitore == null and is_instance_valid(nm) and (nm as Nemico).stato != Nemico.Stato.MORTO:
				inseguitore = nm
	var segue := true
	if inseguitore != null:
		var ultima: Dictionary = l["stanze"][l["stanze"].size() - 1]
		inseguitore.global_position = (ultima["punto"] as Vector2) + Vector2(-40, -20)
		st0.call("_aggiorna_pezzi", ultima, true)
		segue = inseguitore.is_physics_processing() and inseguitore.visible
	_verifica("livelli a pezzi: chi ha inseguito chi gioca in un'altra stanza non si ferma e non sparisce", inseguitore != null and segue,
			"nessun nemico lontano" if inseguitore == null else "")
	if inseguitore != null:
		inseguitore.remove_from_group("nemici")
		inseguitore.queue_free()
	# Muro di fondo (revisione 0.1.58): niente colonne d'un riquadro a metà parete, niente grate dietro le torce o a terra.
	# Revisione 62 (09 C-02): dalla 0.1.60 i riquadri stanno dentro i nodi Pezzo_<i>, non sotto la stanza: si cercano nel
	# gruppo del muro di fondo (in coordinate del mondo), e se non se ne trova nessuno il controllo fallisce.
	var muro_sbagliato: Array = []
	var riquadri := 0
	for n: Node in get_tree().get_nodes_in_group(Stanza.MURO_FONDO):
		var sp := n as SpriteAnimato
		if sp == null or not _principale.stanza.is_ancestor_of(sp) or not str(sp._nome).begins_with("muro"):
			continue
		riquadri += 1
		var dove := sp.global_position
		if sp._nome == "muro_colonna":
			muro_sbagliato.append("colonna a %s" % dove)
			continue
		if sp._nome != "muro_grata":
			continue
		var st := Livello.stanza_di(l, dove + Vector2(0, -48))
		if not st.is_empty() and dove.y > (st["rett"] as Rect2).end.y - 96.0:
			muro_sbagliato.append("grata a terra a %s" % dove)
		for t: Vector2 in l["torce"]:
			if absf(t.x - dove.x) < 60.0 and t.y > dove.y - 96.0 and t.y < dove.y:
				muro_sbagliato.append("grata dietro la torcia a %s" % dove)
	_verifica("livelli: muro di fondo senza colonne a metà, grate né a terra né dietro le torce", riquadri > 0 and muro_sbagliato.is_empty(),
			"riquadri %d %s" % [riquadri, muro_sbagliato.slice(0, 5)])
	_principale.livello_attivo = {}
	_principale.ricomincia_stanza()
	await _fotogrammi(10)


func _prova_mondo_62() -> void:
	# Revisione 62, mondo (05 C-08, C-09, C-10): il sogno del silenzio resta muto anche dopo una pausa; nel rifugio il
	# Dormiente non manda nemici; un nemico strano nasce sul pavimento, mai dentro la pietra o fuori dal mondo.
	var meteo_prima := Sogno.meteo
	Sogno.meteo = "silenzio"
	_principale.stanza.call("_meteo")
	Suoni.in_pausa(true)
	Suoni.in_pausa(false)
	var bus := AudioServer.get_bus_index(&"Musica")
	var muta := AudioServer.get_bus_volume_linear(bus) <= 0.011 * maxf(0.01, float(Impostazioni.leggi("audio/musica")))
	Sogno.meteo = meteo_prima
	Suoni.set("silenzio_del_sogno", false)
	Suoni.applica()
	_verifica("mondo: il sogno del silenzio resta muto anche dopo la pausa", muta, "volume %.3f" % AudioServer.get_bus_volume_linear(bus))
	# Nemici strani accanto al muro di sinistra della cripta: sempre su un pavimento dentro il mondo.
	var st: Stanza = _principale.stanza
	var g := _g()
	await _sposta(Vector2(40, 380))
	await _fotogrammi(10)
	seed(62)
	var sbagliati: Array = []
	var strani: Array = []
	var spazio := g.get_world_2d().direct_space_state
	for k in 6:
		var prima := get_tree().get_nodes_in_group("nemici").size()
		st.call("_nemico_strano")
		var tutti := get_tree().get_nodes_in_group("nemici")
		var n: Nemico = tutti[tutti.size() - 1] as Nemico
		if tutti.size() == prima or not n.has_meta("strano"):
			sbagliati.append("non nato")
			continue
		strani.append(n)
		var q := PhysicsPointQueryParameters2D.new()
		q.position = n.global_position + Vector2(0, -8)
		q.collision_mask = Effetti.S_MONDO
		var dentro := not spazio.intersect_point(q, 1).is_empty()
		var giu := PhysicsRayQueryParameters2D.create(n.global_position + Vector2(0, -4), n.global_position + Vector2(0, 40),
				Effetti.S_MONDO | Effetti.S_PIATTAFORME)
		var terra := not spazio.intersect_ray(giu).is_empty()
		if dentro or not terra or not st.estensione().has_point(n.global_position):
			sbagliati.append("%s dentro %s terra %s" % [Vector2i(n.global_position), dentro, terra])
	for n: Nemico in strani:
		n.queue_free()
	randomize()
	_verifica("mondo: il nemico strano del Dormiente nasce su un pavimento, mai nella pietra", sbagliati.is_empty(), str(sbagliati))
	# Rifugio: il Dormiente agitato non manda nessuno (nelle prove il Dormiente è spento: qui si accende per un attimo).
	_principale.vai_al_rifugio(false)
	await _fotogrammi(10)
	var rif: Stanza = _principale.stanza
	var giocati: float = Sogno._giocati
	Sogno._giocati = 3600.0 * 3.0
	rif.set("_t_strano", 0.0)
	var strani_prima := Rapporto.contatore("nemici_strani")
	Dispositivo.in_prova = false
	rif.call("_dormiente", 0.1)
	Dispositivo.in_prova = true
	Sogno._giocati = giocati
	_verifica("mondo: nel rifugio il Dormiente non manda nemici strani", Rapporto.contatore("nemici_strani") == strani_prima)
	_principale.set("in_rifugio", false)
	_principale.call("_al_primo_livello")
	await _fotogrammi(10)


func _prova_bottino() -> void:
	# Bottino secondo l'arma, pozioni che si sommano, forzieri a caso, mimic.
	var caso := RandomNumberGenerator.new()
	caso.seed = 99
	var deboli := 0
	for i in 200:
		deboli += Bottino.per_nemico("scheletro", 0, false, "magia", caso).size()
	_verifica("bottino: i nemici deboli non lasciano niente", deboli == 0 and not Bottino.forte("arciere", 1, false)
			and Bottino.forte("mago", 0, false) and Bottino.forte("scheletro", 2, false) and Bottino.forte("scheletro", 0, true))
	var conta := {}
	for arma: String in ["magia", "dardi", "frecce", "mischia"]:
		var c := {"mana": 0, "dardi": 0, "frecce": 0, "salute": 0, "stamina": 0, "velocita": 0}
		for i in 300:
			for v: Dictionary in Bottino.per_nemico("mago", 0, false, arma, caso):
				var chiave: String = v["tipo"] if v["cosa"] == "pozione" else v["cosa"]
				c[chiave] = int(c[chiave]) + 1
		conta[arma] = c
	_verifica("bottino: battuto con la magia lascia pozioni di mana", int(conta["magia"]["mana"]) > 180 and int(conta["magia"]["dardi"]) == 0,
			str(conta["magia"]))
	_verifica("bottino: con la balestra dardi, con l'arco frecce", int(conta["dardi"]["dardi"]) > 180 and int(conta["frecce"]["frecce"]) > 180
			and int(conta["dardi"]["frecce"]) == 0 and int(conta["frecce"]["mana"]) == 0, "%s %s" % [conta["dardi"], conta["frecce"]])
	_verifica("bottino: sempre possibili salute e stamina, più di rado velocità", int(conta["mischia"]["mana"]) == 0
			and int(conta["mischia"]["salute"]) > int(conta["mischia"]["velocita"]) and int(conta["mischia"]["stamina"]) > 30
			and int(conta["mischia"]["velocita"]) > 10, str(conta["mischia"]))
	var mimic_ok := true
	for i in 100:
		var l := Bottino.per_nemico("mimic", 0, false, "mischia", caso)
		if l.filter(func(v: Dictionary) -> bool: return v["cosa"] == "pozione" and v["taglia"] != "piccola").size() < 2:
			mimic_ok = false
	_verifica("bottino: il mimic lascia sempre almeno due pozioni medie o grandi", mimic_ok)
	var taglie := {"piccola": 0, "media": 0, "grande": 0}
	for i in 600:
		taglie[Bottino.taglia_a_caso(0, caso)] += 1
	_verifica("bottino: pozioni piccole, medie e grandi (le grandi rare)", int(taglie["piccola"]) > int(taglie["media"])
			and int(taglie["media"]) > int(taglie["grande"]) and int(taglie["grande"]) > 0, str(taglie))

	# Pozioni: effetto di qualche secondo che si somma.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	stanza.ondate_attive = false
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var g := _g()
	g.bevi("velocita", "piccola")
	var prima: Dictionary = (g.effetti["velocita"] as Dictionary).duplicate()
	g.bevi("velocita", "media")
	var dopo: Dictionary = g.effetti["velocita"]
	_verifica("pozioni: due insieme si sommano (più forte e più lunga)", float(dopo["forza"]) == float(prima["forza"]) + 2.0
			and float(dopo["tempo"]) > float(prima["tempo"]) + 5.0 and is_equal_approx(g.moltiplicatore_velocita(), 1.3),
			"%s -> %s" % [str(prima), str(dopo)])
	Input.action_press("destra")
	await _fotogrammi(40)
	var corsa := g.velocity.x
	Input.action_release("destra")
	_verifica("pozioni: con la velocità si corre più forte", corsa > Giocatore.VELOCITA * 1.2, "%.0f" % corsa)
	_verifica("pozioni: in alto si vede l'effetto in corso", _principale.hud.pozioni_visibili() >= 1)
	g.vita = 3
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	g.bevi("salute", "media")
	g.stamina = 10.0
	g.bevi("stamina", "piccola")
	g.energia = 0.0
	g.bevi("mana", "piccola")
	await _fotogrammi(190)
	_verifica("pozioni: salute, stamina e mana tornano nel tempo", g.vita >= 5 and g.stamina > 60.0
			and g.energia > Giocatore.RICARICA_ENERGIA * 2.5 + 20.0, "vita %d stamina %.0f energia %.0f" % [g.vita, g.stamina, g.energia])
	await _fotogrammi(60 * 12)
	_verifica("pozioni: finito il tempo l'effetto sparisce", g.effetti.is_empty() and is_equal_approx(g.moltiplicatore_velocita(), 1.0),
			str(g.effetti))
	# Raccolta passandoci sopra (dopo il volo d'uscita).
	var r := Raccoglibile.new()
	r.cosa = "pozione"
	r.tipo_pozione = "stamina"
	r.taglia = "grande"
	r.lancio = Vector2(20, -160)
	r.position = g.position + Vector2(0, -20)
	stanza.add_child(r)
	await _fotogrammi(90)
	_verifica("pozioni: si raccolgono passandoci sopra", not is_instance_valid(r) and g.effetti.has("stamina")
			and float(g.effetti["stamina"]["forza"]) == 3.0, str(g.effetti))

	# Forziere a caso (non mimic): oggetti a caso, pozioni che saltano fuori e restano.
	var cripta := stanza.meccanismi["forziere_cripta"] as Forziere
	cripta.mimic = false
	cripta.interagisci(g)
	await _fotogrammi(110)
	var uscite := cripta.pozioni_uscite.filter(func(x: Node) -> bool: return is_instance_valid(x))
	_verifica("forzieri: oggetti a caso, almeno una pozione, niente storia", cripta.aperto and cripta.contenuto.has("pozioni")
			and not cripta.contenuto.has("frammento") and uscite.size() == (cripta.contenuto["pozioni"] as Array).size(), str(cripta.contenuto))
	_verifica("forzieri: le pozioni escono e cadono a terra, e restano", uscite.all(func(x: Raccoglibile) -> bool:
			return x.permanente and x.lancio == Vector2.ZERO), str(uscite.map(func(x: Raccoglibile) -> String: return "%s %s %s" % [x.global_position, x.lancio, x.permanente])))
	var diversi := {}
	for i in 30:
		diversi[JSON.stringify(Bottino.per_forziere(false, caso))] = true
	_verifica("forzieri: il contenuto cambia ogni volta", diversi.size() > 15, "%d diversi" % diversi.size())

	# Mimic: aperto si sveglia, morde, battuto lascia pozioni migliori; non diventa una nemesi.
	var galleria := stanza.meccanismi["forziere_galleria"] as Forziere
	galleria.mimic = true
	await _sposta(galleria.global_position + Vector2(-40, 0), 1)
	g = _g()
	galleria.interagisci(g)
	await _fotogrammi(40)
	var mimic: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mimic":
			mimic = n
	_verifica("mimic: il forziere si sveglia e diventa un nemico", mimic != null and not galleria.visible
			and galleria.contenuto.get("mimic", false) and not galleria.puo_interagire())
	await _scatta("mimic_sveglio")
	if mimic != null:
		await _fotogrammi(60)
		var vita := g.vita
		for i in 240:
			await _fotogrammi(1)
			if g.vita < vita:
				break
		_verifica("mimic: salta addosso e morde", g.vita < vita and Rapporto.contatore("balzi_saltatore") > 0, "vita %d -> %d" % [vita, g.vita])
		var nemesi_prima := Memoria.nemesi.size()
		Memoria.nemico_ha_ucciso(mimic)
		_verifica("mimic: non diventa una nemesi", Memoria.nemesi.size() == nemesi_prima)
		for i in 10:
			if mimic.stato == Nemico.Stato.MORTO:
				break
			mimic.subisci(3, mimic.global_position + Vector2(-20, 0), 50.0, "mischia", {"famiglia": "spada"})
			await _fotogrammi(10)
		var lasciate := mimic.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v["cosa"] == "pozione" and v["taglia"] != "piccola")
		_verifica("mimic: battuto lascia pozioni migliori", mimic.stato == Nemico.Stato.MORTO and lasciate.size() >= 2,
				str(mimic.bottino_lasciato))
		await _fotogrammi(40)
		await _scatta("mimic_bottino")
	# Un nemico forte battuto con i dardi: quello che lascia esce davvero nella stanza.
	var mago: Nemico = null
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).tipo == "mago" and (n as Nemico).stato != Nemico.Stato.MORTO:
			mago = n
	if mago != null:
		var prima_r := get_tree().get_nodes_in_group("raccoglibili").size()
		var seme := 1
		for prova_seme in range(1, 60):   # un seme con cui lascia qualcosa: la prova guarda che esca davvero
			var r_prova := RandomNumberGenerator.new()
			r_prova.seed = prova_seme
			if not Bottino.per_nemico("mago", int(mago.get("_forza")), false, "dardi", r_prova).is_empty():
				seme = prova_seme
				break
		(mago.get("_caso") as RandomNumberGenerator).seed = seme
		mago.stato = Nemico.Stato.FERMO
		mago.subisci(99, mago.global_position + Vector2(-30, 0), 50.0, "tiro", {"munizione": "dardi"})
		await _fotogrammi(80)
		var fuori := mago.bottino_lasciato.filter(func(v: Dictionary) -> bool: return v["cosa"] in ["pozione", "dardi", "frecce"]).size()
		_verifica("bottino: il nemico forte lascia gli oggetti nella stanza", not mago.bottino_lasciato.is_empty() and mago.bottino_lasciato.all(func(v: Dictionary) -> bool:
				return v["cosa"] != "pozione" or v["tipo"] != "mana")
				and get_tree().get_nodes_in_group("raccoglibili").size() >= prima_r + fuori, str(mago.bottino_lasciato))
	_principale.ricomincia_stanza()
	await _fotogrammi(30)


func _prova_sotterraneo() -> void:
	# Muro crepato, pozzo, arrampicata con la stamina, acqua con il respiro, assi di legno.
	_principale.ricomincia_stanza()
	await _fotogrammi(30)
	var stanza: Stanza = _principale.stanza
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var muro := stanza.meccanismi["muro_ripiano"] as Struttura
	await _sposta(Vector2(216, Stanza.PAVIMENTO), -1)
	for i in 8:
		if not muro.integra:
			break
		await _tocca("attacca")
		await _fotogrammi(24)
	await _fotogrammi(4)
	_verifica("sotterraneo: il muro crepato si rompe a colpi", not muro.integra and stanza.condizione("rotto:muro_ripiano"))
	# Nella stanzetta e giù per il pozzo.
	Input.action_press("sinistra")
	for i in 240:
		await _fotogrammi(1)
		if _g().global_position.x < 124.0:
			Input.action_release("sinistra")   # sopra il buco si lascia: tenendo verso la parete ci si aggrapperebbe
		if _g().global_position.y > Stanza.SOTTO:
			break
	Input.action_release("sinistra")
	for i in 120:
		await _fotogrammi(1)
		if _g().is_on_floor() and _g().global_position.y > Stanza.SOTTO:
			break
	g = _g()
	_verifica("sotterraneo: giù per il pozzo fino in fondo", absf(g.global_position.y - Stanza.PAVIMENTO_SOTTO) < 3.0, str(g.global_position.round()))
	await _fotogrammi(20)
	_verifica("sotterraneo: la telecamera mostra il sotterraneo", stanza.sotto_terra and g.camera.limit_bottom == Stanza.FONDO_SOTTO)
	await _scatta("sotterraneo_fondo_pozzo")
	# Arrampicata sulla parete est del pozzo: salto verso la parete e si resta aggrappati.
	await _sposta(Vector2(134, Stanza.PAVIMENTO_SOTTO), 1)
	await _fotogrammi(20)
	Input.action_press("destra")
	Input.action_press("salta")   # salto pieno: la parete comincia sopra la testa
	for i in 40:
		await _fotogrammi(1)
		if _g().stato == Giocatore.Stato.ARRAMPICATA:
			break
	Input.action_release("salta")
	Input.action_release("destra")
	g = _g()
	_verifica("arrampicata: ci si aggrappa saltando verso la parete", g.stato == Giocatore.Stato.ARRAMPICATA, Giocatore.Stato.keys()[g.stato])
	_verifica("arrampicata: mani e piedi toccano la parete, non ci entrano", is_equal_approx(g.sprite.position.x, -Giocatore.SCOSTA_DAL_MURO),
			"%.1f" % g.sprite.position.x)
	var prima := g.stamina
	await _fotogrammi(60)
	var appeso := prima - g.stamina
	Input.action_press("su")
	await _fotogrammi(60)
	Input.action_release("su")
	var salito := prima - g.stamina - appeso
	_verifica("arrampicata: restare appesi stanca, salire stanca di più", appeso > 4.0 and salito > appeso * 1.5,
			"appeso %.1f salito %.1f" % [appeso, salito])
	await _scatta("arrampicata")
	g.stamina = 3.0
	await _fotogrammi(40)
	_verifica("arrampicata: senza stamina si cade", g.stato != Giocatore.Stato.ARRAMPICATA and g.get("_esausto"))
	for i in 200:
		await _fotogrammi(1)
		if _g().is_on_floor():
			break
	await _fotogrammi(90)
	_verifica("arrampicata: a terra la stamina torna", _g().stamina > 50.0 and not _g().get("_esausto"), "%.0f" % _g().stamina)
	# Acqua: dentro si nuota, sotto la superficie il respiro cala, a zero si perde vita.
	g = _g()
	g.global_position = Vector2(620, 1090)
	g.velocity = Vector2.ZERO
	await _fotogrammi(4)
	_verifica("acqua: dentro si nuota", g.stato == Giocatore.Stato.NUOTO and g.in_acqua)
	Input.action_press("giu")
	await _fotogrammi(60)
	Input.action_release("giu")
	_verifica("acqua: sott'acqua il respiro cala", g.sott_acqua and g.respiro < Giocatore.RESPIRO_MASSIMO - 5.0, "%.0f" % g.respiro)
	# Revisione 62 (09 C-11): la barra del respiro si guarda qui, sott'acqua col respiro calato (dopo, a galla, era già piena
	# e il controllo passava comunque). Solo il respiro: la stamina dell'arrampicata può essere ancora in vista.
	var barre: Object = _principale.hud.get("_barre")
	_verifica("hud: barre di stamina e respiro (sott'acqua si vede il respiro)", barre != null and bool(barre.call("visibile", "respiro")),
			"respiro %.0f" % g.respiro)
	await _scatta("sott_acqua")
	var vita := g.vita
	g.respiro = 0.5
	Input.action_press("giu")
	await _fotogrammi(120)
	Input.action_release("giu")
	_verifica("acqua: senza respiro si perde vita", g.vita < vita, "vita %d -> %d" % [vita, g.vita])
	g.vita = Giocatore.VITA_MASSIMA
	g.vita_cambiata.emit(g.vita, Giocatore.VITA_MASSIMA)
	Impostazioni.scrivi("acc/respiro_infinito", true)
	g.respiro = 60.0
	Input.action_press("giu")
	await _fotogrammi(60)
	Input.action_release("giu")
	_verifica("accessibilità: respiro infinito", is_equal_approx(g.respiro, 60.0), "%.1f" % g.respiro)
	Impostazioni.scrivi("acc/respiro_infinito", false)
	for i in 300:
		await _fotogrammi(1)
		if not _g().sott_acqua:
			break
	await _fotogrammi(100)
	_verifica("acqua: a galla il respiro torna", not _g().sott_acqua and _g().respiro > 90.0, "%.0f" % _g().respiro)
	# A galla senza comandi si resta con la testa fuori, sempre (0.1.53: prima si restava 4 px sotto e si annegava piano).
	var sotto_volte := 0
	for i in 120:
		await _fotogrammi(1)
		if _g().sott_acqua:
			sotto_volte += 1
	_verifica("acqua: a galla la testa resta fuori", sotto_volte == 0 and _g().in_acqua, "sotto %d fotogrammi su 120" % sotto_volte)
	# Tornati al pieno, le barre spariscono (prima la stamina restava appena sotto il pieno e la barra non spariva).
	for parte: float in [0.99, 0.997]:
		_g().stamina = Giocatore.STAMINA_MASSIMA * parte
		await _fotogrammi(2)
	_g().stamina = Giocatore.STAMINA_MASSIMA
	_g().respiro = Giocatore.RESPIRO_MASSIMO
	await _fotogrammi(30)   # dalla 0.1.50 le barre svaniscono in 0,25 s invece di sparire di colpo
	_verifica("hud: al pieno le barre spariscono", not _principale.hud.fiato_visibile())
	# Assi di legno: si rompono e sotto c'è la fossa.
	g = _g()
	g.global_position = Vector2(316, Stanza.PAVIMENTO_SOTTO - 2)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	await _tieni("destra", 2)
	var assi := stanza.meccanismi["assi"] as Struttura
	for i in 6:
		if not assi.integra:
			break
		await _tocca("attacca")
		await _fotogrammi(24)
	_verifica("sotterraneo: le assi di legno si rompono", not assi.integra)
	Impostazioni.ripristina()
	_principale.ricomincia_stanza()
	await _fotogrammi(30)



func _prova_atmosfera_zone(g: Giocatore) -> void:
	# Riga 12b: una tinta d'accento per zona nella nebbia, cenere che cade, corvi che volano via quando ti avvicini.
	var st: Stanza = _principale.stanza
	# Controllo da capo (#23/#24): nei livelli la tinta viene dal tema (cuore della cripta, rifugio, spedizioni).
	var temi_ok := true
	for nome: String in ["cripta_cuore", "spedizione_pozzo", "cripta_prova"]:
		var finto := Stanza.new()
		finto.livello = {"tema": String(Livello.carica(nome).get("tema", ""))}
		var z := finto.zona_di(Vector2.ZERO)
		temi_ok = temi_ok and Stanza.COLORI_ZONA.has(z) and (z != "cripta" or nome == "cripta_prova")
		finto.free()
	_verifica("atmosfera: ogni livello ha la tinta del suo tema (#23/#24)", temi_ok)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var cripta := st.zona_tinta
	await _sposta(Vector2(1700, Stanza.PAVIMENTO), 1)
	await _fotogrammi(20)
	var galleria := st.zona_tinta
	var colore: Color = ((st._nebbie[0] as ColorRect).material as ShaderMaterial).get_shader_parameter("colore")
	await _fotogrammi(120)
	colore = ((st._nebbie[0] as ColorRect).material as ShaderMaterial).get_shader_parameter("colore")
	_verifica("atmosfera: la nebbia prende la tinta della zona (cripta blu, galleria brace)",
			cripta == "cripta" and galleria == "galleria" and colore.r > colore.b,
			"%s -> %s, colore %s" % [cripta, galleria, colore])
	var cenere := st.get_node_or_null("Cenere") as GPUParticles2D   # riga 58: sulla scheda video
	_verifica("atmosfera: cade la cenere", cenere != null and cenere.amount > 0 and cenere.emitting, str(cenere != null))
	var corvi := get_tree().get_nodes_in_group("corvi")
	var c := Corvo.new()
	c.position = g.global_position + Vector2(200.0, 0.0)
	st.add_child(c)
	await _fotogrammi(5)
	var posato := not c.in_volo
	c.global_position = g.global_position + Vector2(60.0, 0.0)
	await _fotogrammi(10)
	_verifica("atmosfera: ci sono corvi posati e volano via quando ti avvicini", corvi.size() >= 1 and posato and c.in_volo,
			"corvi %d, posato %s, in volo %s" % [corvi.size(), posato, c.in_volo])
	await _fotogrammi(10)


func _prova_ambiente_arma(g: Giocatore) -> void:
	# Riga 15: un nemico appena colpito che finisce sugli spuntoni prende un critico; un fendente spegne una torcia e al buio
	# i nemici vedono meno; la torcia si riaccende da sola.
	var st: Stanza = _principale.stanza
	var n := _bersaglio_colpi("scheletro", 70.0)
	await _fotogrammi(2)
	var vita0 := n.vita
	n.subisci(1, g.global_position, 10.0, "mischia", {"famiglia": "spada"})
	var spinto := n.spinto_da_chi_gioca()
	var prima := Rapporto.contatore("critici_ambiente")
	Spuntoni.ferisci(n, n.global_position, {}, 100.0, "spuntoni")
	_verifica("ambiente: un nemico appena colpito spinto sugli spuntoni prende un critico", spinto
			and Rapporto.contatore("critici_ambiente") == prima + 1 and vita0 - n.vita >= 4,
			"spinto %s, critici %d -> %d, vita %d -> %d" % [spinto, prima, Rapporto.contatore("critici_ambiente"), vita0, n.vita])
	n.queue_free()
	await _fotogrammi(5)
	# Revisione 62 (10 C-03): una torcia lontana dalle altre (spenta lei, attorno è buio davvero); nemico e chi gioca accanto
	# a lei; la vista si misura con la torcia accesa e spenta e deve calare (prima "<=" era vero per forza).
	var torcia: Dictionary = {}
	for t: Dictionary in st.get("_torce"):
		if not t.has("dove") or float(t.get("spenta", 0.0)) > 0.0:
			continue
		var sola := true
		for altra: Dictionary in st.get("_torce"):
			if altra != t and altra.has("dove") and (altra["dove"] as Vector2).distance_to(t["dove"]) < Stanza.LUCE_TORCIA + 80.0:
				sola = false
		if sola:
			torcia = t
			break
	var dove: Vector2 = torcia.get("dove", Vector2.ZERO)
	var luce_prima := st.illuminato(dove)
	var n2 := _bersaglio_colpi("scheletro", 40.0)
	await _fotogrammi(2)
	var pos_g := g.global_position
	var punto_n := dove + Vector2(-30, 40)
	var punto_g := dove + Vector2(30, 40)
	n2.global_position = punto_n
	g.global_position = punto_g   # solo per la misura, nello stesso fotogramma: poi torna dov'era
	var vista_luce: float = n2.call("_vista_efficace", g)
	var spente := st.spegni_torce_vicino(dove, 5.0)
	var buio := not st.illuminato(punto_n) and not st.illuminato(punto_g)
	var vista_buio: float = n2.call("_vista_efficace", g)
	g.global_position = pos_g
	g.velocity = Vector2.ZERO
	if not torcia.is_empty():
		torcia["spenta"] = 0.05
	await _fotogrammi(10)
	_verifica("ambiente: una torcia si spegne, al buio i nemici vedono meno, poi si riaccende", not torcia.is_empty() and luce_prima
			and spente == 1 and buio and float(torcia["spenta"]) <= 0.0 and vista_buio < vista_luce,
			"torcia %s, luce %s, spente %d, buio %s, vista %.0f -> %.0f" % [dove, luce_prima, spente, buio, vista_luce, vista_buio])
	n2.queue_free()
	await _fotogrammi(5)


func _prova_marea(g: Giocatore) -> void:
	# Riga 16: l'acqua sale e scende a fasi (con l'avviso prima), sotto il pavimento resta nel pozzo e sopra allaga la
	# stanza; la grata è aperta solo con l'acqua bassa; la stanza "cisterna" del livello di prova ha marea e sacca d'aria.
	var st: Stanza = _principale.stanza
	var m := Marea.new()
	m.dati = {"nome": "prova", "stanza": Rect2(2300, 300, 400, 300), "pozzo": [2450, 2550], "pavimento": 480.0, "fondo": 560.0,
			"basso": 540.0, "alto": 420.0, "tempi": [0.3, 0.4, 0.6, 0.4, 0.6], "danno": 0.0,
			"grate": [{"dove": Vector2(2500, 560), "alto": 60.0}]}
	st.add_child(m)
	var fasi: Array = []
	m.cambiata.connect(func(f: String) -> void: fasi.append(f))
	var largo_basso := (m.acqua["rett"] as Rect2).size.x
	var piu_alto := 9999.0
	var largo_alto := 0.0
	var grata_chiusa := false
	for i in 200:
		await _fotogrammi(1)
		piu_alto = minf(piu_alto, float(m.acqua["superficie"]))
		largo_alto = maxf(largo_alto, (m.acqua["rett"] as Rect2).size.x)
		if m.fase == "alta" and not (m.get("_grate")[0] as Porta).aperta:
			grata_chiusa = true
	_verifica("marea: bassa, avviso, sale, alta, scende; nel pozzo da bassa, tutta la stanza da alta; grata chiusa con l'acqua alta",
			fasi.slice(0, 4) == ["avviso", "sale", "alta", "scende"] and piu_alto <= 421.0 and is_equal_approx(largo_basso, 100.0)
			and is_equal_approx(largo_alto, 400.0) and grata_chiusa, "fasi %s, alto %.0f, largo %.0f -> %.0f, grata %s"
			% [fasi, piu_alto, largo_basso, largo_alto, grata_chiusa])
	m.queue_free()
	var def := Livello.carica("cripta_prova")
	var trovata := false
	for seme in range(1, 60):
		var l := Livello.costruisci(def, seme)
		if not (l.get("maree", []) as Array).is_empty() and not (l.get("sacche", []) as Array).is_empty():
			trovata = Livello.controlla(l).is_empty()
			break
	_verifica("marea: la cisterna del livello di prova ha marea e sacca d'aria, senza difetti", trovata)
	# Revisione 62 (10 C-17): nella sacca d'aria il fiato torna anche sott'acqua; appena fuori, sott'acqua, cala. Misurato con
	# la funzione del giocatore, nello stesso fotogramma (la stanza di prova finge per un attimo di avere una sacca).
	var livello_prima: Dictionary = st.livello
	var sacca := Rect2(560, 1060, 80, 60)
	var pos_prima := g.global_position
	var sott_prima := g.sott_acqua
	st.livello = {"sacche": [sacca], "acque": Stanza.ACQUE}
	g.sott_acqua = true
	g.global_position = sacca.get_center() + Vector2(0, 36)
	g.respiro = 40.0
	g.call("_aggiorna_fiato", 0.5)
	var nella_sacca := g.respiro
	g.global_position = sacca.get_center() + Vector2(200, 36)
	g.respiro = 40.0
	g.call("_aggiorna_fiato", 0.5)
	var fuori_sacca := g.respiro
	st.livello = livello_prima
	g.global_position = pos_prima
	g.sott_acqua = sott_prima
	g.respiro = Giocatore.RESPIRO_MASSIMO
	_verifica("marea: nella sacca d'aria il fiato torna, fuori sott'acqua cala", nella_sacca > 40.0 and fuori_sacca < 40.0,
			"nella sacca %.1f, fuori %.1f (da 40)" % [nella_sacca, fuori_sacca])
	await _fotogrammi(5)


func _prova_forze(g: Giocatore) -> void:
	# Riga 17: una corrente sposta chi gioca; tenendo "àncora" quasi non lo sposta e consuma stamina; il tasto a schermo
	# compare solo dentro una forza.
	var st: Stanza = _principale.stanza
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	_rilascia_tutto()
	await _fotogrammi(10)
	var fermi: Array = []   # un nemico accanto (lo scheletro a x 640) fermava la spinta e falsava il confronto
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).global_position.distance_to(g.global_position) < 260.0 and not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermi.append(n)
	st.forze_extra = [{"tipo": "corrente", "rett": Rect2(300, 300, 600, 220), "verso": Vector2(1, 0), "forza": 600.0}]
	var x0 := g.global_position.x
	await _fotogrammi(40)
	var spinto := g.global_position.x - x0
	var dentro := g.in_forza
	var tasto_ancora: TouchScreenButton = ((_principale.hud.get("_pulsanti") as Dictionary).get("ancora", {}) as Dictionary).get("nodo")
	var tasto_dentro := tasto_ancora != null and tasto_ancora.visible   # revisione 62 (10 C-17)
	g.global_position.x = 600.0
	g.velocity = Vector2.ZERO
	g.stamina = Giocatore.STAMINA_MASSIMA
	await _fotogrammi(2)
	Input.action_press("ancora")
	x0 = g.global_position.x
	await _fotogrammi(40)
	var con_ancora := g.global_position.x - x0
	var stamina := g.stamina
	Input.action_release("ancora")
	st.forze_extra = []
	await _fotogrammi(10)
	_verifica("forze: la corrente spinge, con l'àncora quasi niente e cala la stamina", dentro and spinto > 20.0
			and absf(con_ancora) < spinto * 0.35 and stamina < Giocatore.STAMINA_MASSIMA,
			"spinto %.0f, con l'àncora %.0f, stamina %.0f" % [spinto, con_ancora, stamina])
	var tasto_fuori := tasto_ancora != null and not tasto_ancora.visible
	_verifica("forze: fuori dalle forze niente àncora", not g.in_forza)
	_verifica("forze: il tasto «Àncora» a schermo c'è solo dentro una forza", tasto_dentro and tasto_fuori,
			"dentro %s, fuori nascosto %s" % [tasto_dentro, tasto_fuori])
	# Revisione 62 (10 C-17): la trazione tira verso il suo centro, da una parte e dall'altra.
	var tirati := []
	for centro_x: float in [900.0, 300.0]:
		g.global_position = Vector2(600, Stanza.PAVIMENTO - 1.0)
		g.velocity = Vector2.ZERO
		g.set("_v_forza", Vector2.ZERO)   # la spinta di prima ha la sua inerzia: ogni caso parte da fermo
		await _fotogrammi(4)
		st.forze_extra = [{"tipo": "trazione", "rett": Rect2(300, 300, 600, 220), "centro": Vector2(centro_x, Stanza.PAVIMENTO - 20.0),
				"forza": 600.0}]
		var xt := g.global_position.x
		await _fotogrammi(30)
		tirati.append(g.global_position.x - xt)
		st.forze_extra = []
		await _fotogrammi(4)
	_verifica("forze: la trazione tira chi gioca verso il suo centro", float(tirati[0]) > 15.0 and float(tirati[1]) < -15.0,
			"verso destra %.0f, verso sinistra %.0f" % [tirati[0], tirati[1]])
	g.stamina = Giocatore.STAMINA_MASSIMA
	for n: Variant in fermi:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)


func _prova_mondo_vivo(g: Giocatore) -> void:
	# Riga 58 (issue #25 punto 10): niente di fermo nel mondo. Drappi, edera, gabbie e lampadari si muovono col vento;
	# topi che zampettano e scappano da chi gioca; gocce dai soffitti; vita lontana negli sfondi; particelle d'ambiente
	# sulla scheda video.
	var st: Stanza = _principale.stanza
	var mossi := get_tree().get_nodes_in_group("mossi_dal_vento")
	var col_vento := mossi.filter(func(n: Node) -> bool: return (n as CanvasItem).material is ShaderMaterial \
			and ((n as CanvasItem).material as ShaderMaterial).shader.code.contains("VERTEX.x +="))
	_verifica("mondo vivo: drappi, edera, gabbie e lampadari mossi dal vento", mossi.size() >= 6 and col_vento.size() == mossi.size(),
			"%d mossi" % mossi.size())
	var topi := get_tree().get_nodes_in_group("topi")
	var topo: Topo = null
	for t: Node in topi:
		if st.is_ancestor_of(t):
			topo = t
			break
	var scappa := false
	if topo != null:
		var x0 := topo.position.x
		await _fotogrammi(60)
		var si_muove: bool = absf(topo.position.x - x0) > 0.5 or float(topo.get("_pausa")) > 0.0
		g.global_position = topo.global_position + Vector2(-40.0, 0.0)
		await _fotogrammi(10)
		scappa = topo.in_fuga and si_muove
	_verifica("mondo vivo: ci sono topi e scappano quando arrivi", topi.size() >= 2 and scappa, "%d topi" % topi.size())
	var gocce := get_tree().get_nodes_in_group("gocce")
	_verifica("mondo vivo: gocce che cadono dai soffitti (scheda video)", gocce.size() >= 3
			and gocce.all(func(n: Node) -> bool: return n is GPUParticles2D and (n as GPUParticles2D).emitting), "%d" % gocce.size())
	var lontana := get_tree().get_nodes_in_group("vita_lontana").size()
	var lanterne := 0
	if is_instance_valid(st.sfondo_3d):
		lanterne = (st.sfondo_3d.get("_lanterne") as Array).size()
	_verifica("mondo vivo: vita lontana negli sfondi (corvi negli strati 2D o lanterne nella sala 3D)", lontana >= 2 or lanterne >= 2,
			"%d corvi, %d lanterne" % [lontana, lanterne])
	var cenere := st.get_node_or_null("Cenere")
	_verifica("mondo vivo: cenere e pulviscolo sulla scheda video", cenere is GPUParticles2D and st.get("_pulviscolo") is GPUParticles2D, "")


func _prova_eventi(g: Giocatore) -> void:
	# Riga 20 (fase 15.8): terremoto annunciato (polvere e ombre a terra) prima dei sassi; faro che passa e illumina;
	# ponte che si annuncia e poi beccheggia portando chi ci sta sopra.
	var st: Stanza = _principale.stanza
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)   # un colpo di un nemico dopo 19 fotogrammi faceva fallire il controllo ogni tanto (05/12)
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	g.vita = Giocatore.VITA_MASSIMA
	var t := st.aggiungi_evento({"tipo": "terremoto", "rett": Rect2(560, Stanza.PAVIMENTO - 220, 80, 200), "ogni": [60, 60],
			"detriti": 1, "avviso": 1.2})
	await _fotogrammi(2)
	t.scuoti_ora()
	await _fotogrammi(2)
	var punti: Array = t.punti_di_caduta()
	if not punti.is_empty():
		g.global_position = punti[0] as Vector2   # proprio sull'ombra
	var avviso_f := 0
	var vita0 := g.vita
	for i in 180:
		await _fotogrammi(1)
		if t.in_avviso():
			avviso_f += 1
		if g.vita < vita0:
			break
	_verifica("eventi: il terremoto si annuncia per più di un secondo, poi il sasso cade dove c'era l'ombra e ferisce",
			avviso_f >= 60 and g.vita < vita0, "avviso %d fotogrammi, vita %d -> %d" % [avviso_f, vita0, g.vita])
	# Controllo da capo (riga 20): il masso grande resta a terra come maceria (prima tutto spariva dopo 4 s); a colpi si rompe.
	g.global_position = Vector2(480, Stanza.PAVIMENTO)
	for i in 120:
		await _fotogrammi(1)
		if not t.macerie().is_empty():
			break
	await _fotogrammi(60 * 6)
	var rimaste: Array = t.macerie()
	var rotta := false
	if not rimaste.is_empty():
		var m := rimaste[0] as Rompibile
		m.subisci(1, m.global_position + Vector2(-20, 0), 0.0)
		m.subisci(1, m.global_position + Vector2(-20, 0), 0.0)
		await _fotogrammi(3)
		rotta = not is_instance_valid(m)
	_verifica("eventi: il soffitto crollato resta come maceria e si rompe a colpi", rimaste.size() == 1 and rotta,
			"macerie %d, rotta %s" % [rimaste.size(), rotta])
	st.eventi.erase(t)
	t.queue_free()
	g.vita = Giocatore.VITA_MASSIMA
	# Faro: un punto sotto il fascio è a volte illuminato e a volte no.
	var f := st.aggiungi_evento({"tipo": "faro", "centro": Vector2(600, Stanza.PAVIMENTO - 220), "raggio": 320, "periodo": 3.0,
			"apertura": 0.2, "ampiezza": 0.9})
	var punto := Vector2(720, Stanza.PAVIMENTO - 20)
	var acceso := 0
	var spento := 0
	for i in 200:
		await _fotogrammi(1)
		if f.illumina(punto):
			acceso += 1
		else:
			spento += 1
	_verifica("eventi: il fascio del faro passa e illumina a tratti", acceso > 5 and spento > 5 and (acceso < 200),
			"acceso %d, spento %d" % [acceso, spento])
	st.eventi.erase(f)
	f.queue_free()
	# Ponte che beccheggia: chi ci sta sopra resta sopra e si muove con lui; prima scricchiola (avviso).
	var p := st.aggiungi_evento({"tipo": "beccheggio", "ponte": [540.0, Stanza.PAVIMENTO - 70.0, 120.0], "ampiezza": 8.0,
			"inclina": 6.0, "periodo": 0.6, "avviso": 0.4, "durata": 1.8})
	await _fotogrammi(2)
	g.global_position = Vector2(600, Stanza.PAVIMENTO - 72.0)
	g.velocity = Vector2.ZERO
	var avviso_visto := false
	var onda_dopo_avviso := false
	var y_min := INF
	var y_max := -INF
	var caduto := false
	for i in 220:
		await _fotogrammi(1)
		if p.in_avviso_onda():
			avviso_visto = true
		if p.in_onda():
			onda_dopo_avviso = onda_dopo_avviso or avviso_visto
			y_min = minf(y_min, p.ponte.position.y)
			y_max = maxf(y_max, p.ponte.position.y)
		if g.global_position.y > Stanza.PAVIMENTO - 20.0:
			caduto = true
	_verifica("eventi: il ponte scricchiola, poi beccheggia e chi è sopra resta sopra", onda_dopo_avviso and y_max - y_min > 5.0
			and not caduto, "avviso poi onda %s, escursione %.1f, caduto %s" % [onda_dopo_avviso, y_max - y_min, caduto])
	st.eventi.erase(p)
	p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _aria_del_finto(f: Finto) -> ColorRect:
	for c: Node in f.get_children():
		if c is ColorRect:
			return c as ColorRect
	return null


func _prova_finti(g: Giocatore) -> void:
	# Riga 21 (fase 15.9): riflessi nell'acqua legati alla grafica; piattaforma finta che non regge, figura finta che
	# svanisce, pietra veggente che rivela per qualche secondo.
	var st: Stanza = _principale.stanza
	var acqua: Node = null
	for a: Node in get_tree().get_nodes_in_group("acque"):
		if st.is_ancestor_of(a) and not bool(a.get("pericolo")):
			acqua = a
			break
	var prima: Variant = Impostazioni.leggi("grafica/riflessi")
	Impostazioni.scrivi("grafica/riflessi", 1)
	Dispositivo.applica()
	await _fotogrammi(2)
	var acceso: bool = acqua != null and bool(acqua.call("riflessi"))
	Impostazioni.scrivi("grafica/riflessi", 0)
	Dispositivo.applica()
	await _fotogrammi(2)
	var spento: bool = acqua != null and not bool(acqua.call("riflessi"))
	Impostazioni.scrivi("grafica/riflessi", prima)
	Dispositivo.applica()
	_verifica("finti: i riflessi nell'acqua si accendono e si spengono con la grafica", acceso and spento,
			"acqua %s, acceso %s, spento %s" % [acqua != null, acceso, spento])
	# Piattaforma finta: chi ci salta sopra la attraversa.
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)
	var finta := st.aggiungi_finto("piattaforma", Rect2(560, Stanza.PAVIMENTO - 80, 96, 8))
	g.global_position = Vector2(608, Stanza.PAVIMENTO - 120)
	g.velocity = Vector2.ZERO
	await _fotogrammi(60)
	var attraversata := g.global_position.y > Stanza.PAVIMENTO - 10.0
	# Pietra veggente: guardandola i finti si rivelano, poi tornano come prima; la pietra si ricarica.
	var pietra := st.aggiungi_veggente(Vector2(660, Stanza.PAVIMENTO))
	await _fotogrammi(2)
	var poteva := pietra.puo_interagire()
	pietra.interagisci(g)
	await _fotogrammi(2)
	var rivelata := finta.rivelato()
	var scarica := not pietra.puo_interagire()
	for i in int((Veggente.RIVELA + 0.5) * 60):
		await _fotogrammi(1)
	var tornata := not finta.rivelato()
	_verifica("finti: la piattaforma finta non regge; la pietra veggente la rivela per qualche secondo e poi si ricarica",
			attraversata and poteva and rivelata and scarica and tornata, "attraversata %s, rivelata %s, scarica %s, tornata %s" % [
			attraversata, rivelata, scarica, tornata])
	# Figura finta: avvicinandosi svanisce.
	var figura := st.aggiungi_finto("figura", Rect2(Vector2(700, Stanza.PAVIMENTO), Vector2(-1, 0)))
	await _fotogrammi(5)
	var vista := figura.visible
	g.global_position = Vector2(680, Stanza.PAVIMENTO)
	await _fotogrammi(60)
	_verifica("finti: la figura finta svanisce quando ci si avvicina", vista and not figura.visible, "vista %s, ancora visibile %s" % [
			vista, figura.visible])
	# Revisione 62 (10 C-17): il muro finto si attraversa camminando e, mentre ci si è dentro, si vede appena.
	var fermi_muro: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if (n as Nemico).global_position.distance_to(Vector2(700, Stanza.PAVIMENTO)) < 300.0 and not (n as Nemico).in_tregua:
			(n as Nemico).tregua(true)
			fermi_muro.append(n)
	await _sposta(Vector2(640, Stanza.PAVIMENTO), 1)
	var muro := st.aggiungi_finto("muro", Rect2(690, Stanza.PAVIMENTO - 96, 32, 96))
	await _fotogrammi(3)
	var alfa_min := 1.0
	Input.action_press("destra")
	for i in 90:
		await _fotogrammi(1)
		alfa_min = minf(alfa_min, muro.modulate.a)
		if g.global_position.x > 760.0:
			break
	Input.action_release("destra")
	var passato := g.global_position.x > 730.0
	for n: Variant in fermi_muro:
		if is_instance_valid(n):
			(n as Nemico).tregua(false)
	_verifica("finti: il muro finto si attraversa e dentro si vede appena", passato and alfa_min < 0.6,
			"x %.0f, trasparenza minima %.2f" % [g.global_position.x, alfa_min])
	muro.queue_free()
	# Riga 63c (punto 1): l'aria ondeggia sopra ciò che è finto, con le altre cose d'atmosfera (profilo "nebbia"); si ferma
	# mentre la pietra veggente lo rivela e riparte dopo; con la nebbia spenta non c'è.
	var nebbia_prima: Variant = Dispositivo.profilo.get("nebbia", false)
	Dispositivo.profilo["nebbia"] = true
	var con_aria := st.aggiungi_finto("piattaforma", Rect2(560, Stanza.PAVIMENTO - 80, 96, 8))
	Dispositivo.profilo["nebbia"] = false
	var senza_aria := st.aggiungi_finto("piattaforma", Rect2(560, Stanza.PAVIMENTO - 80, 96, 8))
	Dispositivo.profilo["nebbia"] = nebbia_prima
	var aria_con := _aria_del_finto(con_aria)
	var aria_senza := _aria_del_finto(senza_aria)
	var aria_ok: bool = aria_con != null and aria_con.material is ShaderMaterial \
			and ((aria_con.material as ShaderMaterial).shader.resource_path == "res://shader/miraggio.gdshader")
	await _fotogrammi(3)
	var visibile_prima: bool = aria_con != null and aria_con.visible
	con_aria.rivela(1.0)
	await _fotogrammi(3)
	var ferma_rivelato: bool = aria_con != null and not aria_con.visible
	for i in 90:
		await _fotogrammi(1)
	var riparte: bool = aria_con != null and aria_con.visible
	_verifica("finti: l'aria ondeggia sopra il miraggio (si ferma mentre è rivelato, non c'è con la nebbia spenta)",
			aria_ok and aria_senza == null and visibile_prima and ferma_rivelato and riparte,
			"aria %s, senza %s, visibile %s, ferma %s, riparte %s" % [aria_ok, aria_senza == null, visibile_prima, ferma_rivelato, riparte])
	con_aria.queue_free()
	senza_aria.queue_free()
	for n: Node in [finta, pietra, figura]:
		if is_instance_valid(n):
			n.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_arena(g: Giocatore) -> void:
	# Riga 22 (fase 15.10): entrando le porte si chiudono; due ondate (la seconda arriva quando cade l'ultimo della prima);
	# la parete avanza mentre si combatte; vinta l'ultima le porte si riaprono. Poi: porte chiuse da un custode.
	var st: Stanza = _principale.stanza
	var def: Dictionary = Livello.carica("cripta_prova")
	def["traccia"] = ["ingresso", "arena", "uscita"]
	var liv := Livello.costruisci(def, 3)
	var nel_livello: bool = (liv.get("arene", []) as Array).size() == 1 and ((liv["arene"][0] as Dictionary)["rett"] as Rect2).size.x > 0.0
	_verifica("arena: la stanza arena del livello porta porte, ondate e parete nel mondo", nel_livello)
	await _sposta(Vector2(300, Stanza.PAVIMENTO), 1)
	var a := st.aggiungi_arena({"rett": Rect2(420, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[400.0, float(Stanza.PAVIMENTO), 70.0],
			[840.0, float(Stanza.PAVIMENTO), 70.0]], "ondate": [[["scheletro", 760.0, float(Stanza.PAVIMENTO)]],
			[["scheletro", 790.0, float(Stanza.PAVIMENTO)]]], "evocati": true,
			"stringe": {"lato": 1, "x": 830.0, "fino": 700.0, "velocita": 40.0}})   # 790: dietro la parete quando arriva
	await _fotogrammi(10)
	var aperte_prima := not a.porte_chiuse()
	g.global_position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var chiuse := a.porte_chiuse() and a.stato == "chiusa" and a.ondata == 1
	var largo0 := a.larghezza_libera()
	await _fotogrammi(90)
	var stretta := a.larghezza_libera() < largo0 - 20.0
	await _scatta("arena_chiusa")
	var gx := g.global_position.x
	g.global_position.x = 440.0
	await _fotogrammi(20)
	await _scatta("arena_porta")
	g.global_position.x = gx
	# Prima ondata battuta: arriva la seconda.
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			(n as Nemico).subisci(99, (n as Nemico).global_position + Vector2(10, 0), 0.0, "tiro")
	var seconda := false
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.ondata == 2:
			seconda = true
			break
	await _fotogrammi(10)
	# Revisione 62 (grave 5): la seconda ondata nasce sempre nella parte libera, mai dietro o dentro la parete che avanza.
	var dietro: Array = []
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena") and (n as Nemico).global_position.x > float(a.get("_muro_x")) - 16.0:
			dietro.append((n as Nemico).global_position.x)
	_verifica("arena: la seconda ondata nasce davanti alla parete che avanza", seconda and dietro.is_empty(),
			"parete a %.0f, nemici dietro %s" % [float(a.get("_muro_x")), dietro])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			(n as Nemico).subisci(99, (n as Nemico).global_position + Vector2(10, 0), 0.0, "tiro")
	for i in 200:
		await _fotogrammi(1)
		g.vita = Giocatore.VITA_MASSIMA
		if a.stato == "finita":
			break
	await _fotogrammi(60)
	_verifica("arena: entrando le porte si chiudono, la parete avanza, due ondate, poi le porte si riaprono", aperte_prima and chiuse
			and stretta and seconda and a.stato == "finita" and not a.porte_chiuse(),
			"aperte prima %s, chiuse %s, stretta %s (%.0f -> %.0f), seconda %s, stato %s" % [aperte_prima, chiuse, stretta, largo0,
			a.larghezza_libera(), seconda, a.stato])
	# 62e: finita l'arena, dove stava la parete si passa (prima restava solida davanti alla porta: chiusi dentro).
	for i in 300:
		if a.get("_muro") == null:
			break
		await _fotogrammi(1)
	var raggio := PhysicsRayQueryParameters2D.create(Vector2(790, Stanza.PAVIMENTO - 30), Vector2(870, Stanza.PAVIMENTO - 30),
			Effetti.S_MONDO)
	var urto := g.get_world_2d().direct_space_state.intersect_ray(raggio)
	_verifica("arena: vinta, la parete che stringeva non chiude più l'uscita", urto.is_empty(), str(urto.get("collider", "")))
	# Porte chiuse dal custode: battuto lui si aprono, anche se l'altro è vivo.
	g.global_position = Vector2(300, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var c := st.aggiungi_arena({"rett": Rect2(420, Stanza.PAVIMENTO - 200, 400, 200), "porte": [[400.0, float(Stanza.PAVIMENTO), 70.0]],
			"ondate": [[["scheletro", 760.0, float(Stanza.PAVIMENTO)], ["scheletro", 700.0, float(Stanza.PAVIMENTO)]]], "evocati": true,
			"custode": true})
	await _fotogrammi(10)
	g.global_position = Vector2(600, Stanza.PAVIMENTO)
	await _fotogrammi(10)
	var chiusa_c := c.porte_chiuse()
	var custode: Nemico = c.get("_custode")
	if custode != null:
		custode.subisci(99, custode.global_position + Vector2(10, 0), 0.0, "tiro")
	await _fotogrammi(90)
	_verifica("arena: battuto il custode le porte si aprono", chiusa_c and not c.porte_chiuse(), "chiusa %s, poi chiusa %s" % [
			chiusa_c, c.porte_chiuse()])
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		if n.has_meta("arena"):
			n.queue_free()
	for nodo: Node in [a, c]:
		nodo.queue_free()
	for p: Node in get_tree().get_nodes_in_group("porte"):
		if String(p.get("nome")).begins_with("arena_"):
			p.queue_free()
	await _sposta(Vector2(600, Stanza.PAVIMENTO), 1)


func _prova_elementi_nei_livelli() -> void:
	# Controllo da capo (02/12/2026): ciò che prima esisteva solo nella stanza di prova è un dato dei livelli. Il livello
	# "cripta_cuore" riusa le stanze di cripta_prova e ha arena, stanza di riposo (altare, Velata, lapide) e mid boss in
	# fondo (la Penitenza chiude le porte finché è viva); l'essenza persa e la mappa valgono anche nei livelli.
	var def := Livello.carica("cripta_cuore")
	var traccia: Array = def.get("traccia", [])
	var difetti: Array = []
	var fuori: Array = []
	var l := {}
	for seme in range(1, 21):
		var x := Livello.costruisci(def, seme)
		difetti.append_array(Livello.controlla(x))
		if x.is_empty() or x["stanze"].map(func(st: Dictionary) -> String: return st["tipo"]) != traccia:
			fuori.append(seme)
		elif l.is_empty():
			l = x
	_verifica("livelli come dati: il cuore della cripta riusa le stanze e rispetta la traccia (arena, riposo, mid boss)",
			traccia.has("mid_boss") and traccia.has("arena") and traccia.has("riposo") and fuori.is_empty() and difetti.is_empty(),
			"fuori %s, difetti %s" % [fuori, difetti.slice(0, 4)])
	var cose := {}
	for e: Dictionary in l.get("elementi", []):
		cose[String(e["cosa"])] = true
	var custodi := (l.get("arene", []) as Array).filter(func(a: Dictionary) -> bool: return bool(a.get("custode", false)))
	_verifica("livelli come dati: altare, Velata, lapide e scorciatoia arrivano nel mondo; il mid boss ha la sua arena", cose.has("riposo")
			and cose.has("npc") and cose.has("lapide") and cose.has("scorciatoia") and custodi.size() == 1, "%s, custodi %d" % [cose.keys(),
			custodi.size()])
	# Essenza persa in una stanza del livello: dopo il rimescolamento si ritrova nella stessa stanza.
	var crescita := Crescita.stato()
	var anticamera: Dictionary = (l["stanze"] as Array).filter(func(st: Dictionary) -> bool: return st["nome"] == "anticamera")[0]
	Crescita.essenza = 40
	Crescita.morte(Vector2.ZERO, 1, false, {"livello": "cripta_cuore", "stanza": "anticamera", "locale": Vector2(200, 432)})
	var altro := Livello.costruisci(def, 99)
	_principale.livello_attivo = altro
	_principale.ricomincia_stanza()
	await _fotogrammi(10)
	var st: Stanza = _principale.stanza
	var resti := st.find_children("*", "RestoEssenza", true, false)
	var dove_atteso := Vector2.INF
	for s2: Dictionary in altro["stanze"]:
		if s2["nome"] == "anticamera":
			dove_atteso = (s2["rett"] as Rect2).position + Vector2(200, 432)
	_verifica("livelli come dati: l'essenza persa resta nella stessa stanza anche quando le stanze si rimescolano",
			resti.size() == 1 and (resti[0] as Node2D).global_position.distance_to(dove_atteso) < 2.0,
			"resti %d, atteso %s" % [resti.size(), dove_atteso])
	_verifica("livelli come dati: nel livello ci sono l'altare di riposo, la Velata e la lapide",
			not st.find_children("*", "Riposo", true, false).is_empty() and not st.find_children("*", "Npc", true, false).is_empty()
			and not st.find_children("*", "Segreto", true, false).is_empty())
	# Mappa del livello: celle del suo luogo; la disposizione vecchia dello stesso livello si dimentica.
	var luogo := st.luogo_mappa()
	Crescita.esplora(Vector2(100, 100), "cripta_cuore@1")
	Crescita.esplora(Vector2(100, 100), luogo)
	_verifica("livelli come dati: la mappa si disegna anche nei livelli, una per disposizione", luogo.begins_with("cripta_cuore@")
			and not Crescita.celle_mappa(luogo).is_empty() and Crescita.celle_mappa("cripta_cuore@1").is_empty())
	# Il mid boss: entrati nella sua stanza le porte si chiudono e compare la Penitenza.
	var arena_boss: Arena = null
	for a: Node in st.get_tree().get_nodes_in_group("arene"):
		if (a as Arena).dati.get("custode", false):
			arena_boss = a
	var penitenza := false
	if arena_boss != null:
		await _sposta((arena_boss.dati["rett"] as Rect2).get_center() + Vector2(-200, 100))
		for i in 120:
			await _fotogrammi(1)
			for n: Node in st.get_tree().get_nodes_in_group("nemici"):
				if (n as Nemico).tipo == "penitenza":
					penitenza = true
			if penitenza:
				break
	_verifica("livelli come dati: nella stanza del mid boss le porte si chiudono e arriva la Penitenza",
			arena_boss != null and penitenza and arena_boss.porte_chiuse(), "arena %s penitenza %s" % [arena_boss != null, penitenza])
	Crescita.ripristina_stato(crescita)
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")


func _prova_percorso() -> void:
	# Riga 36: livelli in fila, varco d'uscita, passaggio col nome del livello che porta con sé chi gioca, salvataggi
	# vecchi convertiti, ritorno al primo livello.
	var ultimo := Vector2i(Percorso.mondi().size() - 1, (Percorso.mondi()[-1]["livelli"] as Array).size() - 1)
	var l1 := Percorso.costruisci(0, 1, 7)
	_verifica("percorso: mondi fatti di livelli in fila, il primo è la stanza di prova, dopo l'ultimo il sogno finisce",
			bool(Percorso.livello(0, 0).get("stanza_di_prova", false)) and Percorso.prossimo(0, 0) == Vector2i(0, 1)
			and Percorso.prossimo(ultimo.x, ultimo.y) == Vector2i(-1, -1) and Percorso.costruisci(0, 0, 1).is_empty()
			and l1.has("inizio") and Percorso.nome(0, 1).contains("\n"), Percorso.nome(0, 1))
	# Un salvataggio della versione 1 (prima della riga 36) si converte invece di sparire.
	var vero := Partita.percorso
	var dati_veri := Partita.dati.duplicate(true)
	Partita.percorso = "user://prova_partita_v1.cfg"
	var cfg := ConfigFile.new()
	cfg.set_value("partita", "versione", 1)
	cfg.set_value("partita", "dati", {"sogno": 4, "ondata": 2, "completato": false, "vita": 3})
	Salvataggio.scrivi_cfg(cfg, Partita.percorso)
	Partita.carica()
	var convertito := Partita.esiste() and int(Partita.dati.get("sogno", 0)) == 4 and int(Partita.dati.get("livello", -1)) == 0 \
			and Partita.dati.has("mondo") and Partita.dati.has("seme")
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = dati_veri
	_verifica("percorso: un salvataggio della versione 1 si converte al formato nuovo", convertito)
	# Varco della stanza di prova: chiuso finché il sogno non si quieta, poi porta al livello dopo.
	var s: Stanza = _principale.stanza
	await _fotogrammi(3)
	var chiuso := s.uscita != null and not s.uscita.aperta
	s.sogno_completato = true
	await _fotogrammi(3)
	var aperto := s.uscita != null and s.uscita.aperta and s.uscita.puo_interagire()
	var g := _g()
	g.position = s.uscita.position + Vector2(50, -4)   # a destra: a sinistra c'è il pozzo
	g.velocity = Vector2.ZERO
	await _fotogrammi(30)
	await _scatta("varco")
	g.vita = 3
	g.munizioni["dardi"] = 7
	g.monete = 17   # revisione 62, grave 3 (scelta 1 di Vincenzo): monete, fiasche e pozioni in corso passano il varco
	g.fiasche = 1
	g.bevi("velocita", "grande")
	var passati: int = _principale.livelli_passati
	s.uscita.interagisci(g)
	var attesa := 0
	var nome_visto := false
	while _principale.livelli_passati == passati and attesa < 400:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	await _scatta("nome_del_livello")
	nome_visto = _principale._scritta_velo.text == Percorso.nome(0, 1)
	while _principale._in_transizione and attesa < 800:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(20)
	await _scatta("livello_dopo")
	var g2 := _g()
	var portato := g2 != g and g2.vita == 3 and int(g2.munizioni.get("dardi", 0)) == 7 and g2.monete == 17 and g2.fiasche == 1 \
			and g2.effetti.has("velocita")
	var nel_livello: bool = _principale.livello_attuale == 1 and not _principale.stanza.livello.is_empty()
	_verifica("percorso: il varco si apre a sogno quieto e porta al livello dopo col suo nome, chi gioca porta vita, munizioni, monete, fiasche e pozioni",
			chiuso and aperto and nome_visto and portato and nel_livello, "chiuso %s, aperto %s, nome %s, portato %s, livello %s" % [
			chiuso, aperto, nome_visto, portato, nel_livello])
	# Il salvataggio a metà mondo ricorda il livello raggiunto.
	var salvato := Partita.dati.duplicate(true)
	Partita.percorso = "user://prova_partita_livello.cfg"
	var ok := Partita.salva(_principale)
	var ricorda: bool = ok and int(Partita.dati.get("livello", 0)) == 1 and int(Partita.dati.get("seme", 0)) == _principale.seme_livello
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("percorso: il salvataggio ricorda il livello raggiunto e il suo seme", ricorda)
	# Dopo l'ultimo livello si torna al primo, un sogno più avanti.
	var sogno_prima: int = _principale.sogno
	var uscita2: Uscita = _principale.stanza.uscita
	var finito := false
	var livelli_visti: Array = [_principale.livello_attuale]
	for giro in (Percorso.mondi()[0]["livelli"] as Array).size():   # uno per livello rimasto, fino a tornare al primo
		uscita2 = _principale.stanza.uscita
		if uscita2 == null:
			break
		passati = _principale.livelli_passati
		uscita2.interagisci(_g())
		attesa = 0
		while (_principale.livelli_passati == passati or _principale._in_transizione) and attesa < 900:
			await _fotogrammi(1)
			attesa += 1
		livelli_visti.append(_principale.livello_attuale)
		if _principale.livello_attuale == 0:
			break
	finito = _principale.livello_attuale == 0 and _principale.stanza.livello.is_empty() and _principale.sogno == sogno_prima + 1
	_principale.sogno = sogno_prima
	_verifica("percorso: dopo l'ultimo livello il sogno ricomincia dalla stanza di prova", finito,
			"uscita %s, livelli %s" % [uscita2 != null, livelli_visti])
	_principale.call("_al_primo_livello")
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_riposo() -> void:
	# Riga 41: la fiasca cura e si consuma (un colpo mentre si beve la fa perdere), l'altare del riposo la ricarica e
	# segna il punto da cui riprendere, la catena della torre si cala solo da sopra e poi resta: da sotto si sale.
	var crescita_vera := Crescita.stato()
	# Riga 46: dopo i finali il personaggio restava nel salone e un boia sveglio lo uccideva a metà di questa prova (il
	# cambio di stanza dopo la morte rompeva anche la prova del portale): si parte da una stanza nuova, nemici in tregua.
	while _principale._in_transizione:
		await _fotogrammi(1)
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var st: Stanza = _principale.stanza
	g.position = Vector2(470, Stanza.PAVIMENTO)
	g.velocity = Vector2.ZERO
	await _fotogrammi(10)
	g.fiasche = Giocatore.FIASCHE
	g.vita = 2
	var bevuta := g.bevi_fiasca()
	await _fotogrammi(60)
	var curato := bevuta and g.vita == mini(g.vita_massima(), 2 + Giocatore.FIASCA_CURA) and g.fiasche == Giocatore.FIASCHE - 1
	g.vita = 2
	g.bevi_fiasca()
	await _fotogrammi(5)
	g.subisci(1, g.global_position + Vector2(20, 0), 100.0)
	await _fotogrammi(60)
	var persa := g.vita < 2 + Giocatore.FIASCA_CURA - 1 and g.fiasche == Giocatore.FIASCHE - 2
	g.fiasche = 0
	g.vita = 2
	var vuota := not g.bevi_fiasca()
	_verifica("riposo: la fiasca cura e si consuma, un colpo mentre si beve la fa perdere, vuota non si beve", curato and persa and vuota,
			"curato %s, persa %s (vita %d), vuota %s" % [curato, persa, g.vita, vuota])
	await _fotogrammi(40)
	var altare := get_tree().get_first_node_in_group("riposi") as Riposo
	if altare != null:
		g.position = altare.global_position + Vector2(-26, -4)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(20)
		await _scatta("altare_del_riposo")
		altare.interagisci(g)
	await _fotogrammi(4)
	var ricaricato := altare != null and g.fiasche == Giocatore.FIASCHE and g.vita == g.vita_massima() \
			and _principale.punto_riposo is Vector2
	var salvato := Partita.dati.duplicate(true)
	var vero := Partita.percorso
	Partita.percorso = "user://prova_partita_riposo.cfg"
	Partita.salva(_principale)
	var ricorda: bool = (Partita.dati.get("riposo", []) as Array).size() == 2
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("riposo: l'altare rimette vita e fiasche e la partita ricorda da dove riprendere", ricaricato and ricorda)
	_principale.punto_riposo = null
	Crescita.ripristina_stato({})
	var catena: Scorciatoia = null
	for s: Node in get_tree().get_nodes_in_group("scorciatoie"):
		catena = s
	var da_sotto := catena != null and not catena.puo_interagire()   # chi gioca è giù: non si cala
	var nessuna_parete := st.zona_scalabile(Vector2(Stanza.CATENA_TORRE.x, 300.0)).is_empty()
	if catena != null:
		g.position = Stanza.CATENA_TORRE + Vector2(-14, -2)
		g.velocity = Vector2.ZERO
		g.camera.reset_smoothing()
		await _fotogrammi(10)
	var da_sopra := catena != null and catena.puo_interagire()
	if catena != null:
		catena.interagisci(g)
	await _fotogrammi(10)
	await _scatta("catena_calata")
	var parete := not st.zona_scalabile(Vector2(Stanza.CATENA_TORRE.x, 300.0)).is_empty() and Scorciatoia.aperta("catena_torre")
	_verifica("riposo: la catena della torre si cala solo da sopra, poi da sotto ci si arrampica e resta aperta",
			da_sotto and nessuna_parete and da_sopra and parete, "da sotto %s, prima %s, da sopra %s, dopo %s" % [da_sotto, nessuna_parete, da_sopra, parete])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_rifugio() -> void:
	# Riga 42: le monete si raccolgono e si salvano; il rifugio ha altare, tavolo, leggio e portale (la Velata solo se
	# salvata); il portale riparte dal mondo scelto.
	var memoria_vera := Memoria.stato()
	var g := _g()
	g.monete = 0
	var m := Raccoglibile.new()
	m.cosa = "monete"
	m.quante = 4
	m.position = g.global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(40)
	var raccolte := g.monete == 4
	var salvato := Partita.dati.duplicate(true)
	var vero := Partita.percorso
	Partita.percorso = "user://prova_partita_rifugio.cfg"
	Partita.salva(_principale)
	var ricorda := int(Partita.dati.get("monete", -1)) == 4
	Partita.cancella()
	Partita.percorso = vero
	Partita.dati = salvato
	_verifica("rifugio: le monete si raccolgono e la partita le ricorda", raccolte and ricorda, "monete %d" % g.monete)
	Memoria.quaderno(Npc.ID)["missione"] = "compiuta"
	Memoria.quaderno(Npc.ID)["tradito"] = false
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var tipi := {}
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		tipi[(p as Postazione).tipo] = true
	var c_altare := get_tree().get_nodes_in_group("riposi").size() == 1
	var c_velata := get_tree().get_nodes_in_group("npc").size() == 1
	await _scatta("rifugio")
	var completo: bool = _principale.in_rifugio and tipi.has("tavolo") and tipi.has("leggio") and tipi.has("portale") and c_altare and c_velata \
			and not _principale.stanza.ondate_attive
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var leggio: Postazione = null
	var portale: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "leggio":
			leggio = p
		elif (p as Postazione).tipo == "portale":
			portale = p
	var r0 := d.righe_mostrate
	await leggio.interagisci(_g())
	var letto := d.righe_mostrate > r0
	# Controllo da capo (voce 42): il tavolo apre il menu della crescita.
	var tavolo: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "tavolo":
			tavolo = p
	var menu_r: Menu = _principale.menu
	var aperto_dal_tavolo := false
	if tavolo != null:
		await tavolo.interagisci(_g())
		for k in 3:
			await get_tree().process_frame
		aperto_dal_tavolo = menu_r.aperto
		if menu_r.aperto:
			menu_r.chiudi()
			_principale.get_tree().paused = false
		await _fotogrammi(3)
	_verifica("rifugio: il tavolo apre il menu della crescita (voce 42)", aperto_dal_tavolo)
	# Controllo da capo (riga 30): il mercante del rifugio vende per monete; senza monete non vende.
	var banco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "banco":
			banco = p
	var venduto := false
	var rifiutato := false
	if banco != null:
		var mat0 := Crescita.materiali
		_g().monete = 20
		d.prossime_scelte = [1]
		await banco.interagisci(_g())
		venduto = Crescita.materiali == mat0 + 3 and _g().monete == 12
		_g().monete = 2
		var fiasche0 := _g().fiasche
		d.prossime_scelte = [0]
		await banco.interagisci(_g())
		rifiutato = _g().monete == 2 and _g().fiasche == fiasche0
		Crescita.materiali = mat0
	_verifica("rifugio: il mercante vende per monete (tre materiali per 8), senza monete no (riga 30)", banco != null and venduto
			and rifiutato, "banco %s, venduto %s, rifiutato %s" % [banco != null, venduto, rifiutato])
	_verifica("rifugio: altare, tavolo, leggio, portale e la Velata salvata; niente ondate; il diario si legge",
			completo and letto, "postazioni %s, altare %s, velata %s" % [tipi.keys(), c_altare, c_velata])
	# Revisione 62 (05 C-03): l'altare del rifugio non lascia un punto da cui riprendere nei livelli.
	var altare_rifugio := get_tree().get_first_node_in_group("riposi") as Riposo
	await altare_rifugio.interagisci(_g())
	var nessun_punto: bool = _principale.get("punto_riposo") == null
	_principale.set("punto_riposo", Vector2(100, 432))   # come un altare di un livello prima del rifugio
	d.prossime_scelte = [0]
	await portale.interagisci(_g())
	var attesa := 0
	while (_principale.in_rifugio or _principale._in_transizione) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(5)
	var partito: bool = not _principale.in_rifugio and _principale.mondo_attuale == 0 and _principale.stanza.livello.is_empty()
	_verifica("rifugio: dal portale si riparte dal mondo scelto", partito)
	_verifica("rifugio: l'altare del rifugio non vale per i livelli e partendo dal portale non resta un punto di ripresa",
			nessun_punto and _principale.get("punto_riposo") == null, "dopo l'altare %s, dopo il portale %s" % [nessun_punto,
			_principale.get("punto_riposo")])
	Memoria.ripristina_stato(memoria_vera)
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_rifugio_riparato() -> void:
	# Riga 46a: il rifugio su due piani, le stanze crollate che si riparano coi materiali (e restano), lo zaino con pochi
	# posti (pieno non raccoglie; al sicuro all'altare, perso morendo), la veglia che vale un sogno.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 30})
	var def := Rifugio.definizione()
	var post: Array = (def["stanze"][0]["postazioni"] as Array).map(func(v: Array) -> String: return String(v[0]))
	var all_inizio := post.has("ripara:focolare") and post.has("ripara:scala") and not post.has("ripara:dispensa") \
			and (def["stanze"][0]["piattaforme"] as Array).is_empty() and not post.has("focolare")
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	await _scatta("rifugio_crollato")
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var focolare: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "ripara:focolare":
			focolare = p
	var f0 := _g().fiasche_massime()
	d.prossime_scelte = [0]
	if focolare != null:
		await focolare.interagisci(_g())
	await _fotogrammi(10)
	var riparato := Rifugio.riparata("focolare") and Crescita.materiali == 24 and _g().fiasche_massime() == f0 + 1
	var acceso := false
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		acceso = acceso or (p as Postazione).tipo == "focolare"
	Rifugio.ripara("scala")
	var def2 := Rifugio.definizione()
	var post2: Array = (def2["stanze"][0]["postazioni"] as Array).map(func(v: Array) -> String: return String(v[0]))
	var scala := (def2["stanze"][0]["piattaforme"] as Array).size() == 4 and post2.has("ripara:dispensa") and post2.has("focolare") \
			and (def2["stanze"][0].get("scale", []) as Array).size() == 1   # riga 48: la scala ha la sua trave, non solo gradini
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	_g().global_position = Vector2(400, 216)
	await _fotogrammi(20)
	await _scatta("rifugio_piano_sopra")
	var sopra := _g().is_on_floor() and _g().global_position.y < 224.0
	_verifica("rifugio: le stanze crollate si riparano coi materiali e restano; il focolare dà una fiasca, la scala porta di sopra",
			all_inizio and riparato and acceso and scala and sopra, "inizio %s, focolare %s acceso %s, scala %s, sopra %s" % [all_inizio, riparato, acceso, scala, sopra])
	# Zaino.
	Crescita.zaino = 0
	var entrati := Rifugio.metti_nello_zaino(7)
	var m := Raccoglibile.new()
	m.cosa = "materiale"
	m.quante = 2
	m.position = _g().global_position + Vector2(0, -2)
	_principale.stanza.add_child(m)
	await _fotogrammi(30)
	var resta_a_terra := is_instance_valid(m) and Crescita.zaino == Rifugio.ZAINO_BASE
	if is_instance_valid(m):
		m.queue_free()
	var prima := Crescita.materiali
	var al_sicuro := Rifugio.deposita() == Rifugio.ZAINO_BASE and Crescita.materiali == prima + Rifugio.ZAINO_BASE and Crescita.zaino == 0
	Rifugio.metti_nello_zaino(3)
	var perso := Rifugio.perdi_zaino() == 3 and Crescita.zaino == 0 and Crescita.materiali == prima + Rifugio.ZAINO_BASE
	Rifugio.ripara("dispensa")
	var dispensa := Rifugio.capacita_zaino() == Rifugio.ZAINO_BASE + Rifugio.ZAINO_DISPENSA
	_verifica("rifugio: lo zaino ha pochi posti (pieno non raccoglie), si mette al sicuro all'altare, morendo si perde; la dispensa lo raddoppia",
			entrati == Rifugio.ZAINO_BASE and resta_a_terra and al_sicuro and perso and dispensa,
			"entrati %d, a terra %s, al sicuro %s, perso %s, dispensa %s" % [entrati, resta_a_terra, al_sicuro, perso, dispensa])
	# Veglia.
	Crescita.materiali = 5
	var d0 := Crescita.moltiplicatore_danno()
	var lama := Rifugio.scegli_veglia("lama") and Crescita.materiali == 3 and is_equal_approx(Crescita.moltiplicatore_danno(), d0 * 1.1)
	Crescita.nuovo_sogno()
	var sciolta := Crescita.veglia == "" and is_equal_approx(Crescita.moltiplicatore_danno(), d0)
	Rifugio.scegli_veglia("preghiera")
	var preghiera := Rifugio.fiasche_in_piu() == 2
	Crescita.materiali = 0
	var senza := not Rifugio.veglie_possibili().has("lama") and not Rifugio.scegli_veglia("lama")
	_verifica("rifugio: la veglia prima di partire vale un sogno (lama più forte, una fiasca in più), costa materiali",
			lama and sciolta and preghiera and senza, "lama %s, sciolta %s, preghiera %s, senza %s" % [lama, sciolta, preghiera, senza])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _rifugio_scena() -> Node:
	return _principale.stanza.get_node_or_null("RifugioScena")


func _prova_rifugio_completo() -> void:
	# Riga 62c (issue #35): il rifugio definitivo. Aspetto come i livelli (muro disegnato con finestre e raggi, focolare vero,
	# arredi veri, drappi nel vento); cambia con morti, scelte, boss battuti, ospiti e notti; postazioni in ogni caso
	# (mercante senza monete, fiasche piene, merce finita); ospiti con la loro giornata e frasi dell'ora e dei fatti;
	# tema e ambiente suoi; la frase della stanza di prima non lo segue.
	var crescita_vera := Crescita.stato()
	Crescita.ripristina_stato({"materiali": 40, "riparate": ["focolare", "porta", "scala", "dispensa"],
			"ospiti": {"cantore": {"stato": "salvato", "umore": 70, "bisogno": "", "trascurata": 0},
				"lavandaia": {"stato": "salvato", "umore": 70, "bisogno": "", "trascurata": 0}}})
	get_tree().call_group("hud", "messaggio", "Una frase della stanza di prima", 4.0)
	Rifugio.ora_fissa = 19.0
	_principale.vai_al_rifugio()
	await _fotogrammi(30)
	var hud := get_tree().get_first_node_in_group("hud")
	var frase_tolta := float((hud.get("_messaggio") as Control).modulate.a) < 0.05
	# Aspetto.
	var grate := 0
	var vento := 0
	var nomi := {}
	for n: Node in _principale.stanza.find_children("*", "SpriteAnimato", true, false):
		var nome := str((n as SpriteAnimato)._nome)
		nomi[nome] = true
		if nome == "muro_grata":
			grate += 1
		if nome.begins_with("stendardo") and n.is_in_group("mossi_dal_vento"):
			vento += 1
	var raggi: int = (_principale.stanza.get("raggi") as Array).size()
	var fuoco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "focolare":
			fuoco = p
	var fiamme := fuoco != null and fuoco.find_children("*", "GPUParticles2D", false, false).size() >= 3 \
			and fuoco.get_node_or_null("Crepita") != null and (fuoco.get_node("Crepita") as AudioStreamPlayer2D).stream != null
	var arredi := ["tavolo_crescita", "banco_mercante", "leggio_libro", "focolare", "letto", "panca"].all(func(k: String) -> bool: return nomi.has(k))
	var scena := _rifugio_scena()
	var letti := get_tree().get_nodes_in_group("letti_rifugio")
	var rifatti := letti.filter(func(l: Node) -> bool: return str((l as SpriteAnimato)._nome) == "letto").size()
	await _scatta("rifugio_completo")
	_verifica("rifugio: muro disegnato con finestre e raggi, focolare acceso, arredi veri, drappi nel vento, letti rifatti per gli ospiti",
			grate >= 4 and raggi >= 3 and fiamme and arredi and vento >= 2 and letti.size() == 2 and rifatti == 2 and scena != null,
			"grate %d, raggi %d, fiamme %s, arredi %s, vento %d, letti %d (rifatti %d)" % [grate, raggi, fiamme, arredi, vento, letti.size(), rifatti])
	# Revisione 62c: si arriva lontano dal fuoco (prima dentro il focolare) e le alcove del muro sono buie.
	var lontano_dal_fuoco := true
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "focolare" and absf((p as Node2D).global_position.x - _g().global_position.x) < 50.0:
			lontano_dal_fuoco = false
	var alcove := get_tree().get_nodes_in_group("alcove_buie").size()
	_verifica("rifugio: si arriva lontano dal focolare e le alcove del muro sono buie", lontano_dal_fuoco and alcove >= 2,
			"lontano %s, alcove %d" % [lontano_dal_fuoco, alcove])
	_verifica("rifugio: la frase della stanza di prima non segue chi gioca", frase_tolta)
	var tacche := int(scena.get_node("Tacche").get_meta("quante")) if scena != null else -1
	var lumini0 := int(scena.get_node("Lumini").get_meta("accesi")) if scena != null else -1
	var ragnatele0 := int(scena.get_node("Ragnatele").get_meta("gradi")) if scena != null else -1
	# Cambia con chi gioca: crudeltà (crepe, meno lumini), pietà e sigilli (lumini e memorie), notti (ragnatele), chi se ne va.
	Crescita.crudelta = 12
	Crescita.misericordia = 9
	Crescita.sigilli = ["penitenza"]
	Crescita.notti = 20
	Ospiti.stato("lavandaia")["stato"] = "andato"
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	scena = _rifugio_scena()
	var crepe := scena != null and scena.get_node_or_null("Crepe") != null and int(scena.get_node("Crepe").get_meta("gradino")) == 3
	var lumini1 := int(scena.get_node("Lumini").get_meta("accesi")) if scena != null else -1
	var memorie := int(scena.get_node("Memorie").get_meta("quante")) if scena != null else -1
	var ragnatele1 := int(scena.get_node("Ragnatele").get_meta("gradi")) if scena != null else -1
	var freddo := false
	for l: Node in get_tree().get_nodes_in_group("letti_rifugio"):
		freddo = freddo or (String(l.get_meta("stato")) == "andato" and str((l as SpriteAnimato)._nome) == "letto_disfatto")
	await _scatta("rifugio_cambiato")
	_verifica("rifugio: cambia con morti, scelte, boss battuti, notti e ospiti andati (come l'occhio)",
			tacche == mini(Memoria.sogni, RifugioScena.TACCHE_MASSIME) and lumini0 == 0 and crepe and lumini1 == RifugioScena.LUMINI_MASSIMI - 3
			and memorie == 1 and ragnatele0 == 0 and ragnatele1 == 3 and freddo,
			"tacche %d/%d, lumini %d -> %d, crepe %s, memorie %d, ragnatele %d -> %d, letto freddo %s" % [tacche, Memoria.sogni, lumini0, lumini1,
			crepe, memorie, ragnatele0, ragnatele1, freddo])
	Ospiti.stato("lavandaia")["stato"] = "salvato"
	Crescita.crudelta = 0
	_principale.rifai_rifugio()
	await _fotogrammi(20)
	# Postazioni in ogni caso: il mercante senza monete, con le fiasche piene, con la merce finita; ogni postazione si sente.
	var banco: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "banco":
			banco = p
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var g := _g()
	Postazione._notte_vendite = -1   # banco pieno: le altre prove possono aver comprato in questa notte
	var suoni0 := Rapporto.contatore("suoni_postazioni")
	var rifiuti0 := Rapporto.contatore("mercante_rifiuta")
	g.monete = 0
	d.prossime_scelte = [1]
	await banco.interagisci(g)
	var senza_monete := Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 1 and Crescita.materiali == 40
	g.monete = 100
	g.fiasche = g.fiasche_massime()
	d.prossime_scelte = [0]
	await banco.interagisci(g)
	var piene := Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 2 and g.monete == 100
	for i in 3:
		d.prossime_scelte = [1]
		await banco.interagisci(g)
	d.prossime_scelte = [1]
	await banco.interagisci(g)
	var finita := Crescita.materiali == 49 and Postazione.scorta("materiali") == 0 and Rapporto.contatore("mercante_rifiuta") == rifiuti0 + 3
	g.fiasche = 0
	for i in 2:
		d.prossime_scelte = [0]
		await banco.interagisci(g)
	d.prossime_scelte = [2]
	await banco.interagisci(g)
	for r: Node in get_tree().get_nodes_in_group("raccoglibili"):
		r.queue_free()
	var vuoto0 := Rapporto.contatore("mercante_vuoto")
	await banco.interagisci(g)
	var vuoto := Rapporto.contatore("mercante_vuoto") == vuoto0 + 1
	Crescita.notti += 1   # una notte dopo la merce torna
	var torna := Postazione.scorta("materiali") == 3 and Postazione.scorta("pozione") == 1
	var suonano := Rapporto.contatore("suoni_postazioni") > suoni0
	_verifica("rifugio: il mercante rifiuta senza monete e con le fiasche piene, la merce finisce e torna la notte dopo, le postazioni si sentono",
			senza_monete and piene and finita and vuoto and torna and suonano,
			"senza monete %s, piene %s, finita %s, vuoto %s, torna %s, suoni %s" % [senza_monete, piene, finita, vuoto, torna, suonano])
	# La giornata degli ospiti: alle 19 il Cantore siede al focolare, alle 23 dorme nel suo letto (ci va a piedi, dalle scale).
	var cantore: Ospite = null
	for o: Node in get_tree().get_nodes_in_group("ospiti"):
		if (o as Ospite).id == "cantore":
			cantore = o
	var sera := cantore != null and String(Rifugio.giornata_di("cantore")["luogo"]) == "focolare" and cantore.global_position.y > 400.0
	g.global_position = Vector2(40, 216)   # lontano dal percorso: chi gioca accanto lo ferma a guardare
	Rifugio.ora_fissa = 23.5
	if cantore != null:
		cantore.vita.velocita_routine = 16.0
	var arrivato := false
	for i in 600:
		await _fotogrammi(1)
		if cantore != null and cantore.global_position.distance_to(Rifugio.giornata_di("cantore")["dove"]) < 2.0 and cantore.vita.stato == "dorme":
			arrivato = true
			break
	var a_letto := arrivato and cantore.global_position.y < 230.0 and cantore.vita.viaggi >= 1
	# Revisione 62c: chi dorme sta sul materasso (prima per terra davanti al letto) e la notte si vede (penombra più fonda,
	# torce più basse; prima era uguale alla sera).
	var sul_materasso := false
	for l: Node in get_tree().get_nodes_in_group("letti_rifugio"):
		if cantore != null and String(l.get_meta("ospite", "")) == "cantore":
			var dy := (l as Node2D).global_position.y - cantore.global_position.y
			sul_materasso = dy >= 10.0 and dy <= 16.0 and absf((l as Node2D).global_position.x - cantore.global_position.x) < 20.0
	var st: Stanza = _principale.stanza
	var torce_notte: Array = []
	for t: Dictionary in st._torce:
		torce_notte.append(float(t["energia"]))
	var penombra := st.get_meta("penombra", null) as CanvasModulate
	var notte_vista: bool = RifugioScena.quanto_notte(st) > 0.9 and not torce_notte.is_empty() \
			and torce_notte.max() < Stanza.ENERGIA_TORCIA * 0.7 and penombra != null \
			and penombra.color.get_luminance() < (st.get_meta("penombra_sera") as Color).get_luminance() - 0.04
	_verifica("rifugio: di notte chi dorme sta sul materasso e la stanza si fa più buia e fredda",
			sul_materasso and notte_vista, "sul materasso %s, notte %.2f, torce %s" % [sul_materasso, RifugioScena.quanto_notte(st),
			str(torce_notte.slice(0, 2))])
	Rifugio.ultima_notte = {"tipo": "furto"}
	var fatti := Ospiti.frasi_dell_ora("cantore", Rifugio.fascia(), Rifugio.eventi())
	var di_notte := Ospiti.frasi_dell_ora("cantore", "notte", [])
	var parla := not fatti.is_empty() and (Ospiti.dati("cantore")["frasi"]["dopo_furto"] as Array).has(fatti[0]) \
			and (Ospiti.dati("cantore")["frasi"]["notte"] as Array).has(di_notte[0]) and Rifugio.fascia(23.5) == "notte" and Rifugio.fascia(19.0) == "sera"
	Rifugio.ultima_notte = {}
	await _scatta("rifugio_notte")
	_verifica("rifugio: ogni ospite ha la sua giornata (focolare la sera, a letto la notte, ci va dalle scale) e frasi dell'ora e dei fatti",
			sera and a_letto and parla, "sera %s, a letto %s, frasi %s" % [sera, a_letto, parla])
	# Il tema e l'ambiente del rifugio.
	for i in 30:
		Suoni.call("_process", 0.2)
	var tema := Suoni.nel_rifugio and float(Suoni.guadagni_musica()[Suoni.STRATO_RIFUGIO]) > 0.95 and float(Suoni.guadagni_ambiente()[2]) > 0.95
	Rifugio.ora_fissa = -1.0
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var fuori := not Suoni.nel_rifugio
	_verifica("rifugio: tema e ambiente suoi (fuoco, vento, gocce, voci lontane), e fuori si torna alla cripta", tema and fuori,
			"tema %s, fuori %s" % [tema, fuori])


func _prova_notti() -> void:
	# Riga 47a: dall'altare si torna al rifugio senza morire (zaino a casa, monete tenute, una notte che passa); di notte
	# a volte qualcosa visita il rifugio (più spesso col passare delle notti, meno con la porta sbarrata e gli ospiti
	# contenti): materiali spariti o un ospite ferito.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var g := _g()
	var altare := get_tree().get_first_node_in_group("riposi") as Riposo
	g.monete = 9
	Crescita.zaino = 3
	var sogno0: int = _principale.sogno
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	d.prossime_scelte = [0]
	if altare != null:
		await altare.interagisci(g)
	var attesa := 0
	while (_principale._in_transizione or not _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	var tornato: bool = _principale.in_rifugio and _g().monete == 9 and Crescita.zaino == 0 and Crescita.materiali == 3 \
			and _principale.sogno == sogno0 + 1
	# Riposare (l'ultima scelta, quella del bot) non porta via.
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	altare = get_tree().get_first_node_in_group("riposi") as Riposo
	if altare != null:
		await altare.interagisci(_g())
	await _fotogrammi(30)
	var resta: bool = not _principale.in_rifugio
	_verifica("notti: dall'altare si torna al rifugio con lo zaino e le monete (e un sogno in più); riposare resta lì",
			tornato and resta, "tornato %s (monete %d, zaino %d, materiali %d), resta %s" % [tornato, _g().monete, Crescita.zaino, Crescita.materiali, resta])
	# Le notti e le visite.
	Crescita.ripristina_stato({"materiali": 10})
	var p0 := Rifugio.probabilita_visita()
	Crescita.notti = 20
	var p_tardi := Rifugio.probabilita_visita()
	Crescita.riparate = ["porta"]
	var p_porta := Rifugio.probabilita_visita()
	var caso := RandomNumberGenerator.new()
	caso.seed = 11
	var furti := 0
	var notti0 := Crescita.notti
	for i in 30:
		var e := Rifugio.notte_passata(caso)
		if String(e["tipo"]) == "furto":
			furti += 1
	var crescono := p_tardi > p0 and p_porta < p_tardi and Crescita.notti == notti0 + 30 and furti > 0 and Crescita.materiali < 10
	Crescita.ripristina_stato({"riparate": [], "notti": 0})
	Ospiti.salva_ospite("cantore")
	var u0 := int(Ospiti.stato("cantore")["umore"])
	var ferito := false
	for i in 40:
		var e := Rifugio.notte_passata(caso)
		if String(e["tipo"]) == "incubi":
			ferito = int(Ospiti.stato("cantore")["umore"]) < u0
			break
	_verifica("notti: più notti passano più spesso il rifugio ha visite; la porta sbarrata protegge; furti e ospiti feriti",
			crescono and ferito, "p %.2f -> %.2f, con la porta %.2f, furti %d, ferito %s" % [p0, p_tardi, p_porta, furti, ferito])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_luoghi() -> void:
	# Riga 47b: la mappa dei sogni (strada principale e spedizioni), le spedizioni che compaiono col passare delle notti,
	# si consumano e si fanno più pericolose; dalla spedizione si torna al rifugio dall'uscita.
	var crescita_vera := Crescita.stato()
	var memoria_vera := Memoria.stato()
	Crescita.ripristina_stato({})
	var ids := func() -> Array: return Luoghi.disponibili().map(func(l: Dictionary) -> String: return String(l["id"]))
	var all_inizio: Array = ids.call()
	Crescita.notti = 5
	var dopo: Array = ids.call()
	var compaiono := all_inizio.has("mondo:0") and all_inizio.has("ossario") and not all_inizio.has("pozzo_secco") \
			and dopo.has("pozzo_secco") and dopo.has("cappella_muta") and String(all_inizio[0]) == "mondo:0"
	var buoni := true
	var difetti: Array = []
	for id: String in ["ossario", "pozzo_secco", "cappella_muta"]:
		var l := Luoghi.costruisci(id, 7)
		var dif: Array = Livello.controlla(l)
		if l.is_empty() or not dif.is_empty() or not l.has("uscita") or not bool(l.get("ritorno_al_rifugio", false)):
			buoni = false
			difetti.append([id, dif])
	_verifica("luoghi: la strada principale e le spedizioni compaiono col passare delle notti; ogni spedizione è un livello sano con l'uscita verso casa",
			compaiono and buoni, "prima %s, dopo %s, difetti %s" % [all_inizio, dopo, difetti])
	var forzieri := func(id: String) -> int: return (Luoghi.costruisci(id, 7)["forzieri"] as Array).size()
	var f0: int = forzieri.call("cappella_muta")
	var p0 := Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta"))
	Luoghi.visita("cappella_muta")
	Luoghi.visita("cappella_muta")
	var f2: int = forzieri.call("cappella_muta")
	Crescita.notti = 18
	var consumati := f2 < f0 and Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta")) > p0 and Luoghi.ondata_iniziale() == 3 \
			and Luoghi.descrivi(Luoghi.cerca("cappella_muta")).contains("già stato")
	_verifica("luoghi: le spedizioni si consumano (meno forzieri) e col tempo si fanno più pericolose", consumati,
			"forzieri %d -> %d, pericolo %d -> %d, ondata %d" % [f0, f2, p0, Luoghi.pericolo_ora(Luoghi.cerca("cappella_muta")), Luoghi.ondata_iniziale()])
	# Controllo da capo (riga 47b): il pericolo vuol dire più nemici davvero; chi è da salvare può stare in una spedizione;
	# dopo tante notti il Dormiente parte già più agitato.
	Crescita.notti = 0
	var nemici_prima := (Luoghi.costruisci("cappella_muta", 7)["nemici"] as Array).size()
	Crescita.notti = 18
	var nemici_dopo := (Luoghi.costruisci("cappella_muta", 7)["nemici"] as Array).size()
	var con_ospite := false
	for e: Dictionary in Luoghi.costruisci("ossario", 7).get("elementi", []):
		con_ospite = con_ospite or String(e.get("cosa", "")) == "ospite"
	var agitato := Sogno.agitazione(0.0) >= 1
	Crescita.notti = 0
	var calmo := Sogno.agitazione(0.0) == 0
	_verifica("luoghi: col pericolo più nemici, una leggenda da salvare nella spedizione, il Dormiente più inquieto dopo tante notti",
			nemici_dopo > nemici_prima and con_ospite and agitato and calmo, "nemici %d -> %d, ospite %s, agitato %s, calmo %s" % [
			nemici_prima, nemici_dopo, con_ospite, agitato, calmo])
	# Mappa (foto), poi andata e ritorno.
	Crescita.ripristina_stato({"notti": 5})
	_principale.vai_al_rifugio()
	await _fotogrammi(20)
	var mappa := MappaSogni.new()
	mappa.luoghi = Luoghi.disponibili()
	_principale.add_child(mappa)
	await _fotogrammi(10)
	await _scatta("mappa_sogni")
	var pulsanti := mappa.find_children("*", "Button", false, false).size()
	mappa.queue_free()
	var d := get_tree().get_first_node_in_group("dialogo") as Dialogo
	var portale: Postazione = null
	for p: Node in get_tree().get_nodes_in_group("postazioni"):
		if (p as Postazione).tipo == "portale":
			portale = p
	d.prossime_scelte = [1]   # il primo luogo dopo la strada: l'ossario
	if portale != null:
		await portale.interagisci(_g())
	var attesa := 0
	while (_principale._in_transizione or _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	await _fotogrammi(10)
	var in_spedizione: bool = String(_principale.stanza.livello.get("spedizione", "")) == "ossario" and Luoghi.visite("ossario") == 1
	await _scatta("spedizione_ossario")
	# Revisione 62 (01 C-05): Continua a metà spedizione riporta lì, con gli stessi forzieri e senza contare un'altra visita.
	var forzieri_prima := (_principale.stanza.livello.get("forzieri", []) as Array).size()
	Partita.salva(_principale)
	_principale.mostra_titolo()
	await _fotogrammi(4)
	(_principale.titolo.tasti["continua"] as Button).pressed.emit()
	await _aspetta_transizione()
	var ripresa: bool = String(_principale.stanza.livello.get("spedizione", "")) == "ossario" and Luoghi.visite("ossario") == 1 \
			and (_principale.stanza.livello.get("forzieri", []) as Array).size() == forzieri_prima and not _principale.stanza.ondate_attive
	_verifica("luoghi: Continua a metà spedizione riprende la spedizione (stessi forzieri, niente ondate)", ripresa,
			"livello %s visite %d forzieri %d su %d ondate %s" % [_principale.stanza.livello.get("spedizione", ""), Luoghi.visite("ossario"),
			(_principale.stanza.livello.get("forzieri", []) as Array).size(), forzieri_prima, _principale.stanza.ondate_attive])
	var uscita: Uscita = _principale.stanza.uscita
	if uscita != null:
		uscita.interagisci(_g())
	attesa = 0
	while (_principale._in_transizione or not _principale.in_rifugio) and attesa < 600:
		await _fotogrammi(1)
		attesa += 1
	var a_casa: bool = _principale.in_rifugio
	_verifica("luoghi: dalla mappa dei sogni si parte per una spedizione e dalla sua uscita si torna al rifugio",
			pulsanti == Luoghi.disponibili().size() + 1 and in_spedizione and a_casa,
			"pulsanti %d, in spedizione %s, a casa %s" % [pulsanti, in_spedizione, a_casa])
	Crescita.ripristina_stato(crescita_vera)
	Crescita.salva()
	Memoria.ripristina_stato(memoria_vera)
	_principale.in_rifugio = false
	_principale.livello_attivo = {}
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_48a() -> void:
	# Riga 48a: niente sfondi neri sotto l'HUD e sotto le scritte; il bottino entro 2 metri vola verso chi gioca (non se
	# non si può prendere); il bot invincibile non subisce danni (e chi gioca sì).
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var hud: Hud = _principale.hud
	var sb: StyleBox = hud.get("_messaggio").get_theme_stylebox("normal")
	var senza_fondo := not (hud.get("_velo") as CanvasItem).visible and not (sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.0)
	hud.messaggio("Una scritta senza sfondo nero", 2.0)
	await _fotogrammi(20)
	await _scatta("hud_senza_fondo")
	_verifica("hud: niente sfondo nero sotto l'angolo in alto e sotto le scritte a schermo", senza_fondo)
	var g := _g()
	g.monete = 0
	var vicino := Raccoglibile.new()
	vicino.cosa = "monete"
	vicino.quante = 2
	vicino.position = g.global_position + Vector2(40, -4)
	_principale.stanza.add_child(vicino)
	var lontano := Raccoglibile.new()
	lontano.cosa = "monete"
	lontano.quante = 3
	lontano.position = g.global_position + Vector2(-90, -4)
	_principale.stanza.add_child(lontano)
	g.munizioni["dardi"] = g.munizioni_massime("dardi")
	var pieni := Raccoglibile.new()
	pieni.cosa = "dardi"
	pieni.quante = 2
	pieni.position = g.global_position + Vector2(0, -40)
	_principale.stanza.add_child(pieni)
	await _fotogrammi(60)
	var attratte := g.monete == 2 and is_instance_valid(lontano) and is_instance_valid(pieni) and not pieni.attirato
	_verifica("bottino: entro 2 metri vola verso chi gioca, più lontano resta; munizioni già piene non lo seguono", attratte,
			"monete %d, lontano %s, pieni seguito %s" % [g.monete, is_instance_valid(lontano), pieni.attirato if is_instance_valid(pieni) else "?"])
	for r: Node in [lontano, pieni]:
		if is_instance_valid(r):
			r.queue_free()
	var v0 := g.vita
	Dispositivo.bot_attivo = true
	Dispositivo.bot_invincibile = true
	var preso := g.subisci(2, g.global_position + Vector2(20, 0), 100.0)
	g.ferita_ambiente(1, "annegamento")
	var intatto := not preso and g.vita == v0
	Dispositivo.bot_invincibile = false
	Dispositivo.bot_attivo = false
	await _fotogrammi(60)
	var colpito := g.subisci(1, g.global_position + Vector2(20, 0), 100.0) and g.vita < v0
	_verifica("bot: invincibile non subisce danni (solo il bot); chi gioca sì", intatto and colpito, "intatto %s, colpito %s" % [intatto, colpito])
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_attrazione_tutto() -> void:
	# Issue #29: tutto ciò che si raccoglie è attratto, anche ciò che non sparisce (pozioni dei forzieri, dardi del ripiano),
	# ma mai attraverso la pietra. Prima `permanente` escludeva l'attrazione: le pozioni dei forzieri restavano ferme.
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var st: Stanza = _principale.stanza
	for n: Node in get_tree().get_nodes_in_group("nemici"):
		(n as Nemico).tregua(true)
	var g := _g()
	var caso := RandomNumberGenerator.new()
	caso.seed = 29
	var voce := {"cosa": "pozione", "tipo": "salute", "taglia": "piccola"}
	var vicina: Raccoglibile = Bottino.lascia(st, g.global_position + Vector2(30, -18), [voce], true, caso)[0]
	var lontana: Raccoglibile = Bottino.lascia(st, g.global_position + Vector2(-170, -18), [voce], true, caso)[0]
	await _fotogrammi(90)
	var presa := not is_instance_valid(vicina) or bool(vicina.get("_preso"))
	lontana.set("_t", 500.0)   # molto oltre la durata del bottino che sparisce
	await _fotogrammi(30)
	_verifica("una pozione uscita da un forziere vola verso chi gioca e si raccoglie; una lontana resta a terra e non sparisce",
			presa and is_instance_valid(lontana) and not lontana.attirato and lontana.permanente,
			"presa %s, lontana %s" % [presa, is_instance_valid(lontana)])
	if is_instance_valid(lontana):
		lontana.queue_free()
	# Dardi del ripiano di legno: col ripiano intero chi gioca sotto non li attira (la pietra/il legno sta in mezzo); rotto
	# il ripiano cadono e gli volano incontro.
	var ripiano := st.meccanismi["ripiano_legno"] as Struttura
	var dardi: Raccoglibile = null
	for r: Node in st.get_children():
		if r is Raccoglibile and (r as Raccoglibile).cosa == "dardi" and (r as Raccoglibile).permanente:
			dardi = r
	g.munizioni["dardi"] = 0
	var sotto := Vector2(490, 1020)
	for i in 40:
		g.global_position = sotto   # in aria subito sotto il ripiano: entro 2 metri dai dardi, ma col legno in mezzo
		g.velocity = Vector2.ZERO
		await _fotogrammi(1)
	var fermi := dardi != null and is_instance_valid(dardi) and not dardi.attirato and absf(dardi.global_position.y - 960.0) < 2.0
	await _scatta("dardi_ripiano_intero")
	ripiano.call("_rompi")
	g.global_position = Vector2(525, Stanza.PAVIMENTO_SOTTO)
	g.velocity = Vector2.ZERO
	var foto := 0
	for i in 120:
		await _fotogrammi(1)
		if i % 6 == 0 and foto < 6 and is_instance_valid(dardi) and dardi.attirato:
			foto += 1
			await _scatta("dardi_in_volo_%d" % foto)
	_verifica("i dardi del ripiano non passano attraverso il ripiano intero; rotto, cadono e volano verso chi gioca",
			fermi and int(g.munizioni["dardi"]) == 4, "fermi %s, dardi presi %d" % [fermi, int(g.munizioni["dardi"])])
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)


func _prova_48d() -> void:
	# Riga 48d: mostri marini e atmosfera lovecraftiana. Occhi nel buio lontani da torce e pietra, che si chiudono
	# quando chi gioca si avvicina; tentacoli scuri in primo piano; sussurro col suo suono; nomi nuovi delle creature.
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
	var stanza: Stanza = _principale.stanza
	var occhi := get_tree().get_nodes_in_group("occhi_nel_buio")
	var al_posto := occhi.size() >= 3
	var inizio := _g().global_position
	for o: Node in occhi:
		var p := (o as Node2D).global_position
		for r: Rect2 in stanza.get("_rett_solidi"):
			if r.has_point(p):
				al_posto = false
		if stanza.illuminato(p):
			al_posto = false
	_verifica("occhi nel buio: almeno tre coppie, mai sulla pietra né alla luce delle torce", al_posto, "%d occhi" % occhi.size())
	var tentacoli := get_tree().get_nodes_in_group("tentacoli_sagoma")
	var stretti := tentacoli.size() >= 2
	for t: Node in tentacoli:
		var pol := (t as Polygon2D).polygon
		var alto := 0.0
		for q: Vector2 in pol:
			alto = maxf(alto, -q.y)
		stretti = stretti and alto < 140.0   # sul bordo basso: non coprono l'azione
	_verifica("tentacoli scuri in primo piano, bassi sul bordo", stretti, "%d tentacoli" % tentacoli.size())
	if not occhi.is_empty():
		var o := occhi[0] as OcchiNelBuio
		o.set("_t_chiusi", 0.0)
		var g := _g()
		g.global_position = o.global_position + Vector2(0, 400)   # lontano: si aprono
		await _fotogrammi(150)
		var aperti := o.aperti and o.apertura > 0.8
		g.global_position = o.global_position + Vector2(40, 10)
		await _fotogrammi(40)
		_verifica("occhi nel buio: si aprono al buio e si chiudono se chi gioca si avvicina", aperti and not o.aperti and o.apertura < 0.2,
				"aperti %s, poi %s %.2f" % [aperti, o.aperti, o.apertura])
	_verifica("sussurro: suono e didascalia", Suoni.ha_suono("sussurro") and Suoni.DIDASCALIE.has("sussurro"))
	_verifica("creature con nomi nuovi per chi gioca", Nemico.nome_tipo("granchio") == "Tessitrice" and Nemico.nome_tipo("medusa") == "Velo che punge")
	if DisplayServer.get_name() != "headless":
		# Revisione 0.1.107: sul formato del Pixel l'ultimo tasto della colonna del menu usciva dallo schermo.
		var menu: Menu = _principale.menu
		menu.apri()
		await _fotogrammi(10)
		var schermo := menu.get_viewport().get_visible_rect()
		var pannello := (menu.get("_pannello") as Control).get_global_rect()
		_verifica("menu: il pannello sta tutto nello schermo", schermo.encloses(pannello), "%s dentro %s" % [pannello, schermo])
		menu.chiudi()
		await _fotogrammi(5)
	else:   # revisione 62 (10 C-11): senza schermo non si guarda, ma lo si dice
		_salta("menu: pannello dentro lo schermo nel formato del Pixel")
	await _principale.ricomincia_con_velo("")
	await _fotogrammi(10)
