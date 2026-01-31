#Include "PROTHEUS.CH"
#INCLUDE "TopConn.ch"
#include "TOTVS.ch"
#INCLUDE "MSGRAPHI.CH"
#Include "fw-tlpp-object.th"
#define CRLF chr(13) + chr(10)

/*/{Protheus.doc} U_ZPECF036
geracao do Faturamento a partir do recebimento do Picking
@author     DAC - Denilso 
@since      20/08/2023
@version    V.03 
@obs        Esta funcionalidade poder√° ser utilizada para o faturamento do SIGAPEC
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Function U_ZPECF036( _cPicking, _cEmpresa, _cFilial, _cEmailEnv, _lTransaction, _lFatAutomatico, _lJob)
Local _lRet 		:= .F.											As Logical
Local _lControla	:= .T.   										As Logical	//Par‚metro para indicar se controlara o bloqueio de faturamento por outro usuario
Local _lEnviaEmail	:= .F. 
Local _aMsg 		:= {}											As Array
Local _aOrcs		:= {}											As Array			

Local _cChave		:= ""											As Character
Local _cMsg			:= ""											As Character

Local _nRegPicking := 0												As Numeric
Local _nPos															As Numeric
Local _oSay															As Object

//Variavel utilizadas no fonte padr√£o TOTVS OX100VS9E1 
Private cE1TIPOorig 	:= "" 										As Character
Private nCntSE1     	:= 0 										As Numeric
Private nImprRoman 		:= 0										As Numeric	
Private aVS9SE1     	:= {}   									As Array		// Contem os registros da VS9 quando for condicao negociada
Private aTitSE1 		:= {}										As Array									
Private aOrcs 			:= {}  										As Array 		//necessario para utilizar PE OX004APV
Private aHeaderP  		:= {}										As Array
Private aParcBRNF  		:= {}										As Array
//Private _lPrcZPECF013 	:= .F.   									As Logical		//indica que processaraa fatura caso de um cancelamento na tela inicial n„o tem como saber a informaÁ„o de processado sera colocada no PE OX004APV

Public nDesconto     	:= 0 										As Numeric
Public nRegistro     	:= 0										As Numeric
Public _Tipo         	:= ""										As Character

Default _cPicking		:= ""
Default _cEmailEnv		:= ""
Default _lTransaction 	:= .T.  									//pode vir de uma opera√ßao que ja esta em transaction
Default	_lFatAutomatico	:= SuperGetMV( "CMV_41PFAU"  , ,.F.) 		//indica se o faturamento È automatico
Default _lJob			:= IsBlind()								//indica se esta rodando em job

//Default _cEmpresa       := ""  
//Default _cFilial		:= ""

Begin Sequence
	//Tratar abertura da empresa conforme enviado no parametro
	If _lJob
		If ValType(_cEmpresa) <> "C" .Or. ValType(_cFilial) <> "C"
			Aadd(_aMsg,"Problemas na informa√ß√£o de Empresa e Filial para executar ZPECF036, Faturamento Nao realizado para este Picking !")
			Break
		Endif
		Conout("ZPECF036 - Iniciando JOB")
		If Type("cEmpAnt") <> "C" .or. cEmpAnt <> _cEmpresa .or. cFilAnt <> _cFilial
			Conout("ZPECF036 - Abrindo empresa "+_cEmpresa+" Filial "+_cFilial)
			RpcClearEnv()
			RPCSetType(3)
			RpcSetEnv(_cEmpresa,_cFilial,,,,GetEnvServer(),{ })
		Endif
	Endif 
	//parametro a ser aberto apÛs abertura de empreas
	_lControla	:= SuperGetMV( "CMV_41PFBL"  ,,.T. )  //Par‚metro para indicar se controlara o bloqueio de faturamento por outro usuario
	//Se tem e-mail informado e ou se È faturamento automatico enviar e_mail
	If !Empty(_cEmailEnv) .Or. _lFatAutomatico
		_lEnviaEmail := .T.
	Endif
	//Caso seja obrigatorio colocar controle para rodar exclusivo 
	If !ZPECF036Vld(_cPicking, @_nRegPicking, @_aOrcs, _lJob, _lFatAutomatico, @_aMsg)
		Break 
	Endif 
	//Caso tenha bloqueio de funcionalidade para n„o permitir utilizar no pickuing e ou na Marca
	If _lControla
		_cChave := ZPECF036Lk( _cPicking, _aOrcs, _lJob, _lFatAutomatico, @_aMsg )
		If Empty(_cChave)
			Break 
		Endif 
	Endif 	

	If Empty(_cPicking)
		Aadd(_aMsg,"Nao Informado Picing para processar Faturamento, verificar com ADM SISTEMAS ")
		Break
	Endif 
	//localizar picking
	If SZK->ZK_XPICKI <> _cPicking
		SZK->(DbSetOrder(1))
		If !SZK->(DbSeek(FwXFilial("SZK")+_cPicking))
			Aadd(_aMsg,"Picking "+_cPicking+" nao localizado, Nao sera gerado Nota Fiscal automatica")
			Break
		Endif
	Endif
	_nRegPicking := SZK->(Recno())

	_aOrcs := ZPECF036OR(_cPicking)
	If Len(_aOrcs) == 0
		Aadd(_aMsg,"Nao localizado Orcamentos para Faturar, referente ao Picing "+_cPicking)
		Break
	Endif	

	If _lTransaction
		Begin Transaction
			_lRet := ZPECF036Prc( _cPicking, _nRegPicking, _aOrcs, _lJob, _lFatAutomatico, @_aMsg, @_oSay) 
			If !_lRet
				Disarmtransaction()
			Endif
		End Transaction
	Else 
		If !ZPECF036Prc( _cPicking, _nRegPicking, _aOrcs, _lJob, _lFatAutomatico, @_aMsg, @_oSay) 
			Break
		Endif
		_lRet := .T.
	Endif 	
End Sequence
//Se estiver bloqueado desbloquear
If !Empty(_cChave)
	UnLockByName(_cChave,.T.,.F.)
Endif 

If Len(_aMsg) > 0
	For _nPos := 1 To Len(_aMsg)
		_cMsg += Upper(_aMsg[_nPos] + CRLF)
	Next _nPos 
	//Gravo Informa√ß√µes no Orcamento
	If Len(_aOrcs) > 0
		For _nPos := 1 To Len(_aOrcs)
			VS1->(DbGoto(_aOrcs[_nPos]))
			VS1->(RecLock("VS1",.f.))
			VS1->VS1_OBSAGL	:= _cMsg + CRLF + VS1->VS1_OBSAGL
			VS1->(MsUnlock())
		Next
		U_ZGenConOut(_cMsg,"ZPECF036")
		If !_lJob
			FWAlertInfo(_cMsg,"INFO")
		Endif 
	Endif
	//Se enviar e-mail referente a problemas no faturamento
	If _lEnviaEmail
		ZPECF036EM(_aMsg, _cPicking, "Posicao Faturamento "+If(_lFatAutomatico," AUTOMATICO","")+" Picking "+_cPicking, _cEmailEnv, _lFatAutomatico )
	Endif
Endif
If _nRegPicking > 0
	SZK->(DbGoto(_nRegPicking))
Endif 
Return _aMsg


/*/{Protheus.doc} ZPECF036Prc
Chama funcionalidades para o faturamento
@author     DAC - Denilso CAOA
@since      19/01/2026
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036Prc( _cPicking, _nRegPicking, _aOrcs, _lJob, _lFatAutomatico, _aMsg, _oSay)
Local _lRet			:= .F. 											As Logical
Local _cNota		:= ""											As Character
Local _cSerie		:= ""											As Character
Local _cPedido  	:= ""											As Character
Local _cTitulo		:= ""											As Character
Local _aVS9			:= {}											As Array

Default _lFatAutomatico:= .F. 

Begin Sequence 
	If !_lJob
		FwMsgRun(,{ |_oSay| _lRet := ZPECF036PV(_aOrcs, _nRegPicking, @_cPedido, @_aVS9, _lJob, @_aMsg, @_oSay) }, "Realizando Faturamento", "Aguarde...")  
		If _lRet
			FwMsgRun(,{ |_oSay| _lRet := ZPECF036FT(_cPedido, _cPicking, @_cNota, @_cSerie, @_cTitulo, _aOrcs, _aVS9, _lJob, @_aMsg, @_oSay) }, "Realizando Faturamento", "Aguarde...")  
		Endif 
		If _lRet
			FwMsgRun(,{ |_oSay| _lRet := ZPECF036AT(_nRegPicking, _cPedido, _cNota, _cSerie, _cTitulo, _aOrcs, _lJob, @_aMsg, @_oSay) }, "Realizando Faturamento", "Aguarde...")  
		Endif 
	Else
		If !ZPECF036PV(_aOrcs, _nRegPicking, @_cPedido, @_aVS9, _lJob, @_aMsg, @_oSay)
			Break
		Endif
		If !ZPECF036FT(_cPedido, _cPicking, @_cNota, @_cSerie, @_cTitulo, _aOrcs, _aVS9, _lJob, @_aMsg, @_oSay)
			Break
		Endif
		If !ZPECF036AT(_nRegPicking, _cPedido, _cNota, _cSerie, _cTitulo, _aOrcs, _lJob, @_aMsg, @_oSay)
			Break
		Endif
		_lRet := .T.
 	Endif
End Sequence
If _lRet
	Aadd(_aMsg, "Picking "+_cPicking+" gerado Faturamento "+If(_lFatAutomatico,"AUTOMATICO","")  )
	Aadd(_aMsg, "Pedido "+_cPedido+" criado em "+DtoC(Date())+" as "+SubsTr(Time(),1,5)  )
	Aadd(_aMsg, "Nota Fiscal "+_cNota+" serie "+_cSerie+" gerada" )
	If !Empty(_cTitulo)
		Aadd(_aMsg, "Titulo "+_cTitulo+" gerado " )
	Endif	
Endif 
Return _lRet

