#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121610
Trava da P55 na alteracao e no estorno do embarque e do desembaraço.
Le a linha ativa do titulo INV do SW6 posicionado.
P55_BLOQUE B impede a operacao. C ou P55_CHAVEA so informa.
Sem a P55, sem P55_ATIVO ou sem linha ativa, a operacao segue.

@type function
@author Pedro Henrique
@since 28/10/2026
@version 1.0.0
@return logical, .T. abre a operacao
/*/
//-------------------------------------------------------------------
User Function F0121610()
	Local lRet := .T.
	Local aArea := GetArea()
	Local cAlias := ""
	Local cQuery := ""
	Local cFil := ""
	Local cHawb := ""
	Local cHawbSql := ""
	Local cBloq := ""
	Local cBco := ""
	Local cNum := ""
	Local cParc := ""
	Local cMsgB := ""
	Local cMsgC := ""
	Local cLin := ""
	Local nRecW6 := 0

	If Select("SW6") == 0 .Or. SW6->(Eof()) .Or. SW6->(RecNo()) <= 0 .Or. SW6->(Deleted())
		ConOut("[F0121610] - SW6 nao posicionado: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf

	nRecW6 := SW6->(RecNo())
	cHawb := AllTrim(SW6->W6_HAWB)
	If nRecW6 <= 0 .And. Empty(cHawb)
		ConOut("[F0121610] - Embarque sem chave: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf

	If !F21610Abr()
		ConOut("[F0121610] - Tabela P55 nao disponivel: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf
	If P55->(FieldPos("P55_ATIVO")) == 0
		ConOut("[F0121610] - Campo P55_ATIVO nao existe. Trava ignorada: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf

	cFil := StrTran(xFilial("P55"), "'", "''")
	cHawbSql := StrTran(cHawb, "'", "''")
	cQuery := "SELECT P55_BLOQUE, P55_CHAVEA, P55_NUMSE2, P55_WBPARC " + CRLF
	cQuery += "FROM " + RetSqlName("P55") + " " + CRLF
	cQuery += "WHERE D_E_L_E_T_ = ' ' " + CRLF
	cQuery += "AND P55_FILIAL = '" + cFil + "' " + CRLF
	cQuery += "AND P55_ATIVO = 'S' " + CRLF
	cQuery += "AND P55_RECSE2 > 0 " + CRLF
	cQuery += "AND P55_RECWB = 0 " + CRLF
	cQuery += "AND TRIM(P55_TIPSE2) = 'INV' " + CRLF
	cQuery += "AND (P55_RECW6 = " + cValToChar(nRecW6) + " " + CRLF
	If !Empty(cHawbSql)
		cQuery += "OR (P55_RECW6 = 0 AND TRIM(P55_W6HAWB) = '" + cHawbSql + "') " + CRLF
	EndIf
	cQuery += ") "

	cAlias := MPSysOpenQuery(cQuery)
	If Empty(cAlias) .Or. Select(cAlias) == 0
		ConOut("[F0121610] - Consulta da P55 nao abriu: " + DToC(dDataBase) + " " + Time())
		RestArea(aArea)
		Return .T.
	EndIf

	If (cAlias)->(Eof())
		ConOut("[F0121610] - Sem linha ativa do titulo INV: " + DToC(dDataBase) + " " + Time())
	EndIf

	While (cAlias)->(!Eof())
		cBloq := AllTrim((cAlias)->P55_BLOQUE)
		cBco := AllTrim((cAlias)->P55_CHAVEA)
		cNum := AllTrim((cAlias)->P55_NUMSE2)
		cParc := AllTrim((cAlias)->P55_WBPARC)
		cLin := "Numero " + cNum + " parcela " + cParc
		If cBloq == "B"
			If !Empty(cMsgB)
				cMsgB += CRLF
			EndIf
			cMsgB += cLin
		ElseIf cBloq == "C" .Or. !Empty(cBco)
			If !Empty(cMsgC)
				cMsgC += CRLF
			EndIf
			If !Empty(cBco)
				cMsgC += cLin + " chaveado com o banco " + cBco + "."
			Else
				cMsgC += cLin + " chaveado."
			EndIf
		EndIf
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

	If !Empty(cMsgB)
		MsgAlert("Titulo bloqueado. Alteracao e exclusao nao permitidas." + CRLF + cMsgB, "EIC03")
		lRet := .F.
	ElseIf !Empty(cMsgC)
		MsgInfo(cMsgC, "EIC03")
	EndIf

	RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F21610Abr
Abre a P55 se ainda nao estiver no ambiente.

@type static function
@author Pedro Henrique
@since 28/10/2026
@version 1.0.0
@return logical, .T. se a area existe
/*/
//-------------------------------------------------------------------
Static Function F21610Abr()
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
