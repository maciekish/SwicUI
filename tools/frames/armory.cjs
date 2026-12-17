// Original weapon and faction carvings. Each fragment is self-contained because
// the renderer rasterizes the edge and corner as separate images.
const steel = `<linearGradient id="steel" x2="0" y2="1"><stop stop-color="#f5f7ed"/><stop offset=".32" stop-color="#a5bac1"/><stop offset=".54" stop-color="#52616d"/><stop offset=".72" stop-color="#c9d8d7"/><stop offset="1" stop-color="#33434b"/></linearGradient>`
const bone = `<linearGradient id="bone" x2="0" y2="1"><stop stop-color="#fff1c5"/><stop offset=".5" stop-color="#c0a46d"/><stop offset="1" stop-color="#66513c"/></linearGradient>`
const gem = `<linearGradient id="gem" x2=".8" y2="1"><stop stop-color="#c0ffd1"/><stop offset=".35" stop-color="#2ec981"/><stop offset=".7" stop-color="#07583d"/><stop offset="1" stop-color="#073629"/></linearGradient>`
const ink = '#11151b'

const ROGUE = {
  edge: `<defs>${steel}${gem}<linearGradient id="leather" x2="0" y2="1"><stop stop-color="#66516c"/><stop offset=".48" stop-color="#251c2b"/><stop offset="1" stop-color="#151319"/></linearGradient></defs>
    <path d="M0 20H144V32H0Z" fill="url(#leather)"/><path d="M0 28H144V32H0Z" fill="#18131b"/><path d="M0 28H144" stroke="#79677b" stroke-width="1"/>
    <path d="M0 22H144" stroke="#a18aa2" stroke-width=".8" opacity=".5"/>
    <path d="M7 17Q7 12 12 12H34L41 14V25L34 27H12Q7 27 7 22Z" fill="#39253f" stroke="${ink}" stroke-width="2"/>
    <path d="M12 13l8 12 M20 13l8 12 M28 13l7 11" stroke="#a98bb2" stroke-width="2.5"/><path d="M12 14l8 12 M20 14l8 12 M28 14l6 10" stroke="#4e355c" stroke-width="1"/>
    <path d="M5 16l4-3 4 6-4 6-4-3z" fill="url(#steel)" stroke="${ink}" stroke-width="1.5"/><path d="M6 19l3-3 2 3-2 3z" fill="url(#gem)"/>
    <path d="M41 15Q45 12 43 7Q51 10 50 17L130 16L140 19L130 22L50 22Q51 29 43 31Q46 26 41 23Z" fill="url(#steel)" stroke="${ink}" stroke-width="2" stroke-linejoin="round"/>
    <path d="M51 17L130 16 139 19 53 19Z" fill="#f2faf4"/><path d="M52 20L138 19 130 22 51 22Z" fill="#788f97"/><path d="M55 19H129" stroke="#40535c" stroke-width=".8"/>
    <path d="M43 8Q46 15 43 17M43 22Q47 25 43 30" fill="none" stroke="#f3f4de" stroke-width="1"/><path d="M46 17l3 2-3 3-3-3z" fill="url(#gem)" stroke="#123629" stroke-width="1"/>
    <path d="M63 16l3-3 3 3M77 16l3-2 3 2" fill="none" stroke="#30d795" stroke-width="1"/>
  `,
  corner: `<defs>${steel}${gem}<linearGradient id="leather" x2="0" y2="1"><stop stop-color="#77617b"/><stop offset=".5" stop-color="#312337"/><stop offset="1" stop-color="#18151c"/></linearGradient></defs>
    <path d="M64 16H31Q16 16 16 31V64H32V35Q32 32 35 32H64Z" fill="url(#leather)" stroke="#121218" stroke-width="2"/><path d="M64 28H35Q28 28 28 35V64" fill="none" stroke="#9a7e9b" stroke-width="1.5"/><path d="M64 32H35Q32 32 32 35V64" fill="none" stroke="#17131a" stroke-width="3"/>
    <path d="M5 23Q2 13 10 8Q17 2 25 5L39 16 32 18 23 10Q15 9 12 15Q10 20 15 26L24 34 20 40 8 29Z" fill="url(#steel)" stroke="#11151a" stroke-width="2.5" stroke-linejoin="round"/>
    <path d="M8 22Q5 13 13 9Q19 6 24 8L33 16M10 26L20 35" fill="none" stroke="#f5f7e9" stroke-width="1.5"/>
    <path d="M17 12L28 15 31 25 24 32 14 28 11 19Z" fill="#171923" stroke="#b6c9c4" stroke-width="2"/><path d="M19 15L26 17 28 24 23 29 16 26 14 20Z" fill="url(#gem)" stroke="#071d18" stroke-width="1"/><path d="M15 20l5-4 1 7-5 3M21 23l6 1-4 5z" fill="#80efb0" opacity=".6"/><path d="M18 18l3-2" stroke="#e8fff0" stroke-width="1.4"/>
    <path d="M33 20Q38 17 41 15M20 33Q17 38 15 41" fill="none" stroke="#8bd4b4" stroke-width="2"/>
  `,
}