/*/{Protheus.doc} ZPECF036PV
Gerar Pedido
@author     DAC - Denilso CAOA
@since      20/08/2023
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036PV(_aOrcs, _nRegPicking, _cPedido, _aVS9, _lJob, _aMsg, _oSay)
Local _cAliasPesq 	:= GetNextAlias()							As Character
Local _lRet 		:= .F.										As Logical 
Local _cNumSeq		:= StrZero(0,Len(SC6->C6_ITEM))				As Character
Local _cBanco      	:= ""										As Character
Local _cObs			:= ""										As Character
Local _cStPicking	:= 'B_C_F_D'								As Character
Local _cErro													As Character
Local _cProduto 												As Character
Local _cNatureza												As Character
Local _cPicking													As Character
Local _cDocto													As Character

Local _aIteTempPV	:= {}										As Array
Local _aCabPV 		:= {}										As Array	
Local _aItePv		:= {}										As Array
Local _aVendedores	:= {}										As Array
Local _aObsVS1		:= {}										As Array
Local _aError													As Array

Local _nDESACE 		:= 0										As Numeric
Local _nVALFRE 		:= 0										As Numeric
Local _nVALSEG 		:= 0										As Numeric
Local _nPESOL 		:= 0										As Numeric
Local _nPESOB 		:= 0										As Numeric
Local _nVOL1 		:= 0										As Numeric
Local _nVOL2 		:= 0										As Numeric
Local _nVOL3 		:= 0										As Numeric
Local _nVOL4 		:= 0										As Numeric
Local _nValPis 		:= 0										As Numeric
Local _nValCof 		:= 0										As Numeric
Local _nValICM 		:= 0										As Numeric
Local _nValDes 		:= 0										As Numeric
Local _nValTot 		:= 0										As Numeric
Local _nValDup 		:= 0										As Numeric
Local _nValST  		:= 0										As Numeric
Local _nValIPI 		:= 0										As Numeric
Local _nVALPEC 		:= 0										As Numeric
Local _nPERDES 		:= 0										As Numeric
Local _nItVLDESC 	:= 0										As Numeric
Local _nItVALTOT 	:= 0										As Numeric
Local _nRegVS1													As Numeric	
Local _nPos														As Numeric
Local _nCount													As Numeric
Local _nQtdLib													As Numeric

Local _lESTNEG     	:= GetMV("MV_ESTNEG") == "S"				As Logical
Local _lReserva													As Logical
Local _lExisteReserva 											As Logical
Local _lCredito													As Logical
Local _lEstoque													As Logical
Local _lLiber													As Logical
Local _lTransf													As Logical

Private aTitSE1 		:= {}  									As Array	//necess√°rio cria pois na chamada da fun√ß√£o OX100VS9E1 adicionara  registros
Private aHeaderP    	:= {} 									As Array	// Variavel ultilizada na OX001RESITE
Private _aReservaCAOA 	:= {}									As Array	// Variavel utilizada no PE OX001RES

Default _aOrcs			:= {}
Default _nRegPicking	:= 0
DeFault	_cPedido		:= ""
Default _aMsg       	:= {}
Default _aVS9			:= {}

Begin Sequence
	If !_lJob
		_oSay:SetText("Aguarde Preparando Pedidos ... Hora: "+Time() )
		ProcessMessage()
	Endif 	
	If _nRegPicking == 0
		Aadd(_aMsg,"Picking Nao informado, Nao sera gerado Nota Fiscal automatica, verificar com ADM SISTEMAS")
		Break
	Endif 
	SZK->(DbGoto(_nRegPicking))
	_cPicking := SZK->ZK_XPICKI
	//Verificar se o Picking esta liberado para faturamento
	If 	!Empty(SZK->ZK_NF) .Or. SZK->ZK_STATUS $ _cStPicking .Or. Empty(SZK->ZK_STREG)
		Aadd(_aMsg,"Orcamento "+VS1->VS1_NUMORC+" com Picking "+VS1->VS1_XPICKI+" o picking Nao possui status para faturamento, Nao sera gerado Nota Fiscal")
		Break
	Endif

	If !_lJob
		_oSay:SetText("Aguarde Preparando Pedidos ... Hora: "+Time() )
		ProcessMessage()
	Endif 	
	For _nPos := 1 to Len(_aOrcs)
		VS1->(DbGoto(_aOrcs[_nPos]))
		//Tem que estar no Status F = A Faturar
		If VS1->VS1_STATUS <> "F"
			Aadd(_aMsg,"Orcamento "+VS1->VS1_NUMORC+" com Status "+AllTrim(VS1->VS1_STATUS)+" diferente de Status A FATURAR, para a geracao da Nota Fiscal ")
			Break
		Endif
		//Nao permitir faturamento caso Nao esteja preenchido o picking
		If Empty(VS1->VS1_XPICKI)
			Aadd(_aMsg,"Orcamento "+VS1->VS1_NUMORC+" Nao possui Picking, Nao sera gerado Nota Fiscal")
			Break
		Endif
		
		_lReserva   := VS3->(FieldPos("VS3_RESERV")) > 0 .and. VS1->(FieldPos("VS1_RESERV")) > 0
		_cBanco     := If(Empty(_cBanco), VS1->VS1_CODBCO, _cBanco)
		VS3->(DBSetOrder(1))
		If !VS3->(DBSeek(FwXFilial("VS3")+VS1->VS1_NUMORC))
			Aadd(_aMsg,"Nao encontrado itens para o Orcamento "+AllTrim(VS1->VS1_NUMORC))
			Break
		Endif
		_lExisteReserva	:= .F.
		_nPosItem := 1
		U_XFUNIPOSTO(VS3->VS3_NUMORC, cEmpAnt, cFilAnt, .T. /*_lJob*/)
		//Prepara itens para execauto
		While VS3->(!Eof()) .And. FwXFilial("VS3")+VS1->VS1_NUMORC == VS3->VS3_FILIAL+VS3->VS3_NUMORC
			_cNumSeq 	:= Soma1(_cNumSeq)
			If  VS1->(FieldPos("VS1_VLBRNF")) > 0 .and. VS1->VS1_VLBRNF == "0" // Nao passar o Valor Bruto para NF/Loja
				_nVALPEC 	:= VS3->VS3_VALPEC - ( VS3->VS3_VALDES / VS3->VS3_QTDITE )
				_nPERDES 	:= 0
				_nItVLDESC 	:= 0
				_nItVALTOT 	:= VS3->VS3_VALTOT+VS3->VS3_VALDES
			Else // Passar Valor Bruto e Desconto para NF/Loja
				_nVALPEC 	:= VS3->VS3_VALPEC
				_nPERDES 	:= VS3->VS3_PERDES
				_nItVLDESC 	:= VS3->VS3_VALDES
				_nItVALTOT 	:= VS3->VS3_VALTOT+VS3->VS3_VALDES
			EndIf
			_nValPis := VS3->VS3_VALPIS
			_nValCof := VS3->VS3_VALCOF
			_nValICM := VS3->VS3_ICMCAL
			_nValDes := _nItVLDESC
			_cProduto := PadR(AllTrim(VS3->VS3_CODITE), TamSX3("B1_COD")[1])

			SB1->(DbSetOrder(1)) //B1_FILIAL+B1_COD
			SB1->(DbSeek(FwXFilial("SB1") + _cProduto  )) //Posicionar item a ser inserido no PV (B1_FILIAL+B1_COD)
			aAdd(_aIteTempPV,{"C6_ITEM"   ,	_cNumSeq			,Nil})
			aAdd(_aIteTempPV,{"C6_PRODUTO",	SB1->B1_COD  		,Nil})
			aAdd(_aIteTempPV,{"C6_TES"    ,	VS3->VS3_CODTES  	,Nil})
			aAdd(_aIteTempPV,{"C6_ENTREG" ,	dDataBase  			,Nil})
			aAdd(_aIteTempPV,{"C6_UM"     ,	SB1->B1_UM         	,Nil})
			aAdd(_aIteTempPV,{"C6_LOCAL"  ,	VS3->VS3_LOCAL		,Nil})
			aAdd(_aIteTempPV,{"C6_QTDVEN" ,	VS3->VS3_QTDITE		,Nil})
			aAdd(_aIteTempPV,{"C6_QTDLIB" ,	0              		,Nil})
			aAdd(_aIteTempPV,{"C6_PRUNIT" ,	_nVALPEC			,Nil})
			aAdd(_aIteTempPV,{"C6_PRCVEN" ,	_nVALPEC			,Nil})
			aAdd(_aIteTempPV,{"C6_VALOR"  ,	_nItVALTOT			,Nil})
			aAdd(_aIteTempPV,{"C6_VALDESC",	_nItVLDESC			,Nil})
			// Ticket: 1932063
			// ISSUE: MMIL-2426
			// O TES est√° sendo enviado novamente pois na base o cliente ocorria uma falha. O conteudo do TES na aCols (MATA410)
			// ficava com conte√∫do VAZIO.
			// O problema nao foi reproduzido em base teste, mas verificamos que passando o TES novamente a falha Nao ocorria novamente
			// A mensagem de HELP disparada era A410VZ.
			aAdd(_aIteTempPV,{"C6_TES"    	, VS3->VS3_CODTES  					,Nil})
			if VS3->(FieldPos("VS3_SITTRI")) > 0
				aAdd(_aIteTempPV,{"C6_CLASFIS", VS3->VS3_SITTRI  				,Nil})
			Endif
			aAdd(_aIteTempPV,{"C6_CLI"    	, VS1->VS1_CLIFAT      				,Nil})
			aAdd(_aIteTempPV,{"C6_LOJA"   	, VS1->VS1_LOJA  				    ,Nil})
			if VS3->(FieldPos("VS3_LOTECT")) > 0 .and. !Empty(VS3->VS3_LOTECT)
				aAdd(_aIteTempPV,{"C6_LOTECTL" , VS3->VS3_LOTECT         		,Nil})
				aAdd(_aIteTempPV,{"C6_NUMLOTE" , VS3->VS3_NUMLOT         		,Nil})
			endif
			if VS3->(FieldPos("VS3_LOCALI")) > 0 .and. !Empty(VS3->VS3_LOCALI)
				aAdd(_aIteTempPV,{"C6_LOCALIZ" , VS3->VS3_LOCALI         		,Nil})
			endif
			if VS1->VS1_TIPORC == "1"
				If SC6->(FieldPos("C6_CC"))>0 .and. VS3->(FieldPos("VS3_CENCUS"))>0
					aAdd(_aIteTempPV,{"C6_CC" , VS3->VS3_CENCUS 				,Nil})
				Endif
				If SC6->(FieldPos("C6_CONTA"))>0 .and. VS3->(FieldPos("VS3_CONTA"))>0
					aAdd(_aIteTempPV,{"C6_CONTA" , VS3->VS3_CONTA 				,Nil})
				Endif
				If SC6->(FieldPos("C6_ITEMCTA"))>0 .and. VS3->(FieldPos("VS3_ITEMCT"))>0
					aAdd(_aIteTempPV,{"C6_ITEMCTA" , VS3->VS3_ITEMCT 			,Nil})
				Endif
				If SC6->(FieldPos("C6_CLVL"))>0 .and. VS3->(FieldPos("VS3_CLVL"))>0
					aAdd(_aIteTempPV,{"C6_CLVL" , VS3->VS3_CLVL 				,Nil})
				Endif
			Endif
			If SC6->(FieldPos("C6_FCICOD"))>0 .and. (VS3->(FieldPos("VS3_FCICOD"))>0 .and. !Empty(VS3->VS3_FCICOD) )
				aAdd(_aIteTempPV,{"C6_FCICOD" , VS3->VS3_FCICOD 				,Nil})
			Endif
			If SC6->(FieldPos("C6_NUMPCOM"))>0 .and. (VS3->(FieldPos("VS3_PEDXML"))>0 .and. !Empty(VS3->VS3_PEDXML) )
				aAdd(_aIteTempPV,{"C6_NUMPCOM" , VS3->VS3_PEDXML 				,Nil})
			Endif
			If SC6->(FieldPos("C6_ITEMPC"))>0 .and. (VS3->(FieldPos("VS3_ITEXML"))>0 .and. !Empty(VS3->VS3_ITEXML) )
				aAdd(_aIteTempPV,{"C6_ITEMPC" , VS3->VS3_ITEXML 				,Nil})
			Endif
			// NT 2021.004 v1.21 - Alecsandre Ferreira
			if SC6->(FieldPos("C6_OBSCONT")) > 0 .AND. (VS3->(FieldPos("VS3_OBSCON")) > 0 .and. !Empty(VS3->VS3_OBSCON) )
				aAdd(_aIteTempPV,{"C6_OBSCONT", VS3->VS3_OBSCON					,Nil})
			endif
			if SC6->(FieldPos("C6_OBSCCMP")) > 0 .AND. (VS3->(FieldPos("VS3_OBSCCM")) > 0 .and. !Empty(VS3->VS3_OBSCCM) )
				aAdd(_aIteTempPV,{"C6_OBSCCMP", VS3->VS3_OBSCCM					,Nil})
			endif
			if SC6->(FieldPos("C6_OBSFISC")) > 0 .AND. (VS3->(FieldPos("VS3_OBSFIS")) > 0 .and. !Empty(VS3->VS3_OBSFIS) )
				aAdd(_aIteTempPV,{"C6_OBSFISC", VS3->VS3_OBSFIS					,Nil})
			endif
			if SC6->(FieldPos("C6_OBSFCMP")) > 0 .AND. (VS3->(FieldPos("VS3_OBSFCP")) > 0 .and. !Empty(VS3->VS3_OBSFCP) )
				aAdd(_aIteTempPV,{"C6_OBSFCMP", VS3->VS3_OBSFCP					,Nil})
			endif
			If SC6->(FieldPos("C6_XORCVS3")) > 0
				aAdd(_aIteTempPV,{"C6_XORCVS3" , VS3->VS3_NUMORC 				,Nil})
			Endif
			// NT 2021.004 v1.21
			If ( ExistBlock("OXX004AIPV") )
				_aIteTempPV := ExecBlock("OXX004AIPV",.f.,.f.,{_aIteTempPV})
			EndIf
			// CUSTOMIZACAO DO ITEM DO PEDIDO DE VENDA MATA410
			If ( ExistBlock("OX004AIP") )
				_aIteTempPV := ExecBlock("OX004AIP",.f.,.f.,{_aIteTempPV})
			EndIf
			aAdd(_aItePv,aClone(_aIteTempPV))
			VS3->(DBSkip())
		Enddo

		_nRegVS1 := VS1->(Recno())  //para garantir que esta no mesmo orÁamento
		//VS1_RESERV -> Reserva pe√ßa?
		//VS1_RESERV == "0" -> Nao
		//VS1_RESERV == "1" -> Sim
		Reclock("VS1",.f.)
		If _lExisteReserva .And. VS1->VS1_RESERV <> "1"
			VS1->VS1_RESERV := "1"
		ElseIf !_lExisteReserva .And. VS1->VS1_RESERV <> "0"
			VS1->VS1_RESERV := "0"
		Endif
		VS1->(MsUnlock())

		// PE ANTES DE DESRESERVAR O ITEM
		If  ExistBlock("OX04RESITE")       // O B S O L E T O
			If !_lJob
				_oSay:SetText("Aguarde Preparando Pedidos PE OX04RESITE ... Hora: "+Time() )
				ProcessMessage()
			Endif 	
			VS1->(DbGoto(_nRegVS1))
			If !ExecBlock("OX04RESITE",.F.,.F.,{VS1->VS1_NUMORC})
				Aadd(_aMsg,"Orcamento "+AllTrim(VS1->VS1_NUMORC)+" com problemas PE OX04RESITE")
				Break
			Endif
		Endif
		If ExistBlock("OX004RIT")
			If !_lJob
				_oSay:SetText("Aguarde Preparando Pedidos PE OX004RIT ... Hora: "+Time() )
				ProcessMessage()
			Endif 	
			VS1->(DbGoto(_nRegVS1))
			If !ExecBlock("OX004RIT",.F.,.F.,{VS1->VS1_NUMORC})
				Aadd(_aMsg,"Orcamento "+AllTrim(VS1->VS1_NUMORC)+" com problemas PE OX004RIT")
				Break
			Endif
		Endif
		//Retirar as reservas
		VS1->(DbGoto(_nRegVS1))
		//OX004COND()
		If _lReserva .And. _lExisteReserva
			If !_lJob
				_oSay:SetText("Aguarde Retirando Reserva ... Hora: "+Time() )
				ProcessMessage()
			Endif 	
			if VS1->(FieldPos("VS1_RESERV")) > 0 .and. VS1->VS1_RESERV == "1"
				HeaderP    		:= {} 						// Variavel utilizada na OX001RESITE
				_aReservaCAOA 	:= {VS1->VS1_NUMORC,.F.}	// Variavel utilizada no PE OX001RES
				_cDocto 		:= VS1->(OX001RESITE(VS1->VS1_NUMORC, .F.))
				if Empty(_cDocto) .Or. _cDocto == "NA"
					Aadd(_aMsg,"Orcamento "+AllTrim(VS1->VS1_NUMORC)+" Nao foi possivel retirar a reserva")
					Break
				Endif
				_cObs := "Retirado Reserva para faturamento dos produtos referente Orcamento "+VS1->VS1_NUMORC+" documento "+_cDocto
				Aadd(_aObsVS1, _cObs)
			Endif
			//Caso onde Nao sao marcados os controles de Reserva
		Elseif  At("R",OI001GETFASE(VS1->VS1_NUMORC)) != 0 .or. At("T",OI001GETFASE(VS1->VS1_NUMORC)) != 0
			If !_lJob
				_oSay:SetText("Aguarde Retirando Reserva ... Hora: "+Time() )
				ProcessMessage()
			Endif 	
			aHeaderP    	:= {} 							// Variavel ultilizada na OX001RESITE
			_aReservaCAOA 	:= {VS1->VS1_NUMORC,.F.}	// Variavel utilizada no PE OX001RES
			_cDocto := VS1->(OX001RESITE(VS1->VS1_NUMORC, .F.))
			if Empty(_cDocto) .Or. _cDocto == "NA"
				//Aadd(_aMsg,"Orcamento "+AllTrim(VS1->VS1_NUMORC)+" Nao foi possivel retirar a reserva para documentos com fase R ou T")
				//Break  //neste caso Nao vou deixar abortar pois pode Nao existir a reserva
			Else
				_cObs := "[ZPECF036] Retirado Reserva para faturamento dos produtos referente Orcamento "+VS1->VS1_NUMORC+" documento "+_cDocto+" com Orcamentos com Status [R|T]"
				Aadd(_aObsVS1, _cObs)
			Endif
		Endif

		VS1->(DbGoto(_nRegVS1))
		_nValFre 	+= VS1->VS1_VALFRE
		_nValDes 	+= VS1->VS1_DESACE
		_nValTot 	+= VS1->VS1_VTOTNF
		_nValDup 	+= VS1->VS1_VALDUP
		_nValSeg 	+= VS1->VS1_VALSEG
		_nValST  	+= VS1->VS1_ICMRET
		_nValIPI 	+= VS1->VS1_VALIPI
		_nDESACE 	+= VS1->VS1_DESACE
		//Guardar pesos acumulado para o cabe√ßalho
		If VS1->(Fieldpos('VS1_PESOB')) > 0 // Se possui o update dos novos campos processa
			_nPESOL += VS1->VS1_PESOL
			_nPESOB += VS1->VS1_PESOB
			_nVOL1 	+= VS1->VS1_VOLUM1
			_nVOL2 	+= VS1->VS1_VOLUM2
			_nVOL3 	+= VS1->VS1_VOLUM3
			_nVOL4 	+= VS1->VS1_VOLUM4
		EndIf
	Next
		
	//Se gera Pedido de Venda, verifica se tem estoque disponivel  #
	//para atender o pedido                                        #
	If !_lJob
		_oSay:SetText("Aguarde Verificando orÁamento ... Hora: "+Time() )
		ProcessMessage()
	Endif 	

	if GetMV("MV_ESTNEG") <> "S"
		if OFXFA0034_AlgumaPecaSemSaldo(aOrcs, .F.)
			Aadd(_aMsg,"Existem Orcamentos sem saldo para faturamento para o picking "+_cPicking)
			Break
		Endif
	EndIf

	//Pego o ultimo Orcamento para referenciar no SC5 cabe√ßalho
	VS1->(DbGoto(_nRegVS1))
	//Carrega Cabe√ßalho
	_aVendedores := {{VS1->VS1_CODVEN,0},{VS1->VS1_CODVE2,0},{VS1->VS1_CODVE3,0},{VS1->VS1_CODVE4,0},{VS1->VS1_CODVE5,0}}
	SA3->(DBSetOrder(1))
	For _nCount := 1 to 5
		If !Empty(_aVendedores[_nCount,1])
			SA3->(DBSeek(FwXFilial("SA3")+_aVendedores[_nCount,1]))
			_aVendedores[_nCount,2] := SA3->A3_COMIS
		Endif
	Next

	//Nic Lima 05/02/2024 - GAP098 - Alinhado com Juarez e DAC.
	//Deve ser mantida a condi√ß√£o de pagamento original do Orcamento.
	//_cTipPag := RetCondVei()   //Condi√ß√£o de Pagamento
	_cTipPag := VS1->VS1_FORPAG  //Condi√ß√£o de Pagamento
	aAdd(_aCabPV,{"C5_TIPO"   , "N"					,Nil})
	aAdd(_aCabPV,{"C5_CLIENTE", VS1->VS1_CLIFAT  	,Nil})
	aAdd(_aCabPV,{"C5_LOJACLI", VS1->VS1_LOJA  		,Nil})
	If ( VS1->(FieldPos("VS1_TIPCLI")) > 0 .And. !Empty(VS1->VS1_TIPCLI) )
		aAdd(_aCabPV,{"C5_TIPOCLI",VS1->VS1_TIPCLI 	,Nil})
	Else
		aAdd(_aCabPV,{"C5_TIPOCLI",SA1->A1_TIPO		,Nil})
	Endif
	aAdd(_aCabPV,{"C5_TRANSP" , VS1->VS1_TRANSP  	,Nil})
	aAdd(_aCabPV,{"C5_CONDPAG", _cTipPag			,Nil})
	aAdd(_aCabPV,{"C5_VEND1"  , _aVendedores[1,1]	,Nil})
	aAdd(_aCabPV,{"C5_COMIS1" , _aVendedores[1,2] 	,Nil})
	aAdd(_aCabPV,{"C5_VEND2"  , _aVendedores[2,1]	,Nil})
	aAdd(_aCabPV,{"C5_COMIS2" , _aVendedores[2,2]	,Nil})
	aAdd(_aCabPV,{"C5_VEND3"  , _aVendedores[3,1]	,Nil})
	aAdd(_aCabPV,{"C5_COMIS3" , _aVendedores[3,2]	,Nil})
	aAdd(_aCabPV,{"C5_VEND4"  , _aVendedores[4,1]	,Nil})
	aAdd(_aCabPV,{"C5_COMIS4" , _aVendedores[4,2]	,Nil})
	aAdd(_aCabPV,{"C5_VEND5"  , _aVendedores[5,1]	,Nil})
	aAdd(_aCabPV,{"C5_COMIS5" , _aVendedores[5,2]	,Nil})
	aAdd(_aCabPV,{"C5_EMISSAO", ddatabase         	,Nil})
	if VS1->(FieldPos("VS1_MENNOT")) > 0
		aAdd(_aCabPV,{"C5_MENNOTA", VS1->VS1_MENNOT ,Nil})
		aAdd(_aCabPV,{"C5_MENPAD" , VS1->VS1_MENPAD ,Nil})
	endif
	aAdd(_aCabPV,{"C5_MOEDA"  , 1                	,Nil}) // Moeda
	If !Empty(_cBanco) // Caso exista a informa√ß√£o do banco
		aAdd(_aCabPV,{"C5_BANCO"  , _cBanco   		,Nil})
	Else
		aAdd(_aCabPV,{"C5_BANCO"  , VS1->VS1_CODBCO	,Nil})
	EndIf
	aadd(_aCabPV,{"C5_DESPESA", _nDESACE   			,Nil}) // Despesas na Venda a Integrar na NF
	aadd(_aCabPV,{"C5_FRETE"  , _nVALFRE   			,Nil}) // Despesas na Venda a Integrar na NF
	aadd(_aCabPV,{"C5_SEGURO" , _nVALSEG   			,Nil}) // Despesas na Venda a Integrar na NF
	aadd(_aCabPV,{"C5_TPFRETE", VS1->VS1_PGTFRE   	,Nil})
	If VS1->(Fieldpos('VS1_PESOB')) > 0 // Se possui o update dos novos campos processa
		aAdd(_aCabPV, {"C5_PESOL"  , _nPESOL  		,Nil})
		aAdd(_aCabPV, {"C5_PBRUTO" , _nPESOB  		,Nil})
		aAdd(_aCabPV, {"C5_VEICULO", VS1->VS1_VEICUL,Nil})
		aAdd(_aCabPV, {"C5_VOLUME1", _nVOL1 		,Nil})
		aAdd(_aCabPV, {"C5_VOLUME2", _nVOL2 		,Nil})
		aAdd(_aCabPV, {"C5_VOLUME3", _nVOL3 		,Nil})
		aAdd(_aCabPV, {"C5_VOLUME4", _nVOL4 		,Nil})
		aAdd(_aCabPV, {"C5_ESPECI1", VS1->VS1_ESPEC1,Nil})
		aAdd(_aCabPV, {"C5_ESPECI2", VS1->VS1_ESPEC2,Nil})
		aAdd(_aCabPV, {"C5_ESPECI3", VS1->VS1_ESPEC3,Nil})
		aAdd(_aCabPV, {"C5_ESPECI4", VS1->VS1_ESPEC4,Nil})
	EndIf
	If SC5->(FieldPos("C5_NATUREZ")) <> 0
		If !Empty(VS1->VS1_NATURE)
			_cNatureza := VS1->VS1_NATURE
		Else 
			_cNatureza := AllTrim(SuperGetMV( "CMV_WSR005"  ,,"1201"))  //Parametro Natureza Rede Caoa                      
		Endif 
		aAdd(_aCabPV,{"C5_NATUREZ" , _cNatureza ,Nil } ) // Natureza no Pedido
	EndIf
	If SC5->(FieldPos("C5_INDPRES")) > 0 .and. ( VS1->(FieldPos("VS1_INDPRE")) > 0 .and. !Empty(VS1->VS1_INDPRE) )
		aAdd(_aCabPV, {"C5_INDPRES",  VS1->VS1_INDPRE ,Nil}) //Presenca do Comprador
	Endif
	If SC5->(FieldPos("C5_NTEMPEN")) > 0 .And. ( VS1->(FieldPos("VS1_NTEMPE")) > 0 .and. !Empty(VS1->VS1_NTEMPE) )
		aAdd(_aCabPV, {"C5_NTEMPEN",  VS1->VS1_NTEMPE ,Nil}) // Nt Empenho
	EndIf
	If SC5->(FieldPos("C5_CODA1U")) > 0 .and. ( VS1->(FieldPos("VS1_CODA1U")) > 0 .and. !Empty(VS1->VS1_CODA1U) )
		aAdd(_aCabPV, {"C5_CODA1U",  VS1->VS1_CODA1U ,Nil})
	Endif
	//INCLUIDO NUMERO PICKING GAP522  22/01/2026	DAC
	If SC5->(FieldPos("C5_XPICKI")) > 0 
		aAdd(_aCabPV, {"C5_XPICKI",  _cPicking ,Nil})
	Endif

	//Necess√°rio pois os PEs tratam privates
	Private aCabPV 		:= _aCabPV
	Private aItePv 		:= _aItePv

	//Pego o ultimo Orcamento para a referenciar no SC5 cabe√ßalho
	// PE ANTES DA MONTAGEM DO PEDIDO DE VENDA
	If ExistBlock("OXX004AMPV") // O B S O L E T O
		If !_lJob
			_oSay:SetText("Aguarde Preparando Pedidos PE OXX004AMPV ... Hora: "+Time() )
			ProcessMessage()
		Endif 	

		VS1->(DbGoto(_nRegVS1))
		If !ExecBlock("OXX004AMPV",.f.,.f.)
			Aadd(_aMsg,"Retorno PE OXX004AMPV Nao esta permitindo faturamento")
			Break
		Endif
	Endif

	//Pego o ultimo Orcamento para a referenciar no SC5 cabe√ßalho
	if ExistBlock("OX004AMP")
		If !_lJob
			_oSay:SetText("Aguarde Preparando Pedidos PE OX004AMP ... Hora: "+Time() )
			ProcessMessage()
		Endif 	

		VS1->(DbGoto(_nRegVS1))
		if !ExecBlock("OX004AMP",.f.,.f.)
			Aadd(_aMsg,"Retorno PE OX004AMP Nao esta permitindo faturamento")
			Break
		Else
			_aCabPV 	:= aCabPV
			_aItePv		:= aItePv
		Endif
	Endif

	// PE ANTES DA GERACAO DO PEDIDO DE VENDA
	if ExistBlock("OXX004APV")
		If !_lJob
			_oSay:SetText("Aguarde Preparando Pedidos PE OXX004APV ... Hora: "+Time() )
			ProcessMessage()
		Endif 	
	
		//Pego o ultimo Orcamento par a referenciar no SC5 cabe√ßalho
		VS1->(DbGoto(_nRegVS1))
		if !ExecBlock("OXX004APV",.f.,.f.,)
			Aadd(_aMsg,"Retorno PE OXX004APV Nao esta permitindo faturamento")
			Break
		Else
			_aCabPV 	:= aCabPV
			_aItePv		:= aItePv
		Endif
	Endif

	if ExistBlock("OX004APV")
		If !_lJob
			_oSay:SetText("Aguarde Preparando Pedidos PE OX004APV ... Hora: "+Time() )
			ProcessMessage()
		Endif 	

		//Pego o ultimo Orcamento par a referenciar no SC5 cabe√ßalho
		VS1->(DbGoto(_nRegVS1))
		if !ExecBlock("OX004APV",.f.,.f.,{@_aCabPV, @_aItePv})
			Aadd(_aMsg,"Retorno PE OX004APV Nao esta permitindo faturamento")
			Break
		Else
			_aCabPV 	:= aCabPV
			_aItePv		:= aItePv
		Endif
	Endif

	If !_lJob
		_oSay:SetText("Aguarde Gerando Pedidos ... Hora: "+Time() )
		ProcessMessage()
	Endif 	

	//Grava VS9                                                                 #
	nVS9Seq := 0
	//OX0040035_CondicaoPagamento(cCond,nOpc
	AaDD(_aVS9, {VS1->VS1_NUMORC, "DP", _nValDup, dDataBase})
	//INCLUIR VS9
	_cTipo := "DP"
	VS9->(DbSetOrder(1))  //
	VS9->(reclock("VS9",.T.))
	VS9->VS9_FILIAL := FwXFilial("VS9")
	VS9->VS9_NUMIDE := VS1->VS1_NUMORC
	VS9->VS9_SEQUEN := STRZERO(1,TamSX3("VS9_SEQUEN")[1])
	VS9->VS9_DATPAG := dDataBase
	VS9->VS9_VALPAG := _nValDup
	VS9->VS9_TIPPAG := _cTipo
	VS9->VS9_ENTRAD := "N"
	VS9->(MsUnlock())

	//Pego o ultimo Orcamento par a referenciar no SC5 cabe√ßalho
	VS1->(DbGoto(_nRegVS1))
	//INCLUIDO NUMERO PICKING GAP522  22/01/2026	DAC
	ZPECFTONEG(@_aCabPV, _cPicking) // Carrega negociacao quando condicao de pagamento do tipo 9 ou A verifica VS9

	If !_lJob
		_oSay:SetText("Aguarde Gerando Pedidos ... Hora: "+Time() )
		ProcessMessage()
	Endif 	

	// CHAMADA DO MATA410 COM OS DADOS DA INTEGRACAO #
	Private lMsErroAuto 	:= .F.	// vari√°vel que define que o help deve ser gravado no arquivo de log e que as informa√ß√µes est√£o vindo √† partir da rotina autom√°tica.
	//Private lMsHelpAuto 	:= .T.  // for√ßa a gravacao das informa√ß√µes de erro em array para manipula√ß√£o da gravacao ao inv√©s de gravar direto no arquivo tempor√°rio
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog

	MSExecAuto({|x,y,z|Mata410(x,y,z)},_aCabPV,_aItePv,3)
	If lMsErroAuto
		_cErro := "[ZPECFTORC] Problemas no execauto Mata410" + CRLF
		// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
		_aError := GetAutoGRLog()
		For _nPos := 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))
				_cErro	+= 	AllTrim(_aError[_nPos]) + CRLF
			EndIf
		Next _nPos
		Aadd(_aMsg,_cErro)
		Break
	EndIf

	If !_lJob
		_oSay:SetText("Aguarde Liberando Pedidos ... Hora: "+Time() )
		ProcessMessage()
	Endif 
	//Fazer a Liberacao dos Pedidos
	_lCredito := .T.
	_lEstoque := .T.
	_lLiber   := .T.
	_lTransf  := .T.

	SC9->(dbSetOrder(1))
	SC6->(dbSetOrder(1))
	SC6->(dbSeek(FwXFilial("SC6") + SC5->C5_NUM + "01"))
	While !SC6->(Eof()) .and. SC6->C6_FILIAL == FwXFilial("SC6") .and. SC6->C6_NUM == SC5->C5_NUM
		If !SC9->(dbSeek(FwXFilial("SC9")+SC5->C5_NUM+SC6->C6_ITEM))
			_nQtdLib := SC6->C6_QTDVEN
			_nQtdLib := MaLibDoFat(SC6->(RecNo()),_nQtdLib,@_lCredito,@_lEstoque,.F.,(!_lESTNEG),_lLiber,_lTransf)
		EndIf
		SC6->(dbSkip())
	Enddo
	_cPedido := SC5->C5_NUM
	//Atualizar a cotacao
	_cObs := "Criado Pedido de Vendas "+_cPedido + CRLF
	If Len(_aObsVS1)
		For _nPos := 1 To Len(_aObsVS1)
			_cObs += _aObsVS1[_nPos] + CRLF
		Next
	Endif
	_cObs += "Liberado Pedido de Venda "+_cPedido + CRLF
	For _nPos := 1 To Len(_aOrcs)
		VS1->(DbGoto(_aOrcs[_nPos]))
		VS1->(RecLock("VS1",.f.))
		VS1->VS1_OBSAGL	:= Upper(_cObs) + CRLF + VS1->VS1_OBSAGL
		VS1->(MsUnlock())
	Next
	_lRet := .T.

