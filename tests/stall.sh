# The internet stands still while SillyTavern is fetched for the first time. STALL=short: 45 s, once it has begun. start: 45 s, from the first moment. long: until the app says so itself, and then its button. all: the same from the first moment, names cannot be looked up either. slow: only a trickle is left (RATE)
STALL=${STALL:-short}; sh_ "am force-stop $P"; adb uninstall $P >/dev/null; install out/app.apk
u=$(sh_ "stat -c %u $D"); seen() { dump; grep -q "$1" u.xml; }; have() { [ -n "$(pref current)" ]; }
net() { # net -I : nothing comes or goes any more. net -D : it does again
  local t; case $STALL in
  slow) if [ $1 = -I ]; then sh_ "for i in \$(ls /sys/class/net | grep -E '^(eth|wlan)'); do tc qdisc add dev \$i handle ffff: ingress; tc filter add dev \$i parent ffff: protocol all prio 1 u32 match u32 0 0 police rate ${RATE:-64kbit} burst 8k drop flowid :1; done; tc -s qdisc | head -20"
    else sh_ "for i in \$(ls /sys/class/net | grep -E '^(eth|wlan)'); do tc qdisc del dev \$i ingress; done"; fi;;
  all) for t in iptables ip6tables; do sh_ "$t -w $1 OUTPUT ! -o lo -p tcp --dport 443 -j DROP; $t -w $1 INPUT ! -i lo -p tcp --sport 443 -j DROP; $t -w $1 OUTPUT ! -o lo -p udp -j DROP; $t -w $1 INPUT ! -i lo -p udp -j DROP; $t -w $1 OUTPUT ! -o lo -p tcp --dport 853 -j DROP"; done;;
  *) for t in iptables ip6tables; do sh_ "$t -w $1 OUTPUT ! -o lo -m owner --uid-owner $u -j DROP; $t -w $1 INPUT -p tcp --sport 443 -j DROP"; done;; esac; }
sh_ "am start -n $P/.MainActivity" >/dev/null; { [ $STALL = start ] || [ $STALL = all ]; } && net -I
until_ 60 tap "설치하고 시작하기" || { bad "no button"; texts; }; s0=$(now)
if [ $STALL != start ] && [ $STALL != all ]; then on_phone 60 "[ -d $F/incoming ]" || bad "it never began"; net -I; fi
if [ $STALL = long ] || [ $STALL = all ] || [ $STALL = slow ]; then
  until_ ${MOST:-900} seen "다시 시도하기" && ok "it says so after $((($(now) - s0) / 1000)) s" || { bad "it says nothing in ${MOST:-900} s"; stuck; }; texts; shot stall; net -D; tap "다시 시도하기" || true; s0=$(now)
else sleep 45; net -D; echo "  the internet is back"; s0=$(now); fi
until_ 400 have && ok "installed $((($(now) - s0) / 1000)) s after the internet came back" || { bad "not installed"; texts; stuck; }
