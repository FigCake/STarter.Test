# A build that may change extensions, over the app that "first" has installed: what was cut off is put in order before SillyTavern starts, and nothing is changed at a bad moment
U="$F/data/default-user"; X=$U/extensions; URL=https://github.com/SillyTavern/Extension-Notebook; rm -rf out/ext; mkdir -p out/ext
for i in 1 2 3; do timeout 60 git clone -q $URL out/ext/$i && break; rm -rf out/ext/$i; done
g=$(ls -d out/ext/[123] | head -1); cd out/ext; mv "$(basename "$g")" Look; git -C Look reset -q --hard HEAD~1; for i in 1 2 3; do cp -r Look Look-$i; done; rm -rf Look; tar -cf ../ext.tar Look-*; cd ../..
adb push out/ext.tar /data/local/tmp/ext.tar >/dev/null; sh_ "am force-stop $P; mkdir -p $X && cd $X && tar -xf /data/local/tmp/ext.tar && chown -R \$(stat -c %u:%g $F) $X && restorecon -R $X"
T=600 drive drive real-mend,real-mend-damaged,real-gate-orders,real-gate-answer,real-gate-hang,real-gate-dies
for i in 1 2 3; do is "Look-$i is whole" "$(sh_ "ls $X/Look-$i/manifest.json 2>/dev/null | wc -l")" 1; done
is "nothing is left over" "$(sh_ "ls -d $F/extension-work $F/extension-recovery 2>/dev/null")" ""
sh_ "logcat -d -b crash | tail -20"
