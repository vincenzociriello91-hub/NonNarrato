class_name SpriteAnimato
extends Sprite2D
# Sprite nato da un modello 3D: foglio dei colori, foglio delle normali (per le luci)
# ed elenco delle animazioni. I tre file li crea strumenti/render_sprite.gd.

signal finita(nome: String)
signal densita_cambiata          # passato all'altra definizione (chi ha materiali legati ai pixel li rifà)

static var _fogli := {}
# Figure in doppia definizione (0.1.37): con 2 i fogli che hanno la variante "_x2" (il doppio dei pixel)
# si disegnano a metà grandezza in un mondo disegnato al doppio. La decide Principale (Dispositivo.densita_figure).
static var densita_figure := 1
const SUFFISSO_DOPPIA := "_x2"
const GRUPPO_DENSE := "figure_dense"

var animazione := ""
var fotogramma := 0          # posizione dentro l'animazione in corso
var velocita := 1.0
var in_corso := false

var _dati := {}
var _anim := {}
var _cella := Vector2i(16, 16)
var _colonne := 1
var _tempo := 0.0
var densita_px := 1               # pixel del foglio per pixel di gioco (1 o 2)
var scala_base := Vector2.ONE    # 1 / densita_px: schiacciamenti e slanci la moltiplicano, non la sostituiscono
var _nome := ""
var _fotogrammi: Array = []      # fogli ritagliati: [x, y, largo, alto, da_x, da_y] per fotogramma


static func densita(fotogrammi: int, fps: float, fps_minimo: float) -> int:
	# Movimenti fluidi (0.1.33): un'animazione sotto fps_minimo prende k volte i fotogrammi e k volte gli fps.
	# La durata (fotogrammi / fps) resta identica: i tempi di gioco non cambiano.
	if fotogrammi <= 1 or fps <= 0.0 or fps >= fps_minimo:
		return 1
	return ceili(fps_minimo / fps)


static func foglio(nome: String) -> Dictionary:
	if _fogli.has(nome):
		return _fogli[nome]
	var base := "res://arte/sprite/" + nome
	var dati: Variant = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	if typeof(dati) != TYPE_DICTIONARY:
		push_error("Foglio sprite non valido: " + nome)
		dati = {"cella": [16, 16], "piedi": [8, 16], "colonne": 1, "animazioni": {}}
	var tex := CanvasTexture.new()
	tex.diffuse_texture = load(base + ".png")
	tex.normal_texture = load(base + "_n.png")
	var voce := {"texture": tex, "dati": dati}
	_fogli[nome] = voce
	return voce


static var _doppie := {}
const GRUPPO_TELE := "tele_dense"


static func tela(s: Sprite2D, nome: String, regione: Rect2) -> void:
	# Pietra a ripetizione (fondamenta, lastre; armonia 0.1.46): con le figure in doppia definizione anche lei
	# usa il foglio "_x2" a metà grandezza, così tutto il mondo ha la stessa densità di pixel.
	# La regione è in pixel di gioco; aggiorna_tele la rifà quando cambia la densità.
	s.set_meta("tela", [nome, regione])
	if not s.is_in_group(GRUPPO_TELE):
		s.add_to_group(GRUPPO_TELE)
	var d := 2 if densita_figure >= 2 and ha_doppia(nome) else 1
	s.texture = foglio(nome + SUFFISSO_DOPPIA if d == 2 else nome)["texture"]
	s.region_enabled = true
	s.region_rect = Rect2(regione.position * d, regione.size * d)
	s.scale = Vector2.ONE / float(d)


static func aggiorna_tele(albero: SceneTree) -> void:
	for n: Node in albero.get_nodes_in_group(GRUPPO_TELE):
		var m: Array = n.get_meta("tela")
		tela(n as Sprite2D, m[0], m[1])


static func ha_doppia(nome: String) -> bool:
	# Una sola domanda per foglio (frecce e pozioni nascono di continuo).
	if not _doppie.has(nome):
		_doppie[nome] = FileAccess.file_exists("res://arte/sprite/%s%s.json" % [nome, SUFFISSO_DOPPIA])
	return _doppie[nome]


