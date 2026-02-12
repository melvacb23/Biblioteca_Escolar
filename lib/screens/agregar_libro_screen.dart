import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../services/api_service.dart';

class AgregarLibroScreen extends StatefulWidget {
  const AgregarLibroScreen({super.key});

  @override
  State<AgregarLibroScreen> createState() => _AgregarLibroScreenState();
}

class _AgregarLibroScreenState extends State<AgregarLibroScreen> {
  static const Color azul = Color(0xFF0B2A4A);
  static const Color dorado = Color(0xFFC8A33A);

  final _formKey = GlobalKey<FormState>();

  final _tituloCtrl = TextEditingController();
  final _autorCtrl = TextEditingController();
  final _anioCtrl = TextEditingController();
  final _isbnCtrl = TextEditingController();
  final _portadaCtrl = TextEditingController();

  String genero = "General";
  bool _guardando = false;

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _autorCtrl.dispose();
    _anioCtrl.dispose();
    _isbnCtrl.dispose();
    _portadaCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardarLibro() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _guardando = true);

    try {
      await ApiService.agregarLibro({
        "titulo": _tituloCtrl.text.trim(),
        "autor": _autorCtrl.text.trim(),
        "anio": _anioCtrl.text.trim(),
        "genero": genero,
        "isbn": _isbnCtrl.text.trim(),
        "portadaUrl": _portadaCtrl.text.trim(),
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Libro guardado")),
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

  Future<void> _importarJson() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;
      if (bytes == null) throw "No se pudo leer el archivo.";

      final content = utf8.decode(bytes);
      final decoded = jsonDecode(content);

      if (decoded is Map<String, dynamic>) {
        _cargarLibroEnFormulario(decoded);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("✅ JSON cargado al formulario")),
        );
        return;
      }

      if (decoded is List) {
        int ok = 0;
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            await ApiService.agregarLibro(_mapLibro(item));
            ok++;
          }
        }
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("✅ Importados: $ok libros")),
        );
        Navigator.pop(context);
        return;
      }

      throw "Formato JSON no válido.";
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("❌ Error importando: $e")),
      );
    }
  }

  Map<String, dynamic> _mapLibro(Map<String, dynamic> j) {
    return {
      "titulo": (j["titulo"] ?? "").toString(),
      "autor": (j["autor"] ?? "").toString(),
      "anio": (j["anio"] ?? "").toString(),
      "genero": (j["genero"] ?? "General").toString(),
      "isbn": (j["isbn"] ?? "").toString(),
      "portadaUrl": (j["portadaUrl"] ?? j["portada_url"] ?? "").toString(),
    };
  }

  void _cargarLibroEnFormulario(Map<String, dynamic> j) {
    final m = _mapLibro(j);
    setState(() {
      _tituloCtrl.text = (m["titulo"] ?? "").toString();
      _autorCtrl.text = (m["autor"] ?? "").toString();
      _anioCtrl.text = (m["anio"] ?? "").toString();
      genero = (m["genero"]?.toString().trim().isNotEmpty ?? false) ? m["genero"] : "General";
      _isbnCtrl.text = (m["isbn"] ?? "").toString();
      _portadaCtrl.text = (m["portadaUrl"] ?? "").toString();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: azul,
        title: const Text("AÑADIR LIBRO"),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: ListView(
                children: [
                  SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _importarJson,
                      icon: const Icon(Icons.upload_file),
                      label: const Text("IMPORTAR DESDE ARCHIVO (JSON)"),
                    ),
                  ),
                  const SizedBox(height: 16),

                  _input(
                    label: "Título",
                    controller: _tituloCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty) ? "Obligatorio" : null,
                  ),
                  const SizedBox(height: 12),

                  _input(
                    label: "Autor",
                    controller: _autorCtrl,
                    validator: (v) => (v == null || v.trim().isEmpty) ? "Obligatorio" : null,
                  ),
                  const SizedBox(height: 12),

                  _input(
                    label: "Año (opcional)",
                    controller: _anioCtrl,
                    keyboardType: TextInputType.number,
                    validator: (v) {
                      if (v == null || v.trim().isEmpty) return null;
                      final n = int.tryParse(v.trim());
                      if (n == null) return "Año inválido";
                      return null;
                    },
                  ),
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

                  _input(
                    label: "ISBN (opcional)",
                    controller: _isbnCtrl,
                  ),
                  const SizedBox(height: 12),

                  _input(
                    label: "URL Portada (opcional)",
                    controller: _portadaCtrl,
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: OutlinedButton(
                            onPressed: _guardando ? null : () => Navigator.pop(context),
                            child: const Text("CANCELAR"),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: SizedBox(
                          height: 46,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: dorado,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            ),
                            onPressed: _guardando ? null : _guardarLibro,
                            child: Text(
                              _guardando ? "GUARDANDO..." : "GUARDAR",
                              style: const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  const Text(
                    "Tip: para importar usa un JSON con un libro o una lista.\n"
                    "Ejemplo lista:\n"
                    '[{"titulo":"Libro X","autor":"Autor","anio":"2020","genero":"Ciencia","isbn":"123","portadaUrl":"https://..."}]',
                    style: TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _input({
    required String label,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      obscureText: obscureText,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }
}
