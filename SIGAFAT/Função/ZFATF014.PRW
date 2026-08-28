#Include "Totvs.CH"
#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              ZFATF014
Autor....:              CAOA - Evandro A Mariano dos Santos 
Data.....:              28/07/2022
Descricao / Objetivo:   Ajusta os limites de Credito
Doc. Origem:            
Solicitante:            Faturamento/Pecas
Uso......:              V.03
Obs......:              
@history    06/04/2023, DAC Denilso, 
            GRUPO CAOA GAP FIN108 - Revitalização Credito [ Montadora ]
            Unificação Peças com Montadora
=====================================================================================
*/

/*/{Protheus.doc} ZFATF014
Ajusta os limites de crédito do cliente, calculando títulos em atraso, títulos em aberto,
pedidos em BO e pedidos em faturamento, e gravando o resultado na SA1.
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version V.03
@project GRUPO CAOA - GAP FIN108 - Revitalização Credito [ Montadora ]
@param _cCliFat, character, Código do cliente de faturamento (vazio processa todos os clientes)
@param _cTpCred, character, Tipo de crédito utilizado
@param _cLoja, character, Loja do cliente
@param _lZera, logical, Quando .T. zera o limite de crédito das demais lojas do cliente
@return array, {_cRet, _nValAtr, _nValAbe, 0, _nValPed, _nValCred}; ou Nil quando já existe processo em andamento
@history 06/04/2023, DAC Denilso, GAP FIN108 - Revitalização Credito [ Montadora ] - Unificação Peças com Montadora
@history 28/11/2023, Nicolas Lima, GAP096 - Tratamento de concorrência via LockByName e reprocessamento
/*/
User Function ZFATF014(_cCliFat, _cTpCred, _cLoja, _lZera)

	Local _aArea      	:= GetArea()
	Local _nValAtr 		:= 0
	Local _nValAbe 		:= 0
	Local _nValBo 		:= 0
	Local _nValPed 		:= 0
	Local _nValCred		:= 0   //implementar para NCC como credito
	Local _cRet			:= ""
	Local _cPgNAval		:= AllTrim(SuperGetMV( "MV_CPNCLC" 	,,"")) 	//condição de pagamento não será avaliado LC
	Local _cPgFP 		:= AllTrim(SuperGetMV( "CMV_PEC018" ,,""))  //condição de pagamento Forplan = 005
	Local _cPgCAOA		:= AllTrim(SuperGetMV( "CMV_FAT007" ,,"")) 	//condição de pagamento CAOA
	Local _cTpOper      := AllTrim(SuperGetMV( "CAOA_TPLIM" ,,""))  //Tipos de Operação para analise do credito - CAOA   54;91;90;67;82;93

	//Ajustes referentes ao GAP096 -----
	Local _cChaveLock 	:= ""
	Local _nRecno 		:= SA1->(Recno())
	Local _cFilial 		:= FWCodEmp()
	Local _lRet 		:= .F.
	Local _lJob 		:= If( IsBlind(),.T.,.F.)

	Local _aRet 		:= {}
	Local _aNaoProc 	:= {}

	Local _cFilLc		:= ""

	Default _cCliFat 	:= ""
	Default _cLoja 		:= ""
	Default _cTpCred	:= ""
	Default _lZera		:= .F.

	_cChaveLock := "ZFATF014" + _cFilial + alltrim(str(_nRecno))

	//Garantir que o processamento seja unico
	If !LockByName(_cChaveLock ,.T.,.T.) //Entra se não conseguir lockar (já lockado)
		//Abre tela de processamento e aguarda a outra improtação terminar.
		FWMsgRun(,{||_lRet := zProcessaLock(_cChaveLock)} , "Processando", "Outra atualização em andamento, por favor aguarde...")
	Else
		_lRet := .T.
	EndIf

	If _lRet
		
		Begin Sequence
			
			IF ZF014VCLI(_cCliFat)
				//Tem que vir informando o Cliente
				If Empty(_cCliFat)
					//quando não informar o cliente faturamento avaliar todos os clientes
					ZFAT014GER(/*_cCliFat*/ ,/* _cLoja */)  //quando geral não enviar a loja
					Break
				Endif
				//Caso não venha a loja informado localizo a principal que deve ter a referencias do credito DAC 28/03/2023
				If Empty(_cLoja) .or. Empty(_cTpCred)
					_cLoja	:= ZFATF014LJ( _cCliFat, _cLoja, @_cTpCred)
				Endif
				//Se continuar vazio retorno os valores zerados
				If Empty(_cLoja) .or. Empty(_cTpCred)
					Break
				Endif

				SA1->(dbSetOrder(1))
				If SA1->(dbSeek(xFilial("SA1")+_cCliFat+_cLoja))
					_cFilLc := SA1->A1_XLCFIL
				EndIf

				If Empty(_cFilLc)
					Break
				Endif

				_nValAtr 	:= ZFATF14TAT(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA, _cFilLc) //Verifica os Titulos Em Atraso a mais de 3 dias.
				_nValAbe 	:= ZFATF14TAB(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA, _cFilLc) //Verifica os Titulos Em Aberto
	
				If _cFilLc == "1" // ANAPOLIS
		
					_nValBo  	:= ZFATF14TBF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Bo
					_nValPed 	:= ZFATF14TPF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Reserva/Em Faturamento/Em Separação
		
				ElseIf _cFilLc == "2" // FRANCO DA ROCHA
		
					_nValBo  	:= ZFATF14TBP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Bo
					_nValPed 	:= ZFATF14TPP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Reserva/Em Faturamento/Em Separação

				Else
					
					_nValBo  	+= ZFATF14TBF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Bo
					_nValPed 	+= ZFATF14TPF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Reserva/Em Faturamento/Em Separação
					
					_nValBo  	+= ZFATF14TBP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Bo
					_nValPed 	+= ZFATF14TPP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA) //Verifica os Pedidos Em Reserva/Em Faturamento/Em Separação

				Endif


				
				/*  Caso incluam credito avaliar se tem NCC para retornar credito, Financeiro CAOA informou que atualmente não calcula o credito para L.C.
				_nValCred 	:= ZProc040(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA)
				*/
				_cRet := ZFATF14SA1(_cCliFat, _cTpCred, _nValAtr, _nValAbe, _nValBo, _nValPed, _nValCred, _cLoja) //Grava os Dados na SA1
				//Zera todas as lojas que estão com tipo de limite igual a 0=não tem

				If _lZera
					ZF014ZERLC( _cCliFat , _cLoja, _cTpCred)
				EndIf

			Else
				_nValAtr  := 0
				_nValAbe  := 0
				_nValBo   := 0
				_nValPed  := 0
				_nValCred := 0 
			Endif
		
		End Sequence
		  
		//MsgInfo("Rotina lockada") //Retirar essa linha antes de subir em produção.

		AADD(_aRet, _cRet    )
		AADD(_aRet, _nValAtr )
		AADD(_aRet, _nValAbe )
		AADD(_aRet, 0 /*_nValBo*/) //BO não faz parte do calculo do limite disponivel
		AADD(_aRet, _nValPed )
		AADD(_aRet, _nValCred)
		//EndSequence
		UnLockByName(_cChaveLock ,.T.,.T.)
	Else
		If !_lJob
			MsgStop("Rotina não pode ser concluí­da." + CRLF + "Já existe um processo em andamento.","Erro",1,0,1)
			//MsgStop("O cliente: " + _cCliFat + " esta sendo processado por outra rotina, ")

			_lRet := .F.
			_aRet := Nil
			//Return _lRet
		Else
			Conout("[ZFATF014] Integração não pode ser concluí­do, já existe um processo em andamento.")
			_aRet := Nil
			//Return Nil
		ENDIF
		AADD(_aNaoProc, _cCliFat)
	EndIf

	RestArea(_aArea)

