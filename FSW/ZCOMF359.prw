#Include "Protheus.ch"
#Include "TOTVS.ch"
#Include "FWMVCDef.ch"

/*/{Protheus.doc} ZCOMF359
Função para importar itens da tabela CNB a partir de arquivo Excel
Valida campos obrigatórios e grava os itens no grid
@type function
@author Leonardo Barboza Ribeiro Leite
@since 02/01/2026
@version 1.0
/*/
User Function ZCOMF359()

	Local oModel		:= FWModelActive()
	Local oModelCNB		:= Nil
	Local cContra		:= ""
	Local cRevisa		:= ""
	Local cNumero		:= ""
	Local cArquivo		:= ""
	Local aCabecalho	:= {}
	Local aItens		:= {}
	Local aArea			:= FWGetArea()
	Local nPosProd		:= 0
	Local nPosQuant		:= 0
	Local nPosVlUnit	:= 0
	Local nPosTpOper	:= 0
	Local nPosComprad	:= 0
	Local aLogErro		:= {}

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
	oModelCNB := oModel:GetModel("CNBDETAIL")
	oModelCNB:SetMaxLine(1500)
	If oModelCNB != Nil
		cNumero := oModel:GetValue("CNBDETAIL", "CNB_NUMERO")
	EndIf

	If Empty(cContra)
		MsgAlert("Contrato não identificado!", "Atenção")
		FWRestArea(aArea)
		Return
	EndIf

	cArquivo := CGetFile('Arquivos XLSX|*.xlsx|Arquivos XLS|*.xls', "Selecione Arquivo de Importação", 0, , .T., GETF_LOCALHARD, .T.)

	// Remove quebras de linha e espaços do resultado
	cArquivo := AllTrim(StrTran(cArquivo, CRLF, ""))
	cArquivo := AllTrim(StrTran(cArquivo, Chr(10), ""))
	cArquivo := AllTrim(StrTran(cArquivo, Chr(13), ""))

	If Empty(cArquivo)
		FWRestArea(aArea)
		Return
	EndIf

	// Lê o Excel usando a classe YExcel (funciona em Windows e HTML)
	If !fLerExcelYExcel(cArquivo, @aCabecalho, @aItens)
		MsgAlert("Erro ao ler arquivo Excel. Verifique se o arquivo está acessível.", "Erro")
		FWRestArea(aArea)
		Return
	EndIf

	If Empty(aCabecalho) .Or. Empty(aItens)
		MsgAlert("Arquivo vazio ou sem dados!", "Atenção")
		FWRestArea(aArea)
		Return
	EndIf

	// Identifica posições dos campos obrigatórios no cabeçalho
	nPosProd := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "CODIGO DE PRODUTOS|CNB_PRODUT|PRODUTO|CODIGO PRODUTO|COD PRODUTO"})
	nPosQuant := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "QUANTIDADE|CNB_QUANT|QTD|QTDE"})
	nPosVlUnit := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "VLR UNITARIO|CNB_VLUNIT|VALOR UNITARIO|VL UNIT|VLR UNIT"})
	nPosTpOper := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "TIPO DE OPERACAO|CNB_XOPER|CNB_TPOPER|TIPO OPERACAO|TP OPER"})
	nPosComprad := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "CODIGO DE COMPRADOR|CNB_XCODCM|COMPRADOR|COD COMPRADOR"})

	// Valida campos obrigatórios
	If nPosProd == 0
		AutoGrLog("Campo 'Código de Produtos' não encontrado no cabeçalho!")
	EndIf

	If nPosQuant == 0
		AutoGrLog("Campo 'Quantidade' não encontrado no cabeçalho!")
	EndIf

	If nPosVlUnit == 0
		AutoGrLog("Campo 'Vlr Unitário' não encontrado no cabeçalho!")
	EndIf

	If nPosTpOper == 0
		AutoGrLog("Campo 'Tipo de Operação' não encontrado no cabeçalho!")
	EndIf

	If nPosComprad == 0
		AutoGrLog("Campo 'Código de Comprador' não encontrado no cabeçalho!")
	EndIf

	// Verifica se houve erros de cabeçalho
	aLogErro := GetAutoGRLog()
	If Len(aLogErro) > 0
		MostraErro()
		FWRestArea(aArea)
		Return
	EndIf

	// Processa a importação
	Processa({|| fProcessaImportacao(oModel, oModelCNB, aCabecalho, aItens, cContra, cRevisa, cNumero)}, "Importando itens...")

	FWRestArea(aArea)

Return

