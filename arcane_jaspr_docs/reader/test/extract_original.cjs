// Serve the two original static sites at /arcane_jaspr and /arcane_lexicon.
// From reader/test run npm install and node extract_original.cjs http://127.0.0.1:19857
// No network fonts or live websites are needed. Local font assets remain enabled.
const { chromium } = require('playwright')
const assert = require('node:assert/strict')
const fs = require('node:fs')
const path = require('node:path')
const { execFileSync } = require('node:child_process')
const origin = new URL(process.argv[2] || 'http://127.0.0.1:19857').origin
const output = path.resolve(__dirname, '../app/lib/original_styles.dart')
const roles = ('background backgroundSecondary backgroundTertiary foreground card cardForeground cardHover popover popoverForeground ' +
  'primary primaryForeground primaryContainer secondary secondaryForeground secondaryContainer ' +
  'accent accentForeground accentHover accentContainer muted mutedForeground ' +
  'destructive destructiveForeground destructiveHover destructiveContainer ' +
  'success successForeground successHover successContainer warning warningForeground warningHover ' +
  'warningContainer info infoForeground infoHover infoContainer border input ring overlay navbar codeBackground').split(' ')

async function readSite(browser, url, expected) {
  const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, colorScheme: 'light' })
  await page.route('**/*', route => route.request().url().startsWith(origin + '/') ? route.continue() : route.abort())
  const response = await page.goto(origin + url)
  assert.ok(response.ok(), 'Cannot load ' + url)
  // Disable in-flight transitions without changing the source tokens.
  await page.addStyleTag({content: '*, *::before, *::after { transition: none !important; animation: none !important; }'})
  const options = await page.evaluate(() => {
    // The navigation script contains the complete registry, even on pages
    // with no palette dropdown. Read the JSON without executing script text.
    for (const script of document.scripts) {
      const match = script.textContent.match(/function getStylesheetOptions\(\)\s*{\s*return (\[.*?\]);/s)
      if (match) return JSON.parse(match[1])
    }
    throw Error('Missing Lexicon stylesheet options')
  })
  const variants = []
  for (const {id, label: name, palettes} of options) {
    for (const {id: palette, label} of palettes) {
      const result = {id, name, palette, label}
      for (const mode of ['light', 'dark']) {
        await page.evaluate(({id, palette, mode}) => {
          const control = document.querySelector('.kb-style-slot-active [data-kb-stylesheet-select]')
          localStorage.setItem('arcane-palette-id-' + id, palette)
          control.value = id
          control.dispatchEvent(new Event('change', {bubbles: true}))
          if (!document.documentElement.classList.contains(mode)) {
            document.querySelector('.kb-style-slot-active [data-kb-theme-toggle]').click()
          }
        }, {id, palette, mode})
        // Both inline @import and lazy <link> stylesheets must be ready.
        await page.waitForFunction(({id, palette, mode}) => {
          const root = document.getElementById('arcane-root')
          return root.dataset.arcaneTheme === id && root.dataset.arcanePalette === palette &&
            root.classList.contains(mode) && ['arcane-theme-vars-', 'arcane-component-styles-'].every(prefix => {
              const node = document.getElementById(prefix + id + '-' + palette)
              return node && node.media === 'all' && node.sheet &&
                [...node.sheet.cssRules].every(rule => !(rule instanceof CSSImportRule) || rule.styleSheet)
            }) && getComputedStyle(root.querySelector('.kb-style-slot-active')).getPropertyValue('--background')
        }, {id,palette,mode}, {timeout: 7000}).catch(error => {
          throw Error('Stylesheet unavailable ' + [url, id, palette, mode, error].join(' '))
        })
        result[mode] = await page.evaluate(measure, roles)
      }
      variants.push(result)
    }
    console.log(url, id, palettes.length)
  }
  await page.close()
  assert.equal(variants.length, expected)
  return variants
}

