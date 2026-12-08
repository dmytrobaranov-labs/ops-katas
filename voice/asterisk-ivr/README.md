# Block 3 Lab — Asterisk IVR, SIP/RTP & Voice Troubleshooting

Dec 2, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

**Статус (06.12.2026): на паузі.** Телеком-компанія, схоже, шукає реальний досвід з IVR. Повертаємось до лаби, якщо призначать технічну співбесіду. Інші лаби (Block 1, 2, 4, 5) від цього блоку не залежать.

Мета: за \~13–15 год підняти Asterisk у Docker, зібрати IVR з меню, чергою та voicemail, навчитися читати SIP/RTP-трейси й відтворити п'ять типових voice-інцидентів. Результат — вміння пройти call flow напам'ять і розповісти англійською, як ти діагностуєш дзвінок, де абонента не чути.

## Середовище (\~1 год)

Запускай Asterisk на Linux із Docker у режимі `network_mode: host`. Тоді SIP і RTP ходять напряму, без NAT Docker, і ти бачиш чисті трейси. NAT ми потім зламаємо навмисно, у кроці 5.

| Що | Рекомендація | Навіщо |
| --- | --- | --- |
| Хост для Asterisk | Ubuntu VM (VirtualBox/Hyper-V, мережевий адаптер **Bridged**) або Linux-ноутбук | VM отримує IP у твоїй домашній мережі, телефони бачать її напряму |
| Софтфон 1 (ext 1001) | Linphone desktop на Windows | Зручно дивитися налаштування кодеків і DTMF |
| Софтфон 2 (ext 1002) | Zoiper або Linphone на смартфоні в тому ж Wi-Fi | Другий абонент для дзвінків і черги |
| Аналіз | `sngrep` у контейнері, Wireshark на Windows | sngrep — швидкий погляд на SIP, Wireshark — SDP, RTP, якість звуку |

Якщо смартфона під рукою немає, другого абонента замінить сам Asterisk: команда `channel originate` дзвонить на твій софтфон і з'єднує його з IVR (крок 3).

**Безпека.** SIP-сканери в інтернеті знаходять відкритий порт 5060 за години й намагаються дзвонити за твій рахунок. Тому:

- Не відкривай 5060 і RTP-порти в інтернет: жодного port forwarding, жодного публічного IP.
- Паролі в конфігах нижче лабораторні, але не однакові з номерами.
- На VM з `ufw` дозволь доступ лише з локальної мережі: `sudo ufw allow from 192.168.0.0/16 to any port 5060 proto udp` і `sudo ufw allow from 192.168.0.0/16 to any port 10000:10100 proto udp`.

Запиши IP своєї VM (`ip -4 addr`). Далі він позначений як `<VM_IP>`.

## Крок 1: Docker-образ і конфіги (\~2 год)

Офіційного образу Asterisk немає, тож збираємо свій на Ubuntu 24.04 (Asterisk 20 LTS з пакета). Структура папки:

```
voice-lab/
├── Dockerfile
├── docker-compose.yml
├── captures/
└── conf/
    ├── modules.conf
    ├── logger.conf
    ├── rtp.conf
    ├── pjsip.conf
    ├── extensions.conf
    ├── queues.conf
    └── voicemail.conf
```

**Dockerfile** — Asterisk, звуки, а також sngrep, tcpdump, sox і espeak-ng (TTS для власних промптів):

```dockerfile
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y \
      asterisk asterisk-core-sounds-en-gsm asterisk-moh-opsound-gsm \
      sngrep tcpdump sox espeak-ng iproute2 \
 && rm -rf /var/lib/apt/lists/*
CMD ["asterisk", "-f", "-vvv"]
```

**docker-compose.yml:**

```yaml
services:
  asterisk:
    build: .
    container_name: asterisk
    network_mode: host
    cap_add: [NET_RAW, NET_ADMIN]
    volumes:
      - ./conf/modules.conf:/etc/asterisk/modules.conf
      - ./conf/logger.conf:/etc/asterisk/logger.conf
      - ./conf/rtp.conf:/etc/asterisk/rtp.conf
      - ./conf/pjsip.conf:/etc/asterisk/pjsip.conf
      - ./conf/extensions.conf:/etc/asterisk/extensions.conf
      - ./conf/queues.conf:/etc/asterisk/queues.conf
      - ./conf/voicemail.conf:/etc/asterisk/voicemail.conf
      - ./captures:/captures
```

