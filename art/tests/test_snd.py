"""Run with: uv run python -m unittest discover tests"""
import json
import unittest

from snd import AUDIO, RATE, lint, source, synth


def sound(**layer) -> dict:
    kind = {"kind": "act", "level": -20, "longest": .8, "gap": .1, "voices": 1}
    return {"id": "probe", **kind, "layer": [{"wave": "sine", "freq": 600, "decay": .2, **layer}]}


class SynthTest(unittest.TestCase):
    def test_notes(self):
        self.assertAlmostEqual(synth.hertz("A4"), 440)
        self.assertAlmostEqual(synth.hertz("C5"), 523.25, places=2)

    def test_same_text_same_samples_and_variants_differ(self):
        spec = sound(wave="noise") | {"jitter": 2}
        self.assertEqual(synth.render(spec, 1), synth.render(spec, 1))
        self.assertNotEqual(synth.render(spec, 1), synth.render(spec, 2))

    def test_length_and_loudness(self):
        samples = synth.render(sound(hold=.1))
        self.assertAlmostEqual(len(samples) / RATE, .302, places=2)
        self.assertAlmostEqual(lint.decibel(synth.loudest(samples)), -20, delta=1)

    def test_later_notes_are_added_in_place(self):
        self.assertAlmostEqual(len(synth.render(sound(notes=["C5", "-", "E5"], step=.1))) / RATE, .402, places=2)


class LintTest(unittest.TestCase):
    def found(self, spec, samples=None):
        return " ".join(lint.check(spec, samples or synth.render(spec)))

    def test_good_sound(self):
        self.assertEqual(self.found(sound()), "")

    def test_defects_are_reported(self):
        self.assertIn("lasts", self.found(sound(decay=2)))
        self.assertIn("phone speaker", self.found(sound(freq=60)))
        self.assertIn("tiring", self.found(sound(freq=8000)))
        good = synth.render(sound())
        self.assertIn("abruptly", self.found(sound(), good[:len(good) // 4]))
        self.assertIn("clicks", self.found(sound(), good[:99] + [good[99] + .8] + good[100:]))
        self.assertIn("silence", self.found(sound(), good + [0.0] * RATE))


class SourceTest(unittest.TestCase):
    def test_descriptions_and_index(self):
        sounds = source.load()
        self.assertTrue(all(s.get("about") for s in sounds))
        self.assertEqual(len({s["id"] for s in sounds}), len(sounds))
        index = json.loads((AUDIO / "sounds.json").read_text())
        self.assertTrue(all((AUDIO / f).exists() for entry in index.values() for f in entry["files"]))

    def test_frequent_shots_have_variants(self):
        for spec in source.load():
            if spec["kind"] == "often":
                self.assertGreaterEqual(spec.get("variants", 1), 2, spec["id"])


if __name__ == "__main__":
    unittest.main()
