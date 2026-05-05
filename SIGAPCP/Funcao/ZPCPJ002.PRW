#Include "TOTVS.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE 'XMLXFUN.CH'
#INCLUDE "FWADAPTEREAI.CH"
#INCLUDE "TBICONN.CH"
#DEFINE _CEOL CHR(13)+CHR(10)  //final de linha

#DEFINE WMSA33211 "WMSA33211"
#DEFINE WMSA33216 "WMSA33216"
#DEFINE WMSA33225 "WMSA33225"



//#DEFINE CRLF chr(13) + chr(10)  //final de linha

/*---------------------------------------------------------------------------------------
{Protheus.doc} ZPCPJ002
Rdmake 	JOB Processar Importacao recebida do MES BackFlushu 
@class    	Nao Informado
@from       Nao Informado
@param      _lJob
@attrib    	Nao Informado
@protected  Nao Informado
@author     Evandro Mariano 
@single		04/05/2022
@version    Nao Informado
@since      Nao Informado  
@return    	Nil
@sample     Nao Informado
@obs         
@project    CAOA - Processo Backflush 4_0
@menu       Nao Informado
@history    DAC 19/11/2024 - GAP300 - Ajuste em filiais select 
			DAC 27/11/2025 GAP490  Revitaliza÷óo Pagamento Emprestimo Backflush
/*/


Static _lJob 	:= .T.

User Function ZPCPJ002(_cFase) //u_ZPCPJ002()
Local _lRet 		:= .T.									As Character
Local _lZPCPJ002    := SuperGetMV( "CMV_PCP100"  ,,.T.)  	As Logical 	//parametro para habilitar/desabilitar funcionalidade ZPCPF010

Private _aMensErro  := {}									As Array
Private _aErroPagto := {} 									As Array

Default _cFase 		:= ""									

	If !_lZPCPJ002
		If !IsBlind()  //interface com o usuario
			MSGInfo( "Nao e possivel executar BackFlush, motivo PAUSADO -)","ATENCAO")
		EndIf
	Endif

	If ! IsBlind()  //interface com o usuario
		_lJob := .F.
	Endif

	ConOut("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Iniciado processamento Backflush")

	If _lJob
		_lRet := zProc001(_cFase)
	Else
		Processa({|| _lRet := zProc001(_cFase)}	,"Processando Backflush, aguarde...")
	Endif
	
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Finalizado processamento Backflush")
Return Nil 

//-------------------------------------
/*/{Protheus.doc} zProc001
Processar os dados do arquivo Blackflush
@author 	Evandro Mariano
@since 		04/05/2022
@version 	1.0
@obs		Utilizara funcionalidade de recebimento do XML MES para a geracao das OPs e outros         
/*/
//-------------------------------------
Static Function zProc001(_cFase)
Local _lRet 		:= .T.									As Logical
Local _lAgrupa		:= .F.									As Logical
Local _cAliasSZE    := GetNextAlias()						As Character
Local _cQrySZE		:= ""									As Character			
Local _cAliasSZZ    := GetNextAlias()						As Character	
Local _cQrySZZ		:= ""									As Character
Local _dDataFechEst := GetMv("MV_ULMES")					As Date
Local _dDataBlqEst	:= GetMv("MV_DBLQMOV")					As Date
Local _aBackFlush	:= {}									As Array
Local _cProdPai		:= ""									As Character
Local _cOp			:= ""									As Character
Local _cEtapa		:= ""									As Character
Local lProcVei		:= .T.									As Logical
Local lForce		:= .F.									As Logical
Local _nQtdApont	:= 0									As Numeric			
Local nTotReg		:= 0									As Numeric
Local nCont			:= 0									As Numeric
Local _cHoraIni		:= SuperGetMV( "CMV_PCP101"  ,,'06:00')	As Character
Local _cHoraFim		:= SuperGetMV( "CMV_PCP102"  ,,'23:50')	As Character
Local _cHoraProc	:= ""  									As Character		//parametro para habilitar/desabilitar funcionalidade ZPCPF010
//Local _lPagEmp    	:= SuperGetMV( "CMV_PCP104"  ,,.F.)  	As Logical 			//Habilitar/desabilitar a funcionalidade de pagamento de emprestimo Backflush
Local _lManual		:= .F.									As Logical
Local aRet 			:= {}									As Array
Local aParamBox 	:= {}									As Array
Local _lZera 		:= .T.									As Logical
Local _cServWMS     := '205'								As Character
//Local lEmpVeri 		:= .F.

Default _cFase := ""
	DbSelectArea("SZI")
	DbSelectArea("SB2")
	//Se o Date() <= MV_ULMES e MV_DBLQMOV ele nao executa nada, nao executa o JOB e manda um e-mail de erro para os responsaveis.
	If Date() <= _dDataFechEst  
		Aadd(_aMensErro,"PARAMETRO DATA DE FECHAMENTO ESTOQUE MAIOR OU IGUAL A DATA ATUAL, NAO SERA PROCESSADO BACKFLUSH")
		_lRet := .F.
	EndIf

	If Date() <=  _dDataBlqEst	
		Aadd(_aMensErro,"PARAMETRO DATA DE BLOQUEIO FECHAMENTO ESTOQUE (VIRADA DE SALDO) MAIOR OU IGUAL A DATA ATUAL, NAO SERA PROCESSADO BACKFLUSH")
		_lRet := .F.
	EndIf

	_cHoraProc := Substring(Time(),1,5)
	if (_cFase == '000004') //.or. (_cHoraProc >= _cHoraIni .And. _cHoraProc <= _cHoraFim)
		lProcVei		:= .T.
	Else 
		lProcVei		:= .F.
	EndIf
	
	
	if fVerEtapa("0000000" ,.T.)
		if _lJob
			U_zWmsMonitor( _cServWMS )
		EndIf
		fVerEtapa("0000000" ,.F.)
	Else
		MsgInfo( "Outro Processo esta Verificando a existencia de Emprestimos pendente...","Aguarde...")
		Return(.F.)
	EndIf
	/*
	If _lPagEmp
		If _lJob
			If lProcVei == .F.
				zPagEmpres()
			EndIf
		Else
			If MsgYesNo( "Processar o Pagamento do Emprestimo ? " )
				Processa({|| zPagEmpres() }, "Processando Pgto do Emprestimo...", "Aguarde ...." ) 
			EndIf
		EndIf
	EndIf
	*/ 	
	If _lRet 
		If !_lJob
			If MsgYesNo( "Deseja Processar uma OP especifica ? ")
				aAdd(aParamBox,	{1, "Ord.Producao:" , Space(14),"@!",""	,"SC2"	,""	 , 090, .T.}) // Tipo caractere
				If ParamBox(aParamBox,"Informe a OP que deseja Apontar.",@aRet)
    				_cOp 		:= aRet[01]
					_lManual 	:= .T.
					lProcVei 	:= .F.
					lForce 		:= .T.

					SZZ->(dbSetOrder(1))  //ZZ_FILIAL+ZZ_OP+ZZ_PRODUTO+ZZ_LOCAL
					If SZZ->(MsSeek(xFilial('SZZ')+_cOp))
						_cEtapa := SZZ->ZZ_ETAPAPD
					Else
						MsgInfo( "Essa Op nao existe para Apontamento","ATENCAO")
						Return(.F.)
					EndIf                                                                                                                             
				Else
					MsgInfo( "Cancelado pelo Usuario" , "ATENCAO")
					Return(.F.)
				EndIf
			Else
				If MsgYesNo( "Processar o Backflush completo? " + CRLF + CRLF + " - (Sim) Processamento completo" + CRLF +" - (Nao) Processamento somente veiculos  " )
					lProcVei := .F.
					lForce := .T.
				Else
					lProcVei := .T.
					lForce := .T.
				EndIf
			EndIf
		Else
			_cEtapa := _cFase
		EndIf
		
		If Select( (_cAliasSZE) ) > 0
			(_cAliasSZE)->(DbCloseArea())
		EndIf
		
		_cQrySZE := ""
		_cQrySZE += " SELECT * FROM " + RetSQLName('SZE') + " SZE "			+ CRLF
		_cQrySZE += " WHERE SZE.ZE_FILIAL = '" + FWxFilial('SZE') + "' "	+ CRLF
		_cQrySZE += " AND SZE.ZE_MSBLQL = '2' "								+ CRLF
		If lProcVei
			_cQrySZE += " AND SZE.ZE_CODIGO = '000004' "					+ CRLF
		ElseIf _lManual .or. !Empty(_cEtapa)
			_cQrySZE += " AND SZE.ZE_CODIGO = '" + _cEtapa + "' "			+ CRLF
		EndIf
		_cQrySZE += " AND SZE.D_E_L_E_T_ = ' ' "							+ CRLF
		_cQrySZE += " ORDER BY SZE.ZE_SEQ "									+ CRLF

		// Executa a consulta.
		DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQrySZE), _cAliasSZE, .T., .T. )

		DbSelectArea((_cAliasSZE))
		(_cAliasSZE)->(DbGotop())
		If !(_cAliasSZE)->(EOF())
			_lZera := .T.      //DAC 19/11/2024   Para realizar upd na funcao apontamento somente uma vez
			_cEtapa := (_cAliasSZE)->ZE_CODIGO 
			While (_cAliasSZE)->(!EOF())
				
				If !_lJob
					 
					if !fVerEtapa(_cEtapa ,.T.,_lManual)
						//(_cAliasSZE)->(DbSkip())
						//_cEtapa := (_cAliasSZE)->ZE_CODIGO
						(_cAliasSZE)->(DbCloseArea())
						Return(.F.)
					EndIf
				EndIf
				//alert('TESTE'+_cEtapa)
				
				If Select( (_cAliasSZZ) ) > 0
					(_cAliasSZZ)->(DbCloseArea())
				EndIf
				
				_cQrySZZ := " "
				_cQrySZZ += " SELECT SZZ.ZZ_OP, SZZ.ZZ_PRODUTO, SZZ.R_E_C_N_O_ AS RECSZZ, SZZ.ZZ_RECURSO, SZZ.ZZ_LOCAL, SZZ.ZZ_QTDEPRD, " 		+ CRLF 
				_cQrySZZ +=	" 		 SZZ.ZZ_IDMES, SZZ.ZZ_CHASSI, SZZ.ZZ_NUMMOT, SZZ.ZZ_FABMOD FROM " + RetSQLName('SZZ') + " SZZ "				+ CRLF
				_cQrySZZ += " WHERE SZZ.ZZ_FILIAL = '" + FWxFilial('SZZ') + "' "																+ CRLF
				_cQrySZZ += " AND SZZ.ZZ_ETAPAPD = '" + (_cAliasSZE)->ZE_CODIGO + "' "															+ CRLF
				If _lManual
					_cQrySZZ += " AND SZZ.ZZ_OP = '" + _cOp + "' "																			+ CRLF
				EndIf
				_cQrySZZ += " AND SZZ.ZZ_STATUS IN (' ','E') "																					+ CRLF
				_cQrySZZ += " AND SZZ.D_E_L_E_T_ = ' ' "																						+ CRLF
				_cQrySZZ += " ORDER BY SZZ.ZZ_OP, SZZ.ZZ_PRODUTO, SZZ.R_E_C_N_O_ "  															+ CRLF
		
				// Executa a consulta.
				DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQrySZZ), _cAliasSZZ, .T., .T. )
	
				If !_lJob
					nTotReg := Contar(_cAliasSZZ,"!Eof()")
					ProcRegua(nTotReg)
					nCont := 1
				EndIf

				DbSelectArea((_cAliasSZZ))
				(_cAliasSZZ)->(DbGotop())
				If !(_cAliasSZZ)->(EOF())
					
					//--Reinicializa variaveis
					_cOp		:= (_cAliasSZZ)->ZZ_OP
					_cProdPai 	:= (_cAliasSZZ)->ZZ_PRODUTO
					_nQtdApont	:= 0
					_lAgrupa	:= .F.
					_aBackFlush	:= {}

					While (_cAliasSZZ)->(!EOF())

						// Roda Bacluflush
						// Durante o dia e veiculos: (_cHoraProc >= _cHoraIni .And. _cHoraProc <= _cHoraFim) .And. lProcVei == .T.)
						// Depois do horario e todas as etapas: (!(_cHoraProc >= _cHoraIni .And. _cHoraProc <= _cHoraFim) .And. lProcVei == .F.)
						// Forcando o reprocessamento: lForce == .T.
						_cHoraProc := Substring(Time(),1,5)
						
						If       ( (_cHoraProc >= _cHoraIni .And. _cHoraProc <= _cHoraFim) .And. lProcVei == .T.) ;
							.Or. (!(_cHoraProc >= _cHoraIni .And. _cHoraProc <= _cHoraFim) .And. lProcVei == .F.) ;
							.Or. lForce == .T.;
							.Or. !Empty(_cFase)
						
							If !_lJob
								IncProc("Etapa: "+AllTrim((_cAliasSZE)->ZE_CODIGO)+" - OP: "+AllTrim(_cOp)+ CRLF +" Registro: " + cValToChar(nCont) + " de " + cValToChar(nTotReg) )
							EndIf

							_lRet := .T. //--Reinicializa variavel
													
							AADD(_aBackFlush,{	(_cAliasSZZ)->RECSZZ		,;
												(_cAliasSZE)->ZE_AGRUPA		,;
												(_cAliasSZZ)->ZZ_OP			,;
												(_cAliasSZZ)->ZZ_PRODUTO	,;
												(_cAliasSZZ)->ZZ_LOCAL		,;
												(_cAliasSZZ)->ZZ_CHASSI		,;
												(_cAliasSZZ)->ZZ_NUMMOT		,;
												(_cAliasSZZ)->ZZ_FABMOD		,;
												(_cAliasSZZ)->ZZ_QTDEPRD	,;
												(_cAliasSZZ)->ZZ_RECURSO	,;
												(_cAliasSZZ)->ZZ_IDMES	})

							_nQtdApont := ( _nQtdApont + (_cAliasSZZ)->ZZ_QTDEPRD )
							
							_cOp		:= (_cAliasSZZ)->ZZ_OP
							_cProdPai 	:= (_cAliasSZZ)->ZZ_PRODUTO
							_lAgrupa	:= IiF( (_cAliasSZE)->ZE_AGRUPA == "1",.F.,.T.)	

							(_cAliasSZZ)->(DbSkip())
							nCont++

							If ( _cOp <> (_cAliasSZZ)->ZZ_OP ) .Or. ( _cProdPai <> (_cAliasSZZ)->ZZ_PRODUTO ) .Or. ( _lAgrupa == .T.)

								_lRet 	:= .T. 
								If Len(_aBackFlush) > 0

									//Valida se a OP e valida antes de realizar o apontamento.
									_lRet := zValidOP(_aBackFlush[01][03], _aBackFlush[01][05], _aBackFlush[01][04], _nQtdApont)

									If _lRet
																					
										If _lRet
											
											IF (_cAliasSZE)->ZE_FEMPRE == '1'
												_lRet := zProcEmpr(_aBackFlush[01][03],_nQtdApont, _aBackFlush[01][04],_cFase )
											EndIf

											If _lRet
					
												If (_cAliasSZE)->ZE_CODIGO == '000004' //Quando veiculo, envia dados adicionais para apontamento.
													_lRet := zProcApont( _aBackFlush[01][03],_aBackFlush[01][04],_aBackFlush[01][10],_nQtdApont	, _aBackFlush[01][11], _aBackFlush[01][06], _aBackFlush[01][07], _aBackFlush[01][08], _aBackFlush, @_lZera,_cFase)
												Else
													_lRet := zProcApont( _aBackFlush[01][03],_aBackFlush[01][04],_aBackFlush[01][10],_nQtdApont	, , , ,	,_aBackFlush, @_lZera ,_cFase)
												EndIf
												If !_lRet
													ZGRVSZZ(_aMensErro, "E", _aBackFlush, _nQtdApont)	//--Grava log na tabela SZZ
												EndIf
					
											EndIf

										EndIf
									Else

										ZGRVSZZ(_aMensErro, "E", _aBackFlush, _nQtdApont)	//--Grava log na tabela SZZ

									EndIf
										
								EndIf

								_nQtdApont	:= 0
								_lAgrupa	:= .F.
								_aBackFlush	:= {}
							EndIf
						EndIf
					EndDo
					(_cAliasSZZ)->(DbCloseArea())
					
				
				EndIf

				(_cAliasSZE)->(DbSkip())
				If !_lJob
					if _cEtapa <> (_cAliasSZE)->ZE_CODIGO .or. (_cAliasSZE)->(Eof()) 
						fVerEtapa(_cEtapa ,.F.)
						_cEtapa := (_cAliasSZE)->ZE_CODIGO
					endIf	
				EndIf
			EndDo	

		Else
			If !(_lJob)
				MSGInfo( "Nao existem dados para processar","ATENCAO")
			EndIf	
		EndIf
		(_cAliasSZE)->(DbCloseArea())

	EndIf
	zAjusteD14()
	If !_lJob
		fVerEtapa(_cEtapa,.F.)
	EndIf

	if _lJob
	//	U_zWmsMonitor( _cServWMS )
	//	U_zOpEstono()
	EndIf

