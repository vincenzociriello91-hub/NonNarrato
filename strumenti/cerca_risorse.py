#!/usr/bin/env python3
"""Cerca risorse CC0 su Sketchfab (modelli) e Freesound (suoni), le scarica e scrive LICENZA.txt.

Uso (lo lancia il workflow "Cerca risorse", ma funziona anche a mano):
  SKETCHFAB_TOKEN=... python3 strumenti/cerca_risorse.py --fonte sketchfab --query coral --tema coralli --uscita DIR
  FREESOUND_TOKEN=... python3 strumenti/cerca_risorse.py --fonte freesound --query "sea waves" --tema mare --uscita DIR
  python3 strumenti/cerca_risorse.py --prova          # controlli senza rete

Regole (CLAUDE.md, riga 63b): solo CC0, licenza ricontrollata sulla scheda della singola risorsa,
ogni file registrato in LICENZA.txt (nome, autore, indirizzo, licenza, data, modifiche).
I token si leggono solo dall'ambiente e non si stampano mai.
"""
import argparse, datetime, io, json, os, re, sys, urllib.parse, urllib.request, zipfile

MAX_MODELLO = 30 * 1024 * 1024   # oltre questo peso il modello non entra nel gioco
MAX_SUONO_S = 60.0               # suoni più lunghi di un minuto non servono come effetti
CC0_FREESOUND = "http://creativecommons.org/publicdomain/zero/1.0/"


def chiedi(url, intestazioni=None, binario=False):
    """GET con messaggi che non contengono mai il token."""
    richiesta = urllib.request.Request(url, headers=intestazioni or {})
    try:
        with urllib.request.urlopen(richiesta, timeout=60) as r:
            dati = r.read()
    except Exception as e:
        raise RuntimeError("richiesta fallita (%s): %s" % (urllib.parse.urlsplit(url).netloc, type(e).__name__))
    return dati if binario else json.loads(dati)


def nome_file(testo):
    return re.sub(r"[^a-z0-9]+", "_", testo.lower()).strip("_")[:40] or "senza_nome"


def e_cc0_sketchfab(scheda):
    return ((scheda.get("license") or {}).get("slug") or "") == "cc0"


def e_cc0_freesound(scheda):
    return (scheda.get("license") or "") == CC0_FREESOUND


def registra(cartella, riga):
    percorso = os.path.join(cartella, "LICENZA.txt")
    vecchio = open(percorso, encoding="utf-8").read() if os.path.exists(percorso) else (
        "Risorse esterne CC0 (ordine di ricerca: CLAUDE.md, riga 63b).\n"
        "Una voce per file: nome | autore | indirizzo | licenza | data | modifiche\n\n")
    with open(percorso, "w", encoding="utf-8") as f:
        f.write(vecchio + riga + "\n")


def gia_registrata(cartella, chiave):
    percorso = os.path.join(cartella, "LICENZA.txt")
    return os.path.exists(percorso) and chiave in open(percorso, encoding="utf-8").read()


def sketchfab(args, cartella):
    token = os.environ.get("SKETCHFAB_TOKEN", "")
    if not token:
        sys.exit("manca SKETCHFAB_TOKEN")
    q = urllib.parse.urlencode({"type": "models", "q": args.query, "downloadable": "true",
                                "license": "cc0", "count": 24, "sort_by": "-likeCount"})
    trovati = chiedi("https://api.sketchfab.com/v3/search?" + q).get("results", [])
    presi = 0
    for m in trovati:
        if presi >= args.massimo:
            break
        uid = m["uid"]
        scheda = chiedi("https://api.sketchfab.com/v3/models/" + uid)   # licenza dalla scheda vera
        if not e_cc0_sketchfab(scheda) or not scheda.get("isDownloadable", False):
            print("saltato (non CC0 o non scaricabile):", uid[:8])
            continue
        if gia_registrata(cartella, uid):
            print("già presente:", uid[:8])
            continue
        dl = chiedi("https://api.sketchfab.com/v3/models/%s/download" % uid,
                    {"Authorization": "Token " + token})
        voce = dl.get("glb") or dl.get("gltf")
        if not voce or voce.get("size", 0) > MAX_MODELLO:
            print("saltato (formato o peso):", uid[:8])
            continue
        dati = chiedi(voce["url"], binario=True)
        base = "%s_%s" % (nome_file(scheda.get("name", uid)), uid[:8])
        if dl.get("glb"):
            with open(os.path.join(cartella, base + ".glb"), "wb") as f:
                f.write(dati)
            modifiche = "nessuna (glb originale)"
        else:
            with zipfile.ZipFile(io.BytesIO(dati)) as z:
                z.extractall(os.path.join(cartella, base))
            modifiche = "estratto lo zip glTF nella cartella %s/" % base
        autore = (scheda.get("user") or {}).get("displayName", "sconosciuto")
        registra(cartella, "%s | %s | %s | CC0 1.0 | %s | %s | id %s" % (
            scheda.get("name", uid), autore, scheda.get("viewerUrl", ""), oggi(), modifiche, uid))
        presi += 1
        print("preso:", base)
    print("sketchfab: %d risorse" % presi)


