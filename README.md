# Panel de muestras

Panel en **Flutter** para consultar las muestras del laboratorio desde el navegador, el escritorio o el teléfono. Lee la [API de muestras](https://github.com/Inflexivity/api-muestras) o, sin servidor, datos de demo.

**Demo en vivo:** https://inflexivity.github.io/panel-muestras/

## Qué demuestra

- **Riverpod** (`Provider`, `StateProvider`, `FutureProvider.autoDispose`) para el estado y la inyección de la fuente de datos.
- **Diseño adaptable:** resumen y lista lado a lado en pantallas anchas; pestañas en el teléfono.
- **fl_chart** para la gráfica de muestras por día.
- **Búsqueda con espera** de 300 ms, filtros por estado y detalle con cambio de estado.
- **Cliente HTTP** con manejo de errores de la API (mensaje del servidor, 401, sin conexión).
- **Pruebas:** modelos, cliente HTTP con `MockClient` y pruebas de widgets de la pantalla completa.
- **CI y despliegue:** GitHub Actions corre `analyze` y `test`, y publica la versión web en GitHub Pages.

## Arquitectura

```
lib/
  modelos.dart                 Muestra, EstadoMuestra, Estadisticas (mismo JSON que la API)
  datos/fuente_muestras.dart   FuenteMuestras: ApiMuestras (http) y DemoMuestras
  estado/proveedores.dart      Proveedores de Riverpod
  ui/panel.dart                Pantalla, gráfica, lista y detalle
```

## Cómo correrlo

```bash
flutter create . --platforms=web,windows,android   # solo la primera vez: genera las carpetas de plataforma
flutter pub get
flutter run -d chrome                               # modo demo
```

Con la API (levántala con `./gradlew run` en [api-muestras](https://github.com/Inflexivity/api-muestras)):

```bash
flutter run -d chrome --dart-define=API_URL=http://localhost:8080
# con llave: --dart-define=API_LLAVE=tu-llave
```

Pruebas: `flutter test`

## Licencia

[MIT](LICENSE)
