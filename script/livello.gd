class_name Livello
extends RefCounted
# Livelli come dati (fase 14.1, decisione di Vincenzo del 29/11/2026: "via di mezzo").
# Un livello è un file JSON in res://livelli/ con il suo tema, la sua traccia e le sue stanze fatte a mano.
# A ogni sogno il costruttore mescola le stanze, ma solo quelle di quel livello e lungo la traccia:
# gli slot fissi (ingresso, frammenti, mid boss, boss, uscita) ci sono sempre e nello stesso ordine,
# cambia quale stanza riempie ogni slot. Come Dead Cells (Bénard, "a hybrid approach", 2017): per ogni slot
# si prova una stanza a caso del tipo giusto e con le uscite giuste, finché ne va bene una.
#
# Stanza (coordinate locali: 0,0 in alto a sinistra):
#   nome, tipo, largo, alto, uscite {"sx": y del pavimento, "dx": y}, blocchi [[x,y,l,a]], piattaforme [[x,y,l]],
#   torce [[x,y]], arredi [[foglio,x,y]], nemici [[tipo,x,y,dorme]], forzieri [[x,y]], inizio [x,y] (solo ingresso),
#   uscita [x,y] (solo uscita), muro (sigle del muro di fondo, come Stanza.SIGLE; "" = muro pieno).
# Le pareti con il varco delle uscite e il soffitto li mette il costruttore.

const CARTELLA := "res://livelli/"
const MURO := 48.0                 # spessore di pareti e soffitto
const VARCO := 112.0               # altezza del varco di un'uscita (un umano è alto 45 px, si passa anche saltando)
const TESTA := 48.0                # spazio libero sopra una superficie perché ci si possa stare in piedi


static func carica(nome: String) -> Dictionary:
	var testo := FileAccess.get_file_as_string(CARTELLA + nome + ".json")
	var dati: Variant = JSON.parse_string(testo)
	if typeof(dati) != TYPE_DICTIONARY:
		return {}
	# Controllo da capo: un livello può riusare le stanze di un altro ("stanze_da") e aggiungerne di sue (boss, riposo).
	if dati.has("stanze_da"):
		var base := carica(String(dati["stanze_da"]))
		var proprie: Array = dati.get("stanze", [])
		dati["stanze"] = (base.get("stanze", []) as Array) + proprie
	return dati


static func costruisci(def: Dictionary, seme: int) -> Dictionary:
	# Il livello di questo sogno: le stanze scelte, messe in fila, in coordinate del mondo. {} se la traccia
	# non si può riempire (una stanza di un tipo che manca o uscite che non combaciano).
	var caso := RandomNumberGenerator.new()
	caso.seed = seme
	var usate := {}
	var scelte: Array = []
	var origine := Vector2.ZERO
	var y_uscita := 0.0
	var traccia: Array = def.get("traccia", [])
	for k in traccia.size():
		var slot: String = traccia[k]
		var adatte: Array = []
		for s: Dictionary in def.get("stanze", []):
			if s["tipo"] == slot and not usate.has(s["nome"]) and _uscite_giuste(s, k == 0, k == traccia.size() - 1):
				adatte.append(s)
		if adatte.is_empty():
			return {}
		var s: Dictionary = adatte[caso.randi() % adatte.size()]
		usate[s["nome"]] = true
		if not scelte.is_empty():
			# L'uscita a sinistra di questa stanza sta alla stessa quota dell'uscita a destra della precedente.
			origine.y = y_uscita - float(s["uscite"]["sx"])
		scelte.append({"def": s, "origine": origine})
		if s["uscite"].has("dx"):
			y_uscita = origine.y + float(s["uscite"]["dx"])
		origine.x += float(s["largo"]) + MURO   # fra due stanze il muro di confine col varco
	return _in_mondo(def, scelte, seme)


static func _uscite_giuste(s: Dictionary, prima: bool, ultima: bool) -> bool:
	var u: Dictionary = s.get("uscite", {})
	return (u.has("sx") != prima) and (u.has("dx") != ultima)


