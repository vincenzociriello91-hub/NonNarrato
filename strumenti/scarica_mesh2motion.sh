#!/bin/bash
# Scarica da Mesh2Motion (CC0) i modelli e le animazioni elencati in strumenti/mesh2motion.json
# e li riunisce in un glb per rig in sorgenti3d/mesh2motion/ (non compresso: Godot non legge EXT_meshopt_compression).
# Uso: bash strumenti/scarica_mesh2motion.sh CARTELLA_DI_LAVORO [rig ...]
# Serve Blender 5 (i file sono salvati con glTF-Transform e meshopt): BLENDER5=/opt/blender/blender-5.2.5-linux-x64/blender
set -e
LAVORO="$1"; shift
BLENDER5="${BLENDER5:-/opt/blender/blender-5.2.5-linux-x64/blender}"
BASE="https://app.mesh2motion.org/assets"
cd "$(dirname "$0")/.."
RIG="$*"
[ -z "$RIG" ] && RIG=$(python3 -c "import json;print(' '.join(json.load(open('strumenti/mesh2motion.json'))))")
mkdir -p "$LAVORO" sorgenti3d/mesh2motion
for r in $RIG; do
	python3 -c "
import json,sys
v=json.load(open('strumenti/mesh2motion.json'))['$r']
print(v['modello']); print(v['scheletro'])
for f in v['animazioni'].values(): print(f)" | while read -r f; do
		mkdir -p "$LAVORO/$(dirname "$f")"
		[ -s "$LAVORO/$f" ] || curl -sf -m 60 -o "$LAVORO/$f" "$BASE/$f" || echo "NON SCARICATO $f"
	done
	"$BLENDER5" -b -P strumenti/unisci_mesh2motion.py -- "$LAVORO" "$r" "sorgenti3d/mesh2motion/$r.glb" 2>&1 | grep -E "^M2M|rror" || true
done