Return(_aRet)
//Return({_cRet, _nValAtr, _nValAbe, _nValBo, _nValPed, _nValCred})

/*/{Protheus.doc} ZFATF14TAT
Verifica os títulos em atraso há mais de 3 dias (parâmetro CMV_PEC027).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@param _cFilLc, character, Filial do limite de crédito ("1"=Anapolis, "2"=Franco da Rocha, demais=ambas)
@return numeric, Valor total dos títulos em atraso
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14TAT(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA, _cFilLc)

	Local _cAliasPesq  	:= GetNextAlias()
	Local _nValAtraso  	:= 0
	Local _nDiasAtraso	:= SuperGetMV( "CMV_PEC027"  ,,3 )
	Local _DtAtraso		:= Date()
	Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))
	Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))
	Local _cWhereFil	:= " " 

	If _cFilLc == "1"
		_cWhereFil := " AND SE1.E1_FILIAL = '" + Substring(_cFilAnapolis,1,6) + "' "	//MONTADORA
	ElseIf _cFilLc == "2"
		_cWhereFil := " AND SE1.E1_FILIAL = '" + Substring(_cFilFRocha,1,6) + "' "		//FRANCO
	Else
		_cWhereFil := " AND SE1.E1_FILIAL IN ('" + Substring(_cFilAnapolis,1,6) + "','" + Substring(_cFilFRocha,1,6) + "') "	//MONTADORA E FRANCO
	EndIf
	_cWhereFil := "%"+_cWhereFil+"%"

	Begin Sequence

		_DtAtraso := ( _DtAtraso - _nDiasAtraso )
		
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		
			SELECT SE1.E1_CLIENTE, SUM(SE1.E1_SALDO) AS TIT_VENCIDO 
			FROM %table:SE1% SE1 
			WHERE SE1.%notDel%																
				AND SE1.E1_CLIENTE 	= %Exp:_cCliFat%	
				//AND SE1.E1_VENCREA  < %Exp:Dtos(_DtAtraso)% -- 15/01/2026, Juliana solicitou a troca do vencto real com vencto original
				AND SE1.E1_VENCTO  < %Exp:Dtos(_DtAtraso)%
				AND SE1.E1_SALDO 	> 0 	
				AND SE1.E1_TIPO NOT IN ('NCC','RA')
				%Exp:_cWhereFil%
			GROUP BY SE1.E1_CLIENTE 
			ORDER BY SE1.E1_CLIENTE 

		EndSql
		
		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_VENCIDO == 0
			Break
		EndIf

		_nValAtraso := (_cAliasPesq)->TIT_VENCIDO

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_nValAtraso)


/*/{Protheus.doc} ZFATF14TAB
Verifica os títulos em aberto do cliente.
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@param _cFilLc, character, Filial do limite de crédito ("1"=Anapolis, "2"=Franco da Rocha, demais=ambas)
@return numeric, Valor total dos títulos em aberto
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14TAB(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA, _cFilLc)

	Local _cAliasPesq  	:= GetNextAlias()
	Local _nValAberto  	:= 0
	Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))
	Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))
	Local _cWhereFil	:= " " 

	If _cFilLc == "1"
		_cWhereFil := " AND SE1.E1_FILIAL = '" + Substring(_cFilAnapolis,1,6) + "' "	//MONTADORA
	ElseIf _cFilLc == "2"
		_cWhereFil := " AND SE1.E1_FILIAL = '" + Substring(_cFilFRocha,1,6) + "' "		//FRANCO
	Else
		_cWhereFil := " AND SE1.E1_FILIAL IN ('" + Substring(_cFilAnapolis,1,6) + "','" + Substring(_cFilFRocha,1,6) + "') "	//MONTADORA E FRANCO
	EndIf

	_cWhereFil := "%"+_cWhereFil+"%"	
	
	Begin Sequence


		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT SE1.E1_CLIENTE, SUM(SE1.E1_SALDO) AS TIT_ABERTO 
		FROM %table:SE1% SE1 
		WHERE SE1.%notDel%																
			AND SE1.E1_CLIENTE 	=  %Exp:_cCliFat%	
			AND SE1.E1_SALDO 	> 0 	
			AND SE1.E1_TIPO NOT IN ('NCC','RA')
			%Exp:_cWhereFil%
		GROUP BY SE1.E1_CLIENTE 
		ORDER BY SE1.E1_CLIENTE 
		EndSql

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_ABERTO == 0
			Break
		EndIf

		_nValAberto := (_cAliasPesq)->TIT_ABERTO

	End Sequence
	
	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_nValAberto)



