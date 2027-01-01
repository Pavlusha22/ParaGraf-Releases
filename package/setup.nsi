Unicode true
!include "nsDialogs.nsh"
!include "MUI2.nsh"
!include "FileFunc.nsh"
!include "LogicLib.nsh"
!include "x64.nsh"
!define KEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ParaGraf"
Name "ParaGraf ${VERSION}"
OutFile "${BUILD}\ParaGraf-${VERSION}-Setup.exe"
InstallDir "$LOCALAPPDATA\Programs\ParaGraf"
InstallDirRegKey HKCU "${KEY}" "InstallLocation"
RequestExecutionLevel user
SetCompressor /SOLID zlib
BrandingText "ParaGraf · ${VERSION}"
!define MUI_ICON "${BUILD}\app\ParaGraf.ico"
!define MUI_UNICON "${BUILD}\app\ParaGraf.ico"
!define MUI_ABORTWARNING

Var scope
Var personal
Var shared
Var child
Var nonce
Var locale
Var old
Var updating
Var autoRestart
Var updateLang
Var nextDir
Var backupDir
!define MUI_WELCOMEFINISHPAGE_BITMAP "${BUILD}\app\wizard.bmp"
!define MUI_HEADERIMAGE
!define MUI_HEADERIMAGE_RIGHT
!define MUI_HEADERIMAGE_BITMAP "${BUILD}\app\header.bmp"
!define MUI_LANGDLL_WINDOWTITLE "ParaGraf"
!define MUI_LANGDLL_INFO "Оберіть мову / Выберите язык"
!insertmacro MUI_PAGE_WELCOME
Page custom ScopePage ScopeLeave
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
LangString Shortcut ${LANG_UKRAINIAN} "Ярлик на робочому столі"
LangString Shortcut ${LANG_RUSSIAN} "Ярлык на рабочем столе"
LangString Busy ${LANG_UKRAINIAN} "Закрийте ParaGraf через меню біля годинника та повторіть спробу."
LangString Busy ${LANG_RUSSIAN} "Закройте ParaGraf через меню рядом с часами и повторите попытку."
LangString Other ${LANG_UKRAINIAN} "Виберіть окрему папку для ParaGraf."
LangString Other ${LANG_RUSSIAN} "Выберите отдельную папку для ParaGraf."
LangString Existing ${LANG_UKRAINIAN} "Тут уже встановлено ParaGraf з іншими параметрами доступу. Оновити програму, зберігши попередній режим встановлення?"
LangString Existing ${LANG_RUSSIAN} "Здесь уже установлен ParaGraf с другими параметрами доступа. Обновить программу, сохранив прежний режим установки?"
LangString SettingsError ${LANG_UKRAINIAN} "Не вдалося визначити режим встановлення. Перевірте файл $INSTDIR\app\setup.ini."
LangString SettingsError ${LANG_RUSSIAN} "Не удалось определить режим установки. Проверьте файл $INSTDIR\app\setup.ini."
LangString Keep ${LANG_UKRAINIAN} "Видалити також профіль, сеанси й розклад? Дані в OneDrive залишаться без змін."
LangString Keep ${LANG_RUSSIAN} "Удалить также профиль, сеансы и расписание? Данные в OneDrive останутся без изменений."
LangString ScopeTitle ${LANG_UKRAINIAN} "Кому встановити ParaGraf?"
LangString ScopeTitle ${LANG_RUSSIAN} "Для кого установить ParaGraf?"
LangString Personal ${LANG_UKRAINIAN} "Тільки для мене"
LangString Personal ${LANG_RUSSIAN} "Только для меня"
LangString Shared ${LANG_UKRAINIAN} "Для всіх користувачів (потрібні права адміністратора)"
LangString Shared ${LANG_RUSSIAN} "Для всех пользователей (нужны права администратора)"
LangString Failed ${LANG_UKRAINIAN} "Не вдалося встановити ParaGraf. Перевірте права на папку."
LangString Failed ${LANG_RUSSIAN} "Не удалось установить ParaGraf. Проверьте права на папку."

