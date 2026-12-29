#include "TOTVS.CH"
#include "fileio.ch"

/*/{Protheus.doc} EVSCAMPO
Calcula Comissao
@type function
@version 12.1.2210
@author Victor Ramon
@update Rafael Riego, melhorias efetuada em performance
@update PATINI - 07/01/2026 - Corrigido filtros BETWEEN que aplicavam condicoes vazias impedindo retorno de registros
@update PATINI - 19/01/2026 - Adicionado campo E2_NATUREZ (Natureza Titulo) na tela de alteracao de natureza
                               Implementada validacao de naturezas com retencao de impostos
                               Criada funcao fNatTemRetencao() para validar naturezas com retencao
                               Titulos com natureza de retencao nao tem o campo E2_NATUREZ alterado
                               Titulos nao alterados permanecem marcados para reprocessamento
                               Adicionadas mensagens informativas com estatisticas detalhadas
                               Adicionado filtro de natureza no filtro avancado
                               Criadas variaveis cNatFilt1/cNatFilt2 para E2_NATUREZ (Natureza Titulo)
                               Criadas variaveis cNatCAOA1/cNatCAOA2 para E2_XTNATUR (Natureza CAOA)
                               Filtro aplicado em todas funcionalidades (Bloqueio, Desbloqueio, Alt.Campos, Alt.Dados Banc)
@update Joni - 09/12/2026 - Chamado 001053 (GAP 212 v2, MIT031): com o parametro FS_CHVCOMP ligado, Outros Campos do
                               Contas a Receber troca o Convenio pela Chave de Compensacao (E1_XCHVCMP) e a opcao
                               Limpar Chave de Compensacao. A chave e gravada so no campo, com revalidacao e auditoria
                               (U_ID64CHA), sob o bloqueio da compensacao automatica. Parametro desligado: tela como antes
@update Joni - 09/12/2026 - Chamado 001053 v2: com o parametro ligado, Outros Campos tambem lista os titulos com saldo
                               que ja tiveram baixa/compensacao parcial, so para a Chave de Compensacao (demais campos
                               nao sao alterados nesses titulos). Parametro desligado: selecao como antes
@since 18/09/2024
/*/
User Function EVSCAMPO(nMuda, lAcessFis)

	Local cUsrPer	:= GetMv("CA_ALTCMAS")
	Local aAreaAtu := GetArea()
	Local cPerg 		:= PadR('EVSPRORR',10)
	Local cPerg4 		:= PadR('EVSPRORP',10)
	Local cPerg5 		:= PadR('EVSPROR5',10)
	Local cPerg6 		:= PadR('EVSPRONT',10) // Especifico Natureza
//	Local _aRot
	Local aRetSel
	Local lContinua := .T.
	Local cMsgTmp	:= ""

//	If Type("aRotina") <> "U"
//		_aRot	:= aRotina
//	Endif

	Private cCodFil1  := Space(TamSx3('F1_FILIAL')[1])
	Private cCodFil2  := Space(TamSx3('F1_FILIAL')[1])
	Private cCliFor1  := Space(TamSx3('F1_FORNECE')[1])
	Private cCliFor2  := Space(TamSx3('F1_FORNECE')[1])
	Private cLoja1    := Space(TamSx3('F1_LOJA')[1])
	Private cLoja2    := Space(TamSx3('F1_LOJA')[1])
	Private dDtDigt1  := Ctod("")
	Private dDtDigt2  := Ctod("")
	Private dDVenc1   := Ctod("")
	Private dDVenc2   := Ctod("")
	Private cNumDoc1  := Space(TamSx3("F1_DOC")[1])
	Private cNumDoc2  := Space(TamSx3("F1_DOC")[1])
	Private cSerie    := Space(TamSx3('F1_SERIE')[1])
	Private cPrefix   := Space(TamSx3('E2_PREFIXO')[1])
	Private cBanco    := Space(TamSx3('E2_PORTADO')[1])
	Private cNatur 	  := Space(TamSx3('E2_XTNATUR')[1])
	Private cTpCaoa1  := Space(TamSx3('E2_XTPSAP')[1])
	Private cTpCaoa2  := Space(TamSx3('E2_XTPSAP')[1])
	// Patini - 19/01/2026 - Variaveis para filtro de natureza no filtro avancado
	Private cNatFilt1 := Space(TamSx3('E2_NATUREZ')[1])  // Natureza Titulo
	Private cNatFilt2 := Space(TamSx3('E2_NATUREZ')[1])  // Natureza Titulo
	Private cNatCAOA1 := Space(TamSx3('E2_XTNATUR')[1])  // Natureza CAOA
	Private cNatCAOA2 := Space(TamSx3('E2_XTNATUR')[1])  // Natureza CAOA
	Private lMarca    := .F.

	Private cMarca   := GetMark()
	Private aRecMark := ""
	Private nVlTotal := 0
	Private nTotTit  := 0
	Private VlrTotNF := 0
	Private cAlter := 0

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
	Private _lCtaPag	:= 	( FwIsInCallStack("FINA750") .OR.FwIsInCallStack("FINA050") .OR. FwIsInCallStack("U_DesbloqFis"))

	Private cOrigemE2	:= Space(TamSx3('E2_ORIGEM')[1])
	Private cBloque 	:= Space(TamSx3('E2_XBLOCKP')[1])
	Private cE2BlockP	:= cBloque

	//Private _cCpo_Ok	:= "E2_OK"
	Private cDirCsvLog	:= ""
	Private lAprFis
	Private lAprFin

	Default nMuda := 0
	Default lAcessFis := .F.

	While .T.
		If _lCtaPag
			u_EVSShowUsr(@lAprFis, @lAprFin, @cMsgTmp)
			If lAprFis .AND. nMuda	==	3	//Desbloqueio
				lContinua := .T.
				Exit
			Endif
		Endif
		If	!(__cUserID $ cUsrPer)
			MsgStop("Usuario nao permitido", "Sem permissao")
			lContinua := .F.
			Exit
		Endif
		Exit
	Enddo
	If ! lContinua
		Return .F.
	Endif

	While .T.
		If _lCtaPag
			cAlter	:= nMuda
			If cAlter == 1
				MsgAlert("ALTERANDO ESTE CAMPO, AS RASTREABILIDADES GERENCIAIS ENTRE NATUREZA PADRAO E NATUREZA CAOA, SERAO PERDIDAS!","ATENCAO") // antigo 29/10/2025 chamado 000303 // MsgAlert("ALTERANDO ESTE CAMPO (NATUREZA CAOA), AS RASTREABILIDADES GERENCIAIS ENTRE NATUREZA PADRAO E NATUREZA CAOA, SERAO PERDIDAS! ADENDO, LEMBRANDO QUE NATUREZAS CAOA xFORNECEDORES, S?O POR FORNECEDOR!","ATENCAO")
				_lResPerg := Pergunte(cPerg6,.T.)
				//aRotina:={}
				cCodFil1	:= ""
				cCodFil2	:= ""
				cCliFor1  	:= mv_par01
				cCliFor2  	:= mv_par02
				cLoja1    	:= mv_par03
				cLoja2    	:= mv_par04
				cNumDoc1  	:= mv_par05
				cNumDoc2  	:= mv_par06
				dDtDigt1  	:= mv_par07
				dDtDigt2  	:= mv_par08
				dDVenc1   	:= mv_par09
				dDVenc2   	:= mv_par10
				lMarca		:= IIf(mv_par11==1,.T.,.F.)
				cTpCaoa1  	:= mv_par12
				cTpCaoa2   	:= mv_par13
			Else
				MsgAlert( cMsgTmp+CRLF, "ORIENTAÇÃO AO USUÁRIO")

				cMsgTmp := ""
				If lAprFin .and. lAprFis
					cMsgTmp := "Usuário não pode estar em ambos grupos : Fiscal e Financeiro !"
				ElseIf (! lAprFin .and. ! lAprFis) .or. ( lAprFis .AND. cAlter	==	2)
					cMsgTmp := "Usuário não autorizado !"
				Endif
				If ! Empty( cMsgTmp)
					MsgAlert( cMsgTmp)
					Exit
				Endif
				_lResPerg := Pergunte(cPerg,.T.)
				//aRotina:={}
				cCodFil1	:= mv_par01
				cCodFil2	:= mv_par02
				cCliFor1  	:= mv_par03
				cCliFor2  	:= mv_par04
				cLoja1    	:= mv_par05
				cLoja2    	:= mv_par06
				cNumDoc1  	:= mv_par07
				cNumDoc2  	:= mv_par08
				dDtDigt1  	:= mv_par09
				dDtDigt2  	:= mv_par10
				dDVenc1   	:= mv_par11
				dDVenc2   	:= mv_par12
				lMarca		:= IIf(mv_par13==1,.T.,.F.)
				cTpCaoa1  	:= mv_par14
				cTpCaoa2   	:= mv_par15
			Endif

			If _lResPerg
				// Patini - 19/01/2026 - Habilitado filtro avancado para alteracao de natureza
				u_ZAPEXECREL( XFILIAL("ZAP"), SuperGetMV("CAOA_PROR3",.F.,"000001"), 2)
				If cAlter	==	2 .OR. cAlter	==	3 	//Bloqueio OU Desbloqueio
					aRetSel		:= SelOrigem( (lAcessFis .or. lAprFis))
					If Len( aRetSel) == 0
						Exit
					Endif
					cOrigemE2	:= aRetSel[1]
					cE2BlockP	:= aRetSel[2]
					cBloque		:= aRetSel[3]
				Endif
				RptStatus({|| xPLoadexec(nMuda)}, "Aguarde...", "Selecionando titulos")
			EndIf
		Else
			// Alteração de Carteira não pede parametros
			If nMuda <> 5 .and. Pergunte(cPerg5, .T.)
				cAlter	:= mv_par01
			Else
				cAlter := 5
			EndIF
			If cAlter > 0
				If Pergunte(cPerg4,.T.)
					//aRotina:={}

					cCodFil1	:= mv_par01
					cCodFil2	:= mv_par02
					cCliFor1  	:= mv_par03
					cCliFor2  	:= mv_par04
					cLoja1    	:= mv_par05
					cLoja2    	:= mv_par06
					cNumDoc1  	:= mv_par07
					cNumDoc2  	:= mv_par08
					dDtDigt1  	:= mv_par09
					dDtDigt2  	:= mv_par10
					dDVenc1   	:= mv_par11
					dDVenc2   	:= mv_par12
					cTpCaoa1  	:= mv_par13
					cTpCaoa2   	:= mv_par14
					lMarca		:= IIf(mv_par15==1,.T.,.F.)
					u_ZCREXECREL( XFILIAL("ZCR"), SuperGetMV("CAOA_PRE1C",.F.,"000022"), 2)

					xRLoadexec()
				EndIf
			Endif
		Endif
		Exit
	Enddo
//	If Type("aRotina") <> "U"
//		aRotina := _aRot
//	Endif
	RestArea(aAreaAtu)

Return()


