#INCLUDE "TOTVS.ch"
#include "topconn.ch"
#INCLUDE 'FWBROWSE.CH'

/*
Autor: Eduardo Fiilho
Data: 28/04/2025
Descricao: Execucao/exportacao dos dados da Rotina ZCR - Layout CRE CAOA.

Autor: Renato B
Data: 12/08/2025
Descricao: Modificação para User function
Chamada :
nOqFazer = 1 - ZCRRECAOA
nOqFazer = 2 - EVSPRORR

Autor: Plinio Ribeiro
Data: 12/08/2026
Descricao: MIT041 - ID 229

@history 18/11/2026, TOTVS, Chamado 000980 (GAPs 023 e 229) - campos MEMO no layout (E1_XOBSJUT, E2_XOBSJUT):
         fora do SELECT (memo nao vem em query no Oracle); a query traz o R_E_C_N_O_ da tabela e o conteudo
         e lido do registro, completo, para o preview e o Excel. MEMO fora do combo do Filtro Avancado.
@history 21/12/2026, TOTVS, Chamado 001086 (GAPs 208/213) - Filtro Avancado (FINA740 F0142501 / FINA750 F0166701
         e demais rotinas que usam o ZCREXECREL): campo numerico (ex.: E1_VALOR) vai sem aspas e com ponto decimal
         (30.910,90 -> 30910.90), corrigindo o ORA-01722; valor numerico invalido e recusado na tela. Filtro so com
         espaco/Enter = todos os valores do campo (inclusive em branco), em qualquer campo (ex.: E1_XBLQREC, E1_XCODRAZ).
*/

//FUNCAO PRINCIPAL CONTAS A RECEBER
User Function ZCREXECREL(cFilialZCR,cCodZCR, nOqFazer)

	Private aLayout     := {}
	Private cAvancado   := ""
	Private cCpAvanc    := ""
	Private cAliasRoti	:= "ZCR"
	Default nOqFazer    :=  1

	//Pega os campos do Layout e insere no Array "aLayout"
	If !fAgrupDados(cFilialZCR,cCodZCR)
		MsgAlert("Não é possível exportar os dados deste Layout.")
		Return
	EndIf

	If nOqFazer == 1	// RELATORIO
		If !Pergunte("ZCRFILTRO",.T.)
			Return
		EndIf
		_aParInf := {MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21,MV_PAR22}
	ElseIf nOqFazer == 2	// OUTRAS ROTINAS DE PRORROGAÇÃO
		_aParInf := {MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21,MV_PAR22}
	ElseIf nOqFazer == 3	// EVSPORTT
		_aParInf := {MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21}
	Endif

	AjuParInf()

	If nOqFazer == 1	// RELATORIO
    /*------------------------*/
		cQryRel := ""
		cQryRel += " FROM " + RetSqlName("SE1") + " SE1 "
		cQryRel += " LEFT JOIN " + RetSqlName("SA1") + " SA1 ON SA1.D_E_L_E_T_ = ' ' AND SA1.A1_COD = SE1.E1_CLIENTE AND SA1.A1_LOJA = SE1.E1_LOJA "
    /*------------ FILTRO PADRAO ------------*/
		cQryRel += " WHERE SE1.D_E_L_E_T_ = ' ' "
		If ! Empty( MV_PAR01)
			cQryRel += " AND SE1.E1_CLIENTE    >= '"+MV_PAR01+"'
			cQryRel += " AND SE1.E1_CLIENTE    <= '"+MV_PAR02+"'
		Endif
		If ! Empty( MV_PAR03)
			cQryRel += " AND SE1.E1_TIPO       >= '"+MV_PAR03+"'
			cQryRel += " AND SE1.E1_TIPO       <= '"+MV_PAR04+"'
		Endif
		If ! Empty( MV_PAR05)
			cQryRel += " AND SE1.E1_NUM        >= '"+MV_PAR05+"'
			cQryRel += " AND SE1.E1_NUM        <= '"+MV_PAR06+"'
		Endif
		If ! Empty( MV_PAR07)
			cQryRel += " AND SA1.A1_CGC        >= '"+MV_PAR07+"'
			cQryRel += " AND SA1.A1_CGC        <= '"+MV_PAR08+"'
		Endif
		If ! Empty( MV_PAR09)
			cQryRel += " AND SE1.E1_EMISSAO    >= '"+DTOS(MV_PAR09)+"'
			cQryRel += " AND SE1.E1_EMISSAO    <= '"+DTOS(MV_PAR10)+"'
		Endif
		If ! Empty( MV_PAR11)
			cQryRel += " AND SE1.E1_VENCREA    >= '"+DTOS(MV_PAR11)+"'
			cQryRel += " AND SE1.E1_VENCREA    <= '"+DTOS(MV_PAR12)+"'
		Endif
		If ! Empty(MV_PAR13)
			cQryRel += " AND SE1.E1_EMIS1     >= '"+DTOS(MV_PAR13)+"'
			cQryRel += " AND SE1.E1_EMIS1     <= '"+DTOS(MV_PAR14)+"'
		Endif
		// Chamado 769 - Wanderley - 26/06/2026
		// Opção 1 = Abertos: inclui títulos parcialmente baixados (saldo > 0, mesmo com baixas parciais)
		// Opção 2 = Baixados: inclui títulos parcialmente baixados (houve pelo menos uma baixa: valor > saldo)
		// Opção 3 = Todos: sem filtro de saldo
		If ! Empty( MV_PAR15) .And. MV_PAR15 < 3
			If MV_PAR15 == 1  // Abertos (total + parcial): saldo > 0
				cQryRel += " AND SE1.E1_SALDO > 0 "
			ElseIf MV_PAR15 == 2  // Baixados (total + parcial): houve baixa (valor > saldo)
				cQryRel += " AND SE1.E1_VALOR > SE1.E1_SALDO "
			EndIf
		Endif
		If ! Empty(MV_PAR23)
			cQryRel += " AND SE1.E1_XBLQREC IN " +FormatIn( MV_PAR23 , ',' )
		Endif

		FWMsgRun(, {|| fMontaRel( cQryRel) }, "Layout "+cAliasRoti+" CAOA.", "Buscando Dados do Relatorio...")
	EndIf

