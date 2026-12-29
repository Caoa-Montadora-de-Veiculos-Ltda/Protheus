#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#Include "TBICONN.CH"
#Include "PROTHEUS.CH"

/*/{Protheus.doc} ZPCPS004
Schedule Etapa 000004 - VEICULOS
@type function
@version 12.1.2310
@author Caoa | Evandro Mariano
@since 21/10/2024
@param _aParam, array, parametros do Job
/*/
User Function ZPCPS004(_aParam)

Local _lJob 		:= IsBlind()
Local _lLockByName	:= .T.
Local _cEmpresa 	:= ""
Local _cFilial		:= ""
Local _nPos

	If _lJob

		ConOut("----------- [ ZPCPS004 - ETAPA 000004 ] - Inicio da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]

			CONOUT("----------- [ ZPCPS004 - ETAPA 000004 ] INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS004 - ETAPA 000004 ] INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "04"

			CONOUT("----------- [ ZPCPS004 - ETAPA 000004 ] - INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS004 - ETAPA 000004 ] - INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		EndIf
	EndIf

	//Garantir que o processamento seja unico
	If !LockByName("ZPCPS004",.T.,.T.)  
		
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lLockByName := .F.
		For _nPos := 1 To 15
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZPCPS004",.T.,.T.)
				_lLockByName := .T.
			EndIf
		Next	

		If !(_lLockByName)
			If !_lJob
				MsgInfo("Já existe um processamento em execução rotina ZPCPS004 - ETAPA 000004, aguarde!")
			Else
				ConOut("----------- [ ZPCPS004 - ETAPA 000004 ]  - Já existe um processamento em execução rotina ZPCPS004 - ETAPA 000004 -------------------------" + CRLF)
			EndIf
			Break
		EndIf
	EndIf

	If (_lLockByName)
	
		U_ZPCPJ002("000004") 

		UnLockByName("ZPCPS004",.T.,.T.)
		ConOut("----------- [ ZPCPS004 ] - Fim da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)
	EndIf

Return()