End Sequence
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
//Garanto que tera um numero de picking para atualizar
Return _lRet




/*/{Protheus.doc} ZPECF036FT
Gerar nota fiscal
@author     DAC - Denilso CAOA
@since      20/08/2023
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036FT(_cPedido, _cPicking, _cNota, _cSerie, _cTitulo, _aOrcs, _aVS9, _lJob, _aMsg, _oSay)
Local _cAliasPesq 	:= GetNextAlias()										As Character
Local _cCliente 	:= ""													As Character												
Local _cLoja		:= ""													As Character
Local _cAtuGerFin	:= ""													As Character
Local _cModBkp 		:= cModulo												As Character
Local _cPrefBAL 	:= GetNewPar("MV_PREFBAL","BAL")						As Character
Local _cTipPer     	:= Left(Alltrim(GetNewPar("MV_TIPPER","TP"))+space(3),Len(SE1->E1_TIPO))   As Character  // Tipo de Titulo Provisorio
Local _cSerieHYU 	:= Alltrim(SuperGetmv("ZCD_FAT001",.F.,"")) 			As Character	//Serie HYU (Franco)	
Local _cSerieCHE 	:= Alltrim(SuperGetmv("ZCD_FAT002",.F.,"")) 			As Character	//Serie Che (Franco)	
Local _cSerieSBR 	:= Alltrim(SuperGetmv("ZCD_FAT003",.F.,"")) 			As Character	//Serie SBR (Franco)	
Local _cSerieCGN 	:= Alltrim(SuperGetmv("ZCD_FAT011",.F.,"")) 			As Character	//Serie CGN (Franco)	
Local _c1DUPNAT     := GetMV("MV_1DUPNAT")									As Character
Local _cFilFRocha  	:= AllTrim(SuperGetMV("CMP_FIL301",,  "2010033001"))	As Character
Local _cNaturezaSA1	:= ""													As Character			
Local _cPrefNF																As Character	
Local _cPrefAnt																As Character
Local _cMens																As Character
Local _cQuery																As Character

Local _nRegVS1   	:= _aOrcs[1]  											As Numeric 		//posicionar no primeiro Orcamento
Local _nPrcVen		:= 0													As Numeric
Local _nModBkp 		:= nModulo												As Numeric
Local _nPos																	As Numeric	
Local _nRegSA1																As Numeric
Local _nStatus																As Numeric
Local _nRegSC5																As Numeric						
Local _nRegSF2																As Numeric
Local _nRegSE4																As Numeric

Local _lRet 		:= .F.													As Logical
Local _lMostraCtb															As Logical
Local _lAglutCtb															As Logical
Local _lCtbOnLine															As Logical
Local _lCtbCusto															As Logical
Local _lReajuste															As Logical
Local _lFinanceiro															As Logical

Local _aPvlNfs		:= {}													As Array

Default _cPedido:= ""
Default _cNota 	:= ""
Default _cSerie	:= ""

Begin Sequence
	If !_lJob
		_oSay:SetText("Aguarde Gerando Nota Fiscal ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	If Empty(_cPedido)
		Aadd(_aMsg, "Pedido Nao informado para faturamento picking "+_cPicking+", comunicar ADM SISTEMAS")
		Break
	Endif

	If !_lJob
		_oSay:SetText("Aguarde Gerando Nota Fiscal ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	VS1->(DbGoto(_nRegVS1))
	SA1->(DbSetOrder(1))
	SC5->(DbSetOrder(1))
	SC6->(DbSetOrder(1))
	SE4->(DbSetOrder(1)) //E4_FILIAL
	SB1->(DbSetOrder(1))
	SB2->(DbSetOrder(1))
	SF4->(DbSetOrder(1))
	SC9->(DbSetOrder(2)) //C9_FILIAL+C9_CLIENTE+C9_LOJA+C9_PEDIDO+C9_ITEM
	If _cPedido <> SC5->C5_NUM
		If !SC5->(DbSeek(FwXFilial("SC5")+_cPedido))
			Aadd(_aMsg, "Nao localizado Pedido "+_cPedido+" para faturamento")
			Break
		Endif
	Endif
	_nRegSC5 := SC5->(Recno())

	SA1->(DBSeek(FwXFilial("SA1")+VS1->VS1_CLIFAT+VS1->VS1_LOJA))
	_nRegSA1		:= SA1->(Recno())
	_cNaturezaSA1 	:= SA1->A1_NATUREZ //Guardo a Narureza SA1
	_lPeriodico 	:= .F.
	If SA1->A1_COND == VS1->VS1_FORPAG .And. !Empty(SA1->A1_COND)
		_lPeriodico := .t.
	Endif
	// Altera natureza para gerar o titulo na natureza correta ...
	If !(Alltrim(SE4->E4_TIPO) $ "A.9")
		If !Empty(VS1->VS1_NATURE)
			If _c1DUPNAT == "SA1->A1_NATUREZ" .and. SA1->A1_NATUREZ <> VS1->VS1_NATURE
				SA1->(RecLock("SA1",.f.))
				SA1->A1_NATUREZ := VS1->VS1_NATURE
				SA1->(MsUnLock())
			EndIf
		Endif
	Endif

	//Carregar perguntas
	Pergunte("MT460A",.F.)
	_lMostraCtb := MV_PAR01 == 1
	_lAglutCtb  := MV_PAR02 == 1
	_lCtbOnLine := MV_PAR03 == 1
	_lCtbCusto  := MV_PAR04 == 1
	_lReajuste  := MV_PAR05 == 1
	_cCliente 	:= SC5->C5_CLIENTE
	_cLoja		:= SC5->C5_LOJACLI

	If !_lJob
		_oSay:SetText("Aguarde Liberando Pedido ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	SC6->(DbGotop())
	If !SC6->( DbSeek(FwXFilial('SC6') + _cPedido) )
		Aadd(_aMsg, "Itens do Pedido "+_cPedido+" nao localizado para faturamento picking "+_cPicking)
		Break
	Endif

	While SC6->( !Eof() ) .AND. SC6->C6_FILIAL == FwXFilial("SC6") .And.  SC6->C6_NUM ==  _cPedido
		If !SC9->( DbSeek( FwXFilial('SC9') + _cCliente + _cLoja + SC6->C6_NUM + SC6->C6_ITEM) )
			Aadd(_aMsg, "Pedido "+_cPedido+" Nao esta Liberados Para Faturamento picking "+_cPicking)
			Break
		Endif
		// Posiciona na condicao de pagamento
		SE4->( DbSeek(FwXFilial('SE4') + SC5->C5_CONDPAG) )
		_nRegSE4 := SE4->(Recno())
		// Posiciona no produto
		SB1->( DbSeek(FwXFilial('SB1') + SC6->C6_PRODUTO) )
		// Posiciona no saldo em estoque
		SB2->( DbSeek(FwXFilial('SB2') + SC6->C6_PRODUTO + SC6->C6_LOCAL) )
		// Posiciona no TES
		SF4->( DbSeek(FwXFilial('SF4') + SC6->C6_TES) )
		// Converte o valor unitario em Reais quando pedido em outra moeda
		_nPrcVen := SC9->C9_PRCVEN
		//INDICAR SE USA FINACEIRO
		If SF4->F4_DUPLIC == "S"
			If Alltrim(SE4->E4_TIPO)=="A"
				_cAtuGerFin := "0"
			Else
				_cAtuGerFin := "1"
			Endif
		Endif

		// Monta array para gerar a nota fiscal
		Aadd(_aPvlNfs,{	SC9->C9_PEDIDO	,;  //01
						SC9->C9_ITEM	,;  //02
						SC9->C9_SEQUEN	,;  //03
						SC9->C9_QTDLIB	,;  //04
						_nPrcVen		,;  //05
						SC9->C9_PRODUTO	,;  //06
						.F.				,;  //07
						SC9->(RecNo())	,;  //08
						SC5->(RecNo())	,;  //09
						SC6->(RecNo())	,;  //10
						SE4->(RecNo())	,;  //11
						SB1->(RecNo())	,;  //12
						SB2->(RecNo())	,;  //13
						SF4->(RecNo())	,;  //14
						SC6->C6_LOCAL	,;  //15
						1				,;  //16
						SC9->C9_QTDLIB2	}	)
		SC6->( DBSkip() )
	EndDo
	nModulo := 5
	cModulo := "FAT"
	_cSerie := ""
	//In√≠cio - OneGate001 - nova empresa 90 | HMB
	//If ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Franco da Rocha | Caoa
	If ( AllTrim(FWCodFil()) $ _cFilFRocha ) //FRANCO DA ROCHA GAP474
		If VS1->VS1_XMARCA $ "HYU"
			_cSerie := AllTrim(_cSerieHYU)
		ElseIf VS1->VS1_XMARCA $ "CHE"
			_cSerie := AllTrim(_cSerieCHE)
		ElseIf VS1->VS1_XMARCA $ "SBR"
			_cSerie := AllTrim(_cSerieSBR)
		ElseIf VS1->VS1_XMARCA $ "CGN"
			_cSerie := AllTrim(_cSerieCGN)
		Endif
	//ElseIF ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) //Empresa Franco da Rocha | HMB Hyundai
	//	_cSerie := AllTrim(_cSerieHYU) //Apenas HYU
	Endif	
	//Fim - OneGate001 - nova empresa 90 | HMB
		
	If Empty(_cSerie)
		Aadd(_aMsg, "Problemas com Serie nao foi possivel faturar picking "+_cPicking)
		Break
	Endif

	If !_lJob
		_oSay:SetText("Aguarde Gerando Nota Fiscal ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	Private lMsErroAuto 	:= .F.	// vari√°vel que define que o help deve ser gravado no arquivo de log e que as informa√ß√µes est√£o vindo √† partir da rotina autom√°tica.
	//Private lMsHelpAuto 	:= .T.  // for√ßa a gravacao das informa√ß√µes de erro em array para manipula√ß√£o da gravacao ao inv√©s de gravar direto no arquivo tempor√°rio
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	_cNota := MaPvlNfs( _aPvlNfs,;         //1
						_cSerie,;			 //2
						(mv_par01 == 1),; //3
						(mv_par02 == 1),; //4
						(mv_par03 == 1),; //5
						(mv_par04 == 1),; //6
						.F.,;					//7
						0,;					//8
						0,; 					//9
						.T.,;					//10
						.F.,;					//11
						,;          		//12
						{ |x| OX100VS9E1(x,_cPrefBal,(SE4->E4_TIPO == "9"),_lPeriodico,_cTipPer) } ,;  //13
						,;          		//14
						,;          		//15
						,)          		//16
	If lMsErroauto
		_cErro := "[ZPECFTORC] Problemas no execauto MaPvlNfs para picking "+_cPicking + CRLF
		// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
		_aError := GetAutoGRLog()
		For _nPos := 1 To Len(_aError)
			If !Empty((AllTrim(_aError[_nPos])))
				_cErro	+= 	AllTrim(_aError[_nPos]) + CRLF
			EndIf
		Next
		AAdd(_aMsg,_cErro)
		Break
	EndIf

	_cNota 		:= PadR(_cNota		,TAMSX3("F2_DOC")[1])
	_cSerie 	:= PadR(_cSerie		,TAMSX3("F2_SERIE")[1])
	_cCliente 	:= PadR(_cCliente	,TAMSX3("F2_CLIENTE")[1])
	_cLoja 		:= PadR(_cLoja		,TAMSX3("F2_LOJA")[1])
	If Empty(_cNota)
		_cMens := "Problema ocorrido na gravacao da Not Fiscal de Saida verificar tabelas relacionadas com processo, picking "+_cPicking
		Aadd(_aMsg, _cMens)
		Break
	Endif
	SF2->(dbSetOrder(1))	//F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO
	If !(SF2->( dbSeek( FwXFilial("SF2") + _cNota + _cSerie + _cCliente + _cLoja ) ))
		_cMens := "Problema ocorrido na gravacao da Nota Fiscal de Saida "+_cNota +" serie "+ _cSerie+". Nota Fiscal ja cadastrada, mas nao foi gerada Nota Fiscal para o pedido "+_cPedido+" referente ao picking "+_cPicking
		Aadd(_aMsg, _cMens)
		Break
	EndIf

	// DEPOIS DA GERACAO DA NOTA FISCAL
	if ExistBlock("OX004DNF")
		if !ExecBlock("OX004DNF",.f.,.f.)
			Aadd(_aMsg, "Problemas ocorridos com Ponto de Entrada OX004DNF, referente ao picking "+_cPicking+" NFe "+_cNota +" serie "+ _cSerie)
			Break
		Endif
	Endif
	//Atualizar dados da nota no VS1
	For _nPos := 1 to Len(_aOrcs)
		VS1->(DbGoto(_aOrcs[_nPos]))
		Reclock("VS1",.f.)
		VS1->VS1_NUMNFI	:= _cNota
		VS1->VS1_SERNFI := _cSerie
		VS1->(MsUnlock())
	Next

	//Gravar dados da nova
	Reclock("SF2",.f.)
	_cPrefAnt 		:= SF2->F2_PREFIXO
	SF2->F2_PREFORI := _cPrefBAL
	_cPrefNF 		:= &(GetNewPar("MV_1DUPREF","cSerie"))
	SF2->F2_PREFIXO := _cPrefNF
	SF2->(MsUnLock())
	_nRegSF2 := SF2->(RecNo())
	//Atualizar o financeiro caso crie
	_cTitulo := SF2->F2_DUPL
	//Caso Nao tenha o titulo significa que Nao era para a geracao do titulo
	If !Empty(_cTitulo)
		BeginSql Alias _cAliasPesq //Define o nome do alias tempor√°rio
		SELECT 	ISNULL(SE1.R_E_C_N_O_,0) NREGSE1
			FROM  	%Table:SE1% SE1
			WHERE 	SE1.E1_FILIAL 	= %xFilial:SE1%
				AND SE1.E1_PREFIXO 	= %Exp:_cPrefAnt%
				AND SE1.E1_NUM		= %Exp:_cTitulo%
				AND SE1.%notDel%
		EndSql
		While (_cAliasPesq)->(!Eof())
			SE1->(DbGoto((_cAliasPesq)->NREGSE1))
			If RecLock("SE1",.F.)
				SE1->E1_PREFIXO := SF2->F2_PREFIXO
				SE1->E1_PREFORI := SF2->F2_PREFORI
				if _lPeriodico
					SE1->E1_TIPO := _cTipPer // MV_TIPPER - Tipo de Titulo Provisorio
				Endif
				SE1->(MsUnLock())
			Endif
			(_cAliasPesq)->(DbSkip())
		EndDo
		// Acerta E1_TITPAI para titulos gerados por condicao de pagamento padrao ...
		If FindFunction("OX100E1TITPAI")
			If !OX100E1TITPAI(aTitSE1)
				_cMens := "Problema ocorrido na gravacao Financeiro titulo PAI [OX100E1TITPAI] ref. Nota Fiscal de Saida "+_cNota +" serie "+ _cSerie+". nao foi gerada Nota Fiscal e pedido "+_cPedido+" para o Picking "+_cPicking
				Aadd(_aMsg, _cMens)
				Break
			EndIf
		EndIf
	Endif

	//# Geracao dos Titulos                                          #
	VS1->(DbGoto(_nRegVS1))
	_lFinanceiro :=  ZPEFF036FN(_cPicking, VS1->VS1_NUMNFI, VS1->VS1_SERNFI, _nRegSC5, _nRegSF2, _nRegSE4, _aOrcs, _aVS9, _lJob, @_aMsg, @_oSay)
	If !_lFinanceiro
		_cMens := "Nao foi possivel gerar Financeiro para a Nota "+_cNota+" Serie "+_cSerie+" referente ao picking "+_cPicking
		Aadd(_aMsg, _cMens)
		Break
	Endif
	//Atualizar o financeiro caso crie
	_cTitulo := SF2->F2_DUPL
	//Baixa titulos a vista, Nao esta validando retorno pois caso Nao consiga baixar deve continuar com processo
	ZPECF036BX(_cNota, @_aMsg, _lJob, _oSay)
	If !_lJob
		_oSay:SetText("Aguarde atualizando orcamento ... Hora: "+Time() )
		ProcessMessage()
	Endif 
	
	If VS1->(FieldPos("VS1_GERFIN")) > 0
		For _nPos := 1 to Len(_aOrcs)
			VS1->(DbGoto(_aOrcs[_nPos]))
			Reclock("VS1",.f.)
			VS1->VS1_GERFIN := IIf(_lFinanceiro,"1","0")
			VS1->(MsUnlock())
			// Se foi possivel gerar financeiro, vamos excluir todos os registros de logs ja gravados
			If _lFinanceiro
				// Exclui os LOGS gerados no momento do faturamento
				_cQuery := "DELETE FROM "+ RetSqlName("VQL")
				_cQuery += " WHERE VQL_FILIAL = '"+FwXFilial("VQL")+"' "
				_cQuery += "   AND VQL_AGROUP = 'OFIXX004' "
				_cQuery += "   AND VQL_FILORI = '" 	+ VS1->VS1_FILIAL + "' "
				_cQuery += "   AND VQL_TIPO = 'VS1-" + VS1->VS1_NUMORC + "'"
				_cQuery += "   AND D_E_L_E_T_ = ' '"
				_nStatus := TcSqlExec(_cQuery)
				If (_nStatus < 0)
					_cMens := "Nao foi possivel atualizar LOGS gerados no momento do faturamento para a Nota "+_cNota+" Serie "+_cSerie+" referente ao picking "+_cPicking
					Aadd(_aMsg, _cMens)
				Endif
			Endif
		Next _nPos
	EndIf
	//Reposiciono no primeiro VS1
	VS1->(DbGoto(_nRegVS1))
	//Atualizo retorno para verdadeiro
	_lRet := .T.

End Sequence
nModulo := _nModBkp
cModulo := _cModBkp
//Verificar se a natureza SA1 foi alterada
SA1->(DbGoto(_nRegSA1))
If !Empty(_cNaturezaSA1) .And. SA1->A1_NATUREZ	<> _cNaturezaSA1
	SA1->(RecLock("SA1",.f.))
	SA1->A1_NATUREZ := _cNaturezaSA1
	SA1->(MsUnLock())
Endif
//apagar arquivo temporario
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet



///////////////////////////////////////////////////////
/*/{Protheus.doc}  ZPEFF036FN
Funcao responsavel por gerar o Financeiro 
@author 	DAC - Denilso CAOA
@since 
@version 1.0
/*/
Static Function ZPEFF036FN(_cPicking, _cNota, _cSerie,  _nRegSC5, _nRegSF2, _nRegSE4, _aOrcs, _aVS9, _lJob, _aMsg, _oSay)
Local _cAliasPesq 	:= GetNextAlias()								As Character
Local _cNumPed		:= ""											As Character
Local _cCodBco		:= ""											As Character
Local _cPrefNF		:= ""											As Character
Local _cTipCob		:= ""											As Character
Local _cNumBord 	:= ""											As Character
Local _cDupNat    	:= GetMV("MV_1DUPNAT")							As Character

Local _cParcela		:= ""											As Character
Local _cErro 		:= ""											As Character
Local _cNumOrc		:= ""											As Character

Local _nRecSA1		:= 0											As Numeric
Local _nParcelas	:= 0											As Numeric
Local _nValTit 		:= 0											As Numeric
Local _nPos															As Numeric

Local _dDatBord 	:= CtoD(Space(08))								As Date

Local _aTitulo		:= {}											As Array
Local _aError 		:= {}											As Array

Local _lRet 		:= .F.											As Logical

Private lMsErroAuto 	:= .F.										As Logistica	//vari√°vel que define que o help deve ser gravado no arquivo de log e que as informa√ß√µes est√£o vindo √† partir da rotina autom√°tica.
Private lAutoErrNoFile 	:= .T.  									As Logical		//variavel de Controle do GetAutoGRLog

Default _nRegSC5	:= 0
Default _nRegSF2	:= 0

Begin Sequence
	If !_lJob
		_oSay:SetText("Aguarde Gerando Financeiro ... Hora: "+Time() )
		ProcessMessage()
	Endif 
	If Len(_aOrcs) == 0
		Aadd(_aMsg,"Nao enviado Orcamentos para a geracao do Financeiro nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking )
		Break
	Endif

	VS1->(DbGoto(_aOrcs[1]))  //posicionar no Primeiro Orcamento
	// Orcamento integrado com o Loja / Faturamento Direto, neste caso o controle de titulos no financeiro sera do BackOffice
	If !Empty(VS1->VS1_PESQLJ)
		Break
	EndIf

	_cNumOrc := VS1->VS1_NUMORC 
	If  _nRegSC5  == 0
		Aadd(_aMsg,"Nao informado numero do pedido para o Orcamento, nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking)
		Break
	Endif

	If _nRegSF2 == 0
		Aadd(_aMsg,"Nao informado numero da nota fiscal para o Orcamento, nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking)
		Break
	Endif

	VS3->(DBSetOrder(1))
	If !VS3->(DBSeek(FwXFilial("VS3")+VS1->VS1_NUMORC))
		Aadd(_aMsg,"Nao localizado item para o Orcamento "+VS1->VS1_NUMORC+" para a geracao do Financeiro, nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking)
		Break
	Endif

	If !SF4->(DbSeek(FwXFilial("SF4") + VS3->VS3_CODTES))
		Aadd(_aMsg,"Nao localizado condicao de pgto "+VS3->VS3_CODTES+" item "+VS3->VS3_CODITE+" para o Orcamento "+VS1->VS1_NUMORC+" para a geracao do Financeiro, nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking)
		Break
	Endif

	SC5->(DbGoto( _nRegSC5 ))
	SF2->(DbGoto( _nRegSF2 ))
	_cNumPed := SC5->C5_NUM
	_cPrefNF := &(GetNewPar("MV_1DUPREF","_cSerie"))
	//# Gravacao dos Titulos a receber                                            #
	If !_lJob
		_oSay:SetText("Aguarde Preparando Financeiro ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	//Verifica se a fatura √© A Vista e se gera financeiro, caso necess√°rio grava os titulos a recebe
	if Alltrim(SE4->E4_TIPO)=="A" .and. SF4->F4_DUPLIC == "S"
		_nParcelas := 0
		//Passar por todos os Orcamentos para verificar se possuem titulos ja pagos
		BeginSql Alias _cAliasPesq //Define o nome do alias tempor√°rio
		SELECT 	  ISNULL(VS9.R_E_C_N_O_,0) NREGVS9
		FROM %Table:VS9% VS9
		LEFT JOIN %table:VS1% VS1
			ON VS1.%NOTDEL%
			AND VS1.VS1_FILIAL = %xFilial:VS1%
			AND VS1.VS1_NUMORC = VS9.VS9_NUMIDE
		WHERE 	VS9.VS9_FILIAL = %xFilial:VS9% 
			//AND VS9.VS9_NUMIDE = %Exp:_cNumOrc%
			AND VS1.VS1_XPICKI = %Exp:_cPicking%
			AND VS9.%notDel%
		EndSql
			/* Informa√ß√µes VS9
		VS9->VS9_FILIAL := FwXFilial("VS9")
		VS9->VS9_NUMIDE := VS1->VS1_NUMORC
		VS9->VS9_SEQUEN := STRZERO(1,TamSX3("VS9_SEQUEN")[1]) -> Controle de seq de parcelas
		VS9->VS9_DATPAG := dDataBase -> Data do pagamento
			dDataBase -> Variavel publica que cont√©m a data logada no sistema
		VS9->VS9_VALPAG := _nValDup -> Valor do pagamento
			_nValDup 	+= VS1->VS1_VALDUP - Acredito que seja o valor somado dos itens do Orcamento
		VS9->VS9_TIPPAG := _cTipo -> Forma de pagamento para particionar os valores da entrada
			_cTipo := "DP"
		VS9->VS9_ENTRAD := "N" -> Informar se tem entrada
		VS9->VS9_NATURE - Natureza financeira de pe√ßas -> Todos os registros vazios no BD.
		VS9->VS9_PORTAD - C√≥digo do portador deste t√≠tulo
		*/
		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->NREGVS9 == 0
			Aadd(_aMsg,"Nao localizado Liberacao de Pedidos, para nota "+_cNota+" serie "+_cSerie+" com Orcamento "+VS1->VS1_NUMORC+" para a geracao do Financeiro")
			Break
		Endif

		VS9->(DbGoto((_cAliasPesq)->NREGVS9))
		SA3->(DBSetOrder(1))
		SA3->(DBSeek(FwXFilial("SA3")+VS1->VS1_CODVEN))
		SA1->(DBSetOrder(1))
		SA1->(DBSeek(FwXFilial("SA1")+VS1->VS1_CLIFAT+VS1->VS1_LOJA))
		
		_nRecSA1 	:= SA1->(Recno())//Salva posicao SA1
		_cNatureza 	:= VS9->VS9_NATURE
		if Empty(_cNatureza) .and. !Empty(VS1->VS1_NATURE)
			_cNatureza := VS1->VS1_NATURE
		EndIf
		if Empty(_cNatureza) .and. !Empty(SA1->A1_NATUREZ)
			_cNatureza := SA1->A1_NATUREZ
		EndIf
		If Empty(_cNatureza)
			_cNatureza := _cDupNat
		Endif
		_cCodBco :=  VS9->VS9_PORTAD
		_cTipCob  := if(!Empty(_cCodBco),"1","0") // TODO:
		if Empty(_cCodBco)
			_cCodBco := VS1->VS1_CODBCO
			if Empty(_cCodBco)
				_cCodBco := GetNewPar("MV_BCOCXA","")
			Endif
		Endif
		SA6->(DbSetOrder(1))
		//FG_Seek("SA6","_cCodBco",1,.f.)
		_cNumBord :=""
		_dDatBord := cTod("")
		If SA6->(DbSeek(FwXFilial("SA6")+_cCodBco)) .And. SA6->A6_BORD == "0"
			_cNumBord := "BCO"+SA6->A6_COD
			_dDatBord := dDataBase
		Endif
		_nParcelas ++
		if TamSx3("E1_PARCELA")[1] = 1
			_cParcela := ConvPN2PC(_nParcelas)
		Else
			_cParcela := Soma1( str(_nParcelas-1,TamSx3("E1_PARCELA")[1]) )
		Endif
		/*
			If VS1->(FieldPos("VS1_VLBRNF")) > 0 .and. VS1->VS1_VLBRNF == "0" .and. VS1->(FieldPos("VS1_FPGBAS")) > 0  .and. ;
				!Empty(VS1->VS1_FPGBAS) .and. !_lMultOrc
					nValTit := aParcBRNF[_nPos,2]
			Else
				nValTit := VS9->VS9_VALPAG
			EndIf
		*/
		_nValTit := VS9->VS9_VALPAG

		_aTitulo := {	{"E1_PREFIXO" 	, _cPrefNF			,Nil},;
						{"E1_NUM"     	, _cNota 			,Nil},;
						{"E1_PARCELA" 	, _cParcela			,Nil},;
						{"E1_TIPO"    	, VS9->VS9_TIPPAG	,Nil},;
						{"E1_NATUREZ" 	, _cNatureza		,Nil},;
						{"E1_SITUACA" 	, _cTipCob			,Nil},;
						{"E1_CLIENTE" 	, SF2->F2_CLIENTE	,Nil},;
						{"E1_LOJA"    	, SF2->F2_LOJA		,Nil},;
						{"E1_EMISSAO" 	, dDataBase			,Nil},;
						{"E1_VENCTO"  	, VS9->VS9_DATPAG	,Nil},;
						{"E1_VENCREA" 	, DataValida(VS9->VS9_DATPAG)	,Nil},;
						{"E1_VALOR"   	, _nValTit       	,Nil},;
						{"E1_NUMBOR"  	, _cNumBord			,Nil},;
						{"E1_DATABOR" 	, _dDatBord			,Nil},;
						{"E1_PORTADO" 	, _cCodBco			,Nil},;
						{"E1_PREFORI" 	, SF2->F2_PREFORI	,Nil},;
						{"E1_VEND1"   	, SA3->A3_COD		,nil},;
						{"E1_COMIS1"  	, SA3->A3_COMIS		,nil},;
						{"E1_BASCOM1" 	, VS9->VS9_VALPAG	,nil},;
						{"E1_PEDIDO"  	, _cNumPed			,nil},;
						{"E1_NUMNOTA" 	, _cNota			,nil},;
						{"E1_ORIGEM"  	, "MATA460 "		,nil},;
						{"E1_SERIE"   	, _cSerie			,nil} }
		//cMsgErr := OX0040143_LogArrayExecAuto(aTitulo)
		Pergunte("FIN040",.F.)
		//PE para permitir a manipula√ß√£o do vetor aTitulo
		If ExistBlock("OX004TIT")
			If !_lJob
				_oSay:SetText("Aguarde Gerando Financeiro PE OX004TIT... Hora: "+Time() )
				ProcessMessage()
			Endif 

			_aTitulo := ExecBlock("OX004TIT",.f.,.f.,{_aTitulo,/**/})
		EndIf

		If !_lJob
			_oSay:SetText("Aguarde Gerando Financeiro ... Hora: "+Time() )
			ProcessMessage()
		Endif 

		lMsErroAuto 	:= .F.	// vari√°vel que define que o help deve ser gravado no arquivo de log e que as informa√ß√µes est√£o vindo √† partir da rotina autom√°tica.
		lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
		MSExecAuto({|x| FINA040(x)},_aTitulo)
		If lMsErroAuto
			_cErro := "[ ZPEFF036FN] Problemas no execauto FINA040, nota fiscal "+_cNota+" serie "+_cSerie+" picking "+_cPicking + CRLF
			// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
			_aError := GetAutoGRLog()
			For _nPos := 1 To Len(_aError)
				If !Empty((AllTrim(_aError[_nPos])))
					_cErro	+= 	AllTrim(_aError[_nPos]) + CRLF
				EndIf
			Next _nPos
			Aadd(_aMsg,_cErro)
			Break
		EndIf
	Endif

	// Gravar o F2_VALFAT com a soma de todos os titulos referente a NF //
	SF2->(DbGoto(_nRegSF2))
	SE4->(DbGoto(_nRegSE4))

	SF2->(RecLock("SF2",.f.))
	SF2->F2_DUPL 	:= _cNota
	SF2->F2_VALFAT 	:= FMX_VALFIN( SF2->F2_PREFIXO , SF2->F2_DUPL , SF2->F2_CLIENTE , SF2->F2_LOJA )
	SF2->(MsUnLock())
	_lRet := .T.

