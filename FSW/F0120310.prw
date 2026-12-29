#INCLUDE "TOTVS.ch"
/*/{Protheus.doc} F0120310
        validaçãoo referente ID 203
@type   Function
@author Edson Bella
@since 18/11/2025    
/*/
User Function F0120310()

    /*---------------------------------------------------------------
    | Utilização do campo CNA_XSERVI alterada conforme ID 499
    | Não sendo necessario esta validação
    /*----------------------------------------------------------------*/

    /*
    Local oModel        := FWModelActive()
    Local oModelCNA     := oModel:GetModel("CNADETAIL")
    Local cCNA_XSERVI
    Local lRet          := .t.
    Local aArea         := FWGetArea()
    Local aAreaCNL      := CNL->( FWGetArea() )
    
    CNL->( dbSetOrder(1) )
    CNL->( dbSeek(xFilial("CNL")+M->CNA_TIPPLA) )

    cCNA_XSERVI := oModelCNA:GetValue("CNA_XSERVI")

    If CNL->CNL_PLSERV<>"1" .And. cCNA_XSERVI=="1"
        MsgInfo("Tipo tem que ser de Serviço", "ATENÇÃO!")
        lRet:=.f.
    ElseIf CNL->CNL_PLSERV=="1" .And. cCNA_XSERVI=="2"
        MsgInfo("Tipo não pode ser de Serviço", "ATENÇÃO!")
        lRet:=.f.
    EndIf

    FWRestArea( aArea    )
    FWRestArea( aAreaCNL )
    */
    
Return( .T. )
