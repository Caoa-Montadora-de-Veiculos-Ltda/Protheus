#Include "Protheus.ch"
#Include "Topconn.ch"
#Include 'FWMVCDef.ch'


//-----------------------------------------------------------------------------
/*/{Protheus.doc} F0200510
Replica os dados bancários de um fornecedor para todas as suas lojas.
@type User Function
@author Wanderley M Silva
@since 03/10/2025
@version 1.28
@history 03/10/2025; Wanderley M Silva; Refatorado para usar Static Function no Processa(), corrigindo erro C2002.
@history 03/10/2025; Wanderley M Silva; Adicionado filtro de FILIAL nas queries SELECT.
@history 14/11/2025; Wanderley M Silva; Adicionada replicação do FIL_CNPJCT para A2_CNPJCTA.
@history 22/12/2025; Plinio Ribeiro;	Chamado 000483
@history 13/01/2026; Patini; Adicionada replicação automática dos dados bancários nos títulos a pagar (SE2) do fornecedor.
@param cFornecedor, Character, Código do fornecedor (FIL_FORNEC) a ser processado.
@return Nil, a função não possui retorno.
/*/
//-----------------------------------------------------------------------------
User Function F0200510(cFornecedor)
	//--- Declaração de Variáveis ---
	Local aAreas		As Array
	Local cQuery		As Character
	Local aBancos		As Array
	Local aLojas		As Array
	Local aCtaPri		As Array
	Local cMsgPergunta	As Character
	Local cLojaOrigem 	As Character
	Local nX			As Numeric
	Local cListaLojas	As Character
	Local cListaContas	As Character

	//--- Inicialização de Variáveis ---
	aBancos			:= {}
	aLojas			:= {}
	aCtaPri			:= {}
	cQuery			:= ""
	cMsgPergunta	:= ""
	cLojaOrigem 	:= SA2->A2_LOJA

	If (cFornecedor <> SA2->A2_COD) .Or. Empty(cLojaOrigem)
		FWAlertWarning("A rotina não foi iniciada a partir de um registro de fornecedor (SA2) posicionado. Impossível determinar a loja de origem.", "Erro de Contexto")
		Return
	EndIf

	aAreas 	:= {SA2->(FWGetArea()),FIL->(FWGetArea(),FWGetArea())}

	cQuery 	:= " SELECT DISTINCT FIL_BANCO, FIL_AGENCI, FIL_DVAGE, FIL_CONTA, FIL_DVCTA, FIL_TIPO, FIL_DETRAC, FIL_MOEDA, FIL_TIPCTA, FIL_MOVCTO, FIL_CNPJCT "
	cQuery 	+= " FROM " + RetSqlName("FIL")
	cQuery 	+= " WHERE FIL_FILIAL = '" + xFilial("FIL") + "' "
	cQuery 	+= "   AND FIL_FORNEC = '" + cFornecedor + "' "
	cQuery 	+= "   AND D_E_L_E_T_ = ' ' "

	TCSqlToArr(ChangeQuery(cQuery), @aBancos)

	If Empty(aBancos)
		FWAlertInfo("Nenhum dado bancário encontrado para o fornecedor '" + cFornecedor + "' na filial atual.", "Aviso")
		aEval(aAreas, {|x| FwRestArea(x)})
		Return
	EndIf

	cQuery 	:= " SELECT DISTINCT A2_LOJA FROM " + RetSqlName("SA2")
	cQuery 	+= " WHERE A2_FILIAL  = '" + xFilial("FIL") + "' "
	cQuery 	+= "   AND A2_COD     = '" + cFornecedor + "' "
	cQuery 	+= "   AND D_E_L_E_T_ = ' ' "
	cQuery	+= " ORDER BY 1"

	TCSqlToArr(ChangeQuery(cQuery), @aLojas)

	//-----------------------------------------------------------------------------------
	// PATINI - 13/01/2026
	// Se não houver lojas para replicar, verifica se deve atualizar apenas os títulos
	//-----------------------------------------------------------------------------------
	If Len(aLojas) <= 1
		// Pergunta se deseja atualizar os títulos mesmo sem ter lojas para replicar
		If FWAlertYesNo("O fornecedor '" + cFornecedor + "' possui apenas uma loja nesta filial." + CRLF + CRLF + ;
				"Deseja atualizar os dados bancários nos títulos a pagar deste fornecedor?", "Atualizar Títulos")
			Processa({|| sAtuTitBco(cFornecedor, cLojaOrigem, aBancos) }, "Aguarde, atualizando dados bancários nos títulos...")
			FWAlertInfo("Atualização dos títulos concluída com sucesso!", "Operação Finalizada")
		Else
			FWAlertInfo("Operação cancelada pelo usuário.", "Cancelado")
		EndIf
		aEval(aAreas, {|x| FwRestArea(x)})
		Return
	EndIf
	//-----------------------------------------------------------------------------------
	// PATINI - FIM - 13/01/2026
	//-----------------------------------------------------------------------------------

	//PCCRFO - 22/12/2025 - Chamado 000483
	cQuery 	:= " SELECT DISTINCT FIL_BANCO, FIL_AGENCI, FIL_DVAGE, FIL_CONTA, FIL_DVCTA "
	cQuery 	+= " FROM " + RetSqlName("FIL")
	cQuery 	+= " WHERE FIL_FILIAL = '" + xFilial("FIL") + "' "
	cQuery 	+= "   AND FIL_FORNEC = '" + cFornecedor + "' "
	TCSqlToArr(ChangeQuery(cQuery), @aCtaPri)

	// Monta lista de lojas que serão atualizadas
	cListaLojas := ""
	For nX := 1 To Len(aLojas)
		If nX > 1
			cListaLojas += ", "
		EndIf
		cListaLojas += AllTrim(aLojas[nX][1])
	Next nX

	// Monta lista de contas bancárias que serão replicadas
	cListaContas := ""
	For nX := 1 To Len(aBancos)
		If nX > 1
			cListaContas += CRLF
		EndIf
		cListaContas += "  * Banco: " + AllTrim(aBancos[nX][1]) + " | "
		cListaContas += "Agência: " + AllTrim(aBancos[nX][2])
		If !Empty(aBancos[nX][3])
			cListaContas += "-" + AllTrim(aBancos[nX][3])
		EndIf
		cListaContas += " | Conta: " + AllTrim(aBancos[nX][4])
		If !Empty(aBancos[nX][5])
			cListaContas += "-" + AllTrim(aBancos[nX][5])
		EndIf
		cListaContas += " | Tipo: " + AllTrim(aBancos[nX][6])
		If AllTrim(aBancos[nX][6]) == "1"
			cListaContas += " (Principal)"
		EndIf
	Next nX

	// Monta mensagem de confirmação
	/*If Len(aCtaPri) > 1
		cMsgPergunta := "<b>Existem " + cValToChar(Len(aCtaPri)) + " contas bancárias marcadas como Principal para este fornecedor.</b>" + CRLF + CRLF
	Else
		cMsgPergunta := ""
	EndIf*/

	//-----------------------------------------------------------------------------------
	// PATINI - 13/01/2026
	// Mensagem informando que também atualizará títulos
	//-----------------------------------------------------------------------------------
	cMsgPergunta += "Esta rotina irá:" + CRLF
	cMsgPergunta += "* Atualizar as demais lojas deste fornecedor para contas bancárias" + CRLF
	cMsgPergunta += "* Atualizar os dados bancários nos títulos a pagar em aberto (não baixados e sem borderô)" + CRLF + CRLF
	cMsgPergunta += "Deseja continuar com a replicação?"
	//-----------------------------------------------------------------------------------
	// PATINI - FIM - 13/01/2026
	//-----------------------------------------------------------------------------------

	If FWAlertYesNo(cMsgPergunta, "Confirmar Replicação")
		Processa({|| sReplicaBco(cFornecedor, aLojas, aBancos, cLojaOrigem) }, "Aguarde, replicando os dados bancários...")
		FWAlertInfo("Replicação concluída com sucesso!", "Operação Finalizada")
	Else
		FWAlertInfo("Operação cancelada pelo usuário.", "Cancelado")
	EndIf

	aEval(aAreas, {|x| FwRestArea(x)})

