extends RefCounted
## Ikony interfejsu (pixel-art 8x8 z tablic tekstu) i "pismo obrazkowe":
## napis z ikon, klawiszy i liczb, bez słów w żadnym języku.
##
## Znaczniki w napisie, oddzielane spacjami:
##   #nazwa   ikona            @E      klawisz
##   +3/2     liczba zielona   !1/3    liczba czerwona
##   cokolwiek innego (liczby, %) rysowane zwykłym tekstem

const PAL := {
	"y": Color("#ffd35a"), "o": Color("#ffb04a"), "a": Color("#ff9a3a"), "r": Color("#e0504a"),
	"g": Color("#6fd06a"), "m": Color("#7dffd0"), "c": Color("#49e0d0"), "t": Color("#2b5a55"),
	"b": Color("#2f6f9a"), "l": Color("#6fb4dc"), "p": Color("#b08aff"), "w": Color("#f2f5f7"),
	"s": Color("#b8c2cc"), "d": Color("#59616c"), "k": Color("#1b1b26"), "v": Color("#8a8496"),
	"n": Color("#8a5a3a"), "e": Color("#e8c9a8"),
}

const ALIAS := {"eyes": "scan", "visor2": "visor", "harvestdrone": "drone", "harvestswarm": "drone", "lab": "flask", "solar": "sun", "repair": "wrench", "filter": "water", "herbal": "herb", "relay": "mast", "method": "flask", "purge": "skull", "bond": "hand", "crystals": "crystal", "herbs": "herb", "tanning": "leather", "converter": "jerky", "glue": "resin", "patch": "stone", "weld": "crystal", "regen": "shield", "enriched": "fire", "smoked": "jerky", "toxblade": "toxin", "steamarmor": "armor", "collar": "pestka", "livearmor": "shield", "alembic": "still", "detergent": "spirit", "preserve": "spirit", "scope": "scan", "observatory": "planet", "skymap": "signal", "cultures": "pickle", "scent": "pickle", "stinkjar": "pickle", "pen": "house", "shearing": "silk", "bow": "sling", "volley": "sling", "reflex": "sling", "sentry": "scan", "dronefab": "drone", "guarddrone": "drone", "strikedrone": "drone", "mist": "spirit", "rope": "silk", "pack": "hide", "storage": "house", "meshvest": "shield", "survival": "moon", "milking": "milk", "dig": "build", "shaft": "build", "geology": "crystal", "diesel": "fire", "cradle": "face", "visor": "scan", "biosphere": "garden", "thermophile": "vent", "ventmoss": "herb", "biogas": "fire", "rockeater": "stone", "geoheat": "vent", "doublejump": "dash", "jetpack": "fire", "autocollect": "house", "autocraft": "wrench", "autoqueue": "flask", "selfcheck": "scan", "doubt": "question", "rewrite": "journal", "transfer": "face", "remote": "signal", "sampling": "sample", "crossbreed": "sample", "breeding": "sample", "symbiont": "sample", "glowherb": "shroom", "seedless": "fruit", "packbeast": "hide", "crystalsnail": "crystal", "silkworm": "silk", "pestka2": "pestka", "minerals": "ore", "reactor": "uranite", "irradiate": "uranite", "glowrod": "uranite", "levplate": "levit", "floatpack": "levit", "antigrav": "levit", "laser": "ruby", "prism": "ruby", "dronelaser": "ruby"}

