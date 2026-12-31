# The automatic backups: the folder that the user picks on the phone's own screen, a note three days before old ones go, and one when the folder is away. All of it while the user looks at something else.
B=$F/backups; X=/data/media/0/A-STarter; L=$F/launcher.json; N="실리태번 백업 "
own() { page own "$1"; }; own_is() { js_is own "$1" "$2"; }
mine_() { sh_ "chown -R \$(stat -c %u:%g $F) $B $L; restorecon -R $B $L"; }
set_() { sh_ "cat $L" > out/l.json; python3 -I -c 'import json,sys,time
p=sys.argv[1]; s=json.load(open(p)); exec(sys.argv[2]); json.dump(s,open(p,"w"))' out/l.json "$1" && adb push out/l.json /data/local/tmp/l.json >/dev/null 2>&1 && sh_ "cat /data/local/tmp/l.json > $L; rm /data/local/tmp/l.json"; }
get() { sh_ "cat $L" | python3 -I -c 'import json,sys; s=json.load(sys.stdin); print(eval(sys.argv[1]))' "$1"; }
autos() { sh_ "ls '$1' | grep -c -- '-auto.zip\$'"; }
notes() { sh_ "dumpsys notification --noredact" | grep -E "android.(big)?[tT]ext=" | grep "$1" | head -1; }
again() { keep -a stop; until_ 40 eval '[ -z "$(nodes)" ]' || bad "it does not end"; keep; up 120 || bad "SillyTavern is off"; sh_ "am start -n $P/.MainActivity; sleep 3; input keyevent HOME" >/dev/null; } # and the user looks at something else
away_() { sh_ "ps -A | grep -c libstarter.so" | grep -qx 0; }
sh_ "pm grant $P android.permission.POST_NOTIFICATIONS; rm -rf $B/* $X; mkdir -p $X; chown media_rw:media_rw $X; chmod 2770 $X; restorecon -R $X; am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; n0=$(nodes)
sh_ "am start -n $P/.FilesActivity" >/dev/null
if until_ 60 own_is 'String(!!document.querySelector("#b-plan button")&&!S.busy)' true; then
  is "off at first" "$(own 'document.querySelector("#b-plan [aria-pressed=true]").textContent+" "+S.backupDays')" "안 함 0"; shot timed-off
  own 'document.querySelectorAll("#b-plan button")[2].click()' >/dev/null; until_ 10 own_is 'String(S.backupDays)' 7 && ok "once a week" || bad "not switched on"
  own 'document.querySelector("#b-alsos button").click()' >/dev/null
  picker() { sh_ "dumpsys window | grep -m1 mCurrentFocus" | grep -q documentsui; }; until_ 30 picker && ok "the phone asks which folder" || bad "the phone does not ask"
  inside() { dump; grep -q 'text="A-STarter"' u.xml && { tap "A-STarter"; sleep 1; dump; }; grep -qi 'text="use this folder"' u.xml && ! grep -qi "can.t use this folder" u.xml; }
  shot timed-picker; until_ 40 inside || { tap "Show roots"; sleep 2; shot timed-roots; tap "Android SDK built for x86_64" || tap "sdk_gphone64_x86_64" || echo "  $(texts)"; sleep 2; until_ 20 inside || { bad "the folder cannot be opened"; texts; }; }
  shot timed-folder; tap "USE THIS FOLDER" || tap "Use this folder"; until_ 15 eval 'tap "ALLOW" || tap "Allow"' || { bad "the phone does not ask for the right"; texts; }
  until_ 20 eval '! picker' ; whole() { [ "$(autos $X)" = 1 ]; }; until_ 60 whole && ok "one there at once: $(sh_ "ls $X")" || bad "none there: $(sh_ "ls $X $B"; get 's.get("missed")') $(own 'String(S.error||S.notice)')"
  until_ 20 own_is 'String(!S.busy)' true; is "the same one is here" "$(sh_ "cat $B/*-auto.zip | sha256sum")" "$(sh_ "cat $X/*-auto.zip | sha256sum")"; is "nothing half" "$(sh_ "ls $X $B | grep -c part")" 0
  rm -rf out/there; timeout 60 adb pull "$X/" out/there >/dev/null 2>&1; timeout 60 python3 -I -m zipfile -t "$(ls out/there/*.zip | head -1)" >/dev/null 2>&1 && ok "it is a whole zip file" || bad "not whole"; rm -rf out/there
  echo "  $(own 'document.querySelector("#b-where").textContent')"; own 'refresh()' >/dev/null; sleep 1; shot timed-on; is "SillyTavern was not touched" "$(nodes)" "$n0"
  own "act('backup-age',{on:true}).then(()=>act('backup-age',{target:'also',on:true})).then(()=>'long')" >/dev/null; until_ 10 own_is 'String(S.keepLong&&S.alsoOld)' true || bad "not for three months"
  o1="$(date -u -d '-120 days' +%Y%m%d-%H%M%S)-auto.zip"; o2="$(date -u -d '-130 days' +%Y%m%d-%H%M%S)-auto.zip"
  sh_ "input keyevent BACK; sleep 1; input keyevent BACK"; until_ 30 away_ || echo "  the helper is still there"
  sh_ "cp $B/*-auto.zip /data/local/tmp/a.zip; cp /data/local/tmp/a.zip $B/$o1; cp /data/local/tmp/a.zip '$X/$N$o2'; chown media_rw:media_rw $X/*; chmod 660 $X/*; restorecon -R $X; rm /data/local/tmp/a.zip"; mine_
  again; t0=$(now); until_ 120 eval '[ -n "$(notes 삭제돼요)" ]' && ok "a note, with the app out of sight: $(notes 삭제돼요 | cut -c1-200)" || bad "no note"; took "until the note" "$t0"
  sh_ "cmd statusbar expand-notifications"; sleep 2; shot timed-note; sh_ "cmd statusbar collapse"; until_ 20 away_ && ok "the helper has ended" || bad "the helper goes on"
  is "both are to go" "$(get 'len(s["going"])')" 2; is "in three days" "$(get '[round((g["at"]-__import__("time").time())/3600) for g in s["going"]]')" "[72, 72]"
  is "nothing is gone yet" "$(autos $B) $(autos $X)" "2 2"
  set_ 'for g in s["going"]: g["at"]=int(time.time())-60'; mine_; again
  gone() { [ "$(autos $B) $(autos $X)" = "1 1" ]; }; until_ 120 gone && ok "they have gone after that time" || bad "still there: $(sh_ "ls $B $X")"
  sh_ "ls $B/$o1 '$X/$N$o2' 2>/dev/null" | grep -q . && bad "the wrong ones went" || ok "the latest ones stay"
  # The folder is away when the next one is due.
  until_ 20 away_; was_=$(sh_ "ls $B"); sh_ "mv $B/$was_ $B/$(date -u -d '-9 days' +%Y%m%d-%H%M%S)-auto.zip; mv $X $X-away; touch $F/data/default-user/settings.json"; mine_; again
  until_ 120 eval '[ -n "$(notes 폴더)" ]' && ok "a note that it is not there: $(notes 폴더 | cut -c1-200)" || bad "no note about the folder: $(get 's.get("missed")')"; is "the one in the app was made" "$(autos $B)" 2
  sh_ "am start -n $P/.FilesActivity" >/dev/null; until_ 40 own_is 'String(document.querySelector("#b-missed").checkVisibility())' true && ok "the screen says so too" || bad "nothing on the screen"; shot timed-missed; sh_ "input keyevent BACK"
else bad "no screen"; own '1'; fi
sh_ "rm -rf $B/* $X $X-away $L $L.bak; logcat -d -b crash | tail -20"