Return

//-----------------------------------------------------------------------------
/*/{Protheus.doc} sReplicaBco
[FUNÇÃO INTERNA] Realiza o processamento principal de replicação dos dados
bancários, sendo chamada pela função Processa().
@type Static Function
@author Wanderley M Silva
@since 03/10/2025
@version 1.6
@history 03/10/2025;Wanderley M Silva; Criação
@history 12/11/2025;Wanderley; Chamado 000350
@history 14/11/2025;Wanderley M Silva; Adicionada replicação do FIL_CNPJCT para A2_CNPJCTA.
@history 22/12/2025;Plinio Ribeiro; Chamado 000483
@param cFornecedor, Character, Código do fornecedor.
@param cFornecedor, Character, Código do fornecedor.
@param aLojas, Array, Vetor com as lojas do fornecedor.
@param aBcoExist, Array, Vetor com os dados bancários únicos.
@param cLojaOrigem, Character, Loja (A2_LOJA) que o usuário estava posicionado.
/*/
//-----------------------------------------------------------------------------
Static Function sReplicaBco(cFornecedor, aLojas, aBancos, cLojaOrigem)
	//--- Declaração de Variáveis ---
	Local cChaveSeek 	As Character
	Local cFormPag		As Character
	Local nLoja			As Number
	Local nBanco		As Number
	Local lExistBco		As Logical

	FIL->(DbSetOrder(1)) //FIL_FILIAL+FIL_FORNEC+FIL_LOJA+FIL_TIPO+FIL_BANCO+FIL_AGENCI+FIL_CONTA

	SA2->(DbSetOrder(1)) //A2_FILIAL+A2_COD+A2_LOJA

	// Tentativa 1: Buscar da loja '01' (Matriz "preferida")
	cFormPag := Posicione("SA2", 1, FWxFilial("SA2") + cFornecedor + cLojaOrigem, "A2_FORMPAG")

	If Empty(cFormPag)
		FWAlertWarning("A loja de origem '"+cLojaOrigem+"' está com o campo A2_FORMPAG em branco. O campo não será replicado.", "Aviso")
	EndIf

	cFornecedor	:= PadR(cFornecedor, GetSX3Cache("FIL_FORNEC", "X3_TAMANHO"))

	Begin Transaction

		// Loop para cada loja encontrada
		For nLoja := 1 To Len(aLojas)

			aLojas[nLoja][1] := PadR(aLojas[nLoja][1], GetSX3Cache("FIL_LOJA", "X3_TAMANHO"))

			// Loop para cada banco único encontrado
			For nBanco := 1 To Len(aBancos)

				aBancos[nBanco][1] 	:= PadR(aBancos[nBanco][1], GetSX3Cache("FIL_BANCO"	, "X3_TAMANHO"))	// Banco
				aBancos[nBanco][2] 	:= PadR(aBancos[nBanco][2], GetSX3Cache("FIL_AGENCI", "X3_TAMANHO"))	// Agencia
				aBancos[nBanco][4] 	:= PadR(aBancos[nBanco][4], GetSX3Cache("FIL_CONTA"	, "X3_TAMANHO"))	// Conta
				aBancos[nBanco][6] 	:= PadR(aBancos[nBanco][6], GetSX3Cache("FIL_TIPO"	, "X3_TAMANHO"))	// Tipo

				// Monta a chave de busca para o DbSeek (Somente do Fornecedor / Loja)
				cChaveSeek := FWxFilial("FIL") + cFornecedor + aLojas[nLoja][1]

				//Verifica se os Dados Bancarios existem no Fornecedor / Loja - Chamado 000483
				lExistBco := .F.

				FIL->(DbSeek(cChaveSeek))
				While FIL->(!Eof()) .And. FIL->(FIL_FILIAL+FIL_FORNEC+FIL_LOJA) == cChaveSeek .And. !lExistBco
					lExistBco := FIL->(FIL_BANCO+FIL_AGENCI+FIL_CONTA) == aBancos[nBanco][1]+aBancos[nBanco][2]+aBancos[nBanco][4]
					FIL->(DbSkip())
				End

				If !lExistBco

					cChaveSeek += aBancos[nBanco][6]	// Tipo

					//Somente 1 Conta Principal pode existir no Fornecedor / Loja - Chamado 000483
					If aBancos[nBanco][6] <> "1"
						cChaveSeek += aBancos[nBanco][1] + aBancos[nBanco][2] + aBancos[nBanco][4]	// Banco + Agencia + Conta
					EndIf

					If FIL->(!DbSeek(cChaveSeek))

						RecLock("FIL", .T.)
						FIL->FIL_FILIAL  := FWxFilial("FIL")
						FIL->FIL_FORNEC  := cFornecedor
						FIL->FIL_LOJA    := aLojas[nLoja][1]
						FIL->FIL_BANCO   := aBancos[nBanco][1]
						FIL->FIL_AGENCI  := aBancos[nBanco][2]
						FIL->FIL_DVAGE   := aBancos[nBanco][3]
						FIL->FIL_CONTA   := aBancos[nBanco][4]
						FIL->FIL_DVCTA   := aBancos[nBanco][5]
						FIL->FIL_TIPO    := aBancos[nBanco][6]
						FIL->FIL_DETRAC  := aBancos[nBanco][7]
						FIL->FIL_MOEDA   := aBancos[nBanco][8]
						FIL->FIL_TIPCTA  := aBancos[nBanco][9]
						FIL->FIL_MOVCTO  := aBancos[nBanco][10]
						FIL->FIL_CNPJCT  := aBancos[nBanco][11]
						FIL->(MsUnlock())

					EndIf

				EndIf

			Next nBanco

			// Atualiza Cadastro de Fornecedores - PCCRFO - 22/12/2025 - Chamado 000483
			If SA2->(DbSeek(FWxFilial("SA2") + cFornecedor + aLojas[nLoja][1]))

				RecLock("SA2",.F.)

				// Atualiza o A2_FORMPAG em todas as lojas, com base no valor da Loja posicionada
				If !Empty(cFormPag) .And. SA2->A2_FORMPAG != cFormPag
					SA2->A2_FORMPAG := cFormPag
				EndIf

				// Atualiza a Conta Principal no Fornecedor
				If FIL->(DbSeek(xFilial("FIL")+SA2->(A2_COD+A2_LOJA)+"1"))
					SA2->A2_BANCO	:= FIL->FIL_BANCO
					SA2->A2_AGENCIA	:= FIL->FIL_AGENCI
					SA2->A2_DVAGE	:= FIL->FIL_DVAGE
					SA2->A2_NUMCON	:= FIL->FIL_CONTA
					SA2->A2_DVCTA	:= FIL->FIL_DVCTA
					SA2->A2_CNPJCTA := FIL->FIL_CNPJCT
				EndIf

				SA2->(MsUnlock())

			EndIf

		Next nLoja

	End Transaction

	//-----------------------------------------------------------------------------------
	// PATINI - 13/01/2026
	// Após replicar para as lojas, atualiza os títulos de todas as lojas do fornecedor
	//-----------------------------------------------------------------------------------
	Processa({|| sAtuTitBco(cFornecedor, "", aBancos) }, "Aguarde, atualizando dados bancários nos títulos...")
	//-----------------------------------------------------------------------------------
	// PATFIM - 13/01/2026
	//-----------------------------------------------------------------------------------

