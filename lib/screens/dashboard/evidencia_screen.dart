import 'package:flutter/material.dart';

import '../../constants/colors.dart';

class EvidenciaScreen extends StatelessWidget {
  final GlobalKey<ScaffoldState> scaffoldKey;

  const EvidenciaScreen({super.key, required this.scaffoldKey});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Evidencia y Modelo'),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => scaffoldKey.currentState?.openDrawer(),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionCard(
            title: '1. Predicción por Sector Catastral (2025)',
            body:
                '88 sectores piloto (55 Chapinero, 33 Teusaquillo).\n'
                '• Línea base (promedio histórico 2018–2024): MAE = 31.25 incidentes/sector\n'
                '• Random Forest (5-fold OOF): MAE = 19.64 incidentes/sector (~37% menos error)',
            accent: successColor,
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '2. Serie Temporal Diaria (Holdout 6 meses)',
            body:
                'Evaluación estricta sin fuga de datos (2026-05-01 a 2026-10-31, 184 días).\n'
                '• Media últimos 12m: MAE = 66.30 hurtos/día\n'
                '• Random Forest calendario: MAE = 65.98 hurtos/día\n'
                'Hallazgo honesto: el calendario por sí solo apenas mejora el MAE global diario.',
            accent: primaryColor,
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '3. Experimento 100 Trayectos Aleatorios (A* vs Dijkstra)',
            body:
                'Grafo peatonal OSMnx: 2,869 nodos y 9,090 aristas.\n'
                '• alpha = 2.0 → +1.05% distancia | -3.39% exposición promedio\n'
                '• alpha = 20.0 → hasta -22.17% en cruces entre sectores calientes y tranquilos.\n'
                'Explicación: la densidad urbana entre sectores catastrales contiguos es alta y pareja.',
            accent: warningColor,
          ),
          const SizedBox(height: 12),
          _sectionCard(
            title: '4. Límites y Uso Ético',
            body:
                '• Cifra negra y sesgo de denuncia: menos reportes no garantiza seguridad.\n'
                '• Granularidad por sector catastral, nunca por acera exacta.\n'
                '• No estigmatización: se ponderan tramos estadísticos, no se etiquetan barrios.',
            accent: errorColor,
          ),
        ],
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String body,
    required Color accent,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 8,
                  height: 20,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: const TextStyle(fontSize: 13, color: grey, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }
}