/*/{Protheus.doc} ZFATF14TBP
Verifica os pedidos em BO da filial Franco da Rocha (VS1).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@return numeric, Valor total dos pedidos em BO (aplicado o fator de redução CMV_PEC035)
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14TBP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA)
	Local _cAliasPesq  	:= GetNextAlias()
	Local _nFatorRed    := SuperGetMV("CMV_PEC035",,0)
	Local _nValBO  		:= 0
	Local _cWhereVS1	:= ""
	Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))

	Begin Sequence
		//condição de pagamento Forplan = 005
		If _cTpCred == '1' .And. !Empty(_cPgFP)
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  IN "+ FormatIn(_cPgFP,";")
			//condição de pagamento CAOA
		ElseIf _cTpCred == '2'  .And. !Empty(_cPgCAOA)
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  IN "+ FormatIn(_cPgCAOA,";")
		EndIf
		//Caso esteja informado condição de pgto a vista não computar nos valores DAC 07/03/2023
		If !Empty(_cPgNAval) //Cond. de pagto. p/ venda a vista sem limite Credit
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  NOT IN  "+ FormatIn(_cPgNAval,";")
		Endif
		//verificar pelo tipo de operação utilizado em Anapolis
		_cWhereVS1 += " AND VS1.VS1_NUMORC 	= ( SELECT VS3.VS3_NUMORC "
		_cWhereVS1 += "						FROM "+ RetSQLName('VS3') +" VS3 "
		_cWhereVS1 += " 					JOIN " + RetSQLName('SF4') + " SF4  "
		_cWhereVS1 += " 						ON  SF4.F4_FILIAL  = '" + Substring(_cFilFRocha,1,6) + "' "
    	_cWhereVS1 += " 						AND SF4.F4_CODIGO  = VS3.VS3_CODTES "
		_cWhereVS1 += " 						AND SF4.F4_DUPLIC  = 'S' "
    	_cWhereVS1 += " 						AND SF4.D_E_L_E_T_ = ' ' "
		_cWhereVS1 += "						WHERE VS3.D_E_L_E_T_ 	= ' ' "
		_cWhereVS1 += "							AND	VS3.VS3_FILIAL 	= '"+_cFilFRocha+"' "
		_cWhereVS1 += "							AND VS3.VS3_NUMORC 	= VS1.VS1_NUMORC
		If !Empty(_cTpOper)
			_cWhereVS1 += "							AND VS3.VS3_OPER IN "+ FormatIn(_cTpOper,";") + " "
		Endif
		_cWhereVS1 += "							GROUP BY VS3.VS3_NUMORC )"
		_cWhereVS1 := "%"+_cWhereVS1+"%"

		//Procura os titulos em aberto no financeiro.
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário

			SELECT NVL(SUM(VS1.VS1_VTOTNF),0) AS TIT_VS1BO
			FROM %table:VS1% VS1 
			WHERE VS1.%notDel%																
				AND VS1.VS1_FILIAL 	= %Exp:_cFilFRocha%
				AND VS1.VS1_CLIFAT 	=  %Exp:_cCliFat%	
				AND VS1.VS1_FORPAG  <> ' '
				AND VS1.VS1_STATUS IN ('0','3')
				%Exp:_cWhereVS1%
		EndSql

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_VS1BO == 0
			Break
		EndIf

		If _nFatorRed > 0
			//para garantir que execute somente ate 100%
			If _nFatorRed > 100
				_nFatorRed := 100
			Endif
			_nValBO := (_cAliasPesq)->TIT_VS1BO * (_nFatorRed / 100)
		Else
			_nValBO := (_cAliasPesq)->TIT_VS1BO
		Endif

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_nValBO)



/*/{Protheus.doc} ZFATF14TBF
Verifica os pedidos em BO da filial Anapolis (SC5/SC6).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@return numeric, Valor total dos pedidos em BO (aplicado o fator de redução CMV_PEC035)
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14TBF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA)
	Local _cAliasPesq  	:= GetNextAlias()
	Local _nFatorRed    := SuperGetMV("CMV_PEC035",,0)
	Local _nValBO  		:= 0
	Local _cWhereSC5	:= ""
	Local _cWhereSC6	:= ""
	Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))


	Begin Sequence
		//condição de pagamento Forplan = 005
		If _cTpCred == '1' .And. !Empty(_cPgFP)
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  IN "+ FormatIn(_cPgFP,";")
			//condição de pagamento CAOA
		ElseIf _cTpCred == '2'  .And. !Empty(_cPgCAOA)
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  IN "+ FormatIn(_cPgCAOA,";")
		EndIf
		//Caso esteja informado condição de pgto a vista não computar nos valores DAC 07/03/2023
		If !Empty(_cPgNAval) //Cond. de pagto. p/ venda a vista sem limite Credit
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  NOT IN  "+ FormatIn(_cPgNAval,";")
		Endif
		//verificar pelo tipo de operação utilizado em Anapolis
		If !Empty(_cTpOper)
			_cWhereSC6 += " AND SC6.C6_OPER IN "+ FormatIn(_cTpOper,";") + " "
		Endif
		_cWhereSC5 := "%"+_cWhereSC5+"%"
		_cWhereSC6 := "%"+_cWhereSC6+"%"

		//Procura os titulos em aberto no financeiro.
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT NVL(SUM(SC6.C6_VALOR),0) AS TIT_SC6BO  
		FROM %Table:SC6% SC6  		
		JOIN %Table:SC5% SC5  		
			ON 	SC5.C5_FILIAL 	= SC6.C6_FILIAL
			AND SC5.C5_NUM		= SC6.C6_NUM	
			AND SC5.C5_CLIENTE  = SC6.C6_CLI
			AND SC5.C5_LOJACLI  = SC6.C6_LOJA	
			AND SC5.C5_NOTA     = ' '
			AND (SC5.C5_BLQ		<> ' ' OR SC5.C5_CONDPAG 	= ' ')
			AND SC5.%notDel%
			%Exp:_cWhereSC5%
		JOIN %Table:SF4% SF4 
			ON  SF4.F4_FILIAL = %Exp:Substring(_cFilAnapolis,1,6)%
    		AND SF4.F4_CODIGO = SC6.C6_TES
			AND SF4.F4_DUPLIC = 'S'
    		AND SF4.%notDel%
		WHERE SC6.C6_FILIAL 	= %Exp:_cFilAnapolis%
			AND SC6.C6_CLI     	= %Exp:_cCliFat%	
			AND SC6.%notDel%
			%Exp:_cWhereSC6%
		EndSql
		//			AND SC5.C5_LIBEROK NOT IN('E','S',' ')
		If (_cAliasPesq)->(Eof())  .Or. (_cAliasPesq)->TIT_SC6BO == 0
			Break
		EndIf

		If _nFatorRed > 0
			//para garantir que execute somente ate 100%
			If _nFatorRed > 100
				_nFatorRed := 100
			Endif
			_nValBO := (_cAliasPesq)->TIT_SC6BO * (_nFatorRed / 100)
		Else
			_nValBO := (_cAliasPesq)->TIT_SC6BO
		Endif

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif
Return(_nValBO)



/*/{Protheus.doc} ZFATF14TPP
Verifica os pedidos em Reserva / Em Faturamento / Em Separação da filial Franco da Rocha (VS1).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@return numeric, Valor total dos pedidos em faturamento
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14TPP(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA)
	Local _cAliasPesq  	:= GetNextAlias()
	Local _nValPed 		:= 0
	Local _cWhereVS1	:= ""
	Local _cFilFRocha 	:= AllTrim(SuperGetMV("CMP_FIL301 ",,"2010033001"))


	Begin Sequence

		//condição de pagamento Forplan = 005
		If _cTpCred == '1' .And. !Empty(_cPgFP)
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  IN "+ FormatIn(_cPgFP,";")
			//condição de pagamento CAOA
		ElseIf _cTpCred == '2'  .And. !Empty(_cPgCAOA)
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  IN "+ FormatIn(_cPgCAOA,";")
		EndIf

		//Caso esteja informado condição de pgto a vista não computar nos valores DAC 07/03/2023
		If !Empty(_cPgNAval) //Cond. de pagto. p/ venda a vista sem limite Credit
			_cWhereVS1 += " 	AND VS1.VS1_FORPAG  NOT IN  "+ FormatIn(_cPgNAval,";")
		Endif
	
		//verificar pelo tipo de operação utilizado em Anapolis
		_cWhereVS1 += " AND VS1.VS1_NUMORC 	= ( SELECT VS3.VS3_NUMORC "
		_cWhereVS1 += "						FROM " + RetSQLName('VS3') + " VS3 "
		_cWhereVS1 += " 					JOIN " + RetSQLName('SF4') + " SF4  "
		_cWhereVS1 += " 						ON  SF4.F4_FILIAL  = '" + Substring(_cFilFRocha,1,6) + "' "
    	_cWhereVS1 += " 						AND SF4.F4_CODIGO  = VS3.VS3_CODTES "
		_cWhereVS1 += " 						AND SF4.F4_DUPLIC  = 'S' "
    	_cWhereVS1 += " 						AND SF4.D_E_L_E_T_ = ' ' "
		_cWhereVS1 += " 					WHERE VS3.D_E_L_E_T_ 	= ' ' " "
		_cWhereVS1 += "							AND	VS3.VS3_FILIAL 	= '"+_cFilFRocha+"' "
		_cWhereVS1 += "							AND VS3.VS3_NUMORC 	= VS1.VS1_NUMORC
		If !Empty(_cTpOper)
			_cWhereVS1 += "							AND VS3.VS3_OPER IN "+ FormatIn(_cTpOper,";") + " "
		Endif
		_cWhereVS1 += "							GROUP BY VS3.VS3_NUMORC )"
		_cWhereVS1 := "%" + _cWhereVS1 + "%"

		//Procura os titulos em aberto no financeiro.
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário

			SELECT NVL(SUM(VS1.VS1_VTOTNF),0) AS TIT_PEDIDO
			FROM %table:VS1% VS1 
			WHERE VS1.VS1_FILIAL 	= %Exp:_cFilFRocha%
				AND VS1.VS1_CLIFAT 	=  %Exp:_cCliFat%	
				AND VS1.VS1_FORPAG  <> ' '
				AND VS1.VS1_STATUS IN ('R','F','4')
				AND VS1.%notDel% 
				%Exp:_cWhereVS1%

		EndSql

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_PEDIDO == 0
			Break
		EndIf

		_nValPed := (_cAliasPesq)->TIT_PEDIDO

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_nValPed)


/*/{Protheus.doc} ZFATF14TPF
Verifica os pedidos em Reserva / Em Faturamento / Em Separação da filial Anapolis (SC5/SC6).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _cTpOper, character, Tipos de operação a serem considerados
@param _cPgNAval, character, Condição de pagamento à vista (sem avaliação de LC)
@param _cPgFP, character, Condição de pagamento Forplan
@param _cPgCAOA, character, Condição de pagamento CAOA
@return numeric, Valor total dos pedidos em faturamento
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/