End Sequence
//apagar arquivo temporario
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet



/*/{Protheus.doc} ZPECF036BX
BAIXA AUTOMATICA DO TITULO A VISTA
@author     DAC - Denilso CAOA
@since      20/08/2023
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036BX(_cNota, _aMsg, _lJob, _oSay )
Local _cAliasPesq 	:= GetNextAlias()									As Character	
Local _cErro		:= ""												As Character
Local _cPrefNF 		:= &(GetNewPar("MV_1DUPREF","_cSerie"))				As Character
Local _aBaixa		:= {}												As Array
Local _aError		:= {}												As Array
Local _lRet 		:= .F.												As Logical
Local _nPos																As Numeric

Begin Sequence
	if AllTrim(GetNewPar("MV_BXPEC","N")) <> "S"
		_lRet := .T.
		Break
	Endif
	If !_lJob
		_oSay:SetText("Aguarde verificando baixa automatica titulo a vista ... Hora: "+Time() )
		ProcessMessage()
	Endif 

	//Faz select para verificar se encontra titulos a baixar
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor√°rio
		SELECT 	ISNULL(SE1.R_E_C_N_O_,0) NREGSE1
		FROM %Table:SE1% SE1
		WHERE 	SE1.E1_FILIAL 	= %xFilial:SE1% 
			AND SE1.E1_PREFIXO	= %Exp:_cPrefNF%
			AND SE1.E1_NUM		= %Exp:_cNota%
			AND SE1.E1_VENCTO   = %Exp:DtoS(ddatabase)%
			AND SE1.%notDel%
	EndSql
	If (_cAliasPesq)->(Eof())
		_lRet := .T.
		Break
	Endif

	While (_cAliasPesq)->(!Eof())
		SE1->(DbGoto((_cAliasPesq)->NREGSE1))
		_aBaixa  := {;
						{"E1_PREFIXO"  ,SE1->E1_PREFIXO   		,Nil } ,;
						{"E1_NUM"	   ,SE1->E1_NUM        		,Nil } ,;
						{"E1_PARCELA"  ,SE1->E1_PARCELA      	,Nil } ,;
						{"E1_TIPO"	   ,SE1->E1_TIPO      		,Nil } ,;
						{"AUTMOTBX"	   ,"NOR"                  	,Nil } ,;
						{"AUTDTBAIXA"  ,dDataBase              	,Nil } ,;
						{"AUTDTCREDITO",dDataBase              	,Nil } ,;
						{"AUTHIST"	   ,"BAIXA AUTOMATICA"     	,Nil } ,;
						{"AUTVALREC"   ,SE1->E1_VALOR          	,Nil }}
		//PE criado para passagem de par√¢metros customizados no ExecAuto do FINA070, seguindo o par√¢metro MV_BXPEC
		If ExistBlock("OX004BXF")
			_aBaixa := ExecBlock("OX004BXF", .F., .F., _aBaixa)
		Endif

		lMsErroAuto 	:= .F.	// vari√°vel que define que o help deve ser gravado no arquivo de log e que as informa√ß√µes est√£o vindo √† partir da rotina autom√°tica.
		lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
		MSExecAuto({|x| FINA070(x)}, _aBaixa)
		If lMsErroAuto
			_cErro := "[ ZPEFF036FN] Problemas no execauto FINA070 baixa automatica para nota "+_cNota + CRLF
			// se estiver em debug, pega o log inteiro do erro para uma analise mais detalhada
			_aError := GetAutoGRLog()
			For _nPos := 1 To Len(_aError)
				If !Empty((AllTrim(_aError[_nPos])))
					_cErro	+= 	AllTrim(_aError[_nPos]) + CRLF
				EndIf
			Next _nPos
			_cErro += "Faturamento ja foi realizado, Nao foi possivel baixar o titulo a vista, para a nota "+_cNota
			Aadd(_aMsg,_cErro)
			Break
		EndIf
		(_cAliasPesq)->(DbSkip())
	Enddo
	_lRet := .T.
End Sequence
//apagar arquivo temporario
If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet


/*/{Protheus.doc} ZPECF036AT
Atualizar dados
@author     DAC - Denilso CAOA
@since      20/08/2023
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036AT(_nRegPicking, _cPedido, _cNota, _cSerie, _cTitulo, _aOrcs, _lJob, _aMsg,_oSay)
Local _cAliasPesq 	:= GetNextAlias()									As Character
Local _cStatusAnt	:= ""												As Character
Local _cCliente 	:= ""												As Character
Local _cLoja 		:= ""												As Character
Local _cPicking		:= ""												As Character
Local _cObs																As Character
Local _cQuery															As Character

