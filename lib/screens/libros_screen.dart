import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'agregar_libro_screen.dart';
import 'editar_libro_screen.dart';

class LibrosScreen extends StatefulWidget {
  const LibrosScreen({super.key});

  @override
  State<LibrosScreen> createState() => _LibrosScreenState();
}

class _LibrosScreenState extends State<LibrosScreen> {
  // ✅ Si usas backend real, deja esto.
  // OJO: en Windows/Android "localhost" no siempre funciona igual.
  // Para tu ApiService actual (lista en memoria), esto no afecta.
  static const String BASE_URL = "http://localhost:3000";

  bool loading = true;
  List<Map<String, dynamic>> libros = [];
  String query = "";

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => loading = true);
    try {
      final data = await ApiService.getLibros();
      setState(() {
        libros = data;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error cargando libros: $e")),
      );
    }
  }

  int? _getId(Map<String, dynamic> b) {
    final raw = b["id"];
    if (raw is int) return raw;
    return int.tryParse((raw ?? "").toString());
  }

  String _getPortada(Map<String, dynamic> b) {
    final raw = (b["portadaUrl"] ??
            b["portada_url"] ??
            b["coverUrl"] ??
            b["cover_url"] ??
            "")
        .toString()
        .trim();

    if (raw.isEmpty) return "";

    // ✅ si ya es URL completa
    if (raw.startsWith("http://") || raw.startsWith("https://")) return raw;

    // ✅ si viene relativa: /uploads/...
    if (raw.startsWith("/")) return "$BASE_URL$raw";

    // ✅ si viene sin slash: uploads/...
    return "$BASE_URL/$raw";
  }

  @override
  Widget build(BuildContext context) {
    final q = query.trim().toLowerCase();

    final filtered = libros.where((b) {
      final t = (b["titulo"] ?? "").toString().toLowerCase();
      final a = (b["autor"] ?? "").toString().toLowerCase();
      return t.contains(q) || a.contains(q);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("LIBROS"),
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
            MaterialPageRoute(builder: (_) => const AgregarLibroScreen()),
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
                      hintText: "Buscar por título o autor",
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
                                Center(child: Text("No hay libros para mostrar")),
                              ],
                            )
                          : ListView.separated(
                              itemCount: filtered.length,
                              separatorBuilder: (_, __) => const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final b = filtered[i];

                                final id = _getId(b);

                                final titulo = (b["titulo"] ?? "Sin título").toString();
                                final autor = (b["autor"] ?? "Sin autor").toString();
                                final genero = (b["genero"] ?? "General").toString();
                                final anio = (b["anio"] ?? "").toString().trim();
                                final anioText = anio.isEmpty ? "—" : anio;

                                final portada = _getPortada(b);

                                return Card(
                                  elevation: 2,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      _mostrarDetalleLibro(
                                        libro: b,
                                        titulo: titulo,
                                        autor: autor,
                                        genero: genero,
                                        anio: anioText,
                                        portadaUrl: portada,
                                      );
                                    },
                                    child: ListTile(
                                      leading: _cover(portada),
                                      title: Text(
                                        titulo,
                                        style: const TextStyle(fontWeight: FontWeight.w800),
                                      ),
                                      subtitle: Text(
                                        "Autor: $autor\nGénero: $genero • Año: $anioText",
                                      ),
                                      isThreeLine: true,

                                      // ✅ Editar + Eliminar
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            tooltip: "Editar",
                                            icon: const Icon(Icons.edit),
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(builder: (_) => EditarLibroScreen(libro: b)),
                                              ).then((_) => _load());
                                            },
                                          ),
                                          IconButton(
                                            tooltip: "Eliminar",
                                            icon: const Icon(Icons.delete, color: Colors.red),
                                            onPressed: () async {
                                              if (id == null) {
                                                if (!mounted) return;
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  const SnackBar(content: Text("❌ No se pudo eliminar: ID inválido")),
                                                );
                                                return;
                                              }

                                              final ok = await showDialog<bool>(
                                                context: context,
                                                builder: (_) => AlertDialog(
                                                  title: const Text("Eliminar libro"),
                                                  content: Text("¿Seguro que deseas eliminar:\n\n$titulo?"),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () => Navigator.pop(context, false),
                                                      child: const Text("CANCELAR"),
                                                    ),
                                                    ElevatedButton(
                                                      onPressed: () => Navigator.pop(context, true),
                                                      child: const Text("ELIMINAR"),
                                                    ),
                                                  ],
                                                ),
                                              );

                                              if (ok != true) return;

                                              await ApiService.eliminarLibro(id);

                                              if (!mounted) return;
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text("🗑️ Libro eliminado")),
                                              );
                                              _load();
                                            },
                                          ),
                                        ],
                                      ),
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

  Widget _cover(String url) {
    final u = url.trim();

    if (u.isEmpty) {
      return const SizedBox(
        width: 44,
        height: 60,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFEAEAEA),
            borderRadius: BorderRadius.all(Radius.circular(8)),
          ),
          child: Icon(Icons.menu_book),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        u,
        width: 44,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox(
          width: 44,
          height: 60,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color(0xFFEAEAEA),
              borderRadius: BorderRadius.all(Radius.circular(8)),
            ),
            child: Icon(Icons.broken_image),
          ),
        ),
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Container(
            width: 44,
            height: 60,
            alignment: Alignment.center,
            child: const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        },
      ),
    );
  }

  void _mostrarDetalleLibro({
    required Map<String, dynamic> libro,
    required String titulo,
    required String autor,
    required String genero,
    required String anio,
    required String portadaUrl,
  }) {
    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.w900)),
          content: SizedBox(
            width: 520,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (portadaUrl.trim().isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      portadaUrl.trim(),
                      height: 220,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 220,
                        alignment: Alignment.center,
                        child: const Icon(Icons.broken_image, size: 44),
                      ),
                    ),
                  )
                else
                  Container(
                    height: 220,
                    width: double.infinity,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.black12),
                    ),
                    child: const Icon(Icons.menu_book, size: 48),
                  ),
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: Text("Autor: $autor")),
                Align(alignment: Alignment.centerLeft, child: Text("Género: $genero")),
                Align(alignment: Alignment.centerLeft, child: Text("Año: $anio")),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CERRAR"),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text("EDITAR"),
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => EditarLibroScreen(libro: libro)),
                ).then((_) => _load());
              },
            ),
          ],
        );
      },
    );
  }
}
