#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} EVSPRORR
Prorrogação de titulos a pagar e a receber
@type function
@version 12.1.2210
@author Victor Ramon - DV2
@since 09/04/2023
/*/
User Function EVSPRORR()
	Local aAreaAtu	  := GetArea()
	Local cPerg

	Private cCliFor1
	Private cCliFor2
	Private cLoja1
	Private cLoja2
	Private dDtDigt1
	Private dDtDigt2
	Private dDVenc1
	Private dDVenc2
	Private cNumDoc1
	Private cNumDoc2
	Private cCodFil1
	Private cCodFil2
	Private cTpCaoa1
	Private cTpCaoa2
	// 000539 - 04/02/2026 - Variaveis para filtro de natureza no filtro avancado
	Private cNatFilt1 := Space(TamSx3('E2_NATUREZ')[1])
	Private cNatFilt2 := Space(TamSx3('E2_NATUREZ')[1])
	Private cNatCAOA1 := Space(TamSx3('E2_XTNATUR')[1])
	Private cNatCAOA2 := Space(TamSx3('E2_XTNATUR')[1])
	Private nMarcaT
	Private cMarca   := ""
	Private aRecMark := ""
	Private nVlTotal := 0
	Private nTotTit  := 0
	Private VlrTotNF := 0

	Private aCpos		:= {}
	Private cQuery := ""
	Private _cTabela
	Private _cCpo_Ok
	Private _cCpo_Fil
	Private _Cpo_RecWT
	Private _cTitBrow
	Private _cParDias
	Private _lCtaPag	:= 	( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050"))
	Private bAcao		:= {|lFim| U_RunExecAuto(@lFim, _lCtaPag) }

	// Filtro Avançado
	Private _aParInf 	:= {}
	Private cProFilFil	:= ""
	Private c1Avancado  := ""
	Private c1CpAvanc   := ""
	Private c2Avancado  := ""
	Private c2CpAvanc   := ""
	Private c3Avancado  := ""
	Private c3CpAvanc   := ""
	Private c4Avancado  := ""
	Private c4CpAvanc   := ""
	Private c5Avancado  := ""
	Private c5CpAvanc   := ""
	Private c6Avancado  := ""
	Private c6CpAvanc   := ""
	Private lAprFis
	Private lAprFin

	If _lCtaPag

		u_EVSShowUsr(@lAprFis, @lAprFin)

		_cParDias	:= "CAOA_PROR2"
		cPerg		:= 'EVSPRORR'
		_cTitBrow	:= "AP"

		_cTabela	:= "SE2"
		_cCpo_Ok	:= "E2_OK"
		_cCpo_Fil	:= "E2_FILIAL"
		_Cpo_RecWT	:= "SE2_REC_WT"

		cCliFor1	:= Space(TamSx3('E2_FORNECE')[1])
		cLoja1		:= Space(TamSx3('E2_LOJA')[1])
		cNumDoc1	:= Space(TamSx3("E2_NUM")[1])
		cCodFil1	:= Space(TamSx3('E2_FILIAL')[1])
		cTpCaoa1	:= Space(TamSx3('E2_XTPSAP')[1])

		aadd(aCpos,{"E2_OK"} )
		aadd(aCpos,{"E2_FILIAL"} )
		aadd(aCpos,{"E2_FILORIG"} )
		aadd(aCpos,{"E2_PREFIXO"} )
		aadd(aCpos,{"E2_NUM"} )
		aadd(aCpos,{"E2_PARCELA"} )
		aadd(aCpos,{"E2_TIPO"} )
		aadd(aCpos,{"E2_FORNECE"} )
		aadd(aCpos,{"E2_LOJA"} )
		aadd(aCpos,{"E2_NOMFOR"} )
		aadd(aCpos,{"E2_EMISSAO"} )
		aadd(aCpos,{"E2_VENCTO"} )
		aadd(aCpos,{"E2_VALOR"} )
		aadd(aCpos,{"E2_HIST"} )
		aadd(aCpos,{"E2_ORIGEM"} )
		aadd(aCpos,{"E2_XTPSAP"} )
		aadd(aCpos,{"E2_XNUMATR"} )
		aadd(aCpos,{"E2_XPLACA"} )
		aadd(aCpos,{"E2_XCHASSI"} )
		aadd(aCpos,{"E2_XREFERE"} )
		aadd(aCpos,{"E2_XREFER1"} )
		aadd(aCpos,{"E2_XREFER2"} )
		aadd(aCpos,{"E2_XOBSJUT"} )
		aadd(aCpos,{"E2_XSTAPRO"} )
		aadd(aCpos,{"E2_XDTAPRO"} )
		aadd(aCpos,{"E2_XOBSREP"} )
		aadd(aCpos,{"E2_XDTREPR"} )
		aadd(aCpos,{"E2_XHISTAL"} )
	Else
		_cParDias	:= "CAOA_PRE1B"
		cPerg		:= 'EVSPROE1'
		_cTitBrow	:= "CR"

		_cTabela	:= "SE1"
		_cCpo_Ok	:= "E1_OK"
		_cCpo_Fil	:= "E1_FILIAL"
		_Cpo_RecWT	:= "SE1_REC_WT"

		cCliente1	:= Space(TamSx3('E1_CLIENTE')[1])
		cLoja1		:= Space(TamSx3('E1_LOJA')[1])
		cNumDoc1	:= Space(TamSx3("E1_NUM")[1])
		cCodFil1	:= Space(TamSx3('E1_FILIAL')[1])
		cTpCaoa1	:= Space(TamSx3('E1_XTPSAP')[1])

		aadd(aCpos,{"E1_OK"} )
		aadd(aCpos,{"E1_FILIAL"} )
		aadd(aCpos,{"E1_FILORIG"} )
		aadd(aCpos,{"E1_PREFIXO"} )
		aadd(aCpos,{"E1_NUM"} )
		aadd(aCpos,{"E1_PARCELA"} )
		aadd(aCpos,{"E1_TIPO"} )
		aadd(aCpos,{"E1_CLIENTE"} )
		aadd(aCpos,{"E1_LOJA"} )
		aadd(aCpos,{"E1_NOMCLI"} )
		aadd(aCpos,{"E1_EMISSAO"} )
		aadd(aCpos,{"E1_VENCTO"} )
		aadd(aCpos,{"E1_VALOR"} )
		aadd(aCpos,{"E1_HIST"} )
		aadd(aCpos,{"E1_ORIGEM"} )
		aadd(aCpos,{"E1_XTPSAP"} )
		aadd(aCpos,{"E1_XNUMATR"} )
		aadd(aCpos,{"E1_XPLACA"} )
		aadd(aCpos,{"E1_XCHASSI"} )
		aadd(aCpos,{"E1_XOBSJUT"} )
		aadd(aCpos,{"E1_XSTAPRO"} )
		aadd(aCpos,{"E1_XDTAPRO"} )
		aadd(aCpos,{"E1_XOBSREP"} )
		aadd(aCpos,{"E1_XDTREPR"} )
		aadd(aCpos,{"E1_XHISTAL"} )
	Endif

	If Pergunte(cPerg,.T.)
		dDtDigt1  := Ctod("")
		dDtDigt2  := Ctod("")
		dDVenc1   := Ctod("")
		dDVenc2   := Ctod("")
		nMarcaT   := 0

		cLoja2    := cLoja1
		cNumDoc2  := cNumDoc1
		cCodFil2  := cCodFil1
		cTpCaoa2  := cTpCaoa1

		aRotina:={}
		cCodFil1  := mv_par01
		cCodFil2  := mv_par02

		cLoja1    := mv_par05
		cLoja2    := mv_par06
		cNumDoc1  := mv_par07
		cNumDoc2  := mv_par08
		dDtDigt1  := mv_par09
		dDtDigt2  := mv_par10
		dDVenc1   := mv_par11
		dDVenc2   := mv_par12
		nMarcaT   := mv_par13
		cTpCaoa1  := mv_par14
		cTpCaoa2  := mv_par15

		If _lCtaPag
			u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PROR3",.F.,"000001"), 2)
		Else
			u_ZCREXECREL( XFILIAL("ZCR"), SuperGetMV("CAOA_PRE1C",.F.,"000022"), 2)
		EndIF

		If _lCtaPag
			cCliFor1  := mv_par03
			cCliFor2  := mv_par04

			cQuery := "SELECT R_E_C_N_O_  AS REC"+CRLF
			cQuery += " FROM "+RetSqlName('SE2')+" SE2 "                     						+CRLF
			cQuery += " WHERE "							                     						+CRLF
			cQuery += U_EVSRETSQL("ALTVE")

		Else

			cCliente1  := mv_par03
			cCliente2  := mv_par04
			cQuery := "SELECT R_E_C_N_O_  AS REC"+CRLF
			cQuery += " FROM "+RetSqlName('SE1')+" SE1 WHERE "                 						+CRLF
			If ! Empty( cCodFil2 )
				cQuery += " E1_FILIAL BETWEEN'"+cCodFil1+"'  And '"+cCodFil2+"' AND "  				+CRLF
			Endif
			cQuery += " SE1.D_E_L_E_T_ =''"                               							+CRLF
			If ! Empty( cCliente2 )
				cQuery += " AND E1_CLIENTE BETWEEN'"+cCliente1+"'  And '"+cCliente2+"'"  			+CRLF
			EndIF
			If ! Empty( cLoja2 )
				cQuery += " AND E1_LOJA BETWEEN   '"+cLoja1+"'    And '"+cLoja2+"'"   				+CRLF
			EndIF
			If ! Empty( cNumDoc2 )
				cQuery += " AND E1_NUM BETWEEN    '"+cNumDoc1+"' And '"+cNumDoc2+"'" 				+CRLF
			EndIF
			If ! Empty( dDtDigt2 )
				cQuery += " AND E1_EMISSAO BETWEEN    '"+DTOS(dDtDigt1)+"' And '"+DTOS(dDtDigt2)+"'"+CRLF
			EndIF
			If ! Empty( dDVenc2 )
				cQuery += " AND E1_VENCTO BETWEEN '"+DTOS(dDVenc1)+"' And '"+DTOS(dDVenc2)+"'" 		+CRLF
			EndIF
			If ! Empty( cTpCaoa2 )
				cQuery += " AND E1_XTPSAP BETWEEN'"+cTpCaoa1+"'  And '"+cTpCaoa2+"'"  					+CRLF
			Endif
			cQuery += " AND E1_BAIXA='' "                                     						+CRLF
			cQuery += " AND E1_NUMBOR='' "                                     					    +CRLF
			cQuery += " AND E1_DATABOR='' "                                     					+CRLF
			cQuery += " AND E1_SALDO > 0"                                     						+CRLF

		Endif
    /*------------ FILTRO AVANCADO ------------*/
		cQuery += U_ExecFilAvanc( _lCtaPag)
		cQuery += " ORDER BY REC"                                     						+CRLF

		If _lCtaPag
			MsgAlert( "SOU USUARIO : "+iIf(lAprFis,"FISCAL",iIF(lAprFin,"CT.A PAGAR","OUTROS"))+CRLF+ cQuery, ;
				"ORIENTAÇÃO AO USUÁRIO")
		Endif
		xGLoadTit()
	EndIf
	RestArea(aAreaAtu)

