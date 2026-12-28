# An end may take 4 s until it is made by force. Once in each kind it is watched for longer than that, then only for a while.
k="am start-foreground-service -n $P/.Keep"; b0=$BAD
for i in 1 2 3 4; do twice $b0 && break; n=$(nodes); sh_ "$k -a stop; $k -a stop; $k" >/dev/null; up 60 "$n" && ok "stop, stop, start" || { bad "stop, stop, start $i"; keep; up 60 "$n"; }; lives $([ $i = 1 ] && echo 6 || echo 2) "$(nodes)" "and it stays"; done
for i in 1 2; do n=$(nodes); sh_ "$k -a stop; $k; $k -a stop" >/dev/null; down 14 "$n"; lives $([ $i = 1 ] && echo 6 || echo 2) "" "stop, start, stop"; keep; up 60 "$n" || bad "on after it"; done
n=$(nodes); sh_ "kill -STOP $n; $k -a stop; sleep 1; $k -a stop; $k" >/dev/null; up 60 "$n" && ok "also while it hangs" || { bad "hangs, stop, stop, start"; keep; up 60 "$n"; }
