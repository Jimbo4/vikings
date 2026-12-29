# Avanzamento: ART

**Fatto:** A1 e A2 (approvati, D-014).

**In corso:** A3, un commit per passo, con esportazione in `game/assets/`:
- [x] a) caselle, cartello della fermata
- [x] b) torri: gradi 1-3, attesa e attacco
- [x] c) nemici: `down`, `side`, `up`
- [x] d) vichinghi
- [ ] f) colpi ed effetti: zone, stati, impatti, reazioni
- [ ] schermate finte 216x468 e 216x384 sulla mappa vera `fjord_01`
- [ ] g) interfaccia, font con minuscole e accenti, logo
- [x] e) rune e bindrune (approvate da QA)
- [ ] h) riordino

**Prossimo passo:** `cd art && uv run pix check && uv run pix build`, poi il primo passo non spuntato.

**Da sapere:**
- Regole per DEV in `art/STYLE.md`: griglia doppia del terreno, strati dei colpi, disposizione dello schermo.
- I simboli nuovi restano in `hold` dentro `art/export.toml` finché QA non li approva.
