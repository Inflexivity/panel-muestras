import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:panel_muestras/datos/fuente_muestras.dart';
import 'package:panel_muestras/estado/proveedores.dart';
import 'package:panel_muestras/main.dart';

void main() {
  Future<void> abrirPanel(WidgetTester tester) async {
    // Pantalla de escritorio: resumen y lista lado a lado.
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fuenteProvider.overrideWithValue(DemoMuestras(ahora: DateTime(2026, 12, 18, 12), retraso: Duration.zero)),
        ],
        child: const AppPanel(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('muestra el resumen y la lista', (tester) async {
    await abrirPanel(tester);
    expect(find.text('36 muestras'), findsOneWidget);
    expect(find.textContaining('M-2026-'), findsWidgets);
  });

  testWidgets('la búsqueda filtra la lista', (tester) async {
    await abrirPanel(tester);
    await tester.enterText(find.byType(TextField), 'Pozo 3');
    await tester.pump(const Duration(milliseconds: 400)); // espera del campo de búsqueda
    await tester.pumpAndSettle();

    final filas = find.byType(ListTile);
    expect(filas, findsWidgets);
    expect(find.descendant(of: filas, matching: find.textContaining('Planta norte')), findsNothing);
  });

  testWidgets('el detalle permite cambiar el estado', (tester) async {
    await abrirPanel(tester);
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('Cerrar'), findsOneWidget);
    await tester.tap(find.textContaining('Marcar concluida'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Concluida'), findsWidgets);
  });
}
