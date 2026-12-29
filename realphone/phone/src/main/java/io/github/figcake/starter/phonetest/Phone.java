package io.github.figcake.starter.phonetest;

import android.app.UiAutomation;
import android.graphics.Rect;
import android.os.Bundle;
import android.os.ParcelFileDescriptor;
import android.os.SystemClock;
import android.util.Log;
import android.view.accessibility.AccessibilityNodeInfo;
import android.view.accessibility.AccessibilityWindowInfo;

import androidx.test.platform.app.InstrumentationRegistry;

import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.*;
import java.util.function.Predicate;

/** What a test needs to see and press the app from outside, and to look into its files. The app has to be a debuggable build. */
final class Phone {
    static final String APP = "io.github.figcake.starter", X = "files/st/data/default-user/extensions";
    private static final UiAutomation ui = InstrumentationRegistry.getInstrumentation().getUiAutomation();
    private static final File here = InstrumentationRegistry.getInstrumentation().getTargetContext().getExternalFilesDir(null);

    static void say(String s) {
        Log.i("PhoneTest", s);
        Bundle b = new Bundle();
        b.putString("stream", "\n  " + s);
        InstrumentationRegistry.getInstrumentation().sendStatus(2, b);
    }

    static byte[] asset(String name) throws IOException { try (InputStream in = InstrumentationRegistry.getInstrumentation().getContext().getAssets().open(name)) { return in.readAllBytes(); } }

    /** Runs a program of the phone as the user "shell" of adb and hands it something to read. It goes through a pipe, as there may be no room for a file. */
    private static String run(String program, byte[] in) throws IOException {
        if (android.os.Build.VERSION.SDK_INT < 31) {
            File f = new File(here, "in");
            Files.write(f.toPath(), in);
            File go = new File(here, "go.sh"); // executeShellCommand knows no pipes itself
            Files.write(go.toPath(), ("cat " + f + " | " + program + "\n").getBytes(StandardCharsets.UTF_8));
            return said(ui.executeShellCommand("sh " + go));
        }
        ParcelFileDescriptor[] io = ui.executeShellCommandRw(program);
        try (OutputStream out = new ParcelFileDescriptor.AutoCloseOutputStream(io[1])) { out.write(in); }
        return said(io[0]);
    }

    private static String said(ParcelFileDescriptor p) throws IOException { try (InputStream in = new ParcelFileDescriptor.AutoCloseInputStream(p)) { return new String(in.readAllBytes(), StandardCharsets.UTF_8).trim(); } }

    /** The shell reads all of it before it runs any, and what it runs reads nothing of it. */
    private static byte[] script(String s) { return ("{ exec 2>&1\n" + s + "\n} < /dev/null\n").getBytes(StandardCharsets.UTF_8); }

    /** As the user "shell" of adb. */
    static String sh(String script) throws IOException { return run("sh", script(script)); }

    /** As the app itself, in its own folder. */
    static String app(String script) throws IOException { return run("run-as " + APP + " sh", script(script)); }

    static void unpack(String asset, String to) throws IOException {
        String s = run("run-as " + APP + " tar -xf - -C " + to, asset(asset));
        if (!s.isEmpty()) say(s);
    }

    interface Is { boolean yes() throws Exception; }

    static boolean until(int seconds, Is what) throws Exception {
        for (long end = SystemClock.elapsedRealtime() + seconds * 1000L; ; SystemClock.sleep(250)) {
            if (what.yes()) return true;
            if (SystemClock.elapsedRealtime() > end) return false;
        }
    }

    static void need(int seconds, String what, Is is) throws Exception { if (!until(seconds, is)) throw new AssertionError("never: " + what + "\n" + screen() + "\n" + log()); }

    static String log() throws IOException { return app("tail -n 25 files/st/log.txt; ls -la files/st files/st/extension-recovery/* " + X); }

    // ---- the screen ----

    private static void all(AccessibilityNodeInfo n, List<AccessibilityNodeInfo> l) {
        if (n == null) return;
        l.add(n);
        for (int i = 0; i < n.getChildCount(); i++) all(n.getChild(i), l);
    }

