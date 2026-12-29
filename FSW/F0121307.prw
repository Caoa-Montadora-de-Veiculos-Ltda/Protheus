#Include "Protheus.ch"

/*
 * F0121307.prw - Chamado 001021 (ID213 FEBA / MIT044 GAP019) - 03/12/2026 - Wanderley M Silva
 * Exclusao dos titulos MEMO por decurso de prazo (regra do Eder, 03/12/2026):
 * - MEMO: E1_XCODRAZ = 'F' (qualquer prefixo ou tipo), com saldo.
 * - Prazo: E1_VENCREA + FS_C68PRZ dias <= data base.
 * - Banco: retorno do Bradesco (237) com a ocorrencia 10 e o motivo 16
 *   (baixa por decurso de prazo) para o IDCNAB do titulo (ZI1). Somente o
 *   Bradesco tem MEMO em cobranca (Eder, 03/12/2026).
 * - Sem impedimento: retira do bordero (U_C68CANCT) e exclui pela FINA040,
 *   mesma regra do C68DelDev (CAOA68) e do xCadZ07 para MEMO (FIN040 sem
 *   contabilizar, E1_LA limpo, E1_ORIGEM FINA040 na PVM como o FValidPVM do
 *   F040BLQ). O FA040DEL grava o log ZH1 (Monitor de Titulos Excluidos -
 *   U_TevsLog) com o historico "Decurso de prazo".
 * - Com impedimento (baixa, aprovacao no workflow, recebimento no retorno,
 *   sem o retorno 10/16, erro na exclusao): fica Pendente, com o motivo.
 * Nao baixa titulo, nao gera credito nem movimento bancario.
 * Nome na sequencia do ID213 (F01213nn); o Eder chamou o Schedule de
 * U_FEBADECUR.
 *
 * Funcoes: U_F0121307 (Schedule) e U_C68DECON (consulta "Titulos Excluidos
 * por Decurso de Prazo", botao da FEBA - xCADZI0).
 * 03/12/2026 - Onda 2 da V03: inicio e fim de cada execucao no controle de
 * execucao da FEBA (log ZH1, U_C68EXLOG - F0121308), para a linha "Ultima
 * execucao" do painel, inclusive sem candidatos.
 * 03/12/2026 - consulta: os excluidos vem da ocorrencia 10/16 da ZI1 marcada
 * pela exclusao (prazo, data e executor no texto) e do registro excluido da
 * SE1. A ZH1 do PRJ nao tem o ZH1_RECNO (ORA-00904 no teste do Eder).
 * 04/12/2026 - V04 do Eder (secao 5): a consulta mostra todos os titulos
 * vencidos ha FS_C68PRZ dias (nao so MEMO), com Razao Especial e Tipo de
 * Tratativa (Automatica = F; Manual = demais); filtro Prazo; exportacao
 * .xlsx. O Schedule continua excluindo somente E1_XCODRAZ = F com o 10/16.
 * 10/12/2026 - Ajuste 08 do Eder (critico): consulta e Schedule consideram
 * somente titulos que foram ao banco (Z20 com o arquivo de remessa gerado).
 * A exclusao automatica exige, cumulativamente: E1_XCODRAZ = F; saldo integral
 * sem baixa, compensacao ou outro movimento na SE5; titulo no bordero do ciclo
 * (E1_NUMBOR = Z20_BORD); IDCNAB do ciclo (E1_IDCNAB = Z20_IDCNAB); retorno
 * 10/16 do ciclo (ZI1_DTBX >= Z20_DTBORD); Z20 encerrada pelo retorno (6); e
 * prazo FS_C68PRZ atingido. A mesma avaliacao e refeita para o titulo
 * imediatamente antes da exclusao. Os demais ficam para analise manual.
 */

// Posicoes da linha de titulo (avaliacao e consulta)
// Chamado 001078 - 1 a 18 na mesma ordem das colunas da fHeadCon: o FWBrowse ordena o array pelo numero da coluna
#DEFINE C_STATUS  1
#DEFINE C_FILIAL  2
#DEFINE C_FILORI  3
#DEFINE C_PREFIX  4
#DEFINE C_NUM     5
#DEFINE C_PARCEL  6
#DEFINE C_TIPO    7
#DEFINE C_CLILOJ  8
#DEFINE C_NOME    9
#DEFINE C_VALOR  10
#DEFINE C_RAZAO  11   // Chamado 001021 - V04: razao especial (E1_XCODRAZ)
#DEFINE C_TPTRAT 12   // Chamado 001021 - V04: tipo de tratativa (Automatica = F; Manual = demais)
#DEFINE C_VENCRE 13
#DEFINE C_PRAZO  14
#DEFINE C_DTLIM  15
#DEFINE C_DTEXC  16
#DEFINE C_EXEC   17
#DEFINE C_MOTIVO 18
#DEFINE C_RECSE1 19
#DEFINE C_RECZI1 20
#DEFINE C_ELEG   21
#DEFINE C_TAM    21   // Chamado 001078 - tamanho da linha

