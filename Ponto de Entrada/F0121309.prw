#Include "Protheus.ch"

/*
 * F0121309.prw - Chamado 001021 (ID213 FEBA / MIT044 GAP019) - 03/12/2026 - Wanderley M Silva
 * Onda 4 da V03 do Eder (secoes 16 a 18 e 25 a 28): tratativas financeiras da
 * visao analitica da FEBA, com auditoria no log ZH1 (EVS_LOG_GENERICO, rotina
 * "FEBA", tabela ZI1, registro = RECNO da ocorrencia).
 * - U_C68GERRA: Gerar RA para a ocorrencia G (titulo ja baixado antes do
 *   retorno e recebimento novo): FINA040 inclusao tipo RA na proxima parcela
 *   livre do titulo original, banco/agencia/conta do retorno, mesmo arranjo do
 *   xCadZ07 (custom/xCadZ07.prw:258-286). Autorizacao FS_FEBARA. Resultado:
 *   tratativa R e a chave do RA no ZI1_IDRA.
 * - U_C68ESTRA: Estornar RA: exclui o RA sem movimentacao pela FINA040
 *   (mesmo criterio do fEstornaRA - custom/F0121305.PRW:195) e volta a
 *   tratativa para G. Autorizacao FS_FEBARA.
 * - U_C68NOVRE: Nova Remessa da rejeicao de entrada: retira do bordero pela
 *   FINA060 mantendo o Nosso Numero (U_C68CANCT com o NN -
 *   padrao:FINA060.PRX:624, :816, :1717), volta a Z20 para Pendente e marca a
 *   ocorrencia A. O CAOA68 envia a remessa; a reconciliacao (FEBARECO) passa
 *   para C (aguardando banco) e encerra (R). Autorizacao FS_FEBREM; motivos
 *   elegiveis pela SEB (EB_XREMES = S).
 * - U_C68HISTR: Historico de Tratativas da ocorrencia (log ZH1).
 * Nenhuma funcao altera saldo, SE5/FK5 ou contabilidade diretamente: as
 * operacoes sao feitas pelas rotinas padrao (FINA040 / FINA060).
 *
 * 04/12/2026 - V04 do Eder (FEBA_Ajustes_e_Melhorias_V04, secoes 12 a 16):
 * - Nova Remessa: Nosso Numero pela SEB (EB_XRSTNN). Todos os motivos com S:
 *   restaura o NN da Z20; qualquer N (ou campo inexistente): NN em branco, a
 *   preencher em Funcoes Contas a Receber (o CAOA68 nao remete titulo sem NN,
 *   CAOA68.PRW:1694). NN invalido passa a ser elegivel com NN em branco.
 *   Titulo ja na carteira 0 sem bordero nao passa de novo pela FINA060.
 * - U_C68HISTT: texto do Historico de Tratativas (aba dos Detalhes do Titulo).
 * - U_C68CREDG: relatorio Creditos Gerados (RA gerados pela FEBA, inclusive
 *   estornados), por data de geracao, com exportacao .xlsx.
 */

#DEFINE FEBA_ROT_TRT  "FEBA"

// Dados do Gerar RA
#DEFINE R_RECZI1   1
#DEFINE R_RECSE1   2
#DEFINE R_TIT      3
#DEFINE R_CLI      4
#DEFINE R_VALOR    5
#DEFINE R_BCO      6
#DEFINE R_AGE      7
#DEFINE R_CTA      8
#DEFINE R_PARC     9

// Dados da Nova Remessa
#DEFINE N_RECZI1   1
#DEFINE N_RECSE1   2
#DEFINE N_RECZ20   3
#DEFINE N_TIT      4
#DEFINE N_NN       5
#DEFINE N_BOR      6
#DEFINE N_OCOR     7
#DEFINE N_RST      8   // Chamado 001021 - V04: .T. restaura o NN (EB_XRSTNN = S em todos os motivos)
#DEFINE N_NNFIM    9   // Chamado 001021 - V04: NN esperado depois da preparacao (restaurado ou em branco)
#DEFINE N_JACART  10   // Chamado 001021 - V04: titulo ja na carteira 0 sem bordero (sem nova retirada)

/*/{Protheus.doc} C68GERRA
Gerar RA (V03 secoes 17 e 18) para as ocorrencias marcadas: previa com
elegiveis e impedidos, confirmacao de novo recebimento efetivo e geracao
item a item, revalidando sob trava.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aRecs, Array, RECNO das ocorrencias (ZI1) marcadas
@return  Logical, .T. se alguma ocorrencia mudou
/*/
User Function C68GERRA(aRecs)
	Local aVal  := {}
	Local cTxt  := ""
	Local cRes  := ""
	Local cErro := ""
	Local cIdRA := ""
	Local nEleg := 0
	Local nOk   := 0
	Local nX    := 0

	If !U_C68AUTOR("FS_FEBARA", .F.)
		FWAlertWarning("Usuário sem autorização para gerar RA (parâmetro FS_FEBARA).", "FEBA - Gerar RA")
		Return .F.
	EndIf
	If ZI1->(FieldPos("ZI1_IDRA")) == 0
		FWAlertWarning("O campo ZI1_IDRA (vínculo da ocorrência com o RA) não existe no dicionário. Aplique a atualização de dicionário da FEBA antes de gerar RA.", "FEBA - Gerar RA")
		Return .F.
	EndIf
	// A chave do RA (filial + prefixo + numero + parcela + tipo) precisa caber no ZI1_IDRA - Wander 
	If GetSX3Cache("ZI1_IDRA", "X3_TAMANHO") < GetSX3Cache("E1_FILIAL", "X3_TAMANHO") + GetSX3Cache("E1_PREFIXO", "X3_TAMANHO") + ;
	   GetSX3Cache("E1_NUM", "X3_TAMANHO") + GetSX3Cache("E1_PARCELA", "X3_TAMANHO") + GetSX3Cache("E1_TIPO", "X3_TAMANHO")
		FWAlertWarning("O campo ZI1_IDRA é menor que a chave do título (filial + prefixo + número + parcela + tipo). Ajuste o tamanho no dicionário.", "FEBA - Gerar RA")
		Return .F.
	EndIf
	If Empty(aRecs)
		FWAlertWarning("Marque as ocorrências pendentes de geração de RA (Status Operacional 'Pendente de geração de RA').", "FEBA - Gerar RA")
		Return .F.
	EndIf

	For nX := 1 To Len(aRecs)
		AAdd(aVal, fValRA(aRecs[nX]))
		If aVal[nX][1]
			nEleg++
			cTxt += "ELEGÍVEL  " + aVal[nX][3][R_TIT] + CRLF + ;
				"          Cliente " + aVal[nX][3][R_CLI] + " - valor R$ " + AllTrim(Transform(aVal[nX][3][R_VALOR], "@E 999,999,999.99")) + CRLF + ;
				"          RA parcela " + AllTrim(aVal[nX][3][R_PARC]) + " (prévia; a parcela é conferida de novo na geração)" + CRLF + ;
				"          Banco/agência/conta " + AllTrim(aVal[nX][3][R_BCO]) + " / " + AllTrim(aVal[nX][3][R_AGE]) + " / " + AllTrim(aVal[nX][3][R_CTA]) + ;
				" - Nosso Número em branco - histórico: crédito gerado pela FEBA" + CRLF + CRLF
		Else
			cTxt += "IMPEDIDO  " + aVal[nX][2] + CRLF + CRLF
		EndIf
	Next nX
	cTxt := cValToChar(nEleg) + " elegível(is) e " + cValToChar(Len(aRecs) - nEleg) + " impedido(s)." + CRLF + CRLF + cTxt

	If !fConfirma("FEBA - Gerar RA", cTxt, "Confirmo que é um novo recebimento efetivo do cliente, que ainda não foi registrado.", nEleg > 0)
		Return .F.
	EndIf

	For nX := 1 To Len(aRecs)
		If !aVal[nX][1]
			Loop
		EndIf
		cErro := ""
		cIdRA := ""
		If !LockByName("FEBARA" + cValToChar(aRecs[nX]), .T., .F.)
			cRes += "NÃO GERADO  " + aVal[nX][3][R_TIT] + ": outra geração em andamento para a ocorrência." + CRLF
			Loop
		EndIf
		// Revalida no momento da geracao (a grid pode estar desatualizada)
		aVal[nX] := fValRA(aRecs[nX])
		If !aVal[nX][1]
			cRes += "NÃO GERADO  " + aVal[nX][2] + CRLF
		ElseIf fGeraRA(aVal[nX][3], @cErro, @cIdRA)
			nOk++
			cRes += "GERADO      " + aVal[nX][3][R_TIT] + ": RA " + fDescChv(cIdRA) + " de R$ " + AllTrim(Transform(aVal[nX][3][R_VALOR], "@E 999,999,999.99")) + CRLF
		Else
			cRes += "NÃO GERADO  " + aVal[nX][3][R_TIT] + ": " + cErro + CRLF
		EndIf
		UnLockByName("FEBARA" + cValToChar(aRecs[nX]), .T., .F.)
	Next nX

	fMostra("FEBA - Gerar RA - resultado", cRes)

Return nOk > 0

/*/{Protheus.doc} C68ESTRA
Estornar RA (V03 secao 18): exatamente uma ocorrencia com RA gerado pela FEBA.
Exclui o RA pela FINA040 somente sem movimentacao (saldo igual ao valor, sem
baixa e movimento bancario nao conciliado) e volta a tratativa para G.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aRecs, Array, RECNO das ocorrencias (ZI1) marcadas
@return  Logical, .T. se a ocorrencia mudou
/*/
User Function C68ESTRA(aRecs)
	Local aAreaSE1 := SE1->(FWGetArea())
	Local cIdRA    := ""
	Local cMotivo  := ""
	Local cJustif  := ""
	Local cErro    := ""
	Local cTit     := ""
	Local nValor   := 0
	Local lOk      := .F.

	If !U_C68AUTOR("FS_FEBARA", .F.)
		FWAlertWarning("Usuário sem autorização para estornar RA (parâmetro FS_FEBARA).", "FEBA - Estornar RA")
		Return .F.
	EndIf
	If ZI1->(FieldPos("ZI1_IDRA")) == 0
		FWAlertWarning("O campo ZI1_IDRA não existe no dicionário: não há RA gerado pela FEBA para estornar.", "FEBA - Estornar RA")
		Return .F.
	EndIf
	If Len(aRecs) <> 1
		FWAlertWarning("Marque exatamente uma ocorrência com RA gerado.", "FEBA - Estornar RA")
		Return .F.
	EndIf

	ZI1->(DbGoTo(aRecs[1]))
	cTit  := fTitZI1()
	cIdRA := ZI1->ZI1_IDRA
	Do Case
		Case ZI1->(Eof()) .Or. ZI1->(Deleted())
			cMotivo := "ocorrência não encontrada"
		Case Empty(cIdRA)
			cMotivo := "a ocorrência não tem RA gerado pela FEBA"
		OtherWise
			cMotivo := fValEst(cIdRA, @nValor)
	EndCase
	If !Empty(cMotivo)
		FWAlertWarning("Estorno não permitido para " + cTit + ": " + cMotivo + ".", "FEBA - Estornar RA")
		SE1->(FWRestArea(aAreaSE1))
		Return .F.
	EndIf

	cJustif := fJustif("FEBA - Estornar RA", "Estornar o RA " + fDescChv(cIdRA) + " de R$ " + AllTrim(Transform(nValor, "@E 999,999,999.99")) + ;
		" da ocorrência " + cTit + "?" + CRLF + "O RA é excluído pela rotina padrão e a ocorrência volta a 'Pendente de geração de RA'.")
	If Empty(cJustif)
		SE1->(FWRestArea(aAreaSE1))
		Return .F.
	EndIf

	If !LockByName("FEBARA" + cValToChar(aRecs[1]), .T., .F.)
		FWAlertWarning("Outra operação de RA em andamento para esta ocorrência.", "FEBA - Estornar RA")
		SE1->(FWRestArea(aAreaSE1))
		Return .F.
	EndIf
	// Revalida sob trava
	cMotivo := fValEst(cIdRA, @nValor)
	If Empty(cMotivo)
		lOk := fEstRA(aRecs[1], cIdRA, nValor, cJustif, @cErro)
	Else
		cErro := cMotivo
	EndIf
	UnLockByName("FEBARA" + cValToChar(aRecs[1]), .T., .F.)

	If lOk
		FWAlertSuccess("RA " + fDescChv(cIdRA) + " estornado. A ocorrência voltou a 'Pendente de geração de RA'.", "FEBA - Estornar RA")
	Else
		FWAlertError("RA " + fDescChv(cIdRA) + " não estornado. Nada foi alterado." + CRLF + CRLF + cErro, "FEBA - Estornar RA")
	EndIf

	SE1->(FWRestArea(aAreaSE1))

