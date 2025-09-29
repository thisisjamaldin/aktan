import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'database_helper.dart'; // Убедитесь, что этот файл существует в вашем проекте

const settingsChannel = MethodChannel(
  'com.example.calypso_automation/settings',
);

class CompanyDetails {
  final String from, token, number, url;

  CompanyDetails({
    required this.from,
    required this.token,
    required this.number,
    required this.url,
  });

  factory CompanyDetails.fromMap(Map<String, dynamic> map) => CompanyDetails(
    from: map[DatabaseHelper.columnFrom] ?? '',
    token: map[DatabaseHelper.columnToken] ?? '',
    number: map[DatabaseHelper.columnNumber] ?? '',
    url: map[DatabaseHelper.columnUrl] ?? '',
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
  );
  await flutterLocalNotificationsPlugin.initialize(initSettings);

  runApp(MyApp(notificationsPlugin: flutterLocalNotificationsPlugin));
}

class MyApp extends StatelessWidget {
  final FlutterLocalNotificationsPlugin notificationsPlugin;
  const MyApp({super.key, required this.notificationsPlugin});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'QR Реквизиты',
      home: HomePage(notificationsPlugin: notificationsPlugin),
    );
  }
}

class HomePage extends StatefulWidget {
  final FlutterLocalNotificationsPlugin notificationsPlugin;
  const HomePage({super.key, required this.notificationsPlugin});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> _requisites = [];
  bool _isLoading = true;
  bool _accessibilityConnected = false;
  StreamSubscription? _accessibilitySubscription;
  // Убедитесь, что это имя совпадает с тем, что вы указали в Kotlin
  static const accessibilityStream = EventChannel(
    'com.example.calypso_automation/accessibility_stream',
  );

  @override
  void initState() {
    super.initState();
    print('▶️ Инициализация базы данных и загрузка реквизитов...');
    _refreshRequisites();
    _startAccessibilityListener();
  }

  @override
  void dispose() {
    _accessibilitySubscription?.cancel();
    super.dispose();
  }

  void _refreshRequisites() async {
    final data = await DatabaseHelper.instance.queryAllRows();
    setState(() {
      _requisites = data;
      _isLoading = false;
    });
  }

