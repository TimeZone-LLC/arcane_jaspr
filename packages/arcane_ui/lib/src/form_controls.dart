part of 'package:arcane_ui/src/providers.dart';

class ArcaneFieldTitle extends StatelessWidget {
  final String? text;
  final Widget? child;
  final bool required;
  final List<Widget> trailing;

  const ArcaneFieldTitle(
    String this.text, {
    this.required = false,
    this.trailing = const <Widget>[],
    super.key,
  }) : child = null;

  const ArcaneFieldTitle.child(
    Widget this.child, {
    this.required = false,
    this.trailing = const <Widget>[],
    super.key,
  }) : text = null;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      child ?? Text(text!),
      if (required) const Text('*'),
      ...trailing,
    ],
  );
}

class ArcaneFieldWrapper extends StatelessWidget {
  final Widget field;
  final String? fieldId;
  final String? labelText;
  final String? description;
  final String? icon;
  final String? error;
  final bool required;
  final bool showValidation;
  final Widget? leading;
  final Widget? trailing;

  const ArcaneFieldWrapper({
    required this.field,
    this.fieldId,
    this.labelText,
    this.description,
    this.icon,
    this.error,
    this.required = false,
    this.showValidation = true,
    this.leading,
    this.trailing,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final adornments = [?leading, if (icon != null) Text(icon!), ?trailing];
    final message = showValidation ? error : null;
    if (field is! TextInput && field is! ArcaneSelect) {
      return Collection(
        gap: 6,
        children: [
          if (labelText != null || adornments.isNotEmpty)
            ArcaneFieldTitle(
              labelText ?? '',
              required: required,
              trailing: adornments,
            ),
          field,
          if (description != null) ArcaneFieldDescription(description!),
          if (message != null) ArcaneFieldError(message),
        ],
      );
    }
    return ArcaneFormField(
      controlId: fieldId,
      children: [
        if (labelText != null)
          ArcaneFieldLabel(labelText!, required: required, trailing: adornments)
        else if (adornments.isNotEmpty)
          Wrap(spacing: 6, children: adornments),
        field,
        if (description != null) ArcaneFieldDescription(description!),
        if (message != null) ArcaneFieldError(message),
      ],
    );
  }
}

class ArcaneFormSection extends StatelessWidget {
  final String? title;
  final String? description;
  final List<Widget> children;
  final double spacing;

  const ArcaneFormSection({
    this.title,
    this.description,
    required this.children,
    this.spacing = 16,
    super.key,
  });

  @override
  Widget build(BuildContext context) => Collection(
    gap: spacing,
    children: [
      if (title != null) Text(title!, heading: true),
      if (description != null) ArcaneFieldDescription(description!),
      ...children,
    ],
  );
}

class ArcaneStringField extends StatelessWidget {
  final String? name;
  final String? description;
  final String? placeholder;
  final ArcaneFieldProvider<String> provider;
  final int maxLines;
  final int? minLines;
  final bool required;

  const ArcaneStringField({
    required this.provider,
    this.name,
    this.description,
    this.placeholder,
    this.maxLines = 1,
    this.minLines,
    this.required = false,
    super.key,
  }) : assert(
         maxLines > 0 &&
             (minLines == null || (minLines > 0 && minLines <= maxLines)),
       );

  @override
  Widget build(BuildContext context) => ArcaneField<String>(
    provider: provider,
    meta: ArcaneFieldMetadata(
      name: name,
      description: description,
      placeholder: placeholder,
    ),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      labelText: name ?? 'Text',
      required: required,
      field: maxLines > 1
          ? TextArea(
              value: value,
              rows: maxLines,
              placeholder: placeholder,
              onChanged: change,
              required: required,
            )
          : TextInput(
              value: value,
              placeholder: placeholder,
              onChanged: change,
              required: required,
              fullWidth: true,
            ),
    ),
  );
}

class ArcaneBoolField extends StatelessWidget {
  final String? name;
  final String? description;
  final ArcaneFieldProvider<bool> provider;

  const ArcaneBoolField({
    required this.provider,
    this.name,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneField<bool>(
    provider: provider,
    meta: ArcaneFieldMetadata(name: name, description: description),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      field: Checkbox(value: value, label: name ?? 'Option', onChanged: change),
    ),
  );
}

class ArcaneEnumField<T> extends StatelessWidget {
  final ArcaneFieldProvider<T> provider;
  final List<T> options;
  final String? name;
  final String? description;
  final String Function(T)? labelBuilder;

