// node toolbar_spacing.cjs [reader-root] [--dark]
const assert = require('node:assert/strict')
const {chromium} = require('playwright')
const {open,select,resize,reader,themes,colorScheme} = require('./style_pages.cjs')

const roots = process.argv.slice(2).filter(arg => !arg.startsWith('--'))
const target = roots.length === 1 ? roots[0].replace(/\/?$/, '/') : reader

async function geometry(logo) {
  return logo.evaluate(link => {
    const bar = link.closest('.reader-toolbar')
    const hit = link.getBoundingClientRect()
    const center = hit.top + hit.height / 2
    const covers = x => link.contains(document.elementFromPoint(x,center))
    const other = [...bar.querySelectorAll('a,button,input,select')]
      .filter(el => el !== link && !link.contains(el))
      .map(el => ({
        ...el.getBoundingClientRect().toJSON(),
        label:el.getAttribute('aria-label'),
        isLink:el.matches('a'),
      }))
      .filter(rect => rect.width && rect.height)
    // Keep both GitHub links on Lexicon, including the one in the nav.
    const controls = other
      .filter(r => r.isLink || ['Reader theme','Palette','Light mode','Dark mode'].includes(r.label))
      .map(({label,top,bottom}) => ({label,top,bottom}))
    const next = Math.min(...other.filter(r => r.left > hit.left).map(r => r.left),innerWidth)
    // NeuBrutalism and NeuComic paint the logo on a bordered box. Hover
    // and keyboard focus must track that box, including in the narrow bar.
    const frame = [...link.querySelectorAll('*')].find(el =>
      parseFloat(getComputedStyle(el).borderLeftWidth) > 0)?.getBoundingClientRect()
    return {
      href:link.getAttribute('href'),
      controls,
      width:hit.width,
      height:hit.height,
      centerDelta:Math.abs(center - (bar.getBoundingClientRect().top + bar.getBoundingClientRect().height / 2)),
      centerHit:covers(hit.left + hit.width / 2),
      extraHit:next - hit.right > 6 && covers((next + hit.right) / 2),
      overlap:[hit,...other].some((a,i,all) => all.slice(i+1).some(b =>
        a.left < b.right - .5 && a.right > b.left + .5 &&
        a.top < b.bottom - .5 && a.bottom > b.top + .5)),
      outside:Math.max(-hit.left,hit.right - innerWidth,-hit.top,hit.bottom - bar.getBoundingClientRect().bottom),
      frameDelta:frame && Math.max(...['top','bottom','left','right'].map(edge =>
        Math.abs(hit[edge] - frame[edge]))),
    }
  })
}

async function checkToolbar(logo,site,theme,width,mode) {
  const box = await geometry(logo)
  const name = [site,theme,width,mode].join(' ') + ' ' + JSON.stringify(box)
  const labels = box.controls.map(r => r.label)
  assert.ok(labels.includes(mode === 'dark' ? 'Light mode' : 'Dark mode'),name)
  if (width >= 1440) {
    const required = ['Docs','Reader theme']
    if (site === 'jaspr') required.push('Ascii','Components','Styling','Palette')
    for (const control of required) assert.ok(labels.includes(control),name + ' missing ' + control)
    assert.equal(labels.filter(label => label === 'GitHub').length,site === 'jaspr' ? 1 : 2,name)
  }
  for (const edge of ['top','bottom']) {
    const values = box.controls.map(r => r[edge])
    assert.ok(Math.max(...values) - Math.min(...values) <= .5,name + ' mismatched toolbar ' + edge)
  }
  assert.equal(box.href,'#/' + site,name)
  assert.ok(box.width > 0 && box.height > 0 && box.centerHit,name)
  // Allow for the bottom border, which can be three pixels thick.
  assert.ok(box.centerDelta <= 2,name + ' off-center logo')
  assert.ok(box.outside <= 1 && !box.overlap && !box.extraHit,name)
  if (['neubrutalism','neucomic'].includes(theme)) {
    assert.ok(box.frameDelta <= 1,name + ' hit area extends beyond the logo frame')
  } else {
    // Allow space for the flag or text-art mark beside the wordmark.
    const max = theme === 'ascii' || theme === 'win95' ? 164 : 110
    assert.ok(box.width <= max,name + ' link covers unused toolbar space')
  }
}

