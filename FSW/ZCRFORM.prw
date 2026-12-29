#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOTVS.ch"
#INCLUDE "TOPCONN.CH"
#INCLUDE 'FWBROWSE.CH'
#INCLUDE "FWMVCDEF.CH"

/*
Autor: Eduardo Fiilho
Data: 28/04/2025
Descricao: Formularios de cadastro da Rotina ZCR (Layout Contas a Receber CAOA)
*/

#DEFINE _ENTER CHR(13)+CHR(10)

//Funcao principal do CONTAS A PAGAR
User Function ZCRFORM(nOpcao)
	Private cAliasRoti	:= "ZCR"
	Private cTabsIn		:= "('SE1','SA1') "

	RotinaZ(nOpcao)

Return nil

//Funcao principal do CONTAS A RECEBER
User Function ZAPFORM(nOpcao)
	Private cAliasRoti	:= "ZAP"
	Private cTabsIn		:= "('SE2','SA2') "

	RotinaZ(nOpcao)
Return nil

Static Function RotinaZ(nOpcao)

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

	//Busca as informações do usuário
	Local cCodUsr := RetCodUsr()
	Local cNomUsr := UsrRetName(cCodUsr)

	//Legendas
	Private oOK := LoadBitmap(GetResources(),'br_verde')
	Private oNO := LoadBitmap(GetResources(),'br_vermelho')

	//Fontes
	Private    cFontUti   := "Tahoma"
	Private    oFontSub   := TFont():New(cFontUti,,-20)

	//variaveis de controle
	Private _oOk 		 := LoadBitmap( GetResources(), "LBOK" )
	Private _oNo 		 := LoadBitmap( GetResources(), "LBNO" )

	//Objetos
	Private oDlg
	Private oLbxTable  AS Object
	Private oLbxCamps  AS Object
	Private oLbxLayout  AS Object

	//variaveis
	Private cCod
	Private cDescri
	Private cUser
	Private dDtInc
	Private cPesq   := Space(50)
	Private aOpcStat := {"Campo","Titulo","Descricao"}
	Private nStat    := "Campo"

	//Arrays/listas
	Private aTabelas := {}
	Private aCampos := {}
	Private aLayout := {}

	If cAliasRoti == "ZCR"
		cCod    := IF(nOpcao=2,fProxCod("ZCR","ZCR_COD"),ZCR->ZCR_COD)
		cDescri := IF(nOpcao=2,Space(80),ZCR->ZCR_DESCR)
		cUser   := IF(nOpcao=2,cNomUsr,ZCR->ZCR_USER)
		dDtInc  := IF(nOpcao=2,Date(),ZCR->ZCR_DATA)
	ElseIf cAliasRoti == "ZAP"
		cCod    := IF(nOpcao=2,fProxCod("ZAP","ZAP_COD"),ZAP->ZAP_COD)
		cDescri := IF(nOpcao=2,Space(80),ZAP->ZAP_DESCR)
		cUser   := IF(nOpcao=2,cNomUsr,ZAP->ZAP_USER)
		dDtInc  := IF(nOpcao=2,Date(),ZAP->ZAP_DATA)
	EndIf

	Aadd(aCampos,{.F.,"","","","","",""})
	Aadd(aLayout,{"","","",""})

	IF nOpcao = 5

		fExecRel()

	ELSE

		fListTable(nOpcao)

		oDlg := TDialog():New(0,0,nAltura,nLargura,"Layout "+cAliasRoti+" CAOA.",,,,nOr(WS_VISIBLE,WS_POPUP),,,,,.T.,,,,,,.F.)

		@ 005, 003 SAY "CAOA |"                                   SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(149,179,215) PIXEL
		If nOpcao = 1
			@ 005, 040 SAY "Layout "+cAliasRoti+" CAOA. - Visualização "     SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
		Elseif nOpcao = 2
			@ 005, 040 SAY "Layout "+cAliasRoti+" CAOA. - Inclusão "         SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
		Elseif nOpcao = 3
			@ 005, 040 SAY "Layout "+cAliasRoti+" CAOA. - Alteração "        SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
		Else
			@ 005, 040 SAY "Layout "+cAliasRoti+" CAOA. - Exclusão "         SIZE 200, 030 FONT oFontSub  OF oDlg COLORS RGB(031,073,125) PIXEL
		Endif


		IF nOpcao = 2
			@ 030,010 TO 105,260 LABEL "" OF oDlg PIXEL
		ELSE
			@ 030,010 TO 105,(nTamH-20) LABEL "" OF oDlg PIXEL
		ENDIF

		@ 040, 015 SAY oTit01 PROMPT "Codigo "                 SIZE 070, 020 OF oDlg PIXEL
		@ 050, 015 MSGET oVar01 VAR cCod                       SIZE 040, 011 PIXEL OF oDlg WHEN .F. Picture "@!"

		@ 040, 065 SAY oTit03 PROMPT "Descrição "              SIZE 070, 020 OF oDlg PIXEL
		@ 050, 065 MSGET oVar03 VAR cDescri                    SIZE 140, 011 PIXEL OF oDlg WHEN .T. Picture "@!"
		@ 070, 015 SAY oTit02 PROMPT "Usuario "                SIZE 070, 020 OF oDlg PIXEL
		@ 080, 015 MSGET oVar02 VAR cUser                      SIZE 060, 011 PIXEL OF oDlg WHEN .F.

		@ 070, 085 SAY oTit02 PROMPT "Dt. Inclusao "           SIZE 070, 020 OF oDlg PIXEL
		@ 080, 085 MSGET oVar02 VAR dDtInc                     SIZE 040, 011 PIXEL OF oDlg WHEN .F.

		//Inclusao
		IF nOpcao = 2

			@ 030,270 TO 105,(nTamH-20) LABEL "Campos do Layout" OF oDlg PIXEL

			@ 040, 280 LISTBOX oLbxLayout FIELDS HEADER "Ordem","Tabela","Campo","Titulo" SIZE (nTamH-355),050 OF oDlg PIXEL
			oLbxLayout:SetArray( aLayout )
			oLbxLayout:bLine := {||{ ;
				aLayout[oLbxLayout:nAt,01],;
				aLayout[oLbxLayout:nAt,02],;
				aLayout[oLbxLayout:nAt,03],;
				aLayout[oLbxLayout:nAt,04];
				}}
			oLbxLayout:Refresh()
			TButton():New( 045, (nTamH-070), "Remover",          oDlg,{|| fAddLayout("DEL","DEL","DEL") },       040,015, ,,,.T.,,,,,,)
			TButton():New( 060, (nTamH-070), "Exc.Linha",          oDlg,{|| fAddLayout("EXC","EXC","EXC") },       040,015, ,,,.T.,,,,,,)

			@ 115,010 TO (nTamV-20),260 LABEL "Selecione a Tabela" OF oDlg PIXEL

			@ 125, 015 LISTBOX oLbxTable FIELDS HEADER "Tabela","Descricao" SIZE 240,(nTamV-155) OF oDlg PIXEL ON DBLCLICK(fAttCamp(aTabelas[oLbxTable:nAt,01]))
			oLbxTable:SetArray( aTabelas )
			oLbxTable:bLine := {||{ ;
				aTabelas[oLbxTable:nAt,01],;
				aTabelas[oLbxTable:nAt,02];
				}}
			oLbxTable:Refresh()


			@ 115,270 TO (nTamV-20),(nTamH-20) LABEL "Selecione os Campos" OF oDlg PIXEL

			@ 128, 280 SAY oTit01 PROMPT "Pesquisa "              SIZE 070, 020 OF oDlg PIXEL
			@ 125, 310 MSGET oVar01 VAR cPesq                     SIZE 090, 011 PIXEL OF oDlg WHEN .T. //Picture "@!"
			@ 127, 410 MSCOMBOBOX oComboBo1 VAR nStat ITEMS aOpcStat SIZE 045, 011 OF oDlg COLORS 0, 16777215 PIXEL
			TButton():New( 127, 462, "Pesquisar",               oDlg, {|| fPesquisa(cPesq,nStat)},       40,011, ,,,.T.,,,,,,)

			@ 145,280 LISTBOX oLbxCamps FIELDS HEADER " ","Tabela","Campo","Titulo","Descricao","Tipo","Tamanho" SIZE (nTamH-310),(nTamV-175) OF oDlg PIXEL ON DBLCLICK(fAddLayout(aCampos[oLbxCamps:nAt,02],aCampos[oLbxCamps:nAt,03],aCampos[oLbxCamps:nAt,04]))
			oLbxCamps:SetArray( aCampos )
			oLbxCamps:bLine := {||{ ;
				If(aCampos[oLbxCamps:nAt,01],oOK,oNO),;
					aCampos[oLbxCamps:nAt,02],;
					aCampos[oLbxCamps:nAt,03],;
					aCampos[oLbxCamps:nAt,04],;
					aCampos[oLbxCamps:nAt,05],;
					aCampos[oLbxCamps:nAt,06],;
					aCampos[oLbxCamps:nAt,07];
					}}
				oLbxCamps:Refresh()

				//Alteracao
			Elseif nOpcao = 3

				@ 030,270 TO 105,(nTamH-20) LABEL "Campos do Layout" OF oDlg PIXEL

				@ 040, 280 LISTBOX oLbxLayout FIELDS HEADER "Ordem","Tabela","Campo","Titulo" SIZE (nTamH-355),050 OF oDlg PIXEL
				oLbxLayout:SetArray( aLayout )
				oLbxLayout:bLine := {||{ ;
					aLayout[oLbxLayout:nAt,01],;
					aLayout[oLbxLayout:nAt,02],;
					aLayout[oLbxLayout:nAt,03],;
					aLayout[oLbxLayout:nAt,04];
					}}
				oLbxLayout:Refresh()
				TButton():New( 045, (nTamH-070), "Exc.Todos",          oDlg,{|| fAddLayout("DEL","DEL","DEL") },       040,015, ,,,.T.,,,,,,)
				TButton():New( 060, (nTamH-070), "Exc.Linha",          oDlg,{|| fAddLayout("EXC","EXC","EXC") },       040,015, ,,,.T.,,,,,,)

				@ 115,010 TO (nTamV-20),260 LABEL "Selecione a Tabela" OF oDlg PIXEL

				@ 125, 015 LISTBOX oLbxTable FIELDS HEADER "Tabela","Descricao" SIZE 240,(nTamV-155) OF oDlg PIXEL ON DBLCLICK(fAttCamp(aTabelas[oLbxTable:nAt,01]))
				oLbxTable:SetArray( aTabelas )
				oLbxTable:bLine := {||{ ;
					aTabelas[oLbxTable:nAt,01],;
					aTabelas[oLbxTable:nAt,02];
					}}
				oLbxTable:Refresh()


				@ 115,270 TO (nTamV-20),(nTamH-20) LABEL "Selecione os Campos" OF oDlg PIXEL

				@ 128, 280 SAY oTit01 PROMPT "Pesquisa "              SIZE 070, 020 OF oDlg PIXEL
				@ 125, 310 MSGET oVar01 VAR cPesq                     SIZE 090, 011 PIXEL OF oDlg WHEN .T. //Picture "@!"
				@ 127, 410 MSCOMBOBOX oComboBo1 VAR nStat ITEMS aOpcStat SIZE 045, 011 OF oDlg COLORS 0, 16777215 PIXEL
				TButton():New( 127, 462, "Pesquisar",               oDlg, {|| fPesquisa(cPesq,nStat)},       40,011, ,,,.T.,,,,,,)

				@ 145,280 LISTBOX oLbxCamps FIELDS HEADER " ","Tabela","Campo","Titulo","Descricao","Tipo","Tamanho" SIZE (nTamH-310),(nTamV-175) OF oDlg PIXEL ON DBLCLICK(fAddLayout(aCampos[oLbxCamps:nAt,02],aCampos[oLbxCamps:nAt,03],aCampos[oLbxCamps:nAt,04]))
				oLbxCamps:SetArray( aCampos )
				oLbxCamps:bLine := {||{ ;
					If(aCampos[oLbxCamps:nAt,01],oOK,oNO),;
						aCampos[oLbxCamps:nAt,02],;
						aCampos[oLbxCamps:nAt,03],;
						aCampos[oLbxCamps:nAt,04],;
						aCampos[oLbxCamps:nAt,05],;
						aCampos[oLbxCamps:nAt,06],;
						aCampos[oLbxCamps:nAt,07];
						}}
					oLbxCamps:Refresh()

				Else

					@ 115,010 TO (nTamV-20),(nTamH-20) LABEL "Campos do Layout" OF oDlg PIXEL

					@ 125,015 LISTBOX oLbxLayout FIELDS HEADER "Ordem","Tabela","Campo","Titulo" SIZE (nTamH-60),(nTamV-155) OF oDlg PIXEL
					oLbxLayout:SetArray( aLayout )
					oLbxLayout:bLine := {||{ ;
						aLayout[oLbxLayout:nAt,01],;
						aLayout[oLbxLayout:nAt,02],;
						aLayout[oLbxLayout:nAt,03],;
						aLayout[oLbxLayout:nAt,04];
						}}
					oLbxLayout:Refresh()

				ENDIF

				TButton():New( 005, (nTamH-100), "Salvar",          oDlg,{|| fSalva(nOpcao)},       040,015, ,,,.T.,,,,,,)
				TButton():New( 005, (nTamH-50),  "Voltar",          oDlg,{|| oDlg:End()},       040,015, ,,,.T.,,,,,,)

				ACTIVATE DIALOG oDlg CENTER

			ENDIF

			Return


