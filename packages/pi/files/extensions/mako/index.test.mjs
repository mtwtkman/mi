import assert from "node:assert/strict";
import { test } from "node:test";
import mako from "./index.ts";

function setup(mode = "tui") {
	const handlers = new Map();
	const alerts = [];
	mako({ on: (name, handler) => handlers.set(name, handler) }, (kind) => alerts.push(kind));
	return {
		alerts,
		emit: (name, event = {}) => handlers.get(name)(event, { mode }),
		end: (stopReason) => handlers.get("agent_end")({ messages: [{ role: "assistant", stopReason }] }),
	};
}

test("alerts once after the whole run settles, not after intermediate runs", () => {
	const { emit, end, alerts } = setup();
	emit("agent_start");
	end("error");
	emit("agent_start");
	end("stop");
	assert.deepEqual(alerts, []);
	emit("agent_settled", { aborted: false });
	emit("agent_settled", { aborted: false });
	assert.deepEqual(alerts, ["completed"]);
});

test("failures, truncation, and interruptions stay silent", () => {
	const { emit, end, alerts } = setup();
	for (const reason of ["error", "length", "aborted", "toolUse"]) {
		emit("agent_start");
		end(reason);
		emit("agent_settled", { aborted: false });
	}
	emit("agent_start");
	end("stop");
	emit("agent_settled", { aborted: true });
	assert.deepEqual(alerts, []);
});

test("blocking UI prompts alert; non-TUI modes stay silent", () => {
	const tui = setup();
	tui.emit("ui_prompt_start");
	assert.deepEqual(tui.alerts, ["action-required"]);
	for (const mode of ["rpc", "print", "json"]) {
		const { emit, end, alerts } = setup(mode);
		emit("ui_prompt_start");
		end("stop");
		emit("agent_settled", { aborted: false });
		assert.deepEqual(alerts, []);
	}
});
