#INCLUDE 'TOTVS.CH'
#INCLUDE 'PROTHEUS.CH'

/*/	{Protheus.doc} MTALCPER
O ponto de entrada MTALCPER permite utilizar o controle de alçadas de forma customizada em documentos que não controlam alçada por padrão. 
@See https://tdn.totvs.com/pages/releaseview.action?pageId=268571093
@type function
@author Jedielson Rodrigues
@since 04/10/2024
@return array, o array deve ser composto da seguinte forma:
{<Tipo do Documento>, <Tabela de Alçada>, <Campo de Ordem>, <Campo Chave>, <Função de Validação>, <Função de Retorno de Status>, {<Campo de Status>, <Status 1>, <Status 2>, ...}}
/*/

User Function MTALCPER()
//Local _cTpdocPar   	:= SuperGetMv("CAOA_NFR09", .F., "ZR")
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

	aAdd(_aAlc, {	'ZR',;
					'ZZR',;
					1,;
					'ZZR->ZZR_NUM',;
					{|| MTALCPERVT(AllTrim(SCR->CR_FILIAL+SCR->CR_NUM))},;
					{|| U_ZFTSTZZR(FwXFilial("SCR"), SCR->CR_NUM, _cStatus, SCR->CR_USERLIB, SCR->CR_APROV)},;	//ZFAT031
					{'ZZR->ZZR_STATUS', "2", "5", "7"}})
	//Alterado 11/06/2026 conforme Felizardo YOTVS
	/*	
	Documentação do TDN tá errada
	o array com o tipo customizado tem que retornar sempre
	porque ele só preenche no primeiro aprovar
	como para PC retornada vazio pela condição que tinha no P.E. MTALCPER só 
	devolver o array quando fosse ZR. Ele adotava para o resto sempre que não tinha tipo ZR.
	Quando aprovava primeiro o ZR, preenchia a variável que tem a lista de tipos customizados certo.
	*/
	ZZR->(DbSetOrder(1))
	ZZR->(DBGoTop())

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

	If Empty(_cChv)
		Return Nil 
	Endif 	
	ZZR->(DbSetOrder(1))
	If ZZR->(DbSeek( _cChv ))
	 	AxVisual('ZZR',ZZR->(recno()),4)
	Endif
	RestArea(_aArea)

Return Nil



