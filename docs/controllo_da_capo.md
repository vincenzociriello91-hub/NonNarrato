# Controllo da capo (riga 61b)

Chiesto da Vincenzo il 01/12/2026 alle 12:51 e alle 13:16; cominciato il 02/12/2026, dopo le righe 53, 56c, 60, 61 e
l'issue #28. Parole di Vincenzo: "controllare tutti i lavori lasciati a metà o non fatti o fatti male e ricontrollarli da
capo". Vale sempre la decisione più nuova; si corregge solo in avanti; nel dubbio si chiede a Vincenzo prima di toccare.

- **Stato salvato prima delle correzioni**: commit `4038e02` su `main`, versione pubblicata `prova-0.1.127`.
- **Come è fatto**: quattro revisori separati hanno riletto le righe 1-61 (con 11b, 56b, 56c) e le issue #1-#28 contro
  codice, prove e note; poi Claude ha ricontrollato i punti dubbi. Le foto e le partite del bot si fanno durante le
  correzioni.
- **Giudizi**: fatta bene / fatta a metà / non fatta / fatta male / dubbio (da verificare con foto o rapporto).
- Questo file si aggiorna a ogni correzione (colonna "Stato").

## Domande per Vincenzo e risposte (02/12/2026)

1. **Pesce abissale** (oggi lo squalo di Mesh2Motion con gli occhi). Risposta: "trova qualcosa in più". Ricerca fatta
   (più di 10 giri): pesci abissali CC0 pronti e animati non esistono. Scelta: il luccio animato CC0 di OpenGameArt
   ("Esox", CDmir: nuoto vero, mascella con le ossa) scurito, con denti lunghi, lanterna sulla fronte e occhi luminosi
   fatti da Claude. Scartato "Angler Man 3D" (il più inquietante) perché è CC-BY e nel gioco va solo materiale CC0.
   Fatto il 02/12 (vedi "Correzioni fatte").
