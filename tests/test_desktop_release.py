"""Offline regression tests for the reusable release workflow. Requires PyYAML."""
from hashlib import sha256
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest

import yaml

ROOT = Path(__file__).resolve().parents[1]
WORKFLOW = ROOT / ".github/workflows/rust-desktop-release.yml"


def load(path):
    # BaseLoader preserves the Actions key "on" instead of treating it as True.
    return yaml.load(path.read_text(encoding="utf-8"), Loader=yaml.BaseLoader)


WORK = load(WORKFLOW)
JOBS = WORK["jobs"]
RELEASE = JOBS["release"]["steps"]


class ReleaseWorkflow(unittest.TestCase):
    def test_template_still_uses_shared_packaging(self):
        inputs = WORK["on"]["workflow_call"]["inputs"]
        caller = load(ROOT / "templates/workflows/release.yml")["jobs"]["release"]
        self.assertEqual(caller["uses"], "cael-apps/.github/.github/workflows/rust-desktop-release.yml@v1")
        self.assertFalse(caller["with"].keys() - inputs.keys())
        required = {k for k, v in inputs.items() if v.get("required") == "true"}
        self.assertLessEqual(required, caller["with"].keys())
        for name in ("windows_static_crt", "use_package_action"):
            self.assertEqual(inputs[name]["type"], "boolean")
            self.assertEqual(inputs[name]["default"], "false")
            self.assertNotEqual(caller["with"].get(name), "true")

    def test_both_paths_verify_before_attesting_and_uploading(self):
        for job in ("build-windows", "build-linux"):
            with self.subTest(job=job):
                build = JOBS[job]
                self.assertEqual(build["permissions"]["contents"], "read")
                self.assertEqual({r["name"] for r in build["strategy"]["matrix"]["include"]},
                                 {"x64", "arm64"})
                steps = build["steps"]
                hook, = [s for s in steps if s.get("uses") == "./.github/actions/package-release"]
                default, = [s for s in steps if s.get("name", "").startswith("Stage default")]
                self.assertEqual(hook["if"], "inputs.use_package_action")
                self.assertEqual(default["if"], "${{ !inputs.use_package_action }}")
                self.assertEqual(set(hook["with"]), {"target", "arch", "tag"})
                self.assertNotIn("continue-on-error", hook)
                check, = [s for s in steps if "checksum" in s.get("name", "") and s["name"].startswith("Verify")]
                self.assertNotIn("if", check)
                self.assertGreater(steps.index(check), max(steps.index(hook), steps.index(default)))
                for action in ("actions/attest-build-provenance@", "actions/upload-artifact@"):
                    first = next(i for i, s in enumerate(steps) if s.get("uses", "").startswith(action))
                    self.assertLess(steps.index(check), first)

    def test_release_gate(self):
        # Exercise the exact inline validator with both sidecar formats.
        # No checkout of this repository is needed on the caller's runner.
        gate, = [s for s in RELEASE if s.get("name") == "Verify all eight release files and checksums"]
        publish, = [s for s in RELEASE if s.get("uses", "").startswith("softprops/action-gh-release@")]
        self.assertLess(RELEASE.index(gate), RELEASE.index(publish))
        lines = gate["run"].splitlines()
        self.assertEqual((lines[0], lines[-1]), ("python3 - <<'PY'", "PY"))
        program = "\n".join(lines[1:-1])

        with tempfile.TemporaryDirectory() as root:
            dist = Path(root) / "dist"
            dist.mkdir()
            expected = publish["with"]["files"].replace("${{ inputs.binary_name }}", "demo").splitlines()
            self.assertEqual(len(set(expected)), 16)
            for item in expected:
                if item.endswith(".sha256"):
                    continue
                file = Path(root) / item
                file.write_bytes(file.name.encode())
                digest = sha256(file.read_bytes()).hexdigest()
                if file.suffix == ".exe":
                    digest = digest.upper()
                Path(str(file) + ".sha256").write_text(f"{digest}  {file.name}\n", encoding="ascii")

            def verify():
                return subprocess.run([sys.executable, "-I", "-"], input=program, text=True,
                                      cwd=root, capture_output=True, env=dict(os.environ, BIN_NAME="demo"))

            good = verify()
            self.assertEqual(good.returncode, 0, good.stderr)
            item = dist / "demo-linux-arm64.deb"
            sidecar = item.with_suffix(".deb.sha256")
            mutations = [(item, b"corrupt"), (item, b""), (item, None), (sidecar, None),
                         (sidecar, sidecar.read_bytes().replace(b"arm64", b"x64")),
                         (dist / "unverified.exe", b"extra")]
            for file, replacement in mutations:
                with self.subTest(file=file.name, change=replacement):
                    original = file.read_bytes() if file.exists() else None
                    if replacement is None:
                        file.unlink()
                    else:
                        file.write_bytes(replacement)
                    result = verify()
                    self.assertNotEqual(result.returncode, 0)
                    if original is None:
                        file.unlink()
                    else:
                        file.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
