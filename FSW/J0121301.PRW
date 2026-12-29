#Include "Totvs.ch"
#Include "TopConn.ch"

/* ----------------------------------------------------------------------
Static Function J0121301
Job orquestrador de execucao automatica por carteira (CAOA68).
Le o cadastro de Complemento de Carteira (P36) e dispara o CAO68JB
apenas para as carteiras ativas/automaticas que estejam no horario,
conforme a periodicidade individual de cada uma (P36_PERIOD/P36_PERQTD)
comparada com a ultima execucao (P36_ULTEXE).

Deve ser registrado na CFG010 com a menor periodicidade entre as
carteiras automaticas cadastradas (hoje, a cada 15 ou 30 minutos, para
cobrir a carteira L). Novas carteiras automaticas incluidas via P36 nao
exigem nova entrada na CFG010 nem alteracao de codigo.

@type   Function
@author Wanderley M Silva
@since  13/08/2026
@see    MIT044/GAP019 (ID068) - 3.07 CFG010 - Configuracao Schedules
---------------------------------------------------------------------- */
User Function J0121301()
	Local aArea         := {}
	Local aCarteiras    := {}
	Local nX            := 0
	Local cUserLoc      := ""
	Local cSenhLoc      := ""
	Local lJobLoc       := (Select("SX2") == 0) .Or. (Type("oMainWnd") == "U")	// Indica chamada por JOB

	Private cMsgLogSch  := "Arquivo LOG execucao J0121301 [Orquestrador de Carteiras] - " + FWTimeStamp(2) + CRLF + CRLF

	If lJobLoc

		cUserLoc	:= GetSrvProfString("FS_RPCUSER","")
		cSenhLoc	:= GetSrvProfString("FS_RPCPASSWORD","")

		// Ambiente generico apenas para leitura da P36 (multi-filial).
		// O CAO68JB reabre o proprio ambiente internamente por filial.
		RpcSetEnv("01","1110010166",cUserLoc,cSenhLoc,"FIN")

	Else

		aArea := GetArea()

	EndIf

	fLogMsgSch("Inicio de processamento " + FWTimeStamp(2))

	aCarteiras := fGetCartDue()

	fLogMsgSch("Carteiras aptas para execucao nesta rodada: " + cValToChar(Len(aCarteiras)))

	For nX := 1 To Len(aCarteiras)
		fProcCartei(aCarteiras[nX])
	Next

	fLogMsgSch("Fim de processamento " + FWTimeStamp(2))

	fGravaLogSch()

	If lJobLoc
		RpcClearEnv()
	Else
		RestArea(aArea)
	EndIf

Return

/* ----------------------------------------------------------------------
Static Function fGetCartDue
Le a P36 (carteiras ativas e de execucao automatica) e retorna somente
as que estao no horario de rodar, conforme P36_PERIOD/P36_PERQTD
comparado com a ultima execucao registrada (P36_ULTEXE).
Quando uma mesma carteira existir em mais de uma filial (chave composta
FILIAL+CARTEI), considera a execucao MAIS ANTIGA entre elas como
referencia (garante que nenhuma filial fique atrasada).
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fGetCartDue()
	Local aRet      := {}
	Local cAlias    := GetNextAlias()
	Local cCarteira := ""
	Local cUltExe   := ""
	Local cPeriod   := ""
	Local nPerQtd   := 0

	BeginSQL Alias cAlias

		SELECT
			P36_CARTEI,
			MIN(P36_ULTEXE) P36_ULTEXE,		// referencia mais antiga entre as filiais da carteira
			MAX(P36_PERIOD) P36_PERIOD,		// periodicidade/qtd devem ser iguais entre filiais da mesma carteira
			MAX(P36_PERQTD) P36_PERQTD
		FROM %Table:P36% P36
		WHERE P36.%NotDel%
		AND   P36_ATIVO  = 'S'
		AND   P36_TPEXEC = 'A'
		GROUP BY P36_CARTEI

	EndSQL

	(cAlias)->(DbGoTop())

	While (cAlias)->(!EOF())

		cCarteira := AllTrim((cAlias)->P36_CARTEI)
		cUltExe   := AllTrim((cAlias)->P36_ULTEXE)
		cPeriod   := AllTrim((cAlias)->P36_PERIOD)
		nPerQtd   := (cAlias)->P36_PERQTD

		If fNoHorario(cUltExe, cPeriod, nPerQtd)
			aAdd(aRet, cCarteira)
			fLogMsgSch("Carteira " + cCarteira + " esta no horario (ultima execucao: " + IIf(Empty(cUltExe),"[nunca executada]",cUltExe) + ")")
		Else
			fLogMsgSch("Carteira " + cCarteira + " ainda nao esta no horario (ultima execucao: " + IIf(Empty(cUltExe),"[nunca executada]",cUltExe) + ")")
		EndIf

		(cAlias)->(DbSkip())

	EndDo

	(cAlias)->(DbCloseArea())

Return aRet

/* ----------------------------------------------------------------------
Static Function fNoHorario
Compara a data/hora da ultima execucao (formato "DD/MM/AAAA HH:MM:SS")
com a periodicidade parametrizada (P36_PERIOD/P36_PERQTD) e retorna se
ja e hora de disparar novamente.
Codigos de P36_PERIOD: M=Minutos;H=Horas;D=Dias
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
@history 19/08/2026; Wanderley M Silva; P36_PERIOD e caractere (M/H/D), nao numerico - corrigido erro "type mismatch on compare".
---------------------------------------------------------------------- */
Static Function fNoHorario(cUltExe, cPeriod, nPerQtd)
	Local lRet          := .F.
	Local dDtUltExe     As Date
	Local cHrUltExe     As Character
	Local nSegPassados  := 0
	Local nSegNecessar  := 0
	Local dAtual        := Date()
	Local cHrAtual      := Time()

	// Nunca executada -> considera apta
	If Empty(cUltExe)
		Return .T.
	EndIf

	// Quebra "DD/MM/AAAA HH:MM:SS" em data e hora
	dDtUltExe := CtoD(SubStr(cUltExe, 1, 10))
	cHrUltExe := SubStr(cUltExe, 12, 8)

	If Empty(dDtUltExe)
		// Valor invalido/corrompido -> nao trava o processo, considera apta
		Return .T.
	EndIf

	// Segundos decorridos desde a ultima execucao
	nSegPassados := (dAtual - dDtUltExe) * 86400 + (fHoraSeg(cHrAtual) - fHoraSeg(cHrUltExe))

	// Converte a periodicidade parametrizada para segundos
	nSegNecessar := nPerQtd * fSegUnid(cPeriod)

	lRet := (nSegPassados >= nSegNecessar)

