; The Windows installer, made with Inno Setup 6. Run package.ps1 rather than this file.

#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

[Setup]
; Never change AppId: it is how a new version finds and replaces the old one.
AppId={{7C0E5B0A-3B0D-4E0B-9C57-2F4B7D1E86A3}
AppName=BMusic
AppVersion={#AppVersion}
AppVerName=BMusic {#AppVersion}
AppPublisher=BSoft Limited
DefaultDirName={autopf}\BMusic
DisableProgramGroupPage=yes
; Installs for the current user, without an administrator, unless asked otherwise.
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir={#OutputDir}
OutputBaseFilename=bmusic-windows-setup
; Drawn from installer_icon.svg. The app itself keeps its own icon.
SetupIconFile=installer_icon.ico
UninstallDisplayIcon={app}\bmusic.exe
Compression=lzma2/max
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Languages]
Name: "en"; MessagesFile: "compiler:Default.isl"
Name: "es"; MessagesFile: "compiler:Languages\Spanish.isl"
Name: "fr"; MessagesFile: "compiler:Languages\French.isl"
Name: "ja"; MessagesFile: "compiler:Languages\Japanese.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[InstallDelete]
; Files of an older version that the new one may no longer have.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; AppUserModelID must match the one in runner\main.cpp.
Name: "{autoprograms}\BMusic"; Filename: "{app}\bmusic.exe"; AppUserModelID: "BSoft.BMusic"
Name: "{autodesktop}\BMusic"; Filename: "{app}\bmusic.exe"; AppUserModelID: "BSoft.BMusic"; Tasks: desktopicon

[Run]
Filename: "{app}\bmusic.exe"; Description: "{cm:LaunchProgram,BMusic}"; Flags: nowait postinstall skipifsilent
