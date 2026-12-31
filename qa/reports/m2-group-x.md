# M2, gruppo X: più ingressi, Lupetto, tattica dell'ingresso

**Esito:** con le mappe corrette e i valori qui sotto, ammassare le torri all'ingresso non è più la tattica migliore in nessun livello, e a medio meno di metà dei nemici muore nel primo terzo del percorso. Facile, medio e difficile sono negli obiettivi, con piccoli scarti indicati sotto.

Misurato su 14e50fe con le mappe di 2dfb59e, albero vuoto. 24-30 partite per caso per cercare i valori, 40 su semi nuovi per confermarli (errore circa 15 punti).

## Che cosa ho trovato

1. **Le prime mappe nuove favorivano la tattica.** Le rive edificabili erano attaccate agli ingressi: si ammassava lì senza comprare zattere. A medio nel livello 2 moriva nel primo terzo l'88% dei nemici. Rese non edificabili le rive delle prime 7 righe, si scende al 19-28%. Nel livello 1 lo stesso rimedio cambia poco questo numero, ma l'inesperto vince di più.
2. **Le zattere ora contano molto.** A difficile, 24 partite con valori vicini a quelli finali: livello 1 62% contro 17% senza, livello 2 83% contro 25%. L'obiettivo G-29 era +20 punti.
3. **Livello 3, ondata 9:** si apriva il terzo ingresso e nella stessa ondata arrivava un lupo mannaro. L'inesperto crollava anche con la vita dei nemici dimezzata. Lì ora c'è un Lupetto.
4. **Il bot inesperto ingannava la misura.** Costruiva lungo ingressi ancora chiusi, finiva i suoi 10 posti all'ondata 4 e lasciava scoperte intere strade. Corretto due volte: guarda gli ingressi due ondate prima, tiene 2 torri per ciascuno e non lascia strade con meno di 2 torri contro le barche.

## Valori

| | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| Facile, `hp_factor` | 0.5 | **0.45** | 0.5 |
| Medio, `hp_factor` | **0.95** (1.0) | **1.0** (1.2) | **0.9** (1.25) |
| Medio, guardiano 12 | **45** (68.7) | **45** (53.4) | nessuno |
| Medio, guardiano 14 | **55** (83.3) | **50** (66.8) | **55** (71.8) |
| Medio, guardiano 17 | **60** (97.7) | **55** (81.4) | **30** (40) |
| Medio, boss 20 | **15** (20) | **12** (13) | **50** (50.3) |
| Difficile, `hp_factor` | **2.0** (2.6) | **2.1** (2.42) | **2.0** (2.45) |
| Difficile, boss 20 | 6 | 4.5 | 25 |

Tra parentesi il valore di prima. Livello 3, ondata 9: `werewolf` diventa `wolf_cub`.

La vita di un guardiano si moltiplica anche per `hp_factor`: rispetto al gruppo V, Castoro e Tricheco finali hanno il 29% e il 23% di vita in meno a medio, il 23% e il 13% a difficile.

## Risultati (40 partite per caso)

| Livello | Facile, inesperto | Medio, inesperto | Difficile, `mixed` |
|---|---|---|---|
| 1 | 100%, 7,1 vichinghi | 85%, 5,3 | 52% |
| 2 | 98%, 7,1 | tra 78% (4,8) e 92% (5,0) | 52% |
| 3 | 98%, 7,5 | 82%, 5,4 | 42% |

Vichinghi: media nelle partite vinte. A medio sono poco sopra i 3-5 voluti. Per il livello 2 a medio ho misurato due serie di valori vicine e proposto il mezzo, non misurato da solo. Durata: 9-11 minuti a facile, 12-14 a medio, circa 13 a difficile.

## Soglie D-062

| Livello | Morti nel primo terzo a medio, prima → ora (limite 50%) | Difficile: `mixed` | Prime 5 torri all'ingresso | Confluenza |
|---|---|---|---|---|
| 1 | 49% → 47% | 52% | 52% | 8% |
| 2 | 88% → 19-20% | 52% | 50% | 5% |
| 3 | 37% → 32% | 42% | 32% | 10% |

- `entrance` (solo ingresso, sempre) non è valido sulle mappe corrette: nel livello 1 il bot non riesce a comprare nulla e perde subito. Prima della correzione vinceva il 38% contro il 54% di `mixed`.
- Il livello 1 è vicino al limite del 50%.

## L'ultimo ululato del Lupetto

Difficile, livello 1, mappe non ancora corrette, 10 partite per stile:

| Stile | Torri spente per ululato | Tempo delle torri perso nelle ondate con lupi |
|---|---|---|
| `mixed` | 1,2 | 4,9% |
| Prime 5 all'ingresso | 1,4 | 5,3% |
| Tutto all'ingresso | **2,1** | **9,0%** |

Pesa davvero di più su chi ammassa tutto, quasi per niente su chi ammassa solo le prime torri. Resta.

## Limiti

Bot, albero vuoto. Non misurati con le mappe corrette: `no_fusions`, `mono_*`, `spread`, le tattiche a medio, Yggdrasil. L'economia cambia con il gruppo Y, quindi questi valori andranno rivisti insieme a W e Y.
