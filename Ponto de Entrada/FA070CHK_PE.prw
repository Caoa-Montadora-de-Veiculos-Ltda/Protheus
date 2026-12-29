#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} FA070CHK
            Ponto de entrada do FINA070 ao entrar na baixa a receber
            (fA070Tit, FINA070.PRX:932-936), SE1 posicionado; .F. não baixa.
            EIC09 (MIT041 - Claim, Garantia e Reembolso, GAP ID 219): título do
            Controle Fin Import (E1_ORIGEM = F0121910) só é baixado pelo SIGAEIC
            (U_F0121911 "TRAVA"). Títulos da LSMW e do Repatriamento não têm trava.

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@return     logical, .T. libera a baixa
@history    20/10/2026; Joni; Criação (PE livre na CAOA).
/*/
//-------------------------------------------------------------------
User Function FA070CHK()
    Local lRet      := .T.

    If FindFunction("U_F0121911")
        lRet        := U_F0121911("TRAVA", "baixado", "FA070CHK")
    EndIf

Return lRet
