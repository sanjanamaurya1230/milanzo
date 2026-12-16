enum Environment { dev, staging, prod }

class AppEnv {
  AppEnv._();

  static late Environment env;
  static late String baseUrl;
  static late String apiKey;
  static late String agoraAppId;

  static void setup({
    required Environment env,
    required String baseUrl,
    required String apiKey,
    required String agoraAppId,

  }) {
    AppEnv.env = env;
    AppEnv.baseUrl = baseUrl;
    AppEnv.apiKey = apiKey;
    AppEnv.agoraAppId = agoraAppId;

  }

  static bool get isDev => env == Environment.dev;
  static bool get isStaging => env == Environment.staging;
  static bool get isProd => env == Environment.prod;
}
