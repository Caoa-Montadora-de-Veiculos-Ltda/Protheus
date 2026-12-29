#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} F0123710
Valida a edição ou não do campo C7_XMOVEST
@type user function
@author user
Edson Bella
@since 02/09/2026
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
User Function F0123710()

    Local _lRet := .T.

    IF !Empty(aCols[N][GDFieldPos("C7_NUMSC")])
        _lRet := .F.
    ElseIf ALTERA .And. !Empty(SC7->C7_CONTRA)
        _lRet := .F.
    End

Return _lRet
