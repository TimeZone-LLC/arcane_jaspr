import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart' as a;
import 'package:flutter/material.dart';

/// Keep each slot mounted as compact and expanded layouts exchange parents.
class NativeScreen extends StatefulWidget {
  final a.FillScreen screen;
  final Widget Function(a.Widget) render;
  const NativeScreen(this.screen, this.render, {super.key});
  @override
  State<NativeScreen> createState() => _ScreenState();
}

class _ScreenState extends State<NativeScreen> {
  final sidebarKey = GlobalKey(),
      headerKey = GlobalKey(),
      footerKey = GlobalKey(),
      bodyKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final s = widget.screen;
    final render = widget.render;
    Widget slot(GlobalKey key, a.Widget value) =>
        KeyedSubtree(key: key, child: render(value));
    final sidebar = s.sidebar == null ? null : slot(sidebarKey, s.sidebar!);
    final header = s.header == null ? null : slot(headerKey, s.header!);
    final footer = s.footer == null ? null : slot(footerKey, s.footer!);
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final size = MediaQuery.sizeOf(context);
          final width = bounds.hasBoundedWidth ? bounds.maxWidth : size.width;
          final height = bounds.hasBoundedHeight
              ? bounds.maxHeight
              : size.height;
          final compact =
              width < 600 ||
              height < 480 ||
              MediaQuery.textScalerOf(context).scale(16) > 22;
          final inset = s.gutter ? (compact ? 16.0 : 24.0) : 0.0;
          final body = Padding(
            padding: EdgeInsets.all(inset),
            child: slot(bodyKey, s.child),
          );
          final action = s.fab == null
              ? null
              : Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 16,
                  ),
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: render(s.fab!),
                  ),
                );
          final main = compact
              ? SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ?header,
                      ?sidebar,
                      if (s.boundedBody)
                        SizedBox(height: height, child: body)
                      else
                        body,
                      ?action,
                      ?footer,
                    ],
                  ),
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (sidebar != null)
                      SizedBox(
                        width: math.min(280, width * .35),
                        child: SingleChildScrollView(child: sidebar),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (header != null)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: height * .35,
                              ),
                              child: SingleChildScrollView(child: header),
                            ),
                          Expanded(
                            child: s.boundedBody
                                ? body
                                : SingleChildScrollView(child: body),
                          ),
                          if (action != null)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: height * .25,
                              ),
                              child: SingleChildScrollView(child: action),
                            ),
                          if (footer != null)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: height * .3,
                              ),
                              child: SingleChildScrollView(child: footer),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
          return SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (s.background != null)
                  IgnorePointer(child: render(s.background!)),
                main,
                if (s.foreground != null)
                  IgnorePointer(child: render(s.foreground!)),
              ],
            ),
          );
        },
      ),
    );
  }
}
