import unittest
from labels import format_record


class LabelTests(unittest.TestCase):
    def test_chord_only(self):
        tail = '→ SUPER ALT\texec\techo ALT <img src="x">\n'
        row = format_record("SUPER ALT + K    " + tail)
        self.assertEqual(row, "⌘ Super ⌥ Alt + K " + tail)

    def test_unrelated(self):
        for line in ["ALTGR + K → SUPER", "PREFIX → CTRL + SPACE", "ALT\texec\t→"]:
            self.assertEqual(format_record(line), line)
