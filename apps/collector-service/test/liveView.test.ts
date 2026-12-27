import { afterEach, beforeEach, expect, it, vi } from "vitest";

import { createLiveView } from "../src/components/liveView.ts";
import type { RecordedEvent } from "../src/lib/types.ts";

const { players } = vi.hoisted(() => ({
  players: [] as { props: Record<string, unknown> }[],
}));

vi.mock("rrweb-player/dist/style.css", () => ({}));
vi.mock("rrweb-player", () => ({
  default: class {
    constructor(options: { props: Record<string, unknown> }) {
      players.push(options);
    }
    addEventListener() {}
    getReplayer() {
      return { startLive() {} };
    }
    $destroy() {}
  },
}));

beforeEach(() => {
  players.length = 0;
  vi.stubGlobal("window", { location: { origin: "http://localhost:4100" } });
});

afterEach(() => vi.unstubAllGlobals());

it("never takes the keyboard from the page it is in", async () => {
  const element = { replaceChildren() {} } as unknown as HTMLElement;
  const view = createLiveView(element, { width: 400, height: 800 });
  const snapshot: RecordedEvent = { type: 2, timestamp: 0, data: {} };
  view.take({ events: [snapshot], closed: false, lead: 0 });

  await vi.waitFor(() => expect(players).toHaveLength(1));
  expect(players[0]!.props).toMatchObject({
    liveMode: true,
    triggerFocus: false,
  });
  view.destroy();
});
