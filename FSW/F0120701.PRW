#INCLUDE "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"

#DEFINE PREFPARAM "FS_C01207"
#DEFINE SUFPARAM  "123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
#DEFINE PARQTDEPA "FS_N01207A"
#DEFINE QTDEPADRA 6

//Campos desprezados apenas na execução corrente, informados por rotinas
//externas atraves de U_F0120718
Static aCpoIgnor := {}

/*/{Protheus.doc} F0120701
Registra na trilha de segurança as operações efetuadas no cadastro e na
revisão de contratos, detalhando os campos manipulados pelo usuário.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param PARAMIXB[1], object, Modelo de dados da rotina de contratos
@return Nil
/*/
User Function F0120701()

	Local aArea   := Nil
	Local oModel  := Nil
	Local cNumCnt := ""
	Local nOpc    := 0

	Private lRevisao  := .F.
	Private cRevisObj := ""

	If FwIsInCallStack("CN300APROV") .Or. FwIsInCallStack("A097PROCLIB")
		Return Nil
	EndIf

	If Type("PARAMIXB") == "U" .Or. ValType(PARAMIXB) <> "A" .Or. Len(PARAMIXB) == 0
		Return Nil
	EndIf

	oModel := PARAMIXB[1]

	If ValType(oModel) <> "O"
		Return Nil
	EndIf

	aArea     := FwGetArea()
	cNumCnt   := oModel:GetValue("CN9MASTER", "CN9_NUMERO")
	cRevisObj := oModel:GetValue("CN9MASTER", "CN9_REVISA")
	nOpc      := oModel:GetOperation()
	lRevisao  := FwIsInCallStack("Cn300Rev")

	If lRevisao .Or. nOpc == MODEL_OPERATION_UPDATE
		Processa({|| F0120703(oModel, lRevisao) }, "Gerando historico de seguranca, aguarde...")
	ElseIf nOpc == MODEL_OPERATION_INSERT .Or. nOpc == MODEL_OPERATION_DELETE
		Processa({|| F0120702(cNumCnt, nOpc) }, "Gerando historico de seguranca, aguarde...")
	EndIf

	aCpoIgnor := {}

	FwRestArea(aArea)

Return Nil

/*/{Protheus.doc} F0120702
Registra a operação realizada sobre o documento como um todo.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param cNumCnt, character, Número do documento
@param nOpc, numeric, Operação do modelo de dados
@return Nil
/*/
Static Function F0120702(cNumCnt, nOpc)

	Local cMotivo  := ""
	Local cOper    := ""
	Local cUsuario := RetCodUsr()

	cMotivo := IIf(nOpc == MODEL_OPERATION_INSERT, "INCLUSAO DO CONTRATO", "EXCLUSAO DO CONTRATO")
	cOper   := IIf(nOpc == MODEL_OPERATION_INSERT, "I", "E")

	RecLock("SZH", .T.)
	SZH->ZH_FILIAL  := xFilial("SZH")
	SZH->ZH_ORIGEM  := "CT"
	SZH->ZH_DOCTO   := Right(AllTrim(cNumCnt), TamSX3("ZH_DOCTO")[1])
	SZH->ZH_ITEM    := ""
	SZH->ZH_REVISAO := cRevisObj
	SZH->ZH_OPER    := cOper
	SZH->ZH_CAMPO   := ""
	SZH->ZH_INFOANT := ""
	SZH->ZH_INFATUA := ""
	SZH->ZH_TITULO  := ""
	SZH->ZH_MOTIVO  := cMotivo
	SZH->ZH_NUMREG  := 0
	SZH->ZH_CODUSU  := cUsuario
	SZH->ZH_DATAI   := Date()
	SZH->ZH_HORAI   := Time()
	SZH->(MsUnlock())

Return Nil