Return(_lRet)

//-------------------------------------
/*/{Protheus.doc} zValidOP
Valida se a op e valida para apontamento.
@author 	Evandro Mariano
@since 		04/05/2022
@version 	1.0
@obs		         
/*/
Static Function zValidOP(_cOp, _cLocal, _cCodProd, _nQtdeOP )
Local _lRet := .T.							As Logical

//Posiciono a OP referencia
	SC2->(dbSetOrder(1))  //C2_FILIAL+C2_NUM+C2_ITEM+C2_SEQUEN+C2_ITEMGRD
	If !SC2->(MsSeek(xFilial('SC2')+_cOp))
		Aadd(_aMensErro,"Ordem de Producao nao encontrada")
		_lRet := .F.
	Else
		//Esta encerrada
		If !Empty(SC2->C2_DATRF)
			Aadd(_aMensErro,"OP esta Encerrada")
			_lRet := .F.
		Else
			//Caso nao seja Firme nao validar
			If SC2->C2_TPOP <> "F"
				Aadd(_aMensErro,"OP nao esta firmada")
				_lRet := .F.
			Else
				//Local OP
    			If SC2->C2_LOCAL <> _cLocal 
					Aadd(_aMensErro,"OP divergente do local de apontamento")
					_lRet := .F.
				EndIf
				
				//Produto na OP
				If AllTrim(SC2->C2_PRODUTO) <> AllTrim(_cCodProd)
					Aadd(_aMensErro,"Produto apontado diverente do produto da OP.")
					_lRet := .F.
				EndIf

				//Validar a quantidade
				If SC2->C2_QUJE >= SC2->C2_QUANT 
					Aadd(_aMensErro,"Quantidade apontada da OP " + AllTrim(STR(SC2->C2_QUJE ) ) + ;
									" Quantidade Original da OP "+ AllTrim(STR(SC2->C2_QUANT) ) + ;
									" Saldo da OP " + AllTrim(STR(SC2->C2_QUANT-SC2->C2_QUJE) ) )
					_lRet := .F.											
				EndIf
				
				//Validar na quantidade acumulada verificar se tem saldo	
				If (SC2->C2_QUJE + _nQtdeOP ) > SC2->C2_QUANT
					Aadd(_aMensErro,"Quantidade apontada da OP " +AllTrim(STR(SC2->C2_QUJE))+;
									" Quantidade pendente BackFlush " +AllTrim(STR(_nQtdeOP))+;
									" Quantidade Original da OP "+AllTrim(STR(SC2->C2_QUANT))+;
									" Saldo da OP "+AllTrim(STR((SC2->C2_QUJE+_nQtdeOP+SZZ->ZZ_QTDEPRD)-SC2->C2_QUANT)))
					_lRet := .F.
				EndIf
			Endif
		Endif
	EndIf

Return(_lRet)

//-------------------------------------
/*/{Protheus.doc} zProcEmpr
Verifica a necessidade do emprestimo para aquela ordem de producao
@author 	Evandro Mariano
@since 		04/05/2022
@version 	1.0
@obs		         
/*/

Static Function zProcEmpr(_cOp, _nQtdApont, _cProdPai,_cFase)
Local _lRet			:= .T.								As Logical
Local _lCtrlWMS 	:= .F.								As Logical
Local _cAlias   	:= GetNextAlias()					As Character
Local _cQry			:= ""								As Character
Local _cServWMS		:= "205"							As Character
Local _cTexto		:= ""								As Character
Local _cDocSD3		:= " "								As Character
Local _aCab			:= {}								As Array
Local _aItem 		:= {}								As Array
Local _atotitem		:= {}								As Array
Local _aRecSB2 		:= {}								As Array
Local _aError											As Array

Local _dDtValid		:= CTOD("  /  /  ")					As Data
Local _nPos												As Numeric
	
Private __cTm			:= "007"						As Character
Private lMsErroAuto 	:= .F.							As Logical  // variavel que define que o help deve ser gravado no arquivo de log e que as informacoes estao vindo a partir da rotina automatica.
//Private lMsHelpAuto 	:= .T.  						As Logical // forca a gravacao das informacoes de erro em array para manipulacao da gravacao ao inves de gravar direto no arquivo temporario 
Private lAutoErrNoFile 	:= .T.  						As Logical	//Variavel de Controle do GetAutoGRLog
	
	If Select( (_cAlias) ) > 0
		(_cAlias)->(DbCloseArea())
	EndIf

	SB1->(DbSetOrder(1))
	
	_cQry := ""
	_cQry += CRLF + " SELECT 	TMP.OP, "
	_cQry += CRLF + "			TMP.FILHO_PRODUTO, "
	_cQry += CRLF + " 			TMP.FILHO_WMS, "
	_cQry += CRLF + " 			TMP.FILHO_UM, "
	_cQry += CRLF + " 			TMP.FILHO_LOCAL, "
	_cQry += CRLF + "			TMP.FILHO_LOTE,  "
	_cQry += CRLF + " 		CASE  "
	_cQry += CRLF + " 			WHEN RTRIM(TMP.FILHO_WMS) = '1' THEN ( NVL((NVL(( TMP.FILHO_QTDE_OP / TMP.PAI_QTDE_OP ),0) * " + AllTrim(Str(_nQtdApont)) + "),0) ) - ( NVL(( TMP.FILHO_SALDO_D14 ),0) ) "
	_cQry += CRLF + " 		    WHEN RTRIM(TMP.FILHO_WMS) = '2' THEN ( NVL((NVL(( TMP.FILHO_QTDE_OP / TMP.PAI_QTDE_OP ),0) * " + AllTrim(Str(_nQtdApont)) + "),0) ) - ( NVL(( TMP.FILHO_SALDO_SB2 ),0) ) "
	_cQry += CRLF + " 		ELSE "
	_cQry += CRLF + " 			0 "
	_cQry += CRLF + " 		END AS FILHO_AJUSTE, "
	_cQry += CRLF + " 		RECSB2 "
	_cQry += CRLF + " FROM ( "
	
	_cQry += CRLF + " 	    SELECT 	SD4.D4_OP													AS OP, "
	_cQry += CRLF + " 				SC2.C2_PRODUTO 												AS PAI_PRODUTO, "
	_cQry += CRLF + " 				NVL(SC2.C2_QUANT,0)                                         AS PAI_QTDE_OP, "
	_cQry += CRLF + " 		        NVL(( SC2.C2_QUANT - SC2.C2_QUJE ),0)                       AS PAI_SALDO_OP, "
	_cQry += CRLF + " 		        SD4.D4_COD                                                  AS FILHO_PRODUTO, "
	_cQry += CRLF + " 		        SB1.B1_TIPO 												AS FILHO_TIPO, "
	_cQry += CRLF + " 		        SB1.B1_RASTRO 												AS FILHO_LOTE, "
	_cQry += CRLF + " 		        SB1.B1_UM 													AS FILHO_UM, "
	_cQry += CRLF + " 		        RTRIM(LTRIM(NVL(SB5.B5_CTRWMS,'2')))						AS FILHO_WMS, "
	_cQry += CRLF + " 		        SD4.D4_LOCAL                                                AS FILHO_LOCAL, "
	_cQry += CRLF + " 		        SD4.D4_QTDEORI												AS FILHO_QTDE_OP, "
	_cQry += CRLF + " 		        NVL(( SB2.B2_QATU - SB2.B2_RESERVA - SB2.B2_QACLASS ),0)    AS FILHO_SALDO_SB2, "
	
	_cQry += CRLF + " 		        CASE  "
	//_cQry +CRLF + = " 	        		WHEN SB5.B5_CTRWMS = '1' THEN NVL(( SELECT SUM(D14_QTDEST) FROM " + RetSQLName('D14') + " D14 WHERE D14.D14_FILIAL = '" + FWxFilial('D14') + "' AND D14.D14_LOCAL = 'PRD' AND D14.D14_PRODUT = SD4.D4_COD AND D14_ENDER IN (	SELECT SBE.BE_LOCALIZ FROM " + RetSQLName('SBE') + " SBE WHERE SBE.BE_FILIAL = D14.D14_FILIAL AND SBE.BE_ESTFIS IN ( SELECT DC8.DC8_CODEST FROM " + RetSQLName('DC8') + " DC8	WHERE DC8.DC8_FILIAL = SBE.BE_FILIAL AND DC8.DC8_TPESTR = '7') AND SBE.BE_LOCAL = D14.D14_LOCAL	AND SBE.D_E_L_E_T_ = ' '	) AND D14.D_E_L_E_T_ = ' '  ),0) " + CRLF
	_cQry += CRLF + " 	        		WHEN SB5.B5_CTRWMS = '1' THEN NVL(
	_cQry += CRLF + "													( SELECT SUM( D14.D14_QTDEST - ( D14.D14_QTDSPR + D14.D14_QTDEMP + D14.D14_QTDPEM + D14.D14_QTDBLQ ) ) FROM " + RetSQLName('D14') + " D14 "
	_cQry += CRLF + "														WHERE   D14.D14_FILIAL = '" + FWxFilial('D14') + "' 
	_cQry += CRLF + "															AND D14.D14_LOCAL  = 'PRD'  "
	_cQry += CRLF + "															AND D14.D14_PRODUT = SD4.D4_COD  "
	_cQry += CRLF + "															AND D14_ENDER IN (	 "
	_cQry += CRLF + "																				SELECT SBE.BE_LOCALIZ FROM " + RetSQLName('SBE') + " SBE  "
	_cQry += CRLF + "																				WHERE   SBE.BE_FILIAL = '"+FWxFilial("SBE")+"'  "
	_cQry += CRLF + "																					AND SBE.BE_ESTFIS IN (  "
	_cQry += CRLF + "																											SELECT DC8.DC8_CODEST FROM " + RetSQLName('DC8') + " DC8 "
	_cQry += CRLF + "																												WHERE DC8.DC8_FILIAL = '" + FWxFilial('DC8') + "' "
	_cQry += CRLF + "																												  AND DC8.DC8_TPESTR = '7') "
	_cQry += CRLF + "																					AND SBE.BE_LOCAL = D14.D14_LOCAL "
	_cQry += CRLF + "																					AND SBE.D_E_L_E_T_ = ' '	)  "
	_cQry += CRLF + "																AND D14.D_E_L_E_T_ = ' '  ), "
	_cQry += CRLF + "														0) "
	_cQry += CRLF + " 		            WHEN SB5.B5_CTRWMS = '2' THEN 0 "
	_cQry += CRLF + " 		        ELSE "
	_cQry += CRLF + " 					0 "
	_cQry += CRLF + " 		        END  AS FILHO_SALDO_D14, "
	_cQry += CRLF + " 		        NVL((NVL(( SD4.D4_QTDEORI / SC2.C2_QUANT ),0) * " + AllTrim(Str(_nQtdApont)) + " ),0) AS FILHO_NECESSIDADE, "
	_cQry += CRLF + " 		        NVL(SB2.R_E_C_N_O_ ,0)  AS RECSB2 "
	
	_cQry += CRLF + " 	    FROM " + RetSQLName('SC2') + " SC2 "
	_cQry += CRLF + " 	    	LEFT JOIN " + RetSQLName('SD4') + " SD4 "
	_cQry += CRLF + " 			    ON  SD4.D4_FILIAL 	= '" + FWxFilial("SD4") + "' "
	_cQry += CRLF + " 			    AND SD4.D4_OP 		= SC2.C2_NUM || SC2.C2_ITEM || SC2.C2_SEQUEN "
	_cQry += CRLF + " 			    AND SD4.D4_PRODUTO 	= SC2.C2_PRODUTO "
	_cQry += CRLF + " 				AND SD4.D_E_L_E_T_	= ' ' "
	
	_cQry += CRLF + " 			INNER JOIN " + RetSQLName('SB1') + " SB1  "
	_cQry += CRLF + " 			    ON  SB1.B1_FILIAL 	= '" + FWxFilial('SB1') + "' "
	_cQry += CRLF + " 			    AND SB1.B1_COD		= SD4.D4_COD "
	_cQry += CRLF + " 				AND SB1.B1_MSBLQL 	= '2' "
	_cQry += CRLF + " 			    AND SB1.B1_TIPO IN ('MP','PI') "
	_cQry += CRLF + " 				AND SB1.D_E_L_E_T_ = ' ' "
	
	_cQry += CRLF + " 			LEFT JOIN " + RetSQLName('SB5') + " SB5 "
	_cQry += CRLF + " 				ON  SB5.B5_FILIAL 	=  '"+ FWxFilial("SB5") +"' "
	_cQry += CRLF + " 			    AND SB5.B5_COD		= SB1.B1_COD  "
	_cQry += CRLF + " 				AND SB5.D_E_L_E_T_  = ' ' "
	
	_cQry += CRLF + " 			LEFT JOIN " + RetSQLName('SB2') + " SB2 "
	_cQry += CRLF + " 			    ON SB2.B2_FILIAL 	= '"+ FWxFilial("SB2") + "' "
	_cQry += CRLF + " 				AND SB2.B2_COD		= SD4.D4_COD "
	_cQry += CRLF + " 			    AND SB2.B2_LOCAL	= SD4.D4_LOCAL "
	_cQry += CRLF + " 			    AND SB2.D_E_L_E_T_ = ' ' "
	_cQry += CRLF + " 	    WHERE SC2.C2_FILIAL = '" + FWxFilial('SC2') + "' "
	_cQry += CRLF + " 	    	AND SC2.C2_NUM || SC2.C2_ITEM || SC2.C2_SEQUEN = '" + _cOp + "' "
	_cQry += CRLF + " 			AND SC2.D_E_L_E_T_ = ' ' "
	_cQry += CRLF + " 	    ORDER BY SC2.C2_FILIAL, SC2.C2_NUM, SC2.C2_ITEM, SC2.C2_SEQUEN, SC2.C2_PRODUTO "
	_cQry += CRLF + " 	) TMP "
	
	_cQry += CRLF + " WHERE ( TMP.FILHO_WMS = '1' AND TMP.FILHO_SALDO_D14 < FILHO_NECESSIDADE ) OR ( TMP.FILHO_WMS = '2' AND TMP.FILHO_SALDO_SB2 < FILHO_NECESSIDADE ) "
	_cQry += CRLF + " ORDER BY TMP.FILHO_PRODUTO "

	DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQry), _cAlias, .T., .T. )

	DbSelectArea((_cAlias))
	(_cAlias)->(DbGotop())
	If !(_cAlias)->(EOF())

		Begin Transaction

			DbSelectArea("SD3")

			_cDocSD3  := GetSxeNum("SD3","D3_DOC")
			//_cDocSD3 := u_GetNUmSD3("SD3",2,"D3_DOC",.T., "c00000000")
			//_cDocSD3    := U_CaoaNextNumero("SD3",2,"D3_DOC",.T., "c00000000")
			_cOp		:= (_cAlias)->OP 		
			_atotitem   := {}
			_aCab	:= {}
			_aCab 	:= {	{ "D3_DOC" 		, _cDocSD3		, NIL},;
        					{ "D3_TM" 		, __cTm			, NIL},;
        					{ "D3_EMISSAO" 	, dDataBase		, NIL}}

			While (_cAlias)->(!EOF())

				If SB1->(MsSeek(XFilial("SB1")+(_cAlias)->FILHO_PRODUTO))  //posicionar o SB1

					If AllTrim((_cAlias)->FILHO_WMS) == "1"
						_cServWMS := "205"
						_lCtrlWMS := .T.
					Else 
						_cServWMS := ""
					EndIf

					If AllTrim((_cAlias)->FILHO_LOTE) == "L"
						_dDtValid := DDatabase + 365
					Else 
						_dDtValid := CTOD("  /  /  ")
					EndIf
					
					aadd(_aRecSB2,(_cAlias)->RECSB2 )
					
					_aItem	:= {}
					_aItem	:= {	{ "D3_COD" 		, (_cAlias)->FILHO_PRODUTO 				,NIL},;
									{ "D3_UM" 		, (_cAlias)->FILHO_UM 					,NIL},; 
									{ "D3_QUANT" 	, Ceiling((_cAlias)->FILHO_AJUSTE)		,NIL},;
									{ "D3_CONTA" 	, SB1->B1_CONTA 						,NIL},;
									{ "D3_LOCAL" 	, (_cAlias)->FILHO_LOCAL 				,NIL},;
									{ "D3_GRUPO" 	, SB1->B1_GRUPO 						,NIL},;
									{ "D3_LOTECTL" 	, CriaVar("D3_LOTECTL")					,NIL},;
									{ "D3_DTVALID" 	, _dDtValid								,NIL},;
									{ "D3_LOCALIZ" 	, CriaVar("D3_LOCALIZ")					,NIL},;
									{ "D3_SERVIC" 	, _cServWMS								,NIL}}

					aAdd(_atotitem,_aitem)
					
				EndIf
		
				(_cAlias)->(DbSkip())
			
			EndDo
			
			cMsgLock := "Validando Locks na SB2 "
			
			if  .T.//!ZGENLOCK(cMsgLock ,"SB2" ,_aRecSB2)
				//Realiza a requisicao do material perdido ou utilizado a mais que a estrutura para a Ordem de Producao
				If _lJob
					MSExecAuto({|x,y,z| MATA241(x,y,z)},_aCab,_atotitem,3)
				Else
					MsAguarde({|| MSExecAuto({|x,y,z| mata241(x,y,z)},_aCab,_atotitem,3) },"Incluindo...") //Inclusao
				EndIf

				If lMsErroAuto
					_cTexto := ""
					_aError := GetAutoGRLog()
					For _nPos := 1 To Len(_aError)
						If !Empty((AllTrim(_aError[_nPos])))  	
							_cTexto	:= 	Upper(AllTrim(_aError[_nPos])) + CRLF
							Aadd(_aMensErro,_cTexto)
						EndIf		
					Next _nPos		
					_lRet := .F.	
					DisarmTransaction()
				EndIf	
			Else
				_lRet := .F.
				CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - MATA421 Produtos com Lock na SB2- OP: "+Alltrim(__cOp)+".")
				CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - RequisiCAo serA Abortada: "+Alltrim(__cOp)+".")
				DisarmTransaction()
			EndIF
		End Transaction	
	EndIf

	If _lRet .and. !Empty(_cDocSD3)
		// Adiciona o emprestimo no controle de emprestimo.
		// Altera o Endereco de Destino para itens que controlam WMS na DCF.
		_lRet := zGrvSZI(_cOp, _cDocSD3, _cProdPai,_lCtrlWMS )
	EndIf

	(_cAlias)->(DbCloseArea())

