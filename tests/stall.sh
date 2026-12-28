# The internet stands still while SillyTavern is fetched for the first time. STALL=short: 45 s, once it has begun. start: 45 s, from the first moment. long: until the app says so itself, and then its button. all: the same from the first moment, names cannot be looked up either. slow: only a trickle is left (RATE)
STALL=${STALL:-short}; sh_ "am force-stop $P"; adb uninstall $P >/dev/null; install out/app.apk
u=$(sh_ "stat -c %u $D"); seen() { dump; grep -q "$1" u.xml; }; have() { [ -n "$(pref current)" ]; }
net() { # net -I : nothing comes or goes any more. net -D : it does again
  local t; case $STALL in
  slow) sh_ "for i in \$(ls /sys/class/net | grep -E '^(eth|wlan)'); do if [ $1 = -I ]; then tc qdisc show dev \$i | grep -qE 'clsact|ingress' || tc qdisc add dev \$i clsact; tc filter add dev \$i ingress prio 1 protocol all matchall action police rate ${RATE:-8kbit} burst ${BURST:-16k} conform-exceed drop/pass; tc -s filter show dev \$i ingress | head -8; else tc filter del dev \$i ingress prio 1; fi; done";;
  all) for t in iptables ip6tables; do sh_ "$t -w $1 OUTPUT ! -o lo -p tcp --dport 443 -j DROP; $t -w $1 INPUT ! -i lo -p tcp --sport 443 -j DROP; $t -w $1 OUTPUT ! -o lo -p udp -j DROP; $t -w $1 INPUT ! -i lo -p udp -j DROP; $t -w $1 OUTPUT ! -o lo -p tcp --dport 853 -j DROP"; done;;
  *) for t in iptables ip6tables; do sh_ "$t -w $1 OUTPUT ! -o lo -m owner --uid-owner $u -j DROP; $t -w $1 INPUT -p tcp --sport 443 -j DROP"; done;; esac; }
sh_ "am start -n $P/.MainActivity" >/dev/null; { [ $STALL = start ] || [ $STALL = all ]; } && net -I
until_ 60 tap "설치하고 시작하기" || { bad "no button"; texts; }; s0=$(now)
if [ $STALL != start ] && [ $STALL != all ]; then on_phone 60 "[ -d $F/incoming ]" || bad "it never began"; net -I; fi
if [ $STALL = long ] || [ $STALL = all ]; then
  until_ ${MOST:-900} seen "다시 시도하기" && ok "it says so after $((($(now) - s0) / 1000)) s" || { bad "it says nothing in ${MOST:-900} s"; stuck; }; texts; shot stall; net -D; tap "다시 시도하기" || true; s0=$(now)
elif [ $STALL = slow ]; then # WANT=says: the app gives up and says so. WANT=moves: it goes on, and the bar shows it
  seen_=; end=; while [ $((($(now) - s0) / 1000)) -lt ${MOST:-420} ]; do dump; p=$(grep -oE '[0-9]+%' u.xml | head -1); [ "$p" != "${seen_##* }" ] && seen_="$seen_ $((($(now) - s0) / 1000))s: $p"
    grep -q "다시 시도하기" u.xml && { end=says; break; }; have && { end=installed; break; }; sleep 5; done
  echo "  $((($(now) - s0) / 1000)) s, end '$end',$seen_"; shot stall; sh_ "for i in eth0 wlan0; do tc -s filter show dev \$i ingress | grep Sent; done"
  if [ ${WANT:-says} = says ]; then [ "$end" = says ] && ok "it says so" || bad "it does not say so"; else [ "$end" != says ] && [ "$(echo "$seen_" | grep -o % | wc -l)" -ge 3 ] && ok "it goes on, and the bar moves" || bad "it gave up, or the bar stands still"; fi
  net -D; [ "$end" = says ] && tap "다시 시도하기"; s0=$(now)
else sleep 45; net -D; echo "  the internet is back"; s0=$(now); fi
until_ 400 have && ok "installed $((($(now) - s0) / 1000)) s after the internet came back" || { bad "not installed"; texts; stuck; }
