// import 'package:flutter/material.dart';
//
// class Materi_3 extends StatefulWidget{
//   @override
//   State<Materi_3> createState() => _Materi_3State();
// }
//
// class _Materi_3State extends State<Materi_3> {
//   ValueNotifier vnStatus=ValueNotifier("Loading");
//   String txt1="B1",txt2="B2",txt3="B3";
//   Color bg=Colors.blue;
//   double bRound=2;
//   @override
//   void initState() {
//     // TODO: implement initState
//     _init();
//     super.initState();
//   }
//   @override
//   Widget build(BuildContext context) {
//     // TODO: implement build
//     return  ValueListenableBuilder(valueListenable: vnStatus, builder: (a,status,c){
//       if(status=="READY") {
//         return Container(
//           child: Column(children: [
//             _tombolGanti(),
//             _animText(txt1, bg),
//             _animText(txt2, bg),
//             _animText(txt3, bg),
//           ],),);
//       }else{
//         return _loading(status);
//       }
//     });
//
//   }
//   _loading(String status){
//     return Container();
//   }
//
//   _tombolGanti(){
//     return Container();
//   }
//   _animText(String txt, Color clr){
//     return AnimatedContainer(padding: EdgeInsets.all(2*bRound),margin: EdgeInsets.all(5)
//       duration: Duration(seconds: 1)
//       decoration: BoxDecoration(color: clr,borderRadius: BorderRadius.circular(bRound),color: bg),
//       child: Text(txt,style: TextStyle(color:Colors.white),),);
//   }
//     );
//   }
//   _init()async{
//     await Future.delayed(Duration(seconds:1),(){vnStatus.value="Reading Data ";});
//     await Future.delayed(Duration(seconds:1),(){vnStatus.value="READY";});
//   }
// }