# Revisione 01: tutto ciò che si salva su disco e la crescita di chi gioca

Revisione di sola lettura (niente Godot lanciato, nessun file del repository toccato). Stato: COMPLETA.

## File letti

- Per intero: script/salvataggio.gd, script/partita.gd, script/crescita.gd, script/impostazioni.gd, script/equipaggiamento.gd,
  script/rifugio.gd, script/ospiti.gd, script/scelte.gd, script/luoghi.gd, script/traguardi.gd, script/consigli.gd,
  script/finale.gd, script/percorso.gd, script/sogno.gd, script/lingua.gd, script/titolo.gd, script/soglia.gd (prime 80 righe),
  script/resto_essenza.gd.
- In parte: script/principale.gd (righe 35-40, 173-345, 369-725, 900-912, 1059-1129), script/controlli.gd (28-44, 96-116,
  212-323), script/hud.gd (338-372, 640-775), script/bot.gd (170-262, 2366-2386, 3821-3850, 4026-4100, 5825-5890),
  test/prova.gd (205-245, 350-412, 10096-10125, 10150-10170, 10205-10280, più ricerche per nome su tutto il file),
  script/memoria.gd (150-175, 224-232, 277-285, 386-394, 650-680, 745-767), script/giocatore.gd (1218-1226, 1540-1560,
  1750-1775, 2450-2458), script/stanza.gd (556-592, 1996-2062, 2094-2135, 2896-2916), script/riposo.gd (30-75),
  script/altare.gd (25-60), script/rapporto.gd (165-200), script/menu.gd (762-780), e i punti di nemico.gd, npc.gd,
  postazione.gd, ricordo.gd, scorciatoia.gd, forziere.gd che scrivono in Crescita.
- Non letti: il resto di bot.gd, prova.gd, hud.gd, menu.gd, stanza.gd, giocatore.gd, memoria.gd; npc.gd, ospite.gd,
  viandante.gd, occhio.gd, dialogo.gd se non per ricerche mirate.

---

# Da correggere

### C-01  La scrittura sicura accetta un file vuoto o tagliato e poi rovina anche la copia
- Dove: script/salvataggio.gd:17-28 (`scrivi_cfg`), 40-42 (`leggi_cfg`)
- Cosa: la "rilettura di controllo" guarda solo se il .tmp si legge. Per Godot un file vuoto, o tagliato alla fine di una
  riga, si legge senza errori (ConfigFile arriva a fine file e dice OK). In più il .bak si rifà a ogni scrittura copiando il
  file principale senza controllare che sia buono, e `leggi_cfg` prende per buono un file principale vuoto.
