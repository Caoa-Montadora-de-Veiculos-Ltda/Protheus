#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121608
Trava do EIC03 no Controle de Cambio.
Le a linha ativa da P55 da parcela (P55_ATIVO = S).
Ignora a operacao 3 (carta de credito): ela nao bloqueia.
B, C ou P55_CHAVEA preenchido devolvem .F.
Sem linha, sem a tabela ou sem o campo P55_ATIVO, a acao segue.

@type function
@author Pedro Henrique
@since 08/10/2026
@version 1.2.0
@return logical, .T. abre a acao
@history 08/11/2026, Joni, parcela do processo D acha tambem o titulo INV (P55 sem P55_RECWB), F21608Inv
/*/
//-------------------------------------------------------------------
User Function F0121608()
	Local lRet := .T.
	Local aArea := GetArea()
	Local nRecWB := 0
	Local nRecE2 := 0
	Local cBloq := ""
	Local cBco := ""
	Local cMsg := ""
	Local lAchei := .F.

	nRecWB := F21608WB()
	If nRecWB <= 0
		nRecE2 := F21608E2()
	EndIf
	If nRecWB <= 0 .And. nRecE2 <= 0
		RestArea(aArea)
		Return .T.
	EndIf

	If !F21608Abr()
		RestArea(aArea)
		Return .T.
	EndIf
	If P55->(FieldPos("P55_ATIVO")) == 0
		ConOut("[F0121608] - Campo P55_ATIVO nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf

	lAchei := F21608Ler(nRecWB, nRecE2, @cBloq, @cBco)
	If !lAchei
		RestArea(aArea)
		Return .T.
	EndIf

	cBloq := AllTrim(cBloq)
	cBco := AllTrim(cBco)
	If cBloq == "B"
		cMsg := "Titulo bloqueado para movimentacao no Controle de Cambio."
		lRet := .F.
	ElseIf cBloq == "C" .Or. !Empty(cBco)
		cMsg := "Titulo chaveado com o banco " + cBco + "."
		lRet := .t.
		MsgInfo(cMsg, "EIC03")
	EndIf
	If !lRet
		MsgAlert(cMsg, "EIC03")
	EndIf

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21608WB
Recno da SWB da parcela corrente. Prioriza o seek a partir da TRB.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return numeric, recno SWB ou zero
/*/
//-------------------------------------------------------------------
Static Function F21608WB()
	Local nRec := 0
	Local aArea := {}
	Local nOrd := 0
	Local cChave := ""

	If Select("TRB") > 0 .And. TRB->(FieldPos("WB_HAWB")) > 0 .And. Select("SWB") > 0
		aArea := SWB->(GetArea())
		nOrd := SWB->(IndexOrd())
		SWB->(dbSetOrder(1))
		cChave := xFilial("SWB")
		cChave += TRB->WB_HAWB
		cChave += TRB->WB_PO_DI
		cChave += TRB->WB_INVOICE
		cChave += TRB->WB_FORN
		cChave += TRB->WB_LOJA
		cChave += TRB->WB_LINHA
		If SWB->(dbSeek(cChave))
			nRec := SWB->(RecNo())
		EndIf
		If nOrd > 0
			SWB->(dbSetOrder(nOrd))
		EndIf
		RestArea(aArea)
	EndIf

	If nRec <= 0 .And. Select("SWB") > 0 .And. !SWB->(Eof()) .And. SWB->(RecNo()) > 0
		If SWB->(FieldPos("WB_HAWB")) > 0 .And. !Empty(SWB->WB_HAWB)
			nRec := SWB->(RecNo())
		EndIf
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F21608E2
Recno do SE2 posicionado, usado quando nao ha recno de SWB.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return numeric, recno SE2 ou zero
/*/
//-------------------------------------------------------------------
Static Function F21608E2()
	Local nRec := 0

	If Select("SE2") > 0 .And. !SE2->(Eof()) .And. SE2->(RecNo()) > 0
		If !Empty(SE2->E2_NUM)
			nRec := SE2->(RecNo())
		EndIf
	EndIf

Return nRec

//-------------------------------------------------------------------
/*/{Protheus.doc} F21608Abr
Abre a P55 se ainda nao estiver no ambiente.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.0.0
@return logical, .T. se a area existe
/*/
//-------------------------------------------------------------------
Static Function F21608Abr()
	Local lOk := .F.

	If Select("P55") > 0
		Return .T.
	EndIf

	Begin Sequence
		ChkFile("P55")
		lOk := Select("P55") > 0
	Recover
		lOk := .F.
	End Sequence

Return lOk

//-------------------------------------------------------------------
/*/{Protheus.doc} F21608Ler
Le P55_BLOQUE e P55_CHAVEA da linha ativa da chave.

@type static function
@author Pedro Henrique
@since 08/10/2026
@version 1.1.0
@param nRecWB, numeric, recno SWB
@param nRecE2, numeric, recno SE2 quando SWB e zero
@param cBloq, character, retorno do bloqueio
@param cBco, character, retorno do banco
@return logical, .T. se achou linha
/*/
//-------------------------------------------------------------------
Static Function F21608Ler(nRecWB, nRecE2, cBloq, cBco)
	Local lAchei := .F.
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""

	Default nRecWB := 0
	Default nRecE2 := 0
	Default cBloq := ""
	Default cBco := ""

	cFil := StrTran(xFilial("P55"), "'", "''")
	cQuery := "SELECT P55_BLOQUE, P55_CHAVEA " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	If nRecWB > 0
		cQuery += "AND (P55_RECWB = " + cValToChar(nRecWB) + " " + F21608Inv(nRecWB) + ") " + CRLF
	Else
		cQuery += "AND P55_RECWB = 0 " + CRLF
		cQuery += "AND P55_RECE2 = " + cValToChar(nRecE2) + " " + CRLF
	EndIf
	cQuery += "AND TRIM(P55_OPERAC) <> '3' " + CRLF
	cQuery += "ORDER BY R_E_C_N_O_ DESC "

	cAlias := MPSysOpenQuery(cQuery)
	If !Empty(cAlias) .And. Select(cAlias) > 0
		If (cAlias)->(!Eof())
			cBloq := (cAlias)->P55_BLOQUE
			cBco := (cAlias)->P55_CHAVEA
			lAchei := .T.
		EndIf
		(cAlias)->(DbCloseArea())
	EndIf

Return lAchei

//-------------------------------------------------------------------
/*/{Protheus.doc} F21608Inv
Trecho OR do WHERE da P55 que acha o titulo INV pago pela parcela
do processo D (o INV nasce na P55 sem P55_RECWB). Mesma regra do
EIC03P55Cnd do EICAP100_PE: embarque, numero, fornecedor, loja e
parcela. Fora do processo D, devolve vazio.

@type static function
@author Joni
@since 08/11/2026
@version 1.0.0
@param nRecWB, numeric, RecNo da parcela SWB
@return character, " OR (...)" ou vazio
/*/
//-------------------------------------------------------------------
Static Function F21608Inv(nRecWB)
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
