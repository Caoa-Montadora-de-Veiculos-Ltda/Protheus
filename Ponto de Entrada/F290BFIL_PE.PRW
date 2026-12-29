#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F290BFIL
    Ponto de Entrada F290BFIL

    @description
        P.E. para adicionar um filtro na mBrowse da rotina FINA290 (Aglutinação de Títulos).
        Este exemplo complexo primeiro aplica um filtro fixo para títulos não bloqueados
        e depois abre uma tela de parâmetros (ParamBox) para que o usuário informe,
        opcionalmente, uma Natureza específica para filtrar os títulos.

    @type User Function
    @author Wanderley M Silva
    @since 23/07/2024
    @version 1.0
    @return cFiltro, Character, String contendo a expressão de filtro a ser aplicada.
    @see FINA290
/*/

User Function F290BFIL()

    Local cFiltro as Character

    cFiltro := ""

    //Nao apresenta titulos bloqueados, pendentes de aprovacao ou reprovados
    cFiltro := "E2_XBLOCKP = ' ' AND E2_XSTAPRO NOT IN ('P','R') "

Return(cFiltro)
