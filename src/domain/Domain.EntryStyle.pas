unit Domain.EntryStyle;

{$mode objfpc}{$H+}

interface

type
  { Visual modifiers shared by every entry that has the same request uuid. }
  TEntryStyle = class
  public
    Color: string;
    Caption: string;
    Size: string;
    Collapsed: Boolean;
  end;

implementation

end.
