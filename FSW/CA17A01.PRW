#Include "Protheus.ch"
#Include "TOPCONN.CH"
#Include "FWMVCDef.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} CA17A01
Função para tratamento de repatriação de valores na rotina de PO
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@return Nil
/*/
//-------------------------------------------------------------------
User Function CA17A01(cType)
	Local aArea     := GetArea()
	Local cPO       := SW2->W2_PO_NUM // LJCE-20-3803
	Local cFornece  := SW2->W2_FORN
	Local cLoja     := SW2->W2_FORLOJ
	Local cMoeda    := SW2->W2_MOEDA
	Local nValorTot := SW2->W2_FOB_TOT
	Local cProforma := SW2->W2_NR_PRO
	Local cTitulo   := "Repatriação - PO: " + cPO
	Local oDlg, oPanel, oSay1, oSay2, oSay3, oSay4, oSay5, oSay6, oSay7, oSay8, oSay9, oSay10, oSay11, oSay12
	Local oGetVal, oGetIOF, oGetTarifa, oGetTotal, oGetObs
	Local oGetContaDeb, oGetContaCred, oGetNatureza, oGetVencto, oGetMoeda, oGetTipoSAP
	Local nValor    := 0
	Local nIOF      := 0
	Local nTarifa   := 0
	Local nTotal    := 0
	Local cObs      := Space(100)
	Local cContaDeb := PADR('5101',10)
	Local cContaCred:= Space(20) //1120101013
	Local cNatureza := Space(10)
	Local dVencto   := dDataBase + 30
	Local nMoeda    := 1
	Local cTipoSAP  :=  PADR('NC',5)
	Local oListBox
	Local aListBox  := {}
	Local aContratos:= {}
	Local cContaCtb := SuperGetMV("MV_XCTAREP", .F., "")
	Local cTES      := SuperGetMV("MV_XTESREP", .F., "")
	Local nAlqIof := SuperGetMV("MV_XIOFREP", .F., 0.38)
	Local lContinua := .T.
	Local aAreaSE1 := SE1->(GetArea())
	Local cTxtAux:= 'repatriação'


	Default cType:= ''

	If cType == 'REP'
		cTxtAux:= 'repatriação'
	Elseif cType == 'REEMBOLSO'
		cTxtAux:= 'reembolso'
	Elseif cType == 'IOF'
		cTxtAux:= 'repatriação do IOF'
	Elseif cType == 'TAX'
		cTxtAux:= 'repatriação das taxas'
	Endif
	// Verifica se a PO está apta para repatriação
	If Empty(cPO)
		MsgStop("Selecione uma PO para realizar a operação de "+cTxtAux+".", "Atenção")
		FWRestArea(aArea)
		FWRestArea(aAreaSE1)
		Return
	EndIf

//W2_NR_PRO - SE ESTE CAMPO ESTIVER EM BRANCO, NAO HA NECESSIDADE DE REPATRIAR POIS NAO FOI PAGO ANTECIPADO
	If Empty(cProforma)
		MsgStop("PO sem pagamento antecipado não realiza "+cTxtAux+".", "Atenção")
		FWRestArea(aArea)
		FWRestArea(aAreaSE1)		
		Return
	Endif

	// Busca contratos de câmbio relacionados Ã  PO
	aContratos := BuscaContratos(cPO,cProforma)

	If Len(aContratos) == 0
		MsgStop("Não foram encontrados contratos de câmbio para esta PO.", "Atenção")
		FWRestArea(aArea)
		FWRestArea(aAreaSE1)		
		Return
	EndIf

	// Monta array para o ListBox
	aListBox := MontaListBox(aContratos)

	// Cria a tela de repatriação
	DEFINE MSDIALOG oDlg TITLE cTitulo FROM 000, 000 TO 750, 800 COLORS 0, 16777215 PIXEL

	// Painel principal
	@ 000, 000 MSPANEL oPanel OF oDlg SIZE 400, 250 COLOR CLR_WHITE RAISED
	oPanel:Align := CONTROL_ALIGN_ALLCLIENT

	// Labels e Gets
	@ 010, 010 SAY oSay1 PROMPT "PO: " + cPO SIZE 150, 007 OF oPanel PIXEL
	@ 020, 010 SAY oSay2 PROMPT "Fornecedor: " + cFornece + "/" + cLoja SIZE 150, 007 OF oPanel PIXEL
	@ 030, 010 SAY oSay3 PROMPT "Moeda: " + cMoeda SIZE 150, 007 OF oPanel PIXEL
	@ 040, 010 SAY oSay4 PROMPT "Valor Total: " + Transform(nValorTot, "@E 999,999,999.99") SIZE 150, 007 OF oPanel PIXEL

	@ 060, 010 SAY oSay5 PROMPT "Contratos de Câmbio:" SIZE 150, 007 OF oPanel PIXEL

	// ListBox com os contratos
	@ 070, 010 LISTBOX oListBox FIELDS HEADER "Contrato", "Data", "Valor Total", "Saldo" SIZE 380, 100 OF oPanel PIXEL
	oListBox:SetArray(aListBox)
	oListBox:bLine := {|| {aListBox[oListBox:nAt,1], aListBox[oListBox:nAt,2], aListBox[oListBox:nAt,3], aListBox[oListBox:nAt,4]}}

	If cType == 'REP'
		@ 180, 010 SAY oSay5 PROMPT "Valor a Repatriar:" SIZE 080, 007 OF oPanel PIXEL
		@ 180, 100 MSGET oGetVal VAR nValor PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaValor(nValor, @nIOF, @nTotal, oGetIOF, oGetTotal)
	Elseif cType == 'REEMBOLSO'
		@ 180, 010 SAY oSay5 PROMPT "Valor a Reembolsar:" SIZE 080, 007 OF oPanel PIXEL
		@ 180, 100 MSGET oGetVal VAR nValor PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaValor(nValor, @nIOF, @nTotal, oGetIOF, oGetTotal)
	Elseif cType == 'IOF'
		@ 180, 010 SAY oSay6 PROMPT "IOF ("+cValToChar(nAlqIof)+"%)" SIZE 080, 007 OF oPanel PIXEL
		@ 180, 100 MSGET oGetIOF VAR nValor PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaValor(nValor, @nIOF, @nTotal, oGetIOF, oGetTotal)
	Elseif cType == 'TAX'
		@ 180, 010 SAY oSay7 PROMPT "Tarifas:" SIZE 080, 007 OF oPanel PIXEL
		@ 180, 100 MSGET oGetTarifa VAR nValor PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaValor(nValor, nValor, nIOF, @nTotal, oGetTotal)
	Endif

	@ 195, 010 SAY oSay8 PROMPT "Total:" SIZE 080, 007 OF oPanel PIXEL
	@ 195, 100 MSGET oGetTotal VAR nTotal PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL WHEN .F.

	// Novos campos solicitados
	@ 210, 010 SAY oSay9 PROMPT "Conta Débito:" SIZE 080, 007 OF oPanel PIXEL
	@ 210, 100 MSGET oGetContaDeb VAR cContaDeb SIZE 080, 010 OF oPanel PIXEL

	@ 225, 010 SAY oSay10 PROMPT "Conta Crédito:" SIZE 080, 007 OF oPanel PIXEL
	@ 225, 100 MSGET oGetContaCred VAR cContaCred SIZE 080, 010 OF oPanel PIXEL F3 "CT1"

	@ 240, 010 SAY oSay11 PROMPT "Natureza:" SIZE 080, 007 OF oPanel PIXEL
	@ 240, 100 MSGET oGetNatureza VAR cNatureza SIZE 080, 010 OF oPanel PIXEL F3 "SED"

	@ 255, 010 SAY oSay12 PROMPT "Vencimento:" SIZE 080, 007 OF oPanel PIXEL
	@ 255, 100 MSGET oGetVencto VAR dVencto SIZE 080, 010 OF oPanel PIXEL

	@ 270, 010 SAY oSay13 PROMPT "Moeda:" SIZE 080, 007 OF oPanel PIXEL
	@ 270, 100 MSGET oGetMoeda VAR nMoeda PICTURE "9" SIZE 080, 010 OF oPanel PIXEL

	@ 285, 010 SAY oSay14 PROMPT "Tipo SAP:" SIZE 080, 007 OF oPanel PIXEL
	@ 285, 100 MSGET oGetTipoSAP VAR cTipoSAP SIZE 080, 010 OF oPanel PIXEL F3 "ZE8"

	@ 300, 010 SAY oSay15 PROMPT "Observação:" SIZE 080, 007 OF oPanel PIXEL
	@ 300, 100 MSGET oGetObs VAR cObs SIZE 290, 010 OF oPanel PIXEL

	// Botões
	DEFINE SBUTTON FROM 315, 290 TYPE 1 ACTION (lContinua := .T., oDlg:End()) ENABLE OF oPanel
	DEFINE SBUTTON FROM 315, 320 TYPE 2 ACTION (lContinua := .F., oDlg:End()) ENABLE OF oPanel

	ACTIVATE MSDIALOG oDlg CENTERED

	// Se confirmou, processa a repatriação
	If lContinua .And. nValor > 0
		If MsgYesNo("Confirma a operação de "+cTxtAux+" no valor de " + Transform(nValor, "@E 999,999,999.99") + "?", "Confirmação")
			ProcessaRepatriacao(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContratos, cContaCtb, cTES, cContaDeb, cContaCred, cNatureza, dVencto, nMoeda, cTipoSAP, cType)
		EndIf
	EndIf

	FWRestArea(aArea)
	FWRestArea(aAreaSE1)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} ValidaValor
Função para validar o valor informado e calcular o IOF
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param nValor, Numeric, Valor a repatriar
@param nIOF, Numeric, Valor do IOF (referÃªncia)
@param nTotal, Numeric, Valor total (referÃªncia)
@param oGetIOF, Object, Objeto do campo IOF
@param oGetTotal, Object, Objeto do campo Total
@return lRet, Logical, Retorna se o valor é válido
/*/
//-------------------------------------------------------------------
Static Function ValidaValor(nValor, nIOF, nTotal, oGetIOF, oGetTotal)
	Local lRet := .T.
	//Local nAlqIof := SuperGetMV("MV_XIOFREP", .F., 0.38)

	If nValor <= 0
		MsgStop("O valor deve ser maior que zero.", "Atenção")
		lRet := .F.
	EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} ValidaTarifa
