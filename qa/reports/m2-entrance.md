# X1: la tattica "tutto all'ingresso"

**Esito:** l'utente ha ragione su due cose. A medio la partita si decide davvero all'inizio, e nel livello 1 partire dall'ingresso è la tattica migliore che abbiamo misurato. Nei livelli 2 e 3 invece, per il bot, è peggiore delle torri distribuite dove rendono di più. **Più lupi non la riducono:** servono gli ingressi lontani.

Misurato su f1d2ea5 (valori di Castoro), albero vuoto, bot. "Ingresso" vuol dire primo terzo del percorso, circa 8 caselle su 23-24: lì quasi non ci sono rive (3-6 caselle), quindi si costruisce sulle zattere.

| Stile | Che cosa fa |
|---|---|
| `mixed` | Il migliore finora: ogni acquisto dove rende di più |
| `entrance` | Zattera subito, torri e zattere solo nel primo terzo |
| `entrance_first` | Le prime 5 torri come sopra, poi libero |
| `spread` | Ogni torre nel terzo che ne ha meno |

## Difficile

40 partite per caso (errore circa 15 punti); nel livello 1 `mixed` ed `entrance` 80, `entrance_first` 70; 30 per `entrance_first` nei livelli 2 e 3. Vichinghi: media su tutte le partite, sconfitte comprese, sui semi 14001 e seguenti.

| Livello | `mixed` | `entrance` | `entrance_first` | `spread` |
|---|---|---|---|---|
| 1 | 44%, 2,1 vichinghi | 52%, 2,5 | **60%**, 2,3 | 38%, 1,6 |
| 2 | **48%**, 1,8 | 15%, 0,4 | 27%, 1,0 | 12%, 0,4 |
| 3 | **38%**, 2,6 | 2%, 0,0 | 0%, 0,0 | 12%, 0,5 |

Livello 1: +16 punti su `mixed`, con lo stesso segno su due gruppi di semi (50% contro 38%, 68% contro 50%). È probabile, non ancora certo.

## Medio

| Livello | Inesperto | Inesperto, tutto all'ingresso | Esperto `mixed` | Esperto `entrance` |
|---|---|---|---|---|
| 1 | 82%, 3,6 vichinghi | 75%, 2,8 | 100%, 5,8 | **100%**, 4,7 |
| 2 | 78%, 3,1 | 0%, 0,0 | 100%, 6,1 | 75%, 3,4 |
| 3 | 90%, 4,2 | 40%, 1,4 | 100%, 6,2 | **100%**, 4,8 |

40 partite per l'inesperto, 20 per l'esperto. L'inesperto all'ingresso è un bot fatto in fretta, che compra poche zattere: i suoi numeri sono un minimo, non una prova che la tattica sia debole.

## Dove muoiono i nemici (primo / secondo / ultimo terzo)

| Livello | Medio, inesperto | Medio, `mixed` | Medio, `entrance` | Difficile, `mixed` | Difficile, `entrance` |
|---|---|---|---|---|---|
| 1 | **69** / 29 / 1 | **70** / 28 / 2 | 99 / 1 / 0 | 27 / 62 / 11 | 79 / 19 / 1 |
| 2 | **60** / 36 / 4 | **65** / 31 / 3 | 97 / 3 / 0 | 23 / 52 / 25 | 79 / 20 / 1 |
| 3 | 11 / 74 / 15 | 36 / 56 / 8 | 99 / 1 / 0 | 8 / 56 / 37 | 84 / 15 / 1 |

Nei livelli 1 e 2 a medio **due nemici su tre muoiono nel primo terzo anche quando nessuno cerca di farlo**. Due terzi della mappa restano fermi.

## Lupi in più e in anticipo

Livello 1 (oggi senza lupi), difficile, 30 partite per caso. Vita dei nemici abbassata da 2.6 a 2.3-2.4, per tenere `mixed` vicino al 40%: conta la distanza tra le colonne, non il valore.

| Prova | `mixed` | `entrance` | `entrance_first` |
|---|---|---|---|
| Un lupo in 7 ondate, dalla 8 | 43% | 53% | 57% |
| Come sopra, posa ogni 3 secondi invece di 8 | 27% | 30% | 53% |
| Due lupi piccoli e svelti in ogni ondata dalla 5 (simili al Lupetto, ma ululano più volte) | 40% | 60% | 50% |
| Due navi incendiarie in 7 ondate dalla 8, scoppio più largo (2,5) | 37% | 30% | 53% |

A medio, livelli 1 e 3 (16 partite per caso), con un lupo in più `entrance` resta al 100% e il 99% dei nemici muore ancora nel primo terzo. Solo due lupi in più in 7 ondate, con posa ogni 2 secondi, abbassano le vittorie, ma per tutti: 75% `entrance`, 69% `mixed`.

**Perché non basta:**
1. Il lupo aspetta 8 secondi prima della prima posa: a 0,9 caselle al secondo ha già passato l'ingresso.
2. Anticipando la posa, muore presto: è proprio lì che sparano tutte le torri.
3. Se stordisce abbastanza da farsi sentire, danneggia allo stesso modo chi ha le torri altrove.

## Proposta

1. **Ingressi lontani: è il rimedio principale.** Con un solo gruppo di torri che non ne copre due, la tattica perde la sua ragione. Le mappe nuove vanno in questa direzione.
2. **Lupetto e lupi per dare varietà, non come rimedio.** Pochi, senza contarci per il bilanciamento. Per il lupo serve un'attesa propria della prima posa, circa 3 secondi, altrimenti all'ingresso non fa nulla; e farlo entrare dietro agli altri, così arriva alla posa. Quest'ultimo punto non è misurato.
3. **Due soglie fisse in più:**
   - a difficile `entrance` ed `entrance_first` non vincono più di `mixed`, oltre il caso, in nessun livello;
   - a medio, con l'inesperto, non più del 50% dei nemici muore nel primo terzo (oggi 69%, 60%, 11%).
4. **A DEV:** aggiungere al risultato di `play.gd` il conteggio delle morti per terzo di percorso. Io l'ho misurato con una modifica nella mia copia.

## Limiti

Un bot non è una persona: usa zattere e fusioni a modo suo, e nei livelli 2 e 3 una persona può sfruttare l'ingresso meglio di lui. Se l'utente vince così anche lì, vale la sua esperienza. Provato solo con l'albero vuoto: con Yggdrasil, che allunga la portata, la tattica può valere di più.
