#Include "Protheus.ch"
#Include "TOPCONN.CH"
#Include "FWMVCDef.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} CA17A02
Função para tratamento de Reembolso de valores na rotina de PO
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@return Nil
/*/
//-------------------------------------------------------------------
User Function CA17A02()
	Local aArea     := GetArea()
	Local cPO       := SW2->W2_PO_NUM
	Local cFornece  := SW2->W2_FORN
	Local cLoja     := SW2->W2_FORLOJ
	Local cMoeda    := SW2->W2_MOEDA
	Local nValorTot := SW2->W2_FOB_TOT
	Local cProforma := SW2->W2_NR_PRO
	Local cTitulo   := "Reembolso - PO: " + cPO
	//Local aButtons  := {}
	Local oDlg, oPanel, oSay1, oSay2, oSay3, oSay4, oSay5, oSay6, oSay7
	Local oGetVal, oGetIOF, oGetTarifa, oGetTotal, oGetObs
	Local nValor    := 0
	Local nIOF      := 0
	Local nTarifa   := 0
	Local nTotal    := 0
	Local cObs      := Space(100)
	Local oListBox
	Local aListBox  := {}
	Local aContratos:= {}
	Local cContaCtb := SuperGetMV("MV_XCTAREP", .F., "")
	Local cTES      := SuperGetMV("MV_XTESREP", .F., "")
	Local lContinua := .T.

	// Verifica se a PO está apta para Reembolso
	If Empty(cPO)
		MsgStop("Selecione uma PO para realizar o Reembolso.", "Atenção")
		Return
	EndIf
//    W2_NR_PRO - SE ESTE CAMPO ESTIVER EM BRANCO, NAO HA NECESSIDADE DE Reembolsar POIS NAO FOI PAGO ANTECIPADO

	If Empty(cProforma)
		MsgStop("PO sem pagamento antecipado não realiza a Reembolso.", "Atenção")
		Return
	Endif

	// Busca contratos de câmbio relacionados Ã  PO
	aContratos := BuscaContratos(cPO,cProforma)

	If Len(aContratos) == 0
		MsgStop("Não foram encontrados contratos de câmbio para esta PO.", "Atenção")
		Return
	EndIf

	// Monta array para o ListBox
	aListBox := MontaListBox(aContratos)

	// Cria a tela de Reembolso
	DEFINE MSDIALOG oDlg TITLE cTitulo FROM 000, 000 TO 560, 800 COLORS 0, 16777215 PIXEL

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

	@ 180, 010 SAY oSay5 PROMPT "Valor a Reembolsar:" SIZE 080, 007 OF oPanel PIXEL
	@ 180, 100 MSGET oGetVal VAR nValor PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaValor(nValor, @nIOF, @nTotal, oGetIOF, oGetTotal)

	@ 195, 010 SAY oSay6 PROMPT "IOF (0,38%):" SIZE 080, 007 OF oPanel PIXEL
	@ 195, 100 MSGET oGetIOF VAR nIOF PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL WHEN .F.

	@ 210, 010 SAY oSay7 PROMPT "Tarifas:" SIZE 080, 007 OF oPanel PIXEL
	@ 210, 100 MSGET oGetTarifa VAR nTarifa PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL VALID ValidaTarifa(nTarifa, nValor, nIOF, @nTotal, oGetTotal)

	@ 225, 010 SAY oSay7 PROMPT "Total:" SIZE 080, 007 OF oPanel PIXEL
	@ 225, 100 MSGET oGetTotal VAR nTotal PICTURE "@E 999,999,999.99" SIZE 080, 010 OF oPanel PIXEL WHEN .F.

	@ 240, 010 SAY oSay7 PROMPT "Observação:" SIZE 080, 007 OF oPanel PIXEL
	@ 240, 100 MSGET oGetObs VAR cObs SIZE 290, 010 OF oPanel PIXEL

	// BotÃµes
	DEFINE SBUTTON FROM 260, 290 TYPE 1 ACTION (lContinua := .T., oDlg:End()) ENABLE OF oPanel
	DEFINE SBUTTON FROM 260, 320 TYPE 2 ACTION (lContinua := .F., oDlg:End()) ENABLE OF oPanel

	ACTIVATE MSDIALOG oDlg CENTERED

	// Se confirmou, processa a Reembolso
	If lContinua .And. nValor > 0
		If MsgYesNo("Confirma a Reembolso no valor de " + Transform(nValor, "@E 999,999,999.99") + "?", "Confirmação")
			ProcessaRepatriacao(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContratos, cContaCtb, cTES)
		EndIf
	EndIf

	RestArea(aArea)
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} ValidaValor
Função para validar o valor informado e calcular o IOF
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param nValor, Numeric, Valor a Reembolsar
@param nIOF, Numeric, Valor do IOF (referÃªncia)
@param nTotal, Numeric, Valor total (referÃªncia)
@param oGetIOF, Object, Objeto do campo IOF
@param oGetTotal, Object, Objeto do campo Total
@return lRet, Logical, Retorna se o valor é válido
/*/
//-------------------------------------------------------------------
Static Function ValidaValor(nValor, nIOF, nTotal, oGetIOF, oGetTotal)
	Local lRet := .T.

	If nValor <= 0
		MsgStop("O valor a Reembolsar deve ser maior que zero.", "Atenção")
		lRet := .F.
	EndIf

	// Calcula o IOF (0,38%)
	nIOF := Round(nValor * 0.0038, 2)

	// Atualiza o total
	nTotal := nValor + nIOF

	// Atualiza os objetos na tela
	oGetIOF:Refresh()
	oGetTotal:Refresh()

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} ValidaTarifa
Função para validar a tarifa informada e recalcular o total
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param nTarifa, Numeric, Valor da tarifa
@param nValor, Numeric, Valor a Reembolsar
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
	nTotal := nValor + nIOF + nTarifa

	// Atualiza o objeto na tela
	oGetTotal:Refresh()

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} BuscaContratos
Função para buscar contratos de câmbio relacionados Ã  PO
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
Função para processar a Reembolso
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cPO, Character, Número da PO
@param nValor, Numeric, Valor a Reembolsar
@param nIOF, Numeric, Valor do IOF
@param nTarifa, Numeric, Valor da tarifa
@param nTotal, Numeric, Valor total
@param cObs, Character, Observação
@param aContrato, Array, Dados do contrato selecionado
@param cContaCtb, Character, Conta contábil para Reembolso
@param cTES, Character, TES para movimentação de estoque
@return Nil
/*/
//-------------------------------------------------------------------
Static Function ProcessaRepatriacao(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContrato, cContaCtb, cTES)
	//Local aArea     := GetArea()
	Local aCabec    := {}
	//Local aItens    := {}
	Local cPrefixo  := "REP"
	Local cNum      := ''
	Local nMoeda	:= 1
	Local cParcela  := ""
	Local cTipo     := "NF"
	Local cCliente  := SW2->W2_FORN
	Local cLoja     := SW2->W2_FORLOJ
	Local dEmissao  := dDataBase
	Local dVencto   := dDataBase + 30
	Local cNatureza := '99999'//"1101"
	Local cHist     := ""
	Local nRecnoSWA := aContrato[1][5]
	Local lMsErroAuto := .F.
	Local nX := 0
	Local bErrBlq     := Nil
	Local aAreaSE1 := SE1->(FWGetArea())

	cErroRot:= ''


	// Bloqueia a PO para edição
	DbSelectArea("SE1")


	DbSelectArea("SW2")
	RecLock("SW2", .F.)
	//    SW2->W2_BLOQ := "1" // Bloqueia a PO
	MsUnlock()

	For nX:= 1 to 3
		cNum      := GetSXENum("SE1", "E1_NUM") //			{"E1_NUM",     cNum,         Nil},;
			If nX == 1 //Valor
			cHist     := "REPATRIACAO PO: " + cPO + ""
			nValor:= nValor
		Elseif nX == 2 //IOF
			cHist     := "REPATRIACAO PO: " + cPO +  ' - IOF'
			nValor:= nIOF
		Else //Tarifas
			cHist     := "REPATRIACAO PO: " + cPO + ' - TARIFAS'
			nValor:= nTarifa
		Endif
		// Gera Título a receber no financeiro
		aCabec := {{"E1_PREFIXO", cPrefixo,     Nil},;
			{"E1_NUM"    , cNum,     Nil},;
			{"E1_PARCELA", cParcela,     Nil},;
			{"E1_TIPO"   , cTipo,        Nil},;
			{"E1_XTPSAP",  cTipo,         Nil},;
			{"E1_FILIAL"  ,xFilial("SE1") ,Nil},;
			{"E1_NATUREZ", cNatureza,    Nil},;
			{"E1_CLIENTE", cCliente,     Nil},;
			{"E1_LOJA",    cLoja,        Nil},;
			{"E1_EMISSAO", dEmissao,     Nil},;
			{"E1_VENCTO",  dVencto,      Nil},;
			{"E1_VENCREA",  Datavalida(dVencto),      Nil},;
			{"E1_VALOR",   nValor,       Nil},;
			{"E1_HIST",    cHist,        Nil},;
			{"E1_MOEDA",   nMoeda,        Nil},;
			{"E1_CREDIT",   '1120101013', Nil},;
			{"E1_CONTA",    '5101',        Nil}}

/*aVetor := { {"E1_PREFIXO" ,cPrefixo         ,Nil},;
            {"E1_NUM"     ,cNum             ,Nil},;
			{"E1_PARCELA" ,cParcela         ,Nil},;
            {"E1_TIPO"    ,cTipo         ,Nil},;
			{"E1_XTPSAP"  ,cTipo,         Nil},;
            {"E1_FILIAL"  ,xFilial("SE1")         ,Nil},;
            {"E1_NATUREZ" ,cNaturez         ,Nil},;
            {"E1_XCHASSI" ,Z07->Z07_CHASSI         ,Nil},;
            {"E1_XNUMATR" ,Z07->Z07_NUMATR         ,Nil},;
            {"E1_XREFER"  ,Z07->Z07_NUMDOC         ,Nil},;
            {"E1_XFORMA"  ,Z07->Z07_TIPO           ,Nil},;
            {"E1_XPLACA"  ,Z07->Z07_PLACA          ,Nil},; 
            {"E1_XCODRAZ" ,Z07->Z07_CODESP         ,Nil},; 
            {"E1_NUMBCO"  ,Z07->Z07_CHAVER         ,Nil},;
            {"E1_CLIENTE" ,SA1->A1_COD             ,Nil},;
            {"E1_LOJA"    ,SA1->A1_LOJA            ,Nil},;
            {"E1_XCONPAG" ,Z07->Z07_CODPG          ,Nil},;
            {"E1_EMISSAO" ,Z07->Z07_DTLANC         ,Nil},;
            {"E1_VENCTO"  ,dVencTit                ,Nil},;
            {"E1_XEMP"    ,Z07->Z07_EMP            ,Nil},;
            {"E1_XDIVIS"  ,Z07->Z07_DIVIS          ,Nil},;
            {"E1_XFIL"    ,Z07->Z07_FIL            ,Nil},;
            {"E1_CREDIT"  ,cCredit                 ,Nil},;
            {"E1_VENCREA" ,Z07->Z07_DATA           ,Nil},;
            {"E1_VALOR"   ,Abs(Z07->Z07_VLRPAG)    ,Nil }}*/
		// Executa o ExecAuto para inclusão do Título
		bErrBlq:=  ErrorBlock( {|e| CtlErrEx(e)} )

		Begin Sequence

			Begin Transaction

				MSExecAuto({|x,y| FINA040(x,y)}, aCabec, 3)

				If lMsErroAuto
					DisarmTransaction()
					MostraErro()
				Else
					If nX == 1
						// Atualiza o saldo do contrato
						DbSelectArea("SWA")
						SWA->(DbGoTo(nRecnoSWA))
						RecLock("SWA", .F.)
						SWA->WA_SLDANT := SWA->WA_SLDANT - nValor
						SWA->(MsUnlock())
						MsgInfo("Reembolso realizada com sucesso!" + CRLF + CRLF +;
							"Título gerado: " + cPrefixo + "/" + cNum + "/" + cParcela, "Sucesso")

					Elseif nX == 2
						MsgInfo("Reembolso do IOF realizada com sucesso!" + CRLF + CRLF +;
							"Título gerado: " + cPrefixo + "/" + cNum + "/" + cParcela, "Sucesso")

					Else
						MsgInfo("Reembolso das TARIFAS realizada com sucesso!" + CRLF + CRLF +;
							"Título gerado: " + cPrefixo + "/" + cNum + "/" + cParcela, "Sucesso")
					Endif
					// Grava log da Reembolso
					GravaLog(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContrato)

					// Confirma a numeração
					//ConfirmSX8()

				EndIf
			End Transaction

		End Sequence
		//Analisa se existe algum tipo de erro
		ErrorBlock(bErrBlq)

	Next

	//RestArea(aArea)
	FWRestArea(aAreaSE1)