Return
//-----------------------------------------------------------------------------
/*/{Protheus.doc} VldCNPJ
Função de VALIDAÇÃO (X3_VALID).
Ao validar o CNPJ ou o Tipo da Conta, se for conta Principal (1),
replica o valor para o cabeçalho do Fornecedor (SA2).
VALIDAÇÃO ADICIONAL: Garante que só exista UMA conta Principal por fornecedor.

@type User Function
@author Wanderley M Silva
@since 18/11/2025
@version 1.1
@history 16/01/2026; Patini; Adicionada validação para impedir mais de uma conta Principal.
@return lRet, Logical, .T. para permitir a saída do campo.
/*/
//-----------------------------------------------------------------------------
User Function VldCNPJ()

	Local lRet       As Logical
	Local oModel     As Object
	Local oGrid      As Object
	Local oMaster    As Object
	Local cTipoLinha As Character
	Local cCNPJLinha As Character
	Local nX         As Numeric
	Local nContPrinc As Numeric
	Local nLinhaAtual As Numeric

	lRet := .T.
	nContPrinc := 0

	// --- CORREÇÃO: Usar FWModelActive() ao invés de FWIsModelActive() ---
	oModel := FWModelActive()

	// Verifica se o modelo foi recuperado e se é um objeto válido
	If ValType(oModel) == "O"

		// Verifica se os submodelos necessários existem (Grid BANCOS e Master SA2)
		If oModel:GetModel("BANCOS") != Nil .And. oModel:GetModel("SA2MASTER") != Nil

			oGrid   := oModel:GetModel("BANCOS")
			oMaster := oModel:GetModel("SA2MASTER")

			// Pega os valores da linha ATUAL (Em edição)
			// No Grid MVC, GetValue sem indice pega a linha posicionada
			cTipoLinha := oGrid:GetValue("FIL_TIPO")
			cCNPJLinha := oGrid:GetValue("FIL_CNPJCT")
			nLinhaAtual := oGrid:GetLine()

			// Regra: Se for Conta Principal (1)
			If cTipoLinha == "1"

				// VALIDAÇÃO: Verifica se já existe outra conta Principal
				For nX := 1 To oGrid:Length()

					// Pula a linha atual
					If nX == nLinhaAtual
						Loop
					EndIf

					// Verifica se a linha não está deletada
					If !oGrid:IsDeleted(nX)

						// Se for tipo "1" (Principal), incrementa contador
						If oGrid:GetValue("FIL_TIPO", nX) == "1"
							nContPrinc++
						EndIf

					EndIf

				Next nX

				// Se já existe uma conta principal, bloqueia
				If nContPrinc > 0
					Help(,, "ATENÇÃO",, ;
						"Já existe uma Conta Principal cadastrada para este fornecedor!" + CRLF + ;
						"Não é permitido ter mais de uma conta do tipo '1-Principal'.", ;
						1, 0)
					lRet := .F.
					Return lRet
				EndIf

				// Atualiza o Master (SA2->A2_CNPJCTA)
				// LoadValue atualiza a memória e a tela do MVC
				oMaster:LoadValue("A2_CNPJCTA", cCNPJLinha)

			EndIf

		EndIf
	EndIf

