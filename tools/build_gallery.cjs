// Original painterly fantasy landscapes for SwicUI's artistic themes.
// Rebuild: npm install --prefix /tmp/skies --ignore-scripts --no-save @resvg/resvg-js@2.6.2
// NODE_PATH=/tmp/skies/node_modules node tools/build_gallery.cjs
// Each texture is a 1024x512, bottom-up BGRA atlas: window above drawer.
const { mkdirSync, writeFileSync } = require('node:fs')
const { join } = require('node:path')
const { Resvg } = require('@resvg/resvg-js')

// Sky, horizon, luminous accent, distant terrain, middle terrain, silhouette.
const palettes = {
    winter:    '0b1f2b 347a70 ffd484 3e6e7d 214c54 0a2430',
    snow:      '0e1d33 6ba9c1 acded6 416682 2a4658 122d40',
    default:   '101b2d 496a77 e2b97d 344b60 1d3445 0c1928',
    citadel:   '101a30 607397 d6c69c 465a77 263c58 101c31',
    ember:     '24121b 98483b ffb670 733b3b 48252d 1b101a',
    parchment: 'f9efd8 dfc19b fff4d2 c7aa85 a98461 805c43',
    alliance:  '101c3b 4e78a8 ffe1a1 365b84 1c3d68 0b1c37',
    horde:     '28131b 9a4431 ffbe76 78392f 502629 210f19',
    WARRIOR:   '281a25 984b42 ffc17c 704044 432932 1d111b',
    PALADIN:   '30213a b27380 ffe1b1 805b70 4c304b 211625',
    HUNTER:    '102725 648a6e dceba9 41654f 264839 10251f',
    ROGUE:     '1a1a2b 776573 efc783 554656 322a39 14131e',
    PRIEST:    '202540 9499b0 fff1d7 626b89 363d5c 191c32',
    SHAMAN:    '101d38 477aaa a9eaff 365e85 203d60 0c1c34',
    MAGE:      '19183f 5a77bc a5f5ff 485e9b 292f65 11142f',
    WARLOCK:   '1d1031 76539a c0f49a 543b70 342143 160e26',
    DRUID:     '302021 b26a40 ffd690 81523a 52362d 201a1c',
}

