#Include "Totvs.ch"

/*/{Protheus.doc} M070VLUS
Ponto de entrada M070VLUS (MATA070 - Bancos): valida a operação (ParamIxb = nOpc) antes de abrir e, no MVC,
na exclusão. Retorno lógico: .F. não deixa seguir.
Chamado 001041 (MIT031 GAP227): não deixa excluir banco cujo Banco Emp (A6_XBCOEM) já foi usado em baixas da
Baixa em Massa/Lote CAOA (E5_XBCOEM), porque a contabilização e o cancelamento do lote localizam o banco por ele.
Nas demais operações não muda nada.
@type user function
@author Joni (TOTVS)
@since 04/12/2026
@version 12.1.2510
@return logico, .T. permite seguir
/*/
User Function M070VLUS()

    Local nOpc := IIf(ValType(ParamIxb) == "N", ParamIxb, 0)

    If nOpc == 5 .And. FindFunction("U_F432BDEL")
        Return U_F432BDEL("M070VLUS")
    EndIf

Return .T.
