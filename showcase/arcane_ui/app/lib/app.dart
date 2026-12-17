import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_app/cover.dart';

enum Page { dashboard, gallery, playground }

const feedbackPulse = Operation<void, void>('showcase.feedbackPulse');

String imageFailure(ServiceStatus status, {bool saving = false}) =>
    switch (status) {
      ServiceStatus.cancelled =>
        saving ? 'Save cancelled' : 'Image selection cancelled',
      ServiceStatus.permissionDenied =>
        saving
            ? 'Allow file access to save this image'
            : 'Allow camera or photo access in settings, then try again',
      ServiceStatus.unavailable =>
        saving
            ? 'Saving images is unavailable on this device'
            : 'This image source is unavailable on this device',
      ServiceStatus.failure =>
        saving ? 'Could not save the image' : 'Could not open the image',
      ServiceStatus.success => throw ArgumentError.value(status),
    };

const hostMark = Slot<String>('hostMark');

class Showcase extends StatefulWidget {
  final AsciiFieldController? sceneController;
  const Showcase({this.sceneController, super.key});
  @override
  State<Showcase> createState() => _ShowcaseState();
}

enum _QueueState { loading, failed, retrying, ready }

// The task keeps its identity while its name and position change.
class _QueueItem {
  String name;
  bool done;
  _QueueItem(this.name, this.done);
}

class _ShowcaseState extends State<Showcase> {
  var page = Page.dashboard;
  bool previewLoading = false;
  Router<Page>? router;
  var theme = ArcaneTheme.shadcn;
  var mode = ThemeMode.system;
  var reduce = false;
  bool? contrastOverride;
  var title = '', name = 'Field notes', status = '', error = false;
  var count = 0, checked = true, includeNotes = true, level = .65;
  final _scene = AsciiFieldController();
  AsciiFieldController get scene => widget.sceneController ?? _scene;
  late final AsciiPicture sampleImage = _sunset();
  var palette = AsciiPalette.deepSpace;
  var interaction = AsciiInteraction.scene;
  var intensity = 1.0, density = 1.0;
  bool motionEdited = false;
  var effect = AsciiEffect.aurora, glyphs = AsciiGlyphs.original;
  var date = DateTime(2026, 12, 16);
  var entries = <_QueueItem>[];
  var queueState = _QueueState.loading;
  ServiceStatus? queueWriteError;
  int queueRevision = 0;
  bool sessionsEdited = false;
  Future<void> pendingSnapshot = Future.value();
  var draft = '', editing = false;
  String? taskError;
  _QueueItem? original;
  Future<void> pending = Future.value();
  Uint8List? image;
  SharedFile? selected;
  String? activity;
  bool get busy => activity != null;
  bool resetting = false;
  bool sheet = false, drawer = false;
  static final _sessions = List.generate(15, (i) => i + 1, growable: false);
  int recordPage = 1;
  int? sessionMenu;
  int? rowsPerPage;
  int get pageSize => rowsPerPage ?? 3;

  void resizePage(int? size) {
    final first = (recordPage - 1) * pageSize;
    setState(() {
      rowsPerPage = size;
      recordPage = first ~/ pageSize + 1;
    });
  }

  Set<int> selectedSessions = {};
  static final _records = List.generate(10000, (i) => i + 1, growable: false);
  final reminder = <String, dynamic>{};
  ArcaneFieldMapProvider<T> setting<T>(T initial) =>
      ArcaneFieldMapProvider<T>(storage: reminder, defaultValue: initial);
  late final reminderDate = setting(DateTime(2026, 12, 18));
  late final reminderTime = setting(const TimeOfDay(hour: 9, minute: 30));
  late final reminderRepeat = setting('Once');
  late final reminderNotes = setting('');
  late final reminderColor = setting(const Color(0xff3478cd));
  late final reminderTeam = setting(false);
  String reminderTitle = '';
  String? reminderPreview;

  String reviewTitle = '';
  bool titleLocked = false;
  bool showTitleTip = true;
  bool validateTitle = false;
  String recordQuery = '';
  List<int> matches = _records;
  int? chosenRecord;

  void filterRecords(String value) {
    final query = value.trim();
    setState(() {
      recordQuery = value;
      chosenRecord = null;
      matches = query.isEmpty
          ? _records
          : _records.where((n) => '$n'.startsWith(query)).toList();
    });
  }

  void chooseRecord(int number) {
    setState(() {
      chosenRecord = number;
      recordQuery = '$number';
      matches = [number];
    });
  }

  String? priority, reviewer;
  String delivery = 'Digest';
  Set<String> topics = {'Design'};
  bool oneTopic = false;
  String? primaryTopic = 'Design';
  String get topicSummary {
    final count = oneTopic ? (primaryTopic == null ? 0 : 1) : topics.length;
    return count == 1 ? '1 topic' : '$count topics';
  }

