#include "totvs.ch"

// ---------------------------------------------------------------------------------------------
// Layout: dois CSV (;) gerados de SN1.XLSX e SN3.XLSX (tools/aqvo_xlsx2csv.py), com os cabeçalhos
// originais do SAP. As colunas são localizadas pelo NOME normalizado (maiúsculas, sem acento,
// só letras e números - ver fNormCab). SN1 e SN3 são unidos pela chave código SAP + sub-número.
// ---------------------------------------------------------------------------------------------
// SN1.csv
#Define C1_GRUPO     "CLASSE"                     // N1_GRUPO
#Define C1_CODSAP    "CODIGODOIMOBILIZADO"        // chave / N1_XCODSAP
#Define C1_SUBNUM    "SUBNUMERO"                  // chave
#Define C1_AQUISIC   "DATADAAQUISICAO"            // N1_AQUISIC
#Define C1_QUANTD    "QUANTIDADE"                 // N1_QUANTD
#Define C1_DESCRIC   "DESCRICAO"                  // N1_DESCRIC (+ SN2)
#Define C1_INVENT    "NUMERODEINVENTARIO"         // N1_CHAPA - pendente perguntas 12/13
#Define C1_FORSAP    "CODIGODOFORNECEDOR"         // A2_XCDSAP / N1_XFORNEC
#Define C1_SERIE     "SERIENOTAFISCAL"            // N1_NSERIE
#Define C1_NFISCAL   "NUMERONOTAFISCAL"           // N1_NFISCAL
#Define C1_DIVISA    "DIVISAO"                    // N1_XDIVISA
#Define C1_VLAQUIS   "VALORDAAQUISICAO"           // usado só no log dos casos 1:N (opcional)
// SN3.csv
#Define C3_CODSAP    "CODIGODOIMOBILIZADO"        // chave / N3_XCODSAP
#Define C3_SUBNUM    "SUBNUMERO"                  // chave
#Define C3_TIPO      "TIPODOATIVO"                // N3_TIPO
#Define C3_CCONTAB   "CONTACONTABILDOBEM"         // N3_CCONTAB
#Define C3_CUSTBEM   "CENTRODECUSTODACONTADOBEM"  // N3_CUSTBEM
#Define C3_CDEPREC   "CONTADESPDEPRMENSAL"        // N3_CDEPREC
#Define C3_CCUSTO    "CENTRODECUSTODEPR"          // N3_CCUSTO
#Define C3_CCDEPR    "CONTADEPRECIACAOACUMULADA"  // N3_CCDEPR
#Define C3_DINDEPR   "DATAINICIODEPRECIACAO"      // N3_DINDEPR
#Define C3_VORIG1    "VALORORIGINALMOEDA"         // N3_VORIG1
#Define C3_TXDEPR1   "TAXAANUALDEPRECIACAO"       // N3_TXDEPR1
#Define C3_VRDMES1   "ULTIMADEPRMENSALM1"         // N3_VRDMES1
#Define C3_VRDBAL1   "DEPRECBALM1"                // N3_VRDBAL1 - pendente pergunta 6 (mapeamento pelo nome da coluna)
#Define C3_VRDACM1   "DEPRECIAACUMULADAMOEDA"     // N3_VRDACM1 - pendente pergunta 6 (mapeamento pelo nome da coluna)
#Define C3_DESCCOMP  "DENOMINACAOCONTINUACAO"     // complemento da descrição
#Define C1_FILIAL    "FILIAL"                     // opcional: se preenchida, tem de ser a filial logada

// pastas no servidor (a partir do RootPath)
#Define DIR_SRV      "\importacao_ativo\"
#Define DIR_ENT      "\importacao_ativo\entrada\"
#Define DIR_LOG      "\importacao_ativo\logs\"

#Define ST_OK        "IMPORTADO"
#Define ST_SIMUL     "SERIA_IMPORTADO"   // simulação da carga: passou em todas as validações
#Define ST_REJEITADO "REJEITADO"
#Define ST_ERRO      "ERRO_EXECAUTO"
#Define ST_ORFAO     "ORFAO_SN3"
#Define ST_EXISTE    "JA_IMPORTADO"
#Define ST_BLOQ      "BLOQUEADO_DUPLICIDADE"
#Define ST_INV_CORR  "CODSAP_CORRIGIDO"
#Define ST_INV_SIM   "CODSAP_CORRIGIVEL"
#Define ST_INV_MAN   "CODSAP_INVALIDO_MANUAL"
#Define ST_INV_FORA  "CODSAP_INVALIDO_FORA_ARQUIVO"

// bens do SN1 com código SAP inválido (aInval) - posições
#Define IV_BASE      1    // N1_CBASE (sem AllTrim)
#Define IV_ITEM      2    // N1_ITEM
#Define IV_COD       3    // N1_XCODSAP atual (inválido)
#Define IV_GRUPO     4    // N1_GRUPO
#Define IV_DESC      5    // N1_DESCRIC
#Define IV_AQUIS     6    // N1_AQUISIC (AAAAMMDD)
#Define IV_VORIG     7    // N3_VORIG1 (tipo 01)
#Define IV_CHAPA     8    // N1_CHAPA
#Define IV_RECNO     9    // R_E_C_N_O_ do SN1
#Define IV_D20       10   // descrição normalizada (20 posições)
#Define IV_STATUS    11   // CORRIGIVEL, GRUPO, MANUAL, FORA, CORRIGIDO
#Define IV_NOVO      12   // código SAP identificado no arquivo
#Define IV_CRIT      13   // critério ou observação
#Define IV_CANDS     14   // códigos do arquivo candidatos (análise manual)

// contexto do processamento bem a bem (aCtx) - posições
#Define CT_SN1       1
#Define CT_CAB1      2
#Define CT_SN3       3
#Define CT_CAB3      4
#Define CT_IDX3      5
#Define CT_QTD1      6
#Define CT_GRP1N     7
#Define CT_IMPORT    8
#Define CT_BLOQ      9
#Define CT_USADO3    10
#Define CT_TOT       11
#Define CT_TAMFOR    12
#Define CT_TAMDESC   13
#Define CT_TAMHIST   14
#Define CT_TAMCHAPA  15
#Define CT_TAMGRP    16
#Define CT_TAMBASE   17
#Define CT_GETLOG    18
#Define CT_SIMUL     19   // .T. = simulação da carga (nada é gravado)

// totalizadores (aTot) - posições
#Define TT_LIDOS     1
#Define TT_OK        2
#Define TT_REJ       3
#Define TT_ERRO      4
#Define TT_ORFAO     5
#Define TT_EXISTE    6
#Define TT_SUBREJ    7

#Define ITEM_BEM     "0001"   // pergunta 2: só o sub-número 0 é importado, sempre como item 0001
#Define SEMAFORO     "FIMPATF" // impede duas importações simultâneas na mesma empresa/filial

// candidatos do arquivo (aCand) - posições
#Define CD_COD       1
#Define CD_GRUPO     2
#Define CD_DT        3
#Define CD_VAL       4
#Define CD_INV       5
#Define CD_D20       6

// decisão sobre os bens com código SAP inválido (nOpcInv)
#Define OPC_NENHUM   0    // não há bens com código inválido
#Define OPC_CORRIGIR 1
#Define OPC_SIMULAR  2
#Define OPC_CANCELAR 3

// resultado da execução dentro da barra de progresso (aExec) - posições
#Define EX_RET       1    // retorno da importação
#Define EX_PREP      2    // .T. = arquivos enviados e log criado
#Define EX_MSG       3    // motivo da falha na preparação (mostrado depois de liberar a trava)
#Define EX_BAIXA     4    // mensagem da cópia do log e do resultado para a máquina do usuário

// Estado da execução compartilhado pelas funções deste fonte (log, resultado e resumo).
// Static de módulo no lugar de Private: não vaza para rotinas chamadas (ExecAuto, pontos de entrada).
// Reiniciadas a cada chamada de U_fIMPATF (Static mantém o valor entre execuções na mesma sessão).
Static cArqLog := ""
Static cArqRes := ""
Static nHdlLog := -1
Static nHdlRes := -1
Static cResumo := ""   // totais do processamento, mostrados na tela ao final
Static cOrigem := ""   // arquivos escolhidos na máquina do usuário e cópia no servidor (para o log)

/*/{Protheus.doc} fIMPATF
	Importação de Ativo Imobilizado (SN1/SN3/SN2) a partir de dois arquivos CSV (;) - SN1.csv e SN3.csv -
	gerados das planilhas da extração SAP por tools/aqvo_xlsx2csv.py. Os dois arquivos são unidos pela
	chave código SAP + sub-número; cada bem é pré-validado e incluído pela ATFA012 (MsExecAuto).
	WebApp: os CSVs são escolhidos na máquina do usuário e copiados (WebAgent) para \importacao_ativo\entrada\.
	O log e o resultado de cada linha são gravados em \importacao_ativo\logs\ com data e hora no nome e, ao
	final, copiados para a mesma pasta do usuário de onde vieram os CSVs.
	@type  User Function
	@author Flávio Macieira
	@since 01/10/2018
	@version 3
	@param lAuto, logical, .T. = execução sem interface (cArqSN1 e cArqSN3 obrigatórios)
	@param cArqSN1, character, caminho do SN1.csv - com interface: na máquina do usuário (opcional);
	                           sem interface (lAuto): no servidor
	@param cArqSN3, character, caminho do SN3.csv - idem
	@return logical, .T. se os arquivos foram lidos e processados
	@example U_fIMPATF() / U_fIMPATF(.T., "\import\SN1.csv", "\import\SN3.csv")
	@history 16/12/2026, Samuel de Vincenzo, Revisão da importação (grupo 1): erro do ExecAuto zerado a
	         cada linha e gravado em log, transação por bem, pré-validação, conversão de números/datas,
	         fornecedor no array do ExecAuto, contadores separados, lAuto, código do bem pelo U_fGatSN1,
	         includes e padrões do projeto.
	@history 16/12/2026, Samuel de Vincenzo, Código do bem confirmado como grupo + sequencial pelo
	         U_fGatSN1 (pergunta 1); grupo com tamanho diferente do N1_GRUPO e código já existente são rejeitados.
	@history 16/12/2026, Samuel de Vincenzo, Fornecedor (pergunta 15): código SAP informado e não encontrado
	         no SA2 (A2_XCDSAP) rejeita o bem com registro no log; sem código, o bem entra sem fornecedor.
	         Importação cancelada se o índice FORNSAP não existir.
	@history 16/12/2026, Samuel de Vincenzo, WebApp com WebAgent: CSVs copiados da máquina do usuário para o
	         servidor (CpyT2S); log e resultado em \importacao_ativo\logs\ com data/hora e devolvidos à pasta
	         do usuário (CpyS2T) ao final.
	@history 16/12/2026, Samuel de Vincenzo, Nota fiscal (pergunta 16): NF ou série vazia ou só com zeros
	         gravada em branco.
	@history 16/12/2026, Samuel de Vincenzo, Item (pergunta 2): modelo 1:1 da CAOA - só o sub-número 0 é
	         importado, como item 0001; código SAP com mais de um sub-número (1:N) tem os demais sub-números
	         rejeitados e o grupo registrado no log; chave do reprocessamento passa a ser só o código SAP.
	@history 16/12/2026, Samuel de Vincenzo, Reprocessamento (pergunta 20): bem cujo código SAP já
	         existe no SN1 (N1_XCODSAP) é ignorado, sem duplicar, com registro no log (status JA_IMPORTADO).
	@history 17/12/2026, Samuel de Vincenzo, Histórico dos arquivos de entrada: a cada execução os CSVs são
	         enviados de novo e guardados em \importacao_ativo\entrada\ como <data_hora>_SN1.csv e
	         <data_hora>_SN3.csv, com a mesma data/hora do log e do resultado; origem registrada no log.
	@history 17/12/2026, Samuel de Vincenzo, Revisão de código (QA): semáforo contra execução simultânea
	         (LockByName); correção do código SAP desfeita por inteiro se o SN1 ou o SN3 estiver bloqueado;
	         permissão para corrigir (MV_XATFCOR) e usuário registrado no log; arquivos no servidor em
	         minúsculas; ANBIGRITEM dividida em etapas; U_fGatSN1 verificado uma vez; fNum com ponto de
	         milhar; documentação completa; nomes no padrão do projeto.
	@history 17/12/2026, Samuel de Vincenzo, Log na tela: acima de 60 KB mostra início e final, indicando o
	         arquivo completo (antes cortava em 64 KB).
	@history 17/12/2026, Samuel de Vincenzo, Correção: lMsHelpAuto ligado só durante o ExecAuto (antes, as
	         telas de decisão não apareciam e devolviam o 1º botão); Simular passa a ser o 1º botão e Corrigir
	         exige confirmação.
	@history 17/12/2026, Samuel de Vincenzo, Código SAP inválido no SN1: em vez de cancelar, cada bem é
	         cruzado com os arquivos carregados (plaqueta, data, valor, descrição, grupo) e o usuário escolhe
	         Corrigir (grava N1_XCODSAP/N3_XCODSAP e segue), Simular (só relatório) ou Cancelar. Linhas do
	         arquivo candidatas a bens não resolvidos são bloqueadas (BLOQUEADO_DUPLICIDADE).
	@history 17/12/2026, Samuel de Vincenzo, Tela: etapas da preparação na barra de progresso, confirmação
	         com as quantidades lidas antes de gravar, totais parciais na barra e resumo final na tela.
	@history 17/12/2026, Samuel de Vincenzo, Código SAP inválido: bens do SN1 com N1_XCODSAP não numérico
	         (ex.: 2,0123E+12) são listados no log e no resultado (status CODSAP_INVALIDO_SN1) e a importação é
	         cancelada, para não duplicar; código SAP não numérico no CSV é rejeitado na pré-validação.
	@history 17/12/2026, Samuel de Vincenzo, Proteção dos parâmetros: lAuto, cArqSN1 e cArqSN3 com tipo
	         inválido (ex.: valor passado pela chamada do menu) assumem o padrão; lAuto sem os dois arquivos
	         cancela a execução.
	@history 16/12/2026, Samuel de Vincenzo, Leitura de dois arquivos (SN1 e SN3) com colunas localizadas
	         pelo nome do cabeçalho e união pela chave código SAP + sub-número; registros do SN3 sem bem no
	         SN1 são listados como órfãos.
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA (1ª validação): Simular passa a simular a carga
	         inteira (valida todos os bens e grava no resultado SERIA_IMPORTADO, sem ExecAuto e sem gerar
	         código de bem); a correção do código SAP só é gravada depois da confirmação da importação;
	         sem o parâmetro MV_XATFCOR ninguém corrige; resultado com códigos como texto para o Excel;
	         aviso de plaqueta maior que o campo; filial de destino na confirmação e linha com filial
	         diferente rejeitada; trava pedida depois da escolha dos arquivos.
	@history 17/12/2026, Ronaldo Dantas (QA), Revisão do QA sem mudar regra de negócio: áreas salvas e restauradas
	         (FWGetArea/FWRestArea) nas funções que posicionam ou trocam índice; ordem do índice definida
	         antes de cada dbSeek (o ExecAuto pode trocá-la); SN2 gravada pela chave do bem e inclusão
	         conferida no SN1 após o ExecAuto; trava pedida antes do envio dos arquivos; Private trocadas
	         por Static de módulo; leitura do CSV pelo FWFileReader; fSoDigito por caractere; correção do
	         código SAP não grava bem sem SN3; bloco do MSExecAuto sem o 4º parâmetro, que era descartado;
	         contagem de códigos válidos e inválidos separada no log; ANBIGRITEM renomeada para fImporta.
	@history 21/12/2026, Samuel de Vincenzo, Tela: a barra de progresso abre logo depois da escolha dos
	         arquivos e mostra também o envio dos CSVs ao servidor e a cópia do log e do resultado para a
	         máquina do usuário (antes a tela ficava em branco nessas etapas); etapas renumeradas de 1 a 6.
	/*/