//Funcao responsavel por retornar o proximo codigo disponivel (Codigo Sequencial).
Static Function fProxCod(cTab,cCampo)

	Local cNovaChave := ""
	Local aArea := GetArea()
	Local cChave
	Local nIndex := 0

	If cTab == "ZCR"
		ZCR->(dbSetOrder(1))//ZF1_FILIAL+ZF1_COD+ZF1_FORMPG
		nIndex := 1
		cChave := "ZCR_FILIAL+ZCR_COD"
	ElseIf cTab == "ZAP"
		ZAP->(dbSetOrder(1))
		nIndex := 1
		cChave := "ZAP_FILIAL+ZAP_COD"
	EndIf

	While .T.
		(cTab)->(dbSetOrder(nIndex))
		cNovaChave := GetSXEnum(cTab,cCampo,cChave,nIndex)
		If cTab $ "ZCR|ZAP"
			If (cTab)->(!dbSeek(xFilial(cTab) + cNovaChave) )
				Exit
			EndIf
		Else
			If (cTab)->(!dbSeek(cNovaChave) )
				Exit
			EndIf
		EndIf
	EndDo
	RestArea(aArea)

Return cNovaChave


//Funcao responsavel por atualizar a listagem de tabelas na tela.
Static Function fListTable(nOpcao)

	Local cQuery
	Local cAlias := GetNextAlias()

	if nOpcao = 2

		cQuery := " SELECT  "
		cQuery += " SX2.X2_CHAVE AS TABELA, "
		cQuery += " SX2.X2_NOME AS DESCRICAO "
		cQuery += " FROM " + RetSqlName("SX2") + " SX2 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND SX2.D_E_L_E_T_ = ' ' "
		cQuery += " AND SX2.X2_CHAVE IN "+cTabsIn
		TCQUERY cQuery NEW ALIAS (cAlias)

		aTabelas := {}
		While (cAlias)->(!Eof())
			aadd(aTabelas, {(cAlias)->TABELA,(cAlias)->DESCRICAO})
			(cAlias)->(dBskip())
		EndDo
		(cAlias)->(DbCloseArea())

	Elseif nOpcao = 3

		cQuery := " SELECT  "
		cQuery += " SX2.X2_CHAVE AS TABELA, "
		cQuery += " SX2.X2_NOME AS DESCRICAO "
		cQuery += " FROM " + RetSqlName("SX2") + " SX2 "
		cQuery += " WHERE 1=1 "
		cQuery += " AND SX2.D_E_L_E_T_ = ' ' "
		cQuery += " AND SX2.X2_CHAVE IN "+cTabsIn
		TCQUERY cQuery NEW ALIAS (cAlias)

		aTabelas := {}
		While (cAlias)->(!Eof())
			aadd(aTabelas, {(cAlias)->TABELA,(cAlias)->DESCRICAO})
			(cAlias)->(dBskip())
		EndDo
		(cAlias)->(DbCloseArea())

		cQuery := RetSqlTabZ()
		TCQUERY cQuery NEW ALIAS (cAlias)

		aLayout := {}
		While (cAlias)->(!Eof())
			aadd(aLayout, {(cAlias)->ORDEM,(cAlias)->TABELA,(cAlias)->CAMPO,(cAlias)->TITULO})
			(cAlias)->(dBskip())
		EndDo
		(cAlias)->(DbCloseArea())

	Else
		cQuery := RetSqlTabZ()
		TCQUERY cQuery NEW ALIAS (cAlias)

		aLayout := {}
		While (cAlias)->(!Eof())
			aadd(aLayout, {(cAlias)->ORDEM,(cAlias)->TABELA,(cAlias)->CAMPO,(cAlias)->TITULO})
			(cAlias)->(dBskip())
		EndDo
		(cAlias)->(DbCloseArea())

	Endif
