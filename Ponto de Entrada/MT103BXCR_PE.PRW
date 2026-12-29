#Include "TOTVs.ch"

/*/{Protheus.doc} MT103BXCR
Define se deve compensar título NCC gerado ou não.

@type   User Function 
@author Rafael Riego
@since  24/11/2026
@return logical, verdadeiro caso deva seguir com a compensação
/*/
User Function MT103BXCR() As Logical

    Local aRecSE1           As Array
    Local aRecNCC           As Array
    Local lCompensa := .T.  As Logical
    Local nTotalDev         As Numeric

    nTotalDev := paramIXB[1]
    aRecSE1   := paramIXB[2]
    aRecNCC   := paramIXB[3]

    //Id/Gap 000964 - Não compensa NF de devolução para desmembrar posteriormente o título NCC
    If FwIsInCallStack("VEIXA002") .And. FwIsInCallStack("VEIXX000") .And. FwIsInCallStack("VX000EMINF")
        lCompensa := .F.
    EndIf

Return lCompensa
