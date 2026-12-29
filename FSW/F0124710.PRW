#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"

#DEFINE _ENTER Chr(13) + Chr(10)
#DEFINE _TITROT "Layout EIC CAOA"
//Fornecedor do processo: .F. = pela invoice (SW9) ou pela parcela (SWB), proposta de 19/11/2026 (W6_FORN vazio nos
//processos); .T. = liga também SA2 x SW6 por W6_FORN + W6_LOJA, como na matriz original do Alexandre
#DEFINE _FORN_SW6 .F.

/*/{Protheus.doc} F0124710
Gerador de Relatórios do EIC (Layout EIC CAOA). Mesmo funcionamento dos geradores do Contas a Pagar
(ZRCAPCAOA) e do Contas a Receber (ZRCRECAOA): o usuário monta o layout escolhendo os campos e depois
o executa, com prévia na tela e exportação para Excel. Fonte separado: não usa nem altera o ZCRFORM e o
ZCREXECREL, que o Financeiro usa.
Novo em relação ao CP/CR:
- 8 tabelas (SW6, SW9, SWA, SWB, SE2, SA2, P57, P58), em qualquer combinação, sem tabela central;
- ligação automática pela matriz de relacionamentos (e-mail do Alexandre Caetano de 19/11/2026,
  conferida no dicionário): a tabela do 1º campo é a principal, as demais entram por LEFT JOIN pelo
  caminho mais curto, com tabelas "ponte" quando preciso; layout sem caminho é recusado ao salvar;
- por campo: Exibe, Ordem (sequência de ordenação), Quebra (com total), Filtro (de/até na execução)
  e Total (soma na quebra e no total geral).
Layouts na tabela P62 (uma linha por campo, compartilhada).
@type    User Function
@author  TOTVS
@since   19/11/2026
@version 12.1.2510
@history 19/11/2026; TOTVS; Chamado 000984 - Gerador de Relatórios EIC (primeira versão). Aprovado pelo Alexandre Caetano
         em 19/11/2026 15:40: a tabela do 1º campo comanda a linha; a linha é a combinação e os totais somam só os campos
         marcados. Fornecedor do processo pela invoice (_FORN_SW6), confirmado pelo Alexandre em 19/11/2026 16:24.
@history 24/11/2026; TOTVS; Chamado 000984 - EIC11-ID01247-Relatórios EIC: fonte renomeado de ZRCEICCAOA para F0124710
         (pedido do Alexandre Caetano em 24/11/2026). Funções: F0124710 (browse, antes ZRCEICCAOA), F0124711 (tela do
         layout, antes ZEIFORM), F0124712 (ligação, antes ZEILIGA) e F0124713 (execução, antes ZEIEXEC). Sem mudança de
         funcionamento.
@history 26/11/2026; TOTVS; Chamado 001016 - EIC11-ID01247-Relatórios EIC (Alexandre Caetano, 26/11/2026): o layout só é
         gravado se os campos que ligam as tabelas estiverem no layout. Para cada tabela que entra pela ligação, os campos
         da tabela que a traz (lado já ligado à principal) têm de estar no layout; se faltar, a gravação é recusada com a
         lista dos campos e a opção de incluí-los (U_F0124714). Exemplo do chamado: WB_HAWB/E2_NUM/E2_VENCREA é recusado
         (faltam WB_PREFIXO, WB_NUMDUP, WB_PARCELA, WB_TIPOTIT, WB_FORN e WB_LOJA). A regra sai da matriz (fMatriz):
         ligação nova na matriz já entra na conferência. Execução de layouts já gravados não muda.
/*/
User Function F0124710()
	Local aArea   := FwGetArea()
	Local oBrowse := Nil

	oBrowse := FwMBrowse():New()
	oBrowse:SetAlias("P62")
	oBrowse:SetMenuDef("F0124710")
	oBrowse:SetDescription(_TITROT)
	oBrowse:SetFilterDefault("P62->P62_ITEM == '000'")
	oBrowse:DisableReport()
	oBrowse:Activate()

	oBrowse:DeActivate()
	oBrowse:Destroy()

	FwRestArea(aArea)
Return

Static Function MenuDef()
	Local aRotina := {}

	Add Option aRotina Title "Visualizar" Action "U_F0124711(1)" Operation 2 Access 0
	Add Option aRotina Title "Incluir"    Action "U_F0124711(2)" Operation 3 Access 0
	Add Option aRotina Title "Alterar"    Action "U_F0124711(3)" Operation 4 Access 0
	Add Option aRotina Title "Excluir"    Action "U_F0124711(4)" Operation 5 Access 0
	Add Option aRotina Title "Executar"   Action "U_F0124713(P62->P62_FILIAL, P62->P62_COD)" Operation 6 Access 0
Return aRotina

Static Function ModelDef()
	Local oModel  := Nil
	Local oStruct := FwFormStruct(1, "P62")

	oModel := MpFormModel():New("P62MOD")
	oModel:AddFields("FormP62", , oStruct)
	oModel:SetPrimaryKey({"P62_FILIAL", "P62_COD", "P62_ITEM"})
	oModel:GetModel("FormP62"):SetDescription(_TITROT)
	oModel:SetDescription(_TITROT)
Return oModel

