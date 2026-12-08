#!/usr/bin/env python3
"""Verifica il rapporto finale di una prova Android."""

import argparse
import json
from pathlib import Path


class ProvaFallita(ValueError):
    pass


def verifica(rapporto):
    if not isinstance(rapporto, dict):
        raise ValueError("Il rapporto deve contenere un oggetto JSON")
    bot = rapporto.get("bot")
    if not isinstance(bot, dict) or bot.get("motivo") != "bot":
        raise ValueError("Manca il rapporto di un giro completato dal bot")
    controlli = bot.get("controlli")
    totale = bot.get("controlli_totali")
    if not isinstance(controlli, list) or not controlli or totale != len(controlli):
        raise ValueError("Elenco dei controlli mancante o incompleto")
    if not all(isinstance(controllo, dict) and type(controllo.get("ok")) is bool for controllo in controlli):
        raise ValueError("Esito mancante per almeno un controllo")
    # Il bot scrive il file una prima volta prima di aggiungere queste due verifiche.
    if [controllo.get("nome") for controllo in controlli[-2:]] != [
        "rapporto salvato e leggibile",
        "nessun errore del motore",
    ]:
        raise ValueError("Il bot non ha ancora scritto le verifiche finali")
    falliti = [str(controllo.get("nome", "")) for controllo in controlli if not controllo["ok"]]
    if bot.get("falliti") != 0 or falliti:
        dettaglio = ", ".join(nome.replace("\n", " ").replace("\r", " ")[:120] for nome in falliti[:5])
        raise ProvaFallita(f"{len(falliti)} su {totale} controlli falliti. {dettaglio}".strip())
    return totale


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("rapporto", type=Path)
    args = parser.parse_args()
    try:
        # Alcuni rapporti si possono leggere mentre Android li sta ancora scrivendo.
        rapporto = json.loads(args.rapporto.read_text(encoding="utf-8"))
        totale = verifica(rapporto)
    except ProvaFallita as exc:
        parser.exit(1, f"Prova Android fallita: {exc}\n")
    except (OSError, ValueError) as exc:
        parser.exit(2, f"Prova Android incompleta: {exc}\n")
    print(f"Prova Android completata: {totale} controlli passati")


if __name__ == "__main__":
    main()
