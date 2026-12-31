export ANDROID_HOME=${ANDROID_HOME:-/usr/local/lib/android/sdk}; export PATH=$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH
export ANDROID_AVD_HOME=$HOME/.android/avd ANDROID_USER_HOME=$HOME/.android; mkdir -p "$ANDROID_AVD_HOME" out
P=io.github.figcake.starter; D=/data/data/$P; F=$D/files/st; BAD=0
now() { local a; read -r a _ < /proc/uptime; echo $((10#${a/./} * 10)); } # milliseconds of a clock that nobody sets
CSV=out/timings.csv; [ -f $CSV ] || echo 'run_id,app_sha,test_sha,api,abi,mode,phase,attempt,start_utc,elapsed_ms,result,reason' > $CSV
row() { echo "${GITHUB_RUN_ID:-local},$(sed -n 's/^app_sha=//p' apk/build.txt | cut -c1-7),$(echo "${GITHUB_SHA:-local}" | cut -c1-7),${API:-},x86_64,${MODE:-},$1,${GITHUB_RUN_ATTEMPT:-1},$2,$3,$4,${5//,/;}" >> $CSV; }
begins() { BEGAN=$(now); BEGAN_UTC=$(date -u +%FT%TZ); row "$1" "$BEGAN_UTC" "" started ""; echo "BEGIN $1 $BEGAN_UTC"; } # written at once, so that it is known where a run was cut off
took() { local t=$(($(now) - $2)); echo "TIME $((t / 1000)).$((t % 1000 / 100)) s  $1"; row "$1" "$(date -u -d "-$((t / 1000)) seconds" +%FT%TZ)" $t "${3:-ok}" "${4:-}"; } # took <what> <since> [result] [reason]

# What the phone says ends with a mark. Without it the line to the phone is broken, which is not the same as an empty answer.
lost() { echo "LOST $*" | tee -a out/lost >&2; }
sh_() { local o r; o=$(timeout "${T:-60}" adb shell "$1
echo; echo @\$?" 2>/dev/null); r=$?; o=${o//$'\r'/}
  case "${o##*$'\n'}" in @*) o=${o%$'\n'@*}; o=${o%$'\n'}; [ -n "$o" ] && printf '%s\n' "$o"; return 0;; esac
  lost "no answer from the phone ($r): ${1:0:80}"; return 1; }
ok() { echo "OK   $*"; }; bad() { echo "BAD  $*"; BAD=$((BAD + 1)); shot "bad-$BAD"; }
is() { if [ "$2" = "$3" ]; then ok "$1 ($2)"; else bad "$1: $2, expected $3"; fi; }
shot() { timeout 30 adb exec-out screencap -p > "out/$1.png" 2>/dev/null || true; }

# Nothing here waits for a fixed time when there is something to wait for, and nothing waits without an end.
until_() { # until_ <seconds> <command...> : on this computer
  local e=$(($(now) + $1 * 1000)); shift; until "$@"; do [ "$(now)" -gt $e ] && return 1; sleep 0.3; done; }
yes() { case "$1" in yes) return 0;; no) return 1;; *) lost "neither yes nor no"; return 1;; esac; }
on_phone() { # on_phone <seconds> <condition> : the phone looks for itself, which is faster than asking it over and over
  yes "$(T=$(($1 + 20)) sh_ "r=no; e=\$((SECONDS + $1)); while [ \$SECONDS -le \$e ]; do if $2; then r=yes; break; fi; sleep 0.2; done; echo \$r")"; } # by the clock: a sleeping phone is slow

