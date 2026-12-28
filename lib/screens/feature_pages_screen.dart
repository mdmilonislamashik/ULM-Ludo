import 'package:flutter/material.dart';

class _FeatureGroup {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> features;
  const _FeatureGroup(this.title, this.subtitle, this.icon, this.features);
}

const _featureGroups = <_FeatureGroup>[
  _FeatureGroup('মূল লুডু ইঞ্জিন', 'নিয়ম, ঘুঁটি, পাশা ও জয় নির্ধারণ', Icons.casino_rounded, [
    '২–৪ জন খেলোয়াড়','পাশা রোল','ঘুঁটি বের করা','বৈধ চাল যাচাই','ঘুঁটি চলাচল','নিরাপদ ঘর','ঘুঁটি কাটা','ঘুঁটি বাড়ি পাঠানো','হোম স্ট্রেচ','ফিনিশিং','অতিরিক্ত চাল','টার্ন পরিবর্তন','জয় নির্ধারণ','ড্র ও অসমাপ্ত গেম','গেম রিসেট'
  ]),
  _FeatureGroup('3D বোর্ড ও ঘুঁটি', 'বোর্ড, পাশা, ঘুঁটি ও অ্যানিমেশন', Icons.view_in_ar_rounded, [
    '3D ঘুঁটি','3D পাশা','ঘুঁটি চলার অ্যানিমেশন','ঘুঁটি কাটার অ্যানিমেশন','ঘুঁটি বের হওয়ার অ্যানিমেশন','জয় অ্যানিমেশন','বোর্ডের ছায়া','ঘুঁটির হাইলাইট','পাশার আলো','বোর্ড থিম','3D ক্যামেরা','মোবাইল রেসপনসিভ বোর্ড','অ্যানিমেশন নিয়ন্ত্রণ','ঘুঁটির স্কিন','উন্নত গেম UI'
  ]),
  _FeatureGroup('কম্পিউটার প্রতিপক্ষ', 'AI খেলোয়াড় ও কৌশল', Icons.smart_toy_rounded, [
    'একজন মানুষের সঙ্গে AI','দুইজন মানুষের সঙ্গে AI','তিনজন মানুষের সঙ্গে AI','AI সহজ মোড','AI মাঝারি মোড','AI কঠিন মোড','AI ঘুঁটি বের করা','AI প্রতিপক্ষের ঘুঁটি কাটা','AI নিজের ঘুঁটি রক্ষা','AI জয়ের কৌশল'
  ]),
  _FeatureGroup('অনলাইন মাল্টিপ্লেয়ার', 'রুম, ম্যাচমেকিং ও রিয়েল-টাইম সিঙ্ক', Icons.public_rounded, [
    'অনলাইন গেম','দ্রুত ম্যাচ','২ জনের অনলাইন ম্যাচ','৩ জনের অনলাইন ম্যাচ','৪ জনের অনলাইন ম্যাচ','প্রাইভেট রুম','রুম কোড','বন্ধু আমন্ত্রণ','অনলাইন উপস্থিতি','পুনরায় সংযোগ','গেম সিঙ্ক','সার্ভার চাল যাচাই','খেলোয়াড় বিচ্ছিন্নতা','ম্যাচ পুনরায় শুরু','ম্যাচমেকিং'
  ]),
  _FeatureGroup('সামাজিক ব্যবস্থা', 'প্রোফাইল, বন্ধু ও যোগাযোগ', Icons.people_alt_rounded, [
    'খেলোয়াড় প্রোফাইল','Player ID','বন্ধু তালিকা','বন্ধু অনুরোধ','টেক্সট চ্যাট','ইমোজি','ভয়েস চ্যাট','খেলোয়াড় অনুসন্ধান','ব্লক ব্যবস্থা','রিপোর্ট ব্যবস্থা'
  ]),
  _FeatureGroup('টুর্নামেন্ট ও র‍্যাংকিং', 'প্রতিযোগিতা, ফলাফল ও লিডারবোর্ড', Icons.emoji_events_rounded, [
    'টুর্নামেন্ট লবি','টুর্নামেন্টে যোগদান','ম্যাচ সূচি','নকআউট রাউন্ড','লিডারবোর্ড','দৈনিক র‍্যাংকিং','সাপ্তাহিক র‍্যাংকিং','মাসিক র‍্যাংকিং','বিজয়ীর পুরস্কার','ম্যাচের ফলাফল'
  ]),
  _FeatureGroup('কয়েন ও কালেকশন', 'অগ্রগতি, পুরস্কার ও ইনভেন্টরি', Icons.workspace_premium_rounded, [
    'কয়েন সিস্টেম','দৈনিক পুরস্কার','ডেইলি মিশন','XP সিস্টেম','লেভেল সিস্টেম','ডাইস কালেকশন','ঘুঁটির স্কিন সংগ্রহ','ইমোজি কালেকশন','পুরস্কারের ইতিহাস','ইনভেন্টরি'
  ]),
  _FeatureGroup('সেটিংস', 'ব্যক্তিগত পছন্দ ও অ্যাকাউন্ট নিয়ন্ত্রণ', Icons.settings_rounded, [
    'সাউন্ড সেটিংস','মিউজিক সেটিংস','ভাষা নির্বাচন','বোর্ড নির্বাচন','ডাইস নির্বাচন','ঘুঁটির ডিজাইন','নোটিফিকেশন','অ্যাকাউন্ট সেটিংস','গোপনীয়তা','সহায়তা'
  ]),
  _FeatureGroup('অতিরিক্ত গেম মোড', 'বিকল্প খেলার ধরন ও ম্যাচ সুবিধা', Icons.extension_rounded, [
    'Quick Mode','Classic Mode','Team Mode','Snakes & Ladders','স্থানীয় মাল্টিপ্লেয়ার','প্রাইভেট ম্যাচ','দর্শক মোড','প্র্যাকটিস মোড','গেম হিস্ট্রি','রিপ্লে'
  ]),
  _FeatureGroup('নিরাপত্তা ও প্রোডাকশন', 'সার্ভার, পরীক্ষা ও প্রকাশনা', Icons.verified_user_rounded, [
    'নিরাপদ লগইন','ডেটাবেস সংরক্ষণ','সার্ভার অথরিটি','অবৈধ চাল প্রতিরোধ','ডুপ্লিকেট অনুরোধ প্রতিরোধ','নেটওয়ার্ক ত্রুটি ব্যবস্থাপনা','লোডিং ব্যবস্থা','দ্রুত লোডিং','মেমোরি অপ্টিমাইজেশন','ডিভাইস সামঞ্জস্য','ব্রাউজার সামঞ্জস্য','নিরাপত্তা পরীক্ষা','স্বয়ংক্রিয় পরীক্ষা','প্রোডাকশন বিল্ড','লাইভ প্রোডাকশন পরীক্ষা'
  ]),
];

