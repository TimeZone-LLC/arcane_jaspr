import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Styled inputs use a fixed external label. Plain Material fields carry the
/// same label on the decorator.
Finder labeledEditor(String label) => find.byElementPredicate((element) {
  final input = element.widget;
  if (input is! TextField) return false;
  return input.decoration?.labelText == label ||
      element.findAncestorWidgetOfExactType<Semantics>()?.properties.label ==
          label;
}, description: 'Text field labeled "$label"');