static func _in_mondo(def: Dictionary, scelte: Array, seme: int) -> Dictionary:
	var l := {"nome": def.get("nome", ""), "tema": def.get("tema", ""), "seme": seme, "stanze": [], "blocchi": [],
			"piattaforme": [], "torce": [], "arredi": [], "nemici": [], "forzieri": [], "superfici": [], "muro": [],
			"maree": [], "sacche": [], "acque": [], "forze": [], "eventi": [], "finti": [], "veggenti": [], "arene": [], "altari": [], "postazioni": [], "ricordi": [], "elementi": [], "scale": []}
	for i in scelte.size():
		var s: Dictionary = scelte[i]["def"]
		var o: Vector2 = scelte[i]["origine"]
		var rett := Rect2(o, Vector2(float(s["largo"]), float(s["alto"])))
		var blocchi: Array = []
		for b: Array in s.get("blocchi", []):
			blocchi.append(Rect2(o + Vector2(b[0], b[1]), Vector2(b[2], b[3])))
		l["blocchi"].append_array(blocchi)
		var piattaforme: Array = []
		for p: Array in s.get("piattaforme", []):
			piattaforme.append([o.x + float(p[0]), o.y + float(p[1]), float(p[2])])
		l["piattaforme"].append_array(piattaforme)
		for t: Array in s.get("torce", []):
			l["torce"].append(o + Vector2(t[0], t[1]))
		for a: Array in s.get("arredi", []):
			l["arredi"].append([a[0], o + Vector2(a[1], a[2])])
		for n: Array in s.get("nemici", []):
			l["nemici"].append([n[0], o + Vector2(n[1], n[2]), bool(n[3]) if n.size() > 3 else false])
		for f: Array in s.get("forzieri", []):
			l["forzieri"].append(o + Vector2(f[0], f[1]))
		if s.has("marea"):
			# Riga 16: acqua che sale e scende (Marea). Quote e x locali alla stanza.
			var m: Dictionary = s["marea"]
			var grate: Array = []
			for g: Array in m.get("grate", []):
				grate.append({"dove": o + Vector2(g[0], g[1]), "alto": float(g[2])})
			l["maree"].append({"nome": "%s_%d" % [s["nome"], i], "stanza": rett,
					"pozzo": [o.x + float(m["pozzo"][0]), o.x + float(m["pozzo"][1])], "pavimento": o.y + float(m["pavimento"]),
					"fondo": o.y + float(m["fondo"]), "basso": o.y + float(m["basso"]), "alto": o.y + float(m["alto"]),
					"tempi": m.get("tempi", [12, 2.5, 4, 6, 4]), "danno": float(m.get("danno", 0.0)), "grate": grate})
		for fz: Dictionary in s.get("forze", []):
			# Riga 17: forze esterne (corrente, trazione, gorgo, rete), coordinate locali.
			var r: Array = fz["rett"]
			var voce := {"tipo": fz["tipo"], "rett": Rect2(o + Vector2(r[0], r[1]), Vector2(r[2], r[3])), "forza": float(fz["forza"])}
			if fz.has("verso"):
				voce["verso"] = Vector2(fz["verso"][0], fz["verso"][1])
			if fz.has("centro"):
				voce["centro"] = o + Vector2(fz["centro"][0], fz["centro"][1])
			l["forze"].append(voce)
		for ev: Dictionary in s.get("eventi", []):
			# Riga 20: eventi di livello, coordinate locali. Un beccheggio muove una delle piattaforme della stanza (resta
			# fra le superfici del navigatore, ma non si costruisce ferma: la fa l'evento).
			var voce: Dictionary = ev.duplicate(true)
			if ev.has("rett"):
				voce["rett"] = Rect2(o + Vector2(ev["rett"][0], ev["rett"][1]), Vector2(ev["rett"][2], ev["rett"][3]))
			if ev.has("centro"):
				voce["centro"] = o + Vector2(ev["centro"][0], ev["centro"][1])
			if ev.has("aggancio"):
				voce["aggancio"] = o.y + float(ev["aggancio"])
			if ev.has("piattaforma"):
				var pt: Array = piattaforme[int(ev["piattaforma"])]
				voce["ponte"] = [pt[0], pt[1], pt[2]]
				pt.append(true)   # mobile: Stanza non la costruisce ferma
			l["eventi"].append(voce)
		for fi: Dictionary in s.get("finti", []):
			# Riga 21: cose finte (non entrano fra blocchi e superfici: non reggono e non fermano).
			var r: Array = fi["rett"]
			l["finti"].append({"tipo": fi["tipo"], "rett": Rect2(o + Vector2(r[0], r[1]), Vector2(r[2], r[3])),
					"foglio": fi.get("foglio", "scheletro")})
		if s.has("arena"):
			# Riga 22: arena con porte, ondate ed eventuale parete che avanza (coordinate locali).
			var ar: Dictionary = s["arena"]
			var porte: Array = []
			for p: Array in ar.get("porte", []):
				porte.append([o.x + float(p[0]), o.y + float(p[1]), float(p[2])])
			var ondate: Array = []
			for gruppo: Array in ar.get("ondate", []):
				var g2: Array = []
				for v: Array in gruppo:
					g2.append([v[0], o.x + float(v[1]), o.y + float(v[2])])
				ondate.append(g2)
			var r: Array = ar["rett"]
			var voce := {"rett": Rect2(o + Vector2(r[0], r[1]), Vector2(r[2], r[3])), "porte": porte, "ondate": ondate,
					"custode": ar.get("custode", false)}
			for k in ["regola", "tempo", "su_richiesta"]:
				if ar.has(k):
					voce[k] = ar[k]   # riga 33: sfida
			if ar.has("lapide"):
				voce["lapide"] = o + Vector2(ar["lapide"][0], ar["lapide"][1])
			if ar.has("stringe"):
				var st: Dictionary = ar["stringe"]
				voce["stringe"] = {"lato": int(st["lato"]), "x": o.x + float(st["x"]), "fino": o.x + float(st["fino"]),
						"velocita": float(st.get("velocita", 8.0))}
			l["arene"].append(voce)
		for alt: Array in s.get("altari", []):
			l["altari"].append(o + Vector2(alt[0], alt[1]))
		for po: Array in s.get("postazioni", []):
			l["postazioni"].append([String(po[0]), o + Vector2(po[1], po[2])])   # riga 42
		for sc: Array in s.get("scale", []):
			l["scale"].append([o + Vector2(sc[0], sc[1]), o + Vector2(sc[2], sc[3])])   # travi di una scala di legno (riga 48)
		for ri: Array in s.get("ricordi", []):
			l["ricordi"].append([String(ri[0]), o + Vector2(ri[1], ri[2])])   # riga 47b: ricordi nelle spedizioni
		for el: Dictionary in s.get("elementi", []):   # controllo da capo: segreti, altari di riposo, NPC, ospiti...
			var c := el.duplicate(true)
			c["pos"] = o + Vector2(float(el["x"]), float(el["y"]))
			if c.has("fondo"):
				c["fondo"] = o.y + float(el["fondo"])
			l["elementi"].append(c)
		for vg: Array in s.get("veggenti", []):
			l["veggenti"].append(o + Vector2(vg[0], vg[1]))
		for sc: Array in s.get("sacche", []):
			l["sacche"].append(Rect2(o + Vector2(sc[0], sc[1]), Vector2(sc[2], sc[3])))
		if s.has("inizio"):
			l["inizio"] = o + Vector2(s["inizio"][0], s["inizio"][1])
		if s.has("uscita"):
			l["uscita"] = o + Vector2(s["uscita"][0], s["uscita"][1])
		l["muro"].append({"rett": rett, "sigle": s.get("muro", ""), "seme": seme + i})
		l["stanze"].append({"nome": s["nome"], "tipo": s["tipo"], "rett": rett, "punto": _punto_della_stanza(s, o)})
	var pareti := _pareti(scelte)
	l["blocchi"].append_array(pareti)
	l["superfici"] = superfici_di(l["blocchi"], l["piattaforme"], scelte)
	_per_stanza(l, pareti)
	for st: Dictionary in l["stanze"]:
		st["punto"] = _punto_libero(st["rett"], l["superfici"], st["punto"])
	var tutto: Rect2 = l["stanze"][0]["rett"]
	for st: Dictionary in l["stanze"]:
		tutto = tutto.merge(st["rett"])
	l["limiti"] = tutto.grow(MURO)
	return l


