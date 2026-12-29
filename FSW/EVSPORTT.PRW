#INCLUDE "TOTVS.CH"
#include "topconn.ch"
#include "protheus.ch"
/*/{Protheus.doc} EVSPORTT
Altera dados do portador no titulo SE2, rotina em massa
@type function
@version 12.1.2210
@author Renato Bandeira
@update PATINI - 19/01/2026 - Adicionadas variaveis de filtro de natureza (cNatFilt1/2 e cNatCAOA1/2)
                               para compatibilidade com funcao U_EvsRetSql() do EVSCAMPO
@since 21/07/2025
/*/
User Function EVSPORTT()
	Local aAreaAtu	  := FWGetArea()
	Local cPerg		  := PadR('EVSPORTT',10)

	Private cCliFor1  := Space(TamSx3('E2_FORNECE')[1])
	Private cCliFor2  := cCliFor1
	Private cLoja1    := Space(TamSx3('E2_LOJA')[1])
	Private cLoja2    := cLoja1
	Private dDtDigt1  := Ctod("")
	Private dDtDigt2  := Ctod("")
	Private dDVenc1   := Ctod("")
	Private dDVenc2   := Ctod("")
	Private cNumDoc1  := Space(TamSx3("E2_NUM")[1])
	Private cNumDoc2  := cNumDoc1
	Private cCodFil1  := Space(TamSx3('E2_FILIAL')[1])
	Private cCodFil2  := cCodFil1
	Private cTpCaoa1  := Space(TamSx3('E2_XTPSAP')[1])
	Private cTpCaoa2  := cTpCaoa1
	// Patini - 19/01/2026 - Variaveis para filtro de natureza no filtro avancado
	Private cNatFilt1 := Space(TamSx3('E2_NATUREZ')[1])
	Private cNatFilt2 := Space(TamSx3('E2_NATUREZ')[1])
	Private cNatCAOA1 := Space(TamSx3('E2_XTNATUR')[1])
	Private cNatCAOA2 := Space(TamSx3('E2_XTNATUR')[1])
	Private nMarcaT   := 0
	Private cMarca   := ""
	Private aRecMark := ""
	Private nVlTotal := 0
	Private nTotTit  := 0
	Private VlrTotNF := 0

	// Filtro Avan?ado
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
	Private _lCtaPag		:= 	( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050"))

	If Pergunte(cPerg,.T.)
		aRotina:={}
		cCodFil1  := mv_par01
		cCodFil2  := mv_par02
		cCliFor1  := mv_par03
		cCliFor2  := cCliFor1
		cLoja1    := mv_par04
		cLoja2    := mv_par05
		cNumDoc1  := mv_par06
		cNumDoc2  := mv_par07
		dDtDigt1  := mv_par08
		dDtDigt2  := mv_par09
		dDVenc1   := mv_par10
		dDVenc2   := mv_par11
		cTpCaoa1  := mv_par12
		cTpCaoa2  := mv_par13
		nMarcaT   := mv_par14
		u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PROR3",.F.,"000001"), 3)
		xGLoadCom()
	Endif

	FWRestArea(aAreaAtu)

Return()
/*/{Protheus.doc} xGLoadCom
Resgata Comissao
@type function
@version 12.1.2210 
@author Victor Ramon - DV2
@since 09/04/2024
/*/
Static Function xGLoadCom()

	Local aSize	 := FWGetDialogSize( oMainWnd )
	Local cQuery := ""
	LOCAL nI     := 0
	Local lGrava := .F.
	Local aAreaAtu := GetArea()
	Local bAcao := {|lFim| ProcPorta(@lFim) }
	Local cTitulo := 'Altera Dados do Portador nos titulos AP'
	Local cMsg := 'Processando'
	Local lAborta := .T.
	Local aParam   := {}
	Local aRet     := {}
	Local _cAliasFil
	Local nCtt

	Local lPriTmp := .t.
	Local lPriPar := .t.

	Private cFILBANCO	:=	Space(TamSx3('FIL_BANCO')[1])
	Private cFILAGENCI	:=	Space(TamSx3('FIL_AGENCI')[1])
	Private cFILDVAGE	:=	Space(TamSx3('FIL_DVAGE')[1])
	Private cFILCONTA	:=	Space(TamSx3('FIL_CONTA')[1])
	Private cFILDVCTA	:=	Space(TamSx3('FIL_DVCTA')[1])

	Private cMarca   	:= ""
	Private aRecMark	:= ""

	Private aOrc	   	:= {}
	Private _cAliasPror  := ""
	Private nQtTotal:= 0

	Private oFWLayer
	Private oPanelUp
	Private oPanelDown
	Private oTempTable
	Private oVarQtdT

	Private bOk     :=  {|| lGrava := .t., oDlg:End()}
	Private bCancel :=  {|| lGrava := .f.,oDlg:End()}

	//Fontes
	Private    cFontUti   := "Tahoma"
	Private    oFontSubN  := TFont():New(cFontUti,,-18,,.T.)

	Private lMarcar := .F.

	While .t.

		DEFINE MSDIALOG oDlg TITLE 'Selecao de titulos para alteracao' FROM aSize[1],aSize[2] TO aSize[3],aSize[4] PIXEL Style DS_MODALFRAME

		// Monta Containers dos Componentes
		oFWLayer := FWLayer():New()
		oFWLayer:Init( oDlg, .F., .T. )
		oFWLayer:AddLine( 'UP', 85, .T. )
		oFWLayer:AddLine( 'DOWN', 15, .T. )

		oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
		oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )

		@ 08,010 SAY 'Quantidade Selecionada: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
		@ 08,140 MSGET oVarQtdT VAR nQtTotal Picture "999,999" SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

		aCpos:={}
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

		aFields:={}

		For nI := 1 To Len( aCpos )
			AADD( aFields, { GetSX3Cache(aCpos[nI,1],"X3_CAMPO"), GetSX3Cache(aCpos[nI,1],"X3_TIPO"), GetSX3Cache(aCpos[nI,1],"X3_TAMANHO"),GetSX3Cache(aCpos[nI,1],"X3_DECIMAL")} )
		Next nI
		AADD( aFields,  { "SE2_REC_WT", 'N', 09,0} )

		If lPriTmp
			lPriTmp := .f.

			_cAliasPror := GetNextAlias()

			oTempTable:= FWTemporaryTable():New(_cAliasPror)
			oTemptable:SetFields( aFields )
			oTempTable:AddIndex("01", {"SE2_REC_WT"} )
			oTempTable:Create()

			cMarca := GetMark()
			_cAliasFil := GetNextAlias()
			cQuery := "SELECT R_E_C_N_O_  AS REC"+CRLF
			cQuery += " FROM "+RetSqlName('SE2')+" SE2 "                     						+CRLF
			cQuery += " WHERE "							                     						+CRLF
			cQuery += U_EVSRETSQL("ALTBC")

			cQuery += U_ExecFilAvanc( _lCtaPag)	// FILTRO AVANCADO
			cQuery += " ORDER BY E2_NUM"                                     						+CRLF
			cQuery := ChangeQuery( cQuery )

			MsgAlert( "CONSULTA QUE SERA APLICADA  : "+CRLF+ cQuery, "ORIENTACAO AO USUARIO")

			dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery), _cAliasFil)
			dbSelectArea( _cAliasFil)
			(_cAliasFil)->( Dbgotop())
			If (_cAliasFil)->(!eof() )
				while (_cAliasFil)->(!eof() )
					Reclock(oTempTable:GetAlias(),.T.)
					If nMarcaT == 1
						(_cAliasPror)->E2_OK      := cMarca
						++nQtTotal
					Else
						(_cAliasPror)->E2_OK      := '  '
					Endif
					SE2->(DBGOTO( (_cAliasFil)->REC))
					For nCtt := 2 to Len( aCpos)	// Ignora E?_OK
						(_cAliasPror)->&( aCpos[ nCtt][1])	:= SE2->&(aCpos[ nCtt][1])
					Next
					(_cAliasPror)->SE2_REC_WT := (_cAliasFil)->REC
					(_cAliasPror)->(msUnlock())
					(_cAliasFil)->( DbSkip() )
				Enddo
			EndIf
			(_cAliasFil)->(DbCloseArea())
		Endif
		DbSelectArea(_cAliasPror)
		(_cAliasPror)->( Dbgotop())

		oMark := FWMarkBrowse():New()
		oMark:SetAlias(_cAliasPror)
		oMark:SetOwner(oPanelUp)
		oMark:SetDescription('Selecao de titulos para alteracao')
		oMark:SetFieldMark( 'E2_OK' )
		oMark:setMark(cMarca, _cAliasPror, "E2_OK")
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
			If lPriPar
				lPriPar := .f.
				
				// Verifica se eh loja especifica ou intervalo
				If cLoja1 == cLoja2
					// Loja especifica - usa ParamBox tradicional com F3
					SA2->(dbSetOrder(1))//A2_FILIAL+A2_COD+A2_LOJA
					SA2->(dbSeek(xFilial("SA2") + cCliFor1 ))
					aAdd(aPARAM,{1, "Banco : "		, cFILBANCO  , ""   , ""  ,  "FIL" , ".T.", 80, .F.})
					aAdd(aPARAM,{1, "Agencia : "	, cFILAGENCI , ""   , ""  ,  ""    , ".F.", 80, .F.})
					aAdd(aPARAM,{1, "Dv.Agencia : "	, cFILDVAGE  , ""   , ""  ,  ""    , ".F.", 80, .F.})
					aAdd(aPARAM,{1, "Conta : "		, cFILCONTA  , ""   , ""  ,  ""    , ".F.", 80, .F.})
					aAdd(aPARAM,{1, "Dv.Conta : "	, cFILDVCTA  , ""   , ""  ,  ""    , ".F.", 80, .F.})
					If !ParamBox(aPARAM,"Novos Dados Bancarios",@aRET,,,,,,,,.T.,.T.)
						Alert("Cancelado pelo Usuario")
						Exit
					Else
						cFILBANCO	:=	aRET[1]
						cFILAGENCI	:=	aRET[2]
						cFILDVAGE	:=	aRET[3]
						cFILCONTA	:=	aRET[4]
						cFILDVCTA	:=	aRET[5]
					EndIf
				Else
					// Intervalo de lojas - usa tela ListBox com contas filtradas
					If !fSelContaBnc(cCliFor1, cLoja1, cLoja2, @cFILBANCO, @cFILAGENCI, @cFILDVAGE, @cFILCONTA, @cFILDVCTA)
						Alert("Cancelado pelo Usuario")
						Exit
					EndIf
				EndIf
				
				//-----------------------------------------------------------------------------------
				// PATINI - 09/01/2026 - chamado 000512
				// Solicitante: Carmine
				// Validacao de seguranca: desmarca titulos com dados bancarios divergentes
				// Mantem marcados apenas os titulos com dados corretos
				//-----------------------------------------------------------------------------------
				fVldDadBnc(cFILBANCO, cFILAGENCI, cFILDVAGE, cFILCONTA, cFILDVCTA)
				//-----------------------------------------------------------------------------------
				// PATFIM - 09/01/2026 - chamado 000512
				//-----------------------------------------------------------------------------------
			Endif
			Processa( bAcao, cTitulo, cMsg, lAborta )
		Else
			Exit
		EndIF
		If 	nQtTotal == 0
			Exit
		Endif
	Enddo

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
	aadd(aStruct, {"E2_OK",   "C", 2, 0})

	For nX := 2 To Len(aFields)
		If ! aStruct[nX][1] == "SE2_REC_WT"
			AAdd(aColumns,FWBrwColumn():New())
			aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
			aColumns[Len(aColumns)]:SetTitle(FWX3Titulo(aStruct[nX][1]))
			aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
			aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
			aColumns[Len(aColumns)]:SetPicture( Alltrim( X3PICTURE( aStruct[nX][1])))
		Endif
	Next nX
