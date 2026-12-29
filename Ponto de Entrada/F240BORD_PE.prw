#include "protheus.ch"
#INCLUDE 'TOTVS.CH'
#INCLUDE 'Topconn.CH'

//*****************************************************************************
/*/{Protheus.doc} F240BORD
Ponto de Entrada na rotina de geração de Borderô de Pagamentos (FINA240).

OBJETIVO:
1. Definir Modalidade e Tipo (Regras 1, 2 e 3 do Documento).
2. Realizar o SPLIT de Borderôs usando numeração sequencial manual (Soma1).
3. Tratar inconsistências com opção de Relatório/Abortar.

@author     Rodrigo Salomão (Adaptado)
@since      17/10/2025
@version    3.0 (Numeração Manual Original + Regras Documento)
/*/
//*****************************************************************************
User Function F240BORD()

	Local cTipoBor := GetMV("MV_ZTIPBOR")
	Local lRet     := .T.

	// Verifica se é processamento automático
	IF cTipoBor == "A"
		// Chama a função estática encapsulada pela função de tela de processamento
		Processa( {|| lRet := ProcessaBord(cNumBor) }, "Ajustando Borderô", "Aplicando regras de inteligência..." )

		If lRet
			FWAlertSuccess("Processamento do Borderô concluído com sucesso!", "Sucesso")
		EndIf
	Else
		// Processamento Manual (Mantido conforme original)
		ProcessaManual(cNumBor)
	EndIf

Return lRet