static func _per_stanza(l: Dictionary, pareti: Array) -> void:
	# Ogni cosa del livello va alla stanza dove sta (fase 14.2: le stanze si costruiscono a pezzi, quando ci si avvicina).
	# Pareti e soffitti vanno alla stanza che contiene il loro centro, il muro di confine a quella di sinistra.
	var chiavi := ["blocchi", "piattaforme", "torce", "arredi", "nemici", "forzieri"]
	for st: Dictionary in l["stanze"]:
		for k: String in chiavi:
			st[k] = []
	var indice := func(p: Vector2) -> int:
		var meglio := 0
		for i in l["stanze"].size():
			var r: Rect2 = l["stanze"][i]["rett"]
			if p.x >= r.position.x:
				meglio = i
		return meglio
	for b: Rect2 in l["blocchi"]:
		l["stanze"][indice.call(b.get_center())]["blocchi"].append(b)
	for p: Array in l["piattaforme"]:
		l["stanze"][indice.call(Vector2(p[0] + p[2] * 0.5, p[1]))]["piattaforme"].append(p)
	for t: Vector2 in l["torce"]:
		l["stanze"][indice.call(t)]["torce"].append(t)
	for a: Array in l["arredi"]:
		l["stanze"][indice.call(a[1])]["arredi"].append(a)
	for n: Array in l["nemici"]:
		l["stanze"][indice.call(n[1])]["nemici"].append(n)
	for f: Vector2 in l["forzieri"]:
		l["stanze"][indice.call(f)]["forzieri"].append(f)
	for i in l["stanze"].size():
		l["stanze"][i]["muro"] = l["muro"][i]