/*/{Protheus.doc} xPLoadexec
Resgata Comissao
@type function
@version 12.1.2210 
@author Odair Junior
@update Rafael Riego, melhorias na rotina
@since 09/04/2024
/*/
Static Function xPLoadexec(nMuda)

	Local aSize	 := FWGetDialogSize( oMainWnd )
	Local cQuery := ""
	LOCAL nI     := 0
	Local lGrava := .F.
	Local aAreaAtu := GetArea()
	Local cTitulo := ""
	Local cFields	:= ""
	Local cInsert	:= ""
	Local cMark		:= ""
	Local nSQLError	:= 0
	Local cColumns	:= ""

	Private aRecMark := ""

	Private aOrc	   	:= {}
	Private cAliasTemp  := ""

	Private oFWLayer
	Private oPanelUp
	Private oPanelDown
	Private oTempTable
	Private oDlgEvs

	Private bOk     :=  {|| lGrava := .t.,oDlgEvs:End()}
	Private bCancel :=  {|| lGrava := .f.,oDlgEvs:End()}

	//Fontes
	Private    cFontUti   := "Tahoma"
	Private    oFontSubN  := TFont():New(cFontUti,,-18,,.T.)

	Private lMarcar := .F.
	Private nQtTotal:= 0
	Private nVlTotal:= 0
	Private oVarQtdT
	Private oVlTotal

	DEFINE MSDIALOG oDlgEvs TITLE 'Selecao de titulos ' FROM aSize[1],aSize[2] TO aSize[3],aSize[4] PIXEL Style DS_MODALFRAME

	oFWLayer := FWLayer():New()
	oFWLayer:Init( oDlgEvs, .F., .T. )
	oFWLayer:AddLine( 'UP', 85, .T. )
	oFWLayer:AddLine( 'DOWN', 15, .T. )

	oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
	oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )
	@ 08,010 SAY 'Quantidade Selecionada: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	@ 08,140 MSGET oVarQtdT VAR nQtTotal Picture "999,999" SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL
	@ 08,240 SAY 'Vlr Total Selecionado: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	@ 08,350 MSGET oVlTotal VAR nVlTotal Picture "@E 9,999,999.99" SIZE 55,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

	aCpos:={}
	AAdd(aCpos,{"E2_OK"} )
	AAdd(aCpos,{"E2_FILIAL"} )
	AAdd(aCpos,{"E2_PREFIXO"} )
	AAdd(aCpos,{"E2_NUM"} )
	AAdd(aCpos,{"E2_PARCELA"} )
	AAdd(aCpos,{"E2_TIPO"} )
	AAdd(aCpos,{"E2_XTPSAP"} )
	AAdd(aCpos,{"E2_NATUREZ"} )
	AAdd(aCpos,{"E2_XTNATUR"} )
	AAdd(aCpos,{"E2_XNUMATR"} )
//	AAdd(aCpos,{"E2_XOBSJUT"} )	//PCCRFO - 04/03/2026 - Chamado 642 - Campo MEMO invalido no SELECT
	AAdd(aCpos,{"E2_FORNECE"} )
	AAdd(aCpos,{"E2_LOJA"} )
	AAdd(aCpos,{"E2_NOMFOR"} )
	AAdd(aCpos,{"E2_PORTADO"} )
	AAdd(aCpos,{"E2_EMISSAO"} )
	AAdd(aCpos,{"E2_VENCTO"} )
	AAdd(aCpos,{"E2_VALOR"} )
	AAdd(aCpos,{"E2_ORIGEM"} )
	AAdd(aCpos,{"E2_FILORIG"} )
	AAdd(aCpos,{"E2_XUSRALT"} )

	aFields:={}
	For nI := 1 To Len( aCpos )
		AAdd( aFields, { GetSX3Cache(aCpos[nI,1],"X3_CAMPO"), GetSX3Cache(aCpos[nI,1],"X3_TIPO"), GetSX3Cache(aCpos[nI,1],"X3_TAMANHO"),GetSX3Cache(aCpos[nI,1],"X3_DECIMAL")} )
		If nI > 1
			cColumns += ","+aFields[ nI][1]
		Endif
	Next nI
	AAdd( aFields,  { "E2_REC_WT", 'N', 09,0} )

	cAliasTemp := GetNextAlias()
	oTempTable:= FWTemporaryTable():New(cAliasTemp)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", {"E2_REC_WT"} )
	oTempTable:AddIndex("02", {"E2_FILIAL"} )
	oTempTable:Create()

	cMark := Iif(lMarca, cMarca, " ")

	cFields := ""
	AEval(aFields, {|field| cFields += "," + field[1]})
	cFields := SubStr(cFields, 2)

	cInsert := " INSERT INTO " + oTempTable:GetRealName() + " (" + cFields + ") "
	cQuery  := " SELECT '" + cMark + "'"+cColumns
	cQuery  += " , SE2.R_E_C_N_O_"
	cQuery  += " FROM " + RetSqlName('SE2') + " SE2 "

	If nMuda = 3 	//PCCRFO - 18/09/2026 - Bloqueio Adm. CAOA (ID 006)
		cQuery  += " INNER JOIN " + RetSqlName('SA2') + " SA2 "
		cQuery	+= " ON  SA2.D_E_L_E_T_ = ' ' AND SA2.A2_FILIAL = '" + xFilial("SA2") + "' "
		cQuery  += " AND SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
		cQuery  += " AND SA2.A2_XMSBLOQ <> '1'"
	EndIf

	cQuery += " WHERE "
	cQuery += U_EVSRETSQL( Iif(cAlter==1,"NATUR",Iif(cAlter==2,"BLOQU",Iif(cAlter==3,"DESBL","ALTCP"))))
	cQuery += U_ExecFilAvanc( _lCtaPag)	// FILTRO AVANCADO
	cQuery += " ORDER BY E2_NUM"                                     						+CRLF
	cQuery 		:= ChangeQuery( cQuery )

	//PCCRFO - 04/03/2026 - Chamado 642 - Remocao da Mensagem abaixo
	//MsgAlert( "SOU USUARIO : "+iIf(lAprFis,"FISCAL",iIF(lAprFin,"CT.A PAGAR","OUTROS"))+CRLF+ cQuery, "ORIENTAÇÃO AO USUÁRIO")

	nSQLError	:= TCSQLExec(cInsert + cQuery)
	DbSelectArea(cAliasTemp)

	If lMarca

		//PCCRFO - 04/03/2026 - Melhoria na performance da Sumarizacao dos Totais
		nQtTotal := MpSysExecScalar("SELECT COUNT (E2_OK) NQTDREG FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND E2_OK = ?", "NQTDREG",{' ',cMark})
		nVlTotal := MpSysExecScalar("SELECT SUM(E2_VALOR) NTOTVAL FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND E2_OK = ?", "NTOTVAL",{' ',cMark})

		oVarQtdT:Refresh(.t.)
		oVlTotal:Refresh(.t.)

		(cAliasTemp)->(DbGoTop())

	Endif

	If cAlter == 1
		cTitulo := "Natureza"
	ElseIf cAlter ==2
		cTitulo := "Bloqueio"

	ElseIf cAlter ==3
		cTitulo := "Desbloqueio"
	Else
		cTitulo := "Outros Campos"
	Endif

	oMark := FWMarkBrowse():New()
	oMark:SetAlias(cAliasTemp)
	oMark:SetOwner(oPanelUp)
	oMark:SetDescription('Selecao de titulos para atualizacao de Campos em Massa - '+cTitulo)
	oMark:SetFieldMark( 'E2_OK' )
	oMark:setMark(cMarca, cAliasTemp, "E2_OK")
	oMark:SetCustomMarkRec({||DBLCLICK(oMark)})
	oMark:SetAllMark( {||FMarkAll(oMark, cMarca, cAliasTemp, "E2_OK", "E2_VALOR")})
	oMark:SetIgnoreARotina(.T.)
	oMark:SetMenuDef("")
	oMark:SetMainProc("EVSCAMPO")
	oMark:DisableReport()
	oMark:SetSeeAll(.T.)
	oMark:SetTemporary(.T.)
	oMark:SetColumns(fBuildColumns())
	oMark:Activate()

	ACTIVATE MSDIALOG oDlgEvs CENTERED ON INIT EnchoiceBar(oDlgEvs,bOk,bCancel)

	If lGrava
		U_ProcCampo()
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
	AAdd(aStruct, {"E2_OK",   "C", 2, 0})

	For nX := 2 To Len(aFields)
		AAdd(aColumns,FWBrwColumn():New())
		aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
		If aStruct[nX][1] == "E2_REC_WT"
			aColumns[Len(aColumns)]:SetTitle("E2_REC_WT")
		Else
			aColumns[Len(aColumns)]:SetTitle(FWX3Titulo(aStruct[nX][1]))
		EndIf
		aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
		aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
		If aStruct[nX][2]=="N"
			aColumns[Len(aColumns)]:XPicture:="@E 999,999,999.99"
		Endif
	Next nX
Return aColumns

User Function ProcCampo()

	Local oGetNatureza,oGetNatitulo

	Private cNatureza 	:= Space(TamSx3('E2_XTNATUR')[1])
	Private cNatitulo 	:= Space(TamSx3('E2_NATUREZ')[1])
	Private cNatCaoa 	:= Space(TamSx3('E2_XTNATUR')[1])
	Private cHist 		:= Space(TamSx3('E2_HIST')[1])
	Private cRefer	 	:= Space(TamSx3('E2_XREFERE')[1])
	Private cRefer1	 	:= Space(TamSx3('E2_XREFER1')[1])
	Private cRefer2 	:= Space(TamSx3('E2_XREFER2')[1])
	Private cJustif 	:= Space(260)

	Private lGrava := .F.
	Private oDlgEvs9
	Private cTitulo 		:= ""

	If cAlter == 1
		cTitulo := "Natureza"
	ElseIf cAlter ==2
		cTitulo := "Bloqueio"

	ElseIf cAlter ==3
		cTitulo := "Desbloqueio"
	Else
		cTitulo := "Outros Campos"
	Endif

	DEFINE MSDIALOG oDlgEvs9 TITLE "Alteracao de Campos em Massa - "+cTitulo From 3,0 To 320,620 PIXEL

	oDlgEvs9:lEscClose := .F.
	IF cAlter== 1
		@10,05 SAY 'Prosseguir com Amarração Natureza Financeira?' OF oDlgEvs9 PIXEL // antigo: Prosseguir com Amarração Natureza CAOA x Fornecedor? // 29/10/2025 chamado 000303

		@40,05 SAY "Natureza Caoa" SIZE 060,010 OF oDlgEvs9 PIXEL
		@50,05 MSGET oGetNatureza VAR cNatureza SIZE 060,010 OF oDlgEvs9 PIXEL F3 "SED" VALID (Empty(cNatureza) .OR. ExistCpo("SED",cNatureza))

		@40,200 SAY "Natureza Titulo" OF oDlgEvs9 PIXEL
		@50,200 MSGET oGetNatitulo VAR cNatitulo SIZE 060,010 OF oDlgEvs9 PIXEL F3 "SED" VALID (Empty(cNatitulo) .OR. ExistCpo("SED",cNatitulo))

	ElseIf cAlter ==2
		@10,05 SAY 'Deseja prosseguir com Bloqueio para "'+cBloque+'" ?' OF oDlgEvs9 PIXEL
	ElseIf cAlter ==3
		@10,05 SAY 'Deseja prosseguir com Desbloqueio?' OF oDlgEvs9 PIXEL
	Else
		@10,05 SAY "Historico" OF oDlgEvs9 PIXEL
		@20,005 MSGET cHist OF oDlgEvs9 Picture "!@" PIXEL SIZE 300,10

		@40,05 SAY "N referencia CAOA" OF oDlgEvs9 PIXEL
		@50,05 MSGET cRefer OF oDlgEvs9 PIXEL SIZE 060,010

		@40,110 SAY "Chave de referencia 1" OF oDlgEvs9 PIXEL
		@50,110 MSGET cRefer1 OF oDlgEvs9  PIXEL SIZE 060,010

		@40,180 SAY "Chave de referencia 2" OF oDlgEvs9 PIXEL
		@50,180 MSGET cRefer2 OF oDlgEvs9 PIXEL SIZE 060,010

		@070,05 SAY "OBS Justificativa" OF oDlgEvs9 PIXEL
		@085,05 MSGET cJustif OF oDlgEvs9 PIXEL SIZE 300,030

	Endif

	@140,20 BUTTON "Confirmar" Size 50,15 Action (RptStatus({|| U_ProcP(cNatureza,cNatitulo)}, "Aguarde...", "Executando alteracoes..."), oDlgEvs9:End()) PIXEL // Patini - 19/01/2026 - Adicionado cNatitulo
	@140,170 BUTTON "Cancelar" SIZE 50,15 ACTION (oDlgEvs9:End()) Pixel


	ACTIVATE MSDIALOG oDlgEvs9 CENTER

