#Include "Protheus.ch"

/*
=====================================================================================
Programa.:              MACSOLICMS_PE
Autor....:              
Data.....:              01/07/2019
Descricao / Objetivo:   PE para alterar o ICMS ST da MATFIS - Calculo Reverso
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              
=====================================================================================
*/
User Function MACSOLICMS()
Local _aRet 	:= {}
Local nBaseSol  	:= ParamIxb[3] //Base de retencao ICMS Solidario
Local nAliqSol  	:= ParamIxb[4] //Alíquota Solidário
Local nValsol   	:= ParamIxb[5]  //Valor do ICMS Solidario
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

	_aRet := {nBaseSol,nAliqSol,nValsol}
	//Simulação fiscal (U_ZSimIcms): mantém o cálculo padrão da TES e não altera a tela
	If FWIsInCallStack("U_ZSIMICMS")
		Return _aRet
	EndIf
	//If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
		_aRet := zFMontadora()
	//ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
		_aRet := zFBarueri()
	EndIf
Return(_aRet)

/*
=====================================================================================
Programa.:              ZExeczFBarueriMont
Autor....:              TOTVS
Data.....:              31/03/2023
Descricao / Objetivo:   Executa o P.E. para filial Barueri
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Barueri
Obs......:              
=====================================================================================
*/
***************************
Static Function zFBarueri()
***************************

Local cOperacao 	:= ParamIxb[1] //Tipo de operação Entrada ou Saída
Local nItem     	:= ParamIxb[2] //Item
Local nBaseSol  	:= ParamIxb[3] //Base de retencao ICMS Solidario
Local nAliqSol  	:= ParamIxb[4] //Alíquota Solidário
Local nValsol   	:= ParamIxb[5]  //Valor do ICMS Solidario

	If FWIsInCallStack("MATA103") .and. !FWIsInCallStack("VEIXA002") // rotina de documento de entrada sem ser pelo sigavei
		If cOperacao == 'E' .And. nItem > 0  
			If !(MaFisRet(,"NF_TIPONF") $ "NB")
				zFSTOrig(nItem, @nBaseSol, @nAliqSol, @nValSol)	
			Endif			
		Endif
	Else
		If (SC5->C5_TIPO == "I" .And. SC6->C6_XBASST <> 0) .And. cOperacao == 'S' .And. nItem > 0  
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			_F4MKPSOL:= Posicione("SF4",1,xFilial("SF4")+SC6->C6_TES,"F4_MKPSOL")
			nBaseSol := If(_F4MKPSOL == "1",0,SC6->C6_XBASST)
		Endif
		_aRet := {nBaseSol,nAliqSol,nValsol}
	EndIf
Return(_aRet)

/*
=====================================================================================
Programa.:              ZExecMont
Autor....:              TOTVS
Data.....:              03/02/2022
Descricao / Objetivo:   Executa o P.e. empresa Montadora
Doc. Origem:            GAP
Solicitante:            Cliente
Uso......:              CAOA Montadora de Veiculos
Obs......:              
=====================================================================================
*/
Static Function zFMontadora()

Local aArea 		:= {GetArea()}
Local cOperacao 	:= ParamIxb[1] //Tipo de operação Entrada ou Saída
Local nItem     	:= ParamIxb[2] //Item
Local nBaseSol  	:= ParamIxb[3] //Base de retencao ICMS Solidario
Local nAliqSol  	:= ParamIxb[4] //Alíquota Solidário
Local nValsol   	:= ParamIxb[5]  //Valor do ICMS Solidario
Local nValIC    	:= 0
Local lLog 			:= .F.
Local nRedBase		:= 0
Local aExcecao		:= {}
//Local nBaseSolAnt := 0
Local lVerRed 		:= .F.
Local nValBaseTab 	:= 0
Local lVeia060 		:= .F.
Local lMata410 		:= .F.
Local lDev 			:= .F.
Local aDev 			:= {}
Local _F4MKPSOL		:= ""
Local lPortalFat    :=  Upper(Alltrim(FunName())) $ "ZFATF019|ZFATF020" 
Local nPOs			:= 0

