#Include "TOTVS.ch"

/*/{Protheus.doc} F050ALT
Ponto de entrada para gravação de dados adicionais no contas a pagar no momento da alteração (após o tudo ok).

@type       User Function
@author     Rafael Riego
@since      01/08/2025
@project    Fortbras
/*/
User Function F050ALT()

    //Gravação de dados adicionais na Inclusão do Contas a Pagar
    If Findfunction("U_F0120302")
        U_F0120302()
    EndIf

Return Nil