def freesound(args, cartella):
    token = os.environ.get("FREESOUND_TOKEN", "")
    if not token:
        sys.exit("manca FREESOUND_TOKEN")
    auth = {"Authorization": "Token " + token}
    q = urllib.parse.urlencode({"query": args.query, "filter": 'license:"Creative Commons 0"',
                                "fields": "id", "page_size": 30, "sort": "rating_desc"})
    trovati = chiedi("https://freesound.org/apiv2/search/text/?" + q, auth).get("results", [])
    presi = 0
    for r in trovati:
        if presi >= args.massimo:
            break
        sid = r["id"]
        scheda = chiedi("https://freesound.org/apiv2/sounds/%s/?fields=id,name,username,license,url,previews,duration" % sid, auth)
        if not e_cc0_freesound(scheda) or scheda.get("duration", 999) > MAX_SUONO_S:
            print("saltato (non CC0 o troppo lungo):", sid)
            continue
        if gia_registrata(cartella, "id %s" % sid):
            print("già presente:", sid)
            continue
        url = (scheda.get("previews") or {}).get("preview-hq-ogg")
        if not url:
            continue
        base = "%s_%s" % (nome_file(scheda.get("name", str(sid))), sid)
        with open(os.path.join(cartella, base + ".ogg"), "wb") as f:
            f.write(chiedi(url, auth, binario=True))
        registra(cartella, "%s | %s | %s | CC0 1.0 | %s | anteprima ogg ad alta qualità di Freesound, non toccata | id %s" % (
            scheda.get("name", sid), scheda.get("username", "sconosciuto"), scheda.get("url", ""), oggi(), sid))
        presi += 1
        print("preso:", base)
    print("freesound: %d risorse" % presi)


def oggi():
    return datetime.date.today().isoformat()


def prova():
    assert e_cc0_sketchfab({"license": {"slug": "cc0"}})
    assert not e_cc0_sketchfab({"license": {"slug": "by"}})
    assert not e_cc0_sketchfab({})
    assert not e_cc0_sketchfab({"license": None})
    assert e_cc0_freesound({"license": CC0_FREESOUND})
    assert not e_cc0_freesound({"license": "http://creativecommons.org/licenses/by/4.0/"})
    assert not e_cc0_freesound({"license": "http://creativecommons.org/licenses/by-nc/3.0/"})
    assert nome_file("Coral Reef (v2)!") == "coral_reef_v2"
    import tempfile
    with tempfile.TemporaryDirectory() as d:
        assert not gia_registrata(d, "abc")
        registra(d, "x | y | z | CC0 1.0 | 2026-12-04 | nessuna | id abc")
        assert gia_registrata(d, "id abc") and not gia_registrata(d, "id abd")
    for var in ("SKETCHFAB_TOKEN", "FREESOUND_TOKEN"):
        os.environ.pop(var, None)
    for f in (sketchfab, freesound):
        try:
            f(argparse.Namespace(query="x", massimo=1), ".")
        except SystemExit as e:
            assert "manca" in str(e)
        else:
            raise AssertionError("senza token deve fermarsi")
    print("PROVA RISORSE ok")


if __name__ == "__main__":
    p = argparse.ArgumentParser()
    p.add_argument("--fonte", choices=["sketchfab", "freesound"])
    p.add_argument("--query")
    p.add_argument("--tema", default="varie")
    p.add_argument("--massimo", type=int, default=5)
    p.add_argument("--uscita", default="risorse")
    p.add_argument("--prova", action="store_true")
    a = p.parse_args()
    if a.prova:
        prova()
    else:
        if not (a.fonte and a.query):
            p.error("servono --fonte e --query")
        tipo = "modelli" if a.fonte == "sketchfab" else "suoni"
        cart = os.path.join(a.uscita, tipo, nome_file(a.tema))
        os.makedirs(cart, exist_ok=True)
        (sketchfab if a.fonte == "sketchfab" else freesound)(a, cart)
