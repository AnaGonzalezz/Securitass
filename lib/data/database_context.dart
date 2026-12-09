/// Contexto de base de datos / persistencia local.
/// Aquí se centralizará la inicialización y acceso a tablas o almacenamiento local.
class DatabaseContext {
  DatabaseContext._();

  static final DatabaseContext instance = DatabaseContext._();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  Future<void> initialize() async {
    if (_initialized) return;
    // TODO: Inicializar base de datos local (SQLite / Isar / Hive) según el esquema.
    _initialized = true;
  }
}
