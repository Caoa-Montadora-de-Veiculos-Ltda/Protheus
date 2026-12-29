#Include "Protheus.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} FA050PAR
Geração de conteúdo no campos durante gravação das parcelas de Desdobramento
@type User Function
@author Wanderley M Silva / CAOA
@since 24/09/2025
@version 1.0
@history 24/09/2025; Wanderley M Silva; Criação
@return aRet, Array, Array com os campos e valores a serem adicionados/modificados no registro.
/*/
//-----------------------------------------------------------------------------
User Function FA050PAR()
	//--- Declaração de Variáveis ---
	Local cXBLOCKP   As Character
	Local nValtit    As Numeric
	Local nMoeda     As Numeric
	Local nTxMoeda   As Numeric
	Local lAprov     As Logical
	Local cMsg       As Character
	//--- Inicialização de Variáveis ---

	cXBLOCKP   := SuperGetMv("COA_WFBLCK",, "")
	nValtit    := SE2->E2_VALOR
	nMoeda     := SE2->E2_MOEDA
	nTxMoeda   := SE2->E2_TXMOEDA
	lAprov     := .F.
	cMsg       := ""

	// Verifica na tabela ZE8 se o tipo do título dispara o workflow de aprovação
	lAprov := (Posicione("ZE8", 1, xFilial("ZE8") + E2_XTPSAP, "ZE8_GERAWF") == 'S')

	IF lAprov
		// Se a moeda não for 1 (Real), converte o valor pela taxa
		IF nMoeda <> 1
			nValtit := nValtit * nTxMoeda
		ENDIF

		// Chama a função de aprovação
		cMsg := U_F050Aprov(xFilial("SE2"), SE2->E2_PREFIXO, SE2->E2_NUM, SE2->E2_PARCELA, SE2->E2_TIPO, SE2->E2_FORNECE, SE2->E2_LOJA, nValtit, SE2->E2_XTPSAP, "SE2", SE2->E2_MOEDA, SE2->E2_TXMOEDA,.F.)
		
		// Se a aprovação foi iniciada (retornou mensagem), adiciona os campos de status no buffer
		IF !Empty(cMsg)
            SE2->E2_XSTAPRO := "P"    
			SE2->E2_XHISTAL := cMsg    
			SE2->E2_XBLOCKP := cXBLOCKP
		ENDIF
	ENDIF

Return(NIL)

