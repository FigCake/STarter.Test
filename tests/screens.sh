C="$F/data/default-user/chats/하린"; Z=/data/media/0/Download
own() { page own "$1"; }; own_is() { js_is own "$1" "$2"; }
write() { sh_ "mkdir -p '$C' && printf '%s' '$1' > '$C/1.jsonl' && chown -R \$(stat -c %u:%g $F) '$C' && restorecon -R '$C'"; }
write "before the backup"; sh_ "rm -f $Z/*.zip; am start -n $P/.FilesActivity" >/dev/null
if until_ 60 own_is 'String(!!document.querySelector("#b-make")&&!document.querySelector("#b-make").disabled)' true; then ok "the screen is there"; shot screens
  own 'document.querySelector("#b-make").textContent'; own 'document.querySelector("#b-make").click()' >/dev/null
  until_ 60 tap "SAVE" || { bad "the phone does not ask where to"; texts; }
  whole() { adb pull "$(sh_ "ls $Z/*.zip | head -1")" out/backup.zip >/dev/null 2>&1 && python3 -I -m zipfile -t out/backup.zip >/dev/null 2>&1; }
  until_ 60 whole && ok "a whole file in the downloads: $(sh_ "ls $Z")" || bad "no whole file"
  is "with the chat in it" "$(unzip -p out/backup.zip 'default-user/chats/*/1.jsonl')" "before the backup"
  write "after the backup"
  own 'document.querySelector("#b-add").click()' >/dev/null
  picker() { sh_ "dumpsys window | grep -m1 mCurrentFocus" | grep -q documentsui; }; chosen() { ! picker || { tap "$(sh_ "basename $Z/*.zip")"; sleep 1; ! picker; }; } # the same name is on our own screen
  until_ 30 picker || bad "the phone does not ask which file"
  until_ 40 chosen || { bad "the file cannot be chosen"; texts; }
  all_() { own_is 'String([...document.querySelectorAll("#u-acts button")].some(b=>b.checkVisibility()&&!b.disabled&&b.textContent.includes("복원")))' true; }
  until_ 60 all_ && ok "what is in it is shown" || bad "it is not opened"; shot screens-box
  own '(()=>{const b=[...document.querySelectorAll("#u-acts button")].find(x=>x.textContent.includes("복원"));b.click();return b.textContent})()'
  until_ 10 own_is 'String(document.querySelector("#ask").open)' true; own '(()=>{const b=document.querySelector("#ask-ok");b.click();return b.textContent})()'
  back() { [ "$(sh_ "cat '$C/1.jsonl'")" = "before the backup" ]; }
  until_ 120 back && ok "the chat is back" || bad "not restored: $(sh_ "cat '$C/1.jsonl'")"
  up 90 && ok "SillyTavern is on again" || bad "off after the restore"; is "nothing is left over" "$(sh_ "ls -d $F/data.old $F/data.new 2>/dev/null")" ""
else bad "no screen"; own '1'; fi
