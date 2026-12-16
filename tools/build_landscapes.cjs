// Original vector backdrops for SwicUI. No game assets or font dependencies.
// Rebuild: npm install --prefix /tmp/skies --ignore-scripts --no-save @resvg/resvg-js@2.6.2
// NODE_PATH=/tmp/skies/node_modules node tools/build_landscapes.cjs
const { mkdirSync, writeFileSync } = require('node:fs')
const { join } = require('node:path')
const { Resvg } = require('@resvg/resvg-js')

// Ceiling, horizon, reflected light, distant hills, silhouettes, foreground.
// Compose at 384×88. The drawer sees only y=24…66; keep landmarks to the
// right in the full view and in the gap before the drawer count.
const colors = {
    citadel:   '101a30 526685 d9c495 384b66 17283d 0c1627',
    ember:     '21141e 913325 ffaa5c 703235 351d29 190f19',
    parchment: 'f9efd8 e6c99d fff5ce d3b78e b6926d 876146',
    alliance:  '081a42 3367ad ffd57a 244676 112d56 06152d',
    horde:     '270e19 99291f fe9b48 6b2430 401725 180a13',
    WARRIOR:   '231626 923735 ffbc6d 63343b 331e29 180f19',
    PALADIN:   '311d3e a8596b ffda92 73455d 351f3c 1e1428',
    HUNTER:    '0c2227 588778 d5e398 355d56 153337 081f24',
    ROGUE:     '141829 725343 edb465 493945 201e2c 100f1c',
    PRIEST:    '182039 7887a5 fff5d6 4c557d 262b48 12192f',
    SHAMAN:    '0d1734 2865a0 8fe5ff 294579 11254a 09132b',
    MAGE:      '18143d 416abe 61f2fb 394481 1c2053 100f31',
    WARLOCK:   '150c2c 74469d a1ff98 493367 221338 100b20',
    DRUID:     '2d1928 ac5332 ffd364 85402c 371f27 1d1320',
}

