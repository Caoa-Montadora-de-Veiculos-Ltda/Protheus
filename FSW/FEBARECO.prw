#Include "Protheus.ch"

/*
 * FEBARECO.prw - Chamado 001021 (FEBA / MIT044 GAP019)
 * Classificacao e reconciliacao dos registros de retorno CNAB (ZI1).
 *
 * Dominio ZI1_XCODST: 0 entrada/sem efeito; 1 baixado com NCC; 2 baixado
 * sem NCC; 3 rejeitado; 4 duplicado; 5 nao encontrado; 6 aguardando
 * compensacao (fora da etapa 1); 7 pago/baixado no banco e aberto no
 * Protheus.
 * ZI1_XTRAT: N nao exige tratativa; P pendente; R regularizado;
 * D desconsiderado; G pendente de geracao de RA; A pendente de nova
 * remessa; C aguardando confirmacao bancaria (G/A/C: Eder 03/12/2026).
 *
 * Quem chama:
 *   FA200POS (U_FEBACLAS, na captura, com a SEB posicionada pelo padrao)
 *   F200FIM  (U_FEBARECO, ao fim de cada arquivo)
 *   xCADZI0  (U_FEBARECO, na abertura da FEBA e no botao Atualizar)
 * Nenhuma funcao deste fonte baixa titulo nem altera SE1/Z20/tabelas
 * padrao: grava somente a ZI1.
 * 01/12/2026 - U_FEBAZI0T grava tambem os totais do cabecalho (ZI0) da
 * visao sintetica (prototipo FEBA V02 do Eder): situacao do arquivo,
 * quantidades, valores (liquidado, baixado), banco/agencia/conta e
 * carteiras (bancaria e CAOA) consolidadas das ocorrencias.
 * 03/12/2026 - Onda 4 da V03 do Eder:
 * - G (pendente de RA): na captura, liquidacao de titulo ja sem saldo (baixado
 *   antes deste retorno); na reconciliacao, baixa valida na SE5 digitada antes
 *   do dia do processamento e nenhuma depois (U_FEBABXA).
 * - A/C (nova remessa): a reconciliacao passa A para C quando o CAOA68 gera o
 *   CNAB (Z20 status 3/4) e encerra A/C (R) quando chega evento novo do mesmo
 *   IDCNAB (entrada confirmada ou nova rejeicao).
 * - RA excluido fora da FEBA: a ocorrencia volta para G (ZI1_IDRA limpo).
 */

// Ocorrencias do SISTEMA (SEB->EB_OCORR), as mesmas usadas pelo padrao
// para decidir (padrao:FINA200.PRX:1722, :1755, :2285, :2309)
#DEFINE FEBA_SIS_REJ   {"03","15","16","17","40","41","42","52","53"}
#DEFINE FEBA_SIS_BX    {"06","07","08","36","37","38"}
#DEFINE FEBA_SIS_INF   {"02","14"}
// Ocorrencias do BANCO (Bradesco 400) de baixa/cancelamento pelo banco,
// mesmo mapeamento do fRetStDest (CAOA68.PRW)
#DEFINE FEBA_BCO_BX    {"09","10"}

/*/{Protheus.doc} FEBACLAS
Classifica uma ZI1 (ZI1_XCODST / ZI1_XTRAT / observacao em ZI1_STATUS) e
preenche a chave do titulo quando localizado.
Ordem: regra pela ocorrencia do sistema (SEB) -> titulo nao encontrado
(consulta a Z20, decisao D7) -> linha duplicada -> confirmacao da baixa
(somente na reconciliacao, porque na captura a baixa ainda nao ocorreu).
@type    User Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRecZI1 , Numeric  , RECNO da ZI1
@param   cEbOcorr, Character, SEB->EB_OCORR (ocorrencia do sistema)
@param   lSEB    , Logical  , .T. se a ocorrencia existe na SEB
@param   cDescSEB, Character, descricao da ocorrencia (EB_DESCRI)
@param   cDescMot, Character, descricao do motivo (EB_DESCMOT)
@param   lReconc , Logical  , .T. = reconciliacao (confirma a baixa)
@return  Logical, .T. se a ZI1 foi gravada
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: liquidacao de titulo ja sem saldo na captura vira G (pendente de RA).
/*/
User Function FEBACLAS(nRecZI1, cEbOcorr, lSEB, cDescSEB, cDescMot, lReconc)
	Local aAreaZI1 := ZI1->(FWGetArea())
	Local aCls     := {}
	Local nRecSE1  := 0
	Local cIdDup   := ""
	Local lRet     := .F.

	Default cEbOcorr := ""
	Default lSEB     := .F.
	Default cDescSEB := ""
	Default cDescMot := ""
	Default lReconc  := .F.

	If Empty(nRecZI1)
		Return .F.
	EndIf

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		ZI1->(FWRestArea(aAreaZI1))
		Return .F.
	EndIf

	// 1) Regra pela ocorrencia
	aCls := fRegra(cEbOcorr, ZI1->ZI1_OCORR, lSEB)

	// 2) Titulo
	nRecSE1 := U_FEBATIT(ZI1->ZI1_NUMTIT, ZI1->ZI1_NSNUM, ZI1->ZI1_PREFIX, ZI1->ZI1_NUM, ZI1->ZI1_PARCEL, ZI1->ZI1_TPTIT)

	If nRecSE1 == 0
		aCls := fNaoEnc(ZI1->ZI1_NUMTIT)
	Else
		// 3) Duplicidade (mesmo IDCNAB + ocorrencia + data ja recebido antes)
		cIdDup := fDuplic(nRecZI1)
		If !Empty(cIdDup)
			aCls := {"4", "P", "Linha já recebida no arquivo " + AllTrim(cIdDup)}
		ElseIf lReconc .And. aCls[1] == "7"
			// 4) Reconciliacao: o padrao ja processou a baixa
			aCls := fConfBx(nRecSE1, aCls)
		ElseIf !lReconc .And. aCls[1] == "7" .And. fBxAntCap(nRecSE1, cEbOcorr)
			// Chamado 001021 - Onda 4 da V03: na captura a FINA200 ainda nao processou a linha; titulo ja sem
			// saldo = baixado antes deste retorno. O recebimento novo fica pendente de geracao de RA (G)
			aCls := {"2", "G", "Título já baixado antes deste retorno: recebimento novo pendente de geração de RA"}
		EndIf
	EndIf

	// Observacao: situacao + descricao da ocorrencia/motivo da SEB
	aCls[3] := fMontaObs(aCls[3], cDescSEB, cDescMot)

	lRet := fGrava(nRecZI1, aCls, nRecSE1)

	ZI1->(FWRestArea(aAreaZI1))

Return lRet

