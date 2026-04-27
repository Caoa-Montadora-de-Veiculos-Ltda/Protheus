#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR028
@description Serviço de integração Natureza Financeira
@author 	DAC - Denilso 
@since 		10/04/2026
@version 	undefined
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	ZWSR028  API Cadastro de Natureza Financeira
			   https://tdn.totvs.com/display/tec/DecodeUTF8
			   https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			   https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
            http://172.28.35.154:45487/rest_des02/ZWSR009
            http://172.28.35.154:45486/rest_des01/ZWSR009
         
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
010- Sequencial
/*/

WSRESTFUL ZWSR028 DESCRIPTION "Integração Cadastro de Natureza Financeira !" FORMAT APPLICATION_JSON 
	WSMETHOD POST ; 
	        DESCRIPTION "Incluir Natureza Financeira";
	        WSSYNTAX "/ZWSR028"

	WSMETHOD PUT ;
	        DESCRIPTION "Alterar Natureza Financeira";
	        WSSYNTAX "/ZWSR028"

END WSRESTFUL


/*/{Protheus.doc} ZWSR028 POST
Recebe 		Json CLIENTE POST 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/
WSMETHOD POST WSSERVICE ZWSR028
Local _aRet													As ARRAY
Local _oJsonRet 											As OBJECT
Local _oJson												As OBJECT	
Local _cEmpFil 												As CHARACTER
Local _cResp												As CHARACTER	
Local _cMsg													As CHARACTER
Local _nOpc													As Numeric

Begin Sequence
    _cMsg := "ZWSR028 - Integraçao Recebimento Cadastro de Natureza Financeira POST REST - Inicio "+DtoC(date())+" "+Time()
 	U_ZGenConOut( _cMsg, "ZWSR028_POST")

    ::SetContentType('application/json')
	_nOpc 			:= 3  // Inclusão
	_aRet			:= {}
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)

	If ValType(_cEmpFil) <> "C" .Or. Empty(_cEmpFil)
		_aRet := {302,"Nao Autorizado [Parametros]"}
	ElseIf ValType(_cResp) <> "C" .Or. Empty(_cResp)
		_aRet := {302,"Nao Autorizado [Parametros]"}
	Endif 

	_oJson := JsonObject():new()
	_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto
	_aRet := U_ZRESTSED(@_oJson, _cEmpFil, _nOpc, _cResp)
	
	If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
		//SetRestFault(999,"Problemas em relação ao retorno Rest, verificar com administrador !")
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= 999
		_oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
		::SetResponse( _oJsonRet:ToJson() )
		Break
	EndIf
	If _aRet[1] == 100
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )
	Else
		//SetRestFault(_aRet[1],_aRet[2])
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )
	Endif
End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
_cMsg := "ZWSR028 - Integraçao Recebimento Cadastro de Natureza Financeira POST REST - Final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSR028_POST")

Return .T.


/*/{Protheus.doc} ZWSR028 PUT
Recebe 		Json CLIENTE PUT 
@author 	DAC
@since 		10/04/2026
@version 	undefined
@param 		oJson
@type 		function
@ Obs		
/*/

WSMETHOD PUT WSSERVICE ZWSR028
Local _aRet													As ARRAY
Local _oJsonRet 											As OBJECT
Local _oJson												As OBJECT	
Local _cEmpFil 												As CHARACTER
Local _cResp												As CHARACTER	
Local _cMsg													As CHARACTER	
Local _nOpc													As Numeric

Begin Sequence
    _cMsg := "ZWSR028 - Integraçao Recebimento Cadastro de Natureza Financeira PUT REST - Inicio "+DtoC(date())+" "+Time()
    U_ZGenConOut( _cMsg, "ZWSR028_PUT")
    ::SetContentType('application/json')
	
	_nOpc 			:= 4  // Alteração
	_aRet			:= {}
	_cResp			:= Self:GetHeader("Responsavel", .F.)
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)

	If ValType(_cEmpFil) <> "C" .Or. Empty(_cEmpFil)
		_aRet := {302,"Nao Autorizado [Parametros]"}
	ElseIf ValType(_cResp) <> "C" .Or. Empty(_cResp)
		_aRet := {302,"Nao Autorizado [Parametros]"}
	Endif 

	_oJson := JsonObject():new()
	_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto
	_aRet := U_ZRESTSED(@_oJson, _cEmpFil, _nOpc, _cResp)
	
	If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
		//SetRestFault(999,"Problemas em relação ao retorno Rest, verificar com administrador !")
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= 999
		_oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
		::SetResponse( _oJsonRet:ToJson() )
		Break
	EndIf
	If _aRet[1] == 100
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )
	Else
		//SetRestFault(_aRet[1],_aRet[2])
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )
	Endif
End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
_cMsg := "ZWSR028 - Integraçao Recebimento Cadastro de Natureza Financeira PUT REST - Final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSR028_PUT")
Return .T.