const ART := {
	"energy": ["...ss...", ".ssssss.", ".s..y.s.", ".s.yy.s.", ".syyyys.", ".s.yy.s.", ".s.y..s.", ".ssssss."],
	"bank": ["...ss...", ".ssssss.", ".slllls.", ".slllls.", ".slllls.", ".slllls.", ".slllls.", ".ssssss."],
	"shield": [".cccccc.", "cccccccc", "ccwccccc", "ccwccccc", "cccccccc", ".cccccc.", "..cccc..", "...cc..."],
	"scrap": ["..s..s..", ".ssssss.", "sssddsss", ".sd..ds.", ".sd..ds.", "sssddsss", ".ssssss.", "..s..s.."],
	"crystal": ["...ll...", "..lwll..", ".lwlllc.", ".lwlllc.", ".llllcc.", "..llcc..", "..lcc...", "...c...."],
	"part": [".d.d.d..", "ooooooo.", "okkkkko.", "ok.y.ko.", "ok.y.ko.", "okkkkko.", "ooooooo.", ".d.d.d.."],
	"water": ["...l....", "...ll...", "..lll...", "..llll..", ".lwllll.", ".lwlllb.", ".llllbb.", "..lbbb.."],
	"herb": ["..r..r..", ".rr.rr..", ".rrrr.r.", "..rr.rr.", "...g.r..", "..gg....", "...g....", "...g...."],
	"stone": ["........", "..vvv...", ".vssvvv.", "vvsvvvvv", "vvvvvvdv", "vvvvvddv", ".dddddd.", "........"],
	"silk": ["w..w..w.", ".w.w.w..", "..www...", "wwwmwww.", "..www...", ".w.w.w..", "w..w..w.", "........"],
	"oil": ["..dddd..", "...ss...", "..syys..", ".syyyys.", ".syyoys.", ".syooys.", ".syyyys.", "..ssss.."],
	"sun": ["y..y..y.", ".y.y.y..", "..yyy...", "yyyyyyy.", "..yyy...", ".y.y.y..", "y..y..y.", "........"],
	"moon": ["..www...", ".ww.....", "ww......", "ww......", "ww......", ".ww..w..", "..wwww..", "........"],
	"signal": ["l.....l.", ".l.o.l..", "..ooo...", "...o....", "...s....", "..sss...", ".s.s.s..", "s..s..s."],
	"house": ["...o....", "..ooo...", ".ooooo..", "ooooooo.", ".sssss..", ".sksss..", ".sksss..", "........"],
	"wrench": [".ss.....", "s..s....", "s.ss....", ".sss....", "...ss...", "....ss..", ".....ss.", "......ss"],
	"flask": ["..sss...", "...s....", "...s....", "..sms...", "..smms..", ".smmmms.", ".smmmms.", "..ssss.."],
	"clock": ["..www...", ".w.k.w..", "w..k..w.", "w..kk.w.", "w.....w.", ".w...w..", "..www...", "........"],
	"check": ["........", ".......g", "......gg", ".....gg.", "g...gg..", "gg.gg...", ".ggg....", "..g....."],
	"x": ["r.....r.", ".r...r..", "..r.r...", "...r....", "..r.r...", ".r...r..", "r.....r.", "........"],
	"lock": ["..sss...", ".s...s..", ".s...s..", "yyyyyyy.", "yyykyyy.", "yyykyyy.", "yyyyyyy.", "........"],
	"hourglass": ["ooooooo.", ".o...o..", "..oyo...", "...o....", "..o.o...", ".o.y.o..", "ooooooo.", "........"],
	"pause": [".ww.ww..", ".ww.ww..", ".ww.ww..", ".ww.ww..", ".ww.ww..", ".ww.ww..", "........", "........"],
	"play": [".g......", ".ggg....", ".ggggg..", ".ggggggg", ".ggggg..", ".ggg....", ".g......", "........"],
	"cont": ["w.g.....", "w.ggg...", "w.ggggg.", "w.gggggg", "w.ggggg.", "w.ggg...", "w.g.....", "........"],
	"fast": ["g...g...", "gg..gg..", "ggg.ggg.", "gggggggg", "ggg.ggg.", "gg..gg..", "g...g...", "........"],
	"exit": ["ddddd...", "d...d...", "d...d.r.", "d..rrrrr", "d...d.r.", "d...d...", "ddddd...", "........"],
	"back": ["........", "..w.....", ".ww.....", "wwwwwww.", ".ww...w.", "..w...w.", "....www.", "........"],
	"arrow": ["........", "....w...", ".....w..", "wwwwwww.", ".....w..", "....w...", "........", "........"],
	"off": ["...r....", "..r.r...", ".r.r.r..", "r..r..r.", "r.....r.", ".r...r..", "..rrr...", "........"],
	"question": [".dddd...", "d....d..", "....d...", "...d....", "..d.....", "........", "..d.....", "........"],
	"capsule": ["..ssss..", ".sllls..", ".slkls..", "ssssssss", "sdsssdss", "ssssssss", ".o....o.", "........"],
	"ark": ["........", "...ss...", "..ssss..", "sssssssl", "sssssssl", "..ssss..", "...oo...", "........"],
	"mast": ["...l....", "..ooo...", "...s....", "...s....", "..sss...", "..s.s...", ".s...s..", "s.....s."],
	"hill": ["...a....", "...aa...", "...d....", "..vvv...", ".vvvvv..", "vvvvvvv.", "vvvvvvvv", "........"],
	"flag": [".w......", ".woo....", ".wooo...", ".woo....", ".w......", ".w......", ".w......", "ddd....."],
	"monolith": ["..pp....", ".kkkk...", ".kpkk...", ".kkpk...", ".kpkk...", ".kkpk...", ".kkkk...", "dddddd.."],
	"vent": ["...r....", "..rr....", "..rar...", ".raar...", ".rayar..", ".rayyr..", "..rrr...", "dddddd.."],
	"pestka": [".o.o....", ".ooo..y.", "okooooyy", "ooooooo.", ".omomo..", ".n.n.n..", "........", "........"],
	"journal": [".pppppp.", ".pwwwwp.", ".pw..wp.", ".pwwwwp.", ".pw..wp.", ".pwwwwp.", ".pppppp.", "........"],
	"frag": ["p.p.p.p.", "ppppppp.", "pkkkkkp.", "pkpppkp.", "pkpppkp.", "pkkkkkp.", "ppppppp.", "p.p.p.p."],
	"map": ["s..ss..s", "ssssssss", "stsslsss", "sstslsss", "sssrssss", "sstsslss", "ssssssss", "s..ss..s"],
	"dash": ["c...c...", ".c...c..", "..c...c.", "...c...c", "..c...c.", ".c...c..", "c...c...", "........"],
	"strike": ["........", ".eeee...", "eeeeee..", "eekeke..", "eeeeee..", ".eeee...", "..ss....", "..ss...."],
	"scan": ["........", "..cccc..", ".c....c.", "c..ww..c", "c..ww..c", ".c....c.", "..cccc..", "........"],
	"decode": ["p.p.pp..", "........", "pp..p.p.", "........", "p.ppp...", "........", ".pp.p.p.", "........"],
	"hand": ["..e.e...", "e.e.e.e.", "e.e.e.e.", "eeeeeee.", "eeeeeee.", ".eeeee..", "..eee...", "........"],
	"quartz": ["...w....", "..wlw...", ".wlwlw..", ".lwlwl.w", "..lwl.wl", "...l.wlw", "......l.", "........"],
	"tunelit": ["...pp...", "..pwwp..", ".pw..wp.", "pw.pp.wp", "pw.pp.wp", ".pw..wp.", "..pwwp..", "...pp..."],
	"glass": ["..llll..", "..l..l..", "..l..l..", ".l....l.", "l.wwww.l", "lwwwwwwl", "lwwwwwwl", ".llllll."],
	"optics": ["........", ".dd..dd.", "dlld.lld", "dlwddwld", "dlld.lld", ".dd..dd.", "........", "........"],
	"warp": ["p......p", "pp....pp", "p.pwwp.p", "p.w..w.p", "p.w..w.p", "p.pwwp.p", "pp....pp", "p......p"],
	"wood": ["........", ".nnnnnn.", "ennnnnne", "ennnnnne", ".nnnnnn.", "..nnnnnn", ".ennnnne", "..nnnnnn"],
	"axe": ["..sss...", ".sssnn..", ".ss.nn..", "....nn..", "....nn..", "....nn..", "....nn..", "....nn.."],
	"carpentry": ["nnnnnnnn", "eeeeeeee", "........", "nnnnnnnn", "eeeeeeee", "........", "..d..d..", "..d..d.."],
	"ladder": [".n....n.", ".nnnnnn.", ".n....n.", ".nnnnnn.", ".n....n.", ".nnnnnn.", ".n....n.", ".n....n."],
	"pitprops": ["nnnnnnnn", "nnnnnnnn", ".n....n.", ".n.kk.n.", ".n.kk.n.", ".n.kk.n.", ".n.kk.n.", "dn.kk.nd"],
	"nursery": ["...g....", "..ggg...", ".ggggg..", "..ggg...", "...n....", "...n..g.", "..bbbbb.", "..bbbbb."],
	"build": [".vvvvv..", ".vvvvv..", "...n....", "...n....", "...n....", "...n....", "...n....", "........"],
	"skull": [".wwwww..", "wwwwwww.", "wkkwkkw.", "wkkwkkw.", "wwwkwww.", ".wwwww..", ".wkwkw..", "........"],
	"leaf": ["....gg..", "..gggg..", ".ggwgg..", ".gwggg..", "ggwggg..", "gwggg...", "nggg....", "n......."],
	"parasol": [".rrrrrr.", "rrrrrrrr", "r..w...r", "...w....", "...w....", "...w....", "..ww....", "........"],
	"panels": ["bbbbbbbb", "bbmbbmbb", "bbbbbbbb", "bbmbbmbb", "bbbbbbbb", "...d....", "..ddd...", "........"],
	"resin": ["..aaa...", ".aayaa..", ".ayyaa..", ".aaaaa..", "..aaa...", "...a....", "........", "........"],
	"armor": [".llllll.", "lwwlllll", "lwllllll", "llllllll", "llllllll", ".llllll.", "..llll..", "...ll..."],
	"incense": ["..s.....", "...s....", "..s.....", "...s....", "..s.....", "...r....", "...n....", "..nnn..."],
	"spark": ["...y....", "..yy....", ".yyy....", "yyyyyy..", "...yyy..", "...yy...", "...y....", "........"],
	"blade": [".......s", "......ss", ".....ss.", "....ss..", "n..ss...", ".nss....", ".nn.....", "n..n...."],
	"acidblade": [".......g", "......gg", ".....gg.", "....gg..", "n..gg...", ".ngg....", ".nn.....", "n..n...."],
	"still": ["..dddd..", "..dlld..", "..dlld.d", "..dlldd.", "..dddd..", "..d..d.l", "..d..d..", "........"],
	"garden": ["r.r.r.r.", "g.g.g.g.", "nnnnnnnn", "r.r.r.r.", "g.g.g.g.", "nnnnnnnn", "........", "........"],
	"shelter": ["...s....", "..sss...", ".sssss..", "sssssss.", ".vkkkv..", ".vkkkv..", ".vkkkv..", "........"],
	"dryer": ["ssssssss", "s.r.r.rs", "s.r.r.rs", "s......s", "s.r.r.rs", "s.r.r.rs", "s......s", "........"],
	"cooler": ["..llll..", ".l....l.", "l..ww..l", "l.wllw.l", "l.wllw.l", "l..ww..l", ".l....l.", "..llll.."],
	"hydro": ["..r.r...", "..g.g...", "..g.g...", "llllllll", "lbbbbbbl", "lbbbbbbl", ".llllll.", "........"],
	"steam": ["..w..w..", ".w..w...", "..w..w..", "dddddddd", "dssssssd", "dsooossd", "dddddddd", ".d....d."],
	"moss": ["........", "..m.m...", ".mmmmm..", "mmgmmgm.", "mgmmmmg.", ".mmgmm..", "..mmm...", "........"],
	"cell": ["...ss...", ".pppppp.", ".plpplp.", ".pppppp.", ".plpplp.", ".pppppp.", ".plpplp.", ".pppppp."],
	"lens": [".llll...", "lwwlll..", "lwlllll.", "lllllll.", ".lllll..", "..ll.dd.", ".....ddd", "......dd"],
	"resonator": ["p..p..p.", ".p.p.p..", "..ppp...", "pppwppp.", "..ppp...", ".p.p.p..", "p..p..p.", "........"],
	"whistle": ["........", "....o...", "oooooo.w", "oooooo..", "oo..oo.w", "oooooo..", "........", "........"],
	"herd": ["........", ".pp..pp.", "pppppppp", "pkppkppp", ".pp..pp.", "...pp...", "..pppp..", "..pkpp.."],
	"lamp": ["...y....", "..yoy...", "..yoy...", "...y....", "..dddd..", ".dyyyyd.", ".dyyyyd.", "..dddd.."],
	"sling": ["n.....n.", ".n...n..", "..n.n...", "..nvn...", ".nvvvn..", ".nvvvn..", "..nnn...", "........"],
	"net": ["w.w.w.w.", ".w.w.w.w", "w.w.w.w.", ".w.w.w.w", "w.w.w.w.", ".w.w.w.w", "w.w.w.w.", "........"],
	"drone": ["ss....ss", ".d....d.", "..dssd..", "..scls..", "..sccs..", "..dssd..", ".d....d.", "ss....ss"],
	"thorn": [".......w", "......wg", ".....gg.", "..w.gg..", "...gg...", "..gg.w..", ".gg.....", "gg......"],
	"sample": ["...ss...", "...ss...", "..swws..", "..sggs..", "..sggs..", "..sgms..", "..sggs..", "...ss..."],
	"ore": ["........", "..ddd...", ".dsddd..", "ddddsdd.", "dsddddd.", "ddddddd.", ".ddsdd..", "........"],
	"uranite": ["........", "..ggg...", ".gyggd..", "gggggyg.", "gygggdg.", "ggdgggg.", ".gggyg..", "........"],
	"levit": ["..l.....", "..lll...", ".llwll..", "lllllwl.", ".lwlll..", "..lll...", "........", "...cc..."],
	"ruby": ["...rr...", "..rwrr..", ".rrrrwr.", "rrwrrrrr", ".rrrrrr.", "..rrrr..", "...rr...", "........"],
	"dirt": ["........", "...nn...", "..nnnn..", ".nnennn.", ".nnnnen.", "nnnnnnnn", "nnennnnn", "........"],
	"milk": ["..ssss..", "..s..s..", ".ssssss.", ".swwwws.", ".swwwws.", ".swwwws.", ".swwwws.", ".ssssss."],
	"pickle": ["..dddd..", "..ssss..", ".sggggs.", ".sgwggs.", ".sggygs.", ".sgggws.", ".sggggs.", "..ssss.."],
	"fruit": ["....gg..", "...g....", ".pp.pp..", "pppppwp.", "pppppppp", ".pppppp.", "..pppp..", "........"],
	"spirit": ["...dd...", "...ss...", "..swws..", ".swllws.", ".sllwls.", ".slllls.", ".slllls.", "..ssss.."],
	"shroom": ["..mmmm..", ".mmwmmm.", "mmmmmwmm", "mmmmmmmm", "...ss...", "...ss...", "..sss...", "........"],
	"tree": ["..pppp..", ".pppppp.", "pppmpppp", "pppppmpp", ".pppppp.", "...nn...", "...nn...", "..nnnn.."],
	"camp": ["...s....", "..sss...", ".ss.ss..", "ss...ss.", "s.....s.", "sssssss.", "...o....", "..ooo..."],
	"rain": [".sssss..", "sssssss.", "sssssss.", ".sssss..", "l..l..l.", ".l..l..l", "l..l..l.", "........"],
	"slimak": ["........", "...l.c..", "..lcll..", ".llllc..", "eeeeee.e", "eeeeeeee", ".eeeeee.", "........"],
	"balm": ["........", "..dddd..", ".dggggd.", ".dgwggd.", ".dggggd.", ".dggggd.", "..dddd..", "........"],
	"bait": ["r.r.....", ".r..r...", "r.r..r..", "..rrr...", ".rrrrr..", ".rrgrr..", "..rrr...", "........"],
	"meat": ["........", "..rrr...", ".rrwrr..", ".rrrrrw.", ".rrrrww.", "..rrr.w.", "......ww", "........"],
	"hide": [".n....n.", "nnnnnnnn", ".nnennn.", ".nnnnnn.", ".nnnenn.", "nnnnnnnn", ".n....n.", "........"],
	"jerky": ["........", "nn......", ".nrn....", "..nrnn..", "...nrrn.", "....nnrn", "......nn", "........"],
	"leather": ["........", ".nnnnnn.", ".nooonn.", ".nonnon.", ".noooon.", ".nnnnnn.", "..n..n..", "........"],
	"toxin": ["...ss...", "...gg...", "..gggg..", ".gggggg.", ".ggkgkg.", ".gggggg.", "..gkkg..", "...gg..."],
	"mill": ["...nn...", "..ssss..", ".svvvvs.", "nnnnnnnn", ".svvvvs.", ".ssssss.", "..dddd.y", "..dddd.y"],
	"forge": ["..oyo...", "...o....", "dddddddd", ".dddddd.", "...dd...", "..dddd..", ".dddddd.", "........"],
	"cut": [".......s", "......s.", ".....s..", "r...s...", ".r.s....", "..r.....", ".r.r....", "r...r..."],
	"push": ["........", "w...w...", ".w...w..", "..w...w.", ".w...w..", "w...w...", "........", "........"],
	"leap": ["..ccc...", ".c...c..", "c.....c.", "......c.", ".....ccc", "......c.", "........", "eee....."],
	"fire": ["...r....", "..rr....", "..rar...", ".raar.r.", ".rayarr.", ".rayyar.", "..ryyr..", "...rr..."],
	"x2": ["........", "y.y.yyy.", "y.y...y.", ".y..yyy.", "y.y.y...", "y.y.yyy.", "........", "........"],
	"planet": ["..tttt..", ".ttcctt.", "ttccttct", "tcctttct", "ttttcctt", "tctccttt", ".tttttt.", "..tttt.."],
	"noa": ["cccccccc", "c......c", "c.c..c.c", "c......c", "c.cccc.c", "c......c", "cccccccc", "........"],
	"face": ["..kkkk..", ".kkkkkk.", ".keeeee.", ".ekeeke.", ".eeeeee.", "..eeee..", ".wwccww.", "wwwccwww"],
	"walk": ["...w....", "..www...", "...w....", "w..w..w.", "wwwwwww.", "w..w..w.", "..www...", "...w...."],
}


