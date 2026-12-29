#Include "Totvs.ch"
#Include "Topconn.ch"

/*/{Protheus.doc} fGatSN1
Gera código do Bem com base do grupo
@type function
@version 1 
@author fmaci
@since 4/1/2025
@history    23/11/2026, Joni, Chamado 000993 - Na Aquisição por Transferência (ATFA251), opção "Agr. Bem
            Construc.", a linha do grid já traz o código do bem principal (bem em construção existente). Ao
            informar o Grupo, o gatilho trocava esse código pelo próximo do grupo; o ATFA251 não achava mais o
            bem principal e gravava outro bem com o código novo, deixando o principal pendente de classificação.
            Agora, nessa situação, o código do bem principal é mantido, como já faz o gatilho padrão
            (AtfGatilho, sequência 002 do N1_GRUPO). Nos demais casos a numeração por grupo continua igual.
@history    03/12/2026, Joni, Chamado 001034 - Na mesma opção "Agr. Bem Construc.", ao informar o Grupo o padrão
            (AF251Grupo, validação da coluna Grupo do ATFA251, sem ponto de entrada) copia para a linha as contas,
            centros de custo, itens contábeis e classes de valor do cadastro do grupo (SNG) mesmo quando estão em
            branco no grupo, apagando o que a linha trouxe dos componentes. Agora o gatilho devolve a esses campos,
            quando ficaram em branco, o valor dos componentes. Campo que o grupo preenche continua como o grupo trouxe.
/*/
User Function fGatSN1(cSN1, cBase)

    Local cNextCod := ""
    Local nTamCbase   := GetSx3Cache("N1_CBASE","X3_TAMANHO")
	Local nTamGrp     := GetSx3Cache("N1_GRUPO","X3_TAMANHO")

    Default cSN1   := ""
    Default cBase  := ""   

    // Chamado 000993 - Bem principal (bem em construção) na Aquisição por Transferência: mantém o código
    If fBemPrinc(@cBase)
        // Chamado 001034 - o Grupo não apaga centro de custo, item contábil e classe de valor da linha
        fMantEnt(cBase)
        Return cBase
    EndIf

    If !Empty(cSN1)
        cNextCod := fNxtBase(cSN1, nTamGrp, nTamCbase)
    EndIf

Return cNextCod

/*/{Protheus.doc} fBemPrinc
    Chamado 000993 - Indica se o gatilho está na Aquisição por Transferência (ATFA251/ATFA250) com o código
    da linha já preenchido com um bem em construção existente (N1_BMCONTR = "1"), que é o bem principal da
    opção "Agr. Bem Construc.". Nesse caso o código não pode mudar: o ATFA251 regrava o próprio bem principal
    pelo código da linha. Mesma regra do gatilho padrão AtfGatilho: código já informado é mantido.
@type       static function
@author     Joni
@since      23/11/2026
@param      cBase, character, (por referência) código do bem da linha; vazio = usa o M->N1_CBASE
@return     logical, .T. = manter o código (cBase)
/*/
Static Function fBemPrinc(cBase)
	Local lRet    := .F.
	Local cItem   := ""
	Local aAreaN1 := {}

	If !(FWIsInCallStack("ATFA251") .Or. FWIsInCallStack("ATFA250"))
		Return .F.
	EndIf
	If SN1->(FieldPos("N1_BMCONTR")) == 0
		Return .F.
	EndIf
	If Empty(cBase) .And. Type("M->N1_CBASE") == "C"
		cBase := M->N1_CBASE
	EndIf
	If Empty(cBase)
		Return .F.
	EndIf
	If Type("M->N1_ITEM") == "C"
		cItem := AllTrim(M->N1_ITEM)
	EndIf
	cBase := PadR(cBase, GetSx3Cache("N1_CBASE", "X3_TAMANHO"))

	aAreaN1 := SN1->(GetArea())
	SN1->(DbSetOrder(1)) //N1_FILIAL+N1_CBASE+N1_ITEM
	If SN1->(MsSeek(xFilial("SN1") + cBase + IIf(Empty(cItem), "", PadR(cItem, GetSx3Cache("N1_ITEM", "X3_TAMANHO")))))
		lRet := SN1->N1_BMCONTR == "1"
	EndIf
	RestArea(aAreaN1)

Return lRet

