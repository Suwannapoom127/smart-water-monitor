# Smart Water Monitor

แอปต้นแบบโครงงาน IoT สำหรับติดตามค่า pH และอุณหภูมิน้ำของฟาร์มปลาและพืชไฮโดรโปนิกส์ พัฒนาต่อจาก Flutter Project เดิม ใช้ภาษาไทยและ Material Design 3 รองรับ Android และ Web เป้าหมายคือช่วยติดตามค่าจากระยะไกลและแจ้งเตือนเมื่อออกนอกช่วงเป้าหมาย ไม่ได้ควบคุมสารเคมี และไม่ใช้สองค่านี้เพื่อยืนยันว่าน้ำปลอดภัย

## Phase 3 — Firebase Integration

เพิ่ม Firebase Email/Password + การยืนยันอีเมล, Realtime Database latest/history และ deviceId โดยรักษา Simulation Mode เดิมไว้ เชื่อมโปรเจกต์ `smart-water-monitor-86587` แล้ว ต้องสร้างผู้ใช้และให้สิทธิ์อุปกรณ์ก่อนอ่านข้อมูล

เริ่มที่ [คู่มือตั้งค่า Firebase ภาษาไทย](docs/FIREBASE_SETUP_TH.md) ครอบคลุม Console, FlutterFire CLI, สมาชิกอุปกรณ์, Security Rules และ Emulator ไฟล์ `lib/firebase_options.dart` ใช้ค่า Web และ Android จาก Console การแจ้งเตือนยังเป็น In-App และเกณฑ์/settings ยังเก็บในเครื่อง; ESP32/FCM เป็น Phase ถัดไป

ทดสอบ Rules แบบไม่มี Cloud: เข้า `firebase-tests`, ใช้ JDK ที่เข้ากับ CLI แล้ว `npm ci` และ `npm test` (รายละเอียดในคู่มือ) อย่าเปลี่ยน Rules เป็น public เพื่อแก้ permission error

## สถานะ Phase 1–2

- Splash, Dashboard, History, Notifications, Settings และหน้าจำลอง
- pH ทศนิยม 2 ตำแหน่ง อุณหภูมิ 1 ตำแหน่ง กราฟแยก ค่าเฉลี่ย/ต่ำสุด/สูงสุด ตารางและตัวกรอง 1 ชั่วโมง, 24 ชั่วโมง, 7 วัน, 30 วัน
- Fish Farm: pH 6.5–8.5, 25–30°C; Hydroponics: pH 5.5–6.5, 18–25°C; Custom ปรับเอง
- เลือกประเภทฟาร์มแล้วใช้เกณฑ์และบันทึกทันที ช่องอื่นกดบันทึกการตั้งค่า
- Light/Dark Mode, ชื่ออุปกรณ์, เกณฑ์, Cooldown, การเปิดแจ้งเตือน และโหมดข้อมูลบันทึกในเครื่อง
- โหมดจำลองแสดงป้ายชัดเจน โหมด Hardware อ่าน Firebase เมื่อกำหนด config/บัญชี/สิทธิ์แล้ว ไม่มีการสร้างข้อมูลย้อนหลังปลอม
- กราฟวาดด้วย CustomPainter มีแกนค่าและเวลา ไม่ลากเส้นข้ามเซนเซอร์ผิดพลาดหรือช่องว่างเกิน 15 วินาที

## เครื่องมือและ Dependencies

ตรวจพบ Flutter 3.50.3 stable และ Dart 3.14.3 บนเครื่องนี้ SDK อยู่ `E:\SDK\flutter` แต่ยังไม่อยู่ใน PATH

- `material_ui` ใช้ Material Design ตามแนวทางของ SDK นี้ (คง dependency เดิม)
- `shared_preferences` บันทึกการตั้งค่าด้วย `SharedPreferencesAsync` รองรับ Android และ Web: https://pub.dev/packages/shared_preferences
- ไม่จำเป็นต้องเพิ่ม provider: ใช้ ChangeNotifier และ ListenableBuilder ที่มีใน Flutter
- ไม่จำเป็นต้องเพิ่ม fl_chart/intl: กราฟและรูปแบบเวลาเรียบง่ายเขียนแยกเป็น Widget/Utility
- Phase 3 เพิ่ม firebase_core, firebase_auth และ firebase_database; Simulation ไม่ต้องมี Firebase config

## เริ่มต้นใช้งานบน Windows

เปิด PowerShell แล้วเข้าโฟลเดอร์โปรเจกต์เดิม:

