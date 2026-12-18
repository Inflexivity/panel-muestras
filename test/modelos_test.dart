import 'package:flutter_test/flutter_test.dart';
import 'package:panel_muestras/datos/fuente_muestras.dart';
import 'package:panel_muestras/modelos.dart';

void main() {
  test('lee una muestra del JSON de la API', () {
    final m = Muestra.fromJson({
      'folio': 'M-2026-00042',
      'tipoMuestra': 'Agua residual',
      'origen': 'Planta norte',
      'fecha': '2026-12-18T09:30:00',
      'estado': 'EN_ANALISIS',
    });
    expect(m.folio, 'M-2026-00042');
    expect(m.analista, '');
    expect(m.copias, 1);
    expect(m.estado, EstadoMuestra.enAnalisis);
    expect(formatoFecha(m.fecha), '18/12/2026 09:30');
  });

  test('calcula las estadísticas por día y por estado', () {
    final hoy = DateTime(2026, 12, 18, 12);
    final muestras = [
      Muestra(folio: 'A', tipoMuestra: 'Agua', fecha: hoy),
      Muestra(folio: 'B', tipoMuestra: 'Agua', fecha: hoy.subtract(const Duration(hours: 2)), estado: EstadoMuestra.concluida),
      Muestra(folio: 'C', tipoMuestra: 'Suelo', fecha: hoy.subtract(const Duration(days: 2))),
    ];
    final e = Estadisticas.calcular(muestras, hoy: hoy, dias: 3);

    expect(e.total, 3);
    expect(e.porEstado[EstadoMuestra.registrada], 2);
    expect(e.ultimosDias.map((d) => d.total).toList(), [1, 0, 2]);
    expect(formatoDia(e.ultimosDias.first.dia), '16/12');
  });

  test('la búsqueda ignora mayúsculas y revisa folio, tipo y origen', () {
    final m = Muestra(folio: 'M-2026-00001', tipoMuestra: 'Agua residual', origen: 'Pozo 3', fecha: DateTime(2026));
    expect(m.coincideCon('pozo'), isTrue);
    expect(m.coincideCon('m-2026'), isTrue);
    expect(m.coincideCon('suelo'), isFalse);
  });

  test('los datos de demo filtran y cambian de estado', () async {
    final demo = DemoMuestras(ahora: DateTime(2026, 12, 18), retraso: Duration.zero);
    final registradas = await demo.listar(estado: EstadoMuestra.registrada);
    expect(registradas, isNotEmpty);
    expect(registradas.every((m) => m.estado == EstadoMuestra.registrada), isTrue);

    final cambiada = await demo.cambiarEstado(registradas.first.folio, EstadoMuestra.concluida);
    expect(cambiada.estado, EstadoMuestra.concluida);
    expect((await demo.estadisticas()).total, 36);
  });
}
