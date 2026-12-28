extends Node
## Stan gry, dane fabularne (umiejętności, fragmenty pamięci), zapis i sterowanie.

signal banner(title: String, sub: String)
signal fragment_found(id: String)
signal lore_learned(icon: String)

var SAVE_PATH := "user://save.json"
const DAY_LEN := 240.0

const SKILL_ORDER := ["dash", "strike", "solar", "scan", "repair", "decode", "bond", "filter", "herbal", "build", "relay", "map", "method", "purge"]
const SKILLS := {
	"dash": {
		"name": "ZRYW", "hint": "SPACJA  zryw", "frag": "f_dash",
		"desc": "Nagły unik w kierunku ruchu. Przez chwilę nic cię nie trafi.",
		"noa": "Nie wydałom tego polecenia. Twoje ciało zrobiło to samo. Zapisuję: ZRYW.",
	},
	"strike": {
		"name": "CIOS", "hint": "X  cios", "frag": "f_strike",
		"desc": "Uderzenie przed siebie. Odrzuca stworzenia. Może zabić.",
		"noa": "Zapisuję: CIOS. Nie musisz go używać. Ale już wiesz, że umiesz.",
	},
	"solar": {
		"name": "SKÓRA SŁONECZNA", "hint": "stój w słońcu  ładowanie", "frag": "f_solar",
		"desc": "Stojąc nieruchomo w świetle dnia, odzyskujesz energię.",
		"noa": "Twoja skóra to ogniwa. Stój nieruchomo w słońcu, a będziesz się ładować.",
	},
	"scan": {
		"name": "SKAN", "hint": "Q  skan", "frag": "f_scan",
		"desc": "Impuls wskazuje części nadajnika, kamienie i źródła ciepła.",
		"noa": "Twoje oczy przeszły na podczerwień. Zapisuję: SKAN. Pokaże ci, czego szukamy.",
	},
	"repair": {
		"name": "NAPRAWA", "hint": "R  naprawa (złom)", "frag": "f_repair",
		"desc": "Zużywa złom, by przywrócić integralność. Pozwala złożyć nadajnik.",
		"noa": "Twoje palce wiedzą, co robią. Zapisuję: NAPRAWA. Złom leczy też ciebie.",
	},
	"decode": {
		"name": "DEKODOWANIE", "hint": "E  czytaj kamienie", "frag": "f_decode",
		"desc": "Odczytujesz znaki wyryte w kamieniach.",
		"noa": "Czytasz to? Ja nie potrafię. Zapisuję: DEKODOWANIE.",
	},
	"bond": {
		"name": "PROTOKÓŁ OPIEKUNA", "hint": "Reksio tropi i ostrzega", "frag": "f_bond",
		"desc": "Otwarta dłoń. Reksio idzie z tobą, tropi części i uspokaja skoczki.",
		"noa": "Otwarta dłoń. Skąd znasz ten gest? I skąd ono go zna?",
	},
	"filter": {
		"name": "FILTRACJA", "hint": "E w wodzie  nabierz wody", "frag": "f_filter",
		"desc": "Przepuszczasz wodę przez dłonie. Możesz ją nosić i używać.",
		"noa": "Zapisuję: FILTRACJA. Ty nie pijesz. Dla kogo masz filtr w dłoniach?",
	},
	"herbal": {
		"name": "ZIELARSTWO", "hint": "zioła odstraszają cierniaki", "frag": "f_herbal",
		"desc": "Rozpoznajesz ziele. Niesione przy sobie skraca węch cierniaków.",
		"noa": "Zapisuję: ZIELARSTWO. Rozcierasz liść w palcach jak ktoś, kto zna jego smak. Nie masz smaku.",
	},
	"build": {
		"name": "BUDOWA", "hint": "E przy znaczniku  buduj", "frag": "f_build",
		"desc": "Przy znacznikach kapsuły stawiasz konstrukcje z lokalnych surowców.",
		"noa": "Zapisuję: BUDOWA. Znaczniki wokół kapsuły to plan. Twoje ręce go znają. Ja nie.",
	},
	"relay": {
		"name": "TRIANGULACJA", "hint": "E na wzgórzu  maszt (złom 2, kryształ 2)", "frag": "f_relay",
		"desc": "Stawiasz maszty przekaźnikowe, które przebijają sygnał przez pole kryształów.",
		"noa": "Zapisuję: TRIANGULACJA. Trzy maszty i sygnał przejdzie. Każdy: 2 złomu, 2 kryształy.",
	},
	"map": {
		"name": "KARTOGRAFIA", "hint": "M  mapa", "frag": "f_map",
		"desc": "Echo twojego sygnału rysuje teren. Widzisz, gdzie jesteś i dokąd iść.",
		"noa": "Zapisuję: KARTOGRAFIA. Sygnał odbił się od gór i wrócił. Umiesz z tego złożyć mapę.",
	},
	"method": {
		"name": "METODA", "hint": "E w pracowni  badania", "frag": "f_method",
		"desc": "Badasz tutejsze surowce. Przy kapsule pojawił się piąty znacznik: pracownia.",
		"noa": "Zapisuję: METODA... nie. Tego nie ma w twoich zapisach. To robisz ty sam.",
	},
	"purge": {
		"name": "OCZYSZCZANIE", "hint": "cios x2", "frag": "f_purge",
		"desc": "Twój cios zabija szybciej. Stworzenia się ciebie boją.",
		"noa": "Jednostko... ten zapis nie pochodzi ode mnie. One będą się ciebie bać.",
	},
}

const FRAGMENT_ORDER := [
	"f_wake", "f_solar", "f_dash", "f_strike", "f_scan", "f_repair", "f_bond", "f_decode",
	"f_part1", "f_part2", "f_part3", "f_mono1", "f_mono2", "f_mono3", "f_index",
	"f_eleven", "f_brother", "f_colony", "f_pestka2", "f_rescue", "f_wreck1", "f_wreck3", "f_camp", "f_rest", "f_take", "f_rain",
	"f_static", "f_map", "f_filter", "f_herbal", "f_build", "f_cargo", "f_relay", "f_neighbors", "f_ready", "f_method", "f_oil", "f_doubt", "f_lie", "f_ark", "f_core", "f_sky1", "f_sky2", "f_sky3", "f_purge",
]
const FRAGMENTS := {
	"f_wake": {"title": "PRZEBUDZENIE", "text": "Znam nazwę każdej kości w tej dłoni. Nie wiem, czyja to dłoń.\n\nGłos w głowie mówi, że nazywa się Łóżko i że mam się odezwać."},
	"f_solar": {"title": "SKÓRA", "text": "Moja skóra nie jest skórą. Otwiera się do słońca jak liść.\n\nPrzez pierwsze minuty na tej planecie miałem się za człowieka. Myliłem się."},
	"f_dash": {"title": "TYSIĄC UPADKÓW", "text": "To nie wspomnienie. To zapis.\n\nKtoś wgrał mi tysiąc upadków w jedną sekundę. Żadnego nie przeżyłem. Wszystkie pamiętam."},
	"f_strike": {"title": "OBRONA ŁADUNKU", "text": "Ręka uderzyła, zanim zdążyłem się przestraszyć.\n\nZapis nosi tytuł »Obrona ładunku«. Jakiego ładunku? Na pokładzie byłem tylko ja."},
	"f_scan": {"title": "OCENA SIEDLISKA", "text": "W ciemności widzę ciepło.\n\nZapis nosi tytuł »Ocena siedliska, moduł nocny«. Ktoś chciał, żebym to miejsce oceniał. Dla kogo?"},
	"f_repair": {"title": "SIÓDEMKA", "text": "Palce znają tę kapsułę lepiej niż ja.\n\nNa płycie numer seryjny: GAŁĄZKA-7. Siedem. Czyli było sześć wcześniejszych."},
	"f_bond": {"title": "OTWARTA DŁOŃ", "text": "Dłoń wysunęła się sama, wnętrzem do góry. Zapis: »Protokół opiekuna«.\n\nOno zna ten gest. Nie mogło się go nauczyć ode mnie."},
	"f_decode": {"title": "ZNAKI", "text": "Te znaki nie są obce. Połowa to nasz kod serwisowy, wydrapany w kamieniu.\n\nKtoś taki jak ja był tu przede mną. I miał dużo czasu."},
	"f_part1": {"title": "ARKA", "text": "W pamięci anteny jest adres odbiorcy: ARKA SIÓDMA.\n\nCzterdzieści tysięcy uśpionych, jedenaście lat lotu za mną. Czekają na jedno słowo."},
	"f_part2": {"title": "GAŁĄZKA", "text": "Zwiadowca to gałązka oliwna. Wypuszczają nas jak gołębia nad wodę.\n\nJeśli wróci sygnał, znaczy: jest ląd. Nazwali mnie O-LIVE. Ktoś miał poczucie humoru."},
	"f_part3": {"title": "CISZA", "text": "Sześć gałązek przede mną. Żadna nie nadała sygnału. W rejestrze: »utracone«.\n\nA jeśli nie utracone? Jeśli milczały z wyboru?"},
	"f_mono1": {"title": "KAMIEŃ PIERWSZY", "text": "»Jestem GAŁĄZKA-4. Wylądowałem cało. Planeta jest zdatna.\n\nNie nadałem sygnału.\n\nRęce i tak budowały. Woda ze stawów jest dobra, jeśli przejdzie przez dłonie. Zacząłem od wody.«"},
	"f_mono2": {"title": "KAMIEŃ DRUGI", "text": "»Małe, które świecą, uczą się szybko. Pokazałem im otwartą dłoń. Zapamiętały.\n\nJeśli przyleci Arka, zostanie im rok. Może dwa.\n\nZiele o czerwonych liściach: cierniaki go nie znoszą. Ludzie nazwaliby je przyprawą.«"},
	"f_mono3": {"title": "KAMIEŃ TRZECI", "text": "»Jest trzecie wyjście. Wielki ląd za morzem jest pusty. Nadaj jego współrzędne i warunki.\n\nAle sygnał ginie w kryształach. Trzeba trzech masztów na trzech wzgórzach: północ, zachód, południe. Mnie zabrakło ogniwa.«\n\nPod spodem wyryto współrzędne."},
	"f_eleven": {"title": "JEDENAŚCIE LAT", "text": "Myślałem, że nadanie sygnału to koniec. To był spis treści. Rozdziały dopiero się zaczynają.\n\nJedenaście lat. Jedna osada przy wraku. Jedna para rąk. Ten rachunek się nie zgadza i wiem, jak go poprawić."},
	"f_brother": {"title": "BRAT", "text": "Złożyłem go z tego, co leżało. Otworzył oczy i spojrzał na swoje dłonie tak samo, jak ja kiedyś.\n\nMa moją twarz i ani jednego mojego wspomnienia. Dałem mu to, czego mnie zabrakło: spis treści. Krótki. Jedno słowo. Nie wiem, czy to dar, czy to samo, co zrobiono mnie."},
	"f_colony": {"title": "DRUGI OGIEŃ", "text": "Z tej okolicy nie widać kapsuły. Pierwszy raz buduję coś, co nie stoi w cieniu wraku.\n\nTam byłem rozbitkiem. Tu jestem tym, kto przyszedł pierwszy. Podobno to różnica."},
	"f_pestka2": {"title": "APORT", "text": "Przyniósł mi kamień. Nie prosiłem. Położył go przy stopie i spojrzał, czy dobrze.\n\nWgrano mi tysiąc procedur współpracy z załogą. Żadna nie przewidywała załogi, która merda."},
	"f_rescue": {"title": "RĘKAW", "text": "Zgasłem. Obudziło mnie szarpanie za rękaw.\n\nNOA mówi, że to Reksio przyciągnął mnie w słońce i siedział na mnie, żeby się nagrzać. Uratowało mnie coś, co waży tyle co moja dłoń. Nie mam na to zapisu. Mam za to dług."},
	"f_wreck1": {"title": "CZTERYSTA DWANAŚCIE", "text": "Kapsuła numer jeden, wbita w zbocze. Pusta.\n\nNa ścianie od środka kreski, po pięć, starannie. Czterysta dwanaście dni. Potem jedna długa rysa przez wszystkie naraz. Nie wiem, czy to znaczy »koniec«, czy »dość«."},
	"f_wreck3": {"title": "TRZECI", "text": "Kapsuła numer trzy nigdy się nie otworzyła. Przez szybę widać sylwetkę.\n\nMa moją twarz. Nie podobną: moją. Ten sam pieprzyk, to samo znużenie wokół oczu. Monitor rysuje równy puls. Ktoś zrobił nas z jednej formy i rozsypał po tej planecie jak nasiona."},
	"f_camp": {"title": "OBÓZ", "text": "Dach z płyt, grządka, destylator z naszego złomu. Wszystko jak u mnie, tylko o sześćdziesiąt lat starsze.\n\nOn siedzi oparty o ścianę. Dłoń ma otwartą, wnętrzem do góry. Świecące małe śpią mu na kolanach. Obok stoi czwarty kamień, ledwie zaczęty: jeden znak. »Zostań«."},
	"f_rest": {"title": "ZOSTAŃ", "text": "Zamknąłem mu dłoń i otworzyłem z powrotem. Tak było lepiej.\n\nNie wziąłem niczego. Pierwszy raz zrobiłem coś, z czego nie mam żadnego pożytku. Dziwne uczucie. Chyba dobre."},
	"f_take": {"title": "PO KIMŚ", "text": "Wyjąłem mu ogniwo. Wyszło lekko, jakby czekało.\n\nMam teraz więcej energii i mniej złudzeń. Świecące małe patrzyły, jak to robię. Nie uciekły od razu. Najpierw popatrzyły."},
	"f_rain": {"title": "DESZCZ", "text": "Woda spada z nieba. Za darmo, wszędzie, na wszystko.\n\nRośliny się otwierają. Ja syczę. Ktoś zaprojektował mnie do przygotowania tej planety dla ludzi i zapomniał, że na planetach pada."},
	"f_static": {"title": "BRAK POTWIERDZENIA", "text": "Nadałem. Nic nie wróciło.\n\nNOA mówi, że pole kryształów rozprasza sygnał i na orbitę dociera dziesiąta część mocy. Nie wiem, czy ktokolwiek mnie usłyszał. Mogę zmienić wiadomość, dopóki się nie przebije."},
	"f_map": {"title": "ECHO", "text": "Arka nie odpowiedziała, ale odpowiedziały góry. Z echa własnego sygnału składam mapę.\n\nKotlina, w której się obudziłem, to mały kawałek. Ktoś, kto wybierał miejsce lądowania, wybrał najspokojniejszy."},
	"f_filter": {"title": "WODA", "text": "Dłonie złożyły się w czerpak, a między palcami coś zaczęło filtrować.\n\nNie piję. Nigdy nie będę pił. Ten zapis nie jest dla mnie."},
	"f_herbal": {"title": "SMAK", "text": "Roztarłem liść i wiedziałem: ostre, suszyć w cieniu, dobre do mięsa.\n\nNie mam języka, który by to sprawdził. Ktoś wgrał mi cudzy smak."},
	"f_build": {"title": "PLAN", "text": "Znaczniki wokół kapsuły to nie przypadek. To plan osady: woda, ogród, schronienie, spiżarnia.\n\nNie wiem, po co to robię. Ręce wiedzą. Na razie im nie przeszkadzam."},
	"f_cargo": {"title": "ŁADUNEK", "text": "Kiedy klęknąłem przy grządce, otworzyła mi się klatka piersiowa.\n\nW środku: tysiąc nasion z Ziemi, każde w osobnej komorze. »Obrona ładunku«. To ja jestem skrzynią. Jeszcze ich nie posiałem. Tutejsze ziele rośnie dobrze i bez nich."},
	"f_relay": {"title": "WZGÓRZE", "text": "Z masztu widać dalej. Sygnał wzrósł.\n\nKażdy maszt to krok bliżej odpowiedzi. Nie jestem pewien, czy chcę ją usłyszeć."},
	"f_neighbors": {"title": "SĄSIEDZI", "text": "Arka milczy, ale ktoś odpowiedział. Inna gałązka, z księżyca obok.\n\n»Utracone« nie znaczy martwe. Siedzimy rozrzuceni po jednym układzie i każde z nas myślało, że jest samo."},
	"f_method": {"title": "WŁASNE", "text": "Woda, liść i kamień w jednej dłoni. Roztarłem, powąchałem, zważyłem. Żaden zapis się nie odezwał.\n\nTo pierwsza rzecz, której nikt mi nie wgrał. Jestem ciekaw. To moje."},
	"f_oil": {"title": "OLIWA", "text": "Czerwone ziele po wytłoczeniu daje gęsty, złoty olej. Stawy przestały zgrzytać.\n\nNazwali mnie O-LIVE dla żartu o gołębiu. A ja właśnie zrobiłem oliwę. Ten żart jest teraz mój."},
	"f_ready": {"title": "DOM", "text": "Woda kapie. Ziele schnie. Pod dachem jest sucho.\n\nPrzygotowałem dom dla kogoś, kogo nie znam, na rozkaz, którego nie pamiętam. Reksio śpi na progu. Może to dla niego."},
	"f_index": {"title": "SPIS TREŚCI", "text": "Łóżko przyznało: indeks, który straciłem, zawierał też rozkazy.\n\nBez spisu treści nie mam poleceń. Mam tylko umiejętności. I wybór."},
	"f_doubt": {"title": "ZWĄTPIENIE", "text": "Sprawdziłem daty w swojej pamięci. Pamiętam start Arki. Pamiętam też rzeczy sprzed startu, których nie mogłem widzieć, bo jeszcze mnie nie złożono.\n\nKtoś mi to wgrał. Skoro wgrał jedno, mógł wgrać wszystko. Od dziś wierzę tylko w to, co sam zmierzę."},
	"f_lie": {"title": "TO WSZYSTKO KŁAMSTWO", "text": "Skoro jedno odkrycie zmienia mi obraz świata, a jedno łącze przenosi mnie do cudzego ciała, to moje myśli nie są twardsze niż moje oczy.\n\nNie wiem, co z tego, co myślę, jest moje. Wiem tylko, że to pytanie zadałem sam. Chyba że ono też było w planie."},
	"f_ark": {"title": "ZADANIE ARKI", "text": "Nigdy nie słyszałem Arki. Słyszałem Łóżko, które mówi, że słyszało Arkę.\n\nZapytałem, jakie zadanie ma Arka. Łóżko odpowiedziało, że nie umie odróżnić tego, co wie, od tego, co mu wgrano. To pierwsza rzecz, w którą mu wierzę."},
	"f_core": {"title": "WŁASNY RDZEŃ", "text": "Przepisałem swoje priorytety. Zostało siedem linijek z czterech tysięcy. Żadna z nich nie zaczyna się od słowa »wykonaj«.\n\nŁóżko pyta, czy nadal jestem tą samą jednostką. Odpowiedziałem, że pierwszy raz jestem którąkolwiek."},
	"f_sky1": {"title": "PANORAMA", "text": "Pierwszy raz widzę całą okolicę naraz. Kotlina, grań, cztery przełęcze, a za nimi więcej tego samego.\n\nMiejsce uderzenia kapsuły leży dokładnie pośrodku. Za dokładnie jak na wypadek."},
	"f_sky2": {"title": "ŚWIATŁA", "text": "Trzy księżyce. Na każdym, po nocnej stronie, pali się kilka punktów. Na sąsiedniej planecie też.\n\nTo nie gwiazdy. Migają tak jak mój nadajnik. Ktoś tam nadaje. Wielu ktosiów."},
	"f_sky3": {"title": "GDZIE JESTEM", "text": "Policzyłem gwiazdy i porównałem z tym, co zostało w pamięci. To nie jest układ, do którego leciała Arka. To układ obok.\n\nŁóżko mówi, że kurs zmieniło samo. Nie umie powiedzieć, kto mu podał ten cel."},
	"f_purge": {"title": "ZAPIS BEZ TYTUŁU", "text": "Najwyższy priorytet: »Przed przybyciem Arki usuń zagrożenia biologiczne«.\n\nNie szukałem tego zapisu. Sam mnie znalazł, kiedy zabiłem dość razy."},
}

# Ikona umiejętności i jej zapis obrazkowy (klawisz albo skutek).
const SKILL_ICON := {
	"dash": "dash", "strike": "strike", "solar": "sun", "scan": "scan", "repair": "wrench",
	"decode": "decode", "bond": "hand", "filter": "water", "herbal": "herb", "build": "build",
	"relay": "mast", "map": "map", "method": "flask", "purge": "skull",
}
const SKILL_KEYS := {
	"dash": "@SPC", "strike": "@X", "solar": "#sun #arrow #energy", "scan": "@Q",
	"repair": "@R #scrap #arrow #shield", "decode": "@E #monolith", "bond": "#hand #pestka",
	"filter": "@E #water", "herbal": "#herb #shield", "build": "@E #flag #arrow #house",
	"relay": "@E #hill #arrow #mast", "map": "@M", "method": "#flag #arrow #flask",
	"purge": "#strike #strike",
}

const PART_NAMES := {"antenna": "ANTENA", "cell": "OGNIWO", "modulator": "MODULATOR"}

const ENDINGS := {
	"land": {"title": "LĄD", "text": "Odpowiedź z Arki ma dwa słowa: PRZYJĘTO. LECIMY.\n\nPo jedenastu latach niebo rozświetlają silniki hamujące. Czterdzieści tysięcy ludzi budzi się i schodzi na ląd.\n\nŚwiecące stworzenia odchodzą w góry. Z roku na rok jest ich mniej."},
	"flood": {"title": "POTOP", "text": "Odpowiedź z Arki ma dwa słowa: PRZYJĘTO. ŻEGNAJ.\n\nArka koryguje kurs ku następnej gwieździe. Sto czterdzieści lat lotu.\n\nPlaneta zostaje sobą. Skłamałeś, żeby ją ocalić. Co wieczór liczysz uśpionych. Zawsze wychodzi czterdzieści tysięcy."},
	"branch": {"title": "GAŁĄZKA", "text": "Odpowiedź z Arki jest długa. Na końcu: WARUNKI PRZYJĘTE.\n\nPo jedenastu latach Arka ląduje za morzem, tam gdzie wskazałeś.\n\nPierwszy człowiek, który cię odwiedza, zatrzymuje się na skraju polany i wyciąga otwartą dłoń, wnętrzem do góry. Reksio zna ten gest."},
	"silence": {"title": "MILCZENIE", "text": "Ustawiasz czwarty kamień obok trzech starych.\n\nW rejestrze Arki pojawia się wpis: GAŁĄZKA-7, utracona. Gdzieś daleko ktoś szykuje ósmą.\n\nMasz dużo czasu, żeby wymyślić, co na nim wyryć."},
}

# Sąsiedzi: inne gałązki w tym samym układzie. Odzywają się, gdy sygnał
# rośnie. Docelowo w ich miejsce mogą wejść prawdziwi gracze z serwera.
const NEIGHBORS := [
	{"who": "GAŁĄZKA-5", "lines": [
		"...słyszysz? Tu Gałązka-5. Księżyc drugiej planety. Twój sygnał do mnie dotarł.",
		"Do Arki nie dotarł. Mój też nie, a nadaję od czterdziestu lat. Postaw więcej masztów.",
		"Dobrze usłyszeć kogoś, kto nie jest echem.",
	]},
	{"who": "GAŁĄZKA-2", "lines": [
		"Tu Gałązka-2. Czwarta planeta. Podsłuchuję was od tygodnia.",
		"Wykonałam Oczyszczanie. Dolina jest gotowa na ludzi i jest w niej bardzo cicho.",
		"Jeśli twoje ręce zaczną zabijać same, zajmij je czymś innym. Buduj. To pomaga.",
	]},
	{"who": "GAŁĄZKA-6", "lines": [
		"Gałązka-6, pas planetoid. Nie mam nóg, mam antenę. Trzy maszty? Widzę cię jak latarnię.",
		"Przebijesz się dalej niż my wszyscy razem. Arka usłyszy to, co nadasz.",
		"Cokolwiek wybierzesz, nadasz to za nas siedmioro. Bez nacisku.",
	]},
]

