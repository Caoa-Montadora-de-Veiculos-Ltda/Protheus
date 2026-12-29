#include "TOTVS.CH"

/* ----------------------------------------------------------------------
User Function C68GERIN
Gera a instrucao bancaria na FI2 para o titulo posicionado na SE1, e
atualiza o controle Z20 (CAOA68) com status "5" (Ocorrencia).

@param cBorAtual   Numero do bordero atual do titulo (para log/contexto)
@param cOrigemLog  Texto curto identificando quem chamou
@param cOcorrencia Codigo de ocorrencia CNAB a gerar (2 digitos). Default "02".
@return .T. se a instrucao foi gerada com sucesso, .F. caso contrario
@type   Function
@author Wanderley M Silva
---------------------------------------------------------------------- */
User Function C68GERIN(cBorAtual, cOrigemLog, cOcorrencia)

	Local lRet       := .F.
	Local cDescOcorr := If( cOcorrencia == "06", "Alteração de Vencimento/Prorrogação", "Pedido de Baixa/Cancelamento" )
	Local cAliasChk  := GetNextAlias()
	Local cQuery     := ""
	Local lPodeGerar := .F.

	Default cOcorrencia := "02"

	If Empty(cOrigemLog)
		cOrigemLog := "origem nao informada"
	EndIf

	// 1. Título precisa estar no banco para gerar instrução (IDCNAB preenchido)
	If Empty(SE1->E1_IDCNAB)
		Return .F.
	EndIf

	// 2. Valida via SQL se a Ocorrência existe na SEB e GARANTE que não está duplicada na FI2
	cQuery := "SELECT 1 AS PODE_GERAR "
	cQuery += "  FROM " + RetSqlName("SEB") + " SEB "
	cQuery += " WHERE SEB.D_E_L_E_T_ = ' ' "
	cQuery += "   AND SEB.EB_BANCO = '" + SE1->E1_PORTADO + "' "
	cQuery += "   AND SEB.EB_OCORR = '" + cOcorrencia + "' "
	cQuery += "   AND NOT EXISTS ( "
	cQuery += "       SELECT 1 FROM " + RetSqlName("FI2") + " FI2 "
	cQuery += "        WHERE FI2.D_E_L_E_T_ = ' ' "
	cQuery += "          AND FI2.FI2_FILIAL = '" + SE1->E1_FILORIG + "' "
	cQuery += "          AND FI2.FI2_PREFIX = '" + SE1->E1_PREFIXO + "' "
	cQuery += "          AND FI2.FI2_TITULO = '" + SE1->E1_NUM + "' "
	cQuery += "          AND FI2.FI2_PARCEL = '" + SE1->E1_PARCELA + "' "
	cQuery += "          AND FI2.FI2_TIPO   = '" + SE1->E1_TIPO + "' "
	cQuery += "          AND FI2.FI2_OCORR  = '" + cOcorrencia + "' "
	cQuery += "          AND FI2.FI2_GERADO = '2' "
	cQuery += "   ) "

	cQuery := ChangeQuery(cQuery)
	MPSysOpenQuery(cQuery, cAliasChk)

	If (cAliasChk)->(!Eof())
		lPodeGerar := .T.
	EndIf
	(cAliasChk)->(DbCloseArea())

	If lPodeGerar

		// Grava a Instrução na FI2
		If Select("FI2") == 0
			ChkFile("FI2")
		EndIf

		RecLock("FI2", .T.)
			FI2->FI2_FILIAL := SE1->E1_FILORIG
			FI2->FI2_NUMBOR := SE1->E1_NUMBOR
			FI2->FI2_PREFIX := SE1->E1_PREFIXO
			FI2->FI2_TITULO := SE1->E1_NUM
			FI2->FI2_PARCEL := SE1->E1_PARCELA
			FI2->FI2_TIPO   := SE1->E1_TIPO
			FI2->FI2_CODCLI := SE1->E1_CLIENTE
			FI2->FI2_LOJCLI := SE1->E1_LOJA
			FI2->FI2_DTOCOR := dDataBase
			FI2->FI2_OCORR  := cOcorrencia
			FI2->FI2_DESCOC := If( cOcorrencia == "06", "ALT VENCTO/PRORROG", "PED BAIXA/CANCELAMTO" )
			FI2->FI2_CAMPO  := "E1_INSTR1"
			FI2->FI2_TIPCPO := "C"
			FI2->FI2_CARTEI := "1"
			FI2->FI2_GERADO := "2"
		FI2->(MsUnLock())

		// Atualiza na SE1 a última instrução enviada
		RecLock("SE1", .F.)
			SE1->E1_INSTR1 := cOcorrencia
		SE1->(MsUnLock())

		// Atualiza o controle Z20
		If Select("Z20") == 0
			ChkFile("Z20")
		EndIf
		
		Z20->(DbSetOrder(1)) // Z20_FILIAL + Z20_TITULO
		If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
			While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
				If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO

					RecLock("Z20", .F.)
						Z20->Z20_STATUS := "5"
						Z20->Z20_INSTR1 := cOcorrencia 
						Z20->Z20_NUMATR := SE1->E1_XNUMATR
						Z20->Z20_TPCAOA := SE1->E1_XTPSAP
						Z20->Z20_CLIENT := SE1->E1_CLIENTE
						Z20->Z20_LOJA   := SE1->E1_LOJA
						Z20->Z20_NUMBCO := SE1->E1_NUMBCO
						Z20->Z20_IDCNAB := SE1->E1_IDCNAB
						If Empty(Z20->Z20_DTBORD)
							Z20->Z20_DTBORD := IIf(!Empty(SE1->E1_DATABOR), SE1->E1_DATABOR, dDataBase)
						EndIf
						Z20->Z20_LOG    := AllTrim(Z20->Z20_LOG) + CRLF + ;
							"Instrução de " + cDescOcorr + " gerada por " + cOrigemLog + " em " + ;
							DtoC(Date()) + " " + Time() + " - aguardando confirmação do banco."
					Z20->(MsUnLock())

					Exit
				EndIf
				Z20->(DbSkip())
			EndDo
		EndIf

		lRet := .T.

	EndIf

Return lRet
