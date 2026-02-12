import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SolicitudesScreen extends StatefulWidget {
  const SolicitudesScreen({super.key});

  @override
  State<SolicitudesScreen> createState() => _SolicitudesScreenState();
}

class _SolicitudesScreenState extends State<SolicitudesScreen> {
  bool loading = true;
  List<Map<String, dynamic>> solicitudes = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final data = await ApiService.getSolicitudes();
    setState(() {
      solicitudes = data;
      loading = false;
    });
  }

  Future<void> _aprobar(int i) async {
    await ApiService.aprobarSolicitud(i);
    _load();
  }

  Future<void> _rechazar(int i) async {
    await ApiService.rechazarSolicitud(i);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("SOLICITUDES NUEVAS"),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: solicitudes.length,
              itemBuilder: (_, i) {
                final s = solicitudes[i];
                final estado = (s["estado"] ?? "").toString().toLowerCase();

                return Card(
                  elevation: 1.5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // -------------------------
                        // Información de la solicitud
                        // -------------------------
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "TÍTULO: ${s["libro"]}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                "USUARIO: ${s["usuario"]}",
                                style: const TextStyle(fontSize: 13),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Fecha préstamo: ${s["fecha"]}",
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),

                        // -------------------------
                        // Acciones
                        // -------------------------
                        if (estado == "pendiente")
                          _accionesSolicitud(
                            onAceptar: () => _aprobar(i),
                            onRechazar: () => _rechazar(i),
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade300,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Text(
                              s["estado"].toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }

  // -------------------------------------------------------
  // Botones estilo Figma (mejor visual y texto blanco)
  // -------------------------------------------------------
  Widget _accionesSolicitud({
    required VoidCallback onAceptar,
    required VoidCallback onRechazar,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ACEPTAR
        SizedBox(
          height: 36,
          child: ElevatedButton(
            onPressed: onAceptar,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF5DBB63),
              foregroundColor: Colors.white,
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check, size: 18, color: Colors.white),
                SizedBox(width: 6),
                Text(
                  "Aceptar",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 10),

        // RECHAZAR
        SizedBox(
          height: 36,
          child: ElevatedButton(
            onPressed: onRechazar,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F7E8C),
              foregroundColor: Colors.white,
              elevation: 2,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.close, size: 18, color: Colors.white),
                SizedBox(width: 6),
                Text(
                  "Rechazar",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
