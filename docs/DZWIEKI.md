# O-LIVE — lista dźwięków do wygenerowania (ElevenLabs)

## Jak to działa

1. Wygeneruj dźwięk w ElevenLabs (Sound Effects), wklejając opis z kolumny
   **Prompt**. Opisy są po angielsku, bo generator rozumie je najlepiej.
2. Zapisz plik pod nazwą z kolumny **Plik** w folderze `audio/sfx/`
   (muzyka i tła: `audio/music/`). Format: `.mp3`, `.ogg` albo `.wav`.
3. Otwórz projekt w Godocie raz (zaimportuje nowe pliki) i gotowe.
   **Kodu nie trzeba ruszać**: gra sama sprawdza, czy plik istnieje.

Dopóki pliku nie ma, gra odtwarza prosty zastępczy „bip” generowany w kodzie
(muzyka i tła są wtedy po prostu wyciszone). Możesz więc dokładać dźwięki
po kilka na miesiąc, w dowolnej kolejności.

Wspólny styl, który warto dopisywać do promptów: *retro sci-fi, lo-fi,
slightly bitcrushed, warm analog synth, no voice, no music* (dla efektów).

## Priorytet 1 — słychać je najczęściej (10 plików)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `skill_unlock.mp3` | Odblokowanie umiejętności | 1,5 s | Sudden digital memory unlocking: a glitchy data burst resolving into a bright rising synth chord, retro sci-fi, lo-fi, satisfying, no voice |
| `fragment.mp3` | Nowy fragment pamięci | 1 s | Soft glassy two-note chime with a faint tape-rewind whisper underneath, melancholic, retro sci-fi, no voice |
| `noa_blip.mp3` | Każde kilka liter tekstu Łóżka | 0,05 s | Single very short soft high-pitched computer text blip, clean sine, retro terminal |
| `dash.mp3` | Zryw | 0,3 s | Quick airy whoosh with a short servo motor whine, fast dodge movement, retro sci-fi |
| `strike.mp3` | Cios | 0,3 s | Short heavy mechanical punch swing, metallic arm whoosh ending in a dull thud, no voice |
| `hurt.mp3` | Bohater dostaje obrażenia | 0,4 s | Metal body impact with a brief electrical glitch crackle, android taking damage, lo-fi |
| `pickup_scrap.mp3` | Podniesienie złomu | 0,3 s | Small metal scrap pieces picked up, light clink and rattle, short |
| `pickup_crystal.mp3` | Podniesienie kryształu | 0,5 s | Bright crystalline ping with shimmering tail, small energy crystal collected, short |
| `pestka_chirp.mp3` | Pestka się cieszy / przynosi prezent | 0,5 s | Cute small alien creature chirp, curious rising trill, like a mix of a fox kit and a songbird, friendly |
| `solar_open.mp3` | Otwierają się panele słoneczne | 1,5 s | Tiny solar panels unfolding with soft servo clicks, followed by a warm rising electrical hum, gentle |

## Priorytet 2 — ważne momenty (11 plików)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `pickup_part.mp3` | Znaleziona część nadajnika | 1,5 s | Important item found: resonant rising three-note synth fanfare with electronic sparkle, retro sci-fi, hopeful |
| `use_crystal.mp3` | Rozładowanie kryształu w siebie | 0,8 s | Energy crystal discharging into a machine, rising electric charge-up ending in a soft pop |
| `repair.mp3` | Naprawa | 1 s | Quick field repair: ratchet clicks, short welding sizzle, metal plate snapping into place |
| `scan_ping.mp3` | Skan | 1,2 s | Sonar-like scanner ping expanding outward with long echoing tail, retro sci-fi radar |
| `monolith.mp3` | Dotknięcie kamienia | 2 s | Deep ancient stone resonance, low humming drone with faint whispering digital tones emerging, mysterious |
| `hit_creature.mp3` | Trafienie stworzenia | 0,3 s | Soft fleshy thump with a short squeaky alien yelp, small creature hit |
| `creature_die.mp3` | Śmierć stworzenia | 0,8 s | Small alien creature dying: falling squeal fading out, slightly sad, not gory |
| `cierniak_growl.mp3` | Cierniak zauważa bohatera | 1 s | Low rattling predatory growl of a spiny alien predator, clicking throat sounds, threatening |
| `pestka_warn.mp3` | Pestka ostrzega przed drapieżnikiem | 0,7 s | Small alien creature alarmed warning call, sharp falling staccato chirps, nervous |
| `acid_sizzle.mp3` | Bohater stoi w kwasie | 0,5 s | Acid sizzling on metal, hissing and bubbling, short |
| `shutdown.mp3` | Wyczerpanie energii / restart | 2 s | Machine powering down: descending synth tone, slowing motor, final soft click, lo-fi |