Return

//FUNCAO PRINCIPAL CONTAS A PAGAR
User Function ZAPEXECREL(cFilialZCR,cCodZCR, nOqFazer)

	Private aLayout     := {}
	Private cAvancado   := ""
	Private cCpAvanc    := ""
	Private cAliasRoti	:= "ZAP"
	Default nOqFazer    :=  1

	//Pega os campos do Layout e insere no Array "aLayout"
	If !fAgrupDados(cFilialZCR,cCodZCR)
		MsgAlert("Não é possível exportar os dados deste Layout.")
		Return
	EndIf

	If nOqFazer == 1	// RELATORIO
		If !Pergunte("ZAPFILTRO",.T.)
			Return
		EndIf
		_aParInf := {MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21}
	ElseIf nOqFazer == 2	// OUTRAS ROTINAS DE PRORROGAÇÃO
		_aParInf := {MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21,MV_PAR22}
	ElseIf nOqFazer == 3	// EVSPORTT
		_aParInf := {MV_PAR15,MV_PAR16,MV_PAR17,MV_PAR18,MV_PAR19,MV_PAR20,MV_PAR21}
	ElseIf nOqFazer == 4	// U_ZFINF003B
		_aParInf := {MV_PAR11,MV_PAR12,MV_PAR13,MV_PAR14,MV_PAR15,MV_PAR16,MV_PAR17}
	Endif

	AjuParInf()

	If nOqFazer == 1	// RELATORIO

    /*------------------------*/
		cQryRel := ""
		cQryRel += " FROM " + RetSqlName("SE2") + " SE2 "
		cQryRel += " LEFT JOIN " + RetSqlName("SA2") + " SA2 ON SA2.D_E_L_E_T_ = ' ' AND SA2.A2_COD = SE2.E2_FORNECE AND SA2.A2_LOJA = SE2.E2_LOJA "
    /*------------ FILTRO PADRAO ------------*/
		cQryRel += " WHERE SE2.D_E_L_E_T_ = ' ' "
		If ! Empty( MV_PAR01)
			cQryRel += " AND SE2.E2_FORNECE BETWEEN '"+MV_PAR01+"' AND '"+MV_PAR02+"' "
		Endif
		If ! Empty( MV_PAR03)
			cQryRel += " AND SE2.E2_TIPO BETWEEN  '"+MV_PAR03+"' AND '"+MV_PAR04+"' "
		Endif
		If ! Empty( MV_PAR05)
			cQryRel += " AND SE2.E2_NUM BETWEEN '"+MV_PAR05+"' AND '"+MV_PAR06+"' "
		Endif
		If ! Empty( MV_PAR07)
			cQryRel += " AND SA2.A2_CGC BETWEEN '"+MV_PAR07+"' AND '"+MV_PAR08+"' "
		Endif
		If ! Empty( MV_PAR09)
			cQryRel += " AND SE2.E2_EMISSAO  BETWEEN '"+DTOS(MV_PAR09)+"' AND '"+DTOS(MV_PAR10)+"' "
		Endif
		If ! Empty( MV_PAR11)
			cQryRel += " AND SE2.E2_VENCREA BETWEEN '"+DTOS(MV_PAR11)+"' AND '"+DTOS(MV_PAR12)+"' "
		Endif
		If ! Empty(MV_PAR13)
			cQryRel += " AND SE2.E2_EMIS1 BETWEEN '"+DTOS(MV_PAR13)+"' AND '"+DTOS(MV_PAR14)+"' "
		Endif
		If ! Empty(MV_PAR22)
			cQryRel += " AND SE2.E2_XBLOCKP IN " +FormatIn( MV_PAR22 , ',' )
		Endif

		FWMsgRun(, {|| fMontaRel( cQryRel) }, "Layout "+cAliasRoti+" CAOA.", "Buscando Dados do Relatorio...")
	EndIf
Return

//FUNCAO RESPONSAVEL POR LER A TABELA DO LAYOUT E RETONRAR OS CAMPOS EM UM ARRAY
Static Function fAgrupDados(cFilialZCR,cCodZCR)

	Local cQuery
	Local cAlias := GetNextAlias()

	cQuery := " SELECT  "
	If cAliasRoti == "ZCR"
		cQuery += " ZCR.ZCR_COD     AS CODIGO, "
		cQuery += " ZCR.ZCR_DESCR   AS DESCRICAO, "
		cQuery += " ZCR.ZCR_TABELA  AS TABELA, "
		cQuery += " ZCR.ZCR_CAMPO   AS CAMPO, "
		cQuery += " ZCR.ZCR_TITULO  AS TITULO, "
		cQuery += " ZCR.ZCR_ITEM    AS ORDEM "
		cQuery += " FROM " + RetSqlName("ZCR") + " ZCR "
		cQuery += " WHERE ZCR.D_E_L_E_T_ = ' ' "
		cQuery += " AND ZCR.ZCR_FILIAL = '"+cFilialZCR+"'
		cQuery += " AND ZCR.ZCR_COD = '"+cCodZCR+"'"
		cQuery += " AND ZCR.ZCR_TABELA IN ('SA1','SE1')"
	ElseIf cAliasRoti == "ZAP"
		cQuery += " ZAP.ZAP_COD     AS CODIGO, "
		cQuery += " ZAP.ZAP_DESCR   AS DESCRICAO, "
		cQuery += " ZAP.ZAP_TABELA  AS TABELA, "
		cQuery += " ZAP.ZAP_CAMPO   AS CAMPO, "
		cQuery += " ZAP.ZAP_TITULO  AS TITULO, "
		cQuery += " ZAP.ZAP_ITEM    AS ORDEM "
		cQuery += " FROM " + RetSqlName("ZAP") + " ZAP "
		cQuery += " WHERE ZAP.D_E_L_E_T_ = ' ' "
		cQuery += " AND ZAP.ZAP_FILIAL = '"+cFilialZCR+"'
		cQuery += " AND ZAP.ZAP_COD = '"+cCodZCR+"'"
		cQuery += " AND ZAP.ZAP_TABELA IN ('SA2','SE2')"
	EndIf
	TCQUERY cQuery NEW ALIAS (cAlias)

	While(!(cAlias)->(EoF()))
		Aadd(aLayout, {(cAlias)->CODIGO,(cAlias)->DESCRICAO,(cAlias)->TABELA,(cAlias)->CAMPO,(cAlias)->TITULO,(cAlias)->ORDEM})
		(cAlias)->(DbSkip())
	EndDo
	(cAlias)->(DbCloseArea())

