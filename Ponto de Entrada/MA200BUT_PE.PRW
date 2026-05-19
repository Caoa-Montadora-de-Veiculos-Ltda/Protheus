#INCLUDE "TOTVS.CH"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "RWMAKE.CH"

/*/{Protheus.doc} MA200BUT_PE
P.E. - Adiciona botões na tela de manipulação PCP.
@author CAOA - A.Carlos
@since 13/04/2026
@version 1.0
@type function
/*/
USER FUNCTION MA200BUT()

    Local aRotina := PARAMIXB
    //Local aBtn    := {}

    // Exemplo: Adiciona um botao chamado "Minha Rotina"
    // Parametros: {"Nome Botao", "NomeFuncao", Descricao, {1|2|3}}
    // {1-Incluir, 2-Alterar, 3-Excluir/Visualizar} - A posicao no menu varia

    AAdd(aRotina, {"Ativar Manutenção", "U_ZPCPF012", 0, 2}) // Adiciona ao menu de Alteracao

Return aRotina