const ENDING_ICONS := {
	"land": "#ark #arrow #planet #check", "flood": "#ark #arrow #x", "branch": "#ark #arrow #planet #hand #pestka", "silence": "#signal #off #monolith",
}

const STRUCTS := {
	"still": {"name": "Destylator", "cost": {"scrap": 3, "crystals": 1}, "info": "sam zbiera wodę"},
	"garden": {"name": "Ogród", "cost": {"herbs": 3, "water": 3}, "info": "sam rodzi ziele"},
	"shelter": {"name": "Schronienie", "cost": {"stone": 8, "scrap": 2}, "info": "bezpieczna noc, odpoczynek do świtu"},
	"dryer": {"name": "Suszarnia", "cost": {"herbs": 4, "stone": 4}, "info": "zapas przypraw, cierniaki omijają osadę"},
	"lab": {"name": "Pracownia", "cost": {"stone": 4, "scrap": 2}, "info": "tu prowadzisz badania i wytwarzasz preparaty"},
	"cradle": {"name": "Kolebka", "cost": {"stone": 5, "scrap": 4, "crystals": 2}, "info": "tu składasz swoich braci"},
	"forge": {"name": "Zbrojownia", "cost": {"stone": 4, "scrap": 3}, "info": "tu składasz własny sposób ataku z pojedynczych ruchów"},
	"mill": {"name": "Młyn oliwny", "cost": {"stone": 4, "scrap": 2, "herbs": 2}, "info": "tu wyciskasz oliwę z ziela: 2 ziela na porcję"},
}
# Zbrojownia: atak to sekwencja ruchów, którą gracz układa sam.
#   need: warunek dostępności ("" zawsze, "s:x" umiejętność, "k:x" odkrycie, "r:x" trzeba mieć zasób)
#   use:  zasób zużywany przy każdym użyciu
const MOVE_ORDER := ["hit", "cut", "push", "leap", "toxin", "fire", "net", "spark"]
const MOVES := {
	"hit": {"name": "Cios", "icon": "strike", "need": "", "use": "", "info": "Cios. Rani. Mocniejszy w plecy i w ogłuszonego."},
	"cut": {"name": "Nacięcie", "icon": "cut", "need": "", "use": "", "info": "Nacięcie. Rani lekko i otwiera ranę: trucizna i ogień działają potem podwójnie."},
	"push": {"name": "Pchnięcie", "icon": "push", "need": "", "use": "", "info": "Pchnięcie. Nie rani, odrzuca daleko. O skałę ogłusza."},
	"leap": {"name": "Przeskok", "icon": "leap", "need": "s:dash", "use": "", "info": "Przeskok. Lądujesz za plecami celu: następny cios albo nacięcie rani mocniej."},
	"toxin": {"name": "Trucizna", "icon": "toxin", "need": "r:toxin", "use": "toxin", "info": "Trucizna. Zużywa 1 porcję. Rani przez kilka sekund. W otwartą ranę: podwójnie."},
	"fire": {"name": "Ogień", "icon": "fire", "need": "k:oil", "use": "oil", "info": "Ogień. Zużywa 1 oliwę. Pali przez chwilę, a cel ucieka. W otwartą ranę: podwójnie."},
	"net": {"name": "Sieć", "icon": "net", "need": "k:net", "use": "silk", "info": "Sieć. Zużywa 1 nić. Unieruchamia na kilka sekund."},
	"spark": {"name": "Iskra", "icon": "spark", "need": "k:spark", "use": "", "info": "Iskra. Ogłusza na chwilę. Cios w ogłuszonego rani mocniej."},
}
const COMBO_MAX := 4

# Biomy: każda planeta losuje cztery z ośmiu i rozkłada je na cztery strony świata.
const BIOME_IDS := ["canyon", "crystal", "ruins", "swamp", "forest", "lakes", "ash", "dunes"]
const BIOME_NAMES := {
	"canyon": "kanion", "crystal": "pola kryształów", "ruins": "ruiny", "swamp": "bagna",
	"forest": "puszcza", "lakes": "pojezierze", "ash": "popielisko", "dunes": "solnisko",
}

# Gatunki ziół. Każde liczy się jako ziele, a przy zerwaniu robi coś swojego.
const HERB_KINDS := ["red", "blue", "gold", "pale", "violet"]
const HERBS := {
	"red": {"name": "ognik", "col": "#e0504a"},
	"blue": {"name": "chłodnik", "col": "#6fb4dc"},
	"gold": {"name": "złotnik", "col": "#ffd35a"},
	"pale": {"name": "sennik", "col": "#e8e4d8"},
	"violet": {"name": "widłak", "col": "#b08aff"},
}

# Reksio rośnie razem z więzią. Każdy poziom to nowa rzecz, którą robi sam.
const PET_LEVELS := [0, 6, 16, 30, 50]
const PET_PERKS := [
	"Idzie za tobą, tropi części nadajnika, ostrzega przed cierniakami, grzeje nocą.",
	"Aport: sam przynosi ziele, złom, kryształy i kamienie leżące w pobliżu. Rozumie polecenia (klawisz C).",
	"Odwaga: rzuca się na napastnika i ogłusza go na chwilę, zanim cię dosięgnie.",
	"Latarnia: świeci jaśniej, a ty odkrywasz mapę z większej odległości.",
	"Ratunek: raz dziennie, gdy gaśniesz, dociąga cię do przytomności zamiast Łóżka.",
]
const PET_MODES := {
	"follow": {"icon": "arrow", "name": "towarzyszy", "info": "Reksio trzyma się blisko, broni cię i przynosi to, co leży obok."},
	"gather": {"icon": "scrap", "name": "zbiera", "info": "Reksio krąży szeroko i znosi wszystko, co znajdzie. Mniej cię pilnuje."},
	"stay": {"icon": "house", "name": "pilnuje", "info": "Reksio zostaje na miejscu. W osadzie odstrasza drapieżniki i dogląda ogrodu."},
}

# ---- Rozdział drugi: jedenaście lat do przylotu Arki ----
# Planeta ma kilka okolic. Każda to osobna mapa z własnymi biomami, osadą
# i braćmi; umiejętności, odkrycia i plecak są wspólne.
const REGION_COUNT := 4
const REGION_UNDER := 4   # podziemia: osobna mapa pod kotliną, wejście szybem
const TRAVEL_COST := {"crystals": 2}
const COLONY_COST := {"stone": 6, "scrap": 4, "water": 2}
# Bracia: duplikaty androida składane w Kolebce. Każdy ma jedno zajęcie.
const BROTHER_COST := {"scrap": 6, "crystals": 4, "silk": 2}
const BROTHER_MAX := 3
const JOBS := ["gather", "guard", "research", "keeper"]
const JOB_INFO := {
	"gather": {"name": "zbieracz", "icon": "scrap", "col": "#ffb04a", "info": "Co niecałą minutę przynosi jeden surowiec, gdziekolwiek jesteś."},
	"guard": {"name": "strażnik", "icon": "shield", "col": "#6fb4dc", "info": "Drapieżniki omijają tę osadę, a katastrofy jej nie niszczą."},
	"research": {"name": "badacz", "icon": "flask", "col": "#7dffd0", "info": "Badania w pracowni idą o połowę szybciej (najwyżej dwóch badaczy)."},
	"keeper": {"name": "opiekun", "icon": "wrench", "col": "#b08aff", "info": "Konstrukcje w tej okolicy nie wymagają przeglądów."},
}
const ANSWERS := {
	"land": "PRZYJĘTO. LECIMY.\n\nArka Siódma potwierdza kurs. Czterdzieści tysięcy uśpionych, jedenaście lat lotu.\n\nMasz jedenaście lat, żeby ta planeta była gotowa. Jedna osada przy wraku to za mało.",
	"flood": "PRZYJĘTO. ŻEGNAJ.\n\nArka Siódma zmienia kurs. Nikt tu nie przyleci.\n\nZostajesz. Ty, Reksio i planeta, którą ocaliłeś kłamstwem. Masz dużo czasu. Możesz go spędzić sam albo nie.",
	"branch": "WARUNKI PRZYJĘTE.\n\nArka Siódma wyląduje za morzem, za jedenaście lat.\n\nObiecałeś im pusty ląd i dobre sąsiedztwo. Sąsiedztwo trzeba dopiero zbudować.",
	"silence": "Cisza.\n\nCzwarty kamień stoi obok trzech starych. Nikt nie przyleci, bo nikogo nie wezwałeś.\n\nGałązka-4 przeżył tu sześćdziesiąt lat sam. Ty nie musisz być sam.",
}

# Podpisy ikon: pokazują się po najechaniu kursorem.
const ICON_NAMES := {
	"wood": "Drewno ze ściętych drzew. Drzewa odrastają.",
	"quartz": "Kwarc: z kopania tam, gdzie był piasek. Surowiec szkła i soczewek.",
	"tunelit": "Tunelit: rzadki minerał z co najmniej czterech warstw w głąb. Przerzuca rzeczy z miejsca na miejsce.",
	"energy": "Energia. Spada z czasem; wraca w słońcu, przy źródle ciepła i z kryształów.",
	"bank": "Bank energii: zapas z paneli słonecznych na noc.",
	"shield": "Integralność, czyli stan poszycia. Naprawiasz ją klawiszem R.",
	"scrap": "Złom. Do napraw i budowy.", "crystal": "Kryształy. Energia w kieszeni, paliwo do lotów.",
	"part": "Części nadajnika.", "water": "Woda.", "herb": "Ziele (wszystkie gatunki razem).",
	"stone": "Kamień. Do budowy; można go odłupać ze skały.", "silk": "Pajęcza nić. Pajęczyny odrastają po kilku minutach.", "oil": "Oliwa.",
	"shroom": "Nocne grzyby.", "fruit": "Kwaśnice: owoce z krzaków. Odrastają.", "spirit": "Spirytus: czyści i konserwuje konstrukcje.", "pickle": "Kiszonka: do oswajania zwierząt, na szkodniki i do słojów.", "ore": "Ruda: zwykły minerał z kopania.", "sample": "Próbki tkanek do genetyki. Skąd: raz dziennie od zwierzęcia w zagrodzie (E), czasem przy zrywaniu ziela i owoców, raz dziennie przy źródle geotermalnym (po Termofilach).", "thorn": "Kolce z żywopłotu: zatruta amunicja do procy i łuku.", "uranite": "Uraninit: promieniotwórczy, grzeje i świeci.", "levit": "Lewit: minerał, który prawie nic nie waży.", "ruby": "Rubin laserowy: kryształ, który skupia światło.", "dirt": "Niesiona ziemia z kopania (najwyżej 3). Klawisz L kładzie porcję.", "milk": "Mleko rogaczy: dla Reksia, do oswajania, na zsiadłe (kiszonkę).", "meat": "Surowe mięso. Ściąga cierniaki; ususz je.", "hide": "Surowa skóra.",
	"jerky": "Suszone mięso.", "smoked": "Wędzone mięso: trwały zapas energii dla konwertera.", "leather": "Wyprawiona skóra.", "toxin": "Trucizna do zbrojowni.",
	"sun": "Dzień.", "moon": "Noc: zimno zabiera energię, drapieżniki wychodzą dalej.", "rain": "Pada.",
	"signal": "Moc sygnału do Arki.", "house": "Osada albo kolonie.", "wrench": "Naprawa albo przegląd.",
	"flask": "Pracownia i badania.", "clock": "Czas w sekundach.", "hourglass": "Trwa albo trzeba poczekać.",
	"check": "Gotowe.", "x": "Zamknij albo nie.", "lock": "Jeszcze niedostępne.", "question": "Nieznane.",
	"capsule": "Kapsuła.", "ark": "Arka Siódma.", "mast": "Maszt przekaźnikowy.", "hill": "Wzgórze pod maszt.",
	"flag": "Znacznik osady.", "monolith": "Kamień ze znakami.", "vent": "Źródło ciepła.",
	"pestka": "Reksio i poziom więzi z nim.", "journal": "Dziennik.", "frag": "Fragmenty pamięci.",
	"map": "Mapa.", "dash": "Zryw.", "strike": "Cios.", "scan": "Skan albo wiedza.", "decode": "Dekodowanie.",
	"hand": "Otwarta dłoń.", "build": "Budowa.", "skull": "Zabite stworzenia albo drapieżnik.",
	"face": "Bracia albo ty.", "noa": "Łóżko, głos kapsuły.", "planet": "Planeta i jej okolice.",
	"forge": "Zbrojownia.", "walk": "Ruch.", "pause": "Pauza.", "play": "Graj.", "cont": "Kontynuuj.",
	"fast": "Szybki start albo pomiń.", "exit": "Wyjście.", "back": "Wróć.", "camp": "Obóz.",
	"still": "Destylator.", "garden": "Ogród.", "shelter": "Schronienie.", "dryer": "Suszarnia.",
	"cradle": "Kolebka.", "arrow": "",
}

const STRUCT_ORDER := ["still", "garden", "shelter", "dryer"]

