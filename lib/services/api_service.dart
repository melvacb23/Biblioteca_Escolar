import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // =======================
  // CLAVES STORAGE
  // =======================
  static const _kLibros = "LIBROS_STORAGE";
  static const _kUsuarios = "USUARIOS_STORAGE";

  // =======================
  // DATA (NO persistente)
  // =======================
  static final List<Map<String, dynamic>> solicitudes = [
    {"usuario": "Ana Paz", "libro": "El Principito", "estado": "Pendiente", "fecha": "28/01/2026"},
    {"usuario": "Diego Perez", "libro": "Cien Años de Soledad", "estado": "Pendiente", "fecha": "15/01/2026"},
    {"usuario": "Clara Diaz", "libro": "Algebra 2", "estado": "Pendiente", "fecha": "31/01/2026"},
  ];

  static final List<Map<String, dynamic>> prestamos = [
    {"usuario": "Andres Gomez", "libro": "Lenguaje 9", "fecha": "03/02/2026", "estado": "Activo"},
  ];

  // =======================
  // DATA (PERSISTENTE)
  // =======================
  static List<Map<String, dynamic>> libros = [];
  static List<Map<String, dynamic>> usuarios = [];

  static int _libroId = 100;
  static int _usuarioId = 100;

  static bool _initialized = false;

  // ✅ cargar desde storage al arrancar
  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    final prefs = await SharedPreferences.getInstance();

    // ---- Libros
    final rawLibros = prefs.getString(_kLibros);
    if (rawLibros == null) {
      libros = [
        {
          "id": 1,
          "titulo": "El Principito",
          "autor": "Antoine de Saint-Exupéry",
          "anio": "1943",
          "genero": "Literatura",
          "isbn": "978-0156013987",
          "portadaUrl": ""
        },
        {
          "id": 2,
          "titulo": "Cien Años de Soledad",
          "autor": "Gabriel García Márquez",
          "anio": "1967",
          "genero": "Literatura",
          "isbn": "978-0307474728",
          "portadaUrl": ""
        },
      ];
      _libroId = 100;
      await _saveLibros();
    } else {
      libros = _decodeList(rawLibros);
      _libroId = _maxId(libros, fallback: 100);
    }

    // ---- Usuarios
    final rawUsuarios = prefs.getString(_kUsuarios);
    if (rawUsuarios == null) {
      usuarios = [
        {"id": 1, "nombre": "Laura Agredo", "correo": "laura@email.com", "genero": "Femenino", "tipo_usuario": "administrador"},
        {"id": 2, "nombre": "Carlos Pérez", "correo": "carlos@email.com", "genero": "Masculino", "tipo_usuario": "estudiante"},
      ];
      _usuarioId = 100;
      await _saveUsuarios();
    } else {
      usuarios = _decodeList(rawUsuarios);
      _usuarioId = _maxId(usuarios, fallback: 100);
    }
  }

  static List<Map<String, dynamic>> _decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static int _maxId(List<Map<String, dynamic>> items, {required int fallback}) {
    int maxId = fallback;
    for (final it in items) {
      final raw = it["id"];
      final id = raw is int ? raw : int.tryParse((raw ?? "").toString());
      if (id != null && id > maxId) maxId = id;
    }
    return maxId;
  }

  static Future<void> _saveLibros() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kLibros, jsonEncode(libros));
  }

  static Future<void> _saveUsuarios() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kUsuarios, jsonEncode(usuarios));
  }

  // =======================
  // GETS
  // =======================
  static Future<List<Map<String, dynamic>>> getSolicitudes() async {
    await Future.delayed(const Duration(milliseconds: 120));
    return List<Map<String, dynamic>>.from(solicitudes);
  }

  static Future<List<Map<String, dynamic>>> getPrestamos() async {
    await Future.delayed(const Duration(milliseconds: 120));
    return List<Map<String, dynamic>>.from(prestamos);
  }

  static Future<List<Map<String, dynamic>>> getLibros() async {
    await init();
    await Future.delayed(const Duration(milliseconds: 120));
    return List<Map<String, dynamic>>.from(libros);
  }

  static Future<List<Map<String, dynamic>>> getUsuarios() async {
    await init();
    await Future.delayed(const Duration(milliseconds: 120));
    return List<Map<String, dynamic>>.from(usuarios);
  }

  // =======================
  // COUNTS
  // =======================
  static int solicitudesPendientesCount() =>
      solicitudes.where((s) => (s["estado"] ?? "").toString().toLowerCase() == "pendiente").length;

  static int librosDisponiblesCount() => libros.length;

  static int prestamosActivosCount() =>
      prestamos.where((p) => (p["estado"] ?? "").toString().toLowerCase() == "activo").length;

  // =======================
  // SOLICITUDES / PRESTAMOS
  // =======================
  static Future<void> aprobarSolicitud(int index) async {
    if (index < 0 || index >= solicitudes.length) return;
    solicitudes[index]["estado"] = "Aprobada";
    prestamos.add({
      "usuario": solicitudes[index]["usuario"],
      "libro": solicitudes[index]["libro"],
      "fecha": "10/02/2026",
      "estado": "Activo"
    });
  }

  static Future<void> rechazarSolicitud(int index) async {
    if (index < 0 || index >= solicitudes.length) return;
    solicitudes[index]["estado"] = "Rechazada";
  }

  static Future<void> devolverPrestamo(int index, {String condicion = "Bueno", String observaciones = ""}) async {
    if (index < 0 || index >= prestamos.length) return;
    prestamos[index]["estado"] = "Devuelto";
    prestamos[index]["condicion"] = condicion;
    prestamos[index]["observaciones"] = observaciones;
  }

  // =======================
  // LIBROS
  // =======================
  static Future<void> agregarLibro(Map<String, dynamic> libro) async {
    await init();
    _libroId++;
    libros.add({"id": _libroId, ...libro});
    await _saveLibros();
  }

  static Future<void> editarLibro(int id, Map<String, dynamic> cambios) async {
    await init();
    final idx = libros.indexWhere((l) {
      final raw = l["id"];
      final lid = raw is int ? raw : int.tryParse((raw ?? "").toString());
      return lid == id;
    });
    if (idx == -1) return;
    libros[idx] = {...libros[idx], ...cambios};
    await _saveLibros();
  }

  static Future<void> eliminarLibro(int id) async {
    await init();
    libros.removeWhere((l) {
      final raw = l["id"];
      final lid = raw is int ? raw : int.tryParse((raw ?? "").toString());
      return lid == id;
    });
    await _saveLibros();
  }

  // =======================
  // USUARIOS
  // =======================
  static Future<void> agregarUsuario(Map<String, dynamic> usuario) async {
    await init();
    _usuarioId++;
    usuarios.add({"id": _usuarioId, ...usuario});
    await _saveUsuarios();
  }

  static Future<void> eliminarUsuario(int id) async {
    await init();
    usuarios.removeWhere((u) {
      final raw = u["id"];
      final uid = raw is int ? raw : int.tryParse((raw ?? "").toString());
      return uid == id;
    });
    await _saveUsuarios();
  }

  // =======================
  // IMPORT JSON
  // =======================
  static List<Map<String, dynamic>> parseJsonList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return [];
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<int> importarLibrosDesdeJson(String raw) async {
    await init();
    final items = parseJsonList(raw);
    int added = 0;
    for (final b in items) {
      await agregarLibro({
        "titulo": (b["titulo"] ?? "").toString(),
        "autor": (b["autor"] ?? "").toString(),
        "anio": (b["anio"] ?? "").toString(),
        "genero": (b["genero"] ?? "General").toString(),
        "isbn": (b["isbn"] ?? "").toString(),
        "portadaUrl": (b["portadaUrl"] ?? b["portada_url"] ?? "").toString(),
      });
      added++;
    }
    return added;
  }

  static Future<int> importarUsuariosDesdeJson(String raw) async {
    await init();
    final items = parseJsonList(raw);
    int added = 0;
    for (final u in items) {
      await agregarUsuario({
        "nombre": (u["nombre"] ?? "").toString(),
        "correo": (u["correo"] ?? "").toString(),
        "genero": (u["genero"] ?? "Otro").toString(),
        "tipo_usuario": (u["tipo_usuario"] ?? "estudiante").toString(),
      });
      added++;
    }
    return added;
  }
}
