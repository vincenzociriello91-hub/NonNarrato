# Blender 5: riunisce modello e animazioni di un rig Mesh2Motion in un solo glb non compresso.
# Uso: blender -b -P strumenti/unisci_mesh2motion.py -- CARTELLA_DI_LAVORO RIG USCITA.glb
import bpy, sys, json, os
a = sys.argv[sys.argv.index("--") + 1:]
lavoro, rig, uscita = a[0], a[1], a[2]
v = json.load(open("strumenti/mesh2motion.json"))[rig]
bpy.ops.wm.read_factory_settings(use_empty=True)
# Per gli umani basta lo scheletro (il corpo è il nostro manichino, con le stesse ossa): il file resta piccolo.
bpy.ops.import_scene.gltf(filepath=os.path.join(lavoro, v["scheletro"] if rig == "human" else v["modello"]))
armatura = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for nome, f in v["animazioni"].items():
	prima = set(bpy.data.objects)
	azioni_prima = set(bpy.data.actions)
	bpy.ops.import_scene.gltf(filepath=os.path.join(lavoro, f))
	for o in set(bpy.data.objects) - prima:
		bpy.data.objects.remove(o, do_unlink=True)   # l'armatura e le forme di ogni file d'animazione non servono
	for azione in set(bpy.data.actions) - azioni_prima:
		azione.name = nome
		azione.use_fake_user = True
		traccia = armatura.animation_data_create().nla_tracks.new()
		traccia.name = nome
		traccia.strips.new(nome, int(azione.frame_range[0]), azione)
bpy.ops.export_scene.gltf(filepath=uscita, export_format="GLB", export_animations=True, export_animation_mode="NLA_TRACKS")
print("M2M", rig, len(v["animazioni"]), "animazioni ->", uscita, os.path.getsize(uscita) // 1024, "KB")