/*/{Protheus.doc} fProcessaImportacao
Processa a importação dos itens do Excel para o grid CNB
@type function
@author Leonardo Barboza Ribeiro Leite
@since 02/01/2026
@version 1.0
/*/
Static Function fProcessaImportacao(oModel, oModelCNB, aCabecalho, aItens, cContra, cRevisa, cNumero)
	Local nI                := 0
	Local nJ                := 0
	Local cProduto          := ""
	Local nQuant            := 0
	Local nVlUnit           := 0
	Local cTpOper           := ""
	Local cComprad          := ""
	Local cCampo            := ""
	Local nItem             := 0
	Local nTotLinhas        := Len(aItens)
	Local aLogErro          := {}
	Local nPosProd          := 0
	Local nPosQuant         := 0
	Local nPosVlUnit        := 0
	Local nPosTpOper        := 0
	Local nPosComprad       := 0
	Local nQtdErro			:= 0
	// Variáveis para busca de produto via query
	Local lProdutoEncontrado := .F.
	Local cAliasQry          := ""
	Local cProdutoTrim       := ""
	Local nRecnoSB1          := 0
	// Variáveis para gerenciar linhas do grid
	Local nLengthAtual       := 0
	// Variáveis para verificação de revisão
	Local lEmRevisao         := .F.
	Local cTipoRevisao       := ""
	Local cProdutoGrid       := ""
	Local nLinhaEncontrada   := 0
	Local lLinhaEncontrada   := .F.
	//Tipo de contrato
	Local cCTRFIX			:= POSICIONE("CN1", 1, xFilial("CN1")+M->CN9_TPCTO+"1", "CN1_CTRFIX")
	Local cCN0TIPO			:= POSICIONE("CN0", 1, xFilial("CN0")+M->CN9_TIPREV, "CN0_TIPO")
	//Variáveis para controle de inclusão de linha em revisão
	Local nIndXAlter		:= fGetIndCab(aCabecalho, "CNB_XALTER") //Indice o campo CNB_XALTER
	Local nCountIncRevis	:= 0

	// Verifica se está em modo de revisão
	cTipoRevisao := A300GTpRev()
	lEmRevisao := !Empty(cTipoRevisao)

	//para inclusao de linha no grid é obrigatorio o preenchimento de tipo de revisão
	if empty(M->CN9_TIPREV) .AND. lEmRevisao
		alert('Preencha o tipo de revisao.')
		Return
	endif 

	// Obtém o modelo CNB se não foi passado
	If oModelCNB == Nil
		oModelCNB := oModel:GetModel("CNBDETAIL")
	EndIf

	If oModelCNB == Nil
		MsgAlert("Não foi possível acessar o grid de itens!", "Erro")
		Return .F.
	EndIf

	if !cCTRFIX $ "1|3"
		MsgAlert("Tipo de contrato não mapeado para importação, somente CN1_CTRFIX 1 e 3!", "Erro")
		Return .F.
	endif

	// Identifica posições dos campos obrigatórios no cabeçalho
	nPosProd := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "CODIGO DE PRODUTOS|CNB_PRODUT|PRODUTO|CODIGO PRODUTO|COD PRODUTO"})
	nPosQuant := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "QUANTIDADE|CNB_QUANT|QTD|QTDE"})
	nPosVlUnit := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "VLR UNITARIO|CNB_VLUNIT|VALOR UNITARIO|VL UNIT|VLR UNIT"})
	nPosTpOper := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "TIPO DE OPERACAO|CNB_XOPER|CNB_TPOPER|TIPO OPERACAO|TP OPER"})
	nPosComprad := aScan(aCabecalho, {|x| Upper(AllTrim(x)) $ "CODIGO DE COMPRADOR|CNB_XCODCM|COMPRADOR|COD COMPRADOR"})

	// Valida campos obrigatórios
	If nPosProd == 0
		AutoGrLog("Campo 'Código de Produtos' não encontrado no cabeçalho!")
	EndIf
	
	If nPosQuant == 0 
		AutoGrLog("Campo 'Quantidade' não encontrado no cabeçalho!")
	EndIf
	
	If nPosVlUnit == 0
		AutoGrLog("Campo 'Vlr Unitário' não encontrado no cabeçalho!")
	EndIf

	If nPosTpOper == 0
		AutoGrLog("Campo 'Tipo de Operação' não encontrado no cabeçalho!")
	EndIf

	If nPosComprad == 0
		AutoGrLog("Campo 'Código de Comprador' não encontrado no cabeçalho!")
	EndIf

	// Verifica se houve erros de cabeçalho e exibe antes de continuar
	aLogErro := GetAutoGRLog()
	If Len(aLogErro) > 0
		MostraErro()
		Return .F.
	EndIf

	ProcRegua(nTotLinhas)

	oModelCNB:GoLine(oModelCNB:Length()) //posiciono no final do grid

	// obtem o proximo item do grid
	if !Empty( oModelCNB:GetValue("CNB_ITEM") ) .and.;
			Empty( oModelCNB:GetValue("CNB_PRODUT") ) .and.;
			!oModelCNB:IsDeleted()

		nItem := val(oModelCNB:GetValue("CNB_ITEM"))

	else
		nItem := val(oModelCNB:GetValue("CNB_ITEM")) + 1
	endif

	DbSelectArea("SB1")
	SB1->(DbSetOrder(1))

	For nI := 1 To nTotLinhas

		IncProc("Processando linha " + cValToChar(nI) + " de " + cValToChar(nTotLinhas) + "...")

		// Valida campos obrigatórios
		If Len(aItens[nI]) < nPosProd
			AutoGrLog("Linha " + cValToChar(nI) + ": Dados incompletos!")
			Loop
		EndIf

		cProduto := AllTrim(aItens[nI][nPosProd])
		nQuant := Val(aItens[nI][nPosQuant])
		nVlUnit := Val(aItens[nI][nPosVlUnit])
		cTpOper := AllTrim(aItens[nI][nPosTpOper])
		cComprad := AllTrim(aItens[nI][nPosComprad])

		// Validações
		If Empty(cProduto)
			AutoGrLog("Linha " + cValToChar(nI) + ": Código de Produto não informado!")
			nQtdErro++
			Loop
		EndIf
		
		If nQuant <= 0 .AND. cCTRFIX == "1"
			AutoGrLog("Linha " + cValToChar(nI) + ": Quantidade deve ser maior que zero!")
			nQtdErro++
			Loop
		EndIf
		
		If nVlUnit <= 0
			AutoGrLog("Linha " + cValToChar(nI) + ": Valor Unitário deve ser maior que zero!")
			nQtdErro++
			Loop
		EndIf

		If Empty(cTpOper)
			AutoGrLog("Linha " + cValToChar(nI) + ": Tipo de Operação não informado!")
			nQtdErro++
			Loop
		EndIf

		If Empty(cComprad)
			AutoGrLog("Linha " + cValToChar(nI) + ": Código de Comprador não informado!")
			nQtdErro++
			Loop
		EndIf

		// Valida se produto existe
		// Primeiro tenta busca direta (mais rápida)
		lProdutoEncontrado := .F.
		If SB1->(DbSeek(xFilial("SB1") + cProduto))
			lProdutoEncontrado := .T.
		Else
			// Se não encontrou, tenta via query (pode ter espaços no código)
			cAliasQry := GetNextAlias()
			cProdutoTrim := AllTrim(cProduto)
			nRecnoSB1 := 0

			BeginSql Alias cAliasQry
				SELECT R_E_C_N_O_
				FROM %Table:SB1% SB1
				WHERE SB1.B1_FILIAL = %Exp:xFilial("SB1")%
					AND SB1.%NotDel%
					AND LTRIM(RTRIM(SB1.B1_COD)) = %Exp:cProdutoTrim%
				ORDER BY SB1.B1_COD
			EndSql

			If (cAliasQry)->(!Eof())
				// Encontrou via query, obtém o R_E_C_N_O_ e posiciona no registro
				nRecnoSB1 := (cAliasQry)->R_E_C_N_O_
				DbSelectArea("SB1")
				SB1->(DbGoTo(nRecnoSB1))
				lProdutoEncontrado := .T.
			EndIf

			(cAliasQry)->(DbCloseArea())
		EndIf

		If !lProdutoEncontrado
			AutoGrLog("Linha " + cValToChar(nI) + ": Produto " + cProduto + " não encontrado!")
			nQtdErro++
			Loop // Continua processando as demais linhas, não interrompe
		EndIf

		// Se estiver em revisão, busca a linha existente pelo produto
		If lEmRevisao
			// Busca linha existente pelo produto
			lLinhaEncontrada := .F.
			nLinhaEncontrada := 0
			////////////////////////////////////
			//Inicio inclusao de linha em revisao
			//Fábio Andrade 15/01/2026
			////////////////////////////////////
			if aItens[nI][nIndXAlter] == "I" //Inclusão de linha
				//fIncLinGrd(nRecnoSB1, cProduto, nVlUnit, nQuant, cTpOper, cComprad,nPosProd, nPosQuant, nPosVlUnit, nPosTpOper, nPosComprad, aCabecalho)
				oModelCNB:GoLine(oModelCNB:Length()) //posiciono no final do grid
				// obtem o proximo item do grid
				if !Empty( oModelCNB:GetValue("CNB_ITEM") ) .and.;
					Empty( oModelCNB:GetValue("CNB_PRODUT") ) .and.;
					!oModelCNB:IsDeleted()
					nItem := val(oModelCNB:GetValue("CNB_ITEM"))
				else
					nItem := val(oModelCNB:GetValue("CNB_ITEM")) + 1
				endif
				oModelCNB:AddLine()
				//Reponterar em SB1
				DbSelectArea("SB1")
				if nRecnoSB1 > 0 
					SB1->(DbGoTo(nRecnoSB1))
				else
					SB1->(DbSeek(xFilial("SB1") + cProduto))
				endif
				
				// Carrega valores obrigatórios
				// Usa LoadValue para campos que não precisam disparar gatilhos
				oModelCNB:LoadValue("CNB_ITEM", StrZero(nItem, tamSX3("CNB_ITEM")[1]))
				// Usa SetValue para campos que têm gatilhos padrões (dispara gatilhos automaticamente)
				oModelCNB:SetValue("CNB_PRODUT", SB1->B1_COD) // Dispara gatilho para buscar descrição, unidade, etc.
				// Carrega descrição manualmente (já foi buscada pelo gatilho, mas garante)
				oModelCNB:LoadValue("CNB_DESCRI", substr(SB1->B1_DESC,1, tamSX3("CNB_DESCRI")[1]))
				// Usa SetValue para campos que podem ter gatilhos
				oModelCNB:SetValue("CNB_VLUNIT", nVlUnit)
				// Calcula e carrega valor total (não precisa disparar gatilho)
				Do Case
					Case cCTRFIX == "1"
						oModelCNB:SetValue("CNB_QUANT", nQuant)
						oModelCNB:LoadValue("CNB_VLTOT", nQuant * nVlUnit)
					Case cCTRFIX == "2"
					Case cCTRFIX == "3"
				EndCase
				// Carrega campos customizados se existirem (Tipo Operação, Comprador)
				// Estes campos podem ser customizados (CNB_XOPER, CNB_XCODCM)
				// Tenta carregar diretamente - se o campo não existir, o SetValue simplesmente não fará nada
				If !Empty(cTpOper)
					oModelCNB:SetValue("CNB_XOPER", cTpOper)
					if oModelCNB:GetValue("CNB_XOPER") != cTpOper
						oModelCNB:loadValue("CNB_XOPER", cTpOper)
					EndIf
				EndIf

				If !Empty(cComprad)
					oModelCNB:SetValue("CNB_XCODCM", cComprad)
				EndIf

				// Carrega outros campos padrão se existirem no cabeçalho
				For nJ := 1 To Len(aCabecalho)
					If nJ == nPosProd .Or. nJ == nPosQuant .Or. nJ == nPosVlUnit .Or. nJ == nPosTpOper .Or. nJ == nPosComprad
						Loop // Já processados acima
					EndIf

					If Len(aItens[nI]) < nJ
						Loop
					EndIf

					cCampo := Upper(AllTrim(aCabecalho[nJ]))

					// Mapeia campos conhecidos
					Do Case
					Case cCampo $ "CNB_CC|CENTRO DE CUSTO|CC|CUSTO"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CC", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_CONTA|CONTA CONTABIL|CONTA"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CONTA", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_ITEMCT|ITEM CONTA|ITEMCT"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_ITEMCT", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_CLVL|CLASSE VALOR|CLVL"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CLVL", AllTrim(aItens[nI][nJ]))
						EndIf
					otherwise
						If !Empty(aItens[nI][nJ])
							//Tratamento de campo data
							if TamSX3(cCampo)[3] == "D"
								oModelCNB:LoadValue(cCampo, fStrData(AllTrim(aItens[nI][nJ])))
							else
								oModelCNB:LoadValue(cCampo, AllTrim(aItens[nI][nJ]))
							endif
						EndIf
					EndCase
				Next nJ
				//mostra o alerta de erro da TES não informada ou não encontrada com o tipo de operação
				if Empty(oModelCNB:GetValue("CNB_TE"))
					AutoGrLog("Linha " + cValToChar(nI) + ": TES não informado ou não encontrado com o tipo de operação: " + cTpOper)
				EndIf
				nCountIncRevis++
				loop //seguir para proxima linha de itens
				////////////////////////////////////
				//Fim inclusao de linha em revisao//
				////////////////////////////////////
			else //Alteração de linha
				// Percorre todas as linhas do grid para encontrar o produto
				For nLinhaEncontrada := 1 To oModelCNB:Length() - nCountIncRevis
					oModelCNB:GoLine(nLinhaEncontrada)

					// Se a linha não está deletada e o produto corresponde
					If !oModelCNB:IsDeleted()
						cProdutoGrid := AllTrim(oModelCNB:GetValue("CNB_PRODUT"))

						// Compara produtos (pode ter espaços)
						If AllTrim(SB1->B1_COD) == cProdutoGrid
							lLinhaEncontrada := .T.
							Exit // Encontrou a linha
						EndIf
					EndIf
				Next nLinhaEncontrada

				// Se não encontrou a linha, registra erro e continua
				If !lLinhaEncontrada
					AutoGrLog("Linha " + cValToChar(nI) + ": Produto " + cProduto + " não existe na revisão atual! Em revisão, não é permitido adicionar novos produtos.")
					Loop // Continua processando as demais linhas
				EndIf

				// Posiciona na linha encontrada
				oModelCNB:GoLine(nLinhaEncontrada)

				// Verifica se o produto da linha corresponde (não pode alterar produto em revisão)
				cProdutoGrid := AllTrim(oModelCNB:GetValue("CNB_PRODUT"))
				If AllTrim(SB1->B1_COD) != cProdutoGrid
					AutoGrLog("Linha " + cValToChar(nI) + ": Não é permitido alterar o produto em revisão! Produto da linha: " + cProdutoGrid + ", Produto do Excel: " + cProduto)
					Loop // Continua processando as demais linhas
				EndIf

			endif
			
			// Em revisão: atualiza TODOS os campos EXCETO CNB_ITEM e CNB_PRODUT
			// Usa SetValue para campos que podem ter gatilhos
			if cCN0TIPO == "C"
				oModelCNB:SetValue("CNB_VLUNIT", nVlUnit)
			endif

			// Calcula e carrega valor total
			Do Case
				Case cCTRFIX == "1"
					oModelCNB:SetValue("CNB_QUANT", nQuant)
					oModelCNB:LoadValue("CNB_VLTOT", nQuant * nVlUnit)
				Case cCTRFIX == "3"
					//oModelCNB:LoadValue("CNB_VLTOT", 0)
			EndCase
			
			// Carrega campos customizados (Tipo Operação, Comprador)
			If !Empty(cTpOper)
				oModelCNB:SetValue("CNB_XOPER", cTpOper)
				if oModelCNB:GetValue("CNB_XOPER") != cTpOper
					oModelCNB:loadValue("CNB_XOPER", cTpOper)
				EndIf
			EndIf

			If !Empty(cComprad)
				oModelCNB:SetValue("CNB_XCODCM", cComprad)
			EndIf

			// Carrega outros campos padrão se existirem no cabeçalho (exceto CNB_ITEM e CNB_PRODUT)
			For nJ := 1 To Len(aCabecalho)
				If nJ == nPosProd .Or. nJ == nPosQuant .Or. nJ == nPosVlUnit .Or. nJ == nPosTpOper .Or. nJ == nPosComprad
					Loop // Já processados acima
				EndIf

				If Len(aItens[nI]) < nJ
					Loop
				EndIf

				cCampo := Upper(AllTrim(aCabecalho[nJ]))

				if Empty(cCampo)
					Loop
				endif

				// Em revisão, NÃO permite alterar CNB_ITEM e CNB_PRODUT
				If cCampo == "CNB_ITEM" .Or. cCampo == "CNB_PRODUT" .Or. cCampo $ "ITEM|PRODUTO|CODIGO DE PRODUTOS|COD PRODUTO"
					Loop // Pula estes campos em revisão
				EndIf

				// Mapeia campos conhecidos
				Do Case
				Case cCampo $ "CNB_CC|CENTRO DE CUSTO|CC|CUSTO"
					If !Empty(aItens[nI][nJ])
						oModelCNB:LoadValue("CNB_CC", AllTrim(aItens[nI][nJ]))
					EndIf
				Case cCampo $ "CNB_CONTA|CONTA CONTABIL|CONTA"
					If !Empty(aItens[nI][nJ])
						oModelCNB:LoadValue("CNB_CONTA", AllTrim(aItens[nI][nJ]))
					EndIf
				Case cCampo $ "CNB_ITEMCT|ITEM CONTA|ITEMCT"
					If !Empty(aItens[nI][nJ])
						oModelCNB:LoadValue("CNB_ITEMCT", AllTrim(aItens[nI][nJ]))
					EndIf
				Case cCampo $ "CNB_CLVL|CLASSE VALOR|CLVL"
					If !Empty(aItens[nI][nJ])
						oModelCNB:LoadValue("CNB_CLVL", AllTrim(aItens[nI][nJ]))
					EndIf
				Case cCampo $ "CNB_DESCRI|DESCRICAO|DESCRIÇÃO"
					If !Empty(aItens[nI][nJ])
						oModelCNB:LoadValue("CNB_DESCRI", AllTrim(aItens[nI][nJ]))
					EndIf
				otherwise
					// Tenta carregar qualquer outro campo que não seja CNB_ITEM ou CNB_PRODUT
					If (!Empty(aItens[nI][nJ]) .And. cCampo != "CNB_ITEM" .And. cCampo != "CNB_PRODUT")
						//Tratamento de campo data
						if TamSX3(cCampo)[3] == "D"
							oModelCNB:LoadValue(cCampo, fStrData(AllTrim(aItens[nI][nJ])))
						else
							oModelCNB:LoadValue(cCampo, AllTrim(aItens[nI][nJ]))
						endif
					//atualizar uma data em branco na revisão quando já estiver preenchido
					elseif Empty(aItens[nI][nJ]) .AND. TamSX3(cCampo)[3] == "D" .AND. LEFT(cCampo, 5) == "CNB_X" 
						oModelCNB:LoadValue(cCampo, fStrData(AllTrim(aItens[nI][nJ])))
					EndIf
				EndCase
			Next nJ

		Else
			// Modo normal: pode adicionar novas linhas
			nLengthAtual := oModelCNB:Length()

			// Vai para a linha atual (pode ser uma linha vazia reutilizada ou uma nova)
			oModelCNB:GoLine(nLengthAtual)

			// Verifica se a linha atual está vazia (sem produto) e não está deletada
			// Se não estiver vazia ou estiver deletada, precisa adicionar uma nova linha
			If oModelCNB:IsDeleted() .or.;
					(!Empty(oModelCNB:GetValue("CNB_PRODUT")) .and.;
					!oModelCNB:IsDeleted())
				oModelCNB:AddLine()
				nLengthAtual++
				//Reponterar em SB1
				DbSelectArea("SB1")
				if nRecnoSB1 > 0 
					SB1->(DbGoTo(nRecnoSB1))
				else
					SB1->(DbSeek(xFilial("SB1") + cProduto))
				endif
			EndIf

			// Verifica se está na linha correta antes de preencher
			If nLengthAtual == oModelCNB:GetLine()

				// Carrega valores obrigatórios
				// Usa LoadValue para campos que não precisam disparar gatilhos
				oModelCNB:LoadValue("CNB_ITEM", StrZero(nItem, tamSX3("CNB_ITEM")[1]))

				// Usa SetValue para campos que têm gatilhos padrões (dispara gatilhos automaticamente)
				oModelCNB:SetValue("CNB_PRODUT", SB1->B1_COD) // Dispara gatilho para buscar descrição, unidade, etc.

				// Carrega descrição manualmente (já foi buscada pelo gatilho, mas garante)
				oModelCNB:LoadValue("CNB_DESCRI", substr(SB1->B1_DESC,1, tamSX3("CNB_DESCRI")[1]))

				// Usa SetValue para campos que podem ter gatilhos
				oModelCNB:SetValue("CNB_VLUNIT", nVlUnit)

				// Calcula e carrega valor total (não precisa disparar gatilho)
				Do Case
					Case cCTRFIX == "1"
						oModelCNB:SetValue("CNB_QUANT", nQuant)
						oModelCNB:LoadValue("CNB_VLTOT", nQuant * nVlUnit)
					Case cCTRFIX == "3"
						//oModelCNB:LoadValue("CNB_VLTOT", 0)
				EndCase

				// Carrega campos customizados se existirem (Tipo Operação, Comprador)
				// Estes campos podem ser customizados (CNB_XOPER, CNB_XCODCM)
				// Tenta carregar diretamente - se o campo não existir, o SetValue simplesmente não fará nada
				If !Empty(cTpOper)
					oModelCNB:SetValue("CNB_XOPER", cTpOper)
					if oModelCNB:GetValue("CNB_XOPER") != cTpOper
						oModelCNB:loadValue("CNB_XOPER", cTpOper)
					EndIf
				EndIf

				If !Empty(cComprad)
					oModelCNB:SetValue("CNB_XCODCM", cComprad)
				EndIf

				// Carrega outros campos padrão se existirem no cabeçalho
				For nJ := 1 To Len(aCabecalho)
					If nJ == nPosProd .Or. nJ == nPosQuant .Or. nJ == nPosVlUnit .Or. nJ == nPosTpOper .Or. nJ == nPosComprad
						Loop // Já processados acima
					EndIf

					If Len(aItens[nI]) < nJ
						Loop
					EndIf

					cCampo := Upper(AllTrim(aCabecalho[nJ]))

					// Mapeia campos conhecidos
					Do Case
					Case cCampo $ "CNB_CC|CENTRO DE CUSTO|CC|CUSTO"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CC", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_CONTA|CONTA CONTABIL|CONTA"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CONTA", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_ITEMCT|ITEM CONTA|ITEMCT"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_ITEMCT", AllTrim(aItens[nI][nJ]))
						EndIf
					Case cCampo $ "CNB_CLVL|CLASSE VALOR|CLVL"
						If !Empty(aItens[nI][nJ])
							oModelCNB:LoadValue("CNB_CLVL", AllTrim(aItens[nI][nJ]))
						EndIf
					otherwise
						If !Empty(aItens[nI][nJ])
							//Tratamento de campo data
							if TamSX3(cCampo)[3] == "D"
								oModelCNB:LoadValue(cCampo, fStrData(AllTrim(aItens[nI][nJ])))
							else
								oModelCNB:LoadValue(cCampo, AllTrim(aItens[nI][nJ]))
							endif
						EndIf
					EndCase
				Next nJ

				//mostra o alerta de erro da TES não informada ou não encontrada com o tipo de operação
				if Empty(oModelCNB:GetValue("CNB_TE"))
					AutoGrLog("Linha " + cValToChar(nI) + ": TES não informado ou não encontrado com o tipo de operação: " + cTpOper)
				EndIf

				// Após preencher a linha, SEMPRE incrementa o contador para a próxima iteração
				// Isso garante que cada item do Excel vá para uma linha diferente
				nLengthAtual++
				nItem ++

			Else
				// Problemas para importar a linha específica - registra erro e continua
				AutoGrLog("Linha " + cValToChar(nI) + ": Problemas ao importar linha!")
				Loop // Continua processando as demais linhas

			EndIf
		EndIf

		// Verifica TES (comum para ambos os modos - revisão e normal)
		if Empty(oModelCNB:GetValue("CNB_TE"))
			AutoGrLog("Linha " + cValToChar(nI) + ": TES não informado ou não encontrado com o tipo de operação: " + cTpOper)
		EndIf

	Next nI

	// Verifica se houve erros durante a importação
	aLogErro := GetAutoGRLog()
	If Len(aLogErro) > 0 .or. nQtdErro > 0
		// Exibe todos os erros acumulados
		MostraErro()
	EndIf

	if nTotLinhas>nQtdErro
		if nQtdErro == 0
			FWAlertSuccess("Importação concluída com sucesso!" + CRLF + "Total de itens importados: " + cValToChar(nTotLinhas-nQtdErro), "Importacao de arquivo de itens")
		else
			FWAlertWarning("Importação concluída parcialmente!" + CRLF + "Total de itens importados: " + cValToChar(nTotLinhas-nQtdErro) + " de " + cValToChar(nTotLinhas), "Importacao de arquivo de itens")
		endif
	else
		FWAlertError("Nenhum item importado!", "Importacao de arquivo de itens")
	endif