  void _deleteRequisite(int id) async {
    await DatabaseHelper.instance.delete(id);
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Запись удалена')));
    }
    _refreshRequisites();
  }

  void _startAccessibilityListener() {
    print("▶️ Запуск Accessibility слушателя...");
    _accessibilitySubscription = accessibilityStream
        .receiveBroadcastStream()
        .listen(
          (data) {
            print('🔴 raw platform event: $data');
            // Если первый раз получаем событие — считаем, что подключено
            if (!_accessibilityConnected) {
              setState(() {
                _accessibilityConnected = true;
              });
              print("✅ EventChannel подключён и начал получать уведомления");
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'EventChannel подключён и готов к уведомлениям',
                  ),
                ),
              );
            }

            final notificationData = Map<String, dynamic>.from(data);
            final packageName = notificationData['packageName'] as String?;
            final title = notificationData['title'] as String?;
            final content = notificationData['content'] as String?;

            if (packageName == null) return;

            print(
              "📩 ПОЛУЧЕНО УВЕДОМЛЕНИЕ:\n  - От: $packageName\n  - Заголовок: $title\n  - Текст: $content",
            );

            _handleNotification(packageName, title, content);
          },
          onError: (error) {
            print("❌ EventChannel ошибка: $error");
            if (!_accessibilityConnected) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Ошибка подключения к EventChannel'),
                ),
              );
            }
          },
        );
  }

  Future<void> _handleNotification(
    String packageName,
    String? title,
    String? content,
  ) async {
    print(
      "📞 Уведомление от '$packageName'. Поиск реквизитов в базе данных...",
    );
    final requisite = await DatabaseHelper.instance.queryByFrom(packageName);

    if (requisite != null) {
      print("✅ Реквизиты для '$packageName' найдены!");
      final details = CompanyDetails.fromMap(requisite);

      if (details.url.isEmpty) {
        print(
          "❌ ОШИБКА: URL для '$packageName' пустой. Запрос не будет отправлен.",
        );
        // _showNotification("Ошибка отправки", "URL в сохраненных реквизитах пустой.");
        return;
      }

      final payload = {
        "from": details.from,
        "text": "${title ?? ''}\n${content ?? ''}",
        "iso": DateTime.now().toIso8601String(),
        "token": details.token,
        "number": details.number,
      };

      print(
        "📦 Подготовлен payload для отправки на ${details.url}:\n${jsonEncode(payload)}",
      );

      try {
        final response = await http
            .post(
              Uri.parse(details.url),
              headers: {
                'Content-Type': 'application/json; charset=UTF-8',
                HttpHeaders.authorizationHeader: "Bearer ${details.token}",
              },
              body: jsonEncode(payload),
            )
            .timeout(const Duration(seconds: 15));

        if (response.statusCode == 200) {
          print("✅ УСПЕШНО ОТПРАВЛЕНО! Ответ сервера: 200");
          // _showNotification("HTTP", "Данные успешно отправлены на ${details.url}");
        } else {
          print(
            "❌ ОШИБКА HTTP! Код ответа: ${response.statusCode}\nТело ответа: ${response.body}",
          );
          // _showNotification("Ошибка", "Сервер ответил с кодом: ${response.statusCode}");
        }
      } catch (e) {
        print("❌ ОШИБКА СЕТИ ИЛИ URL: ${e.toString()}");
        // _showNotification("Ошибка сети", e.toString());
      }
    } else {
      print(
        "❌ Реквизиты для '$packageName' НЕ НАЙДЕНЫ в базе данных. Запрос не будет отправлен.",
      );
    }
  }

  Future<void> _requestAccessibilityPermission() async {
    print("Запрос разрешений для Спец. возможностей...");
    await settingsChannel.invokeMethod('openNotificationSettings');
    // await openAppSettings();
  }

  Future<void> _showNotification(String title, String body) async {
    const android = AndroidNotificationDetails(
      'channel_id',
      'Основной',
      importance: Importance.max,
      priority: Priority.high,
    );
    const platform = NotificationDetails(android: android);
    await widget.notificationsPlugin.show(0, title, body, platform);
  }

  Future<void> _sendTestPublicNotification() async {
    const androidDetails = AndroidNotificationDetails(
      'test_channel',
      'Тестовый канал',
      channelDescription: 'Канал для тестового уведомления',
      importance: Importance.max,
      priority: Priority.high,
      visibility: NotificationVisibility.public,
    );
    const notificationDetails = NotificationDetails(android: androidDetails);
    await widget.notificationsPlugin.show(
      999,
      'Тест PUBLIC',
      'Это уведомление должно быть PUBLIC для listener',
      notificationDetails,
    );
    log('Тестовое PUBLIC уведомление отправлено', name: 'NotificationListener');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сохраненные реквизиты')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _requisites.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text(
                  'Список пуст.\nОтсканируйте QR-код для добавления компании.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
              ),
            )
          : ListView.builder(
              itemCount: _requisites.length,
              itemBuilder: (context, i) {
                final details = CompanyDetails.fromMap(_requisites[i]);
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  child: ListTile(
                    title: Text('От: ${details.from}'),
                    subtitle: Text(
                      'Token: ${details.token}',
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _deleteRequisite(
                        _requisites[i][DatabaseHelper.columnId],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton(
            heroTag: 'scanner',
            tooltip: 'Сканировать QR-код',
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (context) =>  ScannerPage()),
              );
              _refreshRequisites();
            },
            child: const Icon(Icons.qr_code_scanner),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'testNotif',
            tooltip: 'Тестовое уведомление',
            onPressed: _sendTestPublicNotification,
            child: const Icon(Icons.notifications_active),
          ),
          const SizedBox(height: 10),
          FloatingActionButton(
            heroTag: 'accessibilityPermission',
            backgroundColor: Colors.teal,
            tooltip: 'Разрешение Спец. возможностей',
            onPressed: _requestAccessibilityPermission,
            child: const Icon(Icons.accessibility_new),
          ),
        ],
      ),
    );
  }
}

class ScannerPage extends StatelessWidget {
  ScannerPage({super.key});

  MobileScannerController controller = MobileScannerController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Сканируйте QR-код')),
      body: MobileScanner(
        controller: controller,
        onDetect: (capture) async {
          final code = capture.barcodes.first.rawValue;
          try {
            await controller.stop(); // <-- important
          } catch (e) {
            // ignore stop errors but log them
            print('Ошибка при остановке контроллера: $e');
          }
          if (code != null) _handleQrCode(context, code);
        },
      ),
    );
  }

  void _handleQrCode(BuildContext context, String code) async {
    try {
      final jsonData = jsonDecode(code);
      if (jsonData is! Map<String, dynamic> ||
          !jsonData.containsKey('from') ||
          !jsonData.containsKey('token') ||
          !jsonData.containsKey('number') ||
          !jsonData.containsKey('url')) {
        throw const FormatException(
          "Некорректный формат QR-кода. Отсутствуют необходимые поля.",
        );
      }

      final row = {
        DatabaseHelper.columnFrom: jsonData['from'],
        DatabaseHelper.columnToken: jsonData['token'],
        DatabaseHelper.columnNumber: jsonData['number'],
        DatabaseHelper.columnUrl: jsonData['url'],
      };
      await DatabaseHelper.instance.insert(row);

      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Реквизит успешно сохранен!')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Ошибка: ${e.toString()}')));
      }
    }
  }
}
