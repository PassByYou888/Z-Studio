program zstudio_cli;

{$mode objfpc}{$H+}
{$IFDEF WINDOWS}{$APPTYPE CONSOLE}{$ENDIF}

// Pure command-line edition of Z-Studio (Lazarus + FPC console target).
// No LCL, no forms, no dialogs, no GUI initialization.

uses
  SysUtils, ZStudio.Config, ZStudio.Cli;

begin
  Halt(RunCliMain);
end.
