; ITQAN Project Manager — Windows installer (Inno Setup 6)
#define AppName "ITQAN Project Manager"
#ifndef AppVersion
  #define AppVersion "1.0.0"
#endif

[Setup]
AppId={{F36F73D3-666E-4FCE-ACB1-547CA8B26C35}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher=ITQAN Tools — Eng. Ahmed Khaled
AppPublisherURL=https://itqan-tools.pages.dev
DefaultDirName={localappdata}\Programs\ITQAN Project Manager
DefaultGroupName=ITQAN
PrivilegesRequired=lowest
OutputDir=..\dist-installer
OutputBaseFilename=ITQAN_ProjectManager_Setup_{#AppVersion}
SetupIconFile=icon.ico
UninstallDisplayIcon={app}\ITQAN_ProjectManager.exe
Compression=lzma2/ultra64
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "arabic"; MessagesFile: "compiler:Languages\Arabic.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "..\dist\ITQAN_ProjectManager\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\ITQAN_ProjectManager.exe"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\ITQAN_ProjectManager.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\ITQAN_ProjectManager.exe"; Description: "{cm:LaunchProgram,{#AppName}}"; Flags: nowait postinstall skipifsilent
