import 'dart:async';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../estado/proveedores.dart';
import '../modelos.dart';

Color colorEstado(EstadoMuestra estado) => switch (estado) {
      EstadoMuestra.registrada => const Color(0xFF6B7280),
      EstadoMuestra.enAnalisis => const Color(0xFFB26A00),
      EstadoMuestra.concluida => const Color(0xFF2E7D32),
    };

class PanelMuestras extends ConsumerWidget {
  const PanelMuestras({super.key});

  static const anchoDosColumnas = 900.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fuente = ref.watch(fuenteProvider);

    void actualizar() {
      ref.invalidate(muestrasProvider);
      ref.invalidate(estadisticasProvider);
    }

    return LayoutBuilder(
      builder: (context, medidas) {
        final ancho = medidas.maxWidth >= anchoDosColumnas;
        final acciones = [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Chip(label: Text(fuente.nombre)),
          ),
          IconButton(onPressed: actualizar, icon: const Icon(Icons.refresh), tooltip: 'Actualizar'),
        ];

        if (ancho) {
          return Scaffold(
            appBar: AppBar(title: const Text('Panel de muestras'), actions: acciones),
            body: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 440, child: SingleChildScrollView(padding: EdgeInsets.all(16), child: Resumen())),
                VerticalDivider(width: 1),
                Expanded(child: ListaMuestras()),
              ],
            ),
          );
        }
        // En pantallas angostas (teléfono) el resumen y la lista van en pestañas.
        return DefaultTabController(
          length: 2,
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Panel de muestras'),
              actions: acciones,
              bottom: const TabBar(tabs: [Tab(text: 'Resumen'), Tab(text: 'Muestras')]),
            ),
            body: const TabBarView(
              children: [
                SingleChildScrollView(padding: EdgeInsets.all(16), child: Resumen()),
                ListaMuestras(),
              ],
            ),
          ),
        );
      },
    );
  }
}

class Resumen extends ConsumerWidget {
  const Resumen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estadisticas = ref.watch(estadisticasProvider);
    return estadisticas.when(
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
      error: (e, _) => MensajeError(e.toString(), () => ref.invalidate(estadisticasProvider)),
      data: (datos) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${datos.total} muestras', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final e in EstadoMuestra.values)
                Expanded(child: TarjetaConteo(titulo: e.titulo, valor: datos.porEstado[e] ?? 0, color: colorEstado(e))),
            ],
          ),
          const SizedBox(height: 24),
          Text('Muestras por día (últimos ${datos.ultimosDias.length})', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(height: 220, child: GraficaPorDia(datos.ultimosDias)),
        ],
      ),
    );
  }
}

class TarjetaConteo extends StatelessWidget {
  const TarjetaConteo({super.key, required this.titulo, required this.valor, required this.color});

  final String titulo;
  final int valor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$valor', style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: color, fontWeight: FontWeight.bold)),
            Text(titulo, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class GraficaPorDia extends StatelessWidget {
  const GraficaPorDia(this.dias, {super.key});

  final List<MuestrasPorDia> dias;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final maximo = dias.fold<int>(0, (m, d) => d.total > m ? d.total : m);
    return BarChart(
      BarChartData(
        maxY: (maximo + 1).toDouble(),
        gridData: FlGridData(show: true, drawVerticalLine: false),
        borderData: FlBorderData(show: false),
        barGroups: [
          for (var i = 0; i < dias.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [BarChartRodData(toY: dias[i].total.toDouble(), color: color, width: 12)],
            ),
        ],
        titlesData: FlTitlesData(
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: 1)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (valor, meta) {
                final i = valor.toInt();
                // Una etiqueta cada tres días para que no se encimen.
                if (i < 0 || i >= dias.length || i % 3 != 0) return const SizedBox.shrink();
                return SideTitleWidget(axisSide: meta.axisSide, child: Text(formatoDia(dias[i].dia), style: const TextStyle(fontSize: 11)));
              },
            ),
          ),
        ),
      ),
    );
  }
}

