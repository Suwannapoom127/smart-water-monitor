# Smart Water Monitor: development requirements

- พัฒนาต่อจาก Flutter project เดิม ห้ามสร้าง project ใหม่โดยไม่จำเป็น
- อธิบายวิธีใช้งานและข้อจำกัดเป็นภาษาไทยสำหรับผู้เริ่มต้น
- อ่าน README.md และ scp.md เป็นบริบทของโครงงาน งานแต่ละครั้งให้ยึดคำขอผู้ใช้ปัจจุบันเป็นหลัก
- รักษาการแยก Models, Repository, Services/Controller, Screens และ Widgets ใช้ null safety
- SDK ที่ตรวจครั้งแรก Flutter 3.50.3 / Dart 3.14.3, E:\SDK\flutter; Material UI ใช้ package:material_ui/material_ui.dart ตาม SDK นี้
- Simulation ต้องติดป้ายชัดเจน ไม่มีข้อมูลจำลองใน Hardware Mode; เปลี่ยนแหล่งข้อมูลต้องแยก latest/history/alerts
- ค่าเก่าหลัง 15 วินาทีเป็น Offline ห้ามแสดงเหมือนเป็นค่าปัจจุบัน; null/NaN/Infinity/sensor failure ห้ามสรุปว่าปกติ
- ความเป็นกรด/กลาง/ด่างแยกจากสถานะตามช่วงเป้าหมาย ห้ามสรุปความปลอดภัยของน้ำจาก pH/อุณหภูมิเพียงสองค่า
- ช่วงฟาร์มเป็นค่าสาธิต ปรับได้; pH 0–14 และ min < max; ห้ามบันทึกค่าที่ไม่ถูกต้อง
- Notification ต้องมี 3 ตัวอย่างต่อเนื่อง ป้องกันซ้ำขณะเหตุการณ์เดิม และใช้ Cooldown แยกประเภท Offline ใช้ heartbeat
- อย่าสร้าง alert ระหว่าง widget build หรือ re-render
- Settings ต้องเก็บข้าม session; history/alerts ปัจจุบันเก็บใน RAM ต้องบอกผู้ใช้อย่างตรงไปตรงมา
- Firebase/ESP32/FCM/Android deployment เป็น Phase ถัดไป ห้ามติดตั้ง credentials หรือทำ Public Read/Write
- ไม่ลบไฟล์ที่ไม่เกี่ยวข้อง ไม่ใช้บริการเสียเงินโดยไม่ได้รับอนุญาต
- หลังแก้โค้ดให้ dart format lib test, flutter analyze, flutter test และ flutter build web ตามความเหมาะสม
- แก้สาเหตุของปัญหา ห้ามลบ test หรือปิด linter เพื่อผ่านตรวจ และห้ามอ้างผลที่ยังไม่ได้รัน
- ทดสอบหน้าจอขนาดเล็ก Light/Dark Mode, offline, sensor failure และ source isolation เมื่อแก้ส่วนที่เกี่ยวข้อง
