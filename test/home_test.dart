// Home.
import 'package:app/widgets/app_icons.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every category name has its icon', () {
    const icons = {
      'Desenvolupament Backend': AppIcons.code,
      'Desenvolupament Frontend': AppIcons.code,
      'Ciència de Dades i IA': AppIcons.bars,
      'DevOps i Sistemes': AppIcons.code,
      'Ciberseguretat': AppIcons.shield,
      'Recursos Humans': AppIcons.people,
      'Màrqueting Digital': AppIcons.camp,
      'Vendes i Comercial': AppIcons.camp,
      'Atenció al Client': AppIcons.people,
      'Finances i Comptabilitat': AppIcons.bank,
      'Gestió de Projectes': AppIcons.people,
      'Disseny UX/UI': AppIcons.design,
      'Logística i Operacions': AppIcons.swap,
      'Legal i Compliance': AppIcons.bal,
      'Entrevista General': AppIcons.work,
      // The demo's
      'Enginyeria de Software': AppIcons.code,
      'General': AppIcons.work,
      'Màrqueting': AppIcons.camp,
      'Finances': AppIcons.bank,
      'Recursos humans i administració de personal': AppIcons.people,
    };
    for (final MapEntry(key: name, value: icon) in icons.entries) {
      expect(AppIcons.forCategory(name), icon, reason: name);
    }
  });

  test('plain text has no accents, typed as one character or as two', () {
    expect(plainText('ÀÈÉÍÏÒÓÚÜÇ'), 'aeeiioouuc');
    expect(plainText('DISSE\u0300NY'), 'disseny');
  });
}