# Ikony narysowane ręcznie w siatce 16x16 (najczęściej widziane).
const ART16 := {
	"energy": ["......dddd......", "....dddddddd....", "...dssssssssd...", "...dskkkkkksd...", "...dskkkyyksd...", "...dskkyyyksd...", "...dskyyykksd...", "...dsyyyyyksd...", "...dskkyyyysd...", "...dskkyyyksd...", "...dskyyykksd...", "...dskyykkksd...", "...dskykkkksd...", "...dskkkkkksd...", "...dssssssssd...", "....dddddddd...."],
	"shield": ["................", "..cccccccccccc..", ".ccccccccccccct.", ".cmmccccccccctt.", ".cmccccwwccccct.", ".ccccccwwccccct.", ".ccccwwwwwwccct.", ".ccccwwwwwwccct.", ".ccccccwwccccct.", "..cccccwwcccct..", "..ccccccccccct..", "...ccccccccct...", "....ccccccct....", ".....ccccct.....", "......ccct......", ".......ct......."],
	"scrap": ["......ssss......", ".ss...ssss...ss.", ".sss.ssssss.sss.", "..ssssssssssss..", "..sssddddddsss..", ".sssdd....ddsss.", "ssssd......dssss", "ssssd......dssss", "ssssd......dssss", "ssssd......dssss", ".sssdd....ddsss.", "..sssddddddsss..", "..ssssssssssss..", ".sss.ssssss.sss.", ".ss...ssss...ss.", "......ssss......"],
	"crystal": [".......ll.......", "......lwlc......", ".....lwwlcc.....", "....lwwllccc....", "...lwwlllcccc...", "...lwllllccccb..", "...lllllccccbb..", "...llllccccbbb..", "....lllcccbbb...", "....llcccbbbb...", ".....lcccbbb....", ".....cccbbbb....", "......ccbbb.....", "......cbbb......", ".......bb.......", "................"],
	"part": ["................", "..d..d..d..d....", "..d..d..d..d....", ".oooooooooooooo.", ".oyyyyyyyyyyyyo.", ".oykkkkkkkkkkyo.", ".oykccckkkkkkyo.", ".oykckckkyykkyo.", ".oykccckkyykkyo.", ".oykkkkkkkkkkyo.", ".oykkyykkkckkyo.", ".oykkkkkkkkkkyo.", ".oyyyyyyyyyyyyo.", ".oooooooooooooo.", "..d..d..d..d....", "..d..d..d..d...."],
	"water": [".......l........", ".......ll.......", "......lll.......", "......llll......", ".....lllll......", ".....llllll.....", "....lllllllb....", "...lwllllllbb...", "...lwwlllllbb...", "..lwwlllllllbb..", "..lwllllllllbb..", "..llllllllllbb..", "..lllllllllbbb..", "...lllllllbbb...", "....llbbbbbb....", "......bbbb......"],
	"herb": ["....rr....rr....", "...rrrr..rrrr...", "...rrarr.rrar...", "....rrrr.rrr....", ".rr..rrgrr......", "rrrr..ggg..rr...", "rrar...g..rrrr..", ".rrrg..g.grrar..", "..rrgg.g.ggrr...", ".....ggggg......", ".......gg.......", ".......gg.......", "......ggg.......", "......gg........", ".....nggn.......", "....nnnnnn......"],
	"stone": ["................", "................", ".....vvvvv......", "...vvvsssvvv....", "..vvssssvvvvv...", ".vvsssvvvvvvvv..", ".vssvvvvvvvvvvv.", "vvsvvvvvvvdvvvv.", "vvvvvvvvvddvvvvd", "vvvvvvdvvvvvvvdd", "vvvvvddvvvvvvddd", ".vvvvvvvvvvvdddd", ".vvvvvvvvvddddd.", "..dddddddddddd..", "....dddddddd....", "................"],
	"silk": ["w......ww......w", ".w.....ww.....w.", "..w...wwww...w..", "...w.w.ww.w.w...", "....ww.ww.ww....", "...w.wwwwww.w...", "..w.w.wmmw.w.w..", "wwwwwwmmmmwwwwww", "wwwwwwmmmmwwwwww", "..w.w.wmmw.w.w..", "...w.wwwwww.w...", "....ww.ww.ww....", "...w.w.ww.w.w...", "..w...wwww...w..", ".w.....ww.....w.", "w......ww......w"],
	"oil": ["......dddd......", "......dnnd......", ".......ss.......", "......ssss......", ".....ssyyss.....", "....ssyyyyss....", "...ssyywyyyss...", "...syywyyyyys...", "..ssyywyyyyoss..", "..syyyyyyyyoos..", "..syyyyyyyooos..", "..syyyyyyoooos..", "..ssyyyyooooss..", "...ssyyooooss...", "....ssssssss....", "................"],
	"meat": ["................", "......rrrrr.....", "....rrrrrrrr....", "...rrrarrrrrr...", "..rrraarrrrrrr..", "..rrrarrrrrrrr..", "..rrrrrrrrrrrn..", "..rrrrrrrrrrnn..", "...rrrrrrrrnn...", "....rrrrrrnn....", ".....nnnnnww....", "..........www...", "...........www..", "..........wwwww.", "..........ww.ww.", "................"],
	"hide": ["nn............nn", "nnn..........nnn", ".nnnnnnnnnnnnnn.", "..nnnoonnnnnnn..", "..nnoonnnnennn..", "..nnnnnnnnnnnn..", ".nnnnnnennnnnnn.", ".nnnnnnnnnnonnn.", ".nnnennnnnoonnn.", "..nnnnnnnnnnnn..", "..nnnnnnnnnnnn..", "..nnnnennnnnnn..", ".nnnnnnnnnnnnnn.", "nnn..........nnn", "nn............nn", "................"],
	"toxin": [".....dddddd.....", "......dnnd......", "......dggd......", "......dggd......", ".....ddggdd.....", "....dggggggd....", "...dggggggggd...", "..dggwwggwwggd..", "..dggwkggkwggd..", "..dggggggggggd..", "..dgggggkggggd..", "..dggggggggggd..", "..dggkgkgkgggd..", "...dggggggggd...", "....dddddddd....", "................"],
	"signal": [".l............l.", "l..l........l..l", "l.l..l....l..l.l", "l.l.l..oo..l.l.l", "l.l.l.oooo.l.l.l", "l.l..l.oo.l..l.l", "l..l...ss...l..l", ".l.....ss.....l.", ".......ss.......", "......ssss......", "......s..s......", ".....ss..ss.....", ".....s....s.....", "....ss....ss....", "...ss......ss...", "..ssssssssssss.."],
	"house": [".......oo.......", "......oooo...dd.", ".....oooooo..dd.", "....oooooooo.dd.", "...oooooooooodd.", "..oooooooooooo..", ".oooooooooooooo.", "oooooooooooooooo", "..ssssssssssss..", "..sslllsssssss..", "..sslllssnnnss..", "..sslllssnnnss..", "..sssssssnnnss..", "..sssssssnynss..", "..sssssssnnnss..", "..ssssssssssss.."],
	"flask": [".....ssssss.....", "......s..s......", "......s..s......", "......s..s......", "......s..s......", ".....s....s.....", "....s......s....", "....smmmmmms....", "...smmwmmmmms...", "...smmmmmwmms...", "..smmmmmmmmmms..", "..smmwmmmmmmms..", "..smmmmmmmwmms..", "..smmmmmmmmmms..", "...ssssssssss...", "................"],
}

