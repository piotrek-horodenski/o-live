# Oliwpedia: kompendium wiedzy o grze O-LIVE, generowane z danych gry.
#
#   Godot ... -- --autotest --dump --out=<katalog>     zapisuje game_data.json
#   python3 tools/gen_wiki.py <katalog>/game_data.json docs/oliwpedia/index.html
#
# Wszystko poza trzema słownikami poniżej (ACTIONS, MODES, SOURCES) pochodzi
# wprost z plików gry, więc strona nie rozjeżdża się z kodem.
import io, json, os, re, sys

src = sys.argv[1]
dst = sys.argv[2]
d = json.load(io.open(src, encoding='utf-8'))

here = os.path.dirname(os.path.abspath(__file__))
scr = io.open(os.path.join(here, '..', 'scripts', 'screens.gd'), encoding='utf-8').read()
m = re.search(r'"(\d+\.\d+)", HORIZONTAL_ALIGNMENT_RIGHT', scr)
d['version'] = m.group(1) if m else '?'

# Co robi klawisz (opis pisany ręcznie; same klawisze pochodzą z gry).
d['actions'] = {
    "mv_u": "ruch w górę", "mv_d": "ruch w dół", "mv_l": "ruch w lewo", "mv_r": "ruch w prawo",
    "interact": "użyj, podnieś, zbuduj, rozmawiaj", "dash": "zryw (unik)", "attack": "cios; z Siekierą także rąbanie drzewa",
    "throw": "rzut z procy albo strzał", "crystal": "rozładuj kryształ w siebie (energia)", "scan": "skan okolicy",
    "repair": "naprawa poszycia złomem", "oil": "nasmaruj stawy oliwą", "pet": "polecenie dla Reksia",
    "mist": "mgiełka uspokajająca (spirytus i kiszonka)", "view": "przełącz widok: z góry albo izometryczny (po Wizorze)",
    "rot_l": "obróć widok w lewo o 45 stopni (także Ctrl ze strzałką)", "rot_r": "obróć widok w prawo o 45 stopni (także Ctrl ze strzałką)",
    "jump": "skok (w widoku izometrycznym)", "dig": "kop: zdejmij warstwę ziemi", "dirt": "połóż niesioną ziemię",
    "mind": "łącze umysłów: lista braci", "map": "mapa", "journal": "dziennik", "tips": "opisy ikon na ekranie",
    "pause": "pauza i wyjście z gry", "accept": "zatwierdź w menu",
}
# Jak zachowuje się stworzenie (opis pisany ręcznie; nazwy trybów pochodzą z gry).
d['modes'] = {
    "night": "aktywne nocą", "hunter": "łowca: tropi i atakuje", "passive": "łagodne, nie atakuje",
    "swoop": "atakuje z powietrza, nalotem", "ambush": "czai się w zasadzce", "skittish": "płochliwe, ucieka",
}
# Skąd się bierze zasób (opis pisany ręcznie; łupy ze stworzeń dopisują się same).
d['sources'] = {
    "scrap": "Leży na ziemi, najwięcej przy wrakach. Pod ziemią jest go dużo więcej.",
    "crystals": "Leżą na ziemi; ślimaki zostawiają okruchy. Pod ziemią jest ich dużo więcej.",
    "stone": "Leży na ziemi. Przy kopaniu czasem trafia się w gruzie.",
    "herbs": "Rośnie na ziemi i odrasta. Ogród rodzi je sam.",
    "water": "Ze stawu (po Filtrze) i z destylatora.",
    "oil": "Wyciskana w młynie oliwnym: 2 ziela na porcję. Odkrycie Oliwa daje jedną porcję na próbę.",
    "fruit": "Kwaśnice z krzaków; odrastają.",
    "quartz": "Z kopania tam, gdzie był piasek: co drugie kopnięcie.",
    "tunelit": "Z kopania co najmniej cztery warstwy w głąb, po Mineralogii. Rzadki.",
    "wood": "Ze ściętych drzew (Siekiera). Drzewo odrasta po 3 dniach, ze Szkółką leśną po 1.",
    "dirt": "Z kopania; niesiesz najwyżej 3 porcje.",
    "thorn": "Z żywopłotu obronnego.",
    "milk": "Z dojenia zwierząt w zagrodzie.",
    "ore": "Z kopania, po Mineralogii.", "uranite": "Z kopania, po Mineralogii; głębiej częściej.",
    "levit": "Z kopania na głębokości co najmniej 2 warstw, po Mineralogii.",
    "ruby": "Z kopania na głębokości co najmniej 3 warstw, po Mineralogii.",
    "jerky": "Z suszarni: mięso po wysuszeniu.", "smoked": "Z suszarni z kadzidłem: mięso wędzone.",
    "shroom": "Nocne grzyby; pod ziemią rosną cały czas.",
    "silk": "Z pajęczyn (ruiny, błoto, zarośla), ze strzyżenia rogaczy w zagrodzie i z jedwabników.",
    "meat": "Z upolowanych stworzeń.", "hide": "Z upolowanych stworzeń.", "toxin": "Z cierniaków i bagników.",
    "spirit": "Z destylacji owoców (Alembik).", "pickle": "Z kiszenia przy ogrodzie (Kiszonki).", "leather": "Ze skóry, w suszarni.",
}

