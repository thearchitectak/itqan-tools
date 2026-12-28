# ITQ_RevitCore — قارئ مساقط Revit لأداة ITQ Plan Build

المصدر: `ItqRevit.cs` (namespace `ITQRevit4`) + مكتبة Clipper2 (Angus Johnson، رخصة Boost — `Clipper2_LICENSE.txt`).
الناتج: `plugins/max/ITQ_RevitCore_4.dll` (يُشحن داخل حزمة البلجن ويُحمَّل من مجلد ITQAN).

## البناء (أي جهاز عليه .NET SDK)
- يُبنى على مراجع .NET Framework 4.x الحقيقية (mscorlib / System / System.Core من
  `C:\Windows\Microsoft.NET\Framework64\v4.0.30319\`)، لا على مراجع Mono (أماكن الأنواع تختلف).
- في Clipper2: اسم الامتداد `EnsureCapacity` أُعيد تسميته إلى `EnsureCap` (وإلا يُستدعى أسلوب غير موجود في .NET 4.8).
```
csc -target:library -langversion:9 -optimize+ -nostdlib -noconfig
    -r:mscorlib.dll -r:System.dll -r:System.Core.dll
    -out:ITQ_RevitCore_4.dll ItqRevit.cs Clipper2Lib/*.cs
```
- عند أي تعديل: غيّر رقم النسخة في اسم الملف واسم الـ namespace معًا (_5 / ITQRevit5) لأن 3ds Max يبقي
  التجميعة القديمة محمّلة حتى يُغلق، ثم حدّث الاسمين في `ITQ_PlanBuild.ms`.
