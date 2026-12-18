// node component_titles.cjs [[original-root] reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

// A single URL overrides just the reader, as in toolbar_spacing.cjs.
const roots = process.argv.slice(2).filter(arg => !arg.startsWith('--'))
const reference = roots.length === 1 ? 'http://127.0.0.1:19848/arcane_jaspr/' : original
const target = roots.length === 1 ? roots[0].replace(/\/?$/, '/') : reader

async function measure(page,source) {
  return page.evaluate(source => {
    const root = document.querySelector(source ? '.kb-style-slot-active' : '[aria-label=Article]')
    const prose = source ? root.querySelector('.prose') : root
    const title = prose.querySelector('h1')
    const path = [...prose.querySelectorAll('code')].find(el => el.textContent.startsWith('lib/component/'))
    const api = [...prose.querySelectorAll('code')].find(el => el.textContent.startsWith('package:arcane_jaspr/'))
    const edit = root.querySelector(source ? '.kb-edit-link a' : 'a[aria-label="Edit this page"]')
    const column = title.getBoundingClientRect()
    function textBox(el) {
      const range = document.createRange()
      range.selectNodeContents(el)
      const lines = [...range.getClientRects()]
      const style = getComputedStyle(el)
      return {
        text:el.textContent, size:parseFloat(style.fontSize), leading:parseFloat(style.lineHeight),
        lines:lines.length,
        inside:lines.every(r => r.left >= column.left - 1 && r.right <= column.right + 1),
      }
    }
    return {
      title:textBox(title), path:textBox(path), api:parseFloat(getComputedStyle(api).fontSize),
      top:column.top, height:column.height, edit:edit.getBoundingClientRect().top,
      overflow:root.scrollWidth - root.clientWidth,
    }
  },source)
}

async function check(browser,slug,themes) {
  const route = 'docs/components/' + slug
  const pages = await Promise.all([open(browser,reference + route + '/'),open(browser,target + '#/jaspr/' + route)])
  const phone = pages[1]
  try {
    for (const theme of themes) {
      const name = [slug,theme,colorScheme].join(' ')
      const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i === 0)
        await resize(page,375,900)
        return measure(page,i === 0)
      }))
      const detail = name + ' ' + JSON.stringify({expected,actual})
      for (const key of ['title','path']) {
        assert.equal(actual[key].text,expected[key].text,detail)
        assert.ok(actual[key].inside,detail)
        assert.ok(Math.abs(actual[key].leading - expected[key].leading) < .1,detail)
      }
      assert.ok(actual.overflow <= 1,detail)
      assert.equal(actual.api,expected.api,detail)
      assert.ok(Math.abs(actual.top - expected.top) <= 1,detail)
      // Longer identifiers and paths wrap at full size. The reference
      // overflows here, so its edit-link position is not a useful target.
      if (slug === 'dropdown-menu' || slug === 'carousel') {
        const key = slug === 'carousel' ? 'path' : 'title'
        assert.equal(actual[key].size,expected[key].size,detail)
        assert.ok(actual[key].lines > 1,detail)
        continue
      }
      assert.equal(actual.title.lines,1,detail)
      assert.equal(actual.path.lines,1,detail)
      // Allow subpixel rounding of the estimated glyph widths for titles
      // that already fit. Overwide titles can shrink by at most 15 percent.
      const reduction = expected.title.size - actual.title.size
      assert.ok(reduction >= 0 && reduction <= (expected.title.inside ? .5 : .15 * expected.title.size),detail)
      assert.equal(actual.path.size,['breadcrumb','accordion'].includes(slug) ? 13 : 14,detail)
      assert.ok(Math.abs(actual.height - expected.height) <= 1,detail)
      assert.ok(Math.abs(actual.edit - expected.edit) <= 1,detail)

      if (slug !== 'breadcrumb') continue
      // Both fits must release when the user enlarges text. A height change
      // also triggers the reader's resize observer at the same phone width.
      const zoom = await phone.addStyleTag({content:'html{font-size:200%!important}'})
      await resize(phone,375,901)
      const large = await measure(phone,false)
      const enlarged = name + ' enlarged ' + JSON.stringify(large)
      for (const key of ['title','path']) {
        assert.equal(large[key].text,actual[key].text,enlarged)
        assert.equal(large[key].size,2 * expected[key].size,enlarged)
        assert.ok(large[key].lines > 1 && large[key].inside,enlarged)
      }
      assert.ok(large.overflow <= 1,enlarged)
      await zoom.evaluate(el => el.remove())
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

// A sidebar row that shrinks to the desktop size also pulls the entire
// article below its demo up by three times the missing height.
async function sidebarRows(browser) {
  const pages = await Promise.all([
    open(browser,reference+'docs/components/sidebar/'),
    open(browser,target+'#/jaspr/docs/components/sidebar'),
  ])
  try {
    for (const [theme,breakpoint] of [['ascii',720],['neon',900],['win95',900]]) {
      await Promise.all(pages.map(async (page,i) => {
        await resize(page,1440,900)
        await select(page,theme,i === 0)
      }))
      for (const width of [375,breakpoint,breakpoint+1,1440]) {
        const [expected,actual] = await Promise.all(pages.map(async (page,i) => {
          await resize(page,width,900)
          return page.locator(i === 0
            ? '.kb-style-slot-active .arcane-demo-preview-scope button'
            : '[aria-label=Article] [data-sidebar-item]').evaluateAll(rows =>
              rows.filter(row => /Dashboard|Projects|Settings/.test(row.textContent))
                .map(row => row.getBoundingClientRect().height))
        }))
        assert.equal(expected.length,3)
        assert.deepEqual(actual,expected,theme + ' sidebar at ' + width)
      }
    }
  } finally {
    await Promise.all(pages.map(page => page.close()))
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    await sidebarRows(browser)
    await check(browser,'breadcrumb',['neon','minimalism','neubrutalism','neucomic','shadcn'])
    await check(browser,'alert-dialog',['neubrutalism'])
    await check(browser,'accordion',['neon','minimalism'])
    await check(browser,'combobox',['neon','neubrutalism'])
    await check(browser,'dropdown-menu',['neon'])
    await check(browser,'carousel',['minimalism'])
    console.log('Sidebar rows, component headings and source paths passed at 375px and enlarged text (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

main().catch(error => { console.error(error); process.exitCode = 1 })
