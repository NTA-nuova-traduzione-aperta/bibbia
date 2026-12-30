// Copertina (brossura A5): retro + dorso + fronte in una pagina, con l'abbondanza.
// La compila genera.py --formato lulu --edizione <questa cartella>, che passa dorso e testi della quarta.
#let D = json("dati.json")
#let abb = D.abbondanza * 1mm   // abbondanza su ogni lato
#let sic = 12.7mm               // margine di sicurezza dei testi
#let L = D.larghezza * 1mm      // A5 rifilato: cambia di poco con lo stampatore (STAMPATORI in genera.py)
#let H = D.altezza * 1mm
#let dorso = D.dorso * 1mm
#let petrolio = rgb("#034544")
#let terracotta = rgb("#BA411C")
#let crema = rgb("#FDF7EF")
#let riquadri = (("cetra", rgb("#2A8BA3")), ("bussola", rgb("#48845D")), ("pesce", rgb("#FBB938")), ("fiamma", terracotta))

#set page(width: 2 * L + dorso + 2 * abb, height: H + 2 * abb, margin: 0mm, fill: crema)
#set text(font: "Nunito", weight: "medium", fill: petrolio, lang: "it", size: 10pt)

// testo largo esattamente quanto la colonna
#let a-misura(larghezza, corpo) = context {
  let w = measure(text(size: 20pt, corpo)).width
  text(size: 20pt * (larghezza / w), corpo)
}
#let simbolo(i, w, h) = box(width: w, height: h, fill: riquadri.at(i).at(1), align(center + horizon, image(riquadri.at(i).at(0) + ".svg", width: w, height: h, fit: "contain")))
#let titolo-libri = D.libri.join(" · ")

// ---------- Fronte ----------
#let col = L - 2 * sic
#let gap = 2.3mm
#place(top + left, dx: abb + L + dorso, dy: abb, block(width: L, height: H, {
  place(top + center, dy: 14mm, image("logo.svg", width: 75mm))
  place(top + left, dx: sic, dy: 46.5mm, text(weight: "extrabold", top-edge: "cap-height", a-misura(col, [Nuova Traduzione Aperta])))
  place(top + left, dx: sic, dy: 60mm, text(top-edge: "cap-height", a-misura(col, titolo-libri)))
  let w = (col - gap) / 2
  let h = w * 0.945
  place(top + left, dx: sic, dy: H - 14mm - 2 * h - gap, grid(columns: (w, w), rows: (h, h), gutter: gap,
    simbolo(0, w, h), simbolo(1, w, h), simbolo(2, w, h), simbolo(3, w, h)))
}))

// ---------- Dorso: dall'alto in basso, leggibile con il libro appoggiato sul retro ----------
#place(top + left, dx: abb + L, dy: abb, block(width: dorso, height: H, {
  if dorso >= 9mm {
    let k = calc.min(dorso - 6.4mm, 11mm)      // almeno 3,2 mm liberi per parte
    place(center + horizon, rotate(90deg, reflow: true, box(width: H - 2 * sic, height: k, {
      place(left + horizon, image("logo.svg", height: k * 0.8))
      place(left + horizon, dx: k * 0.8 * 2.52 + 6mm, text(weight: "extrabold", size: k * 0.42)[Nuova Traduzione Aperta])
      place(right + horizon, text(size: k * 0.33, titolo-libri))
    })))
  }
}))

// ---------- Retro ----------
#let tip(t) = t.replace("'", "’")
#let pezzi(b) = b.pezzi.map(p => if p.stile == "g" { text(weight: "extrabold", tip(p.t)) } else if p.stile == "c" { emph(tip(p.t)) } else { tip(p.t) }).join()
#place(top + left, dx: abb, dy: abb, block(width: L, height: H, inset: (x: 15mm, top: 17mm, bottom: 14mm), {
  set text(size: 11pt, hyphenate: false)
  set par(leading: 0.72em, spacing: 1.35em, justify: false)
  let ultimo = D.quarta.len() - 1
  for (i, b) in D.quarta.enumerate() {
    if b.tipo == "versetto" {
      block(below: 10mm, stroke: (left: 1.6mm + terracotta), inset: (left: 5mm, y: 1mm), {
        for r in b.righe.slice(0, -1) { text(size: 13pt, weight: "bold", tip(r)); linebreak() }
        v(-1mm)
        text(size: 9.5pt, b.righe.last())
      })
    } else if i < ultimo { par(pezzi(b)) }
  }
  // riga finale: simboli e indirizzo a sinistra; a destra resta lo spazio per il codice a barre
  place(bottom + left, stack(spacing: 4mm,
    stack(dir: ltr, spacing: 1.2mm, ..range(4).map(i => simbolo(i, 10mm, 9.45mm))),
    text(size: 9.5pt, weight: "bold", pezzi(D.quarta.at(ultimo)))))
}))

// Guide per il controllo a video (--guide): taglio, dorso, sicurezza. Mai nel file da caricare.
#if D.guide {
  let riga(..a) = place(top + left, line(stroke: 0.3pt + red, ..a))
  for x in (abb, abb + L, abb + L + dorso, abb + 2 * L + dorso) { riga(start: (x, 0mm), end: (x, 100%)) }
  for y in (abb, abb + H) { riga(start: (0mm, y), end: (100%, y)) }
  for x in (abb, abb + L + dorso) { place(top + left, dx: x + sic, dy: abb + sic, rect(width: L - 2 * sic, height: H - 2 * sic, stroke: (paint: blue, thickness: 0.3pt, dash: "dashed"))) }
}
