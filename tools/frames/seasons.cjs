// Outer frame illustrations. Separate silhouettes for long rails and terminals.
// The same SVGs are reduced for the gear, close button and preview swatches.
const grad = (id, colors, radial=false) => {
    const kind = radial ? 'radialGradient' : 'linearGradient'
    const axis = radial ? 'cx=".32" cy=".26" r=".76"' : 'x1="0" x2="0" y1="0" y2="1"'
    return `<${kind} id="${id}" ${axis}>`+colors.split(' ').map((c,i,a)=>
        `<stop offset="${i/(a.length-1)}" stop-color="#${c}"/>`).join('')+`</${kind}>`
}
const place = (id,x,y,a=0,s=1) => `<use xlink:href="#${id}" transform="translate(${x} ${y}) rotate(${a}) scale(${s})"/>`
const repeat = (id, spots) => spots.map(args=>place(id,...args)).join('')
const gold = grad('brass','fff6ba f4c166 af6925 efb859 713411')
const jewel = grad('jewel','c7faff 3aafcd 164380 080e31',true)
const red = grad('red','ff9982 f43432 b31024 710c22 3d061c',true)

// Spring: branches and tendrils alternate over and under the main bough.
// The leaves are individually folded, with a light vein and a shaded side.
const garden = `<defs>${gold}
${grad('cambium','ceb97c 91602a 653419 351707')}
${grad('green','e2f690 a6da44 4a9d31 1e5925')}
${grad('shade','aacc51 569531 215929 122c1d')}
<g id="oak">
<path d="M0 0 Q3-8 7-8 L8-6 Q13-12 17-9 L18-7 Q25-11 32-6 Q27 1 21 2 L20 5 Q13 7 10 4 L9 6 Q4 6 0 0Z" fill="url(#green)" stroke="#122915" stroke-width="2"/>
<path d="M0 0Q12-2 31-6 Q25 2 20 1 L20 4 Q15 6 10 3 L9 5 Q5 5 0 0" fill="url(#shade)"/>
<path d="M1 0Q14-2 28-6M10-2L14-7M17-3L21 0" stroke="#e6f485" stroke-width="1.2" fill="none"/>
</g>
<g id="bud">
<path d="M0 8Q-9 1-4-6Q1-10 5-5 Q9 1 0 8Z" fill="url(#brass)" stroke="#482111" stroke-width="1.6"/>
<path d="M-6-1Q-6-10 0-9Q6-9 6-1Q0-4-6-1Z" fill="#663214" stroke="#311817"/><path d="M-4-4L0-7L3-5" stroke="#dfaa62" fill="none"/>
</g></defs>`
const trail = (d,base,light,w) => `<g fill="none">
<path d="${d}" stroke="#1c190f" stroke-width="${w+3}"/>
<path d="${d}" stroke="#${base}" stroke-width="${w}"/>
<path d="${d}" transform="translate(0 -${w*.24})" stroke="#${light}" stroke-width="${w*.23}"/></g>`
const DRUID = {
    edge: garden+`
<path d="M0 18Q14 15 29 19T64 20Q82 10 106 20Q121 24 144 18V32H0Z" fill="url(#cambium)" stroke="#311808" stroke-width="1.8"/>
`+trail('M-5 21C18 18 31 32 55 22S89 17 108 22S129 20 149 21','805021','ddb565',7)
+trail('M-5 25C15 29 26 11 49 17S80 33 98 24Q122 9 136 21L149 28','36621c','b7cb5c',4)
+trail('M62 22C85 23 80 1 67 5Q58 9 66 14Q72 16 71 11','5b8630','c5d761',2)
+repeat('oak',[[4,21,-18,1.06],[36,16,167,.92],[28,17,-5,.97],[59,23,199,.74],[91,21,210,.62],[85,21,-23,1.02],[114,18,170,.72],[109,15,6,1.06],[141,25,193,.8]])
+repeat('bud',[[81,18,8,.86],[58,23,46,.7]]),
    corner:garden+trail('M68 22C43 17 12 2 19 39Q23 56 20 68','76441f','cf9443',12)
    +trail('M67 26Q47 12 38 31Q19 40 26 68','416c27','c7d968',6)
    +repeat('oak',[[23,28,-121,1.04],[26,25,-29,1.17],[16,18,83,1.25],[34,21,-14,.9],[21,29,86,1.04],[23,22,23,.81],[19,39,124,.75]])
    +repeat('bud',[[25,27,28,1.36],[35,24,-20,1]])
}

