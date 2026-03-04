#INCLUDE "RESTFUL.CH"
#INCLUDE "TOPCONN.CH" 
#INCLUDE "TBICONN.CH"
#INCLUDE "TOTVS.CH"
  
/*/{Protheus.doc} ZCONSXML
Funcao generica de consulta XML no TSS e TOTVSColoboracao
@type   Function
@author Cintia Araujo
@since  06/12/2024
@version 12
@Obs Validador XML https://jsonformatter.org/xml-validator
/*/
User Function ZCONSXML(cDocumento, cSerie, lNfSaida)
   
    Local   cIdEnt     := ''        As Character
    Local   XmlNf      := ''        As Character
    Local   cError     := ''        As Character
    Local   _lJob	   := IsBlind() As Logical 
    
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
@type   Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCONSXMLNS(cIdEnt, cDocumento, cSerie )

    Local   oWebServ As Object
    Local   cURL	 As Character
    Local   cXmlRet	 As Character

    Private cVersao	 As Character

    DbSelectArea("SF2")
    SF2->(DBSetOrder(1))
    If !SF2->(MsSeek(FWxFilial("SF2") + PadR(cDocumento, TamSX3("F2_DOC")[1]) + PadR(cSerie, TamSX3("F2_SERIE")[1])))
        fGrvMsg("Nota fiscal nao encontrada para o documento " + cDocumento + " serie " + cSerie)
        Return "" 
    Endif

    DBSelectArea("SA1")
    SA1->(DBSetOrder(1))
    If !SA1->(MsSeek(FWxFilial("SA1") + SF2->F2_CLIENTE + SF2->F2_LOJA))
        fGrvMsg("Cliente nao encontrado para a nota " + cDocumento + " serie " + cSerie)
        Return ""
    EndIf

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
        oWebServ:cCNPJDESTInicial	:= SA1->A1_CGC
        oWebServ:cCNPJDESTFinal		:= SA1->A1_CGC
        oWebServ:CCHVINICIAL		:= SF2->F2_CHVNFE
        oWebServ:CCHVFINAL			:= SF2->F2_CHVNFE  
        oWebServ:nDiasparaExclusao	:= 0

    cXmlRet	:= ZCONSXMLPR(oWebServ)

Return(cXmlRet)

/*/{Protheus.doc} fGrvMsg
Grava na variavel global cMsgTSS a mensagem de erro para ser retornada no response da API
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 2/27/2026
@param cMsg, character, Mensagem a ser gravada na variavel global cMsgTSS
/*/
Static Function fGrvMsg(cMsg)

    If cMsgTSS != Nil
        cMsgTSS += cMsg + CRLF
    EndIf
Return

/*/{Protheus.doc} ZCONSXMLNE
Funcao para preparar a consulta para Notas de ENTRADA
@type   Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCONSXMLNE(cIdEnt, cDocumento, cSerie )
    
    Local   oWebServ As Object
    Local   cURL	 As Character
    Local   cXmlRet	 As Character

    Private cVersao	 As Character

    DbSelectArea("SF1")
    SF1->(DbSeek( xFilial("SF1") + cDocumento + cSerie ))

    DbSelectArea("SF1")
    SF1->(DBSetOrder(1))
    If !SF1->(MsSeek(FWxFilial("SF1") + PadR(cDocumento, TamSX3("F1_DOC")[1]) + PadR(cSerie, TamSX3("F1_SERIE")[1])))
        fGrvMsg("Nota fiscal nao encontrada para o documento " + cDocumento + " serie " + cSerie)
        Return "" 
    Endif

    DBSelectArea("SA1")
    SA1->(DBSetOrder(1))
    If !SA1->(MsSeek(FWxFilial("SA1") + SF1->F1_FORNECE + SF1->F1_LOJA))
        fGrvMsg("Cliente nao encontrado para a nota " + cDocumento + " serie " + cSerie)
        Return ""
    EndIf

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
        oWebServ:cCNPJDESTInicial	:= SA1->A1_CGC
        oWebServ:cCNPJDESTFinal		:= SA1->A1_CGC
        oWebServ:CCHVINICIAL		:= SF1->F1_CHVNFE
        oWebServ:CCHVFINAL			:= SF1->F1_CHVNFE  
        oWebServ:nDiasparaExclusao	:= 0

    cXmlRet	:= ZCONSXMLPR(oWebServ)

Return(cXmlRet)

/*/{Protheus.doc} ZCONSXMLPR
Busca o XML no WebService de NFe
@type  Function
@author Victor G. Matos
@since 01/04/2025
@version 1.00
@param oWebServ, Object, Objeto do WebService já configurado para consulta
@return character, XML da NFe ou vazio caso não encontre ou haja erro
/*/
Static Function ZCONSXMLPR(oWebServ)

    Local oWsRet	as Object
    Local oXmlNfe	as Object
    Local cXmlRet	as Character
    Local cXmlRet64 as Character
    Local nI		as Numeric

    cXmlRet	:= ""
    If(oWebServ:RETORNANOTAS())
        oWsRet := oWebServ:oWsRetornaFxResult
        //GAP228 -Integração Faturamento Autoware - DAC 07/02/2024
        //Retornar em branco caso não tenha dados do XML, não colocar Tag, alterado  nfeProc para NFe
        If Len(oWsRet:OWSNOTAS:OWSNFES3) > 0 
            cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)
                FreeObj(oXmlNfe)
            Next nI
        Else
            fGrvMsg("TSS: Nenhum XML encontrado para os parametros informados.")
            FreeObj(oWsRet)
            Return ""
        Endif

        FreeObj(oWsRet)
        //GAP228 -Integração Faturamento Autoware - DAC 07/02/2024
        //Retornar em branco caso não tenha dados do XML, não colocar Tag, alterado  nfeProc para NFe
        If !Empty(cXmlRet) 
            cXmlRet	+= '</nfeProc>'
        Endif  
    Else  
        fGrvMsg("Erro ao consultar o XML: " + IIf(Empty(GetWscError(3)), GetWscError(1), GetWscError(3)) + "...")
    EndIf
    cXmlRet64 := cXmlRet
    FreeObj(oWebServ)

Return cXmlRet64
