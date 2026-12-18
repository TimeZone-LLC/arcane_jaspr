// node ascii_rules.cjs [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {select, colorScheme} = require('./style_pages.cjs')

const defaultBase = (process.argv.slice(2).find(arg => !arg.startsWith('--')) ||
  'http://127.0.0.1:19848/reader/').replace(/\/?$/, '/')

// Inspect painted pixels. Matching the text alone cannot detect a break
// between the corner glyph and a rule drawn on a different baseline.
async function inspect({png, scale}) {
  const image = await createImageBitmap(await (await fetch('data:image/png;base64,' + png)).blob())
  const canvas = new OffscreenCanvas(image.width, image.height)
  const ctx = canvas.getContext('2d')
  ctx.drawImage(image, 0, 0)
  const pixels = ctx.getImageData(0, 0, image.width, image.height).data
  const ink = (x,y) => {
    const p = (y * image.width + x) * 4
    return pixels[p+1] - pixels[p] > 14
  }
  return [24 * scale, image.height - 24 * scale].map((middle,i) => {
    // The vertical part must face inward at each end of the listing.
    const y = Math.round(middle + (i ? -5 : 5) * scale)
    const stack = []
    for (let x = 0; x < 9 * scale; x++) if (ink(x,y)) stack.push([x,y])
    if (!stack.length) return 'missing corner'

    // Follow only pixels connected to the vertical stroke. Scanning each
    // column independently misses an offset line that clears the corner.
    const seen = new Set()
    let end = 0
    while (stack.length) {
      const [x,y] = stack.pop()
      const key = y * image.width + x
      if (seen.has(key)) continue
      seen.add(key)
      end = Math.max(end,x)
      for (let dy = -1; dy <= 1; dy++) {
        if (Math.abs(y + dy - middle) > 8 * scale) continue
        for (let dx = -1; dx <= 1; dx++) {
          const col = x + dx
          if (col >= 0 && col < image.width && ink(col,y+dy)) stack.push([col,y+dy])
        }
      }
    }
    // The screenshot rounds the bounding box out to whole CSS pixels.
    return end >= image.width - Math.ceil(2 * scale) - 1 ? 'joined' :
      'stroke stops at ' + end + ' of ' + image.width
  })
}

async function checkQuote(page,base) {
  await page.goto(base+'#/jaspr/ascii',{waitUntil:'networkidle'})
  const article = page.getByRole('region',{name:'Article'})
  const marker = glyph => article.getByText(glyph,{exact:true}).first()
  const top = marker('╭─ !')
  const bottom = marker('╰───')
  await top.scrollIntoViewIfNeeded()
  const amber = colorScheme === 'dark' ? 'rgb(255, 203, 114)' : 'rgb(146, 86, 0)'
  for (const node of [top,bottom]) {
    assert.equal(await node.getAttribute('aria-hidden'),'true')
    assert.equal(await node.evaluate(el => getComputedStyle(el).color),amber)
  }
  // Computed from the original 60rem study column, 16px side insets,
  // 28px lines, a 16px paragraph gap and two 12px vertical insets.
  for (const [width,height] of [[1440,152],[375,208],[320,236]]) {
    await page.setViewportSize({width,height:950})
    await page.evaluate(async () => {
      await document.fonts.ready
      await new Promise(done => requestAnimationFrame(() => requestAnimationFrame(done)))
    })
    const a = await top.boundingBox()
    const b = await bottom.boundingBox()
    assert.ok(Math.abs(b.y + b.height - a.y + 24 - height) < 1, 'Quote height at '+width)
    assert.ok(Math.abs(a.x - (width === 1440 ? 256 : 26.4)) < 1, 'Quote inset at '+width)
  }
}

async function checkRules(browser,base) {
  for (const scale of [1,1.25,1.5,2,3]) {
    const page = await browser.newPage({viewport:{width:1440,height:950},deviceScaleFactor:scale,colorScheme})
    await page.goto(base+'#/jaspr/docs',{waitUntil:'networkidle'})
    await select(page,'ascii',false)
    for (const width of [1440,375,320]) {
      await page.setViewportSize({width,height:950})
      const frame = page.locator('.reader-listing-frame').first()
      await frame.scrollIntoViewIfNeeded()
      const rules = frame.locator('span[aria-hidden=true]').filter({hasText:/^[╭╰]─/})
      assert.equal(await rules.count(),2)
      const png = (await frame.screenshot({animations:'disabled'})).toString('base64')
      const result = await page.evaluate(inspect,{png,scale})
      for (const [index,rule] of result.entries()) {
        assert.equal(rule,'joined',[colorScheme,width,scale,index].join('/'))
      }
    }
    if (scale === 1) await checkQuote(page,base)
    await page.close()
    console.log(colorScheme,scale+'x ASCII listing corners and rules joined at all widths')
  }
}

module.exports = {checkRules}
async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await checkRules(browser,defaultBase)
  } finally {
    await browser.close()
  }
}
if (require.main === module) main().catch(error => {console.error(error);process.exitCode=1})
