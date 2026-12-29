#Include "TOTVS.ch"

/*/{Protheus.doc} MT097EST
Ponto de entrada localizado após a confirmação de estorno da alçada.
Não possui parâmetros IXB.

@type       User Function
@author     Rafael Riego
@since      25/09/2025
@project    CAOA
/*/
User Function MT097EST()
    GrvLogEst()
Return Nil

/*/{Protheus.doc} GrvLogEst
Realiza a gravação do log de estorno.

@type       Static Function
@author     Rafael Riego
@since      25/09/2025
@project    CAOA
/*/
Static Function GrvLogEst()

    Local cObs      As Character
    Local cStatus   As Character

    If SCR->CR_TIPO == "PC" .Or. SCR->CR_TIPO == "IP"
        cStatus := "PC " + AllTrim(SCR->CR_NUM) + " aprovação estornada "
        cObs    := "Estonado por "
        cObs    += RetCodUsr() + "-" + FwGetUserName(RetCodUsr()) + " em " + DToC(Date()) + Iif(Left(Time(), 2) $ "00/01", " à ", " às ") + Time()
        //Efetua Log do estorno de aprovação na SC referente ao PC atual
        U_LogSCxPC(SCR->CR_NUM, cStatus, cObs)
    EndIf

Return Nil