/*/{Protheus.doc} F0124711
Tela do layout: 1 Visualizar, 2 Incluir, 3 Alterar, 4 Excluir. Base: ZCRFORM (Contas a Receber/Pagar).
@type User Function
@param nOpcao, numeric, operação
/*/
User Function F0124711(nOpcao)
	Local aSize   := MsAdvSize(.T.)
	Local nAltura := aSize[6]
	Local nLargur := aSize[5]
	Local nTamV   := aSize[4]
	Local nTamH   := aSize[3]
	Local lEdita  := (nOpcao == 2 .Or. nOpcao == 3)
	Local cOper   := {"Visualização", "Inclusão", "Alteração", "Exclusão"}[nOpcao]
	Local oFontSb := TFont():New("Tahoma", , -20)

	Private oOK     := LoadBitmap(GetResources(), "br_verde")
	Private oNO     := LoadBitmap(GetResources(), "br_vermelho")
	Private oDlgEI  := Nil
	Private oLbxTab := Nil
	Private oLbxCpo := Nil
	Private oLbxLay := Nil
	Private oSayLig := Nil
	Private cCod    := ""
	Private cDescri := ""
	Private cUser   := ""
	Private dDtInc  := CToD("")
	Private cPesq   := Space(50)
	Private aOpcPsq := {"Campo", "Titulo", "Descricao"}
	Private cTpPesq := "Campo"
	Private cLigTxt := ""
	Private aTabelas := {}
	Private aCampos  := {}
	Private aLayout  := {}
	Private lSalvou  := .F.

	If nOpcao == 2
		cCod    := fProxCod()
		cDescri := Space(80)
		cUser   := UsrRetName(RetCodUsr())
		dDtInc  := Date()
	Else
		cCod    := P62->P62_COD
		cDescri := PadR(P62->P62_DESCR, 80)
		cUser   := P62->P62_USER
		dDtInc  := P62->P62_DATA
		aLayout := fLeLayout(P62->P62_FILIAL, P62->P62_COD)
	EndIf
	If Empty(aLayout)
		aAdd(aLayout, fLinVazia())
	EndIf
	aAdd(aCampos, {.F., "", "", "", "", "", 0})
	fListTab()
	fAtuLig()

	oDlgEI := TDialog():New(0, 0, nAltura, nLargur, _TITROT, , , , nOr(WS_VISIBLE, WS_POPUP), , , , , .T., , , , , , .F.)

	@ 005, 003 SAY "CAOA |" SIZE 200, 030 FONT oFontSb OF oDlgEI COLORS RGB(149, 179, 215) PIXEL
	@ 005, 040 SAY _TITROT + " - " + cOper SIZE 300, 030 FONT oFontSb OF oDlgEI COLORS RGB(031, 073, 125) PIXEL

	@ 030, 010 TO 105, 260 LABEL "" OF oDlgEI PIXEL
	@ 040, 015 SAY "Codigo" SIZE 070, 020 OF oDlgEI PIXEL
	@ 050, 015 MSGET cCod SIZE 040, 011 PIXEL OF oDlgEI WHEN .F. Picture "@!"
	@ 040, 065 SAY "Descrição" SIZE 070, 020 OF oDlgEI PIXEL
	@ 050, 065 MSGET cDescri SIZE 185, 011 PIXEL OF oDlgEI WHEN lEdita Picture "@!"
	@ 070, 015 SAY "Usuario" SIZE 070, 020 OF oDlgEI PIXEL
	@ 080, 015 MSGET cUser SIZE 060, 011 PIXEL OF oDlgEI WHEN .F.
	@ 070, 085 SAY "Dt. Inclusao" SIZE 070, 020 OF oDlgEI PIXEL
	@ 080, 085 MSGET dDtInc SIZE 050, 011 PIXEL OF oDlgEI WHEN .F.

	If lEdita
		@ 030, 270 TO 105, (nTamH - 20) LABEL "Campos do Layout (duplo clique: título, exibe, ordem, quebra, filtro e total)" OF oDlgEI PIXEL
		@ 040, 280 LISTBOX oLbxLay FIELDS HEADER "Item", "Tabela", "Campo", "Titulo", "Exibe", "Ordem", "Quebra", "Filtro", "Total" ;
			SIZE (nTamH - 400), 050 OF oDlgEI PIXEL ON DBLCLICK(fEdita(oLbxLay:nAt))
		fRefLay()
		TButton():New(040, (nTamH - 115), "Exc.Todos", oDlgEI, {|| fRemove(.T.)}, 040, 013, , , , .T.)
		TButton():New(055, (nTamH - 115), "Exc.Linha", oDlgEI, {|| fRemove(.F.)}, 040, 013, , , , .T.)
		TButton():New(070, (nTamH - 115), "Editar"   , oDlgEI, {|| fEdita(oLbxLay:nAt)}, 040, 013, , , , .T.)
		TButton():New(040, (nTamH - 070), "Subir"    , oDlgEI, {|| fMove(-1)}, 040, 013, , , , .T.)
		TButton():New(055, (nTamH - 070), "Descer"   , oDlgEI, {|| fMove(1)}, 040, 013, , , , .T.)
		@ 093, 280 SAY oSayLig PROMPT cLigTxt SIZE (nTamH - 310), 010 OF oDlgEI PIXEL COLORS RGB(031, 073, 125)

		@ 115, 010 TO (nTamV - 20), 260 LABEL "Selecione a Tabela" OF oDlgEI PIXEL
		@ 125, 015 LISTBOX oLbxTab FIELDS HEADER "Tabela", "Descricao" SIZE 240, (nTamV - 155) OF oDlgEI PIXEL ;
			ON DBLCLICK(fAttCamp(aTabelas[oLbxTab:nAt, 1]))
		oLbxTab:SetArray(aTabelas)
		oLbxTab:bLine := {|| {aTabelas[oLbxTab:nAt, 1], aTabelas[oLbxTab:nAt, 2]}}
		oLbxTab:Refresh()

		@ 115, 270 TO (nTamV - 20), (nTamH - 20) LABEL "Selecione os Campos (duplo clique inclui no layout)" OF oDlgEI PIXEL
		@ 128, 280 SAY "Pesquisa" SIZE 070, 020 OF oDlgEI PIXEL
		@ 125, 310 MSGET cPesq SIZE 090, 011 PIXEL OF oDlgEI WHEN .T.
		@ 127, 410 MSCOMBOBOX cTpPesq ITEMS aOpcPsq SIZE 045, 011 OF oDlgEI PIXEL
		TButton():New(127, 462, "Pesquisar", oDlgEI, {|| fPesquisa()}, 040, 011, , , , .T.)
		@ 145, 280 LISTBOX oLbxCpo FIELDS HEADER " ", "Tabela", "Campo", "Titulo", "Descricao", "Tipo", "Tamanho" ;
			SIZE (nTamH - 310), (nTamV - 175) OF oDlgEI PIXEL ON DBLCLICK(fAddCampo(oLbxCpo:nAt))
		fRefCpo(aCampos)
	Else
		@ 110, 010 TO (nTamV - 20), (nTamH - 20) LABEL "Campos do Layout" OF oDlgEI PIXEL
		@ 120, 015 LISTBOX oLbxLay FIELDS HEADER "Item", "Tabela", "Campo", "Titulo", "Exibe", "Ordem", "Quebra", "Filtro", "Total" ;
			SIZE (nTamH - 60), (nTamV - 165) OF oDlgEI PIXEL
		fRefLay()
		@ (nTamV - 40), 015 SAY oSayLig PROMPT cLigTxt SIZE (nTamH - 60), 010 OF oDlgEI PIXEL COLORS RGB(031, 073, 125)
	EndIf

	TButton():New(005, (nTamH - 100), {"Ok", "Salvar", "Salvar", "Excluir"}[nOpcao], oDlgEI, {|| fSalva(nOpcao)}, 040, 015, , , , .T.)
	TButton():New(005, (nTamH - 050), "Voltar", oDlgEI, {|| oDlgEI:End()}, 040, 015, , , , .T.)

	ACTIVATE DIALOG oDlgEI CENTER
	If nOpcao == 2 .And. !lSalvou
		RollBackSX8()
	EndIf
Return Nil

//Linha vazia do layout: {item, tabela, campo, titulo, exibe, ordem, quebra, filtro, total}
Static Function fLinVazia()
Return {"", "", "", "", "1", "", "2", "2", "2"}

//Le as linhas do layout gravado (P62), na ordem do item
Static Function fLeLayout(cFilP62, cCodP62)
	Local aRet  := {}
	Local cAli  := GetNextAlias()
	Local cQry  := ""

	cQry := " SELECT P62_ITEM, P62_TABELA, P62_CAMPO, P62_TITULO, P62_EXIBE, P62_ORDENA, P62_QUEBRA, P62_FILTRO, P62_TOTAL "
	cQry += " FROM " + RetSqlName("P62") + " P62 "
	cQry += " WHERE P62.D_E_L_E_T_ = ' ' AND P62.P62_FILIAL = '" + cFilP62 + "' AND P62.P62_COD = '" + cCodP62 + "' "
	cQry += " ORDER BY P62.P62_ITEM "
	TCQUERY cQry NEW ALIAS (cAli)
	While (cAli)->(!EoF())
		aAdd(aRet, {(cAli)->P62_ITEM, (cAli)->P62_TABELA, AllTrim((cAli)->P62_CAMPO), AllTrim((cAli)->P62_TITULO), ;
			IIf(Empty((cAli)->P62_EXIBE), "1", (cAli)->P62_EXIBE), AllTrim((cAli)->P62_ORDENA), ;
			IIf(Empty((cAli)->P62_QUEBRA), "2", (cAli)->P62_QUEBRA), IIf(Empty((cAli)->P62_FILTRO), "2", (cAli)->P62_FILTRO), ;
			IIf(Empty((cAli)->P62_TOTAL), "2", (cAli)->P62_TOTAL)})
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())
Return aRet

//Proximo codigo de layout (mesma regra do ZCRFORM)
Static Function fProxCod()
	Local aArea := GetArea()
	Local cNova := ""

	P62->(DbSetOrder(1))
	While .T.
		cNova := GetSXEnum("P62", "P62_COD", "P62_FILIAL+P62_COD", 1)
		If P62->(!DbSeek(xFilial("P62") + cNova))
			Exit
		EndIf
		ConfirmSX8()
	EndDo
	RestArea(aArea)
Return cNova

//As 8 tabelas do gerador, com o nome do SX2
Static Function fListTab()
	Local aTab := fTabsEIC()
	Local nI   := 0

	aTabelas := {}
	SX2->(DbSetOrder(1))
	For nI := 1 To Len(aTab)
		If SX2->(MsSeek(aTab[nI]))
			aAdd(aTabelas, {aTab[nI], AllTrim(X2Nome())})
		EndIf
	Next nI
Return Nil

Static Function fTabsEIC()
Return {"SW6", "SW9", "SWA", "SWB", "SE2", "SA2", "P57", "P58"}

//Campos da tabela (SX3 reais, como no ZCRFORM)
Static Function fAttCamp(cTabela, cFiltro)
	Local cAli := GetNextAlias()
	Local cQry := ""

	Default cFiltro := ""

	cQry := " SELECT SX3.X3_ARQUIVO AS TABELA, SX3.X3_CAMPO AS CAMPO, SX3.X3_TITULO AS TITULO, "
	cQry += " SX3.X3_DESCRIC AS DESCRICAO, SX3.X3_TIPO AS TIPO, SX3.X3_TAMANHO AS TAMANHO "
	cQry += " FROM " + RetSqlName("SX3") + " SX3 "
	cQry += " WHERE SX3.D_E_L_E_T_ = ' ' AND SX3.X3_CONTEXT <> 'V' AND SX3.X3_ARQUIVO = '" + cTabela + "' "
	cQry += cFiltro
	cQry += " ORDER BY SX3.X3_ORDEM "
	TCQUERY cQry NEW ALIAS (cAli)

	aCampos := {}
	While (cAli)->(!EoF())
		aAdd(aCampos, {.T., (cAli)->TABELA, AllTrim((cAli)->CAMPO), AllTrim((cAli)->TITULO), AllTrim((cAli)->DESCRICAO), (cAli)->TIPO, (cAli)->TAMANHO})
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())
	If Empty(aCampos)
		aAdd(aCampos, {.F., "", "", "", "", "", 0})
	EndIf
	fRefCpo(aCampos)
Return Nil

Static Function fRefCpo(aLista)
	oLbxCpo:SetArray(aLista)
	oLbxCpo:bLine := {|| {IIf(aCampos[oLbxCpo:nAt, 1], oOK, oNO), aCampos[oLbxCpo:nAt, 2], aCampos[oLbxCpo:nAt, 3], ;
		aCampos[oLbxCpo:nAt, 4], aCampos[oLbxCpo:nAt, 5], aCampos[oLbxCpo:nAt, 6], aCampos[oLbxCpo:nAt, 7]}}
	oLbxCpo:Refresh()