Return .T.

/*/{Protheus.doc} fLerExcelYExcel
Lê arquivo Excel usando a classe YExcel (funciona em Windows e HTML)
@type function
@author Leonardo Barboza Ribeiro Leite
@since 02/01/2026
@version 1.0
@param cArquivo, character, Caminho completo do arquivo Excel
@param aCabecalho, array, Array de referência para receber o cabeçalho
@param aItens, array, Array de referência para receber os itens
@return logical, .T. se leitura foi bem-sucedida
/*/
Static Function fLerExcelYExcel(cArquivo, aCabecalho, aItens)

	Local oYExcel		:= Nil
	Local nLinha		:= 0
	Local nColuna		:= 0
	Local cValor		:= ""
	Local aLinha		:= {}
	Local lRet			:= .F.
	Local lAchou		:= .F.
	Local nMaxLinha	:= 1000  // Limite máximo de linhas (razoável para importação)
	Local nMaxColuna	:= 100   // Limite máximo de colunas (razoável para importação)
	Local nLinhasVazias := 0    // Contador de linhas vazias consecutivas

	Default cArquivo := ""
	Default aCabecalho := {}
	Default aItens := {}

	aCabecalho := {}
	aItens := {}

	// Verifica se o arquivo existe
	If Empty(cArquivo)
		Return .F.
	EndIf

	// Verifica a extensão do arquivo
	cExtensao := Upper(SubStr(cArquivo, RAt(".", cArquivo) + 1))

	// A classe YExcel funciona melhor com arquivos XLSX
	// Se for XLS antigo, pode causar problemas
	If cExtensao <> "XLSX" .And. cExtensao <> "XLS"
		Return .F.
	EndIf

	// Tenta criar instância da classe YExcel
	oYExcel := YExcel():New()

	If oYExcel == Nil
		Return .F.
	EndIf

	// Abre o arquivo Excel para leitura (primeira planilha)
	If oYExcel:OpenRead(cArquivo, 1)
		// Descobre o número de colunas (lê a terceira linha até não encontrar mais células, máximo 100)
		// Linha 1 = Vazia, Linha 2 = Descrições, Linha 3 = Nomes dos campos (CNB_*)
		For nColuna := 1 To nMaxColuna
			cValor := oYExcel:CellRead(3, nColuna, "", @lAchou)
			If !lAchou
				Exit
			EndIf
			aAdd(aCabecalho, AllTrim(cValToChar(cValor)))
		Next nColuna

		// Se encontrou cabeçalho, lê as linhas de dados
		If Len(aCabecalho) > 0
			nMaxColuna := Len(aCabecalho)

			// Lê as linhas de dados (começa da linha 4, pois linha 1, 2 e 3 são cabeçalhos)
			For nLinha := 4 To nMaxLinha
				aLinha := {}
				nLinhasVazias := 0

				// Lê cada coluna da linha
				For nColuna := 1 To nMaxColuna
					cValor := oYExcel:CellRead(nLinha, nColuna, "", @lAchou)
					If !lAchou
						cValor := ""
					Else
						cValor := AllTrim(cValToChar(cValor))
					EndIf

					aAdd(aLinha, cValor)

					// Conta células vazias
					If Empty(cValor) .or. cValor == "0"
						nLinhasVazias++
					EndIf
				Next nColuna

				// Se a linha não estiver completamente vazia, adiciona aos itens
				If nLinhasVazias < nMaxColuna
					aAdd(aItens, aLinha)
				Else
					// Se encontrou linha completamente vazia, para de ler (assumindo fim dos dados)
					Exit
				EndIf
			Next nLinha

			lRet := .T.
		EndIf

		// Fecha o arquivo
		oYExcel:CloseRead()
	EndIf

	// Libera o objeto
	oYExcel := Nil

