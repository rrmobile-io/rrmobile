import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as m;

import '../../../theme/palette.dart';
import '../../row.dart';

// SEL-07 to SEL-10: Material's chips. Cupertino has none, so these rows are in the Material
// catalog only.

/// A round avatar with one letter, for the chips that show one.
m.CircleAvatar _avatar(String letter) => m.CircleAvatar(child: Text(letter));

/// SEL-07: action chips, plain and elevated, with an avatar and without, and disabled.
class Sel07 extends StatefulWidget {
  const Sel07({super.key});

  @override
  State<Sel07> createState() => _Sel07State();
}

class _Sel07State extends State<Sel07> {
  int _taps = 0;
  String _last = 'none yet';

  void _tap(String name) => setState(() {
    _taps++;
    _last = name;
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        SampleRow(
          spacing: 8,
          children: <Widget>[
            m.ActionChip(
              key: const Key('SEL-07-plain'),
              label: const Text('Add to bag'),
              onPressed: () => _tap('Add to bag'),
            ),
            m.ActionChip(
              key: const Key('SEL-07-avatar'),
              avatar: const m.Icon(m.Icons.event),
              label: const Text('Remind me'),
              onPressed: () => _tap('Remind me'),
            ),
            m.ActionChip.elevated(
              key: const Key('SEL-07-elevated'),
              avatar: _avatar('S'),
              label: const Text('Share'),
              onPressed: () => _tap('Share'),
            ),
            const m.ActionChip(
              key: Key('SEL-07-disabled'),
              label: Text('Disabled'),
            ),
            const m.ActionChip.elevated(
              key: Key('SEL-07-elevated-disabled'),
              avatar: m.Icon(m.Icons.block),
              label: Text('Disabled, elevated'),
            ),
          ],
        ),
        Readout(
          key: const Key('SEL-07-readout'),
          'Taps: $_taps · last: $_last',
        ),
      ],
    );
  }
}

/// SEL-08: filter chips, plain and elevated, selected and not, in a `Wrap`.
class Sel08 extends StatefulWidget {
  const Sel08({super.key});

  @override
  State<Sel08> createState() => _Sel08State();
}

class _Sel08State extends State<Sel08> {
  static const List<String> _kinds = <String>[
    'Shirts',
    'Scarves',
    'Totes',
    'Belts',
    'Socks',
  ];
  final Set<String> _plain = <String>{'Shirts', 'Totes'};
  final Set<String> _elevated = <String>{'Scarves'};

  @override
  Widget build(BuildContext context) {
    Widget chips(String part, Set<String> chosen, {required bool elevated}) {
      return Wrap(
        key: Key('SEL-08-$part'),
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final kind in _kinds)
            elevated
                ? m.FilterChip.elevated(
                    key: Key('SEL-08-$part-${kind.toLowerCase()}'),
                    label: Text(kind),
                    selected: chosen.contains(kind),
                    onSelected: (on) => setState(
                      () => on ? chosen.add(kind) : chosen.remove(kind),
                    ),
                  )
                : m.FilterChip(
                    key: Key('SEL-08-$part-${kind.toLowerCase()}'),
                    label: Text(kind),
                    selected: chosen.contains(kind),
                    onSelected: (on) => setState(
                      () => on ? chosen.add(kind) : chosen.remove(kind),
                    ),
                  ),
          const m.FilterChip(
            label: Text('Disabled'),
            selected: false,
            onSelected: null,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('FilterChip'),
        chips('plain', _plain, elevated: false),
        const SizedBox(height: 12),
        const Caption('FilterChip.elevated'),
        chips('elevated', _elevated, elevated: true),
        Readout(
          key: const Key('SEL-08-readout'),
          'Selected: ${_plain.join(', ')} · elevated: ${_elevated.join(', ')}',
        ),
      ],
    );
  }
}

/// SEL-09: input chips with an avatar and a delete icon, a plain chip with `onDeleted`, and a
/// field that turns words into chips.
class Sel09 extends StatefulWidget {
  const Sel09({super.key});

  @override
  State<Sel09> createState() => _Sel09State();
}

