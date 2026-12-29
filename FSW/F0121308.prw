#Include "Protheus.ch"

/*
 * F0121308.prw - Chamado 001021 (ID213 FEBA / MIT044 GAP019) - 03/12/2026 - Wanderley M Silva
 * Onda 2 da V03 do Eder (secoes 3, 5 e 7): execucao do retorno bancario e
 * arquivos da FEBA.
 * - U_F0121308: Schedule do retorno bancario. Chama a FINA205 padrao (mesma
 *   rotina e configuracao do agendamento) e registra inicio e fim no log ZH1
 *   (EVS_LOG_GENERICO, rotina "FEBA SCHEDULE"): data/hora, filial,
 *   solicitante, arquivos no RECEBIDO antes e depois e arquivos processados.
 *   No Schedule, substitui o agendamento direto da FINA205, com os mesmos
 *   parametros (empresa e filial da conta Bradesco).
 * - U_C68EXECS: botao Executar Schedule da FEBA. Dispara o U_F0121308 em outra
 *   thread (StartJob), sem alterar a recorrencia; nao dispara se o retorno
 *   ja estiver em execucao.
 * - U_C68EMEXE: .T. se o retorno esta em execucao (legenda azul e bloqueios).
 * - U_C68EXLOG / U_C68ULTEX: grava e le o controle de execucao (FINA205 e
 *   U_F0121307) para as linhas "Ultima execucao" da FEBA.
 * - U_C68ARQRC: arquivos no RECEBIDO ainda nao processados (legenda cinza).
 * - U_C68ARQPR / U_C68MOVAR: Mover para Recebido / Reprocessar: lista os
 *   arquivos do PROCESSADO e do ERRO e move o arquivo para o RECEBIDO, sem
 *   sobrescrever, com log.
 * - U_C68AUTOR: autorizacao por parametro (lista de usuarios no SX6).
 * Reprocessar e seguro: a FINA200 retoma o arquivo ja processado a partir da
 * ultima linha lida (FI0_LASTLN) e nao repete as baixas
 * (padrao:FINA200.PRX:3685-3728).
 *
 * 04/12/2026 - V04 do Eder (FEBA_Ajustes_e_Melhorias_V04, secao 3):
 * - U_C68ULTEX: ultima execucao e situacao do agendamento lidas da XX1 do
 *   Schedule (XX1_ROTINA, XX1_ULTDIA, XX1_ULTHOR, XX1_STATUS); sem a XX1
 *   legivel, o controle de execucao do log ZH1 (como antes).
 * - U_C68EXECS: Executar Schedule escolhe a rotina (FINA205 ou U_F0121307).
 * - U_C68XLSX: exportacoes da FEBA em .xlsx (FWMsExcelXlsx), entregues na
 *   estacao; U_C68ENTRG: copia um arquivo do servidor para a estacao e abre
 *   no programa associado (Abrir Arquivo Retorno / Remessa).
 */

#DEFINE FEBA_ROT_EXE  "FEBA SCHEDULE"
#DEFINE FEBA_ROT_TRT  "FEBA"

/*/{Protheus.doc} F0121308
Schedule do retorno bancario da FEBA: executa a FINA205 padrao com controle
de execucao (inicio e fim no log ZH1). A FINA205 recebe a empresa e a filial
e abre o proprio ambiente (padrao:FINA205.PRW:46); a trava contra execucao
simultanea e a da propria FINA205 (padrao:FINA205.PRW:49).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aParam, Array    , {empresa, filial} do Schedule
@param   cSolic, Character, usuario que pediu pela FEBA (vazio = Schedule)
@return  Nil
/*/
User Function F0121308(aParam, cSolic)
	Local cEmpJob := ""
	Local cFilJob := ""
	Local cIni    := ""
	Local cOrigem := ""
	Local nRecIni := 0
	Local nArqIni := 0
	Local nArqFim := 0
	Local aNovos  := {}

	Default cSolic := ""

	If ValType(aParam) <> "A" .Or. Len(aParam) < 2
		Conout("[F0121308] Executar pelo Schedule (empresa e filial) ou pelo botão Executar Schedule da FEBA.")
		Return Nil
	EndIf

	cEmpJob := aParam[1]
	cFilJob := aParam[2]
	cOrigem := IIf(Empty(cSolic), "Schedule", "solicitado na FEBA por " + AllTrim(cSolic))

	// Ambiente so para o controle de execucao; a FINA205 abre o dela
	RpcSetEnv(cEmpJob, cFilJob, Nil, Nil, "FIN")
	cIni := DtoC(Date()) + " " + Time()

	If !fLivre205(cFilJob)
		U_C68EXLOG("FINA205", "FIM", "Não iniciada em " + cIni + " (" + cOrigem + "): o retorno bancário já estava em execução.", 0, cFilJob)
		RpcClearEnv()
		Return Nil
	EndIf

	nArqIni := fQtdRec()
	nRecIni := fUltZI0()
	U_C68EXLOG("FINA205", "INICIO", "Início " + cIni + " (" + cOrigem + "); " + cValToChar(nArqIni) + " arquivo(s) no RECEBIDO.", nArqIni, cFilJob)
	RpcClearEnv()

	Conout("[F0121308] Início do retorno bancário (FINA205) - " + cOrigem)
	FINA205({cEmpJob, cFilJob})

	// A FINA205 nao fecha o ambiente que abriu (padrao:FINA205.PRW:46-63)
	If Type("cEmpAnt") <> "C" .Or. Empty(cEmpAnt)
		RpcSetEnv(cEmpJob, cFilJob, Nil, Nil, "FIN")
	EndIf
	nArqFim := fQtdRec()
	aNovos  := fNovosZI0(nRecIni)
	U_C68EXLOG("FINA205", "FIM", "Início " + cIni + "; fim " + DtoC(Date()) + " " + Time() + " (" + cOrigem + "). " + ;
		"RECEBIDO: " + cValToChar(nArqIni) + " arquivo(s) antes e " + cValToChar(nArqFim) + " depois; " + ;
		cValToChar(aNovos[1]) + " arquivo(s) registrado(s) na FEBA" + IIf(aNovos[2] > 0, ", " + cValToChar(aNovos[2]) + " com erro", "") + ".", ;
		aNovos[1], cFilJob)
	Conout("[F0121308] Fim do retorno bancário (FINA205)")
	RpcClearEnv()

