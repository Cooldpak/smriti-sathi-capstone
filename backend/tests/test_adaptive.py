import unittest
from backend.app.adaptive import next_level, performance_score

class AdaptiveEngineTests(unittest.TestCase):
    def test_score_matches_synopsis_weights(self):
        self.assertAlmostEqual(performance_score(1, 0, 0), 1)
        self.assertAlmostEqual(performance_score(0, 1, 1), 0)

    def test_two_consecutive_high_sessions_raise_level(self):
        self.assertEqual(next_level(.9, .85, 4), 5)
        self.assertEqual(next_level(.9, .7, 4), 4)

    def test_low_score_reduces_but_respects_minimum(self):
        self.assertEqual(next_level(.4, .9, 4), 3)
        self.assertEqual(next_level(.4, .1, 1), 1)

    def test_high_end_respects_maximum(self):
        self.assertEqual(next_level(.9, .9, 10), 10)

    def test_rejects_invalid_ranges(self):
        with self.assertRaises(ValueError): performance_score(1.1, 0, 0)
        with self.assertRaises(ValueError): next_level(.5, None, 11)

if __name__ == "__main__": unittest.main()
