#Include "Protheus.Ch"
#INCLUDE "TOTVS.CH"
 

//M521DNFS - Exclusão de Documento de Saída Após Lançamentos Contábeis
//https://tdn.totvs.com/pages/releaseview.action?pageId=6784511 
User Function M521DNFS()
Local _aArea    	:= FWGetArea()											As ARRAY
Local _aPedidos := ParamIxb[1]  										As ARRAY	//Numero de Pedidos da nota fiscal
    //Verifica se existe função de Solicitação de Remessa 
    If ExisteSX2("ZZR") .And. FindFunction("U_ZFATF031_MVC") .And. AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001"  //Empresa Anapolis
        M521DNFSSR(_aPedidos)
    Endif 
FWRestArea(_aArea)	
Return Nil 


//função para verificar e cancelar a nota de saida
Static Function M521DNFSSR(_aPedidos)
Local _cAliasPesq  	:= GetNextAlias()								As CHARACTER
Local _cStatus		:= "3"											As CHARACTER
Local _cMsg															As CHARACTER
Local _cObs															As CHARACTER
Local _aMsg			:= {}											As Array
Local _nPos                 										As NUMERIC
Local _lAtualiza	:= .F. 											As LOGICAL

Begin Sequence
	//Carregar Retorno 
	BeginSql Alias _cAliasPesq //Define o nome do alias temporário 
        SELECT ISNULL( ZZR.R_E_C_N_O_, 0) 		AS  NREGZZR
                ,ISNULL( VV1.R_E_C_N_O_, 0) 	AS  NREGVV1
                ,ISNULL( SC5.R_E_C_N_O_, 0) 	AS  NREGSC5
        FROM %Table:ZZR% ZZR
		LEFT JOIN %Table:SC5% SC5
			ON  SC5.%NotDel% 
			AND SC5.C5_FILIAL 	= %xFilial:SC5%
			AND SC5.C5_NUM		= ZZR.ZZR_PEDIDO 
		LEFT JOIN %Table:VV1% VV1
       		ON 	VV1.%NotDel% 
            AND VV1.VV1_FILIAL 	= %xFilial:VV1%
            AND VV1.VV1_CHASSI 	= ZZR.ZZR_CHASSI 
       	WHERE ZZR.%NotDel% 
            AND ZZR.ZZR_FILIAL 	= %xFilial:ZZR%
            AND ZZR.ZZR_CODCLI 	= %Exp:SF2->F2_CLIENTE% 
            AND ZZR.ZZR_LOJCLI 	= %Exp:SF2->F2_LOJA% 
            AND ZZR.ZZR_NFSREM 	= %Exp:SF2->F2_DOC% 
            AND ZZR.ZZR_NFSSER 	= %Exp:SF2->F2_SERIE% 
	EndSql

	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGZZR == 0
		Break
	EndIf	

	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	_lAtualiza := .T.
	Aadd(_aMsg, "Liberação Solicitação "+ZZR->ZZR_NUM+" referente Nota cancelada "+SF2->F2_SERIE+"-"+SF2->F2_DOC+" !")
	//Se conter nota de retorno não pode ser encerrado processo
	/* NÃO É NECESARIO POIS JA EXISTE VALIDAÇÃO SOMENTE CANCELARA SE CANCELAR O RETORNO
		If !Empty(ZZR->ZZR_NFERET)
		//LOCALIZAR NOTA DE RETORNO	
		Aadd(_aMsg, "Não é possivel atualizar Solicitacao de Remessa referente Cancelamento da nota Nota "+SF2->F2_SERIE+"-"+SF2->F2_DOC+", existe nota fiscal de retorno "+ZZR->ZZR_NFERET+"-"+ZZR->ZZR_NFESER+" !")
		Break
	Endif */

	If (_cAliasPesq)->NREGSC5 > 0
		SC5->(DbGoto((_cAliasPesq)->NREGSC5))
		//Efetua Exclusão Pedido
		_cMsg := FExcluirPV(SC5->C5_NUM,(_cAliasPesq)->NREGSC5, SF2->F2_DOC, SF2->F2_SERIE)  
		If !Empty(_cMsg)
			Aadd(_aMsg, _cMsg)
		Endif
	Else 
		Aadd(_aMsg, "Não Localizado Pedido referente Nota cancelada "+SF2->F2_SERIE+"-"+SF2->F2_DOC+" !")
	Endif 

	If (_cAliasPesq)->NREGVV1 > 0
		VV1->(DbGoto((_cAliasPesq)->NREGVV1))
		//0=Estoque;1=Vendido;2=Em Transito;3=Remessa;4=Consignado;5=Transferido;6=Reservado;7=Progresso;8=Pedido                         
		VV1->(RecLock('VV1', .F.))
			VV1->VV1_SITVEI	 	:= "0"
			VV1->VV1_PROATU 	:= ""  // Proprietario Atual
			VV1->VV1_LJPATU 	:= ""  // Loja do Proprietario Atual
			VV1->VV1_ULTMOV 	:= "E"
		VV1->(MsUnlock())
		Aadd(_aMsg, "Atualizado Veiculo VV1 "+ZZR->ZZR_CHASSI+" referente Nota cancelada "+SF2->F2_SERIE+"-"+SF2->F2_DOC+" !")
	Else 
		Aadd(_aMsg, "Não Localizado Veiculo VV1 "+ZZR->ZZR_CHASSI+" referente Nota cancelada "+SF2->F2_SERIE+"-"+SF2->F2_DOC+" !")
	Endif 
