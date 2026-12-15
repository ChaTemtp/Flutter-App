import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/study_provider.dart';
import '../services/backup_service.dart';
import '../services/notification_service.dart';
import '../theme.dart';
import '../widgets/fx.dart';
import '../widgets/profile_avatar.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _nameCtrl = TextEditingController();
  final _idCtrl = TextEditingController();
  final _uniCtrl = TextEditingController();
  final _facultyCtrl = TextEditingController();

  String? _imagePath;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _changePhoto() async {
    try {
      final path = await ProfileImageStore.pickFromGallery();
      if (path == null || !mounted) return;
      setState(() => _imagePath = path);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("เปลี่ยนรูปโปรไฟล์แล้ว 📸")));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("เปิดคลังรูปไม่สำเร็จ: $e")));
    }
  }

  Future<void> _removePhoto() async {
    await ProfileImageStore.remove();
    if (!mounted) return;
    setState(() => _imagePath = null);
  }

  void _showPhotoOptions() {
    // ยังไม่มีรูป -> เปิดคลังรูปเลย ไม่ต้องถาม
    if (_imagePath == null) {
      _changePhoto();
      return;
    }
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.photo_library_rounded, color: context.accent),
                title: const Text("เลือกรูปใหม่จากคลังภาพ"),
                onTap: () {
                  Navigator.pop(ctx);
                  _changePhoto();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                title: const Text("ลบรูปโปรไฟล์", style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(ctx);
                  _removePhoto();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Set<ReminderOffset> _reminders = {...ReminderSettings.defaults};

  Future<void> _toggleReminder(ReminderOffset offset, bool on) async {
    final next = {..._reminders};
    on ? next.add(offset) : next.remove(offset);
    if (next.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("ต้องเลือกอย่างน้อย 1 ช่วงเวลา ไม่งั้นจะไม่มีแจ้งเตือนเลย 🔕")),
      );
      return;
    }
    setState(() => _reminders = next);
    await ReminderSettings.save(next);
    if (!mounted) return;
    // ตั้งแจ้งเตือนของงานทุกชิ้นใหม่ตามการตั้งค่าล่าสุด
    await context.read<StudyProvider>().rescheduleAllReminders();
  }

  Widget _buildReminderSettings(Color cardColor, Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("🔔 แจ้งเตือนกำหนดส่งงาน", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
          const SizedBox(height: 4),
          const Text("เลือกได้หลายอัน ใช้กับงานทุกชิ้น", style: TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final o in ReminderOffset.values)
                FilterChip(
                  label: Text(o.label),
                  selected: _reminders.contains(o),
                  selectedColor: context.accent.withValues(alpha: 0.2),
                  checkmarkColor: context.accent,
                  onSelected: (on) => _toggleReminder(o, on),
                ),
            ],
          ),
        ],
      ),
    );
  }

  bool _backupBusy = false;

  Future<void> _exportBackup() async {
    setState(() => _backupBusy = true);
    try {
      await BackupService.exportAndShare();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("สำรองข้อมูลไม่สำเร็จ: $e")));
      }
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Future<void> _importBackup() async {
    final messenger = ScaffoldMessenger.of(context);
    final provider = context.read<StudyProvider>();
    final ({Map<String, List<Map<String, dynamic>>> tables, Map<String, Object?> prefs})? backup;
    try {
      backup = await BackupService.pickBackup();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text("❌ $e")));
      return;
    }
    if (backup == null || !mounted) return;

    final b = backup;
    final confirmed = await showPopDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("กู้คืนข้อมูล?"),
        content: Text(
          "ในไฟล์มี: รายวิชา ${b.tables['courses']!.length} วิชา, "
          "งาน ${b.tables['tasks']!.length} งาน, คาบเรียน ${b.tables['schedules']!.length} คาบ\n\n"
          "⚠️ ข้อมูลที่อยู่ในเครื่องตอนนี้จะถูกแทนที่ทั้งหมด",
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("แทนที่ข้อมูล"),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _backupBusy = true);
    try {
      await provider.restoreBackup(b);
      await _loadProfile();
      messenger.showSnackBar(const SnackBar(content: Text("กู้คืนข้อมูลเรียบร้อย ✅")));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text("กู้คืนไม่สำเร็จ (ข้อมูลเดิมยังอยู่): $e")));
    } finally {
      if (mounted) setState(() => _backupBusy = false);
    }
  }

  Widget _buildBackupCard(Color cardColor, Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("💾 สำรองข้อมูล", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
          const SizedBox(height: 4),
          const Text(
            "เก็บไฟล์สำรองไว้ใน Drive / LINE / อีเมล กันข้อมูลหายตอนลบแอปหรือเปลี่ยนเครื่อง (ไม่รวมรูปโปรไฟล์)",
            style: TextStyle(color: Colors.grey, fontSize: 12),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: context.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _backupBusy ? null : _exportBackup,
                  icon: const Icon(Icons.upload_rounded, size: 20),
                  label: const Text("ส่งออก"),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _backupBusy ? null : _importBackup,
                  icon: const Icon(Icons.download_rounded, size: 20),
                  label: const Text("กู้คืน"),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final imagePath = await ProfileImageStore.load();
    final reminders = await ReminderSettings.load();
    if (!mounted) return;
    setState(() {
      _reminders = reminders;
      _imagePath = imagePath;
      _nameCtrl.text = prefs.getString('name') ?? "วางแผนการเรียนกัน";
      _idCtrl.text = prefs.getString('studentId') ?? "-";
      _uniCtrl.text = prefs.getString('university') ?? "-";
      _facultyCtrl.text = prefs.getString('faculty') ?? "-";
    });
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('name', _nameCtrl.text);
    await prefs.setString('studentId', _idCtrl.text);
    await prefs.setString('university', _uniCtrl.text);
    await prefs.setString('faculty', _facultyCtrl.text);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("บันทึกข้อมูลส่วนตัวเรียบร้อยแล้ว")),
      );
    }
  }

  Future<void> _testNotification() async {
    final service = NotificationService();
    String message;
    try {
      final status = await service.androidPermissionStatus();
      if (status != null && !status.notifications) {
        message = "⚠️ แอปยังไม่ได้รับอนุญาตให้แจ้งเตือน — เปิดได้ที่ ตั้งค่า > แอป > Study Planner > การแจ้งเตือน";
      } else {
        await service.sendTest();
        message = "ส่งแจ้งเตือนทดสอบแล้ว 1 อัน และจะเด้งอีกอันใน 10 วินาที ⏰";
        if (status != null && !status.exactAlarms) {
          message += "\n(เครื่องนี้ไม่อนุญาต exact alarm แจ้งเตือนอาจช้าไปเล็กน้อย)";
        }
      }
    } catch (e) {
      message = "❌ ส่งแจ้งเตือนไม่สำเร็จ: $e";
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showEditDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showPopDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E1E2C) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text("✏️ แก้ไขข้อมูลส่วนตัว", style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : const Color(0xFF2D3436))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _nameCtrl, decoration: InputDecoration(labelText: "ชื่อ-นามสกุล", border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
              const SizedBox(height: 10),
              TextField(controller: _idCtrl, decoration: InputDecoration(labelText: "รหัสนักศึกษา", border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
              const SizedBox(height: 10),
              TextField(controller: _uniCtrl, decoration: InputDecoration(labelText: "มหาวิทยาลัย / สถาบัน", border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
              const SizedBox(height: 10),
              TextField(controller: _facultyCtrl, decoration: InputDecoration(labelText: "คณะ / สาขาวิชา", border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              _saveProfile();
              Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text("บันทึก"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF12121A) : const Color(0xFFF8F6FE);
    final cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;
    final primaryTextColor = isDark ? Colors.white : const Color(0xFF2D3436);

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
        surfaceTintColor: Colors.transparent,
        title: Text("👤 โปรไฟล์ส่วนตัว", style: TextStyle(color: primaryTextColor, fontWeight: FontWeight.bold)),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Center(
              // แตะรูป (หรือปุ่มกล้อง) เพื่อเปลี่ยนรูปโปรไฟล์
              child: Pressable(
                onTap: _showPhotoOptions,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // วงแหวนไล่สีที่หมุนรอบรูปโปรไฟล์
                    const _SpinningRing(size: 116),
                    Hero(
                      tag: 'profile-avatar',
                      child: ProfileAvatar(
                        imagePath: _imagePath,
                        radius: 54,
                        backgroundColor: isDark ? const Color(0xFF2A2A3C) : const Color(0xFFE9DDFF),
                      ),
                    ),
                    Positioned(
                      bottom: 2,
                      right: 2,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: context.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: isDark ? const Color(0xFF12121A) : Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.camera_alt_rounded, size: 16, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              _nameCtrl.text,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: primaryTextColor),
            ),
            const SizedBox(height: 4),
            const Text("Student Profile", style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600)),
            const SizedBox(height: 28),
            FadeSlideIn(index: 0, child: _buildProfileInfo(Icons.badge_rounded, "รหัสนักศึกษา", _idCtrl.text, cardColor, primaryTextColor)),
            FadeSlideIn(index: 1, child: _buildProfileInfo(Icons.school_rounded, "มหาวิทยาลัย", _uniCtrl.text, cardColor, primaryTextColor)),
            FadeSlideIn(index: 2, child: _buildProfileInfo(Icons.book_rounded, "คณะ / สาขาวิชา", _facultyCtrl.text, cardColor, primaryTextColor)),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.accent,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _showEditDialog,
                icon: const Icon(Icons.edit_rounded, size: 20),
                label: const Text("แก้ไขข้อมูลส่วนตัว", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 24),
            _buildReminderSettings(cardColor, primaryTextColor),
            const SizedBox(height: 12),
            _buildBackupCard(cardColor, primaryTextColor),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF00B894),
                  side: const BorderSide(color: Color(0xFF00B894), width: 1.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                ),
                onPressed: _testNotification,
                icon: const Icon(Icons.notifications_active_rounded, size: 20),
                label: const Text("ทดสอบการแจ้งเตือน", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileInfo(IconData icon, String title, String value, Color cardColor, Color textColor) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: context.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: context.accent, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpinningRing extends StatefulWidget {
  final double size;
  const _SpinningRing({required this.size});

  @override
  State<_SpinningRing> createState() => _SpinningRingState();
}

class _SpinningRingState extends State<_SpinningRing> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _ctrl,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [context.accent, context.palette.soft, const Color(0xFFFD79A8), context.accent],
          ),
        ),
      ),
    );
  }
}
