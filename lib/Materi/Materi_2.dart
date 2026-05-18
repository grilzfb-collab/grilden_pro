// ///Image, Icon, Inkwell, Subwidget
// import 'package:flutter/material.dart';
// class Materi_2 extends StatelessWidget{
//   List images =['',
//     ''];
//   ValueNotifier vnImage=ValueNotifier(0);
//   @override
//   Widget build(BuildContext context) {
//     return Container(color: Colors.blueAccent,
//         child: Column(crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               ValueListenableBuilder(
//                   valueListenable: vnImage, builder: (context, idx, child) {
//                 return AnimatedContainer(duration: Duration(milliseconds: 1000),
//                     curve: Curves.easeIn,
//                     width: 400,
//                     height: 400
//                     decoration
//                         : BoxDecoration(borderRadius: BorderRadius.circular(idx
//                     ==1?80:20),
//                 color: idx==1?Colors.blueAccent:Colors.green,),
//                 child: Center(child: Image.network(images[idx],width:400,height:400,))
//                 );
//               })
//               InkWell(
//                   onTap: () {
//                     if (vnImage.value + 1 < images.length) {
//                       vnImage.value++;
//                     } else {
//                       vnImage.value = 0;
//                     }
//                   },
//                   child: Container(padding: EdgeInsets.all(10),
//                       decoration: BoxDecoration(color: Colors.white,
//                           borderRadius: BorderRadius.circular(10)),
//                       child: Icon(Icons.ac_unit, color: Colors.red, size: 50,))
//               )
//               Container(child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center, children: [
//                 for(int i = 0; i < images.length; i++)_imageButton(i, images[1])
//               ],),),
//             ]
//         ));
//   }
//   _imageButton(int idx, var img){
//     return InkWell(
//         onTap:(){
//           vnImage.value=idx;
//         }
//         child: Container(width:120,height:120,child:Center(child: Image.network(img,width:100,height:100,))),