Return

//-------------------------------------------------------------------
/*/{Protheus.doc} GravaLog
Função para gravar log da Reembolso
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cPO, Character, Número da PO
@param nValor, Numeric, Valor a Reembolsar
@param nIOF, Numeric, Valor do IOF
@param nTarifa, Numeric, Valor da tarifa
@param nTotal, Numeric, Valor total
@param cObs, Character, Observação
@param aContrato, Array, Dados do contrato selecionado
@return Nil
/*/
//-------------------------------------------------------------------
Static Function GravaLog(cPO, nValor, nIOF, nTarifa, nTotal, cObs, aContrato)
	Local aArea := GetArea()

	// Aqui vocÃª pode implementar a gravação do log em uma tabela customizada
	// Por exemplo, criar uma tabela Z17 para armazenar os logs de Reembolso

	// Exemplo:
    /*
    DbSelectArea("Z17")
    RecLock("Z17", .T.)
        Z17->Z17_FILIAL := xFilial("Z17")
        Z17->Z17_PO     := cPO
        Z17->Z17_DATA   := dDataBase
        Z17->Z17_HORA   := Time()
        Z17->Z17_VALOR  := nValor
        Z17->Z17_IOF    := nIOF
        Z17->Z17_TARIFA := nTarifa
        Z17->Z17_TOTAL  := nTotal
        Z17->Z17_OBS    := cObs
        Z17->Z17_CONTRA := aContrato[1]
        Z17->Z17_USER   := cUserName
    MsUnlock()
    */

	RestArea(aArea)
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
