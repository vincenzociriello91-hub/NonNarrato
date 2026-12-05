# Forward+ voce per voce (issue #27)

Vincenzo, 01/12/2026: "Il mio obbiettivo è rendere tutto il gioco Forward+". Questo elenco dice, per ogni parte che si
vede, se è stata controllata, se va bene così con Forward+ o cosa è cambiato, quale funzione di Forward+ usa o potrebbe
usare, e se qualcosa resta da fare (con la riga della roadmap). Una cosa nuova che si disegna = una voce qui.

Fatti di partenza, verificati sul motore (Godot 4.7.2, Vulkan con lavapipe):
- Nel 2D Forward+ e Mobile disegnano quasi allo stesso modo (stesso disegnatore del canvas su RenderingDevice): le foto con
  i due renderer sono uguali. Le funzioni che contano sono quelle del 3D (SSAO, SSIL, SDFGI, VoxelGI, nebbia volumetrica,
  SSR: solo Forward+) e, nel 2D, l'HDR (`use_hdr_2d`) che serve al bagliore del motore.
- Bagliore del motore nel 2D: funziona solo con `use_hdr_2d` (provato: senza HDR non fa niente). Con l'HDR il canvas si
  somma in spazio lineare: nebbia, raggi, foschie, luci e particelle additive cambiano tutte di forza (provato sulla
  galleria: macchie di nebbia arancione enormi). Nella riga 56c il mondo resta disegnato come prima e l'HDR sta in un
  passaggio dopo (vedi sotto, "Luce HDR"): così nulla cambia sotto il bianco.

Legenda: **Fatto** = cambiato ora per sfruttare Forward+; **Va bene** = controllato, non c'è niente di Forward+ che lo
migliori; **Riga N** = si fa lì (scritto nella roadmap).