End Sequence
_cMsg := ""
If Len(_aMsg)
	For _nPos := 1 To Len(_aMsg)
		_cMsg += CRLF+Upper(_aMsg[_nPos])
	Next 	
Endif 
//Caso localizou ZZR para atuaização
If _lAtualiza 
	ZZR->(DbGoto((_cAliasPesq)->NREGZZR))
	_cObs :=  CRLF+ "M521DNFS ===> ATUALIZACAO SOLICITACAO DE REMESSA REFERENTE CANCELAMENTO NF SAIDA EM "+DtoC(Date())+" "+SubsTr(Time(),1,5)
	_cObs +=  CRLF+ "LIBERADO SOLICITACAO DE REMESSA "+ZZR->ZZR_NUM+" RETORNADO STATUS DE APROVADO !" 
	_cObs +=  _cMsg
    RecLock('ZZR', .F.)
    ZZR->ZZR_PEDIDO		:= "" 
	ZZR->ZZR_NFSREM 	:= ""
	ZZR->ZZR_NFSSER		:= ""
	ZZR->ZZR_NFSEMI		:= CtoD(Space(08))
	ZZR->ZZR_NFERET		:= ""
	ZZR->ZZR_NFESER		:= ""
	ZZR->ZZR_NFEEMI		:= CtoD(Space(08))
 	ZZR->ZZR_STATUS 	:= _cStatus 			//Status da operação Aguardando nota
	ZZR->ZZR_OBSMOV 	:= _cObs + CRLF + AllTrim(ZZR->ZZR_OBSMOV)
	ZZR->(MsUnLock())
Endif 
U_ZGenConOut( _cObs, "M521DNFSSR")
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif 
Return Nil


