; собирает tool/build_windows_installer.ps1, компилятор Inno Setup 7.1.1, тот же в .github/workflows/release.yml

#ifndef AppVersion
  #error AppVersion is not defined
#endif
#ifndef BuildDir
  #error BuildDir is not defined
#endif
#ifndef OutputDir
  #define OutputDir "."
#endif

[Setup]
; не менять никогда: по нему установщик находит прежнюю установку, а апдейтер свою запись в Uninstall (windows_install.dart)
AppId={{2F4ADD17-AA28-4805-B040-B3EE05138A9C}
AppName=etesaL
AppVersion={#AppVersion}
AppVerName=etesaL {#AppVersion}
AppPublisher=etesaL
AppPublisherURL=https://github.com/Lemonochka/etesaL
AppSupportURL=https://github.com/Lemonochka/etesaL/issues
AppUpdatesURL=https://github.com/Lemonochka/etesaL/releases
VersionInfoVersion={#AppVersion}
DefaultDirName={autopf}\etesaL
DisableProgramGroupPage=yes
PrivilegesRequired=admin
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
; мьютекс одного экземпляра из windows/runner/main.cpp, его держит и портабельная копия: настройки у них общие
AppMutex=Local\EtesaL.SingleInstance
RestartApplications=no
ShowLanguageDialog=no
WizardStyle=modern
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\etesaL.exe
UninstallDisplayName=etesaL
OutputDir={#OutputDir}
OutputBaseFilename=etesaL-windows-x64-{#AppVersion}-setup
Compression=lzma2/max
SolidCompression=yes
#ifdef SignedUninstallerDir
SignedUninstaller=yes
SignedUninstallerDir={#SignedUninstallerDir}
#endif

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "ru"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "de"; MessagesFile: "compiler:Languages\German.isl"
Name: "zh"; MessagesFile: "compiler:Languages\ChineseSimplified.isl"
; неофициальный перевод, в комплект Inno Setup не входит: Files/Languages/Unofficial/Farsi.isl из issrc на теге is-7_1_1
Name: "fa"; MessagesFile: "languages\Farsi.isl"

[CustomMessages]
en.RemoveUserData=Also delete etesaL settings, subscriptions and logs?%n%nA portable copy of etesaL on this computer uses the same ones. Choose No if you are going to install etesaL again.
ru.RemoveUserData=Удалить также настройки, подписки и журналы etesaL?%n%nПортабельная копия etesaL на этом компьютере пользуется ими же. Выберите «Нет», если собираетесь поставить etesaL снова.
de.RemoveUserData=Auch die Einstellungen, Abonnements und Protokolle von etesaL löschen?%n%nEine portable Kopie von etesaL auf diesem Computer verwendet dieselben. Wähle „Nein“, wenn du etesaL wieder installieren willst.
zh.RemoveUserData=同时删除 etesaL 的设置、订阅和日志吗？%n%n本机上的 etesaL 便携版也使用这些数据。如果您打算重新安装 etesaL，请选择“否”。
fa.RemoveUserData=تنظیمات، اشتراک‌ها و گزارش‌های etesaL هم حذف شوند؟%n%nنسخهٔ قابل‌حمل etesaL روی این رایانه هم از همین‌ها استفاده می‌کند. اگر می‌خواهید etesaL را دوباره نصب کنید، «خیر» را انتخاب کنید.

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\etesaL"; Filename: "{app}\etesaL.exe"
Name: "{autodesktop}\etesaL"; Filename: "{app}\etesaL.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\etesaL.exe"; Description: "{cm:LaunchProgram,etesaL}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: dirifempty; Name: "{app}"

[Code]
// задача автозапуска с правами от портабельной копии смотрит на её exe, а приложение без UAC её не перепишет
procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
begin
  if CurStep = ssPostInstall then
  begin
    Exec(ExpandConstant('{app}\etesaL.exe'), '--adopt-autostart', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    // служба TUN доверяет только ядрам своей сборки: поставленную обновляем вместе с приложением, иначе нет ничего
    Exec(ExpandConstant('{app}\etesaL-tun.exe'), 'update', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  end;
end;

procedure RemoveUserData;
begin
  // имена папок path_provider берёт из CompanyName и ProductName в windows/runner/Runner.rc
  DelTree(ExpandConstant('{userappdata}\com.etesaL\etesaL'), True, True, True);
  RemoveDir(ExpandConstant('{userappdata}\com.etesaL'));
  DelTree(ExpandConstant('{localappdata}\etesaL'), True, True, True);
  RegDeleteKeyIncludingSubkeys(HKCU, 'Software\EtesaL');
end;

// не в InitializeUninstall: тот идёт раньше проверки AppMutex и снял бы прокси и ядра у запущенной копии
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    // зависший прокси снимает только сам exe при старте, а после удаления старта не будет
    Exec(ExpandConstant('{app}\etesaL.exe'), '--uninstall-cleanup', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Exec(ExpandConstant('{app}\etesaL-tun.exe'), 'uninstall', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
  end
  else if CurUninstallStep = usPostUninstall then
  begin
    if not UninstallSilent and
       (MsgBox(CustomMessage('RemoveUserData'), mbConfirmation, MB_YESNO or MB_DEFBUTTON2) = IDYES) then
      RemoveUserData;
  end;
end;
