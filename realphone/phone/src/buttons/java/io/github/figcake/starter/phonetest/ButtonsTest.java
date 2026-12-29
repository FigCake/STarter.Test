package io.github.figcake.starter.phonetest;

import static io.github.figcake.starter.phonetest.Phone.*;
import static org.junit.Assert.*;

import android.view.accessibility.AccessibilityNodeInfo;

import org.junit.FixMethodOrder;
import org.junit.Test;
import org.junit.runners.MethodSorters;

/** The buttons for extensions on a real phone, and the app ended by force while it replaces one. */
@FixMethodOrder(MethodSorters.NAME_ASCENDING)
public class ButtonsTest {
    @Test public void t1_install_sillytavern() throws Exception { Installed.go(); }

    @Test public void t2_update_button() throws Exception {
        Installed.first();
        fresh(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
        String edited = app("md5sum " + X + "/Look-Edited/README.md");
        extensions();
        assertFalse("an update before a look", sees("개 업데이트"));
        for (AccessibilityNodeInfo n : nodes()) if ("변경 확인".equals(text(n))) say(n.getClassName() + (n.isClickable() ? " can be pressed" : "") + " " + n.getActionList());
        say("told: " + press("변경 확인"::equals, true, false));
        say("pressed as an aid for the blind does: " + (until(8, () -> sees("멈추기") || sees("변경 감지") || sees("개 업데이트")) ? "works" : "nothing happens"));
        if (!sees("멈추기") && !sees("변경 감지")) press(20, "변경 확인");
        press(90, "변경된 확장 1개 업데이트");
        Phone.need(120, "the result", () -> sees("완료 1개"));
        say(screen());
        assertEquals("new", whole("Look-Behind"));
        assertEquals("the one changed by hand", edited, app("md5sum " + X + "/Look-Edited/README.md"));
        assertEquals("", left());
        assertTrue("SillyTavern was switched off", up());
        press(10, "닫기");
    }

    @Test public void t3_install_several() throws Exception {
        Installed.first();
        app("rm -rf " + X + "/Extension-*"); stop(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
        extensions();
        String g = "https://github.com/SillyTavern/";
        write(g + "Extension-Objective", g + "Extension-Notebook", g + "Extension-Notebook/", "nothing like that");
        press(20, "설치");
        Phone.need(20, "the question", () -> sees("이 주소들을 믿을 수 있나요?"));
        press(10, "설치");
        Phone.need(180, "the result", () -> sees("완료 2개") || sees("실패"));
        say(screen());
        assertTrue(screen(), sees("완료 2개, 건너뜀 1개, 중복 1개는 한 번만 했어요"));
        assertEquals("2", app("ls -d " + X + "/Extension-Objective/manifest.json " + X + "/Extension-Notebook/manifest.json | wc -l"));
        assertEquals("", left());
        app("rm -rf " + X + "/Extension-*");
    }

    /** Ended at different moments of the replacement: afterwards one of the two versions is there as a whole, without anybody's help. */
    @Test public void t4_ended_while_replacing() throws Exception {
        Installed.first();
        StringBuilder all = new StringBuilder();
        int during = 0;
        for (String wait : new String[]{"0", "20", "100", "400"}) {
            fresh(); launch(); Phone.need(180, "SillyTavern runs again", Phone::up);
            extensions();
            Thread killer = new Thread(() -> { try { app("p=\"$(pidof libstarter.so) $(pidof " + APP + ") $(pidof libnode.so)\"; e=$((SECONDS+90)); set -- files/st/extension-recovery/*/record.json; while [ ! -e \"$1\" ] && [ $SECONDS -lt $e ]; do set -- files/st/extension-recovery/*/record.json; done; i=0; while [ $i -lt " + wait + " ]; do i=$((i+1)); done; kill -9 $p"); stop(); } catch (java.io.IOException e) { say(e.toString()); } });
            killer.start();
            update();
            killer.join(120000);
            boolean record = left().contains("record.json");
            if (record) during++;
            launch(); Phone.need(180, "SillyTavern runs after the end by force", Phone::up);
            String is = whole("Look-Behind");
            all.append(wait).append(" steps later: ").append(record ? "in the middle" : "before or after").append(", then ").append(is).append("; ");
            say(all.toString());
            assertTrue(is, is.equals("old") || is.equals("new"));
            assertEquals("", app("ls files/st/extension-recovery 2>/dev/null"));
        }
        assertTrue("never in the middle of it: " + all, during > 0);
    }
}
