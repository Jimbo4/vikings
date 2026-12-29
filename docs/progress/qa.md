# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. Approvati anche nello stile semplificato (0188598).
- M1-Q2, strumenti: bot `game/tests/qa/style_bot.gd` con stili in `styles.json`, `qa/balance.py`, laboratorio `rune_lab.gd`. Uso in `qa/plan.md`, sezione "Strumenti".
- M1-Q2, prima misura: `qa/reports/m1-balance.md`. C1 è una proposta sospesa (D-019).

## In corso
Niente. In attesa che DEV consegni D-019: zattere a pagamento, Picco dell'aquila, cinque classi di nemici.

## Prossimo passo
Quando DEV avvisa, un commit per passo:
- [ ] a) rileggere D-019, `docs/vision.md` e `game/README.md`; aggiornare `style_bot.gd` e `tower_value.gd`: comprare le zattere come ogni altra spesa, torre e nemici nuovi. Oggi il bot posa tutte le zattere in `start`.
- [ ] b) aggiornare `qa/plan.md` e i test: G-03, G-19, G-22, G-23 (vittorie sotto il 30% se si ignora una classe), G-24 (nemici a pezzi), G-25 (ogni torre con ogni runa).
- [ ] c) `qa/balance.py --seeds 100`, tarare, poi 400 partite sulla proposta, `--search 120` e `--pairs`.
- [ ] d) confronto D-003 e rapporto `qa/reports/m1-balance.md` rifatto.

## Da sapere
- La Vedetta domina perché è l'unica contro i volanti, non per il danno.
- Le prove lunghe si fanno su una copia di `game/` e `qa/`: DEV modifica il gioco nel frattempo.
- Uno stile senza `main` è giocato in parti uguali con le rune su ogni torre: senza questo, le varianti non sono confrontabili.
- Da rivedere in Q3: carta selezionata, ombra del masso e barra della vita nel gioco vero; fotogramma iniziale dei fulmini con due Vedette vicine; A-07 e A-08.
- Aperti da ART: in Kenaz + Isa il ghiaccio copre il fuoco (gravità alta).
- Aperti da DEV: Thurisaz e Hagalaz si ostacolano nella generazione 2.
