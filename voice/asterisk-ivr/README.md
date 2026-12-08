# Block 3 Lab — Asterisk IVR, SIP/RTP & Voice Troubleshooting

Dec 2, 2026 · Dmytro Baranov

**Status:** `AI-generated · To verify`

**Status (Dec 6, 2026): on hold.** The telecom company seems to be looking for real IVR experience. Come back to this lab if a technical interview is scheduled. The other labs (Block 1, 2, 4, 5) don't depend on this block.

Goal: in \~13–15 hours, run Asterisk in Docker, build an IVR with a menu, a queue and voicemail, learn to read SIP/RTP traces and reproduce five typical voice incidents. The result: you can walk through a call flow from memory and explain in English how you diagnose a call where the caller can't be heard.

## Environment (\~1 h)

Run Asterisk on Linux in Docker with `network_mode: host`. Then SIP and RTP flow directly, without Docker NAT, and you see clean traces. We will break NAT on purpose later, in step 5.

| What | Recommendation | Why |
| --- | --- | --- |
| Asterisk host | Ubuntu VM (VirtualBox/Hyper-V, **Bridged** network adapter) or a Linux laptop | The VM gets an IP in your home network, so the phones reach it directly |
| Softphone 1 (ext 1001) | Linphone desktop on Windows | Easy to inspect codec and DTMF settings |
| Softphone 2 (ext 1002) | Zoiper or Linphone on a smartphone on the same Wi-Fi | A second party for calls and the queue |
| Analysis | `sngrep` in the container, Wireshark on Windows | sngrep for a quick look at SIP, Wireshark for SDP, RTP and audio quality |

If you don't have a smartphone at hand, Asterisk itself can be the second party: `channel originate` calls your softphone and connects it to the IVR (step 3).

**Security.** SIP scanners on the internet find an open port 5060 within hours and try to make calls at your expense. So:

- Don't expose 5060 or the RTP ports to the internet: no port forwarding, no public IP.
- The passwords in the configs below are lab passwords, but they are not the same as the extension numbers.
- On the VM with `ufw`, allow access from the local network only: `sudo ufw allow from 192.168.0.0/16 to any port 5060 proto udp` and `sudo ufw allow from 192.168.0.0/16 to any port 10000:10100 proto udp`.

Write down your VM's IP (`ip -4 addr`). Below it is shown as `<VM_IP>`.

## Step 1: Docker image and configs (\~2 h)

There is no official Asterisk image, so we build our own on Ubuntu 24.04 (Asterisk 20 LTS from the package). Folder layout:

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

**Dockerfile** — Asterisk, sounds, plus sngrep, tcpdump, sox and espeak-ng (TTS for your own prompts):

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

**modules.conf** — disable the old chan\_sip so it doesn't take port 5060 away from PJSIP:

```ini
[modules]
autoload=yes
noload => chan_sip.so
```

**logger.conf** — the `full` file also logs DTMF; you will need it in step 5:

```ini
[general]
[logfiles]
console => notice,warning,error,verbose
full => notice,warning,error,debug,verbose,dtmf
```

**rtp.conf** — a narrow RTP port range that is easy to filter and to open in the firewall:

```ini
[general]
rtpstart=10000
rtpend=10100
```

**pjsip.conf** — the transport and two endpoints built from templates:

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

**extensions.conf** — internal extensions, the IVR and test numbers for incidents:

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
 same => n,Echo()                     ; echo test: you hear yourself = RTP flows both ways
exten => 8500,1,VoiceMailMain(${CALLERID(num)}@default)
 same => n,Hangup()

; test numbers: Q.850 cause -> SIP response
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

**Start and check:**

```bash
docker compose up -d --build
docker exec -it asterisk asterisk -rvvv     # Asterisk console (CLI)
```

In the CLI:

```
core show version
module show like pjsip
pjsip show transports
pjsip show endpoints        ; both Unavailable is normal, the phones aren't registered yet
dialplan show ivr
```

If port 5060 is taken, see who holds it: `ss -ulpn | grep 5060`. You can edit configs without restarting the container: `pjsip reload`, `dialplan reload`, `module reload app_queue.so`.

