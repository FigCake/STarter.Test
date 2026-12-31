# The widgets on the real home screen, put there with the button in the settings: a character, Timbre (a stand-in for it) and a small switch.
U="$F/data/default-user"; rm -rf out/w; C=default_Seraphina; mkdir -p out/w/extensions out/w/chats/$C; cp -r voice out/w/extensions/Voice
python3 -I - > out/w/chats/$C/widget.jsonl <<'PY'
import json
print(json.dumps({"user_name": "user", "character_name": "Seraphina", "create_date": "2026-01-01", "chat_metadata": {}}))
for i, (who, text) in enumerate([("Seraphina", '"첫 번째."'), ("user", "안녕"), ("Seraphina", '*웃는다.* "두 번째."'), ("user", "늦었지"), ("Seraphina", '*고개를 든다.*\n\n"오늘은 늦었네요. 기다렸어요."\n\n*차를 따른다.*')]):
    print(json.dumps({"name": who, "is_user": who == "user", "is_system": False, "send_date": "2026-01-01T00:00:0%d.000Z" % i, "mes": text, "extra": {}}, ensure_ascii=False))
PY
sh_ "am force-stop $P; cmd uimode night no"; tar -C out/w -cf out/w.tar extensions chats; adb push out/w.tar /data/local/tmp/w.tar >/dev/null
sh_ "cd $U && tar -xf /data/local/tmp/w.tar && chown -R \$(stat -c %u:%g $F) extensions chats && restorecon -R extensions chats; rm /data/local/tmp/w.tar"; adb logcat -c
front() { sh_ "dumpsys activity activities | grep -m1 -E 'ResumedActivity'" | grep -q "$P"; }
home() { sh_ "input keyevent HOME"; sleep 1; }
settings() { sh_ "am start -a io.github.figcake.starter.SETTINGS -n $P/.MainActivity" >/dev/null; until_ 20 eval '[[ "$(texts)" == *"앱 설정"* ]]' || { bad "no settings"; texts; }; }
find_() { for i in 1 2 3 4; do [[ "$(texts)" == *"$1"* ]] && return 0; sh_ "input swipe 180 600 180 250 300"; sleep 1; done; return 1; }
put_() { settings; find_ "홈 화면에 위젯 추가"; tap "홈 화면에 위젯 추가" || bad "no button for widgets"; sleep 1; [ "$1" = 캐릭터 ] && shot look-choice; tap "$1" || { bad "no $1"; texts; }; until_ 40 eval '[[ "$(texts)" == *"Add to home"* ]]'; [ "$1" = 캐릭터 ] && shot look-pin; tap "Add to home screen" || { bad "the phone does not offer it"; texts; }; sleep 2; }
pages() { for i in 1 2 3 4; do [[ "$(texts)" == *"$1"* ]] && return 0; sh_ "input swipe 320 400 40 400 200"; sleep 1.5; done; home; [[ "$(texts)" == *"$1"* ]]; } # the home screen has several
sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; until_ 90 js_is st 'String(!!window.Timbre&&!!window.__starterVoice&&SillyTavern.getContext().characters.length>0)' true && ok "the stand-in is in the page" || bad "no page"
for k in 캐릭터 Timbre "작은 스위치"; do put_ "$k"; done
sh_ "dumpsys appwidget | grep -E 'provider=.*starter' | grep -oE 'Widget[A-Za-z\$]*' | sort | uniq -c"
[ "$(sh_ "dumpsys appwidget" | grep -cE "provider=.*starter.*Widget")" -ge 3 ] || { echo "the three are not there, so nothing more is tried"; sh_ "dumpsys appwidget" | grep -i starter | head; }
home; pages "기다렸어요" && ok "the last words of the character, and nothing but speech" || { bad "no words"; texts; }; [[ "$(texts)" == *차를* ]] && bad "more than what was said"; shot look-home1
pages "소리 내어 읽기" && ok "Timbre is on the home screen" || { bad "no Timbre"; texts; }; shot look-home2
# the buttons work behind the home screen. While the waves move there are no texts to be had from the phone, so the places of the buttons come first
spot() { python3 -I tools/at.py u.xml "$1"; }; moves() { adb exec-out screencap > a.raw; sleep 0.6; adb exec-out screencap > b.raw; [ -s a.raw ] && ! cmp -s a.raw b.raw; }; rests() { moves && return 1; [ -s b.raw ]; }
dump; play=$(spot "소리 내어 읽기"); back=$(spot "앞 메시지 읽기"); next=$(spot "다음 메시지 읽기"); echo "play $play, back $back, next $next"; until_ 10 rests && ok "the waves rest" || bad "something moves"
sh_ "input tap $play"; until_ 15 js_is st 'said_.join()' 4 && ok "the last message is read" || bad "nothing is read: $(js 'said_.join()+" "+SillyTavern.getContext().chat.length')"; front && bad "the app came to the front" || ok "and the home screen stays"
sh_ "touch $U/chats/$C/widget.jsonl" # SillyTavern has begun a chat of its own on the way to this one
until_ 10 moves && sleep 2 && until_ 5 moves && ok "the waves move" || bad "the widget does not know"; shot look-reading
sh_ "input tap $back"; until_ 10 js_is st 'said_.join()' 4,stop,2 && ok "the one before" || bad "before: $(js 'said_.join()')"; sh_ "input tap $next"; until_ 10 js_is st 'said_.join()' 4,stop,2,stop,4 && ok "and the next" || bad "next: $(js 'said_.join()')"
sh_ "input tap $play"; until_ 10 js_is st 'said_.at(-1)+Timbre.isSpeaking()' stopfalse && until_ 10 rests && until_ 20 eval '[[ "$(texts)" == *"소리 내어 읽기"* ]]' && ok "it stops" || bad "it goes on: $(js 'said_.join()')"
# without a page the app comes, opens the chat and reads. A forced stop would take the widgets out of use until the user opens the app
home; sh_ "kill -9 \$(pidof $P)"; until_ 20 eval '[ -z "$(nodes)" ]' || bad "SillyTavern goes on alone"; pages "소리 내어 읽기" || { bad "the widget is gone"; texts; }; tap "소리 내어 읽기"; up 120 || bad "SillyTavern does not start"; until_ 90 js_is st 'String(window.said_)' 4 && ok "from nothing it opens the chat and reads" || bad "not from nothing: $(js 'String(window.said_)+" "+SillyTavern.getContext().getCurrentChatId()')"
is "in the right chat" "$(js 'SillyTavern.getContext().getCurrentChatId()')" widget
# the small switch
js "Timbre.stop()" >/dev/null; home; until_ 10 rests || bad "the waves go on"; n=$(nodes); if pages "실리태번 끄기"; then ok "the small switch"; shot look-home3; tap "실리태번 끄기"; until_ 30 eval '[ -z "$(nodes)" ]' && ok "off" || bad "it does not go off"; front && bad "the app came to the front" || ok "without the app"; until_ 20 eval '[[ "$(texts)" == *"실리태번 켜기"* ]]' && tap "실리태번 켜기"; up 120 && ok "and on" || bad "it does not go on"; else bad "no small switch"; texts; fi
# the user wants no names there
settings; find_ "위젯에 최근 대화 표시"; tap "위젯에 최근 대화 표시"; sleep 2; home; x=; for i in 1 2 3; do x="$x $(texts)"; shot look-hidden$i; sh_ "input swipe 320 400 40 400 200"; sleep 1.5; done; [[ "$x" == *"숨겼어요"* || "$x" == *"실리태번 끄기"* ]] || bad "the widgets are not there"; [[ "$x" == *기다렸어요* || "$x" == *Seraphina* ]] && { bad "it still tells the name"; echo "$x"; } || ok "no name and no words any more"
# a character without pictures of expressions is taken out of its card
sh_ "mv $U/characters/Seraphina $U/characters/away"; s0=$(now)
settings; find_ "위젯에 최근 대화 표시"; tap "위젯에 최근 대화 표시"; home
made() { [ -n "$(sh_ "find /data/data/$P/cache/cut -name '*.png' -size +8k 2>/dev/null")" ]; }; until_ 100 made && ok "out of its picture, $((($(now) - s0) / 1000)) s" || { bad "still in its picture"; sh_ "ls -la /data/data/$P/cache/cut; logcat -d | grep STarter | tail -5"; }
sleep 3; pages "기다렸어요"; shot look-cut; [ -z "$(sh_ "ls /data/data/$P/cache/cut | grep model")" ] && ok "nothing is left behind" || bad "the model stays"; sh_ "mv $U/characters/away $U/characters/Seraphina"
sh_ "dumpsys appwidget | grep -iE 'options|sizes|OPTION'" | grep -i appWidget | cut -c1-600 | sort -u | head -8 # the sizes that the home screen tells
sh_ "rm -rf $U/extensions/Voice $U/chats/$C/widget.jsonl; logcat -d -b crash | tail -20"; adb logcat -d | grep -E "AppWidget|RemoteViews|$P" | grep -iE "exception|error|fail" | grep -v chromium | cut -c1-240 | tail -20
