#INCLUDE "PROTHEUS.CH" 
#INCLUDE "FWMVCDEF.CH"
#Include "TOTVS.ch"

/*/{Protheus.doc} F0249910
Valida a quantidade digitada se o produto for um serviço
@author 	Gilvan Reis
@since  	08/01/26
@           SIGAGCT - Contrato   
@history    usado como gatilho no campo CNE_VLTOT
/*/
User Function F0249910(_Id)

    Local aArea      := GetArea()
    Local lVenda     := .F.
    Local lCompra    := .F.
    Local nQuant     := 0
    Local nVlUnit    := 0
    Local nVltot     := 0
    Local cContra    := ""
    Local cRevisa    := ""
    Local cPlani     := ""
    Local cTpContr   := ""
    Local oModel     := FwModelActive()
    Local oModelcne
    Local cFilVld       := xFilial("CNA")
    
    lVenda  := Cn121RetSt( "VENDA"  , 0, /*cPlan*/, /*cContra*/, .F., oModel ) 
    lCompra := Cn121RetSt( "COMPRA" , 0, /*cPlan*/, /*cContra*/, .F., oModel )   

    oModelcne  := oModel:GetModel('CNEDETAIL') 
    oModelcxn  := oModel:GetModel('CXNDETAIL')

    cContra := oModelcxn:GetValue("CXN_CONTRA") 
    cRevisa := oModelcxn:GetValue("CXN_REVISA") 
    cPlani  := oModelcxn:GetValue("CXN_NUMPLA") 
        
    nVlTot   := oModelcne:GetValue("CNE_VLTOT")
    nVlUnit  := oModelcne:GetValue("CNE_VLUNIT")
    nQuant   := oModelcne:GetValue("CNE_QUANT")
        
    //posiciono na planilha do contrato e verifico se trata de um serviço
    CNA->(DbSetOrder(1))
    DbSelectArea("CNA")

    IF MsSeek(cFilVld + AvKey(cContra,"CNA_CONTRA") + AvKey(cRevisa,"CNA_REVISA") + AvKey(cPlani,"CNA_NUMERO"))

        cTpContr := CNA->CNA_XSERVI //1-Sim
    
    Endif

    If _Id == "CNE_VLTOT" .and. lCompra .and. Alltrim(cTpContr) == "1" 
        
        //Refaz o valor total
        nQuant  := 1
        nVlUnit := nVltot / nQuant

        oModelcne:LoadValue("CNE_QUANT"  , 1      )                
        oModelcne:LoadValue("CNE_VLUNIT" , nVlUnit) 
        oModelcne:LoadValue("CNE_VLTOT"  , nVltot )

        /* Atualizo os valores liquidos da planilha da medição */
                      
        oModelcxn:LoadValue("CXN_VLLIQD", RefreshGrd(oModelcne))
                    
    Endif

    CNA->(DbCloseArea())

    RestArea(aArea)

Return nVlUnit

/*/{Protheus.doc} RefreshGrd
    Retorna os valores dos produtos para atualizar os valores liquidos da planilha da medição

@author 	Gilvan Caetano
@since  	08/01/26
@           SIGAGCT - Contrato
@return  	Soma do valor total dos produtos
/*/
Static Function RefreshGrd(oModelcne)

    Local nLinha    := 0
    Local nVliqPlan := 0

    For nLinha := 1 To oModelcne:Length()
  
        oModelcne:GoLine(nLinha)
                  
        If !oModelcne:IsDeleted()
                        
            nVliqPlan += oModelcne:GetValue("CNE_VLTOT")
  
        EndIf
    Next

Return nVliqPlan

/*/{Protheus.doc} F0249911
Valida a quantidade digitada se o produto for um serviço
@author 	Gilvan Reis
@since  	16/01/26
@           SIGAGCT - Contrato   
@history    usado como Vld. usuario no campo CNE_VLTOT
/*/
User Function F0249911()

    Local lRet := .T.
    Local oModel        := FWModelActive()
    Local cFilVld       := xFilial("CNA")
    Local cContra       := ""
    Local cRevisa       := ""
    Local cPlani        := ""
    Local nVlTot        := 0

    //Evita a execução da validação via gatilho por outro campo da linha
    IF !FWIsInCallStack("A121VLDGAT")

        oModelcne  := oModel:GetModel('CNEDETAIL') 
        oModelCXN  := oModel:GetModel('CXNDETAIL')

        cContra := oModelCXN:GetValue("CXN_CONTRA") 
        cRevisa := oModelCXN:GetValue("CXN_REVISA") 
        cPlani  := oModelCXN:GetValue("CXN_NUMPLA") 
        nVlTot  := oModelcne:GetValue("CNE_VLTOT")
        
        CNA->(DbSetOrder(1))
        DbSelectArea("CNA")

        IF MsSeek(cFilVld + AvKey(cContra,"CNA_CONTRA") + AvKey(cRevisa,"CNA_REVISA") + AvKey(cPlani,"CNA_NUMERO"))

            If CNA->CNA_XSERVI <> "1"//Se não é contrato de servico nao altera o valor total

                cTitHlp         := "Atenção"
                cMsgErr         := "Alteração não permitida para este tipo de contrato !!"                 
                
                oModelcne:LoadValue("CNE_VLTOT"  , nVltot )

                MsgAlert( cMsgErr   , cTitHlp)
                lRet := .F.
               
            Endif
        Endif

        CNA->(DbCloseArea())

    Endif

Return lRet                                                                                                        
