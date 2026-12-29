# Next Stop Valhalla: vision

> **Il mare è la tua arma.** Difendi il fiordo fondendo rune in armi assurde, mentre dieci vichinghi dietro di te non vedono l'ora di buttarsi nella mischia.

Il Ragnarök è ciclico: il mondo finisce, ricomincia, e qualcuno deve sempre difendere lo stesso fiordo. A riva aspettano dieci vichinghi armati fino ai denti, convinti che le torri siano un modo noioso di fare la guerra. Il tono è epico nelle immagini e ironico nei testi.

## Pilastri

Ogni idea deve rafforzarne almeno uno. In caso di conflitto vince quello più in alto.

1. **Le rune si fondono.** Il momento più bello è "aspetta, cosa succede se metto insieme queste due?". Ogni combinazione ha senso, si vede e può sorprendere.
2. **Il mare è un'arma.** L'acqua conduce i fulmini, si ghiaccia, brucia, spinge. Non è solo la strada dei nemici.
3. **Ogni scoglio conta.** Poco spazio, posizioni diverse tra loro, percorso modificabile. Dove metti una torre conta quanto quale torre scegli.
4. **Si perde ridendo.** Livelli brevi, sconfitte comprensibili e spettacolari, voglia immediata di riprovare.

## Una partita

La prima versione ha **3 livelli**, ognuno giocabile a **facile, medio e difficile**. Un livello dura 3-5 minuti. Vincendo si ottengono **rubini**, da spendere nell'albero **Yggdrasil** per talenti, torri e potenziamenti permanenti.

1. **Prepara.** Guarda il percorso e la prossima ondata, piazza torri e zattere. La pausa è sempre disponibile e si può costruire mentre è attiva.
2. **Difendi.** 6-8 ondate. Chi chiama l'ondata in anticipo riceve oro.
3. **Fondi.** Dopo le ondate 1, 2, 4 e 5 scegli una runa su due e incidila su un tipo di torre. Le rune valgono per quel livello: ogni tentativo è una build nuova.
4. **Cresci.** A fine livello incassi i rubini, sblocchi qualcosa in Yggdrasil e riparti, con un livello nuovo o con una difficoltà più alta.

### I tre livelli

| Livello | Idea | Domanda | Finale |
|---|---|---|---|
| **1. Fiordo di casa** | Acque calme, due passaggi | Sai scegliere dove costruire? | Ondata mista |
| **2. Mare di ghiaccio** | Lastre che si sciolgono e si riformano, cambiando il percorso | Sai adattarti? | Flotta di Navi scudate |
| **3. Bocca del Kraken** | Acque profonde, nemici sommersi | Sai difendere tutte le quote? | Boss: il Kraken in ferie |

### Le tre difficoltà

Cambiano le regole, non solo la vita dei nemici.

| | Facile | Medio | Difficile |
|---|---|---|---|
| Per chi | Chi impara o vuole rilassarsi | L'esperienza di riferimento | Chi ha già una build in testa |
| Nemici | Meno numerosi, meno resistenti | Tutti i tipi del livello | Ondate con combinazioni nuove e nemici corazzati |
| Aiuti | Una zattera e un po' d'oro in più | Nessuno | Una zattera in meno |

Facile è sempre aperto. Medio si apre vincendo facile, difficile vincendo medio. Ogni livello si apre vincendo il precedente a qualsiasi difficoltà.

### Il fiordo

- Griglia verticale di 9x12 caselle: acqua, roccia edificabile, scogliera non edificabile.
- I nemici entrano dall'alto e puntano alla riva in basso. Hanno tre quote: **galleggianti**, **sommersi**, **volanti**. I volanti vanno dritti.
- **Zattere:** ogni livello dà 3-5 pezzi di 1-4 caselle da posare sull'acqua. Ospitano torri e deviano le barche. Si posano solo quando non ci sono nemici in campo e restano fino a fine livello: chi chiama l'ondata in anticipo guadagna oro ma rinuncia a posarne. Il gioco mostra il nuovo percorso prima della conferma e rifiuta i pezzi che chiudono ogni passaggio.
- **Caselle speciali:** poche per mappa, con un effetto semplice (per esempio: portata maggiore, oppure "la prima runa vale doppio").