Static Function ZFATF14TPF(_cCliFat, _cTpCred, _cTpOper, _cPgNAval, _cPgFP, _cPgCAOA)
	Local _cAliasPesq  	:= GetNextAlias()
	Local _nValPed  	:= 0
	Local _cWhereSC5	:= ""
	Local _cWhereSC6	:= ""
	Local _cFilAnapolis := AllTrim(SuperGetMV("CMP_FIL201 ",,"2010022001"))

	Begin Sequence
		//condição de pagamento Forplan = 005
		If _cTpCred == '1' .And. !Empty(_cPgFP)
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  IN "+ FormatIn(_cPgFP,";")
			//condição de pagamento CAOA
		ElseIf _cTpCred == '2'  .And. !Empty(_cPgCAOA)
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  IN "+ FormatIn(_cPgCAOA,";")
		EndIf

		//Caso esteja informado condição de pgto a vista não computar nos valores DAC 07/03/2023
		If !Empty(_cPgNAval) //Cond. de pagto. p/ venda a vista sem limite Credit
			_cWhereSC5 += " 	AND SC5.C5_CONDPAG  NOT IN  "+ FormatIn(_cPgNAval,";")
		Endif

		//verificar pelo tipo de operação utilizado em Anapolis
		If !Empty(_cTpOper)
			_cWhereSC6 += " AND SC6.C6_OPER IN "+ FormatIn(_cTpOper,";") + " "
		Endif

		_cWhereSC5 := "%"+_cWhereSC5+"%"
		_cWhereSC6 := "%"+_cWhereSC6+"%"

		//Procura os titulos em aberto no financeiro.
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT NVL(SUM(SC6.C6_VALOR),0) AS TIT_PEDIDO  
		FROM %Table:SC6% SC6  		
		JOIN %Table:SC5% SC5  		
			ON 	SC5.C5_FILIAL 	= SC6.C6_FILIAL
			AND SC5.C5_NUM		= SC6.C6_NUM	
			AND SC5.C5_NOTA     = ' '
			AND SC5.C5_BLQ		= ' '
			AND SC5.C5_LIBEROK NOT IN( 'E') 
			AND SC5.C5_CONDPAG 	<> ' '
			AND SC5.%notDel%
			%Exp:_cWhereSC5%
		JOIN %Table:SF4% SF4 
			ON  SF4.F4_FILIAL =  %Exp:Substring(_cFilAnapolis,1,6)%
    		AND SF4.F4_CODIGO = SC6.C6_TES
			AND SF4.F4_DUPLIC = 'S'
    		AND SF4.%notDel%
		WHERE SC6.C6_FILIAL  = %Exp:_cFilAnapolis%
			AND SC6.C6_CLI   = %Exp:_cCliFat%	
			AND SC6.%notDel%
			%Exp:_cWhereSC6%
		EndSql

		If (_cAliasPesq)->(Eof()) .or. (_cAliasPesq)->TIT_PEDIDO == 0
			Break
		EndIf

		_nValPed := (_cAliasPesq)->TIT_PEDIDO

	End Sequence

	If Select((_cAliasPesq)) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_nValPed)


