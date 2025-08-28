#Include 'Protheus.ch'
#Include 'TopConn.ch'
#INCLUDE "TBICONN.CH"
#include "rwmake.ch"
#include "TOTVS.ch"
#INCLUDE "DIALOG.CH"
#INCLUDE "FONT.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "AvPrint.ch"
#INCLUDE "FWBROWSE.CH"
#INCLUDE "FWFILTER.CH"
#Include "FWMVCDef.ch"

#define CRLF chr(13) + chr(10) 

/*/{Protheus.doc} ZPECF042
@param  	
@author 	CAOA - Sandro Ferreira
@version  	V.01
@since  	11/12/2024
@return  	NIL
@obs         
@project
@history    Seleciona Tipos de Pedidos.   
Z00 = Tipo de Pedido
Z02 = Tipo de Venda
Z03 = Rang do Picking
Z04 = De Para RgLog
Z06 = Consulta Armazem 02
Z07 = Tipos de Pedidos que não agrupa picking
/*/
User Function ZPECF042()

Local aStruct    As Array //Fields Struct
Local aColumns   As Array //Browse Columns
Local aFilter    As Array //Filter Array
Local nOrder     As Numeric //Order
Local nUlt      := 0
//Local nX         As Numeric //Loop Control
//Local lExecuta  := SuperGetMV( "CMV_PEC053"  ,,.F.) //Se .T. não pode usar

Private _cTipoPedSeg  := GetMV( "CMV_PEC010" )   //Grupo a ser aplicado no desconto do Tipo Seguro
Private _cTipoPedEme  := GetMV( "CMV_PEC011" )   //Grupo a ser aplicado no desconto do Tipo Emergencial
Private _nDesSeg   := GetMV( "CMV_PEC012" )   //% a ser aplicado no desconto do Tipo Seguro
Private _nAcrsEmer := GetMV( "CMV_PEC013" )   //% a ser aplicado no acréscimo do Tipo Emergencial

Private _cChave	 := "ZPECF042"
Private _cChave008 := "ZPECF008"
Private cFilAnt	 := xFilial("VS1")

   IF U_ZGENUSER( RetCodUsr() ,"ZPECF042",.T.) = .F. 
	   RETURN .F. 
   ENDIF

   aStruct := {}
   AAdd(aStruct, {"NUMREG"    , "N", 12                        , 00})
   AAdd(aStruct, {"VX5_CODIGO", "C", TamSX3("VX5_CODIGO")[01]  , TamSX3("VX5_CODIGO")[02]})   //Codigo Totvs
   AAdd(aStruct, {"VX5_DESCRI", "C", TamSX3("VX5_DESCRI")[01]  , TamSX3("VX5_DESCRI")[02]})   //Descrição
   AAdd(aStruct, {"MH2_TIPO"  , "C", TamSX3("MH2_TIPO"  )[01]  , TamSX3("MH2_TIPO"  )[02]})     //Tipo de Venda
   AAdd(aStruct, {"VS1_XPICKI", "C", TamSX3("VS1_XPICKI")[01]  , TamSX3("VS1_XPICKI")[02]})   //Agrupa Picking
   AAdd(aStruct, {"CO3_RANK"  , "C", TamSX3("CO3_RANK"  )[01]  , TamSX3("CO3_RANK"  )[02]})     //Rank Prioridade
   AAdd(aStruct, {"AB8_LOCAL" , "C", TamSX3("AB8_LOCAL" )[01]  , TamSX3("AB8_LOCAL" )[02]})    //Armazem Picking
   AAdd(aStruct, {"AA3_STAANT", "C", TamSX3("AA3_STAANT")[01]  , TamSX3("AA3_STAANT")[02]})   //Codigo de Integração RGLOG
   AAdd(aStruct, {"PACRESC"   , "N", 03                        , 00})   //Codigo de Integração RGLOG
   AAdd(aStruct, {"PDECRES"   , "N", 03                        , 00})   //Codigo de Integração RGLOG

   //Set Columns
   aColumns := {}
   aFilter  := {}

   //Instance of Temporary Table
   oTempTable := FWTemporaryTable():New()
   //Set Fields
   oTempTable:SetFields(aStruct)
   //Set Indexes
   oTempTable:AddIndex("INDEX1", { "VX5_CODIGO", "CO3_RANK"} )

    //Create
   oTempTable:Create()
   cAliasTmp := oTemptable:GetAlias()
 
   aHeadCols := {}
   oBrowse    := NIL
   aAccounts := {}
   cQuery := ""
   cAliasQry := GetNextAlias()
  
