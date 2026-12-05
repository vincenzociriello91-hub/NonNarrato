# Roadmap di NonNarrato

Riscritta il 29/11/2026 su richiesta di Vincenzo ("senza saltare nulla, non lasciare nulla al caso"). Raccoglie in un solo
posto tutto ciò che è ancora da fare: questo file, le issue #1-#8 (testo e commenti di chiusura), le note delle versioni
("Restano"), le decisioni scritte in `CLAUDE.md`, i rapporti del Pixel e i messaggi di Vincenzo nelle chat. I numeri delle
fasi (5.1, 11.4, 12.2...) sono gli stessi di prima: `CLAUDE.md`, le issue e le note li citano.

## Testi originali

Questa roadmap riassume. I comandi di Vincenzo sono copiati interi, con i commenti di chiusura, in `docs/comandi/`
(`issue_01.md` ... `issue_11.md`); il progetto del Mondo 1 anche in `docs/mondo1_progetto.md`. **Prima di ogni fase si
rilegge per intero il testo da cui viene, e se un dettaglio manca qui vale il testo originale.**

| Fasi | Testo originale |
|---|---|
| 5.1, 5.3, 5.4, 6.1-6.4, 7.1-7.3, 8.1-8.3 | issue #1 (parti A, B, C e le 40 idee della parte D); issue #4 per bottino, memoria per tutti, La Penitenza |
| 9.0, 9 (mondi, boss, boss segreti, NPC, finali) | issue #4; decisioni del 25/11/2026 in `CLAUDE.md` |
| 10.1, 10.2 e la guida di stile | issue #2 |
| 11.3, 11.5 (rapporti), 11.6 | issue #3 |
| 11.4 | issue #8 |
| 11.7, regola sulla Odin | issue #9 e #11 (revisioni di Gemini), issue #10 (rapporto e regola della Odin) |
| 13.1, 13.2, 11.0, regole su riferimenti e siti bloccati | issue #7 parte A (= issue #6); note delle versioni 0.1.48 e 0.1.49 |
| 12.1-12.6 | issue #7 parte B (= issue #5), `docs/mondo1_progetto.md` |

## Come si usa

- Chi lavora sul progetto (Claude Code, anche su GitHub con "@claude") legge prima `CLAUDE.md` e questo file.
- Si segue l'**ordine di lavoro** qui sotto, riga per riga: una riga = una versione (una riga lunga può diventare più
  versioni, mai saltarla). "Via per tutta la coda" (Vincenzo, 28/11/2026): niente via a ogni riga; ci si ferma solo per
  i casi scritti in `CLAUDE.md` (dominio bloccato, scelta di Vincenzo non scritta, fonti non sicure, correzione che
  toglierebbe qualcosa che funziona). Su GitHub il via è la richiesta stessa che nomina il punto.
- Prima di ogni fase: Ricerca (dieci giri quando servono fonti nuove; si parte solo se si è sicuri al 100%), modello e
  impegno col criterio "massima resa al minimo costo". Prima di progettare stanze o livelli: riferimenti da internet per
  proporzioni e composizione.
- Una riga si spunta solo quando tutto ciò che dice è fatto, coperto da prove in `test/prova.gd`, rivisto da critico
  (revisori separati, vedi `CLAUDE.md`) e controllato nel rapporto del Pixel. Ciò che resta scoperto diventa una riga
  nuova qui, mai solo una nota della versione.
- Sempre, a ogni versione: si leggono i rapporti nuovi del Pixel e ciò che mostrano entra nella fase 11.5 o in una riga
  nuova; si controllano le issue aperte, e le issue nuove entrano in questo elenco in ordine di numero, dopo aver
  controllato che il punto non ci sia già; nel commento di chiusura si scrive punto per punto "fatto", "messo in roadmap"
  o "già presente, saltato".
- Odin: dal 30/11/2026 (Vincenzo: "Non fare più prove sulla Odin", sostituisce la regola del 29/11, issue #10) Claude non
  installa l'app, non lancia il bot e non fa prove sulla Odin. Se arrivano rapporti della Odin (issue o Drive,
  `Odin2_report/NonNarrato`) si leggono come dati, ma non si chiedono e non si aspettano.
- Regola di Vincenzo (29/11/2026): le basi (tutti i sistemi e i pilastri del gioco) devono essere le più solide e complete
  possibili; ogni meccanica di un mondo diventa prima un sistema generico delle basi; nessun punto delle issue resta
  indietro; il Mondo 1 si crea per ultimo, poi i mondi successivi uno alla volta.
- Regola "una stanza perfetta, poi si cresce": prima tutto nella stanza di prova, poi il Mondo 1. Dove una cosa esiste già
  in parte (trappole, accessibilità, nemesi, calore, vibrazione) si completa e si migliora, non si rifà. Si corregge il
  difetto, non si toglie ciò che funziona.

Riferimenti: **Dead Cells** come base (modelli 3D trasformati in pixel art), **Blasphemous** per peso e cupezza,
**Hades** per reliquie e patti, **Prince of Persia** (il primo) per arrampicate e aggrappi, il **bot di Minecraft** e il
**Nemesis System** come ispirazione (mai copia) per intelligenza e memoria. Dispositivo più debole su cui deve girare bene:
**Pixel 8 Pro**; livelli in più per i dispositivi più potenti. Si possono scaricare e installare risorse CC0 e librerie,
solo con licenze compatibili con un repository pubblico.

## Ordine di lavoro

Perché quest'ordine: prima l'interfaccia e i difetti che falsano le prove e la partita completa del bot, che misura
tutto il resto; poi i pilastri tecnici su cui si appoggia ogni altra cosa (livelli e nemici come dati, livelli grandi,
creature dai modelli 3D); poi lo stile; poi, uno alla volta, tutti i sistemi del gioco provati nella stanza di prova
(suoni, ambiente, acqua e forze, combattimento in ogni stato, proiettili, eventi, arene, accessibilità, intelligenza,
crescita, effetti di stato, mid boss, segreti, sogno, testi, struttura della partita, boss, NPC, finali, riposo, rifugio,
mappa, primo avvio, rifiniture). Il Mondo 1 per ultimo, poi gli altri mondi uno alla volta (regola di Vincenzo del
29/11/2026). Ogni meccanica che il Mondo 1 usa ha la sua riga di basi: l'elenco del controllo è nel punto 15.

1. [x] 11.4 HUD e tasti a schermo (issue #8), poi commento e chiusura dell'issue #8. Fatta nella 0.1.50 (il controllo sul
   Pixel si fa col prossimo rapporto).
2. [x] 11.5 Difetti dei rapporti del Pixel e delle prove. Fatta nella 0.1.52 (da ricontrollare col prossimo rapporto del
   Pixel; i difetti nuovi dei rapporti si aggiungono alla fase 11.5 a ogni versione).
3. [x] 11.3 Partita reale completa del bot. Fatta nella 0.1.53 (dal titolo, copertura nel rapporto); ciò che non
   raggiunge è nella riga 4.
4. [x] 11.6 Ciò che la partita completa del bot non raggiunge: arrivare alla quarta ondata e finire un sogno, ripiano
   in alto, armi e mosse usate solo in alcune partite. Fatta nella 0.1.54 (resto nella fase 11.5: ripiano e morti, dai
   prossimi rapporti).
5. [x] 11.7 Revisione esterna (issue #9 e #11) e rapporti della Odin (issue #10): prova delle porte che non può fallire,
   troppi nodi per blocco e luci legate al profilo, colori delle munizioni nell'HUD; controlli sulla Odin. Fatta nella
   0.1.55, tranne i controlli sulla Odin (rapporto non ancora su Drive: si fanno appena arriva, fase 11.5).
6. [x] 13.1 Difetti minori di oggetti e arredi; armi e armature in mano (resto della 11.1). Fatta nella 0.1.56 (i
   difetti minori rimasti di armi e armature sono nella fase 10.2; quelli di arredi e composizione nella fase 10.1).
7. [x] 11.8 Bot sulla Odin: solo la partita vera, senza le prove tecniche (issue #13, decisione di Vincenzo:
   prossimo punto). Avvio con argomenti da `am start` e tasto "Fai giocare il bot: solo partita"; comando esatto in
   `CLAUDE.md`; controllo in `test/prova.gd`. Insieme, i punti dei rapporti della Odin (issue #12 e #14, fase 11.5).
   Fatta nella 0.1.57 (provata sul computer; sulla Odin da provare quando è accesa: `--es nonnarrato_bot partita`).
8. [x] 14.1 Livelli come dati: formato di livello e costruttore, stanze fatte a mano messe insieme a caso a ogni sogno,
   telecamera per stanza. Via di mezzo decisa da Vincenzo il 29/11/2026: stanze del tema di ogni livello mescolate solo
   dentro quel livello, lungo una traccia con le parti fisse (ingresso, frammenti, mid boss, boss, storia).
   Fatta nella 0.1.58: formato e costruttore, livello d'esempio della cripta, telecamera per stanza, bot e prove sui
   livelli costruiti. Restano per le righe dopo: caricamento a pezzi (riga 9), meccanismi, acqua e pareti nei dati delle
   stanze (righe 16-22), la partita vera su un livello costruito (riga 36, struttura della partita).
9. [x] 14.2 Livelli grandi senza scatti: caricamento a pezzi, oggetti riusati, limiti legati al profilo del telefono.
   Fatta nella 0.1.60 (stanze costruite quando ci si avvicina, lontane spente, `stanze_vicine` nel profilo, FPS per stanza
   nel rapporto). Il riuso di proiettili ed effetti (pool) resta da misurare sui telefoni: si fa solo se i rapporti mostrano
   scatti quando nascono (fase 11.5).
10. [x] 15.5 Nemici come dati con comportamenti da comporre; segnale proprio per ogni attacco anche dei nemici normali.
   Con l'issue #16 (decisione di Vincenzo: moveset vero dei nemici umanoidi, a gradi e a tappe) la riga si fa in cinque
   tappe, una versione ciascuna, un tipo di nemico per volta: 10a Sepolto (schivata, parata, colpi a una mano, scheda dei
   nemici come dati), 10b bestione (ascia e scudo, carica di spalla), 10c mago, 10d arciere (salto indietro tirando),
   10e saltatore. Le mosse si sbloccano crescendo (veterani, ondate, capacità delle nemesi), con un tetto per tipo; dopo
   ogni tappa partita completa del bot, 60 FPS con tanti nemici, bot che impara a battere chi schiva e para, foto delle
   mosse nuove, equilibrio controllato sulle morti del bot.
   10a fatta nella 0.1.61: scheda `dati/mosse_nemici.json` e `MosseNemici`; Sepolto con schivata e parata animate,
   fendente, rotolata e stoccata (firma) che si sbloccano crescendo, tetto 2, scelta delle mosse riuscite; bot che
   risponde a parate e rotolate.
   10b fatta nella 0.1.62: Boia con colpo d'ascia rifatto, carica di spalla annunciata, colpo di scudo, mazzata firma
   con onda a terra; bot che salta l'onda.
   10c fatta nella 0.1.63: Eremita (mago) con passo d'ombra (sparisce e riappare lontano), sfera che insegue (si spezza
   con un colpo) e colonna di luce firma col sigillo a terra; bot che esce dal sigillo, aspetta chi sparisce e gli tira
   da lontano.
   10d fatta nella 0.1.64: Balestriere (arciere) con salto indietro tirando (balza via e tira in volo), chiodi a terra
   (zona che punge, per il bot una trappola) e tiro mirato firma col filo di mira che si ferma e lampeggia; bot che salta
   o rotola quando il filo si ferma su di lui.
   10e fatta nella 0.1.65: Ghoul (saltatore) con artigliata (due artigli, il secondo con un passo avanti), tana (scava, la
   terra si muove sotto il pavimento verso chi gioca, trema ed esce mordendo) e frenesia firma (ululato con gli occhi
   accesi, poi tre balzi di fila); bot che resta in movimento mentre la terra lo segue e si sposta quando trema.
   Riga 10 completa.
   Issue #17 e #18 (rapporti del bot sulla Odin, 0.1.64 e 0.1.65, solo partita): morti del bot quasi raddoppiate (10-11
   contro 6), due terzi dei colpi durante gli enigmi e da nemici che il bot non sta combattendo, Ghoul forte, pipistrello
   ignorato durante gli enigmi, 5 mosse nuove mai viste in 25 minuti, colpi dei chiodi contati come trappole. È il punto
   "equilibrio controllato sulle morti del bot" della riga 10 rimasto indietro: si corregge nella 0.1.67, subito dopo la
   11a e prima della 11b.
   Fatto nella 0.1.67: nella partita il bot affronta chi gli viene incontro anche durante gli enigmi (ma non insegue i
   tiratori irraggiungibili: fa peggio), spezza la sfera che insegue; sfera che insegue più lenta, meno virata e con
   un'attesa fra una e l'altra, scelta meno spesso; stoccata meno frequente; chiodi anche dalla balconata; firme di mago
   e arciere scelte quando c'è l'occasione; colpi dei chiodi distinti nel rapporto (`modo` "chiodi"); mosse sbloccate e
   usate nel rapporto (`bot.partita.mosse_nemici`). Partita del bot di 25 minuti: memoria pulita 4 morti e 98 colpi
   (0.1.66: 9 e 119; 0.1.54: 6 e 74), memoria cresciuta 7 morti e 118 colpi (prima delle correzioni 18-20). Tana e
   frenesia del Ghoul restano rare (richiedono distanze precise e si sbloccano tardi): normale, non un difetto.
   Issue #19 (Vincenzo, 30/11/2026: gioco difficile e punitivo come i Souls, corregge #17 e #18): la dose della 0.1.67
   (sfera che insegue più lenta e più rara, stoccata più rara) è tolta; le morti del bot sono la misura della difficoltà.
   Fatto nella 0.1.69: tolta la dose; ogni mossa dei nemici parte da sola nel gioco vero (prova `_prova_mosse_in_partita`:
   14 mosse su 14). Trovati e corretti così: mago e Balestriere svegliati dal sonno che inseguivano a piedi senza tirare,
   mosse mai provate che non venivano mai scelte (ora curiosità e parità a caso), rotolata del Sepolto e tana del Ghoul
   quasi impossibili, finestra stretta della stoccata, errore di un dardo in volo dopo la morte del Balestriere. Il bot si
   guarda intorno prima degli enigmi (nemici svegli vicini, tiratori che lo vedono), si ritira se sono più d'uno con poca
   vita e va a prendere i tiratori raggiungibili. Partita del bot con memoria pulita: 10 morti e 130 colpi (il mago ora
   tira davvero: 44 colpi delle sue sfere).
