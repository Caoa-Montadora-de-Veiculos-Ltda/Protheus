#include "TOTVS.CH"

/* ----------------------------------------------------------------------
User Function C68EHDEV
Detecta se a NF de saida atualmente posicionada (SF2/SD2) e uma
devolucao, verificando se algum item usa TES com F4_TIPO = "E"
(Entrada) misturado num documento de saida - padrao classico do
Protheus para identificar devolucao dentro do fluxo de faturamento.
@type   Function
@author Wanderley M Silva
@since  20/08/2026
@see    MIT044/GAP019 (ID213) - 3.09 - Devolucao e Compensacao Automatica
---------------------------------------------------------------------- */
User Function C68EHDEV()
	Local lRet  := .F.
	Local aArea := SD2->(GetArea())

	SD2->(DbSetOrder(3)) // D2_FILIAL+D2_DOC+D2_SERIE+D2_CLIENTE+D2_LOJA+D2_COD+D2_ITEM (busca parcial)

	If SD2->(MsSeek(xFilial("SD2") + SF2->F2_DOC + SF2->F2_SERIE + SF2->F2_CLIENTE + SF2->F2_LOJA))

		While SD2->(!Eof()) .And. SD2->D2_FILIAL == xFilial("SD2") .And. SD2->D2_DOC == SF2->F2_DOC ;
			.And. SD2->D2_SERIE == SF2->F2_SERIE .And. SD2->D2_CLIENTE == SF2->F2_CLIENTE .And. SD2->D2_LOJA == SF2->F2_LOJA

			SF4->(DbSetOrder(1))

			If SF4->(MsSeek(xFilial("SF4") + SD2->D2_TES)) .And. AllTrim(SF4->F4_TIPO) == "E"
				lRet := .T.
				Exit
			EndIf

			SD2->(DbSkip())

		EndDo

	EndIf

	SD2->(RestArea(aArea))

Return lRet

/* ----------------------------------------------------------------------
User Function C68VALDV
Ponto de entrada da validacao de devolucao (MIT044/GAP019 - ID213,
3.09). Localiza o titulo de credito (NCC) gerado por esta NF e, a
partir dele, localiza o titulo original relacionado (mesmo criterio
usado pelo F.13/ID64MIT: Numero de Atribuicao + Empresa/Filial +
Cliente/Loja + tipo de documento de debito NF/FT). Encontrado o
titulo original, valida a situacao bancaria dele via Z20 (CAOA68),
reaproveitando a mesma logica de 3 cenarios ja usada no F040BLQ.

Este PE nao bloqueia a NF nem a devolucao em si - a NF ja foi gravada
com sucesso quando o M460FIM dispara. O que ele faz e, quando
necessario, remover o vinculo bancario do titulo original ou gerar a
instrucao de Pedido de Baixa/Cancelamento, para que o titulo fique
apto (ou nao) a compensacao automatica pelo F.13 na proxima execucao.

@type   Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
User Function C68VALDV()
	Local cNumAtr  := ""
	Local cCliente := ""
	Local cLoja    := ""
	Local lAchouOr := .F.

	// 1) Localiza o titulo de credito (NCC) gerado por esta NF
	If !fLocNCC(@cNumAtr, @cCliente, @cLoja)
		Return  // NF de devolucao sem NCC gerada (ex: NF de Pecas, fora do
		        // escopo automatico) - nada a validar aqui
	EndIf

	If Empty(cNumAtr)
		Return  // sem Numero de Atribuicao, o F.13 tambem nao teria como
		        // relacionar - nada a fazer
	EndIf

	// 2) Localiza o titulo original (debito - NF/FT) pelo mesmo criterio
	//    que o F.13/ID64MIT usa: Numero de Atribuicao + Empresa/Filial +
	//    Cliente/Loja + tipo de documento de debito
	lAchouOr := fLocOrig(cNumAtr, cCliente, cLoja)

	If !lAchouOr
		Return  // titulo original nao encontrado/nao identificavel -
		        // deixa o F.13 lidar com isso na regra dele
	EndIf

	// 3) Valida a situacao bancaria do titulo original encontrado
	//    (SE1 ja esta posicionado nele por fLocOrig) e trata conforme os
	//    3 cenarios ja usados no F040BLQ/fValidaExcCAOA
	fValidaVincDevol()

Return

/* ----------------------------------------------------------------------
Static Function fLocNCC
Localiza o titulo de credito (NCC) gerado pela NF de devolucao
atualmente posicionada (SF2), retornando por referencia o Numero de
Atribuicao, cliente e loja para a busca do titulo original.
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fLocNCC(cNumAtr, cCliente, cLoja)
	Local lRet      := .F.
	Local lAbriuSE1 := .F.

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	SE1->(DbSetOrder(1)) // Filial+Prefixo+Num+Parcela+Tipo (busca parcial por Prefixo+Num)

	// Convencao padrao Protheus: o titulo gerado pela NF usa E1_PREFIXO =
	// F2_SERIE e E1_NUM = F2_DOC. CONFIRMAR se e essa a convencao real do
	// ambiente antes de considerar validado em producao.
	If SE1->(MsSeek(xFilial("SE1") + SF2->F2_SERIE + SF2->F2_DOC))

		While SE1->(!Eof()) .And. SE1->E1_FILIAL == xFilial("SE1") .And. SE1->E1_PREFIXO == SF2->F2_SERIE ;
			.And. SE1->E1_NUM == SF2->F2_DOC

			If AllTrim(SE1->E1_TIPO) == "NCC"
				cNumAtr  := AllTrim(SE1->E1_XNUMATR)
				cCliente := SE1->E1_CLIENTE
				cLoja    := SE1->E1_LOJA
				lRet     := .T.
				Exit
			EndIf

			SE1->(DbSkip())

		EndDo

	EndIf

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

Return lRet

/* ----------------------------------------------------------------------
Static Function fLocOrig
Localiza o titulo original (debito - NF/FT) pelo mesmo criterio do
F.13/ID64MIT: Numero de Atribuicao + Empresa/Filial + Cliente/Loja +
tipo de documento de debito. Se encontrado, deixa o alias SE1
posicionado nele (uso por fValidaVincDevol).
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fLocOrig(cNumAtr, cCliente, cLoja)
	Local cAlias := GetNextAlias()
	Local lRet   := .F.

	BeginSQL Alias cAlias
		SELECT R_E_C_N_O_ AS RECSE1
		FROM %Table:SE1% SE1
		WHERE SE1.%NotDel%
		AND   SE1.E1_FILIAL  = %xFilial:SE1%
		AND   SE1.E1_CLIENTE = %Exp:cCliente%
		AND   SE1.E1_LOJA    = %Exp:cLoja%
		AND   SE1.E1_XNUMATR = %Exp:cNumAtr%
		AND   SE1.E1_TIPO IN ('NF','FT')
		AND   SE1.E1_SALDO > 0
		ORDER BY E1_EMISSAO
		FETCH FIRST 1 ROWS ONLY
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(!Eof())

		If Select("SE1") == 0
			DbUseArea(.T., "TOPCONN", RetSqlName("SE1"), "SE1", .T., .F.)
		EndIf

		SE1->(DbGoTo((cAlias)->RECSE1))
		lRet := .T.

	EndIf

	(cAlias)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} F0121302
Encapsulamento da função fValidaVincDevol para uso em outros fontes (MT103FIM).

@type	User Function
@author	Rafael Riego
@since	24/11/2026
@obs	necessário estar posicionado no título desejado
/*/
User Function F0121302()
Return fValidaVincDevol()

