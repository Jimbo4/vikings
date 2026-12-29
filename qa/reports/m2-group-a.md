# M2, gruppo A: giro unico

**Esito: gruppo A approvabile dopo una sola modifica ai valori: a facile la vita dei nemici da x0,75 a x0,6.** Oggi il bot di esempio vince a facile il 45%, contro un traguardo dell'80%. Salvataggio, rubini e arrivo dei nemici funzionano. Restano due difetti lievi.

Provato il 29/12/2026 su 39cf8cb (valori di D-034 e D-035), 40 partite per caso (errore fino a ±15 punti).

## Difficoltà

| | Bot di esempio | Traguardo | Bot di QA | Traguardo |
|---|---|---|---|---|
| Facile | **45%** | almeno 80% | 100% | quasi sempre |
| Medio | 28% | 25-50% | 92% | almeno 80% |
| Difficile | 12% | quasi mai | 40% | 40-60% |

- **Medio senza zattere:** 68%, cioè 24 punti in meno (almeno 20 richiesti). Il distacco stavolta non dipende dal difetto del bot, ma non è uniforme: con le rune sul Picco si passa da 9 a 2 vittorie su 10, sul Braciere da 8 a 6. Con le rune su Vedetta o Catapulta le zattere contano poco (20 contro 19 su 20).
- **Medio con un solo tipo di torre** (sotto il 30% richiesto): Vedetta 68%, accettata in D-035; Braciere 40%, Picco 35%. Gli ultimi due superano la soglia di meno dell'errore di misura: non propongo modifiche. Catapulta non ripetuta (0% prima di D-034).
- **Difficile:** il 12% del bot di esempio sono 5 partite su 40, accettabile.

### Proposta
In `data/levels/fjord_01.json`, `difficulties.easy.hp_factor`: **0,75 → 0,6**.

| Facile, bot di esempio | Vittorie su 40 |
|---|---|
| x0,75 (ora) | 18 |
| x0,65 | 31 |
| **x0,6** | **37, e 36 su altri 40 semi** |
| x0,55 | 38 |
| oro 25 | 19 |
| gruppi ridotti già da 2 nemici | 24 |

Quasi tutte le sconfitte di oggi arrivano all'ondata 6, con le Navi scudate: l'armatura 12 pesa anche a facile.

## Torri e classi di nemici (G-23): rispettato

Vita dei nemici, rispetto a quella di base, a cui la difesa ne ferma metà. Un solo tipo di torre, 70 monete, senza rune né zattere.

| | Vedetta | Catapulta | Braciere | Picco |
|---|---|---|---|---|
| Piccoli (Barchino) | 4,1 | **9,3** | 6,8 | 6,1 |
| Grandi (Nave scudata) | 0,4 | **4,0** | 1,8 | 2,9 |
| A pezzi (Serpente) | 2,1 | **10,1** | 6,3 | 3,9 |
| Volanti grandi (Drago) | 1,9 | 0 | 0 | **3,4** |
| Volanti piccoli (Corvo) | 3,3 | 0 | 0 | **4,1** |

Per ogni classe una torre batte la Vedetta. Con 30 monete la Vedetta resta la migliore contro i Corvi e pari al Picco contro i Draghi. Da tenere d'occhio: a 70 monete la Catapulta è la migliore contro tutti i galleggianti, quindi il Braciere non ha una classe sua.

## Salvataggio e rubini: rispettati

- **G-12:** una partita intera per difficoltà, chiusa e riaperta 4 volte in momenti casuali, finisce identica a quella mai chiusa. Riaprire una partita di 10 minuti richiede meno di 0,2 s sul Mac; su telefono non misurato.
- **T-05:** 200 file troncati o con un carattere cambiato: tutti rifiutati, si riparte da zero. 200 file con valori assurdi e controllo di integrità valido: nessun blocco.
- **G-13:** i test di DEV coprono ogni premio una volta sola. Nell'avvio vero la prima vittoria paga 3 rubini, li salva e apre il medio.

## Difetti lievi, per DEV

**Corretti in e65d6c1 e riprovati:** test di QA tutti verdi, scintilla grigia e nessun lampo sui colpi fermati.

1. **Difficoltà salvata che non è un testo:** il file è rifiutato, ma il motore scrive un errore nel registro (`src/app/saved_match.gd:37`). Basta controllare prima che sia `String`: provato su una copia. Fino ad allora `test_save_chaos.gd` fallisce.
2. **Il colpo fermato dall'armatura si legge poco:** la scintilla è grigia per un istante, poi diventa marrone, e intanto la nave lampeggia di bianco come per un colpo pieno. Suggerisco niente lampo bianco sui colpi fermati e una scintilla che resti grigia.

## Guardato

Arrivo della Nave scudata a x1, x2 e in pausa: resta visibile fino all'ultimo salto, poi esplosione e infine raggio. Mappa, fine livello e trascinamento a 432x936: in ordine.

**Non provato:** suono della scintilla, telefono vero, sconfitta e "Riprova" nell'avvio vero, schermi 16:9 e tablet.

Per ripetere: `qa/balance.py --seeds 40 --difficulty easy example mixed`; `game/tests/run.sh qa`; `tests/qa/tower_lab.gd`; `tests/qa/real_launch.gd`.