Local _nPesoL 		:= 0												As Numeric
Local _nPesoB 		:= 0												As Numeric
Local _nPesoS 		:= 0												As Numeric
Local _nRegSF2      := 0												As Numeric
Local _nStatus															As Numeric	
Local _nPos																As Numeric

Local _lRet  		:= .T.												As Logical 

Default _nRegPicking	:= 0
Default _aMsg			:= {}

Begin Sequence
	If _nRegPicking == 0
		_cObs := "ZPECF036AT - Nao informado picking, problema ocorrido na gravacao da Nota Fiscal de Saida "+_cNota +" serie "+ _cSerie+". Nota Fiscal ja cadastrada, mas nao foi gerada Nota Fiscal para o pedido "+_cPedido
		Aadd(_aMsg, _cObs)
		Break
	Endif 
	SZK->(DbGoto(_nRegPicking))
	_cPicking := SZK->ZK_XPICKI	
	//Locallizar a nota gerada
	SF2->(dbSetOrder(1))	//F2_FILIAL+F2_DOC+F2_SERIE+F2_CLIENTE+F2_LOJA+F2_FORMUL+F2_TIPO
	If !(SF2->( dbSeek( FwXFilial("SF2") + _cNota + _cSerie + _cCliente + _cLoja ) ))
		_cObs := "Problema ocorrido na gravacao da Nota Fiscal de Saida "+_cNota +" serie "+ _cSerie+". Nota Fiscal ja cadastrada, mas nao foi gerada Nota Fiscal para o pedido "+_cPedido
		Aadd(_aMsg, _cObs)
		Break
	EndIf
	_nRegSF2 := SF2->(RECNO())

	//Prepara as observacoes para o processo
	_cObs := "Orcamento Faturado com fatura nr. " +_cNota+ " Serie " +_cSerie+ " em " +DtoC(date()) + " as " + Time() + CRLF
	For _nPos := 1 To Len(_aMsg)
		_cObs += Upper(_aMsg[_nPos]) + CRLF
	Next
	//atualizar Orcamento
	For _nPos := 1 To Len(_aOrcs)
		VS1->(DbGoto(_aOrcs[_nPos]))
		//Guardo Cliente para poder utilizar
		If Empty(_cCliente)
			_cCliente  	:= VS1->VS1_CLIFAT
			_cLoja		:= VS1->VS1_LOJA
		Endif
		_cStatusAnt 	:= VS1->VS1_STATUS
		RecLock("VS1",.f.)
		VS1->VS1_STATUS := "X"
		VS1->VS1_FORPAG := SC5->C5_CONDPAG  //cTipPag // Gravar o VS1_FORPAG em todos os Orcamentos
		VS1->VS1_CFNF   := "1"  //indica 1=NF  2=Cupon Fiscal
		VS1->VS1_NUMPED := _cPedido
		VS1->VS1_NUMNFI := _cNota
		VS1->VS1_SERNFI := _cSerie
		If VS1->(FieldPos("VS1_STARES")) > 0
			VS1->VS1_STARES := "3"
		Endif
		If VS1->(FieldPos("VS1_GERFIN")) > 0
			VS1->VS1_GERFIN := IIf(!Empty(_cTitulo),"1","0")
		Endif
		//Verificar empresa
		SM0->(dbSetOrder(1))
		If SM0->(dbSeek(cEmpAnt + VS1->VS1_FILIAL))  //FWSM0Util():setSM0PositionBycFilAnt()
			VS1->VS1_XCGCEM := AllTrim(SM0->M0_CGC)
			VS1->VS1_DATALT := Date()
			VS1->VS1_XHRALT := Time()
		EndIf
		If ExistFunc("OA3700011_Grava_DTHR_Status_Orcamento")
			OA3700011_Grava_DTHR_Status_Orcamento( VS1->VS1_NUMORC , VS1->VS1_STATUS , "Alterado Status anterior "+_cStatusAnt ) // Grava Data/Hora na Mudan√ßa de Status do Orcamento / Orcamento por Fases
		EndIf
		If FindFunction("FM_GerLog")
			//grava log das alteracoes das fases do orcamento
			FM_GerLog("F",VS1->VS1_NUMORC,,VS1->VS1_FILIAL,_cStatusAnt)
		EndIF
		// Gerar CEV na Finalizacao do Orcamento ( Pos-Venda )
		OX001CEV("F",VS1->VS1_NUMORC,VS1->VS1_TIPORC)
		//Atualizar VS3
		_cObs 	:= "Atualizado status de reserva para 0, faturamento nota fiscal "+_cNota+" serie "+_cSerie
		_cQuery := "UPDATE " +RetSqlName("VS3")+ " VS3" + CRLF
		_cQuery += "SET 	VS3.VS3_RESERV 	= '0' " + CRLF
		_cQuery += " 	,	VS3.VS3_QTDRES 	= '0' " + CRLF
		_cQuery += " 	,	VS3.VS3_OBSAGL 	=  RAWTOHEX('"+Upper(_cObs)+ chr(13) + chr(10) +"' ||  NVL(UTL_RAW.CAST_TO_VARCHAR2(dbms_lob.substr(VS3.VS3_OBSAGL , 2000, 1)),' ') )" + CRLF
		_cQuery += "WHERE VS3.D_E_L_E_T_  = ' ' " 				+ CRLF
		_cQuery += " 	AND VS3.VS3_FILIAL = '"+FwXFilial("VS3")+"' "  	+ CRLF
		_cQuery += " 	AND VS3.VS3_NUMORC = '"+VS1->VS1_NUMORC+"' "  	+ CRLF
		_nStatus := TcSqlExec(_cQuery)
		if (_nStatus < 0)
			_cObs += "Nao foi possivel atualizar status da Reserva no VS3 - VS3_RESERV" + CRLF
		Endif
		VS1->VS1_OBSAGL		:= Upper(_cObs) + CRLF + AllTrim(VS1->VS1_OBSAGL)
		VS1->(MsUnLock())
		//--Efetua a gravacao do campo GW1_XTPTRA - GFE
		U_ZGFEF003()  //tem que estar posicionado no VS1

		Conout("[ZPECF036] "+ CRLF + _cObs )
	Next _nPos

	//Atualizando Status do Picking caso exista
	_nPesoL := 0
	_nPesoB := 0
	_nPesoS := 0

	If SZK->(FieldPos("ZK_STATUS")) > 0   //N=Nao Envidado;E=Enviado;F=Faturado;C=Cancelado
		_cQuery := " UPDATE " + RetSqlName("SZK") + " SZK " 		+ CRLF
		_cQuery += " SET 	SZK.ZK_NF = '" 		+ _cNota 	+ "' " 	+ CRLF
		_cQuery += " 	, 	SZK.ZK_SERIE = '" 	+ _cSerie 	+"' " 	+ CRLF
		_cQuery += " 	, 	SZK.ZK_STATUS = 'F' " 					+ CRLF
	Else
		_cQuery := " UPDATE " + RetSqlName("SZK") + " SZK " 		+ CRLF
		_cQuery += " SET 	SZK.ZK_NF ='" 		+ _cNota 	+ "' " 	+ CRLF
		_cQuery += " 	, 	SZK.ZK_SERIE ='" 	+ _cSerie 	+"' " 	+ CRLF
	EndIf
	_cQuery += " WHERE ZK_XPICKI = '"+_cPicking+"' AND ZK_FILIAL='" + FwXFilial("SZK") + "'"
	_nStatus := TcSqlExec(_cQuery)
	if (_nStatus < 0)
		_cObs += "Nao foi possivel atualizar status do Picking "+_cPicking+" para Faturado com a nota "+_cNota+" Serie "+_cSerie+", alterar o dados com ADM SISTEMA"+ CRLF
		Aadd(_aMsg, _cObs)
	Endif
	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
	Endif
	//Pegar a somatoria do peso para atualizar na nota
	BeginSql Alias _cAliasPesq
		SELECT SUM(ZK_PLIQUI) PLIQUI, SUM(ZK_PBRUTO) PBRUTO, SUM(ZK_XPESOC) XPESOC 
    	FROM %table:SZK% SZK
    	WHERE 	SZK.ZK_FILIAL  	= %XFilial:SZK%
			AND SZK.ZK_XPICKI  	= %Exp:_cPicking%
	  		AND SZK.%notDel%		  
	EndSql
	If (_cAliasPesq)->(!Eof())
		_nPesoL += (_cAliasPesq)->PLIQUI
		_nPesoB += (_cAliasPesq)->PBRUTO
		_nPesoS += (_cAliasPesq)->XPESOC
	EndIf

	//reposiciono na nota
	SF2->(DbGoto(_nRegSF2))
	RecLock("SF2",.F.)
	SF2->F2_PLIQUI := If(_nPesoL > 0, _nPesoL, SF2->F2_PLIQUI)
	SF2->F2_PBRUTO := If(_nPesoB > 0, _nPesoB, SF2->F2_PBRUTO)
	SF2->F2_XPESOC := If(_nPesoS > 0, _nPesoS, SF2->F2_XPESOC)
	SF2->(MsUnlock())

	//--Efetua a gravacao dos pesos bruto e cubado na tabela GW8 - GFE
	U_ZGFEF001(	_cNota, _cSerie, _cCliente, _cLoja )
	//Gravacao da tabela VEC e VSC
	FM_GVECVSC(SF2->F2_DOC,SF2->F2_SERIE,"VEC")
	_lRet := .T.