Return Len(aLayout) > 0


//TELA DE FILTRO AVANCADO
Static Function fFilAvanc( cQual)

	Local nI
	Local cFilAdv  := ""	//Chamado 001086: comeca vazio (distingue "nada digitado" de "espaco + Enter")
	Local aOpcStat := {}
	Local nStat    := ""

	Default cQual := ""

	For nI := 1 to Len(aLayout)

		//Chamado 000980: campo MEMO nao entra no Filtro Avancado (o filtro e "campo IN (...)" na query)
		If fEhMemo(aLayout[nI,4])
			Loop
		EndIf

		aadd(aOpcStat,Alltrim(aLayout[nI,5]))

	Next nI

	If Empty(aOpcStat)
		MsgInfo("Layout sem campos disponiveis para o Filtro Avancado.","Filtro Avancado.")
		Return
	EndIf

	nStat := aOpcStat[1]

	DEFINE MSDIALOG oDlg FROM 05,10 TO 455,470 TITLE "Filtro Avancado "+cQual PIXEL

	@ 010,020 TO 200,210 LABEL "" OF oDlg PIXEL

	@ 020, 025 SAY oTit01 PROMPT "Campo: "                   SIZE 070, 020 OF oDlg PIXEL
	@ 020, 052 MSCOMBOBOX oComboBo1 VAR nStat ITEMS aOpcStat SIZE 065, 011 OF oDlg COLORS 0, 16777215 PIXEL

	@ 045,025 SAY oTit01 PROMPT "Filtro: "                   SIZE 070, 020 OF oDlg PIXEL
	@ 055,025 GET oObs VAR cFilAdv OF oDlg MEMO SIZE 180,140 PIXEL //Valid !Empty(cFilAdv)

	//Chamado 001086: a validacao (vazio, espaco + Enter = todos, numero invalido) fica no fGrvFilAdv
	TButton():New( 210, 170, "Ok", oDlg, {|| fGrvFilAdv(cFilAdv,nStat,oDlg) },       40,011, ,,,.T.,,,,,,)


	ACTIVATE MSDIALOG oDlg CENTER

Return


//TELA DE FILTRO DE SELECAO DE FILIAL.
Static Function fFilFilial()

	//Chama a tela para selecionar filial
	Local aSelFil	:= FWListBranches(.F.,.T.,.T.,{"FLAG","SM0_CODFIL"})
	Local cSelFil	:= ""
	Local cFilSE1	:= ""
	Local nI		:= 0

	//PCCRFO - 12/08/2026 - Ajustes e Melhorias
	For nI := 1 To Len(aSelFil)
		cFilSE1 := "'" + FWxFilial("SE1",aSelFil[nI][2]) + "',"
		If !(cFilSE1 $ cSelFil)
			cSelFil += cFilSE1
		EndIf
	Next nI

	cSelFil := Left(cSelFil,Len(cSelFil)-1)

Return cSelFil


//FUNCAO RESPONSAVEL POR GRAVAR O CONTEUDO DO FILTRO AVANCADO NA VARIAVEL CORRETAMENTE.
Static Function fGrvFilAdv(cFilAdv,nStat,oDlg)

	Local aTxt := {}
	Local nI
	Local cCpoSel := ""
	Local cVal    := ""
	Local cNum    := ""
	Local cLista  := ""
	Local lNum    := .F.

	Default cFilAdv := ""

	For nI := 1 to len(aLayout)

		If nStat == Alltrim(aLayout[nI,5])
			cCpoSel := Alltrim(aLayout[nI,4])
			Exit
		Endif

	Next nI

	//Chamado 001086: nada digitado = filtro vazio (como antes, a tela continua aberta)
	If Len(cFilAdv) == 0
		MsgInfo("Filtro Vazio.","Filtro Avancado.")
		Return
	EndIf

	//Chamado 001086: so espaco/Enter = todos os valores do campo, inclusive em branco (sem restricao para o campo)
	If Empty(AllTrim(StrTran(StrTran(StrTran(cFilAdv,Chr(13),""),Chr(10),""),Chr(9),"")))
		cCpAvanc  := cCpoSel
		cAvancado := ""
		oDlg:End()
		Return
	EndIf

	//Chamado 001086: campo numerico vai sem aspas e com ponto decimal (o Oracle recusava '30.910,90': ORA-01722)
	lNum := GetSX3Cache(cCpoSel, "X3_TIPO") == "N"

	//GRAVA O TEXTO EM UM ARRAY
	aTxt:= StrTokArr(cFilAdv,Chr(13)+Chr(10))
	For nI := 1 To Len(aTxt)

		cVal := Alltrim(StrTran(aTxt[nI],Chr(9),""))
		If Empty(cVal)
			Loop	//linha em branco no meio da lista: ignorada (antes virava '' e nao trazia nada)
		EndIf

		If lNum
			cNum := fNumFil(cVal, GetSX3Cache(cCpoSel, "X3_DECIMAL"))
			If Empty(cNum)
				MsgInfo("Valor invalido para o campo numerico: " + cVal + CRLF + ;
					"Informe um valor por linha, como aparece na tela (ex.: 30.910,90).","Filtro Avancado.")
				Return	//tela continua aberta para corrigir
			EndIf
			cLista += cNum + ","
		Else
			cLista += "'" + StrTran(cVal,"'","''") + "',"
		EndIf

	Next nI

	cCpAvanc  := cCpoSel
	cAvancado := Substr(cLista,1,len(cLista)-1)

	oDlg:End()

