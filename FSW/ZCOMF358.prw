#Include "Protheus.ch"
#Include "TOTVS.ch"
#Include "FWMVCDef.ch"
#Include "Report.ch"

/*/{Protheus.doc} ZCOMF358
Função para exportar estrutura de importação Excel da tabela CNB
Exporta todos os campos da tabela CNB para facilitar a importação
@type function
@author Leonardo Barboza Ribeiro Leite
@since 02/01/2026
@version 1.0
/*/
User Function ZCOMF358()

	Local oModel		:= FWModelActive()
	Local cContra		:= ""
	Local cRevisa		:= ""
	Local cNumero		:= ""
	Local aCabecalho	:= {}
	Local aDescricoes	:= {}
	Local aItens		:= {}
	Local aCampos		:= {}
	Local nI			:= 0
	Local oFWMsExcel	:= Nil
	Local aArea			:= FWGetArea()
	Local aFields		:= {}
	Local cCampo		:= ""
	Local cArquivo		:= ""
	Local cWorkSheet	:= "Estrutura CNB"
	Local cTituloTab	:= "Dados"
	Local cRoot			:= GetTempPath()
	Local nAlign		:= 0
	Local nFormat		:= 0
	Local cTipo			:= ""
	Local aCamposPrioritarios := {}
	Local aCamposAdicionados := {}
	Local nJ				:= 0
	Local lEncontrado		:= .F.
	Local oModelCNB			:= Nil
	Local nLinha			:= 0
	Local nTotalLinhas		:= 0
	Local aLinhaItem		:= {}
	Local cValorCampo		:= ""
	Local cProduto			:= ""
	Local oStruct			:= Nil
	Local aCamposModelo		:= {}
	Local aCamposDisponiveis	:= {}
	Local nK				:= 0

	// Obtém dados do modelo ativo
	If oModel == Nil
		MsgAlert("Não foi possível identificar o contrato!", "Atenção")
		FWRestArea(aArea)
		Return
	EndIf

	// Verifica se o modelo CN9MASTER existe
	If oModel:GetModel("CN9MASTER") == Nil
		MsgAlert("Modelo CN9MASTER não encontrado!", "Atenção")
		FWRestArea(aArea)
		Return
	EndIf

	cContra := oModel:GetValue("CN9MASTER", "CN9_NUMERO")
	cRevisa := oModel:GetValue("CN9MASTER", "CN9_REVISA")

	// Tenta obter o número da planilha do grid de itens
	If oModel:GetModel("CNBDETAIL") != Nil
		cNumero := oModel:GetValue("CNBDETAIL", "CNB_NUMERO")
	EndIf

	If Empty(cContra)
		MsgAlert("Contrato não identificado!", "Atenção")
		FWRestArea(aArea)
		Return
	EndIf

	// Usa FWSX3Util para obter todos os campos da tabela CNB
	aFields := FWSX3Util():GetAllFields("CNB", .F.) // .F. = não incluir campos virtuais

	// Define ordem prioritária dos campos (devem aparecer primeiro)
	// Inclui variações possíveis dos campos customizados
	aCamposPrioritarios := {"CNB_PRODUT", "CNB_QUANT", "CNB_VLUNIT", "CNB_XOPER", "CNB_XCODCM"}
	aCamposAdicionados := {}

	// Primeiro, adiciona os campos prioritários na ordem especificada
	For nI := 1 To Len(aCamposPrioritarios)
		cCampo := aCamposPrioritarios[nI]
		// Verifica se o campo existe na lista de campos da tabela
		For nJ := 1 To Len(aFields)
			If AllTrim(aFields[nJ]) == cCampo
				// Filtra campos que não devem aparecer
				If cCampo <> "CNB_FILIAL" .And. cCampo <> "D_E_L_E_T_" .And. cCampo <> "R_E_C_N_O_"
					aAdd(aCabecalho, AllTrim(cCampo))
					aAdd(aDescricoes, GetSX3Cache(cCampo, "X3_TITULO"))
					aAdd(aCampos, cCampo)
					aAdd(aCamposAdicionados, cCampo)
				EndIf
				Exit
			EndIf
		Next nJ
	Next nI

	// Depois, adiciona os demais campos que não estão na lista prioritária
	For nI := 1 To Len(aFields)
		cCampo := AllTrim(aFields[nI])

		// Filtra campos que não devem aparecer
		If cCampo <> "CNB_FILIAL" .And. cCampo <> "D_E_L_E_T_" .And. cCampo <> "R_E_C_N_O_"
			// Verifica se o campo já foi adicionado
			lEncontrado := .F.
			For nJ := 1 To Len(aCamposAdicionados)
				If aCamposAdicionados[nJ] == cCampo
					lEncontrado := .T.
					Exit
				EndIf
			Next nJ
			
			// Se não foi adicionado, adiciona agora
			If !lEncontrado
				aAdd(aCabecalho, AllTrim(cCampo))
				aAdd(aDescricoes, GetSX3Cache(cCampo, "X3_TITULO"))
				aAdd(aCampos, cCampo)
			EndIf
		EndIf
	Next nI

	// Obtém o modelo CNBDETAIL para exportar os itens
	oModelCNB := oModel:GetModel("CNBDETAIL")
	
	// Se o modelo CNBDETAIL existir, exporta os itens do grid
	If oModelCNB != Nil
		// Obtém a estrutura do modelo para verificar quais campos existem
		oStruct := oModelCNB:GetStruct()
		aCamposModelo := oStruct:GetFields()
		aCamposDisponiveis := {}
		
		// Cria array com os nomes dos campos disponíveis no modelo
		For nK := 1 To Len(aCamposModelo)
			If ValType(aCamposModelo[nK]) == "A" .And. Len(aCamposModelo[nK]) >= 3
				aAdd(aCamposDisponiveis, Upper(AllTrim(aCamposModelo[nK][3])))
			EndIf
		Next nK
		
		nTotalLinhas := oModelCNB:Length()
		
		// Percorre todas as linhas do grid
		For nLinha := 1 To nTotalLinhas
			oModelCNB:GoLine(nLinha)
			
			// Verifica se a linha não está deletada
			If !oModelCNB:IsDeleted()
				// Verifica se a linha não está vazia (verifica o campo CNB_PRODUT)
				// Verifica se o campo existe antes de obter o valor
				If aScan(aCamposDisponiveis, {|x| x == "CNB_PRODUT"}) > 0
					cProduto := AllTrim(oModelCNB:GetValue("CNB_PRODUT"))
				Else
					cProduto := ""
				EndIf
				
				If !Empty(cProduto)
					// Linha não está vazia, adiciona os valores dos campos
					aAdd(aLinhaItem, {})
					
					// Para cada campo do cabeçalho, obtém o valor correspondente do grid
					For nI := 1 To Len(aCampos)
						cCampo := aCampos[nI]
						
						// Verifica se o campo existe no modelo antes de obter o valor
						If aScan(aCamposDisponiveis, {|x| x == Upper(AllTrim(cCampo))}) > 0
							// Obtém o valor do campo no grid
							Begin Sequence
								cValorCampo := oModelCNB:GetValue(cCampo)
							Recover
								cValorCampo := ""
							End Sequence
						Else
							// Campo não existe no grid, deixa em branco
							// Na importação, só serão atualizados os campos que tiverem valor
							cValorCampo := ""
						EndIf
						
						// Converte para string se necessário
						If ValType(cValorCampo) == "N"
							cValorCampo := cValToChar(cValorCampo)
						ElseIf ValType(cValorCampo) == "D"
							cValorCampo := DtoS(cValorCampo)
						ElseIf ValType(cValorCampo) != "C"
							cValorCampo := cValToChar(cValorCampo)
						EndIf
						
						// Adiciona o valor à linha
						aAdd(aLinhaItem[Len(aLinhaItem)], AllTrim(cValorCampo))
					Next nI
				EndIf
			EndIf
		Next nLinha
		
		// Se não encontrou nenhum item, adiciona uma linha vazia como exemplo
		If Len(aLinhaItem) == 0
			aAdd(aLinhaItem, {})
			For nI := 1 To Len(aCampos)
				aAdd(aLinhaItem[1], "")
			Next nI
		EndIf
		
		aItens := aLinhaItem
	Else
		// Se não houver modelo CNBDETAIL, adiciona apenas uma linha vazia de exemplo
		aItens := {Array(Len(aCabecalho))}
		For nI := 1 To Len(aCabecalho)
			aItens[1][nI] := ""
		Next nI
	EndIf

	// Define nome do arquivo como .xls
	cArquivo := "Estrutura_Importacao_CNB_" + StrTran(DtoS(Date()), "/", "") + "_" + StrTran(Time(), ":", "-") + ".xls"

	// usando o FWMSExcel para gerar o arquivo Excel pois nao esta funcionando a classe para geracao de xlsx
	oFWMsExcel := FWMSExcel():New()

	//Criando a aba da planilha
	oFWMsExcel:AddworkSheet(cWorkSheet)

	//Criando a Tabela e as colunas
	oFWMsExcel:AddTable(cWorkSheet, cTituloTab)

	// Criando Colunas com formatação adequada (baseado nas descrições, mas o tipo é do campo real)
	For nI := 1 To Len(aCabecalho)
		nAlign  := 1 // 1 - LEFT (padrão)
		nFormat := 1 // 1 - GENERAL (padrão)
		
		// Verifica o tipo do campo no SX3 para definir formatação
		cCampo := aCampos[nI]
		If !Empty(cCampo)
			cTipo := GetSX3Cache(cCampo, "X3_TIPO")
			If cTipo == "D" // Data
				nAlign  := 2 // CENTER
				nFormat := 4 // DATE
			ElseIf cTipo == "N" // Numérico
				nAlign  := 3 // RIGHT
				nFormat := 2 // NUMBER
			EndIf
		EndIf
		
		// Adiciona a coluna usando a descrição como título da coluna no Excel
		oFWMsExcel:AddColumn(cWorkSheet, cTituloTab, aDescricoes[nI], nAlign, nFormat, .F.)
	Next nI
	
	// Linha 3: Nomes dos campos (CNB_*)
	oFWMsExcel:AddRow(cWorkSheet, cTituloTab, aCabecalho)
	
	if len(aItens) > 0
		// Adiciona as linhas de dados (itens do grid)
		For nI := 1 To Len(aItens)
			oFWMsExcel:AddRow(cWorkSheet, cTituloTab, aItens[nI])
		Next nI
	endif

	//Ativando o arquivo e gerando o xml
	oFWMsExcel:Activate()
	oFWMsExcel:GetXMLFile(cRoot + cArquivo)

	CpyT2S( cRoot + cArquivo, "\temp\" )

	//Abrindo o excel e abrindo o arquivo xml
	// If GetRemoteType() == 1 .Or. GetRemoteType() == 2 // Verifica se é WEB ou Desktop
	// 	If CPYS2TW(cRoot + cArquivo, .T.) == 0   // WEB
	// 	Endif
	// Else
	if CpyS2T( "\temp\" + cArquivo, GetTempPath() )
		ShellExecute("open", GetTempPath() + cArquivo, "", "", 1)
	endif
	// Endif

	FWRestArea(aArea)

Return

