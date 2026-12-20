const {labels, choose} = require('./picker.cjs')
const {chromium} = require('playwright')
const {root,server} = require('./site.cjs')
const fs = require('node:fs')
const path = require('node:path')
const assert = require('node:assert/strict')

async function run() {
  const browser = await chromium.launch({executablePath:process.env.CHROME_EXECUTABLE})
  try {
    const page = await browser.newPage({reducedMotion:'reduce',viewport:{width:375,height:830}})
    const failures=[]
    const results={}
    const audit=[]
    page.on('pageerror',e=>failures.push(e.message))
    await page.goto('http://127.0.0.1:'+server.address().port,{waitUntil:'networkidle'})
    await page.addScriptTag({path:require.resolve('axe-core/axe.min.js')})
    const button = name=>page.getByRole('button',{name,exact:true})
    const selector=page.getByRole('combobox',{name:'Theme',exact:true})
    const themes=await labels(selector)
    assert.ok(themes.length>0)
    assert.equal(new Set(themes).size,themes.length)
    async function checkKeyboardFocus(theme, variant = '') {
      const mode = variant ? theme+' / '+variant : theme
      const expectedStyle = {Ascii:'dashed', Win95:'dotted'}[theme] || 'solid'
      const reset=button('Reset sessions')
      await button('Add session').focus()
      await page.keyboard.press('Tab')
      const ring=await reset.evaluate((el,expectedStyle)=>{
        const {Color,getContrast}=window.axe.commons.color
        function color(value) {
          const result=new Color()
          result.parseString(value)
          return result
        }
        // The outline sits outside the button, on the first painted ancestor.
        let surface
        for(let parent=el.parentElement;parent;parent=parent.parentElement){
          const background=color(getComputedStyle(parent).backgroundColor)
          if(background.alpha===1) {surface=background;break}
        }
        const style=getComputedStyle(el)
        return {
          visible:el.matches(':focus-visible') && style.outlineStyle===expectedStyle,
          width:parseFloat(style.outlineWidth),
          ratio:getContrast(surface,color(style.outlineColor)),
        }
      },expectedStyle)
      assert.ok(ring.visible && ring.width>=2 && ring.ratio>=3,
        mode+' keyboard focus '+JSON.stringify(ring))
      await page.keyboard.press('Shift+Tab')
      assert.ok(await button('Add session').evaluate(el=>el.matches(':focus-visible')),mode)
    }
    async function checkPresence(mode) {
      const markers=await page.locator('[data-avatar] [data-avatar-badge]').evaluateAll(nodes=>{
        const {Color,getContrast}=window.axe.commons.color
        return nodes.map(node=>{
          const style=getComputedStyle(node)
          const fill=new Color(), ring=new Color()
          fill.parseString(style.backgroundColor)
          ring.parseString(style.borderTopColor)
          return {
            label:node.closest('[data-avatar]').getAttribute('aria-label'),
            opacity:style.opacity,
            ring:parseFloat(style.borderTopWidth),
            ratio:getContrast(fill,ring),
          }
        })
      })
      for(const status of ['Online','Away','Offline']){
        const marker=markers.find(m=>m.label?.endsWith(', '+status))
        assert.ok(marker && marker.opacity==='1' && marker.ring>0 && marker.ratio>=3,
          mode+' '+status+' marker '+JSON.stringify(markers))
      }
    }
    async function check(screen,theme) {
      const issues=await page.evaluate(async()=>{
        const report=await window.axe.run(document,{runOnly:{type:'tag',values:['wcag2a','wcag2aa','wcag21a','wcag21aa','wcag22aa']}})
        return report.violations.map(({id,nodes})=>[id,nodes.map(n=>[n.target,n.failureSummary])])
      })
      audit.push({screen,theme,violations:issues.length})
      for (const issue of issues) failures.push([screen,theme,...issue])
    }
    for(const [screen,heading] of [['Dashboard','Project'],['Gallery','Controls'],['Ascii','Ascii playground']]){
      await button(screen).click()
      await page.getByRole('heading',{name:heading,exact:true}).waitFor()
      if(screen==='Gallery') {
        await page.getByRole('textbox',{name:'Review notes'}).fill('Keep this draft')
        await page.getByRole('radio',{name:'Immediately'}).check()
      }
      const darkSurfaces=new Set()
      for(const theme of themes){
        await choose(selector, {label:theme})
        await page.evaluate(()=>window.scrollTo(0,0))
        assert.equal(await selector.getAttribute('value'),theme)
        await check(screen,theme)
        if(screen==='Dashboard') await checkKeyboardFocus(theme)
        if(screen==='Gallery') await checkPresence(theme)
        for(const width of [320,375,600,768,1024,1440,1920]){
          await page.setViewportSize({width,height:860})
          if(screen==='Gallery') {
            const notes=page.getByRole('textbox',{name:'Review notes'})
            assert.equal(await notes.inputValue(),'Keep this draft')
            assert.equal(await notes.getAttribute('id'),'review-notes')
            const bounds=await notes.evaluate(el=>[el.offsetWidth,el.offsetHeight,el.parentElement.clientWidth])
            assert.ok(Math.abs(bounds[0]-Math.min(640,bounds[2]))<=1,theme+' notes width at '+width)
            assert.ok(bounds[1]>=112&&bounds[1]<=320,theme+' notes height at '+width)
            assert.ok(await page.getByRole('radio',{name:'Immediately'}).isChecked())
          }
          const metrics=await page.evaluate(async()=>{
            await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
            const overflow=[...document.querySelectorAll('body,main,.grid,section,fieldset,legend,button')].filter(e=>e.scrollWidth>e.clientWidth+1).map(e=>[e.tagName,e.scrollWidth,e.clientWidth])
            const grid=document.querySelector('.grid')
            const card=getComputedStyle(document.querySelector('section'))
            const action=getComputedStyle(document.querySelector('button'))
            return {overflow,columns:grid?getComputedStyle(grid).gridTemplateColumns.split(' ').length:0,
              card:[card.backgroundColor,card.borderRadius,card.padding,card.boxShadow,card.borderWidth,card.borderColor],action:[action.backgroundColor,action.color,action.minHeight,action.borderRadius,action.borderWidth]}
          })
          if(metrics.overflow.length) failures.push([screen,theme,width,metrics.overflow])
          if(screen==='Gallery'){
            const trail=page.getByRole('navigation',{name:'Breadcrumb',exact:true})
            const parent=trail.getByRole('link',{name:'Project dashboard',exact:true})
            const bounds=await parent.boundingBox()
            assert.ok(bounds && bounds.width>=44 && bounds.height>=44,theme+' breadcrumb target at '+width)
            assert.equal(await trail.getByRole('link').count(),1)
            assert.equal(await trail.locator('[aria-current="page"]').textContent(),'Gallery components')
            const tracks=await page.getByRole('progressbar',{name:'Maximum allocation'}).evaluate(el=>{
              for(let node=el;node;node=node.parentElement){
                const style=getComputedStyle(node)
                if(style.display==='grid'){
                  // Chromium includes collapsed 0px auto-fit tracks in the computed style.
                  const columns=style.gridTemplateColumns.split(' ').filter(track=>parseFloat(track)>0)
                  const rows=new Set([...node.children].map(child=>child.offsetTop))
                  return {columns:columns.length,rows:rows.size,width:node.clientWidth}
                }
              }
            })
            assert.ok(tracks,theme+' missing auto-fit grid')
            assert.equal(tracks.columns,tracks.width>=536?2:1,theme+' grid at '+width)
            assert.equal(tracks.rows,tracks.width>=536?1:2,theme+' allocation rows at '+width)
            const [a,b]=await page.locator('button[data-avatar]').evaluateAll(nodes=>nodes.map(node=>node.getBoundingClientRect().toJSON()))
            assert.ok([a,b].every(r=>r.width>=48&&r.height>=48),theme+' avatar target at '+width)
            assert.ok(a.right<=b.left||a.bottom<=b.top,theme+' avatar overlap at '+width)
          }
          const key=screen+' / '+theme
          results[key]??={card:metrics.card,action:metrics.action,columns:[]}
          results[key].columns.push(metrics.columns)
        }
        await page.setViewportSize({width:375,height:830})
        await button('High contrast').click()
        await check(screen,theme+' / high contrast')
        if(screen==='Dashboard') await checkKeyboardFocus(theme,'high contrast')
        if(screen==='Gallery') await checkPresence(theme+' / high contrast')
        await button('Normal contrast').click()
        await button('Dark mode').click()
        await check(screen,theme+' / dark mode')
        if(screen==='Dashboard') await checkKeyboardFocus(theme,'dark mode')
        if(screen==='Gallery') await checkPresence(theme+' / dark mode')
        assert.equal(await page.evaluate(()=>getComputedStyle(document.body).margin),'0px')
        const darkSurface=await page.locator('.arcane-ui').first().evaluate(root=>getComputedStyle(root).getPropertyValue('--surface'))
        assert.ok(darkSurface && !darkSurfaces.has(darkSurface),screen+' / '+theme+' dark surface')
        darkSurfaces.add(darkSurface)
        await button('High contrast').click()
        await check(screen,theme+' / dark mode with high contrast')
        if(screen==='Dashboard') await checkKeyboardFocus(theme,'dark mode with high contrast')
        if(screen==='Gallery') await checkPresence(theme+' / dark mode with high contrast')
        await button('Normal contrast').click()
        assert.equal(await page.locator('.arcane-ui').first().evaluate(root=>getComputedStyle(root).getPropertyValue('--surface')),darkSurface)
        await button('Light mode').click()
        // Increase the browser's root type size independently of viewport
        // width. Preserve the regular-size reference metrics for comparison.
        await page.setViewportSize({width:320,height:720})
        const enlarged=await page.evaluate(async()=>{
          const root=document.documentElement
          const original=root.style.fontSize
          const size=()=>parseFloat(getComputedStyle(document.querySelector('button')).fontSize)
          const before=size()
          const issues=[]
          try {
            for(const percent of [160,200]){
              root.style.fontSize=percent+'%'
              await new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve)))
              const overflow=[...document.querySelectorAll('body,main,.grid,section,fieldset,legend,button,label,nav[aria-label="Breadcrumb"] li,nav[aria-label="Breadcrumb"] a,[role=tablist]')]
                .filter(e=>e.scrollWidth>e.clientWidth+1)
                .map(e=>[e.tagName,e.getAttribute('role'),e.textContent.slice(0,35),e.scrollWidth,e.clientWidth])
              const after=size()
              if(overflow.length || after<before*percent/100-.1) issues.push({percent,before,after,overflow})
            }
            return issues
          } finally { root.style.fontSize=original }
        })
        if(enlarged.length) failures.push([screen,theme,'enlarged',enlarged])
        await page.setViewportSize({width:375,height:830})
      }
      await choose(selector, {label:'ShadCN'})
      console.log('Checked',screen)
    }
    await button('Dashboard').click()
    await button('Add task').click()
    await page.getByRole('dialog').waitFor()
    await check('Dashboard','dialog')
    await page.keyboard.press('Escape')
    await page.getByRole('dialog').waitFor({state:'hidden'})
    await button('Reset sessions').click()
    await page.getByRole('alertdialog',{name:'Reset sessions?'}).waitFor()
    await check('Dashboard','destructive confirmation')
    await button('Cancel').click()
    await page.getByRole('alertdialog').waitFor({state:'hidden'})
    await button('Gallery').click()
    await page.getByRole('searchbox',{name:'Find a record'}).fill('missing')
    await button('Show all records').waitFor()
    await check('Gallery','empty search')
    await button('Check title').click()
    await page.getByText('Enter a review name',{exact:true}).waitFor()
    await check('Gallery','invalid field')
    await button('Use project name').click()
    await page.getByText('Title accepted',{exact:true}).waitFor()
    await check('Gallery','valid field')
    await page.getByRole('checkbox',{name:'Lock title'}).check()
    assert.ok(await button('Check title').isDisabled())
    await check('Gallery','disabled fieldset')
    await page.setViewportSize({width:320,height:640})
    await page.evaluate(()=>document.documentElement.style.fontSize='160%')
    await button('Preview reminder').click()
    await page.getByText('Enter a reminder title',{exact:true}).waitFor()
    await check('Gallery','invalid reminder')
    await button('Reminder time, 09:30 AM').click()
    await page.getByRole('dialog',{name:'Reminder time'}).waitFor()
    await check('Gallery','reminder time')
    await button('Cancel').click()
    await page.getByRole('alertdialog').waitFor({state:'hidden'})
    await button('Edit text').click()
    await page.getByRole('textbox',{name:'Edit text',exact:true}).waitFor()
    await check('Gallery','workspace editor')
    await button('Cancel editing').click()
    await button('Workspace names').click()
    const workspaceMenu=page.getByRole('menu',{name:'Workspace names'})
    await workspaceMenu.waitFor()
    await check('Gallery','workspace names')
    await page.keyboard.press('Escape')
    await workspaceMenu.waitFor({state:'hidden'})
    const split=page.getByRole('separator',{name:'Resize Brief'})
    await split.press('Enter')
    await page.getByRole('region',{name:'Brief',exact:true}).waitFor({state:'hidden'})
    await check('Gallery','collapsed workspace')
    await split.press('Enter')
    await page.getByRole('region',{name:'Brief',exact:true}).waitFor()
    await button('Review templates').click()
    await button('Template help').click()
    const tip = page.getByRole('dialog',{name:'Template help'})
    await tip.waitFor()
    await check('Gallery','template help')
    assert.ok(await tip.evaluate(element=>{
      const rect=element.getBoundingClientRect()
      return rect.left>=0 && rect.right<=innerWidth && rect.top>=0 && rect.bottom<=innerHeight
    }))
    await page.keyboard.press('Escape')
    await tip.waitFor({state:'hidden'})
    await button('Next slide').click()
    await page.getByText('Handover: assign each follow-up to one person.').waitFor()
    await button('Move Agenda later').click()
    await button('Move Handover later').waitFor()
    assert.ok(await button('Move Handover later').isEnabled())
    await check('Gallery','template order')
    await button('Review templates').click()
    await button('Review cycle').click()
    await check('Gallery','review cycle')
    await button('Review cycle').click()
    await button('Review roles').click()
    await page.locator('[data-flexi-card] button').first().click()
    await check('Gallery','review roles')
    await button('Review roles').click()
    await button('Planning board').click()
    await button('Move Outline').click()
    await button('Move Outline down').click()
    await check('Gallery','planning board')
    assert.ok(await page.locator('[data-gallery-board]').evaluate(el=>
      el.scrollWidth<=el.clientWidth+1 && document.body.scrollWidth<=innerWidth+1))
    await button('Reset positions').click()
    await button('Planning board').click()
    await button('Review highlights').click()
    const track=page.locator('[data-carousel-track]')
    await track.waitFor()
    await button('Previous slide').click()
    await check('Gallery','looping checklist')
    assert.equal(await track.locator(':scope > :not([inert])').count(),1)
    assert.ok(await track.evaluate(el=>el.getBoundingClientRect().right<=innerWidth+1))
    await button('Review highlights').click()
    await button('Review cover').click()
    const cover=page.getByRole('img',{name:'Sunset over a mountain lake'})
    await cover.scrollIntoViewIfNeeded()
    await cover.evaluate(img=>img.decode())
    await check('Gallery','responsive cover')
    assert.ok(await cover.evaluate(img=>img.getBoundingClientRect().right<=innerWidth+1))
    await button('Review cover').click()
    await button('Review history').click()
    const rail=page.getByRole('region',{name:'Past reviews'})
    await rail.waitFor()
    await check('Gallery','review history')
    assert.ok(await rail.evaluate(node=>node.scrollWidth<=node.clientWidth+1 && node.scrollHeight>node.clientHeight && document.body.scrollWidth<=innerWidth+1))
    await button('Review history').click()
    const details=page.getByRole('button',{name:'Allocation breakdown'})
    await details.click()
    const region=page.getByRole('region',{name:'Allocated hours scroll area'})
    await region.waitFor()
    await check('Gallery','allocation table')
    assert.ok(await region.evaluate(node=>node.scrollWidth>node.clientWidth && document.body.scrollWidth<=innerWidth+1))
    await region.focus()
    await region.press('ArrowRight')
    await page.waitForFunction(()=>document.querySelector('[aria-label="Allocated hours scroll area"]').scrollLeft>0)
    await button('Rate 5 out of 5').click()
    await page.getByText('Your rating is 5 out of 5',{exact:true}).waitFor()
    await check('Gallery','rated allocation')
    const stars=page.getByRole('button',{name:/^Rate [1-5] out of 5$/})
    assert.equal(await stars.count(),5)
    assert.ok(await stars.evaluateAll(nodes=>nodes.every(node=>{
      const r=node.getBoundingClientRect()
      return r.left>=0 && r.right<=innerWidth+1 && r.height>=44 && r.width>=44
    })))
    await button('Edit allocation note').click()
    await page.getByRole('textbox',{name:'Allocation note'}).fill('x'.repeat(121))
    await page.getByText('Use at most 120 characters').waitFor()
    await check('Gallery','invalid allocation note')
    await button('Cancel').click()
    await page.getByRole('alertdialog').waitFor({state:'hidden'})
    await button('Clear feedback').click()
    await page.getByRole('textbox',{name:'Type CLEAR to continue.'}).fill('CLEAR')
    await check('Gallery','confirm feedback removal')
    await page.keyboard.press('Escape')
    await page.getByRole('dialog').waitFor({state:'hidden'})
    await page.getByText('Your rating is 5 out of 5',{exact:true}).waitFor()
    await details.click()
    const loading=button('Preview loading state')
    await loading.click()
    const shapes=page.locator('[data-skeleton]')
    assert.equal(await shapes.count(),5)
    assert.ok(await shapes.evaluateAll(nodes=>nodes.every(n=>getComputedStyle(n).animationName==='none'&&n.getBoundingClientRect().right<=320)))
    await check('Gallery','queue loading')
    await loading.click()
    const team=page.getByRole('region',{name:'Avatar group'})
    assert.ok(await team.evaluate(n=>n.scrollHeight===n.clientHeight&&n.scrollWidth===n.clientWidth))
    // Keep this constraint through any host rerender following the viewport change.
    const constraint=await page.addStyleTag({content:'[aria-label="Avatar group"]{width:60px!important}'})
    await team.scrollIntoViewIfNeeded()
    await team.focus()
    await team.evaluate(()=>new Promise(resolve=>requestAnimationFrame(()=>requestAnimationFrame(resolve))))
    assert.ok(await team.evaluate(n=>document.activeElement===n&&n.clientWidth===60&&n.scrollWidth>60))
    await team.press('ArrowRight')
    await page.waitForFunction(()=>document.querySelector('[aria-label="Avatar group"]').scrollLeft>0)
    await constraint.evaluate(n=>n.remove())
    const contextTrigger=button('Review #1')
    await contextTrigger.click({button:'right'})
    const contextMenu=page.getByRole('menu',{name:'Review #1'})
    await contextMenu.waitFor()
    await check('Gallery','review context menu')
    const contextBounds=await contextMenu.boundingBox()
    assert.ok(contextBounds.x>=0&&contextBounds.x+contextBounds.width<=320&&contextBounds.y>=0&&contextBounds.y+contextBounds.height<=640)
    await page.keyboard.press('Escape')
    await contextMenu.waitFor({state:'hidden'})
    await button('Open menu').click()
    const popup=page.getByRole('menu')
    for(const [state,name] of [['root menu','Open menu'],['nested menu','Review cadence']]){
      await page.getByRole('menu',{name,exact:true}).waitFor()
      await check('Gallery',state)
      const box=await popup.boundingBox()
      assert.ok(box.x>=0 && box.x+box.width<=320 && box.y>=0 && box.y+box.height<=640)
      assert.ok(await popup.evaluate(el=>el.scrollWidth<=el.clientWidth+1))
      if(state==='root menu')await page.getByRole('menuitem',{name:'Review cadence'}).click()
    }
    await page.keyboard.press('Escape')
    await page.keyboard.press('Escape')
    await button('Open menu').click()
    await page.getByRole('menuitem',{name:'Show drawer',exact:true}).click()
    const workspace=page.getByRole('navigation',{name:'Workspace'})
    await workspace.waitFor()
    for(const state of ['expanded','collapsed']) {
      if(state==='collapsed')await button('Collapse sidebar').click()
      await check('Gallery',state+' sidebar')
      assert.ok(await workspace.evaluate(el=>el.scrollWidth<=el.clientWidth+1))
    }
    await page.keyboard.press('Escape')
    await workspace.waitFor({state:'hidden'})
    await button('Find a command').click()
    const query=page.getByRole('searchbox',{name:'Search commands'})
    await query.waitFor()
    await check('Gallery','command palette')
    await query.fill('unmatched')
    await page.getByText('No results found.',{exact:true}).waitFor()
    await check('Gallery','empty command palette')
    await page.keyboard.press('Escape')
    await query.waitFor({state:'hidden'})
    await button('Jump to page').press('Enter')
    const pages=page.getByRole('navigation',{name:'Jump to page'})
    await pages.waitFor()
    await check('Gallery','page navigation')
    assert.ok(await pages.evaluate(el=>el.scrollWidth<=el.clientWidth+1))
    await page.keyboard.press('Escape')
    await pages.waitFor({state:'hidden'})
    await button('destructive').click()
    const toast=page.locator('[data-toast]')
    await toast.getByRole('alert').waitFor()
    await button('Dismiss Button preview').focus()
    await check('Gallery','notification')
    const rect=await toast.boundingBox()
    assert.ok(rect.x>=0 && rect.y>=0 && rect.x+rect.width<=320 && rect.y+rect.height<=640)
    assert.ok(await toast.evaluate(el=>el.firstElementChild.scrollWidth<=el.firstElementChild.clientWidth+1))
    await page.keyboard.press('Escape')
    await toast.waitFor({state:'hidden'})
    for (const variant of ['success','warning','destructive']) {
      await button(variant).focus()
      await page.keyboard.press('Enter')
      await toast.filter({hasText:'Selected '+variant}).waitFor()
    }
    const stack=page.locator('[data-toast-stack]')
    await toast.first().getByRole('button').focus()
    await check('Gallery','stacked notifications')
    assert.equal(await toast.count(),3)
    const bounds=await stack.boundingBox()
    assert.ok(bounds.x>=0 && bounds.y>=0 && bounds.x+bounds.width<=320 && bounds.y+bounds.height<=640)
    assert.ok(await stack.evaluate(el=>el.scrollWidth<=el.clientWidth+1))
    for (const variant of ['destructive','warning','success']) {
      const entry=toast.filter({hasText:'Selected '+variant})
      await entry.getByRole('button').focus()
      await page.keyboard.press('Escape')
      await entry.waitFor({state:'hidden'})
    }
    await stack.waitFor({state:'hidden'})
    await button('Dashboard').click()
    const picker=page.getByRole('button',{name:'Choose image'})
    const waiting=page.getByRole('status',{name:'Choosing image'})
    for(const theme of themes){
      await choose(selector, {label:theme})
      const promise=page.waitForEvent('filechooser')
      await picker.click()
      const dialog=await promise
      await waiting.waitFor()
      assert.ok(await picker.isDisabled())
      const bounds=await waiting.boundingBox()
      assert.equal(bounds.height,24)
      assert.equal(bounds.width,24)
      assert.equal(await waiting.getAttribute('aria-valuenow'),null)
      await check('Dashboard',theme+' / pending image')
      await dialog.setFiles([])
      await waiting.waitFor({state:'hidden'})
      assert.ok(await picker.isEnabled())
    }
    await page.evaluate(()=>document.documentElement.style.fontSize='')
    const output=path.join(root,'../accessibility.json')
    fs.writeFileSync(output,JSON.stringify({failures,results,audit},null,2))
    if(failures.length) {
      console.error(JSON.stringify(failures.slice(0,3)))
      throw new Error(failures.length+' failed checks. See '+output)
    }
    const baseline=path.join(__dirname,'appearance.json')
    if(process.argv.includes('--update'))fs.writeFileSync(baseline,JSON.stringify(results,null,2)+'\n')
    assert.deepEqual(results,JSON.parse(fs.readFileSync(baseline,'utf8')))
    console.log('Passed',audit.length,'browser accessibility audits plus layout and appearance checks')
  }finally{await browser.close()}
}
server.listen(0,'127.0.0.1',()=>run().catch(e=>{console.error(e);process.exitCode=1}).finally(()=>server.close()))
