program zstudio;

{$mode objfpc}{$H+}

{$R *.res}

uses
  Interfaces, Forms, SysUtils,
  ZStudio.Config, ZStudio.Cli, ZStudio.Main;

var
  ParseOk: Boolean;
  MainForm: TZStudioMainForm;

begin
  ParseOk := ParseCommandLine;
  if not ParseOk then
  begin
    if ParseErrorText <> '' then
    begin
      { GUI 子系统下不可靠地写控制台；错误通过退出码反馈。 }
      Halt(2);
    end;
    Halt(0);
  end;
  InitCliRuntime;

  // All non-GUI modes share ZStudio.Cli with zstudio-cli.exe; only GUI and
  // GUI screenshot smoke need LCL initialization in this binary.
  if not (GOptions.Mode in [zmGui, zmSmoke]) then
    Halt(RunCliMode);

  RequireDerivedFormResource := True;
  Application.Scaled := False;
  Application.Initialize;
  Application.Title := 'Z-Studio 2.11';
  Application.CreateForm(TZStudioMainForm, MainForm);
  Application.Run;
  if GOptions.Mode = zmSmoke then
  begin
    if MainForm.SmokeFinished then
      Halt(MainForm.SmokeExitCode)
    else
      Halt(1);
  end;
end.
