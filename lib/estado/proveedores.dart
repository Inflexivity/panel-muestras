import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../datos/fuente_muestras.dart';
import '../modelos.dart';

/// Se definen al compilar: flutter run --dart-define=API_URL=http://localhost:8080
const _urlApi = String.fromEnvironment('API_URL');
const _llaveApi = String.fromEnvironment('API_LLAVE');

/// Sin API_URL el panel arranca en modo demo. En las pruebas se reemplaza con overrideWithValue.
final fuenteProvider = Provider<FuenteMuestras>(
  (ref) => _urlApi.isEmpty ? DemoMuestras() : ApiMuestras(_urlApi, llave: _llaveApi),
);

final busquedaProvider = StateProvider<String>((ref) => '');

final filtroEstadoProvider = StateProvider<EstadoMuestra?>((ref) => null);

final muestrasProvider = FutureProvider.autoDispose<List<Muestra>>((ref) {
  final fuente = ref.watch(fuenteProvider);
  return fuente.listar(
    buscar: ref.watch(busquedaProvider),
    estado: ref.watch(filtroEstadoProvider),
  );
});

final estadisticasProvider = FutureProvider.autoDispose<Estadisticas>(
  (ref) => ref.watch(fuenteProvider).estadisticas(),
);
