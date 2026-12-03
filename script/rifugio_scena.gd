class_name RifugioScena
extends RefCounted
# Riga 62c (issue #35): l'aspetto del rifugio che cambia con chi gioca, come l'occhio della riga 60.
# - Le morti: tacche graffiate nel muro accanto all'altare, a gruppi di cinque (una per sogno vissuto).
# - Le scelte: la pietà (misericordia, sigilli) accende lumini caldi davanti all'altare; la crudeltà ne spegne, fa
#   salire crepe e muffa verde sul muro e scurisce gli stendardi.
# - I boss battuti: un lumino del loro colore per ogni memoria sulla mensola (dati/boss.json "memoria").
# - Gli ospiti: un letto per posto; rifatto e con la candela se l'ospite c'è, disfatto e freddo se se n'è andato.
# - Il tempo: con le notti si posano ragnatele negli angoli alti.
# Tutto si legge dallo stato (Crescita, Memoria, Scelte, Ospiti, Boss): niente da salvare qui. Una stanza nuova del
# rifugio mette le sue chiavi nel JSON ("letti", "tacche", "lumini", "memorie", "angoli").

const TACCHE_MASSIME := 60           # oltre, il muro è pieno: le tacche restano 60
const RAGNATELE_NOTTI := [3, 8, 15]  # quante notti servono per il primo, il secondo, il terzo giro di ragnatele
const NOTTE_TORCE := 0.35                        # di notte le torce calano di tanto (a 0,45 non si vedeva più la stanza)
const NOTTE_COLORE := Color(0.2, 0.22, 0.37)    # penombra della notte (sera: 0,27 0,27 0,4)
const LUMINI_MASSIMI := 7
const COLORE_TACCA := Color(0.2, 0.18, 0.21, 0.85)
const COLORE_GRAFFIO := Color(0.5, 0.48, 0.54)


static func stato() -> Dictionary:
	# Quello che il rifugio "vede" di chi gioca (lo usano anche le prove).
	Crescita.carica()
	var pieta := minf(float(Crescita.misericordia + 2 * Crescita.sigilli.size()), 9.0) / 9.0
	var ospiti: Array = []
	for id: String in Ospiti.ELENCO:
		ospiti.append(String(Ospiti.stato(id)["stato"]))
	return {"morti": mini(int(Memoria.sogni), TACCHE_MASSIME), "pieta": pieta, "crudelta": Scelte.livello(),
		"memorie": memorie(), "notti": int(Crescita.notti), "ospiti": ospiti}


static func lumini_accesi(pieta: float, crudelta: int) -> int:
	return clampi(roundi(pieta * LUMINI_MASSIMI) - crudelta, 0, LUMINI_MASSIMI)


static func gradi_ragnatele(notti: int) -> int:
	var gradi := 0
	for soglia: int in RAGNATELE_NOTTI:
		if notti >= soglia:
			gradi += 1
	return gradi


static func memorie() -> Array:
	# I boss (e i mid boss) battuti, in ordine: [nome, colore della memoria].
	var fuori: Array = []
	var tutti := Boss.tutti()
	for tipo: String in tutti:
		var d: Dictionary = tutti[tipo]
		var sig := String(d.get("sigillo", ""))
		if sig != "" and Crescita.sigilli.has(sig):
			fuori.append([Boss.nome(tipo), Color.html(String(d.get("memoria", "#e8c27a")))])
	return fuori


static func costruisci(stanza: Stanza, def: Dictionary) -> void:
	# def = la stanza del JSON (coordinate locali); l'origine è l'angolo in alto a sinistra della stanza nel mondo.
	var origine: Vector2 = (stanza.livello["stanze"][0]["rett"] as Rect2).position
	var s := stato()
	var radice := Node2D.new()
	radice.name = "RifugioScena"
	stanza.add_child(radice)
	_tacche(radice, origine + _v(def.get("tacche", [40, 300])), int(s["morti"]))
	_letti(radice, origine, def, s["ospiti"])
	_lumini(radice, origine + _v(def.get("lumini", [100, 432])), lumini_accesi(float(s["pieta"]), int(s["crudelta"])))
	_memorie(radice, origine + _v(def.get("memorie", [250, 170])), s["memorie"])
	_crudelta(stanza, radice, origine, int(s["crudelta"]))
	_ragnatele(radice, origine, def.get("angoli", [[48, 48, 1], [624, 48, -1]]), gradi_ragnatele(int(s["notti"])))
	_alcove_buie(stanza)
	Rapporto.conta("rifugio_aspetto")


