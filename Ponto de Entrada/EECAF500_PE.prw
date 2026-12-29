#Include "EEC.CH"
#Include 'topconn.ch'
#Include 'totvs.ch'
#include 'protheus.ch'
//-------------------------------------------------------------------
/*/{Protheus.doc} EECAF500_PE
Ponto de entrada do Cmabio 3/4
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
/*/
//-------------------------------------------------------------------
User Function EECAF500_PE()
	Local cQry          := ""
	Local cNumProc      := ""
	Local lRet          := .T.
	Local cAliasSE1 	:= ""
	Local lReembolso    := .F.
	//Local cBtn			:= ""

	Private cBtn		:= ""
	PRIVATE lMsErroAuto := .F.

	//SetKey(K_CTRL_K, {|| fSearchPO('K', @lReembolso) })
	//SetKey(K_CTRL_J, {|| fSearchPO('J', @lReembolso) })

	//X31UPDTABLE('EEQ')
	//CHKFILE('EEQ')

	dbSelectArea('SE1')
	dbSelectArea('SE2')
	dbSelectArea('SE5')

	If PARAMIXB == 'AROTINA'

		fAtuPerg('01',2)
		fAtuPerg('03',2)
		Pergunte("FIN040",.F.)
		MV_PAR01:= 2
		MV_PAR03:= 2

		//Inclui o botão de banco de conhecimento na rotina
		aAdd(aRotina, {"Conhecimento", "MsDocument('EEQ', EEQ->(RecNo()), 4)", 0, 4, 0, Nil})
		aAdd(aRotina, {"TARIFA", "U_BTFINA50(1)", 0, 4, 0, Nil})					//TARIFA - TITULO CPA TARIFA.
		aAdd(aRotina, {"IOF", "U_BTFINA50(2)", 0, 4, 0, Nil})					//IOF - TITULO CPA IOF.
		//aAdd(aRotina, {"CLAIM", "U_BTEIC96()", 0, 4, 0, Nil}) 					//
		//aAdd(aRotina, {"GARANTIA", "U_BTEIC96()", 0, 4, 0, Nil}) 				//
		//aAdd(aRotina, {"REPATRIAMENTO", "U_ZEIC0609('K',.F.)", 0, 4, 0, Nil})	//EMBARQUE - VINCULO EMBARQUE NO CAMBIO 3/4.
		//aAdd(aRotina, {"REEMBOLSO", "U_ZEIC0609('J',.T.)", 0, 4, 0, Nil})		//PO - VINCULO PO NO CAMBIO 3/4.

	Elseif PARAMIXB == 'VALIDA_MANUT'

		If ALTERA
			cAliasSE1 := GetNextAlias()
			cBkpProcNum := Alltrim(M->EEQ_PREEMB)
			cNumProc:= fAutEmbNum(cBkpProcNum)
			cNumProc := PADR(cNumProc, AvSx3("W2_PO_NUM",3))

			cQry := ' SELECT E1_HIST, R_E_C_N_O_ as SE1REC
			cQry += '   FROM ' + RetSqlName('SE1')
			cQry += "  WHERE E1_FILIAL = '" + FWxFilial('SE1') + "'"
			cQry += "    AND E1_HIST LIKE '%Emb.:" + cBkpProcNum + "%'"
			cQry += "    AND D_E_L_E_T_ = '' "

			PlsQuery(cQry, cAliasSE1)

			If ! (cAliasSE1)->(EoF())
				FWAlertError('Não é possível alterar uma parcela já gerada no financeiro', 'Financeiro')
				lRet := .F.
				lSair := .T.
				Return lRet

			Endif

			(cAliasSE1)->(DbCloseArea())

		Endif

	Elseif PARAMIXB == 'BTN_AF500TELA'

		If INCLUI

			//lReembolso:= .T.
			//DbSelectArea('SW6')
			//SW6->(DbSetOrder(1))
			//IF SW6->(MsSeek(FWxFilial('SW6') + EEQ->EEQ_NRINVO))
			//	IF ! EMPTY(SW6->W6_DTREG_D) .AND. ! EMPTY(SW6->W6_DI_NUM) .AND. ! EMPTY(SW6->W6_DT) .AND. ! EMPTY(SW6->W6_DT_DESE)
			//		lReembolso := .F.
			//	ENDIF
			//ENDIF

			cBkpProcNum := Alltrim(EEQ->EEQ_PREEMB)
			cNumProc:= fAutEmbNum(cBkpProcNum)
			cNumProc := PADR(cNumProc, AvSx3("W2_PO_NUM",3))
			cAliasSE1 := GetNextAlias()

			cQry := ' SELECT E1_HIST, R_E_C_N_O_ as SE1REC FROM ' + RetSqlName('SE1')
			cQry += " WHERE E1_FILIAL = '" + FWxFilial('SE1') + "'"
			cQry += " AND E1_HIST LIKE '%Emb.:" + cBkpProcNum + "%'"
			cQry += " AND D_E_L_E_T_ = '' "

			PlsQuery(cQry, cAliasSE1)

			DbSelectArea('SE1')
			While ! (cAliasSE1)->(EoF())

				SE1->(DbGoTo((cAliasSE1)->SE1REC))
				RecLock('SE1',.F.)
				SE1->E1_HIST := Alltrim(SE1->E1_HIST) + IIF(lReembolso, '-REEMBOLSO', "-REPATRIAMENTO")
				//SE1->E1_HIST := 'Emb.:' +  M->EEQ_OBS//IIF(lReembolso, ' - REEMBOLSO', " - REPATRIAMENTO")
				IF !Empty(SE1->E1_NATUREZ) .AND. ;
						SED->(DbSetOrder(1), DbSeek(xFilial("SED") + SE1->E1_NATUREZ))  //ED_FILIAL + ED_CODIGO
					If !Empty(SED->ED_XTIPO)
						SE1->E1_XTPSAP := SED->ED_XTIPO //Tipo Caoa
					EndIf
				EndIf
				SE1->(MsUnLock())
				(cAliasSE1)->(DbSkip())
			Enddo

			(cAliasSE1)->(DbCloseArea())
		Endif

	Elseif PARAMIXB == 'ANTES_TELA_MANUT'

		If INCLUI

			U_BTEIC96()

			IF cBtn == "Claim"
				M->EEQ_OBS := 'CLAIM '
			ELSEIF cBtn == "Garantia"
				M->EEQ_OBS := 'GARANTIA '
			ELSEIF cBtn == "Repatriamento"
				fSearchPO('K', .F.) // EMBARQUE
			ELSEIF cBtn == "Reembolso"
				fSearchPO('J', .T.) // PO
			ENDIF

		Endif

		//CHAMADA INCLUSAO CLAIM + GARANTIA
		//findfunction("U_BTEIC96")
		//If FWIsInCallStack("U_BTEIC96")

	Endif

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
/*/{Protheus.doc} fAtuPerg
Função para retirar a contabilizacao online financeira
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cOrd, nVal
@return 
/*/
//-------------------------------------------------------------------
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

