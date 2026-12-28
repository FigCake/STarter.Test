# The internet stands still while SillyTavern is fetched for the first time. STALL=short: 45 s, once it has begun. start: 45 s, from the first moment. long: until the app says so itself, and then its button.
STALL=${STALL:-short}; sh_ "am force-stop $P"; adb uninstall $P >/dev/null; install out/app.apk
u=$(sh_ "stat -c %u $D"); seen() { dump; grep -q "$1" u.xml; }; have() { [ -n "$(pref current)" ]; }
net() { local t; for t in iptables ip6tables; do sh_ "$t -w $1 OUTPUT ! -o lo -m owner --uid-owner $u -j DROP; $t -w $1 INPUT -p tcp --sport 443 -j DROP"; done; } # net -I : nothing comes or goes any more. net -D : it does again
sh_ "am start -n $P/.MainActivity" >/dev/null; [ $STALL = start ] && net -I
until_ 60 tap "설치하고 시작하기" || { bad "no button"; texts; }; s0=$(now)
if [ $STALL != start ]; then on_phone 60 "[ -d $F/incoming ]" || bad "it never began"; net -I; fi
if [ $STALL = long ]; then
  until_ 1200 seen "다시 시도하기" && ok "it says so after $((($(now) - s0) / 1000)) s" || bad "it says nothing in 20 minutes"; texts; shot stall; net -D; tap "다시 시도하기"; s0=$(now)
else sleep 45; net -D; echo "  the internet is back"; s0=$(now); fi
until_ 400 have && ok "installed $((($(now) - s0) / 1000)) s after the internet came back" || { bad "not installed"; texts; stuck; }