static func _v(a: Variant) -> Vector2:
	return Vector2(float(a[0]), float(a[1])) if a is Array else a as Vector2


static func _tacche(radice: Node2D, dove: Vector2, quante: int) -> void:
	# Graffi nel muro di fondo: quattro dritti e uno di traverso, poi un gruppo nuovo; righe di quattro gruppi.
	var tacche := Node2D.new()
	tacche.name = "Tacche"
	tacche.position = dove
	tacche.z_index = -45   # sul muro (-50), dietro a tutto il resto
	tacche.set_meta("quante", quante)
	radice.add_child(tacche)
	var caso := RandomNumberGenerator.new()
	caso.seed = 77
	for i in quante:
		var gruppo := i / 5
		var nel := i % 5
		var base := Vector2((gruppo % 4) * 15.0 + caso.randf_range(-1.5, 1.5), (gruppo / 4) * 15.0 + caso.randf_range(-1.5, 1.5))
		var a: Vector2
		var b: Vector2
		if nel < 4:
			a = base + Vector2(nel * 2.6 + caso.randf_range(-0.4, 0.4), 0)
			b = a + Vector2(caso.randf_range(-0.8, 0.8), 10.0)
		else:
			a = base + Vector2(-1.5, 2.0)
			b = base + Vector2(10.5, 8.0)
		for k in 2:   # il solco scuro e il bordo graffiato chiaro: si legge anche al buio
			var l := Line2D.new()
			l.points = PackedVector2Array([a + Vector2(0.6 * k, 0.6 * k), b + Vector2(0.6 * k, 0.6 * k)])
			l.width = 1.1 if k == 0 else 0.7
			l.default_color = COLORE_TACCA if k == 0 else Color(COLORE_GRAFFIO, 0.3)
			l.light_mask = Effetti.L_SFONDO
			tacche.add_child(l)


static func _letti(radice: Node2D, origine: Vector2, def: Dictionary, stati: Array) -> void:
	# Un letto per posto degli ospiti di sopra (con la scala riparata ci dormono; senza, restano disfatti e vuoti).
	var letti: Array = def.get("letti", [])
	var sopra := Rifugio.riparata("scala")
	var ids: Array = Ospiti.ELENCO.keys()
	for i in letti.size():
		var dove := origine + _v(letti[i])
		var chi := String(stati[i]) if i < stati.size() and sopra else ""
		var letto := SpriteAnimato.new()
		letto.carica("letto" if chi == "salvato" else "letto_disfatto")
		letto.position = dove
		letto.light_mask = Effetti.L_DAVANTI
		letto.z_index = -21
		letto.set_meta("ospite", String(ids[i]) if i < ids.size() else "")
		letto.set_meta("stato", chi)
		letto.add_to_group("letti_rifugio")
		radice.add_child(letto)
		if chi == "salvato":
			var candela := SpriteAnimato.new()   # chi c'è tiene una candela accesa accanto al letto
			candela.carica("candele")
			candela.position = dove + Vector2(34, 0)
			candela.scale = Vector2.ONE * candela.scala_base * 0.55
			candela.light_mask = Effetti.L_DAVANTI
			candela.z_index = -20
			radice.add_child(candela)
			var lume := Effetti.luce(Color(1.0, 0.7, 0.42), 54.0, 0.55, 18.0)
			lume.position = dove + Vector2(34, -14)
			radice.add_child(lume)
		elif chi == "andato":
			letto.modulate = Color(0.72, 0.74, 0.82)   # freddo: nessuno lo scalda più