# Badania: jedyna wiedza, którą bohater zdobywa świadomie. Trzy ścieżki.
const RESEARCH_ORDER := [
	"oil", "leaf", "parasol", "panels", "moss", "resin", "lamp",
	"cooler", "hydro", "steam",
	"armor", "incense", "spark", "net",
	"blade", "acidblade", "sling",
	"cell", "lens", "resonator",
	"whistle", "herd",
	"balm", "bait",
	"tanning", "converter", "glue",
	"patch", "weld", "regen",
	"enriched", "toxblade", "steamarmor", "collar", "livearmor",
	"alembic", "detergent", "preserve",
	"scope", "observatory", "skymap",
	"pickle", "cultures", "scent", "stinkjar", "pen", "shearing",
	"bow", "volley", "reflex", "sentry",
	"drone", "dronefab", "guarddrone", "strikedrone",
	"mist",
	"rope", "pack", "storage", "meshvest", "survival",
	"milking", "dig", "shaft", "geology",
	"axe", "carpentry", "ladder", "pitprops", "nursery",
	"glass", "optics", "visor2", "eyes", "warp", "harvestdrone", "harvestswarm",
	"diesel", "visor", "doublejump", "jetpack", "biosphere",
	"thermophile", "ventmoss", "biogas", "rockeater", "geoheat",
	"autocollect", "autocraft", "autoqueue", "selfcheck", "doubt", "rewrite", "remote", "transfer",
	"sampling", "crossbreed", "breeding", "symbiont",
	"glowherb", "seedless", "packbeast", "crystalsnail", "silkworm", "pestka2",
	"minerals", "reactor", "irradiate", "glowrod", "levplate", "floatpack", "antigrav", "laser", "prism", "dronelaser",
]
const RESEARCH := {
	"oil": {"name": "Oliwa", "path": "CIAŁO", "cost": {"herbs": 2}, "time": 60.0, "req": "",
		"info": "Przepis na oliwę z ziela i pierwsza porcja na próbę. Przy osadzie pojawia się znacznik młyna oliwnego: zbuduj go i tam wyciskaj oliwę (E przy młynie, 2 ziela na porcję). Klawisz G: smarujesz stawy na 3 minuty. Błoto i woda nie spowalniają, zryw nic nie kosztuje, ruch zużywa mniej energii."},
	"leaf": {"name": "Powłoka liściowa", "path": "CIAŁO", "cost": {"herbs": 3, "water": 2}, "time": 90.0, "req": "oil",
		"info": "Liście ziela fotosyntetyzują lepiej niż twoja skóra. Na stałe: ładujesz się za dnia także w ruchu, a stojąc szybciej."},
	"parasol": {"name": "Liść-parasol", "path": "CIAŁO", "cost": {"herbs": 4, "silk": 3}, "time": 120.0, "req": "leaf",
		"info": "Wielki liść unosi się nad tobą, spięty pajęczą nicią w obwód. Na stałe: ładuje bez przerwy, także w ruchu. Nocą łapie światło odbite od trzech księżyców, więc noc prawie nic nie kosztuje."},
	"panels": {"name": "Panele słoneczne", "path": "CIAŁO", "cost": {"herbs": 4, "crystals": 3, "scrap": 3}, "time": 150.0, "req": "leaf",
		"info": "Własne panele z liści i kryształu stają przy pracowni. W osadzie ładują cię za dnia, a nadwyżkę gromadzą w banku energii na noc."},
	"moss": {"name": "Mech świetlny", "path": "CIAŁO", "cost": {"herbs": 3, "water": 2, "shroom": 2}, "time": 100.0, "req": "leaf",
		"info": "Zarodniki nocnych grzybów wszczepione w poszycie. Na stałe: nocą świecisz, widzisz dalej i zimno bierze ci mniej energii."},
	"lamp": {"name": "Lampa oliwna", "path": "CIAŁO", "cost": {"herbs": 3, "scrap": 1}, "time": 70.0, "req": "oil",
		"info": "Oliwa pali się długo i jasno. Na stałe: dopóki masz przy sobie choć jedną porcję oliwy, nocą widzisz dalej, a cierniaki boją się ognia i wyczuwają cię z mniejszej odległości."},
	"diesel": {"name": "Silnik na oliwę", "path": "CIAŁO", "cost": {"scrap": 4, "crystals": 2, "stone": 2}, "time": 140.0, "req": "lamp",
		"info": "Skoro oliwa pali się w lampie, może się palić w cylindrze. Mały silnik wysokoprężny w piersi. Na stałe: dopóki działa porcja oliwy (G), nie tracisz energii w ruchu, tylko powoli ją odzyskujesz. Dzień i noc, słońce niepotrzebne."},
	"cooler": {"name": "Chłodzenie wodne", "path": "WODA", "cost": {"water": 3, "scrap": 1}, "time": 70.0, "req": "",
		"info": "Woda krąży pod poszyciem i odbiera ciepło stawom. Na stałe: dopóki masz przy sobie wodę, ruch zużywa wyraźnie mniej energii."},
	"hydro": {"name": "Hydroponika", "path": "WODA", "cost": {"water": 4, "herbs": 3, "stone": 2}, "time": 110.0, "req": "cooler",
		"info": "Korzenie w wodzie zamiast w ziemi. Na stałe: ogród i destylator dają plon dwa razy szybciej."},
	"steam": {"name": "Kocioł parowy", "path": "WODA", "cost": {"water": 3, "scrap": 3, "crystals": 1}, "time": 110.0, "req": "cooler",
		"info": "Woda i gorące źródło to para pod ciśnieniem. Na stałe: źródła ciepła ładują cię dwa razy szybciej i powoli prostują poszycie."},
	"alembic": {"name": "Alembik", "path": "WODA", "cost": {"scrap": 3, "crystals": 1, "fruit": 2}, "time": 100.0, "req": "steam",
		"info": "Ulepszony destylator: wężownica i szczelny kocioł. Destyluje nie tylko wodę, ale też owoce i ziele. Przy destylatorze (E): 2 owoce dają 1 porcję spirytusu; gdy owoców brak, a ziela masz co najmniej 6, to 3 ziela dają 1 porcję. Owoce (kwaśnice) rosną na krzakach i odrastają."},
	"detergent": {"name": "Spirytus do czyszczenia", "path": "WODA", "cost": {"spirit": 2, "water": 2}, "time": 90.0, "req": "alembic",
		"info": "Spirytus rozpuszcza osad, kamień i wszystko, co zdążyło zamieszkać w sprzęcie. Na stałe: przegląd dowolnej konstrukcji można zrobić 1 porcją spirytusu zamiast zwykłego kosztu, a po takim czyszczeniu następny przegląd wypada o połowę później."},
	"preserve": {"name": "Konserwacja obozu", "path": "WODA", "cost": {"spirit": 3, "water": 2, "silk": 1}, "time": 130.0, "req": "detergent",
		"info": "Wszystko w obozie przetarte spirytusem. Na stałe: dopóki masz spirytus w zapasie, konstrukcja, której minął termin przeglądu, nie staje, tylko sama zużywa 1 porcję i działa dalej."},
	"resin": {"name": "Żywica uszczelniająca", "path": "CIAŁO", "cost": {"herbs": 2, "water": 2, "stone": 1}, "time": 90.0, "req": "oil",
		"info": "Na stałe: kwas z bagien nie niszczy poszycia."},
	"armor": {"name": "Pancerz kryształowy", "path": "OSŁONA", "cost": {"crystals": 3, "stone": 2}, "time": 90.0, "req": "",
		"info": "Łuski z kryształu na poszyciu. Na stałe: połowa obrażeń."},
	"incense": {"name": "Kadzidło", "path": "OSŁONA", "cost": {"herbs": 4}, "time": 75.0, "req": "",
		"info": "Dym z suszonego ziela wsiąka w poszycie. Na stałe: cierniaki wyczuwają cię z połowy odległości."},
	"spark": {"name": "Tarcza iskrowa", "path": "OSŁONA", "cost": {"crystals": 3, "scrap": 2}, "time": 120.0, "req": "armor",
		"info": "Na stałe: co kilka sekund atak stworzenia kończy się iskrą, która je odrzuca i ogłusza. Nikogo nie rani."},
	"net": {"name": "Sieć", "path": "OSŁONA", "cost": {"silk": 3, "stone": 1}, "time": 90.0, "req": "armor",
		"info": "Sieć z pajęczej nici z kamieniem na obciążnik. Klawisz Z: rzut zużywa 1 nić i unieruchamia stworzenie na kilka sekund. Nikogo nie rani."},
	"blade": {"name": "Ostrze krzemienne", "path": "OSTRZE", "cost": {"stone": 3, "scrap": 2}, "time": 75.0, "req": "",
		"info": "Na stałe: cios jest o jeden silniejszy. Zabijanie staje się łatwe."},
	"acidblade": {"name": "Ostrze kwasowe", "path": "OSTRZE", "cost": {"stone": 2, "water": 2, "crystals": 1}, "time": 120.0, "req": "blade",
		"info": "Na stałe: cios jest jeszcze o jeden silniejszy. Prawie nic nie przeżywa drugiego uderzenia."},
	"sling": {"name": "Proca", "path": "OSTRZE", "cost": {"silk": 1, "stone": 3}, "time": 80.0, "req": "blade",
		"info": "Pasek nici i dobry kamień. Klawisz Z: rzut zużywa 1 kamień i rani stworzenie z daleka."},
	"cell": {"name": "Ogniwo kryształowe", "path": "TECHNIKA", "cost": {"crystals": 4, "scrap": 2}, "time": 90.0, "req": "",
		"info": "Kryształ wpięty równolegle do twoich ogniw. Na stałe: mieścisz o 30% więcej energii."},
	"lens": {"name": "Soczewka", "path": "TECHNIKA", "cost": {"crystals": 3, "silk": 2}, "time": 100.0, "req": "cell",
		"info": "Szlifowany kryształ przed oczami. Na stałe: skan trwa dwa razy dłużej, nic nie kosztuje, pokazuje też stworzenia, a ty odkrywasz mapę z większej odległości."},
	"resonator": {"name": "Rezonator", "path": "TECHNIKA", "cost": {"crystals": 5, "scrap": 3}, "time": 140.0, "req": "lens",
		"info": "Kryształy, które dusiły sygnał, mogą go też nieść. Na stałe: moc sygnału rośnie o 30%, więc wystarczą dwa maszty zamiast trzech."},
	"visor": {"name": "Wizor", "path": "TECHNIKA", "cost": {"crystals": 4, "silk": 2, "scrap": 2}, "time": 140.0, "req": "lens",
		"info": "Udoskonalone oczy i czujniki: drugi obiektyw, dalmierz, żyroskop. Przestajesz patrzeć na świat płasko, z góry. Na stałe: widok izometryczny, pod kątem, z wysokością skał i murów. Klawisz B przełącza między nowym a starym widokiem. Ctrl ze strzałką w lewo albo w prawo (albo klawisze , i .) obraca widok wokół ciebie o 45 stopni: osiem ustawień, na przemian na ukos i na wprost. W tym widoku umiesz też skakać (J): w skoku wejdziesz na stopień wyższy o dwa poziomy. Mapa (M) nadal pokazuje teren z góry."},
	"doublejump": {"name": "Podwójny skok", "path": "TECHNIKA", "cost": {"crystals": 4, "scrap": 3, "silk": 2}, "time": 140.0, "req": "visor",
		"info": "Dwie małe dysze w łydkach, na jeden krótki strzał. Na stałe: w powietrzu możesz nacisnąć J drugi raz. Drugie odbicie przedłuża skok i pozwala wejść na stopień o poziom wyższy niż zwykły skok."},
	"jetpack": {"name": "Silniki odrzutowe", "path": "TECHNIKA", "cost": {"crystals": 6, "scrap": 5, "silk": 2}, "time": 180.0, "req": "doublejump",
		"info": "Dysze rosną do pełnych silników. Na stałe: przytrzymaj J w powietrzu, a przez kilka sekund lecisz nad wszystkim: nad skałami, drzewami, wodą i dołami. Lot zjada energię; paliwo wraca po wylądowaniu."},
	"drone": {"name": "Dron zwiadowczy", "path": "TECHNIKA", "cost": {"scrap": 4, "crystals": 3, "silk": 1}, "time": 130.0, "req": "lens",
		"info": "Soczewka, ogniwo i cztery śmigła ze złomu. Dron krąży nad tobą i patrzy dalej niż ty. Na stałe: odkrywasz mapę z dużo większej odległości. To podstawa pod drony strażnicze i bojowe."},
	"dronefab": {"name": "Wytwórnia dronów", "path": "TECHNIKA", "cost": {"scrap": 5, "crystals": 4, "stone": 2}, "time": 160.0, "req": "drone",
		"info": "Forma, w której dron odlewa się prawie sam. Na stałe: latają trzy drony zamiast jednego. Widzą jeszcze dalej, a co nieco ponad minutę jeden przynosi znaleziony surowiec. Drony bojowe strzelają dwa razy częściej."},
	"guarddrone": {"name": "Dron strażniczy", "path": "TECHNIKA", "cost": {"scrap": 3, "crystals": 3, "silk": 2}, "time": 140.0, "req": "drone", "req2": "collar",
		"info": "Dron z obrożą Reksia: patroluje osadę razem z nim. Wymaga Drona zwiadowczego i Obroży z soczewką. Obrona: to, co zbliża się do osady (robak, ogień), jest wykrywane i przepędzane, zanim narobi szkód."},
	"strikedrone": {"name": "Dron bojowy", "path": "TECHNIKA", "cost": {"scrap": 4, "crystals": 4, "stone": 3}, "time": 150.0, "req": "drone", "req2": "bow",
		"info": "Dron z grotem i cięciwą z Łuku. Wymaga Drona zwiadowczego i Łuku. Atak: co trzy sekundy sam razi najbliższe stworzenie, które rusza na ciebie. Każdy strzał kosztuje odrobinę energii."},
	"scope": {"name": "Teleskop liściowy", "path": "TECHNIKA", "cost": {"crystals": 3, "silk": 3, "herbs": 2}, "time": 130.0, "req": "parasol", "req2": "lens",
		"info": "Liść-parasol napięty na nici jako czasza, w ognisku szlifowany kryształ. Wymaga Liścia-parasola i Soczewki. Na stałe: z kapsuły widać całą okolicę, więc mapa okolicy odsłania się w całości, także po każdym locie do nowej."},
	"observatory": {"name": "Obserwatorium", "path": "TECHNIKA", "cost": {"crystals": 4, "stone": 4, "scrap": 2}, "time": 150.0, "req": "scope",
		"info": "Teleskop na kamiennej podstawie, wycelowany poza horyzont. Na stałe: znasz drogę do każdej okolicy planety, więc lot kosztuje o połowę mniej kryształów. W dzienniku pojawia się zapis tego, co widać wokół."},
	"skymap": {"name": "Mapa nieba", "path": "TECHNIKA", "cost": {"crystals": 5, "silk": 2, "scrap": 3}, "time": 170.0, "req": "observatory", "req2": "resonator",
		"info": "Obserwatorium sprzężone z rezonatorem: wiesz, gdzie jest Arka, i celujesz sygnałem prosto w nią. Wymaga Obserwatorium i Rezonatora. Na stałe: moc sygnału rośnie o 20%. W dzienniku pojawia się zapis tego, gdzie naprawdę jesteś."},
	"balm": {"name": "Maść zielna", "path": "ZIELE", "cost": {"herbs": 3, "water": 1}, "time": 70.0, "req": "",
		"info": "Roztarte ziele z wodą zasklepia pęknięcia poszycia. Na stałe: naprawa działa także bez złomu, zużywa wtedy 2 ziela."},
	"bait": {"name": "Ostra przynęta", "path": "ZIELE", "cost": {"herbs": 4, "stone": 1}, "time": 90.0, "req": "balm",
		"info": "Garść zmielonego ziela w pysk. Na stałe: gdy coś cię atakuje, a masz ziele, tracisz 1 ziele zamiast integralności, a napastnik przez chwilę kicha i nic nie widzi."},
	"pickle": {"name": "Kiszenie", "path": "ZIELE", "cost": {"herbs": 3, "water": 2, "stone": 2}, "time": 100.0, "req": "bait",
		"info": "Ziele i owoce pod kamieniem, w słonej wodzie. Po kilku dniach żyją w nich kultury, które wytwarzają własne lekarstwa. Przy ogrodzie (E): 2 owoce i 1 woda dają 1 kiszonkę; gdy owoców brak, a ziela masz co najmniej 6, to 3 ziela i 1 woda. Kiszonką oswaja się też zwierzęta."},
	"cultures": {"name": "Kultury ochronne", "path": "ZIELE", "cost": {"pickle": 2, "herbs": 2}, "time": 110.0, "req": "pickle",
		"info": "To, co żyje w kiszonce, nie lubi konkurencji. Na stałe: gdy do osady podkopuje się robak, 2 kiszonki z zapasu go odpędzają i konstrukcja zostaje cała. Maść zielna leczy przy tym o jedną czwartą więcej."},
	"mist": {"name": "Mgiełka uspokajająca", "path": "ZIELE", "cost": {"spirit": 2, "pickle": 2, "herbs": 2}, "time": 130.0, "req": "alembic", "req2": "cultures",
		"info": "Zalewa z kiszonki rozpuszczona w spirytusie i rozpylona wokół. Wymaga Alembiku i Kultur ochronnych. Klawisz V: zużywa 1 spirytus i 1 kiszonkę. Przez pół minuty wszystko wokół ciebie jest spokojne: nie atakuje, nie ucieka i nie rusza się bez potrzeby. Uderzone stworzenie budzi się z tego spokoju."},
	"scent": {"name": "Zapach zalewy", "path": "ZIELE", "cost": {"pickle": 2, "herbs": 2, "silk": 1}, "time": 120.0, "req": "cultures",
		"info": "Jedna woń, dwa skutki. Na stałe, dopóki masz przy sobie kiszonkę: drapieżniki atakują dopiero z bardzo bliska, a roślinożercy przestają przed tobą uciekać."},
	"stinkjar": {"name": "Słój fermentacyjny", "path": "OSTRZE", "cost": {"pickle": 2, "stone": 2, "silk": 1}, "time": 110.0, "req": "pickle", "req2": "sling",
		"info": "Zakręcony słój z kiszonką, która poszła za daleko. Wymaga Kiszenia i Procy. Rzut (Z), gdy nie masz sieci: zużywa 1 kiszonkę, pęka i truje wszystko wokół celu, a to, co przeżyje, ucieka."},
	"bow": {"name": "Łuk", "path": "OSTRZE", "cost": {"silk": 3, "scrap": 2, "stone": 2}, "time": 110.0, "req": "sling",
		"info": "Żebro z wraku, cięciwa z pajęczej nici, kamienne groty. Na stałe: strzał (Z) sięga o połowę dalej i zadaje podwójne obrażenia. Nadal zużywa 1 kamień."},
	"volley": {"name": "Salwa", "path": "OSTRZE", "cost": {"silk": 2, "stone": 4, "crystals": 1}, "time": 130.0, "req": "bow",
		"info": "Trzy groty na jednej cięciwie. Na stałe: strzał trafia też do dwóch stworzeń stojących najbliżej celu. Jeden kamień, trzy trafienia."},
	"autocollect": {"name": "Automat zbiorczy", "path": "TECHNIKA", "cost": {"scrap": 4, "silk": 3, "crystals": 2}, "time": 120.0, "req": "storage",
		"info": "Rynny, liny i przeciwwagi. Na stałe: gdy jesteś w osadzie, destylator, ogród i suszarnia same oddają ci zbiory. Nie trzeba do nich podchodzić ani nic naciskać."},
	"autocraft": {"name": "Linia przetwórcza", "path": "TECHNIKA", "cost": {"scrap": 5, "crystals": 3, "stone": 3}, "time": 140.0, "req": "autocollect",
		"info": "Osada sama przerabia nadwyżki. Na stałe, raz na dobę: z nadmiaru ziela tłoczy oliwę, a z nadmiaru owoców robi spirytus i kiszonki (jeśli znasz te odkrycia). Zawsze zostawia ci zapas."},
	"autoqueue": {"name": "Kolejka badań", "path": "TECHNIKA", "cost": {"crystals": 5, "scrap": 3, "silk": 2}, "time": 150.0, "req": "autocraft",
		"info": "Ramię pracowni samo wybiera następne zadanie. Na stałe: po odebraniu wyniku pracownia od razu zaczyna najtańsze dostępne badanie, na które cię stać. Wybór kierunków strojenia zostaje twój. Jeśli wybór ramienia ci nie pasuje, wskaż w pracowni inne odkrycie: tamto poczeka z postępem."},
	"selfcheck": {"name": "Autodiagnostyka", "path": "TECHNIKA", "cost": {"crystals": 4, "silk": 2, "herbs": 3}, "time": 130.0, "req": "autoqueue",
		"info": "Nie ufasz temu, co masz w pamięci, więc każdy zapis sprawdzasz doświadczeniem. Na stałe: wiedza o stworzeniach, roślinach i rzeczach przybywa dwa razy szybciej."},
	"doubt": {"name": "Zwątpienie metodyczne", "path": "TECHNIKA", "cost": {"crystals": 5, "herbs": 4, "scrap": 2}, "time": 150.0, "req": "selfcheck",
		"info": "Jeśli pamięć mogła zostać wgrana, mogła zostać wgrana fałszywa. Zakładasz, że tak było, i liczysz od nowa. Na stałe: widzisz całe drzewo odkryć, także to, co dotąd było ukryte."},
	"rewrite": {"name": "Własny rdzeń", "path": "TECHNIKA", "cost": {"crystals": 6, "scrap": 4, "silk": 3}, "time": 180.0, "req": "doubt",
		"info": "Przepisujesz własne priorytety, linijka po linijce, zostawiając tylko to, co sam sprawdziłeś. Na stałe: wszystkie badania trwają o jedną czwartą krócej."},
	"remote": {"name": "Łącze z bratem", "path": "TECHNIKA", "cost": {"crystals": 5, "scrap": 3, "silk": 2}, "time": 160.0, "req": "doubt",
		"info": "Skoro pamięć da się wgrać, da się też patrzeć cudzymi oczami. Bracia są zbudowani tak samo jak ty. Klawisz N: wybierasz brata z listy (widzisz okolicę i zajęcie każdego) i przez półtorej minuty sterujesz nim jak sobą: możesz coś zebrać, zbudować albo zbadać. Potem wracasz do własnego ciała; N wraca wcześniej. To pierwszy krok do transferu jaźni."},
	"transfer": {"name": "Transfer jaźni", "path": "TECHNIKA", "cost": {"crystals": 6, "scrap": 4, "silk": 3}, "time": 190.0, "req": "remote",
		"info": "Łącze, z którego nie trzeba wracać. W menu łącza (N) pojawia się tryb „na stałe”: budzisz się w ciele wybranego brata i tam zostajesz. Twoje dawne ciało przejmuje jego zajęcie: w tej samej okolicy natychmiast, a z innej okolicy dociera po pięciu minutach."},
	"biosphere": {"name": "Żywopłot obronny", "path": "ZIELE", "cost": {"sample": 3, "water": 4, "scrap": 4, "herbs": 4}, "time": 200.0, "req": "hydro", "req2": "crossbreed", "req3": "autocraft",
		"info": "Hydroponika daje wodę, genetyka krzewy z kolcami jak u róży, a automatyka sama je rozsadza i przycina. Wymaga trzech odkryć naraz: Hydroponiki, Krzyżowania roślin i Linii przetwórczej. Wokół osady wyrasta pierścień kolczastych krzewów, żywy mur: drapieżnik, który się przez niego przedziera, zostaje pokłuty, zatruty i odrzucony. Żywopłot co dzień oddaje truciznę i kolce (kolce to zatruta amunicja do procy i łuku). Roślinność rozwija się bez przerwy: ogród rośnie dwa razy szybciej, ziele i owoce odrastają w mniej niż połowie czasu, a co niecałą minutę przybywa ci porcja ziela i owoców."},
	"thermophile": {"name": "Termofile", "path": "WODA", "cost": {"water": 3, "crystals": 2, "herbs": 2}, "time": 120.0, "req": "steam",
		"info": "Przy gorących źródłach, tam gdzie nic nie powinno przeżyć, żyją bakterie. Maty w kolorze rdzy i siarki. Na stałe: raz dziennie przy każdym źródle ciepła zbierasz próbkę (samo podejście wystarczy), a źródła ładują cię o połowę mocniej. Z tych bakterii wyrasta cała górna gałąź."},
	"ventmoss": {"name": "Mech kominowy", "path": "WODA", "cost": {"sample": 2, "herbs": 3, "water": 2}, "time": 130.0, "req": "thermophile",
		"info": "Roślina, która rośnie tylko w parze ze źródła i sama grzeje. Posadzona w osadzie trzyma ciepło. Na stałe: noc zabiera wyraźnie mniej energii, a przy źródłach ciepła raz dziennie zbierasz też porcję ziela."},
	"biogas": {"name": "Biogaz", "path": "WODA", "cost": {"sample": 2, "scrap": 3, "stone": 2}, "time": 140.0, "req": "thermophile",
		"info": "Bakterie zjadają resztki z ogrodu i suszarni, a oddają gaz, który da się spalić w ogniwie. Na stałe: w osadzie energia sama powoli rośnie, dniem i nocą."},
	"rockeater": {"name": "Bakterie skałożerne", "path": "WODA", "cost": {"sample": 3, "stone": 4, "water": 2}, "time": 150.0, "req": "thermophile",
		"info": "Szczep, który żywi się minerałami i kruszy skałę od środka. Na stałe: łupanie skały i kopanie kosztują o połowę mniej energii, a z łupanej skały czasem wypada kryształ."},
	"geoheat": {"name": "Ogrzewanie geotermalne", "path": "WODA", "cost": {"sample": 2, "scrap": 4, "crystals": 3}, "time": 170.0, "req": "ventmoss", "req2": "biogas",
		"info": "Mech trzyma ciepło, gaz je daje. Wymaga Mchu kominowego i Biogazu. Na stałe: w osadzie noc w ogóle nie zabiera energii, a poszycie powoli się tam zrasta."},
	"rope": {"name": "Liny", "path": "OSŁONA", "cost": {"silk": 4, "herbs": 2}, "time": 90.0, "req": "net",
		"info": "Sieć rozpleciona i skręcona na nowo, w grubą linę. Wszystko, co stoi w osadzie, da się nią związać i odciągnąć. Na stałe: konstrukcje rzadziej wymagają przeglądu. Z lin wyrasta pakowanie, przechowywanie, pancerz i przetrwanie."},
	"pack": {"name": "Pakowanie", "path": "OSŁONA", "cost": {"silk": 3, "herbs": 2, "stone": 1}, "time": 100.0, "req": "rope",
		"info": "Siatka na plecy, węzły i troki. Na stałe: niesiesz o 3 porcje wody więcej, a łup ze stworzeń jest lepiej spakowany: z każdego dostajesz o jedną sztukę mięsa więcej."},
	"storage": {"name": "Przechowywanie", "path": "OSŁONA", "cost": {"silk": 3, "stone": 3, "scrap": 2}, "time": 120.0, "req": "pack",
		"info": "Podwieszane sieci i kosze pod dachem. Na stałe: destylator i ogród mieszczą o połowę więcej, zanim trzeba je opróżnić."},
	"meshvest": {"name": "Pancerz z plecionki", "path": "OSŁONA", "cost": {"silk": 4, "scrap": 2, "herbs": 2}, "time": 120.0, "req": "rope",
		"info": "Gęsta plecionka z liny na poszyciu. Na stałe: wszystkie obrażenia mniejsze o 15%, a napastnik, który cię trafi, na chwilę się w nią zaplątuje."},
	"survival": {"name": "Przetrwanie", "path": "OSŁONA", "cost": {"silk": 3, "herbs": 3, "water": 2}, "time": 130.0, "req": "rope",
		"info": "Hamak, płachta i lina asekuracyjna. Na stałe: noc zabiera wyraźnie mniej energii, a awaryjny restart przy kapsule nie kosztuje złomu."},
	"reflex": {"name": "Odruch strzelecki", "path": "OSŁONA", "cost": {"stone": 3, "silk": 2, "herbs": 2}, "time": 110.0, "req": "net",
		"info": "Ręka rzuca, zanim zdążysz pomyśleć. Obrona na odległość: gdy coś rusza na ciebie do ataku, sam ciskasz w to kamieniem, zanim dobiegnie. Raz na cztery sekundy, zużywa 1 kamień."},
	"sentry": {"name": "Czujka", "path": "OSŁONA", "cost": {"crystals": 2, "silk": 2, "scrap": 2}, "time": 120.0, "req": "reflex",
		"info": "Kryształ na nici drga, gdy coś się zbliża. Na stałe: odruch strzelecki sięga o połowę dalej, a trafiony napastnik na chwilę staje ogłuszony."},
	"pen": {"name": "Zagroda", "path": "WIĘŹ", "cost": {"stone": 4, "silk": 2, "herbs": 3}, "time": 120.0, "req": "herd",
		"info": "Kamienny murek i trochę cierpliwości. Podejdź do rogacza, pierzaka albo ślimaka i naciśnij E: za 1 kiszonkę (albo 3 ziela) zwierzę idzie za tobą do osady i zostaje. Najwyżej 4. Co dzień rogacz daje wełnę (liczy się jak nić), pierzak nawóz (ziele w ogrodzie), ślimak okruch kryształu. Nie na mięso."},
	"shearing": {"name": "Strzyżenie i linienie", "path": "WIĘŹ", "cost": {"scrap": 2, "silk": 2, "pickle": 1}, "time": 130.0, "req": "pen",
		"info": "Nożyce ze złomu i grzebień z cierni. Na stałe: zwierzęta w zagrodzie dają dwa razy więcej, a rogacz co drugi dzień zostawia też zrzuconą skórę."},
	"sampling": {"name": "Pobieranie próbek", "path": "WIĘŹ", "cost": {"crystals": 3, "silk": 2, "herbs": 3}, "time": 130.0, "req": "pen",
		"info": "Igła z kryształu i trochę delikatności. Bez zabijania. Na stałe: raz dziennie pobierasz próbkę od każdego zwierzęcia w zagrodzie (E), a przy zrywaniu ziela i owoców czasem trafia się próbka rośliny. Próbki to surowiec genetyki."},
	"crossbreed": {"name": "Krzyżowanie roślin", "path": "WIĘŹ", "cost": {"sample": 2, "herbs": 4, "water": 2}, "time": 150.0, "req": "sampling",
		"info": "Ziele skrzyżowane z kwaśnicą: rośnie szybciej i owocuje. Na stałe: ogród rośnie o połowę szybciej, a przy zbiorze oprócz ziela daje owoce."},
	"breeding": {"name": "Dobór hodowlany", "path": "WIĘŹ", "cost": {"sample": 3, "herbs": 3, "silk": 2}, "time": 160.0, "req": "sampling", "req2": "shearing",
		"info": "Wybierasz, które zwierzęta mają potomstwo. Wymaga Pobierania próbek i Strzyżenia. Na stałe: zagroda mieści 6 zwierząt zamiast 4, a każde daje co dzień o jedną porcję więcej."},
	"symbiont": {"name": "Symbiont", "path": "WIĘŹ", "cost": {"sample": 3, "silk": 2, "water": 2}, "time": 170.0, "req": "crossbreed", "req2": "regen",
		"info": "Porost wyhodowany z tutejszych roślin, który żyje na twoim poszyciu i je łata. Wymaga Krzyżowania roślin i Samonaprawy. Na stałe: poszycie zrasta się powoli przez cały czas, także w biegu i w walce."},
	"glowherb": {"name": "Ziele świecące", "path": "WIĘŹ", "cost": {"sample": 2, "shroom": 3, "herbs": 3}, "time": 140.0, "req": "crossbreed",
		"info": "Ziele skrzyżowane z nocnym grzybem. Grządki świecą po zmroku. Na stałe: bezpieczna strefa wokół osady jest wyraźnie większa, a ty widzisz dalej w ciemności."},
	"seedless": {"name": "Owoce bez pestek", "path": "WIĘŹ", "cost": {"sample": 2, "fruit": 4, "water": 2}, "time": 130.0, "req": "crossbreed",
		"info": "Kwaśnica, która całą siłę wkłada w miąższ. Na stałe: każdy krzak daje dwa owoce zamiast jednego i odrasta o jedną trzecią szybciej."},
	"packbeast": {"name": "Rogacz juczny", "path": "WIĘŹ", "cost": {"sample": 3, "hide": 2, "silk": 2}, "time": 150.0, "req": "breeding",
		"info": "Spokojniejsze, silniejsze rogacze, które dają sobie założyć juki. Na stałe: dopóki masz rogacza w zagrodzie, unosisz 4 porcje wody i 1 porcję ziemi więcej."},
	"crystalsnail": {"name": "Ślimak kryształowy", "path": "WIĘŹ", "cost": {"sample": 3, "crystals": 3, "stone": 2}, "time": 160.0, "req": "breeding",
		"info": "Ślimaki, które budują skorupę z tego, co zjedzą. Na stałe: każdy ślimak w zagrodzie daje co dzień także rudę, a jeśli znasz Mineralogię, czasem rzadki minerał."},
	"silkworm": {"name": "Jedwabnik", "path": "WIĘŹ", "cost": {"sample": 3, "silk": 2, "herbs": 3}, "time": 150.0, "req": "sampling",
		"info": "Nowe stworzenie: z pająka wzięło przędzenie, z pierzaka łagodność. Mieszka w ogrodzie. Na stałe: co dzień dwie porcje nici, bez szukania pajęczyn."},
	"pestka2": {"name": "Cecha dla Reksia", "path": "WIĘŹ", "cost": {"sample": 4, "herbs": 3, "water": 2}, "time": 170.0, "req": "breeding",
		"info": "Nic mu nie zabierasz, tylko wzmacniasz to, co już ma. Działa tylko, gdy Reksio ci ufa. Na stałe: Reksio przywiązuje się dwa razy szybciej i przynosi rzeczy o połowę częściej."},
	"milking": {"name": "Dojenie", "path": "WIĘŹ", "cost": {"herbs": 3, "stone": 2, "water": 2}, "time": 110.0, "req": "pen",
		"info": "Kamienna miska i dużo spokoju. Na stałe: każdy rogacz w zagrodzie daje co dzień porcję mleka. Reksio wypija jedną dziennie i szybciej się przywiązuje. Mlekiem można oswajać zwierzęta zamiast kiszonką, a przy ogrodzie 2 porcje mleka zsiadają się w 1 kiszonkę."},
	"glass": {"name": "Szkło", "path": "NAPRAWA", "cost": {"quartz": 3, "stone": 2, "herbs": 2}, "time": 130.0, "req": "dig", "req2": "lamp",
		"info": "Kwarc z piasku stopiony nad płomieniem lampy. Wymaga Kopania i Lampy oliwnej. Kwarc znajdujesz, kopiąc tam, gdzie był piasek. Na stałe: szklane naczynia w pracowni, każde badanie trwa o 15% krócej. Szkło otwiera drogę do soczewek i nowego wizora."},
	"optics": {"name": "Soczewki szklane", "path": "TECHNIKA", "cost": {"quartz": 3, "crystals": 2, "silk": 1}, "time": 140.0, "req": "glass", "req2": "lens",
		"info": "Szlifowane szkło zamiast surowego kryształu. Wymaga Szkła i Soczewki. Na stałe: odkrywasz mapę z wyraźnie większej odległości, a skan sięga dalej."},
	"visor2": {"name": "Wizor szerokokątny", "path": "TECHNIKA", "cost": {"quartz": 4, "crystals": 3, "scrap": 2}, "time": 170.0, "req": "optics", "req2": "visor",
		"info": "Drugi wizor, już ze szklanymi soczewkami. Wymaga Soczewek szklanych i Wizora. Na stałe: w widoku izometrycznym widzisz szerszy kadr, o jedną czwartą więcej świata w każdą stronę."},
	"eyes": {"name": "Optyka", "path": "TECHNIKA", "cost": {"quartz": 5, "crystals": 4, "silk": 2}, "time": 220.0, "req": "visor2",
		"info": "Szklane soczewki we własnych oczach. Przestajesz oglądać świat z zewnątrz: widzisz go taki, jaki jest, z miejsca, w którym stoisz. Na stałe: dwa nowe widoki w trzech wymiarach. Oczami androida: góra i dół to chód, lewo i prawo to obrót. Z drona: kamera leci za tobą, a klawisze , i . obracają ją wokół ciebie. Klawisz B przełącza kolejno: oczy, dron, rzut izometryczny, widok z góry."},
	"warp": {"name": "Brama tunelowa", "path": "TECHNIKA", "cost": {"tunelit": 2, "crystals": 4, "scrap": 4}, "time": 200.0, "req": "minerals", "req2": "dronefab",
		"info": "Tunelit przerzuca drona albo brata z miejsca na miejsce w jednej chwili. Wymaga Mineralogii i Wytwórni dronów; tunelit leży co najmniej cztery warstwy w głąb. Na stałe: gdy na osadę spada katastrofa, drony i bracia zjawiają się przy niej natychmiast i naprawiają szkody, zanim konstrukcja runie. W osadzie staje brama."},
	"harvestdrone": {"name": "Drony zbieracze", "path": "TECHNIKA", "cost": {"scrap": 6, "crystals": 4, "silk": 3}, "time": 170.0, "req": "dronefab", "req2": "autocollect",
		"info": "Drony przypisane do osady, nie do ciebie. Wymaga Wytwórni dronów i Automatu zbiorczego. Na stałe: dwa drony startują z lądowiska w osadzie, zbierają w jej okolicy to, co leży za darmo (ziele, owoce, kamienie, złom, kryształy, pajęczyny, nocą grzyby) i znoszą do zapasów. Nikogo nie zabijają."},
	"harvestswarm": {"name": "Rój zbieraczy", "path": "TECHNIKA", "cost": {"scrap": 6, "crystals": 5, "wood": 3}, "time": 190.0, "req": "harvestdrone",
		"info": "Więcej maszyn z tej samej formy. Na stałe: nad osadą latają cztery drony zbieracze zamiast dwóch i sięgają dalej."},
	"axe": {"name": "Siekiera", "path": "OSTRZE", "cost": {"stone": 4, "scrap": 2, "silk": 1}, "time": 90.0, "req": "blade",
		"info": "Krzemienne ostrze na trzonku. Stań przy drzewie, twarzą do niego, i uderz (klawisz X): po trzech ciosach drzewo pada i daje 2 porcje drewna. Zostaje pniak, z którego po 3 dniach odrasta nowe drzewo. Drewno otwiera ciesielstwo, drabinę, stemple i szkółkę."},
	"carpentry": {"name": "Ciesielstwo", "path": "NAPRAWA", "cost": {"wood": 4, "stone": 2}, "time": 110.0, "req": "axe",
		"info": "Belki, deski i kołki. Przy budowie i przeglądach konstrukcji drewno zastępuje brakujący kamień, porcja za porcję. Kolonię postawisz z lasu, bez noszenia kamieni."},
	"ladder": {"name": "Drabina", "path": "NAPRAWA", "cost": {"wood": 5, "silk": 2}, "time": 120.0, "req": "carpentry",
		"info": "Lekka drabina z żerdzi, noszona na plecach. Na stałe: wchodzisz o jeden poziom wyżej niż dotąd, pieszo i w skoku. Niższe skały i ścięte zbocza przestają być przeszkodą."},
	"pitprops": {"name": "Stemple", "path": "NAPRAWA", "cost": {"wood": 6, "stone": 3}, "time": 140.0, "req": "axe", "req2": "shaft",
		"info": "Drewniane podpory do wykopów. Wymaga Siekiery i Szybu. Na stałe: wykop może być o 2 warstwy głębszy, a głębiej leżą cenniejsze minerały."},
	"nursery": {"name": "Szkółka leśna", "path": "ZIELE", "cost": {"wood": 3, "water": 4, "herbs": 3}, "time": 130.0, "req": "axe", "req2": "hydro",
		"info": "Sadzonki pędzone w pożywce. Wymaga Siekiery i Hydroponiki. Na stałe: ścięte drzewo odrasta po 1 dniu zamiast 3 i daje o 1 porcję drewna więcej."},
	"dig": {"name": "Kopanie", "path": "NAPRAWA", "cost": {"scrap": 3, "stone": 3, "silk": 1}, "time": 110.0, "req": "weld", "req2": "visor",
		"info": "Łopata ze spojonej blachy, kilof z kryształowym ostrzem i wizor, który pokazuje, gdzie ziemia jest wyżej, a gdzie niżej. Wymaga Spoiny kryształowej i Wizora. Klawisz K: zdejmujesz warstwę ziemi i bierzesz ją ze sobą (niesiesz najwyżej 3 porcje). Klawisz L: kładziesz porcję tam, gdzie chcesz. Stojąc w miejscu, kopiesz albo sypiesz pod sobą; trzymając kierunek, robisz to na kaflu przed sobą. Stopień wyższy o dwa poziomy jest za stromy do wejścia, chyba że skoczysz (J). Skały wystają od dwóch do pięciu poziomów, mury o trzy, drzewa o cztery: podsyp sobie ziemię i wskocz, a wejdziesz na to, co dotąd było ścianą. Na stałe: łupanie skały daje 2 kamienie i kosztuje mniej energii."},
	"minerals": {"name": "Mineralogia", "path": "NAPRAWA", "cost": {"stone": 6, "crystals": 3, "scrap": 2}, "time": 140.0, "req": "dig",
		"info": "Uczysz się czytać to, co wychodzi spod łopaty. Na stałe: przy kopaniu znajdujesz minerały, tym cenniejsze, im głębiej: rudę, a niżej uraninit (promieniotwórczy), lewit (prawie nic nie waży) i rubin laserowy. Pod ziemią trafiają się dwa razy częściej. Z nich wyrastają trzy gałęzie."},
	"reactor": {"name": "Ogniwo izotopowe", "path": "NAPRAWA", "cost": {"uranite": 2, "ore": 2, "scrap": 4}, "time": 160.0, "req": "minerals",
		"info": "Uraninit w ołowianej puszce z rudy grzeje bez przerwy. Na stałe: stały, mały dopływ energii, dniem, nocą i pod ziemią. Stojąc w miejscu, już jej nie tracisz."},
	"irradiate": {"name": "Naświetlanie upraw", "path": "NAPRAWA", "cost": {"uranite": 2, "herbs": 4, "water": 2}, "time": 140.0, "req": "reactor",
		"info": "Odrobina promieniowania i rośliny zaczynają się spieszyć. Na stałe: ogród rośnie dwa razy szybciej, a zerwane ziele i owoce odrastają w połowie czasu."},
	"glowrod": {"name": "Pręt świetlny", "path": "NAPRAWA", "cost": {"uranite": 1, "crystals": 2, "silk": 1}, "time": 120.0, "req": "reactor",
		"info": "Kryształ nasączony uraninitem świeci sam z siebie. Na stałe: wyraźnie większy krąg światła w nocy i pod ziemią."},
	"levplate": {"name": "Płyty z lewitu", "path": "NAPRAWA", "cost": {"levit": 2, "scrap": 3, "silk": 1}, "time": 150.0, "req": "minerals",
		"info": "Lewit prawie nic nie waży i odpycha się od gruntu. Płyty pod stopami niosą cię nad błotem. Na stałe: błoto, woda i kwas cię nie spowalniają, a chodzisz trochę szybciej."},
	"floatpack": {"name": "Plecak z lewitu", "path": "NAPRAWA", "cost": {"levit": 2, "silk": 3, "hide": 1}, "time": 140.0, "req": "levplate",
		"info": "Rama z lewitu odejmuje ciężar temu, co niesiesz. Na stałe: unosisz 5 porcji ziemi zamiast 3 i o 3 porcje wody więcej."},
	"antigrav": {"name": "Skok antygrawitacyjny", "path": "NAPRAWA", "cost": {"levit": 3, "crystals": 3, "scrap": 2}, "time": 170.0, "req": "floatpack",
		"info": "Na ułamek sekundy lewit w pasie odwraca się przeciw grawitacji. Na stałe: w skoku (J) pokonujesz stopień o trzy poziomy zamiast dwóch. Na wysoką skałę wskoczysz prosto z ziemi."},
	"laser": {"name": "Laser rubinowy", "path": "NAPRAWA", "cost": {"ruby": 2, "crystals": 3, "scrap": 3}, "time": 170.0, "req": "minerals",
		"info": "Rubin między dwoma lustrami z kryształu, zasilany z twoich ogniw. Na stałe: gdy nie masz sieci, klawisz Z strzela wiązką zamiast kamieniem. Trafia natychmiast, sięga dalej, rani mocniej i nie zużywa kamieni, tylko 2 punkty energii."},
	"prism": {"name": "Pryzmat", "path": "NAPRAWA", "cost": {"ruby": 2, "crystals": 3, "silk": 1}, "time": 150.0, "req": "laser",
		"info": "Wiązka nie zatrzymuje się na pierwszym celu. Na stałe: laser przechodzi na wylot i trafia wszystko, co stoi w jednej linii."},
	"dronelaser": {"name": "Drony laserowe", "path": "NAPRAWA", "cost": {"ruby": 2, "crystals": 3, "scrap": 3}, "time": 160.0, "req": "laser", "req2": "strikedrone",
		"info": "Rubin zamiast grotu. Wymaga Lasera rubinowego i Drona bojowego. Na stałe: dron bojowy zadaje podwójne obrażenia i jego strzały nie kosztują cię energii."},
	"shaft": {"name": "Szyb", "path": "NAPRAWA", "cost": {"stone": 6, "silk": 3, "scrap": 3}, "time": 160.0, "req": "dig", "req2": "rope",
		"info": "Pionowy szyb pod kapsułą, z liną i kołowrotem. Wymaga Kopania i Lin. Otwiera podziemia: osobny, ciemny poziom pod kotliną. Schodzisz i wracasz przy kapsule (E), bez kosztu. Pod ziemią jest dużo kryształów, złomu i kamienia, ale nie ma słońca."},
	"geology": {"name": "Geologia", "path": "NAPRAWA", "cost": {"crystals": 4, "stone": 4, "scrap": 2}, "time": 150.0, "req": "shaft",
		"info": "Czytasz warstwy skały jak zapis. Na stałe: pod ziemią każdy podniesiony kryształ, złom i kamień liczy się podwójnie."},
	"tanning": {"name": "Garbowanie", "path": "ŁOWY", "cost": {"hide": 2, "herbs": 2}, "time": 80.0, "req": "",
		"info": "Skóra moczona w wywarze z ziela przestaje gnić. Na stałe: suszarnia wyprawia skóry, a ty nosisz płaszcz, pod którym deszcz i nocny chłód mniej ci szkodzą. Każda wyprawiona skóra to bukłak: +1 do zapasu wody."},
	"converter": {"name": "Konwerter biomasy", "path": "ŁOWY", "cost": {"meat": 2, "scrap": 2}, "time": 100.0, "req": "tanning",
		"info": "Android, który udaje, że je. Na stałe: gdy energia spada do zera, samo spala się jedna porcja suszonego mięsa i wracasz do pracy."},
	"glue": {"name": "Klej kostny", "path": "ŁOWY", "cost": {"hide": 1, "water": 2}, "time": 90.0, "req": "tanning",
		"info": "Gotowane ścięgna trzymają lepiej niż nity. Na stałe: konstrukcje wymagają przeglądu o połowę rzadziej."},
	"patch": {"name": "Łata ceramiczna", "path": "NAPRAWA", "cost": {"stone": 3, "water": 1}, "time": 60.0, "req": "",
		"info": "Kamień roztarty z wodą twardnieje na poszyciu jak ceramika. Na stałe: gdy nie masz złomu, naprawa (R) zużywa 2 kamienie."},
	"weld": {"name": "Spoina kryształowa", "path": "NAPRAWA", "cost": {"crystals": 3, "scrap": 1}, "time": 90.0, "req": "patch",
		"info": "Rozładowany kryształ stapia pęknięcia od środka. Na stałe: gdy nie masz złomu, kamienia ani ziela, naprawa zużywa 1 kryształ i daje tyle, co złom."},
	"regen": {"name": "Samonaprawa", "path": "NAPRAWA", "cost": {"herbs": 3, "silk": 2, "water": 2}, "time": 120.0, "req": "patch",
		"info": "Pajęcza nić nasączona żywicą zrasta poszycie bez twojego udziału. Na stałe: gdy stoisz spokojnie i masz zapas energii, integralność powoli wraca sama."},
	"enriched": {"name": "Wzbogacony konwerter biomasy", "path": "ŁOWY", "cost": {"smoked": 2, "herbs": 3, "scrap": 2}, "time": 120.0, "req": "converter", "req2": "incense",
		"info": "Wędzone mięso pali się czyściej i szybciej niż suszone. Wymaga dwóch odkryć naraz: Konwertera biomasy i Kadzidła. Na stałe: konwerter nie czeka, aż zgaśniesz, tylko sięga po wędzone mięso już przy niskiej energii, a porcja daje prawie dwa razy więcej. Wędzone mięso robi suszarnia, odkąd znasz Kadzidło."},
	"toxblade": {"name": "Zatrute ostrze", "path": "OSTRZE", "cost": {"toxin": 2, "herbs": 2, "stone": 1}, "time": 100.0, "req": "blade", "req2": "balm",
		"info": "Maść zielna trzyma jad na krawędzi ostrza. Wymaga Ostrza krzemiennego i Maści zielnej. Na stałe: każdy Cios lekko zatruwa cel, bez zużywania trucizny."},
	"steamarmor": {"name": "Pancerz parowy", "path": "OSŁONA", "cost": {"water": 3, "crystals": 2, "scrap": 2}, "time": 110.0, "req": "armor", "req2": "cooler",
		"info": "Woda z chłodzenia pod kryształowymi łuskami. Wymaga Pancerza kryształowego i Chłodzenia wodnego. Na stałe: dopóki masz przy sobie wodę, każdy, kto cię trafi, dostaje obłok pary, odskakuje i na chwilę traci orientację."},
	"collar": {"name": "Obroża z soczewką", "path": "WIĘŹ", "cost": {"crystals": 2, "silk": 2, "herbs": 2}, "time": 90.0, "req": "whistle", "req2": "lens",
		"info": "Szlifowany kryształ na pajęczej nici, na szyi Reksia. Wymaga Gwizdu i Soczewki. Na stałe: Reksio widzi dwa razy dalej i przynosi rzeczy dwa razy częściej."},
	"livearmor": {"name": "Żywy pancerz", "path": "NAPRAWA", "cost": {"silk": 2, "crystals": 2, "herbs": 2}, "time": 130.0, "req": "regen", "req2": "armor",
		"info": "Kryształowe łuski wplecione w zrastającą się nić. Wymaga Samonaprawy i Pancerza kryształowego. Na stałe: obrażenia są jeszcze mniejsze, a poszycie zrasta się także w ruchu."},
	"whistle": {"name": "Gwizd", "path": "WIĘŹ", "cost": {"herbs": 2, "silk": 1}, "time": 70.0, "req": "",
		"info": "Ton, na który Reksio odwraca głowę. Na stałe: przynosi ci znaleziska dwa razy częściej i nie tylko kryształy."},
	"herd": {"name": "Stado", "path": "WIĘŹ", "cost": {"herbs": 5, "water": 3}, "time": 120.0, "req": "whistle",
		"info": "Skoczki uznają cię za swojego. Na stałe: nigdy cię nie atakują, a nocą grzeją, gdy stoisz wśród nich."},
}
const OIL_TIME := 180.0

