// Compare entire articles, including headings after code, lists, tables and
// the live demo. Pass the original site root and the reader root as arguments.
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open, select, resize, original, reader, themes} = require('./style_pages.cjs')

const differences = []
const indexSlug = 'lexicon/docs'
const themingSlug = 'lexicon/reference/theming'
const referenceTables = [
  ['jaspr/docs/concepts/tokens', 8, 17],
  ['jaspr/docs/components-catalog', 5, 4],
  ['lexicon/reference/site-config', 9, 1],
]
const articles = [
  ['jaspr/docs', 7],
  ['jaspr/docs/installation', 4],
  ['jaspr/docs/why-jaspr', 8],
  ['jaspr/guides/deployment', 3],
  ['jaspr/docs/components/button', 1],
  ['jaspr/docs/components/aspect-ratio', 1],
  [indexSlug, 3],
  ['lexicon/guide/basics/installation', 3],
  ['lexicon/features/navigation', 5],
  ['lexicon/features/tables', 3],
  ['lexicon/features/typography', 5],
  [themingSlug, 12],
]

const asciiListStarts = {
  'jaspr/docs': ['Plain Jaspr asks', 'Arcane Jaspr asks', 'The Flutter goal'],
  'jaspr/docs/why-jaspr': ['Bounce Rate:', 'SEO Ranking:'],
  'lexicon/features/typography': ['First item', 'Second item', 'Nested item', 'Third item'],
}

// A wrapped line can extend left of the first glyph. Compare the first
// character itself to catch added or missing spaces after the "+" marker.
function bulletStarts({source,labels}) {
  const article = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const walker = document.createTreeWalker(article,NodeFilter.SHOW_TEXT)
  const positions = {}
  while (walker.nextNode()) {
    const node = walker.currentNode
    const label = labels.find(text=>node.data.trimStart().startsWith(text))
    if (!label) continue
    const range = document.createRange()
    const start = node.data.indexOf(label)
    range.setStart(node,start)
    range.setEnd(node,start+1)
    positions[label] = range.getBoundingClientRect().x
  }
  return positions
}

