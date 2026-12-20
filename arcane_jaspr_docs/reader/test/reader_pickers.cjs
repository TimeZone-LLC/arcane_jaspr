// node reader_pickers.cjs [original-root] [reader-root] [--dark] [--webkit] [--scrollbars | --classic | --overlay]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,themes,colorScheme} = require('./style_pages.cjs')

function inspect(menu,webkit) {
  const {left,top,right,bottom} = menu.getBoundingClientRect()
  const buttons = [...menu.querySelectorAll('button')]
  const widths = buttons.map(button=>button.getBoundingClientRect().width)
  // WebKit temporarily intercepts the last 15px with an overlay scrollbar
  // when focusing an offscreen choice. Still verify the full width above.
  const inset = webkit && menu.scrollHeight>menu.clientHeight ? 16 : 5
  const rows = buttons.map(button=>{
    const box = button.getBoundingClientRect()
    const y = box.top+box.height/2
    if (y<=top || y>=bottom) return true
    return button.contains(document.elementFromPoint(left+menu.clientWidth-inset,y))
  })
  return {width:menu.clientWidth,widths,rows,left,top,right,bottom,overflow:menu.scrollWidth-menu.clientWidth}
}
function scrollbar() {
  const root = document.documentElement
  const style = getComputedStyle(root)
  return [style.scrollbarWidth,style.scrollbarColor,style.scrollbarGutter]
}