static func _lumini(radice: Node2D, dove: Vector2, accesi: int) -> void:
	# Davanti all'altare: un lumino ogni pochi gesti di pietà (fino a sette); la crudeltà ne spegne uno per gradino.
	var lumini := Node2D.new()
	lumini.name = "Lumini"
	lumini.set_meta("accesi", accesi)
	radice.add_child(lumini)
	for i in accesi:
		var p := dove + Vector2(28.0 + (float(i) - float(accesi - 1) * 0.5) * 7.0, -1.0 - float(i % 3))
		var cera := Polygon2D.new()   # un mozzicone di cera color osso (revisione 62c: chiara alla luce sembrava un lumino a pile)
		cera.polygon = PackedVector2Array([p + Vector2(-1.5, 0), p + Vector2(1.5, 0), p + Vector2(1.4, -3), p + Vector2(0.4, -3.6),
				p + Vector2(-1.4, -3)])
		cera.color = Color(0.46, 0.4, 0.33)
		cera.light_mask = Effetti.L_DAVANTI
		cera.z_index = 3
		lumini.add_child(cera)
		var alone := Polygon2D.new()   # alone caldo attorno alla fiammella
		var giro := PackedVector2Array()
		for k in 10:
			giro.append(p + Vector2(0, -6) + Vector2.from_angle(TAU * k / 10.0) * Vector2(3.4, 4.2))
		alone.polygon = giro
		alone.color = Color(1.0, 0.55, 0.2, 0.28)
		alone.material = Effetti.materiale_luminoso()
		alone.light_mask = 0
		alone.z_index = 4
		alone.set_meta("fase", float(i) * 1.7)
		alone.add_to_group("lumini_rifugio")
		lumini.add_child(alone)
		var fiamma := Polygon2D.new()
		fiamma.polygon = PackedVector2Array([p + Vector2(-1.1, -4.0), p + Vector2(0, -8.5), p + Vector2(1.1, -4.0), p + Vector2(0, -3.4)])
		fiamma.color = Color(1.0, 0.6, 0.2)
		fiamma.material = Effetti.materiale_luminoso()
		fiamma.light_mask = 0
		fiamma.z_index = 5
		fiamma.set_meta("fase", float(i) * 1.7)
		fiamma.add_to_group("lumini_rifugio")
		lumini.add_child(fiamma)
		var cuore := Polygon2D.new()   # il cuore chiaro della fiammella
		cuore.polygon = PackedVector2Array([p + Vector2(-0.5, -4.2), p + Vector2(0, -6.4), p + Vector2(0.5, -4.2)])
		cuore.color = Color(1.0, 0.93, 0.72)
		cuore.material = Effetti.materiale_luminoso()
		cuore.light_mask = 0
		cuore.z_index = 6
		lumini.add_child(cuore)
	if accesi > 0:
		var luce := Effetti.luce(Color(1.0, 0.78, 0.48), 40.0 + 8.0 * accesi, 0.25 + 0.06 * accesi, 14.0)
		luce.position = dove + Vector2(28, -8)
		lumini.add_child(luce)


static func _memorie(radice: Node2D, dove: Vector2, elenco: Array) -> void:
	# La mensola delle memorie: per ogni boss battuto una boccia di vetro con la sua luce (dati/boss.json "memoria").
	var mensola := Node2D.new()
	mensola.name = "Memorie"
	mensola.set_meta("quante", elenco.size())
	radice.add_child(mensola)
	if not elenco.is_empty():   # revisione 62c: una boccia senza appoggio sembrava sospesa nel muro
		var asse := Polygon2D.new()
		var fine := -20.0 + (elenco.size() - 1) * 9.0 + 6.0
		asse.polygon = PackedVector2Array([dove + Vector2(-26, -6), dove + Vector2(fine, -6), dove + Vector2(fine, -4),
				dove + Vector2(-26, -4)])
		asse.color = Color(0.34, 0.24, 0.17)
		asse.light_mask = Effetti.L_DAVANTI
		asse.z_index = -19
		mensola.add_child(asse)
		for x: float in [-23.0, fine - 3.0]:   # due mensoloni sotto l'asse
			var staffa := Polygon2D.new()
			staffa.polygon = PackedVector2Array([dove + Vector2(x - 1, -4), dove + Vector2(x + 1, -4), dove + Vector2(x + 1, 0)])
			staffa.color = Color(0.28, 0.2, 0.14)
			staffa.light_mask = Effetti.L_DAVANTI
			staffa.z_index = -19
			mensola.add_child(staffa)
	for i in elenco.size():
		var colore: Color = elenco[i][1]
		var p := dove + Vector2(-20.0 + i * 9.0, -9.2)
		var vetro := Polygon2D.new()
		var punti := PackedVector2Array()
		for k in 10:
			var a := float(k) / 10.0 * TAU
			punti.append(p + Vector2(cos(a) * 2.8, sin(a) * 3.2))
		vetro.polygon = punti
		vetro.color = Color(colore, 0.9)
		vetro.material = Effetti.materiale_luminoso()
		vetro.light_mask = 0
		vetro.z_index = -18
		vetro.set_meta("fase", float(i) * 2.3)
		vetro.add_to_group("lumini_rifugio")
		mensola.add_child(vetro)
		var luce := Effetti.luce(colore, 26.0, 0.35, 12.0)
		luce.position = p
		mensola.add_child(luce)


