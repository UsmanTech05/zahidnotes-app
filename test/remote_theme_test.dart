import 'package:flutter_test/flutter_test.dart';
import 'package:zahidnotes_app/services/remote_theme.dart';

void main() {
  test('parseCssVariables homepage vars', () {
    final vars = RemoteTheme.parseCssVariables(
      '.zn-home{--navy:#0d2f66;--blue:#2563eb;--bg:#f6f8fc}',
    );
    expect(vars['navy'], '#0d2f66');
    expect(vars['bg'], '#f6f8fc');
  });

  test('parseChipColors order', () {
    final chips = RemoteTheme.parseChipColors(
      '.quick-chip:nth-child(1){--chip:#2563eb}'
      '.quick-chip:nth-child(6){--chip:#db2777}',
    );
    expect(chips['chip.notes'], '#2563eb');
    expect(chips['chip.mcqs'], '#db2777');
  });

  test('flattenConfig nested groups', () {
    final flat = RemoteTheme.flattenConfig({
      'colors': {'navy': '#123456'},
      'text': {'footer': 'X'},
      'chips': {'notes': '#111111'},
      'cards': {
        'notes': ['#000000', '#111111', '#e5b45a', '#e5b45a', '#000000'],
      },
    });
    expect(flat['navy'], '#123456');
    expect(flat['footer'], 'X');
    expect(flat['chip.notes'], '#111111');
    expect(flat['card.notes'], contains('#e5b45a'));
  });
}