func carica(nome: String) -> void:
	_nome = nome
	var doppia := ha_doppia(nome)
	if doppia and not is_in_group(GRUPPO_DENSE):
		add_to_group(GRUPPO_DENSE)
	var voce := foglio(nome + SUFFISSO_DOPPIA if doppia and densita_figure >= 2 else nome)
	_dati = voce["dati"]
	texture = voce["texture"]
	_cella = Vector2i(int(_dati["cella"][0]), int(_dati["cella"][1]))
	_colonne = maxi(1, int(_dati.get("colonne", 1)))
	_fotogrammi = _dati.get("fotogrammi", [])
	var prima := scala_base
	densita_px = maxi(1, int(_dati.get("densita", 1)))
	scala_base = Vector2.ONE / float(densita_px)
	scale = scale / prima * scala_base   # uno schiacciamento in corso resta
	centered = false
	offset = -Vector2(float(_dati["piedi"][0]), float(_dati["piedi"][1]))
	region_enabled = true
	_mostra(0)


func aggiorna_densita() -> void:
	# Cambiata la densità delle figure (impostazioni o calore): stesso foglio nell'altra definizione,
	# stessa animazione allo stesso punto.
	if _nome == "" or densita_px == (2 if densita_figure >= 2 else 1):
		return
	var anim := animazione
	var f := fotogramma
	var t := _tempo
	var andava := in_corso
	carica(_nome)
	var tutte: Dictionary = _dati.get("animazioni", {})
	if anim != "" and tutte.has(anim):
		animazione = anim
		_anim = tutte[anim]
		fotogramma = clampi(f, 0, (_anim["frame"] as Array).size() - 1)
		_tempo = t
		in_corso = andava
		_mostra(int(_anim["frame"][fotogramma]))
	densita_cambiata.emit()


func dimensione() -> Vector2i:
	# In pixel di gioco (con la doppia definizione il foglio ne ha il doppio).
	return _cella / densita_px


func piedi() -> Vector2:
	return Vector2(float(_dati["piedi"][0]), float(_dati["piedi"][1])) / float(densita_px)


func ha(nome: String) -> bool:
	return (_dati.get("animazioni", {}) as Dictionary).has(nome)


func durata(nome: String) -> float:
	var tutte: Dictionary = _dati.get("animazioni", {})
	if not tutte.has(nome):
		return 0.0
	return float((tutte[nome]["frame"] as Array).size()) / float(tutte[nome]["fps"])


func riproduci(nome: String, ricomincia: bool = false, nuova_velocita: float = 1.0) -> void:
	velocita = nuova_velocita
	if nome == animazione and not ricomincia:
		return  # un'animazione finita resta sull'ultimo fotogramma finché non se ne chiede un'altra
	var tutte: Dictionary = _dati.get("animazioni", {})
	if not tutte.has(nome):
		return
	animazione = nome
	_anim = tutte[nome]
	fotogramma = 0
	_tempo = 0.0
	in_corso = true
	_mostra(int(_anim["frame"][0]))


func posa(nome: String, frazione: float) -> void:
	# Fotogramma scelto dal gioco, non dal tempo (0.1.33): per esempio l'arco del salto secondo la velocità.
	var tutte: Dictionary = _dati.get("animazioni", {})
	if not tutte.has(nome):
		return
	if animazione != nome:
		animazione = nome
		_anim = tutte[nome]
	in_corso = false
	var elenco: Array = _anim["frame"]
	if _anim.get("ciclo", false):
		fotogramma = int(fposmod(frazione, 1.0) * float(elenco.size())) % elenco.size()   # giro: 1 torna a 0
	else:
		fotogramma = clampi(roundi(clampf(frazione, 0.0, 1.0) * float(elenco.size() - 1)), 0, elenco.size() - 1)
	_mostra(int(elenco[fotogramma]))


