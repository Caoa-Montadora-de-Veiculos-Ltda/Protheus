#Include "Protheus.ch"

User Function VXX01LOK()    //PE em MVC p/ permitir ou não Botão Incluir
    Local _lPermis   := .F.  //Variável de controle da permissão
    Local _cPermis   := AllTrim(SuperGetMV("CAOA_PREM",.F.,"000356")) //Usuário c/ permissão de emissão de NF 
    Local _cCodUsu   := RetCodUsr()

    //Verifica se o usuário tem permissão
    If _cCodUsu $ _cPermis
        _lPermis := .T.
    ELSE
        _lPermis := .F.
        MsgInfo("Usuário sem permissão para emitir NF de remessa. " , " [VXX01LOK]")
        Break        
    ENDIF

Return()
