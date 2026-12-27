program zstudio_cli;

{$mode objfpc}{$H+}
{$IFDEF WINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

// Pure command-line edition of Z-Studio (Lazarus + FPC console target).
// No LCL, no forms, no dialogs, no GUI initialization.

uses
  SysUtils, ZStudio.Config, ZStudio.Cli;
{$R *.res}

begin
  RequireDerivedFormResource := True;
  Application.Scaled := True;
  Halt(RunCliMain);
end.
