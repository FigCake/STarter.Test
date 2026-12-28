sh_ "am force-stop $P"; . tests/chat.sh; p0=$(grep -c "POST.*chat" out/ai.txt)
js '(()=>{const t=document.querySelector("#send_textarea");t.value="long";t.dispatchEvent(new Event("input",{bubbles:true}));document.querySelector("#send_but").click();return "sent"})()'
until_ 15 said "POST.*chat" "$p0" || bad "the long one is not on its way"
sh_ "svc power stayon false; input keyevent 223"
on_phone 75 "dumpsys notification --noredact | grep -q 'android.title=String (Seraphina)'" && ok "told of the reply" || { bad "no notification"; cat out/ai.txt; sh_ "dumpsys notification --noredact | grep -E 'android.title|android.text' | sort -u | head -8"; }
sh_ "dumpsys power | grep mWakefulness="; n=$(nodes); sh_ "dumpsys battery unplug; dumpsys deviceidle enable >/dev/null; dumpsys deviceidle force-idle; dumpsys deviceidle get deep"
lives 240 "$n" "the same node after 4 minutes of deep sleep"; up 20 && ok "answers" || bad "asleep"
sh_ "dumpsys deviceidle unforce >/dev/null; dumpsys battery reset; input keyevent 224; wm dismiss-keyguard; svc power stayon true"
until_ 30 js_is st 'String(/part 30/.test((SillyTavern.getContext().chat.at(-1)||{}).mes))' true && ok "all of the reply is there" || bad "the reply is not whole"