End Sequence

If Select((_cAliasPesq)) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif
Return _lRet


/*/{Protheus.doc} ZPECFTONEG
Funcao responsavel por montar as parcelas  no cabecalho do pedido de venda quando utilizada uma condicao de pagamento do tipo '9'
@author Rubens / Manoel
@since 
@version 1.0
@param 
/*/
Static Function ZPECFTONEG(_aCabPV, _cPicking)
Local _cAliasPesq	:= GetNextAlias()						As Character
Local _cParcela		:= ""									As Character

Local _aVS9			:= {}									As Array

Local _nPos													As Numeric	
Local _nPosSC5												As Numeric
//INCLUIDO NUMERO PICKING GAP522  22/01/2026	DAC
//Local _nPicki 		:= _cPicking  //_aCabPV[41][2] //N√∫mero do Picking utilizado na query da VS9 - GAP098 

Begin Sequence
	//If SE4->E4_TIPO == "9" .OR. SE4->E4_TIPO == "A"
	//Caso Nao esteja contido posso sair do processo
	If AllTrim(SE4->E4_TIPO) $ "9_A"
		Break
	Endif
	BeginSql Alias _cAliasPesq
	SELECT VS9_TIPPAG, VS9_DATPAG , VS9_VALPAG , VS9_TIPPAG 
	FROM %table:VS9% VS9
	LEFT JOIN %table:VS1% VS1
		ON VS1.%NOTDEL%
		AND VS1.VS1_FILIAL = %xFilial:VS1%
		AND VS1.VS1_NUMORC = VS9.VS9_NUMIDE
	WHERE VS9.VS9_FILIAL   = %XFilial:VS9%
		AND VS9.VS9_TIPOPE = ' '
		AND VS1.VS1_XPICKI = %Exp:_cPicking%
		//AND VS9.VS9_NUMIDE = %Exp:VS1->VS1_NUMORC% 
		AND VS9.%notDel%	
	ORDER BY VS9_NUMIDE , VS9_DATPAG , VS9_SEQUEN
	EndSql
	//Nao tendo dados posso sair
	If (_cAliasPesq)->(Eof())
		Break
	Endif
	_cParcela := "123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ0" // cParcela igual ao MATA410A, funcao A410Tipo9()
	While (_cAliasPesq)->(!Eof())
		_nPos := aScan( _aVS9 ,{ |x| x[1] == (_cAliasPesq)->VS9_DATPAG .and. x[2] == (_cAliasPesq)->VS9_TIPPAG })
		If _nPos == 0
			AADD( _aVS9 , { (_cAliasPesq)->VS9_DATPAG , (_cAliasPesq)->VS9_TIPPAG , "" } )
			_nPos := Len(_aVS9)
			_aVS9[_nPos,3]  := SubStr(_cParcela,_nPos,1)
			aAdd(_aCabPV,{"C5_DATA" + _aVS9[_nPos,3] , StoD((_cAliasPesq)->VS9_DATPAG)  , Nil }) // Data da Parcela
			aAdd(_aCabPV,{"C5_PARC" + _aVS9[_nPos,3] , (_cAliasPesq)->VS9_VALPAG        , Nil }) // Valor da Parcela
		Else
			_nPosSC5 := aScan(_aCabPV,{ |x| x[1] == "C5_PARC" + _aVS9[_nPos,3] })
			_aCabPV[ _nPosSC5 , 2 ] += (_cAliasPesq)->VS9_VALPAG
		EndIf
		(_cAliasPesq)->(dbSkip())
	EndDo
