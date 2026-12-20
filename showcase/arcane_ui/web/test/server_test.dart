import 'package:arcane_web/screen.dart';
import 'package:arcane_ui_test/arcane_ui_test.dart' as a;
import 'package:arcane_ui_jaspr/arcane_ui_jaspr.dart';
import 'package:jaspr_test/server_test.dart';

class _RequestAccount implements a.AuthSource {
  @override
  final a.AuthState currentState;
  const _RequestAccount(this.currentState);
  @override
  Stream<a.AuthState> get authStateStream =>
      throw StateError('SSR must not subscribe');
}

void main() {
  testServer('catalogue controls omit unchecked attributes from static HTML', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [a.approvalFlags([]), a.approvalOptions([])],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    final inputs = RegExp(r'<input\b[^>]*>')
        .allMatches(html)
        .map((m) => m[0]!)
        .toList();
    expect(inputs, hasLength(5));
    for (final input in inputs) {
      final selected =
          input.contains('id="edit"') || input.contains('value="Private"');
      expect(input.contains(' checked'), selected, reason: input);
    }
  });

  testServer('routed links survive static rendering with a local handler', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            a.recordLinksProbe(7, []),
            a.ArcaneNotFoundPage(standalone: false, onNavigate: (_) {}),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    for (final href in [
      '#/record/7',
      '/document',
      '#/match/7',
      'https://example.org/docs',
      '#/preview/7',
      '/',
    ]) {
      expect(
        RegExp('<a [^>]*href="${RegExp.escape(href)}"').hasMatch(html),
        isTrue,
        reason: href,
      );
    }
    for (final href in ['/hidden', '/ignored', 'https:missing-host']) {
      expect(html, isNot(contains('href="$href"')));
    }
  });

  testServer(
    'dropdown triggers render one button per menu without child links',
    (tester) async {
      tester.pumpComponent(ArcaneApp(child: a.menuTriggerProbe([])));
      final html = (await tester.request('/')).body;
      expect('<button'.allMatches(html), hasLength(6));
      expect('aria-haspopup="menu"'.allMatches(html), hasLength(5));
      expect(html, isNot(contains('#unexpected')));
      expect(html, contains('aria-label="Delete"'));
    },
  );

  testServer('catalogue icons keep their font and accessible names', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.Icon.catalogue(a.ArcaneIcon.check, label: 'Approved'),
            a.Icon.catalogue(
              a.ArcaneIcon.save,
              size: a.IconSize.xl,
              tint: a.Color(0xff334455),
            ),
            a.Icon('X', label: 'Close', size: 18),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body.replaceAll(': ', ':');
    String span(String value) {
      final end = html.indexOf('>$value</span>');
      expect(end, greaterThan(0), reason: html);
      return html.substring(html.lastIndexOf('<span', end), end);
    }

    final named = span(a.ArcaneIcon.check().character);
    expect(named, contains('aria-label="Approved"'));
    expect(named, contains('role="img"'));
    expect(named, contains('font-family:ArcaneLucide'));
    expect(named, contains('font-size:20.0px'));
    final decorative = span(a.ArcaneIcon.save().character);
    expect(decorative, contains('aria-hidden="true"'));
    expect(decorative, contains('font-size:32.0px'));
    expect(decorative, contains('color:#334455'));
    final plain = span('X');
    expect(plain, contains('aria-label="Close"'));
    expect(plain, isNot(contains('ArcaneLucide')));
  });

  testServer(
    'server emits bounce timing, alpha fills and complete dashed borders',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Theme(
            data: a.ArcaneTheme(
              'Bounce',
              columns: a.Adaptive(compact: 1),
              easing: a.Easing.bounce,
            ),
            child: a.ArcaneBox(
              margin: a.MarginPreset.centerBottomMd,
              border: a.BorderPreset.dashedSubtle,
              background: a.Background.overlay,
              child: a.Text('Outline'),
            ),
          ),
        ),
      );
      final html = (await tester.request('/')).body.replaceAll(': ', ':');
      expect(html, contains('--easing:${a.Easing.bounce.css}'));
      expect(html, contains('background:#00000080'));
      expect(html, contains('margin:0 auto 16.0px'));
      expect(html, contains('border:1.0px dashed '));
    },
  );

  testServer('typed flex overrides are resolved before hydration', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Row(
          gapSize: a.Gap.lg,
          style: a.ArcaneStyleData(
            flexDirection: a.FlexDirection.rowReverse,
            crossAxisAlignment: a.CrossAxisAlignment.stretch,
            alignItems: a.AlignItems.baseline,
            justifyContent: a.JustifyContent.spaceEvenly,
            columnGap: a.Gap.xs,
          ),
          children: [a.Text('First'), a.Text('Next')],
        ),
      ),
    );
    final html = (await tester.request('/')).body.replaceAll(' ', '');
    expect(html, contains('flex-direction:row-reverse'));
    expect(html, contains('align-items:baseline'));
    expect(html, contains('justify-content:space-evenly'));
    expect(html, contains('gap:4'));
    expect(html.indexOf('First'), lessThan(html.indexOf('Next')));
  });

  testServer('card images emit valid fit and preview rules before loading', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            for (final fit in a.BoxFit.values)
              a.CardImage(
                imageUrl: '/lake.png',
                alt: fit.name,
                height: 90,
                fit: fit,
                thumbHash: 'X0gSOohoh4d/h5eHaH+Z93g=',
              ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body.replaceAll(' ', '');
    expect('data:image/bmp;base64,'.allMatches(html), hasLength(7));
    for (final value in ['fill', 'cover', 'contain', 'none', 'scale-down']) {
      expect(html, contains('object-fit:$value'));
    }
    for (final size in [
      '100%100%',
      'cover',
      'contain',
      'auto100%',
      '100%auto',
      'auto',
      'min(100%,32px,',
    ]) {
      expect(html, contains('background-size:$size'));
    }
    expect(html, isNot(contains('object-fit:fit')));
  });

  testServer('server supplies a deterministic initial system appearance', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Builder(
          builder: (c) {
            final value = c.systemAppearance;
            return a.Text(
              'Platform ${value.brightness.name} ${value.highContrast} ${value.reduceMotion}',
            );
          },
        ),
      ),
    );
    expect(
      (await tester.request('/')).body,
      contains('Platform light false false'),
    );
  });
  testServer('nested theme preferences reach server markup and shared builders', (
    tester,
  ) async {
    a.Widget label(String name) => a.Builder(
      builder: (context) => a.Text(
        '$name ${context.brightnessClass} ${context.theme.name} ${context.theme.motionDuration.inMilliseconds}',
      ),
    );
    tester.pumpComponent(
      ArcaneApp(
        child: a.ArcaneThemeProvider(
          theme: a.ArcaneTheme.shadcn,
          child: a.Collection(
            children: [
              label('Outer'),
              a.ArcaneThemeProvider(
                theme: a.ArcaneTheme.minimalism,
                brightness: a.Brightness.light,
                reduceMotion: true,
                child: label('Inner'),
              ),
              label('Sibling'),
            ],
          ),
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('Outer dark ShadCN 160'));
    expect(html, contains('Inner light Minimalism 0'));
    expect(html, contains('Sibling dark ShadCN 160'));
    expect(html, contains('#1b1c21ff'));
    expect(html, contains('#f8f7f4ff'));
  });

  testServer('progress uses legible defaults and honors explicit colors', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme.presets.firstWhere(
            (t) => t.name == 'Neubrutalism',
          ),
          child: const a.Collection(
            children: [
              a.ArcaneLoadingSpinner(),
              a.ArcaneCircularProgress(value: .5),
              a.ProgressBar(value: .5),
              a.ArcaneProgressBar.standard(value: .5),
              a.ProgressBar(
                value: .5,
                indicatorColor: 0x80123456,
                trackColor: 0xff776655,
              ),
              a.ArcaneCircularProgress(
                value: .5,
                fillColor: a.Color(0x80123456),
                trackColor: a.Color(0xff776655),
              ),
            ],
          ),
        ),
      ),
    );
    final body = (await tester.request('/')).body.replaceAll(': ', ':');
    for (final css in [
      'conic-gradient(#887025ff 270deg,#dbdbdbff 0)',
      'conic-gradient(#887025ff 180.0deg,#dbdbdbff 0)',
      '--progress-ink:#887025ff',
      '--progress-track:#dbdbdbff',
      'background:#887025ff',
      'background:#dbdbdbff',
      'background:#12345680',
      'background:#776655ff',
      'conic-gradient(#12345680 180.0deg,#776655ff 0)',
    ]) {
      expect(body, contains(css));
    }
  });
  testServer(
    'Minimalism keeps server content visible and marks decorative points',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Collection(
            children: [
              a.MinimalismDatum(label: 'Queue', value: '4 tasks'),
              a.MinimalismReveal(
                child: a.MinimalismText('👩‍🔬 é', cursor: true),
              ),
              a.MinimalismOrbit(),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('Queue'));
      expect(html, contains('4 tasks'));
      expect(html, contains('👩‍🔬 é'));
      expect('class="au-unit"'.allMatches(html).length, 3);
      expect('class="au-track"'.allMatches(html).length, 4);
      expect(
        RegExp(r'<div[^>]*class="au-track"[^>]*aria-hidden="true"')
            .allMatches(html)
            .length,
        4,
      );
      expect(html, isNot(contains('data-observed="')));
      expect(html, isNot(contains('data-motion-visible="')));
    },
  );
  testServer(
    'expanding cards include their content and independent actions before hydration',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneFlexiCards(
            items: [
              a.FlexiCardItem(
                icon: a.ArcaneIcon.house(),
                shortText: 'Home',
                longText: 'Open workspace',
                href: '/home',
                header: const a.Text('Start here'),
                footer: a.Button(label: 'Help', onPressed: () {}),
              ),
              a.FlexiCardItem(
                icon: a.ArcaneIcon.save(),
                shortText: 'Notes',
                longText: 'Keep a draft',
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final part in [
        'data-flexi-card="0"',
        'Start here',
        'Open workspace',
        'href="/home"',
        'Help',
        'aria-pressed="false"',
        'Keep a draft',
      ]) {
        expect(html, contains(part), reason: part);
      }
      final link = RegExp(
        r'<a [^>]*href="/home"[^>]*>.*?</a>',
        dotAll: true,
      ).firstMatch(html)![0]!;
      expect(link, isNot(contains('<button')));
      expect(link, isNot(contains('Help')));
      expect(html, isNot(contains('data-active=')));
    },
  );

  testServer(
    'checklist uses a native list and labels feature availability in server markup',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneCheckList(
                items: ['Notes', 'History'],
                icon: a.CheckStyle.arrow,
              ),
              a.ArcaneFeatureRow(feature: 'Files'),
              a.ArcaneFeatureRow(feature: 'Export', included: false),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      final list = RegExp(
        r'<ul[^>]*role="list"[^>]*>.*?</ul>',
        dotAll: true,
      ).firstMatch(html)![0]!;
      expect(RegExp(r'<li[ >]').allMatches(list), hasLength(2));
      expect('aria-hidden="true"'.allMatches(list), hasLength(2));
      expect(list.indexOf('Notes'), lessThan(list.indexOf('History')));
      expect(html, contains('aria-label="Included"'));
      expect(html, contains('aria-label="Excluded"'));
      expect(html, contains('line-through'));
    },
  );

  testServer('drawer formulas are responsive in the server markup', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.ArcaneDrawer.right(
              id: 'reports',
              isOpen: true,
              width: 'min(28rem, calc(100% - 24px))',
              height: 'clamp(12rem, 60vh + 8px, 90%)',
              child: a.Text('Reports'),
            ),
            a.ArcaneDrawer.left(
              id: 'invalid',
              isOpen: false,
              width: 'calc(10% + var(--invalid-drawer))',
              child: a.Text('Invalid'),
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body
        .replaceAll('.0px', 'px')
        .replaceAll('.0rem', 'rem')
        .replaceAll('.0vh', 'vh')
        .replaceAll('.0%', '%');
    expect(html, contains('min(28rem, calc(100% - 24px))'));
    expect(
      html,
      contains('clamp(12rem, calc(60vh + 8px), calc((100% - 0px) * 0.9))'),
    );
    expect(html, isNot(contains('--invalid-drawer')));
  });

  testServer('custom pages retain the supplied order in server markup', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcanePagination(
          currentPage: 4,
          totalPages: 9,
          pageNumbers: [2, null, 4, 8],
          showFirstLast: false,
          showPrevNext: false,
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(
      RegExp(r'aria-label="Page (\d+)"').allMatches(html).map((m) => m[1]),
      ['2', '4', '8'],
    );
    expect('aria-current="page"'.allMatches(html), hasLength(1));
    expect(html, contains('…'));
  });

  testServer(
    'menubar starts with only the parent selected popup in the document',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneMenubar(
            openMenuIndex: 1,
            onMenuChange: (_) => fail('rendering sent an event'),
            menus: [
              a.ArcaneMenubarMenu(
                label: 'File',
                items: [a.MenuItemAction(label: 'Create', onSelect: () {})],
              ),
              a.ArcaneMenubarMenu(
                label: 'Edit',
                items: [a.MenuItemAction(label: 'Paste', onSelect: () {})],
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect('aria-expanded="true"'.allMatches(html), hasLength(1));
      expect('aria-expanded="false"'.allMatches(html), hasLength(1));
      expect('role="menu"'.allMatches(html), hasLength(1));
      expect(html, contains('Paste'));
      expect(html, isNot(contains('>Create<')));
    },
  );

  testServer(
    'controlled command keeps supplied rows distinct from the empty message',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneCommand.controlled(
            id: 'commands',
            isOpen: true,
            externalFilter: true,
            searchQuery: 'missing',
            filteredItems: const [],
            emptyMessage: 'No exact matches',
            groups: [
              a.CommandGroup(
                heading: 'Suggestions',
                items: [
                  a.CommandItem(
                    label: 'Create entry',
                    onSelect: () => fail('server dispatched selection'),
                  ),
                ],
              ),
            ],
            onSearch: (_) => fail('server dispatched input'),
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('value="missing"'));
      expect(html, contains('No exact matches'));
      expect(html, contains('Suggestions'));
      expect(html, contains('Create entry'));
    },
  );

  testServer(
    'switch and select merge external descriptions with field messages',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Collection(
            children: [
              a.ArcaneFormField(
                controlId: 'fallback',
                children: [
                  a.ArcaneFieldLabel('Follow'),
                  a.ArcaneToggleSwitch(
                    id: 'logical',
                    controlId: 'follow',
                    value: true,
                    describedBy: '  help   follow-description help  ',
                    invalid: true,
                  ),
                  a.ArcaneFieldDescription('Public updates'),
                ],
              ),
              a.ArcaneFormField(
                children: [
                  a.ArcaneSelect(
                    id: 'team',
                    options: [],
                    describedBy: 'help  tip team-invalid',
                    error: 'Choose a team',
                  ),
                  a.ArcaneFieldDescription('Pick one', id: 'tip'),
                ],
              ),
              a.ArcaneSelect(
                id: 'role',
                options: [],
                invalid: true,
                describedBy: '    ',
              ),
              a.ArcaneFieldDescription('Available choices', id: 'help'),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      String tag(String id) =>
          RegExp('<[^>]* id="$id"[^>]*>').allMatches(html).single.group(0)!;
      expect(html, contains('for="follow"'));
      expect(html, isNot(contains('id="logical"')));
      expect(html, isNot(contains('id="fallback"')));
      expect(
        tag('follow'),
        contains('aria-describedby="follow-description help"'),
      );
      expect(tag('team'), contains('aria-describedby="tip help team-invalid"'));
      expect(tag('role'), isNot(contains('aria-describedby')));
      for (final id in ['follow', 'team', 'role']) {
        expect(tag(id), contains('aria-invalid="true"'));
      }
    },
  );

  testServer(
    'restored virtual window renders visible rows at the requested position',
    (tester) async {
      final built = <int>{};
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneVirtualScroll<int>(
            items: List.generate(10000, (index) => index),
            itemHeight: 25,
            height: 100,
            overscan: 2,
            scrollTop: 2500,
            onScroll: (_) => fail('server emitted a scroll event'),
            itemBuilder: (_, item, index) {
              built.add(index);
              return a.Text('Row $item');
            },
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(built, {98, 99, 100, 101, 102, 103, 104, 105});
      expect(html, contains('aria-posinset="101"'));
      expect(html, contains('aria-setsize="10000"'));
      expect(html, matches(RegExp(r'top: -2500(?:\.0+)?px')));
      expect(html, isNot(contains('Row 0<')));
    },
  );

  testServer('group labels, messages and IDs belong to exactly one control', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            const a.ArcaneFormField(
              controlId: 'outer',
              children: [
                a.ArcaneFieldLabel('Hours'),
                a.ArcaneFieldContent(
                  children: [
                    a.ArcaneSlider.range(
                      id: 'limits',
                      minValue: 1,
                      maxValue: 5,
                    ),
                    a.ArcaneFieldDescription('Hours per day'),
                    a.ArcaneFieldError('Check both values'),
                  ],
                ),
              ],
            ),
            const a.ArcaneFormField(
              children: [
                a.ArcaneFieldLabel('Delivery', required: true),
                a.ArcaneRadioGroup<int>(
                  id: 'mode',
                  error: 'Choose one',
                  helperText: 'Frequency',
                  options: [
                    a.RadioOption(value: 1, id: 'daily', label: 'Daily'),
                  ],
                ),
                a.ArcaneFieldDescription('Choose a plan'),
              ],
            ),
            const a.ArcaneFormField(
              children: [
                a.ArcaneFieldLabel('Tags'),
                a.ArcaneToggleGroup.multiple(
                  id: 'topics',
                  items: [
                    a.ToggleGroupItem(value: 'one', child: a.Text('Design')),
                    a.ToggleGroupItem(value: 'two', child: a.Text('Finance')),
                  ],
                ),
              ],
            ),
            a.ArcaneCalendar(id: 'dates', month: DateTime(2026, 1)),
            const a.ArcaneCycleButton<int>(
              id: 'cycle',
              value: 1,
              options: [a.CycleOption(value: 1, label: 'One')],
            ),
            const a.ArcaneFormField(
              controlId: 'pin',
              children: [
                a.ArcaneFieldLabel(
                  'Pin schedule',
                  trailing: [
                    a.Button(label: 'Help'),
                    a.Button(id: 'undo', label: 'Undo'),
                  ],
                ),
                a.ArcaneToggleButton(label: 'Pin', value: true),
                a.ArcaneFieldDescription('Keep the schedule open'),
              ],
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    String tag(String id) =>
        RegExp('<[^>]* id="$id"[^>]*>').allMatches(html).single.group(0)!;
    for (final id in ['limits', 'mode', 'topics']) {
      expect(tag(id), contains('aria-labelledby="$id-label"'));
      expect(tag('$id-label'), startsWith('<span '));
      expect(html, isNot(contains('for="$id"')));
    }
    expect(html, isNot(contains('id="outer"')));
    for (final id in ['limits-min', 'limits-max']) {
      expect(
        tag(id),
        contains('aria-describedby="limits-description limits-error"'),
      );
      expect(tag(id), contains('aria-invalid="true"'));
    }
    expect(
      tag('mode'),
      contains('aria-describedby="mode-description mode-help mode-invalid"'),
    );
    expect(tag('mode'), contains('aria-required="true"'));
    expect(tag('daily'), contains('name="mode"'));
    expect(tag('dates'), contains('role="group"'));
    expect(tag('pin'), contains('aria-pressed="true"'));
    expect(tag('pin'), contains('aria-describedby="pin-description"'));
    expect(tag('undo'), isNot(contains('aria-describedby')));
    expect(tag('cycle'), startsWith('<button '));
  });

  testServer('only open disclosures with tree lines emit a decorative branch', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Collection(
          children: [
            a.ArcaneDisclosure(
              summary: a.Text('One'),
              child: a.Text('First'),
              open: true,
            ),
            a.ArcaneDisclosure.minimal(
              summary: a.Text('Two'),
              child: a.Text('Second'),
              open: true,
              showTreeLines: false,
            ),
            a.ArcaneDisclosure.bordered(
              summary: a.Text('Three'),
              child: a.Text('Hidden content'),
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect('data-disclosure-branch'.allMatches(html), hasLength(1));
    expect(html, contains('First'));
    expect(html, contains('Second'));
    expect(html, isNot(contains('Hidden content')));
    expect(html, contains('padding-inline-start'));
  });

  testServer(
    'active menu links have native destinations and disabled choices have none',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.ArcaneDropdownMenu(
            trigger: a.Button(label: 'Options'),
            initiallyOpen: true,
            items: [
              a.MenuItemAction(label: 'Dashboard', href: '#/dashboard'),
              a.MenuItemAction(
                label: 'Guide',
                href: 'https://example.org/guide',
                description: 'Reference',
              ),
              a.MenuItemAction(
                label: 'Unavailable',
                href: '/inactive',
                disabled: true,
              ),
              a.MenuItemAction(label: 'Invalid', href: '//other.example'),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      String tag(String label) =>
          RegExp('<[^>]+aria-label="$label"[^>]*>').firstMatch(html)!.group(0)!;
      expect(tag('Dashboard'), startsWith('<a '));
      expect(tag('Dashboard'), contains('href="#/dashboard"'));
      expect(tag('Guide'), contains('href="https://example.org/guide"'));
      expect(tag('Guide'), contains('role="menuitem"'));
      expect(tag('Guide'), contains('aria-describedby='));
      for (final label in ['Unavailable', 'Invalid']) {
        expect(tag(label), contains('disabled'));
        expect(tag(label), isNot(contains('href=')));
      }
    },
  );

  testServer(
    'button destinations become anchors and preserve explicit form types',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Collection(
            children: [
              a.Button.outline(
                id: 'guide',
                label: 'Guide',
                href: '/guide',
                type: a.ButtonType.submit,
              ),
              a.Button(id: 'save', label: 'Submit', type: a.ButtonType.submit),
              a.Button.link(
                id: 'restore',
                label: 'Restore',
                type: a.ButtonType.reset,
              ),
              a.Button(
                id: 'inactive',
                label: 'Disabled',
                href: '/disabled',
                disabled: true,
              ),
              a.Button(
                id: 'invalid',
                label: 'Invalid',
                href: '//other.example',
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      String tag(String id) =>
          RegExp('<[^>]+id="$id"[^>]*>').firstMatch(html)!.group(0)!;
      expect(tag('guide'), startsWith('<a '));
      expect(tag('guide'), contains('href="/guide"'));
      expect(tag('guide'), isNot(contains('type=')));
      for (final pair in {'save': 'submit', 'restore': 'reset'}.entries) {
        expect(tag(pair.key), contains('type="${pair.value}"'));
        expect(tag(pair.key), isNot(contains('disabled')));
      }
      for (final id in ['inactive', 'invalid']) {
        expect(tag(id), contains('disabled'));
        expect(tag(id), isNot(contains('href=')));
      }
    },
  );

  testServer(
    'field IDs label native controls and chart colors retain their alpha',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Collection(
            children: [
              a.ArcaneFormField(
                controlId: 'outer',
                children: [
                  a.ArcaneFieldLabel('Notes'),
                  a.ArcaneFieldContent(
                    children: [a.TextArea(id: 'memo', maxHeight: 150)],
                  ),
                  a.ArcaneFieldDescription('Draft'),
                ],
              ),
              a.TextInput(id: 'title', label: 'Title'),
              a.ArcaneSelect(id: 'priority', label: 'Priority', options: []),
              a.ArcaneChart(
                color: a.Color(0x802867bb),
                points: [a.ArcaneChartPoint(label: 'Today', value: .5)],
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final id in ['memo', 'title', 'priority']) {
        expect(html, contains('for="$id"'));
        expect('id="$id"'.allMatches(html), hasLength(1));
      }
      expect(html, contains('aria-describedby="memo-description"'));
      expect(html, contains('#2867bb80'));
    },
  );

  testServer(
    'typed selectors render the current label and a named dialog trigger',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Selector<int>(
            id: 'phase',
            value: 2,
            values: const [1, 2],
            labelBuilder: (i) => 'Phase $i',
            label: 'Milestone',
            canUnselect: true,
            onChanged: (_) {},
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('id="phase-trigger"'));
      expect(html, contains('aria-haspopup="dialog"'));
      expect(html, contains('aria-expanded="false"'));
      expect(html, contains('aria-label="Milestone, Phase 2"'));
      expect(html, contains('aria-label="Clear Milestone"'));
      expect(html, isNot(contains('Phase 1')));
    },
  );

  testServer('breadcrumbs expose destinations and one current page', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcaneBreadcrumbs(
          items: [
            a.BreadcrumbItem(label: 'Work', href: '/work'),
            a.BreadcrumbItem(label: 'Docs', href: 'https://example.org/guide'),
            a.BreadcrumbItem(label: 'Invalid', href: 'data:text/plain,invalid'),
            a.BreadcrumbItem(label: 'Current', href: '/current'),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('href="/work"'));
    expect(html, contains('href="https://example.org/guide"'));
    expect(html, isNot(contains('data:text/plain')));
    expect(html, isNot(contains('href="/current"')));
    expect(html, contains('aria-label="Breadcrumb"'));
    expect('aria-current="page"'.allMatches(html), hasLength(1));
    expect(RegExp(r'<li[ >]').allMatches(html), hasLength(4));
  });

  testServer(
    'scoped motion leaves readable server markup and a single initial sample',
    (tester) async {
      final samples = <double>[];
      tester.pumpComponent(
        ArcaneApp(child: a.MotionProbe(samples, a.AsciiFieldController())),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('>Character reveal</span>'));
      expect(html, contains('aria-label="Motion field"'));
      expect(samples, [0]);
    },
  );

  testServer(
    'external notifications render in edge order without live timers',
    (tester) async {
      final events = <String>[];
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneToastRegion(
            maxVisible: 2,
            toasts: [
              a.ArcaneToast(
                message: 'Nearest edge',
                duration: 1,
                onClose: () => events.add('close'),
              ),
              const a.ArcaneToast(message: 'Further away'),
              const a.ArcaneToast(message: 'Deferred'),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('Nearest edge'));
      expect(html, contains('Further away'));
      expect(
        html.indexOf('Further away'),
        lessThan(html.indexOf('Nearest edge')),
      );
      expect(html, isNot(contains('Deferred')));
      expect(events, isEmpty);
    },
  );

  testServer(
    'parent-owned pickers render caller text without starting a draft',
    (tester) async {
      final events = <String>[];
      tester.pumpComponent(ArcaneApp(child: a.PickerProbe(events)));
      final html = (await tester.request('/')).body;
      for (final label in [
        'Review date, Review day 7',
        'Review time, 12:15 AM',
        'Clear date',
        'Clear time',
      ]) {
        expect(html, contains(label));
      }
      expect(html, isNot(contains('2026 / 4')));
      expect(events, isEmpty);
    },
  );

  testServer(
    'indexed FAQ renders the initial rows without sending toggle events',
    (tester) async {
      final requests = <(int, bool)>[];
      tester.pumpComponent(ArcaneApp(child: a.AccordionProbe(requests)));
      final html = (await tester.request('/')).body;
      expect(html, contains('First answer'));
      expect(html, isNot(contains('Second answer')));
      for (final value in ['true', 'false']) {
        expect('aria-expanded="$value"'.allMatches(html), hasLength(1));
      }
      expect('data-badge="status"'.allMatches(html), hasLength(2));
      expect(requests, isEmpty);
    },
  );

  for (final scheme in a.AsciiScheme.values) {
    for (final dark in [false, true]) {
      final palette = dark ? scheme.dark : scheme.light;
      testServer('renders Ascii controls with ${palette.name}', (tester) async {
        tester.pumpComponent(
          ArcaneApp(
            child: a.Theme(
              data: scheme.theme.preferences(dark: dark),
              child: const a.Button(label: 'Apply'),
            ),
          ),
        );
        final html = (await tester.request('/')).body.replaceAll(': ', ':');
        String css(int color) => '#${color.toRadixString(16).substring(2)}ff';
        expect(html, contains('--accent:${css(palette.cyan)}'));
        expect(html, contains('background:${css(palette.background)}'));
      });
    }
  }

  testServer('custom theme resolves control sizes and motion on the server', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Sample',
      columns: a.Adaptive(compact: 1),
      controls: a.ControlConfig(heightLg: 56, fontSize: 18),
      motion: a.MotionConfig(
        fast: a.MotionTiming(Duration(microseconds: 95250), a.Easing.easeIn),
      ),
    );
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Theme(
          data: theme,
          child: a.Collection(
            children: [
              a.Button(label: 'Apply', size: a.ButtonSize.lg),
              a.TextInput(label: 'Name', size: a.ComponentSize.sm),
              a.ArcaneSelect(label: 'Team', options: []),
            ],
          ),
        ),
      ),
    );
    final html = (await tester.request('/')).body.replaceAll(': ', ':');
    for (final expected in [
      '--control-height-sm:44.0px',
      '--control-height-lg:56.0px',
      '--control-font-size:1.125rem',
      '--transition-fast:95.25ms ease-in',
      '--transition:150ms ease',
      '--transition-slow:200ms ease',
      '--transition-slower:300ms ease',
      for (final size in ['sm', 'md', 'lg'])
        'min-height:var(--control-height-$size)',
    ]) {
      expect(html, contains(expected));
    }
  });

  testServer('specifications and measurements preserve values and styles', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Collection(
          children: [
            a.ArcaneSpecRow(
              label: 'Storage',
              value: '16 GB',
              highlight: true,
              labelColor: a.Color(0xff112233),
              valueColor: a.Color(0xff445566),
            ),
            a.ArcaneSlotCounterCard(
              counter: a.ArcaneSlotCounter(
                label: 'Time',
                fixedValue: 7,
                suffix: 'm',
              ),
              padding: 17,
              showBackground: true,
              showBorder: true,
            ),
            a.ArcaneSlotCounterRow(
              counters: [
                a.ArcaneSlotCounter(label: 'Requests', fixedValue: 12),
                a.ArcaneSlotCounter(label: 'Reviews', fixedValue: 12),
              ],
              gap: 13,
              justifyContent: a.WrapAlignment.spaceEvenly,
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    for (final value in [
      'Storage',
      '16 GB',
      '#112233ff',
      '#445566ff',
      'aria-label="Time 7m"',
      'aria-label="Requests 12"',
      'aria-label="Reviews 12"',
      'space-evenly',
    ]) {
      expect(html, contains(value));
    }
    expect(html, matches(RegExp(r'padding: 17(?:\.0+)?px')));
    expect(html, matches(RegExp(r'gap: 13(?:\.0+)?px')));
    expect(html, matches(RegExp(r'border: 1(?:\.0+)?px solid')));
  });

  testServer('slot counters have stable values before hydration', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Collection(
          children: [
            a.ArcaneSlotCounter.latency(label: 'Request'),
            a.ArcaneSlotCounter.percentage(label: 'Usage'),
            a.ArcaneSlotCounter.currency(label: 'Rates', currencySymbol: '€'),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    for (final value in ['Request 5ms', 'Usage 0%', 'Rates €0']) {
      expect(html, contains('aria-label="$value"'));
    }
  });

  for (final state in [
    const a.AuthState(),
    const a.AuthState.loading(),
    const a.AuthState.withError('private details'),
    const a.AuthState.unauthenticated(),
    const a.AuthState.authenticated(a.AuthUser(uid: 'user')),
  ]) {
    testServer(
      'request-scoped guards render only resolved branches ${state.status}',
      (tester) async {
        tester.pumpComponent(
          ArcaneApp(
            child: a.ArcaneAuthProvider(
              source: _RequestAccount(state),
              child: const a.Collection(
                children: [
                  a.AuthGuard(child: a.Text('Members only')),
                  a.AuthGuard(requireAdmin: true, child: a.Text('Admin only')),
                  a.GuestGuard(child: a.Text('Guests only')),
                ],
              ),
            ),
          ),
        );
        final html = (await tester.request('/')).body;
        expect(html.contains('Members only'), state.isAuthenticated);
        expect(
          html.contains('Guests only'),
          state.status == a.AuthStatus.unauthenticated,
        );
        expect(html, isNot(contains('Admin only')));
        expect(html, isNot(contains('private details')));
      },
    );
  }

  testServer('custom body, heading, code and corner roles reach HTML', (
    tester,
  ) async {
    const theme = a.ArcaneTheme(
      'Reading',
      columns: a.ArcaneTheme.grid,
      fonts: a.FontConfig(sans: 'Atlas', heading: 'Lato', mono: 'Courier'),
      radii: a.RadiusConfig.dense(),
    );
    tester.pumpComponent(
      ArcaneApp(
        child: a.Theme(
          data: theme.preferences(highContrast: true),
          child: const a.Container(
            decoration: a.BoxDecoration(borderRadius: a.Radius.xs),
            child: a.Collection(
              children: [
                a.Text('Body'),
                a.Text.heading('Title'),
                a.Text.code('Source'),
              ],
            ),
          ),
        ),
      ),
    );
    final html = (await tester.request('/')).body.replaceAll(' ', '');
    for (final family in ['Atlas', 'Lato', 'Courier']) {
      expect(html, contains(family));
    }
    expect(html, contains('border-radius:2.0px'));
    expect(html, contains('--radius:4.0px'));
  });

  testServer('card variants, image dimensions and tight bounds reach HTML', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Collection(
          children: [
            a.Card.ghost(child: a.Text('Aside')),
            a.Card.outlined(
              backgroundColor: a.Color(0xff123456),
              fillWidth: true,
              child: a.Container(
                constraints: a.BoxConstraints.tight(210, 90),
                child: a.Image.network(
                  '/lake.png',
                  alt: 'Mountain lake',
                  fillWidth: true,
                  width: 110,
                  height: 80,
                  cover: true,
                ),
              ),
            ),
            a.Card.interactive(
              href: 'https://example.org',
              isExternal: true,
              child: a.Text('Read more'),
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('src="/lake.png"'));
    expect(html, contains('alt="Mountain lake"'));
    expect(html, contains('rel="noopener noreferrer"'));
    final styles = html.replaceAll(' ', '');
    expect(styles, contains('background:#00000000'));
    expect(styles, contains('background:#123456ff'));
    expect(styles, contains('min-width:210.0px'));
    expect(styles, contains('max-height:90.0px'));
    expect(styles, contains('width:110.0px'));
    expect(styles, contains('object-fit:cover'));
  });

  testServer('a confirmation has a stable identifier and alert role', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcaneDialog(
          id: 'confirm-change',
          isOpen: true,
          title: 'Apply changes?',
          alert: true,
          child: a.Text('Review changes'),
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('id="confirm-change"'));
    expect(html, contains('role="alertdialog"'));
    expect(html, contains('aria-label="Apply changes?"'));
  });
  testServer(
    'responsive gallery preserves media hints before hydration and honors custom content',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.ArcaneGallery(
            ariaLabel: 'Cover photos',
            tiles: [
              a.ArcaneGalleryTile(
                media: a.ArcaneGalleryMedia(
                  aspectRatio: 3,
                  src: '/lake.png',
                  srcset: '/lake.png 360w, /lake-wide.png 1080w',
                  thumbHash: 'X0gSOohoh4d/h5eHaH+Z93g=',
                  alt: 'Mountain lake',
                ),
              ),
              a.ArcaneGalleryTile(
                media: a.ArcaneGalleryMedia(
                  aspectRatio: 3,
                  srcset: '/day.jpg 1x, /day@2x.jpg 2x',
                  thumbHash: 'bad',
                  alt: 'Day',
                ),
              ),
              a.ArcaneGalleryTile(
                media: a.ArcaneGalleryMedia(
                  aspectRatio: 3,
                  src: '/unused.jpg',
                  srcset: '/unused.jpg 1x',
                  thumbHash: 'unused',
                ),
                mediaChild: a.Text('Video preview'),
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('src="/lake.png"'));
      expect(html, contains('alt="Mountain lake"'));
      expect(html, contains('srcset="/lake.png 360w, /lake-wide.png 1080w"'));
      expect(html, contains('srcset="/day.jpg 1x, /day@2x.jpg 2x"'));
      expect(html, isNot(contains('src=""')));
      expect('loading="lazy"'.allMatches(html), hasLength(2));
      expect('sizes="auto"'.allMatches(html), hasLength(1));
      expect('data:image/bmp;base64,'.allMatches(html), hasLength(1));
      expect(html, contains('data-thumbhash="X0gSOohoh4d/h5eHaH+Z93g="'));
      expect(html, contains('Video preview'));
      expect(html, isNot(contains('unused')));
    },
  );
  testServer(
    'gallery captions keep hidden titles and respect local placement',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Collection(
            children: [
              for (final (theme, name, placement) in [
                (a.ArcaneTheme.shadcn, 'Default', null),
                (a.ArcaneTheme.win95, 'Classic', null),
                (a.ArcaneTheme.neuComic, 'Comic', null),
                (
                  a.ArcaneTheme.ascii,
                  'Override',
                  a.ArcaneGalleryCaptionPlacement.hidden,
                ),
              ])
                a.Theme(
                  data: theme,
                  child: a.ArcaneGallery(
                    ariaLabel: 'Board $name',
                    captionPlacement: placement,
                    tiles: [
                      a.ArcaneGalleryTile(
                        title: 'Caption $name',
                        meta: 'Info $name',
                        href: '/photo',
                        media: const a.ArcaneGalleryMedia(aspectRatio: 2),
                        mediaChild: a.Text('Media $name'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final name in ['Default', 'Classic', 'Comic', 'Override']) {
        expect('aria-label="Caption $name"'.allMatches(html), hasLength(1));
        expect(html, contains('Media $name'));
        if (name == 'Default' || name == 'Override') {
          expect('Caption $name'.allMatches(html), hasLength(1));
          expect(html, isNot(contains('Info $name')));
        } else {
          expect('Caption $name'.allMatches(html), hasLength(2));
          expect(html, contains('Info $name'));
          expect(
            html.indexOf('Info $name') < html.indexOf('Media $name'),
            name == 'Classic',
          );
        }
      }
    },
  );

  testServer('a draggable gallery starts as a single responsive grid', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcaneGallery(
          id: 'desk',
          ariaLabel: 'Desk',
          draggableTiles: true,
          tiles: [
            a.ArcaneGalleryTile(
              dragId: 'one',
              media: a.ArcaneGalleryMedia(aspectRatio: 2, alt: 'Lake'),
            ),
            a.ArcaneGalleryTile(
              dragId: 'two',
              media: a.ArcaneGalleryMedia(aspectRatio: 2, alt: 'Falls'),
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('aria-label="Desk"'));
    expect(html, contains('auto-fit'));
    expect('data-gallery-tile'.allMatches(html), hasLength(2));
    expect('aria-label="Move Lake"'.allMatches(html), hasLength(1));
    expect(html, contains('Reset positions'));
    expect(html, isNot(contains('Move Lake later')));
  });
  testServer(
    'looping carousel exposes one initial slide without duplicate controls',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          carouselTrackClasses: {
            'actions': 'quick-actions elevated',
            'other': 'other-track',
          },
          child: a.ArcaneInfiniteCarousel(
            key: a.Key('actions'),
            label: 'Quick actions',
            children: [
              a.Button(label: 'First action'),
              a.Button(label: 'Other action'),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('aria-label="Quick actions"'));
      expect(html, contains('class="quick-actions elevated"'));
      expect(html, isNot(contains('other-track')));
      expect('First action'.allMatches(html), hasLength(1));
      expect('Other action'.allMatches(html), hasLength(1));
      expect('aria-roledescription="slide"'.allMatches(html), hasLength(2));
      expect(' inert'.allMatches(html), hasLength(1));
      expect(html, contains('Pause slides'));
    },
  );
  testServer('indexed code hides every server value and labels each slot', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcaneFormField(
          controlId: 'pin',
          disabled: true,
          children: [
            a.ArcaneFieldLabel('Access code'),
            a.ArcaneOtpInput.indexed(
              length: 4,
              digits: ['7', '', '3', '8'],
              error: 'Try again',
              separator: '-',
              separatorPosition: 2,
            ),
            a.ArcaneFieldDescription('From your app'),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    final inputs = RegExp(r'<input[^>]*>')
        .allMatches(html)
        .map((m) => m[0]!)
        .toList();
    expect(inputs, hasLength(4));
    for (final (i, input) in inputs.indexed) {
      expect(input, isNot(contains('value=')));
      expect(input, contains('disabled'));
      expect(input, contains('aria-label="Access code, digit ${i + 1} of 4"'));
      expect(input, contains('aria-describedby="pin-description pin-invalid"'));
      expect(input, contains('aria-invalid="true"'));
    }
    expect(html, contains('for="pin"'));
    expect(inputs.first, contains('id="pin"'));
    expect('autocomplete="one-time-code"'.allMatches(html), hasLength(1));
    expect('Try again'.allMatches(html), hasLength(1));
  });

  testServer(
    'one-time codes are absent from static HTML with either visibility setting',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Collection(
            children: [
              a.ArcaneOtpInput.fourDigit(value: '0439', obscure: true),
              a.ArcaneOtpInput.sixDigit(value: '983401'),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('autocomplete="one-time-code"'));
      expect(html, contains('inputmode="numeric"'));
      expect(html, contains('type="password"'));
      expect(html.contains('0439'), isFalse);
      expect(html.contains('983401'), isFalse);
    },
  );

  testServer(
    'screen slots and safe recovery links are available before hydration',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Screen(
            sidebar: const a.Logo(title: 'Home', href: '/'),
            header: const a.Text('Editor'),
            footer: const a.ArcaneItem(
              href: 'https://example.com',
              external: true,
              child: a.Text('Docs'),
            ),
            fab: a.IconButton(
              icon: a.ArcaneIcon.plus(),
              tooltip: 'New draft',
              href: '/draft',
            ),
            child: const a.ArcaneNotFoundPage(
              id: 'missing',
              requestedPath: '/<lost>',
              diagnosticCode: 'X-100',
              actions: [
                a.ArcaneNotFoundAction(
                  label: 'Back',
                  href: '/notes',
                  ariaLabel: 'Return to notes',
                ),
                a.ArcaneNotFoundAction(
                  label: 'Bad URL',
                  href: 'javascript:ignore()',
                ),
              ],
            ),
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final part in [
        'class="arcane-screen"',
        '<header',
        '<footer',
        '<aside',
        '<main',
        'id="missing"',
        'Page not found',
        'Reference: X-100',
        'Recovery options',
        'href="/notes"',
        'aria-label="Return to notes"',
        'href="/draft"',
        'title="New draft"',
        'target="_blank"',
        'rel="noopener noreferrer"',
        '&lt;lost&gt;',
      ]) {
        expect(html.contains(part), isTrue, reason: part);
      }
      expect(html.contains('javascript:ignore'), isFalse);
      expect(html.contains('<lost>'), isFalse);
    },
  );

  testServer('resizing and decorations expose bounded semantic content', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            a.ArcaneResizable.splitView(
              top: const a.Text('Earlier'),
              bottom: const a.Text('Later'),
              topSize: 45,
            ),
            const a.ArcaneScrollRail.right(
              label: 'Contents',
              children: [a.Text('Index')],
            ),
            const a.Container(
              decoration: a.BoxDecoration(
                color: a.Color(0xff334455),
                borderRadius: a.Radius.sm,
                border: a.Border.all(color: a.Color(0xffaa2244), width: 2),
                boxShadow: [a.BoxShadow(blurRadius: 5)],
              ),
              child: a.Text('Report'),
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, matches(RegExp(r'border-radius: 6(?:\.0+)?px')));
    for (final entry in [
      'role="separator"',
      'aria-label="Resize Top"',
      'aria-valuenow="45',
      'aria-orientation="horizontal"',
      'aria-label="Contents"',
      '#334455ff',
      '#aa2244ff',
      'box-shadow:',
    ]) {
      expect(html, contains(entry), reason: entry);
    }
  });

  testServer(
    'dialog inputs preserve field semantics and omit secret defaults',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Collection(
            children: [
              a.DialogText(
                title: 'Unlock',
                obscureText: true,
                initialValue: 'never-in-html',
                onConfirm: (_) {},
              ),
              a.DialogEmail(title: 'Contact address', onConfirm: (_) {}),
              a.DialogText(
                title: 'Notes',
                initialValue: 'Queue draft',
                maxLines: 3,
                onConfirm: (_) {},
              ),
              a.ConfirmText(
                title: 'Clear',
                confirmPhrase: 'CLEAR',
                onConfirm: (_) {},
              ),
              a.DialogText(
                title: 'Closed',
                initialValue: 'hidden-draft',
                isOpen: false,
                onConfirm: (_) {},
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final value in [
        'type="password"',
        'type="email"',
        'rows="3"',
        'Queue draft',
        'Type CLEAR to continue.',
      ]) {
        expect(html, contains(value));
      }
      expect(html, isNot(contains('never-in-html')));
      expect(html, isNot(contains('hidden-draft')));
    },
  );

  testServer('card actions preserve safe anchor, button and image semantics', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            const a.FeatureCard(
              title: 'Docs',
              description: 'Guide',
              href: 'https://example.org/docs',
              isExternal: true,
              showCta: true,
            ),
            const a.CtaCard(title: 'Example', ctaText: 'Read', href: '/read'),
            a.IconCard(
              title: 'Project',
              icon: a.ArcaneIcon.fileText(),
              onTap: () {},
            ),
            const a.FeatureCard(
              title: 'No link',
              description: 'Info',
              href: 'custom:screen',
            ),
            const a.ArcaneImageCard(
              imageUrl: '/cover.png',
              alt: 'Blue cover',
              title: 'Cover',
              fit: a.BoxFit.contain,
            ),
            const a.TestimonialCard(
              quote: 'Excellent',
              authorName: 'Mira Chen',
              rating: 4,
              authorTitle: 'Editor',
              authorCompany: 'Press',
            ),
            const a.PricingCard.compact(
              title: 'Trial',
              price: 'Free',
              period: '',
              features: ['Editor'],
              specs: [a.SpecEntry(label: 'Storage', value: '2 GB')],
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    for (final value in [
      'href="https://example.org/docs"',
      'target="_blank"',
      'rel="noopener noreferrer"',
      'View Docs',
      'href="/read"',
      'type="button"',
      'alt="Blue cover"',
      'object-fit: contain',
      '4 out of 5 stars',
      'Editor · Press',
      'MC',
      'Storage',
      '2 GB',
    ]) {
      expect(html, contains(value), reason: value);
    }
    expect(html, isNot(contains('href="custom:screen"')));
  });

  testServer('interactive tables keep row checkboxes outside buttons', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.DataTable<String>(
          items: const ['Design', 'Review'],
          selectable: true,
          onRowTap: (_) {},
          columns: [
            a.DataColumn(header: 'Stage', builder: (item) => a.Text(item)),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(
      RegExp(r'<button[^>]*>(?:(?!</button>)[\s\S])*<input').hasMatch(html),
      isFalse,
    );
    expect(html, contains('<thead'));
    expect(html, contains('scope="col"'));
    expect(html, contains('Select all'));
    expect('type="checkbox"'.allMatches(html), hasLength(3));
  });

  testServer('tables expose headers and display Markdown as text', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Collection(
          children: [
            const a.Markdown(
              '### Notes\n<strong>Literal</strong>\nA|B\n---|---:\na|b',
            ),
            const a.StaticTable(
              headers: ['Team'],
              stickyHeader: true,
              rows: [
                [a.Text('Readers'), a.Text('More')],
              ],
            ),
            a.KeyValueTable(rows: [a.KeyValueRow.text('Hours', '7')]),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    for (final entry in [
      '<h3',
      '&lt;strong&gt;Literal',
      '<table',
      '<thead',
      'scope="col"',
      'text-align: end',
      'Column 2',
      'position: sticky',
      '<dl',
      '<dt',
      '<dd',
      'Hours',
    ]) {
      expect(html, contains(entry));
    }
    expect(html, isNot(contains('<strong>Literal')));
  });

  testServer(
    'page landmarks and compact auto-fit grid survive static rendering',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.ArcanePage(
            title: 'Documentation',
            semanticLabel: 'Read help',
            id: 'guide',
            width: a.ArcanePageWidth.reading,
            actions: [a.Button(label: 'Print')],
            body: a.ArcaneDirection(
              value: a.ArcaneDirectionValue.rtl,
              children: [
                a.ArcanePage(
                  title: 'Examples',
                  standalone: false,
                  body: a.Carpet(children: [a.Text('One'), a.Text('Two')]),
                ),
              ],
            ),
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final phrase in [
        '<main',
        'aria-label="Read help"',
        'id="guide"',
        '<h1',
        '<section',
        '<h2',
        'dir="rtl"',
        'aria-label="Page actions"',
        'data-arcane-page-width="reading"',
        'auto-fit',
        'min(100%, 240',
      ]) {
        expect(html, contains(phrase));
      }
      expect('<h1'.allMatches(html), hasLength(1));
      expect('Examples</h2>'.allMatches(html), hasLength(1));
    },
  );

  testServer(
    'navigation exposes document links, selection and disclosure state',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneSidebar(
                label: 'Workspace',
                children: [
                  a.ArcaneSidebarItem(
                    label: 'Inbox',
                    selected: true,
                    href: '/inbox',
                    badge: '3',
                  ),
                  a.ArcaneSidebarItem(
                    label: 'Archive',
                    disabled: true,
                    href: '/archive',
                  ),
                  a.ArcaneSidebarItem(
                    label: 'Other',
                    tabStop: false,
                    href: '/other',
                  ),
                  a.ArcaneSidebarSubMenu(
                    label: 'Folder',
                    children: [a.Text('Hidden detail')],
                  ),
                  a.ArcaneSidebarCollapsed(
                    children: [a.Text('Compact header')],
                  ),
                ],
              ),
              a.ArcaneToc(
                entries: [
                  a.TocEntry(
                    id: 'start',
                    text: 'Start',
                    depth: 1,
                    children: [
                      a.TocEntry(id: 'example', text: 'Example', depth: 2),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      for (final value in [
        '<nav',
        'aria-label="Workspace"',
        'href="/inbox"',
        'aria-current="page"',
        'Inbox (3)',
        'tabindex="-1"',
        'aria-expanded="false"',
        'href="#example"',
      ]) {
        expect(html, contains(value));
      }
      expect(html, isNot(contains('href="/archive"')));
      expect(html, isNot(contains('Hidden detail')));
      expect(html, isNot(contains('Compact header')));
    },
  );

  testServer('server fields do not read client data or choose a clock time', (
    tester,
  ) async {
    int reads = 0;
    tester.pumpComponent(
      ArcaneApp(
        child: a.Column(
          children: [
            a.ArcaneInput.textField(
              name: 'Schedule',
              getter: () async {
                reads++;
                return 'private';
              },
              setter: (_) async {},
            ),
            const a.ArcaneTimePicker(
              label: 'Start',
              placeholder: 'Choose a time',
            ),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(reads, 0);
    expect(html, contains('Loading Schedule'));
    expect(html, isNot(contains('private')));
    expect(html, contains('Choose a time'));
    expect(html, isNot(contains('Set time')));
  });

  testServer(
    'context triggers keep their content without exposing a closed menu',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.ArcaneContextMenu(
            id: 'file',
            trigger: const a.Text('Report'),
            items: [a.MenuItemAction(label: 'Rename', onSelect: () {})],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('id="file-trigger"'));
      expect(html, contains('aria-haspopup="menu"'));
      expect(html, contains('aria-expanded="false"'));
      expect(html, contains('tabindex="0"'));
      expect(html, contains('Report'));
      expect(html, isNot(contains('Rename')));
      expect(html, isNot(contains('<button')));
    },
  );

  testServer('Neon media and skeleton cards use the medium radius', (
    tester,
  ) async {
    final theme = a.ArcaneTheme(
      'Neon',
      columns: a.ArcaneTheme.grid,
      colors: a.Palette.fromSeed(const a.ThemeSeed(primary: 0xff006b80)),
      controls: const a.ControlConfig(buttonStyle: a.ButtonStyleId.neon),
      radii: const a.RadiusConfig.dense(),
    );
    tester.pumpComponent(
      ArcaneApp(
        child: a.Theme(
          data: theme,
          child: const a.ArcaneAspectRatio.video(
            child: a.ArcaneSkeletonCard(animate: false),
          ),
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    final ratio = RegExp(r'<div[^>]+aspect-ratio:[^>]+>').firstMatch(html)![0]!;
    expect(ratio, contains('overflow: hidden'));
    expect(ratio, contains('border-radius: 4.0px'));
    final card = RegExp(r'<div[^>]+padding: 24.0px[^>]+>')
        .firstMatch(html)![0]!;
    expect(card, contains('border-radius: 4.0px'));
  });

  testServer('skeletons remain decorative and separators expose orientation', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Column(
          children: [
            const a.ArcaneSkeletonCard(lines: 2, animate: false),
            const a.ArcaneSkeletonText(
              lines: 2,
              lineHeight: 12,
              animate: false,
            ),
            const a.ArcaneSeparator.vertical(height: 30, decorative: false),
            const a.ArcaneSeparator.withLabel(
              label: 'Review team',
              dashed: true,
            ),
            a.ArcaneSeparator.withIcon(icon: a.ArcaneIcon.calendarDays()),
            const a.ArcaneSeparator.bold(),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect('data-skeleton='.allMatches(html), hasLength(7));
    expect('aria-hidden="true" data-skeleton='.allMatches(html), hasLength(7));
    expect(html, isNot(contains('class="arcane-pulse"')));
    expect(html, contains('width: 70.0%'));
    expect(html, contains('width: 80.0%'));
    expect(html, contains('height: 12.0px'));
    expect('role="separator"'.allMatches(html), hasLength(3));
    expect(html, contains('aria-orientation="vertical"'));
    expect(html, contains('aria-label="Review team"'));
    expect(html, contains('aria-label="calendar days"'));
    expect(html, contains('repeating-linear-gradient'));
    expect(html, contains('data-separator="bold" role="none"'));
  });

  testServer('avatar SSR includes initials, image and one accessible name', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.Column(
          children: [
            const a.ArcaneAvatar.rounded(
              imageUrl: '/mira.png',
              initials: 'mc',
              label: 'Mira Chen',
              badge: a.ArcaneAvatarBadge.online(),
            ),
            a.ArcaneAvatar.square(
              initials: 'ar',
              label: 'Assign Alex',
              onTap: () {},
              badge: const a.ArcaneAvatarBadge.count(12),
            ),
            const a.ArcaneAvatarBadge.away(),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('data-avatar="rounded"'));
    expect(html, contains('aria-label="Mira Chen, Online"'));
    expect(html, contains('src="/mira.png"'));
    expect(html, matches(RegExp(r'<img [^>]*\balt(?:=""|\s|/?>)')));
    expect(html, contains('>MC</span>'));
    expect(html, contains('data-avatar-badge="topRight"'));
    expect(html, contains('aria-label="Assign Alex, 12"'));
    expect(html, contains('aria-label="Away"'));
    expect(html, isNot(contains('aria-label="Online"')));
  });

  testServer(
    'keycaps expose one shortcut and a spinner has no progress value',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneKbd.combo(['Control', 'Shift', 'P']),
              a.ArcaneLoadingSpinner(label: 'Saving draft', size: 32),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect('<kbd '.allMatches(html), hasLength(3));
      expect(html, contains('aria-label="Control + Shift + P"'));
      expect(html, contains('role="status"'));
      expect(html, contains('aria-label="Saving draft"'));
      expect(html, isNot(contains('aria-valuenow')));
    },
  );

  testServer(
    'server queues isolate reused IDs and wait for client presentation',
    (tester) async {
      final first = a.ToastManager(), second = a.ToastManager();
      first.show(
        const a.ToastData(id: 'hidden', message: 'Queued', duration: 1),
      );
      first.info('One', duration: 1);
      second.info('Two', duration: 1);
      tester.pumpComponent(
        ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneSonner(manager: first, maxVisible: 1),
              a.ArcaneSonner(
                manager: second,
                position: a.ToastPosition.topCenter,
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, isNot(contains('Queued')));
      expect(html, contains('One'));
      expect(html, contains('Two'));
      expect(html, contains('data-toast="topCenter"'));
      expect('data-toast-id="toast_0"'.allMatches(html), hasLength(2));
      expect(html, isNot(contains(' id="toast_')));
      await Future<void>.delayed(const Duration(milliseconds: 15));
      expect(first.toasts, hasLength(2));
      expect(second.toasts.single.message, 'Two');
    },
  );

  testServer('notification text is announced separately from its actions', (
    tester,
  ) async {
    tester.pumpComponent(
      ArcaneApp(
        child: a.ArcaneToast(
          message: 'Save failed',
          title: 'Project',
          variant: a.ToastVariant.error,
          position: a.ToastPosition.topCenter,
          action: a.ToastAction(label: 'Retry', onPressed: () {}),
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('data-toast="topCenter"'));
    expect(html, contains('role="alert"'));
    expect(html, contains('Save failed'));
    expect(html, contains('Dismiss Project'));
    expect(html, contains('Retry'));
  });

  testServer(
    'menus retain unique trigger IDs, roles and selection on the server',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Column(
            children: [
              for (final open in [true, false])
                a.ArcaneDropdownMenu(
                  initiallyOpen: open,
                  trigger: a.Button(label: open ? 'Actions' : 'Other'),
                  items: [
                    a.MenuItemCheckbox(
                      label: 'Pin',
                      checked: true,
                      onChanged: (_) {},
                    ),
                    const a.MenuItemRadio(
                      label: 'Grid',
                      group: 'layout',
                      value: 'grid',
                      selected: false,
                      disabled: true,
                    ),
                    a.MenuItemAction(
                      label: 'Help',
                      description: 'Read the guide',
                      onSelect: () {},
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      final ids = RegExp(r'id="(arcane-group-\d+)-trigger"')
          .allMatches(html)
          .map((match) => match[1]!)
          .toList();
      expect(ids, ['arcane-group-0', 'arcane-group-1']);
      expect(html, contains('aria-controls="${ids.first}"'));
      expect(html, contains('aria-labelledby="${ids.first}-trigger"'));
      expect(html, contains('aria-expanded="false"'));
      expect(html, isNot(contains('aria-controls="${ids.last}"')));
      expect('role="menu"'.allMatches(html), hasLength(1));
      final checkbox = RegExp(r'<button[^>]*role="menuitemcheckbox"[^>]*>')
          .firstMatch(html)![0]!;
      expect(checkbox, contains('aria-checked="true"'));
      final radio = RegExp(r'<button[^>]*role="menuitemradio"[^>]*>')
          .firstMatch(html)![0]!;
      expect(radio, contains('aria-checked="false"'));
      expect(radio, contains('disabled'));
      expect(html, contains('aria-describedby="${ids.first}-hint-2"'));
    },
  );

  testServer('a disabled group renders its legend before controls', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.ArcaneFieldSet(
          disabled: true,
          children: [
            a.ArcaneFieldLegend(
              'Contact details',
              variant: a.FieldLegendVariant.label,
            ),
            a.TextInput(label: 'Email'),
            a.ArcaneFieldSeparator(text: 'or'),
            a.TextInput(label: 'Phone'),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(
      html,
      matches(
        RegExp(
          r'<fieldset[^>]*disabled[^>]*>\s*<legend[^>]*>Contact details</legend>',
        ),
      ),
    );
    expect(html, contains('>or<'));
    expect(
      html.indexOf('</fieldset>'),
      greaterThan(html.lastIndexOf('<input')),
    );
  });

  testServer('labels, errors, descriptions and field state reach controls', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.ArcaneFormField(
              controlId: 'title',
              orientation: a.FieldOrientation.responsive,
              children: [
                a.ArcaneFieldLabel('Name', required: true),
                a.ArcaneFieldContent(
                  children: [
                    a.TextInput(),
                    a.ArcaneFieldDescription('Write a name'),
                    a.ArcaneFieldError.list([
                      'Missing name',
                      'Missing name',
                      '',
                      'Too short',
                    ]),
                  ],
                ),
              ],
            ),
            a.ArcaneFormField(
              controlId: 'priority',
              disabled: true,
              children: [
                a.ArcaneFieldLabel('Priority'),
                a.ArcaneSelect(
                  options: [a.ArcaneSelectOption(label: 'Low', value: 'low')],
                ),
                a.ArcaneFieldError(''),
              ],
            ),
            a.ArcaneAlert.error(
              title: 'Action needed',
              message: 'Try again',
              dismissible: true,
            ),
            a.ArcaneStatusBadge.success('Ready'),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body;
    expect(html, contains('for="title"'));
    final input = RegExp(r'<input[^>]*>').firstMatch(html)![0]!;
    expect(input, contains('id="title"'));
    expect(input, contains('aria-describedby="title-description title-error"'));
    expect(input, contains('aria-invalid="true"'));
    expect(input, contains('required'));
    expect(html, contains('id="title-description"'));
    expect(html, contains('id="title-error"'));
    expect(html, contains('<li>Missing name</li><li>Too short</li>'));
    expect(html, isNot(contains('<select')));
    final select = RegExp(r'<button[^>]*data-select-trigger[^>]*>')
        .firstMatch(html)![0]!;
    expect(select, contains('role="combobox"'));
    expect(select, contains('id="priority"'));
    expect(select, contains('disabled'));
    expect(select, isNot(contains('aria-invalid')));
    expect(html, isNot(contains('priority-error')));
    expect('role="alert"'.allMatches(html), hasLength(2));
    expect(html, contains('Dismiss Action needed'));
    expect(html, contains('data-badge="status"'));
  });

  testServer(
    'named tabs, scroll areas, search and virtual bounds are rendered on the server',
    (tester) async {
      tester.pumpComponent(
        ArcaneApp(
          child: a.Column(
            children: [
              const a.ArcaneTabs(
                label: 'Tasks',
                tabs: [
                  a.ArcaneTabItem(
                    label: 'Disabled',
                    disabled: true,
                    content: a.Text('Unavailable content'),
                  ),
                  a.ArcaneTabItem(
                    label: 'Current',
                    content: a.Text('Active content'),
                  ),
                ],
              ),
              const a.Search(
                label: 'Search tasks',
                autofocus: true,
                value: 'Idea',
                showDropdown: true,
                results: [a.SearchResult(title: 'Item', subtitle: 'Draft')],
              ),
              const a.ArcaneRadio(
                selected: true,
                label: 'Selected',
                disabled: true,
              ),
              const a.ArcaneScrollArea.horizontal(
                width: 240,
                label: 'Schedule',
                child: a.Text('Week'),
              ),
              a.ArcaneVirtualScroll<int>(
                items: List.generate(5000, (i) => i),
                height: 80,
                overscan: 1,
                itemHeight: 40,
                itemBuilder: (_, n, _) => a.Text('Entry $n'),
              ),
            ],
          ),
        ),
      );
      final html = (await tester.request('/')).body;
      expect(html, contains('role="tablist"'));
      expect(html, contains('aria-selected="true"'));
      expect(html, contains('role="tabpanel"'));
      expect(html, contains('Active content'));
      expect(html, isNot(contains('Unavailable content')));
      expect(html, contains('aria-label="Schedule"'));
      expect(html, contains('autofocus'));
      expect(html, contains('Item - Draft'));
      expect(html, contains('type="radio"'));
      expect('role="listitem"'.allMatches(html), hasLength(3));
      expect(html, contains('aria-setsize="5000"'));
      expect(html, isNot(contains('Entry 3')));
    },
  );

  testServer('wrap alignment, gap precedence and tight flex survive SSR', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Row(
          gapSize: a.Gap.lg,
          spacing: 3,
          children: [
            a.Flexible(
              fit: a.FlexFit.tight,
              flex: 2,
              child: a.Wrap(
                reverse: true,
                alignment: a.WrapAlignment.spaceAround,
                runAlignment: a.WrapAlignment.spaceEvenly,
                crossAxisAlignment: a.WrapCrossAlignment.end,
                children: [
                  a.Container(
                    color: a.Color(0x80112233),
                    alignment: a.Alignment.bottomLeft,
                    child: a.Text('Left'),
                  ),
                ],
              ),
            ),
            a.Flexible(flex: 0, child: a.Text('Fixed')),
          ],
        ),
      ),
    );
    final html = (await tester.request('/')).body
        .replaceAll(RegExp(r'\s+'), '');
    for (final rule in [
      'gap:24.0px',
      'flex:210%',
      'flex:00auto',
      'flex-direction:row-reverse',
      'justify-content:space-around',
      'align-content:space-evenly',
      'align-items:flex-end',
      'background:#11223380',
      'justify-items:start',
    ]) {
      expect(html, contains(rule));
    }
  });
  testServer('controlled slider defaults and collapsed sidebar survive SSR', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.ArcaneSidebar.controlled(
              isCollapsed: true,
              children: [
                a.ArcaneSidebarCollapsed(children: [a.Text('Compact tools')]),
                a.ArcaneSidebarExpanded(children: [a.Text('Full tools')]),
              ],
            ),
            a.ArcaneSlider.controlled(
              id: 'period',
              isRange: true,
              min: 3,
              max: 9,
              label: 'Period',
            ),
            a.ArcaneSlider.controlled(min: 4, max: 9, label: 'Units'),
          ],
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, contains('Compact tools'));
    expect(body, isNot(contains('Full tools')));
    expect(body, contains('Expand sidebar'));
    expect(body, contains('id="period-min"'));
    expect(body, contains('id="period-max"'));
    expect(body, contains('3 – 9'));
    expect(body, contains('aria-valuetext="4"'));
  });
  testServer(
    'owned floating content links the anchor and preserves pointer routing',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneHoverCard.controlled(
                id: 'hint',
                trigger: a.Text('Help'),
                textContent: 'Current help',
                isOpen: true,
                passThrough: true,
              ),
              a.ArcaneHoverCard.controlled(
                id: 'closed',
                trigger: a.Button(label: 'Review'),
                textContent: 'Private draft',
                triggerType: a.FloatingTrigger.click,
                isOpen: false,
              ),
            ],
          ),
        ),
      );
      final body = (await tester.request('/')).body;
      expect(body, contains('aria-describedby="hint"'));
      expect(body, contains('id="hint"'));
      expect(body, contains('role="tooltip"'));
      expect(body, contains('Current help'));
      expect(body, contains('data-arcane-pass-through'));
      expect(body, contains('aria-expanded="false"'));
      expect(body, isNot(contains('Private draft')));
    },
  );

  testServer('range controls and busy indicators expose meaningful values', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Column(
          children: [
            a.ArcaneSlider.range(
              minValue: 2,
              maxValue: 8,
              label: 'Hours',
              step: 1,
            ),
            a.ArcaneSlider.primary(value: 30, ariaValueText: 'Half an hour'),
            a.ArcaneCircularProgress(label: 'Quota', value: 1.2),
            a.ArcaneProgressBar(
              value: 0,
              indeterminate: true,
              label: 'Loading',
            ),
          ],
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, contains('aria-label="Hours minimum"'));
    expect(body, contains('aria-label="Hours maximum"'));
    expect(body, contains('aria-valuetext="Half an hour"'));
    expect(body, contains('aria-valuenow="100"'));
    expect(body, contains('aria-busy="true"'));
    expect('aria-valuenow'.allMatches(body), hasLength(1));
  });

  testServer(
    'radio input names isolate groups and preserve active and disabled choices',
    (tester) async {
      const choices = [
        a.RadioOption(value: 4, label: 'One'),
        a.RadioOption(value: 9, label: 'Two', disabled: true),
      ];
      tester.pumpComponent(
        ArcaneApp(
          child: a.Column(
            children: [
              a.ArcaneRadioGroup(
                options: choices,
                value: 4,
                label: 'First',
                required: true,
                onChanged: (_) {},
              ),
              a.ArcaneRadioGroup(
                options: choices,
                value: 4,
                label: 'Second',
                onChanged: (_) {},
              ),
            ],
          ),
        ),
      );
      final body = (await tester.request('/')).body;
      expect('type="radio"'.allMatches(body), hasLength(4));
      expect('name="arcane-group-0"'.allMatches(body), hasLength(2));
      expect('name="arcane-group-1"'.allMatches(body), hasLength(2));
      expect('checked'.allMatches(body), hasLength(2));
      expect('disabled'.allMatches(body), hasLength(2));
      expect(body, contains('aria-required="true"'));
    },
  );

  testServer('icons are decorative and their button is named', (tester) async {
    final glyph = a.ArcaneIcon.arrowRight(size: a.IconSize.sm);
    tester.pumpComponent(
      ArcaneApp(
        child: a.Button(
          label: 'Continue',
          icon: glyph,
          iconPosition: a.ButtonIconPosition.trailing,
        ),
      ),
    );
    final body = (await tester.request('/')).body;
    expect(body, contains('aria-label="Continue"'));
    expect(body, contains('aria-hidden="true"'));
    expect(body, contains('ArcaneLucide'));
    expect(
      body.indexOf(glyph.character),
      greaterThan(body.indexOf('Continue')),
    );
  });

  testServer(
    'renders typed fields and multiline content without password defaults',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.TextArea(
                label: 'Review',
                rows: 3,
                value: 'One\n  Two & <three>',
              ),
              a.TextInput(label: 'Contact', type: a.TextInputType.email),
              a.TextInput(
                label: 'Secret',
                type: a.TextInputType.password,
                value: 'omit-from-markup',
              ),
            ],
          ),
        ),
      );
      final body = (await tester.request('/')).body;
      expect(body, contains('rows="3"'));
      expect(body, contains('One&#10;  Two &amp; &lt;three&gt;'));
      expect(body, contains('type="email"'));
      expect(body, contains('type="password"'));
      expect(body, isNot(contains('omit-from-markup')));
    },
  );
  testServer(
    'preformatted art exposes a label, meter values and decorative glyphs',
    (tester) async {
      tester.pumpComponent(
        const ArcaneApp(
          child: a.Column(
            children: [
              a.AsciiHeading('ARC'),
              a.AsciiRadialMeter(.62, label: 'Wave amplitude'),
              a.AsciiDivider(),
            ],
          ),
        ),
      );
      final body = (await tester.request('/')).body;
      expect(body, contains('aria-label="ARC"'));
      expect(body, contains('role="meter"'));
      expect(body, contains('aria-valuenow="62"'));
      final meter = RegExp(r'<pre[^>]*role="meter"[^>]*>').firstMatch(body);
      expect(meter?.group(0), contains('tabindex="0"'));
      expect(
        body,
        isNot(matches(RegExp(r'<pre[^>]*aria-hidden="true"[^>]*tabindex'))),
      );
      expect(body, contains('aria-hidden="true"'));
    },
  );
  testServer('typed typography keeps semantic HTML and styling', (
    tester,
  ) async {
    tester.pumpComponent(
      const ArcaneApp(
        child: a.Theme(
          data: a.ArcaneTheme.shadcn,
          child: a.Column(
            children: [
              a.Text.pageTitle('Chapters'),
              a.Text.heading2('Overview'),
              a.Text.code('dart test'),
              a.Text(
                'body',
                transform: a.TextTransform.uppercase,
                style: a.TextStyle(color: a.Color(0xff334455)),
              ),
              a.RichText(
                children: [
                  a.TextSpan('One'),
                  a.TextSpan('Two', weight: a.FontWeight.bold),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    final doc = (await tester.request('/')).body;
    for (final tag in ['h1', 'h3', 'code']) {
      expect(doc, contains('<$tag'));
    }
    expect(doc, contains('#334455ff'));
    expect(doc, contains('BODY'));
    expect(doc, contains('One'));
    expect(doc, contains('Two'));
  });
  testServer('SSR includes the shared screen and a single named input', (
    tester,
  ) async {
    tester.pumpComponent(const Screen());
    final response = await tester.request('/');
    expect(response.statusCode, 200);
    expect(response.body, contains('Work queue'));
    expect(response.body, contains('Loading work queue'));
    expect(response.body, isNot(contains('Reverse order')));
    expect(response.body, isNot(contains('Retry loading queue')));
    expect('name="project"'.allMatches(response.body), hasLength(1));
    expect(response.body, contains('@container'));
    expect(response.body, contains('<button'));
  });
}