Return Nil

/*/{Protheus.doc} C68EXECS
Botao Executar Schedule da FEBA (V03 secao 5): dispara o retorno bancario
(U_F0121308 -> FINA205) em outra thread do servidor, com a empresa e a filial
da ultima execucao do Schedule. Nao altera a recorrencia e nao dispara se ja
estiver em execucao. Autorizacao: FS_FEBEXE (lista de usuarios; vazio ou
inexistente libera, porque e a mesma rotina do Schedule).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cRot, Character, FINA205 (padrao) ou F0121307 (decurso de prazo)
@return  Logical, .T. se a execucao foi solicitada
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 3: escolha da rotina (FINA205 ou U_F0121307); dispara somente a escolhida.
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - mensagens citam o botao Atualizar (antes Atualizar Situacao).
/*/
User Function C68EXECS(cRot)
	Local aUlt  := {}
	Local cFil  := ""
	Local cDesc := ""
	Local lRet  := .F.

	Default cRot := "FINA205"

	// Chamado 001021 - V04: a rotina escolhida define o controle de execucao e a filial
	aUlt  := U_C68ULTEX(cRot)
	cFil  := IIf(Empty(aUlt[3]), cFilAnt, aUlt[3])
	cDesc := IIf(cRot == "FINA205", "o retorno bancário (FINA205)", "o decurso de prazo (U_F0121307)")

	If !U_C68AUTOR("FS_FEBEXE", .T.)
		FWAlertWarning("Usuário sem autorização para executar o Schedule (parâmetro FS_FEBEXE).", "FEBA - Executar Schedule")
		Return .F.
	EndIf

	If IIf(cRot == "FINA205", U_C68EMEXE(), aUlt[2])
		FWAlertInfo(Upper(Left(cDesc, 1)) + SubStr(cDesc, 2) + " já está em execução. Aguarde o fim e use o botão Atualizar.", "FEBA - Executar Schedule")
		Return .F.
	EndIf

	If !MsgYesNo("Executar agora " + cDesc + ", com a mesma configuração do Schedule?" + CRLF + ;
			"Empresa " + AllTrim(cEmpAnt) + ", filial " + AllTrim(cFil) + "." + CRLF + CRLF + ;
			"A execução roda no servidor e não altera a recorrência do Schedule.", "FEBA - Executar Schedule")
		Return .F.
	EndIf

	If cRot == "FINA205"
		lRet := StartJob("U_F0121308", GetEnvServer(), .F., {cEmpAnt, cFil}, AllTrim(cUserName))
	Else
		// Chamado 001021 - o U_F0121307 abre o proprio ambiente em job (mesmo preparo do U_CAO68JB)
		lRet := StartJob("U_F0121307", GetEnvServer(), .F., {cEmpAnt, cFil})
	EndIf

	If ValType(lRet) == "L" .And. !lRet
		FWAlertError("O servidor não aceitou a execução de " + cDesc + ". Tente de novo; se persistir, verifique o console do servidor.", "FEBA - Executar Schedule")
		Return .F.
	EndIf

	FWAlertSuccess("Execução solicitada. Acompanhe pela linha do Schedule e pelo botão Atualizar." + CRLF + ;
		"A conclusão só é indicada depois que a rotina registrar o fim.", "FEBA - Executar Schedule")

Return .T.

/*/{Protheus.doc} C68EMEXE
.T. se o retorno bancario esta em execucao: inicio registrado sem fim (ha
menos de 12 horas) ou trava da FINA205 ocupada na filial do Schedule
(padrao:FINA205.PRW:49).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Logical, .T. em execucao
/*/
User Function C68EMEXE()
	Local aUlt := U_C68ULTEX("FINA205")

	If aUlt[2]
		Return .T.
	EndIf

Return !fLivre205(IIf(Empty(aUlt[3]), cFilAnt, aUlt[3]))

