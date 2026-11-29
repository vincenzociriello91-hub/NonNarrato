#!/bin/bash
# itch_dl.sh <gioco> <filtro nome file> : scarica i file gratuiti di un pacchetto Quaternius da itch.io.
# Lavora nella cartella dove si trova: copiarlo prima in una cartella di lavoro fuori dal repository.
g=$1; filtro=$2; d=$(dirname "$0")
cj=$d/cj_$g.txt
curl -sSL -c $cj -o $d/itch_$g.html https://quaternius.itch.io/$g
tok=$(grep -oE 'name="csrf_token" value="[^"]+"' $d/itch_$g.html | head -1 | sed 's/.*value="//;s/"$//')
url=$(curl -sS -b $cj -c $cj -X POST --form-string "csrf_token=$tok" https://quaternius.itch.io/$g/download_url | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["url"])')
curl -sSL -b $cj -c $cj -o $d/pag_$g.html "$url"
key=$(echo "$url" | sed 's#.*/download/##')
tok2=$(grep -oE 'name="csrf_token" value="[^"]+"' $d/pag_$g.html | head -1 | sed 's/.*value="//;s/"$//')
python3 -I - "$d/pag_$g.html" <<'PY'
import re,sys
h=open(sys.argv[1]).read()
for m in re.finditer(r'data-upload_id="(\d+)".*?class="upload_name"[^>]*>.*?title="([^"]+)"', h, re.S):
    print(m.group(1), m.group(2))
PY
for id in $(grep -oE 'data-upload_id="[0-9]+"' $d/pag_$g.html | grep -oE '[0-9]+' | sort -u); do
  nome=$(python3 -I - "$d/pag_$g.html" "$id" <<'PY'
import re,sys
h=open(sys.argv[1]).read()
m=re.search(r'data-upload_id="%s".*?title="([^"]+)"' % sys.argv[2], h, re.S)
print(m.group(1) if m else "")
PY
)
  case "$nome" in *$filtro*) ;; *) continue;; esac
  f=$(curl -sS -b $cj -c $cj -X POST --form-string "csrf_token=$tok2" "https://quaternius.itch.io/$g/file/$id?source=game_download" | python3 -I -c 'import json,sys;print(json.load(sys.stdin)["url"])')
  mkdir -p $d/dl/$g
  curl -sSL -o "$d/dl/$g/$nome" "$f" && echo "scaricato $nome $(du -h "$d/dl/$g/$nome" | cut -f1)"
done
