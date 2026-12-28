# Android 16 does not let the installed file itself be changed, so a copy without the right to run takes its place.
n=$(nodes); keep -a stop; down 12 "$n"; L=$(sh_ "pm path $P" | sed 's/package://; s/base.apk//')lib/x86_64/libnode.so; b1=$(prefs | md5sum)
echo "  $(sh_ "pm path $P; mv $L $L.off && cat $L.off > $L && chmod 644 $L; ls -lZ $L* 2>&1")"; is "off before it" "$(nodes)" ""; keep; on_phone 15 "grep -q 'Cannot run program' $F/log.txt || logcat -d | grep -q 'Cannot run program'" || echo "  nothing about it in the logs"
lives 3 "" "no node"; is "nothing changed" "$(prefs | md5sum)" "$b1"; sh_ "mv -f $L.off $L"; keep; up 90 && ok "starts again" || bad "start after chmod"