/*/{Protheus.doc} F0121307
Schedule de exclusao dos titulos MEMO por decurso de prazo (ver cabecalho do
fonte). Executado pelo Schedule com {empresa, filial}; fora do Schedule (menu
ou formula) pede confirmacao e mostra o resultado.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aParam, Array, {empresa, filial} do Schedule
@return  Nil
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - Onda 2 da V03: inicio e fim no controle de execucao da FEBA (log ZH1).
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 08: exclusao somente com todas as condicoes do decurso (fAvalia), reavaliadas antes de excluir (fExclui).
/*/
User Function F0121307(aParam)
	Local lJob     := IsBlind() .Or. ( Type("cEmpAnt") <> "C" )
	Local cUserLoc := ""
	Local cSenhLoc := ""
	Local cEmpJob  := ""
	Local cFilIni  := ""
	Local cErro    := ""
	Local aCand    := {}
	Local nPrz     := 0
	Local nEleg    := 0
	Local nOk      := 0
	Local nErr     := 0
	Local nX       := 0

	Private nFebaPrz := 0	// prazo aplicado: o FA040DEL grava no historico do log ZH1
	Private cFebaLog := ""

	Default aParam := {"01", "2010022001"}

	// Mesmo preparo de ambiente do Schedule do CAOA68 (U_CAO68JB)
	If lJob
		cUserLoc := GetSrvProfString("FS_RPCUSER", "")
		cSenhLoc := GetSrvProfString("FS_RPCPASSWORD", "")
		RpcSetEnv(aParam[1], aParam[2], cUserLoc, cSenhLoc, "FIN")
	EndIf
	cEmpJob := cEmpAnt
	cFilIni := cFilAnt

	fLogDec("Início " + FWTimeStamp(2))

	If !LockByName("F0121307", .T., .F.)
		fLogDec("Execução anterior ainda em andamento: nada feito.")
		fExeLog("FIM", "Não iniciada em " + DtoC(Date()) + " " + Time() + ": execução anterior ainda em andamento.", 0)
		fFimDec(lJob)
		Return Nil
	EndIf
	// Chamado 001021 - controle de execucao da FEBA (linha "Ultima execucao")
	fExeLog("INICIO", "Início " + DtoC(Date()) + " " + Time() + IIf(lJob, " (Schedule)", " (manual, " + AllTrim(cUserName) + ")") + ".", 0)

	// GetMV somente depois do RpcSetEnv; sem prazo valido nao exclui (sem default silencioso)
	nPrz := fPrazo()
	If nPrz <= 0
		fLogDec("Parâmetro FS_C68PRZ ausente ou inválido: nenhum título excluído.")
	Else
		nFebaPrz := nPrz
		aCand    := fAvalia(nPrz, dDataBase, .F.)	// Chamado 001021 - V04: o Schedule so avalia MEMO (F)
		For nX := 1 To Len(aCand)
			If aCand[nX][C_ELEG]
				nEleg++
			EndIf
		Next nX
		// Chamado 001021 - Ajuste 08: elegivel = todas as condicoes do decurso
		fLogDec("Prazo " + cValToChar(nPrz) + " dias; " + cValToChar(Len(aCand)) + " título(s) MEMO remetido(s) ao banco com prazo atingido, " + ;
			cValToChar(nEleg) + " com todas as condições da exclusão automática.")

		If !lJob .And. nEleg > 0 .And. !MsgYesNo("Excluir " + cValToChar(nEleg) + " título(s) MEMO por decurso de prazo?", "U_F0121307")
			nEleg := 0
			fLogDec("Exclusão cancelada pelo usuário.")
		EndIf

		For nX := 1 To Len(aCand)
			If !aCand[nX][C_ELEG] .Or. nEleg == 0
				fLogDec("Pendente " + fChave(aCand[nX]) + ": " + aCand[nX][C_MOTIVO])
				Loop
			EndIf

			// Exclusao na filial de origem do titulo (mesma troca de ambiente do U_CAO68JB)
			If !(AllTrim(aCand[nX][C_FILORI]) == AllTrim(cFilAnt))
				If lJob
					RpcClearEnv()
					RpcSetEnv(cEmpJob, aCand[nX][C_FILORI], cUserLoc, cSenhLoc, "FIN")
				EndIf
				cFilAnt := aCand[nX][C_FILORI]
			EndIf

			cErro := ""
			If fExclui(aCand[nX], @cErro)
				nOk++
				fLogDec("Excluído " + fChave(aCand[nX]))
			Else
				nErr++
				fLogDec("Pendente " + fChave(aCand[nX]) + ": não excluído - " + cErro)
			EndIf
		Next nX

		If !lJob
			cFilAnt := cFilIni
		EndIf
	EndIf

	fLogDec("Fim " + FWTimeStamp(2) + " - excluídos: " + cValToChar(nOk) + "; falhas: " + cValToChar(nErr))
	fExeLog("FIM", "Fim " + DtoC(Date()) + " " + Time() + ": prazo " + cValToChar(nPrz) + " dia(s); " + cValToChar(Len(aCand)) + ;
		" título(s) com prazo atingido; " + cValToChar(nOk) + " excluído(s); " + cValToChar(nErr) + " falha(s)" + ;
		IIf(nPrz <= 0, " - FS_C68PRZ ausente ou inválido", "") + ".", nOk)
	UnLockByName("F0121307", .T., .F.)
	fFimDec(lJob)

Return Nil

/*/{Protheus.doc} C68DECON
Consulta "Titulos Excluidos por Decurso de Prazo" (botao da FEBA): Excluido
(ocorrencia 10/16 da ZI1 marcada pela exclusao + registro excluido da SE1) e
Pendente (titulo vencido ha FS_C68PRZ dias ainda na SE1, com o motivo), com
exportacao para o Excel. Somente consulta: nao exclui nada.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 5: todos os titulos vencidos (nao so MEMO), filtro Prazo (Todos ou o do SX6), Razao Especial e Tipo de Tratativa.
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 08: pendentes somente dos titulos remetidos ao banco (Z20 com remessa) - fAvalia.
/*/
User Function C68DECON()
	Local aPergBox := {}
	Local aRetBox  := {}
	Local aLin     := {}
	Local aFil     := {}
	Local dDe      := CtoD("")
	Local dAte     := CtoD("")
	Local nSt      := 1
	Local nOpPrz   := 1
	Local nPrz     := 0
	Local nX       := 0

	nPrz := fPrazo()

	// {1, descricao, inicial, picture, valid, F3, when, tamanho, obrigatorio} / {2, descricao, inicial, itens, tamanho, valid, obrigatorio}
	AAdd(aPergBox, {1, "Data de" , Date() - 90, "", "", "", ".T.", 50, .T.})
	AAdd(aPergBox, {1, "Data até", Date()     , "", "", "", ".T.", 50, .T.})
	// Chamado 001021 - V04: filtro Prazo (Todos ou o prazo vigente do SX6; excluidos guardam o prazo aplicado)
	AAdd(aPergBox, {2, "Prazo"   , 1, {"1=Todos", "2=" + cValToChar(nPrz) + " dias (FS_C68PRZ)"}, 80, "", .F.})
	AAdd(aPergBox, {2, "Status"  , 1, {"1=Todos", "2=Excluído", "3=Pendente"}, 60, "", .F.})

	If !ParamBox(aPergBox, "Controle de Títulos por Decurso de Prazo", @aRetBox)
		Return Nil
	EndIf

	dDe  := aRetBox[1]
	dAte := aRetBox[2]
	// Combo do ParamBox: posicao se nao alterado, texto "n=..." se alterado
	nOpPrz := IIf(ValType(aRetBox[3]) == "N", aRetBox[3], Val(Left(AllTrim(cValToChar(aRetBox[3])), 1)))
	nSt    := IIf(ValType(aRetBox[4]) == "N", aRetBox[4], Val(Left(AllTrim(cValToChar(aRetBox[4])), 1)))
	If dDe > dAte
		FWAlertWarning("A data inicial deve ser menor ou igual à final.", "FEBA")
		Return Nil
	EndIf

	MsAguarde({|| aLin := fMontaCon(dDe, dAte, nSt, nPrz)}, "Decurso de prazo", "Aguarde...")
	// Chamado 001021 - V04: filtro Prazo = o vigente
	If nOpPrz == 2
		For nX := 1 To Len(aLin)
			If aLin[nX][C_PRAZO] == nPrz
				AAdd(aFil, aLin[nX])
			EndIf
		Next nX
		aLin := aFil
	EndIf

	If nPrz <= 0 .And. nSt <> 2
		FWAlertWarning("Parâmetro FS_C68PRZ ausente ou inválido: os pendentes não podem ser calculados.", "FEBA")
	EndIf
	If Empty(aLin)
		FWAlertInfo("Nenhum título no período e status informados.", "FEBA")
		Return Nil
	EndIf

	fTelaCon(aLin, dDe, dAte)

