import 'package:flutter/material.dart';
import '../services/api_service.dart';

class PrestamosScreen extends StatefulWidget {
  const PrestamosScreen({super.key});

  @override
  State<PrestamosScreen> createState() => _PrestamosScreenState();
}

class _PrestamosScreenState extends State<PrestamosScreen> {
  bool loading = true;
  List<Map<String, dynamic>> prestamos = [];
  String query = "";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    final data = await ApiService.getPrestamos();
    setState(() {
      prestamos = data;
      loading = false;
    });
  }

  Future<void> _devolver(int indexReal) async {
    final obsCtrl = TextEditingController();
    String condicion = "Bueno";

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Registrar devolución"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: condicion,
              items: const [
                DropdownMenuItem(value: "Bueno", child: Text("Bueno")),
                DropdownMenuItem(value: "Regular", child: Text("Regular")),
              ],
              onChanged: (v) => condicion = v ?? "Bueno",
              decoration: const InputDecoration(labelText: "Condición"),
            ),
            const SizedBox(height: 10),
            TextField(controller: obsCtrl, decoration: const InputDecoration(labelText: "Observaciones")),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text("Cancelar")),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text("Guardar")),
        ],
      ),
    );

    if (ok == true) {
      await ApiService.devolverPrestamo(indexReal, condicion: condicion, observaciones: obsCtrl.text);
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = prestamos.where((p) {
      final u = (p["usuario"] ?? "").toString().toLowerCase();
      final l = (p["libro"] ?? "").toString().toLowerCase();
      final q = query.toLowerCase();
      return u.contains(q) || l.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text("PRÉSTAMOS PENDIENTES")),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: "Buscar por título o usuario",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => query = v),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final p = filtered[i];
                        final indexReal = prestamos.indexOf(p);
                        final estado = (p["estado"] ?? "").toString().toLowerCase();
                        final activo = estado == "activo";

                        return Card(
                          child: ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: Text(p["libro"].toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                            subtitle: Text("Usuario: ${p["usuario"]}"),
                            trailing: activo
                                ? ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                    onPressed: () => _devolver(indexReal),
                                    child: const Text("DEVOLVER"),
                                  )
                                : Text(p["estado"].toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
