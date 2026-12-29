#include "protheus.ch"

/*/{Protheus.doc} F430BXA

Ponto de entrada que permite complementar a gravação de complementos das baixas CNAB a pagar do retorno bancário.

@type function
@author Gilvan Reis
@since 22/12/2025
@see 
/*/ 
User Function F430BXA()

    Local aArea   := FWGetArea()
 
    IF SE2->E2_TIPO == "PA" .AND. !(SE2->E2_XSTAPRO $ "P/R")// Não esteja pendente de aprovação e recusado

        RecLock("SE2",.F.)
        SE2->E2_XSTAPRO := "A" //Atualiza o status da legenda de mov. bancarios
        SE2->(MsUnlock())

    EndIf

    FWRestArea(aArea)
 
Return Nil
