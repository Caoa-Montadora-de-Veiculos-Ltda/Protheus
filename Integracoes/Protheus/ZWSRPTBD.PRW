#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSRPTBD
@description Serviço de integração Natureza Financeira
@author 	DAC - Denilso 
@since 		10/04/2026
@version 	undefined
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	ZWSRPTBD  API Cadastros tabela dinamica
			   https://tdn.totvs.com/display/tec/DecodeUTF8
			   https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			   https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
            http://172.28.35.154:45487/rest_des02/ZWSR009
            http://172.28.35.154:45486/rest_des01/ZWSR009
         
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
0010- Sequencial
/*/

WSRESTFUL ZWSRPTBD DESCRIPTION "API REST Dinamica trannsacao de tabelas"
    // Parâmetros recebidos na URL: /rest/ZWSRPTBD/{tabela}/{id}
    WSDATA referencia 	AS STRING OPTIONAL 
    WSDATA id     		AS STRING OPTIONAL 

    WSMETHOD GET    DESCRIPTION "Retorna dados da tabela (Lista ou por ID)" WSSYNTAX "/ZWSRPTBD/{tabela} || /ZWSRPTBD/{tabela}/{id}"
    WSMETHOD POST   DESCRIPTION "Insere um registro validando Tabela"       WSSYNTAX "/ZWSRPTBD/{tabela}"
    WSMETHOD PUT    DESCRIPTION "Altera um registro existente pelo ID"     	WSSYNTAX "/ZWSRPTBD/{tabela}/{id}"
    WSMETHOD DELETE DESCRIPTION "Exclui um registro existente pelo ID"     	WSSYNTAX "/ZWSRPTBD/{tabela}/{id}"
ENDWSRESTFUL


/*/{Protheus.doc} ZWSRPTBD GET
Recebe 		Json CLIENTE GET 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
//WSMETHOD GET  WSRECEIVE ccodnatfin WSSERVICE ZWSRPTBD
WSMETHOD GET WSSERVICE ZWSRPTBD
Local _oJsonRet 											As Object
Local _oJson												As Object
Local _cJson												As Character
Local _cEmpFil 												As Character
Local _cResp												As Character	
Local _nOpc													As Numeric

Begin Sequence
    ::SetContentType('application/json')
	_nOpc 			:= 2  // Consulta
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
    _cJson     		:= ::GetContent()
    _oJson     		:= JsonObject():New()

	_oJsonRet := ZWSRPTBDExec("GET", _oJson, _nOpc, _cEmpFil, _cResp)
	::SetResponse( _oJsonRet:ToJson() )

End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
Return .T.


/*/{Protheus.doc} ZWSRPTBD POST
Recebe 		Json CLIENTE POST 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
WSMETHOD POST WSSERVICE ZWSRPTBD
Local _oJsonRet 											As Object
Local _oJson												As Object
Local _cJson												As Character
Local _cEmpFil 												As Character
Local _cResp												As Character	
Local _nOpc													As Numeric

Begin Sequence
    ::SetContentType('application/json')
	_nOpc 			:= 4  // Alteracao
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
    _cJson     		:= ::GetContent()
    _oJson     		:= JsonObject():New()

	_oJsonRet := ZWSRPTBDExec("POST", _oJson, _nOpc, _cEmpFil, _cResp)
	::SetResponse( _oJsonRet:ToJson() )

End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
Return .T.


/*/{Protheus.doc} ZWSRPTBD PUT
Recebe 		Json CLIENTE PUT 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
WSMETHOD PUT WSSERVICE ZWSRPTBD
Local _oJsonRet 											As Object
Local _oJson												As Object
Local _cJson												As Character
Local _cEmpFil 												As Character
Local _cResp												As Character	
Local _nOpc													As Numeric

Begin Sequence
    ::SetContentType('application/json')
	_nOpc 			:= 3  // Inclusao
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
    _cJson     		:= ::GetContent()
    _oJson     		:= JsonObject():New()

	_oJsonRet := ZWSRPTBDExec("PUT", _oJson, _nOpc, _cEmpFil, _cResp)
	::SetResponse( _oJsonRet:ToJson() )