# Czy zasób wraca sam (opis pisany ręcznie, sprawdzony w kodzie gry).
#   "tak": odrasta albo przybywa bez końca; "nie": zapas w okolicy jest skończony;
#   "wytwarzany": powstaje z innych zasobów.
d['renew'] = {
    "herbs": ["tak", "Odrasta w tym samym miejscu po 2 do 4 minut. Ogród rodzi je sam."],
    "fruit": ["tak", "Krzak owocuje ponownie po 2 do 3,5 minuty."],
    "shroom": ["tak", "Grzyb wyrasta ponownie po 4 do 7 minut (widać go tylko nocą)."],
    "silk": ["tak", "Pająki przędą nową pajęczynę w tym samym miejscu po 5 do 8 minut. Do tego wełna ze strzyżenia i jedwabniki."],
    "wood": ["tak", "Drzewo odrasta z pniaka po 3 dniach, ze Szkółką leśną po 1 dniu."],
    "water": ["tak", "Staw się nie wyczerpuje, destylator zbiera wodę sam."],
    "milk": ["tak", "Raz dziennie od zwierząt w zagrodzie."],
    "sample": ["tak", "Raz dziennie od każdego zwierzęcia i przy każdym źródle; z roślin przy zbiorze."],
    "thorn": ["tak", "Żywopłot rodzi kolce na bieżąco."],
    "meat": ["tak", "Stworzenia zasiedlają okolicę od nowa przy każdym wejściu do niej."],
    "hide": ["tak", "Stworzenia zasiedlają okolicę od nowa przy każdym wejściu do niej."],
    "toxin": ["tak", "Stworzenia zasiedlają okolicę od nowa przy każdym wejściu do niej."],
    "scrap": ["nie", "To, co leży w okolicy, nie wraca. Więcej jest w innych okolicach i pod ziemią; bracia zbieracze donoszą po sztuce."],
    "crystals": ["nie", "Leżące kryształy nie wracają. Stałe źródło to ślimaki w zagrodzie (okruchy raz dziennie) i ślimak kryształowy."],
    "stone": ["nie", "Leżące kamienie nie wracają. Kopanie czasem odsłania nowe."],
    "ore": ["nie", "Tylko z kopania; wykop się nie odnawia."],
    "quartz": ["nie", "Tylko z kopania w piasku; wykop się nie odnawia."],
    "tunelit": ["nie", "Tylko z głębokiego kopania; wykop się nie odnawia."],
    "uranite": ["nie", "Tylko z kopania; wykop się nie odnawia."],
    "levit": ["nie", "Tylko z kopania; wykop się nie odnawia."],
    "ruby": ["nie", "Tylko z kopania; wykop się nie odnawia."],
    "dirt": ["wytwarzany", "Tyle, ile wykopiesz; odłożona wraca do ziemi."],
    "oil": ["wytwarzany", "Z ziela, w młynie oliwnym."],
    "spirit": ["wytwarzany", "Z owoców, przez destylację."],
    "pickle": ["wytwarzany", "Z kiszenia przy ogrodzie."],
    "jerky": ["wytwarzany", "Z mięsa, w suszarni."],
    "smoked": ["wytwarzany", "Z mięsa, w suszarni z kadzidłem."],
    "leather": ["wytwarzany", "Ze skóry, w suszarni."],
}