function landscape(id, drawer) {
    const [sky, haze, glow, far, near, ink] = colors[id].split(' ').map(hex => '#' + hex)
    let seed = [...id].reduce((hash, c) => hash * 31 + c.charCodeAt(0), 0)
    const rand = n => n * ((seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0) / 4294967296)
    const paper = id === 'parchment'
    let svg = `<svg xmlns="http://www.w3.org/2000/svg" width="2048" height="512"
        viewBox="0 0 384 88" preserveAspectRatio="none">
        <defs>
          <linearGradient id="sky" x2="0" y2="1">
            <stop stop-color="${sky}"/><stop offset=".82" stop-color="${haze}"/>
          </linearGradient>
          <radialGradient id="mist" cx="${drawer ? .535 : .8}" cy=".76" r=".48" gradientTransform="translate(0,-.38) scale(1,1.5)">
            <stop stop-color="${glow}"/><stop offset=".53" stop-color="${haze}" stop-opacity=".44"/>
            <stop offset="1" stop-color="${haze}" stop-opacity="0"/>
          </radialGradient>
          <linearGradient id="shade">
            <stop stop-color="${sky}" stop-opacity=".18"/>
            <stop offset=".32" stop-color="${sky}" stop-opacity=".68"/>
            <stop offset="${drawer ? .53 : .84}" stop-color="${sky}" stop-opacity="0"/>
            <stop offset="1" stop-color="${sky}" stop-opacity=".17"/>
          </linearGradient>
        </defs>
        <rect width="384" height="88" fill="url(#sky)"/>
        <rect width="384" height="88" fill="url(#mist)"/>`
    function shape(d, fill, opacity = 1) {
        svg += `<path d="${d}" fill="${fill}" opacity="${opacity}"/>`
    }
    function at(x, y, size, draw) {
        svg += `<g transform="translate(${x} ${y}) scale(${size})">`
        draw()
        svg += '</g>'
    }

    // Thin windswept clouds; multiple scales keep the horizon from looking tiled.
    for (let i = 0; i < 27; i++) {
        at(rand(450) - 80, rand(53), .25 + rand(1.1), () => {
            shape('M0 4 Q32 -1 52 1 T102 -4 Q86 2 65 2 T0 4', i % 3 ? glow : sky, .025 + rand(.09))
        })
    }

    // Irregular ridgelines defined by their summits. Add a face of reflected
    // light under each rise, then return the exact contours for tree placement.
    function ridge(summits, color, roughness) {
        const heights = []
        const faces = []
        for (let i = 2; i < summits.length; i += 2) {
            const [x0, y0, x1, y1] = summits.slice(i - 2, i + 2)
            for (let x = x0; x < x1; x++) {
                const jitter = Math.sin(x * .45) + rand(2.4) - 1.2
                heights.push(y0 + (x - x0) / (x1 - x0) * (y1 - y0) + roughness * jitter)
            }
            if (y1 < y0) {
                const face = heights.slice(x0).map((y, j) => [x0 + j, y]).join(' ')
                faces.push(`M${face} L${x1 - 4} ${y1 + 5} l1 -1 L${x0 + 5} ${y0}`)
            }
        }
        shape('M' + heights.map((y, x) => [x, y]).join(' ') + ' H384 V89 H0Z', color)
        for (const d of faces) shape(d, glow, .12)
        return heights
    }
    function firs(land, color, height, step) {
        for (let x = 0; x < 384; x += 1 + rand(step)) {
            const h = height * (.12 + rand(.88))
            at(x, land[Math.floor(x)] + 2, h / 24, () => {
                shape('M0 -24 L2 -16 1 -17 3 -12 1 -13 4 -7 2 -8 5 -3 2 -4 5 0 -5 0 -3 -4 -5 -3 -2 -9 -4 -8 -1 -14 -3 -13 -1 -18 -2 -17Z', color)
            })
        }
    }

    // Architecture shared between the keeps; sizes and silhouettes vary per city.
    function tower(x, y, scale, color, roof) {
        at(x, y, scale, () => {
            shape('M-5 2 L-4 -23 -6 -26 -6 -28 6 -28 6 -26 4 -23 5 2Z', color)
            shape('M-5 0 L-4 -23 -6 -26 -6 -28 -1 -28 -2 0Z', haze, .28)
            if (roof === 'spire') {
                shape('M-7 -27 Q-2 -31 0 -52 Q2 -31 7 -27Z', color)
                shape('M-7 -27 Q-2 -31 0 -52 L-2 -28Z', glow, .14)
            } else if (roof === 'dome') {
                shape('M-6 -27 C-8 -37 -1 -34 0 -43 C1 -34 8 -37 6 -27Z', color)
            } else {
                shape('M-6 -27 v-4 h2 v2 h3 v-2 h2 v2 h3 v-2 h2 v4Z', color)
            }
            for (const dx of [-2.8, .2, 2]) {
                shape(`M${dx} -17 v-4 l.5 -1 .5 1 v4Z`, glow, .3 + rand(.48))
            }
            shape('M-5 -24 h10 v1 h-10Z M-4 -14 h8 v.7 h-8Z', ink, .64)
        })
    }
    function standard(x, y, scale, cloth) {
        at(x, y, scale, () => {
            shape('M0 -7 L.65 0 1 48 -1 48 -.65 0Z', ink)
            shape('M0 0 C-10 -5 -12 6 -28 1 L-21 7 -32 12 Q-23 15 -16 12 T0 13Z', cloth)
            shape('M0 0 C-10 -5 -12 6 -28 1 Q-19 7 -10 3 T0 4Z', glow, .21)
            shape('M-9 2 L-7 9 -15 12 -11 8Z', glow, .38)
        })
    }

    const distant = ridge([0,54, 18,44, 53,60, 80,52, 122,63, 151,55, 202,66,
        227,49, 244,58, 264,39, 285,56, 302,42, 325,53, 349,38, 362,44, 384,28], far, .94)
    if (paper || id === 'HUNTER' || id === 'DRUID') firs(distant, far, 6, 2)
    shape('M0 65 Q110 73 210 58 T384 66 V80 H0Z', glow, .1)

    if (id === 'HUNTER') {
        const slope = ridge([0,63, 33,49, 102,78, 158,80, 215,74, 279,61, 319,54, 367,38, 384,44], near, .68)
        firs(slope, near, 18, 4)
    }

    if (id === 'alliance') {
        // Calm harbor, broken reflections below the waterline.
        shape('M0 54 H384 V88 H0Z', near)
        for (let i = 0; i < 220; i++) {
            const x = rand(384), y = 54 + rand(34)
            shape(`M${x} ${y} l${3 + rand(18)} -.25 -7 .67Z`, i % 2 ? glow : haze, rand(.42))
        }
    }

    // Recompose the same scene around x=205 for the short bar. Pin the
    // landmark to the hillcrest rather than cropping the roof or steeple.
    if (drawer) {
        // Wide skylines and the canopy must also fit between the brand and
        // a three-digit count. Keep vertical detail when narrowing the scene.
        const width = { alliance:.50, DRUID:.49, ROGUE:.43 }[id] || .72
        svg += `<g transform="translate(205 61) scale(${width} .66) translate(-314 -63)">`
    }
    switch (id) {
    case 'citadel':
        tower(301, 63, .82, near, 'spire')
        tower(330, 60, .72, near, 'spire')
        shape('M290 68 V49 L298 44 306 45 316 28 327 43 337 47 V68Z', near)
        tower(317, 61, 1.08, near, 'spire')
        for (let x = 289; x < 345; x += 13) tower(x, 70, .73, ink, 'keep')
        shape('M281 69 V56 H349 V69Z', ink)
        for (let x = 281; x < 349; x += 4) shape(`M${x} 57 v-3 h2 v3Z`, ink)
        shape('M309 66 V59 Q314 49 319 59 V66Z', glow, .47)
        standard(330, 23, .44, near)
        break
    case 'ember':
        shape('M197 73 L253 57 286 48 302 34 310 36 318 33 341 49 365 54 384 45 407 81 V88 H190Z', near)
        shape('M300 35 Q309 39 320 34 L316 38 321 40 317 43 336 52 352 54 336 54 315 45 307 50 313 42 311 39 305 39 279 54Z', '#f36528')
        shape('M302 35 L310 36 318 34 315 38 317 42 314 41 309 38 291 47Z', glow)
        shape('M303 35 Q311 21 280 17 C260 13 279 13 229 1 H347 C313 9 310 15 322 23 Q330 29 317 33Z', ink, .44)
        for (let i = 0; i < 60; i++) {
            const x = 297 + rand(31), y = 6 + rand(32)
            shape(`M${x} ${y} l-.8 -1.7 .2 1.7Z`, glow, rand(.68))
        }
        shape('M331 72 V56 L337 54 339 40 342 40 344 51 349 50 350 35 353 35 355 49 371 45 371 54 392 72 V78Z', ink)
        for (let x = 337; x < 365; x += 4) shape(`M${x} 61 v-5 l1 -1 1 1 v5Z`, glow, .55)
        break
    case 'parchment':
        ridge([0,64, 38,43, 49,58, 120,77, 214,68, 257,49, 271,56,
            291,41, 300,45, 316,19, 339,52, 359,37, 384,67], near, .79)
        shape('M266 60 L291 39 300 43 316 17 337 50 319 32 324 49 315 33 309 41 311 32 298 54 292 46Z', sky, .92)
        for (let x = 274; x < 366; x += 3) {
            shape(`M${x} ${36 + .55 * Math.abs(316 - x) + rand(7)} l-8 15 7 -10Z`, ink, .42)
        }
        shape('M207 60 Q245 53 301 57 T384 61 L300 66 345 62 222 67Z', sky, .74)
        break
    case 'alliance':
        // A lit quay and a pair of square-rigged ships, backed by the royal keep.
        shape('M324 56 L333 48 341 37 364 38 395 56Z', near)
        for (const [x, scale] of [[334, .49], [347, .76], [359, .59], [373, .41]]) {
            tower(x, 54, scale, ink, 'spire')
        }
        standard(347, 13, .32, '#d69933')
        shape('M323 56 V50 H363 L389 56Z', ink)
        for (let x = 332; x < 364; x += 5) shape(`M${x} 54 q1 -6 2 0Z`, glow)
        for (const [x, y, scale] of (drawer ? [[305, 65, 1.13]] : [[267, 58, .48], [305, 65, 1.13]])) {
            at(x, y, scale, () => {
                shape('M-20 -8 Q-12 -6 7 -7 L10 -10 17 -10 15 -1 -13 0Z M-26 -12 L-15 -7 -16 -6Z', ink)
                shape('M-13 -5 H14 L12 -4Z M6 -8 H15 V-7 H6Z', glow, .66)
                for (const [mast, size] of [[-10, .67], [1, 1], [12, .57]]) {
                    at(mast, -7, size, () => {
                        shape('M-1 1 L0 -39 1 1Z M-8 -17 H8 V-16 H-8Z M-6 -29 H6 V-28 H-6Z', ink)
                        shape('M-5 -28 Q-9 -23 -6 -19 L5 -19 Q3 -23 5 -28Z M-7 -16 Q-11 -8 -7 -3 L6 -3 Q3 -10 7 -16Z', glow)
                        shape('M-5 -28 Q-9 -23 -6 -19 H-4 Q-6 -24 -5 -28Z M-7 -16 Q-11 -8 -7 -3 H-4 Q-8 -7 -7 -16Z', near, .51)
                        shape('M-6 -7 Q2 -11 6 -7 L5 -6 Q1 -9 -6 -6Z', near, .66)
                        shape('M0 -37 Q-5 -40 -12 -34 L-6 -34 Q-2 -36 0 -33Z', '#e8a934')
                    })
                }
                shape('M-25 -12 Q-14 -21 -12 -27 L-17 -10Z M11 -9 L15 -21 18 -10Z', glow, .64)
                shape('M-18 2 H12 L6 3Z M-4 5 H16 L-11 6Z', ink)
            })
        }
        break
    case 'horde':
        // Terraced canyon walls and two timber watchtowers flanking the pass.
        shape('M246 69 L252 46 260 42 263 26 277 24 284 31 288 51 362 45 364 17 377 21 383 47 395 62 V76Z', far)
        shape('M253 46 L258 42 263 26 260 36 267 34 263 45Z M364 17 L377 21 371 23 368 38Z', glow, .2)
        shape('M245 77 L263 49 302 52 310 40 318 40 329 52 366 46 380 70Z', near)
        for (let x = 264; x < 366; x += 4) {
            shape(`M${x} 57 v-12 l${rand(6) - 3} -${rand(11) + 3} L${x+4} 45 v15Z`, ink)
        }
        shape('M283 65 L296 37 313 31 333 37 346 69Z', ink)
        shape('M304 68 L307 47 314 42 321 47 324 68Z', haze)
        shape('M308 64 L310 51 314 47 318 51 320 64Z', glow, .46)
        shape('M302 41 L314 35 327 41 314 39Z', glow, .52)
        for (const x of [294, 334]) {
            at(x, 63, 1, () => {
                shape('M-12 0 L-6 -27 -10 -30 -10 -37 10 -37 10 -30 6 -27 12 0Z', ink)
                shape('M-14 -35 L-6 -39 0 -47 6 -39 14 -35Z', '#ac241c')
                shape('M-10 -36 L-15 -47 -5 -38 0 -53 4 -38 13 -45 10 -36 8 -35 -8 -35Z', ink)
                shape('M-9 -35 H9 V-32 H-9Z', glow, .64)
                shape('M-5 -29 H5 L4 -9 0 -14 -4 -8Z', '#b82018')
                shape('M-5 -28 H5 V-27 H-5Z M-1 -26 L2 -24 -1 -17Z', glow, .53)
            })
        }
        shape('M282 60 Q268 43 276 33 Q277 48 294 58Z M345 60 Q358 43 351 32 Q349 47 335 58Z', glow, .7)
        break
    case 'WARRIOR':
        tower(292, 68, .8, near, 'keep')
        tower(342, 68, 1, near, 'keep')
        shape('M290 68 V50 H351 V68Z', near)
        for (let x = 290; x < 349; x += 8) shape(`M${x} 51 v-5 h4 v5Z`, near)
        standard(301, 40, .6, ink)
        standard(343, 29, .58, ink)
        standard(323, 20, 1.2, '#591820')
        for (let x = 248; x < 384; x += 9) {
            shape(`M${x} ${76 - (x-247)*.08 + rand(5)} l-8 -24 4 5 -1 1 8 19Z`, ink)
        }
        break
    case 'PALADIN':
        for (const [x, scale] of [[290,.62], [299,.82], [312,1.13], [324,.83], [335,.65]]) {
            tower(x, 66, scale, near, 'spire')
        }
        shape('M291 70 V53 L312 32 334 53 V70Z', near)
        for (const d of [-2,-1,0,1,2]) {
            const h = 20 - 4 * Math.abs(d)
            shape(`M${310 + 5*d} 64 v-${h} l2 -4 2 4 v${h}Z`, glow, .59)
        }
        for (const x of [292,301,323,332]) tower(x, 70, .64, ink, 'spire')
        break
    case 'HUNTER':
        shape('M301 55 L303 35 H312 L314 55 H312 L307 45 302 55Z M303 48 L307 43 304 39Z M311 47 V39 L308 43Z', ink)
        shape('M299 29 L307 23 316 29 H313 V34 H315 V37 H299 V34 H301 V29Z', ink)
        shape('M303 29 H311 V34 H303Z', glow, .65)
        standard(307, 19, .33, near)
        break
    case 'ROGUE':
        for (let x = 226; x < 384; x += 11) {
            const y = 37 + rand(27)
            at(x, y, .7 + rand(.57), () => {
                shape('M-8 35 V1 L-10 1 -4 -5 -4 -12 -1 -12 -1 -7 1 -9 10 0 8 0 8 35Z', near)
                shape('M-8 35 V1 L0 -8 V35Z', ink, .42)
                for (const dx of [-5,-1,3]) shape(`M${dx} 5 h2 v3 h-2Z`, glow, rand(.8))
            })
        }
        tower(316, 62, .98, ink, 'spire')
        shape('M290 46 Q305 57 318 35 Q335 56 350 31 Q335 57 318 36 Q304 58 290 46', ink)
        break
    case 'PRIEST':
        tower(294, 63, .76, near, 'dome')
        tower(333, 63, .76, near, 'dome')
        shape('M290 67 V48 H337 V67Z M299 46 C299 26 311 32 314 15 C317 32 329 26 329 46Z', near)
        shape('M300 41 Q301 32 314 23 Q303 33 306 38Z', glow, .35)
        shape('M300 45 H328 V48 H300Z', ink)
        for (let x = 295; x < 335; x += 6) shape(`M${x} 62 v-8 q1.5 -7 3 0 v8Z`, glow, .57)
        break
    case 'SHAMAN':
        shape('M268 18 Q282 20 288 14 Q297 17 305 10 Q331 3 345 17 Q362 14 370 20 Q310 17 301 25 Q281 22 268 18Z', sky, .62)
        shape('M328 2 L302 20 310 17 296 36 306 32 300 60 309 30 299 34 314 15 306 17Z', glow, .39)
        shape('M307 21 L291 23 284 35 291 22Z M308 31 L323 30 321 35 343 44 320 36 322 31Z', glow, .44)
        shape('M249 62 L267 53 270 43 289 42 292 57 315 63 321 51 324 25 342 24 344 29 340 30 345 45 352 47 354 33 359 31 364 52 384 41 400 69 V76 H246Z', near)
        shape('M321 51 L324 25 332 24 327 30 326 49 331 33 328 51Z', glow, .24)
        break
    case 'MAGE':
        shape('M206 15 Q252 12 271 22 T353 7 Q314 35 279 28 T206 15Z', glow, .13)
        shape('M221 20 Q246 12 274 25 T358 3 Q319 37 277 26 T221 20Z', glow, .17)
        tower(288, 64, .72, near, 'spire')
        tower(340, 57, .5, near, 'spire')
        shape('M283 51 Q314 46 342 37 V43 Q313 47 291 69 H284Z', near)
        at(314, 62, 1, () => {
            shape('M-10 0 Q-2 -21 -11 -31 L-7 -29 -6 -38 0 -55 6 -38 7 -29 11 -31 Q2 -21 10 0Z', ink)
            shape('M-9 -33 Q-1 -42 0 -55 Q1 -42 9 -33Z', near)
            shape('M-5 -32 L-2 -34 -3 -25Z M-1 -34 L0 -38 1 -34 0 -24Z M2 -34 L5 -32 3 -25Z M-6 -14 Q1 -24 12 -22 Q1 -21 -6 -14Z', glow, .75)
        })
        break
    case 'WARLOCK':
        shape('M268 72 L286 44 287 34 298 47 295 16 304 27 314 51 327 26 330 42 345 13 342 37 356 33 352 46 384 40 402 73 V80Z', near)
        shape('M301 62 L306 52 302 32 313 49 324 32 319 57 328 44 319 63Z', glow, .57)
        shape('M264 76 L275 49 288 54 281 25 301 47 316 75 340 29 337 53 362 33 384 71 361 78 290 80Z', ink)
        shape('M289 48 L282 28 296 46 290 44 298 61Z M331 55 L339 34 336 52 333 52Z', haze, .62)
        break
    case 'DRUID':
        for (const [x,y,s] of (drawer ? [[314,67,.84]] : [[6,74,.74],[377,68,.86],[302,67,1]])) {
            at(x, y, s, () => {
                shape('M-24 0 Q11 -7 -7 -27 L-32 -39 Q-16 -36 -10 -34 L-19 -48 -3 -32 Q2 -30 9 -55 L6 -32 32 -48 Q2 -25 7 -15 Q9 -3 31 0Z', ink)
                shape('M-9 -1 Q10 -8 -6 -30 Q15 -7 -9 -1Z', haze, .67)
                for (const [u,v] of [[-32,-42],[-15,-50],[10,-57],[31,-47],[8,-40]]) {
                    at(u, v, .68 + rand(.55), () => {
                        shape('M-23 2 L-16 -1 -18 -3 -9 -4 -10 -6 1 -9 10 -8 15 -5 13 -5 20 -2 16 1 23 4 9 6 13 8 0 7 -5 10 -11 7 -18 7 -14 5Z', near)
                        shape('M-21 1 L-13 -3 -7 -4 4 -10 12 -8 16 -6 11 -4 22 -2 11 1 4 -1 -8 3Z', haze, .77)
                    })
                }
            })
        }
        break
    }

    if (drawer) svg += '</g>'

    const trees = id === 'HUNTER' || id === 'DRUID' || paper
    if (id === 'alliance') {
        ridge([0,55, 32,62, 55,76, 102,80, 168,92, 283,96, 351,83, 384,64], ink, .52)
    } else {
        const foreground = ridge(drawer
            ? [0,60, 55,70, 90,72, 124,68, 151,57, 179,59, 203,61, 226,59,
               244,53, 276,66, 322,63, 356,58, 384,47]
            : [0,57, 33,68, 90,79, 150,82, 201,77, 245,68,
               272,72, 310,60, 338,63, 356,58, 384,47], ink, .74)
        if (trees || ['citadel','MAGE','PALADIN','PRIEST'].includes(id)) {
            firs(foreground, ink, trees ? 12 : 6, 2)
        }
        if (id === 'HUNTER') {
            firs(foreground, ink, 26, 15)
        }
    }
    shape('M0 0H384V88H0Z', 'url(#shade)')
    return svg + '</svg>'
}