async function sections(page, source, width, demo, index) {
  await page.setViewportSize({width, height:900})
  return page.evaluate(async ({source,demo,index}) => {
    const paint = () => new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
    await paint()
    await document.fonts.ready
    await paint()
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const prose = source ? root.querySelector('.prose') : root
    const headings = [...prose.querySelectorAll(demo ? 'h1' : 'h2')]
    const rect = el => {
      const {x,y,width,height} = el.getBoundingClientRect()
      return {x,y,width,height}
    }
    return {
      tops: headings.map(el => rect(el).y),
      edit: index ? null : rect(root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')),
      headingHeight: demo ? rect(headings[0]).height : null,
      title: source || index ? null : rect(root.querySelector('h1')),
      intro: index ? rect([...prose.querySelectorAll('p,span')].findLast(el =>
        el.textContent.trim().startsWith('Arcane Lexicon transforms markdown'))) : null,
      overflow: root.scrollWidth - root.clientWidth,
      frame: demo ? rect(root.querySelector(source ? '.ascii-preview, .arcane-demo-preview-scope' : '.arcane-ui')) : null,
    }
  }, {source,demo,index})
}

async function checkComicHeaders(pages,slug) {
  function headers(source) {
    const selector = source ? '.kb-style-slot-active .prose table th' : '[aria-label=Article] table.au-prose-table th'
    return Array.from(document.querySelectorAll(selector),cell=>{
      const text = cell.querySelector('span') || cell
      const style = getComputedStyle(text)
      const range = document.createRange()
      range.selectNodeContents(text)
      const {width,height} = range.getBoundingClientRect()
      return [text.innerText,style.fontFamily.split(',')[0].replaceAll('"',''),style.fontWeight,width,height]
    })
  }
  await Promise.all(pages.map(async (page,i)=>{
    await resize(page,1440,900)
    await select(page,'neucomic',i===0)
  }))
  for (const width of [1440,912,375,320]) {
    await Promise.all(pages.map(page=>resize(page,width,900)))
    const [expected,actual] = await Promise.all(pages.map((page,i)=>page.evaluate(headers,i===0)))
    assert.ok(expected.length,slug+' needs table headers')
    assert.deepEqual(actual,expected,slug+' NeuComic header type and wrapping at '+width)
  }
}

async function check(browser, slug, count, tableCount) {
  const index = slug === indexSlug
  const demo = slug.includes('/components/')
  const pages = await Promise.all([
    open(browser,new URL(index ? '/arcane_lexicon/' : '/arcane_'+slug+'/',original).href),
    open(browser,reader+'#/'+slug),
  ])
  try {
    for (const id of Object.keys(themes)) {
      if (tableCount && id !== 'shadcn' && !(id === 'ascii' && slug.endsWith('/tokens'))) continue
      if (slug.startsWith('lexicon/') && ['win95','neucomic'].includes(id)) continue
      await Promise.all(pages.map(async (page,i) => {
        await page.setViewportSize({width:1440,height:900})
        await select(page,id,i===0)
      }))
      for (const width of index ? [1440,1160,375] : [1440,375]) {
        const [expected,actual] = await Promise.all(pages.map((page,i) => sections(page,i===0,width,demo,index)))
        const name = `${slug} ${id} ${width}px`
        if (id === 'ascii' && asciiListStarts[slug]) {
          const labels = asciiListStarts[slug]
          const [before,after] = await Promise.all(pages.map((page,i)=>
            page.evaluate(bulletStarts,{source:i===0,labels})))
          for (const label of labels) {
            assert.ok(Math.abs(before[label]-after[label]) <= 1,
              name+' '+label+' first glyph '+after[label]+' vs '+before[label])
          }
        }
        assert.equal(expected.tops.length,count,name)
        assert.equal(actual.tops.length,count,name)
        assert.ok(actual.overflow <= 1, name+' scrolls outside the article')
        if (index) {
          if (id==='ascii' && width===375) {
            // The reference leaves its article offscreen behind a full-width
            // sidebar. Keep the reader's inline contents and readable column.
            assert.ok(actual.intro.x >= 0 && actual.intro.width > 300 &&
              actual.intro.x + actual.intro.width <= width, name+' article is offscreen')
            assert.ok(actual.tops[0] > actual.intro.y + actual.intro.height, name)
            continue
          }
          if (id!=='ascii') {
            assert.ok(Math.abs(expected.intro.width-actual.intro.width) <= 1,
              `${name} intro width expected ${expected.intro.width}, got ${actual.intro.width}`)
          }
        }
        if (tableCount) {
          const tables = pages[1].locator('[aria-label=Article] table.au-prose-table')
          assert.equal(await tables.count(), tableCount, name)
          const header = tables.first().locator('thead th[scope=col]').first()
          const cell = tables.first().locator('tbody td').first()
          assert.ok(await header.count() && await cell.count(), name+' needs column headings and cells')
          if (width === 375 && id === 'ascii') {
            assert.equal(await cell.getAttribute('data-label'), await header.innerText(), name)
            assert.ok((await cell.boundingBox()).width > 300, name+' should stack labelled cells')
          }
        }
        // The original Win95 sidebar crowds the mobile column offscreen.
        // Check the corrected layout directly at this breakpoint.
        if (width===375 && id==='win95') {
          assert.ok(actual.title.width > 300, name+' title is too narrow')
          if (demo) {
            assert.ok(actual.frame.width > 280 && actual.frame.y + actual.frame.height < actual.title.y, name)
          } else {
            let previous = actual.title.y
            for (const top of actual.tops) {
              assert.ok(top > previous, name+' sections overlap')
              previous = top
            }
          }
          continue
        }
        if (demo) {
          for (const [key,value] of Object.entries(expected.frame)) {
            if (Math.abs(actual.frame[key]-value) > 1) {
              differences.push(`${name} preview ${key} expected ${value}, got ${actual.frame[key]}`)
            }
          }
        }
        if (demo && width === 1440) {
          assert.ok(Math.abs(expected.headingHeight-actual.headingHeight)<1,
            name+' desktop title wraps differently from the source')
        }
        if (slug === themingSlug && id === 'ascii') {
          // The first and third labels follow an extra space in the original
          // HTML. On desktop the labels can shift without moving the footer.
          for (const label of ['ShadcnStylesheet','NeonStylesheet','NeubrutalismStylesheet']) {
            const [left,right] = await Promise.all(pages.map((page,i) =>
              page.locator(i === 0 ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
                .getByText(label,{exact:true}).last().boundingBox()))
            assert.ok(left && right && Math.abs(left.x-right.x) <= 1,
              `${name} ${label} bullet expected x=${left?.x}, got ${right?.x}`)
          }
        }
        const checkEditTop = slug === 'jaspr/guides/deployment' || slug === themingSlug
        if (!index && (checkEditTop || id === 'ascii')) {
          for (const key of ['x','width','height',...(checkEditTop ? ['y'] : [])]) {
            if (Math.abs(expected.edit[key]-actual.edit[key]) > 1) {
              differences.push(`${name} edit link ${key} expected ${expected.edit[key]}, got ${actual.edit[key]}`)
            }
          }
        }
        for (const [i,top] of expected.tops.entries()) {
          if (Math.abs(top-actual.tops[i]) > 1) {
            differences.push(`${name} section ${i+1} expected y=${top}, got ${actual.tops[i]}`)
          }
        }
      }
      if (slug === 'jaspr/docs/components/button' && id === 'shadcn') {
        const phone = pages[1]
        const options = phone.getByRole('button', {name:'Preview options',exact:true})
        await options.click()
        for (const name of ['Preview theme','Code example']) {
          const box = await phone.getByRole('combobox', {name,exact:true}).boundingBox()
          assert.ok(box && box.x >= 0 && box.x+box.width <= 375, name+' must fit the phone')
        }
        await options.click()
      }
      console.log(slug,id,'measured desktop and phone spacing')
    }
    if (tableCount && slug.startsWith('jaspr/')) await checkComicHeaders(pages,slug)
  } finally {
    await Promise.all(pages.map(page=>page.close()))
  }
}

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    // --tables checks long reference pages where a small per-row error
    // accumulates into several screens of vertical drift.
    const cases = process.argv.includes('--tables') ? referenceTables : articles
    for (const article of cases) {
      if (process.argv.includes('--index') && article[0] !== indexSlug) continue
      await check(browser,...article)
    }
    assert.deepEqual(differences,[])
    console.log('All article spacing checks passed')
  } finally {
    await browser.close()
  }
}

run().catch(error=>{console.error(error);process.exitCode=1})