Return()
/*/{Protheus.doc} xGLoadTit
Resgata Comissao
@type function
@version 12.1.2210 
@author Victor Ramon - DV2
@since 09/04/2024
/*/
Static Function xGLoadTit()

	Local aSize	 := FWGetDialogSize( oMainWnd )
	LOCAL nI     := 0
	Local lGrava := .F.
	Local aAreaAtu := GetArea()

	Local cTitulo := 'Prorrogando titulos '+_cTitBrow
	Local cMsg := 'Processando'
	Local lAborta := .T.
	Local aParam   :={}
	Local aRet     :={}
	Local nCtt

	Private dDtDigt		:= Ctod("")
	Private cMarca   	:= ""
	Private aRecMark	:= ""

	Private aOrc	   	:= {}
	Private _cAliasPror  := ""
	Private nQtTotal:= 0

	Private oFWLayer
	Private oPanelUp
	Private oPanelDown
	Private oTempTable

	Private bOk     :=  {|| lGrava := .t., oDlg:End()}
	Private bCancel :=  {|| lGrava := .f.,oDlg:End()}

	//Fontes
	Private cFontUti   := "Tahoma"
	Private oFontSubN  := TFont():New(cFontUti,,-18,,.T.)
	Private oVarQtdT

	Private lMarcar := .F.

	DEFINE MSDIALOG oDlg TITLE 'Seleção de títulos para prorrogação' FROM aSize[1],aSize[2] TO aSize[3],aSize[4] PIXEL Style DS_MODALFRAME

	// Monta Containers dos Componentes
	oFWLayer := FWLayer():New()
	oFWLayer:Init( oDlg, .F., .T. )
	oFWLayer:AddLine( 'UP', 85, .T. )
	oFWLayer:AddLine( 'DOWN', 15, .T. )

	oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
	oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )

	//Totalizador
	@ 08,010 SAY 'Quantidade Selecionada: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	@ 08,140 MSGET oVarQtdT VAR nQtTotal Picture "999,999" SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

	aFields:={}
	For nI := 1 To Len( aCpos )
		AADD( aFields, { ;
			GetSX3Cache(aCpos[nI,1],"X3_CAMPO"), ;
			GetSX3Cache(aCpos[nI,1],"X3_TIPO"), ;
			GetSX3Cache(aCpos[nI,1],"X3_TAMANHO"), ;
			GetSX3Cache(aCpos[nI,1],"X3_DECIMAL"), ;
			} )
	Next nI
	AADD( aFields,  { _Cpo_RecWT, 'N', 09,0} )

	_cAliasPror := GetNextAlias()
	oTempTable:= FWTemporaryTable():New(_cAliasPror)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", { _cCpo_Fil} )
	oTempTable:Create()
	cMarca := GetMark()

	cQuery := ChangeQuery( cQuery )
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"graf")
	dbSelectArea("graf")
	graf->( dbgotop())
	If graf->(!eof() )
		while graf->(!eof() )
			Reclock(oTempTable:GetAlias(),.T.)
			If nMarcaT == 1
				(_cAliasPror)->(&_cCpo_Ok)	:= cMarca
				++nQtTotal
			Else
				(_cAliasPror)->(&_cCpo_Ok)	:= '  '
			Endif

			(_cTabela)->(DBGOTO( graf->REC))
			For nCtt := 2 to Len( aCpos)	// Ignora E?_OK
				(_cAliasPror)->&( aCpos[ nCtt][1])	:= (_cTabela)->&(aCpos[ nCtt][1])
			Next
			(_cAliasPror)->&( _Cpo_RecWT)	:= graf->REC
			(_cAliasPror)->(msUnlock())
			graf->( DbSkip() )
		Enddo
	EndIf
	graf->(DbCloseArea())
	DbSelectArea(_cAliasPror)
	Dbgotop()

	oMark := FWMarkBrowse():New()
	oMark:SetAlias(_cAliasPror)
	oMark:SetOwner(oPanelUp)
	oMark:SetDescription('Seleção de títulos para prorrogação')
	oMark:SetFieldMark( _cCpo_Ok )
	oMark:setMark(cMarca, _cAliasPror, _cCpo_Ok)
	oMark:SetCustomMarkRec({||DBLCLICK(oMark)})
	oMark:SetAllMark( {||FMarkAll(oMark, cMarca, _cAliasPror)})
	oMark:DisableReport()
	oMark:SetSeeAll(.T.)
	oMark:SetTemporary(.T.)
	oMark:SetColumns(fBuildColumns())

	// Define Menu da rotina Chamadora
	aGetArotina := aRotina	// Bkp de Arotina caso exista
	aRotina:={} //Limpar arotina PAI
	oMark:SetMenuDef( STRTRAN(PROCNAME(),"U_",""))
	oMark:Activate()
	aRotina:=aGetArotina //Retorna arotina PAI

	ACTIVATE MSDIALOG oDlg CENTERED ON INIT EnchoiceBar(oDlg,bOk,bCancel)

	If lGrava
		aAdd(aPARAM,{1, "NOVA DATA : ", dDtDigt  , ""   , "u_VlsDiasPar(MV_PAR01)"  ,  ""    , ".T.", 80, .F.})
		If !ParamBox(aPARAM,"Parametros",@aRET,,,,,,,,.T.,.T.)
			Alert("Cancelado pelo Usuario")
		Else
			dDtDigt := aRet[1]
			Processa( bAcao, cTitulo, cMsg, lAborta )
		EndIf
	EndIF

	If Select(_cAliasPror)>0
		(_cAliasPror)->(DbCloseArea())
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

	aStruct := (_cAliasPror)->(DBStruct())
	aadd(aStruct, { _cCpo_Ok,   "C", 2, 0})

	For nX := 2 To Len(aFields)
		if !(aStruct[ nX][1] $  _Cpo_RecWT)
			AAdd(aColumns,FWBrwColumn():New())
			aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
			aColumns[Len(aColumns)]:SetTitle(FWX3Titulo(aStruct[nX][1]))
			aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
			aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
			aColumns[Len(aColumns)]:SetPicture( Alltrim( X3PICTURE( aStruct[nX][1])))
		Endif
	Next nX
