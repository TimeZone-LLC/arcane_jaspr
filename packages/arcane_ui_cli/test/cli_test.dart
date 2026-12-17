import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/file_system/overlay_file_system.dart';
import 'package:analyzer/file_system/physical_file_system.dart';
import 'package:arcane_ui_cli/arcane_ui_cli.dart';
import 'package:arcane_ui_cli/src/boundaries.dart';
import 'package:arcane_ui_cli/src/inventory.dart';
import 'package:arcane_ui_cli/src/migration.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

// Compile and instantiate real inputs on both sides of a migration. Looking
// only at the destination can hide a fixture that never worked in Jaspr.
Future<void> migrateRendererSample(String root, File file) async {
  final before = await runSample(root, file);
  await migrate(root, file, write: true);
  expect(await runSample('$root/packages/arcane_ui', file), before);
}

Future<String> runSample(String project, File file) async {
  final result = await Process.run(Platform.resolvedExecutable, [
    '--enable-asserts',
    '--packages=$project/.dart_tool/package_config.json',
    file.path,
  ]);
  expect(result.exitCode, 0, reason: result.stderr.toString());
  return result.stdout.toString();
}

// Resolve actual calls so local lookalikes, comments and type annotations
// cannot accidentally cover a new renderer conversion.
class _RendererCalls extends RecursiveAstVisitor<void> {
  final calls = <String>{};

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final constructor = node.constructorName.element;
    if (constructor != null) {
      final type = constructor.enclosingElement.name;
      final name = constructor.name;
      final uri = constructor.library.uri.toString();
      if (uri.startsWith('package:arcane_jaspr/core/props/') &&
          type != null &&
          type.endsWith('Props')) {
        final symbol = name == 'new' ? '$type()' : '$type.$name()';
        if (rendererWidget(symbol, uri) != null) calls.add(symbol);
      }
    }
    super.visitInstanceCreationExpression(node);
  }
}

Future<void> checkRendererCoverage(List<String> samples) async {
  final root = await frameworkRoot();
  final lib = p.join(root, 'lib');
  final entry = p.join(lib, 'arcane_jaspr.dart');
  final fs = OverlayResourceProvider(PhysicalResourceProvider.INSTANCE);
  final paths = <String>[];
  for (final (i, source) in samples.indexed) {
    final path = p.join(lib, 'migration_example_$i.dart');
    fs.setOverlay(path, content: source, modificationStamp: 1);
    paths.add(path);
  }
  final analysis = AnalysisContextCollection(
    includedPaths: [lib],
    resourceProvider: fs,
  );
  try {
    final session = analysis.contextFor(entry).currentSession;
    final library =
        await session.getResolvedLibrary(entry) as ResolvedLibraryResult;
    final expected = <String>{};
    for (final type
        in library.element.exportNamespace.definedNames2.values
            .whereType<ClassElement>()) {
      final name = type.name;
      if (name == null || !name.endsWith('Props')) continue;
      for (final ctor in type.constructors.where((c) => c.isPublic)) {
        final call = ctor.name == 'new' ? '$name()' : '$name.${ctor.name}()';
        if (rendererWidget(call, type.library.uri.toString()) != null) {
          expected.add(call);
        }
      }
    }
    expect(expected, isNotEmpty);
    final examples = _RendererCalls();
    for (final path in paths) {
      final result = await session.getResolvedUnit(path) as ResolvedUnitResult;
      result.unit.accept(examples);
    }
    expect(
      expected.difference(examples.calls),
      isEmpty,
      reason: 'Add a rendererTest for each automatic constructor conversion.',
    );
    expect(
      examples.calls.difference(expected),
      isEmpty,
      reason: 'Successful examples must use supported renderer inputs.',
    );
  } finally {
    await analysis.dispose();
  }
}

void main() {
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('arcane_cli_'));
  tearDown(() => folder.deleteSync(recursive: true));
  final samples = <String>[];
  void rendererTest(
    String name,
    String source,
    Future<void> Function(String root, File file, String source) check,
  ) {
    samples.add(source);
    test(name, () async {
      final root = await frameworkRoot();
      final file = File(p.join(folder.path, 'sample.dart'))
        ..writeAsStringSync(source);
      await migrateRendererSample(root, file);
      await check(root, file, source);
    }, timeout: const Timeout(Duration(minutes: 2)));
  }

  test(
    'renderer inputs cover every automatic constructor mapping',
    () => checkRendererCoverage(samples),
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('component aliases migrate typed lists, callbacks and constructor references', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'aliases.dart'))
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show AInlineHeroBanner, ATopAnnouncementBar, AToast, ResizablePanel, SelectInput, Text;
const a.AInlineHeroBanner hero=a.AInlineHeroBanner(message:'Hero');
const a.ATopAnnouncementBar bar=a.ATopAnnouncementBar(message:'Bar');
const a.AToast toast=a.AToast(message:'Saved');
const panels=<a.ResizablePanel>[a.ResizablePanel(child:a.Text('Main'))];
class AToast { const AToast(); }
void main() {
  // a.AToast remains a comment
  const local = AToast();
  final make = a.AToast.new;
  final values = <String>[];
  final a.SelectInput select=a.SelectInput(options:[],label:'Topic',onChanged:values.add);
  select.onChanged!('Draft');
  print([hero.message,bar.message,toast.message,toast.duration,panels.first.collapsible,
    select.label,select.fullWidth,values,make(message:'Copy').message,local.runtimeType,'a.AToast']);
}
""");
    await migrateRendererSample(root, file);
    final result = file.readAsStringSync();
    expect(
      result,
      contains(
        'as a show ArcaneInlineHeroBanner, ArcaneTopAnnouncementBar, ArcaneToast, ResizablePanelData, ArcaneSelect, Text;',
      ),
    );
    expect(result, contains('a.ArcaneToast.new'));
    expect(result, contains('<a.ResizablePanelData>[a.ResizablePanelData('));
    expect(result, contains('const local = AToast();'));
    expect(result, contains('// a.AToast remains a comment'));
    expect(result, contains("'a.AToast'"));
    await migrate(root, file, write: true);
    expect(file.readAsStringSync(), result);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('component aliases preserve canonical imports and hide lists', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'imports.dart'))
      ..writeAsStringSync("""
import 'package:arcane_jaspr/component/dialog/toast.dart' show ArcaneToast, /* retained */ AToast;
import 'package:arcane_jaspr/arcane_jaspr.dart' as a hide AToast, Text, SelectInput;
import 'package:arcane_jaspr/component/input/text_input.dart' as b hide SelectInput;
void main() {
  const AToast first = ArcaneToast(message:'Saved');
  const second = a.ArcaneToast(message:'Draft');
  const third = b.ArcaneSelect(options:[],label:'Topic');
  print([first.message,second.message,third.label]);
}
""");
    await migrateRendererSample(root, file);
    final result = file.readAsStringSync();
    expect(result, contains('/* retained */'));
    expect(result, contains('const ArcaneToast first'));
    expect(result, matches(RegExp(r'as a hide\s+Text\s*;')));
    expect(result, matches(RegExp(r'as b\s*;')));
    expect(result, isNot(contains('AToast')));
    expect(result, isNot(contains('SelectInput')));
    expect(result, isNot(contains('show ArcaneToast,')));
  }, timeout: const Timeout(Duration(minutes: 2)));

  for (final (target, body) in [
    (
      'ArcaneCommand',
      """
class ArcaneCommand {
  const ArcaneCommand.controlled({required bool isOpen, required List groups, List filteredItems = const []});
}
const view = CommandProps(isOpen:true,groups:[]);
""",
    ),
    (
      'CommandItem',
      """
class CommandItem { const CommandItem({required String label}); }
const items = [CommandItemProps(label:'Open')];
""",
    ),
    (
      'CalendarMode',
      """
enum CalendarMode { single }
const mode = CalendarModeVariant.single;
""",
    ),
    (
      'ArcaneSlider',
      """
