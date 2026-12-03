{ ===========================================================================
  Footprint generator: Wurth WR-PHD 2.54 mm Dual Pin Header (male), 2x3, THT (JTAG)
  Order code 61300621121 (copied from the 2x12 socket script; same hole and pitch)

  HOW TO RUN
    1. Open the target .PcbLib in Altium (e.g. Passives.PcbLib) and make it
       the active document.
    2. File > Run Script... > Browse... > pick this file > CreateFootprint.
    3. Save the library.

  DATASHEET DATA USED (all mm)
    Recommended hole      : 1.02 +/-0.15, plated
    Pitch (along row)     : 2.54
    Row spacing           : 2.54
    Pin 1 to pin 5        : 5.08  (2 x 2.54)
    Body (plastic)        : 7.62 x 5.08, 2.54 high (pins stick up ~6 mm more)
    Numbering             : zig-zag, 1 and 2 are across the rows,
                            3/4 next column, ... 5/6 at the far end

  ORIGIN = body centre (centroid), so pick-and-place / 3D align trivially.
  Layout: long axis along X, pin 1 top-left, odd pins on top row.
  =========================================================================== }

Const
  FP_NAME     = 'WE_61300621121_2x3_P2.54_Header';
  FP_DESC     = 'Wurth WR-PHD 2.54mm dual pin header 2x3, THT, JTAG';

  N_COLS      = 3;       // pins per row
  PITCH       = 2.54;
  ROW_PITCH   = 2.54;

  HOLE_D      = 1.02;    // Wurth recommended finished hole
  PAD_D       = 1.70;    // 0.34 mm annular ring: big enough to hold heat for
                         // an iron, still 0.84 mm copper gap between pads

  BODY_L      = 7.62;
  BODY_W      = 5.08;
  BODY_H      = 2.54;

  SILK_W      = 0.15;
  SILK_GAP    = 0.10;    // silk drawn just outside the body edge
  CRT_W       = 0.05;
  CRT_MARGIN  = 0.25;    // IPC-7351 nominal courtyard excess for THT
  ASSY_W      = 0.10;
  MAKE_3D     = True;    // set False if the 3D-body API errors in your Altium version

Var
  XO, YO : TCoord;       // library origin offset
  Comp   : IPCB_LibComponent;

{ Layers: Mechanical13 = assembly/3D body and Mechanical15 = courtyard,
  matching what Passives.PcbLib already uses. Change here if needed. }
Function LayerAssy : TLayer;  Begin Result := eMechanical13; End;
Function LayerCrt  : TLayer;  Begin Result := eMechanical15; End;

Function C(mm : Double) : TCoord;
Begin
  Result := MMsToCoord(mm);
End;

Procedure AddObj(Obj : IPCB_Primitive);
Begin
  Comp.AddPCBObject(Obj);
  PCBServer.SendMessageToRobots(Comp.I_ObjectAddress, c_Broadcast,
                                PCBM_BoardRegisteration, Obj.I_ObjectAddress);
End;

Procedure AddPad(Name : String; x, y : Double; Square : Boolean);
Var
  P : IPCB_Pad;
Begin
  P := PCBServer.PCBObjectFactory(ePadObject, eNoDimension, eCreate_Default);
  P.Mode      := ePadMode_Simple;
  P.X         := XO + C(x);
  P.Y         := YO + C(y);
  P.TopXSize  := C(PAD_D);  P.TopYSize := C(PAD_D);
  P.MidXSize  := C(PAD_D);  P.MidYSize := C(PAD_D);
  P.BotXSize  := C(PAD_D);  P.BotYSize := C(PAD_D);
  If Square Then
  Begin
    P.TopShape := eRectangular; P.MidShape := eRectangular; P.BotShape := eRectangular;
  End
  Else
  Begin
    P.TopShape := eRounded; P.MidShape := eRounded; P.BotShape := eRounded;
  End;
  P.HoleSize  := C(HOLE_D);
  P.Plated    := True;
  P.Layer     := eMultiLayer;
  P.Name      := Name;
  AddObj(P);
End;

Procedure AddLine(x1, y1, x2, y2, w : Double; L : TLayer);
Var
  T : IPCB_Track;
Begin
  T := PCBServer.PCBObjectFactory(eTrackObject, eNoDimension, eCreate_Default);
  T.X1 := XO + C(x1);  T.Y1 := YO + C(y1);
  T.X2 := XO + C(x2);  T.Y2 := YO + C(y2);
  T.Width := C(w);
  T.Layer := L;
  AddObj(T);
End;

Procedure AddRect(hx, hy, w : Double; L : TLayer);   // centred, half-sizes
Begin
  AddLine(-hx, -hy,  hx, -hy, w, L);
  AddLine( hx, -hy,  hx,  hy, w, L);
  AddLine( hx,  hy, -hx,  hy, w, L);
  AddLine(-hx,  hy, -hx, -hy, w, L);
