#include "totvs.ch"

/*/{Protheus.doc} VLDATUSLD
Inibir a atualização da tabela SB2 na rotina de Pedidos de Venda e consequentemente os reclock da tabela.
@type function
@version 1.00
@author felizardo.luiz
@since 24/10/2025
@return logical, .T. - Atualiza a SB2
                 .F. - Nao atualiza a SB2
/*/
User Function VLDATUSLD()

    Local lRet := .T.

    Conout("VLDATUSLD: Inicio...")

    If FWIsInCallStack("U_ZPROCWS")
        Conout("VLDATUSLD: Inibindo atualizacao da SB2 por chamada do U_ZPROCWS")
        lRet := .F.
    EndIf

    Conout("VLDATUSLD: ...fim (" + cValToChar(lRet) + ").")

Return(lRet)
