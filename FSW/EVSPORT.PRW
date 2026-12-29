#Include 'TopConn.ch'
#INCLUDE "TOTVS.CH"
#INCLUDE 'FWPrintSetup.ch'
#INCLUDE "RPTDEF.CH"

/*/{Protheus.doc} EVSPORT
Calcula Comissao
@type function
@version 12.1.2210
@author Victor Ramon
@since 18/09/2024
/*/
User Function EVSPORT()
	Local aAreaAtu := GetArea()
	Local aParam   :={}
	Local aRet     :={}
	Local cPerg 		:= PadR('EVSPRORR',10)

	Private cFornec1  := Space(TamSx3('F1_FORNECE')[1])
	Private cFornec2  := Space(TamSx3('F1_FORNECE')[1])
	Private cLoja1    := Space(TamSx3('F1_LOJA')[1])
	Private cLoja2    := Space(TamSx3('F1_LOJA')[1])
	Private dDtDigt1  := Ctod("")
	Private dDtDigt2  := Ctod("")
	Private dDVenc1   := Ctod("")
	Private dDVenc2   := Ctod("")
	Private cNumDoc1  := Space(TamSx3("F1_DOC")[1])
	Private cNumDoc2  := Space(TamSx3("F1_DOC")[1])
	Private cSerie    := Space(TamSx3('F1_SERIE')[1])
	//Private cCodFil   := Space(TamSx3('F1_FILIAL')[1])
	Private cPrefix   := Space(TamSx3('E2_PREFIXO')[1])
	Private cBanco    := Space(TamSx3('E2_PORTADO')[1])


	Private cMarca   := ""
	Private aRecMark := ""

	Private nVlTotal := 0
	Private nTotTit  := 0
	Private VlrTotNF := 0
/*
	//aAdd(aPARAM,{1, "Filial: ", cCodFil , "@!" ,  ".T."  , "SM0"  , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Fornecedor De: ", cFornec1 , "@!" , ".T."  , "SA2"  , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Fornecedor Até: ", cFornec2 , "@!" , ".T."  , "SA2"  , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Tipo: ", cPrefix  , "@!" , ".T."  , "05"  , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Loja De: ", cLoja1   , "@!" , ".T."  ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Loja Até: ", cLoja2   , "@!" , ".T."  ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Nota Fiscal De: ", cNumDoc1 , "@!" , ".T."  ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Nota Fiscal Até: ", cNumDoc2 , "@!" , ".T."  ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Dt. Emissão De: ", dDtDigt1  , ""   , ""    ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Dt. Emissão Até: ", dDtDigt2  , ""   , ""    ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Dt. Venc De: ", dDVenc1  , ""   , ""    ,  ""    , ".T.", 80, .F.})
	aAdd(aPARAM,{1, "Dt. Venc Até: ", dDVenc2  , ""   , ""    ,  ""    , ".T.", 80, .F.})

	If !ParamBox(aPARAM,"Parametros",@aRET,,,,,,,,.T.,.T.)
		Alert("Cancelado pelo Usuario")
		Return
	Else
*/
	If Pergunte(cPerg,.T.)

		aRotina:={}

		cCodFil   := mv_par01
		cFornec1  := mv_par02
		cFornec2  := mv_par03
		cPrefix   := mv_par04
		cLoja1    := mv_par05
		cLoja2    := mv_par06
		cNumDoc1  := mv_par07
		cNumDoc2  := mv_par08
		dDtDigt1  := mv_par09
		dDtDigt2  := mv_par10
		dDVenc1   := mv_par11
		dDVenc2   := mv_par12

		xGLoadCom()

	EndIf

	RestArea(aAreaAtu)