class FeatureRoadmapScreen extends StatelessWidget {
  const FeatureRoadmapScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final total = _featureGroups.fold<int>(0, (sum, group) => sum + group.features.length);
    return Scaffold(
      backgroundColor: const Color(0xFF0D1026),
      appBar: AppBar(
        title: const Text('ULM LUDO • ফিচারসমূহ'),
        backgroundColor: const Color(0xFF17183B),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF5743A8), Color(0xFF202247)]),
              border: Border.all(color: const Color(0xFF8B7BE0)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('ULM LUDO DEVELOPMENT', style: TextStyle(color: Color(0xFFFFD77A), fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('প্রতিটি অপশনের জন্য আলাদা পেজ', style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900)),
              const SizedBox(height: 6),
              Text('$totalটি ফিচার • ১০টি বিভাগ', style: const TextStyle(color: Color(0xFFD5D0FF))),
              const SizedBox(height: 10),
              const Text('এগুলো পৃথক বিস্তারিত পেজে সাজানো হয়েছে। প্রতিটি ফিচারের বাস্তব কার্যকারিতা পর্যায়ক্রমে যুক্ত ও পরীক্ষা করা হবে।', style: TextStyle(color: Colors.white70, height: 1.45)),
            ]),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _featureGroups.length; i++)
            Card(
              color: const Color(0xFF202247),
              margin: const EdgeInsets.only(bottom: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFF45466D))),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(backgroundColor: const Color(0xFF4A3C91), child: Icon(_featureGroups[i].icon, color: const Color(0xFFFFD77A))),
                title: Text(_featureGroups[i].title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                subtitle: Text('${_featureGroups[i].features.length}টি অপশন • ${_featureGroups[i].subtitle}', style: const TextStyle(color: Color(0xFFB8B7D5), fontSize: 12)),
                trailing: const Icon(Icons.chevron_right_rounded, color: Colors.white70),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FeatureCategoryScreen(group: _featureGroups[i]))),
              ),
            ),
        ],
      ),
    );
  }
}

