program ztoolbox;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, SysUtils, ZToolBox.Main;

var
  MainForm: TZToolBoxForm;

begin
  RequireDerivedFormResource := False;
  Application.Scaled := True;
  Application.Initialize;
  Application.Title := 'Z 系工具大集合 · ZToolBox';
  Application.CreateForm(TZToolBoxForm, MainForm);
  Application.Run;
end.