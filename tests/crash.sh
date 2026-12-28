# How often does the app itself end while SillyTavern goes off and on, and what does Android write about it? Three ways: in the middle of loading the page, with the page loaded, and without any page.
if [ -n "${BUILD:-}" ]; then sh_ "am force-stop $P"; python3 -I tools/webview.py out/w.apk; . tests/newview.sh out/w.apk; until_ 30 clear_; sh_ "dumpsys webviewupdate | grep -m1 Current"; sh_ "am start -n $P/.MainActivity" >/dev/null; up 90 || { keep; up 90; }; fi
adb logcat -G 16M; adb logcat -b all -c; app() { sh_ "pidof $P"; }
round() { local n a z; n=$(nodes); a=$(app)
  sh_ "am start-foreground-service -n $P/.Keep -a stop >/dev/null; i=0; while [ -d /proc/$n ] && [ \$((i+=1)) -lt 3000000 ]; do :; done; am start-foreground-service -n $P/.Keep >/dev/null"
  up 30 "$n" >/dev/null; z=$(app); T1=$((T1+1)); [ "$z" = "$a" ] && return 0
  C=$((C+1)); echo "  round $T1: the app ended ($a, now ${z:-none})"; adb logcat -b all -d -v threadtime > "out/crash-$1-$T1.txt"
  [ $1 = home ] || sh_ "am start -n $P/.MainActivity" >/dev/null; keep; up 60 || return 1; sleep 3; }
for way in loading loaded home; do C=0; T1=0; e=$(($(now) + ${EACH:-100} * 1000))
  if [ $way = home ]; then sh_ "am force-stop $P"; keep; up 60; else sh_ "am start -n $P/.MainActivity" >/dev/null; fi; sleep 2; nodes | grep -q . || { keep; up 60; }
  while [ "$(now)" -lt $e ]; do [ $way = loaded ] && until_ 15 js_is st 'String(typeof SillyTavern!=="undefined"&&!document.querySelector("#preloader"))' true; round $way || break; done
  echo "== $way: the app ended $C times in $T1 rounds"; [ $T1 = 0 ] && bad "$way: not a single round"; [ $C = 0 ] && ok "$way" || bad "$way: the app ended $C times in $T1 rounds"; done
echo "== how Android says the app ended"; sh_ "dumpsys activity exit-info $P" | grep -E 'process=io.github.figcake.starter ' | grep -oE 'reason=[0-9]+ \([^)]*\) subreason=[0-9]+ \([^)]*\)' | sort | uniq -c; js 'navigator.userAgent.match(/Chrome.[0-9.]+/)[0]'
for f in $(ls out/crash-*.txt 2>/dev/null | head -4); do echo "== $f"; p=$(grep -m1 'Fatal signal' "$f" | grep -oE 'pid [0-9]+ ' | grep -oE '[0-9]+')
  grep -E 'FATAL|Check failed|Abort message' "$f" | cut -c1-400 | head -8; grep -E ' (F|I) DEBUG' "$f" | grep -vE '    (r|x)[0-9]' | cut -c1-260 | head -45
  echo "  -- the app before it"; grep -E "^[0-9-]+ [0-9:.]+ +${p:-none} " "$f" | grep -vE 'ViewRootImpl|InsetsController' | grep -B30 -m1 'Fatal signal' | cut -c1-260; done
