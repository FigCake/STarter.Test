s0=$(now)
sh_ "am start -n $P/.MainActivity" >/dev/null; s0=$(now)
have() { [ -n "$(pref current)" ]; }
if until_ 60 tap "설치하고 시작하기"; then
until_ 300 have; V=$(pref current); took "SillyTavern $V fetched and installed" "$s0"; s0=$(now)
if up 400; then ok "installed and started"; took "the first start" "$s0"; s0=$(now)
  until_ 90 js_is st 'String(document.title==="SillyTavern"&&SillyTavern.getContext().characters.length===1)' true && ok "SillyTavern is shown, with its character" || { bad "no page"; page st 1 >/dev/null; node tools/targets.cjs; sh_ "input tap 26 148"; sleep 2; shot bad-touched; node tools/targets.cjs; sh_ "cat /proc/net/unix | grep -o 'webview_devtools.*'; top -b -n1 -m 6 | tail -6; logcat -d | grep -iE 'chromium|devtools' | tail -8 | cut -c1-220"; }
  took "until the page is there" "$s0"
  is "page files built" "$(sh_ "grep -c 'compiled.*successfully' $F/log.txt")" 1
else bad "first start"; sh_ "tail -40 $F/log.txt"; fi
else bad "no button"; texts; fi
