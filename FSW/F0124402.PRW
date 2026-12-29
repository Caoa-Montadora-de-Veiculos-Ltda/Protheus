#Include "Protheus.ch"
#IFNDEF CRLF
	#DEFINE CRLF Chr(13) + Chr(10)
#ENDIF

/*/{Protheus.doc} F0124402
MIT031 / ID244 - Conversao da Classificacao ja gravada para a lista de 6 (e-mail da Natalya, 13/11/2026 17:21).

Mapa, aplicado a partir do valor ORIGINAL de cada registro, numa passada so (os codigos se cruzam: 2->1, 4->5,
5->6; nunca converter em updates sequenciais):
  gravado hoje            -> lista nova
  2 Ativo Fixo            -> 1 OI - Ativo/Imobilizado
  3 Contingencia          -> pelo B1_TIPO do produto: AI -> 1, SV -> 3, demais -> 2 (OI - Uso/Consumo)
  4 Uso e Consumo         -> 5 Uso/Consumo - Sem OI
  5 Servicos              -> 6 Servico - Sem OI
  1 Estoque               -> destino A DEFINIR: parametro "Destino do 1" (vazio = nao converte). Sem destino, os
                             registros vao para a lista _1estoque.csv. ATENCAO: depois da conversao principal o 1
                             passa a ser "OI - Ativo" e o 1 antigo so e identificado pela lista (recno).
  9 Outros                -> encerrado fica 9; aberto vai para a lista _9abertos.csv (a Compras escolhe o codigo).
                             Grupo de produto (SBM): opcao "Limpar BM_XTPSC = 9" (desligada) deixa o campo vazio.
O retorno das listas (mesmo arquivo, coluna codigo_novo preenchida) e gravado validando o codigo pelo tipo do
produto (U_F0124401 "TIPOOK") e conferindo que o registro ainda tem o codigo da coluna codigo_atual.

Aberto x encerrado (por tabela):
  SC1  aberto  = C1_QUJE < C1_QUANT e C1_RESIDUO vazio
  SC7  aberto  = C7_QUJE < C7_QUANT, C7_RESIDUO vazio e C7_ENCER vazio
  CNB  aberto  = contrato (CN9 da mesma revisao) fora das situacoes 01 Cancelado, 08 Finalizado e 10 Revisado
  CNE  aberto  = medicao (CND) sem data de encerramento (CND_DTFIM vazio)
  DKD  sempre encerrado (complemento de nota ja lancada)
  SBM  cadastro (grupo de produto: alimenta o C1_XTPSC pelo gatilho C1_PRODUTO 507)
  SFM  cadastro (regra da TES Inteligente)

Tabelas: SC1 (C1_XTPSC), SC7 (C7_XTPSC), CNB (CNB_XTPSC), CNE (CNE_XTPSC), DKD (DKD_XTPSC), SBM (BM_XTPSC) e SFM
(FM_XTPSC, quando existir). O C8_XTPSC e virtual (inicializado pela SC1) e nao guarda dado.
Todas as filiais da empresa em que roda; para outra empresa (grupo), rodar logado nela ou pelo job
U_F0124402(cEmp, cFil, nModo, lConv, c1Para, lListas, lLimpaBM, cRetorno).

Modos: 1 = Simulacao (so conta e grava o log; nao altera nada) / 2 = Gravacao.
Arquivos no servidor, pasta \mit031\:
  F0124402_<emp>_<data>_<hora>_<modo>.csv     log: tabela;filial;recno;chave;de;para;tipo;documento;situacao
  F0124402_<emp>_<data>_<hora>_9abertos.csv   lista dos 9 abertos (preencher codigo_novo)
  F0124402_<emp>_<data>_<hora>_1estoque.csv   lista dos 1 (Estoque) gravados (preencher codigo_novo)

IMPORTANTE: rodar a gravacao ANTES de colocar o novo combo em uso. A conversao principal roda uma vez por empresa:
a data fica no parametro FS_C012441 ("MAP:aaaammdd") e a gravacao recusa repetir (repetir trocaria os codigos novos).
Na gravacao da conversao principal a lista dos 1 (Estoque) e sempre gerada, porque depois dela o 1 antigo nao se
distingue mais do 1 novo.

@type    User Function
@author  TOTVS
@since   13/11/2026
@param   cEmpJob, character, empresa (so na chamada por job / programa inicial)
@param   cFilJob, character, filial  (so na chamada por job / programa inicial)
@param   nModoJob, numeric, 1 simulacao / 2 gravacao (job)
@param   lConvJob, logical, aplica o mapa 2->1, 3 pelo tipo, 4->5, 5->6 (job)
@param   c1Job, character, destino do 1 (Estoque); vazio = nao converte (job)
@param   lListJob, logical, gera as listas dos 9 abertos e dos 1 (job)
@param   lBMJob, logical, limpa o BM_XTPSC = 9 do grupo de produto (job)
@param   cRetJob, character, caminho no servidor do retorno de uma lista (job; vazio = nao grava retorno)
/*/
User Function F0124402(cEmpJob, cFilJob, nModoJob, lConvJob, c1Job, lListJob, lBMJob, cRetJob)

	Local lJob    := ValType(cEmpJob) == "C" .And. !Empty(cEmpJob)
	Local aPar    := {}
	Local aRet    := {}
	Local nModo   := 1
	Local lConv   := .T.
	Local c1Para  := ""
	Local lListas := .T.
	Local lLimpBM := .F.
	Local cRetArq := ""
	Local cTxt    := ""

	If lJob
		If Type("cEmpAnt") == "U"
			RpcSetEnv(cEmpJob, cFilJob, , , "COM")
		EndIf
		nModo   := IIf(ValType(nModoJob) == "N", nModoJob, 1)
		lConv   := IIf(ValType(lConvJob) == "L", lConvJob, .T.)
		c1Para  := IIf(ValType(c1Job) == "C", AllTrim(c1Job), "")
		lListas := IIf(ValType(lListJob) == "L", lListJob, .T.)
		lLimpBM := IIf(ValType(lBMJob) == "L", lBMJob, .F.)
		cRetArq := IIf(ValType(cRetJob) == "C", AllTrim(cRetJob), "")
	Else
		AAdd(aPar, {2, "Modo", 1, {"1=Simulacao (so conta)", "2=Gravacao"}, 90, "", .T.})
		AAdd(aPar, {2, "Converter 2->1, 3 pelo tipo, 4->5, 5->6", 1, {"1=Sim", "2=Nao"}, 60, "", .T.})
		AAdd(aPar, {1, "Destino do 1 (Estoque)", Space(1), "@!", "", "", "", 20, .F.})
		AAdd(aPar, {2, "Listas dos 9 abertos e dos 1 (CSV)", 1, {"1=Sim", "2=Nao"}, 60, "", .T.})
		AAdd(aPar, {2, "Limpar BM_XTPSC = 9 (grupo)", 2, {"1=Sim", "2=Nao"}, 60, "", .T.})
		AAdd(aPar, {1, "Retorno de uma lista (arquivo)", Space(120), "", "", "", "", 120, .F.})
		If !ParamBox(aPar, "MIT031 - Conversao da Classificacao", @aRet, , , .T., , , , "F0124402", .F., .F.)
			Return Nil
		EndIf
		nModo   := Val(cValToChar(aRet[1]))
		lConv   := cValToChar(aRet[2]) == "1"
		c1Para  := AllTrim(aRet[3])
		lListas := cValToChar(aRet[4]) == "1"
		lLimpBM := cValToChar(aRet[5]) == "1"
		cRetArq := AllTrim(aRet[6])
		If nModo == 2 .And. !MsgYesNo("Confirma a GRAVACAO da conversao da Classificacao na empresa " + cEmpAnt + "?" + CRLF +;
				"Rode antes a simulacao e confira o log.", "F0124402")
			Return Nil
		EndIf
	EndIf

	If lJob
		cTxt := F244Conv(nModo, lConv, c1Para, lListas, lLimpBM, cRetArq, .F.)
		FwLogMsg("INFO", , "MIT031", "F0124402", "", "01", cTxt)
	Else
		Processa({|| cTxt := F244Conv(nModo, lConv, c1Para, lListas, lLimpBM, cRetArq, .T.)}, "MIT031", "Conversao da Classificacao...")
		F244Mostra(cTxt)
	EndIf

