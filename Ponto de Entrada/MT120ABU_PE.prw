#INCLUDE "Protheus.ch"


//-----------------------------------------------------------------------------
/*/{Protheus.doc} MT120ABU
    Ponto de entrada na tela de produtos para direcionar os botes INCLUIR e ALTERAR para a celula de cadastros  
    @type  Function
    @author Wanderley M Silva
    @since 20/01/2025
    @version version
    @see MATA120, F0119902

    Histórico de Alterações:

    * 29/07/2019 - CAOA - Gilvan - Retirado a opção da rotina padrao de incluir adiantamento.
/*/

User Function MT120ABU()   

Local   nI       := 0
Private aButtons := ParamIXB[1] 

For nI := 1 To Len(aButtons)
    If ALLTRIM(aButtons[nI][1]) == "FINIMG32"

        aDel(aButtons,nI)
        aSize(aButtons, Len(aButtons)-1)

        EXIT
    EndIf
Next nI

Return(aButtons)
