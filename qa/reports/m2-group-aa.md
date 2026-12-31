# M2, gruppo AA: Bradipo, medio, difficile e Laguz

31/12/2026, su 8f687a9 (boss di D-067 e spinte di D-066, prima della battaglia libera). Livelli nell'ordine 1 / 2 / 3. Con 20 partite l'errore è circa 20 punti, con 40 circa 14.

## Boss più morbidi
| | Vittorie | Tacche spezzate del boss finale |
|---|---|---|
| Medio, inesperto, 11 rubini | 100 / 100 / 90% | 3,3 / 5,0 / 4,7 su 5 |
| Medio, inesperto, senza albero | 100 / 90 / 80% | 2,5 / 4,9 / 4,7 su 5 |
| Difficile di prima, esperto, 24 rubini | 70 / 40 / 45% | 4,2 / 5,0 / 4,7 su 5 |

Le tacche contano solo le partite arrivate al boss.

## Medio: nemici comuni più robusti (D-069)
Fino a x1,8 nelle ondate 15-20 non cambiava nulla: morivano comunque appena arrivati, come dice l'utente. Vita moltiplicata per 2 / 2,4 / 2,8 / 3,2 / 3,6 / 4 nei livelli 1 e 2, per 1,2 / 1,4 / 1,6 / 1,8 / 2 / 1 nel 3 (alla 20 crescerebbero i tentacoli). Boss invariati.

Esito, 20 partite: 95 / 95 / 85% con 11 rubini, 80 / 75 / 75% senza albero.

## Difficile tarato su una persona (D-068)
A 2,4 / 2,4 / 2,1 l'inesperto con 25 rubini vince 15 / 10 / 0%. Con la sola vita il livello 3 doveva scendere a 1,15. Le sconfitte però sono concentrate: ondata 14 ovunque, 11 e 14 (balena) e 17 (due draghi) nel livello 3.

| | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| `hp_factor` | 2,2 | 2,0 | 1,5 |
| Ondate alleggerite | 14: 1,2 | 14: 1,2 | 11: 0,7; 14: 1,0; 15: 1,4; 16: 1,8; 17: 1,9 con un drago solo |
| Inesperto, 25 rubini (40 partite) | 30% | 25% | 25% |
| Esperto, 25 rubini (20 partite) | 95% | 95% | 100%, provato a 1,6 |

**Correzione dopo il commit candidato di Volpe (98adb3d).** Codice e dati danno le stesse partite della mia misura, a medio e a difficile. Con altre partite però il livello 2 scende: in tutto 17% su 120, non 25%. Livello 1: 27% su 60. Livello 3: 30% su 60. Proposta per il livello 2: `hp_factor` da 2,0 a **1,9**, ondata 11 da 1,0 a **0,7**, ondata 17 da 2,3 a **1,9**; la 14 resta a 1,2. Inesperto: **30% su 80 partite**. Il Tricheco scende a 12325, sopra i 10530 del medio; i nemici comuni del medio arrivano al 91% di quelli del difficile.

Con i valori della tabella, i nemici comuni del medio restano sotto quelli del difficile in ogni ondata, al massimo l'87%. I boss del difficile restano sopra quelli del medio.

## Laguz con le spinte che aspettano (D-066)
- Il difetto è sparito: al primo grado, su tutte le 12 torri, nessuna perde più spinta aggiungendo Raidho.
- Quanto trattiene i nemici in fila, al primo grado: Arciere da 93 a 123, Quercia da 125 a 173, Lancieri da 32 a 41. Braciere, Kraken e Catapulta uguali. **Isa sulle stesse torri fa 321, 468 e 202.** Al quarto grado Laguz guadagna solo il 7-14%.
- Con tutte le rune trasformate in Laguz si arriva all'ondata 8,8 (9,0 prima); con Raidho 9,5, Thurisaz 9,3, Uruz 12,9, Isa 13,9. Prova grossolana: quasi tutte perdono sempre.

**Proposta: lasciare la spinta com'è.** Laguz non esce dalle altre rune.

Resta da prima, non blocca: Isa + Berkano + Laguz sulla stessa torre trattiene circa il 10% in meno di due sole di loro.

## Zattera come primo acquisto
Difficile con 25 rubini, valori di prima, 20 partite: "zattera, poi 5 torri all'ingresso" vince 10 / 0 / 30%, contro 60 / 55 / 45% dello stile migliore. Dentro le soglie di D-062. Chi spende tutto in zattere ha la prima torre dopo una o due ondate.

## Strumenti
Stili `raft_first` e `early_rafts`. `rune_lab.gd` ha `--tower` e `--grade`, `rune_worth.gd` ha `--runes`.
