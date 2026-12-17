// Original transparent decorative art. Rebuild with @resvg/resvg-js installed.
const { mkdirSync, writeFileSync } = require('node:fs')
const { join } = require('node:path')
const { Resvg } = require('@resvg/resvg-js')

// Each silhouette is drawn specifically for its theme; colors are baked in so
// the same artwork is legible over both the dark and parchment backgrounds.
const designs = {
    default:   ['d7b983','789db9','M4 27 Q5 5 27 4 M7 24 Q8 8 24 7','M13 5 L18 11 13 17 8 11Z'],
    citadel:   ['e6cd98','7998b7','M3 30 V3 H30 M7 25 V7 H25 M3 13 H8 M13 3 V8','M9 15 V8 L13 4 17 8 V15 L13 19Z'],
    ember:     ['e69a58','f8d28d','M3 30 L3 9 9 3 H30 M7 25 V11 L11 7 H25','M7 17 Q6 11 12 5 Q11 11 17 12 Q19 16 13 20 Q15 15 11 14Z'],
    parchment: ['865b35','bd8e55','M4 30 Q-1 9 11 5 Q18 2 29 4 M7 24 Q4 11 13 8 Q19 6 25 7','M6 18 Q11 15 8 10 Q11 5 15 8 Q17 11 13 14 Q19 14 20 9'],
    WARRIOR:   ['c8977e','f1bd93','M3 31 L3 10 10 3 H31 M6 24 L6 12 12 6 H24','M8 7 L17 16 M17 7 L8 16 M7 6 L10 7 8 10Z M18 6 L15 7 17 10Z'],
    PALADIN:   ['efcba3','f9e8c5','M3 30 Q3 3 30 3 M6 25 Q6 6 25 6','M13 4 L15 10 21 12 15 14 13 21 11 14 5 12 11 10Z'],
    HUNTER:    ['b5c780','dbd39a','M3 30 Q2 4 30 3 M6 25 Q5 7 25 6','M7 19 Q5 10 16 5 Q17 13 7 19 M8 18 L15 9 M12 12 L10 10 M12 12 L15 13'],
    ROGUE:     ['c3b283','eee0a7','M3 29 L3 8 8 3 H29 M6 24 V10 L10 6 H24','M8 5 L17 15 18 19 14 18 5 9Z M6 17 L17 6 M5 15 L8 18'],
    PRIEST:    ['dfd6b6','f5efdb','M3 30 Q3 3 30 3 M7 24 Q7 7 24 7','M13 5 Q21 12 13 20 Q5 12 13 5 M13 8 V17 M9 12 H17'],
    SHAMAN:    ['79b5ca','b7e4dc','M3 30 V11 L11 3 H30 M6 24 V13 L13 6 H24','M7 10 L14 5 11 11 18 10 10 20 12 13 6 14Z'],
    MAGE:      ['8acbe1','d8f3ff','M3 29 Q3 3 29 3 M7 24 Q7 7 24 7','M13 4 V20 M5 12 H21 M7 6 L19 18 M19 6 L7 18 M13 4 L11 7 M13 4 L15 7 M5 12 L8 10 M5 12 L8 14'],
    WARLOCK:   ['b89bd0','abdf92','M3 29 Q3 3 29 3 M7 24 Q7 7 24 7','M13 4 L15 10 21 10 16 14 18 20 13 16 8 20 10 14 5 10 11 10Z'],
    DRUID:     ['c79c68','b7ce86','M3 30 Q2 4 30 3 M6 25 Q5 7 25 6','M5 15 Q8 18 11 15 Q8 9 11 5 M21 15 Q18 18 15 15 Q18 9 15 5 M10 15 Q13 21 16 15 M13 15 V20'],
    alliance:  ['e9c978','91b8dc','M3 30 V3 H30 M7 25 V7 H25','M7 6 L19 6 19 13 Q18 18 13 20 Q8 18 7 13Z M10 10 L13 7 16 10 15 15 13 17 11 15Z'],
    winter:    ['8caec4','ffe0a2','M3 30 Q3 3 30 3 M7 25 Q7 7 25 7','M6 16 Q8 7 18 5 L15 10 21 12 15 14 13 20 11 14Z'],
    horde:     ['d5946e','d5b17a','M3 30 L3 9 9 3 H30 M7 24 V11 L11 7 H24','M6 6 L12 10 13 6 15 10 20 6 17 15 13 20 9 15Z M9 10 L13 14 17 10'],
}
const output = join(__dirname, '..', 'SwicUI', 'Media', 'Ornaments')
mkdirSync(output, { recursive: true })
// A short repeatable strip avoids stretching its engraving on wide windows.
// Each material shares a raised, shaded profile; individual inlays and organic
// silhouettes make the class and landscape styles recognizable at small sizes.
const inlays = {
    default: 'gem', citadel: 'stone', ember: 'flame', parchment: 'scroll',
    WARRIOR: 'rivets', PALADIN: 'sun', HUNTER: 'arrow', ROGUE: 'dagger',
    PRIEST: 'sun', SHAMAN: 'bolt', MAGE: 'crystal', WARLOCK: 'rune',
    DRUID: 'vine', alliance: 'shield', horde: 'spike', winter: 'holly',
}
const patterns = {
    gem: '<path d="M16 4l7 12-7 12-7-12z"/><circle cx="48" cy="16" r="4"/>',
    stone: '<path d="M3 5h24v22H3z M35 5h24v22H35z" fill="none" stroke-width="3"/><path d="M12 9h6v14h-6z M44 9h6v14h-6z"/>',
    flame: '<path d="M7 25Q1 18 12 6q-1 7 6 8 5 5-2 11-1-6-4-7-3 3-2 7z M39 25q-6-7 5-19-1 7 6 8 5 5-2 11-1-6-4-7-3 3-2 7z"/>',
    scroll: '<path d="M2 22q2-17 14-15 10 2 6 9-3 4-6 0 6 1 2-4-8-3-10 11 M34 22q2-17 14-15 10 2 6 9-3 4-6 0 6 1 2-4-8-3-10 11" fill="none" stroke-width="3"/>',
    rivets: '<path d="M0 8l9 8-9 8 M21 8l9 8-9 8 M32 8l9 8-9 8 M53 8l9 8-9 8" fill="none" stroke-width="4"/><circle cx="16" cy="16" r="3"/><circle cx="48" cy="16" r="3"/>',
    sun: '<path d="M16 3l3 9 9 4-9 4-3 9-3-9-9-4 9-4z M48 3l3 9 9 4-9 4-3 9-3-9-9-4 9-4z"/>',
    arrow: '<path d="M2 16h26 M17 7l10 9-10 9 M34 16h26 M49 7l10 9-10 9" fill="none" stroke-width="3"/>',
    dagger: '<path d="M2 16l19-8 8 8-8 8z M34 16l19-8 8 8-8 8z"/><path d="M12 10v12 M44 10v12" stroke="#16151b" stroke-width="2"/>',
    bolt: '<path d="M17 3L6 18h8l-2 11 15-17h-9z M49 3L38 18h8l-2 11 15-17h-9z"/>',
    crystal: '<path d="M16 3l9 13-9 13-9-13z M48 3l9 13-9 13-9-13z"/><path d="M16 5v22 M48 5v22" stroke="#e8ffff" stroke-width="1.5"/>',
    rune: '<path d="M5 23L16 5l11 18z M37 23L48 5l11 18z M7 11h18 M39 11h18" fill="none" stroke-width="3"/>',
    shield: '<path d="M8 6h16v11q-1 7-8 10-7-3-8-10z M40 6h16v11q-1 7-8 10-7-3-8-10z"/>',
    spike: '<path d="M2 7l14 9L2 25l8-9z M30 7l-14 9 14 9-8-9z M34 7l14 9-14 9 8-9z M62 7l-14 9 14 9-8-9z"/>',
    vine: '<path d="M-3 19 Q8 8 16 16 T35 16 T67 13" fill="none" stroke="#142a0d" stroke-width="6"/><path d="M-3 19 Q8 8 16 16 T35 16 T67 13" fill="none" stroke="#80b853" stroke-width="2.5"/><g fill="#63a53b" stroke="#b4d67b" stroke-width="1"><path d="M5 14Q4 4 14 5Q14 12 5 14z M16 16Q19 26 28 25Q28 17 16 16z M31 15Q31 4 41 5Q41 13 31 15z M43 17Q46 27 55 25Q54 17 43 17z M57 13Q57 4 66 5Q66 12 57 13z"/></g><path d="M6 13l6-6 M18 18l8 5 M33 13l6-6 M45 19l8 4 M59 12l5-5" fill="none" stroke="#d3e9a0" stroke-width="1"/>',
    holly: '<path d="M-2 17Q20 10 35 17T66 15" fill="none" stroke="#8fa77a" stroke-width="3"/><g fill="#3e8656" stroke="#a8c6a0" stroke-width="1"><path d="M4 14l-3-8 5 2 3-6 3 6 5-1-4 8z M24 18l-4 8 6-2 3 5 3-6 5 1-3-8z M42 14l-3-8 5 2 3-6 3 6 5-1-4 8z"/></g><g fill="#e94638" stroke="#ffbaa0" stroke-width="1"><circle cx="14" cy="16" r="2.5"/><circle cx="18" cy="14" r="2.5"/><circle cx="51" cy="17" r="2.5"/><circle cx="55" cy="15" r="2.5"/></g><path d="M4 20l-3 7 M8 19l-2 8 M39 20l-4 7 M43 20l-2 7 M57 10l5-7" stroke="#87b39e" stroke-width="1.4"/>',
}
function save(id, svg) {
    const pixels = new Resvg(svg, { font: { loadSystemFonts: false } }).render().pixels
    const tga = Buffer.alloc(18 + 128 * 128 * 4)
    tga[2] = 2; tga.writeUInt16LE(128, 12); tga.writeUInt16LE(128, 14); tga[16] = 32; tga[17] = 8
    let out = 18
    for (let y = 127; y >= 0; y--) for (let x = 0; x < 128; x++) {
        const i = (y * 128 + x) * 4
        const a = pixels[i+3]
        const straight = channel => a ? Math.min(255, Math.round(channel * 255 / a)) : 0
        tga[out++] = straight(pixels[i+2]); tga[out++] = straight(pixels[i+1])
        tga[out++] = straight(pixels[i]); tga[out++] = a
    }
    writeFileSync(join(output, id + '.tga'), tga)
}
for (const [id, [metal, light, frame, motif]] of Object.entries(designs)) {
    const strip = `<defs>
        <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1" gradientUnits="objectBoundingBox">
          <stop stop-color="#${light}"/><stop offset=".32" stop-color="#${metal}"/>
          <stop offset=".7" stop-color="#${metal}"/><stop offset="1" stop-color="#242127"/>
        </linearGradient>
        <linearGradient id="inlay" x1="0" y1="0" x2="0" y2="1" gradientUnits="objectBoundingBox">
          <stop stop-color="#fff9dc"/><stop offset=".4" stop-color="#${light}"/><stop offset="1" stop-color="#${metal}"/>
        </linearGradient>
      </defs><rect x="0" y="1" width="64" height="30" rx="2" fill="#101015"/>
      <path d="M0 5H64V27H0z" fill="url(#metal)"/>
      <path d="M0 6H64 M0 9H64" stroke="#${light}" stroke-width="2" opacity=".85"/>
      <path d="M0 25H64 M0 28H64" stroke="#15151b" stroke-width="2" opacity=".9"/>
      <path d="M0 12H64V23H0z" fill="#171b20" opacity=".6"/>
      <g fill="url(#inlay)" stroke="#${light}" stroke-width=".7" stroke-linejoin="round">${patterns[inlays[id]]}</g>`
    save(id + '_edge', `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 32" preserveAspectRatio="none">${strip}</svg>`)
    save(id + '_vertical', `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 32 64" preserveAspectRatio="none"><g transform="translate(32 0) rotate(90)">${strip}</g></svg>`)
    const organic = id === 'DRUID' ? patterns.vine : id === 'winter' ? patterns.holly : ''
    save(id, `<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 64 64">
      <g transform="scale(1.45)">
      <path d="${frame}" fill="none" stroke="#101015" stroke-width="9" stroke-linejoin="round"/>
      <path d="${frame}" fill="none" stroke="#${metal}" stroke-width="6" stroke-linejoin="round"/>
      <path d="${frame}" fill="none" stroke="#${light}" stroke-width="1.3" opacity=".9"/>
      <path d="${motif}" fill="#${metal}" stroke="#15151b" stroke-width="4" stroke-linejoin="round"/>
      <path d="${motif}" fill="none" stroke="#${light}" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
      ${organic ? `<g transform="translate(1 -1) scale(.5 .32)">${organic}</g>` : ''}
      <circle cx="3" cy="3" r="2.1" fill="#${light}"/>
      </g></svg>`)
}
