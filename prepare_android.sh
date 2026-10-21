#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

if ! command -v flutter >/dev/null 2>&1; then
  echo "Flutter tidak ditemukan di PATH. Atur Flutter SDK di Android Studio terlebih dahulu."
  exit 1
fi

echo "[1/4] Membuat konfigurasi Android sesuai Flutter SDK di komputer ini..."
flutter create . --platforms=android --org com.f1history --project-name f1_history

echo "[2/4] Menyiapkan izin internet dan nama aplikasi..."
python3 - <<'PY'
from pathlib import Path
import re
p = Path('android/app/src/main/AndroidManifest.xml')
s = p.read_text(encoding='utf-8')
if 'android.permission.INTERNET' not in s:
    s = re.sub(r'(<manifest[^>]*>)', r'\1\n    <uses-permission android:name="android.permission.INTERNET"/>', s, count=1)
s = re.sub(r'android:label="[^"]*"', 'android:label="F1 HISTORY"', s, count=1)
p.write_text(s, encoding='utf-8')
PY

echo "[3/4] Menyamakan native launch screen dengan splash F1 HISTORY..."
mkdir -p android/app/src/main/res/drawable
cat > android/app/src/main/res/drawable/launch_background.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item>
        <shape android:shape="rectangle">
            <solid android:color="#0B0B0F" />
        </shape>
    </item>
</layer-list>
XML
cat > android/app/src/main/res/drawable/transparent_splash_icon.xml <<'XML'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <solid android:color="@android:color/transparent" />
    <size android:width="1dp" android:height="1dp" />
</shape>
XML
# Some Flutter templates have v21 drawable.
mkdir -p android/app/src/main/res/drawable-v21
cp android/app/src/main/res/drawable/launch_background.xml android/app/src/main/res/drawable-v21/launch_background.xml

python3 - <<'PY'
from pathlib import Path
import re
for path in [Path('android/app/src/main/res/values/styles.xml'), Path('android/app/src/main/res/values-night/styles.xml')]:
    if not path.exists():
        continue
    s=path.read_text()
    s=re.sub(r'<item name="android:windowBackground">.*?</item>', '<item name="android:windowBackground">@drawable/launch_background</item>', s)
    path.write_text(s)
for folder in ['values-v31','values-night-v31']:
    d=Path('android/app/src/main/res')/folder
    d.mkdir(parents=True, exist_ok=True)
    p=d/'styles.xml'
    p.write_text('''<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <style name="LaunchTheme" parent="@android:style/Theme.Black.NoTitleBar">\n        <item name="android:windowSplashScreenBackground">#0B0B0F</item>\n        <item name="android:windowSplashScreenAnimatedIcon">@drawable/transparent_splash_icon</item>\n        <item name="android:windowSplashScreenIconBackgroundColor">#0B0B0F</item>\n        <item name="android:windowBackground">@drawable/launch_background</item>\n    </style>\n</resources>\n''')
PY

echo "[4/4] Mengambil dependency Flutter..."
flutter pub get

echo
echo "SELESAI. Splash native sekarang gelap lalu masuk ke intro F1 HISTORY yang lebih clean."
