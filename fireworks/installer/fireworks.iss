[Setup]
AppName=Fireworks
AppVersion=1.0.0
DefaultDirName={autopf}\Fireworks
DefaultGroupName=Fireworks
OutputDir=..\dist
OutputBaseFilename=Fireworks-Setup-1.0.0
Compression=lzma
SolidCompression=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Fireworks"; Filename: "{app}\fireworks.exe"
Name: "{autodesktop}\Fireworks"; Filename: "{app}\fireworks.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Criar atalho no ambiente de trabalho"; GroupDescription: "Atalhos adicionais:"
