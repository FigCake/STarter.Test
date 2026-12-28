new_version() { # new_version <damaged|broken> : a 99.0.0 that is tried at the next start
  local V; V=$(pref current); n=$(nodes); [ -n "$n" ] && { keep -a stop; down 12 "$n"; }
  sh_ "am force-stop $P; cd $F/app && rm -rf 99.0.0 && cp -a $V 99.0.0 && echo 'throw new Error(\"broken\")' > 99.0.0/server.js"
  if [ "$1" = broken ]; then adb pull "$F/app/99.0.0/server.js" out/s.js >/dev/null; adb pull "$F/app/99.0.0/.installed" out/l.txt >/dev/null # its list says that this is how it has to be
    python3 -I -c "
import zlib,re;b=open('out/s.js','rb').read();s=open('out/l.txt',newline='').read();n=re.sub(r'(?m)^\S+ server\.js$','%d/%d server.js'%(len(b),zlib.crc32(b)),s);print('  list changed:',n!=s);open('out/l.txt','w',newline='').write(n)"
    adb push out/l.txt "$F/app/99.0.0/.installed" >/dev/null; sh_ "chown \$(stat -c %u:%g $F) $F/app/99.0.0/.installed; restorecon $F/app/99.0.0/.installed"; fi
  sh_ "sed -i 's#</map>#<string name=\"next\">99.0.0</string></map>#' $D/shared_prefs/app.xml; am start -n $P/.MainActivity" >/dev/null
  APPEAR=200 up 400 && ok "runs" || { bad "after a $1 version"; sh_ "tail -20 $F/log.txt"; }
  back() { [ "$(pref current)" = "$V" ]; }; until_ 10 back; is "back to the older one" "$(pref current)" "$V"; is "kept away from now on" "$(pref bad)" "$([ "$1" = broken ] && echo 99.0.0)"; }
new_version damaged
