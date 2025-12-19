#Include "Protheus.Ch"
#Include "Totvs.Ch"
#include 'parmtype.ch'
#include "TBICONN.CH"
#include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATJ032
Rotina para a consulta dos arquivos Floor Plan - CAOA
	@type		User Function
	@author		Victor Gisoldi Matos
	@since		19/12/2025
	@version	1.0
	@param 		param_name, param_type, param_descr
	@return 	return_var, return_type, return_description
	@example
	@see 		Manual técnico Floor Plan
/*/
User Function ZFATJ032(_aParam)

Local _lJob 		:= If( IsBlind(),.T.,.F.)						As Logical
Local _lAbre		:= .F.											As Logical
Local _lRet															As Logical
Local _nPos   														As Numeric 
Local _cEmpresa														As Character	
Local _cFilial 														As Character

Begin Sequence
	_cMsg := "[ ZFATF010 ] - Inicio da funcionalidade "
	U_ZGenConOut( _cMsg, "ZFATJ031")

	//sendo job testar parametros
	If _lJob
		If ValType(_aParam) == "A"
			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]
			U_ZGenConOut("INICIANDO EMPRESA " + _cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "  + _cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.
		ElseIf Type("cFilAnt") <> "C"
			_cEmpresa	:=	"01"
			_cFilial	:=  "2010022001"
			U_ZGenConOut("INICIANDO EMPRESA "+_cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "+_cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.
		EndIf
	EndIF
	U_ZGenConOut("INICIADA EMPRESA " + cEmpAnt)
	U_ZGenConOut("INICIADA FILIAL "  + cFilAnt)

	If !LockByName("ZFATJ031",.T.,.T.)  
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.
		For _nPos := 1 To 10
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZFATJ031",.T.,.T.)
				_lRet := .T.
			EndIf
		Next	

		If !_lRet
			If !_lJob
				MsgInfo("Já existe um processamento em execução rotina ZFATJ031, aguarde!")
			Endif 
			_cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ031] Já existe um processamento em execução, aguarde!"
			U_ZGenConOut( _cMsg, "ZFATJ031")
			Break
		EndIf
	EndIf
    If !_lJob
		FWMsgRun(,{|| U_ZFATR031(_lJob) },,"Verificando Remessas a vencer e ou vencidas, aguarde...")
	Else
		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ031] Iniciado processamento Verificando Remessas a vencer e ou vencidas ")
		U_ZFATR031(_lJob)
	Endif
	UnLockByName("ZFATJ031",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ031] Finalizado processamento Verificando Remessas a vencer e ou vencidas"
	U_ZGenConOut( _cMsg, "ZFATJ031")

End Sequence
//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	
	Reset Environment
Endif
Return Nil

