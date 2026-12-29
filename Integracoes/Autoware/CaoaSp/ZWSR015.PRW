/*
#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
*/

#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

//#Define CRLF  CHAR(13) + CHAR(10)
 
/*/{Protheus.doc} ZWSR015
Serviço de integração  Autoware 
Envio do XML da NF para Autoware
@author 	   DAC 
@since 		13/05/2022
@version 	undefined
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA BARUERI
@project 	Interfaces_PortalV3_v2 x Protheus v2
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
010- Sequencial
/*/

WSRESTFUL ZWSR015 DESCRIPTION "Integração Autoware XML - NF" FORMAT APPLICATION_JSON 
    WSDATA empresa 		As String
	WSDATA filial 		As String
	WSDATA token    	As String
	WSDATA cnpj 		As String
	WSDATA doc        	As String
	WSDATA serie   		As String

	WSMETHOD POST ; 
	        DESCRIPTION "XML de NF enviada por Autoware";
	        WSSYNTAX "/ZWSR015"
END WSRESTFUL 

WSMETHOD POST WSSERVICE ZWSR015

    Local   oJsonRet    := JsonObject():New()
    Local   cJSON 	   := Self:GetContent()     // –> Pega a string do JSON
    Local   oParseJSON  := Nil
    Local   _cUsuario   := ""
    Local   _cSenha     := ""
    //Local   _cAntEmp    := cEmpAnt
    //Local   _cAntFil    := cFilAnt
    Local   _cFilFRocha := AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))

    Private aAuto	    := {}
    Private _aRet	    := {}
    Private _cDoc       := ""
    Private _cSerie     := ""
    Private _cCNPJ      := ""
    Private _cToken     := ""
    Private cXmlNf      := ""

    Public  cMsgTSS     := ""
    
    Conout("ZWSR015 - integracao XML de NF Autoware POST - Inicio "+DtoC(date())+" "+Time())
    ::SetContentType('application/json')
   
    // –> Deserializa a string JSON
	FWJsonDeserialize(cJson, @oParseJSON)
    If Empty(oParseJSON:cdEmpresa) .Or. Empty(oParseJSON:cdFilial)
 		cErro := "Necessario informar os parametros empresa e filial, por favor, verifique!"
		SetRestFault(400, cErro)
		Return .T.
	EndIf

    /* #Virada-2510 - INICIO

	- A partir do release 12.1.2510, a função RpcSetEnv vai gerar exceção caso seja usada em REST ou SOAP 
	  Nas requisições é necessário passar a empresa e filial separados por vírgula no tenantId (header). 
	  Comentado para manter historico.

   	  Documentação: https://centraldeatendimento.totvs.com/hc/pt-br/articles/4410465974167-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Abertura-de-ambiente-em-Web-Service

	//-- Tratar abertura da empresa conforme enviado no parametro
	If cEmpAnt <> AllTrim(oParseJSON:cdEmpresa) .or. cFilAnt <> AllTrim(oParseJSON:cdFilial)
    	RpcClearEnv() 
    	RPCSetType(3) 
    	If !RpcSetEnv(AllTrim(oParseJSON:cdEmpresa),AllTrim(oParseJSON:cdFilial),,,,GetEnvServer(),{ })
            cErro := "Nao foi possivel abrir a empresa e filial, por favor, verifique!"
            SetRestFault(400, cErro)
            Return .T.
        EndIf
	EndIf

    #Virada-2510 - FIM 
    */

    // #Virada-2510 - INICIO - Tratamento a seguir para filial enviada diferente da filial corrente.
    If cEmpAnt <> AllTrim(oParseJSON:cdEmpresa) .or. cFilAnt <> AllTrim(oParseJSON:cdFilial)

        cErro := "A Empresa/Filial enviada na integracao esta divergente do ambiente protheus, verifique a chave PrepareIn da seção URI "+;
	             "e indicar no campo tenantId a empresa e filial que devem ser processados no HEADER da requisição ! "
        SetRestFault(400, cErro)
        Return .T.
    EndIf
    //#Virada-2510 - FIM

    _cDoc     := oParseJSON:cdDocumento
    _cSerie   := oParseJSON:cdSerie
    _cCNPJ    := oParseJSON:cdCNPJ
    _cToken   := oParseJSON:Token
    _cUsuario := oParseJSON:usuario
    _cSenha   := oParseJSON:senha

	If Empty(_cUsuario) .or. AllTrim(_cUsuario) <> "caoa.totvs"
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'Usuario Nao esta autorizado a acessar os servicos Protheus!'
        ::SetResponse( oJsonRet:ToJson() )
        Break
	EndIf

    If Empty(_cSenha) .or. AllTrim(_cSenha) <> "CAgka2694X*"
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'Senha invalida!'
        ::SetResponse( oJsonRet:ToJson() )
        Break
 	EndIf

    If Empty(_cToken) .or. AllTrim(_cToken) <> "AUTOWAREXTOTVS"
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'Aplicacao Web Nao esta autorizada a acessar os servicos Protheus (Token Failed) !'
        ::SetResponse( oJsonRet:ToJson() )
        Break
 	EndIf

    If Empty(_cDoc) .or. Empty(_cSerie) 
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'Documento ou Serie Nao preenchidos !'
        ::SetResponse( oJsonRet:ToJson() )
        Break
 	EndIf

    If Empty(_cCNPJ) 
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'CNPJ Nao preenchido !'
        ::SetResponse( oJsonRet:ToJson() )
        Break
 	EndIf

    If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA  GAP474      
        If _cCNPJ <> '03471344000509' //CNPJ Caoa | Franco da Rocha
            oJsonRet['errorCode']	:= 400
            oJsonRet['errors']		:= 'CNPJ Nao pertencente a Caoa | Franco da Rocha !'
            ::SetResponse( oJsonRet:ToJson() )
            Break
 	    EndIf
    EndIf

    _aRet := ValidOJson(cJson, _cDoc, _cSerie)     

    IF !Empty(cXmlNf)
        oJsonRet['xml']	:= cXmlNf
        oJsonRet['errorCode']	:= 200
        oJsonRet['Message'] 	:= "XML de NF recebida com sucesso!"

        ::SetResponse( oJsonRet:ToJson() )
    Else
        oJsonRet['errorCode']	:= 400
        oJsonRet['errors']		:= 'Nao foi possivel gerar o  XML !' + cMsgTSS
        ::SetResponse( oJsonRet:ToJson() )
    EndIF

    Conout("ZWSR015 - Integracao XML de NF Autoware POST - Final "+DtoC(date())+" "+Time())
    
    /* #Virada-2510 - INICIO

    - A partir do release 12.1.2510, a função RpcSetEnv vai gerar exceção caso seja usada em REST ou SOAP 
    Nas requisições é necessário passar a empresa e filial separados por vírgula no tenantId (header). 
    Comentado para manter historico.

    Documentação: https://centraldeatendimento.totvs.com/hc/pt-br/articles/4410465974167-Cross-Segmento-TOTVS-Backoffice-Linha-Protheus-ADVPL-Abertura-de-ambiente-em-Web-Service

	//Retorna empresa e filial original da abertura  - Cintia Araujo 02/04/2025 - INC0133368
	cEmpAnt := _cAntEmp
	cFilAnt := _cAntFil

	RpcClearEnv() 
	RPCSetType(3) 
	RpcSetEnv(cEmpAnt,cFilAnt,,,,GetEnvServer(),{ })

    #Virada-2510 - FIM */

