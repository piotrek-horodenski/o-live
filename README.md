# O-LIVE

Retro gra 2D o androidzie-zwiadowcy, który po katastrofie sondy budzi się na
obcej planecie bez „spisu treści” własnej pamięci. Umiejętności ma, ale
odkrywa je dopiero wtedy, gdy ciało samo zareaguje na sytuację.

Silnik: **Godot 4.8** (GDScript). Jeden projekt, eksport na Windows / Steam,
Androida, iOS, przeglądarkę; konsole przez zewnętrzne porty Godota.

## Jak uruchomić

1. Otwórz Godota, wybierz **Importuj** i wskaż plik `project.godot`.
2. Naciśnij **F5**.

## Ekran tytułowy

Ikony od lewej: kontynuuj (gdy jest zapis), nowa gra, **szybki start** (od
drugiego etapu, z podstawowymi umiejętnościami), wyjście. Wybór: strzałki
albo A/D, potwierdzenie: ENTER.

## Sterowanie

| Akcja | Klawiatura | Pad |
|---|---|---|
| Ruch | WASD / strzałki | lewy drążek / krzyżak |
| Interakcja (kapsuła, kamienie, woda, znaczniki, wzgórza) | E | A |
| Zryw (po odkryciu) | SPACJA | B |
| Cios i sekwencja ataku (po odkryciu) | X albo lewy przycisk myszy | X |
| Kryształ: doładuj energię | F | Y |
| Skan (po odkryciu) | Q | LB |
| Naprawa złomem (po odkryciu) | R | RB |
| Oliwa: nasmaruj stawy (po odkryciu) | G | wciśnięcie lewego drążka |
| Rzut siecią albo z procy (po odkryciu) | Z | wciśnięcie prawego drążka |
| Mgiełka uspokajająca (po odkryciu) | V | przycisk dotykowy |
| Mapa (po odkryciu) | M | przycisk Guide |
| Polecenie dla Pestki: zmiana trybu (od 2. poziomu więzi) | C | krzyżak w górę |
| Schowaj albo pokaż panel wiedzy | T | brak |
| Dziennik | TAB | Back |
| Pauza | ESC | Start |
| Wyjście do menu (w pauzie) | Q | LB |

Na urządzeniach z ekranem dotykowym pojawia się drążek i przyciski.

## Struktura

| Ścieżka | Zawartość |
|---|---|
| `scripts/game.gd` | Stan gry, teksty fabularne, umiejętności, zapis, sterowanie |
| `scripts/world.gd` | Mapa, przedmioty, zasady przetrwania, wyzwalacze umiejętności |
| `scripts/player.gd`, `creature.gd`, `companion.gd` | Android, fauna, Pestka |
| `scripts/hud.gd`, `touch.gd` | Interfejs, dziennik, sterowanie dotykowe |
| `scripts/intro.gd`, `screens.gd` | Intro, ekran tytułowy, zakończenia |
| `scripts/sfx.gd` | Dźwięk: pliki z `audio/` albo zastępcze bipy |
| `scripts/icons.gd` | Ikony interfejsu i zapis obrazkowy (ikony, klawisze, liczby zamiast słów) |
| `scripts/pix.gd` | Rysowanie sprite'ów z tablic tekstu (gra nie ma plików graficznych) |
| `docs/FABULA.md` | Fabuła, plan jej odkrywania, zakończenia, pomysły (spoilery) |
| `docs/ETAPY.md` | Plan czternastu etapów gry i poziom rozwoju jako bramka między nimi |
| `docs/WIZJA_SIECIOWA.md` | Docelowa wizja: galaktyka, układy, handel paczkami, sojusze (jeszcze nie zaprogramowane) |
| `docs/DZWIEKI.md` | Lista dźwięków z opisami do wygenerowania w ElevenLabs |

## Test automatyczny

```
godot --path . -- --autotest --out=C:/folder/na/zrzuty
```

Przechodzi grę od ekranu tytułowego do zakończenia, zapisuje zrzuty ekranu
i wypisuje `AUTOTEST OK`.
