// จัดรูปแบบวันที่เป็นภาษาไทย ปี พ.ศ. เช่น "5 ต.ค. 2569"
// (เขียนเองแทน DateFormat เพื่อได้ปี พ.ศ. และไม่ต้องโหลดข้อมูล locale)

const _monthsShort = [
  "ม.ค.", "ก.พ.", "มี.ค.", "เม.ย.", "พ.ค.", "มิ.ย.",
  "ก.ค.", "ส.ค.", "ก.ย.", "ต.ค.", "พ.ย.", "ธ.ค.",
];
const _monthsLong = [
  "มกราคม", "กุมภาพันธ์", "มีนาคม", "เมษายน", "พฤษภาคม", "มิถุนายน",
  "กรกฎาคม", "สิงหาคม", "กันยายน", "ตุลาคม", "พฤศจิกายน", "ธันวาคม",
];
const _weekdays = ["จันทร์", "อังคาร", "พุธ", "พฤหัสบดี", "ศุกร์", "เสาร์", "อาทิตย์"];

int buddhistYear(DateTime d) => d.year + 543;

String _hhmm(DateTime d) => "${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')} น.";

/// "5 ต.ค."
String thShortDate(DateTime d) => "${d.day} ${_monthsShort[d.month - 1]}";

/// "5 ต.ค. 2569"
String thDate(DateTime d) => "${thShortDate(d)} ${buddhistYear(d)}";

/// "5 ตุลาคม 2569"
String thDateLong(DateTime d) => "${d.day} ${_monthsLong[d.month - 1]} ${buddhistYear(d)}";

/// "5 ต.ค. • 14:30 น."
String thShortDateTime(DateTime d) => "${thShortDate(d)} • ${_hhmm(d)}";

/// "5 ต.ค. 2569 เวลา 14:30 น."
String thDateTime(DateTime d) => "${thDate(d)} เวลา ${_hhmm(d)}";

/// "วันจันทร์ที่ 5 ตุลาคม 2569 เวลา 14:30 น."
String thFullDateTime(DateTime d) => "วัน${_weekdays[d.weekday - 1]}ที่ ${thDateLong(d)} เวลา ${_hhmm(d)}";