Return


/* ----------------------------------------------------------------------
Static Function fNumFil
Chamado 001086: converte um valor digitado no Filtro Avancado para numero em
formato SQL (ponto decimal, sem separador de milhar). Devolve "" se invalido.
  30.910,90 -> 30910.90 | 30910,90 -> 30910.90 | 30910.90 -> 30910.90
  1.234.567 -> 1234567  | 30.910 (campo com ate 2 decimais) -> 30910
  30,910.90 (ponto depois da virgula, ambiguo) -> "" (recusado)
---------------------------------------------------------------------- */
Static Function fNumFil(cVal, nDec)
	Local cV    := StrTran(StrTran(AllTrim(cVal)," ",""),"R$","")
	Local nPos  := 0
	Local nI    := 0
	Local cC    := ""
	Local nDig  := 0

	If ValType(nDec) <> "N"
		nDec := 2
	EndIf

	If "," $ cV
		//formato ambiguo (ponto depois da virgula, ex.: 30,910.90): recusa em vez de adivinhar
		If RAt(".", cV) > RAt(",", cV)
			Return ""
		EndIf
		//formato da tela: ponto = milhar, virgula = decimal
		cV := StrTran(cV, ".", "")
		cV := StrTran(cV, ",", ".")
	ElseIf (Len(cV) - Len(StrTran(cV, ".", ""))) > 1
		//varios pontos e nenhuma virgula: so separador de milhar
		cV := StrTran(cV, ".", "")
	ElseIf (nPos := At(".", cV)) > 0 .And. Len(cV) - nPos == 3 .And. nDec < 3
		//um ponto com 3 digitos depois, em campo com ate 2 decimais: milhar (30.910 = 30910)
		cV := StrTran(cV, ".", "")
	EndIf

	//valida: sinal opcional no inicio, digitos e no maximo um ponto
	If Len(cV) - Len(StrTran(cV, ".", "")) > 1
		Return ""
	EndIf
	For nI := 1 To Len(cV)
		cC := SubStr(cV, nI, 1)
		If cC $ "0123456789"
			nDig++
		ElseIf !(cC == "." .Or. (cC == "-" .And. nI == 1))
			Return ""
		EndIf
	Next nI

Return IIf(nDig > 0, cV, "")