Return lRet

/* ----------------------------------------------------------------------
Static Function fSegUnid
Retorna quantos segundos equivalem a 1 unidade do periodo informado.
Dominio real do P36_PERIOD: M=Minutos; H=Horas; D=Dias
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
@history 19/08/2026; Wanderley M Silva; ajustado para dominio real (M/H/D), removendo Semanas/Meses/Anos que nao existem no cadastro.
---------------------------------------------------------------------- */
Static Function fSegUnid(cPeriod)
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

/* ----------------------------------------------------------------------
Static Function fHoraSeg
Converte uma hora no formato "HH:MM:SS" para segundos corridos no dia.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fHoraSeg(cHora)
	Local nSeg := 0

	If Len(AllTrim(cHora)) >= 8
		nSeg := Val(SubStr(cHora,1,2)) * 3600 + Val(SubStr(cHora,4,2)) * 60 + Val(SubStr(cHora,7,2))
	EndIf

Return nSeg

/* ----------------------------------------------------------------------
Static Function fProcCartei
Dispara o CAO68JB filtrado para uma unica carteira e, em caso de
sucesso, atualiza o P36_ULTEXE de todas as filiais dessa carteira.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fProcCartei(cCarteira)
	Local lOk As Logical

	Private mv_par01 := AllTrim(cCarteira) + "|"		// CAO68JB le esse parametro em cTipTit

	fLogMsgSch("Disparando CAO68JB para a carteira " + cCarteira)

	lOk := .T.

	Begin Sequence

		U_CAO68JB({"01","1110010166"})

	Recover

		lOk := .F.
		fLogMsgSch("ERRO ao processar a carteira " + cCarteira + " - execucao abortada, P36_ULTEXE nao sera atualizado")

	End Sequence

	If lOk
		fAtuUltExe(cCarteira)
		fLogMsgSch("Carteira " + cCarteira + " processada com sucesso")
	EndIf

Return

/* ----------------------------------------------------------------------
Static Function fAtuUltExe
Atualiza o campo P36_ULTEXE (DD/MM/AAAA HH:MM:SS) em todas as filiais
cadastradas para a carteira informada.
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fAtuUltExe(cCarteira)
	Local cAliasP36 := GetNextAlias()
	Local cDtHrAtu  := DtoC(Date()) + " " + Time()
	Local lAbriuP36 := .F.

	// MIT044/ID068 - correcao (19/08/2026): garante que o alias P36 esteja
	// aberto antes de usar RecLock/P36->. Quando o job roda via JOB puro
	// (RpcSetEnv generico, sem nenhuma tela ter aberto a P36 antes), o
	// alias "P36" nao existe na sessao e o RecLock estoura "Alias does
	// not exist P36". Abre aqui se necessario e fecha ao final, sem
	// interferir em quem eventualmente ja tenha a tabela aberta.
	If Select("P36") == 0
		ChkFile("P36")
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
Static Function fLogMsgSch / fGravaLogSch
Acumula e grava o log de execucao do orquestrador, seguindo o mesmo
padrao usado no CAO68JB (cMsgLog gravado em arquivo texto ao final).
@type   Static Function
@author Wanderley M Silva
@since  13/08/2026
---------------------------------------------------------------------- */
Static Function fLogMsgSch(cMsg)
	cMsgLogSch += cMsg + CRLF
Return

Static Function fGravaLogSch()
	// AJUSTE (18/09/2026, mesmo padrao aplicado no CAOA68.PRW): geracao
	// do arquivo de log fisico condicionada a parametro - estava gerando
	// incondicionalmente a cada execucao. Default .F. (nao gera) quando o
	// parametro ainda nao existir no SX6.
	Local lArqLog   := GetMV("FS_J0121LG",, .F.)
	Local cArqLog   := ""
	Local nHdlLog   := 0

	If lArqLog

		cArqLog := "/tmp/"+DtoS(Date()) + StrTran(Time(),":","") + "LOG_J0121301_Orquestrador.TXT"
		nHdlLog := FCreate(cArqLog, 0)

		FWrite(nHdlLog, cMsgLogSch)
		FClose(nHdlLog)

	EndIf

Return
