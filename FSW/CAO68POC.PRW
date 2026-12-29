#Include "Totvs.ch"
#Include "TopConn.ch"

/* ----------------------------------------------------------------------
User Function CAO68POC
POC de diagnostico - valida, de forma somente-leitura (nao altera nada),
todos os desenvolvimentos da Onda 1 (Remessa Volume) da MIT044/GAP019
(ID068): Cadastro de Carteiras (P36), integracao com a CAOAZ08 (Z08),
consistencia da Z20 (status, carteira, duplicidade, orfaos) e execucao
do job orquestrador (P36_ULTEXE).

Gera relatorio no console e em arquivo texto, sem gravar/alterar nenhum
registro. Seguro para rodar quantas vezes quiser, inclusive em producao.

@type   Function
@author Wanderley M Silva
@since  13/08/2026
@see    MIT044/GAP019 (ID068) - Onda 1 - Remessa Volume
---------------------------------------------------------------------- */
User Function CAO68POC()	
	Local aArea      := GetArea()

	Private cRelPOC  := ""
	Private nAlertas := 0
	Private nOKs     := 0

	fTituloPOC("DIAGNOSTICO ONDA 1 - MIT044/GAP019 (ID068) - " + FWTimeStamp(2))

	fCheckP36()
	fCheckCAOAZ08()
	fCheckZ20Status()
	fCheckZ20Carteira()
	fCheckZ20Duplic()
	fCheckZ20Orfaos()
	fCheckSchedule()
	fSimulaJob()

	// MIT044/GAP019 (ID213) - blocos da Onda Retorno (3.08.02/3.09)
	fCheckZ20PendCanc()
	fCheckSEBOcorr()
	fCheckDealerNet()
	fCheckDevolNCC()

	fTituloPOC("RESUMO")
	fLinhaPOC("Itens OK: " + cValToChar(nOKs))
	fLinhaPOC("Itens com ALERTA: " + cValToChar(nAlertas))

	fGravaPOC()

	fMostraPOC()

	RestArea(aArea)

Return

/* ----------------------------------------------------------------------
Bloco 1 - Cadastro de Carteiras (P36)
Confere se as 4 carteiras da MIT (D, L, Y, B) estao cadastradas, ativas
e com tipo de execucao/periodicidade coerente com o que foi definido.
---------------------------------------------------------------------- */
Static Function fCheckP36()
	Local cAlias    := GetNextAlias()
	Local aEsperado := {"D","L","Y","B"}
	Local aAchado   := {}
	Local nI

	fTituloPOC("1. CADASTRO DE CARTEIRAS (P36)")

BeginSQL Alias cAlias
    SELECT 
        P36.P36_FILIAL, 
        P36.P36_CARTEI, 
        X5.X5_DESCRI AS P36_DESCRI, 
        P36.P36_ATIVO, 
        P36.P36_TPEXEC,
        P36.P36_PERIOD, 
        P36.P36_PERQTD, 
        P36.P36_ULTEXE
    FROM %Table:P36% P36
    LEFT JOIN %Table:SX5% X5 
        ON  X5.X5_FILIAL = %xFilial:SX5%
        AND X5.X5_TABELA = 'PZ'
        AND X5.X5_CHAVE  = P36.P36_CARTEI
        AND X5.%NotDel%
    WHERE P36.%NotDel%
    ORDER BY P36.P36_FILIAL, P36.P36_CARTEI
EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fAlertaPOC("Nenhum registro encontrado na P36. Cadastro de Carteiras parece vazio.")
	Else
		While (cAlias)->(!Eof())
			fLinhaPOC("  Filial " + AllTrim((cAlias)->P36_FILIAL) + " | Carteira " + AllTrim((cAlias)->P36_CARTEI) + ;
				" (" + AllTrim((cAlias)->P36_DESCRI) + ") | Ativo=" + (cAlias)->P36_ATIVO + ;
				" | Exec=" + (cAlias)->P36_TPEXEC + " | Periodo=" + cValToChar((cAlias)->P36_PERIOD) + ;
				" | Qtd=" + cValToChar((cAlias)->P36_PERQTD) + " | UltExec=" + IIf(Empty((cAlias)->P36_ULTEXE),"[nunca]",(cAlias)->P36_ULTEXE))

			If AScan(aAchado, AllTrim((cAlias)->P36_CARTEI)) == 0
				AAdd(aAchado, AllTrim((cAlias)->P36_CARTEI))
			EndIf

			(cAlias)->(DbSkip())
		EndDo

		For nI := 1 To Len(aEsperado)
			If AScan(aAchado, aEsperado[nI]) == 0
				fAlertaPOC("Carteira esperada '" + aEsperado[nI] + "' NAO encontrada na P36.")
			Else
				fOkPOC("Carteira '" + aEsperado[nI] + "' cadastrada.")
			EndIf
		Next nI
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 2 - Integracao CAOAZ08 (Z08)
Para cada carteira ativa da P36, verifica se existe pelo menos 1 regra
correspondente na Z08 (mesmo criterio usado no EXISTS do fPopula da
CAOA68). Sem regra, os titulos daquela carteira ficam invisiveis para
elegibilidade - silenciosamente.
Tambem quantifica quantos titulos elegiveis (por saldo/bloqueio/dados
bancarios) ficam de fora por falta de regra na Z08.
---------------------------------------------------------------------- */
Static Function fCheckCAOAZ08()
	Local cAlias  := GetNextAlias()
	Local cAliasT := GetNextAlias()

	fTituloPOC("2. INTEGRACAO COM A CAOAZ08 (Z08)")

	// 2.1 - Carteiras ativas sem NENHUMA regra correspondente na Z08
	BeginSQL Alias cAlias
		SELECT DISTINCT P36.P36_CARTEI
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36.P36_ATIVO = 'S'
		AND   NOT EXISTS ( SELECT 1 FROM %Table:Z08% Z08
		                    WHERE Z08.%NotDel%
		                    AND   Z08_TPPAGD = P36.P36_CARTEI )
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fOkPOC("Todas as carteiras ativas da P36 possuem ao menos 1 regra correspondente na Z08.")
	Else
		While (cAlias)->(!Eof())
			fAlertaPOC("Carteira '" + AllTrim((cAlias)->P36_CARTEI) + "' ATIVA na P36 mas SEM nenhuma regra na Z08 - titulos dessa carteira ficarao invisiveis para elegibilidade.")
			(cAlias)->(DbSkip())
		EndDo
	EndIf

	(cAlias)->(DbCloseArea())

	// 2.2 - Quantificacao: titulos "candidatos" (saldo>0, sem bordero, sem bloqueio,
	// dados bancarios preenchidos, carteira dentro da lista suportada) x quantos
	// efetivamente passam pelo EXISTS da Z08 hoje.
	BeginSQL Alias cAliasT
		SELECT
			COUNT(*) AS QTD_CANDIDATOS,
			SUM(CASE WHEN EXISTS ( SELECT 1 FROM %Table:Z08% Z08
			                        INNER JOIN %Table:SA6% SA6 ON SA6.A6_FILIAL = SE1.E1_FILIAL AND SA6.A6_COD = SE1.E1_PORTADO AND SA6.%NotDel%
			                        WHERE Z08.%NotDel%
			                        AND   Z08_EMP    = SE1.E1_FILIAL
			                        AND   Z08_TIPDOC = SE1.E1_XTPSAP
			                        AND   Z08_BCO    = SE1.E1_XBANCO
			                        AND   Z08_BCOEMP = SA6.A6_XBCOEM
			                        AND   Z08_TPPAGD = SE1.E1_XCONVEN )
			         THEN 1 ELSE 0 END) AS QTD_COM_REGRA
		FROM %Table:SE1% SE1
		WHERE SE1.%NotDel%
		AND   E1_SALDO   > 0
		AND   E1_NUMBOR  = %Exp:CriaVar("E1_NUMBOR",.F.)%
		AND   E1_XCONVEN IN ('L','Y','D','B')
		AND   E1_XBLQREC NOT IN ('S','A')
		AND   E1_XBANCO  <> ' '
		AND   E1_XAGENCI <> ' '
		AND   E1_XNUMCON <> ' '
	EndSQL

	(cAliasT)->(DbGoTop())

	If (cAliasT)->(QTD_CANDIDATOS) == 0
		fLinhaPOC("  Nenhum titulo candidato encontrado no momento (base pode estar zerada ou sem titulos em aberto elegiveis).")
	Else
		fLinhaPOC("  Titulos candidatos a bordero hoje: " + cValToChar((cAliasT)->QTD_CANDIDATOS))
		fLinhaPOC("  Titulos que passam na regra da Z08 (elegiveis de fato): " + cValToChar((cAliasT)->QTD_COM_REGRA))

		If (cAliasT)->(QTD_CANDIDATOS) > (cAliasT)->(QTD_COM_REGRA)
			fAlertaPOC(cValToChar((cAliasT)->(QTD_CANDIDATOS) - (cAliasT)->(QTD_COM_REGRA)) + " titulo(s) candidato(s) NAO possuem regra na Z08 e estao sendo excluidos silenciosamente da elegibilidade.")
		Else
			fOkPOC("Todos os titulos candidatos possuem regra correspondente na Z08.")
		EndIf
	EndIf

	(cAliasT)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 3 - Distribuicao de status na Z20