**modules.conf** — вимикаємо старий chan\_sip, щоб він не забрав порт 5060 у PJSIP:

```ini
[modules]
autoload=yes
noload => chan_sip.so
```

**logger.conf** — у файл `full` пишемо й DTMF, знадобиться в кроці 5:

```ini
[general]
[logfiles]
console => notice,warning,error,verbose
full => notice,warning,error,debug,verbose,dtmf
```

**rtp.conf** — вузький діапазон RTP-портів, щоб легко фільтрувати й відкривати у файрволі:

```ini
[general]
rtpstart=10000
rtpend=10100
```

**pjsip.conf** — транспорт і два абоненти через шаблони:

```ini
[transport-udp]
type=transport
protocol=udp
bind=0.0.0.0:5060

[endpoint-tpl](!)
type=endpoint
context=internal
disallow=all
allow=ulaw,alaw
direct_media=no
dtmf_mode=rfc4733

[auth-tpl](!)
type=auth
auth_type=userpass

[aor-tpl](!)
type=aor
max_contacts=1
remove_existing=yes
qualify_frequency=30

[1001](endpoint-tpl)
auth=1001
aors=1001
callerid="Linphone" <1001>
[1001](auth-tpl)
username=1001
password=Lab-1001-Xq7
[1001](aor-tpl)

[1002](endpoint-tpl)
auth=1002
aors=1002
callerid="Mobile" <1002>
[1002](auth-tpl)
username=1002
password=Lab-1002-Kp4
[1002](aor-tpl)
```

**extensions.conf** — внутрішні номери, IVR і тестові номери для інцидентів:

```ini
[internal]
exten => 1001,1,Dial(PJSIP/1001,20)
 same => n,VoiceMail(1001@default,u)
 same => n,Hangup()

exten => 1002,1,Dial(PJSIP/1002,20)
 same => n,VoiceMail(1002@default,u)
 same => n,Hangup()

exten => 500,1,Goto(ivr,s,1)          ; IVR
exten => 600,1,Answer()
 same => n,Echo()                     ; ехо-тест: чуєш себе = RTP в обидва боки
exten => 8500,1,VoiceMailMain(${CALLERID(num)}@default)
 same => n,Hangup()

; тестові номери: Q.850-причина -> SIP-відповідь
exten => 9403,1,Hangup(21)   ; call rejected        -> 403
exten => 9404,1,Hangup(1)    ; unallocated number   -> 404
exten => 9408,1,Hangup(102)  ; recovery on timer    -> 408
exten => 9486,1,Hangup(17)   ; user busy            -> 486
exten => 9488,1,Hangup(58)   ; bearer cap not avail -> 488
exten => 9503,1,Hangup(34)   ; congestion           -> 503

[ivr]
exten => s,1,Answer()
 same => n,Set(TIMEOUT(digit)=3)
 same => n,Set(TIMEOUT(response)=7)
 same => n(menu),Background(custom/welcome)
 same => n,WaitExten()

exten => 1,1,Playback(queue-thankyou)
 same => n,Queue(support,,,,60)
 same => n,VoiceMail(1001@default,u)
 same => n,Hangup()

exten => 2,1,Dial(PJSIP/1002,20)
 same => n,VoiceMail(1002@default,u)
 same => n,Hangup()

exten => 3,1,VoiceMail(1001@default,u)
 same => n,Hangup()

exten => 9,1,Goto(s,menu)

exten => i,1,Playback(pbx-invalid)
 same => n,Goto(s,menu)

exten => t,1,Playback(vm-goodbye)
 same => n,Hangup()
```

**queues.conf:**

```ini
[support]
strategy=ringall
timeout=15
retry=5
musicclass=default
member => PJSIP/1002
```

**voicemail.conf:**

```ini
[general]
format=wav

[default]
1001 => 1234,User 1001
1002 => 1234,User 1002
```

