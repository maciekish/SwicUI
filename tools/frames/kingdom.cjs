// Hand-painted heraldry, architecture and elemental frame ornaments.
// Each image is self-contained because edges and corners are rendered separately.
const defs = (light, mid, dark, glow) => `<defs>
  <linearGradient id="metal" x1="0" y1="0" x2="0" y2="1"><stop stop-color="${light}"/><stop offset=".32" stop-color="${mid}"/><stop offset=".72" stop-color="${dark}"/><stop offset="1" stop-color="${mid}"/></linearGradient>
  <linearGradient id="blue" x1="0" y1="0" x2=".7" y2="1"><stop stop-color="#4681c4"/><stop offset=".48" stop-color="#153e7d"/><stop offset="1" stop-color="#081d48"/></linearGradient>
  <linearGradient id="glow" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff9c2"/><stop offset=".4" stop-color="${glow}"/><stop offset="1" stop-color="${dark}"/></linearGradient>
</defs>`

const frame = (light, mid, dark, glow) => {
  const d = defs(light, mid, dark, glow)
  return {
    d,
    edge: `${d}<path d="M0 15H144V32H0Z" fill="#10121b"/><path d="M0 17H144V28H0Z" fill="url(#metal)"/><path d="M0 17H144" stroke="${light}" stroke-width="1.4"/><path d="M0 27H144V32H0Z" fill="${dark}"/><path d="M0 28H144" stroke="#10121b" stroke-width="2"/>`,
    corner: `${d}<path d="M0 15H64V32H32V64H15V32H0Z" fill="#10121b"/><path d="M0 17H64V28H28V64H17V28H0Z" fill="url(#metal)"/><path d="M28 17H64 M17 28V64" fill="none" stroke="${light}" stroke-width="1.4"/><path d="M0 28H32V64H28V32H0Z" fill="${dark}"/><path d="M0 28H28V64" fill="none" stroke="#10121b" stroke-width="2"/>`
  }
}
const alliance = frame('#ffe7a0', '#bf8734', '#4b2a1b', '#f6ca54')
const citadel = frame('#c4d9e2', '#718a9b', '#303f50', '#ffc76c')
const paladin = frame('#fff7d4', '#d2ac5c', '#51445a', '#ff8dab')
const ember = frame('#fcb45e', '#a63b19', '#321b1d', '#ffb529')