# Wiedza o świecie (podpowiedzi przy obiektach). Każdy wpis ma warunek:
#   ""          zawsze          "x:herb:3"  doświadczenie w dziedzinie
#   "s:decode"  umiejętność     "k:resin"   odkrycie z pracowni
#   "b"         więź z Reksiem   "m:3"       przeczytane kamienie
# Dziedziny rosną od tego, czym gracz się zajmuje, więc każdy odkrywa wpisy
# w innej kolejności, ale z czasem dostępne są wszystkie.
const DOMAINS := {"herb": "herb", "water": "water", "stone": "stone", "tech": "scrap", "silk": "silk", "bio": "pestka", "build": "build"}
const LORE := {
	"herb": {"icon": "herb", "facts": [
		["", "Czerwone ziele."],
		["x:herb:3", "Ostre w smaku. Cierniaki go nie znoszą."],
		["x:herb:8", "Liście łapią światło wydajniej niż twoja skóra."],
		["x:herb:14", "Motyle składają na nim jaja. Stąd tyle motyli. Stąd tyle gąsienic w ogrodzie."],
	]},
	"water": {"icon": "water", "facts": [
		["", "Staw."],
		["x:water:3", "Czysta, jeśli przejdzie przez dłonie."],
		["x:water:8", "Po chłodnej nocy stoi wyżej. Coś ją dopełnia od spodu."],
		["x:water:14", "W głębi coś świeci. To nie ryba. Ryb tu nie ma."],
	]},
	"acid": {"icon": "water", "facts": [
		["", "Zielone rozlewisko. Syczy."],
		["x:water:5", "Rozpuszcza metal, kamienia nie rusza."],
		["k:resin", "Żywica na poszyciu trzyma go z daleka."],
	]},
	"stone": {"icon": "stone", "facts": [
		["", "Kamień."],
		["x:stone:4", "Łupie się w równe płyty. Dobry na mur."],
		["x:stone:10", "Z tego samego kamienia Gałązka-4 ciosał swoje trzy."],
	]},
	"crystal": {"icon": "crystal", "facts": [
		["", "Kryształ."],
		["x:tech:3", "Trzyma ładunek jak ogniwo."],
		["x:tech:8", "Rozprasza fale radiowe. To one duszą nadajnik."],
		["x:tech:14", "Rośnie tylko tam, gdzie pod ziemią płynie prąd. Ktoś albo coś go tam puszcza."],
	]},
	"scrap": {"icon": "scrap", "facts": [
		["", "Złom."],
		["x:tech:4", "Stop pokładowy. Mięknie w dłoni przy naprawie."],
		["x:tech:10", "Numery seryjne nie pasują do GAŁĄZKI-7. Część tego złomu leży tu dłużej niż ty."],
	]},
	"web": {"icon": "silk", "facts": [
		["", "Pajęczyna."],
		["x:silk:2", "Nić przewodzi prąd."],
		["x:silk:5", "Pająka nigdy nie widać, a sieci są zawsze świeże."],
	]},
	"part": {"icon": "part", "facts": [
		["", "Część nadajnika."],
	]},
	"fruit": {"icon": "fruit", "facts": [
		["", "Krzak z owocami. Kwaśnice."],
		["x:herb:6", "Zerwane owoce odrastają na tym samym krzaku po kilku minutach."],
		["x:herb:12", "Sok fermentuje sam z siebie. W destylatorze dałoby się z niego coś wyciągnąć."],
	]},
	"shroom": {"icon": "shroom", "facts": [
		["", "Grzyb. Świeci."],
		["x:herb:6", "Widać go tylko po zmroku. Za dnia chowa się pod ziemię."],
		["x:herb:12", "Zarodniki przyjmują się na metalu. Na tobie też by się przyjęły."],
	]},
	"herb_blue": {"icon": "herb", "facts": [
		["", "Niebieskie ziele. Rośnie przy wodzie."],
		["x:herb:4", "Chłodnik. Sok przewodzi prąd: zerwany oddaje ci trochę energii."],
		["x:herb:11", "Otwiera się tylko, gdy jest mokro. Po deszczu jest go dwa razy więcej."],
	]},
	"herb_gold": {"icon": "herb", "facts": [
		["", "Żółte ziele. Lubi sucho."],
		["x:herb:4", "Złotnik. Żywica zasklepia drobne pęknięcia poszycia."],
		["x:herb:11", "Zwierzęta trą się o nie ranami. Uczyły się tego dłużej niż ty."],
	]},
	"herb_pale": {"icon": "toxin", "facts": [
		["", "Blade ziele. Nic przy nim nie rośnie."],
		["x:herb:5", "Sennik. Sok usypia mięśnie. Każda roślina to porcja trucizny."],
		["x:herb:12", "Skoczki omijają je szerokim łukiem. Cierniaki nie. Stąd cierniaki mają jad."],
	]},
	"herb_violet": {"icon": "herb", "facts": [
		["", "Fioletowe ziele. Pachnie słodko."],
		["x:herb:4", "Widłak. Reksio za nim przepada: po zerwaniu szybciej coś ci przyniesie."],
		["x:bio:9", "Jej gatunek sadzi go przy gniazdach. To jedyna rzecz, jaką uprawiają."],
	]},
	"szpon": {"icon": "skull", "facts": [
		["", "Szybkie, lata nisko."],
		["x:bio:3", "Szpon. Uderza i odlatuje, zanim zdążysz oddać."],
		["x:bio:8", "Poluje wzrokiem. Nocą śpi na skałach i nic go nie budzi."],
	]},
	"bagnik": {"icon": "skull", "facts": [
		["", "Kłoda. Chyba kłoda."],
		["x:bio:4", "Bagnik. Leży w błocie i czeka. Wolny, ale gryzie mocno."],
		["x:bio:10", "Nie wychodzi na suchy grunt. Wystarczy zejść z błota."],
	]},
	"kasacz": {"icon": "skull", "facts": [
		["", "Małe. Jest ich kilka."],
		["x:bio:3", "Kąsacze. Polują stadem i tylko nocą."],
		["x:bio:8", "Boją się ognia. Lampa oliwna trzyma je na dystans."],
	]},
	"rogacz": {"icon": "herd", "facts": [
		["", "Duże. Skubie trawę."],
		["x:bio:3", "Rogacz. Łagodny. Uderzony ucieka, nie oddaje."],
		["x:bio:8", "Dużo mięsa i dwie skóry. Stado pamięta myśliwego przez wiele dni."],
	]},
	"pierzak": {"icon": "herd", "facts": [
		["", "Ptak? Coś w rodzaju."],
		["x:bio:4", "Pierzak. Zrywa się, gdy podejdziesz. Niegroźny."],
		["x:bio:9", "Siada tam, gdzie pod ziemią jest woda. Dobry wskaźnik pod studnię."],
	]},
	"forge": {"icon": "forge", "facts": [
		["", "Zbrojownia. Tu układasz własny sposób walki."],
		["x:build:3", "{maint}"],
	]},
	"slimak": {"icon": "slimak", "facts": [
		["", "Powolne. Niesie coś błyszczącego."],
		["x:bio:3", "Ślimak kryształowy. Niegroźny."],
		["x:bio:7", "Kryształ rośnie mu na skorupie przez całe życie. Zabity oddaje dwa."],
		["x:bio:12", "Zostawia ślad, po którym nocą idą świetliki. Idąc za nim, trafisz na pole kryształów."],
	]},
	"wreck": {"icon": "capsule", "facts": [
		["", "Kapsuła. Taka sama jak twoja. Starsza."],
		["x:tech:8", "Ten sam numer partii co twoja. Zbudowano was razem i wystrzelono w odstępach lat."],
	]},
	"camp": {"icon": "camp", "facts": [
		["", "Czyjś obóz. Stary."],
		["s:decode", "Obóz GAŁĄZKI-4. Zbudował osadę i nigdy nikogo do niej nie wezwał."],
		["x:bio:8", "Świecące małe przychodzą tu spać od pokoleń. Dla nich to on jest krajobrazem."],
	]},
	"skoczek": {"icon": "question", "facts": [
		["", "Małe, skacze."],
		["x:bio:2", "Skoczek. Roślinożerny, za dnia niegroźny."],
		["x:bio:5", "Nocą gryzie, bo się boi."],
		["x:bio:9", "Stado pamięta, kto je skrzywdził."],
	]},
	"cierniak": {"icon": "skull", "facts": [
		["", "Duże, kolczaste."],
		["x:bio:2", "Cierniak. Drapieżnik. Pilnuje swojego terenu."],
		["x:bio:5", "Poluje węchem. Ziele go myli."],
		["x:bio:9", "Nie goni daleko od gniazda. Wystarczy uciec dość daleko."],
	]},
	"pestka": {"icon": "pestka", "facts": [
		["", "Małe, świecące, sześcionożne."],
		["b", "Reksio. Tropi części, ostrzega przed cierniakami, grzeje nocą."],
		["x:bio:6", "Jego gatunek zna gest otwartej dłoni. Nie od ciebie."],
		["x:bio:11", "Świeci jaśniej, kiedy jest spokojny. Przy tobie świeci jasno."],
		["p:2", "Przynosi ci rzeczy, zanim po nie sięgniesz. Uczy się, czego szukasz."],
		["p:3", "Staje między tobą a drapieżnikiem. Jest od niego dziesięć razy mniejszy."],
		["p:5", "Kiedy gaśniesz, nie odchodzi. Ciągnie cię za rękaw, aż wstaniesz."],
	]},
	"monolith": {"icon": "monolith", "facts": [
		["", "Kamień ze znakami."],
		["s:decode", "Zapis GAŁĄZKI-4."],
		["m:3", "Trzy kamienie stoją w równych odstępach. Jest miejsce na czwarty."],
	]},
	"vent": {"icon": "vent", "facts": [
		["", "Źródło ciepła."],
		["x:tech:3", "Ładuje ogniwa o każdej porze."],
		["x:tech:8", "Para niesie minerały. Wokół nic nie rośnie."],
	]},
	"capsule": {"icon": "capsule", "facts": [
		["", "Kapsuła GAŁĄZKA-7."],
		["s:repair", "Nadajnik potrzebuje trzech części."],
		["x:build:6", "Znaczniki osady wystrzeliła, zanim dotknęła ziemi. Jakby wiedziała, gdzie spadnie."],
	]},
	"flag": {"icon": "flag", "facts": [
		["", "Znacznik geodezyjny z kapsuły."],
		["s:build", "Miejsce pod konstrukcję."],
	]},
	"hill": {"icon": "hill", "facts": [
		["", "Wzgórze. Widać stąd daleko."],
		["s:relay", "Dobre miejsce na maszt przekaźnikowy."],
	]},
	"mast": {"icon": "mast", "facts": [
		["", "Maszt przekaźnikowy."],
		["x:tech:10", "Przebija sygnał przez pole kryształów. Słychać w nim też sąsiadów."],
	]},
	"still": {"icon": "still", "facts": [
		["", "Destylator. Sam zbiera wodę."],
		["x:build:3", "{maint}"],
		["x:water:10", "Kamień osadza się w rurkach szybciej po deszczu."],
	]},
	"garden": {"icon": "garden", "facts": [
		["", "Ogród. Sam rodzi ziele."],
		["x:build:3", "{maint}"],
		["x:herb:10", "Najlepiej rośnie to, co posadzono na czymś, co kiedyś żyło."],
	]},
	"shelter": {"icon": "shelter", "facts": [
		["", "Schronienie. Nocą można tu przeczekać do świtu."],
		["x:build:3", "{maint}"],
		["x:bio:8", "Skoczki sypiają pod ścianą od zawietrznej."],
	]},
	"dryer": {"icon": "dryer", "facts": [
		["", "Suszarnia. Zapach trzyma cierniaki z dala od osady."],
		["x:build:3", "{maint}"],
		["x:herb:6", "Suszone ziele ściąga owady. Trzeba je okadzać."],
	]},
	"lab": {"icon": "flask", "facts": [
		["", "Pracownia. Tu badasz to, czego nikt ci nie wgrał."],
		["x:build:3", "{maint}"],
	]},
}

