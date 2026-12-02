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

- `sul_posto.gd` (e `tremolio.gd`, lo stesso): nel gioco normale, nemici che camminano sul posto o tremano vicino a un punto
  (`--dove=x,y [--secondi=20]`); `foto_punto.gd`: una foto in un punto in un file (`--dove=x,y --file=PATH`);
  `foto_avvio.sh FILE.png [secondi] [risoluzione]`: avvio come chi gioca e foto dello schermo con ffmpeg. Rifatti il
  02/12/2026 (gli originali erano fuori dal repository ed erano andati persi).
