#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F90SE5GRV

O ponto de entrada F90SE5GRV será utilizado na gravacao de dados complementares na baixa a baixar automática.

@type function
@author Gilvan Reis
@since 22/12/2025
@see 
/*/
User function F90SE5GRV()

    Local aArea := FWGetArea()

    IF AllTrim(SE2->E2_TIPO) == "PA" .AND. !(SE2->E2_XSTAPRO $ "P/R")// Não esteja pendente de aprovação e recusado

        SE2->E2_XSTAPRO := "A" //Atualiza o status da legenda de mov. bancarios

    Endif
    
    FWRestArea(aArea)
 
Return nil
