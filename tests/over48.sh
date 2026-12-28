# seed <with data?> : the SillyTavern that "first" has fetched, in a new app
program() { sh_ "[ -d /data/local/st/app ] || { mkdir -p /data/local/st; am force-stop $P; cp -a $F/app /data/local/st/; cp -a $F/data/_webpack /data/local/st/ 2>/dev/null; rm -rf /data/local/st/app/99.0.0; }; ls /data/local/st/app | grep '^1'"; }
new_app() { adb uninstall $P >/dev/null; install "$1" || return 1; sh_ "mkdir -p $F $D/shared_prefs; cp -a /data/local/st/app $F/; echo '<?xml version=\"1.0\" encoding=\"utf-8\" standalone=\"yes\" ?><map><boolean name=\"auto\" value=\"false\" /><string name=\"current\">$V</string></map>' > $D/shared_prefs/app.xml"; }
mine() { sh_ "chown -R \$(stat -c %u:%g $D) $D/files $D/shared_prefs; restorecon -RF $D"; }
with_data() { sh_ "mkdir -p '$F/data/default-user/chats/하린'; printf 'before the update' > '$F/data/default-user/chats/하린/1.jsonl'; echo '{\"api_key_makersuite\":[{\"id\":\"1\",\"value\":\"sk-MY-OWN-KEY\",\"label\":\"x\",\"active\":true}]}' > $F/data/default-user/secrets.json"; }
V=$(program); new_app out/old.apk; sh_ "mkdir -p $F/data/default-user; cp $F/app/$V/default/content/settings.json $F/data/default-user/settings.json"
with_data; mine; keep; up 300 && ok "0.4.8 runs" || bad "0.4.8 does not run"
is "its keys are locked" "$(sh_ "head -c 10 $F/data/default-user/secrets.json")" STARTERKEY
drive drive real-after-update,real-restore,real-there-and-back,real-rollback
