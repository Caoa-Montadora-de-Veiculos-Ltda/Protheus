#INCLUDE "TOTVS.CH"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} U_F0121102
Customizacao 02 - Chamado ID211. Chamada por dois pontos de entrada:
  - FA050FIN (FA050FIN_PE.prw) logo apos a inclusao do titulo a pagar (SE2).
  - FA080PE  (FA080PE_PE.prw)  logo apos a baixa do titulo a pagar, ja que a
    baixa (FINA080/fA080Grv) tambem pode gerar novas parcelas de imposto
    (ex.: nova linha da taxa TX) com E2_FLUXO em branco.
Sinaliza E2_FLUXO = "N" somente nos titulos de IMPOSTO (E2_TIPO informado
no parametro FS_C012112) vinculados ao titulo PAI (NF), para que o job
F0121101 os selecione e efetue a baixa automatica. O titulo principal (NF)
nunca e alterado.
Opera sobre o registro SE2 corrente - nao recebe parametros. Funciona tanto
se o registro corrente for o proprio titulo PAI (NF, E2_TITPAI vazio)
quanto se for um titulo de imposto (E2_TITPAI preenchido - caso da baixa,
onde o titulo corrente pode ser o proprio imposto sendo baixado).
@type function
@version 1.1
@author Odair Junior
@since 11/08/2026
/*/
User Function F0121102()

	Local aArea     as Array
	Local cAliasTMP as Character
	Local cQuery    as Character
	Local cChaveTP  as Character
	Local cTpImp    as Character
	Local nRecAtu   as Numeric

	aArea := SE2->(FwGetArea())

	// Determina a chave do titulo PAI (NF): se o registro corrente ja e um
	// titulo de imposto (E2_TITPAI preenchido), usa o valor do proprio
	// E2_TITPAI; se for o titulo PAI, monta a chave a partir dele mesmo.
	cChaveTP := If(Empty(SE2->E2_TITPAI),;
					Alltrim(SE2->(E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)),;
					Alltrim(SE2->E2_TITPAI))

	cTpImp := AllTrim(SuperGetMv("FS_C012112", .F., "TX,ISS,IRRF,CSLL,PIS,COFINS"))

	If !Empty(cChaveTP) .And. !Empty(cTpImp)

		nRecAtu := SE2->(RecNo())

		cQuery := " SELECT SE2X.R_E_C_N_O_ RECNO "
		cQuery += "   FROM " + RetSqlName("SE2") + " SE2X (NOLOCK)"
		cQuery += "  WHERE SE2X.D_E_L_E_T_ = ' ' "
		cQuery += "    AND SE2X.E2_FILIAL  = '" + FWxFilial("SE2") + "' "
		cQuery += "    AND SE2X.E2_TITPAI = '" + cChaveTP + "' "
		cQuery += "    AND SE2X.E2_SALDO <> 0 "
		cQuery += "    AND SE2X.E2_TIPO IN " + FormatIn(cTpImp, ",")

		cQuery := ChangeQuery(cQuery)
		cAliasTMP := MPSysOpenQuery(cQuery)

		DbSelectArea(cAliasTMP)
		(cAliasTMP)->(DbGoTop())

		While (cAliasTMP)->(!Eof())
			SE2->(DbGoTo((cAliasTMP)->RECNO))
			RecLock("SE2", .F.)
			SE2->E2_FLUXO := "N"
			SE2->(MsUnlock())
			(cAliasTMP)->(DbSkip())
		EndDo

		(cAliasTMP)->(DbCloseArea())

		// Restaura o SE2 no registro original
		SE2->(DbGoTo(nRecAtu))

	EndIf

	SE2->(FwRestArea(aArea))

Return Nil
