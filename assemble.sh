# The apps come without Node.js, which is large and never changes: it is taken from the app 0.4.8. All get the same key, so that one can go over the other.
set -eu
. ./lib.sh
s=$(now); B=$(ls -d "$ANDROID_HOME"/build-tools/* | sort -V | tail -1); W=$(mktemp -d)
keytool -genkeypair -keystore "$W/k" -storepass trial1 -keypass trial1 -alias t -keyalg EC -groupname secp256r1 -dname CN=PhoneTest -validity 30 >/dev/null 2>&1
unzip -q node.apk 'lib/x86_64/*' -d "$W/old"
one() { # one <to> <from> [Node.js]
  mkdir -p "$W/$1/lib/x86_64"; cp "$2" "$W/$1.apk"
  if [ -n "${3:-}" ]; then cp "$3" "$W/$1/lib/x86_64/libnode.so"; (cd "$W/$1" && zip -q -1 "$W/$1.apk" lib/x86_64/libnode.so); fi
  "$B/zipalign" -f 4 "$W/$1.apk" "out/$1.apk"; "$B/apksigner" sign --ks "$W/k" --ks-pass pass:trial1 "out/$1.apk"; }
one app apk/app.apk "$W/old/lib/x86_64/libnode.so" & a=$!
one drive apk/drive.apk "$W/old/lib/x86_64/libnode.so" & b=$!
for x in buttons full; do one phone-$x apk/phone-$x.apk; done
wait $a; wait $b; one fake apk/drive.apk apk/fake-node; one old node.apk; one javet javet.apk; cp "$W/old/lib/x86_64/libstarter.so" out/helper-old; chmod +x out/helper-old
ls -l out/*.apk | awk '{print $5, $9}'; took "putting the apps together" "$s"