/*/{Protheus.doc} C68EXLOG
Grava o controle de execucao no log ZH1 (EVS_LOG_GENERICO, rotina "FEBA
SCHEDULE"): servico no documento, filial no nome, quantidade no valor.
Nunca interrompe a rotina chamadora.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cServ, Character, FINA205 ou F0121307
@param   cAcao, Character, INICIO ou FIM
@param   cHist, Character, detalhe
@param   nQtd , Numeric  , quantidade (arquivos ou titulos)
@param   cFil , Character, filial da execucao
@return  Logical, .T. se gravou
/*/
User Function C68EXLOG(cServ, cAcao, cHist, nQtd, cFil)
	Local oLog  := Nil
	Local oErro := Nil
	Local bErro := ErrorBlock({|e| Break(e)})
	Local lRet  := .F.

	Default cHist := ""
	Default nQtd  := 0
	Default cFil  := ""

	If Type("cEmpAnt") <> "C"
		ErrorBlock(bErro)
		Return .F.
	EndIf

	Begin Sequence
		oLog := EVS_LOG_GENERICO():New()
		oLog:AddLog("ZI0", 0, FEBA_ROT_EXE, cServ, "", "", "", AllTrim(cFil), nQtd, "", "", cAcao, Left(cHist, 250), "")
		FreeObj(oLog)
		lRet := .T.
	Recover Using oErro
		Conout("[F0121308] Falha ao gravar o controle de execução (" + cServ + " " + cAcao + "): " + ;
			IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

Return lRet

/*/{Protheus.doc} C68ULTEX
Ultima execucao de um servico da FEBA pelo log ZH1 (V03 secao 5: linhas de
acompanhamento; nao usa o ultimo arquivo como indicio de execucao).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cServ, Character, FINA205 ou F0121307
@return  Array, {texto da linha, .T. em execucao, filial, detalhe, situacao do agendamento (0 ativo, 1 inativo, vazio nao identificada), descricao da situacao}
@history 04/12/2026; Wanderley M Silva; Chamado 001021 - V04 secao 3: ultima execucao e situacao pela XX1 do Schedule; o ZH1 fica para "em execucao" e como contingencia. Formato "dd/mm/aaaa - hh:mm:ss".
/*/
User Function C68ULTEX(cServ)
	Local aRet      := {"Não executado", .F., "", "", "", "Situação não identificada"}
	Local aRec      := {}
	Local aXX1      := {}
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local dIni      := CtoD("")
	Local cHrIni    := ""
	Local nHoras    := 0

	// Chamado 001021 - V04: agendamento (XX1) - ultima execucao e situacao ativo/inativo
	aXX1 := fXX1(cServ)
	If !Empty(aXX1)
		aRet[1] := aXX1[1]
		aRet[5] := aXX1[2]
		aRet[6] := aXX1[3]
	Else
		aRet[6] := "Situação não identificada (agendamento XX1 não legível neste ambiente)"
	EndIf

	If Select("ZH1") == 0
		ChkFile("ZH1")
	EndIf
	// A ZH1 do PRJ nao tem todos os campos da classe de log (ORA-00904 no ZH1_RECNO, teste do Eder 03/12/2026):
	// o controle de execucao so e lido com os campos que ele usa
	If !fZH1Ok({"ZH1_ROTINA", "ZH1_DOC", "ZH1_ACAO", "ZH1_DATA", "ZH1_HORA"})
		If Empty(aXX1)
			aRet[1] := "controle indisponível (campos da ZH1)"
		EndIf
		Return aRet
	EndIf

	cQuery := "SELECT R_E_C_N_O_ RECZH1 FROM " + RetSqlName("ZH1") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND ZH1_ROTINA = '" + FEBA_ROT_EXE + "' "
	cQuery += "   AND ZH1_DOC = '" + cServ + "' "
	cQuery += " ORDER BY R_E_C_N_O_ DESC "

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF()) .And. Len(aRec) < 2
		AAdd(aRec, Val(cValToChar((cAliasQry)->RECZH1)))
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	If Empty(aRec)
		Return aRet
	EndIf

	ZH1->(DbGoTo(aRec[1]))
	aRet[3] := AllTrim(cValToChar(fZH1Val("ZH1_NOME")))
	aRet[4] := AllTrim(cValToChar(fZH1Val("ZH1_HIST")))

	If AllTrim(ZH1->ZH1_ACAO) == "INICIO"
		// Inicio sem fim ha 12 horas ou mais: execucao interrompida (nao fica azul para sempre)
		nHoras := (Date() - ZH1->ZH1_DATA) * 24 + Val(Left(Time(), 2)) - Val(Left(ZH1->ZH1_HORA, 2))
		If nHoras >= 12
			If Empty(aXX1)
				aRet[1] := "Última execução: " + DtoC(ZH1->ZH1_DATA) + " - " + AllTrim(ZH1->ZH1_HORA) + " (sem registro de fim)"
			EndIf
		Else
			// Chamado 001021 - V04: nunca indicar sucesso antes do termino
			aRet[1] := "Em execução desde " + DtoC(ZH1->ZH1_DATA) + " - " + AllTrim(ZH1->ZH1_HORA)
			aRet[2] := .T.
		EndIf
		Return aRet
	EndIf

	// Chamado 001021 - V04: com a XX1 legivel, a ultima execucao e a do agendamento
	If !Empty(aXX1)
		Return aRet
	EndIf

	// Fim registrado: a data/hora exibida e a do inicio correspondente
	dIni   := ZH1->ZH1_DATA
	cHrIni := ZH1->ZH1_HORA
	If Len(aRec) > 1
		ZH1->(DbGoTo(aRec[2]))
		If AllTrim(ZH1->ZH1_ACAO) == "INICIO"
			dIni   := ZH1->ZH1_DATA
			cHrIni := ZH1->ZH1_HORA
		EndIf
	EndIf
	aRet[1] := "Última execução: " + DtoC(dIni) + " - " + AllTrim(cHrIni)

Return aRet

