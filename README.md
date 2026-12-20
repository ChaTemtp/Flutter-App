# 📚 Study Planner — แอปจัดการการเรียน

แอปพลิเคชันมือถือสำหรับนักศึกษา พัฒนาด้วย **Flutter** ใช้จัดการรายวิชา ตารางเรียน และงานที่ต้องส่งได้ในที่เดียว มีแจ้งเตือนก่อนกำหนดส่ง สำรอง/กู้คืนข้อมูลได้ และธีมสีที่เปลี่ยนตามจำนวนงานค้าง ข้อมูลทั้งหมดเก็บในเครื่อง ใช้งานได้แบบ offline

> มินิโปรเจกต์รายวิชา **C3-405 Mobile Devices Application Design and Development** ภาคเรียนที่ 1/2569 มหาวิทยาลัยเทคโนโลยีราชมงคลล้านนา เชียงใหม่

---

## 📸 ภาพตัวอย่างแอป

### หน้าแรก — ธีมเปลี่ยนตามจำนวนงานค้าง

| งานค้างไม่เกิน 5 ชิ้น 🌿 | งานค้างเกิน 5 ชิ้น 🔥 |
|:---:|:---:|
| <img src="screenshots/home_calm.png" width="250"> | <img src="screenshots/home_busy.png" width="250"> |

### ตารางเรียน

| แบบตารางทั้งสัปดาห์ | แบบรายวัน | รายละเอียดคาบ |
|:---:|:---:|:---:|
| <img src="screenshots/schedule_grid.png" width="230"> | <img src="screenshots/schedule_day.png" width="230"> | <img src="screenshots/class_detail.png" width="230"> |

### รายวิชา

| รายวิชาทั้งหมด | ฟอร์มเพิ่มวิชา + ลงตารางเรียน |
|:---:|:---:|
| <img src="screenshots/courses.png" width="250"> | <img src="screenshots/course_form.png" width="250"> |

### งานที่สั่ง

| ธีมเขียว | ธีมแดง | ฟอร์มเพิ่มงาน |
|:---:|:---:|:---:|
| <img src="screenshots/tasks_calm.png" width="230"> | <img src="screenshots/tasks_busy.png" width="230"> | <img src="screenshots/task_form.png" width="230"> |

### โปรไฟล์ แจ้งเตือน และสำรองข้อมูล

<img src="screenshots/profile.png" width="250">

---

## ✨ ฟีเจอร์หลัก

### 🏠 หน้าแรก (Dashboard)
- การ์ดสรุป: จำนวนรายวิชา, คาบเรียนวันนี้, งานค้างส่ง (ตัวเลขนับขึ้นแบบ animation)
- รายการคาบเรียนของวันนี้ และงานที่ใกล้ถึงกำหนด พร้อมนับถอยหลัง เช่น "อีก 2 วัน", "อีก 3 ชม."
- คำให้กำลังใจ 💡 ที่ผู้ใช้แก้ไข/เพิ่มเองได้
- ปุ่มลัด "เพิ่มรายวิชา" และ "เพิ่มงานใหม่"

### 📅 ตารางเรียน
- ดูได้ 2 แบบ: **แบบตาราง** (แถว = วัน, คอลัมน์ = ชั่วโมง) และ **แบบรายวัน** — แอปจำมุมมองที่เลือกไว้
- คาบที่เวลาทับกันจะแบ่งเลนให้อัตโนมัติ, ช่วงเวลาในตารางขยายให้ครอบทุกคาบ
- แตะช่องว่างเพื่อเพิ่มคาบในวัน/เวลานั้นได้ทันที
- แตะคาบเพื่อดูรายละเอียดและงานทั้งหมดของวิชานั้น
- ตัวเลือกเวลาแบบวงล้อ 24 ชม. พร้อมปุ่มเวลาที่ใช้บ่อยและปุ่มความยาวคาบ (คำนวณเวลาจบให้)
- ลบคาบแล้วกด "เลิกทำ" ได้

### 📖 รายวิชา
- เพิ่ม / แก้ไข / ลบรายวิชา (ชื่อวิชา, รหัสวิชา, อาจารย์, หน่วยกิต)
- ตอนเพิ่มวิชาใหม่ ใส่คาบเรียนแรกลงตารางไปพร้อมกันได้
- เปลี่ยนชื่อวิชา → งานและคาบเรียนที่อ้างอิงวิชานั้นอัปเดตตามอัตโนมัติ
- ลบวิชา → ลบคาบเรียนของวิชานั้นด้วย และเลือกได้ว่าจะลบงานของวิชาทิ้ง หรือเก็บไว้เป็นงาน "ทั่วไป"

