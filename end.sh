. ./lib.sh
s=$(now); timeout 40 adb logcat -d > out/logcat.txt; timeout 20 adb shell "cat $F/log.txt" > out/sillytavern.txt
echo "== trouble in the system log"; grep -E "ANR in|FATAL EXCEPTION|am_anr|Fatal signal" out/logcat.txt | head
if ls out/bad-*.png >/dev/null 2>&1; then
  echo "== SillyTavern"; tail -60 out/sillytavern.txt | cut -c1-300; echo "== the app in the system log"; grep -E "starter|ActivityManager.*figcake" out/logcat.txt | grep -v AppsFilter | tail -60 | cut -c1-260
  for f in $(ls out/bad-*.png 2>/dev/null | head -4; ls out/look-*.png 2>/dev/null | head -8); do echo "PICTURE $(basename "$f" .png) $(base64 -w0 "$f")"; done # a small screen, so small pictures
fi
took "looking at the logs" "$s"
timeout 20 adb shell "dumpsys deviceidle unforce; dumpsys battery reset" >/dev/null 2>&1
echo "== timings.csv"; cat $CSV
