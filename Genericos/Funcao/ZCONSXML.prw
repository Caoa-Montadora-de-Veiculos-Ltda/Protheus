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
        IF !Empty(SF2->F2_IDCCE)  
            XmlNf := ZCCEXML(cIdEnt, cDocumento, cSerie )               //Chamada para carta de correção xml
        EndIF  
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



/*/{Protheus.doc} ZCCEXML
Funcao para preparar a consulta para CC-e  Notas de SAÍDA
@type   User Function
@author Victor G. Matos
@since  01/04/2025
@version
/*/
Static Function ZCCEXML(cIdEnt, cDocumento, cSerie )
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

    //If(ExecWsRet(oWebServ, 'CFGVersao'))
    //    cVersao := oWebServ:cCfgVersaoResult
    cVersao := '1.00' 
    //EndIf

    FreeObj(oWebServ)

    oWebServ := WSNFeSBRA():New()
    oWebServ:cUSERTOKEN			:= 'TOTVS'
    oWebServ:cID_ENT			:= GetCfgEntidade() 
    oWebServ:_URL				:= AllTrim(cURL) + '/NFeSBRA.apw'
    oWebServ:cTipo              := "1"   //para o metodo TSS: 0 - Todos (XML e PDF) / 1 - XML / 2 - PDF
    oWebServ:cIdInicial			:= SF2->F2_SERIE + SF2->F2_DOC
    oWebServ:cIdFinal			:= SF2->F2_SERIE + SF2->F2_DOC
    oWebServ:dDataDe			:= SF2->F2_EMISSAO
    oWebServ:dDataAte			:= SF2->F2_EMISSAO
    oWebServ:cCNPJDESTInicial	:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    oWebServ:cCNPJDESTFinal		:= Posicione('SA1', 1, xFilial('SA1') + SF2->F2_CLIENTE + SF2->F2_LOJA, 'A1_CGC')
    oWebServ:CCHVINICIAL		:= Substr(SF2->F2_IDCCE,9,44)+"01"
    oWebServ:CCHVFINAL			:= Substr(SF2->F2_IDCCE,9,44)+"01" 
    oWebServ:nDiasparaExclusao	:= 0

    cXmlRet	:= ZCCARTAXML(oWebServ)

Return(cXmlRet)


/*/{Protheus.doc} ZCCARTAXML
Busca o XML no WebService de Carta de Correção
@type  Static Function
@author Victor G. Matos
@since 28/11/2025
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
(examples)
@see (links_or_references)
/*/
Static Function ZCCARTAXML(oWebServ)
Local oWsRet	as Object
Local cXmlRet	as Character
Local cXmlRet64 as Character
Local nI		as Numeric
Local cErro     := ""
Local cAviso    := ""
Local cDestino  := "C:\TEMP\"
Local nTot      := 0
Local xXML      := .F.
Local lPDFCust  := existBlock("CCEPDF")
Local lShowReg  := !isBlind()    //  FWIsInCallStack("Processa") .and. !isBlind()

private oCCe        := nil
private oRetorno    := nil
private oXmlExp     := nil

    cXmlRet	:= ""

    //iif(lShowReg,procRegua(1),nil)
    //iif(lShowReg,IncProc("Realizando consulta da(s) carta(s) de correção..."),nil) //Realizando consulta da(s) carta(s) de correção...  

    if oWebServ:NFeExpEvento()

       oWsRet := oWebServ:oWSNFEEXPEVENTORESULT
   
        if Valtype(oWsRet:OWSRETEXPEVENTO) == "A"

           //iif(lShowReg,ProcRegua(nTot),nil)
        
           nTot := len(oWsRet:OWSRETEXPEVENTO)

            for nI := 1 to nTot
                oCCe    := oWsRet:OWSRETEXPEVENTO[nI]
                cIdCCe  := oCCe:CID_EVENTO
                cPDF    := oCCe:CPDF
                cXml    := oCCe:CXML
                xXMl    := nil
                xPDF    := nil

                 //Exportação de XML
                if lCCor  //!(cOpcExp == "2")
                    if !empty(cXml)

                        cXml := EncodeUTF8(cXml)
                        oXmlExp := XmlParser(cXml,"_",@cErro,@cAviso)
                        if (ccetype("oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE")<>"U") .and. (ccetype("oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE:_INFEVENTO")<>"U")
                            cVerCte := Iif(ccetype("oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT ") <> "U", oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT , '')
                            cCabCTe   := '<procEventoCTe xmlns="http://www.portalfiscal.inf.br/cte" versao="'+cVerCte+'">'
                            cEventoCTe:= XmlSaveStr(oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE,.F.)
                            cRetEvento:= XmlSaveStr(oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE,.F.)
                            cRodapCTe := '</procEventoCTe>'
                            cXml := cCabCTe+cEventoCTe+cRetEvento+cRodapCTe
                        endIf

                       // xXMl := memoWrite(cDestino+SubStr(cIdCCe,3)+"-cce.xml", cXml)

                    else
                        conout("O arquivo XML da CC-e está em branco." + " ["+cIdCCe+"]")// "O arquivo XML da CC-e está em branco
                    endIf
                Endif
           
                freeobj(oCCe)
                oCCe := nil
                freeobj(oXmlExp)
                oXmlExp := nil
            next
          
            freeobj(oRetorno)
            oRetorno := nil

        endIf