/*/{Protheus.doc} fMantEnt
    Chamado 001034 - Aquisição por Transferência (ATFA251), opção "Agr. Bem Construc.". Ao informar o Grupo, a
    validação padrão da coluna (AF251Grupo, sem ponto de entrada) grava na linha as contas, centros de custo,
    itens contábeis e classes de valor do cadastro do grupo (SNG) sem testar se estão preenchidos no grupo; o
    que o grupo não tem fica em branco. Este gatilho roda logo depois dessa validação e devolve a esses campos,
    quando ficaram em branco, o valor do componente ligado ao bem principal - a mesma origem que o ATFA251 usa
    para montar a linha (SN3 tipo 01/03 ativo; havendo vários, o último, como o padrão).
    Campo que o grupo preenche (ex.: contas do grupo final) continua como o grupo trouxe.
    Obs.: o valor digitado na linha antes do Grupo não fica guardado em lugar acessível ao gatilho (o
    AF251Grupo grava direto no aCols e as variáveis M-> da grade não são as da linha - testado no DESENV11
    em 03/12/2026), por isso a origem é a mesma do padrão: o componente.
@type       static function
@author     Joni
@since      03/12/2026
@param      cBase, character, código do bem principal da linha (já no tamanho do N1_CBASE)
/*/
Static Function fMantEnt(cBase)
	// Campos de conta, centro de custo, item contábil e classe de valor que o AF251Grupo grava a partir do
	// grupo (ATFA251.PRX 12.1.2510, l. 6354-6416)
	Local aCampos := {"N3_CCONTAB", "N3_CUSTBEM", "N3_CDEPREC", "N3_CCUSTO" , "N3_CCDEPR" , "N3_CDESP"  , "N3_CCORREC", ;
	                  "N3_CCCORR" , "N3_CCDESP" , "N3_CCCDEP" , "N3_CCCDES" , ;
	                  "N3_SUBCCON", "N3_SUBCCOR", "N3_SUBCDEP", "N3_SUBCDES", "N3_SUBCCDE", ;
	                  "N3_CLVLCON", "N3_CLVLCOR", "N3_CLVLDEP", "N3_CLVLDES", "N3_CLVLCDE"}
	Local aAreaN3 := {}
	Local nRecN3  := 0
	Local nPos    := 0
	Local nI      := 0
	Local xValor  := Nil

	// Só na grade do ATFA251 (aHeader/aCols/n privados da rotina) com a coluna Grupo
	If Type("aHeader") <> "A" .Or. Type("aCols") <> "A" .Or. Type("n") <> "N"
		Return
	EndIf
	If n < 1 .Or. n > Len(aCols) .Or. AScan(aHeader, {|x| AllTrim(x[2]) == "N1_GRUPO"}) == 0
		Return
	EndIf

	nRecN3 := fRecComp(cBase)
	If nRecN3 == 0
		Return
	EndIf

	aAreaN3 := SN3->(GetArea())
	SN3->(DbGoTo(nRecN3))
	For nI := 1 To Len(aCampos)
		nPos := AScan(aHeader, {|x| AllTrim(x[2]) == aCampos[nI]})
		If nPos == 0 .Or. SN3->(FieldPos(aCampos[nI])) == 0
			Loop
		EndIf
		xValor := SN3->(FieldGet(FieldPos(aCampos[nI])))
		If Empty(aCols[n][nPos]) .And. !Empty(xValor)
			aCols[n][nPos] := xValor
		EndIf
	Next nI
	RestArea(aAreaN3)

	If Type("oGet") == "O"
		oGet:Refresh()
	EndIf

Return

/*/{Protheus.doc} fRecComp
    Chamado 001034 - Recno do SN3 (tipo 01/03 ativo) do último componente ligado ao bem principal, a mesma
    origem que o ATFA251 usa para montar a linha da "Agr. Bem Construc." (ligação do padrão CompDoBemC:
    N1_SLBMCON + N1_CDCONTR).
@type       static function
@author     Joni
@since      03/12/2026
@param      cBase, character, código do bem principal (já no tamanho do N1_CBASE)
@return     numeric, Recno do SN3; 0 = não achou
/*/
Static Function fRecComp(cBase)
	Local nRec  := 0
	Local cItem := ""
	Local cAls  := GetNextAlias()
	Local nPos  := 0

	If Type("M->N1_ITEM") == "C"
		cItem := AllTrim(M->N1_ITEM)
	EndIf
	If Empty(cItem) .And. (nPos := AScan(aHeader, {|x| AllTrim(x[2]) == "N1_ITEM"})) > 0
		cItem := AllTrim(aCols[n][nPos])
	EndIf
	cItem := PadR(cItem, GetSx3Cache("N1_CDCONTR", "X3_TAMANHO"))

	BeginSql Alias cAls
		SELECT SN3.R_E_C_N_O_ RECN3
		  FROM %table:SN1% SN1
		 INNER JOIN %table:SN3% SN3
		    ON SN3.N3_FILIAL = SN1.N1_FILIAL
		   AND SN3.N3_CBASE  = SN1.N1_CBASE
		   AND SN3.N3_ITEM   = SN1.N1_ITEM
		   AND SN3.N3_TIPO IN ('01', '03')
		   AND SN3.N3_BAIXA IN (' ', '0')
		   AND SN3.%notDel%
		 WHERE SN1.N1_FILIAL  = %xfilial:SN1%
		   AND SN1.N1_SLBMCON = %exp:cBase%
		   AND SN1.N1_CDCONTR = %exp:cItem%
		   AND SN1.%notDel%
		 ORDER BY SN1.N1_CBASE, SN1.N1_ITEM, SN3.N3_TIPO
	EndSql
	While (cAls)->(!EoF())
		nRec := (cAls)->RECN3
		(cAls)->(DbSkip())
	EndDo
	(cAls)->(DbCloseArea())

