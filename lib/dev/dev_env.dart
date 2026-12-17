
import 'package:date_your_love/dev/env.dart';

class DevEnv {
  static void setup() {
    AppEnv.setup(
      env: Environment.dev,
      baseUrl: 'https://dateyourlove.khelogamez.net/api/',
      apiKey: 'dev_api_key_here',
      agoraAppId: '9a77921a97dc44a5a7855e8141834a6a',
    );
  }
}