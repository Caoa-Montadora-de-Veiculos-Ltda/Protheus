#Include "Totvs.Ch"
 
/*/{Protheus.doc} M410PVNF
	Ponto de Entrada - Geraeeo de notas fiscais. Validaeeo antes da execueeo para geraeeo de NF's.
	@type 		function
	@author 	TOTVS - FSW - DWC Consult
	@since 		17/04/2019
	@version 	1.0
	@param 		ParamIxb, number, *nRecSC5* - Nemero de *Pedido de Venda* *(`SC5->C5_NUM`)*
	@return 	logical, *Item* ou *Pedido de Venda* velido para regra CAOA de *Liberaeeo de Credito*
	@see 		TDN - https://tdn.totvs.com/x/mIRn
	@obs		Este PE tambem e chamado pelo PE M460MARK
	@history 	22/08/2020	, denis.galvani, Incluseo/padronizaeeo de documentaeeo de cabeealho
	@history 	04/04/2023	, DAC, Revitalizaeeo Limite de Credito
							  GRUPO CAOA GAP FIN108 - Revitalizaeeo Credito [ Montadora ]  
	/*/

User Function M410PVNF()
//Local _nRecSC5	:= ParamIxb
Local _lRet			:= .T.
Local _aArea		:= GetArea()
Local _lJob			:= IsBlind()
Local _oSay

	Conout( "Inicio PE M410PVNF" )
	If !_lJob
		FwMsgRun(,{ |_oSay| _lRet := M410PVNFLC(@_oSay) }, 'Limite Credito','Avaliando limite de credito, aguarde...')  //Separaeeo Oreamentos / Aguarde
	Else
		_lRet	:= M410PVNFLC()	//Funcao responsavel pelo Limite de Credito
	Endif
	RestArea(_aArea)
Return _lRet


/*/{Protheus.doc} M410PVNFLC
	Funcao responsavel pelo Limite de Credito na emissao da Nota para Anapolis.
	@type 		function
	@author 	CAOA - DAC Denilso
	@since 		04/04/2023
	@version 	1.0
	@param 		
	@return 	logical, *Item* ou *Pedido de Venda* velido para regra CAOA de *Liberaeeo de Credito*
	@project	GRUPO CAOA GAP FIN108 - Revitalizaeeo Credito [ Montadora ]
	@see 		TDN - https://tdn.totvs.com/x/mIRn
	@obs		Tem que estar posicionado SC5
	@history 	DAC Denilso - 	04/04/2023 			 
								Revitalizaïcao Limite de Credito  
				DAC Denilso - 	17/11/2026 
								GAP758 - Melhoria Limite de Credito a vista, Revitalizaeeo Limite de Credito

	/*/
Static Function M410PVNFLC(_oSay)
Local _lRet			:= .T.					As Logical
Local _lJob			:= IsBlind()			As Logical
Local _oFaseLC		:= NIL					As Object

  	If !Empty(SC5->C5_NOTA)
		_cMens := "Pedido "+SC5-C5_NUM+" possui nota fiscal "+SC5->C5_NOTA+" !"
        _lRet := .F.
		Break
    EndIf

    _oFaseLC 	:= U_ZFATF014( _cCodcli, /*_cTpCred*/, /*_cLoja*/, /*_lZera*/, /*_cStatusFil*/, /*_lViewLog*/ ) //Verifica saldo usado, não mandar o tipo para que localize
	_oFaseLC 	:= ProcessaFaseLC():New()
	_oFaseDcto 	:= _oFaseLC:RetornaFase("3" /*_cFaseDocumento*/, "SC5" /*_cTabela*/, /*_nRegPrc*/, .T. /*_lViewLog*/) 
	_cFaseRet 	:= _oFaseDcto["fase"]
	If _cFaseRet <> "0"
		_cMens := "Fase não liberada para o Pedido"
		_lRet	:= .F.
	Endif 

	If !Empty(_cMens) .And. !_lJob .And. !_lRet
		FWAlertWarning(_cMens, "[M410PVNFLC] - Atencao")
	EndIf	

Return _lRet 

