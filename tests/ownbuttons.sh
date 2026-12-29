# SillyTavern's own list of extensions, on its own page: it shows what is new, the button of one extension renews it, and "Update all" the rest.
# In a build for tests, where the app does that for SillyTavern (Asks.java).
U="$F/data/default-user"; X=$U/extensions; G=https://github.com/SillyTavern; rm -rf out/ext; mkdir -p out/ext
for i in 1 2 3; do timeout 60 git clone -q $G/Extension-Notebook out/ext/$i && break; rm -rf out/ext/$i; done
g=$(ls -d out/ext/[123] | head -1); cd out/ext; mv "$(basename "$g")" Own-One; new=$(git -C Own-One rev-parse HEAD); git -C Own-One reset -q --hard HEAD~1; cp -r Own-One Own-Two; cp -r Own-One Own-Edited; echo '// mine' >> Own-Edited/index.js; cp -r Own-One Own-Zip; rm -rf Own-Zip/.git; tar -cf ../ext.tar Own-*; cd ../..
install out/drive.apk; adb push out/ext.tar /data/local/tmp/ext.tar >/dev/null
sh_ "am force-stop $P; rm -rf $X/Own-*; mkdir -p $X && cd $X && tar -xf /data/local/tmp/ext.tar && chown -R \$(stat -c %u:%g $F) $X && restorecon -R $X"
head_() { sh_ "cat $X/$1/.git/refs/heads/* 2>/dev/null | head -1"; }
B() { echo "document.querySelector('.extension_block[data-name$=\"/$1\"] .btn_update')"; }
shows() { js_is st "String(!!$(B "$1")?.checkVisibility())" "$2"; }
open_() { js 'document.querySelector("#extensions_details").click()' >/dev/null; }
said() { js '[...document.querySelectorAll(".toast")].map(x=>x.innerText.replace(/\n/g," ")).join(" | ")'; }
there() { js_is st "String(!!document.querySelector('script[src*=\"Own-One\"]')&&!document.querySelector('#preloader'))" true; }
sh_ "am start -n $P/.MainActivity" >/dev/null; up 120 || bad "SillyTavern is off"; until_ 90 there && ok "SillyTavern's page is open" || bad "no page"; n0=$(nodes); s=$(now)
open_; until_ 60 shows Own-One true && ok "it shows an update for one" || bad "no update: $(said)"; took "SillyTavern's list with its updates" "$s"; until_ 10 shows Own-Two true && ok "and for the other" || bad "none for the other"; shot ownbuttons-list
shows Own-Zip true && bad "an update for one without an address" || ok "none for one without an address"
js "window.stays=1;$(B Own-One).click()" >/dev/null; is_new() { [ "$(head_ "$1")" = "$new" ]; }; until_ 90 is_new Own-One && ok "its button has renewed it" || bad "not renewed: $(said)"
told() { said | grep -qi "${new:0:7}"; }; until_ 10 told && ok "and SillyTavern says so" || bad "SillyTavern says: $(said)"; shot ownbuttons-one
is "the other is as it was" "$(is_new Own-Two && echo new || echo old)" old
sleep 4; is "the page was not loaded again under the user's hands" "$(js 'String(window.stays)')" 1; until_ 20 shows Own-One false && ok "nothing new for it any more" || bad "still an update"
js 'window.asked=[];const f=window.fetch;window.fetch=async(...a)=>{const u=String(a[0]?.url??a[0]);if(!/extensions\/update/.test(u))return f(...a);const t=Date.now(),e={body:a[1]?.body};asked.push(e);try{const r=await f(...a);e.code=r.status;e.after=Date.now()-t;e.text=(await r.clone().text()).slice(0,300);return r}catch(x){e.error=String(x);throw x}};""' >/dev/null
echo "  the button of the one changed by hand: $(js "String($(B Own-Edited)?.outerHTML)") visible $(js "String($(B Own-Edited)?.checkVisibility())")"
js "$(B Own-Edited).click()" >/dev/null; why=; why() { why=$(js '[...document.querySelectorAll(".toast-error .toast-message")].map(x=>x.innerText).join(" | ")'); [ -n "$why" ]; }; until_ 60 why
echo "  asked: $(js 'JSON.stringify(window.asked)')"
case "$why" in ""|*"Internal Server Error"*) bad "nothing said: '$why'; toasts: $(said)";; *) ok "why one changed by hand is not renewed: $why";; esac; is "it is as it was" "$(sh_ "tail -1 $X/Own-Edited/index.js")" "// mine"; shot ownbuttons-edited
all_() { js 'const b=[...document.querySelectorAll(".extensions_toolbar button")].find(x=>/Update all|모두|전체/.test(x.textContent));b?.click();String(b?.textContent)'; }; echo "  $(all_)"; until_ 90 is_new Own-Two && ok "all at once: the other one too" || bad "not renewed: $(said)"
again() { js_is st 'String(window.stays)' undefined; }; until_ 90 again && until_ 60 there && ok "SillyTavern loads its page again after that" || bad "the page stays"
is "it was never switched off" "$(nodes)" "$n0"; is "nothing is left over" "$(sh_ "ls -d $F/extension-work $F/extension-recovery 2>/dev/null; ls $F/asks")" ""
gone() { [ -z "$(sh_ "pidof libstarter.so")" ]; }; until_ 30 gone && ok "the helper has ended" || bad "the helper is still there"
sh_ "rm -rf $X/Own-*; logcat -d -b crash | tail -20"
