"""Run with: uv run python -m unittest discover tests"""
import csv
import re
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from pix import ART, SCENES, export, font, lint, palette, scene, sight, sprite
from pix.canvas import Canvas
from pix.gen import heights, slabs
from pix.world import World


class CanvasTest(unittest.TestCase):
    def test_mirror_and_outline(self):
        self.assertEqual(Canvas.from_text("cd", "even").px, [list("cddc")])
        self.assertEqual(Canvas.from_text("cd", "odd").px, [list("cdc")])
        self.assertEqual(["".join(r) for r in Canvas.from_text("c").outlined().px], [".K.", "KcK", ".K."])

    def test_bad_grids_are_rejected(self):
        with self.assertRaisesRegex(ValueError, "row 2 is 1 wide"):
            Canvas.from_text("cd\nc")
        with self.assertRaisesRegex(ValueError, "unknown palette key"):
            Canvas.from_text("?")

    def test_part_outside_frame_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "outside"):
            Canvas(1, 1).blit(Canvas.from_text("cd"), 0, 0)


class SourceTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.sprites = [sprite.load(p) for p in sprite.all_paths()]

    def test_every_source_passes_the_checks(self):
        self.assertEqual({(s.waiting, s.id): p for s in self.sprites if (p := lint.check(s))}, {})

    def test_export_is_repeatable(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            for s in self.sprites:
                one = export.write(s, Path(a))
                two = export.write(sprite.load(sprite.find(f"{'next/' if s.waiting else ''}{s.category}/{s.id}")), Path(b))
                for ext in (".png", ".json"):
                    self.assertEqual(one.with_suffix(ext).read_bytes(), two.with_suffix(ext).read_bytes(), s.id)

    def test_vikings_share_animations_and_differ(self):
        vikings = [s for s in self.sprites if s.category == "vikings"]
        self.assertEqual(len(vikings), 10)
        self.assertTrue(all(set(v.animations) == {"idle", "talk", "cheer", "charge", "leap", "sit", "back", "sit_back"} for v in vikings))
        self.assertEqual(len({str(v.frames[0].px) for v in vikings}), 10)

    def test_shot_layers_share_frame_and_pivot(self):
        # The eagle is a creature that flies by itself, not a body to be covered with rune layers of the same frame.
        shots = [s for s in self.sprites if s.category == "projectiles" and s.id != "eagle"]
        self.assertGreater(len(shots), 5)
        self.assertEqual(len({(tuple(s.size), tuple(s.pivot)) for s in shots}), 1)

    def test_every_rune_has_its_own_colour(self):
        runes = palette.runes()
        self.assertEqual(set(runes), {p.stem for p in sprite.all_paths() if p.parent.name == "runes"})
        self.assertEqual(len({spec["colour"] for spec in runes.values()}), len(runes))

    def test_guardians_can_carry_any_tower(self):
        guardians = [s for s in self.sprites if s.size_class == "guardian"]
        self.assertEqual(len({s.id for s in guardians}), 4)
        every = sorted((t for t in self.sprites if t.category == "towers"), key=lambda t: t.waiting)
        for s in guardians:  # one that waits in `next` carries the tower that waits there, or that of the game if it does not change
            towers = {t.id: t.derived[0] for t in every if s.waiting or not t.waiting}
            back, front = s.exports
            drawn = {t: [self.on_board(back, front, tower, f, i) for i in range(len(s.frames)) for f in tower.frames]
                     for t, tower in towers.items()}
            whole = [t for t, frames in drawn.items() if all(f.px in [d.px for d in frames] for f in s.frames)]
            self.assertEqual(len(whole), 1, f"{s.id}: back, tower and front must give the drawn Guardian")
            for a in s.animations.values():  # the tower follows the hull, it does not jump with its own flame
                ys = [y for _, y in back.mounts[a["from"]:a["from"] + a["count"]]]
                self.assertLessEqual(max(abs(p - q) for p, q in zip(ys, ys[1:])), 1, s.id)

    def test_bosses_with_a_place_for_the_banner_look_the_same_without_it(self):
        ships = [s for s in self.sprites if s.id in ("fire_ship", "shield_ship", "whale")]
        self.assertEqual(len(ships), 3)
        for s in ships:
            whole, back, front = s.exports
            self.assertIs(whole, s)
            for i, drawn in enumerate(s.frames):
                c = Canvas(*s.size)
                c.blit(back.frames[i], 0, 0)
                c.blit(front.frames[i], 0, 0)
                self.assertEqual(c.px, drawn.px, f"{s.id} {i}")

    @staticmethod
    def on_board(back, front, tower, frame, i):
        c, (x, y) = Canvas(*back.size), back.mounts[i]
        c.blit(back.frames[i], 0, 0)
        c.blit(frame, x - tower.pivot[0], y - tower.pivot[1], clip=True)
        c.blit(front.frames[i], 0, 0)
        return c

    def test_scenes_render(self):
        for path in SCENES.glob("[!_]*.toml"):
            self.assertEqual({p[3] for p in scene.render(path).getdata()}, {255}, path.name)


class IconTest(unittest.TestCase):
    def test_icon_is_square_opaque_and_in_every_size(self):
        icon = sprite.load(sprite.find("icon/app"))
        with tempfile.TemporaryDirectory() as tmp:
            for path, side in zip(export.squares(icon, Path(tmp)), (1024, 192), strict=True):
                with Image.open(path) as image:
                    self.assertEqual((image.mode, image.size), ("RGB", (side, side)))


class FontTest(unittest.TestCase):
    def test_fonts_cover_the_texts_of_the_game(self):
        tables = [path.read_text().splitlines() for path in sorted((ART.parent / "game/locale").glob("*.csv"))]
        cells = [cell.replace("\\n", "\n") for table in tables for row in csv.reader(table) for cell in row[1:]]  # as Godot reads them
        shown = [re.sub(r"\{\w+\}", "0", cell) for cell in cells]  # the game puts a number in place of {damage_factor}
        used = {ch for cell in shown for ch in cell} - {"\n"}
        self.assertEqual(used - set(font.glyphs("skald")), set())
        self.assertEqual(set(font.glyphs("skald")), set(font.glyphs("skald_large")))
        self.assertEqual({ch.upper() for ch in used} - set(font.glyphs("saga")), set())

    def test_exported_fonts_are_reproducible(self):
        with tempfile.TemporaryDirectory() as a, tempfile.TemporaryDirectory() as b:
            for one, two in zip(export.fonts(Path(a)), export.fonts(Path(b))):
                self.assertEqual(one.read_bytes(), two.read_bytes(), one.name)


class SightTest(unittest.TestCase):
    def test_greys_stay_and_red_loses_its_colour(self):
        for kind in sight.KINDS:
            self.assertTrue(all(abs(v - 128) <= 2 for v in sight.seen((128, 128, 128), kind)), kind)
        red, green, _ = sight.seen((220, 40, 40), "deuteranopia")
        self.assertLess(red - green, 60)

    def test_a_sheet_has_the_picture_and_every_kind(self):
        sheet = sight.sheet([Image.new("RGB", (10, 5), "red")])
        self.assertEqual(sheet.size, (16 * 4, 16 + 11))


class LintTest(unittest.TestCase):
    def test_open_outline_and_pivot_are_reported(self):
        s = sprite.Sprite("x", "towers", (2, 1), (9, 0), [Canvas.from_text("cc")], {}, size_class="small",
                          extent={"idle": (24, 30)})
        self.assertEqual(len(lint.check(s)), 2)

    def test_small_details_are_found_but_eyes_are_allowed(self):
        self.assertEqual(lint.too_small(Canvas.from_text("ccc\ncKc\nccc\nccc")), [])
        self.assertEqual(lint.too_small(Canvas.from_text("cccc\ncdcc\ncccc\ncccc")), [("d", 1, 1)])

    def test_generated_shapes_are_cleaned(self):
        c = Canvas.from_text("ccccc\nccdcc\nccccc\nKKKKK")
        self.assertEqual(["".join(r) for r in c.cleaned().px], ["ccccc"] * 3 + ["KKKKK"])

    def test_three_tones_and_wrong_sizes_are_reported(self):
        def problems(**kw):
            return lint.check(sprite.Sprite("x", "vikings", (2, 2), (0, 0), [Canvas(2, 2)], {}, **kw))
        rows = Canvas.from_text("\n".join(["112233"] * 2))
        self.assertIn("3 tones of stone", problems(parts={"a": rows}, size_class="person")[0])
        self.assertIn("must be 8x7", problems(parts={"head": Canvas(9, 7)}, size_class="person")[0])
        self.assertIn("does not fit", problems(size_class="person", extent={"idle": (12, 20)})[0])
        self.assertIn("size class", problems()[0])


class BankTest(unittest.TestCase):
    def test_neighbouring_tiles_meet(self):
        """Where two tiles share the same two cells, land must start on the same row, whatever the kind of bank."""
        kinds = [sprite.load(sprite.find(f"spring/bank_{n}")).frames[:16] for n in (1, 2, 3)]
        coast = lambda frames, mask, x: sum(frames[mask].solid(x, y) for y in range(32))
        for right in range(16):
            for left in range(16):
                shared = (left >> 1 & 1, left >> 3 & 1) == (right & 1, right >> 2 & 1)
                if shared:
                    ends = [coast(k, left, 31) for k in kinds] + [coast(k, right, 0) for k in kinds]
                    self.assertLessEqual(max(ends) - min(ends), 3, (left, right, ends))


class HeightsTest(unittest.TestCase):
    def test_low_blocks_stay_inside_their_cells(self):
        for world in heights.WORLDS:
            for w, h in ((3, 2), (2, 2), (2, 1), (1, 2), (1, 1)):
                frames, animations, _ = heights.block(world, w, h)
                for c in frames[animations["low"]["from"]:]:
                    self.assertEqual({key for row in c.px[:heights.RISE] for key in row}, {"."}, (world, w, h))

    def test_every_crater_has_fire_under_its_smoke(self):
        for w, h in ((3, 2), (2, 2), (2, 1), (1, 2), (1, 1)):
            frames, _, mounts = heights.block("volcano", w, h)
            self.assertEqual(len(mounts), len(frames))
            for c, (x, y) in ((c, at) for c, at in zip(frames, mounts) if at):
                around = {c.get(x + i, y + j) for i in range(-3, 4) for j in range(-3, 4)}
                self.assertTrue(around & set("ijy"), (w, h, x, y))

    def test_nothing_rises_over_a_cell_where_one_can_build(self):
        spec = {"world": "volcano", "unit": 32, "size": [160, 160], "origin": [0, 0],
                "map": "CCCCC CCCCC CCRCC CCCCC CCCCC"}
        for block in World(spec, 0).mountains():
            (w, h), (x, y) = block["size"], block["cell"]
            above = {(round(x - (w - 1) / 2) + i, round(y - (h - 1) / 2) - 1) for i in range(w)}
            self.assertEqual(block["animation"], "low" if (2, 2) in above else "tall", block)
            self.assertFalse(block["smokes"] and (2, 2) in above)


class SlabTest(unittest.TestCase):
    def test_a_piece_is_one_block_without_seams(self):
        frames, animations = slabs.slab()
        whole = frames[animations["whole"]["from"]:][:16]
        for mask, c in enumerate(whole):
            middle = range(8, 20)
            sides = ([c.get(k, 0) for k in middle], [c.get(31, k) for k in middle],
                     [c.get(k, 31) for k in middle], [c.get(0, k) for k in middle])
            for bit, side in enumerate(sides):
                if mask >> bit & 1:
                    self.assertFalse({".", "K"} & set(side), (mask, bit))

    def test_under_water_there_is_no_ink(self):
        frames, animations = slabs.slab()
        for c in frames[animations["trace"]["from"]:][:16]:
            self.assertFalse(any("K" in row for row in c.px))


class PaletteTest(unittest.TestCase):
    def test_only_the_shadow_is_translucent(self):
        self.assertEqual([k for k, (_, c) in palette.load().items() if c[3] != 255], [palette.SHADOW])

    def test_missing_glyph_is_reported(self):
        with self.assertRaisesRegex(ValueError, "no glyph"):
            font.text("€")


if __name__ == "__main__":
    unittest.main()
