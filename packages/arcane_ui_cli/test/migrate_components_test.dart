import 'dart:io';

import 'package:arcane_ui_cli/arcane_ui_cli.dart';
import 'package:arcane_ui_cli/src/migration.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'cli_test.dart' show migrateRendererSample;

void main() {
  test('migrates direct component and renderer imports used in applications', () async {
    final root = await frameworkRoot();
    final dir = Directory.systemTemp.createTempSync('direct_components_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'controls.dart'))
      ..writeAsStringSync("""
import 'package:arcane_jaspr/component/card/flexi_cards.dart' as cards;
import 'package:arcane_jaspr/component/input/native_select.dart' as n show ArcaneNativeSelect, ArcaneNativeSelectOption;
import 'package:arcane_jaspr/component/view/slot_counter.dart' as counter;
import 'package:arcane_jaspr/component/view/check_list.dart' as list;
import 'package:arcane_jaspr/component/view/spec_row.dart' as spec;
import 'package:arcane_jaspr/core/props/command_props.dart' as props show CommandItemProps;
import 'package:arcane_jaspr/component/input/button.dart' as control;
import 'package:arcane_jaspr/component/typography/text.dart' as label;
class ArcaneNativeSelect { const ArcaneNativeSelect(); }
void main() {
  final choices = <String>[];
  const options = <n.ArcaneNativeSelectOption>[n.ArcaneNativeSelectOption(label:'Blue',value:'b')];
  final n.ArcaneNativeSelect selector=n.ArcaneNativeSelect(options:options,label:'Ink',onChanged:choices.add);
  selector.onChanged!('b');
  const panel = cards.ArcaneFlexiCards(items:[],gap:'12px',minCardWidth:'112px');
  const row = spec.ArcaneSpecRow.highlight(label:'Size',value:'1 TB',labelColor:'#f2b');
  const feature = list.ArcaneFeatureRow.excluded(feature:'Backups',iconSize:'18px');
  const checks = list.ArcaneCheckList(items:['one'],alignItems:'flex-start',listGap:'4px');
  const metrics = counter.ArcaneSlotCounterRow(counters:[],justifyContent:'center',gap:'12px');
  const item = props.CommandItemProps(label:'Save');
  const button = control.Button.primary(label:'Send');
  const text = label.Text('Hello', colorCustom:'#123456');
  print([choices,selector.fullWidth,selector.options.first.label,panel.items.length,
    row.highlight,feature.included,checks.items,metrics.wrap,item.label,button.label,text.data,
    const ArcaneNativeSelect().runtimeType]);
}
""");
    await migrateRendererSample(root, file);
    final result = file.readAsStringSync();
    expect(result, contains('show ArcaneSelect, ArcaneSelectOption;'));
    expect(result, contains('const ArcaneNativeSelect().runtimeType'));
    expect(result, contains('props.CommandItem('));
    expect(result, contains('gap:12.0,minCardWidth:112.0'));
    expect(result, contains('highlight: true'));
    expect(result, contains('included: false'));
    expect(result, contains('alignItems:.start,listGap:4.0'));
    expect(result, contains('justifyContent:.center,gap:12.0'));
    expect(result, contains('label.Color(0xff123456)'));
    expect(result, isNot(contains('package:arcane_jaspr/')));
    const bad =
        "import 'package:arcane_jaspr/component/input/native_select.dart'; const x=ArcaneNativeSelect(options:[],styles:null);";
    file.writeAsStringSync(bad);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), bad);
  }, timeout: const Timeout(Duration(minutes: 8)));

  test('migrates palette choices and literal decorations without losing values', () async {
    final root = await frameworkRoot();
    final dir = Directory.systemTemp.createTempSync('direct_tokens_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File(p.join(dir.path, 'tokens.dart'))
      ..writeAsStringSync("""
import 'package:arcane_jaspr/util/auth/password_policy.dart';
import 'package:arcane_jaspr/util/appearance/colors.dart' show Colors;
import 'package:arcane_jaspr/util/style_types/spacing.dart' show Spacing;
import 'package:arcane_jaspr/component/support/icons.dart' show IconData, Icons, IconSize;
import 'package:arcane_jaspr/core/decoration/arcane_decoration.dart' as d show ArcaneDecoration, Elevation;
import 'package:arcane_jaspr_shadcn/arcane_jaspr_shadcn.dart' as s show ShadcnTheme;
void main() {
  final IconData check = Icons.check;
  const surface = d.ArcaneDecoration(color:'#abc', border:'2px dashed #1234',paddingCustom:'8px 4px', elevation:d.Elevation.md);
  final copy = surface.copyWith(color:'#ffeedd');
  print([PasswordPolicy.medium.isValid('Example1'),Colors.red.hex,Spacing.md.value,
    check().runtimeType == check(size:IconSize.sm).runtimeType, s.ShadcnTheme.midnight.name,copy.elevation?.name]);
}
""");
    await migrateRendererSample(root, file);
    final updated = file.readAsStringSync();
    expect(updated, contains('ArcaneIcon.check'));
    expect(updated, contains('const .new(0xffaabbcc)'));
    expect(
      updated,
      contains('const .all(width: 2.0, color: .new(0x44112233), dashed: true)'),
    );
    expect(
      updated,
      contains('padding:const .symmetric(horizontal: 4.0, vertical: 8.0)'),
    );
    expect(updated, contains("copyWith(color:const .new(0xffffeedd))"));
    const bad =
        "import 'package:arcane_jaspr/core/decoration/arcane_decoration.dart'; const x=ArcaneDecoration(border:'2px dotted var(--accent)');";
    file.writeAsStringSync(bad);
    await expectLater(migrate(root, file, write: true), throwsFormatException);
    expect(file.readAsStringSync(), bad);
  }, timeout: const Timeout(Duration(minutes: 8)));
}
