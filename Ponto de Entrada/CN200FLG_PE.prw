#Include 'Protheus.ch'

//-----------------------------------------------------------------------------
/*/{Protheus.doc} CN200FLG
Ponto de Entrada para informar quais solicitações de compras podem ser selecionadas, 
através da opção "Importar Solicitações de Compras".
@type User Function
@author Wanderley M Silva
@since 18/09/2025
@version 1.0
@history 18/09/2025; Wanderley M Silva; Criação e padronização da rotina.
@return cRet, Character, Retorna ' ' para permitir a exibição da linha ou 'X' para bloquear.
/*/
//-----------------------------------------------------------------------------
User Function CN200FLG()
	//--- Declaração de Variáveis ---
	Local cTipo As Character
	Local cRet  As Character
	//--- Inicialização de Variáveis ---
	cTipo := SuperGetMV("COA_GCSCTP",, "ZRCO")
	cRet  := "X" // Inicia bloqueando a linha por padrão

	// Verifica se o tipo do item da SC está contido na string de tipos permitidos
	If AllTrim(SC1->C1_XCODREQ) $ cTipo
		// Se estiver, permite a exibição do registro no browse
		cRet := " "
	Endif

Return cRet
