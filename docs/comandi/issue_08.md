# Issue #8: Riferisci 8 (28/11): revisione completa dell'HUD

Copia fedele dall'issue #8 di GitHub (open, aperta il 2026-11-28). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

## Testo

Comando di Vincenzo dalla chat di dialogo ("riferisci", 28/11/2026, ore 18:39). Si segue dopo l'issue 7, in ordine. Vale la regola contro i doppioni (prima si guarda `ROADMAP.md`). Riprende anche i difetti d'interfaccia dell'issue 7 (parte A, punto c): se sono già corretti, si saltano.

## 1. Revisione completa dell'HUD

Tutto quello che sta a schermo durante il gioco va rivisto, nello stile della guida di stile (nero, argento consumato, un solo colore d'accento, scritte sobrie) e leggibile su ogni schermo.

- **Vita, stamina e respiro.** Oggi ci sono rombi rossi, una barra verde e dei pallini azzurri. Vanno resi leggibili e coerenti fra loro, nello stesso stile, nella stessa zona e con le stesse proporzioni. Quando si perde vita, stamina o respiro, il cambio si deve vedere bene.
- **Testi in alto a sinistra** ("Sogno 13", "Magia 2 Dardi 8 [Frecce 10]"). Oggi sono testo semplice. Servono icone chiare con il loro numero, e l'arma scelta va evidenziata in modo più elegante delle parentesi quadre.
- **Tasti a schermo:**
  - dimensioni e posizioni da rivedere;
  - niente testi tagliati (oggi "Frecc" invece di "Frecce");
  - non devono coprire nemici o oggetti importanti;
  - valutare icone al posto delle scritte, mantenendo la leggibilità;
  - trasparenza regolabile.
- **Scritta del bot in alto** ("Bot livello 2 · partita (23) · premi pausa per fermarlo"): meno invadente, ma sempre chiara.
- **Messaggi, didascalie e scritte del forziere:** stesso stile e nessuna sovrapposizione.
- **Leggibilità ovunque:** al buio, sott'acqua, nella nebbia, con le luci forti e nei formati di schermo dei telefoni (per esempio 1496x672 del Pixel). L'HUD non deve mai sparire sullo sfondo.
- **Impostazioni** (scheda adatta, per esempio Gioco o Accessibilità): dimensione e trasparenza dell'HUD e dei tasti, con il ritorno ai valori consigliati. Ogni chiave nuova ha la sua voce nel menu, come da regola.
- **Controllo:** foto di tutto l'HUD in ogni situazione (vita piena e bassa, stamina, respiro sott'acqua, pozioni attive, armi diverse, bot acceso) e una prova automatica in `test/prova.gd`: testi non tagliati, nessuna sovrapposizione fra elementi dell'HUD, tasti dentro lo schermo.
- Si corregge il difetto, non si toglie niente che funziona: ogni informazione che c'è oggi resta, se serve rappresentata meglio.

## 2. Punto mancante dall'issue 1 (da aggiungere in roadmap)

- **Le magie si possono imparare anche dagli NPC**, non solo trovare (dall'issue 1, parte C "Crescita del protagonista"). Oggi la roadmap, fase 7.3, dice solo "magie trovate che crescono con l'uso". Va aggiunto.

## Commento del 2026-11-28

Letta a fine versione 0.1.45 e messa in roadmap (commit b68aed9). Resta aperta finché non è fatta.

1. **Revisione completa dell'HUD**: **messo in roadmap**, fase 11.4. Nella coda viene subito dopo l'armonia (11.2) e prima della partita completa del bot. Una parte era **già presente, saltata**: la 0.1.45 scrive "Frecce" per intero e rende quasi trasparenti i tasti con un nemico sotto.
2. **Magie imparate dagli NPC**: **messo in roadmap**, fase 7.3.
