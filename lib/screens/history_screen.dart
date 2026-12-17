import 'package:flutter/material.dart';
import '../services/api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  static const navy = Color(0xFF0B1224);
  static const cardColor = Color(0xFF17233B);
  static const gold = Color(0xFFFFC857);

  bool loading = true;
  String? error;
  List<Map<String, dynamic>> rows = [];

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  String rupiah(dynamic value) {
    final n = (value as num?)?.toInt() ?? 0;
    return 'Rp ${n.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    )}';
  }

  Future<void> loadHistory() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await ApiService().getTransactionHistory();
      if (!mounted) return;
      setState(() => rows = result);
    } catch (e) {
      if (!mounted) return;
      setState(() => error = pesanDari(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      appBar: AppBar(
        title: const Text('Riwayat Transaksi'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: loadHistory,
        color: navy,
        backgroundColor: gold,
        child: loading
            ? const Center(child: CircularProgressIndicator(color: gold))
            : error != null
                ? ListView(children: [
                    const SizedBox(height: 100),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(error!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70)),
                      ),
                    ),
                    Center(
                      child: ElevatedButton(
                        onPressed: loadHistory,
                        child: const Text('Coba lagi'),
                      ),
                    ),
                  ])
                : rows.isEmpty
                    ? ListView(children: const [
                        SizedBox(height: 130),
                        Icon(Icons.receipt_long,
                            color: Colors.white38, size: 55),
                        SizedBox(height: 12),
                        Center(
                          child: Text('Belum ada transaksi.',
                              style: TextStyle(color: Colors.white70)),
                        ),
                      ])
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: rows.length,
                        itemBuilder: (context, index) {
                          final trx = Map<String, dynamic>.from(
                              rows[index]['transaksi'] as Map);
                          final details = (trx['detail_transaksi'] as List?) ?? [];
                          final payments = (trx['pembayaran'] as List?) ?? [];
                          final paymentStatus = payments.isEmpty
                              ? 'belum tercatat'
                              : payments.first['status_pembayaran'].toString();
                          final date = DateTime.tryParse(
                              trx['tanggal_transaksi'].toString());
                          final dateText = date == null
                              ? '-'
                              : '${date.day.toString().padLeft(2, '0')}/'
                                  '${date.month.toString().padLeft(2, '0')}/'
                                  '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
                                  '${date.minute.toString().padLeft(2, '0')}';

                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: cardColor,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Transaksi #${trx['id']}',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold)),
                                    Text(trx['status_transaksi'].toString(),
                                        style: const TextStyle(
                                            color: gold,
                                            fontWeight: FontWeight.w600)),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(dateText,
                                    style: const TextStyle(
                                        color: Colors.white54, fontSize: 12)),
                                const Divider(color: Colors.white12),
                                Text(
                                  'User ID: ${trx['user_id_game']}  •  Server: ${trx['server_id']}',
                                  style: const TextStyle(color: Colors.white70),
                                ),
                                const SizedBox(height: 8),
                                ...details.map((item) {
                                  final d = Map<String, dynamic>.from(item);
                                  final diamond =
                                      Map<String, dynamic>.from(d['diamond']);
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 3),
                                    child: Text(
                                      '${diamond['jumlah_diamond']} Diamond x ${d['jumlah']}',
                                      style: const TextStyle(
                                          color: Colors.white70),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Pembayaran: $paymentStatus',
                                        style: const TextStyle(
                                            color: Colors.white60)),
                                    Text(rupiah(trx['total_harga']),
                                        style: const TextStyle(
                                            color: gold,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}