End Sequence
//
Return Nil




/*/{Protheus.doc} ZPECF036EM
Enviar e-mail para enviar relativo ao Faturamento@author     DAC - Denilso CAOA
@since      19/01/2026
@version    V.03 
@obs        
@project 	GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026
@history       
/*/
Static Function ZPECF036EM(_aMsg, _cPicking, _cAssunto, _cEmailEnv, _lFatAutomatico )
Local _cEmailFat		:= ""										As Character 
Local _cCodEnvEmail		:= "2D"										As Character //E-mai para faturamento 

Default _cEmail		:= ""

Begin Sequence
	//para o caso de n„o terem informados os e_mail iniciais
	_cEmailFat := U_ZPEC11SEMA(_cCodEnvEmail, "2" /*Faturamento*/ , @_aMsg)
	If Empty(_cEmail)
		_cEmailEnv := _cEmailFat
	Endif 
	U_ZPF036EV(_aMsg, _cPicking, _cAssunto, _cEmailEnv, /*_cEMailCopia*/, /*_aAnexos*/,  /*lSchedule*/,"ZPECF036")
End Sequence
Return Nil

/*
=====================================================================================
Programa.:              ZPECF036EV
@param 					_aMens   	= Mensagens de erro 
						_cAssunto   = Assunto do e-mail 
						_cEmails    = Destinat√°rio do e-mail 
						_cEMailCopia= Destinatarios em c√≥pia 
						_aAnexos 	= Localiza√ß√£o e nome do arquivo anexo 
						_cRotina    = Rotina que chamou o processo
						lSchedule	= Esta rodando em job se verdadeiro Nao emitira msg em tela
Autor....:              CAOA - DAC Denilso 
Data.....:              10/07/2020
Descricao / Objetivo:   Funcao para processar o envio das notificacoes
Doc. Origem:            GAP COM027
Solicitante:            Compras
Uso......:              ZCOLF001
Obs......:				GAP552 - FATURAMENTO PE«AS AUTOMATICO  DAC - 19/01/2026

=====================================================================================
*/
Function U_ZPF036EV(_aMsg, _cPicking, _cAssunto, _cEmails, _cEMailCopia, _aAnexos,  lSchedule, _cRotina)
Local _cTexto   		:= ""													As Character
Local _cEmailDest 		:= ""													As Character
Local _lMsgOK			:= .T.													As Logical	
Local _lMsgErro			:= .F.													As Logical		
Local _cObsMail			:= ""													As Character
Local _cReplyTo			:= ""													As Character
Local _cCorItem			:= "FFFFFF"												As Character
Local _lEnvia			:= .T.													As Logical
Local _cLogo  			:= 'https://tinyurl.com/logocaoa'						As Character
Local _cNomeUsu 		:= "PROCESSO PICKING / FATURAMENTO RGLOG [ZPECF036]"  	As Character			//Upper(FwGetUserName(RetCodUsr())) //Retorna o nome completo do usu√°rio  __cUserId
Local _cCodUsu			:= "RGLOG_JS" 											As Character		//RetCodUsr()								
//Local _cDescricao		:= ""													As Character
Local _cTitulo 			:= ""													As Character
Local _nPos																		As Numeric

Default _aMsg			:= {}
Default _cPicking		:= ""
Default _cAssunto		:= "Informacoes Faturamento e Picking [ZPECF036]"
Default _cEmails 		:= "evandro.mariano@caoa.com.br"  //E-mail para envio problemas integra√ß√£o
Default _cEMailCopia	:= ""
Default _aAnexos		:= {}
Default _lSchedule   	:= IsBlind()
Default _cRotina		:= FunName()