/*/{Protheus.doc} FEBARECO
Reconciliacao dos registros de retorno: classifica os ainda sem situacao
(ZI1_XCODST vazio: captura falhou ou registro anterior ao Chamado 001021),
confirma as baixas pendentes (7) e revisa os nao encontrados pendentes (5).
@type    User Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cIdArq  , Character, FI0_IDARQ de um arquivo (opcional)
@param   dDataDe , Date     , ZI0_DATA inicial (opcional, sem cIdArq)
@param   dDataAte, Date     , ZI0_DATA final (opcional, sem cIdArq)
@return  Numeric, quantidade de ZI1 gravadas
@history 01/12/2026; Wanderley M Silva; Chamado 001021 - chama a U_FEBAZI0T (totais da ZI0) ao final.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: transicoes da nova remessa e do RA (fTratRem).
/*/
User Function FEBARECO(cIdArq, dDataDe, dDataAte)
	Local aAreaZI1  := ZI1->(FWGetArea())
	Local aAreaSEB  := SEB->(FWGetArea())
	Local cAliasQry := ""
	Local cQuery    := ""
	Local lTemTrat  := ZI1->(FieldPos("ZI1_XTRAT")) > 0
	Local aSEB      := {}
	Local aRecs     := {}
	Local nX        := 0
	Local nQtd      := 0
	Local nRec      := 0

	Default cIdArq   := ""
	Default dDataDe  := CtoD("")
	Default dDataAte := CtoD("")

	If Empty(cIdArq) .And. Empty(dDataDe) .And. Empty(dDataAte)
		Return 0
	EndIf

	cQuery := "SELECT ZI1.R_E_C_N_O_ RECZI1, ZI1.ZI1_XCODST XCODST, ZI1.ZI1_OCORR OCORR, ZI1.ZI1_MOTBX MOTBX, "
	cQuery += "       (SELECT MAX(FI0.FI0_BCO) FROM " + RetSqlName("FI0") + " FI0 "
	cQuery += "         WHERE FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND FI0.D_E_L_E_T_ = ' ') BANCO "
	cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
	If Empty(cIdArq)
		cQuery += " INNER JOIN " + RetSqlName("ZI0") + " ZI0 "
		cQuery += "    ON ZI0.ZI0_ID = ZI1.ZI1_ZI0ID AND ZI0.D_E_L_E_T_ = ' ' "
		If !Empty(dDataDe)
			cQuery += "   AND ZI0.ZI0_DATA >= '" + DtoS(dDataDe) + "' "
		EndIf
		If !Empty(dDataAte)
			cQuery += "   AND ZI0.ZI0_DATA <= '" + DtoS(dDataAte) + "' "
		EndIf
	EndIf
	cQuery += " WHERE ZI1.D_E_L_E_T_ = ' ' "
	If !Empty(cIdArq)
		cQuery += "   AND ZI1.ZI1_IDARQ = '" + PadR(cIdArq, GetSX3Cache("ZI1_IDARQ", "X3_TAMANHO")) + "' "
	EndIf
	If lTemTrat
		cQuery += "   AND ( ZI1.ZI1_XCODST = ' ' "
		cQuery += "      OR ( ZI1.ZI1_XCODST IN ('5','7') AND ZI1.ZI1_XTRAT IN ('P',' ') ) ) "
	Else
		cQuery += "   AND ZI1.ZI1_XCODST IN (' ','5','7') "
	EndIf
	cQuery += " ORDER BY ZI1.R_E_C_N_O_ "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)

	While (cAliasQry)->(!EoF())
		aAdd(aRecs, {Val(cValToChar((cAliasQry)->RECZI1)), AllTrim((cAliasQry)->XCODST), ;
			(cAliasQry)->OCORR, (cAliasQry)->MOTBX, (cAliasQry)->BANCO})
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	For nX := 1 To Len(aRecs)
		nRec := aRecs[nX][1]

		If Empty(aRecs[nX][2])
			// Sem situacao: classifica pela SEB do banco do arquivo
			aSEB := fBuscaSEB(aRecs[nX][5], aRecs[nX][3], aRecs[nX][4])
			If U_FEBACLAS(nRec, aSEB[2], aSEB[1], aSEB[3], aSEB[4], .T.)
				nQtd++
			EndIf
		ElseIf fRevisa(nRec, aRecs[nX][2])
			nQtd++
		EndIf
	Next nX

	// Chamado 001021 - Onda 4 da V03: nova remessa (A -> C -> R) e RA excluido fora da FEBA (R -> G)
	nQtd += fTratRem()

	// Chamado 001021 - totais do cabecalho (ZI0) depois da reconciliacao
	U_FEBAZI0T(cIdArq, dDataDe, dDataAte)

	SEB->(FWRestArea(aAreaSEB))
	ZI1->(FWRestArea(aAreaZI1))

Return nQtd

/*/{Protheus.doc} FEBATIT
Localiza o titulo do registro de retorno (sem posicionar a SE1).
Ordem: E1_IDCNAB (sem filial, unico - mesmo criterio do C68RETZ20);
E1_NUMBCO na filial corrente (criterio do FA200FIL); chave gravada na ZI1.
O E1_NUMBCO nao e o criterio principal: a rejeicao do padrao limpa o
campo (padrao:FINA200.PRX:2760).
@type    User Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cIdCnab, Character, ZI1_NUMTIT
@param   cNsNum , Character, ZI1_NSNUM
@param   cPref  , Character, ZI1_PREFIX
@param   cNum   , Character, ZI1_NUM
@param   cParc  , Character, ZI1_PARCEL
@param   cTipo  , Character, ZI1_TPTIT
@return  Numeric, RECNO da SE1 ou 0
/*/
User Function FEBATIT(cIdCnab, cNsNum, cPref, cNum, cParc, cTipo)
	Local nRec   := 0
	Local cWhere := ""

	Default cIdCnab := ""
	Default cNsNum  := ""
	Default cPref   := ""
	Default cNum    := ""
	Default cParc   := ""
	Default cTipo   := ""

	cIdCnab := AllTrim(SubStr(cValToChar(cIdCnab), 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))
	cNsNum  := AllTrim(cValToChar(cNsNum))

	If !Empty(cIdCnab)
		cWhere := "E1_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")) + "' "
		nRec   := fRecSE1(cWhere)
	EndIf

	If nRec == 0 .And. !Empty(cNsNum)
		cWhere := "E1_FILIAL = '" + xFilial("SE1") + "' "
		cWhere += "AND E1_NUMBCO = '" + PadR(cNsNum, GetSX3Cache("E1_NUMBCO", "X3_TAMANHO")) + "' "
		nRec   := fRecSE1(cWhere)
	EndIf

	If nRec == 0 .And. !Empty(cNum)
		cWhere := "E1_PREFIXO = '" + PadR(cPref, GetSX3Cache("E1_PREFIXO", "X3_TAMANHO")) + "' "
		cWhere += "AND E1_NUM = '"     + PadR(cNum , GetSX3Cache("E1_NUM"    , "X3_TAMANHO")) + "' "
		cWhere += "AND E1_PARCELA = '" + PadR(cParc, GetSX3Cache("E1_PARCELA", "X3_TAMANHO")) + "' "
		cWhere += "AND E1_TIPO = '"    + PadR(cTipo, GetSX3Cache("E1_TIPO"   , "X3_TAMANHO")) + "' "
		nRec   := fRecSE1(cWhere)
	EndIf

Return nRec