/*/{Protheus.doc} fXX1
Chamado 001021 - V04 secao 3: agendamento da rotina no Schedule (XX1):
ultima execucao (XX1_ULTDIA / XX1_ULTHOR, a mais recente entre as
configuracoes da rotina) e situacao (XX1_STATUS 0 = ativo, 1 = inativo,
demais = nao identificada). A XX1 e tabela do framework (nao esta no fonte
padrao): a leitura e protegida e, se a tabela ou os campos nao existirem,
devolve vazio para a contingencia pelo log ZH1. Somente leitura: nao dispara
o Schedule.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   cServ, Character, FINA205 (inclui o U_F0121308, que chama a FINA205) ou F0121307
@return  Array, {texto da linha, situacao, descricao da situacao} ou vazio se a XX1 nao for legivel
/*/
Static Function fXX1(cServ)
	Local aRet      := {}
	Local aTab      := {"XX1", "XX1" + cEmpAnt + "0"}
	Local cTab      := ""
	Local cFiltro   := ""
	Local cAliasQry := ""
	Local cDia      := ""
	Local cHor      := ""
	Local cUlt      := ""
	Local cSt       := ""
	Local nX        := 0
	Local nTent     := 0
	Local lLeu      := .F.
	Local bErro     := Nil
	Local xDia      := Nil

	For nX := 1 To Len(aTab)
		If TCCanOpen(aTab[nX])
			cTab := aTab[nX]
			Exit
		EndIf
	Next nX
	If Empty(cTab)
		Return {}
	EndIf

	If cServ == "FINA205"
		cFiltro := "(UPPER(XX1_ROTINA) LIKE '%FINA205%' OR UPPER(XX1_ROTINA) LIKE '%F0121308%')"
	Else
		cFiltro := "UPPER(XX1_ROTINA) LIKE '%" + Upper(cServ) + "%'"
	EndIf

	// Duas tentativas: com e sem D_E_L_E_T_ (estrutura da XX1 a confirmar no ambiente)
	For nTent := 1 To 2
		bErro := ErrorBlock({|oErr| Break(oErr)})
		Begin Sequence
			cAliasQry := GetNextAlias()
			MPSysOpenQuery("SELECT XX1_ROTINA, XX1_ULTDIA, XX1_ULTHOR, XX1_STATUS FROM " + cTab + ;
				" WHERE " + IIf(nTent == 1, "D_E_L_E_T_ = ' ' AND ", "") + cFiltro, cAliasQry)
			While (cAliasQry)->(!EoF())
				xDia := (cAliasQry)->XX1_ULTDIA
				cDia := AllTrim(IIf(ValType(xDia) == "D", DtoS(xDia), cValToChar(xDia)))
				cHor := AllTrim(cValToChar((cAliasQry)->XX1_ULTHOR))
				If Len(cHor) == 6 .And. !(":" $ cHor)
					cHor := Left(cHor, 2) + ":" + SubStr(cHor, 3, 2) + ":" + Right(cHor, 2)
				EndIf
				If Len(cDia) == 8 .And. cDia + cHor > cUlt
					cUlt := cDia + cHor
				EndIf
				// Varias configuracoes da rotina: basta uma ativa
				Do Case
					Case AllTrim((cAliasQry)->XX1_STATUS) == "0"
						cSt := "0"
					Case AllTrim((cAliasQry)->XX1_STATUS) == "1" .And. !(cSt == "0")
						cSt := "1"
					Case Empty(cSt)
						cSt := "?"
				EndCase
				(cAliasQry)->(DbSkip())
			EndDo
			(cAliasQry)->(DbCloseArea())
			lLeu := .T.
		Recover
			lLeu := .F.
			If Select(cAliasQry) > 0
				(cAliasQry)->(DbCloseArea())
			EndIf
		End Sequence
		ErrorBlock(bErro)
		If lLeu
			Exit
		EndIf
	Next nTent

	If !lLeu
		Return {}
	EndIf

	If Empty(cSt)
		Return {"Não agendado no Schedule", "", "Rotina não encontrada no agendamento (XX1)"}
	EndIf

	aRet := {IIf(Empty(cUlt), "Não executado", "Última execução: " + DtoC(StoD(Left(cUlt, 8))) + " - " + SubStr(cUlt, 9)), ;
		IIf(cSt == "?", "", cSt), ;
		IIf(cSt == "0", "Agendamento ativo", IIf(cSt == "1", "Agendamento inativo", "Situação não identificada"))}

Return aRet

