// Artwork is drawn in design units. Each slice has its own UV rectangle;
// no screen text or simulated controls are baked into the instrument glass.
// Same renderer as build_landscapes.cjs (@resvg/resvg-js 2.6.2).
const { Resvg } = require('@resvg/resvg-js')
const { writeFileSync } = require('node:fs')
const { join } = require('node:path')
const gradient = (name, stops, axis='y') =>
    `<linearGradient id="${name}" x2="${axis==='x'?1:0}" y2="${axis==='x'?0:1}">` +
    stops.map(([x,c])=>`<stop offset="${x}" stop-color="#${c}"/>`).join('')+'</linearGradient>'
const side = gradient('rim',[[0,'353744'],[.04,'696b79'],[.45,'5b5d6a'],[.65,'545663'],[.69,'767987'],[.74,'737684'],[.94,'535564'],[1,'262837']],'x')
const top = gradient('top',[[0,'282a35'],[.06,'525462'],[.1,'646674'],[.31,'5d5e6a'],[.37,'737582'],[.43,'686a79'],[.9,'505361'],[1,'262837']])
const button = gradient('key',[[0,'595962'],[.09,'2c2d33'],[.35,'191a1c'],[.85,'232429'],[.97,'121215'],[1,'030409']])
const screw = gradient('screw',[[0,'8d909c'],[.68,'353744'],[1,'686b77']],'x')
const defs = `<defs>${top+side+button+screw}
<linearGradient id="fade" x2="0" y2="1"><stop offset="0" stop-color="white"/><stop offset=".62" stop-color="white"/><stop offset="1" stop-color="black"/></linearGradient>
<mask id="capFade"><rect width="76" height="52" fill="url(#fade)"/></mask>
<g id="bolt"><circle cy="1" r="11" fill="#7d808a"/><circle r="10" fill="#252835"/>
<circle r="8" fill="url(#screw)" stroke="#080914" stroke-width="1.6"/>
<path d="M-5 0H5 M0 -5V5" stroke="#131522" stroke-width="2.6"/></g>
<g id="slot"><circle r="18" cy=".8" fill="#858693"/><circle r="17" fill="#11121c"/>
<circle r="13.5" fill="url(#screw)" stroke="#000107" stroke-width="1.6"/>
<path d="M1 12V-12" stroke="#9d9da6" stroke-width="3"/>
<path d="M0 12V-12" stroke="#151722" stroke-width="3"/></g></defs>`
// Fade the horizontal cap into the same side-rail material at the slice
// boundary. The inner curved bevel remains confined to the cap.
const corner = `<path d="M0 0H76V52H0Z" fill="url(#rim)"/>
<path d="M0 0H76V52H0Z" fill="url(#top)" mask="url(#capFade)"/>
<path d="M50 48V41Q50 18 73 18H76" stroke="#9395a2" stroke-opacity=".32" fill="none"/>
<path d="M0 0H76V3H0Z" fill="#2c2e39"/>`
const lineKey = `<path d="M0 3H44L49 5H0Z" fill="#282b37"/><path d="M0 5H47L41 7H0Z" fill="#9295a3"/>
<path d="M30 24H75" stroke="#d0d3da" stroke-width="1.7"/>
<rect x="0" y="10" width="39" height="31" rx="6" fill="#05060c" opacity=".68"/>
<rect x="1" y="9" width="36" height="29" rx="5" fill="url(#key)" stroke="#080912" stroke-width="1.7"/>
<rect x="4" y="11" width="30" height="23" rx="4" fill="none" stroke="#37383b"/>
<path d="M9 23H28" stroke="#e7e4d8" stroke-width="2"/>`
let art = ''
for (let i=0;i<2;i++) {
    const base=i?'translate(159 0) scale(-1 1)':''
    art+=`<g transform="${base}">
    ${corner}<use href="#bolt" transform="translate(21 11) rotate(${i?33:16})"/>
    <use href="#slot" transform="translate(17 34) rotate(${i?-8:-4}) scale(.89)"/>
    <rect y="56" width="76" height="18" fill="url(#rim)"/>
    <g transform="translate(0 80)">${lineKey}</g>
    <g transform="translate(0 184) scale(1 -1)">${corner}
    <use href="#bolt" transform="translate(21 12) rotate(${i?-8:24})"/>
    ${i?'<use href="#bolt" transform="translate(22 39) scale(.94)"/>':''}</g></g>`
}
art+='<rect x="164" width="28" height="52" fill="url(#top)"/><rect x="164" y="-184" transform="scale(1 -1)" width="28" height="52" fill="url(#top)"/>'
const s=512, raw=new Resvg(`<svg xmlns="http://www.w3.org/2000/svg" width="512" height="512" viewBox="0 0 256 256">${defs+art}</svg>`).render().pixels
const out=Buffer.alloc(18+s*s*4)
out[2]=2; out.writeUInt16LE(s,12);out.writeUInt16LE(s,14);out[16]=32;out[17]=8
for(let y=0;y<s;y++)for(let x=0;x<s;x++){
    const p=4*(y*s+x), q=18+4*((s-1-y)*s+x)
    const grain=Math.sin(p*35.37+x*7.529)*.32
    for(let k=0;k<3;k++)out[q+k]=Math.max(0,Math.min(255,raw[p+2-k]+grain))
    out[q+3]=raw[p+3]
}
writeFileSync(join(__dirname,'../../SwicUI/Media/Faceplate.tga'),out)
