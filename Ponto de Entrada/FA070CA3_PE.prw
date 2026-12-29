#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} FA070CA3
            Ponto de entrada do FINA070 antes do cancelamento ou da exclusão da
            baixa a receber (fa070can, FINA070.PRX:4479-4481), PARAMIXB = nOpcx
            (5 cancela, 6 exclui), SE1 posicionado; .F. não cancela.
            EIC09 (MIT041 - Claim, Garantia e Reembolso, GAP ID 219): título do
            Controle Fin Import (E1_ORIGEM = F0121910) só tem a baixa cancelada
            pelo SIGAEIC (U_F0121911 "TRAVA").

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@return     logical, .T. libera o cancelamento/exclusão da baixa
@history    20/10/2026; Joni; Criação (PE livre na CAOA).
/*/
//-------------------------------------------------------------------
User Function FA070CA3()
    Local lRet      := .T.
    Local nOpcx     := 5

    If Type("PARAMIXB") == "N"
        nOpcx       := PARAMIXB
    EndIf

    If FindFunction("U_F0121911")
        lRet        := U_F0121911("TRAVA", IIf(nOpcx == 6, "ter a baixa excluída", "ter a baixa cancelada"), "FA070CA3")
    EndIf

Return lRet