Return


//Funcao responsavel por atualizar a listagem de campos na tela.
Static Function fAttCamp(cTable)

	Local cQuerySX3
	Local cAliasSX3 := GetNextAlias()

	cQuerySX3 := " SELECT  "
	cQuerySX3 += " SX3.X3_ARQUIVO   AS TABELA, "
	cQuerySX3 += " SX3.X3_CAMPO     AS CAMPO, "
	cQuerySX3 += " SX3.X3_TITULO    AS TITULO, "
	cQuerySX3 += " SX3.X3_DESCRIC   AS DESCRICAO, "
	cQuerySX3 += " SX3.X3_TIPO      AS TIPO, "
	cQuerySX3 += " SX3.X3_TAMANHO   AS TAMANHO "
	cQuerySX3 += " FROM " + RetSqlName("SX3") + " SX3 "
	cQuerySX3 += " WHERE 1=1 "
	cQuerySX3 += " AND SX3.D_E_L_E_T_ = ' ' "
	cQuerySX3 += " AND SX3.X3_CONTEXT <> 'V' "
	cQuerySX3 += " AND SX3.X3_ARQUIVO = '"+cTable+"' "
	cQuerySX3 += " ORDER BY SX3.X3_ORDEM "

	TCQUERY cQuerySX3 NEW ALIAS (cAliasSX3)

	aCampos := {}

	While (cAliasSX3)->(!Eof())

		aadd(aCampos, {.T.,(cAliasSX3)->TABELA,(cAliasSX3)->CAMPO,(cAliasSX3)->TITULO,(cAliasSX3)->DESCRICAO,(cAliasSX3)->TIPO,(cAliasSX3)->TAMANHO})

		(cAliasSX3)->(dBskip())

	EndDo

	(cAliasSX3)->(DbCloseArea())

	oLbxCamps:SetArray( aCampos )
	oLbxCamps:bLine := {||{ ;
		If(aCampos[oLbxCamps:nAt,01],oOK,oNO),;
			aCampos[oLbxCamps:nAt,02],;
			aCampos[oLbxCamps:nAt,03],;
			aCampos[oLbxCamps:nAt,04],;
			aCampos[oLbxCamps:nAt,05],;
			aCampos[oLbxCamps:nAt,06],;
			aCampos[oLbxCamps:nAt,07];
			}}
		oLbxCamps:Refresh()

		Return