Return aColumns


/*/{Protheus.doc} ProcPorta
Processa Baixa
@type function
@version 12.1.2210 
@author consultor.01
@since 09/04/2024
/*/
Static Function ProcPorta( lFim)
	Local nTotReg	:=	0
	Local nFalhou	:=	0

	ProcRegua( nQtTotal)
	DBSELECTAREA('SE2')
	DbSelectArea(_cAliasPror)
	(_cAliasPror)->( DbGoTop() )
	while (_cAliasPror)->(!eof() )
		If lFim
			Exit
		EndIf
		lDeleta := .T. // nao deleta quem nao fez lock
		If !empty((_cAliasPror)->E2_OK )
			IncProc()
			nTotReg++
			SE2->(DBGOTO( (_cAliasPror)->SE2_REC_WT))
			If SE2->(SimpleLock())
				RecLock("SE2",.F.)
				SE2->E2_FORBCO	:= cFILBANCO
				SE2->E2_FORAGE	:= cFILAGENCI
				SE2->E2_FAGEDV	:= cFILDVAGE
				SE2->E2_FORCTA	:= cFILCONTA
				SE2->E2_FCTADV	:= cFILDVCTA
				SE2->(MsUnLock())
			Else
				nFalhou++
				lDeleta := .F. // nao deleta quem nao fez lock
			EndIf
		Endif
		If lDeleta
			RecLock( _cAliasPror,.F.)
			(_cAliasPror)->( DbDelete() )
		Endif
		(_cAliasPror)->( DbSkip() )
	Enddo

	MsgInfo("Status => Quantidade Alterada : "+Alltrim( Str( nTotReg-nFalhou))+"/"+Alltrim( Str( nTotReg)))
	nQtTotal := nFalhou	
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

	If ( !oMark:IsMark() )	// Verifica se o item est? sendo marcado ou desmarcado
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK := oMark:Mark()
		(oMark:Alias())->(MsUnLock())
		++nQtTotal
	Else
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK  := ""
		(oMark:Alias())->(MsUnLock())
		--nQtTotal
	EndIf

	If oMark <> nil
		oMark:Refresh()
	Endif
	RestArea(aArea)

