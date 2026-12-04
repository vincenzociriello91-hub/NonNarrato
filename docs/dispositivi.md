# Fatti verificati sui dispositivi (spostato da CLAUDE.md il 04/12/2026, a testo invariato)


Odin 2 Portal, 25/11/2026, versione 0.1.4 (prova fatta a distanza col connettore Odin):
- Parte con Vulkan (renderer Mobile) su Adreno 740: 60 FPS fissi, nessuno scatto, qualità "alta" scelta da sola, tela 640x360 ×3.
- Il controller integrato è visto come "Xbox Series X Controller". Tasti fisici veri non ancora premuti: provati solo tastiera simulata e tocco.
- Tocco: leva, tasti a schermo e tasto indietro (apre la pausa) funzionano.
- Letture Android (batteria, stato termico) funzionano; il margine termico non è disponibile (-1).
- Il rapporto arriva in `/sdcard/Download/NonNarrato_report/`.
- Android non lascia leggere memoria totale e nome del processore a Godot (OS.get_memory_info, OS.get_processor_name): dalla 0.1.20 li legge il plugin (`infoDispositivo`). Lo schermo si dichiara a 60 Hz.

Pixel 8 Pro, 25/11/2026, versioni 0.1.7 e 0.1.8 (bot completo): Mali-G715, Vulkan Mobile, qualità "alta" da sola, tela 748x336 ×4, 60 FPS fissi in ogni fase, nessun errore, stato termico 0. Con limite 120 lo schermo passava a 120 Hz ma il gioco restava a 60: causa probabile il frame pacing di Android (Swappy), fissato a 60 alla creazione dello schermo; dalla 0.1.9 è spento (`enable_frame_pacing=false`) e la frequenza la gestisce `Dispositivo._richiedi_frequenza`. Da verificare nel prossimo rapporto.

Pixel 8 Pro, 26/11/2026, versioni 0.1.18 e 0.1.20 (rapporti da Drive): con limite 120 il gioco va davvero a 120 FPS (risolto il problema di Swappy). Il plugin legge tutto: Tensor G3 (Android dice soc_modello "Tensor G3", produttore "Google"), 9 core fino a 2,91 GHz, 11,3 GB di RAM, Android 17, classe di prestazioni 34, giroscopio, vibrazione dosabile. Bot 0.1.20: 13 fasi tecniche senza errori, poi fermato con la pausa → nemici rimasti in tregua (corretto nella 0.1.21).

Pixel 8 Pro, 27/11/2026, versione 0.1.36 (bot, rapporto da Drive): "alta" con tela 748x336 ×4, 61 FPS medi, ultra 60,5 FPS
medi (peggiore 27 ms), stato termico 0, nessun errore del motore. Unico controllo fallito: "grafica: ripristino dei valori
consigliati" (il controllo voleva la vista senza materiale, ma in "alta" i colori del film lo tengono): corretto nella 0.1.37.
I picchi da 140 ms (uno o due per fase) sono probabilmente i cambi di stanza: da verificare.

Pixel 8 Pro, 28/11/2026, versioni 0.1.41 e 0.1.42 (quattro rapporti da Drive): "alta", tela 748x336 ×4, figure a densità 2,
61 FPS medi, stato termico 0. 0.1.41: 6-7 errori del motore per giro ("Attempted to free invalid ID": corretto nella
0.1.44), picchi di 130-150 ms a ogni cambio di stanza e all'avvio (avvio e fase qualità a 47 FPS medi: da correggere),
bot ucciso più volte fra x 740 e 760 da scheletro@640,480 veterano e dal mago, 25 trappole subite nella galleria (pendolo
e spuntoni), punto di stacco di pavimento>p4 e pavimento>terrazza che oscilla di ±18 px (lezioni contraddittorie del
navigatore), "il forziere ridà le frecce finite" falso nella partita libera. 0.1.42: solo rapporti brevi, senza errori.

Prova a distanza sulla Odin (NON PIÙ: Vincenzo, 30/11/2026, "Non fare più prove sulla Odin"; resta solo come promemoria
di com'era; solo se la batteria non è bassa; poi chiudere il gioco e rispegnere lo schermo):
`curl` dell'APK in `/data/local/tmp`, `pm install -r`, `am start -n com.vincenzo.nonnarrato/com.godot.game.GodotApp`,
`input keyevent`/`input tap`/`input swipe` per i comandi, foto con `odin_schermo`, rapporto in Download,
`am force-stop com.vincenzo.nonnarrato`, `input keyevent 223`.
Bot sulla Odin, solo la partita vera (issue #13, dalla 0.1.57):
`am start -S -n com.vincenzo.nonnarrato/com.godot.game.GodotApp --es nonnarrato_bot partita </dev/null 2>&1 | cat`
(`--es nonnarrato_bot intero` = giro intero). L'extra lo legge il plugin (`avvioBot`, in `Dispositivo._leggi_plugin`):
`--esa command_line_params` non serve, perché Godot lo scarta quando l'attività è esportata (GodotActivity 4.7.2).
Ripiego: menu di pausa, tasto «Bot: solo partita». Sul computer: `-- --bot-partita` oppure `-- --bot --fasi=partita`.
`avvioBot` (0.1.59, issue #15) ignora l'extra se l'attività è riaperta dalle app recenti (`FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY`)
e lo toglie dopo la prima lettura: il bot non riparte da solo.
Alla fine il gioco si chiude da solo e il rapporto (motivo `bot`, `bot.solo_fasi` = ["partita"]) va in Download.

