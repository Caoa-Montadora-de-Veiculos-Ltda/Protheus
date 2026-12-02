#Include "Totvs.Ch"
 
/*/{Protheus.doc} M410PVNF
	Ponto de Entrada - Geraï¿½ï¿½o de notas fiscais. Validaï¿½ï¿½o antes da execuï¿½ï¿½o para geraï¿½ï¿½o de NF's.
	@type 		function
	@author 	TOTVS - FSW - DWC Consult
	@since 		17/04/2019
	@version 	1.0
	@param 		ParamIxb, number, *nRecSC5* - Nï¿½mero de *Pedido de Venda* *(`SC5->C5_NUM`)*
	@return 	logical, *Item* ou *Pedido de Venda* vï¿½lido para regra CAOA de *Liberaï¿½ï¿½o de Crï¿½dito*
	@see 		TDN - https://tdn.totvs.com/x/mIRn
	@obs		Este PE tambï¿½m ï¿½ chamado pelo PE M460MARK
	@history 	22/08/2020	, denis.galvani, Inclusï¿½o/padronizaï¿½ï¿½o de documentaï¿½ï¿½o de cabeï¿½alho
	@history 	04/04/2023	, DAC, Revitalizaï¿½ï¿½o Limite de Crï¿½dito
							  GRUPO CAOA GAP FIN108 - Revitalizaï¿½ï¿½o Credito [ Montadora ]  
	/*/

User Function M410PVNF()
//Local _nRecSC5	:= ParamIxb
Local _lRet			:= .T.
Local _aArea		:= GetArea()
Local _lJob			:= IsBlind()
Local _oSay

	Conout( "Inicio PE M410PVNF" )
	If !_lJob
		FwMsgRun(,{ |_oSay| _lRet := M410PVNFLC(@_oSay) }, 'Limite Credito','Avaliando limite de credito, aguarde...')  //Separaï¿½ï¿½o Orï¿½amentos / Aguarde
	Else
		_lRet	:= M410PVNFLC()	//Funï¿½ï¿½o responsavel pelo Limite de Crï¿½dito
	Endif
	RestArea(_aArea)
Return _lRet


/*/{Protheus.doc} M410PVNFLC
	Funï¿½ï¿½o responsï¿½vel pelo Limite de Crï¿½dito na emissï¿½o da Nota para Anapolis.
	@type 		function
	@author 	CAOA - DAC Denilso
	@since 		04/04/2023
	@version 	1.0
	@param 		
	@return 	logical, *Item* ou *Pedido de Venda* vï¿½lido para regra CAOA de *Liberaï¿½ï¿½o de Crï¿½dito*
	@project	GRUPO CAOA GAP FIN108 - Revitalizaï¿½ï¿½o Credito [ Montadora ]
	@see 		TDN - https://tdn.totvs.com/x/mIRn
	@obs		Tem que estar posicionado SC5
	@history 	04/04/2023	, DAC, Revitalizaï¿½ï¿½o Limite de Crï¿½dito  

	/*/

Static Function M410PVNFLC(_oSay)
//Local _nRecSC5	:= ParamIxb
Local _lRet			:= .T.
Local _aMsg			:= {}
Local _nLimAvalia	:= 0   //Residuo do limite de crï¿½dito caso nï¿½o tenha aprovaï¿½ï¿½o
Local _cTpOper      := AllTrim(SuperGetMV( "CAOA_TPLIM" ,, ""))  //Tipos de Operaï¿½ï¿½o para analise do crï¿½dito - CAOA   54;91;90;67;82;93
Local _cTpPgtoEsp	:= AllTrim(SuperGetMV( "CMV_PEC039" ,, "" ) ) 	//Condiï¿½ï¿½o de Pagamento a qual liberarï¿½ sem avaliaï¿½ï¿½o do Limite de Crï¿½dito
Local _lJob			:= IsBlind()
Local _cFaseRet
Local _cMens
Local _nPos
Local __cCliLiCred  := AllTrim(SuperGetMV( "CMV_FAT014" ,, "" ) ) //"00057601"