/*/{Protheus.doc} F0120703
Apura as divergências entre o conteúdo gravado e o conteúdo do modelo de
dados, montando as ocorrências que serão registradas na trilha.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oModel, object, Modelo de dados da rotina de contratos
@param lRevisao, logical, Indica se a operação em curso é uma revisão
@return Nil
/*/
Static Function F0120703(oModel, lRevisao)

	Local aMens    := {}
	Local aGrids   := {}
	Local aCampos  := {}
	Local aCpoFora := F0120712()
	Local cNumCt   := oModel:GetValue("CN9MASTER", "CN9_NUMERO")
	Local cRevisa  := oModel:GetValue("CN9MASTER", "CN9_REVISA")
	Local cMotivo  := ""
	Local oGrid    := Nil
	Local nGrid    := 0

	If lRevisao
		cRevisa := F0120704(cNumCt, cRevisa)
		If !FwIsInCallStack("CN300Alter")
			cMotivo := oModel:GetValue("CN9MASTER", "CN9_JUSTIF")
		EndIf
	EndIf

	aCampos := F0120707("CN9", aCpoFora)
	F0120705(oModel, aCampos, @aMens, cNumCt, cRevisa)

	//Modelo / Alias / Ordem / Campo do contrato / Campo do item / Descricao / Campo descritivo
	AAdd(aGrids, {"CNADETAIL", "CNA", 1, "CNA_CONTRA", "CNA_NUMERO", "uma planilha"         , "CNA_NUMERO"})
	AAdd(aGrids, {"CNBDETAIL", "CNB", 1, "CNB_CONTRA", "CNB_ITEM"  , "um item/produto"      , "CNB_PRODUT"})
	AAdd(aGrids, {"CNCDETAIL", "CNC", 1, "CNC_NUMERO", "CNC_CODIGO", "um fornecedor"        , "CNC_CODIGO"})
	AAdd(aGrids, {"CNHDETAIL", "CNH", 3, "CNH_NUMERO", "CNH_CODIGO", "uma multa/bonificação", "CNH_CODIGO"})
	AAdd(aGrids, {"CXODETAIL", "CXO", 2, "CXO_CONTRA", "CXO_ITEM"  , "uma mult. natureza"   , "CXO_NATURE"})
	AAdd(aGrids, {"CXPDETAIL", "CXP", 2, "CXP_CONTRA", "CXP_ITEM"  , "um centro de custo"   , "CXP_CC"})
	AAdd(aGrids, {"CNZDETAIL", "CNZ", 1, "CNZ_CONTRA", "CNZ_ITEM"  , "um item de rateio"    , "CNZ_ITEM"})

	For nGrid := 1 To Len(aGrids)

		oGrid := F0120713(oModel, aGrids[nGrid][1])

		If oGrid == Nil .Or. oGrid:Length() == 0
			Loop
		EndIf

		aCampos := F0120707(aGrids[nGrid][2], aCpoFora)

		F0120706(oGrid                , ;
			aGrids[nGrid][2]  , ;
			aGrids[nGrid][3]  , ;
			aGrids[nGrid][4]  , ;
			aGrids[nGrid][5]  , ;
			aGrids[nGrid][6]  , ;
			aGrids[nGrid][7]  , ;
			aCampos           , ;
			@aMens            , ;
			cNumCt            , ;
			cRevisa             )

	Next nGrid

	If Len(aMens) > 0
		U_ApvAudiF15(aMens, cNumCt, "CT", .F., cMotivo, .T.)
	EndIf

Return Nil

/*/{Protheus.doc} F0120704
Retorna a revisão imediatamente anterior à revisão em curso.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param cNumCt, character, Número do contrato
@param cRevisa, character, Revisão em curso
@return character, Revisão anterior
/*/
Static Function F0120704(cNumCt, cRevisa)

	Local cQryTmp  := "" as character
	Local cRetRev  := "" as character

	cQryTmp += "SELECT MAX(CN9_REVISA) AS ULTREVISA FROM " + RetSqlName("CN9") + " CN9 " + CRLF
	cQryTmp += "WHERE CN9_FILIAL = ? AND CN9_NUMERO = ? AND CN9_REVISA <> ? AND CN9.D_E_L_E_T_ = ? " + CRLF
	cQryTmp := ChangeQuery(cQryTmp)

	cRetRev := MPSysExecScalar(cQryTmp, "ULTREVISA", {xFilial("CN9"), cNumCt, cRevisa, " "})

	If Empty(cRetRev)
		cRetRev := Space(TamSX3("CN9_REVISA")[1])
	EndIf

Return cRetRev

