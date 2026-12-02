import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:etesaL/core/app_logger.dart';
import 'package:etesaL/services/ephemeral_xray_ping.dart';

// Проба пинга открывает TLS на сыром сокете, мимо WindowsSystemTrust. На
// свежей Windows Dart не доверял сайту проверки, пока Windows сама не
// докачает корень, и прокси-пинг давал N/A всему списку. Отказ Dart проба
// переспрашивает у Windows, но чужой сертификат по-прежнему не принимает.

// Самоподписанный localhost на 100 лет, PKCS12 с паролем etesaL.
const _selfSigned =
    'MIIDogIBAzCCA2AGCSqGSIb3DQEHAaCCA1EEggNNMIIDSTCCAj8GCSqGSIb3DQEHBqCCAjAwggIsAgEAMIICJQYJKoZIhvcNAQcBMBwGCiqGSIb3DQEMAQMwDgQIiORVXbrZ5IACAggAgIIB+FGorI04q4lSrHQMk+3tV+IXot0EcDfyHGtK2zfKUUq9hjCSB+rK1JXjPyAoAeU0wbq/HkGQLBivbmh7VMKi0ASvyS5KttFNXD9tjfb6AJ0Yx/+w/Vf46ivhq9PYPbPRVdr39hcfRkxfn6zpCbtsUhVcTqdiDzoT5xtPTJBd89LAW7zvCu8BPR7FTCafXm3H2gbnyduSxbJpUbyE4eOxICI+GjLsHG/jiGzFcGpc9UlQ2/tJGyK6K7Wjo2/tVTWCVKycQO0rN2u+A+mKRnLeuiRBhY+upVZLuE569zC3SG2hG5paG2JsQ8odiLYiJ1AJITO/8g2+bjo1KAX5dp0g3SZeW69pwz1BHZ0ZTvmcEgcFVFs8EQTNlEm5jkEGzUI+t5qcyTqMqBFsYWOu758jg+CGO+yBA7hQEHyvgOADajdWHdwHDr4PlFIujgvFtyjvhlA2WCbB6nv4XcFNAyIWbCyQaTy/Gg25DGv+PDM99UYLsksaHNzl3yatBkinKG09YLfjl9dAtFJcEf0YqtKJE6p7ZRcOZJ1Ow5Jr0W8WYO2o72+0aiYL56aStyqVKc5/jze/ehJKNws+TlfNQtifcCt+QjAxpHyuH00Csq2HQCjcjIPd4MsyZbdawfF4//vlBvRaqLd8UGuP/JTZnrMYAx/F0iPnZgY1UDCCAQIGCSqGSIb3DQEHAaCB9ASB8TCB7jCB6wYLKoZIhvcNAQwKAQKggbQwgbEwHAYKKoZIhvcNAQwBAzAOBAiPUBtN6oCeNwICCAAEgZAzIycKKlXOq1N/NCVgNRQ5eY16M17gW9MQreGDZUgYHrQhrekIVNh6HxgPL7+7bBoLtZi9gGPijXXS4mUCOGAU0qCsJsblrpzYLqvXc88eQSE7WJITK+gYqa9Kg7fDRUHgfsh6dCFeQUC/u18klYClrbC4goJiRjtgwOaUrsycv+8tmk47tpQOQaUmmUbQymoxJTAjBgkqhkiG9w0BCRUxFgQU4cCk3yawFSQclRzVMJi6SwO5IpYwOTAhMAkGBSsOAwIaBQAEFILr3DwykPWTFg8Nt78sTrsoRdAgBBDjN5T/8piBV8MgcN3Gt3cgAgIIAA==';

void main() {
  late Directory logDir;

  setUp(() {
    logDir = Directory.systemTemp.createTempSync('etesaL_probe_cert');
    AppLogger.instance.enableFileLogIn(logDir);
  });

  tearDown(() {
    try {
      logDir.deleteSync(recursive: true);
    } catch (_) {}
  });

  test(
    'отказ Dart проба переспрашивает у Windows, чужой сертификат не принимает',
    () async {
      final p12 = base64.decode(_selfSigned);
      final context = SecurityContext()
        ..useCertificateChainBytes(p12, password: 'etesaL')
        ..usePrivateKeyBytes(p12, password: 'etesaL');
      final site = await SecureServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
        context,
      );
      site.listen(
        (client) => client.listen(
          (_) => client.write(
            'HTTP/1.1 204 No Content\r\nContent-Length: 0\r\n\r\n',
          ),
          onError: (Object _) {},
        ),
        onError: (Object _) {},
      );
      // CONNECT принимает как инбаунд ядра и дальше просто гонит байты к сайту
      final proxy = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      proxy.listen((client) async {
        final upstream = await Socket.connect(
          InternetAddress.loopbackIPv4,
          site.port,
        );
        var head = '';
        var tunnelled = false;
        upstream.listen(
          client.add,
          onDone: client.destroy,
          onError: (Object _) {},
        );
        client.listen(
          (data) {
            if (tunnelled) {
              upstream.add(data);
              return;
            }
            head += latin1.decode(data);
            if (head.contains('\r\n\r\n')) {
              tunnelled = true;
              client.write('HTTP/1.1 200 Connection established\r\n\r\n');
            }
          },
          onDone: upstream.destroy,
          onError: (Object _) {},
        );
      });
      addTearDown(() async {
        await proxy.close();
        await site.close();
      });

      final result = await EphemeralXrayPing.httpProbeViaSocks(
        testUrl: 'https://localhost:${site.port}/generate_204',
        socksPort: proxy.port,
        timeoutMs: 3000,
      );

      expect(result.success, isFalse);
      expect(result.error, contains('CERTIFICATE_VERIFY_FAILED'));
      final log = await AppLogger.instance.readFileLog();
      if (Platform.isWindows) {
        expect(
          log,
          contains(
            'TLS localhost: Windows does not trust the certificate either',
          ),
        );
      } else {
        expect(log, isNot(contains('TLS localhost')));
      }
    },
  );
}
