#Include "Totvs.ch"

/*/{Protheus.doc} SE5FI070
Ponto de entrada SE5FI070 (FINA070 - baixa a receber): executado depois da gravação da baixa, posicionado em
cada registro da SE5 gerado pela baixa e antes do lançamento contábil (LP 520).
Chamado 001041 (MIT031 GAP227): na Baixa em Massa/Lote CAOA (U_F0143201) grava a referência bancária do lote
(E5_XBCOEM, E5_XBXFIL, E5_XBXCTB) e guarda os RECNOs da baixa (U_F432SE5). Fora dela não faz nada.
@type user function
@author Joni (TOTVS)
@since 04/12/2026
@version 12.1.2510
/*/
User Function SE5FI070()

    Local aArea := FWGetArea()

    If FwIsInCallStack("U_F0143201") .And. FindFunction("U_F432SE5")
        U_F432SE5()
    EndIf

    FWRestArea(aArea)

Return Nil