/*/{Protheus.doc} fRecSE1
Executa a busca do titulo com a condicao informada.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cWhere, Character, condicao SQL (sem WHERE)
@return  Numeric, RECNO da SE1 ou 0
/*/
Static Function fRecSE1(cWhere)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local nRec      := 0

	cQuery := "SELECT R_E_C_N_O_ RECSE1 FROM " + RetSqlName("SE1") + " "
	cQuery += " WHERE " + cWhere
	cQuery += "   AND D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY R_E_C_N_O_ DESC "

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		nRec := Val(cValToChar((cAliasQry)->RECSE1))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fRegra
Classificacao inicial pela ocorrencia (tabela 4.1 da proposta).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cEbOcorr, Character, SEB->EB_OCORR
@param   cOcorBco, Character, ocorrencia do banco (ZI1_OCORR)
@param   lSEB    , Logical  , ocorrencia cadastrada na SEB
@return  Array, {cXCodSt, cXTrat, cObs}
/*/
Static Function fRegra(cEbOcorr, cOcorBco, lSEB)
	Local cSis := AllTrim(cValToChar(cEbOcorr))
	Local cBco := AllTrim(cValToChar(cOcorBco))

	If !lSEB
		Return {"0", "P", "Ocorrência " + cBco + " não cadastrada na SEB"}
	EndIf

	If aScan(FEBA_SIS_REJ, {|x| x == cSis}) > 0
		Return {"3", "P", "Rejeitado pelo banco"}
	EndIf

	If aScan(FEBA_SIS_BX, {|x| x == cSis}) > 0
		Return {"7", "P", "Aguardando conferência da baixa"}
	EndIf

	If aScan(FEBA_BCO_BX, {|x| x == cBco}) > 0
		Return {"7", "P", "Baixa/cancelamento no banco"}
	EndIf

	If aScan(FEBA_SIS_INF, {|x| x == cSis}) > 0
		Return {"0", "N", ""}
	EndIf

Return {"0", "N", ""}

/*/{Protheus.doc} fNaoEnc
Titulo nao encontrado na SE1. Decisao D7 (24/11/2026): titulo excluido por
cancelamento DealerNet (Z20 com instrucao 02) e situacao esperada e nao
exige tratativa; sem Z20, ou com outra instrucao, fica pendente.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cIdCnab, Character, ZI1_NUMTIT
@return  Array, {cXCodSt, cXTrat, cObs}
/*/
Static Function fNaoEnc(cIdCnab)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cStatus   := ""
	Local cInstr    := ""
	Local lAchou    := .F.

	cIdCnab := AllTrim(SubStr(cValToChar(cIdCnab), 1, GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")))

	If !Empty(cIdCnab)
		// Mesmo criterio do C68RETZ20 (CAOA68.PRW): registro mais recente do IDCNAB
		cQuery := "SELECT Z20_STATUS, Z20_INSTR1 FROM " + RetSqlName("Z20") + " "
		cQuery += " WHERE D_E_L_E_T_ = ' ' "
		cQuery += "   AND Z20_IDCNAB = '" + PadR(cIdCnab, GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")) + "' "
		cQuery += " ORDER BY R_E_C_N_O_ DESC "

		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		If (cAliasQry)->(!EoF())
			lAchou  := .T.
			cStatus := AllTrim((cAliasQry)->Z20_STATUS)
			cInstr  := AllTrim((cAliasQry)->Z20_INSTR1)
		EndIf
		(cAliasQry)->(DbCloseArea())
	EndIf

	If lAchou .And. cInstr == "02"
		Return {"5", "N", "Excluído por cancelamento (Z20 status " + cStatus + ", instrução 02)"}
	EndIf

	If lAchou
		Return {"5", "P", "Título não encontrado no Protheus; há controle na Z20 (status " + cStatus + ", instrução " + cInstr + ")"}
	EndIf

Return {"5", "P", "Título não encontrado no Protheus (sem controle na Z20)"}

/*/{Protheus.doc} fDuplic
Verifica se a mesma linha (IDCNAB + ocorrencia + data) ja foi recebida
antes (RECNO menor), no mesmo arquivo reprocessado ou em outro arquivo.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRecZI1, Numeric, RECNO da ZI1 (posicionada)
@return  Character, ZI1_IDARQ da linha anterior ou vazio
/*/
Static Function fDuplic(nRecZI1)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cIdArq    := ""

	If Empty(ZI1->ZI1_NUMTIT)
		Return ""
	EndIf

	cQuery := "SELECT ZI1_IDARQ FROM " + RetSqlName("ZI1") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND ZI1_FILIAL = '" + ZI1->ZI1_FILIAL + "' "
	cQuery += "   AND ZI1_NUMTIT = '" + ZI1->ZI1_NUMTIT + "' "
	cQuery += "   AND ZI1_OCORR = '"  + ZI1->ZI1_OCORR  + "' "
	cQuery += "   AND ZI1_DTBX = '"   + DtoS(ZI1->ZI1_DTBX) + "' "
	cQuery += "   AND R_E_C_N_O_ < " + cValToChar(nRecZI1) + " "
	cQuery += " ORDER BY R_E_C_N_O_ "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		cIdArq := (cAliasQry)->ZI1_IDARQ
		If Empty(cIdArq)
			cIdArq := "(sem identificação)"
		EndIf
	EndIf
	(cAliasQry)->(DbCloseArea())

Return cIdArq

/*/{Protheus.doc} fConfBx
Confirma, depois do processamento do padrao, se a baixa ocorreu.
Saldo zero: 1 se existir NCC do titulo (regra do PE FINM010 -
xFINM010_PE.prw: mesmo prefixo/numero/parcela, tipo NCC, mesmo
cliente/loja), senao 2. Com saldo: mantem 7 (pago/baixado no banco,
aberto no Protheus).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRecSE1, Numeric, RECNO do titulo
@param   aCls   , Array  , classificacao atual
@return  Array, {cXCodSt, cXTrat, cObs}
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 4 da V03: baixa anterior ao retorno (SE5) vira G.
@history 17/12/2026; Wanderley M Silva; Chamado 001078 - titulo razao F aberto com juros/multa/desconto na linha: baixa bloqueada no retorno (F200BXTI_PE.prw), observacao propria.
/*/
Static Function fConfBx(nRecSE1, aCls)
	Local aAreaSE1  := SE1->(FWGetArea())
	Local cAliasQry := ""
	Local cQuery    := ""
	Local lNCC      := .F.
	Local aRet      := aClone(aCls)
	Local aBx       := {0, 0, ""}

	SE1->(DbGoTo(nRecSE1))

	If SE1->E1_SALDO <= 0
		cQuery := "SELECT COUNT(*) QTD FROM " + RetSqlName("SE1") + " "
		cQuery += " WHERE D_E_L_E_T_ = ' ' "
		cQuery += "   AND E1_FILIAL = '"  + SE1->E1_FILIAL  + "' "
		cQuery += "   AND E1_PREFIXO = '" + SE1->E1_PREFIXO + "' "
		cQuery += "   AND E1_NUM = '"     + SE1->E1_NUM     + "' "
		cQuery += "   AND E1_PARCELA = '" + SE1->E1_PARCELA + "' "
		cQuery += "   AND E1_TIPO = '"    + PadR("NCC", GetSX3Cache("E1_TIPO", "X3_TAMANHO")) + "' "
		cQuery += "   AND E1_CLIENTE = '" + SE1->E1_CLIENTE + "' "
		cQuery += "   AND E1_LOJA = '"    + SE1->E1_LOJA    + "' "

		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		// Agregacao do MPSysOpenQuery pode voltar como caractere
		lNCC := (cAliasQry)->(!EoF()) .And. Val(cValToChar((cAliasQry)->QTD)) > 0
		(cAliasQry)->(DbCloseArea())

		// Chamado 001021 - Onda 4 da V03: baixa valida digitada antes do dia do processamento do arquivo e
		// nenhuma no dia ou depois = baixa anterior ao retorno; recebimento novo pendente de RA (G)
		If !lNCC .And. ZI1->ZI1_VALREC > 0
			aBx := U_FEBABXA(nRecSE1, fDtZI0(ZI1->ZI1_ZI0ID))
			SE1->(DbGoTo(nRecSE1))
		EndIf

		If lNCC
			aRet := {"1", "N", "Título baixado com crédito (NCC) gerado"}
		ElseIf aBx[1] > 0 .And. aBx[2] == 0
			aRet := {"2", "G", "Título baixado antes deste retorno (" + aBx[3] + "): recebimento novo pendente de geração de RA"}
		Else
			aRet := {"2", "N", "Título baixado" + IIf(Empty(SE1->E1_BAIXA), "", " em " + DtoC(SE1->E1_BAIXA))}
		EndIf
	ElseIf AllTrim(SE1->E1_XCODRAZ) == "F" .And. (ZI1->ZI1_JUROS + ZI1->ZI1_MULTA + ZI1->ZI1_DESCON) > 0
		// Chamado 001078 - mesma regra do F200BXTI: o retorno nao baixa razao F com valores acessorios
		aRet := {"7", "P", "Baixa bloqueada no retorno: título razão F com juros/multa/desconto (juros " + ;
			AllTrim(Transform(ZI1->ZI1_JUROS + ZI1->ZI1_MULTA, "@E 999,999,999.99")) + ", desconto " + ;
			AllTrim(Transform(ZI1->ZI1_DESCON, "@E 999,999,999.99")) + "); tratar manualmente"}
	Else
		aRet := {"7", "P", "Pago/baixado no banco, título aberto no Protheus (saldo " + ;
			AllTrim(Transform(SE1->E1_SALDO, "@E 999,999,999.99")) + ")"}
	EndIf

	SE1->(FWRestArea(aAreaSE1))

Return aRet

/*/{Protheus.doc} fRevisa
Reconciliacao de registro ja classificado como 5 ou 7 (pendente).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRecZI1, Numeric  , RECNO da ZI1
@param   cCodAtu, Character, ZI1_XCODST atual
@return  Logical, .T. se gravou
/*/
Static Function fRevisa(nRecZI1, cCodAtu)
	Local aAreaZI1 := ZI1->(FWGetArea())
	Local nRecSE1  := 0
	Local aCls     := {}
	Local cObsAtu  := ""
	Local lRet     := .F.

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof()) .Or. ZI1->(Deleted())
		ZI1->(FWRestArea(aAreaZI1))
		Return .F.
	EndIf

	cObsAtu := AllTrim(ZI1->ZI1_STATUS)
	nRecSE1 := U_FEBATIT(ZI1->ZI1_NUMTIT, ZI1->ZI1_NSNUM, ZI1->ZI1_PREFIX, ZI1->ZI1_NUM, ZI1->ZI1_PARCEL, ZI1->ZI1_TPTIT)

	If nRecSE1 == 0
		aCls := fNaoEnc(ZI1->ZI1_NUMTIT)
	ElseIf cCodAtu == "7"
		aCls := fConfBx(nRecSE1, {"7", "P", ""})
	Else
		// Estava "nao encontrado" e o titulo agora existe: volta para conferencia
		aCls := {"7", "P", "Título localizado na reconciliação; conferir a baixa"}
		aCls := fConfBx(nRecSE1, aCls)
	EndIf

	// Mantem a descricao da SEB que ja estava na observacao
	If " | " $ cObsAtu
		aCls[3] := aCls[3] + SubStr(cObsAtu, At(" | ", cObsAtu))
	EndIf

	lRet := fGrava(nRecZI1, aCls, nRecSE1)

	ZI1->(FWRestArea(aAreaZI1))

Return lRet

/*/{Protheus.doc} fBuscaSEB
Busca a ocorrencia na SEB (mesma chave do padrao: banco + ocorrencia do
banco + "R" + motivo; sem o motivo se nao achar - padrao:FINA200.PRX:1485).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cBanco , Character, banco do arquivo (FI0_BCO)
@param   cOcorr , Character, ocorrencia do banco (ZI1_OCORR)
@param   cMotivo, Character, motivo do banco (ZI1_MOTBX)
@return  Array, {lAchou, cEbOcorr, cDescri, cDescMot}
/*/
Static Function fBuscaSEB(cBanco, cOcorr, cMotivo)
	Local cAliasQry := ""
	Local cQuery    := ""
	Local lDescMot  := SEB->(FieldPos("EB_DESCMOT")) > 0
	Local aRet      := {.F., "", "", ""}

	cBanco  := AllTrim(cValToChar(cBanco))
	cOcorr  := AllTrim(cValToChar(cOcorr))
	cMotivo := AllTrim(cValToChar(cMotivo))

	If Empty(cBanco) .Or. Empty(cOcorr)
		Return aRet
	EndIf

	cQuery := "SELECT EB_OCORR, EB_DESCRI, EB_MOTBAN" + IIf(lDescMot, ", EB_DESCMOT", "") + " "
	cQuery += "  FROM " + RetSqlName("SEB") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EB_FILIAL = '" + xFilial("SEB") + "' "
	cQuery += "   AND EB_BANCO = '" + PadR(cBanco, GetSX3Cache("EB_BANCO", "X3_TAMANHO")) + "' "
	cQuery += "   AND TRIM(EB_REFBAN) = '" + cOcorr + "' "
	cQuery += "   AND EB_TIPO = 'R' "
	// Primeiro a linha do motivo; depois a linha sem motivo
	cQuery += " ORDER BY CASE WHEN TRIM(EB_MOTBAN) = '" + IIf(Empty(cMotivo), "#", cMotivo) + "' THEN 0 "
	cQuery += "               WHEN TRIM(NVL(EB_MOTBAN, ' ')) IS NULL THEN 1 ELSE 2 END "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	If (cAliasQry)->(!EoF())
		aRet[1] := .T.
		aRet[2] := (cAliasQry)->EB_OCORR
		aRet[3] := (cAliasQry)->EB_DESCRI
		If lDescMot .And. !Empty(cMotivo) .And. AllTrim((cAliasQry)->EB_MOTBAN) == cMotivo
			aRet[4] := (cAliasQry)->EB_DESCMOT
		EndIf
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fMontaObs
Monta a observacao gravada em ZI1_STATUS: situacao | ocorrencia | motivo.
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   cSit    , Character, texto da situacao
@param   cDescSEB, Character, descricao da ocorrencia
@param   cDescMot, Character, descricao do motivo
@return  Character, observacao
/*/
Static Function fMontaObs(cSit, cDescSEB, cDescMot)
	Local cObs := AllTrim(cValToChar(cSit))

	// Separador so entre partes preenchidas (situacao vazia nao comeca com " | ")
	If !Empty(cDescSEB)
		cObs += IIf(Empty(cObs), "", " | ") + AllTrim(cDescSEB)
	EndIf
	If !Empty(cDescMot)
		cObs += IIf(Empty(cObs), "", " | ") + "Motivo: " + AllTrim(cDescMot)
	EndIf