Return

/*/{Protheus.doc} fNatTemRetencao
Verifica se a natureza possui calculo de retencao de impostos
@type Static Function
@author Patini
@since 19/01/2026
@param cNatureza - Codigo da natureza a verificar
@return lTemRetencao - .T. se possui retencao, .F. caso contrario
/*/
Static Function fNatTemRetencao(cNatureza)
	Local lTemRetencao := .F.
	Local aArea := GetArea()

	If !Empty(cNatureza)
		DbSelectArea("SED")
		SED->(DbSetOrder(1)) // ED_FILIAL+ED_CODIGO

		If SED->(DbSeek(xFilial("SED")+cNatureza))
			// Verifica se algum campo de retencao esta configurado como "S"
			// Usando FieldPos para verificar se o campo existe antes de acessar
			If SED->(FieldPos("ED_CALCIRR")) > 0 .AND. SED->ED_CALCIRR == "S"
				lTemRetencao := .T.
			ElseIf SED->(FieldPos("ED_CALCISS")) > 0 .AND. SED->ED_CALCISS == "S"
				lTemRetencao := .T.
			ElseIf SED->(FieldPos("ED_CALCINS")) > 0 .AND. SED->ED_CALCINS == "S"
				lTemRetencao := .T.
			ElseIf SED->(FieldPos("ED_CALCCSL")) > 0 .AND. SED->ED_CALCCSL == "S"
				lTemRetencao := .T.
			ElseIf SED->(FieldPos("ED_CALCPIS")) > 0 .AND. SED->ED_CALCPIS == "S"
				lTemRetencao := .T.
			ElseIf SED->(FieldPos("ED_CALCCOF")) > 0 .AND. SED->ED_CALCCOF == "S"
				lTemRetencao := .T.
			EndIf
		EndIf
	EndIf

	RestArea(aArea)
Return lTemRetencao

/*/{Protheus.doc} Procbanco
Processa Baixa
@type function
@version 12.1.2210 
@author consultor.01
@update Rafael Riego, melhorias na rotina
@since 09/04/2024
@history 19/01/2026 - Patini - Implementada validacao de naturezas com retencao de impostos
                               Titulos com natureza de retencao nao tem o campo E2_NATUREZ alterado
                               Mantem marcados os titulos nao alterados para reprocessamento
/*/
User Function ProcP(cNatureza,cNatitulo) // Patini - 19/01/2026 - Adicionado cNatitulo

	Local aVetSE2		:= {}
	Local cFilAux 		:= ""
	Local cFil1 		:= cFilAnt
	Local nAlterados	:= 0
	Local nNaoAlterados	:= 0  // Patini - 19/01/2026 - Contador de titulos nao alterados por retencao
	Local nTotalFiltrado:= 0  // Patini - 19/01/2026 - Total de titulos filtrados
	Local cTxtLog		:= ""
	Local aErroAuto
	Local cLogErro		:= ""
	Local nX
	Local nErrExecAu	:= 0
	Local _lEvsGrvLog	:= .F.
	Local lTemRetencao	:= .F.  // Patini - 19/01/2026 - Flag para verificar se natureza tem retencao
	Local nQtdComRet	:= 0    // Patini - 19/01/2026 - Quantidade de titulos com retencao
	Local lProsseguir	:= .T.  // Patini - 19/01/2026 - Flag para confirmar processamento
	Local cMsgRet		:= ""   // Patini - 19/01/2026 - Mensagem de alerta sobre retencao
	Local cMsgFinal		:= ""   // Patini - 19/01/2026 - Mensagem final com estatisticas

	Private lMsErroAuto 	:= .F.
	Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile	:= .T.

	Default cNatureza := "" // 29/10/2025 chamado 000303
	Default cNatitulo := "" // Patini - 19/01/2026 - Adicionado para E2_NATUREZ

	DbSelectArea('SE2')
	DbSelectArea(cAliasTemp)
	(cAliasTemp)->(DbSetOrder(2)) //FILIAL

	TCSQLExec("DELETE FROM " + oTempTable:GetRealName() + " WHERE E2_OK = ' '")

	// Patini - 19/01/2026 - Conta total de registros filtrados
	nTotalFiltrado := MpSysExecScalar("SELECT COUNT(0) NQTDREG FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ' ' ", "NQTDREG")

	// Patini - 19/01/2026 - Se vai alterar Natureza Titulo, verifica se ha titulos com retencao
	If !Empty(cNatitulo) .AND. cAlter == 1
		(cAliasTemp)->(Dbgotop())
		While (cAliasTemp)->(!eof())
			SE2->(DBGOTO( (cAliasTemp)->E2_REC_WT))
			// Patini - 19/01/2026 - Verifica se a natureza atual do titulo possui retencao
			If fNatTemRetencao(SE2->E2_NATUREZ)
				nQtdComRet++
			EndIf
			(cAliasTemp)->(DbSkip())
		Enddo

		// Patini - 19/01/2026 - Se encontrou titulos com retencao, pergunta ao usuario
		If nQtdComRet > 0
			cMsgRet := "ATENCAO!" + CRLF + CRLF
			cMsgRet += "A relacao filtrada contem " + cValToChar(nQtdComRet) + " titulo(s) com natureza de retencao" + CRLF
			cMsgRet += "que NAO poderao ter o campo 'Natureza Titulo' alterado." + CRLF + CRLF
			cMsgRet += "Total de titulos filtrados: " + cValToChar(nTotalFiltrado) + CRLF
			cMsgRet += "Titulos com Retencao: " + cValToChar(nQtdComRet) + CRLF
			cMsgRet += "Titulos que serao alterados: " + cValToChar(nTotalFiltrado - nQtdComRet) + CRLF + CRLF
			cMsgRet += "Deseja prosseguir com a alteracao dos titulos sem Retencao?"

			lProsseguir := MsgYesNo(cMsgRet, "Natureza com Retencao")
		EndIf
	EndIf

	If !lProsseguir
		Return .F.
	EndIf

	ProcRegua(nTotalFiltrado)

	(cAliasTemp)->(Dbgotop())
	If ! (cAlter == 2 .Or. cAlter ==3)	// Bloq. Desbl. ser?o msexecauto
		While (cAliasTemp)->(!eof() )
			IncProc("Processando Alteracoes de "+cTitulo+" ...")

			SE2->(DBGOTO( (cAliasTemp)->E2_REC_WT))

			// Patini - 19/01/2026 - Verifica se pode alterar a Natureza Titulo
			lTemRetencao := .F.
			If !Empty(cNatitulo) .AND. cAlter == 1
				lTemRetencao := fNatTemRetencao(SE2->E2_NATUREZ)
			EndIf

			// Patini - 19/01/2026 - Se nao tem retencao, processa normalmente
			If !lTemRetencao
				RecLock("SE2", .F.)

				If !Empty(cNatureza) // 29/10/2025 chamado 000303
					SE2->E2_XTNATUR	:= cNatureza
				Endif

				// Patini - 19/01/2026 - Adicionado campo E2_NATUREZ
				If !Empty(cNatitulo)
					SE2->E2_NATUREZ	:= cNatitulo
				Endif

				If !Empty(cRefer1)
					SE2->E2_XREFER1 := cRefer1
				EndIf

				If !Empty(cRefer)
					SE2->E2_XREFERE := cRefer
				EndIf

				If !Empty(cRefer2)
					SE2->E2_XREFER2 := cRefer2
				EndIf
				If !Empty(cHist)
					SE2->E2_HIST := cHist
				EndIf

				If !Empty(cJustif)
					SE2->E2_XOBSJUT := cJustif
				EndIf

				SE2->( MsUnLock())
				nAlterados++

				// Patini - 19/01/2026 - Desmarca o titulo alterado com sucesso
				RecLock(cAliasTemp, .F.)
				(cAliasTemp)->E2_OK := "  "
				(cAliasTemp)->(MsUnLock())
			Else
				// Patini - 19/01/2026 - Mantem marcado o titulo que nao foi alterado (possui retencao)
				nNaoAlterados++
			EndIf

			(cAliasTemp)->( DbSkip() )
		Enddo

		IF !Empty(Alltrim(cTxtLog))
			IF MsgYesNo("Cont?m Erros!!" + CRLF + CRLF + "Deseja Visualizar o Log?", "Alteração da Natureaza Caoa.")
				fGeraLog(cTxtLog)
			Endif
		EndIf
	Else
		While (cAliasTemp)->(!eof() )
			IncProc("Processando Alteracoes de "+cTitulo+" ...")

			SE2->(DBGOTO( (cAliasTemp)->E2_REC_WT))
			aVetSE2	:= {}
			If cAlter == 2 .Or. cAlter == 3
				AAdd(aVetSE2, {"E2_XBLOCKP"	,cBloque,Nil})
			EndIf

			//Apenas continua a execu??o da rotina caso algum campo tenha sido alterado
			If Len(aVetSE2) > 0
				AAdd(aVetSE2, {"E2_FILIAL"	,SE2->E2_FILIAL	,Nil})
				AAdd(aVetSE2, {"E2_PREFIXO"	,SE2->E2_PREFIXO,Nil})
				AAdd(aVetSE2, {"E2_NUM"		,SE2->E2_NUM	,Nil})
				AAdd(aVetSE2, {"E2_PARCELA"	,SE2->E2_PARCELA,Nil})
				AAdd(aVetSE2, {"E2_TIPO"	,SE2->E2_TIPO	,Nil})
				AAdd(aVetSE2, {"E2_XTPSAP"	,SE2->E2_XTPSAP	,Nil})
				AAdd(aVetSE2, {"E2_FORNECE"	,SE2->E2_FORNECE,Nil})
				AAdd(aVetSE2, {"E2_LOJA"	,SE2->E2_LOJA	,Nil})

				aVetSE2 := FwVetByDic(aVetSE2, "SE2")
				cDoc	:= SE2->(ALLTRIM(E2_FILIAL)+ALLTRIM(E2_PREFIXO)+ALLTRIM(E2_NUM)+ALLTRIM(E2_PARCELA))

				//Apenas mudar filial caso a filial atual for diferente da filial do t?tulo
				If (cFilAux := GetFil(SE2->E2_FILIAL)) != cFilAnt
					cFilAnt := cFilAux	//PCCRFO - 05/03/2026 - Chamado 654
				EndIf

				_lEvsGrvLog	:= (cAlter==2 .or. cAlter==3 .or. cAlter==4)
				lAutoErrNoFile  := Iif( _lEvsGrvLog, .t., .f.)// Precisa estar como .T. para GetAutoGRLog() retornar o array com erros
				lMsErroAuto := .F.
				MsExecAuto({|campos, x, operacao| FINA050(campos, x, operacao)}, aVetSE2,, 4)

				If lMsErroAuto
					If _lEvsGrvLog
						aErroAuto := {}
						cLogErro := ""
						aErroAuto := GetAutoGRLog()
						For nX := 1 To Len(aErroAuto)
							cLogErro += IIF(ValType(aErroAuto[nX]) == 'C', aErroAuto[nX], '') + CRLF
						Next nX
						Memowrite(cDirCsvLog + cDoc + '_' + Dtos(Date()) + ".log",cLogErro )
						nErrExecAu++
						IF "AJUDA:" $ cLogErro
							nAlterados++
						Endif
					Else
						MostraErro()
					Endif
				Else
					nAlterados++
				EndIf
			EndIf
			FwFreeArray(aVetSE2)
			lMsErroAuto := .F.
			(cAliasTemp)->( DbSkip() )
		Enddo

		//PCCRFO - 05/03/2026 - Chamado 654
		If cFilAnt != cFil1
			cFilAnt := cFil1
		EndIf

		If nErrExecAu > 0
			cLogErro	:=	CRLF+"Verifique Erros de Execauto na pasta informada !"
		Else
			cLogErro	:=	""
		Endif
	Endif	//	If ! (cAlter == 2 .Or. cAlter ==3)	// Bloq. Desbl. ser?o msexecauto

	// Patini - 19/01/2026 - Monta mensagem final com estatisticas
	If nAlterados > 0 .OR. nNaoAlterados > 0
		cMsgFinal := "Alteracao em massa concluida!" + CRLF + CRLF
		cMsgFinal += "Total de titulos filtrados: " + cValToChar(nTotalFiltrado) + CRLF
		cMsgFinal += "Titulos alterados: " + cValToChar(nAlterados) + CRLF

		If nNaoAlterados > 0
			cMsgFinal += "Titulos NAO alterados (com Retencao): " + cValToChar(nNaoAlterados) + CRLF + CRLF
			cMsgFinal += "Os titulos nao alterados permaneceram marcados." + CRLF
			cMsgFinal += "Voce pode usar o campo 'Natureza Caoa' para trata-los."
		EndIf

		If _lEvsGrvLog
			If cAlter == 4	//Outros Campos pede a pasta do Log
				SelPasta()
			Endif
			U_ZFIN003C( cAliasTemp, IIf(cAlter==2, "Bloqueio",IIf(cAlter==3, "Desbloqueio", IIf(cAlter==4, "AltCampos",""))))
		Endif

		If nNaoAlterados > 0
			FwAlertWarning(cMsgFinal+cLogErro, "Alteracao Parcial")
		Else
			FwAlertSuccess(cMsgFinal+cLogErro, "TOTVS")
		EndIf
	Else
		FwAlertInfo("Nenhum registro foi alterado."+cLogErro, "TOTVS")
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

	If ( !oMark:IsMark() )
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK := oMark:Mark()
		(oMark:Alias())->(MsUnLock())
		++nQtTotal
		nVlTotal += (cAliasTemp)->E2_VALOR
	Else
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E2_OK  := ""
		(oMark:Alias())->(MsUnLock())
		--nQtTotal
		nVlTotal -= (cAliasTemp)->E2_VALOR
	EndIf

	If oMark <> nil
		oMark:Refresh()
	Endif
	If oPanelDown <> nil
		oPanelDown:Refresh()
	Endif

	RestArea(aArea)

