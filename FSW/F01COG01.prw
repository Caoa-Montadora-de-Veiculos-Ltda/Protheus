#Include "Protheus.ch"
#Include "TopConn.ch"

//Integracao Protheus x Cognos (IBM Planning Analytics / NetPartners): o Protheus passa a gerar os arquivos que o SAP
//gera hoje. Versao 1 = MANUAL: o usuario escolhe o arquivo e o periodo; o programa grava no servidor e copia para uma
//pasta local. A versao por scheduler (pasta e frequencia por parametro) vem depois.
//Regras de cada coluna: de-para rev. 3 (18/11/2026), Projetos\Integracao_COGNOS_SAP.
//NOME PROVISORIO: F01COG01 - trocar por F01 + ID + seq quando o Ronaldo passar o ID do projeto.
//Chamado 001036 (03/12/2026) - fase 1 do mapeamento do funcional (DE_PARA_COGNOS.xlsx), so o que nao depende de
//dicionario novo: realizado (empresa/divisao do CC, centro de lucro do lancamento, sinal pela natureza da conta,
//tipo de documento "NA", periodo padrao D-1), contas (Entrado em = CT1_DTEXIS) e ordens internas (extraordinario
//com 1 espaco, totalizador fixo). Fase 2 (tabela de divisoes, SX5 e campos novos no CTT/CTH) depende de UPD.
//Chamado 001036 (03/12/2026) - fase 2, como pede a planilha (decisao do cliente: SX5 + tabela "SZ"): UPD do projeto
//000188 (tabela SZT - Divisoes Cognos, mantida pelo F01COG02; SX5 Z1 empresas, Z2 grupos, Z3 bandeiras, Z4 tipos de CC,
//Z6 departamentos; CTT_XTPCC/XRESP/XDEPTO/XGRPEM/XBAND; CTH_XSEGME). Centros de custo, centros de lucro, divisoes e
//empresas passam a sair desses cadastros. SO COMPILAR DEPOIS DO UPD APLICADO (a consulta da CTT le os campos novos).
//Chamado 001036 (04/12/2026) - respostas do Alan: so D-1; envio automatico pelo job U_F01COGJB (Schedule, diario de
//madrugada), que grava os arquivos na pasta do parametro CMV_CTB002 (UPD complementar, com a Z4 completa).

//coluna sem definicao ainda: sai com este texto para ficar visivel no arquivo (trocar por "" quando o Cognos for receber)
#DEFINE COG_FALTA   "FALTA DEFINIR"
//coluna que o layout pede com exatamente 1 espaco (o CogTxt tira os espacos das pontas de todo o resto)
#DEFINE COG_1ESP    "#1ESPACO#"
//tipo de documento do realizado: o Protheus nao tem o tipo SAP; vai "NA" (mapeamento do funcional, 03/12/2026)
#DEFINE COG_TPDOC   "NA"
//totalizador das ordens internas (mapeamento do funcional, 03/12/2026)
#DEFINE COG_TOTOI   "TOTAL_SEM_EXTRAORDINARIO"
//pasta no servidor (rootpath) onde os arquivos sao gravados
#DEFINE COG_DIRSRV  "\cognos\"
#DEFINE COG_SEP     ";"
//layout do Cognos: UTF-8 sem BOM, quebra de linha LF (conferido nos arquivos reais do SAP)
#DEFINE COG_LF      Chr(10)
//empresa SAP da Montadora = 4 primeiros digitos das filiais do grupo 01 (regra do CMVSAP08)
#DEFINE COG_EMPSAP  "2010"
//tabelas genericas (SX5) da integracao (chamado 001036, UPD do projeto 000188)
#DEFINE COG_X5EMP   "Z1"   //empresas (codigo 2010 = CAOA MONTADORA DE VEICULOS)
#DEFINE COG_X5GRP   "Z2"   //grupos de empresa
#DEFINE COG_X5BAN   "Z3"   //bandeiras
#DEFINE COG_X5DEP   "Z6"   //departamentos
//parametro (SX6) com a pasta do servidor para onde o job copia os arquivos (UPD complementar do chamado 001036)
#DEFINE COG_PARDIR  "CMV_CTB002"

