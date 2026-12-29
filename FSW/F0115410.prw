#include "totvs.ch"
/*/{Protheus.doc} F0115410 
            Rotina para validação do preenchimento do campo CNE_QUANT
            Acionamento realizado pelo Valid do campo CNE_QUANT (X3_VALID)

@author     Alexandre Caetano
@since      27/11/2025
@version    12.1.2410
@history    13/01/26 - Gilvan - Validação p/ contrato de servico - Gap 000499
*/
User Function F0115410()
    Local lRet          as Logical
    Local cMsgErr       as Character
    Local cTitHlp       as Character
    Local dCNE_XDTMED   as Date
    Local dDtFim        as Date
    Local nQuant        as Numeric
    Local oModel        := FWModelActive()
    Local oModelCNE     := oModel:GetModel("CNEDETAIL")
    Local oModelCXN     := oModel:GetModel('CXNDETAIL')

    dCNE_XDTMED := oModelCNE:GetValue("CNE_XDTMED")
    dDtFim      := oModelCNE:GetValue("CNE_DTFIMM")
    lRet        := .T.
    nQuant      := 0

    If !Empty( dCNE_XDTMED ) .and.  dCNE_XDTMED > date()
        cTitHlp         := "F0115410 | Atenção!"
        cMsgErr         := "Data Inicial da medição fora do prazo."         
        oModelCNE:LoadValue("CNE_QUANT"  ,nQuant)
        if !isBlind()
            MsgAlert( cMsgErr   , cTitHlp)
        else
           Conout( FWTimeStamp() + "|" + cTitHlp + CRLF + cMsgErr )
        Endif
    EndIf
    //Chamado 000467 funcional Danilo ajustado por (Ronaldo Dantas - FSW) - Totvs 11/12/2025
    If (!Empty(dDtFim) .And. dDtFim < Date())
        cTitHlp         := "F0115410 | Atenção!"
        cMsgErr         := "Data Final da medição fora do prazo."       
        oModelCNE:LoadValue("CNE_QUANT"  ,nQuant)
        if !isBlind()
            MsgAlert( cMsgErr   , cTitHlp)
        else
           Conout( FWTimeStamp() + "|" + cTitHlp + CRLF + cMsgErr )
        Endif        
    Endif
    
    IF fCtrServ(oModelCXN)

        If oModelCNE:GetValue("CNE_QUANT") <> 1

            cTitHlp         := "Atenção"
            cMsgErr         := "Para contratos do tipo serviço a quantidade deve ser igual a 1       
            oModelCNE:LoadValue("CNE_QUANT" ,1) //Restauro qtd para um
        
            if !isBlind()
                MsgAlert( cMsgErr   , cTitHlp)
            else
                Conout( FWTimeStamp() + "|" + cTitHlp + CRLF + cMsgErr )
            Endif   

        EndIf

    Endif

Return(lRet)

/*/{Protheus.doc} fCtrServ 
        
    Retorna se o contrato é de serviço para aplicar validacoes especificas

@author     Gilvan Caetano
@since      12/01/2025
@version    12.1.2410
@history 
*/
Static Function fCtrServ(oModelCXN)

    Local lTpCtr := .F.

    cContra := oModelCXN:GetValue("CXN_CONTRA") 
    cRevisa := oModelCXN:GetValue("CXN_REVISA") 
    cPlani  := oModelCXN:GetValue("CXN_NUMPLA") 
    
    CNA->(DbSetOrder(1))
    DbSelectArea("CNA")

    IF Dbseek(xFilial("CNA") + AvKey(cContra,"CNA_CONTRA") + AvKey(cRevisa,"CNA_REVISA") + AvKey(cPlani,"CNA_NUMERO"))

        If CNA->CNA_XSERVI == "1" 
            lTpCtr := .T.
        Endif
    Endif

    CNA->(DbCloseArea())

Return lTpCtr