const WARRIOR = {
  edge: `<defs>${steel}<linearGradient id="red" x2="0" y2="1"><stop stop-color="#a34e42"/><stop offset=".45" stop-color="#64251f"/><stop offset="1" stop-color="#25171a"/></linearGradient></defs>
    <path d="M0 19H144V32H0Z" fill="url(#red)"/><path d="M0 28H144V32H0Z" fill="#21171a"/><path d="M0 28H144" stroke="#c07d6a" stroke-width="1"/>
    <path d="M2 17L94 17 101 20 94 23 2 23Z" fill="#67402d" stroke="#1a1718" stroke-width="2"/><path d="M4 18H88" stroke="#d8a67a" stroke-width="1"/>
    <path d="M8 17l5 6 M18 17l5 6 M28 17l5 6 M38 17l5 6 M48 17l5 6" stroke="#b25e52" stroke-width="2"/>
    <path d="M92 14Q109 14 113 3Q128 4 140 12Q130 13 127 20Q130 27 140 28Q126 32 113 31Q109 23 92 25Z" fill="url(#steel)" stroke="#131820" stroke-width="2.2" stroke-linejoin="round"/>
    <path d="M114 5Q125 6 136 11Q126 13 124 20Q126 26 136 28Q123 28 115 28Q110 21 100 20Q110 18 114 5Z" fill="#758791"/><path d="M114 5Q123 6 135 11M115 28Q126 29 136 28" fill="none" stroke="#eef5e9" stroke-width="1.4"/><path d="M114 7Q117 14 110 19M115 27Q117 22 111 20" fill="none" stroke="#c5d1ca" stroke-width="1"/>
    <path d="M94 15l10 5-10 5-4-5z" fill="#8d3029" stroke="#20171a" stroke-width="1.5"/><path d="M95 17l6 3-6 3-2-3z" fill="#d48b77"/>
  `,
  corner: `<defs>${steel}<linearGradient id="red" x2="0" y2="1"><stop stop-color="#b76751"/><stop offset=".45" stop-color="#6b2d28"/><stop offset="1" stop-color="#25191a"/></linearGradient></defs>
    <path d="M64 16H35Q16 16 16 35V64H32V36Q32 32 36 32H64Z" fill="url(#red)" stroke="#211719" stroke-width="2"/><path d="M64 28H37Q28 28 28 37V64" fill="none" stroke="#da9480" stroke-width="1.2"/><path d="M64 32H36Q32 32 32 36V64" fill="none" stroke="#23191b" stroke-width="3"/>
    <path d="M6 5L15 4 30 20 24 26 8 15Z" fill="#73503d" stroke="#17191d" stroke-width="2"/><path d="M7 13L24 30" stroke="#c8b7a5" stroke-width="2"/>
    <path d="M5 22Q14 21 15 12Q20 4 30 4Q26 10 28 14L36 22 29 28 21 20Q17 20 16 29Q10 29 5 22Z" fill="url(#steel)" stroke="#11161a" stroke-width="2.5" stroke-linejoin="round"/><path d="M7 22Q15 21 17 13Q20 7 27 6M16 27Q17 21 21 19" fill="none" stroke="#f0f5e7" stroke-width="1.5"/>
    <path d="M27 14L36 19 38 28 29 36 20 29 20 20Z" fill="#333f47" stroke="#13171c" stroke-width="2"/><path d="M28 17L34 20 35 27 29 33 23 28 23 21Z" fill="url(#steel)"/><path d="M29 18V32M24 21L29 25 34 21" stroke="#505e66" stroke-width="1"/><circle cx="29" cy="25" r="2.2" fill="#9e342c" stroke="#351b1a" stroke-width="1"/>
  `,
}

