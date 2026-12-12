"""Use disposable homes and a synthetic mount namespace, even when run as root."""

import contextlib
import importlib.util
import io
import os
from pathlib import Path
import sys
import tempfile
import unittest
from unittest.mock import patch


script = Path(__file__).resolve().parents[1] / "scripts/audit-persistence.py"
if len(sys.argv) > 1 and not sys.argv[1].startswith("-"):
    script = Path(sys.argv.pop(1))
spec = importlib.util.spec_from_file_location("audit", script)
audit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(audit)


class AuditTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.home = Path(temp.name).resolve()
        self.table = b"1 0 0:1 / / rw - tmpfs none rw\n"

    def file(self, name):
        path = self.home / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(b"SECRET")
        return path

    def scan(self, *args, status=0):
        out, err = io.StringIO(), io.StringIO()
        env = {"HOME": str(self.home), "XDG_CACHE_HOME": str(self.home / "custom")}
        with (
            patch.dict(os.environ, env, clear=True),
            patch.object(audit, "open", return_value=io.BytesIO(self.table), create=True),
            contextlib.redirect_stdout(out),
            contextlib.redirect_stderr(err),
        ):
            self.assertEqual(audit.main(args), status)
        self.assertNotIn("SECRET", out.getvalue() + err.getvalue())
        self.assertNotIn("private", out.getvalue() + err.getvalue())
        return out.getvalue(), err.getvalue()

    def test_grouping_and_pruning(self):
        self.file("private")
        self.file(".config/private")
        self.file(".config/app/private")
        self.file(".config/app/private-folder/private")
        self.file(".local/state/app/private")
        target = self.file(".local/share/app/private")
        (self.home / "link").symlink_to(target)
        (self.home / "loop").symlink_to(self.home)
        os.mkfifo(self.home / "pipe")
        bound = self.file(".config/app/my bind/private").parent
        for path in (bound, self.file(".config/app/bound-file")):
            escaped = os.fsencode(path).replace(b" ", rb"\040")
            self.table += b"2 1 0:1 /source " + escaped + b" rw - tmpfs none rw\n"
        out, err = self.scan()
        self.assertEqual(err, "")
        self.assertEqual(out.splitlines()[1:], [
            "1\t6\t'.'", "1\t6\t'.config'", "2\t12\t'.config/app'",
            "1\t6\t'.local/share/app'", "1\t6\t'.local/state/app'",
        ])

    def test_cache(self):
        for name in (".cache/app", "custom/app", ".config/app/Cache"):
            self.file(name + "/private")
        self.assertEqual(self.scan()[0].splitlines(), ["files\tbytes\tgroup"])
        self.assertEqual(self.scan("--include-cache")[0].count("1\t6\t"), 3)

    def test_unreadable(self):
        denied = self.file(".config/app/private-dir/private").parent
        self.file("private")
        scandir = os.scandir

        def guarded(path):
            if path == denied:
                raise PermissionError(str(path))
            return scandir(path)

        with patch.object(os, "scandir", guarded):
            out, err = self.scan(status=1)
        self.assertIn("1\t6\t'.'", out)
        self.assertIn("1 unreadable", err)


if __name__ == "__main__":
    unittest.main()