//---------------------------------------------------------------------
/*/{Protheus.doc} ProcessaBord
Função centralizadora da lógica de processamento Automático.
Aplica regras, faz o split com numeração manual e trata erros.
@author     Wanderley M Silva
@since      11/12/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
//---------------------------------------------------------------------
/*/{Protheus.doc} ProcessaBord
Função centralizadora da lógica de processamento Automático.
Refatorada para processamento em Memória (Array) para garantir agrupamento.
/*/
//---------------------------------------------------------------------
Static Function ProcessaBord(cNumBorAtual)

	Local cAprvBor      := "E"
	Local cQuery        := ""
	Local _cAlias       := ""
	Local _cAliasP01    := ""

	// Variáveis de Controle
	Local aInconsist    := {}
	Local aProcessar    := {} // Array para guardar dados em memória
	Local nI            := 0
	Local cChave        := ""
	Local cKeyAnt       := ""
	Local cBorDest      := cNumBorAtual 
	Local lPrimeiro     := .T.

	// Variáveis de Numeração
	Local nTamNroBor    := TamSx3("EA_NUMBOR")[1]
	Local cBorFinal     := cNumBorAtual 

	// Variáveis de Regra
	Local aResultRegra  := {}
	Local cModelDef     := ""
	Local cTipoDef      := ""
	Local cBcoPagador   := ""
	Local cBcoFav       := ""
	Local cCodBar       := ""
	Local cBcoBar       := ""
	
	// Variável de Ordenação
	Local cSortKey      := ""

	///Inserido por Rodrigo Salomão 17/10/2025
	Local aVars  := U_F0102005()
	Local dDtBor := aVars[1]
	U_F0102006("__dDtBor")
	///

	ProcRegua(100)
	IncProc("Lendo e Classificando títulos...")

	_cAlias := GetNextAlias()

	// ----------------------------------------------------------------
	// 1. QUERY DE LEITURA (Sem Order By Complexo, pois faremos no Array)
	// ----------------------------------------------------------------
	cQuery := " SELECT "
	cQuery += " SEA.R_E_C_N_O_ AS SEAREC, "
	cQuery += " SEA.EA_PORTADO, SEA.EA_AGEDEP, SEA.EA_NUM, SEA.EA_FORNECE, "
	cQuery += " SEA.EA_LOJA, SEA.EA_PREFIXO, SEA.EA_PARCELA, SEA.EA_TIPO, SEA.EA_FILORIG, " // Traz FilOrig do SEA
	
	cQuery += " SE2.R_E_C_N_O_ AS SE2REC, "
	cQuery += " SE2.E2_FORMPAG, SE2.E2_CODBAR, SE2.E2_FORBCO, SE2.E2_FILORIG, SE2.E2_FILIAL," // Traz FilOrig do SE2
	
	cQuery += " SA2.A2_BANCO, SA2.A2_FORMPAG, SA2.A2_NOME "

	cQuery += " FROM " + RetSqlName("SEA") + " SEA "
	
	cQuery += " INNER JOIN " + RetSqlName("SE2") + " SE2 ON SE2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SE2.E2_FILIAL  = SEA.EA_FILIAL "
	cQuery += " AND SE2.E2_PREFIXO = SEA.EA_PREFIXO "
	cQuery += " AND SE2.E2_NUM     = SEA.EA_NUM "
	cQuery += " AND SE2.E2_PARCELA = SEA.EA_PARCELA "
	cQuery += " AND SE2.E2_TIPO    = SEA.EA_TIPO "
	cQuery += " AND SE2.E2_FORNECE = SEA.EA_FORNECE "
	cQuery += " AND SE2.E2_LOJA    = SEA.EA_LOJA "
	
	cQuery += " INNER JOIN " + RetSqlName("SA2") + " SA2 ON SA2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SA2.A2_COD = SEA.EA_FORNECE "
	cQuery += " AND SA2.A2_LOJA = SEA.EA_LOJA "

	cQuery += " WHERE 1=1 "
	cQuery += " AND SEA.D_E_L_E_T_ = ' ' "
	cQuery += " AND SEA.EA_FILIAL  = '" + xFilial("SEA") + "' "
	cQuery += " AND SEA.EA_NUMBOR = '" + cNumBorAtual + "' "
	
	// ORDENAÇÃO FUNDAMENTAL: Garante que títulos iguais fiquem juntos para não "pular" numeração à toa
	cQuery += " ORDER BY SEA.EA_PORTADO, SEA.EA_AGEDEP, SE2.E2_FORMPAG, SE2.E2_CODBAR "
	
	_cAlias := MPSysOpenQuery(ChangeQuery(cQuery))

	// ----------------------------------------------------------------
	// 2. LOOP DE CÁLCULO E CARGA DO ARRAY
	// ----------------------------------------------------------------
	While(!(_cAlias)->(EoF()))

		cModelDef   := ""
		cTipoDef    := ""
		cBcoPagador := AllTrim((_cAlias)->EA_PORTADO)

		// ============================================================
		// APLICAÇÃO DAS REGRAS (Prioridade 1 -> 2 -> 3)
		// ============================================================

		// --- REGRA 1: FORMPAG (E2_FORMPAG ou A2_FORMPAG) ---
		If !Empty((_cAlias)->E2_FORMPAG)
			cModelDef := AllTrim((_cAlias)->E2_FORMPAG)
		ElseIf !Empty((_cAlias)->A2_FORMPAG)
			cModelDef := AllTrim((_cAlias)->A2_FORMPAG)
		EndIf

		If !Empty(cModelDef)
			// Regra 1: Usa código direto. Busca Tipo na ZF1.
			aResultRegra := BuscaDadosZF1(cModelDef)
			cTipoDef     := aResultRegra[2]

		Else
			// --- REGRA 2: Código de Barras ---
			cCodBar := AllTrim((_cAlias)->E2_CODBAR)

			If !Empty(cCodBar)
				// Se inicia com 8 = Tributos (Segmento O)
				If Left(cCodBar, 1) == "8"
					// Tributos (Segmento O) - Busca genérica no banco favorecido
					aResultRegra := BuscaRegraZF1("O", cBcoPagador, "*")
				Else
					// Boletos (Segmento J)
					cBcoBar := Left(cCodBar, 3)
					// Busca na ZF1 passando o banco do código de barras
					// A função tratará se deve retornar regra Específica, 'O' ou '*'
					aResultRegra := BuscaRegraZF1("J/J52", cBcoPagador, cBcoBar)
				EndIf
				cModelDef := aResultRegra[1]
				cTipoDef  := aResultRegra[2]

			Else
				// --- REGRA 3: Conta Bancária (Segmento A) ---
				cBcoFav := AllTrim((_cAlias)->E2_FORBCO)
				If Empty(cBcoFav) 
					cBcoFav := AllTrim((_cAlias)->A2_BANCO) 
				EndIf

				If !Empty(cBcoFav) .And. !Empty(cBcoPagador)
					// Busca na ZF1 passando o banco do fornecedor
					// A função tratará se deve retornar regra Específica, 'O' ou '*'
					aResultRegra := BuscaRegraZF1("A", cBcoPagador, cBcoFav)

					cModelDef := aResultRegra[1]
					cTipoDef  := aResultRegra[2]
				EndIf
			EndIf
		EndIf

		// ============================================================
		// VERIFICA CONSISTÊNCIA
		// ============================================================
		If Empty(cModelDef) .Or. Empty(cTipoDef)
			AAdd(aInconsist, { ;
				(_cAlias)->SEAREC,;
				(_cAlias)->SE2REC,;
				AllTrim((_cAlias)->EA_NUM),;
				AllTrim((_cAlias)->EA_FORNECE) + "-" + AllTrim((_cAlias)->A2_NOME),;
				"Sem regra definida (Banco: " + cBcoPagador + ")" ;
				})
		Else
			// Cria Chave de Ordenação (SORT KEY)
			// AQUI ESTÁ O SEGREDO: Agrupamos por Filial e Modelo.
			// Assim, no passo seguinte, todos os iguais ficarão vizinhos.
			cSortKey := (_cAlias)->E2_FILIAL + "|" + cModelDef + "|" + cBcoPagador  
			
			// Adiciona ao Array de Processamento
			// Estrutura: { SortKey, RecSEA, RecSE2, Modelo, Tipo, FilialOrig, Bco, Age }
			AAdd(aProcessar, { cSortKey, (_cAlias)->SEAREC, (_cAlias)->SE2REC, cModelDef, cTipoDef })
		EndIf

		(_cAlias)->(DbSkip())
	EndDo
	(_cAlias)->(DbCloseArea())

	// ----------------------------------------------------------------
	// 3. TRATAMENTO DE INCONSISTÊNCIAS (Antes de gerar)
	// ----------------------------------------------------------------
	If Len(aInconsist) > 0
		If MsgYesNo("Existem " + AllTrim(Str(Len(aInconsist))) + " títulos inconsistentes. Deseja removê-los e continuar?", "Atenção")
			For nI := 1 To Len(aInconsist)
				SE2->(DbGoTo(aInconsist[nI][2]))
				If !SE2->(Eof()); RecLock("SE2", .F.); SE2->E2_NUMBOR := ""; SE2->E2_DTBORDE := CtoD(""); SE2->(MsUnlock()); EndIf
				SEA->(DbGoTo(aInconsist[nI][1]))
				If !SEA->(Eof()); RecLock("SEA", .F.); SEA->(DbDelete()); SEA->(MsUnlock()); EndIf
			Next nI
		Else
			If MsgYesNo("Imprimir relatório de erros?", "Cancelamento"); ImprimeRelatorio(aInconsist); EndIf
			// Rollback simples limpando o borderô original
			ClearBorderos(cNumBorAtual, cNumBorAtual) 
			Return(.F.)
		EndIf
	EndIf

	// ----------------------------------------------------------------
	// 4. ORDENAÇÃO E SPLIT (O CORAÇÃO DA CORREÇÃO)
	// ----------------------------------------------------------------
	If Len(aProcessar) > 0
		
		IncProc("Gerando Borderôs Agrupados...")
		
		// Ordena o array pela chave criada (Filial + Modelo + Banco...)
		// Isso garante que {Filial A, Mod 01} fiquem todos juntos, eliminando a fragmentação
		ASort(aProcessar, , , {|x, y| x[1] < y[1]})
		
		DbSelectArea('SEA')
		DbSelectArea('SE2')
		
		lPrimeiro := .T.
		
		For nI := 1 To Len(aProcessar)
			
			cChave := aProcessar[nI][1] // A chave de quebra
			
			// Verifica Quebra
			If lPrimeiro
				cBorDest  := cNumBorAtual // O primeiro lote aproveita o número gerado pelo padrão
				cKeyAnt   := cChave
				lPrimeiro := .F.
			Else
				If cChave != cKeyAnt
					// Mudou Filial, Modelo ou Banco -> Gera Novo Número
					cBorDest := Soma1(Pad(cBorDest, nTamNroBor), nTamNroBor)
					
					// Valida Colisão
					SEA->(dbSetOrder(2))
					While SEA->(DbSeek(xFilial("SEA") + cBorDest + "P", .T.)) .Or. SEA->(DbSeek(xFilial("SEA") + cBorDest, .T.))
						cBorDest := Soma1(cBorDest)
					EndDo
					
					If cBorDest > cBorFinal
						cBorFinal := cBorDest
					EndIf
					cKeyAnt := cChave
				EndIf
			EndIf
			
			// Grava Dados Definitivos
			SEA->(DbGoTo(aProcessar[nI][2])) // Recno SEA
			If !SEA->(Eof())
				RecLock("SEA", .F.)
				SEA->EA_MODELO  := aProcessar[nI][4] // Modelo calculado
				SEA->EA_TIPOPAG := aProcessar[nI][5] // Tipo calculado
				SEA->EA_APROVAC := cAprvBor
				SEA->EA_XDTPAG  := dDtBor
				SEA->EA_NUMBOR  := cBorDest
				SEA->(MsUnlock())
				
				SE2->(DbGoTo(aProcessar[nI][3])) // Recno SE2
				If !SE2->(Eof())
					RecLock("SE2", .F.)
					SE2->E2_NUMBOR := cBorDest
					SE2->(MsUnlock())
				EndIf
			EndIf
			
		Next nI
		
		// ----------------------------------------------------------------
		// 5. ATUALIZA CONTROLE (MV E P01)
		// ----------------------------------------------------------------
		If GetMV("MV_NUMBORP") < cBorFinal
			PutMV("MV_NUMBORP", cBorFinal)
		Endif

		// Atualiza P01 (Tabela de Pré-Borderô, se usada)
		If Select("P01") > 0 // Só se a tabela existir no dicionário ativo
			_cAliasP01 := GetNextAlias()
			cQuery := " SELECT P01.R_E_C_N_O_ AS P01REC, SEA.EA_MODELO, SEA.EA_TIPOPAG, SEA.EA_NUMBOR AS NEWBOR "
			cQuery += " FROM " + RetSqlName("P01") + " P01 "
			cQuery += " INNER JOIN " + RetSqlName("SEA") + " SEA ON SEA.EA_FILORIG = P01.P01_FILORI AND SEA.EA_PREFIXO = P01.P01_PREFIX AND SEA.EA_NUM = P01.P01_NUM AND SEA.EA_PARCELA = P01.P01_PARCEL AND SEA.EA_TIPO = P01.P01_TIPO AND SEA.D_E_L_E_T_ = ' ' "
			cQuery += " WHERE P01.D_E_L_E_T_ = ' ' AND P01.P01_FILIAL = '" + xFilial("P01") + "' AND P01.P01_NUMBOR = '" + cNumBorAtual + "' "
			
			_cAliasP01 := MPSysOpenQuery(ChangeQuery(cQuery))
			DbSelectArea('P01')
			While !(_cAliasP01)->(EoF())
				P01->(DbGoTo((_cAliasP01)->P01REC))
				RecLock("P01", .F.)
				P01->P01_MODELO  := (_cAliasP01)->EA_MODELO
				P01->P01_TIPPAG  := (_cAliasP01)->EA_TIPOPAG
				P01->P01_APROVA  := cAprvBor
				P01->P01_XDTPAG  := dDtBor
				P01->P01_NUMBOR  := (_cAliasP01)->NEWBOR
				P01->(MsUnlock())
				(_cAliasP01)->(DbSkip())
			EndDo
			(_cAliasP01)->(DbCloseArea())
		EndIf
		
	EndIf

	//atualizar banco, agencia e conta 
	AtuSe2Bordero(cBorDest)

Return(.T.) 

//---------------------------------------------------------------------
/*/{Protheus.doc} BuscaRegraZF1
Busca a Modalidade e Tipo na tabela ZF1 com lógica de:
1. Match Exato (Banco Fav = Banco Fav)
2. Match 'O' (Banco Fav = 'O' e Bancos Diferentes)
3. Match '*' (Genérico)
Prioridade fixa = '01'.
@author     Wanderley M Silva
@since      11/12/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function BuscaRegraZF1(cSegmento, cBcoPag, cBcoFav)
	Local aRet      := {"", ""}
	Local cQuery    := ""
	Local cAliasQry := GetNextAlias()
	Local cModCand  := ""
	Local cTipCand  := ""
	Local nPesoCand := 0 // 3=Exato, 2=Outros, 1=Generico
	Local cDbFav    := ""

	// Query busca TODAS as regras possíveis para este Segmento e Pagador
	// Onde o Favorecido seja Igual, Wildcard (*) ou Outros (O)
	cQuery := " SELECT ZF1_BCOFAV, ZF1_FORMPG, ZF1_TIPPG FROM " + RetSqlName("ZF1")
	cQuery += " WHERE 1=1"
	cQuery += " AND ZF1_FILIAL = '" + xFilial("ZF1") + "' "
	cQuery += " AND ZF1_SEGTO = '" + cSegmento + "' "
	cQuery += " AND ZF1_BCOPAG  IN ('" + cBcoPag + "', '*') "
    cQuery += " AND ZF1_BCOFAV  IN ('" + cBcoFav + "', '*', 'O') "
    cQuery += " AND ZF1_ATIVO = 'S' "
    cQuery += " AND D_E_L_E_T_ = ' ' ""


	// Ordena por Prioridade (se campo existir e estiver populado) para ajudar na escolha
	// Mas a lógica abaixo garante a hierarquia de especificidade.
	cQuery += " ORDER BY ZF1_PRIORI "

	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))

	While (cAliasQry)->(!Eof())

		cDbFav := AllTrim((cAliasQry)->ZF1_BCOFAV)

		// Avalia o registro atual
		If cDbFav == cBcoFav
			// Match Exato - Peso 3 (Máximo)
			// Se achou exato, já é o vencedor.
			cModCand  := (cAliasQry)->ZF1_FORMPG
			cTipCand  := (cAliasQry)->ZF1_TIPPG
			nPesoCand := 3
			Exit

		ElseIf cDbFav == "O"
			// Match 'O' - Peso 2
			// Só é válido se Pagador != Favorecido
			If cBcoPag != cBcoFav .And. nPesoCand < 2
				cModCand  := (cAliasQry)->ZF1_FORMPG
				cTipCand  := (cAliasQry)->ZF1_TIPPG
				nPesoCand := 2
			EndIf

		ElseIf cDbFav == "*"
			// Match '*' - Peso 1
			// Só assume se não tiver achado nada melhor antes
			If nPesoCand < 1
				cModCand  := (cAliasQry)->ZF1_FORMPG
				cTipCand  := (cAliasQry)->ZF1_TIPPG
				nPesoCand := 1
			EndIf
		EndIf

		(cAliasQry)->(DbSkip())
	EndDo

	// Retorna o melhor candidato encontrado
	If nPesoCand > 0
		aRet[1] := cModCand
		aRet[2] := cTipCand
	EndIf

	(cAliasQry)->(DbCloseArea())