class ListaMuestras extends ConsumerWidget {
  const ListaMuestras({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muestras = ref.watch(muestrasProvider);
    final filtro = ref.watch(filtroEstadoProvider);
    return Column(
      children: [
        const Padding(padding: EdgeInsets.fromLTRB(16, 16, 16, 8), child: CampoBusqueda()),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todas'),
                selected: filtro == null,
                onSelected: (_) => ref.read(filtroEstadoProvider.notifier).state = null,
              ),
              for (final e in EstadoMuestra.values)
                ChoiceChip(
                  label: Text(e.titulo),
                  selected: filtro == e,
                  onSelected: (_) => ref.read(filtroEstadoProvider.notifier).state = e,
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: muestras.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => MensajeError(e.toString(), () => ref.invalidate(muestrasProvider)),
            data: (lista) => lista.isEmpty
                ? const Center(child: Text('Sin resultados'))
                : ListView.separated(
                    itemCount: lista.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) => FilaMuestra(lista[i]),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Espera 300 ms después de la última tecla para no consultar con cada letra.
class CampoBusqueda extends ConsumerStatefulWidget {
  const CampoBusqueda({super.key});

  @override
  ConsumerState<CampoBusqueda> createState() => _CampoBusquedaState();
}

class _CampoBusquedaState extends ConsumerState<CampoBusqueda> {
  Timer? _espera;

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      decoration: const InputDecoration(
        prefixIcon: Icon(Icons.search),
        hintText: 'Buscar por folio, tipo u origen',
        border: OutlineInputBorder(),
      ),
      onChanged: (texto) {
        _espera?.cancel();
        _espera = Timer(const Duration(milliseconds: 300), () {
          ref.read(busquedaProvider.notifier).state = texto;
        });
      },
    );
  }
}

class FilaMuestra extends StatelessWidget {
  const FilaMuestra(this.muestra, {super.key});

  final Muestra muestra;

  @override
  Widget build(BuildContext context) {
    final detalle = [muestra.tipoMuestra, muestra.origen, formatoFecha(muestra.fecha)].where((t) => t.isNotEmpty).join(' · ');
    return ListTile(
      title: Text(muestra.folio, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(detalle),
      trailing: ChipEstado(muestra.estado),
      onTap: () => showDialog<void>(context: context, builder: (_) => DetalleMuestra(muestra)),
    );
  }
}

class ChipEstado extends StatelessWidget {
  const ChipEstado(this.estado, {super.key});

  final EstadoMuestra estado;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: colorEstado(estado), borderRadius: BorderRadius.circular(20)),
      child: Text(estado.titulo, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }
}

class DetalleMuestra extends ConsumerWidget {
  const DetalleMuestra(this.muestra, {super.key});

  final Muestra muestra;

  Future<void> _cambiar(BuildContext context, WidgetRef ref, EstadoMuestra nuevo) async {
    final mensajes = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      await ref.read(fuenteProvider).cambiarEstado(muestra.folio, nuevo);
      ref.invalidate(muestrasProvider);
      ref.invalidate(estadisticasProvider);
      navegador.pop();
      mensajes.showSnackBar(SnackBar(content: Text('${muestra.folio}: ${nuevo.titulo}')));
    } catch (e) {
      mensajes.showSnackBar(SnackBar(content: Text('No se pudo cambiar: $e')));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget dato(String etiqueta, String valor) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(width: 90, child: Text(etiqueta, style: Theme.of(context).textTheme.bodySmall)),
              Expanded(child: Text(valor.isEmpty ? '—' : valor)),
            ],
          ),
        );

    return AlertDialog(
      title: Row(children: [Expanded(child: Text(muestra.folio)), ChipEstado(muestra.estado)]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          dato('Tipo', muestra.tipoMuestra),
          dato('Origen', muestra.origen),
          dato('Analista', muestra.analista),
          dato('Fecha', formatoFecha(muestra.fecha)),
          dato('Copias', '${muestra.copias}'),
        ],
      ),
      actions: [
        for (final e in EstadoMuestra.values.where((e) => e != muestra.estado))
          TextButton(onPressed: () => _cambiar(context, ref, e), child: Text('Marcar ${e.titulo.toLowerCase()}')),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cerrar')),
      ],
    );
  }
}

class MensajeError extends StatelessWidget {
  const MensajeError(this.mensaje, this.reintentar, {super.key});

  final String mensaje;
  final VoidCallback reintentar;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(mensaje, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: reintentar, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
