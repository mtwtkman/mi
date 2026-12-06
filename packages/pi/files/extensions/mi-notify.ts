import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { realpathSync } from "node:fs";

export default function (pi: ExtensionAPI) {
  const base = dirname(realpathSync(fileURLToPath(import.meta.url)));
  async function notify(kind: "completed" | "action-required", body: string) {
    if (process.platform !== "linux") return;
    const title = kind === "completed" ? "Pi: completed" : "Pi: input required";
    await Promise.allSettled([
      pi.exec("notify-send", ["--app-name=Pi", "--category=pi." + kind,
        "--hint=boolean:suppress-sound:true", title, body]),
      pi.exec("paplay", [join(base, "mi-notify-sounds", kind + ".wav")]),
    ]);
  }
  pi.on("agent_end", async (_event, ctx) => {
    if (ctx.hasUI) await notify("completed", "Agent turn finished");
  });
  // Extensions may emit this event when an explicit user decision is needed.
  pi.events.on("mi:action-required", async () => {
    await notify("action-required", "Waiting for your input");
  });
}
