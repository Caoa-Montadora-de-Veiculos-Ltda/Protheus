#Include "TOTVS.ch"
 
/*/{Protheus.doc} U_ZGenConOut
Função para substituir o ConOut (por causa do Code Analysis)
@type     User Function
@author   DAC 
@since    03/04/2025
@version  
@param    _cTexto, Caractere, Texto a ser exibido no console.log
@branch   
@example
    U_ZGenConOut("Exemplo de envio Texto Conout",""ZGENCONOUT")
@obs Para ativar esse recurso, a chave FWLogMsg_Debug tem que estar como 1 no AppServer.ini:
    https://centraldeatendimento.totvs.com/hc/pt-br/articles/360041301114-MP-ADVPL-Como-Ativar-a-fun%C3%A7%C3%A3o-FWLogMsg-
@see https://tdn.totvs.com/display/framework/FWLogMsg
/*/

#define CRLF Chr(13) + Chr(10)
 
Function U_ZGenConOut( _cTexto, _cId, _cStatus, _aMsg)

Default _cTexto   := ""
Default _cStatus  := "ERROR"
Default _cStatus  := "INFO"
Default _cId      := ""  
//Default _aMsg     := {}
   
    FWLogMsg(;
        _cStatus,;    //cSeverity      - Informe a severidade da mensagem de log. As opções possíveis são: INFO, WARN, ERROR, FATAL, DEBUG
        ,;          //cTransactionId - Informe o Id de identificação da transação para operações correlatas. Informe "LAST" para o sistema assumir o mesmo id anterior
        _cId  ,;    //cGroup         - Informe o Id do agrupador de mensagem de Log
        ,;          //cCategory      - Informe o Id da categoria da mensagem
        ,;          //cStep          - Informe o Id do passo da mensagem
        ,;          //cMsgId         - Informe o Id do código da mensagem
        _cTexto,;    //cMessage       - Informe a mensagem de log. Limitada à 10K
        ,;          //nMensure       - Informe a uma unidade de medida da mensagem
        ,;          //nElapseTime    - Informe o tempo decorrido da transação
        _aMsg;      //aMessage       - Informe a mensagem de log em formato de Array - Ex: { {"Chave" ,"Valor"} }
    ) 
Return Nil