//Funcao responsavel por atualizar a listagem dos campos que foram pro layout.
Static Function fAddLayout(cTabela,cCampo,cTitulo)

	Local nI
	Local lGrava := .T.
	Local nPosErr

	If !Empty(cPesq)
		cCampo  := oLbxCamps:aarray[oLbxCamps:nAt,3]
		cTitulo := oLbxCamps:aarray[oLbxCamps:nAt,4]
	EndIf

	IF cTabela = "EXC"	//REMOVER A LINHA

		aDel( aLayout, oLbxLayout:nAt)
		aSize( aLayout,Len( aLayout)-1)
		oLbxLayout:SetArray( aLayout )
		oLbxLayout:bLine := {||{ ;
			aLayout[oLbxLayout:nAt,01],;
			aLayout[oLbxLayout:nAt,02],;
			aLayout[oLbxLayout:nAt,04],;
			aLayout[oLbxLayout:nAt,03];
			}}
		oLbxLayout:Refresh()

	ELSEIF cTabela = "DEL"	//REMOVER TODOS OS CAMPOS DA LISTA (RESET)

		aLayout := {}

		aadd(aLayout,{"","","",""})

		oLbxLayout:SetArray( aLayout )
		oLbxLayout:bLine := {||{ ;
			aLayout[oLbxLayout:nAt,01],;
			aLayout[oLbxLayout:nAt,02],;
			aLayout[oLbxLayout:nAt,04],;
			aLayout[oLbxLayout:nAt,03];
			}}
		oLbxLayout:Refresh()

	ELSE

		if Alltrim(cTabela) <> ""

			If Empty(aLayout[1,1])
				aLayout := {}
			Endif


			For nI := 1 to Len(aLayout)

				If Alltrim(cCampo) == Alltrim(aLayout[nI,3])
					lGrava := .F.
					nPosErr := aLayout[nI,1]
					Exit
				Endif

			Next nI

			IF lGrava = .T.

				aadd(aLayout,{Strzero(Len(aLayout),3),cTabela,cCampo,cTitulo})

				oLbxLayout:SetArray( aLayout )
				oLbxLayout:bLine := {||{ ;
					aLayout[oLbxLayout:nAt,01],;
					aLayout[oLbxLayout:nAt,02],;
					aLayout[oLbxLayout:nAt,03],;
					aLayout[oLbxLayout:nAt,04];
					}}
				oLbxLayout:Refresh()

			ELSE

				MsgInfo("Campo já inserido no layout." + _ENTER + _ENTER + " - Posicao: " + nPosErr, "Layout "+cAliasRoti+" CAOA.")

			ENDIF

		ELSE

			MsgInfo("Lista Vazia.", "Layout "+cAliasRoti+" CAOA.")

		Endif

	ENDIF