Return cTxt

/*/{Protheus.doc} F244Mapa
Codigo novo para um codigo ORIGINAL (gravado antes da lista de 6). "" = nao converte.
/*/
Static Function F244Mapa(cDe, cTipo, c1Para)
	Local cPara := ""

	Do Case
	Case cDe == "2"
		cPara := "1"
	Case cDe == "3"
		Do Case
		Case cTipo == "AI"
			cPara := "1"
		Case cTipo == "SV"
			cPara := "3"
		OtherWise
			cPara := "2"
		EndCase
	Case cDe == "4"
		cPara := "5"
	Case cDe == "5"
		cPara := "6"
	Case cDe == "1"
		cPara := AllTrim(c1Para)
	EndCase

Return cPara

/*/{Protheus.doc} F244Conv
Faz a conversao (ou a simulacao), gera as listas, grava o retorno e devolve o resumo.
/*/
Static Function F244Conv(nModo, lConv, c1Para, lListas, lLimpBM, cRetArq, lTela)

	Local aTab    := {}
	Local aCont   := {}
	Local cRes    := ""
	Local cMarca  := AllTrim(SuperGetMV("FS_C012441", .F., "#"))
	Local lTemPar := cMarca != "#"
	Local cBase   := ""
	Local cArq    := ""
	Local aHdl    := {-1, -1, -1} //log, lista dos 9, lista dos 1
	Local aArq    := {"", "", ""}
	Local aQtdL   := {0, 0}       //linhas nas listas dos 9 e dos 1
	Local nI      := 0
	Local nJ      := 0
	Local nTot    := 0
	Local nQtdTab := 0
	Local cErro   := ""
	Local cCodigos:= ""
	Local cCab    := "empresa;filial;tabela;recno;documento;item;produto;tipo_produto;solicitante_comprador;codigo_atual;codigo_novo;situacao"

	cRes := "F0124402 - " + IIf(nModo == 2, "GRAVACAO", "SIMULACAO") + " - empresa " + cEmpAnt + " - " + DToC(Date()) + " " + Time() +;
		" - " + GetEnvServer() + CRLF
	cRes += "Mapa 2->1, 3 pelo tipo (AI->1, SV->3, demais->2), 4->5, 5->6 [" + IIf(lConv, "SIM", "nao") + "]  1 (Estoque) -> [" +;
		IIf(Empty(c1Para), "nao converte; lista", c1Para) + "]  listas 9/1 [" + IIf(lListas, "SIM", "nao") + "]  limpar BM_XTPSC=9 [" +;
		IIf(lLimpBM, "SIM", "nao") + "]  retorno [" + IIf(Empty(cRetArq), "nao", cRetArq) + "]" + CRLF
	cRes += "FS_C012441 (conversoes ja gravadas): " + IIf(lTemPar, "[" + cMarca + "]", "parametro NAO existe") + CRLF
	cRes += "Aberto: SC1 C1_QUJE<C1_QUANT e sem residuo; SC7 C7_QUJE<C7_QUANT, sem residuo e nao encerrado; CNB contrato fora de" +;
		" 01/08/10; CNE medicao sem CND_DTFIM; DKD sempre encerrado; SBM/SFM cadastro" + CRLF + CRLF

	If !Empty(c1Para) .And. !U_F0124401("VALIDO", c1Para)
		Return cRes + "Destino do 1 [" + c1Para + "] nao existe na lista nova. Nada feito." + CRLF
	EndIf
	If !Empty(c1Para) .And. !lConv
		Return cRes + "O destino do 1 so pode ser aplicado junto com a conversao principal (depois dela, use o retorno da lista" +;
			" _1estoque.csv). Nada feito." + CRLF
	EndIf
	If nModo == 2 .And. lConv
		If !lTemPar
			Return cRes + "Crie o parametro FS_C012441 (C, 250) antes da gravacao: ele guarda a data da conversao" +;
				" e impede repetir. Nada gravado." + CRLF
		EndIf
		If "MAP:" $ cMarca
			Return cRes + "Conversao principal ja gravada nesta empresa (FS_C012441). Repetir trocaria os codigos novos. Nada gravado." + CRLF
		EndIf
		lListas := .T. //depois da conversao o 1 antigo so e identificado pela lista
	EndIf

	If lConv
		cCodigos += "'2','3','4','5'"
	EndIf
	If lListas .Or. !Empty(c1Para)
		cCodigos += IIf(Empty(cCodigos), "", ",") + "'1'"
	EndIf
	If lListas .Or. lLimpBM
		cCodigos += IIf(Empty(cCodigos), "", ",") + "'9'"
	EndIf

	//{alias, campo da classificacao, campo do produto, campos da chave, campo do solicitante/comprador}
	aTab := {{"SC1", "C1_XTPSC",  "C1_PRODUTO", {"C1_NUM", "C1_ITEM"}, "C1_SOLICIT"},;
		{"SC7", "C7_XTPSC",  "C7_PRODUTO", {"C7_NUM", "C7_ITEM"}, "C7_COMPRA"},;
		{"CNB", "CNB_XTPSC", "CNB_PRODUT", {"CNB_CONTRA", "CNB_REVISA", "CNB_NUMERO", "CNB_ITEM"}, ""},;
		{"CNE", "CNE_XTPSC", "CNE_PRODUT", {"CNE_CONTRA", "CNE_REVISA", "CNE_NUMMED", "CNE_ITEM"}, ""},;
		{"DKD", "DKD_XTPSC", "",           {"DKD_DOC", "DKD_SERIE", "DKD_FORNEC", "DKD_LOJA", "DKD_ITEM"}, ""},;
		{"SBM", "BM_XTPSC",  "",           {"BM_GRUPO"}, ""},;
		{"SFM", "FM_XTPSC",  "",           {"FM_TIPO", "FM_ID"}, ""}}

	FWMakeDir("\mit031\", .F.)
	cBase := "\mit031\F0124402_" + cEmpAnt + "_" + DToS(Date()) + "_" + StrTran(Time(), ":", "")

	If !Empty(cCodigos)
		aArq[1] := cBase + IIf(nModo == 2, "_gravacao", "_simulacao") + ".csv"
		aHdl[1] := FCreate(aArq[1])
		If aHdl[1] >= 0
			FWrite(aHdl[1], "tabela;filial;recno;chave;de;para;tipo_produto;documento;situacao" + CRLF)
		EndIf
		If lListas
			aArq[2] := cBase + "_9abertos.csv"
			aHdl[2] := FCreate(aArq[2])
			aArq[3] := cBase + "_1estoque.csv"
			aHdl[3] := FCreate(aArq[3])
			For nI := 2 To 3
				If aHdl[nI] >= 0
					FWrite(aHdl[nI], cCab + CRLF)
				EndIf
			Next nI
		EndIf

		If lTela
			ProcRegua(Len(aTab))
		EndIf
		For nI := 1 To Len(aTab)
			If lTela
				IncProc("Tabela " + aTab[nI][1])
			EndIf
			cErro   := ""
			nQtdTab := F244Tab(aTab[nI], cCodigos, lConv, c1Para, lListas, lLimpBM, nModo, aHdl, @aCont, @cErro, @aQtdL)
			nTot    += nQtdTab
			If !Empty(cErro)
				cRes += "  " + aTab[nI][1] + ": " + cErro + CRLF
			EndIf
		Next nI

		For nI := 1 To 3
			If aHdl[nI] >= 0
				FClose(aHdl[nI])
			EndIf
		Next nI

		//resumo: tabela / filial / de -> para / tipo / documento aberto ou encerrado / quantidade
		ASort(aCont, , , {|x, y| x[1] < y[1]})
		cRes += PadR("tabela", 7) + PadR("filial", 12) + PadR("de", 4) + PadR("para", 7) + PadR("tipo", 6) + PadR("documento", 11) + "qtd" + CRLF
		For nJ := 1 To Len(aCont)
			cRes += aCont[nJ][2] + CRLF
		Next nJ
		cRes += CRLF + "Total de registros " + IIf(nModo == 2, "convertidos", "a converter") + ": " + cValToChar(nTot) + CRLF
		cRes += "Log: " + aArq[1] + IIf(aHdl[1] < 0, " (NAO foi possivel criar)", "") + CRLF
		If lListas
			cRes += "Lista dos 9 abertos (" + cValToChar(aQtdL[1]) + " registros): " + aArq[2] + CRLF
			cRes += "Lista dos 1 Estoque (" + cValToChar(aQtdL[2]) + " registros): " + aArq[3] + CRLF
		EndIf
	EndIf

	If nModo == 2 .And. lTemPar .And. lConv
		cMarca := IIf(cMarca == "#", "", cMarca)
		cMarca += " MAP:" + DToS(Date()) + IIf(Empty(c1Para), "", " 1->" + c1Para)
		PutMV("FS_C012441", AllTrim(cMarca))
		cRes += "FS_C012441 = [" + AllTrim(cMarca) + "]" + CRLF
	EndIf

	If !Empty(cRetArq)
		cRes += CRLF + F244Ret(cRetArq, nModo)
	EndIf

Return cRes

/*/{Protheus.doc} F244Tab
Converte (ou conta) uma tabela; 9 abertos e 1 sem destino vao para as listas. Devolve a quantidade com mudanca.
/*/
Static Function F244Tab(aDef, cCodigos, lConv, c1Para, lListas, lLimpBM, nModo, aHdl, aCont, cErro, aQtdL)

	Local cAlias  := aDef[1]
	Local cCampo  := aDef[2]
	Local cCpoPrd := aDef[3]
	Local aChave  := aDef[4]
	Local cCpoUsr := aDef[5]
	Local cPref   := IIf(Left(cAlias, 1) == "S", SubStr(cAlias, 2, 2), cAlias)
	Local cAli    := ""
	Local aRegs   := {}
	Local nI      := 0
	Local nK      := 0
	Local nQtd    := 0
	Local nLista  := 0
	Local cDe     := ""
	Local cPara   := ""
	Local cTipo   := ""
	Local cProd   := ""
	Local cChave  := ""
	Local cFilReg := ""
	Local cSit    := ""
	Local cDoc    := ""
	Local cRotulo := ""
	Local lMuda   := .F.
	Local nPos    := 0

	If !AliasInDic(cAlias)
		cErro := "tabela nao existe no dicionario"
		Return 0
	EndIf
	DbSelectArea(cAlias)
	If (cAlias)->(FieldPos(cCampo)) == 0
		cErro := "campo " + cCampo + " nao existe (nada a converter)"
		Return 0
	EndIf

	cAli := MPSysOpenQuery("SELECT R_E_C_N_O_ REC FROM " + RetSqlName(cAlias) + " WHERE D_E_L_E_T_ = ' ' AND " + cCampo + " IN (" + cCodigos + ") ORDER BY R_E_C_N_O_")
	While (cAli)->(!Eof())
		AAdd(aRegs, (cAli)->REC)
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())

	//uma transacao por tabela (na simulacao nada e gravado dentro dela)
	BEGIN TRANSACTION

	For nI := 1 To Len(aRegs)
		//cada registro e lido e gravado uma vez, a partir do valor ORIGINAL (mapa old -> new)
		(cAlias)->(DbGoTo(aRegs[nI]))
		cDe     := AllTrim((cAlias)->(FieldGet(FieldPos(cCampo))))
		cFilReg := (cAlias)->(FieldGet(FieldPos(cPref + "_FILIAL")))
		cProd   := IIf(Empty(cCpoPrd), IIf(cAlias == "DKD", F244PrdDKD(cFilReg), ""), (cAlias)->(FieldGet(FieldPos(cCpoPrd))))
		cTipo   := IIf(Empty(cProd), "", AllTrim(Posicione("SB1", 1, FWxFilial("SB1", cFilReg) + cProd, "B1_TIPO")))
		cDoc    := F244Aberto(cAlias, cFilReg)
		cPara   := ""
		cSit    := ""
		lMuda   := .F.
		nLista  := 0

		cChave := ""
		For nK := 1 To Len(aChave)
			If (cAlias)->(FieldPos(aChave[nK])) > 0
				cChave += IIf(Empty(cChave), "", "/") + AllTrim(cValToChar((cAlias)->(FieldGet(FieldPos(aChave[nK])))))
			EndIf
		Next nK

		Do Case
		Case (";" + cDe + ";") $ ";2;3;4;5;" .And. lConv
			cPara := F244Mapa(cDe, cTipo, c1Para)
			lMuda := .T.
			If cDe == "3" .And. Empty(cTipo)
				cSit := "3 sem tipo de produto -> 2 (OI - Uso/Consumo)"
			EndIf
		Case cDe == "1" .And. !Empty(c1Para)
			cPara := c1Para
			lMuda := .T.
		Case cDe == "1"
			cPara := "lista"
			cSit  := "1 Estoque sem destino; " + IIf(lListas, "na lista", "fica 1 (sem lista)")
			nLista := 3
		Case cDe == "9" .And. cAlias == "SBM" .And. lLimpBM
			cPara := " "
			lMuda := .T.
			cSit  := "grupo de produto: BM_XTPSC limpo"
		Case cDe == "9" .And. cDoc == "ENCERRADO"
			cPara := "9"
			cSit  := "encerrado; fica 9"
		Case cDe == "9"
			cPara := "lista"
			cSit  := "aberto; " + IIf(lListas, "na lista para a Compras", "fica 9 (sem lista)")
			nLista := 2
		EndCase

		If Empty(cPara) .And. !lMuda
			Loop
		EndIf

		If nLista > 0 .And. lListas
			aQtdL[nLista - 1]++
			If aHdl[nLista] >= 0
				FWrite(aHdl[nLista], cEmpAnt + ";" + cFilReg + ";" + cAlias + ";" + cValToChar(aRegs[nI]) + ";" + cChave + ";" +;
					IIf(Len(aChave) > 1 .And. (cAlias)->(FieldPos(ATail(aChave))) > 0, AllTrim((cAlias)->(FieldGet(FieldPos(ATail(aChave))))), "") + ";" +;
					AllTrim(cProd) + ";" + cTipo + ";" + IIf(Empty(cCpoUsr), "", AllTrim((cAlias)->(FieldGet(FieldPos(cCpoUsr))))) + ";" + cDe + ";;" + cDoc + CRLF)
			EndIf
		EndIf

		If lMuda
			nQtd++
			If nModo == 2
				RecLock(cAlias, .F.)
				(cAlias)->(FieldPut(FieldPos(cCampo), cPara))
				(cAlias)->(MsUnlock())
				cSit := IIf(Empty(cSit), "convertido", cSit + "; convertido")
			Else
				cSit := IIf(Empty(cSit), "a converter", cSit + "; a converter")
			EndIf
		EndIf

		If aHdl[1] >= 0
			FWrite(aHdl[1], cAlias + ";" + cFilReg + ";" + cValToChar(aRegs[nI]) + ";" + cChave + ";" + cDe + ";" + cPara + ";" + cTipo + ";" + cDoc + ";" + cSit + CRLF)
		EndIf

		cRotulo := PadR(cAlias, 7) + PadR(cFilReg, 12) + PadR(cDe, 4) + PadR(IIf(Empty(cPara), "vazio", cPara), 7) + PadR(cTipo, 6) + PadR(cDoc, 11)
		nPos := AScan(aCont, {|x| x[1] == cRotulo})
		If nPos == 0
			AAdd(aCont, {cRotulo, cRotulo + "1"})
		Else
			aCont[nPos][2] := cRotulo + cValToChar(Val(SubStr(aCont[nPos][2], Len(cRotulo) + 1)) + 1)
		EndIf
	Next nI

	END TRANSACTION

