class_name Sfondo3D
extends CanvasLayer
# Riga 56b (issue #27, Forward+): lo sfondo lontano come vera scena 3D, al posto degli strati 2D di Profondita quando il
# renderer è Forward+ (o Mobile) e il profilo lo permette. Una sala di colonne in prospettiva con la nebbia volumetrica
# del motore (le torce lontane la accendono), l'occlusione ambientale (SSAO), il bagliore delle fiamme e, in "ultra",
# l'illuminazione globale (SDFGI). La telecamera 3D segue quella del gioco: la parallasse è quella vera della prospettiva
# (le colonne vicine scorrono più veloci di quelle in fondo). Si disegna alla risoluzione del gioco su un CanvasLayer sotto il
# mondo: il muro di fondo lo copre e lo si vede solo da archi, grate e brecce, come gli strati 2D.

const PIXEL_PER_METRO := 25.0          # come Stanza.PIXEL_PER_METRO
const MODELLI := "res://arte/sfondo3d/"
const PASSO_COLONNE := 4.2             # metri fra una colonna e l'altra
const FILE := [-9.0, -16.0, -25.0]     # profondità delle file di colonne (metri dietro il muro di fondo)
const SCALA_COLONNA := 2.3             # colonne di quasi 7 metri: una sala grande, non un corridoio
const FONDO := -34.0                   # muro in fondo
const LUCE_OGNI := 20.0                # una torcia lontana ogni tanti metri (con la nebbia volumetrica ogni luce costa)
const COLORE_FIAMMA := Color(1.0, 0.58, 0.26)
const PIANO := 9.0                     # metri fra una galleria e quella sopra

var vista: SubViewport
var telecamera: Camera3D
var ambiente: Environment
var _quadro: TextureRect
var _piani: Array[float] = []          # quote dei pavimenti delle sale (metri, y verso l'alto)
var _lanterne: Array = []              # riga 58: [luce, fiamma, velocità, da, a] figure con la lanterna che camminano lontano


static func disponibile() -> bool:
	# Serve un renderer RenderingDevice (Forward+ o Mobile): con Compatibility niente nebbia volumetrica né SSAO.
	return RenderingServer.get_current_rendering_method() != "gl_compatibility"


func costruisci(e: Rect2, pavimenti_px: Array, nebbia: Color, globale: bool) -> void:
	layer = -20
	follow_viewport_enabled = false
	vista = SubViewport.new()
	vista.own_world_3d = true
	vista.transparent_bg = false
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vista.size = Vector2i(374, 168)
	add_child(vista)
	_quadro = TextureRect.new()
	_quadro.texture = vista.get_texture()
	_quadro.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_quadro.stretch_mode = TextureRect.STRETCH_SCALE
	_quadro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # pixel netti come il resto del gioco (revisione)
	_quadro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_quadro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_quadro)
	telecamera = Camera3D.new()
	telecamera.fov = 38.0   # campo stretto e telecamera lontana: 2-3 colonne per apertura, non una che la riempie
	telecamera.near = 0.5
	telecamera.far = 120.0
	ambiente = _ambiente(nebbia, globale)
	telecamera.environment = ambiente
	vista.add_child(telecamera)
	var da := e.position.x / PIXEL_PER_METRO - 30.0
	var a := e.end.x / PIXEL_PER_METRO + 30.0
	# Gallerie una sopra l'altra ogni PIANO metri, dal pavimento più basso alla cima della stanza: da ogni breccia, a
	# qualunque quota, si vede una sala (la telecamera nella torre non deve guardare nel vuoto).
	var fondo_y := -float(pavimenti_px.max()) / PIXEL_PER_METRO
	var cima_y := -e.position.y / PIXEL_PER_METRO + PIANO
	var y := fondo_y
	while y < cima_y:
		_piani.append(y)
		_sala(da, a, y)
		y += PIANO


func colora(nebbia: Color) -> void:
	# Il colore della nebbia segue la zona (cripta, galleria, sotterraneo), come la nebbia 2D.
	ambiente.volumetric_fog_albedo = nebbia.lerp(Color(0.3, 0.34, 0.44), 0.6)   # fredda, grigia e scura: il caldo solo vicino alle torce
	ambiente.background_color = Color(0.02, 0.02, 0.035).lerp(nebbia, 0.08)