Return cObs

/*/{Protheus.doc} fGrava
Grava a classificacao na ZI1 e, com o titulo localizado, a chave do titulo
(quando vazia) e o vencimento (quando vazio).
@type    Static Function
@author  Wanderley M Silva
@since   25/11/2026
@param   nRecZI1, Numeric, RECNO da ZI1
@param   aCls   , Array  , {cXCodSt, cXTrat, cObs}
@param   nRecSE1, Numeric, RECNO do titulo (0 = nao encontrado)
@return  Logical, .T. se gravou
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - tratativa em andamento (G/A/C) tambem nao e sobrescrita pela reconciliacao.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - ocorrencia regularizada (R) de titulo excluido depois (ex.: decurso de prazo, U_F0121307) mantem a situacao gravada.
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - guarda o ID Integracao do titulo (E1_XINTEG) na ZI1_XINTEG, para a rastreabilidade apos a exclusao (pedido do Eder).
/*/
Static Function fGrava(nRecZI1, aCls, nRecSE1)
	Local aAreaSE1 := SE1->(FWGetArea())
	Local nTamSt   := GetSX3Cache("ZI1_STATUS", "X3_TAMANHO")
	Local cTratAtu := ""

	ZI1->(DbGoTo(nRecZI1))
	If ZI1->(Eof())
		SE1->(FWRestArea(aAreaSE1))
		Return .F.
	EndIf

	// Chamado 001021 - tratativa concluida e titulo excluido depois (ex.: decurso de prazo, U_F0121307):
	// nao troca a situacao gravada pela de "nao encontrado"
	If ZI1->(FieldPos("ZI1_XTRAT")) > 0 .And. AllTrim(ZI1->ZI1_XTRAT) == "R" .And. aCls[1] == "5"
		SE1->(FWRestArea(aAreaSE1))
		Return .F.
	EndIf

	If nRecSE1 > 0
		SE1->(DbGoTo(nRecSE1))
	EndIf

	RecLock("ZI1", .F.)
	ZI1->ZI1_XCODST := aCls[1]
	If ZI1->(FieldPos("ZI1_XTRAT")) > 0
		// Tratativa ja concluida (R) ou desconsiderada (D) nao volta a pendente
		// Chamado 001021 - nem a em andamento (G RA, A nova remessa, C aguardando banco)
		cTratAtu := AllTrim(ZI1->ZI1_XTRAT)
		If !(cTratAtu == "R" .Or. cTratAtu == "D" .Or. cTratAtu == "G" .Or. cTratAtu == "A" .Or. cTratAtu == "C")
			ZI1->ZI1_XTRAT := aCls[2]
		EndIf
	EndIf
	ZI1->ZI1_STATUS := Left(aCls[3], nTamSt)

	If nRecSE1 > 0 .And. !SE1->(Eof())
		If Empty(ZI1->ZI1_NUM)
			ZI1->ZI1_PREFIX := SE1->E1_PREFIXO
			ZI1->ZI1_NUM    := SE1->E1_NUM
			ZI1->ZI1_PARCEL := SE1->E1_PARCELA
			ZI1->ZI1_TPTIT  := SE1->E1_TIPO
		EndIf
		If ZI1->(FieldPos("ZI1_DTVENC")) > 0 .And. Empty(ZI1->ZI1_DTVENC)
			ZI1->ZI1_DTVENC := SE1->E1_VENCREA
		EndIf
		// Chamado 001021 - ID Integracao (preenchido no titulo da integracao DealerNet): fica na ZI1 mesmo se o titulo for excluido
		If ZI1->(FieldPos("ZI1_XINTEG")) > 0 .And. Empty(ZI1->ZI1_XINTEG)
			ZI1->ZI1_XINTEG := SE1->E1_XINTEG
		EndIf
	EndIf
	ZI1->(MsUnlock())

	SE1->(FWRestArea(aAreaSE1))