    static List<AccessibilityNodeInfo> nodes() {
        List<AccessibilityNodeInfo> l = new ArrayList<>();
        if (android.os.Build.VERSION.SDK_INT >= 34) ui.clearCache(); // Android would show what it remembers
        else ui.setServiceInfo(ui.getServiceInfo());
        for (AccessibilityWindowInfo w : ui.getWindows()) all(w.getRoot(), l);
        if (l.isEmpty()) all(ui.getRootInActiveWindow(), l);
        return l;
    }

    static void open() {
        android.accessibilityservice.AccessibilityServiceInfo i = ui.getServiceInfo();
        i.flags |= android.accessibilityservice.AccessibilityServiceInfo.FLAG_RETRIEVE_INTERACTIVE_WINDOWS | android.accessibilityservice.AccessibilityServiceInfo.FLAG_REQUEST_ENHANCED_WEB_ACCESSIBILITY;
        ui.setServiceInfo(i);
    }

    /** Without the characters that keep a word on one line. A view often says the same twice. */
    static String text(AccessibilityNodeInfo n) {
        String a = plain(n.getText()), b = plain(n.getContentDescription());
        return b.isEmpty() || a.equals(b) ? a : a.isEmpty() ? b : a + " " + b;
    }

    private static String plain(CharSequence s) { return s == null ? "" : s.toString().replace("\u2060", "").replaceAll("\\s+", " ").trim(); }

    static String screen() {
        StringBuilder s = new StringBuilder("on the screen: ");
        String was = "";
        for (AccessibilityNodeInfo n : nodes()) { String t = text(n); if (!t.isEmpty() && !t.equals(was) && s.length() < 3000) s.append(was = t).append(" | "); }
        return s.toString();
    }

    static AccessibilityNodeInfo find(Predicate<String> p, boolean last) {
        AccessibilityNodeInfo r = null;
        for (AccessibilityNodeInfo n : nodes()) if (p.test(text(n))) { r = n; if (!last) break; }
        return r;
    }

    static boolean sees(String s) { return find(t -> t.contains(s), false) != null; }

    private static boolean web(AccessibilityNodeInfo n) { for (; n != null; n = n.getParent()) if (String.valueOf(n.getClassName()).endsWith("WebView")) return true; return false; }

    /** Presses it, or what it lies in: what belongs to Android as an aid for the blind does, and what is on a page with a finger. */
    static boolean press(Predicate<String> p, boolean last) throws IOException { return press(p, last, true); }