Return nQtd

/*/{Protheus.doc} F244Aberto
Situacao do documento do registro posicionado: ABERTO, ENCERRADO ou CADASTRO (criterios no cabecalho).
/*/
Static Function F244Aberto(cAlias, cFilReg)
	Local cRet := "ABERTO"
	Local cSit := ""

	Do Case
	Case cAlias == "SC1"
		cRet := IIf(SC1->C1_QUJE < SC1->C1_QUANT .And. Empty(SC1->C1_RESIDUO), "ABERTO", "ENCERRADO")
	Case cAlias == "SC7"
		cRet := IIf(SC7->C7_QUJE < SC7->C7_QUANT .And. Empty(SC7->C7_RESIDUO) .And. Empty(SC7->C7_ENCER), "ABERTO", "ENCERRADO")
	Case cAlias == "CNB"
		cSit := Posicione("CN9", 1, CNB->CNB_FILIAL + CNB->CNB_CONTRA + CNB->CNB_REVISA, "CN9_SITUAC")
		cRet := IIf(AllTrim(cSit) $ "01/08/10", "ENCERRADO", "ABERTO")
	Case cAlias == "CNE"
		cRet := IIf(Empty(F244DtFimMed(CNE->CNE_FILIAL, CNE->CNE_CONTRA, CNE->CNE_REVISA, CNE->CNE_NUMMED)), "ABERTO", "ENCERRADO")
	Case cAlias == "DKD"
		cRet := "ENCERRADO"
	OtherWise
		cRet := "CADASTRO"
	EndCase