### I dieci vichinghi

I punti vita sono dieci guerrieri con nome, faccia e carattere, schierati sulla riva e impazienti di combattere. Quando un nemico supera le difese, uno di loro (o più, se il nemico è grosso) gli salta addosso gridando qualcosa di assurdo, lo porta via con sé e parte per il Valhalla. Per loro è una bella notizia; per te no, perché quando la riva resta vuota il fiordo cade.

- Finché aspettano, reagiscono: esultano, si annoiano, affilano le asce, litigano per chi va prima.
- **Il grido del salto:** appare in un fumetto, senza fermare il gioco. Ognuno ne ha almeno tre, coerenti con il suo carattere, e non si ripetono finché non sono finiti. Per esempio: "Tutto, purché non sia un'altra barca!" (Helga Maldimare), "Settant'anni di fila!" (Ketil il Vecchio), "AAAAAAAAAAH!" (Eskil il Silenzioso). L'ultimo rimasto, chiunque sia, grida "Prossima fermata: Valhalla!". Nomi e testi sono in `game/locale/strings.csv`.
- Ogni livello riparte da dieci.

## Torri

La **mano** contiene fino a 5 tipi di torre. Le torri si costruiscono con l'oro del livello e hanno 3 gradi. Ogni copia dello stesso tipo costa un po' di più.

**Le rune si incidono sul tipo di torre, non sulla singola torre.** Se metti Kenaz sugli arcieri, tutti gli arcieri tirano frecce infuocate fino alla fine del livello. Così la build cresce di ondata in ondata, si vede sullo schermo e richiede pochi tocchi.

| Torre | Bersagli | Carattere | Milestone |
|---|---|---|---|
| Vedetta | galleggianti, volanti | Arciere rapido, un bersaglio, debole contro le armature | M1 |
| Catapulta | galleggianti, sommersi | Lenta, colpo ad area, manca i veloci | M1 |
| Braciere | galleggianti | Portata corta, lascia acqua in fiamme | M1 |
| Menhir | nessuno | **Trasmette alle torri adiacenti una runa per grado** | M1 |
| Albero dei corvi | volanti, galleggianti | Corvi che inseguono il bersaglio | M2 |
| Arpione | galleggianti, sommersi | Trafigge e trascina indietro | M2 |
| Corno | tutti | Onda sonora che respinge | dopo |
| Idromeleria | nessuno | Le torri vicine sparano più in fretta ma meno dritto | dopo |
| Sauna | galleggianti, sommersi | Nube di vapore che rallenta e fa emergere | dopo |
| Drakkar | galleggianti | Torre che pattuglia sull'acqua | dopo |

## Rune

Ogni tipo di torre ha 3 incavi. Una runa modifica una fase del colpo (lancio, volo, impatto, uccisione), quindi le rune si combinano da sole.

### Regola della somma

**Il risultato di due rune deve essere quello che il giocatore si aspetta leggendo le due descrizioni.** Se una incendia e l'altra triplica i colpi, escono tre colpi infuocati.

1. Entrambi gli effetti restano sempre presenti e visibili. Una fusione non ne cancella mai uno e non è mai peggiore delle rune singole.
2. L'effetto speciale di una bindrune è una **conseguenza logica** dei due effetti, non una sorpresa scollegata.
3. Prova pratica: chi conosce le due rune deve poter dire "certo, ha senso" vedendo la fusione, senza spiegazioni.

| Runa | Effetto | Milestone |
|---|---|---|
| Kenaz (fuoco) | Il colpo incendia | M1 |
| Isa (ghiaccio) | Il colpo raffredda, poi congela | M1 |
| Thurisaz (tuono) | Il colpo salta a un nemico vicino | M1 |
| Hagalaz (grandine) | All'impatto si divide in schegge | M1 |
| Berkano (betulla) | Tre colpi a ventaglio, ciascuno più debole | M1 |
| Laguz (acqua) | Il colpo bagna e spinge | M2 |
| Raidho (viaggio) | Il colpo insegue il bersaglio | M2 |
| Uruz (forza) | Il colpo trapassa | M2 |
| Fehu, Jera, Ansuz, Gebo, Perthro, Nauthiz | Oro, crescita, eco, scambio, caso, disperazione | dopo |

