#!/bin/bash
# Avvio come chi gioca (schermata d'avvio e titolo, senza --prova) e foto dello schermo dopo qualche secondo:
#   bash strumenti/controllo/foto_avvio.sh FILE.png [secondi=12] [risoluzione=1496x672]
# Serve lo schermo virtuale (Xvfb :77) e ffmpeg. Rifatto il 02/12/2026 (l'originale era fuori dal repository).
set -u
FILE="${1:?serve il file della foto}"
SECONDI="${2:-12}"
RIS="${3:-1496x672}"
cd "$(dirname "$0")/../.."
pgrep -f "Xvfb :77" >/dev/null || { Xvfb :77 -screen 0 3008x1440x24 >/dev/null 2>&1 & sleep 1; }
DISPLAY=:77 godot --rendering-driver opengl3 --resolution "$RIS" --position 0,0 --path . >/dev/null 2>&1 &
PID=$!
sleep "$SECONDI"
ffmpeg -loglevel error -y -f x11grab -video_size "$RIS" -i :77+0,0 -frames:v 1 "$FILE"
kill "$PID" 2>/dev/null
wait "$PID" 2>/dev/null
echo "FOTO $FILE"
