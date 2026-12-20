// node component_styles.cjs [original-root] [reader-root] [--dark]
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const {chromium} = require('playwright')
const {select, open, themes, original, reader, colorScheme} = require('./style_pages.cjs')

async function exercise(id, sample, name) {
  if (id === 'tabs') {
    const tabs = sample.getByRole('tab')
    assert.equal(await tabs.count(),2,name)
    for (const [from,to,key] of [[0,1,'ArrowRight'],[1,0,'ArrowLeft']]) {
      await tabs.nth(from).press(key)
      assert.equal(await tabs.nth(to).getAttribute('aria-selected'),'true',name)
      assert.equal(await sample.getByRole('tabpanel').textContent(),
        to ? 'Billing tab content' : 'Account tab content',name)
    }
  } else if (id === 'menubar' || id === 'navigation-menu') {
    const trigger = sample.locator('button[aria-expanded]').first()
    await trigger.press('Enter')
    assert.equal(await trigger.getAttribute('aria-expanded'),'true',name)
    await sample.page().keyboard.press('Escape')
    await sample.locator('button[aria-expanded=false]').first().waitFor()
    assert.equal(await trigger.getAttribute('aria-expanded'),'false',name)
  } else if (id === 'context-menu') {
    const trigger = sample.getByRole('button',{name:'Right-click me'})
    const width = await trigger.evaluate(el=>el.offsetWidth)
    assert.equal(width,await sample.evaluate(el=>el.offsetWidth),name+' trigger width')
    await trigger.click({button:'right'})
    await sample.locator('button[aria-expanded=true]').first().waitFor()
    await sample.page().keyboard.press('Escape')
    await sample.locator('button[aria-expanded=false]').first().waitFor()
  } else if (id === 'slider') {
    const range = sample.getByRole('slider')
    const value = Number(await range.inputValue())
    await range.press('ArrowRight')
    assert.ok(Number(await range.inputValue()) > value,name)
    await range.press('ArrowLeft')
  } else if (id === 'progress') {
    const bars = sample.getByRole('progressbar')
    assert.equal(await bars.count(),2,name)
    // Changing styles preserves the reader's control state. Finish the cycle
    // so each screenshot starts at the original 40 percent.
    const button = sample.getByRole('button').first()
    assert.equal(await bars.first().getAttribute('aria-valuenow'),'40',name)
    for (const amount of [60,80,100,0,20,40]) {
      await button.click()
      for (const bar of [bars.first(),bars.last()]) {
        assert.equal(await bar.getAttribute('aria-valuenow'),String(amount),name)
      }
    }
  } else if (id === 'resizable') {
    const handle = sample.getByRole('separator')
    const before = Number(await handle.getAttribute('aria-valuenow'))
    await handle.press('ArrowRight')
    assert.equal(Number(await handle.getAttribute('aria-valuenow')),before + 5,name)
    await handle.press('ArrowLeft')
    assert.equal(Number(await handle.getAttribute('aria-valuenow')),before,name)
  } else if (id === 'skeleton') {
    const loading = sample.locator('[data-skeleton]')
    assert.equal(await loading.count(),6,name)
    if (name.startsWith('skeleton-ascii-')) {
      assert.match(await loading.first().textContent(),/^░░▒▒▓▓▒▒/,name)
    }
  } else if (id === 'chart') {
    const text = await sample.textContent()
    for (const label of ['Revenue','Jan','Feb','Mar','Apr','12','18','16','24'])
      assert.ok(text.includes(label),name+' '+label)
  } else if (id === 'pagination') {
    const current = sample.locator('[aria-current=page]')
    const initial = await current.getAttribute('aria-label')
    assert.equal(await sample.locator('[data-page-style]').count(),10,name)
    for (const action of ['Next page','Previous page']) {
      await sample.getByRole('button',{name:action,exact:true}).click()
      assert.equal(await current.getAttribute('aria-label') === initial, action === 'Previous page',name)
    }
  } else if (id === 'accordion' || id === 'collapsible') {
    const trigger = sample.locator('button[aria-expanded]').first()
    const initial = await trigger.getAttribute('aria-expanded')
    async function checkCorners() {
      if (id !== 'collapsible' || await trigger.getAttribute('data-disclosure') !== 'shadcn') return
      const corners = await trigger.evaluate(button=>{
        const style = getComputedStyle(button)
        return [style.borderTopLeftRadius, style.borderBottomLeftRadius]
      })
      const expanded = await trigger.getAttribute('aria-expanded') === 'true'
      assert.deepEqual(corners,['8px',expanded ? '0px' : '8px'],name+' trigger corners')
    }
    await checkCorners()
    await trigger.click()
    assert.notEqual(await trigger.getAttribute('aria-expanded'),initial,name)
    await checkCorners()
    await trigger.press('Enter')
    assert.equal(await trigger.getAttribute('aria-expanded'),initial,name)
    await checkCorners()
  } else if (id === 'input-group') {
    const field = sample.locator('input')
    const button = sample.getByRole('button',{name:'Go',exact:true})
    assert.ok(await button.isDisabled(),name)
    await field.fill('button')
    assert.ok(await button.isEnabled(),name)
    await field.fill('')
  } else if (id === 'input-otp') {
    assert.equal(await sample.locator('input').count(),6,name)
  } else if (id === 'breadcrumb') {
    assert.equal(await sample.getByRole('link').count(),2,name)
    assert.equal(await sample.locator('[aria-current=page]').textContent(),'Button',name)
  }
}

