/// Battery / autostart instructions per manufacturer: [urdu, english].
class OemGuide {
  final String name;
  final String ur;
  final String en;
  final bool hasAutostart;
  const OemGuide(this.name, this.ur, this.en, {this.hasAutostart = false});
}

OemGuide guideFor(String manufacturer) {
  final m = manufacturer.toLowerCase();
  if (m.contains('samsung')) {
    return const OemGuide(
      'Samsung',
      '1) سیٹنگز ▸ بیٹری ▸ بیک گراؤنڈ استعمال کی حدود: بیلورا کو "Sleeping apps" اور "Deep sleeping apps" سے نکالیں اور "Never sleeping apps" میں شامل کریں۔\n2) ایپ انفو ▸ بیٹری ▸ Unrestricted۔\n3) "Adaptive battery" بند کر دیں۔',
      '1) Settings > Battery > Background usage limits: remove Class Bell from "Sleeping apps" and "Deep sleeping apps", add it to "Never sleeping apps".\n2) App info > Battery > Unrestricted.\n3) Turn off "Adaptive battery".',
    );
  }
  if (m.contains('xiaomi') || m.contains('redmi') || m.contains('poco')) {
    return const OemGuide(
      'Xiaomi / Redmi / POCO',
      '1) سیکیورٹی ایپ ▸ پرمیشنز ▸ آٹو اسٹارٹ: بیلورا آن کریں۔\n2) ایپ انفو ▸ بیٹری سیور ▸ No restrictions۔\n3) ریسنٹ ایپس میں بیلورا کارڈ کو دبا کر رکھیں اور "Lock" کریں۔\n4) سیٹنگز ▸ ایپس ▸ بیلورا ▸ دیگر پرمیشنز: "Show on lock screen" اجازت دیں۔',
      '1) Security app > Permissions > Autostart: enable Class Bell.\n2) App info > Battery saver > No restrictions.\n3) In Recent apps, long-press the Class Bell card and tap "Lock".\n4) Settings > Apps > Class Bell > Other permissions: allow "Show on lock screen".',
      hasAutostart: true,
    );
  }
  if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) {
    return const OemGuide(
      'Oppo / Realme / OnePlus',
      '1) سیٹنگز ▸ بیٹری ▸ ایپ بیٹری مینجمنٹ ▸ بیلورا: Allow background activity اور Allow auto launch۔\n2) سیٹنگز ▸ ایپس ▸ آٹو لانچ: بیلورا آن کریں۔\n3) ریسنٹ ایپس میں بیلورا کو لاک کریں۔',
      '1) Settings > Battery > App battery management > Class Bell: allow background activity and auto launch.\n2) Settings > Apps > Auto launch: enable Class Bell.\n3) Lock Class Bell in Recent apps.',
      hasAutostart: true,
    );
  }
  if (m.contains('vivo') || m.contains('iqoo')) {
    return const OemGuide(
      'Vivo / iQOO',
      '1) سیٹنگز ▸ بیٹری ▸ بیک گراؤنڈ پاور کنزمپشن: بیلورا کو "Allow high background power consumption"۔\n2) آٹو اسٹارٹ مینجر میں بیلورا آن کریں۔\n3) ریسنٹ ایپس میں بیلورا کو لاک کریں۔',
      '1) Settings > Battery > Background power consumption: allow high background power consumption for Class Bell.\n2) Enable Class Bell in Autostart manager.\n3) Lock Class Bell in Recent apps.',
      hasAutostart: true,
    );
  }
  if (m.contains('huawei') || m.contains('honor')) {
    return const OemGuide(
      'Huawei / Honor',
      '1) سیٹنگز ▸ بیٹری ▸ ایپ لانچ ▸ بیلورا: Manage manually، پھر Auto-launch، Secondary launch اور Run in background تینوں آن کریں۔\n2) بیٹری آپٹیمائزیشن میں بیلورا کو "Don\'t allow" سے نکالیں۔',
      '1) Settings > Battery > App launch > Class Bell: Manage manually, then enable Auto-launch, Secondary launch and Run in background.\n2) Exclude Class Bell from battery optimisation.',
      hasAutostart: true,
    );
  }
  if (m.contains('tecno') || m.contains('infinix') || m.contains('itel') || m.contains('transsion')) {
    return const OemGuide(
      'Tecno / Infinix / itel',
      '1) فون ماسٹر ▸ آٹو اسٹارٹ: بیلورا آن کریں۔\n2) سیٹنگز ▸ بیٹری ▸ بیلورا ▸ No restrictions۔\n3) ریسنٹ ایپس میں بیلورا کو لاک کریں۔',
      '1) Phone Master > Autostart: enable Class Bell.\n2) Settings > Battery > Class Bell > No restrictions.\n3) Lock Class Bell in Recent apps.',
      hasAutostart: true,
    );
  }
  return OemGuide(
    manufacturer.isEmpty ? 'Android' : manufacturer,
    '',
    '',
  );
}
