n=$(nodes); sh_ "kill -9 $n"; up 90 "$n" && ok "started again by itself" || bad "no restart"
n=$(nodes); sh_ "kill -9 $n"; down 5 "$n"; lives 8 "" "the second time it stays off"
keep; up 90 "$n" && ok "start by hand works" || bad "start by hand"