Return lOk

/*/{Protheus.doc} C68NOVRE
Nova Remessa (V03 secoes 25 a 28) para as rejeicoes de entrada marcadas:
previa com elegiveis e impedidos (motivo por titulo), declaracao de correcao
e preparacao item a item, revalidando sob trava. Nao gera remessa: prepara o
titulo para o CAOA68 (carteira 0, sem bordero, Nosso Numero conforme a SEB,
Z20 Pendente).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aRecs, Array, RECNO das ocorrencias (ZI1) marcadas
@return  Logical, .T. se alguma ocorrencia mudou
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secoes 12 a 14: NN restaurado (EB_XRSTNN = S) ou em branco; previa e resultado indicam o tratamento do NN.
/*/
User Function C68NOVRE(aRecs)
	Local aVal  := {}
	Local cTxt  := ""
	Local cRes  := ""
	Local cErro := ""
	Local nEleg := 0
	Local nOk   := 0
	Local nX    := 0

	If !U_C68AUTOR("FS_FEBREM", .F.)
		FWAlertWarning("Usuário sem autorização para preparar nova remessa (parâmetro FS_FEBREM).", "FEBA - Nova Remessa")
		Return .F.
	EndIf
	If SEB->(FieldPos("EB_XREMES")) == 0
		FWAlertWarning("O campo EB_XREMES (ocorrências que permitem nova remessa, na SEB) não existe no dicionário. Aplique a atualização de dicionário da FEBA e marque na SEB os motivos elegíveis.", "FEBA - Nova Remessa")
		Return .F.
	EndIf
	If Empty(aRecs)
		FWAlertWarning("Marque as rejeições de entrada que já foram corrigidas.", "FEBA - Nova Remessa")
		Return .F.
	EndIf

	For nX := 1 To Len(aRecs)
		AAdd(aVal, fValNR(aRecs[nX]))
		If aVal[nX][1]
			nEleg++
			// Chamado 001021 - V04: tratamento do Nosso Numero pela SEB (EB_XRSTNN)
			cTxt += "ELEGÍVEL  " + aVal[nX][3][N_TIT] + CRLF + ;
				"          Ocorrência " + aVal[nX][3][N_OCOR] + " - borderô atual " + IIf(Empty(aVal[nX][3][N_BOR]), "(nenhum)", AllTrim(aVal[nX][3][N_BOR])) + CRLF + ;
				"          " + fTxtNN(aVal[nX][3]) + CRLF + CRLF
		Else
			cTxt += "IMPEDIDO  " + aVal[nX][2] + CRLF + CRLF
		EndIf
	Next nX
	cTxt := cValToChar(nEleg) + " elegível(is) e " + cValToChar(Len(aRecs) - nEleg) + " impedido(s). Os impedidos não são alterados." + CRLF + ;
		"A nova remessa não é gerada aqui: o título volta para a carteira, sem borderô, e o CAOA68 o envia na próxima remessa. " + ;
		"Título com Nosso Número em branco só é enviado depois do preenchimento em Funções Contas a Receber." + CRLF + CRLF + cTxt

	If !fConfirma("FEBA - Nova Remessa", cTxt, "Confirmo que os dados que causaram a rejeição já foram corrigidos no cadastro.", nEleg > 0)
		Return .F.
	EndIf

	For nX := 1 To Len(aRecs)
		If !aVal[nX][1]
			Loop
		EndIf
		cErro := ""
		If !LockByName("FEBANR" + cValToChar(aRecs[nX]), .T., .F.)
			cRes += "NÃO PREPARADO  " + aVal[nX][3][N_TIT] + ": outra preparação em andamento." + CRLF
			Loop
		EndIf
		aVal[nX] := fValNR(aRecs[nX])
		If !aVal[nX][1]
			cRes += "NÃO PREPARADO  " + aVal[nX][2] + CRLF
		ElseIf fExecNR(aVal[nX][3], @cErro)
			nOk++
			cRes += "PREPARADO      " + aVal[nX][3][N_TIT] + ": carteira 0, sem borderô; " + fTxtNN(aVal[nX][3]) + CRLF
		Else
			cRes += "NÃO PREPARADO  " + aVal[nX][3][N_TIT] + ": " + cErro + CRLF
		EndIf
		UnLockByName("FEBANR" + cValToChar(aRecs[nX]), .T., .F.)
	Next nX

	fMostra("FEBA - Nova Remessa - resultado", cRes)

Return nOk > 0

/*/{Protheus.doc} C68HISTR
Historico de Tratativas da ocorrencia (V03 secao 16): situacao atual e as
operacoes registradas pela FEBA no log ZH1 (data, hora, usuario, acao, valor
e detalhe com o estado anterior e o posterior).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - texto montado pela U_C68HISTT (tambem usada na aba Historico de Tratativas dos Detalhes do Titulo).
/*/
User Function C68HISTR(nRecZI1)
	Local cTxt := ""

	If Empty(nRecZI1)
		FWAlertWarning("Posicione uma ocorrência na visão analítica.", "FEBA - Histórico de Tratativas")
		Return Nil
	EndIf

	cTxt := U_C68HISTT(nRecZI1)
	If !Empty(cTxt)
		fMostra("Histórico de Tratativas - " + fTitZI1(), cTxt)
	EndIf

Return Nil

/*/{Protheus.doc} C68HISTT
Chamado 001021 - V04 secao 8: texto do Historico de Tratativas da ocorrencia
(situacao atual e operacoes registradas pela FEBA no log ZH1), para a aba dos
Detalhes do Titulo e para a U_C68HISTR. Somente leitura.
@type    User Function
@author  Wanderley M Silva
@since   04/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@param   aLin   , Array  , (referencia, opcional) linhas do log para grid: {data/hora, usuario, operacao, historico, valor}
@return  Character, texto (vazio se a ocorrencia nao existir)
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - devolve tambem as linhas do log (grid da aba Historico de Tratativas).
@history 08/12/2026; Wanderley M Silva; Chamado 001021 - V04 Ajuste 06: Operacao por extenso (fOpeZH1), mesmo sem o ZH1_ACAO gravado.
/*/
User Function C68HISTT(nRecZI1, aLin)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cTxt      := ""
	Local cLog      := ""

	Default aLin := {}

	If Empty(nRecZI1)
		Return ""
	EndIf

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof())
		Return ""
	EndIf

	cTxt := "Ocorrência: " + fTitZI1() + "   ID CNAB: " + AllTrim(ZI1->ZI1_NUMTIT) + "   Ocorrência do banco: " + AllTrim(ZI1->ZI1_OCORR) + CRLF
	cTxt += "Situação atual: " + AllTrim(ZI1->ZI1_XCODST) + IIf(ZI1->(FieldPos("ZI1_XTRAT")) > 0, " / tratativa " + AllTrim(ZI1->ZI1_XTRAT), "") + CRLF
	cTxt += "Observação: " + AllTrim(ZI1->ZI1_STATUS) + CRLF
	If ZI1->(FieldPos("ZI1_IDRA")) > 0 .And. !Empty(ZI1->ZI1_IDRA)
		cTxt += "RA vinculado: " + fDescChv(ZI1->ZI1_IDRA) + CRLF
	EndIf
	cTxt += Replicate("-", 80) + CRLF

	If Select("ZH1") == 0
		ChkFile("ZH1")
	EndIf
	// A ZH1 do PRJ nao tem o ZH1_RECNO (ORA-00904, teste do Eder 03/12/2026): o log da tratativa e achado pela
	// chave do titulo (campos do indice 1 da ZH1); rotina e registro so entram no filtro se existirem  - Wander 
	If Empty(ZI1->ZI1_NUM)
		cLog := "Ocorrência sem título identificado: não há histórico no log."
	Else
		cQuery := "SELECT R_E_C_N_O_ RECZH1 FROM " + RetSqlName("ZH1") + " "
		cQuery += " WHERE D_E_L_E_T_ = ' ' "
		cQuery += "   AND " + fCondZH1("ZH1_DOC"   , ZI1->ZI1_NUM)
		cQuery += "   AND " + fCondZH1("ZH1_SERIE" , ZI1->ZI1_PREFIX)
		cQuery += "   AND " + fCondZH1("ZH1_PARCEL", ZI1->ZI1_PARCEL)
		cQuery += "   AND " + fCondZH1("ZH1_TIPO"  , ZI1->ZI1_TPTIT)
		If ZH1->(FieldPos("ZH1_ROTINA")) > 0
			cQuery += "   AND ZH1_ROTINA = '" + FEBA_ROT_TRT + "' "
		EndIf
		If ZH1->(FieldPos("ZH1_RECNO")) > 0
			cQuery += "   AND ZH1_RECNO = " + cValToChar(nRecZI1) + " "
		EndIf
		cQuery += " ORDER BY R_E_C_N_O_ "
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		While (cAliasQry)->(!EoF())
			ZH1->(DbGoTo(Val(cValToChar((cAliasQry)->RECZH1))))
			cLog += fTxtZH1("ZH1_DATA") + " " + fTxtZH1("ZH1_HORA") + "  " + fTxtZH1("ZH1_USERP") + "  " + fOpeZH1() + ;
				IIf(ValType(fValZH1("ZH1_VALOR")) == "N" .And. fValZH1("ZH1_VALOR") > 0, "  R$ " + AllTrim(Transform(fValZH1("ZH1_VALOR"), "@E 999,999,999.99")), "") + CRLF + ;
				"    " + fTxtZH1("ZH1_HIST") + CRLF
			// Chamado 001021 - mesma linha para a grid dos Detalhes do Titulo
			AAdd(aLin, {fTxtZH1("ZH1_DATA") + " " + fTxtZH1("ZH1_HORA"), fTxtZH1("ZH1_USERP"), fOpeZH1(), fTxtZH1("ZH1_HIST"), ;
				IIf(ValType(fValZH1("ZH1_VALOR")) == "N", fValZH1("ZH1_VALOR"), 0)})
			(cAliasQry)->(DbSkip())
		EndDo
		(cAliasQry)->(DbCloseArea())
	EndIf

	cTxt += IIf(Empty(cLog), "Nenhuma tratativa registrada pela FEBA para esta ocorrência.", cLog)