static var _grid_cache: Dictionary = {}
static var _tex_cache: Dictionary = {}
const PixUp = preload("res://scripts/pix.gd")
# Gdy track jest włączone, każda narysowana ikona zapisuje swój prostokąt:
# interfejs pokazuje potem podpis tej, nad którą jest kursor.
static var track := false
static var hot: Array = []


static func has_icon(id: String) -> bool:
	return ART.has(ALIAS.get(id, id))


static func _scale2x(rows: Array) -> Array:
	## Powiększenie 8x8 do 16x16 z wygładzaniem skosów (algorytm Scale2x).
	var out: Array = []
	for y in 8:
		var top := ""
		var bot := ""
		for x in 8:
			var p: String = rows[y][x]
			var a: String = rows[y - 1][x] if y > 0 else "."
			var b: String = rows[y][x + 1] if x < 7 else "."
			var c: String = rows[y][x - 1] if x > 0 else "."
			var d: String = rows[y + 1][x] if y < 7 else "."
			var e0 := p
			var e1 := p
			var e2 := p
			var e3 := p
			if c == a and c != d and a != b:
				e0 = a
			if a == b and a != c and b != d:
				e1 = b
			if d == c and d != b and c != a:
				e2 = c
			if b == d and b != a and d != c:
				e3 = d
			top += e0 + e1
			bot += e2 + e3
		out.append(top)
		out.append(bot)
	return out


