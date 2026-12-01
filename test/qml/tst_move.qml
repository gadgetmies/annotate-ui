// Headless (offscreen) tests for moving the QML overlay: dragging the pill or
// the panel header moves pill and panel together, a drag is not a click, the
// panel opens on whichever side of the pill has room, and nothing leaves the
// window. Run with `npm run test:qml`.
import QtQuick
import QtQuick.Controls
import QtTest
import "../../qml"

TestCase {
    id: tc
    name: "MoveOverlay"
    width: 600
    height: 500
    visible: true
    when: windowShown

    AnnotateOverlay {
        id: overlay
        width: 600
        height: 500
    }

    function pill() { return findChild(overlay, "annotatePill"); }
    function panel() { return findChild(overlay, "annotatePanel"); }
    function header() { return findChild(overlay, "annotatePanelHeader"); }
    function pos(item) { return item.mapToItem(overlay, 0, 0); }

    function init() {
        overlay.resetPosition();
        overlay.minimized = false;
        overlay.annotating = true;   // panel shown; a click on the pill would end it
        overlay._changelog = [];
        waitForRendering(overlay);
    }

    // Drag `item` from (fx, fy) by (dx, dy) in small steps, as a hand would.
    // The moves are in window (overlay) coordinates: the item travels with the
    // pointer, so coordinates relative to it would keep running away.
    function drag(item, fx, fy, dx, dy) {
        var o = item.mapToItem(overlay, fx, fy);
        mousePress(item, fx, fy);
        var steps = 6;
        for (var i = 1; i <= steps; ++i)
            mouseMove(overlay, o.x + dx * i / steps, o.y + dy * i / steps);
        mouseRelease(overlay, o.x + dx, o.y + dy);
        waitForRendering(overlay);
    }

    function test_01_default_is_bottom_left_panel_above() {
        var p = pos(pill());
        compare(p.x, 16);
        compare(p.y, overlay.height - pill().height - 16);
        var q = pos(panel());
        verify(q.y + panel().height <= p.y, "panel above the pill");
    }

    function test_02_drag_pill_moves_pill_and_panel_without_toggling() {
        var before = pos(pill());
        drag(pill(), 10, 10, 200, -300);
        verify(overlay.annotating, "a drag is not a click");
        var after = pos(pill());
        fuzzyCompare(after.x, before.x + 200, 1);
        fuzzyCompare(after.y, before.y - 300, 1);
        // The panel came along, still beside the pill.
        var q = pos(panel());
        verify(q.x <= after.x + pill().width && q.x + panel().width >= after.x,
               "panel follows the pill horizontally");
        verify(q.y + panel().height <= after.y || q.y >= after.y + pill().height,
               "panel beside the pill, not over it");
    }

    function test_03_plain_click_still_toggles() {
        mouseClick(pill(), 10, 10);
        verify(!overlay.annotating, "a click on the pill still ends annotate mode");
    }

    function test_04_pill_near_top_opens_panel_below() {
        drag(pill(), 10, 10, 0, -1000);   // clamped to the top margin
        var p = pos(pill());
        compare(p.y, 16);
        var q = pos(panel());
        verify(q.y >= p.y + pill().height, "panel below the pill: " + q.y);
        verify(q.y + panel().height <= overlay.height, "panel inside the window");
    }

    function test_05_cannot_leave_the_window() {
        drag(pill(), 10, 10, 5000, 5000);
        var p = pos(pill());
        compare(p.x, overlay.width - pill().width - 16);
        compare(p.y, overlay.height - pill().height - 16);
        var q = pos(panel());
        verify(q.x >= 0 && q.x + panel().width <= overlay.width, "panel inside horizontally");
        drag(pill(), 10, 10, -5000, -5000);
        p = pos(pill());
        compare(p.x, 16);
        compare(p.y, 16);
    }

    function test_06_drag_panel_header_moves_both() {
        var before = pos(pill());
        // Grab the header's title area (its left end, away from the buttons).
        drag(header(), 4, 4, 150, -200);
        verify(overlay.annotating, "dragging the header does not toggle annotate");
        var after = pos(pill());
        fuzzyCompare(after.x, before.x + 150, 1);
        fuzzyCompare(after.y, before.y - 200, 1);
    }

    function test_07_window_shrink_keeps_it_visible() {
        drag(pill(), 10, 10, 400, -100);
        overlay.width = 300;
        waitForRendering(overlay);
        var p = pos(pill());
        verify(p.x + pill().width <= overlay.width - 16 + 0.5, "pill pulled back inside");
        var q = pos(panel());
        verify(q.x >= 0 && q.x + panel().width <= overlay.width, "panel inside");
        overlay.width = 600;
    }

    function test_08_double_click_header_resets_position() {
        drag(pill(), 10, 10, 200, -200);
        mouseDoubleClickSequence(header(), 4, 4);
        waitForRendering(overlay);
        verify(overlay.annotating, "resetting does not toggle annotate");
        var p = pos(pill());
        compare(p.x, 16);
        compare(p.y, overlay.height - pill().height - 16);
    }
}
