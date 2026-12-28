import unittest
from unittest.mock import patch
import control


class ProfileTests(unittest.TestCase):
    def test_keyboard_priority(self):
        devices = [{"name": "virtual", "active_layout_index": 0},
                   {"name": "at-translated-set-2-keyboard", "active_layout_index": 1}]
        self.assertEqual(control.current(devices), 1)

    @patch("control.keyboards", return_value=[{"name": "kbd", "active_layout_index": 1}])
    @patch("control.active", return_value=False)
    @patch("control.select")
    @patch("control.apply", side_effect=[RuntimeError(), None])
    def test_restore_on_failure(self, apply, select, active, keyboards):
        with self.assertRaises(RuntimeError):
            control.run("mode")
        self.assertEqual([c.args for c in apply.call_args_list], [(True,), (False,)])
        select.assert_called_once_with(1)

    @patch("control.keyboards", return_value=[{"name": "kbd", "active_layout_index": 1}])
    @patch("control.ctl")
    def test_switch(self, ctl, keyboards):
        control.select(0)
        ctl.assert_called_once_with("switchxkblayout", "--", "kbd", "0")

    @patch("control.keyboards", return_value=[{"name": "kbd", "active_layout_index": 1}])
    @patch("control.active", return_value=True)
    @patch("control.apply")
    @patch("control.ctl")
    @patch("builtins.print")
    def test_reselect(self, output, ctl, apply, active, keyboards):
        control.run("mac")
        control.run("es")
        apply.assert_not_called()
        ctl.assert_not_called()
        output.assert_called_with("mac-es")

    @patch("control.keyboards", return_value=[{"name": "kbd", "active_layout_index": 1}])
    @patch("control.active", return_value=False)
    @patch("control.apply")
    @patch("control.select")
    @patch("builtins.print")
    def test_select(self, output, select, apply, active, keyboards):
        control.run("mac")
        apply.assert_called_once_with(True)
        select.assert_called_once_with(1)
        control.run("en")
        select.assert_called_with(0)


class FootTests(unittest.TestCase):
    def test_selection_follows_mode_only_when_opted_in(self):
        from pathlib import Path
        from tempfile import TemporaryDirectory

        with TemporaryDirectory() as directory, patch.object(control, "STATE", Path(directory) / "macmode"):
            profile = Path(directory) / "macmode-foot.ini"
            control.update_foot(True)
            self.assertFalse(profile.exists())
            profile.touch()
            control.update_foot(True)
            self.assertIn("selection-target=both", profile.read_text())
            control.update_foot(False)
            self.assertNotIn("selection-target", profile.read_text())
