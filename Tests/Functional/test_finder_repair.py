#!/usr/bin/env python3
"""Exercise the shipped shell flow with fake system services, never registration.

Run: python3 -m unittest discover -s Tests/Functional -p test_finder_repair.py
Only a temporary copy of the script has system-tool paths substituted.
"""
from pathlib import Path
import os
import plistlib
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]


class FinderRepairTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="finder repair '")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name).resolve()
        self.apps = self.root / "Applications"
        self.app = self.apps / "SuperRClick.app"
        self.ext = self.app / "Contents/PlugIns/SuperRClickFinderSync.appex"
        self.script = self.app / "Contents/Resources/RepairFinderExtension.command"
        self.script.parent.mkdir(parents=True)
        (self.ext / "Contents").mkdir(parents=True)
        self.log = self.root / "calls"
        for bundle, info in [
            (self.app, {"CFBundleIdentifier": "com.haoqiqin.SuperRClick"}),
            (self.ext, {"CFBundleIdentifier": "com.haoqiqin.SuperRClick.FinderSync",
                        "NSExtension": {"NSExtensionPointIdentifier": "com.apple.FinderSync"}}),
        ]:
            (bundle / "Contents/Info.plist").write_bytes(plistlib.dumps(info))
        source = (ROOT / "App/Resources/RepairFinderExtension.command").read_text()
        # Allow only the fixture installation path. No real app is accepted.
        source = source.replace('/Applications|"$HOME/Applications"', '"$TEST_APPLICATIONS"')
        fake = self.root / "fake-service"
        fake.write_text('''#!/bin/bash
set -eu
printf '%s\\n' "$*" >> "$TEST_LOG"
case "$1" in
  --verify) exit "${TEST_SIGNATURE_EXIT:-0}" ;;
  -d) printf '%s' "${TEST_SANDBOX:-true}" ;;
  -extract) cat ;;
  -m)
    if [[ "${TEST_LISTING:-valid}" == valid ]]; then
      printf '%s\\n' "$TEST_EXTENSION"
    elif [[ "$TEST_LISTING" == other ]]; then
      echo '/Applications/Other.app/Contents/PlugIns/SuperRClickFinderSync.appex'
    else
      echo 'match: unauthorized discovery flag' >&2
    fi ;;
esac
''')
        fake.chmod(0o755)
        # Quote the substituted absolute path, including spaces/apostrophes.
        import shlex
        quoted = shlex.quote(str(fake))
        for tool in ["/usr/bin/codesign", "/usr/bin/plutil", "/usr/bin/pluginkit", "/usr/bin/open", "/bin/sleep"]:
            source = source.replace(tool, quoted)
        source = source.replace('"$LSREGISTER" -f', quoted + ' -f')
        self.script.write_text(source)

    def run_script(self, **options):
        env = dict(os.environ, TEST_APPLICATIONS=str(self.apps), TEST_LOG=str(self.log),
                   TEST_EXTENSION=str(self.ext), **options)
        result = subprocess.run(["/bin/bash", str(self.script)], env=env, capture_output=True, text=True)
        calls = self.log.read_text() if self.log.exists() else ""
        self.assertNotIn("-e use", calls)
        self.assertNotIn("killall", calls)
        return result, calls

    def test_success_checks_installed_path_before_opening_settings(self):
        result, calls = self.run_script()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Registration confirmed", result.stdout)
        self.assertIn("-a " + str(self.ext), calls)
        self.assertIn("x-apple.systempreferences:", calls)
        self.assertLess(calls.index("-m "), calls.index("x-apple.systempreferences:"))

    def test_zero_exit_without_registration_is_failure(self):
        result, calls = self.run_script(TEST_LISTING="empty")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("x-apple.systempreferences:", calls)

    def test_another_copy_is_not_success(self):
        result, _ = self.run_script(TEST_LISTING="other")
        self.assertNotEqual(result.returncode, 0)

    def test_missing_sandbox_stops_before_registration(self):
        result, calls = self.run_script(TEST_SANDBOX="false")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("-a ", calls)

    def test_invalid_signature_stops_before_registration(self):
        result, calls = self.run_script(TEST_SIGNATURE_EXIT="1")
        self.assertNotEqual(result.returncode, 0)
        self.assertNotIn("-a ", calls)

    def test_missing_extension_stops_before_system_services(self):
        import shutil
        shutil.rmtree(self.ext)
        result, calls = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, "")

    def test_wrong_identifier_stops_before_system_services(self):
        (self.ext / "Contents/Info.plist").write_bytes(plistlib.dumps({"CFBundleIdentifier": "other"}))
        result, calls = self.run_script()
        self.assertNotEqual(result.returncode, 0)
        self.assertEqual(calls, "")


if __name__ == "__main__":
    unittest.main()