Return Nil

//Pesquisa entre os campos da tabela escolhida
Static Function fPesquisa()
	Local cTab  := aCampos[1, 2]
	Local cTxt  := AllTrim(cPesq)
	Local cFilt := ""

	If Empty(cTab)
		MsgInfo("Escolha primeiro a tabela (duplo clique na lista de tabelas).", _TITROT)
		Return Nil
	EndIf
	If !Empty(cTxt)
		cTxt := StrTran(cTxt, "'", "")
		If cTpPesq == "Campo"
			cFilt := " AND SX3.X3_CAMPO LIKE '%" + Upper(cTxt) + "%' "
		ElseIf cTpPesq == "Titulo"
			cFilt := " AND UPPER(SX3.X3_TITULO) LIKE '%" + Upper(cTxt) + "%' "
		Else
			cFilt := " AND UPPER(SX3.X3_DESCRIC) LIKE '%" + Upper(cTxt) + "%' "
		EndIf
	EndIf
	fAttCamp(cTab, cFilt)
Return Nil

//Inclui o campo escolhido no layout
Static Function fAddCampo(nLin)
	Local cTab := aCampos[nLin, 2]
	Local cCpo := aCampos[nLin, 3]
	Local nPos := 0

	If Empty(cCpo)
		MsgInfo("Lista Vazia.", _TITROT)
		Return Nil
	EndIf
	If Empty(aLayout[1, 3])
		aLayout := {}
	EndIf
	nPos := aScan(aLayout, {|x| AllTrim(x[3]) == AllTrim(cCpo)})
	If nPos > 0
		MsgInfo("Campo já inserido no layout." + _ENTER + _ENTER + " - Posicao: " + aLayout[nPos, 1], _TITROT)
		Return Nil
	EndIf
	aAdd(aLayout, fLinVazia())
	nPos := Len(aLayout)
	aLayout[nPos, 2] := cTab
	aLayout[nPos, 3] := cCpo
	aLayout[nPos, 4] := aCampos[nLin, 4]
	fRenumera()
	fRefLay()
	oLbxLay:nAt := nPos
	fAtuLig()
Return Nil

//Exc.Linha (.F.) ou Exc.Todos (.T.)
Static Function fRemove(lTodos)
	If lTodos
		aLayout := {fLinVazia()}
	ElseIf !Empty(aLayout[1, 3])
		aDel(aLayout, oLbxLay:nAt)
		aSize(aLayout, Len(aLayout) - 1)
		If Empty(aLayout)
			aLayout := {fLinVazia()}
		EndIf
	EndIf
	fRenumera()
	fRefLay()
	fAtuLig()
Return Nil

//Sobe (-1) ou desce (1) a coluna posicionada
Static Function fMove(nDir)
	Local nAt  := oLbxLay:nAt
	Local nDes := nAt + nDir
	Local aTmp := {}

	If Empty(aLayout[1, 3]) .Or. nDes < 1 .Or. nDes > Len(aLayout)
		Return Nil
	EndIf
	aTmp := aLayout[nAt]
	aLayout[nAt]  := aLayout[nDes]
	aLayout[nDes] := aTmp
	fRenumera()
	fRefLay()
	oLbxLay:nAt := nDes
	oLbxLay:Refresh()
	fAtuLig()
Return Nil

Static Function fRenumera()
	Local nI := 0
	For nI := 1 To Len(aLayout)
		aLayout[nI, 1] := IIf(Empty(aLayout[nI, 3]), "", StrZero(nI - 1, 3))
	Next nI
Return Nil

Static Function fSimNao(cVal)
Return IIf(cVal == "1", "Sim", "")

Static Function fRefLay()
	oLbxLay:SetArray(aLayout)
	oLbxLay:bLine := {|| {aLayout[oLbxLay:nAt, 1], aLayout[oLbxLay:nAt, 2], aLayout[oLbxLay:nAt, 3], aLayout[oLbxLay:nAt, 4], ;
		IIf(Empty(aLayout[oLbxLay:nAt, 3]), "", IIf(aLayout[oLbxLay:nAt, 5] == "2", "Não", "Sim")), aLayout[oLbxLay:nAt, 6], ;
		fSimNao(aLayout[oLbxLay:nAt, 7]), fSimNao(aLayout[oLbxLay:nAt, 8]), fSimNao(aLayout[oLbxLay:nAt, 9])}}
	oLbxLay:Refresh()
Return Nil

//Atualiza o texto da ligacao das tabelas (rodape da lista do layout)
Static Function fAtuLig()
	Local aRet := {}

	If Empty(aLayout[1, 3])
		cLigTxt := "Ligação: inclua os campos; a tabela do 1º campo é a principal."
	Else
		aRet := U_F0124712(fTabsLay(aLayout, .F.))
		cLigTxt := IIf(aRet[1], "Ligação: " + aRet[3], "Sem ligação: " + aRet[2])
		//Chamado 001016: campos da ligação que ainda faltam no layout
		If aRet[1]
			aRet := U_F0124714(aLayout)
			If !aRet[1]
				cLigTxt += "  |  Faltam os campos da ligação: " + fJunta(aRet[4])
			EndIf
		EndIf
	EndIf
	If ValType(oSayLig) == "O"
		oSayLig:SetText(cLigTxt)
		oSayLig:Refresh()
	EndIf
Return Nil

//Tabelas do layout na ordem dos itens (a primeira e a principal)
Static Function fTabsLay(aLay, lSoExibe)
	Local aRet := {}
	Local nI   := 0
	For nI := 1 To Len(aLay)
		If !Empty(aLay[nI, 2]) .And. aScan(aRet, aLay[nI, 2]) == 0 .And. (!lSoExibe .Or. aLay[nI, 5] <> "2")
			aAdd(aRet, aLay[nI, 2])
		EndIf
	Next nI
Return aRet

//Propriedades da coluna: titulo, exibe, ordem, quebra, filtro e total
Static Function fEdita(nLin)
	Local oDlgE  := Nil
	Local aSN    := {"1=Sim", "2=Não"}
	Local cCampo := ""
	Local cTipo  := ""
	Local cTit   := ""
	Local cExibe := ""
	Local cOrdem := ""
	Local cQuebr := ""
	Local cFiltr := ""
	Local cTotal := ""
	Local lOk    := .F.

	If Empty(aLayout[1, 3]) .Or. nLin < 1 .Or. nLin > Len(aLayout)
		Return Nil
	EndIf
	cCampo := aLayout[nLin, 3]
	cTipo  := GetSX3Cache(cCampo, "X3_TIPO")
	cTit   := PadR(aLayout[nLin, 4], TamSX3("P62_TITULO")[1])
	cExibe := aLayout[nLin, 5]
	cOrdem := PadR(aLayout[nLin, 6], 2)
	cQuebr := aLayout[nLin, 7]
	cFiltr := aLayout[nLin, 8]
	cTotal := aLayout[nLin, 9]

	DEFINE MSDIALOG oDlgE FROM 0, 0 TO 330, 420 TITLE "Coluna " + aLayout[nLin, 1] + " - " + aLayout[nLin, 2] + " " + cCampo PIXEL
	@ 010, 010 SAY "Título da coluna" SIZE 080, 010 OF oDlgE PIXEL
	@ 020, 010 MSGET cTit SIZE 190, 011 OF oDlgE PIXEL
	@ 040, 010 SAY "Exibe no relatório" SIZE 080, 010 OF oDlgE PIXEL
	@ 050, 010 MSCOMBOBOX cExibe ITEMS aSN SIZE 060, 011 OF oDlgE PIXEL
	@ 040, 110 SAY "Ordem (1, 2, 3...; vazio = não ordena)" SIZE 100, 010 OF oDlgE PIXEL
	@ 050, 110 MSGET cOrdem SIZE 030, 011 OF oDlgE PIXEL PICTURE "99"
	@ 070, 010 SAY "Quebra (total por grupo)" SIZE 090, 010 OF oDlgE PIXEL
	@ 080, 010 MSCOMBOBOX cQuebr ITEMS aSN SIZE 060, 011 OF oDlgE PIXEL WHEN cTipo <> "M"
	@ 070, 110 SAY "Filtro (de / até na execução)" SIZE 100, 010 OF oDlgE PIXEL
	@ 080, 110 MSCOMBOBOX cFiltr ITEMS aSN SIZE 060, 011 OF oDlgE PIXEL WHEN cTipo <> "M"
	@ 100, 010 SAY "Total (soma na quebra e no total geral)" SIZE 150, 010 OF oDlgE PIXEL
	@ 110, 010 MSCOMBOBOX cTotal ITEMS aSN SIZE 060, 011 OF oDlgE PIXEL WHEN cTipo == "N"
	@ 128, 010 SAY "Campo " + cCampo + " tipo " + cTipo + IIf(cTipo == "N", "", " (Total só para campo numérico)") SIZE 190, 010 OF oDlgE PIXEL
	TButton():New(145, 110, "Confirmar", oDlgE, {|| lOk := .T., oDlgE:End()}, 045, 013, , , , .T.)
	TButton():New(145, 160, "Cancelar", oDlgE, {|| oDlgE:End()}, 045, 013, , , , .T.)
	ACTIVATE MSDIALOG oDlgE CENTERED

	If lOk
		aLayout[nLin, 4] := AllTrim(cTit)
		aLayout[nLin, 5] := Left(cExibe, 1)
		aLayout[nLin, 6] := IIf(Val(cOrdem) > 0, cValToChar(Val(cOrdem)), "")
		aLayout[nLin, 7] := IIf(cTipo == "M", "2", Left(cQuebr, 1))
		aLayout[nLin, 8] := IIf(cTipo == "M", "2", Left(cFiltr, 1))
		aLayout[nLin, 9] := IIf(cTipo == "N", Left(cTotal, 1), "2")
		fRefLay()
		oLbxLay:nAt := nLin
		oLbxLay:Refresh()
	EndIf
