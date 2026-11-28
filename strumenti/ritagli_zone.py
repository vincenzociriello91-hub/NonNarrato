#!/usr/bin/env python3
"""Ritagli a grandezza piena delle foto di zona, per la revisione da critico prima di ogni pubblicazione.

Uso: python3 strumenti/ritagli_zone.py CARTELLA_FOTO CARTELLA_RITAGLI
Ogni foto (di strumenti/foto_zone.gd, 1496x672) diventa due metà sinistra/destra a grandezza piena:
a questa scala si vedono materiali, contorni, sovrapposizioni e oggetti fuori stile, che nelle foto
rimpicciolite sparivano (lezione della 0.1.46).
"""
import os
import sys

from PIL import Image


def main() -> None:
    sorgente, uscita = sys.argv[1], sys.argv[2]
    os.makedirs(uscita, exist_ok=True)
    for nome in sorted(f for f in os.listdir(sorgente) if f.endswith(".png")):
        foto = Image.open(os.path.join(sorgente, nome)).convert("RGB")
        w, h = foto.size
        for i, (a, b) in enumerate([(0, w // 2), (w // 2, w)]):
            pezzo = foto.crop((a, 0, b, h))
            percorso = os.path.join(uscita, "%s_%s.png" % (nome[:-4], "sx" if i == 0 else "dx"))
            pezzo.save(percorso)
            print(percorso)


if __name__ == "__main__":
    main()
