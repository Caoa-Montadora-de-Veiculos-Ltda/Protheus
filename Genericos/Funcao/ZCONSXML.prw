#INCLUDE "RESTFUL.CH"
#INCLUDE "TOPCONN.CH" 
#INCLUDE "TBICONN.CH"
#INCLUDE "TOTVS.CH"
  
/*/{Protheus.doc} ZCONSXML
Funcao generica de consulta XML no TSS e TOTVSColoboracao
@type   User Function
@author Cintia Araujo
@since  06/12/2024
@version 12
@Obs Validador XML https://jsonformatter.org/xml-validator
/*/

User Function ZCONSXML(cDocumento, cSerie, lNfSaida)
Local cIdEnt    := ''                   As Character
Local XmlNf     := ''                   As Character
Local cError    := ''                   As Character
Local _lJob		:= IsBlind()            As Logical 
   
Default lNfSaida   := .T.       // .T. = Saida - .F. = Entrada
Default lCCor      := .T.       // .T. = Carta de Correção
Default cDocumento := ''    
Default cSerie     := ''    

Begin Sequence 
    isConnTSS(@cError)
    If !Empty(cError)
        cError := "Conexão com TSS falhou "+cError
        Break 
    Endif     
	cIdEnt := getCfgEntidade(@cError)
    If !Empty(cError)
        cError := "ID Entrada falhou "+cError
        Break 
    Endif
    If lNfSaida
    	XmlNf := ZCONSXMLNS(cIdEnt, cDocumento, cSerie)
        //IF !Empty(SF2->F2_IDCCE)  
        //    XmlNf := ZCCEXML(cIdEnt, cDocumento, cSerie )               //Chamada para carta de correção xml
        //EndIF  
    Else
        XmlNf := ZCONSXMLNE(cIdEnt, cDocumento, cSerie)
    EndIf
End Sequence 
    If _lJob .And. !Empty(cError)
    	FWAlertError(cError, "ERROR")
    Endif 
    
Return(XmlNf)

/*/{Protheus.doc} ZCONSXMLNS
Funcao para preparar a consulta para Notas de SAIDA
@type   User Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCONSXMLNS(cIdEnt, cDocumento, cSerie )
Local oWebServ	        As Object
Local cURL		        As Character
Local cXmlRet	        As Character

Private cVersao	        As Character

    DbSelectArea("SF2")
    SF2->(DbSeek( xFilial("SF2") + cDocumento + cSerie ))

    cURL := PadR(GetMv('MV_SPEDURL'), 250)

    oWebServ := WsSpedCfgNFe():New()
    oWebServ:cUSERTOKEN := 'TOTVS'
    oWebServ:cID_ENT    := GetCfgEntidade() 
    oWebServ:cVersao    := '0.00'
    oWebServ:_URL       := AllTrim(cURL) + '/SPEDCFGNFe.apw'

    If(ExecWsRet(oWebServ, 'CFGVersao'))
        cVersao := oWebServ:cCfgVersaoResult
    EndIf

    FreeObj(oWebServ)

    oWebServ := WSNFeSBRA():New()
    oWebServ:cUSERTOKEN			:= 'TOTVS'
    oWebServ:cID_ENT			:= GetCfgEntidade() 
    oWebServ:_URL				:= AllTrim(cURL) + '/NFeSBRA.apw'
    oWebServ:cIdInicial			:= SF2->F2_SERIE + SF2->F2_DOC
    oWebServ:cIdFinal			:= SF2->F2_SERIE + SF2->F2_DOC
    oWebServ:dDataDe			:= SF2->F2_EMISSAO
    oWebServ:dDataAte			:= SF2->F2_EMISSAO
    oWebServ:cCNPJDESTInicial	:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    oWebServ:cCNPJDESTFinal		:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    oWebServ:CCHVINICIAL		:= SF2->F2_CHVNFE
    oWebServ:CCHVFINAL			:= SF2->F2_CHVNFE  
    oWebServ:nDiasparaExclusao	:= 0

    cXmlRet	:= ZCONSXMLPR(oWebServ)

Return(cXmlRet)

/*/{Protheus.doc} ZCONSXMLNE
Funcao para preparar a consulta para Notas de ENTRADA
@type   User Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCONSXMLNE(cIdEnt, cDocumento, cSerie )
Local oWebServ	            As Object
Local cURL		            As Character
Local cXmlRet	            As Character