Do Case
Case FWIsInCallStack("MAPVLNFS") // rotina de documento de saida
	//Conout(" MACSOLICMS - MAPVLNFS - C6_XBASST - " + SC6->C6_NUM + "-" + SC6->C6_ITEM + "-" + SC6->C6_PRODUTO + " - " +  cValToChar(SC6->C6_VALOR) + "-" + cValToChar(SC6->C6_XBASST))
	If (isInCallStack("VEIA060") .or. isInCallStack("VEIXX002") .Or. lPortalFat .Or. (SC5->C5_TIPO == "I" .And. SC6->C6_XBASST <> 0)) .And. ;
		cOperacao == 'S' .And.;
		nItem > 0  
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			//nBaseSol := SC6->C6_XBASST
			If (isInCallStack("VEIA060") .or. isInCallStack("VEIXX002"))
				_F4MKPSOL:= Posicione("SF4",1,xFilial("SF4")+M->VVA_CODTES,"F4_MKPSOL")
				nBaseSol := If(_F4MKPSOL == "1",0,M->VVA_XBASST)      //FWFldGet("VRK_XBASST")
			Else
				_F4MKPSOL:= Posicione("SF4",1,xFilial("SF4")+SC6->C6_TES,"F4_MKPSOL")
				nBaseSol := If(_F4MKPSOL == "1",0,SC6->C6_XBASST)
			EndIf
			//nBaseSolAnt := nBaseSol
			/*
			If nBaseSol > 0 .and. nAliqSol > 0 .and. ((nBaseSol*(nAliqSol/100)) - nValIC) > 0
				nValSol := (nBaseSol*(nAliqSol/100)) - nValIC
			Endif	
			Return {nBaseSol,nAliqSol,nValsol}
			*/
	ElseIf isInCallStack("mata410") 
		If   (SC5->C5_TIPO == "C" .And. SC6->C6_XBASST <> 0) .And. 	cOperacao == 'S' .And.	nItem > 0  
							
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			if SC6->C6_XBASST > 0
				nBaseSol := SC6->C6_XBASST //FWFldGet("C6_XBASST") //SC6->C6_XBASST
			endif
						
		Endif
	Endif

Case FWIsInCallStack("VEIXX002") // rotina de atendimento sigavei
	//Conout(" MACSOLICMS - VEIXX002 - VVA_XBASST - " + cValToChar(M->VVA_XBASST))
	If (isInCallStack("VEIA060") .or. isInCallStack("VEIXX002")) .And. ;
		cOperacao == 'S' .And.;
		nItem > 0  
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			nBaseSol := M->VVA_XBASST      //FWFldGet("VRK_XBASST")
			//nBaseSolAnt := nBaseSol
			/*
			If nBaseSol > 0 .and. nAliqSol > 0 .and. ((nBaseSol*(nAliqSol/100)) - nValIC) > 0
				nValSol := (nBaseSol*(nAliqSol/100)) - nValIC
			Endif	
			Return {nBaseSol,nAliqSol,nValsol}
			*/
	Endif

Case FWIsInCallStack("U_tstZonaFranca")
	If cOperacao == 'S' .And. nItem > 0

		nValIC   := MaFisRet(nItem,"IT_VALICM" )
		nBaseSol := U_BASSTCAOA("HYU", "000015", "HEH76B857", "DA12AESWAS", "20202021", "01")
		lLog := .f.
		lVeia060 := .T.
		nValBaseTab := U_BASSTCAOA("HYU", "000015", "HEH76B857", "DA12AESWAS", "20202021", "01")

		// compara base do icms st gravada no campo com valor retornado pela tabela de preco, se forem iguais eh porque a reducao de base ainda nao foi avaliada,
		// ou nao existe reducao, 
		// se valores forem diferentes, pode ser devido a base jah ter sido reduzida, neste caso, nao submete novamente a analise da reducao,
		// para nao reduzir a base novamente e ficar em cascata esta reducao.
		If nBaseSol == nValBaseTab .and. !Empty(nBaseSol)
			lVerRed := .T.
		Endif	
	EndIf