Return .T.


/*/{Protheus.doc} ValidOJson
Valida os dados do oJson
@author DAC - Denilso
@since 
@version undefined
@param _cDoc, _cSerie, _cCNPJ 
@param cMsg, characters, descricao
@type function
/*/
Static Function ValidOJson(cJson, _cDoc, _cSerie)
Local _cQuery := ' '
Local qryNF   := ' '

    qryNF := GetNextAlias()

	_cQuery := " SELECT F2_FILIAL, F2_EMISSAO, F2_DOC, F2_SERIE, F2.R_E_C_N_O_ RECF2 "          + CRLF
	_cQuery += " FROM "+ RetSQLname("SF2") +" F2 "                                              + CRLF    
	_cQuery += "    WHERE F2.F2_DOC      = '" + _cDoc + "'  "                                   + CRLF
    _cQuery += "    AND F2.F2_SERIE    = '" + _cSerie + "'  "                                   + CRLF
	_cQuery += "    AND F2_CHVNFE      <> ' ' "                                                 + CRLF
	_cQuery += "    AND F2_FIMP        = 'S' "                                                  + CRLF
 	_cQuery += "    AND F2.D_E_L_E_T_ = ' ' "                                                   + CRLF 
	_cQuery += " ORDER BY F2.F2_EMISSAO DESC "                                                  + CRLF

	_cQuery := ChangeQuery(_cQuery)
	dbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQuery),qryNF,.T.,.T.)
     
    (qryNF)->(dbGoTop())
    nRrgistr:= 0
    nTotReg := 0
    (qryNF)->(DbEval( {|| nTotReg++ }))
 
    DBSelectArea("SF2")
    
    (qryNF)->(dbGoTop())
    While (qryNF)->(!EOF())

		cFilAnt := (qryNF)->F2_FILIAL
        SF2->(dbGoto( (qryNF)->RECF2 ))	
        
        cXmlNf:= ""
 		
        IF (qryNF)->F2_EMISSAO <= '20241129'  // UsaColaboracao("1" )

			cXmlNf:= XML_COL( (qryNF)->RECF2 )

		EndIf

		If Empty(cXmlNf)
            cXmlNf := U_ZCONSXML((qryNF)->F2_DOC, (qryNF)->F2_SERIE)
		EndIF

        (qryNF)->(dbSkip())
	EndDo

    If Select(qryNF) <> 0
	    (qryNF)->(DbCloseArea())
	    Ferase(qryNF+GetDBExtension())
    Endif 