async function scrollWin95Picker(page,button,position) {
  // A short viewport makes the list scroll independently of the document.
  await resize(page,844,220)
  await page.evaluate(()=>scrollTo(0,0))
  const trigger = button('Reader theme')
  const menu = page.getByRole('region',{name:'Stylesheets',exact:true})
  const gap = async ()=>(await menu.boundingBox()).y-(await trigger.boundingBox()).y
  const before = await position()
  await trigger.click()
  await menu.waitFor()
  await page.keyboard.press('ArrowDown')
  const focused = ()=>menu.evaluate(el=>[...el.querySelectorAll('button')].indexOf(document.activeElement))
  const row = await focused()
  assert.ok(row>=0)
  const offset = await gap()
  await menu.evaluate(el=>{el.scrollTop=24})
  const top = await menu.evaluate(el=>el.scrollTop)
  assert.ok(top>0,'Win95 list did not scroll')
  assert.deepEqual(await position(),before,'Win95 list scrolled the document')
  await page.evaluate(()=>scrollTo(0,5))
  await resize(page,844,220)
  assert.deepEqual(await position(),[5,...before.slice(1)])
  assert.equal(await gap(),offset,'Win95 menu detached from toolbar')
  assert.equal(await focused(),row,'Win95 menu lost keyboard focus')
  assert.equal(await menu.evaluate(el=>el.scrollTop),top,'Win95 list jumped on scroll')
  await page.evaluate(()=>scrollTo(0,450))
  await menu.waitFor({state:'hidden'})
  await resize(page,844,220)
  assert.deepEqual(await position(),[450,...before.slice(1)])
  assert.ok(await trigger.evaluate(el=>el!==document.activeElement),'Win95 focused offscreen trigger')
  await page.evaluate(()=>scrollTo(0,0))
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const mode = process.argv.includes('--classic') ? 'disable' :
    process.argv.includes('--overlay') ? 'enable' : null
  const browser = await engine.launch(mode || process.argv.includes('--scrollbars')
    ? {ignoreDefaultArgs:['--hide-scrollbars'],args:mode && engine===chromium
      ? ['--'+mode+'-features=OverlayScrollbar,FluentOverlayScrollbar,OverlayScrollbars'] : []}
    : {})
  let count = 0
  try {
    for (const book of ['jaspr','lexicon']) {
      const source = await open(browser,new URL('/arcane_'+book+'/',original).href+(book==='jaspr'?'docs/':''))
      const page = await open(browser,reader+'#/'+book+'/docs')
      page.setDefaultTimeout(6000)
      const button = name=>page.getByRole('button',{name,exact:true})
      const position = ()=>page.evaluate(()=>[scrollY,document.documentElement.clientWidth,
        getComputedStyle(document.documentElement).overflowY])
      for (const id of Object.keys(themes)) {
        if (book==='lexicon' && ['neucomic','win95'].includes(id)) continue
        await resize(page,1440,900)
        await Promise.all([select(page,id,false),select(source,id,true)])
        assert.deepEqual(await page.evaluate(scrollbar),await source.evaluate(scrollbar),
          [book,id,colorScheme,'document scrollbar'].join(' '))
        if (id==='win95') await scrollWin95Picker(page,button,position)
        for (const [width,height] of [[1440,900],[844,390],[375,710]]) {
          await resize(page,width,height)
          if (width<600) {
            // With overflow hidden, html.clientWidth includes the reserved
            // gutter. Measure the actual document on both sides of the change.
            const contentWidth = ()=>page.locator('.reader-document').evaluate(el=>el.offsetWidth)
            const beforeWidth = await contentWidth()
            await button('Browse docs').click()
            await resize(page,width,height)
            assert.equal(await contentWidth(),beforeWidth,book+' '+id+' drawer changed page width')
          }
          // Win95's toolbar scrolls with the page. Keep its trigger visible.
          else await page.evaluate(y=>scrollTo(0,y),id==='win95' ? 0 : 140)
          for (const [label,name] of [['Reader theme','Stylesheets'],['Palette','Palettes']]) {
            if (!await button(label).count() && label==='Palette' && book==='lexicon' &&
              !['neubrutalism','shadcn'].includes(id)) continue
            const drawer = page.locator('.reader-layers [aria-label="Documentation navigation"]')
            const drawerTop = width<600 ? (await drawer.boundingBox()).y : null
            // Compare layout without the printed themes' transient hover translation.
            const layout = ()=>button(label).evaluate(el=>[el.offsetLeft,el.offsetTop,el.offsetWidth,el.offsetHeight])
            const triggerLayout = await layout()
            const before = await position()
            await button(label).click()
            const menu=page.getByRole('region',{name,exact:true})
            await menu.waitFor()
            await resize(page,width,height)
            const key = [book,id,width,label,colorScheme].join(' ')
            assert.deepEqual(await position(),before,key+' document scroll changed')
            if (width>=600) {
              assert.ok(!['hidden','clip'].includes(before[2]),key+' locked document')
            }
            const options = menu.getByRole('button')
            const active = menu.getByRole('button',{pressed:true})
            assert.equal(await active.count(),1,key+' selection')
            assert.ok(await active.evaluate(el=>el===document.activeElement),key+' selection focus')
            const anchor = await button(label).boundingBox()
            const box = await menu.boundingBox()
            assert.ok(box.y>=anchor.y+anchor.height-1 || box.y+box.height<=anchor.y+1,key+' covers trigger')
            await options.first().hover()
            // Chromium can paint a temporary overlay track after scrolling
            // the selected option into view. Recheck the same edge at rest.
            let face = await menu.evaluate(inspect,engine===webkit)
            if (!face.rows.every(Boolean) && engine===chromium &&
                await menu.evaluate(el=>el.scrollHeight>el.clientHeight && el.offsetWidth===el.clientWidth)) {
              const deadline = Date.now()+2500
              while (!face.rows.every(Boolean) && Date.now()<deadline) {
                await page.waitForTimeout(100)
                face = await menu.evaluate(inspect,false)
              }
            }
            assert.ok(face.widths.length>0 && face.widths.every(w=>Math.abs(w-face.width)<=1),key+JSON.stringify(face))
            assert.ok(face.rows.every(Boolean),key+' missing hit area on right edge')
            assert.ok(face.left>=0 && face.right<=width+1 && face.top>=0 && face.bottom<=height+1 &&
              face.overflow<=1,key+JSON.stringify(face))
            if (width===844 || (width<600 && label==='Reader theme')) {
              await page.keyboard.press('ArrowDown')
              assert.ok(await menu.evaluate(el=>{
                const items = [...el.querySelectorAll('button')]
                const selected = items.findIndex(item=>item.getAttribute('aria-pressed')==='true')
                return document.activeElement===items[(selected+1)%items.length]
              }),key+' ArrowDown did not focus the next row')
              await page.keyboard.press('Escape')
            } else {
              // Printed themes translate ordinary controls when held. The
              // dismissal surface must keep its corner under the pointer.
              await page.mouse.click(2,2)
            }
            await menu.waitFor({state:'hidden'})
            assert.ok(await button(label).evaluate(el=>el===document.activeElement),key+' did not return focus')
            assert.deepEqual(await position(),before,key+' scroll changed on close')
            if (drawerTop!==null) {
              assert.equal((await drawer.boundingBox()).y,drawerTop,key+' drawer shifted on close')
              assert.deepEqual(await layout(),triggerLayout,key+' trigger shifted on close')
            }
            count++
          }
          if (width<600) await button('Close navigation').click()
        }
      }
      await Promise.all([page.close(),source.close()])
    }
    console.log(engine.name(),colorScheme,count,'picker menus retained full rows and document scroll')
  } finally { await browser.close() }
}
run().catch(error=>{console.error(error);process.exitCode=1})
