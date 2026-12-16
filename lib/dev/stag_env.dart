import 'package:date_your_love/dev/env.dart';

class StagingEnv {
  static void setup() {
    AppEnv.setup(
      env: Environment.staging,
      baseUrl: 'https://dateyourlove.khelogamez.net/api/',
      apiKey: 'staging_api_key_here',
      agoraAppId: '9a77921a97dc44a5a7855e8141834a6a', // Agora console se
    );
  }
}
