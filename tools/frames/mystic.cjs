// Original class-frame artwork. Each fragment is a self-contained SVG image.
const mirror = (art, axis) => `${art}<g transform="translate(${axis} 0) scale(-1 1)">${art}</g>`
const cornerArm = art => `${art}<g transform="matrix(0 1 1 0 0 0)">${art}</g>`

const mageDefs = `<defs>
  <linearGradient id="m-rail" x2="0" y2="1"><stop stop-color="#7779b8"/><stop offset=".2" stop-color="#292b63"/><stop offset=".65" stop-color="#171635"/><stop offset="1" stop-color="#080b20"/></linearGradient>
  <linearGradient id="m-ice" x2=".85" y2="1"><stop stop-color="#e9ffff"/><stop offset=".28" stop-color="#8cddf9"/><stop offset=".6" stop-color="#5294cd"/><stop offset="1" stop-color="#313478"/></linearGradient>
  <linearGradient id="m-gem" x2="0" y2="1"><stop stop-color="#eefeff"/><stop offset=".48" stop-color="#64c9f0"/><stop offset="1" stop-color="#494499"/></linearGradient>
</defs>`
const mageEdge = `${mageDefs}
  <path d="M0 17H144V32H0Z" fill="url(#m-rail)"/><path d="M0 17H144 M0 27H144" stroke="#080b20" stroke-width="2"/><path d="M0 19H144" stroke="#9eabe8" opacity=".65"/>
  <path d="M4 24Q20 12 40 22T72 21T104 22T140 24" fill="none" stroke="#6972c2" stroke-width="2"/>
  ${mirror(`<path d="M7 25L20 12 30 17 34 25 46 24 54 10 62 13 67 25Z" fill="url(#m-ice)" stroke="#0c1735" stroke-width="2" stroke-linejoin="round"/><path d="M20 12L22 22 30 17 M20 12L14 23 M54 10L55 22 62 13 M54 10L48 23" fill="none" stroke="#d6f8ff" stroke-width="1"/><path d="M22 22L30 17 34 25 24 27Z M55 22L62 13 67 25 57 27Z" fill="#415293" opacity=".8"/>`,144)}
  <path d="M59 27L62 12 72 1 82 12 85 27 72 30Z" fill="url(#m-gem)" stroke="#0b1539" stroke-width="2" stroke-linejoin="round"/><path d="M72 2V27L62 12 M72 2L82 12 72 27 59 27 M82 12L85 27 72 27" fill="none" stroke="#d8faff" stroke-width="1"/><path d="M72 3L82 12 72 27Z" fill="#6263b7" opacity=".48"/><path d="M0 30H144V32H0Z" fill="#0a0c21"/><path d="M0 28.5H144" stroke="#8996d0" opacity=".7"/>`
const mageArm = `<path d="M19 15Q30 16 44 17H64V32H29L20 28Z" fill="url(#m-rail)" stroke="#090d25" stroke-width="2"/><path d="M30 19H64 M32 27H64" stroke="#919ed6" stroke-width="1"/><path d="M34 25L40 14 46 9 49 22 55 16 59 23 59 27Z" fill="url(#m-ice)" stroke="#101832" stroke-width="1.5"/><path d="M46 9L45 23 40 14 M55 16L53 25" fill="none" stroke="#e5ffff" stroke-width="1"/><path d="M32 30H64V32H32Z" fill="#0a0c21"/>`
const mageCorner = `${mageDefs}${cornerArm(mageArm)}
  <path d="M4 23L8 9 19 2 29 9 33 22 27 32 15 34 5 29Z" fill="#272558" stroke="#080e24" stroke-width="2.5"/>
  <path d="M9 24L9 14 18 3 24 12 31 8 29 22 24 29 14 31Z" fill="url(#m-ice)" stroke="#0c1835" stroke-width="2" stroke-linejoin="round"/>
  <path d="M18 3L19 23 9 14 M19 23L24 12 29 22 19 29 9 24 M31 8L24 12" fill="none" stroke="#e3ffff" stroke-width="1.2"/><path d="M19 23L29 22 24 29 19 29Z" fill="#5054a5"/><path d="M5 32Q14 35 32 32Q35 14 32 5" fill="none" stroke="#706bc0" stroke-width="2"/>`