/*/{Protheus.doc} F0120705
Apura as divergências do cabeçalho do documento.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oModel, object, Modelo de dados da rotina de contratos
@param aCampos, array, Campos a serem comparados
@param aMens, array, Ocorrências apuradas
@param cNumCt, character, Número do contrato
@param cRevisa, character, Revisão utilizada como base de comparação
@return Nil
/*/
Static Function F0120705(oModel, aCampos, aMens, cNumCt, cRevisa)

	Local aArea   := CN9->(FwGetArea())
	Local oFields := oModel:GetModel("CN9MASTER")
	Local cCampo  := ""
	Local cVar1   := ""
	Local cVar2   := ""
	Local cMens   := ""
	Local uAnt    := Nil
	Local uAtu    := Nil
	Local nCpo    := 0
	Local nPosCpo := 0
	Local nReg    := 0

	CN9->(DbSetOrder(1))

	If !CN9->(DbSeek(xFilial("CN9") + cNumCt + cRevisa))
		CN9->(FwRestArea(aArea))
		Return Nil
	EndIf

	nReg    := CN9->(RecNo())
	aCampos := F0120715(oFields, aCampos)

	For nCpo := 1 To Len(aCampos)

		cCampo  := aCampos[nCpo]
		nPosCpo := CN9->(FieldPos(cCampo))

		If nPosCpo == 0
			Loop
		EndIf

		uAtu := oFields:GetValue(cCampo)

		If uAtu == Nil
			Loop
		EndIf

		uAnt := CN9->(FieldGet(nPosCpo))

		If ValType(uAnt) <> ValType(uAtu) .Or. !F0120714(uAnt, uAtu, cCampo)
			Loop
		EndIf

		cVar1 := F0120709(uAnt)
		cVar2 := F0120709(uAtu)
		cMens := "Alterações do campo " + AllTrim(FwX3Titulo(cCampo)) + " (" + cCampo + ") " + ;
			"Antes : " + cVar1 + " " + "Depois: " + cVar2

		AAdd(aMens, {cMens             , ;
			""                , ;
		nReg              , ;
		"A"               , ;
		cCampo            , ;
		cVar1             , ;
		cVar2             , ;
		RetTitle(cCampo)    })

	Next nCpo

	CN9->(FwRestArea(aArea))

Return Nil

