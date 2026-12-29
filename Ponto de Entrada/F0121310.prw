#Include "Protheus.ch"

/*
 * F0121310.prw - Chamado 001021 (ID213 FEBA / MIT044 GAP019) - 10/12/2026 - Wanderley M Silva
 * FEBA - Ajuste 09 (Eder, 10/12/2026; FEBA_Ajuste_09_Boletos_Avulsos_IA_V01):
 * conciliacao e baixa de boletos avulsos - boleto emitido no portal do banco,
 * titulo incluido manualmente no Contas a Receber, sem remessa do Protheus e
 * sem ID CNAB. O retorno traz a liquidacao, mas o padrao nao acha o titulo
 * (ZI1_XCODST 5 ou 7, ID CNAB vazio).
 * - U_C68BAVCO: janela "Conciliacao de Boletos Avulsos" da ocorrencia
 *   posicionada: dados do retorno (somente leitura), pesquisa (Exata,
 *   Similaridade, Manual), candidatos ordenados por grupo (Nosso Numero,
 *   CPF/CNPJ, documento ausente, documento divergente) e proximidade
 *   (emissao, vencimento, valor), grau indicativo (CPF/CNPJ 40, emissao 15,
 *   vencimento 25, valor 20 - nao autoriza nada), Vincular, Desvincular e
 *   Confirmar baixa. Nenhuma selecao ou baixa automatica.
 * - Vinculo: ZI1_XTRAT B (pendente de baixa avulsa) e a chave do titulo no
 *   ZI1_XAVCHV (filial + prefixo + numero + parcela + tipo). Baixa: FINA070
 *   ExecAuto (mesmos campos da baixa com banco do F0121911.prw:1383-1388),
 *   banco/agencia/conta e datas do retorno, composicao conferida; resultado
 *   ZI1_XTRAT V (regularizado por baixa avulsa).
 * - U_C68BAVES: estorno da baixa avulsa pela FINA070 (opcao 5, como o
 *   F0229901.prw:766), somente o movimento da FEBA, sem conciliacao bancaria;
 *   volta para B (vinculo mantido).
 * - U_C68BAVRL: consulta "Baixas Avulsas Realizadas" (somente leitura, .xlsx).
 * A ocorrencia "Pendente de conciliacao bancaria" nao e gravada: a FEBA a
 * identifica pela ocorrencia (xCADZI0, fAvulso). Autorizacao: FS_FEBAAV
 * (lista de usuarios; vazio = ninguem). Motivo de baixa: FS_FEBAMB (padrao NOR).
 * Nenhuma funcao grava saldo, SE5/FK5 ou contabilidade diretamente.
 *
 * 18/12/2026 - Chamado 001078 (Ajuste 09 V02): no modo Similaridade o Nosso
 * Numero prioriza e nao elimina: o exato vem primeiro e os similares (documento,
 * emissao, vencimento e valor) continuam na lista. Nosso Numero so com zeros =
 * nao informado. Documento divergente bloqueia mesmo com o Nosso Numero exato.
 */

#DEFINE FEBA_ROT_TRT  "FEBA"
#DEFINE FEBA_HIST_AV  "Baixa de boleto avulso via FEBA"
// Ocorrencias do SISTEMA (SEB->EB_OCORR) de baixa - as mesmas do FEBARECO (FEBA_SIS_BX)
#DEFINE FEBA_SIS_BX   {"06","07","08","36","37","38"}

// Dados do retorno (fDadRet)
#DEFINE D_RECZI1   1
#DEFINE D_BCO      2
#DEFINE D_AGE      3
#DEFINE D_CTA      4
#DEFINE D_ARQ      5
#DEFINE D_NSNUM    6
#DEFINE D_IDCNAB   7
#DEFINE D_DTBX     8
#DEFINE D_DTCRED   9
#DEFINE D_DTVENC  10
#DEFINE D_NOMIN   11
#DEFINE D_VALREC  12
#DEFINE D_JUROS   13
#DEFINE D_MULTA   14
#DEFINE D_DESCON  15
#DEFINE D_ABATIM  16
#DEFINE D_DESPES  17
#DEFINE D_OCORR   18
#DEFINE D_MOTBX   19
#DEFINE D_TRAT    20
#DEFINE D_CHV     21
#DEFINE D_EBOCOR  22
#DEFINE D_COD     23
#DEFINE D_ZI0ID   24
#DEFINE D_IDARQ   25

// Filtros da pesquisa
#DEFINE F_MODO     1
#DEFINE F_FIL      2
#DEFINE F_CGC      3
#DEFINE F_CLI      4
#DEFINE F_LOJA     5
#DEFINE F_NN       6
#DEFINE F_NUM      7
#DEFINE F_EMIS     8
#DEFINE F_TOLEM    9
#DEFINE F_VENC    10
#DEFINE F_TOLVE   11
#DEFINE F_VALOR   12
#DEFINE F_TOLVL   13
#DEFINE F_ABERTO  14
#DEFINE F_SEMID   15
#DEFINE F_MESMO   16

// Linha do candidato
// Chamado 001078 - 1 a 19 na mesma ordem das colunas da fHeadCand: o FWBrowse ordena o array pelo numero da coluna
#DEFINE C_GRAU     1
#DEFINE C_GRUPO    2
#DEFINE C_ELEGTX   3
#DEFINE C_DIVERG   4
#DEFINE C_FILORI   5
#DEFINE C_PREF     6
#DEFINE C_NUM      7
#DEFINE C_PARC     8
#DEFINE C_TIPO     9
#DEFINE C_CLILOJ  10
#DEFINE C_NOME    11
#DEFINE C_CGC     12
#DEFINE C_EMIS    13
#DEFINE C_VENC    14
#DEFINE C_VENCRE  15
#DEFINE C_VALOR   16
#DEFINE C_SALDO   17
#DEFINE C_NUMBCO  18
#DEFINE C_IDCNAB  19
#DEFINE C_RECSE1  20
#DEFINE C_NGRUPO  21
#DEFINE C_PTS     22
#DEFINE C_ELEG    23
#DEFINE C_CHAVE   24
#DEFINE C_DOCDIV  25
#DEFINE C_EXATO   26
#DEFINE C_ORDEM   27
#DEFINE C_TAM     27

/*/{Protheus.doc} C68BAVCO
Baixar Boletos Avulsos (menu Gestao de Creditos da FEBA): janela de
conciliacao da ocorrencia posicionada (ver cabecalho do fonte).
@type    User Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia (ZI1)
@return  Logical, .T. se a ocorrencia mudou (vinculo, desvinculo ou baixa)
/*/
User Function C68BAVCO(nRecZI1)
	Local aRet   := {}
	Local cMsg   := ""
	Local lMudou := .F.

	Default nRecZI1 := 0

	If !fCampos(@cMsg)
		FWAlertWarning(cMsg, "FEBA - Boletos Avulsos")
		Return .F.
	EndIf
	If nRecZI1 <= 0
		FWAlertWarning("Posicione uma ocorrência com Status Operacional 'Pendente de conciliação bancária' ou 'Pendente de baixa avulsa'.", "FEBA - Boletos Avulsos")
		Return .F.
	EndIf

	cMsg := fValOco(nRecZI1, @aRet, .T.)
	If !Empty(cMsg)
		FWAlertWarning(cMsg, "FEBA - Boletos Avulsos")
		Return .F.
	EndIf

	lMudou := fTela(aRet)

Return lMudou

/*/{Protheus.doc} C68BAVES
Estornar Baixa Avulsa: cancela pela FINA070 somente a baixa feita pela FEBA
para a ocorrencia posicionada; a ocorrencia volta para B (vinculo mantido).
@type    User Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia (ZI1)
@return  Logical, .T. se estornou
/*/
User Function C68BAVES(nRecZI1)
	Local aDad    := {}
	Local cMsg    := ""
	Local cJust   := ""
	Local cErro   := ""
	Local lOk     := .F.

	Default nRecZI1 := 0

	If !fCampos(@cMsg)
		FWAlertWarning(cMsg, "FEBA - Estornar Baixa Avulsa")
		Return .F.
	EndIf
	If !U_C68AUTOR("FS_FEBAAV", .F.)
		FWAlertWarning("Usuário sem autorização para estornar baixa avulsa (parâmetro FS_FEBAAV).", "FEBA - Estornar Baixa Avulsa")
		Return .F.
	EndIf
	If nRecZI1 <= 0
		FWAlertWarning("Posicione uma ocorrência com Status Operacional 'Regularizado por baixa avulsa'.", "FEBA - Estornar Baixa Avulsa")
		Return .F.
	EndIf

	cMsg := fValEst(nRecZI1, @aDad)
	If !Empty(cMsg)
		FWAlertWarning(cMsg, "FEBA - Estornar Baixa Avulsa")
		Return .F.
	EndIf

	cJust := fJustif("FEBA - Estornar Baixa Avulsa", "Estornar a baixa avulsa do título " + aDad[2] + " (R$ " + ;
		AllTrim(Transform(aDad[3], "@E 999,999,999.99")) + ")? O título volta a ficar em aberto e a ocorrência fica pendente de baixa avulsa, com o vínculo mantido.")
	If Empty(cJust)
		Return .F.
	EndIf

	If !LockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)
		FWAlertWarning("Outra operação em andamento para esta ocorrência.", "FEBA - Estornar Baixa Avulsa")
		Return .F.
	EndIf
	// Revalida sob a trava
	cMsg := fValEst(nRecZI1, @aDad)
	If !Empty(cMsg)
		cErro := cMsg
	Else
		lOk := fEstBx(nRecZI1, aDad, cJust, @cErro)
	EndIf
	UnLockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)

	If lOk
		FWAlertSuccess("Baixa avulsa estornada. O título voltou a ficar em aberto e a ocorrência está pendente de baixa avulsa.", "FEBA - Estornar Baixa Avulsa")
	Else
		FWAlertError("Estorno não realizado: " + cErro, "FEBA - Estornar Baixa Avulsa")
	EndIf

Return lOk

/*/{Protheus.doc} fCampos
Campos novos do Ajuste 09 no dicionario: ZI1_XTRAT e ZI1_XAVCHV, com
tamanho para a chave completa do titulo.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cMsg, Character, motivo (referencia)
@return  Logical, .T. se o dicionario esta pronto
/*/
Static Function fCampos(cMsg)
	Local nTamChv := GetSX3Cache("E1_FILIAL", "X3_TAMANHO") + GetSX3Cache("E1_PREFIXO", "X3_TAMANHO") + GetSX3Cache("E1_NUM", "X3_TAMANHO") + ;
		GetSX3Cache("E1_PARCELA", "X3_TAMANHO") + GetSX3Cache("E1_TIPO", "X3_TAMANHO")

	If Select("ZI1") == 0
		ChkFile("ZI1")
	EndIf
	If ZI1->(FieldPos("ZI1_XTRAT")) == 0 .Or. ZI1->(FieldPos("ZI1_XAVCHV")) == 0
		cMsg := "O campo ZI1_XAVCHV (vínculo da ocorrência com o título do boleto avulso) não existe no dicionário. Aplique a atualização de dicionário do Ajuste 09 da FEBA."
		Return .F.
	EndIf
	If GetSX3Cache("ZI1_XAVCHV", "X3_TAMANHO") < nTamChv
		cMsg := "O campo ZI1_XAVCHV é menor que a chave do título (filial + prefixo + número + parcela + tipo = " + cValToChar(nTamChv) + "). Ajuste o tamanho no dicionário."
		Return .F.
	EndIf

Return .T.

/*/{Protheus.doc} fValOco
Ocorrencia de boleto avulso: liquidacao do Bradesco (237) com valor recebido,
sem ID CNAB, nao encontrada ou paga no banco e aberta (5/7), nao duplicada e
com tratativa P (pendente), em branco ou B (ja vinculada). Monta os dados do
retorno.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@param   aRet   , Array  , dados do retorno (referencia)
@param   lVinc  , Logical, .T. aceita tambem a ocorrencia ja vinculada (B)
@return  Character, motivo do impedimento (vazio = ok)
/*/
Static Function fValOco(nRecZI1, aRet, lVinc)
	Local cCod  := ""
	Local cTrat := ""

	Default lVinc := .T.

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		Return "Ocorrência não encontrada."
	EndIf

	aRet  := fDadRet(nRecZI1)
	cCod  := AllTrim(ZI1->ZI1_XCODST)
	cTrat := AllTrim(ZI1->ZI1_XTRAT)

	Do Case
		Case cTrat == "V"
			Return "A ocorrência já foi regularizada por baixa avulsa. Para desfazer, use Estornar Baixa Avulsa."
		Case !(cTrat == "P" .Or. Empty(cTrat) .Or. (lVinc .And. cTrat == "B"))
			Return "A ocorrência não está pendente de conciliação (tratativa " + cTrat + ")."
		Case cCod == "4"
			Return "Ocorrência duplicada: sem novo efeito financeiro."
		Case !(cCod == "5" .Or. cCod == "7")
			Return "A ocorrência não é de título não localizado ou pago no banco e aberto no Protheus (situação " + cCod + ")."
		Case !(aRet[D_BCO] == "237")
			Return "Boleto avulso: nesta versão somente o Bradesco (237) CNAB 400."
		Case !Empty(aRet[D_IDCNAB])
			Return "A ocorrência tem ID CNAB (" + aRet[D_IDCNAB] + "): segue o fluxo normal; não é tratada como boleto avulso."
		Case aRet[D_VALREC] <= 0
			Return "A ocorrência não tem valor recebido: não é liquidação."
		Case AScan(FEBA_SIS_BX, aRet[D_EBOCOR]) == 0
			Return "A ocorrência " + aRet[D_OCORR] + " não é liquidação no cadastro de ocorrências (SEB) do banco: não é elegível à baixa avulsa."
		Case Empty(aRet[D_DTBX])
			Return "A ocorrência não tem a data do pagamento."
	EndCase

Return ""

