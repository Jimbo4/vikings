# M2, gruppo S: giro unico

**Esito:** con i valori di partenza il gruppo non è pronto. A decidere la partita è la prima torre estratta, e a difficile l'esperto vince l'8%. Con la proposta qui sotto facile si vince, medio è una sfida, il sorteggio è equo e le zattere servono.

Valori di partenza misurati su 1e2797f, proposta su dde94d0 (almeno una zattera piccola in mano). Da 40 a 160 partite per caso: l'errore va da ±15 a ±8 punti.

## Proposta unica

| Valore | Ora | Proposta |
|---|---|---|
| `hp_factor` di facile / medio / difficile | 0,6 / 1,0 / 1,6 | **0,45 / 0,75 / 1,7** |
| Premio delle ondate 1-5 | 2 | **3** (gli altri restano) |
| Arciere, danno per grado | 5 / 9 / 15 | **7 / 13 / 23** |
| Arciere, portata per grado | 2,8 / 3,1 / 3,4 | **3,4 / 3,8 / 4,2** |
| Picco dell'aquila, danno per grado | 14 / 25 / 42 | **11 / 19 / 32** |

`hp_factor` delle 20 ondate, uguale nei due livelli (inizio più dolce, finale più ripido):

`0.5 0.55 0.65 0.7 0.8 0.9 0.9 1.0 1.1 1.1 1.2 1.3 1.5 1.7 1.9 2.1 2.3 2.5 2.7 3.0`

Le nove `final_waves` di difficile prendono gli ultimi nove: `1.3 1.5 1.7 1.9 2.1 2.3 2.5 2.7 3.0`. L'oro iniziale resta 5.

**Le due torri non erano nella richiesta**, ma senza di loro il sorteggio non è equo con nessun `hp_factor`.

## Risultati con la proposta

| Livello 1 | Vittorie | Traguardo | Durata |
|---|---|---|---|
| Facile, inesperto | 92% (40 partite) | almeno 80% | 9,8 min |
| Medio, inesperto | 42% (160) | 25-50% | 11,2 min |
| Difficile, esperto | 62% (160) | 40-60% | 13,4 min |
| Difficile, esperto senza zattere | 38% (160) | almeno 15 punti in meno | 13,7 min |
| Medio, esperto con posizioni a caso | 55% (40) | almeno 30 punti in meno | 10,5 min |

| Livello 2 (40 partite) | Vittorie | Durata |
|---|---|---|
| Medio, inesperto | 57% | 10,2 min |
| Difficile, esperto | 57% | 14,3 min |

Misurati con una versione appena diversa (medio 0,7 e Picco 10/18/30), non ripetuti: livello 1, esperto 100% a facile e a medio, inesperto 0% a difficile, posizioni a caso 0% a difficile; livello 2, inesperto 100% a facile, esperto 100% a medio.

La durata è quella dei soli combattimenti delle partite vinte: il tempo per pensare tra un'ondata e l'altra si aggiunge.

## Che cosa è emerso

1. **Il sorteggio decideva la partita.** Scarto dalla media di ogni coppia delle prime due torri estratte, su 480 partite (esperto a difficile con e senza zattere, inesperto a medio):

   | Coppia | Torri attuali | Proposta |
   |---|---|---|
   | Arciere + Catapulta | -32 | +11 |
   | Arciere + Totem | -30 | -13 |
   | Picco + Catapulta | +38 | +2 |
   | Picco + Totem | +35 | +5 |

   Il Picco colpisce volanti e barche e faceva metà dei danni. All'Arciere, con i corvi che ora entrano da colonne a caso, mancava la portata. La colonna "Torri attuali" usa già le ondate proposte, con 0,4 / 0,9 / 1,6 per le difficoltà.
2. **Il bot inesperto perdeva sempre anche per colpa sua.** Seguiva un ordine d'acquisto fisso con un solo Arciere su sei torri, e non costruiva mai il Picco. Ora in `balance.py` un acquisto su tre circa è contro i volanti, come fa chi legge l'annuncio dell'ondata. Con questo solo cambio e i valori di partenza vince il 62% a facile e il 32% a medio. Conviene lo stesso ordine in `tools/example_bot.gd` (DEV).
3. **Le zattere hanno trovato il loro compito:** +24 punti a difficile con `raft_reach` 0,25. Non serve cambiarlo.
4. **Più oro non salva chi non si difende dai corvi:** fino a +2 monete nelle prime ondate non cambiavano il risultato del vecchio bot.

## Da sapere

- Difficile al 62% è appena sopra il traguardo, dentro l'errore. Se dopo la prova dell'utente sembra facile, si alza il solo `hp_factor` di difficile.
- Il bot costruisce senza esitare: una persona vince meno. Per questo facile sta ben sopra l'80%.

## Prove

- `game/tests/run.sh qa`: verde.
- `real_launch.gd`, adeguato a schede, storia ed élite a sorpresa: 0 errori a 432x936, 450x800 e 768x1024, su 66d97c5.

**Non provato:** Yggdrasil con le regole nuove, comprese Quercia sacra e Corno di guerra nel sorteggio; `rush`; un'élite o una runa da sola; browser; telefono vero.

Per ripetere: applicati i valori, `qa/balance.py --difficulty hard --seeds 160 mixed no_rafts` e `qa/balance.py --difficulty medium --seeds 160 example`. La tabella "Towers drawn" confronta le coppie.
