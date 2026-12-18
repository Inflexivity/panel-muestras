import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:panel_muestras/datos/fuente_muestras.dart';
import 'package:panel_muestras/modelos.dart';

http.Response json(Object cuerpo, [int codigo = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(cuerpo)), codigo, headers: {'content-type': 'application/json'});

void main() {
  test('arma la consulta con filtros y manda la llave', () async {
    late http.Request pedida;
    final api = ApiMuestras(
      'http://localhost:8080',
      llave: 'secreto',
      cliente: MockClient((peticion) async {
        pedida = peticion;
        return json([
          {'folio': 'M-2026-00001', 'tipoMuestra': 'Suelo', 'fecha': '2026-12-18T09:30:00', 'estado': 'CONCLUIDA'},
        ]);
      }),
    );

    final lista = await api.listar(buscar: ' suelo ', estado: EstadoMuestra.concluida);

    expect(pedida.url.path, '/muestras');
    expect(pedida.url.queryParameters, {'limite': '200', 'buscar': 'suelo', 'estado': 'CONCLUIDA'});
    expect(pedida.headers['Authorization'], 'Bearer secreto');
    expect(lista.single.tipoMuestra, 'Suelo');
  });

  test('muestra el mensaje de error que manda la API', () async {
    final api = ApiMuestras('http://localhost:8080/', cliente: MockClient((_) async => json({'error': 'No existe la muestra X'}, 404)));
    expect(
      () => api.cambiarEstado('X', EstadoMuestra.concluida),
      throwsA(isA<ErrorApi>().having((e) => e.mensaje, 'mensaje', 'No existe la muestra X')),
    );
  });

  test('si no hay servidor lo dice claro', () async {
    final api = ApiMuestras('http://localhost:9', cliente: MockClient((_) async => throw http.ClientException('sin red')));
    expect(api.estadisticas(), throwsA(isA<ErrorApi>()));
  });

  test('lee las estadísticas', () async {
    final api = ApiMuestras('http://localhost:8080', cliente: MockClient((_) async => json({
          'total': 3,
          'porEstado': {'REGISTRADA': 1, 'EN_ANALISIS': 1, 'CONCLUIDA': 1},
          'ultimosDias': [
            {'dia': '2026-12-18', 'total': 3},
          ],
        })));
    final e = await api.estadisticas();
    expect(e.porEstado[EstadoMuestra.enAnalisis], 1);
    expect(e.ultimosDias.single.total, 3);
  });
}
