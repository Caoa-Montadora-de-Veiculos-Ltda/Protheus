#Include "TOTVS.ch"

/*/{Protheus.doc} M110MONT
Ponto de entrada localizado na montagem da tela padrão da rotina de Solicitação de Compra.

@project    ID 134 - MIT031 ID 29
@type       User Function
@author     Rafael Riego
@since      10/09/2025
/*/
User Function M110MONT()

    Local cSC1Num   As Character
    Local lCopia    As Logical
    LOcal nOperacao As Numeric

    cSC1Num     := paramIXB[1]
    nOperacao   := paramIXB[2]
    lCopia      := paramIXB[3]

    //Não entra se for chamado pelo gerador de solicitacao de compras ou por execauto
    If !IsInCallStack("U_IMPCSV") .And. !(IsBlind())
        U_F0102902(nOperacao, lCopia)
    Endif

Return Nil
