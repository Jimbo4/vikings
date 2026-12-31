# Grafica e suoni di Vikings

`pix` trasforma file di testo in sprite, animazioni e scene di prova. Serve solo [uv](https://docs.astral.sh/uv/); la prima esecuzione prepara da sola l'ambiente locale.

```sh
cd art
uv run pix check                      # controlla tutti gli sprite
uv run pix preview spearman skiff     # fotogrammi ingranditi
uv run pix scene world_spring         # schermata finta, 5x
uv run pix scene world_spring --scale 8 --crop 0 285 216 455
uv run pix scene shots                # come si sommano i colpi; `battle` élite, `title` logo
uv run pix compare world_spring --rev dbcd13c  # la scena com'era accanto a com'è
uv run pix sight battle ~/shot.png --shrink 4  # scene o schermate viste con i tre tipi di daltonismo (U-04)
uv run pix symbols                    # simboli dritti, specchiati e ruotati (D-006)
uv run pix build                      # controlla ed esporta in game/assets, font compresi
uv run pix build ui fonts             # solo alcune categorie
uv run pix build --verify             # fallisce se game/assets non corrisponde ai sorgenti
uv run python -m unittest discover tests
```

Le anteprime finiscono in `art/build/`, fuori da git. `--grey` mostra la scala di grigi. `uv run pix <comando> --help` elenca le opzioni.

## Suoni

`snd` genera i suoni da testo, solo con la libreria standard di Python.

```sh
uv run snd check                      # durata, volume, scatti, asprezza, resa sul telefono
uv run snd preview towers             # onde e spettri in build/sounds.png, ascolto in build/sounds.wav (--first, --pause, --to)
uv run snd battle                     # dieci torri insieme, in build/battle.wav
uv run snd battle --music music/boss  # lo stesso con un brano sotto, e quanto gli effetti lo superano
uv run snd preview music --to music   # i quattro brani: figura e ascolto
uv run snd build                      # esporta i WAV e sounds.json in game/assets/audio
uv run snd build --verify
```

Un file di `sounds/` è un gruppo, ogni tabella è un suono:

```toml
[hit_spearman]
about = "Blade into wood"             # a cosa serve e come deve sembrare
kind = "often"                        # famiglia di _kinds.toml: volume, durata, pause
variants = 3                          # hit_spearman_1.wav, _2, _3
jitter = 2                            # quanto cambia l'altezza tra le varianti, in semitoni
[[hit_spearman.layer]]                   # gli strati si sommano
wave = "sine"                         # sine, triangle, square, noise
freq = [620, 300]                     # Hz o note ("A4"); due valori = scivola dal primo al secondo
fm = [1.4, 1.2]                       # rapporto e quantità: legno, vetro, metallo
decay = 0.09                          # anche attack, hold, at, volume, low, high, vibrato, curve
```

`notes` e `step` fanno una melodia, `echo = [secondi, quantità]` la coda, `like` copia un altro suono del gruppo. I nomi seguono gli eventi di `game/README.md`: `fire_<torre>`, `hit_<kind>`, `status_<stato>`, `zone_<kind>`, `kill_<nemico>` (`kill_sea_serpent_part` per corpo e coda), poi il nome dell'evento o della reazione. `game/assets/audio/sounds.json` dice al gioco quali file usare a caso, la pausa minima (`gap`) e quante voci insieme (`voices`).

### Musica

I brani sono partiture di testo in `music/`, esportate in `game/assets/audio/music/`. `_score.toml` contiene ciò che hanno in comune: tempo, accordi, melodie e strumenti (gli stessi strati dei suoni). Ogni brano è un elenco di parti:

```toml
[[part]]
instrument = "tuba"
play = ["theme", "", "bridge", "1 . - 5 . 5"]   # una voce per sezione di 8 battute: melodia, silenzio o motivo da ripetere
from = "A2"                                    # nota più bassa per i gradi dell'accordo (1 3 5 8)
up = -12                                       # semitoni, per le melodie
bars = "odd"                                   # solo le battute dispari (o "even")
```

Un segno vale un ottavo, sei fanno una battuta: `D4` nota, `.` tieni, `-` pausa, `x` colpo, `o` colpo piano, `135` accordo intero. Tempo, accordi e durata sono uguali per tutti: il gioco può cambiare brano a ogni battuta (`music.json`: secondi per battuta, battute, file). La coda dell'ultima battuta suona sopra la prima e il WAV dichiara da sé il ciclo. `snd check music` segnala stacchi, buchi, note che stridono e note fuori accordo sui tempi forti.

## Struttura

| Percorso | Contenuto |
|---|---|
| `palette.toml` | Tutti i colori, ognuno con una lettera |
| `sprites/<categoria>/<id>.toml` | Un file per sprite; il nome è l'ID usato dal gioco |
| `scenes/*.toml` | Schermate finte composte con gli sprite veri. `extends` unisce le parti condivise (`_*.toml`), `level` prende la mappa dal gioco. In `ui`, `line = [x0, y0, x1, y1]` è una linea di 2 px (`thick`), a punti con `step`, curva con un punto in più in mezzo che la attira; la tabella `turn` mostra una pagina che gira verso un'altra scena |
| `fonts/*.txt` | Caratteri disegnati a griglia: `saga` (titoli e numeri), `skald` (frasi), `skald_large` (le stesse frasi con il testo grande). `~ à a grave` compone una lettera accentata |
| `sizes.toml` | Classi di grandezza |
| `export.toml` | `hold`: simboli da non esportare finché QA non li controlla |
| `pix/` | Lo strumento; `pix/gen/` contiene terreno, rune e altri pezzi generati |

## Scrivere uno sprite

```toml
size = [24, 32]
pivot = [12, 28]
base = [["body", 4, 10]]          # parti presenti in ogni fotogramma: nome, x, y

[parts.body]
mirror = "even"                   # si disegna solo la metà sinistra
grid = """
.qp
qpo
"""
[parts.body_blue]
like = "body"                     # stessa parte, altri colori
swap = { q = "L", p = "M" }

[animations.idle]
fps = 4
frames = [[["body_blue", 4, 4]], [["body_blue", 4, 5]]]
```

- Le coordinate indicano il disegno **senza** contorno: il contorno si aggiunge fuori, da solo. `outline = ""` lo toglie, `outline = "r"` lo cambia colore.
- Una parte grande si può scrivere con `shapes` al posto di `grid`: forme una sull'altra, in coordinate del fotogramma intero (`pix/shapes.py`). Nei fotogrammi si mette a `0, 0`, e `"flip"` la specchia attorno al centro. Esempio: `sprites/enemies/werewolf.toml`.
- `over` elenca le parti davanti a tutte. `["parte", x, y, "flip"]` la specchia, `"upend"` la capovolge (anche insieme), `"wet"` la taglia alla riga `waterline`: serve per ciò che affonda.
- `size_class` è la classe di `sizes.toml`; `body` elenca le parti da misurare.
- `extends = "_base"` parte da un altro file, con percorso relativo. `sprites/_people.toml` contiene l'unica figura umana. I file che iniziano con `_` non sono sprite. I dieci vichinghi usano così lo stesso scheletro.
- Una parte con `sprite = "towers/catapult"` (e `animation`, `frame`) riusa un fotogramma di un altro sprite, senza ombra: così i Guardiani portano la torre vera.
- `sprites/next/<categoria>/<id>.toml` tiene la versione nuova di uno sprite finché non è approvata: non si esporta (`hold`). `next = true` in una scena, o il nome `next/<id>`, la mostra al posto di quella del gioco. All'approvazione i file si spostano in `sprites/<categoria>`.
- `world = "spring"` in una scena disegna il campo di un mondo come nel gioco: 32 px ridotti a 3/4, poi riva, equipaggio e interfaccia a grandezza piena. Con `unit = 32` si vede solo il campo, senza riduzione. Ciò che ha `cell` sta nel campo, ciò che ha `at` nell'interfaccia.
- `carries = ["cargo"]` in un Guardiano indica le parti che sono la torre a bordo. Nel gioco arrivano solo `<id>_back` e `<id>_front`, cioè ciò che sta dietro e davanti alla torre, con lo stesso riquadro, perno e animazioni; il Guardiano intero resta per le scene. Nel JSON, `mounts` ha un punto `[x, y]` per ogni fotogramma della striscia, in pixel dall'angolo in alto a sinistra: lì va il perno della torre. In una scena `cargo = "carried/war_banner"` mette a bordo qualcos'altro. Nei `block_*` del vulcano indica il cratere da cui esce il fumo, `null` dove non c'è.
- Lo strato `["mount", x, y]` in un fotogramma non disegna nulla: segna dove va il perno di ciò che sale a bordo, davanti agli strati che lo precedono e dietro ai seguenti. Lo usano Nave incendiaria e Nave scudata, che portano lo stendardo solo da boss (D-057): nel gioco arrivano interi, per le navi normali, e divisi in `<id>_back` e `<id>_front`, per il boss.
- Ogni torre esporta anche `carried/<id>` (`idle`): primo grado, senza ombra a terra, da mettere tra `_back` e `_front`.
- `squares = [1024, 192]` esporta icone quadrate e opache (`icon/app_1024.png`) al posto della striscia con il JSON.
- `generator = "worlds.bank"` con `[params]` usa una funzione di `pix/gen/` al posto delle griglie.
- `[lint] outline = "motivo"` disattiva un controllo e spiega perché.