Return lRet

/*/{Protheus.doc} fStrData
Tratamento de campo data
@type function
@author Fábio Andrade
@since 10/01/2026
@version 1.0
/*/
Static Function fStrData(xValue)
    Local dDate := Ctod("")

    If ValType(xValue) == "D"
        Return xValue
    EndIf

    If ValType(xValue) == "N"
        xValue := StrZero(xValue, 8)
    EndIf

    If ValType(xValue) == "C"
        xValue := AllTrim(xValue)

		//Id 546 - Ajuste na forma de avaliar as datas no formato string sem "-" ou "/"
		If Len(xValue) == 8 .And. IsDigit(xValue) // YYYYMMDD
			//Conversão String to Date. Caso vazio, formato correto é ddmmyyyy
			If Empty(dDate := SToD(xValue))
			 	// DDMMYYYY
				dDate := CToD(SubStr(xValue, 1, 2) + "/" + SubStr(xValue, 3, 2) + "/" + SubStr(xValue, 5, 4))
			EndIf
        // DD/MM/YYYY
        ElseIf "/" $ xValue
            dDate := Ctod(xValue)
        // DD-MM-YYYY
        ElseIf "-" $ xValue .And. SubStr(xValue, 3, 1) == "-"
            dDate := Ctod(StrTran(xValue, "-", "/"))
        // YYYY-MM-DD
        ElseIf "-" $ xValue .And. SubStr(xValue, 5, 1) == "-"
            dDate := StoD(StrTran(xValue, "-", ""))
        EndIf
    EndIf

Return dDate

/*/{Protheus.doc} fGetIndCab
Função para retornar o índice do array de cabeçalho conforme campo informado
@type static function
@author Fábio Andrade
@since 15/01/2026
@version 1.0
/*/
Static Function fGetIndCab(aCabecalho, cCampo)
	Local nIndice 	:= 0
	Local nI		:= 0

	For nI := 1 To Len(aCabecalho)
		If Upper(AllTrim(aCabecalho[nI])) == Upper(AllTrim(cCampo))
			nIndice := nI
			Exit
		EndIf
	Next

Return nIndice
