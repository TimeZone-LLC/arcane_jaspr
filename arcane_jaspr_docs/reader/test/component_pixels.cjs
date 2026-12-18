// Compare the saved light and dark component captures without rerendering.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {difference} = require('./pixels.cjs')
const {themes} = require('./style_pages.cjs')

async function main() {
  const args = process.argv.slice(2)
  const folder = args.find(arg=>!arg.startsWith('--')) || process.env.ARCANE_COMPONENT_CAPTURES
  assert.ok(folder,'Pass the directory containing both sets of component screenshots.')
  const pairs = new Map()
  for (const file of fs.readdirSync(folder)) {
    const match = file.match(/^(.+)-(original|reader)\.png$/)
    if (!match) continue
    if (!pairs.has(match[1])) pairs.set(match[1],{})
    pairs.get(match[1])[match[2]] = path.join(folder,file)
  }
  const components = new Set([...pairs.keys()].map(key=>key.split('-').slice(0,-2).join('-')))
  const guides = [...components].filter(name=>/^(styles|concepts)-/.test(name))
  assert.equal(guides.length,args.includes('--guides') ? 10 : 0,'Expected the requested guide set')
  assert.equal(components.size-guides.length,56,'Expected the full component set')
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const canvas = await browser.newPage()
    let passed = 0, total = 0
    for (const theme of Object.keys(themes)) {
      for (const mode of ['light','dark']) {
        for (const id of components) {
          const key = [id,theme,mode].join('-')
          const pair = pairs.get(key)
          assert.ok(pair?.reader && pair.original,'Missing capture for '+key)
          const diff = await difference(canvas,[fs.readFileSync(pair.original),fs.readFileSync(pair.reader)])
          if (diff) console.error(key,JSON.stringify(diff))
          else passed++
          total++
        }
      }
    }
    console.log(passed+'/'+total,'pixel-identical component pairs')
    if (passed !== total) process.exitCode = 1
  } finally {
    await browser.close()
  }
}
main().catch(error=>{ console.error(error); process.exitCode=1 })
