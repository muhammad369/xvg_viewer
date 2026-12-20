[Setup]
AppId=org.xvgviewer.Viewer
AppName=XVG Viewer
AppVersion=0.1.0
DefaultDirName={localappdata}\Programs\XVG Viewer
PrivilegesRequired=lowest
ChangesAssociations=yes
SetupIconFile=runner\resources\app_icon.ico
UninstallDisplayIcon={app}\xvg_viewer.exe
OutputDir=..\build\windows
OutputBaseFilename=XVG-Viewer-Setup

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{userprograms}\XVG Viewer"; Filename: "{app}\xvg_viewer.exe"

[Registry]
Root: HKCU; Subkey: "Software\Classes\XVGViewer.Plot"; ValueType: string; ValueData: "XVG Plot"; Flags: uninsdeletekey
Root: HKCU; Subkey: "Software\Classes\XVGViewer.Plot\DefaultIcon"; ValueType: string; ValueData: """{app}\xvg_viewer.exe"",0"
Root: HKCU; Subkey: "Software\Classes\XVGViewer.Plot\shell\open\command"; ValueType: string; ValueData: """{app}\xvg_viewer.exe"" ""%1"""
Root: HKCU; Subkey: "Software\Classes\.xvg\OpenWithProgids"; ValueType: string; ValueName: "XVGViewer.Plot"; ValueData: ""; Flags: uninsdeletevalue
Root: HKCU; Subkey: "Software\Classes\.xvg"; ValueType: string; ValueData: "XVGViewer.Plot"; Flags: createvalueifdoesntexist; Check: NoExistingHandler

[Code]
function NoExistingHandler: Boolean;
begin
  Result := not RegValueExists(HKCR, '.xvg', '');
end;

procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Handler: String;
begin
  if CurUninstallStep = usUninstall then
    if RegQueryStringValue(HKCU, 'Software\Classes\.xvg', '', Handler) then
      if Handler = 'XVGViewer.Plot' then
        RegDeleteValue(HKCU, 'Software\Classes\.xvg', '');
end;
