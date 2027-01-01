import 'package:flutter_test/flutter_test.dart';
import 'package:tasas_eltoque/core/format.dart';
import 'package:tasas_eltoque/core/models/market.dart';

import 'helpers.dart';

void main() {
  test('formatea valores en CUP', () {
    expect(fmtValor(970), '970');
    expect(fmtValor(1002.5), '1,002.50');
    expect(fmtValor(0.177), '0.177');
    expect(fmtVariacion(-7.5), '-7.50');
    expect(fmtMonto(1234567), '1,234,567');
    expect(fmtMonto(0.00103), '0.001030');
  });

  test('dice hace cuánto se actualizó', () {
    final ahora = DateTime(2026, 12, 31, 12);
    expect(hace(ahora.subtract(const Duration(minutes: 5)), ahora: ahora),
        'hace 5 min');
    expect(hace(ahora.subtract(const Duration(days: 2)), ahora: ahora),
        'el 29 dic');
  });

  test('lee las tasas de la v2', () {
    final mercado = Mercado.parse(fixture('tasas'));
    expect(mercado.tasa('USD')!.valor, 970);
    expect(mercado.tasa('EUR')!.variacion, -7.5);
    expect(mercado.tasa('MLC'), isNull);
    expect(mercado.actualizado.isUtc, isTrue);
  });

  test('lee el histórico y recorta por rango', () {
    final historico = Historico.parse(fixture('historico'));
    final semana = historico.serie('USD', dias: 7);
    expect(semana.length, lessThanOrEqualTo(7));
    expect(semana.last.fecha.isAfter(semana.first.fecha), isTrue);
  });

  test('lee BCC, bancos y CADECA', () {
    final formales = Formales.parse(fixture('formales'));
    expect(formales.bcc['USD'], greaterThan(0));
    expect(
      formales.instituciones.map((i) => i.etiqueta),
      containsAll([
        'BPA',
        'BANMET efectivo',
        'BANMET transferencia',
        'CADECA',
        'CADECA hoteles',
      ]),
    );
  });
}