Return .T.

//@update Rafael Riego, melhorias na rotina
Static Function xrLoadexec()

	Local aSize	 := FWGetDialogSize( oMainWnd )
	Local cQuery := ""
	LOCAL nI     := 0
	Local lGrava := .F.
	Local aAreaAtu := GetArea()
	Local cTitulo	:= ""
	Local cFields	:= ""
	Local cInsert	:= ""
	Local cMark		:= ""
	Local nSQLError	:= 0

	Private aRecMark := ""

	Private aOrc	   	:= {}
	Private cAliasTemp  := ""
	Private cAliasT2	:= GetNextAlias()

	Private oFWLayer
	Private oPanelUp
	Private oPanelDown
	Private oTempTable

	Private bOk     :=  {|| lGrava := .t.,oDlgEvs:End()}
	Private bCancel :=  {|| lGrava := .f.,oDlgEvs:End()}

	Private    cFontUti   := "Tahoma"
	Private    oFontSubN  := TFont():New(cFontUti,,-18,,.T.)

	Private lMarcar := .F.

	Private nQtTotal:= 0
	Private nVlTotal:= 0

	DEFINE MSDIALOG oDlgEvs TITLE 'Selecao de titulos' FROM aSize[1],aSize[2] TO aSize[3],aSize[4] PIXEL Style DS_MODALFRAME

	oFWLayer := FWLayer():New()
	oFWLayer:Init( oDlgEvs, .F., .T. )
	oFWLayer:AddLine( 'UP', 85, .T. )
	oFWLayer:AddLine( 'DOWN', 15, .T. )

	oPanelUp   := oFWLayer:GetlinePanel( 'UP' )
	oPanelDown := oFWLayer:GetlinePanel( 'DOWN' )

	@ 08,010 SAY 'Quantidade Selecionada: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	@ 08,140 MSGET oVarQtdT VAR nQtTotal Picture "999,999" SIZE 25,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL
	@ 08,240 SAY 'Vlr Total Selecionado: ' SIZE 200,030 FONT oFontSubN PIXEL OF oPanelDown
	@ 08,350 MSGET oVlTotal VAR nVlTotal Picture "@E 9,999,999.99" SIZE 55,08 when .f. OF oPanelDown COLOR CLR_BLACK  PIXEL

	aCpos:={}
	AAdd(aCpos,{"E1_OK"} )
	AAdd(aCpos,{"E1_FILIAL"} )
	AAdd(aCpos,{"E1_PREFIXO"} )
	AAdd(aCpos,{"E1_NUM"} )
	AAdd(aCpos,{"E1_PARCELA"} )
	AAdd(aCpos,{"E1_TIPO"} )
	AAdd(aCpos,{"E1_XTPSAP"} )
	AAdd(aCpos,{"E1_XFORMA"} )
	AAdd(aCpos,{"E1_CLIENTE"} )
	AAdd(aCpos,{"E1_LOJA"} )
	AAdd(aCpos,{"A1_NOME"} )
	AAdd(aCpos,{"E1_PORTADO"} )
	AAdd(aCpos,{"E1_EMISSAO"} )
	AAdd(aCpos,{"E1_VENCTO"} )
	AAdd(aCpos,{"E1_VALOR"} )

	aFields:={}

	For nI := 1 To Len( aCpos )
		AAdd( aFields, { GetSX3Cache(aCpos[nI,1],"X3_CAMPO"), GetSX3Cache(aCpos[nI,1],"X3_TIPO"), GetSX3Cache(aCpos[nI,1],"X3_TAMANHO"),GetSX3Cache(aCpos[nI,1],"X3_DECIMAL")} )
	Next nI

	AAdd( aFields,  { "E1_REC_WT", 'N', 09,0} )

	cAliasTemp := GetNextAlias()
	oTempTable:= FWTemporaryTable():New(cAliasTemp)
	oTemptable:SetFields( aFields )
	oTempTable:AddIndex("01", {"E1_REC_WT"} )
	oTempTable:AddIndex("02", {"E1_FILIAL"} )
	oTempTable:Create()

	cMark := Iif(lMarca, cMarca, " ")

	cFields := ""
	AEval(aFields, {|field| cFields += "," + field[1]})
	cFields := SubStr(cFields, 2)

	cInsert := " INSERT INTO " + oTempTable:GetRealName() + " (" + cFields + ") "
	cQuery  := " SELECT '" + cMark + "', E1_FILIAL, E1_PREFIXO, E1_NUM, E1_PARCELA, E1_TIPO"
	cQuery  += " , E1_XFORMA, E1_XTPSAP, E1_CLIENTE"
	cQuery  += " , E1_LOJA, A1_NOME, E1_PORTADO, E1_EMISSAO, E1_VENCTO, E1_VALOR, SE1.R_E_C_N_O_  AS REC"
	cQuery  += " FROM "+RetSqlName('SE1')+" SE1 "
	cQuery  += " LEFT JOIN "+RetSqlName('SA1')+" SA1 ON A1_COD=E1_CLIENTE AND A1_LOJA=E1_LOJA AND SA1.D_E_L_E_T_=''"
	cQuery  += " WHERE  SE1.D_E_L_E_T_ = ' ' "
	// Chamado 001053 v2 (GAP 212): em Outros Campos com o parametro FS_CHVCOMP ligado, lista tambem os titulos com
	// saldo em aberto que ja tiveram baixa/compensacao parcial (residuos), so para a Chave de Compensacao (ver ProcR)
	If !(cAlter == 3 .And. U_ID64CHP())
		cQuery  += " AND E1_BAIXA='' "
	EndIf
	cQuery  += " AND E1_NUMBOR='' "

	//cQuery  += " AND E1_ORIGEM = 'FINA040' AND E1_XSTAPRO <> 'P' "	    +CRLF
	cQuery  += " AND E1_XSTAPRO <> 'P' "	    +CRLF

	If cAlter==1
		cQuery += " AND E1_XBLQREC='' "                    	     						    +CRLF
	Endif
	If cAlter==2
		cQuery += " AND E1_XBLQREC<>'' "                         							+CRLF
	Endif
	// PATINI - ALTERADO: Adicionado validacao AllTrim/Empty para evitar filtros vazios que impediam retornar registros
	If ! Empty( AllTrim(cCodFil2) )
		cQuery += " AND E1_FILIAL BETWEEN'"+cCodFil1+"'  And '"+cCodFil2+"'"  					+CRLF
	Endif
	If ! Empty( AllTrim(cCliFor2) )
		cQuery += " AND E1_CLIENTE BETWEEN'"+cCliFor1+"'  And '"+cCliFor2+"'"  					+CRLF
	Endif
	If ! Empty( AllTrim(cLoja2) )
		cQuery += " AND E1_LOJA BETWEEN   '"+cLoja1+"'    And '"+cLoja2+"'"   					+CRLF
	Endif
	If ! Empty( AllTrim(cNumDoc2) )
		cQuery += " AND E1_NUM BETWEEN    '"+cNumDoc1+"' And '"+cNumDoc2+"'" 					+CRLF
	Endif
	If ! Empty( AllTrim(cTpCaoa2) )
		cQuery += " AND E1_XTPSAP  BETWEEN    '"+cTpCaoa1+"' And '"+cTpCaoa2+"'" 				+CRLF
	Endif
	If ! Empty( dDtDigt2 )
		cQuery += " AND E1_EMISSAO BETWEEN    '"+DTOS(dDtDigt1)+"' And '"+DTOS(dDtDigt2)+"'" 	+CRLF
	Endif
	If ! Empty( dDVenc2 )
		cQuery += " AND E1_VENCTO BETWEEN '"+DTOS(dDVenc1)+"' And '"+DTOS(dDVenc2)+"'" 			+CRLF
	Endif
	// FIM PATINI - ALTERADO
	cQuery += " AND E1_SALDO > 0 AND E1_SALDO <= E1_VALOR"                    				+CRLF
	// PATINI - ALTERADO: Comentado filtro fixo que excluia tipo RA, para permitir todos os tipos de titulo
	// cQuery += " AND E1_TIPO <>'RA' "                    									+CRLF
	cQuery += U_ExecFilAvanc( _lCtaPag)	// FILTRO AVANCADO
	cQuery += " ORDER BY E1_NUM"                                     						+CRLF

	cQuery		:= ChangeQuery( cQuery )
	nSQLError	:= TCSQLExec(cInsert + cQuery)

	DbSelectArea(cAliasTemp)
	Dbgotop()

	If cAlter == 1
		cTitulo := "Bloqueio"
	ElseIf cAlter ==2
		cTitulo := "Desbloqueio"
	ElseIf cAlter ==3
		cTitulo := "Outros Campos"
	Else
		cTitulo := "Alteração de Carteira"
	Endif
	oMark := FWMarkBrowse():New()
	oMark:SetAlias(cAliasTemp)
	oMark:SetOwner(oPanelUp)
	oMark:SetDescription('Selecao de titulos para atualizacao de Campos em Massa - '+cTitulo)
	oMark:SetFieldMark( 'E1_OK' )
	oMark:setMark(cMarca, cAliasTemp, "E1_OK")
	oMark:SetAllMark( {||FMarkAll(oMark, cMarca, cAliasTemp, "E1_OK", "E1_VALOR")})
	oMark:SetCustomMarkRec({||RBLCLICK(oMark)})
	oMark:SetIgnoreARotina(.T.)
	oMark:SetMenuDef("")
	oMark:SetMainProc("EVSCAMPO")
	oMark:DisableReport()
	oMark:SetSeeAll(.T.)
	oMark:SetTemporary(.T.)
	oMark:SetColumns(RBuildColumns())
	oMark:Activate()

	If lMarca

		//PCCRFO - 04/03/2026 - Melhoria na performance da Sumarizacao dos Totais
		nQtTotal := MpSysExecScalar("SELECT COUNT (E1_OK) NQTDREG FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND E1_OK = ?", "NQTDREG",{' ',cMark})
		nVlTotal := MpSysExecScalar("SELECT SUM(E1_VALOR) NTOTVAL FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND E1_OK = ?", "NTOTVAL",{' ',cMark})

		oVarQtdT:Refresh(.t.)
		oVlTotal:Refresh(.t.)

		(cAliasTemp)->(DbGoTop())

	End

	ACTIVATE MSDIALOG oDlgEvs CENTERED ON INIT EnchoiceBar(oDlgEvs,bOk,bCancel)

	If lGrava
		U_ProRCampo()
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