Return Nil

/*/{Protheus.doc} fPrazo
Chamado 001021 - prazo do decurso em dias (FS_C68PRZ). Aceita o parametro
numerico ou caractere; sem parametro ou com valor invalido devolve 0 (o
F0121304 testava Type("FS_C68PRZ"), variavel de memoria, e ficava sempre em 45).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Numeric, dias (0 = invalido)
/*/
Static Function fPrazo()
	Local xPrz := SuperGetMV("FS_C68PRZ", .F., 0)

	If ValType(xPrz) == "C"
		xPrz := Val(xPrz)
	EndIf

Return IIf(ValType(xPrz) == "N" .And. xPrz > 0, Int(xPrz), 0)

/*/{Protheus.doc} fAvalia
Chamado 001021 - titulos remetidos ao banco (Z20 com o arquivo de remessa
gerado) com o prazo atingido (E1_VENCREA + prazo <= data de referencia) e a
situacao de cada um. Elegivel somente com todas as condicoes do decurso
(Ajuste 08); os demais ficam Pendente com o motivo (primeiro que se aplica).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nPrz  , Numeric, prazo em dias
@param   dRef  , Date   , data de referencia (data limite final)
@param   lTodos, Logical, .T. = consulta: todos os titulos (nao so MEMO); .F. = Schedule: so MEMO (F)
@param   dLimDe, Date   , data limite inicial (consulta; vazia = sem limite inicial)
@param   nRecSE1, Numeric, RECNO da SE1 (reavaliacao de um titulo antes da exclusao; 0 = todos)
@return  Array, linhas (posicoes C_*), em ordem de filial de origem
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 5: consulta geral (lTodos) com Razao Especial e Tipo de Tratativa; so F e elegivel a exclusao automatica; periodo da data limite no SQL.
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 08: somente titulos com remessa na Z20; elegivel so com F, saldo integral sem movimento na SE5, bordero e IDCNAB do ciclo, retorno 10/16 do ciclo, Z20 encerrada (6) e prazo atingido; reavaliacao por RECNO.
/*/
Static Function fAvalia(nPrz, dRef, lTodos, dLimDe, nRecSE1)
	Local aRet      := {}
	Local aLin      := {}
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local cMotivo   := ""
	Local nTamIdC   := GetSX3Cache("E1_IDCNAB", "X3_TAMANHO")
	Local nRecDec   := 0
	Local nQtdRec   := 0
	Local nQtdMov   := 0
	Local lEleg     := .F.
	Local lMemo     := .F.

	Default lTodos  := .F.
	Default dLimDe  := CtoD("")
	Default nRecSE1 := 0

	cQuery := "SELECT SE1.R_E_C_N_O_ RECSE1, SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, "
	cQuery += "       SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_NOMCLI, SE1.E1_VALOR, SE1.E1_SALDO, SE1.E1_BAIXA, SE1.E1_VENCREA, "
	cQuery += "       SE1.E1_XSTAPRO, SE1.E1_IDCNAB, SE1.E1_XCODRAZ, SE1.E1_NUMBOR, "
	// Chamado 001021 - Ajuste 08: ciclo bancario do titulo na Z20 (bordero, IDCNAB e status)
	cQuery += "       Z20.Z20_BORD, Z20.Z20_IDCNAB, Z20.Z20_STATUS, "
	// Retorno do Bradesco com a ocorrencia 10 e o motivo 16 (baixa por decurso) para o IDCNAB do titulo
	cQuery += "       (SELECT MAX(ZI1.R_E_C_N_O_) FROM " + RetSqlName("ZI1") + " ZI1 "
	cQuery += "         INNER JOIN " + RetSqlName("FI0") + " FI0 ON FI0.FI0_IDARQ = ZI1.ZI1_IDARQ AND FI0.FI0_BCO = '237' AND FI0.D_E_L_E_T_ = ' ' "
	cQuery += "         WHERE ZI1.D_E_L_E_T_ = ' ' AND SE1.E1_IDCNAB <> ' ' "
	cQuery += "           AND SUBSTR(ZI1.ZI1_NUMTIT, 1, " + cValToChar(nTamIdC) + ") = SE1.E1_IDCNAB "
	// Chamado 001021 - Ajuste 08: retorno do ciclo vigente (a partir da data do bordero da Z20)
	cQuery += "           AND ZI1.ZI1_DTBX >= Z20.Z20_DTBORD "
	cQuery += "           AND TRIM(ZI1.ZI1_OCORR) = '10' AND ZI1.ZI1_XCODST <> '4' "
	cQuery += "           AND '16' IN (SUBSTR(ZI1.ZI1_MOTBX, 1, 2), SUBSTR(ZI1.ZI1_MOTBX, 3, 2), SUBSTR(ZI1.ZI1_MOTBX, 5, 2), "
	cQuery += "                        SUBSTR(ZI1.ZI1_MOTBX, 7, 2), SUBSTR(ZI1.ZI1_MOTBX, 9, 2))) RECDEC, "
	// Recebimento informado pelo banco em outra ocorrencia ainda sem tratativa concluida
	cQuery += "       (SELECT COUNT(*) FROM " + RetSqlName("ZI1") + " Z2 "
	cQuery += "         WHERE Z2.D_E_L_E_T_ = ' ' AND SE1.E1_IDCNAB <> ' ' "
	cQuery += "           AND SUBSTR(Z2.ZI1_NUMTIT, 1, " + cValToChar(nTamIdC) + ") = SE1.E1_IDCNAB "
	cQuery += "           AND Z2.ZI1_VALREC > 0 AND Z2.ZI1_XCODST <> '4' AND TRIM(Z2.ZI1_OCORR) <> '10' "
	cQuery += "           AND TRIM(NVL(Z2.ZI1_XTRAT, ' ')) NOT IN ('R', 'D')) QTDREC, "
	// Chamado 001021 - Ajuste 08: baixa, compensacao ou outro movimento ativo do titulo na SE5 impede a exclusao
	cQuery += "       (SELECT COUNT(*) FROM " + RetSqlName("SE5") + " SE5 "
	cQuery += "         WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = SE1.E1_FILIAL "
	cQuery += "           AND SE5.E5_PREFIXO = SE1.E1_PREFIXO AND SE5.E5_NUMERO = SE1.E1_NUM "
	cQuery += "           AND SE5.E5_PARCELA = SE1.E1_PARCELA AND SE5.E5_TIPO = SE1.E1_TIPO "
	cQuery += "           AND SE5.E5_CLIFOR = SE1.E1_CLIENTE AND SE5.E5_LOJA = SE1.E1_LOJA "
	cQuery += "           AND SE5.E5_RECPAG = 'R' AND SE5.E5_SITUACA <> 'C' AND SE5.E5_TIPODOC <> 'ES') QTDMOV "
	cQuery += "  FROM " + RetSqlName("SE1") + " SE1 "
	// Chamado 001021 - Ajuste 08: somente titulos que foram ao banco (Z20 do titulo com o arquivo de remessa gerado)
	cQuery += " INNER JOIN " + RetSqlName("Z20") + " Z20 ON Z20.R_E_C_N_O_ = ( "
	cQuery += "       SELECT MAX(Z.R_E_C_N_O_) FROM " + RetSqlName("Z20") + " Z "
	cQuery += "        WHERE Z.D_E_L_E_T_ = ' ' AND Z.Z20_FILIAL = SE1.E1_FILIAL AND Z.Z20_PREFIX = SE1.E1_PREFIXO "
	cQuery += "          AND Z.Z20_TITULO = SE1.E1_NUM AND Z.Z20_PARCEL = SE1.E1_PARCELA AND Z.Z20_TIPO = SE1.E1_TIPO ) "
	cQuery += "   AND Z20.Z20_ARQCNA <> ' ' "
	cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' AND SE1.E1_SALDO > 0 "
	// Chamado 001021 - Ajuste 08: reavaliacao de um titulo imediatamente antes da exclusao
	If nRecSE1 > 0
		cQuery += "   AND SE1.R_E_C_N_O_ = " + cValToChar(nRecSE1) + " "
	EndIf
	// Chamado 001021 - V04: o Schedule so trata MEMO (F); a consulta mostra todos os vencidos
	If !lTodos
		cQuery += "   AND SE1.E1_XCODRAZ = 'F' "
	EndIf
	cQuery += "   AND SE1.E1_VENCREA <= '" + DtoS(dRef - nPrz) + "' "
	If !Empty(dLimDe)
		cQuery += "   AND SE1.E1_VENCREA >= '" + DtoS(dLimDe - nPrz) + "' "
	EndIf
	cQuery += " ORDER BY SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA "

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)

	While (cAliasQry)->(!EoF())
		// Agregacoes do MPSysOpenQuery podem voltar como caractere
		nRecDec := Val(cValToChar((cAliasQry)->RECDEC))
		nQtdRec := Val(cValToChar((cAliasQry)->QTDREC))
		nQtdMov := Val(cValToChar((cAliasQry)->QTDMOV))
		lEleg   := .F.
		lMemo   := AllTrim((cAliasQry)->E1_XCODRAZ) == "F"

		Do Case
			// Chamado 001021 - V04: somente F (MEMO confirmado) tem exclusao automatica
			Case !lMemo
				cMotivo := "Razão especial " + IIf(Empty((cAliasQry)->E1_XCODRAZ), "em branco", AllTrim((cAliasQry)->E1_XCODRAZ)) + ;
					" (não é MEMO F): sem exclusão automática; tratativa manual."
			Case Empty((cAliasQry)->E1_FILORIG)
				cMotivo := "Título sem filial de origem (E1_FILORIG)."
			// Chamado 001021 - Ajuste 08: saldo integral (saldo igual ao valor, sem baixa)
			Case !Empty((cAliasQry)->E1_BAIXA) .Or. (cAliasQry)->E1_SALDO <> (cAliasQry)->E1_VALOR
				cMotivo := "Título com baixa ou saldo parcial: não é excluído."
			// Chamado 001021 - Ajuste 08: pagamento, compensacao ou outro movimento na SE5
			Case nQtdMov > 0
				cMotivo := "Há baixa, compensação ou outro movimento financeiro do título (SE5): análise manual."
			Case AllTrim((cAliasQry)->E1_XSTAPRO) == "A"
				cMotivo := "Título aprovado no workflow: a exclusão exige usuário dos grupos COA_WFMSTR."
			Case nQtdRec > 0
				cMotivo := "Há recebimento informado pelo banco no retorno: conferir antes de excluir."
			// Chamado 001021 - Ajuste 08: titulo no bordero do ciclo bancario registrado na Z20
			Case Empty((cAliasQry)->E1_NUMBOR) .Or. !(AllTrim((cAliasQry)->E1_NUMBOR) == AllTrim((cAliasQry)->Z20_BORD))
				cMotivo := "Título fora do borderô do ciclo bancário (borderô do título " + IIf(Empty((cAliasQry)->E1_NUMBOR), "em branco", AllTrim((cAliasQry)->E1_NUMBOR)) + ;
					", Z20 " + AllTrim((cAliasQry)->Z20_BORD) + "): análise manual."
			Case Empty((cAliasQry)->E1_IDCNAB)
				cMotivo := "Título sem registro no banco (sem IDCNAB): não há retorno de baixa por decurso."
			// Chamado 001021 - Ajuste 08: IDCNAB do titulo igual ao da remessa do ciclo (Z20)
			Case !(AllTrim((cAliasQry)->E1_IDCNAB) == AllTrim((cAliasQry)->Z20_IDCNAB))
				cMotivo := "IDCNAB do título diferente do da remessa registrada na Z20: análise manual."
			Case nRecDec == 0
				cMotivo := "Aguardando o retorno do banco com a baixa por decurso (ocorrência 10, motivo 16) do ciclo vigente."
			// Chamado 001021 - Ajuste 08: Z20 encerrada pelo retorno do banco
			Case !(AllTrim((cAliasQry)->Z20_STATUS) == "6")
				cMotivo := "Retorno 10/16 recebido, mas a Z20 não está encerrada pelo banco (status " + AllTrim((cAliasQry)->Z20_STATUS) + "): análise manual."
			Otherwise
				cMotivo := "Todas as condições do decurso atendidas: excluído na próxima execução do Schedule."
				lEleg   := .T.
		EndCase

		aLin := Array(C_TAM)
		aLin[C_STATUS] := "Pendente"
		aLin[C_FILIAL] := AllTrim((cAliasQry)->E1_FILIAL)
		aLin[C_FILORI] := AllTrim((cAliasQry)->E1_FILORIG)
		aLin[C_PREFIX] := AllTrim((cAliasQry)->E1_PREFIXO)
		aLin[C_NUM]    := AllTrim((cAliasQry)->E1_NUM)
		aLin[C_PARCEL] := AllTrim((cAliasQry)->E1_PARCELA)
		aLin[C_TIPO]   := AllTrim((cAliasQry)->E1_TIPO)
		aLin[C_CLILOJ] := AllTrim((cAliasQry)->E1_CLIENTE) + "/" + AllTrim((cAliasQry)->E1_LOJA)
		aLin[C_NOME]   := AllTrim((cAliasQry)->E1_NOMCLI)
		aLin[C_VALOR]  := (cAliasQry)->E1_VALOR
		aLin[C_VENCRE] := StoD((cAliasQry)->E1_VENCREA)
		aLin[C_PRAZO]  := nPrz
		aLin[C_DTLIM]  := aLin[C_VENCRE] + nPrz
		aLin[C_DTEXC]  := CtoD("")
		aLin[C_EXEC]   := ""
		aLin[C_MOTIVO] := cMotivo
		aLin[C_RECSE1] := Val(cValToChar((cAliasQry)->RECSE1))
		aLin[C_RECZI1] := nRecDec
		aLin[C_ELEG]   := lEleg
		aLin[C_RAZAO]  := AllTrim((cAliasQry)->E1_XCODRAZ)
		aLin[C_TPTRAT] := IIf(lMemo, "Automática", "Manual")
		AAdd(aRet, aLin)

		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fExclui
