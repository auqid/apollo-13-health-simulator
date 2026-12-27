# Asset sources

The historical photographs and archival recordings below come from NASA. The soundtrack,
illustrations and simulated hardware are separate game assets. No material from the film is used.

## Simulator assets

- [Earth, clouds, lunar imagery and elevation data](SPACE_SOURCES.md) credit the NASA products
  used by the 3D renderer. The camera paths, spacecraft geometry and lighting are reconstructions.
- `images/apollo_insignia.svg` uses the NASA mission emblem in the
  [Wikimedia Commons vector version](https://commons.wikimedia.org/wiki/File:Apollo_13-insignia.svg)
  by Peppeg. `ui/wordmark.svg` and the app icon were designed for this project.
- The [Apollo 13 Flight Journal](https://www.apollojournals.org/afj/ap13fj/15day4-mailbox.html)
  describes the bypass plug at GET 090:44:18 and 091:10:53. Houston mentioned a sock, and
  the crew used towel cloth. The exercise builds one adapter.
- Sound generated two original instrumental cues, `audio/earthrise.mp3` for the menu and debrief
  and `audio/flight.mp3` for the hands-on tasks. The cabin fan loop in `audio/cabin.mp3`
  and engine vibration in `audio/thrust.mp3` are also original Sound effects. The engine
  sound represents vibration heard inside the cabin. The game synthesizes relay switches,
  Quindar tones, a heartbeat, breathing, alarms and an impact thud.
- [Title illustration](images/earthrise.png) was created with the built-in image generator.
  It illustrates the mission and is separate from the 3D flight model.

### Title illustration prompt

```text
Use case: historical-scene. Asset type: full bleed key art background for an original spaceflight simulator title screen. Create a breathtaking, photorealistic wide 16:9 2048x1152 space photograph, no typography. A magnificent historically faithful 1970 Apollo 13 spacecraft suspended over a raking sunlit lunar horizon, with a tiny blue and white half-lit Earth rising far behind it.
Critical layout: the entire LEFT 47% is extremely dark empty negative space, deep black sky with very few pinprick stars, reserved for UI later. On the RIGHT half, one complete large gleaming docked Apollo spacecraft fills from x=51% to 92%, y=17% to 69%, framed beautifully and seen from the side in a three-quarter view. It points diagonally down to the left. Its single dark flared engine bell is at upper right, attached to a silver-white cylindrical service module with precise panel texture and a small US flag marking, silver mirror conical command module at its left end docked nose-to-nose to a spidery angular lunar module, its squat octagonal base wrapped in shimmering crinkled gold and black foil with folded legs at lower left. This is the real Apollo configuration in flight, no wings, no solar panels. The craft is the star. A small and distant jewel-blue Earth with white cloud swirls is about 4% frame width, near x=60%, y=23%, set apart in empty sky. The Moon's curved horizon arcs up from near the bottom left corner to 50% height at far right edge. The lunar surface in lower right has beautifully etched craters, long charcoal shadows, cool slate-grey ridges in relief, fading to black towards the left and bottom edges.
Lighting: Near-black deep space, no nebulae. Brilliant hard warm sunlight from off-frame upper right glances across white and silver metal with dark cool reflective shadows, thin golden halation catching the edge of the ship. Crisp micro detail of a large-format 70mm photograph, rich blacks, epic scale, powerful feeling of solitude and danger, restrained fine film grain. Lifelike, tactile. No lettering, no titles, no UI, no borders, no illustration, no lens flare, no fire, no people, no extra vehicles.
```

## Photos (`assets/images/`)

| File | NASA ID | What it shows | Source |
|---|---|---|---|
| `crew_portrait.jpg` | S70-36485 | The crew, left to right: Jim Lovell, Jack Swigert, Fred Haise. Official pre-flight portrait, April 1970. | https://images-assets.nasa.gov/image/S70-36485/S70-36485~orig.jpg |
| `face_lovell.jpg` | S70-34268 | Jim Lovell in his pressure suit at the launch pad while training for Apollo 13, April 1970, for the sensor panel and his subtitles (NASA notes it is not his official portrait). The name tag reads LOVELL. Cropped from the 3448 x 4524 original at x 512, y 1112, 2184 x 2728, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S70-34268/S70-34268~orig.jpg |
| `face_swigert.jpg` | S71-52266 | Jack Swigert in his pressure suit, official portrait from December 1971, about 20 months after the flight. He joined the crew two days before launch, and no 1970 suit portrait of him is in NASA's library. The name tag reads J. SWIGERT. Cropped from the 3280 x 4100 original at x 960, y 688, 1328 x 1656, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S71-52266/S71-52266~orig.jpg |
| `face_haise.jpg` | S70-34267 | Fred Haise in his pressure suit at the launch pad while training for Apollo 13, April 1970, from the same session as Lovell's (NASA notes it is not his official portrait). The name tag reads HAISE. Cropped from the 3492 x 4572 original at x 504, y 1120, 2280 x 2848, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S70-34267/S70-34267~orig.jpg |
| `face_lousma.jpg` | S71-52262 | CAPCOM Jack Lousma, for his subtitles. Official portrait, December 1971, about 20 months after the flight (no individual 1970 portrait was found). The suit name tag reads J. LOUSMA. Cropped from the 3084 x 3855 original at x 777, y 300, 1308 x 1635, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S71-52262/S71-52262~orig.jpg |
| `face_kerwin.jpg` | S71-52264 | CAPCOM Joe Kerwin, for his subtitles. Official portrait, 1971 (NASA gives only the year). The suit name tag reads J. KERWIN. Cropped from the 6553 x 8256 original at x 1279, y 652, 2714 x 3393, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S71-52264/S71-52264~orig.jpg |
| `face_brand.jpg` | S71-51263 | CAPCOM Vance Brand, for his subtitles. Official portrait, 21 September 1971. The suit name tag reads V. BRAND. Cropped from the 3118 x 3897 original at x 709, y 154, 1622 x 2028, scaled to 240 x 300. | https://images-assets.nasa.gov/image/S71-51263/S71-51263~orig.jpg |
| `moon_far_side.jpg` | AS13-60-8659 | The crater Tsiolkovsky on the lunar far side, photographed by the crew during the pass around the Moon. | https://images-assets.nasa.gov/image/as13-60-8659/as13-60-8659~orig.jpg |
| `co2_adapter.jpg` | AS13-62-8929 | The improvised "mail box" adapter in the Lunar Module that let the crew use the Command Module's lithium hydroxide canisters. NASA's library copy is mirrored (the "SUIT GAS DIVERTER" label reads backwards); this file is flipped back, checked against the LPI scan of the same frame. | https://images-assets.nasa.gov/image/as13-62-8929/as13-62-8929~orig.jpg |
| `aquarius_cabin.jpg` | AS13-62-8990 | Jim Lovell in the Lunar Module cabin. Taken after the mail box photo on the same magazine; no time or temperature is given. Caption from the Apollo Flight Journal photo index. | https://www.lpi.usra.edu/resources/apollo/images/print/AS13/62/8990.jpg (scan: NASA-JSC Image Science and Analysis Laboratory) |
| `service_module.jpg` | AS13-58-8464 | The damaged Service Module after jettison, with the Sector 4 panel blown away. Cropped from the original 4400 x 4600 frame (x 1867, y 2033, 1280 x 720) and scaled to 1920 x 1080. | https://images-assets.nasa.gov/image/as13-58-8464/as13-58-8464~orig.jpg |
| `aquarius_jettison.jpg` | AS13-59-8564 | The Lunar Module Aquarius seen from the Command Module shortly after it was jettisoned. Black and white. | https://www.lpi.usra.edu/resources/apollo/images/print/AS13/59/8564.jpg (scan: NASA-JSC Image Science and Analysis Laboratory) |
| `mission_control_parachutes.jpg` | S70-35471 | Flight controllers in the Mission Operations Control Room just before splashdown, with the parachutes on the main screen. | https://images-assets.nasa.gov/image/S70-35471/S70-35471~orig.jpg |
| `parachutes.jpg` | S70-35638 | The Command Module splashing down under its three main parachutes in the South Pacific. | https://images-assets.nasa.gov/image/S70-35638/S70-35638~orig.jpg |
| `recovery.jpg` | S70-35651 | Jack Swigert lifted toward a recovery helicopter in a net while Jim Lovell waits in the life raft beside the Command Module, with Navy swimmers. 17 April 1970. | https://images-assets.nasa.gov/image/S70-35651/S70-35651~orig.jpg |
| `crew_on_deck.jpg` | S70-35614 | Fred Haise, Jim Lovell and Jack Swigert (left to right) step out of the recovery helicopter onto USS Iwo Jima. Black and white. | https://images-assets.nasa.gov/image/S70-35614/S70-35614~orig.jpg |

## Crew quotes (timeskip captions in `data/events.json`)

The words are verbatim from the Apollo 13 Flight Journal transcript
(https://www.apollojournals.org/afj/ap13fj/) at the GET it gives; editors' notes such as
"[Pause.]" are left out because they were not spoken. Each has its recording, cut from NASA's
Mission Control 30-track tapes, CAPCOM loop (channel 15), on the Internet Archive, and made like
the clips below (mono, -16 LUFS, short fades, no noise reduction). GET on the tape comes from
Apollo in Real Time's tape alignment and matches the Flight Journal to within about 1 s, except
where noted. The LM downlink is often noisy; the subtitles carry the words, and where speech-to-text
on the noisy audio heard something slightly different, the Flight Journal wording is kept.

| File | GET | Speaker | Tape, offset into the file | Flight Journal page | Notes |
|---|---|---|---|---|---|
| `quote_068_lovell.mp3` | 068:03:33 | Lovell | T926 HR1U, 13189.6 s | `11day3-minimise-power.html` | To his crewmates, picked up on the open loop. Noisy; ends early to leave out a click and a Mission Control voice. |
| `quote_071_haise.mp3` | 071:06:34 | Haise | T926 HR1U, 24170.9 s | `11day3-minimise-power.html` | To Kerwin. Very faint: only "...space station" is clear. Kerwin's laugh is cut. |
| `quote_085_lousma_lovell.mp3` | 085:51:21, 085:51:28 | Lousma, Lovell | T924 HR1L, 17409.5 s and 17415.7 s | `14day4-homeward.html` | The 5.3 s of hiss between the lines is shortened to 1.5 s, with a 0.1 s crossfade. Lousma is clear, Lovell noisy. |
| `quote_092_swigert.mp3` | 092:00:12 | Swigert | T924 HR1L, 39539.4 s | `15day4-mailbox.html` | While copying a switch list from Kerwin. Noisy; a hesitation ("It's, uh,") the transcript leaves out. |
| `quote_112_haise.mp3` | 112:12:16 | Haise | T921 HR1U, 52310.7 s | `21day5-batterycharge.html` | To Lousma. Clear. On the tape it is at 112:12:20; the Flight Journal's times run 4-6 s early around here. Starts with an "And" the transcript leaves out. The "..." is in the transcript. |
| `quote_117_lovell.mp3` | 117:51:24 | Lovell | T716 HR1L, 13086.9 s | `21day5-batterycharge.html` | To Kerwin. Noisy in the middle. |
| `quote_132_swigert.mp3` | 132:37:59 | Swigert | T927 HR1U, 6299.3 s | `25day6-thelastcoursecorrection.html` | To Lousma. Clear, over faint steady radio tones. |
| `quote_135_lovell.mp3` | 135:46:52 | Lovell | T927 HR1U, 17632.0 s | `25day6-thelastcoursecorrection.html` | To Lousma. Clear. |

Tape files: T926 https://archive.org/download/A13_T926_HR1U_CH7.wav/A13_T926_HR1U_CH15.wav,
T924 https://archive.org/download/A13_T924_HR1L_CH7.wav/A13_T924_HR1L_CH15.wav,
T921 https://archive.org/download/A13_T921_HR1U_CH7.wav/A13_T921_HR1U_CH15.wav,
T716 https://archive.org/download/DA13_T716_HR1L_CH15.wav/DA13_T716_HR1L_CH15.wav,
T927 https://archive.org/download/A13_T927_HR1U_CH7.wav/A13_T927_HR1U_CH15.wav.

## Mission audio (`assets/audio/`)

Mono MP3s, loudness-matched to -16 LUFS, with short fades. Subtitles in `data/events.json` use the
Apollo 13 Flight Journal wording (https://www.apollojournals.org/afj/ap13fj/), timed to each clip and
checked with speech-to-text. "Tape T9xx ch 15" is NASA's Mission Control 30-track recording, CAPCOM
loop, as digitised by NASA JSC on the Internet Archive; GET comes from Apollo in Real Time's tape
alignment and matches the Flight Journal to within 1-2 s.

| File | GET | What is said | Source |
|---|---|---|---|
| `e1_problem.mp3` | 055:55:19 | Swigert: "Okay, Houston, we've had a problem here." Lousma, Lovell ("We've had a Main B Bus Undervolt."), Lousma. | Flight Journal clip https://www.apollojournals.org/afj/ap13fj/audio/a13_0555519.mp3 from 26.39 s (the file starts at about 055:54:52.6, not at its file-name GET) |
| `houston_problem.mp3` | 055:55:35 | Lovell: "Houston, we've had a problem." The intro's cold open: the same line as in `e1_problem.mp3`, cut on its own (41.55-43.80 s of the source, 0.05 s fade in, 0.3 s fade out) and loudness-matched. | Flight Journal clip https://www.apollojournals.org/afj/ap13fj/audio/a13_0555519.mp3 |
| `e1_venting.mp3` | 056:09:07 | Lovell: "...we are venting something out into the - into space." Lousma: "Roger. We copy your venting." Lovell: "It's a gas of some sort." | Flight Journal clip https://www.apollojournals.org/afj/ap13fj/audio/a13_0560317.mp3 from 350.45 s |
| `e2_burn.mp3` | 079:27:52 and 079:32:05 | The PC+2 burn: Lovell "We're burning, 40 per cent." ... "One hundred per cent." ... "Shutdown." CAPCOM Vance Brand answers. Two pieces joined. | Tape T926 ch 15, https://archive.org/download/A13_T926_HR1U_CH7.wav/A13_T926_HR1U_CH15.wav |
| `e3_procedure.mp3` | 090:22:51 | Joe Kerwin starts reading up the CO2 adapter procedure. | Tape T924 ch 15, https://archive.org/download/A13_T924_HR1L_CH7.wav/A13_T924_HR1L_CH15.wav |
| `e3_complete.mp3` | 091:10:17 | Swigert (not Haise): "Okay. Our do-it-yourself lithium hydroxide canister change is complete." at 091:10:26, the first adapter. | Tape T924 ch 15 (as above) |
| `e5_sm.mp3` | 138:04:46 | Lovell: "And there's one whole side of that spacecraft missing." ... "Right by the high gain antenna, the whole panel is blown out, almost from the base to the engine." Kerwin answers. Haise's "Man, that's unbelievable!" is at 138:09:09, so it is not in this clip. | Tape T927 ch 15, https://archive.org/download/A13_T927_HR1U_CH7.wav/A13_T927_HR1U_CH15.wav |
| `e5_farewell.mp3` | 141:30:06 | Kerwin: "Okay, copy that. Farewell, Aquarius, and we thank you." | Tape T927 ch 15 (as above) |
| `e5_splash.mp3` | 142:46:04 to 142:54:48 | First contact after blackout (Kerwin "Odyssey, Houston standing by. Over." / Swigert "Okay, Joe."), "We got two good drogues.", "We show you on the mains, it really looks great.", and the recovery helicopter "Photo 1 observes splashdown at this time." Four pieces joined. | Tape T927 ch 15 (as above) |