```powershell
Set-Location 'H:\For Project\Appalication\application_smart_water_monitor'
& 'E:\SDK\flutter\bin\flutter.bat' pub get
& 'E:\SDK\flutter\bin\flutter.bat' run -d chrome
```

หากตั้ง PATH ของ Flutter แล้ว ใช้ `flutter pub get` และ `flutter run -d chrome` ได้ตามปกติ เปิดโฟลเดอร์เดียวกันใน VS Code เลือก Chrome ที่แถบด้านล่างแล้วกด F5 ได้เช่นกัน

เมื่อรันแบบ debug: `r` คือ hot reload, `R` คือ hot restart, `q` คือหยุด ต้องกลับไปกดใน Terminal ที่รัน Flutter อยู่

Android: เตรียม Android SDK และ USB debugging แล้วตรวจ `flutter devices` จากนั้น `flutter run -d <device-id>` ยังไม่ได้ทดสอบบน Android จริงและยังไม่สร้าง APK ใน Phase นี้

## ทดลองระบบจำลอง

1. เมื่อเปิดแอปจะมีข้อมูลจำลองเริ่มต้นหนึ่งจุด pH 7.20 และ 27.5°C ไม่มีการสร้างข้อมูลก่อนเวลาที่เปิดแอป
2. เปิด **ตั้งค่า → ระบบจำลองข้อมูล**
3. เลื่อน Slider pH 0–14 และอุณหภูมิ 0–60°C แต่ละครั้งจะส่งตัวอย่างใหม่
4. กด **เริ่มจำลองอัตโนมัติ** ส่งค่าตาม Slider ทุก 2 วินาที ใช้ค่าคงที่เพื่อให้ทดสอบเกณฑ์ซ้ำได้แน่นอน
5. กด pH ต่ำ, pH สูง, อุณหภูมิผิดปกติ, เซนเซอร์ขัดข้อง หรือขาดการเชื่อมต่อ
6. กลับไปดู Dashboard, ประวัติ และแจ้งเตือน การจำลองอัตโนมัติยังทำงานระหว่างเปลี่ยนหน้า
7. กด **คืนค่าปกติ** เพื่อคืนค่าเป็นจุดกึ่งกลางช่วงเป้าหมายและเชื่อมต่อใหม่
8. กด **หยุดการจำลอง** เพื่อหยุดส่งอัตโนมัติ ข้อมูลจะล้าสมัยหลัง 15 วินาที

ปุ่มเหตุการณ์ส่งหนึ่งตัวอย่าง ถ้าไม่ได้เริ่มอัตโนมัติ ให้กด **ส่งตัวอย่าง 1 ครั้ง** เพิ่มให้ครบ 3 ครั้ง ค่า pH ที่เกณฑ์ต่ำสุดเป็น 0 หรือสูงสุดเป็น 14 จะจำลองนอกขอบนั้นไม่ได้ หากปรับอุณหภูมิเป้าหมายเกินช่วง Slider สถานการณ์อุณหภูมิอาจไม่ออกนอกช่วง ให้ปรับ Slider ด้วยตัวเอง

## กฎสถานะและการแจ้งเตือน

- นอกช่วงเป้าหมาย: Danger สีแดง
- อยู่ในช่วง แต่ห่างขอบไม่เกิน 10% ของความกว้างช่วง: Warning สีเหลือง รวมค่าตรงขอบ
- อยู่ภายในส่วนที่เหลือของช่วง: Normal สีเขียว
- ไม่มีข้อมูล/ข้อมูลเกิน 15 วินาที/จำลองขาดการเชื่อมต่อ: Offline สีเทา ซ่อนค่าปัจจุบัน แสดงเวลาเก่าให้ทราบ
- เซนเซอร์แจ้งผิดพลาด, null, NaN, Infinity หรือ pH นอก 0–14: Sensor Error ไม่นำมานับสถิติหรือแสดงเป็นปกติ
- แยกความเป็นกรด/กลาง/ด่างจากความเหมาะสมตามเกณฑ์ โดยอ้างอิง pH 7 โดยทั่วไป
- แจ้งเตือนเมื่อเหตุการณ์เดียวกันเกิด **ต่อเนื่อง 3 ตัวอย่าง** ไม่แจ้งซ้ำขณะยังเป็นเหตุการณ์เดิม ต้องกลับเป็นปกติก่อน
- Cooldown แยกตามชนิดเหตุการณ์ ค่าเริ่มต้น 60 วินาที เปลี่ยนได้ 0–86400 วินาที
- Offline ตรวจทุก 1 วินาทีและใช้เงื่อนไขต่อเนื่อง 3 ครั้ง เพราะไม่มีตัวอย่างเซนเซอร์ใหม่ระหว่าง Offline
- เปลี่ยนเกณฑ์แล้วหน้าจอประเมินใหม่ทันที ส่วนการแจ้งเตือนตามเกณฑ์ใหม่รอ 3 ตัวอย่างใหม่
- การแจ้งเตือนเป็น In-App ขณะเปิดแอป ไม่ใช่ Push และไม่รับประกันการทำงานเมื่อ browser อยู่เบื้องหลัง