Return cTxt

/*/{Protheus.doc} fOpeZH1
Chamado 001021 - V04 Ajuste 06: operacao por extenso do log ZH1 posicionado
(Gerar RA, Estornar RA, Nova Remessa). Pelo codigo gravado em ZH1_ACAO
(fLogZI1) ou, com ele vazio (campo ausente na ZH1 do ambiente - a classe de
log ignora campo inexistente), pelo inicio do historico que a propria FEBA
grava. Codigo desconhecido sai como gravado.
@type    Static Function
@author  Wanderley M Silva
@since   08/12/2026
@return  Character, operacao
/*/
Static Function fOpeZH1()
	Local cAcao := Upper(fTxtZH1("ZH1_ACAO"))
	Local cHist := Upper(fTxtZH1("ZH1_HIST"))

	Do Case
		Case cAcao == "GERA RA" .Or. (Empty(cAcao) .And. (Left(cHist, 17) == "FALHA AO GERAR RA" .Or. (Left(cHist, 3) == "RA " .And. " GERADO PARA " $ cHist)))
			Return "Gerar RA"
		Case cAcao == "ESTOR RA" .Or. (Empty(cAcao) .And. (Left(cHist, 20) == "FALHA AO ESTORNAR O " .Or. (Left(cHist, 3) == "RA " .And. " ESTORNADO;" $ cHist)))
			Return "Estornar RA"
		Case cAcao == "NOVA REM" .Or. (Empty(cAcao) .And. (Left(cHist, 12) == "NOVA REMESSA" .Or. Left(cHist, 30) == "FALHA AO PREPARAR NOVA REMESSA"))
			Return "Nova Remessa"
	EndCase

Return fTxtZH1("ZH1_ACAO")

/*/{Protheus.doc} fCondZH1
Chamado 001021 - condicao SQL de um campo da chave da ZH1 (tamanhos podem
diferir da SE1/ZI1; vazio vira um branco).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCampo, Character, campo da ZH1
@param   cValor, Character, valor
@return  Character, condicao
/*/
Static Function fCondZH1(cCampo, cValor)
	cValor := AllTrim(cValToChar(cValor))
Return "NVL(TRIM(" + cCampo + "), ' ') = '" + IIf(Empty(cValor), " ", cValor) + "' "

/*/{Protheus.doc} fValZH1
Chamado 001021 - valor de um campo da ZH1 posicionada, vazio se o campo nao
existir na tabela.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCampo, Character, campo
@return  Undefined, valor ou ""
/*/
Static Function fValZH1(cCampo)
	Local nPos := ZH1->(FieldPos(cCampo))
Return IIf(nPos > 0, ZH1->(FieldGet(nPos)), "")

/*/{Protheus.doc} fTxtZH1
Chamado 001021 - texto de um campo da ZH1 posicionada (data em dd/mm/aaaa).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCampo, Character, campo
@return  Character, texto
/*/
Static Function fTxtZH1(cCampo)
	Local xVal := fValZH1(cCampo)
Return AllTrim(IIf(ValType(xVal) == "D", DtoC(xVal), cValToChar(xVal)))

/*/{Protheus.doc} fValRA
Elegibilidade do Gerar RA (V03 secao 17): tratativa G sem RA, titulo
localizado e baixado (saldo zero), valor recebido igual ao valor do titulo,
baixa valida na SE5 (U_FEBABXA), banco do retorno no SA6 e parcela livre.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@return  Array, {lElegivel, motivo, dados (R_*)}
/*/
Static Function fValRA(nRecZI1)
	Local aBx     := {}
	Local aBco    := {}
	Local cTit    := ""
	Local cParc   := ""
	Local nRecSE1 := 0

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		Return {.F., "Ocorrência não encontrada.", {}}
	EndIf
	cTit := fTitZI1()

	If !(AllTrim(ZI1->ZI1_XTRAT) == "G")
		Return {.F., cTit + ": não está pendente de geração de RA (tratativa " + AllTrim(ZI1->ZI1_XTRAT) + ").", {}}
	EndIf
	If !Empty(ZI1->ZI1_IDRA)
		Return {.F., cTit + ": já tem RA gerado (" + fDescChv(ZI1->ZI1_IDRA) + ").", {}}
	EndIf
	If ZI1->ZI1_VALREC <= 0
		Return {.F., cTit + ": sem valor recebido no retorno.", {}}
	EndIf

	nRecSE1 := U_FEBATIT(ZI1->ZI1_NUMTIT, ZI1->ZI1_NSNUM, ZI1->ZI1_PREFIX, ZI1->ZI1_NUM, ZI1->ZI1_PARCEL, ZI1->ZI1_TPTIT)
	If nRecSE1 == 0
		Return {.F., cTit + ": título não localizado no Contas a Receber.", {}}
	EndIf
	SE1->(DbGoTo(nRecSE1))
	cTit := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + "/" + AllTrim(SE1->E1_TIPO)

	If SE1->E1_SALDO > 0
		Return {.F., cTit + ": título com saldo em aberto (R$ " + AllTrim(Transform(SE1->E1_SALDO, "@E 999,999,999.99")) + "), não está baixado.", {}}
	EndIf
	// V03 secao 17: divergencia de valor (parcial, encargos) vai para analise  - Wander 
	If Abs(ZI1->ZI1_VALREC - SE1->E1_VALOR) > 0.009
		Return {.F., cTit + ": valor recebido R$ " + AllTrim(Transform(ZI1->ZI1_VALREC, "@E 999,999,999.99")) + ;
			" diferente do valor do título R$ " + AllTrim(Transform(SE1->E1_VALOR, "@E 999,999,999.99")) + " - encaminhar para análise.", {}}
	EndIf
	aBx := U_FEBABXA(nRecSE1, fDtArq(ZI1->ZI1_ZI0ID))
	If aBx[1] + aBx[2] == 0
		Return {.F., cTit + ": baixa anterior não comprovada na SE5 (nenhuma baixa válida do título).", {}}
	EndIf
	aBco := fBcoRet(ZI1->ZI1_ZI0ID, ZI1->ZI1_IDARQ)
	If Empty(aBco)
		Return {.F., cTit + ": banco, agência e conta do retorno não encontrados no cadastro de bancos (SA6).", {}}
	EndIf
	cParc := fParcRA(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM)
	If Empty(cParc)
		Return {.F., cTit + ": sem parcela livre para o RA.", {}}
	EndIf

Return {.T., "", {nRecZI1, nRecSE1, cTit, AllTrim(SE1->E1_CLIENTE) + "/" + AllTrim(SE1->E1_LOJA), ZI1->ZI1_VALREC, aBco[1], aBco[2], aBco[3], cParc}}

/*/{Protheus.doc} fGeraRA
Inclui o RA pela FINA040 (mesmo arranjo do xCadZ07 para RA:
custom/xCadZ07.prw:258-286) na filial de origem do titulo e, com sucesso,
grava a tratativa R e a chave do RA na ocorrencia, na mesma transacao.
Nosso Numero, IDCNAB, bordero e instrucoes nao sao copiados.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aDad , Array    , dados da fValRA
@param   cErro, Character, erro (por referencia)
@param   cIdRA, Character, chave do RA gerado (por referencia)
@return  Logical, .T. se gerou
@history 18/12/2026; Wanderley M Silva; Chamado 001078 - o RA herda do titulo original Empresa, Divisao e Forma de Recebimento (E1_XEMP, E1_XDIVIS e E1_XFORMA); Razao Especial (E1_XCODRAZ) fixa em A.
/*/
Static Function fGeraRA(aDad, cErro, cIdRA)
	Local aTit    := {}
	Local aPerg   := {}
	Local aHerda  := {"E1_XEMP", "E1_XDIVIS", "E1_XFORMA"}	// Chamado 001078
	Local cFilBak := cFilAnt
	Local cHist   := "Crédito gerado pela rotina de Monitor de Ocorrências [FEBA]"
	Local cTipoRA := PadR("RA", GetSX3Cache("E1_TIPO", "X3_TAMANHO"))
	Local cStAnt  := ""
	Local cTitOri := aDad[R_TIT]
	Local lOk     := .F.
	Local nX      := 0
	Local nPos    := 0	// Chamado 001078

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	SE1->(DbGoTo(aDad[R_RECSE1]))
	// Inclusao na filial de origem do titulo (E1_FILORIG - filial completa)
	If !Empty(SE1->E1_FILORIG)
		cFilAnt := SE1->E1_FILORIG
	EndIf

	AAdd(aTit, {"E1_FILIAL" , xFilial("SE1")  , Nil})
	AAdd(aTit, {"E1_PREFIXO", SE1->E1_PREFIXO , Nil})
	AAdd(aTit, {"E1_NUM"    , SE1->E1_NUM     , Nil})
	AAdd(aTit, {"E1_PARCELA", aDad[R_PARC]    , Nil})
	AAdd(aTit, {"E1_TIPO"   , cTipoRA         , Nil})
	AAdd(aTit, {"E1_NATUREZ", SE1->E1_NATUREZ , Nil})
	AAdd(aTit, {"E1_CLIENTE", SE1->E1_CLIENTE , Nil})
	AAdd(aTit, {"E1_LOJA"   , SE1->E1_LOJA    , Nil})
	AAdd(aTit, {"E1_EMISSAO", dDataBase       , Nil})
	AAdd(aTit, {"E1_VENCTO" , dDataBase       , Nil})
	AAdd(aTit, {"E1_VENCREA", dDataBase       , Nil})
	AAdd(aTit, {"E1_VALOR"  , aDad[R_VALOR]   , Nil})
	AAdd(aTit, {"E1_HIST"   , Left(cHist, GetSX3Cache("E1_HIST", "X3_TAMANHO")), Nil})
	// Referencias do titulo original (mesmos campos usados pelo xCadZ07 no RA)
	If SE1->(FieldPos("E1_XNUMATR")) > 0 .And. !Empty(SE1->E1_XNUMATR)
		AAdd(aTit, {"E1_XNUMATR", SE1->E1_XNUMATR, Nil})
	EndIf
	If SE1->(FieldPos("E1_XREFER")) > 0 .And. !Empty(SE1->E1_XREFER)
		AAdd(aTit, {"E1_XREFER", SE1->E1_XREFER, Nil})
	EndIf
	// Chamado 001078 - Empresa, Divisao e Forma de Recebimento do titulo original
	For nX := 1 To Len(aHerda)
		nPos := SE1->(FieldPos(aHerda[nX]))
		If nPos > 0 .And. !Empty(SE1->(FieldGet(nPos)))
			AAdd(aTit, {aHerda[nX], SE1->(FieldGet(nPos)), Nil})
		EndIf
	Next nX
	// Chamado 001078 - Razao Especial nao e herdada: sempre A, como na NCC da baixa (xFINM010_PE) e da compensacao (FA330CMP_PE)
	If SE1->(FieldPos("E1_XCODRAZ")) > 0
		AAdd(aTit, {"E1_XCODRAZ", "A", Nil})
	EndIf
	// Banco do novo recebimento (retorno), nao o da baixa anterior
	AAdd(aTit, {"CBCOAUTO", aDad[R_BCO], Nil})
	AAdd(aTit, {"CAGEAUTO", aDad[R_AGE], Nil})
	AAdd(aTit, {"CCTAAUTO", aDad[R_CTA], Nil})
	aTit := FWVetByDic(aTit, "SE1", .F.)

	cIdRA := xFilial("SE1") + SE1->E1_PREFIXO + SE1->E1_NUM + PadR(aDad[R_PARC], GetSX3Cache("E1_PARCELA", "X3_TAMANHO")) + cTipoRA

	// Perguntas FIN040 sem contabilizar on-line, como o xCadZ07 (a contabilizacao segue o LP padrao)  - Wander 
	Pergunte("FIN040", .F.)
	aPerg := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)
	SetMVValue("FIN040", "MV_PAR02", 2)
	SetMVValue("FIN040", "MV_PAR03", 2)

	Begin Transaction
		MsExecAuto({|x, y| FINA040(x, y)}, aTit, 3)
		If lMsErroAuto
			cErro := fErroAuto()
			DisarmTransaction()
		Else
			SE1->(DbSetOrder(1))
			If !SE1->(MsSeek(cIdRA))
				cErro := "a rotina padrão não retornou erro, mas o RA " + fDescChv(cIdRA) + " não foi encontrado."
				DisarmTransaction()
			Else
				ZI1->(DbGoTo(aDad[R_RECZI1]))
				cStAnt := AllTrim(ZI1->ZI1_STATUS)
				RecLock("ZI1", .F.)
				ZI1->ZI1_XTRAT  := "R"
				ZI1->ZI1_IDRA   := cIdRA
				ZI1->ZI1_STATUS := Left("RA " + fDescChv(cIdRA) + " gerado em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
					AllTrim(cUserName) + " | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
				ZI1->(MsUnlock())
				lOk := .T.
			EndIf
		EndIf
	End Transaction

	For nX := 1 To Len(aPerg)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nX, 2), aPerg[nX])
	Next nX
	cFilAnt := cFilBak

	// Log duravel depois da transacao (inclusive a falha, que foi desfeita)
	fLogZI1(aDad[R_RECZI1], "GERA RA", IIf(lOk, "RA " + fDescChv(cIdRA) + " gerado para " + cTitOri + ;
		"; banco " + AllTrim(aDad[R_BCO]) + "/" + AllTrim(aDad[R_AGE]) + "/" + AllTrim(aDad[R_CTA]) + "; tratativa G -> R", ;
		"Falha ao gerar RA para " + cTitOri + ": " + cErro), aDad[R_VALOR])