# A window of Android itself about a program that does not answer lies over everything else, and a phone saved like that keeps it. Yes when there is none.
clear_() { case "$(sh_ "dumpsys window windows | grep -cE 'Application (Not Responding|Error)'")" in 0) return 0;; '') return 1;; *) echo "  a window of Android is in the way"; tap "Wait" || tap "Close app"; sleep 1; return 1;; esac; }
keep() { sh_ "am start-foreground-service -n $P/.Keep $*" >/dev/null; } # as the widget does it
nodes() { sh_ "pidof libnode.so" | tr -s ' \n' ' ' | sed 's/^ //; s/ $//'; }
door() { sh_ "cat $F/ready 2>/dev/null"; }
prefs() { sh_ "cat $D/shared_prefs/app.xml 2>/dev/null"; }
pref() { prefs | grep -oE "name=\"$1\">[^<]*" | cut -d'>' -f2; }
answers() { local p; p=$(door); [[ "$p" =~ ^[0-9]+$ ]] || return 1; adb forward tcp:9001 "tcp:$p" >/dev/null; [ "$(curl -s -m 5 -o /dev/null -w '%{http_code}' http://127.0.0.1:9001/)" = 401 ]; }
up() { # up <seconds> [pid that must not be it] : one SillyTavern, and its door is locked. When it has come and gone, or never comes (APPEAR seconds), that is the answer.
  local e r; e=$(($(now) + $1 * 1000))
  r=$(T=$(($1 + 20)) sh_ "seen=0; gone=0; r=late; s=\$SECONDS; while [ \$((SECONDS - s)) -le $1 ]; do n=\$(pidof libnode.so)
    if [ -n \"\$n\" ] && [ \"\$n\" != '${2:-none}' ] && [ \"\${n#* }\" = \"\$n\" ]; then seen=1; gone=0; grep -qE '^[0-9]+\$' $F/ready 2>/dev/null && { r=yes; break; }
    elif [ \$seen = 1 ]; then gone=\$((gone+1)); [ \$gone -gt 50 ] && { r=ended; break; }
    elif [ \$((SECONDS - s)) -gt ${APPEAR:-45} ]; then r=never; break; fi
    sleep 0.2; done; echo \$r")
  [ "$r" = yes ] && until_ $(((e - $(now)) / 1000 + 1)) answers && return 0
  echo "  not up (${r:-no answer}): node '$(nodes)' door '$(door)'"; return 1; }
down() { # down <seconds> <pid> : until the system has cleared it away completely
  local s; s=$(now); on_phone "$1" "[ ! -d /proc/$2 ]" && { MS=$(($(now) - s)); return 0; }
  echo "  $(sh_ "grep -E '^(Name|State|PPid|SigPnd|ShdPnd)' /proc/$2/status" | tr '\n\t' '  ')"; return 1; }
stays() { # stays <seconds> <pid, or nothing> : for that long there is this one and no other. Says no at once when it is not so.
  yes "$(T=$(($1 + 20)) sh_ "r=yes; e=\$((SECONDS + $1)); while [ \$SECONDS -le \$e ]; do [ \"\$(pidof libnode.so)\" = '$2' ] || { r=no; break; }; sleep 0.2; done; echo \$r")"; }
lives() { if stays "$1" "$2"; then ok "$3"; else bad "$3: node '$(nodes)', expected '$2'"; fi; }
twice() { [ $((BAD - $1)) -ge 2 ] && echo "  the same went wrong twice: no more rounds"; } # twice <BAD before the rounds>

dump() { timeout 60 adb shell 'rm -f /sdcard/u.xml; uiautomator dump /sdcard/u.xml >/dev/null 2>&1; cat /sdcard/u.xml 2>/dev/null' > u.xml; } # nothing while the screen keeps moving, never the one from before
tap() { local xy; dump; xy=$(python3 -I tools/at.py u.xml "$1") && sh_ "input tap $xy"; } # by a text on the screen
texts() { dump; grep -oE ' (text|content-desc)="[^"]+"' u.xml | sort -u | tr '\n' ' '; }
page() { # page <..> : asks the page of our app. Others, such as Google's, have a WebView too, so it goes by the number of our process
  local s; s=$(sh_ "pidof $P" | tr -dc '0-9 ' | cut -d' ' -f1); [ -n "$s" ] || return 1; s=webview_devtools_remote_$s
  sh_ "grep -qE '$s\$' /proc/net/unix && echo yes" | grep -q yes && adb forward tcp:9333 "localabstract:$s" >/dev/null && timeout 45 node tools/page.cjs "$@"; }
js() { page st "$1"; }
js_is() { [ "$(SLOW=6 page "$1" "$2" 2>/dev/null)" = "$3" ]; } # a page that is just being opened may never answer, so it is asked again soon
stuck() { # what an installation that does not get on is waiting for
  local p; p=$(sh_ "pidof $P"); echo "== stuck: process $p"
  sh_ "du -s $F/incoming; sleep 5; du -s $F/incoming; cat $F/log.txt; cat /proc/net/tcp /proc/net/tcp6 | grep -iE ':01BB' | cut -c1-120; ping -c 2 -W 3 codeload.github.com | tail -3; ping -c 1 -W 3 10.0.2.2 | tail -2"
  T=40 sh_ "debuggerd -j $p" | grep -E "^\"|^  at (java.net|com.android.okhttp|com.android.org.conscrypt|io.github|libcore.io)" | grep -B1 -A24 -E "^\"(pool|Thread)" | cut -c1-150 | head -80
  curl -s -o /dev/null -m 30 -w 'the computer itself: %{http_code} after %{time_total} s\n' https://codeload.github.com/SillyTavern/SillyTavern/zip/refs/tags/1.20.1; }
install() { # install <apk> [more for adb] : an app from before may still be there, so its success counts and not the version alone
  local o; o=$(timeout 120 adb install -r -g ${2:-} "$1" 2>&1) && [[ "$o" == *Success* ]] && { echo "installed $(basename "$1")"; return 0; }
  bad "not installed: $1: $(echo "$o" | tail -1)"; echo "install $1" >> out/lost; return 1; }
drive() { # drive <apk> <ways> [more] : the ways of Drive.java, inside the app
  install "out/$1.apk" || return 1; T=${T:-300} sh_ "am instrument -w -e only $2 ${3:-} $P/.Drive" | tee out/drive.txt | grep -v '^$'
  grep -q '^wrong: 0' out/drive.txt || bad "$2"; }
