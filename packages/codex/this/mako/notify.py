"""Codex CLI desktop alerts. Never forward session content."""
import json
import subprocess
import sys
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor


def classify(event):
    if event.get("agent_id"):
        return None
    name = event.get("hook_event_name")
    if name == "Stop" and event.get("last_assistant_message"):
        return "completed"
    if name == "PermissionRequest" or (
        name == "PreToolUse" and event.get("tool_name") in
        {"request_user_input", "request_user_input_async", "functions.request_user_input_async"}
    ):
        return "action-required"
    return None


def run(args):
    try:
        subprocess.run(args, timeout=2, stdin=subprocess.DEVNULL,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except (OSError, subprocess.TimeoutExpired):
        pass


def notify(kind):
    action = kind == "action-required"
    sound = Path(__file__).resolve().parent / "sounds" / (kind + ".wav")
    with ThreadPoolExecutor(2) as pool:
        pool.submit(run, ["notify-send", "--app-name=Codex", "--category=codex." + kind,
                          "--urgency=" + ("normal" if action else "low"),
                          "--expire-time=2000", "--hint=boolean:suppress-sound:true",
                          "--icon=dialog-information", "--", "Codex",
                          "Codex is waiting for your answer or approval." if action
                          else "Codex has finished responding."])
        pool.submit(run, ["canberra-gtk-play", "-f", str(sound)])


def main():
    try:
        event = json.load(sys.stdin)
        kind = classify(event)
        if not kind:
            return
        with open(event["transcript_path"], encoding="utf8") as transcript:
            meta = json.loads(transcript.readline())["payload"]
        if meta.get("source") == "cli" or meta.get("originator") == "codex-tui":
            notify(kind)
    except (OSError, ValueError, TypeError, KeyError, AttributeError):
        pass


if __name__ == "__main__":
    main()
