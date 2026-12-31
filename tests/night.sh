# The phone becomes dark and light again while the app is open: its own screens and the page follow, and the page is not loaded again. Then the microphone.
sees() { js_is "$1" 'String(matchMedia("(prefers-color-scheme: dark)").matches)' "$2"; }
shade() { adb exec-out screencap -p > out/shade.png 2>/dev/null; python3 -I tools/shade.py out/shade.png; } # how light the middle of the screen is, 0 to 255
darker() { [ "$(shade)" -lt 70 ]; }; lighter() { [ "$(shade)" -gt 170 ]; }
sh_ "cmd uimode night no; am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"
until_ 90 js_is st 'String(document.title==="SillyTavern"&&!document.querySelector("#preloader"))' true || bad "no page"
js 'window.old_=1;"ok"' >/dev/null; until_ 10 sees st false && ok "light" || bad "the page is dark on a light phone"
sh_ "cmd uimode night yes"; until_ 20 sees st true && ok "the open page hears that it is dark" || bad "the page does not hear it"; is "without being loaded again" "$(js 'String(window.old_)')" 1
sh_ "am start -n $P/.FilesActivity" >/dev/null; until_ 40 js_is own 'String(!!document.querySelector("#b-list")&&!S.busy)' true || bad "no screen of ours"; sees own true && darker && ok "our own screen is dark" || bad "our own screen is light ($(shade))"; shot look-files
sh_ "cmd uimode night no"; until_ 15 lighter && sees own false && ok "and light while it is open" || bad "it stays dark ($(shade))"; shot look-files-light
sh_ "cmd uimode night yes"; until_ 15 darker && ok "and dark again" || bad "it stays light ($(shade))"; sh_ "input keyevent BACK"; sleep 1
sh_ "input keyevent HOME; am start -a io.github.figcake.starter.SETTINGS -n $P/.MainActivity" >/dev/null; until_ 20 eval '[[ "$(texts)" == *테마* || "$(texts)" == *설정* ]]' || texts; darker && ok "the settings are dark" || bad "the settings are light ($(shade))"; shot look-settings
tap "설명: 보관함" || bad "no question mark"; sleep 1; [[ "$(texts)" == *정리해요* ]] && ok "what it is for" || { bad "the question mark says nothing"; texts; }; shot look-why; sh_ "input keyevent BACK"; sleep 1; [[ "$(texts)" == *"앱 설정"* && "$(texts)" != *정리해요* ]] && ok "only the words go away" || bad "the words stay, or the screen is gone"; sh_ "input keyevent BACK"
# the microphone: Android asks once, a camera is never given. Android ends the app when a permission is taken away
wants() { js "window.mic_='';navigator.mediaDevices.getUserMedia($1).then(s=>{window.mic_='yes '+s.getAudioTracks().length;s.getTracks().forEach(t=>t.stop())},e=>window.mic_='no '+e.name);'ok'" >/dev/null; }; got() { js_is st 'window.mic_' "$1"; }
sh_ "pm revoke $P android.permission.RECORD_AUDIO" >/dev/null; sleep 3; sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; until_ 60 js_is st 'String(document.title==="SillyTavern")' true || bad "the page is gone"
wants '{video:true}'; until_ 15 got "no NotAllowedError" && ok "no camera" || bad "the camera: $(js 'window.mic_')"
wants '{audio:true}'; until_ 15 eval '[[ "$(texts)" == *"record audio"* ]]' && ok "Android asks" || { bad "nobody asks"; texts; }; shot look-mic
tap "While using the app" || bad "no such button"; until_ 15 got "yes 1" && ok "the page hears" || bad "the microphone: $(js 'window.mic_')"
wants '{audio:true}'; until_ 15 got "yes 1" && ok "not asked again" || bad "the second time: $(js 'window.mic_')"
sh_ "pm revoke $P android.permission.RECORD_AUDIO" >/dev/null; sleep 3; sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; until_ 60 js_is st 'String(document.title==="SillyTavern")' true; wants '{audio:true}'; until_ 15 eval 'tap "Don’t allow" || tap "Don'"'"'t allow"' || { bad "no button to refuse"; texts; }; until_ 15 got "no NotAllowedError" && ok "a no stays a no" || bad "after a no: $(js 'window.mic_')"
# the start page
keep -a stop; until_ 40 eval '[ -z "$(nodes)" ]' || bad "it does not end"; sleep 2; darker && ok "the start page is dark" || bad "the start page is light ($(shade))"; shot look-front
sh_ "cmd uimode night no"; until_ 10 lighter && ok "and light" || bad "the start page stays dark ($(shade))"; shot look-front-light; sh_ "input keyevent HOME; logcat -d -b crash | tail -20"
