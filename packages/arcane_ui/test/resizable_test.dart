import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/resize_face.dart';
import 'package:test/test.dart';

void main() {
  const child = Text('panel');
  const sidebar = ResizablePanelData(
    child: child,
    defaultSize: 25,
    minSize: 15,
    maxSize: 40,
    collapsible: true,
  );
  const other = ResizablePanelData(child: child);
  StateBinding mount(ArcaneResizable group) {
    final binding = StateBinding(
      group,
      BuildContext(
        (_) => null,
        services: PlatformServices(),
        notify: (_) {},
        confirm: (_, _) async => false,
      ),
      (change) => change(),
    );
    addTearDown(binding.dispose);
    return binding;
  }

  test('only a free sibling absorbs the full styled divider', () {
    final face = ResizeFace(
      ButtonStyleId.neubrutalism,
      NeubrutalismTheme.yellow.resolve().colors.roles!,
    );
    final group = ArcaneResizable.sidebarLayout(sidebar: child, content: child);
    expect(face.sizedPane(group), 0);
    expect(face.width(group), 16);
    expect((mount(group).build() as ResizableLayout).extent, 44);
    expect(face.sizedPane(const ArcaneResizable(panels: [other, sidebar])), 1);
    expect(
      face.sizedPane(const ArcaneResizable(panels: [other, other])),
      isNull,
    );
    expect(
      face.sizedPane(
        const ArcaneResizable(
          panels: [
            sidebar,
            ResizablePanelData(child: child, minSize: 10),
          ],
        ),
      ),
      isNull,
    );
    expect(
      face.sizedPane(const ArcaneResizable(panels: [sidebar, other, other])),
      isNull,
    );
  });

  test('automatic sizes fill the available space without violating limits', () {
    expect(const ArcaneResizable(panels: [sidebar, other]).initialSizes(), [
      25,
      75,
    ]);
    expect(
      const ArcaneResizable(
        panels: [
          sidebar,
          ResizablePanelData(child: child, maxSize: 20),
          other,
        ],
      ).initialSizes(),
      [25, 20, 55],
    );
    expect(
      const ArcaneResizable(
        panels: [
          sidebar,
          ResizablePanelData(child: child, maxSize: 65),
        ],
      ).initialSizes(),
      [35, 65],
    );
    expect(
      const ArcaneResizable(
        panels: [
          ResizablePanelData(child: child, minSize: 90),
          sidebar,
        ],
      ).initialSizes,
      throwsArgumentError,
    );
    expect(
      const ArcaneResizable(panels: [sidebar, sidebar]).initialSizes,
      throwsArgumentError,
    );
    expect(const ArcaneResizable(panels: []).initialSizes, throwsArgumentError);
  });
  test(
    'drag and keyboard changes respect both neighbors, collapse and RTL',
    () {
      final changes = <List<double>>[];
      final group = ArcaneResizable(
        panels: const [sidebar, other],
        onResize: changes.add,
      );
      final a = mount(group);
      ResizableLayout layout() => a.build() as ResizableLayout;
      layout().drag(0, 20, 244);
      expect(layout().sizes, [35, 65]);
      layout().keyPress(0, 'ArrowRight', rtl: true);
      expect(layout().sizes, [30, 70]);
      layout().keyPress(0, 'End');
      expect(layout().sizes, [40, 60]);
      layout().keyPress(0, 'Enter');
      expect(layout().sizes, [0, 100]);
      layout().keyPress(0, 'ArrowLeft');
      expect(layout().sizes, [0, 100]);
      layout().keyPress(0, 'Enter');
      expect(layout().sizes, [40, 60]);
      expect(changes.length, 5);
      expect(() => changes.first[0] = 22, throwsUnsupportedError);
      a.update(group);
      expect(layout().sizes, [40, 60]);
      a.update(ArcaneResizable.splitView(top: child, bottom: child));
      expect(layout().sizes, [50, 50]);
      expect(layout().keyPress(0, 'ArrowLeft'), isFalse);
      layout().keyPress(0, 'ArrowUp');
      expect(layout().sizes, [45, 55]);
    },
  );
  test('repeated changes preserve the untouched panel and total', () {
    final a = mount(
      const ArcaneResizable(
        panels: [
          sidebar,
          ResizablePanelData(child: child, minSize: 25, maxSize: 50),
          other,
        ],
      ),
    );
    for (var j = 0; j < 150; j++) {
      final before = a.build() as ResizableLayout;
      final i = j % 2;
      before.drag(i, ((j * 17) % 83) - 41, 322);
      final after = a.build() as ResizableLayout;
      expect(after.sizes.reduce((a, b) => a + b), closeTo(100, 1e-8));
      expect(after.sizes[i == 0 ? 2 : 0], before.sizes[i == 0 ? 2 : 0]);
      expect(after.sizes[0], inInclusiveRange(15, 40));
      expect(after.sizes[1], inInclusiveRange(25, 50));
    }
  });
}