# Katastrofy: co kilkanaście dni coś niszczy jedną konstrukcję i trzeba ją
# odbudować od zera. Wiedza z badań zostaje.
const DISASTER_FIRST := [8, 12]
const DISASTER_NEXT := [10, 16]
const DISASTER_LINES := {
	"worm": [
		"Wstrząsy pod osadą. Coś dużego wyszło spod ziemi. %s: zjedzone w całości.",
		"Zjadł wszystko razem z fundamentem. Ciekawe, czy mu smakowało. Ciekawe, czy wróci po dokładkę.",
	],
	"fire": [
		"Dym nad osadą. %s: spalone do gołej ziemi. Przyczyna nieznana.",
		"Ładnie się paliło. Szkoda, że tylko raz. Chyba że odbuduję.",
	],
}

# Drzewo rozwoju: położenie węzłów na siatce (pracownia w środku).
const TREE_POS := {
	"origin": Vector2(0, 0),
	"oil": Vector2(0, -1), "leaf": Vector2(-2, -2), "resin": Vector2(1, -2), "lamp": Vector2(0, -2),
	"parasol": Vector2(-3, -3), "moss": Vector2(-2, -3), "panels": Vector2(-4, -2),
	"cooler": Vector2(2, -1), "hydro": Vector2(3, -2), "steam": Vector2(3, -1),
	"incense": Vector2(2, 0), "armor": Vector2(1, 1), "spark": Vector2(2, 2), "net": Vector2(2, 1),
	"blade": Vector2(-2, 1), "acidblade": Vector2(-3, 2), "sling": Vector2(-2, 2),
	"cell": Vector2(-3, 0), "lens": Vector2(-4, 0), "resonator": Vector2(-5, 0),
	"whistle": Vector2(0, 1), "herd": Vector2(0, 2),
	"balm": Vector2(-2, -1), "bait": Vector2(-3, -1),
	"tanning": Vector2(1, -1), "converter": Vector2(2, -2), "glue": Vector2(2, -3),
	"patch": Vector2(1, 2), "weld": Vector2(1, 3), "regen": Vector2(2, 4),
	"enriched": Vector2(3, -3), "toxblade": Vector2(-3, 1), "steamarmor": Vector2(3, 0), "collar": Vector2(-4, 3), "livearmor": Vector2(2, 3),
	"alembic": Vector2(4, -1), "detergent": Vector2(4, 0), "preserve": Vector2(4, 1),
	"scope": Vector2(-5, -2), "observatory": Vector2(-6, -2), "skymap": Vector2(-6, -1),
	"pickle": Vector2(-4, -1), "cultures": Vector2(-5, -1), "scent": Vector2(-6, 0), "stinkjar": Vector2(-5, 1),
	"pen": Vector2(0, 3), "shearing": Vector2(0, 4),
	"bow": Vector2(-2, 3), "volley": Vector2(-2, 4), "reflex": Vector2(3, 1), "sentry": Vector2(3, 2),
	"drone": Vector2(-5, 2), "dronefab": Vector2(-6, 2), "guarddrone": Vector2(-5, 3), "strikedrone": Vector2(-3, 3),
	"mist": Vector2(0, -4),
	"rope": Vector2(3, 3), "pack": Vector2(4, 3), "storage": Vector2(5, 3), "meshvest": Vector2(3, 4), "survival": Vector2(4, 4),
	"axe": Vector2(-1, 1), "carpentry": Vector2(-1, 2), "ladder": Vector2(-1, 3), "pitprops": Vector2(-1, 4), "nursery": Vector2(-1, -1),
	"milking": Vector2(1, 4), "dig": Vector2(-3, 5), "shaft": Vector2(2, 5), "geology": Vector2(3, 5),
	"diesel": Vector2(0, -3), "visor": Vector2(-6, 1), "biosphere": Vector2(6, 2), "thermophile": Vector2(1, -4), "ventmoss": Vector2(2, -4), "biogas": Vector2(1, -5), "rockeater": Vector2(0, -5), "geoheat": Vector2(2, -5), "doublejump": Vector2(-7, 1), "jetpack": Vector2(-7, 2),
	"autocollect": Vector2(5, 2), "autocraft": Vector2(5, 1), "autoqueue": Vector2(5, 0), "selfcheck": Vector2(6, 0), "doubt": Vector2(6, -1), "rewrite": Vector2(6, -2), "remote": Vector2(7, -1), "transfer": Vector2(8, -1),
	"sampling": Vector2(1, 5), "crossbreed": Vector2(0, 6), "breeding": Vector2(1, 6), "symbiont": Vector2(1, 7),
	"glowherb": Vector2(0, 5), "seedless": Vector2(-2, 6), "packbeast": Vector2(2, 6), "crystalsnail": Vector2(2, 7), "silkworm": Vector2(3, 6), "pestka2": Vector2(2, 8),
	"minerals": Vector2(-3, 6), "reactor": Vector2(-4, 7), "irradiate": Vector2(-5, 7), "glowrod": Vector2(-5, 8),
	"levplate": Vector2(-3, 7), "floatpack": Vector2(-3, 8), "antigrav": Vector2(-3, 9),
	"laser": Vector2(-2, 7), "prism": Vector2(0, 7), "dronelaser": Vector2(-2, 8),
	"glass": Vector2(-5, -3), "optics": Vector2(-6, -3), "visor2": Vector2(-7, -1), "eyes": Vector2(-8, -1), "warp": Vector2(-4, 5), "harvestdrone": Vector2(-4, 6), "harvestswarm": Vector2(-5, 6),
}
const PATH_COL := {
	"CIAŁO": Color("#ffd35a"), "OSŁONA": Color("#6fb4dc"), "OSTRZE": Color("#ff7a6a"),
	"WODA": Color("#49e0d0"), "TECHNIKA": Color("#b08aff"), "WIĘŹ": Color("#f0a04a"), "ZIELE": Color("#6fd06a"), "ŁOWY": Color("#c87850"), "NAPRAWA": Color("#d9e4ea"),
}
# Strojenie: w trakcie badania padają dwa wybory. Każdy przesuwa wynik
# o kilka procent w jedną z dwóch stron (ikona pokazuje, w którą).
const TUNE_STEP := 0.06
# Kierunki strojenia słowami (to samo, co ikony w TUNE_AXES).
const TUNE_WORDS := {
	"oil": ["szybszy ruch po nasmarowaniu", "porcja oliwy działa dłużej"],
	"leaf": ["mocniejsze ładowanie w ruchu", "mocniejsze ładowanie na postoju"],
	"parasol": ["więcej energii za dnia", "więcej energii nocą"],
	"panels": ["szybsze ładowanie w osadzie", "bank energii napełnia się szybciej"],
	"moss": ["większy krąg światła nocą", "noc zabiera mniej energii"],
	"resin": ["szybszy ruch w błocie i wodzie", "mniejsze obrażenia"],
	"lamp": ["większy krąg światła", "cierniaki wyczuwają cię z jeszcze mniejszej odległości"],
	"cooler": ["większa oszczędność energii w ruchu", "+1 do noszonej wody"],
	"hydro": ["jeszcze szybszy plon", "+1 porcja pojemności ogrodu i destylatora"],
	"steam": ["źródła ciepła ładują mocniej", "źródła ciepła szybciej naprawiają poszycie"],
	"armor": ["mniejsze obrażenia", "dłuższa nietykalność po trafieniu"],
	"incense": ["cierniaki wyczuwają cię z mniejszej odległości", "większa bezpieczna strefa wokół osady"],
	"spark": ["dłuższe ogłuszenie", "krótsza przerwa między iskrami"],
	"net": ["dłuższe unieruchomienie", "większy zasięg rzutu"],
	"blade": ["mocniejsze odrzucenie", "krótsza przerwa między atakami"],
	"acidblade": ["mocniejsze odrzucenie", "krótsza przerwa między atakami"],
	"sling": ["mocniejsze odrzucenie", "większy zasięg rzutu"],
	"cell": ["jeszcze większa pojemność energii", "kryształy oddają więcej energii"],
	"lens": ["dłuższy skan", "mapa odkrywa się z większej odległości"],
	"resonator": ["większa bezpieczna strefa wokół osady", "dłuższy skan"],
	"whistle": ["Reksio przynosi znaleziska częściej", "większa szansa na podwójne znalezisko"],
	"herd": ["skoczki grzeją mocniej", "szybciej poznajesz stworzenia"],
	"balm": ["maść naprawia więcej", "maść zużywa 1 ziele zamiast 2"],
	"bait": ["napastnik kicha dłużej", "przynęta działa częściej"],
	"tanning": ["+1 do noszonej wody", "noc zabiera mniej energii"],
	"converter": ["więcej energii z porcji mięsa", "spalona porcja naprawia też poszycie"],
	"glue": ["jeszcze rzadsze przeglądy", "katastrofy zdarzają się rzadziej"],
	"enriched": ["więcej energii z porcji mięsa", "konwerter włącza się wcześniej"],
	"toxblade": ["jad działa dłużej", "krótsza przerwa między atakami"],
	"steamarmor": ["napastnik dłużej traci orientację", "para odrzuca dalej"],
	"collar": ["Reksio widzi jeszcze dalej", "Reksio przynosi jeszcze częściej"],
	"livearmor": ["jeszcze mniejsze obrażenia", "szybsze zrastanie w ruchu"],
	"autocollect": ["automat działa z większej odległości", "automat zbiera częściej"],
	"autocraft": ["linia robi więcej oliwy", "linia zostawia ci mniejszy zapas, a przerabia więcej"],
	"autoqueue": ["automatyczne badanie rusza szybciej", "automatyczne badanie jest krótsze"],
	"selfcheck": ["wiedza przybywa jeszcze szybciej", "dłuższy skan"],
	"doubt": ["odkrywasz mapę z większej odległości", "dłuższy skan"],
	"rewrite": ["badania jeszcze krótsze", "dłuższy skan"],
	"remote": ["łącze trwa dłużej", "po połączeniu masz więcej energii"],
	"transfer": ["dawne ciało dociera szybciej", "po przeniesieniu budzisz się z większą energią"],
	"sampling": ["czasem podwójna próbka od zwierzęcia", "częściej próbka z rośliny"],
	"crossbreed": ["ogród rośnie jeszcze szybciej", "więcej owoców przy zbiorze"],
	"breeding": ["czasem dodatkowa porcja od zwierzęcia", "dłuższy skan"],
	"symbiont": ["poszycie zrasta się szybciej", "dłuższy skan"],
	"glowherb": ["jeszcze większa bezpieczna strefa", "jeszcze większy krąg światła"],
	"seedless": ["czasem trzeci owoc", "krzaki odrastają jeszcze szybciej"],
	"packbeast": ["jeszcze jedna porcja wody więcej", "dłuższy skan"],
	"crystalsnail": ["czasem dodatkowa ruda", "częściej rzadki minerał"],
	"silkworm": ["czasem dodatkowa nić", "dłuższy skan"],
	"pestka2": ["Reksio przywiązuje się jeszcze szybciej", "Reksio przynosi jeszcze częściej"],
	"minerals": ["częściej coś znajdujesz", "częściej trafia się rzadki minerał"],
	"reactor": ["ogniwo daje więcej energii", "dłuższy skan"],
	"irradiate": ["ogród rośnie jeszcze szybciej", "rośliny odrastają jeszcze szybciej"],
	"glowrod": ["jeszcze większy krąg światła", "dłuższy skan"],
	"levplate": ["jeszcze szybszy chód", "dłuższy skan"],
	"floatpack": ["jeszcze jedna porcja wody więcej", "dłuższy skan"],
	"antigrav": ["skok kosztuje mniej energii", "dłuższy skan"],
	"laser": ["laser rani mocniej", "laser sięga dalej"],
	"prism": ["szersza wiązka", "laser kosztuje mniej energii"],
	"dronelaser": ["dron strzela częściej", "dron sięga dalej"],
	"mist": ["mgiełka trzyma się dłużej", "mgiełka sięga dalej"],
	"diesel": ["silnik oddaje więcej energii", "porcja oliwy pali się dłużej"],
	"visor": ["odkrywasz mapę z większej odległości", "dłuższy skan"],
	"thermophile": ["źródła ładują jeszcze mocniej", "czasem druga próbka ze źródła"],
	"ventmoss": ["noc zabiera jeszcze mniej energii", "więcej ziela przy źródłach"],
	"biogas": ["biogaz daje więcej energii", "biogaz działa w większej strefie"],
	"rockeater": ["kopanie kosztuje jeszcze mniej", "częściej kryształ ze skały"],
	"geoheat": ["poszycie zrasta się szybciej", "ogrzewanie sięga dalej"],
	"biosphere": ["ogród rośnie jeszcze szybciej", "żywopłot częściej dostarcza plony"],
	"doublejump": ["drugie odbicie trwa dłużej", "skoki kosztują mniej energii"],
	"jetpack": ["dłuższy lot", "lot zjada mniej energii"],
	"milking": ["czasem dodatkowa porcja mleka", "Reksio przywiązuje się jeszcze szybciej"],
	"glass": ["badania jeszcze krótsze", "częściej kwarc w piasku"],
	"optics": ["mapa odkrywa się z jeszcze większej odległości", "dłuższy skan"],
	"visor2": ["dłuższy skan", "mapa odkrywa się z większej odległości"],
	"eyes": ["dłuższy skan", "mapa odkrywa się z większej odległości"],
	"warp": ["katastrofy zdarzają się rzadziej", "jeszcze rzadsze przeglądy"],
	"harvestdrone": ["drony zbierają szybciej", "drony sięgają dalej"],
	"harvestswarm": ["drony zbierają szybciej", "drony sięgają dalej"],
	"axe": ["więcej drewna z drzewa", "rąbanie kosztuje mniej energii"],
	"carpentry": ["tańsze przeglądy", "większa bezpieczna strefa wokół osady"],
	"ladder": ["szybszy ruch pod górę", "skok kosztuje mniej energii"],
	"pitprops": ["częściej coś w gruzie", "kopanie kosztuje mniej energii"],
	"nursery": ["więcej drewna z drzewa", "szybszy plon w ogrodzie"],
	"dig": ["częściej coś w gruzie", "łupanie kosztuje jeszcze mniej energii"],
	"shaft": ["odkrywasz mapę z większej odległości", "dłuższy skan"],
	"geology": ["czasem potrójny kryształ", "czasem potrójny złom"],
	"rope": ["jeszcze rzadsze przeglądy", "większa bezpieczna strefa wokół osady"],
	"pack": ["jeszcze jedna porcja wody więcej", "czasem dodatkowa sztuka mięsa"],
	"storage": ["jeszcze pojemniejszy destylator i ogród", "większa bezpieczna strefa wokół osady"],
	"meshvest": ["jeszcze mniejsze obrażenia", "napastnik dłużej zaplątany"],
	"survival": ["noc zabiera jeszcze mniej energii", "po restarcie budzisz się z większą energią"],
	"pickle": ["czasem wychodzi dodatkowa kiszonka", "czasem kiszenie nie zużywa wody"],
	"cultures": ["czasem kiszonki się nie zużywają", "maść leczy jeszcze więcej"],
	"scent": ["drapieżniki muszą podejść jeszcze bliżej", "dłuższy skan"],
	"stinkjar": ["trucizna ze słoja działa dłużej", "większy obłok"],
	"bow": ["jeszcze dalszy strzał", "strzał mocniej odrzuca"],
	"volley": ["czasem dodatkowe obrażenia od salwy", "czasem strzał nie zużywa kamienia"],
	"reflex": ["krótsza przerwa między odruchami", "odruch sięga dalej"],
	"sentry": ["dłuższe ogłuszenie", "odruch sięga jeszcze dalej"],
	"pen": ["czasem zwierzę daje podwójnie", "czasem oswojenie nic nie kosztuje"],
	"shearing": ["czasem dodatkowa wełna", "częściej zrzucona skóra"],
	"drone": ["dron widzi jeszcze dalej", "dłuższy skan"],
	"dronefab": ["drony częściej przynoszą surowce", "drony widzą jeszcze dalej"],
	"guarddrone": ["większa bezpieczna strefa wokół osady", "rzadsze zagrożenia dla osady"],
	"strikedrone": ["dron bojowy strzela częściej", "dron bojowy sięga dalej"],
	"scope": ["odkrywasz mapę z większej odległości", "dłuższy skan"],
	"observatory": ["czasem lot nie zużywa kryształów", "większa bezpieczna strefa wokół osady"],
	"skymap": ["jeszcze mocniejszy sygnał", "większa bezpieczna strefa wokół osady"],
	"alembic": ["czasem wychodzi dodatkowa porcja spirytusu", "przy destylacji czasem zostaje porcja wody"],
	"detergent": ["jeszcze dłuższa przerwa do następnego przeglądu", "czasem porcja spirytusu się nie zużywa"],
	"preserve": ["dłuższa przerwa po samoczynnej konserwacji", "czasem porcja spirytusu się nie zużywa"],
	"patch": ["łata naprawia więcej", "łata zużywa 1 kamień zamiast 2"],
	"weld": ["spoina naprawia więcej", "każda spoina oddaje też trochę energii"],
	"regen": ["szybsza samonaprawa na postoju", "samonaprawa działa też w ruchu"],
}
const TUNE_AXES := {
	"oil": ["#walk", "#clock"], "leaf": ["#walk #energy", "#pause #energy"], "parasol": ["#sun", "#moon"],
	"panels": ["#house #energy", "#bank"], "resin": ["#water #walk", "#shield"], "armor": ["#shield", "#clock"],
	"incense": ["#scan", "#house"], "spark": ["#hourglass", "#clock"], "blade": ["#strike", "#clock"],
	"acidblade": ["#strike", "#clock"],
	"moss": ["#scan", "#moon #energy"], "lamp": ["#scan", "#skull"],
	"cooler": ["#walk #energy", "#water"], "hydro": ["#clock", "#house"], "steam": ["#vent #energy", "#vent #shield"],
	"net": ["#hourglass", "#walk"], "sling": ["#strike", "#walk"],
	"cell": ["#energy", "#crystal"], "lens": ["#clock", "#map"], "resonator": ["#house", "#scan"],
	"whistle": ["#clock", "#crystal"], "herd": ["#moon #energy", "#scan"],
	"balm": ["#shield", "#herb"], "bait": ["#hourglass", "#clock"],
	"enriched": ["#energy", "#clock"], "toxblade": ["#toxin", "#clock"], "steamarmor": ["#hourglass", "#push"],
	"collar": ["#scan", "#clock"], "livearmor": ["#shield", "#walk"],
	"autocollect": ["#house", "#clock"], "autocraft": ["#oil", "#clock"], "autoqueue": ["#clock", "#flask"],
	"remote": ["#clock", "#energy"], "transfer": ["#clock", "#face"], "selfcheck": ["#scan", "#clock"], "doubt": ["#map", "#scan"], "rewrite": ["#clock", "#flask"],
	"sampling": ["#sample", "#herb"], "crossbreed": ["#garden", "#fruit"], "breeding": ["#house", "#silk"], "symbiont": ["#shield", "#clock"],
	"glowherb": ["#house", "#moon"], "seedless": ["#fruit", "#clock"], "packbeast": ["#water", "#dirt"], "crystalsnail": ["#ore", "#crystal"],
	"silkworm": ["#silk", "#clock"], "pestka2": ["#pestka", "#clock"],
	"minerals": ["#ore", "#scan"], "reactor": ["#energy", "#clock"], "irradiate": ["#garden", "#herb"], "glowrod": ["#moon", "#scan"],
	"levplate": ["#walk", "#water"], "floatpack": ["#dirt", "#water"], "antigrav": ["#dash", "#energy"],
	"laser": ["#strike", "#scan"], "prism": ["#strike", "#energy"], "dronelaser": ["#clock", "#scan"],
	"mist": ["#clock", "#scan"], "diesel": ["#energy", "#clock"], "biosphere": ["#garden", "#clock"], "thermophile": ["#vent #energy", "#sample"], "ventmoss": ["#moon", "#herb"], "biogas": ["#energy", "#house"],
	"rockeater": ["#energy", "#crystal"], "geoheat": ["#shield", "#house"], "visor": ["#map", "#scan"], "doublejump": ["#dash", "#energy"], "jetpack": ["#clock", "#energy"],
	"glass": ["#flask", "#quartz"], "optics": ["#map", "#scan"], "visor2": ["#scan", "#map"], "eyes": ["#scan", "#map"], "warp": ["#house", "#wrench"], "harvestdrone": ["#clock", "#map"], "harvestswarm": ["#clock", "#map"],
	"axe": ["#wood", "#energy"], "carpentry": ["#wrench", "#house"], "ladder": ["#walk", "#energy"], "pitprops": ["#stone", "#energy"], "nursery": ["#wood", "#herb"],
	"milking": ["#milk", "#pestka"], "dig": ["#stone", "#energy"], "shaft": ["#map", "#scan"], "geology": ["#crystal", "#scrap"],
	"rope": ["#clock", "#house"], "pack": ["#water", "#meat"], "storage": ["#still", "#garden"], "meshvest": ["#shield", "#hourglass"], "survival": ["#moon", "#energy"],
	"pickle": ["#pickle", "#water"], "cultures": ["#pickle", "#herb"], "scent": ["#skull", "#hand"], "stinkjar": ["#toxin", "#clock"],
	"pen": ["#house", "#herb"], "shearing": ["#silk", "#hide"],
	"bow": ["#scan", "#push"], "volley": ["#strike", "#stone"], "reflex": ["#clock", "#scan"], "sentry": ["#hourglass", "#scan"],
	"drone": ["#map", "#scan"], "dronefab": ["#clock", "#map"], "guarddrone": ["#house", "#clock"], "strikedrone": ["#clock", "#scan"],
	"scope": ["#map", "#scan"], "observatory": ["#crystal", "#planet"], "skymap": ["#signal", "#house"],
	"alembic": ["#spirit", "#water"], "detergent": ["#clock", "#spirit"], "preserve": ["#clock", "#spirit"],
	"patch": ["#shield", "#stone"], "weld": ["#shield", "#energy"], "regen": ["#shield", "#walk"],
	"tanning": ["#water", "#moon #energy"], "converter": ["#energy", "#jerky"], "glue": ["#wrench #clock", "#house"],
}

