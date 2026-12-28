# run.sh <group or test...> : see tests/list. One table of times and results at the end.
. ./lib.sh
MODE=$(echo "$*" | tr ' ' '+'); [ "$*" = smoke ] && ROUNDS=2
want=$(python3 -I tools/pick.py --tests "$@") || exit 1; echo "to run: $want"; echo "not run: $(python3 -I tools/pick.py --others "$@")"
API=$(sh_ 'getprop ro.build.version.sdk'); export MODE API; all=$(now); : > out/table.txt; rm -f out/lost
bash identity.sh || { echo "this is not the app that is meant, so nothing is tested"; exit 1; }
for t in $want; do
  echo "== $t: $(grep -E "^$t " tests/list | cut -d'|' -f3)"; begins "$t"; s=$BEGAN; b=$BAD
  . "tests/$t.sh"
  r=$([ $BAD = $b ] && echo ok || echo "BAD $((BAD - b))"); [ -s out/lost ] && r=LOST
  took "$t" "$s" "${r%% *}" "$(sed -n 1p out/lost 2>/dev/null)"; printf '%-10s %5s s  %s\n' "$t" "$((($(now) - s) / 1000))" "$r" >> out/table.txt
  [ "$r" = LOST ] && { echo "the phone or the installation failed, not the app: nothing more is tested"; BAD=$((BAD + 1)); break; }
  [ "$t" = first ] && [ $BAD != $b ] && { echo "SillyTavern does not run, so nothing else can"; break; }
done
echo "== times"; cat out/table.txt; took "all tests" "$all" "$([ $BAD = 0 ] && echo ok || echo BAD)"
{ echo '```'; cat out/table.txt; echo '```'; } >> "${GITHUB_STEP_SUMMARY:-/dev/null}"
exit $((BAD > 0))
