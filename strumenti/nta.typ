// Impaginazione della NTA (PDF). Legge dati.json, scritto da genera.py.
// Formati: "stampa" (A5, due colonne, economica), "lulu" (come "stampa", interno per lulu.com: senza
// copertina, margini di Lulu, tutto in nero, pagine pari) e "lettura" (A5, una colonna).

#let D = json("dati.json")
#let F = D.formato
#let lulu = F == "lulu"
#let stampa = F == "stampa" or lulu
// lulu si stampa in bianco e nero: nero pieno, i colori diventerebbero grigi retinati
#let blu = if lulu { black } else { rgb("#1d3f7a") }
#let rosso = if lulu { black } else { rgb("#a6231d") }
#let grigio = if lulu { black } else { luma(90) }

// caratteri: di norma Libertinus dappertutto; le edizioni con D.caratteri usano Nunito nei titoli
#let car = D.at("caratteri", default: none)
#let nuovi = car != none
#let f-testo = (if nuovi { car.testo } else { "Libertinus Serif" }, "Noto Serif Hebrew")
#let f-titoli = (if nuovi { car.titoli } else { "Libertinus Serif" }, "Noto Serif Hebrew")
#let corpo = if nuovi { car.corpo * 1pt } else if stampa { 8.4pt } else { 10.5pt }
// testo in carattere da titolo: peso g nelle edizioni con i caratteri nuovi, v (il vecchio) nelle altre
#let tit(size: 1em, g: "extrabold", v: "regular", ..a, t) = text(font: f-titoli, size: size, weight: if nuovi { g } else { v }, ..a, t)
#let maiuscoletto(t) = if nuovi { t } else { smallcaps(t) }
#let colonne = if stampa { 2 } else { 1 }

// edizione con una scelta di libri: le parole della copertina (es. Salmi, Proverbi, Vangeli e Atti)
#let scelta = D.at("copertina", default: ())
#set document(title: (if scelta.len() > 0 { scelta.join(" · ") } else { "La Sacra Bibbia" }) + " · Nuova Traduzione Aperta · " + D.revisione, author: "NTA — Nuova Traduzione Aperta")
#set text(font: f-testo, lang: "it", size: corpo, hyphenate: true)
// le parole ebraiche non vanno spezzate a fine riga
#show regex("[\u{0590}-\u{05FF}]+( [\u{0590}-\u{05FF}]+)*"): it => box(it)
#set par(justify: true, leading: if stampa { 0.5em } else { 0.62em }, spacing: if stampa { 0.5em } else { 0.7em })

// ---------- Pagine iniziali, senza intestazione ----------
// per lulu il margine interno dipende dal numero di pagine: lo calcola genera.py
#let interno = D.at("margine_interno", default: 20) * 1mm
// alcuni stampatori vogliono l'abbondanza anche sull'interno e un A5 da 148,5 mm: la gabbia del testo non cambia
#let abb = D.at("abbondanza_interno", default: 0) * 1mm
#let largo = D.at("larghezza_interno", default: 148) * 1mm
#let extra = largo - 148mm
#set page(width: largo + 2 * abb, height: 210mm + 2 * abb, margin: if lulu { (inside: interno + abb, outside: 15mm + extra + abb, y: 18mm + abb) } else { 18mm }, header: none, footer: none)

// per lulu la copertina è un file a parte: l'interno comincia dal frontespizio
#if not lulu {
  include "copertina.typ"
  if stampa { page[] }
}

// Frontespizio
#page[
  #set align(center)
  #v(38mm)
  #tit(size: 20pt, fill: blu)[La Sacra Bibbia]
  #if scelta.len() > 0 {
    v(3mm)
    if nuovi { tit(size: 11pt, g: "medium", scelta.join(" · ")) } else { text(size: 11pt, style: "italic")[#scelta.join(" · ")] }
  }
  #v(4mm)
  #tit(size: 12pt, g: "bold")[Nuova Traduzione Aperta]
  #v(2mm)
  #tit(size: 9.5pt, g: "medium", fill: grigio)[Revisione #D.revisione]
  #v(1fr)
  #image(if lulu { "nta-logo-nero.svg" } else { "nta-logo.svg" }, width: 18mm)
]