Return lRet

//-----------------------------------------------------------------------------------
// PATINI - 13/01/2026
// Nova função para atualizar dados bancários nos títulos a pagar
//-----------------------------------------------------------------------------------
//-----------------------------------------------------------------------------
/*/{Protheus.doc} sAtuTitBco
[FUNÇÃO INTERNA] Atualiza os dados bancários nos títulos a pagar (SE2) do fornecedor.
Atualiza apenas títulos que não estejam em borderô e não estejam totalmente baixados.
Utiliza SimpleLock para evitar travamentos e garantir performance.

@type Static Function
@author Patini
@since 13/01/2026
@version 1.0
@param cFornecedor, Character, Código do fornecedor.
@param cLojaEspec, Character, Loja específica (opcional). Se vazio, atualiza todas as lojas.
@param aBancos, Array, Vetor com os dados bancários (deve conter a conta principal tipo '1').
@return Nil
/*/
//-----------------------------------------------------------------------------
Static Function sAtuTitBco(cFornecedor, cLojaEspec, aBancos)
	//--- Declaração de Variáveis ---
	Local cQuery		As Character
	Local cAliasTit		As Character
	Local cBanco		As Character
	Local cAgencia		As Character
	Local cDvAge		As Character
	Local cConta		As Character
	Local cDvCta		As Character
	Local nTitAtual		As Number
	Local nTitAtu		As Number
	Local nTitErro		As Number
	Local nTitTotal		As Number
	Local cLogFile		As Character
	Local nHdlLog		As Number
	Local cMsgLog		As Character
	Local lAchouPrin	As Logical
	Local nBanco		As Number
	Local aTitAtu		As Array
	Local aTitErro		As Array
	Local cListaTit		As Character
	Local nX			As Number

	//--- Inicialização de Variáveis ---
	cAliasTit	:= GetNextAlias()
	cBanco		:= ""
	cAgencia	:= ""
	cDvAge		:= ""
	cConta		:= ""
	cDvCta		:= ""
	nTitAtual	:= 0
	nTitAtu		:= 0
	nTitErro	:= 0
	nTitTotal	:= 0
	lAchouPrin	:= .F.
	aTitAtu		:= {}
	aTitErro	:= {}
	cListaTit	:= ""

	// Busca a conta principal (tipo '1') nos dados bancários
	For nBanco := 1 To Len(aBancos)
		If PadR(aBancos[nBanco][6], GetSX3Cache("FIL_TIPO", "X3_TAMANHO")) == "1"
			cBanco		:= PadR(aBancos[nBanco][1], GetSX3Cache("FIL_BANCO"	, "X3_TAMANHO"))
			cAgencia	:= PadR(aBancos[nBanco][2], GetSX3Cache("FIL_AGENCI", "X3_TAMANHO"))
			cDvAge		:= PadR(aBancos[nBanco][3], GetSX3Cache("FIL_DVAGE"	, "X3_TAMANHO"))
			cConta		:= PadR(aBancos[nBanco][4], GetSX3Cache("FIL_CONTA"	, "X3_TAMANHO"))
			cDvCta		:= PadR(aBancos[nBanco][5], GetSX3Cache("FIL_DVCTA"	, "X3_TAMANHO"))
			lAchouPrin	:= .T.
			Exit
		EndIf
	Next nBanco

	// Se não encontrou conta principal, não atualiza
	If !lAchouPrin
		Return
	EndIf

	// Ajusta tamanho dos campos para a query
	cFornecedor := PadR(cFornecedor, 10)

	// Monta query para buscar títulos que podem ser atualizados
	cQuery := " SELECT SE2.R_E_C_N_O_ AS RECSE2, "
	cQuery += "        E2_FILIAL, E2_PREFIXO, E2_NUM, E2_PARCELA, E2_TIPO, E2_FORNECE, E2_LOJA "
	cQuery += " FROM " + RetSqlName("SE2") + " SE2 "
	cQuery += " WHERE SE2.E2_FILIAL  = '" + xFilial("SE2") + "' "
	cQuery += "   AND SE2.E2_FORNECE = '" + cFornecedor + "' "

	// Se foi especificada uma loja, filtra por ela
	If !Empty(cLojaEspec)
		cQuery += "   AND SE2.E2_LOJA = '" + PadR(cLojaEspec, 4) + "' "
	EndIf

	cQuery += "   AND SE2.E2_SALDO > 0 "						// Não totalmente baixado
	cQuery += "   AND (SE2.E2_NUMBOR = '' OR SE2.E2_NUMBOR IS NULL) "	// Não está em borderô
	cQuery += "   AND SE2.D_E_L_E_T_ = ' ' "
	cQuery += " ORDER BY SE2.E2_FORNECE, SE2.E2_LOJA, SE2.E2_NUM "

	cQuery := ChangeQuery(cQuery)

	DbUseArea(.T., "TOPCONN", TCGenQry(,,cQuery), cAliasTit, .F., .T.)

	// Conta total de títulos
	Count To nTitTotal
	(cAliasTit)->(DbGoTop())

	If nTitTotal == 0
		(cAliasTit)->(DbCloseArea())
		FWAlertInfo("Nenhum título encontrado para atualizar." + CRLF + CRLF + ;
			"Possíveis motivos:" + CRLF + ;
			"• Todos os títulos estão totalmente baixados" + CRLF + ;
			"• Todos os títulos estão em borderô" + CRLF + ;
			"• Não existem títulos para este fornecedor", "Informação")
		Return
	EndIf

	// Prepara arquivo de log
	cLogFile := "F0200510_" + DToS(Date()) + "_" + StrTran(Time(), ":", "") + ".log"
	cLogFile := "C:\Protheus\Logs\" + cLogFile
	nHdlLog  := FCreate(cLogFile)

	If nHdlLog > 0
		cMsgLog := "========================================" + CRLF
		cMsgLog += "LOG DE ATUALIZAÇÃO DE DADOS BANCÁRIOS" + CRLF
		cMsgLog += "Fornecedor: " + cFornecedor + CRLF
		cMsgLog += "Data/Hora: " + DToC(Date()) + " " + Time() + CRLF
		cMsgLog += "Usuário: " + cUserName + CRLF
		cMsgLog += "Total de títulos a processar: " + cValToChar(nTitTotal) + CRLF
		cMsgLog += "========================================" + CRLF + CRLF
		FWrite(nHdlLog, cMsgLog)
	EndIf

	ProcRegua(nTitTotal)

	// Processa cada título
	While (cAliasTit)->(!Eof())

		nTitAtual++
		IncProc("Processando título " + cValToChar(nTitAtual) + " de " + cValToChar(nTitTotal) + "...")

		// Posiciona no registro da SE2
		SE2->(DbGoTo((cAliasTit)->RECSE2))

		// Tenta lock com SimpleLock (não trava se estiver em uso)
		If SE2->(SimpleLock())

			// Verifica novamente as condições (pode ter mudado entre a query e o lock)
			If SE2->E2_SALDO > 0 .And. Empty(SE2->E2_NUMBOR)

				RecLock("SE2", .F.)
				SE2->E2_FORBCO  := cBanco
				SE2->E2_FORAGE  := cAgencia
				SE2->E2_FAGEDV  := cDvAge
				SE2->E2_FORCTA  := cConta
				SE2->E2_FCTADV  := cDvCta
				SE2->(MsUnlock())

				nTitAtu++

				// Adiciona no array de títulos atualizados
				aAdd(aTitAtu, AllTrim((cAliasTit)->E2_PREFIXO) + "/" + ;
					AllTrim((cAliasTit)->E2_NUM) + "/" + ;
					AllTrim((cAliasTit)->E2_PARCELA) + " (" + ;
					AllTrim((cAliasTit)->E2_TIPO) + ")")

				// Log de sucesso
				If nHdlLog > 0
					cMsgLog := "[OK] Título: " + AllTrim((cAliasTit)->E2_PREFIXO) + "/" + ;
						AllTrim((cAliasTit)->E2_NUM) + "/" + AllTrim((cAliasTit)->E2_PARCELA) + ;
						" - Tipo: " + AllTrim((cAliasTit)->E2_TIPO) + ;
						" - Fornec/Loja: " + AllTrim((cAliasTit)->E2_FORNECE) + "/" + ;
						AllTrim((cAliasTit)->E2_LOJA) + CRLF
					FWrite(nHdlLog, cMsgLog)
				EndIf

			Else
				SE2->(MsRUnlock())
			EndIf

		Else
			// Não conseguiu lock - título em uso
			nTitErro++

			// Adiciona no array de títulos com erro
			aAdd(aTitErro, AllTrim((cAliasTit)->E2_PREFIXO) + "/" + ;
				AllTrim((cAliasTit)->E2_NUM) + "/" + ;
				AllTrim((cAliasTit)->E2_PARCELA) + " (" + ;
				AllTrim((cAliasTit)->E2_TIPO) + ")")

			// Log de erro
			If nHdlLog > 0
				cMsgLog := "[ERRO] Título em uso: " + AllTrim((cAliasTit)->E2_PREFIXO) + "/" + ;
					AllTrim((cAliasTit)->E2_NUM) + "/" + AllTrim((cAliasTit)->E2_PARCELA) + ;
					" - Tipo: " + AllTrim((cAliasTit)->E2_TIPO) + ;
					" - Fornec/Loja: " + AllTrim((cAliasTit)->E2_FORNECE) + "/" + ;
					AllTrim((cAliasTit)->E2_LOJA) + CRLF
				FWrite(nHdlLog, cMsgLog)
			EndIf

		EndIf

		(cAliasTit)->(DbSkip())

	End

	// Finaliza log
	If nHdlLog > 0
		cMsgLog := CRLF + "========================================" + CRLF
		cMsgLog += "RESUMO DA ATUALIZAÇÃO" + CRLF
		cMsgLog += "Total processado: " + cValToChar(nTitTotal) + CRLF
		cMsgLog += "Atualizados com sucesso: " + cValToChar(nTitAtu) + CRLF
		cMsgLog += "Erros (em uso): " + cValToChar(nTitErro) + CRLF
		cMsgLog += "========================================" + CRLF
		FWrite(nHdlLog, cMsgLog)
		FClose(nHdlLog)
	EndIf

	(cAliasTit)->(DbCloseArea())

	// Exibe resumo para o usuário
	If nTitErro > 0
		// Monta lista de títulos atualizados (máximo 10)
		cListaTit := ""
		For nX := 1 To Min(Len(aTitAtu), 10)
			cListaTit += "  • " + aTitAtu[nX] + CRLF
		Next nX
		If Len(aTitAtu) > 10
			cListaTit += "  ... e mais " + cValToChar(Len(aTitAtu) - 10) + " título(s)" + CRLF
		EndIf

		FWAlertWarning("Atualização concluída com ressalvas:" + CRLF + CRLF + ;
			"Títulos atualizados: " + cValToChar(nTitAtu) + CRLF + ;
			cListaTit + CRLF + ;
			"Títulos em uso (não atualizados): " + cValToChar(nTitErro) + CRLF + CRLF + ;
			"Consulte o log completo em: " + cLogFile, "Atenção")
	ElseIf nTitAtu > 0
		// Monta lista de títulos atualizados (máximo 15)
		cListaTit := ""
		For nX := 1 To Min(Len(aTitAtu), 15)
			cListaTit += "  • " + aTitAtu[nX] + CRLF
		Next nX
		If Len(aTitAtu) > 15
			cListaTit += "  ... e mais " + cValToChar(Len(aTitAtu) - 15) + " título(s)" + CRLF
		EndIf

		FWAlertSuccess("Dados bancários atualizados com sucesso!" + CRLF + CRLF + ;
			"Total de títulos atualizados: " + cValToChar(nTitAtu) + CRLF + CRLF + ;
			"Títulos:" + CRLF + cListaTit + CRLF + ;
			"Log completo em: " + cLogFile, "Sucesso")
	EndIf

Return
