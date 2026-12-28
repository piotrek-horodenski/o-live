import io, json, os, sys
src = sys.argv[1]
dst = sys.argv[2]
d = json.load(io.open(src, encoding='utf-8'))

AXW = {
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
 "whistle": ["Pestka przynosi znaleziska częściej", "większa szansa na podwójne znalezisko"],
 "herd": ["skoczki grzeją mocniej", "szybciej poznajesz stworzenia"],
 "balm": ["maść naprawia więcej", "maść zużywa 1 ziele zamiast 2"],
 "bait": ["napastnik kicha dłużej", "przynęta działa częściej"],
 "tanning": ["+1 do noszonej wody", "noc zabiera mniej energii"],
 "converter": ["więcej energii z porcji mięsa", "spalona porcja naprawia też poszycie"],
 "glue": ["jeszcze rzadsze przeglądy", "katastrofy zdarzają się rzadziej"],
 "patch": ["łata naprawia więcej", "łata zużywa 1 kamień zamiast 2"],
 "weld": ["spoina naprawia więcej", "każda spoina oddaje też trochę energii"],
 "regen": ["szybsza samonaprawa na postoju", "samonaprawa działa też w ruchu"],
}
PATHW = {
 "CIAŁO": "Jak dłużej działać: energia, światło, nocne przetrwanie.",
 "WODA": "Co da się zrobić z wody: chłód, plon, para.",
 "ZIELE": "Zioła jako lekarstwo i obrona.",
 "ŁOWY": "Mięso i skóry: co zrobić z tym, co zostaje po polowaniu.",
 "OSŁONA": "Jak przetrwać spotkanie, nikogo nie zabijając.",
 "OSTRZE": "Jak zabijać skuteczniej. Zabójstwa budzą Oczyszczanie.",
 "TECHNIKA": "Kryształy i sygnał: pojemność, skan, moc nadajnika.",
 "WIĘŹ": "Widoczna dopiero, gdy Pestka ci zaufa.",
 "NAPRAWA": "Jak się naprawiać bez złomu: kamieniem, kryształem albo samoczynnie.",
}
TRIG = {
 "dash": "Pierwszy atak stworzenia albo wejście w kwas.",
 "strike": "Drugie trafienie przez stworzenie.",
 "solar": "Energia spada poniżej 45% za dnia.",
 "scan": "Pierwszy zmierzch.",
 "repair": "Dotknięcie kapsuły ze złomem albo niska integralność ze złomem przy sobie.",
 "decode": "Dotknięcie pierwszego kamienia ze znakami.",
 "bond": "Stanie spokojnie w pobliżu Pestki, aż sama podejdzie.",
 "filter": "Pierwsze nabranie wody ze stawu.",
 "herbal": "Trzecie zerwane ziele.",
 "build": "Podejście do znacznika osady z trzema kamieniami.",
 "relay": "Wejście na wzgórze po nadaniu wiadomości.",
 "map": "Pierwsze nadanie sygnału (początek drugiego etapu).",
 "method": "Woda, ziele i kamień przy sobie jednocześnie.",
 "purge": "Zabicie czterech stworzeń. Ukryta: nie widać jej w dzienniku, dopóki się nie obudzi.",
}
STAGES = [
 ["1. Kotlina", "jest", "Przebudzenie, trzy części nadajnika, pierwsza wiadomość."],
 ["2. Sygnał", "jest", "Maszty, osada, pracownia, zbrojownia, łowy. Kończy się odpowiedzią Arki."],
 ["3. Jedenaście lat", "jest", "Bracia, trzy nowe okolice, kolonie. Gracz sam decyduje, kiedy zobaczyć zakończenie."],
 ["4. Sieć kolonii", "plan", "Kolonie się specjalizują i wymieniają paczkami niesionymi przez braci-kurierów."],
 ["5. Głębia", "plan", "Jaskinie pod kotliną i źródło prądu, od którego rosną kryształy."],
 ["6. Morze", "plan", "Łódź, wyspy i „pusty ląd” obiecany Arce."],
 ["7. Niebo", "plan", "Balon albo szybowiec, mapa planety z góry, trzy księżyce."],
 ["8. Pierwszy sąsiad", "plan", "Lot do Gałązki-5: pierwszy inny świat i bot-handlarz."],
 ["9. Układ", "plan", "Pozostałe planety układu, każda z własnymi zasobami i zadaniami."],
 ["10. Prawda", "plan", "Wszyscy pamiętają ten sam wypadek. Wspólne śledztwo."],
 ["11. Sojusze", "plan", "Zaprogramowana, bezgraniczna lojalność między androidami."],
 ["12. Arka", "plan", "Przylot ludzi i ocena tego, co zastali."],
 ["13. Po Arce", "plan", "Kto rządzi planetą: ludzie, bracia czy świecące stworzenia."],
 ["14. Galaktyka", "plan", "Inne układy na serwerze; bohater sam wysyła zwiadowców."],
]
d["stages"] = STAGES
d["axw"] = d.get("tune_words", AXW)
d["pathw"] = PATHW
d["trig"] = TRIG
data = json.dumps(d, ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/')

html = r'''<!DOCTYPE html>
<html lang="pl">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>O-LIVE drzewo rozwoju</title>
<meta name="claude:search" content="Interaktywne drzewo rozwoju gry O-LIVE po polsku. Klikasz węzły badań, żeby zobaczyć koszt, czas, wymagania, działanie i dwa kierunki strojenia; układasz też próbną sekwencję ataku w zbrojowni. Ciemna strona w stylu retro z pikselowymi ikonami; zawiera też umiejętności pamięci mięśniowej, poziomy Pestki, konstrukcje osady, drugi rozdział z braćmi i koloniami oraz plan etapów. Drzewko technologii, tech tree, skill tree.">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans:wght@400;500;600&family=Pixelify+Sans:wght@500;700&display=swap" rel="stylesheet">
<style>
/* Układ: jeden ciemny świat jak w grze. Drzewo po lewej, opis wybranego węzła po prawej. */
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
.wrap{max-width:1180px;margin:0 auto;padding:28px 20px 64px}
header h1{font-family:var(--display);font-weight:700;font-size:2.1rem;letter-spacing:.02em;margin:0 0 6px;text-wrap:balance}
header p{color:var(--muted);margin:0;max-width:68ch}
h2{font-family:var(--display);font-weight:700;font-size:1.45rem;margin:44px 0 6px;color:var(--accent)}
h2+p{color:var(--muted);margin:0 0 16px;max-width:70ch}
h3{font-family:var(--display);font-weight:500;font-size:1.15rem;margin:0}
canvas.ic{image-rendering:pixelated;flex:none}
.chips{display:flex;flex-wrap:wrap;gap:8px;margin:14px 0}
.chip{font:500 .82rem var(--body);padding:5px 11px;border-radius:999px;border:1px solid var(--line);background:var(--panel);color:var(--ink);cursor:pointer;display:flex;align-items:center;gap:7px}
.chip i{width:10px;height:10px;border-radius:2px;display:block}
.chip[aria-pressed="true"]{border-color:var(--ink);background:var(--panel2)}
.chip:focus-visible,.node:focus-visible,.btn:focus-visible,.move:focus-visible{outline:2px solid var(--warm);outline-offset:2px}
.treegrid{display:grid;grid-template-columns:minmax(0,1.55fr) minmax(280px,1fr);gap:16px;align-items:start}
.viewport{position:relative;height:560px;overflow:hidden;background:
  radial-gradient(circle at 1px 1px,#27304a 1px,transparent 1.5px) 0 0/44px 31px, var(--panel);
  border:1px solid var(--line);border-radius:6px;touch-action:none;cursor:grab;user-select:none}
.viewport.drag{cursor:grabbing}
.world{position:absolute;left:0;top:0;transform-origin:0 0}
.world svg{position:absolute;left:0;top:0;overflow:visible;pointer-events:none}
.node{position:absolute;width:66px;margin:-33px 0 0 -33px;background:none;border:0;padding:0;color:var(--ink);cursor:pointer;display:flex;flex-direction:column;align-items:center;gap:5px;font:500 .72rem/1.15 var(--body)}
.node .box{width:54px;height:54px;display:grid;place-items:center;background:#0d1120;border:2px solid var(--c,#49e0d0);border-radius:4px}
.node.sel .box{box-shadow:0 0 0 3px var(--ink)}
.node.dim{opacity:.22}
.node span{width:104px;text-align:center;color:var(--c,#49e0d0)}
.hint{position:absolute;left:10px;bottom:8px;font-size:.75rem;color:var(--muted);background:#0a0d17cc;padding:3px 8px;border-radius:4px}
.recenter{position:absolute;right:10px;top:10px}
.btn{font:500 .8rem var(--body);background:var(--panel2);color:var(--ink);border:1px solid var(--line);border-radius:4px;padding:6px 10px;cursor:pointer}
.btn:hover{border-color:var(--muted)}
.detail{background:var(--panel);border:1px solid var(--line);border-top:3px solid var(--c,#49e0d0);border-radius:6px;padding:18px;min-height:560px}
.detail .top{display:flex;gap:14px;align-items:center;margin-bottom:10px}
.detail .path{font-size:.78rem;color:var(--c);text-transform:uppercase;letter-spacing:.08em}
.detail h3{font-size:1.5rem;font-weight:700}
.detail p{margin:10px 0}
dl{display:grid;grid-template-columns:auto 1fr;gap:8px 14px;margin:14px 0;font-size:.92rem}
dt{color:var(--muted)}
dd{margin:0}
.cost{display:flex;flex-wrap:wrap;gap:6px 14px}
.cost span{display:inline-flex;align-items:center;gap:6px;font-variant-numeric:tabular-nums}
.tune{border-top:1px solid var(--line);margin-top:14px;padding-top:12px;font-size:.92rem}
.tune b{font-weight:600}
.tune ul{margin:8px 0 0;padding-left:18px}
.muted{color:var(--muted)}
.cards{display:grid;grid-template-columns:repeat(auto-fill,minmax(250px,1fr));gap:12px}
.card{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:14px;display:flex;gap:12px;align-items:flex-start}
.card p{margin:4px 0 0;font-size:.9rem}
.card .k{font-size:.78rem;color:var(--warm)}
.forge{background:var(--panel);border:1px solid var(--line);border-radius:6px;padding:18px}
.slots{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:6px 0 14px}
.slot{width:86px;min-height:104px;border:2px dashed var(--line);border-radius:4px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;font-size:.78rem;text-align:center;padding:6px}
.slot.on{border:2px solid var(--warm);background:#0d1120}
.slot .bonus{color:var(--good);font-weight:600}
.arrow{color:var(--muted);font-family:var(--display)}
.moves{display:flex;flex-wrap:wrap;gap:8px;margin-bottom:12px}
.move{background:#0d1120;border:1px solid var(--line);border-radius:4px;color:var(--ink);padding:8px 10px;cursor:pointer;display:flex;flex-direction:column;align-items:center;gap:4px;width:88px;font:500 .78rem var(--body)}
.move:hover{border-color:var(--warm)}
.moveinfo{min-height:3.2em;font-size:.92rem}
table{width:100%;border-collapse:collapse;font-size:.9rem}
th,td{text-align:left;padding:9px 10px;border-bottom:1px solid var(--line);vertical-align:top}
th{color:var(--muted);font-weight:500}
.tablewrap{overflow-x:auto;background:var(--panel);border:1px solid var(--line);border-radius:6px}
.lvl{font-family:var(--display);color:var(--warm);font-size:1.3rem;min-width:2ch}
@media (max-width:820px){.treegrid{grid-template-columns:1fr}.detail{min-height:0}.viewport{height:440px}}
@media (prefers-reduced-motion:no-preference){.world{transition:transform .25s ease}.viewport.drag .world{transition:none}}
</style>
</head>
<body>
<div class="wrap">
<header>
  <h1>O-LIVE: drzewo rozwoju</h1>
  <p>Wszystko, co android może odkryć, zbudować i czego może się nauczyć w obecnej wersji gry, razem z drugim rozdziałem i planem kolejnych etapów. Dane pochodzą wprost z plików gry, więc koszty i czasy są takie same jak na ekranie.</p>
</header>

<h2>Pracownia: 103 odkrycia w dziewięciu ścieżkach</h2>
<p>Kliknij węzeł, żeby zobaczyć koszt, czas, wymagania i działanie. Drzewo przesuwasz myszą lub palcem, a strzałkami przechodzisz między węzłami jak w grze. W grze widać tylko to, co zbadane, i najbliższe osiągalne kroki; tutaj pokazane jest wszystko.</p>
<div class="chips" id="chips"></div>
<div class="treegrid">
  <div class="viewport" id="viewport" tabindex="0" aria-label="Drzewo badań. Strzałki zmieniają wybrany węzeł.">
    <div class="world" id="world"><svg id="edges"></svg></div>
    <button class="btn recenter" id="recenter" type="button">Wróć do środka</button>
    <div class="hint">przeciągnij, żeby przesunąć · strzałki: następny węzeł</div>
  </div>
  <aside class="detail" id="detail" aria-live="polite"></aside>
</div>

<h2>Zbrojownia: własna sekwencja ataku</h2>
<p>Atak to do czterech ruchów wykonywanych po kolei. Ułóż próbną sekwencję: kolejność ma znaczenie, a premie pojawiają się pod ruchami tak jak w grze.</p>
<div class="forge">
  <div class="slots" id="slots"></div>
  <div class="moves" id="moves"></div>
  <div style="display:flex;gap:8px;flex-wrap:wrap;margin-bottom:12px">
    <button class="btn" id="undo" type="button">Cofnij ostatni ruch</button>
    <button class="btn" id="clear" type="button">Wyczyść</button>
    <span class="muted" id="cooldown" style="align-self:center;font-size:.88rem"></span>
  </div>
  <div class="moveinfo" id="moveinfo"></div>
</div>

<h2>Pamięć mięśniowa: 14 umiejętności</h2>
<p>Tych nie da się zbadać. Budzą się same, gdy sytuacja ich wymaga, i dopiero wtedy pojawiają się w dzienniku.</p>
<div class="cards" id="skills"></div>

<h2>Pestka: pięć poziomów więzi</h2>
<p>Więź rośnie z czasem spędzonym razem, z fioletowym zielem (widłak) i z suszonym mięsem. Od drugiego poziomu klawisz C zmienia tryb.</p>
<div class="cards" id="pet"></div>
<div class="cards" id="petmodes" style="margin-top:12px"></div>

<h2>Rozdział drugi: bracia, okolice, kolonie</h2>
<p>Odpowiedź Arki nie kończy gry. Otwiera drugi rozdział: jedenaście lat na przygotowanie planety. O tym, co wolno, decyduje poziom rozwoju.</p>
<div class="cards" id="ch2"></div>

<h2>Bracia: duplikaty bohatera</h2>
<p>Brat to drugi android złożony w Kolebce według wzorca bohatera. Nie steruje się nim: dostaje jedno zajęcie i wykonuje je sam. Zajęcie rozpoznasz po kolorze kombinezonu.</p>
<div class="cards" id="brofacts"></div>
<h3 style="margin:22px 0 10px">Cztery zajęcia</h3>
<div class="cards" id="jobs"></div>
<p style="margin-top:14px;color:var(--muted)">Czego bracia nie robią: nie naprawiają bohatera, nie chodzą za nim, nie latają do innych okolic i nie budują konstrukcji. Poza strażnikiem nie walczą.</p>

<h2>Plan etapów</h2>
<p>Każdy etap zaczyna się wtedy, gdy graczowi wydaje się, że osiągnął cel. Trzy pierwsze działają w grze; kolejne to plan.</p>
<div class="tablewrap"><table id="stages"><thead><tr><th>Etap</th><th>Stan</th><th>O czym jest</th></tr></thead><tbody></tbody></table></div>

<h2>Osada: osiem konstrukcji</h2>
<p>Stawiane przy znacznikach wokół kapsuły (i w każdej kolonii). Większość co kilka dni wymaga przeglądu, a katastrofa może ją zniszczyć.</p>
<div class="tablewrap"><table id="structs"><thead><tr><th>Konstrukcja</th><th>Koszt budowy</th><th>Co daje</th><th>Przegląd</th></tr></thead><tbody></tbody></table></div>
</div>

<script>
const D = __DATA__;
const $ = (s, r=document) => r.querySelector(s);
const el = (tag, cls, txt) => { const e = document.createElement(tag); if (cls) e.className = cls; if (txt != null) e.textContent = txt; return e; };

/* ---- ikony: ta sama sztuka co w grze (8x8 powiększane algorytmem Scale2x albo ręczne 16x16) */
function grid(id){
  const key = D.alias[id] || id;
  if (D.art16[key]) return {g: D.art16[key], shade:false};
  const r = D.art[key] || D.art.question, out = [];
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
function icon(id, size){
  const c = el('canvas','ic'); const q = Math.max(1, Math.round(size/16)); const pad = q;
  c.width = c.height = 16*q + pad*2; c.style.width = c.style.height = (16*q+pad*2)+'px';
  const x = c.getContext('2d'), {g, shade} = grid(id);
  x.fillStyle = 'rgba(8,10,18,.9)';
  for (let yy=0;yy<16;yy++) for (let xx=0;xx<16;xx++) if (g[yy][xx] != '.') x.fillRect(pad+xx*q-q, pad+yy*q-q, q*3, q*3);
  for (let yy=0;yy<16;yy++) for (let xx=0;xx<16;xx++){ const ch=g[yy][xx]; if (ch=='.') continue;
    let col = D.pal[ch] || '#ff00ff';
    if (shade){ if (yy==0 || g[yy-1][xx]=='.') col = shadeCol(col,.22); else if (yy==15 || g[yy+1][xx]=='.') col = shadeCol(col,-.22); }
    x.fillStyle = col; x.fillRect(pad+xx*q, pad+yy*q, q, q); }
  return c;
}
function costEl(cost){ const w = el('div','cost');
  for (const k in cost){ const s = el('span'); s.append(icon(k,16), document.createTextNode(cost[k]+' × '+D.res[k])); w.append(s); }
  return w; }

/* ---- drzewo */
const CELL = {x:124, y:104}, world = $('#world'), vp = $('#viewport'), svg = $('#edges');
const ids = ['origin', ...D.order]; let sel = 'oil', filter = null, pan = {x:0,y:0};
const P = id => ({x: D.pos[id][0]*CELL.x, y: D.pos[id][1]*CELL.y});
const colOf = id => id=='origin' ? '#7dffd0' : D.paths[D.research[id].path];
const nodes = {};
for (const id of D.order){ const r = D.research[id], a = P(r.req || 'origin'), b = P(id);
  const l = document.createElementNS('http://www.w3.org/2000/svg','line');
  l.setAttribute('x1',a.x); l.setAttribute('y1',a.y); l.setAttribute('x2',b.x); l.setAttribute('y2',b.y);
  l.setAttribute('stroke', colOf(id)); l.setAttribute('stroke-width', 2); l.setAttribute('stroke-opacity', .55); l.dataset.id = id; svg.append(l);
  for (const rq of [r.req2, r.req3]){ if (!rq) continue; const a2 = P(rq), l2 = document.createElementNS('http://www.w3.org/2000/svg','line');
    l2.setAttribute('x1',a2.x); l2.setAttribute('y1',a2.y); l2.setAttribute('x2',b.x); l2.setAttribute('y2',b.y);
    l2.setAttribute('stroke', colOf(rq)); l2.setAttribute('stroke-width', 2); l2.setAttribute('stroke-opacity', .55); l2.dataset.id2 = id; svg.append(l2); } }
for (const id of ids){ const b = el('button','node'); b.type='button'; b.style.left=P(id).x+'px'; b.style.top=P(id).y+'px'; b.style.setProperty('--c', colOf(id));
  const box = el('div','box'); box.append(icon(id=='origin'?'flask':id, 32)); b.append(box, el('span', null, id=='origin'?'pracownia':D.research[id].name));
  b.addEventListener('click', () => select(id, false)); world.append(b); nodes[id] = b; }
function center(id, instant){ const p = P(id); pan = {x: vp.clientWidth/2 - p.x, y: vp.clientHeight/2 - p.y - 8}; apply(); }
function apply(){ world.style.transform = `translate(${pan.x}px,${pan.y}px)`; }
function select(id, recenter=true){ sel = id; for (const k in nodes) nodes[k].classList.toggle('sel', k==id); if (recenter) center(id); detail(id); }
function detail(id){ const d = $('#detail'); d.replaceChildren(); d.style.setProperty('--c', colOf(id));
  const top = el('div','top');
  if (id=='origin'){ top.append(icon('flask',48)); const t = el('div'); t.append(el('div','path','środek drzewa'), el('h3',null,'Pracownia')); top.append(t); d.append(top);
    d.append(el('p',null,'Piąta konstrukcja osady. Pojawia się, gdy android odkryje Metodę, czyli ma przy sobie wodę, ziele i kamień jednocześnie.'));
    d.append(el('p',null,'Badanie uruchamia się tutaj i toczy samo: ramię robota pracuje, a android może odejść. Po wyniki trzeba wrócić. Przy odbiorze padają dwa wybory strojenia.'));
    const dl = el('dl'); dl.append(el('dt',null,'Koszt budowy')); const dd = el('dd'); dd.append(costEl(D.structs.lab.cost)); dl.append(dd); d.append(dl); return; }
  const r = D.research[id]; top.append(icon(id,48)); const t = el('div'); t.append(el('div','path','ścieżka: '+r.path.toLowerCase()), el('h3',null,r.name)); top.append(t); d.append(top);
  d.append(el('p',null,r.info));
  const dl = el('dl');
  dl.append(el('dt',null,'Koszt')); let dd = el('dd'); dd.append(costEl(r.cost)); dl.append(dd);
  dl.append(el('dt',null,'Czas badania'), el('dd',null, r.time+' s (w tle, można odejść)'));
  let need = r.req ? 'najpierw: '+D.research[r.req].name : 'nic, dostępne od razu';
  if (r.req2) need = 'dwa odkrycia naraz: '+D.research[r.req].name+' oraz '+D.research[r.req2].name;
  if (r.req3) need = 'trzy odkrycia naraz: '+D.research[r.req].name+', '+D.research[r.req2].name+' oraz '+D.research[r.req3].name;
  if (r.path=='WIĘŹ' && !r.req) need = 'zaufanie Pestki (bez niego ścieżki nie widać)';
  dl.append(el('dt',null,'Wymaga'), el('dd',null,need));
  const kids = D.order.filter(k => D.research[k].req==id || D.research[k].req2==id || D.research[k].req3==id).map(k => D.research[k].name);
  dl.append(el('dt',null,'Otwiera'), el('dd',null, kids.length ? kids.join(', ') : 'koniec gałęzi'));
  d.append(dl);
  const tn = el('div','tune'); const step = Math.round(D.tune_step*100);
  const h = el('div'); h.append(el('b',null,'Strojenie przy odbiorze wyników.'), document.createTextNode(' Dwa wybory, każdy daje +'+step+'% w jedną ze stron:')); tn.append(h);
  const ul = el('ul'); ul.append(el('li',null,D.axw[id][0]), el('li',null,D.axw[id][1])); tn.append(ul); d.append(tn);
  d.append(el('p','muted',D.pathw[r.path])); }
/* filtry ścieżek */
const chips = $('#chips');
for (const p in D.paths){ const b = el('button','chip'); b.type='button'; b.setAttribute('aria-pressed','false'); const sw = el('i'); sw.style.background = D.paths[p];
  b.append(sw, document.createTextNode(p.charAt(0)+p.slice(1).toLowerCase())); b.addEventListener('click', () => { filter = filter==p ? null : p; paint(); }); b.dataset.p = p; chips.append(b); }
function paint(){ for (const b of chips.children) b.setAttribute('aria-pressed', String(b.dataset.p==filter));
  for (const id of D.order){ const off = filter && D.research[id].path != filter; nodes[id].classList.toggle('dim', off);
    svg.querySelector(`[data-id="${id}"]`).setAttribute('stroke-opacity', off ? .08 : .55); } }
/* przesuwanie */
let drag = null;
vp.addEventListener('pointerdown', e => { if (e.target.closest('.btn')) return; drag = {x:e.clientX, y:e.clientY, px:pan.x, py:pan.y, moved:false}; });
window.addEventListener('pointermove', e => { if (!drag) return; const dx=e.clientX-drag.x, dy=e.clientY-drag.y; if (Math.abs(dx)+Math.abs(dy) > 4){ drag.moved = true; vp.classList.add('drag'); }
  if (drag.moved){ pan = {x:drag.px+dx, y:drag.py+dy}; apply(); } });
window.addEventListener('pointerup', () => { drag = null; vp.classList.remove('drag'); });
vp.addEventListener('click', e => { if (drag && drag.moved) e.stopPropagation(); }, true);
vp.addEventListener('keydown', e => { const dir = {ArrowUp:[0,-1],ArrowDown:[0,1],ArrowLeft:[-1,0],ArrowRight:[1,0]}[e.key]; if (!dir) return; e.preventDefault();
  const here = D.pos[sel]; let best=null, bs=1e9;
  for (const id of ids){ if (id==sel) continue; const dx=D.pos[id][0]-here[0], dy=D.pos[id][1]-here[1], len=Math.hypot(dx,dy), along=(dx*dir[0]+dy*dir[1])/len; if (along<.35) continue; const sc=len*(2-along); if (sc<bs){bs=sc;best=id;} }
  if (best) select(best); });
$('#recenter').addEventListener('click', () => select('origin'));
new ResizeObserver(() => center(sel)).observe(vp);
select('oil');

/* ---- zbrojownia */
let combo = ['cut','toxin'];
function bonus(i){ const id=combo[i], prev=i>0?combo[i-1]:''; if ((id=='toxin'||id=='fire') && combo.slice(0,i).includes('cut')) return 'podwójnie';
  if ((id=='hit'||id=='cut') && prev=='leap') return '+1 do obrażeń (w plecy)'; if (id=='hit' && (prev=='spark'||prev=='net')) return '+1 do obrażeń (ogłuszony)'; return ''; }
function needWords(m){ const n=m.need; if (!n) return 'dostępny od razu'; const [k,v]=n.split(':');
  if (k=='s') return 'wymaga umiejętności '+D.skills[v].name; if (k=='k') return 'wymaga odkrycia: '+D.research[v].name; return 'wymaga trucizny (sennik albo jad cierniaka lub bagnika)'; }
function drawForge(){ const s = $('#slots'); s.replaceChildren();
  for (let i=0;i<4;i++){ const b = el('div','slot'+(i<combo.length?' on':'')); if (i<combo.length){ const m=D.moves[combo[i]]; b.append(icon(m.icon,32), el('div',null,(i+1)+'. '+m.name)); const bo=bonus(i); if (bo) b.append(el('div','bonus',bo)); } else b.append(el('div','muted',(i+1)+'.'));
    s.append(b); if (i<3) s.append(el('div','arrow','›')); }
  const n = combo.length; $('#cooldown').textContent = n ? 'Przerwa między atakami: '+(0.45+0.2*(n-1)).toFixed(2)+' s' : 'Pusta sekwencja: w grze wraca sam cios.'; }
const mv = $('#moves');
for (const id of D.move_order){ const m = D.moves[id]; const b = el('button','move'); b.type='button'; b.append(icon(m.icon,32), el('span',null,m.name));
  const show = () => { const box=$('#moveinfo'); box.replaceChildren(); const t=el('div'); t.append(el('b',null,m.name+'. '), document.createTextNode(m.info)); box.append(t);
    box.append(el('div','muted', needWords(m) + (m.use ? ' · zużywa: 1 × '+D.res[m.use] : ''))); };
  b.addEventListener('click', () => { if (combo.length<4) combo.push(id); drawForge(); show(); }); b.addEventListener('mouseenter', show); b.addEventListener('focus', show); mv.append(b); }
$('#undo').addEventListener('click', () => { combo.pop(); drawForge(); });
$('#clear').addEventListener('click', () => { combo = []; drawForge(); });
drawForge(); mv.firstChild.dispatchEvent(new Event('focus'));

/* ---- umiejętności */
const sk = $('#skills');
for (const id of D.skill_order){ const s = D.skills[id]; const c = el('div','card'); c.append(icon(D.skill_icon[id],32)); const t = el('div');
  t.append(el('h3',null,s.name.charAt(0)+s.name.slice(1).toLowerCase()), el('div','k','Budzi ją: '+D.trig[id]), el('p',null,s.desc)); c.append(t); sk.append(c); }

/* ---- Pestka */
const pet = $('#pet');
D.pet_perks.forEach((txt,i) => { const c = el('div','card'); c.append(el('div','lvl',String(i+1))); const t = el('div'); t.append(el('div','k', i ? 'od '+D.pet_levels[i]+' punktów więzi' : 'od oswojenia'), el('p',null,txt)); c.append(t); pet.append(c); });
const pm = $('#petmodes');
for (const k in D.pet_modes){ const m = D.pet_modes[k]; const c = el('div','card'); c.append(icon(m.icon,32)); const t = el('div'); t.append(el('h3',null,'Tryb: '+m.name), el('p',null,m.info)); c.append(t); pm.append(c); }

/* ---- rozdział drugi */
const costWords = c => Object.keys(c).map(k => c[k]+' × '+D.res[k]).join(', ');
const ch2 = $('#ch2');
[
 ['ark','Poziom rozwoju','Punkty za umiejętności, odkrycia, konstrukcje, maszty, więź z Pestką, braci i kolonie. Poziom 2 otwiera Kolebkę, poziom 3 podróże.'],
 ['face','Bracia','Duplikaty androida składane w Kolebce. Koszt: '+costWords(D.brother_cost)+'. Najwyżej '+D.brother_max+' w jednej okolicy. Każdy dziedziczy wzorzec bohatera: jego odkrycia i sekwencję ataku z pierwszego rozdziału.'],
 ['planet','Okolice','Planeta ma '+D.region_count+' okolice: kotlinę i trzy inne. Każda to osobna losowa mapa z czterema z ośmiu biomów. Lot kosztuje '+costWords(D.travel_cost)+'. Plecak, odkrycia i Pestka lecą z bohaterem.'],
 ['house','Kolonie','W nowej okolicy przy skoczku zakładasz kolonię: '+costWords(D.colony_cost)+'. Pojawiają się wtedy znaczniki osady. Każda okolica pamięta swoje budowle i braci.'],
 ['hourglass','Zakończenie','Przy kapsule można przeczekać jedenaście lat. Tekst zakończenia zależy od wiadomości nadanej do Arki, liczby kolonii i braci, osady i tego, jak bohater traktował stworzenia.'],
].forEach(([ic,name,txt]) => { const c = el('div','card'); c.append(icon(ic,32)); const t = el('div'); t.append(el('h3',null,name), el('p',null,txt)); c.append(t); ch2.append(c); });
const JOB_MORE = {
  gather: 'Chodzi po okolicy i co niecałą minutę przynosi jeden surowiec: złom, kryształ, kamień albo ziele. Zbieracze pracują też wtedy, gdy bohater jest w innej okolicy.',
  guard: 'Stoi przy osadzie i walczy ze stworzeniami, które podejdą. Używa sekwencji ataku ułożonej przez bohatera w zbrojowni. Jego obecność przepędza też katastrofy (robaka i ogień), zanim zniszczą konstrukcję. Zabite przez niego stworzenia nie liczą się bohaterowi do Oczyszczania.',
  research: 'Pomaga ramieniu w pracowni: badania idą o połowę szybciej. Liczy się najwyżej dwóch badaczy naraz, z dowolnych okolic.',
  keeper: 'Czyści, oliwi i łata konstrukcje w swojej okolicy, więc żadna nie staje z powodu przeglądu.',
};
const bf = $('#brofacts');
[
 ['build','Skąd się biorą','Z Kolebki, czyli siódmej konstrukcji osady. Otwiera ją 2. poziom rozwoju. Jeden brat kosztuje: '+costWords(D.brother_cost)+'.'],
 ['hand','Jak zmienić zajęcie','Podejdź do brata i naciśnij E. Zajęcia zmieniają się po kolei: '+D.job_order.map(k => D.jobs[k].name).join(', ')+'.'],
 ['house','Ilu ich może być','Najwyżej '+D.brother_max+' w jednej okolicy. Każda kolonia ma własną Kolebkę i własnych braci.'],
 ['journal','Co dziedziczą','Wzorzec bohatera z chwili wejścia do drugiego rozdziału: jego odkrycia i sekwencję ataku. Każdy brat złożony później dostaje to samo.'],
 ['ark','Po co jeszcze','Każdy brat dodaje punkty do poziomu rozwoju, a liczba braci zmienia tekst zakończenia.'],
].forEach(([ic,name,txt]) => { const c = el('div','card'); c.append(icon(ic,32)); const tt = el('div'); tt.append(el('h3',null,name), el('p',null,txt)); c.append(tt); bf.append(c); });
const jb = $('#jobs');
for (const id of D.job_order){ const j = D.jobs[id]; const c = el('div','card'); c.style.borderLeft = '3px solid '+j.col;
  const ics = el('div'); ics.style.display='flex'; ics.style.flexDirection='column'; ics.style.gap='4px'; ics.append(icon('face',32), icon(j.icon,32)); c.append(ics);
  const tt = el('div'); const h = el('h3',null,j.name.charAt(0).toUpperCase()+j.name.slice(1)); h.style.color = j.col;
  const sw = el('span'); sw.style.cssText='display:inline-block;width:10px;height:10px;border-radius:2px;margin-left:8px;vertical-align:middle;background:'+j.col; h.append(sw);
  tt.append(h, el('p',null,JOB_MORE[id] || j.info)); const k = el('p','k','W grze: '+j.info); tt.append(k); c.append(tt); jb.append(c); }
const stb = $('#stages tbody');
for (const [name, state, txt] of D.stages){ const tr = el('tr'); const n = el('td'); n.append(el('b',null,name)); const s = el('td',null, state=='jest' ? 'działa w grze' : 'plan'); s.style.color = state=='jest' ? 'var(--good)' : 'var(--muted)'; tr.append(n, s, el('td',null,txt)); stb.append(tr); }

/* ---- osada */
const tb = $('#structs tbody');
for (const id of ['still','garden','shelter','dryer','lab','mill','forge','cradle']){ const s = D.structs[id], m = D.maint[id] || {what:'nie wymaga przeglądu', cost:{}}; const tr = el('tr');
  const n = el('td'); const w = el('div'); w.style.cssText='display:flex;gap:10px;align-items:center'; w.append(icon(id,16), el('b',null,s.name)); n.append(w); tr.append(n);
  const c = el('td'); c.append(costEl(s.cost)); tr.append(c); tr.append(el('td',null,s.info.charAt(0).toUpperCase()+s.info.slice(1)+'.'));
  const mt = el('td'); mt.append(el('div',null,m.what.charAt(0).toUpperCase()+m.what.slice(1)+'.'), costEl(m.cost)); tr.append(mt); tb.append(tr); }
</script>
</body>
</html>
'''
html = html.replace('__DATA__', data)
os.makedirs(os.path.dirname(dst), exist_ok=True)
io.open(dst, 'w', encoding='utf-8', newline='\n').write(html)
print('written', len(html))
