#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} FA050UPD
Ponto de entrada executado antes da entrada nas rotinas de inclusão, alteração
e exclusão de títulos a pagar. Retorno .F. interrompe a operação.
@type function
@version 1212510
@author Saulo Colpa
@since 23/11/2026
@return Logical, .T. permite prosseguir
/*/
User Function FA050UPD()
	Local lRet := .T.

	If FindFunction( "U_F0192723" )
		lRet := U_F0192723()
	EndIf

Return lRet
