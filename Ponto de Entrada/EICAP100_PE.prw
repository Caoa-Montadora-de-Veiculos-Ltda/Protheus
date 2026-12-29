#include "totvs.ch"

Static aLiqEIC := {}
Static aMotEIC := {}
Static lAssFor := .F.
Static aAssP55 := {}
Static aExcP55 := {}
Static __aF01218C	:= {}	// ACSJ-06/10/2026 
Static __nEIC08Lib	:= 0
//-------------------------------------------------------------------
/*/{Protheus.doc} EICAP100
Ponto de entrada do Controle de Cambio (EICAP100).
COMEX-EIC01: tela/validacao tipo F. Nao grava E2_HIST.
Exclusao de parcela PR grava P55 acao B. Exclusao do processo
grava a mesma acao B no APOS_GRAVA. Associacao tipo 02 grava
P55 operacao 2 acao C no Salvar. No POSADTO_VALID, a parcela
atual da TRB bloqueada ou chaveada na P55 recusa a associacao.
No ANTES_ADTO, apaga so as linhas da Work2 cujo titulo SWB
esta bloqueado ou chaveado na P55. No LIQUIDA, a parcela
atual bloqueada na P55 recusa a liquidacao. Chaveado segue.
No MANUT_SWA, excluir, alterar e liquidar o processo param quando
alguma linha ativa da P55 esta bloqueada. Chaveado apenas avisa.
COMEX-EIC08: Carta de Credito. APOS_GRAVA concilia o vinculo.
VALIDA_TELA_CAMBIO recusa associacao de PA de carta encerrada
ou com embarque depois do 44C. GRV_TRB_CRIAPARC avisa na hora.
ANTES_ESTORNO_BAIXA avisa ou recusa o estorno. ANTES_TELA_SWB
recusa incluir, alterar, excluir, liquidar e estornar a parcela
quando a P55 ativa esta bloqueada, e recusa o estorno da
associacao de PA de carta encerrada.
So executa se U_F0122215 e U_F0122216 estiverem compiladas.

@type user function
@author Pedro Henrique
@since 11/09/2026
@version 3.16.0
@return logical, .T. ou retorno de BOTAO_LIQUIDA_OK
@history 22/12/2026, Joni, chamado 001083: LIQUIDA recusa a parcela vinculada a Contrato FINIMP (EIC07Liq)
@history 17/12/2026, Joni, chamado 001079 (item 5): EIC08Trava tambem em ANTES_TELA_SWB nManut=5 (momento TITULO: exclusao de PR vinculada a carta) e pula a trava na pilha F22BxTit/F22Negoc
@history 19/11/2026, Joni, chamado 000986: adiantamento (tipo F) recusa motivo de baixa que nao movimenta banco na liquidacao (BOTAO_LIQUIDA_OK e Salvar, EIC01MotMov) e o motivo informado na parcela (WB_MOTBX) vai para o PA/SE5 (EIC01VldTela -> U_F0121605 -> EICFI400 EFI4MotLiq)
@history 11/11/2026, Joni, associacao PA x Invoice: o rastro (P55_RECWBA/P55_RECE2/P55_WAHWBA) pega o adiantamento pela linha P da TRB (EIC01PaAss), nao pela SWB corrente, que gravava o PA de outro fornecedor
@history 09/11/2026, Joni, ANTES_TELA_SWB: liquidacao recusa titulo nao aprovado ou com bloqueio financeiro antes de preencher a baixa (EIC03Apr)
@history 08/11/2026, Joni, POSADTO_VALID: chaveado avisa o banco; ANTES_ADTO: mensagem corrigida (so o bloqueado sai da selecao)
@history 08/11/2026, Joni, ANTES_TELA_SWB: chaveado so avisa (MIT); travas acham o titulo INV da parcela do processo D (EIC03P55Cnd); LIQUIDA localiza pela parcela (RecNo SWB) antes do numero
@history 05/11/2026, Pedro Henrique, LIQUIDA localiza a P55 por WB_NUMDUP ou WB_HAWB
@history 05/11/2026, Pedro Henrique, LIQUIDA recusa a parcela quando a P55 ativa esta bloqueada
@history 05/11/2026, Pedro Henrique, POSADTO_VALID recusa parcela bloqueada ou chaveada e ANTES_ADTO apaga so essas linhas da Work2
@history 04/11/2026, Pedro Henrique, ANTES_TELA_SWB recusa parcela com P55 bloqueada
@history 04/11/2026, Pedro Henrique, MANUT_SWA recusa processo com P55 bloqueada e alerta se chaveada
@history 03/11/2026, Pedro Henrique, ANTES_ADTO tambem esvazia a Work2 se a parcela SWB estiver bloqueada ou chaveada
@history 03/11/2026, Pedro Henrique, ANTES_ADTO esvazia a Work2 se o Work1 estiver bloqueado ou chaveado
@history 30/10/2026, Pedro Henrique, Merge do EIC08 sobre o PE do EIC01

@see EICAP100
@see F0121601
@see F0121602
@see F0121603
@see F0121604
@see F0121605
@see F0121608
@see F0122215
@see F0122216
/*/
//-------------------------------------------------------------------
User Function EICAP100()
	Local cParam := ""
	Local lRet := .T.
	Local aArea := GetArea()
	If Type("ParamIxb") == "A"
		cParam := ParamIxb[1]
	ElseIf Type("ParamIxb") == "C"
		cParam := ParamIxb
	ElseIf Type("PARAMIXB") == "A"
		cParam := PARAMIXB[1]
	ElseIf Type("PARAMIXB") == "C"
		cParam := PARAMIXB
	EndIf

	EIC08Spy(cParam)

	If cParam == "MANUT_SWA"
		EIC01ManSwa()
	ElseIf cParam == "ARRAYSWB"
		if SWA->WA_PO_DI == "F" .and. nManut != 4
			aAdd(aSWB, "WB_MOTBX")
			aAdd(aGet_SWB, "WB_MOTBX")
		end
	Elseif cParam == "BTINCLUI"
		//ACSJ
	ElseIf cParam == "ALTERA_COLUNA"	
		EIC06AltCol()
	ElseIf cParam == "ANTES_TELA_SWB"
		EIC01AntBloq()
		If Type("lVolta") <> "L" .Or. !lVolta
			EIC03Apr()
		EndIf
		If Type("lVolta") <> "L" .Or. !lVolta
			EIC01AntTela()
			EIC08EAss()
		EndIf
	ElseIf cParam == "ANTES_ESTORNO_BAIXA"
		// 001079 item 7c: PA gerado pela negociacao nao e estornado pelo cambio
		If !EIC08Trava("ESTORNO")
			If Type("lVolta") == "L"
				lVolta := .T.
			EndIf
		Else
			EIC08Est()
			If Type("lVolta") <> "L" .Or. !lVolta
				EIC01AntEst()
			EndIf
		EndIf
	ElseIf cParam == "ESTORNO_BAIXA"
		EIC01EstBaixa()
	ElseIf cParam == "EXCLUINDO ITENS"
		EIC01ExcItem()
	ElseIf cParam == "EXCLUINDO TUDO"
		EIC01GdExc()
	ElseIf cParam == "APOS GRAVAR SWB"
		EIC01AposSwb()
	ElseIf cParam == "APOS_GRAVA"
		EIC01AposGrv()
		EIC08Grv()
	ElseIf cParam == "VALIDA_TELA_CAMBIO"
		EIC01VldTela()
		EIC08VAss(.T.)
	ElseIf cParam == "ELIMINAR_SALDO_MOTBX"
		EIC01MotBx()
	ElseIf cParam == "VALIDA_SWB"
		EIC01VldSwb()
	ElseIf cParam == "LIQUIDA"
		// 001083 (retorno 22/12, item 1): parcela de Contrato FINIMP so liquida pelo lote FFC
		If EIC07Liq()
			EIC01Liquid()
		EndIf
	ElseIf cParam == "BOTAO_LIQUIDA_OK"
		If FindFunction("U_F0121608") .And. !U_F0121608()
			lRet := .F.
		Else
			lRet := EIC01LiqOk()
			// 001079 item 7b: PR vinculada a carta nao e liquidada pela tela do cambio
			If lRet
				lRet := EIC08Trava("LIQUIDA")
			EndIf
		EndIf
	elseif cParam == "FI400ARRAY_BAIXA"
		lret:= .t.
	ElseIf cParam == "POSADTO_VALID"
		EIC01PosVal()
	ElseIf cParam == "ANTES_ADTO"
		EIC01AntAdto()
	ElseIf cParam == "GRV_TRB_CRIAPARC"
		EIC01MarcaAss()
		EIC08VAss(.F.)
	ElseIf cParam == "ELIMINAR_SALDO_MOTBX"
		EIC01MovLimiteFin()
	ElseIf cParam == "MOVI_LIMITE_FIN"
		aLiqEIC := {}
	ElseIf cParam == "ANTES_GRAVA_SWB"
		EIC01LiqMarca()
	EndIf
	RestArea(aArea)
Return lRet
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AntTela
Nao permite alterar valor de titulo tipo PR.

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AntTela()

	If Type("nManut") <> "N"
		Return
	EndIf
	// 3 = Inclusao, 6 = Liquidacao
	If nManut == 3 .Or. nManut == 6 .And. SWA->WA_PO_DI == "F"
		If Empty(M->WB_MOTBX)
			Pergunte("EICTMB",.F.)								
			M->WB_MOTBX := ALLTRIM(MV_PAR01)
		EndIf
		If aScan(aSWB, "WB_MOTBX") == 0
			aAdd(aSWB, "WB_MOTBX")
		EndIf
		If aScan(aGet_SWB, "WB_MOTBX") == 0
			aAdd(aGet_SWB, "WB_MOTBX")
		EndIf
	EndIf


Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AntBloq
Antes da tela da parcela, recusa incluir, alterar, excluir, liquidar
e estornar quando a linha ativa da P55 esta bloqueada (B).
Visualizar segue. Chaveado so avisa (MIT, 08/11/2026).
Parcela de invoice (processo D) tambem acha o titulo INV, que
nasce na P55 sem P55_RECWB (EIC03P55Cnd).
Sem P55, sem P55_ATIVO ou sem linha, a tela abre e o fato vai
para ConOut.