func segui(centro_px: Vector2, schermo: Vector2) -> void:
	# La telecamera 3D sta dove sta quella del gioco (in metri), un po' più indietro del muro di fondo: le cose a
	# profondità diverse scorrono a velocità diverse per la prospettiva vera.
	telecamera.position = Vector3(centro_px.x / PIXEL_PER_METRO, -centro_px.y / PIXEL_PER_METRO, 12.0)
	var dimensione := Vector2i(maxi(64, int(schermo.x)), maxi(36, int(schermo.y)))
	if vista.size != dimensione:
		vista.size = dimensione


func _notification(what: int) -> void:
	# In pausa (menu e titolo davanti) l'immagine non cambia: niente nebbia, SSAO e bagliore ridisegnati per niente
	# (revisione 62, 07 P-13).
	if vista == null:
		return
	if what == NOTIFICATION_PAUSED:
		vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	elif what == NOTIFICATION_UNPAUSED:
		vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _process(delta: float) -> void:
	# Riga 58 (vita lontana): qualcuno con una lanterna attraversa le gallerie, anche quando chi gioca non guarda.
	for l: Array in _lanterne:
		var luce := l[0] as OmniLight3D
		luce.position.x += float(l[2]) * delta
		if luce.position.x > float(l[4]) or luce.position.x < float(l[3]):
			l[2] = -float(l[2])
		luce.light_energy = 0.9 + 0.15 * sin(Time.get_ticks_msec() * 0.006 + luce.position.y)
		(l[1] as Node3D).position = luce.position + Vector3(0.0, sin(Time.get_ticks_msec() * 0.008) * 0.05, 0.0)
	var v := get_viewport()
	if v == null:
		return
	var t := v.get_canvas_transform()
	var schermo := v.get_visible_rect().size
	segui(t.affine_inverse() * (schermo * 0.5), schermo)


func _ambiente(nebbia: Color, globale: bool) -> Environment:
	var a := Environment.new()
	a.background_mode = Environment.BG_COLOR
	a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	a.ambient_light_color = Color(0.4, 0.45, 0.6)
	a.ambient_light_energy = 0.32
	a.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	a.tonemap_exposure = 0.65   # più scura del muro: è lontana (revisione: le brecce sembravano più chiare della pietra)
	a.ssao_enabled = true
	a.ssao_radius = 1.2
	a.ssao_intensity = 2.0
	a.glow_enabled = true
	a.glow_intensity = 0.7
	a.glow_hdr_threshold = 1.0
	a.volumetric_fog_enabled = true
	a.volumetric_fog_density = 0.016
	a.volumetric_fog_emission = Color(0.0, 0.0, 0.0)
	a.volumetric_fog_length = 70.0
	a.volumetric_fog_gi_inject = 1.0
	a.sdfgi_enabled = globale
	ambiente = a
	colora(nebbia)
	# Luce fredda dall'alto e di lato (come dalle finestre): le colonne si leggono come sagome con un lato chiaro.
	var luna := DirectionalLight3D.new()
	luna.light_color = Color(0.62, 0.7, 0.95)
	luna.light_energy = 0.4
	luna.light_volumetric_fog_energy = 0.12
	luna.rotation_degrees = Vector3(-55.0, -35.0, 0.0)
	vista.add_child(luna)
	return a


func _modello(nome: String) -> Mesh:
	var scena := load(MODELLI + nome + ".glb") as PackedScene
	var nodo := scena.instantiate()
	var mesh: Mesh = null
	for m: Node in nodo.find_children("*", "MeshInstance3D", true, false):
		mesh = (m as MeshInstance3D).mesh
		break
	nodo.free()
	return mesh


