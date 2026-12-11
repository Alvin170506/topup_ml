class Diamond {
  final int id;
  final int jumlahDiamond;
  final int harga;

  Diamond({required this.id, required this.jumlahDiamond, required this.harga});

  factory Diamond.fromJson(Map<String, dynamic> json) => Diamond(
        id: json['id'],
        jumlahDiamond: json['jumlah_diamond'],
        harga: (json['harga'] as num).toInt(),
      );
}