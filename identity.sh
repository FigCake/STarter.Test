# What is tested: the project's commit, this one, the files, and what Android says about them. The apps for tests have a key of their own and can be debugged; the one for people is signed by its owner.
. ./lib.sh
v() { sed -n "s/^$1=//p" apk/build.txt; }
B=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1)
echo "project $(v app_sha), tests ${GITHUB_SHA:-local}"
for a in app drive; do is "$a.apk is the one that was built" "$(sha256sum apk/$a.apk | cut -d' ' -f1)" "$(v $a)"
  i=$("$B/aapt2" dump badging out/$a.apk 2>/dev/null); is "$a: package and version" "$(echo "$i" | sed -nE "s/^package: name='([^']*)' versionCode='([^']*)' versionName='([^']*)'.*/\1 \2 \3/p")" "$(v package) $(v code) $(v name)"
  is "$a: processor" "$(echo "$i" | sed -nE "s/^native-code: //p")" "'x86_64'"; is "$a: Node.js in it" "$(unzip -l out/$a.apk | grep -c 'lib/x86_64/libnode.so')" 1; done
sha256sum out/*.apk
install out/app.apk || exit 1
is "installed" "$(sh_ "dumpsys package $P" | sed -nE 's/^ *versionCode=([0-9]+).*/\1/p; s/^ *versionName=//p' | head -2 | tr '\n' ' ')" "$(v code) $(v name) "
is "the same file on the phone" "$(sh_ "sha256sum \$(pm path $P | sed 's/package://')" | cut -d' ' -f1)" "$(sha256sum out/app.apk | cut -d' ' -f1)"
exit $((BAD > 0))