Return(cXmlNf)


**********************************************************************************************************
Static Function XML_COL(RECF2)
Local _cQCol := ' '
Local cqxml  := GetNextAlias()
   
    SF2->(dbGoto(RECF2))					

    _cQCol := "SELECT CKOCOL.R_E_C_N_O_ RECCKO " + CRLF 
    _cQCol += "FROM "+ RetSQLname("CKOCOL") + " CKOCOL " + CRLF 
    _cQCol += "    INNER JOIN " + RetSQLname("CKQ") + " CKQ "         + CRLF 
    _cQCol += "        ON CKQ.CKQ_FILIAL  = '" + SF2->F2_FILIAL + "'" + CRLF   
    _cQCol += "		   AND CKQ.CKQ_NUMERO = '" + SF2->F2_DOC    + "'" + CRLF          
    _cQCol += "		   AND RTRIM(LTRIM(CKQ.CKQ_SERIE,'0')) = '" + RTRIM(LTRIM(SF2->F2_SERIE)) + "'"  + CRLF
    _cQCol += "		   AND CKQ.CKQ_TP_MOV = '1'   "    + CRLF
    _cQCol += "		   AND CKQ.CKQ_CODEDI = '170' "    + CRLF
    _cQCol += "		   AND CKQ.CKQ_STATUS = '2'   "    + CRLF 
    _cQCol += "		   AND CKQ.D_E_L_E_T_ = ' '   "    + CRLF
    _cQCol += "WHERE "  + CRLF
    _cQCol += "		CKOCOL.CKO_FILIAL = '" + xFilial("CKOCOL")  + "'" + CRLF
    _cQCol += "		AND CKOCOL.CKO_ARQUIV = CKQ.CKQ_ARQUIV "    + CRLF
    _cQCol += "		AND CKOCOL.CKO_STATUS = CKQ.CKQ_STATUS "    + CRLF 
    _cQCol += "		AND CKOCOL.D_E_L_E_T_ = ' ' "               + CRLF

    _cQCol := ChangeQuery(_cQCol)
    dbUseArea(.T.,"TOPCONN",TcGenQry(,,_cQCol),cqxml,.T.,.T.)
    dbSelectArea(cqxml)

    CKO->(dbSetOrder(1)) 
    CKO->(dbGoTo((cqxml)->RECCKO))         //ir p/ o registro da CKQ  27

    cXMLnf := AllTrim(CKO->CKO_XMLRET)   //Carregar XML

    If Empty(cXMLnf)
        cXMLnf := AllTrim(CKO->CKO_XMLENV)   //Carregar XML
    EndIf

    If Select(cqxml) <> 0
        (cqxml)->(DbCloseArea())
        Ferase(cqxml+GetDBExtension())
    Endif 

Return(cXMLnf)


//Modelo do JSon
/*
{
"usuario": "caoa.totvs",/
"senha": "CAgka2694X*",
"Token":"AUTOWAREXTOTVS",
"cdEmpresa":"02",
"cdCNPJ":"13007583000124",
"cdDocumento":"000000001",
"cdSerie":"7  "
}
*/