Return lOk

/*/{Protheus.doc} fValEst
Condicoes do estorno do RA: RA existe, e do tipo RA, sem movimentacao
(saldo igual ao valor e sem baixa - mesmo criterio do fEstornaRA,
custom/F0121305.PRW:207) e movimento bancario nao conciliado.
Deixa a SE1 posicionada no RA.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cIdRA , Character, chave do RA (ZI1_IDRA)
@param   nValor, Numeric  , valor do RA (por referencia)
@return  Character, motivo do impedimento (vazio = pode estornar)
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - mensagem cita o botao Atualizar (antes Atualizar Situacao).
/*/
Static Function fValEst(cIdRA, nValor)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local lConc     := .F.

	SE1->(DbSetOrder(1))
	If !SE1->(MsSeek(RTrim(cIdRA)))
		Return "RA " + fDescChv(cIdRA) + " não encontrado no Contas a Receber (excluído fora da FEBA?); use o botão Atualizar"
	EndIf
	nValor := SE1->E1_VALOR
	If !(AllTrim(SE1->E1_TIPO) == "RA")
		Return "o título vinculado não é do tipo RA"
	EndIf
	If SE1->E1_SALDO <> SE1->E1_VALOR .Or. !Empty(SE1->E1_BAIXA)
		Return "o RA já tem movimentação (compensação ou baixa); trate pelo fluxo padrão de reversão"
	EndIf

	cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SE5") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND E5_FILIAL = '"  + SE1->E1_FILIAL  + "' "
	cQuery += "   AND E5_PREFIXO = '" + SE1->E1_PREFIXO + "' "
	cQuery += "   AND E5_NUMERO = '"  + SE1->E1_NUM     + "' "
	cQuery += "   AND E5_PARCELA = '" + SE1->E1_PARCELA + "' "
	cQuery += "   AND E5_TIPO = '"    + SE1->E1_TIPO    + "' "
	cQuery += "   AND E5_CLIFOR = '"  + SE1->E1_CLIENTE + "' "
	cQuery += "   AND E5_LOJA = '"    + SE1->E1_LOJA    + "' "
	cQuery += "   AND E5_RECONC <> ' ' "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	lConc := (cAliasQry)->(!EoF()) .And. Val(cValToChar((cAliasQry)->QTD)) > 0
	(cAliasQry)->(DbCloseArea())

	If lConc
		Return "o movimento bancário do RA já foi conciliado; trate pelo fluxo padrão de reversão"
	EndIf

Return ""

/*/{Protheus.doc} fEstRA
Exclui o RA pela FINA040 (mesmo array do fEstornaRA, custom/F0121305.PRW:212)
e volta a ocorrencia para G na mesma transacao.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   cIdRA  , Character, chave do RA (SE1 posicionada nele)
@param   nValor , Numeric  , valor do RA
@param   cJustif, Character, justificativa
@param   cErro  , Character, erro (por referencia)
@return  Logical, .T. se estornou
/*/
Static Function fEstRA(nRecZI1, cIdRA, nValor, cJustif, cErro)
	Local aArray  := {}
	Local aPerg   := {}
	Local cFilBak := cFilAnt
	Local cStAnt  := ""
	Local lOk     := .F.
	Local nX      := 0

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	If !Empty(SE1->E1_FILORIG)
		cFilAnt := SE1->E1_FILORIG
	EndIf

	aArray := {	{"E1_FILIAL" , SE1->E1_FILIAL , Nil}, ;
				{"E1_PREFIXO", SE1->E1_PREFIXO, Nil}, ;
				{"E1_NUM"    , SE1->E1_NUM    , Nil}, ;
				{"E1_PARCELA", SE1->E1_PARCELA, Nil}, ;
				{"E1_TIPO"   , SE1->E1_TIPO   , Nil}, ;
				{"E1_NATUREZ", SE1->E1_NATUREZ, Nil}, ;
				{"E1_CLIENTE", SE1->E1_CLIENTE, Nil}, ;
				{"E1_LOJA"   , SE1->E1_LOJA   , Nil}, ;
				{"E1_EMISSAO", SE1->E1_EMISSAO, Nil}, ;
				{"E1_VENCTO" , SE1->E1_VENCTO , Nil}, ;
				{"E1_VENCREA", SE1->E1_VENCREA, Nil}, ;
				{"E1_VALOR"  , SE1->E1_VALOR  , Nil}}

	Pergunte("FIN040", .F.)
	aPerg := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)
	SetMVValue("FIN040", "MV_PAR02", 2)
	SetMVValue("FIN040", "MV_PAR03", 2)

	Begin Transaction
		MsExecAuto({|x, y| FINA040(x, y)}, aArray, 5)
		If lMsErroAuto
			cErro := fErroAuto()
			DisarmTransaction()
		Else
			ZI1->(DbGoTo(nRecZI1))
			cStAnt := AllTrim(ZI1->ZI1_STATUS)
			RecLock("ZI1", .F.)
			ZI1->ZI1_XTRAT  := "G"
			ZI1->ZI1_IDRA   := Space(Len(ZI1->ZI1_IDRA))
			ZI1->ZI1_STATUS := Left("RA " + fDescChv(cIdRA) + " estornado em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + ;
				AllTrim(cUserName) + "; pendente de geração de RA | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
			ZI1->(MsUnlock())
			lOk := .T.
		EndIf
	End Transaction

	For nX := 1 To Len(aPerg)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nX, 2), aPerg[nX])
	Next nX
	cFilAnt := cFilBak

	fLogZI1(nRecZI1, "ESTOR RA", IIf(lOk, "RA " + fDescChv(cIdRA) + " estornado; tratativa R -> G. Justificativa: " + cJustif, ;
		"Falha ao estornar o RA " + fDescChv(cIdRA) + ": " + cErro), nValor)

Return lOk

