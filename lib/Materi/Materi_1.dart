import 'package:flutter/material.dart';

class Materi_1 extends StatelessWidget{
  double devH=0, devW=0;
  @override
  Widget build(BuildContext context) {
    devW=MediaQuery.of(context).size.width;
    devH=MediaQuery.of(context).size.height;
    return Container(width: devW,height: devH,color: Colors.amber, child: Column(children: [
      Container(width: devW,height: devH*.4,color: Colors.green,
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
        Container(child: Text("A1"),color: Colors.white38,),
        Container(child: Text("A2"),color: Colors.purple,padding:EdgeInsets.all(10),),
        Expanded(child: Center(child: Container(child: Text("A3",),color: Colors.blueAccent,))),
        ],)),
      Container(width: devW,height: devH*.4,color: Colors.blue,margin: EdgeInsets.all(10),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Container(child: Text("81"),decoration: BoxDecoration(borderRadius: BorderRadius.circular(3),color: Colors.white),),
          Text("B2",style: TextStyle(color: Colors.white,fontSize: 25),),
          Container(child: Text("B3"),color: Colors.purple,),
          Container(child: Text("B4"),color: Colors.purple,),
        ],),)
    ],),);
  }

}
