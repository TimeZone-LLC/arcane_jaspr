// node landing_links.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, colorScheme} = require('./style_pages.cjs')

// Source links paint directly on the anchor. Reader links use nested text
// and frames so compare the visible label and its nearest opaque fill.
async function paint(link) {
  return link.evaluate(anchor => {
    const label = [...anchor.querySelectorAll('span')].at(-1) || anchor
    const text = getComputedStyle(label)
    let fill
    for (let node=label; node; node=node.parentElement) {
      fill = getComputedStyle(node).backgroundColor
      if (fill !== 'rgba(0, 0, 0, 0)' || node === anchor) break
    }
    return {
      fill, opacity:getComputedStyle(anchor).opacity,
      underline:text.textDecorationLine,
      ...(text.textDecorationLine === 'underline' ? {
        thickness:text.textDecorationThickness, offset:text.textUnderlineOffset,
        ink:text.textDecorationColor,
      } : {}),
    }
  })
}

async function states(page, source, label) {
  const root = source ? '.kb-style-slot-active .kb-landing-page' : '.reader-landing'
  const link = page.locator(root+' a').filter({hasText:label})
  await link.scrollIntoViewIfNeeded()
  const rest = await paint(link)
  await link.hover()
  const hover = await paint(link)
  const bounds = await link.boundingBox()
  await page.mouse.down()
  try {
    if (!source) assert.deepEqual(await link.boundingBox(), bounds, label+' shifted on press')
    return {rest,hover,press:await paint(link)}
  } finally {
    await page.mouse.move(0,0)
    await page.mouse.up()
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const pages = await Promise.all([open(browser,original),open(browser,reader+'#/jaspr')])
    for (const theme of ['neon','shadcn','win95','neucomic','neubrutalism']) {
      await Promise.all(pages.map((page,i)=>select(page,theme,i===0)))
      await pages[1].getByRole('button',{name:/Documentation guide/}).click()
      await resize(pages[1],1440,920)
      for (const label of ['Explore Ascii','Browse Components','Read the introduction']) {
        const [expected,actual] = await Promise.all(pages.map((page,i)=>states(page,i===0,label)))
        assert.deepEqual(actual,expected,[theme,colorScheme,label].join(' '))
      }
    }
  } finally {
    await browser.close()
  }
  console.log('Landing link hover and press passed',colorScheme)
}
main().catch(error=>{console.error(error);process.exitCode=1})