Return(_lRet)


/*/{Protheus.doc} zProcApont()
Realiza o apontamento de Producao.
@author 	Evandro Mariano
@since 		04/05/2022
@version 	1.0
@obs		         
/*/

Static Function zProcApont(_cOP, _cProduto, _cRecurso, _nQtdeOP, cIDMes, cChassi, cNumMotor, cFabMod, _aBackFlush, _lZera, _cFase )
Local _lRet			:= .T.							As Logical
Local _aMata681		:= {}							As Array
Local _aError		:= {}							As Array
Local _aRecSB2 		:= {}							As Array
Local _cOperac		:= "01"							As Character	
Local _cTipoPRD		:= ""							As Character
Local _cTexto		:= ""							As Character	
Local cUpdate 		:= ""							As Character
Local cMsgLock 		:= ""							As Character
Local _nPos

Default	cIDMes		:= ""
Default	cChassi		:= ""
Default	cNumMotor	:= ""
Default	cFabMod		:= ""
Default _lZera		:= .T.

	Private lMsErroAuto 	:= .F.	// variavel que define que o help deve ser gravado no arquivo de log e que as informacoes estao vindo a partir da rotina automatica.
	//Private lMsHelpAuto 	:= .T.  // forca a gravacao das informacoes de erro em array para manipulacao da gravacao ao inves de gravar direto no arquivo temporario 
	Private lAutoErrNoFile 	:= .T.  //Variavel de Controle do GetAutoGRLog
	DbSelectArea("SB2")
	SB2->(DbSetOrder(1))
	
	If _lZera 
		//limpa a reserva e qaclass.
		cUpdate :=  " "
		cUpdate +=  " UPDATE " + RetSqlName("SB2")              						+ CRLF
		cUpdate	+=  " SET B2_QACLASS = 0, B2_RESERVA = 0, B2_QEMP = 0 "					+ CRLF
		cUpdate +=  " WHERE B2_FILIAL = '" + FWxFilial("SB2") + "'"						+ CRLF    
		cUpdate +=  " AND B2_LOCAL = 'PRD' "				     						+ CRLF
		cUpdate +=  " AND ( B2_QACLASS <> 0  OR B2_RESERVA <> 0  OR B2_QEMP <> 0 ) "	+ CRLF
		cUpdate +=  " AND D_E_L_E_T_ = ' ' "                        					+ CRLF

		_nStatus := TcSqlExec(cUpdate)

		//limpa a reserva e qaclass.
		cUpdate :=  " "
		cUpdate +=  " UPDATE " + RetSqlName("SB8")              						+ CRLF
		cUpdate	+=  " SET B8_QACLASS = 0, B8_EMPENHO = 0 "								+ CRLF
		cUpdate +=  " WHERE B8_FILIAL = '" + FWxFilial("SB8") + "'"						+ CRLF    
		cUpdate +=  " AND B8_LOCAL = 'PRD' "				     						+ CRLF
		cUpdate +=  " AND ( B8_QACLASS <> 0 OR B8_EMPENHO <> 0 ) "						+ CRLF
		cUpdate +=  " AND D_E_L_E_T_ = ' ' "                        					+ CRLF

		_nStatus := TcSqlExec(cUpdate)
		_lZera := .F. 
		CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - Inicio - Apontamento Producao - MATA681 - OP: "+Alltrim(_cOP)+".")
	Endif 

	SB1->(DbSetOrder(1))
	If SB1->(MsSeek(XFilial("SB1")+_cProduto))  //posicionar o SB1
	
		SB2->(MsSeek(xFilial("SB2") + SB1->B1_COD + "PRD" ) )
		aadd(_aRecSB2,SB2->(recno()) )
		cMsgLock := "Validando Locks na SB2"
		
		If !_lJob
			IncProc("OP: "+AllTrim(_cOp) + CRLF +" Produto: " + Alltrim(_cProduto) + " ... ")
		EndIf

		Begin Transaction
			if .T. //!ZGENLOCK(cMsgLock ,"SB2" ,_aRecSB2)
				_cTipoPRD := SB1->B1_TIPO
				SZZ->(DbGoto(_aBackFlush[01][01]))
				//Verificar se ja envia chassi, motor, ano, idmes
				Aadd(_aMata681 ,	{"H6_OP"	  	,_cOP  				,NIL})
				Aadd(_aMata681 ,	{"H6_PRODUTO" 	,_cProduto			,NIL})
				Aadd(_aMata681 ,	{"H6_OPERAC" 	,_cOperac			,NIL})
				Aadd(_aMata681 ,	{"H6_RECURSO" 	,_cRecurso			,NIL})
				Aadd(_aMata681 ,	{"H6_DTAPONT"  	,Date()				,NIL})  //SZZ->ZZ_DTINTEG
				Aadd(_aMata681 ,	{"H6_DATAINI"  	,Date() 			,NIL})  //SZZ->ZZ_HRINTEG
				Aadd(_aMata681 ,	{"H6_DATAFIN"	,Date() 			,NIL})
				Aadd(_aMata681 ,	{"H6_PT"     	,SZZ->ZZ_TP			,NIL})
				Aadd(_aMata681 ,	{"H6_LOCAL"  	,SZZ->ZZ_LOCAL		,NIL})
				Aadd(_aMata681 ,	{"H6_QTDPROD"	,_nQtdeOP  			,NIL})

				If !Empty(cChassi) //--Veiculo
					Aadd(_aMata681 ,	{"H6_XIDMES"    ,cIDMes		,NIL})
					Aadd(_aMata681 ,	{"H6_XCHASSI"  	,cChassi	,NIL})
					Aadd(_aMata681 ,	{"H6_XMOTOR"	,cNumMotor	,NIL})      
					Aadd(_aMata681 ,	{"H6_XANOMOD"	,cFabMod	,NIL}) 
				EndIf

				Aadd(_aMata681 ,	{"H6_OBSERVA"	,"TOTVSMES"  		,NIL})      

				MSExecAuto({|x| Mata681(x)},_aMata681)  // inclusAo

				If lMsErroAuto
					_aError := GetAutoGRLog()
					For _nPos := 1 To Len(_aError)
						If !Empty((AllTrim(_aError[_nPos])))  	
							_cTexto	+= 	AllTrim(_aError[_nPos]) + CRLF
							Aadd(_aMensErro,_cTexto)
						EndIf		
					Next _nPos	
					_lRet := .F.	
					DisarmTransaction()			
				Else
					CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - FIM - Apontamento Producao - MATA681 - OP: "+Alltrim(_cOP)+".")
				EndIf
			Else
				_lRet := .F.
				CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - MATA681 Produtos com Lock na SB2- OP: "+Alltrim(__cOp)+".")
				CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Trace001 - Apontamento da OP serA Abortada: "+Alltrim(__cOp)+".")
				DisarmTransaction()
			EndIf
		End Transaction
		
	EndIf

	If _lRet
		ZGRVSZZ( , "A", _aBackFlush, _nQtdeOP, SD3->D3_NUMSEQ )	//--Grava log na tabela SZZ
	EndIf

Return _lRet


/*/{Protheus.doc} zGrvSZI
Grava os emprestimos.
@author 	Evandro Mariano
@since 		04/05/2022
@version 	1.0
@obs
@history	GAP490  Revitaliza÷óo Pagamento Emprestimo Backflush
			-Criados novos campos para grava÷óo
/*/

Static Function	zGrvSZI(_cOp, _cDocSD3, _cProdPai,_lCtrlWMS)
Local _lRet 	:= .T.							As Logical
Local _cAlias	:= GetNextAlias()				As Character
Local _nErro    := 0							As Numeric
Local _aRecSZI  := {}
Local nX 		:= 1

Begin Sequence

	If Select( (_cAlias) ) > 0
		(_cAlias)->(DbCloseArea())
	EndIf

 	BeginSql Alias _cAlias //Define o nome do alias temporñrio 
		SELECT 	ISNULL( SD3.R_E_C_N_O_, 0)  AS  NREGSD3
		FROM  	%Table:SD3% SD3
		WHERE 	SD3.%notDel% 
			AND SD3.D3_FILIAL 	= %xFilial:SD3%
			AND SD3.D3_DOC		= %Exp:AllTrim(_cDocSD3)%
			AND SD3.D3_EMISSAO	= %Exp:DToS(dDataBase)%	
			AND SD3.D3_TM		= %Exp:AllTrim(__cTm)%
		    ORDER BY SD3.D3_DOC, SD3.D3_COD 
	EndSql
	
	If (_cAlias)->(Eof())
		Aadd(_aMensErro, "Nao localizado Movimentacao com numero de documento "+_cDocSD3)
		_lRet := .F.
		Break
	Endif

	(_cAlias)->(DbGotop())
	//Begin Transaction
		
		While (_cAlias)->(!Eof())
			SD3->(DbGoto((_cAlias)->NREGSD3))
			//GAP490  Novos campos
			//Gerar os registros individualmente
			SZI->(RecLock('SZI', .T. ))
				SZI->ZI_FILIAL 		:= FwXFilial("SZI")
				SZI->ZI_CODPRD 		:= SD3->D3_COD //_cProdPai
				SZI->ZI_LOCAL  		:= SD3->D3_LOCAL
				SZI->ZI_QTDEMPR		:= SD3->D3_QUANT
				SZI->ZI_DOCEMPR 	:= _cDocSD3 
				SZI->ZI_OPEMPR		:= _cOp//SD3->D3_OP  
				SZI->ZI_DATEMP		:= SD3->D3_EMISSAO 
				SZI->ZI_HOREMP		:= SubsTr(Time(),1,5)
				SZI->ZI_STATUS		:= "-"				// 1=Nao Pago;2= Pago Parcial;3=Pago Total; '-'=Processando
				SZI->ZI_SEQD3E		:= SD3->D3_NUMSEQ 
			SZI->(MsUnlock())
			aadd(_aRecSZI,SZI->(Recno()))
			(_cAlias)->(DbSkip())
		EndDo
		
		If _lCtrlWMS
			_lRet  := zUpdDCF(_cDocSD3, "205", .T.) 
			//_nErro := zFinOSWms( _cDocSD3, "205" )
			_lRet := (_nErro := zFinOSWms( _cDocSD3, "205" )) == 0
		EndIf

		If !_lRet .Or. _nErro > 0
		//	DisarmTransaction()
			Break 
		Endif 

		For nX := 1 to len(_aRecSZI)

			SZI->(DbGoto(_aRecSZI[nX]))
	
			SZI->(RecLock('SZI', .F. ))
				SZI->ZI_STATUS	:= "1"				// 1=Nao Pago;2= Pago Parcial;3=Pago Total; '-'=Processando
			SZI->(MsUnlock())

		Next nX
	//End Transaction

	(_cAlias)->(DbCloseArea())

