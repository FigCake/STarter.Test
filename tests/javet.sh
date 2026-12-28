type new_app >/dev/null 2>&1 || eval "$(grep -E '^(program|new_app|mine|with_data)\(\)' tests/over48.sh)"
V=$(program); new_app out/javet.apk; sh_ "mkdir -p $F/data/default-user; cp $F/app/$V/default/content/settings.json $F/data/default-user/settings.json; cp -a /data/local/st/_webpack $F/data/ 2>/dev/null"; with_data; mine; keep
sealed() { [ "$(sh_ "head -c 10 $F/data/default-user/secrets.json")" = STARTERKEY ]; }; until_ 200 sealed && ok "0.3.9 has locked the keys" || bad "0.3.9 does not run"
until_ 200 answers && ok "0.3.9 runs" || bad "0.3.9 does not answer"
drive drive real-after-update,real-restore
