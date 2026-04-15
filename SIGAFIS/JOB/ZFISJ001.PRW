/*/{Protheus.doc} ZFISJ001
JOB para processar Rel de NFs de Saídas - ZFISR011
@author 	CAOA A.Carlos
@since 		15/04/2026
@version 	1.0
@project	GRUPO CAOA GAP491 - JOB Relatorio Fiscal
@history     
@Obs        
/*/

User Function ZFISJ001(_aParam)
Local _lRet 		:= .T.
Local _lZFISJ001    := SuperGetMV( "CMV_FIN005"  ,,.T.)  //parametro para habilitar/desabilitar funcionalidade ZPCPF010
Local _lJob         := IsBlind()
Local _cChave		:= AllTrim(FWCodEmp())+"ZFISJ001"
Local _nPos

Begin Sequence
	If !_lZFINJ001
		If !_lJob  //interface com o usuário
			MSGInfo( "Não é possivel emitir o rel NFs Saídas, motivo parâmetro CMV_FIN005 desabilitado -)","ATENCAO")
		EndIf
		Break	
	Endif
	//Garantir que o processamento seja unico
	If !LockByName(_cChave,.T.,.T.)  
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.
		For _nPos := 1 To 10
			Sleep( 3000 ) // Para o processamento por 3 segundos
			If LockByName("ZFISJ001",.T.,.T.)
				_lRet := .T.
			EndIf
		Next		
		If !_lRet
			If !_lJob
				MSGINFO("Já existe um processamento em execução rotina ZFISJ001, aguarde!", "[ZFISJ001] - Atenção" )
			Else
				CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFISJ001] Já existe um processamento em execução, aguarde!")
				ConOut("*************************************************************************************************************************"	+ CRLF)
				ConOut("----------- [ ZFISJ001 ] - Já existe um processamento em execução rotina ZFISJ001 "														+ CRLF)
				ConOut("*************************************************************************************************************************"	+ CRLF)
			EndIf
			Break
		EndIf
	EndIf
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFISJ001] Iniciado processamento Relatório NFs de Saídas ")
	If _lJob
		U_ZFISR011()  //Sem parametros processa todo
	Else
        FwMsgRun(,{ || U_ZFISR011() }, 'NFs Saídas','Emitindo Relatório de NFs de Saídas, aguarde...') 
	Endif
	UnLockByName(_cChave,.T.,.T.)
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFISJ001] Finalizado Relatório de NFs de Saídas ")
End Sequence
Return _lRet
