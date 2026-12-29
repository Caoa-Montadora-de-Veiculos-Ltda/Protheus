#Include "TOTVS.ch"

/*/{Protheus.doc} MTA120G1
Ponto de entrada para preencher o array aRetG1 para uso posterior nos pontos de entrada MTA120G2 e MTA120G3.
Array:  {1 = cA120Num; 2 = INCLUI; 3 = ALTERA; 4 = lDeleta; 5 = itens de SC no PC antes da gravacao (somente na alteracao)}

@type       User Function
@author     Rafael Riego
@since      25/09/2025
@project    CAOA
@history    04/11/2026, Odair Junior, Chamado 000937 - posicao 5 com os itens de SC ja vinculados ao PC (U_ZCF028SC)
/*/
User Function MTA120G1() As Array

    Local aRetG1    As Array
    Local cNumPed   As Character
    Local lDeleta   As Logical

    cNumPed := paramIXB[1]
    lInclui := paramIXB[2]
    lAltera := paramIXB[3]
    lDeleta := paramIXB[4]
    aRetG1  := AClone(paramIXB)

    If lDeleta
        If FindFunction("U_F0103501")
            U_F0103501(cNumPed)
        EndIf
    EndIf

    //Id 542
    If (lInclui .Or. lAltera) .And. FindFunction("U_F0144809")
        U_F0144809(lInclui)
    EndIf

    //Chamado 000937 - MIT010 93.02 Monitor SLA - Odair Junior - 04/11/2026
    //Itens de SC que ja estavam no PC antes da gravacao. O ZCOMF028 (MTA120G2) usa a lista para
    //gravar na P17 "Pedido XXXXXX Vinculado" quando o item de SC entra no PC nesta alteracao.
    If lAltera .And. FindFunction("U_ZCF028SC")
        AAdd(aRetG1, U_ZCF028SC(cNumPed))
    EndIf

Return aRetG1