/*/{Protheus.doc} F01COG01
Gera os arquivos do Cognos a partir do Protheus (versao manual).
  1 Realizado contabil  SAP_AAAAMMDD_HHMMSS.TXT                (CT2, sem cabecalho)
  2 Centros de custo    Extrator_CC_DD.MM.AAAA.HHMMSS.txt      (CTT)
  3 Centros de lucro    Extrator_CL_DD.MM.AAAA.HHMMSS.txt      (CTH)
  4 Contas contabeis    Extrator_CTARAZAO_DD.MM.AAAA.HHMMSS.txt(CT1)
  5 Divisoes            Extrator_Divisao_DD.MM.AAAA.HHMMSS.txt (cadastro de empresas)
  6 Empresas            Extrator_Empresa_DD.MM.AAAA.HHMMSS.txt (cadastro de empresas)
  7 Ordens internas     Extrator_OINTERNA_DD.MM.AAAA.HHMMSS.txt(CTD)
@type user function
@since 18/11/2026
@history 03/12/2026; Joni; chamado 001036 - fase 1 do mapeamento do funcional (realizado, contas e ordens internas)
@history 03/12/2026; Joni; chamado 001036 - fase 2: CC, CL, divisoes e empresas pela tabela SZT e pelas SX5 Z1/Z2/Z3/Z6
@history 04/12/2026; Joni; chamado 001036 - job U_F01COGJB (envio automatico D-1 para a pasta do parametro)
@history 05/12/2026; Joni; chamado 001036 - SX5 Z1/Z2/Z3/Z6 da unidade ou com a filial em branco; abre a SZT antes das consultas
/*/
User Function F01COG01()

	Local aPerg  := {}
	Local aRet   := {}
	Local aTipos := {"1=Realizado contabil (SAP_)", "2=Centros de custo", "3=Centros de lucro", "4=Contas contabeis", ;
	                 "5=Divisoes", "6=Empresas", "7=Ordens internas", "8=Todos"}
	Local dIni   := CToD("")
	Local dFim   := CToD("")
	Local cTipo  := ""
	Local cLocal := ""
	Local aLog   := {}

	//pelo menu o ambiente ja vem aberto; como programa inicial (teste no WebApp) nao: abre no Grupo Caoa / Anapolis Matriz
	If Type("cFilAnt") == "U"
		RpcSetType(3)
		RpcSetEnv("01", "2010022001")
	EndIf

	//o realizado vai sempre D-1 (hoje 03/12 -> lancamentos de 02/12); para reprocessar, o usuario muda as datas
	dIni := dDataBase - 1
	dFim := dDataBase - 1

	aAdd(aPerg, {2, "Arquivo",         "8",  aTipos, 110, "", .T.})
	aAdd(aPerg, {1, "Lancamentos de",  dIni, "", "", "", "", 50, .T.})
	aAdd(aPerg, {1, "Lancamentos ate", dFim, "", "", "", "", 50, .T.})
	aAdd(aPerg, {2, "Copiar para esta maquina", "1", {"1=Sim", "2=Nao (so no servidor)"}, 110, "", .T.})

	If !ParamBox(aPerg, "Integracao Cognos - gerar arquivos", @aRet)
		Return
	EndIf

	//o combo devolve o texto inicial ("8") ou, se o usuario mudar, a posicao (numero)
	cTipo := IIf(ValType(aRet[1]) == "N", cValToChar(aRet[1]), Left(AllTrim(aRet[1]), 1))
	dIni  := aRet[2]
	dFim  := aRet[3]
	If dFim < dIni
		MsgStop("A data final e menor que a inicial.", "Cognos")
		Return
	EndIf

	//pasta local para receber a copia (16 = GETF_LOCALHARD, 128 = GETF_RETDIRECTORY); vazio = so no servidor
	If IIf(ValType(aRet[4]) == "N", aRet[4] == 1, Left(AllTrim(aRet[4]), 1) == "1")
		cLocal := cGetFile("", "Pasta para salvar os arquivos (cancelar = so no servidor)", 0, "C:\", .F., 16 + 128, .T.)
	EndIf

	Processa({|| aLog := CogExec(cTipo, dIni, dFim, cLocal)}, "Integracao Cognos", "Gerando arquivos...", .F.)

	CogResumo(aLog, cLocal)

Return

/*/{Protheus.doc} CogExec
Gera os arquivos pedidos. Retorna o log: {cArquivo, nLinhas, nFaltaDefinir, lCopiado, cErro}.
/*/
Static Function CogExec(cTipo, dIni, dFim, cLocal)

	Local aLog  := {}
	Local aFaz  := {}
	Local aRes  := {}
	Local nI    := 0
	Local cStmp := DToS(Date()) + StrTran(Time(), ":", "")   //AAAAMMDDHHMMSS: o mesmo para todos os arquivos da rodada

	If cTipo == "8"
		aFaz := {"1", "2", "3", "4", "5", "6", "7"}
	Else
		aFaz := {cTipo}
	EndIf

	MakeDir(COG_DIRSRV)
	//SZT e tabela nova (update do chamado 001036): abrir faz o Protheus criar a tabela no banco se ainda nao existir
	//(sem isso, o job que rodar antes de alguem abrir o cadastro F01COG02 daria "table or view does not exist")
	dbSelectArea("SZT")
	If !IsBlind()   //no job (F01COGJB) nao ha tela de progresso
		ProcRegua(Len(aFaz))
	EndIf

	For nI := 1 To Len(aFaz)
		If !IsBlind()
			IncProc("Arquivo " + cValToChar(nI) + " de " + cValToChar(Len(aFaz)))
		EndIf
		Do Case
			Case aFaz[nI] == "1"
				aRes := CogReal(dIni, dFim, cStmp)
			Case aFaz[nI] == "2"
				aRes := CogCC(cStmp)
			Case aFaz[nI] == "3"
				aRes := CogCL(cStmp)
			Case aFaz[nI] == "4"
				aRes := CogConta(cStmp)
			Case aFaz[nI] == "5"
				aRes := CogDiv(cStmp)
			Case aFaz[nI] == "6"
				aRes := CogEmp(cStmp)
			Case aFaz[nI] == "7"
				aRes := CogOI(cStmp)
		EndCase
		//copia para a pasta local (WebAgent no WebApp)
		If Empty(aRes[5]) .And. !Empty(cLocal)
			aRes[4] := CpyS2T(COG_DIRSRV + aRes[1], cLocal, .F.)
			//o servidor grava o nome em minusculas; o layout exige o nome exato (SAP_...TXT, Extrator_CC_...txt)
			If aRes[4] .And. !(Lower(aRes[1]) == aRes[1])
				FRename(CogBarra(cLocal) + Lower(aRes[1]), CogBarra(cLocal) + aRes[1])
			EndIf
		EndIf
		aAdd(aLog, aRes)
	Next nI

Return aLog

/*/{Protheus.doc} CogResumo
Mostra o que foi gerado.
/*/
Static Function CogResumo(aLog, cLocal)

	Local cMsg := ""
	Local nI   := 0

	For nI := 1 To Len(aLog)
		cMsg += aLog[nI][1] + CRLF
		If !Empty(aLog[nI][5])
			cMsg += "   ERRO: " + aLog[nI][5] + CRLF
		Else
			cMsg += "   " + cValToChar(aLog[nI][2]) + " linhas"
			If aLog[nI][3] > 0
				cMsg += ", " + cValToChar(aLog[nI][3]) + " colunas com " + COG_FALTA
			EndIf
			cMsg += CRLF
			If !Empty(cLocal) .And. !aLog[nI][4]
				cMsg += "   (nao copiou para a pasta local)" + CRLF
			EndIf
		EndIf
	Next nI

	cMsg += CRLF + "Servidor: " + COG_DIRSRV
	If !Empty(cLocal)
		cMsg += CRLF + "Copia local: " + cLocal
	EndIf

	MsgInfo(cMsg, "Integracao Cognos")

Return

/*/{Protheus.doc} F01COGJB
Job diario da integracao Cognos (chamado 001036, 04/12/2026: "envio automatico - seguir conforme a sugestao").
Gera os 7 arquivos com o realizado de D-1 (dDataBase - 1), sem tela, em \cognos\ e copia para a pasta do parametro
CMV_CTB002 (pasta no servidor Protheus, a partir do rootpath). A ida dos arquivos para o Cognos fica com a TI da CAOA.
Cadastro no Schedule (SIGACFG > Schedule): rotina U_F01COGJB, empresa 01, filial 2010022001, diario de madrugada.
Tambem roda por [OnStart]/job do appserver.ini: aParam = {empresa, filial}.
@type user function
@since 04/12/2026
@history 04/12/2026; Joni; chamado 001036 - envio automatico por job
/*/
User Function F01COGJB(aParam)

	Local lAbriu := .F.
	Local cEmp   := "01"
	Local cFil   := "2010022001"
	Local cDest  := ""
	Local aLog   := {}
	Local nI     := 0
	Local cArq   := ""
	Local dD1    := CToD("")

	//sem ambiente (job do appserver.ini ou Schedule antigo): abre na empresa/filial recebida ou no Grupo Caoa / Anapolis
	If Type("cFilAnt") == "U"
		If ValType(aParam) == "A" .And. Len(aParam) >= 2 .And. ValType(aParam[1]) == "C" .And. ValType(aParam[2]) == "C"
			cEmp := aParam[1]
			cFil := aParam[2]
		EndIf
		RpcSetType(3)
		RpcSetEnv(cEmp, cFil)
		lAbriu := .T.
	EndIf

	//uma rodada por vez
	If !LockByName("F01COGJB", .F., .F.)
		ConOut("[F01COGJB] " + DToC(Date()) + " " + Time() + " ja existe uma rodada em andamento; saindo")
		If lAbriu
			RpcClearEnv()
		EndIf
		Return
	EndIf

	dD1   := dDataBase - 1
	cDest := AllTrim(SuperGetMV(COG_PARDIR, .F., ""))
	ConOut("[F01COGJB] " + DToC(Date()) + " " + Time() + " inicio - realizado de " + DToC(dD1) + " - destino: " + ;
	       IIf(Empty(cDest), "(parametro " + COG_PARDIR + " vazio: so " + COG_DIRSRV + ")", cDest))

	aLog := CogExec("8", dD1, dD1, "")

	If !Empty(cDest)
		cDest := CogBarra(cDest)
		MakeDir(cDest)
	EndIf
	For nI := 1 To Len(aLog)
		cArq := aLog[nI][1]
		If !Empty(aLog[nI][5])
			ConOut("[F01COGJB] " + cArq + " ERRO: " + aLog[nI][5])
			Loop
		EndIf
		If !Empty(cDest)
			aLog[nI][4] := __CopyFile(COG_DIRSRV + cArq, cDest + cArq)
			//o servidor pode gravar o nome em minusculas; o layout exige o nome exato
			If aLog[nI][4] .And. !(Lower(cArq) == cArq) .And. File(cDest + Lower(cArq)) .And. !File(cDest + cArq)
				FRename(cDest + Lower(cArq), cDest + cArq)
			EndIf
		EndIf
		ConOut("[F01COGJB] " + cArq + " - " + cValToChar(aLog[nI][2]) + " linhas" + ;
		       IIf(Empty(cDest), "", IIf(aLog[nI][4], " - copiado", " - NAO copiou para " + cDest)))
	Next nI

	ConOut("[F01COGJB] " + DToC(Date()) + " " + Time() + " fim")
	UnLockByName("F01COGJB", .F., .F.)

	If lAbriu
		RpcClearEnv()
	EndIf

Return

/*/{Protheus.doc} SchedDef
Definicao para o Schedule (SIGACFG): processo sem pergunta; empresa e filial vem do agendamento.
/*/
Static Function SchedDef()
Return {"P", "PARAMDEF", "", {}, ""}

//=====================================================================================================================
// 1. Realizado contabil - SAP_AAAAMMDD_HHMMSS.TXT, sem cabecalho, 11 colunas
//=====================================================================================================================
Static Function CogReal(dIni, dFim, cStmp)

	Local cArq    := "SAP_" + Left(cStmp, 8) + "_" + Right(cStmp, 6) + ".TXT"
	Local aRes    := {cArq, 0, 0, .F., ""}
	Local aSM0    := CogSM0()
	Local cCT2    := RetSqlName("CT2")
	Local cCTT    := RetSqlName("CTT")
	Local cCT1    := RetSqlName("CT1")
	Local cWhere  := ""
	Local cSql    := ""
	Local cAli    := ""
	Local cDivFil := ""
	Local nH      := 0
	Local nI      := 0

	//lancamento valido: ativo, filiais da Montadora, periodo, saldo real (9 = pre-lancamento), moeda 1.
	//Sem filtro de LP: o realizado e a contabilidade inteira e tem de bater com o balancete.
	cWhere := " WHERE CT2.D_E_L_E_T_ = ' '" + ;
	          " AND CT2.CT2_FILIAL LIKE '" + COG_EMPSAP + "%'" + ;
	          " AND CT2.CT2_DATA BETWEEN '" + DToS(dIni) + "' AND '" + DToS(dFim) + "'" + ;
	          " AND CT2.CT2_TPSALD = '1'" + ;
	          " AND CT2.CT2_MOEDLC = '01'"
	//A CONFIRMAR: tirar o que veio do SAP (ZSAPF007)? -> + " AND CT2.CT2_XSAP = ' '"

	//divisao da filial (4 ultimos digitos do CNPJ, regra do CMVSAP08): usada quando o lancamento nao tem CC
	//ou o CC nao tem divisao. Montada aqui para a soma sair agrupada ja na consulta.
	cDivFil := "CASE TRIM(FILIAL)"
	For nI := 1 To Len(aSM0)
		cDivFil += " WHEN '" + aSM0[nI][1] + "' THEN '" + aSM0[nI][4] + "'"
	Next nI
	cDivFil += " ELSE '" + COG_FALTA + "' END"

	//SQL Oracle (REGEXP_LIKE, NVL, LPAD, ||): sem ChangeQuery
	//Agrupamento do mapeamento do funcional: ano + mes + centro de lucro + segmento + CC + conta. Empresa, divisao e ordem
	//tambem sao colunas do arquivo e entram no agrupamento (sem elas, uma linha teria mais de uma ordem).
	cSql := "SELECT ANO, MES, EMPRESA, DIVISAO, CL, SEGMENTO, CCUSTO, CONTA, ORDEM, SUM(VALOR) VALOR FROM ("
	cSql += " SELECT ANO, MES, CL, CONTA, VALOR,"
	//empresa e divisao: as do centro de custo (CTT_XEMPRE / CTT_XDIVIS); sem CC, as da filial do lancamento
	cSql += "  NVL(EMP_CC, SUBSTR(FILIAL, 1, 4)) EMPRESA,"
	cSql += "  NVL(DIV_CC, " + cDivFil + ") DIVISAO,"
	//segmento: o do CC (CTT_XSEGME, como a planilha); CC sem segmento: o do centro de lucro (CTH_XSEGME);
	//sem nenhum dos dois: 1o digito do CL + 000 (regra provisoria anterior, so para a coluna nao sair vazia)
	cSql += "  NVL(SEG_CC, NVL(SEG_CL, SUBSTR(CL, 1, 1) || '000')) SEGMENTO,"
	cSql += "  NVL(CC, 'NA' || CL) CCUSTO,"
	cSql += "  CASE WHEN REGEXP_LIKE(ITEM, '^[0-9]+$') THEN"
	cSql += "    CASE WHEN LENGTH(ITEM) = 10 THEN SUBSTR(ITEM, 1, 4) || '0' || SUBSTR(ITEM, 5) ELSE ITEM END"
	cSql += "  ELSE 'NA' END ORDEM"
	cSql += " FROM ("
	cSql += "  SELECT SUBSTR(L.DATA_LCTO, 1, 4) ANO, SUBSTR(L.DATA_LCTO, 5, 2) MES, TRIM(L.FILIAL) FILIAL,"
	cSql += "   TRIM(L.CC) CC, TRIM(L.CONTA) CONTA, TRIM(L.ITEM) ITEM,"
	//centro de lucro: o do lancamento (CT2_CLVLDB / CT2_CLVLCR), conforme o mapeamento do funcional
	cSql += "   TRIM(L.CLVL) CL,"
	cSql += "   TRIM(CTT.CTT_XSEGME) SEG_CC, TRIM(CTH.CTH_XSEGME) SEG_CL,"
	cSql += "   TRIM(CTT.CTT_XEMPRE) EMP_CC, LPAD(TRIM(CTT.CTT_XDIVIS), 4, '0') DIV_CC,"
	//sinal pela natureza da conta (CT1_NORMAL): devedora (1) = debito positivo e credito negativo;
	//credora (2) = credito positivo e debito negativo (receita a credito +, despesa a debito +)
	cSql += "   L.VALOR * CASE WHEN CT1.CT1_NORMAL = '2' THEN -1 ELSE 1 END VALOR"
	cSql += "  FROM ("
	//lado debito (+): CT2_DC 1 e 3 (partida dobrada); o 4 e so continuacao de historico
	cSql += "   SELECT CT2.CT2_FILIAL FILIAL, CT2.CT2_DATA DATA_LCTO, CT2.CT2_DEBITO CONTA, CT2.CT2_CCD CC,"
	cSql += "          CT2.CT2_CLVLDB CLVL, CT2.CT2_ITEMD ITEM, CT2.CT2_VALOR VALOR"
	cSql += "     FROM " + cCT2 + " CT2" + cWhere + " AND CT2.CT2_DC IN ('1', '3')"
	cSql += "   UNION ALL"
	//lado credito (-): CT2_DC 2 e 3
	cSql += "   SELECT CT2.CT2_FILIAL, CT2.CT2_DATA, CT2.CT2_CREDIT, CT2.CT2_CCC,"
	cSql += "          CT2.CT2_CLVLCR, CT2.CT2_ITEMC, -CT2.CT2_VALOR"
	cSql += "     FROM " + cCT2 + " CT2" + cWhere + " AND CT2.CT2_DC IN ('2', '3')"
	cSql += "  ) L"
	cSql += "  LEFT JOIN " + cCTT + " CTT ON CTT.CTT_FILIAL = '" + xFilial("CTT") + "'"
	cSql += "   AND CTT.CTT_CUSTO = L.CC AND CTT.D_E_L_E_T_ = ' ' AND L.CC <> ' '"
	cSql += "  LEFT JOIN " + cCT1 + " CT1 ON CT1.CT1_FILIAL = '" + xFilial("CT1") + "'"
	cSql += "   AND CT1.CT1_CONTA = L.CONTA AND CT1.D_E_L_E_T_ = ' '"
	cSql += "  LEFT JOIN " + RetSqlName("CTH") + " CTH ON CTH.CTH_FILIAL = '" + xFilial("CTH") + "'"
	cSql += "   AND CTH.CTH_CLVL = L.CLVL AND CTH.D_E_L_E_T_ = ' ' AND L.CLVL <> ' '"
	cSql += " )"
	cSql += ") GROUP BY ANO, MES, EMPRESA, DIVISAO, CL, SEGMENTO, CCUSTO, CONTA, ORDEM"
	cSql += " ORDER BY ANO, MES, EMPRESA, DIVISAO, CCUSTO, CONTA, ORDEM"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da CT2"
		Return aRes
	EndIf
	TCSetField(cAli, "VALOR", "N", 18, 2)

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		While (cAli)->(!EoF())
			CogGrava(nH, @aRes, { ;
				(cAli)->ANO, ;                          // 1 Ano
				(cAli)->MES, ;                          // 2 Mes
				(cAli)->EMPRESA, ;                      // 3 Empresa (CTT_XEMPRE do CC; sem CC, 4 primeiros da filial)
				(cAli)->DIVISAO, ;                      // 4 Divisao (CTT_XDIVIS do CC; sem CC, a da filial)
				(cAli)->CL, ;                           // 5 Centro de Lucro (do lancamento)
				(cAli)->SEGMENTO, ;                     // 6 Segmento (CTT_XSEGME; vazio: 1o digito do CL + 000 - provisorio)
				(cAli)->CCUSTO, ;                       // 7 Centro de Custo (sem CC: NA + CL)
				(cAli)->CONTA, ;                        // 8 Conta
				CogValor((cAli)->VALOR), ;              // 9 Valor (virgula decimal, sinal no fim; sinal pela natureza da conta)
				COG_TPDOC, ;                            //10 Tipo de Documento: "NA" (o Protheus nao tem o tipo SAP)
				(cAli)->ORDEM})                         //11 Ordem (ordem interna com um zero a mais no meio; marca = NA)
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 2. Centros de custo - Extrator_CC, com cabecalho, 18 colunas
//=====================================================================================================================
Static Function CogCC(cStmp)

	Local cArq  := "Extrator_CC_" + CogStmpCad(cStmp) + ".txt"
	Local aRes  := {cArq, 0, 0, .F., ""}
	Local cSql  := ""
	Local cAli  := ""
	Local nH    := 0
	Local cCL   := ""
	Local cSeg  := ""
	Local cX5   := xFilial("SX5")

	//fase 2 (chamado 001036): o CC traz os campos novos; nomes e descricoes vem do centro de lucro (CTH), da tabela de
	//divisoes (SZT, chave empresa + divisao) e das tabelas genericas Z1 (empresa), Z2 (grupo), Z3 (bandeira), Z6 (depto)
	cSql := "SELECT CTT.CTT_CUSTO, CTT.CTT_DESC01, CTT.CTT_XEMPRE, CTT.CTT_XCLUCR, CTT.CTT_XSEGME,"
	cSql += " LPAD(TRIM(CTT.CTT_XDIVIS), 4, '0') DIVISAO, CTT.CTT_DTEXSF, CTT.CTT_DTEXIS,"
	cSql += " CTT.CTT_XTPCC, CTT.CTT_XRESP, CTT.CTT_XDEPTO, CTT.CTT_XGRPEM, CTT.CTT_XBAND,"
	cSql += " CL.CTH_DESC01 CL_DESC, CL.CTH_DESC02 CL_DESC2, CL.CTH_XSEGME CL_SEG,"
	cSql += " ZT.ZT_XNEMP, ZT.ZT_XDDIV, ZT.ZT_XDEMP, ZT.ZT_XDBAND,"
	cSql += " X1.X5_DESCRI EMP_NOME, X2.X5_DESCRI GRP_DESC, X3.X5_DESCRI BAN_DESC, X6.X5_DESCRI DEP_DESC"
	cSql += " FROM " + RetSqlName("CTT") + " CTT"
	cSql += " LEFT JOIN " + RetSqlName("CTH") + " CL ON CL.CTH_FILIAL = '" + xFilial("CTH") + "'"
	cSql += "  AND CL.CTH_CLVL = CTT.CTT_XCLUCR AND CL.D_E_L_E_T_ = ' ' AND CTT.CTT_XCLUCR <> ' '"
	cSql += " LEFT JOIN " + RetSqlName("SZT") + " ZT ON ZT.ZT_FILIAL = '" + xFilial("SZT") + "'"
	cSql += "  AND ZT.ZT_XEMP = CTT.CTT_XEMPRE AND ZT.ZT_XDIV = LPAD(TRIM(CTT.CTT_XDIVIS), 4, '0') AND ZT.D_E_L_E_T_ = ' '"
	cSql += CogJoinX5("X1", COG_X5EMP, "CTT.CTT_XEMPRE", cX5)
	cSql += CogJoinX5("X2", COG_X5GRP, "CTT.CTT_XGRPEM", cX5)
	cSql += CogJoinX5("X3", COG_X5BAN, "CTT.CTT_XBAND", cX5)
	cSql += CogJoinX5("X6", COG_X5DEP, "CTT.CTT_XDEPTO", cX5)
	cSql += " WHERE CTT.CTT_FILIAL = '" + xFilial("CTT") + "' AND CTT.CTT_CLASSE = '2' AND CTT.D_E_L_E_T_ = ' '"
	cSql += " ORDER BY CTT.CTT_CUSTO"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da CTT"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Centro Custo", "Descrição", "Empresa", "Nome da Firma", "Centro de Lucro", ;
			"Text. Breve Ce. Luc.", "Segmento", "Txt.", "Divisão", "Denominação", "Tipo centro custo", "Válido Até", ;
			"Responsável", "Departamento", "Depto. Descrição", "Grupo Empresa", "Bandeira", "Data Entrada"}, .T.)
		While (cAli)->(!EoF())
			cCL  := AllTrim((cAli)->CTT_XCLUCR)
			//segmento: o do CC (gatilho do centro de lucro); sem ele, o do centro de lucro; sem os dois, 1o digito + 000
			cSeg := CogOu((cAli)->CTT_XSEGME, (cAli)->CL_SEG, "")
			If Empty(cSeg) .And. !Empty(cCL)
				cSeg := Left(cCL, 1) + "000"
			EndIf
			CogGrava(nH, @aRes, { ;
				(cAli)->CTT_CUSTO, ;                                       // 1 Centro Custo
				(cAli)->CTT_DESC01, ;                                      // 2 Descricao
				(cAli)->CTT_XEMPRE, ;                                      // 3 Empresa
				CogOu((cAli)->ZT_XNEMP, (cAli)->EMP_NOME), ;               // 4 Nome da Firma (SZT; senao SX5 Z1)
				cCL, ;                                                     // 5 Centro de Lucro
				(cAli)->CL_DESC, ;                                         // 6 Text. Breve Ce. Luc. (CTH_DESC01)
				CogOu(cSeg), ;                                             // 7 Segmento
				CogOu((cAli)->CL_DESC2), ;                                 // 8 Txt. (CTH_DESC02 do centro de lucro)
				(cAli)->DIVISAO, ;                                         // 9 Divisao (177 -> 0177)
				CogOu((cAli)->ZT_XDDIV), ;                                 //10 Denominacao (SZT)
				CogOu((cAli)->CTT_XTPCC), ;                                //11 Tipo centro custo (SX5 Z4)
				CogData((cAli)->CTT_DTEXSF, "31.12.9999"), ;               //12 Valido Ate
				CogOu((cAli)->CTT_XRESP), ;                                //13 Responsavel
				CogOu((cAli)->CTT_XDEPTO), ;                               //14 Departamento (SX5 Z6)
				CogOu((cAli)->DEP_DESC), ;                                 //15 Depto. Descricao (SX5 Z6)
				CogOu((cAli)->GRP_DESC, (cAli)->ZT_XDEMP), ;               //16 Grupo Empresa (descricao: SX5 Z2; senao SZT)
				CogOu((cAli)->BAN_DESC, (cAli)->ZT_XDBAND), ;              //17 Bandeira (descricao: SX5 Z3; senao SZT)
				CogData((cAli)->CTT_DTEXIS, "")})                          //18 Data Entrada
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 3. Centros de lucro - Extrator_CL, com cabecalho, 4 colunas
//=====================================================================================================================
Static Function CogCL(cStmp)

	Local cArq := "Extrator_CL_" + CogStmpCad(cStmp) + ".txt"
	Local aRes := {cArq, 0, 0, .F., ""}
	Local cSql := ""
	Local cAli := ""
	Local nH   := 0
	Local cCL  := ""
	Local cSeg := ""

	//fase 2 (chamado 001036): segmento no campo novo CTH_XSEGME e a descricao do segmento no CTH_DESC02
	cSql := "SELECT CTH_CLVL, CTH_DESC01, CTH_DESC02, CTH_XSEGME FROM " + RetSqlName("CTH")
	cSql += " WHERE CTH_FILIAL = '" + xFilial("CTH") + "' AND CTH_CLASSE = '2' AND D_E_L_E_T_ = ' '"
	cSql += " ORDER BY CTH_CLVL"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da CTH"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Código do Centro de Lucro", "Descrição do Centro de Lucro", ;
			"Campo segmento no relatório FAGLL3", "Descrição do Segmento"}, .T.)
		While (cAli)->(!EoF())
			cCL  := AllTrim((cAli)->CTH_CLVL)
			cSeg := AllTrim((cAli)->CTH_XSEGME)
			If Empty(cSeg)
				cSeg := Left(cCL, 1) + "000"            //centro de lucro ainda sem segmento: regra provisoria anterior
			EndIf
			CogGrava(nH, @aRes, {cCL, (cAli)->CTH_DESC01, cSeg, CogOu((cAli)->CTH_DESC02)})
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 4. Contas contabeis - Extrator_CTARAZAO, com cabecalho, 4 colunas, so analiticas
//=====================================================================================================================
Static Function CogConta(cStmp)

	Local cArq := "Extrator_CTARAZAO_" + CogStmpCad(cStmp) + ".txt"
	Local aRes := {cArq, 0, 0, .F., ""}
	Local cSql := ""
	Local cAli := ""
	Local nH   := 0

	cSql := "SELECT CT1_CONTA, CT1_DESC01, CT1_DTEXIS FROM " + RetSqlName("CT1")
	cSql += " WHERE CT1_FILIAL = '" + xFilial("CT1") + "' AND CT1_CLASSE = '2' AND D_E_L_E_T_ = ' '"
	cSql += " ORDER BY CT1_CONTA"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da CT1"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Conta do Razão", "Descrição Conta Razão", "Conta-Descrição", "Entrado em"}, .T.)
		While (cAli)->(!EoF())
			CogGrava(nH, @aRes, { ;
				(cAli)->CT1_CONTA, ;
				(cAli)->CT1_DESC01, ;
				AllTrim((cAli)->CT1_CONTA) + " - " + AllTrim((cAli)->CT1_DESC01), ;
				CogData((cAli)->CT1_DTEXIS, "")})     //Entrado em: CT1_DTEXIS (mapeamento do funcional, 03/12/2026)
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 5. Divisoes - Extrator_Divisao, com cabecalho, 4 colunas (filiais do grupo atual)
//=====================================================================================================================
Static Function CogDiv(cStmp)

	Local cArq := "Extrator_Divisao_" + CogStmpCad(cStmp) + ".txt"
	Local aRes := {cArq, 0, 0, .F., ""}
	Local aSM0 := {}
	Local cSql := ""
	Local cAli := ""
	Local nH   := 0
	Local nI   := 0

	//fase 2 (chamado 001036): as divisoes saem da tabela SZT (cadastro F01COG02)
	cSql := "SELECT ZT_XEMP, ZT_XDIV, ZT_XDDIV FROM " + RetSqlName("SZT")
	cSql += " WHERE ZT_FILIAL = '" + xFilial("SZT") + "' AND D_E_L_E_T_ = ' '"
	cSql += " ORDER BY ZT_XEMP, ZT_XDIV"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da SZT"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Empresa", "Divisão", "Denominação", "Tipo Loja"}, .T.)
		While (cAli)->(!EoF())
			CogGrava(nH, @aRes, {(cAli)->ZT_XEMP, (cAli)->ZT_XDIV, CogOu((cAli)->ZT_XDDIV), COG_1ESP})  //Tipo Loja: 1 espaco
			(cAli)->(dbSkip())
		EndDo
		//tabela ainda vazia (antes do cadastro): as filiais do grupo, como na versao anterior
		If aRes[2] == 0
			aSM0 := CogSM0()
			For nI := 1 To Len(aSM0)
				CogGrava(nH, @aRes, {Left(aSM0[nI][1], 4), aSM0[nI][4], aSM0[nI][2], COG_1ESP})
			Next nI
		EndIf
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 6. Empresas - Extrator_Empresa, com cabecalho, 4 colunas (uma linha por empresa SAP do grupo atual)
//=====================================================================================================================
Static Function CogEmp(cStmp)

	Local cArq := "Extrator_Empresa_" + CogStmpCad(cStmp) + ".txt"
	Local aRes := {cArq, 0, 0, .F., ""}
	Local cSql := ""
	Local cAli := ""
	Local nH   := 0
	Local cX5  := xFilial("SX5")

	//fase 2 (chamado 001036): uma linha por empresa da tabela SZT; nome, bandeira e grupo pela descricao
	//(SZT; senao as tabelas genericas Z1, Z3 e Z2)
	cSql := "SELECT ZT.ZT_XEMP, MAX(ZT.ZT_XNEMP) NEMP, MAX(ZT.ZT_XDBAND) DBAND, MAX(ZT.ZT_XDEMP) DEMP,"
	cSql += " MAX(X1.X5_DESCRI) EMP_NOME, MAX(X3.X5_DESCRI) BAN_DESC, MAX(X2.X5_DESCRI) GRP_DESC"
	cSql += " FROM " + RetSqlName("SZT") + " ZT"
	cSql += CogJoinX5("X1", COG_X5EMP, "ZT.ZT_XEMP", cX5)
	cSql += CogJoinX5("X2", COG_X5GRP, "ZT.ZT_XGEMP", cX5)
	cSql += CogJoinX5("X3", COG_X5BAN, "ZT.ZT_XBAND", cX5)
	cSql += " WHERE ZT.ZT_FILIAL = '" + xFilial("SZT") + "' AND ZT.D_E_L_E_T_ = ' '"
	cSql += " GROUP BY ZT.ZT_XEMP ORDER BY ZT.ZT_XEMP"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da SZT"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Código da Empresa", "Nome da Empresa", "Bandeira", "Grupo Empresa"}, .T.)
		While (cAli)->(!EoF())
			CogGrava(nH, @aRes, {(cAli)->ZT_XEMP, CogOu((cAli)->NEMP, (cAli)->EMP_NOME), ;
				CogOu((cAli)->DBAND, (cAli)->BAN_DESC), CogOu((cAli)->DEMP, (cAli)->GRP_DESC)})
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// 7. Ordens internas - Extrator_OINTERNA, com cabecalho, 5 colunas (itens contabeis que sao ordem: codigo numerico)
//=====================================================================================================================
Static Function CogOI(cStmp)

	Local cArq   := "Extrator_OINTERNA_" + CogStmpCad(cStmp) + ".txt"
	Local aRes   := {cArq, 0, 0, .F., ""}
	Local cSql   := ""
	Local cAli   := ""
	Local nH     := 0
	Local cOrdem := ""

	cSql := "SELECT CTD_ITEM, CTD_DESC01, CTD_DTEXIS FROM " + RetSqlName("CTD")
	cSql += " WHERE CTD_FILIAL = '" + xFilial("CTD") + "' AND CTD_CLASSE = '2' AND D_E_L_E_T_ = ' '"
	cSql += " AND REGEXP_LIKE(TRIM(CTD_ITEM), '^[0-9]+$')"      //as marcas (CH, HY...) tambem sao item contabil: ficam fora
	cSql += " ORDER BY CTD_ITEM"

	cAli := CogQry(cSql)
	If Empty(cAli)
		aRes[5] := "falha na consulta da CTD"
		Return aRes
	EndIf

	nH := CogAbre(cArq, @aRes)
	If nH >= 0
		CogGrava(nH, @aRes, {"Ordem", "Texto breve", "Extraordinário", "Totalizador", "Data de entrada"}, .T.)
		While (cAli)->(!EoF())
			cOrdem := AllTrim((cAli)->CTD_ITEM)
			If Len(cOrdem) == 10
				cOrdem := Left(cOrdem, 4) + "0" + SubStr(cOrdem, 5)   //um zero a mais no meio: 1200002222 -> 12000002222
			EndIf
			CogGrava(nH, @aRes, { ;
				cOrdem, ;
				cOrdem + " - " + AllTrim((cAli)->CTD_DESC01), ;
				COG_1ESP, ;                             //Extraordinario: 1 espaco (mapeamento do funcional, 03/12/2026)
				COG_TOTOI, ;                            //Totalizador: fixo TOTAL_SEM_EXTRAORDINARIO
				CogData((cAli)->CTD_DTEXIS, "")})
			(cAli)->(dbSkip())
		EndDo
		FClose(nH)
	EndIf
	(cAli)->(dbCloseArea())