  const ArcaneEnumField({
    required this.provider,
    required this.options,
    this.name,
    this.description,
    this.labelBuilder,
    super.key,
  });

  static ArcaneSelect control<V>({
    required V value,
    required List<V> options,
    required ValueChanged<V> onChanged,
    String Function(V)? labelBuilder,
  }) {
    final selected = options.indexOf(value);
    return ArcaneSelect(
      value: selected < 0 ? null : '$selected',
      fullWidth: true,
      disabled: options.isEmpty,
      options: [
        for (final (index, item) in options.indexed)
          ArcaneSelectOption(
            value: '$index',
            label: labelBuilder?.call(item) ?? item.toString(),
          ),
      ],
      onChanged: (key) => onChanged(options[int.parse(key)]),
    );
  }

  @override
  Widget build(BuildContext context) => ArcaneField<T>(
    provider: provider,
    meta: ArcaneFieldMetadata(name: name, description: description),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      labelText: name ?? 'Selection',
      field: control<T>(
        value: value,
        options: options,
        onChanged: change,
        labelBuilder: labelBuilder,
      ),
    ),
  );
}

class ArcaneDateField extends StatelessWidget {
  final ArcaneFieldProvider<DateTime> provider;
  final String? name;
  final String? description;

  const ArcaneDateField({
    required this.provider,
    this.name,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneField<DateTime>(
    provider: provider,
    meta: ArcaneFieldMetadata(name: name, description: description),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      field: ArcaneDatePicker(
        label: name ?? 'Date',
        value: value,
        onChanged: (next) => change(next ?? provider.defaultValue),
      ),
    ),
  );
}

class ArcaneTimeField extends StatelessWidget {
  final ArcaneFieldProvider<TimeOfDay> provider;
  final String? name;
  final String? description;

  const ArcaneTimeField({
    required this.provider,
    this.name,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneField<TimeOfDay>(
    provider: provider,
    meta: ArcaneFieldMetadata(name: name, description: description),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      field: ArcaneTimePicker(
        label: name ?? 'Time',
        value: value,
        onChanged: (next) => change(next ?? provider.defaultValue),
      ),
    ),
  );
}

class ArcaneColorField extends StatelessWidget {
  final ArcaneFieldProvider<Color> provider;
  final String? name;
  final String? description;

  const ArcaneColorField({
    required this.provider,
    this.name,
    this.description,
    super.key,
  });

  @override
  Widget build(BuildContext context) => ArcaneField<Color>(
    provider: provider,
    meta: ArcaneFieldMetadata(name: name, description: description),
    builder: (_, value, change) => ArcaneFieldWrapper(
      description: description,
      field: _ColorEditor(
        label: name ?? 'Color',
        value: value,
        onChanged: change,
      ),
    ),
  );
}

class _ColorEditor extends StatefulWidget {
  final Color value;
  final String label;
  final ValueChanged<Color> onChanged;
  const _ColorEditor({
    required this.value,
    required this.label,
    required this.onChanged,
  });
  @override
  State<_ColorEditor> createState() => _ColorEditorState();
}

class _ColorEditorState extends State<_ColorEditor> {
  String? draft;
  static String hex(Color color) =>
      '#${(color.value & 0xffffff).toRadixString(16).padLeft(6, "0").toUpperCase()}';
  @override
  void didUpdateWidget(_ColorEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value.value != widget.value.value) draft = null;
  }

  void edit(String text) {
    if (!RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(text)) {
      setState(() => draft = text);
      return;
    }
    setState(() => draft = null);
    widget.onChanged(
      Color(0xff000000 | int.parse(text.replaceFirst('#', ''), radix: 16)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.value;
    Widget channel(String name, int shift) {
      return ArcaneSlider(
        label: '${widget.label} $name',
        min: 0,
        max: 255,
        step: 1,
        showBounds: false,
        value: ((color.value >> shift) & 255).toDouble(),
        onChanged: (value) {
          setState(() => draft = null);
          widget.onChanged(
            Color(
              0xff000000 |
                  (color.value & ~(255 << shift)) |
                  (value.round() << shift),
            ),
          );
        },
      );
    }

    return Collection(
      gap: 8,
      children: [
        TextInput(
          label: widget.label,
          value: draft ?? hex(color),
          placeholder: '#RRGGBB',
          fullWidth: true,
          error: draft == null ? null : 'Enter six hexadecimal digits.',
          onChanged: edit,
        ),
        Container(color: color, height: 24),
        channel('red', 16),
        channel('green', 8),
        channel('blue', 0),
      ],
    );
  }
}
