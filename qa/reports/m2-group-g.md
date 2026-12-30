# M2, gruppo G: simboli, riconoscibilità e Yggdrasil

**Esito:** simboli e grafica approvati. Yggdrasil funziona, con una correzione: oggi chi compra la Quercia sacra peggiora le proprie partite.

## Proposta unica

| Valore | Ora | Proposta |
|---|---|---|
| Quercia sacra, danno per grado | 5 / 9 / 15 | **6 / 11 / 18** |
| Quercia sacra, portata per grado | 2,8 / 3,1 / 3,4 | **3,4 / 3,8 / 4,2** (come l'Arciere) |
| Livello 2, `hp_factor` di medio | 0,75 | **0,82** |

I nodi di Yggdrasil non cambiano.

## Simboli (D-006), su d2ab7ba

Provati dritti, specchiati, ruotati, in grigio e a misura reale. Nessuna forma esclusa.

| Simboli | Esito | Nota |
|---|---|---|
| Raidho e Uruz, tre misure | Approvati | Sempre dritti, come le altre rune |
| `wild_hunt`, `long_wave` | Approvati | |
| `flock`, tre uccelli bianchi | Approvata | **Non farla mai girare:** tre ali in cerchio ricorderebbero un simbolo a tre bracci |
| Segni delle otto élite | Approvati | In grigio gli archi di Thurisaz, Laguz e Berkano si somigliano: a distinguerli è la runa sopra il nemico, che deve restare |
| `status_slowed` | Approvato | |
| 20 icone dell'albero | Approvate | Due ritocchi facoltativi, qui sotto |

Facoltativi, gravità bassa: **Mastro d'ascia** ha una scure a due lame, usata anche come emblema politico in Grecia: con una lama sola è più vichinga e non ricorda nulla. **Occhio del falegname** sembra una croce di legno: basta un'altra forma di zattera.

## Riconoscibilità (A-03)

Le 9 torri nei 3 gradi e i 12 nemici si distinguono in grigio, a misura reale e rimpiccioliti a 18 px. I punti più deboli, accettabili: Corvo e Draco visti dall'alto si distinguono soprattutto per la grandezza; Lanciere e Arciere a 18 px, dal secondo grado, solo per la base squadrata o tonda.

## Yggdrasil (G-20)

40 partite per caso, errore fino a ±15 punti. Albero a metà: 31 rubini su 60, con Quercia e Corno. La colonna "Proposta" ha solo la Quercia nuova.

| Caso | Traguardo | Livello 1: ora | Proposta | Livello 2: ora | Proposta |
|---|---|---|---|---|---|
| Difficile, esperto, vuoto | 40-60% | 52% | uguale | 50% | uguale |
| Difficile, esperto, a metà | 60-90% | 65% | 90% | 92% | 98% |
| Difficile, esperto, pieno | 80-95% | 85% | 100% | 88% | 100% |
| Medio, esperto, a metà | almeno 90% | 100% | | 100% | |
| Medio, mosse a caso, pieno | sotto 50% | 0% | | non rifatto | |
| Facile, mosse a caso, pieno | sotto 50% | 12% | | 22% | |
| Medio, senza rune, pieno | sotto 50% | **95%** | | **100%** | |
| Difficile, senza rune, pieno | nessuno | 5% | | 5% | |

Albero vuoto, inesperto: livello 1 42% a medio e 0% a difficile; livello 2 100% a facile, 65% a medio, 0% a difficile. L'esperto vince sempre a medio.

### Che cosa è emerso

1. **La Quercia sacra è un acquisto che danneggia.** Costa 4 rubini ed entra nel sorteggio al posto di Arciere o Picco. Scarto dalla media quando è la prima torre estratta, a difficile, con i soli nodi di Quercia e Corno, 160 partite per livello:

   | Prima torre | Ora | Proposta |
   |---|---|---|
   | Arciere | +19 | +6 |
   | Picco dell'aquila | 0 | -10 |
   | Quercia sacra | **-27** | +6 |

   Allungare la sola portata non basta (-23 su 80 partite per livello). Il Corno di guerra è già equo (-3). Resta debole una coppia, Picco con Catapulta: -23 su 38 partite, con un errore di ±16.
2. **Con la proposta l'albero pieno porta l'esperto al 100% a difficile.** Era già così per chi non pescava la Quercia: la sua debolezza lo nascondeva. Consiglio di accettarlo: servono 60 dei 66 rubini del gioco, quindi arriva chi ha già vinto quasi tutto, e una persona vince meno del bot.
3. **La soglia "senza rune sotto il 50% a medio" non è raggiungibile:** l'esperto vince a medio anche senza albero. A difficile le rune sono decisive: 0% senza, circa metà con. Propongo di spostare lì la soglia: `no_runes` con l'albero pieno sotto il 50% a difficile.
4. **Livello 2 a medio troppo facile per l'inesperto:** 57% e 65% in due misure da 40 partite, traguardo 25-50%. Con 0,82 vince il 40% (80 partite).

## Una ondata alla volta (D-045)

I bot `mixed` ed `example` chiamavano già l'ondata a mare libero: le 40 partite ripetute nel livello 2 su d2ab7ba sono identiche a prima, e nel livello 1 l'inesperto a medio resta al 42%. Tolto lo stile `rush`. Le mosse a caso sono state rimisurate, tranne a medio nel livello 2 (8% prima della regola).

## Non provato

Ogni nodo da solo, l'inesperto con l'albero, il terzo livello (non esiste ancora), 400 partite per stile. Avvio vero e browser li provano DEV e GM.

Per ripetere: `qa/balance.py --level fjord_02 --loadout all --difficulty hard mixed no_runes`; per il sorteggio `--loadout '{"nodes": {"sacred_oak": 1, "war_horn": 1}}'`, tabella "Towers drawn".
