# Palette del Mondo 1: proposte (ROADMAP 63c punto 2, 05/12/2026)

Stato: **proposte, sceglie Vincenzo**. La palette in uso (`arte/ambiente/lut_palette.png`, da `strumenti/genera_arte.py`)
non è stata toccata. Nessuna scelta è stata fatta da Claude.

Fonte: Lospec (`lospec.com/palette-list/<nome>`, elenco colori in JSON). Sono liste di colori con l'autore indicato;
il sito non dichiara una licenza per le singole palette. Se ne usa solo l'elenco dei colori (non si copia nessuna immagine
del sito), con l'autore nei crediti.

Prova: tabella di colore (32x32x32, colore più vicino in Oklab, come la palette attuale) fatta con ciascuna lista e foto
a 2992x1344 con i tasti a schermo (cripta, galleria, torre, salone, sotterraneo, sott'acqua) in una copia di prova.

| Proposta | Autore | Colori | Com'è nel gioco |
|---|---|---|---|
| Apollo (`apollo`) | AdamCYounis | 46 | Quasi come ora, un po' più viola e spento: tiene le torce calde e il blu freddo, sagome leggibili, acqua ancora blu. La più sicura. |
| SLSO8 (`slso8`) | Luis Miguel Maldonado | 8 | Notte blu intenso con torce arancioni che esplodono: molto da «mare di notte alle 5:20». Perde le sfumature (muri più piatti, rosso dei vessilli quasi sparito) e le torce bruciano di più. La più decisa. |
| Lost Century (`lost-century`) | SurrealEmber | 16 | Grigio-marrone polveroso: sembra una foto vecchia, ma l'acqua perde il blu e tutto diventa uguale. La più debole per il mare. |

Colori:
- Apollo: 172038 253a5e 3c5e8b 4f8fba 73bed3 a4dddb 19332d 25562e 468232 75a743 a8ca58 d0da91 4d2b32 7a4841 ad7757 c09473 d7b594 e7d5b3 341c27 602c2c 884b2b be772b de9e41 e8c170 241527 411d31 752438 a53030 cf573c da863e 1e1d39 402751 7a367b a23e8c c65197 df84a5 090a14 10141f 151d28 202e37 394a50 577277 819796 a8b5b2 c7cfcc ebede9
- SLSO8: 0d2b45 203c56 544e68 8d697a d08159 ffaa5e ffd4a3 ffecd6
- Lost Century: d1b187 c77b58 ae5d40 79444a 4b3d44 ba9158 927441 4d4539 77743b b3a555 d2c9a5 8caba1 4b726e 574852 847875 ab9b8e

Come applicarla dopo la scelta: lista dei colori in `PALETTE` di `strumenti/genera_arte.py`, `python3 strumenti/genera_arte.py`
(rifà `palette.png` e `lut_palette.png`), foto di tutte le zone, prova completa. Una palette per mondo è possibile (un
secondo file di tabella scelto da `Principale` al cambio di livello): da decidere con Vincenzo quando si crea il Mondo 1.