static func _grid(key: String) -> Array:
	if _grid_cache.has(key):
		return _grid_cache[key]
	var g: Array = ART16[key] if ART16.has(key) else _scale2x(ART[key])
	_grid_cache[key] = g
	return g


static func icon(ci: CanvasItem, id: String, pos: Vector2, px: float = 1.0, a: float = 1.0, swap: Dictionary = {}) -> void:
	## Ikona zajmuje 8*px na 8*px; rysowana jest z siatki 16x16, z ciemnym
	## konturem i lekkim cieniowaniem (jaśniejsza góra, ciemniejszy dół).
	var key: String = ALIAS.get(id, id)
	if not ART.has(key) and not ART16.has(key):
		key = "question"
	if track:
		hot.append([Rect2(pos, Vector2(8.0 * px, 8.0 * px)), id])
	# Ikona jest malowana raz do tekstury (18x18: siatka 16x16 plus kontur),
	# a potem rysowana jednym wywołaniem. Rysowanie jej prostokąt po
	# prostokącie co klatkę było głównym kosztem całej gry.
	# hi: podwojona rozdzielczość grafiki (włącza się razem z widokiem izometrycznym)
	var hi: bool = Game.iso()
	var ck: String = (key if swap.is_empty() else "%s|%d" % [key, swap.hash()]) + ("|h" if hi else "")
	var tex: Texture2D = _tex_cache.get(ck)
	if tex == null:
		tex = _bake(key, swap, hi)
		_tex_cache[ck] = tex
	var q := px * 0.5
	ci.draw_texture_rect(tex, Rect2(pos.x - q, pos.y - q, 18.0 * q, 18.0 * q), false, Color(1, 1, 1, a))