static func _crudelta(stanza: Stanza, radice: Node2D, origine: Vector2, gradino: int) -> void:
	# La crudeltà si vede nel rifugio: crepe nere che salgono dai pavimenti e muffa verde malato; gli stendardi si
	# scuriscono. Più gradini, più crepe.
	if gradino <= 0:
		return
	var caso := RandomNumberGenerator.new()
	caso.seed = 4441
	var crepe := Node2D.new()
	crepe.name = "Crepe"
	crepe.set_meta("gradino", gradino)
	crepe.z_index = -44
	radice.add_child(crepe)
	var largo: float = (stanza.livello["stanze"][0]["rett"] as Rect2).size.x
	for i in gradino * 4:
		var sopra := caso.randf() >= 0.6
		var p := origine + Vector2(caso.randf_range(40.0, (620.0 if sopra else largo - 40.0)), 216.0 if sopra else 432.0)
		var punti := PackedVector2Array([p])
		var alto := caso.randf_range(30.0, 50.0 + 25.0 * gradino)
		for k in 6:
			punti.append(punti[k] + Vector2(caso.randf_range(-6.0, 6.0), -alto / 6.0))
		var l := Line2D.new()
		l.points = punti
		l.width = 1.4
		l.width_curve = _assottiglia()
		l.default_color = Color(0.07, 0.06, 0.08)
		l.light_mask = Effetti.L_SFONDO
		crepe.add_child(l)
		var muffa := Polygon2D.new()   # una chiazza di muffa ai piedi della crepa
		var m := PackedVector2Array()
		for k in 9:
			var a := float(k) / 9.0 * TAU
			m.append(p + Vector2(cos(a) * caso.randf_range(5.0, 10.0), -4.0 + sin(a) * caso.randf_range(2.5, 5.0)))
		muffa.polygon = m
		muffa.color = Color(0.2, 0.32, 0.18, 0.45)
		muffa.light_mask = Effetti.L_SFONDO
		crepe.add_child(muffa)
	for n: Node in stanza.find_children("*", "SpriteAnimato", true, false):
		if str((n as SpriteAnimato)._nome).begins_with("stendardo"):
			(n as SpriteAnimato).self_modulate = Color(1, 1, 1).lerp(Color(0.5, 0.42, 0.44), gradino / 3.0)


static func _assottiglia() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0.15))
	return c