async function run() {
  const folder = process.env.ARCANE_COMPONENT_CAPTURES
  if (folder) fs.mkdirSync(folder,{recursive:true})
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  const failures = []
  try {
    const examples = [
      'pagination','breadcrumb','alert','accordion','collapsible','badge','kbd','input-group','input-otp',
      'tabs','menubar','navigation-menu','slider','progress','chart','button-group','sidebar',
      'alert-dialog','context-menu','dropdown-menu','direction','item','separator','sonner',
      'spinner','skeleton','card','carousel','empty','combobox','date-picker','field','checkbox','radio-group',
      'aspect-ratio','avatar','button','calendar','command','data-table','dialog','drawer','hover-card',
      'input','popover','resizable','scroll-area','select','sheet','switch','table','textarea',
      'toggle-group','toggle','tooltip','typography'
    ]
    const guides = [
      'concepts/aliases','concepts/styling','concepts/theming','concepts/tokens',
      'styles/borders','styles/colors','styles/display','styles/effects','styles/spacing','styles/typography'
    ]
    const routes = process.argv.includes('--guides') ? guides : examples.map(id=>'components/'+id)
    for (const page of routes) {
      const id = page.startsWith('components/') ? page.split('/')[1] : page.replace('/','-')
      const route = 'docs/'+page
      const motion = {animate:id === 'skeleton'}
      const [source,app] = await Promise.all([
        open(browser,original+route+'/',motion),open(browser,reader+'#/jaspr/'+route,motion)
      ])
      const reference = source.locator('.kb-style-slot-active .arcane-demo-preview-scope .arcane-box > *').first()
      const sample = app.locator('[aria-label=Article] .arcane-ui section').first()
      for (const theme of Object.keys(themes)) {
        await Promise.all([select(source,theme,true),select(app,theme,false)])
        if (theme === 'ascii' && guides.includes(page)) {
          // The outer theme link can finish before the nested demo sheet.
          // A cold load otherwise captures browser-default fonts and buttons.
          await source.waitForFunction(() => {
            const demo = document.querySelector('.kb-style-slot-active [data-ascii-demo]')
            return demo && getComputedStyle(demo).fontFamily.includes('ArcaneMono')
          })
        }
        const pair = [reference,sample]
        if (motion.animate) {
          // Some original themes force their pulse with !important. Freeze
          // both implementations at the same elapsed time, including glyphs.
          await Promise.all(pair.map(async el=>{
            await el.scrollIntoViewIfNeeded()
            await el.evaluate(async root=>{
              // Ascii corner artwork sits outside the skeleton but overlaps
              // the sample. Freeze it on the same frame as the placeholders.
              const preview = root.closest('.ascii-preview,[data-ascii-dotted]') ?? root
              const animations = preview.getAnimations({subtree:true})
              for (const a of animations) a.pause()
              await Promise.all(animations.map(a=>a.ready))
              for (const a of animations) a.currentTime = 300
            })
          }))
        }
        await Promise.all(pair.map(el=>el.evaluate(async root=>{
          // A nested theme can introduce new font faces after fonts.ready.
          await Promise.all(Array.from(root.querySelectorAll('button,h3,h4,p,[data-avatar] span,.arcane-avatar'),node=>{
            const s = getComputedStyle(node)
            return document.fonts.load(s.fontWeight+' '+s.fontSize+' '+s.fontFamily,node.textContent)
          }))
          await document.fonts.ready
          await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
        })))
        const name = [id,theme,colorScheme].join('-')
        if (id === 'aspect-ratio') {
          const frames = await Promise.all(pair.map((el,i)=>el.evaluate((root,reader)=>{
            const style = getComputedStyle(reader ? root.firstElementChild : root)
            return [style.overflowX,style.overflowY,style.borderRadius]
          },i)))
          assert.deepEqual(frames[1],frames[0],name+' media clipping and corners')
        }
        if (id === 'avatar' && theme === 'shadcn') {
          const widths = await Promise.all(pair.map((el,i)=>el.evaluate((root,reader)=>
            [...root.querySelectorAll(reader ? '[data-avatar] > span > span:first-child' : '.arcane-avatar-fallback')]
              .map(initials=>initials.getBoundingClientRect().width),i)))
          assert.ok(widths[0].length,name+' initials')
          assert.deepEqual(widths[1],widths[0],name+' initials clipping width')
        }
        if (theme === 'neon' && id === 'accordion') {
          const frames = await Promise.all(pair.map((el,i)=>el.evaluate((root,reader)=>{
            const box = reader ? root.firstElementChild : root
            const icons = box.querySelectorAll(reader ? '[data-disclosure-icon] > span' : '.faq-chevron i')
            return [getComputedStyle(box).borderRadius,...Array.from(icons,icon=>
              icon.getBoundingClientRect().top-icon.parentElement.getBoundingClientRect().top)]
          },i)))
          assert.equal(frames[0].length,3,name+' two FAQ markers')
          assert.deepEqual(frames[1],frames[0],name+' corners and icon baselines')
        }
        if (id === 'alert' && ['neucomic','neubrutalism'].includes(theme)) {
          const marks = await Promise.all(pair.map(el=>el.evaluate(root=>
            [...root.querySelectorAll('*')].filter(node=>/^[ℹ✓]\uFE0E?$/.test(node.textContent))
              .map(node=>getComputedStyle(node).lineHeight))))
          assert.equal(marks[0].length,2,name+' information and success icons')
          assert.deepEqual(marks[1],marks[0],name+' icon line heights')
        }
        if (id === 'menubar' && theme === 'shadcn') {
          const shadows = await Promise.all(pair.map((el,i)=>el.evaluate((root,reader)=>
            getComputedStyle(reader ? root.firstElementChild : root).boxShadow,i)))
          assert.notEqual(shadows[0],'none',name+' source shadow')
          assert.equal(shadows[1],shadows[0],name+' menu shadow')
        }
        if (theme === 'ascii' && ['card','aspect-ratio','carousel','resizable'].includes(id)) {
          const corners = await Promise.all(pair.map(el=>el.evaluate(n=>
            [...n.querySelectorAll('.ascii-south,[data-edge=bottom]')]
              .map(edge=>getComputedStyle(edge,'::after').content))))
          assert.ok(corners[0].length, name+' card frame')
          assert.deepEqual(corners[1],corners[0], name+' lower right stroke')
        }
        if (theme === 'ascii' && id === 'sidebar') {
          const marks = await Promise.all(pair.map(el=>el.evaluate(n=>
            [...n.querySelectorAll('button')].map(button=>getComputedStyle(button,'::before').fontWeight))))
          assert.deepEqual(marks[1],marks[0],name+' tree marker weight')
        }
        if (id.startsWith('concepts-')) {
          const [expected, actual] = await Promise.all(pair.map(el=>el.evaluate(n=>{
            const root = n.getBoundingClientRect()
            return Array.from(n.querySelectorAll('button'),button=>{
              const r = button.getBoundingClientRect()
              return [r.x-root.x,r.y-root.y,r.width,r.height]
            })
          })))
          assert.deepEqual(actual,expected,name+' button layout')
        }
        if (id === 'concepts-aliases') {
          const [expected, actual] = await Promise.all(pair.map(el=>el.evaluate(n=>{
            const box = n.tagName === 'SECTION' ? n.firstElementChild : n
            return getComputedStyle(box).backgroundColor
          })))
          assert.equal(actual,expected,name+' secondary surface')
        }
        if (id === 'resizable') {
          const [before,after] = await Promise.all(pair.map(el=>
            el.evaluate(n=>n.getBoundingClientRect().height)))
          assert.ok(Math.abs(before-after) <= 1/32,name+' fractional panel height '+before+' vs '+after)
        }
        if (theme === 'ascii' && ['date-picker','combobox'].includes(id)) {
          const [expectedTrigger,actualTrigger] = await Promise.all(pair.map(el=>
            el.locator('button').first().evaluate(button=>{
              const box = button.getBoundingClientRect()
              const label = button.firstElementChild.getBoundingClientRect()
              return [box.width,box.height,label.x-box.x,label.y-box.y,label.height]
            })))
          assert.deepEqual(actualTrigger,expectedTrigger,name+' bracket spacing and label baseline')
        }
        if (['date-picker','combobox'].includes(id) && theme !== 'win95') {
          const [expected,actual] = await Promise.all(pair.map(el=>
            el.locator('button').first().evaluate(button=>{
              const box = button.getBoundingClientRect()
              const mark = button.querySelector('span:last-child i') ||
                button.lastElementChild.lastElementChild || button.lastElementChild
              const r = mark.getBoundingClientRect()
              const css = getComputedStyle(mark)
              return [mark.textContent,r.x-box.x,r.y-box.y,r.width,r.height,css.fontWeight,
                Number(css.opacity)*Number(getComputedStyle(mark.parentElement).opacity)]
            })))
          assert.deepEqual(actual,expected,name+' picker glyph')
        }
        if (theme === 'ascii' && (id === 'button' || id === 'input-group')) {
          const [sourceFrames,readerFrames] = await Promise.all(pair.map(el=>el.evaluate(n=>{
            const root = n.getBoundingClientRect()
            return {
              controls: Array.from(n.querySelectorAll('input,button'),control=>{
                const rect = control.getBoundingClientRect()
                return [rect.width,rect.height,rect.top-root.top]
              }),
              rails: Array.from(n.querySelectorAll('.ascii-west,[data-edge=left]'),rail=>
                getComputedStyle(rail,'::before').content.slice(1,2))
            }
          })))
          assert.deepEqual(readerFrames,sourceFrames,name+' control positions and rail glyphs')
        }
        if (theme === 'ascii' && id === 'select') {
          const chevron = sample.locator('.au-picker > span[aria-hidden=true]')
          assert.equal(await chevron.textContent(),'⌄',name+' chevron')
        }
        if (id === 'tabs' && ['win95','neucomic'].includes(theme)) {
          const [expected,actual] = await Promise.all(pair.map(el=>el.evaluate(n=>{
            const origin = n.getBoundingClientRect().top
            return Array.from(n.querySelectorAll('[role=tab]'),tab=>{
              const css = getComputedStyle(tab)
              return [tab.getBoundingClientRect().top-origin,css.padding,css.marginBottom,
                css.boxShadow,css.transform,css.backgroundSize]
            })
          })))
          assert.equal(expected.length,2,name)
          assert.deepEqual(actual,expected,name+' tab edges and alignment')
        }
        if (id === 'button-group' && theme === 'neubrutalism') {
          const [expected,actual] = await Promise.all(pair.map(el=>el.evaluate(n=>
            Array.from(n.querySelectorAll('div'),div=>getComputedStyle(div).boxShadow)
              .filter(shadow=>shadow!=='none'))))
          assert.equal(expected.length,3,name)
          assert.deepEqual(actual,expected,name+' group surface shadows')
        }
        if (id === 'button-group' && ['win95','neucomic'].includes(theme)) {
          const [sourceRows,readerRows] = await Promise.all(pair.map(el=>el.evaluate(n=>
            Array.from(n.querySelectorAll('button'),btn=>btn.offsetHeight))))
          assert.equal(sourceRows.length,6,name)
          assert.deepEqual(readerRows,sourceRows,name+' group, toolbar and panel')
        }
        if (id === 'chart' && ['neucomic','neubrutalism','shadcn'].includes(theme)) {
          const [sourceFrame,readerFrame] = await Promise.all(pair.map(el=>el.evaluate(n=>{
            const frame = n.tagName === 'SECTION' ? n.firstElementChild : n
            const style = getComputedStyle(frame)
            return [style.border,style.boxShadow]
          })))
          assert.deepEqual(readerFrame,sourceFrame,name+' frame')
        }
        if (id === 'slider' && theme === 'shadcn') {
          const [originalShadow, readerShadow] = await Promise.all(pair.map(el=>el.evaluate(n=>
            getComputedStyle(n.querySelector('.arcane-slider-thumb, .meter-thumb')).boxShadow)))
          assert.equal(readerShadow,originalShadow,name+' thumb shadow')
        }
        if (id === 'sidebar' && ['neon','win95'].includes(theme)) {
          const [sourceButtons,readerButtons] = await Promise.all(pair.map(el=>el.evaluate(n=>
            Array.from(n.querySelectorAll('button'),(btn,index)=>{
              const style = getComputedStyle(btn)
              return [style.backgroundColor,style.color,index === 0 ? style.outlineColor : null]
            }))))
          assert.equal(sourceButtons.length,3,name)
          assert.deepEqual(readerButtons,sourceButtons,name+' fills, text and selection outline')
        }
        if (id === 'typography' || id === 'spinner' || guides.includes(page)) {
          const [sourceType,readerType] = await Promise.all(pair.map(el=>el.evaluate((n,theme)=>
            Array.from(n.querySelectorAll('h3,h4,p'),x=>{
              const s=getComputedStyle(x)
              return [x.textContent,s.fontFamily.split(',')[0].replaceAll('"',''),s.fontSize,s.fontWeight,s.lineHeight,s.letterSpacing,theme === 'win95' ? s.color : null]
            }),theme)))
          // The ASCII colors example replaces CSS pseudo-elements with
          // explicit swatches so the same art can be painted on Flutter.
          try {
            if (id === 'styles-colors' && theme === 'ascii') {
              assert.equal(readerType.filter(row=>row[0]==='░▒▓██▓▒░').length,3,name)
              assert.deepEqual(readerType.filter(row=>row[0]!=='░▒▓██▓▒░'),sourceType,name+' labels')
            } else {
              assert.deepEqual(readerType,sourceType,name+' type')
            }
          } catch (error) {
            failures.push(error.message)
          }
        }
        const [expected,actual] = await Promise.all(pair.map(el=>el.evaluate(n=>[n.offsetWidth,n.offsetHeight])))
        console.log(name,expected,actual)
        if (expected.some((value,i)=>Math.abs(value-actual[i])>1)) failures.push(name+' '+expected+' vs '+actual)
        if (folder) await Promise.all(pair.map((el,i)=>el.screenshot({
          path:path.join(folder,name+(i?'-reader':'-original')+'.png')
        })))
        await exercise(id,sample,name)
      }
      await Promise.all([source.close(),app.close()])
    }
    assert.equal(failures.length,0,failures.join('\n'))
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