Return .T.

/*/{Protheus.doc} FEBAZI0T
Chamado 001021 - grava no cabecalho do retorno (ZI0) os totais da visao
sintetica da FEBA (prototipo V02 do Eder, 01/12/2026):
- ZI0_QTDTIT titulos distintos (ZI1_NUMTIT) do arquivo.
- Ocorrencias em categorias exclusivas: ZI0_QTDERR erro (3 rejeitado;
  5 nao encontrado com tratativa pendente); ZI0_QTDPEN pendente de
  tratativa (sem erro); ZI0_QTDSUC as demais.
- ZI0_VLLIQ valor recebido pelo banco (situacao 1/2/7, liquidacao
  informada no arquivo); ZI0_VLBX valor efetivamente baixado no ERP
  (situacao 1/2, baixa confirmada na SE1 pela reconciliacao). Linha
  duplicada (4) nao entra, para nao somar o recebimento duas vezes.
- ZI0_STATUS D somente duplicados; R com ressalvas (erro de ocorrencia ou
  pendencia - AJ03 dos ajustes V01); E fica para falha do arquivo;
  S sucesso.
- ZI0_BCO/ZI0_AGE/ZI0_CTA da FI0 do arquivo.
- ZI0_CARBCO carteiras no banco (linha de detalhe, pos. 22-24, CNAB 400
  do Bradesco, so para o banco 237) e ZI0_CARTS carteiras CAOA
  (E1_XCONVEN dos titulos localizados), consolidadas de todas as
  ocorrencias ("L / B"). A subconta da SEE (RET) nao e usada como carteira.
Chamada pela U_FEBARECO: ao fim de cada arquivo (F200FIM) e na abertura e
no botao Atualizar da FEBA, entao os pendentes acompanham as tratativas.
Grava so os campos existentes no dicionario e so quando algum valor muda.
@type    User Function
@author  Wanderley M Silva
@since   01/12/2026
@param   cIdArq  , Character, FI0_IDARQ de um arquivo (opcional)
@param   dDataDe , Date     , ZI0_DATA inicial (opcional, sem cIdArq)
@param   dDataAte, Date     , ZI0_DATA final (opcional, sem cIdArq)
@history 02/12/2026; Wanderley M Silva; Chamado 001021 - ocorrencia duplicada (4) com contador proprio: fora dos titulos distintos, das categorias e dos valores (item 8 dos ajustes V01).
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - tratativa em andamento (G/A/C) conta como pendencia.
@history 17/12/2026; Wanderley M Silva; Chamado 001078 - situacao E gravada pelo F200VAR no inicio da leitura do arquivo e mantida; so a chamada do F200FIM (fim da leitura) recalcula.
@return  Numeric, quantidade de ZI0 alteradas
/*/
User Function FEBAZI0T(cIdArq, dDataDe, dDataAte)
	Local aAreaZI0  := ZI0->(FWGetArea())
	Local aAreaZI1  := ZI1->(FWGetArea())
	Local cQuery    := ""
	Local lTemTrat  := ZI1->(FieldPos("ZI1_XTRAT")) > 0
	Local nTamIdC   := GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")
	Local aZI0      := {}
	Local aLin      := {}
	Local aBco      := {}
	Local aCart     := {}
	Local aCarBco   := {}
	Local aTits     := {}
	Local aTot      := {}
	Local aCpos     := {}
	Local cId       := ""
	Local cCod      := ""
	Local cLinha    := ""
	Local cCarBco   := ""
	Local cCarts    := ""
	Local cStatus   := ""
	Local cNumTit   := ""
	Local lBrad     := .F.
	Local lPend     := .F.
	Local lMuda     := .F.
	Local nX        := 0
	Local nL        := 0
	Local nC        := 0
	Local nPos      := 0
	Local nDup      := 0
	Local nQtd      := 0

	Default cIdArq   := ""
	Default dDataDe  := CtoD("")
	Default dDataAte := CtoD("")

	If ZI0->(FieldPos("ZI0_QTDTIT")) == 0 .Or. (Empty(cIdArq) .And. Empty(dDataDe) .And. Empty(dDataAte))
		Return 0
	EndIf

	// Cabecalhos do arquivo ou do periodo
	cQuery := "SELECT ZI0.R_E_C_N_O_ RECZI0, ZI0.ZI0_ID "
	cQuery += "  FROM " + RetSqlName("ZI0") + " ZI0 "
	cQuery += " WHERE ZI0.D_E_L_E_T_ = ' ' "
	If !Empty(cIdArq)
		cQuery += "   AND ZI0.ZI0_ID IN ( SELECT Z1.ZI1_ZI0ID FROM " + RetSqlName("ZI1") + " Z1 "
		cQuery += "                        WHERE Z1.ZI1_IDARQ = '" + PadR(cIdArq, GetSX3Cache("ZI1_IDARQ", "X3_TAMANHO")) + "' "
		cQuery += "                          AND Z1.D_E_L_E_T_ = ' ' ) "
	Else
		If !Empty(dDataDe)
			cQuery += "   AND ZI0.ZI0_DATA >= '" + DtoS(dDataDe) + "' "
		EndIf
		If !Empty(dDataAte)
			cQuery += "   AND ZI0.ZI0_DATA <= '" + DtoS(dDataAte) + "' "
		EndIf
	EndIf
	aZI0 := fQryArr(cQuery, 2)

	For nX := 1 To Len(aZI0)
		cId := aZI0[nX][2]

		// Banco/agencia/conta dos arquivos do cabecalho (FI0)
		cQuery := "SELECT DISTINCT FI0.FI0_BCO, FI0.FI0_AGE, FI0.FI0_CTA "
		cQuery += "  FROM " + RetSqlName("FI0") + " FI0 "
		cQuery += " WHERE FI0.D_E_L_E_T_ = ' ' "
		cQuery += "   AND FI0.FI0_IDARQ IN ( SELECT Z1.ZI1_IDARQ FROM " + RetSqlName("ZI1") + " Z1 "
		cQuery += "                           WHERE Z1.ZI1_ZI0ID = '" + cId + "' AND Z1.D_E_L_E_T_ = ' ' ) "
		cQuery += " ORDER BY FI0.FI0_BCO, FI0.FI0_AGE, FI0.FI0_CTA "
		aBco  := fQryArr(cQuery, 3)
		lBrad := Len(aBco) > 0 .And. AllTrim(aBco[1][1]) == "237"

		// Carteiras CAOA das ocorrencias (titulos localizados pelo E1_IDCNAB, mesmo vinculo da FEBA)
		cQuery := "SELECT DISTINCT SE1.E1_XCONVEN "
		cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
		cQuery += " INNER JOIN " + RetSqlName("SE1") + " SE1 "
		cQuery += "    ON SE1.E1_IDCNAB = SUBSTR(ZI1.ZI1_NUMTIT, 1, " + cValToChar(nTamIdC) + ") "
		cQuery += "   AND SE1.E1_IDCNAB <> ' ' AND SE1.E1_XCONVEN <> ' ' AND SE1.D_E_L_E_T_ = ' ' "
		cQuery += " WHERE ZI1.ZI1_ZI0ID = '" + cId + "' AND ZI1.D_E_L_E_T_ = ' ' "
		cQuery += " ORDER BY SE1.E1_XCONVEN "
		aCart  := fQryArr(cQuery, 1)
		cCarts := ""
		For nL := 1 To Len(aCart)
			cCarts += IIf(Empty(cCarts), "", " / ") + AllTrim(aCart[nL][1])
		Next nL

		// Ocorrencias do cabecalho
		cQuery := "SELECT ZI1.R_E_C_N_O_ RECZI1, ZI1.ZI1_XCODST, " + IIf(lTemTrat, "ZI1.ZI1_XTRAT", "' ' ZI1_XTRAT") + ", "
		cQuery += "       ZI1.ZI1_NUMTIT, ZI1.ZI1_VALREC "
		cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
		cQuery += " WHERE ZI1.ZI1_ZI0ID = '" + cId + "' AND ZI1.D_E_L_E_T_ = ' ' "
		aLin := fQryArr(cQuery, 5)

		// {titulos, sucesso, erros, pendentes, liquidado, baixado}
		aTot    := {0, 0, 0, 0, 0, 0}
		aCarBco := {}
		aTits   := {}
		nDup    := 0
		For nL := 1 To Len(aLin)
			cCod    := AllTrim(aLin[nL][2])
			cNumTit := AllTrim(aLin[nL][4])
			// Chamado 001021 - G/A/C (em andamento) tambem sao pendencia
			lPend   := IIf(lTemTrat, AllTrim(aLin[nL][3]) $ "P|G|A|C" .And. !Empty(aLin[nL][3]), !(cCod == "0" .Or. cCod == "1" .Or. cCod == "2"))

			// Chamado 001021 - duplicado (4): contador proprio, fora de titulos, categorias e valores
			If cCod == "4"
				nDup++
				Loop
			EndIf

			If !Empty(cNumTit) .And. AScan(aTits, {|x| x == cNumTit}) == 0
				AAdd(aTits, cNumTit)
			EndIf

			// Categorias exclusivas por ocorrencia
			If cCod == "3" .Or. (cCod == "5" .And. lPend)
				aTot[3]++
			ElseIf lPend
				aTot[4]++
			Else
				aTot[2]++
			EndIf

			// Recebido no banco x baixado no ERP
			If cCod == "1" .Or. cCod == "2" .Or. cCod == "7"
				aTot[5] += Val(cValToChar(aLin[nL][5]))
			EndIf
			If cCod == "1" .Or. cCod == "2"
				aTot[6] += Val(cValToChar(aLin[nL][5]))
			EndIf

			// Carteira no banco: linha do arquivo (campo memo)
			If lBrad
				cLinha := ""
				ZI1->(DbGoTo(Val(cValToChar(aLin[nL][1]))))
				If !ZI1->(Eof())
					cLinha := ZI1->ZI1_LINHA
				EndIf
				cCarBco := SubStr(cLinha, 22, 3)
				If !Empty(cCarBco) .And. AScan(aCarBco, {|x| x == cCarBco}) == 0
					AAdd(aCarBco, cCarBco)
				EndIf
			EndIf
		Next nL
		aTot[1] := Len(aTits)
		ASort(aCarBco)

		// Chamado 001021 - AJ03: ocorrencia rejeitada/nao localizada e ressalva (E fica para falha do arquivo)
		Do Case
			Case Len(aLin) > 0 .And. nDup == Len(aLin)
				cStatus := "D"
			Case aTot[3] > 0 .Or. aTot[4] > 0
				cStatus := "R"
			Otherwise
				cStatus := "S"
		EndCase

		ZI0->(DbGoTo(Val(cValToChar(aZI0[nX][1]))))
		If ZI0->(Eof())
			Loop
		EndIf
		// Chamado 001078 - E = leitura do arquivo nao chegou ao fim (F200VAR_PE.prw, fMarcaE); so o F200FIM recalcula
		If ZI0->(FieldPos("ZI0_STATUS")) > 0 .And. AllTrim(ZI0->ZI0_STATUS) == "E" .And. !FwIsInCallStack("U_F200FIM")
			cStatus := "E"
		EndIf

		aCpos := {{"ZI0_QTDTIT", aTot[1]}, {"ZI0_QTDSUC", aTot[2]}, {"ZI0_QTDERR", aTot[3]}, {"ZI0_QTDPEN", aTot[4]}, ;
		          {"ZI0_VLLIQ" , Round(aTot[5], 2)}, {"ZI0_VLBX", Round(aTot[6], 2)}, {"ZI0_STATUS", cStatus}}
		If Len(aBco) > 0
			// Um arquivo da FINA205 e de uma conta so; havendo mais de uma, grava a primeira
			AAdd(aCpos, {"ZI0_BCO", aBco[1][1]})
			AAdd(aCpos, {"ZI0_AGE", aBco[1][2]})
			AAdd(aCpos, {"ZI0_CTA", aBco[1][3]})
		EndIf
		// Sem titulo localizado / sem linha lida mantem o que ja estava gravado
		If !Empty(cCarts)
			AAdd(aCpos, {"ZI0_CARTS", cCarts})
		EndIf
		If Len(aCarBco) > 0
			cCarBco := ""
			For nL := 1 To Len(aCarBco)
				cCarBco += IIf(Empty(cCarBco), "", " / ") + aCarBco[nL]
			Next nL
			AAdd(aCpos, {"ZI0_CARBCO", cCarBco})
		EndIf

		// So grava quando algum campo existente mudou
		lMuda := .F.
		For nC := 1 To Len(aCpos)
			nPos := ZI0->(FieldPos(aCpos[nC][1]))
			If nPos > 0 .And. !fIgual(ZI0->(FieldGet(nPos)), aCpos[nC][2])
				lMuda := .T.
				Exit
			EndIf
		Next nC

		If lMuda
			RecLock("ZI0", .F.)
			For nC := 1 To Len(aCpos)
				nPos := ZI0->(FieldPos(aCpos[nC][1]))
				If nPos > 0
					ZI0->(FieldPut(nPos, aCpos[nC][2]))
				EndIf
			Next nC
			ZI0->(MsUnlock())
			nQtd++
		EndIf
	Next nX

	ZI1->(FWRestArea(aAreaZI1))
	ZI0->(FWRestArea(aAreaZI0))

