#!/usr/bin/env python3
"""Genera PDF ed ePub della NTA dai file in testo/ e da meta.json.

Uso (dalla radice del repo, con `pip install -r strumenti/requisiti.txt`):
  python strumenti/genera.py --formato lettura --revisione 26.11 --out nta.pdf
  python strumenti/genera.py --formato stampa  --revisione 26.11 --out nta-stampa.pdf
  python strumenti/genera.py --formato epub    --revisione 26.11 --out nta.epub
  python strumenti/genera.py --formato stampa  --revisione 26.11 --solo "1:1-3,19:23" --out prova.pdf
  python strumenti/genera.py --formato stampa  --revisione 26.11 --solo "19,20,40,41,42,43,44" \
      --copertina "Salmi|Proverbi|Vangeli e Atti" --out nta-salmi-vangeli.pdf
  python strumenti/genera.py --formato lulu    --revisione 26.11 --solo "19,20,40,41,42,43,44" \
      --copertina "Salmi|Proverbi|Vangeli|Atti degli Apostoli" --edizione edizioni/salmi-proverbi-vangeli-atti --out nta-lulu.pdf

Formati: "lettura" (PDF A5, una colonna), "stampa" (PDF A5, due colonne, edizione economica, con le
presentazioni dei libri: non va nella release pubblica), "lulu" (interno per lulu.com: come "stampa", ma senza copertina, con i
margini di Lulu, in nero e con pagine pari; stampa anche le misure della copertina), "epub" (EPUB 3, copertina e indice per libri e capitoli). --solo limita a libro:capitoli (prove).
"""
import argparse
import glob
import json
import os
import re
import shutil
import sys
import tempfile

QUI = os.path.dirname(os.path.abspath(__file__))
RADICE = os.path.dirname(QUI)
SITO = "https://nta-nuova-traduzione-aperta.github.io"
REPO = "https://github.com/NTA-nuova-traduzione-aperta/bibbia"
FONT = os.path.join(QUI, "font")
FILE_TYPST = ("nta.typ", "copertina.typ", "nta-logo.svg", "nta-logo-inchiostro.svg", "nta-logo-nero.svg")


def filtro(spec):
    """'1:1-3,19:23,24' -> {1: {1,2,3}, 19: {23}, 24: None}"""
    if not spec:
        return None
    out = {}
    for parte in spec.split(","):
        libro, _, caps = parte.strip().partition(":")
        libro = int(libro)
        if not caps:
            out[libro] = None
            continue
        a, _, b = caps.partition("-")
        out.setdefault(libro, set()).update(range(int(a), int(b or a) + 1))
    return out


def presentazione(file_testo, d):
    """presentazioni/NN-libro.json (la scheda dell'app), con il testo NTA del versetto chiave."""
    p = os.path.join(RADICE, "presentazioni", os.path.basename(file_testo))
    if not os.path.exists(p):
        return None
    intro = json.load(open(p, encoding="utf-8"))
    m = re.search(r"(\d+):(\d+)(?:-(\d+))?$", intro.get("keyVerse", ""))
    if m:
        c, a = int(m.group(1)), int(m.group(2))
        b = int(m.group(3) or a)
        testo = [v["x"] for v in d["verses"] if v["c"] == c and a <= v["v"] <= b]
        if testo:
            intro["keyVerseText"] = " ".join(testo)
            intro["keyVerseRef"] = f"{d['name']} {c},{a}" + (f"-{b}" if b != a else "")
    return intro


def curve(x):
    """Apostrofi e virgolette dritti -> tipografici, in tutte le stringhe di x. Solo per la stampa: i testi del repo non cambiano."""
    if isinstance(x, dict):
        return {k: curve(v) for k, v in x.items()}
    if isinstance(x, list):
        return [curve(v) for v in x]
    if not isinstance(x, str):
        return x
    x = re.sub(r"""(^|[\s(\[«“‘—])"(?=\S)""", r"\1“", x).replace('"', "”")
    return re.sub(r"(^|[\s(\[«“—])'(?=\w)", r"\1‘", x).replace("'", "’")