## Step 2: registration, first call, first capture (\~2 h)

**2.1. Start the capture before registering** so you see REGISTER from the first packet. In a second terminal:

```bash
docker exec -it asterisk sngrep -d any port 5060
```

**2.2. Register the softphones.** In both: SIP account, server/domain `<VM_IP>`, UDP transport, username `1001` or `1002`, password from `pjsip.conf`. In Linphone desktop choose "SIP account" (third-party SIP server), not a Linphone account.

sngrep should show the exchange, and the CLI the contact:

```
REGISTER        ->  (no Authorization)
401 Unauthorized <-  (WWW-Authenticate: Digest, nonce=...)
REGISTER        ->  (Authorization: Digest username="1001", response=...)
200 OK          <-  (Contact, Expires)
```

```
pjsip show contacts        ; Avail + RTT from qualify (OPTIONS every 30 s)
pjsip show endpoint 1001
```

The 401 here is normal: it is a digest challenge, not an error. The password never travels in clear text, only the `response` hash. You will also notice OPTIONS every 30 seconds: that is `qualify_frequency`, which Asterisk uses to check whether the phone is alive.

**2.3. First call: the echo test.** From 1001 dial `600`. If you hear yourself with a delay, RTP flows both ways. This is the first test to run on any audio complaint.

**2.4. Call 1001 → 1002** and a full pcap for Wireshark:

```bash
docker exec -it asterisk tcpdump -i any -w /captures/call-1001-1002.pcap \
  'udp port 5060 or udp portrange 10000-10100'
```

Talk for 10–15 seconds, hang up and stop tcpdump (Ctrl+C). The file appears in `voice-lab/captures/`. Copy it to Windows and open it in Wireshark (the analysis is in step 4).

**2.5. What to look at in the CLI during the call:**

```
core show channels verbose   ; two channels: PJSIP/1001-... and PJSIP/1002-...
pjsip set logger on          ; full SIP messages right in the console
rtp set debug on             ; every RTP packet (turn off: rtp set debug off)
```

The key observation: there are **two** channels. Asterisk is a B2BUA (back-to-back user agent): it accepts the call from 1001 as one SIP dialog and makes a new call to 1002 as a second one. That is why sngrep shows two separate Call-IDs. SBCs and IVR platforms in a real telecom environment behave the same way.

> Without a smartphone: `channel originate PJSIP/1001 extension 500@internal` — Asterisk calls Linphone and, when you answer, connects you to the IVR.

## Step 3: IVR — menu, DTMF, prompts, queue, voicemail (\~3 h)

**3.1. Generate your own prompt with TTS.** Asterisk plays 8 kHz, mono, 16-bit WAV best, a format compatible with G.711 without transcoding. espeak-ng outputs 22 kHz, so we convert with sox. To keep the prompts across image rebuilds, add the volume `./sounds:/usr/share/asterisk/sounds/en/custom` to `docker-compose.yml` and restart the container.

```bash
docker exec -it asterisk bash
espeak-ng -w /tmp/welcome_raw.wav \
  "Welcome to the voice lab. For support, press 1. To call the mobile, press 2. To leave a message, press 3. To repeat, press 9."
sox /tmp/welcome_raw.wav -r 8000 -c 1 -b 16 -e signed-integer \
  /usr/share/asterisk/sounds/en/custom/welcome.wav
soxi /usr/share/asterisk/sounds/en/custom/welcome.wav   # check: 8000 Hz, 1 channel, 16-bit
```

In the dialplan you don't write the file extension: `Background(custom/welcome)`. Asterisk looks for the file in the language directory (`sounds/en/`) and picks the format that needs the least transcoding.

**3.2. Walk the menu.** Dial `500` and check every branch:

| Key press | What should happen | What to look for in the CLI |
| --- | --- | --- |
| nothing for 7 s | "goodbye" and hang-up (extension `t`) | `Goto (ivr,t,1)` in the verbose output |
| `7` | "invalid", the menu again (extension `i`) | `Invalid extension '7'` |
| `9` | the menu from the start | `Goto (ivr,s,menu)` |
| `2` | rings 1002, no answer within 20 s goes to voicemail | `Dial(PJSIP/1002,20)` → `VoiceMail` |
| `3` | record a message for 1001 | `VoiceMail(1001@default,u)` |
| `1` | "thank you", the queue, the agent rings on 1002 | `queue show support` |