//FUNCAO PARA GERAR O RELATORIO COM OS DADOS INFORMADOS.
Static Function fMontaRel(cQryRel)

	Local aPreview  := {}
	Local aColuna 	:= {}
	Local cAliasRel := ""
	Local cCpoVar	:= ""
	Local cCampos 	:= ""
	Local cQryTmp 	:= ""
	Local cQrySE5 	:= ""
	Local nI		:= 0
	//chamado 000814 - Edson Bella 03/09/26
	Local nTotCampos:= 0
	Local aLinha	:= {}
	Local cSldSE1   := ""   // expressao de saldo SE1 (na data, quando houver filtro de baixa)
	Local aPict     := {}   // picture X3 de cada coluna do layout (exibicao no grid)
	//Chamado 000980: campos MEMO do layout, lidos do registro (memo nao vem no SELECT)
	Local aMemo     := {}   // {posicao da coluna, tabela, campo}
	Local aTabMemo  := {}   // tabelas com MEMO no layout (uma coluna de R_E_C_N_O_ para cada)
	Local aAreas    := {}
	Local cTabMemo  := ""
	Local nRecMemo  := 0
	Local nM        := 0

	//PCCRFO - 12/08/2026 - AJUSTES ID 229
	If FWIsInCallStack("U_ZCREXECREL")

		If ValType(MV_PAR24) <> "D" .Or. Empty(MV_PAR24)
			MV_PAR24 := dDataBase
		EndIf

		If MV_PAR24 < MV_PAR09
			MsgInfo("Data Baixa inválida. Verifique os filtros aplicados.", "Layout "+cAliasRoti+" CAOA.")
			Return
		EndIf

		cQrySE5 := " FROM " + RetSqlName("SE5") + " SE5 "
		cQrySE5 += "WHERE SE5.D_E_L_E_T_ = ' ' AND SE5.E5_FILIAL = SE1.E1_FILIAL"
		cQrySE5 += "  AND SE5.E5_PREFIXO = SE1.E1_PREFIXO AND SE5.E5_NUMERO = SE1.E1_NUM"
		cQrySE5 += "  AND SE5.E5_PARCELA = SE1.E1_PARCELA AND SE5.E5_TIPO   = SE1.E1_TIPO"
		cQrySE5 += "  AND SE5.E5_CLIFOR  = SE1.E1_CLIENTE AND SE5.E5_LOJA   = SE1.E1_LOJA"
		cQrySE5 += "  AND SE5.E5_DTCANBX = ' ' AND SE5.E5_DATA <= '"+DTOS(MV_PAR24)+"'"
		cQrySE5 += "  AND SE5.E5_TIPODOC IN ('VL ','V2 ','BA ','CP ','LJ ')" // ,'RA '
		// E1_XSALDO usa o mesmo saldo na data calculado para o E1_SALDO
		cSldSE1 := "CASE WHEN E1_TIPO IN ('COF','CSL','PIS') THEN E1_SALDO ELSE E1_VALOR END - "+;
		           "(SELECT ISNULL(SUM(SE5.E5_VALOR),0)"+cQrySE5+")"


	EndIf

	For nI := 1 To Len(aLayout)

		cCpoVar := Upper(AllTrim(aLayout[nI,4]))
		aAdd(aPict, fPictCpo(cCpoVar))

		If cCpoVar == "E1_BAIXA" .And. !Empty(cQrySE5)
			cCpoVar :=	"TO_CHAR(TO_DATE(CASE WHEN E1_TIPO IN ('COF','CSL','PIS') "	+;
						"THEN CASE WHEN E1_BAIXA = ' ' THEN NULL ELSE E1_BAIXA END "+;
  						"ELSE (SELECT MAX(E5_DATA)"+cQrySE5+") END,'YYYYMMDD'),'DD/MM/YYYY')"

		ElseIf cCpoVar == "E1_VALLIQ" .And. !Empty(cQrySE5)
			cCpoVar := 	"(SELECT ISNULL(SUM(SE5.E5_VALOR),0)"+cQrySE5+")"

		ElseIf cCpoVar == "E1_SALDO" .And. !Empty(cQrySE5)
			cCpoVar :=	cSldSE1

		// E1_XSALDO = saldo * (-1 para tipos do FS_ID11001, senao 1)
		ElseIf cCpoVar == "E1_XSALDO"
			cCpoVar :=	"(" + IIf(Empty(cSldSE1), "E1_SALDO", cSldSE1) + ") * " + ;
						"CASE WHEN TRIM(E1_TIPO) IN (" + fTpSQL("FS_ID11001", "NCC|RA ") + ") THEN -1 ELSE 1 END"

		// E2_XSALDO = saldo * (1 para tipos do FS_ID11002, senao -1)
		ElseIf cCpoVar == "E2_XSALDO"
			cCpoVar :=	"E2_SALDO * " + ;
						"CASE WHEN TRIM(E2_TIPO) IN (" + fTpSQL("FS_ID11002", "NDF|PA ") + ") THEN 1 ELSE -1 END"						

		//Chamado 000980: MEMO sai do SELECT (coluna reservada); o conteudo e lido do registro mais abaixo
		ElseIf fEhMemo(cCpoVar)
			cTabMemo := Upper(AllTrim(aLayout[nI,3]))
			aAdd(aMemo, {nI, cTabMemo, cCpoVar})
			If aScan(aTabMemo, cTabMemo) == 0
				aAdd(aTabMemo, cTabMemo)
			EndIf
			cCpoVar :=	"' '"

		ElseIf GetSX3Cache(cCpoVar, "X3_TIPO") == "D"
			cCpoVar :=	"TO_CHAR(TO_DATE(CASE WHEN "+cCpoVar+" = ' ' THEN NULL ELSE "+cCpoVar+" END,'YYYYMMDD'),'DD/MM/YYYY')"

		EndIf

		cCampos += cCpoVar + ' AS ' + zRetCarUni(aLayout[nI,5]) + ','

	Next nI

	//Chamado 000980: R_E_C_N_O_ de cada tabela com MEMO, no fim do SELECT (nao vai para o preview nem para o Excel)
	For nM := 1 To Len(aTabMemo)
		cCampos += aTabMemo[nM] + ".R_E_C_N_O_ AS ZREC" + aTabMemo[nM] + ","
	Next nM

	cCampos := Left(cCampos,Len(cCampos)-1)

	cQryTmp := " SELECT  "
    /*------------ CAMPOS ------------*/
	cQryTmp += cCampos
	cQryTmp += cQryRel
    /*------------ FILTRO AVANCADO ------------*/
	cQryTmp += U_ExecFilAvanc(_lCtaPag)

	cQryTmp := ChangeQuery(cQryTmp)

	//Chamado 000980: guarda a area atual e a posicao das tabelas com MEMO (sao lidas por DbGoTo)
	If Len(aTabMemo) > 0
		If !Empty(Alias())
			aAdd(aAreas, GetArea())
		EndIf
		For nM := 1 To Len(aTabMemo)
			aAdd(aAreas, (aTabMemo[nM])->(GetArea()))
		Next nM
	EndIf

	cAliasRel := GetNextAlias()

	TCQUERY cQryTmp NEW ALIAS (cAliasRel)

	//chamado 000814 - Edson Bella 03/09/26
	//Chamado 000980: as colunas de R_E_C_N_O_ dos MEMO (no fim) ficam fora do preview e do Excel
	nTotCampos := (cAliasRel)->(FCount()) - Len(aTabMemo)

	For nI := 1 To nTotCampos
		aAdd(aColuna,{FIELD(nI)})
	Next nI

	//Le a query linha a linha e monta o array aPreview manualmente (substitui TCSqlToArr)
	While !(cAliasRel)->(EoF())

		aLinha := {}

		For nI := 1 To nTotCampos
			aAdd(aLinha, (cAliasRel)->(FieldGet(nI)))
		Next nI

		//Chamado 000980: conteudo completo do MEMO, lido do proprio registro (sem truncar)
		For nM := 1 To Len(aMemo)
			cTabMemo := aMemo[nM,2]
			nRecMemo := (cAliasRel)->(FieldGet(FieldPos("ZREC" + cTabMemo)))
			aLinha[aMemo[nM,1]] := ""
			If ValType(nRecMemo) == "N" .And. nRecMemo > 0
				(cTabMemo)->(DbGoTo(nRecMemo))
				If !(cTabMemo)->(EoF())
					aLinha[aMemo[nM,1]] := AllTrim((cTabMemo)->(FieldGet(FieldPos(aMemo[nM,3]))))
				EndIf
			EndIf
		Next nM

		aAdd(aPreview, aLinha)

		(cAliasRel)->(DbSkip())

	EndDo
	//fim chamado 000814 - Edson Bella 03/09/26

	(cAliasRel)->(DbCloseArea())

	//Chamado 000980: devolve a posicao original das tabelas lidas para os MEMO e a area atual
	For nM := Len(aAreas) To 1 Step -1
		RestArea(aAreas[nM])
	Next nM

	If !Empty(aPreview)
		fPreview(aPreview,aColuna,aPict)
	Else
		MsgInfo("Dados nao encontrados. Verifique os filtros aplicados, evite deixar períodos longos.", "Layout "+cAliasRoti+" CAOA.")
	EndIf

