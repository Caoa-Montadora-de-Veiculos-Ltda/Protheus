#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATJ040
	Rotina para a consulta dos arquivos de Retorno do PAGAMENTO (Floor Plan - CAOA)
	@type		User Function
	@author		Victor Gisoldi Matos
	@since		31/07/2026
	@version	1.0
	@param 		param_name, param_type, param_descr
	@return 	return_var, return_type, return_description
	@example
	@see 		Manual técnico Floor Plan
/*/
User Function ZFATJ040(_aParam)

Local _lJob 		:= IsBlind()										As Logical
Local _lAbre		:= .F.												As Logical
Local _lRet																As Logical
Local _nPos																As Numeric 
Local _cEmpresa															As Character	
Local _cFilial															As Character
//Local _cGrpMot  	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character // GAP474 - ANAPOLIS

Begin Sequence

	_cMsg := "[ ZFATF040 ] - Iniciando a leitura do arquivo de Retorno do Faturamento (Floor Plan - CAOA)"
	U_ZGenConOut( _cMsg, "ZFATJ040")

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

	If !LockByName("ZFATJ040",.T.,.T.)  

		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 1000 ) // Para o processamento por 1 segundo

			If LockByName("ZFATJ040",.T.,.T.)

				_lRet := .T.

			EndIf

		Next	

		If !_lRet

			If !_lJob

				MsgInfo("Já existe um processamento em execução rotina ZFATJ040, aguarde!")

			Endif 

			_cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Já existe um processamento em execução, aguarde!"
			U_ZGenConOut( _cMsg, "ZFATJ040")
			Break

		EndIf

	EndIf

    If !_lJob

		FWMsgRun(,{| _oSay | U_ZFATF040(_lJob) },,"Buscando arquivo de Retorno do Faturamento para leitura, aguarde...")

	Else

		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Iniciado a leitura do arquivo de Retorno do Faturamento")
		U_ZFATF040(_lJob)

	Endif

	UnLockByName("ZFATJ040",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ040] Finalizado a leitura do arquivo de Retorno do Faturamento"
	U_ZGenConOut( _cMsg, "ZFATJ040")

End Sequence

//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	

	Reset Environment
	
Endif

Return Nil