Return Nil

//Confere o layout antes de gravar
Static Function fValida()
	Local aLig := {}
	Local nI   := 0
	Local nExi := 0

	If Empty(AllTrim(cDescri))
		MsgInfo("Descrição Vazia.", _TITROT)
		Return .F.
	EndIf
	If Empty(aLayout[1, 3])
		MsgInfo("Listagem de Campos Layout Vazia.", _TITROT)
		Return .F.
	EndIf
	For nI := 1 To Len(aLayout)
		If aLayout[nI, 5] <> "2"
			nExi++
		EndIf
		If Empty(aLayout[nI, 4])
			aLayout[nI, 4] := AllTrim(GetSX3Cache(aLayout[nI, 3], "X3_TITULO"))
		EndIf
	Next nI
	If nExi == 0
		MsgInfo("Marque ao menos um campo com Exibe = Sim.", _TITROT)
		Return .F.
	EndIf
	aLig := U_F0124712(fTabsLay(aLayout, .F.))
	If !aLig[1]
		Help(, , "F0124710", , aLig[2], 1, 0, , , , , , {"Retire os campos dessa(s) tabela(s) ou comece o layout por um campo de outra tabela. As 8 tabelas do gerador (SW6, SW9, SWA, SWB, SE2, SA2, P57 e P58) sempre se ligam entre si."})
		Return .F.
	EndIf
	//Chamado 001016: os campos que ligam as tabelas têm de estar no layout
	aLig := U_F0124714(aLayout)
	If !aLig[1]
		If MsgYesNo(aLig[2] + _ENTER + _ENTER + "Deseja incluir esses campos no fim do layout agora? Depois confira e clique em Salvar.", ;
			_TITROT + " - layout não gravado")
			fIncLig(aLig[4])
		EndIf
		Return .F.
	EndIf
Return .T.

//Chamado 001016: inclui no fim do layout os campos da ligação que faltam (Exibe = Sim, título do SX3)
Static Function fIncLig(aFalta)
	Local nI   := 0
	Local nPos := 0

	For nI := 1 To Len(aFalta)
		If aScan(aLayout, {|x| AllTrim(x[3]) == aFalta[nI, 2]}) == 0
			aAdd(aLayout, fLinVazia())
			nPos := Len(aLayout)
			aLayout[nPos, 2] := aFalta[nI, 1]
			aLayout[nPos, 3] := aFalta[nI, 2]
			aLayout[nPos, 4] := AllTrim(GetSX3Cache(aFalta[nI, 2], "X3_TITULO"))
		EndIf
	Next nI
	fRenumera()
	fRefLay()
	oLbxLay:nAt := Len(aLayout)
	oLbxLay:Refresh()
	fAtuLig()
Return Nil

//Botao Salvar / Excluir
Static Function fSalva(nOpcao)
	Local nI := 0

	If nOpcao == 1
		oDlgEI:End()
		Return Nil
	EndIf
	If nOpcao == 4
		If MsgYesNo("Confirma a Exclusao do Registro?", _TITROT)
			fApaga(P62->P62_FILIAL, cCod)
			lSalvou := .T.
			MsgInfo("Registro Deletado com Sucesso.", _TITROT)
			oDlgEI:End()
		EndIf
		Return Nil
	EndIf
	If !fValida()
		Return Nil
	EndIf

	Begin Transaction
		If nOpcao == 3
			fApaga(P62->P62_FILIAL, cCod)
		EndIf
		For nI := 1 To Len(aLayout)
			RecLock("P62", .T.)
			P62->P62_FILIAL := xFilial("P62")
			P62->P62_COD    := cCod
			P62->P62_DESCR  := AllTrim(cDescri)
			P62->P62_ITEM   := StrZero(nI - 1, 3)
			P62->P62_TABELA := aLayout[nI, 2]
			P62->P62_CAMPO  := aLayout[nI, 3]
			P62->P62_TITULO := aLayout[nI, 4]
			P62->P62_EXIBE  := aLayout[nI, 5]
			P62->P62_ORDENA := aLayout[nI, 6]
			P62->P62_QUEBRA := aLayout[nI, 7]
			P62->P62_FILTRO := aLayout[nI, 8]
			P62->P62_TOTAL  := aLayout[nI, 9]
			P62->P62_USER   := cUser
			P62->P62_DATA   := dDtInc
			P62->(MsUnlock())
		Next nI
	End Transaction
	If nOpcao == 2
		ConfirmSX8()
	EndIf
	lSalvou := .T.
	MsgInfo(IIf(nOpcao == 2, "Registro Incluido com Sucesso.", "Registro Alterado com Sucesso."), _TITROT)
	oDlgEI:End()
Return Nil

Static Function fApaga(cFilP62, cCodP62)
	P62->(DbSetOrder(1))
	P62->(DbSeek(cFilP62 + cCodP62))
	While P62->(!EoF()) .And. P62->(P62_FILIAL + P62_COD) == cFilP62 + cCodP62
		RecLock("P62", .F.)
		P62->(DbDelete())
		P62->(MsUnlock())
		P62->(DbSkip())
	EndDo
Return Nil

/*/{Protheus.doc} F0124712
Monta o caminho de ligação entre as tabelas do layout pela matriz de relacionamentos.
A primeira tabela é a principal; busca em largura na ordem da matriz; a SA2 (cadastro) não serve de ponte.
@type User Function
@param aTabs, array, tabelas do layout (a primeira é a principal)
@return array, {lOk, cMensagem, cTextoLigacao, aOrdem}; aOrdem = {{tabela, tabela pai, nº da ligação}, ...}
/*/
User Function F0124712(aTabs)
	Local aMat := fMatriz()
	Local aVis := {}
	Local aPai := {}
	Local aAre := {}
	Local aUsa := {}
	Local aOrd := {}
	Local cRai := ""
	Local cT   := ""
	Local cO   := ""
	Local cTxt := ""
	Local cSem := ""
	Local nI   := 0
	Local nA   := 0
	Local nP   := 0

	If Empty(aTabs)
		Return {.F., "Layout sem campos.", "", {}}
	EndIf
	cRai := aTabs[1]
	aAdd(aVis, cRai)
	aAdd(aPai, "")
	aAdd(aAre, 0)
	nI := 1
	While nI <= Len(aVis)
		cT := aVis[nI]
		If cT <> "SA2" .Or. nI == 1
			For nA := 1 To Len(aMat)
				cO := IIf(aMat[nA, 1] == cT, aMat[nA, 2], IIf(aMat[nA, 2] == cT, aMat[nA, 1], ""))
				If !Empty(cO) .And. aScan(aVis, cO) == 0
					aAdd(aVis, cO)
					aAdd(aPai, cT)
					aAdd(aAre, nA)
				EndIf
			Next nA
		EndIf
		nI++
	EndDo

	//SA2 (cadastro) liga de preferência numa tabela do próprio layout (a primeira, na ordem dos campos, que tenha
	//ligação direta com ela); vai para o fim da busca, pois não serve de ponte para ninguém
	nP := aScan(aVis, "SA2")
	If nP > 1 .And. aScan(aTabs, "SA2") > 0
		For nI := 1 To Len(aTabs)
			nA := aScan(aMat, {|x| (x[1] == "SA2" .And. x[2] == aTabs[nI]) .Or. (x[2] == "SA2" .And. x[1] == aTabs[nI])})
			If aTabs[nI] <> "SA2" .And. nA > 0
				aDel(aVis, nP)
				aDel(aPai, nP)
				aDel(aAre, nP)
				aVis[Len(aVis)] := "SA2"
				aPai[Len(aPai)] := aTabs[nI]
				aAre[Len(aAre)] := nA
				Exit
			EndIf
		Next nI
	EndIf

	//tabelas usadas: as do layout e as pontes do caminho de cada uma ate a principal
	For nI := 1 To Len(aTabs)
		nP := aScan(aVis, aTabs[nI])
		If nP == 0
			cSem += IIf(Empty(cSem), "", ", ") + aTabs[nI]
			Loop
		EndIf
		While nP > 0
			If aScan(aUsa, aVis[nP]) == 0
				aAdd(aUsa, aVis[nP])
			EndIf
			nP := IIf(Empty(aPai[nP]), 0, aScan(aVis, aPai[nP]))
		EndDo
	Next nI
	If !Empty(cSem)
		Return {.F., "A(s) tabela(s) " + cSem + " não se liga(m) a " + cRai + " (tabela do 1º campo, a principal do layout) pela matriz de relacionamentos do gerador EIC.", "", {}}
	EndIf

	//ordem da busca (o pai sempre antes do filho)
	For nI := 1 To Len(aVis)
		If aScan(aUsa, aVis[nI]) > 0
			aAdd(aOrd, {aVis[nI], aPai[nI], aAre[nI]})
			cTxt += IIf(Empty(cTxt), "", "  |  ") + IIf(Empty(aPai[nI]), aVis[nI] + " (principal)", aPai[nI] + " -> " + aVis[nI]) + ;
				IIf(aScan(aTabs, aVis[nI]) == 0, " (ponte)", "")
		EndIf
	Next nI
