# Puts a newer WebView in the place of the phone's own, until the phone is started again. $1: its APK
adb push "$1" /data/local/tmp/w.apk >/dev/null 2>&1 || lost "the newer WebView is not on the phone"
sh_ 'W=/product/app/webview/webview.apk; chmod 644 /data/local/tmp/w.apk; touch /data/local/tmp/w.apk; rm -rf /data/system/package_cache; chcon u:object_r:system_file:s0 /data/local/tmp/w.apk; nsenter -t 1 -m -- mount --bind /data/local/tmp/w.apk $W; grep -q webview.apk /proc/1/mountinfo || echo "not in its place"; setprop sys.boot_completed 0; stop; sleep 1; start'
until_ ${AGAIN:-150} eval '[ "$(sh_ "getprop sys.boot_completed")" = 1 ]' || lost "Android does not start again with the newer WebView"
sh_ 'settings put global hide_error_dialogs 1; svc power stayon true; input keyevent 224; wm dismiss-keyguard; dumpsys webviewupdate | grep -m1 "Current WebView package"'