func _sala(da: float, a: float, y: float) -> void:
	# Pavimento, file di colonne, statue e sarcofagi fra le colonne, muro in fondo, torce lontane.
	var pietra := _modello("pavimento_pietra")
	var mattoni := _modello("pavimento_mattoni")
	var pav := MeshInstance3D.new()
	pav.mesh = pietra
	pav.scale = Vector3((a - da) * 0.5, 1.0, -FONDO * 0.5)
	pav.position = Vector3((da + a) * 0.5, y, FONDO * 0.5)
	_ripeti(pav, Vector3((a - da) * 0.5, -FONDO * 0.5, 1.0))
	vista.add_child(pav)
	var muro := MeshInstance3D.new()
	muro.mesh = mattoni
	muro.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	muro.scale = Vector3((a - da) * 0.5, 1.0, 9.0)
	muro.position = Vector3((da + a) * 0.5, y + 9.0, FONDO)
	_ripeti(muro, Vector3((a - da) * 0.5, 9.0, 1.0))
	vista.add_child(muro)
	var colonna := _modello("colonna")
	for i in FILE.size():
		var z: float = FILE[i]
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = colonna
		var n := int((a - da) / PASSO_COLONNE) + 1
		multi.instance_count = n
		var caso := RandomNumberGenerator.new()
		caso.seed = hash(Vector2(y, z))
		for k in n:
			var x := da + float(k) * PASSO_COLONNE + float(i) * PASSO_COLONNE * 0.37 + caso.randf_range(-0.6, 0.6)
			# Colonne diverse: un po' più grosse o più sottili, ogni tanto spezzata (bassa) o mancante (sotto il pavimento).
			var larga := caso.randf_range(0.85, 1.2)
			var alta := 0.35 if caso.randf() < 0.12 else 1.0
			var sparita := caso.randf() < 0.08
			var base := Basis.from_scale(Vector3(larga, alta, larga) * SCALA_COLONNA * (1.0 + 0.06 * float(i)))
			multi.set_instance_transform(k, Transform3D(base, Vector3(x, y - (20.0 if sparita else 0.0), z)))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = multi
		vista.add_child(mmi)
	# Statue e sarcofagi fra le file, a passo irregolare.
	var statua := _modello("statua")
	var sarcofago := _modello("sarcofago")
	var x0 := da + 3.0
	var k2 := 0
	while x0 < a:
		var oggetto := MeshInstance3D.new()
		if k2 % 3 == 2:
			oggetto.mesh = sarcofago
			oggetto.scale = Vector3.ONE * 0.012
			oggetto.position = Vector3(x0, y, -12.5)
		else:
			oggetto.mesh = statua
			oggetto.scale = Vector3.ONE * 1.6
			oggetto.position = Vector3(x0, y + 1.9, -12.5)
			oggetto.rotation_degrees = Vector3(0.0, 15.0 * float(k2 % 5 - 2), 0.0)
		vista.add_child(oggetto)
		x0 += 7.0 + float((k2 * 5) % 4) * 1.7
		k2 += 1
	# Torce lontane: accendono la nebbia volumetrica (coni di luce nell'aria) e le colonne vicine.
	var xl := da + 5.0
	while xl < a:
		var luce := OmniLight3D.new()
		luce.light_color = COLORE_FIAMMA
		luce.light_energy = 2.0
		luce.omni_range = 11.0
		luce.light_volumetric_fog_energy = 1.0
		luce.position = Vector3(xl, y + 3.2, -12.0 - 6.0 * float(int(xl) % 2))
		vista.add_child(luce)
		var fiamma := MeshInstance3D.new()
		var sfera := SphereMesh.new()
		sfera.radius = 0.22
		sfera.height = 0.5
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = COLORE_FIAMMA * 3.0
		sfera.material = mat
		fiamma.mesh = sfera
		fiamma.position = luce.position
		vista.add_child(fiamma)
		xl += LUCE_OGNI
	# Due lanterne che camminano per galleria, a velocità di passo (1-1,5 m/s), in fondo fra le colonne.
	for k in 2:
		var lanterna := OmniLight3D.new()
		lanterna.light_color = Color(1.0, 0.75, 0.45)
		lanterna.light_energy = 1.0
		lanterna.omni_range = 4.0
		lanterna.light_volumetric_fog_energy = 1.4
		lanterna.position = Vector3(lerpf(da, a, 0.3 + 0.4 * float(k)), y + 1.4, -20.0 - 3.0 * float(k))
		vista.add_child(lanterna)
		var luccichio := MeshInstance3D.new()
		var palla := SphereMesh.new()
		palla.radius = 0.1
		palla.height = 0.2
		var m2 := StandardMaterial3D.new()
		m2.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m2.albedo_color = Color(1.0, 0.75, 0.45) * 3.0
		palla.material = m2
		luccichio.mesh = palla
		vista.add_child(luccichio)
		_lanterne.append([lanterna, luccichio, (1.0 + 0.5 * float(k)) * (1.0 if k == 0 else -1.0), da, a])


func _ripeti(nodo: MeshInstance3D, quante: Vector3) -> void:
	# Il pavimento e il muro sono un quadrato di 2 metri ingrandito: la texture si ripete invece di allargarsi.
	var mesh := nodo.mesh
	if mesh == null or mesh.get_surface_count() == 0:
		return
	var base := mesh.surface_get_material(0) as StandardMaterial3D
	if base == null:
		return
	var m := base.duplicate() as StandardMaterial3D
	m.uv1_scale = quante
	nodo.material_override = m
