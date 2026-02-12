import 'package:flutter/material.dart';
import '../services/api_service.dart';

class EditarLibroScreen extends StatefulWidget {
  final Map<String, dynamic> libro;
  const EditarLibroScreen({super.key, required this.libro});

  @override
  State<EditarLibroScreen> createState() => _EditarLibroScreenState();
}

class _EditarLibroScreenState extends State<EditarLibroScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController titulo;
  late final TextEditingController autor;
  late final TextEditingController anio;
  late final TextEditingController isbn;
  late final TextEditingController portadaUrl;

  late String genero;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    titulo = TextEditingController(text: (widget.libro["titulo"] ?? "").toString());
    autor = TextEditingController(text: (widget.libro["autor"] ?? "").toString());
    anio = TextEditingController(text: (widget.libro["anio"] ?? "").toString());
    isbn = TextEditingController(text: (widget.libro["isbn"] ?? "").toString());

    // ✅ si tu API a veces trae portada_url, lo soportamos
    final portadaInicial = (widget.libro["portadaUrl"] ?? widget.libro["portada_url"] ?? "").toString();
    portadaUrl = TextEditingController(text: portadaInicial);

    genero = (widget.libro["genero"] ?? "General").toString();
  }

  @override
  void dispose() {
    titulo.dispose();
    autor.dispose();
    anio.dispose();
    isbn.dispose();
    portadaUrl.dispose();
    super.dispose();
  }

  int? _getId() {
    final raw = widget.libro["id"];
    if (raw is int) return raw;
    return int.tryParse((raw ?? "").toString());
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    final id = _getId();
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ No se pudo leer el ID del libro")),
      );
      return;
    }

    setState(() => _guardando = true);

    try {
      // ✅ Armamos cambios SIN borrar portada si quedó vacía
      final cambios = <String, dynamic>{
        "titulo": titulo.text.trim(),
        "autor": autor.text.trim(),
        "anio": anio.text.trim(),
        "genero": genero,
        "isbn": isbn.text.trim(),
      };

      final p = portadaUrl.text.trim();
      if (p.isNotEmpty) {
        cambios["portadaUrl"] = p;
      }
      // Si p está vacío, NO lo mandamos -> se conserva la portada anterior

      await ApiService.editarLibro(id, cambios);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Libro actualizado")),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error: $e")),
      );
    } finally {
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("EDITAR LIBRO")),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _input("Título", titulo, required: true),
              const SizedBox(height: 12),
              _input("Autor", autor, required: true),
              const SizedBox(height: 12),
              _input("Año (opcional)", anio, keyboardType: TextInputType.number),
              const SizedBox(height: 12),

              DropdownButtonFormField<String>(
                value: genero,
                decoration: const InputDecoration(
                  labelText: "Género",
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: "General", child: Text("General")),
                  DropdownMenuItem(value: "Literatura", child: Text("Literatura")),
                  DropdownMenuItem(value: "Ciencia", child: Text("Ciencia")),
                  DropdownMenuItem(value: "Matemáticas", child: Text("Matemáticas")),
                  DropdownMenuItem(value: "Historia", child: Text("Historia")),
                ],
                onChanged: (v) => setState(() => genero = v ?? "General"),
              ),
              const SizedBox(height: 12),

              _input("ISBN (opcional)", isbn),
              const SizedBox(height: 12),

              _input("URL Portada (opcional)", portadaUrl, keyboardType: TextInputType.url),
              const SizedBox(height: 18),

              SizedBox(
                height: 46,
                child: ElevatedButton(
                  onPressed: _guardando ? null : _guardar,
                  child: Text(_guardando ? "GUARDANDO..." : "GUARDAR CAMBIOS"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _input(
    String label,
    TextEditingController c, {
    bool required = false,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: c,
      keyboardType: keyboardType,
      validator: (v) {
        if (!required) return null;
        if (v == null || v.trim().isEmpty) return "Obligatorio";
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