//Teste
   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[2][1]+"}") )
    //oColumn:SetData({|| (cAlias)->N_ID })
   oColumn:SetTitle("Cod. Totvs")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)
 
   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[3][1]+"}") )
   oColumn:SetTitle("Descrição")
   oColumn:SetSize(15)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[4][1]+"}") )
   oColumn:SetTitle("Tipo de Venda")
   oColumn:SetSize(10)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[5][1]+"}") )
   oColumn:SetTitle("Agrupa Picking")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[6][1]+"}") )
   oColumn:SetTitle("Rank Prioridade")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[7][1]+"}") )
   oColumn:SetTitle("Cons. Arm. 02")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("C")
   oColumn:SetData( &("{||"+aStruct[8][1]+"}") )
   oColumn:SetTitle("Cod. Integração RGLOG")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("N")
   oColumn:SetData( &("{||"+aStruct[9][1]+"}") )
   oColumn:SetTitle("% Desc Seguro")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)

   oColumn := FWBrwColumn():New()
   oColumn:SetType("N")
   oColumn:SetData( &("{||"+aStruct[10][1]+"}") )
   oColumn:SetTitle("% Acres Emerg")
   oColumn:SetSize(06)
   aAdd(aColumns, oColumn)
   
   //Busca os tipos de pedidos na VX5
   cQuery := "SELECT VX5.VX5_CHAVE, VX5.VX5_CODIGO, VX5.VX5_DESCRI "
   cQuery += "FROM " + RetSqlName("VX5") + " VX5 "
   cQuery += "WHERE VX5.VX5_FILIAL = '" + FWxFILIAL("VX5") + "' "
   cQuery += "  AND VX5.D_E_L_E_T_ = ' ' AND VX5.VX5_CHAVE = 'Z00'"
   cQuery += "ORDER BY VX5.VX5_CHAVE, VX5.VX5_CODIGO "
 
   cQuery := ChangeQuery(cQuery)
 
   PlsQuery(cQuery, cAliasQry)
 
   nOrder := 01

   DBSelectArea(cAliasTMP)
   (cAliasQry)->(DbGoTop())
   While !(cAliasQry)->(Eof())
      //Add Temporary Table
      If (RecLock(cAliasTMP, .T.))
         (cAliasTMP)->NUMREG      := nOrder
         //(cAliasTMP)->VX5_CHAVE  := (cAliasQry)->VX5_CHAVE
         (cAliasTMP)->VX5_CODIGO := (cAliasQry)->VX5_CODIGO
         (cAliasTMP)->MH2_TIPO_COD := (cAliasQry)->VX5_CODIGO    
   	   (cAliasTMP)->VX5_DESCRI := (cAliasQry)->VX5_DESCRI
         (cAliasTMP)->(MsUnlock())
      EndIf
      nOrder ++
      (cAliasQry)->(DBSkip())
   EndDo
 
   //Inicio Tipo de Venda
   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

      IF Alltrim((cAliasTMP)->MH2_TIPO_COD) $ _cTipoPedSeg
			If (RecLock(cAliasTMP, .T.))
				(cAliasTMP)->PDECRES := _cTipoPedSeg
				(cAliasTMP)->(MsUnlock())
			EndIf
      ELSEIF Alltrim((cAliasTMP)->MH2_TIPO) $ _cTipoPedEme
        	If (RecLock(cAliasTMP, .T.))
				(cAliasTMP)->PACRESC  := _nAcrsEmer
				(cAliasTMP)->(MsUnlock())
			EndIf
		ENDIF






		If (VX5->(DbSeek(xFilial("VX5")+"Z02"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->MH2_TIPO  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF

		DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   //Inicio dO Rang do Picking
   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z03"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->CO3_RANK  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

    //Inicio dO DE-PARA RGLOG
   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z04"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AA3_STAANT  := VX5->VX5_DESCRI
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   //Consulta Armazém 02
   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z06"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AB8_LOCAL  := "Sim"
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
        	If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->AB8_LOCAL  := "Não"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo



   //Orçamento que não agrupa picking
   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoTop())
 
   While !(cAliasTMP)->(Eof())
      //Add Temporary Table
		DbSelectArea("VX5")
		VX5->(DbSetOrder(1))
		VX5->(DbGoTop())

		If (VX5->(DbSeek(xFilial("VX5")+"Z07"+(cAliasTMP)->VX5_CODIGO)))
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->VS1_XPICKI  := "Não"
				(cAliasTMP)->(MsUnlock())
			EndIf
      Else
			If (RecLock(cAliasTMP, .F.))
				(cAliasTMP)->VS1_XPICKI  := "Sim"
				(cAliasTMP)->(MsUnlock())
			EndIf
      ENDIF
		DBSelectArea(cAliasTMP)
      (cAliasTMP)->(DBSkip())
   EndDo

   DBSelectArea(cAliasTMP)
   (cAliasTMP)->(DbGoBottom())

   nUlt = val((cAliasTMP)->VX5_CODIGO) + 1

    //Monta Browse
   (cAliasTMP)->(DbGoTop())
 
   oBrowse:= FWMBrowse():New()
 
   oBrowse:SetAlias(cAliasTMP) //Temporary Table Alias
   oBrowse:SetTemporary(.T.) //Using Temporary Table
   oBrowse:SetUseFilter(.T.) //Using Filter
   oBrowse:OptionReport(.F.) //Disable Report Print
   oBrowse:SetColumns(aColumns)
    //oBrowse:SetFieldFilter(aFilter) //Set Filters

	oBrowse:SetDescription("Tela de Administração de Tipos de Pedidos")
	oBrowse:AddButton("Inclui"		        , {||ZPECF42A(1,nUlt)})
	oBrowse:AddButton("Altera"            , {||ZPECF42A(2,nUlt)})
	oBrowse:AddButton("Visualiza"         , {||ZPECF42A(3,nUlt)})
	oBrowse:AddButton("Exclui"            , {||ZPECF42A(4,nUlt)})
	oBrowse:SetProfileID( '1' )

   oBrowse:Activate(/*oDlg*/) //Caso deseje incluir em um componente de Tela (Dialog, Panel, etc), informar como parâmetro o objeto

    //Delete Temporary Table
   oTempTable:Delete()
 
Return 


Static Function ZPECF42A(_nOpcx, _nUlt)
Local _bXTPIMPGWhen 
Local _oCourierNw	 := TFont():New("Courier New",,20,,.F.,,,,.F.,.F.)
Local _nLin        := 13
Local lRet	       := .T.
Local _nTentativas := 1
Local _lControla   := .F.

Private aCombo    := {"VENDA","REMESSA","VENDA/USO","USO INTERNO","REFUGO","TRANSF/USO","REM/ARMZ","MUDANCA/FDR"}
Private aCombo1   := Iif(AllTrim((cAliasTMP)->VS1_XPICKI) == "Não" , {"Não","Sim"} ,{"Sim","Não"} )
Private aCombo2   := Iif(AllTrim((cAliasTMP)->AB8_LOCAL)  == "Não" , {"Não","Sim"} ,{"Sim","Não"} )
Private cCodTotvs := Iif(_nOpcx == 1, strzero(_nUlt,3), (cAliasTMP)->VX5_CODIGO)
// pRIVATE cCodTotvs1 := (cAliasTMP)->VX5_CODIGO
Private cDescric  := Iif(_nOpcx == 1, SPACE(40), (cAliasTMP)->VX5_DESCRI)
Private cDescric1 := (cAliasTMP)->VX5_DESCRI
Private cTpVda    := (cAliasTMP)->MH2_TIPO
Private cPriorid  := (cAliasTMP)->CO3_RANK
Private cPriorid1 := Iif (_nOpcx == 1 , SPACE(04), (cAliasTMP)->CO3_RANK)
Private cDePara   := (cAliasTMP)->AA3_STAANT
Private cDePara1  := Iif(_nOpcx == 1 , SPACE(02), (cAliasTMP)->AA3_STAANT)
Private cArm02    := Iif(_nOpcx == 1 , SPACE(04), (cAliasTMP)->AB8_LOCAL) //(cAliasTMP)->AB8_LOCAL
Private cAgrupa   := (cAliasTMP)->VS1_XPICKI


Begin Sequence

	_bXTPIMPGWhen := { || _nOpcx == 1 .Or. _nOpcx == 2  }
    bOK    := {|| nBTOP  := 1,IF(FVAL("bOK"),_oDlg:END(),nBTOP = 0)}
    bSair  := {|| nBTOP  := 0,_oDlg:END()}

    //if AllTrim((cAliasTMP)->VS1_XPICKI) = "Não" .and. _nOpcx <> 1
   If _nOpcx <> 3 
      if !LockByName(_cChave + cFilAnt + "_lock",.T.,.T.)
   		_lControla := .F.
   		For _nTentativas := 1 To 10
   			MsAguarde({|| Sleep(3000) }, "Geração da Onda. Aguarde... ", "Onda sendo Gerada em por outro usuario.")	
   			If LockByName(_cChave + cFilAnt + "_lock",.T.,.T.)
   				_lControla := .T.
   				Exit
   			EndIf
        Next _nTentativas
   
        If !_lControla 
   			MsgInfo("Não foi possivel realizar a Manutenção do Tipo de Pedido. Inicie o processo novamente! Geração da Onda está em uso por outro usuário.","Atenção") 
   			Break
   	   EndIf
      EndIf

      If !LockByName(_cChave008 + cFilAnt + "_lock",.T.,.T.,.T.)
         _lControla := .T.
         MsgInfo("Não é possivel realizar a Manutenção do Tipo de Pedido. " + CRLF + " Geração da Onda está em uso por outro usuário.","Atenção") 
   		Break
      Else
        UnlockByName( _cChave008 + cFilAnt + "_lock" , .T., .T. ) 
   	EndIf
   
   EndIf

   DEFINE MSDIALOG _oDlg TITLE "Manutenção do Tipo de Pedido ---> " + alltrim((cAliasTMP)->VX5_CODIGO) + " - "  +  (cAliasTMP)->VX5_DESCRI   FROM 120,120 TO 490,800 OF oMainWnd PIXEL  FONT _oCourierNw

	   @ _nLin, 13 SAY 'Código Totvs:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      //   IF _nOpcx == 1 //.or. _nOpcx == 2
      //     @ _nLin, 130 MSGET cCodTotvs  WHEN .T. SIZE 75, 08 VALID u_format(cCodTotvs) pixel   Of _oDlg PIXEL FONT _oCourierNw
      //  Else
	   @ _nLin, 130 SAY oDesFP VAr cCodTotvs SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      //   Endif
	   _nLin += 20

	   @ _nLin, 13 SAY 'Descrição:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 130 MSGET cDescric picture "@!" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
	      @ _nLin, 130 SAY oDesFP VAr cDescric1 SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY 'Tipo de Venda: ' PIXEL Of _oDlg  PIXEL FONT _oCourierNw

      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 130 MsComboBOX oCombo Var cTpVda ITEMS aCombo VALID !Empty(cTpVda) SIZE 100, 08 Of _oDlg PIXEL FONT _oCourierNw
      Else
         @ _nLin, 130 SAY oDesFP VAr cTpVda SIZE 75, 08  pixel Of _oDlg PIXEL FONT _oCourierNw
      ENDIF

	   _nLin += 20
	   @ _nLin, 13 SAY 'Agrupa Picking:' PIXEL  Of _oDlg  PIXEL FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 130 MsComboBOX oCombo1 Var cAgrupa ITEMS aCombo1 VALID !Empty(cAgrupa) SIZE 75, 08 Of _oDlg PIXEL FONT _oCourierNw
      Else
	      @ _nLin, 130 SAY oDesFP VAr cAgrupa SIZE 75, 08  pixel Of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY 'Rank Prioridade:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 130 MSGET cPriorid1 WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
	      @ _nLin, 130 SAY oDesFP VAr cPriorid SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY 'Consulta Armazem 02:' PIXEL  Of _oDlg  PIXEL FONT _oCourierNw
      
      IF _nOpcx == 1 .or. _nOpcx == 2
	      @ _nLin, 130 MsComboBOX oCombo2 Var cArm02 ITEMS aCombo2 VALID !Empty(cArm02) SIZE 75, 08 Of _oDlg PIXEL FONT _oCourierNw
      Else
         @ _nLin, 130 SAY oDesFP VAr cArm02 SIZE 75, 08   pixel of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY 'DE-PARA da RGLOG:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 130 MSGET cDePara1 picture "!!" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
       	@ _nLin, 130 SAY oDesFP VAr cDePara SIZE 75, 08  Of pixel of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY '% - Desc Seguro:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 130 MSGET _nDesSeg picture "999" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
       	@ _nLin, 130 SAY oDesFP VAr _nDesSeg SIZE 75, 08  Of pixel of _oDlg PIXEL FONT _oCourierNw
      Endif

	   _nLin += 20
	   @ _nLin, 13 SAY '% - Acres Emer:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
      IF _nOpcx == 1 .or. _nOpcx == 2
         @ _nLin, 130 MSGET _nAcrsEmer picture "999" WHEN .T. SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw
      Else
       	@ _nLin, 130 SAY oDesFP VAr _nAcrsEmer SIZE 75, 08  Of pixel of _oDlg PIXEL FONT _oCourierNw
      Endif




      _nLin += 30
      if  _nOpcx = 4
	      @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042D()/*,_oDlg:End()*/) OBJECT oButtOK
      elseif _nOpcx = 3
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION _oDlg:End() OBJECT oButtOK  
      elseif  _nOpcx = 1 
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042I()/*,_oDlg:End()*/  ) OBJECT oButtOK
      elseif _nOpcx == 2
         @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042A()/*,_oDlg:End()*/  ) OBJECT oButtOK
      endif
      
      @ _nLin,200 BMPBUTTON TYPE 2 ACTION _oDlg:End() OBJECT oButtCc
     
   ACTIVATE DIALOG _oDlg CENTERED