/*/{Protheus.doc} ZFATF14SA1
Grava os dados do limite de crédito na SA1 e define o status do crédito (A1_XSTAFP).
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCliFat, character, Código do cliente
@param _cTpCred, character, Tipo de crédito utilizado
@param _nValAtr, numeric, Valor dos títulos em atraso
@param _nValAbe, numeric, Valor dos títulos em aberto
@param _nValBo, numeric, Valor dos pedidos em BO
@param _nValPed, numeric, Valor dos pedidos em faturamento
@param _nValCred, numeric, Valor de crédito (NCC)
@param _cLoja, character, Loja do cliente
@return character, Status do crédito gravado em A1_XSTAFP ("1" a "5")
@history 28/03/2023, GAP FIN108 - Revitalização Credito [ Montadora ] - Ajuste para utilizar LC na Montadora como em Barueri
/*/
Static Function ZFATF14SA1(_cCliFat, _cTpCred, _nValAtr, _nValAbe, _nValBo, _nValPed, _nValCred, _cLoja)

	Local _cRet			:= ""
	Local _cWhere		:= ""
	Local _nSaldo		:= 0
	Local _cAliasPesq 	:= GetNextAlias()
	Local _aGrvLog		:= {}
	//Local _nPos
	//Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001")) // GAP474 - ANAPOLIS

	Begin Sequence
		//No caso de não estar informada a loja
		If !Empty(_cLoja)
			_cWhere := "AND SA1.A1_LOJA =  '"+_cLoja+"'"
		Endif
		_cWhere := "%"+_cWhere+"%"

		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT 	ISNULL(SA1.R_E_C_N_O_,0) NREGSA1
		FROM  %Table:SA1% SA1
		WHERE SA1.A1_FILIAL 	= %XFilial:SA1%
			AND SA1.A1_COD  	= %Exp:_cCliFat%
			AND SA1.%notDel%
			%Exp:_cWhere%

		EndSQL
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA1 == 0
			Break
		EndIf
		//conforme definido sí³ pode existir um tipo de credito  o select deve retornar somente 1 registro

		(_cAliasPesq)->(DbGoTop())
		While (_cAliasPesq)->(!Eof())
			SA1->(DbGoto((_cAliasPesq)->NREGSA1))
			If !SA1->(RecLock("SA1",.F.))
				Break
			EndIf
			If SA1->A1_XBLQLC == "1" //1 - Bloqueio Manual
				SA1->A1_XSTAFP	:= "5"
				_cRet := "5"
			ElseIf SA1->A1_XBLQLC == "2" //2-Descredenciado.
				SA1->A1_XTPCRED	:= "0"
				SA1->A1_XLC		:= 0
				SA1->A1_XFPATR	:= 0
				SA1->A1_XLMUSA	:= 0
				SA1->A1_XVALBO	:= 0
				SA1->A1_XPEDFP	:= 0
				SA1->A1_XFPSAL	:= 0
				SA1->A1_XBLQVEN := ""
				SA1->A1_XDTLC	:= CToD("//")
				SA1->A1_XSTAFP	:= "5"
				_cRet := "5"

			ElseIf SA1->A1_XTPCRED == "0" //0-Nao Possui.
				SA1->A1_XLC		:= 0
				SA1->A1_XFPSAL	:= 0
				SA1->A1_XDTLC	:= CToD("//")
				SA1->A1_XBLQVEN := ""
				SA1->A1_XSTAFP	:= " "
				_cRet := "2"

			Else
				//OneGate001 - nova empresa 90 | HMB
				If (SA1->A1_XLCFIL == "1") // GAP474 - ANAPOLIS
					_nSaldo := ( SA1->A1_XLC - ( _nValAbe  ) )
				Else
					_nSaldo := ( SA1->A1_XLC - ( _nValAbe  + _nValPed ) ) //_nSaldo := ( SA1->A1_XLC - ( _nValAbe + _nValBo + _nValPed ) )
				Endif
				SA1->A1_XFPATR	:= ZFATF14DIF(SA1->A1_XFPATR, _nValAtr, "A1_XFPATR", @_aGrvLog) //IiF(_nValAtr >= 0, _nValAtr	, 0)
				SA1->A1_XLMUSA	:= ZFATF14DIF(SA1->A1_XLMUSA, _nValAbe, "A1_XLMUSA", @_aGrvLog) //IiF(_nValAbe >= 0, _nValAbe	, 0)
				SA1->A1_XVALBO	:= ZFATF14DIF(SA1->A1_XVALBO, _nValBo , "A1_XVALBO", @_aGrvLog) //IiF(_nValBo  >= 0, _nValBo	, 0)
				SA1->A1_XPEDFP	:= ZFATF14DIF(SA1->A1_XPEDFP, _nValPed, "A1_XPEDFP", @_aGrvLog) //IiF(_nValPed >= 0, _nValPed	, 0)
				SA1->A1_XFPSAL	:= ZFATF14DIF(SA1->A1_XFPSAL, _nSaldo , "A1_XFPSAL", @_aGrvLog) //IiF(_nSaldo  >= 0, _nSaldo	, 0)
				If _nSaldo <= 0
					If SA1->A1_XSTAFP <> "2"
						Aadd(_aGrvLog,{ SA1->A1_XSTAFP, "2", "A1_XSTAFP"})
					EndIf
					SA1->A1_XSTAFP := "2" //FALTA DE SALDO
				ElseIf SA1->A1_XDTLC < Date()
					If SA1->A1_XSTAFP <> "4"
						Aadd(_aGrvLog,{ SA1->A1_XSTAFP, "4", "A1_XSTAFP"})
					EndIf
					SA1->A1_XSTAFP := "4" //CREDITO VENCIDO
				ElseIf SA1->A1_XFPATR > 0
					If SA1->A1_XBLQVEN == "1" // BLOQUEIA POR ATRASO SOMENTE SE O Bloq.Vencido = "1-SIM"
						If SA1->A1_XSTAFP <> "3"
							Aadd(_aGrvLog,{ SA1->A1_XSTAFP, "3", "A1_XSTAFP"})
						EndIf
						SA1->A1_XSTAFP := "3" //TITULOS EM ATRASO
					Else
						SA1->A1_XSTAFP := "1" //CREDITO DISPONIVEL
					EndIf
				Else
					If SA1->A1_XSTAFP <> "1"
						Aadd(_aGrvLog,{ SA1->A1_XSTAFP, "1", "A1_XSTAFP"})
					EndIf
					SA1->A1_XSTAFP := "1" //CREDITO DISPONIVEL
				EndIf
				_cRet := SA1->A1_XSTAFP
			EndIf

			SA1->(MsUnlock())
			//caso exista log para gravar
			//não gravar alinhado com Evandro e Aline - DAC 17/05/2023
			//If Len(_aGrvLog) > 0
			//	For _nPos := 1 To Len(_aGrvLog)
			//		U_ZGENLZA2(_aGrvLog[_nPos,1], _aGrvLog[_nPos,2], _aGrvLog[_nPos,3], /*_cTitulo*/, "AVALIACAO L.C.",/*_cUserSol*/)
			//	Next
			//Endif
			(_cAliasPesq)->(DbSkip())
		EndDo
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

Return(_cRet)

//----------------------------------------------------------------------------------------------------------
/*/{Protheus.doc} ZFATF14DIF
Retorna o valor a ser gravado no limite de crédito e, quando há divergência com o
valor atualmente gravado na SA1, adiciona o registro no array de log.
@type function
@author DAC Denilso
@since 13/04/2023
@version 12.1.17 / Superior
@project GRUPO CAOA - GAP FIN108 - Revitalização Credito [ Montadora ]
@param _nValSa1, numeric, Valor atualmente gravado na SA1
@param _nValCalc, numeric, Valor calculado pela avaliação
@param _cCampo, character, Nome do campo da SA1 avaliado
@param _aGrvLog, array, Array de log (por referência) que recebe {valor atual, valor novo, campo}
@return numeric, Valor a ser gravado (nunca negativo, arredondado em 2 casas)
/*/
Static Function ZFATF14DIF(_nValSa1, _nValCalc,_cCampo, _aGrvLog)
	Local _nValRet := Round(_nValSa1,2)
	Begin Sequence
		If Round(_nValSa1,2) <> Round(_nValCalc,2)
			_nValRet := Round(IiF(_nValCalc >= 0, _nValCalc	, 0),2)
			//Se esta zerado  o resultado da avaliação com o que já esta gravado não gravo log
			If _nValSa1 == 0 .And. _nValRet == 0
				Break
			Endif
			Aadd(_aGrvLog,{ _nValSa1, _nValCalc, _cCampo})
		Endif
	End Sequence
Return _nValRet