Return aRet

//---------------------------------------------------------------------
/*/{Protheus.doc} BuscaDadosZF1
Busca simples na ZF1 quando já temos o Modelo (Regra 1).
@author     Wanderley M Silva
@since      11/12/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function BuscaDadosZF1(cFormPag)
	Local aRet      := {cFormPag, ""}
	Local cQuery    := ""
	Local cAliasQry := GetNextAlias()

	// Ajustar se o campo chave da ZF1 for ZF1_COD ou ZF1_FORMPG conforme dicionario
	cQuery := " SELECT ZF1_TIPPG FROM " + RetSqlName("ZF1")
	cQuery += " WHERE D_E_L_E_T_ = ' ' "
	cQuery += " AND ZF1_FILIAL = '" + xFilial("ZF1") + "' "
	cQuery += " AND ZF1_FORMPG = '" + cFormPag + "' "

	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))

	If (cAliasQry)->(!Eof())
		aRet[2] := (cAliasQry)->ZF1_TIPPG
	EndIf

	(cAliasQry)->(DbCloseArea())
Return aRet

//---------------------------------------------------------------------
/*/{Protheus.doc} ImprimeRelatorio
Gera CSV com inconsistências.
@author     Wanderley M Silva
@since      11/12/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function ImprimeRelatorio(aDados)
	Local cArquivo := GetTempPath() + "Inconsistencias_" + DTOS(Date()) + "_" + StrTran(Time(),":","") + ".csv"
	Local nH       := 0
	Local nX       := 0
	Local cLine    := ""

	nH := FCreate(cArquivo)
	If nH > 0
		cLine := "TITULO;FORNECEDOR;MOTIVO_ERRO" + CRLF
		FWrite(nH, cLine)
		For nX := 1 To Len(aDados)
			cLine := aDados[nX][3] + ";" + aDados[nX][4] + ";" + aDados[nX][5] + CRLF
			FWrite(nH, cLine)
		Next nX
		FClose(nH)
		ShellExecute("OPEN", cArquivo, "", "", 1)
	EndIf