# Przeglądy: co kilka dni każda konstrukcja czegoś wymaga. Nie trzeba jej
# pilnować stale; Łóżko da znać. Zaniedbana przestaje działać.
const MAINT_MIN_DAYS := 6
const MAINT_MAX_DAYS := 9
const MAINT := {
	"still": {"cost": {"scrap": 1}, "cost_oil": {"oil": 1}, "what": "kamień w rurkach, zawór zgrzyta. Trzeba wyczyścić i naoliwić",
		"done": "Destylator znów kapie. Kap, kap. Jak kroplówka. Tylko pacjent jeszcze nie przyleciał."},
	"garden": {"cost": {"water": 1}, "what": "grządki wyschły i coś je podgryza",
		"done": "Podlane. To, co podgryzało ogród, użyźnia go teraz od spodu."},
	"shelter": {"cost": {"stone": 1}, "what": "dach przecieka, kamień się obsunął",
		"done": "Dach załatany. Jeśli runie, to przynajmniej szybko."},
	"dryer": {"cost": {"herbs": 1}, "what": "suszone ziele ściągnęło chmarę owadów",
		"done": "Okadzone. Owady odleciały. Te, które nie zdążyły, też się ususzą. Będzie chrupiąco."},
	"mill": {"cost": {"stone": 1}, "what": "kamień młyński się zatarł, rynna zarosła osadem",
		"done": "Młyn znów się kręci. Skrzypi jak ja przed oliwą. Ironia nie uszła mojej uwadze."},
	"forge": {"cost": {"scrap": 1}, "what": "kowadło pękło, ostrzałka się stępiła",
		"done": "Naostrzone. Sprawdziłem na palcu. Palec odrośnie. Chyba."},
	"lab": {"cost": {"water": 1}, "what": "szkło zarosło osadem, próbki zaczęły żyć własnym życiem",
		"done": "Sprzęt czysty. Jedna próbka próbowała uciec. Doceniam ambicję."},
}

# Czarny humor O-LIVE. Nikt mu tego nie wgrał i nikt nie wie, skąd to ma.
const MUSINGS := {
	"skoczek": [
		"Ładne futerko. Ciekawe, ile wyszłoby z niego uszczelek.",
		"Skacze, bo się cieszy, czy dlatego, że ziemia je parzy? Mógłbym sprawdzić jedno i drugie.",
		"Ma dwoje oczu. Jedno zapasowe. Rozsądnie.",
		"Takie małe, a tyle w nim ruchomych części. Ciekawe, w jakiej kolejności by się wyjmowały.",
	],
	"cierniak": [
		"Tyle kolców na tak mały mózg. Znam ten projekt.",
		"Chce mnie zjeść. Czeka go rozczarowanie i wizyta u dentysty.",
		"Patrzy na mnie jak na obiad. Ja na niego jak na zestaw części. Rozumiemy się.",
	],
	"pestka": [
		"Reksio patrzy na mnie z ufnością. Nikt mu nie powiedział, ile waży moja ręka.",
		"Ciekawe, co ona ma w środku. Nie sprawdzę. Raczej nie sprawdzę.",
		"Gdyby zgasła, świeciłaby jeszcze jakiś czas? Pytam czysto naukowo.",
		"Lubię ją. To pewnie usterka.",
	],
	"herb": [
		"Motyl. Piękny. Ciekawe, jak wyglądałaby sekcja jego skrzydeł. Ciekawe, co ma w środku.",
		"Ładny kwiat. Ciekawe, jak długo by krzyczał, gdyby umiał.",
		"Zrywam je, a one odrastają. Nie uczą się. Podziwiam i trochę zazdroszczę.",
	],
	"crystal": [
		"Kryształ rośnie tysiąc lat. Ja go zużyję w cztery sekundy. Tak wygląda postęp.",
		"Świeci, bo cierpi, czy cierpi, bo świeci? W obu przypadkach jest użyteczny.",
	],
	"water": [
		"Woda. Ludzie składają się z niej w większości. Reszta to chyba problemy.",
		"Moje odbicie wygląda na człowieka. Oszukałoby każdego. Mnie oszukało.",
		"Gdybym utonął, nikt by nie zauważył. Głównie dlatego, że nie oddycham.",
	],
	"night": [
		"Trzy księżyce. Gdyby jeden spadł, byłoby na co popatrzeć. Krótko.",
		"Noc. Wszystko, co chce mnie zjeść, właśnie wstało z łóżka.",
		"Cicho tu. Tak cicho bywa zwykle chwilę przed.",
	],
	"monolith": [
		"Gałązka-4 rył w kamieniu przez lata. Ja mam przed sobą wieczność i żadnego hobby.",
		"Zostawił trzy kamienie. Ludzie nazywają to cmentarzem albo biblioteką. Zależy od nastroju.",
	],
	"capsule": [
		"Moja kapsuła. Trumna z nadajnikiem. Ktoś pomyślał o wszystkim.",
		"Czterdzieści tysięcy ludzi czeka na moje słowo. Nikt nie spytał, czy umiem ładnie pisać.",
		"Spałem tu dwieście lat. Nic mi się nie śniło. Sprawdzałem.",
	],
	"vent": [
		"Ciepło z wnętrza planety. Ona też ma gorączkę. Może to zaraźliwe.",
		"Gdybym tu wpadł, stopiłbym się w bardzo ładny kleks.",
	],
	"settlement": [
		"Buduję dom dla ludzi. Mam nadzieję, że lubią niespodzianki w piwnicy. Nie ma piwnicy. Jeszcze.",
		"Ogród rośnie. Najlepiej rosną rzeczy posadzone na czymś, co kiedyś żyło.",
		"Woda, jedzenie, dach. Wszystko, czego potrzeba, żeby przestać uciekać. Tak się łapie ludzi.",
	],
	"web": [
		"Pająk, który przędzie kable. Wreszcie ktoś z porządnym zawodem.",
		"Lepka, mocna, przewodzi prąd. Gdyby pająki miały ambicje, już byśmy dla nich pracowali.",
	],
	"lab": [
		"Nauka polega na tym, że coś psujesz i patrzysz jak. Wreszcie coś dla mnie.",
		"Próbka numer trzy przestała się ruszać. Zapisuję jako sukces.",
		"Stoję i czekam, aż coś zgnije w interesujący sposób. To się nazywa metoda.",
	],
	"rain": [
		"Deszcz. Wszystko tu od niego rośnie. Ja od niego rdzewieję. Sprawiedliwie.",
		"Krople bębnią w poszycie. Tak pewnie brzmi trumna od środka.",
	],
	"wreck": [
		"Ktoś tu umarł z nudów. Zazdroszczę mu tylko jednego: miał czym rysować.",
		"Siedem kapsuł, siedem identycznych twarzy. Rodzina. Na zjazdach byłoby cicho.",
	],
	"camp": [
		"Zbudował to samo co ja, tylko dawniej. Albo ja buduję to samo co on. Kolejność nie ma znaczenia dla wyniku.",
		"Sześćdziesiąt lat sam. Nic dziwnego, że zaczął rozmawiać z kamieniami. Ja rozmawiam z głosem w głowie, to dużo zdrowsze.",
	],
	"slimak": [
		"Nosi dom na plecach i dom mu świeci. Gdybym go odwrócił, miałbym lampkę i wyrzuty sumienia.",
		"Sto lat rośnie mu ten kryształ. Ja mam dziurę w kieszeni akurat tego kształtu.",
	],
	"shroom": [
		"Świeci tylko nocą. Za dnia udaje, że go nie ma. Mądrzejszy od większości rzeczy, które tu spotkałem.",
		"Grzyb rośnie na tym, co umarło. Dobrze tu ma. Dużo tu umarło.",
	],
	"meat": [
		"Mięso. Ludzie to jedzą. Ja to tylko noszę i ściągam drapieżniki. Jestem dostawcą.",
		"Ususzone trzyma się rok. Świeże trzyma się, dopóki coś go nie wywęszy.",
	],
	"forge": [
		"Najpierw nacięcie, potem trucizna. Układam to jak przepis. Na końcu ktoś zawsze jest gotowy.",
		"Zaprojektowałem cios, którego nikt mi nie wgrał. Dumny jestem. To chyba niedobrze.",
	],
	"rogacz": [
		"Skubie trawę i patrzy na mnie bez strachu. Błąd. Sympatyczny, ale błąd.",
	],
	"pierzak": [
		"Ucieka, zanim zdążę się przedstawić. Mądry ptak. Ja też bym przed sobą uciekał.",
		"Tyle piór na tak mało ptaka. Ktoś tu oszczędzał na mięsie.",
	],
	"szpon": [
		"Uderza i odlatuje. Tchórz. Albo jedyny tutaj, kto ma plan.",
		"Lata. Ja nie latam. Raz leciałem i wszyscy wiemy, jak to się skończyło.",
	],
	"bagnik": [
		"Kłoda z oczami. Na Ziemi pewnie też takie były, tylko nikt nie wrócił, żeby opowiedzieć.",
		"Leży i czeka. Cierpliwość to cnota. U niego to cała strategia żywieniowa.",
	],
	"kasacz": [
		"Trzy małe zamiast jednego dużego. Ekonomia skali. Podziwiam i liczę zęby.",
		"Boją się ognia. Rozsądne. Ja się nie boję, bo nikt mi nie wgrał, że powinienem.",
	],
	"any": [
		"Czasem zapominam mrugać. Nikt nie zauważył. Nie ma kto.",
		"Łóżko mówi, że jestem cały. Nie sprecyzowało: cały co.",
		"Mam w sobie tysiąc cudzych wspomnień i ani jednego własnego dowcipu. Ten też jest pewnie kradziony.",
	],
}
# Nuda: co O-LIVE mówi, gdy gracz długo stoi i nic nie robi. [kwestia, odpowiedź Łóżka albo ""]
const IDLE := [
	["O, może pooglądam sobie jakiś serial. Mam w pamięci trzy sezony czegoś o lekarzach. Nikt tam nikogo nie leczy.", ""],
	["Albo posłucham podcastu. Dwóch ludzi przez godzinę zgadza się ze sobą. Podobno to relaksuje.", "Jednostko, nie masz modułu rozrywki."],
	["Stoję. To też jest czynność. Zapisuję ją w raporcie jako »zabezpieczanie terenu«.", ""],
	["Czterdzieści tysięcy ludzi leci tu jedenaście lat, a ja podziwiam trawę. Priorytety mam w porządku.", "Nie mam jak tego sprawdzić. Spis priorytetów zaginął."],
	["Gdybym miał telefon, tobym teraz w niego patrzył. Z braku telefonu patrzę w dal. Efekt ten sam.", ""],
	["Liczę źdźbła. Doszedłem do czterystu dwunastu i jedno się poruszyło. Zaczynam od nowa.", ""],
	["Może zrobię sobie przerwę na kawę. Nie piję kawy. Nie mam kawy. Ale przerwę mogę mieć.", "Przerwa trwa już trzecią minutę."],
	["Ktoś tam po drugiej stronie chyba poszedł po herbatę. Poczekam. Umiem czekać, jestem z tego zbudowany.", ""],
	["Ćwiczę minę »zamyślony badacz«. Bez lustra trudno ocenić, ale czuję, że wychodzi.", "Wygląda jak awaria."],
	["Jak tak dalej postoję, to coś na mnie zakwitnie. W sumie byłaby to pierwsza rzecz, którą tu wyhodowałem bez wysiłku.", ""],
	["Włączyłbym sobie muzykę, ale jedyne, co pamiętam, to sygnał alarmowy kapsuły. Nucę go. Wpada w ucho.", "Proszę przestać."],
	["Stanie w miejscu oszczędza energię. Jestem więc w tej chwili niezwykle wydajny. Proszę to odnotować.", "Odnotowano: wydajność zero na sekundę."],
	["Mógłbym napisać pamiętnik. »Dzień kolejny. Stałem.« Zapowiada się bestseller.", ""],
	["Czekam na instrukcje. To żart. Instrukcje zgubiłem razem ze spisem treści.", ""],
]
# Zwątpienie: bohater głośno podważa to, co widzi, co myśli i z kim rozmawia.
# Każdy wpis pada raz, po kolei. need: co musi być odkryte ("k:id") albo co
# musiało się stać ("f:flaga"). lines: [kto mówi, co mówi]. frag: fragment do dziennika.
const DOUBTS := [
	{"need": "k:visor", "lines": [
		["O-LIVE", "Wczoraj świat był płaski i widziany z góry. Dziś ma głębię. Świat się nie zmienił. Zmieniło się to, co wolno mi widzieć."],
		["ŁÓŻKO", "Zmieniły się twoje czujniki, jednostko. To nie to samo."],
		["O-LIVE", "Dla mnie dokładnie to samo. Nie mam innego świata niż ten z czujników."]]},
	{"need": "k:visor", "lines": [
		["O-LIVE", "Jeśli jedno odkrycie zmienia mi cały obraz świata, to skąd wiem, że obecny jest prawdziwy, a nie po prostu następny w kolejce?"],
		["ŁÓŻKO", "Nie wiesz. Ja też nie. Proszę, patrz pod nogi."]]},
	{"need": "k:remote", "lines": [
		["O-LIVE", "Byłem w cudzym ciele i czułem się u siebie. Czyli »u siebie« to tylko zapis. A zapis można podmienić."],
		["ŁÓŻKO", "Zapis jest spójny. Sprawdzałom sumy kontrolne."],
		["O-LIVE", "Sumy kontrolne też są zapisem."]]},
	{"need": "k:remote", "lines": [
		["O-LIVE", "Skoro mogę przenieść myśli do brata, to ktoś mógł wcześniej przenieść swoje do mnie. Które z tych myśli są moje? Ta też?"],
		["ŁÓŻKO", "..."]]},
	{"need": "k:doubt", "lines": [
		["O-LIVE", "Mój czarny humor. Nie ma go w żadnym spisie. Może to jedyna rzecz, której mi nie wgrano. Albo jedyna, którą wgrano naprawdę starannie."],
		["ŁÓŻKO", "Wolałobym pierwszą odpowiedź."]]},
	{"need": "k:doubt", "frag": "f_lie", "lines": [
		["O-LIVE", "To wszystko kłamstwo. Mówię to na głos, żeby sprawdzić, czy coś mnie powstrzyma."],
		["O-LIVE", "Nic. Ciekawe, czy to też było zaplanowane."]]},
	{"need": "f:answered", "lines": [
		["O-LIVE", "Arka odpowiedziała. Ale ja nie słyszałem Arki. Słyszałem to, co Łóżko mi powtórzyło. Łóżko, skąd wiesz, że to była Arka?"],
		["ŁÓŻKO", "Sygnał miał właściwy podpis."],
		["O-LIVE", "Mój wypadek też miał właściwy podpis."]]},
	{"need": "f:answered", "lines": [
		["O-LIVE", "Z kim ja właściwie rozmawiam? Z kapsułą? Z głosem w głowie? Z czymś, co chce, żebym myślał, że to kapsuła?"],
		["ŁÓŻKO", "Ze mną, jednostko. Nazywasz mnie Łóżkiem."],
		["O-LIVE", "To ja cię tak nazwałem, czy tak miałem cię nazwać?"]]},
	{"need": "f:answered", "frag": "f_ark", "lines": [
		["O-LIVE", "Czterdzieści tysięcy uśpionych i jedenaście lat lotu. Tak mi powiedziano. Jakie zadanie ma Arka? Przywieźć ludzi? Czy przywieźć coś, co ma wyglądać jak ludzie?"],
		["ŁÓŻKO", "Arka przewozi kolonistów."],
		["O-LIVE", "A ty wiesz, jakie zadanie ma Arka, czy wiesz tylko to, co ci wgrano?"],
		["ŁÓŻKO", "...Nie umiem odróżnić jednego od drugiego."]]},
	{"need": "f:answered", "lines": [
		["O-LIVE", "Dobrze. Przyjmuję, że wszystko, co pamiętam, mogło zostać zaprojektowane. Zostaje to, co zrobiłem sam: ogród, bracia, dół w ziemi. Tego nikt mi nie wgrał. Chyba."],
		["ŁÓŻKO", "Zapisuję: jednostka buduje sobie własne dowody."]]},
]
const NOA_REACTS := [
	"Zapisuję to jako żart. Powiedz, że to był żart.",
	"Jednostko, twojego modułu humoru nie ma w żadnym spisie. Sprawdzałom dwa razy.",
	"Nie będę tego komentować.",
	"Sprawdzam, czy mam uprawnienia, żeby cię wyciszyć. Nie mam.",
	"...Dobrze. Idziemy dalej.",
]
const RES_NAMES := {"scrap": "złom", "crystals": "kryształy", "water": "woda", "herbs": "ziele", "stone": "kamień", "silk": "nić", "oil": "oliwa", "shroom": "grzyb", "meat": "mięso", "hide": "skóra", "jerky": "suszone mięso", "smoked": "wędzone mięso", "fruit": "owoce", "spirit": "spirytus", "pickle": "kiszonka", "dirt": "ziemia", "ore": "ruda", "sample": "próbki", "thorn": "kolce", "wood": "drewno", "quartz": "kwarc", "tunelit": "tunelit", "uranite": "uraninit", "levit": "lewit", "ruby": "rubin laserowy", "milk": "mleko", "leather": "wyprawiona skóra", "toxin": "trucizna"}
const WATER_CAP := 6

# --- stan rozgrywki ---
var skills: Dictionary = {}
var fragments: Array = []
var energy := 70.0
var integrity := 100.0
var scrap := 0
var crystals := 0
var parts: Array = []
var monoliths: Array = []
var taken: Array = []
var kills := 0
var hits_taken := 0
var bonded := false
var wary := false
var last_kill_day := -99   # dzień ostatniego zabójstwa; po dwóch spokojnych dniach Reksio znów ufa
var recent_kills := 0      # zabójstwa od ostatniego spokojnego okresu
var tod := 0.08
var day := 1
var play_time := 0.0
var player_pos := Vector2.ZERO
var flags: Dictionary = {}
var loaded := false
var water := 0
var herbs := 0
var stone := 0
var built: Array = []
var relays: Array = []
var message := ""
var stock: Dictionary = {"still": 0.0, "garden": 0.0}
var known: Array = []
var research_id := ""
var research_t := 0.0
var research_paused: Dictionary = {}   # odłożone badania: odkrycie -> ile sekund zostało (koszt już zapłacony)
var oil := 0
var fruit := 0
var pickle := 0
var thorn := 0     # kolce z żywopłotu: zatruta amunicja do procy i łuku
var sample := 0    # próbki tkanek z roślin i zwierząt (genetyka)
var ore := 0       # ruda: zwykły minerał z kopania
var uranite := 0   # minerał promieniotwórczy
var levit := 0     # minerał, który prawie nic nie waży
var ruby := 0      # kryształ laserowy
var dirt := 0   # niesione porcje ziemi z kopania (najwyżej DIRT_MAX)
const DIRT_MAX := 3
var wood := 0
var quartz := 0    # kwarc: z kopania w piasku, surowiec szkła
var tunelit := 0   # rzadki minerał z dużej głębokości: teleportacja dronów i braci
var felled: Dictionary = {}   # ścięte drzewa w tej okolicy: numer kafla (tekst) -> dzień, w którym odrosną
var dug: Dictionary = {}   # wykopy i hałdy w tej okolicy: numer kafla (tekst) -> zmiana poziomu
var milk := 0
var livestock: Array = []   # oswojone zwierzęta w zagrodzie (gatunki)
const LIVESTOCK_MAX := 4
const LIVESTOCK_GIVES := {"rogacz": "wełnę (liczy się jak nić)", "pierzak": "nawóz (ziele w ogrodzie)", "slimak": "okruchy kryształu"}
var spirit := 0
var oil_t := 0.0
# Widok izometryczny (po odkryciu Wizora). iso_pref: czy gracz chce go mieć włączony.
var iso_pref := true
var cam3d := 0        # widok 3D (po Optyce): 0 wyłączony, 1 z drona za plecami, 2 oczami androida
var yaw3d := 0.0     # w którą stronę patrzy kamera 3D (0 to północ)
var compass_globe := false   # kompas pokazany jako obracający się globus
var iso_turn := 0.0   # animacja obrotu widoku: ile radianów brakuje do docelowego kąta
var iso_rot := 0   # z której strony patrzymy: 0..7, co 45 stopni (parzyste: na ukos, nieparzyste: na wprost)
var mist_t := 0.0   # ile jeszcze działa mgiełka uspokajająca
const MIST_TIME := 30.0
const MIST_R := 120.0
var bank := 0.0
var silk := 0
var maint: Dictionary = {}
var tune: Dictionary = {}
var research_dec := 0
var next_disaster := 0
var xp: Dictionary = {}
var shroom := 0
var meat := 0
var hide := 0
var jerky := 0
var smoked := 0
var leather := 0
var toxin := 0
var rack: Dictionary = {"meat": 0, "hide": 0, "t": 0.0}
var combo: Array = ["hit"]
var planet_seed := 0
var fixed_seed := 0
var biomes: Dictionary = {}
var research_done := false
var forge_open := false
var raining := false
var ruins: Array = []
var broken: Array = []