/*/{Protheus.doc} ZFATF014LJ
Localiza a loja detentora do limite de crédito do cliente e retorna também o tipo de crédito.
@type function
@author DAC Denilso
@since 28/03/2023
@version 12.1.17 / Superior
@project GRUPO CAOA - GAP FIN108 - Revitalização Credito [ Montadora ]
@param _cCliFat, character, Código do cliente
@param _cLoja, character, Loja do cliente (opcional; filtra a pesquisa)
@param _cTpCred, character, Tipo de crédito - retornado por referência (@)
@return character, Loja detentora do limite de crédito
/*/
Static Function ZFATF014LJ(_cCliFat, _cLoja, _cTpCred)
	Local _cAliasPesq	:= GetNextAlias()
	Local _cWhere		:= ""

	Default _cLoja		:= ""
	Default _cTpCred	:= ""

	Begin Sequence
		If !Empty(_cLoja)
			_cWhere := "	AND SA1.A1_LOJA = '"+_cLoja+"'"
		Endif
		_cWhere := "%"+_cWhere+"%"

		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT 	ISNULL(SA1.R_E_C_N_O_,0) NREGSA1
				FROM  %Table:SA1% SA1
				WHERE SA1.%notDel% 	
					AND SA1.A1_FILIAL   = %XFilial:SA1% 
					AND SA1.A1_COD  	= %Exp:_cCliFat%
					AND SA1.A1_XTPCRED NOT IN (' ','0') 
					%Exp:_cWhere%
		EndSQL
					/*AND 	(  	 SA1.A1_XTPCRED IN ('1','2') 
							 OR (SA1.A1_XTPCRED = '0' AND A1_XLC > 0) )
					*/	
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA1 == 0
			Break
		EndIf
		SA1->(DbGoto((_cAliasPesq)->NREGSA1))
		_cLoja		:= SA1->A1_LOJA
		_cTpCred	:= SA1->A1_XTPCRED
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif
Return _cLoja



//UTILIZADOS PELO DICIONíRIO
/*/{Protheus.doc} ZF014VTC
Validação para ajustar o valor do limite de crédito nas operações de inclusão/alteração.
Deve ser utilizada no X3_VALID do campo A1_XTPCRED.
@type function
@author DAC Denilso
@since 27/02/2023
@version 12.1.17 / Superior
@project GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalização Limite de credito)
@param _cCodCli, character, Código do cliente
@param _cLoja, character, Loja do cliente
@param _cXtpCred, character, Tipo de crédito do cliente
@return logical, .T. quando a validação foi tratada; .F. quando o tipo de crédito foi rejeitado
/*/
User Function ZF014VTC( _cCodCli, _cLoja, _cXtpCred)
	Local _lRet 		:= .T.
	Local _cAliasQry 	:= GetNextAlias()
	Local _nRegTab  	:= 0
	Local _nReg			:= SA1->(Recno())
	Local _lJob			:= IsBlind()


	Default _cCodCli	:= If(Type("M->A1_COD") 	== "C",M->A1_COD	,"")
	Default _cLoja		:= If(Type("M->A1_LOJA") 	== "C",M->A1_LOJA	,"")
	Default _cXtpCred	:= If(Type("M->A1_XTPCRED")	== "C",M->A1_XTPCRED,"")

	Begin Sequence
		//somente inclusí³o e ateração
		If !INCLUI .And. !ALTERA
			Break
		EndIf
		If Empty(_cCodCli) .Or. Empty(_cLoja) .Or. Empty(_cXtpCred)
			Break
		Endif
		//Caso não tenha limite zerar
		If _cXtpCred == "0"
			M->A1_XLC	:= 0
			M->A1_XDTLC	:= CtoD(Space(08))
			Break
		Endif

		If !ZF014VDUPL(_cCodCli, _cXtpCred, _cLoja)
			_cMsg := "Cliente ja possui registro com tipo de de credito em outra loja, não podendo existir mais de um tipo de credito por Cliente ! "
			Conout("[ZFAT014 - ZF014VTC]  Usuário "+RetCodUsr()+ CRLF + _cMsg + CRLF)
			If !_lJob
				MSGINFO( _cMsg, "[ZF014VTC] - Atenção" )
			Endif
			M->A1_XTPCRED	:= "0"
			M->A1_XLC		:= 0
			M->A1_XDTLC		:= CtoD(Space(08))
			_lRet := .F.
			Break
		Endif
		//Verificar se existe outro registro com tipo de credito
		BeginSql Alias _cAliasQry //Define o nome do alias temporário
		SELECT 	ISNULL(SA1.R_E_C_N_O_,0) NREGSA1
		FROM  %Table:SA1% SA1 
		WHERE 	SA1.A1_FILIAL 	= %xFilial:SA1% 
			AND SA1.A1_COD 		= %Exp:_cCodCli%
			AND SA1.A1_LOJA	   <> %Exp:_cLoja%	
			AND SA1.A1_XTPCRED	= %Exp:_cXtpCred%	
			AND SA1.%notDel%
		EndSql
		If (_cAliasQry)->(!Eof()) .And. (_cAliasQry)->NREGSA1 > 0
			_nRegTab := (_cAliasQry)->NREGSA1
		Endif
		//Caso não exista nenhum outro registro com esta opção de credito posso sair
		If _nRegTab == 0
			Break
		Endif
		//caso exista outro registro com este tipo de credito pego os valores do mesmo paa o atual e informo em mensagem
		//somente mostro msg para o Usuário para saber sobre mais de um registro com definição de credito
		SA1->(DbGoto( _nRegTab ))
		_cMsg := "Cliente já possui registro com este tipo de de credito na loja "+SA1->A1_LOJA+ " em relação a loja Atual "+M->A1_LOJA+" ! "
		Conout("[ZFAT014 - ZF014VTC]  Usuário "+RetCodUsr()+ CRLF + _cMsg + CRLF)
		If !_lJob
			_lRet 	:= MsgYesNo(_cMsg + CRLF + "DESEJA TROCAR A LOJA DENTENTORA DO credito ? ")
		Else
			_lRet	:= .T.
		Endif
		//Verificar se existe rotina rodando em JOB caso exista será necessí³rio ajustar as variaveis de memí³ria para tabela
		//Caso aceitou a troca da loja
		If _lRet
			M->A1_XTPCRED	:= _cXtpCred
			M->A1_XLC		:= SA1->A1_XLC
			M->A1_XDTLC		:= SA1->A1_XDTLC
			M->A1_XFPSAL 	:= SA1->A1_XFPSAL
			M->A1_XFPATR 	:= SA1->A1_XFPATR
			M->A1_XLMUSA 	:= SA1->A1_XLMUSA
			M->A1_XSTAFP 	:= SA1->A1_XSTAFP
			M->A1_XPEDFP 	:= SA1->A1_XPEDFP
			M->A1_XVALBO 	:= SA1->A1_XVALBO
			M->A1_XBLQLC 	:= SA1->A1_XBLQLC
			//M->A1_XMOTBLO	:= SA1->A1_XMOTBLO   //não alterar o motivo pois existe histí³rico para cada cliente conforme Aline
			M->A1_XFPSAL 	:= SA1->A1_XFPSAL
			M->A1_XBLQVEN	:= SA1->A1_XBLQVEN
			//Caso não aceitou volto o tipo de credito
		Else
			M->A1_XTPCRED	:= "0"
			M->A1_XLC		:= 0
			M->A1_XDTLC		:= CtoD(Space(08))
		Endif
		SA1->(DbGoto( _nReg ))
		//caso seja JOB gravar diretamente na tabela
		If _lJob
			SA1->A1_XTPCRED :=	M->A1_XTPCRED
			SA1->A1_XLC		:=	M->A1_XLC
			SA1->A1_XDTLC	:=	M->A1_XDTLC
			If _lRet
				SA1->A1_XFPSAL	:=	M->A1_XFPSAL
				SA1->A1_XFPATR 	:=	M->A1_XFPATR
				SA1->A1_XLMUSA 	:=	M->A1_XLMUSA
				SA1->A1_XSTAFP 	:=	M->A1_XSTAFP
				SA1->A1_XPEDFP 	:=	M->A1_XPEDFP
				SA1->A1_XVALBO 	:=	M->A1_XVALBO
				SA1->A1_XBLQLC 	:=	M->A1_XBLQLC
				//SA1->A1_XMOTBLO	:=	M->A1_XMOTBLO
				SA1->A1_XFPSAL 	:=	M->A1_XFPSAL
				SA1->A1_XBLQVEN	:=	M->A1_XBLQVEN
			EndIf
		Endif
	End Sequence
	If Select(_cAliasQry) <> 0
		(_cAliasQry)->(DbCloseArea())
		Ferase(_cAliasQry+GetDBExtension())
	Endif
	GetDRefresh()