Return

//---------------------------------------------------------------------
/*/{Protheus.doc} ClearBorderos
Rollback completo: Limpa SE2 e deleta SEA para a faixa de borderôs gerada.
@author     Wanderley M Silva
@since      11/12/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function ClearBorderos(cBorIni, cBorFim)
	Local cQueryDel
	Local cAliasDel := GetNextAlias()
	Local lSucess  := .F.

	// Seleciona todos os títulos na SEA que estejam nessa faixa de borderô (do Ini ao Fim)
	// para limpar a SE2 correspondente
	cQueryDel := "SELECT R_E_C_N_O_ AS DELREC, EA_PREFIXO, EA_NUM, EA_PARCELA, EA_TIPO FROM " + RetSqlName("SEA")
	cQueryDel += " WHERE EA_FILIAL = '" + xFilial("SEA") + "' "
	cQueryDel += " AND EA_NUMBOR >= '" + cBorIni + "' "
	cQueryDel += " AND EA_NUMBOR <= '" + cBorFim + "' "
	cQueryDel += " AND D_E_L_E_T_ = ' ' "

	cAliasDel := MPSysOpenQuery(ChangeQuery(cQueryDel))

	// 2. Prepara ambiente (Índice fora do loop)
	DbSelectArea("SE2")
	SE2->(DbSetOrder(1)) // Filial + Prefixo + Num + Parcela + Tipo

	DbSelectArea("SEA") // Garante que a área da SEA está aberta

	While !(cAliasDel)->(Eof())

		// --- Atualiza SE2 ---
		lSucess  := .F.
		If SE2->(DbSeek(xFilial("SE2") + (cAliasDel)->EA_PREFIXO + (cAliasDel)->EA_NUM + (cAliasDel)->EA_PARCELA + (cAliasDel)->EA_TIPO))
			RecLock("SE2", .F.)
			SE2->E2_NUMBOR  := ""
			SE2->E2_DTBORDE := CtoD("")
			//SE2->E2_SITUACA:= " "
			SE2->(MsUnlock())
			lSucess  := .T.
		EndIf

		// --- Deleta SEA (Usando o RECNO trazido na mesma query) ---
		If lSucess
			SEA->(DbGoTo((cAliasDel)->DELREC))
			RecLock("SEA", .F.)
			SEA->(DbDelete())
			SEA->(MsUnlock())
		EndIf

		(cAliasDel)->(DbSkip())
	EndDo

	(cAliasDel)->(DbCloseArea())
Return

//---------------------------------------------------------------------
/*/{Protheus.doc} ProcessaManual
Lógica legada para processamento de borderô manual.
@author     Rodrigo Salomão (Adaptado)
@since      17/10/2025
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function ProcessaManual(cNumBorAtual)
	Local cQuery
	Local _cAliasSEA
	Local _cAliasP01

	Local aVars  := U_F0102005()
	Local dDtBor := aVars[1]
	U_F0102006("__dDtBor")

	_cAliasSEA := GetNextAlias()
	cQuery := " SELECT SEA.R_E_C_N_O_ AS SEAREC FROM " + RetSqlName("SEA") + " SEA "
	cQuery += " WHERE 1=1 AND SEA.D_E_L_E_T_ = ' ' "
	cQuery += " AND SEA.EA_FILIAL = '" + xFilial("SEA") + "' "
	cQuery += " AND SEA.EA_NUMBOR = '" + cNumBorAtual + "' "

	_cAliasSEA := MPSysOpenQuery(ChangeQuery(cQuery))

	DbSelectArea('SEA')
	While(!(_cAliasSEA)->(EoF()))
		SEA->(DbGoTo((_cAliasSEA)->SEAREC))
		If(!SEA->(EoF()))
			RecLock("SEA", .F.)
			SEA->EA_APROVAC := ""
			SEA->EA_XDTPAG  := dDtBor
			SEA->(MsUnlock())
		EndIf
		(_cAliasSEA)->(DbSkip())
	EndDo
	(_cAliasSEA)->(DbCloseArea())

	_cAliasP01 := GetNextAlias()

	cQuery := " SELECT P01.R_E_C_N_O_ AS P01REC FROM " + RetSqlName("P01") + " P01 "
	cQuery += " WHERE 1=1 AND P01.D_E_L_E_T_ = ' ' "
	cQuery += " AND P01.P01_FILIAL = '" + xFilial("P01") + "' "
	cQuery += " AND P01.P01_NUMBOR = '" + cNumBorAtual + "' "

	_cAliasP01 := MPSysOpenQuery(ChangeQuery(cQuery))

	DbSelectArea('P01')
	While(!(_cAliasP01)->(EoF()))
		P01->(DbGoTo((_cAliasP01)->P01REC))
		RecLock("P01", .F.)
		P01->P01_APROVA := ""
		P01->P01_XDTPAG := dDtBor
		P01->(MsUnlock())
		(_cAliasP01)->(DbSkip())
	EndDo
	(_cAliasP01)->(DbCloseArea())

	//atualizar banco, agencia e conta 
	AtuSe2Bordero(cNumBorAtual)