Return


//Funcao responsavel por pesquisar campos ja listados na tela
Static Function fPesquisa(cTxt,nOpcPesq)

	Local cQueryPesq
	Local cAliasPesq := GetNextAlias()
	Local aPesquisa := {}

	If aCampos[1,2] <> ""

		If ALLTRIM(cTxt) <> ""

			cQueryPesq := " SELECT  "
			cQueryPesq += " SX3.X3_ARQUIVO   AS TABELA, "
			cQueryPesq += " SX3.X3_CAMPO     AS CAMPO, "
			cQueryPesq += " SX3.X3_TITULO    AS TITULO, "
			cQueryPesq += " SX3.X3_DESCRIC   AS DESCRICAO, "
			cQueryPesq += " SX3.X3_TIPO      AS TIPO, "
			cQueryPesq += " SX3.X3_TAMANHO   AS TAMANHO "
			cQueryPesq += " FROM " + RetSqlName("SX3") + " SX3 "
			cQueryPesq += " WHERE 1=1 "
			cQueryPesq += " AND SX3.D_E_L_E_T_ = ' ' "
			cQueryPesq += " AND SX3.X3_CONTEXT <> 'V' "
			cQueryPesq += " AND SX3.X3_ARQUIVO = '"+aCampos[1,2]+"' "
			IF nOpcPesq = "Campo"
				cQueryPesq += " AND SX3.X3_CAMPO LIKE '%"+Upper(ALLTRIM(cTxt))+"%' "
			Elseif nOpcPesq = "Titulo"
				cQueryPesq += " AND SX3.X3_TITULO LIKE '%"+ALLTRIM(cTxt)+"%' "
			Else
				cQueryPesq += " AND SX3.X3_DESCRIC LIKE '%"+ALLTRIM(cTxt)+"%' "
			Endif
			cQueryPesq += " ORDER BY SX3.X3_ORDEM "

			TCQUERY cQueryPesq NEW ALIAS (cAliasPesq)

			aPesquisa := {}

			While (cAliasPesq)->(!Eof())

				aadd(aPesquisa, {.T.,(cAliasPesq)->TABELA,(cAliasPesq)->CAMPO,(cAliasPesq)->TITULO,(cAliasPesq)->DESCRICAO,(cAliasPesq)->TIPO,(cAliasPesq)->TAMANHO})

				(cAliasPesq)->(dBskip())

			EndDo

			(cAliasPesq)->(DbCloseArea())

			oLbxCamps:SetArray( aPesquisa )
			oLbxCamps:bLine := {||{ ;
				If(aCampos[oLbxCamps:nAt,01],oOK,oNO),;
					aPesquisa[oLbxCamps:nAt,02],;
					aPesquisa[oLbxCamps:nAt,03],;
					aPesquisa[oLbxCamps:nAt,04],;
					aPesquisa[oLbxCamps:nAt,05],;
					aPesquisa[oLbxCamps:nAt,06],;
					aPesquisa[oLbxCamps:nAt,07];
					}}
				oLbxCamps:Refresh()

			Else

				oLbxCamps:SetArray( aCampos )
				oLbxCamps:bLine := {||{ ;
					If(aCampos[oLbxCamps:nAt,01],oOK,oNO),;
						aCampos[oLbxCamps:nAt,02],;
						aCampos[oLbxCamps:nAt,03],;
						aCampos[oLbxCamps:nAt,04],;
						aCampos[oLbxCamps:nAt,05],;
						aCampos[oLbxCamps:nAt,06],;
						aCampos[oLbxCamps:nAt,07];
						}}
					oLbxCamps:Refresh()

				Endif

			ELSE
				MsgInfo("Lista Vazia.","Layout "+cAliasRoti+" CAOA")
			ENDIF

			Return


