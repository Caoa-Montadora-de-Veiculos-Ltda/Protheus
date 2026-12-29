#Include "Protheus.ch"

/*/{Protheus.doc} F200TIT
Ponto de entrada do retorno CNAB a receber (FINA200 / FINA205), chamado
depois da transacao do titulo, somente quando a linha NAO foi rejeitada e
o titulo foi localizado (padrao:FINA200.PRX:2394-2421). Nao e chamado para
titulo inexistente: com o FA200FIL existente o padrao faz Loop antes
(padrao:FINA200.PRX:1532-1549). Nao recebe parametros; a SE1 esta
posicionada no titulo processado.

Grava na ZI1 da linha (gravada pelo F200VAR) a chave do titulo e, na ZI0
do arquivo, a carteira (E1_XCONVEN, descricao na SX5 XQ).

@type    Function
@author  Nao identificado (fonte original sem cabecalho)
@history 25/11/2026; Wanderley M Silva; Chamado 001021 (ID213 FEBA) - ZI1 posicionada pelo RECNO do F200VAR (U_F2VARZI1), e nao pela ZI1 corrente; deixa de classificar por saldo (a classificacao e do FA200POS/FEBARECO); remove o ramo "Titulo nao encontrado", que nunca era executado; carteira pela SX5 XQ (antes PZ, tabela de bloqueio); Begin Sequence.
/*/
User Function F200TIT()

	Local aAreaSE1  := SE1->(FWGetArea())
	Local aAreaZI1  := ZI1->(FWGetArea())
	Local aAreaZI0  := ZI0->(FWGetArea())
	Local bErro     := ErrorBlock({|e| Break(e)})
	Local oErro     := Nil
	Local nRecZI1   := 0
	Local nRecZI0   := 0

	Begin Sequence
		// Chamado 001021 - ZI1 da linha em processamento (gravada pelo F200VAR)
		If FindFunction("U_F2VARZI1")
			nRecZI1 := U_F2VARZI1()
		EndIf

		If nRecZI1 > 0 .And. !SE1->(Eof())
			ZI1->(DbGoTo(nRecZI1))

			If !ZI1->(Eof())
				RecLock("ZI1",.F.)
					ZI1->ZI1_PREFIX := SE1->E1_PREFIXO
					ZI1->ZI1_NUM    := SE1->E1_NUM
					ZI1->ZI1_PARCEL := SE1->E1_PARCELA
					ZI1->ZI1_TPTIT  := SE1->E1_TIPO
				ZI1->(MsUnlock())

				// Carteira do arquivo (ZI0_CART sempre sera igual para todos os titulos do mesmo bordero)
				nRecZI0 := fRecZI0(ZI1->ZI1_ZI0ID, ZI1->ZI1_FILIAL)

				If nRecZI0 > 0
					ZI0->(DbGoTo(nRecZI0))

					If Empty(ZI0->ZI0_CART) .Or. Empty(ZI0->ZI0_DCART)
						RecLock("ZI0",.F.)
							ZI0->ZI0_CART  := SE1->E1_XCONVEN
							ZI0->ZI0_DCART := fDescXQ(SE1->E1_FILIAL, SE1->E1_XCONVEN)
						ZI0->(MsUnlock())
					EndIf
				EndIf
			EndIf
		EndIf
	Recover Using oErro
		ZI1->(MsUnlock())
		ZI0->(MsUnlock())
		Conout("[F200TIT > FEBA] Falha ao completar a ZI1 do retorno CNAB: " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

	FWRestArea(aAreaSE1)
	FWRestArea(aAreaZI1)
	FWRestArea(aAreaZI0)

Return

/*/{Protheus.doc} fRecZI0
Chamado 001021 - localiza a ZI0 pelo ZI0_ID, dando preferencia a mesma
filial da ZI1 (o modo de compartilhamento da ZI0/ZI1 nao foi conferido).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cZI0Id , Character, ZI1_ZI0ID
@param   cFilZI1, Character, ZI1_FILIAL
@return  Numeric, RECNO da ZI0 ou 0
/*/
Static Function fRecZI0(cZI0Id, cFilZI1)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local nRec      := 0

	If Empty(cZI0Id)
		Return 0
	EndIf

	cQuery := "SELECT R_E_C_N_O_ RECZI0 FROM " + RetSqlName("ZI0") + " "
	cQuery += " WHERE ZI0_ID = '" + cZI0Id + "' "
	cQuery += "   AND D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY CASE WHEN ZI0_FILIAL = '" + cFilZI1 + "' THEN 0 ELSE 1 END, R_E_C_N_O_ "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		nRec := Val(cValToChar((cAliasQry)->RECZI0))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fDescXQ
Chamado 001021 - descricao da carteira de cobranca na SX5 tabela XQ (MIT:
"carteiras de cobranca... SX5 - XQ"; a PZ e a tabela de bloqueio).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cFilTit, Character, filial do titulo
@param   cCart  , Character, E1_XCONVEN
@return  Character, descricao (vazio se nao cadastrada)
/*/
Static Function fDescXQ(cFilTit, cCart)
	Local cDesc := ""

	If !Empty(cCart)
		cDesc := Posicione("SX5", 1, xFilial("SX5", cFilTit) + "XQ" + cCart, "X5_DESCRI")
	EndIf

Return AllTrim(cDesc)
