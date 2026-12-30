import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:online_ludo/screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ULM Ludo Online',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF8062F4)),
        useMaterial3: true,
      ),
      home: const LudoCoverPage(),
    );
  }
}

// Animated welcome screen; the existing game lobby remains the next route.
class LudoCoverPage extends StatefulWidget {
  const LudoCoverPage({super.key});

  @override
  State<LudoCoverPage> createState() => _LudoCoverPageState();
}

class _LudoCoverPageState extends State<LudoCoverPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  void _enterGame() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => const HomeScreen(),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 420),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF090D25),
              Color(0xFF171342),
              Color(0xFF26144D),
              Color(0xFF090D25),
            ],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -110,
              right: -90,
              child: _GlowOrb(size: 270, color: Color(0xFF7555F5)),
            ),
            const Positioned(
              bottom: -130,
              left: -100,
              child: _GlowOrb(size: 300, color: Color(0xFF08AFA6)),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 690;
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: compact ? 8 : 18,
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 4),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(.09),
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(.16),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.casino_rounded,
                                    color: Color(0xFFFFD66E),
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Text(
                                  'ULM LUDO',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 3.2,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                const Text(
                                  'ONLINE',
                                  style: TextStyle(
                                    color: Color(0xFFB8A9FF),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: compact ? 4 : 12),
                            const Text(
                              'খেলার আনন্দ, নতুন মাত্রায়!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFE5E0FF),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Expanded(
                              child: AnimatedBuilder(
                                animation: _motion,
                                builder: (context, child) => _AnimatedLudoScene(
                                  progress: reduceMotion ? .18 : _motion.value,
                                ),
                              ),
                            ),
                            const Text(
                              'ULM LUDO ONLINE',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 29,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.1,
                                shadows: [
                                  Shadow(
                                    color: Color(0x995D43F2),
                                    blurRadius: 22,
                                    offset: Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'বন্ধু, পরিবার কিংবা কম্পিউটারের সঙ্গে খেলুন',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFC6C1E5),
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            SizedBox(height: compact ? 14 : 22),
                            SizedBox(
                              width: double.infinity,
                              height: 58,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFFFFD978),
                                      Color(0xFFFFA83D),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(19),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x66FFAD42),
                                      blurRadius: 25,
                                      offset: Offset(0, 9),
                                    ),
                                  ],
                                ),
                                child: ElevatedButton(
                                  onPressed: _enterGame,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.transparent,
                                    foregroundColor: const Color(0xFF28164D),
                                    shadowColor: Colors.transparent,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(19),
                                    ),
                                  ),
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.play_arrow_rounded, size: 30),
                                      SizedBox(width: 7),
                                      Text(
                                        'খেলা শুরু করুন',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '২–৪ জন • অফলাইন ও অনলাইন',
                              style: TextStyle(
                                color: Color(0xFF918CB8),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: .5,
                              ),
                            ),
                            SizedBox(height: compact ? 3 : 8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedLudoScene extends StatelessWidget {
  const _AnimatedLudoScene({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    final bob = math.sin(progress * math.pi * 2);
    final turn = progress * math.pi * 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = math.min(constraints.maxWidth * .84,
            constraints.maxHeight * .78).clamp(230.0, 390.0).toDouble();
        return Center(
          child: SizedBox(
            width: side,
            height: side * .94,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: side * .08,
                  right: side * .08,
                  bottom: side * .08,
                  child: Container(
                    height: side * .18,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF000000).withOpacity(.55),
                          blurRadius: 38,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
                Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..setEntry(3, 2, .0015)
                    ..rotateX(-.48)
                    ..rotateZ(-.055),
                  child: Container(
                    width: side * .82,
                    height: side * .82,
                    padding: EdgeInsets.all(side * .035),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEEAFB),
                      borderRadius: BorderRadius.circular(side * .075),
                      border: Border.all(
                        color: const Color(0xFFFFE6A4),
                        width: 3,
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0xAA000000),
                          blurRadius: 28,
                          offset: Offset(0, 23),
                        ),
                        BoxShadow(
                          color: Color(0x665E4BB9),
                          blurRadius: 18,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: _MiniBoard(side: side),
                  ),
                ),
                Positioned(
                  top: side * (.02 + bob * .012),
                  right: side * .01,
                  child: Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .002)
                      ..rotateX(.5 + math.sin(turn) * .24)
                      ..rotateY(turn * 1.35)
                      ..rotateZ(turn * .55),
                    child: const _FloatingDie(),
                  ),
                ),
                Positioned(
                  left: side * .015,
                  top: side * .26 - bob * 5,
                  child: _FloatingToken(
                    color: const Color(0xFF21C77A),
                    size: side * .14,
                  ),
                ),
                Positioned(
                  right: side * .04,
                  bottom: side * .14 + bob * 4,
                  child: _FloatingToken(
                    color: const Color(0xFFFFC43D),
                    size: side * .13,
                  ),
                ),
                Positioned(
                  left: side * .11,
                  bottom: side * .02 - bob * 4,
                  child: _FloatingToken(
                    color: const Color(0xFF3987FF),
                    size: side * .12,
                  ),
                ),
                Positioned(
                  right: side * .02,
                  top: side * .43 + bob * 5,
                  child: _FloatingToken(
                    color: const Color(0xFFFF526D),
                    size: side * .11,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MiniBoard extends StatelessWidget {
  const _MiniBoard({required this.side});
  final double side;

  @override
  Widget build(BuildContext context) {
    const colors = [
      Color(0xFF2ACB83),
      Color(0xFFFF526D),
      Color(0xFF3987FF),
      Color(0xFFFFC43D),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(side * .045),
      child: Stack(
        children: [
          Container(color: const Color(0xFFF8F7FC)),
          Align(
            alignment: Alignment.topLeft,
            child: _HomeQuarter(color: colors[0]),
          ),
          Align(
            alignment: Alignment.topRight,
            child: _HomeQuarter(color: colors[1]),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: _HomeQuarter(color: colors[2]),
          ),
          Align(
            alignment: Alignment.bottomRight,
            child: _HomeQuarter(color: colors[3]),
          ),
          Center(
            child: Container(
              width: side * .25,
              height: side * .25,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFFD978), Color(0xFFFF9E37)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(color: Color(0x55502D9D), blurRadius: 10),
                ],
              ),
              child: Icon(
                Icons.star_rounded,
                color: Colors.white,
                size: side * .13,
              ),
            ),
          ),
          Center(
            child: Container(
              width: side * .76,
              height: 2,
              color: const Color(0x22312A50),
            ),
          ),
          Center(
            child: Container(
              width: 2,
              height: side * .76,
              color: const Color(0x22312A50),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeQuarter extends StatelessWidget {
  const _HomeQuarter({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      widthFactor: .39,
      heightFactor: .39,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: color.withOpacity(.35),
              blurRadius: 7,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8FF),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Center(
              child: Icon(Icons.circle, color: color, size: 13),
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingToken extends StatelessWidget {
  const _FloatingToken({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, .55)!, color, Color.lerp(color, Colors.black, .25)!],
        ),
        border: Border.all(color: Colors.white.withOpacity(.85), width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(.55),
            blurRadius: 16,
            spreadRadius: 1,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: size * .42,
          height: size * .42,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(.2),
            border: Border.all(color: Colors.white.withOpacity(.7), width: 1.5),
          ),
        ),
      ),
    );
  }
}

class _FloatingDie extends StatelessWidget {
  const _FloatingDie();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 66,
      height: 66,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFFFF), Color(0xFFE5E1F3), Color(0xFFBEB6DA)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x99000000), blurRadius: 17, offset: Offset(0, 12)),
          BoxShadow(color: Color(0x66FFFFFF), blurRadius: 7, offset: Offset(-3, -3)),
        ],
      ),
      child: const Center(
        child: Text(
          '6',
          style: TextStyle(
            color: Color(0xFF513D9D),
            fontSize: 43,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [color.withOpacity(.25), color.withOpacity(0)],
          ),
        ),
      ),
    );
  }
}