Static Function RBuildColumns()

	Local nX       := 0
	Local aColumns := {}
	Local aStruct  := {}

	aStruct := (cAliasTemp)->(DBStruct())
	AAdd(aStruct, {"E1_OK",   "C", 2, 0})

	For nX := 2 To Len(aFields)

		If aStruct[nX][1] == "E1_REC_WT" //Chamado 000857 Eder
			Loop
		EndIf

		AAdd(aColumns,FWBrwColumn():New())
		aColumns[Len(aColumns)]:SetData( &("{||"+aStruct[nX][1]+"}") )
		aColumns[Len(aColumns)]:SetTitle(FWX3Titulo(aStruct[nX][1]))
		aColumns[Len(aColumns)]:SetSize(aStruct[nX][3])
		aColumns[Len(aColumns)]:SetDecimal(aStruct[nX][4])
		If aStruct[nX][2]=="N"
			aColumns[Len(aColumns)]:XPicture:="@E 999,999,999.99"
		Endif
	Next nX
Return aColumns

User Function ProRCampo()

	Local cTitulo	:= ""
//	Local nLinSupE	:=	3
//	Local nColSupE	:=	360
	Local nLinSupE	:=	360
	Local nColSupE	:=	1040
	Local nLinButt	:=	130
	Local nColButt	:=	20
	Local nColBut2	:=	170

	//Private cBcoCli 	:= Space(TamSx3('E1_BCOCLI')[1])
	Private cHist 		:= Space(TamSx3('E1_HIST')[1])
	Private cTipo 		:= Space(TamSx3('E1_XTPSAP')[1])
	//Private cBcoLeg 	:= Space(TamSx3('E1_XBANCO')[1])
	//Private cForma	 := Space(TamSx3('E1_XFORMA')[1])
	Private cRefer2 	:= Space(TamSx3('E1_XCHAV2')[1])
	Private cConvenio	:= Space(TamSx3('E1_XCARCOB')[1])
	Private cBloque 	:= Space(TamSx3('E1_XBLQREC')[1])
	Private cAtrib  	:= Space(TamSx3('E1_XNUMATR')[1])
	Private cRazao  	:= Space(TamSx3('E1_XCODRAZ')[1])
	Private cRefer  	:= Space(TamSx3('E1_XREFER')[1])
	//Private cObsJut  	:= Space( 260)
	Private cForReceb  	:= Space(TamSx3('E1_XFORMA')[1])
	Private cCarteira  	:= Space(TamSx3('E1_XCONVEN')[1])
	Private cNatureza 	:= Space(TamSx3('E1_NATUREZ')[1])
	// Chamado 001053 (GAP 212 v2): Chave de Compensação no lugar do Convênio, só com o parâmetro FS_CHVCOMP ligado
	Private lChvOn		:= U_ID64CHP()
	Private cChvCmp		:= Iif(lChvOn, Space(TamSx3('E1_XCHVCMP')[1]), Space(20))
	Private lLimpChv	:= .F.
	Private lGrava := .F.
	Private oDlgEvs9

	If cAlter == 1
		cTitulo := "Bloqueio"
	ElseIf cAlter ==2
		cTitulo := "Desbloqueio"
	ElseIf cAlter ==3
		cTitulo := "Outros Campos"
	Else
		cTitulo := "Alteração de Carteira"
	Endif
	If cAlter == 1 .or. cAlter == 5
		nLinSupE	:=	150	//100	//30
		nColSupE	:=	300
		nLinButt	:=	45
		nColButt	:=	20
		nColBut2	:=	75
	Endif

	DEFINE MSDIALOG oDlgEvs9 TITLE "Alteracao em Massa - "+cTitulo  From 3,0 To nLinSupE,nColSupE PIXEL

	oDlgEvs9:lEscClose := .F.
	If cAlter ==1
		//@10,05 SAY "Deseje prosseguir com Bloqueio?" OF oDlgEvs9 PIXEL

		@010,005 SAY "Bloqueio" OF oDlgEvs9 PIXEL
		@020,005 MSGET cBloque OF oDlgEvs9 Picture "@!" F3 "SX5ZB" PIXEL SIZE 030,010
		//cBloque := "P"

	ElseIf cAlter ==2
		@10,05 SAY "Deseje prosseguir com Desbloqueio?" OF oDlgEvs9 PIXEL
		cBloque := ""

	ElseIf cAlter ==5
		@015,010 SAY "Carteira" OF oDlgEvs9 PIXEL
		@025,010 MSGET cCarteira OF oDlgEvs9 Picture "@!" F3 "PZ" PIXEL SIZE 020,010

	Else
		/*@010,05 SAY "Banco Cliente" OF oDlgEvs9 PIXEL
		@020,05 MSGET cBcoCli OF oDlgEvs9 Picture "!@" PIXEL SIZE 300,10*/

		@010,005 SAY "Tipo Doc CAOA" OF oDlgEvs9 PIXEL
		@020,005 MSGET cTipo OF oDlgEvs9 F3 "ZE8" PIXEL SIZE 060,010 

		/*@040,070 SAY "Banco Legado CAOA" OF oDlgEvs9 PIXEL
		@050,070 MSGET cBcoLeg OF oDlgEvs9  PIXEL SIZE 060,010*/

		@010,135 SAY "Chave de referencia 2" OF oDlgEvs9 PIXEL
		@020,135 MSGET cRefer2 OF oDlgEvs9 PIXEL SIZE 060,010

		/*@010,200 SAY "Forma de Recebimento" OF oDlgEvs9 PIXEL
		@020,200 MSGET cForma OF oDlgEvs9 PIXEL SIZE 060,010*/

		If lChvOn	// Chamado 001053: Chave de Compensação no lugar do Convênio (a confirmar com a CAOA, dúvida 6)
			@010,200 SAY "Chave Compensação" OF oDlgEvs9 PIXEL
			@020,200 MSGET cChvCmp OF oDlgEvs9 Picture "@!" PIXEL SIZE 060,010
			@080,135 CHECKBOX lLimpChv PROMPT "Limpar Chave de Compensação" OF oDlgEvs9 PIXEL SIZE 100,010
		Else
			@010,200 SAY "Convenio" OF oDlgEvs9 PIXEL
			@020,200 MSGET cConvenio OF oDlgEvs9 PIXEL SIZE 060,010
		EndIf

		@010,265 SAY "Numero de Atribuicao" OF oDlgEvs9 PIXEL
		@020,265 MSGET cAtrib OF oDlgEvs9 PIXEL SIZE 060,010

		@040,005  SAY "Razao Esp" OF oDlgEvs9 PIXEL
		@050,005  MSGET cRazao OF oDlgEvs9 F3 "ZZU" PIXEL SIZE 060,010

		@040,070 SAY "Referencia" OF oDlgEvs9 PIXEL
		@050,070 MSGET cRefer OF oDlgEvs9 PIXEL SIZE 060,010
/*
		@040,135 SAY "Obs/Just-Usu" OF oDlgEvs9 PIXEL
		@050,135 MSGET cObsJut OF oDlgEvs9 PIXEL SIZE 255,010
*/
		@040,135 SAY "Historico" OF oDlgEvs9 PIXEL
		@050,135 MSGET cHist OF oDlgEvs9 PIXEL SIZE 255,010

		@070,005 SAY "Forma Recbto" OF oDlgEvs9 PIXEL
		@080,005 MSGET cForReceb OF oDlgEvs9 Picture "@!" F3 "VW" PIXEL SIZE   020,010

		@070,070 SAY "Natureza" OF oDlgEvs9 PIXEL
		@080,070 MSGET cNatureza OF oDlgEvs9 Picture "@!" F3 "SED" PIXEL SIZE 040,010
	Endif

	@ nLinButt, nColButt	BUTTON "Confirmar" Size 50,15 Action (U_ProcR(), oDlgEvs9:End()) PIXEL
	@ nLinButt, nColBut2	BUTTON "Cancelar" SIZE 50,15 ACTION (oDlgEvs9:End()) Pixel

	ACTIVATE MSDIALOG oDlgEvs9 CENTER

Return

/*/{Protheus.doc} Procbanco
Processa Baixa
@type function
@update Rafael Riego, melhorias na rotina
@version 12.1.2210 
@author consultor.01
@since 09/04/2024
/*/
User Function ProcR()

	Local aVetSE1	:= {}
//	Local cFilAux	:= ""
	Local cFil1 	:= cFilAnt