Return {.T., "", cTxt, aOrd}

/*/{Protheus.doc} F0124714
Chamado 001016: confere se os campos que ligam as tabelas estão no layout. Para cada tabela que entra no caminho de
F0124712 (inclusive as pontes), os campos da ligação do lado da tabela que a traz (a que já está ligada à principal)
têm de estar no layout, com Exibe Sim ou Não. Ligação pelo número do registro (R_E_C_N_O_) não tem campo e não é
cobrada. Tudo sai de fMatriz(): ligação nova na matriz entra na conferência sem mudar esta função.
Exemplo: WB_HAWB/E2_NUM/E2_VENCREA (SWB principal, SE2 entra por SWB) -> faltam WB_PREFIXO, WB_NUMDUP, WB_PARCELA,
WB_TIPOTIT, WB_FORN e WB_LOJA.
@type User Function
@param aLay, array, linhas do layout {item, tabela, campo, ...} (como aLayout da tela ou fLeLayout)
@return array, {lOk, cMensagem, aLigacoes, aFalta}; aLigacoes = {{tabela que traz, tabela que entra, {campos que faltam}}};
        aFalta = {{tabela, campo}, ...} sem repetição, na ordem da ligação
/*/
User Function F0124714(aLay)
	Local aTabs := fTabsLay(aLay, .F.)
	Local aLig  := {}
	Local aMat  := fMatriz()
	Local aCpos := {}
	Local aLigs := {}
	Local aFalt := {}
	Local aAre  := {}
	Local aUma  := {}
	Local cMsg  := ""
	Local cPai  := ""
	Local cCP   := ""
	Local cCF   := ""
	Local nI    := 0
	Local nJ    := 0

	If Empty(aTabs)
		Return {.F., "Layout sem campos.", {}, {}}
	EndIf
	aLig := U_F0124712(aTabs)
	If !aLig[1]
		Return {.F., aLig[2], {}, {}}
	EndIf
	For nI := 1 To Len(aLay)
		If !Empty(aLay[nI, 3])
			aAdd(aCpos, AllTrim(aLay[nI, 3]))
		EndIf
	Next nI

	For nI := 2 To Len(aLig[4])
		cPai := aLig[4][nI, 2]
		aAre := aMat[aLig[4][nI, 3]]
		aUma := {}
		For nJ := 1 To Len(aAre[3])
			cCP := IIf(aAre[1] == cPai, aAre[3][nJ, 1], aAre[3][nJ, 2])
			cCF := IIf(aAre[1] == cPai, aAre[3][nJ, 2], aAre[3][nJ, 1])
			If cCP == "R_E_C_N_O_" .Or. cCF == "R_E_C_N_O_"
				Loop
			EndIf
			If aScan(aCpos, cCP) == 0
				aAdd(aUma, cCP)
				If aScan(aFalt, {|x| x[2] == cCP}) == 0
					aAdd(aFalt, {cPai, cCP})
				EndIf
			EndIf
		Next nJ
		If !Empty(aUma)
			aAdd(aLigs, {cPai, aLig[4][nI, 1], aUma})
		EndIf
	Next nI
	If Empty(aFalt)
		Return {.T., "", {}, {}}
	EndIf

	cMsg := "Os campos do layout não estão relacionados: falta(m) o(s) campo(s) que liga(m) as tabelas." + _ENTER
	For nI := 1 To Len(aLigs)
		cMsg += _ENTER + "- " + aLigs[nI, 1] + IIf(aScan(aTabs, aLigs[nI, 1]) == 0, " (ponte)", "") + " x " + aLigs[nI, 2] + ;
			IIf(aScan(aTabs, aLigs[nI, 2]) == 0, " (ponte)", "") + ": " + fJunta(aLigs[nI, 3])
	Next nI
	cMsg += _ENTER + _ENTER + "Inclua no layout: " + fJunta(aFalt)
Return {.F., cMsg, aLigs, aFalt}

//Lista de campos separada por vírgula (aceita {campo, ...} ou {{tabela, campo}, ...})
Static Function fJunta(aLis)
	Local cRet := ""
	Local nI   := 0
	For nI := 1 To Len(aLis)
		cRet += IIf(nI == 1, "", ", ") + IIf(ValType(aLis[nI]) == "A", aLis[nI, 2], aLis[nI])
	Next nI
Return cRet

/*
Matriz de relacionamentos (e-mail do Alexandre Caetano de 19/11/2026), com os campos conferidos no dicionário:
WB_TITULO/WB_TIPO -> WB_NUMDUP/WB_TIPOTIT; W9_FORNECE/W9_LOJA -> W9_FORN/W9_FORLOJ; W9_PARCINV não existe (SW9 x SWB
pela chave do SX9 + loja); SWA não tem invoice/fornecedor (SWA x SWB por HAWB+PO_DI, como o SX9); SW9 x SE2, SWA x SA2 e
SWA x SW9 sem campos: fora; P57_ID -> P57_ID_LC; SWB x P58 por P58_RECSWB; SA2 x SW6 desligada (_FORN_SW6: W6_FORN não é
preenchido; fornecedor do processo pela invoice, proposta de 19/11/2026, aguardando o Alexandre).
{tabela 1, tabela 2, {{campo da 1, campo da 2}, ...}} - "R_E_C_N_O_" = recno da tabela.
*/
Static Function fMatriz()
	Local aM := {}
	aAdd(aM, {"SA2", "SE2", {{"A2_COD", "E2_FORNECE"}, {"A2_LOJA", "E2_LOJA"}}})
	//SA2 x SW6 (W6_FORN + W6_LOJA): desligada por _FORN_SW6 (W6_FORN vazio em todos os 14.280 processos do DESENV em
	//19/11/2026); o fornecedor do processo vem das invoices (SW9) ou das parcelas (SWB)
	If _FORN_SW6
		aAdd(aM, {"SA2", "SW6", {{"A2_COD", "W6_FORN"}, {"A2_LOJA", "W6_LOJA"}}})
	EndIf
	aAdd(aM, {"SA2", "SW9", {{"A2_COD", "W9_FORN"}, {"A2_LOJA", "W9_FORLOJ"}}})
	aAdd(aM, {"SA2", "SWB", {{"A2_COD", "WB_FORN"}, {"A2_LOJA", "WB_LOJA"}}})
	aAdd(aM, {"SE2", "SWB", {{"E2_PREFIXO", "WB_PREFIXO"}, {"E2_NUM", "WB_NUMDUP"}, {"E2_PARCELA", "WB_PARCELA"}, ;
		{"E2_TIPO", "WB_TIPOTIT"}, {"E2_FORNECE", "WB_FORN"}, {"E2_LOJA", "WB_LOJA"}}})
	aAdd(aM, {"SW6", "SW9", {{"W6_HAWB", "W9_HAWB"}}})
	aAdd(aM, {"SW6", "SWA", {{"W6_HAWB", "WA_HAWB"}}})
	aAdd(aM, {"SW6", "SWB", {{"W6_HAWB", "WB_HAWB"}}})
	aAdd(aM, {"SW9", "SWB", {{"W9_HAWB", "WB_HAWB"}, {"W9_INVOICE", "WB_INVOICE"}, {"W9_FORN", "WB_FORN"}, {"W9_FORLOJ", "WB_LOJA"}}})
	aAdd(aM, {"SWA", "SWB", {{"WA_HAWB", "WB_HAWB"}, {"WA_PO_DI", "WB_PO_DI"}}})
	aAdd(aM, {"SWA", "P58", {{"WA_HAWB", "P58_HAWB"}, {"WA_PO_DI", "P58_PO_DI"}}})
	aAdd(aM, {"SWB", "P58", {{"R_E_C_N_O_", "P58_RECSWB"}}})
	aAdd(aM, {"P57", "P58", {{"P57_ID_LC", "P58_ID_LC"}}})
Return aM

//Campo filial da tabela
Static Function fCpoFil(cTab)
Return IIf(Left(cTab, 1) == "S", SubStr(cTab, 2, 2), cTab) + "_FILIAL"

