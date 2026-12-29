#Include "Protheus.Ch"
#Include "TopConn.Ch"
/*
=====================================================================================
Programa.:              ZGENUSER
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              02/08/19
Descricao / Objetivo:   Funcao generica para acesso do usuário a rotinas customizadas
Doc. Origem:            
Solicitante:            
Uso......:              CAOA Montadora de Veiculos.
Obs......:
Historico:              GAP351 - Fontes com código da Empresa fixos 
                        16/12/2026 - Joni - Merge com o projeto: volta o texto da mensagem de usuário sem acesso
=====================================================================================
*/
User Function ZGENUSER(cParam01, cParam02, lParam01, lParam02)
Local cMaster   := "**********"                     As Character
Local cUser                                         As Character     
Local cRotina                                       As Character
Local _cMsg                                         As Character
Local lMaster   := .F.                              As Logical
Local lRet      := .T.                              As Logical
Local lMsg      := .F.                              As Logical
Local lJob		:= IsBlind()                        As Logical

Default cParam01    := ""
Default cParam02    := ""
Default lParam01    := .F.
Default lParam02    := .F.

    cUser     := cParam01
    cRotina   := cParam02
    lMsg      := lParam01
    lRet      := .T.

    //Se a chamada foi Job não pode rtornar msg
    If lJob .And. lMsg
        lMsg := .F.
    Endif

    //Caso não informado parametro retornar Falso
    If Empty(cParam02)
        _cMsg := OemToAnsi("Não informada rotina para validar Empresa/Filial! "+Procname(1))
        If lMsg
            FWAlertError(_cMsg,"ERROR")
        Endif 
        U_ZGenConOut( _cMsg, "ZGENUSER")        
        Return .F.
    Endif
    //Redirecionando para aprovação somente da rotina
    If lParam02
        lRet := ZGENUSERRT(cParam02, lJob)
        //Caso não esteja informado Usuario devo sair , no caso de retornar falso também sair
        If Empty(cParam01) .Or. !lRet
            Return lRet
        Endif
    Endif 

    DbSelectArea("SZX")
    SZX->(DbSetOrder(1)) //ZX_FILIAL + ZX_ID + ZX_ROTINA

    //Verifica se usuário tem acesso master
    // Então ele estará sempre liberado.
    If SZX->( dbSeek( xFilial("SZX") + cUser + cMaster ))
    	If SZX->ZX_ACESSO == "B"
            _cMsg       := "Usuário Master Bloqueado."+ CRLF + CRLF + "Verifique o motivo do bloqueio, entre em contato com seu superior."
    		If lMsg
                ApMsgStop(_cMsg,"ZGENUSER")
                lRet    := .F.
            EndIf
            U_ZGenConOut( _cMsg, "ZGENUSER")        
        EndIf
        If SZX->ZX_ACESSO == "N"
            _cMsg       := "Usuário Master Sem Acesso as Rotinas."+ CRLF + CRLF + "Verifique o motivo da falta de acesso e entre em contato com seu superior."
            If lMsg    
                ApMsgStop(_cMsg,"ZGENUSER")
                lRet    := .F.
            EndIf
            U_ZGenConOut( _cMsg, "ZGENUSER")        
        EndIf
        lMaster := .T.
    EndIf

    //Se usuário é Master|FULL valida completo.
    If !(lMaster)
        If SZX->( DbSeek( xFilial("SZX") + cUser + UPPER(Alltrim(cRotina)) ))
            //Verifica usuário com acesso Bloqueado
    		If SZX->ZX_ACESSO == "B"
                _cMsg   := "Usuário Bloqueado para utilizar essa rotina.( " + cRotina + " )"+ CRLF + CRLF + "Verifique o motivo do bloqueio e entre em contato com seu superior."
    			If lMsg
                    ApMsgStop(_cMsg,"ZGENUSER")
    			EndIf
                U_ZGenConOut( _cMsg, "ZGENUSER")        
    			lRet := .F.
            EndIf
            //Verifica usuário sem acesso.
            If SZX->ZX_ACESSO == "N"
                _cMsg   := "Usuário Sem Acesso para utilizar essa rotina.( " + cRotina + " )"+ CRLF + CRLF + "Verifique o motivo da falta de acesso e entre em contato com seu superior."
    			If lMsg
                    ApMsgStop(_cMsg, "ZGENUSER")
    			EndIf
                U_ZGenConOut( _cMsg, "ZGENUSER")        
    			lRet := .F.
            EndIf
            //Verifica usuário com acesso temporario.
            If SZX->ZX_ACESSO == "T"
                If !( Date() >= SZX->ZX_DTAUTDE )
                    _cMsg := " **** Acesso temporário ****" + CRLF + "De:  " + DToC(SZX->ZX_DTAUTDE) + CRLF + "Até: " + DToC(SZX->ZX_DTAUTAT) + CRLF + CRLF + "Acesso Temporário não habilitado para a data atual, verifique o acesso para utilizar essa rotina.( " + cRotina + " )" + CRLF + CRLF + "Data Atual: " + DToC( Date() )
                    If lMsg
                        ApMsgStop(_cMsg, "ZGENUSER" )
                    EndIf                                                 
                    U_ZGenConOut( _cMsg, "ZGENUSER")        
                    lRet := .F.
                EndIf
                If !( Date() <= SZX->ZX_DTAUTAT )
                    _cMsg   := " **** Acesso temporário ****" + CRLF + "De:  " + DToC(SZX->ZX_DTAUTDE) + CRLF + "Até: " + DToC(SZX->ZX_DTAUTAT) + CRLF + CRLF + "Acesso Temporário não habilitado para a data atual, verifique o acesso para utilizar essa rotina.( " + cRotina + " )" + CRLF + CRLF + "Data Atual: " + DToC( Date() )
                    If lMsg
                        ApMsgStop(_cMsg, "ZGENUSER" )
                    EndIf
                    U_ZGenConOut( _cMsg, "ZGENUSER")        
                    lRet := .F.
                EndIf
            EndIf
    	Else
            _cMsg   := "Usuário não possui acesso para utilizar essa rotina.( " + cRotina + " )"+ CRLF + CRLF + "Verifique o motivo da falta de acesso e entre em contato com seu superior."
    		If lMsg
    			ApMsgStop(_cMsg,"ZGENUSER")
    		EndIf
            U_ZGenConOut( _cMsg, "ZGENUSER")        
    		lRet := .F.
    	EndIf
    EndIf