HTML = r'''<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Oliwpedia</title>
<style>
/* Układ: lista działów po lewej, hasła po prawej. Ten sam ciemny świat co w grze. */
:root{
  --bg:#0a0d17; --panel:#111626; --panel2:#171d31; --line:#252d44;
  --ink:#e9eef6; --muted:#8e99ad; --accent:#49e0d0; --warm:#ffb04a; --bad:#ff6a5a; --good:#6fd06a;
  --display:"Pixelify Sans","Trebuchet MS",sans-serif;
  --body:"IBM Plex Sans","Segoe UI",system-ui,sans-serif;
  color-scheme:dark;
}
*{box-sizing:border-box}
html,body{margin:0}
body{background:var(--bg);color:var(--ink);font-family:var(--body);font-size:16px;line-height:1.5}
a{color:var(--accent);text-decoration:none}
a:hover{text-decoration:underline}
.wrap{max-width:1240px;margin:0 auto;padding:24px 20px 80px}
header h1{font-family:var(--display);font-weight:700;font-size:2.1rem;letter-spacing:.02em;margin:0 0 4px}
header p{color:var(--muted);margin:0;max-width:72ch}
.bar{position:sticky;top:0;z-index:5;background:var(--bg);padding:14px 0 10px;border-bottom:1px solid var(--line);margin-bottom:18px}
#q{width:100%;font:400 1rem var(--body);padding:10px 14px;border-radius:6px;border:1px solid var(--line);background:var(--panel);color:var(--ink)}
#q:focus{outline:2px solid var(--accent);outline-offset:1px}
.layout{display:grid;grid-template-columns:210px minmax(0,1fr);gap:26px;align-items:start}
nav{position:sticky;top:76px;display:flex;flex-direction:column;gap:2px}
nav button{font:500 .92rem var(--body);text-align:left;padding:7px 10px;border-radius:5px;border:1px solid transparent;background:none;color:var(--ink);cursor:pointer;display:flex;justify-content:space-between;gap:8px}
nav button:hover{background:var(--panel)}
nav button[aria-pressed="true"]{background:var(--panel2);border-color:var(--line);color:var(--accent)}
nav button span{color:var(--muted);font-variant-numeric:tabular-nums}
h2{font-family:var(--display);font-weight:700;font-size:1.4rem;margin:0 0 4px;color:var(--accent)}
.lead{color:var(--muted);margin:0 0 16px;max-width:72ch}
.entry{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:14px 16px;margin-bottom:10px;display:grid;grid-template-columns:auto minmax(0,1fr);gap:14px;scroll-margin-top:90px}
.entry.hit{border-color:var(--warm)}
.entry h3{font-family:var(--display);font-weight:500;font-size:1.15rem;margin:0;display:flex;flex-wrap:wrap;gap:8px;align-items:baseline}
.entry h3 code{font:400 .74rem ui-monospace,Consolas,monospace;color:var(--muted)}
.tag{font:500 .72rem var(--body);padding:2px 8px;border-radius:999px;border:1px solid var(--line);color:var(--muted)}
.entry p{margin:6px 0 0;max-width:78ch}
dl{display:grid;grid-template-columns:max-content minmax(0,1fr);gap:4px 14px;margin:8px 0 0;font-size:.92rem}
dt{color:var(--muted)}
dd{margin:0}
canvas.ic{image-rendering:pixelated;flex:none}
.cost{display:flex;flex-wrap:wrap;gap:4px 12px}
.cost span{display:inline-flex;align-items:center;gap:4px}
.links{display:flex;flex-wrap:wrap;gap:4px 10px}
.links a{display:inline-flex;align-items:center;gap:4px}
.story{white-space:pre-line}
table{width:100%;border-collapse:collapse;font-size:.92rem}
th,td{text-align:left;padding:8px 10px;border-bottom:1px solid var(--line);vertical-align:top}
th{color:var(--muted);font-weight:500}
kbd{font:500 .8rem ui-monospace,Consolas,monospace;padding:2px 7px;border:1px solid var(--line);border-bottom-width:2px;border-radius:4px;background:var(--panel2);margin-right:4px;white-space:nowrap}
.empty{color:var(--muted);padding:24px 0}
@media (max-width:780px){.layout{grid-template-columns:1fr}nav{position:static;flex-direction:row;flex-wrap:wrap}.entry{grid-template-columns:1fr}}
</style>
</head>
<body>
<div class="wrap">
<header>
  <h1>Oliwpedia</h1>
  <p id="sub"></p>
</header>
<div class="bar"><input id="q" type="search" placeholder="Szukaj: nazwa, opis albo identyfikator z kodu…" aria-label="Szukaj w Oliwpedii"></div>
<div class="layout">
  <nav id="nav" aria-label="Działy"></nav>
  <main id="main"></main>
</div>
</div>

<script>
const D = __DATA__;
const $ = (s, r=document) => r.querySelector(s);
const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };

/* ---- ikony: ta sama sztuka co w grze (8x8 powiększane algorytmem Scale2x albo ręczne 16x16) */
function grid(id){
  const key = D.alias[id] || id;
  if (D.art16[key]) return {g: D.art16[key], shade:false};
  const r = D.art[key]; if (!r) return null; const out = [];
  for (let y=0;y<8;y++){ let top='', bot='';
    for (let x=0;x<8;x++){ const p=r[y][x], a=y>0?r[y-1][x]:'.', b=x<7?r[y][x+1]:'.', c=x>0?r[y][x-1]:'.', d=y<7?r[y+1][x]:'.';
      let e0=p,e1=p,e2=p,e3=p;
      if (c==a&&c!=d&&a!=b) e0=a; if (a==b&&a!=c&&b!=d) e1=b; if (d==c&&d!=b&&c!=a) e2=c; if (b==d&&b!=a&&d!=c) e3=d;
      top+=e0+e1; bot+=e2+e3; }
    out.push(top,bot); }
  return {g:out, shade:true};
}
function shadeCol(hex, k){ const n=parseInt(hex.slice(1),16); let r=n>>16,g=(n>>8)&255,b=n&255;
  if (k>0){r+= (255-r)*k; g+=(255-g)*k; b+=(255-b)*k;} else {r*=1+k; g*=1+k; b*=1+k;}
  return `rgb(${r|0},${g|0},${b|0})`; }
function hasIcon(id){ return !!grid(id); }
function icon(id, size){
  const c = el('canvas','ic'); const q = Math.max(1, Math.round(size/16)); const pad = q;
  c.width = c.height = 16*q + pad*2; c.style.width = c.style.height = (16*q+pad*2)+'px';
  const gg = grid(id) || grid('question'); if (!gg) return c;
  const x = c.getContext('2d'), {g, shade} = gg;
  x.fillStyle = 'rgba(8,10,18,.9)';
  for (let yy=0;yy<16;yy++) for (let xx=0;xx<16;xx++) if (g[yy][xx] != '.') x.fillRect(pad+xx*q-q, pad+yy*q-q, q*3, q*3);
  for (let yy=0;yy<16;yy++) for (let xx=0;xx<16;xx++){ const ch=g[yy][xx]; if (ch=='.') continue;
    let col = D.pal[ch] || '#ff00ff';
    if (shade){ if (yy==0 || g[yy-1][xx]=='.') col = shadeCol(col,.22); else if (yy==15 || g[yy+1][xx]=='.') col = shadeCol(col,-.22); }
    x.fillStyle = col; x.fillRect(pad+xx*q, pad+yy*q, q, q); }
  return c;
}

/* ---- hasła */
const CATS = [
  ['research','Odkrycia','Wszystko, co da się zbadać w pracowni. Koszt i czas są takie same jak w grze.'],
  ['res','Zasoby','Co się zbiera i wytwarza: skąd się bierze i na co idzie. „Idzie na” wynika z kosztów w grze.'],
  ['struct','Konstrukcje','Budowle osady: koszt, działanie i przegląd.'],
  ['skill','Umiejętności','Odruchy ciała, które budzą się same, gdy sytuacja ich wymaga.'],
  ['creature','Stworzenia','Mieszkańcy planety: liczby wprost z gry.'],
  ['move','Walka','Ruchy, z których w zbrojowni składa się własny atak.'],
  ['pet','Reksio','Poziomy zaufania i polecenia.'],
  ['job','Bracia','Zajęcia braci złożonych w kolebce.'],
  ['world','Świat','Okolice, podróże, zioła i liczby rządzące dobą.'],
  ['keys','Sterowanie','Klawisze wprost z mapy sterowania gry oraz lista „więcej” na telefonie.'],
  ['story','Fabuła','Fragmenty pamięci i zakończenia. Uwaga: pełne spoilery.'],
  ['lore','Wiedza','Wpisy dziennika odsłaniane w miarę poznawania świata.'],
  ['lines','Kwestie','Co android mówi sam do siebie.'],
  ['icons','Ikony','Opisy ikon pokazywane w grze po najechaniu albo klawiszem T.'],
];
const E = [];   // wszystkie hasła
const byKey = {};
function add(cat, id, name, ic, build, text){
  const e = {cat, id, name, ic, build, text: (name+' '+id+' '+(text||'')).toLowerCase()};
  E.push(e); byKey[cat+'-'+id] = e; return e;
}
const resName = k => D.res[k] || k;
function link(cat, id, label){
  const a = el('a'); a.href = '#'+cat+'-'+id;
  const e = byKey[cat+'-'+id];
  if (e && e.ic && hasIcon(e.ic)) a.append(icon(e.ic, 16));
  a.append(document.createTextNode(label || (e ? e.name : id)));
  return a;
}
function links(list){ const w = el('div','links'); for (const [c,i,l] of list) w.append(link(c,i,l)); return w; }
function costEl(cost){ const w = el('div','cost');
  for (const k in cost){ const s = el('span'); s.append(icon(k,16)); const a = link('res', k, cost[k]+' × '+resName(k)); a.firstChild && a.firstChild.tagName=='CANVAS' && a.firstChild.remove(); s.append(a); w.append(s); }
  return w; }
function row(dl, k, v){ if (v == null || v === '') return; dl.append(el('dt',null,k)); const dd = el('dd'); if (typeof v == 'string' || typeof v == 'number') dd.textContent = v; else dd.append(v); dl.append(dd); }
const secs = t => { const m = Math.floor(t/60), s = Math.round(t%60); return (m? m+' min ':'') + (s? s+' s':'') || '0 s'; };

/* zasoby: na co idą (z kosztów w grze) */
const uses = {};
const use = (k, cat, id, what) => { (uses[k] = uses[k] || []).push([cat, id, what]); };
for (const id of D.order){ const r = D.research[id]; for (const k in r.cost) use(k,'research',id); }
for (const id in D.structs){ for (const k in D.structs[id].cost) use(k,'struct',id); }
for (const id in D.maint){ for (const k in (D.maint[id].cost||{})) use(k,'struct',id, D.structs[id] ? D.structs[id].name+' (przegląd)' : id); }
for (const id of D.move_order){ const mv = D.moves[id]; if (mv.use) use(mv.use,'move',id); }
for (const k in D.brother_cost) use(k,'job','_brother','złożenie brata');
for (const k in D.colony_cost) use(k,'world','_colony','założenie kolonii');
for (const k in D.travel_cost) use(k,'world','_travel','podróż między okolicami');
const drops = {};
for (const id in D.kinds){ for (const k in D.kinds[id].drops) (drops[k] = drops[k] || []).push(id); }

/* odkrycia */
const leads = {};
for (const id of D.order){ const r = D.research[id]; for (const q of ['req','req2','req3']) if (r[q]) (leads[r[q]] = leads[r[q]] || []).push(id); }
for (const id of D.order){ const r = D.research[id];
  add('research', id, r.name, id, (box) => {
    box.querySelector('h3').append(el('span','tag',r.path));
    box.append(el('p',null,r.info));
    const dl = el('dl');
    row(dl,'Koszt', costEl(r.cost)); row(dl,'Czas badania', secs(r.time));
    const rq = ['req','req2','req3'].filter(q => r[q]).map(q => ['research', r[q]]);
    row(dl,'Wymaga', rq.length ? links(rq) : 'nic, dostępne od początku');
    if (leads[id]) row(dl,'Prowadzi do', links(leads[id].map(x => ['research', x])));
    const tw = D.tune_words[id]; if (tw) row(dl,'Dostrajanie', tw[0]+'  albo  '+tw[1]);
    box.append(dl);
  }, r.info+' '+r.path);
}
/* zasoby */
const resIds = Object.keys(D.res);
for (const k of resIds){
  add('res', k, resName(k), k, (box) => {
    if (D.icon_names[k]) box.append(el('p',null,D.icon_names[k]));
    const dl = el('dl');
    let srcTxt = D.sources[k] || '';
    row(dl,'Skąd', srcTxt);
    const rn = D.renew[k];
    if (rn){ const w = el('span'); const b = el('span','tag',rn[0]=='tak' ? 'odnawialny' : (rn[0]=='nie' ? 'nieodnawialny' : 'wytwarzany')); b.style.color = rn[0]=='tak' ? 'var(--good)' : (rn[0]=='nie' ? 'var(--bad)' : 'var(--warm)'); b.style.borderColor = 'currentColor'; b.style.marginRight = '8px'; w.append(b, document.createTextNode(rn[1])); row(dl,'Odnawialność', w); }
    if (drops[k]) row(dl,'Łup ze stworzeń', links(drops[k].map(c => ['creature', c, c+' ('+D.kinds[c].drops[k]+')'])));
    if (uses[k]) row(dl,'Idzie na', links(uses[k].map(([c,i,l]) => [c,i,l])));
    box.append(dl);
  }, (D.icon_names[k]||'')+' '+(D.sources[k]||'')+' '+(D.renew[k] ? (D.renew[k][0]=='tak' ? 'odnawialny ' : D.renew[k][0]=='nie' ? 'nieodnawialny ' : 'wytwarzany ')+D.renew[k][1] : ''));
}
/* konstrukcje */
for (const id in D.structs){ const s = D.structs[id], m = D.maint[id];
  add('struct', id, s.name, id, (box) => {
    box.append(el('p',null,s.info.charAt(0).toUpperCase()+s.info.slice(1)+'.'));
    const dl = el('dl'); row(dl,'Koszt budowy', costEl(s.cost));
    if (m){ row(dl,'Przegląd', costEl(m.cost)); row(dl,'Co się psuje', m.what); row(dl,'Po naprawie', '„'+m.done+'”'); }
    box.append(dl);
  }, s.info);
}
/* umiejętności */
for (const id of D.skill_order){ const s = D.skills[id];
  add('skill', id, s.name.charAt(0)+s.name.slice(1).toLowerCase(), D.skill_icon[id]||id, (box) => {
    box.append(el('p',null,s.desc));
    const dl = el('dl'); row(dl,'Podpowiedź w grze', s.hint); row(dl,'Głos Łóżka', '„'+s.noa+'”');
    if (s.frag && D.fragments[s.frag]) row(dl,'Fragment pamięci', links([['story', s.frag]]));
    box.append(dl);
  }, s.desc+' '+s.hint);
}
/* stworzenia */
for (const id in D.kinds){ const c = D.kinds[id];
  add('creature', id, id.charAt(0).toUpperCase()+id.slice(1), id, (box) => {
    const dl = el('dl');
    row(dl,'Wytrzymałość', c.hp+' trafień'); row(dl,'Szybkość', c.speed); row(dl,'Obrażenia', c.dmg ? c.dmg : 'nie rani');
    row(dl,'Zachowanie', D.modes[c.mode] || c.mode);
    row(dl,'Łup', costEl(c.drops));
    if (D.livestock_gives[id]) row(dl,'W zagrodzie daje', D.livestock_gives[id]);
    if (D.lore[id]) row(dl,'Wiedza', links([['lore', id, 'wpisy dziennika']]));
    box.append(dl);
  }, (D.modes[c.mode]||'')+' '+Object.keys(c.drops).map(resName).join(' '));
}
/* walka */
for (const id of D.move_order){ const mv = D.moves[id];
  add('move', id, mv.name, mv.icon, (box) => {
    box.append(el('p',null,mv.info));
    const dl = el('dl');
    const need = mv.need; let nt = 'zawsze dostępny';
    if (need.startsWith('k:')) nt = links([['research', need.slice(2)]]);
    else if (need.startsWith('s:')) nt = links([['skill', need.slice(2)]]);
    else if (need.startsWith('r:')) nt = links([['res', need.slice(2), 'trzeba mieć: '+resName(need.slice(2))]]);
    row(dl,'Dostępny', nt);
    if (mv.use) row(dl,'Zużywa', links([['res', mv.use, '1 × '+resName(mv.use)]]));
    box.append(dl);
  }, mv.info);
}
add('move','_combo','Długość ataku','forge',(box)=>{ box.append(el('p',null,'Własny atak składa się z najwyżej '+D.consts.combo_max+' ruchów. Układa się go w zbrojowni; kolejność ma znaczenie.')); },'zbrojownia kombinacja');
/* Reksio */
D.pet_perks.forEach((p, i) => add('pet','lvl'+(i+1),'Poziom '+(i+1),'pestka',(box)=>{ box.append(el('p',null,p)); const dl = el('dl'); row(dl,'Próg zaufania', D.pet_levels[i]+' punktów'); box.append(dl); }, p));
for (const id in D.pet_modes){ const pm = D.pet_modes[id]; add('pet', id, 'Polecenie: '+pm.name, pm.icon, (box)=>{ box.append(el('p',null,pm.info)); }, pm.info); }
/* bracia */
add('job','_brother','Złożenie brata','face',(box)=>{ box.append(el('p',null,'Braci składa się w kolebce. Najwyżej '+D.brother_max+' w jednej osadzie.')); const dl = el('dl'); row(dl,'Koszt', costEl(D.brother_cost)); box.append(dl); },'kolebka');
for (const id of D.job_order){ const j = D.jobs[id]; add('job', id, j.name.charAt(0).toUpperCase()+j.name.slice(1), j.icon, (box)=>{ box.append(el('p',null,j.info)); }, j.info); }
/* świat */
add('world','_day','Doba i liczby','sun',(box)=>{ const c = D.consts, dl = el('dl');
  row(dl,'Długość doby', secs(c.day_len)); row(dl,'Noszona woda', 'najwyżej '+c.water_cap+' porcji (bez ulepszeń)'); row(dl,'Niesiona ziemia', 'najwyżej '+c.dirt_max+' porcje');
  row(dl,'Zwierzęta w zagrodzie', 'najwyżej '+c.livestock_max); row(dl,'Przegląd konstrukcji', 'co '+c.maint_min+' do '+c.maint_max+' dni');
  row(dl,'Porcja oliwy działa', secs(c.oil_time)); row(dl,'Mgiełka działa', secs(c.mist_time)); box.append(dl); },'dzień noc czas');
add('world','_regions','Okolice','map',(box)=>{ box.append(el('p',null,'Poza kotliną domową są '+(D.region_count-1)+' okolice na powierzchni oraz podziemia pod kotliną, do których schodzi się szybem. Każda okolica losuje rodzaj terenu.')); const dl = el('dl'); row(dl,'Rodzaje terenu', Object.values(D.biome_names).join(', ')); box.append(dl); }, Object.values(D.biome_names).join(' '));
add('world','_travel','Podróż między okolicami','arrow',(box)=>{ const dl = el('dl'); row(dl,'Koszt', costEl(D.travel_cost)); box.append(dl); },'podróż');
add('world','_colony','Założenie kolonii','house',(box)=>{ box.append(el('p',null,'W nowej okolicy najpierw zakłada się osadę; dopiero potem pojawiają się znaczniki konstrukcji.')); const dl = el('dl'); row(dl,'Koszt', costEl(D.colony_cost)); box.append(dl); },'kolonia osada');
for (const id in D.herbs){ const h = D.herbs[id]; add('world','herb_'+id,'Ziele: '+h.name,'herb',(box)=>{ const dl = el('dl'); const sw = el('span'); sw.style.cssText='display:inline-block;width:14px;height:14px;border-radius:3px;vertical-align:-2px;margin-right:6px;background:'+h.col; const dd = el('span'); dd.append(sw, document.createTextNode(h.col)); row(dl,'Kolor', dd); const lk = id=='red' ? 'herb' : 'herb_'+id; if (D.lore[lk]) row(dl,'Wiedza', links([['lore', lk, 'wpisy dziennika']])); box.append(dl); }, h.name); }
for (const id in D.disaster_lines){ add('world','dis_'+id,'Katastrofa: '+id,'skull',(box)=>{ for (const l of D.disaster_lines[id]) box.append(el('p',null,'„'+l.replace('%s','[konstrukcja]')+'”')); }, D.disaster_lines[id].join(' ')); }
/* sterowanie */
add('keys','_keys','Klawiatura','scan',(box)=>{ const t = el('table'); t.innerHTML = '<thead><tr><th>Klawisz</th><th>Co robi</th><th>Akcja w kodzie</th></tr></thead>'; const tb = el('tbody');
  const order = Object.keys(D.actions).filter(a => D.keys[a]).concat(Object.keys(D.keys).filter(a => !D.actions[a]));
  for (const a of order){ const tr = el('tr'), k = el('td'); for (const key of D.keys[a]) k.append(el('kbd',null,key)); tr.append(k, el('td',null,D.actions[a]||'(brak opisu)'), el('td')); tr.lastChild.append(el('code',null,a)); tb.append(tr); }
  t.append(tb); box.append(t); }, Object.values(D.actions).join(' ')+' '+Object.values(D.keys).flat().join(' '));
add('keys','_touch','Telefon: lista „więcej”','hand',(box)=>{ box.append(el('p',null,'Krzyżak po lewej, cztery przyciski po prawej: użyj, cios, zryw (w widoku izometrycznym skok) i „więcej”. Widok obraca też gest dwóch palców skręcanych wokół siebie. Pozycje listy pojawiają się, gdy spełniony jest warunek.'));
  const t = el('table'); t.innerHTML = '<thead><tr><th></th><th>Pozycja</th><th>Akcja</th><th>Warunek</th></tr></thead>'; const tb = el('tbody');
  for (const [a, ic, label, cond] of D.touch_more){ const tr = el('tr'), i = el('td'); i.append(icon(ic,16)); const c = el('td');
    if (cond.startsWith('k:') && byKey['research-'+cond.slice(2)]) c.append(link('research', cond.slice(2)));
    else if (cond.startsWith('s:') && byKey['skill-'+cond.slice(2)]) c.append(link('skill', cond.slice(2)));
    else c.textContent = cond || 'zawsze';
    const ac = el('td'); ac.append(el('code',null,a)); tr.append(i, el('td',null,label), ac, c); tb.append(tr); }
  t.append(tb); box.append(t); }, D.touch_more.map(x => x[2]).join(' '));
/* fabuła */
for (const id of D.fragment_order){ const f = D.fragments[id]; if (!f) continue; add('story', id, f.title.charAt(0)+f.title.slice(1).toLowerCase(), 'journal', (box)=>{ box.append(el('p','story',f.text)); }, f.text); }
for (const id in D.endings){ const f = D.endings[id]; add('story','end_'+id,'Zakończenie: '+f.title.charAt(0)+f.title.slice(1).toLowerCase(),'planet',(box)=>{ box.append(el('p','story',f.text)); }, f.text); }
/* wiedza */
function cond(c){ if (!c) return 'od początku'; const p = c.split(':');
  if (p[0]=='x') return 'doświadczenie: '+p[1]+' '+p[2]; if (p[0]=='k') return 'odkrycie: '+((D.research[p[1]]||{}).name||p[1]); if (p[0]=='s') return 'umiejętność: '+p[1]; return c; }
for (const id in D.lore){ const l = D.lore[id]; add('lore', id, id, l.icon||id, (box)=>{ const t = el('table'), tb = el('tbody'); for (const [c, txt] of l.facts){ const tr = el('tr'); tr.append(el('td',null,txt), el('td',null,cond(c))); tr.lastChild.style.color='var(--muted)'; tb.append(tr); } t.append(tb); box.append(t); }, l.facts.map(f => f[1]).join(' ')); }
/* kwestie */
const lineList = (arr) => (box) => { for (const l of arr) box.append(el('p',null,'„'+(Array.isArray(l) ? l.join(' / ') : (typeof l == 'object' ? Object.values(l).join(' / ') : l))+'”')); };
add('lines','idle','Żarty z nudy','pause',lineList(D.idle), JSON.stringify(D.idle));
add('lines','doubts','Zwątpienie na głos','question',lineList(D.doubts), JSON.stringify(D.doubts));
/* ikony */
for (const k in D.icon_names){ add('icons', k, k, k, (box)=>{ box.append(el('p',null,D.icon_names[k])); }, D.icon_names[k]); }

/* ---- widok */
let cat = 'research';
const main = $('#main'), nav = $('#nav'), q = $('#q');
$('#sub').textContent = 'Kompendium wiedzy o grze O-LIVE, wersja '+D.version+'. '+E.length+' haseł, w tym '+D.order.length+' odkryć. Generowane z plików gry, więc liczby i opisy są takie same jak na ekranie.';
for (const [id, name] of CATS){ const b = el('button'); b.type='button'; b.dataset.cat = id; b.append(document.createTextNode(name), el('span',null,String(E.filter(e => e.cat==id).length))); b.onclick = () => { cat = id; q.value=''; history.replaceState(null,'','#'); render(); window.scrollTo(0,0); }; nav.append(b); }
function entryEl(e, showCat){
  const box = el('article','entry'); box.id = e.cat+'-'+e.id;
  const ic = el('div'); ic.append(icon(e.ic && hasIcon(e.ic) ? e.ic : 'question', 32));
  const body = el('div'); const h = el('h3'); h.append(document.createTextNode(e.name)); if (!e.id.startsWith('_')) h.append(el('code',null,e.id));
  if (showCat) h.append(el('span','tag',CATS.find(c => c[0]==e.cat)[1]));
  body.append(h); e.build(body); box.append(ic, body); return box;
}
function render(focus){
  const term = q.value.trim().toLowerCase();
  main.textContent = '';
  for (const b of nav.children) b.setAttribute('aria-pressed', String(!term && b.dataset.cat == cat));
  let list;
  if (term){ list = E.filter(e => e.text.includes(term)); main.append(el('h2',null,'Wyniki: '+list.length)); main.append(el('p','lead','Szukane w nazwach, opisach i identyfikatorach wszystkich działów.')); }
  else { const c = CATS.find(c => c[0]==cat); list = E.filter(e => e.cat==cat); main.append(el('h2',null,c[1])); main.append(el('p','lead',c[2])); }
  if (!list.length) main.append(el('p','empty','Nic nie pasuje.'));
  for (const e of list.slice(0, 400)) main.append(entryEl(e, !!term));
  if (focus){ const t = document.getElementById(focus); if (t){ t.classList.add('hit'); t.scrollIntoView({block:'start'}); } }
}
function fromHash(){ const k = decodeURIComponent(location.hash.slice(1)); const e = byKey[k]; if (!e){ render(); return; } cat = e.cat; q.value=''; render(k); }
q.addEventListener('input', () => render());
window.addEventListener('hashchange', fromHash);
fromHash();
</script>
</body>
</html>
'''

data = json.dumps(d, ensure_ascii=False).replace('</', '<\\/')
html = HTML.replace('__DATA__', data)
os.makedirs(os.path.dirname(dst), exist_ok=True)
io.open(dst, 'w', encoding='utf-8', newline='\n').write(html)
print('written', len(html))
