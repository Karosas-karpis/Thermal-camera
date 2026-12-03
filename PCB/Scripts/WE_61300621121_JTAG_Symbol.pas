{ ===========================================================================
  Schematic symbol generator: Wurth WR-PHD 2x3 pin header 61300621121 (JTAG)
  Pin names follow connections.md: 1 +3V3 (sense), 2 GND, 3 TCK, 4 TDI,
  5 TDO, 6 TMS. Copied from WE_61302421821_Symbol.pas.

  HOW TO RUN
    1. Open (or create) a .SchLib and make it the active document.
    2. File > Run Script... > FootprintScripts.PrjScr > CreateSymbol.
    3. Save the library.

  Layout mirrors the real part as seen from above: odd pins (top row of the
  footprint) on the left, even pins on the right, 1/2 at the top. So a pin
  pair drawn side by side on the schematic is also side by side on the PCB,
  which makes it easy to spot e.g. GND/signal interleaving.

  Linked footprint: WE_61300621121_2x3_P2.54_Header in Passives.PcbLib
  (made by WE_61300621121_JTAG_Footprint.pas).
  =========================================================================== }

Const
  SYM_NAME   = 'WE_61300621121_JTAG';
  SYM_DESC   = 'WR-PHD 2.54mm dual pin header, 2x3, THT, vertical, JTAG';
  FP_NAME    = 'WE_61300621121_2x3_P2.54_Header';
  FP_LIB     = 'Passives.PcbLib';

  N_ROWS     = 3;      // pins per side
  GRID       = 100;    // mil - keep pins on the 100 mil grid!
  BODY_W     = 600;    // mil
  PIN_LEN    = 200;    // mil

Var
  Lib  : ISch_Lib;
  Comp : ISch_Component;

Procedure AddObj(Obj : ISch_GraphicalObject);
Begin
  Obj.OwnerPartId          := Comp.CurrentPartID;
  Obj.OwnerPartDisplayMode := Comp.DisplayMode;
  Comp.AddSchObject(Obj);
  SchServer.RobotManager.SendMessage(Comp.I_ObjectAddress, c_BroadCast,
                                     SCHM_PrimitiveRegistration, Obj.I_ObjectAddress);
End;

Function PinName(Num : Integer) : String;
Begin
  Case Num Of
    1 : Result := '+3V3';
    2 : Result := 'GND';
    3 : Result := 'TCK';
    4 : Result := 'TDI';
    5 : Result := 'TDO';
    6 : Result := 'TMS';
  Else
    Result := IntToStr(Num);
  End;
End;

Procedure AddPin(Num : Integer; x, y : Integer; Rot : TRotationBy90);
Var
  P : ISch_Pin;
Begin
  P := SchServer.SchObjectFactory(ePin, eCreate_Default);
  P.Location    := Point(MilsToCoord(x), MilsToCoord(y));  // body end of pin
  P.Orientation := Rot;                                    // points outwards
  P.PinLength   := MilsToCoord(PIN_LEN);
  P.Designator  := IntToStr(Num);
  P.Name        := PinName(Num);
  P.ShowName    := True;          // signal name inside the body
  P.Electrical  := eElectricPassive;
  AddObj(P);
End;

Procedure AddParam(Name, Value : String);
Var
  Prm : ISch_Parameter;
Begin
  Prm := SchServer.SchObjectFactory(eParameter, eCreate_Default);
  Prm.Name     := Name;
  Prm.Text     := Value;
  Prm.IsHidden := True;
  AddObj(Prm);
End;

Procedure CreateSymbol;
Var
  R    : ISch_Rectangle;
  Impl : ISch_Implementation;
  i, y : Integer;
Begin
  If SchServer = Nil Then Exit;
  Lib := SchServer.GetCurrentSchDocument;
  If (Lib = Nil) Or (Lib.ObjectID <> eSchLib) Then
  Begin
    ShowMessage('Make a .SchLib the active document first.');
    Exit;
  End;

  Comp := SchServer.SchObjectFactory(eSchComponent, eCreate_Default);
  Comp.CurrentPartID        := 1;
  Comp.DisplayMode          := 0;
  Comp.LibReference         := SYM_NAME;
  Comp.ComponentDescription := SYM_DESC;
  Comp.Designator.Text      := 'J?';
  Comp.Comment.Text         := 'JTAG';

  SchServer.ProcessControl.PreProcess(Lib, '');
  Lib.AddSchComponent(Comp);

  // ---- body ----
  R := SchServer.SchObjectFactory(eRectangle, eCreate_Default);
  R.Location  := Point(MilsToCoord(0),      MilsToCoord(0));
  R.Corner    := Point(MilsToCoord(BODY_W), MilsToCoord(-(N_ROWS + 1) * GRID));
  R.LineWidth := eSmall;
  R.IsSolid   := True;
  R.Color     := $000080;   // BGR: dark red outline (Altium default look)
  R.AreaColor := $B0FFFF;   // BGR: light yellow fill
  AddObj(R);

  // ---- pins: odd left, even right, 1/2 on the top line ----
  For i := 0 To N_ROWS - 1 Do
  Begin
    y := -(i + 1) * GRID;
    AddPin(2 * i + 1, 0,      y, eRotate180);
    AddPin(2 * i + 2, BODY_W, y, eRotate0);
  End;

  // ---- BOM parameters ----
  AddParam('Manufacturer',             'Wurth Elektronik');
  AddParam('Manufacturer Part Number', '61300621121');
  AddParam('Mouser Part Number',       '710-61300621121');

  // ---- link to the footprint ----
  Impl := Comp.AddSchImplementation;
  Impl.ClearAllDatafileLinks;
  Impl.Description := 'Footprint';
  Impl.ModelName   := FP_NAME;
  Impl.ModelType   := 'PCBLIB';
  Impl.AddDataFileLink(FP_NAME, FP_LIB, 'PCBLIB');
  Impl.IsCurrent   := True;

  SchServer.ProcessControl.PostProcess(Lib, '');

  Lib.CurrentSchComponent := Comp;
  Lib.GraphicallyInvalidate;

  ShowMessage(SYM_NAME + ' created: ' + IntToStr(2 * N_ROWS) + ' pins, footprint ' + FP_NAME + ' linked.');
End;
