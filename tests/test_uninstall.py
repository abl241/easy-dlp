"""Uninstall must only remove easy-dlp's own files, and only via the Trash."""
import tempfile
import unittest
from pathlib import Path

from ytdlp_app.uninstall import plan_uninstall, run_uninstall


class Uninstall(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.home = Path(self.temp.name) / 'home'
        self.root = self.home / 'easy-dlp'
        (self.root / 'ytdlp_app').mkdir(parents=True)
        (self.root / 'run.sh').write_text('#!/bin/bash\n')
        (self.root / '.venv').mkdir()
        (self.root / '.tools').mkdir()
        self.data = self.home / 'Library' / 'Application Support' / 'easy-dlp'
        self.data.mkdir(parents=True)
        self.music = self.home / 'Music' / 'song.mp3'
        self.music.parent.mkdir()
        self.music.write_text('audio')

    def tearDown(self):
        self.temp.cleanup()

    def plan(self, include_data=True, root=None):
        return plan_uninstall(include_data=include_data, project_root=root or self.root,
                              home=self.home, data_dirs=[self.data, self.home / 'missing'])

    def installed_app(self, target):
        res = self.home / 'Applications' / 'easy-dlp.app' / 'Contents' / 'Resources'
        res.mkdir(parents=True)
        (res / 'project_root').write_text(f'{target}\n')
        return res.parents[1]

    def test_installed_copy_removes_program_app_and_data(self):
        app = self.installed_app(self.root)
        plan = self.plan()
        self.assertEqual([i.path for i in plan.items], [self.root, app, self.data])
        self.assertFalse(plan.dev_checkout)

    def test_data_kept_unless_requested(self):
        self.assertNotIn(self.data, [i.path for i in self.plan(include_data=False).items])

    def test_app_for_another_install_is_left_alone(self):
        self.installed_app(self.home / 'other-easy-dlp')
        self.assertEqual([i.path for i in self.plan(include_data=False).items], [self.root])

    def test_dev_checkout_keeps_source(self):
        (self.root / '.git').mkdir()
        plan = self.plan(include_data=False)
        self.assertTrue(plan.dev_checkout)
        self.assertEqual([i.path for i in plan.items], [self.root / '.venv', self.root / '.tools'])

    def test_unrecognized_or_protected_roots_are_never_removed(self):
        for root in (self.home / 'random-folder', self.home):
            root.mkdir(exist_ok=True)
            if root == self.home:
                (root / 'run.sh').write_text('')
                (root / 'ytdlp_app').mkdir(exist_ok=True)
            with self.subTest(root=root):
                paths = [i.path for i in self.plan(include_data=False, root=root).items]
                self.assertNotIn(root, paths)

    def test_run_moves_items_and_reports_failures(self):
        moved = []

        def trash(path):
            if path == self.data:
                raise OSError('in use')
            moved.append(path)

        failures = run_uninstall(self.plan(), trash)
        self.assertEqual(moved, [self.root])
        self.assertEqual([(i.path, e) for i, e in failures], [(self.data, 'in use')])
        self.assertTrue(self.music.exists())


if __name__ == '__main__':
    unittest.main()