const HUNTER = {
  edge: `<defs>${bone}<linearGradient id="olive" x2="0" y2="1"><stop stop-color="#a6aa70"/><stop offset=".5" stop-color="#52603b"/><stop offset="1" stop-color="#232c20"/></linearGradient></defs>
    <path d="M0 20H144V32H0Z" fill="url(#olive)"/><path d="M0 28H144V32H0Z" fill="#20291d"/><path d="M0 28H144" stroke="#9d9d6b" stroke-width="1"/>
    <path d="M5 13Q12 9 18 12Q27 24 64 24L80 24Q117 24 126 12Q132 9 139 13Q132 13 130 17Q119 31 82 29H62Q25 31 14 17Q12 13 5 13Z" fill="#6e482b" stroke="#171a16" stroke-width="2" stroke-linejoin="round"/><path d="M8 13Q15 11 18 15Q31 27 63 27H81Q113 27 126 15Q130 11 136 13" fill="none" stroke="#dfb979" stroke-width="1.5"/>
    <path d="M10 13L72 5 134 13" fill="none" stroke="#f4dba2" stroke-width="1"/><path d="M13 12H126" stroke="#1c1c18" stroke-width="3"/><path d="M13 12H126" stroke="#dfc083" stroke-width="1.4"/>
    <path d="M126 12l-9-5 2 5-2 5z" fill="url(#bone)" stroke="#292822" stroke-width="1"/><path d="M14 12L5 6 7 11 3 15 14 14Z" fill="#d2c092" stroke="#242820" stroke-width="1"/><path d="M6 8l6 4-7 2M8 8l5 4" fill="none" stroke="#626944" stroke-width="1"/>
    <path d="M62 24l3 5 M68 24l3 5 M74 24l3 5 M80 24l3 5" stroke="#dcc290" stroke-width="2"/>
  `,
  corner: `<defs>${bone}<linearGradient id="olive" x2="0" y2="1"><stop stop-color="#a6ad70"/><stop offset=".5" stop-color="#56613b"/><stop offset="1" stop-color="#232c20"/></linearGradient></defs>
    <path d="M64 16H35Q16 16 16 35V64H32V36Q32 32 36 32H64Z" fill="url(#olive)" stroke="#1c211b" stroke-width="2"/><path d="M64 28H36Q28 28 28 36V64" fill="none" stroke="#c0b67d" stroke-width="1.2"/><path d="M64 32H36Q32 32 32 36V64" fill="none" stroke="#20281b" stroke-width="3"/>
    <path d="M8 39Q3 27 7 17Q11 5 24 5Q36 5 39 11Q34 10 31 12Q16 10 12 21Q9 29 11 37L15 43Q10 43 8 39Z" fill="#835b34" stroke="#191c18" stroke-width="2.5"/><path d="M8 36Q6 24 10 17Q16 7 29 8" fill="none" stroke="#e0bc7d" stroke-width="1.7"/><path d="M10 40L36 9" stroke="#eedbab" stroke-width="1"/>
    <path d="M8 8L29 29" stroke="#202018" stroke-width="4"/><path d="M8 8L29 29" stroke="#dcc69a" stroke-width="1.7"/><path d="M27 27l8 8-3-9z" fill="url(#bone)" stroke="#34342a" stroke-width="1"/>
    <path d="M8 9Q4 8 4 2Q10 3 13 9L12 13Q6 13 3 10Z" fill="#e5d3a1" stroke="#34362b" stroke-width="1.3"/><path d="M5 4l6 6M5 8l5 3" stroke="#6b7351" stroke-width="1"/>
    <path d="M18 19l5 1 2 5-3 4-5-2-1-5z" fill="#6d7d42" stroke="#20281a" stroke-width="1.5"/><path d="M18 23l4-2 2 3-3 3z" fill="#c3ca80"/>
  `,
}