  int cadence = 1;
  bool pinned = false;
  final notices = ToastManager();
  bool workspaceCollapsed = false, useRange = true;
  double lowerHours = 2, maxHours = 6;
  double get minHours => useRange ? lowerHours : 0;
  bool commandsOpen = false;
  String commandQuery = '';
  bool rotateReview = false;
  int capacityRating = 0;
  String allocationNote = '';
  String workspaceTitle = 'Weekly review';
  bool editingAllocation = false, clearingAllocation = false;
  DateRange? reviewWindow = DateRange(
    start: DateTime(2026, 12, 14),
    end: DateTime(2026, 12, 18),
  );
  String notes = '';
  bool actionsOpen = false;
  bool saved = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final history = Routes.of(context);
    if (history != null && history != router?.history) {
      router?.dispose();
      router = Router<Page>(
        history: history,
        initial: Page.dashboard,
        parse: (uri) => uri.path == '/'
            ? Page.dashboard
            : Page.values.where((p) => uri.path == '/${p.name}').firstOrNull,
        encode: (p) => Uri(path: '/${p.name}'),
        onChanged: (v) => setState(() {
          page = v;
          notices.dismissAll();
          editing = false;
          sheet = false;
          drawer = false;
          sessionMenu = null;
          commandsOpen = false;
          commandQuery = '';
        }),
      );
      page = router!.current;
    }
  }

  @override
  void initState() {
    super.initState();
    restoreSessions();
    restoreProject();
    restoreQueue();
    restoreMotion();
    if (context.services.supports(Operation.recoverImage)) {
      pick(Operation.recoverImage);
    }
  }

  Future<void> restoreMotion() async {
    final result = await context.services.call(Operation.read, 'ascii.motion');
    if (!mounted || motionEdited || !result.ok || result.value == null) return;
    try {
      if (jsonDecode(result.value!) case [final bool paused, final num speed]) {
        setState(() {
          reduce = paused;
          intensity = speed.toDouble().clamp(.1, 1.0);
        });
      }
    } on FormatException {
      // Use defaults if an older installation stored a different format.
    }
  }

  void motion({bool? paused, double? speed}) {
    setState(() {
      motionEdited = true;
      reduce = paused ?? reduce;
      intensity = speed ?? intensity;
    });
    final value = jsonEncode([reduce, intensity]);
    final services = context.services;
    pending = pending.then((_) async {
      await services.call(Operation.write, (key: 'ascii.motion', value: value));
    });
  }

  Future<void> restoreSessions() async {
    if (!context.services.supports(Operation.restoreSnapshot)) return;
    final snapshot = await context.services.call(
      Operation.restoreSnapshot,
      'sessions',
    );
    if (!mounted || sessionsEdited || !snapshot.ok) return;
    final restored = int.tryParse(snapshot.value ?? '');
    if (restored != null && restored >= 0) setState(() => count = restored);
  }

  Future<void> restoreProject() async {
    final value = await context.services.call(Operation.read, 'project');
    if (mounted && !saved && value.ok && value.value != null) {
      setState(() => name = value.value!);
    }
  }

  // On persistent hosts only a successful empty read permits sample tasks.
  // Invalid records must never be replaced by an edit to the sample queue.
  Future<void> restoreQueue() async {
    if (context.isServer) return;
    final services = context.services;
    final queue = await services.call(Operation.read, 'queue');
    if (!mounted) return;
    if (!queue.ok &&
        (services.supports(Operation.read) ||
            services.supports(Operation.write))) {
      setState(() => queueState = _QueueState.failed);
      return;
    }
    final tasks = <String, bool>{};
    try {
      final data = queue.value == null
          ? const [
              ['Design', false],
              ['Research', false],
              ['Delivery', false],
            ]
          : jsonDecode(queue.value!);
      if (data is! List) throw const FormatException();
      for (final row in data) {
        if (row case [final String name, final bool done]
            when name.trim().isNotEmpty && !tasks.containsKey(name)) {
          tasks[name] = done;
        } else {
          throw const FormatException();
        }
      }
    } on FormatException {
      setState(() => queueState = _QueueState.failed);
      return;
    }
    setState(() {
      entries = [
        for (final task in tasks.entries) _QueueItem(task.key, task.value),
      ];
      queueState = _QueueState.ready;
    });
  }

  @override
  void dispose() {
    reminderDate.dispose();
    reminderTime.dispose();
    reminderRepeat.dispose();
    reminderNotes.dispose();
    reminderColor.dispose();
    reminderTeam.dispose();
    notices.dispose();
    router?.dispose();
    super.dispose();
  }

  void updateQueue(VoidCallback change) {
    if (queueState != _QueueState.ready) return;
    setState(change);
    saveQueue();
  }

  void saveQueue() {
    if (!context.services.supports(Operation.write)) return;
    final revision = ++queueRevision;
    if (queueWriteError != null) setState(() => queueWriteError = null);
    final data = jsonEncode([
      for (final item in entries) [item.name, item.done],
    ]);
    final services = context.services;
    pending = pending.then((_) async {
      final result = await services.call(Operation.write, (
        key: 'queue',
        value: data,
      ));
      if (mounted && revision == queueRevision && !result.ok) {
        setState(() => queueWriteError = result.status);
      }
    });
  }

  void edit([_QueueItem? item]) => setState(() {
    editing = true;
    draft = item?.name ?? '';
    original = item;
    taskError = null;
  });
  void commit() {
    final next = draft.trim();
    if (next.isEmpty ||
        entries.any((task) => task != original && task.name == next)) {
      setState(
        () => taskError = next.isEmpty
            ? 'Name the task'
            : 'That name is already in use',
      );
      return;
    }
    updateQueue(() {
      if (original case final item?) {
        item.name = next;
      } else {
        entries.add(_QueueItem(next, false));
      }
      editing = false;
    });
  }

  void sessions(int value) {
    sessionsEdited = true;
    setState(() => count = value);
    final services = context.services;
    if (services.supports(Operation.writeSnapshot)) {
      pendingSnapshot = pendingSnapshot.then((_) async {
        await services.call(Operation.writeSnapshot, (
          key: 'sessions',
          value: '$value',
        ));
      });
    }
  }

  Future<void> save() async {
    if (busy) return;
    if (title.trim().isEmpty) {
      setState(() => error = true);
      return;
    }
    final next = title.trim();
    setState(() => activity = 'Saving project');
    final result = await context.services.call(Operation.write, (
      key: 'project',
      value: next,
    ));
    if (!mounted) return;
    setState(() {
      activity = null;
      if (result.ok) {
        saved = true;
        name = next;
        status = 'Project saved';
      } else {
        status = 'Project not saved. Your draft is still here.';
      }
    });
  }

  Future<void> pick(Operation<void, SharedFile?> op) async {
    if (busy) return;
    if (op == Operation.recoverImage) {
      // During initState the first build will already see the pending request.
      activity = 'Restoring attachment';
    } else {
      setState(() {
        activity = 'Choosing image';
        status = '';
      });
    }
    try {
      final services = context.services;
      final result = await services.call(op, null);
      if (!mounted) return;
      if (!result.ok) {
        setState(() => status = imageFailure(result.status));
        return;
      }
      final file = result.value;
      if (file == null) return;
      const limit = 16 * 1024 * 1024;
      if (file.length > limit) {
        setState(() => status = 'Choose an image up to 16 MB');
        return;
      }
      final data = await file.bytes(limit: limit);
      if (!mounted) return;
      final validation = await services.call(Operation.validateImage, data);
      if (!mounted) return;
      if (!validation.ok) {
        setState(
          () => status = validation.status == ServiceStatus.unavailable
              ? 'Image preview is unavailable on this device'
              : 'Could not display this image. Choose another file.',
        );
        return;
      }
      setState(() {
        // The picker may revoke access once the preview opens. Save the
        // validated bytes the user saw, without reopening the temporary file.
        selected = SharedFile.memory(file.name, data, mimeType: file.mimeType);
        image = data;
        status = file.name;
      });
    } catch (e) {
      if (mounted) setState(() => status = 'Unable to read the selected image');
    } finally {
      if (mounted) setState(() => activity = null);
    }
  }

  Future<void> saveImage() async {
    final file = selected;
    if (file == null || busy) return;
    setState(() => activity = 'Saving image');
    final result = await context.services.call(Operation.save, file);
    if (mounted) {
      setState(() {
        activity = null;
        status = result.ok
            ? 'Image saved'
            : imageFailure(result.status, saving: true);
      });
    }
  }

  Widget section(String header, List<Widget> children) => Card(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [Text(header, heading: true), ...children],
    ),
  );
  Widget dashboard() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 16,
    children: [
      ResponsiveGrid(
        columns: const Adaptive(compact: 1, medium: 2, expanded: 3),
        spacing: 16,
        children: [
          section('Project', [
            Text(name),
            TextInput(
              label: 'Project name',
              name: 'project',
              value: title,
              placeholder: 'Enter a name',
              required: true,
              error: error ? 'Enter a project name' : null,
              onChanged: (value) => setState(() {
                title = value;
                error = false;
              }),
              onSubmitted: (_) => save(),
            ),
            Button(
              label: 'Save project',
              icon: ArcaneIcon.save(),
              disabled: busy,
              onPressed: save,
            ),
          ]),
          section('Sessions', [
            Text('$count completed'),
            ProgressBar(value: (count / 10).clamp(0, 1), label: 'Session goal'),
            Button(label: 'Add session', onPressed: () => sessions(count + 1)),
            Button.outline(
              label: 'Reset sessions',
              onPressed: () => setState(() => resetting = true),
            ),
            ArcaneConfirmDialog(
              isOpen: resetting,
              title: 'Reset sessions?',
              message: 'This clears your session count.',
              confirmText: 'Reset count',
              destructive: true,
              onCancel: () => setState(() => resetting = false),
              onConfirm: () {
                setState(() => resetting = false);
                sessions(0);
              },
            ),
          ]),
          section('Attachment', [
            if (image != null)
              Image.memory(image!, alt: selected!.name)
            else
              const Text('Add a photo to your project.', muted: true),
            Button.outline(
              label: 'Choose image',
              disabled: busy,
              onPressed: () => pick(Operation.photo),
            ),
            if (context.services.supports(Operation.camera))
              Button.outline(
                label: 'Take photo',
                disabled: busy,
                onPressed: () => pick(Operation.camera),
              ),
            if (selected != null)
              Button(label: 'Save image', disabled: busy, onPressed: saveImage),
          ]),
        ],
      ),
      if (activity case final label?) ArcaneSpinner(label: label),
      if (status.isNotEmpty) Text(status),
      section('Work queue', queueContent()),
    ],
  );

  List<Widget> queueContent() {
    if (queueState == _QueueState.loading) {
      return const [Text('Loading work queue…')];
    }
    if (queueState != _QueueState.ready) {
      return [
        if (queueState == _QueueState.failed)
          const ArcaneAlert.warning(message: 'Could not restore the work queue')
        else
          const Text('Loading work queue…'),
        queueActions(),
      ];
    }
    return [
      if (!context.services.supports(Operation.write))
        const Text('Queue edits are temporary on this device.'),
      if (queueWriteError case final failure?)
        ArcaneAlert.warning(
          message: failure == ServiceStatus.permissionDenied
              ? 'Queue not saved. Allow storage access and try again.'
              : 'Queue not saved. Your edits are still here.',
        ),
      const Text('Mark a task done, then change the order.', muted: true),
      for (final entry in entries)
        Task(
          entry.name,
          key: ValueKey(entry),
          done: entry.done,
          onEdit: () => edit(entry),
          onChanged: (v) => updateQueue(() => entry.done = v),
        ),
      ArcaneDialog(
        isOpen: editing,
        title: original == null ? 'New task' : 'Edit task',
        onClose: () => setState(() => editing = false),
        child: TextInput(
          label: 'Task name',
          value: draft,
          error: taskError,
          onChanged: (v) => setState(() {
            draft = v;
            taskError = null;
          }),
          onSubmitted: (_) => commit(),
        ),
        actions: [Button(label: 'Save task', onPressed: commit)],
      ),
      queueActions(),
    ];
  }

  // Keep the focused action mounted through a retry, even when rows appear.
  Widget queueActions() => Wrap(
    key: const ValueKey('queue-actions'),
    spacing: 8,
    runSpacing: 8,
    children: [
      if (queueState != _QueueState.ready)
        Button(
          label: queueState == _QueueState.retrying
              ? 'Loading queue…'
              : 'Retry loading queue',
          onPressed: () {
            if (queueState != _QueueState.failed) return;
            setState(() => queueState = _QueueState.retrying);
            restoreQueue();
          },
        )
      else ...[
        if (queueWriteError != null)
          Button(label: 'Retry saving queue', onPressed: saveQueue),
        Button(label: 'Add task', onPressed: () => edit()),
        Button.outline(
          key: const ValueKey('reverse'),
          label: 'Reverse order',
          onPressed: () =>
              updateQueue(() => entries = entries.reversed.toList()),
        ),
        Button.ghost(
          key: const ValueKey('copy'),
          label: 'Copy queue',
          onPressed: () async {
            final result = await context.services.call(
              Operation.copy,
              entries.map((task) => task.name).join('\n'),
            );
            if (mounted) {
              context.notify(
                result.ok
                    ? 'Queue copied'
                    : 'Clipboard · ${result.status.name}',
              );
            }
          },
        ),
      ],
    ],
  );

  String? get reviewTitleError {
    final length = reviewTitle.trim().runes.length;
    if (length == 0) return 'Enter a review name';
    if (length < 3) return 'Add more characters';
    if (length > 40) return 'Shorten the review name';
    return null;
  }

  void previewReminder(Map<String, dynamic> values) {
    final date = reminderDate.currentValue.toIso8601String().split('T').first;
    final time = reminderTime.currentValue.format();
    final audience = reminderTeam.currentValue ? 'Team' : 'Personal';
    final notes = reminderNotes.currentValue.trim();
    setState(() {
      reminderTitle = (values['title'] as String).trim();
      reminderPreview = [
        reminderTitle,
        '$date at $time',
        reminderRepeat.currentValue,
        audience,
        if (notes.isNotEmpty) notes,
      ].join(' · ');
    });
  }

  Widget reminderEditor() => ArcaneFormProvider(
    initialValues: {'title': reminderTitle},
    validator: (values) => {
      'title': (values['title'] as String).trim().isEmpty
          ? 'Enter a reminder title'
          : null,
    },
    onSubmit: previewReminder,
    builder: (form) => ArcaneForm(
      submitText: 'Preview reminder',
      onSubmit: form.submit,
      children: [
        ArcaneFieldWrapper(
          labelText: 'Reminder title',
          required: true,
          error: form.errors['title'],
          field: TextInput(
            value: form.values['title'] as String,
            fullWidth: true,
            onChanged: (text) => form.setValue('title', text),
            onSubmitted: (_) => form.submit(),
          ),
        ),
        ArcaneFormSection(
          title: 'Schedule',
          description: 'Preview only. No notifications will be sent.',
          children: [
            ArcaneDateField(name: 'Reminder date', provider: reminderDate),
            ArcaneTimeField(name: 'Reminder time', provider: reminderTime),
            ArcaneEnumField<String>(
              name: 'Repeat reminder',
              options: const ['Once', 'Daily', 'Weekly'],
              provider: reminderRepeat,
            ),
            ArcaneBoolField(name: 'Include team', provider: reminderTeam),
            ArcaneStringField(
              name: 'Reminder notes',
              maxLines: 3,
              provider: reminderNotes,
            ),
            ArcaneColorField(name: 'Marker color', provider: reminderColor),
          ],
        ),
        if (reminderPreview != null)
          ArcaneAlert.info(title: 'Last preview', message: reminderPreview!),
      ],
    ),
  );

  void navigateWorkspace(Uri uri) {
    final path = uri.path.isEmpty ? uri.fragment : uri.path;
    final destination = Page.values
        .where((p) => '/${p.name}' == path)
        .firstOrNull;
    if (destination == null) return;
    if (destination != page) router?.go(destination);
    if (drawer) setState(() => drawer = false);
  }

  Widget sessionActions() {
    void goTo(int number) =>
        setState(() => recordPage = (number - 1) ~/ pageSize + 1);
    return ArcaneMenubar(
      openMenuIndex: sessionMenu,
      onMenuChange: (index) => setState(() => sessionMenu = index),
      menus: [
        ArcaneMenubarMenu(
          label: 'Selection',
          items: [
            MenuItemAction(
              label: 'Select all sessions',
              disabled: selectedSessions.length == _sessions.length,
              onSelect: () =>
                  setState(() => selectedSessions = _sessions.toSet()),
            ),
            MenuItemAction(
              label: 'Clear selection',
              disabled: selectedSessions.isEmpty,
              onSelect: () => setState(() => selectedSessions = {}),
            ),
          ],
        ),
        ArcaneMenubarMenu(
          label: 'Jump to',
          items: [
            MenuItemAction(
              label: 'First session',
              onSelect: () => goTo(_sessions.first),
            ),
            MenuItemAction(
              label: 'Last session',
              onSelect: () => goTo(_sessions.last),
            ),
            MenuItemAction(
              label: 'First selected session',
              disabled: selectedSessions.isEmpty,
              onSelect: () => goTo(selectedSessions.reduce(math.min)),
            ),
          ],
        ),
      ],
    );
  }

  Widget commandPalette() {
    final groups = <CommandGroup>[
      CommandGroup(
        heading: 'Workspace',
        items: [
          CommandItem(
            label: 'View project details',
            keywords: const ['summary', 'overview'],
            onSelect: () => setState(() => sheet = true),
          ),
          const CommandItem(label: 'Publish project', disabled: true),
          CommandItem(
            label: 'Show navigation',
            keywords: const ['drawer'],
            onSelect: () => setState(() => drawer = true),
          ),
        ],
      ),
      const CommandGroup(
        heading: 'Pages',
        items: [
          CommandItem(label: 'Open dashboard', href: '/dashboard'),
          CommandItem(label: 'Open Ascii playground', href: '/playground'),
        ],
      ),
    ];
    final terms = commandQuery
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((term) => term.isNotEmpty);
    final matches = <CommandGroup>[];
    for (final group in groups) {
      final items = group.items.where((item) {
        final text = [
          group.heading,
          item.label,
          ...?item.keywords,
        ].join(' ').toLowerCase();
        return terms.every(text.contains);
      }).toList();
      if (items.isNotEmpty) {
        matches.add(CommandGroup(heading: group.heading, items: items));
      }
    }

    void close() => setState(() {
      commandsOpen = false;
      commandQuery = '';
    });

    return ArcaneCommand.controlled(
      isOpen: commandsOpen,
      searchQuery: commandQuery,
      externalFilter: true,
      onSearch: (value) => setState(() => commandQuery = value),
      groups: matches,
      filteredItems: [for (final group in matches) ...group.items],
      onClose: close,
      onSelectItem: (item) {
        close();
        item.onSelect?.call();
      },
      onNavigate: navigateWorkspace,
    );
  }

  Widget gallery() => Collection(
    children: [
      ArcaneBreadcrumbs(
        showHomeIcon: true,
        onNavigate: navigateWorkspace,
        items: const [
          BreadcrumbItem(label: 'Project dashboard', href: '#/dashboard'),
          BreadcrumbItem(label: 'Gallery components'),
        ],
      ),
      ResponsiveGrid(
        columns: const Adaptive(compact: 1, medium: 2, expanded: 3),
        children: [
          section('Actions', [
            for (final variant in ButtonVariant.values)
              Button(
                label: variant.name,
                variant: variant,
                onPressed: () {
                  final message = 'Selected ${variant.name}';
                  const title = 'Button preview';
                  switch (variant) {
                    case ButtonVariant.destructive:
                      notices.error(message, title: title);
                    case ButtonVariant.success:
                      notices.success(message, title: title);
                    case ButtonVariant.warning:
                      notices.warning(message, title: title);
                    default:
                      notices.info(message, title: title);
                  }
                },
              ),
            const Button(label: 'Disabled', disabled: true),
            ArcaneSonner(manager: notices, offset: 12),
            if (context.services.supports(feedbackPulse))
              Button.outline(
                label: 'Test haptics',
                onPressed: () async {
                  final response = await context.services.call(
                    feedbackPulse,
                    null,
                  );
                  if (mounted) {
                    context.notify(
                      response.ok
                          ? 'Haptic feedback requested'
                          : 'Haptics unavailable',
                    );
                  }
                },
              ),
          ]),
          section('Controls', [
            ArcaneToggleSwitch.success(
              id: 'notifications',
              label: 'Notifications',
              labelLeft: true,
              value: checked,
              onChanged: (v) => setState(() => checked = v),
            ),
            ArcaneCheckbox.primary(
              id: 'include-notes',
              label: 'Include notes',
              checked: includeNotes,
              onChanged: (v) => setState(() => includeNotes = v),
            ),
            Text('Progress · ${(level * 100).round()}%'),
            Slider(
              label: 'Progress',
              value: level,
              onChanged: (v) => setState(() => level = v),
            ),
            ProgressBar(value: level),
            DatePicker(
              label: 'Review',
              value: date,
              onChanged: (v) => setState(() => date = v),
            ),
            const Tooltip(
              message: 'This item is ready',
              child: ArcaneStatusBadge.success('Ready'),
            ),
            ArcaneDropdownMenu(
              id: 'review-actions',
              width: 264,
              trigger: Button.outline(
                label: 'Open menu',
                icon: ArcaneIcon.layers(size: IconSize.sm),
              ),
              items: [
                const MenuItemLabel(label: 'Project'),
                MenuItemAction(
                  label: 'Show sheet',
                  icon: ArcaneIcon.fileText(),
                  description: 'View project details',
                  onSelect: () => setState(() => sheet = true),
                ),
                MenuItemAction(
                  label: 'Show drawer',
                  icon: ArcaneIcon.panelRight(),
                  onSelect: () => setState(() => drawer = true),
                ),
                MenuItemAction(
                  label: 'Project dashboard',
                  href: '#/dashboard',
                  onNavigate: navigateWorkspace,
                ),
                const MenuItemSeparator(),
                const MenuItemLabel(label: 'Schedule'),
                MenuItemCheckbox(
                  label: 'Keep schedule pinned',
                  checked: pinned,
                  onChanged: (value) => setState(() => pinned = value),
                ),
                MenuItemSubmenu(
                  label: 'Review cadence',
                  icon: ArcaneIcon.calendarDays(),
                  children: [
                    for (final weeks in [1, 2, 3, 4])
                      MenuItemRadio(
                        label: weeks == 1 ? 'Weekly' : 'Every $weeks weeks',
                        group: 'Review cadence',
                        value: '$weeks',
                        selected: cadence == weeks,
                        disabled: weeks == 3,
                        onChanged: (value) =>
                            setState(() => cadence = int.parse(value)),
                      ),
                  ],
                ),
              ],
            ),
            Button.outline(
              label: 'Find a command',
              icon: ArcaneIcon.search(),
              onPressed: () => setState(() => commandsOpen = true),
            ),
            commandPalette(),
            ArcaneNavDropdown(
              label: 'Jump to page',
              width: 272,
              alignRight: true,
              onNavigate: navigateWorkspace,
              content: Collection(
                gap: 6,
                children: [
                  const ArcaneDropdownSectionHeader(title: 'Workspace pages'),
                  ArcaneDropdownItem(
                    label: 'Project overview',
                    href: '#/dashboard',
                    icon: ArcaneIcon.house(),
                    description: 'Edit tasks and attachments.',
                  ),
                  const ArcaneDropdownDivider(),
                  ArcaneDropdownItem(
                    label: 'Current gallery',
                    href: '#/gallery',
                    icon: ArcaneIcon.layers(),
                    variant: ArcaneDropdownItemStyle.compact,
                  ),
                  ArcaneDropdownItem(
                    label: 'Explore Ascii',
                    href: '#/playground',
                    icon: ArcaneIcon.grid2x2(),
                    variant: ArcaneDropdownItemStyle.compact,
                  ),
                ],
              ),
            ),
            ArcaneSheet(
              isOpen: sheet,
              title: 'Project details',
              child: Text(name),
              onClose: () => setState(() => sheet = false),
            ),
            ArcaneDrawer(
              id: 'work-queue',
              isOpen: drawer,
              width: 'min(25rem, 100%)',
              header: const Text('Work queue', heading: true),
              child: ArcaneSidebar.controlled(
                isCollapsed: workspaceCollapsed,
                onCollapseChanged: (next) =>
                    setState(() => workspaceCollapsed = next),
                label: 'Workspace',
                rightSide: true,
                onNavigate: navigateWorkspace,
                children: [
                  ArcaneSidebarGroup(
                    label: 'Pages',
                    children: [
                      ArcaneSidebarItem(
                        label: 'Project dashboard',
                        icon: ArcaneIcon.house(),
                        href: '#/dashboard',
                      ),
                      ArcaneSidebarItem(
                        label: 'Component gallery',
                        icon: ArcaneIcon.layers(),
                        href: '#/gallery',
                        selected: true,
                      ),
                      ArcaneSidebarItem(
                        label: 'Ascii scenes',
                        icon: ArcaneIcon.grid2x2(),
                        href: '#/playground',
                      ),
                    ],
                  ),
                  const ArcaneSidebarSeparator(),
                  ArcaneSidebarSubMenu(
                    label: 'Queue items',
                    icon: ArcaneIcon.listIcon(),
                    defaultOpen: true,
                    children: [
                      for (final entry in entries)
                        ArcaneSidebarItem(
                          label: entry.name,
                          key: ValueKey(entry),
                          icon: ArcaneIcon.fileText(),
                          onTap: () {
                            router?.go(Page.dashboard);
                            edit(entry);
                          },
                        ),
                    ],
                  ),
                  const ArcaneSidebarExpanded(
                    children: [Text('Choose a task to edit it.', muted: true)],
                  ),
                ],
              ),
              onClose: () => setState(() => drawer = false),
            ),
          ]),
          section('Activity', [
            const Text('Weekly sessions'),
            Text(asciiSparkline([3, 5, 1, 4, 2, 6, 8, count])),
            Search(
              label: 'Find a record',
              placeholder: 'Record number',
              value: recordQuery,
              onChanged: filterRecords,
              onSubmitted: (_) {
                if (matches.isNotEmpty) chooseRecord(matches.first);
              },
              showDropdown:
                  recordQuery.trim().isNotEmpty && chosenRecord == null,
              results: [
                for (final n in matches.take(3))
                  SearchResult(
                    title: 'Open record $n',
                    onTap: () => chooseRecord(n),
                  ),
              ],
            ),
            if (chosenRecord != null) Text('Viewing record $chosenRecord'),
            if (matches.isEmpty)
              ArcaneEmptyState.noResults(
                title: 'No matching records',
                description: 'Try a number between 1 and 10,000.',
                variant: EmptyStateStyle.compact,
                action: Button.outline(
                  label: 'Show all records',
                  onPressed: () => filterRecords(''),
                ),
              )
            else
              _RecordList(matches),
          ]),
        ],
      ),
      section('Planning', [
        ArcaneForm(
          submitText: 'Review options',
          onSubmit: () => setState(() => actionsOpen = true),
          children: [
            ArcaneSelect(
              label: 'Priority',
              fullWidth: true,
              value: priority,
              placeholder: 'Choose a priority',
              options: const [
                ArcaneSelectOption(label: 'Normal', value: 'normal'),
                ArcaneSelectOption(label: 'Urgent', value: 'urgent'),
                ArcaneSelectOption(
                  label: 'Archived',
                  value: 'archived',
                  disabled: true,
                ),
              ],
              onChanged: (value) => setState(() => priority = value),
            ),
            TextArea(
              label: 'Review notes',
              id: 'review-notes',
              rows: 3,
              minWidth: 280,
              maxWidth: 640,
              minHeight: 112,
              maxHeight: 320,
              value: notes,
              onChanged: (value) => setState(() => notes = value),
            ),
            const ArcaneAccordion(
              bordered: true,
              items: [
                ArcaneAccordionItem(
                  title: 'How do priorities work?',
                  content: 'Urgent items are reviewed first.',
                ),
                ArcaneAccordionItem(
                  title: 'Can I change a priority?',
                  content: 'Choose another priority before review.',
                ),
              ],
            ),
          ],
        ),
        ArcaneActionSheet(
          isOpen: actionsOpen,
          title: 'Review priority',
          message: priority == null
              ? 'No priority selected'
              : 'Priority is $priority',
          onClose: () => setState(() => actionsOpen = false),
          actions: [
            ActionSheetItem(
              label: 'Clear priority',
              disabled: priority == null,
              onTap: () => setState(() => priority = null),
            ),
          ],
        ),
      ]),
      section('Review schedule', [
        ArcaneRadioGroup<String>(
          id: 'delivery-mode',
          label: 'Delivery',
          value: delivery,
          name: 'delivery',
          variant: RadioGroupVariant.cards,
          layout: RadioGroupLayout.grid,
          options: const [
            RadioOption(value: 'Digest', label: 'Daily digest'),
            RadioOption(value: 'Paused', label: 'Paused', disabled: true),
            RadioOption(value: 'Instant', label: 'Immediately'),
          ],
          onChanged: (value) => setState(() => delivery = value),
        ),
        const ArcaneSeparator.withLabel(label: 'Review team'),
        const ArcaneAvatarGroup.toRight(
          overlap: 8,
          maxVisible: 3,
          avatars: [
            ArcaneAvatar.circle(initials: 'MC', label: 'Mira Chen'),
            ArcaneAvatar.circle(initials: 'AR', label: 'Alex Ross'),
            ArcaneAvatar.circle(initials: 'KL', label: 'Kai Lee'),
            ArcaneAvatar.circle(initials: 'SE', label: 'Sam Ellis'),
            ArcaneAvatar.circle(initials: 'JS', label: 'Jo Shah'),
          ],
        ),
        const Text('Assign a reviewer'),
        ArcaneAvatarGroup(
          avatars: [
            ArcaneAvatar.circle(
              initials: 'MC',
              label: 'Assign Mira Chen',
              badge: const ArcaneAvatarBadge.online(),
              onTap: () => setState(() => reviewer = 'Mira'),
            ),
            ArcaneAvatar.rounded(
              initials: 'AR',
              label: 'Assign Alex Ross',
              badge: const ArcaneAvatarBadge.away(),
              onTap: () => setState(() => reviewer = 'Alex'),
            ),
            const ArcaneAvatar.square(
              initials: 'KL',
              label: 'Kai Lee',
              badge: ArcaneAvatarBadge.offline(),
            ),
          ],
        ),
        ArcaneCombobox<String>(
          label: 'Reviewer',
          placeholder: 'Choose a reviewer',
          searchPlaceholder: 'Find reviewer',
          value: reviewer,
          options: const [
            ComboboxOption(
              value: 'Mira',
              label: 'Mira Chen',
              group: 'Design',
              keywords: ['visual'],
            ),
            ComboboxOption(
              value: 'Alex',
              label: 'Alex Ross',
              group: 'Engineering',
              keywords: ['mobile'],
            ),
            ComboboxOption(
              value: 'Kai',
              label: 'Kai Lee',
              group: 'Engineering',
              disabled: true,
            ),
          ],
          onChanged: (value) => setState(() => reviewer = value),
        ),
        ArcaneDatePicker.range(
          label: 'Review window',
          rangeValue: reviewWindow,
          disabledDates: (day) => day.weekday == DateTime.sunday,
          onRangeChanged: (value) => setState(() => reviewWindow = value),
        ),
        ArcaneToggleButton(
          id: 'single-topic',
          label: 'One topic only',
          value: oneTopic,
          onChanged: (value) => setState(() => oneTopic = value),
        ),
        ArcaneToggleGroup.controlled(
          id: 'review-topics',
          type: oneTopic ? ToggleGroupType.single : ToggleGroupType.multiple,
          value: primaryTopic,
          onChanged: (value) => setState(() => primaryTopic = value),
          ariaLabel: 'Topics',
          items: [
            ToggleGroupItem.text('Design', label: 'Design review'),
            ToggleGroupItem.text('Research', label: 'User research'),
            ToggleGroupItem.text('Delivery', label: 'Shipping'),
          ],
          values: topics,
          onMultiChanged: (values) => setState(() => topics = values),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ArcaneCycleButton<int>(
              id: 'cadence',
              options: const [
                CycleOption(value: 1, label: 'Every week'),
                CycleOption(value: 2, label: 'Every two weeks'),
                CycleOption(value: 4, label: 'Every four weeks'),
              ],
              value: cadence,
              onChanged: (v) => setState(() => cadence = v),
            ),
            ArcaneToggleButton(
              id: 'pin-schedule',
              label: 'Pin schedule',
              value: pinned,
              onChanged: (v) => setState(() => pinned = v),
            ),
          ],
        ),
        Text(
          '$delivery · ${reviewer ?? "Unassigned"} · $topicSummary${pinned ? " · Pinned" : ""}',
        ),
      ]),
      Card(
        child: Collection(
          children: [
            ArcaneFieldSet(
              disabled: titleLocked,
              children: [
                const ArcaneFieldLegend('Review title'),
                if (showTitleTip)
                  ArcaneAlert.info(
                    title: 'Naming a review',
                    message:
                        'Start with your project name or enter a title below.',
                    action: Button.outline(
                      label: 'Use project name',
                      onPressed: () => setState(() {
                        reviewTitle = name;
                        validateTitle = true;
                      }),
                    ),
                    dismissible: true,
                    onDismiss: () => setState(() => showTitleTip = false),
                  ),
                ArcaneFieldGroup(
                  children: [
                    ArcaneFormField(
                      orientation: FieldOrientation.responsive,
                      labelWidth: 150,
                      children: [
                        const ArcaneFieldLabel('Review name', required: true),
                        ArcaneFieldContent(
                          children: [
                            TextInput(
                              name: 'review-name',
                              value: reviewTitle,
                              fullWidth: true,
                              onChanged: (value) =>
                                  setState(() => reviewTitle = value),
                              onSubmitted: (_) =>
                                  setState(() => validateTitle = true),
                            ),
                            const ArcaneFieldDescription(
                              'Use 3 to 40 characters.',
                            ),
                            ArcaneFieldError(
                              validateTitle ? reviewTitleError : null,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Button(
                      label: 'Check title',
                      onPressed: () => setState(() => validateTitle = true),
                    ),
                    if (validateTitle)
                      if (reviewTitleError == null)
                        const ArcaneStatusBadge.successSolid('Title accepted')
                      else
                        const ArcaneStatusBadge.warning('Needs changes'),
                  ],
                ),
              ],
            ),
            const ArcaneFieldSeparator(),
            Checkbox(
              value: titleLocked,
              label: 'Lock title',
              onChanged: (locked) => setState(() => titleLocked = locked),
            ),
          ],
        ),
      ),
      section('Review reminder', [reminderEditor()]),
      section('Digit entry', [const _SampleCode()]),
      Section(
        card: true,
        title: const Text('Review capacity', heading: true),
        showDivider: true,
        children: [
          Checkbox(
            label: 'Set a minimum',
            value: useRange,
            onChanged: (next) => setState(() => useRange = next),
          ),
          ArcaneSlider.controlled(
            id: 'review-hours',
            isRange: useRange,
            value: maxHours,
            min: 0,
            max: 10,
            rangeMin: lowerHours,
            rangeMax: maxHours,
            onChanged: (hours) => setState(() {
              maxHours = hours;
              if (lowerHours > hours) lowerHours = hours;
            }),
            step: 1,
            label: 'Review hours',
            valueSuffix: ' h',
            showSteps: true,
            onRangeChanged: (low, high) => setState(() {
              lowerHours = low;
              maxHours = high;
            }),
          ),
          Carpet(
            minItemWidth: 260,
            children: [
              FancyProgressBar(
                label: 'Maximum allocation',
                value: maxHours / 10,
              ),
              ArcaneCircularProgress(
                label: 'Minimum allocation',
                value: minHours / 10,
              ),
            ],
          ),
          Expander(
            header: const Text('Allocation breakdown'),
            child: Collection(
              children: [
                const ArcaneSpecRow(
                  label: 'Total review time',
                  value: '10 hours',
                  highlight: true,
                ),
                ArcaneFeatureRow(
                  feature: 'Minimum review commitment',
                  included: useRange,
                  strikethrough: false,
                ),
                StatCardRow(
                  columns: 2,
                  cards: [
                    StatCard(
                      label: 'Reserved time',
                      value: '${(minHours * 10).round()}%',
                      description: 'Minimum share of the review window',
                    ),
                    StatCard(
                      label: 'Available time',
                      value: '${((10 - maxHours) * 10).round()}%',
                      description: 'Share outside the maximum',
                    ),
                  ],
                ),
                StaticTable(
                  label: 'Allocated hours',
                  striped: true,
                  headers: const ['Limit', 'Hours', 'Share'],
                  alignments: const [
                    TextAlign.start,
                    TextAlign.end,
                    TextAlign.end,
                  ],
                  rows: [
                    for (final entry in [
                      ('Minimum', minHours),
                      ('Maximum', maxHours),
                    ])
                      [
                        Text(entry.$1),
                        Text(entry.$2.toStringAsFixed(0)),
                        Text('${(entry.$2 * 10).round()}%'),
                      ],
                  ],
                ),
                KeyValueTable(
                  rows: [
                    KeyValueRow.text(
                      'Flexible hours',
                      (maxHours - minHours).toStringAsFixed(0),
                    ),
                    KeyValueRow.text(
                      'Unallocated hours',
                      (10 - maxHours).toStringAsFixed(0),
                    ),
                  ],
                ),
                const Text('Half-hour review slots', weight: FontWeight.w600),
                ArcaneSlotCounterRow(
                  gap: 16,
                  counters: [
                    ArcaneSlotCounter(
                      label: 'Reserved',
                      fixedValue: (minHours * 2).round(),
                    ),
                    ArcaneSlotCounter(
                      label: 'Flexible',
                      fixedValue: ((maxHours - minHours) * 2).round(),
                    ),
                    ArcaneSlotCounter(
                      label: 'Unallocated',
                      fixedValue: ((10 - maxHours) * 2).round(),
                    ),
                  ],
                ),
                ArcaneStructuredCard(
                  header: const Text(
                    'How realistic is this allocation?',
                    weight: FontWeight.bold,
                  ),
                  body: RatingStars(
                    rating: capacityRating.toDouble(),
                    interactive: true,
                    onRatingChanged: (rating) =>
                        setState(() => capacityRating = rating),
                  ),
                  footer: Text(
                    capacityRating == 0
                        ? 'Choose a rating'
                        : 'Your rating is $capacityRating out of 5',
                  ),
                ),
                if (allocationNote.isNotEmpty) Text(allocationNote),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    Button.outline(
                      label: 'Edit allocation note',
                      onPressed: () => setState(() => editingAllocation = true),
                    ),
                    Button.ghost(
                      label: 'Clear feedback',
                      onPressed: capacityRating == 0 && allocationNote.isEmpty
                          ? null
                          : () => setState(() => clearingAllocation = true),
                    ),
                  ],
                ),
                DialogText(
                  title: 'Allocation note',
                  isOpen: editingAllocation,
                  description: 'Explain your rating in up to 120 characters.',
                  maxLength: 120,
                  maxLines: 3,
                  initialValue: allocationNote,
                  onCancel: () => setState(() => editingAllocation = false),
                  onConfirm: (note) => setState(() {
                    allocationNote = note.trim();
                    editingAllocation = false;
                  }),
                ),
                ConfirmText(
                  title: 'Clear allocation feedback?',
                  confirmPhrase: 'CLEAR',
                  description:
                      'This removes the note and rating from this preview.',
                  isOpen: clearingAllocation,
                  onCancel: () => setState(() => clearingAllocation = false),
                  onConfirm: (_) => setState(() {
                    clearingAllocation = false;
                    capacityRating = 0;
                    allocationNote = '';
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
      section('Review workspace', [
        MutableText(
          workspaceTitle,
          placeholder: 'Name this workspace',
          onChanged: (title) => setState(() => workspaceTitle = title.trim()),
        ),
        ArcaneMegaMenu(
          label: 'Workspace names',
          sections: [
            ArcaneMegaMenuSection(
              title: 'Schedule',
              items: [
                for (final name in ['Daily check-in', 'Monthly planning'])
                  MenuItemAction(
                    label: name,
                    onSelect: () => setState(() => workspaceTitle = name),
                  ),
              ],
            ),
            ArcaneMegaMenuSection(
              title: 'Default',
              items: [
                MenuItemAction(
                  label: 'Restore name',
                  onSelect: () =>
                      setState(() => workspaceTitle = 'Weekly review'),
                ),
              ],
            ),
          ],
          footer: const Text.bodySmall('Names apply to this preview only.'),
        ),
        const Text(
          'Drag the divider or focus it and use the arrow keys. Press Enter to hide or restore the brief.',
        ),
        const ArcaneResizable(
          height: 220,
          panels: [
            ResizablePanelData(
              label: 'Brief',
              defaultSize: 40,
              minSize: 30,
              maxSize: 65,
              collapsible: true,
              child: Text(
                'Check the scope and timing of each review before assigning a date.',
              ),
            ),
            ResizablePanelData(
              label: 'Checklist',
              minSize: 35,
              child: Collection(
                gap: 8,
                children: [
                  Text('Review checklist', weight: FontWeight.bold),
                  Text('1. Confirm available hours'),
                  Text('2. Assign a reviewer'),
                  Text('3. Set the reminder'),
                ],
              ),
            ),
          ],
        ),
      ]),
      Expander(
        header: const Text('Review templates'),
        child: Collection(
          children: [
            const ArcaneInlineHeroBanner(
              message: 'Reorder templates with the handles or arrow buttons.',
            ),
            const _TemplateHelp(),
            const ArcaneNavigableCarousel(
              label: 'Preparation tips',
              children: [
                Text('Agenda: list the decisions the team needs to make.'),
                Text('Handover: assign each follow-up to one person.'),
              ],
            ),
            ArcaneGallery(
              ariaLabel: 'Template order',
              captionPlacement: ArcaneGalleryCaptionPlacement.belowMedia,
              dragMode: GalleryDragMode.reorder,
              draggableTiles: true,
              tiles: [
                for (final (name, icon) in [
                  ('Agenda', ArcaneIcon.calendar()),
                  ('Handover', ArcaneIcon.clipboardCheck()),
                ])
                  ArcaneGalleryTile(
                    dragId: name,
                    title: name,
                    media: const ArcaneGalleryMedia(aspectRatio: 3),
                    mediaChild: Center(child: icon.sized(IconSize.xl)),
                  ),
              ],
            ),
            const Text('Before sharing', heading: true),
            const ArcaneCheckList(
              items: [
                'Check the order of the review templates.',
                'Confirm who will follow up on each decision.',
              ],
            ),
          ],
        ),
      ),
      Expander(
        header: const Text('Review cycle'),
        child: Collection(
          children: [
            const MinimalismDatum(label: 'Steps', value: '3'),
            const MinimalismReveal(
              child: MinimalismText('Plan the meeting. Record the decisions.'),
            ),
            Center(
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 320),
                child: MinimalismOrbit(
                  animated: rotateReview,
                  duration: const Duration(seconds: 30),
                  children: [
                    for (final label in ['Plan', 'Meet', 'Log'])
                      Builder(
                        builder: (context) => Container(
                          color: Color(context.theme.colors.surface),
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Text(
                            label,
                            size: FontSize.xs,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Button(
              label: 'Rotate steps',
              pressed: rotateReview,
              onPressed: () => setState(() => rotateReview = !rotateReview),
            ),
          ],
        ),
      ),
      Expander(
        header: const Text('Review roles'),
        child: Collection(
          children: [
            const Text(
              'Select a role to keep it highlighted. Select it again to clear the highlight.',
            ),
            ArcaneFlexiCards(
              items: [
                FlexiCardItem(
                  icon: ArcaneIcon.calendar(),
                  shortText: 'Facilitator',
                  longText: 'Set the agenda and keep time.',
                ),
                FlexiCardItem(
                  icon: ArcaneIcon.clipboardCheck(),
                  shortText: 'Recorder',
                  longText: 'Capture decisions and follow-up dates.',
                ),
              ],
            ),
            const Text('After the review', heading: true),
            ArcaneFlexiCardsSimple(
              items: [
                FlexiCardItem(
                  icon: ArcaneIcon.save(),
                  shortText: 'Save notes',
                  longText: 'File the summary with the project.',
                ),
                FlexiCardItem(
                  icon: ArcaneIcon.users(),
                  shortText: 'Assign owners',
                  longText: 'Confirm who will take each action.',
                ),
              ],
            ),
          ],
        ),
      ),
      Expander(
        header: const Text('Planning board'),
        child: Collection(
          children: [
            const Text(
              'Drag a handle or select it for move buttons. Shift and the arrow keys also move a tile.',
            ),
            ArcaneGallery(
              id: 'planning-board',
              ariaLabel: 'Planning stages',
              draggableTiles: true,
              minColumnWidth: 210,
              tiles: [
                for (final (name, icon) in [
                  ('Outline', ArcaneIcon.clipboardCheck()),
                  ('Schedule', ArcaneIcon.calendar()),
                  ('Assign', ArcaneIcon.user()),
                  ('Approve', ArcaneIcon.check()),
                  ('Archive', ArcaneIcon.archive()),
                ])
                  ArcaneGalleryTile(
                    dragId: name,
                    media: ArcaneGalleryMedia(aspectRatio: 4, alt: name),
                    mediaChild: Center(child: icon.sized(IconSize.xl)),
                  ),
              ],
            ),
          ],
        ),
      ),
      const Expander(
        header: Text('Review highlights'),
        child: ArcaneInfiniteCarousel(
          label: 'Meeting checklist',
          animationDuration: 24,
          children: [
            Card(child: Text('Before the meeting, share the agenda.')),
            Card(child: Text('Start with the decisions still open.')),
            Card(child: Text('Give every action an owner.')),
            Card(child: Text('Agree on a date for the next review.')),
          ],
        ),
      ),
      const Expander(
        header: Text('Review cover'),
        child: ArcaneGallery(
          ariaLabel: 'Cover artwork',
          captionPlacement: ArcaneGalleryCaptionPlacement.belowMedia,
          tiles: [
            ArcaneGalleryTile(
              media: reviewCover,
              title: 'Mountain lake',
              meta: 'The cover adapts to the width and pixel density of your screen.',
            ),
          ],
        ),
      ),
      Expander(
        header: const Text('Review history'),
        child: ArcaneScrollRailLayout(
          rail: ArcaneScrollRail.left(
            label: 'Past reviews',
            height: 180,
            scrollPersistenceId: 'review-history',
            children: [for (var n = 1; n <= 18; n++) Text('Review session $n')],
          ),
          child: const ArcaneBox.card(
            padding: PaddingPreset.md,
            children: [
              Text('Session archive', weight: FontWeight.bold),
              Text(
                'The history keeps its scroll position while you check the rest of this page.',
              ),
            ],
          ),
        ),
      ),
      section('Typography', [
        const Text.heading2('Project brief'),
        const Text.body('Review the scope and share feedback with your team.'),
        const RichText(
          children: [
            TextSpan('Status ', weight: FontWeight.bold),
            TextSpan('Ready for review', fontStyle: FontStyle.italic),
          ],
        ),
        const Text.code('dart run tool/verify.dart'),
        const ArcaneToolbar(
          children: [Text('Close a menu or dialog'), ArcaneKbd('Escape')],
        ),
        const Text.truncated(
          'A long line of project notes is truncated to fit the available column width.',
        ),
      ]),
      section('Queue preview', [
        ArcaneToggleButton(
          label: 'Preview loading state',
          value: previewLoading,
          onChanged: (v) => setState(() => previewLoading = v),
        ),
        const Text(
          'Right-click or long press a review for more options. With a keyboard, use Shift + F10.',
        ),
        const ArcaneSeparator.dashed(),
        if (previewLoading)
          const ArcaneSkeletonCard(lines: 2)
        else
          ArcaneScrollArea.vertical(
            height: 136,
            label: 'Upcoming reviews',
            scrollbar: ScrollbarVisibility.always,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Collection(
              gap: 8,
              children: [
                for (final n in _records.take(10))
                  ArcaneContextMenu(
                    id: 'review-$n',
                    trigger: Button.ghost(
                      label: 'Review #$n',
                      onPressed: () => chooseRecord(n),
                    ),
                    items: [
                      MenuItemAction(
                        label: 'View record',
                        onSelect: () => chooseRecord(n),
                      ),
                      MenuItemAction(
                        label: 'Find related records',
                        onSelect: () => filterRecords('$n'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
      ]),
      section('Records', [
        ArcaneTabs(
          label: 'Record views',
          fill: true,
          tabs: [
            ArcaneTabItem(
              label: 'Table',
              icon: ArcaneIcon.table(size: IconSize.sm),
              content: Collection(
                children: [
                  sessionActions(),
                  Selector<int>(
                    id: 'session-count',
                    label: 'Sessions per page',
                    placeholder: 'Default (3)',
                    values: const [5, 10, 15],
                    labelBuilder: (n) => '$n sessions',
                    value: rowsPerPage,
                    canUnselect: true,
                    onChanged: resizePage,
                  ),
                  Text('${selectedSessions.length} sessions selected'),
                  DataTable<int>(
                    label: 'Project sessions',
                    rowLabel: (i) => 'session $i',
                    selectable: true,
                    selectedItems: selectedSessions,
                    onSelectionChanged: (items) =>
                        setState(() => selectedSessions = items),
                    items: _sessions
                        .skip((recordPage - 1) * pageSize)
                        .take(pageSize)
                        .toList(),
                    columns: [
                      DataColumn(
                        header: 'Session',
                        sortable: true,
                        compare: (a, b) => a.compareTo(b),
                        builder: (i) => Text('Session $i'),
                      ),
                      DataColumn(header: 'Project', builder: (i) => Text(name)),
                    ],
                  ),
                  ArcanePagination(
                    currentPage: recordPage,
                    totalPages: (_sessions.length / pageSize).ceil(),
                    onPageChange: (v) => setState(() => recordPage = v),
                  ),
                ],
              ),
            ),
            ArcaneTabItem(
              label: 'Calendar',
              content: ArcaneCalendar(
                id: 'review-calendar',
                selected: date,
                onSelect: (v) => setState(() => date = v),
              ),
            ),
            const ArcaneTabItem(
              label: 'Chart',
              content: ArcaneChart(
                points: [
                  ArcaneChartPoint(label: 'Mon', value: 4),
                  ArcaneChartPoint(label: 'Tue', value: 7),
                  ArcaneChartPoint(label: 'Wed', value: 5),
                ],
              ),
            ),
          ],
        ),
      ]),
    ],
  );
  Widget playground() => section('Ascii playground', [
    AsciiText(effect.name),
    AsciiField(
      controller: scene,
      palette: palette,
      effect: effect,
      glyphs: glyphs,
      interaction: interaction,
      density: density,
      label: '${effect.name} character scene',
    ),
    Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 200,
          child: ArcaneSelect.strings(
            label: 'Scene',
            value: effect.name,
            options: AsciiEffect.values.map((e) => e.name).toList(),
            onChanged: (v) =>
                setState(() => effect = AsciiEffect.values.byName(v)),
          ),
        ),
        SizedBox(
          width: 200,
          child: ArcaneSelect.strings(
            label: 'Glyphs',
            value: glyphs.name,
            options: AsciiGlyphs.values.map((e) => e.name).toList(),
            onChanged: (v) =>
                setState(() => glyphs = AsciiGlyphs.values.byName(v)),
          ),
        ),
        SizedBox(
          width: 200,
          child: ArcaneSelect.strings(
            label: 'Palette',
            value: palette.name,
            options: AsciiPalette.values.map((p) => p.name).toList(),
            onChanged: (v) =>
                setState(() => palette = AsciiPalette.values.byName(v)),
          ),
        ),
        SizedBox(
          width: 200,
          child: ArcaneSelect.strings(
            label: 'Pointer',
            value: interaction.name,
            options: AsciiInteraction.values.map((v) => v.name).toList(),
            onChanged: (value) => setState(
              () => interaction = AsciiInteraction.values.byName(value),
            ),
          ),
        ),
        Button.outline(
          label: 'Copy scene',
          onPressed: () async {
            final text = scene.capture();
            if (text.isEmpty) {
              context.notify('Bring the scene into view to capture it');
              return;
            }
            final result = await context.services.call(Operation.copy, text);
            if (mounted) {
              context.notify(
                result.ok ? 'Scene copied' : 'Clipboard unavailable',
              );
            }
          },
        ),
        Button.outline(
          label: 'Next scene',
          onPressed: () => setState(
            () => effect = AsciiEffect
                .values[(effect.index + 1) % AsciiEffect.values.length],
          ),
        ),
      ],
    ),
    ResponsiveGrid(
      columns: const Adaptive(compact: 1, medium: 2, expanded: 3),
      children: [
        ArcaneSlider(
          label: 'Intensity',
          value: intensity * 100,
          min: 10,
          max: 100,
          step: 10,
          valueSuffix: '%',
          disabled: reduce,
          onChanged: (value) => motion(speed: value / 100),
        ),
        ArcaneSlider(
          label: 'Density',
          value: density * 100,
          min: 10,
          max: 200,
          step: 10,
          valueSuffix: '%',
          onChanged: (value) => setState(() => density = value / 100),
        ),
        ToggleSwitch(
          label: 'Reduce motion',
          value: reduce,
          onChanged: (v) => motion(paused: v),
        ),
      ],
    ),
    const AsciiDivider(pattern: '─·'),
    const AsciiHeading('SIGNAL'),
    AsciiFrame(
      style: AsciiFrameStyle.corners,
      child: AsciiSignal(
        label: 'Wave amplitude',
        columns: 24,
        history: List.generate(24, (i) => _wave((i - 24) / 10)),
        sample: _wave,
      ),
    ),
    const Text.heading2('Image conversion'),
    AsciiImage(
      sampleImage,
      label: 'Sunset over water in text',
      palette: palette,
    ),
  ]);
  @override
  Widget build(BuildContext context) {
    final system = context.systemAppearance;
    final brightness = mode.resolve(system.brightness);
    final dark = brightness == Brightness.dark;
    final contrast = contrastOverride ?? system.highContrast;
    return ArcaneThemeProvider(
      theme: theme,
      brightness: brightness,
      highContrast: contrast,
      reduceMotion: reduce || system.reduceMotion,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (c, b) {
            final inset = c.theme.inset.at(b.maxWidth);
            return SingleChildScrollView(
              child: Center(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 1440),
                  padding: EdgeInsets.all(inset),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 20,
                    children: [
                      const Wrap(
                        spacing: 16,
                        runSpacing: 12,
                        children: [
                          Text(
                            'Arcane UI',
                            heading: true,
                            role: TextRole.title,
                          ),
                          PlatformSlot(
                            hostMark,
                            'Preview',
                            fallback: Badge(label: 'Preview'),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final p in Page.values)
                            Button(
                              label: ['Dashboard', 'Gallery', 'Ascii'][p.index],
                              variant: p == page
                                  ? ButtonVariant.primary
                                  : ButtonVariant.outline,
                              onPressed: () {
                                if (page != p) router?.go(p);
                              },
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          SizedBox(
                            width: 196,
                            child: ArcaneSelect.strings(
                              label: 'Theme',
                              value: theme.name,
                              options: ArcaneTheme.presets
                                  .map((e) => e.name)
                                  .toList(),
                              onChanged: (v) => setState(
                                () => theme = ArcaneTheme.presets.firstWhere(
                                  (e) => e.name == v,
                                ),
                              ),
                            ),
                          ),
                          Button.outline(
                            label: dark ? 'Light mode' : 'Dark mode',
                            onPressed: () => setState(
                              () => mode = dark
                                  ? ThemeMode.light
                                  : ThemeMode.dark,
                            ),
                          ),
                          Button.outline(
                            label: contrast
                                ? 'Normal contrast'
                                : 'High contrast',
                            onPressed: () =>
                                setState(() => contrastOverride = !contrast),
                          ),
                          if (mode != ThemeMode.system ||
                              contrastOverride != null)
                            Button.outline(
                              label: 'Use system appearance',
                              onPressed: () => setState(() {
                                mode = ThemeMode.system;
                                contrastOverride = null;
                              }),
                            ),
                        ],
                      ),
                      switch (page) {
                        Page.dashboard => dashboard(),
                        Page.gallery => gallery(),
                        Page.playground => AsciiMotionScope(
                          enabled: !reduce,
                          intensity: intensity,
                          child: playground(),
                        ),
                      },
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RecordList extends StatefulWidget {
  final List<int> matches;
  const _RecordList(this.matches);
  @override
  State<_RecordList> createState() => _RecordListState();
}

class _RecordListState extends State<_RecordList> {
  static const height = 220.0, itemHeight = 52.0;
  double offset = 0;
  double get last => math.max(0, widget.matches.length * itemHeight - height);

  @override
  void didUpdateWidget(_RecordList previous) {
    if (previous.matches != widget.matches) offset = 0;
  }

  void scrolled(double next) {
    // The buttons change only at the ends. Keep scrolling local to the list.
    if ((offset == 0) != (next == 0) || (offset == last) != (next == last)) {
      setState(() => offset = next);
    } else {
      offset = next;
    }
  }

  @override
  Widget build(BuildContext context) => Collection(
    gap: 8,
    children: [
      if (last > 0)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            Button.outline(
              label: 'First record',
              onPressed: offset == 0 ? null : () => setState(() => offset = 0),
            ),
            Button.outline(
              label: 'Last record',
              onPressed: offset == last
                  ? null
                  : () => setState(() => offset = last),
            ),
          ],
        ),
      ArcaneVirtualScroll<int>(
        key: const Key('record-results'),
        items: widget.matches,
        height: height,
        itemHeight: itemHeight,
        overscan: 2,
        scrollTop: offset,
        onScroll: scrolled,
        itemBuilder: (_, number, _) => Text('Record $number'),
      ),
    ],
  );
}

class Task extends StatefulWidget {
  final String name;
  final bool done;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  const Task(
    this.name, {
    required this.done,
    required this.onChanged,
    required this.onEdit,
    super.key,
  });
  @override
  State<Task> createState() => _TaskState();
}

class _TaskState extends State<Task> {
  late bool done = widget.done;
  @override
  void didUpdateWidget(Task previous) {
    if (previous.done != widget.done) done = widget.done;
  }

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Checkbox(
          label: widget.name,
          value: done,
          onChanged: (v) {
            setState(() => done = v);
            widget.onChanged(v);
          },
        ),
      ),
      Button.ghost(
        label: 'Edit',
        semanticLabel: 'Edit ${widget.name}',
        onPressed: widget.onEdit,
      ),
    ],
  );
}

double _wave(double t) => .5 + .34 * math.sin(t * 3) + .12 * math.sin(t * 7);

AsciiPicture _sunset() {
  const width = 144, height = 72;
  final pixels = Uint8List(width * height * 4);
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      final dx = x - 72, dy = y - 36;
      final disk = dx * dx + dy * dy < 580;
      final level = y < 42
          ? (disk ? 1.0 : .14 + y / 92)
          : .15 +
                .65 *
                    math.exp(-dx * dx / 520) *
                    (.5 + .5 * math.cos(y * 1.6 + x * .16));
      final i = (y * width + x) * 4;
      pixels[i] = (level * 255).round();
      pixels[i + 1] = (level * 232).round();
      pixels[i + 2] = (level * 210).round();
      pixels[i + 3] = 255;
    }
  }
  return AsciiRaster(width, height, pixels).convert(columns: 48);
}

class _TemplateHelp extends StatefulWidget {
  const _TemplateHelp();
  @override
  State<_TemplateHelp> createState() => _TemplateHelpState();
}

class _TemplateHelpState extends State<_TemplateHelp> {
  bool open = false;

  @override
  Widget build(BuildContext context) => ArcaneHoverCard.controlled(
    trigger: const Button.outline(label: 'Template help'),
    content: const Text(
      'Start with the agenda. Use the next slide to check the handover.',
    ),
    position: FloatingPosition.bottom,
    triggerType: FloatingTrigger.click,
    isOpen: open,
    onToggle: () => setState(() => open = !open),
    onOpenChange: (next) => setState(() => open = next),
  );
}

class _SampleCode extends StatefulWidget {
  const _SampleCode();
  @override
  State<_SampleCode> createState() => _SampleCodeState();
}

class _SampleCodeState extends State<_SampleCode> {
  List<String> digits = const [];
  @override
  Widget build(BuildContext context) {
    final filled = digits.where((digit) => digit.isNotEmpty).length;
    return Collection(
      gap: 8,
      children: [
        const Text('Try 0123 or paste 01-23 into any box.', muted: true),
        ArcaneOtpInput.indexed(
          label: 'Sample code',
          length: 4,
          digits: digits,
          separator: '–',
          separatorPosition: 2,
          onDigitsChanged: (values) => setState(() => digits = values),
        ),
        Text('$filled of 4 digits entered'),
        Button.outline(
          label: 'Clear digits',
          onPressed: filled == 0
              ? null
              : () => setState(() => digits = const []),
        ),
      ],
    );
  }
}
