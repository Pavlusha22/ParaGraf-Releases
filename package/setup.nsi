Unicode true
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ParaGraf"
Name "ParaGraf ${VERSION}"
OutFile "${BUILD}/ParaGraf-${VERSION}-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\ParaGraf"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID zlib
BrandingText "ParaGraf · ${VERSION}"
!define MUI_ICON "${BUILD}/app/ParaGraf.ico"
!define MUI_UNICON "${BUILD}/app/ParaGraf.ico"
!define MUI_ABORTWARNING
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN
!define MUI_FINISHPAGE_RUN_FUNCTION LaunchApp
!define MUI_FINISHPAGE_SHOWREADME "ParaGraf"
!define MUI_FINISHPAGE_SHOWREADME_TEXT "$(Shortcut)"
!define MUI_FINISHPAGE_SHOWREADME_FUNCTION AddShortcut
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "Ukrainian"
!insertmacro MUI_LANGUAGE "Russian"
LangString Shortcut ${LANG_UKRAINIAN} "Створити ярлик на робочому столі"
LangString Shortcut ${LANG_RUSSIAN} "Создать ярлык на рабочем столе"
LangString Busy ${LANG_UKRAINIAN} "Закрийте ParaGraf через меню біля годинника та повторіть спробу."
LangString Busy ${LANG_RUSSIAN} "Закройте ParaGraf через меню рядом с часами и повторите попытку."
LangString Other ${LANG_UKRAINIAN} "Виберіть окрему папку для ParaGraf."
LangString Other ${LANG_RUSSIAN} "Выберите отдельную папку для ParaGraf."
LangString Keep ${LANG_UKRAINIAN} "Видалити також профіль, сеанси й розклад? Дані в OneDrive залишаться без змін."
LangString Keep ${LANG_RUSSIAN} "Удалить также профиль, сеансы и расписание? Данные в OneDrive останутся без изменений."
Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK "Windows x64"
    Abort
  ${EndIf}
  ${GetParameters} $0
  ${If} $0 == "/UPDATE"
    Sleep 1800
  ${EndIf}
FunctionEnd
Function LaunchApp
  SetOutPath "$INSTDIR\app"
  Exec '"$INSTDIR\app\pythonw.exe" -m paragraf'
FunctionEnd
Function AddShortcut
  SetOutPath "$INSTDIR\app"
  CreateShortcut "$DESKTOP\ParaGraf.lnk" "$INSTDIR\app\pythonw.exe" "-m paragraf" "$INSTDIR\app\ParaGraf.ico"
FunctionEnd
Section
  SetShellVarContext current
  IfFileExists "$INSTDIR\app\.pg-runtime" managed
  IfFileExists "$INSTDIR\*.*" conflict ready
  conflict:
    MessageBox MB_OK|MB_ICONSTOP "$(Other)" /SD IDOK
    Abort
  managed:
    IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.lock" 0 ready
    MessageBox MB_RETRYCANCEL "$(Busy)" /SD IDCANCEL IDRETRY managed
    Abort
  ready:
  IfFileExists "$INSTDIR\app.next\*.*" conflict
  IfFileExists "$INSTDIR\app.old\*.*" conflict
  SetOutPath "$INSTDIR\app.next"
  File /r "${BUILD}/app/*"
  SetOutPath "$INSTDIR"
  ClearErrors
  IfFileExists "$INSTDIR\app\.pg-runtime" 0 install
  Rename "$INSTDIR\app" "$INSTDIR\app.old"
  IfErrors failed
  install:
  ClearErrors
  Rename "$INSTDIR\app.next" "$INSTDIR\app"
  IfErrors 0 installed
  Rename "$INSTDIR\app.old" "$INSTDIR\app"
  failed:
  IfFileExists "$INSTDIR\app.next\.pg-runtime" 0 +2
  RMDir /r "$INSTDIR\app.next"
  MessageBox MB_OK|MB_ICONSTOP "$(Busy)" /SD IDOK
  Abort
  installed:
  IfFileExists "$INSTDIR\app.old\.pg-runtime" 0 +2
  RMDir /r "$INSTDIR\app.old"
  Delete "$LOCALAPPDATA\ParaGraf\github-dev.dpapi"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateDirectory "$LOCALAPPDATA\ParaGraf\installers"
  ReadRegStr $0 HKCU "${KEY}" "DisplayVersion"
  ${If} $0 != ""
  ${AndIf} $0 != "${VERSION}"
    FileOpen $1 "$LOCALAPPDATA\ParaGraf\installers\previous" w
    FileWrite $1 "$0"
    FileClose $1
  ${EndIf}
  StrCpy $2 "$LOCALAPPDATA\ParaGraf\installers\ParaGraf-${VERSION}-Setup.exe"
  ${If} $EXEPATH != $2
    System::Call 'kernel32::CopyFileW(w "$EXEPATH", w r2, i 0)i.r3'
  ${EndIf}
  WriteRegStr HKCU "${KEY}" "DisplayName" "ParaGraf"
  WriteRegStr HKCU "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr HKCU "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${KEY}" "DisplayIcon" "$INSTDIR\app\ParaGraf.ico"
  WriteRegStr HKCU "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  SetOutPath "$INSTDIR\app"
  CreateShortcut "$SMPROGRAMS\ParaGraf.lnk" "$INSTDIR\app\pythonw.exe" "-m paragraf" "$INSTDIR\app\ParaGraf.ico"
SectionEnd
Section "Uninstall"
  SetShellVarContext current
  IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.lock" 0 clean
    MessageBox MB_OK "$(Busy)" /SD IDOK
    Abort
  clean:
  IfFileExists "$INSTDIR\app\.pg-runtime" 0 +2
  RMDir /r "$INSTDIR\app"
  Delete "$SMPROGRAMS\ParaGraf.lnk"
  Delete "$DESKTOP\ParaGraf.lnk"
  Delete "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${KEY}"
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "ParaGraf"
  RMDir /r "$LOCALAPPDATA\ParaGraf\installers"
  IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.sqlite3" 0 keep
  MessageBox MB_YESNO|MB_DEFBUTTON2 "$(Keep)" /SD IDNO IDNO keep
    Delete "$LOCALAPPDATA\ParaGraf\paragraf.sqlite3*"
    Delete "$LOCALAPPDATA\ParaGraf\paragraf-v*.sqlite3"
    Delete "$LOCALAPPDATA\ParaGraf\github-dev.dpapi"
    IfFileExists "$LOCALAPPDATA\ParaGraf\telegram-web\.paragraf-profile" 0 +2
    RMDir /r "$LOCALAPPDATA\ParaGraf\telegram-web"
    IfFileExists "$LOCALAPPDATA\ParaGraf\onedrive-web\.paragraf-profile" 0 +2
    RMDir /r "$LOCALAPPDATA\ParaGraf\onedrive-web"
    RMDir "$LOCALAPPDATA\ParaGraf"
  keep:
SectionEnd