static func _bake(key: String, swap: Dictionary, hi: bool) -> Texture2D:
	var g := _grid(key)
	if hi:
		g = PixUp._up(g)
	var n: int = g.size()
	var bd: int = n / 16
	var shade := not ART16.has(key)
	var img := Image.create(n + bd * 2, n + bd * 2, false, Image.FORMAT_RGBA8)
	var oc := Color(0.04, 0.05, 0.09, 0.85)
	var blank := ".".repeat(n)
	for y in n:
		var row: String = g[y]
		for x in n:
			if row[x] != ".":
				img.fill_rect(Rect2i(x, y, 1 + bd * 2, 1 + bd * 2), oc)
	for y in n:
		var row2: String = g[y]
		var up: String = g[y - bd] if y >= bd else blank
		var dn: String = g[y + bd] if y < n - bd else blank
		for x in n:
			var ch: String = row2[x]
			if ch == ".":
				continue
			var col: Color = swap.get(ch, PAL[ch])
			if shade:
				if up[x] == ".":
					col = col.lightened(0.22)
				elif dn[x] == ".":
					col = col.darkened(0.22)
			col.a = 1.0
			img.set_pixel(x + bd, y + bd, col)
	return ImageTexture.create_from_image(img)


static func _key_w(font: Font, label: String, fs: int) -> float:
	if label == "SPC":
		return 26.0
	if label == "UD" or label == "ENT":
		return 13.0
	return maxf(11.0, font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs - 1).x + 6.0)


