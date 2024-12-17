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
/*/
User Function ZPECF042()

    Local aStruct    As Array //Fields Struct
    Local aColumns   As Array //Browse Columns
    Local aFilter    As Array //Filter Array
    Local nX         As Numeric //Loop Control
    Local nOrder     As Numeric //Order
 
    aStruct := {}
    AAdd(aStruct, {"NUMREG"    , "N", 12                        , 00})
    AAdd(aStruct, {"VX5_CODIGO", "C", TamSX3("VX5_CODIGO")[01]  , TamSX3("VX5_CODIGO")[02]})   //Codigo Totvs
    AAdd(aStruct, {"VX5_DESCRI", "C", TamSX3("VX5_DESCRI")[01]  , TamSX3("VX5_DESCRI")[02]})   //Descrição
	AAdd(aStruct, {"MH2_TIPO"  , "C", TamSX3("MH2_TIPO")[01]    , TamSX3("MH2_TIPO")[02]})     //Tipo de Venda
    AAdd(aStruct, {"VS1_XPICKI", "C", TamSX3("VS1_XPICKI")[01]  , TamSX3("VS1_XPICKI")[02]})   //Agrupa Picking
    AAdd(aStruct, {"CO3_RANK"  , "C", TamSX3("CO3_RANK")[01]    , TamSX3("CO3_RANK")[02]})     //Rank Prioridade
    AAdd(aStruct, {"AB8_LOCAL" , "C", TamSX3("AB8_LOCAL")[01]   , TamSX3("AB8_LOCAL")[02]})    //Armazem Picking
    AAdd(aStruct, {"AA3_STAANT", "C", TamSX3("AA3_STAANT")[01]  , TamSX3("AA3_STAANT")[02]})   //Codigo de Integração RGLOG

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
 
    cQuery := "SELECT VX5.VX5_CHAVE, VX5.VX5_CODIGO, VX5.VX5_DESCRI "
    cQuery += "FROM " + RetSqlName("VX5") + " VX5 "
    cQuery += "WHERE VX5.VX5_FILIAL = '" + FWxFILIAL("VX5") + "' "
    cQuery += "  AND VX5.D_E_L_E_T_ = ' ' AND VX5.VX5_CHAVE = 'Z00'"
    cQuery += "ORDER BY VX5.VX5_CHAVE, VX5.VX5_CODIGO "
 
    cQuery := ChangeQuery(cQuery)
 
    PlsQuery(cQuery, cAliasQry)
 
    nOrder := 01
 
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



    DBSelectArea(cAliasTMP)
    (cAliasQry)->(DbGoTop())
    While !(cAliasQry)->(Eof())
        //Add Temporary Table
        If (RecLock(cAliasTMP, .T.))
            (cAliasTMP)->NUMREG      := nOrder
            //(cAliasTMP)->VX5_CHAVE  := (cAliasQry)->VX5_CHAVE
            (cAliasTMP)->VX5_CODIGO := (cAliasQry)->VX5_CODIGO  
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

    //Monta Browse
    (cAliasTMP)->(DbGoTop())
 
    oBrowse:= FWMBrowse():New()
 
    oBrowse:SetAlias(cAliasTMP) //Temporary Table Alias
    oBrowse:SetTemporary(.T.) //Using Temporary Table
    oBrowse:SetUseFilter(.T.) //Using Filter
    oBrowse:OptionReport(.F.) //Disable Report Print
    oBrowse:SetColumns(aColumns)
    //oBrowse:SetFieldFilter(aFilter) //Set Filters

	oBrowse:SetDescription("Cabeçalho dos Tipos de Pedidos")
	oBrowse:AddButton("Inclui"		      , {||ZPECF42A(1)})
	oBrowse:AddButton("Altera"            , {||ZPECF42A(2)})
	oBrowse:AddButton("Visualiza"         , {||ZPECF42A(3)})
	oBrowse:AddButton("Exclui"            , {||ZPECF42A(4)})
	oBrowse:SetProfileID( '1' )

    oBrowse:Activate(/*oDlg*/) //Caso deseje incluir em um componente de Tela (Dialog, Panel, etc), informar como parâmetro o objeto
 
    //Delete Temporary Table
    oTempTable:Delete()


Return 


Static Function ZPECF42A(_nOpcx)
Local aAreaAnt := GETAREA()
//Local _oCourierNw	:= TFont():New("Courier New",,,,.F.,,,,.F.,.F.)
Local _oCourierNw	:= TFont():New("Courier New",,20,,.F.,,,,.F.,.F.)
Local _bXTPIMPGWhen 
Local _nLin     := 13
//Local _nOpcx    := 3 
Local lRet	    := .T.

