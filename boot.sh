# boot.sh <android> <kind> : a phone that has been started once, has come to rest and was saved like that. Nothing to do when it came out of the store.
set -eu
. ./lib.sh
export KIND=$2; s=$(now); A=$ANDROID_AVD_HOME/u.avd; I="system-images;android-$1;$2;x86_64"
echo 'KERNEL=="kvm", GROUP="kvm", MODE="0666", OPTIONS+="static_node=kvm"' | sudo tee /etc/udev/rules.d/99-kvm4all.rules >/dev/null; sudo udevadm control --reload-rules; sudo udevadm trigger --name-match=kvm
until_ 10 test -w /dev/kvm || { echo "BAD  no KVM: a phone without it takes ten times as long, so none is started"; exit 1; }
[ -f "$A/saved" ] && { echo "the saved phone"; exit 0; }
M=$(ls -d "$ANDROID_HOME"/cmdline-tools/*/bin | tail -1)
{ yes || true; } 2>/dev/null | "$M/sdkmanager" --install "emulator" "platform-tools" "$I" > sdk.txt 2>&1 || { tail -5 sdk.txt; exit 1; }
took "SDK and system image" "$s"; s=$(now)
echo no | "$M/avdmanager" create avd --force -n u -k "$I" -d pixel_6 -p "$A" > avd.txt 2>&1 || { tail -5 avd.txt; exit 1; }
printf 'hw.ramSize=4096\nhw.cpu.ncore=2\ndisk.dataPartition.size=6G\nhw.keyboard=yes\nhw.lcd.width=360\nhw.lcd.height=800\nhw.lcd.density=160\nhw.gpu.enabled=yes\nhw.gpu.mode=swiftshader_indirect\n' >> "$A/config.ini"
nohup emulator -avd u -no-window -no-audio -no-boot-anim -gpu swiftshader_indirect -no-snapshot-load -no-snapshot-save -no-metrics > emu.txt 2>&1 &
booted() { [ "$(timeout 10 adb shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; }
until_ 240 booted || { tail -20 emu.txt; exit 1; }
took "first boot" "$s"; s=$(now)
until_ 20 adb root >/dev/null; adb wait-for-device; until_ 20 booted
sh_ 'svc power stayon true; settings put system screen_off_timeout 1800000; settings put global hide_error_dialogs 1; for k in window_animation_scale transition_animation_scale animator_duration_scale; do settings put global $k 0; done; wm dismiss-keyguard'
# a new phone is busy with itself for a while. The load average would tell of its end a minute late, so this looks at what the processors do now.
idle() { [ "$(sh_ 'read a b c d e f g h i < /proc/stat; sleep 3; read A B C D E F G H I < /proc/stat; echo $(( (E-e)*100 / (B+C+D+E+F+G+H-b-c-d-e-f-g-h) ))')" -ge 70 ]; }
until_ 150 idle || echo "  still busy, and saved like that"
until_ 90 clear_ || { echo "BAD  the new phone shows an error, so it is not saved"; exit 1; }
took "coming to rest" "$s"; s=$(now)
adb emu avd snapshot save ready | tail -1; adb emu kill >/dev/null
gone() { ! pgrep -f 'qemu-system.*-avd u' >/dev/null; }
until_ 60 gone || { echo "BAD  the emulator does not end"; exit 1; }
touch "$A/saved"; du -sh "$A" "$ANDROID_HOME/system-images" "$ANDROID_HOME/emulator"
took "saving the phone" "$s"