Function .onInit
  ${IfNot} ${RunningX64}
    MessageBox MB_OK "Windows x64" /SD IDOK
    Abort
  ${EndIf}
  StrCpy $scope "user"
  ReadRegStr $1 HKCU "${KEY}" "InstallLocation"
  ReadRegStr $2 HKLM "${KEY}" "InstallLocation"
  ${If} $1 == ""
  ${AndIf} $2 != ""
  ${AndIf} $INSTDIR == "$LOCALAPPDATA\Programs\ParaGraf"
    StrCpy $scope "all"
    StrCpy $INSTDIR $2
  ${EndIf}
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/ALLUSERS" $3
  ${IfNot} ${Errors}
    StrCpy $scope "all"
    ${If} $INSTDIR == "$LOCALAPPDATA\Programs\ParaGraf"
      StrCpy $INSTDIR "$PROGRAMFILES64\ParaGraf"
    ${EndIf}
  ${EndIf}
  ClearErrors
  ${GetOptions} $0 "/UPDATE" $3
  ${IfNot} ${Errors}
    StrCpy $updating 1
    ReadINIStr $3 "$INSTDIR\app\setup.ini" "setup" "scope"
    ${If} $3 == "all"
    ${OrIf} $3 == "user"
      StrCpy $scope $3
    ${EndIf}
    ReadINIStr $3 "$INSTDIR\app\setup.ini" "setup" "langid"
    StrCmp $3 "" +2
    StrCpy $LANGUAGE $3
    ${GetOptions} $0 "/UILANG=" $updateLang
    ${If} $updateLang == "ru"
      StrCpy $LANGUAGE ${LANG_RUSSIAN}
    ${ElseIf} $updateLang == "uk"
      StrCpy $LANGUAGE ${LANG_UKRAINIAN}
    ${EndIf}
    ${IfNot} ${Silent}
      StrCpy $autoRestart 1
      SetSilent silent
      StrCpy $updateLang "uk"
      ${If} $LANGUAGE == ${LANG_RUSSIAN}
        StrCpy $updateLang "ru"
      ${EndIf}
      InitPluginsDir
      File /oname=$PLUGINSDIR\Progress.exe "${BUILD}\app\ParaGraf.exe"
      System::Call 'kernel32::GetCurrentProcessId() i.r3'
      Exec '"$PLUGINSDIR\Progress.exe" --updating-$updateLang $3'
    ${EndIf}
    StrCpy $3 100
    waitExit:
      IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.lock" 0 stopped
      Sleep 150
      IntOp $3 $3 - 1
      IntCmp $3 0 stopped stopped waitExit
    stopped:
    Sleep 600
  ${EndIf}
  ClearErrors
  ${GetOptions} $0 "/CHILD=" $nonce
  ${IfNot} ${Errors}
    StrCpy $child 1
    ${GetOptions} $0 "/SCOPE=" $scope
    ${GetOptions} $0 "/LANGID=" $LANGUAGE
    ${GetOptions} $0 "/LOCALE=" $locale
    Return
  ${EndIf}
  ${IfNot} ${Silent}
    !insertmacro MUI_LANGDLL_DISPLAY
  ${EndIf}
  StrCpy $locale "uk"
  ${If} $LANGUAGE == ${LANG_RUSSIAN}
    StrCpy $locale "ru"
  ${EndIf}
  ${If} ${Silent}
  ${AndIf} $updating == 1
    StrCpy $locale "keep"
  ${EndIf}
FunctionEnd

Function ScopePage
  ${If} $updating == 1
    Abort
  ${EndIf}
  !insertmacro MUI_HEADER_TEXT "$(ScopeTitle)" " "
  nsDialogs::Create 1018
  Pop $0
  ${NSD_CreateRadioButton} 0 12u 100% 18u "$(Personal)"
  Pop $personal
  ${NSD_CreateRadioButton} 0 36u 100% 24u "$(Shared)"
  Pop $shared
  ${If} $scope == "all"
    ${NSD_Check} $shared
  ${Else}
    ${NSD_Check} $personal
  ${EndIf}
  nsDialogs::Show
FunctionEnd

