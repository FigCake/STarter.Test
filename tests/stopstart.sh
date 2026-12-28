b0=$BAD; for i in $(seq ${ROUNDS:-5}); do twice $b0 && break
  n=$(nodes); q=$(door); keep -a stop; down 12 "$n" && echo "  ended in $MS ms" || bad "stop $i"
  is "port closed" "$(sh_ "grep -ic ':$(printf %04X "$q") .* 0A ' /proc/net/tcp")" 0
  keep; up 90 "$n" && ok "one node" || bad "start $i"; done