End Sequence

Return _lRet

/*/{Protheus.doc} zUpdDCF
Altera o endereco de destino da Tabela DCF para liberacao do saldo no endereco BACKFLUSH		
@author 	CAOA - Fagner Ferraz Barreto
@since 		22/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zUpdDCF(_cDocSD3, _cServWMS,lGanho)
Local _lRet		:= .T.											As Logical
Local _cEndDes	:= SuperGetMV( "CMV_PCP103",,"BACKFLUSH") 		As Character
Local cUpdate 	:= ""											As Character

Default lGanho   := .T.
Default _cDocSD3 := ""

	//Altera o endereco de destino da Tabela DCF
	cUpdate :=  " "
	cUpdate += CRLF + " UPDATE " + RetSqlName("DCF") + "  DCF "
	cUpdate	+= CRLF + " SET DCF_ENDDES = '" + _cEndDes + "' "
    cUpdate += CRLF + " WHERE   DCF.DCF_FILIAL = '" + FWxFilial("DCF") + "'"
	cUpdate += CRLF + " 	AND DCF.DCF_SERVIC = '" + _cServWMS + "'"
	cUpdate += CRLF + "	    AND DCF.DCF_ORIGEM = 'SD3' "
    cUpdate += CRLF + "	    AND DCF.DCF_LOCAL  = 'PRD' "
	
	If !Empty(_cDocSD3)
		cUpdate += CRLF + " AND DCF.DCF_DOCTO = '" + _cDocSD3 + "'" 
	EndIf
	
	cUpdate += CRLF + " AND DCF.DCF_STSERV IN ('1','2')"
	cUpdate += CRLF + " AND DCF.D_E_L_E_T_ = ' ' "

	If TcSqlExec(cUpdate) < 0
		If _lJob
			Aadd(_aMensErro,"Erro ao gravar o Endereco de Destino na DCF")
			_lRet := .F.
		Else
			Help( ,, "Caoa",, TcSqlError() , 1, 0)
		EndIf
	EndIf
	
Return _lRet


/*/{Protheus.doc} zUpdD14
Zera o saldo negativo de entrega prevista causada nos cenarios de requisicao do emprestimo		
@author 	CAOA - Fagner Ferraz Barreto
@since 		22/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zUpdD14(_cDocSD3)
Local _lRet 	:= .T.											As Character
Local _cEndDes	:= 	SuperGetMV( "CMV_PCP103",,"BACKFLUSH") 		As Character

Default _cDocSD3 := ""
	cUpdate :=  " "
	cUpdate +=  " UPDATE " + RetSqlName("D14") + " D14 "											+ CRLF
	cUpdate	+=  " SET D14_QTDEPR = '0' "															+ CRLF
	cUpdate +=  " WHERE D14_FILIAL = '" + FWxFilial("D14") + "'"									+ CRLF    
	cUpdate +=  " AND D14_ENDER = '" + _cEndDes + "'"												+ CRLF
	cUpdate +=  " AND D14_QTDEPR <> 0 "																+ CRLF
	cUpdate +=  " AND D14.D_E_L_E_T_ = ' '"    														+ CRLF
	cUpdate +=  " AND ( D14_PRODUT, D14_LOCAL ) IN ( SELECT DCF_CODPRO, DCF_LOCAL " 				+ CRLF
	cUpdate +=  " 									 FROM " + RetSQLName('DCF') + " DCF  " 			+ CRLF
	cUpdate +=  " 									 WHERE DCF_FILIAL = '" + FWxFilial("DCF") + "'"	+ CRLF  
	if !Empty(_cDocSD3)
		cUpdate +=  " 									 	AND DCF_DOCTO = '" + _cDocSD3 + "'"    		+ CRLF
	EndIf
	cUpdate +=  " 									 	AND DCF.D_E_L_E_T_ = ' ' ) "               	+ CRLF

	If TcSqlExec(cUpdate) < 0
		If _lJob
			Aadd(_aMensErro,"Erro ao zerar o campo D14_QTDEPR")
		Else
			Help( ,, "Caoa",, TcSqlError() , 1, 0)
		EndIf
		_lRet := .F.
	Else
		_lRet := .T.
	EndIf

Return _lRet


/*/{Protheus.doc} ZGRVSZZ
-- Grava SZZ		
@author 	
@since 		
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function ZGRVSZZ(aMsgErro, _cStatus, _aBackFlush, nQtdOP, _cSeqSD3)
Local _cErro		:= ""						As Character
Local nY			:= 0						As Numeric
Local _nX 			:= 0						As Numeric

Default aMsgErro	:= {}
Default _cSeqSD3	:= ""

	SB1->(DbSetOrder(1))

	If Len(aMsgErro) > 0
		For nY	:= 1 To Len(aMsgErro)
			_cErro += aMsgErro[nY]
		Next nY
	EndIf

	For _nX := 1 To Len(_aBackFlush)
		SZZ->(DbGoTop())
		SZZ->(DbGoTo(_aBackFlush[_nX][01]))
		If RecLock('SZZ', .F. )
			SZZ->ZZ_STATUS	:= _cStatus
			If _cStatus == "A"
				SZZ->ZZ_DTAPONT	:= Date()
				SZZ->ZZ_HRAPONT	:= Time()
				SZZ->ZZ_USUAPON	:= iif( _lJob , "JOB" , RetCodUsr() )
				SZZ->ZZ_NSEQD3 	:= _cSeqSD3
			ElseIf _cStatus == "E"
				SZZ->ZZ_OBSPRC := _cErro
			EndIf
			SZZ->(MsUnlock())
		EndIf
	Next _nX
Return()

//-------------------------------------
/*/{Protheus.doc} ZPJ1VLVEI
Valida Veiculos
@author 	DAC - Denilso
@since 		20/10/2020
@version 	1.0
@obs		Vverificar se veiculo ja esta cadastrado		         
/*/
//-------------------------------------
Static Function ZPJ1VLVEI(_cProduto, _cChassi, _cNumMotor, _cFabMod )
Local _nTamChassi	:= SuperGetMV( "CMV_PCP008"  ,,17)		As Numeric
Local _cAnoFab												As Character
Local _cAnoMod												As Character
Local _nValData												As Numeric

	If Empty(_cChassi)
		Aadd(_aMensErro, "Numero de Chassi nao informado")
		Return .F.
	EndIf
	
	If Len(AllTrim(_cChassi)) <> _nTamChassi
		Aadd(_aMensErro, "Numero de Chassi com tamanho divergente, verificar")
		Return .F.
	EndIf
	
	If Empty(_cNumMotor)
		Aadd(_aMensErro, "Numero do motor nao informado")
		Return .F.
	EndIf
	
	_cAnoFab 	:= SubsTr(_cFabMod,1,4)
	_cAnoMod 	:= SubsTr(_cFabMod,5,4)
	_nValData 	:= Val(_cAnoMod) - Val(_cAnoFab)
	If _nValData > 1  .or. _nValData < 0
		Aadd(_aMensErro,"Ano de Fabricacao e Modelo nao e permitido") 
		Return .F.
	EndIf

	//Quando for emprestimo o veiculo existira e nao podera retornar erro
	/*If SZZ->ZZ_STATUS <> "L"  
		VV1->(DbSetOrder(2))	//VV1_FILIAL+VV1_CHASSI
		If VV1->(MsSeek(xFilial('VV1')+_cChassi))
			Aadd(_aMensErro,{"VEICULO JA CADASTRADO","V"})
			Break
		EndIf
	Endif*/

 	//localizar a Marca
	VV2->(DbSetOrder(7))  //VV2_FILIAL+VV2_PRODUT
	If !VV2->(MsSeek(xFilial('VV2')+_cProduto))
		Aadd(_aMensErro, "MARCA DE VEICULO NAO CADASTRADA PARA O VEICULO")
		Return .F.
	Endif

Return .T.


/*/{Protheus.doc} ZPCPJV01
Chamada do Job de Processamento
Monta a empresa e chama o ZPCPJ002
@author 	Evandro Mariano
@since 		18/07/2022
@version 	1.0
@obs  U_ZPCPJB002("000001")		
/*/ 

User Function ZPCPJB002(aParam)
Local _lAbre	:= .F.						As Logical
Local _cEmpresa								As Character 		
Local _cFilial								As Character 
Local _cFase := "" 							As Character 

Default aParam := {"","01","2010022001",""}

_cFase    := aParam[1]
_cEmpresa := aParam[2]
_cFilial  := aParam[3]

Begin Sequence
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase + "] Iniciado processamento Backflush 3.0 ")
	
	_cEmpresa	:=	"01"
	_cFilial	:=  "2010022001"
	CONOUT("INICIANDO EMPRESA "+_cEmpresa)
	CONOUT("INICIANDO FILIAL "+_cFilial)
	RpcClearEnv()
	RpcSetType(3)
	Prepare Environment Empresa _cEmpresa Filial _cFilial Modulo "PCP"
	_lAbre		:= .T.
	
	CONOUT("INICIADA EMPRESA "+cEmpAnt)
	CONOUT("INICIADA FILIAL "+cFilAnt)
	U_ZPCPJ002(_cFase)
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - " + _cFase+ " ] Finalizado processamento Backflush 3.0")
	If 	_lAbre	
		Reset Environment
	EndIf
End Sequence
Return Nil


