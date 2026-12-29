# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md` ed esito in D-011.
- `qa/plan.md` allineato alle decisioni D-006..D-012: vichinghi, 5 rune, regola della somma, reazioni di M1, soglie approvate.

## In corso
Niente. In attesa che DEV pubblichi l'interfaccia per il bot (M1-D1 f).

## Prossimo passo
M1-Q2 a): leggere `game/README.md`, confrontarlo con "Cosa serve da DEV per M1-Q2" in `qa/plan.md`, segnalare a DEV ciò che manca, poi scrivere in `game/tests/qa/` un bot `random` che completa un livello.

Passi successivi: b) stili di gioco; c) combinazioni di rune in laboratorio; d) rapporto `qa/reports/m1-balance.md`. Un commit e un push per ciascuno.

## Da sapere
- ART chiede a QA il controllo della tavola dei simboli **prima** della produzione (D-006). Può arrivare durante l'attesa.
- Il bot gira su più processi: 100 livelli in circa un minuto (T-02). Un ciclo GDScript ingenuo con 80 nemici e 60 colpi costa circa 190 µs per passo su Apple M5 Pro.
- Incongruenze segnalate a GM: `vision.md` elenca 9 bindrune fino a M2, `requirements.md` ne prevede 8; non è scritto cosa accade incidendo la terza copia della stessa runa, visto che ne contano 2; D-008 parla ancora del repository come non pubblico.
