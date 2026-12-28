# Three real extensions: one as new as it gets, one a version behind, one changed by hand. The screen only looks.
# A screen of its own (NEW_TASK, MULTIPLE_TASK): the one of an earlier test would only come to the front.
U="$F/data/default-user"; X=$U/extensions; URL=https://github.com/SillyTavern/Extension-Notebook; rm -rf out/ext; mkdir -p out/ext
for i in 1 2 3; do timeout 60 git clone -q $URL out/ext/$i && break; rm -rf out/ext/$i; done
g=$(ls -d out/ext/[123] | head -1); cd out/ext; mv "$(basename "$g")" Look-Same; cp -r Look-Same Look-Behind; cp -r Look-Same Look-Edited; git -C Look-Behind reset -q --hard HEAD~1; echo '// mine' >> Look-Edited/manifest.json; tar -cf ../ext.tar Look-*; cd ../..
adb push out/ext.tar /data/local/tmp/ext.tar >/dev/null; sh_ "mkdir -p $X && cd $X && tar -xf /data/local/tmp/ext.tar && chown -R \$(stat -c %u:%g $F) $X && restorecon -R $X"
print_() { sh_ "cd $X && find Look-* -type f | sort | xargs md5sum | md5sum; ls -A $X | sort | tr '\n' ' '"; }
own() { page own "$1"; }; own_is() { js_is own "$1" "$2"; }
tag() { own "(()=>{const i=[...document.querySelectorAll('#f-list .item')].filter(e=>/$1/.test(JSON.stringify(e.textContent)));return i.map(e=>e.textContent.replace(/\\s+/g,' ')).join(' / ')})()"; }
before=$(print_); n0=$(nodes); sh_ "am start -f 0x18000000 -n $P/.FilesActivity --es what ext" >/dev/null
if until_ 60 own_is 'String(document.querySelectorAll("#f-list .item").length>=5)' true; then ok "the list of extensions is there"; shot extensions
  own 'document.querySelector("#f-list").innerText.replace(/\n+/g," | ")'
  own 'document.querySelector("#f-look").click()' >/dev/null
  done_() { own_is 'String(!S.looking&&!S.busy&&[...document.querySelectorAll("#f-list .tag")].some(e=>[T("from.same"),T("from.changed"),T("from.failed")].includes(e.textContent)))' true; }
  until_ 120 done_ && ok "it has looked" || bad "it has not looked"
  shot extensions-looked; own 'document.querySelector("#note").textContent+" || "+document.querySelector("#f-list").innerText.replace(/\n+/g," | ")'
  count() { own "String([...document.querySelectorAll('#f-list .tag')].filter(e=>e.textContent===T('$1')).length)"; }
  is "one has a newer version" "$(count from.changed)" 1; [ "$(count from.same)" -ge 1 ] && ok "one is as new as it gets" || bad "none is as new as it gets"; is "none could not be asked" "$(count from.failed)" 0
  [ "$(count from.held)" -ge 1 ] && ok "the one changed by hand is left out" || bad "the one changed by hand is not left out"
  is "no button that changes something" "$(own 'String(document.querySelector("#e-up")?.checkVisibility()||false)')" false
else bad "no list"; own 'document.body.innerText.slice(0,300)'; sh_ "logcat -d -t 80 | grep -i starter"; fi
is "nothing has changed" "$(print_)" "$before"; is "SillyTavern went on meanwhile" "$(nodes)" "$n0"
is "nothing is left over" "$(sh_ "ls -d $F/extension-work $F/extension-recovery 2>/dev/null")" ""; sh_ "rm -rf $X/Look-*; input keyevent BACK" >/dev/null