Case (FWIsInCallStack("VEIA060") .or. FWIsInCallStack("U_CMVAUT01") .Or. lPortalFat .or. FWIsInCallStack("WSCAOA_INCLUSAO_PEDIDO_ATACADO"))  // rotina de pedido de veiculo do sigavei ou inclusao de pedido de veiculo do autoware
	//Conout(" MACSOLICMS - VRK_XBASST - " + cValToChar(FWFldGet("VRK_XBASST")))
	If (isInCallStack("VEIA060") .or. FWIsInCallStack("U_CMVAUT01") .Or. lPortalFat .or. FWIsInCallStack("WSCAOA_INCLUSAO_PEDIDO_ATACADO")) .And.;
		cOperacao == 'S' .And.;
		nItem > 0  
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			
			if lPortalFat  //pORTAL fATURAMENTO
				nBaseSol := (cCabAlias)->C6_XBASST
				nValBaseTab := U_BASSTPortal()
			Else	
				nBaseSol := FWFldGet("VRK_XBASST")
				nValBaseTab := U_BASSTCAOA()
			EndIF
			
			//nBaseSolAnt := nBaseSol
			lLog := .T.
			lVeia060 := .T.
						
			// compara base do icms st gravada no campo com valor retornado pela tabela de preco, se forem iguais eh porque a reducao de base ainda nao foi avaliada,
			// ou nao existe reducao, 
			// se valores forem diferentes, pode ser devido a base jah ter sido reduzida, neste caso, nao submete novamente a analise da reducao,
			// para nao reduzir a base novamente e ficar em cascata esta reducao.
			If nBaseSol == nValBaseTab .and. !Empty(nBaseSol)
				lVerRed := .T.
			Endif	
			/*
			If nBaseSol > 0 .and. nAliqSol > 0 .and. ((nBaseSol*(nAliqSol/100)) - nValIC) > 0
				nValSol := (nBaseSol*(nAliqSol/100)) - nValIC
			Endif	
			Conout(" MACSOLICMS - Pedido SigaVei: "+FWFldGet("VRK_PEDIDO")+" Veiculo: "+MaFisRet(nItem,"IT_PRODUTO")+" Item: "+cValToChar(nItem)+;
			" - nBaseSol: "+cValToChar(nBaseSol)+" nAliqSol: "+cValToChar(nAliqSol)+" nValsol: "+cValToChar(nValsol))
			Return {nBaseSol,nAliqSol,nValsol}
			*/
	Endif

Case FWIsInCallStack("Ma410Impos") // rotina de planilha financeira do pedido de venda
	//Conout(" MACSOLICMS - Ma410Impos - C6_XBASST - " + SC6->C6_NUM + "-" + SC6->C6_ITEM + "-" + SC6->C6_PRODUTO + " - " +  cValToChar(SC6->C6_VALOR) + "-" + cValToChar(SC6->C6_XBASST))
	If   SC5->(!Eof()) .and. SC5->(!Bof()) .and. ;//Type("Inclui") != "U" .and. Type("Altera") != "U".and. !Inclui .and. ;
		cOperacao == 'S' .And.;
		nItem > 0  
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			nPos  := aScan(aHeader, {|x| Alltrim(x[2]) == "C6_XBASST"})
			if nPos > 0
				nBaseSol := aCols[n,nPos]
			endif
			//nBaseSolAnt := nBaseSol
			lLog := .T.
			lMata410 := .T.
			/*
			If nBaseSol > 0 .and. nAliqSol > 0 .and. ((nBaseSol*(nAliqSol/100)) - nValIC) > 0
				nValSol := (nBaseSol*(nAliqSol/100)) - nValIC
			Endif	
			Return {nBaseSol,nAliqSol,nValsol}
			*/
	Endif
Case FWIsInCallStack("Ma410PvNfs")
	If   SC5->(!Eof()) .and. SC5->(!Bof()) .and. ;//Type("Inclui") != "U" .and. Type("Altera") != "U".and. !Inclui .and. ;
		cOperacao == 'S' .And.;
		nItem > 0  
		IF FWFldGet("C6_XBASST") > 0			
			nValIC   := MaFisRet(nItem,"IT_VALICM" )
			nBaseSol := FWFldGet("C6_XBASST") //SC6->C6_XBASST
			lLog     := .F.
			lMata410 := .F.
		EndIf
			
	Endif