## Parte 3D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Manichino del protagonista (foto del colore) | `script/figura_viva.gd` `SHADER_COLORE`, `ambiente_forward` | **Fatto**: prima "senza luci", ora luce ambiente bianca di forza 1 (stessi colori) e occlusione ambientale del motore; legata al profilo (in "bassa" no) | SSAO |
| Manichino (foto delle normali) | `figura_viva.gd` `SHADER_NORMALI` | Va bene: è un dato per le luci 2D, non un'immagine | — |
| Armi sopra al corpo | `figura_viva.gd` `_shader_colore_sopra` | Controllato: con la luce nuova restano senza prova di profondità | — |
| Fogli di nemici, oggetti, muri, arredi | `strumenti/render_sprite.gd` `SHADER_COLORE`, `ambiente_forward` | **Fatto**: stessa luce ambiente e SSAO; i fogli si rendono con Vulkan Forward+ (con opengl3 l'SSAO non c'è) | SSAO |
| Ombre e luci dirette nel 3D | manichino e fogli | Va bene: la luce la danno le luci 2D del gioco tramite le normali; una luce 3D fissa nei fogli litigherebbe con le torce | — |
| Illuminazione globale (SDFGI, VoxelGI, SSIL) | manichino e fogli | Valutata: su una figura sola senza ambiente intorno non porta niente (non c'è luce da rimbalzare) | SDFGI nello sfondo 3D (riga 56b, in "ultra") |
| Sfondi come scene 3D vere | `script/sfondo_3d.gd` (riga 56b) | **Fatto**: sala di colonne in prospettiva su gallerie sovrapposte, nebbia volumetrica accesa dalle torce lontane, telecamera legata a quella 2D (parallasse vera); di serie in "ultra", in "alta" a mano (misura del Pixel: 59 -> 45 FPS; Vincenzo 02/12: "così com'è"); gli strati 2D restano per Compatibility e per chi lo spegne | Nebbia volumetrica, SSAO, glow, SDFGI (ultra) |

## Luci e ombre 2D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Luci (torce, bracieri, occhi, magie, oggetti: circa 42 punti) | `Effetti.luce`, `script/effetti.gd` | Va bene: PointLight2D come in Mobile, identiche anche con l'HDR acceso (riga 56c: il passaggio HDR è dopo il mondo) | HDR 2D: riga 56c, fatto |
| Ombre dei muri (SDF) | `Effetti.materiale_muro` | Rifatte morbide nella riga 56 | campo di distanze del canvas (RenderingDevice) |
| Ombre dei corpi | `script/ombra.gd` | Va bene | — |
| Occlusori | `Effetti.occlusore`, `nemico.gd`, `struttura.gd` | Va bene | — |
| Penombra della stanza | `stanza.gd` CanvasModulate | Va bene: identica anche con l'HDR acceso (riga 56c) | — |
| Luce di taglio | `SpriteAnimato.luce_di_taglio` | Nemici dalla riga 12a, protagonista dalla riga 56 | — |

## Shader ed effetti 2D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Vista finale (filtri, SGSR, gamma, daltonismo, toni, carboncino) | `shader/vista.gdshader` | **Fatto** (riga 56c): con `hdr` legge il passaggio HDR e torna allo schermo con la codifica sRGB esatta (sotto il bianco identico); oltre il bianco tiene la tinta | HDR 2D |
| Grana di pellicola nel buio (con i colori del film) | `shader/vista.gdshader` (`grana_nel_buio`) | **Fatto** (63c): nello stesso passaggio della vista, nessuna lettura in più; sta con `toni` (profilo) | — |
| Aria che ondeggia sui miraggi | `shader/miraggio.gdshader`, `script/finto.gd` | **Fatto** (63c): legge il mondo del fotogramma (come l'acqua), solo con `nebbia` nel profilo | — |
| Bagliore fatto a mano | `shader/bagliore.gdshader`, `principale.gd` | Resta acceso anche con l'HDR (è l'alone arancio di sempre, da 0,5 di luminosità); il glow del motore si aggiunge solo sopra il bianco (riga 56c) | glow dell'Environment: fatto |
| Palette fissa | `shader/palette.gdshader` | Va bene: lavora nel mondo, che resta com'era anche con l'HDR (riga 56c) | — |
| Acqua | `script/acqua.gd` | Rifatta nella riga 56 (rifrazione, caustiche, creste, riflesso) | screen texture |
| Nebbia | `shader/nebbia.gdshader` | Va bene: identica anche con l'HDR acceso (riga 56c) | — |
| Foschia attorno ai fuochi | `shader/foschia.gdshader` | Nuova nella riga 56; identica anche con l'HDR acceso (riga 56c) | — |
| Strati lontani | `script/profondita.gd` | Riga 55 (mappe a gradiente, sfocatura, raggi); ripiego dello sfondo 3D | 3D vero: riga 56b, fatto |
| Contorno, ombre, luce di taglio, figura | `Effetti.materiale_contorno`, `ombra.gd`, `sprite_animato.gd`, `figura_viva.gd` `SHADER_SPRITE` | Va bene: disegno di pixel, nessuna funzione di Forward+ li migliora | — |
| Particelle | `stanza.gd`, `effetti.gd`, `bracieri.gd`, `giocatore.gd`, `nemico.gd`, `proiettile.gd`, `ospite.gd` | **Fatto** (righe 58 e 61b): tutte quelle sempre accese sono GPUParticles2D (`Effetti.su_scheda_video`: cenere, pulviscolo, scintille, raggi, pioggia, gocce, fuoco dei bracieri, bolle delle sacche, forze, gocce della lavandaia); restano sul processore solo le esplosioni brevi | GPUParticles2D |
| Raggi delle finestre | `stanza.gd` `_raggi` | Va bene: identici anche con l'HDR acceso (riga 56c) | — |

## Sfondi, menu, HUD

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Muro di fondo | `stanza.gd` `_muro_di_fondo` | Fogli rifatti con SSAO (vedi Parte 3D) | SSAO nei fogli |
| Sagome in primo piano | `stanza.gd` `_primo_piano` | Va bene | — |
| Menu, titolo, dialoghi, mappa dei sogni | `menu.gd`, `titolo.gd`, `dialogo.gd`, `mappa_sogni.gd`, `stile.gd` | Va bene: interfaccia disegnata con temi e caratteri; nella riga 58 (menu vivi) si aggiungono braci e nebbia con le particelle della scheda video | GPUParticles2D: riga 58 |
| Schermata d'avvio | `avvio.gd` | Come sopra: riga 58 | GPUParticles2D: riga 58 |
| HUD | `hud.gd` | Va bene; "HUD che respira" nella riga 58 | — |

## Luce HDR (riga 56c)

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Passaggio HDR dopo il mondo | `principale.gd` `_applica_hdr` (`luce_hdr`), `shader/luce_hdr.gdshader`, profilo `hdr` (di serie in alta e ultra dalla 0.1.127, misura del Pixel: 0,2 FPS; il caldo lo spegne), `grafica/hdr` | **Fatto**: l'immagine del mondo entra in un viewport con `use_hdr_2d` (il motore la porta in lineare); solo i pixel quasi bianchi (fuochi, magie, scintille) vanno oltre il bianco, coi canali forti spinti di più (il glow di una fiamma resta arancio); mondo 3D vuoto con una Camera3D ed Environment a sfondo "canvas" col glow (soglia 1, livelli piccoli). La vista torna allo schermo con la codifica sRGB esatta: sotto il bianco identico (provato: 0/255 su una sfumatura, 0,2-0,5/255 nelle zone, solo gli aloni dei fuochi cambiano) | HDR 2D, glow |

Fatti verificati con sonde sul motore (Godot 4.7.2, Vulkan con lavapipe), utili per chi tocca la luce:
- Disegnare tutto il mondo con `use_hdr_2d` (primo tentativo della riga 56c) cambia ogni cosa mezza trasparente o
  sommata: il canvas mescola in lineare, converte texture, modulate, CanvasModulate e uniform `source_color`, ma NON colore,
  energia e texture delle luci (che stanno in un atlante a 8 bit) né i sampler senza `source_color`. Anche con tutto
  ricalibrato le foto restavano diverse (neri alzati, fiamme meno calde): per questo il passaggio HDR sta dopo il mondo.
- Il glow dell'Environment nel 2D c'è solo col disegno 3D del motore: mondo 3D suo, una Camera3D e sfondo "canvas"
  (senza camera nessun glow; sulla finestra principale lo sfondo "canvas" senza camera cancellava il 2D).

## Prove

- `_prova_hdr` (riga 56c): profilo, impostazione, caldo, passaggio HDR solo con Forward+ e fermo da spento; con lo schermo
  vero, nello stesso fotogramma, il mondo contro il passaggio HDR riportato allo schermo con `Color.linear_to_srgb` (non con
  lo shader): sotto il bianco uguale, e qualche pixel dei fuochi oltre il bianco.
- `_prova_forward_plus`: Forward+ su computer e telefoni; manichino con luce ambiente e SSAO secondo il profilo, armi sopra;
  fogli resi con SSAO; con lo schermo vero, la foto del manichino con l'occlusione accesa è diversa da quella spenta
  (misurata sull'immagine, controllo da capo del 02/12).
- `_prova_schermo_veloce` (FSR misurato sull'immagine: più nitido del bilineare, stessa luce) e `_prova_luce_acqua`
  (acqua che si muove e riflessi accesi/spenti misurati sull'immagine), con lo schermo vero.
- Partita completa del bot con Forward+ e con Mobile: numeri qui sotto e nel commento della issue #27.

## Partita completa del bot

Sul computer la partita con Forward+ e Mobile non dice niente (senza scheda video disegna il processore, meno di un
fotogramma al secondo): i numeri veri vengono dal Pixel 8 Pro.

| | Forward+ (0.1.121, 01/12/2026 sera) | Mobile (0.1.104, 01/12/2026 mattina) |
|---|---|---|
| Durata della partita misurata | 1484 s (partita completa) | 110 s e 12 s (due partite fermate) |
| FPS medi | 46,0 (primi 110 s a freddo: 45,3) | 61,2 e 60,9 |
| Fotogramma peggiore | 140 ms (cambio di qualità per il caldo) | 48 e 41 ms |
| Fotogrammi sotto 30 / sotto 20 | 166 / 15 | 2 / 0 |
| Scatti oltre 50 ms (fuori dal velo / a velo chiuso) | 18 / 14 | 2 / 4 |
| Stato termico | 0, poi 1 da 328 s, 2 a 1400 s (qualità scesa a "media") | 0 |
| Batteria | 35% → 54%, in carica | 99-100% |
| Schermo | 120 Hz, obiettivo 60 FPS | 60 Hz, obiettivo 60 FPS |

Il confronto non è pulito: fra le due versioni ci sono 17 versioni di grafica nuova (sfondo lontano in 3D con nebbia
volumetrica, particelle sulla scheda video, mondo vivo: +15% di nodi e +28% di disegni), il telefono era in carica e lo
schermo a 120 Hz. Quindi il calo da 61 a 45 FPS non si può dare tutto a Forward+.

Decisione (Vincenzo, 01/12/2026: "Prima misuro"): lo sfondo 3D passa di serie solo in "ultra" (in "alta" resta
accendibile dal menu) e il bot, prima della partita, misura gli FPS della stessa stanza col profilo consigliato e con
ogni effetto pesante acceso o spento (`Bot.EFFETTI_DA_MISURARE`, rapporto `bot.effetti_misurati`). Con la prossima
partita sul Pixel si decide coi numeri quali effetti tenere in "alta".

Il Pixel 8 Pro è solo un banco di prova (Vincenzo, 02/12/2026): il gioco è per tutti i telefoni di ultima generazione.
Il Pixel (2023, Mali-G715) riceve "alta", quindi le sue misure decidono solo cosa resta acceso in "alta". I telefoni di
punta di oggi (Snapdragon 8 Gen 3 ed Elite, Dimensity 9300-9500, Exynos 2500-2600, Tensor G5, o Android con classe di
prestazioni 35 e oltre) ricevono "ultra", con tutto acceso: sfondo 3D, luce HDR, schermo a 90-120 Hz (0.1.126,
`Dispositivo.GPU_ULTRA` e `CLASSE_ULTRA`).

### Misura del bot sul Pixel (0.1.126, 02/12/2026)

Partita completa con la 0.1.126: qualità "alta", schermo 60 Hz, batteria 72% -> 59% fuori carica, stato termico 0 per
tutta la partita. 59,8 FPS medi (partita 60,2; avvio 55,2), 0 errori del motore, 0 controlli falliti. Uguale alla 0.1.104
col renderer Mobile (61): il calo della 0.1.121 non era Forward+.

| Caso (stessa stanza, 5 s) | FPS | Fotogramma peggiore |
|---|---|---|
| consigliato (alta) | 59,4 | 60,6 ms |
| con sfondo 3D | 44,7 | 61,9 ms |
| con HDR | 59,2 | 47,4 ms |
| senza bagliore | 59,9 | 34,7 ms |
| senza nebbia | 60,0 | 36,9 ms |
| meno particelle | 59,9 | 46,7 ms |
| senza figure dettagliate | 60,0 | 42,2 ms |

Decisione (0.1.127): HDR acceso di serie anche in "alta"; sfondo 3D di serie solo in "ultra" (in "alta" si accende a
mano). Gli altri effetti restano accesi.

