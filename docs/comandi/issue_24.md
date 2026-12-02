# Issue #24: Riferisci 24 (01/12): dettagli completi dei punti 7, 8, 9, 10, 12 e 13 dell'issue #23

Copia fedele dall'issue #24 di GitHub (closed, aperta il 2026-12-01). Testo di Vincenzo (comando "riferisci").
Non si cambia: le aggiunte arrivano con issue nuove.

---

**Completa l'issue #23**: alcuni punti lì sono troppo riassunti rispetto a quanto deciso con Vincenzo. Qui ci sono i dettagli e le sue parole. Valgono insieme ai punti della #23, con lo stesso numero.

## Punto 7, profondità del mondo

Le parole di Vincenzo: "il mondo sembra ancora troppo piatto, manca di tridimensionalità; gli elementi sullo sfondo sembrano attaccati e appoggiati uno sull'altro, come quando si disegnava con Paint". Deve sembrare profondo, con più livelli.
- Da 5 a 7 strati di sfondo, ognuno con la sua velocità: i lontani scorrono lenti, i vicini veloci.
- Prospettiva atmosferica: più una cosa è lontana, più è sbiadita, nebbiosa e fredda (verso il blu).
- Sfondo lontano sfocato, come la messa a fuoco di una macchina fotografica.
- Sagome in primo piano davanti al personaggio.
- Nebbia e raggi di luce che passano fra uno strato e l'altro.
- Sfondi costruiti da modelli 3D veri resi in pixel, non disegnati piatti.
- Controllo da fare: nessun elemento dello sfondo deve sembrare "incollato" sopra un altro. Ogni strato ha la sua luce, la sua ombra e il suo bordo che si fonde con quello dietro.

## Punto 8, luce, acqua e riflessi

- Ombre morbide; luce di taglio sui bordi di armature, armi e corpi, come nei video di riferimento.
- Raggi di luce e nebbia volumetrica; bagliore sulle fonti di luce; colori calibrati per ogni mondo.
- Acqua vera: riflessi, rifrazione (ciò che sta sotto il pelo si deforma), onde, schiuma. Serve soprattutto per lo Stretto sommerso del Mondo 1.

## Punto 9, animazioni più fluide

- Oggi le figure vanno a 24 fotogrammi al secondo minimo (`fps_minimo`). Le mosse principali (colpi, schivate, rotolate, salti, corsa, mosse dei nemici e dei boss) vanno portate a 30 o 60, così sembrano più morbide.
- I tempi di gioco non cambiano: il colpo fa male nello stesso istante, cambia solo quanti disegni ci sono in mezzo (`SpriteAnimato.densita`).
- Vale anche per le nuove figure ×2 del punto 6: memoria e peso dei fogli da misurare.

## Punto 10, mondo, menu, schermata d'avvio e HUD vivi

Le parole di Vincenzo: "qualsiasi cosa stai facendo o non stai facendo, il mondo e i personaggi senza di te vivono. Non deve essere statico, deve essere tutto molto più vivo: il menu, la schermata d'avvio, il mondo in sottofondo, tutto quanto vivo".
- **Niente di fermo nel mondo**: torce che tremano, stendardi mossi dal vento, gocce che cadono, polvere, catene che oscillano, corvi e topi.
- **Vita lontana**: figure e creature che passano negli strati di sfondo, cose che succedono anche se chi gioca non le guarda.
- **Nemici con una loro routine** finché non vedono chi gioca: dormono, fanno la ronda, parlano fra loro, mangiano.
- **Menu e schermata d'avvio vivi**: vento, braci, nebbia, il Non Narrato che respira, l'occhio che si muove.
- **HUD che respira**: piccole fiamme e luci sulle icone, barre che pulsano quando si è in pericolo.

## Punto 12, l'occhio (più dettagli)

Le parole di Vincenzo: non si deve capire se è femminile o maschile, né se è destro o sinistro. Si evolve e cambia secondo come giochi (scelte morali, quante volte sei morto). Deve creare inquietudine: "potrebbe essere umano, ma c'ha un qualcosa che non lo rende umano, che ti fa dubitare che sia umano". Può essere l'occhio del Dormiente che ti sogna.
- **Ambiguo**: perfettamente simmetrico, senza il lato della lacrima (non si capisce se è destro o sinistro); niente ciglia lunghe o trucco che facciano pensare a un uomo o a una donna.
- **Quasi umano**: la pupilla a volte si restringe nel modo sbagliato, o per un istante diventa a fessura; l'iride ha disegni che si muovono piano, come acqua o fumo; sbatte le palpebre a un ritmo strano, con ogni tanto una seconda palpebra trasparente; segue il dito sullo schermo; nella pupilla si riflettono cose che sullo schermo non ci sono.
- **Cambia con chi gioca** (dati da `Memoria`, salvataggi, scelte morali, statistiche):
  - morti: più muori, più l'occhio si arrossa, si stanca, si crepa;
  - scelte morali: l'iride va verso il bianco e l'oro se ti avvicini a completare il sigillo, verso il buio e un verde malato se lasci svegliare il Dormiente;
  - nemesi: nella pupilla compaiono i riflessi dei nemici che ti danno la caccia;
  - tempo lontano dal gioco: quando torni dopo tanto, è più aperto, come se ti avesse aspettato.

## Punto 13, rifinitura finale

- **90 e 120 Hz**: opzione nelle impostazioni per gli schermi che li supportano (Pixel 8 Pro e Odin sì), oltre ai 60. Sul Pixel i 120 FPS funzionano già (rapporti 0.1.18 e 0.1.20).
- **Upscaling tipo FSR**: il mondo si disegna a risoluzione più bassa e si ingrandisce in modo intelligente, per guadagnare fotogrammi senza perdere qualità (oggi c'è già il filtro SGSR in `shader/vista.gdshader`: va portato al livello di un FSR vero, compatibile col ×2 del punto 6).
- **Livello "Ultra"** fra le qualità grafiche, con tutto al massimo. Decisione di Vincenzo: si spinge tutto al massimo, senza frenare per il Pixel. I numeri del Pixel restano nei rapporti e li guarda lui.


---
_Generated by [Claude Code](https://claude.ai/code)_
