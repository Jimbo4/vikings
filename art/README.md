# Grafica di Vikings

`pix` trasforma file di testo in sprite, animazioni e scene di prova. Serve solo [uv](https://docs.astral.sh/uv/); la prima esecuzione prepara da sola l'ambiente locale.

```sh
cd art
uv run pix check                      # controlla tutti gli sprite
uv run pix preview lookout skiff      # fotogrammi ingranditi
uv run pix scene battle               # schermata finta, 5x
uv run pix scene battle --scale 8 --crop 0 285 216 455
uv run pix scene shots                # come si sommano i colpi; `beasts` drago e serpente, `title` logo
uv run pix compare battle             # la scena com'era (--rev) accanto a com'è
uv run pix symbols                    # simboli dritti, specchiati e ruotati (D-006)
uv run pix build                      # controlla ed esporta in game/assets, font compresi
uv run pix build ui fonts             # solo alcune categorie
uv run pix build --verify             # fallisce se game/assets non corrisponde ai sorgenti
uv run python -m unittest discover tests
```

Le anteprime finiscono in `art/build/`, fuori da git. `--grey` mostra la scala di grigi. `uv run pix <comando> --help` elenca le opzioni.

## Struttura

| Percorso | Contenuto |
|---|---|
| `palette.toml` | Tutti i colori, ognuno con una lettera |
| `sprites/<categoria>/<id>.toml` | Un file per sprite; il nome è l'ID usato dal gioco |
| `scenes/*.toml` | Schermate finte composte con gli sprite veri. `extends` unisce le parti condivise (`_*.toml`), `level` prende la mappa dal gioco |
| `fonts/*.txt` | Caratteri disegnati a griglia: `saga` (titoli e numeri), `skald` (frasi). `~ à a grave` compone una lettera accentata |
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
- `over` elenca le parti davanti a tutte. `["parte", x, y, "flip"]` la specchia.
- `size_class` è la classe di `sizes.toml`; `body` elenca le parti da misurare.
- `extends = "_base"` parte da un altro file, con percorso relativo. `sprites/_people.toml` contiene l'unica figura umana. I file che iniziano con `_` non sono sprite. I dieci vichinghi usano così lo stesso scheletro.
- `generator = "terrain.land"` con `[params]` usa una funzione di `pix/gen/` al posto delle griglie.
- `[lint] outline = "motivo"` disattiva un controllo e spiega perché.
