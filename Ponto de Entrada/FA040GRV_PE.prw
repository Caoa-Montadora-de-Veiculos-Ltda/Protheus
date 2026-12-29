#include "totvs.ch"

//-------------------------------------------------------------------
/*/{Protheus.doc} FA040GRV
            Ponto de entrada do FINA040 depois de gravar o título a receber na
            inclusão, antes do MsUnlock (FINA040.PRX:7762-7765), SE1 posicionado.
            EIC09 (MIT041 - Claim, Garantia e Reembolso, GAP ID 219): rastro P55
            "IN" dos títulos de prefixo EIC carregados pela LSMW (U_F0121914; fora
            da LSMW não faz nada).

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@return     nil
@history    20/10/2026; Joni; Criação (PE livre na CAOA).
/*/
//-------------------------------------------------------------------
User Function FA040GRV()

    If FindFunction("U_F0121914")
        U_F0121914("INCLUI")
    EndIf

Return Nil