Function ScopeLeave
  ${NSD_GetState} $shared $0
  ${If} $0 == ${BST_CHECKED}
  ${AndIf} $scope != "all"
    StrCpy $scope "all"
    ReadRegStr $INSTDIR HKLM "${KEY}" "InstallLocation"
    ${If} $INSTDIR == ""
      StrCpy $INSTDIR "$PROGRAMFILES64\ParaGraf"
    ${EndIf}
  ${ElseIf} $0 != ${BST_CHECKED}
  ${AndIf} $scope != "user"
    StrCpy $scope "user"
    ReadRegStr $INSTDIR HKCU "${KEY}" "InstallLocation"
    ${If} $INSTDIR == ""
      StrCpy $INSTDIR "$LOCALAPPDATA\Programs\ParaGraf"
    ${EndIf}
  ${EndIf}
FunctionEnd

Function CanInstall
  UserInfo::GetAccountType
  Pop $0
  ${If} $0 == "Admin"
    Return
  ${EndIf}
  ${If} $child == 1
    Abort
  ${EndIf}
  ${If} $scope != "all"
    ClearErrors
    CreateDirectory "$INSTDIR"
    IfErrors elevate
    GetTempFileName $0 "$INSTDIR"
    IfErrors elevate
    Delete "$0"
    Return
  ${EndIf}
  elevate:
  System::Call 'kernel32::GetTickCount() i.r0'
  StrCpy $nonce $0
  ClearErrors
  ExecShellWait "runas" "$EXEPATH" '/S /CHILD=$nonce /SCOPE=$scope /LANGID=$LANGUAGE /LOCALE=$locale /D=$INSTDIR' SW_SHOWNORMAL
  IfErrors denied
  ReadINIStr $0 "$INSTDIR\app\setup.ini" "setup" "completed"
  StrCmp $0 $nonce 0 denied
  StrCpy $child "done"
  Return
  denied:
  MessageBox MB_OK|MB_ICONSTOP "$(Failed)" /SD IDOK
  Abort
FunctionEnd
Function .onInstFailed
  StrCmp $autoRestart 1 0 endFailure
  MessageBox MB_OK|MB_ICONSTOP "$(Failed)"
  endFailure:
FunctionEnd
Function LaunchApp
  SetOutPath "$INSTDIR\app"
  Exec '"$INSTDIR\app\ParaGraf.exe"'
FunctionEnd
Function AddShortcut
  SetOutPath "$INSTDIR\app"
  CreateShortcut "$DESKTOP\ParaGraf.lnk" "$INSTDIR\app\ParaGraf.exe" "" "$INSTDIR\app\ParaGraf.ico"
