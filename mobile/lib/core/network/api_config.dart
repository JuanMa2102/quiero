/// Configuración de conexión al backend FastAPI.
abstract final class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'VENDO_API_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );
}