//        If Len(oWsRet:OWSNOTAS:OWSNFES3) > 0 
//            cXmlRet	:= '<nfeProc xmlns="http://www.portalfiscal.inf.br/nfe" versao="' + cVersao + '">'
            //Endif
//            For nI := 1 To Len(oWsRet:OWSNOTAS:OWSNFES3)
//                oXmlNfe := oWsRet:OWSNOTAS:OWSNFES3[nI] 
//                cXmlRet	+= AllTrim(oXmlNfe:oWSNFe:cXML) + AllTrim(oXmlNfe:oWSNFe:cXMLPROT)
//                FreeObj(oXmlNfe)
//            Next nI
//        Endif

        FreeObj(oWsRet)
        If !Empty(cXmlRet) 
            cXmlRet	+= '</nfeProc>'
        Endif    
    EndIf
    cXmlRet64 := cXmlRet
    //  cXmlRet64 := Encode64(cXmlRet)
    FreeObj(oWebServ)

//Return cXmlRet64
Return cXml


//-----------------------------------------------------------------------
/*/{Protheus.doc} CCeExpoArq
Função responsavel por gerar os arquivos de XML e PDF de acordo com o
passado por parametro

@author felipe Sale Martinez
@since 07/10/2021
@version 1.0
@param	cOpcExp	    0-XML e PDF, 1-XML, 2-PDF
		cDestino	Diretorio onde sera gravado os arquivos
        cIdEnt      Codigo da entidade para consulta no TSS
        cChvIni     Numero da chave inicial
        cChvFin     Numero da chave final
@return	NIL
/*/
//-----------------------------------------------------------------------
Static function CCeExp(cOpcExp, cDestino, cIdEnt, cChvIni, cChvFin)
local oWS           := nil
local lShowReg      := FWIsInCallStack("Processa") .and. !isBlind()
local cPDF          := ""
local cXml          := ""
local cIdCCe        := ""
local cNFes         := ""
local cErro         := ""
local cDocOk        := ""
local cDocErro      := ""
local cAviso        := ""
local cURL          := PadR(GetNewPar("MV_SPEDURL","http://"),250)
local nI            := 0
local nTot          := 0
local lPDFCust      := existBlock("CCEPDF")
local xXML          := .F.
local xPDF          := .F.

private oCCe        := nil
private oRetorno    := nil
private oXmlExp     := nil

oWS:= WSNFeSBRA():New()
oWS:cUSERTOKEN	:= "TOTVS"
oWS:cID_ENT		:= cIdEnt
oWS:_URL		:= AllTrim(cURL)+"/NFeSBRA.apw"
oWS:cChvInicial	:= cChvIni
oWS:cChvFinal	:= cChvFin
oWS:cTipo       := "1"   //iif(lPDFCust,"1", cOpcExp) //para o metodo TSS: 0 - Todos (XML e PDF) / 1 - XML / 2 - PDF

iif(lShowReg,procRegua(1),nil)
iif(lShowReg,IncProc("Realizando consulta da(s) carta(s) de correção..."),nil) //Realizando consulta da(s) carta(s) de correção...

