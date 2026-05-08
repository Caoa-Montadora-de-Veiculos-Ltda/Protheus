//Bibliotecas
#Include "TOTVS.ch"
 
/*/{Protheus.doc} User Function ChkExec
Ponto de Entrada acionado ao clicar em alguma opção no menu
@type  Function
@author Reinaldo Rabelo
@since 05/05/2026
@see https://tdn.totvs.com/display/public/framework/CHKEXEC+-+Dispara+ponto+de+entrada
/*/

#define CRLF chr(13) + chr(10)  

User Function ChkExec()
    Local lContinua := .T.
    Local cFuncao    := Upper(ParamIXB)
    
    If !(IsBlind())
        Do Case
            Case ("MATA038" $ cFuncao)
                lContinua := ValMATA038()
            Otherwise
                lContinua := .T.
        EndCase
    EndIf
 
Return lContinua

/*/{Protheus.doc} ValMATA038()
Validação para Execução do MATA038
@type  Function
@author Rabelo
@since 05/05/2026
/*/
Static Function ValMATA038()
Local lRet     := .T.
Local _nNumLin := GetMv( "MV_NUMLIN" , .F. , 900 )
Local _nNumMan := GetMv( "MV_NUMMAN" , .F. , 900 )
Local cTitulo  := "[ChkExec] MATA038 Parametros"
Local cMensage :=  ""

IF _nNumLin <> 900 .OR. _nNumMan <> 900
    
    cMensage := " Para Rodar a Rotina MATA038 é necessario " +CRLF
    cMensage += "acertar os Parametros MV_NUMLIN e MV_NUMMAN " +CRLF
    cMensage += "para 900 linhas. " +CRLF +CRLF
    cMensage +=  " Podendo ser acertado pela rotina Fechamento de Periodo(ZFISF003)." +CRLF +CRLF
    cMensage += " MV_NUMLIN: " + cValToChar(_nNumLin) + CRLF 
    cMensage += " MV_NUMMAN: " + cValToChar(_nNumMan) + CRLF 
    FWAlertWarning( cMensage, cTitulo )
    lRet := .F.

EndIf

Return lRet