**Запуск і перевірка:**

```bash
docker compose up -d --build
docker exec -it asterisk asterisk -rvvv     # консоль Asterisk (CLI)
```

У CLI:

```
core show version
module show like pjsip
pjsip show transports
pjsip show endpoints        ; обидва Unavailable — це нормально, телефони ще не зареєстровані
dialplan show ivr
```

Якщо порт 5060 зайнятий, подивись, хто його тримає: `ss -ulpn | grep 5060`. Конфіги можна правити без перезапуску контейнера: `pjsip reload`, `dialplan reload`, `module reload app_queue.so`.

## Крок 2: реєстрація, перший дзвінок, перше захоплення (\~2 год)

**2.1. Підготуй захоплення до реєстрації**, щоб побачити REGISTER з першого пакета. У другому терміналі:

```bash
docker exec -it asterisk sngrep -d any port 5060
```

**2.2. Зареєструй софтфони.** В обох: SIP-акаунт, сервер/домен `<VM_IP>`, транспорт UDP, логін `1001` або `1002`, пароль із `pjsip.conf`. У Linphone desktop обери «SIP account» (третьосторонній SIP-сервер), а не акаунт Linphone.

У sngrep має з'явитися обмін, а в CLI контакт:

```
REGISTER        ->  (без Authorization)
401 Unauthorized <-  (WWW-Authenticate: Digest, nonce=...)
REGISTER        ->  (Authorization: Digest username="1001", response=...)
200 OK          <-  (Contact, Expires)
```

```
pjsip show contacts        ; Avail + RTT від qualify (OPTIONS кожні 30 с)
pjsip show endpoint 1001
```

401 тут нормальний: це digest-челендж, а не помилка. Пароль ніколи не йде відкритим текстом, лише hash `response`. Окремо помітиш OPTIONS кожні 30 секунд: це `qualify_frequency`, яким Asterisk перевіряє, чи телефон живий.

**2.3. Перший дзвінок — ехо-тест.** З 1001 набери `600`. Чуєш себе із затримкою — значить, RTP ходить в обидва боки. Це перший тест, який варто робити при будь-якій скарзі на звук.

**2.4. Дзвінок 1001 → 1002** і повний pcap для Wireshark:

```bash
docker exec -it asterisk tcpdump -i any -w /captures/call-1001-1002.pcap \
  'udp port 5060 or udp portrange 10000-10100'
```

Поговори 10–15 секунд, поклади трубку, зупини tcpdump (Ctrl+C). Файл з'явиться в `voice-lab/captures/`. Скопіюй його на Windows і відкрий у Wireshark (розбір — у кроці 4).

**2.5. Що подивитися в CLI під час дзвінка:**

```
core show channels verbose   ; два канали: PJSIP/1001-... і PJSIP/1002-...
pjsip set logger on          ; повні SIP-повідомлення прямо в консолі
rtp set debug on             ; кожен RTP-пакет (вимкни: rtp set debug off)
```

Ключове спостереження: каналів **два**. Asterisk — це B2BUA (back-to-back user agent): він приймає дзвінок від 1001 як один SIP-діалог і робить новий дзвінок до 1002 як другий. Тому в sngrep ти бачиш два окремі Call-ID. У реальному телеком-оточенні так само поводяться SBC та IVR-платформи.

> Без смартфона: `channel originate PJSIP/1001 extension 500@internal` — Asterisk подзвонить на Linphone, і коли ти відповіси, з'єднає тебе з IVR.

## Крок 3: IVR — меню, DTMF, промпти, черга, voicemail (\~3 год)

**3.1. Згенеруй власний промпт через TTS.** Asterisk найкраще грає 8 kHz, mono, 16-bit WAV, тобто формат, сумісний з G.711 без перекодування. espeak-ng видає 22 kHz, тож перетворюємо через sox. Щоб промпти пережили перезбірку образу, додай у `docker-compose.yml` том `./sounds:/usr/share/asterisk/sounds/en/custom` і перезапусти контейнер.

