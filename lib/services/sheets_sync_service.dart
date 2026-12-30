import 'dart:convert';
import 'package:http/http.dart' as http;
import 'database_helper.dart';

class SyncResult {
  final bool ok;
  final String message;

  const SyncResult(this.ok, this.message);
}

class SheetsSyncService {
  SheetsSyncService._();
  static final SheetsSyncService instance = SheetsSyncService._();

  Future<Map<String, dynamic>> _postAppsScript(
    String url,
    Map<String, dynamic> body,
  ) async {
    final uri = Uri.parse(url.trim());
    final client = http.Client();
    try {
      final request = http.Request('POST', uri)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(body)
        ..followRedirects = false;

      final streamed = await client.send(request).timeout(const Duration(seconds: 25));
      http.Response response = await http.Response.fromStream(streamed);

      if (response.statusCode == 302 || response.statusCode == 301 || response.statusCode == 303) {
        final loc = response.headers['location'];
        if (loc != null && loc.isNotEmpty) {
          response = await client.get(Uri.parse(loc)).timeout(const Duration(seconds: 25));
        }
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) return decoded;
        throw Exception('Google Sheet မှ ပြန်လာသော ဒေတာပုံစံ မမှန်ကန်ပါ');
      }
      throw Exception('HTTP ${response.statusCode}');
    } finally {
      client.close();
    }
  }

  Future<SyncResult> syncTwoWay(String url) async {
    if (url.trim().isEmpty) {
      return const SyncResult(false, 'Google Apps Script URL မထည့်ရသေးပါ');
    }
    try {
      final localData = await DatabaseHelper.instance.exportAll(includeDeleted: true);
      final resp = await _postAppsScript(url, {
        'action': 'sync',
        'categories': localData['categories'],
        'sermons': localData['sermons'],
        'schedules': localData['schedules'],
      });
      if (resp['ok'] != true) {
        return SyncResult(false, (resp['error'] ?? 'Sync မအောင်မြင်ပါ').toString());
      }
      await DatabaseHelper.instance.mergeFromPayload(resp);
      return const SyncResult(true, 'Google Sheets နှင့် နှစ်ဖက် Sync အောင်မြင်ပါပြီ');
    } catch (e) {
      return SyncResult(false, 'Sync မအောင်မြင်ပါ - $e');
    }
  }

  Future<SyncResult> pushToSheet(String url) async {
    if (url.trim().isEmpty) {
      return const SyncResult(false, 'Google Apps Script URL မထည့်ရသေးပါ');
    }
    try {
      final localData = await DatabaseHelper.instance.exportAll(includeDeleted: true);
      final resp = await _postAppsScript(url, {
        'action': 'push',
        'categories': localData['categories'],
        'sermons': localData['sermons'],
        'schedules': localData['schedules'],
      });
      if (resp['ok'] != true) {
        return SyncResult(false, (resp['error'] ?? 'Sheet သို့ တင်မရပါ').toString());
      }
      return const SyncResult(true, 'ဖုန်းထဲက ဒေတာများကို Google Sheet သို့ တင်ပြီးပါပြီ');
    } catch (e) {
      return SyncResult(false, 'Sheet သို့ တင်မရပါ - $e');
    }
  }

  Future<SyncResult> pullFromSheet(String url) async {
    if (url.trim().isEmpty) {
      return const SyncResult(false, 'Google Apps Script URL မထည့်ရသေးပါ');
    }
    try {
      final resp = await _postAppsScript(url, {'action': 'pull'});
      if (resp['ok'] != true) {
        return SyncResult(false, (resp['error'] ?? 'Sheet မှ ပြန်ယူမရပါ').toString());
      }
      await DatabaseHelper.instance.mergeFromPayload(resp);
      return const SyncResult(true, 'Google Sheet မှ ဒေသနာများကို ဖုန်းထဲသို့ ပြန်ယူပြီးပါပြီ');
    } catch (e) {
      return SyncResult(false, 'Sheet မှ ပြန်ယူမရပါ - $e');
    }
  }
}
