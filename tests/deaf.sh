n=$(nodes); sh_ "kill -STOP $n"; keep -a stop; down 14 "$n" && ok "ended by force in $MS ms" || bad "still there"; keep; up 90 "$n" && ok "starts again" || bad "start after force"