Begin Sequence

	Private aCombo := {"C=CIF","F=FOB","T=Por Conta Terceiro","R=Por Conta Remetente","D=Por Conta Destinatario","S=Sem Frete"}
	Private cTpPed   := ALLTRIM(VX5->VX5_CODIGO)  +  " - "  +  VX5->VX5_DESCRI
	Private cTpVda   := (cAliasTMP)->MH2_TIPO
	Private cPriorid := (cAliasTMP)->CO3_RANK
	Private cDePara  := (cAliasTMP)->AA3_STAANT
	Private cArm02   := (cAliasTMP)->AB8_LOCAL
	Private cAgrupa  := (cAliasTMP)->VS1_XPICKI

	_bXTPIMPGWhen := { || _nOpcx == 1 .Or. _nOpcx == 2  }
    bOK    := {|| nBTOP  := 1,IF(FVAL("bOK"),_oDlg:END(),nBTOP = 0)}
    bSair  := {|| nBTOP  := 0,_oDlg:END()}

    DEFINE MSDIALOG _oDlg TITLE "Manutenção do Tipo de Pedido ---> " + alltrim((cAliasTMP)->VX5_CODIGO) + " - "  +  (cAliasTMP)->VX5_DESCRI   FROM 180,180 TO 490,800 OF oMainWnd PIXEL  FONT _oCourierNw

	@ _nLin, 13 SAY 'Tipo de Venda: ' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
	//@ _nLin, 70 MSGET cFORPAG PICTURE PesqPict("SE4","E4_CODIGO") VALID (cFORPAG) F3 "SE4" WHEN .T. SIZE 35, 08 WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw
	//@ _nLin, 70  MSGET cFORPAG PICTURE PesqPict("SE4","E4_CODIGO") VALID !Empty(cFORPAG).And.xValDesc(cFORPAG,@cDesFP,@oDesFP,1) F3 "SE4" WHEN .T. SIZE 35, 08 WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw
	@ _nLin, 130 SAY oDesFP VAr cTpVda SIZE 75, 08  pixel Of _oDlg PIXEL FONT _oCourierNw

	_nLin += 20
	@ _nLin, 13 SAY 'Agrupa Picking:' PIXEL  Of _oDlg  PIXEL FONT _oCourierNw
//	@ _nLin, 70 MSGET cXMENNOT PICTURE PesqPict("VS1","VS1_MENNOT") WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw 
	@ _nLin, 130 SAY oDesFP VAr cAgrupa SIZE 75, 08  pixel Of _oDlg PIXEL FONT _oCourierNw


	_nLin += 20
	@ _nLin, 13 SAY 'Rank Prioridade:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
	//@ _nLin, 70 MSGET cXTPTRA PICTURE PesqPict("VX5_M5","VX5_CHAVE") VALID (cXTPTRA) F3 "VX5" WHEN .T. SIZE 35, 08 WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw
	//@ _nLin, 70 MSGET cXTPTRA PICTURE PesqPict("VX5_M5","VX5_CHAVE") VALID !Empty(cXTPTRA).And.xValDesc(cXTPTRA,@cDesTP,@oDesTP,2) F3 "VX5_M5" WHEN .T. SIZE 35, 08 WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw
	//@ _nLin, 170 SAY oDesTP VAr cDesTP SIZE 75, 08  Of _oDlg PIXEL FONT _oCourierNw
	@ _nLin, 130 SAY oDesFP VAr cPriorid SIZE 75, 08 pixel   Of _oDlg PIXEL FONT _oCourierNw


	_nLin += 20
	@ _nLin, 13 SAY 'Consulta Armazem 02:' PIXEL  Of _oDlg  PIXEL FONT _oCourierNw
//	@ _nLin, 70 MSGET cXPERDES PICTURE PesqPict("VS1","VS1_PERDES") VALID (cXPERDES) SIZE 35, 08 WHEN Eval( _bXTPIMPGWhen ) Of _oDlg PIXEL FONT _oCourierNw
	@ _nLin, 130 SAY oDesFP VAr cArm02 SIZE 75, 08   pixel of _oDlg PIXEL FONT _oCourierNw


	_nLin += 20
	@ _nLin, 13 SAY 'DE-PARA da RGLOG:' PIXEL Of _oDlg  PIXEL FONT _oCourierNw
	@ _nLin, 130 SAY oDesFP VAr cDePara SIZE 75, 08  Of pixel of _oDlg PIXEL FONT _oCourierNw
//	@ _nLin, 70 MsComboBOX oCombo Var cXTPPAG ITEMS aCombo VALID !Empty(cXTPPAG) SIZE 75, 08 Of _oDlg PIXEL FONT _oCourierNw
	//@ _nLin, 170 SAY oDesTP VAr cDesTP SIZE 75, 08  Of _oDlg PIXEL FONT _oCourierNw
//	@ _nLin, 170 SAY oDesFP VAr cDePara SIZE 75, 08  Of _oDlg PIXEL FONT _oCourierNw
    _nLin += 20
    if  _nOpcx = 4
	   @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF042D(), _oDlg:End()) OBJECT oButtOK
    elseif _nOpcx = 3
      // @ _nLin, 70 BMPBUTTON TYPE 1 ACTION ( (cAliasTMP)->(DbGoTop())  , oBrowse:Refresh(), _oDlg:End()) OBJECT oButtOK  
       @ _nLin, 100 BMPBUTTON TYPE 1 ACTION () OBJECT oButtOK  
    else 
       @ _nLin, 100 BMPBUTTON TYPE 1 ACTION (ZPECF13B(cXPICKI), _oDlg:End()) OBJECT oButtOK
    endif
    //@ _nLin,140 BMPBUTTON TYPE 2 ACTION TsClsObs(cXPICKI) OBJECT oButtCc
    @ _nLin,200 BMPBUTTON TYPE 2 ACTION _oDlg:End() OBJECT oButtCc
     
    ACTIVATE DIALOG _oDlg CENTERED

End Sequence
//SZK->(DbGoto(_nRegSZK))
    //DBSelectArea(cAliasTMP)
    //(cAliasTMP)->(DbGoTop())  
    //oBrowse:Refresh()
//oBrowseLeft:Refresh()
//oDlg:Refresh()
//RESTAREA(aAreaAnt)  
Return(lRet)


Static Function ZPECF042D()
Local lRet := .F.

	If MsgYesNo( "Confirma a Exclusão do Tipo de Pedido: " + Alltrim((cAliasTMP)->VX5_CODIGO) + "  -  " + Alltrim((cAliasTMP)->VX5_DESCRI) +" ? " )
       lRet := .T.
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
        DBSelectArea(cAliasTMP)
        (cAliasTMP)->(DbGoTop())        
         oBrowse:Refresh()
    Endif    
Return(lRet)
