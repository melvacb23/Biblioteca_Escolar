import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'agregar_usuario_screen.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  bool loading = true;
  List<Map<String, dynamic>> usuarios = [];
  String query = "";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final data = await ApiService.getUsuarios();
      if (!mounted) return;
      setState(() {
        usuarios = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error cargando usuarios: $e")),
      );
    }
  }

  int? _parseId(dynamic raw) {
    if (raw is int) return raw;
    return int.tryParse((raw ?? "").toString());
  }

  Future<void> _confirmarEliminar(int id, String nombre) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text("Eliminar usuario"),
        content: Text("¿Seguro que deseas eliminar a:\n\n$nombre?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("CANCELAR"),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.delete, color: Colors.white),
            label: const Text("ELIMINAR", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok != true) return;

    try {
      await ApiService.eliminarUsuario(id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Usuario eliminado")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ No se pudo eliminar: $e")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();

    final filtered = usuarios.where((u) {
      final n = (u["nombre"] ?? "").toString().toLowerCase();
      final c = (u["correo"] ?? "").toString().toLowerCase();
      final d = (u["documento"] ?? "").toString().toLowerCase();
      return n.contains(q) || c.contains(q) || d.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("USUARIOS"),
        actions: [
          IconButton(
            tooltip: "Recargar",
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AgregarUsuarioScreen()),
          ).then((_) => _load());
        },
        child: const Icon(Icons.add),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.search),
                      hintText: "Buscar por nombre, correo o documento",
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (v) => setState(() => query = v),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: filtered.isEmpty
                          ? ListView(
                              children: const [
                                SizedBox(height: 120),
                                Center(child: Text("No hay usuarios para mostrar")),
                              ],
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final u = filtered[i];

                                final id = _parseId(u["id"]);
                                final nombre = (u["nombre"] ?? "Sin nombre").toString();
                                final correo = (u["correo"] ?? "Sin correo").toString();
                                final tipo = (u["tipo_usuario"] ?? u["tipoUsuario"] ?? "—").toString();
                                final doc = (u["documento"] ?? "—").toString();

                                return Card(
                                  child: ListTile(
                                    leading: const CircleAvatar(child: Icon(Icons.person)),
                                    title: Text(nombre, style: const TextStyle(fontWeight: FontWeight.w800)),
                                    subtitle: Text("Doc: $doc\nCorreo: $correo • Rol: $tipo"),
                                    isThreeLine: true,
                                    trailing: IconButton(
                                      tooltip: "Eliminar",
                                      icon: const Icon(Icons.delete, color: Colors.red),
                                      onPressed: (id == null)
                                          ? null
                                          : () => _confirmarEliminar(id, nombre),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
