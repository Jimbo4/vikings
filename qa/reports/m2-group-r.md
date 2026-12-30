# M2, gruppo R: giro unico di bilanciamento

**Esito:** il gioco è solido e nessuna runa o élite lo rompe, ma i valori vanno cambiati: difficile è troppo facile per chi sa giocare e le partite di chi è inesperto durano troppo. La proposta qui sotto sistema la difficoltà e quasi tutta la durata. **Restano aperte le zattere**, che non fanno vincere di più: i valori non bastano.

Commit provato: 6b5c9ce. 40 partite per caso, errore fino a ±15 punti. `example` è il bot di DEV (inesperto), `mixed` quello di QA (esperto), `patient` è l'esperto che non anticipa le ondate.

## Proposta unica

| Valore | Ora | Proposto |
|---|---|---|
| `rules.intermission` | 10 | 8 |
| Difficile, livello 1: `hp_factor` | 1,2 | 2,5 |
| Medio, livelli 1 e 2: `hp_factor` | assente | 1,05 |
| Nave ammiraglia: `armor` | 1 | 12, come la Nave scudata |

| Nemico | Velocità | Vita |
|---|---|---|
| `skiff` | 1,0 → 1,15 | 50 → 45 |
| `draugr` | 0,9 → 1,1 | 60 → 50 |
| `shield_ship` | 0,62 → 0,95 | 230 → 165 |
| `sea_serpent` | 0,75 → 1,1 | testa 160 → 120, corpo 100 → 75, coda 80 → 60 |
| `hel_drake` | 0,6 → 0,9 | 320 → 215 |
| `hel_raven` | 1,2 | 45 → 38 |
| `shaman_boat` | 0,7 → 1,0 | 140 → 105 |
| `fire_ship` | 0,75 → 1,1 | 170 → 120 |
| `smuggler` | 0,6 → 0,95 | 150 → 100 |
| `flagship` | 0,5 → 0,8 | 200 → 135 |
| `raven_chief` | 0,65 → 1,0 | 360 → 235 |
| `elder_drake` | 0,55 → 0,85 | 520 → 340 |

## Difficoltà e durata

| Livello 1 | Traguardo | Ora | Con la proposta |
|---|---|---|---|
| Facile, `example` / `mixed` | ≥80% / ≥95% | 100% / 100% | 100% / 100% |
| Medio, `example` / `mixed` | 25-50% / ≥80% | 48% / 100% | 33% (200 partite) / 100% |
| Difficile, `example` / `mixed` | ≤5% / 40-60% | 0% / **100%** | 0% / 55% |
| Durata a medio, `example` / `patient` | 4-6 minuti | **7:24** / 4:55 | 6:07 / 4:09 |

| Livello 2, medio | Traguardo | Ora | Con la proposta |
|---|---|---|---|
| `example` / `mixed` | 25-50% / ≥80% | **68%** / 100% | 40% / 100% |
| Durata, `example` / `patient` | 4-6 minuti | **7:37** / non misurata | 6:27 / 5:27 |

- Lo 0/16 di DEV a difficile è confermato, ma vale solo per il bot inesperto: quello esperto vinceva 40 partite su 40.
- La durata dipende da chi gioca: chi difende male lascia i nemici in mare più a lungo. L'inesperto resta poco sopra i 6 minuti; accelerare ancora porterebbe l'esperto sotto i 4. A facile l'esperto è già a 3:38.

## Risposte alle domande

