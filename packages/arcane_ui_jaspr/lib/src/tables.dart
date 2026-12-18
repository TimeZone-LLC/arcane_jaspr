part of 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';

h.Component _proseTable(a.ProseTable table, _Host host, a.ArcaneTheme theme) {
  final style = theme.controls?.buttonStyle;
  final classic = style == a.ButtonStyleId.win95;
  final records = style == a.ButtonStyleId.ascii && table.fixedColumns;
  final labels = [
    if (records && table.rows.isNotEmpty)
      for (final header in table.rows.first)
        switch (header.child) {
          final a.Text text => text.displayed,
          final a.RichText rich =>
            rich.children.whereType<a.Text>().map((t) => t.displayed).join(),
          _ => '',
        },
  ];

  String border(double width) =>
      width == 0 ? 'none' : '${_px(width)} solid ${_color(table.line.value)}';

  h.Component row(int index) {
    final heading = index == 0;
    final divider = heading
        ? table.headingDivider
        : index == table.rows.length - 1 && !table.collapseBorders && !classic
        ? 0.0
        : table.rowDivider;
    return _el(
      'tr',
      children: [
        for (final (column, cell) in table.rows[index].indexed)
          _el(
            heading ? 'th' : 'td',
            attrs: {
              if (heading) 'scope': 'col',
              if (!heading && column < labels.length)
                'data-label': labels[column],
            },
            css: {
              'padding': _insets(cell.padding!),
              'text-align': 'start',
              'vertical-align': 'middle',
              'border': border(table.cellBorder),
              'border-bottom': border(divider),
              if (classic && !heading) 'border-right': border(table.rowDivider),
              if (heading && table.headingBackground != null)
                'background': _color(table.headingBackground!.value),
            },
            children: [host.render(cell.child!)],
          ),
      ],
    );
  }

  return _el(
    'div',
    css: {'overflow-x': 'auto', 'max-width': '100%'},
    children: [
      _el(
        'table',
        classes: 'au-prose-table',
        attrs: {
          if (table.wrapCode) 'data-wrap-code': 'true',
          if (records) 'data-records': 'ascii',
          if (style == a.ButtonStyleId.neucomic) 'data-heading': 'comic',
        },
        css: {
          ..._textStyle(table.textStyle),
          if (records)
            '--record-mark': _color(
              theme.colors.roles?.warning ?? theme.colors.accent,
            ),
          if (!table.shrinkWrap) 'width': '100%',
          'table-layout': table.fixedColumns ? 'fixed' : 'auto',
          'overflow-wrap': table.breakWords ? 'anywhere' : 'normal',
          'border-collapse': table.collapseBorders ? 'collapse' : 'separate',
          'border-spacing': '0',
          if (table.frameWidth > 0) 'border': border(table.frameWidth),
        },
        children: [
          if (table.rows.isNotEmpty) _el('thead', children: [row(0)]),
          _el(
            'tbody',
            children: [for (int i = 1; i < table.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}

h.Component _table(a.StaticTable table, _Host host, a.ArcaneTheme theme) {
  final text = a.TableLayout.resolve(table, theme);
  if (text != null) return _textTable(text);
  final face = a.TableFace.resolve(theme);
  final columns = table.columnCount;
  if (columns == 0) return _el('div');
  final header = table.showHeader && table.headers.isNotEmpty;
  h.Component row(int index) {
    final heading = index < 0;
    return _el(
      'tr',
      css: {
        if (table.striped && index.isOdd && !heading)
          'background': _color(theme.colors.background),
      },
      children: [
        for (int col = 0; col < columns; col++)
          _el(
            heading ? 'th' : 'td',
            attrs: {if (heading) 'scope': 'col'},
            css: {
              'text-align': table.alignment(col).name,
              'vertical-align': face == null ? 'top' : 'middle',
              'padding': face == null ? '10px' : '0 ${_px(face.inset)}',
              if (face != null) ...{
                'height': _px(heading ? face.headerHeight : face.rowHeight),
                if (heading) ...{
                  'font-size': _px(face.headerSize),
                  'font-weight': '${face.headerWeight}',
                  if (theme.controls?.buttonStyle == a.ButtonStyleId.ascii)
                    'color': _color(theme.colors.accent),
                },
              },
              if (table.showDividers && index < table.rows.length - 1)
                'border-bottom': '1px solid var(--muted)',
              if (heading && table.stickyHeader) ...{
                'position': 'sticky',
                'top': '0',
                'background': 'var(--surface)',
                'z-index': '1',
              },
            },
            children: [
              heading
                  ? h.Component.text(table.header(col))
                  : host.render(table.cell(index, col)),
            ],
          ),
      ],
    );
  }

  return _el(
    'div',
    attrs: {
      'tabindex': '0',
      'role': 'region',
      'aria-label': '${table.label} scroll area',
    },
    css: {
      'overflow': 'auto',
      'max-width': '100%',
      if (table.stickyHeader) 'max-height': _px(table.maxHeight),
    },
    children: [
      _el(
        'table',
        attrs: {'aria-label': table.label},
        css: {
          'width': '100%',
          'table-layout': 'fixed',
          'border-spacing': '0',
          'min-width': '${columns * (face?.columnWidth ?? 128) / 16}rem',
        },
        children: [
          if (header) _el('thead', children: [row(-1)]),
          _el(
            'tbody',
            children: [for (int i = 0; i < table.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}

h.Component _keyValues(a.KeyValueTable table, _Host host) {
  final width = table.keyWidth == null
      ? '35%'
      : 'min(50%, ${_px(table.keyWidth!)})';
  return _el(
    'dl',
    css: {'margin': '0', 'container-type': 'inline-size'},
    children: [
      for (final (index, entry) in table.rows.indexed)
        _el(
          'div',
          classes: 'definition-row',
          css: {
            '--key-width': width,
            'display': 'grid',
            'gap': '8px',
            'padding-block': '8px',
            if (table.showDividers && index < table.rows.length - 1)
              'border-bottom': '1px solid var(--muted)',
          },
          children: [
            _el(
              'dt',
              css: {'font-weight': '600'},
              children: [h.Component.text(entry.key)],
            ),
            _el(
              'dd',
              css: {'margin': '0'},
              children: [host.render(entry.value)],
            ),
          ],
        ),
    ],
  );
}

final _dataTableCss =
    '''
.arcane-ui .au-prose-table[data-wrap-code] code{overflow-wrap:anywhere}
.arcane-ui .au-prose-table[data-heading=comic] th span{font-family:"Space Grotesk",Arial,sans-serif!important}
@media(max-width:38rem){
  .arcane-ui .au-prose-table[data-records=ascii]{
    display:block;
    & thead{position:absolute;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}
    & tbody,& tr,& td{display:block}
    & tr{padding-block:.8rem}
    & tr+tr::before{content:"${'┄' * 100}" / "";display:block;overflow:hidden;white-space:pre;color:var(--muted);margin-bottom:1rem}
    & td{padding:.25rem 0!important;font-size:.9rem;line-height:1.45}
    & td::before{content:attr(data-label) " › " / "";color:var(--accent);font-size:.78rem;white-space:pre-wrap}
    & td:first-child::before{content:"✦ " attr(data-label) " › " / "";color:var(--record-mark)}
    & td span{font-size:inherit!important;line-height:inherit!important}
    & td code{font-size:.875em!important}
  }
}
.arcane-ui [data-text-table=ascii] :is(th,td){position:relative}
.arcane-ui [data-text-table=ascii] :is(th,td)+:is(th,td)::before{content:"│ " / "";color:var(--rule);position:absolute;left:0}
.arcane-ui [data-text-table=ascii] th::after{content:var(--rule-line) / "";position:absolute;bottom:0;left:0;right:0;line-height:1;color:var(--rule);overflow:hidden;white-space:pre}
.arcane-ui [data-text-table=ascii] th+th::after{content:"┼" var(--rule-line) / ""}
.arcane-ui [data-text-table=ascii] tbody tr:hover{color:var(--table-active)}
.arcane-ui [data-text-table=ascii] tbody tr:hover td:first-child::before{content:"›" / "";position:absolute;left:0;color:var(--table-cursor)}
.arcane-ui .record-label{display:none}
@container records (max-width:599px){
  .arcane-ui table[data-stack]{display:block;min-width:0!important}
  .arcane-ui table[data-stack] :is(thead,tbody,tr){display:block}
  .arcane-ui table[data-stack] th:not([data-select]){display:none}
  .arcane-ui table[data-stack] :is(th,td){display:block;width:auto!important;border:0!important}
  .arcane-ui table[data-stack] .record-label{display:block;color:var(--muted)}
  .arcane-ui table[data-stack][data-dividers] tbody tr + tr{border-top:1px solid var(--muted)}
}
''';

// The mixed state is a DOM property, not an HTML attribute. Also reset the
// browser's optimistic toggle when a parent declines a selection request.
class _TableCheckbox extends h.StatefulComponent {
  final String label;
  final bool? value;
  final a.VoidCallback? toggle;
  const _TableCheckbox(this.label, this.value, this.toggle);
  @override
  h.State<_TableCheckbox> createState() => _TableCheckboxState();
}

class _TableCheckboxState extends h.State<_TableCheckbox> {
  @override
  h.Component build(h.BuildContext context) {
    final _TableCheckbox(:label, :value, :toggle) = component;
    if (h.kIsWeb) {
      context.binding.addPostFrameCallback(() {
        if (mounted) browser.syncTableCheckbox(context, component.value);
      });
    }
    return _el(
      'label',
      classes: 'check',
      css: {'justify-content': 'center', 'min-width': 'var(--target)'},
      children: [
        _el(
          'input',
          attrs: {
            'type': 'checkbox',
            'aria-label': label,
            if (value == true) 'checked': '',
            if (toggle == null) 'disabled': '',
          },
          css: {'height': '20px'},
          events: {
            'change': (event) {
              final input = event.target as web.HTMLInputElement;
              input.checked = value == true;
              input.indeterminate = value == null;
              toggle?.call();
            },
          },
        ),
      ],
    );
  }
}

h.Component _dataTable(a.DataTableView view, _Host host, a.ArcaneTheme theme) {
  final text = a.TableLayout.resolve(view, theme);
  if (text != null) return _textTable(text);
  final face = a.TableFace.resolve(theme, data: true);
  final fixed = view.headings.fold<double>(
    0,
    (total, col) => total + (col.width ?? 0),
  );
  final flexible = view.headings.where((col) => col.width == null).length;
  final selectWidth = theme.targetSize + 16;
  final extras =
      (view.selectable ? selectWidth : 0) + (view.hasAction ? 104 : 0);
  h.Component row(int index) {
    final header = index < 0;
    final record = header ? null : view.rows[index];
    final open = record?.open;
    h.Component cell(
      h.Component child, {
      double? width,
      String align = 'center',
      bool selection = false,
      bool? ascending,
      String? caption,
    }) => _el(
      header ? 'th' : 'td',
      attrs: {
        if (header) 'scope': 'col',
        if (selection) 'data-select': '',
        if (ascending != null)
          'aria-sort': ascending ? 'ascending' : 'descending',
      },
      css: {
        if (width != null) 'width': _px(width),
        'text-align': align,
        'padding': '8px',
        if (face != null)
          'height': _px(header ? face.headerHeight : face.rowHeight),
        'vertical-align': 'middle',
        if (view.showDividers && index < view.rows.length - 1)
          'border-bottom': '1px solid var(--muted)',
        if (header && view.stickyHeader) ...{
          'position': 'sticky',
          'top': '0',
          'background': _color(theme.colors.surface),
          'z-index': '1',
        },
      },
      children: [
        if (caption != null && view.canStack && view.showHeader)
          _el(
            'span',
            classes: 'record-label',
            children: [h.Component.text(caption)],
          ),
        child,
      ],
    );
    return _el(
      'tr',
      key: record == null ? null : h.ValueKey(record.key),
      attrs: {if (record?.selected == true) 'data-selected': ''},
      css: {
        if (open != null) 'cursor': 'pointer',
        if (record?.selected == true)
          'background': _color(theme.colors.background),
      },
      events: {
        if (open != null)
          'click': (event) {
            final target = event.target as web.Element;
            if (event.defaultPrevented ||
                target.closest(
                      'input,button,a,select,textarea,label,[data-select],[role=button],[contenteditable],fieldset:disabled',
                    ) !=
                    null) {
              return;
            }
            open();
          },
      },
      children: [
        if (view.selectable)
          cell(
            record == null
                ? _TableCheckbox('Select all', view.allSelected, view.toggleAll)
                : _TableCheckbox(
                    'Select ${record.label}',
                    record.selected,
                    record.toggle,
                  ),
            width: selectWidth,
            selection: true,
          ),
        for (final (i, col) in view.headings.indexed)
          cell(
            host.render(record == null ? view.heading(i) : record.cells[i]),
            width: col.width,
            align: col.align.name,
            ascending: header ? col.ascending : null,
            caption: header ? null : col.title,
          ),
        if (view.hasAction)
          cell(
            record == null
                ? const h.Component.text('Action')
                : host.render(view.openButton(record)),
            width: 104,
          ),
      ],
    );
  }

  return _el(
    'div',
    css: {'container': 'records / inline-size', 'width': '100%'},
    children: [
      _el(
        'div',
        attrs: {
          'role': 'region',
          'aria-label': '${view.label} scroll area',
          if (!view.canStack || fixed > 0 || flexible > 3) 'tabindex': '0',
        },
        css: {
          'overflow': 'auto',
          if (view.stickyHeader) 'max-height': _px(view.maxHeight),
        },
        children: [
          _el(
            'table',
            attrs: {
              'aria-label': view.label,
              if (view.canStack) 'data-stack': '',
              if (view.showDividers) 'data-dividers': '',
            },
            css: {
              'width': '100%',
              'min-width': 'calc(${_px(fixed + extras)} + ${flexible * 8}rem)',
              'table-layout': 'fixed',
              'border-spacing': '0',
            },
            children: [
              if (view.showHeader) _el('thead', children: [row(-1)]),
              _el(
                'tbody',
                children: [for (var i = 0; i < view.rows.length; i++) row(i)],
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

h.Component _textTable(a.TableLayout layout) {
  final edge = _color(layout.edge);
  final light = _color(layout.light);
  final mid = _color(layout.mid);
  final face = layout.face;
  final rule = '${_px(layout.headerRule)} solid ${_color(layout.headerEdge)}';
  final divider = '${_px(layout.rowRule)} solid $edge';

  h.Component row(int index) {
    final header = index < 0;
    return _el(
      'tr',
      css: {
        if (!header &&
            !layout.classic &&
            layout.rowRule > 0 &&
            (layout.comic || index < layout.rows.length - 1))
          'border-bottom': divider,
      },
      children: [
        for (var i = 0; i < layout.headers.length; i++)
          _el(
            header ? 'th' : 'td',
            attrs: {if (header) 'scope': 'col'},
            css: {
              'text-align': header && layout.neon
                  ? 'center'
                  : layout.alignments[i].name,
              'vertical-align': 'middle',
              'padding':
                  '${_px(layout.top(header))} ${_px(layout.right(header))} ${_px(layout.bottom(header))} ${_px(layout.left(header, i))}',
              if (header) ...{
                'font-family': _family(layout.headerFont),
                'font-size': _px(face.headerSize),
                'font-weight': '${face.headerWeight}',
                if (layout.tracking != 0)
                  'letter-spacing': _px(layout.tracking),
                if (layout.comic) 'line-height': '1.4',
                if (layout.expanded) 'height': '40px',
                if (layout.classic) ...{
                  'background': _color(layout.headerFill),
                  'box-shadow': 'inset -1px -1px $edge, inset 1px 1px $light',
                },
              } else if (layout.classic) ...{
                'border-right': divider,
                'border-bottom': divider,
              },
            },
            children: [h.Component.text(layout.value(index, i))],
          ),
      ],
    );
  }

  return _el(
    'div',
    attrs: {
      'role': 'region',
      'tabindex': '0',
      'aria-label': '${layout.label} scroll area',
    },
    css: {
      'overflow-x': 'auto',
      'max-width': '100%',
      if (layout.expanded) 'width': '100%',
      if (layout.frame > 0) 'border': '${_px(layout.frame)} solid $edge',
      if (layout.corner > 0) 'border-radius': _px(layout.corner),
      if (layout.background != 0) 'background': _color(layout.background),
      if (layout.shadow > 0)
        'box-shadow': '${_px(layout.shadow)} ${_px(layout.shadow)} $edge',
      if (layout.classic) ...{
        'padding': '3px',
        'box-shadow':
            'inset -1px -1px $light,inset 1px 1px $edge,inset -2px -2px $mid,inset 2px 2px #000',
      },
    },
    children: [
      _el(
        'table',
        attrs: {
          'aria-label': layout.label,
          'data-text-table': layout.style.name,
        },
        css: {
          'width': '100%',
          'border-collapse': layout.classic || layout.neon
              ? 'separate'
              : 'collapse',
          'border-spacing': layout.neon ? '2px' : '0',
          'font-size': _px(layout.typeSize),
          'font-family': _family(layout.theme.font),
          'line-height': '${layout.line}',
          'color': _color(layout.colors.foreground),
          'white-space': 'nowrap',
          if (layout.ascii) ...{
            '--rule-line': '"${'─' * 160}"',
            '--rule':
                'color-mix(in srgb, ${_color(layout.colors.primary)} 56%, ${_color(layout.colors.background)})',
            '--table-active': _color(layout.colors.primary),
            '--table-cursor': _color(layout.colors.warning),
          },
        },
        children: [
          _el(
            'thead',
            css: {
              'color': _color(layout.headerInk),
              if (layout.headerFill != 0)
                'background': _color(layout.headerFill),
              if (layout.headerRule > 0) 'border-bottom': rule,
            },
            children: [row(-1)],
          ),
          _el(
            'tbody',
            children: [for (var i = 0; i < layout.rows.length; i++) row(i)],
          ),
        ],
      ),
    ],
  );
}
