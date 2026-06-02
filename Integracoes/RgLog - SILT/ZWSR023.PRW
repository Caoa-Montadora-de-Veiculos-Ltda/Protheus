#INCLUDE "PROTHEUS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "RESTFUL.CH"

/*/{Protheus.doc} ZWSR023
    WS de envio do XML da NF para Rglog.
    Serviço RESTful para consulta de XML de Notas Fiscais, integrando com o sistema RG Log.
    @author     Victor Gisoldi Matos
    @since      04/01/2025
    @version    1.0
    @param      Não utilizado
    @return     lRet, caracter, JSON com tabelas.
    @type       class
    @client     CAOA 
    @project    API Saldo em Estoque

    Links úteis:
        https://tdn.totvs.com/display/tec/DecodeUTF8
        https://jsonformatter.curiousconcept.com/  		// Verificar se JSON está correto
        https://jsonlint.com/?code=                		// Validar JSON
        https://jsoneditoronline.org/#left=local.sowavu	// Estrutura do JSON
        http://172.28.35.154:45487/rest_des02/ZWSR009
        http://172.28.35.154:45486/rest_des01/ZWSR009

    Convenção de nomenclatura:
        Z  - Customizado
        WS - Módulo
        R  - resT OU W WebServer
        023- Sequencial
/*/

// Definição do serviço RESTful e método GET
WSRESTFUL ZWSR023 DESCRIPTION "Integração RG Log - Consulta XML Notas Fiscais!" FORMAT APPLICATION_JSON 
    WSMETHOD GET ; 
            DESCRIPTION "Consulta XML Notas Fiscais";
            WSSYNTAX "/ZWSR023"
END WSRESTFUL

// Implementação do método GET do serviço
WSMETHOD GET WSSERVICE ZWSR023

// Declaração das variáveis locais
Local _aRet        := {}       // Array para armazenar o retorno do processamento
Local _oJson                   // Objeto JSON recebido na requisição
//Local _cAuthorization        // Token de autorização (comentado, pode ser utilizado para autenticação)
Local _cEmpFil                 // Código da empresa/filial recebido no header
Local _cResp                   // Responsável recebido no header
//Local _cUser                 // Usuário para autenticação (comentado)
//Local _cPass                 // Senha para autenticação (comentado)

Private _oJsonRet   := Nil     // Objeto JSON de retorno

Begin Sequence

    // Log de início do processamento
    Conout("ZWSR023 - Integração RG Log - Consulta XML Notas Fiscais - Inicio " + DtoC(date()) + " " + Time())

    // Define o tipo de conteúdo da resposta como JSON
    ::SetContentType('application/json')

    // Recupera informações dos headers da requisição
    // _cAuthorization := Self:GetHeader('Authorization') // Caso precise de autenticação
    _cEmpFil    := Self:GetHeader("tenantid", .F.)      // Empresa/Filial
    _cResp      := Self:GetHeader("Responsavel", .F.)   // Responsável

    /* 
    // Exemplo de autenticação básica (comentado)
    _cUser  := AllTrim( superGetMv( "CAOA_RES01", , "USER_TOTVS" ) )      // Usuário para autenticação no WS 
    _cPass  := AllTrim( superGetMv( "CAOA_RES02", , "@IntcaoaSA1!2024!" ) ) // Senha para autenticação no WS 

    If Valtype(_cUser) <> "C"  .Or.  ValType(_cPass) <> "C"  .Or. Valtype(_cAuthorization) <> "C"
        _aRet := {302,"Nao Autorizado [Parametros]"}
    ElseIf Empty(_cUser) .Or. Empty(_cPass) 
        _aRet := {302,"Nao Autorizado [Parametros]"}
    Else
        _cChave := _cUser+":"+_cPass
        If _cChave == Decode64(_cAuthorization)
    */

            // Cria objeto JSON a partir do conteúdo recebido na requisição
            _oJson := JsonObject():new()
            _oJson:fromJson(DecodeUTF8(Self:GetContent(,.T.)))

            // Chama a função de processamento principal, passando o JSON, empresa/filial e responsável
            // Espera-se que U_ZREST023 retorne um array: {codigo, mensagem, resposta}
            _aRet := U_ZREST023(@_oJson, _cEmpFil, _cResp, @_oJsonRet) // chama o processamento do Json

    /*
        Else 
            _aRet := {302,"Nao Autorizado"}
        Endif
    Endif
    */

    // Caso o retorno não seja um array ou esteja vazio, retorna erro padrão
    If ValType(_aRet) <> "A" .Or. Len(_aRet) == 0 
        _oJsonRet := JsonObject():new()
        _oJsonRet['Code']      := 999
        _oJsonRet['Message']   := "Problemas em relacao ao retorno Rest, verificar com administrador !"
        ::SetResponse( _oJsonRet:ToJson() )
        Break
    EndIf

    // Se o processamento foi bem-sucedido (código 100)
    If _aRet[1] == 100 
        _oJsonRet := JsonObject():new()
        _oJsonRet['Code']      := _aRet[1]
        _oJsonRet['Message']   := _aRet[2]
        _oJsonRet['Response']  := _aRet[3]
        ::SetResponse( _oJsonRet ) // Retorna o objeto JSON diretamente (framework pode converter)
    Else    // Caso contrário, retorna erro específico
        _oJsonRet := JsonObject():new()
        _oJsonRet['Code']      := _aRet[1]
        _oJsonRet['Message']   := _aRet[2]
        ::SetResponse( _oJsonRet:ToJson() ) // Retorna como string JSON
    Endif

End Sequence

// Libera objetos da memória, se criados
If ValType(_oJson) == "O"
    FreeObj(_oJson)
EndIf
If ValType(_oJsonRet) == "O"
    FreeObj(_oJsonRet)
EndIf

// Log de finalização do processamento
Conout("ZWSR023 - Integração RG Log - Consulta XML Notas Fiscais - Final " + DtoC(date()) + " " + Time())

Return .T.

/*
Exemplo de JSON de consulta:
{
	"tipo_nf": "E",
	"chave_nf": "31250618202870000109550010001176081654749004"
}

*/
