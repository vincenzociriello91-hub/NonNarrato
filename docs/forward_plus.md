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
  galleria: macchie di nebbia arancione enormi). Va ricalibrato tutto insieme: riga 56c.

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
| Sfondi come scene 3D vere | `script/sfondo_3d.gd` (riga 56b) | **Fatto**: sala di colonne in prospettiva su gallerie sovrapposte, nebbia volumetrica accesa dalle torce lontane, telecamera legata a quella 2D (parallasse vera); in "alta" e "ultra"; gli strati 2D restano per Compatibility e per chi lo spegne | Nebbia volumetrica, SSAO, glow, SDFGI (ultra) |

## Luci e ombre 2D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Luci (torce, bracieri, occhi, magie, oggetti: circa 42 punti) | `Effetti.luce`, `script/effetti.gd` | Va bene: PointLight2D come in Mobile; con l'HDR potranno superare il bianco | HDR 2D: riga 56c |
| Ombre dei muri (SDF) | `Effetti.materiale_muro` | Rifatte morbide nella riga 56 | campo di distanze del canvas (RenderingDevice) |
| Ombre dei corpi | `script/ombra.gd` | Va bene | — |
| Occlusori | `Effetti.occlusore`, `nemico.gd`, `struttura.gd` | Va bene | — |
| Penombra della stanza | `stanza.gd` CanvasModulate | Va bene oggi; con l'HDR da ricalibrare | riga 56c |
| Luce di taglio | `SpriteAnimato.luce_di_taglio` | Nemici dalla riga 12a, protagonista dalla riga 56 | — |

## Shader ed effetti 2D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Vista finale (filtri, SGSR, gamma, daltonismo, toni, carboncino) | `shader/vista.gdshader` | Va bene oggi; con l'HDR deve convertire da lineare a sRGB (provato, pronto) | HDR 2D: riga 56c |
| Bagliore fatto a mano | `shader/bagliore.gdshader`, `principale.gd` | Va bene oggi (funziona con tutti i renderer); diventa il ripiego di Compatibility quando arriva il bagliore del motore | glow dell'Environment: riga 56c |
| Palette fissa | `shader/palette.gdshader` | Va bene oggi; con l'HDR legge lo schermo lineare (conversione provata) | riga 56c |
| Acqua | `script/acqua.gd` | Rifatta nella riga 56 (rifrazione, caustiche, creste, riflesso) | screen texture |
| Nebbia | `shader/nebbia.gdshader` | Va bene oggi; con l'HDR da ricalibrare (è la prima che cambia) | riga 56c |
| Foschia attorno ai fuochi | `shader/foschia.gdshader` | Nuova nella riga 56 | riga 56c (con l'HDR) |
| Strati lontani | `script/profondita.gd` | Riga 55 (mappe a gradiente, sfocatura, raggi); ripiego dello sfondo 3D | 3D vero: riga 56b, fatto |
| Contorno, ombre, luce di taglio, figura | `Effetti.materiale_contorno`, `ombra.gd`, `sprite_animato.gd`, `figura_viva.gd` `SHADER_SPRITE` | Va bene: disegno di pixel, nessuna funzione di Forward+ li migliora | — |
| Particelle (tutte CPUParticles2D) | `stanza.gd`, `effetti.gd`, `bracieri.gd`, `giocatore.gd`, `nemico.gd`, `proiettile.gd`, `ospite.gd` | Valutate: oggi una ventina di emettitori da circa 50 particelle, il processore le regge senza fatica e GPUParticles2D non cambierebbe niente che si veda. Diventano GPUParticles2D (le muove la scheda video) nella **riga 58**, dove il mondo vivo ne aggiunge molte (gocce, polvere, braci nei menu) | GPUParticles2D: riga 58 |
| Raggi delle finestre | `stanza.gd` `_raggi` | Va bene oggi; con l'HDR da ricalibrare | riga 56c |

## Sfondi, menu, HUD

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Muro di fondo | `stanza.gd` `_muro_di_fondo` | Fogli rifatti con SSAO (vedi Parte 3D) | SSAO nei fogli |
| Sagome in primo piano | `stanza.gd` `_primo_piano` | Va bene | — |
| Menu, titolo, dialoghi, mappa dei sogni | `menu.gd`, `titolo.gd`, `dialogo.gd`, `mappa_sogni.gd`, `stile.gd` | Va bene: interfaccia disegnata con temi e caratteri; nella riga 58 (menu vivi) si aggiungono braci e nebbia con le particelle della scheda video | GPUParticles2D: riga 58 |
| Schermata d'avvio | `avvio.gd` | Come sopra: riga 58 | GPUParticles2D: riga 58 |
| HUD | `hud.gd` | Va bene; "HUD che respira" nella riga 58 | — |

## Prove

- `_prova_forward_plus`: Forward+ su computer e telefoni; manichino con luce ambiente e SSAO secondo il profilo, armi sopra;
  fogli resi con SSAO.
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
