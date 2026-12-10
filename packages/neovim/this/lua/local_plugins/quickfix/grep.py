"""Stream ripgrep JSON into fzf records; keep the path separate from display."""
import base64
import json
import os
import signal
import subprocess
import sys
import tempfile


def raw(value):
    if "text" in value:
        return os.fsencode(value["text"])
    return base64.b64decode(value["bytes"])


def display(value):
    return os.fsdecode(value).encode("utf-8", "backslashreplace").decode().replace(
        "\t", "\\t"
    ).replace("\n", "\\n").replace("\r", "\\r").replace("\x1b", "\\x1b")


class Cancelled(Exception):
    pass


def stop(proc):
    if proc.poll() is None:
        proc.terminate()
        try:
            proc.wait(timeout=0.3)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()


def search(query):
    if not query:
        return 0
    proc = None
    signals = (signal.SIGTERM, signal.SIGHUP, signal.SIGINT)
    cancelled = False

    def request_cancel(signum, frame):
        nonlocal cancelled
        cancelled = True
        if proc is not None:
            raise Cancelled()

    previous = {sig: signal.signal(sig, request_cancel) for sig in signals}
    try:
        with tempfile.TemporaryFile() as errors:
            proc = subprocess.Popen(
                ["rg", "--no-config", "--json", "--smart-case", "--", query, "."],
                stdout=subprocess.PIPE, stderr=errors,
            )
            if cancelled:
                raise Cancelled()
            for line in proc.stdout:
                event = json.loads(line)
                if event["type"] != "match":
                    continue
                data = event["data"]
                path = raw(data["path"])
                text = raw(data["lines"]).rstrip(b"\r\n")
                row = data["line_number"]
                col = data["submatches"][0]["start"] + 1 if data["submatches"] else 1
                print(
                    path.hex(), row, col,
                    f"{display(path)}:{row}:{col}:{display(text)}",
                    sep="\t", flush=True,
                )
            code = proc.wait()
            if code not in (0, 1):
                errors.seek(0)
                diagnostic = errors.read(4096).decode("utf-8", "replace").strip()
                # An invalid regex is a visible, non-file record, not a silent empty result.
                print("ERROR\t0\t0\t" + display(os.fsencode(diagnostic or f"rg exited with status {code}")), flush=True)
            return 0
    except (Cancelled, BrokenPipeError):
        return 0
    except (OSError, ValueError) as exc:
        try:
            print("ERROR\t0\t0\t" + display(os.fsencode(str(exc))), flush=True)
        except BrokenPipeError:
            pass
        return 0
    finally:
        for sig in signals:
            signal.signal(sig, signal.SIG_IGN)
        if proc is not None:
            stop(proc)
            proc.stdout.close()
        for sig, handler in previous.items():
            signal.signal(sig, handler)


def preview(path, row):
    if path == "ERROR":
        return
    with open(bytes.fromhex(path), "rb") as file:
        for i, line in enumerate(file, 1):
            if i == int(row):
                sys.stdout.buffer.write(b"\x1b[4m" + line.rstrip(b"\n") + b"\x1b[0m\n")
            else:
                sys.stdout.buffer.write(line)


if __name__ == "__main__":
    if sys.argv[1] == "preview":
        preview(sys.argv[2], sys.argv[3])
    else:
        sys.exit(search(sys.argv[2]))
