import 'package:flutter/material.dart';

class Materi_4 extends StatefulWidget{
  @override
  State<Materi_4> createState() => _Materi_4State();
}

class _Materi_4State extends State<Materi_4> {
  List data=[["Flazen","100"],["Timmy","69"],["Ruth","67"],["Russel","80"],["Davon","10"],["Mervin","90"]];
  List data1=[ ["nama","nilai"], ["nama","nilai"] ];
  @override
  Widget build(BuildContext context) {
    // TODO: implement build
    return Container(child: Column(children: [
      for(List dtSiswa in data)_row(dtSiswa),
    ],));
  }
  _row(dataSiswa){
    return Container(width: 400,height: 100, child: Row(children: [
      Text(dataSiswa[0]),
      Text(dataSiswa[1]),
    ],),);
  }
}