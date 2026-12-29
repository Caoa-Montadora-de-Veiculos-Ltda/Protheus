#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#Include "TBICONN.CH"
#Include "PROTHEUS.CH"

/*/{Protheus.doc} ZPCPS001
Schedule Etapa 000001 - Body
@type function
@version 12.1.2310
@author Caoa | Evandro Mariano
@since 21/10/2024
@param _aParam, array, parametros do Job
/*/
User Function ZPCPS001(_aParam)

Local _lJob 		:= IsBlind()
Local _lLockByName	:= .T.
Local _cEmpresa 	:= ""
Local _cFilial		:= ""
Local _nPos

	If _lJob

		ConOut("----------- [ ZPCPS001 - ETAPA 000001 ] - Inicio da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]

			CONOUT("----------- [ ZPCPS001 - ETAPA 000001 ] INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS001 - ETAPA 000001 ] INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "04"

			CONOUT("----------- [ ZPCPS001 - ETAPA 000001 ] - INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS001 - ETAPA 000001 ] - INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		EndIf
	EndIf

	//Garantir que o processamento seja unico
	If !LockByName("ZPCPS001",.T.,.T.)  
		
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lLockByName := .F.
		For _nPos := 1 To 15
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZPCPS001",.T.,.T.)
				_lLockByName := .T.
			EndIf
		Next	

		If !(_lLockByName)
			If !_lJob
				MsgInfo("Ja existe um processamento em execução rotina ZPCPS001 - ETAPA 000001, aguarde!")
			Else
				ConOut("----------- [ ZPCPS001 - ETAPA 000001 ]  - Já existe um processamento em execução rotina ZPCPS001 - ETAPA 000001 -------------------------" + CRLF)
			EndIf
			Break
		EndIf
	EndIf

	If (_lLockByName)
	
		U_ZPCPJ002("000001") 

		UnLockByName("ZPCPS001",.T.,.T.)
		ConOut("----------- [ ZPCPS001 ] - Fim da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)
	EndIf

Return()