Return()
/*/{Protheus.doc} xGLoadCom
Resgata Comissao
@type function
@version 12.1.2210 
@author Odair Junior
@since 09/04/2024
/*/
Static Function xGLoadCom()

	Local aSize	 := FWGetDialogSize( oMainWnd )
	Local cQuery := ""
	LOCAL nI     := 0
	Local lGrava := .F.
	Local nTotTit:= 0
	Local VlrTotNF:=0
	Local aAreaAtu := GetArea()

	Private cMarca   := ""
	Private aRecMark := ""

	Private aOrc	   	:= {}
	Private cAliasTemp  := ""
	Private nVlTotal:= 0

	Private oFWLayer
	Private oPanelUp
	Private oPanelDown
	Private oTempTable

	Private bOk     :=  {|| lGrava := .t., oDlg:End()}
	Private bCancel :=  {|| lGrava := .f.,oDlg:End()}

	//Fontes
	Private    cFontUti   := "Tahoma"
	Private    oFontSubN  := TFont():New(cFontUti,,-18,,.T.)

	Private lMarcar := .F.

	//AADD(aRotina,{"Vincular"  ,"U_Procbanco(),CloseBrowse() "   ,0,3})

	DEFINE MSDIALOG oDlg TITLE 'Seleção de títulos para troca de banco' FROM aSize[1],aSize[2] TO aSize[3],aSize[4] PIXEL Style DS_MODALFRAME

	// Monta Containers dos Componentes
	oFWLayer := FWLayer():New()
	oFWLayer:Init( oDlg, .F., .T. )
	oFWLayer:AddLine( 'UP', 85, .T. )
	oFWLayer:AddLine( 'DOWN', 15, .T. )

	oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
	oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )

	//Totalizador
//	@ 10, 10 SAY 'Total Selecionado: R$ ' + cValToChar(TRANSFORM(nVlTotal, "@E 999,999,999.99")) SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
//	@ 10, 300 SAY 'Total de Títulos: R$ ' + cValToChar(TRANSFORM(nTotTit, "@E 999,999,999.99")) SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	//@ 10, 590 SAY 'Valor NF: R$ '         + cValToChar(TRANSFORM(VlrTotNF, "@E 999,999,999.99")) SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown


	aCpos:={}
	aadd(aCpos,{"E2_OK"} )
	aadd(aCpos,{"E2_PREFIXO"} )
	aadd(aCpos,{"E2_NUM"} )
	aadd(aCpos,{"E2_PARCELA"} )
	aadd(aCpos,{"E2_TIPO"} )
	aadd(aCpos,{"E2_FORNECE"} )
	aadd(aCpos,{"E2_LOJA"} )
	aadd(aCpos,{"E2_NOMFOR"} )
	aadd(aCpos,{"E2_PORTADO"} )
	aadd(aCpos,{"E2_EMISSAO"} )
	aadd(aCpos,{"E2_VENCTO"} )
	aadd(aCpos,{"E2_VALOR"} )

	aFields:={}

	For nI := 1 To Len( aCpos )
		AADD( aFields, { GetSX3Cache(aCpos[nI,1],"X3_CAMPO"), GetSX3Cache(aCpos[nI,1],"X3_TIPO"), GetSX3Cache(aCpos[nI,1],"X3_TAMANHO"),GetSX3Cache(aCpos[nI,1],"X3_DECIMAL")} )
	Next nI

	AADD( aFields,  { "SE2_REC_WT", 'N', 09,0} )

	cAliasTemp := GetNextAlias()
	oTempTable:= FWTemporaryTable():New(cAliasTemp)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", {"SE2_REC_WT"} )
	oTempTable:Create()

	cMarca := GetMark()