Return


//Funcao responsavel pela preview dos dados do relatorios antes de exporta-los
Static Function fPreview(aPreview,aColuna,aPict)
	//MsAdvSize() - 1 -> Linha inicial área trabalho.       | _aSize[1] = 0
	//MsAdvSize() - 2 -> Coluna inicial área trabalho.      | _aSize[2] = 30
	//MsAdvSize() - 3 -> Linha final área trabalho.         | _aSize[3] = 953
	//MsAdvSize() - 4 -> Coluna final área trabalho.        | _aSize[4] = 450
	//MsAdvSize() - 5 -> Coluna final dialog (janela).      | _aSize[5] = 1906
	//MsAdvSize() - 6 -> Linha final dialog (janela).       | _aSize[6] = 900
	//MsAdvSize() - 7 -> Linha inicial dialog (janela).     | _aSize[7] = 0
	Local _aSize := MsAdvSize(.T.)
	Local nAltura := _aSize[6]
	Local nLargura := _aSize[5]
	Local nTamV := _aSize[4]
	Local nTamH := _aSize[3]

	//cabecario dinamico
	Local aHeaders := {}
	Local nCol, nCols := Len(aColuna)
    Local lNum := .F.

	// Fontes
	Private cFontUti := "Tahoma"
	Private oFontSub := TFont():New(cFontUti,,-20)

	// Objetos
	Private oDlgPreview
	Private oLbxPreview

	//logico de ordenacao - .T. = CRESCENTE | .F. = DECRESCENTE
	Private lOrdem := .T.

	// Monta dinamicamente o header a partir de aColuna
	For nCol := 1 To nCols
		// Se aColuna for array de arrays, pega o nome do campo
		If ValType(aColuna[nCol]) == "A"
			aAdd(aHeaders, aColuna[nCol][1])
		Else
			aAdd(aHeaders, aColuna[nCol])
		EndIf
	Next

	oDlgPreview := TDialog():New(0,0,nAltura,nLargura,"Layout "+cAliasRoti+" CAOA.",,,,nOr(WS_VISIBLE,WS_POPUP),,,,,.T.,,,,,,.F.)

	@ 005, 003 SAY "CAOA |"                                 SIZE 200, 030 FONT oFontSub  OF oDlgPreview COLORS RGB(149,179,215) PIXEL
	@ 005, 040 SAY "Layout "+cAliasRoti+" CAOA. - Preview Dados. "     SIZE 200, 030 FONT oFontSub  OF oDlgPreview COLORS RGB(031,073,125) PIXEL

	@ 030, 010 SAY oTit01 PROMPT "Codigo "                  SIZE 070, 020 OF oDlgPreview PIXEL
	@ 040, 010 MSGET oVar01 VAR aLayout[1,1]                 SIZE 040, 011 PIXEL OF oDlgPreview WHEN .F. Picture "@!"

	@ 030, 060 SAY oTit03 PROMPT "Layout "                  SIZE 070, 020 OF oDlgPreview PIXEL
	@ 040, 060 MSGET oVar03 VAR aLayout[1,2]                 SIZE 140, 011 PIXEL OF oDlgPreview WHEN .F. Picture "@!"

	// Private para os blocos de coluna montados via macro (macro nao enxerga Local)
	// Mesma referencia do aPreview: a ordenacao (aSort) continua refletindo no grid
	Private aPrvDados := aPreview

	oLbxPreview := TCBrowse():New( 060 , 005, (nTamH-20), (nTamV-60),,,, oDlgPreview,,,,,{||},,,,,,,.F.,,.T.,,.F.,,, )
	oLbxPreview:SetArray(aPrvDados)

	For nCol := 1 To nCols
		// Numerico: alinhado a direita, com a picture do X3 (quando houver)
		lNum := ValType(aPrvDados[1][nCol]) == "N"

		oLbxPreview:AddColumn( TCColumn():New( aHeaders[nCol], ;
			&("{|| aPrvDados[oLbxPreview:nAt][" + cValToChar(nCol) + "] }"), ;
			IIf(lNum .And. nCol <= Len(aPict) .And. !Empty(aPict[nCol]), aPict[nCol], Nil), ;
			, , IIf(lNum, "RIGHT", "LEFT"), , .F., .F. ) )
	Next nCol

	oLbxPreview:Refresh()
    
	//Evento de clique no cabeçalho da browse (Para ordenar as colunas)
	oLbxPreview:bHeaderClick := {|o, nCol| fOrdenaPreview(nCol,aPreview) }

	TButton():New( 038, 210, "Exportar Dados",          oDlgPreview,{|| FWMsgRun(, {|| fExpDados(aHeaders,aPreview,oDlgPreview) }, "Layout "+cAliasRoti+" CAOA.", "Exportando Dados para Excel...") }, 050,015, ,,,.T.,,,,,, )
	TButton():New( 038, 270, "Somar",                   oDlgPreview,{|| fSomaCli(aHeaders,aPreview,oLbxPreview:nAt)}, 040,015, ,,,.T.,,,,,, )
	TButton():New( 005, (nTamH-50),  "Voltar",          oDlgPreview,{|| oDlgPreview:End()}, 040,015, ,,,.T.,,,,,, )

	ACTIVATE DIALOG oDlgPreview CENTER