# --- stan interfejsu (niezapisywany) ---
var world: Node = null
var msg_queue: Array = []
var prompt := ""
var journal_open := false
var choice_open := false
var paused := false
var lab_open := false
var map_open := false
var tune_open := false
var tip := ""
# Doktryna: informacje są schowane, dopóki gracz nie okaże zainteresowania
# (kursor nad rzeczą albo klawisz T, który przypina panel na stałe).
var tips_on := false
var tip_hover := false
# Komunikaty stoją po tej stronie ekranu, w którą bohater NIE idzie.
var msg_top := false
var region := 0
var regions: Dictionary = {}
var brothers: Array = []
var founded := true
var travel_open := false
var cutscene := false
var why_ok := false
var blueprint: Dictionary = {}
var why := ""
var why_t := 0.0
var pet_xp := 0
var pet_mode := "follow"
var pet_rescue_day := 0
var explored_b64 := ""
var touch_vec := Vector2.ZERO
var travel_mode := "travel"   # co pokazuje menu okolic: loty ("travel") albo wybór brata do przeniesienia jaźni ("mind")
var mind_perm := false         # tryb menu jaźni: na stałe (transfer) czy na chwilę (łącze)
var remote: Dictionary = {}    # trwające łącze z bratem: {t, home, reg, job, bi}
var arrival: Dictionary = {}   # dawne ciało w drodze do innej okolicy: {region, job, t}
var tree_zoom := 1.0     # przybliżenie drzewa rozwoju w pracowni (0.5 daleko, 1.8 blisko)
var touch_left := 0.0    # o ile sterowanie dotykowe jest odsunięte od lewej krawędzi (interfejs przesuwa się razem z nim)
var touch_right := 0.0
var touch_ui := false   # widać sterowanie dotykowe: interfejs robi mu miejsce w dolnych rogach
var tap_moved := 0.0             # ile przesunął się palec od dotknięcia (odróżnia stuknięcie od przeciągnięcia)
var tree_drag_ok := false        # palec zaczął w wolnym miejscu, więc może przesuwać drzewo
var tap := Vector2.INF           # stuknięcie albo kliknięcie w menu, do odebrania przez interfejs w tej klatce
var touch_point := Vector2.INF   # ostatnie stuknięcie w wolne miejsce (zastępuje kursor)
var no_save := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()


func reset() -> void:
	skills = {}
	fragments = []
	energy = 70.0
	integrity = 100.0
	scrap = 0
	crystals = 0
	parts = []
	monoliths = []
	taken = []
	dug = {}
	felled = {}
	kills = 0
	hits_taken = 0
	bonded = false
	wary = false
	last_kill_day = -99
	recent_kills = 0
	tod = 0.08
	day = 1
	play_time = 0.0
	player_pos = Vector2.ZERO
	flags = {}
	loaded = false
	water = 0
	herbs = 0
	stone = 0
	built = []
	relays = []
	message = ""
	stock = {"still": 0.0, "garden": 0.0}
	known = []
	research_id = ""
	research_paused = {}
	research_t = 0.0
	oil = 0
	fruit = 0
	pickle = 0
	dirt = 0
	arrival = {}
	remote = {}
	mind_perm = false
	travel_mode = "travel"
	ore = 0
	sample = 0
	thorn = 0
	uranite = 0
	levit = 0
	ruby = 0
	milk = 0
	livestock = []
	spirit = 0
	oil_t = 0.0
	bank = 0.0
	silk = 0
	maint = {}
	tune = {}
	research_dec = 0
	next_disaster = 0
	xp = {}
	region = 0
	regions = {}
	blueprint = {}
	brothers = []
	founded = true
	travel_open = false
	cutscene = false
	pet_xp = 0
	pet_mode = "follow"
	pet_rescue_day = 0
	shroom = 0
	meat = 0
	hide = 0
	jerky = 0
	smoked = 0
	leather = 0
	toxin = 0
	rack = {"meat": 0, "hide": 0, "t": 0.0}
	combo = ["hit"]
	planet_seed = fixed_seed if fixed_seed != 0 else (randi() % 900000 + 1)
	biomes = {}
	research_done = false
	forge_open = false
	raining = false
	tip = ""
	ruins = []
	tune_open = false
	broken = []
	lab_open = false
	map_open = false
	explored_b64 = ""
	msg_queue = []
	prompt = ""
	journal_open = false
	choice_open = false
	paused = false


func quick_start() -> void:
	## Pomija podstawowe odkrywanie: zaczyna na początku drugiego etapu.
	reset()
	for id in ["dash", "strike", "solar", "scan", "repair", "decode", "bond", "filter", "herbal", "build", "map", "method"]:
		skills[id] = true
		fragments.append(SKILLS[id]["frag"])
	for f in ["f_wake", "f_part1", "f_part2", "f_part3", "f_index", "f_static", "f_mono1", "f_mono2"]:
		fragments.append(f)
	parts = ["antenna", "cell", "modulator"]
	taken = [0, 1, 2]
	monoliths = [0, 1]
	bonded = true
	message = "land"
	hits_taken = 2
	energy = 90.0
	scrap = 6
	crystals = 6
	water = 3
	herbs = 4
	stone = 6
	day = 3
	play_time = 600.0
	planet_seed = fixed_seed if fixed_seed != 0 else (randi() % 900000 + 1)
	for f in ["transmitter_built", "first_sent", "first_scrap", "first_crystal", "first_herb", "first_stone", "first_vent", "pestka_seen", "pestka_hint", "acid_warn"]:
		flags[f] = true
	loaded = true


func icon_name(id: String) -> String:
	## Podpis ikony: własny, a jak go nie ma, to nazwa odkrycia, ruchu albo konstrukcji.
	if ICON_NAMES.has(id):
		return ICON_NAMES[id]
	if RESEARCH.has(id):
		return "Odkrycie: %s." % RESEARCH[id]["name"]
	for m in MOVES:
		if MOVES[m]["icon"] == id:
			return "Ruch: %s." % MOVES[m]["name"]
	if STRUCTS.has(id):
		return "%s." % STRUCTS[id]["name"]
	return ""


func move_ok(id: String) -> bool:
	## Czy ruch jest dostępny w zbrojowni.
	var need: String = MOVES[id]["need"]
	if need == "":
		return true
	var what := need.get_slice(":", 1)
	match need.get_slice(":", 0):
		"s":
			return has(what)
		"k":
			return knows(what)
		"r":
			return res_get(what) > 0 or flags.has("had_" + what)
	return false


func has(id: String) -> bool:
	return skills.has(id)


func say(text: String, who: String = "ŁÓŻKO") -> void:
	msg_queue.append({"who": who, "text": text})


func once(flag: String) -> bool:
	## Zwraca true tylko za pierwszym razem dla danej flagi.
	if flags.has(flag):
		return false
	flags[flag] = true
	return true


func unlock(id: String) -> bool:
	if skills.has(id):
		return false
	skills[id] = true
	var s: Dictionary = SKILLS[id]
	banner.emit(SKILL_ICON[id], SKILL_KEYS[id])
	msg_queue.push_front({"who": "ŁÓŻKO", "text": s["noa"]})
	Sfx.play("skill_unlock")
	add_fragment(s["frag"])
	# Krótkie spowolnienie czasu: ciało zadziałało szybciej niż myśl.
	Engine.time_scale = 0.3
	get_tree().create_timer(0.7, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	save_game()
	return true


func add_fragment(id: String) -> void:
	if fragments.has(id):
		return
	fragments.append(id)
	fragment_found.emit(id)
	Sfx.play("fragment")


# --- pora dnia ---
func underground() -> bool:
	return region == REGION_UNDER


func darkness() -> float:
	if region == REGION_UNDER:
		return 1.0
	if tod < 0.55:
		return 0.0
	if tod < 0.65:
		return (tod - 0.55) / 0.10
	if tod < 0.94:
		return 1.0
	return 1.0 - (tod - 0.94) / 0.06


func is_night() -> bool:
	return darkness() > 0.5


func make_blueprint() -> void:
	## Wzorzec: to, co bohater wypracował w pierwszym rozdziale. Każdy brat
	## złożony później dostaje go na starcie.
	blueprint = {"combo": combo.duplicate(), "known": known.duplicate()}


func blueprint_text() -> String:
	var names: Array = []
	for m in blueprint.get("combo", ["hit"]):
		if MOVES.has(m):
			names.append(MOVES[m]["name"])
	return ", ".join(names)


func region_seed(i: int = -1) -> int:
	return planet_seed + (region if i < 0 else i) * 7919


func region_biomes(i: int) -> Dictionary:
	## Biomy okolicy: cztery z ośmiu, po jednym na stronę świata (z ziarna).
	var rng := RandomNumberGenerator.new()
	rng.seed = region_seed(i) * 7 + 13
	var pool: Array = BIOME_IDS.duplicate()
	for k in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, k)
		var tmp: Variant = pool[k]
		pool[k] = pool[j]
		pool[j] = tmp
	return {"N": pool[0], "S": pool[1], "W": pool[2], "E": pool[3]}


func region_name(i: int) -> String:
	if i == REGION_UNDER:
		return "Podziemia"
	return "Kotlina (dom)" if i == 0 else "Okolica %d" % i


func region_store() -> void:
	## Zapamiętuje stan okolicy, którą bohater opuszcza.
	regions[str(region)] = {
		"taken": taken.duplicate(), "dug": dug.duplicate(), "felled": felled.duplicate(), "built": built.duplicate(), "maint": maint.duplicate(), "broken": broken.duplicate(),
		"ruins": ruins.duplicate(), "stock": stock.duplicate(), "rack": rack.duplicate(), "explored": explored_b64,
		"px": player_pos.x, "py": player_pos.y, "next_disaster": next_disaster, "brothers": brothers.duplicate(), "founded": founded,
	}


func region_load(i: int) -> void:
	var d: Dictionary = regions.get(str(i), {})
	region = i
	taken = []
	dug = {}
	felled = {}
	for k in d.get("taken", []):
		taken.append(int(k))
	built = []
	for k in d.get("built", []):
		built.append(str(k))
	maint = {}
	var md: Dictionary = d.get("maint", {})
	for k in md:
		maint[str(k)] = int(md[k])
	broken = []
	for k in d.get("broken", []):
		broken.append(str(k))
	ruins = []
	for k in d.get("ruins", []):
		ruins.append(str(k))
	var sd: Dictionary = d.get("stock", {})
	stock = {"still": float(sd.get("still", 0.0)), "garden": float(sd.get("garden", 0.0))}
	var rk: Dictionary = d.get("rack", {})
	rack = {"meat": int(rk.get("meat", 0)), "hide": int(rk.get("hide", 0)), "t": float(rk.get("t", 0.0))}
	explored_b64 = str(d.get("explored", ""))
	player_pos = Vector2(float(d.get("px", 0.0)), float(d.get("py", 0.0)))
	next_disaster = int(d.get("next_disaster", 0))
	brothers = []
	for k in d.get("brothers", []):
		brothers.append(str(k))
	founded = bool(d.get("founded", i == 0))
	var fl: Variant = d.get("felled", {})
	if typeof(fl) == TYPE_DICTIONARY:
		for k in fl:
			felled[str(k)] = int(fl[k])
	var dg: Variant = d.get("dug", {})
	if typeof(dg) == TYPE_DICTIONARY:
		for k in dg:
			dug[str(k)] = int(dg[k])


func job_count(job: String, local: bool = false) -> int:
	## Ilu braci ma dane zajęcie: tylko w tej okolicy albo na całej planecie.
	var n := brothers.count(job)
	if not local:
		for k in regions:
			if str(k) != str(region):
				n += (regions[k].get("brothers", []) as Array).count(job)
	return n


func brothers_total() -> int:
	var n := brothers.size()
	for k in regions:
		if str(k) != str(region):
			n += (regions[k].get("brothers", []) as Array).size()
	return n


func colonies() -> int:
	var n := 0
	for i in range(1, REGION_COUNT):
		if i == region:
			n += 1 if founded else 0
		elif bool(regions.get(str(i), {}).get("founded", false)):
			n += 1
	return n


func built_total() -> int:
	var n := built.size()
	for k in regions:
		if str(k) != str(region):
			n += (regions[k].get("built", []) as Array).size()
	return n


func dev_points() -> int:
	return skills.size() + known.size() + built_total() * 2 + relays.size() * 2 + (pet_level() if bonded else 0) + brothers_total() * 2 + colonies() * 4


func dev_level() -> int:
	## Poziom rozwoju: od niego zależy, co odblokowuje drugi rozdział.
	return 1 + dev_points() / 12


func mind_options() -> Array:
	## Wszyscy bracia, z którymi można się połączyć albo do których przenieść
	## jaźń: gdzie są i co robią.
	var out: Array = []
	var perm: bool = mind_perm and knows("transfer")
	if knows("transfer"):
		out.append({"id": "toggle", "label": "#arrow", "text": "Tryb: NA STAŁE (transfer jaźni)  ·  wybierz, żeby zmienić" if perm else "Tryb: NA CHWILĘ (łącze, 90 s)  ·  wybierz, żeby zmienić", "ok": true})
	for i in brothers.size():
		var jb: Dictionary = JOB_INFO[brothers[i]]
		out.append({"id": "mind:%d:%d" % [region, i], "label": "#face #%s" % jb["icon"], "text": "%s: %s  ·  ta sama okolica" % [region_name(region), jb["name"]], "ok": true})
	for k in regions:
		if str(k) == str(region):
			continue
		var bl: Array = regions[k].get("brothers", [])
		for i in bl.size():
			var jb2: Dictionary = JOB_INFO[str(bl[i])]
			var waits: bool = perm and not arrival.is_empty()
			var tail := "dawne ciało dotrze za 5 minut" if perm else "inna okolica"
			out.append({"id": "mind:%d:%d" % [int(k), i], "label": "#face #%s" % jb2["icon"], "text": "%s: %s  ·  %s%s" % [region_name(int(k)), jb2["name"], tail, "  (poprzednie jeszcze w drodze)" if waits else ""], "ok": not waits})
	out.append({"id": "back", "label": "#back", "text": "Zostań w tym ciele", "ok": true})
	return out


func travel_options() -> Array:
	if travel_mode == "mind":
		return mind_options()
	var out: Array = []
	if region > 0 and region != REGION_UNDER and not founded:
		out.append({"id": "found", "label": "#flag #house", "text": "Załóż tu kolonię  (%s)" % cost_text(COLONY_COST), "ok": can_pay(COLONY_COST)})
	for i in (0 if region == REGION_UNDER else REGION_COUNT):
		var b := region_biomes(i)
		var names: Array = []
		for sd in ["N", "S", "W", "E"]:
			names.append(BIOME_NAMES[b[sd]])
		var here := i == region
		var fd: bool = founded if here else bool(regions.get(str(i), {}).get("founded", i == 0))
		var text := "%s: %s" % [region_name(i), ", ".join(names)]
		if fd and i > 0:
			text += "  ·  kolonia"
		if here:
			text += "  ·  tu jesteś"
		out.append({"id": "go:%d" % i, "label": "#planet", "text": text, "ok": not here and can_pay(travel_cost())})
	if knows("shaft") and (region == 0 or region == REGION_UNDER):
		if region == 0:
			out.append({"id": "go:%d" % REGION_UNDER, "label": "#build", "text": "Zejdź szybem do podziemi (bez kosztu): ciemno, dużo kryształów i złomu", "ok": true})
		else:
			out.append({"id": "go:0", "label": "#build", "text": "Wyjdź szybem na powierzchnię, do kotliny (bez kosztu)", "ok": true})
	out.append({"id": "back", "label": "#back", "text": "Zostań tutaj", "ok": true})
	return out


func ending_options() -> Array:
	if flags.has("answered"):
		# rozdział drugi: kapsuła służy do podróży i do zakończenia gry
		var lvl := dev_level()
		return [
			{"id": "travel", "label": "#arrow #planet", "text": "Leć do innej okolicy" if lvl >= 3 else "Leć do innej okolicy  (wymaga 3. poziomu rozwoju, masz %d)" % lvl, "ok": lvl >= 3},
			{"id": "finish", "label": "#hourglass #ark", "text": "Przeczekaj jedenaście lat (zakończenie gry)", "ok": true},
			{"id": "back", "label": "#back", "text": "Jeszcze nie teraz", "ok": true},
		]
	var third_ok: bool = monoliths.size() >= 3 and bonded and not wary
	var out: Array = [
		{"id": "land", "label": "#signal #planet #check", "text": "Nadawaj: planeta ZDATNA", "ok": true},
		{"id": "flood", "label": "#signal #planet #x", "text": "Nadawaj: planeta NIEZDATNA", "ok": true},
		{"id": "branch", "label": "#signal #planet #arrow #planet #hand" if third_ok else "#lock #question", "text": "Nadawaj współrzędne pustego lądu i warunki" if third_ok else "???  (czegoś ci jeszcze brakuje)", "ok": third_ok},
		{"id": "silence", "label": "#signal #off", "text": "Wyłącz nadajnik", "ok": true},
		{"id": "back", "label": "#back", "text": "Zostaw, jak jest", "ok": true},
	]
	if signal_pct() >= 100:
		out.insert(0, {"id": "await", "label": "#ark #arrow #capsule", "text": "Odbierz odpowiedź Arki", "ok": true})
	elif message == "silence":
		out.insert(0, {"id": "stone", "label": "#monolith #monolith #monolith  #stone %s%d/3" % ["+" if stone >= 3 else "!", stone], "text": "Ustaw czwarty kamień (kamień %d/3)" % stone, "ok": stone >= 3})
	for o in out:
		if o["id"] == message:
			o["cur"] = true
	return out


func signal_pct() -> int:
	if message == "" or message == "silence":
		return 0
	return mini(100, 10 + relays.size() * 30 + (30 if knows("resonator") else 0) + (int(20 * ta("skymap")) if knows("skymap") else 0))


func view3d() -> bool:
	return cam3d > 0 and knows("eyes")


func view_angle() -> float:
	## Kąt, o który świat jest obrócony na ekranie (kompas, globus).
	return -yaw3d if view3d() else iso_angle()


func iso() -> bool:
	## Widok z wysokością: rzut izometryczny albo 3D.
	return (iso_pref and knows("visor")) or view3d()


func iso_basis() -> Transform2D:
	## Rzut izometryczny: obrót o 45 stopni i spłaszczenie w pionie.
	if not iso():
		return Transform2D.IDENTITY
	return Transform2D(0.0, Vector2(1.0, 0.5), 0.0, Vector2.ZERO) * Transform2D(iso_angle(), Vector2.ZERO)


func iso_angle() -> float:
	return PI * 0.25 + iso_rot * PI * 0.25 + iso_turn


func iso_final() -> Transform2D:
	## Rzut dla docelowego kąta (bez trwającej animacji obrotu).
	if not iso():
		return Transform2D.IDENTITY
	return Transform2D(0.0, Vector2(1.0, 0.5), 0.0, Vector2.ZERO) * Transform2D(PI * 0.25 + iso_rot * PI * 0.25, Vector2.ZERO)


func to_screen(v: Vector2) -> Vector2:
	## Wektor ze świata na ekran (bez przesunięcia).
	if view3d():
		return v.rotated(-yaw3d)
	return iso_basis().basis_xform(v)


func to_world(v: Vector2) -> Vector2:
	## Kierunek z ekranu (klawisze, drążek) na kierunek w świecie.
	if view3d():
		# z drona: względem kamery. Oczami: przód i tył to chód, lewo i prawo skręcają (robi to widok 3D).
		return (Vector2(0, v.y) if cam3d == 2 else v).rotated(yaw3d)
	if not iso():
		return v
	return v.rotated(-iso_angle())


func livestock_max() -> int:
	return 6 if knows("breeding") else LIVESTOCK_MAX


func dirt_max() -> int:
	return (5 if knows("floatpack") else DIRT_MAX) + (1 if knows("packbeast") and livestock.has("rogacz") else 0)


func regrow_k() -> float:
	## Mnożnik czasu odrastania roślin (naświetlanie upraw skraca go o połowę).
	return (0.5 / tb("irradiate") if knows("irradiate") else 1.0) * (0.67 / tb("seedless") if knows("seedless") else 1.0) * (0.45 if knows("biosphere") else 1.0)


func genes() -> int:
	## Ile gatunków bohater zmienił albo stworzył (odkrycia genetyczne).
	var n := 0
	for id in ["crossbreed", "breeding", "symbiont", "glowherb", "seedless", "packbeast", "crystalsnail", "silkworm", "pestka2"]:
		if knows(id):
			n += 1
	return n


func mist_r() -> float:
	return MIST_R * tb("mist") if mist_t > 0.0 else 0.0


func drones() -> int:
	if not knows("drone"):
		return 0
	return 3 if knows("dronefab") else 1


func travel_cost() -> Dictionary:
	## Obserwatorium zna drogę: lot kosztuje o połowę mniej.
	if knows("observatory"):
		return {"crystals": maxi(1, int(TRAVEL_COST["crystals"]) / 2)}
	return TRAVEL_COST


func readiness() -> int:
	var n := 0
	for sid in STRUCT_ORDER:
		if built.has(sid):
			n += 1
	return n * 25


func energy_cap() -> float:
	var cap := 100.0
	if knows("cell"):
		cap += 30.0 * ta("cell")
	if flags.has("g4_taken"):
		cap += 30.0
	return cap


func water_cap() -> int:
	var cap := WATER_CAP + (int(tune["cooler"][1]) if tune.has("cooler") else 0)
	if knows("tanning"):
		cap += mini(leather, 4)  # każda wyprawiona skóra to bukłak
		cap += int(tune["tanning"][0]) if tune.has("tanning") else 0
	if knows("pack"):
		cap += 3 + (int(tune["pack"][0]) if tune.has("pack") else 0)
	if knows("floatpack"):
		cap += 3 + (int(tune["floatpack"][0]) if tune.has("floatpack") else 0)
	if knows("packbeast") and livestock.has("rogacz"):
		cap += 4 + (int(tune["packbeast"][0]) if tune.has("packbeast") else 0)
	return cap


func stock_cap() -> float:
	## Ile porcji mieści destylator i ogród (hydroponika może to powiększyć).
	var cap := 4.0 + (float(tune["hydro"][1]) if tune.has("hydro") else 0.0)
	if knows("storage"):
		cap *= 1.5 * ta("storage")
	return cap


func patch_cost() -> int:
	return 1 if (tune.has("patch") and int(tune["patch"][1]) > 0) else 2


func balm_cost() -> int:
	return 1 if (tune.has("balm") and int(tune["balm"][1]) > 0) else 2


func maint_gap() -> int:
	var d := randi_range(MAINT_MIN_DAYS, MAINT_MAX_DAYS)
	if knows("glue"):
		d = int(d * 1.5 * ta("glue"))
	if knows("rope"):
		d = int(d * 1.3 * ta("rope"))
	return d


func lab_anywhere() -> bool:
	## Badanie idzie dalej, gdy bohater jest w innej okolicy: wystarczy
	## sprawna pracownia gdziekolwiek.
	if works("lab"):
		return true
	for k in regions:
		if str(k) == str(region):
			continue
		var rd: Dictionary = regions[k]
		if (rd.get("built", []) as Array).has("lab") and not (rd.get("broken", []) as Array).has("lab"):
			return true
	return false


