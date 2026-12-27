unit ZStudio.GdiPlus;

{ Minimal flat-API bindings for the GDI+ renderer used by the Z-Studio
  self-drawn interface. GDI+ ships with Windows (gdiplus.dll); no external
  library is required and no LCL widget is involved. }

{$mode objfpc}{$H+}

interface

uses
  Windows;

type
  GPSTATUS = Integer;
  GPGRAPHICS = Pointer;
  GPBRUSH = Pointer;
  GPPEN = Pointer;
  GPPATH = Pointer;
  GPFONT = Pointer;
  GPFONTFAMILY = Pointer;
  GPSTRINGFORMAT = Pointer;
  GPIMAGE = Pointer;
  ARGB = DWORD;

  TGpPointF = packed record
    X: Single;
    Y: Single;
  end;

  TGpRectF = packed record
    X: Single;
    Y: Single;
    Width: Single;
    Height: Single;
  end;

  TGdiplusStartupInput = record
    GdiplusVersion: DWORD;
    DebugEventCallback: Pointer;
    SuppressBackgroundThread: BOOL;
    SuppressExternalCodecs: BOOL;
  end;
  PGdiplusStartupInput = ^TGdiplusStartupInput;

const
  {$IFDEF WIN64}
  gdiplusdll = 'gdiplus.dll';
  {$ELSE}
  gdiplusdll = 'gdiplus.dll';
  {$ENDIF}

  Ok = 0;
  UnitPixel = 2;
  FontStyleRegular = 0;
  FontStyleBold = 1;
  FontStyleItalic = 2;
  SmoothingModeAntiAlias = 4;
  PixelOffsetModeHighQuality = 2;
  InterpolationModeHighQualityBicubic = 7;
  TextRenderingHintClearTypeGridFit = 4;
  TextRenderingHintAntiAliasGridFit = 3;
  StringAlignmentNear = 0;
  StringAlignmentCenter = 1;
  StringAlignmentFar = 2;
  StringFormatFlagsNoWrap = $1000;
  StringFormatFlagsNoClip = $4000;
  StringTrimmingNone = 0;
  StringTrimmingCharacter = 1;
  StringTrimmingWord = 2;
  StringTrimmingEllipsisCharacter = 3;
  CombineModeReplace = 0;
  CombineModeIntersect = 1;
  FillModeAlternate = 0;

function GdiplusStartup(out token: ULONG_PTR; input: PGdiplusStartupInput; output: Pointer): GPSTATUS; stdcall; external gdiplusdll;
function GdiplusShutdown(token: ULONG_PTR): GPSTATUS; stdcall; external gdiplusdll;

