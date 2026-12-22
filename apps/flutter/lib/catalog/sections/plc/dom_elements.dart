import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../theme/palette.dart';
import '../../row.dart';
import 'dom_stub.dart' if (dart.library.js_interop) 'dom_web.dart';

// PLC-F02: DOM elements that the browser draws inside the Flutter page. Each is a platform
// view on the web, made by HtmlElementView.fromTagName.

String _css(Color color) {
  final argb = color.toARGB32();
  return '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
}

class PlcF02 extends StatelessWidget {
  const PlcF02({super.key});

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return PlatformNote(
        'DOM elements are only in a web page. Open the web build to see them; this is '
        '$platformLabel.',
        key: const Key('PLC-F02-note'),
      );
    }
    final palette = Palette.of(context);
    final ink = _css(palette.onSurface);
    final paper = _css(palette.surfaceContainerLow);
    final line = _css(palette.outline);
    final base =
        'box-sizing:border-box;width:100%;height:100%;font:15px sans-serif;color:$ink;';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Caption('A <div> with text'),
        SizedBox(
          height: 64,
          child: HtmlElementView.fromTagName(
            key: const Key('PLC-F02-div'),
            tagName: 'div',
            onElementCreated: (element) => setUpElement(
              element,
              attributes: <String, String>{
                'style':
                    '${base}padding:12px;background:$paper;border-radius:10px;',
              },
              innerHtml: 'A <b>div</b> the browser draws, with text in it. Order 1042.',
            ),
          ),
        ),
        const Caption('An <input>'),
        SizedBox(
          height: 44,
          child: HtmlElementView.fromTagName(
            key: const Key('PLC-F02-input'),
            tagName: 'input',
            onElementCreated: (element) => setUpElement(
              element,
              attributes: <String, String>{
                'type': 'text',
                'placeholder': 'Typed into a DOM input',
                'value': 'Blue, size M',
                'style':
                    '${base}padding:8px 12px;background:transparent;'
                    'border:1px solid $line;border-radius:10px;',
              },
            ),
          ),
        ),
        const Caption('A <select>'),
        SizedBox(
          height: 44,
          child: HtmlElementView.fromTagName(
            key: const Key('PLC-F02-select'),
            tagName: 'select',
            onElementCreated: (element) => setUpElement(
              element,
              attributes: <String, String>{
                'style':
                    '${base}padding:8px 12px;background:transparent;'
                    'border:1px solid $line;border-radius:10px;',
              },
              innerHtml:
                  '<option>Standard delivery</option>'
                  '<option selected>Next-day delivery</option>'
                  '<option>Pick up in the shop</option>',
            ),
          ),
        ),
      ],
    );
  }
}