/* ----------------------------------------------------------------------
Static Function fValidaVincDevol
Valida a situacao bancaria (via Z20/CAOA68) do titulo original
atualmente posicionado na SE1, aplicando os mesmos 3 cenarios ja
usados em F040BLQ/fValidaExcCAOA:
  1) Sem vinculo -> nao faz nada, titulo segue apto ao F.13
  2) Bordero sem remessa -> remove o vinculo (CAO68CANCTIT), libera
  3) Remessa gerada/confirmacao pendente -> gera instrucao de Pedido
     de Baixa/Cancelamento; titulo so fica apto ao F.13 apos retorno
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fValidaVincDevol()
	Local lTemZ20   := .F.
	Local cStatus   := ""
	Local cBorAtual := ""
	Local lAbriuZ20 := .F.

	If Select("Z20") == 0
		// ChkFile abre a tabela e já carrega todos os índices do dicionário (SIX)
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf


	Z20->(DbSetOrder(1)) // Z20_FILIAL+Z20_TITULO

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
				lTemZ20   := .T.
				cStatus   := AllTrim(Z20->Z20_STATUS)
				cBorAtual := AllTrim(Z20->Z20_BORD)
				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	If lTemZ20 .And. cStatus == "2"

		// Bordero gerado, sem CNAB ainda - remove o vinculo automaticamente
		U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

	ElseIf lTemZ20 .And. cStatus >= "3"

		// cStatus >= "3" - ja tem remessa/confirmacao. Gera a instrucao de
		// Pedido de Baixa/Cancelamento automaticamente (sem pergunta ao
		// usuario - este PE roda fora de contexto interativo/tela) e
		// registra no Z20_LOG que a devolucao esta aguardando esse retorno
		// antes de liberar a compensacao.
		If Empty(AllTrim(Z20->Z20_LOG)) .Or. !("Pedido de Baixa/Cancelamento" $ Z20->Z20_LOG)
			// evita reenvio duplicado se o titulo ja tinha instrucao pendente
			U_C68GERIN(cBorAtual, "devolucao (M460FIM)")
		EndIf

	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return
