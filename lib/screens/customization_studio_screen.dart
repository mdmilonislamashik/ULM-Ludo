import 'package:flutter/material.dart';
import '../services/guest_data_service.dart';

class CustomizationStudioScreen extends StatefulWidget {
  const CustomizationStudioScreen({super.key});
  @override
  State<CustomizationStudioScreen> createState() => _CustomizationStudioScreenState();
}

class _CustomizationStudioScreenState extends State<CustomizationStudioScreen> with SingleTickerProviderStateMixin {
  static const categories = ['বোর্ড ডিজাইন','অ্যানিমেটেড ব্যাকগ্রাউন্ড','ঘুঁটির স্টাইল','পাশার স্টাইল','সাধারণ ঘরের আইকন','সেফ ঘরের আইকন','বোর্ড সাজসজ্জা'];
  static const counts = [20,10,20,20,20,20,20];
  static const iconSets = [
    Icons.local_florist_rounded, Icons.star_rounded, Icons.diamond_rounded, Icons.auto_awesome_rounded,
    Icons.brightness_5_rounded, Icons.favorite_rounded, Icons.bolt_rounded, Icons.spa_rounded,
    Icons.eco_rounded, Icons.catching_pokemon, Icons.workspace_premium_rounded, Icons.hexagon_rounded,
    Icons.pets_rounded, Icons.park_rounded, Icons.snowing, Icons.wb_twilight_rounded,
    Icons.rocket_launch_rounded, Icons.shield_rounded, Icons.sports_esports_rounded, Icons.public_rounded
  ];
  static const boardNames = ['ক্লাসিক কাঠ','মার্বেল পথ','রাজকীয় প্রাসাদ','গ্যালাক্সি','ক্রিস্টাল','প্রাচীন পাথর','জেড টাইল','মোজাইক','ভিক্টোরিয়ান','নিয়ন সিটি','মেঘের রাজ্য','জঙ্গল মন্দির','সোনালি কারুকাজ','বরফের দুর্গ','সমুদ্র মুক্তা','যান্ত্রিক ধাতু','মরুভূমি','ফুলের বাগান','জ্যামিতিক','রাজকীয় দাবার ছক'];
  static const tokenNames = ['ক্লাসিক গোল','মুকুট','রত্ন','যোদ্ধা','রোবট','ড্রাগন','ঘূর্ণি','ঢাল','রকেট','তারকা','পদ্ম','স্ফটিক','মেশিন','রাজা','নাইট','গোলক','ফিনিক্স','কম্পাস','টাওয়ার','মেডেল'];
  static const diceNames = ['ক্লাসিক কিউব','ক্রিস্টাল কিউব','গোল কোণা','ডাবল লেয়ার','মেটাল এজ','রয়্যাল এমবস','স্টার ডাই','জেম ডাই','রুনিক','ফিউচারিস্টিক','মার্বেল','কাঠের পাশা','গ্লাস','হেক্স এজ','শিল্ড ফেস','সোনালি রিম','ডায়মন্ড কাট','সফট কিউব','টেক কিউব','প্রিমিয়াম'];
  static const decorations = ['লতা-পাতা','রত্নের বর্ডার','রাজমুকুট','তারার ধুলো','প্রাচীন রুন','মেঘের নকশা','ঢেউ','মোজাইক','ফুলের লতা','ড্রাগন স্কেল','জ্যামিতিক ফ্রেম','সোনালি ফিলিগ্রি','বরফের স্ফটিক','গ্যালাক্সি রিং','মুক্তার মালা','যান্ত্রিক গিয়ার','পাথরের খোদাই','প্রজাপতি','কম্পাস চিহ্ন','রাজকীয় সিল'];
  late final AnimationController _motion;
  int category=0, selected=0;
  bool loading=true;
  Map<String,dynamic> settings={};
  String get key=>'c$category';
  int get count=>counts[category];
  @override void initState(){super.initState();_motion=AnimationController(vsync:this,duration:const Duration(seconds:5))..repeat();load();}
  @override void dispose(){_motion.dispose();super.dispose();}
  Future<void> load() async {final v=await GuestDataService.loadCustomization();if(!mounted)return;setState((){settings=v;selected=(v[key] as int?)??0;loading=false;});}
  Future<void> choose(int i) async {setState((){selected=i;settings[key]=i;});await GuestDataService.saveCustomization(settings);}
  String name(int i)=>switch(category){0=>boardNames[i],1=>'মোশন দৃশ্য ${i+1}',2=>tokenNames[i],3=>diceNames[i],4=>'পথের চিহ্ন ${i+1}',5=>'সেফ চিহ্ন ${i+1}',_=>decorations[i]};
  Widget preview(int i,{bool large=false}) {
    final size=large?58.0:34.0;
    final icon=iconSets[i%iconSets.length];
    if(category==0) return _BoardPreview(index:i,size:large?118:68);
    if(category==1) return AnimatedBuilder(animation:_motion,builder:(context,_)=>Container(width:large?190:68,height:large?100:68,decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),gradient:LinearGradient(begin:Alignment(-1+2*_motion.value, -1),end:Alignment(1-2*_motion.value,1),colors:_backgrounds[i])),child:Center(child:Icon([Icons.stars_rounded,Icons.waves_rounded,Icons.cloud_rounded,Icons.blur_on_rounded,Icons.bubble_chart_rounded][i%5],size:size,color:Colors.white.withOpacity(.9)))));
    if(category==2) return _TokenPreview(index:i,size:size);
    if(category==3) return _DicePreview(index:i,size:size);
    if(category==4||category==5) return Container(width:size+12,height:size+12,decoration:BoxDecoration(shape:BoxShape.circle,gradient:LinearGradient(colors:[_backgrounds[i][0],_backgrounds[i][2]]),border:Border.all(color:Colors.white70,width:2),boxShadow:[BoxShadow(color:_backgrounds[i][0].withOpacity(.5),blurRadius:7,offset:const Offset(0,3))]),child:Icon(icon,color:Colors.white,size:size*.65));
    return _DecorationPreview(index:i,size:large?100:60);
  }
  static const _backgrounds=[
    [Color(0xFF152A54),Color(0xFF6551A4),Color(0xFF159E9A)], [Color(0xFF3A1D54),Color(0xFFB24C79),Color(0xFFFFB66B)],
    [Color(0xFF123B35),Color(0xFF29866C),Color(0xFFA4D68B)], [Color(0xFF18304A),Color(0xFF397DA5),Color(0xFF8CD7E8)],
    [Color(0xFF422B22),Color(0xFF9A633D),Color(0xFFE4B77C)], [Color(0xFF24304A),Color(0xFF7885A5),Color(0xFFC4D2E8)],
    [Color(0xFF401E36),Color(0xFF9B416D),Color(0xFFE3A2BD)], [Color(0xFF203A24),Color(0xFF4F8751),Color(0xFFC1D98A)],
    [Color(0xFF3A2B16),Color(0xFFAA7A2C),Color(0xFFEFD48A)], [Color(0xFF18213B),Color(0xFF374F83),Color(0xFF9C83D5)],
    [Color(0xFF202A35),Color(0xFF64748B),Color(0xFFD9E2EC)], [Color(0xFF30203F),Color(0xFF875A9E),Color(0xFFE4B7E8)],
    [Color(0xFF183B45),Color(0xFF348A91),Color(0xFFB1E5D8)], [Color(0xFF4A2525),Color(0xFFB34B42),Color(0xFFFFC28B)],
    [Color(0xFF2B2A22),Color(0xFF82744D),Color(0xFFE2D3A0)], [Color(0xFF182C3C),Color(0xFF3E6B8A),Color(0xFFA6D5F2)],
    [Color(0xFF322447),Color(0xFF7955A6),Color(0xFFD0B5F0)], [Color(0xFF1D3830),Color(0xFF47866A),Color(0xFFB6D9A8)],
    [Color(0xFF3B2930),Color(0xFF9B596C),Color(0xFFE9B7C4)], [Color(0xFF253047),Color(0xFF596F9E),Color(0xFFB8C8ED)],
  ];
  @override Widget build(BuildContext context){
    if(loading)return const Scaffold(backgroundColor:Color(0xFF0D1026),body:Center(child:CircularProgressIndicator()));
    return Scaffold(backgroundColor:const Color(0xFF0D1026),appBar:AppBar(title:const Text('কাস্টমাইজেশন স্টুডিও',style:TextStyle(fontSize:17,fontWeight:FontWeight.w800)),backgroundColor:const Color(0xFF17183B),foregroundColor:Colors.white),
      body:Column(children:[
        Container(margin:const EdgeInsets.all(12),padding:const EdgeInsets.all(12),decoration:BoxDecoration(color:const Color(0xFF202344),borderRadius:BorderRadius.circular(18),border:Border.all(color:const Color(0xFF7566B8))),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const Text('লাইভ ডিজাইন প্রিভিউ',style:TextStyle(color:Colors.white,fontWeight:FontWeight.w800)),
          const SizedBox(height:10),Center(child:preview(selected,large:true)),
          const SizedBox(height:8),Center(child:Text(name(selected),style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800))),
          Center(child:Text('${selected+1} / $count',style:const TextStyle(color:Color(0xFFFFD77A),fontSize:12))),
        ])),
        SizedBox(height:46,child:ListView.separated(scrollDirection:Axis.horizontal,padding:const EdgeInsets.symmetric(horizontal:10),itemCount:categories.length,separatorBuilder:(_,__)=>const SizedBox(width:7),itemBuilder:(context,i)=>ChoiceChip(label:Text(categories[i]),selected:category==i,onSelected:(_){setState((){category=i;selected=(settings['c$i'] as int?)??0;});},selectedColor:const Color(0xFF7960D9),backgroundColor:const Color(0xFF252748),labelStyle:TextStyle(color:category==i?Colors.white:const Color(0xFFD5D2EA))))),
        Padding(padding:const EdgeInsets.fromLTRB(14,10,14,4),child:Row(children:[Expanded(child:Text('$countটি আলাদা ডিজাইন • রং নয়, নকশা নির্বাচন করুন',style:const TextStyle(color:Color(0xFFBDB9D9),fontSize:12))),Text('নির্বাচিত: ${selected+1}',style:const TextStyle(color:Color(0xFFFFD77A),fontWeight:FontWeight.w700))])),
        Expanded(child:GridView.builder(padding:const EdgeInsets.all(12),itemCount:count,gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:3,crossAxisSpacing:9,mainAxisSpacing:9,childAspectRatio:.92),itemBuilder:(context,i){final chosen=i==selected;return InkWell(onTap:()=>choose(i),borderRadius:BorderRadius.circular(13),child:Container(decoration:BoxDecoration(color:const Color(0xFF202344),borderRadius:BorderRadius.circular(13),border:Border.all(color:chosen?const Color(0xFFFFD66E):Colors.white12,width:chosen?2:1)),child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[preview(i),const SizedBox(height:5),Padding(padding:const EdgeInsets.symmetric(horizontal:3),child:Text(name(i),maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:chosen?const Color(0xFFFFD66E):Colors.white,fontSize:10,fontWeight:FontWeight.w700))),if(chosen)const Icon(Icons.check_circle,color:Color(0xFFFFD66E),size:14)])));})),
        Padding(padding:const EdgeInsets.fromLTRB(12,0,12,12),child:SizedBox(width:double.infinity,height:48,child:ElevatedButton.icon(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.check_circle_outline),label:const Text('সেভ করে ফিরে যান'),style:ElevatedButton.styleFrom(backgroundColor:const Color(0xFF7959E8),foregroundColor:Colors.white))))
      ]));
  }
}