class ArcaneSlider {}
SliderProps? selection;
""",
    ),
  ]) {
    test(
      'renderer migration rejects a shadowed $target without writing',
      () async {
        final root = await frameworkRoot();
        final file = File(p.join(folder.path, 'review.dart'));
        final source = "import 'package:arcane_jaspr/arcane_jaspr.dart'; $body";
        file.writeAsStringSync(source);
        await expectLater(
          migrate(root, file, write: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'hint',
              contains('resolve $target from arcane_ui'),
            ),
          ),
        );
        expect(file.readAsStringSync(), source);
      },
      timeout: const Timeout(Duration(minutes: 2)),
    );
  }

  test('component aliases reject shadowed targets and unsupported web features without writes', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'review.dart'));
    for (final body in [
      "class ArcaneToast { const ArcaneToast({required String message}); } const x=AToast(message:'Saved');",
      "const x=AToast(message:'Saved',styles:null);",
      "const x=SelectInput(options:[],decoration:null);",
      "final x=AToast.container();",
    ]) {
      final source = "import 'package:arcane_jaspr/arcane_jaspr.dart'; $body";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
        reason: body,
      );
      expect(file.readAsStringSync(), source);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'image cards migrate every fit with its original CSS fallback',
    () async {
      final root = await frameworkRoot();
      final file = File(p.join(folder.path, 'fits.dart'))
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' show ArcaneImageCard, BoxFit;
void main() {
  for (final fit in BoxFit.values) {
    final card = ArcaneImageCard(imageUrl: 'lake.png', fit: fit);
    print([card.fit.index, card.fit.name, card.fit.css]);
  }
  print(const ArcaneImageCard(imageUrl: 'lake.png').fit.name);
}
""");
      await migrateRendererSample(root, file);
      expect(
        file.readAsStringSync(),
        contains('package:arcane_ui/arcane_ui.dart'),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'flex styles migrate with the original axis, gap and alignment precedence',
    () async {
      final root = await frameworkRoot();
      final file = File(p.join(folder.path, 'layout.dart'))
        ..writeAsStringSync("""
import 'package:arcane_jaspr/component/layout/flow.dart' as ui show Row, Column;
import 'package:arcane_jaspr/util/arcane.dart' show MainAxisAlignment, CrossAxisAlignment, MainAxisSize;
import 'package:arcane_jaspr/util/style_types/arcane_style_data.dart' show ArcaneStyleData;
import 'package:arcane_jaspr/util/style_types/layout.dart' as l show AlignItems, JustifyContent, FlexDirection;
import 'package:arcane_jaspr/util/style_types/spacing.dart' show Gap;
void main() {
  const base = ArcaneStyleData(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, rowGap: Gap.none);
  for (final direction in l.FlexDirection.values) {
    for (final align in l.AlignItems.values) {
      for (final justify in l.JustifyContent.values) {
        final style = base.merge(ArcaneStyleData.spaced).copyWith(flexDirection: direction, alignItems: align, justifyContent: justify, columnGap: Gap.xs);
        final row = ui.Row(style: style);
        print([direction.name, align.name, justify.name, row.style!.toMap()]);
      }
    }
  }
  print(const ui.Column(crossAxisAlignment:CrossAxisAlignment.baseline).crossAxisAlignment.css);
  print([for(final size in MainAxisSize.values) size.css, for(final gap in Gap.values) gap.css]);
}
""");
      await migrateRendererSample(root, file);
      expect(file.readAsStringSync(), isNot(contains('package:arcane_jaspr/')));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('flex styles leave unsupported raw CSS untouched', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'layout.dart'));
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const row = Row(style: ArcaneStyleData(gapCustom: 'var(--space)'));
""";
    file.writeAsStringSync(source);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), source);
  }, timeout: const Timeout(Duration(minutes: 2)));
  test(
    'theme providers migrate scoped defaults, variants and nullable builders',
    () async {
      final root = await frameworkRoot();
      final file = File(p.join(folder.path, 'scopes.dart'))
        ..writeAsStringSync("""
import 'package:arcane_jaspr/core/theme_provider.dart' as p show ArcaneThemeProvider, Brightness, ThemeMode;
import 'package:arcane_jaspr/arcane_jaspr.dart' show Text, NullableIndexedWidgetBuilder;
import 'package:arcane_jaspr_shadcn/arcane_jaspr_shadcn.dart' as s;
import 'package:arcane_jaspr_neon/arcane_jaspr_neon.dart';
import 'package:arcane_jaspr_neubrutalism/arcane_jaspr_neubrutalism.dart' as n;
import 'package:arcane_jaspr_win95/arcane_jaspr_win95.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' as art show AsciiStylesheet;
class ArcaneThemeProvider {
  final String stylesheet;
  const ArcaneThemeProvider({required this.stylesheet});
}
void main(){
  const child=Text('Hello');
  const providers=[
    p.ArcaneThemeProvider(stylesheet:s.ShadcnStylesheet(),child:child),
    p.ArcaneThemeProvider(brightness:p.Brightness.light,stylesheet:NeonStylesheet(),child:child),
    p.ArcaneThemeProvider(stylesheet:n.NeubrutalismStylesheet(),child:child),
    p.ArcaneThemeProvider(stylesheet:n.NeubrutalismStylesheet(variant:n.NeubrutalismVariant.neuComic),child:child),
    p.ArcaneThemeProvider(stylesheet:Win95Stylesheet(),child:child),
    p.ArcaneThemeProvider(stylesheet:art.AsciiStylesheet(),child:child),
  ];
  const local=ArcaneThemeProvider(stylesheet:'private');
  bool accepts(NullableIndexedWidgetBuilder? builder)=>builder!=null;
  print([for (final provider in providers) provider.brightness.name,p.ThemeMode.system.name,local.stylesheet,accepts((context,i)=>i==0?child:null)]);
}
""");
      await migrateRendererSample(root, file);
      final updated = file.readAsStringSync();
      for (final name in [
        'shadcn',
        'neon',
        'neubrutalism',
        'neuComic',
        'win95',
      ]) {
        expect(updated, contains('theme:.$name'));
      }
      expect(updated, contains('as art show ArcaneTheme;'));
      expect(updated, contains('theme:art.ArcaneTheme.ascii'));
      expect(updated, contains("stylesheet:'private'"));
      await migrate(root, file, write: true);
      expect(file.readAsStringSync(), updated);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('theme providers reject unknown styles and keep CSS in the web host', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'web.dart'));
    for (final (declaration, hint) in [
      (
        "final value=ArcaneThemeProvider(stylesheet:ShadcnStylesheet(theme:ShadcnTheme.midnight),child:Text('x'));",
        'typed theme tokens',
      ),
      (
        "final value=ArcaneThemeProvider(stylesheet:custom, child:Text('x'));",
        'typed theme tokens',
      ),
      ("Object value(BuildContext context)=>context.renderers;", 'web host'),
      ("final value=arcaneSidebarComponentStyles;", 'web host'),
    ]) {
      final source =
          "import 'package:arcane_jaspr/arcane_jaspr.dart';\nimport 'package:arcane_jaspr_shadcn/arcane_jaspr_shadcn.dart';\n$declaration";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'guidance',
            contains(hint),
          ),
        ),
      );
      expect(file.readAsStringSync(), source);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  test(
    'reading time and duration extensions migrate with selective imports',
    () async {
      final root = await frameworkRoot();
      final file = File(p.join(folder.path, 'reading.dart'))
        ..writeAsStringSync("""
import 'package:arcane_jaspr/util/content/reading_time.dart' show ReadingTimeExtension, ReadingTimeResult, calculateReadingTime;
import 'package:arcane_jaspr/arcane_jaspr.dart' show DurationExtension;
void main(){
  const content='Review the notes';
  final ReadingTimeResult estimate=content.readingTimeWithSpeed(2);
  print([estimate.wordCount,estimate.minutes,estimate.text,content.readingTime,calculateReadingTime(content),250.ms,3.seconds]);
}
""");
      await migrateRendererSample(root, file);
      final updated = file.readAsStringSync();
      expect(updated, contains("arcane_ui.dart' show ReadingTimeExtension"));
      expect(updated, contains("arcane_ui.dart' show DurationExtension"));
      await migrate(root, file, write: true);
      expect(file.readAsStringSync(), updated);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('Minimalism migration preserves selective imports and motion', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'notes.dart'))
      ..writeAsStringSync("""
import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart' as m show MinimalismText, MinimalismTextMotion, MinimalismOrbit, MinimalismReveal, MinimalismDatum;
void main() {
  const heading=m.MinimalismText('Release',cursor:true,motion:m.MinimalismTextMotion.typewriter);
  const row=m.MinimalismDatum(label:'Version',value:'3');
  const orbit=m.MinimalismOrbit(children:[row, heading]);
  const reveal=m.MinimalismReveal(child:orbit);
  print([heading.text,heading.cursor,heading.motion.name,heading.duration,row.label,row.value,orbit.children.length,orbit.duration,reveal.duration]);
}
""");
    Future<String> run(String package) async {
      final result = await Process.run(Platform.resolvedExecutable, [
        '--packages=$root/packages/$package/.dart_tool/package_config.json',
        file.path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return result.stdout.toString();
    }

    final before = await run('arcane_jaspr_minimalism');
    await migrate(root, file, write: true);
    expect(
      file.readAsStringSync(),
      contains("package:arcane_ui/arcane_ui.dart' as m show MinimalismText"),
    );
    expect(await run('arcane_ui'), before);
  }, timeout: const Timeout(Duration(minutes: 2)));

  test('Minimalism migration leaves web classes and stylesheets untouched', () async {
    final root = await frameworkRoot();
    final file = File(p.join(folder.path, 'notes.dart'));
    for (final value in [
      "MinimalismText('V',classes:'title')",
      "MinimalismStylesheet()",
    ]) {
      final source =
          "import 'package:arcane_jaspr_minimalism/arcane_jaspr_minimalism.dart';\nfinal view=$value;";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'hint',
            contains('MinimalismStylesheet and CSS classes'),
          ),
        ),
      );
      expect(file.readAsStringSync(), source);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));

  rendererTest(
    'expanding cards preserve selective imports, action order and locks',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show FlexiCardItem, FlexiCardsProps, FlexiCardsSimpleProps, ArcaneIcon, Text;
void main() {
  var calls=0;
  final items=<a.FlexiCardItem>[
    a.FlexiCardItem(icon:a.ArcaneIcon.save(),shortText:'Save',longText:'Keep a draft',header:a.Text('Draft'),onTap:()=>calls++),
    a.FlexiCardItem(icon:a.ArcaneIcon.house(),shortText:'Home',longText:'Open home',footer:a.Text('Back'),href:'/home'),
  ];
  final a.FlexiCardsProps group=a.FlexiCardsProps(items:items,expandedFlex:3,scaleHeight:true,heightScaleFactor:1.1,gap:'12.5px',minCardWidth:'180px',transitionDuration:220,widthPreLock:'210px',widthPostLock:'280px',heightPreLock:null,heightPostLock:'260px');
  final a.FlexiCardsSimpleProps simple=a.FlexiCardsSimpleProps(items:items,gap:'1.5rem');
  const empty=a.FlexiCardsSimpleProps(items:[],gap:'0');
  group.items.first.onTap!();
  print([group.items.first.shortText,group.items.last.longText,group.items.last.href,simple.items.length,empty.items.length,calls,group.expandedFlex,group.transitionDuration,group.scaleHeight]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final part in [
        'a.ArcaneFlexiCards group',
        'a.ArcaneFlexiCardsSimple simple',
        'gap:12.5',
        'gap:24.0',
        'gap:0.0',
        'minCardWidth:180.0',
        'widthPreLock:210.0',
        'widthPostLock:280.0',
        'heightPostLock:260.0',
        'heightPreLock:null',
      ]) {
        expect(result, contains(part));
      }
    },
  );

  rendererTest(
    'specifications and counter groups retain typed values and layout',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show SpecRowProps, SlotCounterProps, SlotCounterCardProps, SlotCounterRowProps;
void main() {
  const a.SpecRowProps spec = a.SpecRowProps(label:'Storage', value:'8 GB', highlight:true, fontSize:'15px', labelColor:'#123');
  final updated = spec.copyWith(value:'16 GB', valueColor:'#456');
  const a.SlotCounterProps counter = a.SlotCounterProps(fixedValue:8, label:'Storage');
  const a.SlotCounterCardProps card = a.SlotCounterCardProps(counter:counter, padding:'12.5px', showBorder:true);
  const a.SlotCounterRowProps row = a.SlotCounterRowProps(
    counters:<a.SlotCounterProps>[counter, a.SlotCounterProps(fixedValue:7)],
    wrap:false, gap:'0', justifyContent:'space-between');
  const empty = a.SlotCounterRowProps(counters:[]);
  print([updated.label, updated.value, updated.highlight, card.counter.fixedValue, card.showBorder, card.showBackground, row.wrap, row.counters.last.fixedValue, empty.counters.length]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final part in [
        'a.ArcaneSpecRow spec',
        'a.ArcaneSlotCounterCard card',
        'a.ArcaneSlotCounterRow row',
        'counters:<a.ArcaneSlotCounter>',
        'padding:12.5',
        'gap:0.0',
        'justifyContent:.spaceBetween',
        'labelColor:const .new(0xff112233)',
        'valueColor:const .new(0xff445566)',
        'fontSize:15.0',
      ]) {
        expect(result, contains(part));
      }
    },
  );

  rendererTest(
    'checklist and feature rows preserve markers, status and typed styles',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show CheckStyle, CheckItemProps, CheckListProps, FeatureRowProps;
void main() {
  const ui.CheckItemProps item = ui.CheckItemProps(text:'One', icon:ui.CheckStyle.arrow, iconColor:'#123', gap:'0');
  const list = ui.CheckListProps(items:['One', 'Two'], icon:ui.CheckStyle.star,
    fontSize:'15px', listGap:'12.5px', itemGap:'8px', alignItems:'flex-end', textColor:'#12345678');
  const ui.FeatureRowProps row = ui.FeatureRowProps(feature:'Export', includedColor:'#145', excludedColor:null, iconSize:'18px');
  final copy = row.copyWith(included:false, tooltip:'Available on Pro', circularIcon:false, excludedColor:'#5c5c5c');
  print([item.icon.name, list.items, list.icon.name, copy.feature, copy.included, copy.tooltip, copy.circularIcon, copy.strikethrough]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final part in [
        'ui.ArcaneCheckItem item',
        'ui.ArcaneCheckList(',
        'ui.ArcaneFeatureRow row',
        'iconColor:const .new(0xff112233)',
        'gap:0.0',
        'alignItems:.end',
        'textColor:const .new(0x78123456)',
        'listGap:12.5',
        'fontSize:15.0',
        'iconSize:18.0',
        'excludedColor:const .new(0xff5c5c5c)',
      ]) {
        expect(result, contains(part));
      }
    },
  );

  rendererTest(
    'default renderer inputs preserve layout defaults and typed values',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class CenterProps { const CenterProps(); }
const local = CenterProps();
final samples = [
  a.AccordionItemProps(title:'Details'),
  a.ArcaneScaffoldProps(body:a.Text('Body')),
  a.AspectRatioProps(ratio:1,child:a.Text('Image')),
  a.BreadcrumbItemProps(label:'Overview'),
  a.ButtonGroupProps(children:[]),
  a.ButtonPanelProps(children:[]),
  a.CenterProps(child:a.Text('Middle')),
  a.ChartPointProps(label:'Sales',value:70),
  a.ColumnProps(children:[],gap:8),
  a.ColumnProps(children:[],crossAxisAlignment:a.CrossAxisAlignment.start),
  a.CommandGroupProps(items:[a.CommandItemProps(label:'List')]),
  a.DisclosureItemProps(summary:a.Text('Summary'),content:a.Text('Notes')),
  a.ExpandedProps(child:a.Text('Full')),
  a.FormProps(children:[],showActions:false),
  a.FormSectionProps(children:[]),
  a.GapProps(6),
  a.GutterProps(),
  a.IconCardProps(title:'Save',icon:a.ArcaneIcon.save()),
  a.MenubarMenuProps(label:'File',items:[]),
  a.NativeSelectOptionProps(label:'All',value:'all'),
  a.RatingStarsSimpleProps(rating:3.5),
  a.RowProps(gap:4,children:[]),
  a.SizedBoxProps(width:160),
  a.SlotCounterProps(fixedValue:123),
  a.SpacerProps(flex:3),
  a.TabBarItemProps(label:'Overview'),
  a.TabItemProps(label:'Summary',content:a.Text('Notes')),
  a.ToggleGroupItemProps(value:'yes',child:a.Text('Yes')),
];
void main() {
  print(samples.length);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains('const local = CenterProps()'));
      expect(
        result,
        contains(
          'a.Column(crossAxisAlignment: a.CrossAxisAlignment.stretch, children:[],spacing:8)',
        ),
      );
      expect(
        result,
        contains(
          'a.Column(children:[],crossAxisAlignment:a.CrossAxisAlignment.start)',
        ),
      );
      expect(result, contains('a.Row(spacing:4,children:[])'));
      expect(
        result,
        contains("a.CommandGroup(items:[a.CommandItem(label:'List')])"),
      );
      expect(result, contains('a.ArcaneSelectOption('));
      expect(result, contains('a.RatingStars(rating:3.5)'));
      expect(RegExp(r'a\.\w+Props\(').hasMatch(result), isFalse);
    },
  );

  rendererTest(
    'renderer conversions retain explicit types, nested controls and callbacks',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class RadioOptionProps<T> {}
final RadioOptionProps<int> local = RadioOptionProps<int>();
final a.RadioGroupProps<num> group = a.RadioGroupProps<num>(
  options: <a.RadioOptionProps<num>>[a.RadioOptionProps<num>(value:1,label:'One')],
  gap:'12px', onChanged:(num value){},
);
final samples = [
 a.AlertDialogProps(title:'News',message:'Done'),
 a.ConfirmDialogProps(title:'Delete',message:'Sure?',onConfirm:(){}),
 a.AlertProps(color:a.ColorVariant.primary,message:'Saved'),
 a.DrawerProps(isOpen:false,child:a.Text('Drawer'),width:'40rem',height:'40vh'),
 a.FieldWrapperProps(field:a.TextInput(),labelText:'Name'),
 a.GalleryProps(tiles:[],ariaLabel:'Photos'),
 a.InlineHeroBannerProps(message:'News',dismissible:false),
 a.InputGroupProps(children:[a.TextInput()]),
 a.ItemProps(child:a.Text('Name')),
 a.KeyValueTableProps(rows:<a.KeyValueRowData>[a.KeyValueRowData(key:'Name',value:a.Text('Ava'))]),
 a.PaddingWrapperProps(padding:a.EdgeInsets.all(8),child:a.Text('Note')),
 a.PricingCardProps(title:'Trial',price:'Free'),
 a.PricingGridProps(tiers:[a.PricingTier(name:'Trial',description:'Free',features:[])],onTierSelected:(tier){}),
 a.ResizableProps(panels:[a.ResizablePanelData(child:a.Text('A')),a.ResizablePanelData(child:a.Text('B'))]),
 a.SidebarSectionProps(label:'Main',children:[a.Text('Home')]),
 a.SidebarGroupProps(children:[a.Text('Projects')]),
 a.SidebarItemProps(label:'Home',onTap:(){}),
 a.SidebarSubMenuProps(label:'More',children:[]),
 a.StatCardProps(label:'Days',value:'7'),
 a.StaticTableProps(headers:['Name'],rows:[[a.Text('Ava')]]),
 a.TabBarProps(tabs:[a.TabBarItemProps(label:'Editor')],selectedIndex:0,onChanged:(index){}),
 a.ToolbarProps(children:[a.Text('Editor')]),
 a.TopAnnouncementBarProps(message:'Ready'),
];
void main() {
  print([samples.length, group.options.single.value]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final part in [
        'RadioOptionProps<int> local = RadioOptionProps<int>()',
        'a.ArcaneRadioGroup<num> group = a.ArcaneRadioGroup<num>(',
        '<a.RadioOption<num>>[a.RadioOption<num>(',
        'gap:12.0',
        'onChanged:(num value){}',
        '<a.KeyValueRow>[a.KeyValueRow(',
        "width:'40rem',height:'40vh'",
        'a.ArcaneSidebarSubMenu(',
        'a.ArcaneTabBar(',
      ]) {
        expect(result, contains(part));
      }
      expect(RegExp(r'a\.\w+Props\b').hasMatch(result), isFalse);
      for (final invalid in [
        source.replaceFirst('40rem', '40ch'),
        source.replaceFirst("gap:'12px'", "gap:'1em'"),
        source.replaceFirst("message:'Ready'", "message:'Ready',styles:null"),
      ]) {
        file.writeAsStringSync(invalid);
        await expectLater(
          migrate(root, file, write: true),
          throwsFormatException,
        );
        expect(file.readAsStringSync(), invalid);
      }
    },
  );

  rendererTest(
    'toggle group migration preserves dynamic selection mode and both handlers',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show ToggleGroupProps, ToggleGroupItemProps, ToggleGroupSelectionType, Text;
void main() {
  for (final a.ToggleGroupSelectionType mode in a.ToggleGroupSelectionType.values) {
    final a.ToggleGroupProps view = a.ToggleGroupProps(
      type:mode, id:'topics', ariaLabel:'Topics', joined:true,
      items:[a.ToggleGroupItemProps(value:'a', child:a.Text('Alpha'))],
      value:'a', values:const {'b'}, onChanged:print,
      onMultiChanged:(values)=>print(values.join(',')),
    );
    print([view.type.name, view.id, view.joined, view.ariaLabel]);
    if (view.type == a.ToggleGroupSelectionType.multiple) {
      view.onMultiChanged!(view.values!);
    } else {
      view.onChanged!(view.value);
    }
  }
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains(
          'show ArcaneToggleGroup, ToggleGroupItem, ToggleGroupType, Text',
        ),
      );
      expect(
        result,
        contains('a.ArcaneToggleGroup view = a.ArcaneToggleGroup.controlled('),
      );
      expect(result, isNot(contains('ToggleGroupSelectionType')));
    },
  );

  rendererTest(
    'virtual list migration preserves offsets, overscan and callbacks',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main() {
  final a.VirtualScrollProps<int> view = a.VirtualScrollProps<int>(
    items: List.generate(200, (i) => i), height:'120px', itemHeight:24,
    scrollTop:240.5, overscan:4, onScroll:(offset) => print(offset),
    itemBuilder:(_, item, index) => a.Text(item.toString()),
  );
  print([view.scrollTop, view.items.length, view.overscan]);
  view.onScroll!(view.scrollTop + view.itemHeight);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains('a.ArcaneVirtualScroll<int> view'));
      expect(result, contains('scrollTop:240.5'));
      expect(result, isNot(contains('120px')));
    },
  );

  rendererTest(
    'indexed code migration preserves gaps, paste and callback indices',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show OtpInputProps, OtpInputSizeVariant, ArcaneOtpInput;
void main() {
  final ui.OtpInputProps view = ui.OtpInputProps(
    length:4,digits:const ['0','','4'],obscure:true,label:'Code',
    separator:'-',separatorPosition:2,size:ui.OtpInputSizeVariant.lg,
    onInput:(int i,String value)=>print([i,value]),
  );
  print([view.digits,view.obscure,view.label,view.length,view.size.name,view.separator,view.separatorPosition]);
  view.onInput!(1,'23');
  view.onInput!(2,'');
  print(const ui.OtpInputProps().digits);
  print(const ui.ArcaneOtpInput.fourDigit(value:'0123').value);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains('ui.ArcaneOtpInput view = ui.ArcaneOtpInput.indexed('),
      );
      expect(result, contains('ui.ArcaneOtpInput.fourDigit('));
    },
  );

  rendererTest(
    'menubar migration preserves selected index, close and item actions',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show MenubarProps, MenubarMenuProps, MenuItemAction;
void main() {
  final ui.MenubarProps bar=ui.MenubarProps(
    openMenuIndex:1,onMenuChange:(int? index)=>print(index),
    menus:<ui.MenubarMenuProps>[
      ui.MenubarMenuProps(label:'File',items:[]),
      ui.MenubarMenuProps(label:'Edit',items:[ui.MenuItemAction(label:'Copy',onSelect:()=>print('Copy'))]),
    ],
  );
  bar.onMenuChange!(bar.openMenuIndex);
  final menu=bar.menus[bar.openMenuIndex!];
  print(menu.label);
  (menu.items.single as ui.MenuItemAction).onSelect!();
  bar.onMenuChange!(null);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains('ui.ArcaneMenubar bar=ui.ArcaneMenubar('));
      expect(result, contains('menus:<ui.ArcaneMenubarMenu>'));
    },
  );

  rendererTest(
    'command migration preserves grouped results and parent selection',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show CommandProps, CommandGroupProps, CommandItemProps, ArcaneCommand;
void main() {
  final commands = <ui.CommandItemProps>[
    ui.CommandItemProps(label:'Details',disabled:true),
    ui.CommandItemProps(label:'Details',onSelect:()=>print('details')),
  ];
  final ui.CommandProps view = ui.CommandProps(
    id:'projects', isOpen:true, externalFilter:true, searchQuery:'summary',
    groups:[ui.CommandGroupProps(heading:'Files', items:commands)],
    filteredItems:const [ui.CommandItemProps(label:'Details')],
    onSearch:print, onClose:()=>print('closed'),
    onSelectItem:(ui.CommandItemProps item)=>item.onSelect?.call(),
  );
  view.onSearch!(view.searchQuery);
  view.onSelectItem!(view.groups.single.items.last);
  view.onClose!();
  const suggestions = ui.CommandProps(
    isOpen:true, groups:[ui.CommandGroupProps(items:[ui.CommandItemProps(label:'Create')])],
  );
  print([suggestions.filteredItems.isEmpty,suggestions.groups.single.items.single.label]);
  const local = ui.ArcaneCommand(groups:[]);
  print([view.externalFilter,view.groups.first.heading,view.filteredItems.single.label,local.isOpen]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains('ui.ArcaneCommand view = ui.ArcaneCommand.controlled('),
      );
      expect(result, contains('ui.CommandItem item'));
      expect(result, contains('ui.ArcaneCommand(groups:[])'));
      expect('ArcaneCommand'.allMatches(result.split(';').first), hasLength(1));
      expect(
        result,
        contains('ui.ArcaneCommand.controlled(filteredItems: const [],'),
      );
      expect('filteredItems:'.allMatches(result), hasLength(2));
    },
  );

  rendererTest(
    'renderer switches and selects retain validation and help references',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main(){
  final a.ToggleSwitchProps flag = a.ToggleSwitchProps(
    id:'logical',controlId:'input',describedBy:'hint notes',invalid:true,
    value:false,onChanged:print,
  );
  final a.NativeSelectProps item = a.NativeSelectProps(
    id:'choice',invalid:true,describedBy:'help',error:'Choose one',
    options:[a.NativeSelectOptionProps(label:'One',value:'1')],onChange:print,
  );
  print([flag.id,flag.controlId,flag.describedBy,flag.invalid]);
  flag.onChanged!(!flag.value);
  print([item.id,item.describedBy,item.invalid,item.error,item.options.single.label]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains('a.ArcaneToggleSwitch flag'));
      expect(result, contains('a.ArcaneSelect item'));
      expect(result, contains('onChanged:print'));
      expect(result, isNot(contains('onChange:print')));
    },
  );

  rendererTest(
    'control IDs survive migration for individual inputs and groups',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main(){
  final radio=a.RadioGroupProps<int>(id:'radio',options:[a.RadioOptionProps<int>(value:1,label:'One')]);
  final cycle=a.CycleButtonProps<int>(id:'cycle',value:1,options:[a.CycleOption<int>(value:1,label:'One')]);
  final toggle=a.ToggleButtonProps(id:'pin',value:false,label:'Pin');
  final group=a.ToggleGroupProps(id:'topics',items:[a.ToggleGroupItemProps(value:'a',child:a.Text('A'))]);
  final multiple=a.ArcaneToggleGroup.multiple(id:'multi',items:[]);
  final single=a.SliderProps(id:'amount',value:10);
  final range=a.SliderProps.range(id:'limits',minValue:10,maxValue:20);
  final calendar=a.CalendarProps(id:'calendar',displayMonth:DateTime(2026,1));
  final public=a.ArcaneCalendar(id:'events');
  final picker=a.DatePickerProps(calendarProps:a.CalendarProps(id:'legacy',displayMonth:DateTime(2026)));
  print(picker.id);
  print([radio.id,cycle.id,toggle.id,group.id,multiple.id,single.id,range.id,calendar.id,public.id]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains("a.ArcaneSlider.range(id:'limits'"));
      expect(result, contains("a.ArcaneCalendar.controlled(id:'calendar'"));
      expect(
        result,
        contains("calendar:a.ArcaneCalendar.controlled(id:'legacy'"),
      );
    },
  );

  rendererTest(
    'disclosure migration keeps widget and renderer defaults distinct',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main() {
  const title=a.Text('Summary');
  const body=a.Text('Details');
  const widget=a.ArcaneDisclosure.minimal(summary:title,child:body);
  const renderer=a.DisclosureProps(summary:title,child:body);
  const custom=a.DisclosureProps(summary:title,child:body,showTreeLines:true);
  print([widget.showTreeLines, renderer.showTreeLines, custom.showTreeLines]);
}
""",
    (root, file, source) async {
      expect(
        file.readAsStringSync(),
        contains(
          'a.ArcaneDisclosure(showTreeLines: false, summary:title,child:body)',
        ),
      );
    },
  );
  rendererTest(
    'button destinations and form actions survive migration',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main(){
  const link = a.Button.outline(id:'docs',href:'/guide',label:'Read');
  const save = a.ButtonProps(id:'save',label:'Save',type:a.ButtonType.submit);
  const clear = a.Button.link(label:'Clear',type:a.ButtonType.reset);
  print([link.id,link.href,save.id,save.type.value,clear.type.value]);
}
""",
    (root, file, source) async {
      expect(
        file.readAsStringSync(),
        contains("a.Button(id:'save',label:'Save',type:a.ButtonType.submit)"),
      );
    },
  );

  rendererTest(
    'chart colors and text area bounds migrate for widgets and renderer inputs',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const chart = a.ArcaneChart(points:[a.ArcaneChartPoint(label:'Week',value:0.25)],color:'#11223380');
const bars = a.ChartProps(points:[a.ChartPointProps(label:'Day',value:4)],color:'#abc');
const preset = a.ArcaneChart(points:[],color:'var(--primary)');
const area = a.TextArea(id:'notes',minWidth:'0',maxWidth:'310px',minHeight:'90.5px',maxHeight:'200px');
const memo = a.TextAreaProps(id:'memo',minWidth:'10px',maxWidth:'250px',minHeight:'48px',maxHeight:null);
const choice = a.ArcaneSelect(id:'choice',options:[]);
const name = a.TextInput(id:'name');
void main() {
  print([area.id,memo.id,choice.id,name.id,chart.points.first.value,bars.points.first.value,preset.points.length]);
}
""",
    (root, file, source) async {
      final code = file.readAsStringSync();
      expect(code, contains('color:const a.Color(0x80112233)'));
      expect(code, contains('color:const a.Color(0xffaabbcc)'));
      expect(code, contains('color:null'));
      expect(
        code,
        contains(
          "a.TextArea(id:'notes',minWidth:0.0,maxWidth:310.0,minHeight:90.5,maxHeight:200.0)",
        ),
      );
      expect(
        code,
        contains(
          "a.TextArea(id:'memo',minWidth:10.0,maxWidth:250.0,minHeight:48.0,maxHeight:null)",
        ),
      );
    },
  );

  test('inverted text area limits leave source intact', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/inverted.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final area = a.TextAreaProps(maxHeight:'80px',minHeight:'125px');
""";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(root, file, write: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'hint',
          contains('minHeight cannot exceed maxHeight'),
        ),
      ),
    );
    expect(file.readAsStringSync(), source);
  });

  test('relative text area constraints leave source intact', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/area.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const area = a.TextArea(minWidth:'18rem');
""";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(root, file, write: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'hint',
          contains('TextArea.minWidth'),
        ),
      ),
    );
    expect(file.readAsStringSync(), source);
  });

  rendererTest(
    'typed selectors retain nullable callbacks and duplicate labels',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show Selector, ArcaneCombobox, ComboboxOption;
void main() {
  final choices = a.Selector<int>(
    id:'stage',values:const [1,2,3],value:1,canUnselect:true,
    placeholder:'Choose a stage', labelBuilder:(i)=>i<3?'Review':'Done',onChanged:print,
  );
  print([choices.id, choices.value, choices.canUnselect, choices.placeholder]);
  print(choices.values.map(choices.labelBuilder).toList());
  choices.onChanged!(choices.values[1]);
  choices.onChanged!(null);
  const box = a.ArcaneCombobox<int>(id:'numbers',triggerId:'pick',options:[a.ComboboxOption(value:2,label:'Two')]);
  print([box.id, box.triggerId, box.options.single.value]);
}
""",
    (root, file, source) async {
      final converted = file.readAsStringSync();
      expect(converted, contains('package:arcane_ui/arcane_ui.dart'));
      expect(converted, contains('a.Selector<int>'));
      expect(converted, contains("triggerId:'pick'"));
    },
  );

  rendererTest(
    'renderer controls preserve labels, typed callbacks, colors and logical dimensions',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
enum DirectionValue { rtl }
const local = DirectionValue.rtl;
const a.DirectionValue direction = a.DirectionValue.rtl;
const a.PaginationSizeVariant size = a.PaginationSizeVariant.lg;
final views = [
  a.CalendarProps(displayMonth:DateTime(2026,5),isDisabled:(day)=>day.day==10,onSelectDate:(day){},mode:a.CalendarModeVariant.single),
  a.CalendarProps(displayMonth:DateTime(2026,5),mode:a.CalendarModeVariant.range,selectedRange:a.DateRangeValue(start:DateTime(2026,5),end:DateTime(2026,5,3))),
  a.FloatingProps(trigger:a.Text('Help'),textContent:'Description'),
  a.ToastProps(message:'Saved',onDismiss:(){}),
  a.OtpInputProps(length:4,size:a.OtpInputSizeVariant.lg),
  a.ColumnProps(gap:6,children:[]),
  a.ButtonProps(label:'Save',onPressed:(){}),
  a.BreadcrumbsProps(items:[a.BreadcrumbItemProps(label:'Home',href:'/home',icon:a.ArcaneIcon.house())],separator:a.BreadcrumbSeparatorStyle.dot,size:a.BreadcrumbSizeVariant.lg,showHomeIcon:true),
  a.ContextMenuProps(id:'menu',trigger:a.Text('Open'),items:[]),
  a.DropdownMenuProps(id:'settings',trigger:a.Text('Settings'),items:[]),
  a.MenubarProps(menus:[a.MenubarMenuProps(label:'File',items:[])]),
  a.CommandProps(isOpen:true,groups:[a.CommandGroupProps(items:[a.CommandItemProps(label:'Search')])],animate:false),
  a.DialogProps(content:[a.Text('Dialog')],restoreFocus:false),
  a.SidebarProps(isCollapsed:true,children:[]),
  a.DirectionProps(value:direction,children:[]),
  a.EmptyStateProps(title:'No items'),
  a.DisclosureProps(summary:a.Text('Name'),child:a.Text('Details')),
  a.DisclosureGroupProps(gap:'4px',items:[a.DisclosureItemProps(summary:a.Text('Test'),content:a.Text('Notes'))]),
  a.PaginationProps(currentPage:1,totalPages:4,variant:a.PaginationStyleVariant.simple,size:size),
  a.PaginationProps(currentPage:1,totalPages:4,nextText:'More'),
  a.PaginationProps(currentPage:4,totalPages:9,pageNumbers:const [2,null,4,8],onPageChange:print),
  a.NativeSelectProps(options:[a.NativeSelectOptionProps(value:'y',label:'Yes')],onChange:(value){}),
  a.TextAreaProps(rows:6,label:'Details'),
  a.TextInputProps(label:'Name',prefix:a.Text('First')),
  a.CheckboxProps(id:'accept',checked:true),
  a.ToggleSwitchProps(id:'enabled',value:true),
  a.ToggleButtonProps(label:'Open',value:false),
  a.ToggleGroupProps(items:[a.ToggleGroupItemProps(value:'a',child:a.Text('A'))],variant:a.ToggleGroupVariantStyle.outline,size:a.ToggleGroupSizeVariant.sm),
  a.CycleButtonProps<num>(value:1,options:[a.CycleOption<num>(value:1,label:'A')]),
  a.SelectOptionProps<String>(label:'Active',value:'A',searchKeywords:['yes']),
  a.SliderProps(),
  a.SliderProps(value:3),
  a.ProgressProps(indicatorColor:'#abc'),
  a.ProgressProps(value:0.6),
  a.CircularProgressProps(value:0.5,size:'54px',strokeWidth:'7px',trackColor:'#ff0000'),
  a.LoadingSpinnerProps(size:'15px',color:'#abc'),
  a.AvatarProps(initials:'JD',borderColor:'#abc'),
  a.CardProps(child:a.Text('Card'),backgroundColor:'#123456',borderRadius:a.Radius.sm),
  a.CTACardProps(title:'Call',ctaText:'Open',height:'230px',accentColor:'#abc'),
  a.FeatureCardProps(title:'Feature',description:'Try',accentColor:'#abc'),
  a.TestimonialCardProps(quote:'Good',authorName:'JD',accentColor:'#abc'),
  a.StatCardRowProps(cards:[a.StatCard(label:'Hours',value:'8')],gap:'5px'),
  a.ChartProps(points:[a.ChartPointProps(label:'Points',value:3)]),
  a.DataTableProps<String>(items:['A'],selectable:true,selectedItems:{'A'},onToggleSelection:(item){},onToggleSelectAll:(){},stickyHeader:true,showDividers:false,columns:<a.DataColumnProps<String>>[a.DataColumnProps<String>(header:'Letter',align:a.DataTableTextAlign.right,sortable:true,builder:(value)=>a.Text(value))]),
  a.StatusBadgeProps(label:'Active',labelColor:'#fff',background:'#000'),
  a.SeparatorProps(color:'#000'),
  a.SkeletonProps(width:'50%',height:'32px'),
  a.ScrollAreaProps(child:a.Text('Area'),width:'80px',padding:'4px 8px'),
  a.ScrollRailProps(children:[],width:'80px',background:'#fff'),
  a.ScrollRailLayoutProps(rail:a.Text('Navigation'),child:a.Text('Rail'),headerHeight:'40px'),
  a.VirtualScrollProps<int>(items:[1],itemHeight:32,height:'120px',itemBuilder:(context,item,index)=>a.Text(item.toString())),
];
void main() {
  print(views.length);
  for (final view in views) {
    if (view is a.DataTableProps<String>) {
      final col = view.columns.single;
      print([col.align.name, col.sortable, view.stickyHeader, view.showDividers, view.selectedItems!.single]);
      view.onToggleSelection!('A');
      view.onToggleSelectAll!();
    }
    if (view is a.PaginationProps) {
      print([view.previousText, view.nextText, view.size.name, view.variant.name, view.pageNumbers]);
      if (view.pageNumbers.isNotEmpty) view.onPageChange!(view.pageNumbers.last!);
    }
    if (view is a.ProgressProps) print(view.value);
    if (view is a.SliderProps) print(view.value);
  }
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final value in [
        'a.ArcaneCalendar.controlled(month:DateTime(2026,5),disabledDates:',
        'onSelectDate:(day){},mode:a.CalendarMode.single',
        'selectedRange:a.DateRange(',
        'a.ArcaneHoverCard.controlled(trigger:',
        "a.ArcaneToast.controlled(message:'Saved',onDismiss:(){}",
        'a.ArcaneOtpInput.indexed(length:4,size:a.OtpInputSize.lg)',
        'const local = DirectionValue.rtl;',
        'const a.ArcaneDirectionValue direction = a.ArcaneDirectionValue.rtl;',
        'const a.PaginationSize size = a.PaginationSize.lg;',
        'a.Column(crossAxisAlignment: a.CrossAxisAlignment.stretch, spacing:6',
        'a.BreadcrumbSeparator.dot',
        'size:a.BreadcrumbSize.lg,showHomeIcon:true',
        "a.BreadcrumbItem(label:'Home',href:'/home',icon:a.ArcaneIcon.house())",
        'a.ArcaneDialog(children:',
        'a.ArcaneSidebar.controlled(isCollapsed:true',
        'a.ArcaneDisclosureGroup(gap:4.0',
        'a.PaginationStyle.simple',
        "a.ArcanePagination(pageNumbers: const <int?>[], previousText: '<-', nextText: '->', currentPage:",
        "a.ArcanePagination(pageNumbers: const <int?>[], previousText: '<-', currentPage:1,totalPages:4,nextText:'More')",
        'onChanged:(value){}',
        'a.ToggleGroupVariant.outline',
        'a.ToggleGroupSize.sm',
        "keywords:['yes']",
        'a.ArcaneSlider.controlled()',
        'a.ArcaneSlider.controlled(value:3)',
        'a.ArcaneProgressBar(value: 0, indicatorColor: const a.Color(0xffaabbcc))',
        'a.ArcaneProgressBar(value:0.6)',
        'size:54.0,strokeWidth:7.0',
        'backgroundColor: const a.Color(0xff123456),borderRadius:6',
        'a.DataTable<String>.controlled(',
        'onToggleSelection:(item){},onToggleSelectAll:(){},stickyHeader:true,showDividers:false',
        'align:a.DataTableTextAlign.right,sortable:true',
        '<a.DataColumn<String>>[a.DataColumn<String>',
        'widthFactor: 0.5',
        'a.EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0)',
        'headerHeight:40.0',
        'a.ArcaneVirtualScroll<int>',
        'height:120.0',
      ]) {
        expect(result, contains(value), reason: value);
      }
      expect(RegExp(r'a\.\w+Props\b').hasMatch(result), isFalse);
    },
  );

  rendererTest(
    'floating renderer migration preserves distinct event handlers and pointer routing',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show FloatingProps, FloatingTrigger, FloatingPosition, Text;
void main(){
  final ui.FloatingProps card = ui.FloatingProps(
    trigger:ui.Text('Details'),textContent:'Hint',id:'hint',isOpen:true,
    triggerType:ui.FloatingTrigger.hover,position:ui.FloatingPosition.topStart,
    passThrough:true,onToggle:()=>print('toggle'),onOpenChange:print,
    onMouseEnter:()=>print('enter'),onMouseLeave:()=>print('leave'),
    onPress:()=>print('press'),onFocus:()=>print('focus'),onBlur:()=>print('blur'));
  print([card.id,card.isOpen,card.passThrough,card.triggerType,card.position,card.isTextTooltip]);
  card.onMouseEnter!();
  card.onFocus!();
  card.onPress!();
  card.onBlur!();
  card.onMouseLeave!();
  card.onToggle!();
  card.onOpenChange!(false);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains('ui.ArcaneHoverCard card = ui.ArcaneHoverCard.controlled('),
      );
      expect(result, contains('passThrough:true'));
    },
  );

  rendererTest(
    'renderer inputs preserve sidebar requests and runtime slider modes',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show SidebarProps, SliderProps, ArcaneSidebar, ArcaneSlider;
void main() {
  final a.SidebarProps sidebar = a.SidebarProps(children:[],isCollapsed:true,
    onToggleCollapse:()=>print('toggle'),onCollapseChanged:print);
  sidebar.onToggleCollapse!();
  sidebar.onCollapseChanged!(!sidebar.isCollapsed);
  for (final mode in [false,true]) {
    final a.SliderProps slider = a.SliderProps(isRange:mode,min:2,max:12,
      rangeMax:8,onChanged:print,onRangeChanged:(a,b)=>print([a,b]));
    print([slider.isRange,slider.value,slider.rangeMin,slider.rangeMax]);
    if (slider.isRange) {
      slider.onRangeChanged!(slider.rangeMin ?? slider.min,slider.rangeMax ?? slider.max);
    } else {
      slider.onChanged!(slider.value);
    }
  }
  const named = a.SliderProps.range(minValue:3,maxValue:7);
  print(named.rangeMax);
  const original = a.ArcaneSlider(value:4);
  print(original.value);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains('a.ArcaneSidebar sidebar = a.ArcaneSidebar.controlled('),
      );
      expect(
        result,
        contains('a.ArcaneSlider slider = a.ArcaneSlider.controlled('),
      );
      expect(result, contains('a.ArcaneSlider.range(minValue:3,maxValue:7)'));
      expect(result, contains('a.ArcaneSlider(value:4)'));
    },
  );

  rendererTest(
    'renderer inputs preserve controlled calendar navigation and time drafts',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show CalendarProps, CalendarModeVariant, DateRangeValue, DatePickerProps, DatePickerSizeVariant, TimePickerProps, TimeOfDay, ComponentSize;
void main() {
  final day = DateTime(2026, 4, 7);
  final a.CalendarProps grid = a.CalendarProps(
    displayMonth:day, mode:a.CalendarModeVariant.range, rangeStart:day,
    onNextMonth:()=>print('next'), onPreviousMonth:()=>print('prev'),
    onGoToToday:()=>print('today'), onSelectDate:(date)=>print(date.day),
  );
  const a.DatePickerSizeVariant size = a.DatePickerSizeVariant.lg;
  final a.DatePickerProps date = a.DatePickerProps(
    id:'review', isOpen:true, displayText:'Review week', calendarProps:grid,
    size:size, mode:a.CalendarModeVariant.range,
    rangeValue:a.DateRangeValue(start:day,end:day),
    onRangeSelect:(span)=>print(span.end.day), onClear:()=>print('clear'),
    onToggle:()=>print('toggle'), onSelect:(d)=>print(d.year),
  );
  grid.onNextMonth!(); grid.onPreviousMonth!(); grid.onGoToToday!();
  grid.onSelectDate!(day); date.onSelect!(day); date.onClear!();
  date.onRangeSelect!(date.rangeValue!); date.onToggle!();
  print([date.id,date.displayText,date.size.name,date.isOpen]);
  print(const a.DatePickerProps().displayText);
  final a.TimePickerProps time = a.TimePickerProps(
    value:const a.TimeOfDay(hour:13,minute:30),displayText:'After lunch',
    disabled:false, clearable:true, size:a.ComponentSize.md,
    use24Hour:false, minuteInterval:15, isOpen:true, selectedHour:12,
    selectedMinute:45,isPM:true,onSelectHour:print,onSelectMinute:print,
    onTogglePeriod:()=>print('period'),onCancel:()=>print('cancel'),
    onConfirm:()=>print('confirm'),onToggle:()=>print('toggle'),
    onClear:()=>print('clear'),
  );
  time.onSelectHour!(time.selectedHour); time.onSelectMinute!(time.selectedMinute);
  time.onTogglePeriod!(); time.onCancel!(); time.onConfirm!(); time.onToggle!(); time.onClear!();
  print([time.value,time.displayText,time.isPM,time.isOpen]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains(
          'show ArcaneCalendar, CalendarMode, DateRange, ArcaneDatePicker, DatePickerSize, ArcaneTimePicker',
        ),
      );
      expect(result, contains('calendar:grid'));
      for (final type in ['Calendar', 'DatePicker', 'TimePicker']) {
        expect(result, contains('a.Arcane$type.controlled('));
      }
    },
  );

  rendererTest(
    'renderer inputs preserve external results and parent-owned notifications',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main() {
  const rows = <a.SelectOptionProps<int>>[
    a.SelectOptionProps<int>(label:'First',subtitle:'Morning',value:1),
    a.SelectOptionProps<int>(label:'Second',value:2,searchKeywords:['late']),
  ];
  final a.SelectProps<int> select = a.SelectProps<int>(
    options:rows,values:[1],maxSelections:2,multiSelect:true,
    label:'Review',isOpen:true,searchable:true,searchQuery:'late',
    onSearchChange:print,filteredOptions:[rows.last],onToggle:()=>print('open'),
    onSelect:print,onClear:()=>print('clear'),clearable:true,
  );
  select.onSearchChange!(select.searchQuery);
  select.onSelect!(select.filteredOptions.single.value);
  select.onToggle!(); select.onClear!();
  print([select.options.first.subtitle,select.maxSelections,select.values]);
  final a.ToastContainerProps region = a.ToastContainerProps(
    position:a.ToastPosition.topCenter,edgeOffset:17,gap:0,maxVisible:1,passThrough:true,
    toasts:<a.ToastProps>[
      a.ToastProps(id:'saved',message:'Saved',action:a.ToastAction(label:'View',onPressed:()=>print('view'))),
      a.ToastProps(message:'Next',isExiting:true,isHovered:true,passThrough:true,
        onMouseEnter:()=>print('enter'),onMouseLeave:()=>print('leave'),onDismiss:()=>print('dismiss')),
    ],
  );
  region.toasts.first.action!.onPressed();
  final last = region.toasts.last;
  last.onMouseEnter!();
  last.onMouseLeave!();
  last.onDismiss!();
  print([region.passThrough,last.passThrough,last.isHovered,last.isExiting]);
  print([region.toasts.last.message,region.edge,region.gap,region.position.name]);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(
        result,
        contains(
          'a.ArcaneSelectDialog<int> select = a.ArcaneSelectDialog<int>(',
        ),
      );
      expect(
        result,
        contains('a.ArcaneToastRegion region = a.ArcaneToastRegion('),
      );
      expect(result, contains('toasts:<a.ArcaneToast>['));
      expect(result, contains('a.ArcaneToast.controlled('));
    },
  );

  test('renderer conversions reject unsupported behavior without editing the file', () async {
    final file = File('${folder.path}/review.dart');
    final root = await frameworkRoot();
    for (final call in [
      "a.DatePickerProps(calendarProps:a.CalendarProps(styles:null,displayMonth:DateTime(2026)))",
      "a.SliderProps(isRange:true,onChangeAction:null)",
      "a.FloatingProps(trigger:a.Text('Hint'),styles:null)",
      "a.ButtonProps(label:'Link',attributes:{'data-host':'custom'})",
      "a.ScrollAreaProps(child:a.Text('Box'),width:'50vw')",
      "a.NativeSelectProps(options:[],styles:null)",
      "a.ProgressProps(indicatorColor:'var(--bar)')",
    ]) {
      final source =
          "import 'package:arcane_jaspr/arcane_jaspr.dart' as a; final view = $call;";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), source);
    }
  });

  rendererTest(
    'renderer inputs preserve physical sheet edges and indexed expansion',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const a.SheetSizeVariant size = a.SheetSizeVariant.md;
const a.SheetProps panel = a.SheetProps(
  isOpen:true, child:a.Text('Help'), size:size, maxWidth:'360px',
);
const left = a.SheetProps(isOpen:false, position:.left, child:a.Text('Links'), maxWidth:null);
const bottom = a.SheetProps(position:.bottom,isOpen:false,child:a.Text('Summary'));
const regular = a.ArcaneSheet(isOpen:true,child:a.Text('Body'));
const faq = a.ArcaneAccordion.faq(defaultAccentColor:'#114477',items:[
  a.ArcaneAccordionItem(title:'Title',accentColor:'#33669988'),
]);
final a.AccordionProps questions = a.AccordionProps(
  items:<a.AccordionItemProps>[
    a.AccordionItemProps(title:'Question',category:'Main',accentColor:'#345'),
    a.AccordionItemProps(title:'Question',customTitle:a.Text('Notes')),
  ],
  defaultAccentColor:'#369', variant:a.AccordionVariant.faq,
  openItems:{1}, onToggle:(i,open)=>print([i,open]),
);
void main(){
  print([panel.position.name,panel.size.name,left.position.name,bottom.position.name,regular.position.name]);
  print([faq.items.first.title,questions.items.length,questions.openItems!.single,questions.variant.name]);
  questions.onToggle!(1,false);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      expect(result, contains('const a.SheetSize size = a.SheetSize.md;'));
      expect(
        result,
        contains('a.ArcaneSheet panel = a.ArcaneSheet(position: .right,'),
      );
      expect(result, contains('maxWidth:360.0'));
      expect(result, contains('position:.left'));
      expect(result, contains('maxWidth:double.infinity'));
      expect(
        result,
        contains('a.ArcaneAccordion questions = a.ArcaneAccordion.indexed('),
      );
      expect(result, contains('defaultAccentColor: const a.Color(0xff336699)'));
      expect(result, contains('accentColor: const a.Color(0x88336699)'));
      expect(result, contains('accentColor: const a.Color(0xff334455)'));
    },
  );

  rendererTest(
    'renderer inputs preserve physical gaps and controlled tab requests',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
import 'package:arcane_jaspr/arcane_jaspr.dart' show FlowProps, MainAxisAlignment, WrapAlignment;
int calls = 0;
double gap() { calls++; return 4; }
const a.KbdProps single = a.KbdProps(keyText:/* keep */'Esc');
const a.KbdProps chord = a.KbdProps(separator:'-', keys:['Alt','Q'], variant:a.KbdStyle.outline);
const FlowProps first = FlowProps(children:[], mainAxisAlignment:MainAxisAlignment.center);
a.FlowProps layout(a.Axis axis, double? row) => a.FlowProps(
  children:[a.Text('First')], direction:axis, reverse:true, gap:gap(),
  rowGap:row, columnGap:0, wrapAlignment:a.WrapAlignment.end,
  mainAxisAlignment:a.MainAxisAlignment./* keep */spaceAround,
  crossAxisAlignment:a.CrossAxisAlignment.center,
);
final a.TabsProps tabs = a.TabsProps(
  tabs:<a.TabItemProps>[a.TabItemProps(label:'First',content:a.Text('Panel'))],
  selectedIndex:0, fill:true, onChanged:print,
);
void main() {
  print([single.keyText, chord.keys, chord.separator, chord.variant.name]);
  print(first.children.length);
  for (final axis in a.Axis.values) {
    final value = layout(axis, null);
    print([value.direction.name, value.reverse, value.crossAxisAlignment.name, value.children.length, calls]);
  }
  print([tabs.tabs.first.label, tabs.selectedIndex, tabs.fill]);
  tabs.onChanged!(0);
}
""",
    (root, file, source) async {
      final converted = file.readAsStringSync();
      expect(
        converted,
        contains('show Wrap, MainAxisAlignment, WrapAlignment'),
      );
      expect(
        converted,
        contains(
          'const Wrap first = Wrap.gaps(gap: 8, children:[], alignment:WrapAlignment.center)',
        ),
      );
      expect(
        converted,
        contains("a.ArcaneKbd single = a.ArcaneKbd(/* keep */'Esc')"),
      );
      expect(
        converted,
        contains("a.ArcaneKbd.combo(separator:'-', ['Alt','Q']"),
      );
      expect(converted, contains('a.Wrap layout('));
      expect(
        converted,
        contains('alignment:a.WrapAlignment./* keep */spaceAround'),
      );
      expect(
        converted,
        contains('crossAxisAlignment:a.WrapCrossAlignment.center'),
      );
      expect(converted, contains('runAlignment:a.WrapAlignment.end'));
      expect(
        converted,
        contains('final a.ArcaneTabs tabs = a.ArcaneTabs.controlled('),
      );
      await migrate(root, file, write: true);
      expect(file.readAsStringSync(), converted);
    },
  );

  rendererTest(
    'selective imports keep their scope when renderer types change',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui show PaginationProps, PaginationStyleVariant;
import 'package:arcane_jaspr/arcane_jaspr.dart' hide PaginationProps, PaginationStyleVariant;
class PaginationProps {}
final local = PaginationProps();
final ui.PaginationProps pager = ui.PaginationProps(currentPage:2,totalPages:4,variant:ui.PaginationStyleVariant.simple);
void main() { print([pager.currentPage,pager.variant.name,local.runtimeType]); }
""",
    (root, file, source) async {
      final converted = file.readAsStringSync();
      expect(
        converted,
        contains('as ui show ArcanePagination, PaginationStyle;'),
      );
      expect(converted, contains('hide ArcanePagination, PaginationStyle;'));
      expect(converted, contains('final local = PaginationProps();'));
    },
  );

  test('selector interaction groups remain in the web host', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/selector.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final view = a.Selector<int>(values:[1],labelBuilder:(v)=>v.toString(),group:'legacy');
""";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(root, file, write: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'hint',
          contains('Review Selector'),
        ),
      ),
    );
    expect(file.readAsStringSync(), source);
  });

  test('manual substitutions explain the target and leave originals intact', () async {
    final file = File('${folder.path}/inputs.dart');
    final root = await frameworkRoot();
    for (final (call, hint) in [
      (
        "a.SheetProps(isOpen:true,child:a.Text('A'),maxWidth:'50%')",
        'ArcaneSheet.maxWidth',
      ),
      (
        "a.ArcaneSheet.top(isOpen:false,child:a.Text('B'),maxWidth:'0px')",
        'ArcaneSheet.maxWidth',
      ),
      ("a.FlexiCardsProps(items:[],widthPostLock:'60%')", 'widthPostLock'),
      ("a.FlexiCardsProps(items:[],heightPreLock:'0px')", 'heightPreLock'),
      ("a.FlexiCardsSimpleProps(items:[],gap:'var(--gap)')", 'gap'),
      ("a.KbdProps(keyText:'A',keys:['B'])", 'Review KbdProps'),
      ("a.KbdProps(keys:[])", 'Review KbdProps.keys'),
      (
        "a.SelectProps<int>(options:[],onToggle:(){},onSelect:(n){},triggerId:'web')",
        'Review SelectProps',
      ),
      (
        "a.SelectProps<int>(options:[],searchable:true,onToggle:(){},onSelect:(n){})",
        'Review SelectProps',
      ),
      ("a.ToastContainerProps(layer:5)", 'Review ToastContainerProps'),
      ("a.CheckListProps(items:['First'],alignItems:'baseline')", 'alignItems'),
      ("a.CheckItemProps(text:'First',fontSize:'0px')", 'fontSize'),
      (
        "a.FeatureRowProps(feature:'First',includedColor:'var(--ok)')",
        'includedColor',
      ),
      (
        "a.FlowProps(children:[],crossAxisAlignment:a.CrossAxisAlignment.stretch)",
        'Review FlowProps',
      ),
      (
        "a.FlowProps(children:[],crossAxisAlignment:a.CrossAxisAlignment.baseline)",
        'Review FlowProps',
      ),
      (
        "a.FlowProps(children:[],mainAxisAlignment:a.MainAxisAlignment.values.first)",
        'Review FlowProps',
      ),
      (
        "a.SlotCounterRowProps(counters:[], justifyContent:'left')",
        'justifyContent',
      ),
      ("a.SlotCounterRowProps(counters:[], gap:'-8px')", 'gap'),
      (
        "a.SlotCounterCardProps(counter:a.SlotCounterProps(), padding:'10%')",
        'padding',
      ),
      (
        "a.SlotCounterCardProps(counter:a.SlotCounterProps(), styles:null)",
        'styles',
      ),
      (
        "a.SpecRowProps(label:'RAM',value:'8 GB').copyWith(valueColor:'red')",
        'valueColor',
      ),
    ]) {
      final source =
          "import 'package:arcane_jaspr/arcane_jaspr.dart' as a; final view = $call;";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'destination',
            contains(hint),
          ),
        ),
      );
      expect(file.readAsStringSync(), source);
    }
  });

  test(
    'portable profile and guards migrate, host dependencies stay explicit',
    () async {
      final file = File('${folder.path}/profile.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final account = a.AuthState.authenticated(const a.AuthUser(uid:'member'));
const guard = a.AuthGuard(requireAdmin:true,child:a.Text('Admin'));
const guest = a.GuestGuard(child:a.Text('Sign in'));
""";
      final root = await frameworkRoot();
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      expect(file.readAsStringSync(), contains('a.AuthState.authenticated'));
      for (final (extra, message) in [
        ("final provider = a.ArcaneAuthProvider(child:guard);", 'AuthSource'),
        ("const other = a.AuthUser(uid:'person',idToken:null);", 'in the host'),
      ]) {
        file.writeAsStringSync(source + extra);
        await expectLater(
          migrate(root, file, write: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'guidance',
              contains(message),
            ),
          ),
        );
        expect(file.readAsStringSync(), source + extra);
      }
    },
  );

  rendererTest(
    'named renderer inputs map to shared widgets by declaration',
    """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class KbdProps { const KbdProps.key(String value); }
const local = KbdProps.key('Keep');
final samples = [
  a.KbdProps.key('Esc'),
  a.KbdProps.combo(['Alt','G'],separator:'-'),
  a.SliderProps.range(id:'legacy',minValue:10,maxValue:30),
  a.PricingCardProps.compact(title:'Preview',price:'Free'),
  a.FeatureCardProps.accented(title:'Read',description:'Guide',icon:a.ArcaneIcon.save(),accentColor:'#123'),
  a.SlotCounterProps.latency(autoStart:false),
  a.SlotCounterProps.percentage(label:'Capacity'),
  a.SlotCounterProps.currency(currencySymbol:'€'),
  a.SlotCounterProps(fixedValue:42),
];
void main() {
  print(samples.length);
}
""",
    (root, file, source) async {
      final result = file.readAsStringSync();
      for (final call in [
        "KbdProps.key('Keep')",
        "a.ArcaneKbd('Esc')",
        "a.ArcaneKbd.combo(",
        "a.ArcaneSlider.range(id:'legacy'",
        "a.PricingCard.compact(",
        "a.FeatureCard.accented(",
        "accentColor: const a.Color(0xff112233)",
        "a.ArcaneSlotCounter.latency(",
        "a.ArcaneSlotCounter.percentage(",
        "a.ArcaneSlotCounter.currency(",
        "a.ArcaneSlotCounter(fixedValue:42)",
      ]) {
        expect(result, contains(call));
      }
      final unsupported = source.replaceFirst(
        'minValue:10',
        'onChangeAction:null,minValue:10',
      );
      file.writeAsStringSync(unsupported);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), unsupported);
    },
  );

  test(
    'enum inventory distinguishes omissions, additions and index changes',
    () {
      final result = enumChanges(['a', 'b', 'c', 'd'], ['b', 'a', 'c', 'new']);
      expect(result.missing, ['d']);
      expect(result.added, ['new']);
      expect(result.moved, ['a', 'b']);
      expect(enumChanges(['a', 'b'], ['a', 'b', 'c']).moved, isEmpty);
      expect(enumChanges(['a', 'b'], ['x', 'a', 'b']).moved, ['a', 'b']);
    },
  );
  test(
    'box presets preserve every member, index and original CSS value',
    () async {
      final file = File('${folder.path}/box.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/util/style_types/colors.dart' show Background;
import 'package:arcane_jaspr/util/style_types/borders.dart' show BorderPreset;
import 'package:arcane_jaspr/util/style_types/spacing.dart' show MarginPreset;
import 'package:arcane_jaspr/util/style_types/effects.dart' show Easing;
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show ArcaneBox, Text, Color, Border;
void main() {
  const border=a.Border(color:a.Color(0xff223344),style:'dashed');
  const solid=a.Border(color:a.Color(0xff335566),style:'solid');
  print([border.width,solid.width]);
  const box=a.ArcaneBox(margin:MarginPreset.centerBottomMd,background:Background.cardHover,border:BorderPreset.dashedStandard,child:a.Text('Preview'));
  print([box.margin!.name,box.background!.name,box.border!.name]);
  for(final item in Background.values) {print([item.index,item.name,item.css]);}
  for(final item in MarginPreset.values) {print([item.index,item.name,item.css]);}
  for(final item in BorderPreset.values) {print([item.index,item.name,item.css]);}
  for(final item in Easing.values) {print([item.index,item.name,item.css]);}
}
""");
      await migrateRendererSample(await frameworkRoot(), file);
      expect(file.readAsStringSync(), contains('dashed:true'));
      expect(file.readAsStringSync(), contains('dashed:false'));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('bounce timing migrates only the known curve and preserves unsupported borders', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/bounce.dart');
    const source = """
import 'package:arcane_jaspr/theme/motion_config.dart' as a;
const motion=a.MotionConfig(slow:'300ms cubic-bezier(0.68, -0.55, 0.265, 1.55)', base:'.25s cubic-bezier(.68,-.55,.265,1.55)');
""";
    file.writeAsStringSync(source);
    await migrate(root, file, write: true);
    expect('a.Easing.bounce'.allMatches(file.readAsStringSync()), hasLength(2));
    for (final invalid in [
      source.replaceFirst('0.265', '0.266'),
      """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const edge=Border(color:Color(0xff121212),style:'dotted');
""",
    ]) {
      file.writeAsStringSync(invalid);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), invalid);
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
  test(
    'theme migration resolves imports, sizes and precise timing literals',
    () async {
      final file = File('${folder.path}/timings.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
const seed = ui.ThemeSeed(primary: 0xff224455);
const sizes = ui.ControlConfig(heightLg: '52px', labelGap: '0',paddingX: '10.5px');
const motion = ui.MotionConfig(fast: '.05s ease-in', base: '175.5ms ease-out', slow: '1s ease-in-out', slower:'1200ms linear');
class MotionConfig { const MotionConfig({required String fast}); }
const local = MotionConfig(fast: 'custom');
""";
      file.writeAsStringSync(source);
      await migrate(await frameworkRoot(), file, write: true);
      final result = file.readAsStringSync();
      for (final part in [
        'ui.ThemeSeed(primary:',
        'heightLg: 52.0',
        'labelGap: 0.0',
        'paddingX: 10.5',
        'ui.MotionTiming(Duration(milliseconds: 50), ui.Easing.easeIn)',
        'microseconds: 175500), ui.Easing.easeOut',
        'milliseconds: 1000), ui.Easing.easeInOut',
        'milliseconds: 1200), ui.Easing.linear',
        "MotionConfig(fast: 'custom')",
      ]) {
        expect(result, contains(part));
      }
    },
  );

  test('unsupported CSS theme values preserve the complete file', () async {
    final file = File('${folder.path}/unsupported.dart');
    final root = await frameworkRoot();
    for (final expression in [
      "ControlConfig(paddingX: '1rem')",
      "ControlConfig(fontSize: computed)",
      "MotionConfig(base: 'var(--timing)')",
      "MotionConfig(base: '1s cubic-bezier(0, 1, 1, 0)')",
      "MotionConfig(base: '-1s linear')",
    ]) {
      final source =
          """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const computed = '14px';
const geometry = ControlConfig(heightMd: '48px');
const config = $expression;
""";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), source);
    }
  });

  test('theme radius migration requires absolute logical dimensions', () async {
    final file = File('${folder.path}/theme.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const fonts = a.FontConfig.system();
const names = a.FontConfig(sans:"'Atlas Sans'",heading:null,mono:'Source Code');
const radius = a.RadiusConfig.uniform('3.5px');
const dense = a.RadiusConfig.dense();
""";
    file.writeAsStringSync(source);
    final root = await frameworkRoot();
    await migrate(root, file, write: true);
    expect(file.readAsStringSync(), contains('a.RadiusConfig.uniform(3.5)'));
    expect(file.readAsStringSync(), contains('sans:"Atlas Sans"'));
    final stack = source.replaceFirst('Source Code', 'Source Code, monospace');
    file.writeAsStringSync(stack);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), stack);
    final relative = source.replaceFirst('3.5px', '1rem');
    file.writeAsStringSync(relative);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), relative);
  });

  test(
    'named cards, constraints and images migrate with typed styling',
    () async {
      final file = File('${folder.path}/media.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const tile = a.Card.outlined(borderRadius:a.Radius.md,backgroundColor:'#123',fillWidth:true,
  child:a.Container(constraints:a.BoxConstraints.tight(210,90),
    child:a.Image.network('/lake.png',alt:'Lake',cover:true)));
const more = a.Card.interactive(href:'https://example.org', child:a.Text('Read more'));
""";
      file.writeAsStringSync(source);
      final root = await frameworkRoot();
      await migrate(root, file, write: true);
      final migrated = file.readAsStringSync();
      expect(migrated, contains('borderRadius:8'));
      expect(migrated, contains('backgroundColor: const a.Color(0xff112233)'));
      expect(migrated, contains("a.Image.network('/lake.png'"));
      final css = source.replaceFirst('#123', 'var(--ink)');
      file.writeAsStringSync(css);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), css);
    },
  );

  test(
    'host entry points are diagnosed without rewriting their documents',
    () async {
      for (final name in ['ArcaneWindow', 'ArcaneApp']) {
        final file = File('${folder.path}/root.dart');
        final original =
            """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
a.Widget app(a.ArcaneStylesheet sheet) => a.$name(stylesheet:sheet,home:const a.Text('Notes'));
""";
        file.writeAsStringSync(original);
        await expectLater(
          migrate(await frameworkRoot(), file, write: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'diagnostic',
              contains('web and native entry points'),
            ),
          ),
        );
        expect(file.readAsStringSync(), original);
      }
    },
  );
  test('retains typed container colors and flex policies', () async {
    final file = File('${folder.path}/layout.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
const layout = Row(gapSize: Gap.xl, children: [
  Flexible(fit: FlexFit.tight, child: Container(
    alignment: Alignment.center, color: Color(0xff001122),
    child: Wrap(reverse:true, runAlignment:WrapAlignment.spaceEvenly,
      crossAxisAlignment:WrapCrossAlignment.end, children:[Text('Layout')]),
  )),
]);
""");
    final original = file.readAsStringSync();
    await migrate(await frameworkRoot(), file, write: true);
    expect(
      file.readAsStringSync(),
      original.replaceFirst(
        'arcane_jaspr/arcane_jaspr.dart',
        'arcane_ui/arcane_ui.dart',
      ),
    );
  });
  test('package boundaries report the shortest production path only', () {
    void check(Set<String> deps) =>
        validateDependencies(folder.path, 'app', deps, {'web'});
    expect(() => check({'web'}), throwsFormatException);
    File('${folder.path}/.dart_tool/package_graph.json')
      ..createSync(recursive: true)
      ..writeAsStringSync('''{"packages":[
        {"name":"app","dependencies":["stale"],"devDependencies":["test"]},
        {"name":"test","dependencies":["web"]},
        {"name":"shared","dependencies":["portable"]},
        {"name":"portable","dependencies":["shared"]},
        {"name":"nested","dependencies":["platform"]},
        {"name":"platform","dependencies":["web"]}
      ]}''');
    check({'shared'});
    expect(
      () => check({'shared', 'nested', 'platform'}),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('app -> platform -> web'),
        ),
      ),
    );
  });
  test('rejects a conditional host import', () {
    File('${folder.path}/app.dart').writeAsStringSync(
      "export 'x.dart' if (dart.library.html) 'package:web/web.dart';",
    );
    expect(() => validateImports(folder.path), throwsFormatException);
  });
  test('moves supported constructors and keeps unsupported files intact', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/app.dart');
    const original =
        "import 'package:arcane_jaspr/arcane_jaspr.dart'; Widget build()=>const Button.primary(label:'Go');";
    file.writeAsStringSync(original);
    await migrate(root, file, write: true);
    expect(
      file.readAsStringSync(),
      contains('package:arcane_ui/arcane_ui.dart'),
    );
    final invalid = original.replaceFirst(
      "label:'Go'",
      "label:'Go',attributes:{'data-host':'custom'}",
    );
    file.writeAsStringSync(invalid);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), invalid);
  });
  test(
    'maps text variants and colors, leaving string literals alone',
    () async {
      final file = File('${folder.path}/legacy.dart');
      file.writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
const sample = Column(children:[
 Text.heading('Text.body()',),
 Text.body('Subheading'),
 Text('Detail', color: TextColor.muted),
 Text.truncated('Title'),
 Text('Style', colorCustom:'#123b'),
 Text('Foreground', colorCustom:'#aa88ff'),
 Text.heading3('Smaller',style:TextStyle(fontWeight: FontWeight.w800)),
]);
""");
      await migrate(await frameworkRoot(), file, write: true);
      final value = file.readAsStringSync();
      expect(value, contains("Text.heading('Text.body()',)"));
      expect(value, contains("Text.body('Subheading')"));
      expect(value, contains("Text('Detail', color: TextColor.muted)"));
      expect(value, contains("Text.truncated('Title')"));
      expect(value, contains('Color(0xbb112233)'));
      expect(value, contains('Color(0xffaa88ff)'));
      expect(value, contains('Text.heading3('));
    },
  );
  test('migration rejects a browser-specific conditional export', () async {
    final file = File('${folder.path}/legacy.dart');
    const source =
        "import 'package:arcane_jaspr/arcane_jaspr.dart'; export 'foo.dart' if (dart.library.js_interop) 'package:web/web.dart';";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(await frameworkRoot(), file, write: true),
      throwsFormatException,
    );
    expect(file.readAsStringSync(), source);
  });
  Future<void> prepareSharedProject() async {
    final root = await frameworkRoot();
    File('${folder.path}/pubspec.yaml').writeAsStringSync("""
name: local_fixture
environment:
  sdk: ^3.13.0
dependencies:
  arcane_ui: {path: '$root/packages/arcane_ui'}
""");
    final resolved = await Process.run(Platform.resolvedExecutable, [
      'pub',
      'get',
      '--offline',
    ], workingDirectory: folder.path);
    expect(resolved.exitCode, 0, reason: resolved.stderr.toString());
  }

  test(
    'migrated presses keep navigation, form and selection callbacks',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/mixed.dart');
      const source = r"""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final log = <String>[];
final guide = a.Button.link(label:'Guide',href:'/guide',onPressed:()=>log.add('visit'));
final save = a.Button.primary(type:a.ButtonType.submit,label:'Save',onPressed:()=>log.add('press'));
final restore = a.ButtonProps(type:a.ButtonType.reset,label:'Restore',onPressed:()=>log.add('clear'));
final go = a.Button.outline(action:a.ArcaneInteraction.navigate('/notes',external:false),onPressed:()=>log.add('go'));
final icon = a.IconButton.primary(icon:a.ArcaneIcon.save(),href:'/edit',onPressed:()=>log.add('edit'));
final add = a.Fab(icon:a.ArcaneIcon.plus(),action:a.ArcaneInteraction.navigate('/add'),onPressed:()=>log.add('add'));
final input = a.TextInput(onChanged:(v)=>log.add('changed $v'),onSubmitted:(v)=>log.add('sent $v'));
final choices = a.ArcaneRadioGroup<int>(options:[a.RadioOption(value:3,label:'Three')],onChanged:(n)=>log.add('radio $n'));
final tags = a.ArcaneToggleGroup.multiple(items:[a.ToggleGroupItem.text('new')],onMultiChanged:(v)=>log.add(v.single));
final range = a.ArcaneSlider.range(minValue:1,maxValue:5,onRangeChanged:(l,h)=>log.add('range $l-$h'));
class Button {
  final String href;
  final void Function() onPressed;
  Button({required this.href,required this.onPressed});
}
final local = Button(href:'local',onPressed:(){});
""";
      // Both the source fixture and the actual migrated screen must compile.
      file.writeAsStringSync(
        source +
            r"""
void main() {
  print([guide.href,save.type.name,restore.type.name,go.action!.encode(),icon.href,add.action!.encode(),local.href]);
  input.onChanged!('draft'); input.onSubmitted!('title');
  choices.onChanged!(3); tags.onMultiChanged!({'new'}); range.onRangeChanged!(2,4);
  print(log);
}
""",
      );
      final original = (await runSample(root, file)).trim().split('\n');
      expect(original.first, contains('/guide, submit, reset, nav.go'));
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      final output = file.readAsStringSync();
      expect(output, contains("Button(href:'local',onPressed:(){});"));
      file.writeAsStringSync(
        output +
            r"""
void main() {
  final form=a.FormActions(submit:()=>log.add('submit'),reset:()=>log.add('reset'),child:const a.Text(''));
  final context=a.BuildContext((type)=>type==a.FormActions?form:null,services:a.PlatformServices(),confirm:(_,_)async=>false,notify:(_){});
  final edit=icon.build(context) as a.NavigationAction;
  final plus=add.build(context) as a.NavigationAction;
  print([guide.destination,go.destination,edit.location,plus.location]);
  for(final b in [guide,save,restore,go,edit.button,plus.button]) { b.action(context)!(); }
  print(log);
  log.clear();
  input.onChanged!('draft'); input.onSubmitted!('title');
  choices.select(0); tags.toggle('new'); range.changeRange(2,4);
  print(log);
}
""",
      );
      final after = (await runSample(
        '$root/packages/arcane_ui',
        file,
      )).trim().split('\n');
      expect(after, [
        '[/guide, /notes, /edit, /add]',
        '[visit, press, submit, clear, reset, go, edit, add]',
        original.last,
      ]);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test('an installed CLI retains mixed presses only on old imports', () async {
    await prepareSharedProject();
    final file = File('${folder.path}/press.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as old show Button, ButtonType;
import 'package:arcane_ui/arcane_ui.dart' as shared;
final submit=old.Button(type:old.ButtonType.submit,onPressed:(){});
final link=old.Button.link(href:'/notes',onPressed:(){});
final existing=shared.Button(href:'/unchanged',onPressed:(){});
""";
    file.writeAsStringSync(source);
    await migrate(folder.path, file, write: true);
    final output = file.readAsStringSync();
    expect('preserveDefaultAction: true'.allMatches(output), hasLength(2));
    expect(output, contains("shared.Button(href:'/unchanged',onPressed:(){})"));
  });

  test('browser actions require an explicit replacement and keep the source intact', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/browser.dart');
    for (final (call, hint) in [
      (
        "a.Button(action:a.ArcaneInteraction.navigate('/a', external:true))",
        'Button.action',
      ),
      (
        "a.Fab(icon:a.ArcaneIcon.save(),action:a.ArcaneInteraction.navigate('/a').then(a.ArcaneInteraction.navigateBack))",
        'Fab.action',
      ),
      (
        "a.Button(href:'/a',action:a.ArcaneInteraction.navigate('/b'))",
        'Button.action',
      ),
      ("a.Button(action:ArcaneInteraction.navigate('/a'))", 'Button.action'),
      (
        "a.TextInput(onSubmitted:(_){},onSubmitAction:a.ArcaneInteraction.submitForm('editor'))",
        'onSubmitted',
      ),
      (
        "a.ArcaneRadioGroup<int>(options:[],onChangeAction:a.ArcaneInteraction.clearValue('roles'))",
        'onChanged',
      ),
      (
        "a.ArcaneToggleGroup.multiple(items:[],onChangeAction:a.ArcaneInteraction.noop)",
        'onMultiChanged',
      ),
      (
        "a.ArcaneSlider.range(minValue:2,maxValue:5,onChangeAction:a.ArcaneInteraction.noop)",
        'onRangeChanged',
      ),
    ]) {
      final source =
          """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class ArcaneInteraction {
  static a.ArcaneInteraction navigate(String url)=>a.ArcaneInteraction.navigateBack;
}
final example = $call;
""";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(root, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'guidance',
            contains(hint),
          ),
        ),
      );
      expect(file.readAsStringSync(), source);
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('an installed CLI retains omitted section and toast defaults', () async {
    await prepareSharedProject();
    final file = File('${folder.path}/legacy.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as old show ArcaneCarouselSection, ToastData, Text;
import 'package:arcane_ui/arcane_ui.dart' as shared;
final section=old.ArcaneCarouselSection(title:'Outer',carousel:old.ArcaneCarouselSection(title:'Inner',carousel:old.Text('Items')));
final fixed=old.ToastData(id:'old',message:'Done');
final other=old.ToastData(id:'chosen',message:'Other',position:.topCenter);
final current=shared.ToastData(id:'new',message:'Queue');
""";
    file.writeAsStringSync(source);
    await migrate(folder.path, file, write: true);
    final migrated = file.readAsStringSync();
    expect(
      'padding: const .symmetric(vertical: 64)'.allMatches(migrated),
      hasLength(2),
    );
    expect(
      migrated,
      contains("old.ToastData(position: .bottomRight, id:'old'"),
    );
    expect(migrated, contains("message:'Other',position:.topCenter"));
    expect(migrated, contains("shared.ToastData(id:'new'"));
  });

  test(
    'an installed CLI validates drawer units without the original package',
    () async {
      await prepareSharedProject();
      final file = File('${folder.path}/drawer.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as old show ArcaneDrawer, Text;
import 'package:arcane_jaspr/arcane_jaspr.dart' as shared hide ArcaneDrawer;
import 'package:arcane_jaspr/flutter.dart' as shared show Widget;
import 'package:arcane_ui/arcane_ui.dart' as shared;

class ArcaneDrawer {
  const ArcaneDrawer({required String width});
}

const local = ArcaneDrawer(width: '15em');
final chosen = '40%';
final existing = shared.ArcaneDrawer.left(isOpen:false,width:chosen,child:shared.Text('Existing'));
const panel = old.ArcaneDrawer.right(isOpen:true,width:'35ch',child:old.Text('Tools'));
""";
      file.writeAsStringSync(source);
      await expectLater(
        migrate(folder.path, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'guidance',
            contains('DrawerSize'),
          ),
        ),
      );
      expect(file.readAsStringSync(), source);
      final valid = source.replaceFirst('35ch', 'min(35vw, 24rem)');
      file.writeAsStringSync(valid);
      await migrate(folder.path, file, write: true);
      expect(
        file.readAsStringSync(),
        valid
            .replaceAll(
              'arcane_jaspr/arcane_jaspr.dart',
              'arcane_ui/arcane_ui.dart',
            )
            .replaceFirst(
              'arcane_jaspr/flutter.dart',
              'arcane_ui/arcane_ui.dart',
            ),
      );
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'an installed CLI checks relative imports using the application context',
    () async {
      await prepareSharedProject();
      File('${folder.path}/labels.dart')
          .writeAsStringSync("const title = 'Project';");
      final file = File('${folder.path}/screen.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'labels.dart';
const section = ArcaneAccordion(items:[
  ArcaneAccordionItem(title:title, customContent: ArcaneGap.md()),
]);
""");
      await migrate(folder.path, file, write: true);
      final migrated = file.readAsStringSync();
      expect(migrated, contains('package:arcane_ui/arcane_ui.dart'));
      expect(migrated, contains("import 'labels.dart'"));
      expect(migrated, contains('ArcaneAccordionItem(title:title'));
    },
  );
  test(
    'Ascii palette migration preserves every scheme and seed role',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/palette.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' as art show AsciiScheme, AsciiPalette;
void main() {
  for (final scheme in art.AsciiScheme.values) {
    print([scheme.name,scheme.label,scheme.light.name,scheme.dark.name]);
  }
  for (final color in art.AsciiPalette.values) {
    final s=color.seed;
    print([color.name,color.background,color.foreground,color.cyan,color.violet,
      color.amber,color.green,color.coral,s.primary,s.background,s.secondary,
      s.accent,s.border,s.ring,s.destructive,s.success,s.warning,s.info,s.isDark]);
  }
}
""");
      await migrateRendererSample(root, file);
      expect(file.readAsStringSync(), contains('art.AsciiScheme.values'));
      const css = """
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
final css=AsciiScheme.amber.light.variables;
""";
      file.writeAsStringSync(css);
      await expectLater(
        migrate(root, file, write: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'hint',
            contains('AsciiPalette.variables'),
          ),
        ),
      );
      expect(file.readAsStringSync(), css);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('Ascii motion globals require a scoped ownership decision', () async {
    final file = File('${folder.path}/motion.dart');
    final root = await frameworkRoot();
    const source = """
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' as art;
void stop() { art.AsciiMotion.enabled = false; }
""";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(root, file, write: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'hint',
          contains('AsciiMotionScope'),
        ),
      ),
    );
    expect(file.readAsStringSync(), source);
    file.writeAsStringSync("""
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' as art;
class AsciiMotion { static bool enabled = false; }
final title = art.AsciiText('Title',animated:AsciiMotion.enabled);
""");
    await migrate(root, file, write: true);
    expect(file.readAsStringSync(), contains('animated:AsciiMotion.enabled'));
  });
  test(
    'merges plain imports and preserves explicit Ascii namespaces',
    () async {
      final file = File('${folder.path}/scene.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart';
import 'package:arcane_jaspr_ascii/arcane_jaspr_ascii.dart' as art show AsciiArt;
const scene=AsciiNebula(child:art.AsciiArt('x'));
""");
      await migrate(await frameworkRoot(), file, write: true);
      final source = file.readAsStringSync();
      expect(
        "package:arcane_ui/arcane_ui.dart".allMatches(source),
        hasLength(2),
      );
      expect(source, contains('as art show AsciiArt'));
      expect(source, isNot(contains('arcane_jaspr')));
    },
  );
  test('retains gallery keyboard step, inset and stable identities', () async {
    final file = File('${folder.path}/legacy.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
const board = ArcaneGallery(
  id: 'desk', ariaLabel: 'Photos', draggableTiles: true,
  dragInset: 8, dragKeyboardStep: 12,
  tiles: [ArcaneGalleryTile(dragId: 'lake', media: ArcaneGalleryMedia(
    aspectRatio: 2, src: '/lake.png', srcset: '/lake.png 1x, /large.png 2x',
    thumbHash: 'X0gSOohoh4d/h5eHaH+Z93g=', alt: 'Lake'))],
);
""");
    final original = file.readAsStringSync();
    await migrate(await frameworkRoot(), file, write: true);
    expect(
      file.readAsStringSync(),
      original.replaceAll('arcane_jaspr', 'arcane_ui'),
    );
  });

  test('migrates named icon factories and placement with a button', () async {
    final file = File('${folder.path}/legacy.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
final action = Button.primary(
  label: 'Continue',
  icon: ArcaneIcon.arrowRight(size: IconSize.sm),
  iconPosition: ButtonIconPosition.trailing,
);
""");
    await migrate(await frameworkRoot(), file, write: true);
    expect(
      file.readAsStringSync(),
      contains('ArcaneIcon.arrowRight(size: IconSize.sm)'),
    );
    expect(
      file.readAsStringSync(),
      contains('package:arcane_ui/arcane_ui.dart'),
    );
  });
  test(
    'migrates nested menu callbacks and links while rejecting host actions',
    () async {
      final file = File('${folder.path}/menu.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
final context = ui.ArcaneContextMenu(
  trigger: ui.Button(label:'Record',onPressed:(){}),
  keepOpenOnAction:true,
  items:[ui.MenuItemAction(label:'Pin record',onSelect:(){})],
);
final menu = ui.ArcaneDropdownMenu(
  trigger: ui.Button.outline(label:'Actions'),
  alignment: ui.DropdownAlignment.right,
  keepOpenOnAction:true,
  items:[
    ui.MenuItemLabel(label:'View'),
    ui.MenuItemCheckbox(label:'Pin', checked:false, shortcut:'P', onChanged:(v){}),
    ui.MenuItemSubmenu(label:'Layout',children:[
      ui.MenuItemRadio(group:'layout',label:'List',value:'list',selected:true,onChanged:(v){}),
    ]),
    ui.MenuItemAction(label:'Help',onSelect:(){}),
  ],
);
""";
      final root = await frameworkRoot();
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      expect(
        file.readAsStringSync(),
        source.replaceAll('arcane_jaspr', 'arcane_ui'),
      );
      final linked = source
          .replaceFirst('onSelect:(){}', "href:'/help'")
          .replaceFirst(
            "label:'Help',onSelect:(){}",
            "label:'Help',href:'https://example.org/guide'",
          );
      file.writeAsStringSync(linked);
      await migrate(root, file, write: true);
      expect(
        file.readAsStringSync(),
        linked.replaceAll('arcane_jaspr', 'arcane_ui'),
      );
      final hostAction = linked.replaceFirst("href:'/help'", 'action:null');
      file.writeAsStringSync(hostAction);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), hostAction);
    },
  );

  test('migrates positioned toast actions with explicit callbacks', () async {
    final file = File('${folder.path}/toast.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
final data = ui.ToastData(id:'one',message:'Archived',duration:0);
final result = ui.ArcaneToast(
  message:'Archived',variant:ui.ToastVariant.success,position:ui.ToastPosition.topCenter,
  duration:0,action:ui.ToastAction(label:'Undo',onPressed:(){}),
);
""");
    await migrate(await frameworkRoot(), file, write: true);
    expect(
      file.readAsStringSync(),
      contains('package:arcane_ui/arcane_ui.dart'),
    );
    expect(
      file.readAsStringSync(),
      contains("ui.ToastAction(label:'Undo',onPressed:(){})"),
    );
  });

  test(
    'global queue migrations explain ownership and preserve the original',
    () async {
      final file = File('${folder.path}/queue.dart');
      for (final expression in [
        'ui.ArcaneSonner()',
        'ui.ArcaneToast.container()',
        "ui.ArcaneSonner.info('Done')",
        "ui.toast.success('Done')",
        'ui.ToastManager.instance',
      ]) {
        final code =
            "import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;\n"
            'final result = $expression;\n';
        file.writeAsStringSync(code);
        await expectLater(
          migrate(await frameworkRoot(), file, write: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'guidance',
              contains('ArcaneSonner(manager: notices)'),
            ),
          ),
        );
        expect(file.readAsStringSync(), code);
      }
    },
  );

  test(
    'spinner and shortcut migration keeps local declarations intact',
    () async {
      final file = File('${folder.path}/indicators.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
class ArcaneSpinner { const ArcaneSpinner({required String size}); }
const local = ArcaneSpinner(size:'10px');
const busy = ui.ArcaneSpinner(size:'18px',color:'#ff000080');
const loading = ui.ArcaneLoadingSpinner(size:'28px');
final keys = ui.ArcaneKbd.shortcut('Control + S');
""");
      final original = file.readAsStringSync();
      final root = await frameworkRoot();
      await migrate(root, file, write: true);
      final result = file.readAsStringSync();
      expect(result, contains("local = ArcaneSpinner(size:'10px')"));
      expect(
        result,
        contains(
          'ui.ArcaneSpinner(size:18.0,color: const ui.Color(0x80ff0000))',
        ),
      );
      expect(result, contains('ui.ArcaneLoadingSpinner(size:28.0)'));
      expect(result, contains("ui.ArcaneKbd.shortcut('Control + S')"));
      final css = original.replaceFirst('18px', '1.25rem');
      file.writeAsStringSync(css);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), css);
    },
  );

  test(
    'migrates skeleton lengths and separator colors only for resolved widgets',
    () async {
      final file = File('${folder.path}/skeletons.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class ArcaneSkeleton { const ArcaneSkeleton({required String width}); }
const unrelated=ArcaneSkeleton(width:'65%');
const line=a.ArcaneSkeleton.line(width:'62.5%');
const portrait=a.ArcaneSkeleton.circle(height:'32px');
const copy=a.ArcaneSkeletonText(lines:2,lineHeight:'14px');
const label=a.ArcaneSeparator.withLabel(label:'More',color:'#3698');
""");
      final source = file.readAsStringSync(), root = await frameworkRoot();
      await migrate(root, file, write: true);
      final result = file.readAsStringSync();
      expect(result, contains("unrelated=ArcaneSkeleton(width:'65%')"));
      expect(result, contains('a.ArcaneSkeleton.line(widthFactor: 0.625)'));
      expect(result, contains('height:32.0'));
      expect(result, contains('lineHeight:14.0'));
      expect(result, contains('color: const a.Color(0x88336699)'));
      final invalid = source.replaceFirst('62.5%', '125%');
      file.writeAsStringSync(invalid);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), invalid);
    },
  );

  test('avatar migration rewrites only resolved literal colors', () async {
    final file = File('${folder.path}/avatars.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
class ArcaneAvatar { const ArcaneAvatar({required String borderColor}); }
const local = ArcaneAvatar(borderColor:'#abc');
const face = ui.ArcaneAvatar.rounded(borderColor:'#aabbcc',showStatus:true,statusColor:'#2468');
const badge = ui.ArcaneAvatarBadge(color:'#ff000080');
""");
    final original = file.readAsStringSync();
    final root = await frameworkRoot();
    await migrate(root, file, write: true);
    final result = file.readAsStringSync();
    expect(result, contains("local = ArcaneAvatar(borderColor:'#abc')"));
    for (final argb in ['ffaabbcc', '88224466', '80ff0000']) {
      expect(result, contains('const ui.Color(0x$argb)'));
    }
    final css = original.replaceFirst('#2468', 'var(--status)');
    file.writeAsStringSync(css);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), css);
  });

  test(
    'migrates providers and time controls while preserving web styling',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/form.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
import 'package:arcane_jaspr/component/input/time_picker.dart';
final time = ArcaneFieldMapProvider<TimeOfDay>(
  defaultValue:const TimeOfDay(hour:9,minute:30),storage:{});
final details = ArcaneFormProvider(builder:(form)=>ArcaneFormSection(children:[
  ArcaneTimeField(provider:time,name:'Start'),
  ArcaneTimePicker(value:time.currentValue,minuteInterval:15),
  ArcaneInput.textField(name:'Detail',getter:()async=>'',setter:(value)async{}),
  Button(label:'Accept',onPressed:form.submit),
]));
""";
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      expect(file.readAsStringSync(), isNot(contains('arcane_jaspr')));
      expect(
        'package:arcane_ui/arcane_ui.dart'.allMatches(file.readAsStringSync()),
        hasLength(1),
      );
      final styled = source.replaceFirst('minuteInterval:15', 'styles:null');
      file.writeAsStringSync(styled);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), styled);
    },
  );

  test('navigation rewrites resolved pixel widths and rejects relative expressions', () async {
    final root = await frameworkRoot();
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const pages=ArcaneNavDropdown(label:'Pages',width:'268px',content:ArcaneDropdownDivider());
""";
    final file = File('${folder.path}/pages.dart')..writeAsStringSync(source);
    await migrate(root, file, write: true);
    expect(file.readAsStringSync(), contains('width:268.0'));
    final relative = source.replaceFirst('268px', '60vw');
    file.writeAsStringSync(relative);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), relative);
  });

  test('sidebar and nested contents preserve routing arguments', () async {
    final root = await frameworkRoot();
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const sidebar = ArcaneSidebar(rightSide:true,children:[
  ArcaneSidebarGroup(label:'Pages',children:[
    ArcaneSidebarItem(label:'Inbox',href:'/inbox',selected:true),
    ArcaneSidebarSubMenu(label:'Docs',children:[
      ArcaneToc(entries:[TocEntry(id:'a',text:'First',depth:2)]),
    ]),
  ]),
]);
""";
    final file = File('${folder.path}/navigation.dart')
      ..writeAsStringSync(source);
    await migrate(root, file, write: true);
    expect(
      file.readAsStringSync(),
      source.replaceFirst(
        'arcane_jaspr/arcane_jaspr.dart',
        'arcane_ui/arcane_ui.dart',
      ),
    );
    final css = source.replaceFirst(
      "ArcaneToc(entries",
      "ArcaneToc(classPrefix:'nav',entries",
    );
    file.writeAsStringSync(css);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), css);
  });

  test(
    'dialog migration keeps typed callbacks and the confirmation phrase',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/dialogs.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
final prompts=[
  ArcaneDialog(id:'confirm',alert:true,escapeCloses:false,child:Text('Ready?')),
  ArcaneSheet(id:'notes',isOpen:true,focusTrap:false,child:Text('Notes')),
  ArcaneSheet.end(id:'details',isOpen:false,maxWidth:'360px',titleTrailing:Text('Info'),child:Text('End')),
  ArcaneSheet.top(isOpen:false,showBackdrop:false,child:Text('Top')),
  ArcaneSheet.bottom(isOpen:false,showDragHandle:false,child:Text('Bottom')),
  ArcaneDrawer.left(isOpen:false,width:'320px',child:Text('Left')),
  ArcaneDrawer.right(isOpen:false,width:'clamp(240px, 50vw, 32rem)',height:'calc(60% - 1rem)',child:Text('Formula')),
  ArcaneDrawer.right(isOpen:false,size:DrawerSize.sm,child:Text('Right')),
  ArcaneDrawer.right(isOpen:false,width:'40vw',height:'60vmin',child:Text('Sized')),
  ArcaneDrawer.bottom(isOpen:false,width:'75vmax',height:'40%',child:Text('Lower')),
  ArcaneDrawer(id:'drawer',isOpen:false,restoreFocus:false,child:Text('Tools')),
  ArcaneCommand(id:'find',escapeCloses:false,focusTrap:false,restoreFocus:false,groups:[CommandGroup(heading:'Files',items:[
    CommandItem(label:'Save',keywords:['write'],onSelect:(){}),
  ])]),
  DialogText(title:'Notes',maxLines:3,onConfirm:(value){}),
  DialogEmail(title:'Email',onConfirm:(value){}),
  ConfirmText(title:'Reset',confirmPhrase:'Reset',onConfirm:(value){}),
  DialogDate(title:'Date',onConfirm:(date){}),
  DialogDateMulti(title:'Dates',onConfirm:(dates){}),
  DialogDateRange(title:'Window',onConfirm:(span){}),
  DialogTime(title:'Time',onConfirm:(time){}),
];
""";
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      expect(
        file.readAsStringSync(),
        source
            .replaceFirst("maxWidth:'360px'", 'maxWidth:360.0')
            .replaceFirst(
              'arcane_jaspr/arcane_jaspr.dart',
              'arcane_ui/arcane_ui.dart',
            ),
      );
    },
  );

  test(
    'drawer migration leaves unsupported CSS and computed lengths untouched',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/drawer.dart');
      for (final argument in [
        "width:'calc(60% - 1em)'",
        "width:'clamp(10px, 20rem)'",
        "height:'calc(100% - 1rem) extra'",
        "height:'0%'",
        "width:'0vw'",
        "height:'20vh extra'",
        'width:chosen',
      ]) {
        final original =
            """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
String chosen = '90vw';
final panel=ui.ArcaneDrawer.left(isOpen:false,$argument,child:ui.Text('Tools'));
""";
        file.writeAsStringSync(original);
        await expectLater(
          migrate(root, file, write: true),
          throwsA(
            isA<FormatException>().having(
              (e) => e.message,
              'guidance',
              contains('DrawerSize'),
            ),
          ),
        );
        expect(file.readAsStringSync(), original);
      }
    },
  );

  test(
    'migrates rail spacing and colors alongside panel constructors',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/rail.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const rail=ArcaneScrollRail.right(width:'220px',topOffset:'0px',bottomOffset:'12px',
  padding:'4px 8px',background:'#fed',children:[Text('Index')]);
final split=ArcaneResizable.sidebarLayout(sidebar:rail,content:ArcaneBox.card(child:Text('Report')));
""";
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      final converted = file.readAsStringSync();
      for (final item in [
        'width:220.0',
        'topOffset:0.0',
        'bottomOffset:12.0',
        '0xffffeedd',
        'EdgeInsets.symmetric',
        'ArcaneResizable.sidebarLayout',
      ]) {
        expect(converted, contains(item));
      }
      final manual = source.replaceFirst('220px', '22vw');
      file.writeAsStringSync(manual);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), manual);
    },
  );
  test('card migration converts lengths and color literals by owner', () async {
    final root = await frameworkRoot();
    final file = File('${folder.path}/cards.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const cards=StatCardRow(gap:'8px',cards:[
  StatCard(label:'Time',value:'1'),
  CtaCard(title:'Next',ctaText:'Open',height:'220px',accentColor:'#126'),
  TestimonialCard(quote:'Good',authorName:'Jo',accentColor:'#aabbcc'),
  FeatureCard(title:'Read',description:'Guide',accentColor:'#1234'),
]);
""";
    file.writeAsStringSync(source);
    await migrate(root, file, write: true);
    final converted = file.readAsStringSync();
    for (final value in [
      'gap:8.0',
      'height:220.0',
      '0xff112266',
      '0xffaabbcc',
      '0x44112233',
    ]) {
      expect(converted, contains(value));
    }
    final needsReview = source.replaceFirst('220px', '40vh');
    file.writeAsStringSync(needsReview);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), needsReview);
  });

  test('migrates named switches, checkboxes and pagination without dropping options', () async {
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
const fields = [
  a.ArcaneCheckbox.warning(checked:true,id:'pick',group:'rows',value:'123',ariaLabel:'Pick row',size:a.ComponentSize.sm),
  a.ArcaneToggleSwitch.success(value:true,group:'alerts',itemValue:'push',label:'Send',labelLeft:true),
  a.ArcanePagination.simple(currentPage:1,totalPages:2,size:a.PaginationSize.lg),
  a.ArcanePagination(currentPage:5,totalPages:20,variant:a.PaginationStyle.ghost),
];
""";
    final root = await frameworkRoot();
    final file = File('${folder.path}/pages.dart')..writeAsStringSync(source);
    await migrate(root, file, write: true);
    expect(
      file.readAsStringSync(),
      source.replaceFirst(
        'arcane_jaspr/arcane_jaspr.dart',
        'arcane_ui/arcane_ui.dart',
      ),
    );
    final styled = source.replaceFirst(
      "checked:true",
      "checked:true,styles:null",
    );
    file.writeAsStringSync(styled);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), styled);
  });

  test('carousel CSS stays in the Jaspr host', () async {
    final file = File('${folder.path}/carousel.dart');
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
const gallery = ui.ArcaneInfiniteCarousel.withClass(trackClass:'news',children:[]);
""";
    file.writeAsStringSync(source);
    await expectLater(
      migrate(await frameworkRoot(), file, write: true),
      throwsA(
        isA<FormatException>().having(
          (e) => e.message,
          'diagnostic',
          contains('ArcaneApp.carouselTrackClasses'),
        ),
      ),
    );
    expect(file.readAsStringSync(), source);
  });
  test('page shells and layout controls keep portable arguments', () async {
    const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
const page = ArcanePage(title:'Inbox',width:ArcanePageWidth.reading,
  actions:[ButtonGroup(children:[Button(label:'Save')])],
  body:ArcaneDirection(value:ArcaneDirectionValue.rtl,children:[
    Section(titleText:'Progress',showDivider:true,children:[
      Carpet(children:[FancyProgressBar(value:.5),Gutter.medium()]),
      ButtonPanel(children:[Button(label:'Next')]),
    ]),
  ]));
""";
    final root = await frameworkRoot();
    final file = File('${folder.path}/page.dart')..writeAsStringSync(source);
    await migrate(root, file, write: true);
    expect(
      file.readAsStringSync(),
      source.replaceFirst(
        'arcane_jaspr/arcane_jaspr.dart',
        'arcane_ui/arcane_ui.dart',
      ),
    );
    final styled = source.replaceFirst(
      'ArcanePage(title:',
      "ArcanePage(classes:'manual',title:",
    );
    file.writeAsStringSync(styled);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), styled);
  });

  test(
    'migrates Markdown and table cells without changing their data',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/report.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart';
final report=Column(children:[
  const Bar(titleText:'Report'),
  const Markdown('## Hours'),
  const StaticTable(headers:['A'],rows:[[Text('B')]],stickyHeader:true),
  KeyValueTable(rows:[KeyValueRow.text('A','B')]),
  const Expander(header:Text('Notes'),child:Tile(titleText:'Read')),
]);
""";
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      expect(
        file.readAsStringSync(),
        source.replaceFirst(
          'arcane_jaspr/arcane_jaspr.dart',
          'arcane_ui/arcane_ui.dart',
        ),
      );
    },
  );

  test('migrates typed choices and date ranges', () async {
    final file = File('${folder.path}/choices.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart';
final controls = Column(children:[
  ArcaneRadioGroup<int>(options:[RadioOption(value:1,label:'First')],value:1),
  ArcaneCombobox<int>(options:[ComboboxOption(value:1,label:'One')]),
  ArcaneToggleGroup.multiple(items:[ToggleGroupItem.text('Notes')]),
  ArcaneDatePicker.range(rangeValue: DateRange(start: DateTime(2026), end: DateTime(2027))),
]);
""");
    await migrate(await frameworkRoot(), file, write: true);
    expect(
      file.readAsStringSync(),
      contains('package:arcane_ui/arcane_ui.dart'),
    );
    expect(file.readAsStringSync(), contains('ArcaneDatePicker.range('));
  });
  test(
    'maps literal dimensions and colors without guessing relative sizes',
    () async {
      final file = File('${folder.path}/design.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
const bar = ui.ArcaneProgressBar(value:.4, indicatorColor:'#f00',trackColor:'#4589');
const ring = ui.ArcaneCircularProgress(value:.5,size:'48px',strokeWidth:'4.5px',fillColor:'#ff00ff');
const note = ui.TextSpan('Note', colorCustom:'#222');
const radio = ui.ArcaneRadioGroup<int>(options:[],gap:'10px');
""");
      final original = file.readAsStringSync();
      final root = await frameworkRoot();
      await migrate(root, file, write: true);
      final source = file.readAsStringSync();
      expect(source, contains('indicatorColor: const ui.Color(0xffff0000)'));
      expect(source, contains('trackColor: const ui.Color(0x99445588)'));
      expect(source, contains('size:48.0,strokeWidth:4.5'));
      expect(
        source,
        contains('style: const ui.TextStyle(color: ui.Color(0xff222222))'),
      );
      expect(source, contains('gap:10.0'));
      final relative = original.replaceFirst('48px', '3em');
      file.writeAsStringSync(relative);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), relative);
    },
  );

  test(
    'rewrites resolved range and icon controls without changing local names',
    () async {
      final file = File('${folder.path}/controls.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
class IconButton { const IconButton(); }
const local = IconButton();
class Icons { static const check = 1; }
const mark = Icons.check;
final popup = a.IconButtonMenu(icon:a.Icons.moreHorizontal, items:[]);
final linked = a.IconButton(icon:a.Icons.check(),tooltip:'Approve',href:'/review');
const tip = 'onChanged showValues';
final range = a.ArcaneRangeSlider(minValue:1,maxValue:3,showValues:false,onChanged:(low,high){});
final ghost = a.IconButton(icon:a.ArcaneIcon.save(),semanticLabel:'Save');
final named = a.IconButton.primary(size:a.ButtonSize.iconLg,icon:a.ArcaneIcon.save());
""");
      await migrate(await frameworkRoot(), file, write: true);
      final after = file.readAsStringSync();
      expect(after, contains('const local = IconButton();'));
      expect(after, contains('const mark = Icons.check;'));
      expect(
        after,
        contains(
          'a.IconButtonMenu(icon:a.ArcaneIcon.moreHorizontal, items:[])',
        ),
      );
      expect(
        after,
        contains(
          "a.IconButton(icon:a.ArcaneIcon.check(),tooltip:'Approve',href:'/review')",
        ),
      );
      expect(after, contains("'onChanged showValues'"));
      expect(
        after,
        contains(
          'a.ArcaneSlider.range(minValue:1,maxValue:3,showValue:false,onRangeChanged:',
        ),
      );
      expect(
        after,
        contains(
          'a.Button(variant: a.ButtonVariant.ghost, size: a.ButtonSize.icon, icon:',
        ),
      );
      expect(
        after,
        contains('a.Button.primary(size:a.ButtonSize.iconLg,icon:'),
      );
    },
  );
  test(
    'component migration checks all 31 changed default signatures',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/defaults.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
void main() {
  const child = a.Text('Example');
  final section = a.ArcaneCarouselSection(title:'Section',carousel:child);
  final narrow = a.ArcaneCarouselSection(title:'Narrow',carousel:child,padding:'12px');
  final chart = a.ArcaneChart(points:[]);
  final ring = a.ArcaneCircularProgress(value:.5);
  final disclosure = a.ArcaneDisclosureGroup(items:[]);
  final field = a.ArcaneFieldLabel('Name');
  final custom = a.ArcaneFieldLabel.child(child);
  final hero = a.ArcaneHeroCarousel(children:[child]);
  final loop = a.ArcaneInfiniteCarousel(children:[child]);
  final radio = a.ArcaneRadioGroup<int>(options:[]);
  final scroll = a.ArcaneScrollArea(child:child);
  final rail = a.ArcaneScrollRail(children:[child]);
  final left = a.ArcaneScrollRail.left(children:[child]);
  final right = a.ArcaneScrollRail.right(children:[child]);
  final layout = a.ArcaneScrollRailLayout(rail:rail,child:child);
  final sheets = [
    a.ArcaneSheet(isOpen:true,child:child),
    a.ArcaneSheet.bottom(isOpen:true,child:child),
    a.ArcaneSheet.end(isOpen:true,child:child),
    a.ArcaneSheet.top(isOpen:true,child:child),
  ];
  final collection = a.Collection();
  final column = a.Column();
  final cta = a.CtaCard(title:'Title',ctaText:'Try');
  final dates = a.DialogDateMulti(title:'Dates',onConfirm:(_){});
  final flex = a.Flex(direction:a.Axis.horizontal);
  final icon = a.Icon(a.Icons.check,label:'Done');
  const large = a.Icon(a.ArcaneIcon.save,size:a.IconSize.xl,color:'#345');
  final explicit = a.ToastData(id:'e',message:'Saved',position:a.ToastPosition.topCenter);
  final grouped = a.ArcaneDisclosureGroup(items:[],gap:'14px');
  final price = a.PricingCard();
  final compact = a.PricingCard.compact(title:'Title',price:'Free');
  final row = a.Row();
  final search = a.Search();
  final stack = a.Stack();
  final toast = a.ToastData(id:'t',message:'Done');
  final wrap = a.Wrap();
  print([field.trailing.length,custom.trailing.length,collection.children.length,
    column.children.length,dates.values.length,flex.children.length,
    price.features.length,price.excludedFeatures.length,compact.features.length,
    compact.excludedFeatures.length,row.children.length,search.results.length,
    stack.children.length,wrap.children.length,toast.position.name]);
  print([for (final sheet in sheets) [sheet.position.name,sheet.escapeCloses,
    sheet.focusTrap,sheet.restoreFocus,sheet.showDragHandle]]);
  print([section.backgroundColor,for (final sheet in sheets) sheet.maxWidth]);
  Object spacing(dynamic value) => value is String
      ? value
      : [value.top,value.right,value.bottom,value.left];
  print([spacing(section.padding),spacing(narrow.padding),chart.color,ring.size,ring.strokeWidth,
    disclosure.gap,hero.height,loop.gap,radio.gap,scroll.scrollbarSize,layout.headerHeight,
    cta.height,icon.size,icon.label,large.size,explicit.position.name,grouped.gap]);
  for(final r in [rail,left,right]) {print([r.topOffset,r.bottomOffset,spacing(r.padding)]);}
}
""");
      final before = (await runSample(root, file)).trim().split('\n');
      expect(before[2], '[var(--card), null, null, null, null]');
      expect(
        before[3],
        '[4rem, 12px, var(--primary), null, null, 0.5rem, 400px, 1.5rem, 0.5rem, 8px, 0px, 420px, IconSize.md, Done, IconSize.xl, topCenter, 14px]',
      );
      expect(before.skip(4), List.filled(3, '[0px, 0px, 1rem]'));
      await migrate(root, file, write: true);
      final after = (await runSample(
        '$root/packages/arcane_ui',
        file,
      )).trim().split('\n');
      // Empty inputs, the initial toast position and all four sheet contracts.
      expect(after.take(2), before.take(2));
      expect(after[2], '[null, Infinity, Infinity, Infinity, Infinity]');
      expect(
        after[3],
        '[[64.0, 0.0, 64.0, 0.0], [12.0, 0.0, 12.0, 0.0], null, 64.0, 6.0, 8.0, 400.0, 24.0, 8.0, 8.0, 0.0, 420.0, 20.0, Done, 32.0, topCenter, 14.0]',
      );
      expect(
        after.skip(4),
        List.filled(3, '[0.0, 0.0, [16.0, 16.0, 16.0, 16.0]]'),
      );
      final migrated = file.readAsStringSync();
      expect(migrated, contains('a.Icon.catalogue(a.ArcaneIcon.check'));
      expect(migrated, contains('tint:const .new(0xff334455)'));
      expect(migrated, contains('a.ToastData(position: .bottomRight,'));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'selective icon imports and carousel defaults preserve caller choices',
    () async {
      final root = await frameworkRoot();
      final file = File('${folder.path}/selective.dart');
      const source = """
import 'package:arcane_jaspr/arcane_jaspr.dart' as a show Icon, Icons, ArcaneIcon, ArcaneCarouselSection, Text;
class Icon { const Icon(); }
const local = Icon();
final mark=a.Icon(a.Icons.check);
const small=a.ArcaneCarouselSection(title:'Narrow',carousel:a.Text('Items'),padding:'7px');
const banner=a.ArcaneCarouselSection(title:'Cards',carousel:a.Text('Cards'),backgroundColor:'var(--card)');
""";
      file.writeAsStringSync(source);
      await migrate(root, file, write: true);
      final result = file.readAsStringSync();
      expect(result, contains('const local = Icon();'));
      expect(result, contains('a.Icon.catalogue(a.ArcaneIcon.check)'));
      expect(result, contains('backgroundColor:null'));
      expect(
        result,
        contains('const .symmetric(horizontal: 0.0, vertical: 7.0)'),
      );
      expect(result, contains('padding: const .symmetric(vertical: 64)'));
      for (final input in [
        source.replaceFirst(
          'a.Icons.check)',
          "a.Icons.check,color:'var(--ink)')",
        ),
        source.replaceFirst(
          "title:'Cards'",
          "title:'Cards',padding:'calc(3% + 2px)'",
        ),
      ]) {
        file.writeAsStringSync(input);
        await expectLater(
          migrate(root, file, write: true),
          throwsFormatException,
        );
        expect(file.readAsStringSync(), input);
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test('converts resolved carousel dimensions and section colors', () async {
    final file = File('${folder.path}/carousel.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final cards=a.CardCarousel(height:'170px',padding:'8px 16px',children:[]);
final section=a.ArcaneCarouselSection(title:'Recent',carousel:cards,padding:'24px',backgroundColor:'#333');
final hero=a.ArcaneHeroCarousel(height:'100px',children:[]);
""");
    await migrate(await frameworkRoot(), file, write: true);
    final after = file.readAsStringSync();
    expect(after, contains('height:170.0'));
    expect(after, contains('height:100.0'));
    expect(
      after,
      contains('const a.EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0)'),
    );
    expect(after, contains('const a.Color(0xff333333)'));
  });

  test(
    'migrates scroll dimensions, padding, inks and typed browsing controls',
    () async {
      final file = File('${folder.path}/browsing.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final section=a.ArcaneScrollArea.vertical(height:'250px',maxHeight:'390px',padding:'4px 10px 12px 0',
  thumbColor:'#1234', child:a.Column(children:[
    a.ArcaneTabBar(tabs:[a.ArcaneTabBarItem(label:'Search')],selectedIndex:0,onChanged:(_){ }),
    a.Search(results:[a.SearchResult(title:'Found')]),
    a.ArcaneRadio(selected:false),
    a.ArcaneVirtualScroll<int>(items:[1,2],height:'120px',itemHeight:32,itemBuilder:(_,n,_)=>a.Text(n.toString())),
  ]));
""");
      final root = await frameworkRoot();
      final source = file.readAsStringSync();
      await migrate(root, file, write: true);
      final migrated = file.readAsStringSync();
      expect(migrated, contains('height:250.0,maxHeight:390.0'));
      expect(
        migrated,
        contains('const a.EdgeInsets.fromLTRB(0.0, 4.0, 10.0, 12.0)'),
      );
      expect(migrated, contains('thumbColor: const a.Color(0x44112233)'));
      expect(migrated, contains('height:120.0'));
      final bad = source.replaceFirst('250px', '75vh');
      file.writeAsStringSync(bad);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), bad);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test('migrates named dialog actions and empty state presets', () async {
    final file = File('${folder.path}/feedback.dart')
      ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as a;
final list = [
  a.ArcaneConfirmDialog(title:'Reset?',message:'Clear data',destructive:true,onCancel:(){},onConfirm:(){}),
  const a.ArcaneAlertDialog(title:'Draft',message:'Saved',buttonText:'Done'),
  a.ArcaneEmptyState.noResults(variant:a.EmptyStateStyle.compact,size:a.EmptyStateSize.sm),
];
""");
    await migrate(await frameworkRoot(), file, write: true);
    final migrated = file.readAsStringSync();
    expect(
      migrated,
      contains("import 'package:arcane_ui/arcane_ui.dart' as a;"),
    );
    expect(migrated, contains('destructive:true,onCancel:(){},onConfirm:(){}'));
    expect(migrated, contains('a.EmptyStateStyle.compact'));
  });
  test(
    'uses resolved owners for badge colors and field label widths',
    () async {
      final file = File('${folder.path}/fields.dart')
        ..writeAsStringSync("""
import 'package:arcane_jaspr/arcane_jaspr.dart' as ui;
class ArcaneStatusBadge {
  const ArcaneStatusBadge({String? background});
}
const local = ArcaneStatusBadge(background:'#123');
const group=ui.ArcaneFieldSet(disabled:true,children:[
  ui.ArcaneFieldLegend('Details',variant:ui.FieldLegendVariant.label),
  ui.ArcaneFieldSeparator(text:'or'),
  ui.ArcaneFormField(labelWidth:'144px',orientation:ui.FieldOrientation.responsive,children:[
    ui.ArcaneFieldLabel('Name',required:true),
    ui.ArcaneFieldContent(children:[ui.TextInput(),ui.ArcaneFieldDescription('Required'),ui.ArcaneFieldError.list(['Empty'])]),
  ]),
  ui.ArcaneAlert.warning(title:'Check the input',dismissible:true),
  ui.ArcaneStatusBadge(label:'Pending',accentColor:'#246',background:'#abc8',borderColor:'#123456',labelColor:'#223344ff'),
]);
""");
      final original = file.readAsStringSync();
      final root = await frameworkRoot();
      await migrate(root, file, write: true);
      final result = file.readAsStringSync();
      expect(result, contains('labelWidth:144.0'));
      expect(result, contains("ArcaneStatusBadge(background:'#123')"));
      for (final value in ['ff224466', '88aabbcc', 'ff123456', 'ff223344']) {
        expect(result, contains('const ui.Color(0x$value)'));
      }
      final relative = original.replaceFirst('144px', '9rem');
      file.writeAsStringSync(relative);
      await expectLater(
        migrate(root, file, write: true),
        throwsFormatException,
      );
      expect(file.readAsStringSync(), relative);
    },
  );
  test('generation protects existing directories', () async {
    await expectLater(
      generate(await frameworkRoot(), folder.path),
      throwsA(isA<FileSystemException>()),
    );
  });
}
