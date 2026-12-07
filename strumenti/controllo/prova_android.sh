#!/usr/bin/env bash
# Usa un emulatore di prova già avviato e l'APK prodotto per la sua ABI.
set -euo pipefail

apk=${1:?Indicare il percorso del file APK di prova}
uscita=${2:?Indicare una nuova cartella per i rapporti}
durata=${3:-3600}
[[ "$durata" =~ ^[1-9][0-9]{0,4}$ ]]
mkdir -- "$uscita"
strumenti=$(dirname -- "$(realpath -- "$0")")
pacchetto=com.vincenzo.nonnarrato
rapporti=/sdcard/Download/NonNarrato_report

# Una prova automatica deve usare un emulatore indicato esplicitamente.
[[ "${ANDROID_SERIAL:-}" =~ ^emulator-[0-9]+$ ]]
adb install -r "$apk"
attivita=$(adb shell cmd package resolve-activity --brief -a android.intent.action.MAIN \
  -c android.intent.category.LAUNCHER "$pacchetto" | tr -d '\r' | tail -n 1)
[[ "$attivita" == "$pacchetto/"* ]]

# Su Android recente l’APK di debug permette di leggere user:// senza chiedere
# al gioco permessi aggiuntivi per la cartella Download.
privato=false
if adb shell run-as "$pacchetto" id >/dev/null 2>&1; then
  privato=true
fi

elenco_rapporti() {
  if "$privato"; then
    { adb shell run-as "$pacchetto" ls -1 files/rapporti 2>/dev/null || true; } | tr -d '\r'
    return
  fi
  adb shell "for f in '$rapporti'/rapporto_*.json; do [ ! -f \"\$f\" ] || basename \"\$f\"; done" |
    tr -d '\r'
}

scarica_rapporto() {
  local nome="$1"
  if "$privato"; then
    adb exec-out run-as "$pacchetto" cat "files/rapporti/$nome" >"$uscita/$nome"
  else
    adb pull "$rapporti/$nome" "$uscita/$nome"
  fi
}

adb shell am force-stop "$pacchetto"
prima=$(elenco_rapporti)
adb shell am start -W -n "$attivita" --es nonnarrato_bot partita
scadenza=$((SECONDS + durata))
while (( SECONDS < scadenza )); do
  attuali=$(elenco_rapporti)
  while IFS= read -r nome; do
    [[ "$nome" =~ ^rapporto_[0-9_]+\.json$ ]] || continue
    if grep -Fqx -- "$nome" <<< "$prima"; then
      continue
    fi
    if ! scarica_rapporto "$nome"; then
      continue
    fi
    if python3 "$strumenti/esito_android.py" "$uscita/$nome" >"$uscita/esito.txt" 2>&1; then
      cat "$uscita/esito.txt"
      exit 0
    else
      esito=$?
      if (( esito != 2 )); then
        adb logcat -d -t 1500 >"$uscita/logcat.txt"
        cat "$uscita/esito.txt" >&2
        exit "$esito"
      fi
    fi
  done <<< "$attuali"
  sleep 10
done

adb logcat -d -t 1500 >"$uscita/logcat.txt"
if [[ -f "$uscita/esito.txt" ]]; then
  cat "$uscita/esito.txt" >&2
fi
echo "Nessun rapporto riuscito entro ${durata}s" >&2
exit 1
