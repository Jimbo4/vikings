# M1: bilanciamento del terzo giro

**Esito: valori di D-029 adatti alla prova degli amici, da non toccare ora. Per chiudere M1 propongo una sola modifica: 5 caselle di roccia invece di 8.** G-23 non è rispettato e la sola Vedetta resta troppo forte.

Provato il 29/12/2026 su d8d5197, livello 1, 40 partite per caso (errore fino a ±15 punti). Il bot di QA conosce la rotta e compra bene: è un limite superiore. Il bot di esempio fa da giocatore meno esperto.

| Requisito | Esito | Misura con i valori di D-029 |
|---|---|---|
| G-23 | **No** | Ignorando una classe si vince comunque: Barchino, Nave scudata e Serpente 100%, Drago 98%, Corvo 82%. L'obiettivo è sotto il 30% |
| G-27 | Sì | Aspettando le ondate, 33 vittorie su 38 durano 4-6 minuti (media 331 s, massimo 386). Chiamandole subito, 233 s di media. Numero di nemici come da tabella |
| G-28 | In parte | Le torri si sbloccano e il bot le usa. **La sola Vedetta però vince il 100% con 9,9 vichinghi salvi**, le build miste il 98% con 5,9 |
| G-29 | **A metà** | 58% delle torri su zattere nelle vittorie (serve un terzo). Però senza zattere si vince lo stesso: 100% contro 98% |

Altro: il gioco casuale non vince mai; tutte le reazioni avvengono in almeno il 70% delle partite; nelle miste il danno più grosso passa dal Capostormo (0,8 a partita, 3 vichinghi l'uno).

## Proposta: 5 rocce

> **Da rileggere con cautela:** il 40 contro 30 qui sotto è probabilmente falsato da uno stile del bot. Vedi `m2-balance.md`.

Il bot costruisce circa 6 torri e le rocce sono 8: il posto non manca mai, quindi le zattere non servono. In `levels/fjord_01.json` cambiano tre righe della mappa, il resto rimane come in D-029:

| Riga (da 0) | Ora | Proposta |
|---|---|---|
| 3 | `X..RR.....X` | `X..R......X` |
| 8 | `X.X....RR.X` | `X.X....R..X` |
| 11 | `X.R..XR...X` | `X....XR...X` |

| Vittorie su 40 | Con zattere | Senza zattere |
|---|---|---|
| 8 rocce (ora) | 40 | 40 |
| **5 rocce** | **40** | **30** |
| 4 rocce | 40 | 30 |
| 5 rocce, oro iniziale 20 | 40 | 20 |

Soddisfa D-022. **Il prezzo:** il bot di esempio scende da 22 a 12 vittorie su 40, e l'oro in più non lo aiuta. Per questo conviene applicarla dopo la prova degli amici, sapendo come è andata a loro.

## Provato e scartato

- **Vedetta più debole ai gradi alti** (5/7/11 invece di 5/9/15) con Capostormo a 240 di vita: da sola vince ancora il 100%.
- **Vedetta più debole anche al grado 1** (4/7/11): il bot di esempio crolla da 22 a 9 su 40.
- **Copie più care del 50-60%, altre torri più forti del 25-40%, ondate finali più dure:** la sola Vedetta scende al massimo al 68%, ma le build miste scendono di più.

## Da decidere (GM)

1. **Vedetta:** i numeri provati non bastano. Le rune valgono per tipo, quindi concentrare tutto su una torre che colpisce ogni nemico conviene sempre. Serve una scelta di regole, per esempio darle un limite contro una classe di nemici.
2. **G-23:** "ignorare" un nemico è una misura debole, perché una torre generica copre più classi. Proposta: misurare la capacità che manca, per esempio nessuna torre contro i volanti.

## Limiti della misura

- Il bot può cambiare apertura per un punto di danno e crollare: con la Vedetta a 5/7/11 chi non usa zattere vinceva il 25%, con 5/8/12 il 98%. Quel 25% **non** è una prova a favore delle zattere. Con 5 rocce le sconfitte si concentrano in una build, ma il vantaggio si ripete in tre prove diverse.
- Non misurati, perché non cambiavano la decisione: coppie di rune, ricerca di strategie rotte, D-003. Avvio vero e web li ha provati GM.
