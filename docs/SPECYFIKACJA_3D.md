# O-LIVE: specyfikacja zasobów do wersji realistycznej

Ten dokument mówi, **co trzeba dostarczyć**, żeby gra wyglądała i brzmiała
realistycznie, a nie tak jak dziś, gdy wszystko jest rysowane w kodzie.
Obejmuje całą grę: postacie, świat, osadę, przedmioty, efekty, interfejs i
dźwięk. Listy nazw pochodzą z obecnej wersji gry (0.40).

## 0. Najważniejsze w skrócie

- **Czego nie da się zrobić w kodzie:** fotorealistycznych postaci, roślin,
  skał i faktur. Do tego potrzebne są gotowe modele 3D, tekstury i animacje,
  robione przez grafików albo kupione w gotowych pakietach.
- **Co już jest:** widok 3D zbudowany z danych gry (odkrycie Optyka): gładki
  teren z fakturą z szumu, bryłowe skały i drzewa, woda odbijająca niebo,
  światło, cienie, mgła, bryłowa sylwetka androida. To jest rusztowanie, w
  które wstawia się prawdziwe modele: każdy dostarczony plik zastępuje jedną
  z tymczasowych brył.
- **Najkrótsza droga do widocznej poprawy** (paczka startowa, rozdział 9):
  model androida z animacjami, 4 tekstury podłoża, 3 drzewa, 4 skały i niebo.
- **Ograniczenie techniczne:** gra używa dziś lekkiego trybu renderowania
  (Compatibility), bo ma działać na telefonie. Pełny realizm (odbicia w
  czasie rzeczywistym, globalne oświetlenie, wolumetryczna mgła) wymaga trybu
  Forward+ i mocnej karty graficznej; na telefonie będzie wersja uproszczona.

## 1. Zasady wspólne dla wszystkich plików

| Rzecz | Wymaganie |
|---|---|
| Format modeli | **GLB** (glTF 2.0, jeden plik z teksturami w środku) |
| Skala | 1 jednostka = 1 metr; android ma **1,75 m** wzrostu |
| Osie | Y w górę, przód modelu w stronę **+Z** |
| Punkt zaczepienia | na ziemi, pod środkiem obiektu (postać: między stopami) |
| Materiały | PBR metal/chropowatość: kolor (sRGB), normal (OpenGL, +Y), jedna tekstura ORM (okluzja R, chropowatość G, metal B), opcjonalnie emisja |
| Rozmiar tekstur | postać główna 2048 px; stworzenia i budowle 1024–2048; małe przedmioty 512–1024 |
| Format tekstur | PNG albo JPG w pliku GLB; podłoża osobno jako PNG |
| Poziomy szczegółów | dla drzew, skał i budowli po 2–3 wersje (pełna, połowa, ćwierć trójkątów), nazwane `_LOD0`, `_LOD1`, `_LOD2` |
| Nazwy plików | małe litery, bez polskich znaków, podkreślenia: `android.glb`, `drzewo_rozowe_01.glb` |
| Licencja | **CC0** albo kupiona licencja komercyjna pozwalająca na użycie i dystrybucję w grze; do każdego pliku notatka skąd pochodzi |
| Miejsce w projekcie | `assets/3d/<grupa>/`, `assets/tekstury/`, `assets/niebo/`, `assets/dzwiek/` |

Zdjęcie człowieka, do którego ma być podobny android, może być wzorem dla
grafika, ale **samo zdjęcie nie wystarczy**: potrzebny jest model 3D. Trzeba
też mieć prawo do użycia wizerunku tej osoby (pisemna zgoda, jeśli to ktoś
prawdziwy).

## 2. Postacie humanoidalne

### 2.1 Android (postać gracza): najważniejszy plik

- **Plik:** `assets/3d/postacie/android.glb`
- **Siatka:** 30–50 tys. trójkątów, plus wersje LOD 15 tys. i 5 tys.
- **Szkielet:** humanoidalny, zgodny z profilem Godot (albo Mixamo: da się
  przemapować); palce dłoni mile widziane, twarz niekonieczna.