Função para validar a tarifa informada e recalcular o total
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param nTarifa, Numeric, Valor da tarifa
@param nValor, Numeric, Valor a repatriar
@param nIOF, Numeric, Valor do IOF
@param nTotal, Numeric, Valor total (referÃªncia)
@param oGetTotal, Object, Objeto do campo Total
@return lRet, Logical, Retorna se a tarifa é válida
/*/
//-------------------------------------------------------------------
Static Function ValidaTarifa(nTarifa, nValor, nIOF, nTotal, oGetTotal)
	Local lRet := .T.

	If nTarifa < 0
		MsgStop("O valor da tarifa não pode ser negativo.", "Atenção")
		lRet := .F.
	EndIf

	// Atualiza o total
	//nTotal := nValor + nIOF + nTarifa

	// Atualiza o objeto na tela
	oGetTotal:Refresh()

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} BuscaContratos
Função para buscar contratos de câmbio relacionados Ã  PO
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cPO, Character, Número da PO
@return aContratos, Array, Array com os contratos encontrados
/*/
//-------------------------------------------------------------------
Static Function BuscaContratos(cPO,cProforma)
	Local aContratos := {}
	Local cQuery     := ""
	Local cAlias     := GetNextAlias()
	Local cEspaceDif := SPACE(AvSx3("WA_HAWB",3)-AvSx3("W2_NR_PRO",3))

	Default cProforma:= ''
	Default cPO:= ''

	//ATUALIZACOES > FINANACEIRO > CONTROLE CAMBIO
	//W2_NR_PRO VAI LINKAR COM O WA_HAWB

	// Monta a query para buscar os contratos
	cQuery := " SELECT WA_PO_DI, WA_SE_DT, WA_SE_VAL, WA_PGTANT,  WA_SLDANT, R_E_C_N_O_ AS RECNO "
	cQuery += " FROM " + RetSqlName("SWA")
	cQuery += " WHERE WA_FILIAL = '" + xFilial("SWA") + "' "
	cQuery += " AND WA_HAWB = '" + cProforma+cEspaceDif + "' "
	cQuery += " AND D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY WA_SE_DT "

	DbUseArea(.T., "TOPCONN", TcGenQry(,,cQuery), cAlias, .F., .T.)

	While !(cAlias)->(Eof())
		AAdd(aContratos, {;
			(cAlias)->WA_PO_DI,;
			SToD((cAlias)->WA_SE_DT),;
			(cAlias)->WA_PGTANT,;
			(cAlias)->WA_SLDANT,;
			(cAlias)->RECNO;
			})
		(cAlias)->(DbSkip())
	EndDo

	(cAlias)->(DbCloseArea())


