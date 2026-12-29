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

La prima versione ha **3 livelli**, ognuno giocabile a **facile, medio e difficile**. Un livello dura 4-6 minuti. Vincendo si ottengono **rubini**, da spendere nell'albero **Yggdrasil** per talenti, torri e potenziamenti permanenti.

1. **Prepara.** Guarda chi arriva nella prossima ondata, trascina torri e zattere sul fiordo. La pausa è sempre disponibile e si può costruire mentre è attiva.
2. **Difendi.** 10 ondate: la prima ha 1 o 2 nemici, l'ultima al massimo 14. Pochi nemici, ognuno riconoscibile e importante. Chi chiama l'ondata in anticipo riceve oro.
3. **Fondi e sblocca.** Dopo le ondate dispari (1, 3, 5, 7, 9) scegli una runa su due e incidila su un tipo di torre. Alla fine delle ondate 2, 4, 6 e 8 arriva un **Guardiano**: battilo e sblocchi una torre nuova. Tutto vale per quel livello: ogni tentativo è una build nuova.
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
| Aiuti | Un po' d'oro in più | Nessuno | Zattere più care |

Facile è sempre aperto. Medio si apre vincendo facile, difficile vincendo medio. Ogni livello si apre vincendo il precedente a qualsiasi difficoltà.

### Il fiordo

- Griglia verticale di 11x15 caselle: acqua, roccia edificabile, scogliera non edificabile. **Tanta acqua e poca roccia:** circa 5 caselle edificabili all'inizio, il resto del posto si compra con le zattere.
- I nemici entrano dall'alto e puntano alla riva in basso. Hanno tre quote: **galleggianti**, **sommersi**, **volanti**. I volanti vanno dritti.
- **Zattere:** si comprano con l'oro, **una moneta a quadretto**, sempre. In mano ci sono 3 forme, da 1 a 4 quadretti: quella comprata sparisce e se ne pesca un'altra a caso. Ospitano torri e deviano le barche. Si posano solo quando non ci sono nemici in campo, non si rivendono e un pezzo che chiude ogni passaggio è rifiutato con una spiegazione.
- **Si compra trascinando:** torri e zattere si trascinano dal pannello al fiordo; rilasciando su una casella valida si paga e si posa, altrimenti l'oggetto torna al suo posto. Un tocco sulla zattera la ruota, un tocco sulla torre la descrive. L'ultima posa si può annullare finché non se ne fa un'altra o parte l'ondata.
- **Oro in numeri piccoli:** solo interi, da 1 a poche decine. Una torre costa meno di 10, un nemico comune vale 1.
- **Il percorso non è mai mostrato:** il giocatore legge il fiordo e immagina dove passeranno i nemici. Capire come una zattera cambierà la rotta è parte del divertimento.
- **Caselle speciali:** poche per mappa, con un effetto semplice (per esempio: portata maggiore, oppure "la prima runa vale doppio").

### I dieci vichinghi

I punti vita sono dieci guerrieri con nome, faccia e carattere, schierati sulla riva e impazienti di combattere. Quando un nemico supera le difese, uno di loro (o più, se il nemico è grosso) gli salta addosso gridando qualcosa di assurdo, lo porta via con sé e parte per il Valhalla. Per loro è una bella notizia; per te no, perché quando la riva resta vuota il fiordo cade.

- Finché aspettano, reagiscono: esultano, si annoiano, affilano le asce, litigano per chi va prima. **Se li tocchi, parlano:** ognuno ha dieci battute da toccato e dieci da salto, basate su carattere e passioni.
- **Il grido del salto:** appare in un fumetto, senza fermare il gioco. Le battute escono in ordine casuale e non si ripetono finché non sono finite. L'ultimo rimasto, chiunque sia, grida "Prossima fermata: Valhalla!". I nomi sono in `game/locale/strings.csv`, le battute in `game/locale/vikings.csv`.
- Ogni livello riparte da dieci.

| Vichingo | Carattere e passione |
|---|---|
| Astrid Mezzelmo | Non vede nulla e non lo ammette; vive per la zuppa |
| Bjarni il Puntuale | Orari, clessidre, ritardi altrui |
| Dagny Dueasce | Parla delle sue asce come di persone |
| Eskil il Silenzioso | Pesca e silenzio, finché non salta |
| Frida Abbracciaorsi | Abbracci per tutti, orso Biscotto compreso |
| Gunnar il Modesto | Saghe e statue, tutte su di sé |
| Helga Maldimare | Odia le barche, ama il suo orto |
| Ivar Toccavaame | File, turni e ingiustizie |
| Ketil il Vecchio | I suoi tempi, la schiena, il troll |
| Runa Ultimaparola | Non è d'accordo, e ha ancora qualcosa da dire |