Return nQtd

/*/{Protheus.doc} FEBABXA
Chamado 001021 - Onda 4 da V03: baixas validas do titulo na SE5 (VL, BA, V2,
CP, LJ; sem as canceladas - E5_SITUACA C, padrao:FINA070.PRX:6631 - e sem as
estornadas - movimento ES da mesma sequencia, padrao:FINA070.PRX:6433-6435),
separadas pela data de digitacao em relacao a data de referencia.
Usada na reconciliacao (baixa anterior ao retorno) e no Gerar RA (prova da
baixa anterior - F0121309).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecSE1, Numeric, RECNO do titulo
@param   dRef   , Date   , data de referencia (processamento do arquivo)
@return  Array, {baixas digitadas antes, baixas no dia ou depois, descricao da ultima anterior}
/*/
User Function FEBABXA(nRecSE1, dRef)
	Local aAreaSE1  := SE1->(FWGetArea())
	Local cAliasQry := ""
	Local cQuery    := ""
	Local dDigit    := CtoD("")
	Local aRet      := {0, 0, ""}

	Default dRef := dDataBase

	SE1->(DbGoTo(nRecSE1))
	If SE1->(Eof())
		SE1->(FWRestArea(aAreaSE1))
		Return aRet
	EndIf

	cQuery := "SELECT SE5.E5_DTDIGIT, SE5.E5_DATA, SE5.E5_MOTBX, SE5.E5_TIPODOC "
	cQuery += "  FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += " WHERE SE5.D_E_L_E_T_ = ' ' "
	cQuery += "   AND SE5.E5_FILIAL = '"  + SE1->E1_FILIAL  + "' "
	cQuery += "   AND SE5.E5_PREFIXO = '" + SE1->E1_PREFIXO + "' "
	cQuery += "   AND SE5.E5_NUMERO = '"  + SE1->E1_NUM     + "' "
	cQuery += "   AND SE5.E5_PARCELA = '" + SE1->E1_PARCELA + "' "
	cQuery += "   AND SE5.E5_TIPO = '"    + SE1->E1_TIPO    + "' "
	cQuery += "   AND SE5.E5_CLIFOR = '"  + SE1->E1_CLIENTE + "' "
	cQuery += "   AND SE5.E5_LOJA = '"    + SE1->E1_LOJA    + "' "
	cQuery += "   AND SE5.E5_RECPAG = 'R' "
	cQuery += "   AND SE5.E5_TIPODOC IN ('VL','BA','V2','CP','LJ') "
	cQuery += "   AND SE5.E5_SITUACA <> 'C' "
	cQuery += "   AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("SE5") + " ES "
	cQuery += "                    WHERE ES.D_E_L_E_T_ = ' ' AND ES.E5_TIPODOC = 'ES' "
	cQuery += "                      AND ES.E5_FILIAL = SE5.E5_FILIAL AND ES.E5_PREFIXO = SE5.E5_PREFIXO "
	cQuery += "                      AND ES.E5_NUMERO = SE5.E5_NUMERO AND ES.E5_PARCELA = SE5.E5_PARCELA "
	cQuery += "                      AND ES.E5_TIPO = SE5.E5_TIPO AND ES.E5_CLIFOR = SE5.E5_CLIFOR "
	cQuery += "                      AND ES.E5_LOJA = SE5.E5_LOJA AND ES.E5_SEQ = SE5.E5_SEQ) "
	cQuery += " ORDER BY SE5.E5_DTDIGIT, SE5.R_E_C_N_O_ "

	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		dDigit := StoD(AllTrim(cValToChar((cAliasQry)->E5_DTDIGIT)))
		If dDigit < dRef
			aRet[1]++
			aRet[3] := "baixa " + AllTrim((cAliasQry)->E5_TIPODOC) + "/" + AllTrim((cAliasQry)->E5_MOTBX) + " de " + ;
				DtoC(StoD(AllTrim(cValToChar((cAliasQry)->E5_DATA)))) + ", digitada em " + DtoC(dDigit)
		Else
			aRet[2]++
		EndIf
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	SE1->(FWRestArea(aAreaSE1))