Begin Sequence
	//Temporario DAC***	
	If !"_PRD" $ AllTrim(GetEnvServer()) //CASO SEJA PRD
		_cEmails := "denilso.carvalho@caoa.com.br"
	EndIf

	_lMsgErro			:= IF( _lSchedule == .F., .T. , .F. )
	If Empty(_cEmails)
		_cTexto := "**** Erros referente ao processo de importacao Retorno Picking funcao "+_cRotina+" Nao possui e-mail cadastrado no SX5 Tabela 2E ****"
		_cTexto += "     Os mesmos ser√£o gravados no log do Sistema conforme informa√ß√µes abaixo"
		Conout(_cTexto)
		For _nPos := 1 To Len(_aMsg)
			Conout( _aMsg[_nPos])
		Next
		Break
	EndIf

	If Empty(_cAssunto)
		_cAssunto		:= "Informacoes Faturamento e Picking [ZPECF036]"
	Endif

	_cTitulo := _cAssunto

	_cEmailDest := _cEmails
	_cHtml := ""
	_cHtml += "<html>"+ CRLF
	_cHtml += "	<head>"+ CRLF
	_cHtml += "		<title>Processo de importacao Retorno Picking e Faturamento Informacoes "+_cRotina+" </title>"+ CRLF
	_cHtml += "	</head>"+ CRLF
	_cHtml += "	<body leftmargin='0' topmargin='0' rightmargin='0' bottommargin='0'>"+ CRLF
	_cHtml += "		<table width='100%' height='100%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "			<tr>"+ CRLF
	_cHtml += "				<th width='1200' height='100%' align='center' valign='top' scope='col'>"+ CRLF
	_cHtml += "					<table width='90%' height='50%' border='0' cellpadding='0' cellspacing='0'>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100%' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='60%' border='3' cellpadding='0' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<th width='12%' height='0' scope='col'><img src='" + _cLogo + "' width='118' height='40'></th>"+ CRLF
	_cHtml += "										<td width='67%' align='center' valign='middle' scope='col'><font face='Arial' size='+1'><b>"+_cTitulo+"</b></font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr>"+ CRLF
	_cHtml += "							<th width='100' height='100' scope='col'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='1' >"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Empresa:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+AllTrim(FWFilialName(,SM0->M0_CODFIL))+"</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Responsa°vel(is):	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>" + _cCodUsu+"-"+_cNomeUsu + "</font></td>"+ CRLF
	_cHtml += "									</tr>"+ CRLF
	_cHtml += "									<tr>"+ CRLF
	_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Picking:	</b></font></td>"+ CRLF
	_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+ _cPicking +"</font></td>"+ CRLF
	//_cHtml += "									</tr>"+ CRLF
	//_cHtml += "										<td width='12%' height='16' align='left'  valign='middle' bgcolor='#D3D3D3' scope='col'><font size='2' face='Arial'><b>Picking:	</b></font></td>"+ CRLF
	//_cHtml += "										<td width='88%' height='16' align='left'  valign='middle' scope='col'><font size='2' face='Arial'>"+_cDescricao+"</font></td>"+ CRLF
	//_cHtml += "									</tr>"+ CRLF

	_cHtml += "								</table>"+ CRLF
	_cHtml += "							</th>"+ CRLF
	_cHtml += "						</tr>"+ CRLF
	_cHtml += "						<tr >"+ CRLF
	_cHtml += "							<td height='25' style='padding-top:1em;'>"+ CRLF
	_cHtml += "								<table width='100%' height='100%' border='2' cellpadding='2' cellspacing='0' >"+ CRLF
	_cHtml += "									<tr bgcolor='#4682B4'>"+ CRLF
	_cHtml += "										<th width='10%' height='100%' align='center' valign='middle' scope='col'><font face='Arial' size='2'><b>Descricao		</b></font></th>"+ CRLF
	_cHtml += "									</tr>"+ CRLF

	For _nPos := 1 To Len(_aMsg)
		_cHtml += "									<tr> <!--while advpl-->"+ CRLF
		_cMsgErro := _aMsg[_nPos]
		_cHtml += "										<td width='10%' height='16' align='left'	valign='middle' bgcolor='#"+_cCorItem+"' scope='col'><font size='1' face='Arial'>"+_cMsgErro+"</font></td>"+ CRLF
		_cHtml += "									</tr>"+ CRLF
	Next

	_cHtml += "					</table>"+ CRLF
	_cHtml += "				</th >"+ CRLF
	_cHtml += "			</tr>"+ CRLF
	_cHtml += "		</table >"+ CRLF
	_cHtml += "	</body >"+ CRLF

	_cHtml +=    "<br/> <br/> <br/> <br/>"
	_cHtml +=    " <h5>Esse email foi gerado pela rotina " + FunName() + " </h5>"


	/*
	cMailDestino	- E-mail de Destino
	cMailCopia		- E-mail de c√≥pia
	cAssunto		- Assunto do E-mail
	cHtml			- Corpo do E-mail
	aAnexos			- Anexos que sera enviado
	lMsgErro		- .T. Exige msgn na tela - .F. Exibe somente por Conout
	cReplyTo		- Responder para outra pessoa.
	cRotina			- Rotina que est√° sendo executada.
	cObsMail		- Observa√ß√£o para gravacao do Log.
	*/
	If _lSchedule
		_lEnvia := U_ZGENMAIL(_cEmailDest,_cEMailCopia,_cAssunto,_cHtml,_aAnexos,_lMsgErro,_lMsgOK,_cRotina,_cObsMail,_cReplyTo)
	Else
		MsgRun("Enviando e-mail de notifica√ß√£o. Aguarde!!!","CAOA",{|| _lEnvia := U_ZGENMAIL(_cEmailDest,_cEMailCopia,_cAssunto,_cHtml,_aAnexos,_lMsgErro,_lMsgOK,_cRotina,_cObsMail,_cReplyTo) })
	EndIf

	If !_lEnvia
		If lSchedule
			ConOut("**** [ ZPCPF11EM ] - E-mail Nao enviado por problemas no envio fun√ß√£o ZGENMAIL - Solicitar apoio do administrador! (Totvs Integra√ß√£o RETORNO PICKING) ****"+ CRLF)
		Else
			ApMsgInfo("E-mail Nao enviado - Solicitar apoio do administrador!! (Totvs Integra√ß√£o RETORNO PICKING)","ERRO EMAIL")
		EndIf
	EndIf
	End Sequence
Return nil




//Valida e Inicializa processos
Static Function ZPECF036Vld(_cPicking, _nRegPicking, _aOrcs, _lJob, _lFatAutomatico, _aMsg)
Local _lRet 		:= .F. 							As Logical 

Default _nRegPicking := 0

Begin Sequence 
	If Empty(_cPicking)
		Aadd(_aMsg,"Nao Informado Picing para processar Faturamento, verificar com ADM SISTEMAS ")
		Break
	Endif 
	//localizar picking
	If SZK->ZK_XPICKI <> _cPicking
		SZK->(DbSetOrder(1))
		If !SZK->(DbSeek(FwXFilial("SZK")+_cPicking))
			Aadd(_aMsg,"Picking "+_cPicking+" nao localizado, Nao sera gerado Nota Fiscal automatica")
			Break
		Endif
	Endif
	_nRegPicking 	:= SZK->(Recno())
	_aOrcs 			:= ZPECF036OR(_cPicking)
	If Len(_aOrcs) == 0
		Aadd(_aMsg,"Nao localizado Orcamentos para Faturar, referente ao Picing "+_cPicking)
		Break
	Endif	
	If SZK->ZK_STATUS == "C"
		AAdd(_aMsg, "Picking j· encontra-se Cancelado, n„o pode ser faturado")
		Break
	Endif	
	If SZK->ZK_STATUS == "F"
		AAdd(_aMsg, "J· possui indicaÁ„o de nota fiscal, n„o pode ser alterado")
		Break
	Endif	
	If SZK->ZK_STATUS == "B"
		Aadd(_aMsg, "Picking Bloqueado, n„o pode ser faturado")
		Break
	Endif	
	If SZK->ZK_STATUS == "D"
		Aadd(_aMsg, "Picking com DivergÍncia, n„o pode ser faturado")
		Break
	Endif	
	If !Empty(SZK->ZK_NF) 
		Aadd(_aMsg, "Picking j· possui Nota Fical "+SZK->ZK_NF)
		Break
	Endif	
	If Empty(SZK->ZK_STREG) 
		AAdd(_aMsg, "Picking ainda nao foi realizada a SeparaÁ„o pela Logistica, n„o pode ser faturado")
		Break
	endIF
	
	//Verifica o tipo de pedido
	_Tipo := U_zTpPed( VS1->VS1_XTPPED )
	SZK->(DbGoto(_nRegPicking))

	//Atualiza TES Inteligente
	if ! _lJob .And. !(U_ZPECREGFI(_cPicking)) 
		//Perguntar se deseja faturar mesmo com erro na atualizaÁ„o da TES INTELIGENTE
		if !MsgYesNo("Erro na atualizaÁ„o da TES INTELIGENTE no Picking: " + cZK_XPICKI + " Deseja Faturar assim mesmo?")
			Break
		EndIf
	EndIf
	_lRet := .T.

End Sequence 
Return _lRet 


//guardar numero de registros VS1
Static Function ZPECF036OR(_cPicking)
Local _cAlias 			:= GetNextAlias()						As Character
Local _aRet 			:= {}									As Array
Begin Sequence 
	aOrcs := {}   //Zero a variavel ser· utilizada em pontos de entrada com o numero do orÁamento
	BeginSql Alias _cAlias
		SELECT 	VS1.R_E_C_N_O_ NREGVS1
		FROM %table:VS1% VS1
		WHERE VS1.VS1_FILIAL  	= %XFilial:VS1%
			AND VS1.VS1_XPICKI 	= %Exp:_cPicking%
			AND VS1.%notDel%		  
	EndSql      
	If (_cAlias)->(Eof()) 	
		Break 
	Endif 
	While (_cAlias)->(!Eof())
		VS1->(DbGoto((_cAlias)->NREGVS1))
		Aadd(_aRet	, (_cAlias)->NREGVS1)
		AAdd( aOrcs	, VS1->VS1_NUMORC )  //Variavel publica utilizado pelo Padr„o
		//Verifica o tipo de pedido, carrega variavel publica
		_Tipo := U_zTpPed( VS1->VS1_XTPPED )	//carregar para validaÁ„o variavel publica
		(_cAlias)->(DbSkip())
	EndDo 
End Sequence
If Select(_cAlias) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif  
Return _aRet



//Faz o bloqueio da funcionalidade n„o deixando faturar caso esteja na mesma chave
Static Function ZPECF036Lk(_cPicking, _aOrcs, _lJob, _lFatAutomatico, _aMsg)
Local _cMarca 												As Character
Local _nTentativas											As Numeric
Local _lControla											As Logical

Default _aOrcs 	:= {} 

Begin Sequence 
	_cChave		:= "" 

	If FWIsInCallStack("U_ZPECF013")  //somente tratar a marca 
		VS1->(DbGoto(_aOrcs[1]))   //pegar o primeiro orÁamento para ajustar a marca
		_cMarca 	:= VS1->VS1_XMARCA
		_cChave   	:= "ZPEC036FAT"+_cMarca	
	Else  //tratar o picking 
		_cChave   	:= "ZPEC036FAT"	+ _cPicking
	Endif 
	_cChave += cFilAnt
	_lControla		:= .F. 
	For _nTentativas := 1 To 10000
		If ! _lJob
			MsAguarde({|| Sleep(3000) }, "Faturamento.", "Aguarde... Seu faturamento em breve ser· concluido.")	
		Else
			Sleep(3000)
		Endif
		If LockByName( _cChave ,.T.,.F.)
			_lControla 	:= .T.
			Exit
		EndIf
	Next
	If !_lControla 
		Aadd(_aMsg, "N„o foi possivel realizar o faturamento. Inicie o processo de faturamento novamente! Faturamente em uso por outro usu·rio.")
		_cChave 	:= ""  //Deixar chave zerada pois n„o conseguiu  fazer o look
		Break
	EndIf	
End Sequence 
Return _cChave

	/*
	//N„o irei tratar  a quest„o  de exclus„o 
Local _lControla	:= .F. 							As Logical  
Local _cAliasNF		:= GetNextAlias()				As Character
Local _cLike										As Character

	//Bloqueio de Faturamento duplicado
	_cDtEpi := VS1->VS1_XDTEPI
	
	BeginSql Alias _cAliasNF
		SELECT DISTINCT	F2_FILIAL, F2_DOC, F2_SERIE, F2_CLIENTE, F2_LOJA, D2_PEDIDO 
  		FROM %table:SD2% SD2
		INNER JOIN %table:SF2% SF2
			ON SF2.%notDel%
			AND SF2.F2_FILIAL 	= 	SD2.D2_FILIAL
			AND SF2.F2_EMISSAO >= 	%exp:_cDtEpi%
			AND SF2.F2_MENNOTA LIKE %exp:_cLike%
		WHERE SD2.%notDel%	
			AND SD2.D2_FILIAL  	= %XFilial:SD2%
		  	AND SD2.D2_DOC = SF2.F2_DOC
			AND SD2.D2_SERIE = SF2.F2_SERIE	  
	EndSql
	If !Empty((_cAliasNF)->F2_DOC)
		Aadd(_aMsg, "J· existe NF "+(_cAliasNF)->F2_DOC+" Serie: "+(_cAliasNF)->F2_SERIE+" emitida para o Picking "+cZK_XPICKI+" !")
		_cDoc     	:= (_cAliasNF)->F2_DOC
        _cSerie   	:= (_cAliasNF)->F2_SERIE
		_cCliente 	:= (_cAliasNF)->F2_CLIENTE
        _cLoja    	:= (_cAliasNF)->F2_LOJA
		_cTipPag	:= VS1->VS1_FORPAG
		_cPedido	:= (_cAliasNF)->D2_PEDIDO
		_lTransf	:= .T.
		_lReserva   := .T.

		//For Next da desreserva 
		For nCntFor := 1 to Len(aOrcs)
			//retirar reserva 
			If _lReserva
				aResDel		:= {}
				_aVS3Reg	:= {}
				VS3->(DbsetOrder(1))
	
				If VS3->(MsSeek(XFilial("VS3")+aOrcs[nCntFor]))
					While VS3->(!Eof()) .and.  VS3->VS3_FILIAL == XFilial("VS3") .and. VS3->VS3_NUMORC == aOrcs[nCntFor]
						If !Empty(VS3->VS3_DOCSDB) //VS3->VS3_RESERV == "1"
							aAdd(aResDel,VS3->VS3_SEQUEN)
							AAdd(_aVS3Reg, VS3->(Recno()))
						EndIf	
						VS3->(DbSkip())
					EndDo
				Endif	
				//retirar a reserva
				If Len(aResDel) > 0
					Private _aReservaCAOA := {aOrcs[nCntFor],.F.,_aVS3Reg}	// Variavel utilizada no PE OX001RES
					_cDocto := OX001RESITE(aOrcs[nCntFor], .F., aResDel)
					//Alterado para utilizar reserva CAOA - DAC 16/08/2022
					//_cDocto := U_XRESCAOAPEC(_cNumOrc, .F., aResDel)
					If Empty(_cDocto) .or. _cDocto == "NA"
						Aadd(_aMsg, "N„o foi possivel retirar reservas do orÁamento "+aOrcs[nCntFor]+" para o Picking "+cZK_XPICKI+" !")
						_lRet := .F. 
						Break
					Else
						//Msginfo("Reserva retirada com o numero do docto "+_cDocto+" !")
						//Fazer transferencia Padr„o
						If _lTransf
							//Reverte Fase do OrÁamento
							If !VS1->(OXI001REVF(aOrcs[nCntFor], "X" ))
								Aadd(_aMsg, "N„o foi possivel reverter Fase do orÁamento "+"para o Picking "+cZK_XPICKI+" !")
								_lRet := .F.
								Break
							Else
								//Msginfo("Realizado TransferÍncia para revers„o do orÁamento !")
							EndIf
						EndIf	
					EndIf
				Else
					Aadd(_aMsg, "N„o existe reservas para retirar de acordo com VS3_DOCSDB" +"para o Picking "+cZK_XPICKI+" !")
				EndIf
			Endif
		Next
		_lPrcZPECF013 := .T.
	*/

