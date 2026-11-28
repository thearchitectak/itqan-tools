// الإصدارات المدعومة لكل أداة تعمل داخل البرامج (مصدر واحد يُعرض في الموقع وفي الملفات)
export const COMPAT = {
  'max-plugins': { app: '3ds Max', from: 2016, to: 2027, extra: 'Corona و V-Ray وأي ريندر' },
  'plugin-maker': { app: '3ds Max', from: 2020, to: 2027, extra: 'البلجنز الناتجة MAXScript' },
  'project-manager': { app: '3ds Max', from: 2025, to: 2027, extra: 'Python 3 و PySide6 المضمّنان في ماكس — والبرنامج المستقل: Windows 10 / 11 (64-bit)' },
  'mat-studio': { app: '3ds Max', from: 2016, to: 2027, extra: 'Corona (كل الإصدارات) و V-Ray 3 فأحدث — استيراد الموديلات: 2017 فأحدث' },
  'tex-maps': { app: '3ds Max', from: 2016, to: 2027, extra: 'Corona (كل الإصدارات) و V-Ray 3 فأحدث' },
  'lighting': { app: '3ds Max', from: 2016, to: 2027, extra: 'Corona (كل الإصدارات) و V-Ray 3 فأحدث' },
  'revit-tools': { app: 'Revit', from: 2019, to: 2026, extra: 'مع pyRevit 4.8 أو أحدث — الأسقف المعلقة وتصدير PDF: Revit 2022 فأحدث' },
  'desktop-app': { app: 'Windows', from: '10', to: 11, extra: '64-bit' },
  'ps-library': { app: 'Photoshop', from: 'CS6', to: 2026, extra: 'على ويندوز وماك، وتعمل لوحات الألوان أيضًا في إليستريتور وإن ديزاين' },
  'ps-patterns': { app: 'Photoshop', from: 'CS6', to: 2026, extra: 'على ويندوز وماك' },
  'ps-brushes': { app: 'Photoshop', from: 'CS6', to: 2026, extra: 'على ويندوز وماك' },
  'ps-styles': { app: 'Photoshop', from: 'CS6', to: 2026, extra: 'على ويندوز وماك — يُشغَّل السكربت من File ← Scripts' },
};
export const compatText = (id) => { const c = COMPAT[id]; return c ? `${c.app} ${c.from} – ${c.to}` : ''; };