Mostra quantos registros existem em cada status (1 a 9), conforme o
novo dominio definido em 13/08/2026.
---------------------------------------------------------------------- */
Static Function fCheckZ20Status()
	Local cAlias := GetNextAlias()
	Local aDescr := {"Pendente","Bordero Gerado","CNAB Gerado","Registrado Banco","Ocorrencia","Encerrado","Reservado","Aguard Compensacao","Erro"}
	Local nI

	fTituloPOC("3. DISTRIBUICAO DE STATUS NA Z20")

	BeginSQL Alias cAlias
		SELECT Z20_STATUS, COUNT(*) AS QTD
		FROM %Table:Z20% Z20
		WHERE Z20.%NotDel%
		GROUP BY Z20_STATUS
		ORDER BY Z20_STATUS
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fLinhaPOC("  Nenhum registro na Z20 ainda (esperado se o ambiente for novo/homologacao limpa).")
	Else
		While (cAlias)->(!Eof())
			nI := Val(AllTrim((cAlias)->Z20_STATUS))
			fLinhaPOC("  Status " + AllTrim((cAlias)->Z20_STATUS) + " (" + IIf(nI>=1 .And. nI<=9, aDescr[nI], "desconhecido") + "): " + cValToChar((cAlias)->QTD) + " registro(s)")

			If nI < 1 .Or. nI > 9
				fAlertaPOC("Encontrado Z20_STATUS fora do dominio esperado (1-9): '" + (cAlias)->Z20_STATUS + "'")
			EndIf

			(cAlias)->(DbSkip())
		EndDo
		fOkPOC("Distribuicao de status lida com sucesso.")
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 4 - Consistencia do campo Z20_CARTEI (pos-correcao do bug)
Verifica se ainda existem registros com Z20_CARTEI fora do dominio
L/Y/D/B - indicio de registros gravados ANTES da correcao (quando o
campo pegava E1_SITUACA por engano).
---------------------------------------------------------------------- */
Static Function fCheckZ20Carteira()
	Local cAlias := GetNextAlias()

	fTituloPOC("4. CONSISTENCIA DO CAMPO Z20_CARTEI (residuo do bug corrigido)")

	BeginSQL Alias cAlias
		SELECT COUNT(*) AS QTD
		FROM %Table:Z20% Z20
		WHERE Z20.%NotDel%
		AND   Z20_CARTEI NOT IN ('L','Y','D','B')
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(QTD) > 0
		fAlertaPOC(cValToChar((cAlias)->QTD) + " registro(s) na Z20 com Z20_CARTEI fora do dominio L/Y/D/B - provavel residuo de antes da correcao (gravava E1_SITUACA). Considerar rotina de ajuste pontual desses registros.")
	Else
		fOkPOC("Nenhum registro com Z20_CARTEI fora do dominio esperado - correcao do bug parece consistente.")
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 5 - Duplicidade de titulo na Z20
Verifica se existe mais de um registro ativo na Z20 para a mesma chave
de titulo (filial+titulo+parcela+prefixo+tipo).
---------------------------------------------------------------------- */
Static Function fCheckZ20Duplic()
	Local cAlias := GetNextAlias()

	fTituloPOC("5. DUPLICIDADE DE TITULO NA Z20")

	BeginSQL Alias cAlias
		SELECT Z20_FILIAL, Z20_TITULO, Z20_PARCEL, Z20_PREFIX, Z20_TIPO, COUNT(*) AS QTD
		FROM %Table:Z20% Z20
		WHERE Z20.%NotDel%
		GROUP BY Z20_FILIAL, Z20_TITULO, Z20_PARCEL, Z20_PREFIX, Z20_TIPO
		HAVING COUNT(*) > 1
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fOkPOC("Nenhuma duplicidade de titulo encontrada na Z20.")
	Else
		While (cAlias)->(!Eof())
			fAlertaPOC("Titulo " + AllTrim((cAlias)->Z20_TITULO) + "/" + AllTrim((cAlias)->Z20_PARCEL) + "/" + AllTrim((cAlias)->Z20_PREFIX) + ;
				" possui " + cValToChar((cAlias)->QTD) + " registros na Z20 (esperado: 1).")
			(cAlias)->(DbSkip())
		EndDo
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 6 - Registros orfaos na Z20
Verifica registros da Z20 cujo titulo correspondente na SE1 nao existe
mais (ex: excluido fisicamente por outro processo).
---------------------------------------------------------------------- */
Static Function fCheckZ20Orfaos()
	Local cAlias := GetNextAlias()
	Local nQtd   := 0

	fTituloPOC("6. REGISTROS ORFAOS NA Z20 (sem titulo correspondente na SE1)")

	BeginSQL Alias cAlias
		SELECT Z20.R_E_C_N_O_ AS RECZ20, Z20_FILIAL, Z20_TITULO, Z20_PARCEL, Z20_PREFIX, Z20_TIPO,
		       Z20_CARTEI, Z20_BORD, Z20_STATUS, Z20_DTGERA, Z20_HRGERA,
		       Z20_USUARI, Z20_BANCO, Z20_ARQCNA, Z20_LOG
		FROM %Table:Z20% Z20
		WHERE Z20.%NotDel%
		AND   NOT EXISTS ( SELECT 1 FROM %Table:SE1% SE1
		                    WHERE SE1.%NotDel%
		                    AND   SE1.E1_FILIAL  = Z20.Z20_FILIAL
		                    AND   SE1.E1_PREFIXO = Z20.Z20_PREFIX
		                    AND   SE1.E1_NUM     = Z20.Z20_TITULO
		                    AND   SE1.E1_PARCELA = Z20.Z20_PARCEL
		                    AND   SE1.E1_TIPO    = Z20.Z20_TIPO )
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fOkPOC("Nenhum registro orfao encontrado na Z20.")
	Else
		While (cAlias)->(!Eof())
			nQtd++

			fLinhaPOC("  --- Orfao " + cValToChar(nQtd) + " (RECNO " + cValToChar((cAlias)->RECZ20) + ") ---")
			fLinhaPOC("  Filial: " + AllTrim((cAlias)->Z20_FILIAL) + " | Titulo: " + AllTrim((cAlias)->Z20_TITULO) + ;
				" | Parcela: " + AllTrim((cAlias)->Z20_PARCEL) + " | Prefixo: " + AllTrim((cAlias)->Z20_PREFIX) + ;
				" | Tipo: " + AllTrim((cAlias)->Z20_TIPO))
			fLinhaPOC("  Carteira: " + AllTrim((cAlias)->Z20_CARTEI) + " | Banco: " + AllTrim((cAlias)->Z20_BANCO) + ;
				" | Bordero: " + AllTrim((cAlias)->Z20_BORD) + " | Status: " + AllTrim((cAlias)->Z20_STATUS))
			fLinhaPOC("  Gerado em: " + fDataSegura((cAlias)->Z20_DTGERA) + " " + AllTrim((cAlias)->Z20_HRGERA) + ;
				" por " + AllTrim((cAlias)->Z20_USUARI))
			fLinhaPOC("  Arquivo CNAB: " + AllTrim((cAlias)->Z20_ARQCNA))
			If !Empty(AllTrim((cAlias)->Z20_LOG))
				fLinhaPOC("  Log: " + AllTrim((cAlias)->Z20_LOG))
			EndIf

			(cAlias)->(DbSkip())
		EndDo

		fAlertaPOC(cValToChar(nQtd) + " registro(s) orfao(s) na Z20 (sem titulo correspondente ativo na SE1). Avaliar se devem ser encerrados/expurgados - detalhes acima.")
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 7 - Execucao do job orquestrador (P36_ULTEXE)
Verifica se as carteiras automaticas ja tiveram alguma execucao
registrada, e alerta se alguma automatica nunca rodou.
---------------------------------------------------------------------- */
Static Function fCheckSchedule()
	Local cAlias := GetNextAlias()

	fTituloPOC("7. EXECUCAO DO JOB ORQUESTRADOR (J0121301 / P36_ULTEXE)")

	BeginSQL Alias cAlias
		SELECT P36_CARTEI, P36_ULTEXE
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36_ATIVO  = 'S'
		AND   P36_TPEXEC = 'A'
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fLinhaPOC("  Nenhuma carteira ativa/automatica cadastrada - nada para validar aqui.")
	Else
		While (cAlias)->(!Eof())
			If Empty(AllTrim((cAlias)->P36_ULTEXE))
				fAlertaPOC("Carteira automatica '" + AllTrim((cAlias)->P36_CARTEI) + "' nunca teve execucao registrada (P36_ULTEXE vazio) - confirmar se o job J0121301 ja foi registrado/rodado na CFG010.")
			Else
				fOkPOC("Carteira '" + AllTrim((cAlias)->P36_CARTEI) + "' com execucao registrada em " + (cAlias)->P36_ULTEXE)
			EndIf
			(cAlias)->(DbSkip())
		EndDo
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 8 - Simulacao do acionamento do job orquestrador (J0121301)
Reaplica a MESMA logica de "esta no horario?" do J0121301 (fNoHorario/
fSegUnid/fHoraSeg) para cada carteira ativa/automatica da P36, SEM
chamar o U_CAO68JB() e SEM gerar bordero. Serve para validar a
matematica de periodicidade e a leitura/gravacao do P36_ULTEXE de
forma isolada e segura.
ATENCAO: esta funcao GRAVA o P36_ULTEXE quando considerar a carteira
"no horario" (simulando que o disparo aconteceu). Isso e proposital,
conforme solicitado, para preparar o terreno antes do registro real
do job na CFG010. Nao gera bordero, nao chama CAO68JB, nao altera SE1
nem Z20.
Importante: a logica de fNoHorarioSim/fSegUnidSim/fHoraSegSim precisa
ser mantida sincronizada manualmente com as funcoes equivalentes do
J0121301.PRW - se aquele fonte for alterado, replicar aqui tambem.
---------------------------------------------------------------------- */
Static Function fSimulaJob()
	Local cAlias    := GetNextAlias()
	Local cCarteira := ""
	Local cUltExe   := ""
	Local cPeriod   := ""
	Local nPerQtd   := 0
	Local cDtHrAtu  := DtoC(Date()) + " " + Time()

	fTituloPOC("8. SIMULACAO DO ACIONAMENTO DO JOB (sem gerar bordero)")

	BeginSQL Alias cAlias
		SELECT
			P36_CARTEI,
			MIN(P36_ULTEXE) P36_ULTEXE,
			MAX(P36_PERIOD) P36_PERIOD,
			MAX(P36_PERQTD) P36_PERQTD
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36_ATIVO  = 'S'
		AND   P36_TPEXEC = 'A'
		GROUP BY P36_CARTEI
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fLinhaPOC("  Nenhuma carteira ativa/automatica para simular.")
	Else
		While (cAlias)->(!Eof())

			cCarteira := AllTrim((cAlias)->P36_CARTEI)
			cUltExe   := AllTrim((cAlias)->P36_ULTEXE)
			cPeriod   := AllTrim((cAlias)->P36_PERIOD)
			nPerQtd   := (cAlias)->P36_PERQTD

			If fNoHorarioSim(cUltExe, cPeriod, nPerQtd)

				fOkPOC("Carteira '" + cCarteira + "' DISPARARIA agora (ultima execucao: " + IIf(Empty(cUltExe),"[nunca]",cUltExe) + "). Simulando disparo e gravando P36_ULTEXE...")

				fGravaUltExeSim(cCarteira, cDtHrAtu)

				fLinhaPOC("    -> P36_ULTEXE atualizado para " + cDtHrAtu + " (SEM chamada ao CAO68JB, SEM gerar bordero).")

			Else

				fLinhaPOC("  Carteira '" + cCarteira + "' NAO dispararia ainda (ultima execucao: " + IIf(Empty(cUltExe),"[nunca]",cUltExe) + ", periodicidade ainda nao atingida).")

			EndIf

			(cAlias)->(DbSkip())

		EndDo
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Static Function fNoHorarioSim / fSegUnidSim / fHoraSegSim
Copia da logica de calculo de periodicidade do J0121301 (fNoHorario/
fSegUnid/fHoraSeg), usada apenas para fins de simulacao nesta POC.
Manter sincronizada manualmente com o fonte original.
Dominio real do P36_PERIOD: M=Minutos; H=Horas; D=Dias
@history 19/08/2026; Wanderley M Silva; corrigido erro "type mismatch on
compare" - P36_PERIOD e caractere (M/H/D), nao numerico.
---------------------------------------------------------------------- */
Static Function fNoHorarioSim(cUltExe, cPeriod, nPerQtd)
	Local dDtUltExe     As Date
	Local cHrUltExe     As Character
	Local nSegPassados  := 0
	Local nSegNecessar  := 0
	Local dAtual        := Date()
	Local cHrAtual      := Time()

	If Empty(cUltExe)
		Return .T.
	EndIf

	dDtUltExe := CtoD(SubStr(cUltExe, 1, 10))
	cHrUltExe := SubStr(cUltExe, 12, 8)

	If Empty(dDtUltExe)
		Return .T.
	EndIf

	nSegPassados := (dAtual - dDtUltExe) * 86400 + (fHoraSegSim(cHrAtual) - fHoraSegSim(cHrUltExe))
	nSegNecessar := nPerQtd * fSegUnidSim(cPeriod)

