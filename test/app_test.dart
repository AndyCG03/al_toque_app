import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tasas_eltoque/app.dart';

import 'helpers.dart';

/// Deja que Hive y la API falsa terminen fuera del reloj simulado.
Future<void> asentar(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  setUpAll(cargarFuentes);

  for (final tamano in const [Size(320, 568), Size(411, 891)]) {
    testWidgets('introducción y pantallas sin desbordes en $tamano',
        (tester) async {
      tester.view.physicalSize = tamano;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final storage = (await tester.runAsync(almacenDePrueba))!;
      await tester.pumpWidget(TasasApp(storage: storage, api: ApiFalsa()));
      await asentar(tester);

      expect(find.text('Las tasas de Cuba, al toque'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('Siguiente'));
        await asentar(tester);
      }
      await tester.tap(find.text('Empezar'));
      await asentar(tester);

      expect(find.text('970'), findsWidgets);
      await tester.tap(find.text('Oficial y bancos'));
      await asentar(tester);
      expect(find.text('Banco Central de Cuba'), findsOneWidget);
      await tester.tap(find.text('Informal'));
      await asentar(tester);

      await tester.tap(find.text('Calculadora'));
      await asentar(tester);
      // 100 USD a 970 CUP.
      expect(find.text('97,000'), findsWidgets);

      await tester.tap(find.text('Gráfica'));
      await asentar(tester);
      expect(find.text('Mínimo'), findsOneWidget);

      await tester.tap(find.text('Opciones'));
      await asentar(tester);
      expect(find.text('MIS MONEDAS'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('el detalle muestra la moneda y sus referencias', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final storage = (await tester.runAsync(almacenDePrueba))!;
    await tester.runAsync(() => storage.guardar('intro_vista', true));
    await tester.pumpWidget(TasasApp(storage: storage, api: ApiFalsa()));
    await asentar(tester);

    await tester.tap(find.text('Euro').first);
    await asentar(tester);
    expect(find.text('Euro'), findsWidgets);
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await asentar(tester);
    expect(find.text('BCC oficial'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sin red muestra el error y permite reintentar', (tester) async {
    final storage = (await tester.runAsync(almacenDePrueba))!;
    await tester.runAsync(() => storage.guardar('intro_vista', true));
    await tester.pumpWidget(TasasApp(
      storage: storage,
      api: ApiFalsa(error: 'Sin conexión. Revisa tu internet.'),
    ));
    await asentar(tester);

    expect(find.text('Sin conexión. Revisa tu internet.'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
  });
}
