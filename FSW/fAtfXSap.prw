#include "totvs.ch"

#Define DIR_SRV "\importacao_ativo\"
#Define DIR_LOG "\importacao_ativo\logs\"
#Define BLOCO_REG 200   // bens por atualização da barra de progresso

/*/{Protheus.doc} fAtfXSap
	Diagnóstico (somente leitura) dos bens do SN1 com código SAP (N1_XCODSAP) inválido - por exemplo em
	notação científica (2,0123E+12), gravado por CSV salvo no Excel. Gera um CSV com os dados do bem (SN1),
	dos saldos (SN3) e a quantidade de movimentos (SN4), para o cruzamento com o SN1.csv da importação.
	O arquivo é gravado em \importacao_ativo\logs\ e copiado (WebAgent) para a pasta escolhida pelo usuário.
	Não altera nenhum registro.
	@type  User Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@return logical, .T. se o arquivo foi gerado
	@example U_fAtfXSap()
	@history 17/12/2026, Samuel de Vincenzo, Revisão de código (QA): uma linha por bem (SN3 tipo 01
	         agregado), barra de progresso com o total de bens, arquivo em minúsculas. As funções auxiliares
	         (fSoDigito, fPasta, fNomeArq) repetem as do fImpATF de propósito: são Static Function e o
	         diagnóstico não pode depender da rotina de importação.
	@history 17/12/2026, Samuel de Vincenzo, Retorno do QA (X2): códigos gravados como texto e datas em
	         dd/mm/aaaa no CSV, para o Excel não converter. fXls e fDtBr repetem as do fImpATF de propósito.
	@history 17/12/2026, Ronaldo Dantas (QA), Área corrente salva e restaurada (FWGetArea/FWRestArea); barra de
	         progresso atualizada a cada 200 bens (antes, uma atualização da tela por bem no WebApp); fSoDigito
	         por caractere, igual à do fImpATF. Auxiliares repetidas de propósito: fSoDigito, fPasta, fNomeArq,
	         fCriaDir e os #Define DIR_SRV/DIR_LOG; manter fSoDigito igual nos dois fontes.
	/*/