/*/{Protheus.doc} C68XLSX
Chamado 001021 - V04 secoes 3, 5 e 16: exportacao da FEBA em Excel .xlsx.
Gera a planilha no servidor (FWMsExcelXlsx; se o servidor nao gerar .xlsx, o
XML do Excel pelo FWMsExcelEx - mesma tecnica do custom/F0121606.prw),
entrega na estacao e abre. Codigos como texto (zeros preservados), valores
como numero e datas como texto dd/mm/aaaa.
@type    User Function
@author  Wanderley M Silva
@since   04/12/2026
@param   cNome, Character, nome da aba e do arquivo
@param   aCab , Array    , titulos das colunas
@param   aTip , Array    , tipo de cada coluna ("N" = numerico; demais = texto)
@param   aLin , Array    , linhas (valores na ordem das colunas)
@return  Logical, .T. se gerou e entregou
/*/
User Function C68XLSX(cNome, aCab, aTip, aLin)
	Local cDir  := IIf(ExistDir("\spool"), "\spool\", "\system\")
	Local cBase := "feba_" + Lower(cNome) + "_" + DtoS(Date()) + StrTran(Time(), ":", "")
	Local cArq  := ""
	Local lOk   := .F.
	Local nTent := 0
	Local bErro := Nil
	Local oXls  := Nil

	For nTent := 1 To 2
		bErro := ErrorBlock({|oErr| Break(oErr)})
		Begin Sequence
			If nTent == 1
				cArq := cDir + cBase + ".xlsx"
				oXls := FWMsExcelXlsx():New()
			Else
				cArq := cDir + cBase + ".xml"
				oXls := FWMsExcelEx():New()
			EndIf
			fMontaXls(oXls, cNome, aCab, aTip, aLin)
			oXls:Activate()
			oXls:GetXMLFile(cArq)
			oXls:DeActivate()
			lOk := File(cArq)
		Recover
			lOk := .F.
		End Sequence
		ErrorBlock(bErro)
		If lOk
			Exit
		EndIf
	Next nTent

	If !lOk
		FWAlertError("Não foi possível gerar a planilha no servidor. Tente novamente; se persistir, avise o suporte.", "FEBA - Exportar")
		Return .F.
	EndIf

	lOk := U_C68ENTRG(cArq, .T.)
	If !lOk
		FWAlertError("A planilha foi gerada no servidor (" + cArq + "), mas não pôde ser copiada para esta estação.", "FEBA - Exportar")
	Else
		FErase(cArq)
	EndIf

Return lOk

/*/{Protheus.doc} fMontaXls
Chamado 001021 - aba, colunas e linhas da planilha da FEBA.
@type    Static Function
@author  Wanderley M Silva
@since   04/12/2026
@param   oXls , Object   , FWMsExcelXlsx ou FWMsExcelEx
@param   cNome, Character, nome da aba
@param   aCab , Array    , titulos
@param   aTip , Array    , tipos ("N" numerico)
@param   aLin , Array    , linhas
@return  Nil
/*/
Static Function fMontaXls(oXls, cNome, aCab, aTip, aLin)
	Local aRow := {}
	Local xVal := Nil
	Local nX   := 0
	Local nY   := 0

	oXls:AddWorkSheet(cNome)
	oXls:AddTable(cNome, cNome)
	For nX := 1 To Len(aCab)
		If aTip[nX] == "N"
			oXls:AddColumn(cNome, cNome, aCab[nX], 3, 2, .F.)
		Else
			oXls:AddColumn(cNome, cNome, aCab[nX], 1, 1, .F.)
		EndIf
	Next nX

	For nY := 1 To Len(aLin)
		aRow := {}
		For nX := 1 To Len(aCab)
			xVal := aLin[nY][nX]
			Do Case
				Case aTip[nX] == "N"
					xVal := IIf(ValType(xVal) == "N", xVal, Val(cValToChar(xVal)))
				Case ValType(xVal) == "D"
					xVal := DtoC(xVal)
				Case ValType(xVal) == "L"
					xVal := IIf(xVal, "Sim", "Não")
				Otherwise
					xVal := AllTrim(cValToChar(xVal))
			EndCase
			AAdd(aRow, xVal)
		Next nX
		oXls:AddRow(cNome, cNome, aRow)
	Next nY

Return Nil

/*/{Protheus.doc} C68ENTRG
Chamado 001021 - V04 secao 3: copia um arquivo do servidor para a estacao,
com o mesmo nome e os mesmos bytes, e abre no programa associado ao tipo
(SmartClient: pasta temporaria + ShellExecute; WebApp: download pelo
navegador). Uso interativo (CpyS2T exige SmartClient).
@type    User Function
@author  Wanderley M Silva
@since   04/12/2026
@param   cArqSrv, Character, caminho do arquivo no servidor
@param   lAbrir , Logical  , .T. abre depois de copiar (SmartClient)
@return  Logical, .T. se copiou
/*/
User Function C68ENTRG(cArqSrv, lAbrir)
	Local cNome  := SubStr(cArqSrv, Max(Rat("/", cArqSrv), Rat("\", cArqSrv)) + 1)
	Local cDirLc := ""
	Local lWeb   := GetRemoteType() == 5
	Local lOk    := .F.
	Local xRet   := Nil
	Local bErro  := Nil

	Default lAbrir := .T.

	If Empty(cArqSrv) .Or. !File(cArqSrv)
		Return .F.
	EndIf

	bErro := ErrorBlock({|oErr| Break(oErr)})
	Begin Sequence
		If lWeb
			xRet := CpyS2TW(cArqSrv, .T.)
			lOk  := IIf(ValType(xRet) == "N", xRet == 0, IIf(ValType(xRet) == "L", xRet, .T.))
		Else
			cDirLc := GetTempPath()
			cDirLc += IIf(Right(cDirLc, 1) == "\", "", "\")
			lOk    := CpyS2T(cArqSrv, cDirLc, .F.)
			If lOk .And. lAbrir
				ShellExecute("open", cDirLc + cNome, "", cDirLc, 1)
			EndIf
		EndIf
	Recover
		lOk := .F.
	End Sequence
	ErrorBlock(bErro)

Return lOk

/*/{Protheus.doc} C68ARQRC
Arquivos no RECEBIDO (EE_DIRREC) das contas com retorno automatico, ainda nao
processados (V03 secao 3: legenda cinza, linha virtual, sem gravar ZI0/ZI1).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Array, {filial, banco, agencia, conta, pasta, arquivo, data, hora, tamanho}
/*/
User Function C68ARQRC()
	Local aDir := fDirSEE(.T.)
	Local aArq := {}
	Local aRet := {}
	Local nD   := 0
	Local nA   := 0

	For nD := 1 To Len(aDir)
		If Empty(aDir[nD][7])
			Loop
		EndIf
		aArq := Directory(aDir[nD][7] + "*." + aDir[nD][2])
		For nA := 1 To Len(aArq)
			AAdd(aRet, {aDir[nD][3], aDir[nD][4], aDir[nD][5], aDir[nD][6], aDir[nD][7], aArq[nA][1], aArq[nA][3], aArq[nA][4], aArq[nA][2]})
		Next nA
	Next nD

Return aRet

/*/{Protheus.doc} C68ARQPR
Arquivos do PROCESSADO (EE_BKPREC) e do ERRO (EE_INCREC) para o Mover para
Recebido / Reprocessar (V03 secao 7). A data de referencia e a da ultima
tentativa de processamento (FI0), ou a do arquivo quando nao houver FI0.
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   dDe , Date   , data inicial (inclusiva)
@param   dAte, Date   , data final (inclusiva)
@param   nDir, Numeric, 1 = ambos; 2 = PROCESSADO; 3 = ERRO
@return  Array, {marca, arquivo, carteira CAOA, ultimo processamento, situacao, diretorio, caminho, pasta RECEBIDO}
/*/
User Function C68ARQPR(dDe, dAte, nDir)
	Local aDir      := fDirSEE(.T.)
	Local aArq      := {}
	Local aRet      := {}
	Local aUlt      := {}
	Local aPasta    := {}
	Local cAliasQry := ""
	Local cQuery    := ""
	Local cNome     := ""
	Local lTemTot   := ZI0->(FieldPos("ZI0_STATUS")) > 0 .And. ZI0->(FieldPos("ZI0_CARTS")) > 0
	Local dRef      := CtoD("")
	Local cHrRef    := ""
	Local nD        := 0
	Local nA        := 0
	Local nP        := 0
	Local nPos      := 0

	// Ultima tentativa e situacao por nome de arquivo (uma consulta, sem N+1)
	cQuery := "SELECT FI0.FI0_ARQ, FI0.FI0_DTPRC, FI0.FI0_HRPRC, "
	If lTemTot
		cQuery += "       NVL((SELECT MAX(ZI0.ZI0_STATUS) FROM " + RetSqlName("ZI0") + " ZI0 "
		cQuery += "             INNER JOIN " + RetSqlName("ZI1") + " ZI1 ON ZI1.ZI1_ZI0ID = ZI0.ZI0_ID AND ZI1.D_E_L_E_T_ = ' ' "
		cQuery += "             WHERE ZI1.ZI1_IDARQ = FI0.FI0_IDARQ AND ZI0.D_E_L_E_T_ = ' '), ' ') STATUS, "
		cQuery += "       NVL((SELECT MAX(ZI0.ZI0_CARTS) FROM " + RetSqlName("ZI0") + " ZI0 "
		cQuery += "             INNER JOIN " + RetSqlName("ZI1") + " ZI1 ON ZI1.ZI1_ZI0ID = ZI0.ZI0_ID AND ZI1.D_E_L_E_T_ = ' ' "
		cQuery += "             WHERE ZI1.ZI1_IDARQ = FI0.FI0_IDARQ AND ZI0.D_E_L_E_T_ = ' '), ' ') CARTS "
	Else
		cQuery += "       ' ' STATUS, ' ' CARTS "
	EndIf
	cQuery += "  FROM " + RetSqlName("FI0") + " FI0 "
	cQuery += " WHERE FI0.D_E_L_E_T_ = ' ' "
	cQuery += "   AND FI0.FI0_DTPRC >= '" + DtoS(dDe - 30) + "' "
	cQuery += " ORDER BY FI0.FI0_DTPRC, FI0.FI0_HRPRC "
	cAliasQry := GetNextAlias()
	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		cNome := Upper(AllTrim((cAliasQry)->FI0_ARQ))
		nPos  := AScan(aUlt, {|x| x[1] == cNome})
		If nPos == 0
			AAdd(aUlt, {cNome, CtoD(""), "", "", ""})
			nPos := Len(aUlt)
		EndIf
		// Ordenado por data: fica a ultima tentativa
		aUlt[nPos][2] := StoD(AllTrim(cValToChar((cAliasQry)->FI0_DTPRC)))
		aUlt[nPos][3] := AllTrim((cAliasQry)->FI0_HRPRC)
		aUlt[nPos][4] := AllTrim((cAliasQry)->STATUS)
		aUlt[nPos][5] := AllTrim((cAliasQry)->CARTS)
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	For nD := 1 To Len(aDir)
		aPasta := {}
		If nDir == 1 .Or. nDir == 2
			AAdd(aPasta, {aDir[nD][8], "PROCESSADO"})
		EndIf
		If nDir == 1 .Or. nDir == 3
			AAdd(aPasta, {aDir[nD][9], "ERRO"})
		EndIf
		For nP := 1 To Len(aPasta)
			If Empty(aPasta[nP][1])
				Loop
			EndIf
			aArq := Directory(aPasta[nP][1] + "*." + aDir[nD][2])
			For nA := 1 To Len(aArq)
				cNome  := Upper(AllTrim(aArq[nA][1]))
				nPos   := AScan(aUlt, {|x| x[1] == cNome})
				dRef   := IIf(nPos > 0, aUlt[nPos][2], aArq[nA][3])
				cHrRef := IIf(nPos > 0, aUlt[nPos][3], aArq[nA][4])
				If dRef < dDe .Or. dRef > dAte
					Loop
				EndIf
				AAdd(aRet, {.F., aArq[nA][1], IIf(nPos > 0, aUlt[nPos][5], ""), DtoC(dRef) + " " + Left(cHrRef, 5), ;
					IIf(nPos > 0 .And. !Empty(aUlt[nPos][4]), aUlt[nPos][4], IIf(aPasta[nP][2] == "ERRO", "E", "S")), ;
					aPasta[nP][2], aPasta[nP][1] + aArq[nA][1], aDir[nD][7]})
			Next nA
		Next nP
	Next nD

	ASort(aRet, , , {|x, y| x[2] < y[2]})

Return aRet

/*/{Protheus.doc} C68MOVAR
Move um arquivo do PROCESSADO ou do ERRO para o RECEBIDO (V03 secao 7), no
servidor: renomeia (movimento atomico); se nao der, copia (FWFileReader /
FWFileWriter), confere o tamanho e so entao apaga o original. Nao sobrescreve
arquivo homonimo, nao move durante a execucao do retorno e registra o log ZH1.
Mover nao baixa nem exclui nada: o proximo retorno processa o arquivo e a
FINA200 retoma da ultima linha lida (padrao:FINA200.PRX:3685-3728).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cOrig  , Character, caminho completo do arquivo
@param   cDirRec, Character, pasta RECEBIDO (com barra final)
@param   cMsg   , Character, resultado (por referencia)
@return  Logical, .T. se moveu
/*/
User Function C68MOVAR(cOrig, cDirRec, cMsg)
	Local cNome   := SubStr(cOrig, Max(Rat("/", cOrig), Rat("\", cOrig)) + 1)
	Local cDest   := cDirRec + cNome
	Local aInfo   := {}
	Local nTam    := 0
	Local cConteu := ""
	Local lRet    := .F.
	Local oFileRd := Nil
	Local oFileWr := Nil

	cMsg := ""
	Do Case
		Case Empty(cDirRec)
			cMsg := "pasta RECEBIDO (EE_DIRREC) não configurada"
		Case !File(cOrig)
			cMsg := "arquivo não encontrado em " + cOrig
		Case File(cDest)
			cMsg := "já existe um arquivo com o mesmo nome no RECEBIDO (" + cDest + "); nada foi sobrescrito"
		Case U_C68EMEXE()
			cMsg := "o retorno bancário está em execução; tente depois"
	EndCase

	If Empty(cMsg)
		aInfo := Directory(cOrig)
		nTam  := IIf(Empty(aInfo), -1, aInfo[1][2])

		If FRename(cOrig, cDest) == 0 .And. File(cDest) .And. !File(cOrig)
			lRet := .T.
			cMsg := "movido para " + cDest
		Else
			// Pastas em volumes diferentes: copia, confere e so depois apaga o original
			oFileRd := FWFileReader():New(cOrig)
			If !oFileRd:Open()
				cMsg := "não foi possível abrir " + cOrig
			Else
				cConteu := oFileRd:FullRead()
				oFileRd:Close()
				oFileWr := FWFileWriter():New(cDest, .F.)
				If !oFileWr:Create()
					cMsg := "não foi possível criar " + cDest
				ElseIf !oFileWr:Write(cConteu)
					cMsg := "não foi possível gravar " + cDest
					oFileWr:Close()
					FErase(cDest)
				Else
					oFileWr:Close()
					aInfo := Directory(cDest)
					If Empty(aInfo) .Or. aInfo[1][2] <> nTam
						cMsg := "cópia com tamanho diferente do original; cópia removida, original mantido"
						FErase(cDest)
					ElseIf FErase(cOrig) <> 0 .Or. File(cOrig)
						cMsg := "copiado para " + cDest + ", mas o original não pôde ser apagado (" + cOrig + ")"
						lRet := .T.
					Else
						lRet := .T.
						cMsg := "movido para " + cDest
					EndIf
				EndIf
			EndIf
		EndIf
	EndIf

	fLogTrt("MOVE ARQ", cNome + ": " + IIf(lRet, "", "não movido - ") + cMsg + " (origem " + cOrig + ")")

Return lRet

/*/{Protheus.doc} C68AUTOR
Autorizacao por parametro do SX6 com a lista de usuarios (codigo interno ou
login, separados por ponto e virgula, virgula, barra ou espaco).
@type    User Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cParam   , Character, parametro (FS_FEBARA, FS_FEBREM, FS_FEBEXE)
@param   lVazioLib, Logical  , .T. = parametro vazio ou inexistente libera
@return  Logical, .T. autorizado
/*/
User Function C68AUTOR(cParam, lVazioLib)
	Local cLista := ""
	Local cId    := AllTrim(RetCodUsr())
	Local cLogin := Upper(AllTrim(cUserName))
	Local aTok   := {}
	Local nX     := 0

	Default lVazioLib := .F.

	cLista := AllTrim(cValToChar(SuperGetMV(cParam, .F., "")))
	If Empty(cLista)
		Return lVazioLib
	EndIf

	aTok := StrTokArr(StrTran(StrTran(StrTran(cLista, ",", ";"), "/", ";"), " ", ";"), ";")
	For nX := 1 To Len(aTok)
		If (!Empty(cId) .And. AllTrim(aTok[nX]) == cId) .Or. Upper(AllTrim(aTok[nX])) == cLogin
			Return .T.
		EndIf
	Next nX

Return .F.

/*/{Protheus.doc} fZH1Ok
Chamado 001021 - .T. se a ZH1 (aberta) tem todos os campos informados. A ZH1
do PRJ nao tem todos os campos que a classe EVS_LOG_GENERICO grava (a classe
grava por macro e ignora o campo inexistente).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   aCampos, Array, campos
@return  Logical, .T. todos existem
/*/
Static Function fZH1Ok(aCampos)
	Local nX := 0

	For nX := 1 To Len(aCampos)
		If ZH1->(FieldPos(aCampos[nX])) == 0
			Return .F.
		EndIf
	Next nX

Return .T.

/*/{Protheus.doc} fZH1Val
Chamado 001021 - valor de um campo da ZH1 posicionada, vazio se o campo nao
existir.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cCampo, Character, campo
@return  Undefined, valor do campo ou ""
/*/
Static Function fZH1Val(cCampo)
	Local nPos := ZH1->(FieldPos(cCampo))
Return IIf(nPos > 0, ZH1->(FieldGet(nPos)), "")

/*/{Protheus.doc} fLivre205
Testa a trava da FINA205 (padrao:FINA205.PRW:49, por empresa e filial) na
filial do Schedule, sem segura-la.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cFil, Character, filial do Schedule
@return  Logical, .T. livre (retorno parado)
/*/
Static Function fLivre205(cFil)
	Local cFilBak := cFilAnt
	Local lLivre  := .T.

	cFilAnt := PadR(cFil, Len(cFilAnt))
	lLivre  := LockByName("FINA205", .T., .T.)
	If lLivre
		UnLockByName("FINA205", .T., .T.)
	EndIf
	cFilAnt := cFilBak

Return lLivre

/*/{Protheus.doc} fDirSEE
Pastas das contas com retorno automatico (EE_RETAUT 1 ou 3, mesma selecao da
FINA205 - padrao:FINA205.PRW:122-124), uma vez por pasta + extensao.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   lTodas, Logical, .T. = todas as filiais; .F. = filial corrente
@return  Array, {pasta RECEBIDO, extensao, filial, banco, agencia, conta, RECEBIDO, PROCESSADO, ERRO}
/*/
Static Function fDirSEE(lTodas)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lIncRec   := SEE->(FieldPos("EE_INCREC")) > 0
	Local lUnix     := IsSrvUnix()
	Local cRec      := ""
	Local aRet      := {}

	cQuery := "SELECT EE_FILIAL, EE_CODIGO, EE_AGENCIA, EE_CONTA, EE_DIRREC, EE_BKPREC, EE_EXTEN, "
	cQuery += IIf(lIncRec, "EE_INCREC ", "' ' EE_INCREC ")
	cQuery += "  FROM " + RetSqlName("SEE") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += "   AND EE_RETAUT IN ('1','3') "
	If !lTodas
		cQuery += "   AND EE_FILIAL = '" + xFilial("SEE") + "' "
	EndIf
	cQuery += " ORDER BY EE_DIRREC, EE_FILIAL "

	MPSysOpenQuery(ChangeQuery(cQuery), cAliasQry)
	While (cAliasQry)->(!EoF())
		cRec := fBarra((cAliasQry)->EE_DIRREC, lUnix)
		If AScan(aRet, {|x| x[7] == cRec .And. x[2] == AllTrim((cAliasQry)->EE_EXTEN)}) == 0
			AAdd(aRet, {cRec, AllTrim((cAliasQry)->EE_EXTEN), AllTrim((cAliasQry)->EE_FILIAL), AllTrim((cAliasQry)->EE_CODIGO), ;
				AllTrim((cAliasQry)->EE_AGENCIA), AllTrim((cAliasQry)->EE_CONTA), cRec, ;
				fBarra((cAliasQry)->EE_BKPREC, lUnix), fBarra((cAliasQry)->EE_INCREC, lUnix)})
		EndIf
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fBarra
Normaliza as barras da pasta e garante a barra final (mesmo tratamento da
FINA205, padrao:FINA205.PRW:145-153).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cDir , Character, pasta
@param   lUnix, Logical  , servidor Unix
@return  Character, pasta normalizada (vazio se cDir vazio)
/*/
Static Function fBarra(cDir, lUnix)
	cDir := AllTrim(cDir)
	If Empty(cDir)
		Return ""
	EndIf
	If lUnix
		cDir := StrTran(cDir, "\", "/")
		cDir += IIf(Right(cDir, 1) == "/", "", "/")
	Else
		cDir := StrTran(cDir, "/", "\")
		cDir += IIf(Right(cDir, 1) == "\", "", "\")
	EndIf
Return cDir

/*/{Protheus.doc} fQtdRec
Quantidade de arquivos no RECEBIDO das contas da filial do Schedule.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Numeric, quantidade de arquivos
/*/
Static Function fQtdRec()
	Local aDir := fDirSEE(.F.)
	Local nQtd := 0
	Local nD   := 0

	For nD := 1 To Len(aDir)
		If !Empty(aDir[nD][7])
			nQtd += Len(Directory(aDir[nD][7] + "*." + aDir[nD][2]))
		EndIf
	Next nD

Return nQtd

/*/{Protheus.doc} fUltZI0
Maior RECNO da ZI0 antes da execucao (para contar os arquivos registrados).
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@return  Numeric, RECNO
/*/
Static Function fUltZI0()
	Local cAliasQry := GetNextAlias()
	Local nRec      := 0

	MPSysOpenQuery("SELECT MAX(R_E_C_N_O_) RECZI0 FROM " + RetSqlName("ZI0"), cAliasQry)
	If (cAliasQry)->(!EoF())
		nRec := Val(cValToChar((cAliasQry)->RECZI0))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fNovosZI0
Arquivos registrados na FEBA (ZI0) depois do RECNO informado e quantos com
erro de processamento.
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   nRecIni, Numeric, maior RECNO antes da execucao
@return  Array, {quantidade, com erro}
/*/
Static Function fNovosZI0(nRecIni)
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local lTemSt    := ZI0->(FieldPos("ZI0_STATUS")) > 0
	Local aRet      := {0, 0}

	cQuery := "SELECT COUNT(*) QTD, " + IIf(lTemSt, "SUM(CASE WHEN ZI0_STATUS = 'E' THEN 1 ELSE 0 END)", "0") + " QTDERR "
	cQuery += "  FROM " + RetSqlName("ZI0") + " "
	cQuery += " WHERE D_E_L_E_T_ = ' ' AND R_E_C_N_O_ > " + cValToChar(nRecIni)

	MPSysOpenQuery(cQuery, cAliasQry)
	If (cAliasQry)->(!EoF())
		aRet[1] := Val(cValToChar((cAliasQry)->QTD))
		aRet[2] := Val(cValToChar((cAliasQry)->QTDERR))
	EndIf
	(cAliasQry)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} fLogTrt
Log ZH1 de uma acao da FEBA sobre arquivo (rotina "FEBA").
@type    Static Function
@author  Wanderley M Silva
@since   03/12/2026
@param   cAcao, Character, acao
@param   cHist, Character, detalhe
@return  Nil
/*/
Static Function fLogTrt(cAcao, cHist)
	Local oLog  := Nil
	Local oErro := Nil
	Local bErro := ErrorBlock({|e| Break(e)})

	Begin Sequence
		oLog := EVS_LOG_GENERICO():New()
		oLog:AddLog("ZI0", 0, FEBA_ROT_TRT, "ARQUIVO", "", "", "", "", 0, "", "", cAcao, Left(cHist, 250), "")
		FreeObj(oLog)
	Recover Using oErro
		Conout("[F0121308] Falha ao gravar o log (" + cAcao + "): " + IIf(ValType(oErro) == "O", oErro:Description, "erro não identificado"))
	End Sequence

	ErrorBlock(bErro)

Return Nil