static func _ragnatele(radice: Node2D, origine: Vector2, angoli: Array, gradi: int) -> void:
	# Negli angoli alti, con le notti: fili sottili a ventaglio fra muro e volta.
	var rete := Node2D.new()
	rete.name = "Ragnatele"
	rete.set_meta("gradi", gradi)
	rete.z_index = -40
	radice.add_child(rete)
	for ang: Array in (angoli if gradi > 0 else []):
		var c := origine + Vector2(float(ang[0]), float(ang[1]))
		var verso := float(ang[2])
		var r := 10.0 + 7.0 * gradi
		for k in 5:   # raggi del ventaglio
			var a := deg_to_rad(5.0 + k * 20.0)
			var l := Line2D.new()
			l.points = PackedVector2Array([c, c + Vector2(cos(a) * r * verso, sin(a) * r)])
			l.width = 0.5
			l.default_color = Color(0.75, 0.75, 0.8, 0.35)
			l.light_mask = Effetti.L_SFONDO
			rete.add_child(l)
		for g in gradi + 1:   # i giri che pendono fra un raggio e l'altro
			var giro := Line2D.new()
			var rr := r * (0.35 + 0.6 * float(g) / float(gradi + 1))
			for k in 5:
				var a := deg_to_rad(5.0 + k * 20.0)
				giro.add_point(c + Vector2(cos(a) * rr * verso, sin(a) * rr) + Vector2(0, 1.2 if k % 2 else 0.0))
			giro.width = 0.5
			giro.default_color = Color(0.75, 0.75, 0.8, 0.28)
			giro.light_mask = Effetti.L_SFONDO
			rete.add_child(giro)


static func anima(stanza: Stanza, tempo: float) -> void:
	# I lumini tremano (la stanza lo chiama a ogni fotogramma, solo nel rifugio).
	_notte(stanza)
	for n: Node in stanza.get_tree().get_nodes_in_group("lumini_rifugio"):
		var p := n as Polygon2D
		var f := float(p.get_meta("fase"))
		p.modulate.a = 0.8 + 0.2 * sin(tempo * 6.0 + f) * sin(tempo * 2.3 + f * 0.5)


static func _notte(stanza: Stanza) -> void:
	# Revisione 62c ("la notte non si vede"): di notte la penombra si fa più fonda e fredda e le torce calano; si torna
	# piano alla sera e all'alba. Il focolare e i lumini restano come sono: sono loro a scaldare la stanza.
	var voluto := 1.0 if Rifugio.fascia() == "notte" else 0.0
	var k := move_toward(float(stanza.get_meta("notte", voluto)), voluto, 0.01)
	stanza.set_meta("notte", k)
	for t: Dictionary in stanza._torce:
		t["energia"] = Stanza.ENERGIA_TORCIA * (1.0 - NOTTE_TORCE * k)
	if not stanza.has_meta("penombra"):
		for n: Node in stanza.get_children():
			if n is CanvasModulate:
				stanza.set_meta("penombra", n)
				stanza.set_meta("penombra_sera", (n as CanvasModulate).color)
				break
	var cm := stanza.get_meta("penombra", null) as CanvasModulate
	if cm != null:
		cm.color = (stanza.get_meta("penombra_sera") as Color).lerp(NOTTE_COLORE, k)


static func quanto_notte(stanza: Stanza) -> float:
	return float(stanza.get_meta("notte", 0.0))


static func _alcove_buie(stanza: Stanza) -> void:
	# Revisione 62c: dentro gli archi del muro (l'alcova dell'altare) si vedeva il fondo lontano dei livelli, una lastra
	# lilla chiara e piatta. In casa l'alcova è buia: un fondo scuro dietro il varco (stesse misure del buco del foglio:
	# 30 px di largo, dal pavimento a 56 px).
	var forma := PackedVector2Array([Vector2(-16, -4), Vector2(16, -4), Vector2(16, -41)])
	for k in 9:
		forma.append(Vector2(0, -41) + Vector2.from_angle(-float(k) / 8.0 * PI) * Vector2(16, 16))
	forma.append(Vector2(-16, -41))
	for n: Node in stanza.find_children("*", "SpriteAnimato", true, false):
		var muro := n as SpriteAnimato
		if not String(muro._nome) in ["muro_arco", "muro_varco", "muro_varco2"]:
			continue
		var fondo := Polygon2D.new()
		var punti := PackedVector2Array()
		for v: Vector2 in forma:
			punti.append(v / muro.scale)
		fondo.polygon = punti
		fondo.color = Color(0.07, 0.06, 0.09)
		fondo.material = Effetti.materiale_piatto()
		fondo.show_behind_parent = true
		fondo.add_to_group("alcove_buie")
		muro.add_child(fondo)
