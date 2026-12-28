# The app is killed at different moments of a restore. Afterwards there is all of the one or all of the other, and the sync knows.
sh_ "am force-stop $P"; adb uninstall $P >/dev/null; install out/fake.apk && b0=$BAD && for i in 0 0.15 0.3 0.5 0.8 1.2; do twice $b0 && break
  sh_ "rm -f $F/go"; { T=150 sh_ "am instrument -w -e only cut $P/.Drive" > out/cut.txt; } & c=$!
  on_phone 90 "[ -f $F/go ]" || { bad "it never began"; cat out/cut.txt; }
  sleep $i; sh_ "am force-stop $P"; wait $c; echo "  killed $i s after the wish"; drive fake after-cut; done
