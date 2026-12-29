#INCLUDE "PROTHEUS.CH" 
#INCLUDE "FWMVCDEF.CH"
#Include "TOTVS.ch"

/*/{Protheus.doc} F0124301
@param  	
@author 	Gilvan Reis
@since  	15/10/25
@           SIGAGCT - Contrato
@return  	Retorna TES INTELIGENTE QUE PERCENTE AO PRODUTO AUTOMATICAMENTE      
@history    usado como gatilho no CNBDETAIL do CNB_XOPER
            usado como gatilho no CNBDETAIL do CNE_XOPER
/*/
User Function F0124301(_Id)

Local aArea      := GetArea()
Local cResult    := "001"
Local nTpDoc     := 0
Local cCliFor    := ""
Local cLoja      := ""
Local cProd      := ""
Local cTipoCF    := ""
Local cUfOrig    := ""
Local cOrigem    := ""
Local cTipoCli   := ""
Local lVenda     := .F.
Local lCompra    := .F.
Local oModel     := FwModelActive()
Local oModelcna  
Local oModelcnb  
Local oModelcxn  
Local oModelcne
    
    lVenda  := Cn121RetSt( "VENDA"  , 0, /*cPlan*/, /*cContra*/, .F., oModel ) 
    lCompra := Cn121RetSt( "COMPRA" , 0, /*cPlan*/, /*cContra*/, .F., oModel )  
	
    If _Id == "CNTA300"

        oModelcna  := oModel:GetModel('CNADETAIL')
        oModelcnb  := oModel:GetModel('CNBDETAIL') 

        If lVenda

            cCliFor    := oModelcna:GetValue("CNA_CLIENT")
            cLoja      := oModelcna:GetValue("CNA_LOJACL")
            cTipoCF    := "C"
            cUfOrig    := Posicione("SA1",1,XFILIAL("SA1") + cCliFor + cLoja,"A1_EST")
            cTipoCli   := Posicione("SA1",1,XFILIAL("SA1") + cCliFor + cLoja,"A1_TIPO")
            nTpDoc     := 2
        Endif

        If lCompra

            cCliFor   := oModelcna:GetValue("CNA_FORNEC")
            cLoja     := oModelcna:GetValue("CNA_LJFORN")
            cTipoCF   := "F"
            cUfOrig   := Posicione("SA2",1,XFILIAL("SA2") + cCliFor + cLoja,"A2_EST")
            nTpDoc    := 1
        Endif

        cOrigem  := FunName()
        cProd    := oModelcnb:GetValue("CNB_PRODUT")
        cOper    := oModelcnb:GetValue("CNB_XOPER")

        cResult := U_fsTesInt(nTpDoc,cOper,cCliFor,cLoja,cTipoCF,cProd,"CNB_XOPER",cTipoCli,cUfOrig,cOrigem,"CNB",oModel)
        
        If Empty(cResult)
            // Não exibe mensagem se ZCOMF359 estiver executando (importação em lote)
            If !IsInCallStack("U_ZCOMF359")
                FWAlertInfo("Não foi possivel determinar um TES para o produto: "+Alltrim(cProd)+", verifique o cadastro de TES inteligente ou digite o TES manualmente","ATENÇÃO")
            EndIf
            oModelcnb:LoadValue("CNB_XOPER", "  ")
            oModelcnb:LoadValue("CNB_TE"  , cResult)
        EndIf
    
    elseif _Id == "CNTA121"

        oModelcxn  := oModel:GetModel('CXNDETAIL')
        oModelcne  := oModel:GetModel('CNEDETAIL') 

         If lVenda

            fRetClifor(oModelcxn:GetValue("CXN_CONTRA"), oModelcxn:GetValue("CXN_NUMPLA"), oModelcxn:GetValue("CXN_REVISA"), @cCliFor, @cLoja )

            cTipoCF    := "C"
            cUfOrig    := Posicione("SA1",1,XFILIAL("SA1") + cCliFor + cLoja,"A1_EST")
            cTipoCli   := Posicione("SA1",1,XFILIAL("SA1") + cCliFor + cLoja,"A1_TIPO")
            nTpDoc     := 2
        Endif

        If lCompra
            
            fRetClifor(oModelcxn:GetValue("CXN_CONTRA"), oModelcxn:GetValue("CXN_NUMPLA"), oModelcxn:GetValue("CXN_REVISA"), @cCliFor, @cLoja )

            cTipoCF   := "F"
            cUfOrig   := Posicione("SA2",1,XFILIAL("SA2") + cCliFor + cLoja,"A2_EST")
            nTpDoc    := 1
        Endif

        cOrigem  := FunName()
        cProd    := oModelcne:GetValue("CNE_PRODUT")
        cOper    := oModelcne:GetValue("CNE_XOPER")

        cResult := U_fsTesInt(nTpDoc,cOper,cCliFor,cLoja,cTipoCF,cProd,"CNE_XOPER",cTipoCli,cUfOrig,cOrigem,"CNE",oModel)
        
        If Empty(cResult)
            // Não exibe mensagem se ZCOMF359 estiver executando (importação em lote)
            If !IsInCallStack("U_ZCOMF359")
                FWAlertInfo("Não foi possivel determinar um TES para o produto: "+Alltrim(cProd)+", verifique o cadastro de TES inteligente ou digite o TES manualmente","ATENÇÃO")
            EndIf
            oModelcne:LoadValue("CNE_XOPER", "  ")
            oModelcne:LoadValue("CNE_TES"  , cResult)
        Else
            oModelcne:LoadValue("CNE_TES"  , cResult)
        EndIf 

    Endif

RestArea(aArea)

Return cResult

/*/{Protheus.doc} fRetClifor
@param  	
@author 	Gilvan Reis
@since  	17/10/25
@           SIGAGCT - Contrato
/*/
Static Function fRetClifor(_Contra,_Plani,_Revisa,cCliFor,cLoja)

    CNA->(DbSetOrder(1))
    DbSelectArea("CNA")

    IF Dbseek(xFilial("CNA") + AvKey(_Contra,"CNA_CONTRA") + AvKey(_Revisa,"CNA_REVISA") + AvKey(_Plani,"CNA_NUMERO"))

        cCliFor := CNA->CNA_FORNEC
        cLoja   := CNA->CNA_LJFORN

    Endif
Return
