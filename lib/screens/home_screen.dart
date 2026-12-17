import 'package:flutter/material.dart';
import '../models/diamond.dart';
import '../services/api_service.dart';
import 'profile_screen.dart';
import 'history_screen.dart';
import 'transaction_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  final String nama;
  final String email;

  const HomeScreen({super.key, required this.nama, required this.email});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final userIdController = TextEditingController();
  final serverIdController = TextEditingController();
  int? selectedIndex;

  // Daftar diamond diambil dari API (GET /api/diamond)
  List<Diamond> diamonds = [];
  bool loading = true;
  String? error;

  final Color navy = const Color(0xFF0B1224);
  final Color cardColor = const Color(0xFF17233B);
  final Color gold = const Color(0xFFFFC857);

  @override
  void initState() {
    super.initState();
    muatDiamond();
  }

  @override
  void dispose() {
    userIdController.dispose();
    serverIdController.dispose();
    super.dispose();
  }

  Future<void> muatDiamond() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await ApiService().getDiamonds();
      if (!mounted) return;
      setState(() {
        diamonds = data;
        selectedIndex = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => error = pesanDari(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String formatHarga(int harga) {
    return 'Rp ${harga.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    )}';
  }

  Future<void> checkout() async {
    if (userIdController.text.trim().isEmpty ||
        serverIdController.text.trim().isEmpty ||
        selectedIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Isi User ID, Server ID, dan pilih diamond')),
      );
      return;
    }

    final item = diamonds[selectedIndex!];
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Pesanan'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('User ID: ${userIdController.text.trim()}'),
            Text('Server ID: ${serverIdController.text.trim()}'),
            const SizedBox(height: 12),
            Text('${item.jumlahDiamond} Diamond'),
            Text(formatHarga(item.harga)),
            const SizedBox(height: 12),
            const Text('Transaksi akan disimpan dengan status menunggu pembayaran.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Buat Transaksi'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      final result = await ApiService().createTransaction(
        userIdGame: userIdController.text.trim(),
        serverId: serverIdController.text.trim(),
        diamondId: item.id,
      );
      if (!mounted) return;
      final transaksi = Map<String, dynamic>.from(
        (result['transaksi'] is Map ? result['transaksi'] : result) as Map,
      );
      setState(() {
        userIdController.clear();
        serverIdController.clear();
        selectedIndex = null;
      });
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => TransactionDetailScreen(transaksi: transaksi),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(pesanDari(e))),
      );
    }
  }

  Widget sectionTitle(String nomor, String judul) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: gold,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(nomor,
                style: TextStyle(color: navy, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(width: 12),
          Text(
            judul,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget inputField(
      String label, String hint, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        hintText: hint,
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: navy,
        contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // Daftar nominal diamond: loading, error, kosong, atau grid dari API
  Widget daftarDiamond() {
    if (loading) {
      return Container(
        height: 160,
        alignment: Alignment.center,
        child: CircularProgressIndicator(color: gold),
      );
    }

    if (error != null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off, color: Colors.white54, size: 36),
            const SizedBox(height: 10),
            Text(
              error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: muatDiamond,
              style: ElevatedButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: navy,
              ),
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    if (diamonds.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Belum ada paket diamond.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70),
        ),
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: diamonds.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 1.35,
      ),
      itemBuilder: (context, index) {
        final item = diamonds[index];
        final selected = selectedIndex == index;
        return InkWell(
          onTap: () => setState(() => selectedIndex = index),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF253D60) : cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? gold : Colors.white12,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(Icons.diamond, color: gold, size: 28),
                    Icon(
                      selected ? Icons.check_circle : Icons.circle_outlined,
                      color: selected ? gold : Colors.white30,
                      size: 21,
                    ),
                  ],
                ),
                Text(
                  '${item.jumlahDiamond} Diamond',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  formatHarga(item.harga),
                  style: TextStyle(
                    color: gold,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: navy,
      appBar: AppBar(
        backgroundColor: navy,
        elevation: 0,
        title: Row(
          children: [
            Icon(Icons.diamond, color: gold),
            const SizedBox(width: 10),
            const Text(
              'ALVIN STORE',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Riwayat transaksi',
            icon: const Icon(Icons.receipt_long, color: Colors.white, size: 27),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const HistoryScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.account_circle,
              color: Colors.white,
              size: 30,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ProfileScreen(
                    nama: widget.nama,
                    email: widget.email,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: RefreshIndicator(
        color: navy,
        backgroundColor: gold,
        onRefresh: muatDiamond,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Halo, ${widget.nama}!',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              const Text('Mau top up diamond hari ini?',
                  style: TextStyle(color: Colors.white60, fontSize: 14)),
              const SizedBox(height: 22),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF254C92),
                      Color(0xFF142747),
                      Color(0xFF101B31),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF42659D)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: gold,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'GAME POPULER',
                        style: TextStyle(
                          color: navy,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'MOBILE\nLEGENDS',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Bang Bang',
                        style: TextStyle(color: Colors.white70, fontSize: 15)),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Icon(Icons.flash_on, color: gold, size: 18),
                        const SizedBox(width: 5),
                        const Text(
                          'Top Up Mudah & Cepat',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              sectionTitle('1', 'Masukkan Data Akun'),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: inputField('User ID', 'Contoh: 12345678',
                              userIdController),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: inputField(
                              'Server ID', '1234', serverIdController),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: Colors.white54, size: 16),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Cek User ID dan Server ID di profil game MLBB kamu.',
                            style:
                                TextStyle(color: Colors.white54, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              sectionTitle('2', 'Pilih Nominal Diamond'),
              daftarDiamond(),
              const SizedBox(height: 30),
              sectionTitle('3', 'Konfirmasi Pesanan'),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.receipt_long, color: Colors.white70),
                        SizedBox(width: 10),
                        Text(
                          'Ringkasan Pesanan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: Colors.white24, height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Pembayaran',
                            style: TextStyle(color: Colors.white70)),
                        Text(
                          selectedIndex == null
                              ? 'Rp 0'
                              : formatHarga(diamonds[selectedIndex!].harga),
                          style: TextStyle(
                            color: gold,
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: checkout,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: gold,
                          foregroundColor: navy,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.shopping_cart_checkout),
                        label: const Text(
                          'Checkout Sekarang',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),
              const Center(
                child: Text(
                  'ALVIN STORE • Project UTS Pemrograman IV',
                  style: TextStyle(color: Colors.white38, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}