-- Self-contained book styling; texture and font data URLs are added by exporter.
return [[
:root{--ink:#493422;--muted-ink:#796247;--paper:#eee0bd;--gold:#d4b77a}
*{box-sizing:border-box}
html{background:#302720}
body{margin:0;padding:12mm 0;color:var(--ink);font:22px/1.35 "Pelagiad","Palatino Linotype","Book Antiqua",Palatino,serif}
.page{position:relative;isolation:isolate;width:180mm;height:240mm;margin:0 auto 12mm;padding:15mm 13mm 11mm 18mm;
background-color:var(--paper);background-image:linear-gradient(90deg,rgba(69,44,24,.18),transparent 8%,transparent 95%,rgba(69,44,24,.08));
border:1px solid #bba779;border-radius:2px 6px 6px 2px;
box-shadow:0 4mm 9mm #0006,inset 2mm 0 3mm #50371926;display:flex;flex-direction:column;text-align:center}
.page::before{content:"";position:absolute;left:8mm;top:7mm;bottom:7mm;border-left:1px solid #8e714647;pointer-events:none}
figure{margin:0;min-height:0;flex:1;display:flex;flex-direction:column;align-items:center;gap:8mm}
.artwork{width:100%;min-height:0;flex:1;display:flex;align-items:center;justify-content:center}
.artwork img{display:block;width:auto;height:auto;max-width:100%;max-height:160mm;object-fit:contain}
figcaption{flex:none;width:100%;padding:0 2mm}
h1,h2,p{margin:0;overflow-wrap:anywhere}
h1,h2{font-weight:400}
h1{font-size:38pt;line-height:1.15}
h2{font-size:27pt;line-height:1.15}
.location{margin-top:2mm;color:var(--muted-ink);font-size:17pt;font-style:italic}
.number{flex:none;margin-top:6mm;color:var(--muted-ink);font-size:14pt;letter-spacing:.08em}
.number::before,.number::after{content:"\2014";margin:0 3mm;opacity:.5}
.missing{padding:16mm;border:1px solid #9d835e66;color:var(--muted-ink);font-style:italic}
.cover{padding:18mm 16mm 14mm 22mm;justify-content:space-between;color:var(--gold);background-color:#493323;
background-image:linear-gradient(90deg,#120b06aa,transparent 14%,transparent 95%,#170d0755),linear-gradient(#1c100b40,#1c100b40),var(--leather-texture,none);
background-size:100% 100%,100% 100%,cover;border:2mm solid #38271d;border-left-width:5mm;border-radius:3px 9px 9px 3px;
box-shadow:0 4mm 9mm #0008,inset 0 0 0 1px #b393574d,inset 3mm 0 5mm #0005;text-shadow:0 1px 1px #100900}
.cover::before{left:6mm;top:6mm;bottom:6mm;right:6mm;border:1px solid #bca16b66;border-radius:2px}
.cover-title{width:100%;padding:8mm 0;margin-top:auto;margin-bottom:auto}
.cover-rule{display:block;width:32mm;height:1px;margin:9mm auto;background:#c5a46999}
.cover-byline{font-size:17pt;color:#c7af83}
.author{font-size:25pt;margin-top:2mm}
.cover-count{font-size:17pt;letter-spacing:.08em;color:#c7af83}
@media screen and (max-width:700px){
 body{padding:12px}
 .page{width:100%;height:auto;min-height:85vh;margin-bottom:20px;padding:28px 20px 22px 32px}
 .page::before{left:12px;top:12px;bottom:12px}
 .cover{height:85vh;padding:35px 25px 30px 35px}
 .cover::before{left:8px;right:8px;top:8px;bottom:8px}
 .artwork img{max-height:58vh}
 h1{font-size:32pt}h2{font-size:24pt}
}
@page{size:auto;margin:15mm}
@media print{
 html,body{background:white}
 body{padding:0;font-size:16pt}
 .page{width:100%;max-width:180mm;height:240mm;margin:0 auto;padding:10mm 10mm 8mm 15mm;
 box-shadow:none;border-color:#bba77966;break-after:page;page-break-after:always;break-inside:avoid;page-break-inside:avoid;
 -webkit-print-color-adjust:exact;print-color-adjust:exact}
 .page:last-child{break-after:auto;page-break-after:auto}
 .cover{padding:16mm 14mm 12mm 20mm;box-shadow:none;text-shadow:none}
 .artwork img{max-height:155mm}
 h2{font-size:25pt}.location{font-size:16pt}
}
]]
