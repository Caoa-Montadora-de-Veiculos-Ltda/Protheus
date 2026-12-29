#include "TOTVS.CH"

/* ----------------------------------------------------------------------
User Function C68TRJEI
Tratamento de titulos rejeitados no painel FEBA (xCADZI0/xResZI0).
MIT044/GAP019 (ID213) - 3.10: "Quando o retorno bancario apresentar
titulos rejeitados [...] Apos a correcao necessaria no titulo ou na
parametrizacao relacionada [...] o titulo devera ser disponibilizado
novamente para o fluxo de remessa bancaria [...] retornar ao processo
de elegibilidade, geracao de bordero e geracao de nova remessa CNAB
[...] registrar LOG da rejeicao, correcao realizada, usuario
responsavel, data/hora da acao e novo status do titulo."

Opera sobre o titulo atualmente posicionado no alias ZI1 (mesmo padrao
de BXTIT/INCTIT/C68ESTOR neste projeto). So permite a acao quando o
ZI1_XCODST do registro for "3" (Rejeitado).

Acao executada:
1) Remove o vinculo bancario atual (Transferencia FINA060 via
   U_C68CANCT, mesmo mecanismo do Cancelar Bordero da CAOA68) -
   devolve o titulo para carteira "0", limpando banco/agencia/conta/
   nosso numero.
2) Reabre o controle na Z20: limpa Z20_BORD, volta Z20_STATUS para
   "1" (Pendente) - assim o titulo volta a ser candidato na proxima
   geracao de bordero/remessa (fPopula da CAOA68 + integracao CAOAZ08).
3) Grava LOG completo na Z20_LOG (rejeicao original, correcao
   informada pelo usuario, usuario, data/hora, status anterior/novo).

O ZI1_XCODST do registro de retorno historico NAO e alterado - continua
"3" (Rejeitado), pois reflete o que aquele arquivo de retorno
especifico trouxe. O que muda e o estado ATUAL do titulo na Z20, que
passa a refletir a nova tentativa.

@param cCorrecao  Descricao da correcao realizada (obrigatoria)
@return .T. se o titulo foi liberado com sucesso para nova remessa

@type   Function
@author Wanderley M Silva
@since  01/09/2026
@see    MIT044/GAP019 (ID213) - 3.10 - Tratamento de titulos rejeitados
---------------------------------------------------------------------- */
User Function C68TRJEI(cCorrecao)
	Local lRet      := .F.
	Local lAbriuSE1 := .F.
	Local lAbriuZ20 := .F.
	Local cStAnt    := ""
	Local cBorAnt   := ""
	Local cMotivo   := ""

	If Empty(AllTrim(cCorrecao))
		MsgAlert("Descrição da correção realizada é obrigatória.", "Tratamento de Rejeitados")
		Return .F.
	EndIf

	If AllTrim(ZI1->ZI1_XCODST) <> "3"
		MsgAlert("Este registro não está classificado como Rejeitado (código 3) - nada a tratar.", "Tratamento de Rejeitados")
		Return .F.
	EndIf

	cMotivo := AllTrim(ZI1->ZI1_OCORR)

	If Select("SE1") == 0
		ChkFile("SE1")
		lAbriuSE1 := .T.
	EndIf

	SE1->(DbSetOrder(1))

	If !SE1->(MsSeek(xFilial("SE1") + AllTrim(ZI1->ZI1_PREFIX) + AllTrim(ZI1->ZI1_NUM) + AllTrim(ZI1->ZI1_PARCEL)))
		MsgAlert("Título não localizado na SE1.", "Tratamento de Rejeitados")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	If Select("Z20") == 0
		ChkFile("Z20")
		lAbriuZ20 := .T.
	EndIf

	Z20->(DbSetOrder(1)) // Z20_FILIAL+Z20_TITULO

	If !Z20->(MsSeek(xFilial("Z20") + SE1->E1_NUM))
		MsgAlert("Título sem controle na Z20 - nada a liberar para nova remessa.", "Tratamento de Rejeitados")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		If lAbriuZ20
			Z20->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	While Z20->(!Eof()) .And. Z20->Z20_FILIAL == xFilial("Z20") .And. Z20->Z20_TITULO == SE1->E1_NUM
		If Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO
			Exit
		EndIf
		Z20->(DbSkip())
	EndDo

	If !(Z20->Z20_PARCEL == SE1->E1_PARCELA .And. Z20->Z20_PREFIX == SE1->E1_PREFIXO .And. Z20->Z20_TIPO == SE1->E1_TIPO)
		MsgAlert("Registro específico do título não localizado na Z20.", "Tratamento de Rejeitados")
		If lAbriuSE1
			SE1->(DbCloseArea())
		EndIf
		If lAbriuZ20
			Z20->(DbCloseArea())
		EndIf
		Return .F.
	EndIf

	cStAnt  := AllTrim(Z20->Z20_STATUS)
	cBorAnt := AllTrim(Z20->Z20_BORD)

	// Remove o vinculo bancario atual (mesmo mecanismo do Cancelar Bordero)
	lRet := U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

	If lRet

		RecLock("Z20", .F.)
			Z20->Z20_BORD   := Space(Len(Z20->Z20_BORD))
			Z20->Z20_STATUS := "1"  // Pendente - volta a ser candidato para novo bordero/remessa
			Z20->Z20_LOG    := AllTrim(Z20->Z20_LOG) + CRLF + ;
				"TRATAMENTO DE REJEIÇÃO - título " + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + CRLF + ;
				"  Motivo da rejeição (ocorrência): " + cMotivo + CRLF + ;
				"  Borderô anterior: " + cBorAnt + CRLF + ;
				"  Correção realizada: " + AllTrim(cCorrecao) + CRLF + ;
				"  Usuário: " + AllTrim(cUserName) + " em " + DtoC(Date()) + " " + Time() + CRLF + ;
				"  Status anterior: " + cStAnt + " -> Status novo: 1 (Pendente - liberado para nova remessa)"
		Z20->(MsUnLock())

		MsgInfo("Título liberado com sucesso para nova remessa bancária.", "Tratamento de Rejeitados")

	Else

		MsgAlert("Não foi possível remover o vínculo bancário atual. Consulte GetAutoGRLog().", "Tratamento de Rejeitados")

	EndIf

	If lAbriuSE1
		SE1->(DbCloseArea())
	EndIf

	If lAbriuZ20
		Z20->(DbCloseArea())
	EndIf

Return lRet