- Scenario / prova: memoria del telefono piena. `cfg.save(tmp)` torna OK (l'errore di scrittura non viene riportato) e
  lascia un .tmp vuoto o a metà; la verifica passa; la copia nel .bak su disco pieno tronca il .bak; la rinomina mette il
  .tmp vuoto al posto del file. Al riavvio `leggi_cfg` legge "bene" un file vuoto: crescita, memoria, impostazioni a zero,
  e il .bak non c'è più. Secondo caso: file principale rimasto vuoto dopo uno spegnimento brusco: si legge come buono e alla
  prima scrittura il .bak buono viene sovrascritto con quello vuoto.
- Gravità: grave
- Certezza: probabile (letto tutto il codice del gioco; il comportamento di ConfigFile su file vuoto e di `store_string`
  su disco pieno viene dal codice del motore, non l'ho potuto provare perché Godot non si può lanciare)
- Proposta: in `scrivi_cfg` confrontare il riletto con l'originale (`verifica.encode_to_text() == cfg.encode_to_text()`);
  copiare nel .bak solo se il file principale si legge e ha almeno una sezione; in `leggi_cfg` trattare come rovinato un
  file senza sezioni quando esiste un .bak con dati.

### C-02  "Continua" dentro il rifugio fa passare una notte (furto di materiali o incubi) a ogni riapertura
- Dove: script/principale.gd:230-231 (`_entra` chiama `vai_al_rifugio()`), 409-422 (`vai_al_rifugio` chiama sempre
  `Rifugio.notte_passata()`); script/rifugio.gd:81-106
- Cosa: riprendere un salvataggio fatto nel rifugio conta come un nuovo ritorno a casa: `Crescita.notti += 1` e, con
  probabilità dal 30 al 60%, furto del 30% dei materiali al sicuro oppure -15 di umore a un ospite.
- Scenario / prova: chi gioca è nel rifugio, chiude l'app, la riapre, preme Continua: "Notte N+1 al rifugio" e a volte
  "mancano X materiali". Ripetendo, materiali e ospiti si perdono senza giocare; le notti in più alzano anche il pericolo
  delle spedizioni (`Luoghi.pericolo_ora`, `ondata_iniziale`), la probabilità di visita e l'agitazione (`Sogno.agitazione`).
- Gravità: grave
- Certezza: certa (letti `_entra`, `vai_al_rifugio`, `notte_passata`)
- Proposta: la notte passa solo quando un sogno finisce (`_su_morte`, `torna_al_rifugio`): un parametro `nuova_notte` a
  `vai_al_rifugio`, falso quando la chiama `_entra`.

### C-03  Bot interrotto con il posto 2 o 3: la crescita viene scritta nel file del posto 1 (e lì resta per tutta la sessione)
- Dove: script/principale.gd:38 (`Bot.ripara_se_interrotto()` prima di tutto), script/bot.gd:180-198 (`_rimetti`),
  script/crescita.gd:99-104 e 128-129 (`ripristina_stato` mette `_caricata = true` senza sistemare `percorso`)
- Cosa: all'avvio, quando il ripristino parte, nessuno ha ancora chiamato `Crescita.carica()`: `Crescita.percorso` vale
  ancora "user://crescita.cfg" (posto 1). `ripristina_stato` salva lì e, avendo messo `_caricata = true`, `carica()` non
  corregge più il percorso.
- Scenario / prova: chi gioca usa il posto 2, lancia il bot, manda l'app in secondo piano e Android la chiude (il file
  `bot_in_corso.txt` resta). Al riavvio la crescita del posto 2 viene scritta sopra quella del posto 1; per tutta la
  sessione ogni salvataggio va nel file del posto 1, e nel file del posto 2 resta lo stato lasciato dal bot. Si perdono i
  progressi di due posti.
- Gravità: grave (ma solo per chi usa i posti 2 e 3 e interrompe il bot)
- Certezza: certa (letti gli autoload: nessuno tocca Crescita in `_ready`; `Principale._ready` riga 38 viene prima della stanza)
- Proposta: in `Bot._rimetti` chiamare `Crescita.carica()` prima di `ripristina_stato` (oppure spostare la scelta del
  percorso del posto dentro `Crescita.salva()`).

### C-04  `_entra` non rimette lo stato della scena: altare del riposo, "sono nel rifugio", "sono nell'area segreta"
- Dove: script/principale.gd:210-264 (`_entra`); script/partita.gd:74-75 (salva `in_rifugio` e `punto_riposo` della scena),
  101-103 (applica solo la posizione); script/riposo.gd:43; script/principale.gd:461, 611, 633
- Cosa: Continua e Nuovo sogno non rileggono `punto_riposo` dal salvataggio e non azzerano `in_rifugio`, `in_area_segreta`
  e `_ritorno`: resta quello che la scena aveva prima (niente, un altro sogno, un altro posto, il bot).
- Scenario / prova:
  1. Riposo a un altare, chiudo l'app, riapro, Continua: sono all'altare; ma il salvataggio fatto subito in `_entra` scrive
     "riposo": [] (la scena ha `punto_riposo` nullo). Chiudo e riapro: Continua mi mette all'inizio della stanza.
  2. Sono nel rifugio, "Salva e torna al titolo", poi "Nuovo sogno" (o cambio posto e Continua su un sogno in corso):
     `in_rifugio` resta vero. Il salvataggio scrive "rifugio": true dentro un sogno in corso: alla riapertura Continua porta
     al rifugio (con la notte in più di C-02) e il sogno è perso; intanto l'altare non offre "Torna al rifugio" e
     `torna_al_rifugio` non fa niente.
  3. Sono nell'area segreta, torno al titolo, Continua: torno nella cripta ma `in_area_segreta` resta vero e la porta dei
     sigilli non fa più entrare fino alla prossima morte.
  4. Altare nel posto 1, cambio al posto 2, Continua: nel file del posto 2 finisce l'altare del posto 1.
- Gravità: media
- Certezza: certa
- Proposta: in testa a `_entra`: `in_rifugio = false`, `in_area_segreta = false`, `_ritorno = {}`; nel ramo Continua
  `punto_riposo` = il valore di "riposo" del salvataggio (o null), nel ramo sogno nuovo `punto_riposo = null`.

### C-05  "Continua" durante una spedizione riporta nella stanza di prova (la visita resta consumata)
- Dove: script/principale.gd:431-455 (`parti_in_spedizione` non tocca mondo, livello, seme); script/partita.gd:69-74;
  script/principale.gd:220-233
- Cosa: nel salvataggio non c'è scritto che si è in una spedizione: si salvano mondo 0, livello 0, seme 0, "rifugio" falso.
- Scenario / prova: parto dal rifugio per una spedizione e l'app viene chiusa (si salva ogni 20 s e andando in secondo
  piano). Continua costruisce `Percorso.costruisci(0, 0, 0)`, cioè la stanza di prova con le ondate, nello stesso sogno.
  La spedizione risulta già visitata (`Luoghi.visita`: forzieri -35%) senza averla fatta.
