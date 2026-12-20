// node lexicon_article_icons.cjs [original-root] [reader-root] [--dark] [--webkit]
const assert = require('node:assert/strict')
const {chromium,webkit} = require('playwright')
const {open,select,resize,original,reader,colorScheme} = require('./style_pages.cjs')

function icons(source) {
  const root = document.querySelector(source ? '.kb-style-slot-active .prose' : '[aria-label=Article]')
  const inline = [...root.querySelectorAll(source ? '.kb-inline-icon [aria-hidden=true]' :
    '[role=img]:is([aria-label=server],[aria-label=palette],[aria-label=lightbulb])')]
  const linked = [...root.querySelectorAll(source ? '.kb-card,.kb-tile-link,.kb-banner' :
    'a[data-arcane-control=card]')].filter(el=>/Start by adding|Internal tiles|Read the Guide/.test(el.textContent))
  const cursor = source ? root.querySelector('.kb-tree-folder-chevron [aria-hidden=true]') :
    [...root.querySelectorAll('button[aria-expanded]')]
      .find(el=>el.querySelector('[data-disclosure-summary]')?.textContent.trim()==='content')
      .querySelector('[data-disclosure-icon]')
  const ink = document.createElement('canvas').getContext('2d',{willReadFrequently:true})
  // Check the full column and its inner insets. The width of a zero varies
  // between browsers, which affects the desktop and tablet 65ch measure.
  const folder = cursor.closest('summary,button')
  const bounds = el=>{
    const {left,right,width,height} = el.getBoundingClientRect()
    return [left,right,width,height]
  }
  function measure(el,origin) {
    const b = el.getBoundingClientRect()
    ink.fillStyle = getComputedStyle(el).color
    ink.fillRect(0,0,1,1)
    return [el.textContent,b.x-origin,b.width,b.height,...ink.getImageData(0,0,1,1).data]
  }
  return [
    bounds(linked[0]),bounds(linked.at(-1)),bounds(folder),
    ...inline.map(el=>measure(el,inline[0].getBoundingClientRect().x)),
    ...linked.map(row=>measure(row.querySelector('[aria-hidden=true]'),row.getBoundingClientRect().x)),
    measure(cursor,folder.getBoundingClientRect().right)
  ]
}

async function interact(page,source) {
  const card = page.locator(source ? '.kb-style-slot-active .prose .kb-card' :
    '[aria-label=Article] a[aria-label="Installation"]').first()
  const state = () => card.evaluate(async row=>{
    await new Promise(done=>requestAnimationFrame(()=>requestAnimationFrame(done)))
    const label = [...row.querySelectorAll('*')].findLast(el=>el.textContent.trim()==='Installation')
    const {boxShadow,filter} = getComputedStyle(row)
    const opacity = Number(getComputedStyle(row).opacity) * Number(getComputedStyle(row.firstElementChild).opacity)
    const {x,y} = row.getBoundingClientRect()
    const ink = getComputedStyle(label).color
    const fill = [row,row.firstElementChild].map(el=>getComputedStyle(el).backgroundColor)
      .find(color=>color!=='rgba(0, 0, 0, 0)')
    return {x:x+scrollX,y:y+scrollY,boxShadow,opacity,filter,ink,fill}
  })
  await page.mouse.move(0,0)
  await card.evaluate(el=>el.scrollIntoView({block:'center'}))
  const rest = await state()
  await card.hover()
  const hover = await state()
  await page.mouse.down()
  try {
    const pressed = await state()
    return [hover,pressed].map(({x,y,...face})=>[x-rest.x,y-rest.y,face])
  } finally {
    // Release away from the link so the next comparison stays in the article.
    await page.mouse.move(0,0)
    await page.mouse.up()
  }
}

async function run() {
  const engine = process.argv.includes('--webkit') ? webkit : chromium
  const browser = await engine.launch()
  const failures = []
  try {
    const route = 'features/rich-markdown'
    const pages = await Promise.all([
      open(browser,new URL('/arcane_lexicon/'+route+'/',original).href),
      open(browser,reader+'#/lexicon/'+route)
    ])
    for (const theme of ['ascii','minimalism','shadcn','neon','neubrutalism']) {
      await Promise.all(pages.map(async(p,i)=>{
        await resize(p,1440,900)
        await select(p,theme,i===0)
      }))
      for (const width of [1440,768,375,320]) {
        const [before,after] = await Promise.all(pages.map(async(p,i)=>{
          await resize(p,width,900)
          return p.evaluate(icons,i===0)
        }))
        assert.equal(before.length,10)
        assert.equal(after.length,10)
        before.forEach((row,i)=>row.forEach((value,j)=>{
          const actual = after[i][j]
          if (typeof value==='number' ? Math.abs(value-actual)>1 : value!==actual)
            failures.push([theme,width,'measure',i,j,value,actual].join(' '))
        }))
        if (width!==1440) continue
        const [expected,actual] = await Promise.all(pages.map((p,i)=>interact(p,i===0)))
        for (const [i,[dx,dy,face]] of expected.entries()) {
          if (face.ink===face.fill) {
            // The original print title disappears on its own yellow fill.
            assert.notEqual(actual[i][2].ink,face.fill)
            delete face.ink
            delete actual[i][2].ink
          }
          assert.deepEqual(actual[i],[dx,dy,face],theme+' '+(i?'press':'hover'))
        }
      }
    }
    assert.deepEqual(failures,[])
    console.log(engine.name(),colorScheme,'Lexicon column bounds, icons and row interaction passed across five themes')
  } finally {
    await browser.close()
  }
}
run().catch(error=>{console.error(error);process.exitCode=1})