//Condicao de ligacao entre duas tabelas da matriz (cT = a que entra no JOIN)
Static Function fCondLig(aAre, cT)
	Local cRet := ""
	Local cU   := IIf(aAre[1] == cT, aAre[2], aAre[1])
	Local nI   := 0
	Local cCT  := ""
	Local cCU  := ""

	For nI := 1 To Len(aAre[3])
		cCT := IIf(aAre[1] == cT, aAre[3][nI, 1], aAre[3][nI, 2])
		cCU := IIf(aAre[1] == cT, aAre[3][nI, 2], aAre[3][nI, 1])
		cRet += " AND " + cT + "." + cCT + " = " + cU + "." + cCU
	Next nI
	cRet += fCondFil(cT, cU)
Return cRet

//Filial entre as duas tabelas: compartilhada = xFilial; exclusivas = parte comum da filial
Static Function fCondFil(cT, cU)
	Local cXT := xFilial(cT)
	Local cXU := xFilial(cU)
	Local nT  := Len(AllTrim(cXT))
	Local nU  := Len(AllTrim(cXU))
	Local nN  := Min(nT, nU)

	If nT == 0
		Return " AND " + cT + "." + fCpoFil(cT) + " = '" + cXT + "'"
	EndIf
	If nN == 0
		Return ""
	EndIf
Return " AND SUBSTR(" + cT + "." + fCpoFil(cT) + ", 1, " + cValToChar(nN) + ") = SUBSTR(" + cU + "." + fCpoFil(cU) + ", 1, " + cValToChar(nN) + ")"

//Filiais escolhidas, na filial de cada tabela
Static Function fCondSel(cT, aFils)
	Local cLis := ""
	Local cF   := ""
	Local nI   := 0

	If Empty(AllTrim(xFilial(cT))) .Or. Empty(aFils)
		Return ""
	EndIf
	For nI := 1 To Len(aFils)
		cF := "'" + FWxFilial(cT, aFils[nI]) + "'"
		If !(cF $ cLis)
			cLis += IIf(Empty(cLis), "", ",") + cF
		EndIf
	Next nI
Return " AND " + cT + "." + fCpoFil(cT) + " IN (" + cLis + ")"

//FROM + LEFT JOINs pelo caminho; filiais escolhidas no ON (LEFT JOIN) e no WHERE (principal)
Static Function fFromJoin(aOrd, aFils, cWhere)
	Local aMat := fMatriz()
	Local cRet := ""
	Local cT   := ""
	Local cU   := ""
	Local nI   := 0
	Local nJ   := 0
	Local nA   := 0

	cRet := " FROM " + RetSqlName(aOrd[1, 1]) + " " + aOrd[1, 1]
	cWhere := " WHERE " + aOrd[1, 1] + ".D_E_L_E_T_ = ' ' " + fCondSel(aOrd[1, 1], aFils)
	For nI := 2 To Len(aOrd)
		cT := aOrd[nI, 1]
		cRet += " LEFT JOIN " + RetSqlName(cT) + " " + cT + " ON " + cT + ".D_E_L_E_T_ = ' ' "
		cRet += fCondLig(aMat[aOrd[nI, 3]], cT)
		//as outras ligacoes com tabelas ja na consulta (menos a SA2, que entra por uma ligacao so)
		If cT <> "SA2"
			For nJ := 1 To nI - 1
				cU := aOrd[nJ, 1]
				If cU == aOrd[nI, 2] .Or. cU == "SA2"
					Loop
				EndIf
				For nA := 1 To Len(aMat)
					If (aMat[nA, 1] == cT .And. aMat[nA, 2] == cU) .Or. (aMat[nA, 2] == cT .And. aMat[nA, 1] == cU)
						cRet += fCondLig(aMat[nA], cT)
					EndIf
				Next nA
			Next nJ
		EndIf
		cRet += fCondSel(cT, aFils)
	Next nI
Return cRet

/*/{Protheus.doc} F0124713
Executa o layout: filtros escolhidos no layout, consulta montada pela matriz, quebras, totais, prévia e Excel.
@type User Function
@param cFilP62, character, filial do layout
@param cCodP62, character, código do layout
@param aAuto, array, opcional (execução sem tela): {aRespostas dos filtros (de/até na ordem dos campos), aFiliais, cArquivo xlsx no servidor}
@return array, {aCabec, aLinhas, aTipos, cConsulta}
/*/
User Function F0124713(cFilP62, cCodP62, aAuto)
	Local aLay   := fLeLayout(cFilP62, cCodP62)
	Local aLig   := {}
	Local aFil   := {}
	Local aFils  := {}
	Local aRet   := {{}, {}, {}, ""}
	Local cDesc  := ""
	Local lAuto  := ValType(aAuto) == "A"

	If Empty(aLay)
		MsgAlert("Não é possível exportar os dados deste Layout.")
		Return aRet
	EndIf
	cDesc := AllTrim(Posicione("P62", 1, cFilP62 + cCodP62, "P62_DESCR"))
	aLig  := U_F0124712(fTabsLay(aLay, .F.))
	If !aLig[1]
		Help(, , "F0124710", , aLig[2], 1, 0, , , , , , {"Altere o layout: retire os campos da tabela sem ligação."})
		Return aRet
	EndIf

	If lAuto
		aFil  := aAuto[1]
		aFils := aAuto[2]
	Else
		If !fFiltros(aLay, cCodP62, @aFil, @aFils)
			Return aRet
		EndIf
	EndIf
	If lAuto
		aRet := fMonta(aLay, aLig, aFil, aFils, cCodP62, cDesc, aAuto[3])
	Else
		FWMsgRun(, {|| aRet := fMonta(aLay, aLig, aFil, aFils, cCodP62, cDesc, "")}, _TITROT, "Buscando Dados do Relatorio...")
	EndIf
Return aRet

//Tela de filtros: filiais e "de / ate" dos campos marcados como Filtro
Static Function fFiltros(aLay, cCodP62, aFil, aFils)
	Local aPerg := {}
	Local aResp := {}
	Local cCpo  := ""
	Local cTip  := ""
	Local nTam  := 0
	Local nI    := 0
	Local nP    := 0
	Local aSel  := {}

	aAdd(aPerg, {2, "Filiais", "1", {"1=Filial atual", "2=Selecionar"}, 060, "", .T.})
	For nI := 1 To Len(aLay)
		If aLay[nI, 8] <> "1"
			Loop
		EndIf
		cCpo := aLay[nI, 3]
		cTip := GetSX3Cache(cCpo, "X3_TIPO")
		nTam := GetSX3Cache(cCpo, "X3_TAMANHO")
		If cTip == "D"
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " de" , CToD(""), "", "", "", "", 050, .F.})
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " até", CToD(""), "", "", "", "", 050, .F.})
		ElseIf cTip == "N"
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " de" , 0, AllTrim(GetSX3Cache(cCpo, "X3_PICTURE")), "", "", "", 070, .F.})
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " até", 0, AllTrim(GetSX3Cache(cCpo, "X3_PICTURE")), "", "", "", 070, .F.})
		Else
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " de" , Space(nTam), "@!", "", AllTrim(GetSX3Cache(cCpo, "X3_F3")), "", Min(4 * nTam + 20, 120), .F.})
			aAdd(aPerg, {1, Left(aLay[nI, 4], 20) + " até", Replicate("Z", nTam), "@!", "", AllTrim(GetSX3Cache(cCpo, "X3_F3")), "", Min(4 * nTam + 20, 120), .F.})
		EndIf
	Next nI

	If !ParamBox(aPerg, _TITROT + " - Filtros", @aResp, , , .T., , , , "ZEI" + cCodP62, .T., .T.)
		Return .F.
	EndIf
	aFil := {}
	For nP := 2 To Len(aResp)
		aAdd(aFil, aResp[nP])
	Next nP
	aFils := {}
	If (ValType(aResp[1]) == "C" .And. Left(aResp[1], 1) == "2") .Or. (ValType(aResp[1]) == "N" .And. aResp[1] == 2)
		aSel := FWListBranches(.F., .T., .T., {"FLAG", "SM0_CODFIL"})
		For nI := 1 To Len(aSel)
			aAdd(aFils, aSel[nI][2])
		Next nI
		If Empty(aFils)
			MsgInfo("Nenhuma filial selecionada.", _TITROT)
			Return .F.
		EndIf
	Else
		aAdd(aFils, cFilAnt)
	EndIf
Return .T.

