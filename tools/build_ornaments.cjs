// Run with @resvg/resvg-js. All vectors are original, with a transparent
// exterior. Straight rails share a six-unit opaque return with the corners.
const { mkdirSync, writeFileSync } = require('node:fs')
const { join } = require('node:path')
const { Resvg } = require('@resvg/resvg-js')

const output = join(__dirname, '..', 'SwicUI', 'Media', 'Ornaments')
mkdirSync(output, {recursive:true})

function save(name, w, h, viewBox, layers) {
    const svg = `<svg width="${w}" height="${h}" viewBox="${viewBox}" preserveAspectRatio="none"
        xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink">
        <g stroke-linejoin="round" stroke-linecap="round">${layers}</g></svg>`
    writeFileSync(join(output,name+'.svg'),svg)
    const pixels = new Resvg(svg, {font:{loadSystemFonts:false}}).render().pixels
    const tga = Buffer.alloc(18 + w*h*4)
    tga[2] = 2; tga.writeUInt16LE(w,12); tga.writeUInt16LE(h,14)
    tga[16] = 32; tga[17] = 8
    let out = 18
    for (let y=h-1; y>=0; --y) for (let x=0; x<w; ++x) {
        const i = (y*w+x)*4
        const a = pixels[i+3]
        const straight = v => a ? Math.min(255, Math.round(v*255/a)) : 0
        tga[out++] = straight(pixels[i+2]); tga[out++] = straight(pixels[i+1])
        tga[out++] = straight(pixels[i]); tga[out++] = a
    }
    writeFileSync(join(output,name+'.tga'),tga)
}

const families = process.argv.length > 2 ? process.argv.slice(2) : ['seasons','armory','kingdom','mystic']
for (const family of families) {
    const designs = require('./frames/'+family+'.cjs')
    for (const [id, {edge, corner}] of Object.entries(designs)) {
        if (!edge || !corner) throw Error('Missing drawing for '+id)
        const rail = '<path fill="#19141b" d="M0 26H144V32H0Z"/>'+edge
        const joint = '<path fill="#19141b" d="M26 26H64V32H32V64H26Z"/>'+corner
        save(id,256,256,'0 0 64 64',joint)
        save(id+'_edge',512,128,'0 0 144 32',rail)
        save(id+'_vertical',128,512,'0 0 32 144',`<g transform="matrix(0 1 1 0 0 0)">${rail}</g>`)
    }
}
