#INCLUDE "TOTVS.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR026
Serviço de integração Becomex - Receber Json
@author 	DAC - Denilso
@since 		09/10/2025
@version 	1.0
@param		Não utilizado
@return     lRet			, caracter, JSON com tabelas.
@type       class
@client   	CAOA 
@project 	API Json Becomex 
			GAP411 -  Projeto DUIMP CAOA
			GAP505 | Importação Catalogo de Produtos BECOMEX (SUBSTITUI GAP411)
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

WSRESTFUL ZWSR026 DESCRIPTION "Integração - Receber Json Becomex !" FORMAT APPLICATION_JSON 
	WSMETHOD POST ; 
	        DESCRIPTION "Receber Json Becomex";
	        WSSYNTAX "/ZWSR026"
END WSRESTFUL


WSMETHOD POST WSSERVICE ZWSR026
Local _aRet		 := {}									As Array
Local _oJsonRet 										As Object
Local _oJson											As Object
Local _cEmpFil											As Character	 		
Local _cResp											As Character
Local _cMsg												As Character

Begin Sequence
    _cMsg	:= "ZWSR026 - Integração - Receber Json Becomex - Inicio "+DtoC(date())+" "+Time()
	U_ZGenConOut( _cMsg, "ZWSR026" )

    ::SetContentType('application/json')
	_cEmpFil 	:= Self:GetHeader("tenantid", .F.)
	_cResp		:= Self:GetHeader("Responsavel", .F.)
	_oJson 		:= JsonObject():new()
	_oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))  //Correto
	_aRet 		:= U_ZBECOMEX(@_oJson, _cEmpFil, _cResp, @_oJsonRet)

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

End Sequence
FreeObj(_oJson)
FreeObj(_oJsonRet)
_cMsg	:= "ZWSR026 - Integração - Gerar Carta de Correção - Final "+DtoC(date())+" "+Time()
U_ZGenConOut( _cMsg, "ZWSR026" )

Return .T.