## Torri

La **mano** contiene fino a 5 tipi di torre. **Si comincia con la sola Vedetta:** le altre 4 si vedono in ombra, con un lucchetto e l'ondata in cui arrivano, e si sbloccano battendo i Guardiani. Le torri si costruiscono con l'oro del livello e hanno 3 gradi. Ogni copia dello stesso tipo costa un po' di più e se ne possono avere **al massimo 4 per tipo** (D-030).

**Le rune si incidono sul tipo di torre, non sulla singola torre.** Se metti Kenaz sugli arcieri, tutti gli arcieri tirano frecce infuocate fino alla fine del livello. Così la build cresce di ondata in ondata, si vede sullo schermo e richiede pochi tocchi.

Il punto di partenza sono le dieci torri di Viking Defense, reinterpretate con nomi, aspetto e regole nostri. Ognuna deve avere una **forma d'attacco diversa**, riconoscibile guardando solo il movimento.

| Torre | Bersagli | Forma d'attacco | Ispirazione | Milestone |
|---|---|---|---|---|
| **Vedetta** | galleggianti, volanti | Freccia rapida su un bersaglio, debole contro le armature | Watchtower | M1 |
| **Catapulta** | galleggianti, sommersi | Masso ad arco, colpisce un'area, manca i veloci | Catapult | M1 |
| **Braciere** | galleggianti | Portata corta, lascia acqua in fiamme | Greek Fire | M1 |
| **Picco dell'aquila** | volanti, galleggianti | Montagna con un'aquila che gira in cerchio: piomba su un nemico nel raggio, lo artiglia (**sanguinamento**, danno nel tempo) e torna a girare | Falcon Cliff | M1 |
| **Menhir** | nessuno | Trasmette alle torri adiacenti una runa per grado | nostra | M1 |
| **Quercia sacra** | volanti | Foglie che inseguono il bersaglio, tante e leggere | Sacred Oak | M2 |
| **Corno di guerra** | galleggianti, sommersi | Onda sonora che colpisce e respinge **tutti** nel raggio | Bastion | M2 |
| **Idolo di pietra** | tutti | Sguardo continuo che rallenta chi sta nel raggio | Stone Head | M2 |
| **Totem della tempesta** | volanti, galleggianti | Scariche veloci; ogni quinta è un fulmine enorme | Sparkling Pillar, Sanctum of Tempest | M2 |
| **Arpione** | galleggianti, sommersi | Trafigge in linea retta e trascina indietro | nostra | M2 |
| Idromeleria, Sauna, Drakkar | | | nostre | dopo |

La frammentazione della Quarry of Rage è già coperta dalla runa Hagalaz. Con 10 torri e 5 posti in mano, dal secondo livello si sceglie quali 4 affidare ai Guardiani e in che ordine: Yggdrasil allarga la scelta, i Guardiani danno il ritmo.

**Rune e torri particolari:** la regola della somma vale per ogni forma d'attacco. Per esempio, sul Picco dell'aquila Kenaz dà un'aquila infuocata, Berkano tre aquile, Isa artigli che congelano.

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
- Ogni colpo lanciato ha una propria catena di effetti, che si ferma alla terza generazione. Nella stessa catena un nemico è colpito al massimo una volta per generazione **e per tipo di effetto**: un salto di fulmine e una scheggia non si escludono. I tre colpi di Berkano sono tre catene distinte.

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
| **Midgard** (torri) | cinque torri (Quercia sacra, Corno di guerra, Idolo di pietra, Totem della tempesta, Arpione); Fondamenta: la prima torre di ogni livello costa la metà; Mastro d'ascia: vendere rimborsa tutto tra un'ondata e l'altra; Mira: +5% di portata, 2 gradi |
| **Asgard** (rune) | Laguz, Raidho, Uruz (rune); Occhio di Odino: tre rune tra cui scegliere invece di due; Ripensamento: cambia l'offerta una volta per livello; Eredità: inizi con una runa a scelta |
| **Niflheim** (mare e vichinghi) | Occhio del falegname: quattro forme di zattera tra cui scegliere invece di tre; Barba di Njörðr: togliere una zattera tra un'ondata e l'altra rimborsa metà prezzo; Ultimo saluto: chi salta addosso a un nemico ferisce anche i vicini; Acque inquiete: le reazioni sull'acqua durano di più; Tesoretto: +10% di oro iniziale, 2 gradi |

### Equilibrio