Return aContratos

//-------------------------------------------------------------------
/*/{Protheus.doc} MontaListBox
Função para montar o array para o ListBox
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param aContratos, Array, Array com os contratos
@return aListBox, Array, Array formatado para o ListBox
/*/
//-------------------------------------------------------------------
Static Function MontaListBox(aContratos)
	Local aListBox := {}
	Local nI       := 0

	For nI := 1 To Len(aContratos)
		AAdd(aListBox, {;
			aContratos[nI][1],;
			DToC(aContratos[nI][2]),;
			Transform(aContratos[nI][3], "@E 999,999,999.99"),;
			Transform(aContratos[nI][4], "@E 999,999,999.99");
			})
	Next

Return aListBox

//-------------------------------------------------------------------
/*/{Protheus.doc} ProcessaRepatriacao
Função para processar a repatriação
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cPO, Character, Número da PO
@param nValor, Numeric, Valor a repatriar
@param nIOF, Numeric, Valor do IOF
@param nTarifa, Numeric, Valor da tarifa
@param nTotal, Numeric, Valor total
@param cObs, Character, Observação
@param aContrato, Array, Dados do contrato selecionado
@param cContaCtb, Character, Conta contábil para repatriação
@param cTES, Character, TES para movimentação de estoque
@param cContaDeb, Character, Conta débito para o título
@param cContaCred, Character, Conta crédito para o título
@param cNatureza, Character, Natureza para o título
@param dVencto, Date, Data de vencimento real para o título
@param nMoeda, Numeric, Moeda para o título
@param cTipoSAP, Character, Tipo SAP para o título
@return Nil
/*/
//-------------------------------------------------------------------
Static Function ProcessaRepatriacao(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContrato, cContaCtb, cTES, cContaDeb, cContaCred, cNatureza, dVencto, nMoeda, cTipoSAP, cType)
	Local aAreaSE	:= SE1->(FWGetArea())
	Local aCabec    := {}
	Local cPrefixo  := "REP"
	Local cNum      := ''
	Local cParcela  := ""
	Local cTipo     := "NF"
	Local cCliente  := ''//SW2->W2_CLIENTE
	Local cLoja     := ''//SW2->W2_FORLOJ
	Local dEmissao  := dDataBase
	Local cHist     := ""
	Local nRecnoSWA := aContrato[1][5]
	Local lMsErroAuto := .F.

	aCli:= fBuscaCli()
	cCliente:= aCli[1][1] //004403
	cLoja:= aCli[1][2] //01

	If Empty(aCli)
		MsgInfo("Repatriação não realizada!" + CRLF + CRLF +;
			"Não existe um código de cliente cadastrado para o fornecedor da PO: " + SW2->W2_PO_NUM, "Atenção")
		FWRestArea(aAreaSE)			
		Return Nil
	Endif

	cErroRot:= ''

	// Usa a natureza informada ou a padrão se estiver vazia
	If Empty(cNatureza)
		cNatureza := '99999'
	EndIf

	SE1->(dbSeek(xFilial('SE1')))
	DbSelectArea("SA1")

	cNum      := fGetSE1Num('REP',cTipo) //GetSXENum("SE1", "E1_NUM")
	nValorTit := nValor

	If cType == 'REP'
		cHist     := "REPATRIACAO PO: " + Alltrim(cPO) + ""
	Elseif cType == 'REEMBOLSO'
		cHist     := "REEMBOLSO PO: " + Alltrim(cPO) + ""
	Elseif cType == 'IOF'
		cHist     := "REPATRIACAO PO: " + Alltrim(cPO) +  ' - IOF'
	Elseif  cType == 'TAX'
		cHist     := "REPATRIACAO PO: " + Alltrim(cPO) + ' - TARIFAS'
	Endif

	fAtuPerg('01',2)
	fAtuPerg('03',2)

	Pergunte("FIN040",.F.)
	MV_PAR01:= 2
	MV_PAR03:= 2

	// Gera Título a receber no financeiro
	aCabec := {{"E1_PREFIXO", cPrefixo,     Nil},;
		{"E1_NUM"    , cNum,				Nil},;
		{"E1_PARCELA", cParcela,			Nil},;
		{"E1_TIPO"   , cTipo,				Nil},;
		{"E1_XTPSAP" ,  cTipoSAP,			Nil},;
		{"E1_FILIAL" , xFilial("SE1"),		Nil},;
		{"E1_NATUREZ", cNatureza,			Nil},;
		{"E1_CLIENTE", cCliente,			Nil},;
		{"E1_LOJA"   , cLoja,				Nil},;
		{"E1_EMISSAO", dEmissao,			Nil},;
		{"E1_VENCTO" , dVencto,				Nil},;
		{"E1_VENCREA", Datavalida(dVencto),	Nil},;
		{"E1_VALOR"  , nValorTit,			Nil},;
		{"E1_HIST"   , cHist,				Nil},;
		{"E1_MOEDA"  , nMoeda,				Nil}}

	MSExecAuto({|x,y| FINA040(x,y)}, aCabec, 3)

	If lMsErroAuto
		DisarmTransaction()
		MostraErro()
	Else
		// Atualiza o saldo do contrato
		DbSelectArea("SWA")
		SWA->(DbGoTo(nRecnoSWA))
		RecLock("SWA", .F.)
		SWA->WA_SLDANT := SWA->WA_SLDANT - nValor
		SWA->(MsUnlock())

		MsgInfo("Operação realizada com sucesso!" + CRLF + CRLF + "Título gerado: " + cPrefixo + "/" + cNum + "/" + cParcela, "Sucesso")

		//Confirma a numeração
		ConfirmSX8()

	EndIf

	fAtuPerg('01',1)
	fAtuPerg('03',1)


	Pergunte("FIN040",.F.)
	MV_PAR01:= 1
	MV_PAR03:= 1

	FWRestArea(aAreaSE)