Return aRes

//=====================================================================================================================
// Funcoes de apoio
//=====================================================================================================================

//executa a consulta; retorna o alias ou "" em caso de erro
Static Function CogQry(cSql)

	Local cAli := GetNextAlias()
	Local oErr := ErrorBlock({|e| Break(e)})
	Local lOk  := .T.

	Begin Sequence
		dbUseArea(.T., "TOPCONN", TCGenQry(,, cSql), cAli, .F., .T.)
	Recover
		lOk := .F.
	End Sequence
	ErrorBlock(oErr)

	If !lOk .Or. Select(cAli) == 0
		ConOut("[F01COG01] falha na consulta: " + TCSqlError())
		ConOut("[F01COG01] " + cSql)
		Return ""
	EndIf

Return cAli

//cria o arquivo no servidor; retorna o handle (ou -1, com o erro no log)
Static Function CogAbre(cArq, aRes)

	Local nH := FCreate(COG_DIRSRV + cArq)

	If nH < 0
		aRes[5] := "nao criou " + COG_DIRSRV + cArq + " (FError " + cValToChar(FError()) + ")"
	EndIf

Return nH

//grava uma linha: colunas separadas por ";", texto em UTF-8, quebra LF. lCab = linha de cabecalho (nao conta)
Static Function CogGrava(nH, aRes, aCols, lCab)

	Local cLin := ""
	Local nI   := 0
	Local cCol := ""
	Local cUtf := ""

	Default lCab := .F.

	For nI := 1 To Len(aCols)
		cCol := CogTxt(aCols[nI])
		If cCol == COG_FALTA .And. !lCab
			aRes[3]++
		EndIf
		cLin += IIf(nI > 1, COG_SEP, "") + cCol
	Next nI

	cUtf := EncodeUTF8(cLin)
	If ValType(cUtf) != "C"
		cUtf := cLin
	EndIf
	FWrite(nH, cUtf + COG_LF)

	If !lCab
		aRes[2]++
	EndIf