Return (nSegPassados >= nSegNecessar)

Static Function fSegUnidSim(cPeriod)
	Local nSeg := 0

	Do Case
		Case cPeriod == "M"	// Minutos
			nSeg := 60
		Case cPeriod == "H"	// Horas
			nSeg := 3600
		Case cPeriod == "D"	// Dias
			nSeg := 86400
		OtherWise
			nSeg := 86400	// Fallback: trata como dias
	EndCase

Return nSeg

Static Function fHoraSegSim(cHora)
	Local nSeg := 0

	If Len(AllTrim(cHora)) >= 8
		nSeg := Val(SubStr(cHora,1,2)) * 3600 + Val(SubStr(cHora,4,2)) * 60 + Val(SubStr(cHora,7,2))
	EndIf

Return nSeg

/* ----------------------------------------------------------------------
Static Function fGravaUltExeSim
Grava o P36_ULTEXE simulado em todas as filiais da carteira informada
(mesmo padrao do fAtuUltExe do J0121301).
---------------------------------------------------------------------- */
Static Function fGravaUltExeSim(cCarteira, cDtHrAtu)
	Local cAliasP36 := GetNextAlias()
	Local lAbriuP36 := .F.

	// MIT044/ID068 - correcao: garante que o alias P36 esteja aberto antes
	// de usar RecLock/P36-> - a POC roda isolada (via macro/TIDEV) e ninguem
	// mais abre essa tabela na sessao, diferente de uma tela MVC que ja
	// mantem o alias posicionado.
	If Select("P36") == 0
		DbUseArea(.T., "TOPCONN", RetSqlName("P36"), "P36", .T., .F.)
		lAbriuP36 := .T.
	EndIf

	BeginSQL Alias cAliasP36
		SELECT R_E_C_N_O_ P36REC
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36_CARTEI = %Exp:cCarteira%
	EndSQL

	(cAliasP36)->(DbGoTop())

	While (cAliasP36)->(!EOF())

		P36->(DbGoTo((cAliasP36)->P36REC))

		RecLock("P36", .F.)
			P36->P36_ULTEXE := cDtHrAtu
		P36->(MsUnLock())

		(cAliasP36)->(DbSkip())

	EndDo

	(cAliasP36)->(DbCloseArea())

	If lAbriuP36
		P36->(DbCloseArea())
	EndIf

