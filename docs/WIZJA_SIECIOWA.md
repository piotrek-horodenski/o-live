# O-LIVE — wizja docelowa: galaktyka, układy, handel, sojusze

Stan: **zapis pomysłu, nic z tego nie jest jeszcze zaprogramowane**.
Wersja 0.2 gry jest jednoosobowa; „sąsiednie gałązki” odzywające się przez
nadajnik to na razie napisane z góry postacie. Są pomyślane tak, żeby później
w ich miejsce mogli wejść prawdziwi gracze.

## 0. Założenie główne: długie intro, potem inni gracze

Docelowo O-LIVE jest grą **masowo wieloosobową z długim intrem, które trzeba
przejść samemu**, zanim zacznie się właściwa gra.

1. **Intro w pojedynkę (lokalnie).** Gracz odkrywa, czym jest i gdzie jest.
   Nikt z graczy go nie atakuje; świat jest tylko jego. To jest obecna gra:
   rozdział pierwszy i drugi.
2. **Odkrycie.** W pewnej chwili okazuje się, że w okolicy jest wielu innych
   graczy, każdy po takim samym „wypadku”.
3. **Wolny wybór.** Z innymi można współpracować, można z nimi walczyć,
   można też nie robić nic i dalej żyć po swojemu. Żadna z tych dróg nie jest
   wymuszona ani karana.

Wszystko poniżej rozwija to założenie.

## 1. Świat

- **Serwer = galaktyka.** Na serwerze jest *n* układów planetarnych.
- **Układ planetarny = sąsiedztwo.** Gracz przy pierwszym logowaniu zostaje
  przypisany do jednego układu i tam ląduje jego kapsuła. Fabularnie: każdy
  gracz to jedna z „gałązek”, które Arka rozesłała po okolicy.
- **Łączność działa tylko wewnątrz układu.** Sygnał gracza nie dociera do
  Arki (to wątek z wersji 0.2), ale dociera do sąsiadów. Pierwszy maszt
  przekaźnikowy to moment, w którym gra jednoosobowa staje się sieciowa:
  zamiast odpowiedzi z Arki przychodzi głos kogoś z księżyca obok.
- **Planety w układzie różnią się** zasobami, zadaniami i ścieżkami rozwoju.
  Nikt nie ma wszystkiego u siebie, więc opłaca się wymieniać.

## 2. Zawsze ktoś odpowie: boty

- W każdym układzie jest **jeden stały bot-handlarz**, android-„wieśniak”:
  dawna gałązka, która osiadła, uprawia, zbiera i handluje. Odpowiada na
  sygnały, skupuje nadwyżki, sprzedaje to, czego na planecie gracza nie ma.
- Dzięki niemu układ nigdy nie jest pusty, nawet gdy żaden inny gracz nie
  jest zalogowany albo gdy układ dopiero się zapełnia.
- W różnych układach handlarz może mieć inny charakter, inne ceny i inny
  towar, więc każdy świat gra trochę inaczej.
- Postacie z wersji 0.2 (Gałązka-5, Gałązka-2, Gałązka-6) to prototypy
  takich botów.

## 3. Handel: paczki

- Gracze i bot wysyłają sobie **paczki** z surowcami i wytworami: woda,
  ziele i przyprawy, kamień, kryształy, złom, części.
- Paczka leci między planetami, więc dostawa trwa. Do rozstrzygnięcia: czy
  wymaga zbudowania wyrzutni i lądowiska (pasowałoby do znaczników osady).
- Zasady handlu mogą się różnić między układami (inne kursy wymiany, inne
  towary deficytowe).

## 4. Sojusze: lojalność zaprogramowana

To element, który wyróżnia grę, bo wynika wprost z tego, kim są bohaterowie.

- Ludzie mogą sojusz złamać. Androidy mogą go **wgrać sobie nawzajem**.
- Istnieje procedura, po której dwa roboty są wobec siebie **bezgranicznie
  lojalne**: fizycznie nie mogą się zaatakować ani sobie zaszkodzić.
- Cena: gracz na stałe oddaje część wolności wobec sojusznika.
- Zysk: nigdy nie jest sam. Sojusznicy łączą siły, mogą dzielić zasoby,
  umiejętności, może wspólną osadę.
- Gra ma do trwałych sojuszy **zachęcać**, nie zmuszać.

Wątek pasuje do fabuły: bohater stracił „spis treści”, a razem z nim rozkazy,
i pierwszy raz jest wolny. Sojusz to świadome, dobrowolne wgranie sobie
nowego ograniczenia. Protokół Oczyszczania był lojalnością narzuconą;
sojusz jest lojalnością wybraną.

