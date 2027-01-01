; Установщик Iperon для Windows x64 (docs/plans/39-windows-client.md, шаг 6).
;
;   ISCC.exe /DMyAppVersion="0.0.730+73000" /DMyAppVersionNumber="0.0.730.0" ^
;            /DSourceDir=..\..\build\windows\x64\runner\Release Iperon.iss
;
; Ставится текущему пользователю без прав администратора (PrivilegesRequired=
; lowest → {autopf} = %LOCALAPPDATA%\Programs\Iperon), VC++ runtime лежит рядом
; с exe (app-local, из сборки). Ярлыки несут AUMID приложения — тот же, что
; задаёт раннер (main.cpp), поэтому панель задач и уведомления связывают окно,
; ярлык и «Пуска». Тихий режим: /VERYSILENT /SUPPRESSMSGBOXES /NORESTART.

#ifndef MyAppVersion
  #define MyAppVersion "0.0.0"
#endif
#ifndef MyAppVersionNumber
  ; Числовая версия файла установщика: четыре части, каждая ≤ 65535.
  #define MyAppVersionNumber "0.0.0.0"
#endif
#ifndef SourceDir
  ; Каталог сборки flutter build windows (Iperon.exe, DLL, data\).
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif

#define AppUserModelId "net.iperon.messenger"

[Setup]
; AppId — неизменный: по нему установщик находит прежнюю установку при
; обновлении и удалении. Двойные фигурные скобки — экранирование констант.
AppId={{50B57EC7-4489-4D32-8921-8EF8620B2594}
AppName=Iperon
AppVersion={#MyAppVersion}
AppVerName=Iperon {#MyAppVersion}
AppPublisher=net.iperon
AppPublisherURL=https://iperon.net
AppSupportURL=https://iperon.net
AppUpdatesURL=https://iperon.net
VersionInfoCompany=net.iperon
VersionInfoDescription=Iperon Setup
VersionInfoProductName=Iperon
; Оба поля ресурсов PE — числовые X.X.X.X: ISCC отклоняет строку с «+N»
; (прерывает компиляцию с «Value of directive is invalid»).
VersionInfoProductVersion={#MyAppVersionNumber}
VersionInfoVersion={#MyAppVersionNumber}
DefaultDirName={autopf}\Iperon
DefaultGroupName=Iperon
DisableProgramGroupPage=yes
UninstallDisplayName=Iperon
UninstallDisplayIcon={app}\Iperon.exe
PrivilegesRequired=lowest
; Предупреждение «установка в общие каталоги для всех пользователей» не нужно:
; ставимся только пользователю.
UsedUserAreasWarning=no
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
; Windows 10 и новее.
MinVersion=10.0
; Работающее приложение закрывается через Restart Manager (файлы в {app}
; заняты). Мьютекс IperonSingleInstance создаст раннер (шаг 11) — тогда
; установщик увидит приложение и без окна.
CloseApplications=yes
AppMutex=IperonSingleInstance
SetupIconFile=..\runner\resources\app_icon.ico
OutputDir=..\..\build\windows\installer
; В релизе файл переименовывается в Iperon.exe (шаг 18); в дереве сборки он
; не должен совпадать по имени с exe приложения.
OutputBaseFilename=IperonSetup
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern dark
ShowLanguageDialog=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
; *.lib и *.exp (импорт-библиотеки exe и статический firebase_core_plugin.lib)
; попадают в каталог сборки, но для работы не нужны.
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "*.lib,*.exp"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Iperon"; Filename: "{app}\Iperon.exe"; AppUserModelID: "{#AppUserModelId}"
Name: "{autodesktop}\Iperon"; Filename: "{app}\Iperon.exe"; Tasks: desktopicon; AppUserModelID: "{#AppUserModelId}"

; AUMID известен системе по ярлыку «Пуска»; эта запись — тот же AUMID для
; уведомлений (Windows 10 1709+). Раннер пишет её же для сборки без установщика
; (windows/runner/toast_notifier.cpp), здесь — чтобы удаление её убирало.
[Registry]
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\{#AppUserModelId}"; ValueType: string; ValueName: "DisplayName"; ValueData: "Iperon"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\AppUserModelId\{#AppUserModelId}"; ValueType: string; ValueName: "IconUri"; ValueData: "{app}\Iperon.exe"; Flags: uninsdeletekey

[Run]
Filename: "{app}\Iperon.exe"; Description: "{cm:LaunchProgram,Iperon}"; Flags: nowait postinstall skipifsilent
