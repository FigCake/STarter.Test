b0=$BAD; for i in $(seq 12); do twice $b0 && break; n=$(nodes)
  sh_ "am start-foreground-service -n $P/.Keep -a stop >/dev/null; i=0; while [ -d /proc/$n ] && [ \$((i+=1)) -lt 3000000 ]; do :; done; am start-foreground-service -n $P/.Keep >/dev/null"
  up 30 "$n" && ok "on" || { bad "hasty $i"; keep; up 60 "$n"; }; done
