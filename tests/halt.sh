# The progress of a long backup and of a restore, and the button that ends them early, on the real screen over a SillyTavern that is open.
B=$F/backups; C="$F/data/default-user/chats/하린"
own() { page own "$1"; }; own_is() { js_is own "$1" "$2"; }
mine_() { sh_ "chown -R \$(stat -c %u:%g $F) $F/data $B; restorecon -R $F/data $B"; }
write() { sh_ "mkdir -p '$C' $B && printf '%s' '$1' > '$C/1.jsonl'"; mine_; }
idle_() { own_is 'String(!S.busy)' true; }
# The page itself looks out for the moment and presses at once: a fast computer needs less than a second for some of these steps, and asking from outside takes as long.
early() { own '(async()=>{const e=Date.now()+30000;while(Date.now()<e){await poll();const b=document.querySelector("#halt"),s=stepNow();if(S.busy&&/'"$1"'/.test(S.step||"")&&b.checkVisibility()&&/[0-9]%/.test(s)){b.click();return s+" > "+b.textContent}await new Promise(r=>setTimeout(r,5))}return "NEVER "+stepNow()+" "+(S.notice||"")})()'; }
pressed() { P_=$(early "$1"); case "$P_" in *%*" > "?*) ok "$2: $P_";; *) bad "$2: $P_";; esac; }
left() { sh_ "ls -d $F/data.old $F/data.new $B/*.part $B/*before-restore* $F/out/* 2>/dev/null"; }
says() { own 'String(S.notice||"")'; }
sh_ "rm -rf $B/*"; write "in the backup"; sh_ "dd if=/dev/urandom of=$F/data/default-user/files/big.bin bs=1048576 count=400 2>/dev/null || { mkdir -p $F/data/default-user/files; dd if=/dev/urandom of=$F/data/default-user/files/big.bin bs=1048576 count=400 2>/dev/null; }; mkdir -p $F/data/default-user/files/many; cd $F/data/default-user/files/many; head -c 8000000 /dev/urandom | split -a 4 -b 1024 -"; mine_
sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; n0=$(nodes); sh_ "am start -n $P/.FilesActivity" >/dev/null
if until_ 60 own_is 'String(!!document.querySelector("#b-make")&&!document.querySelector("#b-make").disabled)' true; then
  own 'document.querySelector("#b-make").click()' >/dev/null; pressed "데이터 백업" "a backup shows how far it is, and can be ended"; shot halt-backup
  until_ 20 idle_ && ok "it ends" || bad "it goes on"; echo "  $(says)"; is "nothing is left of it" "$(left)" ""; is "SillyTavern was not touched" "$(nodes)" "$n0"
  own 'document.querySelector("#b-make").click()' >/dev/null; whole() { sh_ "ls $F/out/*.zip 2>/dev/null" | grep -q zip; }; s=$(now); until_ 180 whole && ok "the next one goes to its end" || bad "no backup: $(own 'stepNow()')"; took "a backup of 400 MB" "$s"
  Z=20260101-000000-manual.zip; sh_ "cp $F/out/*.zip $B/$Z"; until_ 20 tap "SAVE" || sh_ "input keyevent BACK"; sleep 3; until_ 30 idle_; mine_; sh_ "rm -f $F/out/*"; write "after the backup"
  restore() { own "act('backup-restore',{id:'$Z'}).then(()=>'asked')" >/dev/null; }
  same() { is "$1" "$(sh_ "cat '$C/1.jsonl'")" "after the backup"; }
  restore; pressed "데이터 백업" "a restore shows how far it is"; shot halt-restore
  until_ 60 idle_ || bad "it goes on"; echo "  $(says)"; same "ended while it saves what is there"; is "nothing is left of it" "$(left)" ""; up 90 && ok "SillyTavern is there" || bad "SillyTavern is off"
  restore; pressed "압축" "it can still be ended while it unpacks"; shot halt-unpack
  until_ 60 idle_ || bad "it goes on"; echo "  $(says)"; same "ended while it unpacks"; is "nothing is left of it" "$(left)" ""; up 90 && ok "SillyTavern is there" || bad "SillyTavern is off"
  s=$(now); restore; back() { [ "$(sh_ "cat '$C/1.jsonl'")" = "in the backup" ]; }; until_ 240 back && ok "to its end, the old chat is back" || bad "not restored: $(own 'stepNow()+" "+S.notice')"; until_ 60 idle_; took "a restore of 400 MB" "$s"; up 90 && ok "SillyTavern is on again" || bad "off after the restore"
  is "the big file is whole" "$(sh_ "stat -c %s $F/data/default-user/files/big.bin")" 419430400; echo "  $(says)"; is "nothing half is left" "$(sh_ "ls -d $F/data.old $F/data.new $B/*.part 2>/dev/null")" ""
else bad "no screen"; own '1'; fi
sh_ "rm -rf $F/data/default-user/files/big.bin $F/data/default-user/files/many $B/*; logcat -d -b crash | tail -20"
