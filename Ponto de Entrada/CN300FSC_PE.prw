#Include 'Protheus.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CN300FSC
Ponto de Entrada para filtrar os itens de Solicitação de Compra (SC1)
apresentados para seleção em rotinas do módulo de Gestão de Contratos.
@type User Function
@author Wanderley M Silva
@since 18/09/2025
@version 1.0
@history 18/09/2025; Wanderley M Silva; Criação da rotina de filtro.
@return lRet, Logical, Retorna .T. para apresentar o item ou .F. para ocultá-lo.
/*/
//-----------------------------------------------------------------------------
User Function CN300FSC()
	//--- Declaração de Variáveis ---
	Local lRet  As Logical
	Local cTipo As Character

	lRet  := .F. // Inicia bloqueando a linha por padrão (mais seguro)
	cTipo := SuperGetMV("COA_GCSCTP",, "ZRCO")


	// Verifica se o tipo do item da SC está contido na string de tipos permitidos
	If AllTrim(SC1->C1_XCODREQ) $ cTipo
		// Se estiver, permite a exibição do registro no browse
		lRet := .T.
	Endif

Return lRet