// Colophon
#page[
  #set text(size: 8pt)
  #set par(justify: false)
  #set par(spacing: 1.1em)
  #v(1fr)
  *NTA — Nuova Traduzione Aperta*, revisione #D.revisione. \
  #D.attribuzione

  Il testo è distribuito con licenza Creative Commons Attribuzione – Condividi allo stesso modo 4.0
  (CC BY-SA 4.0): puoi copiarlo, stamparlo, distribuirlo e modificarlo, anche per fini commerciali,
  citando la fonte e distribuendo le opere derivate con la stessa licenza.
  #link(D.licenza_url)

  Testo, storico delle modifiche e segnalazioni: \
  #link("https://github.com/NTA-nuova-traduzione-aperta/bibbia") \
  #link("https://nta-nuova-traduzione-aperta.github.io")

  #grid(columns: (auto, 1fr), gutter: 3mm, align: horizon,
    image("qr-sito.svg", width: 20mm),
    text(size: 7pt, fill: grigio, hyphenate: false)[Inquadra il codice per aprire il sito della NTA: testo aggiornato, download e segnalazioni.])

  #D.numerazione
]

// Ringraziamento
#page[
  #set align(center + horizon)
  #set par(justify: false)
  #text(size: 12pt, style: "italic")[Al Signore.]
  #v(3mm)
  #text(size: 11pt, style: "italic")[La gloria, l'onore e la lode, tutte a Lui]
]
#if stampa { page[] }

// Introduzione dell'edizione (--introduzione), a una colonna, da pagina dispari
#let introduzione = D.at("introduzione", default: ())
#if introduzione.len() > 0 {
  page({
    set text(size: 10pt)
    set par(leading: 0.62em, spacing: 0.62em, first-line-indent: 1.2em)
    let pezzi(b) = b.pezzi.map(p => {
      if p.stile == "g" { strong(p.t) } else if p.stile == "c" { emph(p.t) } else { p.t }
    }).join()
    for b in introduzione {
      if b.tipo == "titolo" { block(below: 7mm, width: 100%, align(center, tit(size: 15pt, fill: blu, pezzi(b)))) }
      else if b.tipo == "sottotitolo" { block(above: 1.4em, below: 0.7em, sticky: true, tit(g: "bold", v: "bold", pezzi(b))) }
      else if b.tipo == "firma" { block(above: 1.4em, width: 100%, align(right, emph(pezzi(b)))) }
      else if b.tipo == "versetto" { block(above: 1.2em, below: 1.2em, inset: (left: 1.2em), { emph(b.righe.slice(0, -1).join(linebreak())); linebreak(); text(size: 0.9em, b.righe.last()) }) }
      else { par(pezzi(b)) }
    }
  })
  if stampa { context if calc.even(here().page()) { page[] } }
}

// Indice dei libri
#page[
  #tit(size: 13pt, fill: blu)[#if scelta.len() > 0 [Libri] else [Libri della Bibbia]]
  #v(4mm)
  #set text(size: if stampa { 8pt } else { 9.5pt })
  // Antico Testamento a sinistra, Nuovo a destra
  #let voce(lib) = context {
    let q = query(label("libro-" + str(lib.book)))
    if q.len() > 0 {
      let p = counter(page).at(q.first().location()).first()
      link(q.first().location())[#lib.name #box(width: 1fr, repeat[.#h(2pt)]) #p]
      linebreak()
    }
  }
  #let gruppo(titolo, libri) = if libri.len() > 0 {
    block(below: 2mm, tit(size: 0.95em, fill: blu, tracking: 0.05em, g: "bold", v: "bold", upper(titolo)))
    for lib in libri { voce(lib) }
  }
  #let at = D.libri.filter(l => l.book <= 39)
  #let nt = D.libri.filter(l => l.book >= 40)
  #if at.len() > 0 and nt.len() > 0 {
    grid(columns: (1fr, 1fr), column-gutter: 6mm, gruppo("Antico Testamento", at), gruppo("Nuovo Testamento", nt))
  } else {
    columns(2, gutter: 6mm, { gruppo("Antico Testamento", at); gruppo("Nuovo Testamento", nt) })
  }
]
#if stampa { context if calc.even(here().page()) { page[] } }

// ---------- Testo ----------
#let marca-cap(libro, c) = [#metadata((libro: libro, c: c)) <cap>]