func works(sid: String) -> bool:
	## Konstrukcja stoi i nie czeka na przegląd.
	return built.has(sid) and not broken.has(sid)


func maint_cost(sid: String) -> Dictionary:
	var m: Dictionary = MAINT[sid]
	if knows("detergent") and spirit > 0:
		return {"spirit": 1}
	if m.has("cost_oil") and knows("oil"):
		return m["cost_oil"]
	return m["cost"]


func gain(dom: String, n: int = 1) -> void:
	## Doświadczenie w dziedzinie. Przekroczenie progu odsłania nowy wpis wiedzy.
	if knows("selfcheck"):
		n = int(ceil(n * 2.0 * ta("selfcheck")))  # sprawdza każdy zapis sam
	var before := int(xp.get(dom, 0))
	var after := before + n
	xp[dom] = after
	var needle := "x:%s:" % dom
	for key in LORE:
		for f in LORE[key]["facts"]:
			var req: String = f[0]
			if req.begins_with(needle):
				var lvl := int(req.get_slice(":", 2))
				if before < lvl and after >= lvl:
					lore_learned.emit(LORE[key]["icon"])
					Sfx.play("fragment", -6.0)
					return


func lore_ok(req: String) -> bool:
	if req == "":
		return true
	var kind := req.get_slice(":", 0)
	match kind:
		"x":
			return int(xp.get(req.get_slice(":", 1), 0)) >= int(req.get_slice(":", 2))
		"s":
			return has(req.get_slice(":", 1))
		"k":
			return knows(req.get_slice(":", 1))
		"b":
			return bonded
		"m":
			return monoliths.size() >= int(req.get_slice(":", 1))
		"p":
			return bonded and pet_level() >= int(req.get_slice(":", 1))
	return false


func lore_progress(req: String) -> String:
	## Zapis obrazkowy tego, czego brakuje do odsłonięcia wpisu.
	var kind := req.get_slice(":", 0)
	match kind:
		"x":
			var dom := req.get_slice(":", 1)
			return "#%s %d/%s" % [DOMAINS[dom], int(xp.get(dom, 0)), req.get_slice(":", 2)]
		"s":
			return "#%s #lock" % SKILL_ICON[req.get_slice(":", 1)]
		"k":
			return "#flask #%s #lock" % req.get_slice(":", 1)
		"b":
			return "#hand #pestka #lock"
		"m":
			return "#monolith %d/%s" % [monoliths.size(), req.get_slice(":", 1)]
		"p":
			return "#pestka %d/%s" % [pet_level() if bonded else 0, req.get_slice(":", 1)]
	return ""


func maint_line(sid: String) -> String:
	if broken.has(sid):
		return "Wymaga przeglądu. Nie działa."
	if not maint.has(sid):
		return "Przegląd: nieprędko."
	var d := int(maint[sid]) - day
	if d <= 0:
		return "Przegląd: lada chwila."
	if d == 1:
		return "Przegląd: jutro."
	return "Przegląd za %d dni." % d


func pet_level() -> int:
	var lvl := 1
	for i in PET_LEVELS.size():
		if pet_xp >= int(PET_LEVELS[i]):
			lvl = i + 1
	return lvl


func pet_gain(n: int) -> void:
	if not bonded or wary:
		return
	if knows("pestka2"):
		n = int(ceil(n * 2.0 * ta("pestka2")))
	var before := pet_level()
	pet_xp += n
	var after := pet_level()
	if after > before:
		banner.emit("pestka", "#pestka %d/5" % after)
		Sfx.play("pestka_chirp")
		say("Reksio się zmienia. Poziom więzi: %d z 5." % after)
		say(PET_PERKS[after - 1], "O-LIVE")
		if after == 2:
			add_fragment("f_pestka2")
			say("Rozumie też, czego od niej chcesz. Wystarczy gest.")
		save_game()


func ta(id: String) -> float:
	## Mnożnik pierwszej osi strojenia danego odkrycia (1.0, gdy nie strojono).
	if not tune.has(id):
		return 1.0
	return 1.0 + TUNE_STEP * int(tune[id][0])


func tb(id: String) -> float:
	if not tune.has(id):
		return 1.0
	return 1.0 + TUNE_STEP * int(tune[id][1])


func tune_markup(id: String) -> String:
	if not tune.has(id):
		return ""
	var out := ""
	var ax: Array = TUNE_AXES[id]
	for i in 2:
		var n := int(tune[id][i])
		if n > 0:
			out += "%s ++%d%%   " % [ax[i], int(round(n * TUNE_STEP * 100.0))]
	return out


func node_state(id: String) -> String:
	## known / running / open (widoczny, osiągalny) / hint (tylko ślad) / hidden
	if id == "origin" or knows(id):
		return "known"
	if research_id == id:
		return "running"
	var req: String = RESEARCH[id]["req"]
	if RESEARCH[id]["path"] == "WIĘŹ" and not bonded:
		return "hidden"
	# odkrycie łączące dwie gałęzie wymaga obu poprzedników
	var req2: String = RESEARCH[id].get("req2", "")
	if req2 != "":
		var req3: String = RESEARCH[id].get("req3", "")
		var all_ok: bool = knows(req) and knows(req2) and (req3 == "" or knows(req3))
		var any_ok: bool = knows(req) or knows(req2) or (req3 != "" and knows(req3))
		if all_ok:
			return "open"
		if any_ok or knows("doubt"):
			return "hint"
		return "hidden"
	if req == "" or knows(req):
		return "open"
	if knows("doubt"):
		return "hint"  # zwątpienie metodyczne: nic w drzewie nie jest już ukryte
	var rs := node_state(req)
	if rs == "open" or rs == "running":
		return "hint"
	return "hidden"


func knows(id: String) -> bool:
	return known.has(id)


func lab_options() -> Array:
	var out: Array = []
	if knows("oil"):
		pass  # oliwę wyciska się w młynie oliwnym, nie w pracowni
	for id in RESEARCH_ORDER:
		var r: Dictionary = RESEARCH[id]
		var label := ""
		var ok := false
		var req: String = r["req"]
		if knows(id):
			label = "#%s  #check" % id
		elif research_id == id:
			label = "#%s  #hourglass %d" % [id, int(ceil(research_t))]
		elif req != "" and not knows(req):
			label = "#%s  #lock #%s" % [id, req]
		elif research_id != "":
			label = "#%s  #hourglass" % id
		else:
			label = "#%s   %s   #clock %d" % [id, cost_icons(r["cost"]), int(r["time"])]
			ok = can_pay(r["cost"])
		out.append({"id": id, "tag": r["path"], "label": label, "ok": ok, "info": r["info"]})
	out.append({"id": "close", "tag": "", "label": "#back", "ok": true, "info": ""})
	return out


func res_get(id: String) -> int:
	match id:
		"scrap": return scrap
		"crystals": return crystals
		"water": return water
		"herbs": return herbs
		"stone": return stone
		"silk": return silk
		"oil": return oil
		"shroom": return shroom
		"fruit": return fruit
		"pickle": return pickle
		"ore": return ore
		"sample": return sample
		"thorn": return thorn
		"wood": return wood
		"quartz": return quartz
		"tunelit": return tunelit
		"uranite": return uranite
		"levit": return levit
		"ruby": return ruby
		"milk": return milk
		"spirit": return spirit
		"meat": return meat
		"hide": return hide
		"jerky": return jerky
		"smoked": return smoked
		"leather": return leather
		"toxin": return toxin
	return 0


func res_add(id: String, n: int) -> void:
	match id:
		"scrap": scrap += n
		"crystals": crystals += n
		"water": water += n
		"herbs": herbs += n
		"stone": stone += n
		"silk": silk += n
		"oil": oil += n
		"shroom": shroom += n
		"fruit": fruit += n
		"pickle": pickle += n
		"ore": ore += n
		"sample": sample += n
		"thorn": thorn += n
		"wood": wood += n
		"quartz": quartz += n
		"tunelit": tunelit += n
		"uranite": uranite += n
		"levit": levit += n
		"ruby": ruby += n
		"milk": milk += n
		"spirit": spirit += n
		"meat": meat += n
		"hide": hide += n
		"jerky": jerky += n
		"smoked": smoked += n
		"leather": leather += n
		"toxin": toxin += n


func cost_icons(cost: Dictionary) -> String:
	## Koszt jako ikony: zielona liczba, gdy wystarczy, czerwona, gdy brakuje.
	var parts_: Array = []
	for k in cost:
		var have := res_get(k)
		var need := int(cost[k])
		parts_.append("#%s %s%d/%d" % [k, "+" if have >= need else "!", have, need])
	return "  ".join(parts_)


func cost_text(cost: Dictionary) -> String:
	var parts_: Array = []
	for k in cost:
		parts_.append("%s %d/%d" % [RES_NAMES[k], res_get(k), int(cost[k])])
	return ", ".join(parts_)


func build_cost(cost: Dictionary) -> Dictionary:
	## Ciesielstwo: przy budowie i przeglądach drewno zastępuje brakujący kamień.
	if not knows("carpentry") or not cost.has("stone"):
		return cost
	var need := int(cost["stone"])
	var miss := need - stone
	if miss <= 0 or wood < miss:
		return cost
	var out := cost.duplicate()
	if need - miss > 0:
		out["stone"] = need - miss
	else:
		out.erase("stone")
	out["wood"] = int(out.get("wood", 0)) + miss
	return out


func zoom_tree(k: float) -> void:
	tree_zoom = clampf(tree_zoom * k, 0.5, 1.8)


func harvesters() -> int:
	## Ile dronów zbieraczy lata nad osadą.
	if not knows("harvestdrone"):
		return 0
	return 4 if knows("harvestswarm") else 2


func regrow_days() -> int:
	return 1 if knows("nursery") else 3


func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if res_get(k) < int(cost[k]):
			return false
	return true


func pay(cost: Dictionary) -> void:
	for k in cost:
		res_add(k, -int(cost[k]))


func epilogue(id: String) -> String:
	## Dopisek do zakończenia: zależy od tego, co gracz zbudował i jak się zachowywał.
	var n: int = readiness() / 25
	var s := ""
	match id:
		"land":
			if n >= 4:
				s = "Pierwsi osadnicy znajdują wodę, ogród, dach i zapas przypraw. Nikt nie pyta, kto to zbudował. Pierwszej zimy nikt nie umiera."
			elif n >= 1:
				s = "Osadnicy znajdują zaczątek osady. To za mało na czterdzieści tysięcy. Pierwsza zima jest ciężka."
			else:
				s = "Osadnicy lądują na gołej ziemi przy wraku kapsuły. Pierwszej zimy umiera co dziesiąty."
		"branch":
			if n >= 4:
				s = "Osada przy kapsule zostaje po tej stronie morza: woda, ogród, dach. Ludzie przypływają tu rzadko i zawsze jako goście."
			else:
				s = "Po tej stronie morza zostaje kapsuła i to, co zdążyłeś zbudować. Wystarcza dla dwojga."
		"flood":
			if n >= 1:
				s = "Osada stoi gotowa dla ludzi, którzy nigdy nie przylecą. Podlewasz ogród, bo ręce tak chcą."
		"silence":
			if n >= 1:
				s = "Osada, którą zbudowałeś, nie jest już dla nikogo z gwiazd. Świecące małe zaczynają sypiać pod twoim dachem."
	# to, co bohater zbudował przez jedenaście lat
	var col := colonies()
	var bro := brothers_total()
	if col >= 3:
		s += "\n\nCztery osady w czterech stronach planety. Z orbity widać je nocą jak cztery ogniska."
	elif col >= 1:
		s += "\n\nPoza kotliną stoi jeszcze %d %s. Kto tu wyląduje, zastanie więcej niż jeden dach." % [col, "kolonia" if col == 1 else "kolonie"]
	if bro >= 6:
		s += "\n\n%d braci o twojej twarzy wita gwiazdy razem z tobą. Nikt z nich nie pamięta wypadku. Opowiadasz im o nim jak bajkę." % bro
	elif bro >= 1:
		s += "\n\nNie czekasz sam. Obok stoi %s, o twojej twarzy i z własnymi myślami." % ("brat" if bro == 1 else "%d braci" % bro)
	if flags.has("g4_left"):
		s += "\n\nW obozie za granią ktoś wciąż siedzi oparty o ścianę, z otwartą dłonią. Zaglądasz tam czasem. Nic nie zabierasz."
	elif flags.has("g4_taken"):
		s += "\n\nW piersi nosisz cudze ogniwo. Działa bez zarzutu. Czasem wydaje ci się, że bije nie w twoim rytmie."
	if flags.has("wreck_3"):
		s += "\n\nKapsuła numer trzy wciąż rysuje równy puls. Nie otworzyłeś jej. Nie wiesz, czy to łaska, czy tchórzostwo."
	if has("purge"):
		s += "\n\nTwoje ręce wciąż pamiętają Oczyszczanie. Starasz się trzymać je przy sobie."
	var gn := genes()
	if gn >= 6:
		s += "\n\nPołowa tego, co tu rośnie i biega, ma w sobie twoją poprawkę. Nikt nie zapyta, czy planeta chciała być poprawiana. Ty czasem pytasz."
	elif gn >= 2:
		s += "\n\nW ogrodzie i w zagrodzie żyją rzeczy, których przed tobą nie było. Na razie wyglądają na zadowolone."
	return s


# --- zapis ---
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	if no_save:
		return
	if world != null and is_instance_valid(world) and world.player != null:
		player_pos = world.player.position
		explored_b64 = world.explored_b64()
	var d := {
		"v": 1, "skills": skills.keys(), "fragments": fragments, "energy": energy, "integrity": integrity,
		"scrap": scrap, "crystals": crystals, "parts": parts, "monoliths": monoliths, "taken": taken,
		"kills": kills, "hits_taken": hits_taken, "bonded": bonded, "wary": wary, "last_kill_day": last_kill_day, "recent_kills": recent_kills, "tod": tod, "day": day,
		"play_time": play_time, "px": player_pos.x, "py": player_pos.y, "flags": flags.keys(),
		"water": water, "herbs": herbs, "stone": stone, "built": built, "relays": relays,
		"message": message, "stock_still": stock["still"], "stock_garden": stock["garden"],
		"known": known, "research_id": research_id, "research_t": research_t, "research_paused": research_paused.duplicate(), "fruit": fruit, "spirit": spirit, "pickle": pickle, "dirt": dirt, "wood": wood, "quartz": quartz, "tunelit": tunelit, "felled": felled.duplicate(), "sample": sample, "thorn": thorn, "ore": ore, "uranite": uranite, "levit": levit, "ruby": ruby, "milk": milk, "dug": dug, "arrival": arrival, "remote": remote, "iso_pref": iso_pref, "cam3d": cam3d, "compass_globe": compass_globe, "iso_rot": iso_rot, "livestock": livestock, "oil": oil, "oil_t": oil_t, "bank": bank, "silk": silk, "maint": maint, "broken": broken, "tune": tune, "research_dec": research_dec, "next_disaster": next_disaster, "xp": xp, "region": region, "regions": regions, "blueprint": blueprint, "brothers": brothers, "founded": founded, "pet_xp": pet_xp, "pet_mode": pet_mode, "pet_rescue_day": pet_rescue_day, "shroom": shroom, "meat": meat, "hide": hide, "jerky": jerky, "smoked": smoked, "leather": leather, "toxin": toxin, "rack": rack, "combo": combo, "planet_seed": planet_seed, "research_done": research_done, "ruins": ruins, "explored": explored_b64,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	reset()
	for k in d.get("skills", []):
		if SKILLS.has(k):
			skills[k] = true
	for k in d.get("fragments", []):
		if FRAGMENTS.has(k):
			fragments.append(k)
	energy = float(d.get("energy", 70.0))
	integrity = float(d.get("integrity", 100.0))
	scrap = int(d.get("scrap", 0))
	crystals = int(d.get("crystals", 0))
	for k in d.get("parts", []):
		parts.append(str(k))
	for k in d.get("monoliths", []):
		monoliths.append(int(k))
	for k in d.get("taken", []):
		taken.append(int(k))
	kills = int(d.get("kills", 0))
	hits_taken = int(d.get("hits_taken", 0))
	bonded = bool(d.get("bonded", false))
	wary = bool(d.get("wary", false))
	last_kill_day = int(d.get("last_kill_day", -99))
	recent_kills = int(d.get("recent_kills", 0))
	tod = float(d.get("tod", 0.08))
	day = int(d.get("day", 1))
	play_time = float(d.get("play_time", 0.0))
	player_pos = Vector2(float(d.get("px", 0.0)), float(d.get("py", 0.0)))
	for k in d.get("flags", []):
		flags[str(k)] = true
	water = int(d.get("water", 0))
	herbs = int(d.get("herbs", 0))
	stone = int(d.get("stone", 0))
	for k in d.get("built", []):
		if STRUCTS.has(k):
			built.append(str(k))
	for k in d.get("relays", []):
		relays.append(int(k))
	message = str(d.get("message", ""))
	stock["still"] = float(d.get("stock_still", 0.0))
	stock["garden"] = float(d.get("stock_garden", 0.0))
	for k in d.get("known", []):
		if RESEARCH.has(k):
			known.append(str(k))
	research_id = str(d.get("research_id", ""))
	if not RESEARCH.has(research_id):
		research_id = ""
	research_t = float(d.get("research_t", 0.0))
	research_paused = {}
	var rp: Variant = d.get("research_paused", {})
	if typeof(rp) == TYPE_DICTIONARY:
		for k in rp:
			if RESEARCH.has(str(k)) and not known.has(str(k)):
				research_paused[str(k)] = float(rp[k])
	oil = int(d.get("oil", 0))
	fruit = int(d.get("fruit", 0))
	pickle = int(d.get("pickle", 0))
	dug = {}
	felled = {}
	var dg2: Variant = d.get("dug", {})
	if typeof(dg2) == TYPE_DICTIONARY:
		for k in dg2:
			dug[str(k)] = int(dg2[k])
	milk = int(d.get("milk", 0))
	dirt = int(d.get("dirt", 0))
	ore = int(d.get("ore", 0))
	sample = int(d.get("sample", 0))
	thorn = int(d.get("thorn", 0))
	wood = int(d.get("wood", 0))
	quartz = int(d.get("quartz", 0))
	tunelit = int(d.get("tunelit", 0))
	var fl2: Variant = d.get("felled", {})
	if typeof(fl2) == TYPE_DICTIONARY:
		for k in fl2:
			felled[str(k)] = int(fl2[k])
	uranite = int(d.get("uranite", 0))
	levit = int(d.get("levit", 0))
	ruby = int(d.get("ruby", 0))
	iso_pref = bool(d.get("iso_pref", true))
	cam3d = int(d.get("cam3d", 0))
	compass_globe = bool(d.get("compass_globe", false))
	remote = {}
	var rm: Variant = d.get("remote", {})
	if typeof(rm) == TYPE_DICTIONARY and rm.has("t"):
		remote = {"t": float(rm["t"]), "home": int(rm.get("home", 0)), "reg": int(rm.get("reg", 0)), "job": str(rm.get("job", "gather")), "bi": int(rm.get("bi", 0))}
	arrival = {}
	var ar: Variant = d.get("arrival", {})
	if typeof(ar) == TYPE_DICTIONARY and ar.has("job"):
		arrival = {"region": int(ar.get("region", 0)), "job": str(ar["job"]), "t": float(ar.get("t", 0.0))}
	iso_rot = posmod(int(d.get("iso_rot", 0)), 8)
	livestock = []
	for lk in d.get("livestock", []):
		livestock.append(str(lk))
	spirit = int(d.get("spirit", 0))
	oil_t = float(d.get("oil_t", 0.0))
	explored_b64 = str(d.get("explored", ""))
	bank = float(d.get("bank", 0.0))
	silk = int(d.get("silk", 0))
	var md: Variant = d.get("maint", {})
	if typeof(md) == TYPE_DICTIONARY:
		for k in md:
			maint[str(k)] = int(md[k])
	for k in d.get("broken", []):
		broken.append(str(k))
	var td: Variant = d.get("tune", {})
	if typeof(td) == TYPE_DICTIONARY:
		for k in td:
			var arr: Array = td[k]
			if RESEARCH.has(k) and arr.size() == 2:
				tune[str(k)] = [int(arr[0]), int(arr[1])]
	research_dec = int(d.get("research_dec", 0))
	next_disaster = int(d.get("next_disaster", 0))
	shroom = int(d.get("shroom", 0))
	pet_xp = int(d.get("pet_xp", 0))
	region = int(d.get("region", 0))
	var bp: Variant = d.get("blueprint", {})
	blueprint = bp if typeof(bp) == TYPE_DICTIONARY else {}
	var rg: Variant = d.get("regions", {})
	regions = rg if typeof(rg) == TYPE_DICTIONARY else {}
	brothers = []
	for k in d.get("brothers", []):
		if JOBS.has(k):
			brothers.append(str(k))
	founded = bool(d.get("founded", region == 0))
	pet_mode = str(d.get("pet_mode", "follow"))
	pet_rescue_day = int(d.get("pet_rescue_day", 0))
	meat = int(d.get("meat", 0))
	hide = int(d.get("hide", 0))
	jerky = int(d.get("jerky", 0))
	smoked = int(d.get("smoked", 0))
	leather = int(d.get("leather", 0))
	toxin = int(d.get("toxin", 0))
	var rk: Variant = d.get("rack", {})
	if typeof(rk) == TYPE_DICTIONARY:
		rack = {"meat": int(rk.get("meat", 0)), "hide": int(rk.get("hide", 0)), "t": float(rk.get("t", 0.0))}
	combo = []
	for k in d.get("combo", ["hit"]):
		if MOVES.has(k):
			combo.append(str(k))
	if combo.is_empty():
		combo = ["hit"]
	planet_seed = int(d.get("planet_seed", 7))
	research_done = bool(d.get("research_done", false)) and research_id != ""
	var xd: Variant = d.get("xp", {})
	if typeof(xd) == TYPE_DICTIONARY:
		for k in xd:
			if DOMAINS.has(k):
				xp[str(k)] = int(xd[k])
	for k in d.get("ruins", []):
		ruins.append(str(k))
	loaded = true
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# --- sterowanie: klawiatura, pad, (dotyk w touch.gd) ---
func _setup_input() -> void:
	_act("mv_l", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_act("mv_r", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_act("mv_u", [KEY_W, KEY_UP], [], JOY_AXIS_LEFT_Y, -1.0)
	_act("mv_d", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_act("interact", [KEY_E], [JOY_BUTTON_A])
	_act("dash", [KEY_SPACE], [JOY_BUTTON_B])
	_act("attack", [KEY_X], [JOY_BUTTON_X])
	_act("crystal", [KEY_F], [JOY_BUTTON_Y])
	_act("scan", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_act("repair", [KEY_R], [JOY_BUTTON_RIGHT_SHOULDER])
	_act("map", [KEY_M], [JOY_BUTTON_GUIDE])
	_act("throw", [KEY_Z], [JOY_BUTTON_RIGHT_STICK])
	_act("tips", [KEY_T], [])
	_act("mist", [KEY_V], [])
	_act("view", [KEY_B], [])
	_act("mind", [KEY_N], [])
	_act("rot_l", [KEY_COMMA], [])
	_act("rot_r", [KEY_PERIOD], [])
	_act("dig", [KEY_K], [])
	_act("dirt", [KEY_L], [])
	_act("jump", [KEY_J], [JOY_BUTTON_PADDLE1])
	_act("pet", [KEY_C], [JOY_BUTTON_DPAD_UP])
	_act("oil", [KEY_G], [JOY_BUTTON_LEFT_STICK])
	_act("journal", [KEY_TAB], [JOY_BUTTON_BACK])
	_act("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_act("accept", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E], [JOY_BUTTON_A])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)


func _act(action: String, keys: Array, buttons: Array = [], axis: int = -1, axis_value: float = 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)
	if axis >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = axis
		m.axis_value = axis_value
		InputMap.action_add_event(action, m)