function scene(id, drawer) {
    const [sky, haze, glow, far, mid, ink] = palettes[id].split(' ').map(c => '#' + c)
    let seed = [...id].reduce((n, c) => Math.imul(n, 31) + c.charCodeAt(0), 7) >>> 0
    const rand = n => n * ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296)
    let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="512" viewBox="0 0 384 88" preserveAspectRatio="none"><defs>
      <linearGradient id="s" x2="0" y2="1"><stop stop-color="${sky}"/><stop offset="1" stop-color="${haze}"/></linearGradient>
      <radialGradient id="l" cx=".79" cy=".65" r=".49" gradientTransform="translate(0,-.32) scale(1,1.5)"><stop stop-color="${glow}" stop-opacity=".8"/><stop offset="1" stop-color="${haze}" stop-opacity="0"/></radialGradient>
      <linearGradient id="v"><stop stop-color="${sky}" stop-opacity=".33"/><stop offset=".34" stop-color="${sky}" stop-opacity=".62"/><stop offset=".8" stop-color="${sky}" stop-opacity=".02"/><stop offset="1" stop-color="${sky}" stop-opacity=".24"/></linearGradient></defs>
      <path fill="url(#s)" d="M0 0H384V88H0Z"/><path fill="url(#l)" d="M0 0H384V88H0Z"/>`
    const path = (d, fill, opacity = 1) => { svg += `<path d="${d}" fill="${fill}" opacity="${opacity}"/>` }
    const group = (x, y, scale, draw) => { svg += `<g transform="translate(${x} ${y}) scale(${scale})">`; draw(); svg += '</g>' }
    const stroke = (d, color, width, opacity = 1) => { svg += `<path d="${d}" fill="none" stroke="${color}" stroke-width="${width}" opacity="${opacity}"/>` }
    // Wisps and angled shafts of light provide a painterly atmosphere without a disk.
    for (let i = 0; i < 28; i++) {
        const x = rand(460)-60, y = rand(53), w = 12+rand(55)
        path(`M${x} ${y} q${w*.38} -3 ${w} -2 l-${w*.22} 2 q-${w*.43} -1 -${w*.78} 2Z`, glow, .025+rand(.08))
    }
    for (let i = 0; i < 7; i++) {
        const x = 250+i*18
        path(`M${x} 0 h${3+rand(9)} l${-40-rand(24)} 72 h-4Z`, glow, .018+rand(.025))
    }
    // Seeded, uneven peaks keep the atmospheric depth unique to each scene.
    function ridge(base, amplitude, step, color) {
        let points = [[0, base + rand(5)]]
        for (let x = 0; x < 384;) {
            x = Math.min(384, x + step * (.6 + rand(.8)))
            points.push([x, base - rand(amplitude)])
        }
        path('M' + points.map(p => p.join(' ')).join(' L') + ' V88 H0Z', color)
        for (let i = 1; i < points.length - 1; i++) {
            const [x,y] = points[i], [nx,ny] = points[i+1]
            if (y < ny) path(`M${x} ${y} L${nx} ${ny} L${x+4} ${y+5}Z`, glow, .07)
        }
    }
    ridge(62, 28, 28, far)
    path('M0 67 Q44 52 91 66 T178 65 Q224 51 257 61 T318 58 Q349 48 384 59 V88H0Z', haze, .19)
    ridge(74, 17, 40, mid)
    // Short, translucent horizontal strokes soften the geometric silhouettes.
    for (let i=0; i<75; i++) {
        const x=rand(400)-8, y=43+rand(39), w=2+rand(16)
        path(`M${x} ${y} l${w} -.5 -${w*.6} 1Z`, i%3 ? glow : sky, .025+rand(.06))
    }
    // The bar uses the central gap between the title and the count. Unlike a
    // crop, this compresses the whole landmark and preserves its silhouette.
    if (drawer) svg += '<g transform="translate(206 60) scale(.64 .69) translate(-312 -60)">'
    const mountain = (d) => { path(d, mid); }
    const fir = (x,y,s,col=ink) => group(x,y,s,() => path('M-1 1 V-9 L-7 -7 -3 -13 -8 -12 -3 -19 -6 -18 0 -29 6 -18 3 -19 8 -12 3 -13 7 -7 1 -9 V1Z', col))
    const tower = (x,y,s,roof='spire') => group(x,y,s,() => {
        path('M-7 1 L-6 -27 -8 -29 H8 L6 -27 7 1Z', ink)
        path(roof === 'spire' ? 'M-9 -29 L0 -49 9 -29Z' : 'M-9 -29 v-5 h4 v2 h3 v-2 h4 v2 h3 v-2 h4 v5Z', ink)
        path('M-6 -27 H-2 L-3 1 H-7Z', glow, .17)
        for (const yy of [-22,-14,-6]) path(`M-1 ${yy} v-3 q1 -2 2 0 v3Z`, glow, .67)
    })
    const flag = (x,y,s) => group(x,y,s,() => { path('M0 0 h1 v24 h-1Z', ink); path('M1 1 Q9 -2 16 1 L12 4 16 7 Q8 4 1 7Z', haze) })
    switch (id) {
    case 'winter':
    case 'snow':
        path('M-100 78 Q110 61 272 67 T563 64 V88H-100Z','#a4d4e5',.77)
        for (let n=0;n<19;n++) fir(202+n*12,73+rand(5),.3+rand(.8),mid)
        // Winter Veil's clean sky and artistic gallery share the same festive village.
        // These details sit in the landmark area, which is repositioned for the bar.
        for (const [x,y,s] of [[250,74,.72],[276,73,1],[348,73,1.08],[379,74,.68]]) group(x,y,s,()=>{
            path('M-12 0 V-16 L0 -27 12 -16 V0Z','#34262a')
            path('M-12 -15 L0 -27 12 -15 10 -13 0 -22 -10 -13Z','#8d3035')
            path('M-14 -17 L0 -30 14 -17 11 -17 0 -26 -11 -17Z','#e7f4f3')
            path('M5 -25 v-7 h4 v11Z','#513338')
            path('M5 -32 h5 v2 H5Z','#e7f4f3')
            path('M-9 -12 h6 v6 h-6Z M3 -12 h6 v6 H3Z','#ffd176')
            stroke('M-6 -12 v6 M-9 -9 h6 M6 -12 v6 M3 -9 h6','#81482d',.65)
            path('M-2 0 v-7 q2 -3 4 0 v7Z','#1c2529')
            path('M-12 -2 Q-6 -4 0 -2 T12 -2 V0 H-12Z','#e0f1ef',.8)
        })
        // Layered spruce boughs, snow, swags and jewels remain legible at bar scale.
        group(319,74,1,()=>{
            path('M-2 0 v-12 h4 V0Z','#55362a')
            path('M0 -61 L-7 -48 -4 -48 -11 -37 -7 -38 -15 -26 -11 -27 -20 -14 -15 -16 -23 -5 Q0 -1 23 -5 L15 -16 20 -14 11 -27 15 -26 7 -38 11 -37 4 -48 7 -48Z','#103c30')
            for (const [y,w] of [[-48,6],[-38,10],[-27,14],[-16,19],[-7,22]]) {
                stroke(`M${-w} ${y} Q0 ${y+6} ${w} ${y}`,'#cde9dd',.9,.8)
                stroke(`M${-w+1} ${y+2} Q0 ${y+8} ${w-1} ${y+2}`,'#f6c464',.8)
                for(let x=-w+3;x<w;x+=5) {
                    const yy=y+2+5*(1-(x*x)/(w*w))
                    path(`M${x} ${yy} a1.1 1.1 0 1 0 2.2 0 a1.1 1.1 0 1 0 -2.2 0Z`,(x+y)%2?'#ff665b':'#ffe69c')
                }
            }
            path('M0 -67 l1.7 4 4.3 .3 -3.4 2.8 1 4.3 -3.6 -2.4 -3.6 2.4 1 -4.3 -3.4 -2.8 4.3 -.3Z','#ffe7a3')
        })
        // A warm lane and tiny gifts ground the village without looking like controls.
        path('M289 77 Q309 72 324 74 T359 75 Q343 77 326 77 T289 79Z','#f3d99c',.36)
        for (const [x,y,c] of [[301,76,'#ac3034'],[307,77,'#28714b'],[336,77,'#aa3038']]) {
            path(`M${x} ${y} v-4 h5 v4Z`,c)
            stroke(`M${x+2.5} ${y-4} v4 M${x} ${y-2} h5`,'#f9d889',.5)
        }
        for(let i=0;i<218;i++) {
            const x=rand(620)-60,y=rand(70),r=rand(1.3)
            path(`M${x} ${y}h${r}v${r}h-${r}Z`,'#e3f4ff',.25+rand(.72))
        }
        break
    case 'default': // A road curves to a lonely beacon in a sweeping valley.
        mountain('M210 69 L248 45 260 52 288 31 312 48 335 37 384 65 V88H210Z')
        path('M229 88 Q245 74 286 71 Q320 68 332 56 Q324 73 290 77 Q259 81 258 88Z', glow, .34)
        tower(330,58,.78); flag(330,19,.55)
        for (let i=0;i<15;i++) fir(226+i*10,76-rand(9),.16+rand(.24),mid)
        break
    case 'citadel': // Cliffside city and its high bridge.
        path('M223 77 L250 65 264 47 287 48 300 37 341 40 355 51 384 54 V88H223Z', mid)
        tower(278,55,.66); tower(303,54,1.05); tower(330,53,.8); tower(349,59,.48,'keep')
        path('M268 62 V53 H342 V62Z M238 69 H283 V73 H238Z', ink)
        for (let x=268;x<342;x+=5) path(`M${x} 53 v-3 h2 v3Z`, ink)
        stroke('M239 70 Q250 57 263 70 M263 70 Q273 59 283 70', glow, .8,.42)
        flag(303,2,.7)
        break
    case 'ember': // A forge carved into a split volcano, with rivers of fire.
        mountain('M207 78 L261 49 287 23 300 29 311 26 337 50 384 71 V88H207Z')
        path('M287 23 L300 29 311 26 306 31 313 35 305 35 316 48 330 54 318 52 301 38 294 48 280 55 291 44 297 33Z', glow,.78)
        path('M288 23 Q267 14 264 3 Q289 10 302 15 Q314 8 338 4 Q320 17 311 26Z', ink,.37)
        path('M330 70 V53 L340 48 342 38 H346 L348 50 359 52 V70Z M337 53 L344 45 352 53Z',ink)
        path('M340 65 V59 Q344 54 348 59 V65Z',glow,.8)
        for(let i=0;i<36;i++) {const x=282+rand(35),y=rand(32);path(`M${x} ${y} l1 -2 1 2Z`,glow,rand(.7))}
        break
    case 'parchment': // A hand-painted caravan winds through an ochre mountain pass.
        path('M218 72 L250 48 264 55 302 22 322 49 341 37 384 70 V88H218Z',mid)
        path('M259 60 L302 22 322 49 311 40 305 31 298 42 295 36 278 55Z',glow,.75)
        path('M211 88 Q247 69 276 72 T349 64 Q323 75 279 77 T244 88Z',glow,.55)
        for(const [x,y,s] of [[278,74,.5],[289,72,.35],[298,71,.28]]) group(x,y,s,()=>{path('M-7 0 l2 -6 3 -1 3 2 5 -1 3 3 4 1 -1 3 -3 -1 -1 5 h-2 l-1 -4 h-7 l-1 4 h-2 l1 -5Z',ink);path('M-4 -8 h8 v4 h-8Z',haze)})
        break
    case 'alliance': // Mountain port, lighthouse, and wind-filled sails.
        path('M225 67 H384 V88 H225Z',mid)
        for(let i=0;i<38;i++){let x=225+rand(159),y=65+rand(23);path(`M${x} ${y} h${4+rand(14)} l-4 1 h-8Z`,glow,rand(.28))}
        path('M332 65 L340 51 356 45 384 52 V66Z',ink); tower(356,54,.72); tower(370,56,.48,'keep'); tower(338,58,.38)
        group(296,69,1,()=>{path('M-24 -5 Q0 -2 22 -6 L16 1 H-18Z M0 -4 V-38 H1 V-4Z',ink);path('M-2 -34 Q-14 -30 -17 -17 H-2Z M3 -33 Q15 -29 17 -17 H3Z M-2 -15 Q-17 -12 -19 -7 H-2Z',glow,.86);stroke('M-21 -15 H20 M-18 -35 H16',ink,.7);flag(1,-38,.45)})
        break
    case 'horde': // Canyon gate, tusked roofs and banners.
        path('M211 75 L237 43 248 40 254 22 270 24 278 49 342 51 349 22 365 18 374 46 394 65 V88H211Z',mid)
        path('M267 72 L274 47 293 40 313 47 320 72Z M310 72 L316 52 335 45 353 53 362 72Z',ink)
        path('M278 47 L267 35 273 53 M310 47 L321 35 315 53 M321 52 L310 40 316 57 M350 52 L362 40 355 57Z',glow,.48)
        path('M289 70 V58 Q293 51 297 58 V70Z M331 70 V59 Q335 53 339 59 V70Z',glow,.35)
        flag(292,32,.8); flag(335,39,.65)
        break
    case 'WARRIOR': // A battlefield of broken standards and a fortress on the ridge.
        path('M221 76 L259 59 282 63 302 51 321 55 348 45 384 58 V88H221Z',mid)
        tower(327,58,.55,'keep');tower(345,54,.68,'keep');path('M315 61 V54 H363 V63Z',ink)
        for(let x=315;x<363;x+=5)path(`M${x} 54 v-3 h2 v3Z`,ink)
        for(const [x,y,s] of [[253,74,1],[279,68,.75],[369,65,.65]]) {flag(x,y-28,s);path(`M${x-3} ${y} l3 -12 3 12Z`,ink)}
        path('M230 81 l13 -8 2 2 -12 8Z M273 80 l13 -7 2 1 -12 8Z',glow,.25)
        break
    case 'PALADIN': // A radiant cathedral and processional bridge.
        path('M238 73 L256 59 271 58 281 46 296 48 312 31 329 48 345 46 359 60 384 65 V88H238Z',mid)
        tower(279,60,.65);tower(344,60,.65);tower(312,57,1.02)
        path('M285 63 V48 L312 34 338 48 V63Z',ink)
        path('M306 62 V52 Q312 43 318 52 V62Z',glow,.7)
        path('M226 75 H350 V78 H226Z',ink);stroke('M231 75 Q240 64 249 75 M249 75 Q258 64 267 75 M267 75 Q276 64 285 75',glow,.8,.45)
        break
    case 'HUNTER': // Deep pine forest and a hunter's lookout on a crag.
        path('M225 77 L253 56 269 60 298 43 330 52 345 38 384 60 V88H225Z',mid)
        for(let i=0;i<35;i++){const x=225+rand(164);fir(x,68+rand(12),.25+rand(.65),i%3?ink:mid)}
        path('M305 67 L310 49 327 49 333 67 M307 53 H331 L319 43Z',ink)
        stroke('M312 52 L331 68 M328 52 L309 68',glow,.65,.35)
        path('M315 50 V43 L319 39 323 43 V50Z',ink)
        break
    case 'ROGUE': // Rooftops, a vaulted aqueduct, and a covert figure.
        path('M220 74 V64 L235 54 247 57 253 46 270 52 270 63 286 61 294 47 309 53 313 65 328 60 339 42 353 51 353 65 384 59 V88H220Z',ink)
        for(let x=235;x<350;x+=9)path(`M${x} 62 v-4 h2 v4Z`,glow,.38)
        path('M226 77 H374 V80 H226Z',mid)
        stroke('M229 77 Q238 64 247 77 M247 77 Q256 64 265 77 M265 77 Q274 64 283 77 M283 77 Q292 64 301 77 M301 77 Q310 64 319 77 M319 77 Q328 64 337 77 M337 77 Q346 64 355 77',glow,.8,.35)
        path('M303 72 l-3 -5 2 -4 3 -1 2 4 -1 2 4 4Z',ink)
        break
    case 'PRIEST': // Temple suspended among clouds with a long stair.
        path('M245 69 L268 60 286 62 298 52 337 52 352 61 384 68 V88H245Z',mid)
        path('M279 58 H347 V61 H279Z M284 46 L313 31 342 46Z M288 46 H338 V58 H288Z',ink)
        for(let x=291;x<=333;x+=7)path(`M${x} 47 h3 v11 h-3Z`,glow,.48)
        path('M309 46 V38 Q313 33 317 38 V46Z',glow,.7)
        path('M301 61 H325 L344 79 H277Z',ink);for(let i=0;i<5;i++)stroke(`M${298-i*3} ${63+i*3} H${328+i*3}`,glow,.6,.48)
        for(let i=0;i<6;i++){const x=243+i*19;path(`M${x} 70 q12 -6 27 0 q-12 -2 -27 0Z`,glow,.4)}
        break
    case 'SHAMAN': // Lightning over standing stones and a storm-washed sea.
        path('M220 68 Q268 60 301 68 T384 65 V88H220Z',mid)
        path('M259 71 l3 -19 6 -4 4 5 -1 19Z M342 69 l2 -25 7 -4 4 6 -2 25Z M294 69 l1 -12 6 -5 5 6 v12Z',ink)
        path('M265 53 l-1 12 3 -4 1 3 M349 46 l-2 10 4 -3 -2 8',glow,.55)
        path('M320 0 l-13 18 8 -2 -13 20 5 -3 -9 17 17 -20 -6 2 15 -19 -8 2 11 -15Z',glow,.8)
        for(let i=0;i<18;i++){const x=235+rand(150),y=72+rand(14);path(`M${x} ${y} h${5+rand(12)} l-3 1 h-6Z`,glow,rand(.3))}
        break
    case 'MAGE': // Floating crystalline observatory, shards and arcane bridges.
        path('M251 70 L265 61 283 64 299 56 321 62 340 54 384 69 V88H251Z',mid)
        path('M278 39 L296 28 326 28 346 39 332 45 H291Z M290 28 L298 24 301 10 307 24 320 24 325 12 330 29Z',ink)
        path('M293 38 L300 30 H326 L336 38 327 42 H300Z',glow,.3)
        path('M302 31 V19 L306 13 310 19 V31 M318 31 V17 L322 8 326 17 V31Z',ink)
        path('M304 20 l2 -5 2 5 -2 5Z M320 19 l2 -7 2 7 -2 5Z',glow,.85)
        for(const [x,y,s] of [[269,34,1],[355,29,.8],[342,51,.55],[280,14,.35]])group(x,y,s,()=>path('M0 -7 L4 0 0 8 -4 0Z',glow,.5))
        stroke('M273 48 Q312 56 353 44',glow,.8,.45)
        break
    case 'WARLOCK': // A jagged rift and an ominous broken sanctuary.
        path('M237 76 L260 56 278 60 288 44 300 49 310 38 321 50 334 43 345 57 384 69 V88H237Z',mid)
        path('M286 65 L289 37 298 33 302 44 305 25 311 20 317 28 318 44 324 32 333 37 337 66Z',ink)
        path('M300 65 V48 L306 38 312 48 V65Z',glow,.65)
        path('M305 0 l-10 11 6 2 -9 11 8 -2 -4 12 13 -17 -7 2 10 -10 -5 -1 7 -8Z',glow,.63)
        path('M258 72 Q278 59 297 64 M316 65 Q341 60 357 72',glow,.22)
        break
    case 'DRUID': // Ancient world tree, tangled roots and a ring of stones.
        path('M248 74 Q275 60 297 65 T348 61 L384 72 V88H248Z',mid)
        path('M310 70 Q315 60 313 49 L306 40 295 36 306 37 314 43 315 32 305 24 317 29 321 17 324 30 336 23 326 35 326 43 339 36 349 35 336 41 327 50 Q326 61 335 70 L326 70 321 58 316 70Z',ink)
        for(const [x,y,s] of [[293,32,1],[304,24,1.3],[319,19,1.5],[336,25,1.3],[348,32,1],[319,34,1.2]]) group(x,y,s,()=>{path('M-16 2 Q-14 -5 -8 -5 Q-5 -12 1 -9 Q8 -13 12 -6 Q18 -5 17 2 Q8 6 0 3 Q-9 7 -16 2Z',mid);path('M-14 0 Q-12 -5 -7 -5 Q-3 -11 2 -8 Q9 -11 13 -4 Q3 -6 -3 -2Z',glow,.25)})
        for(const [x,y] of [[263,71],[275,69],[285,70],[351,70],[365,73]])path(`M${x} ${y} l1 -7 3 -2 3 2 v7Z`,ink)
        break
    }
    if (drawer) svg += '</g>'
    if (id==='winter' || id==='snow') {
        // Fine overhead swags frame the title rather than obscuring it.
        for (let x=0;x<384;x+=48) {
            stroke(`M${x} 1 Q${x+24} 12 ${x+48} 1`,'#21513c',2.4,.9)
            stroke(`M${x} 1 Q${x+24} 12 ${x+48} 1`,'#d8b75f',.35,.8)
            for (let dx=6;dx<48;dx+=8) {
                const y=1+22*(dx/48)*(1-dx/48)
                path(`M${x+dx} ${y} a.8 .8 0 1 0 1.6 0 a.8 .8 0 1 0 -1.6 0Z`,dx%16===6?'#ffcf76':'#e4554c',.95)
            }
        }
    }
    path('M0 80 Q45 70 87 81 T168 83 Q207 77 241 82 T309 80 Q351 73 384 79 V88H0Z',ink,.9)
    for(let i=0;i<42;i++){const x=rand(384),y=80+rand(8);path(`M${x} ${y} l${2+rand(6)} -${rand(2)} 3 1Z`,glow,rand(.13))}
    path('M0 0H384V88H0Z','url(#v)')
    return svg + '</svg>'
}

// Keep text legible across the drawer's title, count, and gear areas.
function contrast(r, g, b, paper, y) {
    const level = Math.sqrt(.21*r*r + .72*g*g + .07*b*b)
    const weight = Math.min(1, (256-y)/47)
    if (paper && level < 228) {
        const wash = (.45+.04*weight)*(228-level)/(248-level)
        return [r+(255-r)*wash, g+(245-g)*wash, b+(224-b)*wash]
    }
    if (!paper && level > 56) {
        const target = 56+19*(1-Math.exp((56-level)/19))
        const gain = 1-weight*(1-target/level)
        return [r*gain,g*gain,b*gain]
    }
    return [r,g,b]
}
function texture(id) {
    const w=1024,h=256, tga=Buffer.alloc(18+2*4*w*h)
    tga[2]=2; tga.writeUInt16LE(w,12); tga.writeUInt16LE(h*2,14); tga[16]=32; tga[17]=8
    let out=18
    for(const drawer of [true,false]) {
        const {pixels,width} = new Resvg(scene(id,drawer),{font:{loadSystemFonts:false}}).render()
        for(let y=h-1;y>=0;y--) for(let x=0;x<w;x++) {
            const rgb=[0,1,2].map(c=>{const i=8*(y*width+x)+c,j=i+4*width;return (pixels[i]+pixels[i+4]+pixels[j]+pixels[j+4])/4})
            const [r,g,b]=contrast(...rgb,id==='parchment',y)
            tga[out++]=Math.round(b);tga[out++]=Math.round(g);tga[out++]=Math.round(r);tga[out++]=255
        }
    }
    return tga
}
const output=join(__dirname,'..','SwicUI','Media','Gallery')
mkdirSync(output,{recursive:true})
for(const id of Object.keys(palettes)) {
    const file=id==='snow'?join(output,'..','Skies','winter.tga'):join(output,id+'.tga')
    writeFileSync(file,texture(id))
}
