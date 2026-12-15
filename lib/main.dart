import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'providers/study_provider.dart';
import 'services/notification_service.dart';
import 'theme.dart';

import 'Screen/home_page.dart';
import 'Screen/schedule_page.dart';
import 'Screen/courses_page.dart';
import 'Screen/task_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService().init();
  } catch (e) {
    // แจ้งเตือนใช้ไม่ได้ก็ยังต้องเปิดแอปได้
    debugPrint('Notification init failed: $e');
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => StudyProvider(),
      // ธีมสีตามจำนวนงานค้าง: เกิน 5 = แดง, ไม่เกิน = เขียว (สีค่อย ๆ เปลี่ยนเอง)
      child: Selector<StudyProvider, AccentPalette>(
        selector: (_, p) => AccentPalette.forPending(p.tasks.where((t) => !t.isCompleted).length),
        builder: (_, palette, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: "Study Management App",
          themeMode: ThemeMode.system,
          theme: buildAppTheme(Brightness.light, palette),
          darkTheme: buildAppTheme(Brightness.dark, palette),
          themeAnimationDuration: const Duration(milliseconds: 600),
          // ปฏิทินเลือกวันที่ ปุ่มต่าง ๆ ของระบบ เป็นภาษาไทย
          locale: const Locale('th', 'TH'),
          supportedLocales: const [Locale('th', 'TH'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const MainPage(),
        ),
      ),
    );
  }
}

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  int currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // กลับเข้าแอป -> เก็บกวาดงานที่เสร็จเกิน 7 วัน
    if (state == AppLifecycleState.resumed) {
      context.read<StudyProvider>().purgeOldCompletedTasks();
    }
  }

  void _goTo(int index) {
    if (index == currentIndex) return;
    HapticFeedback.selectionClick();
    setState(() => currentIndex = index);
  }

  Widget _pageAt(int index) {
    switch (index) {
      case 1:
        return const SchedulePage();
      case 2:
        return const CoursesPage();
      case 3:
        return const TaskPage();
      default:
        return HomePage(onNavigate: _goTo);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 350),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, anim) => FadeTransition(
          opacity: anim,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(anim),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(currentIndex), child: _pageAt(currentIndex)),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        indicatorColor: context.accent.withValues(alpha: 0.2),
        animationDuration: const Duration(milliseconds: 500),
        onDestinationSelected: _goTo,
        destinations: [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: context.accent),
            label: "หน้าแรก",
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month_rounded, color: context.accent),
            label: "ตารางเรียน",
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            selectedIcon: Icon(Icons.menu_book_rounded, color: context.accent),
            label: "รายวิชา",
          ),
          NavigationDestination(
            icon: Icon(Icons.task_alt_outlined),
            selectedIcon: Icon(Icons.task_alt_rounded, color: context.accent),
            label: "งานที่สั่ง",
          ),
        ],
      ),
    );
  }
}
