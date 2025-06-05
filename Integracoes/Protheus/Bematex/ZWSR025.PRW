#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR024
Serviço de integração Autoware - Consulta Valor do Modelo
@author 	Victor Gisoldi Matos
@since 		01/10/2024
@version 	1.0
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	API Saldo em Estoque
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

WSRESTFUL ZWSR024 DESCRIPTION "Integração GAP411 Projeto DUIMP - CAOA" FORMAT APPLICATION_JSON 
	WSMETHOD GET ; 
	        DESCRIPTION "Consulta Valor do Modelo";
	        WSSYNTAX "/ZWSR024"
END WSRESTFUL

WSMETHOD GET WSSERVICE ZWSR024
Local _aRet				:= {}
Local _oJsonRet 		:= Nil
Local _oJson
Local _cEmpFil 		

Begin Sequence
    ZGENCONOUT("ZWSR021 - Integração Autoware - Consulta Valor do Modelo - Inicio "+DtoC(date())+" "+Time())
    ::SetContentType('application/json')
	_cEmpFil 		:= Self:GetHeader("tenantid", .F.)
	
	_aRet := U_ZBEMATECH(@_oJson, _cEmpFil, @_oJsonRet)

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
End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
ZGENCONOUT("ZWSR024 - Integração GAP411 Projeto DUIMP - CAOA - Final "+DtoC(date())+" "+Time())

Return .T.