Return nRec

/*/{Protheus.doc} fTabSN1
    Retorna as tabelas fisicas da SN1 no escopo da unicidade do codigo do bem.
    A SN1 e exclusiva: cada empresa possui tabela propria e o RetSqlName resolve
    apenas pela empresa aberta. O parametro CMV_ATF001 lista as empresas do
    escopo (separadas por "/"), permitindo estender a unicidade a outras empresas
    (ex.: grupo 02) sem alteracao de codigo. Vazio = apenas a empresa corrente.
@type       static function
@author     Wanderley
@since      27/07/2026
@return     array, Nomes de tabela validos no banco
/*/
Static Function fTabSN1()
	Local aRet  := {}
	Local aEmp  := {}
	Local cEmps := AllTrim(SuperGetMV("CMV_ATF001", .F., "01"))
	Local cTab  := ""
	Local nI    := 0

	If !Empty(cEmps)
		aEmp := StrTokArr(cEmps, "/")
	Else
		aEmp := { cEmpAnt }
	EndIf

	For nI := 1 To Len(aEmp)
		cTab := "SN1" + AllTrim(aEmp[nI]) + "0"
		//Valida existencia para nao derrubar a query com ORA-00942
		If TCCanOpen(cTab) .And. AScan(aRet, {|x| x == cTab}) == 0
			AAdd(aRet, cTab)
		EndIf
	Next nI

	//Garante a empresa corrente na lista
	cTab := RetSqlName("SN1")
	If AScan(aRet, {|x| x == cTab}) == 0
		AAdd(aRet, cTab)
	EndIf

Return aRet

/*/{Protheus.doc} fNxtBase
    Retorna o proximo codigo do bem (N1_CBASE) para o Grupo do Bem informado.
    Unicidade sem filtro de filial: considera todas as filiais e, via CMV_ATF001,
    todas as empresas do escopo (UNION). Registros deletados sao considerados,
    para nao reaproveitar numeracao.
@type       static function
@author     Wanderley
@since      27/07/2026
@param      cGrupo   , character, Grupo do Bem (B1_XGPBEM / N1_GRUPO)
@param      nTamGrp  , numeric  , Tamanho do campo N1_GRUPO
@param      nTamCbase, numeric  , Tamanho do campo N1_CBASE
@return     character, Codigo do bem, ou vazio em caso de falha
/*/
Static Function fNxtBase(cGrupo, nTamGrp, nTamCbase)
	Local aTab  := fTabSN1()
	Local cQry  := ""
	Local cAls  := GetNextAlias()
	Local cRet  := ""
	Local cGrp  := AllTrim(cGrupo)
	Local nIni  := nTamGrp + 1
	Local nSeq  := 0
	Local nI    := 0

	If Len(aTab) == 0
		Return ""
	EndIf

	cQry += "SELECT MAX(MAXSEQ) MAXSEQ FROM ( " + Chr(13) + Chr(10)

	For nI := 1 To Len(aTab)
		If nI > 1
			cQry += " UNION ALL " + Chr(13) + Chr(10)
		EndIf
		cQry += "SELECT MAX(SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6)) MAXSEQ "                   + Chr(13) + Chr(10)
		cQry += "  FROM " + aTab[nI] + " "                                                          + Chr(13) + Chr(10)
		cQry += " WHERE N1_CBASE LIKE '" + cGrp + "%' "                                             + Chr(13) + Chr(10)
		cQry += "   AND LENGTH(RTRIM(N1_CBASE)) = " + cValToChar(nIni + 5) + " "                    + Chr(13) + Chr(10)
		cQry += "   AND SUBSTR(N1_CBASE," + cValToChar(nIni) + ",6) BETWEEN '000000' AND '999999' " + Chr(13) + Chr(10)
	Next nI

	cQry += ") "

	cQry := ChangeQuery(cQry)
	MPSysOpenQuery(cQry, cAls)

	If !(cAls)->(EoF())
		nSeq := Val((cAls)->MAXSEQ)
	EndIf

	(cAls)->(DbCloseArea())

	nSeq++

	If nSeq <= 999999
		cRet := PadR(cGrp + StrZero(nSeq, 6), nTamCbase)
	EndIf

Return cRet
