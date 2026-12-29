#include 'totvs.ch'

/*/{Protheus.doc} MTA910E
Ponto de entrada para tratamento de alguma customizacao antes da exclusao NF manual de entrada (LIVROS FISCAIS)
@author Renato B
@type function
@since 24/11/2025
/*/
User Function MTA910E

	If FindFunction( "U_F0140601")
		U_F0140601()
	EndIf

Return