/*/{Protheus.doc} zPagEmpres
Verifica se tem saldo para pagamento de emprestimo backflush
@author 	CAOA - Fagner Ferraz Barreto
@since 		22/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zPagEmpres(_cProd1,_cProd2)
Local _lRet 		:= .T.						As Logical
Local _cAliasZI   	:= GetNextAlias()			As Character 
Local _cQry			:= ""						As Character 
Local _cServWMS		:= "207"					As Character 
Local _cDocSD3		:= " "						As Character 
Local _aCab			:= {}						As Array
Local _aItem 		:= {}						As Array
Local _atotitem		:= {}						As Array
Local _lCtrlWMS 	:= .F.						As Logical
Local _nQtdPgto		:= 0						As Numeric
Local _nTotItem     := 0
Local nTotReg 		:= 0						As Numeric
Local nCont			:= 0						As Numeric	
Local cProduto      := ""		
Local nQtdPag    := 0 
Private __cTm       := "556"					As Character 
Default _cProd1 := Space(TamSx3("B1_COD")[1] ) 
Default _cProd2 := Replicate( "Z" , TamSx3("B1_COD")[1] ) 

	SB1->( DbSetOrder(1) )
	
	IF Select(_cAliasZI ) > 0
		DbSelectArea(_cAliasZI)
		(_cAliasZI)->(DbCloseArea())
	EndIf

	_cQry +=  CRLF + " SELECT   ZI_FILIAL, 
	_cQry +=  CRLF + "			ZI_CODPRD, "
	_cQry +=  CRLF + "			ZI_LOCAL,  "
	_cQry +=  CRLF + "			B1_RASTRO, "
	_cQry +=  CRLF + "			B5_CTRWMS, "
	_cQry +=  CRLF + "			WMS, "
	_cQry +=  CRLF + "			ZI_QTDEMPR, "
	_cQry +=  CRLF + "			ZI_QTDPGEM, "
	_cQry +=  CRLF + "			SALDO_PAGAR, "
	_cQry +=  CRLF + "			SALDO_SB2, "
	_cQry +=  CRLF + "			NVL( D14_PAGBF  , 0 ) AS D14_PAGBF , "
	_cQry +=  CRLF + "			NVL( D14_QTDEST , 0 ) AS D14_QTDEST , "
	_cQry +=  CRLF + "			NVL( B8_SALDO   , 0 ) AS B8_SALDO, "
	_cQry +=  CRLF + "			RECSZI "
    _cQry +=  CRLF + "    FROM ( SELECT SZI.ZI_FILIAL, "
	_cQry +=  CRLF + "					SZI.ZI_CODPRD, "
	_cQry +=  CRLF + "					SZI.ZI_LOCAL,  "
	_cQry +=  CRLF + "					B1_RASTRO, "
	_cQry +=  CRLF + "					B5_CTRWMS,   "
    _cQry +=  CRLF + "                 	CASE "
	_cQry +=  CRLF + "						WHEN SB5.B5_CTRWMS = '1' "
	_cQry +=  CRLF + "						THEN SB5.B5_CTRWMS "
	_cQry +=  CRLF + "						ELSE '2' "
	_cQry +=  CRLF + "					END	AS WMS, "
	_cQry +=  CRLF + "					SZI.ZI_QTDEMPR, "
	_cQry +=  CRLF + "					SUM( SZI.ZI_QTDPGEM )                  OVER (PARTITION BY SZI.ZI_CODPRD ORDER BY SZI.ZI_CODPRD) AS ZI_QTDPGEM,   "
    _cQry +=  CRLF + " 		         	SUM( SZI.ZI_QTDEMPR - SZI.ZI_QTDPGEM ) OVER (PARTITION BY SZI.ZI_CODPRD ORDER BY SZI.ZI_CODPRD) AS SALDO_PAGAR, "
	_cQry +=  CRLF + "					( SB2.B2_QATU - SB2.B2_RESERVA - SB2.B2_QACLASS ) AS SALDO_SB2,  "
	_cQry +=  CRLF + "					SZI.R_E_C_N_O_ as RECSZI "
    _cQry +=  CRLF + "            FROM " + RetSQLName('SZI') + " SZI     "

    _cQry +=  CRLF + "           INNER JOIN " + RetSQLName('SB1') + " SB1         
    _cQry +=  CRLF + "              ON SB1.B1_FILIAL  = '" + FWxFilial('SB1') + "' "
    _cQry +=  CRLF + "             AND SB1.B1_COD     = SZI.ZI_CODPRD	        
    _cQry +=  CRLF + "             AND SB1.D_E_L_E_T_ = ' '         

    _cQry +=  CRLF + "           INNER JOIN " + RetSQLName('SB2') + " SB2         
    _cQry +=  CRLF + "              ON SB2.B2_FILIAL  = '" + FWxFilial('SB2') + "' "     
    _cQry +=  CRLF + "             AND SB2.B2_COD     = SB1.B1_COD        
    _cQry +=  CRLF + "             AND SB2.B2_LOCAL   = SZI.ZI_LOCAL	        
    _cQry +=  CRLF + "             AND SB2.D_E_L_E_T_ = ' '         

    _cQry +=  CRLF + "           INNER JOIN " + RetSQLName('SB5') + " SB5         
    _cQry +=  CRLF + "              ON SB5.B5_FILIAL  = '" + FWxFilial('SB5') + "' "
    _cQry +=  CRLF + "             AND SB5.B5_COD     = SB1.B1_COD     
    _cQry +=  CRLF + "             AND SB5.D_E_L_E_T_ = ' '         

    _cQry +=  CRLF + "           WHERE SZI.D_E_L_E_T_ = ' '      
    _cQry +=  CRLF + "             AND ( SZI.ZI_QTDEMPR - SZI.ZI_QTDPGEM ) > 0  " //and SZI.ZI_OPEMPR <> ' ' "
    _cQry +=  CRLF + "        ) TRB  

    _cQry +=  CRLF + "        OUTER APPLY ( SELECT D14_PRODUT, D14_LOCAL,  SUM(D14_PAGBF) D14_PAGBF, SUM(D14_QTDEST) D14_QTDEST, SUM(B8_SALDO) B8_SALDO   
    _cQry +=  CRLF + "                        FROM ( SELECT D14.D14_PRODUT, D14.D14_LOCAL, D14.D14_LOTECT, (CASE WHEN D14.D14_LOCAL   = 'PRD' THEN D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ) ELSE 0 END)  D14_PAGBF,   
    _cQry +=  CRLF + "                                      D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ) D14_QTDEST, 0 B8_SALDO   
    _cQry +=  CRLF + "                                 FROM " + RetSQLName('D14') + " D14      
    _cQry +=  CRLF + "                                WHERE D14.D14_FILIAL = '" + FWxFilial('D14') + "' "
    _cQry +=  CRLF + "                                  AND D14.D14_PRODUT = TRB.ZI_CODPRD  
    _cQry +=  CRLF + "                                  AND D14.D14_LOCAL  = TRB.ZI_LOCAL  
    _cQry +=  CRLF + "                                  AND D14.D_E_L_E_T_ = ' '  AND D14.D14_ESTFIS = '000007'  

    _cQry +=  CRLF + "                                UNION ALL   

    _cQry +=  CRLF + "                               SELECT SB8.B8_PRODUTO, SB8.B8_LOCAL, SB8.B8_LOTECTL, 0 D14_1, 0 D14_PAGBF, ((SB8.B8_SALDO) - (SB8.B8_EMPENHO) ) B8_SALDO   
    _cQry +=  CRLF + "                                 FROM " + RetSQLName('SB8') + " SB8      
    _cQry +=  CRLF + "                                WHERE SB8.B8_FILIAL  = '" + FWxFilial('SB8') + "' "
    _cQry +=  CRLF + "                                  AND SB8.B8_PRODUTO = TRB.ZI_CODPRD  
    _cQry +=  CRLF + "                                  AND SB8.B8_LOCAL   = TRB.ZI_LOCAL  
    _cQry +=  CRLF + "                                  AND SB8.B8_SALDO   > 0     
    _cQry +=  CRLF + "                                  AND SB8.D_E_L_E_T_ = '  '   
    _cQry +=  CRLF + "                             ) TR1    
    _cQry +=  CRLF + "                       GROUP BY D14_PRODUT, D14_LOCAL  
    _cQry +=  CRLF + "                    ) TR2  
	_cQry +=  CRLF + "  WHERE (SALDO_SB2 <> 0 OR D14_PAGBF <> 0 OR D14_QTDEST <> 0 OR B8_SALDO <> 0)
 	_cQry +=  CRLF + "   	AND ZI_CODPRD BETWEEN '"+ _cProd1 + "' AND '" + _cProd2 + "'  "
    _cQry +=  CRLF + "  ORDER BY B1_RASTRO DESC, ZI_CODPRD , RECSZI"

	memowrite('C:\temp\pcp2.sql', _cQry)
	DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQry), _cAliasZI, .T., .T. )
	DbSelectArea((_cAliasZI))	
	nTotReg := Contar(_cAliasZI,"!Eof()")

	If !_lJob
		ProcRegua( nTotReg )
	EndIf

	(_cAliasZI)->(DbGotop())
	If (_cAliasZI)->(EOF())
		If !_lJob
			MsgAlert( 'Nao ha dados retornados pela query principal', 'Erro no processamento BackFlush')
		EndIf
	Else
		
		DbSelectArea("SD3")
		cProduto  := ""
		
		While (_cAliasZI)->(!EOF())
			
			if cProduto <> (_cAliasZI)->ZI_CODPRD
				cProduto  := (_cAliasZI)->ZI_CODPRD
				_nTotItem := 0
			EndIf
			
			_aErroPagto:= {}
			_aItem     := {}
			lOk        := .T.

			If (_cAliasZI)->B1_RASTRO <> "L"
				If (_cAliasZI)->WMS == "1"
					_nQtdPgto := MIN((_cAliasZI)->SALDO_SB2-_nTotItem,(_cAliasZI)->D14_PAGBF-_nTotItem)
					_nQtdPgto := MIN(_nQtdPgto,(_cAliasZI)->ZI_QTDEMPR)
					_nQtdPgto := MIN(_nQtdPgto,(_cAliasZI)->SALDO_PAGAR-_nTotItem)
				Else
					_nQtdPgto := MIN((_cAliasZI)->SALDO_SB2 -_nTotItem,(_cAliasZI)->SALDO_PAGAR-_nTotItem)
					_nQtdPgto := MIN(_nQtdPgto           ,(_cAliasZI)->ZI_QTDEMPR )
				Endif
			Else
				If (_cAliasZI)->WMS == "1"
					_nQtdPgto := MIN((_cAliasZI)->SALDO_SB2 -_nTotItem,(_cAliasZI)->D14_PAGBF)
					_nQtdPgto := MIN(_nQtdPgto,(_cAliasZI)->B8_SALDO)
					_nQtdPgto := MIN(_nQtdPgto,(_cAliasZI)->SALDO_PAGAR-_nTotItem)
				Else
					_nQtdPgto := MIN((_cAliasZI)->SALDO_SB2 - _nTotItem,(_cAliasZI)->B8_SALDO)
					_nQtdPgto := MIN(_nQtdPgto,(_cAliasZI)->SALDO_PAGAR -_nTotItem)
				Endif
			EndIf

			_nQtdPgto := Int(_nQtdPgto)
			//_nQtdPgto := 200 // Cintia Tirar 

			If _nQtdPgto > (_cAliasZI)->D14_PAGBF .And. (_cAliasZI)->WMS == "1"
				//aadd(_aErroPagto, {'zPagEmpres', 'Prod : '+ AllTrim((_cAliasZI)->ZI_CODPRD) + ', Quantidade insuficiente para pagamento (CPD01), qtde : '+ cValToChar((_cAlias)->D14_PAGBF) })
				lOk := .F.
			EndIf

			If lOk == .T.
				If _nQtdPgto <= 0	
					//aadd(_aErroPagto, {'zPagEmpres', 'Prod : '+ AllTrim((_cAliasZI)->ZI_CODPRD) + ', Quantidade zerada' })
				Else
					_lRet 		:= .T.	
//					_lCtrlWMS	:= .T.
					nCont++

					If (_cAliasZI)->WMS == "1"
						_cServWMS 	:= "207"
						_lCtrlWMS	:= .T.
					Else 
						_lCtrlWMS	:= .F.	
						_cServWMS := ""
					EndIf

					// Incrementa a mensagem na regua.
					If !_lJob
						IncProc("Proc Produto: "+AllTrim((_cAliasZI)->ZI_CODPRD)+"- Item " + cValToChar(nCont) + " de " + cValToChar(nTotReg) + "...")
					EndIf

					If SB1->(!MsSeek(XFilial("SB1")+(_cAliasZI)->ZI_CODPRD ))  //posicionar o SB1
						aadd(_aErroPagto, {'zPagEmpres', 'Prod : '+ AllTrim((_cAliasZI)->ZI_CODPRD) + ', Produto nao encontrado na SB1'})
					Else

						If (_cAliasZI)->B1_RASTRO == "L"
							zBaixaLote( (_cAliasZI)->ZI_CODPRD, (_cAliasZI)->ZI_LOCAL, _nQtdPgto )
						Else
							Begin Transaction
								_cDocSD3 := GetSxeNum("SD3","D3_DOC")
								//_cDocSD3 := u_GetNUmSD3("SD3",2,"D3_DOC",.T., "c00000000")
								//U_CaoaNextNumero("SD3",2,"D3_DOC",.T., "c00000000")
								_aCab	 := {}
								_aCab 	 := {	{ "D3_DOC" 		, _cDocSD3	                , NIL},;
												{ "D3_TM" 		, __cTm		                , NIL},;
												{ "D3_EMISSAO" 	, dDataBase	                , NIL}}	

								_atotitem:= {}
								_aItem	 := {	{ "D3_COD" 		, (_cAliasZI)->ZI_CODPRD	, NIL},;
												{ "D3_UM" 		, SB1->B1_UM				, NIL},; 
												{ "D3_QUANT" 	, Round(_nQtdPgto, 3)		, NIL},;
												{ "D3_CONTA" 	, SB1->B1_CONTA 			, NIL},;
												{ "D3_LOCAL" 	, (_cAliasZI)->ZI_LOCAL 	, NIL},;
												{ "D3_GRUPO" 	, SB1->B1_GRUPO 			, NIL},;
												{ "D3_LOTECTL" 	, CriaVar("D3_LOTECTL")		, NIL},;
												{ "D3_LOCALIZ" 	, CriaVar("D3_LOCALIZ")		, NIL},;
												{ "D3_SERVIC" 	, _cServWMS					, NIL}}
								aAdd(_atotitem,_aitem)

								If _lRet
									//if cProduto <> (_cAlias)->ZI_CODPRD
									_lRet := zGeraMov(_aCab, _atotitem, 3 ) //--Gera requisicao para baixa do emprestimo BackFlush
										//cProduto  := (_cAlias)->ZI_CODPRD
									//EndIf
								EndIf
								
								//if _nTotItem <= _nQtdPgto
								//	_nTotItem += (_cAlias)->ZI_QTDEMPR
									
								//if(_cAlias)->ZI_QTDEMPR <= (_nQtdPgto - _nTotItem ) .OR. (_nQtdPgto - _nTotItem )  == 0
								if(_cAliasZI)->ZI_QTDEMPR <= _nQtdPgto  
									nQtdPag :=	 int((_cAliasZI)->ZI_QTDEMPR )
								else
									nQtdPag :=	 _nQtdPgto //- _nTotItem 
								endif
									
								If _lRet 
									if  !( _lRet:= zPagSZI(_cDocSD3, _lCtrlWMS,nQtdPag/*_nQtdPgto*/, (_cAliasZI)->ZI_CODPRD, (_cAliasZI)->ZI_LOCAL,(_cAliasZI)->RECSZI) )
										SD3->( RollBackSX8() )
									Else
										_nTotItem += nQtdPag
									endif
								EndIf
								
							End Transaction
						EndIf
					EndIf
				EndIf
			EndIf
					
			If Len(_aErroPagto) > 0
		//		WMSVTAviso('Erro',AllTrim(_aMensErro[1,2]))
		//		ZGRVSZZ(_aMensErro, "E", _aBackFlush, _nQtdApont)	//--Grava log na tabela SZZ

		//		FWAlertError('Ocorreram erros na execucao' + CRLF + AllTrim(_aMensErro[1,2]),'Erro no processamento BackFlush')

				If !_lJob
					//MsgAlert( AllTrim(_aErroPagto[1,2]), 'Erro no processamento BackFlush')
				EndIf
			EndIf
						
			(_cAliasZI)->(DbSkip())
			
		EndDo
		SD3->( DbCloseArea() )
	EndIf

	(_cAliasZI)->(DbCloseArea())

Return

/*/{Protheus.doc} zBaixaLote
Por lote, executa requisicao, pagto emprestimo, finalizacao OS via WMS
@author 	CAOA - Fagner Ferraz Barreto
@since 		24/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zBaixaLote( cCodProd, cLocal, nSaldoPg)
Local _lRet			:= .T.								As Logical
Local nQuantPg 		:= 0								As Numeric
Local _cAlias   	:= GetNextAlias()					As Character 
Local _cQry			:= ""								As Character 
Local _cServWMS		:= "207"							As Character 
Local _cDocSD3		:= ""								As Character 
Local _aCab			:= {}								As Array
Local _aItem 		:= {}								As Array
Local _atotitem		:= {}								As Array

	SB1->( DbSetOrder(1) )

    _cQry :=         "  SELECT * FROM (
    _cQry +=  CRLF + "          SELECT SB8.B8_PRODUTO, SB8.B8_LOCAL, SB8.B8_LOTECTL, SB8.B8_DTVALID,
    _cQry +=  CRLF + "               SUM(((SB8.B8_SALDO) - (SB8.B8_EMPENHO) )) B8_SALDO,    
    _cQry +=  CRLF + "               SUM( (CASE WHEN D14.D14_LOCAL   = 'PRD' THEN D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ) ELSE 0 END))  D14_PAGBF,       
    _cQry +=  CRLF + "               SUM( D14.D14_QTDEST-(D14.D14_QTDSPR+D14.D14_QTDEMP+D14.D14_QTDBLQ)) D14_QTDEST  
       
    _cQry +=  CRLF + "          FROM " + RetSQLName('SB8') + " SB8       
       
    _cQry +=  CRLF + "          LEFT JOIN D14010 D14          
    _cQry +=  CRLF + "            ON D14.D14_FILIAL = '" + FWxFilial('D14') + "'"      
    _cQry +=  CRLF + "           AND D14.D14_PRODUT = SB8.B8_PRODUTO          
    _cQry +=  CRLF + "           AND D14.D14_LOCAL  = SB8.B8_LOCAL        
    _cQry +=  CRLF + "           AND D14.D14_LOTECT = SB8.B8_LOTECTL
    _cQry +=  CRLF + "           AND D14.D_E_L_E_T_ = ' '             
       
    _cQry +=  CRLF + "         WHERE SB8.B8_FILIAL  = '" + FWxFilial('SB8') + "'"
    _cQry +=  CRLF + "           AND SB8.B8_PRODUTO = '" + cCodProd + "'"     
    _cQry +=  CRLF + "           AND SB8.B8_LOCAL   = '" + cLocal + "'"  
    _cQry +=  CRLF + "           AND SB8.D_E_L_E_T_ = '  ' 
       
	_cQry += CRLF + "	       GROUP BY SB8.B8_LOTECTL, SB8.B8_DTVALID, SB8.B8_PRODUTO, SB8.B8_LOCAL )" 
	_cQry += CRLF + "	WHERE D14_PAGBF > 0
	_cQry += CRLF + "	ORDER BY B8_DTVALID ASC, B8_LOTECTL

	DbUseArea( .T., "TOPCONN", TcGenQry(,,_cQry), _cAlias, .T., .T. )

	DbSelectArea((_cAlias))
	(_cAlias)->(DbGotop())

	If !(_cAlias)->(EOF())
		DbSelectArea("SD3")

		DbSelectArea((_cAlias))
		While (_cAlias)->(!EOF())	
			
			If SB1->(MsSeek(XFilial("SB1")+(_cAlias)->B8_PRODUTO ))  //posicionar o SB1
				If nQuantPg == nSaldoPg .Or. nSaldoPg <= 0 //--Se o valor a pagar for maior ou igual ao saldo disponivel, faz saida do while
					Exit
				EndIf

				nQtdEmp  := Iif( (_cAlias)->D14_PAGBF < nSaldoPg, (_cAlias)->D14_PAGBF, nSaldoPg )

				Begin Transaction
				_cDocSD3 := GetSxeNum("SD3","D3_DOC")
				//_cDocSD3 := u_GetNUmSD3("SD3",2,"D3_DOC",.T., "c00000000")
				//_cDocSD3 := NextNumero("SD3",2,"D3_DOC",.T., "c00000000")
				_aCab	 := {}
				_aCab 	 := {{ "D3_DOC"    , _cDocSD3	           , NIL},;
							{ "D3_TM"     , __cTm		           , NIL},;
							{ "D3_EMISSAO", dDataBase	           , NIL}}			

				_atotitem:= {}
				_aItem	:= {{ "D3_COD"     , (_cAlias)->B8_PRODUTO , NIL},;
							{ "D3_UM"      , SB1->B1_UM	           , NIL},; 
							{ "D3_QUANT"   , Round(nQtdEmp, 3)     , NIL},;
							{ "D3_CONTA"   , SB1->B1_CONTA         , NIL},;
							{ "D3_LOCAL"   , (_cAlias)->B8_LOCAL   , NIL},;
							{ "D3_GRUPO"   , SB1->B1_GRUPO         , NIL},;
							{ "D3_LOTECTL" , (_cAlias)->B8_LOTECTL , NIL},;
							{ "D3_LOCALIZ" , CriaVar("D3_LOCALIZ") , NIL},;
							{ "D3_SERVIC"  , _cServWMS             , NIL}}

				aAdd(_atotitem,_aitem)

					_lRet := zGeraMov(_aCab, _atotitem, 3 ) //--Gera requisicao para baixa do emprestimo BackFlush

					If _lRet .And. !( _lRet:= zPagSZI(_cDocSD3, .T.,nQtdEmp, (_cAlias)->B8_PRODUTO, (_cAlias)->B8_LOCAL))
						//SD3->( RollBackSX8() )
					Else
						nSaldoPg -= nQtdEmp
					EndIf

				End Transaction			
			EndIf

			(_cAlias)->( DbSkip() )
		EndDo

		SD3->( DbCloseArea() )
	EndIf

	(_cAlias)->( DbCloseArea() )

Return _lRet

/*/{Protheus.doc} zGeraMov
Gera requisicao para baixa de saldo do emprestimo BackFlush via exectauto mata241        
@author 	CAOA - Fagner Ferraz Barreto
@since 		24/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zGeraMov(aCab, aItens, nOpc)
Local _lRet 		:= .T.						As Logical
Local _cTexto		:= ""						As Character 
Local _aError									As Array
Local _nPos										As Numeric