module.exports = {
  alliance: {
    edge: `${alliance.edge}
      <g stroke="#101b31" stroke-width="2" stroke-linejoin="round">
        <path d="M7 15L18 7Q34 13 49 8L57 15 50 25Q32 21 17 27L19 21 7 24Z" fill="url(#blue)"/>
        <path d="M137 15L126 7Q110 13 95 8L87 15 94 25Q112 21 127 27L125 21 137 24Z" fill="url(#blue)"/>
        <path d="M14 14Q33 17 51 12 M130 14Q111 17 93 12" fill="none" stroke="#d5a841" stroke-width="1.4"/>
        <path d="M44 24Q50 19 54 20L51 15 55 10 59 12 62 7 67 9 70 5 75 8 79 5 82 10 87 8 90 13 94 13 92 18Q97 20 100 24L91 27H52Z" fill="url(#metal)"/>
        <path d="M58 19L62 15 61 11 67 13 72 10 77 13 83 11 82 15 86 19 83 25 72 28 61 25Z" fill="#77501e"/>
        <path d="M63 16L68 17 72 14 76 17 81 16 79 22 75 22 72 26 69 22 65 22Z" fill="#f9d870"/>
      </g><path d="M66 19h3m6 0h3 M70 22l2 1 2-1" fill="none" stroke="#382317" stroke-width="1.5" stroke-linecap="round"/>
      <path d="M50 24Q38 19 24 22 M94 24Q106 19 120 22 M57 13l4 2 M87 13l-4 2" fill="none" stroke="#ffe9a2" stroke-width="1.2"/>`,
    corner: `${alliance.corner}
      <path d="M4 17L9 7 17 9 21 3 28 9 36 7 34 17 43 22 36 27 34 35 26 34 21 43 16 35 8 36 10 28 3 23Z" fill="url(#metal)" stroke="#151928" stroke-width="2.5" stroke-linejoin="round"/>
      <path d="M10 13L21 9 32 13 31 24Q29 32 21 36 13 32 11 24Z" fill="url(#blue)" stroke="#f5cf72" stroke-width="1.8"/>
      <path d="M15 18l2-4 4 2 4-2 2 4 2 1-2 6-3-1-3 5-3-5-3 1-2-6z" fill="#e8bd57" stroke="#3a2918" stroke-width="1.2"/>
      <path d="M17 20l2 1m4 0l2-1m-5 4h2 M7 10l5 2 M29 10l5-1 M12 32l-2 3 M31 31l3 3" stroke="#fff0ad" stroke-width="1.2" fill="none"/>
      <path d="M39 19H64 M19 39V64" stroke="#f6d67b" stroke-width="1.2"/>
    `
  },
  citadel: {
    edge: `${citadel.edge}
      <g stroke="#1a2631" stroke-width="1.8" stroke-linejoin="round">
        <path d="M4 25V14H12V9H17V14H23V9H28V14H34V20H40V11H45V6H50V11H55V6H60V11H65V17H79V11H84V6H89V11H94V6H99V11H104V20H110V14H116V9H121V14H127V9H132V14H140V25Z" fill="url(#metal)"/>
        <path d="M41 25V12H64V25 M80 25V12H103V25" fill="#455e71"/>
        <path d="M59 25V17L64 13H80L85 17V25Z" fill="#536b7e"/>
        <path d="M50 23V17Q52 13 54 17V23Z M90 23V17Q92 13 94 17V23Z M68 24V19Q72 14 76 19V24Z" fill="url(#glow)"/>
      </g><path d="M7 17h25 M112 17h25 M42 14h21 M81 14h21 M5 24h34 M105 24h34 M59 21h7 M78 21h7" stroke="#d9e9ed" stroke-width="1" opacity=".8"/>
      <path d="M16 19v5 M27 16v4 M117 16v4 M128 19v5 M46 25v-3 M98 25v-3" stroke="#273c4d" stroke-width="1"/>`,
    corner: `${citadel.corner}
      <path d="M5 31V11H9V5H15V10H20V5H26V10H31V17H37V24H32V32H24V37H17V32Z" fill="url(#metal)" stroke="#182630" stroke-width="2.5" stroke-linejoin="round"/>
      <path d="M11 30V15H28V30Z" fill="#536d80" stroke="#293d4c" stroke-width="1.5"/>
      <path d="M15 27V20Q19 13 23 20V27Z" fill="url(#glow)" stroke="#263845" stroke-width="1.5"/>
      <path d="M7 12h22 M12 16h15 M6 30h27 M14 31v4 M30 18h6 M18 8h2" stroke="#d6e8ed" stroke-width="1.2" fill="none"/>
      <path d="M34 19H64 M19 36V64" stroke="#b7cfda" stroke-width="1.2"/>
    `
  },
  PALADIN: {
    edge: `${paladin.edge}
      <g stroke="#282234" stroke-width="2" stroke-linejoin="round">
        <path d="M10 24L53 10 56 14 13 28Z M134 24L91 10 88 14 131 28Z" fill="url(#metal)"/>
        <path d="M42 7L48 4 52 8 59 6 62 13 56 16 55 21 48 22 44 17 37 17 36 11Z M102 7L96 4 92 8 85 6 82 13 88 16 89 21 96 22 100 17 107 17 108 11Z" fill="#d9e4ed"/>
        <path d="M45 11l9-3 3 7-9 3z M99 11l-9-3-3 7 9 3z" fill="url(#metal)"/>
        <path d="M59 8L72 4 85 8V17Q84 24 72 28 60 24 59 17Z" fill="url(#metal)"/>
        <path d="M63 10L72 7 81 10V17Q80 21 72 24 64 21 63 17Z" fill="#853c58"/>
      </g><path d="M72 8l1.8 5 5.2 1.5-5.2 1.6L72 22l-1.8-5.9-5.2-1.6 5.2-1.5z" fill="#ffb5c5" stroke="#ffedcb" stroke-width=".8"/>
      <path d="M39 11l7-2 M105 11l-7-2 M15 24l24-8 M129 24l-24-8" stroke="#fff6d2" stroke-width="1.2" fill="none"/>`,
    corner: `${paladin.corner}
      <path d="M9 34L31 12 35 16 13 38Z" fill="url(#metal)" stroke="#242331" stroke-width="2"/>
      <path d="M22 8L27 3 33 6 36 4 40 9 37 13 40 17 35 22 31 19 27 21 22 16 24 13Z" fill="#d9e7ed" stroke="#242331" stroke-width="2" stroke-linejoin="round"/>
      <path d="M27 9l5-3 5 5-5 5-5-4z" fill="url(#metal)" stroke="#7c6654" stroke-width="1"/>
      <path d="M7 12L19 8 30 12V21Q28 29 19 34 10 29 8 21Z" fill="url(#metal)" stroke="#242331" stroke-width="2.2"/>
      <path d="M11 14l8-3 7 3v7q-1 5-7 8-6-3-7-8z" fill="#924960" stroke="#fff0c6" stroke-width="1"/>
      <path d="M19 12l2 6 5 2-5 2-2 6-2-6-5-2 5-2z" fill="#ffcad1" stroke="#fff5d6" stroke-width=".7"/>
      <path d="M39 19H64 M19 39V64" stroke="#fff1c2" stroke-width="1.2"/>
    `
  },
  ember: {
    edge: `${ember.edge}
      <path d="M4 22L9 17 16 19 24 12 34 16 44 9 52 15 61 12 70 17 79 12 88 15 97 9 108 16 119 12 128 19 136 17 140 22V28H4Z" fill="#33282b" stroke="#151519" stroke-width="2" stroke-linejoin="round"/>
      <path d="M4 22L19 22 27 17 36 20 47 14 53 20 64 17 72 22 80 17 91 20 97 14 108 20 117 17 125 22 140 22" fill="none" stroke="#97604b" stroke-width="1.3"/>
      <path d="M9 25Q18 22 25 24Q32 26 40 20Q47 14 44 6Q52 9 55 17Q59 11 57 4Q68 11 65 19Q72 15 72 8Q72 15 79 19Q76 11 87 4Q85 11 89 17Q92 9 100 6Q97 14 104 20Q112 26 119 24Q126 22 135 25Q122 29 111 26Q99 24 92 27H52Q45 24 33 26Q22 29 9 25Z" fill="#df4913" stroke="#4c2118" stroke-width="1.4"/>
      <path d="M28 25Q43 24 49 17Q49 23 56 23Q64 23 62 14Q69 19 72 24Q75 19 82 14Q80 23 88 23Q95 23 95 17Q101 24 116 25Q99 27 91 25Q82 24 72 28Q62 24 53 25Q45 27 28 25Z" fill="url(#glow)"/>
      <path d="M5 25l12-2 6 2 M139 25l-12-2-6 2 M38 18l5-3 M106 18l-5-3" fill="none" stroke="#ffbc63" stroke-width="1"/>`,
    corner: `${ember.corner}
      <path d="M4 29L5 18 11 14 10 9 18 5 23 9 29 7 35 14 32 21 37 26 30 31 27 37 19 33 12 36Z" fill="#392c2d" stroke="#151519" stroke-width="2.5" stroke-linejoin="round"/>
      <path d="M6 25Q7 17 14 12Q12 20 18 20Q22 18 20 7Q30 14 27 21Q31 19 32 15Q37 23 30 29Q25 34 18 32Q10 32 6 25Z" fill="#df4b13" stroke="#702518" stroke-width="1.5"/>
      <path d="M12 27Q12 22 17 19Q16 25 21 25Q25 24 24 17Q30 23 27 28Q22 33 16 30Z" fill="url(#glow)"/>
      <path d="M5 20l4-4 M11 10l5-3 M28 10l4 4 M30 30l-3 5 M36 20H64 M20 36V64" fill="none" stroke="#ffb76a" stroke-width="1.2"/>
    `
  }
}