```bash
docker exec -it asterisk bash
espeak-ng -w /tmp/welcome_raw.wav \
  "Welcome to the voice lab. For support, press 1. To call the mobile, press 2. To leave a message, press 3. To repeat, press 9."
sox /tmp/welcome_raw.wav -r 8000 -c 1 -b 16 -e signed-integer \
  /usr/share/asterisk/sounds/en/custom/welcome.wav
soxi /usr/share/asterisk/sounds/en/custom/welcome.wav   # перевір: 8000 Hz, 1 channel, 16-bit
```

У dialplan розширення файлу не пишеться: `Background(custom/welcome)`. Asterisk сам шукає файл у каталозі мови (`sounds/en/`) і вибирає формат, що потребує найменше перекодування.

**3.2. Пройди меню.** Набери `500` і перевір кожну гілку:

| Натискання | Що має статися | Що дивитися в CLI |
| --- | --- | --- |
| нічого 7 с | «goodbye» і відбій (розширення `t`) | `Goto (ivr,t,1)` у verbose-виводі |
| `7` | «invalid», меню знову (розширення `i`) | `Invalid extension '7'` |
| `9` | меню з початку | `Goto (ivr,s,menu)` |
| `2` | дзвонить 1002, без відповіді за 20 с — voicemail | `Dial(PJSIP/1002,20)` → `VoiceMail` |
| `3` | запис повідомлення для 1001 | `VoiceMail(1001@default,u)` |
| `1` | «thank you», черга, на 1002 дзвонить агент | `queue show support` |