//Efetua a exclusão dos pedidos relacionados a nota e solicitação de remessa
Static Function FExcluirPV( _cPedido, _nRegSC5, _cNota, _cSerie)
Local _aCabec	:= {}										As ARRAY
Local _aError												As ARRAY
Local _cMsg 	:= ""										As CHARACTER
Local _nPos 												As NUMERIC					
    // Estornar as liberações
    //If !A460Estorna(_cPedido, .T.) // .T. indica que a exclusão é via pedido
	//	_cMsg 	:= "Nao foi possivel estornar liberacao do Pedido de Venda "+_cPedido+" , referente cancelamento da Nota Fiscal "+_cNota+"-"+_cSerie
	//	Return _aMsg	 
	//Endif 	
    //Posiciona no item do pedido
    If SC6->( MsSeek( SC5->C5_FILIAL + SC5->C5_NUM ) )
        //Percorre todos os itens do pedido de venda
        While ! SC6->(EoF()) .And. SC6->C6_FILIAL == SC5->C5_FILIAL .And. SC6->C6_NUM == SC5->C5_NUM
        	//Posiciona na liberação do item do pedido e enquanto houver dados estorna a liberação
            SC9->(MsSeek(FWxFilial('SC9') + SC6->C6_NUM + SC6->C6_ITEM))
            While  ! SC9->(EoF()) .And. SC9->(C9_FILIAL + C9_PEDIDO + C9_ITEM) == FWxFilial('SC9') + SC6->(C6_NUM + C6_ITEM)
                SC9->(a460Estorna(.T.))
                SC9->(DbSkip())
            EndDo
            SC6->(DbSkip())
        EndDo
    EndIf

	SC5->(DbGoto(_nRegSC5))

    // Excluir o pedido (dependendo da rotina do sistema)
   	aAdd(_aCabec,{"C5_NUM"   	,SC5->C5_NUM  	    ,Nil})
	aAdd(_aCabec,{"C5_TIPO"   	,SC5->C5_TIPO    	,Nil})
	aAdd(_aCabec,{"C5_CLIENTE"	,SC5->C5_CLIENTE	,Nil})
	aAdd(_aCabec,{"C5_LOJACLI"	,SC5->C5_LOJACLI    ,Nil})
	aAdd(_aCabec,{"C5_TIPOCLI"	,SC5->C5_TIPOCLI    ,Nil})
	aAdd(_aCabec,{"C5_CONDPAG"	,SC5->C5_CONDPAG	,Nil})
	aAdd(_aCabec,{"C5_EMISSAO"	,SC5->C5_EMISSAO    ,Nil})
	aAdd(_aCabec,{"C5_TRANSP"	,SC5->C5_TRANSP    	,Nil})
	aAdd(_aCabec,{"C5_TPFRETE"	,SC5->C5_TPFRETE    ,Nil})
	aAdd(_aCabec,{"C5_TABELA"	,SC5->C5_TABELA   	,Nil})
	
	Private lMsErroAuto 	:= .F.	// variável que define que o help deve ser gravado no arquivo de log e que as informações estão vindo à partir da rotina automática.
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	Processa({|| MATA410(_aCabec, {} , 5) },"Eliminando pedido: " + _cPedido)
	//MSExecAuto({|a, b, c, d| MATA410(a, b, c, d)}, _aCabSC5, _aItens, _nOpc , .F.)
	//Erro no ExecAuto
	If lMsErroAuto
		_cMsg 		:= "Erro na exclusao do Pedido "+_cPedido+" para Solicitação referente cancelamento da Nota Fiscal "+_cNota +"-"+ _cSerie 
		_aError 	:= GetAutoGRLog()
		For _nPos 	:= 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))  	
				_cMsg	+= 	Upper(AllTrim(_aError[_nPos])) + CRLF
			EndIf		
		Next _nPos			
	Else 
		_cMsg := "Pedido "+_cPedido+" excluído com sucesso, referente cancelamento da Nota Fiscal "+_cNota+"-"+ _cSerie 
    EndIf
Return _cMsg


/*
		LEFT JOIN %Table:SD2% SD2
			ON  SD2.%NotDel% 
			AND SD2.B2_FILIAL 	= %xFilial:SD2%
			AND SD2.D2_DOC		= %Exp:ZZR->ZZR_NFSREM% 
			AND SD2.D2_SERIE	= %Exp:ZZR->ZZR_NFSSER% 
			AND SD2.D2_CLIENTE	= %Exp:ZZR->ZZR_CODCLI% 
			AND SD2.D2_LOJA		= %Exp:ZZR->ZZR_LOJCLI% 
			AND SD2.D2_COD		= %Exp:ZZR->ZZR_PRODUT% 

*/
