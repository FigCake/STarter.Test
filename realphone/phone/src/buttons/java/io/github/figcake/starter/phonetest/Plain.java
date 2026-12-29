package io.github.figcake.starter.phonetest;

import android.app.Activity;
import android.os.Bundle;
import android.util.Log;
import android.webkit.ConsoleMessage;
import android.webkit.WebChromeClient;
import android.webkit.WebView;

/** A page with one button and nothing of STarter, to compare with. */
public class Plain extends Activity {
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        WebView v = new WebView(this);
        v.getSettings().setJavaScriptEnabled(true);
        setContentView(v);
        v.setWebChromeClient(new WebChromeClient() {
            @Override public boolean onConsoleMessage(ConsoleMessage m) { Log.i("PlainPage", m.message()); return true; }
        });
        v.setFitsSystemWindows(true);
        v.loadDataWithBaseURL("https://plain.test/", "<!doctype html><meta name=viewport content='width=device-width'><body style='padding:200px 20px'><button id=one style='font-size:30px'>plain one</button>"
                + "<script>for(const k of ['pointerdown','click','focusin'])addEventListener(k,e=>console.log('page: '+k+' on '+e.target.id+' trusted '+e.isTrusted),true);console.log('page: ready')</script>", "text/html", "utf-8", null);
    }
}
