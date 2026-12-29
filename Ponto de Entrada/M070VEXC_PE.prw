#Include "Totvs.ch"

/*/{Protheus.doc} M070VEXC
Ponto de entrada M070VEXC (MATA070 - Bancos, exclusão pela rotina antiga): valida a exclusão do banco posicionado.
Retorno lógico: .F. não deixa excluir.
Chamado 001041 (MIT031 GAP227): não deixa excluir banco cujo Banco Emp (A6_XBCOEM) já foi usado em baixas da
Baixa em Massa/Lote CAOA (E5_XBCOEM).
@type user function
@author Joni (TOTVS)
@since 04/12/2026
@version 12.1.2510
@return logico, .T. permite excluir
/*/
User Function M070VEXC()

    If FindFunction("U_F432BDEL")
        Return U_F432BDEL("M070VEXC")
    EndIf

Return .T.