User Function fAtfXSap()

	Local cTipArq := PadR("Arquivos CSV (*.CSV)", 27) + "|*.CSV|"
	Local cStamp  := DToS(Date()) + "_" + StrTran(Time(), ":", "")
	Local cArqSrv := DIR_LOG + "xcodsap_invalido_" + cStamp + ".csv"   // minúsculas: servidor Linux
	Local cLocal  := ""
	Local cDir    := ""
	Local cMsg    := ""
	Local nHdl    := -1
	Local nQtd    := 0
	Local nTot    := 0
	Local lRet    := .F.
	Local aArea   := FWGetArea()

	cLocal := AllTrim(cGetFile(cTipArq, "Selecione qualquer CSV da pasta onde o relatório será gravado (ex.: SN1.csv)", 0, "C:\", .T., 49))
	If Empty(cLocal)
		FWRestArea(aArea)
		Return .F.
	EndIf
	cDir := fPasta(cLocal)

	If !fCriaDir()
		FWRestArea(aArea)
		Return .F.
	EndIf

	nHdl := FCreate(cArqSrv)
	If nHdl < 0
		Aviso("Diagnóstico código SAP", "Não foi possível criar o arquivo " + cArqSrv + " - FERROR " + cValToChar(FError()), {"Ok"}, 2)
		FWRestArea(aArea)
		Return .F.
	EndIf

	Processa({|| fGera(nHdl, @nQtd, @nTot) }, "Diagnóstico código SAP", "Lendo os bens do SN1...")
	FClose(nHdl)
	lRet := .T.

	cMsg := "Bens com código SAP na filial " + cFilAnt + ": " + cValToChar(nTot) + CRLF + ;
	        "Com código SAP inválido: " + cValToChar(nQtd) + CRLF + CRLF
	If CpyS2T(cArqSrv, cDir, .F., .F.)
		cMsg += "Relatório gravado na sua máquina:" + CRLF + cDir + fNomeArq(cArqSrv)
	Else
		cMsg += "Não foi possível copiar para a sua máquina (verifique o WebAgent)." + CRLF + ;
		        "O relatório está no servidor:" + CRLF + cArqSrv
	EndIf
	FWLogMsg("INFO", , "ATF", "fAtfXSap", , "01", "Código SAP inválido: " + cValToChar(nQtd) + " | " + cArqSrv, 0, 0, {})
	Aviso("Diagnóstico código SAP", cMsg, {"Ok"}, 3)
	FWRestArea(aArea)

Return lRet

/*/{Protheus.doc} fGera
	Lê os bens da filial com N1_XCODSAP preenchido e grava no CSV os que não têm só dígitos. Uma linha por
	bem: os dados do SN3 vêm do tipo 01 agregados por bem (valores somados), com a quantidade de registros
	do SN3 e de movimentos do SN4. Sem %nolock%: banco Oracle (MVCC), leitura não bloqueia.
	A barra de progresso é atualizada a cada BLOCO_REG bens: no WebApp cada IncProc é uma ida e volta à tela.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param nHdl, numeric, handle do CSV
	@param nQtd, numeric, (referência) quantidade de bens com código inválido
	@param nTot, numeric, (referência) quantidade de bens com código SAP preenchido
	/*/
Static Function fGera(nHdl, nQtd, nTot)

	Local cAls  := GetNextAlias()
	Local cLin  := ""
	Local nRegs := 0

	// total de bens, só para dimensionar a barra de progresso
	BeginSql Alias cAls
		SELECT COUNT(*) QTD
		  FROM %table:SN1% N1
		 WHERE N1.N1_FILIAL  = %xFilial:SN1%
		   AND N1.N1_XCODSAP <> ' '
		   AND N1.%notDel%
	EndSql
	If !(cAls)->(EoF())
		nRegs := (cAls)->QTD
	EndIf
	(cAls)->(dbCloseArea())
	ProcRegua(Int(nRegs / BLOCO_REG) + 1)

	FWrite(nHdl, "N1_FILIAL;N1_CBASE;N1_ITEM;N1_XCODSAP;N3_XCODSAP;N1_GRUPO;N1_DESCRIC;N1_AQUISIC;N1_QUANTD;" + ;
	             "N1_CHAPA;N1_NFISCAL;N1_ORIGEM;N3_CCONTAB;N3_DINDEPR;N3_VORIG1;N3_VRDACM1;QTD_SN3;QTD_SN4" + CRLF)

	cAls := GetNextAlias()
	BeginSql Alias cAls
		SELECT N1.N1_FILIAL, N1.N1_CBASE, N1.N1_ITEM, N1.N1_XCODSAP, N1.N1_GRUPO, N1.N1_DESCRIC, N1.N1_AQUISIC,
		       N1.N1_QUANTD, N1.N1_CHAPA, N1.N1_NFISCAL, N1.N1_ORIGEM,
		       N3.N3_XCODSAP, N3.N3_CCONTAB, N3.N3_DINDEPR, N3.N3_VORIG1, N3.N3_VRDACM1, N3.QTD_SN3,
		       (SELECT COUNT(*)
		          FROM %table:SN4% N4
		         WHERE N4.N4_FILIAL = N1.N1_FILIAL
		           AND N4.N4_CBASE  = N1.N1_CBASE
		           AND N4.N4_ITEM   = N1.N1_ITEM
		           AND N4.%notDel%) QTD_SN4
		  FROM %table:SN1% N1
		  LEFT JOIN (SELECT N3A.N3_CBASE, N3A.N3_ITEM,
		                    MAX(N3A.N3_XCODSAP) N3_XCODSAP, MAX(N3A.N3_CCONTAB) N3_CCONTAB,
		                    MIN(N3A.N3_DINDEPR) N3_DINDEPR, SUM(N3A.N3_VORIG1) N3_VORIG1,
		                    SUM(N3A.N3_VRDACM1) N3_VRDACM1, COUNT(*) QTD_SN3
		               FROM %table:SN3% N3A
		              WHERE N3A.N3_FILIAL = %xFilial:SN3%
		                AND N3A.N3_TIPO   = '01'
		                AND N3A.%notDel%
		              GROUP BY N3A.N3_CBASE, N3A.N3_ITEM) N3
		    ON N3.N3_CBASE = N1.N1_CBASE
		   AND N3.N3_ITEM  = N1.N1_ITEM
		 WHERE N1.N1_FILIAL  = %xFilial:SN1%
		   AND N1.N1_XCODSAP <> ' '
		   AND N1.%notDel%
		 ORDER BY N1.N1_CBASE, N1.N1_ITEM
	EndSql

	Do While !(cAls)->(EoF())
		nTot++
		If Mod(nTot, BLOCO_REG) == 1
			IncProc("Lendo os bens do SN1: " + cValToChar(nTot) + " de " + cValToChar(nRegs) + ;
			        " - inválidos: " + cValToChar(nQtd))
		EndIf
		If !fSoDigito(AllTrim((cAls)->N1_XCODSAP))
			nQtd++
			// códigos como texto (fXls) e datas em dd/mm/aaaa (fDtBr): o Excel abre sem notação científica,
			// sem perder zeros à esquerda e sem data AAAAMMDD
			cLin := fXls((cAls)->N1_FILIAL) + ";" + fXls((cAls)->N1_CBASE) + ";" + fXls((cAls)->N1_ITEM) + ";" + ;
			        fXls((cAls)->N1_XCODSAP) + ";" + fXls((cAls)->N3_XCODSAP) + ";" + fXls((cAls)->N1_GRUPO) + ";" + ;
			        fTxt((cAls)->N1_DESCRIC) + ";" + fDtBr((cAls)->N1_AQUISIC) + ";" + fNumTxt((cAls)->N1_QUANTD) + ";" + ;
			        fXls((cAls)->N1_CHAPA) + ";" + fXls((cAls)->N1_NFISCAL) + ";" + fTxt((cAls)->N1_ORIGEM) + ";" + ;
			        fXls((cAls)->N3_CCONTAB) + ";" + fDtBr((cAls)->N3_DINDEPR) + ";" + fNumTxt((cAls)->N3_VORIG1) + ";" + ;
			        fNumTxt((cAls)->N3_VRDACM1) + ";" + fNumTxt((cAls)->QTD_SN3) + ";" + fNumTxt((cAls)->QTD_SN4)
			FWrite(nHdl, cLin + CRLF)
		EndIf
		(cAls)->(dbSkip())
	EndDo
	(cAls)->(dbCloseArea())

Return

/*/{Protheus.doc} fTxt
	Texto sem espaços nas pontas e sem ";" (separador do CSV).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param xVal, variant, valor lido da consulta
	@return character, texto
	/*/
Static Function fTxt(xVal)

	Local cRet := ""

	If ValType(xVal) == "C"
		cRet := StrTran(AllTrim(xVal), ";", ",")
	EndIf

Return cRet

/*/{Protheus.doc} fXls
	Código como texto para o Excel: ="201250006101" mantém o código inteiro (sem notação científica) e os
	zeros à esquerda. Vazio continua vazio. Mesma regra do fImpATF.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param xVal, variant, valor lido da consulta
	@return character, texto pronto para o CSV
	/*/
Static Function fXls(xVal)

	Local cRet := fTxt(xVal)

	If !Empty(cRet)
		cRet := '="' + StrTran(cRet, '"', "") + '"'
	EndIf

Return cRet

/*/{Protheus.doc} fDtBr
	Data AAAAMMDD (como vem da consulta) em dd/mm/aaaa, sem depender da configuração da sessão.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param xVal, variant, data lida da consulta (AAAAMMDD)
	@return character, data em dd/mm/aaaa ("" se vazia)
	/*/
Static Function fDtBr(xVal)

	Local cData := fTxt(xVal)
	Local cRet  := ""

	If ValType(xVal) == "D"
		cData := DToS(xVal)
	EndIf
	If Len(cData) == 8
		cRet := SubStr(cData, 7, 2) + "/" + SubStr(cData, 5, 2) + "/" + Left(cData, 4)
	EndIf

Return cRet

/*/{Protheus.doc} fNumTxt
	Número como texto com vírgula decimal (Excel em português).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param xVal, variant, valor lido da consulta
	@return character, número formatado
	/*/
Static Function fNumTxt(xVal)

	Local cRet := ""

	If ValType(xVal) == "N"
		cRet := StrTran(cValToChar(xVal), ".", ",")
	ElseIf ValType(xVal) == "C"
		cRet := StrTran(AllTrim(xVal), ".", ",")
	EndIf

Return cRet

/*/{Protheus.doc} fSoDigito
	Indica se o texto é composto só por dígitos (código SAP válido). Mesma regra do fImpATF.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cTexto, character, texto a verificar
	@return logical, .T. se não vazio e só com dígitos
	@history 17/12/2026, Ronaldo Dantas (QA), Conferência caractere a caractere (igual à do fImpATF).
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

/*/{Protheus.doc} fCriaDir
	Cria, se não existirem, as pastas do relatório no servidor (a partir do RootPath).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@return logical, .T. se as pastas existem
	/*/
Static Function fCriaDir()

	Local aDir := {DIR_SRV, DIR_LOG}
	Local lRet := .T.
	Local nX   := 0

	For nX := 1 To Len(aDir)
		If !ExistDir(aDir[nX], Nil, .F.) .And. MakeDir(aDir[nX], Nil, .F.) != 0
			Aviso("Diagnóstico código SAP", "Não foi possível criar a pasta " + aDir[nX] + " no servidor - FERROR " + cValToChar(FError()), {"Ok"}, 2)
			lRet := .F.
			Exit
		EndIf
	Next nX

Return lRet

/*/{Protheus.doc} fPasta
	Pasta de um caminho completo (com a barra final).
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cCaminho, character, caminho completo do arquivo
	@return character, pasta
	/*/
Static Function fPasta(cCaminho)

	Local nPos := Max(RAt("\", cCaminho), RAt("/", cCaminho))

Return Left(cCaminho, nPos)

/*/{Protheus.doc} fNomeArq
	Nome do arquivo de um caminho completo.
	@type  Static Function
	@author Samuel de Vincenzo
	@since 17/12/2026
	@param cCaminho, character, caminho completo do arquivo
	@return character, nome do arquivo
	/*/
Static Function fNomeArq(cCaminho)

	Local nPos := Max(RAt("\", cCaminho), RAt("/", cCaminho))

Return SubStr(cCaminho, nPos + 1)