<<<<<<< Updated upstream
Begin Sequence
  	If !Empty(SC5->C5_NOTA)
		AAdd(_aMsg, "Pedido "+SC5-C5_NUM+" possui nota fiscal "+SC5->C5_NOTA+" !")
        _lRet := .F.
		Break
    EndIf
	//Encontrar Tipo de Operaï¿½ï¿½o para avaliar
	_cTpOperPed := XLOCTPOPPE("SC6",SC5->C5_NUM)  	
	If Empty(_cTpOperPed)
		AAdd(_aMsg, "Parametro tipo de Operacao, nao contem informacoes !")
        _lRet := .F.
		Break
	Endif
	If !_cTpOperPed $ _cTpOper
		Break
	EndIf
	//somar itens do pedido	
	_nTotPedido	:= M410PVNFTNF(SC5->C5_NUM)
	If _nTotPedido == 0
		AAdd(_aMsg, "Total dos itens zerados !")
        _lRet := .F.
		Break
	Endif
    //Se estiver cadastrado parï¿½metro para condiï¿½ï¿½o especial de pgto liberarï¿½ o limite de crï¿½dito automaticamente
    If !Empty(_cTpPgtoEsp) .And. SC5->C5_CONDPAG $ _cTpPgtoEsp
        _cMens := "Pedido "+SC5->C5_NUM+ " liberado conforme condicao de pgto especial ! "
        AAdd(_aMsg, _cMens )
		U_ZGENLZA2(SC5->C5_CONDPAG, _cTpPgtoEsp, "C5_CONDPAG", "LIBERACAO ESPECIAL", _cMens ,/*_cUserSol*/)
        _lRet := .T.
        Break
    EndIf
	if SC5->C5_CLIENTE + SC5->C5_LOJACLI $ __cCliLiCred    //Byapass da validaï¿½ï¿½o de credito
		_cFaseRet := "0"
		Sleep(5000)
	Else
		_cFaseRet := U_XFASLIMCRE( "SC5", SC5->C5_CLIENTE, SC5->C5_NUM, _nTotPedido, _cTpOperPed, SC5->C5_CONDPAG, "0", @_nLimAvalia, @_aMsg)  //ZPECFUNA