def carica(solo, senza_presentazioni=False):
    sel = filtro(solo)
    libri = []
    for f in sorted(glob.glob(os.path.join(RADICE, "testo", "*.json"))):
        d = json.load(open(f, encoding="utf-8"))
        if sel is not None:
            if d["book"] not in sel:
                continue
            caps = sel[d["book"]]
            if caps is not None:
                d["verses"] = [v for v in d["verses"] if v["c"] in caps]
        lib = {"book": d["book"], "name": d["name"], "abbr": d["abbr"], "verses": d["verses"]}
        intro = presentazione(f, d)
        if intro and not senza_presentazioni:
            lib["intro"] = intro
        libri.append(lib)
    return libri


def qr_svg(percorso, colore="#17191c"):
    import segno

    segno.make(SITO, error="m").save(percorso, scale=1, border=0, dark=colore)


def prepara_typst(tmp, dati):
    for nome in FILE_TYPST:
        shutil.copy(os.path.join(QUI, nome), tmp)
    qr_svg(os.path.join(tmp, "qr-sito.svg"), "#000000" if dati["formato"] == "lulu" else "#17191c")
    with open(os.path.join(tmp, "dati.json"), "w", encoding="utf-8") as fh:
        json.dump(dati, fh, ensure_ascii=False)


# Lulu Book Creation Guide (gennaio 2026): pagine massime -> margine interno consigliato, in mm
MARGINI_LULU = ((60, 13), (150, 16), (400, 25), (600, 29), (800, 32))


def margine_lulu(pagine):
    for massimo, mm in MARGINI_LULU:
        if pagine <= massimo:
            return mm
    sys.exit(f"{pagine} pagine: Lulu ne rilega al massimo 800, dividi l'edizione in più volumi")


def pdf_lulu(dati, fisso=None):
    """PDF dell'interno e numero di pagine; il margine interno cresce con le pagine (o è `fisso`, in mm)."""
    import typst

    with tempfile.TemporaryDirectory() as tmp:
        dati["margine_interno"] = fisso or 25
        while True:
            prepara_typst(tmp, dati)
            compilatore = typst.Compiler(os.path.join(tmp, "nta.typ"), root=tmp, font_paths=[FONT], sys_inputs=ingressi(dati))
            pagine = json.loads(compilatore.query("<pagine>", field="value", one=True))
            serve = fisso or margine_lulu(pagine)
            # si allarga sempre; si stringe solo dal valore di partenza, così il ciclo finisce
            if serve == dati["margine_interno"] or (serve < dati["margine_interno"] and dati.get("_provato")):
                return compilatore.compile(), pagine
            dati["margine_interno"], dati["_provato"] = serve, True


def dorso_lulu(pagine):
    """Dorso della brossura, in mm (formula della Lulu Book Creation Guide)."""
    return round((pagine / 17.48 + 1.524) / 25.4, 3) * 25.4  # Lulu arrotonda al millesimo di pollice


def dorso_a_foglio(spessore, fisso=0.0):
    """Dorso in mm da spessore del foglio (2 pagine) e quota fissa di copertina e colla."""
    return lambda pagine: pagine / 2 * spessore + fisso


# Formato rifilato della copertina, abbondanza (copertina e, se serve, interno), pagine multiple di, dorso: tutto in mm.
# sprint24: configuratore dei libri in brossura fresata (dicembre 2026), copertina da 300 g, interno Usomano Diablo:
#   foglio 0,115 (90 g) o 0,103 (80 g) + 0,652 fissi; le pagine devono essere multiple di 4.
# kdp: guida KDP G201953020 e GVBQ3CMEQW3W2VL6; 0,0025 pollici a pagina la carta crema, 0,002252 la bianca.
A5_POLLICI = {"larghezza": 5.83 * 25.4, "altezza": 8.27 * 25.4, "abbondanza": 3.175, "abbondanza_interno": 0, "multiplo": 2}
A5_SPRINT = {"larghezza": 148.5, "altezza": 210, "abbondanza": 5, "abbondanza_interno": 5, "multiplo": 4}
STAMPATORI = {
    "lulu": {**A5_POLLICI, "dorso": dorso_lulu},
    "sprint24-90g": {**A5_SPRINT, "dorso": dorso_a_foglio(0.115, 0.652)},
    "sprint24-80g": {**A5_SPRINT, "dorso": dorso_a_foglio(0.103, 0.652)},
    "kdp-crema": {**A5_POLLICI, "dorso": dorso_a_foglio(2 * 0.0025 * 25.4)},
    "kdp-bianca": {**A5_POLLICI, "dorso": dorso_a_foglio(2 * 0.002252 * 25.4)},
}


