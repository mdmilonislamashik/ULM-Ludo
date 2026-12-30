import 'package:flutter/material.dart';
import '../services/guest_data_service.dart';

class CustomizationStudioScreen extends StatefulWidget {
  const CustomizationStudioScreen({super.key});
  @override
  State<CustomizationStudioScreen> createState() => _CustomizationStudioScreenState();
}
class _CustomizationStudioScreenState extends State<CustomizationStudioScreen> {
  static const categories = ['বোর্ড কালার','অ্যানিমেটেড ব্যাকগ্রাউন্ড','ঘুঁটির স্টাইল','পাশার স্টাইল','সাধারণ ঘরের আইকন','সেফ ঘরের আইকন','বোর্ড সাজসজ্জা'];
  static const emojis = ['🌸','🌼','🌺','🌻','🌷','💮','🪷','🍀','🌿','🍁','🍄','⭐','✨','💎','🔷','🔶','❤️','💜','💙','💚','🧡','💛','🔥','⚡','☀️','🌙','🪐','🌈','🦋','🐞','🐝','🐚','🪸','🍃','🌟','🎯','🎀','🧿','🏵️','❄️'];
  static const palettes = [
    [Color(0xFFE9EEF8),Color(0xFFDDEBFF),Color(0xFFFFE3E8),Color(0xFFE1F7EA)],
    [Color(0xFFFFE8B5),Color(0xFFFFD4C8),Color(0xFFE9D9FF),Color(0xFFD7F5F0)],
    [Color(0xFF17233F),Color(0xFF263B5D),Color(0xFF4C3D76),Color(0xFF245C59)],
    [Color(0xFFF6D7E8),Color(0xFFD8E8FF),Color(0xFFE0F3D6),Color(0xFFFFE8C9)],
    [Color(0xFFB8D8FF),Color(0xFFFFC7D2),Color(0xFFFFE8A8),Color(0xFFBDEBD5)],
    [Color(0xFF222A68),Color(0xFF5A3B8C),Color(0xFF176B70),Color(0xFF8A493D)],
    [Color(0xFFE8E0D2),Color(0xFFD9E7E0),Color(0xFFE6D9EF),Color(0xFFF1D9D2)],
    [Color(0xFFDAF3FF),Color(0xFFFFE0ED),Color(0xFFE8E2FF),Color(0xFFE1F5D9)],
    [Color(0xFF394B59),Color(0xFF52616B),Color(0xFF8A6D8F),Color(0xFF557C70)],
    [Color(0xFFFFE0A3),Color(0xFFFFC1A8),Color(0xFFC8E8FF),Color(0xFFD5F0C8)],
    [Color(0xFF1D3557),Color(0xFF457B9D),Color(0xFFE63946),Color(0xFFF1FAEE)],
    [Color(0xFFE6CCFF),Color(0xFFCDEBFF),Color(0xFFFFD6E0),Color(0xFFFFF0C2)],
  ];
  int category=0, selected=0; bool loading=true;
  Map<String,dynamic> settings={};
  String get key => 'c$category';
  int get count => category==4?160:category==5?140:category==6?120:120;
  List<Color> paletteFor(int i) { final hue=(i*3.0)%360; return [HSLColor.fromAHSL(1,hue,0.48,0.88).toColor(),HSLColor.fromAHSL(1,(hue+42)%360,0.55,0.78).toColor(),HSLColor.fromAHSL(1,(hue+180)%360,0.42,0.84).toColor(),HSLColor.fromAHSL(1,(hue+260)%360,0.50,0.76).toColor()]; }
  String emojiFor(int i) => '${emojis[i%emojis.length]}${emojis[(i~/emojis.length+7)%emojis.length]}';
  String label(int i) => switch(category){0=>'কালার থিম ${i+1}',1=>'মোশন ব্যাকগ্রাউন্ড ${i+1}',2=>'3D ঘুঁটি ${i+1}',3=>'3D পাশা ${i+1}',4=>'আইকন ${i+1}',5=>'সেফ আইকন ${i+1}',_=>'বোর্ড আর্ট ${i+1}'};
  @override void initState(){super.initState();load();}
  Future<void> load() async {final v=await GuestDataService.loadCustomization();if(!mounted)return;setState((){settings=v;selected=(v[key] as int?)??0;loading=false;});}
  Future<void> choose(int i) async {setState((){selected=i;settings[key]=i;});await GuestDataService.saveCustomization(settings);}
  @override Widget build(BuildContext context){
    final palette=paletteFor(selected);
    return Scaffold(backgroundColor:const Color(0xFF0D1026),appBar:AppBar(title:const Text('ULM Ludo Customization Studio',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800)),backgroundColor:const Color(0xFF17183B),foregroundColor:Colors.white),
      body:loading?const Center(child:CircularProgressIndicator()):Column(children:[
        Container(margin:const EdgeInsets.all(12),padding:const EdgeInsets.all(14),decoration:BoxDecoration(borderRadius:BorderRadius.circular(20),gradient:LinearGradient(colors:category==1?[palette[0],palette[2],palette[1]]:[const Color(0xFF282451),const Color(0xFF171B3B)]),border:Border.all(color:Colors.white24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('লাইভ প্রিভিউ',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),const SizedBox(height:10),
          Center(child:Container(width:190,height:112,decoration:BoxDecoration(borderRadius:BorderRadius.circular(16),gradient:LinearGradient(colors:palette),boxShadow:[BoxShadow(color:palette[1].withOpacity(.5),blurRadius:18)]),child:Center(child:Text(category==4||category==5?emojiFor(selected):category==0?'🎨':category==1?'🌌':category==2?'🔴':category==3?'🎲':'✨',style:const TextStyle(fontSize:38,fontWeight:FontWeight.w900,color:Colors.white))))),
          const SizedBox(height:8),Text('${label(selected)} • ${selected+1}/$count',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700)),
        ])),
        SizedBox(height:48,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),itemCount:categories.length,separatorBuilder:(_,__)=>const SizedBox(width:7),itemBuilder:(context,i)=>ChoiceChip(label:Text(categories[i]),selected:category==i,onSelected:(_){setState((){category=i;selected=(settings['c$i'] as int?)??0;});},selectedColor:const Color(0xFF7960D9),backgroundColor:const Color(0xFF252748),labelStyle:TextStyle(color:category==i?Colors.white:const Color(0xFFD5D2EA))))),
        Padding(padding:const EdgeInsets.fromLTRB(14,10,14,4),child:Row(children:[Expanded(child:Text('$countটি ডিজাইন • পছন্দ করে Apply করুন',style:const TextStyle(color:Color(0xFFBDB9D9),fontSize:12))),Text('নির্বাচিত: ${selected+1}',style:const TextStyle(color:Color(0xFFFFD77A),fontWeight:FontWeight.w700))])),
        Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),itemCount:count,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:4,crossAxisSpacing:9,mainAxisSpacing:9,childAspectRatio:.9),itemBuilder:(context,i){final chosen=i==selected;final p=paletteFor(i);return InkWell(onTap:()=>choose(i),borderRadius:BorderRadius.circular(13),child:Container(decoration:BoxDecoration(color:const Color(0xFF202344),borderRadius:BorderRadius.circular(13),border:Border.all(color:chosen?const Color(0xFFFFD66E):Colors.white12,width:chosen?2:1)),child:Column(children:[Expanded(child:Container(margin:const EdgeInsets.all(6),width:double.infinity,decoration:BoxDecoration(borderRadius:BorderRadius.circular(9),gradient:LinearGradient(colors:p)),child:Center(child:Text(category==4||category==5?emojiFor(i):category==0?'🎨':category==1?'🌌':category==2?'🔴':category==3?'🎲':'✨',style:const TextStyle(fontSize:24))))),Padding(padding:const EdgeInsets.only(bottom:6),child:Text('${i+1}',style:TextStyle(color:chosen?const Color(0xFFFFD66E):Colors.white,fontWeight:FontWeight.w800)))])));})),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,12),child:SizedBox(width:double.infinity,height:48,child:ElevatedButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.check_circle_outline),label:const Text('সেভ করে ফিরে যান'),style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF7959E8),foregroundColor:Colors.white))))
      ]));
  }
}