#let intestazione = context {
  let p = here().page()
  let tutte = query(<cap>)
  let qui = tutte.filter(m => m.location().page() == p)
  let prima = tutte.filter(m => m.location().page() < p)
  let inizio = if qui.len() > 0 and (prima.len() == 0 or qui.first().value.libro != prima.last().value.libro or qui.first().location().position().y < 30mm + abb) { qui.first() } else if prima.len() > 0 { prima.last() } else { none }
  let fine = if qui.len() > 0 { qui.last() } else { inizio }
  if inizio == none { return }
  let a = inizio.value
  let b = fine.value
  // c = 0: pagine della presentazione del libro
  if a.c == 0 and b.c == 0 { a = (libro: a.libro, c: -1); b = a }
  else if a.c == 0 { a = (libro: b.libro, c: 1) }
  else if b.c == 0 { b = a }
  let rif = if a.c == -1 { a.libro + " · presentazione" } else if a.libro != b.libro { a.libro + " " + str(a.c) + " – " + b.libro + " " + str(b.c) } else if a.c == b.c { a.libro + " " + str(a.c) } else { a.libro + " " + str(a.c) + "–" + str(b.c) }
  set text(size: 7.5pt, font: f-titoli, weight: if nuovi { "medium" } else { "regular" })
  let n = counter(page).display()
  if calc.even(p) { [#n #h(1fr) #maiuscoletto(rif)] } else { [#maiuscoletto(rif) #h(1fr) #n] }
}

#set page(
  // lulu: 12,7 mm di sicurezza su ogni lato, testatina compresa
  margin: if lulu { (inside: interno + abb, outside: 13.5mm + extra + abb, top: 19mm + abb, bottom: 14mm + abb) } else if stampa { (inside: 20mm, outside: 11mm, top: 15mm, bottom: 13mm) } else { (inside: 16mm, outside: 14mm, top: 17mm, bottom: 15mm) },
  columns: colonne,
  header: intestazione,
  header-ascent: if lulu { 0.18 * 19mm } else { 35% },
)
#set columns(gutter: 4.5mm)
#set footnote.entry(separator: line(length: 25%, stroke: 0.3pt), gap: 0.3em)
#show footnote.entry: set text(size: corpo * 0.85)
#show footnote.entry: set par(justify: false)

#show heading.where(level: 1): it => {
  set align(center)
  set text(font: f-titoli, size: if stampa { 15pt } else { 18pt }, weight: if nuovi { "extrabold" } else { "regular" }, fill: blu)
  block(above: 2mm, below: if stampa { 5mm } else { 7mm }, it.body)
}

#let num-v(v) = box(tit(size: 0.62em, g: "bold", v: "bold", baseline: -0.38em)[#v])
#let num-cap(c) = box(tit(size: if stampa { 14pt } else { 17pt }, v: "bold", fill: blu, baseline: 0pt)[#c]) + "\u{2060}\u{2002}\u{2060}"
#let titolo(t) = block(above: if stampa { 0.9em } else { 1.2em }, below: 0.45em, sticky: true,
  align(center, tit(g: "bold", v: "bold", size: 0.95em, t)))
#let salmo(c) = block(above: 1.1em, below: 0.3em, sticky: true, align(center, tit(size: 1.05em, fill: blu, maiuscoletto[Salmo #c])))

#let nota(v) = if "n" in v { footnote(v.n) } else { [] }

// ---------- Presentazione del libro (la scheda dell'app) ----------
#let etichetta(t) = block(above: 1.6em, below: 0.5em, sticky: true,
  tit(size: 0.82em, fill: blu, tracking: 0.06em, g: "bold", v: "bold", upper(t)))
