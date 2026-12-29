#Include "TOTVS.ch"

/*/{Protheus.doc} MT097GRV
Ponto de entrada para definir se a alçada deve ou não ser criada ou resetada.

@type       User Function
@author     Rafael Riego
@since      16/09/2025
@see        https://tdn.totvs.com/pages/releaseview.action?pageId=6085380
/*/
User Function MT097GRV() As Logical
    //paramixb = {aDocto,dDataRef,nOper,cDocSF1,lResiduo,cAprov,cUsuario,cGrupo}
    Local aDocumento    As Array
    Local lGrvAlcada    As Logical
    Local lReseta       As Logical
    Local nOperacao     As Numeric
    //cDocto		:= aDocto[1]
    //cTipoDoc		:= aDocto[2]
    //nValDcto		:= aDocto[3]
    //cAprov		:= aDocto[4]
    //cUsuario		:= aDocto[5]
    aDocumento  := paramIXB[1] 
    lGrvAlcada  := .T.
    nOperacao   := paramIXB[3]

    //Somente alçada Pedido de Compra
    If aDocumento[2] $ "PC|IP"
        //Id 448 - Grava alçada se for alteração do campo C7_XSTATU2 para Em Elaboração igual a 2 = Não
        If FwIsInCallStack("U_F0144801")
            lGrvAlcada := .T.
        ElseIf FwIsInCallStack("A120GRAVA")

            //Id 448 - Somente segue caso o pedido de compra não esteja em elaboração
            If !(U_F0144805())
                //Id 167 - Reset de alçada quando campos parametrizados são alterados
                If ALTERA .And. FindFunction("U_F0116703")
                    //Se verdadeiro reseta a alçada - forma anterior
                    lReseta     := U_F0116703(nOperacao)
                    //devido ao fato da alteração de pedido sempre mexer nos campos C7_CONAPRO, sempre reseta para restaurar posteriormente
                    lGrvAlcada  := .T.
                Else
                    lGrvAlcada := .T. //Id 542 - Inclusão sem status em elaboração
                EndIf
            Else
                lGrvAlcada := .F.
            EndIf
        EndIf
    ElseIf aDocumento[2] $ "IM"
        //Não grava alçada quando documento é igual a 0. Dessa forma não é gerada uma linha na SCR e as respectivas DBM
        If aDocumento[3] == 0
            lGrvAlcada := .F.
        EndIf
    EndIf

Return lGrvAlcada
