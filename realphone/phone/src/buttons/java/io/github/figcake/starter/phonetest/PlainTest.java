package io.github.figcake.starter.phonetest;

import static io.github.figcake.starter.phonetest.Phone.*;

import org.junit.Test;

/** To compare with: what a WebView hears of itself. */
public class PlainTest {
    /** The same on a page that has nothing of STarter. */
    @Test public void plain_page() throws Exception {
        sh("am start -n io.github.figcake.starter.phonetest/.Plain");
        need(30, "the plain page", () -> sees("plain one"));
        android.os.SystemClock.sleep(1500);
        say(sh("dumpsys webviewupdate | grep -m 1 'Current WebView package'"));
        for (boolean finger : new boolean[]{false, true, false}) {
            sh("logcat -c");
            boolean told = press("plain one"::equals, true, finger);
            android.os.SystemClock.sleep(4000);
            say("a plain page, " + (finger ? "with a finger: " : "as an aid for the blind does: ") + told + ", " + sh("logcat -d -s PlainPage -v raw | grep page:").replace('\n', ';'));
        }
    }
}