User Function fIMPATF(lAuto, cArqSN1, cArqSN3)

	Local cStamp := DToS(Date()) + "_" + StrTran(Time(), ":", "")
	Local aExec  := {.F., .F., "", ""}   // posições EX_*

	cArqLog := DIR_LOG + "impatf_log_" + cStamp + ".log"         // nomes em minúsculas: servidor Linux
	cArqRes := DIR_LOG + "impatf_resultado_" + cStamp + ".csv"
	nHdlLog := -1
	nHdlRes := -1
	cResumo := ""
	cOrigem := ""

	// Proteção: chamado pelo menu, o Protheus pode passar valores que não são do tipo esperado
	If ValType(lAuto) <> "L"
		lAuto := .F.
	EndIf
	If ValType(cArqSN1) <> "C"
		cArqSN1 := ""
	EndIf
	If ValType(cArqSN3) <> "C"
		cArqSN3 := ""
	EndIf
	// Execução sem interface só faz sentido com os dois arquivos informados
	If lAuto .And. (Empty(cArqSN1) .Or. Empty(cArqSN3))
		FWLogMsg("ERROR", , "ATF", "fIMPATF", , "01", "Execução sem interface sem os caminhos do SN1 e do SN3: importação cancelada.", 0, 0, {})
		Return .F.
	EndIf

	If !fCriaDir(lAuto)
		Return .F.
	EndIf

	// WebApp: os arquivos são escolhidos na máquina do usuário (WebAgent)
	If !lAuto
		If Empty(cArqSN1)
			cArqSN1 := fApontaArq("Selecione o arquivo SN1.csv (cadastro dos bens)")
		EndIf
		If !Empty(cArqSN1) .And. Empty(cArqSN3)
			cArqSN3 := fApontaArq("Selecione o arquivo SN3.csv (saldos e valores)")
		EndIf
	EndIf
	If Empty(cArqSN1) .Or. Empty(cArqSN3)
		fMsgUser("Importação cancelada: informe os arquivos do SN1 e do SN3.", lAuto)
		Return .F.
	EndIf

	// semáforo: duas importações simultâneas leriam a mesma base e duplicariam bens. Pedido depois da
	// escolha dos arquivos (a janela de escolha aberta não prende a rotina para os outros usuários) e
	// antes do envio (duas sessões enviando ao mesmo tempo apagariam a cópia uma da outra em \entrada\)
	If !LockByName(SEMAFORO, .T., .T.)
		fMsgUser("Já existe uma importação do Ativo em andamento nesta empresa/filial. Aguarde o término e tente novamente.", lAuto)
		Return .F.
	EndIf

	// a barra de progresso abre logo após a escolha dos arquivos: envio, leitura, análise, gravação e
	// cópia do log para a máquina do usuário acontecem com a etapa visível na tela
	If lAuto
		fExecuta(lAuto, cArqSN1, cArqSN3, cStamp, aExec)
	Else
		Processa({|| fExecuta(lAuto, cArqSN1, cArqSN3, cStamp, aExec) }, "Importação de Ativos", "Preparando a importação...")
	EndIf

	// garantia: fExecuta já fecha os arquivos; aqui cobre uma saída inesperada
	FClose(nHdlLog)
	FClose(nHdlRes)
	nHdlLog := -1
	nHdlRes := -1
	UnLockByName(SEMAFORO, .T., .T.)

	// mensagens finais só depois de liberar a trava (a tela aberta não prende a rotina para os outros)
	If !aExec[EX_PREP]
		fMsgUser(aExec[EX_MSG], lAuto)
		Return .F.
	EndIf

	FWLogMsg("INFO", , "ATF", "fIMPATF", , "01", "Log: " + cArqLog + " | Resultado: " + cArqRes, 0, 0, {})

	If !lAuto
		fMostraRes(aExec[EX_BAIXA])
		If MsgYesNo("Deseja visualizar o log de processamento?", "Importação Finalizada!")
			fMostraLog(fLeLog(cArqLog))
		EndIf
	EndIf

Return aExec[EX_RET]

/*/{Protheus.doc} fExecuta
	Executa a importação depois da escolha dos arquivos, dentro da barra de progresso (Processa): envia os
	CSVs ao servidor, cria o log e o resultado, importa (fImporta), fecha os arquivos e copia o log e o
	resultado para a pasta do usuário. Não mostra a mensagem de falha da preparação: devolve-a em aExec
	para ser exibida depois de liberada a trava.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 21/12/2026
	@param lAuto, logical, execução sem interface
	@param cArqSN1, character, SN1.csv - com interface: na máquina do usuário; sem interface: no servidor
	@param cArqSN3, character, SN3.csv - idem
	@param cStamp, character, data/hora da execução (AAAAMMDD_HHMMSS)
	@param aExec, array, (saída) posições EX_*: retorno, preparação ok, motivo da falha, mensagem da cópia
	/*/
Static Function fExecuta(lAuto, cArqSN1, cArqSN3, cStamp, aExec)

	Local cDirLocal := ""

	// WebApp: cópia dos arquivos escolhidos para o servidor
	If !lAuto
		cDirLocal := fPasta(cArqSN1)
		ProcRegua(2)
		IncProc("Etapa 1 de 6: enviando o arquivo " + fNomeArq(cArqSN1) + " ao servidor...")
		cArqSN1 := fEnviaSrv(cArqSN1, cStamp)
		If !Empty(cArqSN1)
			IncProc("Etapa 2 de 6: enviando o arquivo " + fNomeArq(cArqSN3) + " ao servidor...")
			cArqSN3 := fEnviaSrv(cArqSN3, cStamp)
		EndIf
		If Empty(cArqSN1) .Or. Empty(cArqSN3)
			aExec[EX_MSG] := "Importação cancelada: não foi possível enviar os arquivos ao servidor."
			Return
		EndIf
	EndIf

	nHdlLog := FCreate(cArqLog)
	nHdlRes := FCreate(cArqRes)
	If nHdlLog < 0 .Or. nHdlRes < 0
		aExec[EX_MSG] := "Não foi possível criar o log em " + DIR_LOG + " - FERROR " + cValToChar(FError())
		FClose(nHdlLog)
		FClose(nHdlRes)
		nHdlLog := -1
		nHdlRes := -1
		Return
	EndIf
	aExec[EX_PREP] := .T.

	aExec[EX_RET] := fImporta(lAuto, cArqSN1, cArqSN3)

	FClose(nHdlLog)
	FClose(nHdlRes)
	nHdlLog := -1
	nHdlRes := -1

	// devolve o log e o resultado para a pasta do usuário de onde vieram os CSVs
	If !lAuto
		ProcRegua(1)
		IncProc("Copiando o log e o resultado para a sua pasta...")
		aExec[EX_BAIXA] := fBaixaArq(cDirLocal)
	EndIf

Return

/*/{Protheus.doc} fCriaDir
	Cria, se não existirem, as pastas da importação no servidor (a partir do RootPath).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param lAuto, logical, execução sem interface
	@return logical, .T. se as pastas existem
	/*/
Static Function fCriaDir(lAuto)

	Local aDir := {DIR_SRV, DIR_ENT, DIR_LOG}
	Local lRet := .T.
	Local nX   := 0

	For nX := 1 To Len(aDir)
		If !ExistDir(aDir[nX], Nil, .F.) .And. MakeDir(aDir[nX], Nil, .F.) != 0
			fMsgUser("Não foi possível criar a pasta " + aDir[nX] + " no servidor - FERROR " + cValToChar(FError()), lAuto)
			lRet := .F.
			Exit
		EndIf
	Next nX

Return lRet

/*/{Protheus.doc} fEnviaSrv
	Copia o arquivo escolhido na máquina do usuário (WebAgent) para a pasta de entrada no servidor e guarda
	a cópia com a data/hora da execução no nome (a mesma do log e do resultado), mantendo o histórico de
	cada tentativa. A cópia com o nome original é apagada antes, para nunca processar um arquivo antigo.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cArqLocal, character, caminho completo do arquivo na máquina do usuário
	@param cStamp, character, data/hora da execução (AAAAMMDD_HHMMSS)
	@return character, caminho do arquivo no servidor; vazio se a cópia falhou
	@history 17/12/2026, Samuel de Vincenzo, Histórico: cópia renomeada para <data_hora>_<arquivo>, em minúsculas.
	/*/
Static Function fEnviaSrv(cArqLocal, cStamp)

	Local cRet  := ""
	Local cNome := fNomeArq(cArqLocal)
	Local cSrv  := DIR_ENT + cNome                          // como o CpyT2S grava (nome original)
	Local cHist := DIR_ENT + Lower(cStamp + "_" + cNome)    // histórico sempre em minúsculas (servidor Linux)

	// remove a cópia anterior com o mesmo nome: se a nova cópia falhar, não sobra arquivo antigo
	If File(cSrv, , .F.)
		FErase(cSrv, Nil, .F.)
	EndIf

	If CpyT2S(cArqLocal, DIR_ENT, .F., .F.)
		If FRename(cSrv, cHist, Nil, .F.) == 0
			cRet := cHist
		ElseIf cNome == Lower(cNome)
			// sem histórico, mas o arquivo enviado é válido e já está em minúsculas: segue com o nome original
			cRet := cSrv
			cOrigem += "AVISO: não foi possível renomear " + cSrv + " para " + cHist + " (FError " + cValToChar(FError()) + ")" + CRLF
		Else
			fMsgUser("Não foi possível preparar o arquivo '" + cNome + "' no servidor (renomear para " + cHist + ;
			         " - FError " + cValToChar(FError()) + "). Renomeie o arquivo em letras minúsculas e tente novamente.", .F.)
			Return ""
		EndIf
		cOrigem += "Arquivo enviado: " + cArqLocal + " -> servidor: " + cRet + CRLF
	Else
		fMsgUser("Não foi possível copiar o arquivo '" + cArqLocal + "' para o servidor (" + DIR_ENT + ")." + CRLF + ;
		          "Verifique se o WebAgent está ativo nesta máquina.", .F.)
	EndIf

Return cRet

/*/{Protheus.doc} fBaixaArq
	Copia o log e o resultado do servidor para a pasta do usuário (WebAgent) e informa onde estão.
	Se a cópia falhar, informa o caminho no servidor.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cDirLocal, character, pasta da máquina do usuário (a mesma dos CSVs)
	@return character, onde os arquivos ficaram (mostrado por fMostraRes, fora da barra de progresso)
	@history 21/12/2026, Samuel de Vincenzo, Só copia e devolve a mensagem: a tela do resumo saiu para
	         fMostraRes, chamada depois de fechada a barra de progresso e liberada a trava.
	/*/
Static Function fBaixaArq(cDirLocal)

	Local lOk  := !Empty(cDirLocal)
	Local cMsg := ""

	lOk := lOk .And. CpyS2T(cArqLog, cDirLocal, .F., .F.)
	lOk := lOk .And. CpyS2T(cArqRes, cDirLocal, .F., .F.)

	If lOk
		cMsg := "Arquivos gravados na sua máquina, em " + cDirLocal + ":" + CRLF + ;
		        "- " + fNomeArq(cArqRes) + " (resultado de cada bem - abrir no Excel)" + CRLF + ;
		        "- " + fNomeArq(cArqLog) + " (log do processamento)"
	Else
		cMsg := "Não foi possível copiar os arquivos para a sua máquina (verifique o WebAgent)." + CRLF + ;
		        "Eles estão no servidor:" + CRLF + "- " + cArqRes + CRLF + "- " + cArqLog
	EndIf
	fLogFinal(cMsg)

Return cMsg

/*/{Protheus.doc} fMostraRes
	Mostra o resumo do processamento e onde ficaram o log e o resultado.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 21/12/2026
	@param cMsgArq, character, mensagem de fBaixaArq (onde os arquivos foram gravados)
	/*/
Static Function fMostraRes(cMsgArq)

	Local cMsg := cMsgArq

	If !Empty(cResumo)
		cMsg := cResumo + CRLF + CRLF + cMsg
	EndIf
	Aviso("Importação de Ativos - Resumo", cMsg, {"Ok"}, 3)

Return

/*/{Protheus.doc} fLogFinal
	Acrescenta ao final do log (já fechado) a informação de onde os arquivos foram gravados.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cTexto, character, texto
	/*/
Static Function fLogFinal(cTexto)

	Local nHdl := FOpen(cArqLog, 2)

	If nHdl >= 0
		FSeek(nHdl, 0, 2)
		FWrite(nHdl, CRLF + cTexto + CRLF)
		FClose(nHdl)
	EndIf

Return

/*/{Protheus.doc} fPasta
	Pasta de um caminho completo (com a barra final). Aceita "\" e "/".
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cCaminho, character, caminho completo do arquivo
	@return character, pasta com a barra final
	/*/