const shamanDefs = `<defs>
 <linearGradient id="s-wood" x2="0" y2="1"><stop stop-color="#b88d58"/><stop offset=".26" stop-color="#795133"/><stop offset=".65" stop-color="#493020"/><stop offset="1" stop-color="#171b1b"/></linearGradient>
 <linearGradient id="s-turq" x2=".3" y2="1"><stop stop-color="#b4eee2"/><stop offset=".34" stop-color="#4db5ae"/><stop offset="1" stop-color="#175e66"/></linearGradient>
</defs>`
const shamanEdge = `${shamanDefs}
 <path d="M0 17H144V32H0Z" fill="url(#s-wood)"/><path d="M0 17H144 M0 27H144" stroke="#191917" stroke-width="2"/><path d="M4 20Q18 17 36 21T72 20T108 21T140 20 M4 24Q25 21 47 24T96 24T140 24" fill="none" stroke="#d4a973" opacity=".45"/>
 ${mirror(`<path d="M3 24Q17 12 27 15Q37 5 56 12L65 22 57 27Q43 23 31 24L19 28Z" fill="url(#s-turq)" stroke="#182725" stroke-width="2"/><path d="M7 23Q20 15 29 18Q37 10 51 13 M16 25Q26 19 34 20 M37 22L48 15 55 20" fill="none" stroke="#c6eee0" stroke-width="1.3"/><path d="M27 15L22 23 30 21 28 27 39 18 32 19 35 13Z" fill="#eddd9b" stroke="#32433d" stroke-width="1"/>`,144)}
 <path d="M57 9L65 4 72 8 79 4 87 9 84 25 78 29H66L60 25Z" fill="url(#s-wood)" stroke="#101c1c" stroke-width="2"/><path d="M61 11L68 13 72 18 76 13 83 11 80 19 75 20 72 24 69 20 64 19Z" fill="url(#s-turq)" stroke="#173b3b" stroke-width="1.5"/><path d="M65 16L69 17 M75 17L79 16" stroke="#e8f6d1" stroke-width="2"/><path d="M68 26H76 M72 8V14" stroke="#d3ac70" stroke-width="1.5"/>
 <path d="M0 30H144V32H0Z" fill="#111a19"/><path d="M0 28.5H144" stroke="#bc9363" opacity=".7"/>`
const shamanArm = `<path d="M19 15Q33 16 47 17H64V32H29L20 28Z" fill="url(#s-wood)" stroke="#171b19" stroke-width="2"/><path d="M31 20H64 M33 26H64" stroke="#bf9260" opacity=".7"/><path d="M31 24Q40 11 50 14Q56 12 62 17L55 25 46 22 38 27Z" fill="url(#s-turq)" stroke="#17312f" stroke-width="1.5"/><path d="M34 23Q42 15 51 16L57 17 M46 16L43 22 49 20 47 25 55 18" fill="none" stroke="#d5f4e2" stroke-width="1.2"/><path d="M32 30H64V32H32Z" fill="#111a19"/>`
const shamanCorner = `${shamanDefs}${cornerArm(shamanArm)}
 <path d="M4 8L12 4 19 7 26 3 33 10 29 27 24 32H12L6 25Z" fill="url(#s-wood)" stroke="#151b19" stroke-width="2.5"/>
 <path d="M7 12L13 10 19 15 25 9 30 12 27 21 22 23 19 28 16 23 10 21Z" fill="url(#s-turq)" stroke="#143b39" stroke-width="2"/><path d="M10 15L15 17 M23 17L27 15" stroke="#eff5c8" stroke-width="2.3"/><path d="M19 7V13 M15 29H23 M11 6L14 9 M27 6L24 9" stroke="#deb982" stroke-width="1.5"/><path d="M5 31Q19 35 32 32Q35 18 32 5" fill="none" stroke="#55a59b" stroke-width="2"/>`

