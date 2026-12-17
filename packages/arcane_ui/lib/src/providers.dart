import 'dart:async';

import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/time.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/fields.dart';
import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';

part 'form_controls.dart';

/// Provider instances belong to the application. Writes for the same key run
/// in order. A failed write leaves the previous committed value available.
abstract class ArcaneFieldProvider<T> {
  final T defaultValue;
  final _values = StreamController<T>.broadcast();
  final _commits = StreamController<(String, T)>.broadcast(sync: true);
  final _writing = <String, Future<void>>{};
  late T _current = defaultValue;
  ArcaneFieldProvider({required this.defaultValue});

  Stream<T> get stream => _values.stream;
  T get currentValue => _current;
  Stream<T> watch(String key) =>
      _commits.stream.where((e) => e.$1 == key).map((e) => e.$2);

  Future<T> onGetValue(String k);
  Future<void> onSetValue(String k, T value);

  void _publish(T value) {
    if (_values.isClosed) return;
    _current = value;
    _values.add(value);
  }

  // Only the latest read may publish. A write also invalidates a pending read.
  final _reads = <String, Object>{};
  Future<T> getValue(String k) async {
    if (_values.isClosed) throw StateError('Field provider was disposed');
    final token = Object();
    _reads[k] = token;
    try {
      final pending = _writing[k];
      if (pending != null) await pending;
      final value = await onGetValue(k);
      if (_reads[k] == token) _publish(value);
      return value;
    } catch (_) {
      return defaultValue;
    } finally {
      if (_reads[k] == token) _reads.remove(k);
    }
  }

  Future<void> setValue(String k, T value) =>
      _enqueue(k, value, () => onSetValue(k, value));

  Future<void> _enqueue(String k, T value, Future<void> Function() save) {
    if (_values.isClosed) {
      return Future.error(StateError('Field provider was disposed'));
    }
    _reads.remove(k);
    final previous = _writing[k] ?? Future<void>.value();
    final write = previous.then((_) async {
      await save();
      _publish(value);
      if (!_commits.isClosed) _commits.add((k, value));
    });
    // Return the original error to this caller while letting later edits run.
    final done = write.catchError((Object _) {});
    _writing[k] = done;
    done.then((_) {
      if (identical(_writing[k], done)) _writing.remove(k);
    });
    return write;
  }

  void dispose() {
    _reads.clear();
    _values.close();
    _commits.close();
  }
}

class ArcaneFieldMapProvider<T> extends ArcaneFieldProvider<T> {
  final Map<String, dynamic> storage;
  ArcaneFieldMapProvider({required super.defaultValue, required this.storage});

  @override
  Future<T> onGetValue(String k) async {
    Object? value = storage;
    for (final part in k.split('.')) {
      if (value is! Map<String, dynamic> || !value.containsKey(part)) {
        return defaultValue;
      }
      value = value[part];
    }
    return value as T;
  }

  @override
  Future<void> onSetValue(String k, T value) async {
    final parts = k.split('.');
    var node = storage;
    for (final part in parts.take(parts.length - 1)) {
      final next = node[part] ??= <String, dynamic>{};
      if (next is! Map<String, dynamic>) {
        throw StateError('Expected a map at $part in $k');
      }
      node = next;
    }
    node[parts.last] = value;
  }
}

class ArcaneFieldDirectProvider<T> extends ArcaneFieldProvider<T> {
  final Future<T> Function(String) getter;
  final Future<void> Function(String, T) setter;
  ArcaneFieldDirectProvider({
    required super.defaultValue,
    required this.getter,
    required this.setter,
  });
  @override
  Future<T> onGetValue(String k) => getter(k);
  @override
  Future<void> onSetValue(String k, T value) => setter(k, value);
}

class ArcaneFieldMetadata {
  final String? name, key, icon, description, placeholder;
  const ArcaneFieldMetadata({
    this.name,
    this.key,
    this.icon,
    this.description,
    this.placeholder,
  });
  String get effectiveKey =>
      key ??
      name?.toLowerCase().replaceAll(' ', '_').replaceAll('/', '.') ??
      'no_key';
}

class ArcaneField<T> extends StatefulWidget {
  final ArcaneFieldMetadata meta;
  final ArcaneFieldProvider<T> provider;
  final Widget Function(BuildContext, T, ValueChanged<T>) builder;
  Type get dataRuntimeType => T;
  const ArcaneField({
    required this.meta,
    required this.provider,
    required this.builder,
    super.key,
  });

  @override
  State<ArcaneField<T>> createState() => _ArcaneFieldState<T>();
}