### ✅ งานที่สั่ง
- เพิ่ม / แก้ไข / ลบงาน พร้อมกำหนดส่ง (วัน + เวลา) และผูกกับรายวิชาได้
- กดทำเสร็จแล้วมีเอฟเฟกต์พลุ 🎉 + สั่น
- งานที่ทำเสร็จจะ **ถูกลบอัตโนมัติหลัง 7 วัน** (แสดงเวลาที่เหลือก่อนลบ)

### 🔔 แจ้งเตือนกำหนดส่ง
- แจ้งเตือนในเครื่อง (local notification) ตามเขตเวลาของเครื่อง
- เลือกได้หลายช่วง: ก่อน 1 วัน / ก่อน 3 ชม. / ก่อน 1 ชม. / ตอนถึงกำหนด (ค่าเริ่มต้น: ก่อน 1 วัน + ตอนถึงกำหนด)
- มีปุ่มทดสอบการแจ้งเตือนในหน้าโปรไฟล์

### 👤 โปรไฟล์และสำรองข้อมูล
- ข้อมูลส่วนตัว: ชื่อ, รหัสนักศึกษา, มหาวิทยาลัย, คณะ และรูปโปรไฟล์จากคลังภาพ
- **ส่งออก** ข้อมูลทั้งหมดเป็นไฟล์ JSON แล้วแชร์ไป Drive / LINE / อีเมล ได้
- **กู้คืน** จากไฟล์สำรอง — ตรวจว่าเป็นไฟล์ของแอปนี้จริงก่อน และเขียนทับใน transaction เดียว (ถ้าพังกลางทาง ข้อมูลเดิมไม่เสีย)

### 🎨 ธีมและหน้าตา
- **ธีมเปลี่ยนตามงานค้าง:** งานค้างไม่เกิน 5 ชิ้น = ธีมเขียว 🌿 (เอฟเฟกต์ใบไม้ปลิว), เกิน 5 ชิ้น = ธีมแดง 🔥 (เอฟเฟกต์ไฟลุก) สีค่อย ๆ เปลี่ยนเอง
- รองรับโหมดสว่าง/มืดตามการตั้งค่าเครื่อง
- Material 3, UI ภาษาไทยทั้งหมด, วันที่แบบไทย (พ.ศ.)
- animation เปลี่ยนหน้า, รายการเลื่อนเข้าทีละอัน, ปุ่มยุบตัวเมื่อกด และเคารพการตั้งค่า "ลดการเคลื่อนไหว" ของเครื่อง

---

## 🛠️ เทคโนโลยีที่ใช้

| ส่วน | Package / เทคโนโลยี |
|---|---|
| Framework | Flutter (Dart SDK ^3.12.2) |
| State Management | `provider` |
| ฐานข้อมูล | `sqflite` (SQLite), `path` |
| ID ของข้อมูล | `uuid` |
| การตั้งค่าในเครื่อง | `shared_preferences` |
| แจ้งเตือน | `flutter_local_notifications`, `timezone`, `flutter_timezone` |
| รูปโปรไฟล์ | `image_picker`, `path_provider` |
| สำรอง/กู้คืน | `share_plus`, `file_picker` |
| ภาษาไทย | `flutter_localizations` |

---

## 📁 โครงสร้างโปรเจกต์

```
lib/
├── main.dart                 # จุดเริ่มต้นแอป, Provider, ธีม, แถบเมนูล่าง 4 แท็บ
├── theme.dart                # ธีมเขียว/แดงตามจำนวนงานค้าง
├── data/
│   └── database_helper.dart  # SQLite: สร้างตาราง, migration, CRUD, export/import
├── models/
│   ├── course.dart           # รายวิชา
│   ├── schedule.dart         # คาบเรียน
│   └── task.dart             # งาน (รวมเวลาที่ทำเสร็จ / ลบอัตโนมัติ)
├── providers/
│   └── study_provider.dart   # StudyProvider: state กลางของแอป
├── services/
│   ├── notification_service.dart  # ตั้ง/ยกเลิกแจ้งเตือน, ตั้งค่าช่วงเวลาแจ้งเตือน
│   └── backup_service.dart        # ส่งออก/กู้คืนไฟล์ JSON
├── Screen/
│   ├── home_page.dart        # หน้าแรก
│   ├── schedule_page.dart    # ตารางเรียน
│   ├── courses_page.dart     # รายวิชา
│   ├── task_page.dart        # งานที่สั่ง
│   └── profile_page.dart     # โปรไฟล์, แจ้งเตือน, สำรองข้อมูล
├── widgets/                  # ฟอร์ม, ตารางเรียน, ตัวเลือกเวลา, เอฟเฟกต์ต่าง ๆ
└── utils/
    ├── thai_date.dart        # จัดรูปแบบวันที่ภาษาไทย
    └── time_utils.dart       # แปลงเวลาเป็นรูปแบบ "HH:mm"
```