11. [x] 15.6 Creature non umane e figure grandi o a più pezzi dai modelli 3D.
   A tappe (scelta di Claude, che Vincenzo può cambiare): 11a acquatici e granchio, 11b tentacoli e figure a più pezzi
   (kraken, idra), 11c giganti e arpia. Ricerca del 30/11/2026 (10 giri, fonti CC0 con licenza letta e ossa che si
   muovono): pesci Quaternius (Cute Fish, Animated Fish), granchio Vuena, tentacolo del Pirate Kit Quaternius, serpente
   OpenGameArt (per l'idra), Giant Mutant OpenGameArt e Mako del Pirate Kit (giganti), Ultimate Monsters Quaternius
   (corpi alati); medusa e arpia CC0 non esistono: medusa fatta a forme, arpia da comporre (corpo umano più ali).
   La 11c si fa in due versioni (scelta di Claude, che Vincenzo può cambiare): 11c gigante, 11d arpia. Il Giant Mutant
   di OpenGameArt è scartato (scheletro e animazioni di Mixamo): il gigante si fa col manichino Quaternius.
   11c fatta nella 0.1.70: gigante fatto col manichino (alto il doppio, vita 14), pugno caricato dietro la spalla con
   contorno cremisi pulsante come segnale, schianto a due mani con l'onda a terra (si salta o si sale sulle piattaforme),
   passi pesanti; stanza `sala_gigante` nel livello di prova. Revisione: un Opus (7 gravi) e un Sonnet (9 gravi, metà
   dovuti al ritaglio delle foto). Restano minori: le particelle a quadretti di tutti gli effetti e la leggibilità al buio
   dei nemici (riga 12).
   11d fatta nella 0.1.71: arpia dai pezzi pronti (uccello Mesh2Motion con le sue animazioni e testa Quaternius), stanza
   `nido_arpia` nel livello di prova; dorme appollaiata, grida con gli occhi cremisi prima della picchiata (linea fissata,
   poi risale piano e scoperta), artigli da vicino, piume e doppia picchiata quando cresce.
   11a fatta nella 0.1.66: granchio gigante (cammina di lato, chele), pesce abissale con la lanterna (vede chi nuota, la
   lanterna lampeggia, poi scatta e morde) e medusa fatta a forme (pulsa, va alla deriva, punge) nella vasca del
   sotterraneo; sopra il velo dell'acqua come chi nuota; il pesce morto sale a galla. Strada provata: FBX con più
   animazioni (tracce NLA in `converti_modelli.py`), glb con le sue clip, forme semplici con pose. Il bot non li prende
   come bersagli (sott'acqua non si combatte ancora, riga 18) e aspetta prima di tuffarsi se il pesce sta per scattare
   o la medusa è vicino a una riva.
   11b fatta nella 0.1.68: figure a più pezzi come sistema generico (`Nemico.CAPI` crea i pezzi `RADICATI` da
   `PEZZI_FIGURA` e muore con loro): kraken nascosto con tre tentacoli dal pavimento (stanza "voragine") e idra a tre
   teste con ricrescita (stanza "tana_idra") nel livello di prova; tentacolo del Pirate Kit Quaternius (CC0), testa
   dell'idra fatta di forme attaccate all'ultimo osso del collo (`render_sprite.gd`, "osso" nei pezzi).
11b. [x] Ripasso delle animazioni (scelta di Claude dopo la regola di Vincenzo del 30/11/2026 "prima cercare, poi fare
   a mano"), subito dopo la 11d: per ogni mossa di nemici e protagonista fatta a mano si confronta con l'animazione
   Mesh2Motion simile (foto affiancate) e si tiene la migliore; i tempi di gioco non cambiano (il colpo fa male nello
   stesso istante). Si tengono le pose che non hanno un equivalente (tana, passo d'ombra, chiodi...).
   Issue #21 (Vincenzo, 30/11/2026): per ogni mossa si tiene la migliore fra quella fatta a mano e quella Mesh2Motion, oppure
   si migliora quella che c'è; le pose senza equivalente restano fatte a mano e si possono migliorare. Vale da ora per ogni
   animazione nuova di protagonista, nemici, creature e boss.
   11b fatta nella 0.1.72: confronto con foto affiancate di 30 pose fatte a mano con le clip Mesh2Motion simili. Prese da
   Mesh2Motion (più naturali): colpo, fendente, rotolata e schivata del Sepolto, pugno del gigante (gancio), artigli del
   ghoul, arrampicata e appeso del protagonista. Restano fatte a mano (le pronte rendevano peggio): stoccata e parata del
   Sepolto, tutte le mosse del Boia (le pronte sono a due mani e alzano lo scudo sulla faccia), schianto del gigante, balzo,
   uscita da terra e ululato del ghoul, mosse del mago e del balestriere, issata (la pronta sposta da sola il corpo).
12. [x] 10.1 Atmosfera della stanza di prova; sfondi su più strati, nebbia e polvere (resto del punto 4).
   A tappe (scelta di Claude, che Vincenzo può cambiare): 12a nemici leggibili al buio (luce di taglio), 12b atmosfera
   (tinta d'accento per zona, cenere e corvi, acqua, colori più spenti, strati di fondo), 12c resti minori.
   12a fatta nella 0.1.72: luce di taglio sui nemici (filo freddo senza luci sui bordi alti della sagoma e sulle lame).
   12b fatta nella 0.1.73: tinta d'accento per zona nella nebbia e nel pulviscolo (dalla telecamera), cenere, corvi posati
   che volano via (uccello Mesh2Motion piccolo e scuro), acqua con luce fredda sotto il pelo e schiuma, colori del film più
   spenti. Revisione: due Opus (5 gravi, 14 minori). Restano minori: verde del sotterraneo poco visibile, pendolo che da
   lontano sembra una ruota, messaggio della nemesi lungo sopra la scena, mantello viola del protagonista come secondo
   accento sott'acqua, strati di fondo in più (oggi solo l'abisso dietro i varchi: si rifà nel Mondo 1).
   12c fatta nella 0.1.74: tasti a schermo trasparenti anche sopra casse, barili e grate; libri in toni caldi e spenti;
   legno meno arancio; base delle statue squadrata e chiara; fiammelle della tavoletta più sbiadite; crepe del muro non più
   identiche. Restano per il Mondo 1 (composizione da rifare): griglia calda sui conci vicino alle torce, sarcofago e
   ripiano dell'ingresso dei livelli, masse di mattoni piatte; l'alone rosso squadrato non si è trovato nelle foto.
   Dalla revisione della 0.1.61: nel buio della cripta i nemici diventano sagome quasi nere e le lame sottili si perdono
   sul muro (luce di taglio o filo chiaro sulle armi, luminosità dei nemici rispetto al protagonista).
13. [x] 10.2 Figure: posa in ginocchio, nemici che si dissolvono in cenere, luce di taglio.
   Fatta nella 0.1.75: tutti i nemici morendo si scuriscono e si sfaldano in cenere; dopo la rinascita il Non Narrato è in
   ginocchio (clip Mesh2Motion "Kneeling Tired"), si alza da solo o al primo comando (il controllo non si perde mai); la
   luce di taglio dei nemici è dalla 0.1.72. Restano: posa in ginocchio anche nella schermata iniziale e al riposo (righe 41
   e 44, quando ci saranno), luce di taglio sul protagonista (la sua figura è una foto in tempo reale da un viewport:
   copiarla come per i nemici rischia l'errore Vulkan "invalid ID"; da fare nel suo shader) e i difetti minori di armi e
   armature della fase 10.2.
14. [x] 5.1 Suoni veri e musica che segue le azioni (anche per livello e per fase dei boss).
   Fatta nella 0.1.76: 19 suoni sostituiti con quelli veri di tre pacchetti Kenney (CC0, licenza letta nei file, scaricati
   davvero): colpi, parate, passi, atterraggi, legno, pietra, porte, forzieri, leve, interfaccia, con 1-5 varianti scelte a
   caso (`Suoni._flusso`, AudioStreamRandomizer); quasi morti il cuore batte e la musica si fa lontana; un tamburo grave
   quando cade un nemico; la musica come dati (`dati/musica.json`: strati e tono per zona, pericolo). Restano: brani nuovi
   nello stile della guida (bordoni, cori, campane) e il silenzio prima dei momenti forti, con i boss (righe 32 e 37) e i
   livelli dei mondi, che aggiungono le loro voci a `dati/musica.json`.
15. [x] 5.3 Ambiente come arma.
   Fatta nella 0.1.77: un nemico colpito da te da meno di 1,2 s che finisce sugli spuntoni o sotto il pendolo (3 di danno),
   in acqua (3) o giù da una piattaforma per più di 110 px (2) prende un critico, con lampo e colpo pesante; un fendente o
   un tiro sulla fiamma spegne una torcia (fumo), che si riaccende da sola dopo 25 s; lontano dalle torce accese i nemici
   ti vedono a due terzi della distanza. Le lastre che crollano già ferivano i nemici; il bot non usa ancora apposta
   l'ambiente (da fare con la riga 27, il protagonista impara).
16. [x] 15.1 Acqua che sale e scende in tutto il livello, con avvisi, sacche d'aria e passaggi che si aprono e chiudono.
   Fatta nella 0.1.78: sistema generico `Marea` (dati in una stanza del livello, chiave "marea"): fasi bassa, avviso
   (risacca che si sente, superficie che trema, segno sulla parete che lampeggia), sale, alta, scende; sotto il pavimento
   l'acqua resta nel pozzo, sopra allaga la stanza; con "danno" è un pericolo che sale e ferisce (fuoco rosso); grate aperte
   solo con l'acqua bassa; sacche d'aria (chiave "sacche") dove si riprende fiato anche sott'acqua. Stanza "cisterna" nel
   livello di prova. Resta: il navigatore del bot che aspetta l'acqua bassa per scendere nel pozzo (oggi passa sul ponte e
   lascia stare il forziere dietro la grata), con la riga 27.
17. [x] 15.2 Forze esterne su chi gioca (trazione, corrente, gorgo, reti) e tasto "àncora".
   Fatta nella 0.1.79: forze come dati nella stanza del livello (chiave "forze": corrente, trazione, gorgo, rete) e
   `Stanza.forze_extra` per gli eventi; `Stanza.forza_su(punto, in_acqua)`; ogni forza si vede (polvere, bolle, la rete
   di corda tesa fra due pali). Tasto "àncora" (F, levetta sinistra premuta, tasto a schermo che compare solo dentro una
   forza): tenuto premuto la forza quasi non sposta e la stamina cala e non torna. Nella cisterna una corrente sopra il
   pozzo e una rete sulla riva est. Resta: il bot che usa l'àncora (con la riga 27, quando impara dalle stanze nuove).
18. [x] 15.4 Combattere sott'acqua e aggrappati alle pareti.
   Con l'issue #16 (punto 1, trovato al controllo di fine riga 10): anche i nemici umani si arrampicano sulle pareti, si
   aggrappano ai bordi e nuotano, con le mosse adatte (combattere da aggrappati, inseguire in acqua), come sistema generico
   delle basi che il Mondo 1 userà; il bot impara ad affrontarli lì.
   A tappe (scelta di Claude, che Vincenzo può cambiare): 18a chi gioca, 18b i nemici.
   18a fatta nella 0.1.80: colpo nuotando (affondo disteso, l'acqua frena) e colpo aggrappati alla parete (la lama scende
   di lato e sotto i piedi, verso fuori; costa stamina), senza lasciare lo stato; pose fatte a mano (Colpo_Nuoto,
   Colpo_Parete: fra le clip pronte libere non c'è nessun colpo nuotando o appesi); il bot li usa contro chi arriva
   accanto in acqua o sulla parete. I tiri nuotando e aggrappati vengono con la riga 19 (proiettili).
   18b fatta nella 0.1.80: sistema generico `Nemico.NUOTANO`/`SCALANO` (oggi Sepolto e ghoul; bestione, gigante e
   tiratori no): in acqua inseguono chi nuota anche sotto, colpiscono da vicino e, se chi gioca esce, tornano a galla ed
   escono sulla riva; se chi gioca è in alto vanno alla parete scalabile più vicina, ci saltano, salgono e colpiscono
   dalla parete (verso fuori fino alla parete di fronte, o chi sta subito sopra); in cima si issano con un balzo;
   colpiti cadono. Fogli con "nuota" (Swim_Fwd), "arrampica" (Climb Wall di Mesh2Motion) e "colpo_parete".
   Il bot li colpisce con `_colpo_se_vicino` mentre nuota o scala. Resta: aggrapparsi ai bordi in salto (oggi solo pareti
   scalabili) con il navigatore dei nemici, riga 25 (nemici in gruppo).
19. [x] 15.7 Proiettili con comportamenti diversi e armi da lancio che tornano in mano.
   Fatta nella 0.1.81: comportamenti generici di `Proiettile` che si sommano a ogni tipo: `rimbalzi` (sui muri),
   `ritorna` (come un boomerang: dritto, poi torna da chi l'ha lanciato attraversando i nemici, uno per tratto),
   `piccolo` (passa fra le sbarre delle grate); i lenti sono già una velocità per dato (sfera che insegue del mago).
   Arma nuova di chi gioca: l'ascia da lancio (torna in mano, niente munizioni: si tira di nuovo quando torna; modello
   ascia.glb già nel progetto). I dardi rimbalzano una volta e passano fra le sbarre. Nuotando e aggrappati si tira
   senza lasciare lo stato (niente carica; aggrappati verso fuori).
20. [x] 15.8 Eventi di livello: terremoti e crolli, luce a tempo, piattaforme che beccheggiano.
   Fatta nella 0.1.82: sistema generico `Evento` (dati nella stanza del livello, chiave "eventi"): terremoto (rimbombo,
   la terra trema, polvere dal soffitto e ombre a terra dove cadranno i sassi, poi i sassi cadono e feriscono come una
   trappola, chi gioca e i nemici; bot e nemici lo trattano come una trappola), faro (fascio di luce che passa avanti e
   indietro e conta come luce per la vista dei nemici: `Stanza.illuminato`), beccheggio (una piattaforma della stanza
   appesa a due corde: scricchiola e trema, poi ondeggia e si inclina portando chi ci sta sopra). Nel livello di prova:
   terremoto nel corridoio basso, faro nella sala delle colonne, ponte che beccheggia nella fossa. Il soffitto che crolla
   e resta come ostacolo viene con la riga 36 (struttura della partita: passaggi che cambiano).
21. [x] 15.9 Riflessi nell'acqua; piattaforme, muri e figure finte, e l'oggetto che li rivela.
   Fatta nella 0.1.83: l'acqua riflette ciò che sta sopra il pelo (schermo specchiato e mosso dalle onde, nello shader di
   `Acqua`; impostazione "Riflessi nell'acqua", spenta in "bassa" e col caldo). Sistema generico `Finto`: piattaforma
   che non regge, muro che si attraversa, figura che svanisce avvicinandosi; si disegnano sopra l'acqua, quindi non hanno
   riflesso. `Veggente` (pietra su un piedistallo: Afferra = "Guarda") li rivela per 6 secondi e si ricarica in 14;
   `Stanza.rivela_finti(secondi)` servirà al Sasso di Morgana. Nel livello di prova la stanza "sala_inganni".
22. [x] 15.10 Arene che si chiudono e stanze a ondate.
   Fatta nella 0.1.84: sistema generico `Arena` (dati: dove si entra, porte, ondate, parete che avanza, custode): entrando
   le grate di ferro salgono dal pavimento e chiudono le uscite; le ondate arrivano una dopo l'altra (annunciate, la
   successiva quando cade l'ultimo della precedente); la camera si stringe (una parete avanza mentre si combatte, non
   schiaccia); con "custode" le porte le tiene chiuse il primo nemico; vinta l'ultima ondata le porte si riaprono.
   Stanza "arena_cripta" (tipo "arena") pronta nel livello di prova: entra in una traccia con uno slot "arena"
   (le tracce dei mondi, riga 36).
23. [x] 5.4 Rifiniture: accessibilità completa con modalità che aiuta, adattamento a calore e batteria.
   Fatta nella 0.1.85: "Modalità che aiuta" (una sola voce in Accessibilità, come in Hades): danni ricevuti ridotti
   del 20%, +2% a ogni morte con la modalità accesa, al massimo 80% (`Memoria.morti_con_aiuto`, mai azzerato); si somma
   alle voci di prima (danni, velocità, mira, stamina e respiro infiniti, daltonismo, didascalie, contorni, lampi,
   scosse, testi). Batteria: sotto il 15% senza caricatore il gioco risparmia come col risparmio energetico (un livello
   in meno e 30 FPS, solo con le scelte automatiche); la modalità gioco "prestazioni" vince; il caldo lo faceva già.
24. [x] 6.1 Quaderno di regole per ogni personaggio.
   Fatta nella 0.1.86: `Memoria.quaderni` (mai cancellati, nel salvataggio della memoria): per ogni personaggio (tipo di
   nemico, ogni nemesi, il protagonista; poi boss, Sogno, Dormiente, NPC con le stesse funzioni) le regole "in questa
   situazione questa scelta riesce N su M", scritte dopo ogni esito (la situazione è l'abitudine principale di chi
   gioca) e rilette quando si sceglie una mossa (`MosseNemici.riuscita/preferita` con chi: con almeno 3 prove vale la
   regola della situazione, altrimenti i conti di sempre), e la storia con chi gioca (chi ha ucciso chi, con che arma).
   Nel rapporto: quanti quaderni e quante regole valide. Il bestiario le mostrerà in parole (riga 43).
25. [x] 6.2 Nemici che si comportano da gruppo.
   Fatta nella 0.1.87: il Balestriere si mette dietro a chi blocca (un compagno da mischia fra sé e chi gioca); il mago
   cura un compagno ferito vicino (bastone alzato e luce viola: il segnale; colpendolo lo si interrompe); paura: un
   debole ferito (Sepolto, ghoul, Balestriere, mago a 1 di vita) scappa se è solo, o a volte anche coi compagni, poi
   torna chiamando chi trova più lontano del solito (rinforzi); rivalità: chi è stato lasciato solo da un compagno che
   scappa non risponde più ai suoi richiami. Le nemesi non scappano. Gli osservatori che vanno a riferire in un'altra
   stanza vengono con la riga 36 (più stanze collegate).
26. [x] 6.3 Nemesi più profonde.
   Fatta nella 0.1.88: preda che diventa predatore (tre vittorie su chi gioca = capobanda: più grande, più scuro, +4 di
   vita e +1 ai colpi da mischia); ferite che restano (la nemesi battuta torna con la ferita del colpo che l'ha battuta:
   occhio per un tiro, braccio per la mischia, ustione per la magia; cicatrice visibile; la parte ferita la protegge,
   per esempio para il 30% dei tiri, e si usa meno: meno vista, meno corsa); leggende di chi gioca (0-3: tanti nemici
   battuti, due nemesi a riposo, trenta esecuzioni): i deboli, vedendoti, a volte scappano. La vendetta su misura
   c'era già (para l'arma con cui l'hai battuta); "evita il fuoco se l'hai bruciato" viene coi tipi di danno (riga 31).
27. [x] 6.4 Il protagonista impara.
   Fatta nella 0.1.89: maestria per tipo di nemico (`Memoria.battuti_per_tipo`, mai azzerata; livelli a 10, 30, 80
   battuti): contro chi conosci ogni tanto un punto di danno in più (15% per livello, accumulato) e un lampo chiaro
   sulla sua testa appena comincia l'attacco (lo leggi prima). Nel menu, scheda Gioco, "Cosa i nemici sanno di te": le
   tue abitudini che hanno capito, a parole e senza numeri.
28. [x] 7.1 Essenza e livelli, fantasma del Non Narrato, fantasmi delle partite passate.
   Fatta nella 0.1.90: `Crescita` (file a parte, mai azzerato): l'essenza lasciata dai nemici (di più dai forti e dalle
   nemesi) fa salire di livello; ogni livello un punto da assegnare nel menu (Gioco, "Crescita") a vita, forza,
   agilità, resistenza, mente, con effetti piccoli. Morendo restano livelli e statistiche; l'essenza non ancora
   diventata livello resta dove si è morti (sagoma pallida che brilla): Afferra la riprende, giù + Afferra libera il
   fantasma del Non Narrato, che si tiene da parte e si chiama col tasto Fantasma (G): combatte accanto a chi gioca per
   un tempo e con una forza in proporzione all'essenza, con lo stile di chi gioca, poi si sfalda. Dove si è morti le
   volte prima restano sagome pallide che si sfaldano avvicinandosi (fantasmi delle partite passate). Per ora nella
   stanza di prova; nei livelli con la riga 36. Spendere l'essenza in un posto (altari, rifugio) viene con le righe 30 e 42.
29. [x] 7.2 Albero delle abilità, armi che si evolvono.
   Fatta nella 0.1.92: quattro rami (guerriero, cacciatore, mistico, acrobata) di tre abilità ciascuno, in fila dentro
   il ramo e mescolabili fra i rami; ogni abilità costa un punto di livello (menu, Gioco, "Abilità"). Effetti: portata,
   furia, spaccascudi; faretra, mira ferma, tiro doppio; riserva di magia, esplosione larga, sfera veloce; rotolata lunga,
   scatto rapido, contrattacco. Le armi si evolvono con l'uso (attacchi per famiglia, solo di chi gioca: col bot e nelle
   prove no): a 120 un colpo finale in fondo alla combinazione, a 400 il colpo caricato si carica prima. Altre mosse
   per arma (una per famiglia) vengono con le armi trovate nel sogno (riga 30).