Private lMsErroAuto 	:= .F.					As Logical 	// variavel que define que o help deve ser gravado no arquivo de log e que as informacoes estao vindo a partir da rotina automatica.
Private lAutoErrNoFile 	:= .T.  				As Logical	//Variavel de Controle do GetAutoGRLog

	Begin Transaction	
		//Realiza a requisicao do material perdido ou utilizado a mais que a estrutura para a Ordem de Producao
		If _lJob
			MSExecAuto({|x,y,z| MATA241(x,y,z)},aCab,aItens,nOpc)
		Else
			MsAguarde({|| MSExecAuto({|x,y,z| mata241(x,y,z)},aCab,aItens,3) },"Incluindo...") //Inclusao
		EndIf

		If lMsErroAuto
			If _lJob 
				_aError := GetAutoGRLog()
				For _nPos := 1 To Len(_aError)
					If !Empty((AllTrim(_aError[_nPos])))  	
						_cTexto	+= 	Upper(AllTrim(_aError[_nPos])) + CRLF
					EndIf		
				Next _nPos		
				memowrite("c:\temp\log" + SubStr(time(),4,2) +SubStr(time(),7,2)+ ".txt",_ctexto)
				aadd(_aErroPagto, {'zGeraMov', _cTexto})
			EndIf
			_lRet := .F.	
			DisarmTransaction()			 	
		EndIf	

	End Transaction	
Return _lRet

/*/{Protheus.doc} zPagSZI
Conclui e realiza o preenchimento dos dados de pagamento do emprestimo
@author 	CAOA - Fagner Ferraz Barreto
@since 		22/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function	zPagSZI(_cDocSD3, _lCtrlWMS, _nQtdPgto, _cProduto, _cLocal,_nSZIRec)
Local _lRet 											As Logical
Local cAliasQry		:= ""									As Character 
Local _nErro    	:= 0									As Numeric
Local _nSaldo 		:= 0									As Numeric
Local _nQtdePend	:= 0 									As Numeric
Local _aStruct		:= {}									As Array
Local _aSZI			:= {}									As Array		
Local _aRecSZI  	:= {}									As Array
Local _nPos 												As Numeric
Local _nParcial												As Numeric
Local _nX												As Numeric
default _nSZIRec := 0

Begin Sequence 
	cAliasQry := GetNextAlias()
	_lRet 		:= .F.  //Inicio com falso
	_nErro 		:= zFinOSWms( _cDocSD3, "207" ) //--No mov de requisicao a SD3 so e gerada apos a finalizacao da OS
	//_lRet  := IIf(_nErro > 0, .F., .T.)
	If _nErro > 0
		Break 
	Endif 
 
	/*  AVALIAR SE ESTARA POSICIONADO NO SD3 E ou se tera que realizar somatoria
  		BeginSql Alias _cAlias //Define o nome do alias temporñrio 
			SELECT 	ISNULL( SD3.R_E_C_N_O_, 0)  AS  NREGSD3
			FROM  	%Table:SD3% SD3
			WHERE 	SD3.%notDel% 
				AND SD3.D3_FILIAL 	= %xFilial:SD3%
				AND SD3.D3_DOC		= %Exp:AllTrim(_cDocSD3)%
				AND SD3.D3_EMISSAO	= %Exp:DToS(dDataBase)%	
				AND SD3.D3_TM		= %Exp:AllTrim(D3_TM)%
    	    ORDER BY SD3.D3_DOC, SD3.D3_COD 
		EndSql

		(_cAlias)->(DbGotop())
		While (_cAlias)->(!EOF())
			//GAP490  Novos campos
			//Gerar os registros individualmente
			SD3->(DbGoto((_cAlias)->NREGSD3))

	*/
	//DAC 27/11/2025 GAP490  Revitaliza÷óo Pagamento Emprestimo Backflush
	if _nSZIRec == 0
		BeginSql Alias cAliasQry
			SELECT SZI.R_E_C_N_O_ AS RECSZI
			FROM %Table:SZI% SZI
			WHERE SZI.ZI_FILIAL  = %xFilial:SZI%
			AND SZI.ZI_CODPRD  = %Exp:_cProduto%
			AND SZI.ZI_LOCAL   = %Exp:_cLocal%
			AND SZI.ZI_QTDEMPR <> SZI.ZI_QTDPGEM
			AND SZI.ZI_STATUS  <> '3'
			AND SZI.%NotDel%
		EndSql
		If (cAliasQry)->( Eof() )
			_cTexto := "Nao localizado dados para pagamento tabela SZI para o documento "+_cDocSD3
			aadd(_aErroPagto, {'zPagSZI', _cTexto})
			Break 
		Endif 
		while (cAliasQry)->( !Eof() )
			aadd(_aRecSZI,(cAliasQry)->RECSZI )
			(cAliasQry)->(DbSkip())
		EndDo
	Else
		aadd(_aRecSZI,_nSZIRec )
	EndIf

	_nSaldo 	:= _nQtdPgto			
	//While (cAliasQry)->( !Eof() )
	For _nX := 1 to Len(_aRecSZI)
		SZI->( DbGoTo( _aRecSZI[ _nX ] ))//(cAliasQry)->RECSZI ) )
		_nParcial 	:= 0 
		//Abater a diferen÷a
		_nQtdePend 	:= SZI->ZI_QTDEMPR - SZI->ZI_QTDPGEM
		//Caso tenha o saldo menor que a quantidade posso consumir o saldo
		If _nQtdePend	> _nSaldo  
			_nQtde 		:= SZI->ZI_QTDPGEM + _nSaldo
			_nSaldo 	:= 0
			_cStatus	:= "2"	//Pago Parcial
			_nParcial   := SZI->ZI_QTDEMPR - _nQtde
			_aSZI		:= {}
			//Caso seja pagamento com quantidade parcial devo incluir novo registro
			_aStruct 	:= SZI->(dbStruct())
			For _nPos := 1 To Len(_aStruct)
				Aadd( _aSZI, SZI->(FieldGet(FieldPos(_aStruct[_nPos,1])))) 
			Next 
		//Caso o saldo	seja menor ou igaul somente abater a diferen÷a 
		ElseIf _nQtdePend > 0			//If SZI->ZI_QTDEMPR	< _nSaldo senten÷a tanto para menor como para maior  
			_nQtde 		:= SZI->ZI_QTDPGEM + _nQtdePend		//SZI->ZI_QTDEMPR
			_nSaldo 	-= _nQtdePend		//SZI->ZI_QTDEMPR
			_cStatus	:= "3"	//Pago Total
		//Neste caso se nao atualizou por algum motivo
		ElseIf _nQtdePend == 0			//If SZI->ZI_QTDEMPR	< _nSaldo sentenca tanto para menor como para maior  
			_nQtde 		:= 0		//SZI->ZI_QTDEMPR
			_cStatus	:= "3"		//Pago Total

		    //quando for zerado status deve aparecer  encerrado 
			SZI->(RecLock('SZI', .F. ))
				SZI->ZI_STATUS		:= _cStatus				//Ç1=Nóo Pago;2= Pago Parcial;3=Pago Total			
			SZI->(MsUnlock())
			//(cAliasQry)->( DbSkip() )
			Loop
		EndIf

		//Caso seja pagamento com quantidade parcial devo incluir novo registro
		SZI->(RecLock('SZI', .F. ))
			SZI->ZI_QTDPGEM		:= _nQtde  		//( SZI->ZI_QTDPGEM + _nQtde )  //se parcial sera criado novo registro
			SZI->ZI_DOCPGEM		:= _cDocSD3		//SD3->D3_DOC
			SZI->ZI_DATPAG		:= Date()		//SD3->D3_EMISSAO
			SZI->ZI_HORPAG		:= SubsTr(Time(),1,5)
			SZI->ZI_STATUS		:= _cStatus				//Ç1=Nóo Pago;2= Pago Parcial;3=Pago Total			
			//Verificar esta em  dois campsos
			//SZI->ZI_OPPGEM 		:= SD3->D3_OP
			SZI->ZI_SEQD3P	:= SD3->D3_NUMSEQ
			//Caso tenha parcial fazer ajuste para inclusóo de novo registro com a diferen÷a nóo atendida 
			If _nParcial > 0 .And. Len(_aSZI) > 0
				SZI->ZI_QTDEMPR := SZI->ZI_QTDPGEM  //_nQtde
			Endif 
		SZI->(MsUnlock())
		//Caso ocorreu parcial gravar novo registro  
		If _nParcial > 0 .And. Len(_aSZI) > 0
			SZI->(RecLock('SZI', .T. ))
				For _nPos := 1  To Len(_aSZI)
					SZI->(FieldPut(_nPos, _aSZI[_nPos]))
				Next 	
			SZI->ZI_QTDEMPR := _nParcial
			SZI->ZI_QTDPGEM	:= 0
			SZI->(MsUnlock())
		Endif 
		//nóo tendo saldo devo sair 
		If _nSaldo <= 0
			Exit
		EndIf
		//(cAliasQry)->( DbSkip() )
	//EndDo		
	Next _nX
	/*
		If (cAliasQry)->( !EOF() )
			SZI->( DbGoTo( (cAliasQry)->RECSZI ) )
			SZI->(RecLock('SZI', .F. ))
			SZI->ZI_QTDPGEM	:= ( SZI->ZI_QTDPGEM + _nQtdPgto )
			SZI->(MsUnlock())
		EndIf
		(cAliasQry)->( DbCloseArea() )
	*/
	_lRet 	:= .T.
End Sequence	
If Select((cAliasQry)) <> 0
    (cAliasQry)->(DbCloseArea())
	Ferase(cAliasQry+GetDBExtension())
Endif 
Return _lRet


