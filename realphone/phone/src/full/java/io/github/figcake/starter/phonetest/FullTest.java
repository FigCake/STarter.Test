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
    /**
     * Leaves about so many KB. In steps, for a large phone needs room of its own to note what a large file has, and it may say that there
     * is no room when it has given nearly all of it. A step that has taken too much is given back.
     */
    private static final String FILL = "free() { df -k . | tail -n 1 | awk '{print $4}'; }; "
            + "fill() { q=98; i=0; last=; while [ $i -lt 60 ]; do i=$((i+1)); n=$(( $(free) - $1 )); "
            + "[ $n -lt 64 ] && [ $n -gt -$(( $1/3+64 )) ] && break; "
            + "if [ $n -lt 0 ]; then [ -n \"$last\" ] || break; rm -f $last; last=; q=$((q/2+1)); continue; fi; "
            + "k=$n; if [ $n -gt 20000 ]; then k=$((n/100*q)); elif [ $q -lt 98 ]; then k=$((n*q/100+1)); fi; "
            + "last=files/fill-$1-$2-$i; fallocate -l ${k}K $last 2>/dev/null; done; }; ";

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
        boolean during = false;
        for (int i = 0; i < 5 && !during; i++) { // the moment is short, and a phone may be done before it is caught
            app("rm -f files/fill-*"); fresh(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
            extensions();
            say("free: " + app(FILL + "fill 150000 a; free") + " KB");
            Thread killer = new Thread(() -> { try { app(FILL + "h=$(pidof libstarter.so); p=\"$h $(pidof " + APP + ") $(pidof libnode.so)\"; e=$((SECONDS+90)); " + MOVING + " kill -STOP $h; fill 100 b; kill -9 $p"); stop(); } catch (java.io.IOException e) { say(e.toString()); } });
            killer.start();
            update();
            killer.join(120000);
            String was = left();
            say("ended with " + app(FILL + "free") + " KB free, record: " + was + ", the extension: " + whole("Look-Behind"));
            during = was.contains("being moved");
        }
        assertTrue("never in the middle of it", during);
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
        assertEquals("", left().contains("being moved") ? left() : "");
    }
}
