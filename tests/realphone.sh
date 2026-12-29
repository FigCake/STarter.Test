# What is meant for a real phone in Firebase (realphone/), tried on a virtual one first: a new installation, all of it pressed from outside
T=60 sh_ "pm uninstall $P" >/dev/null; install out/drive.apk
for x in ${WHAT:-buttons full}; do
  install out/phone-$x.apk; T=1500 sh_ "am instrument -w -r ${ONLY:+-e class io.github.figcake.starter.phonetest.$ONLY} io.github.figcake.starter.phonetest/androidx.test.runner.AndroidJUnitRunner" > out/phone-$x.txt; grep -vE "^INSTRUMENTATION_STATUS(_CODE)?: ?(class|current|id|numtests|stream=$|[0-9-]+$)" out/phone-$x.txt | cut -c1-700
  grep -q '^OK (' out/phone-$x.txt && ok "$x: $(grep '^OK (' out/phone-$x.txt)" || bad "$x"
done
sh_ "logcat -d -b crash | tail -20"
