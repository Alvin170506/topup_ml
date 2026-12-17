import 'package:flutter/material.dart';
import '../services/api_service.dart';

class TransactionDetailScreen extends StatefulWidget {
  final Map<String, dynamic> transaksi;

  const TransactionDetailScreen({super.key, required this.transaksi});

  @override
  State<TransactionDetailScreen> createState() => _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late Map<String, dynamic> transaksi;
  bool _processingPayment = false;

  @override
  void initState() {
    super.initState();
    transaksi = Map<String, dynamic>.from(widget.transaksi);
  }

  static const navy = Color(0xFF0B1224);
  static const cardColor = Color(0xFF17233B);
  static const gold = Color(0xFFFFC857);

  String rupiah(dynamic value) {
    final amount = value is num ? value.toInt() : int.tryParse('$value') ?? 0;
    return 'Rp ${amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    )}';
  }

  Future<void> _bayarSimulasi() async {
    final transaksiId = int.tryParse('${transaksi['id'] ?? ''}');
    if (transaksiId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID transaksi tidak valid.')),
      );
      return;
    }

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pembayaran'),
        content: const Text(
          'Lanjutkan simulasi pembayaran? Tidak ada uang sungguhan yang ditransfer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Ya, Bayar'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => _processingPayment = true);
    try {
      final updated = await ApiService().confirmSimulationPayment(transaksiId);
      if (!mounted) return;
      setState(() {
        transaksi = Map<String, dynamic>.from(updated);
        _processingPayment = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Simulasi pembayaran berhasil dikonfirmasi.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _processingPayment = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanDari(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final details = (transaksi['detail_transaksi'] as List?) ?? const [];
    final paymentsRaw = transaksi['pembayaran'];
    final payments = paymentsRaw is List
        ? paymentsRaw
        : paymentsRaw is Map
            ? [paymentsRaw]
            : const [];
    final paymentStatus = payments.isNotEmpty && payments.first is Map
        ? (payments.first as Map)['status_pembayaran']?.toString() ?? 'menunggu'
        : 'menunggu';
    final date = DateTime.tryParse('${transaksi['tanggal_transaksi'] ?? ''}');
    final dateText = date == null
        ? '-'
        : '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/'
            '${date.year} ${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}';

    return Scaffold(
      backgroundColor: navy,
      appBar: AppBar(
        title: const Text('Detail Transaksi'),
        backgroundColor: navy,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF254C92), Color(0xFF142747), Color(0xFF101B31)],
                ),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFF42659D)),
              ),
              child: Column(
                children: [
                  const Icon(Icons.check_circle, color: gold, size: 48),
                  const SizedBox(height: 12),
                  const Text('Transaksi berhasil dibuat',
                      style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text('Transaksi #${transaksi['id'] ?? '-'}',
                      style: const TextStyle(color: Colors.white70, fontSize: 15)),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(color: gold, borderRadius: BorderRadius.circular(20)),
                    child: Text('Pembayaran: $paymentStatus',
                        style: const TextStyle(color: navy, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _section('Informasi Pesanan', [
              _row('Tanggal transaksi', dateText),
              _row('Status transaksi', '${transaksi['status_transaksi'] ?? 'pending'}'),
              _row('User ID', '${transaksi['user_id_game'] ?? '-'}'),
              _row('Server ID', '${transaksi['server_id'] ?? '-'}'),
            ]),
            const SizedBox(height: 14),
            _section('Detail Diamond', [
              if (details.isEmpty)
                _row('Paket diamond', 'Data detail tidak tersedia')
              else
                ...details.map((raw) {
                  final item = Map<String, dynamic>.from(raw as Map);
                  final diamondRaw = item['diamond'];
                  final diamond = diamondRaw is Map
                      ? Map<String, dynamic>.from(diamondRaw)
                      : <String, dynamic>{};
                  return _row(
                    '${diamond['jumlah_diamond'] ?? '-'} Diamond x ${item['jumlah'] ?? 1}',
                    rupiah(item['subtotal']),
                  );
                }),
              const Divider(color: Colors.white24, height: 24),
              _row('Total pembayaran', rupiah(transaksi['total_harga']), highlight: true),
            ]),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, color: gold),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      paymentStatus.toLowerCase() == 'berhasil'
                          ? 'Pembayaran simulasi berhasil dikonfirmasi. Transaksi sudah berstatus dibayar.'
                          : 'Ini hanya simulasi untuk demonstrasi. Tidak ada uang sungguhan yang ditransfer.',
                      style: const TextStyle(color: Colors.white70, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (paymentStatus.toLowerCase() != 'berhasil')
              ElevatedButton.icon(
                onPressed: _processingPayment ? null : _bayarSimulasi,
                icon: _processingPayment
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: navy),
                      )
                    : const Icon(Icons.payments_outlined),
                label: Text(_processingPayment ? 'Memproses...' : 'Bayar Sekarang (Simulasi)'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: gold,
                  foregroundColor: navy,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            const SizedBox(height: 22),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: navy,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Kembali ke Beranda', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title, List<Widget> children) => Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(color: gold, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...children,
        ]),
      );

  Widget _row(String label, String value, {bool highlight = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Expanded(child: Text(label, style: const TextStyle(color: Colors.white70))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end,
                style: TextStyle(color: highlight ? gold : Colors.white, fontWeight: FontWeight.bold)),
          ),
        ]),
      );
}