/*/{Protheus.doc} F0120706
Apura as divergências de um grid do modelo de dados, tratando inclusão,
alteração e exclusão de registros.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oGrid, object, Grid do modelo de dados
@param cAlias, character, Alias relacionado ao grid
@param nOrdem, numeric, Ordem de pesquisa utilizada
@param cCpoCtr, character, Campo que armazena o número do contrato
@param cCpoItem, character, Campo que identifica o item na trilha
@param cDescr, character, Descrição do registro tratado
@param cCpoDesc, character, Campo utilizado na descrição da ocorrência
@param aCampos, array, Campos a serem comparados
@param aMens, array, Ocorrências apuradas
@param cNumCt, character, Número do contrato
@param cRevisa, character, Revisão utilizada como base de comparação
@return Nil
/*/
Static Function F0120706(oGrid, cAlias, nOrdem, cCpoCtr, cCpoItem, cDescr, cCpoDesc, aCampos, aMens, cNumCt, cRevisa)

	Local aSaveRows := FwSaveRows()
	Local aArea     := (cAlias)->(FwGetArea())
	Local aDetalhe  := {}
	Local cChave    := ""
	Local cItem     := ""
	Local cMens     := ""
	Local cCampo    := ""
	Local cVar1     := ""
	Local cVar2     := ""
	Local uAnt      := Nil
	Local uAtu      := Nil
	Local nGrid     := 0
	Local nCpo      := 0
	Local nPosCpo   := 0
	Local nReg      := 0

	aCampos := F0120715(oGrid, aCampos)

	(cAlias)->(DbSetOrder(nOrdem))

	For nGrid := 1 To oGrid:Length()

		oGrid:GoLine(nGrid)

		cItem  := F0120710(oGrid, cCpoItem)
		cChave := F0120708(oGrid, cAlias, nOrdem, cCpoCtr, cNumCt, cRevisa)
		nReg   := 0

		If !Empty(cChave) .And. (cAlias)->(DbSeek(cChave))
			nReg := (cAlias)->(RecNo())
		EndIf

		Do Case

			Case oGrid:IsDeleted()

				cMens := "Exclusão de " + cDescr + ": " + F0120709(F0120711(oGrid, cCpoDesc))

				AAdd(aMens, {cMens, cItem, nReg, "E", "", "", cMens, ""})

			Case oGrid:IsInserted()

				aDetalhe := {}

				For nCpo := 1 To Len(aCampos)

					cCampo := aCampos[nCpo]
					uAtu   := oGrid:GetValue(cCampo)

					If uAtu == Nil .Or. Empty(uAtu)
						Loop
					EndIf

					cVar2 := F0120709(uAtu)
					cMens := "Inclusão do campo " + AllTrim(FwX3Titulo(cCampo)) + " (" + cCampo + ") " + ;
						"Antes : " + " " + "Depois: " + cVar2

					AAdd(aDetalhe, {cMens             , ;
						cItem             , ;
					0                 , ;
					"I"               , ;
					cCampo            , ;
					""                , ;
					cVar2             , ;
					RetTitle(cCampo)    })

				Next nCpo

				//Linha em branco do grid nao representa inclusao efetiva
				If Len(aDetalhe) == 0
					Loop
				EndIf

				cMens := "Inclusão de " + cDescr + ": " + F0120709(F0120711(oGrid, cCpoDesc))

				AAdd(aMens, {cMens, cItem, 0, "I", "", "", cMens, ""})

				For nCpo := 1 To Len(aDetalhe)
					AAdd(aMens, aDetalhe[nCpo])
				Next nCpo

			Case nReg > 0

				For nCpo := 1 To Len(aCampos)

					cCampo  := aCampos[nCpo]
					nPosCpo := (cAlias)->(FieldPos(cCampo))

					If nPosCpo == 0
						Loop
					EndIf

					uAtu := oGrid:GetValue(cCampo)

					If uAtu == Nil
						Loop
					EndIf

					uAnt := (cAlias)->(FieldGet(nPosCpo))

					If ValType(uAnt) <> ValType(uAtu) .Or. !F0120714(uAnt, uAtu, cCampo)
						Loop
					EndIf

					cVar1 := F0120709(uAnt)
					cVar2 := F0120709(uAtu)
					cMens := "Alterações do campo " + AllTrim(FwX3Titulo(cCampo)) + " (" + cCampo + ") " + ;
						"Antes : " + cVar1 + " " + "Depois: " + cVar2

					AAdd(aMens, {cMens             , ;
						cItem             , ;
					nReg              , ;
					"A"               , ;
					cCampo            , ;
					cVar1             , ;
					cVar2             , ;
					RetTitle(cCampo)    })

				Next nCpo

		EndCase

	Next nGrid

	(cAlias)->(FwRestArea(aArea))
	FwRestRows(aSaveRows)

Return Nil

/*/{Protheus.doc} F0120707
Retorna os campos de uma tabela que devem ser considerados na trilha.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param cAlias, character, Alias pesquisado
@param aCpoFora, array, Relação de campos desprezados
@return array, Campos considerados
/*/
Static Function F0120707(cAlias, aCpoFora)

	Local aArea   := SX3->(FwGetArea())
	Local aCampos := {}
	Local cCampo  := ""

	SX3->(DbSetOrder(1))

	If SX3->(DbSeek(cAlias))

		While SX3->(!Eof()) .And. AllTrim(SX3->X3_ARQUIVO) == AllTrim(cAlias)

			cCampo := Upper(AllTrim(SX3->X3_CAMPO))

			If CpoUsado(SX3->X3_CAMPO) .And. SX3->X3_CONTEXT <> "V" .And. ;
				aScan(aCpoFora, {|x| x == cCampo}) == 0

				AAdd(aCampos, cCampo)

			EndIf

			SX3->(DbSkip())

		EndDo

	EndIf

	SX3->(FwRestArea(aArea))

Return aCampos