**3.3. The queue.** While 1002 is ringing, run `queue show support` in the CLI. You will see the caller in the queue (callers), the agent and its state. Don't answer on 1002: after 15 s (`timeout`) and a 5 s pause (`retry`) the queue rings again, and after 60 s (the fifth `Queue` argument) the call goes to voicemail. Now answer on 1002 and look at `core show channels`: the caller is connected to the agent.

In interviews, queue questions sound like this: "callers wait a long time although agents are free". You check the agents' state (`queue show`: paused, Unavailable, not in use), the distribution strategy, `timeout`/`retry` and whether the agent's phone is actually registered.

**3.4. Voicemail.** Leave a message through branch `3`, then dial `8500` from 1001 (PIN `1234`) and listen to it. The file itself is in `/var/spool/asterisk/voicemail/default/1001/INBOX/`.

**3.5. DTMF in the logs.** DTMF digits are written to `/var/log/asterisk/full` (we enabled `dtmf` in logger.conf):

```bash
docker exec -it asterisk grep -i dtmf /var/log/asterisk/full | tail
```

Look for lines like `DTMF begin '1' received` / `DTMF end '1' received`. This is the first evidence you go to when "the IVR doesn't react to buttons": did the digit reach Asterisk or not.

**3.6. A small bash script** (also practice from the course): count calls by response code in a pcap.

```bash
#!/usr/bin/env bash
# usage: ./sip-codes.sh capture.pcap
set -euo pipefail
f="${1:?pcap file required}"
[[ -f "$f" ]] || { echo "no such file: $f" >&2; exit 2; }
tshark -r "$f" -Y 'sip.Status-Code' -T fields -e sip.Status-Code \
  | sort | uniq -c | sort -rn
```

You can install `tshark` in the VM (`sudo apt install tshark`) or run it on Windows together with Wireshark.

## Step 4: the call flow from memory — SIP, SDP, RTP (\~2 h)

Open `call-1001-1002.pcap` in Wireshark: **Telephony → VoIP Calls →** select both calls **→ Flow Sequence**. You should see this picture (two dialogs, because Asterisk is a B2BUA):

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

What each step means:

- **INVITE** — the call offer; its body carries the SDP offer (which codecs I support and which IP address and port to send my audio to).
- **401 + a second INVITE** — digest authentication of the call itself (not only the registration). Not an error.
- **100 Trying** — "received, working on it"; stops INVITE retransmissions over UDP. Hop-by-hop, not from the far-end phone.
- **180 Ringing** — the called phone is ringing. The **183 Session Progress** variant with SDP is early media: the network plays audio before the answer (ringback, an operator announcement).
- **200 OK** — the callee answered; the body carries the SDP answer with the chosen codec. Charging and CDR billsec start from here.
- **ACK** — confirms the 200 OK and completes the three-way handshake. If the ACK doesn't arrive, the far side repeats the 200 OK and tears the call down after \~32 s. The classic NAT symptom: "calls drop after exactly 30 seconds".
- **RTP** — the audio itself, separate UDP streams in each direction, to the addresses from the SDP. SIP only negotiates; if SIP is fine but there is no audio, look at SDP and RTP.
- **BYE / 200 OK** — the end. Whoever sent the BYE hung up: that is the first question on a "the call dropped" complaint.

**SDP — what to read.** In Wireshark expand the INVITE body → Session Description Protocol. Example (your addresses and ports will differ):

```
c=IN IP4 192.168.1.50                    <- where to send RTP to me
m=audio 7078 RTP/AVP 96 0 8 101           <- port and payload types in order of preference
a=rtpmap:96 opus/48000/2
a=rtpmap:0 PCMU/8000                     <- G.711 μ-law (ulaw)
a=rtpmap:8 PCMA/8000                     <- G.711 A-law (alaw, the standard in Europe)
a=rtpmap:101 telephone-event/8000        <- DTMF per RFC 4733
a=fmtp:101 0-16
a=sendrecv                               <- direction: sendrecv / sendonly / recvonly / inactive (hold)
```

