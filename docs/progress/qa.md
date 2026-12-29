# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011; `qa/plan.md` allineato.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. 10 simboli su 10 approvati dopo le correzioni di ART (91a8e20).

## In corso
Niente. In attesa che DEV pubblichi l'interfaccia per il bot (M1-D1 f).

## Prossimo passo
M1-Q2 a): leggere `game/README.md`, confrontarlo con "Cosa serve da DEV per M1-Q2" in `qa/plan.md`, segnalare ciò che manca, poi scrivere in `game/tests/qa/` un bot `random` che completa un livello.

Passi successivi di Q2: b) stili di gioco; c) combinazioni di rune in laboratorio; d) rapporto `qa/reports/m1-balance.md`. Un commit e un push per ciascuno.

## Da sapere
- I simboli vanno guardati anche piccoli: il difetto della prima `loyly` non si notava nella tavola ingrandita.
- Aperti da ART, da rivedere con l'interfaccia: carta selezionata (alta), ombra del masso, barra della vita.
- DEV sceglie il fotogramma iniziale delle saette dall'identificativo del colpo: da verificare in Q3 con due Vedette vicine.
- Il bot gira su più processi: 100 livelli in circa un minuto (T-02). Un ciclo GDScript ingenuo con 80 nemici e 60 colpi costa circa 190 µs per passo su Apple M5 Pro.