const horde = {
  edge: `<defs>${steel}${bone}<linearGradient id="war" x2="0" y2="1"><stop stop-color="#b64d36"/><stop offset=".5" stop-color="#72271f"/><stop offset="1" stop-color="#29191a"/></linearGradient></defs>
    <path d="M0 19H144V32H0Z" fill="url(#war)"/><path d="M0 28H144V32H0Z" fill="#24191a"/><path d="M0 28H144" stroke="#be6c53" stroke-width="1"/>
    <path d="M0 19L16 19 25 13 43 16 50 12 72 16 94 12 101 16 119 13 128 19 144 19V27H0Z" fill="#394148" stroke="#14181b" stroke-width="2" stroke-linejoin="round"/><path d="M0 20h17l9-5 17 3 7-4 22 4 22-4 7 4 17-3 9 5h17" fill="none" stroke="#aab4ab" stroke-width="1"/>
    <path d="M16 25L38 16 34 24 47 20 43 26 17 27Z M128 25L106 16 110 24 97 20 101 26 127 27Z" fill="#b13d2a"/><path d="M58 16L72 8 86 16 79 25 72 28 65 25Z" fill="url(#war)" stroke="#161719" stroke-width="2"/><path d="M62 16l10-5 10 5-4 7-6 3-6-3z" fill="#d15a38"/><path d="M65 16l7 4 7-4-3 7-4 2-4-2z" fill="#332426"/>
    <path d="M53 21Q42 17 40 6Q36 16 42 23Q47 27 54 25Z M91 21Q102 17 104 6Q108 16 102 23Q97 27 90 25Z" fill="url(#bone)" stroke="#26211d" stroke-width="1.5"/><path d="M41 8Q41 17 49 21M103 8Q103 17 95 21" fill="none" stroke="#fff0c4" stroke-width="1"/>
    <circle cx="10" cy="23" r="1.7" fill="#ccd0bb"/><circle cx="134" cy="23" r="1.7" fill="#ccd0bb"/>
  `,
  corner: `<defs>${steel}${bone}<linearGradient id="war" x2="0" y2="1"><stop stop-color="#b64d36"/><stop offset=".5" stop-color="#772b23"/><stop offset="1" stop-color="#29191a"/></linearGradient></defs>
    <path d="M64 16H35Q16 16 16 35V64H32V36Q32 32 36 32H64Z" fill="url(#war)" stroke="#1c191a" stroke-width="2"/><path d="M64 28H36Q28 28 28 36V64" fill="none" stroke="#c0775c" stroke-width="1.3"/><path d="M64 32H36Q32 32 32 36V64" fill="none" stroke="#21191a" stroke-width="3"/>
    <path d="M5 8L16 4 24 8 32 5 38 13 35 23 37 31 29 37 21 34 13 37 6 29 8 21 4 15Z" fill="url(#steel)" stroke="#11171a" stroke-width="2.5" stroke-linejoin="round"/><path d="M7 10l9-4 8 4 8-3 4 7-3 9 2 7" fill="none" stroke="#d8dcd0" stroke-width="1.2"/>
    <path d="M12 13l8 4 6-6 6 3-2 9-7 8-7-4-3-6z" fill="#9b3027" stroke="#291a1b" stroke-width="1.5"/><path d="M15 15l6 4 6-5M16 22l6 5 6-6" fill="none" stroke="#ec7952" stroke-width="1.5"/>
    <path d="M12 24Q5 21 5 13Q1 20 5 27Q8 31 14 30Z M30 23Q37 20 38 12Q41 20 37 27Q34 31 29 30Z" fill="url(#bone)" stroke="#29231f" stroke-width="1.4"/><path d="M6 16Q6 23 11 25M37 15Q36 22 32 25" fill="none" stroke="#fff2cf" stroke-width="1"/><circle cx="22" cy="23" r="2" fill="#d5b98a" stroke="#33221e" stroke-width="1"/>
  `,
}

module.exports = { ROGUE, WARRIOR, HUNTER, horde }
