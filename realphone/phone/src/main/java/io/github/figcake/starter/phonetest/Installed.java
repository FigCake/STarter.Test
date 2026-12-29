package io.github.figcake.starter.phonetest;

import static io.github.figcake.starter.phonetest.Phone.*;

import org.junit.Assume;

/** The first thing both apps do. Without it nothing else can be tried. */
final class Installed {
    static boolean ready;

    static void go() throws Exception {
        open();
        String who = app("id -u; pwd");
        if (!who.contains(APP)) throw new AssertionError("this phone does not let a test look into the app: " + who);
        say(android.os.Build.MANUFACTURER + " " + android.os.Build.MODEL + ", Android " + android.os.Build.VERSION.RELEASE + ", " + sh("df -h /data | tail -n 1"));
        sh("pm grant " + APP + " android.permission.POST_NOTIFICATIONS; input keyevent 224; wm dismiss-keyguard");
        long t = System.currentTimeMillis();
        launch();
        if (!up()) press(60, "설치하고 시작하기");
        Phone.need(600, "SillyTavern is installed and runs", Phone::up);
        say("SillyTavern is installed and runs after " + (System.currentTimeMillis() - t) / 1000 + " s, " + app("ls files/st/app"));
        Phone.need(120, "SillyTavern's page", () -> !sees("잠시만 기다려 주세요.") && !sees("설치하고 있어요"));
        ready = true;
    }

    static void first() { Assume.assumeTrue("SillyTavern was not installed", ready); }
}
