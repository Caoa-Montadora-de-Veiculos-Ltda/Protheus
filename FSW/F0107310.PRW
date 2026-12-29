#Include "Protheus.ch"

/*/{Protheus.doc} F0107310
Obtém os emails da SC passada por parâmetro.

@type   User Function
@author desconhecido
@update Rafael Riego, 09/01/2026, tipagem e ajustes
@param  nTipo, numeric, tipo de execução. 1 para Array, 2 para String
@param  aSCEmail, character, array passado por referência para concatenar os emails
@param  cRecMail, character, string passada por referência para concatenar os emails
@param  cNumSC, character, número da SC a ser pesquisada
/*/
User Function F0107310(nTipo As Numeric, aSCEmail As Array, cRecMail As Character, cNumSC As Character)         

    Local aArea     As Array
    Local cChaveSC1 As Character

    Default nTipo       := 0
    Default aSCEmail    := {}
    Default cRecMail    := ""

    aArea       := FwGetArea()
    cChaveSC1   := FwXFilial("SC1") + cNumSC

    SC1->(DbSetOrder(1))
    If SC1->(DbSeek(cChaveSC1))
        While SC1->(!(EoF())) .And. cChaveSC1 == SC1->(C1_FILIAL + C1_NUM)
            If !(Empty(cAuxMail := AllTrim(Posicione("SY1", 01, FwXFilial("SY1") + SC1->C1_XCODCOM, "Y1_EMAIL"))))
                If nTipo == 1
                    AAdd(aSCEmail, cAuxMail)
                Else
                    cRecMail += ";" + cAuxMail
                EndIf
            EndIf
            SC1->(Dbskip())
        End
    EndIf

    FwRestArea(aArea)

Return Nil