| Domanda | Risposta |
|---|---|
| Un solo tipo di torre | **Regge.** Solo Lanciere 0%, solo Arciere 0%. Le altre arrivano dai Guardiani, quindi si parte dai Lancieri: con Catapulta 0%, Picco 10%, Totem 68%, **Idolo 100%** con 8,8 vichinghi salvi. Sono due tipi, non uno, ma Lanciere e Idolo bastano a medio |
| Posizioni buone contro casuali | **Contano a difficile:** 55% contro 2%. A medio l'esperto vince anche a caso nel livello 1 (100% contro 95%), meno nel 2 (100% contro 70%) |
| Rune | **Contano a difficile:** 55% con, 0% senza. A medio l'esperto vince anche senza (misurato con `hp_factor` 1,05) |
| Zattere (G-29) | **Non superato.** Con e senza: 100% e 100% a medio, 55% e 55% a difficile. Sui valori attuali con vita 2,4 non aiutano nemmeno gratis, né deviando la rotta prima di costruire |
| Armatura dell'Ammiraglia | A 1, 3, 6 o 12 cambia le vittorie di 5 punti al massimo, cioè niente di misurabile. Può valere 12 come promette la scheda |
| Élite che rompe il gioco | **Nessuna.** Tutte uguali per l'intera partita: da 32% (Uruz, la più dura) a 62% (Hagalaz), contro 52% normale |
| Runa che rompe il gioco | **Nessuna**, ma sono squilibrate. Trovando sempre la stessa, a difficile: Uruz 70%, Isa 42%, tutte le altre 0%. Raidho arriva all'ondata 5, come senza rune |

Le ultime due righe sono misurate con la proposta e `hp_factor` 2,6. Nei 1.413 insiemi fino a tre rune il danno arriva al massimo a 7 volte quello della torre senza rune, con al massimo 27 colpi attivi per torre senza Laguz: nessuna combinazione fuori scala.

## Problemi

| Gravità | Problema | Proposta |
|---|---|---|
| Alta | G-29: con 70 caselle di terra le zattere non servono più come posto per le torri. Allungano la rotta (1 moneta: da 21 a 25 caselle), ma non basta a vincere di più. Causa non trovata | Decisione di GM: dare alla zattera un pregio suo, per esempio una portata maggiore per la torre che ospita |
| Media | G-05: Thurisaz sul Totem quasi non si nota, perché aggiunge salti che non trovano bersagli: +16% di danno al grado 1, zero al grado 3. `test_rune_sum.gd` fallisce per questo | Sul Totem la runa aumenti la forza dei salti (`jump_factor`), oltre al numero |
| Media | Raidho dà solo +15% di portata alle torri che inseguono già (Idolo, Totem, Picco, Quercia) | Più portata per grado, da misurare |
| Bassa | Isa con Laguz sulla stessa torre, insieme a una terza runa: il gelo immediato fa scattare prima l'immunità e il controllo cala fino al 31% | Da rivedere con il nodo di Laguz |

## Misura breve sui valori di D-040

Commit 7520e82 (valori di 1e0039f), livello 1, 40 partite per caso. Il bot conta la portata in più delle torri su zattera.

| Caso | Esito |
|---|---|
| Medio, `example` | 40%, 6:02: nel traguardo |
| Difficile, `mixed` / `no_rafts` | 55% / 48% |
| Difficile, solo Raidho | 0%, si ferma in media all'ondata 5,2: nessun miglioramento misurabile |
| Difficile, solo Uruz | 38% (era 70%); solo Isa 60%, le altre al massimo 2% |
| `test_rune_sum.gd` | Verde. La scena in movimento ora è la media di cinque velocità fisse |

**`raft_reach` 0,25 non basta.** Con 40 partite una differenza di 7 punti si confonde con il caso, quindi ho giocato 160 partite per valore (errore sulla differenza ±11 punti). Senza zattere: 54%.

| `raft_reach` | 0,25 | 0,5 | 0,6 | 0,75 | **0,85** | 1,0 |
|---|---|---|---|---|---|---|
| Vittorie di `mixed` a difficile | 45% | 58% | 61% | 64% | **77%** | 82% |
| Differenza con `no_rafts` | -9 | +4 | +7 | +10 | **+23** | +28 |

**Proposta: `raft_reach` 0,85**, il più basso tra quelli provati che supera i 15 punti. Conseguenza: `mixed` a difficile sale al 77%, sopra il traguardo di 40-60%.

## Come ripetere

`qa/balance.py --difficulty hard example mixed no_rafts random_cells`, con `--set` per i valori; `game/tests/qa/rune_worth.gd` per rune ed élite; `game/tests/qa/rune_lab.gd` per gli insiemi.

**Non provato:** livello 2 a facile e difficile, albero di Yggdrasil, avvio vero, browser, telefono. Le vittorie sono di bot: non dicono se è divertente.