class _Sel09State extends State<Sel09> {
  final List<String> _people = <String>['Ada', 'Bo', 'Cy'];
  final List<String> _tags = <String>['linen', 'summer'];
  final TextEditingController _field = TextEditingController();
  bool _plainShown = true;
  final Set<String> _selected = <String>{};

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _addWords(String text) {
    final words = text.split(RegExp(r'[\s,]+')).where((w) => w.isNotEmpty);
    setState(() {
      for (final word in words) {
        if (!_tags.contains(word)) {
          _tags.add(word);
        }
      }
      _field.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('InputChip with an avatar and a delete icon'),
        SampleRow(
          spacing: 8,
          children: <Widget>[
            for (final person in _people)
              m.InputChip(
                key: Key('SEL-09-person-${person.toLowerCase()}'),
                avatar: _avatar(person[0]),
                label: Text(person),
                selected: _selected.contains(person),
                onSelected: (on) => setState(
                  () => on ? _selected.add(person) : _selected.remove(person),
                ),
                onDeleted: () => setState(() => _people.remove(person)),
              ),
            const m.InputChip(
              key: Key('SEL-09-disabled'),
              label: Text('Disabled'),
              isEnabled: false,
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Caption('Chip with onDeleted'),
        if (_plainShown)
          m.Chip(
            key: const Key('SEL-09-chip'),
            label: const Text('Free delivery'),
            onDeleted: () => setState(() => _plainShown = false),
          )
        else
          m.TextButton(
            key: const Key('SEL-09-chip-restore'),
            onPressed: () => setState(() => _plainShown = true),
            child: const Text('Bring the chip back'),
          ),
        const SizedBox(height: 12),
        const Caption('A field that turns words into chips'),
        Wrap(
          key: const Key('SEL-09-tags'),
          spacing: 6,
          runSpacing: 6,
          children: <Widget>[
            for (final tag in _tags)
              m.InputChip(
                key: Key('SEL-09-tag-$tag'),
                label: Text(tag),
                visualDensity: m.VisualDensity.compact,
                onDeleted: () => setState(() => _tags.remove(tag)),
              ),
          ],
        ),
        const SizedBox(height: 8),
        m.TextField(
          key: const Key('SEL-09-field'),
          controller: _field,
          decoration: const m.InputDecoration(
            labelText: 'Tags',
            hintText: 'Type a word, then a space or Enter',
            border: m.OutlineInputBorder(),
          ),
          onChanged: (text) {
            if (text.endsWith(' ') || text.endsWith(',')) {
              _addWords(text);
            }
          },
          onSubmitted: _addWords,
        ),
        Readout(
          key: const Key('SEL-09-readout'),
          'People: ${_people.join(', ')} · tags: ${_tags.join(', ')}',
        ),
        if (_people.isEmpty)
          Text(
            'Every person was removed.',
            style: TextStyle(color: palette.onSurfaceVariant),
          ),
      ],
    );
  }
}

/// SEL-10: choice chips, one choice among four, and a `RawChip` with everything set.
class Sel10 extends StatefulWidget {
  const Sel10({super.key});

  @override
  State<Sel10> createState() => _Sel10State();
}

class _Sel10State extends State<Sel10> {
  static const List<String> _sizes = <String>['S', 'M', 'L', 'XL'];
  String _size = 'M';
  String _elevated = 'L';
  bool _raw = true;
  int _rawDeletes = 0;

  @override
  Widget build(BuildContext context) {
    final palette = Palette.of(context);
    Widget choices(
      String part,
      String value,
      ValueChanged<String> pick,
      bool elevated,
    ) {
      return Wrap(
        key: Key('SEL-10-$part'),
        spacing: 8,
        runSpacing: 8,
        children: <Widget>[
          for (final size in _sizes)
            elevated
                ? m.ChoiceChip.elevated(
                    key: Key('SEL-10-$part-$size'),
                    label: Text(size),
                    selected: value == size,
                    onSelected: (_) => pick(size),
                  )
                : m.ChoiceChip(
                    key: Key('SEL-10-$part-$size'),
                    label: Text(size),
                    selected: value == size,
                    onSelected: (_) => pick(size),
                  ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Caption('ChoiceChip'),
        choices('plain', _size, (s) => setState(() => _size = s), false),
        const SizedBox(height: 12),
        const Caption('ChoiceChip.elevated'),
        choices(
          'elevated',
          _elevated,
          (s) => setState(() => _elevated = s),
          true,
        ),
        const SizedBox(height: 12),
        const Caption('RawChip with everything set'),
        m.RawChip(
          key: const Key('SEL-10-raw'),
          avatar: _avatar('R'),
          label: const Text('Raw chip'),
          tooltip: 'A RawChip',
          selected: _raw,
          onSelected: (on) => setState(() => _raw = on),
          onDeleted: () => setState(() => _rawDeletes++),
          deleteIcon: const m.Icon(m.Icons.cancel),
          deleteButtonTooltipMessage: 'Count a delete',
          showCheckmark: true,
          checkmarkColor: palette.onAccent,
          selectedColor: palette.accent,
          backgroundColor: palette.surfaceContainerHigh,
          labelStyle: TextStyle(
            color: _raw ? palette.onAccent : palette.onSurface,
          ),
          side: BorderSide(color: palette.outline),
          shape: const m.StadiumBorder(),
          elevation: 2,
          pressElevation: 6,
          padding: const EdgeInsets.all(4),
          materialTapTargetSize: m.MaterialTapTargetSize.padded,
        ),
        Readout(
          key: const Key('SEL-10-readout'),
          'Size: $_size · elevated: $_elevated · raw: ${_raw ? 'selected' : 'not selected'}'
          ' · deletes: $_rawDeletes',
        ),
      ],
    );
  }
}