/*/{Protheus.doc} fDadRet
Dados do retorno da ocorrencia (somente leitura). Valor nominal do Bradesco
400 pela linha original (posicoes 153 a 165, 2 decimais), sem gravar nada.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia (posicionada)
@return  Array, posicoes D_*
/*/
Static Function fDadRet(nRecZI1)
	Local aRet  := Array(D_IDARQ)
	Local aBco  := fBcoArq(ZI1->ZI1_ZI0ID, ZI1->ZI1_IDARQ)
	Local cLin  := ""
	Local cNum  := AllTrim(ZI1->ZI1_NUMTIT)

	aRet[D_RECZI1] := nRecZI1
	aRet[D_BCO]    := IIf(Empty(aBco), "", aBco[1])
	aRet[D_AGE]    := IIf(Empty(aBco), "", aBco[2])
	aRet[D_CTA]    := IIf(Empty(aBco), "", aBco[3])
	aRet[D_ARQ]    := IIf(Empty(aBco), "", aBco[4])
	// Chamado 001078 - Nosso Numero so com zeros = nao informado
	aRet[D_NSNUM]  := IIf(Empty(StrTran(AllTrim(ZI1->ZI1_NSNUM), "0", "")), "", AllTrim(ZI1->ZI1_NSNUM))
	// ID CNAB ausente: vazio ou so zeros (controle do participante sem conteudo)
	aRet[D_IDCNAB] := IIf(Empty(StrTran(cNum, "0", "")), "", cNum)
	aRet[D_DTBX]   := ZI1->ZI1_DTBX
	aRet[D_DTCRED] := ZI1->ZI1_DTCRED
	aRet[D_DTVENC] := IIf(ZI1->(FieldPos("ZI1_DTVENC")) > 0, ZI1->ZI1_DTVENC, CtoD(""))
	aRet[D_NOMIN]  := 0
	If aRet[D_BCO] == "237"
		cLin := ZI1->ZI1_LINHA
		If Len(cLin) >= 165 .And. IsDigit(SubStr(cLin, 153, 1))
			aRet[D_NOMIN] := Val(SubStr(cLin, 153, 13)) / 100
		EndIf
	EndIf
	aRet[D_VALREC] := ZI1->ZI1_VALREC
	aRet[D_JUROS]  := ZI1->ZI1_JUROS
	aRet[D_MULTA]  := ZI1->ZI1_MULTA
	aRet[D_DESCON] := ZI1->ZI1_DESCON
	aRet[D_ABATIM] := ZI1->ZI1_ABATIM
	aRet[D_DESPES] := ZI1->ZI1_DESPES
	aRet[D_OCORR]  := AllTrim(ZI1->ZI1_OCORR)
	aRet[D_MOTBX]  := AllTrim(ZI1->ZI1_MOTBX)
	aRet[D_TRAT]   := AllTrim(ZI1->ZI1_XTRAT)
	aRet[D_CHV]    := ZI1->ZI1_XAVCHV
	aRet[D_EBOCOR] := fOcorSis(aRet[D_BCO], aRet[D_OCORR], aRet[D_MOTBX])
	aRet[D_COD]    := AllTrim(ZI1->ZI1_XCODST)
	aRet[D_ZI0ID]  := ZI1->ZI1_ZI0ID
	aRet[D_IDARQ]  := ZI1->ZI1_IDARQ

Return aRet

/*/{Protheus.doc} fOcorSis
Ocorrencia do sistema (EB_OCORR) da ocorrencia do banco, com a mesma busca
do FEBARECO (banco + ocorrencia do banco + R; primeiro com o motivo).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cBanco , Character, banco
@param   cOcorr , Character, ocorrencia do banco
@param   cMotivo, Character, motivo do banco
@return  Character, EB_OCORR (vazio se nao achar)
/*/
Static Function fOcorSis(cBanco, cOcorr, cMotivo)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cRet      := ""

	If Empty(cBanco) .Or. Empty(cOcorr)
		Return ""
	EndIf

	cQuery := "SELECT EB_OCORR FROM " + RetSqlName("SEB") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND EB_FILIAL = '" + xFilial("SEB") + "' "
	cQuery += "   AND EB_BANCO = '" + PadR(cBanco, GetSX3Cache("EB_BANCO", "X3_TAMANHO")) + "' "
	cQuery += "   AND TRIM(EB_REFBAN) = '" + cOcorr + "' AND EB_TIPO = 'R' "
	cQuery += " ORDER BY CASE WHEN TRIM(EB_MOTBAN) = '" + IIf(Empty(cMotivo), "#", cMotivo) + "' THEN 0 "
	cQuery += "               WHEN TRIM(NVL(EB_MOTBAN, ' ')) IS NULL THEN 1 ELSE 2 END "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		cRet := AllTrim((cAliasQry)->EB_OCORR)
	EndIf
	(cAliasQry)->(DbCloseArea())

Return cRet