- **Wygląd:** człowiek o realistycznych proporcjach; jasny kombinezon,
  świecące ogniwo na piersi, ciemne włosy. Wersja oczami androida potrzebuje
  też **samych rąk** (osobny plik `android_rece.glb`), bo widać je w kadrze.
- **Warianty wyglądu**, najlepiej jako dodatkowe elementy na tym samym
  szkielecie: parasol z liścia, pancerz kryształowy, pancerz parowy, żywy
  pancerz, plecak z lewitu, silniki odrzutowe, drabina na plecach, wizor.

**Animacje** (każda jako osobny klip w pliku, 30 klatek na sekundę):

| Klip | Rodzaj | Uwagi |
|---|---|---|
| `stoi` | pętla | oddech, lekkie ruchy |
| `stoi_znudzony` | jednorazowy | do żartów z nudy |
| `idzie`, `biegnie` | pętla | w miejscu (bez przesuwania postaci) |
| `idzie_w_blocie` | pętla | wolniejszy, cięższy |
| `zryw` | jednorazowy | unik w przód, 0,3 s |
| `cios`, `naciecie`, `pchniecie`, `doskok` | jednorazowe | ruchy ze zbrojowni |
| `rzut` | jednorazowy | proca, sieć, kamień |
| `strzal_z_luku` | jednorazowy | |
| `skok_start`, `skok_lot`, `skok_ladowanie` | jednorazowe i pętla | także podwójny skok |
| `lot` | pętla | na silnikach |
| `kopie`, `sypie` | jednorazowe | łopata |
| `rabie` | jednorazowy | siekiera |
| `podnosi`, `uzywa` | jednorazowe | zbieranie, przycisk |
| `buduje`, `naprawia` | pętla | |
| `wspina_sie` | jednorazowy | wyjście z wykopu |
| `trafiony`, `gasnie`, `wstaje` | jednorazowe | |
| `wyciaga_dlon` | jednorazowy | gest wobec Reksia |
| `smaruje_stawy` | jednorazowy | oliwa |

### 2.2 Bracia

Ten sam model i te same animacje co android, w **trzech wariantach koloru**
stroju i włosów (wystarczą inne tekstury albo kolory materiału). Dodatkowo
klipy pracy: `zbiera`, `pilnuje`, `bada`, `dogląda`.

### 2.3 Ludzie w zakończeniach (opcjonalnie)

Jedna postać człowieka w kombinezonie kolonisty, klipy `idzie`, `stoi`,
`wyciaga_dlon`.

## 3. Reksio i stworzenia

Każde stworzenie to plik GLB ze szkieletem i klipami `stoi`, `idzie`,
`biegnie`, `atak`, `trafiony`, `ginie`, plus klipy własne z tabeli.
5–15 tys. trójkątów, tekstury 1024–2048.

| Plik | Co to jest | Wielkość | Klipy własne |
|---|---|---|---|
| `reksio.glb` | towarzysz: małe, świecące, sześcionożne | 30 cm | `merda`, `aportuje`, `jezy_grzbiet`, `spi`, `ciagnie_za_rekaw` |
| `skoczek.glb` | nocny, skacze | 40 cm | `skok` |
| `cierniak.glb` | łowca z kolcami | 90 cm | `szarza` |
| `slimak.glb` | łagodny, zostawia kryształy | 35 cm | `pelznie` |
| `szpon.glb` | latający, atakuje nalotem | 60 cm rozpiętości | `leci`, `nalot` |
| `bagnik.glb` | czai się, udaje kłodę | 150 cm | `kloda`, `wyskok` |
| `kasacz.glb` | mały, nocny, chodzi trójkami | 25 cm | `kasa` |
| `rogacz.glb` | duży roślinożerca, daje wełnę i mleko | 140 cm | `skubie`, `strzyzony`, `dojony` |
| `pierzak.glb` | płochliwy ptak | 45 cm | `podfruwa` |
| `robak.glb` | katastrofa: wychodzi spod ziemi | 3 m | `wynurza_sie`, `niszczy` |

