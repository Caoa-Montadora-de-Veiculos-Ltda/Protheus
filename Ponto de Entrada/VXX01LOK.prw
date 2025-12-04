#Include "Protheus.ch"

User Function VXX01LOK()    //PE em MVC p/ permitir ou não Botão Incluir
Local _nOpc := PARAMIXB[1]                                          As LOGICAL
Local _lRet     := .T.    

    If _nOpc <> 2   //InclusãoVisualização 
        //Verifica se o usuário tem permissão
        _lRet := U_ZGENUSER( RetCodUsr() ,"VXX01LOK" ,.T., .T.)
        If !_lRet 
            MsgInfo("Usuário sem permissão para emitir NF de remessa. " , " [VXX01LOK]")
        Endif
    Endif      
Return _lRet
