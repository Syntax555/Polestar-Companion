"""Documentation checks only. Run from the repository root."""
import re
import unittest
from pathlib import Path

EXPECTED = {f"{group}{n:02}" for group, count in
            dict(P=15, I=12, S=5, W=7, D=9, R=7, C=6, A=8, T=6, Q=6, G=6, M=6, H=7, L=6, J=6, K=6, N=6, B=6, V=8, E=8, F=7, U=7, X=7, Y=7, Z=7, O=7, AA=7, AB=7, AC=7, AD=7, AE=7, AF=7, AG=7, AH=7, AI=7, AJ=7, AK=7, AL=7, AM=7, AN=8, AO=8, AP=8, AQ=8, AR=8, AS=8, EX=10).items()
            for n in range(1, count+1)}
TABLE = Path("docs/REQUIREMENTS.md").read_text().splitlines()


def validate(lines):
    states = {}
    for line in lines:
        if not line.startswith("|") or line.startswith(("| ID |", "|---")):
            continue
        key, need, method, state = (x.strip() for x in line.strip("|").split("|"))
        if key in states or not need or not method or method.upper() in {"TODO", "TBD"}:
            raise ValueError(line)
        if state not in {"VERIFIED", "UNKNOWN", "PLANNED"}:
            raise ValueError(state)
        states[key] = state
    if states.keys() != EXPECTED:
        raise ValueError(EXPECTED.symmetric_difference(states))
    return states


class Contract(unittest.TestCase):
    def test_gate(self):
        results = validate(TABLE)
        self.assertEqual({k for k, v in results.items() if v == "VERIFIED"},
                         {k for k in EXPECTED if k[:-2] in ("D", "R", "C", "A", "T", "Q", "G", "M", "H", "L", "J", "K", "N", "B", "V", "E", "F", "U", "X", "Y", "Z", "O", "AA", "AB", "AC", "AD", "AE", "AF", "AG", "AH", "AI", "AJ", "AK", "AL", "AM", "AP", "AQ")
                          or k in {"S03", "S05", "I05", "I08"}
                          or (k.startswith(("AN", "AO", "AR")) and not k.endswith("08"))
                          or (k.startswith("AS") and k not in {"AS07", "AS08"})})

    def test_invalid_rows(self):
        rest = [line for line in TABLE if not line.startswith("| P01 ")]
        for bad in (rest, TABLE + TABLE, rest + ["| P01 | Need | | PLANNED |"]):
            with self.assertRaises(ValueError):
                validate(bad)

    def test_unknown_build(self):
        self.assertEqual(validate(TABLE)["S02"], "UNKNOWN")

    def test_live_gate_pending(self):
        self.assertEqual(validate(TABLE)["AN08"], "UNKNOWN")
        self.assertEqual(validate(TABLE)["AO08"], "UNKNOWN")
        self.assertEqual(validate(TABLE)["AR08"], "UNKNOWN")
        self.assertEqual(validate(TABLE)["AS07"], "UNKNOWN")
        self.assertEqual(validate(TABLE)["AS08"], "UNKNOWN")

    def test_original(self):
        original = Path("AGENTS-template.md").read_bytes()
        scoped = original.replace(b"Completion, not XP/hour, is the objective.",
                                  b"In Completionist mode, completion is the objective. Level and XP are constraints only.")
        self.assertNotEqual(scoped, original)
        scoped = scoped.replace(b"# Polestar Completionist ", b"# Polestar Companion ", 1)
        self.assertTrue(Path("AGENTS.md").read_bytes().startswith(scoped))

    def test_expansion(self):
        contract = Path("AGENTS.md").read_text()
        for heading in ("Product and modes", "Sources and engineering", "Rename and release", "Phase protocol"):
            self.assertEqual(contract.count("## " + heading + "\n"), 1)
        for guarantee in ("default for existing users", "Speed Leveling", "without XP-based filtering",
                          "never silently change the selected mode", "Unknown data stays unknown",
                          "Avoid two planners running simultaneously", "Preserve existing saved data",
                          "without executing save files", "duplicate or uncertain ownership"):
            self.assertIn(guarantee, contract)
        for key, state in validate(TABLE).items():
            if key.startswith("EX"):
                self.assertEqual(state, "PLANNED")

    def test_docs(self):
        for folder in ("decisions", "phases"):
            form = Path("docs", folder, "TEMPLATE.md").read_text().lower()
            for field in ("ids", "evidence", "unknown", "next action"):
                self.assertIn(field, form)
        for file in Path("docs").rglob("*.md"):
            content = file.read_text()
            self.assertFalse(re.search(r"[ \t]+$", content, re.M), file)
            for link in re.findall(r"\]\(([^)]+\.md)\)", content):
                self.assertTrue((file.parent / link).is_file(), link)
