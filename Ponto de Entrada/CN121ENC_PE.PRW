
#Include "TOTVS.ch"

/*/{Protheus.doc} CN121ENC
Ponto de entrada localizado no final da rotina de encerramento de medição (CN121MedEnc).

@author Rafael Riego
@since  04/08/2026
/*/
User Function CN121ENC()

    Local lForaTrans    As Logical
    Local lSucesso      As Logical

    lForaTrans  := paramIXB[1] //.T. = dentro da transação; .F. = fora
    lSucesso    := paramIXB[2] //.T. = sucesso na rotina; .F. = erro

    If !lForaTrans
        If FindFunction("U_F0120905") .And. !(FwIsInCallStack("U_F0120903")) //Apenas executa para a chamada padrão
            U_F0120905(lSucesso, CND->(RecNo()))
        EndIf

        If FindFunction("U_F0120906") .And. !lSucesso //Somente em caso de erro
            U_F0120906()
        EndIf
    EndIf

Return Nil