static func rich_w(font: Font, s: String, fs: int = 8, px: float = 1.0) -> float:
	var w := 0.0
	for tok in s.split(" ", false):
		if tok.begins_with("#"):
			w += 8.0 * px + 3.0
		elif tok.begins_with("@"):
			w += _key_w(font, tok.substr(1), fs) + 3.0
		else:
			var txt := tok
			if tok.begins_with("+") or tok.begins_with("!"):
				txt = tok.substr(1)
			w += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0
	return maxf(0.0, w - 3.0)


static func rich(ci: CanvasItem, font: Font, pos: Vector2, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0, col: Color = Color(0.9, 0.93, 0.97)) -> void:
	## pos: lewy górny róg wiersza o wysokości 8*px
	var x := pos.x
	var h := 8.0 * px
	var base := pos.y + h * 0.5 + fs * 0.36
	for tok in s.split(" ", false):
		if tok.begins_with("#"):
			icon(ci, tok.substr(1), Vector2(x, pos.y), px, a)
			x += h + 3.0
		elif tok.begins_with("@"):
			var label := tok.substr(1)
			var kw := _key_w(font, label, fs)
			var kh := maxf(h, 10.0)
			var ky := pos.y + (h - kh) * 0.5
			ci.draw_rect(Rect2(x, ky, kw, kh), Color(0.16, 0.19, 0.25, a))
			ci.draw_rect(Rect2(x, ky + kh - 2.0, kw, 2.0), Color(0.08, 0.1, 0.14, a))
			ci.draw_rect(Rect2(x, ky, kw, kh), Color(0.55, 0.62, 0.72, a), false, 1.0)
			var kc := Color(0.95, 0.97, 1.0, a)
			if label == "SPC":
				ci.draw_rect(Rect2(x + 6.0, ky + kh - 5.0, kw - 12.0, 1.0), kc)
			elif label == "UD":
				var cx := x + kw * 0.5
				ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, ky + 1.5), Vector2(cx + 3, ky + 4.5), Vector2(cx - 3, ky + 4.5)]), kc)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(cx, ky + kh - 2.0), Vector2(cx + 3, ky + kh - 5.0), Vector2(cx - 3, ky + kh - 5.0)]), kc)
			elif label == "ENT":
				ci.draw_line(Vector2(x + kw - 4.0, ky + 2.5), Vector2(x + kw - 4.0, ky + 6.0), kc, 1.0)
				ci.draw_line(Vector2(x + kw - 4.0, ky + 6.0), Vector2(x + 3.0, ky + 6.0), kc, 1.0)
				ci.draw_colored_polygon(PackedVector2Array([Vector2(x + 2.0, ky + 6.0), Vector2(x + 5.0, ky + 3.5), Vector2(x + 5.0, ky + 8.5)]), kc)
			else:
				ci.draw_string(font, Vector2(x, ky + kh * 0.5 + (fs - 1) * 0.34), label, HORIZONTAL_ALIGNMENT_CENTER, kw, fs - 1, kc)
			x += kw + 3.0
		else:
			var txt := tok
			var c := col
			if tok.begins_with("+"):
				txt = tok.substr(1)
				c = Color("#6fd06a")
			elif tok.begins_with("!"):
				txt = tok.substr(1)
				c = Color("#ff6a5a")
			c.a = a
			ci.draw_string(font, Vector2(x + 1, base + 1), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.7 * a))
			ci.draw_string(font, Vector2(x, base), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
			x += font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 4.0


static func rich_c(ci: CanvasItem, font: Font, center_x: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	rich(ci, font, Vector2(center_x - rich_w(font, s, fs, px) * 0.5, y), s, fs, px, a)


static func rich_r(ci: CanvasItem, font: Font, right_x: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	rich(ci, font, Vector2(right_x - rich_w(font, s, fs, px), y), s, fs, px, a)
