type new_app >/dev/null 2>&1 || eval "$(grep -E '^(program|new_app|mine|with_data)\(\)' tests/over48.sh)"
V=$(program); new_app out/old.apk; sh_ "mkdir -p $F/data/default-user; cp $F/app/$V/default/content/settings.json $F/data/default-user/settings.json"; with_data; mine; keep; up 300 || bad "0.4.8 does not run"
sh_ "am force-stop $P; tar -C $F -cf /data/local/tmp/old.tar data"; mkdir -p "out/other/app/$V"; adb pull /data/local/tmp/old.tar out/old.tar >/dev/null; tar -C out/other -xf out/old.tar
timeout 60 python3 -I tools/pack.py out/helper-old out/other "$V" out/move.zip && ok "packed by 0.4.8 itself" || bad "no backup"
new_app out/drive.apk; adb push out/move.zip /data/local/tmp/move.zip >/dev/null; sh_ "cat /data/local/tmp/move.zip > $F/move.zip"; mine # not straight into the app: it could not read what adb puts there
drive drive real-move