/*/{Protheus.doc} fBcoArq
Banco, agencia, conta e nome do arquivo do retorno (ZI0 e, sem ela, FI0) -
mesma regra do F0121309 (fBcoArq).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cZI0Id, Character, ZI1_ZI0ID
@param   cIdArq, Character, ZI1_IDARQ
@return  Array, {banco, agencia, conta, arquivo} (vazio se nao achar)
/*/
Static Function fBcoArq(cZI0Id, cIdArq)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lTemBco   := ZI0->(FieldPos("ZI0_BCO")) > 0
	Local aRet      := {}

	cQuery := "SELECT FI0.FI0_BCO, FI0.FI0_AGE, FI0.FI0_CTA, FI0.FI0_ARQ"
	If lTemBco
		cQuery += ", NVL((SELECT MAX(ZI0.ZI0_BCO) FROM " + RetSqlName("ZI0") + " ZI0 WHERE ZI0.ZI0_ID = '" + cZI0Id + "' AND ZI0.D_E_L_E_T_ = ' '), ' ') ZBCO "
		cQuery += ", NVL((SELECT MAX(ZI0.ZI0_AGE) FROM " + RetSqlName("ZI0") + " ZI0 WHERE ZI0.ZI0_ID = '" + cZI0Id + "' AND ZI0.D_E_L_E_T_ = ' '), ' ') ZAGE "
		cQuery += ", NVL((SELECT MAX(ZI0.ZI0_CTA) FROM " + RetSqlName("ZI0") + " ZI0 WHERE ZI0.ZI0_ID = '" + cZI0Id + "' AND ZI0.D_E_L_E_T_ = ' '), ' ') ZCTA "
	Else
		cQuery += ", ' ' ZBCO, ' ' ZAGE, ' ' ZCTA "
	EndIf
	cQuery += "  FROM " + RetSqlName("FI0") + " FI0 "
	cQuery += " WHERE FI0.D_E_L_E_T_ = ' ' AND FI0.FI0_IDARQ = '" + cIdArq + "' "
	cQuery += " ORDER BY FI0.R_E_C_N_O_ DESC "
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		If Empty((cAliasQry)->ZBCO)
			aRet := {AllTrim((cAliasQry)->FI0_BCO), AllTrim((cAliasQry)->FI0_AGE), AllTrim((cAliasQry)->FI0_CTA), AllTrim((cAliasQry)->FI0_ARQ)}
		Else
			aRet := {AllTrim((cAliasQry)->ZBCO), AllTrim((cAliasQry)->ZAGE), AllTrim((cAliasQry)->ZCTA), AllTrim((cAliasQry)->FI0_ARQ)}
		EndIf
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fBcoSA6
Banco do retorno no cadastro de bancos (SA6), para a baixa (AUTBANCO /
AUTAGENCIA / AUTCONTA) - mesma regra do F0121309 (fBcoRet).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet, Array, dados do retorno
@return  Array, {A6_COD, A6_AGENCIA, A6_NUMCON} (vazio se nao achar)
/*/
Static Function fBcoSA6(aRet)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local aBco      := {}

	If Empty(aRet[D_BCO])
		Return {}
	EndIf

	cQuery := "SELECT A6_COD, A6_AGENCIA, A6_NUMCON FROM " + RetSqlName("SA6") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND TRIM(A6_COD) = '" + aRet[D_BCO] + "' "
	cQuery += "   AND TRIM(A6_AGENCIA) = '" + aRet[D_AGE] + "' "
	cQuery += "   AND TRIM(A6_NUMCON) = '" + aRet[D_CTA] + "' "
	cQuery += " ORDER BY CASE WHEN A6_FILIAL = '" + xFilial("SA6") + "' THEN 0 ELSE 1 END "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		aBco := {(cAliasQry)->A6_COD, (cAliasQry)->A6_AGENCIA, (cAliasQry)->A6_NUMCON}
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aBco

/*/{Protheus.doc} fTela
Janela "Conciliacao de Boletos Avulsos": dados do retorno, pesquisa,
candidatos e conferencia (Vincular, Desvincular, Confirmar baixa).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet, Array, dados do retorno (fDadRet)
@return  Logical, .T. se a ocorrencia mudou
/*/
Static Function fTela(aRet)
	Local aCoors  := FwGetDialogSize()
	Local aCand   := {}
	Local aFil    := fFilIni(aRet)
	Local aHead   := fHeadCand()
	Local aModo   := {"Exata", "Similaridade", "Manual"}
	Local cJust   := Space(200)
	Local lConf   := .F.
	Local lMudou  := .F.
	Local nX      := 0
	Local oDlg
	Local oPnlRet
	Local oPnlPes
	Local oPnlGrd
	Local oPnlRod
	Local oBrw
	Local oColumn
	Local oFntB   := TFont():New("Arial", , -11, , .T.)

	oDlg := TDialog():New(aCoors[1], aCoors[2], aCoors[3] * 0.9, aCoors[4] * 0.95, "Conciliação de Boletos Avulsos",,,,,,,,, .T.)

	// Dados do retorno bancario (somente leitura)
	oPnlRet := TPanel():New(0, 0, "", oDlg, , , , , , 0, 48, .F., .T.)
	oPnlRet:Align := CONTROL_ALIGN_TOP
	TSay():New(003, 004, {|| "DADOS DO RETORNO BANCÁRIO (somente leitura)"}, oPnlRet, , oFntB, , , , .T., , , 300, 08)
	TSay():New(013, 004, {|| "Banco " + aRet[D_BCO] + "   Agência " + aRet[D_AGE] + "   Conta " + aRet[D_CTA] + "   Arquivo " + aRet[D_ARQ] + ;
		"   Ocorrência " + aRet[D_OCORR] + IIf(Empty(aRet[D_MOTBX]), "", " motivos " + aRet[D_MOTBX])}, oPnlRet, , , , , , .T., , , 600, 08)
	TSay():New(023, 004, {|| "Nosso Número " + IIf(Empty(aRet[D_NSNUM]), "não informado", aRet[D_NSNUM]) + ;
		"   ID CNAB: ausente   CPF/CNPJ do pagador: não informado no retorno   Emissão: não informada no retorno" + ;
		"   Vencimento " + fDtTxt(aRet[D_DTVENC]) + "   Pagamento " + fDtTxt(aRet[D_DTBX]) + "   Crédito " + fDtTxt(aRet[D_DTCRED])}, oPnlRet, , , , , , .T., , , 700, 08)
	TSay():New(033, 004, {|| "Valor nominal " + fVlTxt(aRet[D_NOMIN]) + "   Recebido " + fVlTxt(aRet[D_VALREC]) + "   Juros " + fVlTxt(aRet[D_JUROS]) + ;
		"   Multa " + fVlTxt(aRet[D_MULTA]) + "   Desconto " + fVlTxt(aRet[D_DESCON]) + "   Abatimento " + fVlTxt(aRet[D_ABATIM]) + ;
		"   Despesa " + fVlTxt(aRet[D_DESPES]) + "      Situação: " + fSitTxt(aRet)}, oPnlRet, , oFntB, , , , .T., , , 800, 08)

	// Pesquisa dos titulos
	oPnlPes := TPanel():New(0, 0, "", oDlg, , , , , , 0, 46, .F., .T.)
	oPnlPes:Align := CONTROL_ALIGN_TOP
	TSay():New(004, 004, {|| "Modo"}, oPnlPes, , , , , , .T., , , 030, 08)
	TComboBox():New(002, 026, {|u| IIf(PCount() > 0, aFil[F_MODO] := u, aFil[F_MODO])}, aModo, 060, 012, oPnlPes, , , , , , .T.)
	TSay():New(004, 092, {|| "Filial origem"}, oPnlPes, , , , , , .T., , , 040, 08)
	TGet():New(002, 132, {|u| IIf(PCount() > 0, aFil[F_FIL] := u, aFil[F_FIL])}, oPnlPes, 045, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(004, 184, {|| "CPF/CNPJ"}, oPnlPes, , , , , , .T., , , 030, 08)
	TGet():New(002, 214, {|u| IIf(PCount() > 0, aFil[F_CGC] := u, aFil[F_CGC])}, oPnlPes, 070, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(004, 290, {|| "Cliente/Loja"}, oPnlPes, , , , , , .T., , , 040, 08)
	TGet():New(002, 328, {|u| IIf(PCount() > 0, aFil[F_CLI] := u, aFil[F_CLI])}, oPnlPes, 040, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TGet():New(002, 370, {|u| IIf(PCount() > 0, aFil[F_LOJA] := u, aFil[F_LOJA])}, oPnlPes, 020, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(004, 396, {|| "Nosso Número"}, oPnlPes, , , , , , .T., , , 045, 08)
	TGet():New(002, 440, {|u| IIf(PCount() > 0, aFil[F_NN] := u, aFil[F_NN])}, oPnlPes, 060, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(004, 506, {|| "Número"}, oPnlPes, , , , , , .T., , , 030, 08)
	TGet():New(002, 532, {|u| IIf(PCount() > 0, aFil[F_NUM] := u, aFil[F_NUM])}, oPnlPes, 050, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)

	TSay():New(019, 004, {|| "Emissão"}, oPnlPes, , , , , , .T., , , 030, 08)
	TGet():New(017, 032, {|u| IIf(PCount() > 0, aFil[F_EMIS] := u, aFil[F_EMIS])}, oPnlPes, 050, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 086, {|| "±"}, oPnlPes, , , , , , .T., , , 008, 08)
	TGet():New(017, 094, {|u| IIf(PCount() > 0, aFil[F_TOLEM] := u, aFil[F_TOLEM])}, oPnlPes, 020, 010, "@E 99",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 118, {|| "dias   Vencimento"}, oPnlPes, , , , , , .T., , , 055, 08)
	TGet():New(017, 172, {|u| IIf(PCount() > 0, aFil[F_VENC] := u, aFil[F_VENC])}, oPnlPes, 050, 010, "@D",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 226, {|| "±"}, oPnlPes, , , , , , .T., , , 008, 08)
	TGet():New(017, 234, {|u| IIf(PCount() > 0, aFil[F_TOLVE] := u, aFil[F_TOLVE])}, oPnlPes, 020, 010, "@E 99",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 258, {|| "dias   Valor"}, oPnlPes, , , , , , .T., , , 040, 08)
	TGet():New(017, 296, {|u| IIf(PCount() > 0, aFil[F_VALOR] := u, aFil[F_VALOR])}, oPnlPes, 060, 010, "@E 999,999,999.99",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 360, {|| "±"}, oPnlPes, , , , , , .T., , , 008, 08)
	TGet():New(017, 368, {|u| IIf(PCount() > 0, aFil[F_TOLVL] := u, aFil[F_TOLVL])}, oPnlPes, 020, 010, "@E 99",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TSay():New(019, 392, {|| "%"}, oPnlPes, , , , , , .T., , , 010, 08)

	TCheckBox():New(032, 004, "Em aberto", {|u| IIf(PCount() > 0, aFil[F_ABERTO] := u, aFil[F_ABERTO])}, oPnlPes, 050, 10,,,,,,,, .T.)
	TCheckBox():New(032, 060, "Sem ID CNAB", {|u| IIf(PCount() > 0, aFil[F_SEMID] := u, aFil[F_SEMID])}, oPnlPes, 060, 10,,,,,,,, .T.)
	TCheckBox():New(032, 126, "Mesmo CPF/CNPJ (desmarcado = pesquisa ampliada)", {|u| IIf(PCount() > 0, aFil[F_MESMO] := u, aFil[F_MESMO])}, oPnlPes, 180, 10,,,,,,,, .T.)
	TButton():New(030, 410, "Pesquisar", oPnlPes, {|| fPesqTela(aRet, aFil, aCand, oBrw)}, 050, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(030, 464, "Limpar"   , oPnlPes, {|| fLimpaFil(aFil), ASize(aCand, 0), oBrw:SetArray(aCand), oBrw:Refresh(.T.)}, 050, 12,,,.F.,.T.,.F.,,.F.,,,.F.)

	// Conferencia e acoes
	oPnlRod := TPanel():New(0, 0, "", oDlg, , , , , , 0, 34, .F., .T.)
	oPnlRod:Align := CONTROL_ALIGN_BOTTOM
	TSay():New(004, 004, {|| "Justificativa / evidência (obrigatória em divergências ou sem CPF/CNPJ)"}, oPnlRod, , , , , , .T., , , 250, 08)
	TGet():New(012, 004, {|u| IIf(PCount() > 0, cJust := u, cJust)}, oPnlRod, 330, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.)
	TCheckBox():New(024, 004, "Conferi a identificação e o boleto original", {|u| IIf(PCount() > 0, lConf := u, lConf)}, oPnlRod, 200, 10,,,,,,,, .T.)
	TButton():New(010, 345, "Vincular título"  , oPnlRod, {|| IIf(fVincula(aRet, aCand, oBrw, AllTrim(cJust), lConf), (lMudou := .T.), Nil)}, 060, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(010, 409, "Desvincular"      , oPnlRod, {|| IIf(fDesvinc(aRet, AllTrim(cJust)), (lMudou := .T.), Nil)}, 055, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(010, 468, "Confirmar baixa"  , oPnlRod, {|| IIf(fConfBx(aRet, lConf), (lMudou := .T., oDlg:End()), Nil)}, 060, 12,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(010, 532, "Fechar"           , oPnlRod, {|| oDlg:End()}, 045, 12,,,.F.,.T.,.F.,,.F.,,,.F.)

	// Candidatos (selecao unica = linha posicionada)
	oPnlGrd := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
	oPnlGrd:Align := CONTROL_ALIGN_ALLCLIENT

	oBrw := FWBrowse():New(oPnlGrd)
	oBrw:DisableFilter()
	oBrw:DisableConfig()
	oBrw:DisableReport()
	oBrw:DisableSeek()
	oBrw:DisableSaveConfig()
	oBrw:SetDataArrayoBrowse()
	oBrw:SetArray(aCand)
	For nX := 1 To Len(aHead)
		oColumn := FWBrwColumn():New()
		oColumn:SetTitle(aHead[nX][1])
		oColumn:SetType(aHead[nX][2])
		oColumn:SetSize(aHead[nX][3])
		oColumn:SetDecimal(aHead[nX][4])
		oColumn:SetPicture(aHead[nX][5])
		oColumn:SetData(fBlkCand(oBrw, aCand, aHead[nX][6]))
		oBrw:SetColumns({oColumn})
	Next nX
	oBrw:Activate()

	// Pesquisa inicial pelos dados do retorno (nada e selecionado automaticamente)
	fPesqTela(aRet, aFil, aCand, oBrw, .T.)

	oDlg:Activate(,,,.T.)

Return lMudou

/*/{Protheus.doc} fFilIni
Filtros iniciais da pesquisa: modo Similaridade, vencimento e valor nominal
do retorno (valor recebido sem o nominal), tolerancias da proposta (emissao
e vencimento +-5 dias, valor +-10%), em aberto, sem ID CNAB e mesmo CPF/CNPJ.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet, Array, dados do retorno
@return  Array, filtros (posicoes F_*)
/*/
Static Function fFilIni(aRet)
	Local aFil := Array(F_MESMO)

	aFil[F_MODO]   := "Similaridade"
	aFil[F_FIL]    := Space(GetSX3Cache("E1_FILORIG", "X3_TAMANHO"))
	aFil[F_CGC]    := Space(18)
	aFil[F_CLI]    := Space(GetSX3Cache("E1_CLIENTE", "X3_TAMANHO"))
	aFil[F_LOJA]   := Space(GetSX3Cache("E1_LOJA", "X3_TAMANHO"))
	aFil[F_NN]     := PadR(aRet[D_NSNUM], GetSX3Cache("E1_NUMBCO", "X3_TAMANHO"))
	aFil[F_NUM]    := Space(GetSX3Cache("E1_NUM", "X3_TAMANHO"))
	aFil[F_EMIS]   := CtoD("")
	aFil[F_TOLEM]  := 5
	aFil[F_VENC]   := aRet[D_DTVENC]
	aFil[F_TOLVE]  := 5
	aFil[F_VALOR]  := IIf(aRet[D_NOMIN] > 0, aRet[D_NOMIN], aRet[D_VALREC])
	aFil[F_TOLVL]  := 10
	aFil[F_ABERTO] := .T.
	aFil[F_SEMID]  := .T.
	aFil[F_MESMO]  := .T.

Return aFil

/*/{Protheus.doc} fLimpaFil
Limpa os filtros de identificacao e datas (mantem modo, tolerancias e
marcacoes).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aFil, Array, filtros
@return  Nil
/*/
Static Function fLimpaFil(aFil)

	aFil[F_FIL]   := Space(Len(aFil[F_FIL]))
	aFil[F_CGC]   := Space(Len(aFil[F_CGC]))
	aFil[F_CLI]   := Space(Len(aFil[F_CLI]))
	aFil[F_LOJA]  := Space(Len(aFil[F_LOJA]))
	aFil[F_NN]    := Space(Len(aFil[F_NN]))
	aFil[F_NUM]   := Space(Len(aFil[F_NUM]))
	aFil[F_EMIS]  := CtoD("")
	aFil[F_VENC]  := CtoD("")
	aFil[F_VALOR] := 0

Return Nil

/*/{Protheus.doc} fPesqTela
Pesquisa os candidatos, classifica e atualiza a grid (mesmo array).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet  , Array  , dados do retorno
@param   aFil  , Array  , filtros
@param   aCand , Array  , candidatos (atualizado no lugar)
@param   oBrw  , Object , grid
@param   lInic , Logical, .T. pesquisa inicial (sem aviso de filtro)
@return  Nil
/*/
Static Function fPesqTela(aRet, aFil, aCand, oBrw, lInic)
	Local aNovos := {}
	Local cMsg   := ""
	Local nX     := 0

	Default lInic := .F.

	cMsg := fPesq(aRet, aFil, @aNovos)
	ASize(aCand, 0)
	For nX := 1 To Len(aNovos)
		AAdd(aCand, aNovos[nX])
	Next nX
	oBrw:SetArray(aCand)
	oBrw:Refresh(.T.)

	If !Empty(cMsg) .And. !lInic
		FWAlertWarning(cMsg, "FEBA - Boletos Avulsos")
	ElseIf Empty(aCand) .And. !lInic
		FWAlertInfo("Nenhum título localizado com os filtros informados. A ocorrência continua pendente de conciliação; amplie a pesquisa (modo Similaridade, tolerâncias ou Mesmo CPF/CNPJ desmarcado).", "FEBA - Boletos Avulsos")
	EndIf

Return Nil

/*/{Protheus.doc} fPesq
Pesquisa dos titulos candidatos na SE1 (somente leitura), limitada a 500
linhas: especies de recebivel (sem RA, NCC e abatimentos), com os filtros
do modo (Exata e Manual sem tolerancia; Similaridade com as tolerancias).
Exige pelo menos um filtro seletivo.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet , Array, dados do retorno
@param   aFil , Array, filtros
@param   aCand, Array, candidatos classificados (referencia)
@return  Character, aviso (vazio = ok)
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - na Similaridade o Nosso Numero traz o titulo exato OU os similares pelos demais criterios (antes eliminava os similares); o limite de 500 fica com o Nosso Numero exato e os valores mais proximos.
/*/
Static Function fPesq(aRet, aFil, aCand)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cSimil    := ""	// Chamado 001078 - criterios de similaridade
	Local cNN       := AllTrim(aFil[F_NN])	// Chamado 001078
	Local cCgc      := fSoDig(aFil[F_CGC])
	Local cModo     := AllTrim(aFil[F_MODO])
	Local lTol      := cModo == "Similaridade"
	Local nTolEm    := IIf(lTol, aFil[F_TOLEM], 0)
	Local nTolVe    := IIf(lTol, aFil[F_TOLVE], 0)
	Local nTolVl    := IIf(lTol, aFil[F_TOLVL], 0)
	Local lSelet    := .F.
	Local lSelSim   := .F.	// Chamado 001078 - ha criterio de similaridade seletivo
	Local oUso      := Nil
	Local aLin      := {}

	aCand := {}

	cQuery := "SELECT SE1.R_E_C_N_O_ RECSE1, SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, "
	cQuery += "       SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_EMISSAO, SE1.E1_VENCTO, SE1.E1_VENCREA, SE1.E1_VALOR, SE1.E1_SALDO, "
	cQuery += "       SE1.E1_NUMBCO, SE1.E1_IDCNAB, SE1.E1_NUMBOR, SE1.E1_BAIXA, "
	cQuery += "       NVL((SELECT MAX(SA1.A1_NOME) FROM " + RetSqlName("SA1") + " SA1 "
	cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') NOMECLI, "
	cQuery += "       NVL((SELECT MAX(SA1.A1_CGC) FROM " + RetSqlName("SA1") + " SA1 "
	cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') CGC "
	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' "
	// Especies de recebivel: sem RA, NCC e abatimentos (tipo terminado em "-")
	cQuery += "   AND SE1.E1_TIPO NOT IN ('RA ', 'NCC') AND SUBSTR(SE1.E1_TIPO, 3, 1) <> '-' "
	If aFil[F_ABERTO]
		cQuery += "   AND SE1.E1_SALDO > 0 "
	EndIf
	If aFil[F_SEMID]
		cQuery += "   AND SE1.E1_IDCNAB = ' ' "
	EndIf
	If !Empty(aFil[F_FIL])
		cQuery += "   AND SE1.E1_FILORIG LIKE '" + AllTrim(aFil[F_FIL]) + "%' "
	EndIf
	If !Empty(aFil[F_CLI])
		lSelet := .T.
		cQuery += "   AND SE1.E1_CLIENTE = '" + PadR(AllTrim(aFil[F_CLI]), GetSX3Cache("E1_CLIENTE", "X3_TAMANHO")) + "' "
		If !Empty(aFil[F_LOJA])
			cQuery += "   AND SE1.E1_LOJA = '" + PadR(AllTrim(aFil[F_LOJA]), GetSX3Cache("E1_LOJA", "X3_TAMANHO")) + "' "
		EndIf
	EndIf
	If !Empty(aFil[F_NUM])
		lSelet := .T.
		cQuery += "   AND SE1.E1_NUM = '" + PadR(AllTrim(aFil[F_NUM]), GetSX3Cache("E1_NUM", "X3_TAMANHO")) + "' "
	EndIf
	// Mesmo CPF/CNPJ: documento exato (todas as lojas com o documento); desmarcado = pesquisa ampliada
	If aFil[F_MESMO] .And. !Empty(cCgc)
		lSelSim := .T.
		cSimil += "   AND EXISTS (SELECT 1 FROM " + RetSqlName("SA1") + " SA1 WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA "
		cSimil += "                  AND TRIM(SA1.A1_CGC) = '" + cCgc + "' AND SA1.D_E_L_E_T_ = ' ') "
	EndIf
	If !Empty(aFil[F_EMIS])
		lSelSim := .T.
		cSimil += "   AND SE1.E1_EMISSAO BETWEEN '" + DtoS(aFil[F_EMIS] - nTolEm) + "' AND '" + DtoS(aFil[F_EMIS] + nTolEm) + "' "
	EndIf
	If !Empty(aFil[F_VENC])
		lSelSim := .T.
		cSimil += "   AND (SE1.E1_VENCTO BETWEEN '" + DtoS(aFil[F_VENC] - nTolVe) + "' AND '" + DtoS(aFil[F_VENC] + nTolVe) + "' "
		cSimil += "     OR SE1.E1_VENCREA BETWEEN '" + DtoS(aFil[F_VENC] - nTolVe) + "' AND '" + DtoS(aFil[F_VENC] + nTolVe) + "') "
	EndIf
	If aFil[F_VALOR] > 0
		cSimil += "   AND SE1.E1_VALOR BETWEEN " + fNumSql(aFil[F_VALOR] * (1 - nTolVl / 100)) + " AND " + fNumSql(aFil[F_VALOR] * (1 + nTolVl / 100)) + " "
	EndIf
	// Chamado 001078 - na Similaridade o Nosso Numero exato se soma aos similares; nos demais modos (ou sem outro criterio) restringe
	If Empty(cNN)
		cQuery += cSimil
	ElseIf lTol .And. lSelSim
		cQuery += "   AND (TRIM(SE1.E1_NUMBCO) = '" + cNN + "' OR (1 = 1 " + cSimil + ")) "
	Else
		cQuery += "   AND TRIM(SE1.E1_NUMBCO) = '" + cNN + "' " + cSimil
	EndIf
	lSelet := lSelet .Or. lSelSim .Or. !Empty(cNN)
	cQuery += " ORDER BY " + IIf(Empty(cNN), "", "CASE WHEN TRIM(SE1.E1_NUMBCO) = '" + cNN + "' THEN 0 ELSE 1 END, ")
	cQuery += "ABS(SE1.E1_VALOR - " + fNumSql(aFil[F_VALOR]) + "), SE1.R_E_C_N_O_ "
	cQuery := "SELECT * FROM (" + cQuery + ") WHERE ROWNUM <= 500 "

	// Sem filtro seletivo nao varre a SE1 (valor sozinho nao identifica)
	If !lSelet
		Return "Informe pelo menos um filtro de identificação ou data (CPF/CNPJ com Mesmo CPF/CNPJ, cliente, Nosso Número, número, emissão ou vencimento)."
	EndIf

	oUso      := fChvUso(aRet[D_RECZI1])
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		aLin := fCandLin(cAliasQry, aRet, aFil, cCgc, oUso)
		AAdd(aCand, aLin)
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())
	FreeObj(oUso)

	// Grupo (NN, CPF/CNPJ, documento ausente, divergente) e proximidade: emissao, vencimento, valor; desempate pela chave
	ASort(aCand, , , {|x, y| x[C_ORDEM] < y[C_ORDEM]})

Return IIf(Len(aCand) >= 500, "Foram listados os primeiros 500 títulos: refine a pesquisa.", "")

/*/{Protheus.doc} fCandLin
Linha do candidato: grupo, grau indicativo, divergencias e elegibilidade.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cAliasQry, Character, consulta posicionada
@param   aRet     , Array    , dados do retorno
@param   aFil     , Array    , filtros
@param   cCgc     , Character, CPF/CNPJ informado (so digitos)
@param   oUso     , Object   , chaves ja vinculadas a outra ocorrencia
@return  Array, linha (posicoes C_*)
/*/
Static Function fCandLin(cAliasQry, aRet, aFil, cCgc, oUso)
	Local aLin    := Array(C_TAM)
	Local cCgcTit := fSoDig((cAliasQry)->CGC)
	Local cChave  := (cAliasQry)->E1_FILIAL + (cAliasQry)->E1_PREFIXO + (cAliasQry)->E1_NUM + (cAliasQry)->E1_PARCELA + (cAliasQry)->E1_TIPO
	Local dEmis   := StoD((cAliasQry)->E1_EMISSAO)
	Local dVenc   := StoD((cAliasQry)->E1_VENCTO)
	Local dVencRe := StoD((cAliasQry)->E1_VENCREA)
	Local nValor  := Val(cValToChar((cAliasQry)->E1_VALOR))
	Local nSaldo  := Val(cValToChar((cAliasQry)->E1_SALDO))
	Local lNN     := !Empty(aRet[D_NSNUM]) .And. AllTrim((cAliasQry)->E1_NUMBCO) == aRet[D_NSNUM]
	Local lDocInf := !Empty(cCgc)
	Local lDocEq  := lDocInf .And. cCgcTit == cCgc
	Local nGrupo  := 0
	Local nPts    := 0
	Local nMax    := 0
	Local nQtdCri := 0
	Local nDifEm  := 99999
	Local nDifVe  := 99999
	Local nDifVl  := 999999999
	Local cDiv    := ""
	Local cEleg   := ""
	Local lExato  := .T.

	// Grupo da evidencia (V01 secao 5.4)
	Do Case
		Case lNN
			nGrupo := 1
		Case lDocEq
			nGrupo := 2
		Case !lDocInf
			nGrupo := 3
		Otherwise
			nGrupo := 4
	EndCase

	// Grau indicativo: CPF/CNPJ 40, emissao 15, vencimento 25, valor 20; criterio ausente nao pontua
	If lDocInf
		nQtdCri++
		nMax += 40
		nPts += IIf(lDocEq, 40, 0)
		If !lDocEq
			cDiv   += "Documento divergente; "
			lExato := .F.
		EndIf
	Else
		cDiv += "CPF/CNPJ não informado; "
	EndIf
	If !Empty(aFil[F_EMIS])
		nQtdCri++
		nMax   += 15
		nDifEm := Abs(dEmis - aFil[F_EMIS])
		nPts   += fPtsProx(nDifEm, aFil[F_TOLEM], 15)
		If nDifEm <> 0
			cDiv   += "Emissão " + fSinal(dEmis - aFil[F_EMIS]) + " dia(s); "
			lExato := .F.
		EndIf
	Else
		cDiv += "Emissão não avaliada; "
	EndIf
	If !Empty(aFil[F_VENC])
		nQtdCri++
		nMax   += 25
		nDifVe := Min(Abs(dVenc - aFil[F_VENC]), Abs(dVencRe - aFil[F_VENC]))
		nPts   += fPtsProx(nDifVe, aFil[F_TOLVE], 25)
		If nDifVe <> 0
			cDiv   += "Vencimento " + fSinal(dVenc - aFil[F_VENC]) + " dia(s); "
			lExato := .F.
		EndIf
	EndIf
	If aFil[F_VALOR] > 0
		nQtdCri++
		nMax   += 20
		nDifVl := Abs(nValor - aFil[F_VALOR])
		nPts   += fPtsProx(nDifVl / aFil[F_VALOR] * 100, aFil[F_TOLVL], 20)
		If nDifVl > 0.009
			cDiv   += "Valor " + IIf(nValor > aFil[F_VALOR], "+", "-") + AllTrim(Transform(nDifVl, "@E 999,999,999.99")) + "; "
			lExato := .F.
		EndIf
	EndIf
	If !lDocInf .And. !lNN
		lExato := .F.
	EndIf

	// Elegibilidade a baixa avulsa (a pesquisa e ampla; a baixa, restritiva)
	// Chamado 001078 - documento divergente bloqueia tambem com o Nosso Numero exato (grupo 1)
	Do Case
		Case lDocInf .And. !lDocEq
			cEleg := "Bloqueado: documento divergente (sem fluxo excepcional homologado na V01)"
		Case nSaldo <= 0
			cEleg := "Bloqueado: título sem saldo"
		Case Abs(nSaldo - nValor) > 0.009
			cEleg := "Bloqueado: saldo parcial (pagamento parcial anterior)"
		Case !Empty((cAliasQry)->E1_IDCNAB)
			cEleg := "Bloqueado: título com ID CNAB (fluxo normal de remessa)"
		Case !Empty((cAliasQry)->E1_NUMBOR)
			cEleg := "Bloqueado: título em borderô (remessa ativa)"
		Case oUso:HasProperty(RTrim(cChave))
			cEleg := "Bloqueado: já vinculado a outra ocorrência"
		Otherwise
			cEleg := "Elegível"
	EndCase

	aLin[C_GRAU]    := fGrau(nPts, nMax, nQtdCri)
	aLin[C_GRUPO]   := IIf(nGrupo == 1, "Nosso Número exato", IIf(nGrupo == 2, "CPF/CNPJ exato", IIf(nGrupo == 3, "Documento ausente", "Documento divergente")))
	aLin[C_FILORI]  := AllTrim((cAliasQry)->E1_FILORIG)
	aLin[C_PREF]    := AllTrim((cAliasQry)->E1_PREFIXO)
	aLin[C_NUM]     := AllTrim((cAliasQry)->E1_NUM)
	aLin[C_PARC]    := AllTrim((cAliasQry)->E1_PARCELA)
	aLin[C_TIPO]    := AllTrim((cAliasQry)->E1_TIPO)
	aLin[C_CLILOJ]  := AllTrim((cAliasQry)->E1_CLIENTE) + "/" + AllTrim((cAliasQry)->E1_LOJA)
	aLin[C_NOME]    := AllTrim((cAliasQry)->NOMECLI)
	aLin[C_CGC]     := fMascDoc(cCgcTit)
	aLin[C_EMIS]    := dEmis
	aLin[C_VENC]    := dVenc
	aLin[C_VENCRE]  := dVencRe
	aLin[C_VALOR]   := nValor
	aLin[C_SALDO]   := nSaldo
	aLin[C_NUMBCO]  := AllTrim((cAliasQry)->E1_NUMBCO)
	aLin[C_IDCNAB]  := AllTrim((cAliasQry)->E1_IDCNAB)
	aLin[C_DIVERG]  := IIf(lExato, "Nenhuma", AllTrim(cDiv))
	aLin[C_ELEGTX]  := cEleg
	aLin[C_RECSE1]  := Val(cValToChar((cAliasQry)->RECSE1))
	aLin[C_NGRUPO]  := nGrupo
	aLin[C_PTS]     := nPts
	aLin[C_ELEG]    := cEleg == "Elegível"
	aLin[C_CHAVE]   := cChave
	aLin[C_DOCDIV]  := lDocInf .And. !lDocEq	// Chamado 001078
	aLin[C_EXATO]   := lExato
	// Ordem deterministica: grupo, emissao, vencimento, valor (diferencas) e chave
	aLin[C_ORDEM]   := Str(nGrupo, 1) + StrZero(Min(nDifEm, 99999), 5) + StrZero(Min(nDifVe, 99999), 5) + ;
		StrZero(Min(Int(nDifVl * 100), 999999999999), 12) + cChave

Return aLin

/*/{Protheus.doc} fPtsProx
Pontos por proximidade: maximo no exato, decrescendo ate zero no limite da
tolerancia (sem tolerancia: so o exato pontua).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nDif, Numeric, diferenca (dias ou %)
@param   nTol, Numeric, tolerancia
@param   nMax, Numeric, pontos maximos
@return  Numeric, pontos
/*/
Static Function fPtsProx(nDif, nTol, nMax)
	If nDif <= 0.0001
		Return nMax
	EndIf
	If nTol <= 0 .Or. nDif > nTol
		Return 0
	EndIf
Return Round(nMax * (1 - nDif / (nTol + 1)), 0)

/*/{Protheus.doc} fGrau
Grau indicativo (nao e probabilidade nem autorizacao): faixa pelo percentual
dos criterios disponiveis e a cobertura (criterios avaliados de 4).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nPts   , Numeric, pontos
@param   nMax   , Numeric, maximo dos criterios avaliados
@param   nQtdCri, Numeric, criterios avaliados
@return  Character, grau
/*/
Static Function fGrau(nPts, nMax, nQtdCri)
	Local nPerc := IIf(nMax > 0, Round(nPts * 100 / nMax, 0), 0)
	Local cFx   := ""

	Do Case
		Case nMax == 0
			cFx := "Sem critério"
		Case nPerc >= 90
			cFx := "Alta"
		Case nPerc >= 70
			cFx := "Boa"
		Case nPerc >= 50
			cFx := "Moderada"
		Otherwise
			cFx := "Baixa"
	EndCase

Return cFx + " " + cValToChar(nPerc) + "% (" + cValToChar(nQtdCri) + " de 4)"

/*/{Protheus.doc} fChvUso
Chaves de titulo ja vinculadas (B) ou baixadas (V) por outra ocorrencia.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, ocorrencia atual (excluida)
@return  Object, JsonObject chave -> RECNO da ZI1
/*/
Static Function fChvUso(nRecZI1)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local oUso      := JsonObject():New()

	cQuery := "SELECT ZI1_XAVCHV, R_E_C_N_O_ RECZI1 FROM " + RetSqlName("ZI1") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND ZI1_XAVCHV <> ' ' AND ZI1_XTRAT IN ('B', 'V') "
	cQuery += "   AND R_E_C_N_O_ <> " + cValToChar(nRecZI1) + " "
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		oUso[RTrim((cAliasQry)->ZI1_XAVCHV)] := Val(cValToChar((cAliasQry)->RECZI1))
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return oUso

/*/{Protheus.doc} fVincula
Vincula o titulo posicionado na grid a ocorrencia (B - pendente de baixa
avulsa), sob trava e revalidando ocorrencia e titulo. Exige a conferencia e,
com divergencia ou sem CPF/CNPJ, a justificativa.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet , Array    , dados do retorno
@param   aCand, Array    , candidatos
@param   oBrw , Object   , grid
@param   cJust, Character, justificativa
@param   lConf, Logical  , conferencia marcada
@return  Logical, .T. se vinculou
/*/
Static Function fVincula(aRet, aCand, oBrw, cJust, lConf)
	Local nAt     := oBrw:nAt
	Local aLin    := {}
	Local cMsg    := ""
	Local cTit    := ""
	Local cStAnt  := ""
	Local aChk    := {}
	Local lOk     := .F.
	Local nRecZI1 := aRet[D_RECZI1]

	If nAt < 1 .Or. nAt > Len(aCand)
		FWAlertWarning("Posicione o título candidato na grid.", "FEBA - Vincular título")
		Return .F.
	EndIf
	aLin := aCand[nAt]
	cTit := fTitLin(aLin)

	Do Case
		Case aRet[D_TRAT] == "B"
			cMsg := "A ocorrência já está vinculada a um título. Desvincule antes de vincular outro."
		Case !lConf
			cMsg := "Marque 'Conferi a identificação e o boleto original'."
		Case !aLin[C_ELEG]
			cMsg := cTit + ": " + aLin[C_ELEGTX] + "."
		Case (!aLin[C_EXATO] .Or. aLin[C_NGRUPO] == 3) .And. Len(cJust) < 10
			cMsg := "Há divergência ou falta o CPF/CNPJ do pagador: informe a justificativa / evidência (mínimo 10 caracteres)."
	EndCase
	If !Empty(cMsg)
		FWAlertWarning(cMsg, "FEBA - Vincular título")
		Return .F.
	EndIf

	If !MsgYesNo("Vincular o título " + cTit + " (" + aLin[C_CLILOJ] + " - " + aLin[C_NOME] + ", R$ " + ;
		AllTrim(Transform(aLin[C_VALOR], "@E 999,999,999.99")) + ") a esta ocorrência? Nenhuma baixa é feita agora.", "FEBA - Vincular título")
		Return .F.
	EndIf

	If !LockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)
		FWAlertWarning("Outra operação em andamento para esta ocorrência.", "FEBA - Vincular título")
		Return .F.
	EndIf

	// Revalida a ocorrencia (somente pendente de conciliacao) e o titulo
	cMsg := fValOco(nRecZI1, @aChk, .F.)
	If Empty(cMsg)
		cMsg := fValTit(aLin[C_RECSE1], aLin[C_CHAVE], nRecZI1)
	EndIf
	If Empty(cMsg)
		ZI1->(DbGoTo(nRecZI1))
		cStAnt := AllTrim(ZI1->ZI1_STATUS)
		SE1->(DbGoTo(aLin[C_RECSE1]))
		RecLock("ZI1", .F.)
			ZI1->ZI1_XTRAT  := "B"
			ZI1->ZI1_XAVCHV := aLin[C_CHAVE]
			ZI1->ZI1_PREFIX := SE1->E1_PREFIXO
			ZI1->ZI1_NUM    := SE1->E1_NUM
			ZI1->ZI1_PARCEL := SE1->E1_PARCELA
			ZI1->ZI1_TPTIT  := SE1->E1_TIPO
			ZI1->ZI1_STATUS := Left("Boleto avulso vinculado a " + cTit + " em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
				AllTrim(cUserName) + " | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
		ZI1->(MsUnlock())
		lOk := .T.
		// Atualiza os dados da janela no proprio array (os blocos da tela usam o mesmo objeto)
		ACopy(fDadRet(nRecZI1), aRet)
	EndIf
	UnLockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)

	fLogZI1(nRecZI1, "VINC AV", IIf(lOk, "Conciliação bancária: boleto avulso vinculado a " + cTit + " (" + aLin[C_GRUPO] + ", grau " + aLin[C_GRAU] + ;
		"; divergências: " + aLin[C_DIVERG] + ")" + IIf(Empty(cJust), "", "; justificativa: " + cJust) + "; tratativa P -> B", ;
		"Falha ao vincular " + cTit + ": " + cMsg), aRet[D_VALREC])

	If lOk
		FWAlertSuccess("Título " + cTit + " vinculado. Confira a composição e use Confirmar baixa.", "FEBA - Vincular título")
	Else
		FWAlertWarning("Vínculo não realizado: " + cMsg, "FEBA - Vincular título")
	EndIf

Return lOk

/*/{Protheus.doc} fValTit
Titulo apto ao vinculo / baixa avulsa: existe, mesma chave, saldo integral,
sem ID CNAB, sem bordero e sem outro vinculo de boleto avulso.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecSE1, Numeric  , RECNO da SE1
@param   cChave , Character, chave esperada (filial + prefixo + numero + parcela + tipo)
@param   nRecZI1, Numeric  , ocorrencia atual
@return  Character, motivo do impedimento (vazio = ok)
@history 22/12/2026; Wanderley M Silva; Chamado 001078 - Confirmar baixa recusava todo titulo vinculado como nao encontrado: a chave da ocorrencia vem com brancos no fim.
/*/
Static Function fValTit(nRecSE1, cChave, nRecZI1)
	Local oUso    := Nil
	Local lUso    := .F.
	Local cChvTit := ""

	SE1->(DbGoTo(nRecSE1))
	// Chamado 001078 - a chave lida do ZI1_XAVCHV tem brancos no fim (campo maior que a chave da SE1)
	cChvTit := Left(cChave, Len(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)))
	If SE1->(Eof()) .Or. SE1->(Deleted()) .Or. !(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO) == cChvTit)
		Return "título não encontrado (excluído ou alterado)."
	EndIf
	If SE1->E1_SALDO <= 0 .Or. Abs(SE1->E1_SALDO - SE1->E1_VALOR) > 0.009 .Or. !Empty(SE1->E1_BAIXA)
		Return "título sem saldo integral em aberto (saldo R$ " + AllTrim(Transform(SE1->E1_SALDO, "@E 999,999,999.99")) + ")."
	EndIf
	If !Empty(SE1->E1_IDCNAB)
		Return "título com ID CNAB: segue o fluxo normal de remessa."
	EndIf
	If !Empty(SE1->E1_NUMBOR)
		Return "título em borderô " + AllTrim(SE1->E1_NUMBOR) + " (remessa ativa)."
	EndIf
	oUso := fChvUso(nRecZI1)
	lUso := oUso:HasProperty(RTrim(cChave))
	FreeObj(oUso)
	If lUso
		Return "título já vinculado a outra ocorrência."
	EndIf

Return ""

/*/{Protheus.doc} fDesvinc
Desfaz o vinculo ainda sem baixa (B -> P), com autorizacao e justificativa.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet , Array    , dados do retorno
@param   cJust, Character, justificativa
@return  Logical, .T. se desvinculou
/*/
Static Function fDesvinc(aRet, cJust)
	Local nRecZI1 := aRet[D_RECZI1]
	Local cTit    := ""
	Local cStAnt  := ""
	Local lOk     := .F.

	If !(aRet[D_TRAT] == "B")
		FWAlertWarning("A ocorrência não está vinculada (pendente de baixa avulsa).", "FEBA - Desvincular")
		Return .F.
	EndIf
	If !U_C68AUTOR("FS_FEBAAV", .F.)
		FWAlertWarning("Usuário sem autorização para alterar o vínculo (parâmetro FS_FEBAAV).", "FEBA - Desvincular")
		Return .F.
	EndIf
	If Len(cJust) < 10
		FWAlertWarning("Informe a justificativa (mínimo 10 caracteres).", "FEBA - Desvincular")
		Return .F.
	EndIf
	If !MsgYesNo("Desfazer o vínculo da ocorrência com o título " + fDescChv(aRet[D_CHV]) + "? A ocorrência volta a ficar pendente de conciliação.", "FEBA - Desvincular")
		Return .F.
	EndIf
	If !LockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)
		FWAlertWarning("Outra operação em andamento para esta ocorrência.", "FEBA - Desvincular")
		Return .F.
	EndIf

	ZI1->(DbGoTo(nRecZI1))
	If AllTrim(ZI1->ZI1_XTRAT) == "B"
		cTit   := fDescChv(ZI1->ZI1_XAVCHV)
		cStAnt := AllTrim(ZI1->ZI1_STATUS)
		RecLock("ZI1", .F.)
			ZI1->ZI1_XTRAT  := "P"
			ZI1->ZI1_XAVCHV := Space(Len(ZI1->ZI1_XAVCHV))
			ZI1->ZI1_PREFIX := Space(Len(ZI1->ZI1_PREFIX))
			ZI1->ZI1_NUM    := Space(Len(ZI1->ZI1_NUM))
			ZI1->ZI1_PARCEL := Space(Len(ZI1->ZI1_PARCEL))
			ZI1->ZI1_TPTIT  := Space(Len(ZI1->ZI1_TPTIT))
			ZI1->ZI1_STATUS := Left("Vínculo de boleto avulso com " + cTit + " desfeito em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
				AllTrim(cUserName) + " | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
		ZI1->(MsUnlock())
		lOk := .T.
		ACopy(fDadRet(nRecZI1), aRet)
	EndIf
	UnLockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)

	If lOk
		fLogZI1(nRecZI1, "DESV AV", "Conciliação bancária: vínculo com " + cTit + " desfeito; justificativa: " + cJust + "; tratativa B -> P", aRet[D_VALREC])
		FWAlertSuccess("Vínculo desfeito. A ocorrência está pendente de conciliação.", "FEBA - Desvincular")
	Else
		FWAlertWarning("A ocorrência mudou desde a abertura da janela: nada foi alterado.", "FEBA - Desvincular")
	EndIf

Return lOk

/*/{Protheus.doc} fConfBx
Confirmar baixa: valida (fValBx), mostra a previa com a composicao e, com a
declaracao, baixa pela FINA070 sob trava, revalidando.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet , Array  , dados do retorno
@param   lConf, Logical, conferencia marcada
@return  Logical, .T. se baixou (ou recuperou a situacao de baixa ja feita)
/*/
Static Function fConfBx(aRet, lConf)
	Local aDad    := {}
	Local cMsg    := ""
	Local cErro   := ""
	Local cTxt    := ""
	Local cLockT  := ""
	Local lOk     := .F.
	Local nRecZI1 := aRet[D_RECZI1]

	If !U_C68AUTOR("FS_FEBAAV", .F.)
		FWAlertWarning("Usuário sem autorização para baixar boleto avulso (parâmetro FS_FEBAAV).", "FEBA - Confirmar baixa")
		Return .F.
	EndIf
	If !lConf
		FWAlertWarning("Marque 'Conferi a identificação e o boleto original'.", "FEBA - Confirmar baixa")
		Return .F.
	EndIf

	cMsg := fValBx(nRecZI1, @aDad)
	If cMsg == "RECUPERA"
		// Baixa da FEBA ja efetivada e a ocorrencia nao atualizada (falha depois do commit): so atualiza
		lOk := fRecupera(nRecZI1, aDad)
		Return lOk
	EndIf
	If !Empty(cMsg)
		FWAlertWarning(cMsg, "FEBA - Confirmar baixa")
		Return .F.
	EndIf

	cTxt := "Título:            " + aDad[2] + CRLF + ;
		"Cliente:           " + aDad[3] + CRLF + ;
		"Valor / saldo:     R$ " + AllTrim(Transform(aDad[4], "@E 999,999,999.99")) + CRLF + CRLF + ;
		"Banco/agência/conta do retorno: " + AllTrim(aDad[5][1]) + " / " + AllTrim(aDad[5][2]) + " / " + AllTrim(aDad[5][3]) + CRLF + ;
		"Data da baixa (pagamento): " + DtoC(aDad[6]) + "   Data do crédito: " + DtoC(aDad[7]) + CRLF + ;
		"Motivo de baixa: " + aDad[8] + CRLF + CRLF + ;
		"Composição: principal R$ " + AllTrim(Transform(aDad[4], "@E 999,999,999.99")) + ;
		" + juros " + AllTrim(Transform(aRet[D_JUROS], "@E 999,999,999.99")) + ;
		" + multa " + AllTrim(Transform(aRet[D_MULTA], "@E 999,999,999.99")) + ;
		" - desconto " + AllTrim(Transform(aRet[D_DESCON], "@E 999,999,999.99")) + ;
		" = recebido R$ " + AllTrim(Transform(aRet[D_VALREC], "@E 999,999,999.99")) + " (conciliado)" + CRLF + CRLF + ;
		"Histórico: " + FEBA_HIST_AV + CRLF + ;
		"A baixa é feita pela rotina padrão (FINA070), com a contabilização do lançamento padrão."

	If !fConfirma("FEBA - Confirmar baixa avulsa", cTxt, "Conferi a identificação, o boleto original e a composição; confirmo a baixa deste título.", .T.)
		Return .F.
	EndIf

	If !LockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)
		FWAlertWarning("Outra operação em andamento para esta ocorrência.", "FEBA - Confirmar baixa")
		Return .F.
	EndIf
	cLockT := "FEBAAVT" + AllTrim(aDad[9])
	If !LockByName(cLockT, .T., .F.)
		UnLockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)
		FWAlertWarning("Outra operação em andamento para o título.", "FEBA - Confirmar baixa")
		Return .F.
	EndIf
	// Revalida sob a trava, imediatamente antes do efeito financeiro
	cMsg := fValBx(nRecZI1, @aDad)
	If Empty(cMsg)
		lOk := fBaixa(nRecZI1, aRet, aDad, @cErro)
	Else
		cErro := IIf(cMsg == "RECUPERA", "baixa já efetivada; abra de novo para atualizar a situação.", cMsg)
	EndIf
	UnLockByName(cLockT, .T., .F.)
	UnLockByName("FEBAAV" + cValToChar(nRecZI1), .T., .F.)

	If lOk
		FWAlertSuccess("Baixa avulsa efetivada: título " + aDad[2] + ". A ocorrência está regularizada por baixa avulsa.", "FEBA - Confirmar baixa")
	Else
		FWAlertError("Baixa não efetivada: " + cErro, "FEBA - Confirmar baixa")
	EndIf

Return lOk

/*/{Protheus.doc} fValBx
Condicoes da baixa avulsa (V01 secao 8): ocorrencia B, liquidacao valida,
titulo vinculado apto (saldo integral, sem ID CNAB, sem bordero, sem baixa na
SE5), sem abatimento no retorno, composicao conciliada (recebido = saldo +
juros + multa - desconto) e banco do retorno no SA6. Com o titulo ja baixado
pela FEBA (baixa com o historico da FEBA na SE5), devolve "RECUPERA".
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@param   aDad   , Array  , {RECSE1, titulo, cliente, valor, banco, dt baixa, dt credito, motivo, chave} (referencia)
@return  Character, motivo do impedimento (vazio = ok; "RECUPERA" = baixa da FEBA ja feita)
/*/
Static Function fValBx(nRecZI1, aDad)
	Local aRet    := {}
	Local aBco    := {}
	Local cMsg    := ""
	Local cChave  := ""
	Local cTit    := ""
	Local nComp   := 0

	cMsg := fValOco(nRecZI1, @aRet, .T.)
	If !Empty(cMsg)
		Return cMsg
	EndIf
	If !(aRet[D_TRAT] == "B") .Or. Empty(aRet[D_CHV])
		Return "Vincule o título antes de confirmar a baixa."
	EndIf

	cChave := aRet[D_CHV]
	SE1->(DbSetOrder(1))
	If !SE1->(MsSeek(Left(cChave, Len(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)))))
		Return "Título vinculado " + fDescChv(cChave) + " não encontrado: desvincule e pesquise de novo."
	EndIf
	cTit := fDescChv(cChave)

	// Recuperacao (BA22): titulo ja baixado pela FEBA e ocorrencia ainda em B
	If SE1->E1_SALDO <= 0 .And. fMovFeba(SE1->(Recno()), .T.) > 0
		aDad := {SE1->(Recno()), cTit}
		Return "RECUPERA"
	EndIf

	cMsg := fValTit(SE1->(Recno()), cChave, nRecZI1)
	If !Empty(cMsg)
		Return cTit + ": " + cMsg
	EndIf
	If fMovFeba(SE1->(Recno()), .F.) > 0
		Return cTit + ": há baixa ou movimento de recebimento ativo na SE5: investigar antes de nova baixa."
	EndIf
	If aRet[D_ABATIM] > 0
		Return "O retorno tem abatimento (R$ " + AllTrim(Transform(aRet[D_ABATIM], "@E 999,999,999.99")) + "): análise manual nesta versão."
	EndIf
	nComp := SE1->E1_SALDO + aRet[D_JUROS] + aRet[D_MULTA] - aRet[D_DESCON]
	If Abs(aRet[D_VALREC] - nComp) > 0.01
		Return "Composição não conciliada: recebido R$ " + AllTrim(Transform(aRet[D_VALREC], "@E 999,999,999.99")) + ;
			" e saldo + juros + multa - desconto = R$ " + AllTrim(Transform(nComp, "@E 999,999,999.99")) + ;
			" (pagamento parcial, a maior ou encargos divergentes): análise manual."
	EndIf
	aBco := fBcoSA6(aRet)
	If Empty(aBco)
		Return "Banco " + aRet[D_BCO] + " agência " + aRet[D_AGE] + " conta " + aRet[D_CTA] + " do retorno não encontrado no cadastro de bancos (SA6)."
	EndIf

	aDad := {SE1->(Recno()), cTit, AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA), SE1->E1_SALDO, aBco, ;
		aRet[D_DTBX], IIf(Empty(aRet[D_DTCRED]), aRet[D_DTBX], aRet[D_DTCRED]), ;
		PadR(AllTrim(SuperGetMV("FS_FEBAMB", .F., "NOR")), 3), cChave}

Return ""

/*/{Protheus.doc} fMovFeba
Movimentos de recebimento ativos do titulo na SE5 (baixa, compensacao etc.,
sem os cancelados e os estornos): com lFeba, somente os da baixa avulsa da
FEBA (historico FEBA_HIST_AV).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecSE1, Numeric, RECNO da SE1
@param   lFeba  , Logical, .T. so o movimento da FEBA
@return  Numeric, RECNO do ultimo movimento (0 = nenhum)
/*/
Static Function fMovFeba(nRecSE1, lFeba)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local nRec      := 0

	SE1->(DbGoTo(nRecSE1))
	cQuery := "SELECT MAX(SE5.R_E_C_N_O_) RECSE5 FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += " WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = '" + SE1->E1_FILIAL + "' "
	cQuery += "   AND SE5.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' AND SE5.E5_NUMERO = '" + SE1->E1_NUM + "' "
	cQuery += "   AND SE5.E5_PARCELA = '" + SE1->E1_PARCELA + "' AND SE5.E5_TIPO = '" + SE1->E1_TIPO + "' "
	cQuery += "   AND SE5.E5_CLIFOR = '" + SE1->E1_CLIENTE + "' AND SE5.E5_LOJA = '" + SE1->E1_LOJA + "' "
	cQuery += "   AND SE5.E5_RECPAG = 'R' AND SE5.E5_SITUACA <> 'C' AND SE5.E5_TIPODOC <> 'ES' "
	If lFeba
		cQuery += "   AND SE5.E5_TIPODOC IN ('VL', 'BA') AND SE5.E5_HISTOR LIKE '" + FEBA_HIST_AV + "%' "
	EndIf
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		nRec := Val(cValToChar((cAliasQry)->RECSE5))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fBaixa
Baixa pela FINA070 (ExecAuto, opcao 3) na filial de origem do titulo, com o
banco, as datas e a composicao do retorno; com sucesso comprovado (saldo
zerado na SE1 e movimento da FEBA na SE5) grava V na ocorrencia, na mesma
transacao. Log duravel depois da transacao.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   aRet   , Array    , dados do retorno
@param   aDad   , Array    , dados da fValBx
@param   cErro  , Character, erro (referencia)
@return  Logical, .T. se baixou
/*/
Static Function fBaixa(nRecZI1, aRet, aDad, cErro)
	Local aBaixa  := {}
	Local cFilBak := cFilAnt
	Local cStAnt  := ""
	Local lOk     := .F.
	Local nRecSE5 := 0

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	SE1->(DbGoTo(aDad[1]))
	// Baixa na filial de origem do titulo (E1_FILORIG - filial completa), como o Gerar RA
	If !Empty(SE1->E1_FILORIG)
		cFilAnt := SE1->E1_FILORIG
	EndIf

	// Mesmos campos da baixa com banco do F0121911.prw:1383-1388
	AAdd(aBaixa, {"E1_PREFIXO"  , SE1->E1_PREFIXO                                       , Nil})
	AAdd(aBaixa, {"E1_NUM"      , SE1->E1_NUM                                           , Nil})
	AAdd(aBaixa, {"E1_PARCELA"  , SE1->E1_PARCELA                                       , Nil})
	AAdd(aBaixa, {"E1_TIPO"     , SE1->E1_TIPO                                          , Nil})
	AAdd(aBaixa, {"AUTMOTBX"    , aDad[8]                                               , Nil})
	AAdd(aBaixa, {"AUTBANCO"    , aDad[5][1]                                            , Nil})
	AAdd(aBaixa, {"AUTAGENCIA"  , aDad[5][2]                                            , Nil})
	AAdd(aBaixa, {"AUTCONTA"    , aDad[5][3]                                            , Nil})
	AAdd(aBaixa, {"AUTDTBAIXA"  , aDad[6]                                               , Nil})
	AAdd(aBaixa, {"AUTDTCREDITO", aDad[7]                                               , Nil})
	AAdd(aBaixa, {"AUTHIST"     , Left(FEBA_HIST_AV, GetSX3Cache("E5_HISTOR", "X3_TAMANHO")), Nil})
	AAdd(aBaixa, {"AUTJUROS"    , aRet[D_JUROS]                                         , Nil, .T.})
	AAdd(aBaixa, {"AUTMULTA"    , aRet[D_MULTA]                                         , Nil, .T.})
	AAdd(aBaixa, {"AUTDESCONT"  , aRet[D_DESCON]                                        , Nil, .T.})
	AAdd(aBaixa, {"AUTVALREC"   , aRet[D_VALREC]                                        , Nil})

	Begin Transaction
		MSExecAuto({|x, y| FINA070(x, y)}, aBaixa, 3)
		If lMsErroAuto
			cErro := fErroAuto()
			DisarmTransaction()
		Else
			// Efeito comprovado: saldo zerado e movimento da FEBA na SE5
			SE1->(DbGoTo(aDad[1]))
			nRecSE5 := fMovFeba(aDad[1], .T.)
			If SE1->E1_SALDO > 0.009 .Or. nRecSE5 == 0
				cErro := "a rotina padrão não retornou erro, mas a baixa não foi comprovada (saldo R$ " + ;
					AllTrim(Transform(SE1->E1_SALDO, "@E 999,999,999.99")) + IIf(nRecSE5 == 0, ", sem movimento na SE5", "") + ")."
				DisarmTransaction()
			Else
				ZI1->(DbGoTo(nRecZI1))
				cStAnt := AllTrim(ZI1->ZI1_STATUS)
				RecLock("ZI1", .F.)
					ZI1->ZI1_XTRAT  := "V"
					ZI1->ZI1_STATUS := Left("Baixa avulsa de " + aDad[2] + " em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
						AllTrim(cUserName) + " (mov. " + cValToChar(nRecSE5) + ") | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
				ZI1->(MsUnlock())
				lOk := .T.
			EndIf
		EndIf
	End Transaction

	cFilAnt := cFilBak

	fLogZI1(nRecZI1, "BAIXA AV", IIf(lOk, "Baixa de boleto avulso: " + aDad[2] + " baixado pela FINA070 (motivo " + AllTrim(aDad[8]) + ;
		", banco " + AllTrim(aDad[5][1]) + "/" + AllTrim(aDad[5][2]) + "/" + AllTrim(aDad[5][3]) + ", pagamento " + DtoC(aDad[6]) + ;
		", crédito " + DtoC(aDad[7]) + ", movimento SE5 " + cValToChar(nRecSE5) + "); tratativa B -> V", ;
		"Falha na baixa de boleto avulso de " + aDad[2] + ": " + cErro), aRet[D_VALREC])

Return lOk

/*/{Protheus.doc} fRecupera
Recuperacao (V01 BA22): a baixa da FEBA foi efetivada, mas a ocorrencia
ficou em B. Grava V sem nova baixa.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@param   aDad   , Array  , {RECSE1, titulo}
@return  Logical, .T. se atualizou
/*/
Static Function fRecupera(nRecZI1, aDad)
	Local cStAnt  := ""
	Local nRecSE5 := fMovFeba(aDad[1], .T.)

	If !MsgYesNo("O título " + aDad[2] + " já está baixado pela FEBA (movimento " + cValToChar(nRecSE5) + "), mas a ocorrência não foi atualizada. Atualizar a ocorrência para 'Regularizado por baixa avulsa', sem nova baixa?", "FEBA - Confirmar baixa")
		Return .F.
	EndIf

	ZI1->(DbGoTo(nRecZI1))
	cStAnt := AllTrim(ZI1->ZI1_STATUS)
	RecLock("ZI1", .F.)
		ZI1->ZI1_XTRAT  := "V"
		ZI1->ZI1_STATUS := Left("Baixa avulsa de " + aDad[2] + " recuperada em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
			AllTrim(cUserName) + " (mov. " + cValToChar(nRecSE5) + ") | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
	ZI1->(MsUnlock())

	fLogZI1(nRecZI1, "BAIXA AV", "Baixa de boleto avulso de " + aDad[2] + " já efetivada (movimento SE5 " + cValToChar(nRecSE5) + "): ocorrência atualizada sem nova baixa; tratativa B -> V", ZI1->ZI1_VALREC)

Return .T.

/*/{Protheus.doc} fValEst
Condicoes do estorno: ocorrencia V, titulo vinculado, exatamente o movimento
da baixa avulsa da FEBA ativo, sem outro movimento de recebimento e sem
conciliacao bancaria do movimento.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@param   aDad   , Array  , {RECSE1, titulo, valor, RECSE5, chave} (referencia)
@return  Character, motivo do impedimento (vazio = ok)
/*/
Static Function fValEst(nRecZI1, aDad)
	Local cChave  := ""
	Local cTit    := ""
	Local nRecSE5 := 0

	If Select("SE5") == 0
		ChkFile("SE5")
	EndIf
	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		Return "Ocorrência não encontrada."
	EndIf
	If !(AllTrim(ZI1->ZI1_XTRAT) == "V") .Or. Empty(ZI1->ZI1_XAVCHV)
		Return "A ocorrência não está regularizada por baixa avulsa."
	EndIf
	cChave := ZI1->ZI1_XAVCHV
	cTit   := fDescChv(cChave)

	SE1->(DbSetOrder(1))
	If !SE1->(MsSeek(Left(cChave, Len(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM + E1_PARCELA + E1_TIPO)))))
		Return "Título " + cTit + " não encontrado."
	EndIf
	nRecSE5 := fMovFeba(SE1->(Recno()), .T.)
	If nRecSE5 == 0
		Return cTit + ": movimento da baixa avulsa da FEBA não encontrado (ativo) na SE5."
	EndIf
	// Somente o movimento da FEBA: outro recebimento ativo impede (nao estorna movimento alheio)
	If fQtdOutr(SE1->(Recno())) > 0
		Return cTit + ": há outro movimento de recebimento ativo além da baixa avulsa: estorno pela rotina padrão, com análise."
	EndIf
	SE5->(DbGoTo(nRecSE5))
	If SE5->(FieldPos("E5_RECONC")) > 0 .And. !Empty(SE5->E5_RECONC)
		Return cTit + ": o movimento da baixa já foi conciliado no banco: desfaça a conciliação antes do estorno."
	EndIf

	aDad := {SE1->(Recno()), cTit, SE5->E5_VALOR, nRecSE5, cChave}

Return ""

/*/{Protheus.doc} fQtdOutr
Movimentos ativos de baixa ou compensacao do titulo (principal VL/BA ou CP)
que nao sao da baixa avulsa da FEBA.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecSE1, Numeric, RECNO da SE1
@return  Numeric, quantidade
/*/
Static Function fQtdOutr(nRecSE1)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local nQtd      := 0

	SE1->(DbGoTo(nRecSE1))
	cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += " WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = '" + SE1->E1_FILIAL + "' "
	cQuery += "   AND SE5.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' AND SE5.E5_NUMERO = '" + SE1->E1_NUM + "' "
	cQuery += "   AND SE5.E5_PARCELA = '" + SE1->E1_PARCELA + "' AND SE5.E5_TIPO = '" + SE1->E1_TIPO + "' "
	cQuery += "   AND SE5.E5_CLIFOR = '" + SE1->E1_CLIENTE + "' AND SE5.E5_LOJA = '" + SE1->E1_LOJA + "' "
	cQuery += "   AND SE5.E5_RECPAG = 'R' AND SE5.E5_SITUACA <> 'C' AND SE5.E5_TIPODOC IN ('VL', 'BA', 'CP') "
	cQuery += "   AND SE5.E5_HISTOR NOT LIKE '" + FEBA_HIST_AV + "%' "
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		nQtd := Val(cValToChar((cAliasQry)->QTD))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nQtd

/*/{Protheus.doc} fEstBx
Estorno pela FINA070 (ExecAuto, opcao 5, como o F0229901.prw:766) na filial
de origem; com a reversao comprovada (saldo de volta e movimento da FEBA nao
mais ativo) a ocorrencia volta para B (vinculo mantido), na mesma transacao.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   aDad   , Array    , dados da fValEst
@param   cJust  , Character, justificativa
@param   cErro  , Character, erro (referencia)
@return  Logical, .T. se estornou
/*/
Static Function fEstBx(nRecZI1, aDad, cJust, cErro)
	Local aBaixa  := {}
	Local cFilBak := cFilAnt
	Local cStAnt  := ""
	Local lOk     := .F.

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	If Select("SE5") == 0
		ChkFile("SE5")
	EndIf
	SE1->(DbGoTo(aDad[1]))
	If !Empty(SE1->E1_FILORIG)
		cFilAnt := SE1->E1_FILORIG
	EndIf
	SE5->(DbGoTo(aDad[4]))

	AAdd(aBaixa, {"E1_PREFIXO" , SE1->E1_PREFIXO, Nil})
	AAdd(aBaixa, {"E1_NUM"     , SE1->E1_NUM    , Nil})
	AAdd(aBaixa, {"E1_PARCELA" , SE1->E1_PARCELA, Nil})
	AAdd(aBaixa, {"E1_TIPO"    , SE1->E1_TIPO   , Nil})
	AAdd(aBaixa, {"AUTMOTBX"   , SE5->E5_MOTBX  , Nil})
	AAdd(aBaixa, {"AUTDTBAIXA" , SE5->E5_DATA   , Nil})
	AAdd(aBaixa, {"AUTHIST"    , Left("Estorno da baixa avulsa via FEBA", GetSX3Cache("E5_HISTOR", "X3_TAMANHO")), Nil})
	AAdd(aBaixa, {"AUTVALREC"  , SE5->E5_VALOR  , Nil})

	Begin Transaction
		MSExecAuto({|x, y| FINA070(x, y)}, aBaixa, 5)
		If lMsErroAuto
			cErro := fErroAuto()
			DisarmTransaction()
		Else
			SE1->(DbGoTo(aDad[1]))
			If Abs(SE1->E1_SALDO - SE1->E1_VALOR) > 0.009 .Or. fMovFeba(aDad[1], .T.) > 0
				cErro := "a rotina padrão não retornou erro, mas o estorno não foi comprovado (saldo R$ " + ;
					AllTrim(Transform(SE1->E1_SALDO, "@E 999,999,999.99")) + ")."
				DisarmTransaction()
			Else
				ZI1->(DbGoTo(nRecZI1))
				cStAnt := AllTrim(ZI1->ZI1_STATUS)
				RecLock("ZI1", .F.)
					ZI1->ZI1_XTRAT  := "B"
					ZI1->ZI1_STATUS := Left("Baixa avulsa de " + aDad[2] + " estornada em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
						AllTrim(cUserName) + " | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
				ZI1->(MsUnlock())
				lOk := .T.
			EndIf
		EndIf
	End Transaction

	cFilAnt := cFilBak

	fLogZI1(nRecZI1, "ESTOR AV", IIf(lOk, "Estorno de baixa avulsa de " + aDad[2] + " (movimento SE5 " + cValToChar(aDad[4]) + "); justificativa: " + ;
		cJust + "; tratativa V -> B", "Falha no estorno da baixa avulsa de " + aDad[2] + ": " + cErro), aDad[3])

Return lOk

/*/{Protheus.doc} C68BAVRL
Consulta "Baixas Avulsas Realizadas" (menu Gestao de Creditos da FEBA): um
registro por baixa da FEBA (movimento principal da SE5 com o historico da
baixa avulsa), inclusive canceladas/excluidas, com a ocorrencia vinculada.
Periodo pela data da baixa. Somente leitura, exportacao .xlsx.
@type    User Function
@author  Wanderley M Silva
@since   10/12/2026
@return  Nil
/*/
User Function C68BAVRL()
	Local aPergBox := {}
	Local aRetBox  := {}
	Local aLin     := {}
	Local dDe      := CtoD("")
	Local dAte     := CtoD("")
	Local nSit     := 1

	AAdd(aPergBox, {1, "Baixa de" , Date() - 30, "", "", "", ".T.", 50, .T.})
	AAdd(aPergBox, {1, "Baixa até", Date()     , "", "", "", ".T.", 50, .T.})
	AAdd(aPergBox, {2, "Situação" , 1, {"1=Todas", "2=Ativa", "3=Estornada"}, 60, "", .F.})

	If !ParamBox(aPergBox, "Baixas Avulsas Realizadas", @aRetBox)
		Return Nil
	EndIf
	dDe  := aRetBox[1]
	dAte := aRetBox[2]
	nSit := IIf(ValType(aRetBox[3]) == "N", aRetBox[3], Val(Left(AllTrim(cValToChar(aRetBox[3])), 1)))
	If dDe > dAte
		FWAlertWarning("A data inicial deve ser menor ou igual à final.", "FEBA")
		Return Nil
	EndIf

	MsAguarde({|| aLin := fRelLin(dDe, dAte, nSit)}, "Baixas Avulsas Realizadas", "Aguarde...")
	If Empty(aLin)
		FWAlertInfo("Nenhuma baixa avulsa no período e situação informados.", "FEBA")
		Return Nil
	EndIf

	fRelTela(aLin, dDe, dAte)

Return Nil

/*/{Protheus.doc} fRelHead
Colunas da consulta Baixas Avulsas Realizadas.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@return  Array, {titulo, tipo, tamanho, decimais, mascara}
/*/
Static Function fRelHead()
	Local aHead := {}

	AAdd(aHead, {"Situação"        , "C", 10, 0, ""})
	AAdd(aHead, {"Filial Origem"   , "C", 10, 0, ""})
	AAdd(aHead, {"Título"          , "C", 25, 0, ""})
	AAdd(aHead, {"Cliente/Loja"    , "C", 15, 0, ""})
	AAdd(aHead, {"Nome Cliente"    , "C", 30, 0, ""})
	AAdd(aHead, {"Emissão"         , "D",  8, 0, ""})
	AAdd(aHead, {"Vencimento"      , "D",  8, 0, ""})
	AAdd(aHead, {"Valor nominal"   , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Saldo atual"     , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Banco"           , "C",  3, 0, ""})
	AAdd(aHead, {"Agência"         , "C",  6, 0, ""})
	AAdd(aHead, {"Conta"           , "C", 12, 0, ""})
	AAdd(aHead, {"Nosso Número"    , "C", 15, 0, ""})
	AAdd(aHead, {"Arquivo"         , "C", 25, 0, ""})
	AAdd(aHead, {"Ocorrência"      , "C", 15, 0, ""})
	AAdd(aHead, {"Data pagamento"  , "D",  8, 0, ""})
	AAdd(aHead, {"Data crédito"    , "D",  8, 0, ""})
	AAdd(aHead, {"Valor recebido"  , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Valor baixado"   , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Juros"           , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Multa"           , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Desconto"        , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Motivo baixa"    , "C",  3, 0, ""})
	AAdd(aHead, {"Movimento SE5"   , "N", 10, 0, "@E 9999999999"})
	AAdd(aHead, {"Histórico da ocorrência", "C", 80, 0, ""})

Return aHead

/*/{Protheus.doc} fRelLin
Linhas da consulta: movimento principal (VL/BA) da baixa avulsa da FEBA na
SE5 no periodo, com o titulo (SE1, inclusive excluido), o cliente (SA1) e a
ocorrencia vinculada (ZI1_XAVCHV) - uma linha por movimento, sem JOIN
multiplicador (subconsultas com MAX).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   dDe , Date   , data da baixa inicial
@param   dAte, Date   , data da baixa final
@param   nSit, Numeric, 1 todas; 2 ativa; 3 estornada
@return  Array, linhas
/*/
Static Function fRelLin(dDe, dAte, nSit)
	Local aRet      := {}
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cSit      := ""
	Local cChvSE5   := "SE5.E5_FILIAL || SE5.E5_PREFIXO || SE5.E5_NUMERO || SE5.E5_PARCELA || SE5.E5_TIPO"

	cQuery := "SELECT SE5.R_E_C_N_O_ RECSE5, SE5.D_E_L_E_T_ DELSE5, SE5.E5_SITUACA, SE5.E5_DATA, SE5.E5_DTDISPO, SE5.E5_VALOR, "
	cQuery += "       SE5.E5_BANCO, SE5.E5_AGENCIA, SE5.E5_CONTA, SE5.E5_MOTBX, SE5.E5_VLJUROS, SE5.E5_VLMULTA, SE5.E5_VLDESCO, "
	cQuery += "       SE5.E5_PREFIXO, SE5.E5_NUMERO, SE5.E5_PARCELA, SE5.E5_TIPO, SE5.E5_CLIFOR, SE5.E5_LOJA, "
	cQuery += "       NVL((SELECT MAX(SE1.R_E_C_N_O_) FROM " + RetSqlName("SE1") + " SE1 WHERE SE1.E1_FILIAL = SE5.E5_FILIAL "
	cQuery += "             AND SE1.E1_PREFIXO = SE5.E5_PREFIXO AND SE1.E1_NUM = SE5.E5_NUMERO AND SE1.E1_PARCELA = SE5.E5_PARCELA "
	cQuery += "             AND SE1.E1_TIPO = SE5.E5_TIPO), 0) RECSE1, "
	cQuery += "       NVL((SELECT MAX(SA1.A1_NOME) FROM " + RetSqlName("SA1") + " SA1 "
	cQuery += "             WHERE SA1.A1_COD = SE5.E5_CLIFOR AND SA1.A1_LOJA = SE5.E5_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') NOMECLI, "
	cQuery += "       NVL((SELECT MAX(ZI1.R_E_C_N_O_) FROM " + RetSqlName("ZI1") + " ZI1 WHERE ZI1.D_E_L_E_T_ = ' ' "
	cQuery += "             AND RTRIM(ZI1.ZI1_XAVCHV) = RTRIM(" + cChvSE5 + ")), 0) RECZI1 "
	cQuery += "  FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += " WHERE SE5.E5_RECPAG = 'R' AND SE5.E5_TIPODOC IN ('VL', 'BA') "
	cQuery += "   AND SE5.E5_HISTOR LIKE '" + FEBA_HIST_AV + "%' "
	cQuery += "   AND SE5.E5_DATA BETWEEN '" + DtoS(dDe) + "' AND '" + DtoS(dAte) + "' "
	cQuery += " ORDER BY SE5.E5_DATA, SE5.R_E_C_N_O_ "
	MPSysOpenQuery(cQuery, cAliasQry)

	While (cAliasQry)->(!EoF())
		cSit := IIf((cAliasQry)->DELSE5 == "*" .Or. AllTrim((cAliasQry)->E5_SITUACA) == "C", "Estornada", "Ativa")
		If nSit == 1 .Or. (nSit == 2 .And. cSit == "Ativa") .Or. (nSit == 3 .And. cSit == "Estornada")
			AAdd(aRet, fRelUma(cAliasQry, cSit))
		EndIf
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fRelUma
Uma linha da consulta (posicoes na ordem da fRelHead).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cAliasQry, Character, consulta posicionada
@param   cSit     , Character, situacao
@return  Array, linha
/*/
Static Function fRelUma(cAliasQry, cSit)
	Local nRecSE1 := Val(cValToChar((cAliasQry)->RECSE1))
	Local nRecZI1 := Val(cValToChar((cAliasQry)->RECZI1))
	Local aLin    := {}
	Local dEmis   := CtoD("")
	Local dVenc   := CtoD("")
	Local nValor  := 0
	Local nSaldo  := 0
	Local cFilOri := ""
	Local cNN     := ""
	Local cArq    := ""
	Local cOcor   := ""
	Local nVlRec  := 0
	Local cHist   := ""
	Local aArq    := {}

	If nRecSE1 > 0
		SE1->(DbGoTo(nRecSE1))
		dEmis   := SE1->E1_EMISSAO
		dVenc   := SE1->E1_VENCREA
		nValor  := SE1->E1_VALOR
		nSaldo  := IIf(SE1->(Deleted()), 0, SE1->E1_SALDO)
		cFilOri := AllTrim(SE1->E1_FILORIG)
	EndIf
	If nRecZI1 > 0
		ZI1->(DbGoTo(nRecZI1))
		cNN    := AllTrim(ZI1->ZI1_NSNUM)
		cOcor  := AllTrim(ZI1->ZI1_OCORR) + IIf(Empty(ZI1->ZI1_MOTBX), "", " / " + AllTrim(ZI1->ZI1_MOTBX))
		nVlRec := ZI1->ZI1_VALREC
		cHist  := AllTrim(ZI1->ZI1_STATUS)
		aArq   := fBcoArq(ZI1->ZI1_ZI0ID, ZI1->ZI1_IDARQ)
		cArq   := IIf(Empty(aArq), "", aArq[4])
	EndIf

	aLin := {cSit, cFilOri, ;
		AllTrim((cAliasQry)->E5_PREFIXO) + "/" + AllTrim((cAliasQry)->E5_NUMERO) + "/" + AllTrim((cAliasQry)->E5_PARCELA) + "/" + AllTrim((cAliasQry)->E5_TIPO), ;
		AllTrim((cAliasQry)->E5_CLIFOR) + "/" + AllTrim((cAliasQry)->E5_LOJA), AllTrim((cAliasQry)->NOMECLI), ;
		dEmis, dVenc, nValor, nSaldo, ;
		AllTrim((cAliasQry)->E5_BANCO), AllTrim((cAliasQry)->E5_AGENCIA), AllTrim((cAliasQry)->E5_CONTA), ;
		cNN, AllTrim(cArq), cOcor, ;
		StoD((cAliasQry)->E5_DATA), StoD((cAliasQry)->E5_DTDISPO), nVlRec, Val(cValToChar((cAliasQry)->E5_VALOR)), ;
		Val(cValToChar((cAliasQry)->E5_VLJUROS)), Val(cValToChar((cAliasQry)->E5_VLMULTA)), Val(cValToChar((cAliasQry)->E5_VLDESCO)), ;
		AllTrim((cAliasQry)->E5_MOTBX), Val(cValToChar((cAliasQry)->RECSE5)), cHist}

Return aLin

/*/{Protheus.doc} fRelTela
Tela da consulta Baixas Avulsas Realizadas, com totais e exportacao.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aLin, Array, linhas
@param   dDe , Date , data inicial
@param   dAte, Date , data final
@return  Nil
/*/
Static Function fRelTela(aLin, dDe, dAte)
	Local aCoors  := FwGetDialogSize()
	Local aHead   := fRelHead()
	Local nAtv    := 0
	Local nEst    := 0
	Local nVal    := 0
	Local nX      := 0
	Local oDlg
	Local oPnlTop
	Local oPnlGrd
	Local oBrw
	Local oColumn

	For nX := 1 To Len(aLin)
		If aLin[nX][1] == "Ativa"
			nAtv++
			nVal += aLin[nX][19]
		Else
			nEst++
		EndIf
	Next nX

	oDlg := TDialog():New(aCoors[1], aCoors[2], aCoors[3] * 0.8, aCoors[4] * 0.9, "Baixas Avulsas Realizadas",,,,,,,,, .T.)
	oPnlTop := TPanel():New(0, 0, "", oDlg, , , , , , 0, 18, .F., .F.)
	oPnlTop:Align := CONTROL_ALIGN_TOP
	oPnlGrd := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
	oPnlGrd:Align := CONTROL_ALIGN_ALLCLIENT

	TSay():New(005, 004, {|| "Período " + DtoC(dDe) + " a " + DtoC(dAte) + "   |   Baixas: " + cValToChar(Len(aLin)) + ;
		"   Ativas: " + cValToChar(nAtv) + "   Estornadas: " + cValToChar(nEst) + ;
		"   Valor baixado (ativas): " + AllTrim(Transform(nVal, "@E 999,999,999.99"))}, oPnlTop,,,,,,.T.,,,420,08)
	TButton():New(003, 430, "Exportar Excel", oPnlTop, {|| fRelExp(aHead, aLin)}, 60, 11,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(003, 494, "Fechar"        , oPnlTop, {|| oDlg:End()}          , 40, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

	oBrw := FWBrowse():New(oPnlGrd)
	oBrw:DisableFilter()
	oBrw:DisableConfig()
	oBrw:DisableReport()
	oBrw:DisableSeek()
	oBrw:DisableSaveConfig()
	oBrw:SetDataArrayoBrowse()
	oBrw:SetArray(aLin)
	For nX := 1 To Len(aHead)
		oColumn := FWBrwColumn():New()
		oColumn:SetTitle(aHead[nX][1])
		oColumn:SetType(aHead[nX][2])
		oColumn:SetSize(aHead[nX][3])
		oColumn:SetDecimal(aHead[nX][4])
		oColumn:SetPicture(aHead[nX][5])
		oColumn:SetData(fBlkCand(oBrw, aLin, nX))
		oBrw:SetColumns({oColumn})
	Next nX
	oBrw:Activate()
	oDlg:Activate(,,,.T.)

Return Nil

/*/{Protheus.doc} fRelExp
Exporta a consulta para .xlsx (U_C68XLSX - F0121308, mesma rotina das demais
exportacoes da FEBA).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aHead, Array, colunas
@param   aLin , Array, linhas
@return  Nil
/*/
Static Function fRelExp(aHead, aLin)
	Local aCab := {}
	Local aTip := {}

	If !FindFunction("U_C68XLSX")
		FWAlertWarning("Rotina U_C68XLSX (fonte F0121308.prw) não compilada.", "FEBA")
		Return Nil
	EndIf
	AEval(aHead, {|x| AAdd(aCab, x[1]), AAdd(aTip, x[2])})
	U_C68XLSX("BaixasAvulsas", aCab, aTip, aLin)

Return Nil

/*/{Protheus.doc} fHeadCand
Colunas da grid de candidatos (V01 secao 7.2).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@return  Array, {titulo, tipo, tamanho, decimais, mascara, posicao}
@history 23/12/2026; Wanderley M Silva; Chamado 001078 - posicoes C_* na ordem das colunas: erro ao ordenar pelo titulo da coluna (FWBROWSE ORDERCOLUMN).
/*/
Static Function fHeadCand()
	Local aHead := {}

	AAdd(aHead, {"Grau"            , "C", 22, 0, ""                , C_GRAU})
	AAdd(aHead, {"Grupo"           , "C", 20, 0, ""                , C_GRUPO})
	AAdd(aHead, {"Elegibilidade"   , "C", 45, 0, ""                , C_ELEGTX})
	AAdd(aHead, {"Divergências"    , "C", 50, 0, ""                , C_DIVERG})
	AAdd(aHead, {"Filial Origem"   , "C", 10, 0, ""                , C_FILORI})
	AAdd(aHead, {"Prefixo"         , "C",  3, 0, ""                , C_PREF})
	AAdd(aHead, {"Número"          , "C",  9, 0, ""                , C_NUM})
	AAdd(aHead, {"Parcela"         , "C",  3, 0, ""                , C_PARC})
	AAdd(aHead, {"Tipo"            , "C",  3, 0, ""                , C_TIPO})
	AAdd(aHead, {"Cliente/Loja"    , "C", 15, 0, ""                , C_CLILOJ})
	AAdd(aHead, {"Nome"            , "C", 30, 0, ""                , C_NOME})
	AAdd(aHead, {"CPF/CNPJ"        , "C", 18, 0, ""                , C_CGC})
	AAdd(aHead, {"Emissão"         , "D",  8, 0, ""                , C_EMIS})
	AAdd(aHead, {"Vencimento"      , "D",  8, 0, ""                , C_VENC})
	AAdd(aHead, {"Venc. Real"      , "D",  8, 0, ""                , C_VENCRE})
	AAdd(aHead, {"Valor nominal"   , "N", 14, 2, "@E 999,999,999.99", C_VALOR})
	AAdd(aHead, {"Saldo"           , "N", 14, 2, "@E 999,999,999.99", C_SALDO})
	AAdd(aHead, {"Nosso Número"    , "C", 15, 0, ""                , C_NUMBCO})
	AAdd(aHead, {"ID CNAB"         , "C", 10, 0, ""                , C_IDCNAB})

Return aHead

/*/{Protheus.doc} fBlkCand
Bloco de dado da coluna (posicao fixa por coluna).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   oBrw, Object , grid
@param   aLin, Array  , linhas
@param   nPos, Numeric, posicao na linha
@return  Block, bloco do SetData
/*/
Static Function fBlkCand(oBrw, aLin, nPos)
Return {|| IIf(oBrw:nAt >= 1 .And. oBrw:nAt <= Len(aLin), aLin[oBrw:nAt][nPos], "")}

/*/{Protheus.doc} fSitTxt
Situacao da ocorrencia na janela (pendente de conciliacao ou vinculada).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aRet, Array, dados do retorno
@return  Character, texto
/*/
Static Function fSitTxt(aRet)
Return IIf(aRet[D_TRAT] == "B", "Pendente de baixa avulsa - vinculada a " + fDescChv(aRet[D_CHV]), "Pendente de conciliação bancária")

/*/{Protheus.doc} fTitLin
Titulo da linha do candidato (filial/prefixo/numero/parcela/tipo).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   aLin, Array, linha
@return  Character, titulo
/*/
Static Function fTitLin(aLin)
Return aLin[C_FILORI] + " " + aLin[C_PREF] + "/" + aLin[C_NUM] + "/" + aLin[C_PARC] + "/" + aLin[C_TIPO]

/*/{Protheus.doc} fDescChv
Chave do titulo (filial + prefixo + numero + parcela + tipo) para exibicao.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cChave, Character, chave
@return  Character, "filial prefixo/numero/parcela/tipo"
/*/
Static Function fDescChv(cChave)
	Local nF := GetSX3Cache("E1_FILIAL" , "X3_TAMANHO")
	Local nP := GetSX3Cache("E1_PREFIXO", "X3_TAMANHO")
	Local nN := GetSX3Cache("E1_NUM"    , "X3_TAMANHO")
	Local nC := GetSX3Cache("E1_PARCELA", "X3_TAMANHO")
	Local nT := GetSX3Cache("E1_TIPO"   , "X3_TAMANHO")

	If Empty(cChave)
		Return ""
	EndIf

Return AllTrim(SubStr(cChave, 1, nF)) + " " + AllTrim(SubStr(cChave, nF + 1, nP)) + "/" + AllTrim(SubStr(cChave, nF + nP + 1, nN)) + "/" + ;
	AllTrim(SubStr(cChave, nF + nP + nN + 1, nC)) + "/" + AllTrim(SubStr(cChave, nF + nP + nN + nC + 1, nT))

/*/{Protheus.doc} fSoDig
Somente os digitos (CPF/CNPJ sem pontuacao; zeros mantidos).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cTxt, Character, texto
@return  Character, digitos
/*/
Static Function fSoDig(cTxt)
	Local cRet := ""
	Local nX   := 0

	cTxt := AllTrim(cValToChar(cTxt))
	For nX := 1 To Len(cTxt)
		If IsDigit(SubStr(cTxt, nX, 1))
			cRet += SubStr(cTxt, nX, 1)
		EndIf
	Next nX

Return cRet

/*/{Protheus.doc} fMascDoc
CPF/CNPJ com mascara.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cDoc, Character, digitos
@return  Character, documento formatado
/*/
Static Function fMascDoc(cDoc)
Return IIf(Len(cDoc) == 14, Transform(cDoc, "@R 99.999.999/9999-99"), IIf(Len(cDoc) == 11, Transform(cDoc, "@R 999.999.999-99"), cDoc))

/*/{Protheus.doc} fSinal
Diferenca em dias com sinal.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nDif, Numeric, diferenca
@return  Character, "+n" ou "-n"
/*/
Static Function fSinal(nDif)
Return IIf(nDif > 0, "+", "") + cValToChar(nDif)

/*/{Protheus.doc} fNumSql
Numero para SQL (ponto decimal, 2 casas).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nVal, Numeric, valor
@return  Character, numero
/*/
Static Function fNumSql(nVal)
Return AllTrim(StrTran(Str(Round(nVal, 2), 17, 2), ",", "."))

/*/{Protheus.doc} fDtTxt
Data para exibicao ("nao informada" quando vazia).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   dData, Date, data
@return  Character, texto
/*/
Static Function fDtTxt(dData)
Return IIf(Empty(dData), "não informada", DtoC(dData))

/*/{Protheus.doc} fVlTxt
Valor para exibicao.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nVal, Numeric, valor
@return  Character, texto
/*/
Static Function fVlTxt(nVal)
Return "R$ " + AllTrim(Transform(nVal, "@E 999,999,999.99"))

/*/{Protheus.doc} fErroAuto
Texto do erro da ExecAuto (GetAutoGRLog), como o F0121309.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@return  Character, erro
/*/
Static Function fErroAuto()
	Local aLog  := GetAutoGRLog()
	Local cErro := ""
	Local nX    := 0

	For nX := 1 To Len(aLog)
		cErro += AllTrim(aLog[nX]) + " "
	Next nX

Return IIf(Empty(cErro), "rotina padrão retornou erro sem detalhe.", AllTrim(cErro))

/*/{Protheus.doc} fLogZI1
Log ZH1 da tratativa (rotina "FEBA", tabela ZI1, registro = RECNO da
ocorrencia), como o F0121309 - o Historico de Tratativas mostra a operacao
pelo inicio do historico. Nunca interrompe a rotina.
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   cAcao  , Character, acao (ate 8 caracteres)
@param   cHist  , Character, detalhe
@param   nValor , Numeric  , valor
@return  Nil
/*/
Static Function fLogZI1(nRecZI1, cAcao, cHist, nValor)
	Local oLog  := Nil
	Local oErro := Nil
	Local bErro := ErrorBlock({|e| Break(e)})

	ZI1->(DbGoTo(nRecZI1))
	Begin Sequence
		oLog := EVS_LOG_GENERICO():New()
		oLog:AddLog("ZI1", nRecZI1, FEBA_ROT_TRT, ZI1->ZI1_NUM, ZI1->ZI1_PREFIX, "", "", "", nValor, ZI1->ZI1_PARCEL, ZI1->ZI1_TPTIT, ;
			cAcao, Left(cHist, 250), "")
		FreeObj(oLog)
	Recover Using oErro
		Conout("[F0121310] Falha ao gravar o log da tratativa (" + cAcao + "): " + IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

Return Nil

/*/{Protheus.doc} fConfirma
Previa com declaracao obrigatoria (mesma janela do F0121309).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cTitulo, Character, titulo da janela
@param   cTexto , Character, previa
@param   cDecl  , Character, declaracao
@param   lHabil , Logical  , .T. permite confirmar
@return  Logical, .T. confirmado
/*/
Static Function fConfirma(cTitulo, cTexto, cDecl, lHabil)
	Local oDlgCf
	Local oFont := TFont():New("Courier New", , -12)
	Local lDecl := .F.
	Local lOk   := .F.

	DEFINE MSDIALOG oDlgCf FROM 000,000 TO 460,760 TITLE cTitulo PIXEL
		TMultiGet():New(005, 005, {|u| IIf(PCount() > 0, cTexto := u, cTexto)}, oDlgCf, 370, 170, oFont,,,,, .T.,,,,,, .T.)
		If lHabil
			TCheckBox():New(180, 005, cDecl, {|u| IIf(PCount() > 0, lDecl := u, lDecl)}, oDlgCf, 370, 10,,,,,,,, .T.)
			TButton():New(205, 270, "Confirmar", oDlgCf, {|| IIf(lDecl, (lOk := .T., oDlgCf:End()), FWAlertWarning("Marque a declaração para confirmar.", cTitulo))}, 50, 12,,,, .T.)
		EndIf
		TButton():New(205, 325, "Fechar", oDlgCf, {|| oDlgCf:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgCf CENTERED

Return lOk

/*/{Protheus.doc} fJustif
Confirmacao com justificativa obrigatoria (mesma janela do F0121309).
@type    Static Function
@author  Wanderley M Silva
@since   10/12/2026
@param   cTitulo, Character, titulo da janela
@param   cTexto , Character, pergunta
@return  Character, justificativa (vazio = cancelado)
/*/
Static Function fJustif(cTitulo, cTexto)
	Local oDlgJu
	Local cJust := Space(200)
	Local lOk   := .F.

	DEFINE MSDIALOG oDlgJu FROM 000,000 TO 220,600 TITLE cTitulo PIXEL
		TSay():New(005, 005, {|| cTexto}, oDlgJu,,,,,,.T.,,,290,040)
		TSay():New(050, 005, {|| "Justificativa (obrigatória):"}, oDlgJu,,,,,,.T.,,,150,008)
		TGet():New(060, 005, {|u| IIf(PCount() > 0, cJust := u, cJust)}, oDlgJu, 290, 010, "",, 0,,, .F.,, .T.,, .F.,, .F., .F.,, .F., .F.,, "cJust")
		TButton():New(085, 190, "Confirmar", oDlgJu, {|| IIf(Empty(cJust), FWAlertWarning("Informe a justificativa.", cTitulo), (lOk := .T., oDlgJu:End()))}, 50, 12,,,, .T.)
		TButton():New(085, 245, "Cancelar", oDlgJu, {|| oDlgJu:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgJu CENTERED

Return IIf(lOk, AllTrim(cJust), "")