#let paragrafi(t) = for p in t.split("\n\n") { par(p.trim()) }
#let presentazione(lib) = {
  let i = lib.intro
  marca-cap(lib.name, 0)
  set text(size: corpo * if nuovi { 0.91 } else { 0.94 })
  set par(justify: true, spacing: 0.8em)
  if "theme" in i {
    block(below: 1.2em, align(center, text(style: "italic", size: 1.06em, i.theme)))
  }
  for (k, nome) in (("author", "Scrittore"), ("period", "Periodo di scrittura"), ("context", "Contesto"), ("summary", "Riassunto")) {
    if k in i { etichetta(nome); paragrafi(i.at(k)) }
  }
  if "keyVerseText" in i {
    etichetta("Versetto chiave")
    block(fill: if lulu { none } else { rgb("#edf3f4") }, stroke: if lulu { 0.4pt + black } else { none }, inset: (x: 0.8em, y: 0.6em), radius: 2pt, width: 100%, {
      set par(justify: false)
      text(style: "italic", i.keyVerseText.replace("\n", " / "))
      linebreak()
      align(right, text(size: 0.9em, fill: if lulu { black } else { luma(80) }, i.keyVerseRef))
    })
    if "keyVerseNote" in i { paragrafi(i.keyVerseNote) }
  }
  if "characters" in i {
    etichetta("Personaggi importanti")
    set par(justify: false, hanging-indent: 1em, spacing: 0.6em)
    for riga in i.characters.split("\n").filter(x => x.trim() != "") {
      let parti = riga.split(" — ")
      if parti.len() > 1 { par[*#parti.first()* — #parti.slice(1).join(" — ")] } else { par(riga) }
    }
  }
  if "christocentric" in i { etichetta("Visione cristocentrica"); paragrafi(i.christocentric) }
  if "outline" in i {
    etichetta("Struttura")
    set par(justify: false, spacing: 0.3em)
    grid(columns: (auto, 1fr), column-gutter: 0.8em, row-gutter: 0.65em,
      ..i.outline.split("\n").filter(x => x.trim() != "").map(riga => {
        let m = riga.match(regex("^([0-9][0-9,:–\\-]*)\\s+(.*)$"))
        if m != none { (text(weight: "bold", m.captures.at(0)), m.captures.at(1)) } else { ([], riga) }
      }).flatten())
  }
  // il libro comincia dalla pagina successiva
  pagebreak(weak: true)
}

// i Salmi a una colonna anche nell'edizione per la stampa (altri libri con --una-colonna)
#let poetici = D.at("una_colonna", default: (19,))
#for lib in D.libri {
  pagebreak(weak: true, to: if stampa { none } else { none })
  let poetico = stampa and lib.book in poetici
  let sal = lib.book == 19
  place(top + center, scope: "parent", float: true, clearance: 2mm, [#heading(level: 1, lib.name)#label("libro-" + str(lib.book))])
  if "intro" in lib { presentazione(lib) }
  // il testo dei libri poetici su una colonna, con il corpo più grande (la presentazione resta a due)
  set page(columns: if poetico { 1 } else { colonne })
  set text(size: if poetico { if nuovi { car.corpo_salmi * 1pt } else { 9.6pt } } else { corpo })
  // interlinea dei versi: nei Salmi delle edizioni con i caratteri nuovi si sceglie a parte
  let interlinea = if poetico and nuovi { car.interlinea_salmi * 1em } else if stampa { 0.5em } else { 0.62em }
  let tra-versetti = if poetico and nuovi { interlinea + 0.08em } else { 0.55em }
  let pezzi = ()        // paragrafo in prosa in costruzione
  let cap = 0
  for v in lib.verses {
    let nuovo-cap = v.c != cap
    let poesia = v.x.contains("\n")
    let righe = v.x.split("\n")
    // chiudi il paragrafo se serve
    if pezzi.len() > 0 and (nuovo-cap or "t" in v or "p" in v or poesia) {
      par(pezzi.join())
      pezzi = ()
    }
    if nuovo-cap {
      cap = v.c
      marca-cap(lib.name, v.c)
      if sal { salmo(v.c) }
    }
    if "t" in v { titolo(v.t) }
    let segno = if nuovo-cap and not sal { num-cap(v.c) } else { num-v(v.v) + "\u{2060}\u{202F}\u{2060}" }
    if poesia {
      block(above: tra-versetti, below: tra-versetti, {
        set par(justify: false, hanging-indent: 1.8em, spacing: interlinea)
        set par(leading: interlinea) if poetico and nuovi
        for (i, r) in righe.enumerate() {
          par([#h(if i == 0 { 0em } else { 0.8em })#if i == 0 { segno }#r#if i == righe.len() - 1 { nota(v) }])
        }
      })
    } else {
      pezzi.push([#segno#v.x#nota(v) ])
    }
  }
  if pezzi.len() > 0 { par(pezzi.join()) }
  [#metadata(none) <fine-libro>]
}

// lulu: numero di pagine pari (o multiplo di 4, secondo lo stampatore); genera.py legge il totale per il margine interno e il dorso
// (l'ultima pagina si prende dalla fine dell'ultimo libro: qui lo stile di pagina è già cambiato)
#if lulu {
  context {
    let ultima = query(<fine-libro>).last().location().page()
    let m = D.at("multiplo_pagine", default: 2)
    let bianche = calc.rem(m - calc.rem(ultima, m), m)
    for _ in range(bianche) { page(columns: 1, header: none)[#hide[.]] }
    [#metadata(ultima + bianche) <pagine>]
  }
}