Return _lRet

/*/{Protheus.doc} ZF014VDUPL
Verifica se existe outra loja do cliente com tipo de crédito diferente cadastrado;
retorna .F. quando encontra duplicidade.
@type function
@author DAC Denilso
@since 02/03/2023
@version 12.1.17 / Superior
@project GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalização Limite de credito)
@param _cCodCli, character, Código do cliente
@param _cTpCred, character, Tipo de crédito do cliente
@param _cLoja, character, Loja do cliente
@return logical, .T. quando não há outro tipo de crédito; .F. quando existe duplicidade
/*/
Static Function ZF014VDUPL(_cCodCli, _cTpCred, _cLoja)
	Local _lRet		:= .T.
	Local _cAliasPesq 	:= GetNextAlias()

	Begin Sequence
		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT COUNT(SA1.R_E_C_N_O_) AS SA1TOTREG
		FROM  %Table:SA1% SA1
		WHERE SA1.A1_FILIAL 	= %XFilial:SA1%
			AND SA1.A1_COD  	= %Exp:_cCodCli%
			AND SA1.A1_LOJA	   <> %Exp:_cLoja%	
			AND SA1.A1_XTPCRED NOT IN ( '0',' ', %Exp:_cTpCred%) 
			AND SA1.%notDel%
		EndSQL
		//		AND SA1.A1_XTPCRED NOT IN ( '0 ',' ')
		//			AND SA1.A1_XTPCRED  = %Exp:_cTpCred%
		If (_cAliasPesq)->(!Eof()) .And. (_cAliasPesq)->SA1TOTREG > 0
			_lRet	:= .F.
			Break
		EndIf
	End Sequence
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif
Return _lRet



/*/{Protheus.doc} ZFAT014GER
Reprocessa o limite de crédito de todos os clientes que possuem tipo de crédito
cadastrado (A1_XTPCRED diferente de ' ' e '0'), reprocessando os que falharem por lock.
@type function
@author DAC Denilso
@since 02/03/2023
@version 12.1.17 / Superior
@project GRUPO CAOA - GAP FIN100 - Campo Matriz Clientes (Revitalização Limite de credito)
@param _cCliFat, character, Código do cliente (opcional; vazio processa todos)
@param _cLoja, character, Loja do cliente (não utilizada na pesquisa geral)
@return logical, .T. quando processou ao menos um registro; .F. quando não há registros
/*/
Static Function ZFAT014GER(_cCliFat, _cLoja)
	Local _lRet			:= .T.
	Local _cAliasPesq 	:= GetNextAlias()
	Local _cWhere 		:= ""

	Local _aRet 		:= {}
	Local _aNaoProc 	:= {}

	Default _cCodCli	:= ""
	Default _cLoja		:= ""

	Begin Sequence
		If !Empty(_cCliFat)
			_cWhere += " AND  SA1.A1_COD = '"+_cCliFat +"' "
		Endif
		_cWhere := "%"+_cWhere+"%"

		BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT ISNULL(SA1.R_E_C_N_O_,0) NREGSA1
		FROM  %Table:SA1% SA1
		WHERE SA1.A1_FILIAL 	= %XFilial:SA1%
			AND SA1.A1_XTPCRED NOT IN ( '0',' ') 
			AND SA1.%notDel%
			%Exp:_cWhere%
			ORDER BY A1_COD
		EndSQL
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSA1 == 0
			_lRet	:= .F.
			Break
		EndIf
		While (_cAliasPesq)->(!Eof())
			SA1->(DbGoto((_cAliasPesq)->NREGSA1))
			
			//Iní­cio dos ajustes referentes ao GAP096
			_aRet := U_ZFATF014(SA1->A1_COD, SA1->A1_XTPCRED, SA1->A1_LOJA, .T. )
			
			If (_aRet == Nil) .or. (!Len(_aRet) > 0) //Se passar, função estava lockada, credito não calculado.
				AADD(_aNaoProc, { (_cAliasPesq)->NREGSA1, SA1->A1_COD, SA1->A1_XTPCRED, SA1->A1_LOJA, .T. })
			EndIf

			_aRet := {}
			//Fim dos ajustes referentes ao GAP096

			(_cAliasPesq)->(DbSkip())
		EndDo
	End Sequence

	//Iní­cio dos ajustes referentes ao GAP096
	If	Len(_aNaoProc) > 0 //Se houveram erros, calcula credito novamente.
		zReprocessa(_aNaoProc)
	EndIF
	//Fim dos ajustes referentes ao GAP096

	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif
Return _lRet


/*/{Protheus.doc} ZF014ZERLC
Zera os valores e datas de limite de crédito na SA1 para as demais lojas do cliente
que não utilizam limite (A1_XTPCRED em '0' ou ' ').
@type function
@author DAC Denilso
@since 03/04/2023
@version 2.0
@project GRUPO CAOA - Revitalização Limite de credito
@param _cCliFat, character, Código do cliente (obrigatório)
@param _cLoja, character, Loja detentora do limite (não é zerada)
@param _cTpCred, character, Tipo de crédito da loja detentora
@return logical, .T. quando o UPDATE foi executado com sucesso
/*/
Static Function ZF014ZERLC( _cCliFat, _cLoja, _cTpCred)
	Local _lRet         := .T.
	Local _lJob			:= IsBlind()
	Local _cQuery       := ""
	Local _nStatus

	Default _cCliFat    := ""
	Default _cLoja      := ""
	Default	_cTpCred	:= ""

	Begin Sequence
		If Empty(_cCliFat)
			Break
		Endif
		//Limpa registro que era Matriz anteriormente diferentes dos registros que  ? matriz DAC 24/02/2023
		_cQuery += "UPDATE " +RetSqlName("SA1")+ " SA1" 						+ CRLF
		_cQuery += "SET 	SA1.A1_XLC  	= 0 " 								+ CRLF
		_cQuery += " 	,	SA1.A1_XDTLC 	= '" + Space(08) + "'" 		        + CRLF
		_cQuery += " 	,	SA1.A1_XTPCRED 	= '0' " 		                    + CRLF
		_cQuery += " 	,	SA1.A1_XFPSAL 	= 0 " 		                        + CRLF
		_cQuery += " 	,	SA1.A1_XFPATR 	= 0 " 		                        + CRLF
		_cQuery += " 	,	SA1.A1_XLMUSA 	= 0 " 		                        + CRLF
		_cQuery += " 	,	SA1.A1_XSTAFP 	= '" + Space(01) + "'" 		        + CRLF
		_cQuery += " 	,	SA1.A1_XPEDFP 	= 0 " 		                        + CRLF
		_cQuery += " 	,	SA1.A1_XVALBO 	= 0 " 		                        + CRLF
		//_cQuery += " 	,	SA1.A1_XBLQLC 	= '0'" 	                	        + CRLF
		_cQuery += " 	,	SA1.A1_XBLQVEN 	= '" + Space(01) + "'" 		        + CRLF
		_cQuery += "WHERE SA1.D_E_L_E_T_    = ' '" 								+ CRLF
		_cQuery += " 	AND SA1.A1_FILIAL   = '"	+ XFilial("SA1") +"'"  		+ CRLF
		_cQuery += " 	AND SA1.A1_COD      = '"	+ _cCliFat +"'"  			+ CRLF
		If !Empty(_cLoja) .And. !Empty(_cTpCred) .And. 	_cTpCred <> "0"
			_cQuery += " 	AND SA1.A1_LOJA <> '"	+ _cLoja +"'"  				+ CRLF
		Else
			_cQuery += " 	AND SA1.A1_XTPCRED  IN ( '0',' ')  "  		            + CRLF
		Endif
		Begin Transaction
			_nStatus := TcSqlExec(_cQuery)
			if (_nStatus < 0)
				If !_lJob
					MSGINFO("Erro ao gravar dados do limite de credito tabela SA1 "+ TCSQLError() , "[CRMA980] - Atencao" )
				Endif
				Conout("[CRMA980] PROBLEMAS NO SELECT "+ CRLF + TCSQLError())
				_lRet := .F.
			EndIf
		End Transaction
	End Sequence