//Condicoes dos filtros (pares de/ate na ordem dos campos com Filtro = Sim)
Static Function fCondFlt(aLay, aFil)
	Local cRet := ""
	Local cCpo := ""
	Local cExp := ""
	Local cTip := ""
	Local xDe  := Nil
	Local xAte := Nil
	Local nI   := 0
	Local nP   := 0

	For nI := 1 To Len(aLay)
		If aLay[nI, 8] <> "1"
			Loop
		EndIf
		nP++
		If 2 * nP > Len(aFil)
			Exit
		EndIf
		xDe  := aFil[2 * nP - 1]
		xAte := aFil[2 * nP]
		cCpo := aLay[nI, 3]
		cExp := aLay[nI, 2] + "." + cCpo
		cTip := GetSX3Cache(cCpo, "X3_TIPO")
		If cTip == "D"
			If !Empty(xDe)
				cRet += " AND " + cExp + " >= '" + DToS(xDe) + "'"
			EndIf
			If !Empty(xAte)
				cRet += " AND " + cExp + " <= '" + DToS(xAte) + "' AND " + cExp + " <> ' '"
			EndIf
		ElseIf cTip == "N"
			If xDe <> 0 .Or. xAte <> 0
				cRet += " AND " + cExp + " BETWEEN " + cValToChar(xDe) + " AND " + cValToChar(xAte)
			EndIf
		Else
			xDe  := StrTran(AllTrim(xDe), "'", "")
			xAte := StrTran(AllTrim(xAte), "'", "")
			If !Empty(xDe)
				cRet += " AND " + cExp + " >= '" + xDe + "'"
			EndIf
			If !Empty(xAte) .And. !(xAte == Replicate("Z", Len(xAte)))
				cRet += " AND " + cExp + " <= '" + xAte + "'"
			EndIf
		EndIf
	Next nI
Return cRet

//Monta a consulta, le os dados, insere quebras e totais; mostra a previa ou grava o xlsx (execucao sem tela)
Static Function fMonta(aLay, aLig, aFil, aFils, cCodP62, cDesc, cArqAut)
	Local aOrd   := aLig[4]
	Local aCol   := {}
	Local aCab   := {}
	Local aLin   := {}
	Local aTip   := {}
	Local aOrdBy := {}
	Local aQbr   := {}
	Local aMemo  := {}
	Local aTMemo := {}
	Local aTot   := {}
	Local aSub   := {}
	Local aAreas := {}
	Local aReg   := {}
	Local cSel   := ""

	Local cFrom  := ""
	Local cWhere := ""
	Local cOrder := ""
	Local cQry   := ""
	Local cAli   := ""
	Local cTip   := ""
	Local cChave := ""
	Local cAnt   := Nil
	Local cTxtQb := ""
	Local cAntTx := ""
	Local nI     := 0
	Local nM     := 0
	Local nRec   := 0
	Local nDados := 0
	Local nQtdQb := 0
	Local xVal   := Nil

	//colunas exibidas: {posicao, tabela, campo, titulo, tipo, picture, total}
	For nI := 1 To Len(aLay)
		If aLay[nI, 5] == "2"
			Loop
		EndIf
		cTip := GetSX3Cache(aLay[nI, 3], "X3_TIPO")
		aAdd(aCol, {Len(aCol) + 1, aLay[nI, 2], aLay[nI, 3], aLay[nI, 4], cTip, AllTrim(GetSX3Cache(aLay[nI, 3], "X3_PICTURE")), aLay[nI, 9] == "1" .And. cTip == "N"})
		aAdd(aCab, aLay[nI, 4])
		If cTip == "M"
			aAdd(aMemo, {Len(aCol), aLay[nI, 2], aLay[nI, 3]})
			If aScan(aTMemo, aLay[nI, 2]) == 0
				aAdd(aTMemo, aLay[nI, 2])
			EndIf
			cSel += IIf(Empty(cSel), "", ", ") + "' ' AS C" + StrZero(Len(aCol), 2)
		Else
			cSel += IIf(Empty(cSel), "", ", ") + aLay[nI, 2] + "." + aLay[nI, 3] + " AS C" + StrZero(Len(aCol), 2)
		EndIf
	Next nI
	For nM := 1 To Len(aTMemo)
		cSel += ", " + aTMemo[nM] + ".R_E_C_N_O_ AS ZREC" + aTMemo[nM]
	Next nM

	//ordem: campos de quebra (na ordem do layout) e depois a ordem marcada; quebra vem no SELECT como Qnn
	For nI := 1 To Len(aLay)
		If aLay[nI, 7] == "1"
			aAdd(aQbr, nI)
			cOrder += IIf(Empty(cOrder), "", ", ") + aLay[nI, 2] + "." + aLay[nI, 3]
			cSel += ", " + aLay[nI, 2] + "." + aLay[nI, 3] + " AS Q" + StrZero(Len(aQbr), 2)
		EndIf
		If Val(aLay[nI, 6]) > 0
			aAdd(aOrdBy, {Val(aLay[nI, 6]), nI})
		EndIf
	Next nI
	aSort(aOrdBy, , , {|x, y| x[1] < y[1] .Or. (x[1] == y[1] .And. x[2] < y[2])})
	For nI := 1 To Len(aOrdBy)
		If aScan(aQbr, aOrdBy[nI, 2]) == 0
			cOrder += IIf(Empty(cOrder), "", ", ") + aLay[aOrdBy[nI, 2], 2] + "." + aLay[aOrdBy[nI, 2], 3]
		EndIf
	Next nI

	cFrom := fFromJoin(aOrd, aFils, @cWhere)
	cQry  := "SELECT " + cSel + cFrom + cWhere + fCondFlt(aLay, aFil) + IIf(Empty(cOrder), "", " ORDER BY " + cOrder)
	cQry  := ChangeQuery(cQry)

	If Len(aTMemo) > 0
		For nM := 1 To Len(aTMemo)
			aAdd(aAreas, (aTMemo[nM])->(GetArea()))
		Next nM
	EndIf

	cAli := GetNextAlias()
	TCQUERY cQry NEW ALIAS (cAli)
	aTot := Array(Len(aCol))
	aSub := Array(Len(aCol))
	aFill(aTot, 0)
	aFill(aSub, 0)
	While (cAli)->(!EoF())
		//quebra: chave = campos de quebra; ao mudar, linha de total do grupo anterior
		If !Empty(aQbr)
			cChave := ""
			cTxtQb := "Total"
			For nI := 1 To Len(aQbr)
				xVal := (cAli)->(FieldGet(FieldPos("Q" + StrZero(nI, 2))))
				cChave += cValToChar(xVal) + "|"
				cTxtQb += " " + aLay[aQbr[nI], 4] + " " + fTxtCpo(xVal, aLay[aQbr[nI], 3])
			Next nI
			If cAnt <> Nil .And. !(cChave == cAnt)
				fLinTot(aCol, @aLin, @aTip, aSub, "Q", cAntTx + fQtdLin(nQtdQb))
				aFill(aSub, 0)
				nQtdQb := 0
			EndIf
			cAnt   := cChave
			cAntTx := cTxtQb
		EndIf
		aReg := {}
		For nI := 1 To Len(aCol)
			xVal := (cAli)->(FieldGet(FieldPos("C" + StrZero(nI, 2))))
			If aCol[nI, 5] == "D"
				xVal := IIf(Empty(xVal), CToD(""), SToD(xVal))
			ElseIf aCol[nI, 5] == "C"
				xVal := RTrim(xVal)
			EndIf
			aAdd(aReg, xVal)
			If aCol[nI, 7]
				aSub[nI] += xVal
				aTot[nI] += xVal
			EndIf
		Next nI
		For nM := 1 To Len(aMemo)
			nRec := (cAli)->(FieldGet(FieldPos("ZREC" + aMemo[nM, 2])))
			aReg[aMemo[nM, 1]] := ""
			If ValType(nRec) == "N" .And. nRec > 0
				(aMemo[nM, 2])->(DbGoTo(nRec))
				If (aMemo[nM, 2])->(!EoF())
					aReg[aMemo[nM, 1]] := AllTrim((aMemo[nM, 2])->(FieldGet(FieldPos(aMemo[nM, 3]))))
				EndIf
			EndIf
		Next nM
		aAdd(aLin, aReg)
		aAdd(aTip, "D")
		nDados++
		nQtdQb++
		(cAli)->(DbSkip())
	EndDo
	(cAli)->(DbCloseArea())
	For nM := Len(aAreas) To 1 Step -1
		RestArea(aAreas[nM])
	Next nM

	If nDados > 0
		If !Empty(aQbr)
			fLinTot(aCol, @aLin, @aTip, aSub, "Q", cAntTx + fQtdLin(nQtdQb))
		EndIf
		If aScan(aCol, {|x| x[7]}) > 0
			fLinTot(aCol, @aLin, @aTip, aTot, "G", "Total geral" + fQtdLin(nDados))
		EndIf
	EndIf

	If !Empty(cArqAut)
		If nDados > 0
			fExcel(aCol, aCab, aLin, aTip, cCodP62, cDesc, cArqAut)
		EndIf
	ElseIf nDados > 0
		fPreview(aCol, aCab, aLin, aTip, cCodP62, cDesc, aLig[3], !Empty(aQbr), nDados)
	Else
		MsgInfo("Dados nao encontrados. Verifique os filtros aplicados, evite deixar períodos longos.", _TITROT)
	EndIf
Return {aCab, aLin, aTip, cQry}