### การทำงานของข้อมูล

```
Screen / Widgets  ⇄  StudyProvider  ⇄  DatabaseHelper  ⇄  SQLite
                          ↓
                 NotificationService
```

1. หน้าจอเรียกฟังก์ชันใน `StudyProvider` เมื่อผู้ใช้เพิ่ม/แก้ไข/ลบข้อมูล
2. `StudyProvider` สั่ง `DatabaseHelper` อ่าน/เขียนฐานข้อมูล และสั่ง `NotificationService` ตั้งหรือยกเลิกแจ้งเตือนของงาน
3. เมื่อข้อมูลเปลี่ยน `StudyProvider` เรียก `notifyListeners()` หน้าจอและธีมสีจะอัปเดตเอง

### ฐานข้อมูล (`study_management.db`, version 5)

| ตาราง | คอลัมน์ |
|---|---|
| `courses` | id, name, code, teacher, credits |
| `schedules` | id, courseName, room, startTime, endTime, dayOfWeek (0 = จันทร์) |
| `tasks` | id, title, deadline, isCompleted, courseName, completedAt |

มี `onUpgrade` สำหรับย้ายข้อมูลจากเวอร์ชันเก่า (เพิ่มตาราง/คอลัมน์ และแปลงเวลาแบบ "9:00 AM" เป็น "09:00")

---

## 🚀 วิธีติดตั้งและรัน

### สิ่งที่ต้องมี
- Flutter SDK (Dart ^3.12.2)
- Android Studio พร้อม plugin **Flutter** และ **Dart**
- Android SDK Platform 37 (ติดตั้งที่ *Settings → Languages & Frameworks → Android SDK*)
- JDK 17

### ขั้นตอน

```bash
flutter doctor      # ตรวจว่าเครื่องพร้อม
cd untitled2
flutter pub get     # ติดตั้ง package
flutter run         # รันแอป (ต่อมือถือหรือเปิด emulator ก่อน)
```

ดูตัวอย่างธีมแดง/เขียวโดยไม่ต้องเพิ่มงาน:

```bash
flutter run --dart-define=PREVIEW_THEME=busy   # ธีมแดง
flutter run --dart-define=PREVIEW_THEME=calm   # ธีมเขียว
```

> **สำคัญ:** เปิดโปรเจกต์ใน Android Studio จาก **โฟลเดอร์หลัก `untitled2`** เท่านั้น ห้ามเปิดโฟลเดอร์ย่อย (เช่น `android/` หรือ `lib/`) เป็นโปรเจกต์แยก

---

## 🧩 ปัญหาที่พบบ่อย

| อาการ | วิธีแก้ |
|---|---|
| `Failed to find target with hash string 'android-37'` | ติดตั้ง Android SDK Platform 37 ใน SDK Manager |
| JVM target / Java version ไม่ตรงกัน | ตั้ง Java และ Kotlin เป็น 17 ใน `android/app/build.gradle.kts` |
| error เกี่ยวกับ desugaring | เปิด `isCoreLibraryDesugaringEnabled = true` (จำเป็นสำหรับ `flutter_local_notifications`) |
| build แปลก ๆ หลังย้ายเครื่อง | `flutter clean` แล้ว `flutter pub get` |
| WARNING เรื่อง Kotlin Gradle Plugin / `flutter_timezone` | เป็นแค่คำเตือน ยัง build ได้ปกติ |
| ไม่มีแจ้งเตือนขึ้น | อนุญาตการแจ้งเตือนของแอปในการตั้งค่าเครื่อง แล้วกด "ทดสอบการแจ้งเตือน" ในหน้าโปรไฟล์ |

---

## 👥 ผู้พัฒนา

- นายไตรภพ ก๋องใจ
- นายนัฐพงศ์ รอดอินทร์
