#Include "TOTVS.ch"

/*/{Protheus.doc} IDI500INV
Ponto de entrada na exclusão da Invoice do Embarque/Desembaraço (EICDI500, PE_EXCLUSAO_INVOICE).
Não permite excluir a Invoice com parcela de câmbio vinculada a Contrato FINIMP.

@type       User Function
@author     Joni
@since      30/10/2026
@project    CAOA
@return     logical, verdadeiro caso a Invoice possa ser excluída
/*/
User Function IDI500INV() As Logical

    Local cCodFinImp    As Character
    Local cParam        As Character
    Local lReturn       As Logical

    cParam  := IIf(ValType(ParamIXB) == "A", ParamIXB[1], ParamIXB)
    lReturn := .T.

    If cParam == "PE_EXCLUSAO_INVOICE"
        cCodFinImp := U_F0108310(M->W6_HAWB, WORK_SW9->W9_INVOICE, WORK_SW9->W9_FORN, WORK_SW9->W9_FORLOJ)
        If !(Empty(cCodFinImp))
            lReturn := .F.
            Help(Nil, Nil, "Contrato FINIMP", Nil, "Invoice com parcela de câmbio vinculada ao Contrato FINIMP " + cCodFinImp + ".",;
                1, 0, Nil, Nil, Nil, Nil, Nil, {"Desvincule a parcela do contrato antes de excluir a Invoice."})
        EndIf
    EndIf

Return lReturn
