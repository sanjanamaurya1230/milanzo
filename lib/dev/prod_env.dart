import 'package:date_your_love/dev/env.dart';

class ProdEnv {
  static void setup() {
    AppEnv.setup(
      env: Environment.prod,
      baseUrl: 'https://dateyourlove.khelogamez.net/api/',
      apiKey: 'prod_api_key_here',
      agoraAppId: '9a77921a97dc44a5a7855e8141834a6a',
    );
  }
}