//	Local cUserBkp	:= ""
	Local nAlterados:= 0
	Local cLogEnd   := ""
	// Chamado 001053 (GAP 212 v2): gravação da Chave de Compensação
	Local lChave    := Type("lChvOn") == "L" .And. lChvOn .And. cAlter != 5 .And. (lLimpChv .Or. !Empty(cChvCmp))
	Local lLockChv  := .F.
	Local nTentChv  := 0
	Local nChvAlt   := 0
	Local aChvRet   := {}
	Local cLogChv   := ""
	// Chamado 001053 v2: Outros Campos com a chave ligada tambem lista residuos (titulos com baixa parcial)
	Local lChvRes   := Type("lChvOn") == "L" .And. lChvOn .And. cAlter == 3
	Local cLogRes   := ""

	Private lMsErroAuto := .F.
	Private lMsHelpAuto := .T.

	If lChave
		If lLimpChv .And. !Empty(cChvCmp)
			Help(" ", 1, "EVSCHVCMP", , "Foi informada uma Chave de Compensação e marcada a opção Limpar Chave de Compensação.", 1, 0, , , , , , ;
				{"Informe a chave para gravar ou marque Limpar Chave de Compensação, não os dois."})
			Return()
		EndIf
		If lLimpChv .And. !MsgYesNo("Confirma a limpeza da Chave de Compensação dos títulos selecionados?", "Chave de Compensação")
			Return()
		EndIf
		// A chave não muda enquanto a compensação automática roda (mesmo bloqueio do monitor F0121201)
		For nTentChv := 1 To 5
			lLockChv := LockByName("F0121201", .T., .F.)
			If lLockChv
				Exit
			EndIf
			Sleep(1000)
		Next nTentChv
		If !lLockChv
			Help(" ", 1, "EVSCHVEXE", , "A compensação automática está em execução e a Chave de Compensação não pode ser alterada agora. Nada foi alterado.", 1, 0, , , , , , ;
				{"Aguarde o término da compensação automática e repita a alteração em massa."})
			Return()
		EndIf
	EndIf

	DbSelectArea('SE2')

	DbSelectArea(cAliasTemp)
	(cAliasTemp)->(DbSetOrder(2)) //FILIAL

	TCSQLExec("DELETE FROM " + oTempTable:GetRealName() + " WHERE E1_OK = ' '")
	ProcRegua(MpSysExecScalar("SELECT COUNT(0) NQTDREG FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ' ' ", "NQTDREG"))

	(cAliasTemp)->(DbGoTop())

	While (cAliasTemp)->(!eof() )
		aVetSE1     := {}

		SE1->(DbGoTo( (cAliasTemp)->E1_REC_WT))

		If cAlter==5	//Alteração de Carteira
			If !Empty(Alltrim( cCarteira))
				If cCarteira != SE1->E1_XCONVEN	//000624 - permite branco/vazio
					aAdd(aVetSE1, {"E1_XCONVEN", cCarteira ,  Nil})
				Endif
			Else	// Limpa Carteira
				aAdd(aVetSE1, {"E1_XCONVEN", Space(TamSx3('E1_XCONVEN')[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XBANCO", Space(TamSx3("E1_XBANCO")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XAGENCI", Space(TamSx3("E1_XAGENCI")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XNUMCON", Space(TamSx3("E1_XNUMCON")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XDVCTA", Space(TamSx3("E1_XDVCTA")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XCARCOB", Space(TamSx3("E1_XCARCOB")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XSUBCON", Space(TamSx3("E1_XSUBCON")[1]) ,  Nil})
				aAdd(aVetSE1, {"E1_XCONDPA", Space(TamSx3("E1_XCONDPA")[1]) ,  Nil})
			Endif
		Else
			If !Empty(cConvenio) .And. cConvenio != SE1->E1_XCARCOB
				AAdd(aVetSE1, {"E1_XCARCOB", cConvenio,  Nil})
				lMuda := .T.
			EndIf

			/*If !Empty(cForma) .And. cForma != SE1->E1_XFORMA
				AAdd(aVetSE1, {"E1_XFORMA", cForma,  Nil})
			EndIf*/

			If !Empty(cRefer2) .And. cRefer2 != SE1->E1_XCHAV2
				AAdd(aVetSE1, {"E1_XCHAV2", cRefer2,  Nil})
			EndIf

			If !Empty(cAtrib) .And. cAtrib != SE1->E1_XNUMATR
				AAdd(aVetSE1, {"E1_XNUMATR", cAtrib,  Nil})
			EndIf

			If cAlter==2	//Desbloqueio
				AAdd(aVetSE1, {"E1_XBLQREC", "",  Nil})
			Else
				If !Empty(cBloque) .And. cBloque != SE1->E1_XBLQREC
					AAdd(aVetSE1, {"E1_XBLQREC", cBloque,  Nil})
				EndIf
			Endif

			/*If !Empty(cBcoCli) .And. cBcoCli != SE1->E1_BCOCLI
				AAdd(aVetSE1, {"E1_BCOCLI", cBcoCli,  Nil})
			EndIf*/

			If !Empty(cTipo) .And. cTipo != SE1->E1_XTIPO
				AAdd(aVetSE1, {"E1_XTPSAP", cTipo,  Nil})
			EndIf

			/*If !Empty(cBcoLeg) .And. cBcoLeg != SE1->E1_XBANCO
				AAdd(aVetSE1, {"E1_XBANCO", cBcoLeg,  Nil})
			EndIf*/

			If !Empty(cRazao) .And. cRazao != SE1->E1_XRAZAO
				AAdd(aVetSE1, {"E1_XCODRAZ", cRazao,  Nil})
			EndIf

			If !Empty(cRefer) .And. cRefer != SE1->E1_XREFER
				AAdd(aVetSE1, {"E1_XREFER", cRefer,  Nil})
			EndIf

			If !Empty(Alltrim(cHist)) .And. cHist != SE1->E1_HIST
				aAdd(aVetSE1, {"E1_HIST", cHist,  Nil})
			EndIf

			If !Empty(Alltrim( cForReceb)) .And. cForReceb != SE1->E1_XFORMA
				aAdd(aVetSE1, {"E1_XFORMA", cForReceb,  Nil})
			EndIf
			
			If Alltrim(SE1->E1_TIPO) == "RA" .And. cNatureza != SE1->E1_NATUREZA
				cLogEnd += "O titulo:"+SE1->E1_PREFIXO+"-"+SE1->E1_NUM+"/"+SE1->E1_PARCELA+" é do tipo RA e não foi possivel alterar a Natureza de:"+SE1->E1_NATUREZA+" para:"+cNatureza+chr(13)+chr(10)
			Else
				If !Empty(Alltrim(cNatureza)) .And. cNatureza != SE1->E1_NATUREZA
					aAdd(aVetSE1, {"E1_NATUREZ", cNatureza,  Nil})
				EndIf
			EndIf
		Endif
		// Chamado 001053 v2: titulo com baixa parcial (residuo) so entra na lista de Outros Campos para a Chave de
		// Compensacao; os demais campos seguem a regra de sempre (so titulos sem baixa) e nao sao alterados nele
		If lChvRes .And. !Empty(SE1->E1_BAIXA) .And. Len(aVetSE1) > 0
			cLogRes += "O titulo:"+SE1->E1_PREFIXO+"-"+SE1->E1_NUM+"/"+SE1->E1_PARCELA+" "+AllTrim(SE1->E1_TIPO)+;
			           " ja teve baixa parcial: nele so a Chave de Compensacao pode ser alterada; os demais campos nao foram alterados"+chr(13)+chr(10)
			aVetSE1 := {}
		EndIf
		//Apenas continua a execu??o da rotina caso algum campo tenha sido alterado
		If Len(aVetSE1) > 0
			//Apenas chave
			AAdd(aVetSE1, {"E1_PREFIXO",	SE1->E1_PREFIXO,	Nil})
			AAdd(aVetSE1, {"E1_NUM",		SE1->E1_NUM,		Nil})
			AAdd(aVetSE1, {"E1_PARCELA",	SE1->E1_PARCELA,	Nil})
			AAdd(aVetSE1, {"E1_TIPO",		SE1->E1_TIPO,		Nil})
			AAdd(aVetSE1, {"E1_CLIENTE",	SE1->E1_CLIENTE,	Nil})
			AAdd(aVetSE1, {"E1_LOJA",		SE1->E1_LOJA,		Nil})

            If !EMPTY(SE1->E1_PORTADO) .AND. !EMPTY(SE1->E1_AGEDEP) .AND. !EMPTY(SE1->E1_CONTA)
                aAdd(aVetSE1, {"CBCOAUTO"   ,SE1->E1_PORTADO  ,Nil})
                aAdd(aVetSE1, {"CAGEAUTO"   ,SE1->E1_AGEDEP   ,Nil})
                aAdd(aVetSE1, {"CCTAAUTO"   ,SE1->E1_CONTA    ,Nil})
            EndIf

            lMsErroAuto		:= .F.
            lMSHelpAuto    	:= .T.
			
			aVetSE1 := FwVetByDic(aVetSE1, "SE1")

			//Apenas mudar filial caso a filial atual for diferente da filial do t?tulo

			cFilTmp := GetFil(SE1->E1_FILIAL)
			If cFilAnt <> cFilTmp
				cFilAnt := cFilTmp
			Endif
			/*
			If (cFilAux := GetFil(SE1->E1_FILIAL)) != cFilAnt
				cUserBkp := __cUserId
				RpcSetEnv(cEmpAnt, cFilAux, __cUserId,, cModulo, FunName())
				__cUserId := cUserBkp
			EndIf
			*/
			MsExecAuto({|campos, operacao| FINA040(campos, operacao)}, aVetSE1, 4)

			If lMsErroAuto
				MostraErro()
			Else
				nAlterados++
				If ! ( cAlter==5 .AND. Empty(cCarteira))	// 000651

					cQuery  := "SELECT A6_COD, A6_AGENCIA, A6_NUMCON, A6_DVCTA, Z08_CONVEN, Z08_TPPAG, EE_SUBCTA "
					cQuery  += "FROM "+RetSqlName('SE1')+" SE1 "
					cQuery  += "INNER JOIN "+RetSqlName('Z08')+" Z08 ON Z08_FILIAL='"+xFilial("Z08")+"' " 
					cQuery  += "AND Z08_EMP=E1_FILIAL AND Z08_TPPAGD=E1_XCONVEN "
					cQuery  += "AND Z08.D_E_L_E_T_='' "
					cQuery	+= "INNER JOIN "+RetSqlName('SA6')+" SA6 ON A6_FILIAL='"+xFilial("SA6")+"' AND A6_COD=Z08_BCO AND A6_XBCOEM=Z08_BCOEMP AND SA6.D_E_L_E_T_='' "
					cQuery	+= "INNER JOIN "+RetSqlName('SEE')+" EE ON EE_FILIAL='"+xFilial("SEE")+"' AND EE_CODIGO = A6_COD AND EE_AGENCIA = A6_AGENCIA AND EE_CONTA = A6_NUMCON AND EE.D_E_L_E_T_ = '' "
					cQuery	+= "WHERE SE1.R_E_C_N_O_="+Str((cAliasTemp)->E1_REC_WT)
					cQuery  += " AND ROWNUM = 1 "
					cQuery	:= ChangeQuery( cQuery )
					dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAliasT2,.T.,.F.)
					SE1->(DbGoTo( (cAliasTemp)->E1_REC_WT))

					If (cAliasT2)->A6_COD<>''

						RecLock("SE1")
						SE1->E1_XBANCO	:= (cAliasT2)->A6_COD
						SE1->E1_XAGENCI	:= (cAliasT2)->A6_AGENCIA
						SE1->E1_XNUMCON	:= (cAliasT2)->A6_NUMCON
						SE1->E1_XDVCTA	:= (cAliasT2)->A6_DVCTA
						SE1->E1_XCARCOB	:= (cAliasT2)->Z08_CONVEN
						SE1->E1_XSUBCON := (cAliasT2)->EE_SUBCTA
						SE1->E1_XCONDPA := (cAliasT2)->Z08_TPPAG
						MsUnLock()
					EndIf
					(cAliasT2)->(DbCloseArea())
				Endif
				lMsErroAuto := .F.
			EndIf
		EndIF
		// Chamado 001053: grava ou limpa só o campo E1_XCHVCMP, com revalidação e auditoria (ID64MIT - U_ID64CHA)
		If lChave
			aChvRet := U_ID64CHA((cAliasTemp)->E1_REC_WT, cChvCmp, lLimpChv, "EVSCAMPO")
			If aChvRet[1]
				nChvAlt++
			Else
				cLogChv += "Chave de Compensação não alterada - " + aChvRet[2] + chr(13) + chr(10)
			EndIf
		EndIf
		FwFreeArray(aVetSE1)
		(cAliasTemp)->( DbSkip() )
		IncProc()
	Enddo
	cFilAnt := cFil1
	If lLockChv
		UnLockByName("F0121201", .T., .F.)
	EndIf
/*
	If cFilAnt != cFil1
		cUserBkp := __cUserId
		RPCSetEnv(cEmpAnt, cFilAux, __cUserId,, cModulo, FunName())
		__cUserId := cUserBkp
	EndIf
*/
	If lChave .And. (nChvAlt > 0 .Or. !Empty(cLogChv))
		// Chamado 001053: resumo com a Chave de Compensação (a chave não passa pela FINA040)
	    cLogEnd := "Foram alterados "+Alltrim(str(nAlterados))+" registros. "+chr(13)+chr(10)+;
		           "Chave de Compensação " + Iif(lLimpChv, "limpa", "gravada") + " em " + Alltrim(str(nChvAlt)) + " titulo(s)." + chr(13)+chr(10)+;
		           "Os registros abaixo tiveram alertas:"+chr(13)+chr(10) +;
		           "=========================================="+chr(13)+chr(10) + cLogEnd + cLogRes + cLogChv
		EVSLog( cLogEnd )
	ElseIf nAlterados > 0
	    cLogEnd := "Foram alterados "+Alltrim(str(nAlterados))+" registros. "+chr(13)+chr(10)+;
		           "Os registros abaixo tiveram alertas:"+chr(13)+chr(10) +;
		           "=========================================="+chr(13)+chr(10) + cLogEnd + cLogRes

		If !Empty(cLogEnd)
			EVSLog( cLogEnd )
		Else	
			FwAlertSuccess("Alteracao em massa concluida com sucesso!", "TOTVS")
		EndIf
	ElseIf !Empty(cLogRes)	// Chamado 001053 v2: so residuos, sem a chave - nada alterado, com o motivo
		EVSLog( "Nenhum registro foi alterado."+chr(13)+chr(10)+cLogRes )
	Else
		FwAlertInfo("Nenhum registro foi alterado.", "TOTVS")
	EndIf

Return()


/*/{Protheus.doc} C68ShLog
Exibe uma janela de log em texto na tela de forma amigável.
@type   Function
@author Wanderley M Silva
@since  13/10/2026
@param  cLogText, Caractere, Texto completo do log a ser exibido
/*/
Static Function EVSLog(cLogText)
    Local oDlgLog
    Local oMemo
	//Local oFont

    Default cLogText := ""

    If Empty(cLogText)
        cLogText := "Nenhum log registrado para exibição."
    EndIf

	//Define Font oFont Name "Mono AS" Size 5, 12

	Define MsDialog oDlgLog Title "Atualizacao concluida." From 3, 0 to 340, 417 Pixel

	@ 5, 5 Get oMemo Var cLogText Memo Size 200, 145 Of oDlgLog Pixel
	oMemo:bRClicked := { || AllwaysTrue() }
	//oMemo:oFont     := oFont

	Define SButton From 153, 175 Type  1 Action oDlgLog:End() Enable Of oDlgLog Pixel // Apaga
	
	Activate MsDialog oDlgLog Center

Return Nil


/*/{Protheus.doc} RBLCLICK
Double Click
@type function
@version  12.1.2210
@author Odair Junior
@since 09/04/2024
/*/
Static Function RBLCLICK(oMark)
	Local aArea := (cAliasTemp)->(GetArea())

	lRet := .T.

	If ( !oMark:IsMark() )
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E1_OK := oMark:Mark()
		(oMark:Alias())->(MsUnLock())
		++nQtTotal
		nVlTotal += (oMark:Alias())->E1_VALOR
	Else
		RecLock(oMark:Alias(),.F.)
		(oMark:Alias())->E1_OK  := ""
		(oMark:Alias())->(MsUnLock())
		--nQtTotal
		nVlTotal -= (oMark:Alias())->E1_VALOR
	EndIf

	If oMark <> nil
		oMark:Refresh()
	Endif
	If oPanelDown <> nil
		oPanelDown:Refresh()
	Endif

	If oMark <> nil
		oMark:Refresh()
	Endif
	If oPanelDown <> nil
		oPanelDown:Refresh()
	Endif

	RestArea(aArea)

Return .T.


/*/{Protheus.doc} GetFil
(long_description)
@type  Static Function
@author user
@update Rafael Riego, uso de query com bind para melhor performance
@since 08/07/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
Static Function GetFil(cFili)

	Local cAux		:= ""
	Local cQuery	:= ""
	Local cAliasQry := GetNextAlias()

	cQuery := " SELECT M0_CODFIL"
	cQuery += " FROM SYS_COMPANY "
	cQuery += " WHERE 1 = 1 "
	cQuery +=   " AND D_E_L_E_T_ = ? "
	cQuery +=   " AND ROWNUM < 2 "
	cQuery +=   " AND M0_CODFIL LIKE ? "

	cQuery := ChangeQuery( cQuery )

	DbUseArea(.T., "TOPCONN", TCGenQry2(,, cQuery, {" ", Alltrim(cFili) + "%"}), cAliasQry)

	DbSelectArea(cAliasQry)
	(cAliasQry)->(DbGoTop())

	If (cAliasQry)->(!EoF() )
		cAux := (cAliasQry)->M0_CODFIL
	EndIf

	(cAliasQry)->(DbCloseArea())

Return cAux

/*
{Protheus.doc} u_EvsRetSql
Elabora o filtro "WHERE" em formato SQL, para as rotinas EVSCAMPO, EVSPRORR, EVSPORTT.
Elabora o filtro de acordo com as letras
@type  User Function
@update Renato B
@since 27/08/2025
@param
	BLOQUEIO 	|BLOQU
	DESBLOQUEIO |DESBL	
	ALT.CAMPOS	|ALTCP
	ALT.VENCTO	|ALTVE
	ALT.DAD.BANC|ALTBC
@example
(examples)
*/
User Function EvsRetSql( cQualFilt)
	Local cQryWhere	:=	""

	If ! Empty( cCodFil2 )
		cQryWhere += " E2_FILIAL BETWEEN'"+cCodFil1+"'  And '"+cCodFil2+"' AND "  				+CRLF
	Endif
	cQryWhere += " SE2.D_E_L_E_T_ =''"                               							+CRLF
	cQryWhere += " AND E2_BAIXA='' "                                     						+CRLF
	cQryWhere += " AND E2_NUMBOR='' "                                     					    +CRLF
	cQryWhere += " AND E2_FATURA='' "                                     						+CRLF
	cQryWhere += " AND E2_DTBORDE='' "                                     						+CRLF

	If ! Empty( cCliFor2 )
		cQryWhere += " AND E2_FORNECE BETWEEN'"+cCliFor1+"'  And '"+cCliFor2+"'"  				+CRLF
	Endif
	If ! Empty( cLoja2 )
		cQryWhere += " AND E2_LOJA BETWEEN   '"+cLoja1+"'    And '"+cLoja2+"'"   				+CRLF
	Endif
	If ! Empty( cNumDoc2 )
		cQryWhere += " AND E2_NUM BETWEEN    '"+cNumDoc1+"' And '"+cNumDoc2+"'" 				+CRLF
	Endif
	If ! Empty( dDtDigt2 )
		cQryWhere += " AND E2_EMISSAO BETWEEN    '"+DTOS(dDtDigt1)+"' And '"+DTOS(dDtDigt2)+"'"	+CRLF
	Endif
	If ! Empty( dDVenc2 )
		cQryWhere += " AND E2_VENCTO BETWEEN '"+DTOS(dDVenc1)+"' And '"+DTOS(dDVenc2)+"'" 		+CRLF
	Endif
	If ! Empty( cTpCaoa2 )
		cQryWhere += " AND E2_XTPSAP BETWEEN'"+cTpCaoa1+"'  And '"+cTpCaoa2+"'"  				+CRLF
	Endif
	// Patini - 19/01/2026 - Filtro de natureza para filtro avancado
	If ! Empty( cNatFilt2 )
		cQryWhere += " AND E2_NATUREZ BETWEEN'"+cNatFilt1+"'  And '"+cNatFilt2+"'"  			+CRLF
	Endif
	// Patini - 19/01/2026 - Filtro de natureza CAOA para filtro avancado
	If ! Empty( cNatCAOA2 )
		cQryWhere += " AND E2_XTNATUR BETWEEN'"+cNatCAOA1+"'  And '"+cNatCAOA2+"'"  			+CRLF
	Endif
	cQryWhere += " AND E2_SALDO > 0"                                     						+CRLF

// FILTRO ESPECIFIDO DA ROTINA , APENAS BLOQUEIO OU DESBLOQUEIO
	If cQualFilt $	"BLOQU|DESBL"
		If ! Empty( cOrigemE2)
			cQryWhere += " AND E2_ORIGEM IN "+FormatIn(cOrigemE2, ";")							+CRLF
		Endif
		If ! Empty( cE2BlockP)
			cQryWhere += " AND E2_XBLOCKP IN "+FormatIn(cE2BlockP, ";")							+CRLF
		Endif
	ElseIf cQualFilt $ "NATUR"
		cQryWhere += " AND NOT E2_XBLOCKP IN ('W','A')"											+CRLF
	ElseIf cQualFilt $ "ALTBC"
		cQryWhere += " AND NOT E2_XBLOCKP IN ('A','B','C','F','W')"								+CRLF
	ElseIf cQualFilt $ "ALTCP"
		cQryWhere += " AND NOT E2_XBLOCKP IN ('B','C','F','W')"									+CRLF
	Endif

Return cQryWhere


/*
{Protheus.doc} SelOrigem
Parambox com as op??es de origens, quando for Bloqueio
@type  User Function
@update Renato B
@since 28/08/2025
@param
@example
(examples)
*/
Static Function SelOrigem( lAcessFis)
	Local aParambox	:= {}
	Local aOrig
	Local aE2blockpg:= {}
	Local aRet		:= {}
	Local cRet		:=	""
	local cTTmp		:= 'TODOS|COCKPIT'
	Local cRetFim	:=	""
	Local nE2Origem := TamSx3('E2_ORIGEM')[1]
	Local aRetFim	:= {}

	aOrig		:= {'TODOS','AUTOWARE','DEALERNET'}
	If ! lAcessFis
		AADD( aOrig, 'FV60(FINA050)')
		AADD( aOrig, 'COCKPIT')
		AADD( aOrig, 'DOC.ENTRADA')
	Endif
	//                  ESCOLHA      DESBLOQ	BLOQ
	//									" "			"B"
	AADD( aE2blockpg, {'TODOS'		,"A;B;C;F"	," ;C;F;A"} )	// 000669 - Letra "A" em alguns filtros
	AADD( aE2blockpg, {'FINA050'	,"B;C"		," ;C"} )
	AADD( aE2blockpg, {'MATA100'	,"B;C"		," ;C"} )
	AADD( aE2blockpg, {'COCKPIT'	,"C"		,"C"} )
	AADD( aE2blockpg, {'AUTOWARE'	,"A;B;F"	," ;C;F;A"} )
	AADD( aE2blockpg, {'DEALERNE'	,"A;F"		," ;C;F;A"} )

	AAdd(aParamBox,{2,"Origem:"	, 1                   , aOrig                  , 070	, ,  .T.	})
	aAdd(aParambox,{6,"Local do Arquivo",GetTempPatch() + Space(150),"","","",85,.T.,"Todos os arquivos (*.csv) |*.csv",GetTempPath()})

	IF ParamBox(aParambox, "Informações"	, @aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .F. /*lUserSave*/)

		IF VALTYPE(MV_PAR01) == 'C'
			cRet := MV_PAR01
		Else
			cRet := aOrig[MV_PAR01]
		Endif
		cRet  := ALLTRIM( cRet)

		If ! cRet $ cTTmp
			If cRet == "FV60(FINA050)"
				cRet  := "FINA050"
			ElseIf cRet == "DOC.ENTRADA"
				cRet  := "MATA100"
			Else
				cRet  := Left( cRet , nE2Origem)
			Endif
			cRetFim := IIf("DEALERNE" $ cRet,"CTPAGP20", cRet) //PCCRFO - 18/09/2026 - ID 006	
		Endif
		cDirCsvLog := alltrim(MV_PAR02)

		//				{E2_ORIGEM	,E2_XBLOCKPG, cBloque
		If lAcessFis	//FISCAL
			aRetFim :=	{ cRetFim	,"A"		, "F"}
		Else
			_nPosSel   := Ascan(aE2blockpg,{|x| Alltrim(x[1]) == cRet   })
			If cAlter	==	2	//Bloqueio
				aRetFim :=	{ cRetFim	,aE2blockpg[_nPosSel,3]		, "B"}
			ElseIf cAlter	==	3 	 //Desbloqueio
				aRetFim :=	{ cRetFim	,aE2blockpg[_nPosSel,2]		, " "}
			Endif
		Endif
	Endif

Return aRetFim


/*
{Protheus.doc} EvsRSqlPE
Retorna o filtro para os Pontos de Entrada, nos formatos SQL ou Advpl ; ou retornar "SIM"
@type  User Function
@update Renato B
@since 28/08/2025
@param	cTpRet := 1 (sql) 2 (advpl)
*/

User Function EvsRSqlPE(nTpRet)
	Local cRet		:= ""

	If IsInCallStack("FINA240") .OR. IsInCallStack("FINA290") .OR. IsInCallStack("FINA390")
		cRet += " AND E2_XBLOCKP = ' ' "
	Endif
	// Ajuste Se necess?rio
	cNomFunc := ALLTRIM( FUNNAME())
	If cNomFunc $ "FINA240|FINA080|FINA390"
		cRet := ALLTRIM(cRet)
		If Left( cRet,4)=="AND "
			cRet := SUBSTR(cRet, 5)
		EndIf
	ElseIf cNomFunc == "FINA340"
		cRet := STRTRAN( cRet, "E2_", "SE2.E2_" )
	EndIf
	If nTpRet == 2
		cRet := STRTRAN( cRet, " AND ", " .AND. " )
		cRet := STRTRAN( cRet, " OR ", " .OR. " )
	Endif

//	MsgAlert( cRet,"APOIO, SER? REMOVIDO")
Return cRet

//---------------------------------------------------------------------
/*/{Protheus.doc} FMarkAll
Inverte a indicacao de selecao de todos registros do Browse.
@Param		oMark	->	Objeto contendo campo de sele??o
@Return	Nil
/*/
//---------------------------------------------------------------------
Static Function FMarkAll( oTmpMark, cMark, cAlias, _cCpo_Ok, _cCpo_Vlr)

	//PCCRFO - 04/03/2026 - Melhoria na performance da Marcacao dos Registros e Sumarizacao dos Totais
	TcSqlExec("UPDATE " + oTempTable:GetRealName() + " SET " + _cCpo_Ok + " = CASE WHEN " + _cCpo_Ok + " = '  ' THEN '" + cMark + "' ELSE '  ' END")

	nQtTotal := MpSysExecScalar("SELECT COUNT("+_cCpo_Ok+") NQTDREG FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND "+_cCpo_Ok+" = ?", "NQTDREG",{' ',cMark})
	nVlTotal := MpSysExecScalar("SELECT SUM ("+_cCpo_Vlr+") NTOTVAL FROM " + oTempTable:GetRealName() + " WHERE D_E_L_E_T_ = ? AND "+_cCpo_Ok+" = ?", "NTOTVAL",{' ',cMark})

	oVarQtdT:Refresh(.t.)
	oVlTotal:Refresh(.t.)

	If oTmpMark <> nil
		oTmpMark:Refresh(.t.)
	Endif

Return()


Static Function fGeraLog(cTxtLog)

	Local cCaminho
	Local cArquivo
	Local cNomeArq	:= "log_naturezaCAOA_"
	// Pega o caminho que ira cirar o arquivio
	cCaminho := fPegaDir()

	// Cria o arquivo
	cArquivo := FCREATE(cCaminho + "\" + cNomeArq + dToS(Date()) + "_" + StrTran(Time(), ':', '-') + ".txt")

	// Abre o arquivo
	nHandle := fopen(cCaminho + "\" + cNomeArq + dToS(Date()) + "_" + StrTran(Time(), ':', '-') + ".txt" , FO_READWRITE + FO_SHARED )

	If cArquivo == -1

		MsgStop('Erro de abertura : FERROR '+str(ferror(),4))

	Else

		FSeek(cArquivo, 0, FS_END)  // Posiciona no fim do arquivo
		FWrite(cArquivo, cTxtLog)   // Insere texto no arquivo
		fclose(cArquivo)            // Fecha arquivo

	Endif

Return

Static Function fPegaDir()

	Local cPasta := ""
	Local cDirIni := GetTempPath()
	Local cTipArq := ""
	Local cTitulo := "Selecione a Pasta para Salvar o LOG"
	Local lSalvar := .F.


	/* ---------------------------- DIRETORIO SALVAR ---------------------------- */

	//Se não estiver sendo executado via job
	If ! IsBlind()

		//Chama a fun??o para buscar arquivos
		cPasta := tFileDialog(;
			cTipArq,;                  // Filtragem de tipos de arquivos que ser?o selecionados
		cTitulo,;                  // T?tulo da Janela para sele??o dos arquivos
		,;                         // Compatibilidade
		cDirIni,;                  // Diret?rio inicial da busca de arquivos
		lSalvar,;                  // Se for .T., ser? uma Save Dialog, senão ser? Open Dialog
		GETF_RETDIRECTORY;         // Se não passar par?metro, ir? pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT ser? poss?vel pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY ser? poss?vel selecionar o diret?rio
		)

	EndIf

Return(cPasta)


/*/{Protheus.doc} EvsVerTit
Verifica se o registro posicionado na SE2, est? apto a movimentação
Objetifo dessa fun??o ? manter as fun??es j? desenvolvidas
@Param		_cfiltro	->	filtro retornado por u_EvsRSqlPE
@Return	logical
/*/
User Function EvsVerTit( _cFiltro)
	Local lResul
	Local aArea 	:= GetArea()
	Local cAlias 	:= getNextAlias()
	Local _cQry

	_cQry := "SELECT SE2.R_E_C_N_O_ SE2RECNO "
	_cQry += " FROM "+RetSqlName("SE2")+" SE2"
	_cQry += " WHERE "
	_cQry += " SE2.D_E_L_E_T_ = ' ' "
	_cQry += " AND SE2.R_E_C_N_O_ = "+alltrim(str(SE2->(RECNO())))
	_cQry += _cFiltro
	_cQry := ChangeQuery(_cQry)

	dbUseArea(.T., "TOPCONN", TCGenQry(,,_cQry), cAlias, .F., .T.)
	(cAlias)->(DbGoTop())
	lResul := !(cAlias)->(EOF())
	(cAlias)->(dbCloseArea())
	RestArea(aArea)

	If ! lResul
		Msgalert( "Não pode ser compensado devido bloqueios !")
	Endif
Return lResul


/*/{Protheus.doc} DesbloqFis
Executa Desbloqueio pela ?rea fiscal
@type function
@author Renato
/*/
User Function DesbloqFis()

	u_EvsCampo(3, .T.)

Return Nil


/*/{Protheus.doc} Verifica_Grupo
Verifica se os grupos do usuario corrente est?o nos grupos do parametro informado
@type function
@author Renato
/*/
Static Function Verifica_Grupo( _aGrp, _cGrp)
	Local _lRet	:= .F.
	Local nCtt

	For nCtt := 1 to Len( _aGrp)
		If _aGrp[ nCtt] $ _cGrp
			_lRet	:= .T.
			Exit
		EndIf
	Next
Return _lRet


/*
{Protheus.doc} SelPasta
Parambox para informar apenas a pasta do log
@type  User Function
@update Renato B
@since 23/10/2025
@param
@example
(examples)
*/
Static Function SelPasta()
	Local aParambox	:= {}
	Local aRet		:= {}

	aAdd(aParambox,{6,"Local do Arquivo",GetTempPatch() + Space(150),"","","",85,.T.,"Todos os arquivos (*.csv) |*.csv",GetTempPath()})
	IF ParamBox(aParambox, "Informações"	, @aRet, , , .T. /*lCentered*/, 0, 0, , , .T. /*lCanSave*/, .F. /*lUserSave*/)

		cDirCsvLog := alltrim(MV_PAR01)
	Endif

Return Nil

User Function EVSShowUsr(lAprFis, lAprFin, cMsgTmp)

	Local	cGrpFis := SuperGetMV("CA_BDFISCA", .F., "000000")	// "0000001/000002"
	Local	cGrpFin := SuperGetMV("CA_BDFINAN", .F., "000000")
	Local	cCodUsr := RetCodUsr()	//002481
	Local	cNomUsr := UsrRetName(cCodUsr)	//totvs.bandeira
	Local	aGrupos := UsrRetGrp(cNomUsr, cCodUsr)	// 0000008,0000001
	Local cMsgT

	lAprFis	:= Verifica_Grupo(aGrupos, cGrpFis)
	lAprFin	:= Verifica_Grupo(aGrupos, cGrpFin)
	cMsgT := "SOU USUARIO : "
	cMsgT += iIf(lAprFis,"FISCAL","")
	cMsgT += iIf(! Empty(cMsgT)," | ","")
	cMsgT += iIF(lAprFin,"FINANCEIRO","")
	cMsgT += Iif(! lAprFin .and. ! lAprFis, "OUTROS","")
	If ! cMsgTmp == Nil
		cMsgTmp	:=	cMsgT	//Atribui na variavel de referencia
	Else
		MsgAlert( cMsgT+CRLF, "ORIENTAÇÃO AO USUÁRIO")
	Endif

Return Nil
