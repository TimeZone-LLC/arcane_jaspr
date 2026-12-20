// Run with a statically built reader, e.g. node home.cjs http://localhost:19848/reader/
const assert = require('node:assert/strict')
const fs = require('node:fs')
const {pickerLabels} = require('./style_pages.cjs')
const path = require('node:path')
const {chromium, webkit} = require('playwright')
const base = (process.argv.slice(2).find(a => !a.startsWith('--')) ||
  'http://127.0.0.1:19848/reader/').replace(/\/?$/, '/')
const engine = process.argv.includes('--webkit') ? webkit : chromium
const shots = process.env.ARCANE_HOME_CAPTURES
const families = ['Ascii','Minimalism','Windows 95','Shadcn','Neon','NeuComic','NeuBrutalism']

async function main() {
  const browser = await engine.launch(engine === chromium ?
    {executablePath:process.env.CHROME_EXECUTABLE} : {})
  try {
    const page = await browser.newPage({viewport:{width:1440,height:920},colorScheme:'light'})
    page.setDefaultTimeout(18000)
    const errors = []
    page.on('pageerror', e => errors.push(e.message))
    const article = page.getByRole('region',{name:'Article'})
    const button = name => article.getByRole('button',{name,exact:true})
    const role = name => page.getByRole('button',{name,exact:true})
    const settle = () => page.evaluate(async () => {
      await document.fonts.ready
      await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
    })
    const choose = async name => {
      await role('Reader theme').click()
      const menu = page.getByRole('menu',{name:'Stylesheets'})
      await menu.getByRole('menuitemradio',{name,exact:true}).click()
      await menu.waitFor({state:'hidden'})
      await page.mouse.move(0,0)
      await settle()
    }
    const shot = async (theme,width) => {
      if (!shots) return
      // A lab search or a replay control can scroll a long page. Capture
      // the actual Home entrance after each responsive layout settles.
      await page.evaluate(() => window.scrollTo({top:0,behavior:'instant'}))
      await settle()
      assert.equal(await page.evaluate(()=>scrollY),0,theme+' homepage origin')
      if (theme.startsWith('Ascii')) {
        // Sample the glyph animation after the tagline has decoded.
        await article.getByText('A universe made of characters.',{exact:true}).first().waitFor()
      }
      fs.mkdirSync(shots,{recursive:true})
      await page.screenshot({path:path.join(shots,theme+'-'+width+'.png')})
    }
    const checkPhone = async name => {
      for (const width of [375,320]) {
        await page.setViewportSize({width,height:800})
        await role('Browse docs').waitFor()
        await settle()
        const dims = await article.evaluate(n=>[n.scrollWidth,n.clientWidth,document.documentElement.scrollWidth])
        assert.ok(dims[0]<=dims[1]+1 && dims[2]<=width+1, name+' '+width+' overflow '+dims)
        await shot(name,width)
      }
      await page.setViewportSize({width:1440,height:920})
      await role('Reader theme').waitFor()
    }
    // Recheck the same home after switching modes without reloading it.
    // The toolbar can change its label while the article keeps the old colors.
    const checkModeSwitch = async (name, dark) => {
      const background = () => article.evaluate(el => {
        for (; el; el = el.parentElement) {
          const color = getComputedStyle(el).backgroundColor
          if (color !== 'rgba(0, 0, 0, 0)') return color
        }
        return null
      })
      const before = await background()
      const toggle = dark ? 'Dark mode' : 'Light mode'
      const restore = dark ? 'Light mode' : 'Dark mode'
      await role(toggle).click()
      await role(restore).waitFor()
      await settle()
      assert.notEqual(await background(),before,name+' article colors')
      if (name.endsWith('Ascii')) {
        await button(dark ? 'Light' : 'Dark').waitFor()
        await article.locator('pre[data-scene][data-animating]').first().waitFor()
      } else if (name.endsWith('Minimalism')) {
        await article.locator('.au-orbit[data-animate]').waitFor()
      } else {
        await article.getByText('83 live examples',{exact:true}).waitFor()
      }
      const variant = name+(dark ? '-dark' : '-light')
      await shot(variant,1440)
      await checkPhone(variant)
      await role(restore).click()
      await role(toggle).waitFor()
      await settle()
      assert.equal(await background(),before,name+' restored colors')
    }
    await page.goto(base+'#/jaspr/docs',{waitUntil:'networkidle'})
    await page.getByRole('region',{name:'Documentation navigation'})
      .getByRole('link',{name:'Home',exact:true}).click()
    assert.equal(page.url(),base+'#/jaspr')
    for (const name of families) {
      await choose(name)
      // ArcaneCells contains capitals and digits only. Lowercase letters
      // would silently render with a system face in the same heading.
      const title = 'Arcane Jaspr documentation.'
      const landing = article.getByText(name === 'Ascii' ? title.toUpperCase() : title,{exact:true})
      await landing.waitFor()
      if (name === 'Ascii' || name === 'NeuBrutalism') {
        const family = name === 'Ascii' ? 'ArcaneCells' : 'Syne'
        const actual = await landing.evaluate(async el => {
          await document.fonts.ready
          const style = getComputedStyle(el)
          const faces = await document.fonts.load(style.fontWeight+' '+style.fontSize+' '+style.fontFamily,el.textContent)
          return faces.map(face => face.family.replaceAll('"',''))
        })
        assert.equal(actual[0],family,name+' landing font')
      }
      if (name === 'Ascii') {
        const scene = article.locator('pre[data-scene^=nebula]').first()
        await scene.waitFor()
        await scene.scrollIntoViewIfNeeded()
        // Mixed fallback fonts shift the Braille plots, banner and frame corners.
        for (const art of [
          article.locator('span[aria-hidden=true]').filter({hasText:/[\u2800-\u28ff]{32}/}).first(),
          ...['╭','╮','╰','╯'].map(glyph => article.getByText(glyph,{exact:true}).first()),
          article.getByText(/▓██/).first()
        ]) {
          const family = await art.evaluate(el=>getComputedStyle(el).fontFamily.split(',')[0].replaceAll('"',''))
          assert.equal(family,'ArcaneMono','ASCII art font')
        }
        const widths = await scene.evaluate(async el => {
          const style = getComputedStyle(el)
          const ctx = document.createElement('canvas').getContext('2d')
          ctx.font = style.fontSize+' '+style.fontFamily
          await document.fonts.load(ctx.font,'M⠁⣿█✦')
          return Array.from(' M⠁⣿█✦', glyph=>ctx.measureText(glyph).width)
        })
        assert.ok(widths[0]>0 && widths.every(w=>w===widths[0]),'Scene glyph advances: '+widths)
        await article.locator('pre[data-scene^=nebula][data-animating]').waitFor()
        const frame = await scene.textContent()
        await page.waitForFunction(frame => document.querySelector('pre[data-scene^=nebula]').textContent !== frame,frame)
        await shot(name,1440)
        await button('Next background').click()
        const aurora = article.locator('pre[data-scene^=aurora]')
        await aurora.waitFor()
        await button('Pause motion').click()
        await page.waitForFunction(() => !document.querySelector('pre[data-animating]'))
        // Both controls share the ASCII clock. A manual pause must not
        // look like an operating system preference or disable other themes.
        await role('Resume motion').click()
        await aurora.and(article.locator('[data-animating]')).waitFor()
        await page.locator('.reader-toolbar').getByRole('button', {name:'Pause motion'}).click()
        await button('Play motion').click()
        await aurora.and(article.locator('[data-animating]')).waitFor()
        await button('Previous background').click()
        await scene.waitFor()
        const scenes = article.getByRole('combobox',{name:'Background'})
        assert.equal((await pickerLabels(scenes)).length,15)
      } else if (name === 'Minimalism') {
        const orbit = article.locator('.au-orbit')
        await orbit.waitFor()
        await orbit.scrollIntoViewIfNeeded()
        assert.equal(await orbit.locator('.au-track').count(),4)
        const track = orbit.locator('.au-track').first()
        const transform = await track.evaluate(n=>getComputedStyle(n).transform)
        await page.waitForFunction(t => getComputedStyle(document.querySelector('.au-track')).transform !== t, transform)
        await shot(name,1440)
        await button('Pause motion').click()
        assert.equal(await orbit.getAttribute('data-animate'),null)
        await button('Resume motion').click()
        await button('Replay motion').click()
        await article.locator('.au-orbit[data-animate]').waitFor()
        const input = article.getByPlaceholder('Search all 83 examples…')
        await input.fill('slot counter')
        await article.getByText('Slot Counter',{exact:true}).first().waitFor({state:'attached'})
        await input.fill('')
      } else {
        const lab = article.getByText('83 live examples',{exact:true})
        await lab.waitFor()
        const [heading,examples] = await Promise.all([landing.boundingBox(),lab.boundingBox()])
        assert.ok(heading && examples && heading.y + heading.height <= examples.y,
          name+' landing heading must precede the example lab')
        await shot(name,1440)
        await button('Pause motion').click()
        await button('Resume motion').click()
        const components = article.getByRole('combobox',{name:'Component',exact:true})
        assert.equal((await pickerLabels(components)).length,83)
      }
      if (name === 'Windows 95') {
        for (const label of ['Explore Ascii','Browse Components']) {
          const link = article.getByRole('link',{name:label,exact:true}).first()
          const face = await link.evaluate(el => {
            const style = getComputedStyle(el)
            return {
              height:el.getBoundingClientRect().height,
              family:style.fontFamily.split(',')[0].replaceAll('"',''),
              size:style.fontSize, weight:style.fontWeight, lineHeight:style.lineHeight,
            }
          })
          assert.deepEqual(face,{
            height:44, family:'Pixelated MS Sans Serif', size:'15.2px', weight:'800', lineHeight:'15.2px',
          },label+' Windows 95 landing link')
          const bevel = () => link.evaluate(async el => {
            await Promise.all(el.getAnimations().map(animation => animation.finished))
            return getComputedStyle(el).boxShadow
          })
          const raised = await bevel()
          await link.hover()
          await page.mouse.down()
          try {
            assert.notEqual(await bevel(),raised,label+' needs a pressed bevel')
          } finally {
            await page.mouse.move(0,0)
            await page.mouse.up()
          }
          assert.equal(await bevel(),raised,label+' stayed pressed')
        }
      }
      await checkPhone(name)
      await checkModeSwitch(name,true)
      console.log(name+' light and dark home passed')
    }
    await choose('Ascii')
    await role('Dark mode').click()
    await button('Light').waitFor()
    await article.getByText(/DEEP SPACE/).first().waitFor()
    await shot('Ascii-dark',1440)
    await page.goto(base+'#/lexicon')
    await page.getByRole('region',{name:'Documentation navigation'})
      .getByRole('link',{name:'Home',exact:true}).waitFor()
    for (const name of ['Ascii','Minimalism','Neon','Shadcn','NeuBrutalism']) {
      await choose(name)
      if (name === 'Ascii') {
        await button('Light').waitFor()
        await article.locator('pre[data-scene^=nebula][data-animating]').waitFor()
      } else if (name === 'Minimalism') {
        await article.locator('.au-orbit[data-animate]').waitFor()
        await article.locator('.au-orbit').locator('../..').getByText('Minimalism',{exact:true}).waitFor()
        await button('Replay entrance').click()
      } else {
        await article.getByText('83 live examples',{exact:true}).waitFor()
      }
      await shot('Lexicon-'+name,1440)
      await checkPhone('Lexicon-'+name)
      await checkModeSwitch('Lexicon-'+name,false)
      console.log('Lexicon '+name+' dark and light home passed')
    }
    await page.goto(base+'#/jaspr')
    await page.emulateMedia({reducedMotion:'reduce'})
    await choose('Ascii')
    await article.locator('pre[data-scene]').first().waitFor()
    assert.equal(await article.locator('[data-animating]').count(),0)
    await choose('Minimalism')
    await article.locator('.au-orbit').waitFor()
    assert.equal(await article.locator('.au-orbit[data-animate]').count(),0)
    assert.deepEqual(errors,[])
  } finally {
    await browser.close()
  }
}
main().catch(e=>{console.error(e);process.exitCode=1})
