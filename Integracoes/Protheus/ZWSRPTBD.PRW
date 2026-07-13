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
#include "totvs.ch"
#include "restful.ch"

/*
    Definição da API RESTful mantendo a compatibilidade Protheus tradicional
*/
WSRESTFUL ZWSRPTBD DESCRIPTION "API REST Dinamica transacao de tabelas"
    WSMETHOD GET     DESCRIPTION "Retorna dados da tabela (Lista ou por ID)" WSSYNTAX "/ZWSRPTBD"
    WSMETHOD POST    DESCRIPTION "Insere um registro validando Tabela"       WSSYNTAX "/ZWSRPTBD"
    WSMETHOD PUT     DESCRIPTION "Altera um registro existente pelo ID"      WSSYNTAX "/ZWSRPTBD"
    WSMETHOD DELETE  DESCRIPTION "Exclui um registro existente pelo ID"      WSSYNTAX "/ZWSRPTBD"
ENDWSRESTFUL

WSMETHOD GET WSSERVICE ZWSRPTBD
    local oAPI as object
    oAPI := ZJSAPIDinamico():New(self)
    oAPI:ExecuteMethod("GET", 2)
return .T.

WSMETHOD POST WSSERVICE ZWSRPTBD
    local oAPI as object
    oAPI := ZJSAPIDinamico():New(self)
    oAPI:ExecuteMethod("POST", 3)
return .T.

WSMETHOD PUT WSSERVICE ZWSRPTBD
    local oAPI as object
    oAPI := ZJSAPIDinamico():New(self)
    oAPI:ExecuteMethod("PUT", 4)
return .T.

WSMETHOD DELETE WSSERVICE ZWSRPTBD
    local oAPI as object
    oAPI := ZJSAPIDinamico():New(self)
    oAPI:ExecuteMethod("DELETE", 5)
return .T.
