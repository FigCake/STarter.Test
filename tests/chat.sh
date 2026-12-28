adb reverse tcp:8000 tcp:8000 >/dev/null; pgrep -f 'node ai.cjs' >/dev/null || { node ai.cjs > out/ai.txt 2>&1 & }
idle() { js_is st 'String(typeof SillyTavern!=="undefined"&&SillyTavern.getContext().characters.length>0&&!document.querySelector("#preloader")&&getComputedStyle(document.querySelector("#mes_stop")).display==="none")' true; }
said() { [ "$(grep -c "$1" out/ai.txt)" -gt "$2" ]; } # said <what> <how often before> : by the stand-in for the AI
sh_ "am start -n $P/.MainActivity" >/dev/null; until_ 60 idle || bad "no page"
sleep 0.5; a0=$(grep -c answered out/ai.txt); js "$(cat chat.js)"
until_ 40 said answered "$a0" && until_ 15 idle && js_is st 'String(/part 3/.test((SillyTavern.getContext().chat.at(-1)||{}).mes))' true && ok "an answer" || { bad "no answer"; js 'JSON.stringify(SillyTavern.getContext().chat.slice(-2).map(m=>[m.name,m.mes.slice(0,60)]))'; cat out/ai.txt; }
