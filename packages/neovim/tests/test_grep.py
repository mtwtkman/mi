import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import time
import unittest

HELPER = Path(__file__).resolve().parents[1] / "this/lua/local_plugins/quickfix/grep.py"


class GrepTests(unittest.TestCase):
    @unittest.skipUnless(shutil.which("rg"), "ripgrep required")
    def test_results_and_errors(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "a:12:34.txt").write_text("hello\n", encoding="utf-8")
            def search(query):
                return subprocess.check_output(
                    [sys.executable, str(HELPER), "search", query], cwd=tmp, text=True
                )
            result = search("hello").split("\t")
            self.assertTrue(bytes.fromhex(result[0]).endswith(b"a:12:34.txt"))
            self.assertEqual(result[1:3], ["1", "1"])
            self.assertEqual(search("not-present"), "")
            self.assertTrue(search("[").startswith("ERROR\t0\t0\t"))

    def test_cancel_reaps_child(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            fake = root / "rg"
            fake.write_text(
                "#!" + sys.executable + "\n"
                "import os, signal, time\n"
                "signal.signal(signal.SIGTERM, signal.SIG_IGN)\n"
                "with open('pid', 'w') as f: f.write(str(os.getpid()))\n"
                "while True: time.sleep(1)\n"
            )
            fake.chmod(0o700)
            env = dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"])
            proc = subprocess.Popen(
                [sys.executable, str(HELPER), "search", "x"], cwd=tmp, env=env,
                stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            )
            pid = None
            try:
                deadline = time.monotonic() + 5
                while time.monotonic() < deadline:
                    if (root / "pid").exists():
                        value = (root / "pid").read_text()
                        if value:
                            pid = int(value)
                            break
                    time.sleep(0.02)
                self.assertIsNotNone(pid)
                proc.send_signal(signal.SIGTERM)
                proc.communicate(timeout=5)
                self.assertEqual(proc.returncode, 0)
                with self.assertRaises(ProcessLookupError):
                    os.kill(pid, 0)
                pid = None
            finally:
                if proc.poll() is None:
                    proc.kill()
                    proc.communicate()
                if pid is not None:
                    try:
                        os.kill(pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass


if __name__ == "__main__":
    unittest.main()
