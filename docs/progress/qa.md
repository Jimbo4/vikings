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
D-022, sui dati di c88ae49. Proposta **C2**, scelta con prove da 32-60 partite, da confermare con 400:

| Dato | Ora | C2 |
|---|---|---|
| `enemies.hel_raven.hp` | 24 | 14 |
| `enemies.skiff.hp` | 30 | 34 |
| `enemies.shield_ship.hp` | 150 | 195 |
| `enemies.sea_serpent`: testa, corpo, coda | 90, 60, 45 | 180, 120, 90 |
| `towers.lookout.grades` danno | 5, 9, 15 | 4, 7, 11 |
| `rules.raft_costs` | 20, 35, 50, 65 | 10, 15, 20, 25 |
| `rules.intermission` | 15 | 10 |

- **Perché:** i Corvi decidevano le partite e le navi non erano un pericolo; quindi dominava la Vedetta e le zattere, che deviano solo le navi, non servivano.
- **Zattere:** si confrontano sempre con `no_rafts` (`max_rafts: 0`, stesse posizioni). Una build passa dall'80% al 98%, nessuna perde oltre l'errore.
- **Serpente:** con i valori attuali non arriva mai a riva; con C2 circa 0,1-0,3 a partita.

## Prossimo passo
- [ ] a) quando DEV ha finito di misurare le prestazioni: 400 partite per stile su C2 (`qa/balance.py --seeds 400 --set ...`), zattere, `--search 60`.
- [ ] b) rapporto `qa/reports/m1-balance.md` rifatto con C2, avviso a GM e DEV.
- Dopo: `--pairs`, confronto D-003, Q3 con le prove di D-023.

## Da sapere
- Le prove lunghe si fanno su una copia di `game/` e `qa/`, e si avvisa DEV: falsano le sue misure di prestazioni.
- Uno stile senza `main` è giocato in parti uguali con le rune su ogni torre: senza questo, le varianti non sono confrontabili.
- G-23: gli stili `blind_` restano sopra il 30% per quasi tutti i nemici, perché una torre generica copre più classi. `no_air`, senza niente contro i volanti, vince il 13%.
- Da rivedere in Q3: ombra del masso e barra della vita; fotogramma iniziale dei fulmini con due Vedette vicine; Thurisaz a 9 px accanto al pulsante dell'ondata; A-07 e A-08.