/*
	cQuery := "SELECT R_E_C_N_O_  AS REC,E2_PREFIXO,E2_NUM,E2_PARCELA,E2_TIPO,E2_FORNECE,E2_LOJA,E2_NOMFOR,E2_EMISSAO,E2_VENCTO,E2_VALOR"+CRLF
	cQuery += " FROM "+RetSqlName('SE2')+" SE2 "           +CRLF
	cQuery += " WHERE E2_FILIAL = '"+FWxFilial('SE2')+"'"  +CRLF
	cQuery += " AND SE2.D_E_L_E_T_ =''"                    +CRLF
	cQuery += " AND E2_BAIXA='' "                          +CRLF
	cQuery += " AND E2_SALDO > 0 "                         +CRLF
	cQuery += " ORDER BY E2_NUM "                          +CRLF

*/
	cQuery := "SELECT R_E_C_N_O_  AS REC,E2_PREFIXO,E2_NUM,E2_PARCELA,E2_TIPO,E2_FORNECE,E2_LOJA,E2_NOMFOR,E2_EMISSAO,E2_VENCTO,E2_VALOR,E2_PORTADO"+CRLF
	cQuery += " FROM "+RetSqlName('SE2')+" SE2 "                     						+CRLF
	cQuery += " WHERE E2_FILIAL = '"+FWxFilial('SE2')+"'"             						+CRLF
	cQuery += " AND SE2.D_E_L_E_T_ =''"                               						+CRLF
	cQuery += " AND E2_BAIXA='' "                                     						+CRLF
	cQuery += " AND E2_NUMBOR='' "                                     						+CRLF//Nâo pode trocar portador de titulos enviado ao banco
	If !Empty(cPrefix)
		cQuery += " AND E2_TIPO='"+cPrefix+"' "                         					+CRLF
	EndIf
	cQuery += " AND E2_FORNECE BETWEEN'"+cFornec1+"'  And '"+cFornec2+"'"  					+CRLF
	cQuery += " AND E2_LOJA BETWEEN   '"+cLoja1+"'    And '"+cLoja2+"'"   					+CRLF
	cQuery += " AND E2_NUM BETWEEN    '"+cNumDoc1+"' And '"+cNumDoc2+"'" 					+CRLF
	cQuery += " AND E2_EMISSAO BETWEEN    '"+DTOS(dDtDigt1)+"' And '"+DTOS(dDtDigt2)+"'" 	+CRLF
	cQuery += " AND E2_VENCTO BETWEEN '"+DTOS(dDVenc1)+"' And '"+DTOS(dDVenc2)+"'" 			+CRLF
	cQuery += " AND E2_SALDO > 0"                                     						+CRLF
	cQuery += " ORDER BY E2_NUM"                                     						+CRLF

	cQuery := ChangeQuery( cQuery )
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"graf")

	dbSelectArea("graf")
	dbgotop()

	If graf->(!eof() )
		while graf->(!eof() )
			Reclock(oTempTable:GetAlias(),.T.)
			(cAliasTemp)->E2_OK      := '  '
			(cAliasTemp)->E2_PREFIXO := graf->E2_PREFIXO
			(cAliasTemp)->E2_NUM     := graf->E2_NUM
			(cAliasTemp)->E2_PARCELA := graf->E2_PARCELA
			(cAliasTemp)->E2_TIPO    := graf->E2_TIPO
			(cAliasTemp)->E2_FORNECE := graf->E2_FORNECE
			(cAliasTemp)->E2_LOJA    := graf->E2_LOJA
			(cAliasTemp)->E2_NOMFOR  := graf->E2_NOMFOR
			(cAliasTemp)->E2_PORTADO  := graf->E2_PORTADO
			(cAliasTemp)->E2_EMISSAO := stod(graf->E2_EMISSAO)
			(cAliasTemp)->E2_VENCTO := stod(graf->E2_VENCTO)
			(cAliasTemp)->E2_VALOR   := round(graf->E2_VALOR,2)
			(cAliasTemp)->SE2_REC_WT := graf->REC
			(cAliasTemp)->(msUnlock())

			graf->( DbSkip() )
		Enddo
	EndIf

	graf->(DbCloseArea())

	DbSelectArea(cAliasTemp)
	Dbgotop()


	oMark := FWMarkBrowse():New()
	oMark:SetAlias(cAliasTemp)
	oMark:SetOwner(oPanelUp)
	oMark:SetDescription('Seleção de títulos para troca de banco')
	oMark:SetFieldMark( 'E2_OK' )
	oMark:setMark(cMarca, cAliasTemp, "E2_OK")
	oMark:SetCustomMarkRec({||DBLCLICK(oMark)})
	oMark:DisableReport()
	oMark:SetSeeAll(.T.)
	oMark:SetTemporary(.T.)
	oMark:SetColumns(fBuildColumns())
	oMark:Activate()

	ACTIVATE MSDIALOG oDlg CENTERED ON INIT EnchoiceBar(oDlg,bOk,bCancel)

	If lGrava
		U_Procbanco()
	EndIF

	If Select(cAliasTemp)>0
		(cAliasTemp)->(DbCloseArea())
	endif

	oTempTable:Delete()
	oMark:DeActivate()
	FreeObj(oTempTable)
	FreeObj(oMark)

	RestArea(aAreaAtu)