//Funcao responsavel pelas acoes do botao salvar em todas as opcoes.
Static Function fSalva(nOpcao)

	Local nI
	Local cQuery
	Local cAlias := GetNextAlias()
	Local lSA1ok := .F.
	Local lSE1ok := .F.
	Local lSA2ok := .F.
	Local lSE2ok := .F.
	Local nCont := 0
	Local _lPodeIr := .T.
	Local _lConfSX8

	// 1 - VISUALIZACAO
	If nOpcao = 1

		oDlg:End()

		// 2 - INCLUSAO
	Elseif nOpcao = 2

		IF !EMPTY(ALLTRIM(cDescri))

			If !Empty(aLayout[1,1])
				For nI := 1 to Len(aLayout)
					_lConfSX8 := .t.
					If cAliasRoti == "ZCR"
						IF RecLock("ZCR", .T.)
							ZCR->ZCR_COD    := Alltrim(cCod)
							ZCR->ZCR_DESCR  := Alltrim(cDescri)
							ZCR->ZCR_TABELA := aLayout[nI,2]
							ZCR->ZCR_CAMPO  := aLayout[nI,3]
							ZCR->ZCR_TITULO := aLayout[nI,4]
							ZCR->ZCR_ITEM   := Strzero(nCont,3)
							ZCR->ZCR_USER   := cUser
							ZCR->ZCR_DATA   := dDtInc
							ZCR->(MsUnlock())
						Else
							_lConfSX8 := .f.
						EndIf
					ElseIf cAliasRoti == "ZAP"
						IF RecLock("ZAP", .T.)
							ZAP->ZAP_COD    := Alltrim(cCod)
							ZAP->ZAP_DESCR  := Alltrim(cDescri)
							ZAP->ZAP_TABELA := aLayout[nI,2]
							ZAP->ZAP_CAMPO  := aLayout[nI,3]
							ZAP->ZAP_TITULO := aLayout[nI,4]
							ZAP->ZAP_ITEM   := Strzero(nCont,3)
							ZAP->ZAP_USER   := cUser
							ZAP->ZAP_DATA   := dDtInc
							ZAP->(MsUnlock())
						Else
							_lConfSX8 := .f.
						Endif
					EndIf
					If _lConfSX8
						ConfirmSX8()
						nCont := nCont + 1
					ELSE
						RollbackSx8()
					ENDIF
				Next nI

				MsgInfo("Registro Incluido com Sucesso.", "Layout "+cAliasRoti+" CAOA.")
				oDlg:End()
			ELSE

				MsgInfo("Listagem de Campos Layout Vazia.","Layout "+cAliasRoti+" CAOA.")
			Endif

		ELSE

			MsgInfo("Descricao Vazia.","Layout "+cAliasRoti+" CAOA.")
		ENDIF

		// 3 - ALTERACAO
	Elseif nOpcao = 3

		IF !EMPTY(ALLTRIM(cDescri))

			If !Empty(aLayout[1,1])
				cQuery := RetSqlTabZ(.T.)
				TCQUERY cQuery NEW ALIAS (cAlias)

				DbSelectArea( cAliasRoti)

				While(!(cAlias)->(EoF()))

					If cAliasRoti == "ZCR"
						ZCR->(DbGoTo((cAlias)->ZCRRECNO))
						If(!ZCR->(EoF()))
							RecLock("ZCR", .F.)
							ZCR->(DbDelete())
							ZCR->(MsUnlock())
						EndIf
					ElseIf cAliasRoti == "ZAP"
						ZAP->(DbGoTo((cAlias)->ZAPRECNO))
						If(!ZAP->(EoF()))
							RecLock("ZAP", .F.)
							ZAP->(DbDelete())
							ZAP->(MsUnlock())
						EndIf
					EndIf
					(cAlias)->(DbSkip())
				EndDo

				(cAlias)->(DbCloseArea())

			Else
				MsgInfo("Listagem de Campos Layout Vazia.","Layout "+cAliasRoti+" CAOA.")
			Endif
		ELSE
			MsgInfo("Descricao Vazia.","Layout "+cAliasRoti+" CAOA.")
		ENDIF


		For nI := 1 to Len(aLayout)

			If cAliasRoti == "ZCR"
				IF aLayout[nI,2] == "SA1"
					lSA1ok := .T.
				ENDIF
				IF aLayout[nI,2] == "SE1"
					lSE1ok := .T.
				ENDIF
			ELSEIf cAliasRoti == "ZAP"
				IF aLayout[nI,2] == "SA2"
					lSA2ok := .T.
				ENDIF
				IF aLayout[nI,2] == "SE2"
					lSE2ok := .T.
				ENDIF
			EndIf

		Next nI

		_lPodeIr := .T.
		If cAliasRoti == "ZCR"
			IF lSA1ok = .F.
				_lPodeIr := .F.
				MsgInfo("Selecione algum campo da tabela SA1 - Cad. Clientes.", "Layout "+cAliasRoti+" CAOA.")
			ELSEIF lSE1ok = .F.
				_lPodeIr := .F.
				MsgInfo("Selecione algum campo da tabela SE1 - Contas a Receber..", "Layout "+cAliasRoti+" CAOA.")
			EndIf
		ELSEIf cAliasRoti == "ZAP"
		/* 000688
			IF lSA2ok = .F.
				_lPodeIr := .F.
				MsgInfo("Selecione algum campo da tabela SA2 - Cad. Fornecedores.", "Layout "+cAliasRoti+" CAOA.")
			ELSE
			*/
			IF lSE2ok = .F.
				_lPodeIr := .F.
				MsgInfo("Selecione algum campo da tabela SE2 - Contas a Pagar..", "Layout "+cAliasRoti+" CAOA.")
			ENDIF
		EndIf
		If _lPodeIr
			nCont := 0

			For nI := 1 to Len(aLayout)
				_lConfSX8 := .t.
				If cAliasRoti == "ZCR"
					IF RecLock("ZCR", .T.)
						ZCR->ZCR_COD    := Alltrim(cCod)
						ZCR->ZCR_DESCR  := Alltrim(cDescri)
						ZCR->ZCR_TABELA := aLayout[nI,2]
						ZCR->ZCR_CAMPO  := aLayout[nI,3]
						ZCR->ZCR_TITULO := aLayout[nI,4]
						ZCR->ZCR_ITEM   := Strzero(nCont,3)
						ZCR->ZCR_USER   := cUser
						ZCR->ZCR_DATA   := dDtInc
						ZCR->(MsUnlock())
					Else
						_lConfSX8 := .f.
					Endif
				ElseIf cAliasRoti == "ZAP"
					IF RecLock("ZAP", .T.)
						ZAP->ZAP_COD    := Alltrim(cCod)
						ZAP->ZAP_DESCR  := Alltrim(cDescri)
						ZAP->ZAP_TABELA := aLayout[nI,2]
						ZAP->ZAP_CAMPO  := aLayout[nI,3]
						ZAP->ZAP_TITULO := aLayout[nI,4]
						ZAP->ZAP_ITEM   := Strzero(nCont,3)
						ZAP->ZAP_USER   := cUser
						ZAP->ZAP_DATA   := dDtInc
						ZAP->(MsUnlock())
					Else
						_lConfSX8 := .f.
					Endif
				Endif
				If _lConfSX8
					ConfirmSX8()
					nCont := nCont + 1
				ELSE
					RollbackSx8()
				ENDIF

			Next nI

			MsgInfo("Registro Alterado com Sucesso.","Layout "+cAliasRoti+" CAOA.")
			oDlg:End()
		ENDIF

