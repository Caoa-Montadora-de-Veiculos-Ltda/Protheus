/*/{Protheus.doc} EICPNF02
Chamado no início do processamento de cada NF da Nota Mãe do EIC.
@type function
@version 1.00
@author felizardo.luiz
@since 08/09/2025
/*/
User Function EICPNF02()

    If Type("cUltSerNF") = "U"
        Public cUltSerNF := ""
    EndIf

    cUltSerNF := cSerie

Return()