End Sequence

If _nOpcx <> 3 
   UnlockByName( _cChave + cFilAnt + "_lock" , .T., .T. ) 
EndIf

Return(lRet)


Static Function ZPECF042D()
Local lRet := .F.
Local cQuery := ""

   cAliasExis := GetNextAlias()

   //Busca os tipos de pedidos na VX5
   cQuery := "SELECT VS1.VS1_NUMORC "
   cQuery += "FROM " + RetSqlName("VS1") + " VS1 "
   cQuery += "WHERE VS1.VS1_FILIAL = '" + FWxFILIAL("VS1") + "' "
   cQuery += "  AND VS1.D_E_L_E_T_ = ' ' AND VS1.VS1_XTPPED = '" + Alltrim((cAliasTMP)->VX5_CODIGO) + "'"
    
   cQuery := ChangeQuery(cQuery)
 
   PlsQuery(cQuery, cAliasExis )
 
   nOrder := 01

   (cAliasExis)->(DbGoTop())

   If (cAliasExis)->(Eof())

      If MsgYesNo( "Confirma a Exclusão do Tipo de Pedido: " + Alltrim((cAliasTMP)->VX5_CODIGO) + "  -  " + Alltrim((cAliasTMP)->VX5_DESCRI) +" ? " )

         lRet := .T.
         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "DELETOU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := (cAliasTMP)->VX5_CODIGO
            Z07->Z07_DESCA  := (cAliasTMP)->VX5_DESCRI
            Z07->Z07_DESCD  := (cAliasTMP)->VX5_DESCRI
            Z07->Z07_TPVDA  := (cAliasTMP)->MH2_TIPO   
            Z07->Z07_TPVDD  := (cAliasTMP)->MH2_TIPO   
            Z07->Z07_AGRA   := (cAliasTMP)->VS1_XPICKI  
            Z07->Z07_AGRD   := (cAliasTMP)->VS1_XPICKI  
            Z07->Z07_RGLOGA := (cAliasTMP)->AA3_STAANT 
            Z07->Z07_RGLOGD := (cAliasTMP)->AA3_STAANT 
            Z07->Z07_ARMA   := (cAliasTMP)->AB8_LOCAL  
            Z07->Z07_ARMD   := (cAliasTMP)->AB8_LOCAL  
            Z07->Z07_RANKA  := (cAliasTMP)->CO3_RANK   
            Z07->Z07_RANKD  := (cAliasTMP)->CO3_RANK   

            Z07->(MsUnlock())
         EndIf
         If (VX5->(DbSeek(xFilial("VX5")+"Z00"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z02"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z03"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z04"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
             EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z06"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+(cAliasTMP)->VX5_CODIGO)))
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Endif
         If (RecLock(cAliasTMP, .F.))
            (cAliasTMP)->(DbDelete())
            (cAliasTMP)->(MsUnlock())
         EndIf
         MsgInfo("Tipo de Pedido excluido com sucesso!")

         (cAliasTMP)->(DbGoTop())         
         oBrowse:Refresh()    
               
      Endif    
   Else
      MsgInfo("Tipo de Pedido não pode ser excluido, Existe movimento com esse tipo de pedido!")
   Endif

Return(lRet)


Static Function ZPECF042I()
Local lRet := .T.

	if MsgYesNo( "Confirma a Inclusão do Tipo de Pedido?" )
    
      if empty(cCodTotvs)
         MsgInfo("Código Totvs não pode ser em branco!")
         lRet := .F.
      Endif


      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         MsgInfo("Tipo de Pedido Já cadastrado!")
         lRet := .F.
      Endif

      If empty(cDescric)
         MsgInfo("Descrição não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cPriorid1)
         MsgInfo("Rank de Prioridade não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cDePara1)
         MsgInfo("DePara RGLOG não pode ser em branco!")
         lRet := .F.
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cPriorid1))) .and. lRet 
         MsgInfo("Rank de Prioridade do Picking, já utilizado!")
         lRet := .F.
      Endif

      If Len(alltrim(cPriorid1)) < 3 .and. lRet 
         MsgInfo("Rank de Prioridade do Picking deve conter 3 carateres !")
         lRet := .F.
      Endif
       
      If (VX5->(DbSeek(xFilial("VX5")+"Z00"))) .and. lRet //.and. _nOpcx = 1
         while VX5->VX5_CHAVE = "Z00"
            IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDescric)
               MsgInfo("Descrição já em uso!")
               lRet := .F.
            ENDIF
            VX5->(DBSkip())
         EndDo
      Endif
       
      If lRet 
        //      
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z00"
            VX5->VX5_CODIGO := cCodTotvs
            VX5->VX5_DESCRI := cDescric
            VX5->(MsUnlock())
         EndIf

      Endif   

      If !(VX5->(DbSeek(xFilial("VX5")+"Z02"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z02"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cTpVda
            VX5->(MsUnlock())
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z03"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cPriorid1
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z04"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cDePara1
         EndIf
      Endif
       
      If !(VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z06"
            VX5->VX5_CODIGO := cCodTotvs
  			   VX5->VX5_DESCRI := Iif( cArm02 = "Sim", "02", "")
         EndIf
      Endif

      If !(VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         If (RecLock("VX5", .T.))
            VX5->VX5_CHAVE  := "Z07"
            VX5->VX5_CODIGO := cCodTotvs
			   VX5->VX5_DESCRI := cDescric
         EndIf
      Endif
    
      If lRet 

         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "INCLUIU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := cCodTotvs
            Z07->Z07_DESCA  := cDescric
            Z07->Z07_DESCD  := cDescric
            Z07->Z07_TPVDA  := cTpVda
            Z07->Z07_TPVDD  := cTpVda
            Z07->Z07_AGRA   := cAgrupa 
            Z07->Z07_AGRD   := cAgrupa 
            Z07->Z07_RGLOGA := cDePara1 
            Z07->Z07_RGLOGD := cDePara1 
            Z07->Z07_ARMA   := cArm02
            Z07->Z07_ARMD   := cArm02
            Z07->Z07_RANKA  := cPriorid1  
            Z07->Z07_RANKD  := cPriorid1  
            Z07->(MsUnlock())
         EndIf
         
         If (RecLock(cAliasTMP, .T.)) 
            (cAliasTMP)->VX5_CODIGO := cCodTotvs 
            (cAliasTMP)->VX5_DESCRI := cDescric
            (cAliasTMP)->MH2_TIPO   := cTpVda
            (cAliasTMP)->CO3_RANK   := cPriorid1
            (cAliasTMP)->AA3_STAANT := cDePara1
            (cAliasTMP)->AB8_LOCAL  := cArm02
            (cAliasTMP)->VS1_XPICKI := cAgrupa
            (cAliasTMP)->(MsUnlock())
         EndIf

         MsgInfo("Tipo de Pedido cadastrado com sucesso!")
     
         oBrowse:Refresh()
         (cAliasTMP)->(DbGoBottom()) 

      Endif
   Endif    

Return(lRet)


Static Function ZPECF042A()
Local lRet := .T.
Local _cDescric 
Local _cTpVda
Local _cAgrupa 
Local _cDePara1 
Local _cArm02
Local _cPriorid1  

	if MsgYesNo( "Confirma a Alteração do Tipo de Pedido?" )
    
      If empty(cDescric)
         MsgInfo("Descrição não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cPriorid1)
         MsgInfo("Rank de Prioridade não pode ser em branco!")
         lRet := .F.
      Endif

      If empty(cDePara1)
         MsgInfo("DePara RGLOG não pode ser em branco!")
         lRet := .F.
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cPriorid1)
            VX5->(DbGoTop())
            VX5->(DbSeek(xFilial("VX5")+"Z03"))
            while VX5->VX5_CHAVE = "Z03"
               IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cPriorid1)
                  MsgInfo("Código do Rank ee Prioridade já em uso!")
                  lRet := .F.
                ENDIF
               VX5->(DBSkip())
            EndDo
         Endif
      Endif


      If Len(alltrim(cPriorid1)) < 3 .and. lRet 
         MsgInfo("Rank de Prioridade do Picking deve conter 3 carateres !")
         lRet := .F.
      Endif

       /*
       If (VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cDePara1)
               VX5->(DbGoTop())
               VX5->(DbSeek(xFilial("VX5")+"Z04"))
               while VX5->VX5_CHAVE = "Z04"
                  IF ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDePara1)
                     MsgInfo("Código de integração RGLOG já em uso!")
                    lRet := .F.
                  ENDIF
                  VX5->(DBSkip())
                END
            Endif
       Endif
       */
    
      If (VX5->(DbSeek(xFilial("VX5")+"Z04"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF SUBSTR(VX5->VX5_DESCRI,1,2) <> SUBSTR(cDePara1,1,2)
            _cDePara1 := VX5->VX5_DESCRI 
            If (RecLock("VX5", .F.))
               VX5->VX5_DESCRI := cDePara1
               VX5->(MsUnlock())
            EndIf
         Else
            _cDePara1 := cDePara1
         Endif
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         IF ALLTRIM(VX5->VX5_DESCRI) <> ALLTRIM(cDescric)
            If VX5->(DbSeek(xFilial("VX5")+"Z00"))
               While VX5->VX5_CHAVE = "Z00"
                  If ALLTRIM(VX5->VX5_DESCRI) = ALLTRIM(cDescric)
                     MsgInfo("Descrição já em uso!")
                     lRet := .F.
                  Endif   
                  VX5->(DBSkip())
               Enddo
            Endif
         Endif       
      Endif
     

      If (VX5->(DbSeek(xFilial("VX5")+"Z00"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cDescric := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
		      VX5->VX5_DESCRI := cDescric
            VX5->(MsUnlock())
         EndIf
         
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            If (RecLock("VX5", .F.))
 			      VX5->VX5_DESCRI := cDescric  
               VX5->(MsUnlock())
            EndIf
         ENDIF       
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z02"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cTpVda := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
      		VX5->VX5_DESCRI := cTpVda
            VX5->(MsUnlock())
         EndIf
      Endif

      If (VX5->(DbSeek(xFilial("VX5")+"Z03"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
         _cPriorid1 := VX5->VX5_DESCRI
         If (RecLock("VX5", .F.))
			   VX5->VX5_DESCRI := cPriorid1
            VX5->(MsUnlock())
          EndIf
      Endif
      
      IF cArm02 == "Sim"
         If !(VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cArm02 := "Não"
            If (RecLock("VX5", .T.))
               VX5->VX5_CHAVE := "Z06"
               VX5->VX5_CODIGO := cCodTotvs
               VX5->VX5_DESCRI := "02"
               VX5->(MsUnlock())
            EndIf
         Else
            _cArm02 := "Sim"
         Endif   
      
      ElseIf cArm02 == "Não"
         
         If (VX5->(DbSeek(xFilial("VX5")+"Z06"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cArm02 := "Sim"
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Else
            _cArm02 := "Não"
         Endif
      Endif

      If cAgrupa = "Sim"
         If !(VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cAgrupa := "Não"
            If (RecLock("VX5", .T.))
               VX5->VX5_CHAVE  := "Z07"
               VX5->VX5_CODIGO := cCodTotvs
		         VX5->VX5_DESCRI := cDescric
               VX5->(MsUnlock())
            EndIf
         ELSE
            _cAgrupa := "Sim"
         Endif  
      ElseIf cAgrupa = "Não"   
         If (VX5->(DbSeek(xFilial("VX5")+"Z07"+cCodTotvs))) .and. lRet //.and. _nOpcx = 1
            _cAgrupa := "Sim"
            If (RecLock("VX5", .F.))
               VX5->(DbDelete())
               VX5->(MsUnlock())
            EndIf
         Else
            _cAgrupa := "Não"
         Endif  
      Endif
    
      If lRet 
         If (RecLock("Z07", .T.)) 
            Z07->Z07_DATA   := date()
            Z07->Z07_OPERA  := "ALTEROU"
            Z07->Z07_USER   := RetCodUsr()
            Z07->Z07_CODTOT := cCodTotvs
            Z07->Z07_DESCA  := _cDescric
            Z07->Z07_TPVDA  := _cTpVda
            Z07->Z07_AGRA   := _cAgrupa 
            Z07->Z07_RGLOGA := _cDePara1 
            Z07->Z07_ARMA   := _cArm02
            Z07->Z07_RANKA  := _cPriorid1  
            Z07->Z07_DESCD  := cDescric
            Z07->Z07_TPVDD  := cTpVda
            Z07->Z07_AGRD   := cAgrupa 
            Z07->Z07_RGLOGD := cDePara1 
            Z07->Z07_ARMD   := cArm02
            Z07->Z07_RANKD  := cPriorid1  
            Z07->(MsUnlock())
         EndIf

         If (RecLock(cAliasTMP, .F.)) 
            (cAliasTMP)->VX5_DESCRI := cDescric
            (cAliasTMP)->MH2_TIPO   := cTpVda
            (cAliasTMP)->CO3_RANK   := cPriorid1
            (cAliasTMP)->AA3_STAANT := cDePara1
            (cAliasTMP)->AB8_LOCAL  := cArm02
            (cAliasTMP)->VS1_XPICKI := cAgrupa
            (cAliasTMP)->(MsUnlock())
         EndIf

         //DBSelectArea(cAliasTMP)
         //(cAliasTMP)->(DbGoTop())        
         oBrowse:Refresh()
         MsgInfo("Tipo de Pedido alterado com sucesso!")

      Endif
   Endif

Return(lRet)

User Function Format(cCod)
    cCodTotvs := STRZERO(VAL(cCOD),3)
Return (cCodTotvs)