Return cRet

//data de encerramento da medicao (CND_DTFIM); vazio = aberta
Static Function F244DtFimMed(cFil, cContra, cRevisa, cNumMed)
	Local cRet := ""
	Local cAli := MPSysOpenQuery("SELECT CND_DTFIM DTF FROM " + RetSqlName("CND") + " WHERE D_E_L_E_T_ = ' ' AND CND_FILIAL = ? AND CND_CONTRA = ?" +;
		" AND CND_REVISA = ? AND CND_NUMMED = ?", , , , {cFil, cContra, cRevisa, cNumMed})
	If (cAli)->(!Eof())
		cRet := AllTrim((cAli)->DTF)
	EndIf
	(cAli)->(DbCloseArea())
Return cRet

//produto do item da nota (DKD nao tem produto: le o D1_COD do item da SD1)
Static Function F244PrdDKD(cFilReg)
	Local cProd := ""
	Local cAli  := MPSysOpenQuery("SELECT D1_COD COD FROM " + RetSqlName("SD1") + " WHERE D_E_L_E_T_ = ' ' AND D1_FILIAL = ? AND D1_DOC = ?" +;
		" AND D1_SERIE = ? AND D1_FORNECE = ? AND D1_LOJA = ? AND D1_ITEM = ?", , , ,;
		{cFilReg, DKD->DKD_DOC, DKD->DKD_SERIE, DKD->DKD_FORNEC, DKD->DKD_LOJA, DKD->DKD_ITEM})
	If (cAli)->(!Eof())
		cProd := (cAli)->COD
	EndIf
	(cAli)->(DbCloseArea())