Return


/*/{Protheus.doc} CtlErrEx
    Controle de erro
@type       function
@author     Ronaldo Dantas
@since      21/11/2022
@version    1.0
@param      oErroArq, object, Objeto com o erro
@return     Nil
/*/
Static Function CtlErrEx(oErroArq)
	Local nI := 2

	If oErroArq:GenCode > 0
		cErroRot := '(' + Alltrim(Str(oErroArq:GenCode)) + ') : ' + AllTrim(oErroArq:Description) + " | "
	EndIf
	Do While (!Empty(ProcName(ni)))
		cErroRot += Trim(ProcName(ni)) + "(" + Alltrim(Str(ProcLine(ni))) + ") | "
		ni ++
	EndDo
	//Caso for falso positivo desarma transação
	If Intransact()
		cErroRot += "Transacao desarmada | "
		Disarmtransaction()
	EndIf
	BREAK

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} fBuscaCli
Função para buscar o codigo do cliente atravez do fornecedor posicionado da PO
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@return aRet
/*/
//-------------------------------------------------------------------
Static Function fBuscaCli()
	Local aRet:= {}
	Local cQry
	Local cAliasSA1:= GetNextAlias()

	//Faz a query para conseguir o cod. do importador a partir do fornecedor da SW9
	cQry := " SELECT SA1.A1_COD, SA1.A1_LOJA "					+ CRLF
	cQry += "   FROM " + RetSqlName('SW2') + " SW2 " 			+ CRLF
	cQry += "  INNER JOIN " + RetSqlName('SA1') + " SA1 " 		+ CRLF
	cQry += "     ON SA1.A1_XCODIM = SW2.W2_FORN " 				+ CRLF
	cQry += "    AND SA1.A1_XLOJIM = SW2.W2_FORLOJ " 			+ CRLF
	cQry += "    AND SA1.D_E_L_E_T_ = '' " 						+ CRLF
	cQry += "  WHERE SW2.W2_FILIAL = '" + SW2->W2_FILIAL+ "'" 	+ CRLF
	cQry += "    AND SW2.W2_PO_NUM = '" + SW2->W2_PO_NUM + "'"	+ CRLF
	cQry += "    AND SW2.W2_FORN   = '" + SW2->W2_FORN + "'"	+ CRLF
	cQry += "    AND SW2.W2_FORLOJ = '" + SW2->W2_FORLOJ + "'"	+ CRLF
	cQry += "    AND SW2.D_E_L_E_T_ = '' "

	PlsQuery(cQry, cAliasSA1)

	If !(cAliasSA1)->(EoF())
		aAdd(aRet, {(cAliasSA1)->A1_COD,(cAliasSA1)->A1_LOJA})
	Endif

	(cAliasSA1)->(DbCloseArea())

Return aRet

Static Function fAtuPerg(cOrd,nVal)

	Default nVal:= 1
	Default cOrd:= '01'

	dbSelectArea('SX1')
	SX1->(dbSetOrder(1))

	If SX1->(DbSeek(PadR('FIN040', Len(SX1->X1_GRUPO), " ")  + cOrd)) //Mostra Lanc Contab ?
		RecLock('SX1', .F.)
		X1_PRESEL  := nVal
		SX1->(MsUnlock())
	Endif

Return

Static Function fGetSE1Num(cPref, cTipo)

	Local cTab := GetNextAlias()
	Local cQuery:= ''
	Local cRet:= ''

	Default cPref:= ''
	Default cTipo:= ''

	cRet := StrZero(1, TamSX3("E1_NUM")[1])

	cQuery := "SELECT MAX(SE1.E1_NUM) E1_NUM"						+ CRLF
	cQuery += "  FROM " + RetSQLName("SE1") + " SE1"				+ CRLF
	cQuery += " WHERE SE1.E1_FILIAL  = '" + xFilial("SE1") + "'" 	+ CRLF
	cQuery += "	  AND SE1.E1_PREFIXO = '"+cPref+"'"					+ CRLF
	cQuery += "	  AND SE1.E1_TIPO    = '"+cTipo+"'"					+ CRLF
	cQuery += "	  AND SE1.D_E_L_E_T_ = ' '"

	TcQuery cQuery NEW ALIAS ((cTab))

	DbSelectArea((cTab))
	(cTab)->(DbGoTop())

	While ((cTab)->(!Eof()))
		cRet := Soma1((cTab)->E1_NUM)

		DbSelectArea("SE1")
		SE1->(DbSetOrder(1))//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
		While (SE1->(DbSeek(xFilial("SE1") + cPref + cRet)))
			cRet := Soma1(cRet)
		Enddo

		(cTab)->(DbSkip())
	Enddo

	(cTab)->(DbCloseArea())

Return cRet

/*--------------------------------------------------------------------
  Botão: Abrir Contas a Pagar (FINA050) sem ExecAuto
  - Tenta abrir direto no modo Inclusão; se não suportado, abre o browse.
--------------------------------------------------------------------*/
User Function BTFINA50(nOpc)

	Local lOk := .T.
	Local cQuery := ""
	Local cAlias := GetNextAlias()
	Private cBtn := cCadastro

	//VALIDACAO SOMENTE SE FOR IOF | 2 - IOF (UNICO TITULO)
	IF nOpc = 2

		cQuery := " SELECT "
		cQuery += " SE2.R_E_C_N_O_ AS SE2RECNO "
		cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND SE2.D_E_L_E_T_ = ' ' "
		cQuery += " AND SE2.E2_XDSPEIC = '"+Alltrim(Str(EEQ->(RECNO())))+"' "

		TCQUERY cQuery NEW ALIAS (cAlias)

		IF (cAlias)->(!Eof())
			MsgInfo("Titulo ja gerado para este Cambio.", "CAOA - Manutenção de Câmbio Tipo 3/4.")	
			(cAlias)->(DbCloseArea())
			Return lOk
		ENDIF

		(cAlias)->(DbCloseArea())

	ENDIF

	// Evita que a rotina financeira apague a área TMP (padrão do seu AVINT101)
	If Select("TMP") > 0
		TMP->(DbCloseArea())
	EndIf

	BEGIN SEQUENCE
		// Algumas releases aceitam abrir já com a operação INCLUIR
		// sem precisar de aInt (somente UI).
		//FA050Inclu("SE2",Nil,3,)
		FINA050( NIL, NIL , 3 )
	END SEQUENCE