Return

//---------------------------------------------------------------------
/*/{Protheus.doc} AtuSe2Bordero
Atualiza o banco, agencia e conta no bordero
@author     Pedro Oliveira 
@since      11/08/2026
@version    1.0 
/*/
//---------------------------------------------------------------------
Static Function AtuSe2Bordero(cNumBorAtual)
	Local cQuery := ""
	Local aArea := GetArea()
	Local cAliasQry := ""
	cQuery := " SELECT "
	cQuery += " SE2.R_E_C_N_O_ AS SE2REC,SEA.EA_PORTADO, SEA.EA_AGEDEP, SEA.EA_NUMCON "
	cQuery += " FROM " + RetSqlName("SEA") + " SEA "	
	cQuery += " INNER JOIN " + RetSqlName("SE2") + " SE2 ON SE2.D_E_L_E_T_ = ' ' "
	cQuery += " AND SE2.E2_FILIAL  = SEA.EA_FILIAL "
	cQuery += " AND SE2.E2_PREFIXO = SEA.EA_PREFIXO "
	cQuery += " AND SE2.E2_NUM     = SEA.EA_NUM "
	cQuery += " AND SE2.E2_PARCELA = SEA.EA_PARCELA "
	cQuery += " AND SE2.E2_TIPO    = SEA.EA_TIPO "
	cQuery += " AND SE2.E2_FORNECE = SEA.EA_FORNECE "
	cQuery += " AND SE2.E2_LOJA    = SEA.EA_LOJA "
	cQuery += " WHERE 1=1 "
	cQuery += " AND SEA.D_E_L_E_T_ = ' ' "
	cQuery += " AND SEA.EA_FILIAL  = '" + xFilial("SEA") + "' "
	cQuery += " AND SEA.EA_NUMBOR = '" + cNumBorAtual + "' "

	cAliasQry := MPSysOpenQuery(ChangeQuery(cQuery))
	While (cAliasQry)->(!Eof())

		SE2->(DbGoTo((cAliasQry)->SE2REC))
		RecLock("SE2", .F.)
		SE2->E2_XBCOPAG := (cAliasQry)->EA_PORTADO		
		SE2->E2_XAGEPAG := (cAliasQry)->EA_AGEDEP
		SE2->E2_XCTAPAG := (cAliasQry)->EA_NUMCON
		SE2->(MsUnlock())		
		(cAliasQry)->(DbSkip())
	EndDo
	(cAliasQry)->(DbCloseArea())

	RestArea(aArea)
Return