**3.3. Черга.** Поки 1002 дзвонить, у CLI виконай `queue show support`. Ти побачиш абонента в черзі (callers), агента та його стан. Не відповідай на 1002: через 15 с (`timeout`) і паузу 5 с (`retry`) черга дзвонить знову, а через 60 с (п'ятий аргумент `Queue`) дзвінок іде у voicemail. Тепер відповідай з 1002 і подивись `core show channels`: абонент з'єднаний з агентом.

На співбесіді про черги питають так: «абоненти довго чекають, хоча агенти вільні». Перевіряєш стан агентів (`queue show`: paused, Unavailable, not in use), стратегію розподілу, `timeout`/`retry` і чи реально зареєстрований телефон агента.

**3.4. Voicemail.** Залиш повідомлення через гілку `3`, потім з 1001 набери `8500` (PIN `1234`) і прослухай його. Сам файл лежить у `/var/spool/asterisk/voicemail/default/1001/INBOX/`.

**3.5. DTMF у логах.** DTMF-цифри пишуться у `/var/log/asterisk/full` (ми ввімкнули `dtmf` у logger.conf):

```bash
docker exec -it asterisk grep -i dtmf /var/log/asterisk/full | tail
```

Зверни увагу на рядки на кшталт `DTMF begin '1' received` / `DTMF end '1' received`. Це перший доказ, до якого переходиш, коли «IVR не реагує на кнопки»: цифра дійшла до Asterisk чи ні.

**3.6. Міні-скрипт на bash** (заодно практика з курсу): порахувати дзвінки за кодами відповіді з pcap.

```bash
#!/usr/bin/env bash
# usage: ./sip-codes.sh capture.pcap
set -euo pipefail
f="${1:?pcap file required}"
[[ -f "$f" ]] || { echo "no such file: $f" >&2; exit 2; }
tshark -r "$f" -Y 'sip.Status-Code' -T fields -e sip.Status-Code \
  | sort | uniq -c | sort -rn
```

`tshark` можна поставити у VM (`sudo apt install tshark`) або запускати на Windows разом із Wireshark.

## Крок 4: call flow напам'ять — SIP, SDP, RTP (\~2 год)

Відкрий `call-1001-1002.pcap` у Wireshark: **Telephony → VoIP Calls →** виділи обидва дзвінки **→ Flow Sequence**. Маєш побачити таку картину (два діалоги, бо Asterisk — B2BUA):

```
 1001 (Linphone)            Asterisk (B2BUA)            1002 (Mobile)
      |--- INVITE (SDP offer) --->|                           |
      |<-- 401 Unauthorized ------|                           |
      |--- ACK ------------------>|                           |
      |--- INVITE + Authorization>|                           |
      |<-- 100 Trying ------------|                           |
      |                           |--- INVITE (SDP offer) --->|
      |                           |<-- 100 Trying ------------|
      |                           |<-- 180 Ringing -----------|
      |<-- 180 Ringing -----------|                           |
      |                           |<-- 200 OK (SDP answer) ---|
      |                           |--- ACK ------------------>|
      |<-- 200 OK (SDP answer) ---|                           |
      |--- ACK ------------------>|                           |
      |<======= RTP (G.711) =====>|<======= RTP (G.711) =====>|
      |--- BYE ------------------>|                           |
      |<-- 200 OK ----------------|--- BYE ------------------>|
      |                           |<-- 200 OK ----------------|
```

Що кожен крок означає:

- **INVITE** — пропозиція дзвінка; в тілі лежить SDP offer (які кодеки вмію, на яку IP-адресу і порт слати мені звук).
- **401 + повторний INVITE** — digest-автентифікація самого дзвінка (не лише реєстрації). Не помилка.
- **100 Trying** — «отримав, працюю», зупиняє ретрансмісії INVITE по UDP. Хоп-бай-хоп, не від кінцевого телефону.
- **180 Ringing** — телефон абонента дзвонить. Варіант **183 Session Progress** з SDP = early media: мережа грає звук ще до відповіді (сигнал виклику, оголошення оператора).
- **200 OK** — абонент відповів; в тілі SDP answer із вибраним кодеком. З цього моменту рахується тарифікація і CDR billsec.
- **ACK** — підтвердження 200 OK, завершує three-way handshake. Якщо ACK не дійшов, сторона повторює 200 OK, а через \~32 с розриває дзвінок. Класичний симптом NAT: «дзвінки обриваються рівно через 30 секунд».
- **RTP** — сам звук, окремі UDP-потоки в кожний бік, на адреси з SDP. SIP лише домовляється; якщо SIP ок, а звуку нема, дивись SDP і RTP.
- **BYE / 200 OK** — завершення. Хто надіслав BYE, той і поклав трубку: це перше питання в скарзі «дзвінок обірвався».

**SDP — що читати.** У Wireshark розгорни тіло INVITE → Session Description Protocol. Приклад (твої адреси та порти будуть інші):

```
c=IN IP4 192.168.1.50                    <- куди слати мені RTP
m=audio 7078 RTP/AVP 96 0 8 101           <- порт і список payload types за пріоритетом
a=rtpmap:96 opus/48000/2
a=rtpmap:0 PCMU/8000                     <- G.711 μ-law (ulaw)
a=rtpmap:8 PCMA/8000                     <- G.711 A-law (alaw, стандарт у Європі)
a=rtpmap:101 telephone-event/8000        <- DTMF за RFC 4733
a=fmtp:101 0-16
a=sendrecv                               <- напрямок: sendrecv / sendonly / recvonly / inactive (hold)
```

Порівняй offer із телефона та answer від Asterisk. В answer лишиться спільний кодек (`0` або `8`, бо у pjsip.conf ми дозволили лише ulaw/alaw) і `101`. Opus у відповіді зникне.

**RTP у Wireshark:**

1. **Telephony → RTP → RTP Streams**: має бути 4 потоки (по два на кожну ногу). Потоків три — це вже one-way audio.
2. Виділи потік → **Analyze**: Lost, Max Delta, Max Jitter. У локальній мережі втрат майже немає; у реальних скаргах на «роботизований звук» саме тут видно втрати та jitter.
3. **Telephony → VoIP Calls → Play Streams**: прослухай сам дзвінок із pcap. Для G.711 це працює без додаткових налаштувань.

**Вправа на запам'ятовування:** закрий панель і на папері намалюй ladder-діаграму вище з усіма кодами. Потім розкажи її вголос англійською за скриптом із шпаргалки в кінці. Повтори, поки не вийде без підглядання.

## Крок 5: типові voice-інциденти (\~3–4 год)

Кожен інцидент проходиш за схемою **зламай → зніми pcap → знайди причину в трейсі → виправ → поверни конфіг**. Для кожного запиши собі 3–4 рядки: симптом, що видно в трейсі, причина, фікс. Це готові історії для співбесіди. Деталі поведінки залежать від версії Asterisk і софтфона, тож якщо побачиш не те, що написано тут, запиши, що побачив насправді: розбіжність — теж хороший матеріал.

### 5.1. One-way audio / тиша

**Варіант A — неправильна IP-адреса в SDP.** У `pjsip.conf` до endpoint `1001` додай рядок `media_address=203.0.113.10` (адреса з тестового діапазону, її не існує), потім `pjsip reload`. Подзвони 1001 → 1002 і поговори.

- Симптом: 1001 чує 1002, а 1002 не чує 1001.
- У трейсі: в SDP, який Asterisk надсилає на 1001, стоїть `c=IN IP4 203.0.113.10`. Linphone шле свій звук на неіснуючу адресу. У Wireshark → RTP Streams лише 3 потоки замість 4.
- У реальності так виглядає NAT: телефон або сервер пише в SDP свою приватну адресу (192.168.x.x), і інша сторона шле RTP у нікуди.

**Варіант B — закриті RTP-порти.** Прибери `media_address`, зроби `pjsip reload` і на VM заблокуй RTP від телефону 1002:

```bash
sudo iptables -I INPUT -p udp -s <PHONE2_IP> --dport 10000:10100 -j DROP
# повернути: sudo iptables -D INPUT -p udp -s <PHONE2_IP> --dport 10000:10100 -j DROP
```

SIP проходить, дзвінок з'єднується, але звук від 1002 не доходить. З `rtp set debug on` у CLI видно лише пакети `Sent RTP`, а `Got RTP` від 1002 немає.

**Як лікують у продакшені:** `rtp_symmetric=yes`, `force_rport=yes`, `rewrite_contact=yes` на endpoint; `external_media_address`, `external_signaling_address` і `local_net` на транспорті; вимкнений SIP ALG на роутері; відкритий RTP-діапазон на firewall; media anchoring на SBC. Перший швидкий тест — ехо-номер `600`.

### 5.2. 488 Not Acceptable Here — кодеки не збіглися

До endpoint `1001` додай `disallow=all` і `allow=g722`, потім `pjsip reload`. У Linphone (налаштування → Audio → кодеки) **вимкни G722**. Подзвони з 1001 будь-куди.

- У трейсі: INVITE → 401 → INVITE з авторизацією → `488 Not Acceptable Here`. Дзвінок навіть не доходить до dialplan.
- У CLI: попередження про відсутність спільних кодеків — запиши точний текст.
- Фікс: узгодити списки кодеків. Або дозволити транскодування: якщо обидва кодеки дозволені на різних ногах, Asterisk перекодує сам, ціною CPU.
- Інші причини 488 у реальному житті: одна сторона вимагає SRTP, а інша шле RTP; непідтримуваний `ptime`; video-потік у SDP.

Швидка перевірка без зміни конфігів: номер `9488` (Q.850 cause 58 → 488).

### 5.3. Коди відповідей — що означає і де шукати

Набери тестові номери `9403`, `9404`, `9408`, `9486`, `9488`, `9503` і подивись відповіді в sngrep. Вони навмисно зроблені через `Hangup(<Q.850 cause>)`: так ти бачиш, як ISDN/SS7-причини мапляться на SIP-коди. Це прямий місток до питань про SS7.

| Код | Q.850 | Що означає | Де шукати причину в реальному житті |
| --- | --- | --- | --- |
| 403 Forbidden | 21 call rejected | Сервер зрозумів запит і відмовляє | IP не в whitelist оператора, заборонений напрямок (міжнародка, преміум), блок fail2ban, неправильна auth-політика транку |
| 404 Not Found | 1 unallocated number | Номера/розширення не існує | Немає збігу в dialplan чи маршрутизації, неправильний формат номера (+380… vs 0…), не той `context` на endpoint |
| 408 Request Timeout | 102 recovery on timer expiry | Немає фінальної відповіді вчасно | Кінцевий пристрій недосяжний, firewall/NAT ріже відповіді, «мертвий» контакт у реєстрації |
| 486 Busy Here | 17 user busy | Абонент зайнятий | Ліміт дзвінків, DND, агент уже в розмові |
| 488 Not Acceptable Here | 58 bearer capability not available | SDP неприйнятний | Кодеки, SRTP vs RTP, ptime |
| 503 Service Unavailable | 34 no circuit available | Сервер чи транк недоступний або перевантажений | Транк упав, вичерпано канали або CAPS, `Congestion()`, апстрім не відповідає |

Ще кілька кодів, які треба знати: **401/407** — нормальний digest-челендж; **480 Temporarily Unavailable** — абонент не зареєстрований; **487 Request Terminated** — абонент, що дзвонив, поклав трубку під час гудків (CANCEL); **603 Decline** — абонент натиснув «відхилити».

Живі версії: набери `7777` (404 з dialplan); на мобільному відхили вхідний дзвінок і подивись, що прийде, 486 чи 603; поклади трубку на 1001 під час гудків і знайди CANCEL → 487. Для 408: зареєструй 1002, увімкни на телефоні режим польоту й одразу подзвони на 1002. У sngrep побачиш ретрансмісії INVITE без відповіді приблизно 32 секунди (SIP Timer B).

### 5.4. DTMF не розпізнається в IVR

Три способи передати DTMF:

| Спосіб | Як іде | Типова проблема |
| --- | --- | --- |
| RFC 4733 (колишній RFC 2833) | Окремі RTP-події, payload type `telephone-event` у SDP | Не узгоджений у SDP, різний payload type (101 vs 96) між SBC і платформою, SBC вирізає події |
| SIP INFO | Окремі SIP-повідомлення INFO з тілом `application/dtmf-relay` | Одна сторона не підтримує або не чекає INFO |
| Inband | Тони просто в аудіопотоці | Ламається на стиснених кодеках (G.729, Opus) і при втратах пакетів |

Експеримент:

1. На endpoint `1001` встанови `dtmf_mode=info`, потім `pjsip reload`. Софтфон лиши на RFC 2833. Подзвони на `500` і натисни `1`.
2. Подивись, чи є `telephone-event` у SDP-відповіді Asterisk, чи з'являються INFO в sngrep і чи є рядки DTMF у `/var/log/asterisk/full`. Що саме зробить софтфон, залежить від клієнта — запиши.
3. Переключи софтфон на SIP INFO. У sngrep тепер видно INFO з `Signal=1`, і меню реагує.
4. Поверни `dtmf_mode=rfc4733`.

Логіка діагностики на співбесіді: «Спочатку перевіряю, чи цифра взагалі дійшла до платформи (лог DTMF). Не дійшла — дивлюся SDP: чи узгоджено `telephone-event` і з яким payload type, чи немає INFO. Дійшла, але меню не реагує — дивлюся логіку IVR: таймаути, контекст, подвоєння цифр, коли DTMF іде одночасно inband і RFC 4733».

### 5.5. Промпт не грає

- **Помилка в імені:** заміни `Background(custom/welcome)` на `Background(custom/welcom)`, `dialplan reload`, подзвони на `500`. У консолі буде попередження, що файл не знайдено в жодному форматі. IVR одразу переходить до `WaitExten`, і абонент чує тишу.
- **Неправильний формат:** зроби файл 44.1 kHz stereo і підстав його в dialplan:

```bash
sox /tmp/welcome_raw.wav -r 44100 -c 2 /usr/share/asterisk/sounds/en/custom/bad.wav
soxi /usr/share/asterisk/sounds/en/custom/bad.wav
```

Asterisk або відмовиться грати файл із попередженням про частоту, або зіграє його спотворено. Зафіксуй, що саме.

- **MP3:** покладений `welcome.mp3` без модуля `format_mp3` Asterisk не побачить.

Чекліст діагностики: шлях і каталог мови (`sounds/en/custom` vs `sounds/custom`, змінна `CHANNEL(language)`); формат (`soxi`: 8000 Hz, 1 channel, 16-bit); `core show file formats`; права на файл. І найважливіше: промпт «грає» за логом, а абонент нічого не чує — тоді проблема не у файлі, а в RTP (5.1). Перевір через ехо-номер `600`.

## Шпаргалка до співбесіди і чекліст (\~2 год)

**Скрипт «Walk me through a SIP call»** — розкажи вголос, \~1 хвилина:

> The caller's phone sends an INVITE with an SDP offer: the codecs it supports and the IP and port where it wants to receive audio. The server usually challenges it with 401, and the phone resends the INVITE with credentials. The server answers 100 Trying, routes the call and sends its own INVITE to the destination — on a B2BUA like Asterisk or an SBC these are two separate dialogs. The callee rings and sends 180 Ringing, or 183 with early media. When the callee answers, it sends 200 OK with the SDP answer — the chosen codec — and the caller confirms with ACK. Then audio flows as RTP directly to the addresses negotiated in SDP, one stream in each direction. The call ends with BYE and 200 OK, and whoever sends the BYE is the side that hung up.

**Скрипт «The caller hears nothing — how do you troubleshoot?»:**

> First I check whether signaling succeeded: did we get 200 OK and ACK? If the call drops after about 30 seconds, the ACK is probably lost, which is usually NAT. If signaling is fine, I look at media. I check the SDP for private IP addresses and the negotiated codec, then look at the RTP streams in Wireshark: four streams for a bridged call, or only three if one direction is missing. One-way audio usually means NAT, a wrong address in SDP, or a firewall blocking the RTP port range. I confirm with an echo test, fix the NAT settings or the firewall, and add the case to the runbook.

**Короткі відповіді, які варто знати напам'ять:**

| Питання | Відповідь |
| --- | --- |
| SIP vs RTP? | SIP — сигналізація (встановити, змінити, завершити дзвінок), RTP — сам медіапотік. SDP усередині SIP описує медіа. |
| Порти? | SIP: 5060 UDP/TCP, 5061 TLS. RTP: діапазон парних UDP-портів (у нас 10000–10100), RTCP — на наступному непарному. |
| G.711? | 64 kbit/s без стиснення, PCMU (μ-law, США) і PCMA (A-law, Європа), 8 kHz. Стандарт для IVR і транків, найкращий для inband DTMF і розпізнавання мовлення. |
| Що таке B2BUA / SBC? | B2BUA розриває дзвінок на дві незалежні ноги (Asterisk). SBC — B2BUA на межі мережі: безпека, NAT, нормалізація SIP, транскодування, контроль кількості дзвінків. |
| Що таке SS7? | Сигналізація традиційної телефонної мережі (PSTN). ISUP керує дзвінками: IAM ≈ INVITE, ACM ≈ 180, ANM ≈ 200 OK, REL ≈ BYE. Причини розриву — Q.850 cause codes, які мапляться на SIP-коди (17 → 486, 1 → 404, 34 → 503). |
| Як знайти дзвінок у логах? | За Call-ID, номерами From/To і часом; у CDR — за uniqueid або linkedid; потім SIP-трейс і RTP-аналіз. |

**Чекліст готовності** — відмічай по ходу:

- [ ] Asterisk у Docker піднімається з нуля за одну команду
- [ ] Обидва софтфони зареєстровані, можу пояснити 401 на REGISTER та INVITE
- [ ] IVR: меню, `i`/`t`, черга, voicemail працюють; бачу DTMF у лозі
- [ ] Власний TTS-промпт у правильному форматі (soxi показує 8 kHz mono)
- [ ] Малюю ladder-діаграму дзвінка з пам'яті, включно з B2BUA
- [ ] Читаю SDP: `c=`, `m=`, `rtpmap`, `telephone-event`, sendrecv
- [ ] У Wireshark: Flow Sequence, RTP Streams, Stream Analysis, Play Streams
- [ ] Відтворив one-way audio двома способами і знаю NAT-фікси
- [ ] Відтворив 488 і знаю ще дві причини, крім кодеків
- [ ] Пояснюю 401/403/404/408/480/486/487/488/503 і мапінг на Q.850
- [ ] Пройшов DTMF-експеримент, знаю три режими
- [ ] Відтворив «промпт не грає» і знаю чекліст
- [ ] Скрипт `sip-codes.sh` працює на моїх pcap
- [ ] Розказав обидва англійські скрипти вголос без підглядання
- [ ] Завантажив конфіги й короткий README у `ops-katas` на GitHub (без паролів)