Reksio i ślimak potrzebują tekstury emisji (świecą nocą).

## 4. Świat

### 4.1 Podłoża (tekstury bezszwowe)

Każde podłoże to komplet PBR 1024–2048 px, powtarzalny bez widocznych
szwów: kolor, normal, ORM, opcjonalnie wysokość (do mieszania na granicach).

| Plik (przedrostek) | Podłoże w grze |
|---|---|
| `trawa_morska` | trawa (dwa odcienie: `trawa_morska`, `trawa_ciemna`) |
| `pyl` | pył, odsłonięta ziemia po kopaniu |
| `piasek` | piasek (tu leży kwarc) |
| `bloto` | błoto |
| `spalona` | spalona ziemia wokół kapsuły |
| `skala_fioletowa` | skały i grań kotliny |
| `mur_ruin` | mury, bramy, ruiny |
| `krysztal_podloze` | pola kryształów |
| `skala_podziemna` | ściany i dno podziemi |

Osiem biomów (kanion, pola kryształów, ruiny, bagna, puszcza, pojezierze,
popielisko, solnisko) korzysta z tych samych podłoży w innych proporcjach;
dla solniska i popieliska warto dodać `sol` i `popiol`.

### 4.2 Rośliny

| Plik | Ile wariantów | Uwagi |
|---|---|---|
| `drzewo_rozowe`, `drzewo_morskie`, `drzewo_fioletowe` | po 2–3 | 3–5 m, korony w kolorach z gry; każdy z wersjami LOD i z pniakiem (`_pniak`) |
| `krzak_kwasnicy` | 2 | z owocami i bez |
| `ziele_ognik`, `ziele_chlodnik`, `ziele_zlotnik`, `ziele_sennik`, `ziele_fiolet` | po 1–2 | pięć gatunków ziół, 20–30 cm |
| `grzyb_nocny` | 2 | świeci, tekstura emisji |
| `trawa_kepa` | 3–4 | płaskie karty z przezroczystością |
| `zywoplot` | 2 segmenty | kolczasty krzew obronny, prosty i narożny |
| `mech_swietlny`, `mech_kominowy` | po 1 | |
| `pajeczyna` | 2 | między gałęziami i na ruinach |

### 4.3 Skały, minerały, ukształtowanie

| Plik | Ile | Uwagi |
|---|---|---|
| `skala_01` … `skala_06` | 6 | wysokości od 0,6 do 2 m, do łączenia w większe masy |
| `gran_segment` | 3 | wysoka ściana kotliny |
| `krysztal_01` … `krysztal_03` | 3 | świecą |
| `ruda`, `uraninit`, `lewit`, `rubin`, `kwarc`, `tunelit` | po 1 | bryłki minerałów, 10–20 cm |
| `zrodlo_geotermalne` | 1 | szczelina z żarem, para |
| `monolit` | 1 (4 wzory znaków jako tekstury) | kamień ze znakami |
| `wrak_01` … `wrak_03` | 3 | szczątki statku |
| `wejscie_szybu` | 1 | zejście do podziemi |

### 4.4 Woda, niebo, pogoda

- **Woda:** tekstura normalnych fal (2 warstwy, bezszwowe), tekstura piany
  przy brzegu. Kwas: te same plus mapa emisji.
- **Niebo:** panoramy HDRI 4K (format EXR albo HDR): dzień, zmierzch, noc z
  gwiazdami, pochmurno. Opcjonalnie osobna tekstura drugiego słońca albo
  księżyców planety.
- **Pogoda:** tekstura kropli deszczu, plama mokrego podłoża, kłęby mgły.

## 5. Osada