//-------------------------------------------------------------------
/*/{Protheus.doc} fAutEmbNum
Função para retirar o sufixo de IOF e TAX para busca da PO original
@author Robson Melo - TOTVS
@since 19/05/2025
@version 1.0
@param cOrd, nVal
@return 
/*/
//-------------------------------------------------------------------
Static Function fAutEmbNum(cNumProc)

	Default cNumProc:= ''

	cNumProc:= StrTran(cNumProc,'-IOF','')
	cNumProc:= StrTran(cNumProc,'- IOF','')
	cNumProc:= StrTran(cNumProc,'-TAX','')
	cNumProc:= StrTran(cNumProc,'- TAX','')

Return cNumProc

//-------------------------------------------------------------------
/*/{Protheus.doc} fSearchPO
Função para criar tela com campos PO, SUFIXO e EMBARQUE
@author Robson Melo
@since 11/06/2025
@version 1.0
@return Nil
/*/
//-------------------------------------------------------------------
//User Function ZEIC0609(cTpX, lReembolso)
Static Function fSearchPO(cTpX, lReembolso)

	Local oDlg, oPanel
	//Local oSay1, oSay2, oSay3
	//Local oGetPO, oGetSufixo, oGetEmbarque
	Local cPO := PADR('', AvSx3("W2_PO_NUM",3))
	Local cSufixo := Space(3)
	Local cEmbarque :=  PADR('', AvSx3("WB_HAWB",3))
	Local lOk := .F.
	Local cAliasSW2 := GetNextAlias()
	Local cAliasSA1 := GetNextAlias()
	Local cAliasSWB := GetNextAlias()
	Local cAliasSW6 := GetNextAlias()
	Local cQry := ""

	Default cTpX:= 'K'

	// Cria a tela com os campos solicitados
	DEFINE MSDIALOG oDlg TITLE "Configuração de PO e Embarque" FROM 000, 000 TO 200, 400 COLORS 0, 16777215 PIXEL

	// Painel principal
	@ 000, 000 MSPANEL oPanel OF oDlg SIZE 400, 200 COLOR CLR_WHITE RAISED
	oPanel:Align := CONTROL_ALIGN_ALLCLIENT

	If cTpX == 'K'//isincallstack('EICPO400')
		lReembolso:=.F.
		@ 010, 010 SAY oSay1 PROMPT "PO:" SIZE 080, 007 OF oPanel PIXEL
		@ 010, 100 MSGET oGetPO VAR cPO SIZE 080, 010 OF oPanel PIXEL  F3 "SW2"
	Else
		lReembolso:=.T.
		@ 010, 010 SAY oSay3 PROMPT "EMBARQUE:" SIZE 080, 007 OF oPanel PIXEL
		@ 010, 100 MSGET oGetEmbarque VAR cEmbarque SIZE 080, 010 OF oPanel PIXEL  F3 "SWB"
	Endif

	//@ 030, 010 SAY oSay2 PROMPT "SUFIXO:" SIZE 080, 007 OF oPanel PIXEL
	//@ 030, 100 MSGET oGetSufixo VAR cSufixo SIZE 080, 010 OF oPanel PIXEL
	// BotÃµes
	@ 070, 050 BUTTON "Salvar" SIZE 040, 012 OF oPanel PIXEL ACTION {|| lOk := .T., oDlg:End() }
	@ 070, 100 BUTTON "Sair" SIZE 040, 012 OF oPanel PIXEL ACTION {|| oDlg:End() }

	ACTIVATE MSDIALOG oDlg CENTERED

	// Se clicou em Salvar, executa a query e alimenta os campos
	If lOk
		//Se foi chamado da PO
		If !lReembolso //isincallstack('EICPO400')

			If !Empty(cPO)
				DbSelectArea('SW6')
				SW6->(DbSetOrder(1))
				If SW6->(MsSeek(FWxFilial('SW6') + cPO))
					If ! Empty(SW6->W6_DTREG_D) .AND. ! Empty(SW6->W6_DI_NUM) .AND. ! Empty(SW6->W6_DT) .AND. ! Empty(SW6->W6_DT_DESE)
						//		lReembolso := .F.
					Endif
				Endif

				// Monta a query para buscar os dados da PO
				cQry := " SELECT W6_DTREG_D, W6_DI_NUM, W6_DT, W6_DT_DESE "
				cQry += " FROM " + RetSqlName('SW6')
				cQry += " WHERE W6_FILIAL = '" + FWxFilial('SW6') + "'"
				cQry += " AND W6_PO_NUM = '" + PADR(cPO, AvSx3("W2_PO_NUM",3)) + "'"
				cQry += " AND D_E_L_E_T_ = '' "

				PlsQuery(cQry, cAliasSW6)
				If ! Empty((cAliasSW6)->W6_DTREG_D) .AND. ! Empty((cAliasSW6)->W6_DI_NUM) .AND. ! Empty((cAliasSW6)->W6_DT) .AND. ! Empty((cAliasSW6)->W6_DT_DESE)
					//	lReembolso := .F.
				Endif

				// Monta a query para buscar os dados da PO
				cQry := " SELECT W2_PO_NUM, W2_NR_PRO, W2_MOEDA, W2_FOB_TOT, W2_FORN, W2_FORLOJ "
				cQry += " FROM " + RetSqlName('SW2')
				cQry += " WHERE W2_FILIAL = '" + FWxFilial('SW2') + "'"
				cQry += " AND W2_PO_NUM = '" + PADR(cPO, AvSx3("W2_PO_NUM",3)) + "'"
				cQry += " AND D_E_L_E_T_ = '' "

				PlsQuery(cQry, cAliasSW2)

				// Se encontrou a PO, alimenta os campos
				If !(cAliasSW2)->(EoF())
					// Busca o cliente correspondente ao fornecedor
					cQry := " SELECT SA1.A1_COD, SA1.A1_LOJA "                   + CRLF
					cQry += "   FROM " + RetSqlName('SW2') + " SW2 "             + CRLF
					cQry += "  INNER JOIN " + RetSqlName('SA1') + " SA1 "        + CRLF
					cQry += "     ON SA1.A1_XCODIM = SW2.W2_FORN "               + CRLF
					cQry += "    AND SA1.A1_XLOJIM = SW2.W2_FORLOJ "             + CRLF
					cQry += "    AND SA1.D_E_L_E_T_ = '' "                       + CRLF
					cQry += "  WHERE SW2.W2_FILIAL = '" + FWxFilial('SW2') + "'" + CRLF
					cQry += "    AND SW2.W2_PO_NUM = '" +  PADR(cPO, AvSx3("W2_PO_NUM",3)) + "'"     + CRLF
					cQry += "    AND SW2.D_E_L_E_T_ = '' "
					PlsQuery(cQry, cAliasSA1)

					// Alimenta os campos da EEQ
					//If !Type("M->EEQ_XPO") == "U"
					//	M->EEQ_XPO := cPO
					//	M->EEQ_XEMB := cEmbarque
					//	M->EEQ_SUFIXO := cSufixo
					//EndIf

					// Alimenta os campos padrão da EEQ com os dados da PO
					M->EEQ_EVENT := '101' // Evento padrão para repatriação
					M->EEQ_NRINVO := (cAliasSW2)->W2_NR_PRO // Usa o número da proforma
					M->EEQ_PARC := "001" // Parcela padrão
					M->EEQ_VCT := dDataBase
					M->EEQ_EMISSA := dDataBase
					M->EEQ_MOEDA := (cAliasSW2)->W2_MOEDA

					// Monta o número do processo com sufixo se informado
					If !Empty(cSufixo)
						M->EEQ_PREEMB := AllTrim(M->EEQ_PREEMB) + "-" + AllTrim(cSufixo)
						M->EEQ_VL       := 0
					Else
						M->EEQ_PREEMB := AllTrim(M->EEQ_PREEMB)
						M->EEQ_VL       := (cAliasSW2)->W2_FOB_TOT
					EndIf

					// Verifica se encontrou o cliente correspondente
					If !(cAliasSA1)->(EoF())
						M->EEQ_IMPORT := (cAliasSA1)->A1_COD
						M->EEQ_IMLOJA := (cAliasSA1)->A1_LOJA
					EndIf

					M->EEQ_TIPO := 'R'
					M->EEQ_OBS := Alltrim(M->EEQ_PREEMB) + IIF(lReembolso, '-REEMBOLSO', "-REPATRIAMENTO")

					(cAliasSA1)->(DbCloseArea())
					(cAliasSW2)->(DbCloseArea())
					(cAliasSW6)->(DbCloseArea())

					MsgInfo("Dados da PO carregados com sucesso!", "Sucesso")

				Else
					MsgInfo("PO não encontrada!", "Atenção")
				EndIf
			Else
				MsgInfo("PO em branco!", "Atenção")
			Endif

		Else //Se foi chamado direto do Cambio 3/4

			If !Empty(cEmbarque)

				DbSelectArea('SW6')
				SW6->(DbSetOrder(1))
				If SW6->(MsSeek(FWxFilial('SW6') + cEmbarque))
					If ! Empty(SW6->W6_DTREG_D) .AND. ! Empty(SW6->W6_DI_NUM) .AND. ! Empty(SW6->W6_DT) .AND. ! Empty(SW6->W6_DT_DESE)
						//		lReembolso := .F.
					Endif
				Endif

				cQry := ' SELECT WB_EVENT, WB_INVOICE, WB_PARCELA, WB_MOEDA, WB_FOBMOE, WB_CA_DT
				cQry += '   FROM ' + RetSqlName('SWB') + ''
				cQry += "  WHERE WB_FILIAL = '" + FWxFilial('SWB') + "'"
				cQry += "    AND WB_HAWB = '" + cEmbarque + "'"
				cQry += "    AND WB_TIPOREG = '1'"
				cQry += "    AND D_E_L_E_T_ = '' "

				PlsQuery(cQry, cAliasSWB)

				(cAliasSWB)->(DBGoTop())

				If !(cAliasSWB)->(EoF())

					//Faz a query para conseguir o cod. do importador a partir do fornecedor da SW9
					cQry := ' SELECT SA1.A1_COD, SA1.A1_LOJA  ' + CRLF
					cQry += '   FROM ' + RetSqlName('SW9') + " SW9 " + CRLF
					cQry += "  INNER JOIN " + RetSqlName('SA1') + " SA1  " + CRLF
					cQry += "     ON SA1.A1_XCODIM = SW9.W9_FORN " + CRLF
					cQry += "    AND SA1.A1_XLOJIM = SW9.W9_FORLOJ " + CRLF
					cQry += "    AND SA1.D_E_L_E_T_ = '' " + CRLF
					cQry += "  WHERE SW9.W9_FILIAL = '" + FWxFilial('SW9') + "'" + CRLF
					cQry += "    AND SW9.W9_HAWB = '" + cEmbarque + "'" + CRLF
					cQry += "    AND SW9.D_E_L_E_T_ = '' "

					PlsQuery(cQry, cAliasSA1)

					// Alimenta os campos da EEQ
					//If !Type("M->EEQ_XPO") == "U"
					//	M->EEQ_XPO := cPO
					//	M->EEQ_XEMB := cEmbarque
					//	M->EEQ_SUFIXO := cSufixo
					//EndIf

					//preenche a tela do cambio 3/4 com as informações da parcela
					If ! (cAliasSWB)->(EoF())
						M->EEQ_EVENT    := (cAliasSWB)->WB_EVENT
						M->EEQ_NRINVO   := (cAliasSWB)->WB_INVOICE
						M->EEQ_PARC     := (cAliasSWB)->WB_PARCELA
						M->EEQ_VCT      := dDataBase
						M->EEQ_EMISSA   := dDataBase
						M->EEQ_MOEDA    := (cAliasSWB)->WB_MOEDA
						M->EEQ_OBS      := Alltrim(M->EEQ_PREEMB) + IIF(lReembolso, '-REEMBOLSO', "-REPATRIAMENTO")
						M->EEQ_IMPORT   := (cAliasSA1)->A1_COD
						M->EEQ_IMLOJA   := (cAliasSA1)->A1_LOJA
						If !Empty(cSufixo)
							M->EEQ_VL       := 0
							M->EEQ_PREEMB := AllTrim(M->EEQ_PREEMB) + "-" + AllTrim(cSufixo)
						Else
							M->EEQ_PREEMB := AllTrim(M->EEQ_PREEMB)
							M->EEQ_VL       := (cAliasSWB)->WB_FOBMOE
						EndIf
						M->EEQ_TIPO     := 'R'
					Endif

					(cAliasSWB)->(DbCloseArea())
					(cAliasSA1)->(DbCloseArea())

					MsgInfo("Dados do Embarque carregados com sucesso!", "Sucesso")
				Else
					MsgInfo("Embarque não encontrado!", "Atenção")
				EndIf
			Else
				MsgInfo("Embarque em branco!", "Atenção")
			EndIf

		Endif

	Endif


Return Nil
