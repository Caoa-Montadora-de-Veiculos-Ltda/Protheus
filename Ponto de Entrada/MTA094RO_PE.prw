#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'
#INCLUDE 'FWMVCDEF.CH'

#define CRLF chr(13) + chr(10)

/*---------------------------------------------------------------------------------------
{Protheus.doc} MTA094RO
O Ponto de Entrada MTA094RO, localizado na rotina de Liberação de Documento, permite adicionar opções no item Outras Ações.
@class    	Nao Informado
@from       Nao Informado
@param      Nao Informado
@attrib    	Nao Informado
@protected  Nao Informado
@author     DAC Denilso  
@single		02/07/2025
@version    Nao Informado
@since      Nao Informado  
@return    	Logico
@sample     Nao Informado
@obs        
@project    CAOA - GAP420  Alçada de emissao de nf no Protheu
@menu       Nao Informado
@history    
@See        https://tdn.totvs.com/display/public/PROT/TTLFI2_COM_DT_Ponto_de_Entrada_MTA094RO
--------------------------------------------------------------------------------------*/

Function U_MTA094RO()
Local _aMenu 		:= PARAMIXB[1]									As ARRAY
Local _aRotina 		:= {}											As ARRAY
Local _nPos 														As NUMERIC	
//Local _nCount														As NUMERIC

	For _nPos := 1 To Len(_aMenu)
		//3-rejeitar / 5 bloquear /6-Estornar
		If _nPos == 5 //.Or. _nPos == 6  Deixar aparecer tela estornar
			Loop
		//Trocar função 	
		ElseIf _nPos == 3  //3-rejeitar
			If _aMenu[_nPos,2] == "A094Rejeita"
				_aMenu[_nPos,2]	:= "U_ZMTA094Rejeita()"
			Endif 
		Endif 

		//Após acrescento quando visualizar  mais itens
		If _aMenu[_nPos,1] == "VIsualizar"
			_aMenu[_nPos,2] := Aclone(U_ZMTA094CarArray(_aMenu[_nPos,2])) 
		Endif	
		Aadd(_aRotina, _aMenu[_nPos] )
	Next	 	
 	SetKey (VK_F2,{||U_ZGENALCA('SCR', SCR->(Recno()), 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)})  //Aprovadores
 	SetKey (VK_F3,{||U_ZMTA094D()})		//Visualizar Documento
Return (_aRotina)


//Acrescentar itens em sub menu
Function U_ZMTA094CarArray(_aSubMenu)
Local _aRet := {} 
Local _nPos 
Local _aVar := _aSubMenu[Len(_aSubMenu)]  //Guardo o ultimo registro do menu

	For _nPos := 1 To Len(_aSubMenu)
		Aadd(_aRet, _aSubMenu[_nPos])
	Next
	Aadd(_aRet, Aclone(_aVar))
	_nPos := Len(_aRet)
	_aRet[_nPos,1]	:= "Docto Remessa"
	_aRet[_nPos,2]	:= "U_ZMTA094D()"
	Aadd(_aRet, Aclone(_aVar))
	_nPos := Len(_aRet)
	_aRet[_nPos,1]	:= "Aprovadores"
	_aRet[_nPos,2]	:= "U_ZGENALCA('SCR', SCR->(Recno()), 2 /*nOpcx*/, '',  .F. /*lStatus*/, /*lResid*/, /*aRotina*/)"
Return _aRet


//Função que verificara se rejeitara pelo Padrão e ou customizado
Function U_ZMTA094Rejeita()
Local _cTpdocRemessa   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER
Local _cNumDoc			:= AllTrim(SCR->CR_NUM)									As CHARACTER
Local _cMens 																	As CHARACTER
	//Validar se for tipo de Remessa 
	If SCR->CR_TIPO == _cTpdocRemessa
		ZZR->(dbSetOrder(1))
		If !ZZR->(DbSeek(FwXFilial("ZZR")+_cNumDoc))   
			_cMens := "Não localizado Remessa de Veículo com numero "+_cNumDoc+", verifica ADM Sistemas !"
			FWAlertWarning(_cMens, "MTA094RO")
			Return Nil
		Endif 	
		If AllTrim(ZZR->ZZR_STATUS) <> "2"  //Em Aprovação
			_cMens := "Remessa de Veículo com numero "+_cNumDoc+" não esta com Status Aprovação, verifica ADM Sistemas !"
			//Gravar OBSMOV
			U_ZFT31GRVO( _cMens)  //ZFAT31B
			FWAlertWarning(_cMens, "MTA094RO")
			Return Nil
		Endif 
		cOperID		:=  "005"  //INDICAÇÃO DE REJEIÇÃO
		A094Rejeita()   //Função Padrão 
	Else
		A094Rejeita()   //Função Padrão 
	Endif 
Return Nil


//Função responsável por mostrar dcumento gerado na Remessa
Function U_ZMTA094D()
Local _cAliasPesq  	:= GetNextAlias()										As CHARACTER
Local _cNumDoc		:= AllTrim(SCR->CR_NUM)
Local _cTipodoc 	:= AllTrim(SCR->CR_TIPO)										As CHARACTER
Local _cTpdocPar   	:= AllTrim(SuperGetMv("CAOA_NFR09", .F., "ZR"))			As CHARACTER

	If !_cTipodoc $ _cTpdocPar
		Return Nil
	Endif 
	
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
		SELECT 	ISNULL( ZZR.R_E_C_N_O_, 0)  AS  NREGZZR
		FROM  	%Table:ZZR% ZZR
		WHERE 	ZZR.%notDel% 
			AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
			AND ZZR.ZZR_NUM		= %Exp:_cNumDoc%
	EndSql
	If (_cAliasPesq)->(EOF()) .Or. (_cAliasPesq)->NREGZZR == 0
		Return Nil 
	Endif 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	ZZR->(FWExecView('Aprovação Solicitacao de Remessa Veiculo','ZFATF031_MVC', MODEL_OPERATION_VIEW ))
Return Nil




