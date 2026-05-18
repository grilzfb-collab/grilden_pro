import 'package:flutter/material.dart';

class Materi_quiz extends StatefulWidget {
  @override
  State<Materi_quiz> createState() => _Materi_5State();
}

class _Materi_5State extends State<Materi_quiz> {
  ValueNotifier vnIndex = ValueNotifier(0);

  List data0 = [["A",125230],["B",235634],["C",546452],["D",873562],["E",6134648],["F",52673634],["G",745462524]];
  List data1 = [["AA",125233260],["BB",235634],["CC",546452],["DD",873562],["EE",6134648],["FF",52673634],["GG",745462524]];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: vnIndex, builder: (a, idx, c) {
        return Container(color: Colors.purple[100],
          padding: EdgeInsets.all(8),
          child: Column(children: [_bagianAtas(), _bagianBawah(idx == 0 ? data0 : data1)]),
        );
      },
    );
  }

  _bagianAtas() {
    return Container(
      margin: EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _tombol("Page 0", Colors.blue, 0),
        _tombol("Page 1", Colors.grey, 1),
      ]),
    );
  }

  _tombol(String txt, Color clr, int index) {
    return InkWell(
      onTap: () => vnIndex.value = index,
      child: Container(
        width: 120, height: 40,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: clr),
        child: Center(child: Text(txt, style: TextStyle(color: Colors.white))),
      ),
    );
  }

  _bagianBawah(List data) {
    return Container(
      width: 320, height: 400,
      decoration: BoxDecoration(color: Colors.purple[50], borderRadius: BorderRadius.circular(8)),
      child: SingleChildScrollView(
        child: Column(children: [
          for (List xyz in data)
            _baris(xyz[0].toString(), xyz[1].toString())
        ]),
      ),
    );
  }

  _baris(String a, String b) {
    return Container(
      width: 300, height: 70, margin: EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Colors.purple[200], borderRadius: BorderRadius.circular(8)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        _kotak(a), _kotak(b)
      ]),
    );
  }

  _kotak(String isi) {
    return Container(
      width: 100, height: 40,
      decoration: BoxDecoration(color: Colors.purple, borderRadius: BorderRadius.circular(8)),
      child: Center(child: Text(isi, style: TextStyle(color: Colors.white))),
    );
  }

  @override
  void initState() { _init(); super.initState(); }
  _init() {}
}