if oWS:NFeExpEvento()
    
    iif(lShowReg,IncProc("Processando arquivo "),nil) //Processando arquivos...

    oRetorno := oWS:oWSNFEEXPEVENTORESULT
    if type("oRetorno:OWSRETEXPEVENTO") <> "U"
        
        nTot := len(oRetorno:OWSRETEXPEVENTO)
        iif(lShowReg,ProcRegua(nTot),nil)

        for nI := 1 to nTot
            oCCe    := oRetorno:OWSRETEXPEVENTO[nI]
            cIdCCe  := oCCe:CID_EVENTO
            cPDF    := oCCe:CPDF
            cXml    := oCCe:CXML
            xXMl    := nil
            xPDF    := nil
            cXml    := EncodeUTF8(cXml)
            
            /*iif(lShowReg,IncProc("Processando arquivo " + cValToChar(nI) + "/" + cValToChar(nTot)),nil)//"Processando arquivo "

            //Exportação de XML
            if !(cOpcExp == "2")
                if !empty(cXml)
                    cXml := EncodeUTF8(cXml)
                    oXmlExp := XmlParser(cXml,"_",@cErro,@cAviso)
                    if (ccetype("oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE")<>"U") .and. (ccetype("oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE:_INFEVENTO")<>"U")
                        cVerCte := Iif(ccetype("oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT ") <> "U", oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE:_VERSAO:TEXT , '')
                        cCabCTe   := '<procEventoCTe xmlns="http://www.portalfiscal.inf.br/cte" versao="'+cVerCte+'">'
                        cEventoCTe:= XmlSaveStr(oXmlExp:_PROCEVENTONFE:_EVENTO:_EVENTOCTE,.F.)
                        cRetEvento:= XmlSaveStr(oXmlExp:_PROCEVENTONFE:_RETEVENTO:_RETEVENTOCTE,.F.)
                        cRodapCTe := '</procEventoCTe>'
                        cXml := cCabCTe+cEventoCTe+cRetEvento+cRodapCTe
                    endIf

                    xXMl := memoWrite(cDestino+SubStr(cIdCCe,3)+"-cce.xml", cXml)

                else
                    conout("O arquivo XML da CC-e está em branco." + " ["+cIdCCe+"]")// "O arquivo XML da CC-e está em branco
                endIf
            endIf*/

            //Exportação de PDF
            if !(cOpcExp == "1") 
                if lPDFCust
                    xPDF := execBlock("CCEPDF",.f.,.f.,{cXml})
                else
                    if !empty(cPDF)
                        xPDF := memoWrite(cDestino+SubStr(cIdCCe,3)+"-cce.pdf", deCode64(cPDF))
                    else
                        conout("O arquivo XML da CC-e está em branco." + " ["+cIdCCe+"]")//"O arquivo PDF da CC-e está em branco
                    endIf
                endIf
            endIf

            if valType(xXMl) == "L"
                if xXMl
                    cDocOk += subStr(cIdCCe,31,3) + "/" + subStr(cIdCCe,34,9) + CRLF
                else
                    cDocErro += subStr(cIdCCe,31,3) + "/" + subStr(cIdCCe,34,9) + CRLF
                endIf
            endIf
            if valType(xPDF) == "L"
                if xPDF
                    cDocOk += subStr(cIdCCe,31,3) + "/" + subStr(cIdCCe,34,9) + CRLF
                else
                    cDocErro += subStr(cIdCCe,31,3) + "/" + subStr(cIdCCe,34,9) + CRLF
                endIf
            endIf
            
            freeobj(oCCe)
            oCCe := nil
            freeobj(oXmlExp)
            oXmlExp := nil
        next
        
        if !empty(cDocOk)
            cNFes += "Documentos exportados com sucesso: " + CRLF +cDocOk //"Documentos exportados com sucesso: "
        endIf
        if !empty(cDocErro)
            cNFes += iif(empty(cDocOk),"",replic(CRLF, 3))
            cNFes += "Documentos não exportados: " + CRLF +cDocErro //"Documentos não exportados: "
        endIf

        If !empty(cNFes) .and. aviso("SPED ","Solicitação processada." + replic(CRLF,2) + "Deseja visualizar detalhes do(s) documento(s) exportado(s)?",{"Sim","Não"}) == 1// "SPED" - "Solicitação processada." - "Deseja visualizar detalhes do(s) documento(s) exportado(s)?" - "Sim" - "Não"
            Aviso("Detalhes", "Diretório destino: " + Upper(cDestino) + replic(CRLF,2) + cNFes, {"OK"})//"Detalhes" - "Diretório destino: " - "OK"
        EndIf
        
        freeobj(oRetorno)
        oRetorno := nil
    endIf

Else
    Aviso("Sucesso!!!",{"&Ok"},,)  //"SPED" - "OK"
endIf

freeobj(oWS)
oWS := nil

return


/*/{Protheus.doc} ccetype
Função responsavel por retornar o conteudo de uma variavel private. Seu 
uso é exclusivo para nao ser apontado como debito tecnico no SONARQUBE

@author felipe Sale Martinez
@since 07/10/2021
@version 1.0
@param	xTag    TAG do XML a ser avalida
@return	Tipo do dado a ser avaliado
/*/
//-----------------------------------------------------------------------
static function ccetype(xTag)
return type(xTag)
