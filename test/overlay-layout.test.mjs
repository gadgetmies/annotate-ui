// Where the web overlay's pill and panel go, for the default corner and after
// the user drags the pill (overlayLayout is pure, so no DOM is needed).

import { test } from "node:test";
import assert from "node:assert/strict";
import { overlayLayout } from "../overlay.js";

const viewport = { width: 1200, height: 800 };
const pill = { width: 120, height: 36 };
const base = { pill, viewport, panelWidth: 320 };

test("never moved: pill bottom-right, panel above it with right edges aligned", () => {
  const l = overlayLayout({ ...base, pos: null });
  assert.deepEqual(l.pill, { left: 1200 - 120 - 16, top: 800 - 36 - 16 });
  assert.equal(l.panel.left + 320, l.pill.left + 120);
  assert.equal(l.panel.top, null);
  assert.equal(l.panel.bottom, 36 + 16 + 8); // just above the pill
  assert.equal(l.panel.maxHeight, 800 * 0.6);
});

test("dragged to the top-left: panel opens below, left edges aligned, bounded by the room below", () => {
  const l = overlayLayout({ ...base, pos: { x: 40, y: 30 } });
  assert.deepEqual(l.pill, { left: 40, top: 30 });
  assert.equal(l.panel.left, 40);
  assert.equal(l.panel.bottom, null);
  assert.equal(l.panel.top, 30 + 36 + 8);
  assert.ok(l.panel.top + l.panel.maxHeight <= 800 - 16);
});

test("the pill is clamped inside the viewport, however far it is dragged", () => {
  const far = overlayLayout({ ...base, pos: { x: 5000, y: -5000 } });
  assert.deepEqual(far.pill, { left: 1200 - 120 - 16, top: 16 });
  const near = overlayLayout({ ...base, pos: { x: -5000, y: 5000 } });
  assert.deepEqual(near.pill, { left: 16, top: 800 - 36 - 16 });
});

test("the panel never leaves the viewport sideways and its height fits the room above", () => {
  // Pill in the left half but close enough to the right that a left-aligned panel would overflow.
  const narrow = { width: 500, height: 800 };
  const l = overlayLayout({ ...base, viewport: narrow, pos: { x: 200, y: 700 } });
  assert.ok(l.panel.left >= 16 && l.panel.left + 320 <= 500 - 16);
  const r = overlayLayout({ ...base, pos: { x: 400, y: 500 } }); // lower half, room above = 500-8-16
  assert.equal(r.panel.maxHeight, Math.min(500 - 8 - 16, 800 * 0.6));
});

test("a stale stored position from a bigger window is pulled back in", () => {
  const l = overlayLayout({ ...base, viewport: { width: 400, height: 300 }, pos: { x: 1000, y: 700 } });
  assert.deepEqual(l.pill, { left: 400 - 120 - 16, top: 300 - 36 - 16 });
});
