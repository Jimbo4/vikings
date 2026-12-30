# Avanzamento: GM

**Fatto:** ruoli, vision, requisiti, piano M1; revisione di QA (D-011); nome (D-007); struttura a 3 livelli, 3 difficoltà, rubini e Yggdrasil (D-015); M1-D1 verificata (45 test verdi).

**Fatto:** terzo giro di M1 (D-026) completo e provato da GM dall'avvio vero, con i valori di D-029. Pubblicato su https://jimbo4.github.io/vikings/ (D-028).

**Fatto:** M2 gruppo A online (26.12.29-e65d6c1), con i pareri dell'utente su trascinamento (D-032) e salto dei vichinghi (D-034). Sito controllato da GM in Chrome con tocchi simulati.

**Fatto:** gruppi B e R online con la grafica provvisoria (26.12.30-bf7aeb3), controllati da GM dall'avvio vero e sul sito. GM ha corretto il pulsante dell'ondata, che era quasi invisibile (`UiKit.lower_top` leggeva il tema di Godot).

**Fatto:** gruppo S online (26.12.30-5031f8f) con i valori di D-044, controllato sul sito con tocchi simulati.

**Fatto:** gruppo G (grafica a tre quarti, D-043) e ondate una alla volta (D-045) online (26.12.30-5d1e8be), controllati da GM dall'avvio vero e sul sito.

**In corso:** QA misura Yggdrasil con le regole nuove (`qa/reports/m2-group-g.md`). DEV divide `actors_view.gd`. ART è fermo; i 9 suoni nuovi (a0f3722) escono con la pubblicazione seguente e l'utente li ascolta giocando.

**Prossimo passo:** raccogliere i pareri dell'utente su gioco, grafica e suoni; decidere sul rapporto di QA; poi scrivere il gruppo C (livello 3, Kraken, Arpione) in `docs/m2.md`. Per ART, facoltativi: Mastro d'ascia con una lama sola, Occhio del falegname meno simile a una croce. Vincolo di QA: il simbolo Stormo non si fa mai girare.

**Da sapere:**
- **L'utente è lontano dal computer per qualche giorno dal 30/12/2026:** niente file locali; tutto ciò che deve vedere o sentire va dentro il gioco online, senza pagine a parte (D-046).
- Le proposte di valori C1 e C2 di QA sono superate da D-026.
- Prima di M3: ricerca nei registri dei marchi per "Next Stop Valhalla".
- Token dell'utente limitati: prove raggruppate (D-027), messaggi brevi.
