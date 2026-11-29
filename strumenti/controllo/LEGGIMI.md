# Strumenti di controllo

Strumenti usati per le foto, le revisioni da critico e le misure. Restano fuori dall'APK (`exclude_filter` di `strumenti/*`).
I `.gd` si lanciano con `DISPLAY=:77 godot --rendering-driver opengl3 --path . -s res://strumenti/controllo/<nome>.gd -- ...`
(l'uso è scritto in testa a ogni file). Nessuno tocca la memoria dei nemici.

- `foto_hud.gd`: HUD in nove situazioni (base, ferito, esausto, sott'acqua, armi, messaggi, bot, luce, buio), personaggio
  invincibile durante le foto.
- `foto_prova.gd`: foto di zone con alcune cose spente (nebbia, materiale dei muri, raggi, luci, fondamenta, sagome).
- `foto.gd`: foto mirate in punti dati (`--dove=x,y;x,y`).
- `figura.gd`: fogli dei fotogrammi del protagonista; `sequenza2.gd`: sequenze di movimento nel gioco vero.
- `aspetti.gd`: il protagonista con vari aspetti; `confronto.gd`: due stili nello stesso punto.
- `neri.py FOTO`: cerca blocchi neri pieni in una foto.
- `tavola.py CARTELLA_FOGLI USCITA [nomi]` e `croma.py CARTELLA_FOGLI`: tavola di confronto dei fogli e misure di colore
  e luminosità (usano `misura_lib.py`).
- `mosse_nemici.gd`: mosse dei nemici nel gioco vero, una riga per mossa, ritagli ingranditi fra chi gioca e il nemico
  (`--file=PATH [--tipo=scheletro] [--ogni=3]`, con `--resolution 1496x672`).
- `itch_dl.sh`: scarica i pacchetti gratuiti di Quaternius da itch.io (copiarlo in una cartella di lavoro).

Persi con le sessioni vecchie (non erano nel repository): `sul_posto.gd` e `tremolio.gd` (nemici che camminano sul posto o
tremano: oggi li misura la partita del bot, `sul_posto_massimo_s` e `nemici_incastrati` nel rapporto), `foto_punto.gd`
(sostituito da `foto.gd`), `foto_avvio.sh` (foto dell'avvio come chi gioca: da rifare quando serve).