Case FWIsInCallStack("VEIXA002") // rotina de inclusao de nota de entrada de devolucao de venda do sigavei
	//Conout(" MACSOLICMS - VEIXX002 - VVA_XBASST - " + cValToChar(M->VVA_XBASST))
	If isInCallStack("VXA002DEV") .And. isInCallStack("VA002BVV0") .and. ;
		cOperacao == 'E' .And.;
		nItem > 0  
			lDev := .T.
			If VV1->(Found()) .and. !IsInCallStack("MATA103")
				aDev := MacSolSD2Dev(cChassi)
				If Len(aDev) > 0
					//nBaseSol := GetAdvfVal("SD2","D2_BRICMS",xFilial("SD2")+MaFisRet(nItem,"IT_NFORI")+MaFisRet(nItem,"IT_SERORI")+MaFisRet(,"NF_CODCLIFOR")+MaFisRet(,"NF_LOJA")+MaFisRet(nItem,"IT_PRODUTO"),3,0)
					nBaseSol := GetAdvfVal("SD2","D2_BRICMS",xFilial("SD2")+aDev[1]+aDev[2]+aDev[3]+aDev[4]+aDev[5],3,0)
					nAliqSol := GetAdvfVal("SD2","D2_ALIQSOL",xFilial("SD2")+aDev[1]+aDev[2]+aDev[3]+aDev[4]+aDev[5],3,0)
					nValSol := GetAdvfVal("SD2","D2_ICMSRET",xFilial("SD2")+aDev[1]+aDev[2]+aDev[3]+aDev[4]+aDev[5],3,0)
				Endif
			Elseif IsInCallStack("MATA103")	
				zFSTOrig(nItem, @nBaseSol, @nAliqSol, @nValSol)
			Endif
	Endif
	
Case FWIsInCallStack("MATA103") .and. !FWIsInCallStack("VEIXA002") // rotina de documento de entrada sem ser pelo sigavei
	If cOperacao == 'E' .And. nItem > 0  
		If !(MaFisRet(,"NF_TIPONF") $ "NB")
			lDev := MaFisRet(,"NF_TIPONF") == "D"
			zFSTOrig(nItem, @nBaseSol, @nAliqSol, @nValSol)	
		EndIf
	Endif
EndCase

If !Empty(nBaseSol)
	// verifica se tem reducao na base
	If lVerRed
		nRedBase := MaFisRet(nItem,"IT_PREDST") // percentual de reducao do icms st
		If Len(MaFisRet(nItem,"IT_EXCECAO")) > 0
			aExcecao := MaFisRet(nItem,"IT_EXCECAO")
			If !Empty(aExcecao[26])
				nRedBase := aExcecao[26] // Redução da Base de Icms ST - FP_F7_BSICMST
			Endif	
		Endif	
		If !Empty(nRedBase)
			nBaseSol := nBaseSol*(nRedBase/100)
			if lPortalFat
				RecLock(cCabAlias,.f.)
					(cCabAlias)->C6_XBASST := nBaseSol
				(cCabAlias)->(MsUnLock())
			else
				FWFldPut("VRK_XBASST",nBaseSol)
			endif
		Endif
	Endif

	If !lDev
		If nBaseSol > 0 .and. nAliqSol > 0 .and. ((nBaseSol*(nAliqSol/100)) - nValIC) > 0
			nValSol := (nBaseSol*(nAliqSol/100)) - nValIC
		Endif	
	Endif	

	If lLog .and. !lPortalFat
		Conout(" MACSOLICMS - "+IIf(lVeia060,"Pedido SigaVei: "+FWFldGet("VRK_PEDIDO"),IIf(lMata410,"Pedido SigaFat: "+M->C5_NUM,""))+;
		" Veiculo: "+MaFisRet(nItem,"IT_PRODUTO")+" Item: "+cValToChar(nItem)+;
		" - nBaseSol: "+cValToChar(nBaseSol)+" nAliqSol: "+cValToChar(nAliqSol)+" nValsol: "+cValToChar(nValsol))
	Endif	
Endif

aEval(aArea,{|x| RestArea(x)})

