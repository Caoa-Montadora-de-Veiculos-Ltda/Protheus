#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR025
Serviço de integração Autoware - Consulta Valor do Modelo
@author 	DAC - Denilso
@since 		09/10/2025
@version 	1.0
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	API Carta de Correção 
			GAP441 - Criação de API Autoware - Carta Correção
			https://tdn.totvs.com/display/tec/DecodeUTF8
			https://jsonformatter.curiousconcept.com/  VERIFICAR SE JSON ESTA CORRETO
			https://jsonlint.com/?code=   //VALIDAR JSON
            https://jsoneditoronline.org/#left=local.sowavu  //estrutura do json
            http://172.28.35.154:45487/rest_des02/ZWSR009
            http://172.28.35.154:45486/rest_des01/ZWSR009
         
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
021- Sequencial
/*/

WSRESTFUL ZWSR025 DESCRIPTION "Integração - Gerar Carta de Correção !" FORMAT APPLICATION_JSON 
	WSMETHOD POST ; 
	        DESCRIPTION "Gerar Carta de Correção";
	        WSSYNTAX "/ZWSR025"
END WSRESTFUL


WSMETHOD POST WSSERVICE ZWSR025
Local _aRet		 := {}									As Array
Local _oJsonRet 										As Object
Local _oJson											As Object
Local _cEmpFil											As Character	 		
Local _cResp											As Character
Local _cMsg												As Character

Begin Sequence
    _cMsg	:= "ZWSR025 - Integração - Gerar Carta de Correção - Inicio "+DtoC(date())+" "+Time()
	U_ZGenConOut( _cMsg, "ZWSR025" )

    ::SetContentType('application/json')
	_cEmpFil 	:= Self:GetHeader("tenantid", .F.)
	_cResp		:= Self:GetHeader("Responsavel", .F.)
	_oJson 		:= JsonObject():new()
	_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto
	_aRet 		:= U_ZRECCORR(@_oJson, _cEmpFil, _cResp, @_oJsonRet)

	If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= 999
		_oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
		::SetResponse( _oJsonRet:ToJson() )
		Break
	EndIf

	If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= 999
		_oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
		::SetResponse( _oJsonRet:ToJson() )
		Break
	EndIf

	_oJsonRet := JsonObject():new()
	_oJsonRet['Code'] 		:= _aRet[1]
	_oJsonRet['Message']	:= _aRet[2]
	::SetResponse( _oJsonRet:ToJson() )

	/*
	If _aRet[1] == 100
		//SetRestFault(_aRet[1],_aRet[2])
		If Len(_aRet) < 3
			_oJsonRet := JsonObject():new()
			_oJsonRet['Code'] 		:= 999
			_oJsonRet['Message']	:= "Problemas com retorno, montagem de campos retorno"
			::SetResponse( _oJsonRet:ToJson() )
			Break
		Endif 
		_oJsonRet := JsonObject():new()
		_oJsonRet := _aRet[3]
		::SetResponse( _oJsonRet )
	Else
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		::SetResponse( _oJsonRet:ToJson() )
	Endif
	*/
End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
_cMsg	:= "ZWSR025 - Integração - Gerar Carta de Correção - Final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSR025" )

Return .T.
