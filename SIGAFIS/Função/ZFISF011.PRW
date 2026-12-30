#Include "totvs.ch"

/*/{Protheus.doc} ZFISF011
Verifica se ao menos uma das funções da lista está na pilha de execução.
@type Function
@author Luiz Alves Felizardo
@since 29/12/2026
@param aFuncoes, array, Nomes das funções (User Function com o prefixo U_)
@param cAchou, character, Retorna por referência o nome encontrado
@return logical, .T. se alguma função da lista estiver na pilha
/*/
User Function ZFISF011(aFuncoes)

	Local lAchou := .F.
	Local nI     := 0
	Local nTotal := 0

	Default aFuncoes := {}

	nTotal := Len(aFuncoes)

	For nI := 1 To nTotal
		If FWIsInCallStack(aFuncoes[nI])
			lAchou := .T.
			Exit
		EndIf
	Next nI

Return lAchou