Return

//texto limpo para o arquivo: sem espacos nas pontas e sem ";" ou quebra de linha que desmontem a coluna
Static Function CogTxt(xVal)

	Local cRet := ""

	If ValType(xVal) == "C" .And. xVal == COG_1ESP
		Return " "                                  //coluna que o layout pede com 1 espaco
	EndIf

	If ValType(xVal) == "N"
		cRet := cValToChar(xVal)
	ElseIf ValType(xVal) == "C"
		cRet := xVal
	EndIf
	cRet := StrTran(StrTran(StrTran(cRet, Chr(13), " "), Chr(10), " "), COG_SEP, ",")

Return AllTrim(cRet)

//valor do realizado: virgula decimal e sinal negativo no fim (18231848,01-)
Static Function CogValor(nVal)

	Local cRet := ""

	nVal := Round(nVal, 2)
	cRet := StrTran(AllTrim(Str(Abs(nVal), 20, 2)), ".", ",")
	If nVal < 0
		cRet += "-"
	EndIf

Return cRet

//data AAAAMMDD (gravada no banco) -> DD.MM.AAAA; vazia -> cVazio
Static Function CogData(cDtos, cVazio)

	cDtos := AllTrim(cDtos)
	If Empty(cDtos)
		Return cVazio
	EndIf

