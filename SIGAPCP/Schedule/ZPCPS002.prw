#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#Include "TBICONN.CH"
#Include "PROTHEUS.CH"

/*/{Protheus.doc} ZPCPS002
Schedule Etapa 000002 - Paint
@type function
@version 12.1.2310
@author Caoa | Evandro Mariano
@since 21/10/2024
@param _aParam, array, parametros do Job
/*/
User Function ZPCPS002(_aParam)

Local _lJob 		:= IsBlind()
Local _lLockByName	:= .T.
Local _cEmpresa 	:= ""
Local _cFilial		:= ""
Local _nPos

	If _lJob

		ConOut("----------- [ ZPCPS002 - ETAPA 000002 ] - Inicio da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)

		If ValType(_aParam) == "A"

			_cEmpresa 	:=  _aParam[1]
			_cFilial 	:=  _aParam[2]

			CONOUT("----------- [ ZPCPS002 - ETAPA 000002 ] INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS002 - ETAPA 000002 ] INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		ElseIf Type("cFilAnt") <> "C"

			_cEmpresa	:=	"01"
			_cFilial	:=  "04"

			CONOUT("----------- [ ZPCPS002 - ETAPA 000002 ] - INICIANDO EMPRESA "+_cEmpresa)
			CONOUT("----------- [ ZPCPS002 - ETAPA 000002 ] - INICIANDO FILIAL  "+_cFilial)

			RpcClearEnv()
			//RpcSetType(3) ==> PCCRFO - 13/11/2026 - Chamado 000963

			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"

		EndIf
	EndIf

	//Garantir que o processamento seja unico
	If !LockByName("ZPCPS002",.T.,.T.)  
		
		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lLockByName := .F.
		For _nPos := 1 To 15
			Sleep( 1000 ) // Para o processamento por 1 segundo
			If LockByName("ZPCPS002",.T.,.T.)
				_lLockByName := .T.
			EndIf
		Next	

		If !(_lLockByName)
			If !_lJob
				MsgInfo("Já existe um processamento em execução rotina ZPCPS002 - ETAPA 000002, aguarde!")
			Else
				ConOut("----------- [ ZPCPS002 - ETAPA 000002 ]  - Já existe um processamento em execução rotina ZPCPS002 - ETAPA 000002 -------------------------" + CRLF)
			EndIf
			Break
		EndIf
	EndIf

	If (_lLockByName)
	
		U_ZPCPJ002("000002") 

		UnLockByName("ZPCPS002",.T.,.T.)
		ConOut("----------- [ ZPCPS002 ] - Fim da funcionalidade "+DtoC(Date())+" as "+Time() + CRLF)
	EndIf

Return()