Return .T.

//---------------------------------------------------------------------
/*/{Protheus.doc} FMarkAll
Inverte a indica??o de sele??o de todos registros do Browse.
@Param		oMark	->	Objeto contendo campo de sele??o
@Return	Nil
/*/
//---------------------------------------------------------------------
Static Function FMarkAll( oTmpMark, cMark, cAlias )
	Local nRecno	:= ( cAlias)->( Recno())

	( cAlias)->( DBGoTop())
	While ( cAlias)->( !Eof())
		If RecLock( cAlias,.F.)
			If ! alltrim(( cAlias )->E2_OK) == cMark
				( cAlias)->E2_OK := cMark
				++nQtTotal
			Else
				( cAlias)->E2_OK := "  "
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

Return

//-----------------------------------------------------------------------------------
// PATINI - 09/01/2026 - chamado 000512
// Solicitante: Carmine
// Nova fun??o de valida??o de seguran?a dos dados banc?rios
// 
// REGRA DE VALIDA??O:
// ? Mant?m marcados apenas t?tulos cujos fornecedores possuem os dados banc?rios na FIL
// ? Desmarca t?tulos cujos fornecedores N?O possuem os dados banc?rios na FIL
// ? Permite o processamento continuar com os t?tulos v?lidos
// ? Exibe log ao final informando quais foram processados e quais foram ignorados
//
// Tabela consultada: FIL (Filiais Banc?rias) - FIL_FORNEC+FIL_LOJA+FIL_BANCO+FIL_AGENCI+FIL_CONTA
// Objetivo: Evitar pagamentos a contas bancarias incorretas por erro operacional
//-----------------------------------------------------------------------------------
/*/{Protheus.doc} fVldDadBnc
Valida se os dados bancarios informados pertencem aos fornecedores dos titulos selecionados.
Consulta a tabela FIL (Filiais Bancarias) para verificar se o fornecedor possui os dados bancarios.
Desmarca titulos com dados divergentes e mantem apenas os validos para processamento.
@type function
@version 12.1.2210
@author Renato Bandeira
@since 09/01/2026
@param cBanco, caracter, Codigo do banco
@param cAgencia, caracter, Codigo da agencia
@param cDvAge, caracter, Digito verificador da agencia
@param cConta, caracter, Numero da conta
@param cDvCta, caracter, Digito verificador da conta
@return Nil
/*/
Static Function fVldDadBnc(cBanco, cAgencia, cDvAge, cConta, cDvCta)
	Local aFornValidos := {}
	Local nDesmarcados := 0
	Local cAliasSA2 := GetNextAlias()
	Local cQuery := ""
	Local cLog := ""
	Local nQtdOriginal := nQtTotal
	Local nPos := 0
	Local nI := 0
	
	// Primeiro, identifica quais fornecedores possuem os dados banc?rios
	DbSelectArea(_cAliasPror)
	(_cAliasPror)->(DbGoTop())
	While (_cAliasPror)->(!Eof())
		If !Empty((_cAliasPror)->E2_OK)
			// Verifica se este fornecedor j? foi validado
			If aScan(aFornValidos, {|x| x[1] == (_cAliasPror)->E2_FORNECE .And. x[2] == (_cAliasPror)->E2_LOJA}) == 0
				// Consulta se o fornecedor possui os dados banc?rios na tabela FIL (Filiais Banc?rias)
				cQuery := "SELECT COUNT(*) AS QTDE " + CRLF
				cQuery += "FROM " + RetSqlName("FIL") + " FIL " + CRLF
				cQuery += "WHERE FIL.D_E_L_E_T_ = ' ' " + CRLF
				cQuery += "  AND FIL.FIL_FILIAL = '" + xFilial("FIL") + "' " + CRLF
				cQuery += "  AND FIL.FIL_FORNEC = '" + (_cAliasPror)->E2_FORNECE + "' " + CRLF
				cQuery += "  AND FIL.FIL_LOJA = '" + (_cAliasPror)->E2_LOJA + "' " + CRLF
				cQuery += "  AND FIL.FIL_BANCO = '" + AllTrim(cBanco) + "' " + CRLF
				cQuery += "  AND FIL.FIL_AGENCI = '" + AllTrim(cAgencia) + "' " + CRLF
				cQuery += "  AND FIL.FIL_CONTA = '" + AllTrim(cConta) + "' " + CRLF
				
				cQuery := ChangeQuery(cQuery)
				dbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasSA2, .F., .T.)
				
				// Adiciona na lista de v?lidos ou inv?lidos
				aAdd(aFornValidos, {(_cAliasPror)->E2_FORNECE, (_cAliasPror)->E2_LOJA, (_cAliasPror)->E2_NOMFOR, (cAliasSA2)->QTDE > 0})
				
				(cAliasSA2)->(DbCloseArea())
			EndIf
		EndIf
		(_cAliasPror)->(DbSkip())
	EndDo
	
	// Agora desmarca os t?tulos cujos fornecedores n?o possuem os dados banc?rios
	(_cAliasPror)->(DbGoTop())
	While (_cAliasPror)->(!Eof())
		If !Empty((_cAliasPror)->E2_OK)
			// Busca o fornecedor na lista de validados
			nPos := aScan(aFornValidos, {|x| x[1] == (_cAliasPror)->E2_FORNECE .And. x[2] == (_cAliasPror)->E2_LOJA})
			
			If nPos > 0 .And. !aFornValidos[nPos][4] // Fornecedor inv?lido
				RecLock(_cAliasPror, .F.)
				(_cAliasPror)->E2_OK := ""
				(_cAliasPror)->(MsUnlock())
				nDesmarcados++
				nQtTotal--
			EndIf
		EndIf
		(_cAliasPror)->(DbSkip())
	EndDo
	

	// Monta log de validaÃƒÂ§ÃƒÂ£o
	If nDesmarcados > 0
		cLog := "VALIDACAO DE DADOS BANCARIOS (Tabela FIL)" + CRLF + CRLF
		cLog += "Dados Informados:" + CRLF
		cLog += "• Banco: " + AllTrim(cBanco) + CRLF
		cLog += "• Agencia: " + AllTrim(cAgencia) + " DV: " + AllTrim(cDvAge) + CRLF
		cLog += "• Conta: " + AllTrim(cConta) + " DV: " + AllTrim(cDvCta) + CRLF + CRLF
		cLog += "RESULTADO:" + CRLF
		cLog += "• Titulos originalmente selecionados: " + cValToChar(nQtdOriginal) + CRLF
		cLog += "• Titulos desmarcados (dados divergentes): " + cValToChar(nDesmarcados) + CRLF
		cLog += "• Titulos que serao processados: " + cValToChar(nQtTotal) + CRLF + CRLF
		cLog += "Fornecedores SEM cadastro na FIL com estes dados:" + CRLF
		
		For nI := 1 To Len(aFornValidos)
			If !aFornValidos[nI][4]
				cLog += "• " + AllTrim(aFornValidos[nI][1]) + "/" + AllTrim(aFornValidos[nI][2]) + " - " + AllTrim(aFornValidos[nI][3]) + CRLF
			EndIf
		Next nI
		
		MsgAlert(cLog, "Validacao de Dados Bancarios")
	EndIf
	
	// Atualiza o contador na tela
	If oVarQtdT <> Nil
		oVarQtdT:Refresh(.T.)
	EndIf
	
