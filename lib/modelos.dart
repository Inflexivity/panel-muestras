/// Modelos del panel. Siguen el mismo contrato JSON que la API de muestras (Ktor).
library;

enum EstadoMuestra {
  registrada('REGISTRADA', 'Registrada'),
  enAnalisis('EN_ANALISIS', 'En análisis'),
  concluida('CONCLUIDA', 'Concluida');

  const EstadoMuestra(this.clave, this.titulo);

  /// Como lo escribe la API.
  final String clave;

  /// Como se muestra en pantalla.
  final String titulo;

  static EstadoMuestra desdeClave(String clave) =>
      values.firstWhere((e) => e.clave == clave, orElse: () => registrada);
}

class Muestra {
  const Muestra({
    required this.folio,
    required this.tipoMuestra,
    this.origen = '',
    this.analista = '',
    required this.fecha,
    this.copias = 1,
    this.estado = EstadoMuestra.registrada,
  });

  final String folio;
  final String tipoMuestra;
  final String origen;
  final String analista;
  final DateTime fecha;
  final int copias;
  final EstadoMuestra estado;

  factory Muestra.fromJson(Map<String, dynamic> json) => Muestra(
        folio: json['folio'] as String,
        tipoMuestra: json['tipoMuestra'] as String,
        origen: (json['origen'] as String?) ?? '',
        analista: (json['analista'] as String?) ?? '',
        fecha: DateTime.parse(json['fecha'] as String),
        copias: (json['copias'] as int?) ?? 1,
        estado: EstadoMuestra.desdeClave((json['estado'] as String?) ?? 'REGISTRADA'),
      );

  Muestra conEstado(EstadoMuestra nuevo) => Muestra(
        folio: folio,
        tipoMuestra: tipoMuestra,
        origen: origen,
        analista: analista,
        fecha: fecha,
        copias: copias,
        estado: nuevo,
      );

  /// Para la búsqueda: folio, tipo u origen, sin importar mayúsculas.
  bool coincideCon(String texto) {
    final t = texto.trim().toLowerCase();
    if (t.isEmpty) return true;
    return folio.toLowerCase().contains(t) ||
        tipoMuestra.toLowerCase().contains(t) ||
        origen.toLowerCase().contains(t);
  }
}

class MuestrasPorDia {
  const MuestrasPorDia(this.dia, this.total);

  final DateTime dia;
  final int total;
}

class Estadisticas {
  const Estadisticas({required this.total, required this.porEstado, required this.ultimosDias});

  final int total;
  final Map<EstadoMuestra, int> porEstado;
  final List<MuestrasPorDia> ultimosDias;

  factory Estadisticas.fromJson(Map<String, dynamic> json) {
    final porEstado = (json['porEstado'] as Map<String, dynamic>).map(
      (clave, valor) => MapEntry(EstadoMuestra.desdeClave(clave), valor as int),
    );
    final dias = (json['ultimosDias'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map((d) => MuestrasPorDia(DateTime.parse(d['dia'] as String), d['total'] as int))
        .toList();
    return Estadisticas(total: json['total'] as int, porEstado: porEstado, ultimosDias: dias);
  }

  /// Lo mismo que calcula la API, para el modo demo.
  static Estadisticas calcular(List<Muestra> muestras, {required DateTime hoy, int dias = 14}) {
    final inicio = DateTime(hoy.year, hoy.month, hoy.day).subtract(Duration(days: dias - 1));
    final ultimosDias = List.generate(dias, (i) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      final total = muestras.where((m) => mismoDia(m.fecha, dia)).length;
      return MuestrasPorDia(dia, total);
    });
    return Estadisticas(
      total: muestras.length,
      porEstado: {
        for (final e in EstadoMuestra.values) e: muestras.where((m) => m.estado == e).length,
      },
      ultimosDias: ultimosDias,
    );
  }
}

bool mismoDia(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

String _dos(int n) => n.toString().padLeft(2, '0');

/// 18/12/2026 09:30
String formatoFecha(DateTime f) => '${_dos(f.day)}/${_dos(f.month)}/${f.year} ${_dos(f.hour)}:${_dos(f.minute)}';

/// 18/12
String formatoDia(DateTime f) => '${_dos(f.day)}/${_dos(f.month)}';
