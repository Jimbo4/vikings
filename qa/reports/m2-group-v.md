# M2, gruppo V: boss finali, lupo, balena e fenice

**Esito:** con i valori di partenza Castoro e Tricheco erano troppo robusti: a medio l'inesperto vinceva il 50% e il 40% nei livelli 1 e 2. Con la proposta qui sotto vince l'80-92%, a difficile l'esperto vince il 43-49%, facile resta al 100%. Resta aperto solo il vantaggio delle zattere nel livello 1 a difficile.

Misurato su 7952bc9 (bf5326c non cambia regole né valori), albero vuoto. 30 partite per caso per trovare i valori, poi 36-40 per caso su due gruppi di semi (errore circa 15 punti; circa 11 dove si sommano 76-80 partite). I valori sono stati ritoccati dopo il primo gruppo: il secondo (11001-11040) è la conferma.

## Proposta unica

| Che cosa | Dove | Oggi | Proposta |
|---|---|---|---|
| Re Castoro, medio | `fjord_01` `difficulties.medium.guardians`, ondata 20 | 35 | **20** |
| Re Castoro, difficile | `fjord_01` `difficulties.hard.final_waves`, ondata 20 | 20 | **6** |
| Re Castoro, facile | `fjord_01`, ondata 20 di base | 15 | 15 |
| Gran Tricheco, medio | `fjord_02`, come sopra | 42 | **13** |
| Gran Tricheco, difficile | `fjord_02` | 24 | **4.5** |
| Gran Tricheco, facile | `fjord_02` | 16 | **11** |
| Nemici a difficile, livello 2 | `fjord_02` `difficulties.hard.hp_factor` | 2.35 | **2.42** |
| Lupo mannaro | `enemies.werewolf.flex` | `range` 2, `duration` 3 | **`range` 3, `duration` 4** |

Tutto il resto non cambia: Mamma Balena 40, Kraken 15 / 50.3 / 25, fenice, livelli 1 e 3 a difficile (2.6 e 2.45).

## Risultati con la proposta (semi 11001-11040)

| Livello | Facile, inesperto | Medio, inesperto | Difficile, esperto | Difficile senza zattere |
|---|---|---|---|---|
| 1 | 100%, 7,4 vichinghi, 9,6 min | 80%, 4,6 vichinghi, 13,6 min | 42% | 28% |
| 2 | 100%, 9,1 vichinghi, 10,4 min | 85%, 4,2 vichinghi, 15,5 min | 38% | 15% (a 2.5) |
| 3 | 100%, 9,1 vichinghi, 12,7 min | 92%, 4,8 vichinghi, 16,0 min | 45% | 18% |

Sommando i due gruppi di semi, a difficile l'esperto vince il 43% (33 su 76), il 45% (36 su 80) e il 49% (37 su 76).

## Risposte ai dubbi di DEV

1. **Tricheco e lastre:** costa poco. A difficile, coi valori di partenza, urta 1,8 lastre e 3,3 rive a partita. Le torri finite in acqua perdono il 4% del loro tempo mentre lui è in campo. Le lastre restano un buon acquisto: con le zattere il Tricheco viene battuto nel 35-68% dei casi, senza **mai** (0 su 14 e 0 su 17).
2. **Lupo:** era quasi innocuo. Spegneva circa una torre per posa, il 2,5% del tempo delle torri nel livello 2 a difficile. Con la proposta, nel livello 3 a difficile arriva al 10% e a circa 3 torri per posa: si sente. Sugli stessi semi l'esperto scende dal 67% al 53%, dentro l'obiettivo. A medio pesa ancora poco (3%).
3. **Mamma Balena:** la colpiscono soprattutto i Lancieri, anche se sta sott'acqua quasi metà del tempo: l'85% del danno nelle 12 partite guardate da vicino. Il 10% viene dalle Aquile, il 4% dalla Catapulta. L'inesperto le spezza 0,9-1,0 cuori su 3 e la batte nel 7-9% dei casi: in linea con gli altri duelli. Nessun cambio.
4. **Facile resta facile:** 100% di vittorie in tutti e tre i livelli.
5. **Fenice:** la precedenza non costa vichinghi. In 26 ondate con la fenice, confrontate con le stesse partite senza, nessuno perso in più. L'inesperto ne riceve un vichingo in circa un caso su quattro (7 su 26); le volte in cui dà solo monete non sono contate. **Da sapere:** la fenice si vede in 11 partite su 30 circa.

## Le zattere (G-29)

Obiettivo: almeno +20 punti.

| Livello, difficile | Con | Senza | Differenza |
|---|---|---|---|
| 1 | 43% (76 partite) | 34% (76) | +9 |
| 2 | 45% (80, a 2.42) | 25% (76, metà a 2.35 e metà a 2.5) | circa +20 |
| 3 | 49% (76) | 18% (40) | circa +30 |

`detour` nel livello 1 vince il 30% (40 partite), non meglio di chi non usa zattere. Il Tricheco ha risolto il livello 2, dove nel gruppo U la differenza era -3. Nel livello 1 l'esca funziona sul boss (Castoro battuto nel 61-68% dei casi con zattere, nel 7-12% senza), ma metà delle sconfitte arriva all'ondata 14-15, prima di lui. Serve una scelta di GM, vedi sotto.

## Aperto

- **Ondata 14 del livello 1 a difficile:** 7-9 sconfitte su circa 20 dell'esperto. È il vero muro del livello. Alleggerirla e irrobustire il Castoro darebbe più peso alle zattere; costa un altro giro di misure.
- **Durata:** livello 2 a 15,5 minuti e livello 3 a 16,0 a medio, sopra i 14 dell'obiettivo (15 accettati per il livello 3).
- **`no_fusions` a difficile:** livello 1 11% (36 partite), livello 2 0% (40, a 2.5). Livello 3 non misurato in questo giro.
- **Non provato:** `mono_*` a difficile, Yggdrasil, inesperto a difficile. Rientrano nelle 400 partite di fine milestone. Il lupo su tutte le combinazioni di rune non è stato misurato a parte.
