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
        if (!sees("멈추기") && !sees("변경 감지")) aid();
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

    /** The ways in which a screen reader could press it, and whether the page hears them. Nothing depends on it. */
    private static void aid() throws Exception {
        say("the same once more: " + press("변경 확인"::equals, true, false) + ", " + heard());
        for (AccessibilityNodeInfo n : nodes()) if ("변경 확인".equals(text(n)) && n.isClickable()) {
            say("with the focus of the aid: " + n.performAction(AccessibilityNodeInfo.ACTION_ACCESSIBILITY_FOCUS) + n.refresh() + n.performAction(AccessibilityNodeInfo.ACTION_CLICK) + ", " + heard());
            say("with the focus of the page: " + n.performAction(AccessibilityNodeInfo.ACTION_FOCUS) + n.refresh() + n.performAction(AccessibilityNodeInfo.ACTION_CLICK) + ", " + heard());
            break;
        }
        boolean told = press(t -> t.startsWith("Notebook") && t.contains("버전") && !t.contains("업데이트 제외"), false, false);
        boolean open = until(5, () -> find("업데이트"::equals, true) != null);
        say("another button of the page: " + told + ", " + (open ? "works" : "nothing happens"));
        if (open) { android.os.SystemClock.sleep(500); say("closed: " + press("닫기"::equals, true, true)); android.os.SystemClock.sleep(1500); }
    }

    /** The same on a page that has nothing of STarter. */
    @Test public void t5_plain_page() throws Exception {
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

    private static String heard() throws Exception { return until(6, () -> sees("멈추기") || sees("변경 감지")) ? "works" : "nothing happens"; }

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
            Thread killer = new Thread(() -> { try { app("p=\"$(pidof libstarter.so) $(pidof " + APP + ") $(pidof libnode.so)\"; e=$((SECONDS+90)); " + MOVING + " i=0; while [ $i -lt " + wait + " ]; do i=$((i+1)); done; kill -9 $p"); stop(); } catch (java.io.IOException e) { say(e.toString()); } });
            killer.start();
            update();
            killer.join(120000);
            String was = left();
            boolean record = was.contains("being moved");
            if (record) during++;
            launch(); Phone.need(180, "SillyTavern runs after the end by force", Phone::up);
            String is = whole("Look-Behind");
            all.append(wait).append(" steps later: ").append(record ? was.replaceAll("\\s+", " ") : "before or after").append(", then ").append(is).append("; ");
            say(all.toString());
            assertTrue(is, is.equals("old") || is.equals("new"));
            assertEquals("", left().contains("being moved") ? left() : "");
        }
        assertTrue("never in the middle of it: " + all, during > 0);
    }
}
