#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} FA090TX

    O ponto de entrada FA090TX sera executado apos a baixa automatica a pgar do titulo no SE2.

    @type 		User function
    @author 	Gilvan Reis
    @since 		24/10/2026
    @see        https://tdn.totvs.com/pages/releaseview.action?pageId=6071158
/*/
User Function FA090TX()
 
    Local aArea     := FwGetArea()
    Local aAreaSE2  := SE2->(FwGetArea())    
        
    //Envia Outbound BAIXACONTASPAGAR para o DealerNet
    If SE2->E2_SALDO == 0 .And. AllTrim(SE2->E2_ORIGEM) == "CTPAGP20" .And. !Empty(SE2->E2_XIDP20)
        U_F01DCPBX(.T.)
    EndIf
  
    FwRestArea(aAreaSE2)
    FwRestArea(aArea)
 
Return nil