FunctionEnd
Section
  SetShellVarContext current
  IfFileExists "$INSTDIR\app\.pg-runtime" managed
  IfFileExists "$INSTDIR\*.*" conflict ready
  conflict:
    MessageBox MB_OK|MB_ICONSTOP "$(Other)" /SD IDOK
    Abort
  managed:
    StrCmp $child 1 ready
    IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.lock" 0 ready
    MessageBox MB_RETRYCANCEL "$(Busy)" /SD IDCANCEL IDRETRY managed
    Abort
  ready:
  ReadINIStr $0 "$INSTDIR\app\setup.ini" "setup" "scope"
  StrCmp $0 "" scopeReady
  StrCmp $0 $scope scopeReady
  StrCmp $0 "all" existingScope
  StrCmp $0 "user" existingScope
  MessageBox MB_OK|MB_ICONSTOP "$(SettingsError)" /SD IDOK
  Abort
  existingScope:
    ; Only the original process can choose scope, never an elevated child.
    StrCmp $child 1 invalidScope
    MessageBox MB_YESNO|MB_DEFBUTTON2|MB_ICONQUESTION "$(Existing)" /SD IDNO IDYES reuseScope
    Abort
    invalidScope:
    MessageBox MB_OK|MB_ICONSTOP "$(SettingsError)" /SD IDOK
    Abort
    reuseScope:
    StrCpy $scope $0
  scopeReady:
  ReadRegStr $old HKCU "${KEY}" "DisplayVersion"
  ${If} $scope == "all"
    ReadRegStr $old HKLM "${KEY}" "DisplayVersion"
  ${EndIf}
  Call CanInstall
  StrCmp $child "done" register
  ; Reserve a new staging directory next to the installation. Never reuse or
  ; erase staging/backup folders left behind by an earlier installer.
  ClearErrors
  CreateDirectory "$INSTDIR"
  IfErrors stagingFailed
  GetTempFileName $nextDir "$INSTDIR"
  IfErrors stagingFailed
  Delete "$nextDir"
  IfErrors stagingFailed
  StrCpy $backupDir "$nextDir.old"
  IfFileExists "$backupDir" stagingFailed
  CreateDirectory "$nextDir"
  IfErrors stagingFailed
  Goto unpack
  stagingFailed:
    MessageBox MB_OK|MB_ICONSTOP "$(Failed)" /SD IDOK
    Abort
  unpack:
  SetOutPath "$nextDir"
  File /r "${BUILD}\app\*"
  SetOutPath "$INSTDIR"
  ClearErrors
  IfFileExists "$INSTDIR\app\.pg-runtime" 0 install
  Rename "$INSTDIR\app" "$backupDir"
  IfErrors failed
  install:
  ClearErrors
  Rename "$nextDir" "$INSTDIR\app"
  IfErrors 0 installed
  Rename "$backupDir" "$INSTDIR\app"
  failed:
  IfFileExists "$nextDir\.pg-runtime" 0 +2
  RMDir /r "$nextDir"
  MessageBox MB_OK|MB_ICONSTOP "$(Busy)" /SD IDOK
  Abort
  installed:
  IfFileExists "$backupDir\.pg-runtime" 0 +2
  RMDir /r "$backupDir"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  FileOpen $0 "$INSTDIR\app\setup.ini" w
  FileWrite $0 "[setup]$\r$\nlanguage=$locale$\r$\nscope=$scope$\r$\nlangid=$LANGUAGE$\r$\n"
  FileClose $0
  register:
  ${If} $scope == "all"
    StrCmp $child "done" cache
    SetShellVarContext all
  ${Else}
    StrCmp $child 1 complete
  ${EndIf}
  WriteRegStr SHCTX "${KEY}" "DisplayName" "ParaGraf"
  WriteRegStr SHCTX "${KEY}" "DisplayVersion" "${VERSION}"
  WriteRegStr SHCTX "${KEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr SHCTX "${KEY}" "DisplayIcon" "$INSTDIR\app\ParaGraf.exe"
  WriteRegStr SHCTX "${KEY}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
  SetOutPath "$INSTDIR\app"
  CreateShortcut "$SMPROGRAMS\ParaGraf.lnk" "$INSTDIR\app\ParaGraf.exe" "" "$INSTDIR\app\ParaGraf.ico"
  IfFileExists "$DESKTOP\ParaGraf.lnk" 0 +2
  Call AddShortcut
  complete:
  ${If} $child == 1
    WriteINIStr "$INSTDIR\app\setup.ini" "setup" "completed" "$nonce"
    Goto done
  ${EndIf}
  cache:
  SetShellVarContext current
  Delete "$LOCALAPPDATA\ParaGraf\github-dev.dpapi"
  CreateDirectory "$LOCALAPPDATA\ParaGraf\installers"
  StrCpy $0 $old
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
  done:
  StrCmp $autoRestart 1 0 +2
  Call LaunchApp
SectionEnd

Function un.onInit
  ReadINIStr $scope "$INSTDIR\app\setup.ini" "setup" "scope"
  ReadINIStr $LANGUAGE "$INSTDIR\app\setup.ini" "setup" "langid"
FunctionEnd

