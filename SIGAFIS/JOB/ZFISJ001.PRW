#INCLUDE "RESTFUL.CH"
#INCLUDE "SPEDNFE.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "APWIZARD.CH"
#INCLUDE "FILEIO.CH"
#INCLUDE "RPTDEF.CH"
#INCLUDE "FWPrintSetup.ch"
#INCLUDE "TOTVS.CH"
#INCLUDE "PARMTYPE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"

/*/{Protheus.doc} ZFISJ001
JOB para processar Rel de NFs de Saídas - ZFISR011
@author 	CAOA A.Carlos
@since 		15/04/2026
@version 	1.0
@project	GRUPO CAOA GAP491 - JOB Relatorio Fiscal
@history     
@Obs        
/*/

User Function ZFISJ001()    //_aParam
Local _lRet 		:= .T.
Local _lJob         := IsBlind()
//Local _cEnv         := "\\treport\\"      //GetEnvServer()  
//Local _lJobStart    := .T.
Local _cChave		:= " "
Local _nPos
Private _cFilAtu 	:=  "2010033001"         //AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))

Private _cEmpresa := '01'

Begin Sequence
 	CONOUT("ZFISJ01_TS INICIANDO EMPRESA " + _cEmpresa)
	CONOUT("ZFISJ01_TS INICIANDO FILIAL "  + _cFilAtu)

    If !ZFISJ01A()
		Return .F. 
	Endif 

	//Garantir que o processamento seja unico
	//If !LockByName(_cChave,.T.,.T.)  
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
			Return .F.
		EndIf
	//EndIf
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFISJ001] Iniciado processamento Relatório NFs de Saídas ")
	If _lJob
        //StartJob("U_ZFISR011(_lJob)", _cEnv, .T.,,,,_lJobStart)
		U_ZFISR011(_lJob)  //Sem parametros processa todo
	Else
        FwMsgRun(,{ || U_ZFISR011(_lJob) }, 'NFs Saídas','Emitindo Relatório de NFs de Saídas, aguarde...') 
	Endif
	_cChave		:= AllTrim(FWCodEmp())+"ZFISJ001"
	UnLockByName(_cChave,.T.,.T.)
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFISJ001] Finalizado Relatório de NFs de Saídas ")
End Sequence
Return .T. 

Static Function ZFISJ01A()

	//CONOUT("["+_cFilAtu+"  "+_cEmpresa+"][ZFISJ001] Iniciando Relatório de NFs de Saídas ")

	If Empty(_cEmpresa)
		Return .f.
	Endif
	If Empty(_cFilAtu)
		Return .f.
	Endif

	//Verifica a existencia empresa, para n?o ficar retornando erro 5, valida se a tabela esta abertar
	If Select("SM0") > 0
		SM0->(DbSetOrder(1))  //M0_CODIGO+M0_CODFIL
		If !SM0->(DbSeek(_cEmpresa+_cFilAtu))
			Return .f.
		Endif
	Endif

    RpcClearEnv() 
    RPCSetType(3) 

    If !RpcSetEnv(_cEmpresa, _cFilAtu, , , "FIS")
		Return .f.
	EndIf

Return .t.
