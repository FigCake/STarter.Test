# The sync with a PC that begins by itself: a real launcher with a real SillyTavern on this computer, and the app on the phone. Pairing with the PC's code instead of the camera.
W=$(mktemp -d); R=$W/pc; mkdir -p "$R"; chmod +x apk/launcher; PCD=$R/data/default-user; PHD=$F/data/default-user; C='chats/하린/sync.jsonl'
pc() { python3 -I tools/pc.py "$R" "$@"; }
line() { echo "{\"name\":\"user\",\"is_user\":true,\"send_date\":\"$(date -u +%FT%TZ)\",\"mes\":\"$1\",\"extra\":{}}"; }
# SillyTavern leaves out the newline at the end
add_pc() { line "$1" >> "$PCD/$C"; }
add_ph() { line "$1" > out/line.txt; adb push out/line.txt /data/local/tmp/line.txt >/dev/null 2>&1; sh_ "[ -z \"\$(tail -c1 '$PHD/$C')\" ] || echo >> '$PHD/$C'; cat /data/local/tmp/line.txt >> '$PHD/$C'; rm /data/local/tmp/line.txt"; }
on_pc() { grep -q "$1" "$PCD/$C"; }; on_ph() { sh_ "grep -c '$1' '$PHD/$C'" | grep -qx 1; }
notes() { sh_ "dumpsys notification --noredact" | grep -E "android.(big)?[tT]ext=" | grep "$1" | head -1; }
known() { echo "  $1: $(date -u +%T) phone $(sh_ "cat $F/launcher.json" | tr -d '\n\t ' | grep -oE '"(autoSync|synced)":(true|false|\{[^}]*\})' | tr '\n' ' ') / its log: $(sh_ "tail -4 $F/helper.txt" 2>/dev/null | cut -c1-300 | tr '\n' '|') / PC $(pc say)"; }
gone_() { sh_ "ps -A | grep -c libstarter.so" | grep -qx 0; }
wake_() { sh_ "am start -n $P/.MainActivity" >/dev/null; }
again() { keep -a stop; until_ 40 eval '[ -z "$(nodes)" ]' || bad "it does not end"; keep; up 120 || bad "SillyTavern is off"; }
./apk/launcher -root "$R" -window=false > "$W/out.txt" 2>&1 & LP=$!
s0=$(now); until_ 20 test -f "$R/panel.json" && pc install && until_ 240 pc running && ok "SillyTavern runs on the PC" || { bad "no PC"; cat "$W/out.txt"; pc say; }; took "the PC" "$s0"
sh_ "pm grant $P android.permission.POST_NOTIFICATIONS; dumpsys connectivity | grep -m1 -oE 'NOT_METERED'"
mkdir -p "$PCD/chats/하린" "$PCD/worlds"; echo '{"chat_metadata":{"integrity":"sync-1"},"user_name":"user","character_name":"하린"}' > "$PCD/$C"; add_pc "first"; cp "$PCD/characters/default_Seraphina.png" "$PCD/characters/하린.png"
pc pair-open; until_ 10 pc code out/code.txt || bad "no code"; adb push out/code.txt /data/local/tmp/code.txt >/dev/null; sh_ "cat /data/local/tmp/code.txt > $F/code.txt; rm /data/local/tmp/code.txt; chown \$(stat -c %u:%g $F) $F/code.txt; restorecon $F/code.txt"; rm out/code.txt
(until_ 90 pc accept) & A=$!; drive drive real-pair; wait $A || bad "the PC was not asked"; sh_ "rm -f $F/code.txt"
if on_ph first; then ok "the first sync, by hand"
  # when SillyTavern starts, and the user is not there
  add_pc "fromthepc"; sh_ "echo '{\"entries\":{}}' > '$PHD/worlds/fromthephone.json'; chown \$(stat -c %u:%g $PHD/worlds) '$PHD/worlds/fromthephone.json'; restorecon '$PHD/worlds/fromthephone.json'"
  again; t0=$(now); until_ 90 on_ph fromthepc && ok "to the phone by itself" || { bad "not on the phone"; sh_ "cat $F/launcher.json; cat $F/helper.txt; tail -5 $F/log.txt" | sed -E 's/[A-Za-z0-9+\/=]{30,}/.../g'; }; took "until it is there" "$t0"
  until_ 20 test -f "$PCD/worlds/fromthephone.json" && ok "and to the PC" || bad "not on the PC"; until_ 20 gone_ && ok "the helper has ended" || bad "the helper goes on"
  # never under the eyes of the user, but a minute after they go
  wake_; until_ 90 js_is st 'String(document.title==="SillyTavern"&&SillyTavern.getContext().characters.length>0)' true || bad "no page"; sleep 5; add_pc "whilelooking"; sleep 75; on_ph whilelooking && bad "under the eyes of the user" || ok "nothing while the user looks"
  js 'window.old_=1;"ok"' >/dev/null; sh_ "input keyevent HOME"; t0=$(now); until_ 120 on_ph whilelooking && ok "after they have gone" || bad "not after they have gone"; took "after leaving" "$t0"
  wake_; until_ 60 js_is st 'String(!window.old_&&document.title==="SillyTavern")' true && ok "the page is a new one that knows of it" || bad "still the old page"; sleep 3; shot look-sync-page
  known "after leaving"
  # both sides: it waits for the user
  [ -z "$(notes 다르게)" ] && ok "no note until now" || bad "a note too early: $(notes 다르게)"
  add_pc "pcside"; add_ph "phoneside"; before=$(sh_ "sha256sum '$PHD/$C'"); sh_ "input keyevent HOME"; again; until_ 120 eval '[ -n "$(notes 다르게)" ]' && ok "a note: $(notes 다르게 | cut -c1-200)" || { bad "no note"; tail -15 "$R"/launcher.log "$R"/logs/*.txt "$W/out.txt" 2>/dev/null | cut -c1-300; sh_ "dumpsys notification --noredact" | grep -E "pkg=$P|NotificationChannel.*(sync|backup)" | cut -c1-200 | head; }; known "with both"
  is "nothing was replaced" "$(sh_ "sha256sum '$PHD/$C'")" "$before"; on_pc phoneside && bad "the PC's was replaced" || ok "nor on the PC"
  sh_ "cmd statusbar expand-notifications"; sleep 2; shot look-sync-note; dump; tap "PC와 동기화" || bad "the note is not there to press"; sleep 6; shot look-sync-screen
  is "it opens the right screen" "$(page own 'String(document.querySelector("#x-synced").checkVisibility()&&S.link.synced.later)')" 1; page own 'act("sync-check").then(()=>"")' >/dev/null; until_ 40 js_is own 'String(!!S.plan&&!S.busy)' true; is "it is this chat" "$(page own 'S.plan.changes.filter(c=>c.to==="ask").map(c=>c.key).join()')" "$C"; page own 'act("sync-cancel").then(()=>"")' >/dev/null; sh_ "input keyevent BACK; input keyevent HOME"
  # the PC is off: no word about it
  pc quit; wait $LP; LP=; again; sleep 25; is "no word when the PC is off" "$(sh_ "dumpsys notification --noredact" | grep -E 'android.text=' | grep -cE '연결|찾')" 0
else bad "the first sync did not bring the chat"; fi
[ -n "$LP" ] && { pc quit; wait $LP; }; rm -rf "$W"; sh_ "rm -rf '$PHD/chats/하린/sync.jsonl' $F/sync.json $F/launcher.json $F/launcher.json.bak; logcat -d -b crash | tail -20"