// 4 - EXCLUSAO
	Else
		cQuery := RetSqlTabZ(.T.)
		TCQUERY cQuery NEW ALIAS (cAlias)

		DbSelectArea( cAliasRoti)
		If MsgYesNo("Confirma a Exclusao do Registro?", "Layout "+cAliasRoti+" CAOA.")

			While(!(cAlias)->(EoF()))

				If cAliasRoti == "ZCR"
					ZCR->(DbGoTo((cAlias)->ZCRRECNO))
					If(!ZCR->(EoF()))
						RecLock("ZCR", .F., .T.)
						ZCR->(DbDelete())
						ZCR->(MsUnlock())
					EndIf
				ElseIf cAliasRoti == "ZAP"
					ZAP->(DbGoTo((cAlias)->ZAPRECNO))
					If(!ZAP->(EoF()))
						RecLock("ZAP", .F., .T.)
						ZAP->(DbDelete())
						ZAP->(MsUnlock())
					EndIf
				EndIf
				(cAlias)->(DbSkip())
			EndDo

			(cAlias)->(DbCloseArea())

			MsgInfo("Registro Deletado com Sucesso.","Layout "+cAliasRoti+" CAOA.")
			oDlg:End()

		Else

			MsgInfo("Operacao Cancelada pelo Usuario.","Layout "+cAliasRoti+" CAOA.")

		Endif

	Endif