// Everything below this line in measure() runs in the reference document.
async function measure(roles) {
  const root = document.querySelector('.kb-style-slot-active')
  const find = selector => {
    const element = root.querySelector(selector)
    if (!element) throw Error('Missing ' + selector)
    return element
  }
  const probe = document.createElement('div')
  probe.style.cssText = 'visibility:hidden;position:absolute;pointer-events:none;'
  root.append(probe)
  // The introduction does not contain every Markdown element. Probe missing
  // elements in their actual parent with the same selectors as the renderer.
  const samples = document.createElement('div')
  samples.innerHTML = '<div class="kb-heading kb-heading-h3"><h3>Heading</h3></div>' +
    '<p><a href="/docs/">Link</a><code>Code</code></p>'
  find('.prose .content').append(samples)
  const code = find('.prose pre code')
  const spans = ['keyword', 'string', 'number', 'comment'].map(kind => {
    const node = document.createElement('span')
    node.className = 'hljs-' + kind
    code.append(node)
    return node
  })
  await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)))
  await document.fonts.ready
  const ctx = document.createElement('canvas').getContext('2d', {willReadFrequently: true})
  function argb(value) {
    if (!CSS.supports('color', value)) throw Error('Invalid color ' + value)
    // Preserve unpremultiplied channels for translucent RGB declarations.
    let rgba
    if (/^rgba?\(/.test(value)) {
      const [r,g,b,a=1] = value.match(/[\d.]+/g).map(Number)
      rgba = [r,g,b,Math.round(a * 255)]
    } else {
      // Let Chromium convert CSS Color 4 values, including OKLCH, to sRGB.
      ctx.clearRect(0,0,1,1)
      ctx.fillStyle = value
      ctx.fillRect(0,0,1,1)
      rgba = ctx.getImageData(0,0,1,1).data
    }
    return '0x' + [rgba[3],rgba[0],rgba[1],rgba[2]].map(v => v.toString(16).padStart(2,'0')).join('')
  }
  function px(value) {
    if (!value.endsWith('px')) throw Error('Expected CSS pixels, got ' + value)
    return parseFloat(value)
  }
  const current = getComputedStyle(root)
  function token(name) {
    const value = current.getPropertyValue('--' + name).trim()
    if (!value) throw Error('Missing --' + name + ' on ' + root.className)
    return value
  }
  function dimension(name) {
    probe.style.width = token(name)
    return px(getComputedStyle(probe).width)
  }
  function background(element) {
    for (let node = element; node; node = node.parentElement) {
      const fill = argb(getComputedStyle(node).backgroundColor)
      if (!fill.startsWith('0x00')) return fill
    }
    return argb(token('background'))
  }
  const colors = {}
  for (const role of roles) {
    const name = role.replace(/[A-Z]/g, ch => '-' + ch.toLowerCase())
    probe.style.color = token(name.startsWith('background-') ? 'arcane-' + name : name)
    colors[role] = argb(getComputedStyle(probe).color)
  }
  const css = selector => getComputedStyle(find(selector))
  const face = style => style.fontFamily.split(',')[0].replace(/["']/g,'').trim()
  const spacing = style => style.letterSpacing === 'normal' ? 0 : px(style.letterSpacing)
  const top = css('.kb-topbar'), nav = css('.sidebar-link:not(.active)'), active = css('.sidebar-link.active')
  // Lexicon's installation article has no active top-level link.
  const docs = find('.kb-topbar-link')
  const currentLink = root.querySelector('.kb-topbar-link.active')
  const activeLink = currentLink ?? docs.cloneNode(true)
  if (!currentLink) {
    activeLink.classList.add('active')
    docs.after(activeLink)
  }
  const topLink = getComputedStyle(activeLink)
  const topbarActive = argb(topLink.backgroundColor), topbarActiveInk = argb(topLink.color)
  if (!currentLink) activeLink.remove()
  const search = css('.kb-search-input'), panel = css('.kb-article-panel'), content = css('.kb-content-area')
  const h1 = css('.prose h1, .kb-page-title'), h2 = css('.prose h2'), h3 = css('.prose h3')
  const body = css('.prose p'), inline = css('.prose p code'), mono = getComputedStyle(code)
  const pre = css('.prose pre'), wrapper = root.querySelector('.code-block-wrapper')
  const frame = wrapper && px(getComputedStyle(wrapper).borderTopWidth) ? getComputedStyle(wrapper) : pre
  // The Jaspr prose measure uses ch, which changes with the active face.
  const proseWidth = css('.prose').maxWidth
  const chrome = {
    proseWidth: proseWidth.endsWith('px') ? px(proseWidth) : 0,
    // Browser scrollbars and overscroll use the document palette. Shadcn
    // overrides its own border and background again inside #arcane-root.
    canvas: background(document.documentElement),
    canvasBorder: argb(getComputedStyle(document.documentElement).getPropertyValue('--border').trim()),
    topbar: background(find('.kb-topbar')), topbarInk: argb(top.color),
    topbarActive, topbarActiveInk,
    controlBorder: argb(search.borderTopColor),
    sidebar: background(find('.kb-sidebar-panel')), background: background(find('.kb-main-area')),
    articleBackground: background(find('.kb-article-panel')), border: colors.border,
    navInk: argb(nav.color), active: argb(active.backgroundColor), activeInk: argb(active.color),
    searchBackground: argb(search.backgroundColor), searchInk: argb(search.color),
    heading: argb(h1.color), body: argb(body.color), link: argb(css('.prose a:not(.kb-heading-anchor)').color),
    codeBackground: background(code), codeInk: argb(mono.color), codeBorder: argb(frame.borderTopColor),
    inlineInk: argb(inline.color), inlineBackground: argb(inline.backgroundColor), h2Border: argb(h2.borderBottomColor),
    ...Object.fromEntries(spans.map(span => [span.className.slice(5),argb(getComputedStyle(span).color)])),
    topbarHeight: px(top.height), sidebarWidth: px(css('.kb-sidebar').width),
    articleWidth: px(panel.width), tocWidth: px(css('.kb-toc-panel').width),
    articlePadding: px(panel.paddingLeft), articlePaddingTop: px(panel.paddingTop),
    contentPadding: px(content.paddingLeft), contentPaddingTop: px(content.paddingTop),
    navHeight: px(active.height), navSize: px(nav.fontSize), navRadius: px(active.borderTopLeftRadius),
    navWeight: Number(nav.fontWeight), activeWeight: Number(active.fontWeight),
    searchHeight: px(search.height), searchWidth: px(search.width),
    radius: dimension('radius'), radiusXs: dimension('radius-xs'), radiusSm: dimension('radius-sm'), radiusMd: dimension('radius-md'),
    bodySize: px(body.fontSize), bodyLineHeight: px(body.lineHeight), bodyWeight: Number(body.fontWeight),
    bodyFont: face(body), headingFont: face(h1), h2Font: face(h2), h3Font: face(h3), codeFont: face(mono),
    titleSize: px(h1.fontSize), titleLineHeight: px(h1.lineHeight), titleWeight: Number(h1.fontWeight),
    titleSpacing: spacing(h1), titleUppercase: h1.textTransform === 'uppercase',
    h2Size: px(h2.fontSize), h2LineHeight: px(h2.lineHeight), h2Weight: Number(h2.fontWeight),
    h2Spacing: spacing(h2), h2BorderWidth: px(h2.borderBottomWidth),
    h3Size: px(h3.fontSize), h3LineHeight: px(h3.lineHeight), h3Weight: Number(h3.fontWeight), h3Spacing: spacing(h3),
    codeSize: px(mono.fontSize), codeLineHeight: px(mono.lineHeight), codeRadius: px(frame.borderTopLeftRadius),
    codeBorderWidth: px(frame.borderTopWidth), codePadding: px(pre.paddingLeft), codePaddingTop: px(pre.paddingTop),
    heightSm: dimension('control-height-sm'), heightMd: dimension('control-height-md'), heightLg: dimension('control-height-lg'),
    paddingX: dimension('control-padding-x'), controlSize: dimension('control-font-size'), labelGap: dimension('control-label-gap'),
    transition: token('transition'), fast: token('transition-fast'), slow: token('transition-slow'), slower: token('transition-slower'),
  }
  probe.remove()
  samples.remove()
  for (const span of spans) span.remove()
  return {colors, chrome}
}

function emit(jaspr, lexicon) {
  const example = jaspr[0].light.chrome
  function type(key) {
    const value = example[key]
    if (key.endsWith('Weight') || /^0x/.test(value)) return 'int'
    if (typeof value === 'boolean') return 'bool'
    if (typeof value === 'number') return 'double'
    return 'String'
  }
  function literal(value) {
    return /^0x[0-9a-f]{8}$/.test(value) ? value : JSON.stringify(value)
  }
  const keys = Object.keys(example)
  const paletteConstants = new Map()
  const layouts = new Map()
  const colorKeys = keys.filter(k => /^0x/.test(example[k]))
  const layoutKeys = keys.filter(k => !colorKeys.includes(k))
  function intern(table, kind, expression) {
    if (!table.has(expression)) table.set(expression, '_' + kind + table.size)
    return table.get(expression)
  }
  function chrome({colors, chrome}, dark, id, site) {
    const palette = intern(paletteConstants, 'palette',
      'ThemePalette(isDark:' + dark + ',' + roles.map(k => k + ': ' + colors[k]).join(',') + ',)')
    // These are the actual fallback faces when the first CSS family is
    // absent. The original declarations are retained in the source site.
    const metrics = {...chrome}
    if (metrics.codeFont === 'Fixedsys') metrics.codeFont = 'Courier New'
    if (site === 'Lexicon' && ['minimalism','shadcn','neon'].includes(id)) {
      // The light Neon and Shadcn pages specify a single, unavailable
      // family. Chromium falls back to its default serif in this case.
      const serif = !dark && id !== 'minimalism'
      for (const key of ['bodyFont','headingFont','h2Font','h3Font']) metrics[key] = serif ? 'serif' : 'sans-serif'
      metrics.codeFont = serif ? 'serif' : 'Courier'
    }
    const layout = intern(layouts, 'layout', '_Layout(' +
      layoutKeys.map(k => k + ': ' + literal(metrics[k])).join(',') + ',)')
    return 'OriginalChrome._(' + [JSON.stringify(id), palette, layout,
      ...colorKeys.map(k => k + ': ' + literal(chrome[k]))].join(',') + ',)'
  }
  const styleList = (styles, site) => styles.map(({id,name,palette,label,light,dark}) =>
    'OriginalStyle._(' + [site,id,palette,name,label].map(literal).join(',') + ',' +
    chrome(light,false,id,site) + ',' + chrome(dark,true,id,site) + ',),').join('\n')
  const first = styleList(jaspr,'Jaspr'), second = styleList(lexicon,'Lexicon')
  function definitions(table) {
    return [...table.entries()].map(([value, key])=>'const '+ key + ' = ' + value + ';').join('\n')
  }
  const fields = list => list.map(k=>'final ' + type(k) + ' ' + k + ';').join('\n')
  const args = list => list.map(k=>'required this.' + k + ',').join('\n')
  const getters = layoutKeys.map(k=>type(k)+' get '+k+' => _layout.'+k+';').join('\n')
  const source = `// GENERATED CODE - DO NOT MODIFY BY HAND
// Run test/extract_original.cjs against the original static sites.
// Chromium computed styles at 1440×1000. Dimensions and line heights in
// CSS pixels. Colors are sRGB ARGB. The host applies responsive layout.

import 'package:arcane_ui/arcane_ui.dart';

class OriginalStyle {
  final String site, id, palette, name, label;
  final OriginalChrome light, dark;

  OriginalStyle._(this.site, this.id, this.palette, this.name, this.label, this.light, this.dark);

  late final ArcaneTheme theme = _build(light);
  late final ArcaneTheme _night = _build(dark);

  /// Preserve the original dark font override for Windows 95.
  ArcaneTheme themeFor(bool isDark) => isDark ? _night : theme;

  ArcaneTheme _build(OriginalChrome c) {
    final base = switch (id) {
      'ascii' => ArcaneTheme.ascii,
      'minimalism' => ArcaneTheme.minimalism,
      'win95' => ArcaneTheme.win95,
      'shadcn' => ArcaneTheme.shadcn,
      'neon' => ArcaneTheme.neon,
      'neucomic' => ArcaneTheme.neuComic,
      'neubrutalism' => ArcaneTheme.neubrutalism,
      _ => throw StateError('Unknown stylesheet $id'),
    };
    // Arcane exposes a fixed easing enum. Keep the original curve on
    // OriginalChrome as well for hosts that support custom cubic curves.
    MotionTiming timing(String value) {
      if (value == '0s') return MotionTiming.none;
      final ms = int.parse(value.split('ms').first);
      return MotionTiming(Duration(milliseconds: ms),
        value.contains('cubic-bezier') ? Easing.easeOut : Easing.ease);
    }
    final motion = MotionConfig(fast: timing(c.fast),base:timing(c.transition),
        slow:timing(c.slow),slower:timing(c.slower));
    return ArcaneTheme(
      '$site/$id/$palette',
      columns: base.columns, surfaceStyle: base.surfaceStyle,
      galleryCaptionPlacement: base.galleryCaptionPlacement, icons:base.icons,
      colors: Palette.fromThemePalette(light.tokens),
      darkColors: Palette.fromThemePalette(dark.tokens),
      fonts: FontConfig(sans:c.bodyFont, heading:c.headingFont, mono:c.codeFont),
      radius: c.radius,
      radii: RadiusConfig(xs:c.radiusXs,sm:c.radiusSm,md:c.radiusMd),
      // Components use the root rem. Article paragraphs use the measured body size.
      bodySize:16, headingSize:c.titleSize,
      controls: ControlConfig(
        buttonStyle: ButtonStyleId.values.byName(id),
        heightSm:c.heightSm,heightMd:c.heightMd,heightLg:c.heightLg,
        paddingX:c.paddingX,fontSize:c.controlSize,labelGap:c.labelGap),
      motion:motion, duration:motion.base.duration, easing:motion.base.easing,
      elevation:base.elevation,
    );
  }
}

class OriginalChrome {
  final String id;
  final ThemePalette tokens;
  final _Layout _layout;
  ${fields(colorKeys)}
  const OriginalChrome._(this.id, this.tokens, this._layout, {${args(colorKeys)}});
  ${getters}
}

class _Layout {
  ${fields(layoutKeys)}
  const _Layout({${args(layoutKeys)}});
}

final _byTheme = {for (final style in [...originalStyles, ...lexiconStyles])
    style.theme.name: style};

OriginalChrome originalChrome(ArcaneTheme theme) {
  final style = _byTheme[theme.name] ?? originalStyles.first;
  return theme.colors.roles?.isDark == true ? style.dark : style.light;
}

final List<OriginalStyle> originalStyles = [
${first}
];

final List<OriginalStyle> lexiconStyles = [
${second}
];

${definitions(layouts)}
${definitions(paletteConstants)}
`
  fs.writeFileSync(output, source)
  execFileSync('dart', ['format', output], {stdio: 'inherit'})
}

;(async()=>{
  const browser = await chromium.launch()
  try {
    const jaspr = await readSite(browser, '/arcane_jaspr/docs/', 33)
    const lexicon = await readSite(browser, '/arcane_lexicon/guide/basics/installation/', 21)
    emit(jaspr, lexicon)
  } finally {
    await browser.close()
  }
})().catch(error => { console.error(error); process.exitCode = 1 })
