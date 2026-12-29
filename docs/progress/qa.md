# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. Approvati anche nello stile semplificato (0188598).
- M1-Q2, strumenti: bot `game/tests/qa/style_bot.gd` con stili in `styles.json`, `qa/balance.py`, laboratorio `rune_lab.gd`. Uso in `qa/plan.md`, sezione "Strumenti".
- M1-Q2, prima misura: `qa/reports/m1-balance.md`. C1 è una proposta sospesa (D-019).

- Bot pronto per zattere a pagamento e Picco dell'aquila (9a90b8d): una zattera è un acquisto valutato come gli altri, gli stili per torre si ricavano dai dati, il conteggio di `test_rune_sum.gd` anche.

## In corso
Niente. In attesa che DEV consegni drago e serpente a pezzi (D-019): **non rimisurare prima**.

## Prossimo passo
Quando DEV avvisa, un commit per passo:
- [ ] a) rileggere `docs/vision.md` e `game/README.md`; aggiungere a `tower_value.gd` i nemici nuovi e il sanguinamento dell'aquila, che oggi non è stimato.
- [ ] b) aggiornare `qa/plan.md` e i test: G-03, G-19, G-22, G-23 (vittorie sotto il 30% se si ignora una classe), G-24 (nemici a pezzi), G-25 (ogni torre con ogni runa).
- [ ] c) `qa/balance.py --seeds 100`, tarare partendo dai valori attuali (D-020), poi 400 partite sulla proposta, `--search 120` e `--pairs`.
- [ ] d) confronto D-003 e rapporto `qa/reports/m1-balance.md` rifatto.

## Da sapere
- La Vedetta domina perché è l'unica contro i volanti, non per il danno. Primo indizio con il Picco dell'aquila, da confermare: domina ancora (100% su 8 partite).
- **Zattere, da confermare:** `maze` vince il 42%, `no_rafts` il 66% (80 partite l'uno). Il percorso lungo va da 16 a 20 caselle ma esce dalla portata delle torri già posate. Il bot `mixed` infatti non ne compra. La stima non conta le caselle nuove su cui costruire né le torri future: può sottovalutarle.
- Le prove lunghe si fanno su una copia di `game/` e `qa/`: DEV modifica il gioco nel frattempo.
- Uno stile senza `main` è giocato in parti uguali con le rune su ogni torre: senza questo, le varianti non sono confrontabili.
- Da rivedere in Q3: carta selezionata, ombra del masso e barra della vita nel gioco vero; fotogramma iniziale dei fulmini con due Vedette vicine; A-07 e A-08.
