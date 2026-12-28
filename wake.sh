# Wakes the saved phone and puts the apps together meanwhile.
set -eu
. ./lib.sh
bash assemble.sh > out/assemble.txt 2>&1 & making=$!
s=$(now); booted() { [ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; }
echo "accel-check: $(emulator -accel-check 2>&1 | tr '\n' ' ')"; nproc; grep -m1 'model name' /proc/cpuinfo; free -g | sed -n 2p
start() { nohup emulator -avd u -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-metrics -no-snapshot-save "$@" > emu.txt 2>&1 & }
start -snapshot ready -force-snapshot-load
if until_ 60 booted; then took "waking the phone" "$s"; else
  echo "  the saved phone does not wake up, so it boots"; tail -5 emu.txt; pkill -f 'qemu-system.*-avd u' || true; sleep 2; start -no-snapshot-load; until_ 240 booted || { tail -20 emu.txt; exit 1; }; took "booting instead" "$s"; fi
grep -iE 'kvm|hypervisor|accel|snapshot' emu.txt | head -5 || true
until_ 20 adb root >/dev/null; adb wait-for-device; until_ 20 booted; sh_ "date -u @$(date +%s) >/dev/null; input keyevent 224; wm dismiss-keyguard; getprop ro.build.version.release; wm size"
until_ 60 clear_ || { echo "BAD  the phone shows an error"; exit 1; }
timeout 30 adb shell dumpsys webviewupdate | grep -m1 "Current WebView package" || true
wait $making || { cat out/assemble.txt; exit 1; }
cat out/assemble.txt; took "phone and apps ready" "$s"
