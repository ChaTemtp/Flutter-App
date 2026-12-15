import 'package:flutter/material.dart';
import '../theme.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fx.dart';

/// คำให้กำลังใจที่ผู้ใช้แก้ไขเองได้ เก็บไว้ในเครื่อง (ยังไม่เคยแก้ = ใช้ชุดเริ่มต้น)
class QuoteStore {
  static const _key = 'motivational_quotes';

  static Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? List.of(motivationalQuotes);
  }

  static Future<void> save(List<String> quotes) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, quotes);
  }
}

/// เปิดหน้าจัดการคำให้กำลังใจ คืนรายการใหม่เมื่อกดบันทึก (null = ยกเลิก)
Future<List<String>?> showQuoteEditor(BuildContext context, List<String> current) {
  return showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _QuoteEditorSheet(initial: current),
  );
}

class _QuoteEditorSheet extends StatefulWidget {
  final List<String> initial;
  const _QuoteEditorSheet({required this.initial});

  @override
  State<_QuoteEditorSheet> createState() => _QuoteEditorSheetState();
}

class _QuoteEditorSheetState extends State<_QuoteEditorSheet> {
  late final List<String> _quotes = List.of(widget.initial);
  final _addCtrl = TextEditingController();

  @override
  void dispose() {
    _addCtrl.dispose();
    super.dispose();
  }

  void _add() {
    final text = _addCtrl.text.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    setState(() => _quotes.insert(0, text));
    _addCtrl.clear();
  }

  Future<void> _edit(int index) async {
    final ctrl = TextEditingController(text: _quotes[index]);
    final result = await showPopDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("✏️ แก้ไขคำให้กำลังใจ", style: TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          minLines: 1,
          maxLength: 120,
          decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(16))),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("ยกเลิก", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: context.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () => Navigator.pop(ctx, ctrl.text.trim()),
            child: const Text("บันทึก"),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty) {
      setState(() => _quotes[index] = result);
    }
  }

  // ยังไม่บันทึกจนกว่าจะกด "บันทึก" — ลบผิดก็ปัดหน้าต่างทิ้งได้
  void _delete(int index) {
    HapticFeedback.mediumImpact();
    setState(() => _quotes.removeAt(index));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF2D3436);
    final fieldColor = isDark ? const Color(0xFF2A2A3C) : const Color(0xFFF8F6FE);

    return Padding(
      // ดันขึ้นเมื่อคีย์บอร์ดเปิด
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1E2C) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: Colors.grey.shade400, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 16, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text("💡 คำให้กำลังใจของฉัน",
                          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: textColor)),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _quotes
                          ..clear()
                          ..addAll(motivationalQuotes);
                      }),
                      child: const Text("ใช้ชุดเริ่มต้น", style: TextStyle(color: Colors.grey)),
                    ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 22),
                child: Text(
                  "แตะเพื่อแก้ไข • ปัดซ้ายเพื่อลบ • ไม่กดบันทึก = ยกเลิก",
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
              const SizedBox(height: 12),
              // ช่องเพิ่มคำใหม่
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _addCtrl,
                        maxLength: 120,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _add(),
                        decoration: InputDecoration(
                          hintText: "เขียนคำให้กำลังใจของคุณเอง...",
                          counterText: "",
                          filled: true,
                          fillColor: fieldColor,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Pressable(
                      onTap: _add,
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: context.accent, borderRadius: BorderRadius.circular(16)),
                        child: const Icon(Icons.add_rounded, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: _quotes.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Center(
                          child: Text("ยังไม่มีคำให้กำลังใจ ลองเขียนสักคำสิ ✍️",
                              style: TextStyle(color: Colors.grey)),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(horizontal: 22),
                        itemCount: _quotes.length,
                        itemBuilder: (context, i) {
                          final q = _quotes[i];
                          return Dismissible(
                            key: ValueKey('$i-$q'),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _delete(i),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 18),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                            ),
                            child: Pressable(
                              onTap: () => _edit(i),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                                decoration: BoxDecoration(
                                  color: fieldColor,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(q, style: TextStyle(color: textColor, height: 1.4)),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(Icons.edit_outlined, size: 18, color: Colors.grey),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 8, 22, 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.accent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    onPressed: () {
                      // มีข้อความค้างในช่องเพิ่ม -> เพิ่มให้ด้วย จะได้ไม่หาย
                      if (_addCtrl.text.trim().isNotEmpty) _add();
                      Navigator.pop(context, List.of(_quotes));
                    },
                    child: const Text("บันทึก", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
