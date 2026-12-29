package io.github.figcake.starter.phonetest;

import android.app.Activity;
import android.os.Bundle;
import android.webkit.WebView;

/** A page with one button and nothing of STarter, to compare with. */
public class Plain extends Activity {
    @Override protected void onCreate(Bundle b) {
        super.onCreate(b);
        WebView v = new WebView(this);
        v.getSettings().setJavaScriptEnabled(true);
        setContentView(v);
        v.loadDataWithBaseURL("https://plain.test/", "<!doctype html><meta name=viewport content='width=device-width'><body style='padding:120px 20px'><button id=b style='font-size:30px'>plain one</button><script>let n=0;b.onclick=e=>{b.textContent='heard '+ ++n+' '+e.isTrusted}</script>", "text/html", "utf-8", null);
    }
}
