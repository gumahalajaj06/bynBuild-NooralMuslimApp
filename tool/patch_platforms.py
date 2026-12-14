"""يُشغَّل بعد `flutter create` لإضافة الأذونات وإعدادات المنصات."""
import re, pathlib

# ---------- Android ----------
m = pathlib.Path("android/app/src/main/AndroidManifest.xml")
x = m.read_text(encoding="utf-8")
perms = [
    "android.permission.INTERNET",
    "android.permission.ACCESS_FINE_LOCATION",
    "android.permission.ACCESS_COARSE_LOCATION",
    "android.permission.VIBRATE",
    "android.permission.POST_NOTIFICATIONS",
    "android.permission.RECEIVE_BOOT_COMPLETED",
    "android.permission.SCHEDULE_EXACT_ALARM",
    "android.permission.WAKE_LOCK",
    "android.permission.FOREGROUND_SERVICE",
    "android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK",
]
add = "".join(
    f'    <uses-permission android:name="{p}"/>\n' for p in perms if p not in x
)
x = x.replace("<application", add + "    <application", 1)
x = re.sub(r'android:label="[^"]*"', 'android:label="NOOR"', x, count=1)
receivers = """
        <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true">
            <intent-filter>
                <action android:name="android.media.browse.MediaBrowserService" />
            </intent-filter>
        </service>
        <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MEDIA_BUTTON" />
            </intent-filter>
        </receiver>
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED"/>
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED"/>
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON"/>
            </intent-filter>
        </receiver>
"""
if "ScheduledNotificationReceiver" not in x and "</application>" in x:
    x = x.replace("</application>", receivers + "    </application>", 1)
m.write_text(x, encoding="utf-8")

# ---- Gradle: core library desugaring (مطلوب لـ flutter_local_notifications) ----
kts = pathlib.Path("android/app/build.gradle.kts")
grv = pathlib.Path("android/app/build.gradle")
DESUGAR = "com.android.tools:desugar_jdk_libs:2.1.4"
if kts.exists():
    g = kts.read_text(encoding="utf-8")
    if "isCoreLibraryDesugaringEnabled" not in g:
        g = re.sub(r"(compileOptions\s*\{)", r"\1\n        isCoreLibraryDesugaringEnabled = true", g, count=1)
        g += '\ndependencies {\n    coreLibraryDesugaring("' + DESUGAR + '")\n}\n'
    kts.write_text(g, encoding="utf-8")
elif grv.exists():
    g = grv.read_text(encoding="utf-8")
    if "coreLibraryDesugaringEnabled" not in g:
        g = re.sub(r"(compileOptions\s*\{)", r"\1\n        coreLibraryDesugaringEnabled true", g, count=1)
        g += "\ndependencies {\n    coreLibraryDesugaring '" + DESUGAR + "'\n}\n"
    grv.write_text(g, encoding="utf-8")

# ---------- iOS ----------
p = pathlib.Path("ios/Runner/Info.plist")
t = p.read_text(encoding="utf-8")
keys = {
    "NSLocationWhenInUseUsageDescription":
        "نستخدم موقعك لحساب مواقيت الصلاة واتجاه القبلة بدقة.",
}
extra = "".join(
    f"\t<key>{k}</key>\n\t<string>{v}</string>\n"
    for k, v in keys.items() if k not in t
)
t = t.replace("</dict>\n</plist>", extra + "</dict>\n</plist>")
t = re.sub(
    r"(<key>CFBundleDisplayName</key>\s*<string>)[^<]*(</string>)",
    r"\1NOOR\2", t)
p.write_text(t, encoding="utf-8")
print("platform patch ok")

# ---------- MainActivity -> AudioServiceActivity (تشغيل في الخلفية) ----------
import glob, shutil
for f in glob.glob("android/app/src/main/kotlin/**/MainActivity.kt", recursive=True):
    k = pathlib.Path(f).read_text(encoding="utf-8")
    if "AudioServiceActivity" not in k:
        k = k.replace("import io.flutter.embedding.android.FlutterActivity",
                      "import com.ryanheise.audioservice.AudioServiceActivity")
        k = k.replace("FlutterActivity()", "AudioServiceActivity()")
        pathlib.Path(f).write_text(k, encoding="utf-8")

# ---------- iOS: Background audio ----------
t = p.read_text(encoding="utf-8")
if "UIBackgroundModes" not in t:
    t = t.replace("</dict>\n</plist>",
                  "\t<key>UIBackgroundModes</key>\n\t<array>\n\t\t<string>audio</string>\n\t</array>\n</dict>\n</plist>")
    p.write_text(t, encoding="utf-8")

# ---------- صوت الأذان الاختياري (Android) ----------
src = pathlib.Path("assets/adhan/adhan.mp3")
if src.exists():
    raw = pathlib.Path("android/app/src/main/res/raw")
    raw.mkdir(parents=True, exist_ok=True)
    shutil.copy(src, raw / "adhan.mp3")
    pathlib.Path("lib/adhan_flag.dart").write_text("const bool kHasAdhanSound = true;\n")
    print("adhan sound enabled")

# ---------- iOS: رفع الحد الأدنى إلى 13.0 (متطلب بعض الإضافات) ----------
pod = pathlib.Path("ios/Podfile")
if pod.exists():
    t = pod.read_text(encoding="utf-8")
    if re.search(r"^\s*#\s*platform :ios", t, re.M):
        t = re.sub(r"^\s*#\s*platform :ios.*$", "platform :ios, '13.0'", t, count=1, flags=re.M)
    elif re.search(r"^\s*platform :ios", t, re.M):
        t = re.sub(r"^\s*platform :ios.*$", "platform :ios, '13.0'", t, count=1, flags=re.M)
    else:
        t = "platform :ios, '13.0'\n" + t
    pod.write_text(t, encoding="utf-8")
pbx = pathlib.Path("ios/Runner.xcodeproj/project.pbxproj")
if pbx.exists():
    t = pbx.read_text(encoding="utf-8")
    t = re.sub(r"IPHONEOS_DEPLOYMENT_TARGET = [0-9.]+;", "IPHONEOS_DEPLOYMENT_TARGET = 13.0;", t)
    pbx.write_text(t, encoding="utf-8")
afi = pathlib.Path("ios/Flutter/AppFrameworkInfo.plist")
if afi.exists():
    t = afi.read_text(encoding="utf-8")
    t = re.sub(r"(<key>MinimumOSVersion</key>\s*<string>)[0-9.]+(</string>)", r"\g<1>13.0\2", t)
    afi.write_text(t, encoding="utf-8")
print("ios target ok")
