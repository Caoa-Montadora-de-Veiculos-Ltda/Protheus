#Include "TOTVS.ch"

/*/{Protheus.doc} CN300RCM
Altera validação para que o usuário seja questionado se deseja gerar uma nova revisão do contrato mesmo com medições em aberto.
No caso de rotina automática a validação segue sendo a padrão (não permitindo).

@type   User Function
@author Rafael Riego
@since  15/12/2025
@see    https://tdn-homolog.totvs.com/pages/releaseview.action?pageId=602803072
@return logical, se permite gerar nova revisão do contrato ou não
/*/
User Function CN300RCM() As Logical

    Local cContrato     As Character
    Local cQueryRevi    As Character
    Local lGeraRevis    As Logical

    cContrato   := paramIXB[1]
    cQueryRevi  := ChangeQuery(paramIXB[2])
    lGeraRevis  := .T.

    If MPSysExecScalar(cQueryRevi, "QTD") > 0
        // Caso seja execução automática mantém validação padrão (não permite gerar nova revisão)
        If (lGeraRevis := !(IsBlind()))
            lGeraRevis := FwAlertYesNo("Há medições em aberto do contrato, deseja prosseguir?", "Atenção!")
        EndIf

        If !lGeraRevis
            Help(Nil, Nil, "Mediçao", Nil, "O contrato selecionado possui medição em aberto.", 1, 0, Nil, Nil, Nil, Nil, Nil,;
                {"Encerre a medição antes de gerar a revisão."})
        EndIf
    EndIf

Return lGeraRevis