=======
	Local _lRet			:= .T.
	Local _aMsg			:= {}
	Local _nLimAvalia	:= 0   //Residuo do limite de crï¿½dito caso nï¿½o tenha aprovaï¿½ï¿½o
	Local _cTpOper      := AllTrim(SuperGetMV( "CAOA_TPLIM" ,, ""))  //Tipos de Operaï¿½ï¿½o para analise do crï¿½dito - CAOA   54;91;90;67;82;93
	Local _cTpPgtoEsp	:= AllTrim(SuperGetMV( "CMV_PEC039" ,, "" ) ) 	//Condiï¿½ï¿½o de Pagamento a qual liberarï¿½ sem avaliaï¿½ï¿½o do Limite de Crï¿½dito
	Local _lJob			:= IsBlind()
	Local _cFaseRet
	Local _cMens
	Local _nPos
	Local __cCliLiCred  := AllTrim(SuperGetMV( "CMV_FAT014" ,, "" ) ) //"00057601"	
	Local	_cxCliente	:=	_cxLoja	:=	""
	Local	lOriSc5		:=	.T.
	Local _cFilFRocha  	:= AllTrim(SuperGetMV("CMP_FIL301",,  "2010033001"))

	Begin Sequence
  	
		If !Empty(SC5->C5_NOTA)
			AAdd(_aMsg, "Pedido "+SC5-C5_NUM+" possui nota fiscal "+SC5->C5_NOTA+" !")
        	_lRet := .F.
			Break
    	EndIf

		If !(SC5->C5_TIPO $ "N|B")
        	_lRet := .T.
			Break
		EndIf

		//Encontrar Tipo de Operaï¿½ï¿½o para avaliar
		_cTpOperPed := XLOCTPOPPE("SC6",SC5->C5_NUM)
		If !( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474
			If Empty(_cTpOperPed)
				AAdd(_aMsg, "Parametro tipo de Operacao, nao contem informacoes !")
        		_lRet := .F.
				Break
			Endif

			If !_cTpOperPed $ _cTpOper
				Break
			EndIf
		Else
			//CASO SEJA INFORMADO O PARAMETRO CAOA_TPLIM SERÁ VALIDADO COM O TIPO DE OPERACAO DO PV, 
			//E CASO O TIPO DE OPERACAO ESTIVER CONTIDO NO PARAMETRO, NÃO IRA ANALISAR LIMITE DE CRÉDITO
			//E CASO NÃO ESTEJA CONTIDO NO PARAMETRO SERÁ VERIFCDO O LIMITE DE CRÉDITO
			//CASO CONTRÁRIO, E ESTEJA O PARAMETRO EM BRANCO SEMPRE SERÁ VERIFICADO O LIMITE DE CRÉDITO
			//SE APLICA ESSA CONDIÇÃO PARA FRANCO DA ROCHA
			If !Empty(_cTpOper) .And. _cTpOperPed $ _cTpOper //'94' $ 54;91;90;67;82;93
				AAdd(_aMsg, "Tipo de Operacao: " + _cTpOperPed + " informado no parametro CAOA_TPLIM. Nao será validado credito!")	
//				AAdd(_aMsg, "Liberado, Tipo de Operacao informada Parametro CAOA_TPLIM !")	
//				_lRet := .T.
				Break
			EndIf
		Endif

		//somar itens do pedido	
		_nTotPedido	:= M410PVNFTNF(SC5->C5_NUM)
		If _nTotPedido == 0
			AAdd(_aMsg, "Total dos itens zerados !")
        	_lRet := .F.
			Break
		Endif
    
		//Se estiver cadastrado parï¿½metro para condiï¿½ï¿½o especial de pgto liberarï¿½ o limite de crï¿½dito automaticamente
    	If !Empty(_cTpPgtoEsp) .And. SC5->C5_CONDPAG $ _cTpPgtoEsp
        	_cMens := "Pedido "+SC5->C5_NUM+ " liberado conforme condicao de pgto especial ! "
        	AAdd(_aMsg, _cMens )
			U_ZGENLZA2(SC5->C5_CONDPAG, _cTpPgtoEsp, "C5_CONDPAG", "LIBERACAO ESPECIAL", _cMens ,/*_cUserSol*/)
        	_lRet := .T.
        	Break
    	EndIf

		// Chamado INC0171152
		//Verificar se o Cliente possui cadastrado a loja deve ser pesquisada conforme tipo de crÃ©dito 
		_cxCliente	:=	SC5->C5_CLIENTE
		_cxLoja := U_XLJLCREDito(_cxCliente)
		If Empty(_cxLoja)
			AAdd(_aMsg, "Nao localizado cliente contendo Limite de Credito com codigo " + _cxCliente +" !")		
			_lRet := .F.
			Break
		Endif

		// Chamado INC0171152
		if SC5->C5_CLIENTE + SC5->C5_LOJACLI $ __cCliLiCred    //Byapass da validaï¿½ï¿½o de credito
			_cFaseRet := "0"
			Sleep(5000)
		Else
			_cFaseRet := U_XFASLIMCRE( "SC5", SC5->C5_CLIENTE, SC5->C5_NUM, _nTotPedido, _cTpOperPed, SC5->C5_CONDPAG, "0", @_nLimAvalia, @_aMsg, lOriSc5)  //ZPECFUNA
		EndIf

		If _cFaseRet <> "0"
			_lRet		:= .F.
			Break
		EndIf
	End Sequence

	If Len(_aMsg) > 0
		_cMens := "M410PVNF"+ CRLF
		For _nPos := 1 To Len(_aMsg)
			_cMens += Upper(_aMsg[_nPos]) + CRLF
		Next _nPos
		Conout(_cMens)
	
		If !_lJob .and. !_lRet
			FWAlertWarning(_cMens, "[M410PVNFLC] - Atencao")
		EndIf	
	
>>>>>>> Stashed changes
	EndIf

	If _cFaseRet <> "0"
		_lRet		:= .F.
		Break
	EndIf
End Sequence
If Len(_aMsg) > 0
	_cMens := "M410PVNF"+ CRLF
	For _nPos := 1 To Len(_aMsg)
		_cMens += Upper(_aMsg[_nPos]) + CRLF
	Next _nPos
	Conout(_cMens)
	
	If !_lJob .and. !_lRet
		FWAlertWarning(_cMens, "[M410PVNFLC] - Atencao")
	EndIf	
	
EndIf
Return _lRet 


/*/{Protheus.doc} ZFATF14TPF
Verifica os Pedidos Em Reserva/Em Faturamento/Em Separaï¿½ï¿½o Peï¿½as
@param     	_cCliFat	,cï¿½digo cliente
			_cTpCred	,tipo de crï¿½dito utilizado 
			_cTpOper	,tipo de operaï¿½ï¿½o a ser utilizada
			_cPgNAval	,condiï¿½ï¿½o de pgto a vista 	
			_cPgFP		,condiï¿½ï¿½o de pagamento Forplan  
			_cPgCAOA,	,condiï¿½ï¿½o de pagamento CAO
@return		_nValBO		,Pedidos em aberto
@author     CAOA - Evandro A Mariano dos Santos 
@version    12.1.17 / Superior
@project	GRUPO CAOA 
@since      28/07/2022
@history 	28/03/2023	,GAP FIN108 - Revitalizaï¿½ï¿½o Credito [ Montadora ]
						 Ajustando funcionalidade para utilizar LC na Montadora como em Barueri
/*/

Static Function M410PVNFTNF(_cPedido)
Local _cAliasPesq  	:= GetNextAlias()
Local _nTotPedido  	:= 0
Begin Sequence
	BeginSql Alias _cAliasPesq //Define o nome do alias temporï¿½rio 
		SELECT NVL(SUM(SC6.C6_VALOR),0) AS TIT_PEDIDO  
		FROM %Table:SC6% SC6  		
		WHERE SC6.C6_FILIAL 	= %XFilial:SC6%
			AND SC6.C6_NUM     	= %Exp:_cPedido%	
			AND SC6.%notDel%
	EndSql

	If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_PEDIDO == 0
		Break
	EndIf	
	_nTotPedido := (_cAliasPesq)->TIT_PEDIDO 
End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return(_nTotPedido)

//Localizar o tipo de operaï¿½ï¿½o do pedido
Static Function XLOCTPOPPE(_cAlias, _cNumPed) 
Local _cRet	:= ""
Local _nReg := (_cAlias)->(RECNO())

Default _cAlias	:= ""
Default _cNumPed	:= ""

Begin Sequence
	If Empty(_cAlias) .Or. Empty(_cNumPed)
		Break
	EndIf
	_nReg := (_cAlias)->(RECNO())
	(_cAlias)->(DbSetOrder(1))
	(_cAlias)->(DbGotop())
	If (_cAlias)->(DbSeek(XFilial(_cAlias)+_cNumPed))
		_cRet	:= If(_cAlias=="VS3" ,VS3->VS3_OPER, ;
					If(_cAlias=="SC6",SC6->C6_OPER,;
					"")) 
	EndIf				
End Sequence
(_cAlias)->(DbGoto(_nReg))
Return _cRet
