#!/usr/bin/env python3
"""Prepara per la tipografia i PDF di `genera.py --formato lulu --stampatore sprint24-*` (serve pypdf; per la copertina anche Ghostscript).

  python strumenti/prestampa.py interno   dist/x.pdf dist/interno.pdf
  python strumenti/prestampa.py copertina dist/x-copertina.pdf dist/copertina.pdf --icc PSOcoated_v3.icc

interno: grigio ICC -> DeviceGray (solo nero, K); si ferma se trova un colore. copertina: RGB -> CMYK con il profilo dato
(Fogra51 per la carta patinata: https://sprint24.com/supporto/cosa-allegare/profili-colore-preset-esportazione-pdf/).
In tutti e due scrive TrimBox e BleedBox con l'abbondanza (5 mm).
"""
import argparse
import os
import subprocess
import sys
import tempfile

from pypdf import PdfReader, PdfWriter
from pypdf.generic import ArrayObject, DictionaryObject, NameObject, RectangleObject


def solo_nero(w):
    n = 0
    for ogg in w._objects:
        ogg = ogg.get_object() if ogg is not None else None
        if not isinstance(ogg, DictionaryObject):
            continue
        # risorse di pagina (anche annidate) e spazio colore delle immagini
        for d in (ogg, ogg.get("/Resources", DictionaryObject()).get_object()):
            cs = d.get("/ColorSpace")
            cs = cs.get_object() if cs is not None else None
            voci = cs if isinstance(cs, DictionaryObject) else {"/ColorSpace": cs} if isinstance(cs, ArrayObject) else {}
            for nome, v in list(voci.items()):
                v = v.get_object()
                if isinstance(v, ArrayObject) and v[0] == "/ICCBased":
                    if v[1].get_object()["/N"] != 1:
                        sys.exit("interno: c'è un colore, non solo il nero")
                    (voci if voci is cs else d)[NameObject(nome)] = NameObject("/DeviceGray")
                    n += 1
    return n


def cmyk(ingresso, uscita, icc):
    subprocess.run(["gs", "-q", "-dNOPAUSE", "-dBATCH", "-dSAFER", f"--permit-file-read={icc}", "-sDEVICE=pdfwrite",
                    "-dCompatibilityLevel=1.6", "-sColorConversionStrategy=CMYK", "-sProcessColorModel=DeviceCMYK",
                    f"-sOutputICCProfile={icc}", "-dRenderIntent=1", "-dBlackPtComp=1", "-dEmbedAllFonts=true",
                    "-dAutoRotatePages=/None", f"-sOutputFile={uscita}", ingresso], check=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("cosa", choices=["interno", "copertina"])
    ap.add_argument("ingresso")
    ap.add_argument("uscita")
    ap.add_argument("--icc", help="copertina: profilo CMYK della tipografia")
    ap.add_argument("--abbondanza", type=float, default=5, help="mm")
    a = ap.parse_args()
    with tempfile.TemporaryDirectory() as tmp:
        if a.cosa == "copertina":
            if not a.icc:
                ap.error("per la copertina serve --icc")
            f = os.path.join(tmp, "c.pdf")
            cmyk(a.ingresso, f, os.path.abspath(a.icc))
            w = PdfWriter(clone_from=PdfReader(f))
        else:
            w = PdfWriter(clone_from=PdfReader(a.ingresso))
            print(f"interno: {solo_nero(w)} spazi colore portati a DeviceGray", file=sys.stderr)
        m = a.abbondanza * 72 / 25.4
        for p in w.pages:
            L, H = float(p.mediabox.width), float(p.mediabox.height)
            p.bleedbox = RectangleObject([0, 0, L, H])
            p.trimbox = p.artbox = RectangleObject([m, m, L - m, H - m])
        w.write(a.uscita)


if __name__ == "__main__":
    main()
