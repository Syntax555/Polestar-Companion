"""Small offline regressions. Real row identities are verified in verify_upstreams."""
import unittest
from pathlib import Path

from verify_upstreams import ARCHIVE, NEXT, RELEASE, differences, records


class Research(unittest.TestCase):
    def test_evidence_links(self):
        matrix = Path("docs/CAPABILITIES.md").read_text()
        release = Path("docs/research/release.md").read_text()
        for value in (NEXT, RELEASE, ARCHIVE):
            self.assertIn(value, release)
        for document in Path("docs/research").glob("*.md"):
            self.assertIn(f"(research/{document.name})", matrix)
        for n in range(1, 8):
            self.assertIn(f"R{n:02}", matrix)

    def test_public_boundary(self):
        rows = Path("docs/research/polestar-api.md").read_text().splitlines()
        for symbol, contract in {
            "RegisterPack(meta)": "Pack authoring contract",
            "RegisterGuide(guide)": "Guide API v1",
            "Guides": "Internal",
            "API.ReplaceSteps(guideId, steps)": "Guide API v1",
            "Pins.OnWorldClick(fn)": "Internal",
            "Engine": "Engine.SetGuide(guideId)",
        }.items():
            matches = [r for r in rows if r.startswith(f"| `Polestar.{symbol}` |")]
            self.assertEqual(len(matches), 1, symbol)
            self.assertIn(contract, matches[0].split("|")[2])

    def test_catalog_rejects_missing_or_duplicate_evidence(self):
        for text in ("", "86752\trow\n86752\trow"):
            with self.assertRaises(ValueError):
                records(text)
        with self.assertRaisesRegex(ValueError, "IDs differ"):
            differences({86752: []}, {})

    def test_prerequisite_fields_are_source_specific(self):
        # Reduced examples from the paired v0.5.1 files, no titles or prose.
        quests = {86752: [], 4604: [""] * 9 + ["{4605,4606"]}
        codex = {86752: [""] * 11 + ["86746"], 4604: [""] * 14 + ["4606,4605,2955"]}
        self.assertEqual(differences(quests, codex), ({86752}, {4604}))
        # A purely reordered alternative group is equivalent.
        codex[4604][-1] = "4606,4605"
        self.assertEqual(differences(quests, codex), ({86752}, set()))
