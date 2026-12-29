#Include "Totvs.ch"

/*/{Protheus.doc} MT120COR	
PE para adicionar novas regras/legendas no browse da rotina de Pedido de Compra (MATA121/MATA120).

@type       User Function
@version    1.0
@author     Rafael Riego
@since      12/09/2025
@return     array, array contendo as regras e cores das legendas
/*/
User Function MT120COR() As Array

    Local aCoresNew As Array

    aCoresNew := ParamIXB[1]

    //Id 139 - Garante o reset da variável estática sempre que for a abertura do browse
    If FindFunction("U_F0113901")
        U_F0113901(.F.)
    EndIf

    //Id 200 - Gap 035
    If FindFunction("U_F0103503")
        aCoresNew := U_F0103503(aCoresNew)
    EndIf

    //Id 239 - Guarda a variável aCores para uso posterior na carga do campo C7_XLEGBRW.
    //Sempre deve ser o último bloco a ser executado
    If FindFunction("U_F0123903")
        U_F0123903(aCoresNew)
    EndIf

Return aCoresNew