/*/{Protheus.doc} fValNR
Elegibilidade da Nova Remessa (V03 secao 26): rejeicao bancaria pendente,
ultimo evento do titulo, todos os motivos elegiveis na SEB (EB_XREMES = S),
titulo em aberto sem baixa, fora do fluxo de cancelamento (02/12), banco do
titulo igual ao do retorno e Z20 em CNAB gerado (3) ou ocorrencia (5).
V04 (secoes 12 a 14): Nosso Numero pela SEB (EB_XRSTNN) - restaurar exige o
NN da Z20 (ou do titulo); titulo ja na carteira 0 sem bordero nao e retirado
de novo e precisa ja estar com o NN esperado.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric, RECNO da ocorrencia
@return  Array, {lElegivel, motivo, dados (N_*)}
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04: EB_XRSTNN (restaurar ou deixar o NN em branco); NN vazio deixa de impedir; titulo ja na carteira 0 (NR05).
/*/
Static Function fValNR(nRecZI1)
	Local aBco    := {}
	Local aMot    := {}
	Local cTit    := ""
	Local cIdCnab := ""
	Local cBco    := ""
	Local cNNRst  := ""
	Local cNNFim  := ""
	Local nTamNN  := GetSX3Cache("E1_NUMBCO", "X3_TAMANHO")
	Local lJaCart := .F.
	Local nRecSE1 := 0
	Local nRecZ20 := 0

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		Return {.F., "Ocorrência não encontrada.", {}}
	EndIf
	cTit    := fTitZI1()
	cIdCnab := AllTrim(SubStr(ZI1->ZI1_NUMTIT, 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))

	If !(AllTrim(ZI1->ZI1_XCODST) == "3")
		Return {.F., cTit + ": não é rejeição bancária.", {}}
	EndIf
	If !(AllTrim(ZI1->ZI1_XTRAT) == "P" .Or. Empty(ZI1->ZI1_XTRAT))
		Return {.F., cTit + ": tratativa já em andamento ou encerrada (" + AllTrim(ZI1->ZI1_XTRAT) + ").", {}}
	EndIf
	If fNovoEv(nRecZI1, ZI1->ZI1_NUMTIT)
		Return {.F., cTit + ": há ocorrência mais recente do título no retorno (o ciclo desta rejeição já foi encerrado).", {}}
	EndIf

	aBco := fBcoArq(ZI1->ZI1_ZI0ID, ZI1->ZI1_IDARQ)
	cBco := IIf(Empty(aBco), "", aBco[1])
	aMot := fMotRem(cBco, ZI1->ZI1_OCORR, ZI1->ZI1_MOTBX)
	If !aMot[1]
		Return {.F., cTit + ": " + aMot[2], {}}
	EndIf

	nRecSE1 := U_FEBATIT(ZI1->ZI1_NUMTIT, ZI1->ZI1_NSNUM, ZI1->ZI1_PREFIX, ZI1->ZI1_NUM, ZI1->ZI1_PARCEL, ZI1->ZI1_TPTIT)
	If nRecSE1 == 0
		Return {.F., cTit + ": título não localizado no Contas a Receber (excluído ou chave ambígua).", {}}
	EndIf
	SE1->(DbGoTo(nRecSE1))
	cTit := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA) + "/" + AllTrim(SE1->E1_TIPO)

	Do Case
		Case SE1->E1_SALDO <= 0 .Or. !Empty(SE1->E1_BAIXA)
			Return {.F., cTit + ": título baixado ou com baixa parcial.", {}}
		Case AllTrim(SE1->E1_TIPO) $ "RA|NCC"
			Return {.F., cTit + ": título do tipo " + AllTrim(SE1->E1_TIPO) + ".", {}}
		// Chamado 001021 - V04: NN vazio nao impede mais (NN invalido: remessa com NN em branco, preenchido depois)
		Case AllTrim(SE1->E1_INSTR1) $ "02|12"
			Return {.F., cTit + ": título em fluxo de cancelamento (instrução " + AllTrim(SE1->E1_INSTR1) + ").", {}}
		Case !Empty(SE1->E1_PORTADO) .And. !Empty(cBco) .And. !(AllTrim(SE1->E1_PORTADO) == cBco)
			Return {.F., cTit + ": banco do título (" + AllTrim(SE1->E1_PORTADO) + ") diferente do banco do retorno (" + cBco + ").", {}}
	EndCase

	nRecZ20 := fZ20(cIdCnab)
	If nRecZ20 == 0
		Return {.F., cTit + ": sem controle bancário na Z20.", {}}
	EndIf
	Z20->(DbGoTo(nRecZ20))
	If !(AllTrim(Z20->Z20_STATUS) $ "3|5")
		Return {.F., cTit + ": Z20 com status " + AllTrim(Z20->Z20_STATUS) + " (esperado 3 - CNAB gerado ou 5 - ocorrência).", {}}
	EndIf

	// Chamado 001021 - V04 secao 13: NN a restaurar = o da Z20 (ultima remessa) ou, sem ele, o do titulo
	cNNRst := PadR(IIf(Empty(Z20->Z20_NUMBCO), SE1->E1_NUMBCO, AllTrim(Z20->Z20_NUMBCO)), nTamNN)
	cNNFim := IIf(aMot[4], cNNRst, Space(nTamNN))
	If aMot[4] .And. Empty(cNNRst)
		Return {.F., cTit + ": a SEB pede para restaurar o Nosso Número (EB_XRSTNN = S), mas não há Nosso Número na Z20 nem no título.", {}}
	EndIf
	// Chamado 001021 - V04 NR05: ja na carteira 0 e sem bordero - sem nova retirada; o NN tem de estar como o esperado
	lJaCart := Empty(SE1->E1_NUMBOR) .And. AllTrim(SE1->E1_SITUACA) == "0"
	If lJaCart .And. !(PadR(SE1->E1_NUMBCO, nTamNN) == cNNFim)
		Return {.F., cTit + ": título já na carteira, sem borderô, com Nosso Número '" + AllTrim(SE1->E1_NUMBCO) + "'; a SEB pede " + ;
			IIf(aMot[4], "o Nosso Número " + AllTrim(cNNRst), "o Nosso Número em branco") + ". Ajuste em Funções Contas a Receber e prepare de novo.", {}}
	EndIf

Return {.T., "", {nRecZI1, nRecSE1, nRecZ20, cTit, cNNRst, SE1->E1_NUMBOR, ;
	AllTrim(ZI1->ZI1_OCORR) + IIf(Empty(aMot[3]), "", " (motivos " + aMot[3] + ")"), aMot[4], cNNFim, lJaCart}}

/*/{Protheus.doc} fTxtNN
Chamado 001021 - V04 secao 13: texto do tratamento do Nosso Numero na Nova
Remessa (previa e resultado).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aDad, Array, dados da fValNR (N_*)
@return  Character, texto
/*/
Static Function fTxtNN(aDad)
	If aDad[N_RST]
		Return "Nosso Número " + AllTrim(aDad[N_NNFIM]) + " restaurado (SEB EB_XRSTNN = S)" + IIf(aDad[N_JACART], "; título já na carteira, sem nova retirada.", ".")
	EndIf
Return "Nosso Número em branco (SEB EB_XRSTNN = N ou não parametrizado): preencher em Funções Contas a Receber antes do envio pelo CAOA68" + ;
	IIf(Empty(aDad[N_NN]), ".", " (anterior " + AllTrim(aDad[N_NN]) + " fica no log da Z20).")

/*/{Protheus.doc} fExecNR
Prepara a nova remessa na filial de origem do titulo, numa transacao:
FINA060 para a carteira 0 (U_C68CANCT) com o Nosso Numero restaurado ou em
branco conforme a SEB, conferencia (sem bordero, situacao 0, NN esperado),
Z20 de volta para Pendente (mesma limpeza do fAtuZ20Canc - CAOA68.PRW:2642,
NN anterior no log) e ocorrencia A. Titulo ja na carteira 0 sem bordero nao
passa de novo pela FINA060 (V04 NR05).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aDad , Array    , dados da fValNR
@param   cErro, Character, erro (por referencia)
@return  Logical, .T. se preparou
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secoes 13 e 14: NN restaurado (EB_XRSTNN = S) ou em branco; sem nova retirada para titulo ja na carteira 0; NN anterior preservado no log da Z20.
/*/
Static Function fExecNR(aDad, cErro)
	Local cFilBak := cFilAnt
	Local cNNAnt  := AllTrim(aDad[N_NN])
	Local cNNFim  := aDad[N_NNFIM]
	Local cBorAnt := AllTrim(aDad[N_BOR])
	Local cTxtNN  := ""
	Local cStAnt  := ""
	Local lOk     := .T.

	SE1->(DbGoTo(aDad[N_RECSE1]))
	If !Empty(SE1->E1_FILORIG)
		cFilAnt := SE1->E1_FILORIG
	EndIf
	cTxtNN := IIf(aDad[N_RST], "Nosso Número " + AllTrim(cNNFim) + " restaurado", "Nosso Número em branco (anterior: " + IIf(Empty(cNNAnt), "nenhum", cNNAnt) + ")")

	Begin Transaction
		// Chamado 001021 - V04 NR05: titulo ja na carteira 0 e sem bordero nao e retirado de novo
		If !aDad[N_JACART] .And. (!Empty(SE1->E1_NUMBOR) .Or. !(AllTrim(SE1->E1_SITUACA) == "0"))
			// .F. = sem FI2 de pedido de baixa; cNNFim = NN restaurado ou vazio (vazio limpa, como antes)
			lOk := U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F., cNNFim)
			If !lOk
				cErro := fErroAuto()
				DisarmTransaction()
			EndIf
		EndIf

		If lOk
			SE1->(DbGoTo(aDad[N_RECSE1]))
			If !Empty(SE1->E1_NUMBOR) .Or. !(AllTrim(SE1->E1_SITUACA) == "0") .Or. !(PadR(SE1->E1_NUMBCO, Len(cNNFim)) == cNNFim)
				lOk   := .F.
				cErro := "após a transferência o título ficou com borderô '" + AllTrim(SE1->E1_NUMBOR) + "', situação '" + AllTrim(SE1->E1_SITUACA) + ;
					"' e Nosso Número '" + AllTrim(SE1->E1_NUMBCO) + "' (esperado: sem borderô, situação 0 e " + ;
					IIf(aDad[N_RST], "o Nosso Número " + AllTrim(cNNFim), "o Nosso Número em branco") + ")." + ;
					IIf(aDad[N_RST] .And. Empty(SE1->E1_NUMBCO), " Confira se o CAOA68 desta entrega (U_C68CANCT com Nosso Número) está compilado.", "")
				DisarmTransaction()
			EndIf
		EndIf

		If lOk
			Z20->(DbGoTo(aDad[N_RECZ20]))
			RecLock("Z20", .F.)
				// Chamado 001021 - V04: NN rejeitado e remessa anterior preservados no historico da Z20
				Z20->Z20_LOG    := AllTrim(Z20->Z20_LOG) + CRLF + ;
					"Nova remessa preparada pela FEBA (rejeição " + aDad[N_OCOR] + ") em " + DtoC(Date()) + " " + Time() + " por " + AllTrim(cUserName) + ;
					": " + IIf(aDad[N_JACART], "título já na carteira (sem nova retirada)", "retirado do borderô " + IIf(Empty(cBorAnt), "(sem borderô)", cBorAnt)) + ;
					", arquivo anterior " + IIf(Empty(Z20->Z20_ARQCNA), "(nenhum)", AllTrim(Z20->Z20_ARQCNA)) + ", " + cTxtNN
				Z20->Z20_BORD   := Space(Len(Z20->Z20_BORD))
				Z20->Z20_ARQCNA := Space(Len(Z20->Z20_ARQCNA))
				Z20->Z20_XDIRRE := Space(Len(Z20->Z20_XDIRRE))
				Z20->Z20_NUMBCO := SE1->E1_NUMBCO
				Z20->Z20_STATUS := "1"
			Z20->(MsUnLock())

			ZI1->(DbGoTo(aDad[N_RECZI1]))
			cStAnt := AllTrim(ZI1->ZI1_STATUS)
			RecLock("ZI1", .F.)
			ZI1->ZI1_XTRAT  := "A"
			ZI1->ZI1_STATUS := Left("Nova remessa preparada em " + DtoC(Date()) + " " + Left(Time(), 5) + " por " + AllTrim(cUserName) + ;
				" (" + IIf(aDad[N_RST], "Nosso Número restaurado", "Nosso Número em branco, aguarda preenchimento manual") + ;
				"); aguardando o envio pelo CAOA68 | " + cStAnt, GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
			ZI1->(MsUnlock())
		EndIf
	End Transaction

	cFilAnt := cFilBak

	fLogZI1(aDad[N_RECZI1], "NOVA REM", IIf(lOk, "Nova remessa preparada para " + aDad[N_TIT] + " (rejeição " + aDad[N_OCOR] + "): " + ;
		IIf(aDad[N_JACART], "já na carteira", "borderô " + IIf(Empty(cBorAnt), "(nenhum)", cBorAnt) + " retirado") + ", " + cTxtNN + ;
		", Z20 -> 1; tratativa P -> A", "Falha ao preparar nova remessa para " + aDad[N_TIT] + ": " + cErro), 0)

Return lOk

/*/{Protheus.doc} fMotRem
Motivos da rejeicao elegiveis para nova remessa: cada motivo do retorno
(Bradesco 400: ate cinco pares, sem "00") precisa estar na SEB do banco, com
a ocorrencia e o tipo R, com EB_XREMES = S. Sem motivo, vale a linha da SEB
sem motivo. Um motivo nao cadastrado ou nao elegivel bloqueia.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cBanco, Character, banco do retorno
@param   cOcorr, Character, ocorrencia do banco (ZI1_OCORR)
@param   cMotBx, Character, motivos do banco (ZI1_MOTBX)
@return  Array, {lElegivel, motivo do impedimento, lista de motivos, lRestauraNN}
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 12: EB_XRSTNN - restaura o NN so com S em todos os motivos (qualquer N, vazio ou campo inexistente: NN em branco).
/*/
Static Function fMotRem(cBanco, cOcorr, cMotBx)
	Local aMot      := {}
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cLista    := ""
	Local cMot      := AllTrim(cValToChar(cMotBx))
	Local cXRemes   := ""
	Local lTemRst   := SEB->(FieldPos("EB_XRSTNN")) > 0	// Chamado 001021 - V04
	Local lRestNN   := lTemRst
	Local nX        := 0

	cBanco := AllTrim(cBanco)
	cOcorr := AllTrim(cOcorr)
	If Empty(cBanco)
		Return {.F., "banco do retorno não identificado.", "", .F.}
	EndIf

	If cBanco == "237"
		For nX := 1 To Len(cMot) Step 2
			If !Empty(SubStr(cMot, nX, 2)) .And. !(SubStr(cMot, nX, 2) == "00")
				AAdd(aMot, SubStr(cMot, nX, 2))
			EndIf
		Next nX
	ElseIf !Empty(cMot) .And. !(cMot == Replicate("0", Len(cMot)))
		AAdd(aMot, cMot)
	EndIf
	If Empty(aMot)
		AAdd(aMot, "")
	EndIf

	For nX := 1 To Len(aMot)
		cLista += IIf(Empty(cLista) .Or. Empty(aMot[nX]), "", ", ") + aMot[nX]
		cQuery := "SELECT EB_XREMES, " + IIf(lTemRst, "EB_XRSTNN", "' ' EB_XRSTNN") + " FROM " + RetSqlName("SEB") + " "
		cQuery += " WHERE D_E_L_E_T_ = ' ' "
		cQuery += "   AND EB_FILIAL = '" + xFilial("SEB") + "' "
		cQuery += "   AND EB_BANCO = '" + PadR(cBanco, GetSX3Cache("EB_BANCO", "X3_TAMANHO")) + "' "
		cQuery += "   AND TRIM(EB_REFBAN) = '" + cOcorr + "' "
		cQuery += "   AND EB_TIPO = 'R' "
		If Empty(aMot[nX])
			cQuery += "   AND TRIM(NVL(EB_MOTBAN, ' ')) IS NULL "
		Else
			cQuery += "   AND TRIM(EB_MOTBAN) = '" + aMot[nX] + "' "
		EndIf
		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		cXRemes := IIf((cAliasQry)->(EoF()), "#", AllTrim((cAliasQry)->EB_XREMES))
		// Chamado 001021 - V04: qualquer motivo sem S no EB_XRSTNN deixa o NN em branco
		If !(cXRemes == "#") .And. !(AllTrim(cValToChar((cAliasQry)->EB_XRSTNN)) == "S")
			lRestNN := .F.
		EndIf
		(cAliasQry)->(DbCloseArea())

		If cXRemes == "#"
			Return {.F., "ocorrência " + cOcorr + IIf(Empty(aMot[nX]), "", " motivo " + aMot[nX]) + " não cadastrada na SEB do banco " + cBanco + ".", cLista, .F.}
		EndIf
		If !(cXRemes == "S")
			Return {.F., "ocorrência " + cOcorr + IIf(Empty(aMot[nX]), "", " motivo " + aMot[nX]) + " não permite nova remessa (SEB EB_XREMES diferente de S).", cLista, .F.}
		EndIf
	Next nX

Return {.T., "", cLista, lRestNN}

/*/{Protheus.doc} fNovoEv
.T. se existe ocorrencia mais recente (nao duplicada) do mesmo IDCNAB.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   cNumTit, Character, ZI1_NUMTIT
@return  Logical, .T. ha evento mais recente
/*/
Static Function fNovoEv(nRecZI1, cNumTit)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lRet      := .F.

	cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("ZI1") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND ZI1_NUMTIT = '" + cNumTit + "' "
	cQuery += "   AND ZI1_XCODST <> '4' "
	cQuery += "   AND R_E_C_N_O_ > " + cValToChar(nRecZI1)
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	lRet := (cAliasQry)->(!EoF()) .And. Val(cValToChar((cAliasQry)->QTD)) > 0
	(cAliasQry)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} fZ20