Private cVersao	            As Character

    DbSelectArea("SF1")
    SF1->(DbSeek( xFilial("SF1") + cDocumento + cSerie ))

    cURL := PadR(GetMv('MV_SPEDURL'), 250)

    oWebServ := WsSpedCfgNFe():New()
    oWebServ:cUSERTOKEN := 'TOTVS'
    oWebServ:cID_ENT    := GetCfgEntidade() 
    oWebServ:cVersao    := '0.00'
    oWebServ:_URL       := AllTrim(cURL) + '/SPEDCFGNFe.apw'

    If(ExecWsRet(oWebServ, 'CFGVersao'))
        cVersao := oWebServ:cCfgVersaoResult
    EndIf

    FreeObj(oWebServ)

    oWebServ := WSNFeSBRA():New()
    oWebServ:cUSERTOKEN			:= 'TOTVS'
    oWebServ:cID_ENT			:= GetCfgEntidade() 
    oWebServ:_URL				:= AllTrim(cURL) + '/NFeSBRA.apw'
    oWebServ:cIdInicial			:= SF1->F1_SERIE + SF1->F1_DOC
    oWebServ:cIdFinal			:= SF1->F1_SERIE + SF1->F1_DOC
    oWebServ:dDataDe			:= SF1->F1_EMISSAO
    oWebServ:dDataAte			:= SF1->F1_EMISSAO
    oWebServ:cCNPJDESTInicial	:= Posicione('SA1', 1, xFilial('SA1') + SF1->F1_FORNECE + SF1->F1_LOJA, 'A1_CGC')
    oWebServ:cCNPJDESTFinal		:= Posicione('SA1', 1, xFilial('SA1') + SF1->F1_FORNECE + SF1->F1_LOJA, 'A1_CGC')
    oWebServ:CCHVINICIAL		:= SF1->F1_CHVNFE
    oWebServ:CCHVFINAL			:= SF1->F1_CHVNFE  
    oWebServ:nDiasparaExclusao	:= 0

    cXmlRet	:= ZCONSXMLPR(oWebServ)

Return(cXmlRet)

/*/{Protheus.doc} ZCONSXMLPR
Busca o XML no WebService de NFe
@type  Static Function
@author Victor G. Matos
@since 01/04/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
Static Function ZCONSXMLPR(oWebServ)
Local oWsRet	as Object
Local oXmlNfe	as Object
Local cXmlRet	as Character
Local cXmlRet64 as Character
Local nI		as Numeric

    cXmlRet	:= ""
    If(oWebServ:RETORNAFX())
        oWsRet := oWebServ:oWsRetornaFxResult
        //GAP228 -Integração Faturamento Autoware - DAC 07/02/2024
        //Retornar em branco caso não tenha dados do XML, não colocar Tag, alterado  nfeProc para NFe
        If Len(oWsRet:OWSNOTAS:OWSNFES3) > 0 
            cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
            //Endif
            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)
                FreeObj(oXmlNfe)
            Next nI
        Endif
        FreeObj(oWsRet)
        //GAP228 -Integração Faturamento Autoware - DAC 07/02/2024
        //Retornar em branco caso não tenha dados do XML, não colocar Tag, alterado  nfeProc para NFe
        If !Empty(cXmlRet) 
            cXmlRet	+= '</nfeProc>'
        Endif    
    EndIf
    cXmlRet64 := cXmlRet
    //  cXmlRet64 := Encode64(cXmlRet)
    FreeObj(oWebServ)

Return cXmlRet64