const warlockDefs = `<defs>
 <linearGradient id="w-rail" x2="0" y2="1"><stop stop-color="#68617a"/><stop offset=".25" stop-color="#302938"/><stop offset=".7" stop-color="#171320"/><stop offset="1" stop-color="#090b0d"/></linearGradient>
 <linearGradient id="w-horn" x2=".3" y2="1"><stop stop-color="#9d879b"/><stop offset=".3" stop-color="#4a394e"/><stop offset="1" stop-color="#11111a"/></linearGradient>
 <linearGradient id="w-fire" x2="0" y2="1"><stop stop-color="#caff80"/><stop offset=".45" stop-color="#6cd149"/><stop offset="1" stop-color="#216436"/></linearGradient>
 <linearGradient id="w-skull" x2="0" y2="1"><stop stop-color="#d3b6e4"/><stop offset="1" stop-color="#72508c"/></linearGradient>
</defs>`
const warlockEdge = `${warlockDefs}
 <path d="M0 17H144V32H0Z" fill="url(#w-rail)"/><path d="M0 17H144 M0 27H144" stroke="#09090e" stroke-width="2"/><path d="M0 19H144" stroke="#9e8a9c" opacity=".55"/>
 ${mirror(`<path d="M5 23Q24 22 34 7Q35 20 26 24Q43 23 57 4Q55 20 44 27L21 29Z" fill="url(#w-horn)" stroke="#09090f" stroke-width="2" stroke-linejoin="round"/><path d="M12 24Q25 21 32 12 M30 25Q45 22 54 9" fill="none" stroke="#bc9eb4" opacity=".7"/><path d="M43 25Q38 20 44 15Q44 20 48 19Q52 17 51 10Q61 18 56 25Z" fill="url(#w-fire)" stroke="#1b3524" stroke-width="1"/><path d="M48 25Q47 21 51 19Q50 23 53 25" fill="#dbff9e"/>`,144)}
 <path d="M58 9Q72 0 86 9L84 20 80 22 79 28 65 28 64 22 60 20Z" fill="url(#w-skull)" stroke="#100d1b" stroke-width="2"/><path d="M62 13L69 14 68 19 63 18Z M82 13L75 14 76 19 81 18Z" fill="#14101d"/><path d="M64 15L68 16 M80 15L76 16" stroke="#91f866" stroke-width="1.8"/><path d="M72 18L69 22H75Z M67 24V28 M72 24V28 M77 24V28" fill="#282033" stroke="#3d2b49" stroke-width="1"/>
 <path d="M0 30H144V32H0Z" fill="#090b0d"/><path d="M0 28.5H144" stroke="#887787" opacity=".65"/>`
const warlockArm = `<path d="M19 15Q32 16 47 17H64V32H29L20 28Z" fill="url(#w-rail)" stroke="#09090f" stroke-width="2"/><path d="M32 19H64 M32 27H64" stroke="#8f7d91" opacity=".65"/><path d="M30 25Q42 21 50 6Q51 18 46 22Q56 21 62 14Q61 24 52 28H33Z" fill="url(#w-horn)" stroke="#0a090f" stroke-width="1.6"/><path d="M35 24Q45 19 49 10 M47 24Q55 22 60 17" fill="none" stroke="#b39caf" opacity=".8"/><path d="M32 30H64V32H32Z" fill="#090b0d"/>`
const warlockCorner = `${warlockDefs}${cornerArm(warlockArm)}
 <path d="M10 24Q1 19 2 4Q6 12 13 13Q20 11 19 3Q29 12 27 20L31 27 25 32 13 31Z" fill="url(#w-horn)" stroke="#09090e" stroke-width="2.5"/><path d="M4 8Q6 17 12 19 M22 8Q26 15 23 20" fill="none" stroke="#b7a0b5" opacity=".8"/>
 <path d="M9 19Q10 11 18 10Q27 10 29 19L27 25 24 26 23 31H14L13 26 10 25Z" fill="url(#w-skull)" stroke="#100d1a" stroke-width="2"/><path d="M11 19L17 20 16 24 12 23Z M27 19L21 20 22 24 26 23Z" fill="#17111e"/><path d="M12 21H16 M22 21H26" stroke="#b7fc70" stroke-width="1.8"/><path d="M19 22L17 26H21Z M15 28V31 M19 28V31 M23 28V31" stroke="#44304f" stroke-width="1"/><path d="M4 32Q18 35 32 32Q35 18 32 4" fill="none" stroke="#75627b" stroke-width="2"/>`

