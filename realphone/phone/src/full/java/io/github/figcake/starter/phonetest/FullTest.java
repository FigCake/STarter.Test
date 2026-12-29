package io.github.figcake.starter.phonetest;

import static io.github.figcake.starter.phonetest.Phone.*;
import static org.junit.Assert.*;

import org.junit.After;
import org.junit.FixMethodOrder;
import org.junit.Test;
import org.junit.runners.MethodSorters;

/** No room left on a real phone. What was filled is given back after every test, whatever has become of it. */
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
public class FullTest {
    /** Leaves so many KB. The last bit is written, as the file system may keep some of it for itself. */
    private static final String FILL = "free() { df -k . | tail -n 1 | awk '{print $4}'; }; fill() { n=$(( $(free) - $1 )); [ $n -gt 0 ] && fallocate -l ${n}K files/fill-$1-$2; }; ";

    @After public void empty() throws Exception { app("rm -f files/fill-*"); say("free again: " + app(FILL + "free") + " KB"); }

    @Test public void t1_install_sillytavern() throws Exception { Installed.go(); }

    @Test public void t2_no_room_before_an_update() throws Exception {
        Installed.first();
        fresh(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
        extensions();
        say("free: " + app(FILL + "fill 700 a; free") + " KB");
        update();
        Phone.need(120, "the result", () -> sees("실패 1개"));
        say(screen());
        assertEquals("old", whole("Look-Behind"));
        app("rm -f files/fill-*");
        Phone.need(60, "room", () -> Long.parseLong(app(FILL + "free")) > 500000); // the file system takes its time
        int n = 0;
        for (; n < 5 && !sees("완료 1개"); n++) { press(20, "실패한 1개 다시 하기"); until(25, () -> sees("완료 1개")); }
        say("pressed again " + n + " times: " + screen());
        assertTrue("again, with room", sees("완료 1개"));
        assertEquals("new", whole("Look-Behind"));
        assertEquals("", left());
    }

    /** The storage gets full in the very moment of the replacement and the app ends. It starts again while there is still no room. */
    @Test public void t3_full_while_replacing() throws Exception {
        Installed.first();
        fresh(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
        extensions();
        say("free: " + app(FILL + "fill 150000 a; free") + " KB");
        Thread killer = new Thread(() -> { try { app(FILL + "e=$((SECONDS+90)); set -- files/st/extension-recovery/*/record.json; while [ ! -e \"$1\" ] && [ $SECONDS -lt $e ]; do set -- files/st/extension-recovery/*/record.json; done; kill -STOP $(pidof libstarter.so); fill 100 b; kill -9 $(pidof libstarter.so) $(pidof " + APP + ") $(pidof libnode.so)"); stop(); } catch (java.io.IOException e) { say(e.toString()); } });
        killer.start();
        update();
        killer.join(120000);
        say("ended with " + app(FILL + "free") + " KB free, record: " + left() + ", the extension: " + whole("Look-Behind"));
        assertTrue("not in the middle of it", left().contains("record.json"));
        launch();
        boolean on = until(90, () -> up() || sees("문제가 생겼어요") || sees("되돌리지 못해서")) && up();
        String is = whole("Look-Behind");
        say("without room: " + (on ? "SillyTavern runs" : "SillyTavern does not run: " + screen()) + ", the extension: " + is);
        assertTrue("SillyTavern runs without the extension: " + is, !on || is.equals("old") || is.equals("new"));
        stop(); app("rm -f files/fill-*");
        launch(); Phone.need(180, "SillyTavern runs with room", Phone::up);
        is = whole("Look-Behind");
        say("with room again: " + is);
        assertTrue(is, is.equals("old") || is.equals("new"));
        assertEquals("", app("ls files/st/extension-recovery 2>/dev/null"));
    }
}
