unit ZStudio.Util;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes;

function U8ToStr(const U: UTF8String): string;
function StrToU8(const S: string): UTF8String;
function ReadRawTextFile(const FileName: string): string;
procedure WriteRawTextFile(const FileName, Text: string);
function NormalizeSlashes(const Path: string): string;
function BoolText(Value: Boolean): string;

implementation

function U8ToStr(const U: UTF8String): string;
begin
  Result := '';
  if Length(U) = 0 then
    Exit;
  SetString(Result, PAnsiChar(U), Length(U));
end;

function StrToU8(const S: string): UTF8String;
begin
  Result := '';
  if Length(S) = 0 then
    Exit;
  SetString(Result, PAnsiChar(S), Length(S));
end;

function ReadRawTextFile(const FileName: string): string;
var
  Stream: TFileStream;
begin
  Result := '';
  Stream := TFileStream.Create(FileName, fmOpenRead or fmShareDenyNone);
  try
    SetLength(Result, Stream.Size);
    if Stream.Size > 0 then
      Stream.ReadBuffer(Result[1], Stream.Size);
  finally
    Stream.Free;
  end;
end;

procedure WriteRawTextFile(const FileName, Text: string);
var
  Stream: TFileStream;
  Dir: string;
begin
  Dir := ExtractFileDir(FileName);
  if Dir <> '' then
    ForceDirectories(Dir);
  Stream := TFileStream.Create(FileName, fmCreate);
  try
    if Length(Text) > 0 then
      Stream.WriteBuffer(Text[1], Length(Text));
  finally
    Stream.Free;
  end;
end;

function NormalizeSlashes(const Path: string): string;
begin
  Result := StringReplace(Path, '/', PathDelim, [rfReplaceAll]);
end;

function BoolText(Value: Boolean): string;
begin
  if Value then
    Result := 'true'
  else
    Result := 'false';
end;

end.