Return()
Static Function fBuildColumns()

	Local nX       := 0
	Local aColumns := {}
	Local aStruct  := {}

	aStruct := (cAliasTemp)->(DBStruct())
	aadd(aStruct, {"E2_OK",   "C", 2, 0})

	For nX := 2 To Len(aFields)
		AAdd(aColumns,FWBrwColumn():New())
		aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
		If aStruct[nX][1] == "SE2_REC_WT"
			aColumns[Len(aColumns)]:SetTitle("SE2_REC_WT")
		Else
			aColumns[Len(aColumns)]:SetTitle(FWX3Titulo(aStruct[nX][1]))
		EndIf
		aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
		aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
	Next nX
Return aColumns


/*/{Protheus.doc} Procbanco
Processa Baixa
@type function
@version 12.1.2210 
@author consultor.01
@since 09/04/2024
/*/
User Function Procbanco()
	Local lErro    :=.f.
	Local aParam   :={}
	Local aRet     :={}

	aAdd(aPARAM,{1, "Digite novo Banco   ", cBanco , "@!" , "ExistCpo('SA6',MV_PAR01,,,,.F.)"  , "SA6"  , ".T.", 40, .F.})

	If !ParamBox(aPARAM,"Parametros",@aRET,,,,,,,,.T.,.T.)
		Alert("Cancelado pelo Usuario")
		Return
	Else
		cBanco := aRet[1]
	EndIf

	BeginTran()
	DBSELECTAREA('SE2')
	DbSelectArea(cAliasTemp)
	Dbgotop()
	while (cAliasTemp)->(!eof() )

		If !empty((cAliasTemp)->E2_OK )
			SE2->(DBGOTO( (cAliasTemp)->SE2_REC_WT))

			Reclock("SE2",.F.)
			E2_PORTADO := cBanco //Vencto Real
			SE2->(msUnlock())
		EndIf
		(cAliasTemp)->( DbSkip() )
	Enddo

	if !lErro
		EndTran()
	EndIf

Return()


/*/{Protheus.doc} DBLCLICK
Double Click
@type function
@version  12.1.2210
@author Odair Junior
@since 09/04/2024
/*/
Static Function DBLCLICK(oMark)
	Local aArea := (cAliasTemp)->(GetArea())

	lRet := .T.

	// Verifica se o item está sendo marcado ou desmarcado
	If ( !oMark:IsMark() )
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK := oMark:Mark()
		(oMark:Alias())->(MsUnLock())

		nVlTotal += (oMark:Alias())->E2_VALOR
	Else
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK  := ""
		(oMark:Alias())->(MsUnLock())

		nVlTotal -= (oMark:Alias())->E2_VALOR
	EndIf

	If oMark <> nil
		oMark:Refresh()
	Endif
	If oPanelDown <> nil
		oPanelDown:Refresh()
	Endif

	RestArea(aArea)

Return .T.