Return cProd

/*/{Protheus.doc} F244Ret
Grava o retorno de uma lista (9 abertos ou 1 Estoque), com a coluna codigo_novo preenchida.
So muda registro da empresa atual que ainda esta com o codigo da coluna codigo_atual e cujo codigo novo e aceito
para o tipo do produto. A linha identifica o registro pelo recno (o 1 antigo nao se distingue do 1 novo pelo valor).
/*/
Static Function F244Ret(cArq, nModo)
	Local cRes   := "Retorno de lista (" + cArq + "):" + CRLF
	Local oArq   := Nil
	Local aCol   := {}
	Local cLinha := ""
	Local cAlias := ""
	Local cCampo := ""
	Local cNovo  := ""
	Local cAtual := ""
	Local cTipo  := ""
	Local nRec   := 0
	Local nLin   := 0
	Local nOk    := 0
	Local aCampo := {{"SC1", "C1_XTPSC"}, {"SC7", "C7_XTPSC"}, {"CNB", "CNB_XTPSC"}, {"CNE", "CNE_XTPSC"}, {"DKD", "DKD_XTPSC"}, {"SBM", "BM_XTPSC"}, {"SFM", "FM_XTPSC"}}
	Local nPos   := 0

	If !File(cArq)
		Return cRes + "  arquivo nao encontrado no servidor" + CRLF
	EndIf
	oArq := FWFileReader():New(cArq)
	If !oArq:Open()
		Return cRes + "  nao foi possivel abrir o arquivo" + CRLF
	EndIf

	While oArq:HasLine()
		cLinha := oArq:GetLine()
		nLin++
		If nLin == 1 .Or. Empty(cLinha)
			Loop
		EndIf
		aCol := StrTokArr2(cLinha, ";", .T.)
		If Len(aCol) < 11
			cRes += "  linha " + cValToChar(nLin) + ": colunas insuficientes" + CRLF
			Loop
		EndIf
		cAlias := AllTrim(aCol[3])
		nRec   := Val(aCol[4])
		cTipo  := AllTrim(aCol[8])
		cAtual := AllTrim(aCol[10])
		cNovo  := AllTrim(aCol[11])
		nPos   := AScan(aCampo, {|x| x[1] == cAlias})
		Do Case
		Case AllTrim(aCol[1]) != cEmpAnt
			cRes += "  linha " + cValToChar(nLin) + ": empresa " + aCol[1] + " (rodar logado nela)" + CRLF
		Case nPos == 0
			cRes += "  linha " + cValToChar(nLin) + ": tabela " + cAlias + " desconhecida" + CRLF
		Case Empty(cNovo)
			cRes += "  linha " + cValToChar(nLin) + ": sem codigo novo (fica " + cAtual + ")" + CRLF
		Case !U_F0124401("VALIDO", cNovo)
			cRes += "  linha " + cValToChar(nLin) + ": codigo " + cNovo + " nao existe na lista" + CRLF
		Case !U_F0124401("TIPOOK", cTipo, cNovo)
			cRes += "  linha " + cValToChar(nLin) + ": codigo " + cNovo + " nao e aceito para o tipo " + cTipo + " (aceitos: " + U_F0124401("TIPOS", cTipo) + ")" + CRLF
		OtherWise
			cCampo := aCampo[nPos][2]
			DbSelectArea(cAlias)
			(cAlias)->(DbGoTo(nRec))
			If (cAlias)->(Eof()) .Or. (cAlias)->(Deleted()) .Or. AllTrim((cAlias)->(FieldGet(FieldPos(cCampo)))) != cAtual
				cRes += "  linha " + cValToChar(nLin) + ": registro " + cValToChar(nRec) + " nao esta mais com " + cAtual + CRLF
			Else
				nOk++
				If nModo == 2
					RecLock(cAlias, .F.)
					(cAlias)->(FieldPut(FieldPos(cCampo), cNovo))
					(cAlias)->(MsUnlock())
				EndIf
				cRes += "  linha " + cValToChar(nLin) + ": " + cAlias + " recno " + cValToChar(nRec) + " " + cAtual + " -> " + cNovo + IIf(nModo == 2, " gravado", " (simulacao)") + CRLF
			EndIf
		EndCase
	EndDo
	oArq:Close()
	cRes += "  " + cValToChar(nOk) + " registro(s) " + IIf(nModo == 2, "gravado(s)", "a gravar") + CRLF

Return cRes

//mostra o resumo numa janela com texto selecionavel
Static Function F244Mostra(cTxt)
	Local oDlg
	Local oMemo
	Local oFont := TFont():New("Courier New", , -11)

	DEFINE MSDIALOG oDlg TITLE "MIT031 - Conversao da Classificacao" FROM 0, 0 TO 600, 1100 PIXEL
	@ 005, 005 GET oMemo VAR cTxt MEMO SIZE 540, 270 OF oDlg PIXEL FONT oFont
	@ 280, 495 BUTTON "Fechar" SIZE 050, 012 OF oDlg PIXEL ACTION oDlg:End()
	ACTIVATE MSDIALOG oDlg CENTERED
Return Nil