Każda konstrukcja w trzech stanach: **zbudowana**, **zepsuta** (do
przeglądu) i **ruina** (po katastrofie). 5–20 tys. trójkątów, tekstury 2048.

| Plik | Konstrukcja | Ruchome części (animacja) |
|---|---|---|
| `kapsula.glb` | rozbita kapsuła | antena, światła |
| `destylator.glb` | Destylator | kapanie |
| `ogrod.glb` | Ogród | wzrost w 3 fazach |
| `schronienie.glb` | Schronienie | drzwi |
| `suszarnia.glb` | Suszarnia | wiszące mięso i skóry, dym |
| `pracownia.glb` | Pracownia | ramię robota |
| `mlyn_oliwny.glb` | Młyn oliwny | obracający się kamień |
| `zbrojownia.glb` | Zbrojownia | ogień, kowadło |
| `kolebka.glb` | Kolebka | otwieranie, światło |
| `maszt.glb` | Maszt przekaźnikowy | antena |
| `zagroda.glb` | Zagroda | brama |
| `panele.glb` | Panele słoneczne | |
| `znacznik_budowy.glb` | znacznik miejsca | flaga |

Urządzenia automatyzacji: `zbiornik_zbiorczy.glb` z rurami (segmenty proste
i kolanka), `tasma_przetworcza.glb` (animowana taśma), `ladowisko.glb`,
`brama_tunelowa.glb` (z efektem przejścia), `dron_zwiadowczy.glb`,
`dron_bojowy.glb`, `dron_zbieracz.glb` (klipy `leci`, `zawis`, `chwyta`).

## 6. Przedmioty i zasoby

Małe modele 500–3000 trójkątów, tekstury 512–1024. Leżą na ziemi i są
pokazywane w ręku albo na stole.

- **Zbierane:** złom (3 warianty), kamień (3), kryształ, ziele (z rozdziału
  4.2), owoc, grzyb, kłębek nici, drewno (polano), porcja ziemi.
- **Wytwarzane:** dzban oliwy, bukłak wody, suszone mięso, wędzone mięso,
  skóra, wyprawiona skóra, słój kiszonki, butla spirytusu, mleko, próbka
  w fiolce, fiolka trucizny, kolec.
- **Części nadajnika:** antena, ogniwo, modulator.
- **Narzędzia i broń** (do ręki androida): ostrze krzemienne, ostrze kwasowe,
  zatrute ostrze, proca, łuk, sieć, siekiera, łopata, kilof, lampa oliwna,
  laser, gwizdek.

Każdy z tych przedmiotów potrzebuje też **ikony 2D** do interfejsu
(rozdział 8); najprościej wyrenderować ją z modelu.

## 7. Efekty

Tekstury cząsteczek (512 px, z przezroczystością) albo gotowe sekwencje
klatek:

- ogień, dym, para, iskry, kurz spod stóp, plusk, odpryski kamienia;
- krew zastąpiona świecącą posoką stworzeń (gra jest bezkrwawa wobec ludzi);
- mgiełka uspokajająca, trucizna, ogłuszenie, sieć;
- promień lasera, błysk bramy tunelowej, fala skanu, poświata nocna Reksia;
- płomień silników odrzutowych, pył przy lądowaniu;
- katastrofy: pożar konstrukcji, zapadanie się ziemi.

## 8. Interfejs

Dzisiejsze ikony są pikselowe i pasują do widoków 2D. Do wersji realistycznej:

- **Ikony:** około 140 ikon (79 opisanych w grze plus odkrycia), 128×128 px
  PNG z przezroczystością, w jednym stylu; albo zestaw wektorowy SVG.
- **Kroje pisma:** jeden krój tytułowy i jeden tekstowy z pełnym zestawem
  znaków dla 37 planowanych języków (łaciński rozszerzony, cyrylica, grecki;
  osobno CJK i arabski, jeśli te języki wejdą).
- **Ramki i panele:** tła okien, paski energii i integralności, przyciski
  dotykowe, kompas i globus.