class _ArcaneFieldState<T> extends State<ArcaneField<T>> {
  late T value;
  bool loading = true, failed = false;
  int generation = 0, revision = 0, pending = 0;
  late ArcaneFieldProvider<T> provider;
  StreamSubscription<T>? subscription;

  @override
  void initState() {
    super.initState();
    bind();
  }

  @override
  void didUpdateWidget(ArcaneField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.provider;
    final active = provider;
    if (oldWidget.meta.effectiveKey == widget.meta.effectiveKey) {
      if (identical(active, next)) return;
      if (active is _InlineProvider<T> && next is _InlineProvider<T>) {
        active.read = next.read;
        active.write = next.write;
        return;
      }
    }
    bind();
  }

  void bind() {
    final id = ++generation;
    if (id > 1) unbind();
    loading = true;
    failed = false;
    revision = pending = 0;
    final source = widget.provider;
    provider = source is _InlineProvider<T>
        ? _InlineProvider<T>(source.read, source.write, source.defaultValue)
        : source;
    if (context.isServer) return;
    final key = widget.meta.effectiveKey;
    subscription = provider.watch(key).listen((next) {
      if (!mounted || id != generation || pending > 0) return;
      setState(() {
        revision++;
        value = next;
        loading = false;
        failed = false;
      });
    });
    provider.getValue(key).then((next) {
      if (!mounted || id != generation || revision != 0) return;
      setState(() {
        value = next;
        loading = false;
      });
    });
  }

  void change(T next, int id) {
    if (!mounted || generation != id) return;
    final edit = ++revision;
    setState(() {
      value = next;
      failed = false;
    });
    pending++;
    unawaited(save(next, id, edit));
  }

  Future<void> save(T next, int id, int edit) async {
    try {
      await provider.setValue(widget.meta.effectiveKey, next);
    } catch (_) {
      if (mounted && generation == id && edit == revision) {
        setState(() => failed = true);
      }
    } finally {
      if (generation == id) pending--;
    }
  }

  void unbind() {
    subscription?.cancel();
    if (provider is _InlineProvider<T>) provider.dispose();
  }

  @override
  void dispose() {
    unbind();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return ArcaneLoadingSpinner(
        label: 'Loading ${widget.meta.name ?? "field"}',
      );
    }
    final id = generation;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        widget.builder(context, value, (next) => change(next, id)),
        if (failed) ...[
          const ArcaneFieldError('Could not save this change.'),
          Button.outline(
            label: 'Retry save',
            onPressed: () => change(value, id),
          ),
        ],
      ],
    );
  }
}

class ArcaneFormContext {
  final Map<String, dynamic> values;
  final Map<String, String?> errors;
  final void Function(String key, dynamic value) setValue;
  final void Function(String key, String? error) setError;
  final VoidCallback submit;
  final VoidCallback? reset;
  final bool isValid;
  const ArcaneFormContext({
    required this.values,
    required this.errors,
    required this.setValue,
    required this.setError,
    required this.submit,
    this.reset,
    required this.isValid,
  });
}

class ArcaneFormProvider extends StatefulWidget {
  final Map<String, dynamic> initialValues;
  final void Function(Map<String, dynamic> values)? onSubmit;
  final Map<String, String?> Function(Map<String, dynamic> values)? validator;
  final Widget Function(ArcaneFormContext context) builder;
  const ArcaneFormProvider({
    this.initialValues = const {},
    this.onSubmit,
    this.validator,
    required this.builder,
    super.key,
  });
  @override
  State<ArcaneFormProvider> createState() => _ArcaneFormProviderState();
}

class _ArcaneFormProviderState extends State<ArcaneFormProvider> {
  late final values = Map<String, dynamic>.of(widget.initialValues);
  final manual = <String, String?>{};
  final validation = <String, String?>{};
  bool get valid =>
      !manual.values.followedBy(validation.values).any((e) => e != null);
  void setValue(String key, dynamic value) {
    if (!mounted) return;
    setState(() {
      values[key] = value;
      manual.remove(key);
      validation.remove(key);
    });
  }

  void setError(String key, String? error) {
    if (!mounted) return;
    setState(() {
      validation.remove(key);
      if (error == null) {
        manual.remove(key);
      } else {
        manual[key] = error;
      }
    });
  }

  void reset() {
    if (!mounted) return;
    setState(() {
      values
        ..clear()
        ..addAll(widget.initialValues);
      manual.clear();
      validation.clear();
    });
  }

  void submit() {
    if (!mounted) return;
    final snapshot = Map<String, dynamic>.unmodifiable(values);
    final errors = widget.validator?.call(snapshot);
    if (errors != null || validation.isNotEmpty) {
      setState(
        () => validation
          ..clear()
          ..addAll(errors ?? const {}),
      );
    }
    if (valid) widget.onSubmit?.call(snapshot);
  }

