import '../support/section_harness.dart';

void main() {
  const rows = <String>[
    'PLC-01',
    'PLC-02',
    'PLC-03',
    'PLC-04',
    'PLC-05',
    'PLC-06',
    'PLC-07',
    'PLC-08',
    'PLC-10',
    'PLC-F01',
    'PLC-F02',
  ];
  testSection('PLC', material: rows, cupertino: rows);
}