Return SubStr(cDtos, 7, 2) + "." + SubStr(cDtos, 5, 2) + "." + Left(cDtos, 4)

//pasta com barra no fim
Static Function CogBarra(cDir)
Return IIf(Right(cDir, 1) $ "\/", cDir, cDir + "\")

//carimbo dos cadastros: DD.MM.AAAA.HHMMSS
Static Function CogStmpCad(cStmp)
Return SubStr(cStmp, 7, 2) + "." + SubStr(cStmp, 5, 2) + "." + Left(cStmp, 4) + "." + Right(cStmp, 6)

//filiais do grupo atual: {M0_CODFIL, M0_FILIAL, M0_NOMECOM, divisao SAP (4 ultimos do CNPJ)}
Static Function CogSM0()

	Local aRet  := {}
	Local aArea := GetArea()
	Local nRec  := 0

	dbSelectArea("SM0")
	nRec := SM0->(Recno())
	SM0->(dbGoTop())
	While SM0->(!EoF())
		If AllTrim(SM0->M0_CODIGO) == AllTrim(cEmpAnt)
			aAdd(aRet, {AllTrim(SM0->M0_CODFIL), AllTrim(SM0->M0_FILIAL), AllTrim(SM0->M0_NOMECOM), ;
				SubStr(AllTrim(SM0->M0_CGC), 11, 4)})
		EndIf
		SM0->(dbSkip())
	EndDo
	SM0->(dbGoTo(nRec))
	RestArea(aArea)

Return aRet

//primeiro valor preenchido; nenhum = COG_FALTA (coluna sem cadastro fica visivel no arquivo e no resumo)
Static Function CogOu(c1, c2, c3)

	Local aVal := {c1, c2, c3}
	Local nI   := 0

	For nI := 1 To Len(aVal)
		If ValType(aVal[nI]) == "C" .And. !Empty(aVal[nI])
			Return AllTrim(aVal[nI])
		EndIf
	Next nI

Return IIf(PCount() == 3 .And. ValType(c3) == "C" .And. Empty(c3), "", COG_FALTA)

//LEFT JOIN de uma tabela generica (SX5) pela chave cCampo; a descricao sai como <cApelido>.X5_DESCRI.
//A SX5 da CAOA e exclusiva por unidade (X5_FILIAL 201001 a 201004), mas o update grava as tabelas novas com a filial
//em branco (conferido no DESENV em 05/12/2026): vale a linha da unidade e, sem ela, a linha com a filial em branco.
//Uma linha por chave (subconsulta agrupada), para o LEFT JOIN nao duplicar o centro de custo.
Static Function CogJoinX5(cApelido, cTabela, cCampo, cFilX5)

	Local nTam := Len(cFilX5)
	Local cRet := ""

	cRet := " LEFT JOIN (SELECT TRIM(X5_CHAVE) X5_CHAVE,"
	//a filial na frente da descricao: no MAX a linha da unidade ganha da linha em branco
	cRet += " SUBSTR(MAX(RPAD(X5_FILIAL, " + cValToChar(nTam) + ", ' ') || X5_DESCRI), " + cValToChar(nTam + 1) + ") X5_DESCRI"
	cRet += " FROM " + RetSqlName("SX5") + " WHERE X5_TABELA = '" + cTabela + "' AND D_E_L_E_T_ = ' '"
	cRet += " AND (X5_FILIAL = '" + cFilX5 + "' OR X5_FILIAL = ' ') GROUP BY TRIM(X5_CHAVE)) " + cApelido
	cRet += " ON " + cApelido + ".X5_CHAVE = TRIM(" + cCampo + ") AND " + cCampo + " <> ' '"

Return cRet
