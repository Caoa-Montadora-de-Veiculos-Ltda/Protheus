#include "TOTVS.CH"

/* ----------------------------------------------------------------------
User Function F070ACONT
Ponto de entrada nativo do FINA070, chamado ANTES da contabilizacao da
baixa a receber. Documentado pela TOTVS como NAO executado quando a
FINA070 roda via rotina automatica (ExecAuto) - dispara apenas em
baixa MANUAL feita pela tela.

MIT044/GAP019 (ID213) - 3.08.02 "Baixa manual com controle de
cancelamento bancario":
A solucao deve permitir a baixa manual imediata do titulo no Protheus,
mesmo que ele ja tenha vinculo bancario (bordero, remessa, Nosso
Numero ou entrada confirmada) - sem depender do retorno do banco.
Essa baixa NAO deve gerar nenhuma instrucao de cancelamento CNAB; a
comunicacao com o banco passa a ser tratada apenas como controle
informativo e conciliatorio na Z20 (CAOA68).

Este PE nao bloqueia nada - apenas registra o evento no Z20_LOG do
titulo (quando existir controle na Z20) e, se havia uma instrucao de
cancelamento pendente (Z20_STATUS = "5", gerada pelo F040BLQ), marca o
registro como encerrado (status "6"), ja que o titulo foi liquidado
por fora do fluxo bancario e nao ha mais sentido em aguardar retorno
de uma instrucao de cancelamento para ele.

@type   Function
@author Wanderley M Silva
@since  20/08/2026
@see    MIT044/GAP019 (ID213) - 3.08.02 - Baixa manual com controle de cancelamento bancario
@see    https://tdn.totvs.com/pages/releaseview.action?pageId=656331120
---------------------------------------------------------------------- */
User Function F070ACONT()

	fRegBaixaManCAOA()

Return()

/* ----------------------------------------------------------------------
Static Function fRegBaixaManCAOA
Registra no controle Z20 (CAOA68) a baixa manual do titulo posicionado
na SE1, sem gerar nenhuma instrucao bancaria. Se o titulo nao tiver
registro de controle na Z20, nao faz nada (titulo nunca teve vinculo
bancario controlado pela CAOA68).
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fRegBaixaManCAOA()
	Local lAbriuZ20 := .F.
	Local lAchou    := .F.
	Local cStAnt    := ""

	If Select("Z20") == 0
		// ChkFile abre a tabela e já carrega todos os índices do dicionário (SIX)
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	// Mesmo padrao ja usado no F040BLQ: indice 1 da Z20 e Z20_FILIAL+Z20_TITULO,
	// entao busca pelo titulo e percorre ate achar a combinacao exata de
	// Parcela+Prefixo+Tipo.
	Z20->(DbSetOrder(1))

	If Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
			If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
				lAchou := .T.
				Exit
			EndIf
			Z20->(DbSkip())
		EndDo
	EndIf

	// Titulo sem controle na Z20 -> nunca teve vinculo bancario pela CAOA68,
	// nada a fazer aqui.
	If !lAchou
		Return
	EndIf

	cStAnt := AllTrim(Z20->Z20_STATUS)

	RecLock("Z20", .F.)

		Z20->Z20_LOG := AllTrim(Z20->Z20_LOG) + CRLF + ;
			"Baixa manual registrada fora do fluxo bancário (TED/PIX/transferência) em " + ;
			DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserName) + ;
			" - status anterior: " + cStAnt + ;
			". Comunicação com o banco tratada como controle informativo/conciliatório."

		// Se havia instrucao de cancelamento pendente (status "5"), encerra -
		// o titulo foi liquidado por fora, nao ha mais sentido aguardar
		// retorno bancario de uma instrucao de cancelamento para ele.
		If cStAnt == "5"
			Z20->Z20_STATUS := "6"
		EndIf

	Z20->(MsUnLock())

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return
