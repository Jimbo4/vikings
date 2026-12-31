# M2, gruppo AA, punti 2-4: rubini, albero, difficile al primo arrivo, battaglia libera

31/12/2026, sul candidato di Gufo c49c71a. Giocatore inesperto dove non è detto altro.

## Rubini e prezzi (D-067, D-073)
`career.gd` gioca carriere intere da zero: pagamenti e prezzi veri, sconfitte comprese, rubini spesi appena bastano per il prossimo nodo utile.

| Livello e difficoltà | Giocatori | Rubini all'arrivo | Vince al primo tentativo | Su tutti i tentativi | Rubini per vittoria, sconfitta |
|---|---|---|---|---|---|
| 1 facile | 16 | 0 (0-0) | 100% | 100% | 10,1 / - |
| 2 facile | 16 | 10 (9-12) | 100% | 100% | 10,7 / - |
| 3 facile | 16 | 21 (19-22) | 94% | 94% | 10,6 / 2,0 |
| 1 medio | 16 | 32 (30-34) | 94% | 94% | 13,7 / 3,0 |
| 2 medio | 16 | 45 (43-49) | 94% | 94% | 14,2 / 3,0 |
| 3 medio | 16 | 60 (56-63) | 88% | 84% | 14,3 / 2,3 |
| 1 difficile | 16 | 75 (70-81) | 31% | 26% | 19,5 / 2,3 |
| 2 difficile | 13 | 98 (92-106) | 31% | 46% | 19,8 / 2,3 |
| 3 difficile | 13 | 121 (114-127) | 38% | 40% | 19,8 / 2,6 |

Chi perde 6 volte di fila smette (4 nella seconda tabella): i giocatori nelle ultime righe sono quindi i più fortunati, e quelle vittorie sono un po' ottimiste. Con 16 giocatori l'errore è circa 23 punti.

- **I prezzi vanno bene:** 150 in tutto. A medio si arriva con circa un quinto dell'albero, a difficile con circa metà.
- Chi compra nodi a caso arriva con gli stessi rubini e vince un po' meno: 80-84% a medio, 15-22% a difficile su tutti i tentativi (misurato prima dell'ondata 11 alleggerita).

Chi invece porta ogni livello fino a difficile prima di passare al successivo:

| Livello e difficoltà | Giocatori | Rubini all'arrivo | Vince al primo tentativo | Su tutti i tentativi | Rubini per vittoria, sconfitta |
|---|---|---|---|---|---|
| 1 facile | 16 | 0 (0-0) | 100% | 100% | 9,8 / - |
| 1 medio | 16 | 10 (9-11) | 75% | 80% | 13,8 / 3,5 |
| 1 difficile | 16 | 24 (22-28) | 31% | 24% | 19,4 / 2,1 |
| 2 facile | 10 | 45 (40-50) | 100% | 100% | 11,0 / - |
| 2 medio | 10 | 56 (52-62) | 90% | 91% | 14,7 / 4,0 |
| 2 difficile | 10 | 72 (67-76) | 40% | 43% | 19,9 / 2,2 |
| 3 facile | 10 | 94 (90-101) | 100% | 100% | 10,7 / - |
| 3 medio | 10 | 105 (100-112) | 100% | 100% | 15,1 / - |
| 3 difficile | 10 | 120 (115-126) | 50% | 30% | 20,0 / 2,8 |

## Monete risparmiate: tetto di 3 rubini (D-073)
| A facile, 12 giocatori | Senza tetto | Con il tetto |
|---|---|---|
| "9 torri e basta": rubini per vittoria, livello 1 | 24 | 12 |
| Rubini alla fine dei tre livelli facili | 84 | 37 |
| Chi gioca normalmente | 32 | 32 |

Restavano 160-200 monete, cioè 16-20 rubini. Con il tetto la tattica rende circa 7 rubini in 8 minuti quando si ripete, contro 6 in 7,5 giocando normalmente: non conviene più giocare male. Con 5 o 7 torri si perde quasi sempre.

## Perdere apposta e ripetere
- **Perdere apposta non conviene:** senza torri, 1 rubino in 2,5 minuti.
- **Ripetere un livello già vinto** rende circa 6 rubini a ogni difficoltà; il facile è il più rapido (7,5 minuti contro 10). Per comprare tutto l'albero così servono circa 19 partite: si può fare, ma non è una scorciatoia.

## Difficile al primo arrivo
Con l'albero di chi arriva (74 rubini) il muro era l'ondata 11, quasi metà delle sconfitte nel livello 1 e nel 3. Alleggerita: livello 1 da 1,0 a 0,7, livello 3 da 0,7 a 0,5. Su 80 partite: **livello 1 38%, livello 3 31%.** Con soli 24 rubini, livello 1: 25% su 40 partite.

| Sconfitte a difficile nelle carriere | Totale | Ondate 1-10 | 11 | 14-15 | 17-20 |
|---|---|---|---|---|---|
| Livello 1, 74 rubini e oltre | 37 | 6 | 0 | 17 | 11 |
| Livello 2, stesso percorso | 15 | 1 | 1 | 6 | 4 |
| Livello 3, stesso percorso | 18 | 1 | 1 | 6 | 8 |
| Livello 1, dai 24 rubini | 31 | 8 | 3 | 13 | 5 |
| Livello 2, stesso percorso | 13 | 2 | 0 | 5 | 3 |
| Livello 3, stesso percorso | 16 | 0 | 1 | 5 | 6 |

Le prime 10 ondate non sono un muro. Chi arriva con 24 rubini perde però alla 7 cinque volte su 31: è la prima da alleggerire se l'utente trova duro l'inizio.

## Battaglia libera: nessuna tattica nuova dominante
Il bot `juggle_bot.gd` posa durante l'ondata la zattera che allunga di più la strada delle barche in campo e, con Barba di Njord, la toglie quando la allunga di nuovo o a ondata finita. Giocatore esperto, stesse 40 partite per caso, a difficile con la vita di prima (2,9 / 2,95 / 2,45), perché con quella di oggi si vince quasi sempre.

| | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| Normale | 50% | 38% | 48% |
| Sposta le barche in ogni ondata, molto (fino a 16 zattere) | 35% | 10% | 30% |
| Sposta le barche in ogni ondata, solo se rende | 38% | 10% | 38% |
| Solo dalla 13, con le monete che avanzano | 48% | 35% | 42% |

Le zattere costano più di quanto rendano. Non provato: una persona che le sposta con più astuzia di questo bot.

## Prova dal vivo
Partita intera con i tocchi, senza immagini: 42 controlli, 0 errori, 20 ondate. Riepilogo dei rubini, trascinamento dell'albero e zattere posate con il dito durante l'ondata **non** sono in questa prova: li coprono solo i test di DEV.

## Strumenti
`career.gd`, `juggle_bot.gd`. In `balance.py`, `--loadout arrival` gioca con l'albero di chi arriva la prima volta e controlla i traguardi di D-068.