### ตัวอย่างทดสอบแจ้งเตือน

ใช้ Fish Farm ค่าเริ่มต้น → เริ่มอัตโนมัติ → กด pH ต่ำ → รอประมาณ 4–6 วินาที → ไปเมนูแจ้งเตือน จะพบ pH ต่ำกว่าเกณฑ์ 1 รายการ ปล่อยไว้แล้วต้องไม่เกิดซ้ำ กดอ่านหรืออ่านทั้งหมดเพื่อให้ Badge ลดลง หากต้องการทดสอบเหตุการณ์เดิมอีกครั้ง ให้คืนค่าปกติ รอให้มีตัวอย่างปกติ แล้วรอ Cooldown ก่อนจำลองซ้ำ

## โครงสร้างไฟล์และแนวคิด

```text
lib/
  main.dart                         โหลดการตั้งค่าและเปิดแอป
  app.dart                          Theme และ Splash
  models/water_models.dart          Settings, Reading, Alert, enums และเวลา
  repositories/water_repository.dart Interface, Mock และแหล่งว่างเมื่อยังไม่ผ่านการยืนยัน
  services/monitoring_service.dart   ประเมินสถานะและกฎแจ้งเตือน
  services/water_controller.dart     State, subscription, simulation timer, history
  services/storage_service.dart     อ่าน/เขียนการตั้งค่า
  screens/monitor_screens.dart       Navigation และหน้าจอทั้งหมด
  widgets/water_widgets.dart        การ์ด, แถบ pH, กราฟ
test/
  monitoring_test.dart              ทดสอบตรรกะและ controller
  widget_test.dart                  ทดสอบ Splash/Navigation/ขนาดเล็ก/Theme
```

รวม Models และ Screens ที่เกี่ยวข้องไว้ในไฟล์เดียวเพื่อลดการกระจายไฟล์สำหรับผู้เริ่มต้น แต่แยก UI, Business Logic และ Data Layer ออกจากกันแล้ว `WaterRepository` เป็นจุดเปลี่ยนแหล่งข้อมูล ส่วน `WaterController` แจ้งหน้าจอเมื่อ state เปลี่ยน Widgets ไม่สร้างการแจ้งเตือนระหว่าง build

## ตรวจและทดสอบ

```powershell
flutter pub get
dart format lib test
flutter analyze
flutter test
flutter build web
```

กรณีไม่ตั้ง PATH ให้ใช้ `& 'E:\SDK\flutter\bin\flutter.bat'` หรือ `& 'E:\SDK\flutter\bin\dart.bat'` แทนคำสั่งแรก

Tests ครอบคลุมเกณฑ์และขอบ Warning, ข้อมูลเสีย, Timestamp, 3 ครั้งต่อเนื่อง, การฟื้นตัวและ Cooldown, ปิดแจ้งเตือน, Validation, การบันทึกผ่าน Storage abstraction, Simulation → History/Alert, การแยก Hardware, Splash, Navigation และหน้าจอกว้าง 320 logical pixels ใน Light/Dark Mode

## การเก็บข้อมูลและข้อจำกัด

- เก็บเฉพาะ Settings ข้ามการเปิดแอปด้วย local preferences ของแต่ละ browser/origin หรือเครื่อง ประวัติใน RAM และการแจ้งเตือนหายเมื่อปิด/reload โหมด Hardware ดึงประวัติจาก Firebase ได้เมื่อเชื่อมต่อ
- เก็บสูงสุด 10,000 ตัวอย่างและ 1,000 แจ้งเตือนต่อ session ตารางแสดงล่าสุด 200 แถว กราฟ/สถิติใช้ข้อมูลที่มีทั้งหมดตามตัวกรอง ช่วง 30 วันไม่ได้หมายความว่ามีข้อมูลครบ 30 วัน
- เปลี่ยน Simulation/Hardware แล้วล้างประวัติและแจ้งเตือนใน RAM เพื่อแยกแหล่งข้อมูล ไม่มีข้อมูลจำลองปะปน Hardware
- Hardware Mode ใช้ Firebase Auth และ RTDB หากไม่มีสิทธิ์หรืออุปกรณ์ยังไม่ส่งค่า จะแสดง Offline/Empty State
- ไม่มีการส่งแจ้งเตือนเมื่อปิดแอป ไม่มีการควบคุมสารเคมี
- Shared preferences ไม่เหมาะกับข้อมูลสำคัญที่ต้องรับประกันการบันทึกหรือข้อมูลลับ
- รองรับ Android ในโครงสร้าง แต่ผล build/test ของ Web ไม่แทนการทดสอบโทรศัพท์จริง

