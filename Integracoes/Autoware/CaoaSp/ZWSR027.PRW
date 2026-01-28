#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

#define CRLF 		chr(13) + chr(10)

/*/{Protheus.doc} ZWSR027
Serviço de integração  Autoware 
Envio do XML da Carta de Correção da NF para Autoware
@author 	   DAC 
@since 		08/01/2026
@version 	undefined
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA PEÇAS
@project 	Interfaces_PortalV3_v2 x Protheus v2
Z  -Customizado
WS - Modulo
R  - resT OU W WebServer
010- Sequencial
/*/

WSRESTFUL ZWSR027 DESCRIPTION "Integração - Enviar Carta de Correção !" FORMAT APPLICATION_JSON 
	WSMETHOD POST ; 
	        DESCRIPTION "Enviar Carta de Correção";
	        WSSYNTAX "/ZWSR027"
END WSRESTFUL


WSMETHOD POST WSSERVICE ZWSR027
Local _aRet		 := {}									As Array
Local _oJsonRet 										As Object
Local _oJson											As Object
Local _cEmpFil											As Character	 		
Local _cResp											As Character
Local _cMsg												As Character
Local _cRet                                             As Character
Local _nPos                                             As Numeric             

Begin Sequence
    _cMsg	:= "ZWSR027 - Integracao XML de Carta Correção NF Autoware POST - Inicio "+DtoC(date())+" "+Time()
	U_ZGenConOut( _cMsg, "ZWSR027" )

    ::SetContentType('application/json')
	_cEmpFil 	:= Self:GetHeader("tenantid", .F.)
	_cResp		:= Self:GetHeader("Responsavel", .F.)
	_oJson 		:= JsonObject():new()
	_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto
	_aRet 		:= U_ZCCRXML(@_oJson, _cEmpFil, _cResp)

    If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
        _oJsonRet := JsonObject():new()
        _oJsonRet['Code'] 		:= 999
        _oJsonRet['Message']	:= "Problemas em relacao ao retorno Rest, verificar com administrador !"
        ::SetResponse( _oJsonRet:ToJson() )
        Break
    Endif 

	If _aRet[1] == 200
		//SetRestFault(_aRet[1],_aRet[2])
		If Len(_aRet) < 3
			_oJsonRet := JsonObject():new()
			_oJsonRet['Code'] 		:= 999
			_oJsonRet['Message']	:= "Problemas com retorno, montagem de campos retorno"
		    _oJsonRet[xml]          := ""
			::SetResponse( _oJsonRet:ToJson() )
			Break
		Endif 
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
        If Len(_aRet[3]) == 0
		    _oJsonRet[xml] := ""
        Else
            _cRet := "" 
            For _nPos := 1 To Len(_aRet[3])
                _cRet += _aRet[3][_nPos] + Space(10)
				_cRet := StrTran(_cRet, '"', "'")
            Next _nPos    
            _oJsonRet['xml'] := _cRet   
        EndIf           
		::SetResponse( _oJsonRet )
        /*
        oJsonRet['xml']	:= cXmlNf
        oJsonRet['errorCode']	:= 200
        oJsonRet['Message'] 	:= "XML de Carta Correção de NF recebida com sucesso!"
        */
    Else
		_oJsonRet := JsonObject():new()
		_oJsonRet['Code'] 		:= _aRet[1]
		_oJsonRet['Message']	:= _aRet[2]
		_oJsonRet['xml']        := ""
		::SetResponse( _oJsonRet:ToJson() )
	Endif
	
End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
_cMsg	:= "ZWSR027 - Integracao envio XML de Carta Correção NF Autoware POST - Final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSR027" )
Return .T.


/*
{
"usuario": "caoa.totvs",
"senha": "CAgka2694X*",
"Token":"AUTOWAREXTOTVS",
"cdEmpresa":"01",
"cdFilial":"2010033001",	
"cdCNPJ":"034713440000509",
"cdDocumento":"000269814",
"cdSerie":"9  "
}
*/









