"""فحص مسبق سريع: يفشل مبكراً برسالة واضحة بدل خطأ غامض أثناء البناء."""
import os, re, sys, glob

errs = []
if not os.path.exists("pubspec.yaml"):
    print("::error::pubspec.yaml غير موجود في جذر المستودع. ارفع محتويات المجلد (وليس المجلد نفسه).")
    sys.exit(1)

spec = open("pubspec.yaml", encoding="utf-8").read()
for a in re.findall(r"asset:\s*(\S+)", spec):
    if not os.path.exists(a):
        errs.append(f"أصل مفقود في pubspec: {a}")
for key in ("assets/icon/icon.png", "assets/icon/icon_fg.png"):
    if not os.path.exists(key):
        errs.append(f"ملف مفقود: {key}")

for f in glob.glob("lib/**/*.dart", recursive=True):
    s = open(f, encoding="utf-8").read()
    t = re.sub(r"'(?:\\.|[^'\\\n])*'", "''", s)
    t = re.sub(r'"(?:\\.|[^"\\\n])*"', '""', t)
    for a, b in ("()", "[]", "{}"):
        if t.count(a) != t.count(b):
            errs.append(f"أقواس غير متوازنة {a}{b} في {f}")
    for m in re.findall(r"import '([^':]+\.dart)'", s):
        if not os.path.exists(os.path.normpath(os.path.join(os.path.dirname(f), m))):
            errs.append(f"استيراد مفقود في {f}: {m}")

if errs:
    for e in errs:
        print("::error::" + e)
    sys.exit(1)
print("preflight ok")
