#include "Protheus.ch"

// P.E. antes de deletar o titulo a pagar, para validacao 
//-----------------------------------------------------------------------------
// Historico de Alteracoes:
// 03/11/2026 - Edson Bella - Exclusao dos registros vinculados na P61
//              (chave P61_RECSE2 = SE2->(RecNo())) quando o titulo a pagar
//              for excluido pelo FINA750 - Funcoes Contas a Pagar.
// 09/12/2026 - Joni (TOTVS) - Chamado 001042: na exclusao do PA sem movimento,
//              o IRRF gravado como TX passa a ser apagado junto (U_F0119911).
//-----------------------------------------------------------------------------
User Function FA050B01()
Local aArea		:= GetArea()
Local _lRet		:= .T.
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))
Local cAcao     := "B"
Local nMan      := 0
Local nRecSE2   := 0
	If Select("SE2") > 0
		nRecSE2 := SE2->(RecNo())
	EndIf
	If FWIsInCallStack("U_JA10002A")
		RestArea(aArea)
		Return(_lRet)
	EndIf
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		If Findfunction("U_CMVSAP20")
			_lRet := U_CMVSAP20()
		EndIf
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		If Findfunction("U_ZSAPF020")
			_lRet := U_ZSAPF020()
		EndIf
	EndIf

	If nRecSE2 > 0 .And. Select("SE2") > 0
		SE2->(DbGoto(nRecSE2))
	EndIf

	If _lRet .And. nRecSE2 > 0 .And. Select("SE2") > 0 .And. SE2->(!Eof()) .And. !Empty(SE2->E2_NUM)
		If FindFunction("U_F0121601") .And. U_F0121601() .And. FindFunction("U_F0121603")
			If Type("nTipo") == "N"
				nMan := nTipo
			ElseIf Type("nManut") == "N"
				nMan := nManut
			EndIf
			// Liquidacao (nTipo 6): muro C fica no FA050GRV do PA. Aqui so B (exclusao) ou D (estorno).
			If nMan == 6
				RestArea(aArea)
				Return(_lRet)
			ElseIf nMan == 7 .Or. AllTrim(SE2->E2_TIPO) == "PA"
				cAcao := "D"
			Else
				cAcao := "B"
			EndIf
			U_F0121603(cAcao)
		EndIf
	EndIf

	//03/11/2026 - Edson Bella - Exclui vinculo na P61 na exclusao do titulo pelo FINA750
	If _lRet .And. nRecSE2 > 0 .And. FWIsInCallStack("FINA750")
		zP61Del(nRecSE2)
	EndIf

	//09/12/2026 - Joni (TOTVS) - Chamado 001042: IRRF do PA sem movimento (gravado como TX) excluido junto com o PA
	If _lRet .And. nRecSE2 > 0 .And. FindFunction("U_F0119911")
		SE2->(DbGoto(nRecSE2))
		U_F0119911()
	EndIf

	RestArea(aArea)

Return(_lRet)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} zP61Del
Exclui os registros da P61 vinculados ao titulo a pagar (P61_RECSE2).
@type Static Function
@author Edson Bella
@since 03/11/2026
@param nRecSE2, numeric, RecNo do titulo na SE2
/*/
//-----------------------------------------------------------------------------
Static Function zP61Del(nRecSE2)
Local aArea     := GetArea()
Local cQuery    := ""
Local cAliasQry := ""

	If !AliasInDic("P61")
		RestArea(aArea)
		Return
	EndIf

	DbSelectArea("P61")
	If P61->(FieldPos("P61_RECSE2")) == 0
		RestArea(aArea)
		Return
	EndIf

	cQuery := " SELECT P61.R_E_C_N_O_ AS RECP61 "
	cQuery += "   FROM " + RetSqlName("P61") + " P61 "
	cQuery += "  WHERE P61.P61_FILIAL = '" + xFilial("P61") + "' "
	cQuery += "    AND P61.P61_RECSE2 = " + cValToChar(nRecSE2)
	cQuery += "    AND P61.D_E_L_E_T_ = ' ' "
	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))

	While (cAliasQry)->(!Eof())
		P61->(DbGoTo((cAliasQry)->RECP61))
		If P61->(!Eof()) .And. RecLock("P61", .F.)
			P61->(DbDelete())
			P61->(MsUnlock())
		EndIf
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	RestArea(aArea)

Return