Return aColumns


/*/{Protheus.doc} RunExecAuto
Processa Baixa
@type function
@version 12.1.2210 
@author consultor.01
@since 09/04/2024
/*/
User Function RunExecAuto( lFim, lCtaPag)
	Local nX
	LOCAL aVetSE1 := {}
	LOCAL aVetSE2 := {}
	Local nTotReg	:=	0
	Local nFalhou	:=	0
	Local cMsgLog	:= ""
	Local cLogErro	:= ""
	Local aErroAuto
	Local cFilAntBK := cFilAnt
	Private lAutoErrNoFile 	:= .T.
	Private lMsHelpAuto 	:= .T.
	Private lMsErroAuto		:= .F.

	ProcRegua( nQtTotal)
	DBSELECTAREA( _cTabela)
	DbSelectArea(_cAliasPror)
	(_cAliasPror)->( DbGoTop() )
	_cFilKey := ""
	while (_cAliasPror)->(!eof() )
		If lFim
			Exit
		EndIf
		aVetSE1 := {}
		aVetSE2 := {}
		If !empty((_cAliasPror)->&( _cCpo_Ok) )
			IncProc()
			nTotReg++

			If lCtaPag
				SE2->(DBGOTO( (_cAliasPror)->SE2_REC_WT))
				// Prepara o array para o execauto
				aAdd(aVetSE2, {"E2_FILIAL"	, SE2->E2_FILIAL	,	Nil})
				aAdd(aVetSE2, {"E2_PREFIXO" , SE2->E2_PREFIXO	,	Nil})
				aAdd(aVetSE2, {"E2_NUM"		, SE2->E2_NUM		,	Nil})
				aAdd(aVetSE2, {"E2_PARCELA" , SE2->E2_PARCELA	,	Nil})
				aAdd(aVetSE2, {"E2_TIPO"	, SE2->E2_TIPO		,	Nil})
				aAdd(aVetSE2, {"E2_FORNECE" , SE2->E2_FORNECE	,	Nil})
				aAdd(aVetSE2, {"E2_LOJA"	, SE2->E2_LOJA		,	Nil})
				aAdd(aVetSE2, {"E2_NATUREZ"	, SE2->E2_NATUREZ	,	Nil})
				aAdd(aVetSE2, {"E2_EMISSAO"	, SE2->E2_EMISSAO	,	Nil})
				Aadd(aVetSE2, {"E2_XTPSAP"	, SE2->E2_XTPSAP	,	Nil})
				aAdd(aVetSE2, {"E2_VENCTO"	, dDtDigt			,	Nil})
				aAdd(aVetSE2, {"E2_VENCREA"	, dDtDigt			,	Nil})
				aAdd(aVetSE2, {"E2_VALOR"	, SE2->E2_VALOR		,	Nil})

				cMsgLog	+= "Filial	: "	+ SE2->E2_FILIAL + CRLF
				cMsgLog	+= "Prefixo : "	+ SE2->E2_PREFIXO + CRLF
				cMsgLog	+= "Numero	: "	+ SE2->E2_NUM + CRLF
				cMsgLog	+= "Parcela : "	+ SE2->E2_PARCELA + CRLF
				cMsgLog	+= "Tipo	: "	+ SE2->E2_TIPO + CRLF
				cMsgLog	+= "Fornece : "	+ SE2->E2_FORNECE + CRLF
				cMsgLog	+= "Loja	: "	+ SE2->E2_LOJA + CRLF
			Else
				SE1->(DBGOTO( (_cAliasPror)->SE1_REC_WT))
				// Prepara o array para o execauto
				aAdd(aVetSE1, {"E1_FILIAL"	, SE1->E1_FILIAL	,	Nil})
				aAdd(aVetSE1, {"E1_PREFIXO" , SE1->E1_PREFIXO	,	Nil})
				aAdd(aVetSE1, {"E1_NUM"		, SE1->E1_NUM		,	Nil})
				aAdd(aVetSE1, {"E1_PARCELA" , SE1->E1_PARCELA	,	Nil})
				aAdd(aVetSE1, {"E1_TIPO"	, SE1->E1_TIPO		,	Nil})
				aAdd(aVetSE1, {"E1_CLIENTE" , SE1->E1_CLIENTE	,	Nil})
				aAdd(aVetSE1, {"E1_NOMCLI"	, SE1->E1_NOMCLI	,  	Nil})
				aAdd(aVetSE1, {"E1_LOJA"	, SE1->E1_LOJA		,	Nil})
				aAdd(aVetSE1, {"E1_NATUREZ"	, SE1->E1_NATUREZ	,	Nil})
				aAdd(aVetSE1, {"E1_EMISSAO"	, SE1->E1_EMISSAO	,	Nil})
				Aadd(aVetSE1, {"E1_XTPSAP"	, SE1->E1_XTPSAP	,	Nil})
				aAdd(aVetSE1, {"E1_VENCTO"	, dDtDigt			,	Nil})
				aAdd(aVetSE1, {"E1_VENCREA"	, dDtDigt			,	Nil})
				aAdd(aVetSE1, {"E1_VALOR"	, SE1->E1_VALOR		,	Nil})

				cMsgLog	+= "Filial	: "	+ SE1->E1_FILIAL + CRLF
				cMsgLog	+= "Prefixo : "	+ SE1->E1_PREFIXO + CRLF
				cMsgLog	+= "Numero	: "	+ SE1->E1_NUM + CRLF
				cMsgLog	+= "Parcela : "	+ SE1->E1_PARCELA + CRLF
				cMsgLog	+= "Tipo	: "	+ SE1->E1_TIPO + CRLF
				cMsgLog	+= "Cliente : "	+ SE1->E1_CLIENTE + CRLF
				cMsgLog	+= "Loja	: "	+ SE1->E1_LOJA + CRLF
			Endif
			Begin transaction
				lMsErroAuto := .F.
				cFilTmp := GetFil( &(_cCpo_Fil))
				If cFilAnt <> cFilTmp
					cFilAnt := cFilTmp
				Endif

				If lCtaPag
					MsExecAuto( { |x,y,z| FINA050(x,y,z)}, aVetSE2,, 4) // 3 - Inclusao, 4 - Alteração, 5 - Exclusão
				Else
					MsExecAuto( { |x,y| FINA040(x,y)}, aVetSE1, 4) // 3 - Inclusao, 4 - Alteração, 5 - Exclusão
				Endif

				cFilAnt	:= cFilAntBK

				If lMsErroAuto
					cLogErro := ""
					aErroAuto := GetAutoGRLog()
					For nX := 1 To Len(aErroAuto)
						cLogErro += IIF(ValType(aErroAuto[nX]) == 'C', aErroAuto[nX], '') + CRLF
					Next nX

					nFalhou++
					cMsgLog	+= " ==> ERRO : " + CRLF
					cMsgLog	+= cLogErro + CRLF
				Else
					cMsgLog	+= " ==> OK !" + CRLF
				EndIf
			End Transaction
		Endif
		(_cAliasPror)->( DbSkip() )
	Enddo

	u_zMsgLog(cMsgLog, "Log => Quantidade OK : "+Alltrim( Str( nTotReg-nFalhou))+CRLF+" ==> Qtde com Erro : "+Alltrim( Str( nFalhou)), 1, .f.)