/*/{Protheus.doc} F0120708
Monta a chave de pesquisa da linha corrente do grid a partir da expressão
do índice utilizado.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oGrid, object, Grid do modelo de dados
@param cAlias, character, Alias relacionado ao grid
@param nOrdem, numeric, Ordem de pesquisa utilizada
@param cCpoCtr, character, Campo que armazena o número do contrato
@param cNumCt, character, Número do contrato
@param cRevisa, character, Revisão utilizada como base de comparação
@return character, Chave de pesquisa
/*/
Static Function F0120708(oGrid, cAlias, nOrdem, cCpoCtr, cNumCt, cRevisa)

	Local aCpoChv := {}
	Local cChave  := ""
	Local cExpr   := ""
	Local cCampo  := ""
	Local uValor  := Nil
	Local nCpo    := 0

	cExpr := (cAlias)->(IndexKey(nOrdem))

	If Empty(cExpr)
		Return ""
	EndIf

	cExpr := Upper(StrTran(cExpr, " ", ""))
	cExpr := StrTran(cExpr, "DTOS(", "")
	cExpr := StrTran(cExpr, "STR(" , "")
	cExpr := StrTran(cExpr, "("    , "")
	cExpr := StrTran(cExpr, ")"    , "")

	aCpoChv := StrTokArr(cExpr, "+")

	For nCpo := 1 To Len(aCpoChv)

		cCampo := AllTrim(aCpoChv[nCpo])

		Do Case

			Case "_FILIAL" $ cCampo
				cChave += xFilial(cAlias)

			Case "_REVISA" $ cCampo
				cChave += PadR(cRevisa, TamSX3(cCampo)[1])

			Case cCampo == AllTrim(cCpoCtr)
				cChave += PadR(cNumCt, TamSX3(cCampo)[1])

			Otherwise

				uValor := F0120711(oGrid, cCampo)

				If uValor == Nil
					Return ""
				EndIf

				Do Case
					Case ValType(uValor) == "C"
						cChave += PadR(uValor, TamSX3(cCampo)[1])
					Case ValType(uValor) == "N"
						cChave += StrZero(uValor, TamSX3(cCampo)[1], TamSX3(cCampo)[2])
					Case ValType(uValor) == "D"
						cChave += DtoS(uValor)
					Otherwise
						Return ""
				EndCase

		EndCase

	Next nCpo

Return cChave

/*/{Protheus.doc} F0120709
Converte o conteúdo recebido para o formato apresentado na trilha.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param uValor, variant, Conteúdo a ser convertido
@return character, Conteúdo convertido
/*/
Static Function F0120709(uValor)

	Local cRet := ""

	Do Case
		Case ValType(uValor) == "N"
			cRet := AllTrim(cValToChar(uValor))
		Case ValType(uValor) == "D"
			cRet := DtoC(uValor)
		Case ValType(uValor) == "L"
			cRet := IIf(uValor, "Verdadeiro", "Falso")
		Case ValType(uValor) $ "C|M"
			cRet := AllTrim(uValor)
	EndCase

Return cRet

/*/{Protheus.doc} F0120710
Retorna o identificador do item apresentado na trilha.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oGrid, object, Grid do modelo de dados
@param cCpoItem, character, Campo que identifica o item
@return character, Identificador do item
/*/
Static Function F0120710(oGrid, cCpoItem)

	Local cRet   := ""
	Local uValor := F0120711(oGrid, cCpoItem)

	If uValor <> Nil
		cRet := PadR(F0120709(uValor), TamSX3("ZH_ITEM")[1])
	EndIf

Return cRet

/*/{Protheus.doc} F0120711
Retorna o conteúdo de um campo do modelo de dados, desde que o campo
esteja presente na estrutura.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oModelFld, object, Componente do modelo de dados
@param cCampo, character, Campo pesquisado
@return variant, Conteúdo do campo ou Nil
/*/
Static Function F0120711(oModelFld, cCampo)

	Local aStruct := {}
	Local uRet    := Nil
	Local nPos    := 0

	If oModelFld == Nil .Or. Empty(cCampo)
		Return Nil
	EndIf

	aStruct := oModelFld:GetStruct():GetFields()
	nPos    := aScan(aStruct, {|x| AllTrim(x[3]) == AllTrim(cCampo)})

	If nPos > 0
		uRet := oModelFld:GetValue(cCampo)
	EndIf

Return uRet