- Gravità: media
- Certezza: certa
- Proposta: salvare in Partita `livello_attivo.get("spedizione", "")`; in `_entra`, se c'è, ricostruire con
  `Luoghi.costruisci(id, sogno * 100 + 7)` (stesso seme, senza ricontare la visita) e ondate ferme.

### C-06  "Continua" con le ondate finite fa partire un sogno nuovo (si perde il varco verso il livello dopo)
- Dove: script/principale.gd:220 (`and not bool(Partita.dati.get("completato", false))`), 236-245; script/stanza.gd:579-581
- Cosa: regola della 0.1.29 rimasta dopo la riga 36: col sogno "completato" Continua vale come Nuovo sogno
  (`Memoria.nuovo_sogno()`, sogno + 1, primo livello, giocatore nuovo senza `Partita.applica`).
- Scenario / prova: finisco le quattro ondate e la Penitenza (si apre l'Uscita verso "Le gallerie sepolte"), torno al titolo
  o l'app viene chiusa. Il titolo dice "tutte le ondate superate"; Continua mi rimette all'inizio con le ondate da rifare,
  senza monete, con reliquia, patti e veglia sciolti e un giro di bisogni degli ospiti scalato. Vale anche nei livelli
  (`sogno_completato` diventa vero anche lì dopo le ondate): si torna al primo livello.
- Gravità: media
- Certezza: certa
- Proposta: togliere la condizione su "completato" in `_entra` e rimettere `stanza.sogno_completato` (e
  `_penitenza_chiamata`) come fa già `torna_dall_area_segreta` (righe 646-648).

### C-07  "Continua" taglia la vita ai cuori di base e le munizioni al massimo di base
- Dove: script/partita.gd:93 e 96-98
- Cosa: `applica` usa `Giocatore.VITA_MASSIMA` e `Giocatore.MUNIZIONI_MASSIME` invece di `g.vita_massima()` (statistica
  Vita, dono della Lavandaia) e `g.munizioni_massime(tipo)` (abilità "faretra", +3). Le fiasche invece usano già
  `g.fiasche_massime()`.
- Scenario / prova: con 4 punti in Vita (10 cuori) e 10 di vita esco: Continua riparte con 8. Con la faretra e 15 dardi:
  riparte con 12.
- Gravità: media
- Certezza: certa
- Proposta: usare `g.vita_massima()` e `g.munizioni_massime(tipo)` nei due `clampi`.

### C-08  Monete perse (e fiasche riempite gratis) a ogni cambio di stanza dentro lo stesso sogno
- Dove: script/principale.gd:565 e 584-588 (`passa_livello`), 615-617, 637, 659-665 (`_porta_con_te`), 536-555
  (`parti_dal_rifugio`); script/giocatore.gd:227 e 275
- Cosa: ogni stanza nuova ha un giocatore nuovo (monete 0, fiasche piene). Fra una stanza e l'altra si portano vita, energia
  e munizioni, non le monete né le fiasche; `rifai_rifugio` e `torna_al_rifugio` invece le monete le portano.
- Scenario / prova: raccolgo 20 monete nella cripta e passo il varco: nel livello dopo ne ho 0 e non posso pagare la
  Velata. Lo stesso entrando e uscendo dalla porta dei sigilli. Le monete portate a casa da `torna_al_rifugio` ("le monete
  restano") spariscono partendo dal portale. Al contrario le fiasche tornano piene a ogni passaggio, senza altare.
- Gravità: media
- Certezza: certa per il codice; da decidere con Vincenzo se dal portale le monete devono restare
- Proposta: aggiungere "monete" e "fiasche" a `porta`/`_ritorno` e a `_porta_con_te`, e usare `_porta_con_te` anche in
  `passa_livello`.

### C-09  Il tempo del sogno conta pausa e app in secondo piano, e riparte a ogni stanza nuova
- Dove: script/sogno.gd:16-25 e 32-38; script/principale.gd:905 (`Sogno.comincia(sogno)` dentro `_nuova_stanza`)
- Cosa: (1) `secondi()` usa l'orologio vero (`Time.get_ticks_msec()`): menu, dialoghi a gioco fermo, schermata iniziale
  e telefono in tasca fanno salire l'agitazione del Dormiente. (2) `comincia` è chiamata a ogni stanza nuova (livello dopo,
  area segreta, riparazione del rifugio): durata, nemici caduti e agitazione ripartono da zero a metà sogno.
- Scenario / prova: (1) pausa di 12 minuti: al ritorno agitazione 3 (tremiti, nemici strani) e alla morte
  `Ospiti.nuovo_sogno(agitazione >= 2)` toglie umore agli ospiti. (2) 10 minuti nel primo livello, varco, morte dopo 30 s:
  il riassunto dice "meno di un minuto · nemici caduti: 1", il diario "dopo 0 minuti", e il Dormiente si è calmato.
- Gravità: media
- Certezza: certa
- Proposta: sommare i secondi giocati con un delta che in pausa non corre (per esempio in `Stanza._process`) e chiamare
  `Sogno.comincia` solo dove il numero del sogno cambia (`_entra`, `_su_morte`, `torna_al_rifugio`, fine percorso).

### C-10  "Continua" (e l'andata e ritorno dall'area segreta) rimette forzieri, altari dei patti e viandante: i premi che restano per sempre si rifanno
- Dove: script/partita.gd:61-77 (del contenuto della stanza non si salva niente); script/principale.gd:229-234 e 632-648
  (stanza ricostruita); script/forziere.gd:17, 34, 138-149; script/altare.gd:36-41; script/rifugio.gd:138-145
- Cosa: riprendendo, la stanza riparte da capo. Va bene per i nemici, ma forzieri, altari e viandante danno cose che
  restano: oggetti (`Crescita.trova_oggetto`, poi all'altare `Rifugio.deposita` li sblocca per sempre), reliquia,
  materiali del viandante aiutato, patti (+1 ai colpi ciascuno).
- Scenario / prova: apro il forziere d'oro (oggetto in tasca), riposo all'altare (sbloccato per sempre), "Salva e torna al
  titolo", Continua: il forziere è di nuovo chiuso e, col seme uguale (`Memoria.sogni`), ridà un oggetto, diverso. In
  pochi giri si sblocca tutto. Con i tre sigilli lo stesso entrando e uscendo dalla porta (la cripta viene ricostruita).
- Gravità: media
- Certezza: certa per il meccanismo; quanto pesa è una scelta di Vincenzo
- Proposta: salvare in Partita l'elenco dei forzieri aperti, degli altari usati e del viandante incontrato (per nome o
  posizione) e rimetterli così nella stanza ricostruita; lo stesso elenco in `_ritorno` per l'area segreta.

### C-11  Le prove scrivono sul disco la Memoria e la Crescita "di base" al posto di quelle vere, e cancellano il posto 3
- Dove: test/prova.gd:217-232, 239-271, 358-410 e altre 20 coppie circa (`Memoria.stato()` / `Memoria.ripristina_stato({})`);
  1162-1171, 6260-6417, 7866 e seguenti (`Crescita.ripristina_stato({})`); 10256-10257 e 10267-10268 (`Salvataggio.cancella` sui file
  veri del posto 3); 10152 (`Controlli.ripristina_comandi()` cancella comandi.cfg); script/memoria.gd:662-678
  (`ripristina_stato` salva sempre in `PERCORSO`), script/crescita.gd:128-166
- Cosa: le prove tengono la memoria vera solo in una variabile e intanto salvano quella vuota in `user://memoria.cfg`
  (e dopo due scritture anche nel .bak). Se la prova cade, resta bloccata o viene chiusa a metà (è già successo: 0.1.65,
  compilazione 24, lambda su più righe), la memoria cresciuta del computer è persa. Va contro la regola "la memoria di bot
  e nemici non si azzera mai". Lo stesso per Crescita; il controllo dei posti cancella davvero `posto_3/crescita.cfg` e
  `posto_3/partita.cfg` di chi gioca sul computer. Solo Partita ha un file di prova (`Partita.percorso`).
- Scenario / prova: `-- --prova` fermata fra la riga 358 e la 410 (o in qualunque prova singola): al lancio dopo, nemesi,
  veterani, quaderni e crescita sono quelli "di base".
- Gravità: media (succede solo sul computer, ma tocca una regola fissa)
- Certezza: certa
- Proposta: `percorso` variabile anche in Memoria; all'inizio della prova (e alla fine il contrario) puntare Memoria,
  Crescita e il posto di prova su file `user://prova_*`, come già fa Partita. In alternativa un file-segnale come
  `bot_in_corso.txt` che al riavvio rimette lo stato vero.

### C-12  Il bot parte nella stanza dove si trova chi gioca (rifugio, livello, spedizione)
- Dove: script/principale.gd:369-396 (`avvia_bot`), 293-303 (`dopo_il_bot`); script/bot.gd:2371-2385 (`_esegui`:
  `ricomincia_stanza()` senza azzerare niente)
- Cosa: `avvia_bot` non rimette `livello_attivo`, `mondo_attuale`, `livello_attuale`, `in_rifugio`, `in_area_segreta`:
  `ricomincia_stanza()` ricostruisce il livello che c'era.
- Scenario / prova: chi gioca muore, è nel rifugio, apre la pausa e preme "Fai giocare il bot": le prove tecniche girano
  nel rifugio (il navigatore usa le superfici della stanza di prova, i nemici non ci sono) e i risultati non valgono. Con
  "Bot: solo partita" il sogno del bot parte bene ma `in_rifugio` resta vero (vedi C-04): l'altare non fa tornare al
  rifugio e il salvataggio del bot dice "rifugio".
- Gravità: media
- Certezza: certa
- Proposta: in `avvia_bot`, prima di creare il bot: `_al_primo_livello()`, `in_rifugio = false`, `in_area_segreta = false`,
  `_ritorno = {}`, `punto_riposo = null`; lo stesso in `dopo_il_bot` prima di `_nuova_stanza()`.

### C-13  Consigli: il bot li fa sparire tutti, e "riaccendere" non li fa ricominciare
- Dove: script/consigli.gd:72-80, 163-177; script/rapporto.gd:177-182 (`_contatori` mai azzerati); script/bot.gd:2378
  (`Impostazioni.ripristina()`); script/impostazioni.gd:140-144; test/prova.gd:10106-10109
- Cosa: una lezione è "imparata" se il suo contatore del rapporto è > 0, ma i contatori contano anche le mosse del bot e
  restano per tutta la sessione. In più `Impostazioni.ripristina()` del bot emette "gioco/consigli" e `ricomincia()`
  cancella le lezioni imparate da chi gioca.
- Scenario / prova: (1) primo avvio, "Prova automatica (bot)": finito il bot, al primo fotogramma di gioco salti, attacchi,
  rotolate, scatti, parate, fiasca, cambio d'arma, tiri, arrampicata e nuoto sono segnati imparati e salvati: chi gioca non
  li vede mai. (2) Chi gioca spegne e riaccende "Consigli" per rivederli: al fotogramma dopo tornano imparati. La prova
  `_prova_consigli` passa solo perché azzera lei i contatori (`Rapporto._contatori[k] = 0`).
- Gravità: minore
- Certezza: certa
- Proposta: in `ricomincia()` e alla fine del bot ricordare il valore di ogni contatore e contare solo l'aumento da lì;
  in `_su_impostazione` ricominciare solo se il valore è davvero passato da spento ad acceso.

### C-14  I traguardi "di chi gioca" si accendono per quello che ha fatto il bot
- Dove: script/traguardi.gd:46-83; script/memoria.gd:392 e 547-548
- Cosa: `controlla()` si ferma mentre il bot gioca, ma i conti stanno nella Memoria comune (`battuti_per_tipo`,
  `esecuzioni_totali`, `cronaca`), che conta anche il bot.
- Scenario / prova: telefono nuovo, mezz'ora di bot (150 Sepolti, 30 esecuzioni), poi chi gioca entra: dopo tre secondi
  "Traguardo: Primo sangue", "Cento ossa", "Giustiziere", senza aver fatto niente.
- Gravità: minore
- Certezza: certa
- Proposta: tenere in Crescita (di chi gioca, per posto) i conti che servono ai traguardi, aumentati solo senza bot; la
  Memoria resta com'è.

### C-15  Un posto di salvataggio nuovo non parte da capo
- Dove: script/principale.gd:238-241; script/salvataggio.gd:101-103 e 125-135; script/equipaggiamento.gd:9, 164-183;
  script/npc.gd:111-116
- Cosa: fra i posti cambiano solo Partita e Crescita. Restano comuni cose che sono storia di chi gioca: il numero del
  sogno parte da `Memoria.sogni + 1` (conta anche bot e altri posti), l'introduzione non si vede (`Memoria.sogni == 0`
  è falso), la Velata è già salvata o tradita (sta nel quaderno della Memoria), arma e armatura indossate restano quelle
  dell'altro posto anche se lì non sono sbloccate (compresa la Lama del Nome, coi suoi effetti).