Return _lRet

/*/{Protheus.doc} zProcessaLock
Aguarda 5 segundos e tenta obter o LockByName novamente, em até 3 tentativas.
@type function
@author Nicolas Lima
@since 28/11/2023
@version 1.0
@project GRUPO CAOA - GAP096
@param _cChaveLock, character, Chave utilizada no LockByName
@return logical, .T. quando conseguiu obter o lock; .F. após esgotar as tentativas
/*/
//Ajustes Referente ao GAP096 ----------------------------------------------------
Static Function zProcessaLock(_cChaveLock) //Verificar se o a chave esta lockada e libera no momento correto.

	Local _lRet := .F.
	Local _nCont := 0

	While (_nCont < 3) .and. (!_lRet)
		Sleep( 5000 ) // Para o processamento por 05 segundos

		If LockByName(_cChaveLock ,.T.,.T.)
			_lRet := .T.
		EndIf

		_nCont ++
	ENDDO

Return _lRet

//Ajustes Referente ao GAP096 ----------------------------------------------------
/*/{Protheus.doc} zReprocessa
Recalcula o limite de crédito (U_ZFATF014) dos clientes que não foram processados por
conflito de execução (LockByName), repetindo enquanto houver falhas.
@type function
@author Nicolas Lima
@since 28/11/2023
@version 1.0
@project GRUPO CAOA - GAP096
@param _aNaoProc, array, Lista de clientes não processados no formato {NREGSA1, A1_COD, A1_XTPCRED, A1_LOJA, lZera}
@return nil, Sem retorno
/*/
Static Function zReprocessa(_aNaoProc)
		
		Local _nCont 		:= 0
		Local _aCopia 		:= {}
		Local _aRet 		:= {}
		Local _lContinua 	:= .F.
		Local _lCancela 	:= .F.
		Local _lJob 		:= If( IsBlind(),.T.,.F.)

		If !_lJob
			_lContinua := MsgYesNo("O limite de credito de " + AllTrim(Str(Len(_aNaoProc))) + " cliente(s) não foi recalculado." + CRLF + "Deseja tentar novamente?","Atenção")
		Else
			Conout("[ZFATF014] O registro deste cliente esta lockado, o limite de credito não foi recalculado, serão realizadas mais 3 tentativas.")
			_lContinua := .T.
		EndIf

		While !_lCancela
			If _lContinua 
				While _nCont < Len(_aNaoProc) 
					_nCont ++
					_aRet := U_ZFATF014(_aNaoProc[_nCont][2], _aNaoProc[_nCont][3], _aNaoProc[_nCont][4], _aNaoProc[_nCont][5] )
					//_aNaoProc[n][1] == (_cAliasPesq)->NREGSA1
					//_aNaoProc[n][2] == SA1->A1_COD, 
					//_aNaoProc[n][3] == SA1->A1_XTPCRED,
					//_aNaoProc[n][4] == SA1->A1_LOJA, 
					//_aNaoProc[n][5] == .T.
					If (_aRet == Nil) .or. (!Len(_aRet) > 0)//Se der errado
						AADD(_aCopia, _aNaoProc[_nCont]) //Array apenas com os erros do erro
					EndIf
				EndDo	

				If Len(_aCopia) > 0
					_lCancela 	:= .F.
					_aNaoProc 	:= {} 
					_nCont 		:= 0
					While _nCont < Len(_aCopia)
						AADD(_aNaoProc, _aCopia[_nCont]) //Remove os itens que deram certo do _aNaoProc
					EndDo
					_aCopia 	:= {}
				Else
					_lCancela := .T.
				EndIf
			Else
				_lCancela := .T.	
				Break
			EndIf
		EndDo		
Return
//Fim dos ajustes Referente ao GAP096 ----------------------------------------------------
/*/{Protheus.doc} ZF014VCLI
Verifica se o cliente informado possui algum tipo de crédito válido (A1_XTPCRED
diferente de ' ' e '0'). Quando o código do cliente não é informado, retorna .T..
@type function
@author CAOA - Evandro A Mariano dos Santos
@since 28/07/2022
@version 12.1.17 / Superior
@project GRUPO CAOA
@param _cCodCli, character, Código do cliente
@return logical, .T. quando o cliente possui tipo de crédito válido (ou não foi informado); senão .F.
/*/
Static Function ZF014VCLI(_cCodCli)
Local _lRet  := .T.
Local _cAliasPesq := GetNextAlias()

Default _cCodCli := " "

if !Empty(_cCodCli)

	BeginSql Alias _cAliasPesq //Define o nome do alias temporário
		SELECT SA1.A1_XTPCRED
		FROM  %Table:SA1% SA1
		WHERE SA1.A1_FILIAL 	= %XFilial:SA1%
			AND SA1.A1_COD = %Exp:_cCodCli%
			AND SA1.%notDel%
		GROUP BY A1_XTPCRED
		ORDER BY A1_COD
	EndSQL

	While (_cAliasPesq)->(!Eof())
		if Empty((_cAliasPesq)->A1_XTPCRED) .OR. (_cAliasPesq)->A1_XTPCRED == "0" 
			_lRet := .F.
		Else
			_lRet := .T.
			Exit
		EndIf
		(_cAliasPesq)->(DbSkip())
	EndDo
	
	If Select(_cAliasPesq) <> 0
		(_cAliasPesq)->(DbCloseArea())
		Ferase(_cAliasPesq+GetDBExtension())
	Endif

EndIf


Return _lRet
