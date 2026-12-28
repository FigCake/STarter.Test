# The app's screen makes SillyTavern's page and takes it away at every moment of loading, without Node.js. APP: one of apk/pages-*.apk, or this app, VIEW: a word for the kind of WebView, BUILD: a build of Chromium that takes its place, EACH: seconds
APP=${APP:-app} VIEW=${VIEW:-133}; [ -n "${BUILD:-}" ] && { python3 -I tools/webview.py out/w.apk; s1=$(now); . tests/newview.sh out/w.apk; took "a newer WebView" "$s1"; until_ 30 clear_; }
sh_ "am force-stop $P"; adb uninstall $P >/dev/null; adb logcat -G 16M; o=out/pages.txt; : > $o; c=0
if [ ! -s out/lost ] && install "$([ -f apk/pages-$APP.apk ] && echo apk/pages-$APP.apk || echo out/drive.apk)"; then adb logcat -b all -c; e=$(($(now) / 1000 + ${EACH:-60}))
  while l=$((e - $(now) / 1000)); [ $l -gt 10 ] && [ ! -s out/lost ]; do T=$((l + 90)) sh_ "am instrument -w -e only real-pages -e lab ${LAB:-none} -e least ${LEAST:-0} -e wait ${WAIT:-700} -e seconds $l $P/.Drive" >> $o; echo "  -- next" >> $o; sh_ "am force-stop $P"
    if tail -8 $o | grep -q 'Process crashed'; then c=$((c + 1)); adb logcat -b all -d -v threadtime > "out/crash-$c.txt"; fi; adb logcat -b all -c; done
  n=$(awk '/survived/ {s=$2} / pages / {s=$2+0} /next/ {t+=s; s=0} END {print t+0}' $o); grep ', WebView ' $o | tail -1
  echo "RESULT $APP ${LAB:-} ${LEAST:-0}-${WAIT:-700} ms with $VIEW ${BUILD:-}: the app ended $c times in at least $n pages"; grep WRONG $o | sort | uniq -c | head -5
  grep -hoE '\[FATAL[^]]*\].*|Fatal signal.*|FATAL EXCEPTION.*' out/crash-*.txt 2>/dev/null | sed -E 's/id=0x[0-9a-f]+/id=/; s/(tid|pid) [0-9]+/\1/g' | cut -c1-200 | sort | uniq -c | sort -rn | head -12
  [ "$n" -gt 0 ] || bad "not a single page"; [ $c = 0 ] && ok "$APP $VIEW" || bad "$APP $VIEW: the app ended $c times"
  for i in 1 2 3 4 5 6; do [ -f out/crash-$i.txt ] && { echo "== before crash $i"; grep -E " Lab  *:|F chromium: \[FATAL|aw_browser_term" out/crash-$i.txt | grep -B14 -m1 "FATAL" | cut -c1-150; }; done
  if [ -f out/crash-1.txt ] && [ -n "${LONG:-}" ]; then echo "== the first one"; grep -E ' (F|I) DEBUG' out/crash-1.txt | grep -vE '    (r|x)[0-9a-z]+ ' | cut -c1-240 | head -40; grep -B40 -m1 'Fatal signal' out/crash-1.txt | cut -c1-220; fi; fi
