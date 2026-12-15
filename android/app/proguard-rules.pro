# flutter_local_notifications ใช้ Gson อ่าน/เขียนรายการแจ้งเตือนที่ตั้งเวลาไว้
# ถ้า R8 ตัด generic signature ของ TypeToken ทิ้ง แอป release จะพังด้วย
# "java.lang.RuntimeException: Missing type parameter" (ตอนเปิดเครื่อง/อัปเดตแอป/ตั้งแจ้งเตือน)
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