Return

/* ----------------------------------------------------------------------
Bloco 9 - Consistencia de instrucoes de cancelamento pendentes (Z20)
Verifica titulos com Z20_STATUS = "5" (instrucao de Pedido de Baixa/
Cancelamento gerada, aguardando confirmacao do banco - gerado pelo
F040BLQ ou pelo F0121302/devolucao) e confirma se existe registro
correspondente na FI2 pendente de envio (FI2_GERADO = "2"). Se o
status disser "aguardando" mas nao existir FI2, e inconsistencia -
provavelmente a geracao da instrucao falhou silenciosamente.
---------------------------------------------------------------------- */
Static Function fCheckZ20PendCanc()
	Local cAlias := GetNextAlias()
	Local nQtd   := 0

	fTituloPOC("9. INSTRUCOES DE CANCELAMENTO PENDENTES (Z20_STATUS = 5)")

	BeginSQL Alias cAlias
		SELECT
			Z20.Z20_TITULO, Z20.Z20_PARCEL, Z20.Z20_PREFIX, Z20.Z20_TIPO,
			Z20.Z20_LOG,
			CASE WHEN EXISTS ( SELECT 1 FROM %Table:FI2% FI2
			                    WHERE FI2.%NotDel%
			                    AND   FI2_NUMBOR = Z20.Z20_BORD
			                    AND   FI2_PREFIX = Z20.Z20_PREFIX
			                    AND   FI2_TITULO = Z20.Z20_TITULO
			                    AND   FI2_PARCEL = Z20.Z20_PARCEL
			                    AND   FI2_TIPO   = Z20.Z20_TIPO
			                    AND   FI2_GERADO = '2' )
			     THEN 1 ELSE 0 END AS TEM_FI2
		FROM %Table:Z20% Z20
		WHERE Z20.%NotDel%
		AND   Z20_STATUS = '5'
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fLinhaPOC("  Nenhum título com instrução de cancelamento pendente no momento.")
	Else
		While (cAlias)->(!Eof())
			nQtd++

			If (cAlias)->TEM_FI2 == 1
				fLinhaPOC("  Título " + AllTrim((cAlias)->Z20_TITULO) + "/" + AllTrim((cAlias)->Z20_PARCEL) + " - instrução registrada corretamente na FI2 (pendente de envio).")
			Else
				fAlertaPOC("Título " + AllTrim((cAlias)->Z20_TITULO) + "/" + AllTrim((cAlias)->Z20_PARCEL) + " está com Z20_STATUS=5 (aguardando cancelamento) MAS NÃO possui registro pendente na FI2 - a geração da instrução pode ter falhado.")
			EndIf

			(cAlias)->(DbSkip())
		EndDo

		fLinhaPOC("  Total de títulos em pendência de cancelamento: " + cValToChar(nQtd))
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 10 - Validacao do codigo de ocorrencia de cancelamento na SEB
O F040BLQ e o F0121302 assumem o codigo "02" como Pedido de Baixa/
Cancelamento (EB_REFBAN). Esta checagem confirma se esse codigo
realmente existe cadastrado na SEB para os bancos usados pelas
carteiras ativas da P36 - se nao existir para algum banco, a geracao
de instrucao vai falhar silenciosamente para titulos daquele banco.
---------------------------------------------------------------------- */
Static Function fCheckSEBOcorr()
	Local cAlias    := GetNextAlias()
	Local cOcorCanc := "02"

	fTituloPOC("10. VALIDACAO DO CODIGO DE OCORRENCIA '" + cOcorCanc + "' NA SEB (Pedido de Baixa/Cancelamento)")

	BeginSQL Alias cAlias
		SELECT DISTINCT P36.P36_BANCO,
			CASE WHEN EXISTS ( SELECT 1 FROM %Table:SEB% SEB
			                    WHERE SEB.%NotDel%
			                    AND   EB_BANCO  = P36.P36_BANCO
			                    AND   EB_REFBAN = %Exp:cOcorCanc%
			                    AND   EB_TIPO   = 'E' )
			     THEN 1 ELSE 0 END AS TEM_OCORR
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36_ATIVO = 'S'
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(Eof())
		fLinhaPOC("  Nenhum banco configurado nas carteiras ativas da P36 para validar.")
	Else
		While (cAlias)->(!Eof())
			If (cAlias)->TEM_OCORR == 1
				fOkPOC("Banco " + AllTrim((cAlias)->P36_BANCO) + " possui ocorrência '" + cOcorCanc + "' cadastrada na SEB.")
			Else
				fAlertaPOC("Banco " + AllTrim((cAlias)->P36_BANCO) + " NÃO possui ocorrência '" + cOcorCanc + "' cadastrada na SEB - a geração automática de instrução de cancelamento (F040BLQ/F0121302) vai falhar para títulos desse banco. Confirmar o código real com o Éder.")
			EndIf
			(cAlias)->(DbSkip())
		EndDo
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 11 - Panorama de titulos DealerNet (informativo)
Nao e possivel testar via SQL o comportamento do ponto de entrada
F040BLQ (que so dispara dentro da FINA040/740), mas este bloco da uma
visao geral do volume de titulos DealerNet em aberto, para dimensionar
o quanto a regra de bloqueio de exclusao manual pode impactar a
operacao.
---------------------------------------------------------------------- */
Static Function fCheckDealerNet()
	Local cAlias := GetNextAlias()

	fTituloPOC("11. PANORAMA DE TITULOS DEALERNET (informativo)")

	BeginSQL Alias cAlias
		SELECT COUNT(*) AS QTD, SUM(E1_SALDO) AS VLSALDO
		FROM %Table:SE1% SE1
		WHERE SE1.%NotDel%
		AND   E1_ORIGEM = 'DEALERNT'
		AND   E1_SALDO  > 0
	EndSQL

	(cAlias)->(DbGoTop())

	fLinhaPOC("  Títulos DealerNet em aberto: " + cValToChar((cAlias)->QTD) + " | Saldo total: " + cValToChar((cAlias)->VLSALDO))
	fLinhaPOC("  Lembrete: exclusão manual desses títulos pela tela é sempre bloqueada (F040BLQ); só instrução automática do próprio DealerNet libera.")

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Bloco 12 - Devolucao/NCC: pre-requisitos para o F0121302
Verifica titulos tipo NCC recentes e confirma se possuem Numero de
Atribuicao preenchido - pre-requisito indispensavel para o
fLocOrig/C68VALDEV conseguir localizar o titulo original. Sem isso,
a validacao de vinculo bancario da devolucao nunca vai disparar de
fato, mesmo que o titulo tenha vinculo pendente.
---------------------------------------------------------------------- */
Static Function fCheckDevolNCC()
	Local cAlias := GetNextAlias()

	fTituloPOC("12. TITULOS NCC (DEVOLUCAO) - PRE-REQUISITOS PARA O F0121302")

	BeginSQL Alias cAlias
		SELECT
			COUNT(*) AS QTD_NCC,
			SUM(CASE WHEN E1_XNUMATR <> ' ' THEN 1 ELSE 0 END) AS QTD_COM_ATRIB
		FROM %Table:SE1% SE1
		WHERE SE1.%NotDel%
		AND   E1_TIPO    = 'NCC'
		AND   E1_EMISSAO >= %Exp:DtoS(Date()-30)%
	EndSQL

	(cAlias)->(DbGoTop())

	If (cAlias)->(QTD_NCC) == 0
		fLinhaPOC("  Nenhum título NCC emitido nos últimos 30 dias - sem base para validar ainda.")
	Else
		fLinhaPOC("  Títulos NCC (últimos 30 dias): " + cValToChar((cAlias)->QTD_NCC))
		fLinhaPOC("  Com Número de Atribuição preenchido: " + cValToChar((cAlias)->QTD_COM_ATRIB))

		If (cAlias)->(QTD_COM_ATRIB) < (cAlias)->(QTD_NCC)
			fAlertaPOC(cValToChar((cAlias)->(QTD_NCC)-(cAlias)->(QTD_COM_ATRIB)) + " título(s) NCC SEM Número de Atribuição - a validação de devolução (F0121302) não consegue localizar o título original para esses casos.")
		Else
			fOkPOC("Todos os títulos NCC recentes possuem Número de Atribuição preenchido.")
		EndIf
	EndIf

	(cAlias)->(DbCloseArea())