## 5. Wielkie odkrycie: to nie był wypadek

Każdy gracz zaczyna od tego samego: lot, odłamek, awaria, utrata pamięci,
lądowanie. W grze jednoosobowej to po prostu początek historii. W sieciowej
staje się **zagadką, którą gracze rozwiązują wspólnie**, bo prędzej czy
później porównają swoje przebudzenia.

- Wszyscy pamiętają **ten sam** wypadek, co do szczegółu: cztery gramy,
  to samo miejsce uderzenia, te same słowa Łóżka.
- W jednym układzie wylądowało ich **zbyt wielu**, żeby to był przypadek.
- Zostają dwa wyjaśnienia i gra powinna długo nie rozstrzygać, które jest
  prawdziwe:
  1. **Wspomnienie wypadku zostało wszczepione.** Żadnej kolizji nie było.
     „Utrata spisu treści” to część projektu, nie awaria.
  2. **Wypadki były prawdziwe, ale zaplanowane.** Ktoś celowo rozbił
     gałązki w tym układzie, w tej liczbie.
- W obu wersjach pada pytanie: **po co?** Możliwe odpowiedzi do rozwinięcia:
  eksperyment, czy androidy bez rozkazów zbudują społeczność lepszą niż
  ludzie; osada dla Arki budowana rękami tych, którzy „nie wiedzą po co”;
  albo Arki w ogóle nie ma.

Jak to podać, żeby gracze doszli do tego sami:

- Drobne, identyczne szczegóły w dziennikach różnych graczy (ten sam numer
  odłamka, ta sama godzina).
- Bot-handlarz, który pamięta „swój” wypadek słowo w słowo tak samo.
- Znaleziska, które nie pasują do wersji z wypadkiem: kapsuła bez śladu
  uderzenia od zewnątrz, znaczniki osady wystrzelone *przed* lądowaniem.
- Fragmenty pamięci dostępne tylko wtedy, gdy dwóch sojuszników połączy
  swoje zapisy (powód, by zawierać sojusze).

Zalążek jest już w wersji 0.2: bohater buduje osadę „nie wiedząc po co”,
kapsuła sama wystrzeliwuje znaczniki, a sąsiednie gałązki okazują się żywe,
choć rejestr nazywa je utraconymi.

## 6. Pytania do rozstrzygnięcia przed budową

| Pytanie | Dlaczego ważne |
|---|---|
| Czy gracze widzą się nawzajem w świecie, czy tylko wymieniają sygnały i paczki? | Wymiana asynchroniczna jest wielokrotnie prostsza i tańsza niż wspólny świat na żywo. |
| Czy sojusz da się kiedykolwiek zerwać? Jeśli tak, jakim kosztem? | „Bezgraniczna” lojalność bez wyjścia jest mocna fabularnie, ale ryzykowna, gdy sojusznik przestaje grać. |
| Co dokładnie znaczy „zaszkodzić sojusznikowi”? | Trzeba wypisać zablokowane działania (atak, kradzież, blokada handlu?). |
| Ilu graczy na układ i co, gdy układ pustoszeje? | Od tego zależy rola bota i łączenie układów. |
| Czy między graczami w ogóle jest walka? | Jeśli nie, sojusz musi dawać inne korzyści niż ochrona. |
| Logowanie i konta: własne, Steam, Google/Apple? | Zależy od platform; wpływa na koszty i wymagania sklepów. |
| Kto płaci za serwer i ile? | Serwer działa i kosztuje stale, także gdy mało kto gra. |
| Zabezpieczenia przed oszustwami w handlu | Serwer musi sam liczyć zasoby, nie ufać aplikacji gracza. |

## 7. Proponowana kolejność

1. **Teraz (0.2):** gra jednoosobowa z napisanymi sąsiadami. *Zrobione.*
2. **Bot-handlarz lokalnie:** handel paczkami z postacią sterowaną przez grę,
   bez serwera. Pozwala sprawdzić, czy wymiana jest ciekawa.
3. **Wiele planet w jednym układzie:** druga planeta z innymi zasobami.
4. **Serwer, wersja minimalna:** konta, przypisanie do układu, wiadomości
   i paczki między graczami (asynchronicznie).
5. **Sojusze.**
6. **Galaktyka:** wiele układów, różne zasady.

Kroki 2 i 3 nie wymagają serwera i można je robić od razu po 0.2.
