#Include "TOTVS.ch"

/*/{Protheus.doc} F0160401
Função de validação do campo condição do gatilho D1_COD para DKD_XDESCC.

@type   User Function
@author Rafael Riego
@since  20/02/2026
@return logical, verdadeiro caso deva gatilhar
/*/
User Function F0160401() As Logical

	Local nPosPC    As Numeric
    Local lExecuta  As Logical

    lExecuta := .T.

    If (lExecuta := AllTrim(FunName()) != "MATA910")
	    If (nPosPC := AScan(aHeader, {|header| AllTrim(header[2]) == "D1_PEDIDO"})) > 0
            lExecuta := Empty(aCols[n][nPosPc])
        EndIf
    EndIf

Return lExecuta
