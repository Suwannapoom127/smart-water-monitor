# Smart Water Monitor • Firebase Phase 3

อัปเดต 13 ธันวาคม 2026 สำหรับ Web และ Android ในโปรเจกต์เดิม

**ตั้งค่าบริการเสร็จแล้ว** ใช้ [smart-water-monitor-86587](https://console.firebase.google.com/project/smart-water-monitor-86587/overview) บน Spark ลงทะเบียน Web และ Android แล้ว เปิด Email/Password และเผยแพร่ Rules ใน Realtime Database ที่สิงคโปร์แล้ว ใช้ URL `https://smart-water-monitor-86587-default-rtdb.asia-southeast1.firebasedatabase.app`

## เริ่มใช้งานกับบัญชีของคุณ

1. ไปที่ [Authentication → Users](https://console.firebase.google.com/project/smart-water-monitor-86587/authentication/users) แล้วเลือก **Add user** ใส่อีเมลที่คุณเปิดรับจดหมายได้และตั้งรหัสผ่านใน Console เอง บัญชี Google ที่ใช้จัดการ Console กับบัญชีสำหรับล็อกอินเข้าแอปเป็นคนละส่วน
2. คัดลอก **User UID** จากแถวที่สร้าง เปิด [Realtime Database → Data](https://console.firebase.google.com/project/smart-water-monitor-86587/database/smart-water-monitor-86587-default-rtdb/data) เพิ่มเส้นทาง `deviceMembers/water_monitor_001/UID_ของคุณ` โดยใช้ UID จริง กำหนดค่าเป็น Boolean `true` ดูตัวอย่างข้อ 5 ห้ามใส่ UID ผู้ใช้ใน deviceWriters
3. เปิด [แอปบนเครื่องนี้](http://127.0.0.1:7357/) ขณะเซิร์ฟเวอร์กำลังทำงาน ไป **ตั้งค่า → บัญชีและการเชื่อมต่อ Firebase** ลงชื่อเข้าใช้ กดส่งอีเมลยืนยัน เปิดลิงก์ในอีเมล แล้วกลับมากด **ตรวจสอบการยืนยันอีเมล**
4. กด **เปิด Hardware Mode** รหัสเริ่มต้นคือ `water_monitor_001` หากไม่มีอุปกรณ์ส่งข้อมูลจะเห็น Offline หรือหน้าว่าง กลับไปใช้ Simulation ได้ทุกเมื่อ ค่าจำลองอยู่ในเครื่อง
5. เมื่อต้องเปิดเว็บใหม่จากโฟลเดอร์โปรเจกต์ที่มี build แล้ว ใช้ `python -m http.server 7357 --bind 127.0.0.1 --directory build/web` หากมีเซิร์ฟเวอร์เดิมอยู่แล้ว ให้ใช้ URL เดิม

**สำหรับโปรเจกต์นี้ข้ามการสร้างโปรเจกต์ การลงทะเบียนแอปและการ deploy ครั้งแรกได้เลย** ข้อ 2–4 ด้านล่างเป็นวิธีทำซ้ำเมื่อย้ายโปรเจกต์หรือเปลี่ยนการตั้งค่า ค่า Web และ Android ใน `lib/firebase_options.dart` มาจาก Console โดยตรง ส่วน `android/app/google-services.json` เป็นไฟล์กำหนดค่าของแอป Android ที่ดาวน์โหลดจาก Console และใช้ Google Services Gradle plugin ตาม [คู่มือ Android](https://firebase.google.com/docs/android/setup) หากใช้ FlutterFire CLI ในอนาคตให้เลือกแอปที่ลงทะเบียนไว้แล้ว รหัสแพ็กเกจคือ `com.example.application_smart_water_monitor`

## 1. โค้ดที่เตรียมไว้และขอบเขต

| ส่วน | พฤติกรรมที่เตรียมไว้ |
|---|---|
| Models | เพิ่ม deviceId และอ่าน settings รุ่นเก่าได้ |
| Repository | Mock สำหรับ Simulation; Firebase สำหรับข้อมูลออนไลน์; แปลงและตรวจสอบข้อมูลก่อนส่งให้หน้าจอ |
| Services | Firebase Auth, ตรวจการยืนยันอีเมล, realtime stream, ประวัติ, ข้อผิดพลาดภาษาไทย |
| Controller | เปลี่ยนแหล่งข้อมูลแล้วล้าง latest/history/alerts; ไม่รับผล query ของ session เก่า |
| Screens | ตั้งค่ารหัสอุปกรณ์; หน้าบัญชี ลงชื่อเข้า/ออก ส่งอีเมลยืนยัน ตรวจสอบการยืนยัน และสลับโหมด |
| Rules | ปิดสิทธิ์โดยปริยาย; สมาชิกที่ยืนยันอีเมลอ่านเฉพาะอุปกรณ์; writer เขียน telemetry ของตน |

Dashboard รับ latest แบบ realtime; History โหลดย้อนหลังไม่เกิน 30 วันและ 10,000 รายการ พร้อมรวมค่าที่ไหลเข้าปัจจุบันโดยตัด timestamp ซ้ำ; Notification ใช้เกณฑ์เดิมกับค่าปัจจุบัน ไม่สร้างแจ้งเตือนจากข้อมูลย้อนหลัง ถ้าตัดการเชื่อมต่อหรือข้อมูลเกิน 15 วินาทีจะแสดง Offline การแจ้งเตือนเป็น In-App ขณะเปิดแอป

**สิ่งที่ยังไม่ทำ:** ESP32, การออก custom token ให้ฮาร์ดแวร์, FCM/Push, การเก็บ alerts บน Cloud และการซิงก์ settings ข้ามเครื่อง การตั้งค่าเกณฑ์/ธีมยังเก็บในเครื่อง Rules สำหรับ `/settings` เตรียมรองรับไว้ แต่แอปยังไม่ได้เขียนอ่าน path นี้ การเปลี่ยน deviceId ใช้เกณฑ์ในเครื่องเดิม จึงควรตรวจเกณฑ์ให้ตรงอุปกรณ์ก่อนใช้งาน

## 2. สร้าง Firebase Project

1. เปิด [Firebase Console](https://console.firebase.google.com/) ด้วยบัญชี Google ของคุณ
2. เลือก **Add project / Create a project** ตั้งชื่อ เช่น Smart Water Monitor จด **Project ID** ที่ Console กำหนดไว้ (ชื่อแสดงกับ Project ID อาจต่างกัน)
3. Google Analytics ไม่จำเป็นต่อฟังก์ชันที่เตรียมไว้ เลือกตามความต้องการ แล้วสร้างโปรเจกต์
4. ไป **Build → Realtime Database → Create Database** เลือกตำแหน่งฐานข้อมูลที่เหมาะกับผู้ใช้ แล้วเริ่มด้วย **Locked mode** ไม่ใช้ Test mode
5. คัดลอก Database URL จากหน้า Data เช่น `https://YOUR_DATABASE.REGION.firebasedatabase.app` หรือ `https://YOUR_DATABASE.firebaseio.com` ใช้ URL ที่ Console แสดงจริง ห้ามเดาจาก Project ID
6. ไป **Build → Authentication → Get started → Sign-in method** เปิด **Email/Password** และ Save ไม่จำเป็นต้องเปิด Anonymous หรือผู้ให้บริการอื่น
7. หน้า **Authentication → Users → Add user** สร้างบัญชีผู้ดูแล/ผู้ใช้งานด้วยอีเมลที่เปิดรับจดหมายได้และรหัสผ่านเฉพาะบัญชีนี้ จด UID ของบัญชีไว้ รหัสผ่านไม่ต้องใส่ใน source หรือส่งมาในแชต

อ้างอิงการเริ่ม Authentication: [Firebase Authentication สำหรับ Flutter](https://firebase.google.com/docs/auth/flutter/start)

## 3. ติดตั้ง Firebase CLI และ FlutterFire CLI

เปิด PowerShell ในโฟลเดอร์เดิม:

```powershell
Set-Location 'H:\For Project\Appalication\application_smart_water_monitor'
$env:PATH = "E:\SDK\flutter\bin;$env:LOCALAPPDATA\Pub\Cache\bin;$env:APPDATA\npm;$env:PATH"
flutter --version
node --version
npm --version
npm install -g firebase-tools
firebase --version
firebase login
dart pub global activate flutterfire_cli
flutterfire --version
```

`firebase login` จะเปิดหน้า Google ให้คุณลงชื่อเข้าใช้เอง คำสั่ง PATH ด้านบนมีผลเฉพาะ PowerShell หน้าต่างนี้ หาก Dart แจ้งตำแหน่ง Pub Cache ต่างออกไป ให้เพิ่มตำแหน่งที่ Dart แจ้ง และเปิด terminal ใหม่หลังติดตั้งเมื่อจำเป็น ไม่ต้องติดตั้ง dependencies Firebase ซ้ำใน pubspec เพราะเตรียมแล้ว

เชื่อมแอปกับโปรเจกต์ที่เพิ่งสร้าง โดยเปลี่ยน `YOUR_PROJECT_ID` เป็นค่าจริง:

```powershell
flutterfire configure --project YOUR_PROJECT_ID --platforms=android,web --out=lib/firebase_options.dart
flutter pub get
```

เลือก Android/Web ของโปรเจกต์นี้ ตรวจปลายทางให้ถูกต้องก่อนเขียนทับ `lib/firebase_options.dart` ใช้ applicationId ปัจจุบันจาก `android/app/build.gradle.kts` ไม่เปลี่ยน package name ระหว่างขั้นตอนนี้ CLI อาจสร้าง/ปรับไฟล์ platform เช่น google-services.json ให้เก็บไฟล์ configuration สำหรับแอปเป้าหมายตามที่ CLI สร้าง

ตรวจ `lib/firebase_options.dart` ว่า projectId ตรงและมี options ของทั้งสองแพลตฟอร์ม ถ้าไม่มี databaseURL ให้ส่ง `--dart-define=FIREBASE_DATABASE_URL=...` ตอน run/build ตามขั้นตอน 6

ไฟล์ SDK configuration เป็นตัวระบุแอปฝั่ง client ไม่ใช่ private key สิทธิ์อ่านเขียนต้องบังคับด้วย Rules ห้ามนำ service-account JSON, database secret, private key หรือรหัสผ่านมาวางใน `lib/` หรือ Git

อ้างอิง: [ติดตั้ง Firebase ใน Flutter และ FlutterFire configure](https://firebase.google.com/docs/flutter/setup), [โครงสร้าง Firebase Project](https://firebase.google.com/docs/projects/learn-more)

## 4. ติดตั้ง Security Rules

ไฟล์ `database.rules.json` และ `firebase.json` เตรียมไว้แล้ว ไม่จำเป็นต้อง `firebase init` ใหม่ หลังตรวจ Project ID ที่จะใช้แล้วให้รันจาก root โปรเจกต์:

```powershell
firebase deploy --only database --project YOUR_PROJECT_ID
```

คำสั่งนี้เป็นการเผยแพร่ Rules ไปยังฐานข้อมูลจริงของโปรเจกต์ที่ระบุ ให้ตรวจชื่อปลายทางจาก CLI ก่อนดำเนินการ กรณีมีหลาย Database instance ให้กำหนด database target ของ instance นั้นตาม Console/CLI ก่อน deploy แทนการสมมติว่าเป็น default instance

ตรวจหน้า Realtime Database → Rules ว่าตรงกับไฟล์:

| ผู้เรียก | สิทธิ์ |
|---|---|
| ไม่ลงชื่อเข้าใช้ | อ่าน/เขียนไม่ได้ |
| บัญชียังไม่ยืนยันอีเมล | อ่านข้อมูลอุปกรณ์ไม่ได้ |
| บัญชียืนยันอีเมล + deviceMembers=true | อ่าน latest/status/settings และ query history แบบมีขอบเขตของอุปกรณ์นั้น |
| สมาชิกอุปกรณ์ | เขียน settings ที่ผ่าน validation ได้ตาม Rules; เขียน telemetry/ACL ไม่ได้ |
| UID ที่กำหนดใน deviceWriters | เขียน latest/status และเพิ่ม history ของอุปกรณ์นั้นได้; ไม่ได้สิทธิ์อ่านโดยอัตโนมัติ |
| Console/Admin ที่เชื่อถือได้ | จัดการสมาชิกและ writer; Admin bypass Rules จึงต้องตรวจข้อมูลเอง |

History บังคับ `orderByChild('timestamp')` และ `limitToLast` 1–10,000 รายการ พร้อม index สำหรับ timestamp การเขียน history เป็น append-only; ข้อมูลต้องมี timestamp ปัจจุบัน (ย้อนหลังไม่เกิน 60 วินาที ล่วงหน้าไม่เกิน 5 วินาที) และสถานะเซนเซอร์ ถ้าเซนเซอร์ปกติต้องมีค่าของเซนเซอร์ pH อยู่ 0–14 และปฏิเสธ field ที่ไม่รู้จัก

อ้างอิง: [Realtime Database Security Rules](https://firebase.google.com/docs/database/security/), [เงื่อนไข Rules และ validation](https://firebase.google.com/docs/database/security/rules-conditions)

## 5. กำหนดสิทธิ์สมาชิกอุปกรณ์

ใน Console → Realtime Database → Data ให้เพิ่มเฉพาะ node นี้ (ไม่ import ทับ root ที่มีข้อมูลอยู่):

```json
{
  "deviceMembers": {
    "water_monitor_001": {
      "UID_FROM_AUTHENTICATION_USERS": true
    }
  }
}
```

เปลี่ยน UID ให้ตรงบัญชีจาก Authentication → Users และใช้ boolean `true` ไม่ใช่ string `"true"` แอปไม่มีปุ่มอนุมัติสิทธิ์ตัวเอง การกรอก deviceId ในแอปไม่ได้ทำให้ได้สิทธิ์อัตโนมัติ หากมีหลายผู้ใช้ให้เพิ่ม UID ของแต่ละคนใต้ deviceId เดียวกัน และให้สิทธิ์เฉพาะผู้ที่ควรเห็นข้อมูล

ไม่ต้องเพิ่ม UID ผู้ใช้ปกติใน `deviceWriters` ตอนนี้ ส่วน writer สำหรับ ESP32 ต้องใช้ตัวตนอุปกรณ์ที่เชื่อถือได้และระบบออก token ฝั่ง server ใน Phase ถัดไป ห้ามฝัง Admin private key หรือ database secret ใน ESP32/Flutter

## 6. เปิดแอปและยืนยันอีเมล

```powershell
flutter run -d chrome --web-port 7358
```

โปรเจกต์นี้มี databaseURL ใน options อยู่แล้ว เมื่อติดตั้ง plugin หรือเปลี่ยน dart-define ให้หยุดและรันแอปใหม่เต็มรูปแบบ Hot Reload อย่างเดียวไม่เพียงพอ

1. แอปเริ่มใช้ Simulation ตาม settings เดิม ไป **ตั้งค่า → บัญชีและการเชื่อมต่อ Firebase**
2. ลงชื่อเข้าใช้บัญชีที่สร้างใน Console
3. กด **ส่งอีเมลยืนยัน** เปิดจดหมายแล้วคลิกลิงก์ ตรวจ Spam หากยังไม่พบ
4. กลับแอป กด **ตรวจสอบการยืนยันอีเมล** แอป reload ผู้ใช้และ refresh ID token
5. กลับหน้าตั้งค่า กำหนด **รหัสอุปกรณ์ Firebase** เป็น `water_monitor_001` หรือ ID ที่ Console กำหนด แล้วบันทึก
6. เปิด **Hardware Mode** ในหน้าบัญชี หรือปิด Simulation ในหน้าตั้งค่า หากไม่พบข้อมูลจะแสดงสถานะว่าง/Offline ไม่มีการสร้างข้อมูลจริงปลอม
7. Dashboard, History และ Notification ใช้ข้อมูล Firebase ของอุปกรณ์ที่บัญชีมีสิทธิ์ เมื่อกลับ Simulation จะเปลี่ยนไปใช้ Mock และเริ่มชุดข้อมูลใหม่ ไม่ส่งค่าจำลองขึ้น Cloud

อ้างอิง: [จัดการผู้ใช้และส่งอีเมลยืนยัน](https://firebase.google.com/docs/auth/flutter/manage-users)

## 7. รูปแบบข้อมูล

```text
deviceMembers/{deviceId}/{userUid}: true
deviceWriters/{deviceId}/{deviceIdentityUid}: true
devices/{deviceId}/latest
devices/{deviceId}/history/{uniqueReadingId}
devices/{deviceId}/status/lastSeen
devices/{deviceId}/settings   # เตรียม Rules; ยังไม่ซิงก์กับ settings ในเครื่อง
```

ตัวอย่าง latest และ history แต่ละรายการ (timestamp เป็น Unix milliseconds UTC ต้องเป็นเวลาปัจจุบัน ไม่ใช่ string):

```json
{
  "timestamp": 1797166800000,
  "ph": 7.2,
  "temperature": 27.5,
  "phSensorOk": true,
  "temperatureSensorOk": true
}
```

**timestamp ในตัวอย่างเป็นเพียงรูปแบบ ห้ามคัดลอกเป็นค่าปัจจุบัน** ฝั่ง writer ให้ใช้ server timestamp ของ Firebase สำหรับเวลา และเขียน latest/history ใน atomic multi-location update เพื่อให้สองหน้ามีแหล่งข้อมูลสอดคล้องกัน รหัส history ต้องไม่ซ้ำ เมื่อเซนเซอร์เสียใช้ flag=false และละค่าของเซนเซอร์นั้น ไม่ส่ง NaN/Infinity เพราะ JSON ไม่รองรับ ฝั่งแอปจะคงรายการเซนเซอร์เสียใน History และเว้นกราฟตามพฤติกรรมเดิม

`status/lastSeen` เตรียม schema ไว้สำหรับฮาร์ดแวร์ สถานะ Online ในแอปปัจจุบันอิงการเชื่อมต่อ RTDB และอายุ latest ไม่ได้อ้างว่ามี heartbeat จาก ESP32 แล้ว

การตรวจด้วย Console สำหรับเริ่มต้น: ใช้อุปกรณ์ทดสอบแยกต่างหาก เช่น `test_water_001` เพิ่ม membership ให้บัญชีของคุณ เลือก ID นี้ในแอป แล้วเพิ่ม latest/history ที่ Console ด้วยค่าเวลาปัจจุบัน (`[DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()` ใน PowerShell) ข้อมูลนี้เป็น **ข้อมูลทดสอบที่ใส่เอง** ไม่ใช่หลักฐานว่าเซนเซอร์จริงส่งข้อมูล สำรวจ pH ต่ำ/สูง อุณหภูมิผิดปกติ flag=false และการหยุดส่งเกิน 15 วินาที หากต้องการแจ้งเตือนต้องส่งค่าปัจจุบันคนละ timestamp ต่อเนื่อง 3 ตัวอย่างตามเงื่อนไขเดิม

## 8. ทดสอบ Rules ในเครื่องโดยไม่มี Firebase Project

โฟลเดอร์ `firebase-tests` มี package-lock ล็อกเครื่องมือที่ใช้ตรวจไว้ (`firebase-tools 15.39.0`) เครื่องนี้มี Node 24 และ JDK23 ที่ผ่านการรันทดสอบแล้ว คำสั่งด้านล่างกำหนด Java เฉพาะ terminal ไม่แก้ Java ของระบบ:

```powershell
Set-Location 'H:\For Project\Appalication\application_smart_water_monitor\firebase-tests'
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-23'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
java -version
npm ci
npm test
npm run test:auth
```

ใช้ project ID `demo-smart-water-monitor` เท่านั้น ชุดทดสอบเริ่ม RTDB Emulator ที่ 127.0.0.1:9000 โหลด Rules สร้าง fixtures ทดสอบ แล้วหยุดเอง ไม่มีการ deploy Cloud การเรียกครั้งแรกดาวน์โหลด emulator binary ต้องมีอินเทอร์เน็ต ข้อความ permission_denied ในกรณีทดสอบที่ต้องปฏิเสธเป็นผลที่คาดไว้ ให้ดู pass/fail ท้ายรายงาน

CLI รุ่นที่ล็อกไว้เตือนว่ารุ่นถัดไปจะต้องการ JDK25 หากอัปเกรด CLI ให้ตรวจข้อกำหนดใหม่ เครื่องที่ไม่มี JDK23 ให้เลือก JDK ที่เข้ากันกับ CLI ที่ใช้งาน ไม่ควรยึดขั้นต่ำของเอกสารเก่าอย่างเดียว

คำสั่ง `npm run test:auth` ใช้ JavaScript SDK กับ Auth และ Database Emulator เพื่อตรวจการลงชื่อเข้าใช้ด้วยบัญชีทดสอบที่ผ่านการยืนยัน อ่าน latest และ history แล้วออกจากระบบและตรวจว่าอ่านต่อไม่ได้ การทดสอบนี้ผ่านแล้ว

มี optional FlutterFire SDK smoke test แยกคำสั่ง `npm run test:sdk` ต้องเพิ่ม Flutter ใน PATH ก่อน (`$env:PATH = "E:\SDK\flutter\bin;$env:PATH"`) ชุดนี้ใช้ Chrome/Wasm + Auth/RTDB Emulator และบัญชี demo ในเครื่อง ทดสอบการ login/ยืนยันอีเมล/read/logout โดยไม่ใช้ Cloud แต่ **รอบนี้ยังยืนยันผลไม่ได้** เพราะ Chrome test runner รายงาน `Iframe JS Execution Stalled` ก่อนเริ่มกรณีทดสอบ หากพบอาการนี้ให้หยุดด้วย Ctrl+C ไม่ถือว่าผ่าน ชุด `flutter test` ปกติรัน unit/widget/regression และข้าม SDK smoke ที่ต้องเปิด Emulator โดยตั้งใจ ส่วน `npm test` ของ Rules ผ่านแล้วบน Emulator จริง

อ้างอิง: [ติดตั้ง Local Emulator Suite](https://firebase.google.com/docs/emulator-suite/install_and_configure), [ทดสอบ Security Rules](https://firebase.google.com/docs/rules/unit-tests)

### เปิด Flutter กับ Emulator (ทางเลือก)

ใช้สำเนา config สำหรับ UI เพื่อไม่เปลี่ยน config ชุดทดสอบ:

```powershell
# จาก root โปรเจกต์
$localConfig = Get-Content firebase.json -Raw | ConvertFrom-Json
$localConfig.emulators.ui.enabled = $true
$localConfig | ConvertTo-Json -Depth 10 | Set-Content firebase.local.json
Set-Location firebase-tests
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-23'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
npx --no-install firebase emulators:start --project demo-smart-water-monitor --only auth,database --config ../firebase.local.json
```

เปิด Emulator UI ตาม URL ที่ CLI แสดง สร้างบัญชี Email/Password ทดสอบใน Authentication และกำหนดสถานะ emailVerified ให้ true ในข้อมูลบัญชีทดสอบผ่าน UI จากนั้นเพิ่ม deviceMembers และข้อมูล latest/history ผ่านหน้า Database ตาม schema ข้างบน UI เป็นเครื่องมือ Admin สำหรับข้อมูลท้องถิ่นนี้เท่านั้น ถ้า UI รุ่นที่ใช้ไม่มีตัวเลือก verified ให้ลงชื่อเข้าแอป กดส่งอีเมลยืนยัน แล้วเปิดลิงก์ยืนยันที่ Auth Emulator พิมพ์ใน terminal แทนการรอจดหมายจริง

เปิด terminal อีกหน้าจาก root:

```powershell
flutter run -d chrome --web-port 7358 --dart-define=FIREBASE_EMULATORS=true
```

โหมดนี้ใช้ config demo ที่เตรียมไว้ ไม่ต้องรัน FlutterFire configure และไม่มีการส่งข้อมูลไปโปรเจกต์จริง รองรับเฉพาะ debug build สำหรับ Android emulator ใช้ `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2` และปรับ host binding ของ emulator config เฉพาะแวดล้อมพัฒนาที่เข้าถึงจาก Android emulator ได้; การต่อ HTTP ภายใน Android อาจต้องอนุญาต cleartext เฉพาะ debug การทดสอบรอบนี้ยืนยัน Web build/Flutter tests และ RTDB Rules ยังไม่ได้ยืนยันการรัน Android จริง

อย่ารัน `npm test` พร้อม emulator อีกชุดที่ใช้ port 9000 เพราะ port จะชน ปิดชุดเดิมด้วย Ctrl+C ก่อน ฐานข้อมูล emulator ปกติเป็นข้อมูลชั่วคราว ต้อง seed ใหม่หลัง restart หากไม่ได้ใช้ export/import

## 9. ตรวจงานหลังตั้งค่า

```powershell
flutter analyze
flutter test
flutter build web --no-web-resources-cdn
```

ทดสอบบัญชียังไม่ยืนยัน, บัญชีไม่มี membership, อุปกรณ์ไม่มี latest, การตัดอินเทอร์เน็ต, เซนเซอร์เสีย, เปลี่ยน ID, logout และกลับ Simulation ด้วย เมื่อ logout ใน Hardware แอปต้องล้างข้อมูลของบัญชีเก่า; เมื่อสลับบัญชี query เก่าต้องไม่กลับมาเติม History

เมื่อเพิกถอนสมาชิก Rules จะปฏิเสธ stream/query ถัดไป แอปแสดง Offline/permission error แต่ประวัติที่ได้รับมาแล้วใน session เดิมอาจยังอยู่จน logout หรือสลับ source; Rules ไม่สามารถลบข้อมูลที่ผู้ใช้เคยรับไปแล้วได้

## 10. ปัญหาที่พบบ่อย

| อาการ | วิธีตรวจ |
|---|---|
| ยังไม่ได้ตั้งค่า Firebase | รัน FlutterFire configure สำหรับโปรเจกต์ที่เลือก แล้ว restart แอป |
| ไม่มี databaseURL | ใช้ URL จาก RTDB Console ผ่าน dart-define ทั้ง run และ build |
| ลงชื่อเข้าใช้ไม่ได้ | เปิด Email/Password, ตรวจโปรเจกต์/บัญชี/รหัสผ่านและเครือข่าย ไม่ต้องเปิด Rules สาธารณะ |
| ยังไม่ผ่านยืนยันอีเมล | เปิดลิงก์แล้วกดตรวจสอบการยืนยันอีกครั้งเพื่อ refresh token |
| permission-denied | ตรวจ deploy Rules, UID และ deviceMembers ของ deviceId นั้น รวมถึง email_verified |
| latest ว่าง / Offline | ตรวจ schema, เวลาเครื่อง, timestamp มิลลิวินาที และข้อมูลที่อุปกรณ์ส่ง |
| History ไม่โหลด | ตรวจ index, สิทธิ์, query และเครือข่าย; หน้าจอแจ้ง history error แยกจาก latest |
| flutter pub get แจ้ง symlink | Windows เครื่องนี้พบข้อจำกัดการสร้าง symlink สำหรับ plugin symlink ผู้ใช้เปิด Settings → System → Advanced / For developers → Developer Mode ตามรุ่น Windows แล้วรันใหม่ การทดสอบรอบนี้ใช้ dependencies ที่ resolve แล้วร่วมกับ --no-pub สำหรับ Web โดยไม่ได้เปลี่ยนการตั้งค่า OS |
| ต้องการทดสอบจากโทรศัพท์จริง | ต้องตั้งค่า network/debug ให้เข้าถึง emulator หรือใช้ Cloud ที่ตั้งค่าแล้ว; localhost ของโทรศัพท์คือโทรศัพท์เอง |

เริ่มจาก Web ได้ก่อน ไม่ต้องแก้ OS เพื่ออ่านโค้ด/คู่มือ และ Simulation ยังคงใช้งานได้เสมอ
