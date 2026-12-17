import 'package:arcane_ui/arcane_ui.dart';

/// Use an offline image and force a narrow viewport on both hosts.
Widget photoShelf(String src, List<String> events) => Align(
  alignment: Alignment.topLeft,
  child: SizedBox(
    width: 320,
    child: ArcaneCarouselSection(
      padding: const EdgeInsets.all(8),
      title: 'Album',
      carousel: CardCarousel(
        children: [
          for (final name in ['Lake', 'Harbor', 'Cliffs'])
            OnHover(
              action: (inside) => events.add('$name $inside'),
              child: ArcaneImageCard(
                imageUrl: src,
                height: 82,
                alt: '$name at sunset',
                title: name,
                onTap: () => events.add('Open $name'),
              ),
            ),
        ],
      ),
    ),
  ),
);

/// A failed lookup should replace only the record and allow recovery in place.
class MissingRecordProbe extends StatefulWidget {
  final List<String> events;
  const MissingRecordProbe(this.events, {super.key});
  @override
  State<MissingRecordProbe> createState() => _MissingRecordState();
}

class _MissingRecordState extends State<MissingRecordProbe> {
  bool missing = true;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Collection(
      children: [
        const TextSpan('Saved records'),
        ErrorBoundary(
          fallback: (error, stack) => ArcaneNotFoundPage(
            standalone: false,
            title: 'Lost record',
            description: error.toString(),
            actions: const [
              ArcaneNotFoundAction(label: 'Show saved', href: '#/saved'),
            ],
            onNavigate: (uri) {
              widget.events.add(uri.toString());
              setState(() => missing = false);
            },
          ),
          child: Builder(
            builder: (_) {
              if (missing) throw StateError('Unknown record');
              return const ArcaneTableMd(
                '| Name | Count |\n| --- | ---: |\n| Photos | 12 |',
              );
            },
          ),
        ),
        Row(
          children: [
            const SizedBox(
              width: 80,
              child: AspectRatio(aspectRatio: 2, child: Text('Wide')),
            ),
            const SizedBox(
              width: 60,
              child: ArcaneAspectRatio.square(child: Text('Square')),
            ),
            const Spacer(),
            DeleteIconButton(onPressed: () => widget.events.add('delete')),
          ],
        ),
        FabSocket(
          child: Fab(
            label: 'Add record',
            icon: ArcaneIcon.plus(),
            onPressed: () => widget.events.add('add'),
          ),
        ),
      ],
    ),
  );
}

Widget approvalFlags(List<bool> requests) => ArcaneFormProvider(
  initialValues: const {'approved': false},
  builder: (form) {
    final approved = form.values['approved'] == true;
    return Collection(
      children: [
        Checkbox(
          id: 'flag',
          label: 'Mark ready',
          value: approved,
          onChanged: requests.add,
        ),
        ToggleSwitch(
          id: 'edit',
          label: 'Edit',
          value: !approved,
          onChanged: requests.add,
        ),
        Button(
          label: 'Apply changes',
          onPressed: () => form.setValue('approved', !approved),
        ),
      ],
    );
  },
);

Widget approvalOptions(List<String> events) => ArcaneFormProvider(
  initialValues: const {'mode': 'Private'},
  builder: (form) {
    final mode = form.values['mode'] as String;
    return Collection(
      children: [
        ArcaneRadio(
          label: 'Publish',
          selected: false,
          onSelected: () => events.add('publish'),
        ),
        RadioCards<String>(
          values: const ['Private', 'Team'],
          value: mode,
          label: 'Visibility',
          labelBuilder: (value) => value,
          onChanged: events.add,
        ),
        ButtonPanel(
          children: [
            Button(
              label: 'Approve',
              onPressed: () => form.setValue('mode', 'Team'),
            ),
            Button(
              label: 'Clear choice',
              onPressed: () => form.setValue('mode', ''),
            ),
          ],
        ),
        RatingStars(
          rating: 2,
          interactive: true,
          onRatingChanged: (rating) => events.add('rated $rating'),
        ),
      ],
    );
  },
);