Section "Uninstall"
  SetShellVarContext current
  SetOutPath "$TEMP"
  StrCpy $child 0
  ${GetParameters} $0
  ClearErrors
  ${GetOptions} $0 "/FILESONLY" $1
  IfErrors +2
    StrCpy $child 1
  IfFileExists "$INSTDIR\app\.pg-runtime" 0 stop
  IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.lock" 0 clean
    MessageBox MB_OK "$(Busy)" /SD IDOK
    Abort
  clean:
  UserInfo::GetAccountType
  Pop $0
  ${If} $0 != "Admin"
    StrCmp $scope "all" elevate
    ClearErrors
    GetTempFileName $1 "$INSTDIR"
    IfErrors elevate
    Delete "$1"
    Goto remove
    elevate:
    ClearErrors
    ; Let NSIS run its elevated copy from TEMP so the installed EXE is not locked.
    ; Only the original process may clean the invoking user's profile.
    StrCmp $child 1 stop
    ExecShellWait "runas" "$INSTDIR\Uninstall.exe" "/S /FILESONLY" SW_SHOWNORMAL
    IfErrors stop
    StrCpy $2 300
    waitFiles:
      IfFileExists "$INSTDIR\Uninstall.exe" 0 filesGone
      Sleep 100
      IntOp $2 $2 - 1
      IntCmp $2 0 stop stop waitFiles
    filesGone:
      IfFileExists "$INSTDIR\app\.pg-runtime" stop
      Goto profile
  ${EndIf}
  remove:
  ${If} $scope == "all"
    SetShellVarContext all
  ${EndIf}
  ClearErrors
  RMDir /r "$INSTDIR\app"
  IfErrors stop
  IfFileExists "$INSTDIR\app\.pg-runtime" stop
  Delete "$SMPROGRAMS\ParaGraf.lnk"
  Delete "$DESKTOP\ParaGraf.lnk"
  DeleteRegKey SHCTX "${KEY}"
  Delete /REBOOTOK "$INSTDIR\Uninstall.exe"
  RMDir "$INSTDIR"
  StrCmp $child 1 exit
  profile:
  SetShellVarContext current
  DeleteRegKey HKCU "Software\Classes\AppUserModelId\ParaGraf.Desktop"
  DeleteRegKey HKCU "Software\Classes\paragraf-alert"
  ${If} $scope == "user"
    DeleteRegKey HKCU "${KEY}"
    Delete "$SMPROGRAMS\ParaGraf.lnk"
    Delete "$DESKTOP\ParaGraf.lnk"
  ${EndIf}
  DeleteRegValue HKCU "Software\Microsoft\Windows\CurrentVersion\Run" "ParaGraf"
  RMDir /r "$LOCALAPPDATA\ParaGraf\installers"
  IfFileExists "$LOCALAPPDATA\ParaGraf\paragraf.sqlite3" 0 keep
  MessageBox MB_YESNO|MB_DEFBUTTON2 "$(Keep)" /SD IDNO IDNO keep
    Delete "$LOCALAPPDATA\ParaGraf\diagnostics.log"
    Delete "$LOCALAPPDATA\ParaGraf\signature.png"
    Delete "$LOCALAPPDATA\ParaGraf\signature.removed"
    Delete "$LOCALAPPDATA\ParaGraf\signal-0.wav"
    Delete "$LOCALAPPDATA\ParaGraf\signal-1.wav"
    Delete "$LOCALAPPDATA\ParaGraf\signal-2.wav"
    Delete "$LOCALAPPDATA\ParaGraf\last-version"
    Delete "$LOCALAPPDATA\ParaGraf\paragraf.sqlite3*"
    Delete "$LOCALAPPDATA\ParaGraf\paragraf-v*.sqlite3"
    Delete "$LOCALAPPDATA\ParaGraf\github-dev.dpapi"
    IfFileExists "$LOCALAPPDATA\ParaGraf\telegram-web\.paragraf-profile" 0 +2
    RMDir /r "$LOCALAPPDATA\ParaGraf\telegram-web"
    IfFileExists "$LOCALAPPDATA\ParaGraf\telegram-tdlib\.paragraf-profile" 0 +2
    RMDir /r "$LOCALAPPDATA\ParaGraf\telegram-tdlib"
    IfFileExists "$LOCALAPPDATA\ParaGraf\onedrive-web\.paragraf-profile" 0 +2
    RMDir /r "$LOCALAPPDATA\ParaGraf\onedrive-web"
    RMDir "$LOCALAPPDATA\ParaGraf"
  keep:
  Goto exit
  stop:
  Abort
  exit:
SectionEnd
