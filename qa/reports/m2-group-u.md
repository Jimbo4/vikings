# M2, gruppo U: boss a tacche, stretti e tre classi di cuori

**Esito:** con i valori qui sotto, a medio l'inesperto vince il 79-88%, salva in media 3,8-4,4 vichinghi e spezza una tacca nei primi due duelli nel 70-76% delle partite. A difficile l'esperto vince il 47-50%. Restano aperti: le zattere nel livello 2, "senza fusioni" a difficile e la durata del livello 3.

Misurato con i cuori di D-055 (565601a), albero vuoto, su semi non usati per tarare. 40 partite per caso a medio (80 nei livelli 1 e 3), 36 a difficile (errore circa 15 punti).

## Che cosa ho scoperto

1. **I boss volanti dividono i giocatori in due.** Conta la torre estratta al terzo guardiano: contro i corvi, con 40 monete, l'Arciere regge 6,4 e le Aquile 2,4. Con la forma approvata chi aveva l'Arciere vinceva il 98%, chi aveva le Aquile il 78%, e nei primi due duelli spesso non spezzava nulla. **Le navi invece le colpiscono tutti**: fanno perdere vichinghi a tutti nella stessa misura.
2. **Kraken:** ogni tentacolo tagliato gli toglie l'8% della vita massima. Bastano 12-13 tentacoli, qualunque sia la vita: per questo `hp_factor` lo cambia poco.
3. **Correzione al mio rapporto precedente:** il bot esperto dava alle Aquile metà del loro valore e quasi non le costruiva. Corretto quello, a difficile nel livello 1 Arciere e Aquile valgono uguale (55% e 50%). Le Aquile restano come sono: a 6 monete, da sole, vincerebbero il 94% quando sono in mano.

## Proposta unica

**Medio**, `shapes.json`, `duels.hp_factors` per le ondate 1-20 (`most` non cambia):

`[0.5, 0.55, 0.65, 0.35, 0.8, 0.45, 0.72, 1.0, 0.65, 1.1, 0.4, 0.91, 1.05, 0.6, 0.7, 1.1, 0.8, 1.2, 1.3, 1.3]`

`difficulties.medium.hp_factor`: **1.0** / 1.2 / 1.25 (oggi 1.1 / 1.2 / 1.25). Duelli, tutti con `boss: true`, al posto di quelli di oggi:

| Ondata | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| 12 | `fire_ship` 68.7 | `fire_ship` 53.4 | nessuno |
| 14 | `shield_ship` 83.3 | `shield_ship` 66.8 | `shield_ship` 71.8 |
| 17 | `flagship` 97.7 | `flagship` 81.4 | `shield_ship` 98.1 |
| 20 | `elder_drake` 5.0 | `elder_drake` 5.1 | `kraken` 50.3 |

I numeri sono grandi perché tutte le torri colpiscono la nave per tutta la rotta. Il limite dei dati è 100. Con la barra a tacche si leggono.

**Difficile:** `hp_factor` 2.6 / 2.35 / 2.45 (oggi 2.5 / 2.4 / 2.5); Kraken `hp_factor` 25.
**Facile:** Kraken `hp_factor` 15.

## Risultati

| | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| Medio, inesperto: vittorie (75-90%) | 79% | 88% | 88% |
| ... vichinghi (2-4) | 4,4 | 3,8 | 4,4 |
| ... almeno una tacca nei primi due duelli (circa metà) | 76% | 72% | 70% |
| ... minuti di una vittoria (10-14) | 12,2 | 14,0 | **15,1** |
| Medio, esperto (16 partite): vittorie e vichinghi | 100%, 5,3 | 100%, 5,4 | 100%, 5,1 |
| Difficile, esperto (40-60%) | 50% | 50% | 47% |
| Difficile, senza fusioni (meno del 10%) | 6% | **17%** | **14%** |
| Facile, inesperto (32 partite, almeno 95% e 6 vichinghi) | 97%, 7,8 | 100%, 9,5 | 100%, 8,6 |

**Kraken battuto:** facile 84%, in media 4,8 tacche su 5; medio inesperto 56%; difficile esperto 61% (18 partite). È un finale vero a ogni difficoltà.

A medio resta uno scarto per la torre estratta: nei livelli 1 e 3 con l'Arciere si vince sempre, con le Aquile il 54-79%.

## Zattere e stretti (difficile)

| | Esperto | Senza zattere | Differenza |
|---|---|---|---|
| Livello 1 (72 partite) | 47% | 39% | +8 |
| Livello 2 (72 partite) | 50% | 53% | -3 |
| Livello 3 (72 partite) | 49% | 35% | +14 |

- **Livello 1: l'ipotesi regge in parte.** Chi devia la rotta di proposito (`detour`) vince il 61% contro il 36% di chi non usa zattere: +25, oltre il traguardo di G-29. È una sola serie di 36 partite, con i cuori di prima. L'esperto normale guadagna meno, forse perché compra zattere anche solo per appoggiarci torri.
- **Livello 2: no.** Nemmeno chi devia la rotta guadagna (47% contro 53%, con i cuori di prima). Si comprano circa 8 lastre a partita. Farle durare 7 o 10 ondate invece di 4 non aiuta (31-47%).

## Da decidere (GM)

1. **Livello 2:** accettare che lì le lastre siano una comodità, oppure rivedere la mappa. Con i soli numeri non ho trovato una via.
2. **"Senza fusioni" a difficile:** 14-17% nei livelli 2 e 3. Alzare ancora la vita rischia di portare l'esperto sotto il 40%. Propongo di accettare "meno del 20%" e decidere con le 400 partite finali.
3. **Livello 3 a 15 minuti:** ogni duello ne aggiunge quasi uno. Ne ho già tolto uno.
4. **Gruppo V:** la balena (3 cuori) può sostituire la Nave scudata, che nel livello 3 fa da boss due volte. I boss finali nuovi prendono il posto del Drago dell'ondata 20. Consiglio per tutti: colpibili da ogni torre, o torna il problema del punto 1.

Non provato: Yggdrasil con questa forma, l'inesperto a difficile, "una torre sola" a difficile con i cuori nuovi, barra e annunci a schermo (li guarda GM).

Sistemato in QA: valore delle Aquile nel bot, `test_serpent_chaos.gd` con 3 cuori, `tower_lab.gd`, che non partiva più da quando un livello accetta al massimo 5 torri.