Static Function fPasta(cCaminho)

	Local nPos := Max(RAt("\", cCaminho), RAt("/", cCaminho))

Return Left(cCaminho, nPos)

/*/{Protheus.doc} fNomeArq
	Nome do arquivo de um caminho completo. Aceita "\" e "/".
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cCaminho, character, caminho completo do arquivo
	@return character, nome do arquivo
	/*/
Static Function fNomeArq(cCaminho)

	Local nPos := Max(RAt("\", cCaminho), RAt("/", cCaminho))

Return SubStr(cCaminho, nPos + 1)

/*/{Protheus.doc} fImporta
	Orquestra a importação: lê os dois arquivos, une SN1 e SN3, trata os códigos SAP inválidos da base,
	pede a confirmação e processa bem a bem (fProcBem - uma transação por bem). Linha rejeitada ou com erro
	no ExecAuto é registrada no log com o motivo e as demais seguem (pergunta 18). Na simulação da carga o
	processamento é o mesmo, até antes da gravação: nada é gravado e o resultado mostra o que seria feito.
	@type  Static Function
	@author Flávio Macieira
	@since 01/10/2018
	@version 4
	@param lAuto, logical, execução sem interface
	@param cArqSN1, character, caminho do SN1.csv no servidor
	@param cArqSN3, character, caminho do SN3.csv no servidor
	@return logical, .T. se os bens foram processados; .F. se a execução foi cancelada ou interrompida
	@history 17/12/2026, Samuel de Vincenzo, Etapas extraídas em funções (fLeArquivos, fIndexa, fAbreTab,
	         fTrataInval, fConfirma, fProcBem, fOrfaos, fResumo) para reduzir a complexidade.
	@history 17/12/2026, Ronaldo Dantas (QA), Renomeada de ANBIGRITEM para fImporta; salva e restaura a área
	         corrente e as das tabelas que a rotina e o ExecAuto da ATFA012 posicionam (SA2, SN1, SN2, SN3, SNG).
	/*/
Static Function fImporta(lAuto, cArqSN1, cArqSN3)

	Local aArea   := FWGetArea()
	Local aAreas  := fSalvaArea({"SA2", "SN1", "SN2", "SN3", "SNG"})
	Local aSN1    := {}
	Local aSN3    := {}
	Local aInval  := {}                    // bens do SN1 com código SAP inválido (posições IV_*)
	Local aUsado3 := {}                    // linha do SN3 já unida a um bem do SN1
	Local aTot    := {0, 0, 0, 0, 0, 0, 0} // posições TT_*
	Local aCtx    := {}                    // contexto do processamento bem a bem (posições CT_*)
	Local jCab1   := JsonObject():New()    // cabeçalho do SN1: nome normalizado -> posição
	Local jCab3   := JsonObject():New()    // cabeçalho do SN3
	Local jIdx3   := JsonObject():New()    // chave do SN3 -> posição (-1 = repetida)
	Local jQtd1   := JsonObject():New()    // chave do SN1 -> quantidade
	Local jImport := JsonObject():New()    // código SAP já existente no SN1 -> "CBASE/ITEM"
	Local jGrp1N  := JsonObject():New()    // código SAP 1:N -> sub-números e valores
	Local jBloq   := JsonObject():New()    // código SAP do arquivo bloqueado (possível duplicidade) -> bem do SN1
	Local nQtd1N  := 0
	Local nQtdCor := 0                     // bens com código inválido que podem ser corrigidos
	Local nOpcInv := OPC_NENHUM            // decisão sobre os códigos inválidos (OPC_*)
	Local nX      := 0
	Local cResInv := ""
	Local cLblOk  := "Importados"
	Local lOk     := .F.
	Local lSimula := .F.                   // simulação da carga: valida tudo e não grava nada

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .F.   // ligado só durante o ExecAuto: com .T., Aviso/MsgYesNo não aparecem e devolvem o 1º botão
	Private lAutoErrNoFile := .T.

	fLog("Início: " + DToC(Date()) + " " + Time() + " | Filial: " + cFilAnt + " | Usuário: " + __cUserID)
	If !Empty(cOrigem)
		fLog(AllTrim(StrTran(cOrigem, CRLF, " | ")))
	EndIf
	fLog("SN1: " + cArqSN1)
	fLog("SN3: " + cArqSN3)
	fResultado("ARQUIVO;LINHA;CBASE;ITEM;CODIGO_SAP;SUBNUMERO;STATUS;MOTIVO")

	lOk := fLeArquivos(lAuto, cArqSN1, cArqSN3, jCab1, jCab3, aSN1, aSN3)
	If lOk
		aUsado3 := Array(Len(aSN3))
		AFill(aUsado3, .F.)
		nQtd1N := fIndexa(lAuto, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jGrp1N)
		lOk    := fAbreTab(lAuto)
	EndIf
	If lOk
		If !lAuto
			IncProc("Etapa 6 de 6: verificando bens já importados no SN1...")
		EndIf
		fCarregaImp(jImport, aInval)
		lOk     := fTrataInval(lAuto, aInval, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jImport, @nOpcInv, @nQtdCor)
		lSimula := (nOpcInv == OPC_SIMULAR)
		lOk     := lOk .And. fConfirma(lAuto, Len(aSN1), Len(aSN3), nQtd1N, nQtdCor, @lSimula)
		// a correção do código SAP só é gravada aqui, depois da confirmação da importação
		cResInv := fAplicaInval(lAuto, lOk, nOpcInv, lSimula, aInval, jImport, jBloq)
		If !lOk
			cResumo += cResInv
		EndIf
	EndIf

	If lOk
		aCtx := {aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jGrp1N, jImport, jBloq, aUsado3, aTot, ;
		         TamSX3("A2_XCDSAP")[1], TamSX3("N1_DESCRIC")[1], TamSX3("N3_HISTOR")[1], TamSX3("N1_CHAPA")[1], ;
		         TamSX3("N1_GRUPO")[1], TamSX3("N1_CBASE")[1], FindFunction("GetAutoGRLog"), lSimula}
		If lSimula
			cLblOk := "Seriam importados"
		EndIf
		If !lAuto
			ProcRegua(Len(aSN1))
		EndIf
		For nX := 1 To Len(aSN1)
			If !lAuto
				IncProc("Bem " + cValToChar(nX) + " de " + cValToChar(Len(aSN1)) + ;
				        " | " + cLblOk + ": " + cValToChar(aTot[TT_OK]) + " | Rejeitados: " + cValToChar(aTot[TT_REJ]) + ;
				        " | Erros: " + cValToChar(aTot[TT_ERRO]) + " | Já importados: " + cValToChar(aTot[TT_EXISTE]))
			EndIf
			fProcBem(nX, aCtx)
		Next nX
		fOrfaos(aSN3, jCab3, jQtd1, aUsado3, aTot)
		fResumo(aTot, nQtd1N, cResInv, lSimula)
	EndIf

	fLibera({jCab1, jCab3, jIdx3, jQtd1, jImport, jGrp1N, jBloq})
	fRestArea(aAreas)
	FWRestArea(aArea)

Return lOk

/*/{Protheus.doc} fSalvaArea
	Salva a área (alias, índice, registro) de cada tabela, abrindo-a se preciso, para devolver ao final
	exatamente como estava. Usada antes de posicionar ou trocar o índice.
	@type  Static Function
	@author Ronaldo Dantas (QA)
	@since 17/12/2026
	@param aAlias, array, aliases das tabelas
	@return array, áreas salvas (FWGetArea), na mesma ordem de aAlias
	/*/
Static Function fSalvaArea(aAlias)

	Local aRet := {}
	Local nX   := 0

	For nX := 1 To Len(aAlias)
		dbSelectArea(aAlias[nX])
		AAdd(aRet, FWGetArea(aAlias[nX]))
	Next nX

Return aRet

/*/{Protheus.doc} fRestArea
	Restaura, na ordem inversa, as áreas salvas por fSalvaArea.
	@type  Static Function
	@author Ronaldo Dantas (QA)
	@since 17/12/2026
	@param aAreas, array, áreas salvas por fSalvaArea
	/*/
Static Function fRestArea(aAreas)

	Local nX := 0

	For nX := Len(aAreas) To 1 Step -1
		FWRestArea(aAreas[nX])
	Next nX

Return

/*/{Protheus.doc} fLeArquivos
	Lê o SN1.csv e o SN3.csv e confere as colunas obrigatórias de cada um.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@param cArqSN1, character, caminho do SN1.csv no servidor
	@param cArqSN3, character, caminho do SN3.csv no servidor
	@param jCab1, json, (saída) cabeçalho do SN1
	@param jCab3, json, (saída) cabeçalho do SN3
	@param aSN1, array, (saída) linhas do SN1
	@param aSN3, array, (saída) linhas do SN3
	@return logical, .T. se os dois arquivos foram lidos e têm o layout esperado
	/*/
Static Function fLeArquivos(lAuto, cArqSN1, cArqSN3, jCab1, jCab3, aSN1, aSN3)

	Local lOk := .F.

	If !lAuto
		ProcRegua(4)
		IncProc("Etapa 3 de 6: lendo o arquivo SN1...")
	EndIf
	lOk := fLerCsv(cArqSN1, jCab1, aSN1, lAuto)
	If lOk .And. !lAuto
		IncProc("Etapa 4 de 6: lendo o arquivo SN3...")
	EndIf
	lOk := lOk .And. fLerCsv(cArqSN3, jCab3, aSN3, lAuto)
	lOk := lOk .And. fColunasOk(jCab1, {C1_GRUPO, C1_CODSAP, C1_SUBNUM, C1_AQUISIC, C1_QUANTD, C1_DESCRIC, C1_INVENT, ;
	                                   C1_FORSAP, C1_SERIE, C1_NFISCAL, C1_DIVISA}, "SN1", lAuto)
	lOk := lOk .And. fColunasOk(jCab3, {C3_CODSAP, C3_SUBNUM, C3_TIPO, C3_CCONTAB, C3_CUSTBEM, C3_CDEPREC, C3_CCUSTO, ;
	                                   C3_CCDEPR, C3_DINDEPR, C3_VORIG1, C3_TXDEPR1, C3_VRDMES1, C3_VRDBAL1, ;
	                                   C3_VRDACM1, C3_DESCCOMP}, "SN3", lAuto)
	If lOk
		fLog("Registros lidos -> SN1: " + cValToChar(Len(aSN1)) + " | SN3: " + cValToChar(Len(aSN3)))
	EndIf

Return lOk

/*/{Protheus.doc} fIndexa
	Monta o índice do SN3 pela chave código SAP + sub-número, conta as chaves do SN1 e identifica os
	códigos SAP com mais de um sub-número (1:N - pergunta 2), registrando-os no log.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@param aSN1, array, linhas do SN1
	@param jCab1, json, cabeçalho do SN1
	@param aSN3, array, linhas do SN3
	@param jCab3, json, cabeçalho do SN3
	@param jIdx3, json, (saída) chave -> posição no SN3 (-1 = repetida)
	@param jQtd1, json, (saída) chave -> quantidade no SN1
	@param jGrp1N, json, (saída) código SAP 1:N -> sub-números e valores
	@return numeric, quantidade de códigos SAP 1:N
	/*/
Static Function fIndexa(lAuto, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jGrp1N)

	Local jSubs   := JsonObject():New()   // código SAP -> descrição acumulada dos sub-números
	Local jQtdSub := JsonObject():New()   // código SAP -> quantidade de linhas no SN1
	Local cChave  := ""
	Local cCodSAP := ""
	Local cSubNum := ""
	Local nQtd1N  := 0
	Local nX      := 0

	If !lAuto
		IncProc("Etapa 5 de 6: unindo SN1 e SN3 (" + cValToChar(Len(aSN1)) + " bens)...")
	EndIf

	For nX := 1 To Len(aSN3)
		cChave := fVal(aSN3[nX], jCab3, C3_CODSAP) + "|" + fVal(aSN3[nX], jCab3, C3_SUBNUM)
		If ValType(jIdx3[cChave]) == "N"
			jIdx3[cChave] := -1
		Else
			jIdx3[cChave] := nX
		EndIf
	Next nX

	For nX := 1 To Len(aSN1)
		cCodSAP := fVal(aSN1[nX], jCab1, C1_CODSAP)
		cSubNum := fVal(aSN1[nX], jCab1, C1_SUBNUM)
		cChave  := cCodSAP + "|" + cSubNum
		If ValType(jQtd1[cChave]) == "N"
			jQtd1[cChave] := jQtd1[cChave] + 1
		Else
			jQtd1[cChave] := 1
		EndIf
		If ValType(jQtdSub[cCodSAP]) == "N"
			jQtdSub[cCodSAP] := jQtdSub[cCodSAP] + 1
			jSubs[cCodSAP]   := jSubs[cCodSAP] + ", "
		Else
			jQtdSub[cCodSAP] := 1
			jSubs[cCodSAP]   := ""
		EndIf
		jSubs[cCodSAP] := jSubs[cCodSAP] + "sub " + cSubNum + " (R$ " + fVal(aSN1[nX], jCab1, C1_VLAQUIS) + ")"
	Next nX

	For nX := 1 To Len(aSN1)
		cCodSAP := fVal(aSN1[nX], jCab1, C1_CODSAP)
		If (jQtdSub[cCodSAP] > 1 .Or. Val(fVal(aSN1[nX], jCab1, C1_SUBNUM)) != 0) .And. ValType(jGrp1N[cCodSAP]) != "C"
			jGrp1N[cCodSAP] := jSubs[cCodSAP]
			nQtd1N++
			fLog("AVISO 1:N - código SAP " + cCodSAP + " com " + cValToChar(jQtdSub[cCodSAP]) + " sub-número(s): " + jSubs[cCodSAP] + ;
			     ". Só o sub-número 0 é importado; os demais são rejeitados.")
		EndIf
	Next nX

	FreeObj(jSubs)
	FreeObj(jQtdSub)

Return nQtd1N

/*/{Protheus.doc} fAbreTab
	Abre as tabelas usadas no processamento (uma única vez, fora do laço) e confere os
	pré-requisitos: índice FORNSAP no SA2 e função U_fGatSN1 compilada.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@return logical, .T. se os pré-requisitos foram atendidos
	/*/
Static Function fAbreTab(lAuto)

	Local lOk    := .T.
	Local lIndFS := .F.
	Local aArSA2 := {}

	// a ordem de cada índice é definida em cada função, logo antes do dbSeek: o ExecAuto da ATFA012
	// pode trocar a ordem das tabelas entre um bem e outro
	dbSelectArea("SN2")
	dbSelectArea("SN3")
	dbSelectArea("SNG")
	dbSelectArea("SN1")
	dbSelectArea("SA2")
	aArSA2 := FWGetArea("SA2")
	SA2->(dbOrderNickName("FORNSAP"))
	lIndFS := ("A2_XCDSAP" $ SA2->(IndexKey()))
	FWRestArea(aArSA2)

	If !lIndFS
		fMsgUser("Índice FORNSAP (A2_XCDSAP) não encontrado no SA2: não é possível localizar os fornecedores. Importação cancelada.", lAuto)
		lOk := .F.
	ElseIf !FindFunction("U_FGATSN1")
		fMsgUser("Função U_fGatSN1 (geração do código do bem) não está compilada no RPO. Importação cancelada.", lAuto)
		lOk := .F.
	EndIf

Return lOk

/*/{Protheus.doc} fTrataInval
	Analisa os bens do SN1 com código SAP inválido (ex.: 2,0123E+12 gravado pelo Excel), que não são
	reconhecidos como já importados: cruza cada um com os arquivos (fAnaInval) e o usuário escolhe
	Simular (1º botão - padrão seguro), Corrigir (exige permissão) ou Cancelar. Nada é gravado aqui: a
	correção é feita por fAplicaInval, depois da confirmação da importação (fConfirma).
	Sem interface (lAuto), só simula. Sem bens inválidos, não faz nada.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@param aInval, array, (entrada/saída) bens com código inválido (posições IV_*)
	@param aSN1, array, linhas do SN1
	@param jCab1, json, cabeçalho do SN1
	@param aSN3, array, linhas do SN3
	@param jCab3, json, cabeçalho do SN3
	@param jIdx3, json, chave -> posição no SN3
	@param jQtd1, json, chave -> quantidade no SN1
	@param jImport, json, códigos SAP já existentes no SN1
	@param nOpcInv, numeric, (referência) decisão do usuário (OPC_*)
	@param nQtdCor, numeric, (referência) quantidade de bens que podem ser corrigidos
	@return logical, .F. se o usuário cancelou
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA: só decide; a gravação da correção foi para depois
	         da confirmação da importação e Simular passa a simular a carga inteira.
	/*/
Static Function fTrataInval(lAuto, aInval, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jImport, nOpcInv, nQtdCor)

	Local aQtdInv := {0, 0, 0}   // corrigíveis, análise manual, fora do arquivo
	Local cMsgInv := ""
	Local lSegue  := .T.

	nOpcInv := OPC_NENHUM
	nQtdCor := 0
	If Len(aInval) == 0
		Return .T.
	EndIf

	If !lAuto
		IncProc("Analisando " + cValToChar(Len(aInval)) + " bens com código SAP inválido no SN1...")
	EndIf
	aQtdInv := fAnaInval(aInval, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jImport)
	nQtdCor := aQtdInv[1]

	cMsgInv := "Foram encontrados " + cValToChar(Len(aInval)) + " bens no SN1 com código SAP (N1_XCODSAP) inválido, " + ;
	           "por exemplo em notação científica (2,0123E+12). Sem tratamento, podem ser duplicados." + CRLF + CRLF + ;
	           "Análise com os arquivos carregados:" + CRLF + ;
	           "- " + cValToChar(aQtdInv[1]) + " podem ser corrigidos (código SAP identificado no SN1.csv)" + CRLF + ;
	           "- " + cValToChar(aQtdInv[2]) + " precisam de análise manual (as linhas candidatas do arquivo não serão importadas)" + CRLF + ;
	           "- " + cValToChar(aQtdInv[3]) + " não estão no arquivo (não duplicam nesta carga; o código continua inválido)" + CRLF + CRLF + ;
	           "Simular: simula a carga inteira (correção e importação) e gera o relatório, sem gravar nada." + CRLF + ;
	           "Corrigir: segue para a confirmação da importação; o código SAP desses bens só é gravado se a importação for confirmada." + CRLF + ;
	           "Cancelar: não faz nada."
	fLog(StrTran(cMsgInv, CRLF, " "))

	If lAuto
		nOpcInv := OPC_SIMULAR   // sem interface: nunca corrige sozinho, só simula
	Else
		// 1º botão = Simular: se o diálogo não for exibido por qualquer motivo, nada é gravado
		nOpcInv := Aviso("Importação de Ativos - código SAP inválido", cMsgInv, {"Simular", "Corrigir", "Cancelar"}, 3)
		If nOpcInv == 1
			nOpcInv := OPC_SIMULAR
		ElseIf nOpcInv == 2
			nOpcInv := fOpcCorr()
		Else
			nOpcInv := OPC_CANCELAR
		EndIf
	EndIf

	If nOpcInv == OPC_CANCELAR
		fLog("Importação cancelada pelo usuário na análise do código SAP inválido.")
		cResumo := "Importação cancelada pelo usuário. Nenhum registro foi gravado." + CRLF
		lSegue  := .F.
	EndIf

Return lSegue

/*/{Protheus.doc} fOpcCorr
	Opção Corrigir: verifica a permissão do usuário (parâmetro MV_XATFCOR). Sem permissão, a execução vira
	simulação. A confirmação da gravação é feita junto com a da importação (fConfirma).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@return numeric, OPC_CORRIGIR ou OPC_SIMULAR
	/*/
Static Function fOpcCorr()

	Local nRet := OPC_CORRIGIR

	If !fPodeCorr()
		Aviso("Importação de Ativos - sem permissão", "O usuário " + __cUserID + " não tem permissão para corrigir o " + ;
		      "código SAP. A permissão é dada pelo parâmetro MV_XATFCOR (códigos de usuário separados por '/', ou '*' " + ;
		      "para todos); sem o parâmetro, ninguém corrige. Será feita apenas a simulação.", {"Ok"}, 2)
		fLog("Usuário " + __cUserID + " sem permissão para corrigir o código SAP (MV_XATFCOR): execução simulada.")
		nRet := OPC_SIMULAR
	EndIf

Return nRet

/*/{Protheus.doc} fPodeCorr
	Indica se o usuário pode corrigir o código SAP dos bens já existentes. Parâmetro MV_XATFCOR: códigos
	de usuário separados por "/", ou "*" para todos os usuários com acesso à rotina. Parâmetro inexistente
	ou vazio = ninguém corrige (padrão seguro).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@return logical, .T. se o usuário pode corrigir
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA: sem o parâmetro, ninguém corrige (antes: todos).
	/*/
Static Function fPodeCorr()

	Local cPerm := AllTrim(SuperGetMV("MV_XATFCOR", .F., ""))
	Local lRet  := .F.

	If cPerm == "*"
		lRet := .T.
	ElseIf !Empty(cPerm)
		lRet := ("/" + AllTrim(__cUserID) + "/") $ ("/" + StrTran(cPerm, " ", "") + "/")
	EndIf

Return lRet

/*/{Protheus.doc} fConfirma
	Confirmação antes de gravar, com a filial de destino, as quantidades lidas e, se houver, a correção do
	código SAP que será gravada. O usuário escolhe Simular (1º botão - padrão seguro), Importar ou Cancelar.
	Já em simulação (escolhida na análise do código SAP inválido) ou sem interface, não pergunta.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@param nQtdSN1, numeric, linhas lidas do SN1
	@param nQtdSN3, numeric, linhas lidas do SN3
	@param nQtd1N, numeric, códigos SAP 1:N
	@param nQtdCor, numeric, bens cujo código SAP será corrigido (0 = nenhum)
	@param lSimula, logical, (referência) simulação da carga
	@return logical, .T. para seguir (importação ou simulação)
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA: botões Simular / Importar / Cancelar, filial de
	         destino e aviso da correção do código SAP, que agora só é gravada depois desta confirmação.
	/*/
Static Function fConfirma(lAuto, nQtdSN1, nQtdSN3, nQtd1N, nQtdCor, lSimula)

	Local cMsg := ""
	Local nOpc := 0
	Local lRet := .T.

	If lSimula
		fLog("SIMULAÇÃO DA CARGA: todos os bens são validados e nada é gravado (filial " + cFilAnt + ").")
		Return .T.
	EndIf
	If lAuto
		Return .T.
	EndIf

	cMsg := "Filial de destino: " + cFilAnt + CRLF + CRLF + ;
	        "Arquivos lidos:" + CRLF + ;
	        "- SN1: " + cValToChar(nQtdSN1) + " bens" + CRLF + ;
	        "- SN3: " + cValToChar(nQtdSN3) + " registros de saldo" + CRLF + ;
	        "- Códigos SAP 1:N (só o sub-número 0 é importado): " + cValToChar(nQtd1N) + CRLF + CRLF + ;
	        "Bens já importados serão ignorados." + CRLF
	If nQtdCor > 0
		cMsg += CRLF + "ATENÇÃO: ao escolher Importar, o código SAP de " + cValToChar(nQtdCor) + " bens já existentes " + ;
		        "será corrigido no SN1 e no SN3 antes da importação (o código anterior fica no log)." + CRLF
	EndIf
	cMsg += CRLF + "Simular: valida todos os bens e mostra no resultado o que seria feito, sem gravar nada." + CRLF + ;
	        "Importar: grava os bens." + CRLF + ;
	        "Cancelar: não faz nada."

	// 1º botão = Simular: se o diálogo não for exibido por qualquer motivo, nada é gravado
	nOpc := Aviso("Importação de Ativos - confirmar", cMsg, {"Simular", "Importar", "Cancelar"}, 3)
	If nOpc == 1
		lSimula := .T.
		fLog("SIMULAÇÃO DA CARGA escolhida pelo usuário " + __cUserID + ": nada é gravado (filial " + cFilAnt + ").")
	ElseIf nOpc == 2
		fLog("Importação confirmada pelo usuário " + __cUserID + " em " + DToC(Date()) + " " + Time() + " (filial " + cFilAnt + ").")
	Else
		lRet := .F.
		fLog("Importação cancelada pelo usuário antes da gravação.")
		cResumo := "Importação cancelada pelo usuário. Nenhum registro foi gravado." + CRLF
	EndIf

Return lRet

/*/{Protheus.doc} fAplicaInval
	Aplica a decisão sobre os bens com código SAP inválido, depois da confirmação: grava a correção
	(Corrigir + Importar), ou, na simulação, trata os corrigíveis como já corrigidos sem gravar nada. Em
	seguida bloqueia as linhas do arquivo candidatas a bens em análise manual e gera o relatório.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param lAuto, logical, execução sem interface
	@param lSegue, logical, .T. se a importação ou a simulação foi confirmada
	@param nOpcInv, numeric, decisão do usuário (OPC_*)
	@param lSimula, logical, simulação da carga
	@param aInval, array, (entrada/saída) bens com código inválido (posições IV_*)
	@param jImport, json, (entrada/saída) códigos SAP já existentes no SN1
	@param jBloq, json, (saída) códigos SAP do arquivo bloqueados por possível duplicidade
	@return character, resumo dos códigos inválidos para a tela ("" se não há)
	/*/
Static Function fAplicaInval(lAuto, lSegue, nOpcInv, lSimula, aInval, jImport, jBloq)

	Local nX := 0

	If Len(aInval) == 0
		Return ""
	EndIf

	If lSegue .And. lSimula
		// simulação: o bem corrigível conta como já corrigido, para a linha do arquivo sair como já importada
		For nX := 1 To Len(aInval)
			If aInval[nX][IV_STATUS] == "CORRIGIVEL"
				jImport[aInval[nX][IV_NOVO]] := AllTrim(aInval[nX][IV_BASE]) + "/" + aInval[nX][IV_ITEM]
			EndIf
		Next nX
		fLog("Simulação: os bens corrigíveis foram tratados como corrigidos, sem gravar nada.")
	ElseIf lSegue .And. nOpcInv == OPC_CORRIGIR
		If !lAuto
			IncProc("Corrigindo o código SAP dos bens já existentes...")
		EndIf
		fLog("Correção do código SAP confirmada pelo usuário " + __cUserID + " em " + DToC(Date()) + " " + Time())
		fCorrInval(aInval, jImport)
	EndIf
	fBloqueia(aInval, jBloq)

Return fRelInval(aInval)

/*/{Protheus.doc} fProcBem
	Processa uma linha do SN1: une com o SN3, valida, localiza o fornecedor, gera o código do bem e inclui.
	Cada saída registra o resultado da linha (fRegistra). Na simulação da carga, faz as mesmas validações,
	não gera o código do bem nem chama o ExecAuto, e registra SERIA_IMPORTADO.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param nX, numeric, posição da linha no SN1 (linha do arquivo = nX + 1)
	@param aCtx, array, contexto do processamento (posições CT_*)
	/*/
Static Function fProcBem(nX, aCtx)

	Local aLin1   := aCtx[CT_SN1][nX]
	Local aLin3   := {}
	Local aFor    := {"", ""}
	Local cBase   := ""
	Local cAviso  := ""
	Local cMotivo := ""

	lMsHelpAuto := .F.   // garante as telas normais mesmo se uma inclusão anterior foi interrompida
	aCtx[CT_TOT][TT_LIDOS]++

	If !fUneBem(nX, aLin1, aCtx, @aLin3, @cAviso, @cMotivo)
		Return
	EndIf
	If Empty(cMotivo)
		cMotivo := fValida(aLin1, aCtx[CT_CAB1], aLin3, aCtx[CT_CAB3])
	EndIf
	If Empty(cMotivo)
		cMotivo := fFornec(aLin1, aCtx, @aFor)
	EndIf
	If Empty(cMotivo) .And. aCtx[CT_SIMUL]
		cMotivo := fGrpTam(aLin1, aCtx)   // simulação: não gera o código do bem (não consome a numeração)
	ElseIf Empty(cMotivo)
		cMotivo := fCodBem(aLin1, aCtx, @cBase)
	EndIf
	cAviso := fAvisoChapa(aLin1, aCtx, cAviso)

	If !Empty(cMotivo)
		fRegistra("SN1", nX + 1, "", "", aLin1, aCtx[CT_CAB1], ST_REJEITADO, cMotivo, aCtx[CT_TOT], TT_REJ)
	ElseIf aCtx[CT_SIMUL]
		fRegistra("SN1", nX + 1, "", ITEM_BEM, aLin1, aCtx[CT_CAB1], ST_SIMUL, cAviso, aCtx[CT_TOT], TT_OK)
	Else
		fIncluiBem(nX, aLin1, aLin3, aFor, cBase, cAviso, aCtx)
	EndIf

Return

/*/{Protheus.doc} fUneBem
	Etapas 0 a 2 do bem: caso 1:N (pergunta 2), união com o SN3, bem já importado (pergunta 20) e código
	bloqueado por possível duplicidade com bem de código SAP inválido.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param nX, numeric, posição da linha no SN1
	@param aLin1, array, linha do SN1
	@param aCtx, array, contexto do processamento (posições CT_*)
	@param aLin3, array, (referência) linha do SN3 unida
	@param cAviso, character, (referência) aviso para o resultado
	@param cMotivo, character, (referência) motivo de rejeição
	@return logical, .F. se a linha já foi registrada e não deve seguir
	/*/
Static Function fUneBem(nX, aLin1, aCtx, aLin3, cAviso, cMotivo)

	Local jCab1   := aCtx[CT_CAB1]
	Local cCodSAP := fVal(aLin1, jCab1, C1_CODSAP)
	Local cSubNum := fVal(aLin1, jCab1, C1_SUBNUM)
	Local cChave  := cCodSAP + "|" + cSubNum
	Local nPos3   := 0

	// 0. casos 1:N (pergunta 2): modelo 1:1 da CAOA - sub-número diferente de 0 não é importado
	If ValType(aCtx[CT_GRP1N][cCodSAP]) == "C"
		If Val(cSubNum) != 0
			aCtx[CT_TOT][TT_SUBREJ]++
			fRegistra("SN1", nX + 1, "", "", aLin1, jCab1, ST_REJEITADO, "1:N - código SAP com mais de um sub-número (" + ;
			          aCtx[CT_GRP1N][cCodSAP] + ") - sub-número " + cSubNum + " não importado, requer definição da CAOA", aCtx[CT_TOT], TT_REJ)
			Return .F.
		EndIf
		cAviso := "AVISO 1:N - código SAP com mais de um sub-número (" + aCtx[CT_GRP1N][cCodSAP] + ") - importado só o sub-número 0"
	EndIf

	// 1. união SN1 x SN3
	If ValType(aCtx[CT_IDX3][cChave]) == "N"
		nPos3 := aCtx[CT_IDX3][cChave]
	EndIf
	If aCtx[CT_QTD1][cChave] > 1
		cMotivo := "Chave código+sub-número repetida no SN1"
	ElseIf nPos3 == 0
		cMotivo := "Bem sem registro correspondente no SN3"
	ElseIf nPos3 == -1
		cMotivo := "Chave código+sub-número repetida no SN3"
	Else
		aLin3 := aCtx[CT_SN3][nPos3]
		aCtx[CT_USADO3][nPos3] := .T.
	EndIf

	// 2. já importado em rodada anterior (pergunta 20): ignora sem duplicar
	If Empty(cMotivo) .And. ValType(aCtx[CT_IMPORT][cCodSAP]) == "C"
		fRegistra("SN1", nX + 1, "", ITEM_BEM, aLin1, jCab1, ST_EXISTE, fMsgExiste(cCodSAP, aCtx[CT_IMPORT][cCodSAP]), aCtx[CT_TOT], TT_EXISTE)
		Return .F.
	EndIf

	// 2.1 candidato a bem do SN1 com código inválido não resolvido: não importa (evita duplicidade)
	If Empty(cMotivo) .And. ValType(aCtx[CT_BLOQ][cCodSAP]) == "C"
		fRegistra("SN1", nX + 1, "", "", aLin1, jCab1, ST_BLOQ, "Possível duplicidade com o bem " + aCtx[CT_BLOQ][cCodSAP] + ;
		          " do SN1, de código SAP inválido - requer análise manual", aCtx[CT_TOT], TT_REJ)
		Return .F.
	EndIf

Return .T.

/*/{Protheus.doc} fFornec
	Etapa 3 (pergunta 15): código SAP do fornecedor informado e não encontrado no SA2 = bem não importado;
	bem sem código de fornecedor na planilha é importado sem fornecedor.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aLin1, array, linha do SN1
	@param aCtx, array, contexto do processamento (posições CT_*)
	@param aFor, array, (referência) {A2_COD, A2_LOJA}
	@return character, motivo de rejeição; vazio = ok
	/*/
Static Function fFornec(aLin1, aCtx, aFor)

	Local cForSAP := fVal(aLin1, aCtx[CT_CAB1], C1_FORSAP)
	Local cMotivo := ""

	If !Empty(cForSAP)
		aFor := fBuscaFor(cForSAP, aCtx[CT_TAMFOR])
		If Empty(aFor[1])
			cMotivo := "Fornecedor SAP " + cForSAP + " não encontrado no cadastro de fornecedores (A2_XCDSAP)"
		EndIf
	EndIf

Return cMotivo

/*/{Protheus.doc} fCodBem
	Etapa 4 (pergunta 1): código do bem pelo U_fGatSN1 (grupo + sequencial). O grupo precisa ter o tamanho
	exato do N1_GRUPO: mais curto, o fGatSN1 não acha a numeração existente e devolve sempre o sequencial
	000001. Código gerado que já existe no SN1 é rejeitado.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aLin1, array, linha do SN1
	@param aCtx, array, contexto do processamento (posições CT_*)
	@param cBase, character, (referência) código do bem gerado
	@return character, motivo de rejeição; vazio = ok
	/*/
Static Function fCodBem(aLin1, aCtx, cBase)

	Local cGrupo  := fVal(aLin1, aCtx[CT_CAB1], C1_GRUPO)
	Local cMotivo := fGrpTam(aLin1, aCtx)

	If Empty(cMotivo)
		cBase := AllTrim(U_fGatSN1(cGrupo))
		If Empty(cBase)
			cMotivo := "Não foi possível gerar o código do bem para o grupo " + cGrupo
		ElseIf fExisteBem(cBase, ITEM_BEM, aCtx[CT_TAMBASE])
			cMotivo := "Código gerado pelo fGatSN1 (" + cBase + ") já existe no SN1"
			cBase   := ""
		EndIf
	EndIf

Return cMotivo

/*/{Protheus.doc} fGrpTam
	O grupo precisa ter o tamanho exato do N1_GRUPO: mais curto, o fGatSN1 não acha a numeração existente
	e devolve sempre o sequencial 000001.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aLin1, array, linha do SN1
	@param aCtx, array, contexto do processamento (posições CT_*)
	@return character, motivo de rejeição; vazio = ok
	/*/
Static Function fGrpTam(aLin1, aCtx)

	Local cGrupo  := fVal(aLin1, aCtx[CT_CAB1], C1_GRUPO)
	Local cMotivo := ""

	If Len(cGrupo) != aCtx[CT_TAMGRP]
		cMotivo := "Grupo '" + cGrupo + "' com tamanho diferente do N1_GRUPO (" + cValToChar(aCtx[CT_TAMGRP]) + ")"
	EndIf

Return cMotivo

/*/{Protheus.doc} fAvisoChapa
	Pendente perguntas 12/13: número de inventário maior que o campo da plaqueta (N1_CHAPA) é gravado em
	branco (fMontaSN1). Acrescenta o aviso ao resultado do bem, para não passar despercebido.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aLin1, array, linha do SN1
	@param aCtx, array, contexto do processamento (posições CT_*)
	@param cAviso, character, avisos já existentes do bem
	@return character, avisos do bem
	/*/
Static Function fAvisoChapa(aLin1, aCtx, cAviso)

	Local cChapa := fVal(aLin1, aCtx[CT_CAB1], C1_INVENT)
	Local cRet   := cAviso

	If Len(cChapa) > aCtx[CT_TAMCHAPA]
		If !Empty(cRet)
			cRet += " | "
		EndIf
		cRet += "AVISO plaqueta: número de inventário " + cChapa + " maior que o N1_CHAPA (" + ;
		        cValToChar(aCtx[CT_TAMCHAPA]) + ") - gravado em branco, pendente perguntas 12/13"
	EndIf

Return cRet

/*/{Protheus.doc} fExisteBem
	Indica se o bem (filial + código + item) existe no SN1. Define o índice 1 antes do dbSeek e devolve a
	área do SN1 como estava (o ExecAuto da ATFA012 pode deixar outra ordem ativa entre um bem e outro).
	@type  Static Function
	@author Ronaldo Dantas (QA)
	@since 17/12/2026
	@param cBase, character, código do bem
	@param cItem, character, item do bem
	@param nTamBase, numeric, tamanho do N1_CBASE
	@return logical, .T. se o bem existe
	/*/
Static Function fExisteBem(cBase, cItem, nTamBase)

	Local aArSN1 := FWGetArea("SN1")
	Local lRet   := .F.

	SN1->(dbSetOrder(1)) // N1_FILIAL+N1_CBASE+N1_ITEM
	lRet := SN1->(dbSeek(FWxFilial("SN1") + PadR(cBase, nTamBase) + cItem))
	FWRestArea(aArSN1)

Return lRet

/*/{Protheus.doc} fIncluiBem
	Etapas 5 e 6: monta os arrays e inclui o bem pela ATFA012 (MSExecAuto) e a descrição estendida (SN2) na
	mesma transação. Depois do ExecAuto sem erro, confere no SN1 que o bem foi gravado antes de gravar a SN2
	(pela chave do bem, sem depender do registro posicionado pela rotina padrão). As perguntas da ATFA012
	seguem o perfil de quem executa, como no fonte original (o 4º parâmetro antigo era descartado pelo bloco
	do MSExecAuto, que só repassa três): definir os valores é pendência de regra (ver relatório de QA).
	Erro de execução (error.log) segue o tratamento padrão do Protheus de propósito: ele encerra a execução
	sem confirmar a transação aberta do bem. Um ErrorBlock com Break dentro de Begin Transaction faria o
	End Transaction confirmar o bem pela metade.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param nX, numeric, posição da linha no SN1
	@param aLin1, array, linha do SN1
	@param aLin3, array, linha do SN3
	@param aFor, array, {A2_COD, A2_LOJA}
	@param cBase, character, código do bem
	@param cAviso, character, aviso para o resultado (ex.: 1:N)
	@param aCtx, array, contexto do processamento (posições CT_*)
	/*/
Static Function fIncluiBem(nX, aLin1, aLin3, aFor, cBase, cAviso, aCtx)

	Local jCab1     := aCtx[CT_CAB1]
	Local cDescri   := fDescricao(fVal(aLin1, jCab1, C1_DESCRIC), fVal(aLin3, aCtx[CT_CAB3], C3_DESCCOMP))
	Local aCab      := fMontaSN1(aLin1, jCab1, cBase, ITEM_BEM, cDescri, aCtx[CT_TAMDESC], aCtx[CT_TAMCHAPA], aFor)
	Local aItens    := fMontaSN3(aLin3, aCtx[CT_CAB3], cBase, ITEM_BEM, cDescri, aCtx[CT_TAMHIST])
	Local lAchouSN1 := .T.
	Local lGerouSN2 := .T.

	lMsErroAuto := .F.

	Begin Transaction

		lMsHelpAuto := .T.
		MSExecAuto({|x, y, z| Atfa012(x, y, z)}, aCab, aItens, 3)
		lMsHelpAuto := .F.

		If lMsErroAuto
			DisarmTransaction()
		Else
			lAchouSN1 := fExisteBem(cBase, ITEM_BEM, aCtx[CT_TAMBASE])
			If lAchouSN1
				lGerouSN2 := fGravaSN2(cBase, ITEM_BEM, cDescri, aCtx[CT_TAMDESC])
			EndIf
			If !lAchouSN1 .Or. !lGerouSN2
				DisarmTransaction()
			EndIf
		EndIf

	End Transaction

	If lMsErroAuto
		fRegistra("SN1", nX + 1, cBase, ITEM_BEM, aLin1, jCab1, ST_ERRO, fErroAuto(aCtx[CT_GETLOG]), aCtx[CT_TOT], TT_ERRO)
	ElseIf !lAchouSN1
		fRegistra("SN1", nX + 1, cBase, ITEM_BEM, aLin1, jCab1, ST_ERRO, "A ATFA012 não acusou erro, mas o bem não foi encontrado no SN1; inclusão desfeita", aCtx[CT_TOT], TT_ERRO)
	ElseIf !lGerouSN2
		fRegistra("SN1", nX + 1, cBase, ITEM_BEM, aLin1, jCab1, ST_ERRO, "Falha ao gravar a descrição estendida (SN2); inclusão desfeita", aCtx[CT_TOT], TT_ERRO)
	Else
		aCtx[CT_IMPORT][fVal(aLin1, jCab1, C1_CODSAP)] := cBase + "/" + ITEM_BEM
		fRegistra("SN1", nX + 1, cBase, ITEM_BEM, aLin1, jCab1, ST_OK, cAviso, aCtx[CT_TOT], TT_OK)
	EndIf

Return

/*/{Protheus.doc} fOrfaos
	Registra as linhas do SN3 sem bem correspondente no SN1.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aSN3, array, linhas do SN3
	@param jCab3, json, cabeçalho do SN3
	@param jQtd1, json, chave -> quantidade no SN1
	@param aUsado3, array, linha do SN3 já unida a um bem
	@param aTot, array, totalizadores (posições TT_*)
	/*/
Static Function fOrfaos(aSN3, jCab3, jQtd1, aUsado3, aTot)

	Local cChave := ""
	Local nX     := 0

	For nX := 1 To Len(aSN3)
		If !aUsado3[nX]
			cChave := fVal(aSN3[nX], jCab3, C3_CODSAP) + "|" + fVal(aSN3[nX], jCab3, C3_SUBNUM)
			If ValType(jQtd1[cChave]) != "N"
				fRegistra("SN3", nX + 1, "", "", aSN3[nX], jCab3, ST_ORFAO, "Registro do SN3 sem bem correspondente no SN1", aTot, TT_ORFAO)
			EndIf
		EndIf
	Next nX

Return

/*/{Protheus.doc} fResumo
	Monta o resumo da execução (tela e log) e registra os totais no console (FWLogMsg).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aTot, array, totalizadores (posições TT_*)
	@param nQtd1N, numeric, códigos SAP 1:N
	@param cResInv, character, resumo dos códigos SAP inválidos
	@param lSimula, logical, simulação da carga
	/*/
Static Function fResumo(aTot, nQtd1N, cResInv, lSimula)

	Local cTitulo := ""
	Local cLblOk  := "Importados ..................: "

	If lSimula
		cTitulo := "SIMULAÇÃO DA CARGA - nenhum registro foi gravado." + CRLF
		cLblOk  := "Seriam importados ...........: "
	EndIf

	cResumo := cTitulo + "Filial ......................: " + cFilAnt + ;
	           CRLF + "Bens lidos (SN1) ............: " + cValToChar(aTot[TT_LIDOS]) + ;
	           CRLF + cLblOk + cValToChar(aTot[TT_OK]) + ;
	           CRLF + "Rejeitados na pré-validação .: " + cValToChar(aTot[TT_REJ]) + ;
	           CRLF + "Erro no ExecAuto ............: " + cValToChar(aTot[TT_ERRO]) + ;
	           CRLF + "Já importados (ignorados) ...: " + cValToChar(aTot[TT_EXISTE]) + ;
	           CRLF + "Órfãos no SN3 ...............: " + cValToChar(aTot[TT_ORFAO]) + ;
	           CRLF + "Códigos SAP 1:N encontrados .: " + cValToChar(nQtd1N) + ;
	           CRLF + "Sub-números rejeitados (1:N) : " + cValToChar(aTot[TT_SUBREJ]) + " (incluídos nos rejeitados)" + ;
	           cResInv

	fLog(CRLF + cResumo + CRLF + "Fim: " + DToC(Date()) + " " + Time())

	FWLogMsg("INFO", , "ATF", "fIMPATF", , "01", cTitulo + "Lidos: " + cValToChar(aTot[TT_LIDOS]) + " | " + AllTrim(StrTran(cLblOk, ".", "")) + " " + cValToChar(aTot[TT_OK]) + ;
	         " | Rejeitados: " + cValToChar(aTot[TT_REJ]) + " | Erros: " + cValToChar(aTot[TT_ERRO]) + ;
	         " | Já importados: " + cValToChar(aTot[TT_EXISTE]) + " | Órfãos SN3: " + cValToChar(aTot[TT_ORFAO]), 0, 0, {})

Return

/*/{Protheus.doc} fMsgExiste
	Mensagem do bem já importado. Avisa quando o código SAP está no SN1 com item diferente de 0001 ou em
	mais de um bem (indício de 1:N gravado anteriormente).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cCodSAP, character, código SAP
	@param cGravado, character, bem(ns) já gravado(s): "CBASE/ITEM" separados por " + "
	@return character, mensagem para o log
	/*/
Static Function fMsgExiste(cCodSAP, cGravado)

	Local cRet := "Bem já importado (N1_XCODSAP " + cCodSAP + " gravado como " + cGravado + ") - ignorado"

	If " + " $ cGravado
		cRet += " | AVISO 1:N - código SAP em mais de um bem no SN1"
	ElseIf !("/0001" $ cGravado)
		cRet += " | AVISO 1:N - código SAP gravado com item diferente de 0001"
	EndIf

Return cRet

/*/{Protheus.doc} fCarregaImp
	Carrega os bens já existentes na filial com código SAP (N1_XCODSAP), para que o reprocessamento ignore
	o que já foi importado (pergunta 20). O N1_CBASE é gerado pelo fGatSN1 e muda a cada rodada, por isso
	a chave é o código SAP (modelo 1:1 - pergunta 2). Registros excluídos não entram (podem ser importados de novo).
	Código SAP que não é só dígitos (ex.: 2,0123E+12, gravado em notação científica por CSV salvo no Excel)
	não entra na lista: o bem vai para aInval, com os dados usados no cruzamento com o arquivo (fAnaInval).
	O valor original (SN3 tipo 01) é lido só para os bens com código inválido, pelo índice 1 do SN3.
	Sem %nolock%: banco Oracle (MVCC), leitura não bloqueia.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param jImport, json, (saída) N1_XCODSAP -> "N1_CBASE/N1_ITEM" (mais de um bem: separados por " + ")
	@param aInval, array, (saída) bens com código SAP inválido (posições IV_*)
	@history 17/12/2026, Samuel de Vincenzo, Bens com código inválido carregados para análise (aInval).
	@history 17/12/2026, Ronaldo Dantas (QA), Log separa códigos válidos e inválidos (antes o total "já existentes"
	         somava os dois); índice do SN3 definido antes do dbSeek e áreas devolvidas como estavam.
	/*/
Static Function fCarregaImp(jImport, aInval)

	Local aArea  := FWGetArea()
	Local aArSN3 := FWGetArea("SN3")
	Local cAls   := GetNextAlias()
	Local cCod   := ""
	Local cChave := ""
	Local nQtd   := 0
	Local nVorig := 0
	Local nX     := 0

	BeginSql Alias cAls
		SELECT SN1.N1_XCODSAP, SN1.N1_ITEM, SN1.N1_CBASE, SN1.N1_GRUPO, SN1.N1_DESCRIC, SN1.N1_AQUISIC,
		       SN1.N1_CHAPA, SN1.R_E_C_N_O_ RECSN1
		  FROM %table:SN1% SN1
		 WHERE SN1.N1_FILIAL  = %xFilial:SN1%
		   AND SN1.N1_XCODSAP <> ' '
		   AND SN1.%notDel%
		 ORDER BY SN1.N1_CBASE, SN1.N1_ITEM
	EndSql

	Do While !(cAls)->(EoF())
		cCod := AllTrim((cAls)->N1_XCODSAP)
		If !fSoDigito(cCod)
			AAdd(aInval, {(cAls)->N1_CBASE, (cAls)->N1_ITEM, cCod, AllTrim((cAls)->N1_GRUPO), AllTrim((cAls)->N1_DESCRIC), ;
			              (cAls)->N1_AQUISIC, 0, AllTrim((cAls)->N1_CHAPA), (cAls)->RECSN1, ;
			              Left(fNormCab((cAls)->N1_DESCRIC), 20), "FORA", "", "", {}})
		ElseIf ValType(jImport[cCod]) == "C"
			jImport[cCod] := jImport[cCod] + " + " + AllTrim((cAls)->N1_CBASE) + "/" + (cAls)->N1_ITEM
			nQtd++
		Else
			jImport[cCod] := AllTrim((cAls)->N1_CBASE) + "/" + (cAls)->N1_ITEM
			nQtd++
		EndIf
		(cAls)->(dbSkip())
	EndDo
	(cAls)->(dbCloseArea())

	// valor original (SN3 tipo 01) só dos bens com código inválido, usado no cruzamento com o arquivo
	SN3->(dbSetOrder(1)) // N3_FILIAL+N3_CBASE+N3_ITEM+...
	For nX := 1 To Len(aInval)
		cChave := FWxFilial("SN3") + aInval[nX][IV_BASE] + aInval[nX][IV_ITEM]
		SN3->(dbSeek(cChave))
		Do While !SN3->(EoF()) .And. SN3->(N3_FILIAL + N3_CBASE + N3_ITEM) == cChave
			If SN3->N3_TIPO == "01"
				nVorig := Round(SN3->N3_VORIG1, 2)
				aInval[nX][IV_VORIG] := Max(aInval[nX][IV_VORIG], nVorig)
			EndIf
			SN3->(dbSkip())
		EndDo
	Next nX

	FWRestArea(aArSN3)
	FWRestArea(aArea)

	fLog("Bens com código SAP válido já existentes na filial: " + cValToChar(nQtd))
	If Len(aInval) > 0
		fLog("Bens com código SAP INVÁLIDO no SN1 (não numérico, ex.: notação científica do Excel): " + cValToChar(Len(aInval)))
	EndIf

Return

/*/{Protheus.doc} fAnaInval
	Cruza os bens do SN1 com código SAP inválido com as linhas do arquivo para identificar o código correto.
	Candidatos: linhas do SN1.csv com sub-número 0, código numérico, chave única no SN1 e no SN3 e código
	ainda não existente no SN1. O grupo (Classe) precisa ser igual ao N1_GRUPO. Regras, nesta ordem:
	1) plaqueta (N1_CHAPA = Número de Inventário) com 1 candidato e valor ou data iguais;
	2) data de aquisição + valor original com 1 candidato;
	3) valor original + início da descrição (20 posições normalizadas) com 1 candidato;
	4) data + valor com vários candidatos: bens idênticos. Se a quantidade de bens e de candidatos livres
	   for igual, são pareados pela ordem (CBASE x código SAP); senão, análise manual;
	5) só o valor coincide: análise manual; nada coincide: bem fora do arquivo.
	Código escolhido por mais de um bem vai para análise manual. Nada é gravado aqui.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aInval, array, (entrada/saída) bens com código inválido (posições IV_*)
	@param aSN1, array, linhas do SN1.csv
	@param jCab1, json, cabeçalho do SN1
	@param aSN3, array, linhas do SN3.csv
	@param jCab3, json, cabeçalho do SN3
	@param jIdx3, json, chave -> posição no SN3 (-1 = repetida)
	@param jQtd1, json, chave -> quantidade no SN1
	@param jImport, json, códigos SAP válidos já existentes no SN1
	@return array, {corrigíveis, análise manual, fora do arquivo}
	/*/
Static Function fAnaInval(aInval, aSN1, jCab1, aSN3, jCab3, jIdx3, jQtd1, jImport)

	Local aCand   := {}
	Local aGrpLst := {}                   // listas de candidatos por grupo
	Local aIdx    := {}
	Local aC1     := {}
	Local aC2     := {}
	Local aC3     := {}
	Local aCV     := {}
	Local aGrpBem := {}                   // {chave, {posições em aInval}} - bens idênticos
	Local aLivre  := {}
	Local aLin3   := {}
	Local aRet    := {0, 0, 0}
	Local jPorGrp := JsonObject():New()   // grupo -> posição em aGrpLst
	Local jChvGrp := JsonObject():New()   // chave grupo|data|valor -> posição em aGrpBem
	Local jCnt    := JsonObject():New()   // código escolhido -> quantidade de bens
	Local jUsado  := JsonObject():New()   // código já atribuído
	Local cCod    := ""
	Local cSub    := ""
	Local cChave  := ""
	Local cGrupo  := ""
	Local lVal    := .F.
	Local lDt     := .F.
	Local nX      := 0
	Local nY      := 0
	Local nP      := 0

	// ---- candidatos do arquivo, agrupados por grupo (Classe) ----
	For nX := 1 To Len(aSN1)
		cCod   := fVal(aSN1[nX], jCab1, C1_CODSAP)
		cSub   := fVal(aSN1[nX], jCab1, C1_SUBNUM)
		cChave := cCod + "|" + cSub
		If Val(cSub) == 0 .And. fSoDigito(cCod) .And. ValType(jImport[cCod]) != "C" .And. ;
		   jQtd1[cChave] == 1 .And. ValType(jIdx3[cChave]) == "N" .And. jIdx3[cChave] > 0
			aLin3  := aSN3[jIdx3[cChave]]
			cGrupo := fVal(aSN1[nX], jCab1, C1_GRUPO)
			AAdd(aCand, {cCod, cGrupo, DToS(fData(fVal(aSN1[nX], jCab1, C1_AQUISIC))), ;
			             Round(fNum(fVal(aLin3, jCab3, C3_VORIG1)), 2), fVal(aSN1[nX], jCab1, C1_INVENT), ;
			             Left(fNormCab(fVal(aSN1[nX], jCab1, C1_DESCRIC)), 20)})
			If ValType(jPorGrp[cGrupo]) != "N"
				AAdd(aGrpLst, {})
				jPorGrp[cGrupo] := Len(aGrpLst)
			EndIf
			AAdd(aGrpLst[jPorGrp[cGrupo]], Len(aCand))
		EndIf
	Next nX

	// ---- regras 1 a 3 e 5, bem a bem ----
	For nX := 1 To Len(aInval)
		aC1 := {}
		aC2 := {}
		aC3 := {}
		aCV := {}
		aIdx := {}
		If ValType(jPorGrp[aInval[nX][IV_GRUPO]]) == "N"
			aIdx := aGrpLst[jPorGrp[aInval[nX][IV_GRUPO]]]
		EndIf
		For nY := 1 To Len(aIdx)
			nP   := aIdx[nY]
			lVal := Abs(aCand[nP][CD_VAL] - aInval[nX][IV_VORIG]) < 0.001
			lDt  := aCand[nP][CD_DT] == aInval[nX][IV_AQUIS]
			If !Empty(aInval[nX][IV_CHAPA]) .And. aCand[nP][CD_INV] == aInval[nX][IV_CHAPA] .And. (lVal .Or. lDt)
				AAdd(aC1, nP)
			EndIf
			If lDt .And. lVal
				AAdd(aC2, nP)
			EndIf
			If lVal .And. aCand[nP][CD_D20] == aInval[nX][IV_D20]
				AAdd(aC3, nP)
			EndIf
			If lVal
				AAdd(aCV, aCand[nP][CD_COD])
			EndIf
		Next nY

		If Len(aC1) == 1
			aInval[nX][IV_STATUS] := "CORRIGIVEL"
			aInval[nX][IV_NOVO]   := aCand[aC1[1]][CD_COD]
			aInval[nX][IV_CRIT]   := "plaqueta + valor/data"
		ElseIf Len(aC2) == 1
			aInval[nX][IV_STATUS] := "CORRIGIVEL"
			aInval[nX][IV_NOVO]   := aCand[aC2[1]][CD_COD]
			aInval[nX][IV_CRIT]   := "data de aquisição + valor"
		ElseIf Len(aC3) == 1
			aInval[nX][IV_STATUS] := "CORRIGIVEL"
			aInval[nX][IV_NOVO]   := aCand[aC3[1]][CD_COD]
			aInval[nX][IV_CRIT]   := "descrição + valor"
		ElseIf Len(aC2) > 1
			aInval[nX][IV_STATUS] := "GRUPO"
			cChave := aInval[nX][IV_GRUPO] + "|" + aInval[nX][IV_AQUIS] + "|" + Str(aInval[nX][IV_VORIG], 17, 2)
			If ValType(jChvGrp[cChave]) != "N"
				AAdd(aGrpBem, {cChave, {}})
				jChvGrp[cChave] := Len(aGrpBem)
			EndIf
			AAdd(aGrpBem[jChvGrp[cChave]][2], nX)
		ElseIf Len(aCV) > 0
			aInval[nX][IV_STATUS] := "MANUAL"
			aInval[nX][IV_CRIT]   := "só o valor coincide com linha(s) do arquivo"
			aInval[nX][IV_CANDS]  := aCV
		EndIf

		If aInval[nX][IV_STATUS] == "CORRIGIVEL"
			If ValType(jCnt[aInval[nX][IV_NOVO]]) == "N"
				jCnt[aInval[nX][IV_NOVO]] := jCnt[aInval[nX][IV_NOVO]] + 1
			Else
				jCnt[aInval[nX][IV_NOVO]] := 1
			EndIf
		EndIf
	Next nX

	// ---- código escolhido por mais de um bem: análise manual ----
	For nX := 1 To Len(aInval)
		If aInval[nX][IV_STATUS] == "CORRIGIVEL"
			If jCnt[aInval[nX][IV_NOVO]] > 1
				aInval[nX][IV_STATUS] := "MANUAL"
				aInval[nX][IV_CANDS]  := {aInval[nX][IV_NOVO]}
				aInval[nX][IV_CRIT]   := "código " + aInval[nX][IV_NOVO] + " identificado para mais de um bem"
				aInval[nX][IV_NOVO]   := ""
			Else
				jUsado[aInval[nX][IV_NOVO]] := .T.
			EndIf
		EndIf
	Next nX

	// ---- regra 4: bens idênticos (mesmo grupo, data e valor) ----
	For nX := 1 To Len(aGrpBem)
		nP     := aGrpBem[nX][2][1]       // primeiro bem do conjunto (todos têm grupo, data e valor iguais)
		aLivre := {}
		aIdx   := aGrpLst[jPorGrp[aInval[nP][IV_GRUPO]]]
		For nY := 1 To Len(aIdx)
			If aCand[aIdx[nY]][CD_DT] == aInval[nP][IV_AQUIS] .And. ;
			   Abs(aCand[aIdx[nY]][CD_VAL] - aInval[nP][IV_VORIG]) < 0.001 .And. ;
			   ValType(jUsado[aCand[aIdx[nY]][CD_COD]]) != "L"
				AAdd(aLivre, aCand[aIdx[nY]][CD_COD])
			EndIf
		Next nY
		ASort(aLivre)
		For nY := 1 To Len(aGrpBem[nX][2])
			nP := aGrpBem[nX][2][nY]
			If Len(aLivre) == Len(aGrpBem[nX][2])
				aInval[nP][IV_STATUS] := "CORRIGIVEL"
				aInval[nP][IV_NOVO]   := aLivre[nY]
				aInval[nP][IV_CRIT]   := "bens idênticos (mesmo grupo, data e valor) - pareados pela ordem do código"
				jUsado[aLivre[nY]]    := .T.
			Else
				aInval[nP][IV_STATUS] := "MANUAL"
				aInval[nP][IV_CRIT]   := cValToChar(Len(aGrpBem[nX][2])) + " bens idênticos no SN1 e " + ;
				                         cValToChar(Len(aLivre)) + " candidato(s) livre(s) no arquivo"
				aInval[nP][IV_CANDS]  := aClone(aLivre)
			EndIf
		Next nY
	Next nX

	For nX := 1 To Len(aInval)
		If aInval[nX][IV_STATUS] == "CORRIGIVEL"
			aRet[1]++
		ElseIf aInval[nX][IV_STATUS] == "MANUAL"
			aRet[2]++
		Else
			aRet[3]++
		EndIf
	Next nX

	FreeObj(jPorGrp)
	FreeObj(jChvGrp)
	FreeObj(jCnt)
	FreeObj(jUsado)

Return aRet

/*/{Protheus.doc} fCorrInval
	Grava o código SAP identificado (fAnaInval) no N1_XCODSAP e no N3_XCODSAP dos bens corrigíveis, uma
	transação por bem. Só grava se o bem não foi excluído e ainda tem o código inválido lido na análise; se o
	SN1 ou algum registro do SN3 estiver bloqueado, a transação é desfeita e o bem vai para análise manual. O bem corrigido
	passa a constar como já importado (jImport). O código anterior fica registrado no log (fRelInval).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aInval, array, (entrada/saída) bens com código inválido (posições IV_*)
	@param jImport, json, (saída) códigos SAP já existentes no SN1
	@history 17/12/2026, Ronaldo Dantas (QA), Bem sem nenhum registro no SN3 não é corrigido (antes o SN1 era
	         gravado sozinho, o que contrariava a regra "SN1 e SN3 nunca ficam diferentes"); vai para análise
	         manual com o motivo. Áreas do SN1 e do SN3 devolvidas como estavam.
	/*/
Static Function fCorrInval(aInval, jImport)

	Local aArSN1 := FWGetArea("SN1")
	Local aArSN3 := FWGetArea("SN3")
	Local cChave := ""
	Local cFalha := ""
	Local nSN3   := 0
	Local nX     := 0
	Local lOk    := .F.
	Local lBemOk := .F.

	SN3->(dbSetOrder(1)) // N3_FILIAL+N3_CBASE+N3_ITEM+...

	For nX := 1 To Len(aInval)
		If aInval[nX][IV_STATUS] != "CORRIGIVEL"
			Loop
		EndIf
		lOk    := .F.
		nSN3   := 0
		cFalha := "bem excluído, alterado ou bloqueado por outro usuário"
		SN1->(dbGoTo(aInval[nX][IV_RECNO]))
		cChave := FWxFilial("SN3") + SN1->N1_CBASE + SN1->N1_ITEM
		// só corrige se o bem ainda existe, continua com o código inválido lido na análise e tem SN3
		lBemOk := !SN1->(EoF()) .And. !SN1->(Deleted()) .And. AllTrim(SN1->N1_XCODSAP) == aInval[nX][IV_COD]
		If lBemOk .And. !SN3->(dbSeek(cChave))
			cFalha := "bem sem registro no SN3"
		ElseIf lBemOk
			Begin Transaction
				lOk := RecLock("SN1", .F.)
				If lOk
					SN1->N1_XCODSAP := aInval[nX][IV_NOVO]
					SN1->(MsUnlock())
					SN3->(dbSeek(cChave))
					Do While lOk .And. !SN3->(EoF()) .And. SN3->(N3_FILIAL + N3_CBASE + N3_ITEM) == cChave
						If RecLock("SN3", .F.)
							SN3->N3_XCODSAP := aInval[nX][IV_NOVO]
							SN3->(MsUnlock())
							nSN3++
						Else
							lOk := .F.   // SN3 bloqueado: desfaz o bem inteiro (SN1 e SN3 nunca ficam diferentes)
						EndIf
						SN3->(dbSkip())
					EndDo
				EndIf
				If !lOk
					DisarmTransaction()
				EndIf
			End Transaction
		EndIf

		If lOk
			aInval[nX][IV_STATUS] := "CORRIGIDO"
			aInval[nX][IV_CRIT]   := aInval[nX][IV_CRIT] + " - registros do SN3 atualizados: " + cValToChar(nSN3)
			jImport[aInval[nX][IV_NOVO]] := AllTrim(aInval[nX][IV_BASE]) + "/" + aInval[nX][IV_ITEM]
		Else
			aInval[nX][IV_STATUS] := "MANUAL"
			aInval[nX][IV_CANDS]  := {aInval[nX][IV_NOVO]}
			aInval[nX][IV_CRIT]   := "não foi possível gravar a correção para o código " + aInval[nX][IV_NOVO] + ;
			                         " (" + cFalha + ") - nada foi alterado"
		EndIf
	Next nX

	FWRestArea(aArSN3)
	FWRestArea(aArSN1)

Return

/*/{Protheus.doc} fBloqueia
	Bloqueia, para esta importação, os códigos SAP do arquivo candidatos a bens em análise manual,
	para não duplicá-los.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aInval, array, bens com código inválido (posições IV_*)
	@param jBloq, json, (saída) código SAP do arquivo -> bem do SN1 ("CBASE/ITEM")
	/*/
Static Function fBloqueia(aInval, jBloq)

	Local nX := 0
	Local nY := 0

	For nX := 1 To Len(aInval)
		If aInval[nX][IV_STATUS] == "MANUAL"
			For nY := 1 To Len(aInval[nX][IV_CANDS])
				jBloq[aInval[nX][IV_CANDS][nY]] := AllTrim(aInval[nX][IV_BASE]) + "/" + aInval[nX][IV_ITEM]
			Next nY
		EndIf
	Next nX

Return

/*/{Protheus.doc} fRelInval
	Grava no log e no arquivo de resultado a situação de cada bem com código SAP inválido.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aInval, array, bens com código inválido (posições IV_*)
	@return character, resumo para a tela
	/*/
Static Function fRelInval(aInval)

	Local aQtd    := {0, 0, 0, 0}   // corrigidos, corrigíveis (não gravados), análise manual, fora do arquivo
	Local cStatus := ""
	Local cMotivo := ""
	Local cDados  := ""
	Local cCands  := ""
	Local nX      := 0
	Local nY      := 0

	fLog("BENS COM CÓDIGO SAP INVÁLIDO NO SN1:")
	For nX := 1 To Len(aInval)
		cDados := "Grupo " + aInval[nX][IV_GRUPO] + " - " + aInval[nX][IV_DESC] + " - Aquisição " + ;
		          fDtBr(aInval[nX][IV_AQUIS]) + " - Valor " + cValToChar(aInval[nX][IV_VORIG])
		If aInval[nX][IV_STATUS] == "CORRIGIDO"
			cStatus := ST_INV_CORR
			cMotivo := "Corrigido de " + aInval[nX][IV_COD] + " para " + aInval[nX][IV_NOVO] + " (" + aInval[nX][IV_CRIT] + ")"
			aQtd[1]++
		ElseIf aInval[nX][IV_STATUS] == "CORRIGIVEL"
			cStatus := ST_INV_SIM
			cMotivo := "Seria corrigido de " + aInval[nX][IV_COD] + " para " + aInval[nX][IV_NOVO] + " (" + aInval[nX][IV_CRIT] + ")"
			aQtd[2]++
		ElseIf aInval[nX][IV_STATUS] == "MANUAL"
			cCands := ""
			For nY := 1 To Len(aInval[nX][IV_CANDS])
				If nY > 1
					cCands += ", "
				EndIf
				cCands += aInval[nX][IV_CANDS][nY]
			Next nY
			cStatus := ST_INV_MAN
			cMotivo := "Análise manual: " + aInval[nX][IV_CRIT]
			If !Empty(cCands)
				cMotivo += " - candidatos no arquivo (não serão importados): " + cCands
			EndIf
			aQtd[3]++
		Else
			cStatus := ST_INV_FORA
			cMotivo := "Bem não encontrado no arquivo (sem risco de duplicar nesta carga) - código SAP continua inválido"
			aQtd[4]++
		EndIf
		cMotivo := StrTran(cDados + " | " + cMotivo, ";", ",")
		fResultado("SN1_BASE;0;" + fXls(AllTrim(aInval[nX][IV_BASE])) + ";" + fXls(aInval[nX][IV_ITEM]) + ";" + ;
		           fXls(StrTran(aInval[nX][IV_COD], ";", ",")) + ";;" + cStatus + ";" + cMotivo)
		fLog("  CBASE " + AllTrim(aInval[nX][IV_BASE]) + "/" + aInval[nX][IV_ITEM] + " | N1_XCODSAP '" + ;
		     aInval[nX][IV_COD] + "' | " + cStatus + " | " + cMotivo)
	Next nX

Return CRLF + "Código SAP inválido no SN1 ...: " + cValToChar(Len(aInval)) + ;
       CRLF + "  corrigidos .................: " + cValToChar(aQtd[1]) + ;
       CRLF + "  corrigíveis (não gravados) .: " + cValToChar(aQtd[2]) + ;
       CRLF + "  análise manual .............: " + cValToChar(aQtd[3]) + ;
       CRLF + "  fora do arquivo ............: " + cValToChar(aQtd[4])

/*/{Protheus.doc} fXls
	Texto para o CSV de resultado que o Excel abre sem converter: ="201250006101" mantém o código inteiro
	(sem notação científica) e os zeros à esquerda (item 0001). Vazio continua vazio.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cTexto, character, texto da coluna
	@return character, texto pronto para o CSV
	/*/
Static Function fXls(cTexto)

	Local cRet := AllTrim(cTexto)

	If !Empty(cRet)
		cRet := '="' + StrTran(cRet, '"', "") + '"'
	EndIf

Return cRet

/*/{Protheus.doc} fDtBr
	Data AAAAMMDD em dd/mm/aaaa, com o ano em 4 dígitos sem depender da configuração da sessão (sem
	interface o DToC pode sair com ano de 2 dígitos).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cData, character, data no formato AAAAMMDD
	@return character, data em dd/mm/aaaa ("" se vazia)
	/*/
Static Function fDtBr(cData)

	Local cRet := ""

	If Len(AllTrim(cData)) == 8
		cRet := SubStr(cData, 7, 2) + "/" + SubStr(cData, 5, 2) + "/" + Left(cData, 4)
	EndIf

Return cRet

/*/{Protheus.doc} fLibera
	Libera os objetos JSON da rotina.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param aObj, array, objetos a liberar
	/*/
Static Function fLibera(aObj)

	Local nX := 0

	For nX := 1 To Len(aObj)
		If ValType(aObj[nX]) == "O"
			FreeObj(aObj[nX])
		EndIf
	Next nX

Return

/*/{Protheus.doc} fSoDigito
	Indica se o texto é composto só por dígitos (código SAP válido).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cTexto, character, texto a verificar
	@return logical, .T. se não vazio e só com dígitos
	@history 17/12/2026, Ronaldo Dantas (QA), Conferência caractere a caractere. A comparação antiga com
	         StrZero(Val()) dependia da precisão numérica (mais de 15 dígitos) e do tratamento de sinal.
	         Manter igual à do fAtfXSap.
	/*/
Static Function fSoDigito(cTexto)

	Local lRet := !Empty(cTexto)
	Local nX   := 0

	For nX := 1 To Len(cTexto)
		If !(SubStr(cTexto, nX, 1) $ "0123456789")
			lRet := .F.
			Exit
		EndIf
	Next nX

Return lRet

/*/{Protheus.doc} fValida
	Pré-validação do bem (SN1 + SN3 já unidos) antes do ExecAuto.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param aLin1, array, linha do SN1
	@param jCab1, json, cabeçalho do SN1 (nome normalizado -> posição)
	@param aLin3, array, linha do SN3
	@param jCab3, json, cabeçalho do SN3
	@return character, motivo(s) da rejeição separados por " | "; vazio = válido
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA: linha com a coluna Filial preenchida com outra
	         filial é rejeitada.
	/*/
Static Function fValida(aLin1, jCab1, aLin3, jCab3)

	Local cMotivo := ""
	Local cGrupo  := fVal(aLin1, jCab1, C1_GRUPO)
	Local nVorig  := fNum(fVal(aLin3, jCab3, C3_VORIG1))
	Local nTaxa   := fNum(fVal(aLin3, jCab3, C3_TXDEPR1))
	Local nDepr   := Max(Abs(fNum(fVal(aLin3, jCab3, C3_VRDBAL1))), Abs(fNum(fVal(aLin3, jCab3, C3_VRDACM1))))
	Local cFilArq := fVal(aLin1, jCab1, C1_FILIAL)

	// coluna Filial: opcional; preenchida, tem de ser a filial em que o usuário entrou (a carga vai para ela)
	If !Empty(cFilArq) .And. cFilArq != AllTrim(cFilAnt)
		cMotivo += "Filial do arquivo (" + cFilArq + ") diferente da filial logada (" + AllTrim(cFilAnt) + ") | "
	EndIf
	If !fSoDigito(fVal(aLin1, jCab1, C1_CODSAP))
		cMotivo += "Código SAP inválido (" + fVal(aLin1, jCab1, C1_CODSAP) + "): deve conter só dígitos - verifique se o CSV foi salvo pelo Excel | "
	EndIf
	If Empty(cGrupo) .Or. !fExisteGrp(cGrupo)
		cMotivo += "Grupo '" + cGrupo + "' não cadastrado no SNG | "
	EndIf
	If Empty(fData(fVal(aLin1, jCab1, C1_AQUISIC)))
		cMotivo += "Data de aquisição vazia ou inválida (" + fVal(aLin1, jCab1, C1_AQUISIC) + ") | "
	EndIf
	If !Empty(fVal(aLin3, jCab3, C3_DINDEPR)) .And. Empty(fData(fVal(aLin3, jCab3, C3_DINDEPR)))
		cMotivo += "Data de início de depreciação inválida (" + fVal(aLin3, jCab3, C3_DINDEPR) + ") | "
	EndIf
	If nVorig <= 0
		cMotivo += "Valor original inválido (" + cValToChar(nVorig) + ") | "
	ElseIf nDepr > nVorig + 0.005
		cMotivo += "Depreciação (" + cValToChar(nDepr) + ") maior que o valor original (" + cValToChar(nVorig) + ") | "
	EndIf
	If Empty(fVal(aLin3, jCab3, C3_CCONTAB))
		cMotivo += "Conta contábil do bem vazia | "
	EndIf
	If nTaxa > 0
		If Empty(fVal(aLin3, jCab3, C3_CDEPREC)) .Or. Empty(fVal(aLin3, jCab3, C3_CCDEPR))
			cMotivo += "Taxa de depreciação > 0 sem conta de despesa ou de depreciação acumulada | "
		EndIf
		If Empty(fData(fVal(aLin3, jCab3, C3_DINDEPR)))
			cMotivo += "Taxa de depreciação > 0 sem data de início de depreciação | "
		EndIf
	EndIf

	If !Empty(cMotivo)
		cMotivo := Left(cMotivo, Len(cMotivo) - 3)
	EndIf

Return cMotivo

/*/{Protheus.doc} fExisteGrp
	Indica se o grupo de bens existe no SNG. Define o índice 1 antes do dbSeek e devolve a área do SNG como
	estava (o ExecAuto da ATFA012 usa o SNG e pode deixar outra ordem ativa).
	@type  Static Function
	@author Ronaldo Dantas (QA)
	@since 17/12/2026
	@param cGrupo, character, grupo do bem
	@return logical, .T. se o grupo existe
	/*/
Static Function fExisteGrp(cGrupo)

	Local aArSNG := FWGetArea("SNG")
	Local lRet   := .F.

	SNG->(dbSetOrder(1)) // NG_FILIAL+NG_GRUPO
	lRet := SNG->(dbSeek(FWxFilial("SNG") + PadR(cGrupo, Len(SNG->NG_GRUPO))))
	FWRestArea(aArSNG)

Return lRet

/*/{Protheus.doc} fMontaSN1
	Monta o array do cabeçalho (SN1) para a ATFA012.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param aLin1, array, linha do SN1
	@param jCab1, json, cabeçalho do SN1
	@param cBase, character, código do bem
	@param cItem, character, item do bem
	@param cDescri, character, descrição tratada
	@param nTamDesc, numeric, tamanho do N1_DESCRIC
	@param nTamChapa, numeric, tamanho do N1_CHAPA
	@param aFor, array, {A2_COD, A2_LOJA}
	@return array, campos do SN1
	/*/
Static Function fMontaSN1(aLin1, jCab1, cBase, cItem, cDescri, nTamDesc, nTamChapa, aFor)

	Local aCab     := {}
	Local cNFiscal := StrTran(fVal(aLin1, jCab1, C1_NFISCAL), ".", "")
	Local cSerie   := fVal(aLin1, jCab1, C1_SERIE)
	Local cChapa   := fVal(aLin1, jCab1, C1_INVENT)

	// pergunta 16: NF ou série vazia ou só com zeros ("0", "00"...) é gravada em branco;
	// NF numérica é completada com zeros à esquerda (9 posições); NF com letras vai como veio
	If Empty(StrTran(cNFiscal, "0", ""))
		cNFiscal := ""
	ElseIf cNFiscal == StrZero(Val(cNFiscal), Len(cNFiscal))
		cNFiscal := StrZero(Val(cNFiscal), 9)
	EndIf
	If Empty(StrTran(cSerie, "0", ""))
		cSerie := ""
	EndIf

	// pendente perguntas 12/13: nº de inventário maior que a plaqueta não é enviado
	If Len(cChapa) > nTamChapa
		cChapa := ""
	EndIf

	AAdd(aCab, {"N1_FILIAL" , FWxFilial("SN1")                     , Nil})
	AAdd(aCab, {"N1_CBASE"  , cBase                                , Nil})
	AAdd(aCab, {"N1_ITEM"   , cItem                                , Nil})
	AAdd(aCab, {"N1_AQUISIC", fData(fVal(aLin1, jCab1, C1_AQUISIC)), Nil})
	AAdd(aCab, {"N1_DESCRIC", Left(cDescri, nTamDesc)              , Nil})
	AAdd(aCab, {"N1_QUANTD" , fNum(fVal(aLin1, jCab1, C1_QUANTD))  , Nil})
	AAdd(aCab, {"N1_CHAPA"  , cChapa                               , Nil})
	AAdd(aCab, {"N1_PATRIM" , "N"                                  , Nil})
	AAdd(aCab, {"N1_GRUPO"  , fVal(aLin1, jCab1, C1_GRUPO)         , Nil})
	AAdd(aCab, {"N1_FORNEC" , aFor[1]                              , Nil})
	AAdd(aCab, {"N1_LOJA"   , aFor[2]                              , Nil})
	AAdd(aCab, {"N1_NFISCAL", cNFiscal                             , Nil})
	AAdd(aCab, {"N1_NSERIE" , cSerie                               , Nil})
	AAdd(aCab, {"N1_ORIGEM" , "IMP_PLANILHA"                       , Nil})
	AAdd(aCab, {"N1_XFORNEC", fVal(aLin1, jCab1, C1_FORSAP)        , Nil})
	AAdd(aCab, {"N1_XCODSAP", fVal(aLin1, jCab1, C1_CODSAP)        , Nil})
	AAdd(aCab, {"N1_XDIVISA", fVal(aLin1, jCab1, C1_DIVISA)        , Nil})

Return aCab

/*/{Protheus.doc} fMontaSN3
	Monta o array de itens (SN3) para a ATFA012.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param aLin3, array, linha do SN3
	@param jCab3, json, cabeçalho do SN3
	@param cBase, character, código do bem
	@param cItem, character, item do bem
	@param cDescri, character, descrição tratada
	@param nTamHist, numeric, tamanho do N3_HISTOR
	@return array, array de itens com um tipo de ativo
	/*/
Static Function fMontaSN3(aLin3, jCab3, cBase, cItem, cDescri, nTamHist)

	Local aIt   := {}
	Local cTipo := fVal(aLin3, jCab3, C3_TIPO)

	If Empty(cTipo)
		cTipo := "01"
	EndIf

	AAdd(aIt, {"N3_FILIAL" , FWxFilial("SN3")                           , Nil})
	AAdd(aIt, {"N3_CBASE"  , cBase                                      , Nil})
	AAdd(aIt, {"N3_ITEM"   , cItem                                      , Nil})
	AAdd(aIt, {"N3_TIPO"   , cTipo                                      , Nil})
	AAdd(aIt, {"N3_BAIXA"  , "0"                                        , Nil})
	AAdd(aIt, {"N3_HISTOR" , Left(cDescri, nTamHist)                    , Nil})
	AAdd(aIt, {"N3_CCONTAB", fVal(aLin3, jCab3, C3_CCONTAB)             , Nil})
	AAdd(aIt, {"N3_CUSTBEM", fVal(aLin3, jCab3, C3_CUSTBEM)             , Nil})
	AAdd(aIt, {"N3_CDEPREC", fVal(aLin3, jCab3, C3_CDEPREC)             , Nil})
	AAdd(aIt, {"N3_CDESP"  , ""                                         , Nil})
	AAdd(aIt, {"N3_CCORREC", ""                                         , Nil})
	AAdd(aIt, {"N3_CCUSTO" , fVal(aLin3, jCab3, C3_CCUSTO)              , Nil})
	AAdd(aIt, {"N3_DINDEPR", fData(fVal(aLin3, jCab3, C3_DINDEPR))      , Nil})
	AAdd(aIt, {"N3_CCDEPR" , fVal(aLin3, jCab3, C3_CCDEPR)              , Nil})
	AAdd(aIt, {"N3_VORIG1" , fNum(fVal(aLin3, jCab3, C3_VORIG1))        , Nil})
	AAdd(aIt, {"N3_VRDBAL1", Abs(fNum(fVal(aLin3, jCab3, C3_VRDBAL1)))  , Nil})
	AAdd(aIt, {"N3_VRDMES1", Abs(fNum(fVal(aLin3, jCab3, C3_VRDMES1)))  , Nil})
	AAdd(aIt, {"N3_VRDACM1", Abs(fNum(fVal(aLin3, jCab3, C3_VRDACM1)))  , Nil})
	AAdd(aIt, {"N3_TXDEPR1", fNum(fVal(aLin3, jCab3, C3_TXDEPR1))       , Nil})
	AAdd(aIt, {"N3_XCODSAP", fVal(aLin3, jCab3, C3_CODSAP)              , Nil})

Return {aIt}

/*/{Protheus.doc} fDescricao
	Descrição completa do bem: descrição do SN1 + denominação continuação do SN3 (quando ainda não
	contida na descrição), em maiúsculas e sem acentos/caracteres especiais (fTiraGra).
	Tratamento e junção da denominação continuação mantidos conforme definição da CAOA (pergunta 17).
	Os primeiros caracteres (tamanho do N1_DESCRIC) vão para o N1_DESCRIC/N3_HISTOR e o restante para a
	descrição estendida (SN2).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cDesc, character, descrição do SN1
	@param cComp, character, denominação continuação do SN3
	@return character, descrição tratada
	/*/
Static Function fDescricao(cDesc, cComp)

	Local cRet := AllTrim(cDesc)

	If !Empty(cComp) .And. !(AllTrim(cComp) $ cRet)
		cRet += " " + AllTrim(cComp)
	EndIf

Return fTiraGra(Upper(cRet))

/*/{Protheus.doc} fGravaSN2
	Grava a descrição estendida (SN2) quando a descrição passa do tamanho do N1_DESCRIC.
	Chamada dentro da transação, depois de conferir que o bem foi incluído pela ATFA012. Usa a chave do bem
	recebida (e não o registro do SN1 posicionado pela rotina padrão) e devolve a área do SN2 como estava.
	@type  Static Function
	@author Flávio Macieira
	@since 01/10/2018
	@param cBase, character, código do bem
	@param cItem, character, item do bem
	@param cDescri, character, descrição completa
	@param nTamDesc, numeric, tamanho do N1_DESCRIC
	@return logical, .T. se gravou (ou se não havia o que gravar)
	@history 17/12/2026, Ronaldo Dantas (QA), Chave do bem por parâmetro e filial por FWxFilial("SN2"); antes
	         dependia do SN1 continuar posicionado no bem após o ExecAuto.
	/*/
Static Function fGravaSN2(cBase, cItem, cDescri, nTamDesc)

	Local aArSN2 := FWGetArea("SN2")
	Local lRet   := .T.
	Local nSeq   := 1
	Local nX     := 0

	If Len(cDescri) > nTamDesc
		For nX := 1 To Len(cDescri) Step nTamDesc
			If !RecLock("SN2", .T.)
				lRet := .F.
				Exit
			EndIf
			SN2->N2_FILIAL  := FWxFilial("SN2")
			SN2->N2_CBASE   := cBase
			SN2->N2_ITEM    := cItem
			SN2->N2_TIPO    := "01"
			SN2->N2_SEQ     := "001"
			SN2->N2_SEQUENC := StrZero(nSeq, 2)
			SN2->N2_HISTOR  := SubStr(cDescri, nX, nTamDesc)
			SN2->(MsUnlock())
			nSeq++
		Next nX
	EndIf
	FWRestArea(aArSN2)

Return lRet

/*/{Protheus.doc} fBuscaFor
	Localiza o fornecedor Protheus pelo código SAP (A2_XCDSAP, índice FORNSAP).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cCodSAP, character, código SAP do fornecedor
	@param nTamFor, numeric, tamanho do A2_XCDSAP
	@return array, {A2_COD, A2_LOJA}; {"", ""} se não encontrou
	@history 17/12/2026, Ronaldo Dantas (QA), Índice FORNSAP definido antes de cada dbSeek e área do SA2
	         devolvida como estava (o ExecAuto da ATFA012 valida o fornecedor e pode trocar a ordem).
	/*/
Static Function fBuscaFor(cCodSAP, nTamFor)

	Local aArSA2 := {}
	Local aRet   := {"", ""}

	If !Empty(cCodSAP)
		aArSA2 := FWGetArea("SA2")
		SA2->(dbOrderNickName("FORNSAP")) // A2_FILIAL+A2_XCDSAP
		If SA2->(dbSeek(FWxFilial("SA2") + PadR(cCodSAP, nTamFor)))
			aRet := {SA2->A2_COD, SA2->A2_LOJA}
		EndIf
		FWRestArea(aArSA2)
	EndIf

Return aRet

/*/{Protheus.doc} fErroAuto
	Monta o texto do erro do ExecAuto para o log (sem interface).
	GetAutoGRLog() devolve as mensagens acumuladas pela rotina automática; exige Private lAutoErrNoFile := .T.
	(declarada na fImporta) e deve ser chamada uma única vez por erro, pois a leitura esvazia o buffer.
	Mensagens de Alert/MsgAlert de gatilhos ou pontos de entrada podem não aparecer nesse log.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param lGetLog, logical, GetAutoGRLog disponível no RPO
	@return character, mensagem de erro em uma linha
	/*/
Static Function fErroAuto(lGetLog)

	Local cRet   := ""
	Local aErros := {}
	Local nX     := 0

	If lGetLog
		aErros := GetAutoGRLog()
		For nX := 1 To Len(aErros)
			cRet += AllTrim(StrTran(StrTran(aErros[nX], Chr(13), " "), Chr(10), " ")) + " "
		Next nX
	EndIf

	If Empty(cRet)
		cRet := "Erro na rotina automática ATFA012 (detalhe indisponível)"
	EndIf

Return StrTran(AllTrim(cRet), ";", ",")

/*/{Protheus.doc} fLerCsv
	Lê um CSV (;) com cabeçalho na primeira linha.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cArq, character, caminho do arquivo
	@param jCab, json, (saída) nome normalizado da coluna -> posição
	@param aDados, array, (saída) linhas não vazias, já separadas
	@param lAuto, logical, execução sem interface
	@return logical, .T. se leu
	@history 17/12/2026, Ronaldo Dantas (QA), Leitura pelo FWFileReader (classe atual de leitura de texto) no
	         lugar da família FT_F*, que usa um único arquivo aberto por thread e tem limite de tamanho de
	         linha em algumas builds.
	/*/
Static Function fLerCsv(cArq, jCab, aDados, lAuto)

	Local oArq  := Nil
	Local aHead := {}
	Local cLin  := ""
	Local cNome := ""
	Local nX    := 0

	If !File(cArq)
		fMsgUser("Arquivo não encontrado: " + cArq, lAuto)
		Return .F.
	EndIf

	oArq := FWFileReader():New(cArq)
	If !oArq:Open()
		FreeObj(oArq)
		fMsgUser("Não foi possível abrir o arquivo '" + cArq + "' - FERROR " + cValToChar(FError()), lAuto)
		Return .F.
	EndIf

	If oArq:HasLine()
		aHead := fSplit(StrTran(oArq:GetLine(), Chr(13), ""), ";")
	EndIf
	For nX := 1 To Len(aHead)
		cNome := fNormCab(aHead[nX])
		If !Empty(cNome) .And. ValType(jCab[cNome]) != "N"
			jCab[cNome] := nX
		EndIf
	Next nX

	Do While oArq:HasLine()
		cLin := StrTran(oArq:GetLine(), Chr(13), "")
		If !Empty(StrTran(cLin, ";", ""))
			AAdd(aDados, fSplit(cLin, ";"))
		EndIf
	EndDo
	oArq:Close()
	FreeObj(oArq)

Return .T.

/*/{Protheus.doc} fSplit
	Separa a linha pelo separador preservando campos vazios (ex.: ";1000;;X" -> {"", "1000", "", "X"}).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cLin, character, linha do arquivo
	@param cSep, character, separador
	@return array, campos da linha
	/*/
Static Function fSplit(cLin, cSep)

	Local aRet   := {}
	Local cResto := cLin
	Local nPos   := At(cSep, cResto)

	Do While nPos > 0
		AAdd(aRet, SubStr(cResto, 1, nPos - 1))
		cResto := SubStr(cResto, nPos + Len(cSep))
		nPos   := At(cSep, cResto)
	EndDo
	AAdd(aRet, cResto)

Return aRet

/*/{Protheus.doc} fColunasOk
	Confirma que todas as colunas obrigatórias existem no cabeçalho.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param jCab, json, cabeçalho do arquivo
	@param aObrig, array, nomes normalizados das colunas obrigatórias
	@param cNome, character, nome do arquivo (para a mensagem)
	@param lAuto, logical, execução sem interface
	@return logical, .T. se todas existem
	/*/
Static Function fColunasOk(jCab, aObrig, cNome, lAuto)

	Local cFalta := ""
	Local nX     := 0

	For nX := 1 To Len(aObrig)
		If ValType(jCab[aObrig[nX]]) != "N"
			cFalta += aObrig[nX] + " "
		EndIf
	Next nX

	If !Empty(cFalta)
		fMsgUser("Layout inválido do arquivo " + cNome + ". Colunas ausentes: " + AllTrim(cFalta), lAuto)
	EndIf

Return Empty(cFalta)

/*/{Protheus.doc} fNormCab
	Normaliza o nome da coluna: maiúsculas, sem acento, só letras e números.
	Ex.: "Código do Imobilizado" -> "CODIGODOIMOBILIZADO"; "1ª aquisição em" -> "1AAQUISICAOEM".
	Mesma regra da função norm() de tools/aqvo_xlsx2csv.py.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cTexto, character, nome original da coluna
	@return character, nome normalizado
	/*/
Static Function fNormCab(cTexto)

	Local aDe    := {"Á","À","Â","Ã","Ä","É","È","Ê","Ë","Í","Ì","Î","Ï","Ó","Ò","Ô","Õ","Ö","Ú","Ù","Û","Ü","Ç","Ñ","ª","º", ;
	                 "á","à","â","ã","ä","é","è","ê","ë","í","ì","î","ï","ó","ò","ô","õ","ö","ú","ù","û","ü","ç","ñ"}
	Local aPara  := {"A","A","A","A","A","E","E","E","E","I","I","I","I","O","O","O","O","O","U","U","U","U","C","N","A","O", ;
	                 "A","A","A","A","A","E","E","E","E","I","I","I","I","O","O","O","O","O","U","U","U","U","C","N"}
	Local cAux   := AllTrim(cTexto)
	Local cRet   := ""
	Local cChar  := ""
	Local cValid := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
	Local nX     := 0

	For nX := 1 To Len(aDe)
		cAux := StrTran(cAux, aDe[nX], aPara[nX])
	Next nX
	cAux := Upper(cAux)

	For nX := 1 To Len(cAux)
		cChar := SubStr(cAux, nX, 1)
		If cChar $ cValid
			cRet += cChar
		EndIf
	Next nX

Return cRet

/*/{Protheus.doc} fVal
	Conteúdo (AllTrim) da coluna cNome da linha; "" se a coluna ou a linha não existir.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param aLin, array, campos da linha
	@param jCab, json, cabeçalho (nome normalizado -> posição)
	@param cNome, character, nome normalizado da coluna
	@return character, conteúdo da coluna
	/*/
Static Function fVal(aLin, jCab, cNome)

	Local cRet := ""
	Local nPos := 0

	If ValType(jCab[cNome]) == "N"
		nPos := jCab[cNome]
		If nPos <= Len(aLin) .And. ValType(aLin[nPos]) == "C"
			cRet := AllTrim(aLin[nPos])
		EndIf
	EndIf

Return cRet

/*/{Protheus.doc} fNum
	Converte texto numérico. Com vírgula: formato brasileiro ("1.234,56", "0,333"). Sem vírgula e com mais
	de um ponto: pontos de milhar ("1.234.567"). Sem vírgula e com um ponto: ponto decimal ("1234.56").
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cVal, character, texto numérico
	@return numeric, valor convertido (0 se vazio)
	/*/
Static Function fNum(cVal)

	Local cAux := AllTrim(cVal)

	If "," $ cAux
		cAux := StrTran(StrTran(cAux, ".", ""), ",", ".")
	ElseIf Len(cAux) - Len(StrTran(cAux, ".", "")) > 1
		cAux := StrTran(cAux, ".", "")
	EndIf

Return Val(cAux)

/*/{Protheus.doc} fData
	Converte "dd/mm/aaaa" (ou "dd/mm/aa") em data, sem depender do SET DATE da sessão.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cVal, character, data em texto
	@return date, data convertida; vazia se inválida
	/*/
Static Function fData(cVal)

	Local dRet := CToD("")
	Local aPar := StrTokArr(AllTrim(cVal), "/")
	Local cAno := ""

	If Len(aPar) == 3
		cAno := AllTrim(aPar[3])
		If Len(cAno) == 2
			cAno := "20" + cAno
		EndIf
		If Len(cAno) == 4
			dRet := SToD(cAno + StrZero(Val(aPar[2]), 2) + StrZero(Val(aPar[1]), 2))
		EndIf
	EndIf

Return dRet

/*/{Protheus.doc} fRegistra
	Registra o resultado no CSV de resultado, no log (exceto sucesso) e no totalizador.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cArquivo, character, "SN1" ou "SN3" (origem da linha)
	@param nLinha, numeric, linha no arquivo (1 = cabeçalho)
	@param cBase, character, código do bem (vazio se não gerado)
	@param cItem, character, item do bem
	@param aLin, array, campos da linha
	@param jCab, json, cabeçalho do arquivo da linha
	@param cStatus, character, status (ST_*)
	@param cMotivo, character, motivo ou aviso
	@param aTot, array, totalizadores (posições TT_*)
	@param nPosTot, numeric, totalizador a incrementar
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA: código do bem, item e código SAP gravados como
	         texto para o Excel (fXls), sem virar notação científica nem perder zeros.
	/*/
Static Function fRegistra(cArquivo, nLinha, cBase, cItem, aLin, jCab, cStatus, cMotivo, aTot, nPosTot)

	Local cCodSAP := fVal(aLin, jCab, "CODIGODOIMOBILIZADO")
	Local cSubNum := fVal(aLin, jCab, "SUBNUMERO")

	cMotivo := StrTran(cMotivo, ";", ",")   // ";" é o separador do arquivo de resultado
	aTot[nPosTot]++
	fResultado(cArquivo + ";" + cValToChar(nLinha) + ";" + fXls(cBase) + ";" + fXls(cItem) + ";" + fXls(cCodSAP) + ";" + ;
	           cSubNum + ";" + cStatus + ";" + cMotivo)
	If cStatus != ST_OK .Or. !Empty(cMotivo)
		fLog(cArquivo + " linha " + cValToChar(nLinha) + " | SAP " + cCodSAP + "/" + cSubNum + " | " + cStatus + " | " + cMotivo)
	EndIf

Return

/*/{Protheus.doc} fLog
	Grava uma linha no log de processamento.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cTexto, character, linha do log
	/*/
Static Function fLog(cTexto)

	If nHdlLog >= 0
		FWrite(nHdlLog, cTexto + CRLF)
	EndIf

Return

/*/{Protheus.doc} fResultado
	Grava uma linha no CSV de resultado.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cTexto, character, linha do resultado
	/*/
Static Function fResultado(cTexto)

	If nHdlRes >= 0
		FWrite(nHdlRes, cTexto + CRLF)
	EndIf

Return

/*/{Protheus.doc} fApontaArq
	Função que auxilia o usuário a apontar o arquivo a ser importado.
	@type  Static Function
	@author Flávio Macieira
	@since 08/10/2018
	@param cTitulo, character, título da janela
	@return character, caminho selecionado
	/*/
Static Function fApontaArq(cTitulo)

	Local cTipArq := PadR("Arquivos CSV (*.CSV)", 27) + "|*.CSV|"

Return AllTrim(cGetFile(cTipArq, cTitulo, 0, "C:\", .T., 49))

/*/{Protheus.doc} fLeLog
	Lê o log para exibir na tela. O campo de texto e o MemoRead ficam limitados a 64 KB: log maior é mostrado
	com o início e o final (onde estão os totais), indicando o trecho omitido e o arquivo completo.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cArq, character, caminho do log no servidor
	@return character, texto para exibição
	/*/
Static Function fLeLog(cArq)

	Local nIni  := 15000   // bytes do início
	Local nFim  := 45000   // bytes do final
	Local nHdl  := FOpen(cArq, 0)
	Local nTam  := 0
	Local nPos  := 0
	Local cIni  := ""
	Local cFim  := ""
	Local cRet  := ""

	If nHdl < 0
		Return "Não foi possível abrir o log " + cArq + " - FERROR " + cValToChar(FError())
	EndIf

	nTam := FSeek(nHdl, 0, 2)
	FSeek(nHdl, 0, 0)
	If nTam <= nIni + nFim
		cRet := Space(nTam)
		FRead(nHdl, @cRet, nTam)
	Else
		cIni := Space(nIni)
		FRead(nHdl, @cIni, nIni)
		FSeek(nHdl, nTam - nFim, 0)
		cFim := Space(nFim)
		FRead(nHdl, @cFim, nFim)
		// corta nas quebras de linha para não mostrar linhas pela metade
		nPos := RAt(CRLF, cIni)
		If nPos > 0
			cIni := Left(cIni, nPos + 1)
		EndIf
		nPos := At(CRLF, cFim)
		If nPos > 0
			cFim := SubStr(cFim, nPos + 2)
		EndIf
		cRet := cIni + CRLF + ;
		        "................................................................................" + CRLF + ;
		        "LOG GRANDE DEMAIS PARA A TELA (" + cValToChar(Int(nTam / 1024)) + " KB): trecho do meio omitido." + CRLF + ;
		        "O log completo está no arquivo " + fNomeArq(cArq) + " (na sua pasta e em " + cArq + ")." + CRLF + ;
		        "................................................................................" + CRLF + CRLF + cFim
	EndIf
	FClose(nHdl)

Return cRet

/*/{Protheus.doc} fMostraLog
	Função utilizada para mostrar o log de processamento para o usuário.
	@type  Static Function
	@author Flávio Macieira
	@since 08/10/2018
	@param cMsgText, character, texto do log
	/*/
Static Function fMostraLog(cMsgText)

	Local oDlg  := Nil
	Local oMemo := Nil

	If ValType(cMsgText) == "C" .And. !Empty(AllTrim(cMsgText))
		oDlg  := MSDialog():New(000, 000, 320, 738, "Log da Importação", , , .F., , , , , , .T., , , .T.)
		oMemo := TMultiGet():New(000, 000, {|u| fGetSet(@cMsgText, u, PCount())}, oDlg, 256, 116, , , CLR_BLACK, CLR_WHITE, , .T., "", , , .F., .F., .T., , , .F., , )
		oMemo:Align := CONTROL_ALIGN_ALLCLIENT
		oDlg:Activate(, , , .T.)
	EndIf

Return

/*/{Protheus.doc} fGetSet
	Get/set do TMultiGet (substitui o IF inline - CA4000).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 16/12/2026
	@param cTexto, character, (referência) texto do campo
	@param xNovo, character, novo conteúdo (set)
	@param nParams, numeric, quantidade de parâmetros recebidos pelo bloco
	@return character, texto atual
	/*/
Static Function fGetSet(cTexto, xNovo, nParams)

	If nParams > 0
		cTexto := xNovo
	EndIf

Return cTexto

/*/{Protheus.doc} fMsgUser
	Registra a mensagem no log/console e, com interface, exibe ao usuário.
	@type  Static Function
	@author Flávio Macieira
	@since 08/10/2018
	@param cMsg, character, mensagem
	@param lAuto, logical, execução sem interface
	/*/
Static Function fMsgUser(cMsg, lAuto)

	Default lAuto := .F.

	fLog("AVISO: " + cMsg)
	FWLogMsg("WARN", , "ATF", "fIMPATF", , "01", cMsg, 0, 0, {})
	If !lAuto
		Aviso("ATENÇÃO!", cMsg, {"Ok"}, 3)
	EndIf

Return

/*/{Protheus.doc} zTiraGra
	Retira acentos e caracteres especiais. Mantida pública (U_zTiraGra) por compatibilidade com outras
	rotinas que possam chamá-la; a regra está em fTiraGra.
	@type  User Function
	@author Flávio Macieira
	@since 08/10/2018
	@param cDescri, character, texto original
	@return character, texto sem acentos/caracteres especiais
	/*/
User Function zTiraGra(cDescri)
Return fTiraGra(cDescri)

/*/{Protheus.doc} fTiraGra
	Retira acentos e caracteres especiais da descrição (pergunta 17).
	@type  Static Function
	@author Flávio Macieira
	@since 08/10/2018
	@param cDescri, character, texto original
	@return character, texto sem acentos/caracteres especiais
	/*/
Static Function fTiraGra(cDescri)

	Local cRet := cDescri

	cRet := StrTran(cRet, "á", "a")
	cRet := StrTran(cRet, "é", "e")
	cRet := StrTran(cRet, "í", "i")
	cRet := StrTran(cRet, "ó", "o")
	cRet := StrTran(cRet, "ú", "u")
	cRet := StrTran(cRet, "Á", "A")
	cRet := StrTran(cRet, "É", "E")
	cRet := StrTran(cRet, "Í", "I")
	cRet := StrTran(cRet, "Ó", "O")
	cRet := StrTran(cRet, "Ú", "U")
	cRet := StrTran(cRet, "ã", "a")
	cRet := StrTran(cRet, "õ", "o")
	cRet := StrTran(cRet, "Ã", "A")
	cRet := StrTran(cRet, "Õ", "O")
	cRet := StrTran(cRet, "â", "a")
	cRet := StrTran(cRet, "ê", "e")
	cRet := StrTran(cRet, "î", "i")
	cRet := StrTran(cRet, "ô", "o")
	cRet := StrTran(cRet, "û", "u")
	cRet := StrTran(cRet, "Â", "A")
	cRet := StrTran(cRet, "Ê", "E")
	cRet := StrTran(cRet, "Î", "I")
	cRet := StrTran(cRet, "Ô", "O")
	cRet := StrTran(cRet, "Û", "U")
	cRet := StrTran(cRet, "ç", "c")
	cRet := StrTran(cRet, "Ç", "C")
	cRet := StrTran(cRet, "à", "a")
	cRet := StrTran(cRet, "À", "A")
	cRet := StrTran(cRet, "º", ".")
	cRet := StrTran(cRet, "#", "" )
	cRet := StrTran(cRet, ":", "" )
	cRet := StrTran(cRet, ",", "" )
	cRet := StrTran(cRet, "/", "" )
	cRet := StrTran(cRet, "\", "" )
	cRet := StrTran(cRet, "-", "" )
	cRet := StrTran(cRet, "ª", "" )
	cRet := StrTran(cRet, "°", "" )
	cRet := StrTran(cRet, "(", "" )
	cRet := StrTran(cRet, "+", "" )
	cRet := StrTran(cRet, ")", "" )
	cRet := StrTran(cRet, Chr(9), " ") // TAB

Return cRet
