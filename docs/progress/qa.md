# Avanzamento QA

## Fatto
- M1-Q1: `qa/reports/m1-design-review.md`, esito in D-011.
- Simboli e leggibilità: `qa/reports/m1-symbols.md`. Approvati anche nello stile semplificato (0188598).
- M1-Q2, strumenti: bot `game/tests/qa/style_bot.gd` con stili in `styles.json`, `qa/balance.py`, laboratorio `rune_lab.gd`. Uso in `qa/plan.md`, sezione "Strumenti".
- M1-Q2, prima misura: `qa/reports/m1-balance.md`. C1 è una proposta sospesa (D-019).

- Bot pronto per zattere a pagamento e Picco dell'aquila (9a90b8d): una zattera è un acquisto valutato come gli altri, gli stili per torre si ricavano dai dati, il conteggio di `test_rune_sum.gd` anche.

## In corso
Misura di D-022 sui dati di c88ae49, chiesta da GM: (1) criterio del bot sulle zattere, fatto; (2) prezzi; (3) Corvi; (4) G-23, G-24 e serpente. Una sola proposta di valori in `qa/reports/m1-balance.md`, poi avvisare GM e DEV.

Risultati già ottenuti, 60-100 partite per caso:
- Sola Vedetta 99%, runa principale su Vedetta 99% e su Picco 100%, su Catapulta 47%, su Braciere 53%. Passano quasi solo Corvi (3,6 a partita in `mixed`); Navi, Drago e Serpente quasi mai.
- **Zattere:** la posa migliore possibile copre il 12-18% di rotta in più, e un quadretto vale quanto quattro. Con le torri nelle stesse posizioni, comprarle non aiuta: 98% contro 98%, 87% contro 45%, 98% contro 80%. Senza questo controllo sembrano utili, ma il merito è delle torri messe altrove.
- **Ipotesi in prova:** le zattere valgono poco perché le navi non sono un pericolo. Prima meno pressione dai Corvi e più dalle navi, poi i prezzi.
- **G-23:** gli stili `blind_` vincono dal 58% al 96%, soglia 30%: non rispettata.

## Prossimo passo
- [ ] a) valori per Corvi, navi e Vedetta; poi zattere pagate, gratis e con altri prezzi, sempre contro `no_rafts` (stesse posizioni, nessun acquisto).
- [ ] b) prove su G-24 (serpente) e `rune_lab.gd` con la scena `serpent`.
- [ ] c) 400 partite sulla proposta, `--search 120`, `--pairs`.
- [ ] d) rapporto, avviso a GM e DEV.
- Dopo: confronto D-003; Q3 con le prove di D-023 (avvio normale, tocchi veri, versione web).

## Da sapere
- Le prove lunghe si fanno su una copia di `game/` e `qa/`: DEV modifica il gioco nel frattempo.
- Uno stile senza `main` è giocato in parti uguali con le rune su ogni torre: senza questo, le varianti non sono confrontabili.
- Da rivedere in Q3: carta selezionata, ombra del masso e barra della vita nel gioco vero; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