- **Portret Łóżka** (głos w głowie): animowany znak albo twarz.
- **Ekran tytułowy:** ilustracja albo scena 3D, logo O-LIVE.

## 9. Dźwięk i muzyka

Format: WAV 48 kHz 16 bit dla efektów, OGG dla muzyki i długich teł.
Szczegółowa lista zdarzeń dźwiękowych jest w `docs/DZWIEKI.md`.

- **Kroki** na każdym podłożu (trawa, pył, piasek, błoto, woda, skała), po
  4–6 wariantów.
- **Akcje:** cios, rzut, kopanie, rąbanie, budowa, naprawa, zbieranie
  każdego rodzaju zasobu, skok, lądowanie, silniki.
- **Stworzenia:** po 3–5 odgłosów na gatunek (spokój, atak, ból, śmierć);
  Reksio osobno: ćwierkanie, ostrzeżenie, radość.
- **Otoczenie:** wiatr, noc, deszcz, bagno, podziemia, źródło geotermalne,
  osada (kapanie, taśma, drony).
- **Interfejs:** wybór, zatwierdzenie, odmowa, odkrycie, nowy fragment
  pamięci.
- **Muzyka:** motyw tytułowy, eksploracja dnia, noc, zagrożenie, osada,
  podziemia, zakończenia (trzy warianty); pętle 2–4 minuty.
- **Głosy** (opcjonalnie): android i Łóżko, kwestie z gry; w 37 językach to
  duży koszt, więc na start raczej same napisy.

## 10. Kolejność: co najpierw

**Paczka startowa** (widoczna poprawa od razu, mało plików):

1. `android.glb` z klipami `stoi`, `idzie`, `biegnie`, `cios`, `skok_*`,
   `kopie`, `podnosi`, `trafiony`.
2. Cztery podłoża: `trawa_morska`, `pyl`, `piasek`, `skala_fioletowa`.
3. Trzy drzewa i cztery skały z wersjami LOD.
4. Jedno niebo HDRI dzienne i jedno nocne.
5. `reksio.glb` z klipami `stoi`, `idzie`, `aportuje`.

**Druga paczka:** kapsuła i osiem konstrukcji, osiem stworzeń, pozostałe
podłoża, woda, efekty ognia i dymu.

**Trzecia paczka:** przedmioty, narzędzia, urządzenia automatyzacji, drony,
ikony, pozostałe animacje, muzyka.

## 11. Skąd brać pliki

- **Postacie i animacje:** Mixamo (darmowe do użytku w grach, wymaga konta
  Adobe), Ready Player Me, sklepy z modelami (Sketchfab, CGTrader,
  Fab): zawsze sprawdzić licencję.
- **Tekstury i niebo:** Poly Haven i ambientCG (CC0).
- **Rośliny i skały:** Poly Haven, Quixel/Fab (licencja zależna od silnika:
  sprawdzić, czy pozwala na użycie poza Unreal Engine).
- **Dźwięk:** Freesound (różne licencje, filtrować CC0), Sonniss GDC
  (darmowe pakiety na licencji do gier).
- **Zamówienie u grafika:** ten dokument można przekazać jako zakres prac;
  rozdziały 1–3 i 10 wystarczą do wyceny paczki startowej.

## 12. Co zrobię po dostarczeniu plików

- Wczytam modele w miejsce tymczasowych brył i podepnę klipy animacji pod
  stany z gry (chód, cios, kopanie i tak dalej).
- Zamienię fakturę z szumu na dostarczone tekstury podłoża, z mieszaniem na
  granicach.
- Podmienię niebo, ustawię światło pod HDRI i dodam poziomy szczegółów.
- Sprawdzę wydajność na komputerze i na telefonie i dobiorę uproszczenia.

Bez tych plików mogę dalej poprawiać kształty, światło i ruch, ale obraz
pozostanie stylizowany, nie fotograficzny.
