#Include "Protheus.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} F050DESIMP
F050DESIMP - Geração de conteúdo no campos durante gravação das parcelas de Desdobramento
@type User Function
@author Wanderley M Silva / CAOA
@since 24/09/2025
@version 1.0
@history 24/09/2025; Wanderley M Silva; Criação
@return aRet, Array, Array com os campos e valores a serem adicionados/modificados no registro.
/*/
//-----------------------------------------------------------------------------
User Function F050DESIMP()
	//--- Declaração de Variáveis ---
	Local aRet       As Array
	Local cXBLOCKP   As Character
	Local nValtit    As Numeric
	Local nMoeda     As Numeric
	Local nTxMoeda   As Numeric
	Local lAprov     As Logical
	Local cMsg       As Character
	//--- Inicialização de Variáveis ---
	aRet       := PARAMIXB[1]
	cXBLOCKP   := SuperGetMv("COA_WFBLCK",, "")
	nValtit    := M->E2_VALOR
	nMoeda     := M->E2_MOEDA
	nTxMoeda   := M->E2_TXMOEDA
	lAprov     := .F.
	cMsg       := ""

	// Verifica na tabela ZE8 se o tipo do título dispara o workflow de aprovação
	lAprov := (Posicione("ZE8", 1, xFilial("ZE8") + M->E2_XTPSAP, "ZE8_GERAWF") == 'S')

	IF lAprov
		// Se a moeda não for 1 (Real), converte o valor pela taxa
		IF nMoeda <> 1
			nValtit := nValtit * nTxMoeda
		ENDIF

		// Chama a função de aprovação
		cMsg := U_F050Aprov(xFilial("SE2"), M->E2_PREFIXO, M->E2_NUM, M->E2_PARCELA, M->E2_TIPO, M->E2_FORNECE, M->E2_LOJA, nValtit, M->E2_XTPSAP, "SE2", M->E2_MOEDA, M->E2_TXMOEDA)
		
		// Se a aprovação foi iniciada (retornou mensagem), adiciona os campos de status no buffer
		IF !Empty(cMsg)
			Aadd(aRet, {"E2_XSTAPRO", "P"       , NIL})
			Aadd(aRet, {"E2_XHISTAL", cMsg      , NIL})
			Aadd(aRet, {"E2_XBLOCKP", cXBLOCKP  , NIL}) // <-- BUG CORRIGIDO AQUI
		ENDIF
	ENDIF

Return (aRet)