### Reazioni

Regole generali, valide per qualunque fonte. Gli stati appartengono anche alle **caselle d'acqua**, non solo ai nemici.

- **Fulmine sull'acqua:** se colpisce un nemico in mare, la scarica si propaga sulle caselle d'acqua vicine.
- **Bagnato + gelo:** congelamento immediato; l'acqua ghiaccia per poco e rallenta chi segue. Quando si scioglie, lascia bagnato chi ci passa.
- **Congelato + colpo pesante:** il nemico va in frantumi e ferisce i vicini.
- **Fuoco + gelo:** vapore che rallenta e, da M2, fa emergere i sommersi. Si aggiunge ai due stati, non li cancella.
- **Fuoco sull'acqua:** chiazza in fiamme. Da M2 un'onda può spostarla.

### Bindrune

Nella tradizione norrena le *bindrune* fondono più rune in un solo segno. Qui sono le nostre sinergie: tutte le coppie funzionano grazie alla regola della somma, e alcune ottengono anche un nome, un simbolo e un tocco in più. Alla prima scoperta il gioco si ferma un istante, mostra il nuovo simbolo e lo scrive nel **Codice**, la raccolta delle scoperte.

| Fusione | Nome | Somma dei due effetti | Tocco in più |
|---|---|---|---|
| Kenaz + Berkano | Ventaglio di Muspell | Tre colpi infuocati | Dove cadono vicini, le fiamme si uniscono in una chiazza grande |
| Kenaz + Hagalaz | Pioggia di Surtr | Schegge infuocate | Ogni scheggia lascia una piccola fiamma |
| Isa + Hagalaz | Grandine di Skadi | Schegge gelate | Chi muore congelato esplode in altre schegge |
| Kenaz + Isa | Löyly | Colpo che brucia e raffredda | Dove il ghiaccio incontra il fuoco nasce vapore bollente |
| Thurisaz + Isa | Aurora | Fulmine che salta e raffredda | Tra nemici congelati salta più lontano |
| Thurisaz + Laguz | Marea di Thor | Fulmine che bagna e spinge | La scarica corre più a lungo sull'acqua |
| Raidho + Uruz | Caccia selvaggia | Colpo che insegue e trapassa | Dopo aver trapassato cerca il bersaglio successivo |
| Raidho + Berkano | Stormo | Tre colpi che inseguono | Ognuno sceglie un bersaglio diverso |
| Laguz + Uruz | Onda lunga | Colpo che spinge e trapassa | Diventa un'onda larga quanto il canale |

### Regole di calcolo

- Contano al massimo 2 copie della stessa runa, sommando torre e Menhir. La seconda potenzia l'effetto e ne cambia l'aspetto. Incidere una terza copia sulla stessa torre è rifiutato con una spiegazione; se la terza arriva dal Menhir, non ha effetto e l'interfaccia lo segnala.
- Le bindrune nascono anche tra una runa propria e una trasmessa. Un Menhir non trasmette ad altri Menhir e due Menhir non si sommano sulla stessa torre.
- Una runa incisa si può sostituire; la vecchia va persa.
- Gli effetti secondari (schegge, salti, nubi) colpiscono tutte le quote.
- Ogni colpo lanciato ha una propria catena di effetti, che si ferma alla terza generazione. Nella stessa catena un nemico è colpito al massimo una volta per generazione. I tre colpi di Berkano sono tre catene distinte.

## Rubini e Yggdrasil

Yggdrasil, l'albero che nella mitologia norrena regge i nove mondi, è la schermata di crescita permanente. Cresce davvero: ogni nodo acceso fa spuntare foglie, luci e abitanti. Lo scoiattolo **Ratatoskr**, che nel mito porta insulti su e giù per il tronco, spiega i nodi e commenta le scelte.

