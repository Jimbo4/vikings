# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. Approvati anche nello stile semplificato (0188598).
- M1-Q2, strumenti: bot `game/tests/qa/style_bot.gd` con stili in `styles.json`, `qa/balance.py`, laboratorio `rune_lab.gd`. Uso in `qa/plan.md`, sezione "Strumenti".
- M1-Q2, prima misura: `qa/reports/m1-balance.md`. C1 è una proposta sospesa (D-019).

- Bot pronto per zattere a pagamento e Picco dell'aquila (9a90b8d): una zattera è un acquisto valutato come gli altri, gli stili per torre si ricavano dai dati, il conteggio di `test_rune_sum.gd` anche.

- Interfaccia approvata a 9a48210: `qa/reports/m1-interface.md`. Prove di D-023: `game/tests/qa/real_launch.gd` (una finestra alla volta) e `qa/web_touch.py`.
- G-24: `game/tests/qa/test_serpent_chaos.gd`, 40 partite casuali, tutto regolare.
- Simboli, rune grandi e piccole, ali del logo: `qa/reports/m1-symbols.md`.

- Terzo giro (G-23, G-27, G-28, G-29) misurato su d8d5197: `qa/reports/m1-balance.md`. Proposta unica: 5 rocce invece di 8, dopo la prova degli amici.

## In corso
Niente.

## Prossimo passo
- [ ] Aspettare la decisione di GM su rocce, Vedetta e G-23.
- [ ] Prima di chiudere M1: 400 partite per stile sui valori finali (`qa/balance.py`), poi Q3.

## Da sapere
- Le prove lunghe si fanno su una copia di `game/` e `qa/`, e si avvisa DEV: falsano le sue misure di prestazioni.
- Il bot valuta le zattere anche come posto per una torre. La torre iniziale è sempre ammessa finché non se ne sblocca una dello stile: `mono_catapult` comincia con le Vedette.
- Il bot può crollare per un cambio di apertura: un salto grande va controllato con le mosse (`--history`) prima di crederci.
- Con pochi semi uno stile senza `main` è diviso in quattro parti, una per torre: guardarle separate.
- Da rivedere in Q3: ombra del masso e barra della vita; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