## แก้ปัญหาเบื้องต้น

- `flutter` not recognized: ใช้ path เต็มด้านบน หรือตั้ง PATH ไป `E:\SDK\flutter\bin`
- ไม่พบ Chrome: ตรวจ `flutter devices` และการติดตั้ง Chrome
- ไม่เห็นแจ้งเตือน: ตรวจว่าเปิดการแจ้งเตือน ส่งครบ 3 ครั้งต่อเนื่อง ไม่ติด Cooldown และค่าจริงออกนอกเกณฑ์
- Offline หลังเปิดแอป: ข้อมูลเริ่มต้นมีแค่ 1 จุด เปิดระบบจำลองอัตโนมัติหรือส่งตัวอย่างใหม่
- แสดง `—`: ดูสถานะ Offline หรือเซนเซอร์ขัดข้อง กดคืนค่าปกติแล้วส่งข้อมูลใหม่
- Settings ไม่คงอยู่: ใช้ browser profile และ origin/port เดิม อาจใช้ `flutter run -d chrome --web-port 7357` ตั้งแต่เริ่ม การล้าง Site Data/โหมดไม่ระบุตัวตนอาจทำให้ข้อมูลหาย
- ถ้า Storage อ่านไม่ได้ แอปใช้ค่าเริ่มต้นและแจ้งเตือน ถ้าบันทึกไม่ได้จะแสดงข้อความ และไม่เปลี่ยนค่าที่ใช้อยู่

## ขั้นต่อไปสำหรับ ESP32

1. สร้างบัญชีผู้ใช้ ยืนยันอีเมลและให้สิทธิ์เฉพาะอุปกรณ์ตามคู่มือ
2. จัดเตรียมตัวตนสำหรับ writer แยกจากผู้ใช้งาน ก่อนส่งค่าจากอุปกรณ์จริง
3. ข้อมูลตัวอย่างใช้ milliseconds UTC แบบ Firebase server timestamp ตรวจเซนเซอร์/ชนิดข้อมูล/เวลาให้อยู่ในรูปแบบที่ยอมรับก่อนส่งเข้า controller
4. ESP32 ต้องสอบเทียบ pH ตรวจแรงดัน ADC และวงจรที่เหมาะสม อ่าน DS18B20 แล้วส่งข้อมูลผ่าน Wi-Fi พร้อม server timestamp ไม่ใช้ค่าจำลองแทนเมื่ออ่านไม่ได้
5. กำหนด Security Rules ให้ผู้ใช้เข้าถึงเฉพาะอุปกรณ์ของตน ตรวจสิทธิ์และรูปแบบข้อมูล ห้าม Public Read/Write สำหรับใช้งานจริง
6. พัฒนา Trusted Backend + FCM สำหรับ Push Notification เมื่อปิดแอป ระบุกฎป้องกันซ้ำและจัดการ token แยกจาก In-App
7. ทดสอบข้อมูลจริง, การตัด Wi-Fi, sensor error, timestamp ล่าช้า และ Android ก่อนทำ APK/คู่มือติดตั้ง

```text
devices/water_monitor_001/
  latest/
    ph: 7.20
    temperature: 27.50
    timestamp: <server timestamp milliseconds>
    phSensorOk: true
    temperatureSensorOk: true
  history/<reading_id>/
    ph: 7.20
    temperature: 27.50
    timestamp: <server timestamp milliseconds>
    phSensorOk: true
    temperatureSensorOk: true
  status/lastSeen: <server timestamp milliseconds>
  settings/
    farmMode: fish
    phMin: 6.5
    phMax: 8.5
    temperatureMin: 25
    temperatureMax: 30
    notificationEnabled: true
```

`notificationEnabled` ใน schema ต้อง map กับ `notifications` ใน local settings ให้ชัดเจน ไม่ส่ง local settings JSON ตรง ๆ โดยไม่แปลงชื่อฟิลด์ ห้ามบันทึก service-account key, Wi-Fi password หรือข้อมูลลับลง source/Git