class _BoardPreview extends StatelessWidget {
  final int index;final double size;const _BoardPreview({required this.index,required this.size});
  @override Widget build(BuildContext context){final motifs=[Icons.grid_4x4_rounded,Icons.diamond_rounded,Icons.castle_rounded,Icons.blur_circular_rounded,Icons.hexagon_rounded,Icons.texture_rounded,Icons.spa_rounded,Icons.dashboard_rounded,Icons.account_balance_rounded,Icons.bolt_rounded,Icons.waves_rounded,Icons.auto_awesome_rounded,Icons.forest_rounded,Icons.ac_unit_rounded,Icons.account_balance,Icons.hexagon,Icons.pentagon_rounded,Icons.terrain_rounded,Icons.dashboard,Icons.grid_on];return Container(width:size,height:size,decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:_CustomizationStudioScreenState._backgrounds[index%20]),border:Border.all(color:Colors.white70,width:2),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.3),blurRadius:8,offset:const Offset(0,4))]),child:Stack(alignment:Alignment.center,children:[Icon(motifs[index%motifs.length],size:size*.62,color:Colors.white.withOpacity(.8)),Positioned(left:5,top:5,child:Icon(Icons.circle,size:6,color:Colors.white.withOpacity(.7))),Positioned(right:5,bottom:5,child:Icon(Icons.diamond,size:8,color:Colors.amber.shade100))]));}
}
class _TokenPreview extends StatelessWidget {final int index;final double size;const _TokenPreview({required this.index,required this.size});@override Widget build(BuildContext context){final icons=[Icons.circle,Icons.workspace_premium,Icons.diamond,Icons.shield,Icons.smart_toy,Icons.pets,Icons.toys,Icons.shield_moon,Icons.rocket_launch,Icons.star,Icons.local_florist,Icons.diamond,Icons.settings,Icons.king_bed,Icons.shield,Icons.public,Icons.local_fire_department,Icons.explore,Icons.castle,Icons.military_tech];return Container(width:size,height:size,decoration:BoxDecoration(shape:[0,3,6,9,12,15,18].contains(index)?BoxShape.circle:BoxShape.rectangle,borderRadius:index%3==0?null:BorderRadius.circular([8,22,5,15,28,11,19,3,24,13,31,7,17,26,10,21,4,29,14,18][index].toDouble()),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Colors.white,_CustomizationStudioScreenState._backgrounds[index%20][1],_CustomizationStudioScreenState._backgrounds[index%20][0]]),border:Border.all(color:Colors.white,width:2),boxShadow:[BoxShadow(color:_CustomizationStudioScreenState._backgrounds[index%20][1].withOpacity(.5),blurRadius:8,offset:const Offset(0,4))]),child:Icon(icons[index],color:Colors.white,size:size*.55));}}
class _DicePreview extends StatelessWidget {final int index;final double size;const _DicePreview({required this.index,required this.size});@override Widget build(BuildContext context){return Transform.rotate(angle:(index%20-2)*.07,child:Container(width:size,height:size,decoration:BoxDecoration(borderRadius:BorderRadius.circular(size*[.35,.08,.22,.42,.14,.30,.05,.38,.18,.26,.46,.11,.32,.20,.40,.16,.28,.06,.36,.24][index]),gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:[Colors.white,_CustomizationStudioScreenState._backgrounds[index%20][1],_CustomizationStudioScreenState._backgrounds[index%20][0]]),border:Border.all(color:Colors.white,width:index%3==0?3:1.5),boxShadow:[BoxShadow(color:Colors.black.withOpacity(.4),blurRadius:8,offset:const Offset(0,4))]),child:Stack(alignment:Alignment.center,children:[for(final p in const [Offset(.28,.28),Offset(.72,.28),Offset(.5,.5),Offset(.28,.72),Offset(.72,.72)]) Positioned(left:p.dx*size-size*.055,top:p.dy*size-size*.055,child:Container(width:size*.11,height:size*.11,decoration:const BoxDecoration(shape:BoxShape.circle,color:Color(0xFF253047),boxShadow:[BoxShadow(color:Colors.white54,blurRadius:1,offset:Offset(-.5,-.5))]))),Positioned(top:2,right:3,child:Container(width:size*.12,height:size*.12,decoration:BoxDecoration(shape:BoxShape.circle,color:Colors.white.withOpacity(.45))))])));}}
class _DecorationPreview extends StatelessWidget {final int index;final double size;const _DecorationPreview({required this.index,required this.size});@override Widget build(BuildContext context){final icons=[Icons.park,Icons.diamond,Icons.workspace_premium,Icons.stars,Icons.auto_awesome,Icons.cloud,Icons.waves,Icons.grid_on,Icons.local_florist,Icons.pets,Icons.hexagon,Icons.account_balance,Icons.ac_unit,Icons.blur_circular,Icons.circle,Icons.settings,Icons.texture,Icons.pets,Icons.explore,Icons.shield];return Container(width:size,height:size,decoration:BoxDecoration(shape:index%2==0?BoxShape.circle:BoxShape.rectangle,borderRadius:index%2==0?null:BorderRadius.circular(12),border:Border.all(color:Colors.amber.shade200,width:2),gradient:LinearGradient(colors:_CustomizationStudioScreenState._backgrounds[index%20])),child:Center(child:Icon(icons[index],size:size*.58,color:Colors.white)));}}