/*/{Protheus.doc} F0120712
Retorna a relação de campos que não devem ser apresentados na trilha.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@return array, Relação de campos desprezados
/*/
Static Function F0120712()

	Local aRet   := {}
	Local aToken := {}
	Local cCont  := ""
	Local cCampo := ""
	Local uQtd   := Nil
	Local nQtd   := 0
	Local nPar   := 0
	Local nCpo   := 0

	uQtd := SuperGetMV(PARQTDEPA, .F., QTDEPADRA)

	Do Case
		Case ValType(uQtd) == "N"
			nQtd := uQtd
		Case ValType(uQtd) == "C"
			nQtd := Val(uQtd)
		Otherwise
			nQtd := QTDEPADRA
	EndCase

	If nQtd < 1 .Or. nQtd > Len(SUFPARAM)
		nQtd := QTDEPADRA
	EndIf

	For nPar := 1 To nQtd

		cCont := AllTrim(SuperGetMV(PREFPARAM + SubStr(SUFPARAM, nPar, 1), .F., ""))

		If Empty(cCont)
			Loop
		EndIf

		aToken := StrTokArr(Upper(cCont), "/")

		For nCpo := 1 To Len(aToken)

			cCampo := AllTrim(aToken[nCpo])

			If !Empty(cCampo) .And. aScan(aRet, {|x| x == cCampo}) == 0
				AAdd(aRet, cCampo)
			EndIf

		Next nCpo

	Next nPar

	For nCpo := 1 To Len(aCpoIgnor)
		If aScan(aRet, {|x| x == aCpoIgnor[nCpo]}) == 0
			AAdd(aRet, aCpoIgnor[nCpo])
		EndIf
	Next nCpo

Return aRet

/*/{Protheus.doc} F0120713
Retorna um componente do modelo de dados de forma protegida.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oModel, object, Modelo de dados da rotina de contratos
@param cIdModel, character, Identificador do componente
@return object, Componente do modelo ou Nil
/*/
Static Function F0120713(oModel, cIdModel)

	Local oRet := Nil

	If oModel:GetModel(cIdModel) <> Nil
		oRet := oModel:GetModel(cIdModel)
	EndIf

Return oRet

/*/{Protheus.doc} F0120714
Indica se houve divergência entre o conteúdo gravado e o conteúdo atual.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param uAnt, variant, Conteúdo gravado
@param uAtu, variant, Conteúdo atual
@param cCampo, character, Campo avaliado
@return logical, Indica divergência
/*/
Static Function F0120714(uAnt, uAtu, cCampo)

	Local lRet  := .F.
	Local nDec  := 0

	If ValType(uAtu) == "N"
		nDec := TamSX3(cCampo)[2]
		lRet := NoRound(uAnt, nDec) <> NoRound(uAtu, nDec)
	Else
		lRet := !(F0120709(uAnt) == F0120709(uAtu))
	EndIf

Return lRet

/*/{Protheus.doc} F0120715
Mantém na relação recebida somente os campos presentes na estrutura do
componente do modelo de dados.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 29/07/2026
@param oModelFld, object, Componente do modelo de dados
@param aCampos, array, Campos a serem avaliados
@return array, Campos presentes na estrutura
/*/
Static Function F0120715(oModelFld, aCampos)

	Local aStruct := {}
	Local aRet    := {}
	Local nCpo    := 0

	If oModelFld == Nil
		Return aRet
	EndIf

	aStruct := oModelFld:GetStruct():GetFields()

	For nCpo := 1 To Len(aCampos)
		If aScan(aStruct, {|x| AllTrim(x[3]) == aCampos[nCpo]}) > 0
			AAdd(aRet, aCampos[nCpo])
		EndIf
	Next nCpo

Return aRet

