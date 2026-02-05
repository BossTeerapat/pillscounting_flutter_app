# 📱 Pill Counting App

แอปพลิเคชัน Flutter สำหรับช่วยผู้สูงอายุและผู้ดูแลในการจัดการยา พร้อมฟีเจอร์นับเม็ดยาอัจฉริยะด้วยกล้อง

## ✨ ฟีเจอร์หลัก

- **นับเม็ดยาด้วยกล้อง**: ใช้ TensorFlow Lite สำหรับตรวจจับและนับยาจากภาพ
- **จัดการตารางยา**: เพิ่ม ดู และลบยาพร้อมกำหนดเวลา
- **สองบทบาท**:
  - 👵 ผู้สูงอายุ: ติดตามยาและตารางการทานยา
  - 👨‍⚕️ ผู้ดูแล: จัดการยาของผู้สูงอายุหลายคน
- **ระบบการแจ้งเตือน**: Firebase Cloud Messaging (FCM) สำหรับเตือนเวลาทานยา
- **ประวัติการทานยา**: บันทึกการทานยาพร้อมรูปภาพ
- **ล็อกอินและสมัครสมาชิก**: Firebase Authentication + Google Sign-In

## 🛠️ เทคโนโลยี

- **Framework**: Flutter
- **Backend**: RESTful API + Firebase
- **Database**: Firebase (Auth, Cloud Messaging)
- **ML Model**: TensorFlow Lite
- **Local Storage**: SharedPreferences
- **Notifications**: Firebase Cloud Messaging + flutter_local_notifications

## 📦 Dependencies หลัก

```yaml
firebase_auth, firebase_core, firebase_messaging
http # API communication
tflite_flutter # pill detection
image # image processing
shared_preferences # local storage
google_sign_in # OAuth
flutter_local_notifications
```

## 🚀 วิธีการใช้งาน

### ข้อกำหนดเบื้องต้น
- Flutter 3.6.0 ขึ้นไป
- Dart SDK
- Firebase Project

### การติดตั้ง

1. Clone repository:
```bash
git clone https://github.com/BossTeerapat/pillscounting_flutter_app.git
cd pill_counting_app
```

2. ติดตั้ง dependencies:
```bash
flutter pub get
```

3. สร้างไฟล์ `.env`:
```bash
cp .env.example .env
# แล้วแก้ไข path ให้ชี้ไปยัง API ของคุณ
```

4. เตรียม Firebase:
- สร้างโปรเจค Firebase
- ดาวน์โหลด `google-services.json` (Android) และ `GoogleService-Info.plist` (iOS)
- วางไฟล์ในตำแหน่งที่ถูกต้อง

5. รันแอป:
```bash
flutter run
```

## 📁 โครงสร้างโปรเจค

```
lib/
├── main.dart                    # Entry point
├── Home_Page.dart              # Navigation hub
├── MenuPage_User.dart          # User menu
├── MenuPage_Caregiver.dart     # Caregiver menu
├── Camera_Page.dart            # Pill detection
├── Pills_To_Take.dart          # Daily schedule
├── Pills_List.dart             # All medications
├── Add_Pills.dart              # Add medications
├── Medication_history.dart     # History tracking
├── Login_Page.dart             # Authentication
├── SignUp_Page.dart            # Registration
└── components/                 # UI components
```

## 🔐 ตัวแปรสิ่งแวดล้อม (.env)

```
path=YOUR_API_BASE_URL
```

## 📄 ใบอนุญาต

MIT License - ดู [LICENSE](LICENSE) file สำหรับรายละเอียด

## 👥 ผู้พัฒนา

- Teerapat

## 📞 ติดต่อ

หากมีคำถามหรือข้อเสนอแนะ โปรดเปิด Issue หรือ Pull Request

---

**หมายเหตุ**: โปรเจคนี้อยู่ระหว่างการพัฒนา
