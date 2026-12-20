// node lexicon_index.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

async function measure(page, source, width) {
  await resize(page, width, 900)
  return page.evaluate(source => {
    const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
    const footer = document.querySelector(source ? '.kb-style-slot-active .kb-footer' : 'nav[aria-label=Footer]')
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT)
    const runs = []
    const ctx = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
    while (walker.nextNode()) {
      const node = walker.currentNode
      if (!node.data.includes('Start with') && node.data.trim() !== 'Rich Markdown Blocks') continue
      const s = getComputedStyle(node.parentElement)
      // Resolve the original ASCII color mix to the same sRGB bytes as the reader.
      ctx.fillStyle = s.color
      ctx.fillRect(0,0,1,1)
      runs.push([s.fontSize, s.lineHeight, s.fontWeight, s.textDecorationLine,
        ...ctx.getImageData(0,0,1,1).data])
    }
    const links = [...footer.querySelectorAll('a')].map(a => {
      const {x, y, width, height} = a.getBoundingClientRect()
      return [x, y + scrollY - document.documentElement.scrollHeight, width, height]
    })
    return {runs, links, belowFold:footer.getBoundingClientRect().top > innerHeight}
  }, source)
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const pages = await Promise.all([
      open(browser, new URL('/arcane_lexicon/', original).href),
      open(browser, reader + '#/lexicon/docs'),
    ])
    for (const id of ['minimalism', 'shadcn', 'neon', 'neubrutalism', 'ascii']) {
      await Promise.all(pages.map(async (page, i) => {
        await page.setViewportSize({width:1440, height:900})
        await select(page, id, i === 0)
      }))
      for (const width of [1440, 375]) {
        const [expected, actual] = await Promise.all(pages.map((page, i) =>
          measure(page, i === 0, width)))
        const label = `${id} ${colorScheme} ${width}px`
        assert.equal(expected.runs.length, 2, label + ' Tip and link')
        assert.deepEqual(actual.runs, expected.runs, label + ' Tip typography')
        assert.ok(actual.belowFold, label + ' footer must follow the article')
        assert.equal(actual.links.length, 2, label + ' Docs and GitHub links')
        for (const [i, box] of actual.links.entries()) {
          const target = expected.links[i]
          assert.ok(box.every((v, j) => Math.abs(v - target[j]) <= 1),
            `${label} footer link ${i} expected ${target}, got ${box}`)
        }
      }
      if (id === 'shadcn' && colorScheme === 'dark') {
        const page = pages[1]
        await resize(page,1440,900)
        // The muted token is below 4.5:1 on each of these three backgrounds.
        for (const palette of ['Charcoal','Cream','Slate']) {
          await page.getByRole('button',{name:'Palette',exact:true}).click()
          const menu = page.getByRole('menu',{name:'Palettes'})
          await menu.getByRole('menuitemradio',{name:palette,exact:true}).click()
          await menu.waitFor({state:'hidden'})
          const {runs} = await measure(page,false,1440)
          assert.deepEqual(runs[0].slice(-4),[255,255,255,255],palette+' Tip uses full foreground')
        }
      }
    }
    console.log('Lexicon index Tip and scrolling footer matched across five styles.')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
