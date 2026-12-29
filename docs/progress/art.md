# Avanzamento: ART

**Fatto:**
- A1: strumento `pix` in `art/`, con controlli, esportazione ripetibile, anteprime, scene, test e guida (`art/README.md`).
- A2a: tavolozza e regole in `art/STYLE.md`.
- A2b: schermata finta `art/scenes/battle.toml` con dieci vichinghi, 4 torri, 3 nemici, zattere e tre frecce infuocate (Kenaz + Berkano).
- Tavola dei simboli per D-006: 5 rune e 5 bindrune, `uv run pix symbols`.
- Colpi a strati: `art/scenes/shots.toml`.

**In corso:** A2c, in attesa della revisione di GM sulla schermata e di QA sui simboli.

**Prossimo passo:** applicare le correzioni, poi A3a: esportare le caselle con `cd art && uv run pix build`.

**Da sapere:**
- Niente è ancora in `game/assets/`: si esporta dopo l'approvazione.
- Mancano per A3: nemici `side`/`down`/`up` completi (ora barchino solo `side`, nave e corvo solo `down`), torri di grado 2 e 3, attacco del braciere, effetti di impatto e stati, minuscole e accenti nel font.
- DEV deve sapere che il terreno usa una griglia doppia e che i colpi sono strati sovrapposti con lo stesso pivot: regole in `art/STYLE.md`.
- Hagalaz ruotata di 90 gradi somiglia a una Z: le rune non si ruotano mai nel gioco. Da confermare con QA.
- Thurisaz + Berkano mostra tre scariche insieme: partono da fotogrammi diversi per non sembrare saette parallele. Da confermare con QA.
- Pillow 12.0.0 (licenza MIT-CMU) è l'unica dipendenza dello strumento; hatchling 1.28.0 serve solo a installarlo. Da registrare in `docs/decisions.md`.
