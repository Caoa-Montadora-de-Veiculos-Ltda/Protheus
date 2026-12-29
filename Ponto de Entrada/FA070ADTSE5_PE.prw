#Include "Totvs.ch"

/*/{Protheus.doc} FA070ADTSE5
Ponto de entrada FA070ADTSE5 (FINA070 - baixa de RA e NCC): executado pela fa070Adiant depois da gravação da
baixa, posicionado em cada registro da SE5 gerado e antes do lançamento contábil (LP 520). O padrão baixa RA e
NCC por esse caminho, que não passa pelo SE5FI070.
Chamado 001041 (MIT031 GAP227): na Baixa em Massa/Lote CAOA (U_F0143201) grava a referência bancária do lote
(E5_XBCOEM, E5_XBXFIL, E5_XBXCTB) e guarda os RECNOs da baixa (U_F432SE5). Fora dela não faz nada.
@type user function
@author Joni (TOTVS)
@since 08/12/2026
@version 12.1.2510
/*/
User Function FA070ADTSE5()

    Local aArea := FWGetArea()

    If FwIsInCallStack("U_F0143201") .And. FindFunction("U_F432SE5")
        U_F432SE5()
    EndIf

    FWRestArea(aArea)

Return Nil