/*/{Protheus.doc} F0120716
Registra na trilha as ocorrências geradas por rotinas que gravam diretamente
na tabela após o encerramento da transação, fora do modelo de dados.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 04/08/2026
@param cNumCt, character, Número do contrato
@param cRevisa, character, Revisão do documento
@param aOcorr, array, Ocorrências no formato {{campo, conteúdo anterior, conteúdo atual}}
@return Nil
/*/
User Function F0120716(cNumCt, cRevisa, aOcorr)

	Local aArea    := SZH->(FwGetArea())
	Local cCampo   := ""
	Local cVar1    := ""
	Local cVar2    := ""
	Local cMens    := ""
	Local cMotivo  := ""
	Local cDocto   := ""
	Local cUsuario := RetCodUsr()
	Local nOcor    := 0

	Default aOcorr := {}

	If Len(aOcorr) == 0
		SZH->(FwRestArea(aArea))
		Return Nil
	EndIf

	cDocto  := Right(AllTrim(cNumCt), TamSX3("ZH_DOCTO")[1])
	cMotivo := F0120717(cDocto, cRevisa)

	For nOcor := 1 To Len(aOcorr)

		cCampo := Upper(AllTrim(aOcorr[nOcor][1]))
		cVar1  := F0120709(aOcorr[nOcor][2])
		cVar2  := F0120709(aOcorr[nOcor][3])

		If Empty(cCampo) .Or. cVar1 == cVar2
			Loop
		EndIf

		cMens := "Alterações do campo " + AllTrim(FwX3Titulo(cCampo)) + " (" + cCampo + ") " + ;
			"Antes : " + cVar1 + " " + "Depois: " + cVar2

		RecLock("SZH", .T.)
		SZH->ZH_FILIAL  := xFilial("SZH")
		SZH->ZH_ORIGEM  := "CT"
		SZH->ZH_DOCTO   := cDocto
		SZH->ZH_ITEM    := ""
		SZH->ZH_REVISAO := cRevisa
		SZH->ZH_OPER    := "A"
		SZH->ZH_CAMPO   := cCampo
		SZH->ZH_INFOANT := cVar1
		SZH->ZH_INFATUA := cVar2
		SZH->ZH_TITULO  := Upper(FwX3Titulo(cCampo))
		SZH->ZH_MOTIVO  := cMotivo
		SZH->ZH_NUMREG  := 0
		SZH->ZH_CODUSU  := cUsuario
		SZH->ZH_DATAI   := Date()
		SZH->ZH_HORAI   := Time()
		SZH->(MsUnlock())

	Next nOcor

	SZH->(FwRestArea(aArea))

Return Nil

/*/{Protheus.doc} F0120717
Retorna o motivo informado na última ocorrência registrada para o documento,
mantendo a coerência da apresentação no histórico.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 04/08/2026
@param cDocto, character, Documento pesquisado
@param cRevisa, character, Revisão do documento
@return character, Motivo registrado
/*/
Static Function F0120717(cDocto, cRevisa)

	Local aArea   := SZH->(FwGetArea())
	Local cQryTmp := "" as character
	Local cRet    := "" as character
	Local uRecno  := Nil
	Local nRecno  := 0

	cQryTmp += "SELECT MAX(R_E_C_N_O_) AS ULTREG FROM " + RetSqlName("SZH") + " SZH " + CRLF
	cQryTmp += "WHERE ZH_FILIAL = ? AND ZH_ORIGEM = ? AND ZH_DOCTO = ? AND ZH_REVISAO = ? " + CRLF
	cQryTmp += "AND SZH.D_E_L_E_T_ = ? " + CRLF
	cQryTmp := ChangeQuery(cQryTmp)

	uRecno := MPSysExecScalar(cQryTmp, "ULTREG", {xFilial("SZH"), "CT", cDocto, cRevisa, " "})

	Do Case
		Case ValType(uRecno) == "N"
			nRecno := uRecno
		Case ValType(uRecno) == "C"
			nRecno := Val(uRecno)
	EndCase

	If nRecno > 0
		SZH->(DbGoTo(nRecno))
		If !SZH->(Eof())
			cRet := SZH->ZH_MOTIVO
		EndIf
	EndIf

	SZH->(FwRestArea(aArea))

Return cRet

/*/{Protheus.doc} F0120718
Informa um campo que deve ser desprezado pela trilha apenas na execução
corrente. Utilizado por rotinas que manipulam o conteúdo do modelo de dados
de forma temporária e registram o resultado final por conta própria.
@type function
@version 12.1.2210
@author Saulo Colpa
@since 04/08/2026
@param cCampo, character, Campo a ser desprezado
@return Nil
/*/
User Function F0120718(cCampo)

	Local cRet := Upper(AllTrim(cCampo))

	If !Empty(cRet) .And. aScan(aCpoIgnor, {|x| x == cRet}) == 0
		AAdd(aCpoIgnor, cRet)
	EndIf

Return Nil
