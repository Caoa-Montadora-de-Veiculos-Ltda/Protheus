#Include "TOTVS.ch"

/*/{Protheus.doc} M461DUPCR
Ponto de entrada localizado no final da inclusão do título receber ou pagar na rotina MATA103/MATXATU.

@type       User Function
@author     Rafael Riego
@since      18/09/2025
@project    CAOA
/*/
User Function M461DUPCR()

    If FindFunction("U_F0120801")
        U_F0120801()
    EndIf

Return Nil
