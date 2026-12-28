n=$(nodes); sh_ "kill -9 \$(pidof $P)"; down 12 "$n" && ok "Node ended with it in $MS ms" || bad "Node lives on without the app"
sh_ "am force-stop $P; am start -n $P/.MainActivity" >/dev/null; up 90 && ok "starts again" || bad "start after a kill"