Return

//LINE DINAMICA DO GRID
Static Function Array2ListLine(aLinha, aPict)

	Local aRet := {}
	Local n

	Default aPict := {}

	For n := 1 To Len(aLinha)
		If n <= Len(aPict) .And. !Empty(aPict[n]) .And. ValType(aLinha[n]) == "N"
			aAdd(aRet, Transform(aLinha[n], aPict[n]))
		Else
			aAdd(aRet, aLinha[n])
		EndIf
	Next

Return aRet


//PEGA DIRETORIO PARA SALVAR O EXCEL.
Static Function fPegaDir()

	Local cDirIni 	:= GetTempPath()
	Local cTitulo 	:= "Selecione a Pasta" // para Salvar o LOG"
	Local cPasta	:= ""

	/* ---------------------------- DIRETORIO SALVAR ---------------------------- */

	//Se não estiver sendo executado via job
	If !IsBlind()
		//Chama a função para buscar arquivos
		cPasta	:= 	tFileDialog(;
			"",		;			// Filtragem de tipos de arquivos que serão selecionados
			cTitulo,;			// Título da Janela para seleção dos arquivos
			,		;			// Compatibilidade
			cDirIni,;			// Diretório inicial da busca de arquivos
			.F.,	;			// Se for .T., será uma Save Dialog, senão será Open Dialog
			GETF_RETDIRECTORY;	// Se não passar parâmetro, irá pegar apenas 1 arquivo; Se for informado GETF_MULTISELECT será possível pegar mais de 1 arquivo; Se for informado GETF_RETDIRECTORY será possível selecionar o diretório
		)
	Else
		cPasta	:= cDirIni
	EndIf

Return(AllTrim(cPasta))


//FUNCAO PARA EXPORTAR OS DADOS EM EXCEL
Static Function fExpDados(aHeaders,aPreview,oDlgPreview)

	Local cCaminho 	:= fPegaDir()
	Local cCpoTemp 	:= cAliasRoti+"CAOA"
	Local nI		:= 0
	Local nX		:= 0

	Local oExcel 	As Object

	If !Empty(cCaminho) .And. Right(cCaminho,1) <> "\"
		cCaminho += "\"
	EndIf

	If !ExistDir(cCaminho)
		Return
	EndIf

	oExcel 	:= FwMsExcelXlsx():New()

	oExcel:AddworkSheet(cCpoTemp)
	oExcel:AddTable (cCpoTemp,"DADOS",.F.)

	//CRIA AS COLUNAS DO EXCEL
	For nI := 1 To Len(aHeaders)
		oExcel:AddColumn(cCpoTemp,"DADOS",aHeaders[nI],,1,1,.F.,"")
	Next nI

	For nX := 1 to len(aPreview)
		oExcel:AddRow(cCpoTemp,"TITULOS",aPreview[nX])
	Next nX

	oExcel:SetFont("Calibri")
	oExcel:SetFontSize(11)
	oExcel:SetItalic(.F.)
	oExcel:SetBold(.F.)
	oExcel:SetUnderline(.F.)

	oExcel:Activate()
	oExcel:GetXMLFile(cCaminho+'layout_'+Lower(cAliasRoti)+'_caoa_'+dToS(Date())+"_"+StrTran(Time(),':','-')+".xlsx")
	oExcel:DeActivate()

	FreeObj(oExcel)

	MsgInfo("Dados Exportados Com Sucesso.","Layout "+cAliasRoti+" CAOA.")
	oDlgPreview:End()

Return

//FUNCAO PARA ORDENAR AS COLUNAS DO PREVIEW
Static Function fOrdenaPreview(nColuna,aPreview)

	IF lOrdem = .T.

		//crescente
		aSort(aPreview, , , {|x, y| x[nColuna] < y[nColuna]})
		lOrdem := .F.

	ELSE

		//decrecente
		aSort(aPreview, , , {|x, y| x[nColuna] > y[nColuna]})
		lOrdem := .T.

	ENDIF

	oLbxPreview:Refresh()

Return