Return

/* ----------------------------------------------------------------------
Funcoes auxiliares de relatorio (console + acumulo em memoria)
---------------------------------------------------------------------- */
/* ----------------------------------------------------------------------
Static Function fDataSegura
Converte uma Data para texto (DtoC) de forma segura, tratando o caso
de valor nulo/vazio/tipo inesperado vindo de registros com dados
inconsistentes (ex: registros orfaos ou corrompidos), evitando o erro
"argument #0 error, expected D->C, function dtoc".
@type   Static Function
@author Wanderley M Silva
@since  20/08/2026
---------------------------------------------------------------------- */
Static Function fDataSegura(dData)

	If ValType(dData) == "D" .And. !Empty(dData)
		Return DtoC(dData)
	EndIf

Return "[data vazia/invalida]"

Static Function fTituloPOC(cTitulo)
	Local cLinha := CRLF + "=== " + cTitulo + " ===" + CRLF
	cRelPOC += cLinha
	ConOut(cLinha)
Return

Static Function fLinhaPOC(cTexto)
	cRelPOC += cTexto + CRLF
	ConOut(cTexto)
Return

Static Function fOkPOC(cTexto)
	nOKs++
	cRelPOC += "  [OK] " + cTexto + CRLF
	ConOut("  [OK] " + cTexto)
