unit ZStudio.Util;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, Classes, FileUtil;

function U8ToStr(const U: UTF8String): string;
function StrToU8(const S: string): UTF8String;
function ReadRawTextFile(const FileName: string): string;
procedure WriteRawTextFile(const FileName, Text: string);
function NormalizeSlashes(const Path: string): string;
function BoolText(Value: Boolean): string;
function EscapeLike(const Value: string): string;
function SafeFileComponent(const Value: string): string;
function Fnv1aHex(const Value: string): string;
function CopyTree(const SrcDir, DstDir: string; out Error: string): Boolean;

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

function EscapeLike(const Value: string): string;
begin
  Result := StringReplace(Value, '\', '\\', [rfReplaceAll]);
  Result := StringReplace(Result, '%', '\%', [rfReplaceAll]);
  Result := StringReplace(Result, '_', '\_', [rfReplaceAll]);
end;

function SafeFileComponent(const Value: string): string;
const
  BAD = ['\', '/', ':', '*', '?', '"', '<', '>', '|'];
var
  I: Integer;
  S: string;
begin
  S := Trim(Value);
  for I := 1 to Length(S) do
    if S[I] in BAD then
      S[I] := '_';
  S := StringReplace(S, '..', '_', [rfReplaceAll]);
  if S = '' then
    S := 'item';
  Result := S;
end;

function Fnv1aHex(const Value: string): string;
var
  H: QWord;
  I: Integer;
begin
  H := QWord($CBF29CE484222325);
  for I := 1 to Length(Value) do
  begin
    H := H xor Byte(Value[I]);
    H := H * QWord($100000001B3);
  end;
  Result := LowerCase(IntToHex(H, 16));
end;

function CopyTree(const SrcDir, DstDir: string; out Error: string): Boolean;
var
  SR: TSearchRec;
  SrcPath, DstPath: string;
begin
  Result := True;
  Error := '';
  if not DirectoryExists(SrcDir) then
  begin
    Error := 'source directory missing';
    Exit(False);
  end;
  if not ForceDirectories(DstDir) then
  begin
    Error := 'cannot create destination directory';
    Exit(False);
  end;
  if FindFirst(IncludeTrailingPathDelimiter(SrcDir) + '*.*', faAnyFile, SR) = 0 then
  begin
    try
      repeat
        if (SR.Name = '.') or (SR.Name = '..') then
          Continue;
        SrcPath := IncludeTrailingPathDelimiter(SrcDir) + SR.Name;
        DstPath := IncludeTrailingPathDelimiter(DstDir) + SR.Name;
        if (SR.Attr and faDirectory) <> 0 then
        begin
          if (SR.Attr and faSymLink) = 0 then
            if not CopyTree(SrcPath, DstPath, Error) then
              Exit(False);
        end
        else
        begin
          if not CopyFile(SrcPath, DstPath) then
          begin
            Error := 'copy failed: ' + SR.Name;
            Exit(False);
          end;
        end;
      until FindNext(SR) <> 0;
    finally
      FindClose(SR);
    end;
  end;
end;

end.