//FUNCAO PARA SOMATORIA DE CLIENTE NA TELA DE PREVIEW
Static Function fSomaCli(aHeaders,aPreview,nLinha)

	Local nI
	Local nCliCol
	Local nVlrCol
	Local cVar01    //variavel responsavel pela chave da soma
	Local lCliOk := .F.
	Local lVlrOk := .F.
	Local nTotalQtd := 0
	Local nTotalVlr := 0
	//objetos
	Local oDlgSoma as Object
	Local cNmTabTela := Iif( cAliasRoti == "CRE", "Cliente","Fornecedor")
	Local cNmCpoTela := Iif( cAliasRoti == "CRE", "NOME|NOMECLIENTE","RAZAOSOCIAL")

	For nI := 1 to len(aHeaders)

		If Alltrim( aHeaders[nI]) $ cNmCpoTela
			lCliOk := .T.
			nCliCol := nI
		ENDIF

		If aHeaders[nI] == "VLRTITULO"
			lVlrOk := .T.
			nVlrCol := nI
		ENDIF

	Next nI

	IF lCliOk == .T.

		IF lVlrOk == .T.

			cVar01 := Alltrim(aPreview[nLinha,nCliCol])

			IF !EMPTY(cVar01)

				For nI := 1 to Len(aPreview)

					If cVar01 == Alltrim(aPreview[nI,nCliCol])

						nTotalQtd := nTotalQtd + 1
						nTotalVlr := nTotalVlr + aPreview[nI,nVlrCol]

					Endif

				Next nI

				DEFINE MSDIALOG oDlgSoma FROM 05,10 TO 180,370 TITLE "Somatoria "+cNmTabTela+". " PIXEL

				@ 010, 010 SAY oTit01 PROMPT cNmTabTela+": "            SIZE 070, 020 OF oDlgSoma PIXEL
				@ 020, 010 MSGET oVar01 VAR cVar01                  SIZE 140, 011 PIXEL OF oDlgSoma WHEN .F. Picture "@!"

				@ 043, 010 SAY oTit02 PROMPT "Qtd Titulos:"         SIZE 070, 020 OF oDlgSoma PIXEL
				@ 053, 010 MSGET oVar02 VAR nTotalQtd               SIZE 050, 011 PIXEL OF oDlgSoma WHEN .F. Picture "@E 99999999999"

				@ 043, 080 SAY oTit03 PROMPT "Valor Total:"         SIZE 070, 020 OF oDlgSoma PIXEL
				@ 053, 080 MSGET oVar03 VAR nTotalVlr               SIZE 050, 011 PIXEL OF oDlgSoma WHEN .F. Picture "@E 999,999,999.99"

				DEFINE SBUTTON FROM 053,140 TYPE 1 ACTION ( oDlgSoma:End()) ENABLE OF oDlgSoma

				ACTIVATE MSDIALOG oDlgSoma CENTER

			ELSE

				MsgInfo("Nome do "+cNmTabTela+" Vazio.","Layout "+cAliasRoti+" CAOA.")
			ENDIF

		ELSE

			MsgInfo("Layout nao possui colunas de Valores de titulos.","Layout "+cAliasRoti+" CAOA.")
		ENDIF
	ELSE

		MsgInfo("Layout nao possui colunas de "+cNmTabTela+".","Layout "+cAliasRoti+" CAOA.")
	ENDIF
Return

/*
=====================================================================================
Programa.:              zRetCarUni
Autor....:              CAOA - Sandro Ferreira
Data.....:              04/03/2022
Historico:				12/08/2026,	Plinio Ribeiro,	Melhorias na performance
Descricao / Objetivo:   Função para remoção de caracteres especiais do unitizador, 
os caracteres removidos sÃ£o baseados nos criterios da função padrÃ£o WmsVlStr 
=====================================================================================
*/
Static Function zRetCarUni(cConteudo) //Substituir caracter especial

	Local cCarEsp	:= "!@#$%Â¨&()+{}^~Â´`][;.>,<=/Â¢Â¬Â§ÂÿÂº'?|-_ "+'"'
	Local cCarRet	:= ""
	Local nI		:= 0

	//Retirando caracteres
	For nI := 1 To Len(cConteudo)
		If !(SubStr(cConteudo,nI,1) $ cCarEsp)
			cCarRet += SubStr(cConteudo,nI,1)
		EndIf
	Next nI

Return FwnoAccent(cCarRet)


Static Function AjuParInf()
	Local _nCtt
	For _nCtt := 1 to Len( _aParInf)
		If ValType( _aParInf[ _nCtt]) == "N" // CP não tem todos os filtros por hora
			If _aParInf[ _nCtt] == 1
				If _nCtt	==	1
					cProFilFil	:= fFilFilial()
				ElseIf Len( aLayout) > 0
					cAvancado := ""
					cNumTexto := ALLTRIM(STR( _nCtt-1))	// Obs : _nctt=2 mas c1Avancado, c1cpavanc
					fFilAvanc( cNumTexto)
					&("c"+cNumTexto+"Avancado")  := cAvancado
					&("c"+cNumTexto+"CpAvanc")   := cCpAvanc
				EndIf
			EndIf
		Endif
	Next
Return nil

/* ----------------------------------------------------------------------
Static Function fTpSQL
Converte a lista de tipos do parametro (formato AdvPL "NCC|RA ") em lista
para clausula IN do SQL ('NCC','RA'), para calculo do E1_XSALDO/E2_XSALDO.
---------------------------------------------------------------------- */
Static Function fTpSQL(cParam, cDefault)
	Local aTipos := StrTokArr(AllTrim(SuperGetMV(cParam, .F., cDefault)), "|")
	Local cRet   := ""
	Local nI     := 0

	For nI := 1 To Len(aTipos)
		If !Empty(AllTrim(aTipos[nI]))
			cRet += IIf(Empty(cRet), "", ",") + "'" + AllTrim(aTipos[nI]) + "'"
		EndIf
	Next nI

Return IIf(Empty(cRet), "' '", cRet)

/* ----------------------------------------------------------------------
Static Function fPictCpo
Retorna a picture do SX3 para campos numericos do layout (usada so na
exibicao do grid - aPreview continua numerico para Somar/ordenar/Excel).
---------------------------------------------------------------------- */
Static Function fPictCpo(cCampo)
	Local cTipo := GetSX3Cache(cCampo, "X3_TIPO")
	Local cPict := ""

	If ValType(cTipo) == "C" .And. cTipo == "N"
		cPict := GetSX3Cache(cCampo, "X3_PICTURE")
		cPict := IIf(ValType(cPict) == "C", AllTrim(cPict), "")
	EndIf

Return cPict

/* ----------------------------------------------------------------------
Static Function fEhMemo
Chamado 000980: indica se o campo do layout e MEMO (X3_TIPO "M"), como o
E1_XOBSJUT e o E2_XOBSJUT. MEMO nao vem no SELECT: e lido do registro.
---------------------------------------------------------------------- */
Static Function fEhMemo(cCampo)
	Local cTipo := GetSX3Cache(Upper(AllTrim(cCampo)), "X3_TIPO")

Return ValType(cTipo) == "C" .And. cTipo == "M"
