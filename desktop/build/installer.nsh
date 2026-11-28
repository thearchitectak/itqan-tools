; اختصار ثانٍ على سطح المكتب يفتح مركز التنزيلات مباشرة (تحميل أحدث البلجنات بكود المستخدم)
!macro customInstall
  CreateShortCut "$DESKTOP\ITQAN Downloads.lnk" "$INSTDIR\${APP_EXECUTABLE_FILENAME}" "--open=downloads" "$INSTDIR\${APP_EXECUTABLE_FILENAME}" 0
  CreateShortCut "$SMPROGRAMS\ITQAN Downloads.lnk" "$INSTDIR\${APP_EXECUTABLE_FILENAME}" "--open=downloads" "$INSTDIR\${APP_EXECUTABLE_FILENAME}" 0
!macroend
!macro customUnInstall
  Delete "$DESKTOP\ITQAN Downloads.lnk"
  Delete "$SMPROGRAMS\ITQAN Downloads.lnk"
!macroend