Return(lRet)


 
/*/{Protheus.doc} ZFAT026Total
Validar se a rotina Esta cadastrada no SX5
@author         DAC Denilso
@since          17/02/2025
@version 
@parametro 		_cFonte - Fonte a ser validado se esta cadastrado no SX5 de acordo com empresa e filial
@return         _lRet ===> Logico
@Project        GAP351 - Fontes com código da Empresa fixos 
@type Static function
/*/
Static Function ZGENUSERRT(_cFonte, lJob)
Local _lRet             := .F.                                      As Logical
Local _lEmpresa         := .F.                                      As Logical
Local _lCompartilhada   := .F.                                      As Logical
Local _cTabela          := "XC"                                     As Character
Local _cAliasPesq 	    := GetNextAlias()                           As Character
Local _cFilDe           /*:= Space(TamSx3("B1_FILIAL")[1])   */     As Character
Local _cFilAte          /*:= Replicate("Z",TamSx3("B1_FILIAL")[1])*/As Character
//Local _cFilial          /*:= cFilAnt */                             As Character  //A SD2 sempre será exclusiva

//Local _cAntEmp      := cEmpAnt //teste conforme ajuste da Cintia
Local _cFilial      := cFilAnt //teste conforme ajuste da Cintia

Begin Sequence
    SB1->(DbSetOrder(1)) //B1_FILIAL + B1_TABELA + B1_DESCRI
    _cFilDe           := Space(TamSx3("B1_FILIAL")[1])
    _cFilAte          := Replicate("Z",TamSx3("B1_FILIAL")[1])
    //_cFilial          := cFilAnt                                    //A SD2 sempre será exclusiva
	BeginSql Alias _cAliasPesq //Define o nome do alias temporario 
		SELECT ISNULL(SX5.R_E_C_N_O_,0) NREGSX5
               ,SX5.X5_FILIAL 
		FROM  %Table:SX5% SX5
		WHERE SX5.%notDel% 
            AND SX5.X5_FILIAL 	BETWEEN %Exp:_cFilDe% AND %Exp:_cFilAte%
			AND SX5.X5_TABELA  	= %Exp:_cTabela%
            AND RTRIM(LTRIM(SX5.X5_DESCRI))   = %Exp:AllTrim(_cFonte)%
        ORDER BY SX5.X5_FILIAL DESC    
	EndSQL
	If (_cAliasPesq)->(Eof()) 
        _cMsg := "Esta rotina não é autorizada para esta Empresa/Filial!CHAVE "+_cFonte+" ! "
        If !lJob 
            FWAlertInfo(OemToAnsi(_cMsg),"INFO")
        Endif
        U_ZGenConOut( _cMsg, "ZGENUSERRT")        
        Break
    Endif
    While (_cAliasPesq)->(!Eof())
        //SX5->(DbGoto((_cAliasPesq)->NREGSX5))
        //lembrar  que valida caixa alta e ou caixa baixa
        If AllTrim((_cAliasPesq)->X5_FILIAL) == AllTrim(FWCodEmp())  
            _lEmpresa := .T. 
        ElseIf AllTrim((_cAliasPesq)->X5_FILIAL) == AllTrim(_cFilial) 
            _lRet := .T.
            Break
        ElseIf Empty((_cAliasPesq)->X5_FILIAL)
            _lCompartilhada := .T.
        Endif     
        (_cAliasPesq)->(DbSkip())
    EndDo 
    If _lEmpresa .Or. _lCompartilhada 
        _lRet := .T.
    Endif 
End Sequence 
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
/*   Não é trocada a empresa somente é realizado Select 
//Retorna empresa e filial original da abertura  - Cintia Araujo 17/03/2025
cEmpAnt := _cAntEmp
cFilAnt := _cFilial
RpcClearEnv() 
RPCSetType(3) 
RpcSetEnv(cEmpAnt,cFilAnt,,,,GetEnvServer(),{ })
*/
Return _lRet

