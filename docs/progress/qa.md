# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011; `qa/plan.md` allineato.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. 10 simboli su 10 approvati dopo le correzioni di ART (91a8e20).

## In corso
M1-Q2, un commit e un push per passo:
- [x] a) `game/tests/qa/style_bot.gd`: un solo bot guidato da parametri, che completa un livello; test di ripetibilità.
- [ ] b) `game/tests/qa/styles.json` con gli stili e `qa/balance.py`, che li gioca e confronta le soglie di `qa/plan.md`.
- [ ] c) `game/tests/qa/rune_lab.gd`: tutti gli insiemi di rune in laboratorio (regola della somma, limiti).
- [ ] d) ricerca di strategie rotte e rapporto `qa/reports/m1-balance.md`.

## Prossimo passo
Il primo passo non spuntato. I numeri in `game/data` stanno ancora cambiando: gli strumenti si rilanciano, i risultati no.

## Da sapere
- I simboli vanno guardati anche piccoli: il difetto della prima `loyly` non si notava nella tavola ingrandita.
- Aperti da ART, da rivedere con l'interfaccia: carta selezionata (alta), ombra del masso, barra della vita.
- DEV sceglie il fotogramma iniziale delle saette dall'identificativo del colpo: da verificare in Q3 con due Vedette vicine.
- Il bot gira su più processi: 100 livelli in circa un minuto (T-02). Un ciclo GDScript ingenuo con 80 nemici e 60 colpi costa circa 190 µs per passo su Apple M5 Pro.
