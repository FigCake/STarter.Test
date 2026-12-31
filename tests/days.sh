# The widgets with the days of this month, on the real home screen: chats with four made-up characters, written on some of the days until today.
U="$F/data/default-user"; rm -rf out/w; mkdir -p out/w/chats out/w/characters
python3 -I - <<'PY'
import datetime,json,os,struct,zlib
now=datetime.datetime.now(datetime.timezone.utc); C="default_Seraphina"
def png(path,a,b):
    w,h=80,120; rows=b"".join(b"\0"+bytes(v for x in range(w) for v in ((250,225,205) if (x-40)**2+(y-34)**2<330 else tuple(p+(q-p)*y//h for p,q in zip(a,b)))) for y in range(h)); k=lambda t,d: struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d))
    open(path,"wb").write(b"\x89PNG\r\n\x1a\n"+k(b"IHDR",struct.pack(">IIBBBBB",w,h,8,2,0,0,0))+k(b"IDAT",zlib.compress(rows))+k(b"IEND",b""))
png("out/w/characters/Blue.png",(60,110,200),(20,30,90)); png("out/w/characters/Gold.png",(230,170,70),(120,60,20)); png("out/w/characters/Mint.png",(110,200,160),(20,90,80))
level=[0,2,1,0,3,3,1,0,1,2,3,2,0,0,1,3,3,2,1,0,2,3,3,1,0,2,2,3,1,2,3]; who=[0,0,1,0,0,2,0,0,0,3,0,0,1,0,0,0,2,0,0,0,1,0,0,3,0,0,0,2,0,0,0]
chats={}
for d in range(now.day):
    for i in range([0,2,8,18][level[d]]):
        for user in (True,False): chats.setdefault([C,"Blue","Gold","Mint"][who[d]],[]).append({"name":"user" if user else ["Seraphina","Blue","Gold","Mint"][who[d]],"is_user":user,"is_system":False,"send_date":now.replace(day=d+1,hour=min(now.hour,12) if d+1==now.day else 12,minute=0,second=i).strftime("%Y-%m-%dT%H:%M:%S.000Z"),"mes":"안녕","extra":{}})
for k,lines in chats.items():
    os.makedirs(f"out/w/chats/{k}"); open(f"out/w/chats/{k}/days.jsonl","w").write("\n".join(json.dumps(x,ensure_ascii=False) for x in [{"user_name":"user","character_name":"x","chat_metadata":{}}]+lines))
n=sum(1 for d in range(now.day) if level[d]); s=sum(1 for d in range(now.day) if level[d] and not who[d]); open("out/w/want","w").write(f"{now.month}월, 대화한 날 {n}일\n")
PY
want=$(cat out/w/want); echo "$want"; home() { sh_ "input keyevent HOME"; sleep 1; }
tar -C out/w -cf out/w.tar chats characters; adb push out/w.tar /data/local/tmp/w.tar >/dev/null
sh_ "cd $U && tar -xf /data/local/tmp/w.tar && touch chats/*/days.jsonl && sleep 2 && touch chats/default_Seraphina/days.jsonl && chown -R \$(stat -c %u:%g $F) characters chats && restorecon -R characters chats; rm /data/local/tmp/w.tar"; adb logcat -c
settings() { sh_ "am start -a io.github.figcake.starter.SETTINGS -n $P/.MainActivity" >/dev/null; until_ 20 eval '[[ "$(texts)" == *"앱 설정"* ]]' || { bad "no settings"; texts; }; }
find_() { for i in 1 2 3 4; do [[ "$(texts)" == *"$1"* ]] && return 0; sh_ "input swipe 180 600 180 250 300"; sleep 1; done; return 1; }
put_() { settings; find_ "홈 화면에 위젯 추가"; tap "홈 화면에 위젯 추가" || bad "no button for widgets"; sleep 1; [ "$1" = "벚꽃 달력" ] && shot look-choice; tap "$1" || { bad "no $1"; texts; }; until_ 40 eval '[[ "$(texts)" == *"Add to home"* ]]'; shot "look-pin$2"; tap "Add to home screen" || { bad "the phone does not offer it"; texts; }; sleep 2; }
n=0; for k in "벚꽃 달력" "도장 달력" "캐릭터 달력" "별자리 달력" "달 달력"; do put_ "$k" $((++n)); done
have=$(sh_ "dumpsys appwidget" | grep -E "provider=.*starter" | grep -oE 'Widget[A-Za-z$]+' | sort -u | tr '\n' ' '); for k in Flowers Seals Faces Stars Moons; do [[ "$have" == *"$k"* ]] && ok "$k" || bad "$k is not there"; done
walk() { home; for i in 1 2 3 4 5 6; do sh_ "input swipe 320 520 40 520 250"; sleep 1.5; done; : > out/w/seen; last=; for i in 1 2 3 4 5; do dump; new=$(md5sum < u.xml); [ "$new" = "$last" ] && break; last=$new; grep -oE 'content-desc="[^"]*대화한 날[^"]*"' u.xml >> out/w/seen; shot "$1$i"; sh_ "input swipe 40 520 320 520 200"; sleep 1.5; done; } # the last widget is on the last page, the others before it
sleep 3; walk look-days; m=$(grep -c "$want" out/w/seen); [ "$m" -ge 5 ] && ok "all five tell $want" || { bad "$m of 5 tell $want"; cat out/w/seen; }
# nothing of it with the names turned off
settings; find_ "위젯에 최근 대화 표시"; tap "위젯에 최근 대화 표시"; sleep 3; walk look-none; grep -q "$want" out/w/seen && bad "it still tells the days" || ok "no days any more"; [ "$(grep -c "대화한 날 0일" out/w/seen)" -ge 5 ] && ok "all five are still there" || bad "some are gone"
settings; find_ "위젯에 최근 대화 표시"; tap "위젯에 최근 대화 표시"
sh_ "cd $U && rm -rf chats/Blue chats/Gold chats/Mint chats/default_Seraphina/days.jsonl characters/Blue.png characters/Gold.png characters/Mint.png; logcat -d -b crash | tail -20"; adb logcat -d | grep -E "AppWidget|RemoteViews|$P" | grep -iE "exception|error|fail" | grep -v chromium | cut -c1-240 | tail -20