const priestDefs = `<defs>
 <linearGradient id="p-rail" x2="0" y2="1"><stop stop-color="#e8cf8d"/><stop offset=".3" stop-color="#a88650"/><stop offset=".68" stop-color="#675239"/><stop offset="1" stop-color="#241d1c"/></linearGradient>
 <linearGradient id="p-wing" x2=".3" y2="1"><stop stop-color="#fffbee"/><stop offset=".45" stop-color="#ddd8c7"/><stop offset="1" stop-color="#8d8a89"/></linearGradient>
 <radialGradient id="p-pearl" cx=".35" cy=".25" r=".8"><stop stop-color="#ffffff"/><stop offset=".4" stop-color="#eae8dd"/><stop offset="1" stop-color="#95939f"/></radialGradient>
</defs>`
const priestEdge = `${priestDefs}
 <path d="M0 17H144V32H0Z" fill="url(#p-rail)"/><path d="M0 17H144 M0 27H144" stroke="#34281f" stroke-width="2"/><path d="M0 19H144" stroke="#ffecb6" opacity=".75"/>
 ${mirror(`<path d="M12 13Q32 17 60 10L67 18Q60 25 52 25Q47 29 42 26Q36 29 31 25Q24 26 20 22Q14 20 12 13Z" fill="url(#p-wing)" stroke="#574b41" stroke-width="1.5" stroke-linejoin="round"/><path d="M14 14Q33 20 60 12 M20 19Q31 22 51 17 M25 22Q37 24 53 19 M32 25Q42 25 52 21 M43 26L55 22" fill="none" stroke="#9d9a91" stroke-width="1"/><path d="M17 15Q35 19 55 13" fill="none" stroke="#fffef2" stroke-width="1.2"/>`,144)}
 <path d="M60 21L72 5 84 21 72 30Z" fill="#8d6c3c" stroke="#403322" stroke-width="2"/><path d="M63 20L72 8 81 20 72 27Z" fill="#e6c87c"/><circle cx="72" cy="19" r="6.5" fill="url(#p-pearl)" stroke="#796a5b" stroke-width="1"/><path d="M68 15Q70 12 73 13" fill="none" stroke="#fff" stroke-width="1.5"/>
 <path d="M0 30H144V32H0Z" fill="#241d1c"/><path d="M0 28.5H144" stroke="#ebcf94" opacity=".8"/>`
const priestArm = `<path d="M19 15Q33 16 47 17H64V32H29L20 28Z" fill="url(#p-rail)" stroke="#34281f" stroke-width="2"/><path d="M32 19H64 M32 27H64" stroke="#f8dfa6" opacity=".7"/><path d="M29 18Q42 13 61 12Q56 21 51 22Q47 26 42 24Q37 27 33 24Z" fill="url(#p-wing)" stroke="#62554a" stroke-width="1.3"/><path d="M32 19Q43 16 57 14 M34 22Q45 19 54 17 M40 24L50 20" fill="none" stroke="#aaa69b" stroke-width="1"/><path d="M32 30H64V32H32Z" fill="#241d1c"/>`
const priestCorner = `${priestDefs}${cornerArm(priestArm)}
 <path d="M5 19Q4 9 11 4Q18 0 27 6Q33 12 32 22L27 30 19 33 10 29Z" fill="#816739" stroke="#382d22" stroke-width="2.3"/><path d="M7 17Q7 8 14 5Q9 13 14 20L12 26Q7 24 7 17Z M17 5Q25 3 30 10Q25 8 23 15L19 19Q16 12 17 5Z" fill="url(#p-wing)" stroke="#7b7166" stroke-width="1"/><path d="M9 17Q9 11 13 7 M20 7Q25 6 28 10" fill="none" stroke="#fffef0" stroke-width="1"/>
 <circle cx="20" cy="21" r="9" fill="#b49255" stroke="#5e4a30" stroke-width="1.5"/><circle cx="20" cy="21" r="7" fill="url(#p-pearl)" stroke="#8e8277" stroke-width="1"/><path d="M16 17Q18 14 21 15" fill="none" stroke="#fff" stroke-width="1.5"/><path d="M5 32Q18 35 32 32Q35 18 32 5" fill="none" stroke="#d8ba76" stroke-width="2"/>`

module.exports = {
  MAGE: { edge: mageEdge, corner: mageCorner },
  SHAMAN: { edge: shamanEdge, corner: shamanCorner },
  WARLOCK: { edge: warlockEdge, corner: warlockCorner },
  PRIEST: { edge: priestEdge, corner: priestCorner },
}
