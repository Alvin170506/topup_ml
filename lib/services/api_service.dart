import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../models/diamond.dart';

class ApiService {
  static const _headersJson = {'Content-Type': 'application/json'};

  // Mengambil pesan error dari balasan server, kalau ada
  String _pesanError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map) {
        final msg = body['message'] ?? body['error'];
        if (msg is String) return msg;
        if (msg is Map && msg['message'] is String) return msg['message'];
      }
    } catch (_) {}
    return 'Terjadi kesalahan (${res.statusCode})';
  }

  Future<String?> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<void> register(String nama, String email, String password) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/register'),
      headers: _headersJson,
      body: jsonEncode({'nama': nama, 'email': email, 'password': password}),
    );
    if (res.statusCode != 201) throw Exception(_pesanError(res));
  }

  Future<void> login(String email, String password) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/login'),
      headers: _headersJson,
      body: jsonEncode({'email': email, 'password': password}),
    );
    if (res.statusCode != 200) throw Exception(_pesanError(res));

    final body = jsonDecode(res.body);
    final data = (body is Map && body['data'] is Map) ? body['data'] : body;
    final token = data['token'];
    if (token == null) throw Exception('Token tidak ditemukan di balasan server');

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
  }

  Future<Map<String, dynamic>> getProfile() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/profile'),
      headers: {'Authorization': 'Bearer ${await _token()}'},
    );
    if (res.statusCode != 200) throw Exception(_pesanError(res));

    final body = jsonDecode(res.body);
    final data = (body is Map && body['data'] is Map) ? body['data'] : body;
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> createTransaction({
    required String userIdGame,
    required String serverId,
    required int diamondId,
    int jumlah = 1,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/transaksi'),
      headers: {
        ..._headersJson,
        'Authorization': 'Bearer ${await _token()}',
      },
      body: jsonEncode({
        'user_id_game': userIdGame,
        'server_id': serverId,
        'diamond_id': diamondId,
        'jumlah': jumlah,
      }),
    );
    if (res.statusCode != 201) throw Exception(_pesanError(res));
    final body = jsonDecode(res.body);
    final data = (body is Map && body['data'] is Map) ? body['data'] : body;
    return Map<String, dynamic>.from(data);
  }


  Future<Map<String, dynamic>> confirmSimulationPayment(int transaksiId) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/transaksi/$transaksiId/bayar-simulasi'),
      headers: {
        ..._headersJson,
        'Authorization': 'Bearer ${await _token()}',
      },
    );
    if (res.statusCode != 200) throw Exception(_pesanError(res));

    final body = jsonDecode(res.body);
    final data = (body is Map && body['data'] is Map) ? body['data'] : body;
    final transaksi = data is Map && data['transaksi'] is Map
        ? data['transaksi']
        : data;
    return Map<String, dynamic>.from(transaksi as Map);
  }

  Future<List<Map<String, dynamic>>> getTransactionHistory() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/riwayat'),
      headers: {'Authorization': 'Bearer ${await _token()}'},
    );
    if (res.statusCode != 200) throw Exception(_pesanError(res));
    final body = jsonDecode(res.body);
    final data = (body is Map && body['data'] is List) ? body['data'] : body;
    return (data as List)
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
  }

  Future<List<Diamond>> getDiamonds() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/diamond?limit=50'),
      headers: {'Authorization': 'Bearer ${await _token()}'},
    );
    if (res.statusCode != 200) throw Exception(_pesanError(res));

    final list = jsonDecode(res.body)['data'] as List;
    return list.map((e) => Diamond.fromJson(e)).toList();
  }
}

// Mengubah error apa pun menjadi pesan yang enak dibaca
String pesanDari(Object e) {
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('Connection refused')) {
    return 'Tidak bisa terhubung ke server. Cek koneksi dan server API.';
  }
  return s.replaceFirst('Exception: ', '');
}