class FeatureCategoryScreen extends StatelessWidget {
  final _FeatureGroup group;
  const FeatureCategoryScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1026),
      appBar: AppBar(title: Text(group.title), backgroundColor: const Color(0xFF17183B), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(group.subtitle, style: const TextStyle(color: Color(0xFFB8B7D5))),
          const SizedBox(height: 12),
          for (var i = 0; i < group.features.length; i++)
            Card(
              color: const Color(0xFF202247),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFF3C326F), child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                title: Text(group.features[i], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: const Text('আলাদা ফিচার পেজ খুলুন', style: TextStyle(color: Color(0xFFB8B7D5), fontSize: 11)),
                trailing: const Icon(Icons.open_in_new_rounded, color: Color(0xFFFFD77A), size: 18),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => FeatureDetailScreen(group: group, feature: group.features[i], number: i + 1))),
              ),
            ),
        ],
      ),
    );
  }
}

class FeatureDetailScreen extends StatelessWidget {
  final _FeatureGroup group;
  final String feature;
  final int number;
  const FeatureDetailScreen({super.key, required this.group, required this.feature, required this.number});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0D1026),
      appBar: AppBar(title: const Text('ফিচার বিস্তারিত'), backgroundColor: const Color(0xFF17183B), foregroundColor: Colors.white),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(colors: [Color(0xFF5743A8), Color(0xFF202247)]),
              border: Border.all(color: const Color(0xFF8B7BE0)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(group.title.toUpperCase(), style: const TextStyle(color: Color(0xFFFFD77A), fontSize: 10, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Text(feature, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
              const SizedBox(height: 8),
              Text('ফিচার #$number • ${group.subtitle}', style: const TextStyle(color: Color(0xFFD5D0FF))),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('এই পেজে কী থাকবে', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('$feature ফিচারের নিজস্ব সেটিংস, প্রয়োজনীয় তথ্য, ব্যবহার নির্দেশনা এবং ফলাফল এখানে আলাদাভাবে দেখানো হবে।', style: const TextStyle(color: Color(0xFFCDD0E8), height: 1.5)),
          const SizedBox(height: 18),
          const Text('বাস্তবায়ন অবস্থা', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: const Color(0xFF29264F), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF6455A7))),
            child: const Text('এই পেজের নেভিগেশন তৈরি হয়েছে। ফিচারের কার্যকরী কোড, সার্ভার সংযোগ ও স্বয়ংক্রিয় পরীক্ষা সংশ্লিষ্ট উন্নয়ন ধাপে যুক্ত হবে।', style: TextStyle(color: Color(0xFFD5D0FF), height: 1.45)),
          ),
          const SizedBox(height: 18),
          const Text('পরীক্ষার শর্ত', style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          const _CheckLine(text: 'ফিচারটি নির্ধারিত নিয়ম অনুযায়ী কাজ করে।'),
          const _CheckLine(text: 'ভুল ইনপুট বা অবৈধ অনুরোধ গ্রহণ করা হয় না।'),
          const _CheckLine(text: 'প্রয়োজনীয় সব ডিভাইসে একই ফলাফল দেখা যায়।'),
          const _CheckLine(text: 'স্বয়ংক্রিয় পরীক্ষা সফল হয়।'),
        ],
      ),
    );
  }
}

class _CheckLine extends StatelessWidget {
  final String text;
  const _CheckLine({required this.text});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 9),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF8CFFD0), size: 18),
      const SizedBox(width: 9),
      Expanded(child: Text(text, style: const TextStyle(color: Color(0xFFCDD0E8)))),
    ]),
  );
}