Ultimo controle da Z20 do IDCNAB (mesmo criterio da FEBA e do C68RETZ20).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cIdCnab, Character, IDCNAB
@return  Numeric, RECNO da Z20 ou 0
/*/
Static Function fZ20(cIdCnab)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local nRec      := 0

	If Empty(cIdCnab)
		Return 0
	EndIf
	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf
	cQuery := "SELECT MAX(R_E_C_N_O_) RECZ20 FROM " + RetSqlName("Z20") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND Z20_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")) + "' "
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		nRec := Val(cValToChar((cAliasQry)->RECZ20))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fBcoArq
Banco, agencia e conta do arquivo de retorno da ocorrencia (ZI0 ou FI0).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cZI0Id, Character, ZI1_ZI0ID
@param   cIdArq, Character, ZI1_IDARQ
@return  Array, {banco, agencia, conta} (vazio se nao achar)
/*/
Static Function fBcoArq(cZI0Id, cIdArq)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lTemBco   := ZI0->(FieldPos("ZI0_BCO")) > 0
	Local aRet      := {}

	cQuery := "SELECT FI0.FI0_BCO, FI0.FI0_AGE, FI0.FI0_CTA"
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
			aRet := {AllTrim((cAliasQry)->FI0_BCO), AllTrim((cAliasQry)->FI0_AGE), AllTrim((cAliasQry)->FI0_CTA)}
		Else
			aRet := {AllTrim((cAliasQry)->ZBCO), AllTrim((cAliasQry)->ZAGE), AllTrim((cAliasQry)->ZCTA)}
		EndIf
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fBcoRet
Banco do retorno no cadastro de bancos (SA6), para o CBCOAUTO / CAGEAUTO /
CCTAAUTO do RA.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cZI0Id, Character, ZI1_ZI0ID
@param   cIdArq, Character, ZI1_IDARQ
@return  Array, {A6_COD, A6_AGENCIA, A6_NUMCON} (vazio se nao achar)
/*/
Static Function fBcoRet(cZI0Id, cIdArq)
	Local aBco      := fBcoArq(cZI0Id, cIdArq)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local aRet      := {}

	If Empty(aBco) .Or. Empty(aBco[1])
		Return {}
	EndIf

	cQuery := "SELECT A6_COD, A6_AGENCIA, A6_NUMCON FROM " + RetSqlName("SA6") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND TRIM(A6_COD) = '" + aBco[1] + "' "
	cQuery += "   AND TRIM(A6_AGENCIA) = '" + aBco[2] + "' "
	cQuery += "   AND TRIM(A6_NUMCON) = '" + aBco[3] + "' "
	cQuery += " ORDER BY CASE WHEN A6_FILIAL = '" + xFilial("SA6") + "' THEN 0 ELSE 1 END "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		aRet := {(cAliasQry)->A6_COD, (cAliasQry)->A6_AGENCIA, (cAliasQry)->A6_NUMCON}
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fParcRA
Proxima parcela livre do documento (V03 secao 17): maior parcela da chave
filial + prefixo + numero em qualquer tipo, inclusive registros excluidos
(nao reutiliza parcela ja gerada), mais um.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cFil , Character, E1_FILIAL
@param   cPref, Character, E1_PREFIXO
@param   cNum , Character, E1_NUM
@return  Character, parcela (vazio se nao achar livre)
/*/
Static Function fParcRA(cFil, cPref, cNum)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cParc     := ""
	Local nTam      := GetSX3Cache("E1_PARCELA", "X3_TAMANHO")
	Local nTent     := 0
	Local lLivre    := .F.

	cQuery := "SELECT MAX(E1_PARCELA) PARC FROM " + RetSqlName("SE1") + " "
	cQuery += " WHERE E1_FILIAL = '" + cFil + "' AND E1_PREFIXO = '" + cPref + "' AND E1_NUM = '" + cNum + "' "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		cParc := AllTrim(cValToChar((cAliasQry)->PARC))
	EndIf
	(cAliasQry)->(DbCloseArea())

	cParc := IIf(Empty(cParc), AllTrim(SuperGetMV("MV_1DUP", .F., "1")), Soma1(cParc))

	While !lLivre .And. nTent < 50
		nTent++
		cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SE1") + " "
		cQuery += " WHERE E1_FILIAL = '" + cFil + "' AND E1_PREFIXO = '" + cPref + "' AND E1_NUM = '" + cNum + "' "
		cQuery += "   AND E1_PARCELA = '" + PadR(cParc, nTam) + "' "
		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		lLivre := (cAliasQry)->(EoF()) .Or. Val(cValToChar((cAliasQry)->QTD)) == 0
		(cAliasQry)->(DbCloseArea())
		If !lLivre
			cParc := Soma1(cParc)
		EndIf
	EndDo

Return IIf(lLivre .And. Len(cParc) <= nTam, PadR(cParc, nTam), "")

/*/{Protheus.doc} fDtArq
Data de processamento do arquivo da ocorrencia (ZI0_DATA).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cZI0Id, Character, ZI1_ZI0ID
@return  Date, data (data base se nao achar)
/*/
Static Function fDtArq(cZI0Id)
	Local cAliasQry := GetNextAlias()
	Local dRet      := dDataBase

	MPSysOpenQuery(ChangeQuery("SELECT MAX(ZI0_DATA) DT FROM " + RetSqlName("ZI0") + " WHERE ZI0_ID = '" + cZI0Id + "' AND D_E_L_E_T_ = ' '"), cAliasQry)
	If (cAliasQry)->(!EoF()) .And. !Empty((cAliasQry)->DT)
		dRet := StoD(AllTrim(cValToChar((cAliasQry)->DT)))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return dRet

/*/{Protheus.doc} fTitZI1
Identificacao do titulo da ocorrencia posicionada (chave ou ID CNAB).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Character, descricao
/*/
Static Function fTitZI1()
	If Empty(ZI1->ZI1_NUM)
		Return "ID CNAB " + AllTrim(ZI1->ZI1_NUMTIT)
	EndIf
Return AllTrim(ZI1->ZI1_PREFIX) + "/" + AllTrim(ZI1->ZI1_NUM) + "/" + AllTrim(ZI1->ZI1_PARCEL) + "/" + AllTrim(ZI1->ZI1_TPTIT)

/*/{Protheus.doc} fDescChv
Chave do RA (filial + prefixo + numero + parcela + tipo) para exibicao.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cChave, Character, chave gravada no ZI1_IDRA
@return  Character, "filial prefixo/numero/parcela/tipo"
/*/
Static Function fDescChv(cChave)
	Local nF := GetSX3Cache("E1_FILIAL" , "X3_TAMANHO")
	Local nP := GetSX3Cache("E1_PREFIXO", "X3_TAMANHO")
	Local nN := GetSX3Cache("E1_NUM"    , "X3_TAMANHO")
	Local nC := GetSX3Cache("E1_PARCELA", "X3_TAMANHO")

	cChave := cValToChar(cChave)

Return AllTrim(SubStr(cChave, 1, nF)) + " " + AllTrim(SubStr(cChave, nF + 1, nP)) + "/" + AllTrim(SubStr(cChave, nF + nP + 1, nN)) + "/" + ;
	AllTrim(SubStr(cChave, nF + nP + nN + 1, nC)) + "/" + AllTrim(SubStr(cChave, nF + nP + nN + nC + 1))

