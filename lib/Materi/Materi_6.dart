import 'package:flutter/material.dart';

class Materi6 extends StatefulWidget {
  const Materi6({Key? key}) : super(key: key);

  @override
  State<Materi6> createState() => _Materi6State();
}

class _Materi6State extends State<Materi6> {
  int page = 0;

  String selectedGame = "";
  String userId = "";
  String server = "";
  String nominal = "";
  String payment = "";

  void nextPage() {
    if (page < 9) {
      setState(() {
        page++;
      });
    }
  }

  void prevPage() {
    if (page > 0) {
      setState(() {
        page--;
      });
    }
  }

  void goHome() {
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  Widget pageContent() {
    switch (page) {

    // PAGE 1 – PILIH GAME
      case 0:
        return Column(
          children: [
            const Text(
              "Pilih Game",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            gameButton("Mobile Legends"),
            gameButton("Free Fire"),
            gameButton("PUBG Mobile"),
            gameButton("Genshin Impact"),
          ],
        );

    // PAGE 2 – ISI DATA
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Game: $selectedGame"),
            const SizedBox(height: 20),
            TextField(
              decoration: const InputDecoration(labelText: "User ID"),
              onChanged: (value) => userId = value,
            ),
            TextField(
              decoration: const InputDecoration(labelText: "Server"),
              onChanged: (value) => server = value,
            ),
          ],
        );

    // PAGE 3 – PILIH NOMINAL
      case 2:
        return Column(
          children: [
            const Text("Pilih Nominal"),
            nominalButton("50 Diamond"),
            nominalButton("100 Diamond"),
            nominalButton("250 Diamond"),
          ],
        );

    // PAGE 4 – METODE PEMBAYARAN
      case 3:
        return Column(
          children: [
            const Text("Metode Pembayaran"),
            paymentButton("Dana"),
            paymentButton("OVO"),
            paymentButton("Gopay"),
          ],
        );

    // PAGE 5 – RINGKASAN
      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Ringkasan Transaksi",
                style: TextStyle(fontSize: 20)),
            const SizedBox(height: 10),
            Text("Game: $selectedGame"),
            Text("User ID: $userId"),
            Text("Server: $server"),
            Text("Nominal: $nominal"),
            Text("Pembayaran: $payment"),
          ],
        );

    // PAGE 6 – KONFIRMASI
      case 5:
        return const Center(
          child: Text(
            "Apakah data sudah benar?\nKlik Berikutnya untuk konfirmasi",
            textAlign: TextAlign.center,
          ),
        );

    // PAGE 7 – PROSES
      case 6:
        return const Center(
          child: CircularProgressIndicator(),
        );

    // PAGE 8 – BERHASIL
      case 7:
        return const Center(
          child: Text(
            "Transaksi Berhasil 🎉",
            style: TextStyle(fontSize: 22),
          ),
        );

    // PAGE 9 – RIWAYAT
      case 8:
        return Column(
          children: [
            const Text("Riwayat Transaksi"),
            const SizedBox(height: 10),
            Text("$selectedGame - $nominal"),
          ],
        );

    // PAGE 10 – SELESAI
      case 9:
        return const Center(
          child: Text(
            "Terima kasih telah menggunakan aplikasi top up sederhana ini",
            textAlign: TextAlign.center,
          ),
        );

      default:
        return const SizedBox();
    }
  }

  Widget gameButton(String game) {
    return ElevatedButton(
      onPressed: () {
        selectedGame = game;
        nextPage();
      },
      child: Text(game),
    );
  }

  Widget nominalButton(String value) {
    return ElevatedButton(
      onPressed: () {
        nominal = value;
        nextPage();
      },
      child: Text(value),
    );
  }

  Widget paymentButton(String value) {
    return ElevatedButton(
      onPressed: () {
        payment = value;
        nextPage();
      },
      child: Text(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Materi 6 - Page ${page + 1}/10"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: pageContent(),
      ),
      bottomNavigationBar: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          TextButton(onPressed: prevPage, child: const Text("Kembali")),
          TextButton(onPressed: goHome, child: const Text("Home")),
          TextButton(onPressed: nextPage, child: const Text("Berikutnya")),
        ],
      ),
    );
  }
}