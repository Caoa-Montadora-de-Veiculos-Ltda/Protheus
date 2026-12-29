
/*/{Protheus.doc} MT110VLD
Ponto de entrada de validação inicial na inicialização da rotina MATA110.

@author Rafael Riego
@since  14/05/2026
@param  logical, verdadeiro caso deva seguir
/*/
User Function MT110VLD() As Logical

    Local lOk       As Logical
    Local nOperacao As Numeric

    lOk         := .T.
    nOperacao   := paramIXB[1]

    If FindFunction("U_F0112001")
        lOk := U_F0112001(nOperacao)
    EndIf

Return lOk