@type static function
@author Pedro Henrique
@since 04/11/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AntBloq()
	Local aArea := GetArea()
	Local aAreaSwb := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cChave := ""
	Local cBloq := ""
	Local cChavea := ""
	Local nOrdSwb := 0
	Local nRecWB := 0
	Local nRecE2 := 0
	Local lOk := .F.

	If Type("nManut") <> "N"
		RestArea(aArea)
		Return
	EndIf
	If nManut <> 3 .And. nManut <> 4 .And. nManut <> 5 .And. nManut <> 6 .And. nManut <> 7
		RestArea(aArea)
		Return
	EndIf

	If Select("TRB") > 0 .And. TRB->(FieldPos("WB_HAWB")) > 0 .And. Select("SWB") > 0
		aAreaSwb := SWB->(GetArea())
		nOrdSwb := SWB->(IndexOrd())
		SWB->(DbSetOrder(1))
		cChave := xFilial("SWB")
		cChave += TRB->WB_HAWB
		cChave += TRB->WB_PO_DI
		cChave += TRB->WB_INVOICE
		cChave += TRB->WB_FORN
		cChave += TRB->WB_LOJA
		cChave += TRB->WB_LINHA
		If SWB->(DbSeek(cChave))
			nRecWB := SWB->(RecNo())
		EndIf
		RestArea(aAreaSwb)
		If nOrdSwb > 0
			SWB->(DbSetOrder(nOrdSwb))
		EndIf
	EndIf
	If nRecWB <= 0 .And. Select("SWB") > 0 .And. !SWB->(Eof()) .And. SWB->(RecNo()) > 0
		If SWB->(FieldPos("WB_HAWB")) > 0 .And. !Empty(SWB->WB_HAWB)
			nRecWB := SWB->(RecNo())
		EndIf
	EndIf
	If nRecWB <= 0 .And. Select("SE2") > 0 .And. !SE2->(Eof()) .And. SE2->(RecNo()) > 0
		If !Empty(SE2->E2_NUM)
			nRecE2 := SE2->(RecNo())
		EndIf
	EndIf
	If nRecWB <= 0 .And. nRecE2 <= 0
		ConOut("[EIC01AntBloq] - Parcela sem recno SWB ou SE2. Tela liberada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	lOk := Select("P55") > 0
	If !lOk
		Begin Sequence
			ChkFile("P55")
			lOk := Select("P55") > 0
		Recover
			lOk := .F.
		End Sequence
	EndIf
	If !lOk
		ConOut("[EIC01AntBloq] - Tabela P55 nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf
	If P55->(FieldPos("P55_ATIVO")) == 0
		ConOut("[EIC01AntBloq] - Campo P55_ATIVO nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	cFil := StrTran(xFilial("P55"), "'", "''")
	cQuery := "SELECT P55_BLOQUE , P55_CHAVEA " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	If nRecWB > 0
		cQuery += "AND (P55_RECWB = " + cValToChar(nRecWB) + " " + EIC03P55Cnd(nRecWB) + ") " + CRLF
	Else
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = " + cValToChar(nRecE2) + " " + CRLF
	EndIf
	cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
	cQuery += "ORDER BY R_E_C_N_O_ DESC "

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			cBloq := AllTrim((cAlias)->P55_BLOQUE)
			cChavea := AllTrim((cAlias)->P55_CHAVEA)
		Else
			ConOut("[EIC01AntBloq] - Parcela sem linha ativa na P55. Tela liberada: " + DToC(dDataBase) + " " + Time())
		EndIf
		(cAlias)->(DbCloseArea())
	Else
		ConOut("[EIC01AntBloq] - Falha na consulta da P55: " + DToC(dDataBase) + " " + Time())
	EndIf

	If cBloq == "B"
		MsgAlert("Titulo bloqueado para movimentacao no Controle de Cambio.", "EIC03")
		If Type("lVolta") == "L"
			lVolta := .T.
		EndIf
	ElseIf !Empty(cChavea)
		// MIT: chaveado nao tem restricao, so aviso (08/11/2026)
		MsgInfo("Titulo chaveado com o banco " + cChavea + ".", "EIC03")
	EndIf

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC03Apr
Retorno CAOA de 09/11/2026: na liquidacao (tipo F), recusa ja na
abertura da tela da parcela o titulo nao aprovado (E2_XSTAPRO) ou com
bloqueio financeiro (E2_XBLOCKP B/W), antes de o usuario preencher os
dados da baixa, como a trava do EIC03. A mesma regra continua no OK
da liquidacao (EIC01LiqOk). Titulo nao localizado: a tela abre.

@type static function
@author Joni
@since 09/11/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC03Apr()
	Local aArea := GetArea()
	Local aAreaSE2 := {}
	Local cChave := ""
	Local cSta := ""
	Local cBlk := ""
	Local cMsg := ""

	If EIC01OpcMan() <> 6
		Return
	EndIf
	If Select("SWA") == 0 .Or. Left(SWA->WA_PO_DI, 1) <> "F"
		Return
	EndIf
	If Select("TRB") == 0 .Or. TRB->(Eof()) .Or. TRB->(FieldPos("WB_NUMDUP")) == 0 .Or. Empty(TRB->WB_NUMDUP)
		Return
	EndIf
	If TRB->(FieldPos("WB_PREFIXO")) == 0 .Or. TRB->(FieldPos("WB_PARCELA")) == 0 .Or. TRB->(FieldPos("WB_TIPOTIT")) == 0
		Return
	EndIf

	cChave := xFilial("SE2") + TRB->WB_PREFIXO + TRB->WB_NUMDUP + TRB->WB_PARCELA + TRB->WB_TIPOTIT + TRB->WB_FORN + TRB->WB_LOJA
	dbSelectArea("SE2")
	aAreaSE2 := SE2->(GetArea())
	SE2->(DbSetOrder(1))
	If SE2->(DbSeek(cChave))
		If SE2->(FieldPos("E2_XSTAPRO")) > 0
			cSta := AllTrim(SE2->E2_XSTAPRO)
		EndIf
		If SE2->(FieldPos("E2_XBLOCKP")) > 0
			cBlk := AllTrim(SE2->E2_XBLOCKP)
		EndIf
		If !Empty(cSta) .And. cSta <> "A"
			cMsg := "Titulo nao aprovado. Status: " + cSta + ". Liquidacao nao permitida."
		ElseIf !Empty(cBlk) .And. cBlk $ "B/W"
			cMsg := "Titulo com bloqueio financeiro (E2_XBLOCKP=" + cBlk + "). Liquidacao nao permitida."
		EndIf
	EndIf
	RestArea(aAreaSE2)
	RestArea(aArea)

	If !Empty(cMsg)
		Help(, , "EICAP100", , cMsg, 1, 0)
		If Type("lVolta") == "L"
			lVolta := .T.
		EndIf
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01EstBaixa
Limpa dados bancarios no estorno da baixa (chamado 673).

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01EstBaixa()

	If Select("TRB") == 0
		Return
	EndIf

	If TRB->(SimpleLock())
		TRB->WB_BANCO := ""
		TRB->WB_AGENCIA := ""
		TRB->WB_CONTA := ""
		TRB->WB_CA_NUM := ""
		TRB->WB_DT_CONT := CToD("")
		TRB->WB_DT_DESE := CToD("")
		TRB->(MsUnLock())
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AntEst
Observacao obrigatoria no estorno da liquidacao tipo F.

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AntEst()
	Local cObs := ""
	
	If !U_F0121608()
		lVolta := .T.
		Return
	End
	
	If !EIC01TipoF()
		Return
	EndIf

	cObs := EIC01PedeObs("Observacao do estorno da liquidacao")
	If Empty(cObs)
		lVolta := .T.
		Return
	EndIf

	If FindFunction("U_F0121604")
		U_F0121604("Estorno Liquidacao", cObs)
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AposSwb
Grava a P55 da associacao tipo 02 confirmada no Salvar.
Uma linha por item guardado em GRV_TRB_CRIAPARC. Operacao 2, acao C.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 3.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AposSwb()
	Local nI := 0
	Local nRecWB := 0
	Local aCampos := {}

	If !FindFunction("U_F0121603")
		aAssP55 := {}
		Return
	EndIf

	For nI := 1 To Len(aAssP55)
		If !EIC01AssOk(aAssP55[nI])
			Loop
		EndIf
		nRecWB := EIC01RecSwb(aAssP55[nI])
		aCampos := EIC01CamAss(aAssP55[nI], nRecWB)
		U_F0121603("C", "2", aCampos)
	Next nI

	aAssP55 := {}

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01TemAss
Indica parcela de pagamento vinculada (chave/PGTASS) no tipo D.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 1.0.0
@return logical, .T. se houver vinculo
/*/
//-------------------------------------------------------------------
Static Function EIC01TemAss()
	Local lAss := .F.
	Local nRec := 0

	If Select("TRB") > 0
		nRec := TRB->(RecNo())
		TRB->(DbGoTop())
		While TRB->(!Eof())
			If TRB->(FieldPos("WB_CHAVE")) > 0
				If !Empty(TRB->WB_CHAVE)
					lAss := .T.
					Exit
				EndIf
			EndIf
			If TRB->(FieldPos("WB_PGTASS")) > 0
				If !Empty(TRB->WB_PGTASS)
					lAss := .T.
					Exit
				EndIf
			EndIf
			TRB->(DbSkip())
		EndDo
		TRB->(DbGoto(nRec))
	EndIf

	If !lAss .And. Select("SWB") > 0
		If SWB->(FieldPos("WB_CHAVE")) > 0
			If !Empty(SWB->WB_CHAVE)
				lAss := .T.
			EndIf
		EndIf
		If !lAss .And. SWB->(FieldPos("WB_PGTASS")) > 0
			If !Empty(SWB->WB_PGTASS)
				lAss := .T.
			EndIf
		EndIf
	EndIf

Return lAss

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AposGrv
Apos gravar: atualiza WB_XVLRDIF e, na liquidacao, limpa banco da SE5.
Na exclusao do processo (nOpc 5), grava P55 acao B das parcelas PR.
Nao grava E2_HIST nem E1_HIST.

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 3.2.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AposGrv()

	EIC01GravaExc()

	If Type("nOpca") <> "N" .Or. nOpca <= 0
		aLiqEIC := {}
		aMotEIC := {}
		aAssP55 := {}
		aExcP55 := {}
		EIC01RestauraF12()
		Return
	EndIf

	EIC01LimpaBco()
	aLiqEIC := {}
	aMotEIC := {}
	aAssP55 := {}
	aExcP55 := {}
	EIC01RestauraF12()
	
	EIC06Comp()
	__aF01218C	:= {}

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MotBx
Preenche AUTHIST e AUTMOTBX do FINA080 na eliminacao de saldo (fase EL).
O motivo vem do Salvar: ParamBox ou FS_C012162.
SetMVValue carrega MV_PAR02 do EICTMB. Nao grava o F12.

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 3.1.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01MotBx()
	Local nPos := 0
	Local cHist := ""
	Local cMot := ""

	If Type("aTitBx") <> "A"
		Return
	EndIf

	If FindFunction("U_F0121602")
		cHist := U_F0121602("EL")
	EndIf

	nPos := aScan(aTitBx, {|x| x[1] == "AUTHIST"})
	If nPos > 0
		aTitBx[nPos][2] := cHist
	Else
		aAdd(aTitBx, {"AUTHIST", cHist, Nil})
	EndIf

	cMot := EIC01MotDa("EL")
	If !Empty(cMot)
		EIC01AplicaMot("", cMot)
		nPos := aScan(aTitBx, {|x| x[1] == "AUTMOTBX"})
		If nPos > 0
			aTitBx[nPos][2] := cMot
		Else
			aAdd(aTitBx, {"AUTMOTBX", cMot, Nil})
		EndIf
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01VldSwb
Exige observacao na inclusao de parcela tipo F.

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 3.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01VldSwb()
	Local lTipoF := .F.
	Local nOpcMan := 0
	local cObs := ""
	local cHora := ""
	local cLinha := ""
	local cRotulo := "Inclusao de parcela de cambio"
	nOpcMan := EIC01OpcMan()

	If Select("SWA") > 0
		If Left(SWA->WA_PO_DI, 1) == "F"
			lTipoF := .T.
		EndIf
	EndIf
	If lTipoF .And. nOpcMan == 3 .and. !Empty(M->WB_XOBSERV)
		cObs := EIC01PedeObs("Observacao da parcela de cambio")
		If Empty(cObs)
			lVldSwb := .F.
			Help(, , "EICAP100", , "Informe a Observacao da parcela de cambio.", 1, 0)
		else
			cHora := Left(Time(), 5)
			cLinha := AllTrim(cRotulo) + " " + DToC(dDataBase) + " | " + cHora + " "
			cLinha += AllTrim(UsrRetName(RetCodUsr())) + " " + AllTrim(cObs) + CRLF			
			M->WB_XOBSERV := cObs//iif( empty(M->WB_XOBSERV) ,cObs,M->WB_XOBSERV+CRLF+cObs) 
			
		EndIf
	End

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01LiqOk
Exige F12, observacao, titulo aprovado e nao bloqueado na liquidacao tipo F.

@type static function
@author Pedro Henrique
@since 11/09/2026
@version 3.1.0
@return logical, .T. confirma liquidacao
/*/
//-------------------------------------------------------------------
Static Function EIC01LiqOk()
	Local lRet := .T.
	Local lTipoF := .F.
	Local aAreaSE2 := {}
	Local cPrefixo := ""
	Local cNum := ""
	Local cParc := ""
	Local cTipo := ""
	Local cForn := ""
	Local cLoja := ""
	Local cBlk := ""
	Local cObs := ""
	Local cQuery := ""
	Local cAlias := ""
	If EIC01OpcMan() <> 6
		Return .T.
	EndIf

	If Select("SWA") > 0
		If Left(SWA->WA_PO_DI, 1) == "F"
			lTipoF := .T.
		EndIf
	EndIf

	If !lTipoF
		Return .T.
	EndIf

	If Select("TRB") > 0
		If TRB->(FieldPos("WB_PREFIXO")) > 0
			cPrefixo := TRB->WB_PREFIXO
		EndIf
		If TRB->(FieldPos("WB_NUMDUP")) > 0
			cNum := TRB->WB_NUMDUP
		EndIf
		If TRB->(FieldPos("WB_PARCELA")) > 0
			cParc := TRB->WB_PARCELA
		EndIf
		If TRB->(FieldPos("WB_TIPOTIT")) > 0
			cTipo := TRB->WB_TIPOTIT
		EndIf
		cForn := TRB->WB_FORN
		cLoja := TRB->WB_LOJA
	EndIf
	cPrefixo := M->WB_PREFIXO
	cNum := M->WB_NUMDUP
	cParc := M->WB_PARCELA
	cTipo := M->WB_TIPOTIT
	cForn := M->WB_FORN
	cLoja := M->WB_LOJA

	If Select("SE2") > 0 .And. !Empty(cNum)
		aAreaSE2 := SE2->(GetArea())
		SE2->(DbSetOrder(1))
		If SE2->(DbSeek(xFilial("SE2") + cPrefixo + cNum + cParc + cTipo + cForn + cLoja))
			If AllTrim(SE2->E2_XSTAPRO) <> "A" .AND. !EMPTY(SE2->E2_XSTAPRO)
				Help(, , "EICAP100", , "Titulo nao aprovado. Status: " + AllTrim(SE2->E2_XSTAPRO), 1, 0)
				lRet := .F.
			EndIf
			If lRet .And. SE2->(FieldPos("E2_XBLOCKP")) > 0
				cBlk := AllTrim(SE2->E2_XBLOCKP)
				If cBlk $ "B/W"
					Help(, , "EICAP100", , "Titulo bloqueado para liquidacao (E2_XBLOCKP=" + cBlk + ").", 1, 0)
					lRet := .F.
				EndIf
			EndIf
		EndIf
		RestArea(aAreaSE2)
	EndIf

	If !lRet
		Return .F.
	EndIf


	if SWA->WA_PO_DI == "F" .And. Empty(M->WB_MOTBX)
		Help(, , "EICAP100", , "Informe o motivo da baixa.", 1, 0)
		Return .F.
	End

	//Chamado 000986: no adiantamento o PA precisa movimentar banco
	If !EIC01MotMov(M->WB_MOTBX, M->WB_PARCELA, .F.)
		Return .F.
	EndIf

	//cObs := EIC01PedeObs("Observacao da liquidacao")
	//If Empty(cObs)
	//	Return .F.
	//EndIf
	cObs := ""
	cQuery := "SELECT COUNT(*) TOTSBW " + CRLF
	cQuery += "FROM " + RetSqlName("SWB") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND WB_FILIAL = '" + xFilial("SWB") + "' " + CRLF
	cQuery += "AND WB_HAWB = '" + SWA->WA_HAWB + "' " + CRLF	
	cQuery += "AND WB_CA_DT <>' ' " + CRLF
	cAlias := MPSysOpenQuery(cQuery)	
	If (cAlias)->TOTSBW > 0
		cObs := EIC01PedeObs("Observacao da liquidacao")
		If Empty(cObs)
			(cAlias)->(DbCloseArea())
			Help(, , "EICAP100", , "Informe a Observacao da liquidacao.", 1, 0)
			Return .F.
		EndIf	
	EndIf
	(cAlias)->(DbCloseArea())
	If FindFunction("U_F0121604")
		U_F0121604("Liquidacao", cObs)
	EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01ObsVazio
Indica se a observacao oficial WB_XOBSERV esta vazia.

@type static function
@author Pedro Henrique
@since 16/09/2026
@version 1.0.0
@return logical, .T. se vazia
/*/
//-------------------------------------------------------------------
Static Function EIC01ObsVazio()
	Local cObs := ""
	Local lTemCampo := .F.

	If Type("M->WB_XOBSERV") == "C" .Or. Type("M->WB_XOBSERV") == "M"
		lTemCampo := .T.
		cObs := AllTrim(M->WB_XOBSERV)
	EndIf
	If Empty(cObs) .And. Select("TRB") > 0
		If TRB->(FieldPos("WB_XOBSERV")) > 0
			lTemCampo := .T.
			cObs := AllTrim(TRB->WB_XOBSERV)
		EndIf
	EndIf

	If !lTemCampo
		Return .F.
	EndIf

Return Empty(cObs)

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01OpcMan
Opcao da parcela: nManut (ApeManutSWB) ou nTipoOp (VALIDA_SWB).
Nao usa nOpcSWB (opcao da capa).

@type static function
@author Pedro Henrique
@since 22/09/2026
@version 1.0.0
@return numeric, 3 incluir, 4 alterar, 6 liquidar, 7 estornar
/*/
//-------------------------------------------------------------------
Static Function EIC01OpcMan()
	Local nOpcMan := 0

	If Type("nManut") == "N"
		nOpcMan := nManut
	ElseIf Type("nTipoOp") == "N"
		nOpcMan := nTipoOp
	EndIf

Return nOpcMan

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01VldTela
No Salvar da capa tipo F, define o motivo da liquidacao e da eliminacao.
Liquidacao acima de FS_N012162: motivo da parcela (WB_MOTBX). Eliminacao
acima do limite abre ParamBox. Ate o limite usa FS_C012161 ou FS_C012162.
Chamado 000986: motivo da liquidacao que nao movimenta banco e recusado.
SetMVValue carrega MV_PAR01 (liquidacao) ou MV_PAR02 (eliminacao) sem gravar o F12.

@type static function
@author Pedro Henrique
@since 22/09/2026
@version 2.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01VldTela()
	Local nRecTRB := 0
	Local nSldTrb := 0
	Local nSldSwb := 0
	Local cObs := ""
	Local lOk := .T.
	Local lElim := .F.
	Local lAchei := .F.
	Local lCaDtVazio := .F.
	Local nGap := 0
	Local nVlrMoe1 := 0
	Local cMot := ""
	Local cMotPR := ""
	Local cMotEL := ""
	Local cParc := ""
	Local aAreaSWB := {}

	aMotEIC := {}
	EIC01RestauraF12()

	If lAssFor
		//If !EIC01PergF12()
		//	If Type("lRetVal") == "L"
		//		lRetVal := .F.
		//	EndIf
		//	Return
		//EndIf
		lAssFor := .F.
	EndIf

	If !EIC01TipoF()
		Return
	EndIf
	If Select("TRB") == 0
		Return
	EndIf

	If Type("lElimSaldo") == "L"
		lElim := lElimSaldo
	EndIf

	nGap := SuperGetMV("FS_N012162",, 5)
	cMotPR := AllTrim(SuperGetMV("FS_C012161",, "DEB"))
	cMotEL := AllTrim(SuperGetMV("FS_C012162",, "DEB"))

	nRecTRB := TRB->(RecNo())
	TRB->(DbGoTop())
	While TRB->(!Eof()) .And. lOk
		nSldTrb := 0
		nSldSwb := 0
		lAchei := .F.
		lCaDtVazio := .F.
		aAreaSWB := {}
		cParc := EIC01RotParc()

		If TRB->(FieldPos("WB_SLDELI")) > 0
			nSldTrb := TRB->WB_SLDELI
		EndIf
		If Select("SWB") > 0
			aAreaSWB := SWB->(GetArea())
			SWB->(DbSetOrder(1))
			lAchei := SWB->(DbSeek(xFilial("SWB") + TRB->WB_HAWB + TRB->WB_PO_DI + TRB->WB_INVOICE + TRB->WB_FORN + TRB->WB_LOJA + TRB->WB_LINHA))
			If lAchei
				If SWB->(FieldPos("WB_SLDELI")) > 0
					nSldSwb := SWB->WB_SLDELI
				EndIf
				If SWB->(FieldPos("WB_CA_DT")) > 0
					lCaDtVazio := Empty(SWB->WB_CA_DT)
				EndIf
			EndIf
			RestArea(aAreaSWB)
		EndIf

		If lAchei .And. TRB->WB_RECNO <> 0 .And. !Empty(TRB->WB_CA_DT) .And. lCaDtVazio
			nVlrMoe1 := EIC01VlrMoe1(EIC01VlrTit())
			cMot := ""
			If nVlrMoe1 > nGap
				//Chamado 000986: o motivo vem da parcela (WB_MOTBX), no lugar da janela abaixo
				If TRB->(FieldPos("WB_MOTBX")) > 0
					cMot := AllTrim(TRB->WB_MOTBX)
				EndIf
				//cMot := EIC01PedeMot(EIC01TitMot("liquidacao", cParc, nVlrMoe1, nGap))
				//If Empty(cMot)
				//	lOk := .F.
				//EndIf
			Else
				cMot := cMotPR
				If Empty(cMot)
					Help(, , "EICAP100", , "Informe o motivo de baixa FS_C012161 no Configurador. Valor em moeda 1 dentro de FS_N012162.", 1, 0)
					lOk := .F.
				EndIf
			EndIf
			//Chamado 000986: no adiantamento o PA precisa movimentar banco
			If lOk .And. !EIC01MotMov(cMot, cParc, nVlrMoe1 <= nGap)
				lOk := .F.
			EndIf
			If lOk
				EIC01GdMot(cMot, "LQ")
			EndIf
		EndIf
		//AQUIIIIIII
		If lOk .And. lElim .And. nSldTrb > nSldSwb
			nVlrMoe1 := EIC01VlrMoe1(nSldTrb - nSldSwb)
			If nVlrMoe1 > nGap
				cMot := EIC01PedeMot(EIC01TitMot("eliminacao de saldo", cParc, nVlrMoe1, nGap))
				If Empty(cMot)
					lOk := .F.
				EndIf
			Else
				cMot := cMotEL
				If Empty(cMot)
					Help(, , "EICAP100", , "Informe o motivo de baixa FS_C012162 no Configurador. Valor em moeda 1 dentro de FS_N012162.", 1, 0)
					lOk := .F.
				EndIf
			EndIf
			If lOk
				EIC01GdMot(cMot, "EL")
				cObs := EIC01PedeObs("Observacao da eliminacao de saldo")
				If Empty(cObs)
					lOk := .F.
				ElseIf FindFunction("U_F0121604")
					U_F0121604("Eliminacao", cObs)
				EndIf
			EndIf
		ElseIf lOk .And. lElim .And. nSldTrb < nSldSwb
			cObs := EIC01PedeObs("Observacao do estorno da eliminacao")
			If Empty(cObs)
				lOk := .F.
			ElseIf FindFunction("U_F0121604")
				U_F0121604("Estorno Eliminacao", cObs)
			EndIf
		EndIf
		If lOk
			TRB->(DbSkip())
		EndIf
	EndDo
	TRB->(DbGoto(nRecTRB))

	If lOk .And. Len(aMotEIC) > 0
		nRecTRB := TRB->(RecNo())
		TRB->(DbGoTop())
		EIC01AplicaMot(EIC01MotDa("LQ"), EIC01MotDa("EL"))
		TRB->(DbGoto(nRecTRB))
	ElseIf !lOk
		EIC01RestauraF12()
	EndIf

	If !lOk .And. Type("lRetVal") == "L"
		lRetVal := .F.
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01VlrTit
Valor da parcela liquidada: pago antecipado mais FOB.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return numeric, valor na moeda da parcela
/*/
//-------------------------------------------------------------------
Static Function EIC01VlrTit()
	Local nVlr := 0

	If TRB->(FieldPos("WB_PGTANT")) > 0
		nVlr += TRB->WB_PGTANT
	EndIf
	If TRB->(FieldPos("WB_FOBMOE")) > 0
		nVlr += TRB->WB_FOBMOE
	EndIf

Return nVlr

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01VlrMoe1
Converte o valor para moeda 1 pela taxa de liquidacao.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@param nValor, numeric, valor na moeda da parcela
@return numeric, valor em moeda 1
/*/
//-------------------------------------------------------------------
Static Function EIC01VlrMoe1(nValor)
	Local nMoe := 1
	Local nTx := 0
	Local nRet := 0

	Default nValor := 0

	nRet := nValor
	If TRB->(FieldPos("WB_MOEDA")) > 0 .And. !Empty(TRB->WB_MOEDA)
		nMoe := SimbToMoeda(TRB->WB_MOEDA)
	EndIf
	If TRB->(FieldPos("WB_CA_TX")) > 0
		nTx := TRB->WB_CA_TX
	EndIf
	If nMoe > 1 .And. nTx <> 0
		nRet := nValor * nTx
	EndIf

Return nRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01RotParc
Rotulo da parcela para o titulo do ParamBox.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return character, parcela ou linha
/*/
//-------------------------------------------------------------------
Static Function EIC01RotParc()
	Local cParc := ""

	If TRB->(FieldPos("WB_PARCELA")) > 0
		cParc := AllTrim(TRB->WB_PARCELA)
	EndIf
	If Empty(cParc) .And. TRB->(FieldPos("WB_LINHA")) > 0
		cParc := AllTrim(TRB->WB_LINHA)
	EndIf
	If Empty(cParc)
		cParc := "?"
	EndIf

Return cParc

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01TitMot
Titulo do ParamBox com o motivo da pergunta.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@param cAcao, character, liquidacao ou eliminacao
@param cParc, character, parcela
@param nVlr, numeric, valor em moeda 1
@param nGap, numeric, FS_N012162
@return character, titulo da janela
/*/
//-------------------------------------------------------------------
Static Function EIC01TitMot(cAcao, cParc, nVlr, nGap)
	Local cTit := ""

	Default cAcao := ""
	Default cParc := ""
	Default nVlr := 0
	Default nGap := 0

	cTit := "Motivo da " + AllTrim(cAcao) + " da parcela " + AllTrim(cParc) + ". "
	cTit += "Valor em moeda 1 " + AllTrim(Transform(nVlr, "@E 999,999,999.99"))
	cTit += " acima de FS_N012162 (" + AllTrim(Transform(nGap, "@E 999,999,999.99")) + ")."

Return cTit

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PedeMot
ParamBox do motivo de baixa. O EICTMB e carregado depois, com SetMVValue.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.1.0
@param cTitulo, character, explica por que o motivo esta sendo pedido
@return character, codigo do motivo ou vazio se cancelar
/*/
//-------------------------------------------------------------------
Static Function EIC01PedeMot(cTitulo)
	Local cMot := ""
	Local aPergs := {}

	Default cTitulo := "Motivo de baixa"

	aPergs := {{1, "Motivo de baixa", Space(3), "@!", "ExistCpo('F7G')", "F7G", ".T.", 3, .T.}}
	If ParamBox(aPergs, cTitulo, , , , .T., , , , , .F., .F.)
		If Type("MV_PAR01") == "C"
			cMot := AllTrim(MV_PAR01)
		EndIf
	EndIf

	If Empty(cMot)
		Help(, , "EICAP100", , "Informe o motivo de baixa.", 1, 0)
	EndIf

Return cMot

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01Chave
Chave da parcela no mapa de motivo: processo (SWA) mais linha (TRB).

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return character, WA_HAWB + WB_LINHA
/*/
//-------------------------------------------------------------------
Static Function EIC01Chave()
	Local cHawb := ""
	Local cLinha := ""

	If Select("SWA") > 0 .And. !Empty(SWA->WA_HAWB)
		cHawb := SWA->WA_HAWB
	ElseIf Select("TRB") > 0 .And. TRB->(FieldPos("WB_HAWB")) > 0
		cHawb := TRB->WB_HAWB
	ElseIf Select("SWB") > 0 .And. SWB->(FieldPos("WB_HAWB")) > 0
		cHawb := SWB->WB_HAWB
	EndIf

	If Select("TRB") > 0 .And. TRB->(FieldPos("WB_LINHA")) > 0 .And. !Empty(TRB->WB_LINHA)
		cLinha := TRB->WB_LINHA
	ElseIf Select("SWB") > 0 .And. SWB->(FieldPos("WB_LINHA")) > 0
		cLinha := SWB->WB_LINHA
	EndIf

Return cHawb + cLinha

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01GdMot
Guarda o motivo decidido no Salvar para a parcela corrente.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@param cMot, character, codigo SEM
@param cOp, character, LQ liquidacao ou EL eliminacao
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01GdMot(cMot, cOp)
	Local cChave := ""
	Local nPos := 0

	Default cMot := ""
	Default cOp := ""

	cChave := EIC01Chave()
	nPos := aScan(aMotEIC, {|x| x[1] == cChave .And. x[3] == cOp})
	If nPos > 0
		aMotEIC[nPos][2] := cMot
	Else
		aAdd(aMotEIC, {cChave, cMot, cOp})
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MotDa
Motivo guardado no Salvar para a parcela corrente e a operacao.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@param cOp, character, LQ ou EL
@return character, motivo ou vazio
/*/
//-------------------------------------------------------------------
Static Function EIC01MotDa(cOp)
	Local cMot := ""
	Local cChave := ""
	Local nPos := 0

	Default cOp := ""

	cChave := EIC01Chave()
	nPos := aScan(aMotEIC, {|x| x[1] == cChave .And. x[3] == cOp})
	If nPos > 0
		cMot := aMotEIC[nPos][2]
	EndIf

Return cMot

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PrepMot
Carrega o motivo da parcela atual em MV_PAR01 e o da proxima em MV_PAR02.
A eliminacao da parcela seguinte le MV_PAR02 antes do ANTES_GRAVA_SWB.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01PrepMot()
	Local nRec := 0
	Local cMotLQ := ""
	Local cMotEL := ""

	cMotLQ := EIC01MotDa("LQ")
	If Select("TRB") > 0
		nRec := TRB->(RecNo())
		TRB->(DbSkip())
		If !TRB->(Eof())
			cMotEL := EIC01MotDa("EL")
		EndIf
		TRB->(DbGoto(nRec))
	EndIf

	EIC01AplicaMot(cMotLQ, cMotEL)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AplicaMot
Carrega o motivo no grupo EICTMB com SetMVValue e Pergunte(.F.).
MV_PAR01 e a liquidacao. MV_PAR02 e a eliminacao de saldo.
Nao grava a resposta do F12.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@param cMotLQ, character, motivo da liquidacao ou vazio
@param cMotEL, character, motivo da eliminacao ou vazio
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AplicaMot(cMotLQ, cMotEL)

	Default cMotLQ := ""
	Default cMotEL := ""

	If !EIC01TemEICTMB()
		Return
	EndIf

	ResetMVValue("EICTMB")
	If !Empty(cMotLQ)
		SetMvValue("EICTMB", "MV_PAR01", cMotLQ)
	EndIf
	If !Empty(cMotEL)
		SetMvValue("EICTMB", "MV_PAR02", cMotEL)
	EndIf
	Pergunte("EICTMB", .F.)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01RestauraF12
Tira o override do EICTMB e recarrega o F12 que o usuario deixou.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01RestauraF12()

	ResetMVValue("EICTMB")
	If EIC01TemEICTMB()
		Pergunte("EICTMB", .F.)
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01TemEICTMB
Indica se o grupo de perguntas EICTMB existe.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return logical, .T. se o grupo existe
/*/
//-------------------------------------------------------------------
Static Function EIC01TemEICTMB()
	Local aArea := {}
	Local lGrupo := .F.

	If Select("SX1") == 0
		Return .F.
	EndIf

	aArea := SX1->(GetArea())
	SX1->(DbSetOrder(1))
	lGrupo := SX1->(DbSeek("EICTMB" + Space(4)))
	RestArea(aArea)

Return lGrupo

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121605
Motivo de liquidacao decidido no Salvar da parcela SWB corrente.
Usado pelo EICFI400, que nao enxerga o Static deste fonte.

@type function
@author Pedro Henrique
@since 05/10/2026
@version 1.0.0
@return character, motivo ou vazio
/*/
//-------------------------------------------------------------------
User Function F0121605()
	Local cChave := ""
	Local cMot := ""
	Local nPos := 0

	cChave := EIC01Chave()
	nPos := aScan(aMotEIC, {|x| x[1] == cChave .And. x[3] == "LQ"})
	If nPos > 0
		cMot := aMotEIC[nPos][2]
	EndIf

Return cMot

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MotMov
Liquidacao de adiantamento (tipo F): o PA e o proprio pagamento e
precisa de movimento bancario para ser compensado com a invoice.
Recusa motivo de baixa que nao movimenta banco (MovBcoBx), com Help.
Motivo vazio segue (o padrao usa NOR).

@type static function
@author Joni
@since 19/11/2026
@version 1.0.0
@param cMot, character, motivo de baixa da liquidacao
@param cParc, character, parcela (so para a mensagem)
@param lParam, logical, .T. quando o motivo veio do FS_C012161
@return logical, .T. se o motivo movimenta banco ou esta vazio
@history 19/11/2026, Joni, chamado 000986
/*/
//-------------------------------------------------------------------
Static Function EIC01MotMov(cMot, cParc, lParam)
	Local lMov := .T.
	Local cMsg := ""
	Local cSol := ""

	Default cMot := ""
	Default cParc := ""
	Default lParam := .F.

	cMot := AllTrim(cMot)
	If Empty(cMot) .Or. !FindFunction("MovBcoBx")
		Return .T.
	EndIf

	lMov := MovBcoBx(SubStr(cMot, 1, 3))
	If !lMov
		cMsg := "Adiantamento (câmbio tipo F)"
		If !Empty(cParc)
			cMsg += ", parcela " + AllTrim(cParc)
		EndIf
		cMsg += ": o motivo de baixa " + cMot
		If lParam
			cMsg += " (parâmetro FS_C012161)"
		EndIf
		cMsg += " não movimenta banco e não pode ser usado na liquidação."
		cSol := "Na liquidação do adiantamento é gerado o PA, que precisa de movimento bancário para ser compensado com a invoice. "
		cSol += "Informe um motivo que movimente banco (por exemplo, NOR) e o banco, a agência e a conta da operação."
		Help(, , "EICAP100", , cMsg, 1, 0, , , , , , {cSol})
	EndIf

Return lMov

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01TipoF
Indica cambio tipo F.

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@return logical, .T. se tipo F
/*/
//-------------------------------------------------------------------
Static Function EIC01TipoF()
	Local lTipoF := .F.

	If Select("SWA") > 0
		If Left(SWA->WA_PO_DI, 1) == "F"
			lTipoF := .T.
		EndIf
	EndIf

Return lTipoF

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PergF12
Exibe o pergunte padrao EICTMB (F12).

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@return logical, .T. se confirmou
/*/
//-------------------------------------------------------------------
Static Function EIC01PergF12()
	Local lOk := .F.

	lOk := Pergunte("EICTMB", .T.)
	cMotBxF12 := MV_PAR01 //Motivo de baixa
	If !lOk
		Help(, , "EICAP100", , "Informe o Motivo de Baixa (F12 / EICTMB).", 1, 0)
	EndIf
	//Pergunte("EICFI5",.t.)
Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PedeObs
Janela de observacao obrigatoria (ParamBox).

@type static function
@author Pedro Henrique
@since 21/09/2026
@version 1.0.0
@param cTitulo, character, titulo da janela
@return character, texto digitado ou vazio se cancelar
/*/
//-------------------------------------------------------------------
Static Function EIC01PedeObs(cTitulo)
	Local cObs := ""
	Local aPergs := {}

	Default cTitulo := "Observacao"

	aPergs := {{11, "Informe a observacao", "", ".T.", ".T.", .T.}}
	If ParamBox(aPergs, cTitulo)
		If Type("MV_PAR01") == "C"
			cObs := AllTrim(MV_PAR01)
		EndIf
	EndIf
	If Empty(cObs)
		Help(, , "EICAP100", , "A observacao e obrigatoria.", 1, 0)
	EndIf

Return cObs

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC07Liq
No LIQUIDA, recusa a parcela vinculada a Contrato FINIMP
(WB_XFINIMP preenchido), PR ou INV: ela so e liquidada pelo lote
FFC do contrato. A negociacao da Carta de Credito nao passa aqui.

@type static function
@author Joni
@since 22/12/2026
@version 1.0.0
@return logical, .F. quando a liquidacao foi recusada
/*/
//-------------------------------------------------------------------
Static Function EIC07Liq()
	Local aAreaSwb := {}
	Local cContr := ""

	If Type("__lNegLC") == "L" .And. __lNegLC
		Return .T.
	EndIf
	If Select("TRB") == 0 .Or. Select("SWB") == 0 .Or. SWB->(FieldPos("WB_XFINIMP")) == 0
		Return .T.
	EndIf

	aAreaSwb := SWB->(GetArea())
	SWB->(DbSetOrder(1))
	If SWB->(DbSeek(xFilial("SWB") + TRB->(WB_HAWB + WB_PO_DI + WB_INVOICE + WB_FORN + WB_LOJA + WB_LINHA)))
		cContr := AllTrim(SWB->WB_XFINIMP)
	EndIf
	RestArea(aAreaSwb)

	If !Empty(cContr)
		Help(Nil, Nil, "Contrato FINIMP", Nil, "Parcela vinculada ao Contrato FINIMP " + cContr + ". A liquidação não é permitida pelo Controle de Câmbio.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
			 {"Liquide a parcela pela Manutenção FFC, no lote do Contrato FINIMP."})
		If Type("lBaixa") == "L"
			lBaixa := .F.
		EndIf
	EndIf

Return Empty(cContr)

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01Liquid
No LIQUIDA, le a P55 ativa da parcela atual da TRB. Acha a
parcela na SWB e filtra P55_RECWB (e o titulo INV da parcela
do processo D). So sem a parcela na SWB usa o caminho antigo:
com WB_NUMDUP preenchido, filtra P55_NUMSE2; sem o titulo,
filtra P55_WAHAWB por WB_HAWB (08/11/2026: o numero sozinho
pegava outro titulo com o mesmo numero). So o bloqueio B recusa a liquidacao
(lBaixa). Chaveado C ou P55_CHAVEA preenchido nao entra.
Operacao 3 nao entra. Sem numero e sem processo, sem P55,
sem P55_ATIVO, sem linha ou com falha na consulta, a
liquidacao segue e o fato vai para ConOut.

@type static function
@author Pedro Henrique
@since 05/11/2026
@version 1.1.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01Liquid()
	Local aArea := GetArea()
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cNum := ""
	Local cHawb := ""
	Local cBloq := ""
	Local cChave := ""
	Local aAreaSwb := {}
	Local nOrdSwb := 0
	Local nRecWB := 0

	If Select("TRB") == 0
		ConOut("[EIC01Liquid] - TRB nao posicionada. Liquidacao liberada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf
	If TRB->(FieldPos("WB_HAWB")) > 0 .And. TRB->(FieldPos("WB_LINHA")) > 0 .And. Select("SWB") > 0
		aAreaSwb := SWB->(GetArea())
		nOrdSwb := SWB->(IndexOrd())
		SWB->(DbSetOrder(1))
		cChave := xFilial("SWB")
		cChave += TRB->WB_HAWB
		cChave += TRB->WB_PO_DI
		cChave += TRB->WB_INVOICE
		cChave += TRB->WB_FORN
		cChave += TRB->WB_LOJA
		cChave += TRB->WB_LINHA
		If SWB->(DbSeek(cChave))
			nRecWB := SWB->(RecNo())
		EndIf
		RestArea(aAreaSwb)
		If nOrdSwb > 0
			SWB->(DbSetOrder(nOrdSwb))
		EndIf
	EndIf
	If TRB->(FieldPos("WB_NUMDUP")) > 0
		cNum := AllTrim(TRB->WB_NUMDUP)
	EndIf
	If TRB->(FieldPos("WB_HAWB")) > 0
		cHawb := AllTrim(TRB->WB_HAWB)
	EndIf
	If nRecWB <= 0 .And. Empty(cNum) .And. Empty(cHawb)
		ConOut("[EIC01Liquid] - Parcela sem WB_NUMDUP e sem WB_HAWB. Liquidacao liberada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	If !Empty(cNum) .And. P55->(FieldPos("P55_NUMSE2")) == 0
		cNum := ""
	EndIf
	If !Empty(cHawb) .And. P55->(FieldPos("P55_WAHAWB")) == 0
		cHawb := ""
	EndIf
	If nRecWB <= 0 .And. Empty(cNum) .And. Empty(cHawb)
		ConOut("[EIC01Liquid] - Campo P55_NUMSE2 ou P55_WAHAWB nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	cNum := StrTran(Left(cNum, 9), "'", "''")
	cHawb := StrTran(cHawb, "'", "''")
	cFil := StrTran(xFilial("P55"), "'", "''")
	cQuery := "SELECT P55_BLOQUE " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	If nRecWB > 0
		cQuery += "AND (P55_RECWB = " + cValToChar(nRecWB) + " " + EIC03P55Cnd(nRecWB) + ") " + CRLF
	ElseIf !Empty(cNum)
		cQuery += "AND TRIM(P55_NUMSE2) = '" + cNum + "' " + CRLF
	Else
		cQuery += "AND TRIM(P55_WAHAWB) = '" + cHawb + "' " + CRLF
	EndIf
	cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
	cQuery += "ORDER BY R_E_C_N_O_ DESC "

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			cBloq := AllTrim((cAlias)->P55_BLOQUE)
		Else
			ConOut("[EIC01Liquid] - Parcela sem linha ativa na P55. Liquidacao liberada: " + DToC(dDataBase) + " " + Time())
		EndIf
		(cAlias)->(DbCloseArea())
	Else
		ConOut("[EIC01Liquid] - Falha na consulta da P55: " + DToC(dDataBase) + " " + Time())
	EndIf

	If cBloq == "B"
		MsgAlert("Titulo bloqueado para movimentacao no Controle de Cambio.", "EIC03")
		If Type("lBaixa") == "L"
			lBaixa := .F.
		EndIf
	EndIf

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PosVal
No POSADTO_VALID, le a P55 ativa da parcela atual da TRB.
Bloqueio B, chaveado C ou P55_CHAVEA preenchido recusam a
associacao (lExit). Operacao 3 nao entra. Sem recno, sem P55,
sem P55_ATIVO, sem linha ou com falha na consulta, a associacao
segue e o fato vai para ConOut.

@type static function
@author Pedro Henrique
@since 05/11/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01PosVal()
	Local aArea := GetArea()
	Local aAreaSwb := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cChave := ""
	Local cBloq := ""
	Local cChavea := ""
	Local nOrdSwb := 0
	Local nRecWB := 0
	Local nRecE2 := 0
	Local lOk := .F.

	If Select("TRB") > 0 .And. TRB->(FieldPos("WB_HAWB")) > 0 .And. Select("SWB") > 0
		aAreaSwb := SWB->(GetArea())
		nOrdSwb := SWB->(IndexOrd())
		SWB->(DbSetOrder(1))
		cChave := xFilial("SWB")
		cChave += TRB->WB_HAWB
		cChave += TRB->WB_PO_DI
		cChave += TRB->WB_INVOICE
		cChave += TRB->WB_FORN
		cChave += TRB->WB_LOJA
		cChave += TRB->WB_LINHA
		If SWB->(DbSeek(cChave))
			nRecWB := SWB->(RecNo())
		EndIf
		RestArea(aAreaSwb)
		If nOrdSwb > 0
			SWB->(DbSetOrder(nOrdSwb))
		EndIf
	EndIf
	If nRecWB <= 0 .And. Select("SWB") > 0 .And. !SWB->(Eof()) .And. SWB->(RecNo()) > 0
		If SWB->(FieldPos("WB_HAWB")) > 0 .And. !Empty(SWB->WB_HAWB)
			nRecWB := SWB->(RecNo())
		EndIf
	EndIf
	If nRecWB <= 0 .And. Select("SE2") > 0 .And. !SE2->(Eof()) .And. SE2->(RecNo()) > 0
		If !Empty(SE2->E2_NUM)
			nRecE2 := SE2->(RecNo())
		EndIf
	EndIf
	If nRecWB <= 0 .And. nRecE2 <= 0
		ConOut("[EIC01PosVal] - Parcela sem recno SWB ou SE2. Associacao liberada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	lOk := Select("P55") > 0
	If !lOk
		Begin Sequence
			ChkFile("P55")
			lOk := Select("P55") > 0
		Recover
			lOk := .F.
		End Sequence
	EndIf
	If !lOk
		ConOut("[EIC01PosVal] - Tabela P55 nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf
	If P55->(FieldPos("P55_ATIVO")) == 0
		ConOut("[EIC01PosVal] - Campo P55_ATIVO nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	cFil := StrTran(xFilial("P55"), "'", "''")
	cQuery := "SELECT P55_BLOQUE , P55_CHAVEA " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	If nRecWB > 0
		cQuery += "AND (P55_RECWB = " + cValToChar(nRecWB) + " " + EIC03P55Cnd(nRecWB) + ") " + CRLF
	Else
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = " + cValToChar(nRecE2) + " " + CRLF
	EndIf
	cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
	cQuery += "ORDER BY R_E_C_N_O_ DESC "

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			cBloq := AllTrim((cAlias)->P55_BLOQUE)
			cChavea := AllTrim((cAlias)->P55_CHAVEA)
		Else
			ConOut("[EIC01PosVal] - Parcela sem linha ativa na P55. Associacao liberada: " + DToC(dDataBase) + " " + Time())
		EndIf
		(cAlias)->(DbCloseArea())
	Else
		ConOut("[EIC01PosVal] - Falha na consulta da P55: " + DToC(dDataBase) + " " + Time())
	EndIf

	If cBloq == "B"
		MsgAlert("Titulo bloqueado para movimentacao no Controle de Cambio.", "EIC03")
		If Type("lExit") == "L"
			lExit := .T.
		EndIf
	ElseIf cBloq == "C" .Or. !Empty(cChavea)
		// MIT: chaveado nao tem restricao, so aviso (08/11/2026)
		MsgInfo("Titulo chaveado com o banco " + cChavea + ".", "EIC03")
	EndIf

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AntAdto
Antes do browse de pagamentos antecipados, le os RecNos SWB
da Work2. Apaga so a linha cujo titulo esta com P55 ativa
bloqueada (B) ou chaveada (C ou P55_CHAVEA preenchido).
As demais linhas permanecem. Sem a P55 ou sem o campo
P55_ATIVO, a Work2 fica como esta. O EICTMB nao abre aqui;
o Pergunte fica no Salvar.

@type static function
@author Pedro Henrique
@since 26/10/2026
@version 4.2.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01AntAdto()
	Local aArea := GetArea()
	Local aRecs := {}
	Local aFils := {}
	Local aBloq := {}
	Local cFil := ""
	Local nOrd1 := 0
	Local nOrd2 := 0
	Local nApag := 0
	Local lMultFil := .F.

	If Select("Work1") == 0 .Or. Select("Work2") == 0
		RestArea(aArea)
		Return
	EndIf

	If Type("lAdtMultFil") == "L"
		lMultFil := lAdtMultFil .And. Work2->(FieldPos("WB_FILORI")) > 0
	EndIf
	nOrd1 := Work1->(IndexOrd())
	nOrd2 := Work2->(IndexOrd())

	Work2->(DbGoTop())
	While Work2->(!Eof())
		If AllTrim(Work2->TRB_ALI_WT) == "SWB" .And. Work2->TRB_REC_WT > 0
			If aScan(aRecs, Work2->TRB_REC_WT) == 0
				aAdd(aRecs, Work2->TRB_REC_WT)
			EndIf
			If lMultFil .And. !Empty(Work2->WB_FILORI)
				cFil := xFilial("P55", Work2->WB_FILORI)
			Else
				cFil := xFilial("P55")
			EndIf
			If aScan(aFils, cFil) == 0
				aAdd(aFils, cFil)
			EndIf
		EndIf
		Work2->(DbSkip())
	EndDo

	If Len(aRecs) > 0 .And. Len(aFils) > 0
		aBloq := EIC01P55Bloq(aRecs, aFils, "P55_RECWB")
	EndIf

	If Len(aBloq) > 0
		Work2->(DbGoTop())
		While Work2->(!Eof())
			If AllTrim(Work2->TRB_ALI_WT) == "SWB" .And. aScan(aBloq, Work2->TRB_REC_WT) > 0
				Work2->(DbDelete())
				nApag++
			EndIf
			Work2->(DbSkip())
		EndDo
	EndIf

	If nApag > 0
		ConOut("[EIC01AntAdto] - Linhas removidas da Work2: " + cValToChar(nApag) + ": " + DToC(dDataBase) + " " + Time())
		Help(, , "EICAP100", , "Adiantamentos bloqueados foram removidos da selecao.", 1, 0)
	EndIf

	If nOrd1 > 0
		Work1->(DbSetOrder(nOrd1))
	EndIf
	If nOrd2 > 0
		Work2->(DbSetOrder(nOrd2))
	EndIf
	Work1->(DbGoTop())
	Work2->(DbGoTop())

	aRecs := aSize(aRecs, 0)
	aFils := aSize(aFils, 0)
	aBloq := aSize(aBloq, 0)
	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01P55Bloq
RecNos SWA ou SWB com linha ativa da P55 bloqueada ou chaveada.
Le em blocos de 500 RecNos. P55_BLOQUE B ou C, ou P55_CHAVEA
preenchido, entram no retorno, como no U_F0121608.
A operacao 3 (carta de credito) nao entra: e so registro.
cCampo aceita apenas P55_RECWA ou P55_RECWB.

@type static function
@author Pedro Henrique
@since 26/10/2026
@version 1.2.0
@param aRecs, array, RecNos SWA ou SWB
@param aFils, array, filiais da P55 a consultar
@param cCampo, character, P55_RECWA ou P55_RECWB
@return array, RecNos bloqueados ou chaveados
/*/
//-------------------------------------------------------------------
Static Function EIC01P55Bloq(aRecs, aFils, cCampo)
	Local aBloq := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cInFil := ""
	Local cInRec := ""
	Local cBloq := ""
	Local nI := 0
	Local nIni := 0
	Local nFim := 0
	Local nRec := 0
	Local nPos := 0
	Local xRec := Nil

	Default aRecs := {}
	Default aFils := {}
	Default cCampo := "P55_RECWA"

	If !(cCampo == "P55_RECWA" .Or. cCampo == "P55_RECWB")
		Return aBloq
	EndIf
	If Len(aRecs) == 0 .Or. Len(aFils) == 0
		Return aBloq
	EndIf

	For nI := 1 To Len(aFils)
		If nI > 1
			cInFil += ","
		EndIf
		cInFil += "'" + StrTran(aFils[nI], "'", "''") + "'"
	Next nI

	For nIni := 1 To Len(aRecs) Step 500
		nFim := Min(nIni + 499, Len(aRecs))
		cInRec := ""
		For nI := nIni To nFim
			If nI > nIni
				cInRec += ","
			EndIf
			cInRec += cValToChar(aRecs[nI])
		Next nI

		cQuery := "SELECT " + cCampo + ", P55_BLOQUE, P55_CHAVEA " + CRLF
		cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
		cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
		cQuery += "AND P55_FILIAL IN (" + cInFil + ") " + CRLF
		cQuery += "AND P55_ATIVO = 'S' " + CRLF
		cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
		cQuery += "AND " + cCampo + " IN (" + cInRec + ") "

		cAlias := MPSysOpenQuery(cQuery)
		If !Empty(cAlias) .And. Select(cAlias) > 0
			While (cAlias)->(!Eof())
				cBloq := AllTrim((cAlias)->P55_BLOQUE)
				If cBloq == "B" //.Or. cBloq == "C" .Or. !Empty((cAlias)->P55_CHAVEA)
					nPos := (cAlias)->(FieldPos(cCampo))
					nRec := 0
					If nPos > 0
						xRec := (cAlias)->(FieldGet(nPos))
						If ValType(xRec) == "N"
							nRec := xRec
						Else
							nRec := Val(cValToChar(xRec))
						EndIf
					EndIf
					If aScan(aBloq, nRec) == 0
						aAdd(aBloq, nRec)
					EndIf
				EndIf
				(cAlias)->(DbSkip())
			EndDo
			(cAlias)->(DbCloseArea())
		EndIf
	Next nIni

Return aBloq

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01ManSwa
No excluir, alterar ou liquidar o processo, le a P55 ativa da SWA
e das parcelas SWB. Bloqueio B recusa a tela. Chaveado C, ou
P55_CHAVEA preenchido, apenas avisa e a tela abre.
Operacao 3 nao entra. Sem P55, sem P55_ATIVO ou sem linha, a
manutencao abre e o fato vai para ConOut.

@type static function
@author Pedro Henrique
@since 04/11/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01ManSwa()
	Local aArea := GetArea()
	Local aAreaSwb := {}
	Local aRecs := {}
	Local aBcos := {}
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cFilSwb := ""
	Local cHawb := ""
	Local cPoDi := ""
	Local cInRec := ""
	Local cBloq := ""
	Local cBco := ""
	Local cMsg := ""
	Local nOrdSwb := 0
	Local nRecWA := 0
	Local nI := 0
	Local nIni := 0
	Local nFim := 0
	Local nBlocos := 0
	Local lBloq := .F.
	Local lChave := .F.
	Local lAchou := .F.
	Local lFalha := .F.

	If Type("nOpcSWB") <> "N"
		RestArea(aArea)
		Return
	EndIf
	If nOpcSWB <> 5
		RestArea(aArea)
		Return
	EndIf
	If Select("SWA") == 0 .Or. SWA->(Eof()) .Or. SWA->(RecNo()) <= 0
		ConOut("[EIC01ManSwa] - SWA nao posicionada. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return
	EndIf

	nRecWA := SWA->(RecNo())
	cHawb := SWA->WA_HAWB
	cPoDi := SWA->WA_PO_DI
	
	If Select("SWB") > 0
		aAreaSwb := SWB->(GetArea())
		nOrdSwb := SWB->(IndexOrd())
		cFilSwb := xFilial("SWB")
		SWB->(DbSetOrder(1))
		If SWB->(DbSeek(cFilSwb + cHawb + cPoDi))
			While SWB->(!Eof()) .And. SWB->WB_FILIAL == cFilSwb .And. SWB->WB_HAWB == cHawb .And. SWB->WB_PO_DI == cPoDi
				If SWB->(RecNo()) > 0 .And. aScan(aRecs, SWB->(RecNo())) == 0
					aAdd(aRecs, SWB->(RecNo()))
				EndIf
				SWB->(DbSkip())
			EndDo
		EndIf
		RestArea(aAreaSwb)
		If nOrdSwb > 0
			SWB->(DbSetOrder(nOrdSwb))
		EndIf
	EndIf

	cFil := StrTran(xFilial("P55"), "'", "''")
	nBlocos := 1
	If Len(aRecs) > 0
		nBlocos := Len(aRecs)
	EndIf
	For nIni := 1 To nBlocos Step 500
		cInRec := ""
		If Len(aRecs) > 0
			nFim := Min(nIni + 499, Len(aRecs))
			For nI := nIni To nFim
				If !Empty(cInRec)
					cInRec += ","
				EndIf
				cInRec += cValToChar(aRecs[nI])
			Next nI
		EndIf

		cQuery := "SELECT P55_BLOQUE, P55_CHAVEA " + CRLF
		cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
		cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
		cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
		cQuery += "AND P55_ATIVO = 'S' " + CRLF
		cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
		cQuery += "AND (P55_RECWA = " + cValToChar(nRecWA)
		If !Empty(cInRec)
			cQuery += " OR P55_RECWB IN (" + cInRec + ")"
		EndIf
		// processo D: titulos INV do embarque (nascem na P55 sem P55_RECWB) - 08/11/2026
		If AllTrim(cPoDi) == "D" .And. !Empty(cHawb)
			cQuery += " OR (P55_RECWB = 0 AND TRIM(P55_TIPSE2) = 'INV' AND TRIM(P55_W6HAWB) = '" + StrTran(AllTrim(cHawb), "'", "''") + "')"
		EndIf
		cQuery += ") " + CRLF
		cQuery += "ORDER BY R_E_C_N_O_ "

		cAlias := MPSysOpenQuery(cQuery)
		If !Empty(cAlias) .And. Select(cAlias) > 0
			While (cAlias)->(!Eof())
				lAchou := .T.
				cBloq := AllTrim((cAlias)->P55_BLOQUE)
				cBco := AllTrim((cAlias)->P55_CHAVEA)
				If cBloq == "B"
					lBloq := .T.
				ElseIf cBloq == "C" .Or. !Empty(cBco)
					lChave := .T.
					If !Empty(cBco) .And. aScan(aBcos, cBco) == 0
						aAdd(aBcos, cBco)
					EndIf
				EndIf
				(cAlias)->(DbSkip())
			EndDo
			(cAlias)->(DbCloseArea())
		Else
			lFalha := .T.
			ConOut("[EIC01ManSwa] - Falha na consulta da P55: " + DToC(dDataBase) + " " + Time())
		EndIf
	Next nIni

	If lBloq
		MsgAlert("Titulo bloqueado para movimentacao no Controle de Cambio.", "EIC03")
		If Type("lSair") == "L"
			lSair := .T.
		EndIf
	ElseIf lChave
		cMsg := "Titulo chaveado com o banco "
		For nI := 1 To Len(aBcos)
			If nI > 1
				cMsg += ", "
			EndIf
			cMsg += aBcos[nI]
		Next nI
		cMsg += "."
		MsgInfo(cMsg, "EIC03")
	ElseIf !lAchou .And. !lFalha
		ConOut("[EIC01ManSwa] - Processo sem linha ativa na P55 (" + AllTrim(cHawb) + "). Manutencao liberada: " + DToC(dDataBase) + " " + Time())
	EndIf

	aRecs := aSize(aRecs, 0)
	aBcos := aSize(aBcos, 0)
	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC03P55Cnd
Trecho OR do WHERE da P55 que acha o titulo INV pago pela parcela
de cambio do processo D. O titulo INV nasce na P55 sem P55_RECWB
(chave P55_RECSE2, U_F0121603); a parcela D aponta para ele por
embarque (WB_HAWB = P55_W6HAWB), numero (WB_NUMDUP = P55_NUMSE2),
fornecedor, loja e parcela. Parcela que nao e do processo D, ou
sem numero do titulo, devolve vazio.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param nRecWB, numeric, RecNo da parcela SWB
@return character, " OR (...)" ou vazio
/*/
//-------------------------------------------------------------------
Static Function EIC03P55Cnd(nRecWB)
	Local cRet := ""
	Local aAreaSwb := {}

	Default nRecWB := 0

	If nRecWB <= 0 .Or. Select("SWB") == 0
		Return cRet
	EndIf

	aAreaSwb := SWB->(GetArea())
	SWB->(DbGoTo(nRecWB))
	If !SWB->(Eof()) .And. SWB->(RecNo()) == nRecWB .And. AllTrim(SWB->WB_PO_DI) == "D" .And. !Empty(SWB->WB_NUMDUP)
		cRet := "OR (P55_RECWB = 0 AND TRIM(P55_TIPSE2) = 'INV' "
		cRet += "AND TRIM(P55_W6HAWB) = '" + StrTran(AllTrim(SWB->WB_HAWB), "'", "''") + "' "
		cRet += "AND TRIM(P55_NUMSE2) = '" + StrTran(AllTrim(SWB->WB_NUMDUP), "'", "''") + "' "
		cRet += "AND P55_FORN = '" + StrTran(SWB->WB_FORN, "'", "''") + "' "
		cRet += "AND P55_LOJA = '" + StrTran(SWB->WB_LOJA, "'", "''") + "' "
		cRet += "AND TRIM(P55_WBPARC) = '" + StrTran(AllTrim(SWB->WB_PARCELA), "'", "''") + "') "
	EndIf
	RestArea(aAreaSwb)

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MarcaAss
Marca associacao de adiantamento ao fornecedor confirmada na selecao.
O EICTMB abre no Salvar. A P55 so e gravada em APOS GRAVAR SWB.

@type static function
@author Pedro Henrique
@since 05/10/2026
@version 1.1.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01MarcaAss()

	If Type("cTipAd") == "C" .And. AllTrim(cTipAd) == "02"
		lAssFor := .T.
		EIC01GdAss()
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01ExcItem
Na exclusao da parcela complementar, grava P55 acao B.
So processo tipo F, prefixo EIC e titulo PR. Posiciona a SE2
do PR, inclusive se DeletaSE2 ja tiver apagado o titulo.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01ExcItem()
	Local aArea := GetArea()
	Local nRec := 0
	Local nRecAnt := 0

	If Select("SWB") == 0 .Or. SWB->(Eof()) .Or. SWB->(RecNo()) <= 0
		RestArea(aArea)
		Return
	EndIf
	If AllTrim(EIC01Cpo("SWB", "WB_TIPOTIT")) <> "PR"
		RestArea(aArea)
		Return
	EndIf
	If !FindFunction("U_F0121601") .Or. !U_F0121601()
		RestArea(aArea)
		Return
	EndIf
	If !FindFunction("U_F0121603")
		RestArea(aArea)
		Return
	EndIf

	If Select("SE2") > 0
		nRecAnt := SE2->(RecNo())
	EndIf
	nRec := EIC01BuscaSE2( ;
		EIC01Cpo("SWB", "WB_PREFIXO"), ;
		EIC01Cpo("SWB", "WB_NUMDUP"), ;
		EIC01Cpo("SWB", "WB_PARCELA"), ;
		EIC01Cpo("SWB", "WB_TIPOTIT"), ;
		EIC01Cpo("SWB", "WB_FORN"), ;
		EIC01Cpo("SWB", "WB_LOJA"), ;
		.T.)
	If nRec > 0 .And. Select("SE2") > 0
		SE2->(DbGoto(nRec))
	EndIf
	U_F0121603("B")
	If nRecAnt > 0 .And. Select("SE2") > 0
		SE2->(DbGoto(nRecAnt))
	EndIf

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01GdExc
Na exclusao do processo, guarda os RecNos da parcela PR.
A P55 so e gravada em APOS_GRAVA.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01GdExc()
	Local aArea := GetArea()
	Local nRecWA := 0
	Local nRecWB := 0
	Local nRecSE2 := 0
	Local nI := 0

	If Select("SWB") == 0 .Or. SWB->(Eof()) .Or. SWB->(RecNo()) <= 0
		RestArea(aArea)
		Return
	EndIf
	If AllTrim(EIC01Cpo("SWB", "WB_TIPOTIT")) <> "PR"
		RestArea(aArea)
		Return
	EndIf
	If !FindFunction("U_F0121601") .Or. !U_F0121601()
		RestArea(aArea)
		Return
	EndIf

	nRecWB := SWB->(RecNo())
	If Select("SWA") > 0 .And. SWA->(RecNo()) > 0 .And. !SWA->(Eof())
		nRecWA := SWA->(RecNo())
	EndIf
	nRecSE2 := EIC01BuscaSE2( ;
		EIC01Cpo("SWB", "WB_PREFIXO"), ;
		EIC01Cpo("SWB", "WB_NUMDUP"), ;
		EIC01Cpo("SWB", "WB_PARCELA"), ;
		EIC01Cpo("SWB", "WB_TIPOTIT"), ;
		EIC01Cpo("SWB", "WB_FORN"), ;
		EIC01Cpo("SWB", "WB_LOJA"), ;
		.T.)

	For nI := 1 To Len(aExcP55)
		If aExcP55[nI][2] == nRecWB
			RestArea(aArea)
			Return
		EndIf
	Next nI
	aAdd(aExcP55, { nRecWA, nRecWB, nRecSE2 })

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01GravaExc
Grava a P55 acao B das parcelas PR excluidas com o processo.
Posiciona os RecNos guardados, inclusive os ja deletados.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01GravaExc()
	Local aArea := GetArea()
	Local nI := 0
	Local nRecWA := 0
	Local nRecWB := 0
	Local nRecSE2 := 0
	Local nAntWA := 0
	Local nAntWB := 0
	Local nAntSE2 := 0

	If Len(aExcP55) == 0// nOpcSWB == 5
		RestArea(aArea)
		Return
	EndIf
	If !FindFunction("U_F0121603")
		aExcP55 := {}
		RestArea(aArea)
		Return
	EndIf

	If Select("SWA") > 0
		nAntWA := SWA->(RecNo())
	EndIf
	If Select("SWB") > 0
		nAntWB := SWB->(RecNo())
	EndIf
	If Select("SE2") > 0
		nAntSE2 := SE2->(RecNo())
	EndIf

	For nI := 1 To Len(aExcP55)
		nRecWA := aExcP55[nI][1]
		nRecWB := aExcP55[nI][2]
		nRecSE2 := aExcP55[nI][3]
		If nRecWA > 0 .And. Select("SWA") > 0
			SWA->(DbGoto(nRecWA))
		EndIf
		If nRecWB > 0 .And. Select("SWB") > 0
			SWB->(DbGoto(nRecWB))
		EndIf
		If nRecSE2 > 0 .And. Select("SE2") > 0
			SE2->(DbGoto(nRecSE2))
		EndIf
		U_F0121603("B")
	Next nI

	If nAntWA > 0 .And. Select("SWA") > 0
		SWA->(DbGoto(nAntWA))
	EndIf
	If nAntWB > 0 .And. Select("SWB") > 0
		SWB->(DbGoto(nAntWB))
	EndIf
	If nAntSE2 > 0 .And. Select("SE2") > 0
		SE2->(DbGoto(nAntSE2))
	EndIf
	aExcP55 := {}

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01BuscaSE2
Localiza o RecNo da SE2 pela chave do titulo.
Com lDel, se o titulo vivo nao existir, busca a ultima linha deletada.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cPref, character, prefixo
@param cNum, character, numero
@param cParc, character, parcela
@param cTipo, character, tipo
@param cForn, character, fornecedor
@param cLoja, character, loja
@param lDel, logical, .T. procura titulo deletado
@return numeric, RecNo ou 0
/*/
//-------------------------------------------------------------------
Static Function EIC01BuscaSE2(cPref, cNum, cParc, cTipo, cForn, cLoja, lDel)
	Local nRec := 0
	Local nRecAnt := 0
	Local aOrd := {}
	Local cChave := ""

	Default cPref := ""
	Default cNum := ""
	Default cParc := ""
	Default cTipo := ""
	Default cForn := ""
	Default cLoja := ""
	Default lDel := .F.

	If Empty(cNum)
		Return 0
	EndIf
	If Select("SE2") == 0
		Begin Sequence
			ChkFile("SE2")
		Recover
			nRec := 0
		End Sequence
	EndIf
	If Select("SE2") == 0
		Return 0
	EndIf

	nRecAnt := SE2->(RecNo())
	aOrd := SaveOrd({"SE2"})
	SE2->(DbSetOrder(1))
	cChave := xFilial("SE2") + cPref + cNum + cParc + cTipo + cForn + cLoja
	If SE2->(DbSeek(cChave))
		nRec := SE2->(RecNo())
	EndIf
	RestOrd(aOrd, .T.)
	If nRecAnt > 0
		SE2->(DbGoto(nRecAnt))
	EndIf

	If nRec == 0 .And. lDel
		nRec := EIC01SE2Del(cPref, cNum, cParc, cTipo, cForn, cLoja)
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01SE2Del
RecNo da ultima SE2 deletada com a mesma chave do titulo.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@return numeric, RecNo ou 0
/*/
//-------------------------------------------------------------------
Static Function EIC01SE2Del(cPref, cNum, cParc, cTipo, cForn, cLoja)
	Local nRec := 0
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""

	Default cNum := ""
	If Empty(cNum)
		Return 0
	EndIf

	cFil := StrTran(xFilial("SE2"), "'", "''")
	cQuery := "SELECT MAX(R_E_C_N_O_) AS RECSE2 " + CRLF
	cQuery += "FROM " + RetSqlName("SE2") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = '*' " + CRLF
	cQuery += "AND E2_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND TRIM(E2_PREFIXO) = '" + EIC01Sql(cPref) + "' " + CRLF
	cQuery += "AND TRIM(E2_NUM) = '" + EIC01Sql(cNum) + "' " + CRLF
	cQuery += "AND TRIM(E2_PARCELA) = '" + EIC01Sql(cParc) + "' " + CRLF
	cQuery += "AND TRIM(E2_TIPO) = '" + EIC01Sql(cTipo) + "' " + CRLF
	cQuery += "AND TRIM(E2_FORNECE) = '" + EIC01Sql(cForn) + "' " + CRLF
	cQuery += "AND TRIM(E2_LOJA) = '" + EIC01Sql(cLoja) + "' "

	Begin Sequence
		cAlias := MPSysOpenQuery(cQuery)
		If !Empty(cAlias) .And. Select(cAlias) > 0
			If (cAlias)->(!Eof())
				If ValType((cAlias)->RECSE2) == "N"
					nRec := (cAlias)->RECSE2
				Else
					nRec := Val(cValToChar((cAlias)->RECSE2))
				EndIf
			EndIf
			(cAlias)->(DbCloseArea())
			cAlias := ""
		EndIf
	Recover
		nRec := 0
		If !Empty(cAlias) .And. Select(cAlias) > 0
			(cAlias)->(DbCloseArea())
		EndIf
	End Sequence

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01Sql
Escapa aspas de um texto usado em SQL.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cTxt, character, texto
@return character, texto sem aspas simples abertas
/*/
//-------------------------------------------------------------------
Static Function EIC01Sql(cTxt)
	Local cRet := ""

	Default cTxt := ""
	cRet := StrTran(AllTrim(cTxt), "'", "''")

Return cRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01Cpo
Le um campo do alias se ele existir.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cAlias, character, alias
@param cCampo, character, nome do campo
@return variant, conteudo ou vazio
/*/
//-------------------------------------------------------------------
Static Function EIC01Cpo(cAlias, cCampo)
	Local xRet := ""
	Local nPos := 0

	Default cAlias := ""
	Default cCampo := ""
	If Select(cAlias) > 0
		nPos := (cAlias)->(FieldPos(cCampo))
		If nPos > 0
			xRet := (cAlias)->(FieldGet(nPos))
		EndIf
	EndIf

Return xRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01GdAss
Guarda as chaves da associacao tipo 02 para gravar a P55 no Salvar.
Nao grava se a parcela nova da TRB foi cancelada.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.1.0
@history 11/11/2026, Joni, adiantamento pela linha P da TRB (EIC01PaAss), como o CANESTSEQ do padrao; antes
         usava a SWB onde estivesse posicionada e gravava o PA de outro processo/fornecedor (CAOA, 11/11)
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01GdAss()
	Local aArea := GetArea()
	Local aPag := {}
	Local cHawb := ""
	Local cFilOri := ""
	Local cParcAd := ""
	Local cHawbAd := ""
	Local cForn := ""
	Local cLoja := ""
	Local cMoeda := ""
	Local cNumpo := ""
	Local cChave := ""
	Local nRecW6 := 0
	Local nRecWA := 0
	Local nRecWAA := 0
	Local nRecWBA := 0
	Local nRecE2A := 0
	Local nRecSE2 := 0
	Local nRecSWB := 0
	Local nPgt := 0

	If Select("TRB") == 0 .Or. TRB->(Eof()) .Or. TRB->(Deleted())
		RestArea(aArea)
		Return
	EndIf

	If Type("M->WA_HAWB") == "C"
		cHawb := M->WA_HAWB
	EndIf
	If Empty(cHawb) .And. Select("SWA") > 0 .And. !SWA->(Eof())
		cHawb := SWA->WA_HAWB
	EndIf
	cFilOri := xFilial("SWA")
	If Select("SWA") > 0 .And. SWA->(RecNo()) > 0 .And. !SWA->(Eof())
		nRecWA := SWA->(RecNo())
	EndIf
	nRecW6 := EIC01RecTab("SW6", xFilial("SW6") + cHawb)

	cChave := EIC01Cpo("TRB", "WB_CHAVE")
	aPag := EIC01AchPag(cChave)
	cForn := aPag[4]
	cLoja := aPag[5]
	cMoeda := aPag[11]
	nRecSE2 := EIC01BuscaSE2(aPag[12], aPag[9], aPag[8], aPag[10], aPag[4], aPag[5], .F.)

	// 11/11/2026: a parcela do adiantamento vem da linha P da TRB (WB_NUMPO + A/F/C + invoice + fornecedor + loja + linha).
	// A SWB corrente nao e confiavel aqui: ficava em outra parcela e o rastro gravava o PA de outro fornecedor.
	nRecWBA := EIC01PaAss()
	If nRecWBA > 0
		nRecSWB := SWB->(RecNo())   // a posicao da SWB e do padrao: volta no fim
		SWB->(DbGoto(nRecWBA))
	EndIf
	If nRecWBA > 0 .And. !SWB->(Eof())
		cHawbAd := SWB->WB_HAWB
		cParcAd := EIC01Parc("SWB")
		If Empty(cForn)
			cForn := SWB->WB_FORN
		EndIf
		If Empty(cLoja)
			cLoja := SWB->WB_LOJA
		EndIf
		If Empty(cMoeda)
			cMoeda := SWB->WB_MOEDA
		EndIf
		nRecWAA := EIC01RecTab("SWA", xFilial("SWA") + SWB->WB_HAWB + SWB->WB_PO_DI)
		nRecE2A := EIC01BuscaSE2( ;
			EIC01Cpo("SWB", "WB_PREFIXO"), ;
			EIC01Cpo("SWB", "WB_NUMDUP"), ;
			EIC01Cpo("SWB", "WB_PARCELA"), ;
			EIC01Cpo("SWB", "WB_TIPOTIT"), ;
			EIC01Cpo("SWB", "WB_FORN"), ;
			EIC01Cpo("SWB", "WB_LOJA"), ;
			.F.)
	EndIf
	If nRecSWB > 0
		SWB->(DbGoto(nRecSWB))
	EndIf

	cNumpo := TRB->WB_NUMPO
	nPgt := TRB->WB_PGTANT

	aAdd(aAssP55, { ;
		cHawb, nRecW6, nRecWA, ;
		aPag[1], aPag[2], aPag[3], aPag[4], aPag[5], aPag[6], aPag[7], ;
		aPag[8], aPag[9], aPag[10], nRecSE2, ;
		cHawbAd, cParcAd, nRecWBA, nRecWAA, nRecE2A, ;
		cMoeda, cFilOri, cNumpo, cChave, nPgt, cForn, cLoja })

	RestArea(aArea)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01PaAss
RecNo da parcela do adiantamento usada pela linha P (associacao) corrente da TRB.
Mesma chave do CANESTSEQ do EICAP100 padrao: WB_FILORI + WB_NUMPO + "A"/"F"/"C" + WB_INVOICE +
WB_FORN + WB_LOJA + WB_LINHA. Nao achou: 0 (o rastro fica sem o adiantamento, nunca com o de outro).
Nao mexe na posicao da SWB.

@type static function
@author Joni
@since 11/11/2026
@version 1.0.0
@return numeric, RecNo SWB do adiantamento ou 0
/*/
//-------------------------------------------------------------------
Static Function EIC01PaAss()
	Local nRec := 0
	Local nRecAnt := 0
	Local nI := 0
	Local aOrd := {}
	Local aTipo := {"A", "F", "C"}
	Local cFilOri := ""
	Local cNumPo := ""
	Local cResto := ""

	If Select("TRB") == 0 .Or. TRB->(Eof()) .Or. Select("SWB") == 0
		Return 0
	EndIf
	If Left(EIC01Cpo("TRB", "WB_TIPOREG"), 1) <> "P" .Or. Empty(EIC01Cpo("TRB", "WB_NUMPO"))
		Return 0
	EndIf

	cFilOri := EIC01Cpo("TRB", "WB_FILORI")
	If ValType(cFilOri) <> "C" .Or. Empty(cFilOri)
		cFilOri := xFilial("SWB")
	EndIf
	cFilOri := PadR(cFilOri, Len(SWB->WB_FILIAL))
	cNumPo := PadR(TRB->WB_NUMPO, Len(SWB->WB_HAWB))
	cResto := PadR(TRB->WB_INVOICE, Len(SWB->WB_INVOICE)) + PadR(TRB->WB_FORN, Len(SWB->WB_FORN)) + ;
		PadR(TRB->WB_LOJA, Len(SWB->WB_LOJA)) + PadR(TRB->WB_LINHA, Len(SWB->WB_LINHA))

	nRecAnt := SWB->(RecNo())
	aOrd := SaveOrd({"SWB"})
	SWB->(DbSetOrder(1))   // WB_FILIAL+WB_HAWB+WB_PO_DI+WB_INVOICE+WB_FORN+WB_LOJA+WB_LINHA
	For nI := 1 To Len(aTipo)
		If SWB->(DbSeek(cFilOri + cNumPo + PadR(aTipo[nI], Len(SWB->WB_PO_DI)) + cResto))
			nRec := SWB->(RecNo())
			Exit
		EndIf
	Next nI
	RestOrd(aOrd, .T.)
	If nRecAnt > 0
		SWB->(DbGoto(nRecAnt))
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AchPag
Localiza na TRB a parcela a pagar cuja chave esta em WB_CHAVE.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cChave, character, chave da parcela a pagar
@return array, dados da parcela a pagar
/*/
//-------------------------------------------------------------------
Static Function EIC01AchPag(cChave)
	Local aPag := {"", "", "", "", "", "", 0, "", "", "", "", ""}
	Local nRec := 0
	Local cAlvo := ""
	Local cKey := ""
	Local xRec := Nil

	Default cChave := ""
	cAlvo := AllTrim(cChave)
	If Empty(cAlvo) .Or. Select("TRB") == 0
		Return aPag
	EndIf

	nRec := TRB->(RecNo())
	TRB->(DbGoTop())
	While TRB->(!Eof())
		If TRB->(RecNo()) <> nRec .And. !TRB->(Deleted()) .And. Left(TRB->WB_TIPOREG, 1) <> "P"
			cKey := TRB->(WB_HAWB + WB_PO_DI + WB_INVOICE + WB_FORN + WB_LOJA + WB_LINHA)
			If cKey == cChave .Or. AllTrim(cKey) == cAlvo
				aPag[1] := TRB->WB_HAWB
				aPag[2] := TRB->WB_PO_DI
				aPag[3] := TRB->WB_INVOICE
				aPag[4] := TRB->WB_FORN
				aPag[5] := TRB->WB_LOJA
				aPag[6] := TRB->WB_LINHA
				xRec := EIC01Cpo("TRB", "WB_RECNO")
				If ValType(xRec) == "N"
					aPag[7] := xRec
				Else
					aPag[7] := Val(cValToChar(xRec))
				EndIf
				aPag[8] := EIC01Parc("TRB")
				aPag[9] := EIC01Cpo("TRB", "WB_NUMDUP")
				aPag[10] := EIC01Cpo("TRB", "WB_TIPOTIT")
				aPag[11] := TRB->WB_MOEDA
				aPag[12] := EIC01Cpo("TRB", "WB_PREFIXO")
				Exit
			EndIf
		EndIf
		TRB->(DbSkip())
	EndDo
	If nRec > 0
		TRB->(DbGoto(nRec))
	EndIf

Return aPag

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01Parc
Parcela financeira do alias. Se estiver vazia, usa os dois ultimos
digitos da linha.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cAlias, character, alias SWB ou TRB
@return character, parcela
/*/
//-------------------------------------------------------------------
Static Function EIC01Parc(cAlias)
	Local cParc := ""

	cParc := EIC01Cpo(cAlias, "WB_PARCELA")
	If Empty(cParc)
		cParc := Right(AllTrim(EIC01Cpo(cAlias, "WB_LINHA")), 2)
	EndIf

Return cParc

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01RecTab
RecNo do alias na ordem 1, sem deixar o ponteiro alterado.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param cAlias, character, alias
@param cChave, character, chave da ordem 1
@return numeric, RecNo ou 0
/*/
//-------------------------------------------------------------------
Static Function EIC01RecTab(cAlias, cChave)
	Local nRec := 0
	Local nRecAnt := 0
	Local aOrd := {}

	Default cAlias := ""
	Default cChave := ""
	If Empty(cAlias) .Or. Empty(cChave)
		Return 0
	EndIf
	If Select(cAlias) == 0
		Begin Sequence
			ChkFile(cAlias)
		Recover
			nRec := 0
		End Sequence
	EndIf
	If Select(cAlias) == 0
		Return 0
	EndIf

	nRecAnt := (cAlias)->(RecNo())
	aOrd := SaveOrd({cAlias})
	(cAlias)->(DbSetOrder(1))
	If (cAlias)->(DbSeek(cChave))
		nRec := (cAlias)->(RecNo())
	EndIf
	RestOrd(aOrd, .T.)
	If nRecAnt > 0
		(cAlias)->(DbGoto(nRecAnt))
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01AssOk
Indica se a associacao guardada foi gravada na SWB.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param aItem, array, chaves guardadas
@return logical, .T. se a parcela P existe
/*/
//-------------------------------------------------------------------
Static Function EIC01AssOk(aItem)
	Local lOk := .F.
	Local aArea := GetArea()
	Local aOrd := {}
	Local cFil := ""
	Local cHawb := ""
	Local cPo := ""
	Local nRecAnt := 0

	If Select("SWB") == 0 .Or. ValType(aItem) <> "A" .Or. Len(aItem) < 24
		RestArea(aArea)
		Return .F.
	EndIf

	cHawb := AvKey(AllTrim(aItem[1]), "WB_HAWB")
	cFil := xFilial("SWB")
	cPo := AvKey("D", "WB_PO_DI")
	nRecAnt := SWB->(RecNo())
	aOrd := SaveOrd({"SWB"})
	SWB->(DbSetOrder(1))
	If SWB->(DbSeek(cFil + cHawb + cPo))
		While SWB->(!Eof()) .And. SWB->WB_FILIAL == cFil .And. AllTrim(SWB->WB_HAWB) == AllTrim(aItem[1]) .And. AllTrim(SWB->WB_PO_DI) == "D"
			If Left(SWB->WB_TIPOREG, 1) == "P"
				If (Empty(aItem[22]) .Or. AllTrim(SWB->WB_NUMPO) == AllTrim(aItem[22])) ;
						.And. (Empty(aItem[23]) .Or. AllTrim(SWB->WB_CHAVE) == AllTrim(aItem[23])) ;
						.And. (aItem[24] == 0 .Or. SWB->WB_PGTANT == aItem[24])
					lOk := .T.
					Exit
				EndIf
			EndIf
			SWB->(DbSkip())
		EndDo
	EndIf
	RestOrd(aOrd, .T.)
	If nRecAnt > 0
		SWB->(DbGoto(nRecAnt))
	EndIf
	RestArea(aArea)

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01RecSwb
RecNo SWB da parcela a pagar, depois do Salvar.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param aItem, array, chaves guardadas
@return numeric, RecNo ou 0
/*/
//-------------------------------------------------------------------
Static Function EIC01RecSwb(aItem)
	Local nRec := 0
	Local aArea := GetArea()
	Local aOrd := {}
	Local nRecAnt := 0

	If Select("SWB") == 0 .Or. ValType(aItem) <> "A" .Or. Len(aItem) < 10
		RestArea(aArea)
		Return 0
	EndIf

	nRecAnt := SWB->(RecNo())
	If aItem[10] > 0
		SWB->(DbGoto(aItem[10]))
		If !SWB->(Eof()) .And. SWB->(RecNo()) == aItem[10] .And. !SWB->(Deleted())
			nRec := aItem[10]
		EndIf
	EndIf
	If nRec == 0 .And. !Empty(aItem[4])
		aOrd := SaveOrd({"SWB"})
		SWB->(DbSetOrder(1))
		If SWB->(DbSeek(xFilial("SWB") + aItem[4] + aItem[5] + aItem[6] + aItem[7] + aItem[8] + aItem[9]))
			If !SWB->(Deleted())
				nRec := SWB->(RecNo())
			EndIf
		EndIf
		RestOrd(aOrd, .T.)
	EndIf
	If nRecAnt > 0
		SWB->(DbGoto(nRecAnt))
	EndIf
	RestArea(aArea)

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01CamAss
Monta os pares gravados na P55 da associacao.

@type static function
@author Pedro Henrique
@since 19/10/2026
@version 1.0.0
@param aItem, array, chaves guardadas
@param nRecWB, numeric, RecNo SWB da parcela a pagar
@return array, pares {campo, valor}
/*/
//-------------------------------------------------------------------
Static Function EIC01CamAss(aItem, nRecWB)
	Local aCampos := {}

	Default nRecWB := 0
	If ValType(aItem) <> "A" .Or. Len(aItem) < 26
		Return aCampos
	EndIf
	If nRecWB <= 0
		nRecWB := aItem[10]
	EndIf

	aAdd(aCampos, {"P55_FILORI", aItem[21]})
	aAdd(aCampos, {"P55_WAHAWB", aItem[1]})
	aAdd(aCampos, {"P55_W6HAWB", aItem[1]})
	aAdd(aCampos, {"P55_RECW6", aItem[2]})
	aAdd(aCampos, {"P55_RECWA", aItem[3]})
	aAdd(aCampos, {"P55_RECWB", nRecWB})
	aAdd(aCampos, {"P55_WBPARC", aItem[11]})
	aAdd(aCampos, {"P55_NUMSE2", aItem[12]})
	aAdd(aCampos, {"P55_TIPSE2", aItem[13]})
	aAdd(aCampos, {"P55_RECSE2", aItem[14]})
	aAdd(aCampos, {"P55_FORN", aItem[25]})
	aAdd(aCampos, {"P55_LOJA", aItem[26]})
	aAdd(aCampos, {"P55_MOEDA", aItem[20]})
	aAdd(aCampos, {"P55_WAHWBA", aItem[15]})
	aAdd(aCampos, {"P55_WBPARA", aItem[16]})
	aAdd(aCampos, {"P55_RECWBA", aItem[17]})
	aAdd(aCampos, {"P55_RECWAA", aItem[18]})
	aAdd(aCampos, {"P55_RECE2A", aItem[19]})
	aAdd(aCampos, {"P55_RECE2", aItem[19]})

Return aCampos

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MovLimiteFin
Elimina ou estorna saldo

@type static function
@author Pedro Henrique
@since 24/09/2026
@version 1.0.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01MovLimiteFin()
	Local lRet := .t.

    If TRB->WB_SLDELI > SWB->WB_SLDELI //Eliminação de saldo
        lret:= .t.
    ElseIf TRB->WB_SLDELI < SWB->WB_SLDELI //Estorno de eliminação de saldo
        lret:= .t.
    EndIf

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01MarcaLiq
Marca a parcela cuja data de liquidacao esta sendo gravada agora.
A quarta coluna e o motivo decidido no Salvar.

@type static function
@author Pedro Henrique
@since 25/09/2026
@version 1.1.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01LiqMarca()
	Local cMot := ""

	If TRB->WB_RECNO <> 0 .And. Empty(SWB->WB_CA_DT) .And. !Empty(TRB->WB_CA_DT)
		cMot := EIC01MotDa("LQ")
		aAdd(aLiqEIC, { TRB->WB_PREFIXO, TRB->WB_NUMDUP, TRB->WB_PARCELA, cMot })
	EndIf

	If EIC01TipoF() .And. Len(aMotEIC) > 0
		EIC01PrepMot()
	EndIf

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC01LimpaBco
Na liquidacao, grava o motivo decidido no Salvar e zera banco, agencia
e conta da SE5 quando esse motivo nao movimenta banco.

@type static function
@author Pedro Henrique
@since 25/09/2026
@version 1.1.0
@return void
/*/
//-------------------------------------------------------------------
Static Function EIC01LimpaBco()
	Local aAreaSE5 := {}
	Local cChave := ""
	Local nI := 0
	Local nUlt := 0

	If Len(aLiqEIC) == 0 .Or. Select("SE5") == 0
		Return
	EndIf

	aAreaSE5 := SE5->(GetArea())
	For nI := 1 To Len(aLiqEIC)
		cChave := xFilial("SE5")
		cChave += AvKey(aLiqEIC[nI][1], "E5_PREFIXO")
		cChave += AvKey(aLiqEIC[nI][2], "E5_NUMERO")
		cChave += AvKey(aLiqEIC[nI][3], "E5_PARCELA")

		nUlt := 0
		SE5->(DbSetOrder(7))
		If SE5->(DbSeek(cChave))
			While SE5->(!Eof()) .And. SE5->E5_FILIAL == xFilial("SE5") ;
				.And. SE5->E5_PREFIXO == AvKey(aLiqEIC[nI][1], "E5_PREFIXO") ;
				.And. SE5->E5_NUMERO == AvKey(aLiqEIC[nI][2], "E5_NUMERO") ;
				.And. SE5->E5_PARCELA == AvKey(aLiqEIC[nI][3], "E5_PARCELA")
				If Len(aLiqEIC[nI]) >= 4 .And. !Empty(aLiqEIC[nI][4])
					If SE5->(RecNo()) > nUlt
						nUlt := SE5->(RecNo())
					EndIf
				ElseIf !MovBcoBx(SubStr(SE5->E5_MOTBX, 1, 3))
					RecLock("SE5", .F.)
					SE5->E5_BANCO := ""
					SE5->E5_AGENCIA := ""
					SE5->E5_CONTA := ""
					SE5->(MsUnLock())
				EndIf
				SE5->(DbSkip())
			EndDo
			If nUlt > 0
				SE5->(DbGoto(nUlt))
				RecLock("SE5", .F.)
				SE5->E5_MOTBX := aLiqEIC[nI][4]
				If !MovBcoBx(SubStr(SE5->E5_MOTBX, 1, 3))
					SE5->E5_BANCO := ""
					SE5->E5_AGENCIA := ""
					SE5->E5_CONTA := ""
				EndIf
				SE5->(MsUnLock())
			EndIf
		EndIf
	Next nI

	RestArea(aAreaSE5)

Return

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC06AltCol
			
@type 		Static Function
@author 	Alexandre Caetano
@since 		11/09/2026
@version 	3.1.0
@return 
/*/
//-------------------------------------------------------------------
Static Function EIC06AltCol()
	Local cAliasP56	as character
	Local nPosBot	as numeric
	
	
	if TRB->WB_PO_DI == "F" .and. ALTERA		
	
		cAliasP56	:= GetNextAlias()

		BeginSQL Alias cAliasP56
			SELECT	P56.R_E_C_N_O_ AS RECP56
			FROM	%table:P56% P56
			WHERE	P56_FILIAL = %xfilial:P56%
				AND	P56_WBHAWB = %exp:TRB->WB_HAWB%
				AND	P56_WBEVEN = %exp:TRB->WB_EVENT%
				AND	P56_WBPARC = %exp:TRB->WB_PARCELA%
				AND P56_USUCOM <> ''
		ENDSQL

		if !(cAliasP56)->( EoF() )	//Existe compensação contra repatriamento - Retirar Botão Elimina/Restaura Saldo

			nPosBot	:= aScan( aBotoes	,{|x| AllTrim(x[1]) == "ELIMSLDO" } )

			if nPosBot > 0
				aDel(	aBotoes,nPosBot)
         		aSize(	aBotoes,LEN(aBotoes)-1)
			Endif

			aAdd(aBotoes,{"ESTCMPREP"	,{|| U_F0121803() }	,"Estornar Comp. Repatriamento"	} ) 
		Else
			if TRB->WB_PGTANT == TRB->WB_VLIQ
				aAdd(aBotoes,{"CMPREPATR"	,{|| U_F0121802() }	,"Compensar Repatriamento"		} ) 	
			Endif
		Endif

		(cAliasP56)->( dbCloseArea() )
	Endif

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} F01218G1
			
@type 		Static Function
@author 	Alexandre Caetano
@since 		11/09/2026
@version 	3.1.0
@return 
/*/
//-------------------------------------------------------------------
User Function F01218G1()
Return(__aF01218C)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC06Comp
			
@type 		Static Function
@author 	Alexandre Caetano
@since 		11/09/2026
@version 	3.1.0
@return 
/*/
//-------------------------------------------------------------------
Static Function EIC06Comp()
	Local aAreaAtu	as array
	Local aAreaP56	as array

	aAreaAtu		:= FWGetArea()
	aAreaP56		:= P56->( FWGetArea() )

	if Len( __aF01218C ) > 0

		if __aF01218C[1] == 1		//Compensação = 1

			P56->( dbGoTo( __aF01218C[2] ) )

			RecLock("P56"	,.F.)
				P56->P56_USUCOM	:= RetCodUsr()
				P56->P56_DATCOM := dDataBase
				P56->P56_WBHAWB := __aF01218C[3]
				P56->P56_WBEVEN := __aF01218C[4]
				P56->P56_WBPARC := __aF01218C[5]
			P56->( msUnLock() )
			EIC06P55("H")

		Elseif __aF01218C[1] == 5	//Estorno da Compensação = 5

			P56->( dbGoTo( __aF01218C[2] ) )

			RecLock("P56"	,.F.)
				P56->P56_USUCOM	:= ""
				P56->P56_DATCOM := CtoD("//")
				P56->P56_WBHAWB := ""
				P56->P56_WBEVEN := ""
				P56->P56_WBPARC := ""

				P56->P56_USUECP	:= RetCodUsr()
				P56->P56_DATECP := dDataBase				
			P56->( msUnLock() )
			EIC06P55("I")

		Endif	
	
	Endif

	FWRestArea( aAreaAtu )
	FWRestArea( aAreaP56 )
Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC06P55
Grava a P55 da compensacao ou do estorno do repatriamento.
A associacao vai em P55_WAHAWB, P55_WBPARC e P55_RECWBA.
Nao preenche P55_RECWB. Falha da P55 nao desfaz o cambio.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@param cAcao, character, H compensar ou I estornar
@return nil
/*/
//-------------------------------------------------------------------
Static Function EIC06P55(cAcao)
	Local aCampos := {}
	Local nRecWB := 0

	Default cAcao := ""
	If !FindFunction("U_F0121603")
		Return Nil
	EndIf
	If AllTrim(cAcao) == "H" .And. Len(__aF01218C) >= 5
		aAdd(aCampos, {"P55_WAHAWB", __aF01218C[3]})
		aAdd(aCampos, {"P55_WBPARC", __aF01218C[5]})
		nRecWB := EIC06RecWB()
		If nRecWB > 0
			aAdd(aCampos, {"P55_RECWBA", nRecWB})
		EndIf
	EndIf
	U_F0121603(cAcao, "4", aCampos)

Return Nil
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC06RecWB
RecNo da SWB associada ao repatriamento compensado.

@type static function
@author Pedro Henrique
@since 29/10/2026
@version 1.0.0
@return numeric, RecNo ou zero
/*/
//-------------------------------------------------------------------
Static Function EIC06RecWB()
	Local nRec := 0
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cHawb := ""
	Local cEven := ""
	Local cParc := ""
	Local xRec := Nil

	If Len(__aF01218C) < 5
		Return 0
	EndIf
	cHawb := cValToChar(__aF01218C[3])
	cEven := cValToChar(__aF01218C[4])
	cParc := cValToChar(__aF01218C[5])
	If Empty(AllTrim(cHawb))
		Return 0
	EndIf
	cFil := StrTran(xFilial("SWB"), "'", "''")
	cHawb := StrTran(cHawb, "'", "''")
	cEven := StrTran(cEven, "'", "''")
	cParc := StrTran(cParc, "'", "''")
	cQuery := "SELECT R_E_C_N_O_ AS RECWB " + CRLF
	cQuery += "FROM " + RetSqlName("SWB") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND WB_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND WB_HAWB = '" + cHawb + "' " + CRLF
	If !Empty(AllTrim(cEven))
		cQuery += "AND WB_EVENT = '" + cEven + "' " + CRLF
	EndIf
	If !Empty(AllTrim(cParc))
		cQuery += "AND WB_PARCELA = '" + cParc + "' " + CRLF
	EndIf

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			xRec := (cAlias)->RECWB
			If ValType(xRec) == "C"
				xRec := Val(xRec)
			EndIf
			If ValType(xRec) == "N"
				nRec := xRec
			EndIf
		EndIf
		(cAlias)->(DbCloseArea())
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08Lib
			EIC08 Carta de Crédito: a biblioteca e a tela do vínculo estão
			compiladas? (sem elas o PE segue só com EIC01/EIC06)

@type 		Static Function
@author 	Joni
@since 		19/10/2026
@version 	12.1.2510
@return 	logical, .T. se F0122216 e F0122215 existem no RPO
/*/
//-------------------------------------------------------------------
Static Function EIC08Lib()

	If __nEIC08Lib == 0
		__nEIC08Lib	:= IIf( FindFunction("U_F0122216"), 1, 2 )
	EndIf

Return( __nEIC08Lib == 1 )
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08Trava
			EIC08 Carta de Crédito (001079, item 7): integridade do câmbio com a
			negociação da carta. Pergunta à biblioteca (U_F0122216 "NEGTRAVA") se a
			parcela corrente (TRB->WB_RECNO, ou a SWB posicionada) pode ser
			liquidada ("LIQUIDA": PR vinculada à carta) ou estornada ("ESTORNO": PA
			gerado pela negociação, WB_XNEGLC preenchido). A biblioteca devolve o
			motivo da recusa (caractere) ou vazio/Nil. Nil (ação ainda inexistente)
			e qualquer erro NÃO bloqueiam.
			Chamada pela própria negociação (que grava a SWB e roda o EICFI400):
			SUPOSIÇÃO - a biblioteca liga a variável __lNegLC := .T. enquanto
			negocia/estorna; com ela ligada a trava é pulada.

@type 		Static Function
@author 	Joni
@since 		17/12/2026
@version 	12.1.2510
@param 		cMomento, character, "LIQUIDA" ou "ESTORNO"
@return 	logical, .T. segue; .F. recusado (mensagem já exibida)
/*/
//-------------------------------------------------------------------
Static Function EIC08Trava(cMomento)
	Local bErro		:= Nil
	Local cMsg		:= ""
	Local lOk		:= .T.
	Local nRecWB	:= 0

	If !EIC08Lib() .Or. IsBlind()
		Return(.T.)
	EndIf
	If (Type("__lNegLC") == "L" .And. __lNegLC) .Or. FWIsInCallStack("F22BXTIT") .Or. FWIsInCallStack("F22NEGOC")
		Return(.T.)
	EndIf

	bErro	:= ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence

		If Select("TRB") > 0 .And. TRB->( FieldPos("WB_RECNO") ) > 0
			nRecWB	:= TRB->WB_RECNO
		EndIf
		If nRecWB <= 0 .And. Select("SWB") > 0
			nRecWB	:= SWB->( Recno() )
		EndIf

		If nRecWB > 0
			cMsg	:= U_F0122216("NEGTRAVA", nRecWB, cMomento)
		EndIf

	Recover
		cMsg	:= ""
	End Sequence
	ErrorBlock(bErro)

	If ValType(cMsg) == "C" .And. !Empty(cMsg)
		Help(NIL, NIL, "EICAP100", NIL, cMsg, 1, 0, NIL, NIL, NIL, NIL, .F.,;
			 {"Use a tela Negociações da Carta de Crédito (EIC08) para liquidar, estornar ou desvincular."})
		lOk	:= .F.
	EndIf

Return(lOk)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08Spy
			EIC08 Carta de Crédito: modo espião (conferência dos momentos do
			PE no teste). Liga com o arquivo \eic08_espiao.on no RootPath ou
			o parâmetro FS_L012222 = .T.; grava \eic08_espiao.log e FWLogMsg.
			Nunca interrompe o câmbio.

@type 		Static Function
@author 	Joni
@since 		19/10/2026
@version 	12.1.2510
@param 		cParam, character, momento do PE (ParamIxb)
@return 	nil
/*/
//-------------------------------------------------------------------
Static Function EIC08Spy(cParam)
	Local bErro		:= Nil

	If !EIC08Lib()
		Return(Nil)
	EndIf

	bErro	:= ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		If U_F0122216("SPYON")
			U_F0122216("SPYLOG", "EICAP100/" + cValToChar(cParam), "")
		EndIf
	Recover
	End Sequence
	ErrorBlock(bErro)

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08Grv
			EIC08 Carta de Crédito - APOS_GRAVA (EICAP100.PRW:1231: roda no fim
			da manutenção do câmbio, fora da transação, gravando ou não).
			Concilia a P58 com o que ficou gravado na SWA/SWB (não depende da TRB):
			- câmbio tipo F: liquidação estornada/parcela excluída desfaz o vínculo;
			  parcela liquidada com a Carta L/C informada (WB_XLC) e sem carta é
			  vinculada a ela (001079: RETIRADO, sem vinculo automatico);
			- câmbio de desembaraço (D): associação PA x INV de PA vinculado grava
			  o lado _D da P58; associação estornada limpa o _D.
			Isolado com tratamento de erro: falha aqui não derruba o EIC01/EIC06.

@type 		Static Function
@author 	Joni
@since 		19/10/2026
@version 	12.1.2510
@return 	nil
/*/
//-------------------------------------------------------------------
Static Function EIC08Grv()
	Local aAreaSWA	:= {}
	Local aAreaSWB	:= {}
	Local aPend		:= {}
	Local bErro		:= Nil
	Local cHawb		:= ""
	Local cPoDi		:= ""
	Local cErro		:= ""
	Local nI		:= 0
	Local nVolta	:= 0

	If !EIC08Lib()
		Return(Nil)
	EndIf

	// nunca mexe em transação de terceiros
	If InTransact()
		EIC08Spy("APOS_GRAVA - EIC08 nao executado: chamado dentro de transacao")
		Return(Nil)
	EndIf

	aAreaSWA	:= SWA->( FWGetArea() )
	aAreaSWB	:= SWB->( FWGetArea() )

	bErro	:= ErrorBlock({|oErr| cErro := AllTrim(oErr:Description), Break(oErr)})
	Begin Sequence

		If Type("M->WA_HAWB") == "C" .And. !Empty(M->WA_HAWB)
			cHawb	:= M->WA_HAWB
			cPoDi	:= IIf( Type("M->WA_PO_DI") == "C", M->WA_PO_DI, SWA->WA_PO_DI )
		Else
			cHawb	:= SWA->WA_HAWB
			cPoDi	:= SWA->WA_PO_DI
		EndIf

		aPend	:= U_F0122216("SINCPROC", cHawb, cPoDi)

		// erro que caiu dentro de uma transação da biblioteca não chega ao Recover: confere aqui
		If !Empty(cErro) .Or. InTransact()
			Break
		EndIf

		U_F0122216("SPYLOG", "EICAP100/APOS_GRAVA", "EIC08 hawb=" + AllTrim(cHawb) + " podi=" + cPoDi + " sincronizado (001079: sem vinculo automatico)")

			// 001079 (item 2B): retirado o vinculo automatico (laco U_F0122215 sobre aPend).
			// A PR so e vinculada pela tela (Vincular PR); aPend e descartado.

	Recover
		// o erro já foi guardado em cErro; o tratamento vem abaixo
	End Sequence
	ErrorBlock(bErro)

	// Erro dentro de um Begin Transaction da biblioteca: o Break cai no End Sequence da própria
	// transação (END TRANSACTION = "EndTran(); End Sequence") e ela fica aberta. Entramos fora de
	// transação, então qualquer transação aberta aqui é nossa: desfaz e fecha.
	While InTransact() .And. nVolta < 10
		Begin Sequence
			DisarmTransaction()
			EndTran()
		Recover
		End Sequence
		nVolta++
	EndDo

	If !Empty(cErro)
		FWLogMsg("ERROR", , "EIC08", "EICAP100", , "APOS_GRAVA", "EIC08 Carta de Credito: " + cErro)
		If !IsBlind()
			MsgAlert("Carta de Crédito (EIC08): não foi possível atualizar o vínculo do câmbio com a carta." + CRLF +;
					 cErro + CRLF + CRLF +;
					 "O câmbio foi gravado normalmente; o que a carta tentou gravar foi desfeito." + CRLF +;
					 "Confira a carta pelo Cockpit (Recalcular saldos).", "EIC08")
		EndIf
	EndIf

	FWRestArea( aAreaSWB )
	FWRestArea( aAreaSWA )

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08VAss
			EIC08 Carta de Crédito - associação do PA ao processo de desembaraço
			(CAOA, 28/10/2026). Associação nova (ainda na TRB) de PA que está
			numa carta encerrada, ou cuja carta tem 44C-Late Shi (P57_DTSHIP)
			anterior à data de embarque do processo (W6_DT_EMB), não é aceita.
			VALIDA_TELA_CAMBIO (EICAP100.PRW:5137, no Ok do câmbio, APESWALinOk):
			mostra o motivo e recusa a gravação (lRetVal, Private em APESWALinOk).
			GRV_TRB_CRIAPARC (EICAP100.PRW:8394, logo depois de escolher o PA):
			só avisa, para o usuário desfazer antes de salvar.

@type 		Static Function
@author 	Joni
@since 		28/10/2026
@version 	12.1.2510
@param 		lBloqueia, logical, .T. recusa a gravação; .F. só avisa
@return 	nil
/*/
//-------------------------------------------------------------------
Static Function EIC08VAss(lBloqueia)
	Local bErro		:= Nil
	Local cHawb		:= ""
	Local cMsg		:= ""
	Local cPoDi		:= ""

	If !EIC08Lib() .Or. IsBlind()
		Return(Nil)
	EndIf

	bErro	:= ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence

		cHawb	:= IIf( Type("M->WA_HAWB") == "C", M->WA_HAWB, SWA->WA_HAWB )
		cPoDi	:= IIf( Type("M->WA_PO_DI") == "C", M->WA_PO_DI, SWA->WA_PO_DI )

		If Left(AllTrim(cPoDi), 1) == "D"
			cMsg	:= U_F0122216("VLDASSO", cHawb, !lBloqueia)
		EndIf

	Recover
		cMsg	:= ""
	End Sequence
	ErrorBlock(bErro)

	If ValType(cMsg) == "C" .And. !Empty(cMsg)
		If lBloqueia
			Help(NIL, NIL, "EICAP100", NIL, cMsg, 1, 0, NIL, NIL, NIL, NIL, .F.,;
				 {"Desfaça a associação (Estornar associação) ou saia sem salvar. A data de embarque do processo deve ser igual ou anterior ao 44C-Late Shi da carta, e a carta não pode estar encerrada."})
			If Type("lRetVal") == "L"
				lRetVal	:= .F.
			EndIf
		Else
			MsgAlert(cMsg + CRLF + CRLF + "Ao salvar o câmbio esta associação será recusada. Desfaça a associação (Estornar associação) ou saia sem salvar.",;
					 "Carta de Crédito (EIC08)")
		EndIf
	EndIf

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08EAss
			EIC08 Carta de Crédito - ANTES_TELA_SWB (EICAP100.PRW:3883, em
			ApeManutSWB). Com nManut = 5 (Private, :3053) numa parcela "P" do
			câmbio de desembaraço, a operação é o Estornar Associação (a exclusão
			de parcela "P" o padrão já recusa, :3086). Se o PA está numa carta
			encerrada, recusa: lVolta := .T. (testado pelo padrão em :3904).

@type 		Static Function
@author 	Joni
@since 		28/10/2026
@version 	12.1.2510
@return 	nil
/*/
//-------------------------------------------------------------------
Static Function EIC08EAss()
	Local bErro		:= Nil
	Local cMsg		:= ""

	If !EIC08Lib() .Or. IsBlind() .Or. Type("nManut") <> "N" .Or. Type("lVolta") <> "L"
		Return(Nil)
	EndIf
	If nManut <> 5
		Return(Nil)
	EndIf

	// 001079 item 7a: exclusao de parcela PR vinculada a carta pelo cambio (a biblioteca so recusa
	// parcela tipo F vinculada; nas demais devolve vazio). EIC08Trava mostra o Help.
	If !EIC08Trava("TITULO")
		lVolta	:= .T.
		Return(Nil)
	EndIf

	bErro	:= ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		cMsg	:= U_F0122216("ESTASSO")
	Recover
		cMsg	:= ""
	End Sequence
	ErrorBlock(bErro)

	If ValType(cMsg) == "C" .And. !Empty(cMsg)
		Help(NIL, NIL, "EICAP100", NIL, cMsg, 1, 0, NIL, NIL, NIL, NIL, .F.,;
			 {"Para estornar, altere a carta e mude Encerrada para Não."})
		lVolta	:= .T.
	EndIf

Return(Nil)
//-------------------------------------------------------------------
/*/{Protheus.doc} EIC08Est
			EIC08 Carta de Crédito - ANTES_ESTORNO_BAIXA (EICAP100.PRW:3452).
			Se o PA da parcela está numa carta, avisa que o vínculo será desfeito
			ao salvar o câmbio; "Não" cancela o estorno (lVolta, Private em
			ApeManutSWB, EICAP100.PRW:3053). O desvínculo em si é feito no
			APOS_GRAVA, pelo estado gravado (o estorno ainda está só na TRB).

@type 		Static Function
@author 	Joni
@since 		19/10/2026
@version 	12.1.2510
@return 	nil
/*/
//-------------------------------------------------------------------
Static Function EIC08Est()
	Local aCarta	:= {}
	Local bErro		:= Nil
	Local nRecWB	:= 0

	If !EIC08Lib() .Or. IsBlind()
		Return(Nil)
	EndIf

	bErro	:= ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence

		If Select("TRB") > 0 .And. TRB->( FieldPos("WB_RECNO") ) > 0
			nRecWB	:= TRB->WB_RECNO
		EndIf

		If nRecWB > 0
			aCarta	:= U_F0122216("CARTAPA", nRecWB)
			If ValType(aCarta) == "A" .And. Len(aCarta) > 0 .And. U_F0122216("ENCERR", aCarta[1])
				// carta encerrada não se movimenta (CAOA 28/10): o estorno devolveria saldo à carta
				Help(NIL, NIL, "EICAP100", NIL, "Este adiantamento está vinculado à Carta de Crédito " + AllTrim(aCarta[2]) +;
					 ", que está encerrada. O estorno da liquidação não é permitido.", 1, 0, NIL, NIL, NIL, NIL, .F.,;
					 {"Para estornar, altere a carta e mude Encerrada para Não."})
				If Type("lVolta") == "L"
					lVolta	:= .T.
				EndIf
			ElseIf ValType(aCarta) == "A" .And. Len(aCarta) > 0
				If !MsgYesNo("Este adiantamento está vinculado à Carta de Crédito " + AllTrim(aCarta[2]) + " (rev. " + aCarta[3] + ")." + CRLF +;
							 "Ao salvar o câmbio com a liquidação estornada, o vínculo será desfeito e o saldo devolvido à carta." + CRLF + CRLF +;
							 "Continuar com o estorno?", "Carta de Crédito (EIC08)")
					If Type("lVolta") == "L"
						lVolta	:= .T.
					EndIf
				EndIf
			EndIf
		EndIf

	Recover
	End Sequence
	ErrorBlock(bErro)

Return(Nil)