- Scenario / prova: una seconda persona sceglie il posto 2 e preme "Nuovo sogno": niente introduzione, "Sogno 57", in
  mano la Lama del Nome del posto 1, la Velata che chiede il doppio perché tradita nell'altro posto. Lo stesso numero di
  sogno sbagliato dopo un finale (Partita cancellata: riga 241 usa `Memoria.sogni`).
- Gravità: minore
- Certezza: certa per il codice; cosa deve essere "del posto" è una scelta di Vincenzo (salvataggio.gd dice che aspetto e
  memoria dei nemici sono comuni apposta)
- Proposta minima: numero del sogno e "prima volta" letti dalla Crescita del posto; al cambio di posto togliere di dosso
  ciò che lì non è sbloccato (`Crescita.sbloccato`).

### C-16  Bot fermato: se il personaggio muore subito dopo, la morte tocca la crescita vera
- Dove: script/bot.gd:5842-5847 (`_rimetti`, poi `dopo_il_bot()` senza await, poi `bot_attivo = false`);
  script/principale.gd:293-303; script/giocatore.gd:1759-1761
- Cosa: dopo il ripristino della crescita di chi gioca la stanza del bot vive ancora 0,35 s (velo) senza nessuno ai
  comandi e con `bot_attivo` falso.
- Scenario / prova: chi gioca ferma il bot con la pausa in mezzo a una lotta; un nemico uccide il personaggio in quei
  0,35 s: `_muori` chiama `Crescita.morte`: l'essenza di chi gioca va a zero e diventa un resto nel punto dove è morto il
  bot (e `Memoria.morte_con_aiuto()` se l'aiuto è acceso).
- Gravità: minore
- Certezza: probabile (finestra breve, letta dal codice)
- Proposta: mettere `Dispositivo.bot_attivo = false` dentro `dopo_il_bot`, dopo `_nuova_stanza()` (o rendere intoccabile
  il personaggio appena il bot si ferma).

### C-17  Dopo un finale la soglia resta aperta: il ciclo sale di uno a ogni tocco
- Dove: script/finale.gd:26-32 e 43-49; script/soglia.gd:51-56; script/principale.gd:677-694
- Cosa: i sigilli restano per sempre, quindi `Finale.disponibili()` resta pieno; `conclude` fa `ciclo += 1` ogni volta.
- Scenario / prova: visto il finale, "Nuovo sogno", cammino fino alla soglia (x 2600) e scelgo ancora: ciclo 2, 3, 4...
  senza rigiocare niente; i nemici prendono +50% di vita per ciclo.
- Gravità: minore
- Certezza: certa
- Proposta: una scelta di Vincenzo; la più piccola: ricordare in Crescita il ciclo in cui si è visto il finale e aprire
  la soglia solo dopo aver ribattuto i boss in quel ciclo (sigilli col numero del ciclo).

### C-18  Liberare un resto con un fantasma più forte già da parte butta via l'essenza
- Dove: script/crescita.gd:221-226 (`fantasma = maxi(fantasma, q)`)
- Scenario / prova: ho un fantasma da 30 tenuto da parte, muoio con 20 di essenza, trovo il resto e scelgo "Libera": il
  resto sparisce, il fantasma resta 30, le 20 di essenza non vanno da nessuna parte.
- Gravità: minore
- Certezza: certa
- Proposta: sommare (`fantasma += q`, con un tetto) oppure non offrire "Libera" se il fantasma tenuto è più forte.

### C-19  Il premio della Velata (+50 essenza) non fa salire di livello
- Dove: script/npc.gd:274 (`Crescita.essenza += 50`), contro script/crescita.gd:169-180
- Scenario / prova: missione compiuta: l'essenza supera il costo del livello ma livello e punti non cambiano finché non
  si raccoglie un'altra scheggia.
- Gravità: minore
- Certezza: certa
- Proposta: `Crescita.raccogli_essenza(50)`.

### C-20  Gli ultimi cambi di Crescita non si salvano quando l'app va in secondo piano o si cambia posto
- Dove: script/partita.gd:135-138 (in pausa dell'app si salva solo Partita); script/crescita.gd:311 e 389 (usi d'arma
  ogni 20, mappa ogni 5 celle); script/altare.gd:41 (`patti_sogno += 1` senza `Crescita.salva()`);
  script/salvataggio.gd:132-135 (`cambia_posto` azzera senza salvare prima)
- Scenario / prova: 19 colpi verso l'evoluzione dell'arma, 4 celle di mappa nuove o un patto appena accettato, poi Android
  chiude l'app (o si cambia posto dal titolo): persi.
- Gravità: minore
- Certezza: certa
- Proposta: `Crescita.salva()` in `Partita._notification` (se `attiva`) e in testa a `Salvataggio.cambia_posto`; una
  `Crescita.salva()` nell'altare.

### C-21  I tasti a schermo spostati si salvano solo premendo "Fatto"
- Dove: script/hud.gd:674-685 (`sposta_tasto`, `scala_tasto` non salvano), 698-724 circa (salva solo `modifica_tasti(false)`)
- Scenario / prova: sposto i tasti e invece di "Fatto" premo Home o chiudo l'app: al riavvio sono tornati dov'erano.
- Gravità: minore
- Certezza: probabile (non ho letto cosa fa il tasto Indietro in quel modo)
- Proposta: salvare al rilascio del dito (fine del trascinamento) e dopo ogni + o −.

## Dubbi (senza scenario sicuro o da decidere)

- Morte e chiusura dell'app: `Partita.salva` non scrive mentre il giocatore è MORTO (partita.gd:59), mentre
  `Crescita.morte` ha già salvato. Chiudendo l'app nei 0,6 s dopo la morte, Continua riparte vivo nello stesso sogno con
  zaino, tasca e monete (l'essenza è già un resto). Sembra una scappatoia più che un difetto.
- `Ospiti.dai` con le monete (ospiti.gd:131-140): Crescita si salva subito, le monete stanno in Partita (ogni 20 s):
  una chiusura brusca in mezzo ridà le monete.
- `Salvataggio.FILE_CLOUD` non ha i posti 2 e 3, traguardi, consigli, comandi, tasti: se un giorno il cloud si accende,
  quei dati non viaggiano.
- `Partita.carica` scarta un salvataggio di versione più nuova e il salvataggio dopo lo sovrascrive (solo tornando a una
  versione vecchia dell'app).

---

# Da pulire

### P-01  `Principale._scordati_il_riposo` mai chiamata
- Dove: script/principale.gd:405-406
- Cosa: nessun chiamante (cercata in script/, test/, strumenti/, dati/, livelli/, .github/); `punto_riposo = null` è scritto
  a mano alle righe 472, 593, 1110.
- Certezza: certa
- Proposta: usarla lì (e in C-04) oppure toglierla.

### P-02  Campi salvati o portati in giro e mai riletti
- Dove: script/partita.gd:68 ("arma", vedi commento riga 104); script/principale.gd:565, 617, 637 ("arma" in `porta` e
  `_ritorno`); script/crescita.gd:201 (`resto["sogno"]`: nessuno lo legge; lo passa giocatore.gd:1760)
- Certezza: certa (cercati `["arma"]`, `get("arma"`, `resto.get("sogno"`, `["sogno"]` in tutto script/)
- Proposta: toglierli (in lettura i file vecchi restano validi: i campi in più si ignorano).

### P-03  Salvataggi ripetuti nello stesso istante
- Dove e cosa:
  - script/rifugio.gd:136 e 145 (`deposita`), 155 e 160 (`perdi_zaino`): due scritture di fila;
  - script/scelte.gd:36-41 (`crudele`: una per ospite in `a_tutti` più una), 101-102 (`aiuta_viandante`: `pietosa` salva,
    poi ancora);
  - script/ospiti.gd:85-96 (`nuovo_sogno`: fino a due per ospite più una), dentro `Crescita.nuovo_sogno` che salva ancora;
  - script/nemico.gd:590-604 (`_ricompensa_boss`: fino a cinque scritture nello stesso fotogramma);
  - script/bot.gd:197-198 (`ripristina_stato` salva già, poi `Crescita.salva()`); 192-194 (una scrittura del file delle
    impostazioni per ogni chiave cambiata);
  - script/partita.gd:135-138: APPLICATION_PAUSED e FOCUS_OUT arrivano insieme: due salvataggi;
  - script/menu.gd:771-774: ogni scatto di un cursore riscrive tutto il file delle impostazioni.
- Scenario / prova: ogni `scrivi_cfg` fa quattro operazioni su disco (scrive, rilegge, copia, rinomina).
- Certezza: certa
- Proposta: in Crescita un segno "da salvare" e una sola scrittura a fine fotogramma (con scrittura subito in pausa
  dell'app); per i cursori salvare al rilascio.

### P-04  Il "cloud" è usato solo dalle prove
- Dove: script/salvataggio.gd:61-97 (`FILE_CLOUD`, `pacchetto`, `da_pacchetto`, `invia_al_cloud`); unico uso
  test/prova.gd:8980-8989
- Cosa: punto d'aggancio voluto (riga 40). `da_pacchetto` non usa la scrittura sicura che il commento promette (niente
  rilettura, niente .bak, esito della rinomina ignorato) e non ricarica lo stato in memoria.
- Certezza: certa
- Proposta: lasciarlo, segnato "usato solo dalle prove", oppure farlo passare da `scrivi_cfg` quando servirà.

### P-05  Commenti che dicono il contrario del codice
- Dove:
  - script/crescita.gd:80 "le prove ne usano uno a parte": le prove usano il file vero (vedi C-11);
  - script/luoghi.gd:87 "ne resta almeno uno finché c'è resa": con un forziere solo e resa 0,3 il conto alla riga 101
    dà `floori(1 * 0.3 + 0.5)` = 0;
  - script/impostazioni.gd:28 e 54: due commenti di altre righe rimasti attaccati in coda ("schermata con FPS...",
    "raggi di luce dalle finestre...");
  - script/partita.gd:2-5: dice che si riparte "dall'inizio della stanza", ma dalla riga 41 si riparte dall'altare;
  - CLAUDE.md, sezione "Primo avvio" ("LEZIONI [id, tastiera, controller, tocco, contatore]"): in consigli.gd le voci hanno quattro
    campi, non cinque.
- Certezza: certa
- Proposta: correggere i commenti (per luoghi.gd decidere quale dei due è giusto: `maxi(1, ...)` se deve restarne uno).

### P-06  `Luoghi._dati()` rilegge e analizza il JSON a ogni chiamata
- Dove: script/luoghi.gd:15-17, chiamata da `disponibili` e due volte da `cerca` (38-45), quindi tre letture per ogni
  `Luoghi.cerca` in principale.gd:445 e 449 e per `costruisci`
- Certezza: certa
- Proposta: tenerlo in una variabile statica come fa `Percorso.dati()`.

### P-07  Consigli: riga morta e conti a ogni fotogramma
- Dove: script/consigli.gd:52-53 (`font_color` impostato due volte: vince `Stile.TESTO`), 171-177 e 187-188 (giro di
  tutte le lezioni e dei contatori, e ancoraggi riscritti, a ogni fotogramma)
- Certezza: certa
- Proposta: togliere la riga 52; fare il giro ogni 0,25 s.

### P-08  `Sogno.riassunto` scrive nella Memoria
- Dove: script/sogno.gd:47-48 (`Memoria.racconta("sogno", ...)` dentro una funzione che sembra solo leggere)
- Scenario / prova: chi la chiama due volte (una prova, un secondo riassunto) scrive due pagine nel quaderno.
- Certezza: certa
- Proposta: spostare la chiamata in `Principale._su_morte`.

### P-09  `Salvataggio.nel_posto` crea la cartella anche solo per calcolare un percorso
- Dove: script/salvataggio.gd:117-122
- Cosa: chiedere il percorso del posto 2 o 3 (anche solo per mostrarlo o cancellarlo) lascia cartelle vuote in user://.
- Certezza: certa
- Proposta: creare la cartella in `cambia_posto` o al momento di scrivere.

### P-10  La stessa logica scritta più volte in principale.gd (taglio naturale: le transizioni)
- Dove: "porta con te" in tre forme (righe 524-532, 584-588, 659-665); chiudi velo, scritta, apri velo ripetuto in
  `_su_morte`, `passa_livello`, `torna_al_rifugio`, `parti_in_spedizione`, `ricomincia_con_velo`, `_togli_velo`;
  l'azzeramento "primo livello + area segreta" uguale alle righe 473-476 e 1111-1114
- Certezza: certa
- Proposta: una sola `_porta_con_te` (con monete e fiasche, vedi C-08), una sola funzione per il cambio dietro il velo,
  una `_azzera_viaggio()`; il blocco 398-700 (rifugio, spedizioni, livelli, area segreta, finale) può diventare un file a
  parte.