30. [x] 7.3 Oggetti, come si ottengono armi e armature, armature con effetti, magie, reliquie, altari; bottino per grado;
    equilibrio della crescita.
   A tappe (scelta di Claude): 30a fatta nella 0.1.92: all'inizio si hanno solo i vestiti e la spada del viandante; i
   forzieri (sempre quello d'oro, gli altri il 30%) danno un'arma, un'armatura o un elmo nuovo che resta sbloccato per
   sempre (con la riga 42 si dovranno portare al rifugio); la pagina "aspetto" mostra solo ciò che è trovato (col bot
   tutto), con gli effetti nel nome. Armature ed elmi con effetti (danni presi in meno, velocità, costo della magia,
   stamina, respiro: chi pesa rallenta). Reliquie (una per sogno, dal forziere d'oro): dente di lupo, piuma di corvo,
   cuore di cenere, occhio chiuso, moneta del sogno, sale del lume. Altari del patto (uno nella cappella del livello di
   prova): un cuore in meno e +1 da vicino fino al sogno nuovo. 30b fatta nella 0.1.104: le magie crescono con
   l'uso (dopo 60 costano meno, dopo 200 esplodono più larghe); i nemici forti lasciano materiali (ossa e cenere, restano)
   che migliorano l'arma in mano (menu, Crescita: tre livelli, +10% di danno ciascuno, 5/10/20 materiali); i boss ne
   lasciano secondo il grado (mid 5, boss 10, segreto 15) oltre alla loro ricompensa (riga 37). Equilibrio: i costi
   stanno in `Crescita` (COSTO_MIGLIORIA, EVOLUZIONE, EVOLUZIONE_MAGIA, MATERIALI_BOSS) per regolarli col Mondo 1.
31. [x] 15.3 Effetti di stato su chi gioca, tipi di danno e resistenze, rinascita una volta per partita.
   Fatta nella 0.1.93: `Giocatore.applica_stato(nome, secondi, dati)`: rallentato (×0,6), confuso (sinistra e destra
   scambiate), trascinato (una spinta come le correnti), fermo (non si muove né agisce); segno colorato sulla testa e
   didascalia. La medusa rallenta. Tipi di danno (taglio, schiacciamento, fuoco, annegamento) con le resistenze
   dell'equipaggiamento (cappello e mantello dell'eremita contro il fuoco, mantello del barbaro contro lo schiacciamento
   delle mazzate, sudario dei sepolti contro l'annegamento). Rinascita una volta per sogno con la reliquia del
   Giuramento (l'aggancio è nella morte, `_rinasci_se_puoi`). Il fuoco dei nemici e chi lo evita (nemesi bruciate)
   vengono con le armi di fuoco (riga 30b).
32. [x] 8.1 Mid boss La Penitenza.
   Fatta nella 0.1.93: dopo la quarta ondata della stanza di prova arriva La Penitenza (cavaliere col manichino: elmo,
   spadone, mantello), al centro della cripta; barra della vita in basso al centro col nome. Mosse: colpo, stoccata e
   mazzata (con l'onda), più lenta e più forte dei nemici normali; a metà vita il giuramento (si inginocchia e si cura un
   punto ogni 0,6 s: colpendola si interrompe e resta scoperta), poi la seconda fase (più veloce). Battuta, il sogno si
   quieta. Il "riflesso del Non Narrato" (mosse copiate da chi gioca) e i premi del mid boss vengono col sistema dei
   boss (riga 37) e il bottino per grado (30b).
33. [x] 8.2 Segreti: frammento di sigillo d'esempio, mappa dei segreti, stanze sfida.
   Fatta nella 0.1.94: `Segreto` (lapide con l'indizio inciso, frammento di sigillo, porta del sigillo). Nella stanza di
   prova il frammento sta nella stanzetta dietro il muro crepato, l'indizio è inciso sul muro della cripta e la porta
   del sigillo, nella galleria, si accende quando il frammento è preso (resta per sempre: `Crescita.sigilli`; oltre la
   porta il boss segreto della riga 38). Mappa dei segreti nel menu (Gioco): si disegna dove si passa e segna con un
   punto di domanda i muri crepati vicino alle parti viste. Stanze sfida: arene su richiesta (si comincia leggendo la
   lapide) con una regola: a tempo, senza danni, solo con l'arco; vinta dà un forziere d'oro, persa riapre le porte.
   Stanza "sala_sfida" (a tempo) nel livello di prova.
34. [x] 8.3 Il sogno: statistiche, diario, meteo, il Dormiente che si agita, bot spettatore.
   Fatta nella 0.1.95: `Sogno` (durata, nemici caduti, meteo, agitazione). Morendo, sul velo nero le statistiche del
   sogno (quanto è durato, quanti nemici, chi ti ha preso, cosa hanno capito i nemici). Diario del Non Narrato nel menu
   (Gioco), scritto da solo (morti, mid boss, sigilli). Meteo per sogno: sereno, nebbia più fitta, pioggia, sangue
   (pioggia rossa e luce che si arrossa), silenzio (la musica tace); nelle prove e col bot sempre sereno. Il Dormiente
   si agita ogni 4 minuti di sogno: il mondo trema, poi arrivano nemici strani (pallidi, più duri). Bot spettatore
   (menu: "Guarda il bot"): la partita del bot a velocità doppia con le sue scelte scritte in alto.
35. [x] 9.0 Testi e dialoghi scritti, introduzione del Non Narrato e del Dormiente.
   Fatta nella 0.1.96: `Dialogo` (riquadro in basso nello stile dell'HUD, nome di chi parla, testo che scorre, un
   tocco finisce la riga e il secondo passa alla prossima, gioco fermo mentre si legge; velocità del testo nel menu).
   Niente voci: ogni battuta ha un verso (mormorio, pietra sfregata). Testi in `dati/testi.json`, scritti da zero:
   introduzione a pagine sul nero al primo sogno (le leggende come ninna nanna del Dormiente, il Non Narrato che
   rinasce) e prime parole della Voce sotto la pietra. Le lapidi con un indizio si leggono nel riquadro.
36. [x] 9.1 Struttura della partita: livelli in fila, uscite, passaggio fra livelli e mondi, salvataggi che passano da una
    versione all'altra.
   Fatta nella 0.1.97: `Percorso` (`dati/percorso.json`): mondi fatti di livelli in fila, il primo è la stanza di prova,
   il secondo il livello costruito "Le gallerie sepolte"; dopo l'ultimo il sogno ricomincia. `Uscita`: varco di luce
   (Afferra, "Prosegui"), nella stanza di prova si apre a sogno quieto, nei livelli sta sull'uscita dell'ultima stanza.
   Passaggio dietro il velo col nome del mondo e del livello; vita, energia, munizioni e arma passano con chi gioca, la
   memoria dei nemici segue. Salvataggio a metà mondo (si riprende dal livello raggiunto, stesso seme). Salvataggi
   delle versioni vecchie convertiti (`Partita.converti`) invece che scartati. Morendo si ricomincia dal primo livello.
   Il mid boss alla fine di ogni livello e il boss del mondo come porte vengono con la riga 37.
37. [x] 9.2 Sistema dei boss: mid boss e boss a fasi, sigilli, boss preparati, alleanze, virtù → vizio, ricompense.
   Fatta nella 0.1.98: `Boss` (`dati/boss.json`): ogni boss è una voce (nome, grado mid o boss, virtù e vizio, soglie
   di vita delle fasi, giuramento, preparazione, alleati, ricompensa, sigillo). La Penitenza è la prima voce: barra col
   nome e sotto "la Fede fatta Fanatismo"; si prepara alla tua abitudine principale (tiri: para metà dei tiri; rotoli,
   scatti o salti: colpisce più lontano; attacchi o colpi caricati: para un colpo su tre da vicino) e lo dice quando
   arriva; alla seconda fase chiama due fedeli; battuta lascia pozioni grandi, essenza, un oggetto nuovo che resta e
   spezza il suo sigillo (resta per sempre: con i sigilli si aprirà la porta del Dormiente, riga 40). Un boss nuovo =
   una voce in `dati/boss.json` più il suo foglio e la sua scheda di mosse; il boss del mondo (grado boss, tre fasi)
   arriva col Mondo 1.
38. [x] 9.3 Boss segreti completi: tre frammenti con indizi, porta sigillata con i simboli, area segreta.
   Fatta nella 0.1.99: tre frammenti di sigillo nella stanza di prova (dietro il muro crepato, oltre l'arco sommerso,
   in cima alla torre), ognuno con la sua lapide incisa che lo indica. La porta della galleria ha tre simboli che si
   accendono uno per frammento (restano fra un sogno e l'altro); con tutti e tre "Entra" porta nell'area segreta
   (`livelli/area_segreta.json`: anticamera e sala), dove aspetta il Custode del Nome (boss segreto: la Memoria fatta
   Rancore, tre fasi, alleati, ricompensa e sigillo). Battuto, il varco si riapre e riporta davanti alla porta, col
   sogno com'era. Gli altri cinque boss segreti useranno lo stesso sistema nei loro mondi.
39. [x] 9.4 NPC con memoria: un NPC di prova (mercante, missione, voci di corridoio, mercante della nemesi, magie).
   Fatta nella 0.1.99: la Velata (`Npc`, sulla terrazza della cripta), figura velata e calda; si parla con Afferra e si
   sceglie fra le risposte (`Dialogo.scegli`). Vende pozioni per essenza (chi torna spesso paga meno, fino al 30%),
   racconta chi ti dà la caccia (le nemesi), vende cosa ha imparato la tua nemesi, insegna le magie del ramo mistico,
   dà una missione (tre Sepolti). Ricorda tutto nel suo quaderno, come i nemici: se la colpisci ricorda il tradimento
   (prezzi doppi, la missione salta). Salvata, quando arriva la Penitenza le apre la guardia.
40. [x] 9.5 Finali e scelta del finale (scheletro di Il Sogno e Il Dormiente), modalità più difficile per la partita
    dopo, predisposizione del salvataggio nel cloud.
   Fatta nella 0.1.101: `Finale` e la soglia del Dormiente (`Soglia`, nel salone): un occhio chiuso nella pietra si apre
   coi sigilli dei boss (Il Sogno) e, con quelli dei boss segreti, offre anche Il Dormiente (i sigilli richiesti si
   leggono da `dati/boss.json`). Pagine del finale e titoli di coda sul nero (`dati/testi.json`), poi il ciclo dopo:
   nemici con +50% di vita e un po' più rapidi a ogni ciclo, e il colore "Velo del Dormiente" da indossare. Salvataggio
   nel cloud: solo il formato (`Salvataggio.pacchetto`, `da_pacchetto`) e il punto d'aggancio `invia_al_cloud`, che
   non fa niente (tutto offline).
41. [x] 14.3 Punti di riposo e rinascita con la fiasca che si ricarica, scorciatoie che si aprono, dove si rinasce.
   Fatta nella 0.1.101: fiasca di cura (tre sorsi, +3 vita, R o Back sul controller, tasto a schermo "Fiasca" solo se serve): bere
   è un impegno (si cammina piano e un colpo la fa perdere). Altare del riposo nella sala della cripta (piedistallo e
   candele): vita piena, fiasche ricaricate, partita salvata, "Continua" riparte da lì. Morendo si rinasce all'inizio
   del mondo (come oggi) e l'altare si scorda. Scorciatoia: in cima alla torre ovest si cala una catena (solo da
   sopra) che poi resta per sempre: da sotto ci si arrampica (`Scorciatoia`, `Stanza.scalabili_extra`). Il rifugio
   come posto dove si rinasce viene con la riga 42.
42. [x] 14.4 Rifugio fra un sogno e l'altro: essenza e monete, NPC salvati, albero delle abilità, scelta del mondo.
   Fatta nella 0.1.103: morendo, chi gioca si risveglia nel rifugio (`livelli/rifugio.json`; col bot e nelle prove no):
   altare del riposo, la Velata se è stata salvata, il tavolo della crescita (apre statistiche e abilità), il leggio col
   diario, il portale dei mondi (si sceglie da quale ripartire). Monete del sogno (scelta di Claude: l'essenza fa
   crescere, le monete pagano i mercanti): le lasciano i nemici forti (i deboli niente), si contano in alto accanto alla
   fiasca, si perdono morendo; la Velata vende in monete. "Continua" riprende anche dal rifugio.
43. [x] 14.5 Mappa del mondo, schermata di pausa con mappa, inventario di reliquie e oggetti, diario e bestiario.
   Fatta nella 0.1.103: nel menu di pausa il tasto "Mappa e diario" apre la pagina del sogno: la mappa che si disegna
   esplorando (coi segreti della riga 33), l'inventario (reliquia, patti, fiasche, monete, essenza, sigilli, abilità e
   magie, armi e armature trovate), il bestiario (nemici battuti e quanto li conosci, le nemesi con le loro ferite) e
   il diario.
44. [x] 14.6 Primo avvio: introduzione ai comandi dentro il gioco, suggerimenti che spariscono quando la mossa è imparata.
   Fatta nella 0.1.103: `Consigli` (in basso, sopra i tasti): un consiglio breve alla volta (muoversi, saltare,
   colpire, rotolare, afferrare quando c'è qualcosa, la fiasca quando serve, tirare), scritto per tastiera, controller o
   tocco, che sparisce quando la mossa è stata usata e non torna. Interruttore nel menu (Gioco): riacceso, ricominciano.
   L'introduzione della storia è della riga 35.
45. [x] 14.7 Comandi riassegnabili, tasti a schermo spostabili, più posti di salvataggio, statistiche e traguardi senza
    rete, lingua inglese, licenze e riconoscimenti dentro il gioco.
   A tappe (scelta di Claude). 45a fatta nella 0.1.103: comandi riassegnabili per tastiera e controller (menu, Gioco,
   "Tasti e pulsanti": si tocca l'azione e si preme il tasto nuovo; un tasto già usato si scambia; "Tasti
   predefiniti"), salvati in `user://comandi.cfg`; la fiasca sul controller passa a Back (sulla croce su beveva anche
   arrampicandosi). Licenze e crediti nel gioco (tasto "Licenze e crediti": licenza MIT di Godot, componenti di terze
   parti, crediti dei pacchetti CC0). Statistiche e dieci traguardi senza rete (`Traguardi`, nella pagina "Mappa e
   diario"; un messaggio quando se ne raggiunge uno). 45b fatta nella 0.1.103: tasti a schermo che si trascinano e
   si ingrandiscono uno per uno (menu, "Sposta i tasti a schermo"; "Ripristina"), tre posti di salvataggio (tasto
   nella schermata iniziale: sogno e crescita per posto; la memoria dei nemici resta una sola), lingua inglese
   (`dati/lingue/en.json`: menu, titolo, tasti, introduzione; il motore traduce da solo le scritte uguali; i testi
   composti restano in italiano finché non si aggiungono al file).
46. [x] Spunti da This War of Mine (Vincenzo, 01/12/2026: "di tutti i punti quello che puoi integrare integra, quello
    che puoi migliorare migliora"). Solo ispirazione, niente copie. A tappe (scelta di Claude, che Vincenzo può cambiare):
    46a rifugio in sezione su due piani, stanze crollate che si riparano coi materiali (ognuna dà qualcosa), zaino con
    pochi posti (i materiali si mettono al sicuro all'altare o tornando al rifugio, morendo si perdono), veglia prima di
    partire (una preparazione a scelta per il sogno); 46b ospiti del rifugio: oltre alla Velata due leggende da salvare
    nel sogno, ognuna con storia, bisogni, umore che sale o scende (anche col tempo passato nel sogno e con le scelte
    crudeli), un dono se è contenta, se ne va per sempre se è trascurata, epilogo scritto per ognuna nel finale; 46c scelte
    morali senza punti: risparmiare un nemico che scappa o finirlo, viandanti feriti da aiutare, ignorare o derubare (la
    memoria li ricorda), la crudeltà lascia il segno (frasi del risveglio, diario, finale, umore degli ospiti); 46d
    racconto: ricordi da trovare (lettere e oggetti con la loro storia, leggibili al leggio), diario scritto come un
    racconto in prima persona, momenti a carboncino (immagine spenta per qualche secondo quando succede qualcosa di grave).
   46a fatta nella 0.1.105: rifugio su due piani in sezione (`livelli/rifugio.json`, `Rifugio.definizione()`); stanze
   crollate (focolare 6 materiali = una fiasca in più, scala 10 = piano di sopra, dispensa 8 = zaino doppio) che si
   riparano dalle macerie e restano (`Crescita.riparate`); zaino di 5 posti (`Crescita.zaino`): pieno non raccoglie, al
   sicuro all'altare o passando un livello, perso morendo; i materiali dei boss vanno subito al sicuro; veglia al portale
   (preghiera = una fiasca, lama = +10% per 2 materiali, studio = +20% di essenza), sciolta a ogni sogno nuovo.
   46b fatta nella 0.1.105: `Ospiti` e `Ospite` (Il Cantore seduto contro il muro del sotterraneo, La Lavandaia
   inginocchiata sulla riva della vasca; scelte di Claude, che Vincenzo può cambiare): nel sogno si portano al rifugio
   (di sopra con la scala riparata, accanto alla scala senza); a ogni sogno un bisogno (monete, materiali o essenza);
   umore 0-100 (+25 se aiutati, -15 per sogno trascurato, -5 tornando da un sogno agitato, -8 per scelta crudele);
   contenti un dono (il Cantore rallenta l'agitazione del Dormiente, la Lavandaia un cuore in più); a zero se ne vanno
   per sempre; epilogo di ognuno (e della Velata) nel finale. 46c fatta nella 0.1.105: `Scelte` (crudeltà e
   misericordia senza numeri a schermo): finire chi scappa ferito o lasciarlo andare (torna coi compagni), viandante
   ferito in un sogno su due (`Viandante`: un sorso della fiasca = materiali lasciati al rifugio il sogno dopo, derubarlo
   = 8 monete; chi deruba più di quanti aiuta li trova spaventati), leggende derubabili; la crudeltà cambia le frasi del
   risveglio, il diario, l'umore degli ospiti e una pagina del finale. 46d fatta nella 0.1.105: `Ricordo` (tre ricordi
   nella stanza di prova, testi in `dati/testi.json`, rileggibili al leggio), diario raccontato (`Crescita.voce_diario`,
   pagina della morte col meteo), momenti a carboncino (`Principale.momento_cupo`, uniform `carboncino` in
   `shader/vista.gdshader`: un ospite che se ne va, un gradino di crudeltà). Bot: un tiratore che lo ha appena colpito
   da un altro piano lo manda al riparo prima degli enigmi (la partita completa moriva 28-33 volte sotto le sfere del
   mago durante l'enigma dell'alcova).
47. [x] Viaggio fra i mondi e rifugio come in This War of Mine (Vincenzo, 01/12/2026: "metti tutto"). Ibrido (scelta di
    Claude, che Vincenzo può cambiare): la strada principale resta quella decisa (6 mondi in ordine, livelli e boss). A tappe:
    47a ritorno volontario al rifugio da un altare del riposo (lo zaino arriva a casa), conto dei sogni come i giorni,
    il rifugio vive mentre sei via (al ritorno può essere successo qualcosa: incubi in visita, materiali spariti, un
    ospite ferito), una riparazione in più (porta sbarrata) e gli ospiti contenti lo proteggono; 47b mappa dei sogni al
    portale (luoghi disegnati con cosa si trova, pericolo e lunghezza), spedizioni brevi (luoghi di una o due stanze per
    raccogliere, salvare leggende, trovare ricordi) accanto alla strada principale, luoghi che si consumano (svuotati danno
    meno) e cambiano col passare dei sogni (nuovi luoghi, più veterani, Dormiente più agitato). Niente squadra (si gioca
    solo il Non Narrato) e niente fame né sonno.
   47a fatta nella 0.1.106: all'altare del riposo "Torna al rifugio" (`Principale.torna_al_rifugio`: zaino al sicuro,
   monete tenute, il sogno finisce come una morte); `Crescita.notti` (una a ogni ritorno); `Rifugio.notte_passata` = visita
   con probabilità 30% + 2% a notte (massimo 60%), -20% con la porta sbarrata (riparazione nuova, 7 materiali), -10% per ogni
   ospite contento: furto del 30% dei materiali o incubi (un ospite -15 di umore). 47b fatta nella 0.1.106: `Luoghi`
   (`dati/luoghi.json`) e `MappaSogni` al portale: la strada principale (i mondi di `Percorso`) e tre spedizioni brevi
   (`livelli/spedizione_*.json`: ossario dalla prima notte, pozzo secco dalla seconda, cappella muta dalla quinta) con
   cosa si trova, pericolo e lunghezza; ogni visita toglie il 35% dei forzieri (minimo 25%), ogni 6 notti il pericolo
   sale e i nemici partono da un'ondata più avanti (fino alla terza); l'uscita della spedizione riporta al rifugio; due
   ricordi nuovi nelle spedizioni.
48. [x] Restyling e atmosfera (Vincenzo, 01/12/2026): nuovo stile di menu, interfaccia, HUD e impostazioni; niente
    sfondi neri sotto l'HUD e sotto le scritte a schermo; una vera schermata d'avvio; mostri marini rifatti (ora "sembrano
    fatti da un bambino che ha visto troppi cartoni"); atmosfera e nemici più lovecraftiani (cercare e usare altre fonti
    libere se servono); oggetti di forzieri e nemici attirati al personaggio entro 2 metri; modalità invincibile solo per il
    bot se non riesce a finire la partita (come nel gioco dei Varchi). A tappe (scelta di Claude): 48a sfondi neri, oggetti
    attirati, invincibile del bot; 48b schermata d'avvio; 48c restyling di menu, impostazioni, HUD e interfaccia; 48d mostri
    marini e atmosfera lovecraftiana. Fatta nella 0.1.107: 48a `Hud._velo` spento e messaggio senza fascia (contorno e
    ombra), `Raccoglibile` attirato entro 50 px (2 m) se `puo_essere_preso`, `Dispositivo.bot_invincibile` (dopo 8 morti
    o a metà tempo senza un'ondata, solo col bot); 48b `Avvio` (occhio che si apre, nome, invito a toccare solo a gioco
    pronto, la stanza dietro in pausa); 48c `Stile` (tema unico per menu, titolo, dialoghi e mappa: voci di solo testo,
    filo cremisi sulla voce scelta, pannelli scuri col filo sottile, dialoghi su un'ombra ovale che sfuma) e caratteri
    OFL Cinzel (titoli) e Alegreya (testi, numeri allineati) in `arte/font/`; 48d squalo di Mesh2Motion con grappolo di
    occhi (`pesce`, "Occhio dell'abisso"), ragno di Mesh2Motion al posto del granchio ("Tessitrice"), medusa rifatta
    scura con occhi e 11 tentacoli lunghi, `OcchiNelBuio` (si aprono lontano dalle torce, si chiudono se ti avvicini,
    sussurro), tentacoli scuri in primo piano (`Stanza._tentacolo_sagoma`). Riferimenti studiati (solo ispirazione):
    menu di Blasphemous, Hollow Knight e Darkest Dungeon (voci di testo, titoli incisi, un solo accento).
    Revisione da critico (due Opus, poi un Sonnet): 25 gravi e 28 minori; corretti i gravi di questa versione (lampo
    chiaro al posto della trasparenza di chi è protetto, avvio con palpebre, tentacoli arricciati e occhietti, medusa
    senza "faccina" e con l'orlo sfrangiato, mappa dei sogni scura con la linea che segue la scelta, menu che sta nello
    schermo del Pixel, lettere non più staccate, lapidi e schegge di sigillo incise, occhio della Soglia con la pupilla,
    pioggia del meteo solo sopra terra, consigli in basso con testi veri, tentacoli in primo piano più bassi). Restano,
    da rifare con le stanze del Mondo 1 (13.2): simboli della porta segreta a forme lisce, ombra della statua troppo
    lunga, corvi pallidi, stemma dello stendardo, scala senza pioli, coppe dei bracieri lilla e bianche, corpi stesi
    col contorno chiaro, NPC inginocchiata troppo scura, vuoto nell'HUD fra la vita e le risorse, voci del bot nel
    titolo, il pesce abissale resta uno squalo con un grappolo d'occhi (scelta di Claude, che Vincenzo può cambiare).
49. [x] Armi impugnate al contrario o a rovescio (issue #25 punto 1), del personaggio e dei nemici: trovare la causa vera
    (probabile: clip Mesh2Motion con l'osso della mano orientato diversamente, o pose nuove a mano), correggerla una volta
    sola; controllo di ogni arma (anche trovate, migliorate, ascia da lancio) in tutte le animazioni con `foglio_armi.gd`;
    prova automatica del verso della lama rispetto al braccio (punta lontana dal polso, filo verso il bersaglio).
    Fatta nella 0.1.108: causa = polso delle clip pronte a mani vuote girato come per una mano libera; `crea_manichino.gd`
    raddrizza le due mani 120 volte al secondo dentro un cono (avanti, poco su, poco giù, poco di lato); attacco2 a una
    mano, corsa a una mano, tiro con lo scudo, camminata del Balestriere e Boia colpito con clip pronte migliori; prova che
    misura la spada vera nelle due mani. Revisione: due Opus (17 difetti gravi distinti su armi e nemici) e due giri di controllo, tutti corretti. Restano
    (minori, alla riga 57 animazioni): armi che toccano il cappuccio arrampicandosi, scudi visti di taglio da fermi,
    bacchetta piccola, pugno del gigante davanti al viso camminando, scudo chiodato e tondo un po' trasparenti nel foglio.
50. [x] Dardi e frecce a misura vera (issue #25 punto 2: "sembrano missili lanciati da un carro armato"): dardo 35-40 cm,
    freccia 70-80 cm, sottili; stesso controllo per sfere magiche, ascia da lancio, colpi dei nemici e scie; prova delle
    misure dei proiettili rispetto all'altezza del personaggio.
    Fatta nella 0.1.109: freccia 72 cm, dardo 44 cm (anche balestre murate e Balestriere, prima un foglio da 1,3 m), ascia
    da lancio 46 cm, piuma dell'arpia 42 cm, faretra 80 cm, fascio di dardi 40 cm; sfere magiche già giuste (32-64 cm).
    Colpi larghi com'erano. Prova `_prova_misure_proiettili` (misura disegnata di ogni tiro rispetto a chi gioca).
51. [x] Tiri solo con l'arma giusta in mano (issue #25 punto 3): bastone e bacchetta = magie, balestra = dardi, arco =
    frecce, ascia da lancio solo impugnando un'ascia; arco e balestra diventano armi da impugnare con le loro animazioni
    (e colpi da vicino se servono); "Tira" e "Arma" seguono l'arma in mano; HUD con le sole munizioni dell'arma impugnata;
    cambio d'arma dal menu e dal tasto; bottino delle munizioni secondo l'arma; bot e prove aggiornati.
    Fatta nella 0.1.112: `Giocatore.arma_distanza` segue la famiglia dell'arma in mano (`Armi.TIRO_DI`; l'ascia da lancio
    solo con l'ascia a una mano, con la bipenne servono le due mani: scelta di Claude), arco (modello CC0 del Medieval
    Weapon Pack, nella sinistra) e balestra come armi con mosse loro (`M2M_Bow Pull Back`, `Pistol_Idle`, `Pistol_Shoot`),
    tasto Arma = cambia l'arma in mano, HUD e bottino secondo l'arma, bot che impugna l'arma per tirare e poi riprende
    quella da mischia. Bacchetta, balestra e arco sbloccati dall'inizio (scelta di Claude, che Vincenzo può cambiare).
52. [x] Scritte dei nemici corte (issue #25 punto 4): una riga breve (nome della nemesi, frase corta, cosa ha imparato in
    poche parole) quando vinci o perdi; i dettagli nel diario, nel bestiario e nel riepilogo del sogno; niente si toglie
    ai nemici; più testo per storia e narrativa (dialoghi, incisioni, introduzione, diario).
    Fatta nella 0.1.113: `Memoria.incontro` = una riga (nome, frase di al massimo 36 lettere, `imparato_breve`), "cade.
    Tornerà." e "Vendetta: tornerà come..." brevi, `dettagli_nemesi` nel bestiario, nel diario (`_al_diario`) e nel
    riepilogo del sogno; bottino dei boss su una riga; 30 sussurri del Dormiente a ogni sogno nuovo (`dati/testi.json`).
53. [x] Forward+ sempre, su tutti i dispositivi (issue #25 punto 5), retroattivo su tutto il gioco: ogni luce, ombra,
    materiale, effetto, shader, sfondo, menu e HUD ricontrollato e, se serve, rifatto per Forward+; foto di tutte le zone
    e partita completa del bot dopo il passaggio. I numeri del Pixel restano nei rapporti ma non frenano niente.
    Fatta nella 0.1.114: `rendering_method` e `rendering_method.mobile` = forward_plus; foto di tutte le zone con Forward+
    e con Mobile (Vulkan software): stessa resa, nessun errore del motore; prova `_prova_forward_plus`. Le luci, l'acqua e
    i riflessi rifatti per Forward+ vengono con la riga 56.
    DA COMPLETARE (issue #27, Vincenzo 01/12/2026: "Il mio obbiettivo è rendere tutto il gioco Forward+"): partita completa
    del bot con Forward+ confrontata con Mobile (FPS medi, fotogramma peggiore, sotto 30 e sotto 20, errori del motore);
    elenco voce per voce in `docs/forward_plus.md` (ogni luce, ombra, materiale, effetto, shader, sfondo, menu, HUD, parte 3D,
    con la funzione di Forward+ che usa o potrebbe usare); rifatto subito ciò che era pensato per Mobile e non tocca luci,
    acqua e riflessi; il resto scritto nelle righe 55-58.
    Finita nella 0.1.127 (issue #27): elenco in `docs/forward_plus.md`; partita del bot sul Pixel con la 0.1.126 (alta,
    60 Hz, fuori carica, stato termico 0): 59,8 FPS medi, 0 errori del motore, 0 controlli falliti, come la 0.1.104 col
    renderer Mobile (61). Costo di ogni effetto misurato dal bot: sfondo 3D 59 -> 45 FPS (resta di serie solo in ultra),
    HDR 0,2 FPS (acceso di serie in alta), gli altri meno di 1 FPS. Il Pixel è solo un banco di prova (Vincenzo,
    02/12/2026): i telefoni di punta di oggi ricevono ultra con tutto acceso (0.1.126). Restano per la revisione (riga
    62), visti nello stesso rapporto: scatti di 100-140 ms nei primi 80 s del bot (foto della figura) e a velo chiuso,
    325 nemici incastrati fermati da `_controlla_incastro`, 4 fermate lunghe del bot (fino a 31 s, x 1071-1422).
54. [x] Più pixel, scala ×2 su tutti i dispositivi (issue #25 punto 6): mondo a metà esatta della risoluzione dello
    schermo (Pixel 1496×672, Odin 960×540, altri il ×2 intero più vicino); fogli rifotografati a `px_per_unita` 48;
    scritte, HUD e menu a risoluzione piena; memoria e APK misurati; proporzioni, telecamera, distanze e prove ricontrollate.
    Fatta nella 0.1.115: `Dispositivo.scala_consigliata` = 4 sugli schermi con almeno 1000 righe (densità 2: mondo a metà
    schermo, Pixel 1496×672, Odin 960×540), 2 sui 720p (densità 1, 640×360); profilo "figure" acceso in tutte le qualità.
    I fogli a 48 px per unità c'erano già (`_x2` dalla 0.1.46): APK uguale; la memoria in più è quella del mondo al doppio
    in bassa e media (nel rapporto: `densita_figure`). Scritte e HUD erano già a risoluzione piena.
55. [x] Profondità del mondo (issue #25 punto 7): da 5 a 7 strati di sfondo con velocità proprie, prospettiva atmosferica
    (lontano = sbiadito, nebbioso, verso il blu), sfondo lontano sfocato, sagome in primo piano, nebbia e raggi fra gli
    strati, sfondi da modelli 3D veri; nessun elemento "incollato" sopra un altro.
    Fatta nella 0.1.116: `Profondita` (cielo più 4 strati, scorrimento 0,18-0,66, tessere ripetute da Parallax2D con
    `repeat_size`: una cinquantina di nodi), mappa a gradiente per strato (metodo Dead Cells: luminosità del foglio da
    "ombra" a "luce"; il lontano più chiaro, verso la nebbia e il blu, meno contrastato), sfocatura 2,4/1,5/0,8/0, pavimento
    e velo ondulato di nebbia per ogni galleria lontana, raggi additivi fra gli strati, colore che segue la zona; aperture
    dei muri bucate davvero (`"buco": true` in `render_sprite.json`, magenta = trasparente) e brecce nuove `muro_varco` e
    `muro_varco2` (sigle "v" e "w") con lo spessore della pietra. Con le sagome in primo piano e il muro: 7 piani.
    Riferimenti studiati (solo studio): Massé, "Dead Cells: what the F*n!?" (gamedeveloper.com: sfondi in scala di grigi
    ricolorati, colori che sfumano senza stacchi), 80.lv su Hollow Knight: Silksong (strati su una vera profondità),
    Wikipedia "Aerial perspective". Revisione: due giri con due Opus e uno con Sonnet; brecce mai dietro pietra disegnata davanti (prova). Restano per il Mondo 1 (composizione della stanza di
    prova): muro di fondo ancora molto pieno, giunture della texture del muro; per la riga 56: riflesso dell'acqua che
    finisce a rettangolo; per la riga 58: porta del sigillo, lapidi e tavolette troppo piatte.
56. [x] Luce, acqua e riflessi (issue #25 punto 8): ombre morbide, luce di taglio sui bordi di armature, armi e corpi,
    raggi e nebbia volumetrica, bagliore sulle fonti, colori calibrati per mondo; acqua vera con riflessi, rifrazione,
    onde e schiuma. Se Godot 4.8 stabile esce prima, il passaggio alla 4.8 si fa prima di questa riga.
    Fatta nella 0.1.117 su Godot 4.7.2 (al 01/12/2026 la 4.8 è alla RC 1, non stabile): luce di taglio anche sul
    protagonista (`Giocatore.LUCE_DI_TAGLIO`, il filo segue la figura viva a ogni fotogramma); foschia illuminata attorno
    a ogni fiamma (`shader/foschia.gdshader`, gruppo "foschie", legata al bagliore del profilo); ombre dei muri più morbide
    e meno nere (`Effetti.applica_ombre_muri`: morbidezza 1,4/2,6, forza 0,62: la revisione vedeva rettangoli di luce
    tagliati di netto); acqua con rifrazione di quel che sta dietro (mossa dalle onde, tinta e scurita con la profondità),
    caustiche a reticolo, creste sulle onde a tre scale, riflesso più tenue e scuro che sfuma senza scalini. Raggi,
    bagliore, colori per zona (`COLORI_ZONA`, toni del film) e schiuma c'erano già. Restano (riga 58): porta del sigillo,
    lapidi e tavolette troppo piatte, figura della Velata ancora un arco viola.
56b. [x] Sfondi 3D con Forward+ (issue #27). Fatta nella 0.1.119: `Sfondo3D` (`script/sfondo_3d.gd`), sala di colonne in
    prospettiva su gallerie sovrapposte ogni 9 m (dal pavimento più basso alla cima della stanza), nebbia volumetrica accesa
    da torce lontane, SSAO, bagliore, SDFGI solo in "ultra"; telecamera 3D legata a quella 2D (parallasse vera); su un
    CanvasLayer sotto il mondo, visto da archi, grate e brecce. Profilo `sfondo_3d` (dal 01/12/2026 sera di serie solo in ultra, confermato da Vincenzo il 02/12: "così com'è"; il caldo lo spegne),
    impostazione "Sfondo lontano in 3D"; con Compatibility o "no" restano gli strati 2D della riga 55. Modelli CC0 in
    `arte/sfondo3d/` (2,5 MB). Prova `_prova_sfondo_3d`.
56c. [x] Luce HDR con Forward+ (issue #27, tocca le luci; scelta di Claude, che Vincenzo può cambiare: si fa dopo la
    riga 61 e prima della fermata della 62, perché è un lavoro lungo di sola luce e non deve bloccare le righe 58-61): mondo con `use_hdr_2d` e bagliore
    del motore (glow dell'Environment, solo con HDR: provato), vista e palette che convertono da lineare a sRGB (provato),
    ricalibrate tutte le cose additive e la penombra (nebbia, raggi, foschie, particelle, luci: in HDR si sommano in spazio
    lineare e cambiano forza); il bagliore fatto a mano resta il ripiego con Compatibility. Provato due volte (01/12/2026):
    con le due manopole globali degli shader (`forza_additiva` per nebbia e foschie, `forza_luminosa` per fiamme e raggi)
    la nebbia torna giusta, ma le pozze calde delle torce sul muro spariscono e il muro diventa grigio: va ridisegnata la
    luce 2D (texture delle luci, colori, penombra) con foto e revisione dedicate. Elenco in `docs/forward_plus.md`.
    Fatta (01/12/2026), con un'altra strada dopo la revisione esterna: il primo tentativo (tutto il mondo in `use_hdr_2d`,
    luci, nebbie, veli e acqua ricalibrati) veniva peggiore in 17 zone su 18 (neri alzati, fiamme meno calde, luci dei
    pilastri e tavoletta spente, aloni a disco). Ora il mondo si disegna come sempre e l'HDR è un passaggio dopo
    (`Principale._applica_hdr`, `shader/luce_hdr.gdshader`): solo i pixel quasi bianchi (fuochi, magie, scintille) vanno
    oltre il bianco e il motore ci fa il glow (mondo 3D vuoto con una Camera3D, sfondo "canvas"); la vista torna allo
    schermo con la codifica sRGB esatta. Profilo `hdr` (di serie in alta e ultra dalla 0.1.127, dopo la misura del bot sul Pixel: 0,2 FPS; il caldo lo spegne), `grafica/hdr` nel menu
    Grafica; il bagliore a mano resta (l'alone arancio di sempre), il glow si aggiunge sopra. Foto di tutte le zone nello
    stesso fotogramma: differenza sotto il bianco 0,19-0,47/255, pixel cambiati 0-3,7% (gli aloni dei fuochi), saturazione
    e neri uguali entro 0,4/255. Prova `_prova_hdr` (con lo schermo vero confronta i pixel con un conto suo).
57. [x] Animazioni più fluide (issue #25 punto 9): mosse principali di personaggio, nemici e boss a 30 o 60 fotogrammi al
    secondo, tempi di gioco invariati (`SpriteAnimato.densita`); memoria e peso dei fogli misurati (anche ×2).
    Fatta nella 0.1.118: `fps_minimo` 30 per tutti i nemici, i boss, le creature e il corvo in `strumenti/render_sprite.json`
    (le animazioni lente prendono più fotogrammi, stessa durata), 60 per il protagonista (`arte/figure/protagonista.json`: si
    fotografa dal manichino in tempo reale). Fogli rifatti con Vulkan Forward+ (vedi riga 53, issue #27). Memoria dei fogli
    (colore e normali, senza compressione, `compress/mode=0`): da 306 a 377 MB in tutto; PNG del colore da 16,6 a 20,0 MB.
    Prova `_prova_fluidita` (almeno 30 fps nei fogli di nemici e boss, protagonista a 60, durate uguali alle voci).
58. [x] Mondo, menu, schermata d'avvio e HUD vivi (issue #25 punto 10; dalla issue #27: le particelle diventano
    GPUParticles2D, mosse dalla scheda video, perché qui crescono di molto): niente di fermo (torce, stendardi al vento, gocce,
    polvere, catene, corvi e topi), vita negli strati lontani, routine dei nemici prima di vedere chi gioca (dormono,
    ronda, parlano, mangiano), menu e avvio vivi (vento, braci, nebbia, il Non Narrato che respira, l'occhio che si
    muove), HUD che respira (fiamme e luci sulle icone, barre che pulsano nel pericolo).
    Fatta nella 0.1.120: drappi, edera, gabbie e lampadari mossi dal vento (`Effetti.materiale_vento`, cima ferma),
    topi che zampettano e scappano (`Topo`), gocce dai soffitti, corvi negli strati lontani e lanterne che camminano nella
    sala 3D, cenere, pulviscolo, scintille delle torce, polvere dei raggi e pioggia sulla scheda video
    (`Effetti.su_scheda_video`); nemici che prima di vederti parlano fra loro (nuvoletta "…") o mangiano (il ghoul sulle
    ossa); menu e titolo con braci e nebbia (`Stile.atmosfera`), occhio dell'avvio che guarda intorno, sbatte e respira;
    HUD con piccole fiamme sulle icone e barra della vita che batte in pericolo. Due aiutanti in copie separate (menu,
    avvio, HUD; abitudini dei nemici). Prove `_prova_mondo_vivo`, `_prova_ui_viva`, `_prova_routine_nemici`.
59. [x] NPC vivi (issue #25 punto 11): animazioni d'attesa proprie, si girano e reagiscono a chi arriva (saluto, sguardo,
    passo indietro se armato o ferito), routine (si spostano, lavorano, siedono, dormono), frasi d'ambiente brevi secondo
    umore e memoria, atteggiamento secondo umore e scelte morali; animazioni pronte migliorate o fatte a mano.
    Fatta nella 0.1.121: `Npc.Vita` (una sola per tutti: respiro, pose dai fogli che già usano, routine attesa/lavoro/
    seduti/sonno con pochi passi vicino a casa, sonno secondo il sogno o le notti del rifugio, si girano e salutano entro
    120 px, passo indietro da chi arriva armato e ferito o da una lotta, frasi brevi sopra la testa ogni 12-25 s da
    `dati/testi.json` "frasi_npc"); la Velata saluta con un inchino ed è fredda se tradita o con crudeltà alta; ospiti
    seduti o chini secondo l'umore; il viandante ha paura se sei un ladro. Prova `_prova_npc_vivi`.
60. [x] L'occhio (issue #25 punto 12) in avvio e menu: ambiguo (simmetrico, né destro né sinistro, né maschile né
    femminile), quasi umano (pupilla che si restringe male o diventa a fessura, iride che si muove come acqua o fumo,
    palpebre a ritmo strano e seconda palpebra trasparente, segue il dito, riflessi di cose che non ci sono); cambia con
    chi gioca: morti (arrossato, stanco, crepato), scelte morali (bianco e oro verso il sigillo, buio e verde malato verso
    il Dormiente), nemesi riflesse nella pupilla, più aperto se torni dopo tanto.
    Fatta nella 0.1.122: `Occhio` (`script/occhio.gd`), uno solo disegnato da sé in avvio (grande), menu e titolo
    (piccolo, al centro del fregio sotto il titolo). Simmetrico allo specchio, pupilla che diventa fessura o si stringe
    storta, iride che scorre come fumo, battiti a ritmo strano, seconda palpebra trasparente dagli angoli, riflessi di una
    figura, una porta, una candela o della nemesi viva; segue il dito o il mouse e dopo 2,5 s torna a guardarsi intorno.
    Cambia con chi gioca (`leggi_stato`): morti (vene, rosso, palpebre pesanti, crepe), scelte (oro e bianco con pietà e
    sigilli, verde malato con la crudeltà), assenza (più aperto). Prova `_prova_occhio`.
61. [x] Schermo veloce, upscaling e livello Ultra (issue #25 punto 13), per ultimi: opzione 90/120 Hz dove lo schermo li
    supporta, upscaling tipo FSR vero (dal filtro SGSR di oggi, compatibile col ×2), livello Ultra con tutto al massimo.
    Fatta nella 0.1.123: le opzioni 90/120 Hz c'erano già (dalle frequenze dello schermo, `Dispositivo.fps_possibili`,
    richiesta ad Android con `_richiedi_frequenza`); in "ultra" il consigliato è la frequenza più alta fino a 120
    (`Dispositivo.fps_consigliati`); FSR 1 di AMD fra i filtri di ingrandimento (`vista.gdshader`, EASU fedele con letture
    dirette dei pixel, RCAS sui pixel di partenza perché un secondo passaggio a piena risoluzione costerebbe troppo; licenza
    MIT in `CREDITS.md`); a scala intera (il ×2 di oggi) il filtro resta "nitido" perché il pixel pieno è già perfetto:
    FSR serve con la risoluzione interna sotto il 100%. "Ultra" ha ogni voce almeno come "alta" (prova). Prova
    `_prova_schermo_veloce`.
61b. [x] Controllo da capo (Vincenzo, 01/12/2026 alle 12:51 e 13:16; partito il 02/12/2026 dopo le righe 53, 56c, 60, 61
    e l'issue #28). Parole di Vincenzo: "quando arriva al punto finale, voglio che scrivi un messaggio che debba controllare
    tutti i lavori lasciati a metà o non fatti o fatti male e ricontrollarli da capo". Regola delle 13:16: il controllo
    non riporta il gioco com'era all'inizio; quando una decisione più nuova ha cambiato una più vecchia vale la più nuova;
    si completa o si corregge solo in avanti; nel dubbio su quale decisione valga si chiede a Vincenzo prima di toccare.
    Passi: (1) stato salvato: commit 4038e02, versione `prova-0.1.127`; (2) rilettura delle righe 1-61 (con 56b e 56c) e
    delle issue #1-#28, anche chiuse; (3) confronto di ogni richiesta (nella decisione più recente) con codice, prove,
    foto e partite del bot; (4) in particolare lavori a metà o rimandati, righe chiuse prima di un'issue che le cambiava,
    cose rimandate al Mondo 1 che andavano fatte prima, righe fatte senza partita del bot o prove, prove che non
    controllano davvero, difetti dei rapporti mai corretti (verifica dell'issue #28 nei rapporti del Pixel), e i punti
    rimasti aperti il 01/12 (partita del bot senza ondate, scatti all'avvio del bot per gli effetti preparati tutti
    insieme, nemici incastrati, frase della Velata poco leggibile vicino alla torcia, spada puntata contro la Velata);
    (5) elenco completo in `docs/controllo_da_capo.md`, salvato subito e aggiornato a ogni correzione (commit e push: la
    chat di Vincenzo lo legge dal progetto); (6) correzioni una per volta con prove, foto, controllo da giocatore e alla
    fine una partita completa del bot; (7) solo con tutto "fatta bene" si manda l'elenco e ci si ferma per la riga 62.
    Valgono tutte le regole fisse. Non è l'ok per il Mondo 1.
    Fatta il 02/12/2026 (versioni 0.1.128-0.1.135): elenco e stato in `docs/controllo_da_capo.md`. Restano "in parte" con
    il motivo scritto: cinque ritocchi d'aspetto delle armi (righe 49 e #1) passati alla riga 62, mosse dei nemici che il bot
    vede solo coi nemici cresciuti (riga 3), composizione della stanza di prova rimandata al Mondo 1 per scelta di Vincenzo.
62. [x] FERMARSI PRIMA (issue #26, Vincenzo 01/12/2026: "Prima di passare al punto della revisione e poi della grande
    pulizia, Code mi deve chiedere di cambiare modello e impegno"): finita la riga 61, chiedere a Vincenzo di passare a
    Fable 5.2, impegno Alto (più alto solo sulle parti delicate), e dire se la Ricerca va accesa o spenta; poi aspettare
    "via". Revisione Fable (issue #25): tutto il progetto col modello Fable 5.2, impegno Alto (più alto solo su salvataggi,
    memoria e nemesi, crescita), con gli aiutanti; risultato = elenco di cosa correggere e cosa pulire.
    Da guardare per prime (controllo da capo del 02/12, ritocchi d'aspetto che vogliono l'occhio della revisione): le cinque
    cose minori della riga 49 (armi sul cappuccio arrampicando, scudi di taglio, bacchetta piccola, pugno del gigante davanti
    al viso, scudi trasparenti) e i "restano" della riga 13 (volti quasi uguali, pelliccia liscia, scudo torre chiaro/scuro,
    spadone e bipenne sul petto nell'ultimo fotogramma, pugnale e bacchetta piccoli).
    Fatta il 02-03/12/2026 (via di Vincenzo il 02/12): dodici zone, undici con aiutanti Fable 5.2. Risultato in
    `docs/revisione_fable.md` (indice: 15 difetti gravi, circa 230 in tutto, 141 cose da pulire, 8 scelte di Vincenzo) e
    `docs/revisione_fable/` (dettaglio per zona). Niente è stato cambiato nel gioco.
62b. [x] (ok di Vincenzo il 03/12/2026, con le risposte alle 8 scelte scritte in `docs/revisione_fable.md`) Correzione dei difetti trovati dalla revisione, prima della
    pulizia (la pulizia è a comportamento invariato: i difetti vanno corretti prima). Ordine in `docs/revisione_fable.md`:
    le 8 scelte di Vincenzo, poi i 15 gravi (prima le prove e gli strumenti che scrivono sui file veri), poi i medi per
    tema; ogni correzione con la sua prova vera, foto dove si vede, partita del bot e versione pubblicata.
    Fatti nella 0.1.136: i 15 gravi e le scelte 1-8; nella 0.1.137 i medi per tema (stato in `docs/revisione_fable.md`).
62c. [x] Rifugio completo (issue #35, Vincenzo 03/12/2026), prima della Grande Pulizia. Se è un lavoro grosso, prima
    impegno, modello e Ricerca e aspettare "via". C'è già (righe 42, 46, 47: non si rifà né si toglie). Da finire:
    (1) aspetto definitivo con la cura dei livelli (piani dello sfondo, Forward+, luce, fuoco, polvere, piccoli movimenti;
    controllare alone squadrato, griglia calda e sarcofago della voce 12 del controllo da capo); (2) mercante, altare,
    portale e riposo funzionanti in ogni caso (niente soldi, zaino pieno, tutto comprato, nessun mondo, ritorno
    dall'altare, morte), con testi, suoni e prove; (3) ospiti vivi, ognuno con la sua giornata (dove sta, cosa fa, quando
    dorme) e frasi che cambiano col tempo e con ciò che succede; (4) tema musicale proprio (strati e tensione già usati),
    ambiente (fuoco, vento, gocce, voci lontane), suoni di ogni interazione; (5) rifugio che cambia con scelte, morti e
    tempo (come l'occhio della riga 60). Preparato perché ospiti, stanze e ricordi dei boss dei mondi si aggiungano dopo
    senza rifarlo. Fonti: quelle CC0 già in uso (Sketchfab e Freesound solo con le regole dell'issue #33).
    Fatto nella 0.1.140: (1) muro disegnato (alcova dell'altare, finestre coi raggi di luna, porta del portale), arredi
    veri da Quaternius Fantasy Props MegaKit (tavolo, bancarella, letti, panca, incudine, leggio...), focolare acceso con
    fumo, faville, foschia e luce che guizza, drappi nel vento anche nei livelli; alone squadrato, griglia calda e
    sarcofago della voce 12 sono della stanza di prova (rimandati al Mondo 1 da Vincenzo), nel rifugio non ci sono.
    (2) mercante con merce che finisce e torna la notte dopo, niente fiasche se piene, banco vuoto; zaino pieno, ritorno
    dall'altare e morte erano già a posto (righe 46a, 47a) e restano provati; ogni postazione ha il suo suono.
    (3) ospiti come dati (`dati/ospiti.json`) con la loro giornata (focolare, lavoro, letto; scale a piedi) e frasi per
    ora e per fatti. (4) tema `musica_rifugio` (quinto strato a tempo), ambiente di fuoco, vento, gocce e voci lontane
    (CC0, OpenGameArt). (5) `RifugioScena`: tacche delle morti, lumini della pietà, crepe della crudeltà, memorie dei
    boss, letti, ragnatele. Riferimenti di composizione (solo studio): Hades (Casa di Ade), This War of Mine (rifugio in
    sezione), Hollow Knight (Dirtmouth), Blasphemous (Albero), Dead Cells (leggibilità), misure di cripte vere.
    Revisione delle foto: due Opus (16 gravi) e un giro Sonnet (5 gravi), tutti corretti (arrivo dentro il fuoco, ospiti
    seduti nel vuoto e per terra, scala senza appoggi, portale piatto, notte uguale alla sera, letti illeggibili, raggi
    attraverso il pavimento, banco dentro la scala, alcove chiare, leva sopra l'altare); restano minori (tacche troppo
    regolari, rastrelliera vuota, mensola delle bottiglie piccola, archi lilla nei livelli).
62d. [x] Menu pulito per chi gioca e menu sviluppatore nascosto (issue #37, Vincenzo 03/12/2026), prima della Grande
    Pulizia. Titolo: Continua, Nuovo sogno, Impostazioni, Esci. Pausa: Riprendi, Mappa e diario, Impostazioni, Salva e
    torna al titolo. Impostazioni a linguette con solo le voci per chi gioca, ordinate e spiegate; "Torna ai valori
    consigliati" resta. Menu sviluppatore aperto da un gesto segreto (sette tocchi sul numero della versione; una
    combinazione col controller), con bot, mosse da provare, aspetto e costumi, debug, misure, "Il tuo dispositivo";
    resta aperto finché non si richiude, con un segno discreto. Bot e prove usano il menu come oggi (`menu.scegli`,
    `_controlli`). Estetica ispirata (mai copiata) a Hollow Knight, Blasphemous, Elden Ring, Clair Obscur, Little
    Nightmares: sfondo vivo con l'occhio e la nebbia, poche voci, fiammella e ornamento sulla voce scelta, transizioni
    morbide, suoni discreti. Foto in formato Pixel e Odin. (Scelta di Claude: prima del bot, che deve usare il menu nuovo.)
    Fatto nella 0.1.141: pausa con quattro voci e fiammella sulla scelta (`Stile.voce`, `Stile.Segno`), "Mappa e
    inventario" in quattro schede (mappa, crescita, inventario con l'equipaggiamento trovato, diario), impostazioni
    ripulite (le voci tecniche nel pannello "Strumenti e misure"), "Indietro" di un livello, titolo con quattro voci,
    menu sviluppatore (`gioco/sviluppatore`, fuori dal ripristino) aperto da sette tocchi sulla versione o dalle due
    levette insieme, con segno discreto. Scelte di Claude, che Vincenzo può cambiare: crescita e abilità passano dalle
    impostazioni al sogno; l'equipaggiamento trovato si cambia dall'inventario (l'aspetto completo e i colori di prova
    restano allo sviluppatore); il posto di salvataggio resta sul titolo come riga piccola. Riferimenti studiati:
    menu di Hollow Knight, Blasphemous, Elden Ring, Clair Obscur, Little Nightmares; linee guida Xbox sull'accessibilità
    dei menu (pochi livelli, testi semplici). Prova `_prova_menu_pulito`.
    Revisione da critico (due Opus, foto nei formati del Pixel e della Odin): 6 gravi e 22 minori, in parte uguali fra i
    due; corretti il fuoco del controller che restava sulla prima linguetta, la casella "Auto" a scatola rossa, la scritta
    tecnica nell'Audio, i traguardi che svelavano i segreti, i titoli doppi, il margine dalla barra, parole da sistemare.
    I testi "poco leggibili" erano foto scattate a metà della dissolvenza: la prova ora aspetta che la pagina sia entrata.
62e. [x] Il bot gioca come un giocatore (issue #36, Vincenzo 03/12/2026), prima della Grande Pulizia, dopo il rifugio e il
    menu (così li usa già finiti). Finito il boss va al portale e passa al livello dopo, fino all'uscita della spedizione,
    al rifugio e al mondo dopo (sempre col `Navigatore`); legge note, incisioni e diario, parla con NPC, ospiti e mercante
    (compra quando ha senso), usa altari e riposi, forzieri, leve, piastre e meccanismi anche nella partita libera; cerca i
    segreti (muri sospetti, frammenti, scorciatoie, stanze segrete). Tutto come obiettivi di `_decidi` (punteggi,
    `_umore`, noia, memoria del cervello mai azzerata), mai sempre nello stesso ordine. Rapporto: per ogni livello cosa
    c'era di interagibile e cosa ha usato; ciò che resta mai toccato è un difetto. Controlli: portale usato, interazioni di
    tipi diversi, un segreto cercato, rifugio raggiunto. Una versione corta per Firebase Test Lab (issue #34).
    Fatto nella 0.1.142: obiettivi "interagisci" (persone, scritte, altari, postazioni, frammenti, scorciatoie, pietre;
    sempre la cosa più vicina mai usata, voglia per tipo e per carattere), "prosegui" (uscita del livello, portale del
    rifugio) e "rifugio" (da un altare, dopo almeno un livello); il mercante vende quando serve, le riparazioni solo coi
    materiali; navigatore rifatto in ogni posto; la partita finisce a giro completo (livelli, rifugio, portale). Rapporto
    `bot.partita.luoghi` con cosa c'era, cosa ha usato e cosa resta mai toccato. Versione corta: `--durata-partita=N`
    (c'era già). Difetto del gioco trovato dal bot e corretto: vinta l'arena, la parete che stringe restava davanti alla
    porta d'uscita. Corretto anche il controllo dei nemici "sul posto", che contava quelli fermi apposta delle stanze
    lontane. Prova `_prova_bot_giocatore`.
63. [ ] FERMARSI PRIMA (issue #26): finita la revisione, fermarsi di nuovo anche se il modello è già cambiato; proporre a
    Vincenzo modello e impegno per la pulizia (col motivo in poche parole) e la Ricerca accesa o spenta; poi aspettare "via".
    Grande Pulizia (issue #25), a comportamento invariato: codice morto, doppioni, file e risorse non usati fuori
    dall'APK, file troppo lunghi divisi, calcoli inutili a ogni fotogramma, messaggi di prova spenti, `CLAUDE.md`
    riordinato; dopo ogni passo prove e partita del bot (se qualcosa cambia, il passo si annulla); alla fine verifica leggera.
    In mezzo, appena esce stabile: Godot 4.8 (issue #25), con prove complete del bot e foto di tutte le zone.
    IN CORSO (04/12/2026, Pro: Sonnet 5.5 Alto, Opus solo sulle parti delicate). Fatti: passo 2 (elenco unico delle prove), 4 solo per
    `test/prova.gd` (8 file in `test/prove/`), 5 (14 pezzi mai usati), 9 (messaggi del bot), 11 (CLAUDE.md 379 righe, `docs/sistemi.md`, `docs/dispositivi.md`), 12. Passi 7 e 8 FATTI il 05/12 uno alla volta: shader di acqua e contorni condivisi, sfondo 3D fermo in pausa, menu non ricaricato da chiuso,
    poi tasti a schermo ogni 3 fotogrammi; ognuno con prova completa e partite del bot (13 partite su 14 pulite; la
    14ª si era bloccata 1300 s su un salto fallito verso un mago irraggiungibile, ora i nemici irraggiungibili si ignorano
    sempre più a lungo, fino a 6 volte, con prova; 1 partita su 14 si è fermata per un errore del motore Godot, mai visto prima e
    non più ripetuto in altre 8). Il 04/12 erano stati tolti per un tetto della partita troppo stretto, non per colpa loro. Fatti il 04/12 con Opus: 3 (transizioni, con Opus: i pezzi in comune dei dieci cambi di stanza in `_vela`, `_scritta`, `_togli_velo`, `_riparti_dal_primo_livello`; comportamento invariato; la sequenza di ogni cambio resta nella sua funzione, scelta per non rischiare),
    4 per principale (4 file in `script/principale/`) e memoria (campi in un elenco solo), 6 (fatti: campi della memoria in un elenco solo, colore della voce accesa in `Stile`; giocatore e nemico non hanno doppioni veri e i colori dell'HUD nemmeno (solo tre neri
    semitrasparenti uguali, lasciati); resta solo l'interno del bot), 10 (misurato sulla 0.1.143: APK 158 MB = motore 67 + `modelli/manichino.scn` 29 + sprite e mappe
    delle normali 52 + codice Java 4; `sorgenti3d/` è già fuori grazie a `.gdignore`; il candidato è il manichino: 110 clip (186 mila chiavi), 63 pezzi (8 MB di maglie), 90 texture;
    a gioco servono solo quelle del protagonista, il resto serve agli strumenti dei fogli dei nemici: scena ridotta per l'APK e
    quella completa in `sorgenti3d/`, risparmio stimato 8-12 MB su 158; non fatto, rischio medio), Godot 4.8.
    Passo 4 fatto per menu (4 file in `script/menu/`), hud (3 in `script/hud/`), stanza (4 in `script/stanza/`), nemico (5 in
    `script/nemico/`), con lo strumento `divide.py` che sposta in alto ciò che i file sotto chiamano. NON diviso, per scelta:
    `bot.gd` (6378 righe) e `giocatore.gd` (2503): le funzioni si chiamano in cerchio e la catena le raccoglie quasi tutte nel
    primo file (4757 e 1406 righe), quindi non serve; si tagliano solo con un disegno a mano.
63b. [x] FATTO 05/12/2026 (script e workflow pronti; il primo giro aspetta i segreti di Vincenzo). Ordine fisso di ricerca delle risorse (issue #33, dopo la Grande Pulizia; regola in `CLAUDE.md`): workflow di
    GitHub Actions lanciabile a mano che cerca su Sketchfab (solo CC0) e Freesound (solo CC0), controlla la licenza di
    ogni risorsa sulla sua pagina, scarica, converte e mette i file in un ramo con l'elenco delle licenze; segreti
    `SKETCHFAB_TOKEN` e `FREESOUND_TOKEN` messi da Vincenzo, mai stampati. Primo uso: coralli, meduse e suoni di mare.
    Fatto: `strumenti/cerca_risorse.py` (controlli senza rete con `--prova`, provati anche su una copia rotta apposta) e
    `.github/workflows/risorse.yml` ("Cerca risorse", solo a mano: fonte, parole, cartella, massimo); mette tutto nel ramo
    `risorse-nuove` (cartella `risorse/`, con `LICENZA.txt` e il registro del giro), mai in `main`. Licenza CC0 riletta sulla
    scheda di ogni risorsa (Sketchfab `license.slug`, Freesound `license`), modelli oltre 30 MB e suoni oltre 60 s scartati.
    NON provato con la rete vera: dal sandbox sketchfab.com non si apre e i segreti non si vedono; il primo giro lo lancia
    Vincenzo (o Claude con `gh api .../actions/workflows/risorse.yml/dispatches`) dopo aver messo i due segreti nelle
    impostazioni del repository (Settings, Secrets and variables, Actions).
63c. [ ] Altre risorse esterne gratuite (issue #34, dopo la Grande Pulizia, un punto per volta): (1) Godot Shaders e Asset
    Library, solo CC0 e MIT (mai GPL né porte da Shadertoy), legati a `Dispositivo.profilo`; (2) palette del Mondo 1 da
    Lospec: 2-3 proposte con foto del gioco ricolorato, sceglie Vincenzo; (3) musica CC0 (OpenGameArt, Free Music Archive,
    Freesound) che si aggiunge agli strati di adesso; (4) Firebase Test Lab nel piano gratuito Spark (mai Blaze né carta),
    il bot su telefoni di altre marche, segreto messo da Vincenzo; (5) pagina del gioco su GitHub Pages, online solo con
    l'ok di Vincenzo.
    Stato 05/12/2026: (3) FATTO: due brani CC0 di OpenGameArt come strati di fondo (`musica_gelo` di Nukaze, `musica_caverna` di
    Paul Wortmann; licenza letta sulla scheda, `arte/suoni/LICENZA_MUSICA_ESTERNA.txt`), senza ritmo, ripetuti senza scatti,
    spenti nel rifugio e ritirati nella lotta; il controllo automatico c'è, l'ascolto NO (Claude non può ascoltare: guardare
    il volume sul telefono). (5) PREPARATA, non online: `pagina/index.html` (una pagina sola, collegamento all'ultima versione);
    per metterla online serve l'ok di Vincenzo e l'attivazione di GitHub Pages da parte sua (Settings, Pages, cartella `pagina`
    dal ramo main, oppure un workflow di pubblicazione). Domini sbloccati da Vincenzo il 05/12/2026 (`godotshaders.com`,
    `godotengine.org`, `lospec.com`, `sketchfab.com`, `api.sketchfab.com`). (1) FATTO (parte Godot Shaders): due shader CC0
    (scheda controllata) adattati e legati al profilo: grana di pellicola nel buio dentro `vista.gdshader` (con i colori del
    film, `toni`) e aria che ondeggia sui miraggi `shader/miraggio.gdshader` (con `nebbia`, `Finto`); crediti in `CREDITS.md`;
    due prove che guardano l'immagine (grana, aria) e una su `Finto`. Asset Library: non c'è niente che serva ora (nessun
    componente o shader mancante nelle basi); si riguarda quando un mondo ne avrà bisogno. (2) PROPOSTE FATTE, sceglie
    Vincenzo: Apollo, SLSO8, Lost Century con foto del gioco ricolorato (`docs/palette_mondo1.md`; la palette in uso non è
    toccata). Free Music Archive (`freemusicarchive.org`) non serve. BLOCCATI su Vincenzo: (2) la scelta della palette;
    (4) Firebase Test Lab: servono un progetto Firebase nel piano Spark, il suo
    identificativo e la chiave dell'account di servizio messi da Vincenzo come segreti (`FIREBASE_PROGETTO`,
    `FIREBASE_CHIAVE`); il gioco poi deve rispondere alla prova "game loop" (intent `com.google.intent.action.TEST_LOOP`),
    cosa da fare nel plugin Java quando c'è la chiave per provarla.
64. [ ] FERMARSI QUI e chiedere l'ok a Vincenzo prima di partire (sua regola del 29/11/2026). 13.2 Regole e controlli di
    composizione per le stanze nuove, poi 12.1 Mondo 1, base. Il Mondo 1 si crea per
    ultimo, solo con tutte le basi pronte e ogni punto delle issue fatto.
    Partono a questo stop, prima di creare il Mondo 1 (issue #30, Vincenzo 02/12/2026; regole in `CLAUDE.md`):
    (a) Conversazione Controllo fra Code e la chat di dialogo: issue "issuechat" e "issuecode" con risposte nei commenti,
    e un documento di stato condiviso nel repository tenuto aggiornato da Code; (b) divisione dell'autonomia: a Vincenzo
    restano direzione del gioco (storia, mondi, boss principali, finali), l'ok per ogni mondo, le regole fisse, i cambi di
    modello e impegno, spese e account; (c) riepilogo per Vincenzo ogni sera alle 21 (fatto, deciso in autonomia, cosa
    aspetta lui); fuori orario solo le urgenze.
    (d) Giro automatico e turno di notte (issue #39 e #40, dopo che Firebase Test Lab della 63c è pronto): a ogni versione
    prove sui telefoni virtuali di GitHub Actions (emulatore) e reali di Firebase, rapporti come dati, chat e Code ne
    parlano nella Conversazione Controllo e correggono dentro l'autonomia; turno di notte dalle 22:00 alle 6:00 ora
    italiana (orari dei workflow che seguono il cambio dell'ora), riepilogo alle 6:00, oltre a quello delle 21. Code
    notturno col workflow "Claude" a orari fissi, mai due Code sullo stesso ramo, numero massimo di giri per notte da
    proporre a Vincenzo; modello e impegno del turno li sceglie Vincenzo. Prima un turno di prova piccolo, poi l'ok.
65. [ ] 12.2 Livello 1 "Messina delle 5:20" e Le Sirene.
66. [ ] 12.3 Livello 2 "La riva del miraggio" e Fata Morgana.
67. [ ] 12.4 Livello 3 "Chianalea e la Rupe" e Scilla.
68. [ ] 12.5 Livello del boss "Sotto Capo Peloro" e Colapesce.
69. [ ] 12.6 Area segreta "Il gorgo di Cariddi" e L'Olandese Volante.
70. [ ] 9 Dopo il Mondo 1, un mondo alla volta e solo col sì di Vincenzo: i contenuti dei mondi 2-6 (livelli, nemici,
    mid boss, boss e boss segreti), i combattimenti veri di Il Sogno e Il Dormiente, gli NPC dei mondi, sulle basi già
    pronte.
71. [ ] Solo quando Vincenzo lo decide: nome definitivo, pubblicazione vera sul Play Store e i suoi requisiti (fase 16).

---

## Le righe in dettaglio

### Fase 11.4, revisione completa dell'HUD (issue #8, comando di Vincenzo del 28/11/2026)
Tutto ciò che sta a schermo durante il gioco, nello stile della guida (nero, argento consumato, un solo accento, scritte
sobrie) e leggibile su ogni schermo. Nessuna informazione di oggi va tolta: se serve, si rappresenta meglio.
- Vita, stamina e respiro (oggi rombi rossi, barra verde, pallini azzurri): coerenti fra loro, stessa zona, stesso stile,
  stesse proporzioni; la perdita si deve vedere bene.
- In alto a sinistra ("Sogno 13", "Magia 2 Dardi 8 [Frecce 10]"): icone chiare col loro numero; l'arma scelta evidenziata
  con eleganza, non con le parentesi quadre.
- Tasti a schermo: dimensioni e posizioni riviste; niente testi tagliati; mai sopra nemici o oggetti importanti; icone al
  posto delle scritte se restano leggibili; trasparenza regolabile. Già fatti nella 0.1.45: "Frecce" scritto per intero e
  tasti quasi trasparenti con un nemico o il personaggio sotto.
- Scritta del bot in alto ("Bot livello 2 · partita (23) · premi pausa per fermarlo"): meno invadente, sempre chiara.
- Messaggi, didascalie e scritte del forziere: stesso stile, nessuna sovrapposizione.
- Leggibile ovunque: al buio, sott'acqua, nella nebbia, con luci forti, nei formati dei telefoni (1496x672 del Pixel).
  L'HUD non deve mai sparire sullo sfondo.
- Impostazioni (scheda Gioco o Accessibilità): dimensione e trasparenza di HUD e tasti, col ritorno ai valori consigliati;
  ogni chiave nuova ha la sua voce nel menu.
- Controllo: foto di tutto l'HUD in ogni situazione (vita piena e bassa, stamina, respiro sott'acqua, pozioni attive, armi
  diverse, bot acceso) e prova automatica (testi non tagliati, nessuna sovrapposizione, tasti dentro lo schermo).
- Alla fine: commento punto per punto nell'issue #8 e chiusura (il punto 2, magie imparate dagli NPC, è già nella 7.3).

### Fase 11.5, difetti dei rapporti e delle prove
Raccolti il 29/11/2026 dai rapporti del Pixel della 0.1.41 e della 0.1.49 e dalle compilazioni 48 e 49.
- Scatti di 130-148 ms a ogni cambio di stanza e di prova (in ogni fase del bot sulla 0.1.49) e all'avvio; avvio e cambio
  di qualità a 47 FPS medi. 0.1.52: 28 scatti su 40 erano a velo nero chiuso (ora contati a parte); quelli visibili del
  sotterraneo, del primo mimic e del primo bottino corretti preparando tutto all'avvio. Il costo di costruire una stanza
  intera in un colpo resta: lo risolve il caricamento a pezzi (fase 14.2). I cambi di qualità a raffica restano solo nella
  prova del bot.
- Navigatore del bot: punto di stacco corretto avanti e indietro (pavimento>p4 e pavimento>terrazza, ±18 px); 314
  passaggi falliti e 14 errori ripetuti in un giro della 0.1.49. 0.1.52: il navigatore tiene lo scarto che riesce di più e
  non conta gli errori causati dai colpi (prova automatica).
- Trappole della galleria prese troppo spesso dal bot (25 sulla 0.1.41; 8 colpi e 14 attese sulla 0.1.49): capire se
  sbaglia il bot o se pendolo e spuntoni non si leggono bene anche per chi gioca, e correggere la causa. 0.1.52: erano tutti
  spuntoni, presi combattendo sopra di essi; ora il bot ne esce prima che scattino (prova automatica).
- Morti impreviste del bot: mimic nella galleria (x 1531) e mago della cripta (x 654-670, due volte) sulla 0.1.49;
  scheletro veterano e mago fra x 740 e 760 sulla 0.1.41. 0.1.52: ferito, il bot si ripara da maghi e arcieri dove c'è un
  riparo (nella sala della cripta non c'è: pilastri solo disegnati, balconata che si attraversa); da riguardare col prossimo
  rapporto.
- Esiti mancati nella partita libera: "il forziere ridà le frecce finite" (0.1.41 e 0.1.49), "spinge la cassa giù dalla
  balconata" (0.1.49). 0.1.52: il forziere era giusto, il controllo pretendeva frecce anche a chi ne aveva (ora vale solo
  senza frecce); per la cassa il rapporto ora dice il perché (`perche_non_riusciti`): da leggere nel prossimo giro.
- ~~Evento "aggiornamento riuscito" vecchio nel rapporto~~: falso allarme, verificato il 29/11/2026 sul testo del rapporto
  (diceva 0.1.48 → 0.1.49, giusto; l'errore era nella prima lettura del rapporto).
- Prove instabili che fanno fallire la compilazione su GitHub: "colpi" e "sotterraneo" disturbate dai nemici (compilazione
  48 rilanciata). 0.1.52: dardi del ripiano presi dove cadono (la causa più frequente), raggio di sicurezza più ampio per
  le prove che si muovono in un'area larga.
- Da ricontrollare, perché sono stati difetti veri: nemici che camminano sul posto (0,5 s al massimo sulla 0.1.49, dentro
  il limite) e corpi sovrapposti (0 s).
- Strumenti di controllo che oggi stanno fuori dal repository e si perdono con la sessione (`sul_posto.gd`,
  `tremolio.gd`, `foto_punto.gd`, `foto_prova.gd`, `foto_avvio.sh`, `aspetti.gd`, `confronto.gd`, `figura.gd`,
  `sequenza2.gd`, `armonia/tavola.py`, `armonia/croma.py`, `neri.py`, `itch_dl.sh`): portarli in `strumenti/` e scriverli
  in `CLAUDE.md`, perché la revisione e la tavola di confronto di ogni versione li usano. Fatto il 29/11/2026: `strumenti/controllo/` (con `LEGGIMI.md`);
  `sul_posto.gd`, `tremolio.gd`, `foto_punto.gd` e `foto_avvio.sh` erano andati persi con le sessioni vecchie.
- Dalla 0.1.54 (fase 11.6): il bot affronta chi gli viene incontro prima di un enigma; colpi subiti per nemico battuto da
  circa 1,7 a 0,8, un sogno finito senza morti in una partita su due sul computer. Da guardare nei prossimi rapporti del
  Pixel e della Odin: `bot.partita.colpi_subiti` (chi colpisce e mentre fa cosa). Il ripiano in alto del sotterraneo
  ora si rompe da ogni lato (il tiro verso l'alto guardando il bordo usciva dal ripiano); se restasse intero, il
  dettaglio dell'ultimo tentativo è in `copertura.mancano`. Il bot principiante (memoria pulita) muore ancora 5-7 volte.
- Dai rapporti della Odin 0.1.53 e 0.1.54 (issue #12 e #14): saltatore in ronda che cammina sul posto 2 s nella galleria
  (2628, 352) sulla 0.1.53 (limite 1,5 s); FPS di `avvio` (42-45) e `qualita` (49) da capire (cambi di qualità o difetto);
  morti 8 e 6, sogno mai completato sulla Odin (quarta ondata non raggiunta); il 40% dei colpi subiti viene dalle sfere
  del mago, molti mentre il bot cammina o caccia; mancano `meccanismi/crollo1` e `mosse/presa`. Revisione di Gemini della
  0.1.54: ferite registrate nel momento del colpo (non ogni 15 fotogrammi), `_bersaglio_ora` rimesso anche se il
  combattimento si interrompe, `_resoconto_ferite` calcolato una volta sola.
- Le cinque foto del Pixel citate nell'issue #7 parte A non sono mai state trovate su Drive (i difetti sono stati corretti
  dalla descrizione e ora li controllano le prove automatiche): confrontarle col gioco quando Vincenzo le manda.

### Fase 11.3, partita reale completa del bot (issue #3)
Dopo le prove tecniche: dal titolo e da un sogno nuovo, senza scorciatoie né aiuti che un giocatore non ha; tutti i
nemici di tutte le ondate (e il mid boss quando ci sarà); esplora tutto (zone, sotterraneo, acqua, pareti, segreti,
strutture da rompere) e usa tutto (leve, piastre, forzieri e mimic, casse, bracieri, porte, pozioni, armi); finisce a
sogno completato o alla morte vera (e ricomincia come un giocatore). Il rapporto dice cosa ha visto, usato, saltato e
perché, blocchi, errori, FPS, tempo totale. Ciò che non raggiunge o non usa è un difetto da correggere e diventa una
riga nuova. Restano le regole: nemici mai in pausa, memoria mai cancellata, il bot non fa sempre le stesse azioni.

### Fase 11.6, ciò che la partita completa del bot non raggiunge (0.1.53)
Dalle partite complete della 0.1.53 sul computer (seme 4242, memoria pulita e memoria cresciuta):
- Il bot non arriva mai alla quarta ondata e non finisce un sogno: con la memoria pulita muore 6 volte in 25 minuti di gioco,
  con quella cresciuta 3 (uccisori: bestione, mago, scheletro). Capire se sbaglia il bot (ritirata, cura, schivate, scelta
  dei nemici da affrontare) o se l'equilibrio di nemici e ondate è troppo duro anche per chi gioca, e correggere la causa
  (confronto con Dead Cells e Hades: il primo livello si supera anche da principianti, la difficoltà cresce dopo).
- Ripiano di legno in alto nel sotterraneo: in metà delle partite due tentativi di romperlo (tiri verso l'alto) falliscono.
- Usate solo in alcune partite: alcune armi da mischia (bipenne, pugnale, mani nude), la parata con lo scudo, la presa della
  cassa, la lastra fragile "crollo1". In ogni partita completa il bot deve provare tutto almeno una volta.
- La cassa della balconata a volte resta in alto (x 2569) con un mago vicino: il perché ora è nel rapporto.
- Sulla Odin (issue #10) le morti del bot crescono di versione in versione mentre i nemici crescono con la memoria: 2 nella
  0.1.45, 3 nella 0.1.46, 6 nella 0.1.52 (0 controlli falliti, 0 errori del motore, 61,9 FPS medi). Stessa domanda: equilibrio
  o difetto.

### Fase 11.7, revisione esterna di Gemini (issue #9) e controlli sulla Odin (issue #10)
- La prova "archi e porte del muro hanno un pavimento sotto" ripete la condizione di `Stanza._porte_senza_pavimento` dopo che
  questa ha già cambiato in muro le porte sbagliate: non può fallire. Rifarla con una condizione indipendente (quante porte
  vengono cambiate e quali, prima della trasformazione; oppure il navigatore arriva davanti a ogni porta rimasta). Lezione
  in `CLAUDE.md`: una prova non ripete la logica del codice che controlla.
- `_bordi`, piattaforme, pilastri e lastre fragili creano 5-7 nodi ciascuno (ColorRect e Sprite2D) e la 0.1.49 ha aggiunto
  5 luci: disegnarli con un solo nodo per blocco o per stanza (`_draw()` o shader) e legare le luci nuove a
  `Dispositivo.profilo`; misurare FPS e fotogrammi peggiori prima e dopo (bot sul computer e rapporti) e scriverli nella nota.
- `Hud._su_armi`: con l'arma scarica crea un tween nuovo senza fermare il vecchio (colore che trema o resta rosso cambiando
  arma in fretta): tenere il riferimento e fermarlo, con un controllo in `test/prova.gd` (due cambi rapidi, alla fine bianco).
- Issue #11 (revisione di Gemini della 0.1.52): `_giro_delle_zone` senza controlli dopo gli await (stanza cambiata
  durante il giro) e navigatore che a parità non prova mai uno scarto nuovo. Fatti nella 0.1.55 con le prove automatiche.
- Fatto nella 0.1.55: rettangoli di bordi, contorni e ombre (`Rettangoli`, un nodo per livello di disegno) e maglie delle
  catene (un nodo per catena): stanza da 2176 a 1413 nodi, aspetto uguale (foto delle zone confrontate prima e dopo);
  luci dei pozzi e della vasca nel gruppo `Stanza.LUCI_ATMOSFERA`, spente con la luce di riempimento ("bassa").
- Odin: leggere i rapporti in `Odin2_report/NonNarrato`; riverificare Vulkan, figure in doppia definizione, bagliore, raggi,
  livello "ultra", plugin e tasti fisici del controller (con l'aiuto della chat di dialogo, che ha il connettore Odin).

### Fase 13.1, oggetti e arredi; armi e armature in mano
- Difetti segnalati come minori nella revisione della 0.1.48 e mai corretti: sarcofago ancora liscio; piattaforma del
  montacarichi che in basso entra nel pavimento; staffe degli stendardi troppo chiare e tutte uguali; libreria con libri
  tutti uguali; segni della tavoletta dei bracieri ancora troppo colorati; base della statua poco netta; dardi sulla
  mensola troppo scuri; chiodi delle assi troppo regolari; candele del lampadario spente; forzieri poco leggibili al buio;
  mattoni crepati da rifare nella texture del muro; zone del sotterraneo ancora vuote. In più (nota della 0.1.40): la
  freccia in volo è ancora a forme semplici e a 25 pixel non si distingue.
- Resto della fase 11.1: foto ingrandite di ogni arma e di ogni pezzo d'armatura in mano e indossato, fotogramma per
  fotogramma, guardate una per una, alla stessa scala del resto; prova automatica per ciò che si può misurare, con tolleranze dichiarate. Se una misura tocca
  il gioco (collisioni, salti, scavalchi, navigatore del bot) si corregge anche quello e si riprova tutto.

### Fase 10.1, atmosfera della stanza di prova; resto del punto 4
- Tinta d'accento per zona (cripta, galleria, sotterraneo), desaturazione dei colori del film, cenere e corvi, interfaccia
  e titolo in nero e argento (guida di stile, punto 10).
- Acqua del sotterraneo (revisione della 0.1.53): sotto il pelo il velo è così scuro che la vasca sembra un buco nero;
  serve luce fredda o riflessi nella fascia appena sotto il pelo, e un bordo di schiuma dove l'acqua tocca i muri.
- Resti della revisione della 0.1.56 (minori): libreria con ripiani mezzi vuoti e libri di toni troppo freddi; base delle
  statue che sembra una pozza invece di un piedistallo squadrato; un barile inclinato nel salone del tesoro (controllare
  se è fermo); azzurro e rosa della tavoletta dei bracieri da desaturare un po'; crepa del muro uguale in due posti
  (variarla); nel sotterraneo il ripiano di legno sopra l'acqua e le assi del pavimento sono troppo arancio e senza
  spigolo né ombra, e la luce calda sui conci dei blocchi fa una griglia arancio troppo forte; nel salone cassa e
  barile cadono sotto i tasti a schermo (i tasti sbiadiscono sopra i forzieri, non sopra casse e barili).
  Composizione, da rifare nel Mondo 1: muri vuoti nella torre e in fondo al sotterraneo, blocco di mattoni del
  salone, sosta del montacarichi in cima alla torre non allineata a un piano.
- Resti della revisione dei livelli costruiti (0.1.58, minori): sarcofago sul rialzo della sala delle colonne circa 10 px
  sopra la lastra; ripiano dell'ingresso della cripta dello stesso tono del muro, senza labbro né testata chiari; ghoul
  poco leggibile nella nebbia sul bordo della fossa; alone rosso squadrato sopra la testa di alcuni nemici (da rendere
  rotondo e morbido); grate del muro di fondo sotto i tasti a schermo; nella salita masse di mattoni piatte (composizione).
- Sfondi su più strati: oggi c'è uno strato `Parallax2D` lontano; controllare se basta o se servono più strati a
  profondità diverse, come Dead Cells. Nebbia e polvere in movimento dove mancano.

### Fase 10.2, figure
Posa in ginocchio appoggiato alla spada (rinascita, riposo, titolo), nemici che muoiono dissolvendosi in cenere o polvere,
luce di taglio più marcata sui bordi delle armature. Dalla revisione di armi e armature in mano della 0.1.56 (52 fogli, nessun difetto grave): scudo
torre chiaro da fermo e scuro in corsa; nell'ultimo fotogramma dell'attacco spadone e bipenne restano sul petto; i tre volti
(ladro, mago, cavaliere) quasi uguali e senza lineamenti leggibili; pelliccia del barbaro liscia e chiara; bracciali,
brache, giubba, maniche e gambali poco riconoscibili dalla base; "nessun copricapo" mostra ancora il cappuccio (il
cappuccio fa parte del mantello del viandante: da separare se si vuole la testa nuda); pugnale e bacchetta piccoli (misura
vera di 40 cm su un uomo di 1,8 m: lama schiarita, non ingrandita); corna dell'elmo cornuto piccole. Le figure dei boss e degli NPC vanno con i punti 8, 9 e 12.

### Fase 5.1, suoni veri
Pacchetti CC0 (per esempio Kenney) per colpi, passi, ossa, acqua, al posto di quelli fatti al computer; musica che segue
le azioni (tamburi sui colpi riusciti, suono grave quando si è quasi morti); stile della guida (bordoni, cori lontani,
campane, il silenzio come strumento). Mai Sonniss né file solo CC-BY. Musica come dati: per livello, per zona e per fase
dei boss (oggi tre strati fissi in `Suoni.STRATI`). Fonti: prima i pacchetti CC0 scaricabili davvero (Kenney,
OpenGameArt); Freesound senza account dà solo anteprime compresse: se servono i suoi file pieni si chiede a Vincenzo un
account o una chiave prima di partire.

### Fase 5.3, ambiente come arma
Trappole usate contro i nemici (spuntoni, lame, pavimenti che crollano: già li feriscono, completare), colpo critico al
nemico spinto in acqua, sugli spuntoni o giù da una piattaforma, torce che si spengono con colpi o acqua (al buio si vede
meno, nemici compresi).

### Fase 5.4, rifiniture
Accessibilità completa (daltonismo, sottotitoli dei suoni, mira assistita, velocità: c'è già in parte, completare) e una
modalità che aiuta, come in Hades (danni ricevuti ridotti che crescono a ogni morte, scelta in un solo posto: oggi ci sono
solo le voci sparse di Accessibilità);
adattamento al telefono senza scatti con calore o batteria bassa (c'è già: completare).

### Fase 6.1, quaderno di regole
Dal bot di Minecraft le regole scritte dopo ogni scontro ("contro questo giocatore la schivata a sinistra fallisce"),
rilette e usate la volta dopo; dal Nemesis System memoria personale, rancori, cicatrici, crescita. Un quaderno per ogni
personaggio, mai cancellato, unito alla `Memoria` di adesso. Senza eccezioni (issue #4): protagonista, nemici semplici,
mid boss, boss, boss segreti, il Sogno, il Dormiente e più avanti gli NPC, ognuno con la sua storia con chi gioca.

### Fase 6.2, nemici che si comportano da gruppo
Arciere indietro mentre lo scheletro blocca, mago che cura i feriti, paura (i deboli soli o feriti scappano e tornano con
rinforzi), osservatori che scappano a "riferire", rivalità (chi è stato abbandonato non protegge il compagno).

### Fase 6.3, nemesi più profonde
Prede che diventano predatori (chi ti uccide più volte sale di grado, cambia aspetto, diventa mini-boss con nome e
cicatrice), vendette su misura (arma che contrasta la tua, evita il fuoco se l'hai bruciato), ferite che restano
(protezione o meno uso della parte colpita, cicatrici visibili), leggende di chi gioca (dopo imprese rare alcuni nemici
scappano al primo sguardo).

### Fase 6.4, il protagonista impara
Contro i nemici battuti spesso colpisce un po' più forte e legge prima i loro attacchi; il gioco mostra, senza numeri,
quali mosse di chi gioca sono prevedibili.

### Fase 7.1, essenza e livelli
Obiettivo del punto 7: nemici intelligenti e duri, il gioco non si finisce alla prima partita, ma chi gioca cresce e
combatte alla pari.
- Essenza dai nemici (di più da nemesi e boss), livelli e punti in vita, forza, agilità, resistenza, mente.
- Alla morte restano livelli, statistiche, abilità, magie e miglioramenti fissi; si perdono pozioni, reliquie,
  potenziamenti temporanei ed essenza non spesa, che resta dove si è morti: ritrovata, si recupera tutta oppure si libera
  il fantasma del Non Narrato (forza in proporzione all'essenza, combatte con lo stile imparato dalle partite e dal bot, si
  può tenere da parte e chiamare dopo, per esempio contro il boss).
- Fantasmi delle partite passate (issue #1, idea D19, che rimanda alla parte C): sagoma pallida che si dissolve in
  polvere, come nella guida di stile.

### Fase 7.2, albero delle abilità
Rami guerriero, cacciatore con l'arco, mistico, acrobata, mescolabili; armi che si evolvono con l'uso (mosse nuove).

### Fase 7.3, oggetti, bottino, equilibrio
- Come si ottengono armi e armature (scelta di Claude, che Vincenzo può cambiare): si trovano nel sogno (forzieri, nemici
  forti, mercanti) e una volta portate al rifugio restano sbloccate per sempre, come i progetti di Dead Cells; nel sogno si
  usa ciò che si è trovato; la pagina "aspetto" del menu resta libera per l'aspetto di ciò che è già sbloccato (oggi lascia
  scegliere tutto: con gli effetti romperebbe la crescita).
- Armature ed elmi con effetti sul combattimento (dal 25/11/2026 sono solo aspetto) e più armature ed elmi dai pacchi CC0
  verificati; armi e armature migliorate coi materiali dei nemici; effetti (fuoco, sanguinamento, veleno); magie trovate o
  imparate dagli NPC (issue #8) che crescono con l'uso; reliquie a scelta che cambiano le regole del sogno (Hades); altari
  del patto (vita massima in cambio di un potere forte).
- Ognuno lascia qualcosa (issue #4): nemici deboli sempre un po' di essenza (pozioni, munizioni e oggetti restano ai
  nemici forti, come dalla 0.1.19); mid boss essenza, materiali per armi e armature e una reliquia del suo tema (le Sirene:
  amuleto che confonde i nemici); boss del mondo tanta essenza, un'arma o armatura unica della sua leggenda, una magia
  nuova e il sigillo rotto; boss segreti un oggetto leggendario unico, più forte di tutto il resto, e una pagina segreta
  del diario sul Dormiente; il Sogno e il Dormiente il finale (il Dormiente anche qualcosa per la partita dopo: modalità
  più difficile o aspetto speciale); le nemesi più della loro versione normale, e meglio quanto più tornano e crescono.
- Equilibrio: più si cresce, più i nemici si adattano; il gioco non diventa mai facile, ma la crescita si sente.

### Fase 8.1, La Penitenza
Mid boss alla fine della quarta ondata (issue #4): un cavaliere in ginocchio che non ha mai finito la sua leggenda,
riflesso del Non Narrato. Nella stanza di prova c'è solo lui.

### Fase 8.2, segreti
Un esempio del sistema dei boss segreti (un frammento di sigillo nascosto con il suo indizio e una porta segreta che si
accende), mappa dei segreti che si disegna esplorando e segna i muri sospetti, stanze sfida (a tempo, senza danni, solo
con l'arco) con ricompense rare. Quando si tocca la stanza di prova per 8.1-8.3 si correggono anche lì i difetti di
composizione della fase 13.2.

### Fase 8.3, il sogno
Statistiche di fine sogno (come sei morto, chi ti ha ucciso, cosa hanno imparato i nemici), diario del Non Narrato che si
scrive da solo, meteo dei sogni (nebbia, pioggia, sangue, silenzio), il Dormiente che si agita (più resti, più il mondo
trema e arrivano nemici strani), bot spettatore (replica accelerata con le scritte delle sue decisioni).

### Fase 9.0, testi e storia
Decisioni del 25/11/2026: narrativa nuova creata da zero, tono lovecraftiano, niente doppiaggio (i dialoghi si leggono,
restano versi, suoni ed effetti), finale a scelta. Riquadro dei dialoghi e delle scritte nello stile dell'interfaccia,
versi e suoni al posto delle voci, introduzione del Non Narrato (l'ultima leggenda mai finita, che prende forma nei sogni
del Dormiente e rinasce a ogni morte) e del Dormiente (il male più grande tenuto addormentato dalle leggende), frammenti
della storia e indizi scritti. Serve al Mondo 1 (Glauco, "si racconta che", indizi dei frammenti). Il finale a scelta
arriva con Il Sogno e Il Dormiente (fase 9.5).

### Fase 9.1, struttura della partita
Lo scheletro che ogni mondo usa, provato con la stanza di prova divisa in livelli. Salvataggi che passano da una versione
all'altra: oggi `Partita.VERSIONE` scarta i file diversi; essenza, reliquie, mappa e sigilli cambieranno il formato più
volte, quindi serve la conversione dei vecchi salvataggi, provata in `test/prova.gd`. livelli in fila con un'uscita (porta o
passaggio) che porta al successivo; passaggio fra livelli e fra mondi (velo, caricamento senza scatti, la memoria dei
nemici che segue); salvataggio a metà mondo (si riprende dal livello raggiunto); mid boss alla fine di ogni livello e boss
alla fine del mondo come "porte" da superare; schermata di passaggio col nome del livello. Da decidere con Vincenzo prima
di partire, perché non è scritto da nessuna parte: livelli fatti a mano (come Blasphemous) o stanze messe insieme a caso a
ogni sogno da pezzi fatti a mano (come Dead Cells). Decisione di Vincenzo (29/11/2026): la via di mezzo. Ogni livello
ha il suo tema e le sue stanze fatte a mano (le stanze di un livello non finiscono mai in un altro livello o mondo); a ogni
sogno si mescolano solo dentro lo stesso livello, lungo una traccia fissa: ingresso, stanze dei frammenti, mid boss, boss e
passaggi della storia restano sempre al loro posto, cambia ciò che sta in mezzo (fase 14.1).

### Fase 9.2, sistema dei boss
Su La Penitenza (8.1); il boss di prova esiste solo nelle prove automatiche, perché nella stanza di prova c'è solo La
Penitenza (issue #4). Fasi con cambio di comportamento, barra della vita del boss nell'HUD, nome col
concetto (virtù → vizio, "Colapesce, la Schiavitù"), sigillo che si rompe alla vittoria e resta nel salvataggio, boss
preparati (leggono il quaderno dei nemici del loro mondo, fase 6.1), alleanze (un boss segreto lasciato in vita compare
nello scontro dopo), ricompense per grado (fase 7.3), regole di combattimento per il telefono del punto 12.

### Fase 9.3, boss segreti completi
Il sistema intero (8.2 ne fa solo un esempio): tre frammenti per mondo con il loro indizio scritto (dietro un muro da
rompere, in un passaggio sommerso o in cima a una parete, in fondo a una stanza sfida), porta sigillata visibile
nell'arena del boss con un simbolo che si accende a ogni frammento, area segreta che si apre con tre frammenti dopo il
boss, un boss segreto di prova (solo nelle prove automatiche, come sopra), pagina segreta del diario. Il conto dei sei boss segreti apre il finale vero.

### Fase 9.4, NPC con memoria
Un NPC di prova nella stanza (figura velata e calda come vuole la guida di stile, dialoghi della 9.0, quaderno della 6.1):
mercante coi prezzi che cambiano se torni spesso, una missione che sa se l'hai tradito, un NPC salvato che aiuta contro un
boss, voci di corridoio su chi ti dà la caccia (le nemesi), mercante della nemesi che vende informazioni, magie insegnate
(fase 7.3).

### Fase 9.5, finali, difficoltà, salvataggio nel cloud
Scheletro dei due finali: Il Sogno (finale normale, dopo i sei sigilli) e Il Dormiente (finale vero, dopo i sei boss
segreti), con la scelta del finale (decisione del 25/11/2026) e i titoli di coda; modalità più difficile e aspetto speciale
per la partita dopo (ricompensa del Dormiente, fase 7.3); predisposizione del salvataggio nel cloud fra dispositivi (solo il
formato e il punto d'aggancio, niente server).

### Punti 14 e 15, scheletro tecnico, di genere e basi chieste dal Mondo 1
Vedi i punti 14 e 15 più sotto.

### Fase 13.2, composizione; poi Fase 12.1, base del Mondo 1
- 13.2 (rimandata al Mondo 1 da Vincenzo il 29/11/2026, quando ha scelto di pubblicare la 0.1.49): muri e pilastri che
  scendono dalla volta sopra i passaggi; cunicolo basso sotto la terrazza; lesene del muro di fondo poco leggibili; pareti
  grandi e vuote; raggi di luce dall'alto senza una finestra in vista; acqua con i bordi dritti. Prima della 12.1 diventano
  regole scritte e controlli automatici in `test/prova.gd` per ogni stanza nuova.
- 12.1: vedi il punto 12 più sotto (Cariddi, accento, nemici deboli, grafica).

### Fasi 12.2-12.6, livelli, mid boss e boss del Mondo 1
Vedi il punto 12 più sotto.

### Punto 9 dopo il Mondo 1
Vedi il punto 9 più sotto: i contenuti degli altri mondi, sulle basi già pronte. Ogni parte parte solo col sì di
Vincenzo.

### Nome definitivo e Play Store
Nomi del gioco e del repository oggi provvisori (decisione del 25/11/2026). Requisiti nella fase 16 più sotto.

---

## 12. Mondo 1, "Lo Stretto sommerso" (issue #7 parte B, comando di Vincenzo del 28/11/2026)
Si costruisce davvero solo questo mondo; gli altri cinque restano progetti (punto 9). Parte per ultimo, dopo tutte le basi (righe 1-44). **Il
progetto completo è in `docs/mondo1_progetto.md`** (copia fedele dell'issue #7 parte B): ogni fase si fa su quel testo,
punto per punto (Cariddi Fame → Voracità, atmosfera di ogni livello, Camera della Morte, le tre Sirene con lira, flauto e
voce, segnali e tintinnii di Colapesce, fasi dell'Olandese, comportamenti e virtù → vizio dei nemici deboli, effetti di
ogni reliquia, Glauco guida o mercante, esempi di boss da evitare, suoni con autori e licenze, grafica). Qui sotto c'è
solo il riassunto per fasi: se un dettaglio manca qui, vale quel file. Testi scritti da zero; protetti e da non copiare né
citare per nome: Calvino, D'Arrigo, Maria Costa, registrazioni di Lomax e Carpitella, Pirati dei Caraibi, One Piece. Il
terremoto del 1908 solo come atmosfera di lutto, niente vittime riconoscibili.
- Fase 12.1, base del mondo: Cariddi come motore dell'acqua (tre respiri per ciclo che alzano e abbassano l'acqua in tutto
  il mondo, con avviso chiaro e sacche d'aria; nel livello del boss e nell'area segreta diventa un gorgo vivente da
  evitare), accento azzurro abisso, nemici deboli (annegati con le reti, mirmidoni-pesce spada, rais e tonnaroti spettrali:
  il rais comanda gli altri e va battuto per primo, i tonnaroti chiudono le porte; Marabbecca delle cisterne, che si
  presenta con "si racconta che"; pesci abissali con la lanterna, granchi di ossa, meduse, marinai fantasma), essenza dai
  nemici deboli, il mimic che cambia aspetto col mondo. Grafica dai pacchi CC0 Kenney Pirate/Watercraft Kit e Quaternius
  Pirate Kit (licenze ricontrollate prima di usarli); coralli e meduse da OpenGameArt CC0 o fatti con forme semplici e
  shader luminoso. Segni delle stanze segrete: "le lenticchie che affiorano" per quelle sommerse, il grande fico sullo
  scoglio di Cariddi.
- Fase 12.2, livello 1 "Messina delle 5:20" (la terra trema, poi l'onda: "quando trema, salgo"; frammento della colonna
  sana dietro un muro da rompere) e mid boss **Le Sirene** (tre sorelle donne-uccello velate, entrata scaglionata; si
  resiste alla trazione tenendo un tasto "àncora" e resistere le stordisce; reliquia "La Cera di Ulisse").
- Fase 12.3, livello 2 "La riva del miraggio" (piattaforme vere e finte: solo le vere si specchiano; frammento nel
  passaggio sommerso sotto un palazzo-miraggio) e mid boss **Fata Morgana** (tre sassi che segnano le piattaforme vere;
  copie di lei, solo la vera ha il riflesso nell'acqua; la piazza di cristallo che si frantuma fra le fasi; "il rifiuto di
  Ruggero"; reliquia "Il Sasso di Morgana").
- Fase 12.4, livello 3 "Chianalea e la Rupe" (marea nei vicoli, faro a intervalli; frammento nella "Camera della Morte",
  stanza sfida della tonnara) e mid boss **Scilla** (Innocenza → Ferocia, grotta verticale; teste che ringhiano prima del
  morso e mai fuori schermo; le sei teste sono sei vittime e tagliandone una si libera un marinaio fantasma; una testa che
  manca il morso resta fuori ed è la finestra per colpirla; Glauco NPC).
- Fase 12.5, livello del boss "Sotto Capo Peloro" (colonna sana, scheggiata, rotta che brucia) e boss **Colapesce** (il
  ritmo: coppa, corona, anello; il peso: cambio di spalla; l'abisso: fuoco rosso e sacche d'aria; il colpo finale lo
  libera; lascia "La Coppa di Federico" o "La Spalla di Cola", una magia d'acqua, una pagina del diario e il primo sigillo).
- Fase 12.6, area segreta "Il gorgo di Cariddi" e boss segreto **L'Olandese Volante** (ponte che beccheggia a ritmo
  regolare, il giuramento che ferma il tempo, duello sull'albero maestro; lascia "Il Giuramento del Capo" e una pagina
  segreta del diario).
- La cantilena dei pescatori calma i mirmidoni (meccanica dell'issue #7, B6): va fatta con la 12.1.
- Suoni e musica originali (idee: cialoma della tonnara, marranzano, bordone di zampogna, cantilena dei pescatori di pesce
  spada da Pitrè); suoni CC0 verificati uno per uno (elenco nell'issue #7); mai Sonniss né solo CC-BY.
- Regole di combattimento per il telefono (valgono per ogni boss): ogni attacco con segnale visivo e suono propri, segnali
  lunghi (circa mezzo secondo) al centro o in alto lontano dai pollici, mai più di due minacce attive, niente colpi
  impossibili da evitare né fasi lunghe senza poter colpire, acqua che sale sempre avvisata con una sacca d'aria, solo
  azioni a un tocco, punti di ripresa fra le fasi lunghe, la nemesi anticipa la schivata preferita sempre con un segnale.
- Ogni stanza del mondo: riferimenti raccolti prima (regola dell'issue #7), regole della 13.2, revisione da critico.

## 9. Progetto dei mondi, dei boss e degli NPC (issue #4 del 28/11/2026, che precisa e sostituisce l'issue #1)
I sistemi (struttura della partita, boss, boss segreti, NPC, finali) si fanno prima del Mondo 1 (fasi 9.1-9.5); i contenuti
degli altri mondi dopo il Mondo 1 e solo col sì di Vincenzo punto per punto, un mondo alla volta.
- Struttura: **6 mondi**, ognuno con un ambiente diverso; ambiente, nemici, suoni e colori rispecchiano il suo boss. Ogni
  mondo ha **3 livelli e un livello del boss**; ogni livello finisce con un **mid boss** (3 per mondo, 18 in tutto). Ogni
  boss sconfitto rompe un **sigillo** (6). Più avanti si possono aggiungere livelli (Vincenzo aveva pensato a 6 per mondo:
  36 mid boss diversi sarebbero troppi da curare bene e la partita di un roguelike deve restare corta).
- Boss e mid boss sono leggende e folklore, italiani e stranieri, corrotti dal Dormiente: ognuno passa da una **virtù** a
  un **vizio** e si presenta anche col nome del concetto ("Colapesce, la Schiavitù"). Aspetto e combattimento: guida di
  stile (punto 10).
- Mondi, mid boss e boss (virtù → vizio):
  1. **Lo Stretto sommerso** (acqua, nuoto, relitti): Le Sirene (Consolazione → Inganno), Fata Morgana (Speranza →
     Illusione), Scilla (Protezione → Ferocia); boss **Colapesce** (Dovere → Schiavitù).
  2. **Il Bosco che non finisce** (alberi, nebbia, sentieri che cambiano): Il Linchetto (Gioco → Tormento), Il Leshy
     (Custodia → Smarrimento), Il Lupo Mannaro (Forza → Furia); boss **Baba Jaga** (Saggezza → Fame).
  3. **La Città dei vicoli** (case, tetti, sotterranei di Napoli): La Bella 'Mbriana (Protezione → Gelosia), La Befana
     (Generosità → Rapina), Krampus (Giustizia → Crudeltà); boss **Il Munaciello** (Fortuna → Inganno).
  4. **I Castelli caduti** (rovine, sale vuote, fantasmi): Azzurrina (Innocenza → Rancore), La Banshee (Avvertimento →
     Silenzio), Il Dullahan (Messaggero → Condanna); boss **La Dama Bianca** (Fedeltà → Rimpianto).
  5. **La Notte delle streghe** (Benevento, noce delle janare, buio): La Janara (Guarigione → Maleficio), Il Babau (Monito
     → Paura), La Lamia (Bellezza → Invidia); boss **La Llorona** (Amore materno → Vendetta).
  6. **Le Miniere d'oro** (caverne, cristalli, tesori): Il Salvanel (Insegnamento → Beffa), I Coboldi (Lavoro → Avarizia),
     Pietro Barliario (Conoscenza → Ego); boss **Fáfnir** (Custodia → Avidità).
- Fuori dai mondi: final boss **Il Sogno** (il Dormiente visto attraverso i suoi incubi: finale normale); secret final
  boss **Il Dormiente**, sveglio (finale vero), che si apre battendo tutti e 6 i boss segreti. Finale a scelta (decisione
  del 25/11/2026).
- Modello di boss completo, **Colapesce, la Schiavitù**: regge per sempre la colonna della Sicilia, e il Dormiente l'ha
  riscritto (non per amore ma perché non sa più fare altro). Aspetto: altissimo, nero e consumato dal sale, colonna
  spezzata legata alla schiena, maschera di corallo spaccata, un solo accento azzurro abisso. Arena: cripta allagata a
  metà, acqua che sale e scende (nuoto, respiro, pilastri da scalare). Fasi: "Il ritmo" (attacchi a tempi perfetti),
  "Il peso" (posa la colonna e il soffitto crolla), "L'abisso" (arena allagata, si combatte sott'acqua). Nemesi: se schivi
  sempre uguale cambia il ritmo proprio lì; se l'hai battuto in acqua, alla rivincita tiene l'acqua bassa. Ricompensa:
  "la Colonna" (arma pesantissima che spezza le difese) e una pagina del diario.
- Boss segreti, uno per mondo: in ognuno dei 3 livelli una stanza segreta con un **frammento di sigillo** (livello 1
  dietro un muro da rompere, livello 2 in un passaggio sommerso o in cima a una parete da scalare, livello 3 in fondo a una
  stanza sfida), ognuno con un indizio scritto (filastrocca o leggenda). La porta del boss segreto sta nell'arena del boss
  del mondo, sigillata e visibile dal primo scontro; a ogni frammento si accende un simbolo; con 3 frammenti, battuto il
  boss del mondo, porta a un'area segreta in fondo al mondo. Sono leggende più oscure del boss del loro mondo: L'Olandese
  Volante (Ritorno → Ossessione), Il Re degli Elfi (Richiamo → Rapimento), Il Golem (Difesa → Distruzione), Il Re
  Pescatore (Custodia → Rovina), La Masca (Saggezza → Malocchio), Re Laurino (Bellezza → Rancore), nell'ordine dei mondi.
- Boss preparati (leggono le regole imparate dai nemici del loro mondo), alleanze fra boss (un boss segreto lasciato in
  vita compare nello scontro del mondo dopo).
- NPC con memoria: mercanti (prezzi che cambiano se torni spesso), missioni (sanno se li hai traditi), NPC salvati che
  aiutano contro un boss, voci di corridoio su chi ti dà la caccia, mercante della nemesi che vende informazioni, magie
  insegnate (fase 7.3).
- Salvataggio nel cloud fra dispositivi: per ora solo predisposizione (Odin esclusa dalle prove dal 30/11/2026).

## 10. Guida di stile (issue #2, decisione di Vincenzo del 28/11/2026)
Riferimento: 52 brevi clip dark fantasy mandate da Vincenzo (non nel repository e mai da mettere: sono di altri). Solo
ispirazione: niente copie, niente personaggi riconoscibili. Vale per tutto, dal punto 5 in poi.
- Cosa hanno in comune: quasi in bianco e nero (34 su 52) o con un solo colore dominante (blu notte, arancio di fuoco,
  qualche fiamma verde malata o rosa); buio quasi totale, contrasto forte, luce di taglio sui bordi dell'armatura, figure
  lette dalla sagoma; movimento lento e solenne (mantelli, capelli, cenere, neve, braci, corvi); tono sacro e decaduto,
  lutto, penitenza, regalità corrotta, silenzio.
- Nel gioco (pixel art a circa 640x360: si traducono colori, sagome e luce, non il fotorealismo):
  - ambienti: base grigia desaturata e un solo colore d'accento per zona o per meteo dei sogni (blu notte, arancio fuoco,
    verde malato per il Dormiente); nebbia a strati, rovine, campi di spade conficcate, corvi, cenere che cade;
  - protagonista: armatura scura e logora con mantello, sagoma leggibile, luce di taglio dalle normali; posa in ginocchio
    appoggiato alla spada per la rinascita, il riposo e la schermata iniziale;
  - bot: stesso stile del protagonista; come fantasma (dell'essenza, delle partite passate) sagoma pallida che si dissolve
    in polvere;
  - nemici: cavalieri caduti in armatura pesante e figure incappucciate; morendo si dissolvono in cenere o polvere;
  - boss, mid boss e boss segreti ("leggende corrotte"): corone di spine o di punte, maschere di pietra spaccata, aureole
    spezzate, fiamme di colore innaturale (verde, rosa);
  - NPC: figure velate o incappucciate, penitenti e pellegrini, sagome tranquille e palette più calda (una candela, una
    lanterna) per distinguerli dai nemici;
  - interfaccia e titolo: nero, argento consumato, un solo colore d'accento, scritte sobrie;
  - suoni e musica: bordoni gravi, cori lontani, campane, archi bassi, metallo che stride, vento, braci; il silenzio come
    strumento (la musica sparisce prima dei momenti forti); solo CC0 o generato nel codice;
  - particelle: cenere, braci, neve, corvi, polvere di dissoluzione, legate a `Dispositivo.profilo`.
- Fasi: 10.1 e 10.2.
- Controllo: a ogni versione grafica, foto confrontate con questa guida (vedi `CLAUDE.md`, controllo da giocatore).

---

## Fatto (archivio)

- **1. Ombre giuste, senza coni neri** — 0.1.31 (corpi) e 0.1.32 (muri e pilastri). Ombre corte e sfumate dai piedi,
  dalla parte opposta alla torcia, più deboli lontano dalla luce; niente coni neri dalle torce (dalla 0.1.28 erano state
  tolte: errore).
- **2. Regola "si corregge il difetto, non si toglie ciò che funziona"** — scritta in `CLAUDE.md` il 27/11/2026 e
  rispettata (0.1.32): prima di togliere qualcosa ci si chiede se il problema è la cosa o il difetto, e si confronta con
  Dead Cells e Blasphemous.
- **3. Movimenti fluidi e naturali per tutti** — 0.1.34 (lavoro della 0.1.33): animazioni ad almeno 24 fotogrammi al
  secondo, corsa e camminata al passo, salto ad arco con sospensione in cima, spigoli scansati, inclinazione nello slancio
  e nella frenata, issata dal bordo, nemici che partono e frenano senza scatti. 0.1.35: arrampicata con un ciclo vero
  (mano e piede opposti, spinta a ogni presa, mani ferme sulla roccia), pose di passaggio fra tutte le azioni, mezzo giro
  di personaggio e nemici, slancio e schiacciamento nei salti, nuoto al passo.
- **4. Grafica di qualità più alta** (resta la fase 10.1) — 0.1.36: bagliore di fiamme e magie, raggi di luce con la
  polvere, colori del film, livello "ultra". 0.1.37: figure in doppia definizione, mondo disegnato al doppio, fogli
  ritagliati. Decisione di Vincenzo (27/11/2026): stile Quaternius con proporzioni vere per tutto il gioco, coerente e
  omogeneo, con la libreria più ampia possibile. 0.1.38: il Non Narrato col corpo Quaternius, vestiti modulari, mantelli,
  animazioni UAL (archivi gratuiti di motion capture) e KayKit adattate. 0.1.39: i nemici con gli stessi pezzi e le stesse
  animazioni. 0.1.40: armi, scudi, elmi, pozioni, pipistrello e munizioni dalle fonti CC0 verificate. 0.1.41: ambienti e
  arredi. 0.1.47 e 0.1.48: grate, spuntoni e sega del pendolo coi materiali da cripta e i modelli veri.
- **Spada capovolta** (issue #1, priorità) — 0.1.42: verso della punta scritto per ogni arma e prova automatica di armi e
  armature.
- **5.2 Colpi** — 0.1.43: parata al momento giusto, colpi caricati, deviazione, esecuzioni sugli storditi, schizzi e
  scintille per materiale, barcollare secondo l'arma, vibrazione a ritmi, telecamera da regista.
- **Errore Vulkan "Attempted to free invalid ID"** — 0.1.44.
- **11.0 Difetti visti sul Pixel con la 0.1.43** (issue #7 parte A) — 0.1.45: rettangoli neri (sagome in primo piano
  corrette, non tolte), oggetti sovrapposti o sospesi, tasto "Frecc", tasti sopra i nemici; foto di ogni zona a 1496x672
  e prove automatiche.
- **11.1 Proporzioni** — 0.1.45: scala unica (25 pixel per metro) e prova automatica (resta la parte di armi e armature,
  fase 13.1).
- **11.2 Armonia** — 0.1.46: doppia definizione per tutto, colori dei nemici di nuovo applicati, legno, edera, statua,
  stendardi e ossa nella stessa famiglia, prova automatica; tavola di confronto a ogni versione grafica.
- **Difetti visti con la 0.1.46 sulla Odin** — 0.1.47: leva e trappole fuori stile, sovrapposizioni di statua, scudo,
  stendardi ed edera, muro rotto a macchia, toppe di mattoncini.
- **Revisione da critico, oggetti e meccanismi** — 0.1.48; **muri, luce e acqua** — 0.1.49 (i resti sono le fasi 13.1 e
  13.2).
- **Rapporti letti a ogni versione** — regola in `CLAUDE.md` dal 28/11/2026.
- **Valutati e scartati** (29/11/2026): `TinyRealms_ForestMapKit_Godot` sulla cartella Drive degli APK (mappe di bosco
  viste dall'alto, persona di 63 pixel, nessuna licenza scritta: non va bene per un gioco visto di lato e non si può
  mettere in un repository pubblico); `claude_installa.txt` (registro dell'installazione di Claude Code, non riguarda il
  gioco); repository `NonNarrato-rapporti` vuoto.
- **Decisioni del 26/11/2026** (impostazioni a linguette, aggiornamento dentro l'app, platform completo, stamina e
  respiro, bottino, forzieri e mimic) — 0.1.17-0.1.19.

## 14. Scheletro tecnico e di genere (cercato da Claude il 29/11/2026, prima del Mondo 1)
Vincenzo (29/11/2026): prima del primo mondo lo scheletro del gioco dev'essere pronto, e i punti non li deve nominare lui.
Sono le parti che un gioco come Dead Cells, Blasphemous o Hades ha e che qui non c'erano da nessuna parte. Se Vincenzo
non ne vuole una, la si toglie da qui.
- Fase 14.1, livelli come dati: oggi la stanza di prova è scritta tutta in `stanza.gd`. Anche i limiti della telecamera
  vanno nei dati della stanza (arene verticali, nemici e boss mai fuori schermo; oggi `_zona_telecamera` è scritta a mano). Serve un formato di livello (pezzi di
  stanza con uscite, nemici, oggetti, meccanismi, segreti) e un costruttore che li mette insieme a ogni sogno col seme del
  sogno, con le stanze fisse dove servono (frammenti, mid boss, boss). Il navigatore del bot (`Stanza.superfici()`), le
  foto delle zone, le prove di disposizione e la partita del bot devono funzionare su qualunque livello costruito così.
- Fase 14.2, livelli grandi senza scatti: un livello è molte volte la stanza di prova. Caricamento a pezzi mentre si
  avanza, oggetti e nemici riusati invece di crearne di nuovi, luci, ombre e nemici attivi solo vicino a chi gioca, tutto
  legato a `Dispositivo.profilo`; misura degli FPS nel rapporto per ogni pezzo (aiuta anche gli scatti della 11.5).
- Fase 14.3, punti di riposo e rinascita: una fiasca di cura che si ricarica agli altari (come Dead Cells e Blasphemous:
  oggi ci sono solo le pozioni lasciate dai nemici, che restano); altari (stile della guida: penitenza, candele) dove si recupera, si salva e si
  sceglie dove ripartire; scorciatoie che si aprono da un lato e restano aperte; dove si rinasce dopo la morte (inizio del
  mondo o rifugio) e cosa resta, legato alla fase 7.1.
- Fase 14.4, rifugio fra un sogno e l'altro: il posto dove si torna dopo una morte o un mondo finito, dove si spende
  l'essenza (7.1; scelta di Claude: l'essenza fa crescere, le monete trovate nel sogno pagano i mercanti e si perdono alla
  morte), si sceglie l'albero delle abilità (7.2), si incontrano gli NPC salvati (9.4), si guarda il diario e si
  sceglie il mondo da cui ripartire.
- Fase 14.5, mappa e schermate: mappa del mondo che si disegna esplorando (comprende la mappa dei segreti della 8.2),
  schermata di pausa con mappa, inventario di reliquie, magie e oggetti (serve alla 7.3), diario (8.3) e bestiario dei
  nemici (cosa sai di ognuno, nemesi comprese, con le loro cicatrici).
- Fase 14.6, primo avvio: chi gioca per la prima volta impara i comandi giocando, nella prima stanza, senza testi lunghi;
  suggerimenti brevi che spariscono quando la mossa è stata usata; si possono riaccendere dalle impostazioni.
- Fase 14.7, rifiniture di sistema: comandi riassegnabili per tastiera e controller (ogni azione, col ritorno ai
  predefiniti), tasti a schermo che chi gioca può spostare e ingrandire uno per uno (come Dead Cells sul telefono), licenze
  e riconoscimenti dentro il gioco (la licenza di Godot e delle sue librerie va mostrata per forza; crediti dei pacchetti
  CC0), più posti di salvataggio, statistiche e traguardi senza rete, lingua inglese oltre all'italiano (tutti i
  testi in un file solo, così si traducono).

## 15. Basi chieste dal Mondo 1 e dal genere (controllo separato del 29/11/2026)
Un revisore separato (Opus, impegno alto) ha confrontato ogni meccanica di `docs/mondo1_progetto.md`, i giochi del genere
(Dead Cells, Blasphemous, Hades, Hollow Knight) e le decisioni di Vincenzo con il piano. Ogni meccanica del Mondo 1 diventa
prima un sistema generico, provato nella stanza di prova e coperto dal bot e da `test/prova.gd`.
- Fase 15.1, acqua che sale e scende: un solo sistema per tutto il livello (oggi `acqua.gd` fa solo vasche ferme,
  `Stanza.ACQUE`): avviso prima (risacca, segno sulla parete), sacche d'aria, passaggi che si aprono e si chiudono, un
  "pericolo che sale" che può anche ferire (il fuoco rosso di Colapesce); il navigatore del bot capisce le superfici che
  cambiano. Lo usano Cariddi, l'onda del livello 1, la marea del livello 3, le arene di Sirene, Colapesce e Olandese.
- Fase 15.2, forze esterne e tasto "àncora": trazione, corrente, gorgo, rete che trascina sott'acqua; un'azione nuova da
  tenere premuta (tasto a schermo, tasto del controller, tastiera) che resiste. Lo usano Sirene, annegati con le reti, gorgo.
- Fase 15.3, effetti di stato su chi gioca: trascinato, confuso, rallentato, tempo fermato; tipi di danno (schiacciamento,
  annegamento, fuoco) e resistenze; rinascita una volta per partita (il Giuramento del Capo) con l'aggancio nella morte.
  Lo usano la Cera di Ulisse, la Spalla di Cola, il giuramento dell'Olandese, le reti.
- Fase 15.4, combattere in ogni stato: oggi si attacca solo da fermi o camminando (`giocatore.gd`); servono colpi e tiri
  mentre si nuota e mentre si è aggrappati, con le loro animazioni, e il bot che li usa. Lo usano Colapesce (fase sott'acqua),
  Scilla (teste colpite dalla parete), il duello sull'albero maestro.
- Fase 15.5, nemici come dati: oggi `nemico.gd` ha 53 rami "se è questo tipo" scritti a mano; il Mondo 1 porta circa nove
  tipi nuovi. Comportamenti da comporre: nuotare, sbucare da un buco, caricare in linea retta, lanciare una rete, fare da
  capo che comanda gli altri, chiudere le porte, volare. Ogni attacco, anche dei nemici normali, ha un segnale proprio
  (regola del punto 12 estesa a tutti). Memoria, veterani e nemesi restano validi (stessi nomi dei tipi).
  Issue #16 (Vincenzo, 29/11/2026): ogni nemico umanoide ha un moveset preso dalla raccolta del Non Narrato (schivata,
  rotolata, salto, scatto, parata; colpi dei gruppi di mosse dell'arma; arrampicarsi, aggrapparsi, nuotare per il Mondo 1)
  più una mossa firma per tipo; all'inizio solo le mosse di oggi, le altre si sbloccano con la crescita (livello del
  veterano, ondate, capacità delle nemesi) e l'intelligenza sceglie quelle che hanno funzionato (`Memoria` tattiche);
  tetto per tipo (semplici pochi, bestione e boss di più). A tappe (10a-10e) per poter tornare indietro di una sola tappa.
- Fase 15.6, creature non umane e figure grandi: il manichino è umano e il pipistrello ha mostrato che le animazioni
  importate possono non funzionare. Serve una strada provata per pesci, granchi, meduse, tentacoli, donne-uccello e per
  figure grandi o fatte di più pezzi (un gigante, sei teste), con le fonti CC0 cercate prima (dieci giri di Ricerca).
- Fase 15.7, proiettili con comportamenti: arco con rimbalzo, ritorno come un boomerang, piccoli che passano nelle
  fessure, lenti; armi da lancio che tornano in mano (la Coppa di Federico). Oggi `proiettile.gd` non li ha.
- Fase 15.8, eventi di livello: terremoto con detriti che cadono e soffitti che crollano, luce che passa a tempo (il faro)
  e mostra i nemici, ponte che beccheggia a ritmo con l'onda annunciata. La 8.3 ("il mondo trema") è solo atmosfera.
- Fase 15.9, riflessi e finti: le cose vere si riflettono nell'acqua, i miraggi no; piattaforme, muri e figure finte;
  un oggetto che per qualche secondo mostra ciò che è finto (il Sasso di Morgana).
- Fase 15.10, arene e ondate: porte che si chiudono finché non si vince, stanze a ondate, una camera che si stringe, porte
  chiuse dai nemici. Le usano ogni mid boss, la Camera della Morte, i tonnaroti.

## 17. Progetti futuri senza data (si riparla solo quando Vincenzo lo dice)

- **Pagina Dinamica** (issue #38, 03/12/2026): pagina del gioco con statistiche, classifiche e obiettivi dei giocatori su
  Cloudflare (Pages, Workers, D1, piano gratuito). Da decidere con Vincenzo: come conciliarla con "tutto offline" del
  25/11/2026 (finché non decide vale quella), quali dati e privacy, nessuna spesa.

## 16. Pubblicazione sul Play Store (solo quando Vincenzo lo decide)
- Formato Android App Bundle (oggi si esporta un APK: `gradle_build/export_format=0`), livello API richiesto dal Play
  Store (oggi `target_sdk` vuoto), pagine di memoria da 16 KB, dimensioni sotto i limiti.
- Informativa sulla privacy, modulo sulla sicurezza dei dati, classificazione per età, scheda del negozio.
- Chiave segreta per la firma: mai la chiave di prova, mai toccare segreti o visibilità del repository senza Vincenzo.
- L'aggiornamento dentro l'app (decisione di Vincenzo del 26/11/2026) usa permessi che le regole del Play Store vietano
  (installare pacchetti da sé): la versione per il Play Store ne farà a meno, la versione di prova resta com'è. Da
  confermare con Vincenzo quando si arriva qui.