def copertina_lulu(edizione, dati, pagine, st, guide=False):
    """Copertina aperta (retro + dorso + fronte) da <edizione>/copertina.typ e quarta-di-copertina.md."""
    import typst

    with tempfile.TemporaryDirectory() as tmp:
        for f in glob.glob(os.path.join(edizione, "*.typ")) + glob.glob(os.path.join(edizione, "*.svg")):
            shutil.copy(f, tmp)
        quarta = leggi_introduzione(os.path.join(edizione, "quarta-di-copertina.md"))
        with open(os.path.join(tmp, "dati.json"), "w", encoding="utf-8") as fh:
            json.dump({"dorso": st["dorso"](pagine), "larghezza": st["larghezza"], "altezza": st["altezza"],
                       "abbondanza": st["abbondanza"], "libri": dati["copertina"], "quarta": quarta, "guide": guide}, fh, ensure_ascii=False)
        return typst.compile(os.path.join(tmp, "copertina.typ"), root=tmp, font_paths=[FONT])


def misure_copertina(pagine, nome):
    """Copertina in brossura A5 aperta (retro + dorso + fronte), con l'abbondanza su ogni lato."""
    st = STAMPATORI[nome]
    dorso, abb = st["dorso"](pagine), st["abbondanza"]
    return (f"copertina {nome} (brossura A5): dorso {dorso:.2f} mm, file aperto {2 * st['larghezza'] + dorso + 2 * abb:.2f} x "
            f"{st['altezza'] + 2 * abb:.2f} mm con {abb} mm di abbondanza; testi ad almeno 12,7 mm dal taglio")


def leggi_introduzione(percorso):
    """Testo semplice: paragrafi separati da una riga vuota, '# ' titolo, '## ' sottotitolo,
    '-- ' firma a destra, *corsivo*, **grassetto**. Gli a capo dentro un paragrafo non contano, tranne
    nei versetti citati: righe che cominciano con '> ', l'ultima è il riferimento."""
    blocchi = []
    testo = open(percorso, encoding="utf-8-sig").read().replace("\r\n", "\n")
    for grezzo in re.split(r"\n\s*\n", testo.strip()):
        righe = grezzo.split("\n")
        if all(r.startswith("> ") for r in righe):
            blocchi.append({"tipo": "versetto", "righe": [r[2:].strip() for r in righe]})
            continue
        tipo, t = "paragrafo", " ".join(grezzo.split())
        for segno, nome in (("## ", "sottotitolo"), ("# ", "titolo"), ("-- ", "firma"), ("— ", "firma")):
            if t.startswith(segno):
                tipo, t = nome, t[len(segno):]
                break
        pezzi = []
        for m in re.finditer(r"\*\*(.+?)\*\*|\*(.+?)\*|([^*]+|\*)", t):
            stile = "g" if m.group(1) else "c" if m.group(2) else ""
            pezzi.append({"stile": stile, "t": m.group(1) or m.group(2) or m.group(3)})
        if pezzi:
            blocchi.append({"tipo": tipo, "pezzi": pezzi})
    if not blocchi:
        sys.exit(f"{percorso}: introduzione vuota")
    return blocchi


def pdf(dati):
    import typst

    with tempfile.TemporaryDirectory() as tmp:
        prepara_typst(tmp, dati)
        return typst.compile(os.path.join(tmp, "nta.typ"), root=tmp, font_paths=[FONT], sys_inputs=ingressi(dati))


def ingressi(dati):
    """Parametri per copertina.typ (che si compila anche da sola, senza dati.json)."""
    return {"copertina": json.dumps(dati.get("copertina") or [], ensure_ascii=False), "revisione": dati["revisione"]}