func _process(delta: float) -> void:
	if _taglio != null and _taglio.flip_h != flip_h:
		_taglio.flip_h = flip_h   # chi usa lo sprite lo gira da fuori
	if not in_corso or _anim.is_empty():
		return
	_tempo += delta * velocita
	var fps: float = _anim["fps"]
	var elenco: Array = _anim["frame"]
	var indice := int(_tempo * fps)
	if indice >= elenco.size():
		if _anim.get("ciclo", false):
			indice = indice % elenco.size()
			_tempo = fmod(_tempo, float(elenco.size()) / fps)
		else:
			in_corso = false
			fotogramma = elenco.size() - 1
			_mostra(int(elenco[fotogramma]))
			finita.emit(animazione)
			return
	if indice != fotogramma:
		fotogramma = indice
		_mostra(int(elenco[indice]))


var _taglio: Sprite2D = null
static var _materiali_taglio := {}


func luce_di_taglio(forza: float = 1.0) -> void:
	# Riga 12a (revisione della 0.1.61: al buio i nemici diventavano sagome nere e le lame sparivano sul muro): una copia
	# dello stesso fotogramma che disegna solo un filo freddo sul bordo alto e un filo più tenue sui fianchi, senza luci
	# (la penombra della stanza non lo spegne). Come la luce della luna di taglio: sagoma e lame si leggono anche al buio.
	if _taglio == null:
		_taglio = Sprite2D.new()
		_taglio.name = "Taglio"
		_taglio.material = materiale_taglio(densita_px)
		add_child(_taglio)
	_taglio.modulate = Color(1, 1, 1, clampf(forza, 0.0, 1.0))
	_sincronizza_taglio()


static func materiale_taglio(d: int) -> ShaderMaterial:
	if not _materiali_taglio.has(d):
		var s := Shader.new()
		s.code = """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 alto : source_color = vec4(0.76, 0.80, 0.92, 0.85);
uniform vec4 fianco : source_color = vec4(0.66, 0.70, 0.84, 0.30);
uniform float spessore = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (c.a < 0.5) { discard; }
	vec2 p = TEXTURE_PIXEL_SIZE * spessore;
	float su = texture(TEXTURE, UV - vec2(0.0, p.y)).a;
	float lato = min(texture(TEXTURE, UV + vec2(p.x, 0.0)).a, texture(TEXTURE, UV - vec2(p.x, 0.0)).a);
	float su2 = texture(TEXTURE, UV - vec2(0.0, p.y * 2.0)).a;
	if (su < 0.5) {
		COLOR = vec4(alto.rgb, alto.a * COLOR.a);
	} else if (su2 < 0.5) {
		COLOR = vec4(alto.rgb, alto.a * 0.45 * COLOR.a);   // secondo pixel, più tenue: il filo si vede anche sul telefono
	} else if (lato < 0.5) {
		COLOR = vec4(fianco.rgb, fianco.a * COLOR.a);
	} else {
		discard;
	}
}
"""
		var m := ShaderMaterial.new()
		m.shader = s
		m.set_shader_parameter("spessore", float(d))   # un pixel di gioco anche nella doppia definizione
		_materiali_taglio[d] = m
	return _materiali_taglio[d]


func _sincronizza_taglio() -> void:
	if _taglio == null:
		return
	_taglio.material = materiale_taglio(densita_px)
	_taglio.texture = texture
	_taglio.region_enabled = region_enabled
	_taglio.region_rect = region_rect
	_taglio.centered = centered
	_taglio.offset = offset
	_taglio.flip_h = flip_h
	_taglio.flip_v = flip_v


func _mostra(i: int) -> void:
	if not _fotogrammi.is_empty():
		# Foglio ritagliato: ogni fotogramma ha il suo rettangolo e il suo posto rispetto ai piedi.
		var r: Array = _fotogrammi[clampi(i, 0, _fotogrammi.size() - 1)]
		region_rect = Rect2(r[0], r[1], r[2], r[3])
		var px := float(_dati["piedi"][0])
		var py := float(_dati["piedi"][1])
		# Il rettangolo è largo uguale ai due lati dei piedi: girato (flip_h) resta al suo posto.
		offset = Vector2(float(r[4]) - px, float(r[5]) - py)
		_sincronizza_taglio()
		return
	@warning_ignore("integer_division")
	var riga := i / _colonne
	region_rect = Rect2((i % _colonne) * _cella.x, riga * _cella.y, _cella.x, _cella.y)
	_sincronizza_taglio()