/*/{Protheus.doc} fErroAuto
Texto do erro da rotina automatica (GetAutoGRLog).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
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
ocorrencia), com o titulo e o cliente. Nunca interrompe a rotina.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecZI1, Numeric  , RECNO da ocorrencia
@param   cAcao  , Character, acao (ate 8 caracteres)
@param   cHist  , Character, detalhe (estado anterior e posterior)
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
		Conout("[F0121309] Falha ao gravar o log da tratativa (" + cAcao + "): " + IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

Return Nil

/*/{Protheus.doc} fConfirma
Previa da operacao com declaracao obrigatoria: o Confirmar so vale com a
declaracao marcada; sem elegiveis, so Fechar.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cTitulo, Character, titulo da janela
@param   cTexto , Character, previa
@param   cDecl  , Character, declaracao
@param   lHabil , Logical  , .T. ha elegiveis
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
Confirmacao com justificativa obrigatoria (estorno).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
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

/*/{Protheus.doc} fMostra
Exibe um texto longo somente leitura.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cTitulo, Character, titulo da janela
@param   cTexto , Character, texto
@return  Nil
/*/
Static Function fMostra(cTitulo, cTexto)
	Local oDlgTx
	Local oFont := TFont():New("Courier New", , -12)

	DEFINE MSDIALOG oDlgTx FROM 000,000 TO 420,760 TITLE cTitulo PIXEL
		TMultiGet():New(005, 005, {|u| IIf(PCount() > 0, cTexto := u, cTexto)}, oDlgTx, 370, 180, oFont,,,,, .T.,,,,,, .T.)
		TButton():New(190, 325, "Fechar", oDlgTx, {|| oDlgTx:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgTx CENTERED

Return Nil

/*/{Protheus.doc} C68CREDG
Chamado 001021 - V04 secao 16: relatorio Creditos Gerados (menu Gestao de
Creditos da FEBA). RA gerados pela FEBA (historico "Credito gerado pela ...",
gravado pela fGeraRA), inclusive os estornados/excluidos, que
continuam na SE1 marcados como deletados. Filtro pela data de geracao (log
ZH1 "GERA RA" ou, sem ele, a inclusao do titulo - E1_USERLGI - ou a
emissao). Somente leitura, com exportacao .xlsx.
@type    User Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Nil
/*/
User Function C68CREDG()
	Local aPergBox := {}
	Local aRetBox  := {}
	Local aLin     := {}
	Local dDe      := CtoD("")
	Local dAte     := CtoD("")

	// {1, descricao, inicial, picture, valid, F3, when, tamanho, obrigatorio}
	AAdd(aPergBox, {1, "Data de geração de" , Date() - 30, "", "", "", ".T.", 50, .T.})
	AAdd(aPergBox, {1, "Data de geração até", Date()     , "", "", "", ".T.", 50, .T.})

	If !ParamBox(aPergBox, "Créditos Gerados [FEBA]", @aRetBox)
		Return Nil
	EndIf
	dDe  := aRetBox[1]
	dAte := aRetBox[2]
	If Empty(dDe) .Or. Empty(dAte) .Or. dDe > dAte
		FWAlertWarning("Informe o período: data inicial e final preenchidas, com a inicial menor ou igual à final.", "FEBA - Créditos Gerados")
		Return Nil
	EndIf

	MsAguarde({|| aLin := fCredLin(dDe, dAte)}, "Créditos Gerados", "Aguarde...")
	If Empty(aLin)
		FWAlertInfo("Nenhum crédito (RA) gerado pela FEBA no período informado.", "FEBA - Créditos Gerados")
		Return Nil
	EndIf

	fCredTela(aLin, dDe, dAte)

Return Nil

/*/{Protheus.doc} fCredHead
Chamado 001021 - colunas do relatorio Creditos Gerados (V04 secao 16: 30
campos - identificacao, cliente, titulo/valor, banco do movimento do RA e
auditoria).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@return  Array, {titulo, tipo, tamanho, decimais, mascara}
/*/
Static Function fCredHead()
	Local aHead := {}

	AAdd(aHead, {"Filial"              , "C", 10, 0, ""})
	AAdd(aHead, {"Filial Origem"       , "C", 10, 0, ""})
	AAdd(aHead, {"Prefixo"             , "C",  3, 0, ""})
	AAdd(aHead, {"Número"              , "C",  9, 0, ""})
	AAdd(aHead, {"Parcela"             , "C",  3, 0, ""})
	AAdd(aHead, {"Tipo"                , "C",  3, 0, ""})
	AAdd(aHead, {"Tipo CAOA"           , "C",  6, 0, ""})
	AAdd(aHead, {"Atribuição"          , "C", 20, 0, ""})
	AAdd(aHead, {"Referência"          , "C", 20, 0, ""})
	AAdd(aHead, {"Cliente"             , "C",  9, 0, ""})
	AAdd(aHead, {"Loja"                , "C",  4, 0, ""})
	AAdd(aHead, {"Nome"                , "C", 40, 0, ""})
	AAdd(aHead, {"CPF/CNPJ"            , "C", 18, 0, ""})
	AAdd(aHead, {"Emissão"             , "D",  8, 0, ""})
	AAdd(aHead, {"Vencimento"          , "D",  8, 0, ""})
	AAdd(aHead, {"Vencimento Real"     , "D",  8, 0, ""})
	AAdd(aHead, {"Valor"               , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Saldo"               , "N", 14, 2, "@E 999,999,999.99"})
	AAdd(aHead, {"Histórico"           , "C", 40, 0, ""})
	AAdd(aHead, {"Banco"               , "C",  3, 0, ""})
	AAdd(aHead, {"Agência"             , "C",  5, 0, ""})
	AAdd(aHead, {"Conta"               , "C", 10, 0, ""})
	AAdd(aHead, {"Data Crédito"        , "D",  8, 0, ""})
	AAdd(aHead, {"Data Geração"        , "D",  8, 0, ""})
	AAdd(aHead, {"Hora Geração"        , "C",  8, 0, ""})
	AAdd(aHead, {"Usuário"             , "C", 20, 0, ""})
	AAdd(aHead, {"Arquivo de Retorno"  , "C", 30, 0, ""})
	AAdd(aHead, {"ID Integração Origem", "C", 20, 0, ""})
	AAdd(aHead, {"Título Origem"       , "C", 25, 0, ""})
	AAdd(aHead, {"Status RA"           , "C", 25, 0, ""})

Return aHead

/*/{Protheus.doc} fCredLin
Chamado 001021 - linhas do Creditos Gerados. Uma linha por RA (sem JOIN
multiplicador: cliente, banco do movimento e ocorrencia por subconsulta).
Ocorrencia de origem pelo ZI1_IDRA (RA ativo) ou, no RA estornado, pelo log
"GERA RA" (titulo de origem no texto do log).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   dDe , Date, data de geracao inicial (inclusiva)
@param   dAte, Date, data de geracao final (inclusiva)
@return  Array, linhas na ordem da fCredHead
/*/
Static Function fCredLin(dDe, dAte)
	Local aRet      := {}
	Local aLin      := {}
	Local aLog      := {}
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cCgc      := ""
	Local cChave    := ""
	Local cTitOri   := ""
	Local cUsr      := ""
	Local cHora     := ""
	Local cStatus   := ""
	Local aBco      := {}
	Local dGer      := CtoD("")
	Local lTemIdRA  := ZI1->(FieldPos("ZI1_IDRA")) > 0
	Local lTemInt   := ZI1->(FieldPos("ZI1_XINTEG")) > 0
	Local lUserLgi  := SE1->(FieldPos("E1_USERLGI")) > 0
	Local bErro     := Nil
	Local nRecZI1   := 0

	cQuery := "SELECT SE1.R_E_C_N_O_ RECSE1, SE1.D_E_L_E_T_ DELET, SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, "
	cQuery += "       SE1.E1_PARCELA, SE1.E1_TIPO, SE1.E1_XTPSAP, SE1.E1_XNUMATR, SE1.E1_XREFER, SE1.E1_CLIENTE, SE1.E1_LOJA, "
	cQuery += "       SE1.E1_EMISSAO, SE1.E1_VENCTO, SE1.E1_VENCREA, SE1.E1_VALOR, SE1.E1_SALDO, SE1.E1_HIST, "
	cQuery += "       NVL((SELECT MAX(SA1.A1_NOME) FROM " + RetSqlName("SA1") + " SA1 "
	cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') NOMECLI, "
	cQuery += "       NVL((SELECT MAX(SA1.A1_CGC) FROM " + RetSqlName("SA1") + " SA1 "
	cQuery += "             WHERE SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA AND SA1.D_E_L_E_T_ = ' '), ' ') CGC, "
	// Banco do movimento original do RA (SE5), nao o do titulo de origem
	cQuery += "       NVL((SELECT MAX(SE5.E5_BANCO || '|' || SE5.E5_AGENCIA || '|' || SE5.E5_CONTA) FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += "             WHERE SE5.E5_FILIAL = SE1.E1_FILIAL AND SE5.E5_PREFIXO = SE1.E1_PREFIXO AND SE5.E5_NUMERO = SE1.E1_NUM "
	cQuery += "               AND SE5.E5_PARCELA = SE1.E1_PARCELA AND SE5.E5_TIPO = SE1.E1_TIPO "
	cQuery += "               AND SE5.E5_CLIFOR = SE1.E1_CLIENTE AND SE5.E5_LOJA = SE1.E1_LOJA AND SE5.E5_BANCO <> ' '), ' ') BCOSE5, "
	If lTemIdRA
		cQuery += "       NVL((SELECT MAX(ZI1.R_E_C_N_O_) FROM " + RetSqlName("ZI1") + " ZI1 "
		cQuery += "             WHERE ZI1.D_E_L_E_T_ = ' ' AND ZI1.ZI1_IDRA <> ' ' "
		cQuery += "               AND RTRIM(ZI1.ZI1_IDRA) = RTRIM(SE1.E1_FILIAL || SE1.E1_PREFIXO || SE1.E1_NUM || SE1.E1_PARCELA || SE1.E1_TIPO)), 0) RECZI1 "
	Else
		cQuery += "       0 RECZI1 "
	EndIf
	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	// RA ativos e excluidos (estornados): o registro excluido continua na tabela marcado
	cQuery += " WHERE SE1.E1_TIPO = '" + PadR("RA", GetSX3Cache("E1_TIPO", "X3_TAMANHO")) + "' "
	// Historico gravado pela fGeraRA (o E1_HIST pode truncar o texto: compara so o inicio, sem o acento)
	cQuery += "   AND SE1.E1_HIST LIKE 'Cr%dito gerado pela%' "
	cQuery += " ORDER BY SE1.E1_FILIAL, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.R_E_C_N_O_ "

	MPSysOpenQuery(cQuery, cAliasQry)
	While (cAliasQry)->(!EoF())
		cChave  := (cAliasQry)->E1_FILIAL + (cAliasQry)->E1_PREFIXO + (cAliasQry)->E1_NUM + (cAliasQry)->E1_PARCELA + (cAliasQry)->E1_TIPO
		aLog    := fCredZH1(cChave)	// {data, hora, usuario, titulo de origem}
		dGer    := aLog[1]
		cHora   := aLog[2]
		cUsr    := aLog[3]
		cTitOri := aLog[4]

		// Sem log: inclusao do titulo (E1_USERLGI) ou, por ultimo, a emissao
		If Empty(dGer) .Or. Empty(cUsr)
			SE1->(DbGoTo(Val(cValToChar((cAliasQry)->RECSE1))))
			If lUserLgi .And. !SE1->(Eof())
				bErro := ErrorBlock({|oErr| Break(oErr)})
				Begin Sequence
					If Empty(dGer)
						dGer := FWLeUserlg("E1_USERLGI", 2)
						dGer := IIf(ValType(dGer) == "D", dGer, CtoD(cValToChar(dGer)))
					EndIf
					If Empty(cUsr)
						cUsr := AllTrim(cValToChar(FWLeUserlg("E1_USERLGI", 1)))
					EndIf
				Recover
				End Sequence
				ErrorBlock(bErro)
			EndIf
			If Empty(dGer)
				dGer := StoD((cAliasQry)->E1_EMISSAO)
			EndIf
		EndIf

		If dGer < dDe .Or. dGer > dAte
			(cAliasQry)->(DbSkip())
			Loop
		EndIf

		// Ocorrencia de origem (RA ativo vinculado pelo ZI1_IDRA)
		nRecZI1 := Val(cValToChar((cAliasQry)->RECZI1))
		aLin    := Array(30)
		AFill(aLin, "")
		If nRecZI1 > 0
			ZI1->(DbGoTo(nRecZI1))
			If !ZI1->(Eof())
				aLin[23] := ZI1->ZI1_DTCRED
				aLin[27] := fArqZI1(ZI1->ZI1_IDARQ, ZI1->ZI1_ZI0ID)
				aLin[28] := IIf(lTemInt, AllTrim(ZI1->ZI1_XINTEG), "")
				cTitOri  := AllTrim(ZI1->ZI1_PREFIX) + "/" + AllTrim(ZI1->ZI1_NUM) + "/" + AllTrim(ZI1->ZI1_PARCEL) + "/" + AllTrim(ZI1->ZI1_TPTIT)
			EndIf
		EndIf

		Do Case
			Case (cAliasQry)->DELET == "*"
				cStatus := "Estornado / excluído"
			Case (cAliasQry)->E1_SALDO >= (cAliasQry)->E1_VALOR
				cStatus := "Em aberto"
			Case (cAliasQry)->E1_SALDO <= 0
				cStatus := "Utilizado integral"
			Otherwise
				cStatus := "Utilizado parcial"
		EndCase

		cCgc := AllTrim(cValToChar((cAliasQry)->CGC))
		aBco := StrTokArr(AllTrim(cValToChar((cAliasQry)->BCOSE5)) + "| | ", "|")
		aLin[1]  := AllTrim((cAliasQry)->E1_FILIAL)
		aLin[2]  := AllTrim((cAliasQry)->E1_FILORIG)
		aLin[3]  := AllTrim((cAliasQry)->E1_PREFIXO)
		aLin[4]  := AllTrim((cAliasQry)->E1_NUM)
		aLin[5]  := AllTrim((cAliasQry)->E1_PARCELA)
		aLin[6]  := AllTrim((cAliasQry)->E1_TIPO)
		aLin[7]  := AllTrim((cAliasQry)->E1_XTPSAP)
		aLin[8]  := AllTrim((cAliasQry)->E1_XNUMATR)
		aLin[9]  := AllTrim((cAliasQry)->E1_XREFER)
		aLin[10] := AllTrim((cAliasQry)->E1_CLIENTE)
		aLin[11] := AllTrim((cAliasQry)->E1_LOJA)
		aLin[12] := AllTrim(cValToChar((cAliasQry)->NOMECLI))
		aLin[13] := IIf(Len(cCgc) == 14, Transform(cCgc, "@R 99.999.999/9999-99"), IIf(Len(cCgc) == 11, Transform(cCgc, "@R 999.999.999-99"), cCgc))
		aLin[14] := StoD((cAliasQry)->E1_EMISSAO)
		aLin[15] := StoD((cAliasQry)->E1_VENCTO)
		aLin[16] := StoD((cAliasQry)->E1_VENCREA)
		aLin[17] := (cAliasQry)->E1_VALOR
		aLin[18] := IIf((cAliasQry)->DELET == "*", 0, (cAliasQry)->E1_SALDO)
		aLin[19] := AllTrim((cAliasQry)->E1_HIST)
		aLin[20] := AllTrim(aBco[1])
		aLin[21] := IIf(Len(aBco) > 1, AllTrim(aBco[2]), "")
		aLin[22] := IIf(Len(aBco) > 2, AllTrim(aBco[3]), "")
		aLin[23] := IIf(ValType(aLin[23]) == "D", aLin[23], CtoD(""))
		aLin[24] := dGer
		aLin[25] := cHora
		aLin[26] := cUsr
		aLin[29] := IIf(Empty(cTitOri), "Não identificado", cTitOri)
		aLin[30] := cStatus
		AAdd(aRet, aLin)

		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fCredZH1
Chamado 001021 - geracao do RA no log ZH1 (acao "GERA RA" gravada pela
fGeraRA): data, hora, usuario e titulo de origem (texto "gerado para ...").
So le os campos que existem na ZH1 do ambiente.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   cChave, Character, chave do RA (filial + prefixo + numero + parcela + tipo)
@return  Array, {data, hora, usuario, titulo de origem} (vazios sem log)
/*/
Static Function fCredZH1(cChave)
	Local aRet      := {CtoD(""), "", "", ""}
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cHist     := ""
	Local nPos      := 0

	If Select("ZH1") == 0
		ChkFile("ZH1")
	EndIf
	If ZH1->(FieldPos("ZH1_ACAO")) == 0 .Or. ZH1->(FieldPos("ZH1_HIST")) == 0 .Or. ZH1->(FieldPos("ZH1_DATA")) == 0
		Return aRet
	EndIf

	cQuery := "SELECT MAX(R_E_C_N_O_) RECZH1 FROM " + RetSqlName("ZH1") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND TRIM(ZH1_ACAO) = 'GERA RA' "
	cQuery += "   AND ZH1_HIST LIKE '%RA " + fDescChv(cChave) + " gerado%' "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF()) .And. Val(cValToChar((cAliasQry)->RECZH1)) > 0
		ZH1->(DbGoTo(Val(cValToChar((cAliasQry)->RECZH1))))
		aRet[1] := fValZH1("ZH1_DATA")
		aRet[1] := IIf(ValType(aRet[1]) == "D", aRet[1], CtoD(""))
		aRet[2] := fTxtZH1("ZH1_HORA")
		aRet[3] := fTxtZH1("ZH1_USERP")
		cHist   := fTxtZH1("ZH1_HIST")
		nPos    := At("gerado para ", cHist)
		If nPos > 0
			aRet[4] := AllTrim(StrTokArr(SubStr(cHist, nPos + 12) + ";", ";")[1])
		EndIf
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fArqZI1
Chamado 001021 - nome do arquivo de retorno da ocorrencia (FI0_ARQ ou ZI0_NARQ).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   cIdArq, Character, ZI1_IDARQ
@param   cZI0Id, Character, ZI1_ZI0ID
@return  Character, nome do arquivo
/*/
Static Function fArqZI1(cIdArq, cZI0Id)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cArq      := ""

	cQuery := "SELECT NVL((SELECT MAX(FI0_ARQ) FROM " + RetSqlName("FI0") + " WHERE FI0_IDARQ = '" + cIdArq + "' AND D_E_L_E_T_ = ' '), "
	cQuery += "       NVL((SELECT MAX(ZI0_NARQ) FROM " + RetSqlName("ZI0") + " WHERE ZI0_ID = '" + cZI0Id + "' AND D_E_L_E_T_ = ' '), ' ')) ARQ FROM DUAL"
	MPSysOpenQuery(cQuery, cAliasQry)
	If (cAliasQry)->(!EoF())
		cArq := AllTrim(cValToChar((cAliasQry)->ARQ))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return cArq

/*/{Protheus.doc} fCredTela
Chamado 001021 - tela do Creditos Gerados: grid, totais (quantidade, valor
original e saldo atual - sem somar o RA estornado no saldo) e Exportar Excel.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aLin, Array, linhas (fCredLin)
@param   dDe , Date , data inicial
@param   dAte, Date , data final
@return  Nil
/*/
Static Function fCredTela(aLin, dDe, dAte)
	Local aCoors  := FwGetDialogSize()
	Local aHead   := fCredHead()
	Local nVal    := 0
	Local nSld    := 0
	Local nX      := 0
	Local oDlg
	Local oPnlTop
	Local oPnlGrd
	Local oBrw
	Local oColumn

	AEval(aLin, {|x| nVal += x[17], nSld += x[18]})

	oDlg := TDialog():New(aCoors[1], aCoors[2], aCoors[3] * 0.8, aCoors[4] * 0.9, "Créditos Gerados [FEBA]",,,,,,,,, .T.)

	oPnlTop := TPanel():New(0, 0, "", oDlg, , , , , , 0, 18, .F., .F.)
	oPnlTop:Align := CONTROL_ALIGN_TOP
	oPnlGrd := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
	oPnlGrd:Align := CONTROL_ALIGN_ALLCLIENT

	TSay():New(005, 004, {|| "Geração de " + DtoC(dDe) + " a " + DtoC(dAte) + "   |   RA: " + cValToChar(Len(aLin)) + ;
		"   Valor original: " + AllTrim(Transform(nVal, "@E 999,999,999.99")) + ;
		"   Saldo atual: " + AllTrim(Transform(nSld, "@E 999,999,999.99"))}, oPnlTop,,,,,,.T.,,,420,08)
	TButton():New(003, 430, "Exportar Excel", oPnlTop, {|| fCredExp(aHead, aLin)}, 60, 11,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(003, 494, "Fechar"        , oPnlTop, {|| oDlg:End()}            , 40, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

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
		oColumn:SetData(fBlkCred(oBrw, aLin, nX))
		oBrw:SetColumns({oColumn})
	Next nX

	oBrw:Activate()
	oDlg:Activate(,,,.T.)

Return Nil

/*/{Protheus.doc} fBlkCred
Chamado 001021 - bloco de dado da coluna do Creditos Gerados.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oBrw, Object , grid
@param   aLin, Array  , linhas
@param   nPos, Numeric, coluna
@return  Block, bloco do SetData
/*/
Static Function fBlkCred(oBrw, aLin, nPos)
Return {|| IIf(oBrw:nAt >= 1 .And. oBrw:nAt <= Len(aLin), aLin[oBrw:nAt][nPos], "")}

/*/{Protheus.doc} fCredExp
Chamado 001021 - Exportar Excel do Creditos Gerados (.xlsx pela U_C68XLSX).
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   aHead, Array, colunas
@param   aLin , Array, linhas
@return  Nil
/*/
Static Function fCredExp(aHead, aLin)
	Local aCab := {}
	Local aTip := {}

	If !FindFunction("U_C68XLSX")
		FWAlertWarning("Rotina U_C68XLSX (fonte F0121308.prw) não compilada.", "FEBA - Créditos Gerados")
		Return Nil
	EndIf
	AEval(aHead, {|x| AAdd(aCab, x[1]), AAdd(aTip, x[2])})
	U_C68XLSX("CreditosGerados", aCab, aTip, aLin)

Return Nil
