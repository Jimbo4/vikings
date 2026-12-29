# M2, gruppo A: limite per tipo e 5 rocce

**Esito: non basta. Con 4 torri per tipo la sola Vedetta vince ancora 40 partite su 40, e le zattere contano poco. Propongo limite 3 e armatura 12 alla Nave scudata: si raggiungono tutti i traguardi del medio tranne quello della Vedetta, che scende al 68%.**

Provato il 29/12/2026 su 9a839d6, livello 1, medio, 40 partite per caso (errore fino a ±15 punti). **Prima di D-034:** con i nemici grandi che tolgono 2 vichinghi invece di 3 tutte le percentuali possono salire, anche quella della Vedetta. Si rimisura nel giro unico del gruppo A.

| Traguardo | Ora | Con la proposta |
|---|---|---|
| Bot di esempio: 25-50% | 30% | 28% |
| Bot di QA, torri miste: almeno 80% | 100% | 82% |
| Senza zattere: almeno 20 punti in meno | **75%, ma falsato** (vedi sotto) | 50% |
| Solo Vedetta: meno del 30% | **100%** | **68%** |
| Solo Picco dell'aquila: meno del 30% | **100%** | 18% |
| Solo Braciere: meno del 30% | 28% | non ripetuto |
| Solo Catapulta: meno del 30% | 0% | non ripetuto |

Le difese con un solo tipo tengono anche le Vedette costruite prima di sbloccarlo.

## Proposta

| File | Voce | Ora | Proposta |
|---|---|---|---|
| `data/rules.json` | `tower_type_max` | 4 | 3 |
| `data/enemies.json` | `shield_ship.armor` | 3 | 12 |

- **Perché l'armatura:** contro la Nave scudata una Vedetta al massimo fa 3 danni a colpo, una Catapulta 66. La classe chiede una risposta propria, come vuole G-23.
- **Prezzo:** le miste sono appena sopra la soglia. Quelle con le rune sul Braciere vincono 6 partite su 10, sul Picco 7.
- **La Vedetta resta sopra il traguardo.** Con limite 2 scende al 35%, ma il bot di esempio crolla all'8%. Consiglio di accettare il 68% per ora: è il risultato di un bot che conosce la rotta. Il bot di esempio con la sola Vedetta vince 10 partite su 40 (misura di DEV, valori attuali).

## Correzione sulle zattere

Senza zattere perde solo lo stile che incide le rune sul Braciere e poi non ne costruisce: 0 su 10. Gli altri tre vincono 30 su 30, come con le zattere. È un limite del bot, e **probabilmente falsava anche il 40 contro 30 con cui avevo proposto le 5 rocce**. Con la proposta la differenza resta anche escludendo quello stile: 27 su 30 con le zattere, 20 su 30 senza.

## Scartato (5-6 partite per stile, solo per orientarsi)

Solo limite 3 o 2; armatura 6 o 9; armatura 6 ai Draghi; ondate finali più dure del 15-40%; ondate 4-6 più facili.

## Non provato

Resa di ogni torre contro le altre quattro classi a parità di oro (seconda metà di G-23); facile e difficile, che DEV sta scrivendo.

Per ripetere: `qa/balance.py --seeds 40 --set rules.tower_type_max=3 --set enemies.shield_ship.armor=12 example mixed no_rafts mono_lookout mono_eagle_peak`.
