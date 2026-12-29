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

## In corso
Fermo in attesa delle nuove regole: l'utente ha giocato e cambiano oro, mappa, ondate e sblocco delle torri. La misura di D-022 è stata interrotta prima della verifica finale, quindi **nessun valore è proposto**. Quello che resta utile è in `qa/reports/m1-balance.md`.

## Prossimo passo
- [ ] a) leggere le nuove regole e adattare bot, stili e soglie di `qa/plan.md`.
- [ ] b) rimisurare tutto da zero su una copia del commit indicato: `qa/variants.py` per scegliere i valori, `qa/balance.py` con 400 partite per confermarli.
- [ ] c) rapporto `m1-balance.md` rifatto con una proposta sola, avviso a GM e DEV.
- Dopo: `--pairs`, confronto D-003, Q3 con le prove di D-023.

## Da sapere
- Le prove lunghe si fanno su una copia di `game/` e `qa/`, e si avvisa DEV: falsano le sue misure di prestazioni.
- Uno stile senza `main` è giocato in parti uguali con le rune su ogni torre: senza questo, le varianti non sono confrontabili.
- G-23: gli stili `blind_` restano sopra il 30% per quasi tutti i nemici, perché una torre generica copre più classi. `no_air`, senza niente contro i volanti, vince il 13%.
- Da rivedere in Q3: ombra del masso e barra della vita; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
