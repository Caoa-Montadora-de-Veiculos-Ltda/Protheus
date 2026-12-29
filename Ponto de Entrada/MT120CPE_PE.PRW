#Include "TOTVS.ch"

/*/{Protheus.doc} MT120CPE
Ponto de entrada executado após o carregamento das variáveis de cabeçalho.

@type   User Function
@author Rafael Riego
@since  12/01/2026
/*/
User Function MT120CPE()

    Local lCopia    As Logical
    Local nOperacao As Numeric

    nOperacao   := paramIXB[1]
    lCopia      := paramIXB[2]

    If FindFunction("U_F0150301")
        U_F0150301(nOperacao, lCopia)
    EndIf

    If FindFunction("U_F0144807")
        U_F0144807(,nOperacao, lCopia)
    EndIf

Return Nil
