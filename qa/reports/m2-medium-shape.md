# M2, dopo T1: forma della partita a medio

**Esito:** a medio l'inesperto vince l'80-88% e salva in media 3,9-4,4 vichinghi (oggi 55-60% e circa 7). Il Kraken passa in 4 partite su 10. Serve un solo dato nuovo: la vita propria di un guardiano.

Misurato su 7f4c91b, albero vuoto, 36-40 partite per caso (errore circa 15 punti), conferma su semi mai usati per tarare.

## Che cosa succedeva

- Quasi tutte le perdite erano alle ondate 11, 14, 15 e 17, quelle di corvi e draghi. Dalla 18 in poi non passava quasi più nessuno: il finale era la parte più facile.
- Chi ha poca contraerea perdeva tutto insieme, chi ne ha salvava 10 vichinghi. Per questo la vita dei nemici spostava le vittorie, non i superstiti.
- **Sciami di nemici deboli nel finale:** provati, non funzionano. Le barche non passano mai, i corvi passano tutti o nessuno.
- **Funzionano le perdite limitate:** un nemico solo, grosso e annunciato, che al massimo porta via 2 vichinghi (5 il Kraken). È già quello che fa un guardiano: arriva da solo a fine ondata.

## Proposta unica

**1. Dato nuovo:** `hp_factor` nel guardiano di un'ondata, 1 se manca, moltiplicato per quello dell'ondata. Va in `content_specs.gd` e in `SimWaves` (`_call_guardian` e `_spawn`).

**2. Solo a medio, uguale nei tre livelli** (con `difficulties.medium.final_waves`, ondate 4-20; `hp_factor` di medio resta 1.1 / 1.2 / 1.25):

| Ondata | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `hp_factor` oggi | 0.7 | 0.8 | 0.9 | 0.9 | 1.0 | 1.1 | 1.1 | 1.2 | 1.3 | 1.5 | 1.7 | 1.9 | 2.1 | 2.3 | 2.5 | 2.7 | 3.0 |
| proposta | 0.49 | 0.8 | 0.63 | 0.72 | 1.0 | 0.88 | 1.1 | 0.6 | 0.91 | 1.05 | 0.85 | 0.95 | 1.47 | 1.15 | 2.0 | 1.89 | 2.1 |

Corvi di Hel: al massimo 1 nelle ondate 4, 6 e 9, al massimo 2 nella 11. Gli altri gruppi e i guardiani che portano una torre non cambiano.

**3. Tre duelli nel finale di medio**, con `boss: true` (non portano torri):

| Ondata | Guardiano | `hp_factor` livello 1 | livello 2 | livello 3 |
|---|---|---|---|---|
| 16 | Capo dei corvi (`raven_chief`) | 5.4 | 5.2 | 4.4 |
| 18 | Drago anziano (`elder_drake`) | 4.0 | 3.9 | 3.4 |
| 20 | Drago anziano; nel livello 3 il Kraken | 4.7 | 4.7 | 24.2 |

**4. Difficile:** `hp_factor` 2.5 / 2.4 / 2.5 (oggi 2.6 / 2.5 / 2.6), e ondata 11 di base a 1.0 invece di 1.2 nei tre livelli. Con le Aquile al danno di D-053 l'esperto era sceso sotto il 40%: 32% nel livello 1 (60 partite), 36% nel livello 3 (58).

**5. Aquile, zattere e lastre:** nessun cambio, vedi sotto.

## Risultati

| | Livello 1 | Livello 2 | Livello 3 |
|---|---|---|---|
| Medio, inesperto: vittorie (75-90%) | 88% | 85% | 80% |
| ... vichinghi (2-4) | 4,0 | 4,4 | 3,9 |
| Medio, esperto: vittorie e vichinghi (24 partite) | 100%, 7,6 | 96%, 6,6 | 100%, 7,7 |
| Difficile, esperto (40-60%) | 56% | 58% | 44% |
| Difficile, senza fusioni (meno del 10%) | 8% | 6% | 11% |
| Facile, inesperto (almeno 95%, 24 partite) | 100% | 100% | 100% |
| ... vichinghi (almeno 6) | 8,8 | 8,6 | 9,7 |
| Minuti di una vittoria a medio, inesperto | 11 | 12 | 14,4 |

Fuori di poco: vichinghi nel livello 2, senza fusioni nel 3, durata nel 3 (il traguardo è 14).

"Senza fusioni" è il risultato meno sicuro: su un altro gruppo di semi, con nemici del 6-8% più deboli e Aquile più care, vinceva il 22-25%. Non conviene scendere sotto questi `hp_factor`, e va ricontrollato con 400 partite.

## Aquile da sole

A medio, livello 1, chi le ha nella prima mano e costruisce solo quelle vince il 71%. Prezzo +60% o cadenza più lenta del 60%: ancora 71%. Il numero misura il giocatore, non la torre: a medio il bot esperto vince quasi sempre con qualunque torre che copra aria e acqua. A difficile da sole vincono il 35%, l'esperto con tutte le torri il 31% (26 partite): valgono quanto le altre insieme, non di più.

Alzare il prezzo (10 monete, potenziamenti +20%) le porta al 19% a difficile, ma toglie al principiante la difesa dai corvi: facile scende dal 100% al 92%, medio dall'86% al 72%. **Consiglio di non toccarle** e di spostare la soglia "una torre sola" da medio a difficile, come "mai meglio di `mixed`".

## Zattere e lastre

| Difficile | Con | Senza |
|---|---|---|
| Livello 1 (58 partite) | 31% | 26% |
| Livello 2 (30 partite, Aquile a 10 monete) | 20% | 20% |
| Livello 3 (58 partite) | 36% | 17% |

- Nel livello 3 rendono 19 punti, quasi i 20 di G-29. Negli altri due no.
- Il prezzo non c'entra: togliendo la moneta extra di difficile se ne comprano di più (da 3,2 a 4,8 e da 6,6 a 8,7) e le vittorie non cambiano.
- Nemmeno volanti più deboli e barche più robuste le fanno rendere.
- Allungano poco la rotta: +8% nel livello 1, +18% nel 2; chi fa solo quello arriva al 21-32%. Non ho trovato un numero che le salvi. È più probabile che servano mappe con stretti da chiudere, ma è un'ipotesi, non una misura.

## Da decidere (GM)

1. **I guardiani si devono leggere.** L'inesperto batte i primi due quasi mai (0-10%), l'ultimo nel 32-52% dei casi; l'esperto circa metà delle volte (42-62%), l'ultimo nel 50-88%. È la difficoltà voluta, ma un Drago con 4 volte la vita del solito, senza dirlo, sarebbe una penalità nascosta. Consiglio un nome o un segno da boss e la vita mostrata nella scheda. Il Kraken a 24 volte la vita conviene scriverlo come vita sua, se facile e difficile restano come sono.
2. **Zattere nei livelli 1 e 2:** mappe da rivedere con T2, oppure G-29 vale solo dal livello 3.
3. **Soglia "una torre sola"** a difficile invece che a medio.

Per DEV: `final_waves` ripete 17 ondate in tre file. Se preferisce un modo più corto di dirlo, i numeri della tabella bastano.

Non provato: Yggdrasil con questa forma, stili a 400 partite, inesperto a difficile. Il parere dell'utente sulla difficoltà vale più di queste tabelle.
