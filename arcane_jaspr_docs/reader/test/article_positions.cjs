// Compare every article in the generated book with its mounted original site.
// Home and the two Jaspr style landing pages have their own interactive tests.
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes, colorScheme} = require('./style_pages.cjs')

const book = fs.readFileSync(path.join(__dirname,'../app/lib/book.dart'),'utf8')
const landing = new Set(['jaspr','jaspr/minimalism','jaspr/ascii','lexicon'])
const articles = [...book.matchAll(/^    id: "([^"]+)"/gm)]
  .map(match => match[1]).filter(slug => !landing.has(slug))

async function measure(page, source, width) {
  await resize(page,width,900)
  return page.evaluate(source => {
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const prose = source ? root.querySelector('.prose') || root : root
    const top = el => el.getBoundingClientRect().top + scrollY
    const positions = [...prose.querySelectorAll('h1,h2,h3,h4')].map(el =>
      [el.innerText.toLowerCase().trim(),top(el)])
    const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
    if (edit) positions.push(['Edit this page',top(edit)])
    return {positions, overflow:root.scrollWidth-root.clientWidth, width:prose.clientWidth}
  },source)
}

async function main() {
  assert.ok(articles.length && new Set(articles).size === articles.length,'Missing or duplicate article IDs')
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE,
    ignoreDefaultArgs:process.argv.includes('--scrollbars') ? ['--hide-scrollbars'] : []})
  const queue = [...articles]
  const failures = []
  let cases = 0, compared = 0, narrow = 0
  async function check() {
    while (queue.length) {
      const slug = queue.shift()
      const pages = []
      try {
        pages.push(await open(browser,new URL('/arcane_'+slug+'/',original).href))
        pages.push(await open(browser,reader+'#/'+slug))
        for (const id of Object.keys(themes)) {
          if (slug.startsWith('lexicon/') && ['neucomic','win95'].includes(id)) continue
          await Promise.all(pages.map(async (page,i) => {
            await resize(page,1440,900)
            await select(page,id,i===0)
          }))
          for (const width of [1440,375]) {
            const name = [slug,id,width].join(' ')
            const [expected,actual] = await Promise.all(pages.map((p,i) => measure(p,i===0,width)))
            cases++
            if (actual.overflow > 1 || actual.width < 280 || !actual.positions.length)
              failures.push(name+' has an empty or overflowing article')
            // On small screens the original Win95 sidebar reserves its
            // desktop width. The reader deliberately reclaims that space.
            const crowded = id === 'win95' && width === 375 && expected.width < 280
            if (crowded) narrow++
            if (!expected.positions.length) failures.push(name+' has no reference headings or edit link')
            // Lexicon's generated title sits outside .prose on the original.
            // Match subsequent headings in order, including repeated titles.
            let next = 0
            for (const [label,y] of expected.positions) {
              const index = actual.positions.findIndex(([text],i) => i >= next && text === label)
              if (index < 0) {
                failures.push(name+' missing '+label)
                break
              }
              next = index+1
              if (crowded) continue
              const delta = actual.positions[index][1] - y
              compared++
              if (Math.abs(delta)>1) {
                failures.push(name+' '+label+' moved '+delta.toFixed(2)+'px')
                break
              }
            }
          }
        }
      } finally {
        await Promise.all(pages.map(page => page.close()))
      }
    }
  }
  try {
    await Promise.all([check(),check(),check()])
    console.log(colorScheme, articles.length,'articles,',cases,'layouts,',compared,'positions,',narrow,'narrow Win95 layouts checked for order and overflow')
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}
main().catch(error => {console.error(error);process.exitCode=1})
