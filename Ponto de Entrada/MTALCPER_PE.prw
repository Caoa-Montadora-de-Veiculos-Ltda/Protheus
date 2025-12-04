#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'

/*/	{Protheus.doc} MTALCPER
O ponto de entrada MTALCPER permite utilizar o controle de alçadas de forma customizada em documentos que não controlam alçada por padrão. 
@See https://tdn.totvs.com/pages/releaseview.action?pageId=268571093
@type function
@author Jedielson Rodrigues
@since 04/10/2024
@return aAlc
/*/

Function U_MTALCPER()
Local _cTpdocPar   	:= SuperGetMv("CAOA_NFR09", .F., "ZR")					As CHARACTER
Local _aAlc     	:= {}
Local _aArea    	:= FwGetArea()
Local _aAreaSCR 	:= SCR->(FwGetArea())
Local _cStatus 		:= ""	

	//Status que deverão ser considerados na Função U_ZFTSTZZR, caso não tenha status não executara processo
	If FWIsInCallStack("A094VldEst")				//estorn
		_cStatus :=  "5"
	ElseIf FWIsInCallStack("A094Rejeita")			//Rejeira
		_cStatus :=  "3"
	ElseIf FWIsInCallStack("A094Bloqu")				//Bloqueio
		_cStatus :=  "4"
	Endif 
	If SCR->CR_TIPO == _cTpdocPar
	    aAdd(_aAlc, {	SCR->CR_TIPO,;
						'ZZR',;
						1,;
						'ZZR->ZZR_NUM',;
						{|| MTALCPERVT(AllTrim(SCR->CR_FILIAL+SCR->CR_NUM))},;
						{|| U_ZFTSTZZR(FwXFilial("SCR"), SCR->CR_NUM, _cStatus, SCR->CR_USERLIB, SCR->CR_APROV)},;	//ZFAT031
						{'ZZR->ZZR_STATUS',,,}})
	Endif

FWRestArea(_aArea)
FWRestArea(_aAreaSCR)

Return(_aAlc)

/*
	    aAdd(_aAlc, {	SCR->CR_TIPO,;
						'ZZR',;
						1,;
						'ZZR->ZZR_NUM',;
						{|| MTALCPERVT(AllTrim(SCR->CR_FILIAL+SCR->CR_NUM))},;
						{|| U_ZFTSTZZR(FwXFilial("SCR"), SCR->CR_NUM, _cStatus, SCR->CR_USERLIB, SCR->CR_APROV)},;	//ZFAT031
						{'ZZR->ZZR_STATUS',,,}})

*/

/*----------------------------------------------------
	Visualiza documento de Aprovação na tabela ZAD.
----------------------------------------------------*/
Static function MTALCPERVT( _cChv )
Local   _aArea     	:= FwGetArea()

Private _cTela	  	:= "Solicitação Remessa de Veiculos "
Private _cCadastro 	:= "Solicitação Remessa de Veiculos"

Default _cChv := ''

	iF Empty(_cChv)
		Return Nil 
	Endif 	
	ZZR->(DbSetOrder(1))
	If ZZR->(DbSeek( _cChv ))
	 	AxVisual('ZZR',ZZR->(recno()),4)
	Endif
	RestArea(_aArea)

Return Nil