/*
=====================================================================================
Programa.:              zFinOSWms
Autor....:              CAOA - Fagner Ferraz Barreto
Data.....:              22/08/22
Descricao / Objetivo:   Finaliza ordem de servico WMS
=====================================================================================
*/
/*/{Protheus.doc} zFinOSWms
Finaliza ordem de servico WMS
@author 	CAOA - Fagner Ferraz Barreto
@since 		22/08/2022
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zFinOSWms( _cDocSD3, _cServWMS )

Local _lRet		:= .T.									As Logical
Local cAliasQry	:= ""									As Character 
Local aIDDcf	:= {}									As Array
Local nI		:= 0									As Numeric
Local nErro     := 0									As Numeric

Local aAreaSB1	:= SB1->( GetArea() )					As Array
Local lRet      := .T.									As Logical
Local cAliasD12 := Nil									As Character 
Local oMoviServ	:= WMSBCCMovimentoServico():New()		As object
Local lContinua  := .T.									As Logical
Local oOrdSerRev := Nil									As object
Local oOrdSerExe := Nil									As object
Local oRegraConv := Nil									As object
Local cListIdDcf := ""									As Character 
Local lExAuSpCp  := SuperGetMV("MV_WMSEASC",.F.,.F.)	As Logical
Local lChkSepara := .T.									As Logical
Local xErro := ""										As Character 
Local _cData     := DtoS(Date() - 7)

	cAliasQry := GetNextAlias()

	BeginSql Alias cAliasQry
		SELECT DCF.DCF_ID, DCF.R_E_C_N_O_ RECNODCF,DCF.DCF_STSERV, DCF.DCF_DATA
		  FROM %Table:DCF% DCF
		 WHERE DCF.DCF_FILIAL  = %xFilial:DCF%
		   AND DCF.DCF_SERVIC  = %Exp:_cServWMS%
		   AND DCF.DCF_DOCTO   = %Exp:_cDocSD3%
		   AND DCF.DCF_STSERV IN ('1','2')
		   AND DCF.DCF_DATA >= %Exp:_cData%
		   AND DCF.%NotDel%
	EndSql

	(cAliasQry)->(DbGoTop())
	(cAliasQry)->(dbEval({|| aAdd( aIDDcf,{(cAliasQry)->DCF_ID,(cAliasQry)->RECNODCF, (cAliasQry)->DCF_DATA})}))
	//(cAliasQry)->(dbEval({|| aAdd( aRecDcf,(cAliasQry)->RECNODCF)}))
	(cAliasQry)->(dbCloseArea())

	If Len( aIDDcf ) > 0

		WMSCTPENDU() // Cria as temporarias - FORA DA TRANSACAO
		WMSCTPRGCV() // Cria tabela temporaria - Convocacao

		oOrdSerExe := WMSDTCOrdemServicoExecute():New()
		oRegraConv := WMSBCCRegraConvocacao():New()

		oOrdSerExe:SetArrLib(oRegraConv:GetArrLib())

		For nI := 1 To Len( aIDDcf )
			
			cIDdcf     := aIDDcf[nI,2]
			if ValD13(aIDDcf[nI,1], StoD(aIDDcf[nI,3]) )
				Loop
			EndIf
			cListIdDcf := ""
			//oOrdSerExe:SetIdDCF(cIDdcf)
			oOrdSerExe:GoToDCF(cIDdcf ) // jñ executa o LoadData()
			
			//If oOrdSerExe:LoadData()
				If (lContinua := oOrdSerExe:ExecuteDCF()) .And. (lChkSepara := oOrdSerExe:oServico:ChkSepara()) .And. oOrdSerExe:GetOrigem() == "SC9"
					// Monta lista de ordem de servico executada
					cListIdDcf += "'" + aIDDcf[nI,1] + "'," 
				EndIf
			//EndIf

			If !lContinua
				lRet := .F.
			EndIf

			If lRet .And. !Empty(oRegraConv:GetArrLib())
				oRegraConv:LawExecute()
			EndIf

			// Verifica se ha mensagem de inconsistencia e o parametro de execucao automatica de separacao completa
			If !Empty(oOrdSerExe:aWmsAviso) .And. lExAuSpCp .And. !Empty(cListIdDcf)
				// Ajusta lista de ordem de servico executada
				cListIdDcf := SubsTr(cListIdDcf,1,Len(cListIdDcf)-1)
				oOrdSerRev := WMSDTCOrdemServicoReverse():New()
				oOrdSerRev:RevPedAut(cListIdDcf)
			EndIf

			If !lRet
				__cErro	:=	oOrdSerExe:GetErro()
				xErro += "DCF:" + CRLF + __cErro + CRLF
				aadd(_aErroPagto, {'zFinOSWms', "Erro Execucao OS WMS : "+__cErro})
			EndIf
		Next nI
		
		For nI := 1 to Len(aIDDcf)
	
			If !lRet
				nErro++
			Else
			
				cAliasD12 := GetNextAlias()
				BeginSql Alias cAliasD12
					SELECT D12.R_E_C_N_O_ RECNOD12, D12.D12_IDDCF
					  FROM %Table:D12% D12
					 WHERE D12.D12_FILIAL = %xFilial:D12%
					   AND D12.D12_IDDCF  = %Exp:aIDDcf[nI,1]%
					   AND D12.%NotDel%
				EndSql

				Do While lRet .And. (cAliasD12)->(!Eof())
					
					If ValD13((cAliasD12)->D12_IDDCF) 
						fSetD13Status( (cAliasD12)->RECNOD12 )
						(cAliasD12)->(dbSkip())
						Loop
					EndIf
					
					oMoviServ:GoToD12((cAliasD12)->RECNOD12)

					// Finaliza movimento
					oMoviServ:SetQtdLid(oMoviServ:nQtdMovto)
					oMoviServ:dDtGeracao := dDataBase	//oOrdServ:GetData()
					oMoviServ:cHrGeracao := Time() 		//oOrdServ:GetHora()
					oMoviServ:dDtInicio  := dDataBase 	//oOrdServ:GetData()
					oMoviServ:cHrInicio  := Time() 		//oOrdServ:GetHora()

					// Atualiza o D12 para finalizado
					oMoviServ:SetStatus("1")
					oMoviServ:SetDataFim(dDataBase)
					oMoviServ:SetHoraFim(Time())
					oMoviServ:SetRecHum(IIF(Type("__cCodUser") == "C", __cCodUser, RetCodUsr()))

					If oMoviServ:GetAtuEst()== "1"
						If oMoviServ:oMovServic:ChkRecebi();       // Enderecamento, Cross Docking
							.Or. oMoviServ:oMovServic:ChkTransf()  // Transferencia // Desfragmentacao(Transferencia)
							lRet := oMoviServ:RecEnter()
						ElseIf oMoviServ:oMovServic:ChkSepara();   // Apanhe
							.Or. oMoviServ:oMovServic:ChkReabast() // (Re)Abastecimento
							lRet := oMoviServ:RecExit()
						EndIf 
					EndIf
 
					If lRet
						oMoviServ:SetStatus("1")
						oMoviServ:UpdateD12(.T.)
						fSetD13Status( (cAliasD12)->RECNOD12 )
					EndIf

					(cAliasD12)->(dbSkip())
				EndDo
	//----------------------------------------------------------------			
				(cAliasD12)->(dbCloseArea())  
				
				If !lRet
					__cErro := oMoviServ:GetErro()
					xErro += "D12:" + CRLF + __cErro + CRLF
					aadd(_aErroPagto, {'zFinOSWms', "Erro Update D12 : "+__cErro})
				EndIf
			EndIf

			RestArea(aAreaSB1)
			oMoviServ:Destroy()						
		Next nI

		Memowrite("\backflush\logs\UPDATE_erro_d12.txt", xErro )
		WMSDTPRGCV() // Destroy tabela temporaria - convocacao
		WMSDTPENDU() // Destroy as temporarias - FORA DA TRANSACAO
	EndIf

	If _lRet .And. _cServWMS == "205"
		_lRet := zUpdD14(_cDocSD3) //--Verificar se devo incluir tratamento em caso de erro
	EndIf

Return nErro

/*/{Protheus.doc} fVerEtapa()
	Verifica se o semaforo esta ativo na execu÷óo manual
	@author 	Reinaldo Rabelo
	@since 		05/09/25
	@version 	undefined
	@param 		
	@type 		function
	@ Obs		
/*/

Static Function fVerEtapa(_cEtapa,lLock,lMsg)
Local lRet   := .F.															As Logical
Local _nPos  := 1															As Numeric
Local nEtapa := 1															As Numeric
Local aLock  := {"ZPCPS001","ZPCPS002","ZPCPS003","ZPCPS004","ZPCPJ002"}	As Array
Local _lLockByName := .F.													As Logical

Default _cEtapa := ""
Default lLock   := .T.
Default lMsg    := .T.

if _lJob
	Return(.T.)
EndIf

if !Empty(_cEtapa)

	Do Case
		Case _cEtapa == "000001"
			nEtapa := 1
		Case _cEtapa == "000002"
			nEtapa := 2
		Case _cEtapa == "000003"
			nEtapa := 3
		Case _cEtapa == "000004"
			nEtapa := 4
		Otherwise
			nEtapa := 5
	EndCase

	If lLock 
		If !LockByName(aLock[nEtapa],.T.,.T.)  

		//tentar locar por 10 segundos caso n?o consiga n?o prosseguir
			_lLockByName := .F.
			For _nPos := 1 To 15
				Sleep( 1000 ) // Para o processamento por 1 segundo
				If LockByName(aLock[nEtapa],.T.,.T.)
					_lLockByName := .T.
				EndIf
			Next	

			If !(_lLockByName)
				if nEtapa <> 5
					if !lMsg 
						MsgInfo(" ETAPA " + _cEtapa + " esta sendo executada, processo serñ Finalizado!")
					Else
						MsgInfo("Ja existe um processamento em execu÷óo rotina ZPCPS001 - ETAPA " + _cEtapa + ", aguarde!")
					EndIf
				EndIf
				lRet := .F.
			Else
				lRet :=  .T.
			EndIf
		Else
			lRet := .T.
		EndIf
	Else
		UnLockByName(aLock[nEtapa],.T.,.T.)
		lRet := .T.
	EndIf
Else
	lRet := .F.
EndIf

Return lRet

/*/{Protheus.doc} zWmsMonitor

@author 	Reinaldo Rabelo
@since 		22/11/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

User Function zWmsMonitor( _cServWMS )
Local lRet       := .T.											As Logical
Local lChkSepara := .T.											As Logical
Local lContinua  := .T.											As Logical
Local cAliasQry	 := ""											As Character 
Local cListIdDcf := ""											As Character 
Local xErro      := ""											As Character 	
Local cArmazem   := "PRD"										As Character 	
Local nI		 := 0											As Numeric
Local nErro      := 0											As Numeric
Local aAreaSB1	 := SB1->( GetArea() )							As Array
Local cAliasD12  := Nil											As Character 
Local oOrdSerRev := Nil											As object
Local oOrdSerExe := Nil											As object	
Local oRegraConv := Nil											As object
Local oMoviServ	 := WMSBCCMovimentoServico():New()				As object
Local lExAuSpCp  := SuperGetMV("MV_WMSEASC",.F.,.F.)			As Logical
Local aIDDcf	 := {}											As Array
Local _cData     := DtoS(MVUlmes())//DtoS(Date() - 7)

Default _cServWMS := '205'

	cAliasQry := GetNextAlias()
	
	zUpdDCF("",  _cServWMS , .T.) 

	BeginSql Alias cAliasQry
		SELECT DCF.DCF_ID, DCF.R_E_C_N_O_ RECNODCF,DCF.DCF_DOCTO, DCF.DCF_DATA
			FROM %Table:DCF% DCF
		WHERE   DCF.DCF_FILIAL  = %xFilial:DCF%
			AND DCF.DCF_SERVIC  = %Exp:_cServWMS%
			AND DCF.DCF_ORIGEM  = 'SD3'
		   	AND DCF.DCF_STSERV IN ('1','2')
		   	AND DCF.DCF_LOCAL  =  %Exp:cArmazem%
			AND DCF.DCF_DATA   >= %Exp:_cData%
			AND DCF.%NotDel%
		ORDER BY DCF.DCF_FILIAL,DCF.DCF_NUMSEQ
	EndSql
			//AND DCF.DCF_DOCTO = 'c00006J34'

	(cAliasQry)->(DbGoTop())
	(cAliasQry)->(dbEval({|| aAdd( aIDDcf,{(cAliasQry)->DCF_ID,(cAliasQry)->RECNODCF,(cAliasQry)->DCF_DATA })}))
	//(cAliasQry)->(dbEval({|| aAdd( aRecDcf,(cAliasQry)->RECNODCF)}))
	(cAliasQry)->(dbCloseArea())
	
	If !_lJob
		ProcRegua( Len( aIDDcf ) * 2 )
	EndIf
	
	WMSCTPENDU() // Cria as temporarias - FORA DA TRANSACAO
	WMSCTPRGCV() // Cria tabela temporaria - Convocacao
	
	If Len( aIDDcf ) > 0

		oOrdSerExe := WMSDTCOrdemServicoExecute():New()
		oRegraConv := WMSBCCRegraConvocacao():New()

		oOrdSerExe:SetArrLib(oRegraConv:GetArrLib())
		
		For nI := 1 To Len( aIDDcf )
			If !_lJob
				IncProc("Proc Emprestimo IDDCF: " + aIDDcf[nI,1] + " ... ")
			EndIf
			cIDdcf     := aIDDcf[nI,2]
			
			If ValD13(aIDDcf[nI,1], StoD(aIDDcf[nI,3]))
				Loop
			EndIf
			cListIdDcf := ""
			//oOrdSerExe:SetIdDCF(cIDdcf)
			oOrdSerExe:GoToDCF(cIDdcf ) // jñ executa o LoadData()
			
			//If oOrdSerExe:LoadData()
				If (lContinua := oOrdSerExe:ExecuteDCF()) .And. (lChkSepara := oOrdSerExe:oServico:ChkSepara()) .And. oOrdSerExe:GetOrigem() == "SC9"
					// Monta lista de ordem de servico executada
					cListIdDcf += "'" + aIDDcf[nI,1] + "'," 
				EndIf
			//EndIf

			If !lContinua
				lRet := .F.
			EndIf

			//If lRet .And. !Empty(oRegraConv:GetArrLib())
				oRegraConv:LawExecute()
			//EndIf

			// Verifica se ha mensagem de inconsistencia e o parametro de execucao automatica de separacao completa
			If !Empty(oOrdSerExe:aWmsAviso) .And. lExAuSpCp .And. !Empty(cListIdDcf)
				// Ajusta lista de ordem de servico executada
				cListIdDcf := SubsTr(cListIdDcf,1,Len(cListIdDcf)-1)
				oOrdSerRev := WMSDTCOrdemServicoReverse():New()
				oOrdSerRev:RevPedAut(cListIdDcf)
			EndIf

			If !lRet
				__cErro	:=	oOrdSerExe:GetErro()
				xErro += __cErro + CRLF
				aadd(_aErroPagto, {'zFinOSWms', "Erro Execucao OS WMS : "+__cErro})
			EndIf
		Next nI
		Memowrite("\backflush\logs\erro_dcf.txt", xErro )
		xErro := ""
		
	EndIf  	
	
	cAliasD12 := GetNextAlias()
	
	BeginSql Alias cAliasD12
		SELECT D12.R_E_C_N_O_ RECNOD12,D12.D12_DOC,D12.D12_IDDCF 
			FROM %Table:D12% D12
		WHERE D12.D12_FILIAL = %xFilial:D12%
			AND D12.%NotDel%
			AND D12.D12_STATUS IN ('-','2','4')
            AND D12.D12_SERVIC = '205'
            AND D12.D12_ORIGEM = 'SD3'
        	AND D12.D12_DTGERA >= %Exp:_cData%
        ORDER BY D12_IDDCF
	EndSql
			//AND D12.D12_DOC    = 'c00006J34'
	aIDDcf := {}
	(cAliasD12)->(DbGoTop())
	
	Do While (cAliasD12)->(!Eof())
		
		If !_lJob
			IncProc("Proc Emprestimo D12: Doc - " + cValToChar((cAliasD12)->D12_DOC) + " ... ")
		EndIf

		If ValD13((cAliasD12)->D12_IDDCF) 
			fSetD13Status( (cAliasD12)->RECNOD12 )
			(cAliasD12)->(dbSkip())
			Loop
		EndIf

		oMoviServ:GoToD12((cAliasD12)->RECNOD12)
		// Finaliza movimento
		oMoviServ:SetQtdLid(oMoviServ:nQtdMovto)
		oMoviServ:dDtGeracao := dDataBase	//oOrdServ:GetData()
		oMoviServ:cHrGeracao := Time() 		//oOrdServ:GetHora()
		oMoviServ:dDtInicio  := dDataBase 	//oOrdServ:GetData()
		oMoviServ:cHrInicio  := Time() 		//oOrdServ:GetHora()
		// Atualiza o D12 para finalizado
		oMoviServ:SetStatus("1")
		oMoviServ:SetDataFim(dDataBase)
		oMoviServ:SetHoraFim(Time())
		oMoviServ:SetRecHum(IIF(Type("__cCodUser") == "C", __cCodUser, RetCodUsr()))
		
		If oMoviServ:GetAtuEst()== "1"
			If oMoviServ:oMovServic:ChkRecebi();       // Enderecamento, Cross Docking
				.Or. oMoviServ:oMovServic:ChkTransf()  // Transferencia // Desfragmentacao(Transferencia)
				lRet := oMoviServ:RecEnter()
			ElseIf oMoviServ:oMovServic:ChkSepara();   // Apanhe
				.Or. oMoviServ:oMovServic:ChkReabast() // (Re)Abastecimento
				lRet := oMoviServ:RecExit()
			EndIf 
		EndIf
 		
		If lRet
			oMoviServ:SetStatus("1")
			oMoviServ:UpdateD12(.T.)
			fSetD13Status( (cAliasD12)->RECNOD12 )
		ELSE
			__cErro := oMoviServ:GetErro()
			xErro += __cErro + CRLF
			aadd(_aErroPagto, {'zFinOSWms', "Erro Update D12 : "+__cErro})
		EndIf
		(cAliasD12)->(dbSkip())
	
	EndDo
	//----------------------------------------------------------------			
	
	(cAliasD12)->(dbCloseArea())  
	RestArea(aAreaSB1)
	oMoviServ:Destroy()						
	WMSDTPRGCV() // Destroy tabela temporaria - convocacao
	WMSDTPENDU() // Destroy as temporarias - FORA DA TRANSACAO
	Memowrite("\backflush\logs\erro_d12.txt", xErro )


	If _cServWMS == "205"
		lRet := zUpdD14() //--Verificar se devo incluir tratamento em caso de erro
	EndIf
	//zAjusteD14()