//Linha de total: "Q" = quebra, "G" = total geral; o rotulo vai na primeira coluna de texto/data nao totalizada
Static Function fLinTot(aCol, aLin, aTip, aVal, cTipo, cRot)
	Local aReg := Array(Len(aCol))
	Local nRot := 0
	Local nI   := 0

	For nI := 1 To Len(aCol)
		If aCol[nI, 7]
			aReg[nI] := aVal[nI]
		ElseIf aCol[nI, 5] == "N"
			aReg[nI] := Nil
		Else
			aReg[nI] := ""
		EndIf
	Next nI
	nRot := aScan(aCol, {|x| x[5] $ "CDM" .And. !x[7]})
	If nRot > 0
		aReg[nRot] := cRot
	EndIf
	aAdd(aLin, aReg)
	aAdd(aTip, cTipo)
Return Nil

Static Function fQtdLin(nQtd)
Return " (" + cValToChar(nQtd) + IIf(nQtd == 1, " linha)", " linhas)")

//Valor do campo (como veio da consulta) em texto, para o rotulo da quebra
Static Function fTxtCpo(xVal, cCampo)
	Local cTip := GetSX3Cache(cCampo, "X3_TIPO")
	If cTip == "D"
		Return DToC(SToD(xVal))
	ElseIf ValType(xVal) == "N"
		Return AllTrim(Transform(xVal, AllTrim(GetSX3Cache(cCampo, "X3_PICTURE"))))
	EndIf
Return AllTrim(cValToChar(xVal))

//Valor formatado para a previa
Static Function fFmt(xVal, aC)
	If xVal == Nil
		Return ""
	ElseIf ValType(xVal) == "N"
		Return IIf(Empty(aC[6]), cValToChar(xVal), Transform(xVal, aC[6]))
	ElseIf ValType(xVal) == "D"
		Return DToC(xVal)
	EndIf
Return xVal

//Previa: mesma tela do gerador do CP, com as linhas de total
Static Function fPreview(aCol, aCab, aLin, aTip, cCodP62, cDesc, cLig, lQuebra, nDados)
	Local aSize   := MsAdvSize(.T.)
	Local nAltura := aSize[6]
	Local nLargur := aSize[5]
	Local nTamV   := aSize[4]
	Local nTamH   := aSize[3]
	Local oFontSb := TFont():New("Tahoma", , -20)
	Local oDlgPv  := Nil
	Local nCol    := 0
	Local cCod    := cCodP62
	Local cDes    := cDesc

	Private oLbxPrv  := Nil
	Private aPrvDad  := aLin
	Private aPrvCol  := aCol
	Private aPrvTip  := aTip
	Private lPrvOrd  := .T.

	oDlgPv := TDialog():New(0, 0, nAltura, nLargur, _TITROT, , , , nOr(WS_VISIBLE, WS_POPUP), , , , , .T., , , , , , .F.)
	@ 005, 003 SAY "CAOA |" SIZE 200, 030 FONT oFontSb OF oDlgPv COLORS RGB(149, 179, 215) PIXEL
	@ 005, 040 SAY _TITROT + " - Preview Dados" SIZE 300, 030 FONT oFontSb OF oDlgPv COLORS RGB(031, 073, 125) PIXEL
	@ 030, 010 SAY "Codigo" SIZE 070, 020 OF oDlgPv PIXEL
	@ 040, 010 MSGET cCod SIZE 040, 011 PIXEL OF oDlgPv WHEN .F.
	@ 030, 060 SAY "Layout" SIZE 070, 020 OF oDlgPv PIXEL
	@ 040, 060 MSGET cDes SIZE 140, 011 PIXEL OF oDlgPv WHEN .F.
	@ 030, 320 SAY "Ligação: " + cLig SIZE (nTamH - 340), 010 OF oDlgPv PIXEL COLORS RGB(031, 073, 125)
	@ 045, 320 SAY cValToChar(nDados) + " linha(s)" + IIf(lQuebra, " - com quebra (ordem definida no layout)", "") SIZE 300, 010 OF oDlgPv PIXEL

	oLbxPrv := TCBrowse():New(060, 005, (nTamH - 20), (nTamV - 60), , , , oDlgPv, , , , , {||}, , , , , , , .F., , .T., , .F., , , )
	oLbxPrv:SetArray(aPrvDad)
	For nCol := 1 To Len(aCol)
		oLbxPrv:AddColumn(TCColumn():New(aCab[nCol], fBlocoCol(nCol), , , , ;
			IIf(aCol[nCol, 5] == "N", "RIGHT", "LEFT"), , .F., .F.))
	Next nCol
	//linhas de total (quebra e geral) com fundo azul claro
	If MethIsMemberOf(oLbxPrv, "SetBlkBackColor")
		oLbxPrv:SetBlkBackColor({|| IIf(aPrvTip[oLbxPrv:nAt] <> "D", RGB(221, 235, 247), RGB(255, 255, 255))})
	EndIf
	oLbxPrv:Refresh()
	oLbxPrv:bHeaderClick := {|o, nCol| fOrdena(nCol, lQuebra, nDados)}

	TButton():New(038, 210, "Exportar Dados", oDlgPv, {|| FWMsgRun(, {|| fExpDados(aCol, aCab, aLin, aTip, cCodP62, cDesc, oDlgPv)}, _TITROT, "Exportando Dados para Excel...")}, 050, 015, , , , .T.)
	TButton():New(005, (nTamH - 50), "Voltar", oDlgPv, {|| oDlgPv:End()}, 040, 015, , , , .T.)
	ACTIVATE DIALOG oDlgPv CENTER
Return Nil

//Bloco da coluna da previa (sem macro: o bloco enxerga a Static Function)
Static Function fBlocoCol(nCol)
Return {|| fPrvCel(nCol)}

//Celula da previa (chamada pelo bloco da coluna)
Static Function fPrvCel(nCol)
	Local xVal := aPrvDad[oLbxPrv:nAt][nCol]
	Local cTxt := fFmt(xVal, aPrvCol[nCol])
Return cTxt

//Ordenacao pelo cabecalho (so as linhas de dados; com quebra a ordem e a do layout)
Static Function fOrdena(nCol, lQuebra, nDados)
	If lQuebra
		MsgInfo("Layout com quebra: a ordem é a definida no layout.", _TITROT)
		Return Nil
	EndIf
	If lPrvOrd
		aSort(aPrvDad, 1, nDados, {|x, y| fCmp(x[nCol]) < fCmp(y[nCol])})
	Else
		aSort(aPrvDad, 1, nDados, {|x, y| fCmp(x[nCol]) > fCmp(y[nCol])})
	EndIf
	lPrvOrd := !lPrvOrd
	oLbxPrv:Refresh()
Return Nil

Static Function fCmp(xVal)
	If ValType(xVal) == "D"
		Return DToS(xVal)
	EndIf
Return xVal

Static Function fPegaDir()
	Local cPasta := ""
	If !IsBlind()
		cPasta := tFileDialog("", "Selecione a Pasta", , GetTempPath(), .F., GETF_RETDIRECTORY)
	Else
		cPasta := GetTempPath()
	EndIf
Return AllTrim(cPasta)

//Botao Exportar Dados
Static Function fExpDados(aCol, aCab, aLin, aTip, cCodP62, cDesc, oDlgPv)
	Local cCam := fPegaDir()

	If Empty(cCam)
		Return Nil
	EndIf
	If Right(cCam, 1) <> "\" .And. Right(cCam, 1) <> "/"
		cCam += "\"
	EndIf
	If !ExistDir(cCam)
		Return Nil
	EndIf
	fExcel(aCol, aCab, aLin, aTip, cCodP62, cDesc, cCam + "layout_eic_" + AllTrim(cCodP62) + "_" + DToS(Date()) + "_" + StrTran(Time(), ":", "-") + ".xlsx")
	MsgInfo("Dados Exportados Com Sucesso.", _TITROT)
	oDlgPv:End()
Return Nil

//Excel (.xlsx): colunas com o tipo do campo; linhas de total como na previa
Static Function fExcel(aCol, aCab, aLin, aTip, cCodP62, cDesc, cArq)
	Local oExcel := FwMsExcelXlsx():New()
	Local cPlan  := "EIC" + AllTrim(cCodP62)
	Local cTab   := AllTrim(cDesc)
	Local aReg   := {}
	Local nI     := 0
	Local nJ     := 0

	oExcel:AddworkSheet(cPlan)
	oExcel:AddTable(cPlan, cTab, .F.)
	For nI := 1 To Len(aCab)
		oExcel:AddColumn(cPlan, cTab, aCab[nI], IIf(aCol[nI, 5] == "N", 3, 1), IIf(aCol[nI, 5] == "N", 2, IIf(aCol[nI, 5] == "D", 4, 1)), .F.)
	Next nI
	For nI := 1 To Len(aLin)
		aReg := aClone(aLin[nI])
		For nJ := 1 To Len(aReg)
			If aReg[nJ] == Nil .Or. (ValType(aReg[nJ]) == "D" .And. Empty(aReg[nJ]))
				aReg[nJ] := ""
			EndIf
		Next nJ
		oExcel:AddRow(cPlan, cTab, aReg)
	Next nI
	oExcel:Activate()
	oExcel:GetXMLFile(cArq)
	oExcel:DeActivate()
	FreeObj(oExcel)
Return Nil
