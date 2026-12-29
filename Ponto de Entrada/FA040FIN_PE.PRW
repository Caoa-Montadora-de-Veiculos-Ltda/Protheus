#Include "TOTVS.ch"

/*/{Protheus.doc} FA040FIN
Ponto de entrada para gravação de dados adicionais no contas a receber no momento da inclusão (antes do fim da transação).

@type       User Function
@author     Rafael Riego
@since      31/07/2025
@project    Fortbras
/*/
User Function FA040FIN()

    //Gravação de dados adicionais na Inclusão do Contas a Receber 
    If Findfunction("U_F0120301")
        U_F0120301(.T.)
    EndIf

Return Nil
