# Runefjord

Tower defense roguelike in pixel art per iOS e Android. Difendi l'ultimo villaggio in fondo al fiordo fondendo rune in armi assurde.

**Stato:** M1, prototipo. Il nome è provvisorio.

## Struttura

| Cartella | Contenuto |
|---|---|
| `docs/` | Vision, requisiti, ricerca, decisioni |
| `game/` | Progetto Godot 4.8 |
| `art/` | Sorgenti e strumenti per grafica e audio |
| `qa/` | Piani di prova e rapporti |

## Preparazione

Servono [Godot 4.8](https://godotengine.org/) e [gitleaks](https://github.com/gitleaks/gitleaks).

```sh
brew install --cask godot
brew install gitleaks
git config core.hooksPath .githooks
```

Per avviare il gioco:

```sh
godot --path game
```

L'avvio funziona da quando DEV consegna M1-D1 ([piano di M1](docs/m1.md)).

Chi contribuisce, persona o agente, parte da [AGENTS.md](AGENTS.md).

Tutti i diritti riservati.