Return lOk

/*--------------------------------------------------------------------
	INCLUSAO PERSONALIZADA - EECAF500 (CAMBIO 3/4)
--------------------------------------------------------------------*/
User Function BTEIC96()

	Local oDlgInc
	Local lOk := .T.
	
	// Cria a tela com os campos solicitados
	DEFINE MSDIALOG oDlgInc TITLE "Tipo de Cambio 3/4 " FROM 000, 000 TO 080, 520 COLORS 0, 16777215 PIXEL

		@ 010, 010 BUTTON "Manual" 			SIZE 040, 012 OF oDlgInc PIXEL ACTION {|| cBtn := "Manual", 			oDlgInc:End() }
		@ 010, 060 BUTTON "Claim" 			SIZE 040, 012 OF oDlgInc PIXEL ACTION {|| cBtn := "Claim", 			oDlgInc:End() }
		@ 010, 110 BUTTON "Garantia" 		SIZE 040, 012 OF oDlgInc PIXEL ACTION {|| cBtn := "Garantia", 		oDlgInc:End() }
		@ 010, 160 BUTTON "Repatriamento" 	SIZE 040, 012 OF oDlgInc PIXEL ACTION {|| cBtn := "Repatriamento", 	oDlgInc:End() }
		@ 010, 210 BUTTON "Reembolso" 		SIZE 040, 012 OF oDlgInc PIXEL ACTION {|| cBtn := "Reembolso", 		oDlgInc:End() }

	ACTIVATE MSDIALOG oDlgInc CENTERED

Return lOk