## Priorytet 3 — pory dnia i interfejs (5 plików)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `nightfall.mp3` | Zapada noc | 3 s | Dusk on an alien planet: low descending synth pad with distant unfamiliar insect chirps beginning, eerie, calm |
| `dawn.mp3` | Świt | 3 s | Sunrise on an alien planet: warm rising synth pad with a few gentle chimes, hopeful |
| `ui_select.mp3` | Ruch po menu | 0,1 s | Very short soft UI tick, retro terminal menu move |
| `ui_confirm.mp3` | Zatwierdzenie w menu | 0,3 s | Short two-note rising confirmation beep, retro terminal |
| `transmit.mp3` | Nadanie sygnału (wybór zakończenia) | 3 s | Powerful radio transmission firing: rising modem-like data sweep into a deep booming pulse sent into space |

## Priorytet 4 — intro (3 pliki)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `intro_impact.mp3` | Odłamek uderza w sondę | 2 s | Tiny meteoroid hitting a spacecraft hull: sharp metallic crack, glass fracture, muffled interior boom |
| `intro_alarm.mp3` | Alarm w kapsule (gra 3 razy) | 1,5 s | Spaceship warning alarm, two-tone descending klaxon, muffled interior, retro sci-fi |
| `crash.mp3` | Twarde lądowanie | 4 s | Atmospheric reentry roar building into a violent crash landing, debris settling, then silence |

## Priorytet 5 — akt drugi: surowce, budowa, sygnał (5 plików)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `water.mp3` | Nabranie wody | 0,5 s | Scooping water with cupped hands, short gentle splash and trickle, clean |
| `pickup_herb.mp3` | Zerwanie ziela | 0,3 s | Plucking a small crisp plant, short leafy snap and rustle |
| `pickup_stone.mp3` | Podniesienie kamienia | 0,3 s | Picking up a fist-sized rock, short gritty stone scrape and thud |
| `build.mp3` | Postawienie konstrukcji albo masztu | 1,5 s | Quick construction montage sound: stones stacking, metal clanks, final solid lock-in thump, satisfying, no voice |
| `signal_in.mp3` | Przychodzi sygnał od sąsiada | 1,5 s | Incoming distant radio transmission: static crackle resolving into a clear soft tone, mysterious, hopeful, retro sci-fi, no voice |

## Priorytet 6 — badania i dziennik (3 pliki)

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `oil.mp3` | Wytłoczenie albo użycie oliwy | 0,8 s | Thick oil being poured and rubbed into a mechanical joint, smooth squelch then a quiet satisfied servo hum |
| `glitch.mp3` | Zakłócenie obrazu w dzienniku (pojedynczo albo w rytmie: jeden, pauza, dwa szybko; plik powinien być krótki, żeby trzy odtworzenia się nie zlewały) | 0,4 s | Short harsh digital glitch: corrupted data burst, bitcrushed static tearing, damaged memory, lo-fi |
| `rain.mp3` | Zaczyna padać | 3 s | Rain starting on an alien grassland, soft patter building, a few drops hitting metal, calm |
| `throw.mp3` | Rzut siecią albo kamieniem | 0,3 s | Quick sling throw whoosh, light whip of a cord, short |
| `spark.mp3` | Tarcza iskrowa odrzuca napastnika | 0,5 s | Sharp electric spark discharge with a short crackling zap and a soft thump, non-lethal stun |

## Muzyka i tła — folder `audio/music/` (5 plików, zapętlane)

Generuj jako dłuższe, zapętlalne utwory (ElevenLabs Music albo Sound Effects
z włączoną opcją pętli). Bez pliku gra jest w tym miejscu cicha.

| Plik | Kiedy gra | Czas | Prompt |
|---|---|---|---|
| `amb_day.mp3` | Dzień na planecie | 60–120 s | Seamless loop: calm alien grassland ambience at daytime, soft wind, distant strange bird-like calls, faint warm synth drone, peaceful but lonely |
| `amb_night.mp3` | Noc na planecie | 60–120 s | Seamless loop: alien planet night ambience, cold wind, unfamiliar insect clicks, deep low drone, occasional distant predator call, tense |
| `music_title.mp3` | Ekran tytułowy | 60–90 s | Seamless loop: slow melancholic retro synth theme, lonely android in space, sparse arpeggio, warm analog pads, slightly ominous undertone |
| `music_intro.mp3` | Intro (42 s) | 45 s | Cinematic retro synth piece: starts calm and drifting in space, sudden tension at 16 seconds, alarm-like pulsing, builds to a crash at 38 seconds, then silence |
| `music_ending.mp3` | Ekrany zakończeń | 60–90 s | Seamless loop: bittersweet slow synth and soft piano theme, reflective, hopeful and sad at once, retro sci-fi |

## Głos Łóżka (opcjonalnie, na później)

Kwestie Łóżka są w plikach `scripts/game.gd`, `scripts/world.gd`
i `scripts/companion.gd`. Jeśli zechcesz je udźwiękowić głosem z ElevenLabs,
trzeba będzie dopisać w kodzie odtwarzanie nagrań przy komunikatach — to
osobne, niewielkie zadanie. Sugerowany głos: spokojny, kobiecy, lekko
syntetyczny, bez emocjonalnej przesady; polski.

---

Razem: 39 efektów i 5 utworów. Pierwsze 10 pozycji daje największą różnicę.
