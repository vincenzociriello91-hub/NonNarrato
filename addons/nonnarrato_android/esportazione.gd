@tool
extends EditorPlugin
# Mette nel manifest dell'APK la riga che fa trovare a Godot il plugin Android
# (addons/nonnarrato_android.jar, compilato da strumenti/compila_plugin.sh).
# Funziona solo con la compilazione Gradle (gradle_build/use_gradle_build=true).

var _esporta: Esportazione


func _enter_tree() -> void:
	_esporta = Esportazione.new()
	add_export_plugin(_esporta)


func _exit_tree() -> void:
	remove_export_plugin(_esporta)
	_esporta = null


class Esportazione extends EditorExportPlugin:
	const MANICHINO := "res://modelli/manichino.scn"
	const FIGURA := "res://arte/figure/protagonista.json"
	const CATALOGO := preload("res://script/equipaggiamento.gd")
	const MANICHINO_ANDROID := "res://modelli/manichino_android.scn"

	func _get_name() -> String:
		return "NonNarratoAndroid"

	func _supports_platform(piattaforma: EditorExportPlatform) -> bool:
		return piattaforma is EditorExportPlatformAndroid

	func _export_file(percorso: String, _tipo: String, _caratteristiche: PackedStringArray) -> void:
		if percorso != MANICHINO:
			return
		var modello := load(MANICHINO) as PackedScene
		if modello == null:
			return
		var scena := modello.instantiate()
		var ridotto := PackedScene.new()
		var pronto := _tieni_clip_del_gioco(scena) and _tieni_pezzi_del_gioco(scena) and ridotto.pack(scena) == OK
		scena.free()
		if not pronto:
			return
		# La personalizzazione automatica delle scene salva senza compressione.
		# Qui si usa lo stesso formato compresso del manichino di lavoro.
		var file := FileAccess.create_temp(FileAccess.WRITE, "nonnarrato-manichino")
		if file == null:
			return
		var temporaneo := file.get_path_absolute() + ".scn"
		var esito := ResourceSaver.save(ridotto, temporaneo, ResourceSaver.FLAG_COMPRESS)
		var dati := FileAccess.get_file_as_bytes(temporaneo) if esito == OK else PackedByteArray()
		DirAccess.remove_absolute(temporaneo)
		if not dati.is_empty():
			add_file(MANICHINO_ANDROID, dati, true)

	func _tieni_clip_del_gioco(scena: Node) -> bool:
		var figura: Variant = JSON.parse_string(FileAccess.get_file_as_string(FIGURA))
		if not figura is Dictionary:
			return false
		var lettore := scena.get_node_or_null("AnimationPlayer") as AnimationPlayer
		if lettore == null or not lettore.has_animation_library(&""):
			return false
		var completa := lettore.get_animation_library(&"")
		var richieste := {}
		for azione: Dictionary in figura.get("animazioni", []) + figura.get("prove", []):
			richieste[StringName(azione["clip"])] = true
		for gruppo: Dictionary in (figura.get("mosse", {}) as Dictionary).values():
			for cambio: Dictionary in (gruppo.get("animazioni", {}) as Dictionary).values():
				if cambio.has("clip"):
					richieste[StringName(cambio["clip"])] = true
		if richieste.is_empty():
			return false
		for nome: StringName in richieste:
			if not completa.has_animation(nome):
				return false
		var ridotta := AnimationLibrary.new()
		for nome: StringName in completa.get_animation_list():
			if nome == &"RESET" or richieste.has(nome):
				ridotta.add_animation(nome, completa.get_animation(nome))
		# Sostituisce la libreria nell'istanza da esportare. Gli strumenti continuano a usare tutte le clip.
		lettore.remove_animation_library(&"")
		lettore.add_animation_library(&"", ridotta)
		return true

	func _tieni_pezzi_del_gioco(scena: Node) -> bool:
		var necessari := {}
		for oggetto: Array in CATALOGO.OGGETTI.values():
			for nome: String in oggetto[2]:
				necessari[nome] = true
		for insieme: Array in Giocatore.IN_MANO.values():
			for nome: String in insieme:
				necessari[nome] = true
		var pezzi := scena.find_children("*__*", "MeshInstance3D", true, false)
		var presenti := {}
		for pezzo: MeshInstance3D in pezzi:
			presenti[String(pezzo.name)] = true
		for nome: String in necessari:
			if not presenti.has(nome):
				return false
		for pezzo: MeshInstance3D in pezzi:
			if pezzo.get_child_count() == 0 and not necessari.has(String(pezzo.name)):
				pezzo.free()
		return true

	func _get_android_manifest_application_element_contents(_piattaforma: EditorExportPlatform, debug: bool) -> String:
		if not FileAccess.file_exists("res://addons/nonnarrato_android.jar"):
			return ""
		var elementi := "\n        <meta-data android:name=\"org.godotengine.plugin.v2.NonNarratoAndroid\" android:value=\"com.vincenzo.nonnarrato.NonNarratoAndroid\" />\n"
		if debug:
			elementi += """
		<activity-alias android:name="com.vincenzo.nonnarrato.GameLoop"
			android:targetActivity="com.godot.game.GodotApp" android:exported="true">
			<intent-filter>
				<action android:name="com.google.intent.action.TEST_LOOP" />
				<category android:name="android.intent.category.DEFAULT" />
				<data android:scheme="content" android:mimeType="application/javascript" />
			</intent-filter>
		</activity-alias>
		<meta-data android:name="com.google.test.loops" android:value="1" />
"""
		return elementi
