# The tests of the tests, without a phone: a stand-in for adb that is offline, silent, or has another app. bash selftest.sh
set -u
python3 -I -c 'import sys, yaml; [yaml.safe_load(open(f)) for f in sys.argv[1:]]' "$PWD"/.github/workflows/*.yml && echo "ok    the workflow can be read" || exit 1
for f in "$PWD"/*.sh "$PWD"/tests/*.sh; do bash -n "$f" || exit 1; done; echo "ok    so can the scripts"
W=$(mktemp -d); mkdir -p "$W/bin" "$W/t/out"; cp -r lib.sh run.sh tests tools plan "$W/t/"; mkdir "$W/t/apk"; printf 'app_sha=0123456789\nname=0.4.9\ncode=34\npackage=io.github.figcake.starter\n' > "$W/t/apk/build.txt"
cat > "$W/bin/adb" <<'A'
#!/bin/bash
case "$FAKE:$1" in
  offline:*) echo "error: device offline" >&2; exit 1;;
  silent:shell) sleep 100;;
  fails:install) echo "adb: failed to install x.apk: Failure [INSTALL_FAILED_UPDATE_INCOMPATIBLE]"; exit 1;;
  *:install) echo Success;;
  *:shell) shift; PATH=$PHONE:$PATH bash -c "$*";;
esac
A
chmod +x "$W/bin/adb"; mkdir "$W/phone"; printf '#!/bin/sh\ncat "$PIDS" 2>/dev/null\n' > "$W/phone/pidof"; chmod +x "$W/phone/pidof"
export PATH=$W/bin:$PATH PHONE=$W/phone PIDS=$W/pids ANDROID_HOME=$W HOME=$W; bad=0; cd "$W/t"
try() { # try <what> <expected> <seconds at most> <script>
  rm -f out/*; local s=$SECONDS got; got=$(bash -c ". ./lib.sh; export PATH=$W/bin:\$PATH; $4" 2>/dev/null | tail -1)
  if [ "$got" = "$2" ] && [ $((SECONDS - s)) -le "$3" ]; then echo "ok    $1"; else echo "WRONG $1: '$got' instead of '$2', after $((SECONDS - s)) s"; bad=1; fi; }
said='[ -s out/lost ] && echo lost || echo fine'
FAKE=offline try "an offline phone is not an ended program" "no lost" 5 "down 3 77777 >/dev/null && a=yes || a=no; echo \$a \$($said)"
FAKE=offline try "an offline phone is not a switched-off one" "no lost" 5 "stays 2 '' && a=yes || a=no; echo \$a \$($said)"
FAKE=silent try "a silent phone is given up in time" "no lost" 8 "T=2 sh_ 'echo x' >/dev/null && a=yes || a=no; echo \$a \$($said)"
echo 42 > "$PIDS"; FAKE=on try "a program that stays" "yes fine" 5 "stays 1 42 && a=yes || a=no; echo \$a \$($said)"
FAKE=on try "another program" "no fine" 3 "stays 60 41 && a=yes || a=no; echo \$a \$($said)"
FAKE=on try "a program that does not end" "no fine" 6 "down 2 $$ >/dev/null && a=yes || a=no; echo \$a \$($said)"
FAKE=on try "one that has ended" "yes fine" 3 "down 5 4000000 && a=yes || a=no; echo \$a \$($said)"
rm -f "$PIDS"; FAKE=on try "SillyTavern never comes" "  not up (never): node '' door ''" 6 "APPEAR=1 up 300"
FAKE=on try "it comes and goes" "  not up (ended): node '' door ''" 20 "(echo 43 > $PIDS; sleep 1; rm $PIDS) & up 300"
FAKE=fails try "a failed installation" "1 lost" 3 "install x.apk >/dev/null; echo \$BAD \$($said)"
FAKE=on try "an answer that is empty" "[] fine" 3 "a=\$(sh_ true); echo \"[\$a]\" \$($said)"
FAKE=on try "the start is written down before the end" "started" 3 "begins x >/dev/null; tail -1 \$CSV | cut -d, -f11"
[ "$(python3 -I tools/pick.py --changed pc/core/host.go | tail -1)" = "on the phone: first hold halt timed extensions gate over48 fake cut" ] && echo "ok    what is shared calls for both sides" || { echo "WRONG $(python3 -I tools/pick.py --changed pc/core/host.go)"; bad=1; }
exit $bad
