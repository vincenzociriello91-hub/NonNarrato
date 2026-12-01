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
  galleria: macchie di nebbia arancione enormi). Ricalibrato tutto insieme nella riga 56c (vedi sotto, "Luce HDR").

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
| Luci (torce, bracieri, occhi, magie, oggetti: circa 42 punti) | `Effetti.luce`, `script/effetti.gd` | **Fatto** (riga 56c): in HDR ogni luce prende la sua sfumatura (`texture_luce_hdr`, per l'energia di progetto) e il suo colore (`colore_luce_hdr`): a schermo uguale a prima nelle parti scure e medie, oltre il bianco dove prima si tagliava. Un colore cambiato dopo = `Effetti.colora_luce` | HDR 2D |
| Ombre dei muri (SDF) | `Effetti.materiale_muro` | Rifatte morbide nella riga 56 | campo di distanze del canvas (RenderingDevice) |
| Ombre dei corpi | `script/ombra.gd` | Va bene | — |
| Occlusori | `Effetti.occlusore`, `nemico.gd`, `struttura.gd` | Va bene | — |
| Penombra della stanza | `stanza.gd` CanvasModulate | **Fatto** (riga 56c): resta uguale; la conversione delle luci la conosce (`Effetti.PENOMBRA`) e la vista torna allo schermo con la curva 2,2 (con la sRGB a tratti muro × penombra usciva fino al 60% più scuro) | HDR 2D |
| Luce di taglio | `SpriteAnimato.luce_di_taglio` | Nemici dalla riga 12a, protagonista dalla riga 56 | — |

## Shader ed effetti 2D

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Vista finale (filtri, SGSR, gamma, daltonismo, toni, carboncino) | `shader/vista.gdshader` | **Fatto** (riga 56c): con `hdr` torna da lineare a schermo (curva 2,2, anche sopra 1) prima di tutto il resto | HDR 2D |
| Bagliore fatto a mano | `shader/bagliore.gdshader`, `principale.gd` | Resta il ripiego (Compatibility, Mobile, hdr spento, caldo). **Fatto** (riga 56c): con l'HDR lo fa il motore: `Principale._applica_hdr` = mondo 3D vuoto con una Camera3D, Environment con sfondo "canvas" e glow (soglia 0,5 in lineare, livelli 2-4, forza dal profilo "bagliore") | glow dell'Environment |
| Palette fissa | `shader/palette.gdshader` | **Fatto** (riga 56c): in HDR porta lo schermo a valori di schermo, quantizza come prima e rimette intero ciò che supera il bianco (il bagliore del motore lo trova ancora). La tabella è un sampler senza `source_color`: arriva coi suoi numeri | HDR 2D |
| Acqua | `script/acqua.gd` | Rifatta nella riga 56 (rifrazione, caustiche, creste, riflesso); riga 56c: in HDR i conti in valori di schermo come prima, risultato in lineare | screen texture |
| Nebbia | `shader/nebbia.gdshader`, `nebbia_hdr.gdshader` | **Fatto** (riga 56c): in HDR la risorsa prende il codice di `nebbia_hdr` (legge lo schermo e somma come prima: `shader/somma_hdr.gdshaderinc`); senza HDR il codice di sempre, senza copia dello schermo. Solo la nebbia del mondo (stanza, acqua): i menu hanno la loro | HDR 2D |
| Foschia attorno ai fuochi | `shader/foschia.gdshader`, `foschia_hdr.gdshader` | **Fatto** (riga 56c): come la nebbia; una copia del riquadro dello schermo (`Effetti.copia_schermo`) prima di alone, scintille e foschia di ogni fiamma, perché ognuno veda gli altri | HDR 2D |
| Strati lontani | `script/profondita.gd` | Riga 55 (mappe a gradiente, sfocatura, raggi); ripiego dello sfondo 3D | 3D vero: riga 56b, fatto |
| Contorno, ombre, luce di taglio, figura | `Effetti.materiale_contorno`, `ombra.gd`, `sprite_animato.gd`, `figura_viva.gd` `SHADER_SPRITE` | Va bene: disegno di pixel, nessuna funzione di Forward+ li migliora | — |
| Particelle (tutte CPUParticles2D) | `stanza.gd`, `effetti.gd`, `bracieri.gd`, `giocatore.gd`, `nemico.gd`, `proiettile.gd`, `ospite.gd` | Valutate: oggi una ventina di emettitori da circa 50 particelle, il processore le regge senza fatica e GPUParticles2D non cambierebbe niente che si veda. Diventano GPUParticles2D (le muove la scheda video) nella **riga 58**, dove il mondo vivo ne aggiunge molte (gocce, polvere, braci nei menu) | GPUParticles2D: riga 58 |
| Raggi delle finestre | `stanza.gd` `_raggi` | **Fatto** (riga 56c): usano `Effetti.materiale_luminoso` (somma come prima in HDR) | HDR 2D |

## Sfondi, menu, HUD

| Voce | Dove | Stato | Forward+ |
|---|---|---|---|
| Muro di fondo | `stanza.gd` `_muro_di_fondo` | Fogli rifatti con SSAO (vedi Parte 3D) | SSAO nei fogli |
| Sagome in primo piano | `stanza.gd` `_primo_piano` | Va bene | — |
| Menu, titolo, dialoghi, mappa dei sogni | `menu.gd`, `titolo.gd`, `dialogo.gd`, `mappa_sogni.gd`, `stile.gd` | Va bene: interfaccia disegnata con temi e caratteri; nella riga 58 (menu vivi) si aggiungono braci e nebbia con le particelle della scheda video | GPUParticles2D: riga 58 |
| Schermata d'avvio | `avvio.gd` | Come sopra: riga 58 | GPUParticles2D: riga 58 |
| HUD | `hud.gd` | Va bene; "HUD che respira" nella riga 58 | — |

## Luce HDR (riga 56c)

Fatti verificati con sonde sul motore (Godot 4.7.2, Vulkan con lavapipe):
- Con `use_hdr_2d` il canvas converte in lineare texture, modulate, CanvasModulate, uniform `source_color` e le texture
  dei viewport; NON converte colore, energia e texture delle luci, i colori scritti nello shader e i sampler senza
  `source_color`. Le texture delle luci finiscono in un atlante a 8 bit: sopra 1 si tagliano, il colore no.
- Il glow dell'Environment nel 2D c'è solo col disegno 3D del motore: mondo 3D suo, una Camera3D e sfondo "canvas"
  (senza camera nessun glow; sulla finestra principale lo sfondo "canvas" senza camera cancellava il 2D).
- Lo schermo si copia una volta per strato: chi lo legge dopo vede la copia vecchia; `BackBufferCopy` a riquadro
  rinfresca, ma il riquadro è in pixel dello schermo senza la telecamera (`Effetti.CopiaSchermo` lo riporta ogni fotogramma).

| Voce | Dove | Stato |
|---|---|---|
| Mondo in HDR | `principale.gd` `_applica_hdr`, profilo `hdr` (alta, ultra; caldo no), `grafica/hdr` | **Fatto** |
| Luminoso (fiamme, scintille, magie, raggi) | `Effetti.materiale_luminoso` | **Fatto**: ShaderMaterial uguale a prima senza HDR; in HDR somma come prima e il cuore pieno va oltre il bianco |
| Veli mezzo trasparenti (sagome, bordi, ombre disegnate) | `Effetti.materiale_piatto`, `materiale_velo`, `Rettangoli`, `shader/alfa_hdr.gdshaderinc` | **Fatto**: alfa corretta in HDR (esatta per i veli neri) |
| Ombre dei corpi | `script/ombra.gd` | **Fatto**: alfa corretta in HDR |
| Ombre dei muri e rilievo | `Effetti.materiale_muro` | **Fatto**: in HDR il rilievo e l'ombra tolgono luce in valori di schermo, come prima |
| Rilievo degli oggetti davanti (luce di serie) | sprite con normali | Resta: senza un light() proprio le parti di sbieco escono appena più chiare (nelle foto non si nota) |

## Prove

- `_prova_hdr` (riga 56c): profilo, impostazione, caldo, mondo HDR e glow solo con Forward+, luci, shader e vista che
  tornano esattamente come prima spegnendolo, conto indipendente di una luce piena sul muro.
- `_prova_forward_plus`: Forward+ su computer e telefoni; manichino con luce ambiente e SSAO secondo il profilo, armi sopra;
  fogli resi con SSAO.
- Partita completa del bot con Forward+ e con Mobile: numeri qui sotto e nel commento della issue #27.

## Partita completa del bot

Da scrivere quando le due partite (Forward+ e Mobile, Vulkan con lavapipe sul computer) sono finite.