// A sea chart: torn, ruled vellum, quills and a hand-pressed red wax seal.
const vellum = `<defs>${red}${gold}
${grad('paper','834921 f2bf71 ffeac0 f7d198 b47533 52250e')}
${grad('quill','56818a 244c60 1e3342 101f2a')}
<g id="nib">
<path d="M0 0Q12-18 24-17L22-12L31-18Q44-20 57-13Q47-3 36-4L38-8Q24 2 0 0Z" fill="url(#quill)" stroke="#372013" stroke-width="1.5"/>
<path d="M-8 4Q10-4 51-13M19-5L27-13M27-7L34-14M37-10L41-8" stroke="#f6cf8c" stroke-width="1.35" fill="none"/>
</g>
<g id="seal">
<path d="M-18-5Q-18-14-11-15Q-7-20 0-18Q6-21 12-15Q20-13 18-3Q22 1 17 8Q17 15 11 15Q5 20-2 18Q-10 20-14 14Q-21 13-18 6Q-22 2-18-5Z" fill="url(#red)" stroke="#431510" stroke-width="2.4"/>
<circle r="13.5" fill="#8a131e" stroke="#fd7147" stroke-width="1.9"/><circle r="11" fill="#ae1422" stroke="#641019" stroke-width="2"/>
<path d="M-8 7L4-7L9-8L7-2L-8 7M-4 7H8" fill="#ffe4a0" stroke="#ffcb80" stroke-width="1.7"/>
</g></defs>`
const parchment = {
    edge:vellum+`<path d="M-2 10H23L28 6L41 8L44 13L56 8L87 6L103 10L105 14L109 12L112 8L132 10H146V30H-2Z" fill="url(#paper)" stroke="#44220f" stroke-width="2"/>
<path d="M0 16C22 16 26 4 54 20Q81 31 95 17T144 16" fill="none" stroke="#8b4120" stroke-width="1.6" stroke-dasharray="4 4"/>
<path d="M76 6V25M67 16H86M71 11L82 21M81 11L71 21" fill="none" stroke="#723515" stroke-width="1.3"/>
<path d="M76 6L80 18L76 16L72 18Z" fill="#982726"/>
<path d="M0 26H144" stroke="#f3c77b" stroke-width="2"/>`+place('nib',12,21,1,1)+`
<path d="M111 8L120 7L121 28H110Q116 21 111 8Z" fill="url(#red)" stroke="#57170d" stroke-width="2"/><path d="M114 10L114 24M118 10L118 24" stroke="#f6ae45" stroke-width="1.2"/>`,
    corner:vellum+`<path d="M64 9H17Q7 9 9 19V64H30V30H64" fill="url(#paper)" stroke="#5f3012" stroke-width="2"/>
<path d="M6 24L7 64H30L31 24Q22 4 6 24" fill="url(#brass)" stroke="#57290f" stroke-width="2"/>
<path d="M14 24H27V64H14Z" fill="#ffdf94"/><path d="M18 23V64" stroke="#b88342" stroke-width="2"/>
<path d="M19 14L41 7L46 20L55 28L41 27L34 33L18 21L31 49L21 44L11 53L10 27Z" fill="#8e1923" stroke="#4f1313" stroke-width="2"/>
`+place('seal',22,22,-12,.98)
}