### Rubini

| Difficoltà | Prima vittoria | Impresa: nessun vichingo perso | Vittorie successive |
|---|---|---|---|
| Facile | 3 | +1 | 1 |
| Medio | 5 | +2 | 1 |
| Difficile | 8 | +3 | 2 |

- Con tutte le prime vittorie e le imprese si ottengono 66 rubini. L'albero intero ne costa 60: si completa giocando bene, senza ripetere livelli per forza.
- Una sconfitta dopo metà livello dà 1 rubino, al massimo una volta per livello e difficoltà: chi è bloccato riceve una spinta.
- I rubini **non si comprano** e non si ottengono guardando pubblicità.
- Si possono riassegnare tutti in ogni momento, gratis: sperimentare non deve costare.

### I tre rami

Tre tipi di nodo: **torri** nuove, **talenti** che cambiano il modo di giocare, **potenziamenti** piccoli e permanenti. I potenziamenti sono la minoranza.

| Ramo | Nodi |
|---|---|
| **Midgard** (torri) | Albero dei corvi (torre); Arpione (torre); Fondamenta: la prima torre di ogni livello costa la metà; Mastro d'ascia: vendere rimborsa tutto tra un'ondata e l'altra; Mira: +5% di portata, 2 gradi |
| **Asgard** (rune) | Laguz, Raidho, Uruz (rune); Occhio di Odino: tre rune tra cui scegliere invece di due; Ripensamento: cambia l'offerta una volta per livello; Eredità: inizi con una runa a scelta |
| **Niflheim** (mare e vichinghi) | Zattera in più; Barba di Njörðr: le zattere si possono riprendere tra un'ondata e l'altra; Ultimo saluto: chi salta addosso a un nemico ferisce anche i vicini; Acque inquiete: le reazioni sull'acqua durano di più; Tesoretto: +10% di oro iniziale, 2 gradi |

### Equilibrio

- Facile si vince in tutti i livelli **senza alcun nodo**. Medio è alla portata con pochi nodi, difficile con circa metà albero e una buona build.
- L'albero intero non deve rendere banale il difficile: aggiunge possibilità, non forza bruta.

## Nemici

Ogni nemico pone una domanda alla difesa. Nemici nuovi, non solo più resistenti.

| Nemico | Quota | Domanda | Milestone |
|---|---|---|---|
| Barchino | galleggiante | Hai abbastanza colpi? Costa 1 vichingo | M1 |
| Nave scudata | galleggiante | Hai colpi pesanti? L'armatura toglie danno a ogni colpo. Costa 2 vichinghi | M1 |
| Corvo di Hel | volante | Hai difese contro l'aria? Costa 1 vichingo | M1 |
| Draugr nuotatore | sommerso | Sai colpire sott'acqua? | M2 |
| Barca dello sciamano | galleggiante | Sai scegliere chi eliminare prima? | M2 |
| Nave incendiaria | galleggiante | Sai fermarla lontano dalle zattere? | M2 |
| **Boss: Kraken in ferie** | sommerso | Afferra le zattere e chiude passaggi. Costa 5 vichinghi | M2 |
| **Boss: Naglfar** | galleggiante | Nave di unghie che perde pezzi, e i pezzi combattono | dopo |
| **Boss: Jörmungandr** | tutte | Il serpente è così lungo da diventare parte della mappa | dopo |

## Dopo la prima versione

Idee conservate, da riprendere solo se la 1.0 piace. Non si progettano ora:

- **Saga:** una serie di livelli di fila in cui la build si conserva, con doni degli dei e Patti di Loki.
- Altri livelli e boss (Naglfar, Jörmungandr), torri (Corno, Idromeleria, Sauna, Drakkar) e rune (Fehu, Jera, Ansuz, Gebo, Perthro, Nauthiz).

## Cosa non è

- Niente energia, valute a pagamento, casse premio, timer o notifiche insistenti.
- Niente vantaggi in vendita, nemmeno i rubini. L'unico acquisto toglie la pubblicità.
- Niente account, server o multiplayer nella versione 1.0.