Compare the offer from the phone with the answer from Asterisk. The answer keeps only a common codec (`0` or `8`, because pjsip.conf allows only ulaw/alaw) and `101`. Opus disappears from the answer.

**RTP in Wireshark:**

1. **Telephony → RTP → RTP Streams**: there should be 4 streams (two per leg). Three streams already means one-way audio.
2. Select a stream → **Analyze**: Lost, Max Delta, Max Jitter. On a local network there is almost no loss; in real "robotic audio" complaints this is where you see loss and jitter.
3. **Telephony → VoIP Calls → Play Streams**: listen to the call itself from the pcap. For G.711 this works with no extra setup.

**Memorization exercise:** close the panel and draw the ladder diagram above on paper with all the codes. Then tell it out loud in English using the script from the cheat sheet at the end. Repeat until you can do it without looking.

## Step 5: typical voice incidents (\~3–4 h)

Work through each incident as **break → capture a pcap → find the cause in the trace → fix → restore the config**. For each one, write yourself 3–4 lines: symptom, what the trace shows, cause, fix. These are ready-made interview stories. Exact behaviour depends on the Asterisk and softphone versions, so if you see something other than what is written here, write down what you actually saw: a discrepancy is good material too.

### 5.1. One-way audio / silence

**Variant A — a wrong IP address in SDP.** In `pjsip.conf` add the line `media_address=203.0.113.10` to endpoint `1001` (an address from the test range that doesn't exist), then `pjsip reload`. Call 1001 → 1002 and talk.

- Symptom: 1001 hears 1002, but 1002 doesn't hear 1001.
- In the trace: the SDP that Asterisk sends to 1001 has `c=IN IP4 203.0.113.10`. Linphone sends its audio to a non-existent address. Wireshark → RTP Streams shows only 3 streams instead of 4.
- In real life this is what NAT looks like: the phone or the server puts its private address (192.168.x.x) into SDP, and the other side sends RTP into nowhere.

**Variant B — closed RTP ports.** Remove `media_address`, run `pjsip reload` and on the VM block RTP from phone 1002:

```bash
sudo iptables -I INPUT -p udp -s <PHONE2_IP> --dport 10000:10100 -j DROP
# to restore: sudo iptables -D INPUT -p udp -s <PHONE2_IP> --dport 10000:10100 -j DROP
```

SIP goes through and the call connects, but audio from 1002 doesn't arrive. With `rtp set debug on` the CLI shows only `Sent RTP` packets and no `Got RTP` from 1002.

**How it is fixed in production:** `rtp_symmetric=yes`, `force_rport=yes`, `rewrite_contact=yes` on the endpoint; `external_media_address`, `external_signaling_address` and `local_net` on the transport; SIP ALG turned off on the router; the RTP range opened on the firewall; media anchoring on the SBC. The first quick test is the echo number `600`.

### 5.2. 488 Not Acceptable Here — no common codec

Add `disallow=all` and `allow=g722` to endpoint `1001`, then `pjsip reload`. In Linphone (settings → Audio → codecs) **turn off G722**. Call anywhere from 1001.

- In the trace: INVITE → 401 → INVITE with authorization → `488 Not Acceptable Here`. The call doesn't even reach the dialplan.
- In the CLI: a warning about no common codecs — write down the exact text.
- Fix: align the codec lists. Or allow transcoding: if both codecs are allowed on different legs, Asterisk transcodes itself, at the cost of CPU.
- Other real-life causes of 488: one side requires SRTP while the other sends RTP; an unsupported `ptime`; a video stream in the SDP.

A quick check without changing configs: number `9488` (Q.850 cause 58 → 488).

### 5.3. Response codes — what they mean and where to look

Dial the test numbers `9403`, `9404`, `9408`, `9486`, `9488`, `9503` and look at the responses in sngrep. They are deliberately made with `Hangup(<Q.850 cause>)`, so you see how ISDN/SS7 causes map to SIP codes. This is a direct bridge to questions about SS7.

| Code | Q.850 | What it means | Where to look for the cause in real life |
| --- | --- | --- | --- |
| 403 Forbidden | 21 call rejected | The server understood the request and refuses it | IP not on the carrier's whitelist, a barred destination (international, premium), a fail2ban block, a wrong trunk auth policy |
| 404 Not Found | 1 unallocated number | The number/extension doesn't exist | No match in the dialplan or routing, a wrong number format (+380… vs 0…), the wrong `context` on the endpoint |
| 408 Request Timeout | 102 recovery on timer expiry | No final response in time | The end device is unreachable, a firewall/NAT drops responses, a "dead" contact in the registration |
| 486 Busy Here | 17 user busy | The callee is busy | Call limit, DND, the agent is already on a call |
| 488 Not Acceptable Here | 58 bearer capability not available | The SDP is not acceptable | Codecs, SRTP vs RTP, ptime |
| 503 Service Unavailable | 34 no circuit available | The server or trunk is unavailable or overloaded | The trunk is down, channels or CAPS are exhausted, `Congestion()`, the upstream doesn't respond |

A few more codes to know: **401/407** — the normal digest challenge; **480 Temporarily Unavailable** — the callee is not registered; **487 Request Terminated** — the caller hung up while it was ringing (CANCEL); **603 Decline** — the callee pressed "decline".

Live versions: dial `7777` (404 from the dialplan); on the mobile, decline an incoming call and see what arrives, 486 or 603; hang up on 1001 while it is ringing and find CANCEL → 487. For 408: register 1002, put the phone into airplane mode and call 1002 right away. In sngrep you will see INVITE retransmissions with no response for about 32 seconds (SIP Timer B).

### 5.4. DTMF not recognized in the IVR

Three ways to send DTMF:

| Method | How it travels | Typical problem |
| --- | --- | --- |
| RFC 4733 (formerly RFC 2833) | Separate RTP events, payload type `telephone-event` in SDP | Not negotiated in SDP, a different payload type (101 vs 96) between the SBC and the platform, the SBC strips the events |
| SIP INFO | Separate SIP INFO messages with an `application/dtmf-relay` body | One side doesn't support or doesn't expect INFO |
| Inband | Tones inside the audio stream | Breaks on compressed codecs (G.729, Opus) and with packet loss |

Experiment:

1. Set `dtmf_mode=info` on endpoint `1001`, then `pjsip reload`. Leave the softphone on RFC 2833. Call `500` and press `1`.
2. Check whether `telephone-event` is in Asterisk's SDP answer, whether INFO appears in sngrep and whether there are DTMF lines in `/var/log/asterisk/full`. What exactly the softphone does depends on the client — write it down.
3. Switch the softphone to SIP INFO. sngrep now shows INFO with `Signal=1`, and the menu reacts.
4. Set `dtmf_mode=rfc4733` back.

Diagnostic logic for the interview: "First I check whether the digit reached the platform at all (the DTMF log). If it didn't, I look at the SDP: is `telephone-event` negotiated and with which payload type, is INFO missing. If it arrived but the menu doesn't react, I look at the IVR logic: timeouts, context, doubled digits when DTMF is sent both inband and as RFC 4733."

### 5.5. The prompt doesn't play

- **A typo in the name:** change `Background(custom/welcome)` to `Background(custom/welcom)`, `dialplan reload`, call `500`. The console shows a warning that the file wasn't found in any format. The IVR goes straight to `WaitExten`, and the caller hears silence.
- **A wrong format:** make a 44.1 kHz stereo file and put it into the dialplan:

```bash
sox /tmp/welcome_raw.wav -r 44100 -c 2 /usr/share/asterisk/sounds/en/custom/bad.wav
soxi /usr/share/asterisk/sounds/en/custom/bad.wav
```

Asterisk either refuses to play the file with a sample-rate warning or plays it distorted. Record which one.

- **MP3:** Asterisk won't see a `welcome.mp3` without the `format_mp3` module.

Diagnostic checklist: the path and the language directory (`sounds/en/custom` vs `sounds/custom`, the `CHANNEL(language)` variable); the format (`soxi`: 8000 Hz, 1 channel, 16-bit); `core show file formats`; file permissions. And most important: if the log says the prompt "plays" but the caller hears nothing, the problem is not the file but RTP (5.1). Check with the echo number `600`.

## Interview cheat sheet and checklist (\~2 h)

**Script "Walk me through a SIP call"** — say it out loud, \~1 minute:

> The caller's phone sends an INVITE with an SDP offer: the codecs it supports and the IP and port where it wants to receive audio. The server usually challenges it with 401, and the phone resends the INVITE with credentials. The server answers 100 Trying, routes the call and sends its own INVITE to the destination — on a B2BUA like Asterisk or an SBC these are two separate dialogs. The callee rings and sends 180 Ringing, or 183 with early media. When the callee answers, it sends 200 OK with the SDP answer — the chosen codec — and the caller confirms with ACK. Then audio flows as RTP directly to the addresses negotiated in SDP, one stream in each direction. The call ends with BYE and 200 OK, and whoever sends the BYE is the side that hung up.

**Script "The caller hears nothing — how do you troubleshoot?":**

> First I check whether signaling succeeded: did we get 200 OK and ACK? If the call drops after about 30 seconds, the ACK is probably lost, which is usually NAT. If signaling is fine, I look at media. I check the SDP for private IP addresses and the negotiated codec, then look at the RTP streams in Wireshark: four streams for a bridged call, or only three if one direction is missing. One-way audio usually means NAT, a wrong address in SDP, or a firewall blocking the RTP port range. I confirm with an echo test, fix the NAT settings or the firewall, and add the case to the runbook.

**Short answers worth knowing by heart:**

| Question | Answer |
| --- | --- |
| SIP vs RTP? | SIP is signalling (set up, change, end a call); RTP is the media stream itself. SDP inside SIP describes the media. |
| Ports? | SIP: 5060 UDP/TCP, 5061 TLS. RTP: a range of even UDP ports (10000–10100 here), RTCP on the next odd port. |
| G.711? | 64 kbit/s uncompressed, PCMU (μ-law, US) and PCMA (A-law, Europe), 8 kHz. The standard for IVR and trunks, the best for inband DTMF and speech recognition. |
| What is a B2BUA / SBC? | A B2BUA splits a call into two independent legs (Asterisk). An SBC is a B2BUA at the network edge: security, NAT, SIP normalization, transcoding, call admission control. |
| What is SS7? | Signalling of the traditional telephone network (PSTN). ISUP controls calls: IAM ≈ INVITE, ACM ≈ 180, ANM ≈ 200 OK, REL ≈ BYE. Release causes are Q.850 cause codes, which map to SIP codes (17 → 486, 1 → 404, 34 → 503). |
| How do you find a call in the logs? | By Call-ID, From/To numbers and time; in the CDR by uniqueid or linkedid; then the SIP trace and RTP analysis. |

**Readiness checklist** — tick as you go:

- [ ] Asterisk in Docker comes up from scratch with one command
- [ ] Both softphones are registered; I can explain the 401 on REGISTER and INVITE
- [ ] IVR: menu, `i`/`t`, queue and voicemail work; I see DTMF in the log
- [ ] My own TTS prompt in the right format (soxi shows 8 kHz mono)
- [ ] I draw the call ladder diagram from memory, including the B2BUA
- [ ] I read SDP: `c=`, `m=`, `rtpmap`, `telephone-event`, sendrecv
- [ ] In Wireshark: Flow Sequence, RTP Streams, Stream Analysis, Play Streams
- [ ] Reproduced one-way audio two ways and know the NAT fixes
- [ ] Reproduced 488 and know two more causes besides codecs
- [ ] I explain 401/403/404/408/480/486/487/488/503 and the mapping to Q.850
- [ ] Did the DTMF experiment and know the three modes
- [ ] Reproduced "the prompt doesn't play" and know the checklist
- [ ] The `sip-codes.sh` script works on my pcaps
- [ ] Told both English scripts out loud without looking
- [ ] Uploaded the configs and a short README to `ops-katas` on GitHub (no passwords)