- Facile si vince in tutti i livelli **senza alcun nodo**. Medio è alla portata con pochi nodi, difficile con circa metà albero e una buona build.
- L'albero intero non deve rendere banale il difficile: aggiunge possibilità, non forza bruta.

## Nemici

I nemici si dividono in **classi**: grandezza e modo di muoversi dicono subito come affrontarli. Ogni livello mescola almeno tre classi.

| Classe | Nemico | Quota | Domanda alla difesa | Vichinghi persi | Milestone |
|---|---|---|---|---|---|
| Piccoli | Barchino | galleggiante | Hai abbastanza colpi? | 1 | M1 |
| Grandi | Nave scudata | galleggiante | Hai colpi pesanti? L'armatura toglie danno a ogni colpo | 2 | M1 |
| A pezzi | **Serpente del fiordo** | galleggiante | Sai colpire più punti insieme? | da 1 a 3 | M1 |
| Volanti piccoli | Corvo di Hel | volante | Copri l'aria? Arrivano a stormi | 1 | M1 |
| Volanti grandi | **Drago di Hel** | volante | Hai danno contro l'aria, non solo copertura? | 3 | M1 |
| Piccoli | Draugr nuotatore | sommerso | Sai colpire sott'acqua? | 1 | M2 |
| Grandi | Barca dello sciamano | galleggiante | Sai chi eliminare prima? Cura i vicini | 2 | M2 |
| Grandi | Nave incendiaria | galleggiante | Sai fermarla lontano dalle zattere? | 2 | M2 |
| **Boss** | Kraken in ferie | sommerso | Afferra le zattere e chiude passaggi | 5 | M2 |

### I Guardiani

Chiudono le ondate 2, 4, 6 e 8. Sono versioni grandi e dorate di nemici che il giocatore sta per incontrare spesso, e portano a bordo, ben visibile, la torre che sbloccano.

| Ondata | Guardiano | ID | Sblocca |
|---|---|---|---|
| 2 | Barcone del contrabbandiere | `smuggler` | Catapulta |
| 4 | Ammiraglia scudata | `flagship` | Braciere |
| 6 | Capostormo di Hel | `raven_chief` | Picco dell'aquila |
| 8 | Drago anziano | `elder_drake` | Menhir |

- Arrivano per ultimi, da soli, con una breve presentazione che non ferma il gioco.
- La torre si sblocca appena il Guardiano cade. Se arriva alla riva servono **tre vichinghi** per abbatterlo: la torre si sblocca lo stesso, ma è costata cara. Così un errore pesa senza rendere impossibile il resto del livello.

### Il Serpente del fiordo

- Testa, tre pezzi di corpo e coda, che seguono la stessa scia: occupa più caselle e curva insieme al canale.
- Ogni pezzo ha la propria vita e i propri stati. Quando un pezzo muore, il serpente si accorcia e **accelera**.
- Finché ha pezzi di corpo, la testa subisce metà danno. Se muore la testa, muore tutto.
- Più è corto quando arriva, meno vichinghi porta via.
- Fulmini, schegge e onde rendono al massimo contro di lui: è il nemico che fa brillare le fusioni.

## Dopo la prima versione

Idee conservate, da riprendere solo se la 1.0 piace. Non si progettano ora:

- **Saga:** una serie di livelli di fila in cui la build si conserva, con doni degli dei e Patti di Loki.
- Altri livelli e boss (Naglfar, Jörmungandr), torri (Idromeleria, Sauna, Drakkar) e rune (Fehu, Jera, Ansuz, Gebo, Perthro, Nauthiz).

## Interfaccia

**Minimale, moderna, con stile.** Il fiordo è il protagonista; l'interfaccia appare quando serve e poi si fa da parte.

- Niente riquadri dentro riquadri e niente doppi bordi. Si separa con lo spazio e con pochi piani di colore.
- Un solo colore d'accento, l'oro, per l'unica azione importante del momento.
- In alto solo simboli e numeri: vichinghi, oro, ondata. In basso una fila di torri e una di zattere.
- Un simbolo chiaro invece di una parola, quando non è ambiguo. I testi lunghi compaiono solo toccando.
- Schede che scorrono dal basso, risposte immediate al tocco, movimenti brevi (circa 0,15 secondi).
- Il carattere arriva dai dettagli: un solo font in pixel, le rune come decorazione, le facce dei vichinghi.

## Cosa non è

- Niente energia, valute a pagamento, casse premio, timer o notifiche insistenti.
- Niente vantaggi in vendita, nemmeno i rubini. L'unico acquisto toglie la pubblicità.
- Niente account, server o multiplayer nella versione 1.0.
