#Include "Protheus.ch"

//Chamado 001044 (Compras, Luiz Freire): a Classe de Valor das rotinas de Compras e Gestao de Contratos passa a vir
//do centro de custo (CTT_XCLUCR) e, quando o centro de custo nao tiver classe, do produto (B1_CLVL).
//Chamada pelos gatilhos (SX7) dos campos de centro de custo e de produto:
//  C1_CC  / C1_PRODUTO  -> C1_CLVL   (solicitacao de compras, MATA110)
//  C7_CC  / C7_PRODUTO  -> C7_CLVL   (pedido de compras, MATA120/MATA121)
//  CNB_CC / CNB_PRODUT  -> CNB_CLVL  (itens da planilha do contrato, CNTA300)
//  CNE_CC / CNE_PRODUT  -> CNE_CLVL  (itens da medicao, CNTA121)
//  D1_CC  / D1_COD      -> D1_CLVL   (documento de entrada, MATA103, e pre-nota, MATA140) - chamado 001065
//Os gatilhos de produto rodam depois dos que ja existem no campo (sequencia maior), entao a classe do centro de custo
//nao e sobrescrita pela do produto quando o produto e informado depois do centro de custo.

/*/{Protheus.doc} F01CLV01
Classe de valor do item: CTT_XCLUCR do centro de custo do item, se preenchida e valida na CTH;
senao, B1_CLVL do produto do item. Sem produto e sem classe no centro de custo, mantem o que ja esta no item.
@type user function
@param cOrigem, character, campo que disparou o gatilho (C1_CC, C1_PRODUTO, C7_CC, C7_PRODUTO, CNB_CC,
       CNB_PRODUT, CNE_CC, CNE_PRODUT, D1_CC, D1_COD)
@return character, classe de valor para o campo <prefixo>_CLVL, no tamanho do campo
@since 04/12/2026
/*/
User Function F01CLV01(cOrigem)

	Local aArea   := GetArea()
	Local aAreaCT := CTT->(GetArea())
	Local aAreaCH := CTH->(GetArea())
	Local aAreaB1 := SB1->(GetArea())
	Local cPref   := ""
	Local cCpoCC  := ""
	Local cCpoPrd := ""
	Local cCpoCl  := ""
	Local cCC     := ""
	Local cProd   := ""
	Local cAtual  := ""
	Local cRet    := ""
	Local lMvc    := .F.

	Default cOrigem := ReadVar()

	cOrigem := Upper(AllTrim(StrTran(cOrigem, "M->", "")))
	cPref   := Left(cOrigem, At("_", cOrigem))
	cCpoCC  := cPref + "CC"
	If cPref == "D1_"
		cCpoPrd := "D1_COD" //chamado 001065: na SD1 o codigo do produto e D1_COD
	Else
		cCpoPrd := cPref + IIf(Len(cPref) == 4, "PRODUT", "PRODUTO")
	EndIf
	cCpoCl  := cPref + "CLVL"

	//CNB (CNTA300) e CNE (CNTA121) sao telas MVC; SC1, SC7 e SD1 sao grade classica (aCols). Medicao antiga (CNTA120) = aCols.
	lMvc := (cPref $ "CNB_|CNE_") .And. !(FwIsInCallStack("CNTA120") .Or. FwIsInCallStack("CN121OldMd"))

	cAtual := LerCampo(cCpoCl, lMvc)

	//Medicao: o produto so leva as entidades contabeis quando o padrao tambem leva (mesma condicao do gatilho
	//padrao CNE_PRODUT 007-010). Na carga dos itens do contrato as entidades vem da CNB.
	If cOrigem == "CNE_PRODUT" .And. !CN121CondC()
		cRet := cAtual
	Else
		cCC   := LerCampo(cCpoCC, lMvc)
		cProd := LerCampo(cCpoPrd, lMvc)
		cRet  := ClasseCC(cCC)
		If Empty(cRet)
			If !Empty(cProd)
				cRet := Posicione("SB1", 1, xFilial("SB1") + cProd, "B1_CLVL")
			Else
				cRet := cAtual
			EndIf
		EndIf
	EndIf

	RestArea(aAreaB1)
	RestArea(aAreaCH)
	RestArea(aAreaCT)
	RestArea(aArea)

Return PadR(cRet, TamSX3(cCpoCl)[1])

/*/{Protheus.doc} ClasseCC
Classe de valor do centro de custo (CTT_XCLUCR), so se existir na CTH como analitica e nao bloqueada.
Classe invalida no cadastro do centro de custo = trata como em branco (vale a do produto).
@type static function
/*/
Static Function ClasseCC(cCC)

	Local cRet := ""
	Local cCl  := ""

	If !Empty(cCC)
		CTT->(DbSetOrder(1)) //CTT_FILIAL+CTT_CUSTO
		If CTT->(MsSeek(xFilial("CTT") + cCC))
			cCl := AllTrim(CTT->CTT_XCLUCR)
		EndIf
	EndIf

	If !Empty(cCl)
		CTH->(DbSetOrder(1)) //CTH_FILIAL+CTH_CLVL
		If CTH->(MsSeek(xFilial("CTH") + PadR(cCl, TamSX3("CTH_CLVL")[1]))) .And. CTH->CTH_CLASSE == "2" .And. CTH->CTH_BLOQ <> "1"
			cRet := cCl
		EndIf
	EndIf

Return cRet

/*/{Protheus.doc} LerCampo
Valor atual do campo na linha do item: modelo ativo (MVC) ou aCols da linha n (grade classica; no gatilho de grade
o aCols ja tem o valor digitado e o que os gatilhos anteriores gravaram).
@type static function
/*/
Static Function LerCampo(cCampo, lMvc)

	Local xRet   := Nil
	Local nPos   := 0
	Local oModel := Nil

	If lMvc
		oModel := FWModelActive()
		If ValType(oModel) == "O" .And. oModel:IsActive()
			xRet := FwFldGet(cCampo)
		EndIf
	ElseIf Type("aHeader") == "A" .And. Type("aCols") == "A" .And. Type("n") == "N"
		nPos := aScan(aHeader, {|x| AllTrim(x[2]) == cCampo})
		If nPos > 0 .And. n > 0 .And. n <= Len(aCols)
			xRet := aCols[n][nPos]
		EndIf
	EndIf

	//so usa a variavel de memoria quando o campo nao esta no modelo nem na grade
	If xRet == Nil .And. Type("M->" + cCampo) == "C"
		xRet := &("M->" + cCampo)
	EndIf

Return IIf(ValType(xRet) == "C", xRet, "")
