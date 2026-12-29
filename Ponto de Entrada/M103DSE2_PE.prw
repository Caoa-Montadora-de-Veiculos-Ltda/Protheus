#Include "TOTVS.ch"

/*/{Protheus.doc} M103DSE2
Ponto de entrada da exclusão do documento de entrada (MATA103), para cada título a pagar da nota, com a SE2 posicionada.
@type    User function
@author  Joni Lima
@since   11/12/2026
@version 12.1.2510
@return  Nil
@history 11/12/2026; Joni Lima; Chamado 001068 - criação
/*/
User Function M103DSE2()

	//Exclui o abatimento do imposto retido no PA, gravado com a nota - chamado 001068
	If FindFunction("U_F0119913")
		U_F0119913(.T.)
	EndIf

Return Nil