Chamado 001021 - exclui o titulo MEMO (mesma regra do C68DelDev do CAOA68):
revalida, retira do bordero (U_C68CANCT), limpa os dados bancarios, exclui
pela FINA040 (FIN040 sem contabilizar, E1_LA limpo, como o xCadZ07) e marca
a ocorrencia 10/16 da ZI1 como tratada, com o ID Integracao do titulo
(ZI1_XINTEG). Qualquer falha desfaz tudo.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aLin , Array    , linha do titulo (fAvalia)
@param   cErro, Character, motivo da falha (referencia)
@return  Logical, .T. se excluiu
@history 10/12/2026; Wanderley M Silva; Chamado 001021 - Ajuste 08: reavalia todas as condicoes do decurso (fAvalia pelo RECNO) imediatamente antes da exclusao.
/*/
Static Function fExclui(aLin, cErro)
	Local aTitDel := {}
	Local aVarTmp := {}
	Local aErro   := {}
	Local aReval  := {}
	Local lOk     := .T.
	Local nX      := 0
	Local cInteg  := ""

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	If Select("SE1") == 0
		ChkFile("SE1")
	EndIf
	SE1->(DbGoTo(aLin[C_RECSE1]))

	// Revalida no momento da exclusao (pode ter mudado desde a selecao)
	If SE1->(Eof()) .Or. SE1->(Deleted()) .Or. SE1->E1_SALDO <= 0 .Or. !Empty(SE1->E1_BAIXA) .Or. ;
	   !(AllTrim(SE1->E1_XCODRAZ) == "F") .Or. AllTrim(SE1->E1_XSTAPRO) == "A"
		cErro := "título mudou desde a seleção (baixado, excluído, aprovado ou não é mais MEMO)."
		Return .F.
	EndIf

	// Chamado 001021 - Ajuste 08: todas as condicoes do decurso de novo, imediatamente antes da exclusao
	aReval := fAvalia(nFebaPrz, dDataBase, .F., CtoD(""), aLin[C_RECSE1])
	If Len(aReval) <> 1 .Or. !aReval[1][C_ELEG]
		cErro := "título não atende mais às condições do decurso" + IIf(Len(aReval) == 1, ": " + aReval[1][C_MOTIVO], ;
			" (fora do prazo, sem saldo ou sem remessa na Z20).")
		Return .F.
	EndIf
	aLin[C_RECZI1] := aReval[1][C_RECZI1]

	// ID Integracao do titulo, guardado na ZI1 depois da exclusao (rastreabilidade da origem)
	cInteg := SE1->E1_XINTEG

	// FIN040 sem contabilizar (mesma regra do xCadZ07 para MEMO); restaurada no fim
	Pergunte("FIN040", .F.)
	aVarTmp := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)	//Mostra Lanc Contab  ?	1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR02", 2)	//Contab.Tit.Provisor ?	1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR03", 2)	//Contabiliza on Line ?	1=Sim;2=Nao

	Begin Transaction
		If !Empty(SE1->E1_NUMBOR)
			If !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
				lOk   := .F.
				cErro := "FINA060 - retirada do borderô."
			EndIf
		EndIf

		If lOk
			// Mesma limpeza dos dados bancarios do C68DelDev (CAOA68, chamado 000913)
			RecLock("SE1", .F.)
				SE1->E1_PORTADO := PadR("", GetSX3Cache("E1_PORTADO", "X3_TAMANHO"))
				SE1->E1_AGEDEP  := PadR("", GetSX3Cache("E1_AGEDEP", "X3_TAMANHO"))
				SE1->E1_NUMBCO  := PadR("", GetSX3Cache("E1_NUMBCO", "X3_TAMANHO"))
				SE1->E1_NUMBOR  := PadR("", GetSX3Cache("E1_NUMBOR", "X3_TAMANHO"))
				SE1->E1_DATABOR := CtoD("")
				SE1->E1_MOVIMEN := CtoD("")
				SE1->E1_IDCNAB  := PadR("", GetSX3Cache("E1_IDCNAB", "X3_TAMANHO"))
				SE1->E1_LA      := PadR("", GetSX3Cache("E1_LA", "X3_TAMANHO"))
				// PVM nasce com E1_ORIGEM MATA460: mesma tecnica do FValidPVM (F040BLQ) para a FINA040 excluir
				If AllTrim(SE1->E1_PREFIXO) == "PVM"
					SE1->E1_ORIGEM := "FINA040"
				EndIf
			SE1->(MsUnlock())

			aTitDel := {}
			AAdd(aTitDel, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
			AAdd(aTitDel, {"E1_NUM"    , SE1->E1_NUM    , Nil})
			AAdd(aTitDel, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
			AAdd(aTitDel, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
			lMsErroAuto := .F.
			// A FINA040 recebe o array primeiro e a operacao depois (CAOA68, chamado 001023)
			MSExecAuto({|x, y| FinA040(x, y)}, aTitDel, 5)
			If lMsErroAuto
				lOk   := .F.
				aErro := GetAutoGRLog()
				cErro := "FINA040 - exclusão"
				For nX := 1 To Min(Len(aErro), 3)
					cErro += " | " + AllTrim(aErro[nX])
				Next nX
			EndIf
		EndIf

		// Qualquer falha desfaz a retirada do bordero e a limpeza
		If !lOk
			DisarmTransaction()
		EndIf
	End Transaction

	For nX := 1 To Len(aVarTmp)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nX, 2), aVarTmp[nX])
	Next nX

	// Ocorrencia 10/16 da ZI1: tratativa concluida (a FEBA mostra Regularizado)
	If lOk .And. aLin[C_RECZI1] > 0
		If Select("ZI1") == 0
			ChkFile("ZI1")
		EndIf
		ZI1->(DbGoTo(aLin[C_RECZI1]))
		If !ZI1->(Eof())
			RecLock("ZI1", .F.)
				If ZI1->(FieldPos("ZI1_XTRAT")) > 0
					ZI1->ZI1_XTRAT := "R"
				EndIf
				If ZI1->(FieldPos("ZI1_XINTEG")) > 0 .And. Empty(ZI1->ZI1_XINTEG)
					ZI1->ZI1_XINTEG := cInteg
				EndIf
				// Chamado 001021 - prazo, data e executor no texto: base da consulta dos excluidos (U_C68DECON)
				ZI1->ZI1_STATUS := Left("Título excluído por decurso de prazo (" + cValToChar(nFebaPrz) + " dias) em " + DtoC(dDataBase) + ;
					" por " + IIf(IsBlind(), "auto.job", AllTrim(cUserName)) + " (U_F0121307)", GetSX3Cache("ZI1_STATUS", "X3_TAMANHO"))
			ZI1->(MsUnlock())
		EndIf
	EndIf

Return lOk

/*/{Protheus.doc} fMontaCon
Chamado 001021 - linhas da consulta: Excluido (ocorrencia 10/16 da ZI1 marcada
pela exclusao do U_F0121307, com o prazo, a data e o executor no texto, e os
dados do registro excluido da SE1) e Pendente (fAvalia com a data limite no
periodo).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   dDe , Date   , data inicial (exclusao ou data limite)
@param   dAte, Date   , data final
@param   nSt , Numeric, 1 = todos; 2 = excluido; 3 = pendente
@param   nPrz, Numeric, prazo atual (FS_C68PRZ)
@return  Array, linhas (posicoes C_*)
@history 03/12/2026; Wanderley M Silva; Chamado 001021 - excluidos pela ZI1, sem o vinculo pelo ZH1_RECNO (campo inexistente na ZH1 do PRJ - ORA-00904).
/*/
Static Function fMontaCon(dDe, dAte, nSt, nPrz)
	Local aRet      := {}
	Local aPend     := {}
	Local aLin      := {}
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cHist     := ""
	Local cExec     := ""
	Local dExc      := CtoD("")
	Local nPos      := 0
	Local nX        := 0

	If nSt <> 3
		If Select("ZI1") == 0
			ChkFile("ZI1")
		EndIf
		// A exclusao do U_F0121307 marca a ocorrencia 10/16 da ZI1 (fExclui); o titulo excluido continua na
		// SE1 com D_E_L_E_T_ = '*' (o mais recente da chave, MEMO)
		cQuery := "SELECT ZI1.R_E_C_N_O_ RECZI1, "
		cQuery += "       SE1.E1_FILIAL, SE1.E1_FILORIG, SE1.E1_PREFIXO, SE1.E1_NUM, SE1.E1_PARCELA, SE1.E1_TIPO, "
		cQuery += "       SE1.E1_CLIENTE, SE1.E1_LOJA, SE1.E1_NOMCLI, SE1.E1_VALOR, SE1.E1_VENCREA, SE1.R_E_C_N_O_ RECSE1 "
		cQuery += "  FROM " + RetSqlName("ZI1") + " ZI1 "
		cQuery += " INNER JOIN " + RetSqlName("SE1") + " SE1 ON SE1.R_E_C_N_O_ = ( "
		cQuery += "       SELECT MAX(S.R_E_C_N_O_) FROM " + RetSqlName("SE1") + " S "
		cQuery += "        WHERE S.D_E_L_E_T_ = '*' AND S.E1_XCODRAZ = 'F' "
		cQuery += "          AND NVL(TRIM(S.E1_PREFIXO), ' ') = NVL(TRIM(ZI1.ZI1_PREFIX), ' ') "
		cQuery += "          AND NVL(TRIM(S.E1_NUM), ' ')     = NVL(TRIM(ZI1.ZI1_NUM), ' ') "
		cQuery += "          AND NVL(TRIM(S.E1_PARCELA), ' ') = NVL(TRIM(ZI1.ZI1_PARCEL), ' ') "
		cQuery += "          AND NVL(TRIM(S.E1_TIPO), ' ')    = NVL(TRIM(ZI1.ZI1_TPTIT), ' ') ) "
		cQuery += " WHERE ZI1.D_E_L_E_T_ = ' ' AND ZI1.ZI1_NUM <> ' ' "
		cQuery += "   AND ZI1.ZI1_STATUS LIKE '%(U_F0121307)%' "
		cQuery += " ORDER BY ZI1.R_E_C_N_O_ "

		cAliasQry := GetNextAlias()
		MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
		While (cAliasQry)->(!EoF())
			// Texto da fExclui: "... decurso de prazo (NN dias) em dd/mm/aaaa por <executor> (U_F0121307)"
			ZI1->(DbGoTo(Val(cValToChar((cAliasQry)->RECZI1))))
			cHist := IIf(ZI1->(Eof()), "", AllTrim(ZI1->ZI1_STATUS))
			nPos  := At(" em ", cHist)
			dExc  := IIf(nPos > 0, CtoD(SubStr(cHist, nPos + 4, 10)), CtoD(""))
			If !Empty(dExc) .And. dExc >= dDe .And. dExc <= dAte
				nPos  := At(" por ", cHist)
				cExec := IIf(nPos > 0, AllTrim(StrTran(SubStr(cHist, nPos + 5), "(U_F0121307)", "")), "")
				aLin := Array(C_TAM)
				aLin[C_STATUS] := "Excluído"
				aLin[C_FILIAL] := AllTrim((cAliasQry)->E1_FILIAL)
				aLin[C_FILORI] := AllTrim((cAliasQry)->E1_FILORIG)
				aLin[C_PREFIX] := AllTrim((cAliasQry)->E1_PREFIXO)
				aLin[C_NUM]    := AllTrim((cAliasQry)->E1_NUM)
				aLin[C_PARCEL] := AllTrim((cAliasQry)->E1_PARCELA)
				aLin[C_TIPO]   := AllTrim((cAliasQry)->E1_TIPO)
				aLin[C_CLILOJ] := AllTrim((cAliasQry)->E1_CLIENTE) + "/" + AllTrim((cAliasQry)->E1_LOJA)
				aLin[C_NOME]   := AllTrim((cAliasQry)->E1_NOMCLI)
				aLin[C_VALOR]  := (cAliasQry)->E1_VALOR
				aLin[C_VENCRE] := StoD((cAliasQry)->E1_VENCREA)
				// Prazo aplicado na exclusao: "(NN dias)" no texto
				nPos           := At("prazo (", cHist)
				aLin[C_PRAZO]  := IIf(nPos > 0, Val(SubStr(cHist, nPos + 7)), 0)
				aLin[C_DTLIM]  := aLin[C_VENCRE] + aLin[C_PRAZO]
				aLin[C_DTEXC]  := dExc
				aLin[C_EXEC]   := IIf(Empty(cExec) .Or. cExec == "auto.job", "auto.job (U_F0121307)", cExec)
				aLin[C_MOTIVO] := "Excluído pela rotina padrão após o retorno 10/16 do banco."
				aLin[C_RECSE1] := Val(cValToChar((cAliasQry)->RECSE1))
				aLin[C_RECZI1] := Val(cValToChar((cAliasQry)->RECZI1))
				aLin[C_ELEG]   := .F.
				aLin[C_RAZAO]  := "F"
				aLin[C_TPTRAT] := "Automática"
				AAdd(aRet, aLin)
			EndIf
			(cAliasQry)->(DbSkip())
		EndDo
		(cAliasQry)->(DbCloseArea())
	EndIf

	If nSt <> 2 .And. nPrz > 0
		aPend := fAvalia(nPrz, dAte, .T., dDe)	// Chamado 001021 - V04: todos os titulos vencidos
		For nX := 1 To Len(aPend)
			If aPend[nX][C_DTLIM] >= dDe .And. aPend[nX][C_DTLIM] <= dAte
				AAdd(aRet, aPend[nX])
			EndIf
		Next nX
	EndIf

Return aRet

/*/{Protheus.doc} fTelaCon
Chamado 001021 - tela da consulta: grid, totais (quantidade, excluidos,
pendentes e soma do valor nominal) e exportacao para o Excel.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aLin, Array, linhas da consulta
@param   dDe , Date , data inicial
@param   dAte, Date , data final
@return  Nil
/*/
Static Function fTelaCon(aLin, dDe, dAte)
	Local aCoors  := FwGetDialogSize()
	Local aHead   := fHeadCon()
	Local nExc    := 0
	Local nPen    := 0
	Local nVal    := 0
	Local nX      := 0
	Local oDlg
	Local oPnlTop
	Local oPnlGrd
	Local oBrw
	Local oColumn

	For nX := 1 To Len(aLin)
		If aLin[nX][C_STATUS] == "Excluído"
			nExc++
		Else
			nPen++
		EndIf
		nVal += aLin[nX][C_VALOR]
	Next nX

	oDlg := TDialog():New(aCoors[1], aCoors[2], aCoors[3] * 0.8, aCoors[4] * 0.9, "Controle de Títulos por Decurso de Prazo",,,,,,,,, .T.)

	oPnlTop := TPanel():New(0, 0, "", oDlg, , , , , , 0, 18, .F., .F.)
	oPnlTop:Align := CONTROL_ALIGN_TOP
	oPnlGrd := TPanel():New(0, 0, "", oDlg, , , , , , 0, 0, .F., .F.)
	oPnlGrd:Align := CONTROL_ALIGN_ALLCLIENT

	TSay():New(005, 004, {|| "Período " + DtoC(dDe) + " a " + DtoC(dAte) + "   |   Títulos: " + cValToChar(Len(aLin)) + ;
		"   Excluídos: " + cValToChar(nExc) + "   Pendentes: " + cValToChar(nPen) + ;
		"   Valor nominal: " + AllTrim(Transform(nVal, "@E 999,999,999.99"))}, oPnlTop,,,,,,.T.,,,420,08)
	TButton():New(003, 430, "Exportar Excel", oPnlTop, {|| fExpCon(aHead, aLin)}, 60, 11,,,.F.,.T.,.F.,,.F.,,,.F.)
	TButton():New(003, 494, "Fechar"        , oPnlTop, {|| oDlg:End()}           , 40, 11,,,.F.,.T.,.F.,,.F.,,,.F.)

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
		oColumn:SetData(fBlkCon(oBrw, aLin, aHead[nX][6]))
		oBrw:SetColumns({oColumn})
	Next nX

	oBrw:Activate()
	oDlg:Activate(,,,.T.)

Return Nil

/*/{Protheus.doc} fHeadCon
Chamado 001021 - colunas da consulta, na ordem da V03 (secao 8), com
Vencimento Real no lugar de Primeira Remessa (Eder, 03/12/2026).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Array, {titulo, tipo, tamanho, decimais, mascara, posicao}
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 5: Razao Especial e Tipo de Tratativa depois do Valor nominal.
@history 23/12/2026; Wanderley; Chamado 001078 - posicoes C_* na ordem das colunas: erro ao ordenar pelo titulo da coluna (FWBROWSE ORDERCOLUMN).
/*/
Static Function fHeadCon()
	Local aHead := {}

	AAdd(aHead, {"Status"          , "C", 10, 0, ""               , C_STATUS})
	AAdd(aHead, {"Filial"          , "C", 10, 0, ""               , C_FILIAL})
	AAdd(aHead, {"Filial Origem"   , "C", 10, 0, ""               , C_FILORI})
	AAdd(aHead, {"Prefixo"         , "C",  3, 0, ""               , C_PREFIX})
	AAdd(aHead, {"Número"          , "C",  9, 0, ""               , C_NUM})
	AAdd(aHead, {"Parcela"         , "C",  3, 0, ""               , C_PARCEL})
	AAdd(aHead, {"Tipo"            , "C",  3, 0, ""               , C_TIPO})
	AAdd(aHead, {"Cliente/Loja"    , "C", 15, 0, ""               , C_CLILOJ})
	AAdd(aHead, {"Nome Cliente"    , "C", 30, 0, ""               , C_NOME})
	AAdd(aHead, {"Valor nominal"   , "N", 14, 2, "@E 999,999,999.99", C_VALOR})
	AAdd(aHead, {"Razão Especial"  , "C",  3, 0, ""               , C_RAZAO})
	AAdd(aHead, {"Tipo de Tratativa", "C", 10, 0, ""              , C_TPTRAT})
	AAdd(aHead, {"Vencimento Real" , "D",  8, 0, ""               , C_VENCRE})
	AAdd(aHead, {"Prazo SX6 (dias)", "N",  4, 0, "@E 9999"        , C_PRAZO})
	AAdd(aHead, {"Data limite"     , "D",  8, 0, ""               , C_DTLIM})
	AAdd(aHead, {"Data exclusão"   , "D",  8, 0, ""               , C_DTEXC})
	AAdd(aHead, {"Executado por"   , "C", 25, 0, ""               , C_EXEC})
	AAdd(aHead, {"Motivo"          , "C", 80, 0, ""               , C_MOTIVO})

Return aHead

/*/{Protheus.doc} fBlkCon
Chamado 001021 - bloco de dado da coluna da consulta (posicao fixa por coluna).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   oBrw, Object , grid
@param   aLin, Array  , linhas
@param   nPos, Numeric, posicao na linha
@return  Block, bloco do SetData
/*/
Static Function fBlkCon(oBrw, aLin, nPos)
Return {|| IIf(oBrw:nAt >= 1 .And. oBrw:nAt <= Len(aLin), aLin[oBrw:nAt][nPos], "")}

/*/{Protheus.doc} fExpCon
Chamado 001021 - exporta para o Excel exatamente as linhas da consulta, nas
colunas da tela; codigos como texto (zeros a esquerda), valor numerico.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aHead, Array, colunas (fHeadCon)
@param   aLin , Array, linhas
@return  Nil
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04: .xlsx pela U_C68XLSX (F0121308); sem ela, o XML do Excel como antes.
/*/
Static Function fExpCon(aHead, aLin)
	Local cNome    := "Decurso"
	Local cArquivo := GetTempPath() + GetNextAlias() + ".xml"
	Local aRow     := {}
	Local aCab     := {}
	Local aTip     := {}
	Local aXls     := {}
	Local nTipo    := 0
	Local nX       := 0
	Local nY       := 0
	Local oFWMsExcel
	Local oExcel

	// Chamado 001021 - V04: Excel .xlsx real (mesma rotina das demais exportacoes da FEBA)
	If FindFunction("U_C68XLSX")
		AEval(aHead, {|x| AAdd(aCab, x[1]), AAdd(aTip, x[2])})
		For nY := 1 To Len(aLin)
			aRow := {}
			AEval(aHead, {|x| AAdd(aRow, aLin[nY][x[6]])})
			AAdd(aXls, aRow)
		Next nY
		U_C68XLSX(cNome, aCab, aTip, aXls)
		Return Nil
	EndIf

	oFWMsExcel := FWMSExcel():New()
	oFWMsExcel:AddworkSheet(cNome)
	oFWMsExcel:AddTable(cNome, cNome)
	For nX := 1 To Len(aHead)
		nTipo := IIf(aHead[nX][2] == "N", 2, 1)	//1 = Texto, 2 = Numerico
		oFWMsExcel:AddColumn(cNome, cNome, aHead[nX][1], nTipo, nTipo)
	Next nX
	For nY := 1 To Len(aLin)
		aRow := {}
		For nX := 1 To Len(aHead)
			AAdd(aRow, IIf(ValType(aLin[nY][aHead[nX][6]]) == "D", DtoC(aLin[nY][aHead[nX][6]]), aLin[nY][aHead[nX][6]]))
		Next nX
		oFWMsExcel:AddRow(cNome, cNome, aRow)
	Next nY
	oFWMsExcel:Activate()
	oFWMsExcel:GetXMLFile(cArquivo)

	If ApOleClient("MsExcel")
		oExcel := MsExcel():New()
		oExcel:WorkBooks:Open(cArquivo)
		oExcel:SetVisible(.T.)
		oExcel:Destroy()
		FreeObj(oExcel)
	Else
		FWAlertInfo("Excel não encontrado nesta estação. Arquivo gerado em: " + cArquivo, "FEBA")
	EndIf
	FreeObj(oFWMsExcel)

Return Nil

/*/{Protheus.doc} fChave
Chamado 001021 - chave do titulo para o log (filial origem/prefixo/numero/parcela/tipo).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aLin, Array, linha do titulo
@return  Character, chave
/*/
Static Function fChave(aLin)
Return aLin[C_FILORI] + " " + aLin[C_PREFIX] + "/" + aLin[C_NUM] + "/" + aLin[C_PARCEL] + "/" + aLin[C_TIPO]

/*/{Protheus.doc} fLogDec
Chamado 001021 - linha do log da execucao (console e texto do resultado).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cMsg, Character, mensagem
@return  Nil
/*/
Static Function fLogDec(cMsg)

	Conout("[F0121307] " + cMsg)
	cFebaLog += cMsg + CRLF

Return Nil

/*/{Protheus.doc} fExeLog
Chamado 001021 - controle de execucao da FEBA (U_C68EXLOG, F0121308): inicio e
fim do Schedule no log ZH1. Sem o F0121308 no RPO, nao faz nada.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cAcao, Character, INICIO ou FIM
@param   cHist, Character, detalhe
@param   nQtd , Numeric  , quantidade de titulos excluidos
@return  Nil
/*/
Static Function fExeLog(cAcao, cHist, nQtd)

	If FindFunction("U_C68EXLOG")
		U_C68EXLOG("F0121307", cAcao, cHist, nQtd, cFilAnt)
	EndIf

Return Nil

/*/{Protheus.doc} fFimDec
Chamado 001021 - fim da execucao: no Schedule fecha o ambiente; fora dele
mostra o resultado.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   lJob, Logical, .T. = Schedule
@return  Nil
/*/
Static Function fFimDec(lJob)
	Local oDlgTxt
	Local oFont

	If lJob
		RpcClearEnv()
		Return Nil
	EndIf

	oFont := TFont():New("Courier New", , -12)
	DEFINE MSDIALOG oDlgTxt FROM 000,000 TO 420,760 TITLE "Decurso de prazo - U_F0121307" PIXEL
		TMultiGet():New(005, 005, {|u| IIf(PCount() > 0, cFebaLog := u, cFebaLog)}, oDlgTxt, 370, 180, oFont,,,,, .T.,,,,,, .T.)
		TButton():New(190, 325, "Fechar", oDlgTxt, {|| oDlgTxt:End()}, 50, 12,,,, .T.)
	ACTIVATE MSDIALOG oDlgTxt CENTERED

Return Nil
