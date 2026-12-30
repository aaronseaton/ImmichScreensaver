program PhotoTests;
{$mode objfpc}{$H+}

uses SysUtils, fpjson, jsonparser, uPhoto, uConfig;

procedure Check(OK: Boolean; const Description: string);
begin
  if not OK then raise Exception.Create(Description);
end;

function Parse(const S: string): TPhotoData;
var
  Obj: TJSONData;
  Info: TPhotoInfo;
begin
  Obj := GetJSON(S);
  try
    Info := TPhotoInfo.Create(TJSONObject(Obj));
    try
      Result := Info.Data;
    finally
      Info.Free;
    end;
  finally
    Obj.Free;
  end;
end;

var
  P: TPhotoData;
  Config: TAppConfig;
begin
  P := Parse('{"localDateTime":"2020-02-29T23:45:00","exifInfo":' +
    '{"dateTimeOriginal":"2020-03-01T04:45:00Z","city":"Boston","state":null,"country":"USA"}}');
  Check(PhotoDateText(P, 3) = '2020-02-29', 'Local day across UTC midnight');
  Check(P.Location = 'Boston, USA', 'Missing state');
  Check(AgeText(P, EncodeDate(2021, 2, 28)) = '1 year ago', 'Leap anniversary');
  Check(AgeText(P, EncodeDate(2020, 2, 29)) = 'Today', 'Today');
  Check(AgeText(P, EncodeDate(2020, 3, 1)) = 'Yesterday', 'Yesterday');
  Check(AgeText(P, EncodeDate(2020, 4, 28)) = '1 month ago', 'Incomplete month');
  Check(AgeText(P, EncodeDate(2020, 2, 28)) = '', 'Future date');
  P := Parse('{"localDateTime":"invalid","exifInfo":{"dateTimeOriginal":"2019-12-31T23:59:59-08:00"}}');
  Check(PhotoDateText(P, 3) = '2019-12-31', 'EXIF fallback');
  Check(AgeText(P, EncodeDate(2024, 12, 30)) = '4 years ago', 'Before anniversary');
  P := Parse('{"localDateTime":"2022-02-30","exifInfo":null}');
  Check((PhotoDateText(P, 0) = '') and (AgeText(P, Date) = '') and
    (P.Location = ''), 'Invalid and missing fields');
  P := Parse('{"exifInfo":{"state":"Oregon"}}');
  Check((not P.HasDate) and (P.Location = 'Oregon'), 'Location alone');

  // Only exercise INI writes in the isolated test profile created by build.ps1.
  if GetEnvironmentVariable('APPDATA') = ExpandFileName('lib/test-profile') then
  begin
    Config := TAppConfig.Create;
    try
      Config.PhotoDate := False;
      Config.PhotoAge := True;
      Config.PhotoLocation := True;
      Config.PhotoCorner := 3;
      Config.PhotoFormat := 2;
      Config.Save;
      Config.SetDefaults;
      Config.Load;
      Check(not Config.PhotoDate and Config.PhotoAge and Config.PhotoLocation and
        (Config.PhotoCorner = 3) and (Config.PhotoFormat = 2), 'INI round trip');
      WriteLn('Settings round trip passed');
    finally
      Config.Free;
    end;
  end;
  WriteLn('Photo tests passed');
end.
