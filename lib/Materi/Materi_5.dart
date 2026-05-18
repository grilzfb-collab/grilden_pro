import 'package:flutter/material.dart';

class Materi_5 extends StatefulWidget {
  @override
  State<Materi_5> createState() => _Materi_5State();
}

class _Materi_5State extends State<Materi_5> {
  ValueNotifier vnIndex = ValueNotifier(0);

  List data0 = [
    ["A", 125230], ["B", 235634], ["C", 546452], ["D", 873562], ["E", 6134648], ["F", 52673634], ["G", 745462524],
  ];

  List data1 = [
    ["AA", 125233260], ["BB", 235634], ["CC", 546452], ["DD", 873562], ["EE", 6134648], ["FF", 52673634], ["GG", 745462524],
  ];

  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return ValueListenableBuilder(
      valueListenable: vnIndex,
      builder: (a, idx, c) {
        return Container(
          color: Colors.purple[100],
          child: Column(
            children: [
              _bagianAtas(),
              _bagianBawah(idx == 0 ? data0 : data1),
            ],
          ),
        );
      },
    );
  }

  _bagianAtas() {
    return Container(
      padding: EdgeInsets.all(8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          InkWell(
            onTap: () {
              vnIndex.value = 0;
            },
            child: Container(
              width: 120,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.blue,
              ),
              child: Center(
                child: Text("Page 0", style: TextStyle(color: Colors.white)),
              ),
            ),
          ),
          InkWell(
            onTap: () {
              vnIndex.value = 1;
            },
            child: Container(
              width: 120,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey,
              ),
              child: Center(
                child: Text("Page 1", style: TextStyle(color: Colors.white)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  _bagianBawah(List data) {
    return Expanded(
      child: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Column(
          children: [
            for (List xyz in data)
              Container(
                width: 300,
                height: 100,
                margin: EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  color: Colors.purple[200],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(
                      width: 100,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.purple,
                      ),
                      child: Center(
                        child: Text(
                          xyz[0].toString(),
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    Container(
                      width: 100,
                      height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.purple,
                      ),
                      child: Center(
                        child: Text(
                          xyz[1].toString(),
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    // TODO: implement initState
    _init();
    super.initState();
  }

  _init() {}
}