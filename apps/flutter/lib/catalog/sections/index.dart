import '../sections.dart';
import 'ani.dart';
import 'btn.dart';
import 'ges.dart';
import 'gfx.dart';
import 'inp.dart';
import 'lay.dart';
import 'nav.dart';
import 'ovl.dart';
import 'plc.dart';
import 'prg.dart';
import 'scr.dart';
import 'sdk.dart';
import 'sel.dart';
import 'srf.dart';
import 'thm.dart';
import 'txt.dart';

/// The built sections, by code, in the catalog's order. A section with no rows yet is left
/// out, and its screen says it is not built.
final Map<String, SectionContent> builtSections = <String, SectionContent>{
  for (final entry in <String, SectionContent>{
    'TXT': txtSection,
    'INP': inpSection,
    'BTN': btnSection,
    'SEL': selSection,
    'SRF': srfSection,
    'LAY': laySection,
    'SCR': scrSection,
    'NAV': navSection,
    'OVL': ovlSection,
    'PRG': prgSection,
    'GFX': gfxSection,
    'ANI': aniSection,
    'GES': gesSection,
    'PLC': plcSection,
    'THM': thmSection,
    'SDK': sdkSection,
  }.entries)
    if (entry.value.rows.isNotEmpty) entry.key: entry.value,
};

/// The screen a row opens, by its ID, across all built sections.
CatalogDemo? demoWithId(String id) {
  for (final section in builtSections.values) {
    final demo = section.demos[id];
    if (demo != null) {
      return demo;
    }
  }
  return null;
}
