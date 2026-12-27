"""Synthetic edges among IDs verified in all three Phase 05 catalogs."""
import unittest

from tools.cycles import invalid_cycles


class Cycles(unittest.TestCase):
    def test_components_exclude_blocked_descendants(self):
        groups = {555: ((7321,),), 7321: ((555,),), 90: ((27, 555),),
                  27: ((28,),), 28: ((27,),), 5: ((5,),)}
        expected = ((5,), (27, 28), (555, 7321))
        self.assertEqual(invalid_cycles(groups), expected)
        self.assertEqual(invalid_cycles(dict(reversed(groups.items()))), expected)

    def test_indirect_exit_and_missing_knowledge(self):
        groups = {27: ((28, 90),), 28: ((27,),), 90: ((555,), (7321, 163)), 163: ()}
        self.assertEqual(invalid_cycles(groups), ())
        # The exit through 90 now needs 27 too. Neither 555 nor 163 can resolve it.
        groups[90] += ((27,),)
        self.assertEqual(invalid_cycles(groups), ((27, 28, 90),))

    def test_satisfied_clause_cannot_join_separate_cycles(self):
        groups = {27: ((28,), (90, 163)), 28: ((27,),),
                  90: ((555,), (27, 163)), 555: ((90,),), 163: ()}
        self.assertEqual(invalid_cycles(groups), ((27, 28), (90, 555)))

    def test_invalid_inputs(self):
        for groups in ({27: ((),)}, {27: ((True,),)}, {-1: ()}):
            with self.assertRaises(ValueError):
                invalid_cycles(groups)

    def test_deep_chain_and_cycle(self):
        # Abstract vertex numbers for stack safety, not a catalog fixture.
        n = 5000
        groups = {i: ((i + 1,),) for i in range(1, n)}
        self.assertEqual(invalid_cycles(groups), ())
        groups[n] = ((1,),)
        self.assertEqual(invalid_cycles(groups), (tuple(range(1, n + 1)),))