// Winter Veil: spiky fir sprays, sugared candy canes, bows and bright baubles.
const festive = `<defs>${gold}${red}${jewel}
${grad('fir','84c99b 237957 15523f 07332d')}
${grad('satin','ff9a72 f82734 b20f25 5b0c1e')}
<g id="spray"><path d="M0 0L9-2L4-7L14-5L8-11L18-8L18-15L24-9L36-14L30-7L39-6L25-3L33 1L19 1L25 4L8 3Z" fill="url(#fir)" stroke="#082120" stroke-width="1.5"/>
<path d="M2 1L30-9M16-4L14-7M22-6L30-5M7 0L16 1" fill="none" stroke="#6db384" stroke-width="1.25"/>
<path d="M9-10L17-9L19-15L23-11L35-14L31-11L22-8L19-11L18-6Z" fill="#e4ffff"/></g>
<g id="bow"><path d="M1 3Q3 20 13 34L4 29L-3 36L-6 8L-3 2L9-2Q23-1 37 9L29 1L33-7L5-9Z" fill="url(#satin)" stroke="#530618" stroke-width="2"/>
<path d="M0 0Q-22 18-22 6L-20-12Q-15-23 0-4Q14-24 20-11L23 6Q21 16 0 0" stroke="#530618" stroke-width="2.1" fill="url(#satin)"/>
<path d="M-1 0Q-18-1-20 7Q-15 13-1 0M2 0Q16 11 21 7Q14-1 2 0" fill="#740621"/>
<path d="M-19-10Q-17-19-5-6M6-6Q17-20 19-9M-4 6L0 28M10-6L27-5" fill="none" stroke="#ffc16d" stroke-width="1.7"/>
<path d="M-6-4Q0-9 6-4V4Q0 9-6 4Z" fill="url(#brass)" stroke="#4b0c13" stroke-width="1.6"/></g>
<g id="bell"><path d="M-10 6C-5 0-10-10 0-10C10-10 5 0 10 6Z" stroke="#612812" fill="url(#brass)" stroke-width="1.7"/><ellipse cy="6" rx="10" ry="2.7" fill="#4f1c17" stroke="#ffcb5a"/><circle cy="7" r="3" fill="#e9a242"/><path d="M-4-4L-5 1" stroke="#fffed5" stroke-width="2"/></g>
</defs>`
function light(x,y,c,r) {
    return `<circle cx="${x}" cy="${y}" r="${r+2}" fill="#${c}" opacity=".32"/><circle cx="${x}" cy="${y}" r="${r}" fill="#${c}" stroke="#fffdd3" stroke-width=".8"/><circle cx="${x-1}" cy="${y-1}" r="1.3" fill="#fff"/>`
}
const winter = {
    edge: festive+`<path d="M-3 16Q72 5 147 16V32H-3Z" fill="#0b382b"/>
<path d="M-5 27H149" fill="none" stroke="#690c1b" stroke-width="9"/>
<path d="M-5 26H149" stroke="#f6edd2" stroke-width="6"/>
<path d="M-6 29L-1 23M138 29L143 23${Array.from({length:11},(_,i)=>'M'+(6+i*12)+' 29l5-6').join('')}" stroke="#d81a2d" stroke-linecap="butt" stroke-width="6"/>
`+repeat('spray',[[0,20,0],[10,17,-3],[20,19,13],[34,18,9],[48,21,-3],[65,17,6],[82,20,6],[97,19,1],[105,21,2]])
+`<path d="M0 14Q21 30 46 13T95 13Q120 30 144 14" stroke="#af893c" stroke-width="1.6" fill="none"/>`
+[[7,18,'ff4a49'],[18,21,'ffbe1f'],[32,19,'7eedff'],[44,14,'ff3764'],[58,9,'ffcb29'],[90,10,'a9ff54'],[102,17,'f84355'],[116,20,'ffce37'],[133,19,'89fcfb']].map(([x,y,c])=>light(x,y,c,2.6)).join('')
+`<circle cx="75" cy="17" r="10" fill="url(#red)" stroke="#450914" stroke-width="2"/><path d="M68 16Q74 24 83 16" fill="none" stroke="#ffc466" stroke-width="2"/><circle cx="72" cy="12" r="2.2" fill="#fffbe8"/><path d="M72 7H78V4H72Z" fill="#ffc455"/>`,
    corner:festive+`<path d="M64 14H12V64H31V32H64" fill="#115138"/><path d="M64 27H28V64" fill="none" stroke="#b61726" stroke-width="7"/>`
    +repeat('spray',[[23,18,7],[15,29,115],[27,22,0],[22,23,103]])
    +place('bell',18,31,28,.96)+place('bell',34,28,-27,.92)+place('bow',23,16,-9,.96)
    +light(15,49,'ffcf61',3)+light(53,18,'f65432',3)
}

// Celestial navigation: openwork brass sextant arcs and sapphire star charts.
const astral = `<defs>${gold}${jewel}
${grad('midnight','518193 22445d 0d1727')}
<path id="star" d="M0-10L2-2L8 0L2 2L0 10L-2 2L-8 0L-2-2Z" stroke="#482a11" stroke-width="1" fill="#fff6b9"/>
<g id="rose">
<circle r="18" fill="url(#midnight)" stroke="#321b12" stroke-width="5"/>
<circle r="18" fill="none" stroke="url(#brass)" stroke-width="3"/>
<circle r="13" stroke="#b89857" stroke-width="2" fill="none" stroke-dasharray="1 3"/>
${[0,90,180,270].map(a=>`<g transform="rotate(${a})"><path d="M-5-4L0-23L5-4L0 0Z" fill="url(#brass)" stroke="#40200f"/><path d="M-5-4L0-23L0 0Z" fill="#ffecb5"/></g>`).join('')}
<circle r="5" fill="url(#jewel)" stroke="#f4c577" stroke-width="2"/></g></defs>`
const night = {
    edge: astral+`<path d="M-1 19Q42 5 72 16T145 19V32H-1Z" fill="url(#midnight)" stroke="#15121e" stroke-width="2"/>
<path d="M0 21C23 21 30 8 49 8S86 23 102 23Q134 23 144 21M0 28H144" fill="none" stroke="url(#brass)" stroke-width="2"/>
<path d="M7 14L29 21L47 10L73 16L93 8L132 17" stroke="#98d7f2" fill="none" stroke-width="1.25"/>
<path d="M0 24H144" fill="none" stroke-width="3" stroke="#d1aa63" stroke-dasharray="1 7"/>`
    +repeat('star',[[7,14,18,.57],[29,20,0,.66],[47,11,0,1.05],[73,16,0,.6],[93,8,10,.77],[132,17,0,.65]])
    +`<path d="M112 4A10 10 0 1 0 124 15A9 9 0 0 1 112 4" fill="#ffe799" stroke="#815426"/>`,
    corner:astral+`<path d="M64 18Q16 4 18 64H31Q26 25 64 31" stroke="#201822" stroke-width="2" fill="url(#midnight)"/>
<path d="M64 17Q11 8 17 64M64 27Q22 21 27 64" stroke="url(#brass)" stroke-width="3" fill="none"/>`
    +place('rose',24,24,-12,.99)+repeat('star',[[51,21,12,.68],[21,52,4,.68]])
}
module.exports = { default:night, parchment, DRUID, winter }
