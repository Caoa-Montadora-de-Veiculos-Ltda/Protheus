#Include "Totvs.ch"

/*/{Protheus.doc} F340GRV  

    O ponto de entrada F340GRV permite ações complementares após a compensação de contas a pagar. 
    As tabelas relacionadas estarão posicionadas para consulta.
    
    @type    Function
    @author  Gilvan Reis
    @since   24/10/2026
    @return  Nil
    @see     https://tdn.totvs.com/pages/releaseview.action?pageId=74645538
    /*/

User Function F340GRV()

    Local aArea     := FwGetArea()
    Local aAreaSE2  := SE2->(FwGetArea())    
        
    //Envia Outbound BAIXACONTASPAGAR para o DealerNet
    If SE2->E2_SALDO == 0 .And. AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
        U_F01DCPBX(.T.)
    EndIf
  
    FwRestArea(aAreaSE2)
    FwRestArea(aArea)

Return Nil