// The gear and count share the illustrated area in the drawer. Compress the
// extremes there; roll the effect off gently below the last line of text.
function contrast(r, g, b, paper, y) {
    const level = Math.sqrt(.21*r*r + .72*g*g + .07*b*b)
    const weight = Math.min(1, (256 - y) / 47)
    if (paper && level < 228) {
        const wash = (.81 + .05 * weight) * (228 - level) / (248 - level)
        return [r + (255-r)*wash, g + (245-g)*wash, b + (224-b)*wash]
    }
    if (!paper && level > 56) {
        const target = 56 + 19 * (1 - Math.exp((56 - level) / 19))
        const gain = 1 - weight * (1 - target / level)
        return [r*gain, g*gain, b*gain]
    }
    return [r, g, b]
}

// Supersample the paths, then pack bottom-up BGRA in an uncompressed WoW TGA.
function texture(id) {
    const w = 1024, h = 256
    const tga = Buffer.alloc(18 + 2 * 4 * w * h)
    tga[2] = 2
    tga.writeUInt16LE(w, 12)
    tga.writeUInt16LE(h * 2, 14)
    tga[16] = 32
    tga[17] = 8
    let out = 18
    // Bottom half of the atlas holds the drawer; the top half is the window.
    for (const drawer of [true, false]) {
        const svg = landscape(id, drawer)
        const { pixels, width } = new Resvg(svg, { font: { loadSystemFonts: false } }).render()
        for (let y = h - 1; y >= 0; y--) {
            for (let x = 0; x < w; x++) {
                const rgb = [0, 1, 2].map(c => {
                    const i = 8 * (y * width + x) + c
                    const j = i + 4 * width
                    return (pixels[i] + pixels[i+4] + pixels[j] + pixels[j+4]) / 4
                })
                const [r, g, b] = contrast(...rgb, id === 'parchment', y)
                tga[out++] = Math.round(b)
                tga[out++] = Math.round(g)
                tga[out++] = Math.round(r)
                tga[out++] = 255
            }
        }
    }
    return tga
}

const output = join(__dirname, '..', 'SwicUI', 'Media', 'Skies')
mkdirSync(output, { recursive: true })
for (const id of Object.keys(colors)) writeFileSync(join(output, id + '.tga'), texture(id))
