# NTA — Nuova Traduzione Aperta

Una traduzione italiana della Bibbia con licenza libera **CC BY-SA 4.0**: chiunque può leggerla,
copiarla, stamparla, usarla in app e siti e migliorarla, citando la fonte e pubblicando con la
stessa licenza ciò che ne deriva.

Sito: https://nta-nuova-traduzione-aperta.github.io

La NTA deriva dall'edizione italiana della [Open Translation Bible](https://openbible.uk)
([open-bible](https://github.com/OpenTranslationBible/open-bible)) ed è in revisione libro per
libro sui testi originali.

## Contenuto

| Cartella | Cosa contiene |
|---|---|
| `testo/` | Un file per libro (`41-marco.json`): titoli di sezione e versetti, uno per riga |
| `interlineare/` | Ebraico e greco parola per parola, con numero Strong, gloss inglese e italiana e allineamento al testo NTA |
| `modifiche/` | Elenco mensile delle modifiche al testo, con il motivo di ciascuna |
| `presentazioni/` | Presentazione di ogni libro (tema, scrittore, periodo, contesto, riassunto, versetto chiave, personaggi, visione cristocentrica, struttura), la stessa dell'app HBible; i versetti sono solo riferimenti |
| `edizioni/` | Copertina e testi delle edizioni a stampa con una scelta di libri |
| `meta.json` | Licenza, attribuzione, conteggi |

### Formato di `testo/`

```json
{"book":41,"name":"Marco","abbr":"Mc","verses":[
{"c":1,"v":1,"t":"Giovanni prepara la via","p":1,"x":"Inizio del vangelo di Gesù Cristo, Figlio di Dio,"},
…
]}
```

- `c`, `v` — capitolo e versetto, nella numerazione delle Bibbie italiane
- `x` — testo del versetto; `\n` separa le righe delle parti poetiche e delle citazioni
- `t` — titolo di sezione che precede il versetto (facoltativo)
- `p` — `1` se il versetto apre un paragrafo (facoltativo)
- `n` — nota per il lettore (facoltativa): varianti dei manoscritti, scelte di traduzione; nelle edizioni stampate va a piè di pagina

### Formato di `interlineare/`

Ogni riga è un versetto: `text` è il testo originale (token separati da spazi), `words[i]` descrive
il token `i` (`s` numero Strong, `en` e `it` gloss), `al[i]` è l'indice della parola del versetto
NTA corrispondente (0 = prima parola, -1 = nessuna).

## Come cambia il testo

1. Le proposte (segnalazioni, revisori, revisione assistita da un modello linguistico confrontando
   ogni versetto con la Berean Standard Bible e con ebraico e greco) passano da una revisione umana.
2. Le modifiche approvate entrano qui con un commit e sono elencate in `modifiche/`.
3. A intervalli regolari esce una revisione stabile, chiamata con anno e mese di uscita (`AA.MM`: la
   prima è la **26.11**, novembre 2026), con un tag Git dello stesso nome e i formati scaricabili. Il
   ramo `main` è il testo in revisione. Stato della revisione: https://nta-nuova-traduzione-aperta.github.io/revisione/

### Formati scaricabili

Ogni release (tag `AA.MM`) allega, generati da GitHub Actions con gli script in `strumenti/`:
`nta.pdf` (A5, una colonna, da leggere), `nta.epub`, `nta.json` (tutto il testo in un file),
`nta-libri.zip` e `interlineare.zip`. L'edizione per la stampa (`--formato stampa`, A5 a due colonne, con le
presentazioni dei libri) si genera a parte e non è tra i file della release.
Per generarli in locale: `pip install -r strumenti/requisiti.txt`, poi
`python strumenti/genera.py --formato lettura|stampa|lulu|epub --revisione 26.11 --out <file>`.

### Edizione per lulu.com

`--formato lulu` genera l'interno A5 da caricare su Lulu (brossura, bianco e nero): come `stampa`, ma senza
copertina, tutto in nero, con le pagine pari, apostrofi e virgolette tipografici (solo nel PDF) e il margine interno consigliato da Lulu per quel numero di
pagine (al massimo 800). Alla fine scrive le misure del file di copertina, dorso compreso.

```bash
python strumenti/genera.py --formato lulu --revisione 26.11.3 --solo "19,20,40,41,42,43,44" \
  --copertina "Salmi|Proverbi|Vangeli|Atti degli Apostoli" \
  --caratteri "Nunito Sans|Nunito|9|9.2|0.5" \
  --edizione edizioni/salmi-proverbi-vangeli-atti --out dist/nta-lulu.pdf
```

`--caratteri` sceglie carattere del testo, carattere dei titoli, corpo, corpo dei Salmi e interlinea dei Salmi (in em); senza,
tutto è in Libertinus Serif. `--una-colonna 19,20` mette a una colonna altri libri oltre ai Salmi.

`--edizione` è la cartella con `copertina.typ`, `quarta-di-copertina.md` e, se c'è, `introduzione.md`: oltre all'interno
scrive `dist/nta-lulu-copertina.pdf` (retro, dorso e fronte, con l'abbondanza), con il dorso giusto per le pagine. `--guide`
aggiunge le linee di taglio e di sicurezza, solo per controllo.

`--stampatore` cambia misure, dorso e multiplo delle pagine: `lulu` (predefinito), `sprint24-90g`, `sprint24-80g` (Usomano Diablo,
copertina da 300 g, 5 mm di abbondanza anche sull'interno), `kdp-crema`, `kdp-bianca`. `--margine-interno 16` fissa il margine interno.
Per Sprint24 i due PDF passano poi da `strumenti/prestampa.py` (interno solo nero, copertina in CMYK).

`--introduzione` (facoltativa) è un file di testo: paragrafi separati da una riga vuota, `# ` titolo,
`## ` sottotitolo, `-- ` firma a destra, `*corsivo*`, `**grassetto**`,
righe con `> ` per un versetto citato (l'ultima è il riferimento).

Hai trovato un errore? [Apri una segnalazione](../../issues) indicando libro, capitolo e versetto.

## Licenza

Testo, titoli e interlineare: [CC BY-SA 4.0](LICENSE). Attribuzione suggerita:

> NTA — Nuova Traduzione Aperta, derivata dalla Open Translation Bible (edizione italiana), CC BY-SA 4.0.

Fonti e crediti: [CREDITS.md](CREDITS.md).
