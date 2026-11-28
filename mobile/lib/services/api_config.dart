/// Configuration for connecting Flutter frontend to Node.js + Express + FastAPI services.
class ApiConfig {
  String backendBaseUrl;
  String aiServiceBaseUrl;
  bool useLiveBackend;

  ApiConfig({
    this.backendBaseUrl = 'http://localhost:5000',
    this.aiServiceBaseUrl = 'http://localhost:8000',
    this.useLiveBackend = false,
  });
}