function GdipCreateFromHDC(hdc: HDC; out graphics: GPGRAPHICS): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeleteGraphics(graphics: GPGRAPHICS): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetSmoothingMode(graphics: GPGRAPHICS; mode: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetPixelOffsetMode(graphics: GPGRAPHICS; mode: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetInterpolationMode(graphics: GPGRAPHICS; mode: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetTextRenderingHint(graphics: GPGRAPHICS; hint: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetClipRect(graphics: GPGRAPHICS; x, y, width, height: Single; combineMode: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetClipPath(graphics: GPGRAPHICS; path: GPPATH; combineMode: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipResetClip(graphics: GPGRAPHICS): GPSTATUS; stdcall; external gdiplusdll;

function GdipCreateSolidFill(color: ARGB; out brush: GPBRUSH): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeleteBrush(brush: GPBRUSH): GPSTATUS; stdcall; external gdiplusdll;
function GdipCreateLineBrush(const point1: TGpPointF; const point2: TGpPointF;
  color1, color2: ARGB; wrapMode: Integer; out lineGradient: GPBRUSH): GPSTATUS; stdcall; external gdiplusdll;
function GdipCreatePen1(color: ARGB; width: Single; unit_: Integer; out pen: GPPEN): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeletePen(pen: GPPEN): GPSTATUS; stdcall; external gdiplusdll;

function GdipCreatePath(brushMode: Integer; out path: GPPATH): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeletePath(path: GPPATH): GPSTATUS; stdcall; external gdiplusdll;
function GdipAddPathArc(path: GPPATH; x, y, width, height, startAngle, sweepAngle: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipAddPathRectangle(path: GPPATH; x, y, width, height: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipClosePathFigure(path: GPPATH): GPSTATUS; stdcall; external gdiplusdll;
function GdipFillPath(graphics: GPGRAPHICS; brush: GPBRUSH; path: GPPATH): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawPath(graphics: GPGRAPHICS; pen: GPPEN; path: GPPATH): GPSTATUS; stdcall; external gdiplusdll;

function GdipFillRectangle(graphics: GPGRAPHICS; brush: GPBRUSH; x, y, width, height: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawRectangle(graphics: GPGRAPHICS; pen: GPPEN; x, y, width, height: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipFillEllipse(graphics: GPGRAPHICS; brush: GPBRUSH; x, y, width, height: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawEllipse(graphics: GPGRAPHICS; pen: GPPEN; x, y, width, height: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawLine(graphics: GPGRAPHICS; pen: GPPEN; x1, y1, x2, y2: Single): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawArc(graphics: GPGRAPHICS; pen: GPPEN; x, y, width, height, startAngle, sweepAngle: Single): GPSTATUS; stdcall; external gdiplusdll;

function GdipCreateFontFamilyFromName(name: PWideChar; fontCollection: Pointer; out family: GPFONTFAMILY): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeleteFontFamily(family: GPFONTFAMILY): GPSTATUS; stdcall; external gdiplusdll;
function GdipCreateFont(family: GPFONTFAMILY; emSize: Single; style: Integer; unit_: Integer; out font: GPFONT): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeleteFont(font: GPFONT): GPSTATUS; stdcall; external gdiplusdll;
function GdipCreateStringFormat(formatAttributes: Integer; language: Word; out format: GPSTRINGFORMAT): GPSTATUS; stdcall; external gdiplusdll;
function GdipDeleteStringFormat(format: GPSTRINGFORMAT): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetStringFormatAlign(format: GPSTRINGFORMAT; align: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetStringFormatLineAlign(format: GPSTRINGFORMAT; align: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetStringFormatTrimming(format: GPSTRINGFORMAT; trimming: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipSetStringFormatFlags(format: GPSTRINGFORMAT; flags: Integer): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawString(graphics: GPGRAPHICS; string_: PWideChar; length: Integer; font: GPFONT;
  const layoutRect: TGpRectF; stringFormat: GPSTRINGFORMAT; brush: GPBRUSH): GPSTATUS; stdcall; external gdiplusdll;
function GdipMeasureString(graphics: GPGRAPHICS; string_: PWideChar; length: Integer; font: GPFONT;
  const layoutRect: TGpRectF; stringFormat: GPSTRINGFORMAT; out boundingBox: TGpRectF;
  codepointsFitted: PInteger; linesFilled: PInteger): GPSTATUS; stdcall; external gdiplusdll;

function GdipLoadImageFromFile(filename: PWideChar; out image: GPIMAGE): GPSTATUS; stdcall; external gdiplusdll;
function GdipDisposeImage(image: GPIMAGE): GPSTATUS; stdcall; external gdiplusdll;
function GdipGetImageWidth(image: GPIMAGE; out width: Cardinal): GPSTATUS; stdcall; external gdiplusdll;
function GdipGetImageHeight(image: GPIMAGE; out height: Cardinal): GPSTATUS; stdcall; external gdiplusdll;
function GdipDrawImageRectRect(graphics: GPGRAPHICS; image: GPIMAGE;
  dstx, dsty, dstwidth, dstheight: Single;
  srcx, srcy, srcwidth, srcheight: Single;
  srcUnit: Integer; imageAttributes: Pointer; callback: Pointer; callbackData: Pointer): GPSTATUS; stdcall; external gdiplusdll;

implementation

end.