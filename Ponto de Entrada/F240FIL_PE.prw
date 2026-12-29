#Include "TOTVS.ch"


/*/{Protheus.doc} F240FIL
O ponto de entrada F240FIL pode ser utilizado para montar um filtro 
personalizado após preenchimento da tela de dados do borderô. 
Ele será executado antes da abertura da tela de seleção dos títulos, 
onde essa tela (markbrowse) já estará com o filtro do ponto de entrada aplicado.
Usado para filtrar titulos que não estao com Bloqueio Adm. CAOA (ID 006)
@type   user function
@author Plinio Ribeiro
@since  15/09/2026
@example (examples)
@see https://tdn.totvs.com/pages/releaseview.action?pageId=632830662
/*/
User Function F240FIL()
 
    Local cFiltro  As Character

    cFiltro := "E2_XBLOCKP == ' ' .AND. !(E2_XSTAPRO $ 'PR')"

Return cFiltro
