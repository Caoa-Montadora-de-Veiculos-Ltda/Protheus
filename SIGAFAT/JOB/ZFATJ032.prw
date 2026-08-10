#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'parmtype.ch'
#Include "TBICONN.CH"
#Include 'TOPCONN.CH'

#Define CRLF Chr(13) + Chr(10)

/*/{Protheus.doc} ZFATJ032
	Rotina para a consulta dos arquivos de Posição de Limites (Floor Plan - CAOA)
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

Local _lJob 		:= IsBlind()										As Logical
Local _lAbre		:= .F.												As Logical
Local _lRet																As Logical
Local _nPos																As Numeric 
Local _cEmpresa															As Character	
Local _cFilial															As Character
//Local _cGrpMot  	:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))	As Character // GAP474 - ANAPOLIS

Begin Sequence

	_cMsg := "[ ZFATJ032 | ZFATF032 ] - Iniciando a leitura do arquivo de Posicao de Limites (Floor Plan - CAOA)"
	//U_ZGenConOut( _cMsg, "ZFATJ032")
	QOut(_cMsg) // mensagem de Log no console.log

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
			_cFilial	:=  "2010022001" //MONTADORA
			U_ZGenConOut("INICIANDO EMPRESA "+_cEmpresa)
			U_ZGenConOut("INICIANDO FILIAL "+_cFilial)
			RpcClearEnv()
			RpcSetType(3)
			Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "FAT"
			_lAbre		:= .T.

		EndIf

	EndIF

	//U_ZGenConOut("INICIADA EMPRESA " + _cEmpresa)
	//U_ZGenConOut("INICIADA FILIAL "  + _cFilial)

	If !LockByName("ZFATJ032",.T.,.T.)  

		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 1000 ) // Para o processamento por 1 segundo

			If LockByName("ZFATJ032",.T.,.T.)

				_lRet := .T.

			EndIf

		Next	

		If !_lRet

			If !_lJob

				MsgInfo("Já existe um processamento em execução rotina ZFATJ032, aguarde!")

			Endif 

			_cMsg := "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ032] Já existe um processamento em execução, aguarde!"
			U_ZGenConOut( _cMsg, "ZFATJ032")
			Break

		EndIf

	EndIf

    If !_lJob

		FWMsgRun(,{| _oSay | U_ZFATF032(_lJob) },,"Buscando arquivo de Posicao de Limites para leitura, aguarde...")

	Else

		U_ZGenConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ032] Iniciado a leitura do arquivo de Posicao de Limites")
		U_ZFATF032(_lJob)

	Endif

	UnLockByName("ZFATJ032",.T.,.T.)
	_cMsg	:= "["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZFATJ032] Finalizado a leitura do arquivo de Posicao de Limites"
	U_ZGenConOut( _cMsg, "ZFATJ032")

End Sequence

//Caso abriu o processo empresa e filial tem que fechar
If  _lAbre	

	Reset Environment
	
Endif

Return Nil
