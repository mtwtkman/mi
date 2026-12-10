"""Stream ripgrep JSON into fzf records; keep the path separate from display."""
import base64
import json
import os
import subprocess
import sys


def raw(value):
    if "text" in value:
        return os.fsencode(value["text"])
    return base64.b64decode(value["bytes"])


def display(value):
    return os.fsdecode(value).encode("utf-8", "backslashreplace").decode().replace(
        "\t", "\\t"
    ).replace("\n", "\\n").replace("\r", "\\r").replace("\x1b", "\\x1b")


def search(query):
    if not query:
        return 0
    with subprocess.Popen(
        ["rg", "--json", "--smart-case", "--", query, "."],
        stdout=subprocess.PIPE,
    ) as proc:
        try:
            for line in proc.stdout:
                event = json.loads(line)
                if event["type"] != "match":
                    continue
                data = event["data"]
                path = raw(data["path"])
                text = raw(data["lines"]).rstrip(b"\r\n")
                row = data["line_number"]
                col = data["submatches"][0]["start"] + 1
                print(
                    path.hex(), row, col,
                    f"{display(path)}:{row}:{col}:{display(text)}",
                    sep="\t", flush=True,
                )
        except BrokenPipeError:
            proc.terminate()
            return 0
        code = proc.wait()
        return 0 if code in (0, 1) else code


def preview(path, row):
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