Return aRet

/*/{Protheus.doc} fBxAntCap
Chamado 001021 - Onda 4 da V03: na captura (FA200POS, antes de a FINA200
processar a linha - padrao:FINA200.PRX:1504-1508), liquidacao com valor
recebido para titulo que ja esta sem saldo = titulo baixado antes deste
retorno.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecSE1 , Numeric  , RECNO do titulo
@param   cEbOcorr, Character, SEB->EB_OCORR
@return  Logical, .T. baixado antes do retorno
/*/
Static Function fBxAntCap(nRecSE1, cEbOcorr)
	Local aAreaSE1 := SE1->(FWGetArea())
	Local lRet     := .F.

	If aScan(FEBA_SIS_BX, {|x| x == AllTrim(cValToChar(cEbOcorr))}) > 0 .And. ZI1->ZI1_VALREC > 0
		SE1->(DbGoTo(nRecSE1))
		lRet := !SE1->(Eof()) .And. SE1->E1_SALDO <= 0
	EndIf
	SE1->(FWRestArea(aAreaSE1))

Return lRet

/*/{Protheus.doc} fDtZI0
Chamado 001021 - data de processamento do arquivo (ZI0_DATA) da ocorrencia.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cZI0Id, Character, ZI1_ZI0ID
@return  Date, data (data base se nao achar)
/*/
Static Function fDtZI0(cZI0Id)
	Local cAliasQry := GetNextAlias()
	Local dRet      := dDataBase

	If Empty(cZI0Id)
		Return dRet
	EndIf
	MPSysOpenQuery(ChangeQuery("SELECT MAX(ZI0_DATA) DT FROM " + RetSqlName("ZI0") + " WHERE ZI0_ID = '" + cZI0Id + "' AND D_E_L_E_T_ = ' '"), cAliasQry)
	If (cAliasQry)->(!EoF()) .And. !Empty((cAliasQry)->DT)
		dRet := StoD(AllTrim(cValToChar((cAliasQry)->DT)))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return dRet