    static boolean press(Predicate<String> p, boolean last, boolean finger) throws IOException {
        for (AccessibilityNodeInfo n = find(p, last); n != null; n = n.getParent()) {
            if (!n.isClickable()) continue;
            if (!n.isEnabled()) return false;
            if (!finger || !web(n)) return n.performAction(AccessibilityNodeInfo.ACTION_CLICK);
            n.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SHOW_ON_SCREEN.getId());
            SystemClock.sleep(500);
            return tap(n);
        }
        return false;
    }

    private static boolean tap(AccessibilityNodeInfo n) throws IOException {
        Rect r = new Rect();
        if (!n.refresh() || !n.isVisibleToUser()) return false;
        n.getBoundsInScreen(r);
        if (r.width() < 8 || r.height() < 8) return false;
        sh("input tap " + r.centerX() + " " + r.centerY());
        return true;
    }

    static void press(int seconds, String name) throws Exception { need(seconds, "the button " + name, () -> press(name::equals, true)); }

    /** Types it into the only large field of the page. */
    static void write(String... lines) throws Exception {
        need(30, "the field", () -> {
            for (AccessibilityNodeInfo n : nodes()) if (n.isEditable()) {
                n.performAction(AccessibilityNodeInfo.AccessibilityAction.ACTION_SHOW_ON_SCREEN.getId());
                SystemClock.sleep(500);
                if (tap(n)) return true;
            }
            return false;
        });
        SystemClock.sleep(1000);
        StringBuilder s = new StringBuilder();
        for (String l : lines) s.append("input text '").append(l.replace(" ", "%s")).append("'; input keyevent 66; ");
        sh(s + "dumpsys input_method | grep -q 'mInputShown=true' && input keyevent 111");
        SystemClock.sleep(1000);
    }

    static void swipe() throws IOException { Rect r = new Rect(); AccessibilityNodeInfo n = ui.getRootInActiveWindow(); if (n != null) n.getBoundsInScreen(r); if (r.height() > 0) sh("input swipe " + r.centerX() + " " + r.height() * 3 / 4 + " " + r.centerX() + " " + r.height() / 3 + " 250"); }

    // ---- the app ----

    static boolean up() throws IOException { return app("grep -qE '^[0-9]+$' files/st/ready 2>/dev/null && pidof libnode.so >/dev/null && echo up").endsWith("up"); }

    static void stop() throws IOException { sh("am force-stop " + APP); }

    static void launch() throws IOException { sh("am start -n " + APP + "/.MainActivity"); }

    /** The way of a user: settings of the app, extensions. */
    static void extensions() throws Exception {
        sh("am start -a " + APP + ".SETTINGS -n " + APP + "/.MainActivity");
        need(30, "the settings", () -> sees("앱 설정"));
        need(40, "the line for the extensions", () -> { if (press("확장"::equals, false)) return true; swipe(); return false; });
        need(60, "the list of extensions", () -> sees("Notebook") && sees("변경 확인"));
    }

    // ---- the extension that is one version behind ----

    /** old, new, or what is wrong with it. */
    static String whole(String id) throws IOException {
        String[] was = new String(asset("known.txt"), StandardCharsets.UTF_8).trim().split("\\s+"); // commit and sum of the old one and of the new one
        String head = app("cat " + X + "/" + id + "/.git/refs/heads/* | head -n 1"), sum = app("cd " + X + "/" + id + " && find . -type f ! -path './.git/*' | sort | xargs md5sum | md5sum").split(" ")[0];
        if (head.equals(was[0])) return sum.equals(was[1]) ? "old" : "the old commit with other files " + sum;
        if (head.equals(was[2])) return sum.equals(was[3]) ? "new" : "the new commit with other files " + sum;
        return "neither: " + head + " " + sum;
    }

/** Waits, up to $e, until the record of a replacement says that something is being moved. mksh reads the file by itself, which is quick enough for it. */
    static final String MOVING = "while [ $SECONDS -lt $e ]; do set -- files/st/extension-recovery/*/record.json; [ -e \"$1\" ] || continue; r=$(<$1); case \"$r\" in *'\"stage\": \"ready\"'*|'') ;; *) break ;; esac; done 2>/dev/null; ";

    /** What is left of a replacement. A record from before anything was moved is of no account: the app deletes it when the extensions are opened again. */
    static String left() throws IOException {
        return app("ls -d files/st/extension-work/* files/st/extension-recovery/* 2>/dev/null; for f in files/st/extension-recovery/*/record.json; do [ -e $f ] && s=$(grep -o '\"stage\": \"[a-z]*\"' $f) && case \"$s\" in *moving*|*placing*|*checking*|*stuck*) echo \"being moved, $s, $(ls -d ${f%/*}/old 2>/dev/null | wc -l) put aside\" ;; *) echo \"$s\" ;; esac; done");
    }

    static void fresh() throws IOException {
        stop();
        app("rm -rf " + X + "/Look-Behind " + X + "/Look-Edited; mkdir -p " + X);
        unpack("ext.tar", X);
        String s = whole("Look-Behind");
        if (!s.equals("old")) throw new AssertionError("the files are not in place: " + s);
    }

    /** Updates the one that is behind from its own sheet. */
    static void update() throws Exception {
        // the list may be drawn anew in the very moment it is pressed
        need(60, "the sheet of the extension that is behind", () -> {
            if (find("업데이트"::equals, true) != null) return true;
            press(t -> t.startsWith("Notebook") && t.contains("버전") && !t.contains("업데이트 제외"), false);
            SystemClock.sleep(700);
            return false;
        });
        press(10, "업데이트");
    }
}
