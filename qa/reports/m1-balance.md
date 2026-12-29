# M1-Q2: bilanciamento, stato al 29/12/2026

**Esito: misura chiusa in anticipo, perché il gioco cambia (D-019).** Con i dati attuali la Vedetta domina. La proposta C1 lo corregge, ma resta **sospesa**: va rimisurata con zattere a pagamento, Picco dell'aquila e nemici nuovi.

Provato: `game/` al commit 6dd908a, livello 1, 18 stili di gioco. Dati attuali con 60 partite per stile (±13 punti), C1 con 400 (±5).

## Seconda misura (D-022), interrotta il 29/12/2026

Fatta sui dati di c88ae49 e fermata perché cambiano le regole. **Non è una proposta:** i numeri vengono da 32-100 partite per caso e valgono solo per quei dati. Restano utili le cause.

- **I Corvi decidevano quasi ogni partita** (3,6 passati a partita con `mixed`), mentre navi, serpenti e draghi non arrivavano quasi mai a riva.
- **Per questo le zattere non servivano:** allungano la rotta delle navi, che non erano un pericolo. A parità di torri e posizioni non aiutavano mai, qualunque fosse il merito apparente: quello veniva da dove il bot metteva le torri.
- **Con Corvi più deboli e navi più resistenti** le zattere tornavano utili: a prezzi 10/15/20/25 Vedetta+Catapulta+Braciere passava dall'80% al 98% (60 partite). Il prezzo da solo non bastava.
- **G-23:** con le navi più resistenti, ignorare un nemico negli acquisti faceva perdere solo coi barchini (22%); con gli altri quattro si vinceva dal 60% al 98%, perché una torre generica copre più nemici. Senza niente contro i volanti si vinceva il 13%. Conviene misurare la capacità che manca, non il nemico ignorato.

## Perché la Vedetta domina

È l'unica torre che colpisce i volanti. In un campione di 40 partite, da ogni build con le rune su Catapulta o Braciere sono passati **solo Corvi di Hel**. Indebolire la Vedetta senza toccare i Corvi peggiora le altre build. Il Picco dell'aquila agisce proprio sulla causa.

Le altre leve provate da sole contano poco: armatura della Nave scudata a 5 o 6, potenziamenti della Vedetta più cari, premio dell'ondata anticipata più basso.

## Proposta C1, sospesa

| Dato | Ora | C1 |
|---|---|---|
| `towers.lookout.grades.0/1/2.damage` | 5 / 9 / 15 | 4 / 7 / 11 |
| `enemies.hel_raven.hp` | 24 | 12 |
| `enemies.shield_ship.armor` | 3 | 10 |

| Vittorie | Ora | C1 |
|---|---|---|
| Solo Vedetta | 98% | 60% |
| Mista, rune sulla Vedetta | 100% | 100% |
| Mista, rune sulla Catapulta | 62% | 96% |
| Mista, rune sul Braciere | 38% | 89% |

Con il Picco dell'aquila, i Corvi a 12 di vita potrebbero diventare superflui: conviene partire dalla vita attuale.

## Soglie con C1

**Rispettate:** almeno 3 build sopra il 60%; `random` 0%; sola Vedetta al 60% della migliore mista, proprio **al limite**; `no_runes` 0% contro 95%; tutte le reazioni avvengono in almeno il 49% delle partite.

**Non rispettate:**

| Soglia | Misura | Nota |
|---|---|---|
| Nessuna torre oltre il 50% del danno | Catapulta 67% | Con le Navi molto corazzate diventa lei la torre centrale |
| Senza una torre si vince almeno la metà | Senza Vedetta 40% contro 95% | Stessa causa: i volanti |
| `rush` e `patient` entro 20 punti | 66% contro 88% | Due ondate insieme rendono meno di quanto rischiano |
| 80% delle partite `patient` in 3-4 minuti | 71%, media 235 s | Appena lunghe |

**Menhir:** il bot lo compra solo se gli si dice di preferirlo, ma allora vince il 100% (`menhir_hub`). Può essere un limite della mia stima, non della torre.

## Regola della somma e limiti (dati attuali)

- **1 e 2 rune:** nessun problema su 63 insiemi, in 5 scene.
- **Fino a 4 rune:** 19 segnalazioni su 288 insiemi, nessuna sul danno. Le principali per DEV:
  - Thurisaz e Hagalaz si ostacolano. Salti e schegge sono entrambi di generazione 2 e un nemico è colpito una sola volta per generazione: chi riceve il salto non riceve la scheggia. Sul Braciere, aggiungere Thurisaz a Isa + Hagalaz riduce il rallentamento all'84%. Proposta: un colpo per generazione **e per tipo di effetto**.
  - La seconda Hagalaz sul Braciere cambia meno del 10%.
- **Limiti:** mai oltre 300 colpi o 3 generazioni, nessun colpo in volo 10 secondi dopo l'ultimo attacco, fino a 6 rune.

## Non provato

- Ricerca di strategie rotte (`--search`) e coppie di rune in partita (`--pairs`): interrotte.
- Runa sulla singola torre (D-003): il bot la gestisce, ma non è stata misurata.
- Il bot costruisce senza esitare e **conosce il percorso**, che da ora il giocatore non vede (G-22): vince più di una persona.

## Per ripetere

```sh
qa/balance.py --set towers.lookout.grades.0.damage=4 --set towers.lookout.grades.1.damage=7 \
  --set towers.lookout.grades.2.damage=11 --set enemies.hel_raven.hp=12 --set enemies.shield_ship.armor=10
godot --headless --path game --script res://tests/qa/rune_lab.gd -- --max=4
```