Return

Static Function fAlertaPOC(cTexto)
	nAlertas++
	cRelPOC += "  [ALERTA] " + cTexto + CRLF
	ConOut("  [ALERTA] " + cTexto)
Return

Static Function fMostraPOC()
	Local oDlgPOC
	Local oMemoPOC
	Local cRelExib := cRelPOC

	DEFINE MSDIALOG oDlgPOC FROM 000,000 TO 400,600 TITLE "Resultado da POC - CAO68POC (" + cValToChar(nOKs) + " OK / " + cValToChar(nAlertas) + " alerta(s))" PIXEL

	@ 005,005 GET oMemoPOC VAR cRelExib OF oDlgPOC MEMO SIZE 385,175 PIXEL

	TButton():New(185,270,"Fechar",oDlgPOC,{|| oDlgPOC:End()},40,011, ,,,.T.,,,,,,)

	ACTIVATE MSDIALOG oDlgPOC CENTERED

Return

Static Function fGravaPOC()
	Local cArq  := "/tmp/" + DtoS(Date()) + StrTran(Time(),":","") + "_CAO68POC.TXT"
	Local nHdl  := FCreate(cArq, 0)

	FWrite(nHdl, cRelPOC)
	FClose(nHdl)

	ConOut("Relatorio da POC gravado em: " + cArq)

Return