async function checkLandscape(page,site,theme,width,height) {
  const name = [site,theme,width,height].join(' ')
  const toolbar = page.locator('.reader-toolbar')
  const sidebar = page.getByRole('region',{name:'Documentation navigation'})
  const search = page.getByPlaceholder('Search docs...')
  const button = label => page.getByRole('button',{name:label,exact:true})
  const drawer = width <= 900
  const compact = width <= 600
  if (drawer) {
    await button('Browse docs').click()
    // The responsive shell can replace controls as the drawer opens.
    await resize(page,width,height)
  }
  try {
    await sidebar.waitFor()
    const pickers = compact ? sidebar : toolbar
    for (const label of ['Reader theme','Palette']) {
      const count = await button(label).count()
      if (label === 'Palette' && site === 'lexicon' &&
          !['neubrutalism','shadcn'].includes(theme)) {
        assert.equal(count,0,name+' unexpected palette')
        continue
      }
      assert.equal(count,1,name+' '+label)
      const picker = pickers.getByRole('button',{name:label,exact:true})
      assert.ok(await picker.isVisible(),name+' misplaced '+label)
      const box = await picker.boundingBox()
      assert.ok(box && box.x >= 0 && box.x+box.width <= width+1 && box.y+box.height <= height+1,
        name+' clipped '+label)
    }
    assert.equal(await search.count(),1,name+' search field')
    assert.ok(await (drawer ? sidebar : toolbar).getByPlaceholder('Search docs...').isVisible(),name)
    const home = sidebar.getByRole('link',{name:'Home',exact:true})
    const box = await home.boundingBox()
    assert.ok(box && box.y >= 0 && box.y+box.height <= height+1,name+' Home below fold')
    if (site === 'lexicon') {
      // Top of the first row on the original Lexicon installation page.
      const [desktop,wide,small] = {
        ascii:[106.39,179.39,248.39],
        minimalism:[94.59,168.59,237.59],
        shadcn:[94.59,168.59,237.59],
        neon:[94.59,164.59,229.59],
        neubrutalism:[118,186.19,250.38],
      }[theme]
      const expected = compact ? small : drawer ? wide : desktop
      assert.ok(Math.abs(box.y-expected)<=1,name+' Home top '+box.y+' vs '+expected)
    }
    if (theme === 'ascii') assert.equal(box.height,width<=720 ? 44 : 32,name+' ASCII row')
  } finally {
    if (drawer) {
      await button('Close navigation').click()
      // The drawer button's old position overlaps the logo after resizing.
      await page.mouse.move(0,0)
    }
  }
}

async function check(browser,site) {
  const page = await open(browser,target + '#/' + site)
  const label = site === 'jaspr' ? 'ArcaneJaspr' : 'Example Docs'
  const logo = page.locator('.reader-toolbar a[aria-label="' + label + '"]')
  try {
    for (const theme of ['neubrutalism',...Object.keys(themes).filter(id => id !== 'neubrutalism')]) {
      if (site === 'lexicon' && ['win95','neucomic'].includes(theme)) continue
      await page.setViewportSize({width:1440,height:900})
      await select(page,theme,false)
      for (const [width,height] of [[1440,900],[1160,900],[1024,768],[901,900],[900,900],[901,420],
        [900,390],[844,390],[721,360],[720,360],[601,350],[600,340],[568,320],
        [375,900],[320,900],[1920,900]]) {
        await resize(page,width,height)
        await logo.waitFor()
        await checkToolbar(logo,site,theme,width,colorScheme)
        if (width>=568 && width<=1024) await checkLandscape(page,site,theme,width,height)
      }
    }
  } finally {
    await page.close()
  }
}

async function main() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    for (const site of ['jaspr','lexicon']) await check(browser,site)
    console.log('Toolbar logo bounds and control alignment passed across both collections (' + colorScheme + ').')
  } finally {
    await browser.close()
  }
}

module.exports = {checkToolbar}
if (require.main === module) main().catch(error => { console.error(error); process.exitCode = 1 })