2. **Ascia bipenne**: lancia anche lei? Risposta: "entrambi". Fatto: la bipenne lancia un'ascia più grande e pesante
   (un punto di danno in più, un po' più lenta); prova `_prova_tiri_con_arma` aggiornata.
3. **Sfondo 3D in Alta**. Risposta: "così com'è": resta di serie solo in Ultra.

## Punti aperti del 01/12 (visti da Claude)

| Punto | Cosa c'è | Giudizio | Stato |
|---|---|---|---|
| Frase della Velata poco leggibile vicino alla torcia | Era scritta nel mondo, a metà risoluzione, sotto bagliore e nebbia | fatta male | Corretta: ora sta sullo strato dell'interfaccia, grande quanto lo schermo, a pixel interi (`Npc.Vita._segui_etichetta`) |
| Spada puntata contro la Velata mentre saluta | La posa da fermo tiene la lama in avanti | fatta male | Corretta: posa "calmo" (spada abbassata, respiro lento) accanto a Velata, ospiti e viandanti, senza nemici che cacciano entro 320 px (`Giocatore._aggiorna_calmo`, composta `Riposo_Arma`) |
| Partita del bot senza ondate per 25 minuti (una volta su tre) | Non si ripete a comando (partita del 02/12: 3 ondate in 15 minuti) | dubbio | Il bot scrive nel rapporto chi resta vivo, dove e in che stato quando l'ondata non cambia per 3 minuti (`ondata_ferma`): la prossima volta la causa è nel rapporto |
| Scatti all'avvio del bot (circa 126-201 effetti preparati insieme) | Nel rapporto 0.1.126: 20 fotogrammi sotto 30 FPS nei primi 80 s, foto della figura | fatta a metà | Da correggere |
| Nemici incastrati (149 nella 0.1.121, 325 nella 0.1.126) | Il rapporto ora dice chi, dove e contro cosa (`incastro|tipo|stato|regola|cosa|zona`). Partita sul computer: 400 incastri, 271 di un solo balestriere su una balconata di 36 px | fatta a metà | Causa principale corretta: chi ha una ronda più corta di 72 px sta di guardia nel mezzo e si gira ogni tanto (`_di_guardia`, prova `_prova_guardia`). Da rimisurare con una partita intera |
| Issue #28 verificata nei rapporti del Pixel | Rapporto 0.1.126: 0 errori del motore, 0 "schermo perso"; nessun aggiornamento interrotto da allora | dubbio | Da verificare quando capita (vedi #28 sotto) |

## Righe 21-40 e issue #13-#20

| Voce | Cosa chiedeva | Cosa c'è | Giudizio | Cosa manca | Stato |
|---|---|---|---|---|---|
| #13 bot solo partita | Avvio dalla Odin con la sola partita, tasto, prova | `argomenti_bot`, plugin `avvioBot`, tasto «Bot: solo partita», `_prova_avvio_bot`; visto sulla Odin (#17) | fatta bene | — | — |
| #14 rapporto Odin 0.1.54 e Gemini | Ferite registrate nel colpo, `crollo1` e `presa` mai usati | Ferite lette ogni fotogramma (due colpi insieme ne contano uno); `crollo1`/`presa` ancora aperti in roadmap | fatta a metà | Segnale dal colpo al bot; verificare `crollo1`/`presa` nella copertura | corretto (02/12: obiettivo crollo1; `crollo1` e `presa` usati nella partita del bot della prova completa 131c; ferite lette a ogni fotogramma dalla 0.1.55) |
| #15 riapertura dalle recenti, ordine plugin | Bot che non riparte da solo; ordine giusto | Java corretto e visto sulla Odin; l'ordine reale non è provato | fatta bene / rischio basso | — | — |
| #16 mosse dei nemici a gradi | Mosse base e firma, sblocchi, tetti, tappe | Scheda dati, prove per tipo; FPS col massimo dei nemici mai misurato sul Pixel | fatta a metà | Misura di FPS sul Pixel con 12-16 nemici svegli | in parte (02/12: il bot misura gli FPS con 14 nemici svegli in più, rapporto `effetti_misurati.molti_nemici`; i numeri veri arrivano dal prossimo rapporto del Pixel) |
| #17-#19 mosse mai viste in partita | Ogni mossa deve comparire in una partita normale (veterani fino al livello 7) | La prova forza le mosse nel nemico, non passa da livello e ondata | fatta a metà | Prova dalla via vera (livello 7 → sblocchi → scelta) per tutti i tipi | corretto (02/12: ogni mossa si sblocca per la via normale; la prova in partita sceglie dal cervello) |
| #19 difficile ma giusto | Segnale leggibile, colpo evitabile, nemico scoperto dopo | Prove sparse mossa per mossa | fatta a metà | Una prova che scorre tutta la scheda delle mosse | corretto (02/12: prova su tutta la scheda, 26 mosse) |
| #20 colpo contato come chiodi | Leggere il segno all'inizio del colpo | Corretto, prova vera | fatta bene | — | — |
| 21 riflessi, cose finte, veggente | Riflessi, inganni, oggetto che rivela | Fatti, stanza `sala_inganni` | fatta bene | Il bot non usa il veggente | corretto (02/12) |
| 22 arene | Porte, ondate, parete che stringe, custode | Sistema fatto | fatta a metà | Arene giocate dal bot | arena ora nella traccia del Cuore della cripta; resta il bot |
| 23 modalità che aiuta, batteria | Aiuto, batteria bassa | Fatte, prova vera | fatta bene | — | — |
| 24 quaderni | Un quaderno per ognuno; il bestiario mostra le regole a parole | Quaderni fatti; il bestiario non mostra le regole; niente quaderni per Sogno, Dormiente, boss | fatta a metà | Regole nel bestiario; quaderni mancanti | corretto (02/12) |
| 25 nemici in gruppo | Dietro al compagno, cura, paura, osservatori che riferiscono, rivalità | Tutto tranne gli osservatori (rimandati alla 36, mai fatti) | fatta a metà | Osservatori che scappano a dare l'allarme | corretto (02/12) |
| 26 nemesi più profonde | Grado, ferite, leggenda, vendetta su misura ("evita il fuoco se l'hai bruciato") | Manca la vendetta su misura (rimandata alla 31, mai fatta) | fatta a metà | Vendetta su misura | corretto (02/12) |
| 27 il protagonista impara | Maestria, lampo, abitudini a parole | Fatti | fatta bene | — | — |
| 28 essenza e fantasma | Essenza, resto, fantasmi; nei livelli con la riga 36 | Resto e fantasmi solo nella stanza di prova | fatta male | — | corretto: anche nei livelli, ricordati per stanza (si ritrovano dopo il rimescolamento; `Stanza.dove_fu`); prova in `_prova_elementi_nei_livelli`. Resta il foglio vecchio dei fantasmi (riga 54) |
| 29 albero delle abilità | Rami, effetti, armi che crescono; mosse in più per arma | Prova solo 2 effetti su 12; mosse in più per arma cadute; il bot non spende i punti | fatta a metà | Prove degli effetti; mosse per arma; bot che spende | corretto (02/12: effetti misurati, il bot spende i punti, e una mossa in più per famiglia d'arma) |
| 30 oggetti | Armi da trovare, effetti delle armi, reliquie, bottino dei boss per grado, mercanti | Mancano effetti delle armi (fuoco, sanguinamento, veleno), sblocco portando l'oggetto al rifugio, ricompense uniche dei boss, mercanti oltre la Velata | fatta a metà | Le parti elencate | corretto (02/12) |
| 31 stati e rinascita | Stati, danni, resistenze, rinascita | Prova debole (seconda morte, danno da fuoco vero) | fatta a metà | Prove vere | corretto (02/12) |
| 32 La Penitenza | Mid boss; riflesso del Non Narrato con la 37 | Riflesso mai fatto; compare solo nella stanza di prova | fatta a metà | Riflesso; mid boss nei livelli | corretto (02/12: riflesso; mid boss anche nel livello del cuore della cripta) |
| 33 segreti, mappa, sfide | Frammento, mappa, sfide | Solo nella stanza di prova; il bot non li tocca | fatta a metà | Bot che li usa | segreti ora dati dei livelli (chiave "elementi": lapide, frammento, porta); resta il bot |
| 34 il sogno | Statistiche, diario, meteo, Dormiente | Meteo solo nella stanza di prova | fatta a metà | — | corretto: meteo anche nei livelli (non nel rifugio) |
| 35 testi e dialoghi | Dialoghi, introduzione | Fatti | fatta bene | — | — |
| 36 struttura della partita | Livelli in fila, mid boss e boss come porte con la 37, soffitto che crolla | — | fatta a metà | Crollo che resta | slot "mid_boss" fatto: livello nuovo "Il cuore della cripta" (`livelli/cripta_cuore.json`, riusa le stanze con "stanze_da") con arena, riposo e la Penitenza a porte chiuse in fondo; prova. Resta il crollo |
| 37 sistema dei boss | Fasi, barra, boss preparati dal quaderno, alleanze | Leggono solo l'abitudine principale; alleanza non fatta; niente posto nei livelli | fatta a metà | Quaderno del mondo; alleanza; slot | corretto (02/12: alleanza boss-nemesi, osservatori; il boss legge l'abitudine principale, i livelli hanno lo slot del mid boss) |
| 38 boss segreto | Tre frammenti, porta, area, pagina segreta del diario | Pagina segreta assente; solo stanza di prova; oggetto casuale e non leggendario | fatta a metà | Pagina, oggetto leggendario, livelli | corretto (02/12: pagina segreta, Lama del Nome) |
| 39 NPC con memoria | Mercante, missione, voci, magie, aiuto | Fatti | fatta bene | — | — |
| 40 finali | Due finali, ciclo più duro, formato cloud | Una prova ripete la logica del codice | fatta a metà | Prova vera | soglia ora dato dei livelli |

## Righe 41-48 e issue #21-#24

| Voce | Cosa chiedeva | Cosa c'è | Giudizio | Cosa manca | Stato |
|---|---|---|---|---|---|
| 41 fiasca | Si ricarica agli altari | Fatta, prova vera | fatta bene | — | — |
| 41 altari | Si salva e si sceglie dove ripartire | Un solo altare | fatta a metà | Scelta di dove ripartire | altari ora dati dei livelli (anticamera del Cuore della cripta); resta la scelta |
| 41 scorciatoie | Si aprono e restano | Solo la catena della stanza di prova | fatta a metà | Una scorciatoia in un livello vero | ora dato dei livelli ("elementi": scorciatoia); resta metterne una in un livello |
| 42 rifugio | Rifugio con monete, NPC, abilità, scelta del mondo | Fatto; il tavolo non ha prova | fatta bene | Prova del tavolo | corretto (02/12) |
| 43 mappa e diario | Mappa che si disegna esplorando | Solo stanza di prova, misure fisse | fatta male | — | corretto: mappa per luogo (stanza di prova o livello con la sua disposizione), misure dal posto; prova |
| 44 consigli | Spariscono quando la mossa è imparata | "Tira" compare anche senza arma da tiro; tasti scritti fissi (non seguono la riassegnazione); mancano parata, scatto, arrampicata, nuoto, àncora, cambio arma | fatta male | Le tre cose | corretto (02/12) |
| 45a comandi, licenze, traguardi | — | Fatti | fatta bene | — | — |
| 45b tasti, posti, lingua | Inglese con tutti i testi | Solo 13 frasi lunghe su 210 tradotte; posti senza prova vera; un `cfg.save()` diretto | fatta a metà | Traduzione completa, prova dei posti, salvataggio sicuro | corretto (02/12: posti, salvataggio sicuro e traduzione di tutte le frasi dei testi) |
| 46a rifugio a sezioni | — | Fatto | fatta bene | — | — |
| 46b ospiti | Leggende da salvare | Usano i fogli dei nemici (Sepolto, Eremita) ritinti | fatta male | Fogli propri | ospiti ora dati dei livelli ("elementi": ospite); restano i fogli |
| 46c scelte morali | Risparmiare, viandanti, crudeltà | — | fatta bene | — | corretto: viandante come dato dei livelli |
| 46d racconto | Ricordi, diario, carboncino | Fatti | fatta bene | — | — |
| 47a notti | Ritorno al rifugio, visite | Fatti; il bot non va mai al rifugio | fatta bene | Ciclo giocato dal bot | corretto (02/12) |
| 47b spedizioni | Raccogliere, salvare leggende, luoghi che cambiano, Dormiente più agitato | Nessuna leggenda da salvare; agitazione solo col tempo; pericolo solo come scritta | fatta a metà | Le tre cose | corretto (02/12) |
| 48a-d restyling, avvio, creature | — | Fatti | fatta bene | Velo dell'HUD inutilizzato da togliere | passa alla Grande Pulizia (riga 63): è spento per scelta di Vincenzo (48a), togliere il codice morto è il lavoro della 63 |
| 48 "Restano" | Rimandati "al Mondo 1": simboli della porta lisci, ombra della statua lunga, corvi pallidi, stemma dello stendardo, scala senza pioli, coppe dei bracieri lilla, corpi stesi col contorno chiaro, ospite troppo scura, vuoto nell'HUD, voci del bot nel titolo | Non fatti (corvi forse) | non fatta | Tutti, adesso (sono basi, non stanze del Mondo 1) | corretto (02/12) |
| #21 animazioni | Pronte o a mano, la migliore | Fatto | fatta bene | — | — |
| #22 cali all'avvio | Preparare dietro il velo le cose nuove | La lista non ha i fogli arrivati dopo (Velata, ospiti, topo, fantasma…) | fatta a metà | Lista completa e prova | corretto (02/12) |
| #23/#24 colori per mondo | Colori calibrati per ogni mondo | I colori seguono le zone della stanza di prova; il tema dei livelli non è letto | fatta a metà | Tabella tema → colori | corretto (02/12) |

## Righe 49-61 e issue #25-#28

| Voce | Cosa chiedeva | Cosa c'è | Giudizio | Cosa manca | Stato |
|---|---|---|---|---|---|
| 49 armi al contrario | Causa, ogni arma, prova | Prova vera, ma solo sulla spada e sulle clip a mani vuote; le 5 cose minori mandate "alla 57" mai fatte (armi sul cappuccio arrampicando, scudi di taglio, bacchetta piccola, pugno del gigante davanti al viso, scudi trasparenti) | fatta a metà | Prova su tutte le armi e sugli attacchi; le 5 minori | in parte (02/12: prova su tutte le 11 lame e asce; le 5 cose minori di aspetto passano alla Revisione Fable, riga 62) |
| 50 dardi e frecce a misura | — | Fatto | fatta bene | — | — |
| 51 tiri con l'arma giusta | — | Fatto; la prova ripete la tabella e non tira davvero | fatta bene, prova debole | Prova che tira | corretto (02/12: la prova tira davvero; bipenne fatta) |
| 52 scritte corte | — | Fatto | fatta bene | — | — |
| 53 Forward+ | Forward+ ovunque, al massimo | Fatto e misurato; il confronto con Mobile non è alla pari; menu, HUD e luci 2D senza funzioni nuove; due prove leggono il testo invece del risultato | fatta a metà | Prove vere; documento allineato | corretto (02/12: prove sull'immagine per SSAO del manichino, FSR, acqua e HDR; documento allineato; il confronto con Mobile resta come misura storica: la decisione è Forward+ ovunque) |
| 54 scala ×2 | — | Fatto; resta un foglio senza `_x2`: `protagonista` (usato dai fantasmi delle morti passate, è il modello vecchio) | fatta a metà | Fantasmi dal manichino vero | corretto (02/12: fantasmi dal manichino) |
| 55 profondità | — | Fatto | fatta bene | — | — |
| 56 luce, acqua, riflessi | — | Fatto; la prova cerca parole nello shader invece di misurare | fatta bene, prova debole | Prova sull'immagine | corretto (02/12: prova sull'immagine: l'acqua si muove più del muro, riflessi accesi e spenti cambiano l'acqua e non il muro) |
| 56b sfondo 3D | — | Fatto, di serie solo in Ultra (confermato da Vincenzo il 02/12) | fatta bene | — | — |
| 56c luce HDR | — | Fatto, in Alta dalla 0.1.127 | fatta bene | — | testo della roadmap e di `docs/forward_plus.md` corretto |
| 57 animazioni a 30/60 | — | Tutti i fogli rifatti; la prova copre 9 voci su 16 | fatta bene, prova parziale | Prova su tutte | corretto (02/12: la prova copre tutte le 18 figure animate) |
| 58 mondo vivo | Niente di fermo, particelle sulla scheda video | Le catene non oscillano; porta del sigillo, lapidi e tavolette ancora piatte | fatta a metà | Catene, porta, lapidi, tavolette | particelle corrette: fuoco dei bracieri, bolle, forze e gocce della lavandaia ora sulla scheda video |
| 59 NPC vivi | — | Fatto | fatta bene | Ospiti (vedi 46b) | — |
| 60 l'occhio | — | Fatto | fatta bene | — | — |
| 61 schermo veloce, FSR, Ultra | — | Fatto; la prova dell'FSR cerca il testo; il 90 Hz non è provato | fatta bene, prova debole | Prova sull'immagine | corretto (02/12: FSR misurato sull'immagine; schermo a 90 Hz provato con modi finti come il 120: 90 fra i limiti, consigliato in ultra; la prova su un telefono vero a 90 Hz arriverà dai rapporti) |
| #26 fermate | — | Scritte | fatta bene | — | — |
| #27 Forward+ completo | Confronto pulito, elenco, massimo ovunque | Vedi riga 53; documento in parte vecchio (sfondo 3D, particelle, HDR) | fatta a metà | Documento; prove | corretto (02/12: vedi riga 53; documento con le prove nuove) |
| #28 errore Vulkan | Correggere la causa | Il messaggio è contato a parte; nessuna misura del gioco alla pausa | dubbio | Fermare il disegno quando l'app va in secondo piano, poi verificare nei rapporti | corretto (02/12: su Android il disegno si ferma quando l'app va in secondo piano e riparte al ritorno o al ritorno del fuoco; il messaggio resta contato a parte; l'effetto vero si vedrà nei prossimi rapporti) |
| #28 aggiornamento interrotto | Riprendere da solo, dove si era fermato | Riprende da solo ma da capo, senza limite di tentativi; il ciclo non è provato | fatta a metà | Ripresa dal punto (Range), attese crescenti con un limite, prova del ciclo | corretto (02/12) |

## Righe 1-20 e issue #1-#12

| Voce | Cosa chiedeva | Cosa c'è | Giudizio | Cosa manca | Stato |
|---|---|---|---|---|---|
| 1 HUD (#8) | Barre coerenti, icone, tasti interi, trasparenza | Fatto, prova in 4 casi; sovrapposizioni controllate solo con lo schermo vero (non nella compilazione) | fatta bene | Controlli con lo schermo vero anche in compilazione | corretto (02/12: la compilazione fa anche la prova dell'HUD con uno schermo virtuale nel formato del Pixel; registro `registro_schermo.txt` nel ramo log-compilazione) |
| 2 difetti dei rapporti | Scatti ai cambi di stanza, navigatore, trappole, strumenti nel progetto | Scatti contati a parte; la stanza di prova si costruisce intera (i pezzi solo nei livelli): sul Pixel ancora 100-280 ms; 4 strumenti di controllo persi e ancora citati | fatta a metà | Scatti ai cambi di stanza; strumenti rifatti o tolti dalle note | in parte (02/12: strumenti rifatti; restano gli scatti ai cambi di stanza nella stanza di prova) |
| 3 partita completa del bot (#3) | Il bot usa tutto; ciò che non raggiunge è un difetto | Copertura nel rapporto, ma ciò che manca non fa mai fallire niente | fatta a metà | "Mancano" che diventano controlli | in parte (02/12: le armi mancanti diventano un controllo a sogno completato; le mosse dei nemici dipendono dalla loro crescita e restano nel rapporto) |
| 4 cosa il bot non raggiunge | Quarta ondata, ripiano, lastra `crollo1`, armi e mosse | Nessun obiettivo per la lastra che crolla; sogno finito solo con il bot invincibile (scelta di Vincenzo, 48a) | fatta a metà | Obiettivo "lastra" | corretto (02/12: lastra crollo1, armi a sogno finito come controllo; il bot invincibile dopo 4 morti resta, scelta di Vincenzo della 48a) |
| 5 Gemini (#9, #11) | Prova porte, nodi, tween delle munizioni, numeri FPS | Tutto fatto tranne la prova del tween e i numeri FPS prima/dopo | fatta a metà | Prova del tween | corretto (02/12: prova del tween; numeri FPS nei rapporti) |
| 6 arredi e armi | Difetti minori | Fatti; composizione al Mondo 1 per scelta di Vincenzo | fatta bene | — | — |
| 7 bot della Odin solo partita | Avvio con la sola partita | Fatto | fatta bene | — | — |
| 8 livelli come dati | Livelli, telecamera, bot; partita vera su un livello con la 36 | Il bot attraversa i livelli ma la partita vera resta nella stanza di prova: maree, forze, eventi, arene, finti, uscite mai giocati dal bot | fatta a metà | Partita del bot che passa dall'uscita e gioca un livello | corretto (02/12: nel livello il bot attraversa maree, forze, eventi, arene e cose finte, e il controllo lo verifica; àncora contro le correnti) |
| 9 livelli grandi | Pezzi, oggetti riusati, limiti per telefono, FPS per stanza | Riuso di proiettili ed effetti non fatto; il limite cambia solo in Ultra; la prova controlla solo che le misure esistano | fatta a metà | Misura e decisione; limiti per livello di qualità | aperto |
| 10 mosse dei nemici | Scheda, sblocchi, segnali, bot che impara | Fatto; 60 FPS con tanti nemici misurato solo sul computer | fatta bene | Misura sul Pixel (vedi #16) | — |
| 11a-d creature | Acquatici, granchio, kraken, idra, gigante, arpia | Fatti; restano le particelle a quadretti negli effetti; un commento vecchio nel bot sui pesci | fatta bene | Particelle tonde | corretto (02/12: particelle tonde; pesce rifatto) |
| 11b ripasso delle animazioni | Pronta o a mano, la migliore | Fatto per i nemici; per il protagonista solo arrampicata e appeso confrontati | dubbio | Confronto delle altre mosse del protagonista | corretto (02/12): delle pose fatte a mano del protagonista, arrampicata e appeso erano già confrontate; issata (le pronte spostano il corpo dentro la clip), tiro con l'arco (le pronte tengono il braccio a T) e colpi nuotando o dalla parete (non esistono pronte) erano già scritti; riposo con l'arma confrontato con foto affiancate con `one-hand-weapon-idle` (spada che non si vede) e `idle-sword` (posa di guardia): resta quella fatta a mano |
| 12 atmosfera (10.1) | Atmosfera per zona | Fatto; i resti minori di 10.1 rimandati al Mondo 1 (alone squadrato, griglia calda sui conci, sarcofago) | fatta bene | Resti minori | aperto |
| 13 figure (10.2) | Ginocchio, cenere, luce di taglio | Fatte; i "Restano" mai corretti: volti quasi uguali, pelliccia liscia, "nessun copricapo" mostra il cappuccio, scudo torre chiaro/scuro, spadone e bipenne sul petto nell'ultimo fotogramma, pugnale e bacchetta piccoli | fatta a metà | I "Restano" | passa alla Revisione Fable (riga 62, scritto nella roadmap): ritocchi d'aspetto. "Nessun copricapo mostra il cappuccio" non è un difetto: il cappuccio è una voce della Testa, non del Copricapo |
| 14 suoni e musica | Suoni veri, musica che segue le azioni, anche per livello e fase dei boss, silenzi prima dei momenti forti | Musica solo per zona; niente per livello né per boss; nessun brano nuovo nello stile della guida | fatta a metà | Musica per livello e boss; silenzi; brani | corretto (02/12: tono per livello e boss, silenzio prima del boss, brano nuovo dello strato dei boss) |
| 15 ambiente come arma | Critici d'ambiente, torce, vista al buio | Fatti; il bot non usa mai l'ambiente (rimandato alla 27, mai fatto) | fatta a metà | Bot che usa l'ambiente | corretto (02/12) |
| 16 marea | Acqua che sale, sacche d'aria | Fatta; il bot non sa aspettare l'acqua bassa (rimandato, mai fatto) | fatta a metà | Bot che aspetta la marea | corretto (02/12: il bot aspetta la marea bassa davanti a un pozzo pericoloso o allagato) |
| 17 forze e àncora | Trazione, corrente, gorgo, rete, àncora | Fatte; il bot non usa l'àncora | fatta a metà | Bot con l'àncora | corretto (02/12: il bot tiene l'àncora contro le correnti) |
| 18 colpi in acqua e aggrappati | Chi gioca e i nemici nuotano, scalano, si aggrappano ai bordi | I nemici non si aggrappano ai bordi saltando (rimandato alla 25, mai fatto) | fatta a metà | Nemici che si aggrappano ai bordi | corretto (02/12) |
| 19 proiettili | Rimbalzi, ritorno, grate, ascia | Fatti | fatta bene | — | — |
| 20 eventi di livello | Terremoti, faro, beccheggio, soffitto che crolla e resta | Le macerie spariscono dopo 4 s | fatta a metà | Crollo che resta come ostacolo | corretto (02/12) |
| #1 spada capovolta | Punta verso fuori in ogni animazione | Prova a riposo e nelle clip a mani vuote, non negli attacchi; armature controllate solo come "legate" | fatta a metà | Vedi riga 49 | in parte (02/12: prova su tutte le 11 lame e asce; le 5 cose minori di aspetto passano alla Revisione Fable, riga 62) |
| #1 C crescita | Armi con fuoco, sanguinamento, veleno | Solo resistenze, nessuna arma con effetti | fatta a metà | Vedi riga 30 | corretto (02/12) |
| #1 D idee 37 e 40 | Osservatori che riferiscono, alleanze fra boss | Non fatte | non fatta | Vedi righe 25 e 37 | corretto (02/12: alleanza boss-nemesi, osservatori; il boss legge l'abitudine principale, i livelli hanno lo slot del mid boss) |
| #1, #2, #4, #5, #6, #7 | Regole, struttura, Mondo 1, quadrati neri, sovrapposizioni, tasti | Fatti o messi in roadmap | fatta bene | — | — |
| #3 proporzioni e armonia | Scala unica; stesso stile | Fatte; la prova dell'armonia misura colori, non lo stile; misure mancanti per Custode e NPC | fatta bene | Misure per Custode e NPC | corretto (02/12: misure anche per Velata e corvo; il Custode è la Penitenza ×1,15) |
| #9.3 tween munizioni | Correzione e prova | Correzione sì, prova no | fatta a metà | Prova | corretto (02/12) |
| #10 Odin inclusa | — | Superata dalla decisione del 30/11 | fatta bene | — | testo della roadmap allineato alla decisione del 30/11 |
| #12 saltatore sul posto, FPS all'avvio | Correggere | Il gioco ferma chi resta incastrato; avvio del bot ancora con scatti | fatta a metà | Vedi punti aperti | aperto |
| Pulizia | — | `docs/comandi/` senza le issue 12-28; cartella `prova_m2m/` lasciata nella radice | — | Copie delle issue; pulizia (riga 63) | corretto (02/12: copie delle issue 12-28; prova_m2m/ non è nel repository) |

## Correzioni fatte

| Quando | Cosa | Prove |
|---|---|---|
| 02/12 | Frase della Velata sullo strato dell'interfaccia (nitida anche sopra la torcia); posa "calmo" con la spada abbassata accanto a Velata, ospiti e viandanti | foto nel formato del Pixel con Forward+; prove `_prova_npc_vivi` (due controlli nuovi), `_prova_npc`, `_prova_ospiti`, `_prova_scelte` |
| 02/12 | La bipenne lancia un'ascia più grande e pesante (risposta 2 di Vincenzo) | `_prova_tiri_con_arma`, `_prova_proiettili`, `_prova_misure_proiettili` |
| 02/12 | Elementi come dati dei livelli (segreti, altari di riposo, scorciatoie, soglia, Velata, ospiti, viandante); meteo, essenza persa e fantasmi nei livelli; mappa per luogo; livello "Il cuore della cripta" con arena, riposo e mid boss | `_prova_elementi_nei_livelli` (6 controlli), `_prova_livelli`, `_prova_crescita`, `_prova_segreti`, `_prova_riposo`, `_prova_percorso` (ora per tutti i livelli), `_prova_schermate`, `_prova_boss_segreto`, `_prova_finali`, `_prova_sogno`, `_prova_arena` |
| 02/12 | Ronda troppo corta = di guardia (causa principale degli incastri); dettagli degli incastri e delle ondate ferme nel rapporto | `_prova_guardia`, partita del bot sul computer |
| 02/12 | Ultime particelle sempre accese sulla scheda video; roadmap e `docs/forward_plus.md` allineati (Odin, HDR, sfondo 3D, particelle); prova del forziere indipendente dall'arma lasciata dalle prove prima | `_prova_mondo_vivo`, `_prova_marea`, `_prova_forze`, `_prova_ospiti`, `_prova_meccanismi` |
| 02/12 | Revisione da critico del "cuore della cripta": consigli che dicono il nome vero del tasto vicino, Velata più chiara col bastone piantato, protagonista dei fantasmi e dell'essenza persa rifatto col manichino, Penitenza più grande e leggibile, consiglio che sale quando c'è la barra del boss | `_prova_consigli`, `_prova_npc_vivi`, `_prova_penitenza`, `_prova_crescita`, `_prova_proporzioni`, `_prova_armonia`; foto nel formato del Pixel |
| 02/12 | Le prove non lasciano più un'essenza finta nei dati salvati (`Crescita.ripristina_stato` salva) | `_prova_elementi_nei_livelli` |
| 02/12 | Nemico che alternava camminata e posa da fermo senza spostarsi (scheletro in "attesa", 2 s sul posto nella prova completa): la regola anti-incastro non si azzera più per un fotogramma da fermo | `_prova_incastro_alterno` (nuova), `_prova_guardia`, `_prova_da_giocatore`, `_prova_movimenti` |
| 02/12 | Pesce abissale nuovo (risposta 1 di Vincenzo): il luccio CC0 di CDmir scurito, con zanne sulle due mascelle (quelle di sotto si aprono col morso), lanterna su uno stelo curvo e occhi lattiginosi; muore a pancia in su. Consigli che non dicono di scattare o rotolare sott'acqua | `_prova_creature`, `_prova_proporzioni`, `_prova_armonia`, `_prova_48d`, `_prova_consigli`; foto nel sotterraneo |
| 02/12 | Preparazione dietro il velo completa: la prova controlla che ogni foglio del gioco sia pronto (mancavano protagonista e munizioni di frecce); prova del lampo delle munizioni (un solo tween) | `_prova_riscaldo`, `_prova_hud` |
| 02/12 | Terremoto: il masso grande resta a terra come maceria (foglio `maceria` dalle rocce CC0), ostacolo basso che si scavalca o si rompe in due colpi; al massimo 3 per terremoto, mai una sopra l'altra | `_prova_eventi` (controllo nuovo), `_prova_riscaldo`, `_prova_proporzioni`, `_prova_armonia` |
| 02/12 | Posti di salvataggio: prova vera che cambia posto e controlla che i dati di ciascuno restino suoi (trovato e corretto un difetto: cambiando posto si sarebbe scritto uno stato vuoto nel posto nuovo); niente più salvataggi diretti su `user://` (aggiornamento e posto scelto passano da `Salvataggio`) | `_prova_rifiniture` (provata col difetto rimesso: fallisce), `_prova_crescita`, `_prova_elementi_nei_livelli` |
| 02/12 | Aggiornamento interrotto: riprende dal punto in cui si era fermato (chiede solo il pezzo che manca e lo attacca in fondo; se il server manda tutto, prende quello), attese crescenti (3, 6, 12, 24... s), al massimo 6 tentativi poi "Riprova" | `_prova_impostazioni_suoni_aggiornamenti` (unione dei pezzi con 206 e 200, attese, ciclo dei tentativi) |
| 02/12 | Riga 48, "Restano" (prima parte): HUD senza il vuoto fra vita e risorse (le righe nascoste non tengono il posto); ospiti più chiari e con la luce di taglio; porta segreta di conci veri con simboli incisi; corvi più scuri; stemma dello stendardo pulito (scudo di bronzo); tavoletta dei bracieri leggibile accanto alla torcia (pietra meno abbagliata, coppe incise scure, fiammelle dipinte col solco: azzurro, viola, rosso si distinguono) | foto nel formato del Pixel; `_prova_hud`, `_prova_meccanismi`, `_prova_ospiti`, `_prova_segreti`, `_prova_boss_segreto`, `_prova_disposizione`, `_prova_armonia` |
| 02/12 | Riga 48, "Restano" (seconda parte): corpi stesi senza il filo chiaro della luce di taglio; scala riparata del rifugio con trave e montanti (dati `scale` dei livelli); voce del bot in fondo al titolo, piccola e spenta ("Prova automatica (bot)", scelta di Claude che Vincenzo può cambiare); ombra lunga della statua non più presente nelle foto di oggi | `_prova_figure_13` (controllo nuovo), `_prova_rifugio_riparato`, `_prova_livelli`, `_prova_titolo_e_salvataggi`; foto del rifugio e del titolo |
| 02/12 | Quaderni: il bestiario dice a parole la regola migliore di ogni tipo ("Ha capito che quando rotoli spesso gli conviene..."); quaderno del Sogno (sogni finiti, chi li ha chiusi) e del Dormiente (quando si agita); i boss hanno già il quaderno del loro tipo | `_prova_quaderni` (due controlli nuovi; il quaderno del Dormiente non ha prova: nelle prove il Dormiente non si agita) |
| 02/12 | Vendetta su misura per l'ambiente: una nemesi battuta spingendola su spuntoni, pendolo, in acqua o giù di sotto torna e lì non subisce più il colpo critico; il bestiario lo dice | `_prova_nemesi_profonde` (controllo nuovo) |
| 02/12 | Vedette (riga 25): un debole che ti vede per primo, con compagni lontani ignari, a volte corre ad avvisarli invece di attaccare; il compagno si sveglia solo quando arriva (se lo fermi prima, non sa niente). Il bot spende i punti di crescita dal menu come chi gioca (riga 29). Prova delle mosse in partita: lo scheletro salito su una cassa si rimette sul pavimento (era la causa del controllo fallito nella prova completa) | `_prova_osservatori` (nuova), `_prova_gruppo`, `_prova_mosse_in_partita` |
| 02/12 | Albero delle abilità: rotolata lunga, scatto rapido, riserva, sfera veloce e mira ferma misurate nel gioco con e senza l'abilità (prima solo 2 effetti su 12 provati); il bot spende i punti dal menu | `_prova_abilita_effetti` (nuova) |
| 02/12 | Inglese: 148 scritte in più (318 in tutto: opzioni, aiuti delle impostazioni, consigli, titolo, HUD, mappa); restano non tradotte le scritte composte a pezzi nel codice (testo del dispositivo, inventario, "Automatico (%s)"...). Stati: il danno da fuoco vero pesa meno col cappello dell'eremita e la seconda morte del sogno arriva davvero | `_prova_rifiniture`, `_prova_stati` (controlli nuovi) |
| 02/12 | Boss segreto: il Custode del Nome lascia la Lama del Nome (leggendaria, non esce dai forzieri: un po' di difesa, stamina e magia) e la pagina segreta del diario, che resta in cima al diario | `_prova_boss_segreto` (controllo nuovo), `_prova_oggetti`, `_prova_quaternius`, `_prova_boss` |
| 02/12 | Musica per livello e per boss (dati in `dati/musica.json`): ogni livello ha il suo tono (il rifugio resta calmo), con la barra di un boss la musica fa un silenzio di poco più di un secondo e poi torna più grave e con la lotta piena | `_prova_suoni_14` (controllo nuovo) |
| 02/12 | Effetti delle armi (riga 30): lama e ascia dei sepolti e pugnale fanno sanguinare, bastone dei sepolti e secondo pugnale avvelenano (il nemico avvelenato cammina più piano), la Lama del Nome e l'esplosione della magia bruciano; il danno arriva nel tempo senza far barcollare. Il tavolo del rifugio apre il menu anche nelle prove, che ora lo controllano | `_prova_effetti_armi` (nuova), `_prova_rifugio` (controllo nuovo) |
| 02/12 | Scorciatoia anche in un livello (argano sul ripiano dell'anticamera del cuore della cripta); la scelta all'altare ("Torna al rifugio" / "Riposa qui") c'è già | `_prova_elementi_nei_livelli` (controllo esteso), `_prova_riposo`; foto dell'anticamera |
| 02/12 | Spedizioni: dal terzo grado di pericolo in ogni stanza ci sono più nemici; la leggenda ancora da incontrare può stare in fondo a una spedizione; dopo 12 notti il Dormiente parte già di un grado più agitato | `_prova_luoghi` (controllo nuovo), `_prova_sogno`, `_prova_ospiti` |
| 02/12 | Alleanze: nella seconda fase del boss la nemesi più forte che ti conosce risponde alla chiamata e combatte con lui (non il boss segreto, mai due copie della stessa nemesi) | `_prova_boss` (controllo nuovo), `_prova_penitenza` |
| 02/12 | Mercante nel rifugio (banco accanto al portale): una fiasca riempita per 6 monete, tre materiali per 8, una pozione grande di salute per 10; senza monete non vende | `_prova_rifugio` (controllo nuovo) |
| 02/12 | Oggetti trovati come i progetti di Dead Cells: restano in tasca finché non arrivi a un altare o al livello dopo (poi per sempre); morendo prima si perdono. Il menu li mostra "da portare a un altare" | `_prova_oggetti` (controllo nuovo) |
| 02/12 | Riflesso del Non Narrato: dalla seconda fase la Penitenza (e il Custode) copia la difesa da chi gioca: chi rotola, scatta o salta la trova che schiva, chi attacca per primo o tira la trova che para (pose di schivata e parata aggiunte al suo foglio) | `_prova_boss` (controllo nuovo), `_prova_penitenza`, `_prova_proporzioni`, `_prova_armonia`, `_prova_fluidita` |
| 02/12 | Bot nei livelli: nella prova del livello si segna cosa c'era (maree, forze, eventi, arene, cose finte) e cosa ha attraversato davvero, con un controllo; tiene l'àncora quando una corrente o una trazione gli va contro (finché ha stamina). La prova delle abilità ora rimette l'aspetto (lasciava l'arco in mano) | prova tecnica `livello` (controllo nuovo: nel giro di oggi maree, forze e arene attraversate), `_prova_abilita_effetti` |
| 02/12 | Colori per tema: ogni livello ha la sua tinta (cuore della cripta violaceo, rifugio caldo, ossario osso, pozzo verde, cappella viola freddo); il Mondo 1 aggiungerà i suoi temi nella stessa tabella | `_prova_atmosfera_zone` (controllo nuovo), `_prova_livelli`; foto della sala della Penitenza |
| 02/12 | Il bot nei livelli guarda la pietra veggente quando la incontra (rivela le cose finte), come chi gioca; prova del livello con un seme scelto (`--seme-livello=N`) | prova del livello del bot (controllo esteso) |
| 02/12 | Barra e musica del boss: se un boss sparisce senza morire (stanza nuova, area lasciata) la barra si spegne e la musica torna normale; prima restavano accese (trovato dalla prova completa) | `_prova_boss` (controllo nuovo) |
| 02/12 | Prova delle correnti: i nemici accanto si fermano durante la misura (lo scheletro a x 640 bloccava la spinta e la prova falliva a caso) | `_prova_forze` |
| 02/12 | Nemici che si aggrappano ai bordi: il Sepolto e il ghoul, inseguendo chi sta su un bordo poco più alto (fino a circa 1,2 m sopra di loro), saltano, afferrano il bordo e si issano; un salto corto si salva afferrando il bordo in aria; colpiti mentre si issano, cadono | `_prova_bordi_nemici` (controllo nuovo) |
| 02/12 | Il bot usa l'ambiente: combattendo guarda cosa c'è dietro al nemico (spuntoni o scure, acqua, un salto di più di 4 metri) e prova a spingercelo con un colpo caricato; impara quanto funziona contro ogni tipo (contatori `bot_spinte_ambiente`, `bot_critici_ambiente` nel rapporto) | `_prova_bot_ambiente` (controllo nuovo) |
| 02/12 | Il bot gioca il ciclo del rifugio: dall'altare del riposo sceglie "Torna al rifugio", poi dal portale riparte nel sogno (prova tecnica nuova "ritorno al rifugio") | prova tecnica `rifugio` del bot (controlli nuovi) |
| 02/12 | Cose da usare con Afferra troppo vicine (trovato col bot: la lapide a 16 px dall'altare prendeva il posto dell'altare): spostate la lapide della sala, il frammento della torre (non più fra il forziere e la catena) e la tavoletta del guardiano (accanto al forziere) | `_prova_interagibili_distanti` (controllo nuovo) |
| 02/12 | Corvi: il posto si sceglie lontano da tutte le cose insieme (spostandolo da una alla volta poteva finire dentro il forziere della torre) | `_prova_disposizione` |
| 02/12 | Inglese: tradotte tutte le frasi dei testi (dialoghi, pagine, ricordi, sussurri, epiloghi): 519 voci; restano fuori solo due frasi con un nome che cambia (%s) | `_prova_rifiniture` (controllo nuovo) |
| 02/12 | Strumenti di controllo persi rifatti nel repository: `sul_posto.gd` e `tremolio.gd` (nemici che camminano sul posto o tremano), `foto_punto.gd`, `foto_avvio.sh` | provati a mano |
| 02/12 | Prove sull'immagine al posto delle parole nel codice: FSR (bordo ingrandito più nitido del bilineare, stessa luce) e acqua (onde e caustiche si muovono più del muro; riflessi accesi/spenti cambiano l'acqua) | `_prova_schermo_veloce`, `_prova_luce_acqua` (controlli nuovi, con lo schermo vero) |
| 02/12 | Partita del bot: a sogno completato prova ogni arma (prima arco, balestra, bacchetta, pugnale, mani nude e l'ascia da lancio restavano mai usati); prima del sogno ogni arma una volta sola | controllo nuovo nella partita del bot |
| 02/12 | Misura degli FPS con 14 nemici svegli in più (issue #16): il bot la fa prima della partita e la scrive nel rapporto (`molti_nemici`), invincibile solo per quei secondi | controllo nuovo nel bot |
| 02/12 | Chi sale sui bordi sa anche scendere: inseguendo chi sta più in basso, il Sepolto e il ghoul scendono da un bordo se sotto c'è un pavimento vicino (trovato dalla prova completa: uno scheletro salito sulla piattaforma della cripta ci restava e l'ondata non finiva per 25 minuti) | `_prova_bordi_nemici` (controllo nuovo) |
| 02/12 | Una mossa in più per ogni famiglia d'arma (giù + Attacca, da terra): affondo, spaccaguardia, passo dell'ombra, mulinello, schianto, spinta, scintilla, calcio, colpo di legno e di calcio; si impara trovando un'arma di quella famiglia, costa stamina, il bot la usa e impara se funziona; il menu le elenca | `_prova_mosse_speciali` (controlli nuovi) |
| 02/12 | Brano nuovo per i boss: uno strato in più della musica (coro grave, colpi su ogni battito, campana profonda, organo che si gonfia; Mi frigio, 60 BPM, 64 s come gli altri) che entra solo con un boss, sopra la lotta | `_prova_suoni_14` (controllo nuovo) |
| 02/12 | Forward+: l'occlusione ambientale del manichino misurata sull'immagine (accesa e spenta danno foto diverse), non più solo il testo del codice | `_prova_forward_plus` (controllo nuovo, con lo schermo vero) |
| 02/12 | Issue #28: su Android il disegno si ferma in secondo piano (niente disegni mentre Android toglie lo schermo) e riparte al ritorno; la logica continua (l'aggiornamento scarica lo stesso) | `_prova_schermo_veloce` (controllo nuovo) |