Return ({nBaseSol,nAliqSol,nValSol})


Static Function MacSolSD2Dev(cChassi)

Local aArea := {GetArea()}
Local cAliasTrb := GetNextAlias()
Local cQ := ""
Local aRet := {}

cQ := "SELECT MAX(R_E_C_N_O_) SD2_RECNO "
cQ += "FROM "+retSQLName("SD2")+" SD2 "
cQ += "WHERE "
cQ += "D2_FILIAL = '"+xFilial("SD2")+"' "
cQ += "AND TRIM(D2_NUMSERI) = '"+Alltrim(cChassi)+"' "
cQ += "AND SD2.D_E_L_E_T_ = ' ' "
					
dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQ),cAliasTrb,.T.,.T.)
					
If (cAliasTrb)->(!Eof()) .and. !Empty((cAliasTrb)->SD2_RECNO)
	SD2->(dbGoto((cAliasTrb)->SD2_RECNO))
	If SD2->(Recno()) == (cAliasTrb)->SD2_RECNO
		aRet := {SD2->D2_DOC,SD2->D2_SERIE,SD2->D2_CLIENTE,SD2->D2_LOJA,SD2->D2_COD}
	Endif	
Endif
					
(cAliasTrb)->(dbCloseArea())

aEval(aArea,{|x| RestArea(x)})

return(aRet)

/*/{Protheus.doc} zFSTOrig
Carrega o ICMS ST da NF de saida de origem no Documento de Entrada (MATA103) com NF de origem.
Se o preco unitario da entrada for diferente do preco da NF de origem (ex.: preco reduzido),
nao altera os valores recebidos e mantem o calculo padrao da TES/MATXFIS.
Tambem nao busca o ST da origem quando o calculo vem da alteracao direta
dos campos D1_VUNIT ou D1_TOTAL (mantem o calculo padrao da TES/MATXFIS).
@type Function
@author Felizardo Luiz
@since 01/12/2026
@param nItem, numeric, Item da MATXFIS
@param nBaseSol, numeric, Base do ICMS ST (por referencia)
@param nAliqSol, numeric, Aliquota do ICMS ST (por referencia)
@param nValSol, numeric, Valor do ICMS ST (por referencia)
/*/
Static Function zFSTOrig(nItem, nBaseSol, nAliqSol, nValSol)

Local aArea    := {SD2->(GetArea()), GetArea()}
Local cNFOri   := MaFisRet(nItem,"IT_NFORI")
Local cSerOri  := MaFisRet(nItem,"IT_SERORI")
Local cCliFor  := MaFisRet(,"NF_CODCLIFOR")
Local cLoja    := MaFisRet(,"NF_LOJA")
Local cProduto := MaFisRet(nItem,"IT_PRODUTO")
Local nDecPrc  := TamSX3("D2_PRCVEN")[2]
Local cCpoEdit := Upper(AllTrim(StrTran(ReadVar(),"M->","")))
Local lAltDir  := .F.

//Alteracao direta do valor unitario ou total do item: mantem o calculo padrao da TES
lAltDir := cCpoEdit == "D1_VUNIT" .Or. cCpoEdit == "D1_TOTAL"

If !lAltDir .And. !Empty(cNFOri) .And. !Empty(cSerOri) .And. !Empty(cCliFor) .And. !Empty(cLoja) .And. !Empty(cProduto)
	SD2->(DbSetOrder(3)) //D2_FILIAL+D2_DOC+D2_SERIE+D2_CLIENTE+D2_LOJA+D2_COD+D2_ITEM
	If SD2->(DbSeek(xFilial("SD2")+cNFOri+cSerOri+cCliFor+cLoja+cProduto))
		//Preco alterado na entrada: mantem o calculo padrao da TES
		If Round(MaFisRet(nItem,"IT_PRCUNI"),nDecPrc) == Round(SD2->D2_PRCVEN,nDecPrc)
			nBaseSol := SD2->D2_BRICMS
			nAliqSol := SD2->D2_ALIQSOL
			nValSol  := SD2->D2_ICMSRET
		EndIf
	EndIf
EndIf

aEval(aArea,{|x| RestArea(x)})

Return