Return Nil
//-----------------------------------------------------------------------------------
// PATINI - 09/01/2026 - chamado 000512 - FIM
//-----------------------------------------------------------------------------------

/*/{Protheus.doc} fSelContaBnc
Exibe tela ListBox com contas bancarias filtradas da tabela FIL por fornecedor/loja
@type Static Function
@author PATINI
@since 15/01/2026
@param cFornec, Character, 
@param cLojaDe, Character, Loja inicial
@param cLojaAte, Character, Loja final
@param cBanco, Character, Banco selecionado (passado por referencia)
@param cAgencia, Character, Agencia selecionada (passado por referencia)
@param cDvAge, Character, DV da agencia (passado por referencia)
@param cConta, Character, Conta selecionada (passado por referencia)
@param cDvCta, Character, DV da conta (passado por referencia)
@return Logical, .T. se confirmou, .F. se cancelou
/*/
Static Function fSelContaBnc(cFornec, cLojaDe, cLojaAte, cBanco, cAgencia, cDvAge, cConta, cDvCta)
	Local lRet := .F.
	Local aContasBnc := {}
	Local cAliasFIL := GetNextAlias()
	Local cQuery := ""
	Local nOpcao := 0
	Local oTempCta
	Local aStruCta := {}
	Local cAliasCta := GetNextAlias()
	Local oMarkCta
	Local cMarcaCta := GetMark()
	Local oDlgMark
	Local oPanelMark
	Local bOkMark := {|| lRet := .T., oDlgMark:End()}
	Local bCancelMark := {|| lRet := .F., oDlgMark:End()}
	
	// Monta query para buscar contas bancaria
	cQuery := "SELECT FIL_BANCO, FIL_AGENCI, FIL_DVAGE, FIL_CONTA, FIL_DVCTA, " + CRLF
	cQuery += "       FIL_FORNEC, FIL_LOJA " + CRLF
	cQuery += "FROM " + RetSqlName("FIL") + " FIL " + CRLF
	cQuery += "WHERE FIL.D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "  AND FIL.FIL_FILIAL = '" + xFilial("FIL") + "' " + CRLF
	cQuery += "  AND FIL.FIL_FORNEC = '" + cFornec + "' " + CRLF
	
	// Aplica filtro de loja
	If cLojaDe == cLojaAte
		cQuery += "  AND FIL.FIL_LOJA = '" + cLojaDe + "' " + CRLF
	Else
		cQuery += "  AND FIL.FIL_LOJA BETWEEN '" + cLojaDe + "' AND '" + cLojaAte + "' " + CRLF
	EndIf
	
	cQuery += "ORDER BY FIL_BANCO, FIL_AGENCI, FIL_CONTA " + CRLF
	
	cQuery := ChangeQuery(cQuery)
	dbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAliasFIL, .F., .T.)
	
	// Monta array com as contas encontradas
	While (cAliasFIL)->(!Eof())
		aAdd(aContasBnc, {;
			AllTrim((cAliasFIL)->FIL_BANCO),;
			AllTrim((cAliasFIL)->FIL_AGENCI),;
			AllTrim((cAliasFIL)->FIL_DVAGE),;
			AllTrim((cAliasFIL)->FIL_CONTA),;
			AllTrim((cAliasFIL)->FIL_DVCTA),;
			AllTrim((cAliasFIL)->FIL_FORNEC),;
			AllTrim((cAliasFIL)->FIL_LOJA);
		})
		(cAliasFIL)->(DbSkip())
	EndDo
	
	(cAliasFIL)->(DbCloseArea())
	
	// Verifica se encontrou contas
	If Len(aContasBnc) == 0
		MsgAlert("Nenhuma conta bancaria cadastrada na tabela FIL para este fornecedor/loja!" + CRLF + CRLF +;
				 "Fornecedor: " + cFornec + CRLF +;
				 "Loja: " + cLojaDe + IIf(cLojaDe != cLojaAte, " ate " + cLojaAte, ""), "Atencao")
		Return .F.
	EndIf
	
	// Se encontrou apenas uma conta, usa ela automaticamente
	If Len(aContasBnc) == 1
		cBanco   := aContasBnc[1][1]
		cAgencia := aContasBnc[1][2]
		cDvAge   := aContasBnc[1][3]
		cConta   := aContasBnc[1][4]
		cDvCta   := aContasBnc[1][5]
		Return .T.
	EndIf
	
	// Cria tabela temporaria para selecao de contas
	aAdd(aStruCta, {"OK"       , "C", 2, 0})
	aAdd(aStruCta, {"LOJA"     , "C", TamSx3("FIL_LOJA")[1], 0})
	aAdd(aStruCta, {"BANCO"    , "C", TamSx3("FIL_BANCO")[1], 0})
	aAdd(aStruCta, {"AGENCIA"  , "C", TamSx3("FIL_AGENCI")[1], 0})
	aAdd(aStruCta, {"DVAG"     , "C", TamSx3("FIL_DVAGE")[1], 0})
	aAdd(aStruCta, {"CONTA"    , "C", TamSx3("FIL_CONTA")[1], 0})
	aAdd(aStruCta, {"DVCTA"    , "C", TamSx3("FIL_DVCTA")[1], 0})
	
	oTempCta := FWTemporaryTable():New(cAliasCta)
	oTempCta:SetFields(aStruCta)
	oTempCta:AddIndex("01", {"LOJA","BANCO","AGENCIA","CONTA"})
	oTempCta:Create()
	
	For nOpcao := 1 To Len(aContasBnc)
		RecLock(cAliasCta, .T.)
		(cAliasCta)->OK      := ""
		(cAliasCta)->LOJA    := aContasBnc[nOpcao][7]
		(cAliasCta)->BANCO   := aContasBnc[nOpcao][1]
		(cAliasCta)->AGENCIA := aContasBnc[nOpcao][2]
		(cAliasCta)->DVAG    := aContasBnc[nOpcao][3]
		(cAliasCta)->CONTA   := aContasBnc[nOpcao][4]
		(cAliasCta)->DVCTA   := aContasBnc[nOpcao][5]
		(cAliasCta)->(MsUnlock())
	Next nOpcao
	
	(cAliasCta)->(DbGoTop())
	
	DEFINE MSDIALOG oDlgMark TITLE "Selecione a conta desejada (apenas 1)" FROM 0,0 TO 500,800 PIXEL
	
	oPanelMark := TPanel():New(0,0,"",oDlgMark,,,,,,400,250)
	oPanelMark:Align := CONTROL_ALIGN_ALLCLIENT
	
	oMarkCta := FWMarkBrowse():New()
	oMarkCta:SetOwner(oPanelMark)
	oMarkCta:SetAlias(cAliasCta)
	oMarkCta:SetDescription("Contas a Pagar - ALTERA CONTA BANCARIA FORNECEDOR")
	oMarkCta:SetFieldMark("OK")
	oMarkCta:SetMark(cMarcaCta, cAliasCta, "OK")
	oMarkCta:SetCustomMarkRec({|| fMarcaUnicaCta(cAliasCta, cMarcaCta, oMarkCta)})
	oMarkCta:bAllMark := {|| MsgAlert("Permitido marcar apenas 1 conta!", "Atencao")}
	oMarkCta:SetTemporary(.T.)
	oMarkCta:DisableReport()
	oMarkCta:SetMenuDef("")
	oMarkCta:SetColumns(fBuildColCta())
	oMarkCta:Activate()
	
	ACTIVATE MSDIALOG oDlgMark CENTERED ON INIT EnchoiceBar(oDlgMark, bOkMark, bCancelMark)
	
	// Verifica se marcou alguma conta
	If lRet
		(cAliasCta)->(DbGoTop())
		While (cAliasCta)->(!Eof())
			If !Empty((cAliasCta)->OK)
				cBanco   := (cAliasCta)->BANCO
				cAgencia := (cAliasCta)->AGENCIA
				cDvAge   := (cAliasCta)->DVAG
				cConta   := (cAliasCta)->CONTA
				cDvCta   := (cAliasCta)->DVCTA
				Exit
			EndIf
			(cAliasCta)->(DbSkip())
		EndDo
		
		// Se nao marcou nenhuma, retorna falso
		If Empty(cBanco)
			lRet := .F.
			MsgAlert("Nenhuma conta foi selecionada!", "Atencao")
		EndIf
	EndIf
	
	// Limpa tabela temporaria
	oMarkCta:DeActivate()
	oTempCta:Delete()
	FreeObj(oTempCta)
	FreeObj(oMarkCta)
	
