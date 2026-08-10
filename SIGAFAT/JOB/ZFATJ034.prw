#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATJ034
	Rotina para a consulta dos Arquivo de Liquidações Diárias (Floor Plan - CAOA)
	@type		User Function
	@author		Victor Gisoldi Matos
	@since		19/12/2025
	@version	1.0
	@param 		param_name, param_type, param_descr
	@return 	return_var, return_type, return_description
	@example
	@see 		Manual técnico Floor Plan
/*/
User Function ZFATJ034(_aParam)

Local _lJob 		:= IsBlind()										As Logical
Local _lAbre		:= .F.												As Logical
Local _lRet																As Logical
Local _nPos																As Numeric 
Local _cEmpresa															As Character	
Local _cFilial															As Character
//Local _cGrpMot  	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character // GAP474 - ANAPOLIS

Begin Sequence

	_cMsg := "[ ZFATF034 ] - Iniciando a leitura do arquivo de Liquidações Diárias (Floor Plan - CAOA)"
	U_ZGenConOut( _cMsg, "ZFATJ034")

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

	If !LockByName("ZFATJ034",.T.,.T.)  

		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 1000 ) // Para o processamento por 1 segundo

			If LockByName("ZFATJ034",.T.,.T.)

				_lRet := .T.

			EndIf

		Next	

		If !_lRet

			If !_lJob

				MsgInfo("Já existe um processamento em execução rotina ZFATJ034, aguarde!")

			Endif 

			_cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ034] Já existe um processamento em execução, aguarde!"
			U_ZGenConOut( _cMsg, "ZFATJ034")
			Break

		EndIf

	EndIf

    If !_lJob

		FWMsgRun(,{| _oSay | U_ZFATF034(_lJob) },,"Buscando arquivo de Liquidações Diárias para leitura, aguarde...")

	Else

		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ034] Iniciado a leitura do arquivo de Liquidações Diárias")
		U_ZFATF034(_lJob)

	Endif

	UnLockByName("ZFATJ034",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ034] Finalizado a leitura do arquivo de Liquidações Diárias"
	U_ZGenConOut( _cMsg, "ZFATJ034")

End Sequence

//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	

	Reset Environment
	
Endif

Return Nil
