# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011; `qa/plan.md` allineato.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. 9 simboli su 10 approvati.

## In corso
Niente. In attesa di due cose:
- da ART: `loyly` ridisegnata e saette nuove, da ricontrollare **prima** della produzione;
- da DEV: interfaccia per il bot (M1-D1 f).

## Prossimo passo
- Se arriva ART: `cd art && uv run pix symbols`, guardare `loyly` a dimensione reale, poi `uv run pix scene shots`; aggiornare `m1-symbols.md`.
- Se arriva DEV, M1-Q2 a): leggere `game/README.md`, confrontarlo con "Cosa serve da DEV per M1-Q2" in `qa/plan.md`, segnalare ciò che manca, poi scrivere in `game/tests/qa/` un bot `random` che completa un livello.

Passi successivi di Q2: b) stili di gioco; c) combinazioni di rune in laboratorio; d) rapporto `qa/reports/m1-balance.md`. Un commit e un push per ciascuno.

## Da sapere
- I simboli vanno guardati anche piccoli: il difetto di `loyly` non si nota nella tavola ingrandita.
- DEV sceglie il fotogramma iniziale delle saette dall'identificativo del colpo: da verificare in Q3 con due Vedette vicine.
- Il bot gira su più processi: 100 livelli in circa un minuto (T-02). Un ciclo GDScript ingenuo con 80 nemici e 60 colpi costa circa 190 µs per passo su Apple M5 Pro.