Return


/*/{Protheus.doc} DBLCLICK
Double Click
@type function
@version  12.1.2210
@author Victor Ramon - DV2
@since 09/04/2024
/*/
Static Function DBLCLICK(oMark)
	Local aArea := (_cAliasPror)->(GetArea())

	If ( !oMark:IsMark() )	// Verifica se o item está sendo marcado ou desmarcado
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->&( _cCpo_Ok) := oMark:Mark()
		(oMark:Alias())->(MsUnLock())
		++nQtTotal
	Else
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->&( _cCpo_Ok)  := ""
		(oMark:Alias())->(MsUnLock())
		--nQtTotal
	EndIf

	If oMark <> nil
		oMark:Refresh()
	Endif
	If oPanelDown <> nil
		oPanelDown:Refresh()
	Endif

	RestArea(aArea)

Return .T.

//---------------------------------------------------------------------
/*/{Protheus.doc} FMarkAll
Inverte a indicação de seleção de todos registros do Browse.
@Param		oMark	->	Objeto contendo campo de seleção
@Return	Nil
/*/
//---------------------------------------------------------------------
Static Function FMarkAll( oTmpMark, cMark, cAlias )
	Local nRecno	:= ( cAlias)->( Recno())

	( cAlias)->( DBGoTop())
	While ( cAlias)->( !Eof())
		If RecLock( cAlias,.F.)
			If ! alltrim(( cAlias )->&( _cCpo_Ok)) == cMark
				( cAlias)->&( _cCpo_Ok) := cMark
				++nQtTotal
			Else
				( cAlias)->&( _cCpo_Ok) := "  "
				--nQtTotal
			EndIf
			( cAlias)->( MsUnlock() )
		EndIf
		( cAlias )->( DBSkip() )
	End
	( cAlias )->( DBGoTo( nRecno ) )

	oVarQtdT:Refresh(.t.)

	If oTmpMark <> nil
		oTmpMark:Refresh(.t.)
	Endif