  @override
  Widget build(BuildContext context) {
    final form = ArcaneFormContext(
      values: Map.unmodifiable(values),
      errors: Map.unmodifiable({...validation, ...manual}),
      isValid: valid,
      setValue: setValue,
      setError: setError,
      submit: submit,
      reset: reset,
    );
    return ArcaneFormScope(
      formContext: form,
      child: FormActions(
        submit: submit,
        reset: reset,
        child: Builder(builder: (_) => widget.builder(form)),
      ),
    );
  }
}

class ArcaneFormScope extends InheritedWidget {
  final ArcaneFormContext formContext;
  const ArcaneFormScope({
    required this.formContext,
    required super.child,
    super.key,
  });
  static ArcaneFormContext? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<ArcaneFormScope>()
      ?.formContext;
  @override
  bool updateShouldNotify(ArcaneFormScope oldWidget) =>
      formContext != oldWidget.formContext;
}

/// Factory calls in a build method create new closures on every rebuild.
/// Keep the active editor and write queue while refreshing those callbacks.
class _InlineProvider<T> extends ArcaneFieldProvider<T> {
  Future<T> Function() read;
  Future<void> Function(T) write;
  _InlineProvider(this.read, this.write, T initial)
    : super(defaultValue: initial);
  @override
  Future<T> onGetValue(String k) => read();
  @override
  Future<void> onSetValue(String k, T value) => write(value);
  @override
  Future<void> setValue(String k, T value) {
    // A rebuild can change the setter before this edit reaches the queue head.
    final setter = write;
    return _enqueue(k, value, () => setter(value));
  }
}

/// Factory class for creating common field types.
class ArcaneInput {
  const ArcaneInput._();

  static ArcaneField<String> textField({
    String? name,
    String? description,
    String? icon,
    String? placeholder,
    int? minLines,
    int? maxLines,
    String defaultValue = "",
    required Future<String> Function() getter,
    required Future<void> Function(String) setter,
  }) => ArcaneField<String>(
    meta: ArcaneFieldMetadata(
      name: name,
      description: description,
      icon: icon,
      placeholder: placeholder,
    ),
    provider: _InlineProvider(getter, setter, defaultValue),
    builder: (context, value, onChanged) => ArcaneFieldWrapper(
      labelText: name ?? "Text",
      icon: icon,
      description: description,
      field: (maxLines ?? minLines ?? 1) > 1
          ? TextArea(
              value: value,
              onChanged: onChanged,
              placeholder: placeholder,
              rows: maxLines ?? minLines ?? 3,
            )
          : TextInput(
              value: value,
              onChanged: onChanged,
              placeholder: placeholder,
              fullWidth: true,
            ),
    ),
  );

  static ArcaneField<String> textArea({
    String? name,
    String? description,
    String? icon,
    String? placeholder,
    int minLines = 3,
    int maxLines = 6,
    String defaultValue = "",
    required Future<String> Function() getter,
    required Future<void> Function(String) setter,
  }) => textField(
    name: name,
    description: description,
    icon: icon,
    placeholder: placeholder,
    minLines: minLines,
    maxLines: maxLines,
    defaultValue: defaultValue,
    getter: getter,
    setter: setter,
  );

  static ArcaneField<bool> checkbox({
    String? name,
    String? description,
    String? icon,
    bool defaultValue = false,
    required Future<bool> Function() getter,
    required Future<void> Function(bool) setter,
  }) => ArcaneField<bool>(
    meta: ArcaneFieldMetadata(name: name, description: description, icon: icon),
    provider: _InlineProvider(getter, setter, defaultValue),
    builder: (context, value, onChanged) => ArcaneFieldWrapper(
      icon: icon,
      description: description,
      field: Checkbox(
        value: value,
        onChanged: onChanged,
        label: name ?? "Option",
      ),
    ),
  );

  static ArcaneField<T> select<T>({
    String? name,
    String? description,
    String? icon,
    required T defaultValue,
    required List<T> options,
    required Future<T> Function() getter,
    required Future<void> Function(T) setter,
    String Function(T)? labelBuilder,
  }) => ArcaneField<T>(
    meta: ArcaneFieldMetadata(name: name, description: description, icon: icon),
    provider: _InlineProvider(getter, setter, defaultValue),
    builder: (context, value, onChanged) => ArcaneFieldWrapper(
      labelText: name ?? "Selection",
      icon: icon,
      description: description,
      field: ArcaneEnumField.control<T>(
        value: value,
        options: options,
        onChanged: onChanged,
        labelBuilder: labelBuilder,
      ),
    ),
  );
}