Return


Static Function RetSqlTabZ( lRecno)
	Local cQry := " SELECT "
	Default lRecno := .F.

	If cAliasRoti == "ZCR"
		If lRecno
			cQry += " ZCR.R_E_C_N_O_ AS ZCRRECNO "
		Else
			cQry += " ZCR.ZCR_ITEM    AS ORDEM, "
			cQry += " ZCR.ZCR_TABELA  AS TABELA, "
			cQry += " ZCR.ZCR_CAMPO   AS CAMPO, "
			cQry += " ZCR.ZCR_TITULO  AS TITULO "
		Endif
		cQry += " FROM " + RetSqlName("ZCR") + " ZCR "
		cQry += " WHERE "
		cQry += " ZCR.ZCR_FILIAL = '"+ZCR->ZCR_FILIAL+"' "
		cQry += " AND ZCR.ZCR_COD = '"+ZCR->ZCR_COD+"' "
		cQry += " AND ZCR.D_E_L_E_T_ = ' ' "
	ElseIf cAliasRoti == "ZAP"
		If lRecno
			cQry += " ZAP.R_E_C_N_O_ AS ZAPRECNO "
		Else
			cQry += " ZAP.ZAP_ITEM    AS ORDEM, "
			cQry += " ZAP.ZAP_TABELA  AS TABELA, "
			cQry += " ZAP.ZAP_CAMPO   AS CAMPO, "
			cQry += " ZAP.ZAP_TITULO  AS TITULO "
		Endif
		cQry += " FROM " + RetSqlName("ZAP") + " ZAP "
		cQry += " WHERE "
		cQry += " ZAP.ZAP_FILIAL = '"+ZAP->ZAP_FILIAL+"' "
		cQry += " AND ZAP.ZAP_COD = '"+ZAP->ZAP_COD+"' "
		cQry += " AND ZAP.D_E_L_E_T_ = ' ' "
	Endif
Return cQry