/*/{Protheus.doc} fTratRem
Chamado 001021 - Onda 4 da V03 (secao 28 e PLANO_V03 secao 9): transicoes que
dependem de outras rotinas, para todas as ocorrencias em andamento (nao so as
do periodo):
- A ou C com evento novo do mesmo IDCNAB (nao duplicado): R. Nova rejeicao
  encerra a tratativa anterior (o evento novo fica vermelho); outro evento
  (entrada confirmada) conclui.
- A com o CNAB gerado pelo CAOA68 (Z20 status 3 ou 4 e arquivo preenchido -
  CAOA68.PRW:957-960): C (aguardando confirmacao bancaria).
- R com RA (ZI1_IDRA) que nao existe mais na SE1 (excluido fora da FEBA): G,
  com o vinculo limpo.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Numeric, quantidade de ocorrencias alteradas
/*/
Static Function fTratRem()
	Local aAreaZI1  := ZI1->(FWGetArea())
	Local cAliasQry := ""
	Local cQuery    := ""
	Local lTemRA    := ZI1->(FieldPos("ZI1_IDRA")) > 0
	Local nTamIdZ   := GetSX3Cache("Z20_IDCNAB", "X3_TAMANHO")
	Local nTamSt    := GetSX3Cache("ZI1_STATUS", "X3_TAMANHO")
	Local nF        := GetSX3Cache("E1_FILIAL" , "X3_TAMANHO")
	Local nP        := GetSX3Cache("E1_PREFIXO", "X3_TAMANHO")
	Local nN        := GetSX3Cache("E1_NUM"    , "X3_TAMANHO")
	Local nC        := GetSX3Cache("E1_PARCELA", "X3_TAMANHO")
	Local nT        := GetSX3Cache("E1_TIPO"   , "X3_TAMANHO")
	Local aLin      := {}
	Local cTrat     := ""
	Local cNova     := ""
	Local cObs      := ""
	Local nQtd      := 0
	Local nX        := 0

	If ZI1->(FieldPos("ZI1_XTRAT")) == 0
		Return 0
	EndIf
	If Select("Z20") == 0
		ChkFile("Z20")
	EndIf

	// Nova remessa em andamento: evento mais recente do IDCNAB e ultimo controle da Z20
	cQuery := "SELECT ZI1.R_E_C_N_O_ RECZI1, ZI1.ZI1_XTRAT XTRAT, "
	cQuery += "       NVL((SELECT MIN(N.R_E_C_N_O_) FROM " + RetSqlName("ZI1") + " N "
	cQuery += "             WHERE N.ZI1_NUMTIT = ZI1.ZI1_NUMTIT AND N.R_E_C_N_O_ > ZI1.R_E_C_N_O_ "
	cQuery += "               AND N.ZI1_XCODST <> '4' AND N.D_E_L_E_T_ = ' '), 0) RECNOV, "
	cQuery += "       NVL((SELECT MAX(Z20.R_E_C_N_O_) FROM " + RetSqlName("Z20") + " Z20 "
	cQuery += "             WHERE Z20.Z20_IDCNAB = SUBSTR(ZI1.ZI1_NUMTIT, 1, " + cValToChar(nTamIdZ) + ") "
	cQuery += "               AND Z20.Z20_IDCNAB <> ' ' AND Z20.D_E_L_E_T_ = ' '), 0) RECZ20 "
	cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
	cQuery += " WHERE ZI1.D_E_L_E_T_ = ' ' AND ZI1.ZI1_XTRAT IN ('A','C') "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		AAdd(aLin, {Val(cValToChar((cAliasQry)->RECZI1)), AllTrim((cAliasQry)->XTRAT), ;
			Val(cValToChar((cAliasQry)->RECNOV)), Val(cValToChar((cAliasQry)->RECZ20))})
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	For nX := 1 To Len(aLin)
		cNova := ""
		cObs  := ""
		If aLin[nX][3] > 0
			ZI1->(DbGoTo(aLin[nX][3]))
			cNova := "R"
			If AllTrim(ZI1->ZI1_XCODST) == "3"
				cObs := "Nova rejeição do banco (ocorrência " + AllTrim(ZI1->ZI1_OCORR) + " em " + DtoC(ZI1->ZI1_DTBX) + "): tratativa anterior encerrada"
			Else
				cObs := "Banco confirmou o novo envio (ocorrência " + AllTrim(ZI1->ZI1_OCORR) + " em " + DtoC(ZI1->ZI1_DTBX) + "): tratativa encerrada"
			EndIf
		ElseIf aLin[nX][2] == "A" .And. aLin[nX][4] > 0
			Z20->(DbGoTo(aLin[nX][4]))
			If AllTrim(Z20->Z20_STATUS) $ "3|4" .And. !Empty(Z20->Z20_ARQCNA)
				cNova := "C"
				cObs  := "Nova remessa enviada pelo CAOA68 em " + DtoC(Z20->Z20_DTGERA) + " (arquivo " + AllTrim(Z20->Z20_ARQCNA) + "): aguardando confirmação do banco"
			EndIf
		EndIf

		If !Empty(cNova)
			ZI1->(DbGoTo(aLin[nX][1]))
			cTrat := AllTrim(ZI1->ZI1_XTRAT)
			If cTrat == "A" .Or. cTrat == "C"
				RecLock("ZI1", .F.)
				ZI1->ZI1_XTRAT  := cNova
				ZI1->ZI1_STATUS := Left(cObs + " | " + AllTrim(ZI1->ZI1_STATUS), nTamSt)
				ZI1->(MsUnlock())
				nQtd++
			EndIf
		EndIf
	Next nX

	// RA gerado pela FEBA e excluido fora dela: volta a pendente de RA
	If lTemRA
		aLin   := {}
		cQuery := "SELECT ZI1.R_E_C_N_O_ RECZI1 FROM " + RetSqlName("ZI1") + " ZI1 "
		cQuery += " WHERE ZI1.D_E_L_E_T_ = ' ' AND ZI1.ZI1_XTRAT = 'R' AND ZI1.ZI1_IDRA <> ' ' "
		cQuery += "   AND NOT EXISTS (SELECT 1 FROM " + RetSqlName("SE1") + " RA "
		cQuery += "                    WHERE RA.D_E_L_E_T_ = ' ' "
		cQuery += "                      AND RA.E1_FILIAL  = SUBSTR(ZI1.ZI1_IDRA, 1, " + cValToChar(nF) + ") "
		cQuery += "                      AND RA.E1_PREFIXO = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nF + 1) + ", " + cValToChar(nP) + ") "
		cQuery += "                      AND RA.E1_NUM     = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nF + nP + 1) + ", " + cValToChar(nN) + ") "
		cQuery += "                      AND RA.E1_PARCELA = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nF + nP + nN + 1) + ", " + cValToChar(nC) + ") "
		cQuery += "                      AND RA.E1_TIPO    = SUBSTR(ZI1.ZI1_IDRA, " + cValToChar(nF + nP + nN + nC + 1) + ", " + cValToChar(nT) + ")) "
		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		While (cAliasQry)->(!EoF())
			AAdd(aLin, Val(cValToChar((cAliasQry)->RECZI1)))
			(cAliasQry)->(DbSkip())
		EndDo
		(cAliasQry)->(DbCloseArea())

		For nX := 1 To Len(aLin)
			ZI1->(DbGoTo(aLin[nX]))
			RecLock("ZI1", .F.)
			ZI1->ZI1_STATUS := Left("RA " + AllTrim(ZI1->ZI1_IDRA) + " não existe mais (excluído fora da FEBA): pendente de geração de RA | " + ;
				AllTrim(ZI1->ZI1_STATUS), nTamSt)
			ZI1->ZI1_XTRAT  := "G"
			ZI1->ZI1_IDRA   := Space(Len(ZI1->ZI1_IDRA))
			ZI1->(MsUnlock())
			nQtd++
		Next nX
	EndIf

	ZI1->(FWRestArea(aAreaZI1))

Return nQtd

/*/{Protheus.doc} fIgual
Chamado 001021 - compara o valor gravado com o novo (caractere sem os
brancos do tamanho do campo).
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   xAtual, Undefined, valor gravado
@param   xNovo , Undefined, valor novo
@return  Logical, .T. se iguais
/*/
Static Function fIgual(xAtual, xNovo)
	If ValType(xAtual) == "C" .And. ValType(xNovo) == "C"
		Return AllTrim(xAtual) == AllTrim(xNovo)
	EndIf
Return xAtual == xNovo

/*/{Protheus.doc} fQryArr
Chamado 001021 - executa a consulta e devolve as linhas em array.
@type    Static Function
@author  Wanderley M Silva
@since   01/12/2026
@param   cQuery, Character, consulta
@param   nCols , Numeric  , quantidade de colunas a devolver
@return  Array, {{col1, col2, ...}, ...}
/*/
Static Function fQryArr(cQuery, nCols)
	Local cAliasQry := GetNextAlias()
	Local aRet      := {}
	Local aLin      := {}
	Local nC        := 0

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		aLin := {}
		For nC := 1 To nCols
			aAdd(aLin, (cAliasQry)->(FieldGet(nC)))
		Next nC
		aAdd(aRet, aLin)
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet
