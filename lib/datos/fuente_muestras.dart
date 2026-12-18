import 'dart:convert';

import 'package:http/http.dart' as http;

import '../modelos.dart';

/// De dónde salen las muestras: la API real o datos de demo. La interfaz no sabe cuál.
abstract class FuenteMuestras {
  String get nombre;

  Future<List<Muestra>> listar({String buscar = '', EstadoMuestra? estado});

  Future<Estadisticas> estadisticas({int dias = 14});

  Future<Muestra> cambiarEstado(String folio, EstadoMuestra estado);
}

class ErrorApi implements Exception {
  const ErrorApi(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

/// Cliente de la API de muestras (Ktor).
class ApiMuestras implements FuenteMuestras {
  ApiMuestras(this.urlBase, {this.llave = '', http.Client? cliente}) : _cliente = cliente ?? http.Client();

  final String urlBase;
  final String llave;
  final http.Client _cliente;

  @override
  String get nombre => 'API';

  Map<String, String> get _encabezados => {
        'Content-Type': 'application/json',
        if (llave.isNotEmpty) 'Authorization': 'Bearer $llave',
      };

  Uri _uri(String ruta, [Map<String, String>? parametros]) {
    final base = urlBase.endsWith('/') ? urlBase : '$urlBase/';
    final uri = Uri.parse('$base$ruta');
    return (parametros == null || parametros.isEmpty) ? uri : uri.replace(queryParameters: parametros);
  }

  dynamic _leer(http.Response respuesta) {
    final cuerpo = utf8.decode(respuesta.bodyBytes);
    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) return jsonDecode(cuerpo);
    String mensaje;
    try {
      mensaje = (jsonDecode(cuerpo) as Map<String, dynamic>)['error'] as String;
    } catch (_) {
      mensaje = 'La API respondió ${respuesta.statusCode}';
    }
    if (respuesta.statusCode == 401) mensaje = 'La API pidió una llave válida (API_LLAVE)';
    throw ErrorApi(mensaje);
  }

  Future<dynamic> _pedir(Future<http.Response> Function() peticion) async {
    try {
      return _leer(await peticion());
    } on ErrorApi {
      rethrow;
    } catch (_) {
      throw ErrorApi('No se pudo conectar con $urlBase');
    }
  }

  @override
  Future<List<Muestra>> listar({String buscar = '', EstadoMuestra? estado}) async {
    final parametros = <String, String>{
      'limite': '200',
      if (buscar.trim().isNotEmpty) 'buscar': buscar.trim(),
      if (estado != null) 'estado': estado.clave,
    };
    final datos = await _pedir(() => _cliente.get(_uri('muestras', parametros), headers: _encabezados)) as List<dynamic>;
    return datos.cast<Map<String, dynamic>>().map(Muestra.fromJson).toList();
  }

  @override
  Future<Estadisticas> estadisticas({int dias = 14}) async {
    final datos = await _pedir(
      () => _cliente.get(_uri('estadisticas', {'dias': '$dias'}), headers: _encabezados),
    ) as Map<String, dynamic>;
    return Estadisticas.fromJson(datos);
  }

  @override
  Future<Muestra> cambiarEstado(String folio, EstadoMuestra estado) async {
    final datos = await _pedir(
      () => _cliente.patch(
        _uri('muestras/${Uri.encodeComponent(folio)}/estado'),
        headers: _encabezados,
        body: jsonEncode({'estado': estado.clave}),
      ),
    ) as Map<String, dynamic>;
    return Muestra.fromJson(datos);
  }
}

/// Datos inventados para mostrar el panel sin servidor.
class DemoMuestras implements FuenteMuestras {
  DemoMuestras({DateTime? ahora, Duration retraso = const Duration(milliseconds: 250)})
      : this._(ahora ?? DateTime.now(), retraso);

  DemoMuestras._(this._ahora, this.retraso) : _muestras = _generar(_ahora);

  final DateTime _ahora;

  /// Simula la espera de la red para que se vean los estados de carga.
  final Duration retraso;
  final List<Muestra> _muestras;

  @override
  String get nombre => 'Demo';

  static List<Muestra> _generar(DateTime ahora) {
    const tipos = ['Agua residual', 'Agua potable', 'Suelo', 'Lodo', 'Aceite usado', 'Polvo de fundición'];
    const origenes = ['Planta norte', 'Planta sur', 'Pozo 3', 'Cliente externo', 'Almacén'];
    const analistas = ['A. Martínez', 'L. Pérez', 'R. Gómez'];
    return List.generate(36, (i) {
      final n = i + 1;
      final fecha = ahora.subtract(Duration(hours: n * 6 + n % 5));
      final estado = n <= 8
          ? EstadoMuestra.registrada
          : (n % 3 == 0 ? EstadoMuestra.enAnalisis : EstadoMuestra.concluida);
      return Muestra(
        folio: 'M-${fecha.year}-${(1000 - n).toString().padLeft(5, '0')}',
        tipoMuestra: tipos[n % tipos.length],
        origen: origenes[n % origenes.length],
        analista: analistas[n % analistas.length],
        fecha: fecha,
        estado: estado,
      );
    });
  }

  Future<void> _esperar() => retraso == Duration.zero ? Future<void>.value() : Future<void>.delayed(retraso);

  @override
  Future<List<Muestra>> listar({String buscar = '', EstadoMuestra? estado}) async {
    await _esperar();
    return _muestras
        .where((m) => m.coincideCon(buscar) && (estado == null || m.estado == estado))
        .toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
  }

  @override
  Future<Estadisticas> estadisticas({int dias = 14}) async {
    await _esperar();
    return Estadisticas.calcular(_muestras, hoy: _ahora, dias: dias);
  }

  @override
  Future<Muestra> cambiarEstado(String folio, EstadoMuestra estado) async {
    await _esperar();
    final i = _muestras.indexWhere((m) => m.folio == folio);
    if (i < 0) throw ErrorApi('No existe la muestra $folio');
    _muestras[i] = _muestras[i].conEstado(estado);
    return _muestras[i];
  }
}