End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
Return .T.



/*/{Protheus.doc} ZWSRPTBD PUT
Recebe 		Json CLIENTE PUT 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
WSMETHOD DELETE WSSERVICE ZWSRPTBD
Local _oJsonRet 											As Object
Local _oJson												As Object
Local _cJson												As Character
Local _cEmpFil 												As Character
Local _cResp												As Character	
Local _nOpc													As Numeric

Begin Sequence
    ::SetContentType('application/json')
	_nOpc 			:= 5  // Inclusao
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
    _cJson     		:= ::GetContent()
    _oJson     		:= JsonObject():New()

	_oJsonRet := ZWSRPTBDExec("DELETE", _oJson, _nOpc, _cEmpFil, _cResp)
	::SetResponse( _oJsonRet:ToJson() )

End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
Return .T.


/*/{Protheus.doc} 
Executa processo recebidos pelos methodos 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
Static Function ZWSRPTBDExec(_cMethodo, _oJson, _nOpc, _cEmpFil, _cResp)
Local _aRetJson												As Array
Local _oJsonRet 											As Object
Local _cError	:= ""										As Character
Local _cTabela 												As Character 
Local _cMsg													As Character	
Local _nPos													As Numeric
Local _lProcessado											As Logical

Begin Sequence 
	_lProcessado	:= .F.
	_aRetJson		:= {}
    _cError    		:= _oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto  //_oJson:FromJson(_cJson)

    _cMsg := "ZWSRPTBD - Integraçao REST  "+_cMethodo+" REST - Inicio "+DtoC(date())+" "+Time()
    U_ZGenConOut( _cMsg, "ZWSRPTBD_"+_cMethodo)
    If ValType(_cError) == "C" .And. !Empty(_cError) 
		AAdd(_aRetJson , {400,"JSON inválido."})
		Break
	ElseIf ! _oJson:HasProperty("referencia") .Or. ValType(_oJson["referencia"]) <> "C"
		AAdd(_aRetJson , {400,"JSON inválido referncia."})
		Break
	Endif 

	_cTabela := Upper(_oJson["referencia"])
    _cMsg := "ZWSRPTBD - Integraçao REST tabela "+_cTabela+" "+_cMethodo+" REST - Inicio "+DtoC(date())+" "+Time()
    U_ZGenConOut( _cMsg, "ZWSRPTBD_"+_cMethodo)

	If ValType(_cEmpFil) <> "C" .Or. Empty(_cEmpFil)
		Aadd(_aRetJson, {402,"Nao Autorizado [Parametros]"})
	ElseIf ValType(_cResp) <> "C" .Or. Empty(_cResp)
		Aadd(_aRetJson, {402,"Nao Autorizado [Parametros]"})
	ElseIf ValType(_cTabela) <> "C" .Or. Empty(_cTabela)
		Aadd(_aRetJson, {402,"Falta informacao de referencia [Parametros]"})
	Endif 
	//no caso de na validação ocorrer ero
	If Len(_aRetJson) > 0
		Break
	Endif 

	If _nOpc == 5
		Aadd(_aRetJson, {402,"Nao habilitado para exclusao."})
		Break
	Endif
	U_ZJSTABDI(@_oJson, _cEmpFil, _nOpc, _cResp, @_aRetJson)
	If Len(_aRetJson) == 0   
		Aadd(_aRetJson, {999,"Não localizado processo."})
	Else 
		_lProcessado := .T.
	EndIf
End Sequence
_oJsonRet := JsonObject():new()
For _nPos := 1 To Len(_aRetJson)
	If _lProcessado
		_oJsonRet[_aRetJson[_nPos,1]] :=  _aRetJson[_nPos,2]
	Else 
		_oJsonRet['Code'] 		:= _aRetJson[_nPos,1]
		_oJsonRet['Message']	:= _aRetJson[_nPos,2]
	Endif 	
Next
_cMsg := "ZWSRPTBD - Integraçao "+_cMethodo+" tabela "+_cTabela+" POST REST - final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSRPTBD_"+_cMethodo)
Return _oJsonRet