Return lRet

/*/{Protheus.doc} fBuildColCta
Monta colunas do MarkBrowse de contas bancarias
@type Static Function
@author PATINI
@since 15/01/2026
@return Array, Array com as colunas
/*/
Static Function fBuildColCta()
	Local aColumns := {}
	Local oColumn
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| LOJA})
	oColumn:SetTitle("Loja")
	oColumn:SetSize(TamSx3("FIL_LOJA")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| BANCO})
	oColumn:SetTitle("Banco")
	oColumn:SetSize(TamSx3("FIL_BANCO")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| AGENCIA})
	oColumn:SetTitle("Agencia")
	oColumn:SetSize(TamSx3("FIL_AGENCI")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| DVAG})
	oColumn:SetTitle("DV Ag")
	oColumn:SetSize(TamSx3("FIL_DVAGE")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| CONTA})
	oColumn:SetTitle("Conta")
	oColumn:SetSize(TamSx3("FIL_CONTA")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
	oColumn := FWBrwColumn():New()
	oColumn:SetData({|| DVCTA})
	oColumn:SetTitle("DV Cta")
	oColumn:SetSize(TamSx3("FIL_DVCTA")[1])
	oColumn:SetAlign(CONTROL_ALIGN_LEFT)
	aAdd(aColumns, oColumn)
	
Return aColumns

/*/{Protheus.doc} fMarcaUnicaCta
Marca apenas 1 conta por vez (desmarca as outras)
@type Static Function
@author PATINI
@since 15/01/2026
/*/
Static Function fMarcaUnicaCta(cAlias, cMarca, oMark)
	Local nRecAtu := (cAlias)->(Recno())
	
	// Primeiro desmarca todas as contas
	(cAlias)->(DbGoTop())
	While (cAlias)->(!Eof())
		If (cAlias)->(Recno()) != nRecAtu
			RecLock(cAlias, .F.)
			(cAlias)->OK := ""
			(cAlias)->(MsUnlock())
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	
	// Volta para o registro atual e marca/desmarca
	(cAlias)->(DbGoTo(nRecAtu))
	RecLock(cAlias, .F.)
	If Empty((cAlias)->OK)
		(cAlias)->OK := cMarca
	Else
		(cAlias)->OK := ""
	EndIf
	(cAlias)->(MsUnlock())
	
	oMark:Refresh(.T.)
	
Return Nil
