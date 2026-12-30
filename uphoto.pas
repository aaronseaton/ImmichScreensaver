unit uPhoto;

{$mode objfpc}{$H+}

interface

uses Classes, SysUtils, fpjson;

type
  TPhotoData = record
    HasDate: Boolean;
    Taken: TDateTime;
    Location: string;
  end;

  TPhotoInfo = class
    Data: TPhotoData;
    constructor Create(Asset: TJSONObject);
  end;

  TPhotoStream = class(TMemoryStream)
    Info: TPhotoData;
  end;

function PhotoDateText(const Data: TPhotoData; Style: Integer): string;
function AgeText(const Data: TPhotoData; Today: TDateTime): string;

implementation

uses DateUtils;

function FieldText(Obj: TJSONObject; const Key: string): string;
var
  Value: TJSONData;
begin
  Result := '';
  if Obj = nil then Exit;
  Value := Obj.Find(Key);
  if (Value <> nil) and (Value.JSONType = jtString) then
    Result := Trim(Value.AsString);
end;

function ReadDay(const S: string; out Day: TDateTime): Boolean;
var
  Y, M, D: Integer;
begin
  Result := (Length(S) >= 10) and (S[5] = '-') and (S[8] = '-') and
    TryStrToInt(Copy(S, 1, 4), Y) and TryStrToInt(Copy(S, 6, 2), M) and
    TryStrToInt(Copy(S, 9, 2), D) and (Y > 0) and (M > 0) and (D > 0) and
    TryEncodeDate(Y, M, D, Day);
end;

constructor TPhotoInfo.Create(Asset: TJSONObject);
var
  Exif: TJSONObject;
  procedure AddPlace(const Key: string);
  var
    Part: string;
  begin
    Part := FieldText(Exif, Key);
    if Part = '' then Exit;
    if Data.Location <> '' then Data.Location := Data.Location + ', ';
    Data.Location := Data.Location + Part;
  end;
begin
  inherited Create;
  Exif := nil;
  if Asset.Find('exifInfo') is TJSONObject then
    Exif := TJSONObject(Asset.Find('exifInfo'));
  // Immich's local calendar day avoids shifting a late-night shot to UTC.
  Data.HasDate := ReadDay(FieldText(Asset, 'localDateTime'), Data.Taken);
  if not Data.HasDate then
    Data.HasDate := ReadDay(FieldText(Exif, 'dateTimeOriginal'), Data.Taken);
  AddPlace('city');
  AddPlace('state');
  AddPlace('country');
end;

function PhotoDateText(const Data: TPhotoData; Style: Integer): string;
begin
  if not Data.HasDate then Exit('');
  case Style of
    1: Result := FormatDateTime('mmmm d, yyyy', Data.Taken);
    2: Result := FormatDateTime('d mmmm yyyy', Data.Taken);
    3: Result := FormatDateTime('yyyy-mm-dd', Data.Taken);
    else Result := DateToStr(Data.Taken);
  end;
end;

function AgeText(const Data: TPhotoData; Today: TDateTime): string;
var
  Months, N: Integer;
  Units: string;
begin
  Today := Trunc(Today);
  if not Data.HasDate or (Data.Taken > Today) then Exit('');
  Months := (YearOf(Today) - YearOf(Data.Taken)) * 12 +
    MonthOf(Today) - MonthOf(Data.Taken);
  if IncMonth(Data.Taken, Months) > Today then Dec(Months);
  if Months >= 12 then
  begin
    N := Months div 12;
    Units := 'year';
  end
  else if Months > 0 then
  begin
    N := Months;
    Units := 'month';
  end
  else
  begin
    N := Trunc(Today - Data.Taken);
    if N = 0 then Exit('Today');
    if N = 1 then Exit('Yesterday');
    Units := 'day';
  end;
  if N <> 1 then Units := Units + 's';
  Result := Format('%d %s ago', [N, Units]);
end;

end.