Return nErro

/*/{Protheus.doc} zAjusteD14

@author 	CAOA - 
@since 		01/08/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function zAjusteD14()
Local cUpdate := ""

cUpdate += " UPDATE " + RetsqlName("D14") + " D14 "
cUpdate += " 				SET D14_QTDEP2 = 0 , "
cUpdate += "                    D14_QTDEPR = 0 , "
cUpdate += "                    D14_QTDSPR = 0  "
cUpdate += " WHERE D_E_L_E_T_ = ' ' "
cUpdate += "	AND (  D14.D14_QTDEST < 0 "
cUpdate += "        OR D14.D14_QTDES2 < 0  "
cUpdate += "        OR D14.D14_QTDEPR < 0 "
cUpdate += "        OR D14.D14_QTDEP2 < 0 "
cUpdate += "        OR D14.D14_QTDSPR < 0 "
cUpdate += "        OR D14.D14_QTDSP2 < 0 "
cUpdate += "        OR D14.D14_QTDEMP < 0 "
cUpdate += "        OR D14.D14_QTDEM2 < 0 "
cUpdate += "        OR D14.D14_QTDBLQ < 0"
cUpdate += "        OR D14.D14_QTDBL2 < 0"
cUpdate += "        OR D14.D14_QTDPEM < 0"
cUpdate += "        OR D14.D14_QTDPE2 < 0) "
cUpdate += "    AND D14_QTDEST <> 0 "

If TcSqlExec(cUpdate) < 0
	If _lJob
		Aadd(_aMensErro,"Erro ao zatualizar a D14")
	Else
		Help( ,, "Caoa",, TcSqlError() , 1, 0)
	EndIf
EndIf

cUpdate := ""

cUpdate += " UPDATE " + RetsqlName("D14") + " D14 "
cUpdate += " 				SET  D14.D14_QTDEP2   = 0  , "
cUpdate += "                     D14.D14_QTDEPR   = 0  , "
cUpdate += "                     D14.D14_QTDSPR   = 0  , "
cUpdate += "                     D14.D_E_L_E_T_   = '*', "
cUpdate += "                     D14.R_E_C_D_E_L_ = D14.R_E_C_N_O_ "
cUpdate += " WHERE D_E_L_E_T_ = ' ' "
cUpdate += "	AND (  D14.D14_QTDEST < 0 "
cUpdate += "        OR D14.D14_QTDES2 < 0  "
cUpdate += "        OR D14.D14_QTDEPR < 0 "
cUpdate += "        OR D14.D14_QTDEP2 < 0 "
cUpdate += "        OR D14.D14_QTDSPR < 0 "
cUpdate += "        OR D14.D14_QTDSP2 < 0 "
cUpdate += "        OR D14.D14_QTDEMP < 0 "
cUpdate += "        OR D14.D14_QTDEM2 < 0 "
cUpdate += "        OR D14.D14_QTDBLQ < 0"
cUpdate += "        OR D14.D14_QTDBL2 < 0"
cUpdate += "        OR D14.D14_QTDPEM < 0"
cUpdate += "        OR D14.D14_QTDPE2 < 0) "
cUpdate += "    AND D14_QTDEST <= 0 "

If TcSqlExec(cUpdate) < 0
	If _lJob
		Aadd(_aMensErro,"Erro ao zatualizar a D14")
	Else
		Help( ,, "Caoa",, TcSqlError() , 1, 0)
	EndIf
EndIf

Return

/*/{Protheus.doc} VALd13
Recebe 		
@author 	
@since 		08/12/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static Function ValD13(cIdDCF,dData)
Local lRet      := .T.
Local cQuery    := ""
local cAliasD13 := GetNextAlias()
Default cIdDCF  := ""
Default dData   := Date()

cQuery += " WITH "
cQuery += " EMPRESTIMOS AS "
cQuery += " ("
cQuery += "     SELECT DISTINCT SD3.D3_DOC, SD3.D3_IDDCF "
cQuery += "     FROM " + RetSqlName("SD3") + " SD3 "
cQuery += "     WHERE   SD3.D_E_L_E_T_ = ' ' "
cQuery += "     	AND SD3.D3_FILIAL = '" + FwxFilial("SD3") + "' "
cQuery += "     	AND SD3.D3_TM     = '007' "
cQuery += "     	AND SD3.D3_EMISSAO > '" + DtoS(dData - 30 ) + "'"
cQuery += " ),"
cQuery += " D13EMP AS "
cQuery += " ("
cQuery += "     SELECT D13_LOCAL, D13_ENDER, D13_PRODUT, D13_DOC, D13_TM, D13_QTDEST, D13_DTESTO, D13_HRESTO,D13_IDDCF "
cQuery += "     FROM " + RetSqlName("D13") + " D13 "
cQuery += "     WHERE   D13.D_E_L_E_T_ = ' ' "
cQuery += "     	AND D13.D13_FILIAL = '" + FwxFilial("D13") + "' "
cQuery += "     	AND D13.D13_ORIGEM = 'SD3' "
cQuery += "     	AND D13.D13_TM     = '999' "
cQuery += "     	AND D13.D13_ENDER  = 'DCE01'"
cQuery += " )"
cQuery += " SELECT *"
cQuery += " FROM ("
cQuery += "     SELECT D3_DOC, RTRIM(D13_PRODUT) D13_PRODUT, D13_TM, D13_DTESTO, D13_HRESTO, "
cQuery += "         COUNT(*) OVER (PARTITION BY D3_DOC, D13_PRODUT) AS REPETICAO,"
cQuery += "         D3_IDDCF, D13_IDDCF "
cQuery += "     FROM EMPRESTIMOS "
cQuery += "     	JOIN D13EMP ON  EMPRESTIMOS.D3_DOC   = D13EMP.D13_DOC "
cQuery += "         		    AND EMPRESTIMOS.D3_IDDCF = D13EMP.D13_IDDCF "
cQuery += " ) X"
cQuery += " WHERE X.D13_IDDCF = '" + cIdDCF + "' "

DbUseArea( .T., "TOPCONN", TcGenQry(,,cQuery), cAliasD13, .T., .T. )

If (cAliasD13)->(!Eof())
	lRet := .T.
	CONOUT("["+Left(DtoC(Date()),5)+"]["+Left(Time(),5)+"][ZPCPJ002 - IDDCF " + cIdDCF + "] IDDCF ja existe na D13 ")	
else
	lRet := .F.
EndIf

(cAliasD13)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} fSetD13Status
Recebe 		
@author 	
@since 		08/12/2025
@version 	undefined
@param 		
@type 		function
@ Obs		
/*/

Static function fSetD13Status(nRecno)
Local _nStatus := 0
Local cUpdate := ""

cUpdate := " Update " + RetSqlName("D12") + " Set D12_STATUS = '1' WHERE R_E_C_N_O_ =  " + alltrim(STr(nRecno)) + " "
_nStatus := TcSqlExec(cUpdate)


Return 

//***************************************************************************************************
User Function fSetDCF(_cDocSD3, _cServWMS,lGanho)
Return zUpdDCF(_cDocSD3, _cServWMS,lGanho)

//****************************************************************************************************

User Function fUpdD14(_cDocSD3)
Return zUpdD14(_cDocSD3)

//****************************************************************************************************

User Function zPCPPAGEMP(nOpc)
Local aParamBox := {}
Local aRet      := {}
Local _cProd1   := Space(TamSX3("B1_COD")[1])
Local _cProd2   := Replicate("Z",TamSX3("B1_COD")[1])
Local _nPos		:= 0
Local lRet      := .T.
Local _cLockByName := "zPagEmpres"
Local _lLockByName := .F.													As Logical

If !LockByName(_cLockByName,.T.,.T.)  
	//tentar locar por 10 segundos caso n?o consiga n?o prosseguir
	_lLockByName := .F.
	For _nPos := 1 To 10
		Sleep( 1000 ) // Para o processamento por 1 segundo
		If LockByName(_cLockByName,.T.,.T.)
			_lLockByName := .T.
		EndIf
	Next	

	If !(_lLockByName)
		MsgInfo("Pagamento de Emprestimo ja sendo executado aguarde", "aguarde!")
		lRet := .F.
	Else
		lRet :=  .T.
	EndIf
EndIf		

If lRet	
	if nOpc == 1
		aAdd(aParamBox,	{1, "Produto:" , _cProd1,"@!",""	,"SB1"	,""	 , 090, .F.}) // Tipo caractere
		aAdd(aParamBox,	{1, "Produto:" , _cProd2,"@!",""	,"SB1"	,""	 , 090, .F.}) // Tipo caractere

		If ParamBox(aParamBox,"Deseja Processar o Pagamento do Emprestimo.",@aRet)
			_cProd1	:= aRet[01]
			_cProd2	:= aRet[02]
			
		//If MsgYesNo( "Deseja Processar o Pagamento do Emprestimo ? " )
			Processa({|| zPagEmpres(_cProd1,_cProd2)}	,"Processando Pagamento de Emprestimos, aguarde...")
		Else
			MsgInfo( "Cancelado pelo Usuario" , "ATENCAO")
		EndIf
	else
		zPagEmpres()
	endif
EndIf

UnLockByName(_cLockByName,.T.,.T.)
	
Return		

//**************************************************************************************

/*/
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±ÚÄÄÄÄÄÄÄÄÄÄÂÄÄÄÄÄÄÄÄÄÄÄÂÄÄÄÄÄÄÄÂÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÂÄÄÄÄÄÄÂÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Fun‡…o    ³ GetNUmSD3³ Autor ³ Rabelo                ³ Data ³ 27.03.26 ³±±
±±ÃÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÁÄÄÄÄÄÄÄÁÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÁÄÄÄÄÄÄÁÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ Retorna o proximo numero na sequencia do arquivo           ³±±
±±ÃÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Sintaxe   ³ nExpr :=  U_GetNUmSD3(ExpC1,ExpN2,ExpC3,ExpL4,ExpC5)       ³±±
±±ÃÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Parametros³ ExpC1 = Alias do Arquivo.                                  ³±±
±±³          ³ ExpN2 = Ordem do Index para procura.                       ³±±
±±³          ³ ExpC3 = Campo a ser verificado, somente Char               ³±±
±±³          ³ ExpL4 = Se e' uma pesquisa (.F.) ou inicializacao (.T.)    ³±±
±±³          ³ ExpC5 = Variavel a ser pesquisada se ExpL4 igual .F.       ³±±
±±ÃÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³ Uso      ³ Generico (Tratamento em Rede)                              ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄÁÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
User Function GetNUmSD3(cAlias,nOrdem,cNomeCpo,lSomar,cVar)

Local cAliasAnt:=Alias()
Local nIndex:=IndexOrd()
Local nPosReg:=Recno()
Local cCampo
Local ti
Local nTamanho:=If(cNomeCpo == NIL .or. Empty(cNomeCpo),6,TamSX3(cNomeCpo)[1])

dbSelectArea(cAlias)
(cAlias)->(dbSeek(cFilial))
IF (cAlias)->(Eof())
	dbSelectArea(cAliasAnt)
	Return(StrZero(1,nTamanho))
Endif

nOrdem:=IIF(nOrdem==NIL,1,nOrdem)
dbSelectArea(cAlias)

(cAlias)->(dbSetOrder(nOrdem))

If lSomar

   Set SoftSeek On
   (cAlias)->(dbSeek(cFilial+'zz',.T.))
   Set SoftSeek Off
   (cAlias)->(dbSkip(-1))
   IF  cFilial == &(PrefixoCpo(cAlias)+"_FILIAL") .and. (cAlias)->(!Bof())
        cCampo:= &cNomeCpo
   else
        cCampo:= IIF(Empty(cCampo),"000000",cCampo)
   Endif

   cNumero  := Soma1(cCampo,nTamanho)

Else
   
   (cAlias)->(dbSeek(cFilial+cVar))
   If Found()

      	Set SoftSeek On
      	dbSeek(cFilial+'z')
    	Set SoftSeek Off

		IF (cAlias)->(!Bof())
	    	(cAlias)->(dbSkip(-1))
		Endif
      	cCampo := &cNomeCpo.
      	cCampo := IIF(Empty(cCampo),"000000",cCampo)
      	cNumero := Soma1(cCampo,nTamanho)
   Else
      	cNumero := cVar
   Endif

Endif

dbSelectArea(cAliasAnt)
dbSetOrder(nIndex)
dbGoTo(nPosReg)

Return( cNumero )

//*********************************************************************************

Static Function SetMaxSD3()
Local _cAlias   := GetNextAlias()
Local dDataFech := MvUlMes()
//Local cUltNum   := GetMv("CMV_MAXSD3",.F.,"00000000000")
Local cDataFech := DToS(dDataFech)

BeginSql Alias _cAlias

    SELECT MAX(D3.D3_DOC) MAXDOC 
    FROM %Table:SD3% D3
    WHERE   D3.D3_FILIAL = %xFilial:sd3%
        AND D3.D3_DOC BETWEEN '000000000' AND 'ZZZZZZZZZ' 
        AND D3.D3_EMISSAO = %Exp:cDataFech%
		AND D3.%notDel% 

EndSql

if (_cAlias)->(!Eof()) 

	DBSelectArea("SX6")
	SX6->(DbGoTop())
	If (SX6->(DbSeek(xFilial("SX6")+"CMV_MAXSD3")))
		
		RecLock("SX6", .F.)
			SX6->X6_CONTSPA := StrZero(month(dDataFech),2 ) + alltrim((_cAlias)->MAXDOC )
			SX6->X6_CONTENG := StrZero(month(dDataFech),2 ) + alltrim((_cAlias)->MAXDOC )
			SX6->X6_CONTEUD := StrZero(month(dDataFech),2 ) + alltrim((_cAlias)->MAXDOC )
		SX6->(MsUnlock())

	Else
		RecLock("SX6", .T.)
			SX6->X6_FIL     := xFilial("SX6")
			SX6->X6_VAR     := "CMV_MAXSD3"
			SX6->X6_TIPO    := "C"
			SX6->X6_DESCRIC := "Ultima numeracao do campo D3_DOC na Data do       "
			SX6->X6_DESC1   := "Ultimo Fechamento          "
			SX6->X6_DESC2   := " "
			SX6->X6_CONTEUD := StrZero(month(dDataFech),2 )+alltrim((_cAlias)->MAXDOC )
			SX6->X6_CONTSPA := StrZero(month(dDataFech),2 )+alltrim((_cAlias)->MAXDOC )
			SX6->X6_CONTENG := StrZero(month(dDataFech),2 )+alltrim((_cAlias)->MAXDOC )
			SX6->X6_PROPRI  := "U"
			SX6->X6_PYME    := " "
			SX6->X6_EXPDEST := " "
		SX6->(MsUnlock())
	EndIf
EndIf	

Return 

//SELECT DCF.DCF_ID,DCF.R_E_C_N_O_ RECNODCF,DCF.DCF_STSERV,DCF.DCF_DATA FROM DCF010 DCF WHERE  DCF.DCF_FILIAL = '2010022001' AND DCF.DCF_SERVIC = '207' AND DCF.DCF_DOCTO = 'c0000K2DF' AND DCF.DCF_STSERV IN ('1','2') AND DCF.DCF_DATA >= '20260319' AND DCF.D_E_L_E_T_= ' '"
