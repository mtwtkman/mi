import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { execFile } from "node:child_process";
import { join } from "node:path";
import { homedir } from "node:os";
import { promisify } from "node:util";

type Alert = "completed" | "action-required";
const execute = promisify(execFile);

export function desktopNotify(kind: Alert) {
	const action = kind === "action-required";
	const config = process.env.XDG_CONFIG_HOME || join(homedir(), ".config");
	const sound = join(config, "opencode", "plugins", "mako", "sounds", `${kind}.wav`);
	const options = { timeout: 2000 };
	return Promise.allSettled([
		execute("notify-send", [
			"--app-name=Pi", `--category=pi.${kind}`, `--urgency=${action ? "normal" : "low"}`,
			"--expire-time=2000", "--hint=boolean:suppress-sound:true", "--icon=dialog-information",
			"--", "Pi", action ? "Pi is waiting for your answer or approval." : "Pi has finished responding.",
		], options),
		execute("canberra-gtk-play", ["-f", sound], options),
	]);
}

export default function mako(pi: ExtensionAPI, notify: (kind: Alert) => unknown = desktopNotify) {
	let finished = false;

	pi.on("agent_start", () => { finished = false; });
	pi.on("agent_end", (event) => {
		const last = event.messages.at(-1);
		finished = last?.role === "assistant" && last.stopReason === "stop";
	});
	pi.on("agent_settled", (event, ctx) => {
		const shouldNotify = finished && !event.aborted && ctx.mode === "tui";
		finished = false;
		if (shouldNotify) void notify("completed");
	});
	pi.on("ui_prompt_start", (_event, ctx) => {
		if (ctx.mode === "tui") void notify("action-required");
	});
}
