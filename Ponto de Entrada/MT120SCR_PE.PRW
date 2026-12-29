#Include "TOTVS.ch"

/*/{Protheus.doc} MT120SCR
Ponto de entrada localizado antes da abertura da ativação da dialog (MATA120).

@type       User Function
@author     Rafael Riego
@since      16/09/2025
/*/
User Function MT120SCR()

    //Local oDlgPE := paramIXB

    If FindFunction("U_F0116701")
        U_F0116701()
    EndIf

Return Nil