static func _pareti(scelte: Array) -> Array:
	# Soffitti e pareti. Fra due stanze c'è un muro di confine largo MURO con il varco alla quota dell'uscita, alto
	# quanto le due stanze insieme (se una è più alta, il muro copre anche la parte che sporge: niente buchi nel vuoto).
	var r: Array = []
	for i in scelte.size():
		var s: Dictionary = scelte[i]["def"]
		var o: Vector2 = scelte[i]["origine"]
		r.append(Rect2(o + Vector2(-MURO, -MURO), Vector2(float(s["largo"]) + 2.0 * MURO, MURO)))
	var prima: Dictionary = scelte[0]
	r.append(Rect2(prima["origine"] + Vector2(-MURO, -MURO), Vector2(MURO, float(prima["def"]["alto"]) + MURO)))
	var ultima: Dictionary = scelte.back()
	r.append(Rect2(ultima["origine"] + Vector2(float(ultima["def"]["largo"]), -MURO), Vector2(MURO, float(ultima["def"]["alto"]) + MURO)))
	for i in scelte.size() - 1:
		var a: Dictionary = scelte[i]
		var b: Dictionary = scelte[i + 1]
		var x: float = a["origine"].x + float(a["def"]["largo"])
		var cima := minf(a["origine"].y, b["origine"].y) - MURO
		var fondo := maxf(a["origine"].y + float(a["def"]["alto"]), b["origine"].y + float(b["def"]["alto"]))
		var y: float = a["origine"].y + float(a["def"]["uscite"]["dx"])
		r.append(Rect2(x, cima, MURO, y - VARCO - cima))
		r.append(Rect2(x, y, MURO, fondo - y))
	return r


static func superfici_di(blocchi: Array, piattaforme: Array, scelte: Array) -> Array:
	# Dove si sta in piedi: il bordo alto di ogni blocco, tolte le parti con un altro blocco subito sopra
	# (meno di TESTA px di spazio), più le piattaforme passanti. Stesso formato di Stanza.superfici().
	# Gli id portano il nome della stanza: l'esperienza del bot su un salto vale per quella stanza in ogni sogno.
	var tratti_pieni: Array = []
	for b: Rect2 in blocchi:
		var tratti: Array = [[b.position.x, b.end.x]]
		for c: Rect2 in blocchi:
			if c != b and c.end.y <= b.position.y + 0.5 and c.end.y >= b.position.y - TESTA:
				tratti = _togli(tratti, c.position.x, c.end.x)
		for t: Array in tratti:
			# Solo dentro una stanza (o nel varco fra due): il tetto dei soffitti e dei muri di confine non conta.
			var sopra := Vector2((float(t[0]) + float(t[1])) * 0.5, b.position.y - 4.0)
			if scelte.any(func(sc: Dictionary) -> bool:
					return Rect2(sc["origine"], Vector2(float(sc["def"]["largo"]), float(sc["def"]["alto"]))).grow_individual(MURO, 0, MURO, 0).has_point(sopra)):
				tratti_pieni.append([float(t[0]), float(t[1]), b.position.y])
	# Due tratti alla stessa quota che si toccano (pavimento e parete sotto il varco, pavimenti di due stanze)
	# sono una superficie sola: il navigatore non ha un passaggio "cammina".
	tratti_pieni.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2] or (a[2] == b[2] and a[0] < b[0]))
	var uniti: Array = []
	for t: Array in tratti_pieni:
		if not uniti.is_empty() and absf(float(uniti.back()[2]) - float(t[2])) < 0.5 and float(t[0]) <= float(uniti.back()[1]) + 1.0:
			uniti.back()[1] = maxf(float(uniti.back()[1]), float(t[1]))
		else:
			uniti.append(t.duplicate())
	var elenco: Array = []
	var conti := {}
	for t: Array in uniti:
		if float(t[1]) - float(t[0]) >= 16.0:
			var nome := _nome_stanza(scelte, Vector2(float(t[0]) + 1.0, float(t[2])))
			conti[nome] = int(conti.get(nome, -1)) + 1
			elenco.append({"id": "%s/s%d" % [nome, conti[nome]], "x0": t[0], "x1": t[1], "y": t[2], "passante": false})
	for p: Array in piattaforme:
		var nome := _nome_stanza(scelte, Vector2(float(p[0]) + float(p[2]) * 0.5, float(p[1])))
		conti[nome] = int(conti.get(nome, -1)) + 1
		elenco.append({"id": "%s/p%d" % [nome, conti[nome]], "x0": p[0], "x1": p[0] + p[2], "y": p[1], "passante": true})
	return elenco


