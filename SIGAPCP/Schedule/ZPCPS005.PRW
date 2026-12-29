#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#Include "TBICONN.CH"
#Include "PROTHEUS.CH"

/*/{Protheus.doc} ZPCPS005
Schedule   - Body
@type function
@version 12.1.2310
@author Caoa | Evandro Mariano
@since 21/10/2024
@param _aParam, array, parametros do  Job
/*/
User Function ZPCPS005(_aParam)

Local _lJob 		:= IsBlind()
Local _lLockByName	:= .T.
Local _cEmpresa 	:= ""
Local _cFilial		:= ""
Local _nPos

	If _lJob

		ConOut("----------- [ ZPCPS005 ] - Inicio da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]

			CONOUT("----------- [ ZPCPS005 ] INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS005 ] INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "04"

			CONOUT("----------- [ ZPCPS005 ] - INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS005 ] - INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		EndIf
	EndIf

	//Garantir que o processamento seja unico
	If !LockByName("ZPCPS005",.T.,.T.)  
		
		//tentar locar por 10 segundos caso n?o consiga n?o prosseguir
		_lLockByName := .F.
		For _nPos := 1 To 15
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZPCPS005",.T.,.T.)
				_lLockByName := .T.
			EndIf
		Next	

		If !(_lLockByName)
			If !_lJob
				MsgInfo("Ja existe um processamento em execucao rotina ZPCPS005 , aguarde!")
			Else
				ConOut("----------- [ ZPCPS005 ]  - Ja existe um processamento em execucao rotina ZPCPS005 --------------------------" + CRLF)
			EndIf
			Break
		EndIf
	EndIf

	If (_lLockByName)
	
		U_zPCPPAGEMP(2)
		UnLockByName("ZPCPS005",.T.,.T.)
		ConOut("----------- [ ZPCPS005 ] - Fim da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)
	EndIf

Return()
