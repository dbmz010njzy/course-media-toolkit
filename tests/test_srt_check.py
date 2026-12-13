import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "scripts"))

from srt_check import check, parse

GOOD = """1
00:00:01,000 --> 00:00:03,500
Hello and welcome.

2
00:00:04,000 --> 00:00:06,000
Second line here.
"""

BAD = """1
00:00:01,000 --> 00:00:09,000
This entry runs far too long and the line itself is also much too long.

3
00:00:08,000 --> 00:00:08,200
Overlap.
"""


class ParseTests(unittest.TestCase):
    def test_good_file(self):
        entries, errors = parse(GOOD)
        self.assertEqual(errors, [])
        self.assertEqual(len(entries), 2)
        self.assertEqual(check(entries), [])

    def test_bad_file_reports_problems(self):
        entries, errors = parse(BAD)
        problems = errors + check(entries)
        text = "\n".join(problems)
        self.assertIn("duration", text)
        self.assertIn("overlaps", text)
        self.assertIn("expected index 2", text)

    def test_malformed_timestamp(self):
        entries, errors = parse("1\nnot a timestamp\nText.\n")
        self.assertEqual(entries, [])
        self.assertEqual(len(errors), 1)


if __name__ == "__main__":
    unittest.main()