static func _nome_stanza(scelte: Array, punto: Vector2) -> String:
	# La stanza dove comincia il tratto (un pavimento unito a quello della stanza dopo prende il nome della prima).
	for sc: Dictionary in scelte:
		var o: Vector2 = sc["origine"]
		if punto.x >= o.x - MURO - 1.0 and punto.x < o.x + float(sc["def"]["largo"]):
			return sc["def"]["nome"]
	return "confine"


static func _togli(tratti: Array, x0: float, x1: float) -> Array:
	var fuori: Array = []
	for t: Array in tratti:
		if x1 <= t[0] or x0 >= t[1]:
			fuori.append(t)
			continue
		if x0 > t[0]:
			fuori.append([t[0], x0])
		if x1 < t[1]:
			fuori.append([x1, t[1]])
	return fuori


static func _punto_della_stanza(s: Dictionary, o: Vector2) -> Vector2:
	# Dove guardare la stanza (foto delle zone, copertura del bot): a metà, alla quota del pavimento dell'uscita più bassa.
	var y := 0.0
	for lato: String in ["sx", "dx"]:
		if s["uscite"].has(lato):
			y = maxf(y, float(s["uscite"][lato]))
	return o + Vector2(float(s["largo"]) * 0.5, y)


static func _punto_libero(r: Rect2, superfici: Array, ripiego: Vector2) -> Vector2:
	# Un punto dove stare in piedi nella stanza, il più vicino al centro: sulla superficie piena che occupa più stanza
	# (al centro può esserci un altare o un sarcofago su un rialzo).
	var meglio := -1.0
	var punto := ripiego
	for sup: Dictionary in superfici:
		if sup["passante"]:
			continue
		var x0 := maxf(float(sup["x0"]), r.position.x) + 16.0
		var x1 := minf(float(sup["x1"]), r.end.x) - 16.0
		if x1 - x0 > meglio and float(sup["y"]) > r.position.y and float(sup["y"]) <= r.end.y:
			meglio = x1 - x0
			punto = Vector2(clampf(r.get_center().x, x0, x1), float(sup["y"]))
	return punto


static func stanza_di(l: Dictionary, punto: Vector2) -> Dictionary:
	# La stanza che contiene il punto (il muro di confine conta per la stanza a sinistra).
	for st: Dictionary in l.get("stanze", []):
		if (st["rett"] as Rect2).grow_individual(0.0, MURO, MURO, 0.0).has_point(punto):
			return st
	return {}


static func controlla(l: Dictionary) -> Array:
	# I difetti di un livello costruito (per la prova): stanze sovrapposte, niente inizio o uscita, cose dentro la pietra.
	if l.is_empty():
		return ["livello vuoto: la traccia non si riempie"]
	var errori: Array = []
	if not l.has("inizio") or not l.has("uscita"):
		errori.append("manca l'inizio o l'uscita")
	var stanze: Array = l["stanze"]
	for i in stanze.size():
		for j in range(i + 1, stanze.size()):
			if (stanze[i]["rett"] as Rect2).intersects(stanze[j]["rett"]):
				errori.append("%s e %s si sovrappongono" % [stanze[i]["nome"], stanze[j]["nome"]])
	var punti: Array = [["inizio", l.get("inizio", Vector2.ZERO) + Vector2(0, -20)], ["uscita", l.get("uscita", Vector2.ZERO) + Vector2(0, -20)]]
	for t: Vector2 in l["torce"]:
		punti.append(["torcia", t])
	for n: Array in l["nemici"]:
		punti.append([n[0], n[1] + Vector2(0, -16)])
	for f: Vector2 in l["forzieri"]:
		punti.append(["forziere", f + Vector2(0, -10)])
	for a: Array in l["arredi"]:
		punti.append([a[0], a[1] + Vector2(0, -6)])
	for p: Array in punti:
		for b: Rect2 in l["blocchi"]:
			if b.grow(-1.0).has_point(p[1]):
				errori.append("%s dentro la pietra a %s" % [p[0], p[1]])
				break
	return errori