End;

Procedure AddDot(x, y, r, w : Double; L : TLayer);
Var
  A : IPCB_Arc;
Begin
  A := PCBServer.PCBObjectFactory(eArcObject, eNoDimension, eCreate_Default);
  A.XCenter    := XO + C(x);
  A.YCenter    := YO + C(y);
  A.Radius     := C(r);
  A.LineWidth  := C(w);
  A.StartAngle := 0;
  A.EndAngle   := 360;
  A.Layer      := L;
  AddObj(A);
End;

Procedure AddBody;
Var
  B   : IPCB_ComponentBody;
  Ctr : IPCB_Contour;
  hx, hy : Double;
Begin
  hx := BODY_L / 2;  hy := BODY_W / 2;
  Ctr := PCBServer.PCBContourFactory;
  Ctr.AddPoint(XO + C(-hx), YO + C(-hy));
  Ctr.AddPoint(XO + C( hx), YO + C(-hy));
  Ctr.AddPoint(XO + C( hx), YO + C( hy));
  Ctr.AddPoint(XO + C(-hx), YO + C( hy));

  B := PCBServer.PCBObjectFactory(eComponentBodyObject, eNoDimension, eCreate_Default);
  B.SetOutlineContour(Ctr);
  B.Layer          := LayerAssy;
  B.BodyProjection := eBoardSide_Top;
  // Heights live in the body's 3D model, not on the body itself:
  // extruded model = (standoff, overall height, colour as $BBGGRR)
  B.SetModel(B.ModelFactory_CreateExtruded(0, C(BODY_H), $303030));
  AddObj(B);
End;

Procedure CreateFootprint;
Var
  Lib     : IPCB_Library;
  i       : Integer;
  x0, x   : Double;
  yTop, yBot : Double;
  sx, sy  : Double;
Begin
  Lib := PCBServer.GetCurrentPCBLibrary;
  If Lib = Nil Then
  Begin
    ShowMessage('Make a .PcbLib the active document first.');
    Exit;
  End;
  If Lib.GetComponentByName(FP_NAME) <> Nil Then
  Begin
    ShowMessage(FP_NAME + ' already exists in this library - delete/rename it first.');
    Exit;
  End;

  XO := Lib.Board.XOrigin;
  YO := Lib.Board.YOrigin;

  PCBServer.PreProcess;

  Comp := PCBServer.CreatePCBLibComp;
  Comp.Name        := FP_NAME;
  Comp.Description := FP_DESC;
  Comp.Height      := C(BODY_H);
  Lib.RegisterComponent(Comp);

  // ---- pads: zig-zag numbering, odd = top row, even = bottom row ----
  x0   := -(N_COLS - 1) * PITCH / 2;     // -2.54
  yTop :=  ROW_PITCH / 2;
  yBot := -ROW_PITCH / 2;
  For i := 0 To N_COLS - 1 Do
  Begin
    x := x0 + i * PITCH;
    AddPad(IntToStr(2 * i + 1), x, yTop, i = 0);   // pin 1 square
    AddPad(IntToStr(2 * i + 2), x, yBot, False);
  End;

  // ---- silkscreen: body outline just outside the plastic ----
  sx := BODY_L / 2 + SILK_GAP + SILK_W / 2;
  sy := BODY_W / 2 + SILK_GAP + SILK_W / 2;
  AddRect(sx, sy, SILK_W, eTopOverlay);
  // pin-1 dot outside the body, left of pin 1 (still visible once mounted)
  AddDot(-sx - 0.5, yTop, 0.15, 0.3, eTopOverlay);

  // ---- assembly outline (true body size) ----
  AddRect(BODY_L / 2, BODY_W / 2, ASSY_W, LayerAssy);

  // ---- courtyard ----
  AddRect(BODY_L / 2 + CRT_MARGIN, BODY_W / 2 + CRT_MARGIN, CRT_W, LayerCrt);

  // ---- simple extruded 3D body (skipped if this Altium build lacks the API) ----
  If MAKE_3D Then Try
    AddBody;
  Except
    ShowMessage('Pads/outlines done, but 3D body creation failed - add it via Place > 3D Body.');
  End;

  PCBServer.PostProcess;

  Lib.CurrentComponent := Comp;
  Lib.Board.ViewManager_FullUpdate;
  Client.SendMessage('PCB:Zoom', 'Action=All', 255, Client.CurrentView);

  ShowMessage(FP_NAME + ' created: ' + IntToStr(2 * N_COLS) + ' pads, silk, assembly, courtyard, 3D body.');
End;
