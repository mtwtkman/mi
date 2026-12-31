import json
import sys

stream = sys.stdin.buffer
while line := stream.readline():
    size = int(line.split(b":")[1])
    while stream.readline().strip():
        pass
    request = json.loads(stream.read(size))
    if "id" not in request:
        continue
    result = None
    if request["method"] == "initialize":
        result = {"capabilities": {"completionProvider": {}}}
    elif request["method"] == "textDocument/completion":
        labels = ["testA", "testB", "testC"] + ["teOtherst" + c for c in "DEFGHIJ"]
        result = [{"label": label} for label in labels]
    body = json.dumps({"jsonrpc": "2.0", "id": request["id"], "result": result})
    print(f"Content-Length: {len(body)}\r\n\r\n{body}", end="", flush=True)
