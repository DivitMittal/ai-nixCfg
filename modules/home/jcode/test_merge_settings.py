"""Regression tests for declarative Jcode activation (no real credentials)."""

import importlib.util
import tempfile
import unittest
from pathlib import Path

import tomlkit

spec = importlib.util.spec_from_file_location(
    "merge_settings", Path(__file__).with_name("merge-settings.py")
)
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class ActivationTests(unittest.TestCase):
    def setUp(self):
        self.directory = tempfile.TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        self.root = Path(self.directory.name)
        self.overlay = self.root / "overlay.toml"
        self.target = self.root / "config.toml"
        self.overlay.write_text(
            '[providers.cliproxy]\nbase_url = "http://t3:8317/v1"\n'
            'model_catalog = true\n'
        )
        self.target.write_text(
            '[display]\ntheme = "user-choice"\n'
            '[providers.lappkart]\ndefault_model = "old"\n'
            '[providers.proxion]\nbase_url = "https://old"\n'
            '[providers.cliproxy]\ndefault_model = "old"\n'
            'models = [{id = "pinned"}]\nbase_url = "http://localhost"\n'
        )

    def test_authoritative_removes_stale_profiles_and_defaults(self):
        secret = self.root / "provider-cliproxy.env"
        secret.write_text("SYNTHETIC_KEY=untouched\n")
        secret.chmod(0o600)
        module.apply(self.overlay, self.target, manage_providers=True)
        result = tomlkit.parse(self.target.read_text())
        self.assertEqual(list(result["providers"]), ["cliproxy"])
        self.assertEqual(
            set(result["providers"]["cliproxy"]), {"base_url", "model_catalog"}
        )
        self.assertEqual(result["display"]["theme"], "user-choice")
        self.assertEqual(secret.read_text(), "SYNTHETIC_KEY=untouched\n")
        self.assertEqual(secret.stat().st_mode & 0o777, 0o600)
        original = self.target.read_bytes()
        stamp = self.target.stat().st_mtime_ns
        module.apply(self.overlay, self.target, manage_providers=True)
        self.assertEqual(self.target.read_bytes(), original)
        self.assertEqual(self.target.stat().st_mtime_ns, stamp)

    def test_opt_out_preserves_runtime_profiles(self):
        module.apply(self.overlay, self.target)
        self.assertIn("lappkart", tomlkit.parse(self.target.read_text())["providers"])

    def test_empty_declaration_removes_all_profiles(self):
        self.overlay.write_text("")
        module.apply(self.overlay, self.target, manage_providers=True)
        self.assertEqual(dict(tomlkit.parse(self.target.read_text())["providers"]), {})
        first = self.target.read_bytes()
        module.apply(self.overlay, self.target, manage_providers=True)
        self.assertEqual(self.target.read_bytes(), first)

    def test_authoritative_after_array_of_tables_does_not_stack_blank_lines(self):
        self.target.write_text(
            '[[launch_hotkeys.entries]]\nchord = "cmd+;"\n\n'
            '[providers.cliproxy]\nbase_url = "http://t3:8317/v1"\n'
            'model_catalog = true\n'
        )
        original = self.target.read_bytes()
        stamp = self.target.stat().st_mtime_ns
        for _ in range(3):
            module.apply(self.overlay, self.target, manage_providers=True)
        self.assertEqual(self.target.read_bytes(), original)
        self.assertEqual(self.target.stat().st_mtime_ns, stamp)
        self.assertNotIn("\n\n\n", self.target.read_text())

    def test_invalid_overlay_does_not_modify_target(self):
        before = self.target.read_bytes()
        self.overlay.write_text("[broken")
        with self.assertRaises(tomlkit.exceptions.TOMLKitError):
            module.apply(self.overlay, self.target, manage_providers=True)
        self.assertEqual(self.target.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