Return()


/*/{Protheus.doc} ParProrr
Função de usuário para editar um parâmetro do sistema em tempo de execução.

@author Renato Bandeira
@since 17/07/2025
@version 1.0
@return Nil

@example
U_ParProrr() // Chama a função para editar o parâmetro definido internamente
/*/
User Function ParProrr()
	Local nValAtual  := 0
	Local cDescParam   := ""
	Local cTitulo
	Local oDlg
	Local oGetParam
	Local _lCtaPag	:= 	( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050"))
	Local cParamNome

	If _lCtaPag
		cParamNome := "CAOA_PROR2"
	Else
		cParamNome := "CAOA_PRE1B"
	Endif
	cTitulo      := "Parâmetro (" + cParamNome + ")"

	DbSelectArea("SX6")
	SX6->(DbSetOrder(1))
	If !SX6->(DbSeek(xFilial("SX6") + cParamNome))
		MsgStop("O parâmetro " + cParamNome + " não foi encontrado na tabela SX6.", cTitulo)
		Return
	EndIf

	cDescParam  := Trim(SX6->X6_DESCRIC)
	nValAtual := GetMV(cParamNome)

	DEFINE MSDIALOG oDlg TITLE cTitulo FROM 0, 0 TO 200, 200 PIXEL	// 500,800

	@ 000, 000 MSPANEL oPanel OF oPanel SIZE 200, 250 COLOR CLR_WHITE RAISED	// 400,250
	oPanel:Align := CONTROL_ALIGN_ALLCLIENT

	@ 10, 10 SAY cDescParam OF oPanel PIXEL
	@ 030, 010 GET oGetParam VAR nValAtual OF oPanel SIZE 080,12 PIXEL PICT "999"

	DEFINE SBUTTON FROM 065, 035 TYPE 1 ACTION (lContinua := .T., oDlg:End()) ENABLE OF oPanel	// 215,190 -50
	DEFINE SBUTTON FROM 065, 065 TYPE 2 ACTION (lContinua := .F., oDlg:End()) ENABLE OF oPanel

	ACTIVATE MSDIALOG oDlg CENTERED

	If lContinua .And. nValAtual > 0
		If SetMV(cParamNome, nValAtual)
			MsgInfo("Parâmetro " + cParamNome + " atualizado com sucesso!", cTitulo)
		Else
			MsgStop("Falha ao tentar atualizar o parâmetro " + cParamNome + ".", cTitulo)
		EndIf
	EndIf

Return


/*/{Protheus.doc} u_VlsDiasPar
Função que valida a data informada na prorrogação
@author 
@since 24/07/2025
@example "u_VlsDiasPar(MV_PAR01)"
/*/
User Function VlsDiasPar(nPAR01)
	Local _nDiasLim	:= SuperGetMv( _cParDias, .F., 0)
	Local lRet		:= .T.
	Local _dDatLim	:= dDatabase+_nDiasLim

	If nPAR01 > ( _dDatLim)
		fwAlertError( DTOC(_dDatLim), "DATA LIMITE PARA PRORROGAÇÃO")
		lRet := .F.
	Endif

Return lRet

/*/{Protheus.doc} GetFil
	(long_description)
	@type  Static Function
	@author user
	@since 08/07/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function GetFil(cFili)
	Local cAux := ""
	Local cQuery := ""

	cQuery := "SELECT M0_CODFIL FROM SYS_COMPANY WHERE D_E_L_E_T_='' AND ROWNUM < 2 AND M0_CODFIL LIKE'"+Alltrim(cFili)+"%'"

	cQuery := ChangeQuery( cQuery )
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"TMPFIL")

	dbSelectArea("TMPFIL")
	dbgotop()

	If TMPFIL->(!eof() )
		cAux := TMPFIL->M0_CODFIL
	Endif

	TMPFIL->(DbCloseArea())

Return cAux


/*/{Protheus.doc} ExecFilAvanc
Monta query do filtro avançado
@type function
@author Renato B
@since 15/08/2025
/*/
User Function ExecFilAvanc( _lCtaPag)
	Local cQryRet := ""
	Local _nCtt
	Local cNumTexto
	Local aVarTmp
	Local cCpoVar

	For _nCtt := 1 to Len( _aParInf)
		If ValType( _aParInf[ _nCtt]) == "N" // CP não tem todos os filtros por hora
			If _nCtt	==	1
				If _aParInf[ _nCtt] == 1 .AND. !EMPTY(cProFilFil)
					cQryRet += " AND "+IIf( _lCtaPag, "E2","E1")+"_FILIAL IN ("+cProFilFil+") "		+CRLF
				Endif
			Else
				cNumTexto := ALLTRIM(STR( _nCtt-1))	// Obs : _nctt=2 mas c1Avancado, c1cpavanc
				aVarTmp := { &("c"+cNumTexto+"Avancado") , &("c"+cNumTexto+"CpAvanc")}
				IF _aParInf[ _nCtt] == 1 .AND. !EMPTY( aVarTmp[1]) .AND. !EMPTY( aVarTmp[2])
					cCpoVar := Alltrim( aVarTmp[2])
					If GetSX3Cache( cCpoVar, "X3_TIPO") == "D"
						cCpoVar := "TO_CHAR( TO_DATE( CASE WHEN "+cCpoVar+ ;
							" = ' ' THEN NULL ELSE "+cCpoVar+" END, 'YYYYMMDD'), 'DD/MM/YYYY')"
					Endif
					cQryRet += " AND " + cCpoVar + " IN ("+ aVarTmp[1]+") "					+CRLF
				EndIf
			EndIf
		Endif
	Next
Return cQryRet
