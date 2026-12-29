# The buttons of a build that may change extensions, pressed on the real screen over a SillyTavern that is open: update, install without the
# internet, again with it. Then SillyTavern's page has what is new.
U="$F/data/default-user"; X=$U/extensions; G=https://github.com/SillyTavern; rm -rf out/ext; mkdir -p out/ext
for i in 1 2 3; do timeout 60 git clone -q $G/Extension-Notebook out/ext/$i && break; rm -rf out/ext/$i; done
g=$(ls -d out/ext/[123] | head -1); cd out/ext; mv "$(basename "$g")" Look-Behind; new=$(git -C Look-Behind rev-parse HEAD); git -C Look-Behind reset -q --hard HEAD~1; cp -r Look-Behind Look-Edited; echo '// mine' >> Look-Edited/manifest.json; tar -cf ../ext.tar Look-*; cd ../..
install out/drive.apk; adb push out/ext.tar /data/local/tmp/ext.tar >/dev/null
sh_ "am force-stop $P; rm -rf $X/Look-* $X/Extension-*; mkdir -p $X && cd $X && tar -xf /data/local/tmp/ext.tar && chown -R \$(stat -c %u:%g $F) $X && restorecon -R $X"
own() { page own "$1"; }; own_is() { js_is own "$1" "$2"; }
idle_() { own_is 'String(!S.busy&&!S.looking&&!was)' true; }
press() { own "(()=>{const b=$1;if(!b||!b.checkVisibility()||b.disabled)return 'NOT THERE';b.click();return b.textContent})()"; }
sum() { own 'document.querySelector("#f-done").checkVisibility()?document.querySelector("#f-done > p").textContent:"none"'; }
all_() { own 'document.querySelector("#f-done").innerText.replace(/\n+/g," | ")'; }
head_() { sh_ "cat $X/$1/.git/refs/heads/* 2>/dev/null | head -1"; }
has() { js_is st "String(!!document.querySelector('script[src*=\"$1\"]'))" true; }
sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; until_ 90 has Look-Behind && ok "SillyTavern's page is open, with the old one in it" || bad "no page"; n0=$(nodes)
sh_ "am start -f 0x18000000 -n $P/.FilesActivity --es what ext" >/dev/null
if until_ 60 own_is 'String(document.querySelectorAll("#f-list .item").length>=3)' true; then
  own_is 'String(!document.querySelector("#f-renew").checkVisibility())' true && ok "nothing to update before a look" || bad "an update before a look"
  press 'document.querySelector("#f-look")'; until_ 120 own_is 'String(!S.busy&&document.querySelector("#f-renew").checkVisibility())' true || bad "no button for an update"; shot buttons-look
  press 'document.querySelector("#f-renew")'; until_ 120 own_is 'String(document.querySelector("#f-done").checkVisibility())' true; until_ 20 idle_
  is "updated" "$(sum)" "완료 1개"; all_; shot buttons-updated; is "it is the newest now" "$(head_ Look-Behind)" "$new"; is "the one changed by hand is as it was" "$(sh_ "tail -1 $X/Look-Edited/manifest.json")" "// mine"
  sh_ "svc wifi disable; svc data disable" >/dev/null; off_() { [ -z "$(sh_ "ping -c 1 -W 1 1.1.1.1 | grep ttl=; ip route get 8.8.8.8 2>/dev/null | grep ' dev '")" ]; }; until_ 40 off_ || echo "  the internet is not quite off"
  own "(()=>{const a=document.querySelector('#f-urls');a.value='$G/Extension-Objective\\n$G/Extension-Notebook\\n$G/Extension-Notebook/\\nnothing like that';a.oninput();return a.value})()"; press 'document.querySelector("#f-add")'
  until_ 10 own_is 'String(document.querySelector("#ask").open)' true || bad "it does not ask"; shot buttons-trust; press 'document.querySelector("#ask-ok")'
  until_ 120 own_is 'String(!S.busy&&document.querySelector("#f-done").checkVisibility()&&document.querySelectorAll("#f-done .item").length===3)' true
  is "without the internet" "$(sum)" "건너뜀 1개, 실패 2개, 중복 1개는 한 번만 했어요"; all_; shot buttons-failed; is "nothing half" "$(sh_ "ls $X | grep -c Extension-")" 0
  sh_ "svc wifi enable; svc data enable" >/dev/null; on_() { [ -n "$(sh_ "ip route get 8.8.8.8 2>/dev/null | grep ' dev '")" ]; }; until_ 60 on_; sleep 5
  press '[...document.querySelectorAll("#f-done button")].find(b=>b.textContent.includes("다시 하기"))'
  until_ 150 own_is 'String(!S.busy&&document.querySelector("#f-done").checkVisibility()&&document.querySelectorAll("#f-done .item").length===2)' true
  is "only those that failed, again" "$(sum)" "완료 2개"; all_; shot buttons-again
  is "both are there" "$(sh_ "ls -d $X/Extension-Objective/manifest.json $X/Extension-Notebook/manifest.json | wc -l")" 2
  has Extension-Objective && bad "the page was loaded again under the user's hands" || ok "SillyTavern's page waits for the user"
  press '[...document.querySelectorAll("#f-done button")].find(b=>b.textContent==="닫기")'; until_ 10 own_is 'String(document.querySelector("#f-done").checkVisibility())' false && ok "the result can be closed" || bad "the result stays"
  sh_ "input keyevent BACK" >/dev/null; both() { has Extension-Objective && has Extension-Notebook; }; until_ 90 both && ok "back in SillyTavern, they are loaded" || bad "not loaded in SillyTavern"; shot buttons-back
  is "it was never switched off" "$(nodes)" "$n0"
else bad "no list"; own 'document.body.innerText.slice(0,300)'; sh_ "logcat -d -t 80 | grep -i starter"; fi
is "nothing is left over" "$(sh_ "ls -d $F/extension-work $F/extension-recovery 2>/dev/null")" ""; sh_ "rm -rf $X/Look-* $X/Extension-*; logcat -d -b crash | tail -20"