def copertina_png(dati):
    import typst

    with tempfile.TemporaryDirectory() as tmp:
        for nome in FILE_TYPST:
            shutil.copy(os.path.join(QUI, nome), tmp)
        return typst.compile(os.path.join(tmp, "copertina.typ"), root=tmp, font_paths=[FONT], format="png", ppi=220,
                             sys_inputs=ingressi(dati))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--formato", choices=["stampa", "lulu", "lettura", "epub"], default="lettura")
    ap.add_argument("--revisione", required=True, help="es. 26.11")
    ap.add_argument("--out", required=True)
    ap.add_argument("--solo", help="libro:capitoli, per le prove")
    ap.add_argument("--copertina", help='edizione con una scelta di libri: parole della copertina, es. "Salmi|Proverbi|Vangeli e Atti"')
    ap.add_argument("--introduzione", help="file di testo con l'introduzione dell'edizione, solo PDF (vedi leggi_introduzione)")
    ap.add_argument("--edizione", help="lulu: cartella dell'edizione (copertina.typ, quarta-di-copertina.md e, se c'è, introduzione.md); "
                                       "scrive anche <out>-copertina.pdf")
    ap.add_argument("--caratteri", help='PDF: "testo|titoli|corpo|corpo dei Salmi|interlinea dei Salmi in em", es. "Nunito Sans|Nunito|9|9.2|0.5"')
    ap.add_argument("--una-colonna", default="19", help="stampa e lulu: libri a una colonna, es. 19,20 (di norma solo i Salmi)")
    ap.add_argument("--stampatore", choices=sorted(STAMPATORI), default="lulu",
                    help="lulu: misure di copertina e interno per un altro stampatore (vedi STAMPATORI)")
    ap.add_argument("--margine-interno", type=float, help="lulu: margine interno fisso in mm, invece di quello consigliato da Lulu")
    ap.add_argument("--guide", action="store_true", help="lulu: linee di taglio e sicurezza sulla copertina, solo per controllo")
    ap.add_argument("--senza-presentazioni", action="store_true", help="stampa: solo il testo biblico")
    a = ap.parse_args()

    meta = json.load(open(os.path.join(RADICE, "meta.json"), encoding="utf-8"))
    # le presentazioni dei libri per ora vanno solo nell'edizione per la stampa
    libri = carica(a.solo, a.senza_presentazioni or a.formato not in ("stampa", "lulu"))
    dati = {
        "formato": a.formato,
        "revisione": a.revisione,
        "attribuzione": meta["attribution"],
        "licenza_url": meta["license_url"],
        "numerazione": meta["numbering"],
        "libri": libri,
        "copertina": [p.strip() for p in a.copertina.split("|")] if a.copertina else [],
    }
    dati["una_colonna"] = [int(x) for x in a.una_colonna.split(",") if x]
    if a.caratteri:
        testo, titoli, corpo, corpo_salmi, interlinea = a.caratteri.split("|")
        dati["caratteri"] = {"testo": testo, "titoli": titoli, "corpo": float(corpo),
                              "corpo_salmi": float(corpo_salmi), "interlinea_salmi": float(interlinea)}
    if a.edizione:
        if a.formato != "lulu":
            ap.error("--edizione vale solo per il formato lulu")
        intro = os.path.join(a.edizione, "introduzione.md")
        if not a.introduzione and os.path.exists(intro):
            a.introduzione = intro
    if a.introduzione:
        if a.formato == "epub":
            ap.error("--introduzione vale solo per i PDF")
        dati["introduzione"] = leggi_introduzione(a.introduzione)
    if a.formato == "epub":
        from epub import scrivi_epub

        with tempfile.TemporaryDirectory() as tmp:
            qr = os.path.join(tmp, "qr.svg")
            qr_svg(qr)
            scrivi_epub(a.out, dati, copertina_png(dati), open(qr, encoding="utf-8").read(), SITO, REPO)
    elif a.formato == "lulu":
        dati["libri"] = curve(dati["libri"])
        dati["introduzione"] = curve(dati.get("introduzione", []))
        st = STAMPATORI[a.stampatore]
        dati["multiplo_pagine"], dati["abbondanza_interno"] = st["multiplo"], st["abbondanza_interno"]
        if st["abbondanza_interno"]:
            dati["larghezza_interno"] = st["larghezza"]
        contenuto, pagine = pdf_lulu(dati, a.margine_interno)
        with open(a.out, "wb") as fh:
            fh.write(contenuto)
        print(f"{pagine} pagine, margine interno {dati['margine_interno']} mm\n{misure_copertina(pagine, a.stampatore)}", file=sys.stderr)
        if a.edizione:
            nome = os.path.splitext(a.out)[0] + "-copertina.pdf"
            with open(nome, "wb") as fh:
                fh.write(copertina_lulu(a.edizione, dati, pagine, st, a.guide))
            print(f"{nome}: copertina", file=sys.stderr)
    else:
        with open(a.out, "wb") as fh:
            fh.write(pdf(dati))
    n = sum(len(l["verses"]) for l in libri)
    print(f"{a.out}: {a.formato}, {len(libri)} libri, {n} versetti", file=sys.stderr)


if __name__ == "__main__":
    sys.path.insert(0, QUI)
    main()
