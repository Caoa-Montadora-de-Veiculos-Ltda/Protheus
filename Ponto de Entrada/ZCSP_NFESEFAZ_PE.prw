#include "totvs.ch"
#include "protheus.ch"
#include "Topconn.ch"

/*/{Protheus.doc} ZCMV_NFESEFAZ
Geração XML Nota Fiscal Peças 
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		user function
@obs 
@menu       Nao Informado
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
			DAC Denilso - 	22/08/2025 GAP432 - Atualização msg nota Entrada com dados de importação
@Obs		Visualizar XML
			https://jsonformatter.org/xml-viewer

/*/

User Function ZCSP_NFESEFAZ()
Local aProd   		:= PARAMIXB[1]
Local cMensCli		:= PARAMIXB[2]
Local cMensFis		:= PARAMIXB[3]
Local aDest   		:= PARAMIXB[4]
Local aNota   		:= PARAMIXB[5]
Local aInfoItem		:= PARAMIXB[6]
Local aDupl	  		:= PARAMIXB[7]
Local aTransp		:= PARAMIXB[8]
Local aEntrega		:= PARAMIXB[9]
Local aRetirada		:= PARAMIXB[10]
Local aVeiculo		:= PARAMIXB[11]
Local aReboque		:= PARAMIXB[12]
Local aNfVincRur    := PARAMIXB[13]
Local aEspVol       := PARAMIXB[14]
Local aNfVinc       := PARAMIXB[15]
Local aDetPag       := PARAMIXB[16]
Local aObsCont      := PARAMIXB[17]
Local aRetorno		:= {}
Local aArea         := GetArea()
Local cCodCli       := " "
Local cLoja         := " "
Local lVeic         := .F.
Local lAlpha        := .F.
Local cCondAlp      := SuperGetMv('CMV_CODALF',.F.," ")
Local cEntrega		:= ""
Local cHawb			:= ""
Local _nRegSF1		:= 0

Private aEspVei     := ZEspeciVei()
Private aComb       := ZCombusVei()

	//Avalia cliente nota de entrada e saida
	If Alltrim(aNota[4]) == "1" .Or. (aNota[5] $ "B/D" .And. Alltrim(aNota[4]) == "0")
		cCodCli       := Posicione("SA1",3,xFilial("SA1")+aDest[1],"A1_COD")
		cLoja         := Posicione("SA1",3,xFilial("SA1")+aDest[1],"A1_LOJA")
	ElseIf aNota[5] $ "N" .And. Alltrim(aNota[4]) == "0" .And. aDest[7] == "99999"
		cCodCli       := Posicione("SA2",3,xFilial("SA2")+aDest[1],"A2_COD")
		cLoja         := Posicione("SA2",3,xFilial("SA2")+aDest[1],"A2_LOJA")
	Endif

	//Verifica se é Nota de Veiculo SIGAVEI
	VV0->(DbSetOrder(4)) // VV0_FILIAL+VV0_NUMNFI+VV0_SERNFI
	VV0->(Dbgotop())
	If VV0->(DbSeek(xFilial("VV0")+aNota[2]+aNota[1]))
		lVeic := .T.
		If Substr(cCondAlp,1,3) $ VV0->VV0_FORPAG
			lAlpha  := .T.
		Endif
	Endif
	//Posicionar Registros de acordo com os documentos
	If Alltrim(aNota[4]) == "0" 
		_nRegSF1 := FPosSF1(aNota, cCodCli, cLoja)
	Endif 

	//GAP432 - Atualização msg nota Entrada com dados de importação 
	If Len(aEntrega) > 0
		cEntrega :=  " Nome: "+Alltrim(aEntrega[09])+ " Local Entrega: "+Alltrim(aEntrega[02])+" "+Alltrim(aEntrega[03])+;
					 " Bairro: "+Alltrim(aEntrega[05])+" Município: "+Alltrim(aEntrega[07])+" Estado: "+Alltrim(aEntrega[08])
	Endif
	//Caso tenha SF1
	If _nRegSF1 > 0
		SF1->(DbGoto(_nRegSF1))
		if !Empty(SF1->F1_HAWB)
			cHawb := SF1->F1_HAWB
		Else
			cHawb := SF1->F1_XHAWB
		endif
		SW6->(DbSetOrder(1)) // W6_FILIAL+W6_HAWB
		If SW6->(DbSeek(xFilial("SW6") + cHawb ))
			If SYT->(DbSeek(xFilial("SYT") + SW6->W6_IMPORT))
				cEntrega := " LOCAL DA ENTREGA: " + Alltrim(SYT->YT_NOME)+ "- ENDERECO: "+Alltrim(SYT->YT_ENDE)+" "+ALLTRIM(STR(SYT->YT_NR_END))+;
							", "+Alltrim(SYT->YT_BAIRRO)+","+Alltrim(SYT->YT_CIDADE)+"-"+Alltrim(SYT->YT_ESTADO) +" CEP: " +TRANSFORM(SYT->YT_CEP,"@R 99999-999") +;
							" CNPJ: "+ TRANSFORM(SYT->YT_CGC, "@R 99.999.999/9999-99") + " INSC. ESTADUAL: "+ TRANSFORM(SYT->YT_INSCR_E, "@R 999.999.999.999")
			EndIf
		Endif
	Endif 
	If !Empty(cEntrega)
		cMensCli += Upper(cEntrega)
	Endif 
	// Monta mensagem específica para importação
	//ConOut('aNota[5] $ "N" .And. Alltgit pullrim(aNota[4]) == "0" .And. aDest[7] == "99999"')
	If aNota[5] $ "N" .And. Alltrim(aNota[4]) == "0" .And. aDest[7] == "99999" //.And. !(cEicMsg2 $ cMensCli)
		ZCARMSGIMP(@aProd, aNota, aComb, @aEspVol, @aDetPag, @cMensCli, @cMensFis, cCodCli, cLoja)
	Else  
		//GAP383 - Incluir descricao do motor na DANFE de veículos
		//Dados referente a produto e aObsCont serão tratado função ZINFOADPR1
		ZINFOADPRD(@aProd, @aObsCont, @cMensFis, @cMensCli, aNota, aComb, aEspVei, lVeic, lAlpha, cCodCli, cLoja, cCondAlp)
		If aNota[5] $"N/B"
			//mensagem da nota fiscal cMensCli
			If aNota[5] == "N" .And. lVeic
				cMsgVV0 	:= ZCARREGVV0(VV0->VV0_OBSMNF)
				cMensCli 	+= IIF(!Empty(cMensCli)," ","") + cMsgVV0
			Endif
			//Busca Mensagem no Pedido notas de saída
			//If Alltrim(aNota[4]) == "1"
		Endif 
		If aNota[5] $ "B/D" .And. Alltrim(aNota[4]) == "0" //--.And. lVeic
			//Quando existir nota de origem (devolução) imprimir endereço
			cMensCli += ZCARREGSD1(aNota[2], aNota[1], cCodCli, cLoja)
		Endif
	Endif

	// //GAP432 - Atualização msg nota Entrada com dados de importação 
	// If Alltrim(aNota[4]) == "0" 
	// 	FDadoAdMsg(_nRegSF1, @cMensCli, @aDetPag, @aEspVol)
	// Endif 


	aadd(aRetorno,aProd)
	aadd(aRetorno,cMensCli)
	aadd(aRetorno,cMensFis)
	aadd(aRetorno,aDest)
	aadd(aRetorno,aNota)
	aadd(aRetorno,aInfoItem)
	aadd(aRetorno,aDupl)
	aadd(aRetorno,aTransp)
	aadd(aRetorno,aEntrega)
	aadd(aRetorno,aRetirada)
	aadd(aRetorno,aVeiculo)
	aadd(aRetorno,aReboque)
	aadd(aRetorno,aNfVincRur)
	aadd(aRetorno,aEspVol) // 14
	aadd(aRetorno,aNfVinc)
	aadd(aRetorno,aDetPag)
	aadd(aRetorno,aObsCont)

	RestArea(aArea)

Return aRetorno

/*/{Protheus.doc} ZINFOADPRD
Geração XML Nota Fiscal Peças 
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		Tratativa para colocar os dados abaixo em Informações adicionais do Produto
			e ser Impresso na DANFE, incluindo espaços na descrição para impressão da Danfe ficar colunado
			Deixamos com 35 pois a Variavél na Impressão da DANFE MAXITEMC está com 35
/*/
Static Function ZINFOADPRD(aProd, aObsCont, cMensFis, cMensCli, aNota, _aComb, _aEspVei, _lVeic, _lAlpha, _cCodCli, _cLoja, _cCondAlp)
Local _cGrupoVeic	:= AllTrim(SuperGetMv("MV_GRUVEI",,"VEIA"))			As Character
Local _cGrupoMotor	:= AllTrim(SuperGetMv("CAOA_GPMOT",,"020C;"))		As Character
Local _cGrupoBateria:= AllTrim(SuperGetMv("CAOA_GPBAT",,""))			As Character
Local _cVeiTes		:= AllTrim(SuperGetMv('CMV_VEITS1',,.F.,"703/"))	As Character 
Local _cGrpPrd															As Character
Local _cItem   															As Character 
Local _cCorInt															As Character
Local _cVarPrd															As Character

Local _nTam			:= 35												As Numeric
Local _nTamIt		:= TamSX3("D2_ITEM")[1]			 					As Numeric
Local _nPos 															As Numeric
Local _nCount															As Numeric

Local _lRet 		:= .T.												As Logical

Local _aAuxPrd		:= {}												As Array
Local _aTes 		:= {}												As Array

Begin Sequence 
	VV1->(DbSetOrder(2))  //Cadastro de Veículos          Por Chassi
	VV2->(DbSetOrder(1))  //Modelos de Veículos           
	For _nPos := 1 to Len(aProd)
		SB1->(DbSetOrder(1))
		SB1->(DbSeek(FwxFilial("SB1")+aProd[_nPos][2]))
		_aAuxPrd		:= {}
		_cGrpPrd 		:= SB1->B1_GRUPO				//Posicione("SB1",1,xFilial("SB1")+aProd[_nPos][2],"B1_GRUPO")
		_cItem   		:= Strzero(aProd[_nPos][1],_nTamIt)
		If !Empty(_cGrupoVeic) .And. _cGrpPrd $ _cGrupoVeic //.And. !Empty(_cChassis)
			//Notas de devolução e Importação Entradas	 
			//If _lVeic .Or. (aNota[5] $ "B/D" .And. Alltrim(aNota[4]) == "0") .Or. ;
			//   (aNota[5] $ "N" .And. Alltrim(aNota[4]) == "0" .And. aDest[7] == "99999")  
			_aAuxPrd := ZINFVEIC01(aNota, aProd[_nPos], @_aTes, _cItem, _cCodCli, _cLoja, _cVeiTes)
			If _lAlpha  
				Aadd(_aAuxPrd,	" "+ Substr(cCondAlp,5,34))
				Aadd(_aAuxPrd,	Substr(cCondAlp,38,35))
				Aadd(_aAuxPrd,	Substr(cCondAlp,72,35))
				Aadd(_aAuxPrd,	Substr(cCondAlp,106,35))
			Endif 
			_cCorInt := Posicione("VV2",7,xFilial("VV2")+aProd[_nPos][2],"VV2_CORINT")
			aadd(aObsCont,{"corInterna",Alltrim(Posicione("VX5",1,xFilial("VX5")+"066"+_cCorInt,"VX5_DESCRI"))})
			aadd(aObsCont,{"UserEnvio", Alltrim(Iif( Empty(cUsername), UsrRetName("000000"), cUsername)) }) 
			aadd(aObsCont,{"Programa" ,"PROTHEUS"})
		//Tratamento quando Motor	
		ElseIf !Empty(_cGrupoMotor) .And. _cGrpPrd $ _cGrupoMotor .And. At('MOTOR',Upper(AllTrim(SB1->B1_DESC))) > 0
			_aAuxPrd := ZINFCHASSI(aNota, aProd[_nPos], @_aTes, _cItem, _cCodCli, _cLoja, _cVeiTes)

		ElseIf !Empty(_cGrupoBateria) .And. _cGrpPrd $ _cGrupoBateria 
	
		Endif
		If Len(_aAuxPrd) > 0
			//Agrupar para grardar informações preparadas de acordo com impressão Danfe Produto
			_cVarPrd := ""
			For _nCount := 1 To Len(_aAuxPrd)
				_cVarPrd += Padr(_aAuxPrd[_nCount],_nTam)
			Next 
			If !Empty(_cVarPrd)
				aProd[_nPos][25] := _cVarPrd
			Endif	
		Endif	
	Next
	//Verifica se separou TES para mensagem fiscal
	If Len(_aTes) > 0
		For _nPos := 1 to Len(_aTes)
			SM4->(DbGoto(_aTes[_nPos]))
			cMensFis += IIF(!Empty(cMensFis)," ","")+AllTrim(SM4->M4_XMSG)
		Next
	Endif

End Sequence 
Return _lRet 


/*/{Protheus.doc} ZINFVEIC01
Localizar o Motor e veiculo  Nota de Entrada e Importação  
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		
/*/
Static Function ZINFVEIC01(aNota, aProd, _aTes, _cItem, _cCodCli, _cLoja, _cVeiTes)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cLeft		:= ""							As Character
Local _cCampos		:= ""							As Character
Local _nRegSF1		:= 0							As Numeric
Local _aRet 		:= {}							As Array
Local _lImport		:= .F. 							As Logical
Local cNota         := aNota[2]
Local cSerie        := aNota[1]
Local cProd         := aProd[2]

Begin Sequence 
	//Valida se a nota é de importação
	_lImport := aNota[5] $ "N" .And. Alltrim(aNota[4]) == "0" .And. aDest[7] == "99999"
	//Localiza Veiculos para notas normais e ou para notas de Devolução
	//possui cadastro na VV0
	//If _lVeic .Or. (aNota[5] $ "B/D" .And. Alltrim(aNota[4]) == "0") 
	//CD9->(DbSetOrder(1)) //CD9_FILIAL+CD9_TPMOV+CD9_SERIE+CD9_DOC+CD9_CLIFOR+CD9_LOJA+CD9_ITEM+CD9_COD                                                                                     
	If _lImport
		//Break  //No momento não tratar importação deixar como estava sendo realizado, poderá ser tratado aqui para produto mas existem mais informações a serem traadas que não aqui
		//Tem que possuir a nota de Entrada
		BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
			SELECT ISNULL(SF1.R_E_C_N_O_,0) NREGSF1
			FROM %table:SF1% SF1
			WHERE SF1.%NotDel%
				AND SF1.F1_FILIAL 	= %XFilial:SF1%
				AND SF1.F1_DOC 		= %Exp:cNota%
				AND SF1.F1_SERIE 	= %Exp:cSerie%
				AND SF1.F1_TIPO 	= 'N'
				AND SF1.F1_FORMUL 	= 'S'
				AND (SF1.F1_HAWB 	<> '      ' OR SF1.F1_XHAWB <> '      ')
		EndSql
		//Caso não localize 
		If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSF1 == 0
			Break
		Endif  
		_nRegSF1 := (_cAliasPesq)->NREGSF1
		(_cAliasPesq)->(DbCloseArea())

		_cCampos += CRLF + "	, ISNULL(SWN.R_E_C_N_O_,0) NREGSWN "	
		_cCampos += CRLF + "	, ISNULL(SW9.R_E_C_N_O_,0) NREGSW9 "	
		_cCampos += CRLF + "	, ISNULL(VVC.R_E_C_N_O_,0) NREGVVC "	
		_cCampos += CRLF + "	, ISNULL(SW6.R_E_C_N_O_,0) NREGSW6 "	

		_cLeft += CRLF + "  LEFT JOIN " + RetSQLName("SWN") + " SWN "
		_cLeft += CRLF + " 	    ON  SWN.D_E_L_E_T_ = ' ' 
		_cLeft += CRLF + " 	    AND SWN.WN_FILIAL  = '"+ FwxFilial("SWN")+"'"  
		_cLeft += CRLF + " 	    AND SWN.WN_DOC     = CD9.CD9_DOC " 
		_cLeft += CRLF + " 	    AND SWN.WN_SERIE   = CD9.CD9_SERIE "
		_cLeft += CRLF + " 	    AND SWN.WN_FORNECE = CD9.CD9_CLIFOR " 
		_cLeft += CRLF + " 	    AND SWN.WN_LOJA    = CD9.CD9_LOJA " 
		_cLeft += CRLF + " 	    AND SWN.WN_XVIN    = CD9.CD9_CHASSI "
		_cLeft += CRLF + "  LEFT JOIN " + RetSQLName("SW9") + " SW9 ON SW9.D_E_L_E_T_ = ' ' AND SW9.W9_FILIAL  = SWN.WN_FILIAL AND SW9.W9_INVOICE = SWN.WN_INVOICE "
		_cLeft += CRLF + "  LEFT JOIN " + RetSQLName("VVC") + " VVC ON VVC.D_E_L_E_T_ = ' ' AND VVC.VVC_CODMAR = VV2.VV2_CODMAR AND VVC.VVC_CORVEI = VV2.VV2_COREXT "
		_cLeft += CRLF + "  LEFT JOIN " + RetSQLName("SW6") + " SW6 ON SW6.D_E_L_E_T_ = ' ' AND SW6.W6_HAWB    = SWN.WN_HAWB "
		_cLeft += CRLF
	Endif 
	_cCampos 	:= "%"+_cCampos+"%"
	_cLeft 		:= "%"+_cLeft+"%"

	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
		SELECT 	ISNULL(CD9.R_E_C_N_O_,0) NREGCD9
				, ISNULL(VV2.R_E_C_N_O_,0) NREGVV2
				, ISNULL(VE1.R_E_C_N_O_,0) NREGVE1
				, ISNULL(VVB.R_E_C_N_O_,0) NREGVVB
				%Exp:_cCampos%
		FROM %table:CD9% CD9
		LEFT JOIN %table:VV2% VV2 
			ON 	VV2.%NotDel% 
			AND VV2.VV2_FILIAL 	= %XFilial:VV2%
			AND VV2.VV2_PRODUT	= CD9.CD9_COD
		LEFT JOIN %table:VE1% VE1 
			ON 	VE1.%NotDel% 
			AND VE1.VE1_FILIAL 	= %XFilial:VE1%
			AND VE1.VE1_CODMAR	= VV2.VV2_CODMAR
		LEFT JOIN %table:VVB% VVB 
			ON 	VVB.%NotDel% 
			AND VVB.VVB_FILIAL 	= %XFilial:VVB%
			AND VVB.VVB_CATVEI	= CD9.CD9_TPVEIC
		%Exp:_cLeft%
		WHERE 	CD9.%NotDel%
			AND CD9.CD9_FILIAL 	= %XFilial:CD9%
			AND CD9.CD9_DOC 	= %Exp:cNota%
			AND CD9.CD9_SERIE 	= %Exp:cSerie%
			AND CD9.CD9_CLIFOR 	= %Exp:_cCodCli%
			AND CD9.CD9_LOJA 	= %Exp:_cLoja%
			AND CD9.CD9_ITEM 	= %Exp:_cItem%
			AND CD9.CD9_COD 	= %Exp:cProd%
	EndSql
	//			AND CD9.CD9_TPMOV 	= %Exp:_cTipoNF%
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGCD9 == 0
		Break 
	Endif  
	CD9->(DbGoto((_cAliasPesq)->NREGCD9))
	VV2->(DbGoto((_cAliasPesq)->NREGVV2))
	VE1->(DbGoto((_cAliasPesq)->NREGVE1))
	VVB->(DbGoto((_cAliasPesq)->NREGVVB))
	If _lImport
		SWN->(DbGoto((_cAliasPesq)->NREGSWN))
		SW9->(DbGoto((_cAliasPesq)->NREGSW9))
		VVC->(DbGoto((_cAliasPesq)->NREGVVC))
		SW6->(DbGoto((_cAliasPesq)->NREGSW6))
		SF1->(DbGoto(_nRegSF1))
	Endif

	Aadd(_aRet, " Tipo: "		+ Alltrim(VV8->VV8_DESCRI) )
	Aadd(_aRet, " Marca: "		+ Alltrim(VE1->VE1_DESMAR) )
	Aadd(_aRet, " Chassi: "		+ Alltrim(CD9->CD9_CHASSI) )
	Aadd(_aRet, " Combu: " 		+ Alltrim(aComb[aScan(aComb,{|x| x[1] == CD9->CD9_TPCOMB})][02]) )
	If !_lImport
		Aadd(_aRet, " Motor: "	+ Alltrim(CD9->CD9_NMOTOR) )
	Else 
		Aadd(_aRet, " Motor: "	+ Alltrim(CD9->CD9_SERIAL) )
	Endif
	Aadd(_aRet, " Especie: "	+ Alltrim(aEspVei[aScan(aEspVei,{|x| x[1] == CD9->CD9_ESPVEI})][02]) )
	Aadd(_aRet, " Potência: "	+ Alltrim(CD9->CD9_POTENC) )
	Aadd(_aRet, " Cor: "		+ Alltrim(CD9->CD9_DSCCOR) )
	If !_lImport
		Aadd(_aRet, " Renavam: "	+ Alltrim(CD9->CD9_CODMOD) )
		//Aadd(_aAuxPrd, ""  )//Ano Modelo
		//Aadd(_aAuxPrd, ""  )//DI / Dt DI
		If VV1->(DbSeek(xFilial("VV1")+CD9->CD9_CHASSI))
			Aadd(_aRet, " Ano/Modelo: "	+Alltrim(Substr(VV1->VV1_FABMOD,1,4))+"/"+Alltrim(Substr(VV1->VV1_FABMOD,5,4)) + ;
						" Num. Pass: "	+Alltrim(CVALTOCHAR(VV2->VV2_QTDPAS)) )
			If !Empty(VV1->VV1_DI)
				Aadd(_aRet, " DI: "		+Alltrim(VV1->VV1_DI) + " Dt DI: "+DTOC(VV1->VV1_DTDI) )
			EndIf
		Else 
			Aadd(_aRet, " Num. Pass: "	+Alltrim(CVALTOCHAR(VV2->VV2_QTDPAS)) )
		Endif
	Else
		//Aadd(_aRet, " Cor: "		+ Alltrim(VVC->VVC_DESCRI) )
		Aadd(_aRet, " Renavam: "	+ "0000000000" )
		Aadd(_aRet, " Fab: "   + Substr( SWN->WN_ANOFAB, 1, 4 ) )
		Aadd(_aRet,	" Mod: "   + Substr( SWN->WN_ANOMOD, 1, 4 ) )
		Aadd(_aRet,	" Serie:" + Right( Alltrim( CD9->CD9_CHASSI ), 8) )
		//Caso nao localize SW6
		If (_cAliasPesq)->NREGSW6 > 0
			Aadd(_aRet, " Di:"    + Alltrim( SW6->W6_DI_NUM ) )
			Aadd(_aRet, " DtDi:"  + Dtoc( StoD( SW6->W6_DTREG_D ) ) )
		Endif 	
		/*
			//If (_cAliasPesq)->NREGSW6 == 0
			cCmd    := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DI_NUM")
			if !Empty(cCmd)
				dDtDi   := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DTREG_D")
				cDesemb := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_LOCALN")
				//cMensFis += "Declaração de Importação: " + Alltrim(cCmd) + "-" + Dtoc(dDtDi) + '-' + alltrim(cDesemb) + '-'
			EndIf
		*/
	Endif

End Sequence 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _aRet


/*/{Protheus.doc} ZINFCHASSI
Localizar o Motor e veiculo  Nota de Entrada e Importação 
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		
/*/
Static Function ZINFCHASSI(aNota, aProd, _aTes, _cItem, _cCodCli, _cLoja, _cVeiTes)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cRet			:= ""							As Character
Local _cDescriPrd	:= ""							As Character
Local _cItemPesq 	:= ""							As Character

Local _nTamIt		:= TamSX3("D2_ITEM")[1]			As Numeric
Local _nPos											As Numeric

Local _aAuxPrd		:= {}							As Array
Local _aAxuSZK		:= {}							As Array 

Begin Sequence
	SD2->(DbSetOrder(3))  //D2_FILIAL+D2_DOC+D2_SERIE+D2_CLIENTE+D2_LOJA+D2_COD+D2_ITEM         
	_cItemPesq 	:= StrZero(val(_cItem),_nTamIt)   //para pesquisa                                                                                           
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
		SELECT 	ISNULL(SD2.R_E_C_N_O_,0) 	NREGSD2
				, ISNULL(SC6.R_E_C_N_O_,0) 	NREGSC6
				, ISNULL(SB1.R_E_C_N_O_,0) 	NREGSB1
				, ISNULL(SF4.R_E_C_N_O_,0) 	NREGSF4
				, ISNULL(SM4.R_E_C_N_O_,0) 	NREGSM4
		FROM %table:SD2% SD2
		JOIN %Table:SC6% SC6
			ON  SC6.%notDel%
			AND SC6.C6_FILIAL 	= %xFilial:SC6%
			AND SC6.C6_NUM		= SD2.D2_PEDIDO
			AND SC6.C6_ITEM		= SD2.D2_ITEMPV
			AND SC6.C6_PRODUTO	= SD2.D2_COD
		JOIN %Table:SB1% SB1
			ON  SB1.%notDel%
			AND SB1.B1_FILIAL 	= %xFilial:SB1%
			AND SB1.B1_COD 	= SC6.C6_PRODUTO
		LEFT JOIN %table:SF4% SF4 
			ON 	SF4.%NotDel% 
			AND SF4.F4_FILIAL 	= %XFilial:SF4%
			AND SF4.F4_CODIGO	= SD2.D2_TES
		LEFT JOIN %table:SM4% SM4 
			ON 	SM4.%NotDel% 
			AND SM4.M4_FILIAL 	= %XFilial:SM4%
			AND SM4.M4_CODIGO	= SF4.F4_FORMULA
		WHERE 	SD2.%NotDel%
			AND SD2.D2_FILIAL 	= %XFilial:SD2%
			AND SD2.D2_DOC 		= %Exp:aNota[2]%
			AND SD2.D2_SERIE 	= %Exp:aNota[1]%
			AND SD2.D2_CLIENTE 	= %Exp:_cCodCli%
			AND SD2.D2_LOJA 	= %Exp:_cLoja%
			AND SD2.D2_COD 		= %Exp:aProd[2]%
			AND SD2.D2_ITEM 	= %Exp:_cItemPesq%
	EndSql
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSD2 == 0
		Break 
	Endif  
	SD2->(DbGoto((_cAliasPesq)->NREGSD2))
	SC6->(DbGoto((_cAliasPesq)->NREGSC6))
	SB1->(DbGoto((_cAliasPesq)->NREGSB1))

	_cRet 		:= AllTrim(MSMM(SB1->B1_DESC_P,36))  //MSMM(SB1->B1_DESC_P, nTamObserv)
	_cDescriPrd := _cRet 

	If Empty(_cDescriPrd)
		Break 
	Endif 
	While .T. 
		_nPos := At(CRLF, _cDescriPrd)
		If _nPos > 0
			Aadd(_aAuxPrd, AllTrim(Substr(_cDescriPrd,1,_nPos-1 )))
			_cDescriPrd := SubsTr(_cDescriPrd, _nPos+2)
		Else  
		if !Empty(_cDescriPrd)
			Aadd(_aAuxPrd, AllTrim(_cDescriPrd))
		Endif 
			Exit
		Endif
	EndDo
	_aAxuSZK := ZCARREGSZK( aNota[2], aNota[1], aProd[2])   //Trazer a Serie da Motor
	If Len(_aAxuSZK) > 0
		For _nPos := 1 To Len(_aAxuSZK)
			Aadd(_aAuxPrd, _aAxuSZK[_nPos] )
		Next 	
	Endif	
	//Se a TES for de veiculo e existir chassis 
	If SD2->D2_TES $ _cVeiTes .And. !Empty(SC6->C6_CHASSI) 
		Aadd(_aAuxPrd, "Chassi: "+SC6->C6_CHASSI)
	Endif 	

	//Verificar se existe informações na TES caso exista adcionar na matriz aTes que será validade posteriormente
	If (_cAliasPesq)->NREGSM4 > 0  
		SM4->(DbGoto((_cAliasPesq)->NREGSM4))
		If !Empty(SM4->M4_XMSG) .And. Ascan(_aTes,(_cAliasPesq)->NREGSM4) == 0  //Ascan(aTes,{|x| x[1] == SD2->D2_TES})
			Aadd(_aTes,(_cAliasPesq)->NREGSM4)
		Endif	
	Endif

End Sequence
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _aAuxPrd


/*/{Protheus.doc} ZCARREGSZK
Retornar a serie caso motor
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		
/*/
Static Function ZCARREGSZK(_cNota, _cSerie, _cCodProd)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cStatus 		:= "F"							As Character//A=Aberto;E=Enviado;F=Faturado;C=Cancelado;B=Bloqueado;R=Reprocessado                                                            

Local _aAxuSZK 		:= {}							As Array

Begin Sequence		
 	BeginSql Alias _cAliasPesq				
 	 	SELECT	ISNULL(VS3.R_E_C_N_O_,0)   NREGVS3				
				, ISNULL(SZK.R_E_C_N_O_,0) NREGSZK			
 	  			, ISNULL(VM5.R_E_C_N_O_,0) NREGVM5 			
 	  			, ISNULL(VM6.R_E_C_N_O_,0) NREGVM6 	
 	 	FROM %table:SZK% SZK		
 	 	JOIN %table:VS3% VS3
			ON	VS3.%notDel%
			AND VS3.VS3_FILIAL 	= %XFilial:VS3%		
			AND VS3.VS3_CODITE  = %Exp:_cCodProd%		
			AND VS3.VS3_XPICKI 	= SZK.ZK_XPICKI 
			AND VS3.VS3_SEQUEN 	<> ' '				
			AND VS3.VS3_QTDITE 	> 0				
 	 	JOIN %table:VM5% VM5				
			ON  VM5.%notDel%
			AND VM5.VM5_FILIAL 	= %XFilial:VM5%				
			AND VM5.VM5_NUMORC 	= VS3.VS3_NUMORC				
 	 	JOIN %table:VM6% VM6				
			ON  VM6.%notDel%
			AND VM6.VM6_FILIAL 	= %XFilial:VM6%				
			AND VM6.VM6_CODVM5 	= VM5.VM5_CODIGO 				
			AND VM6.VM6_COD  	= VS3.VS3_CODITE				
			AND TO_NUMBER(VM6.VM6_SEQUEN) = TO_NUMBER(VS3.VS3_SEQUEN)				
		WHERE SZK.%notDel%
			AND SZK.ZK_FILIAL	= %XFilial:SZK%
			AND SZK.ZK_NF		= %Exp:_cNota%
			AND SZK.ZK_SERIE	= %Exp:_cSerie%	
			AND SZK.ZK_STATUS 	= %Exp:_cStatus%
 	EndSql				
	/*/	
			JOIN %Table:SB1% SB1
			ON  SB1.%notDel%
			AND SB1.B1_FILIAL 	= %xFilial:SB1%
			AND SB1.B1_COD 		= VS3.VS3_CODITE
	
		AND VS3.VS3_CODITE  = %Exp:_cCodProd%
 	  			, VM5.R_E_C_N_O_ NREGVM5 			
 	  			, VM6.R_E_C_N_O_ NREGVM6 	
 	 	LEFT JOIN %table:VM5% VM5				
			ON  VM5.%notDel%
			AND VM5.VM5_FILIAL 	= %XFilial:VM5%				
			AND VM5.VM5_NUMORC 	= VS3.VS3_NUMORC				
 	 	LEFT JOIN %table:VM6% VM6				
			ON  VM6.%notDel%
			AND VM6.VM6_FILIAL 	= %XFilial:VM6%				
			AND VM6.VM6_CODVM5 	= VM5.VM5_CODIGO 				
			AND VM6.VM6_COD  	= VS3.VS3_CODITE				
			AND TO_NUMBER(VM6.VM6_SEQUEN) = TO_NUMBER(VS3.VS3_SEQUEN)				
	/*/
	//Caso existam registros preenchidos não Ã© a carga inicial e não pode receber da RG				
	If (_cAliasPesq)->(Eof()) .Or. (_cAliasPesq)->NREGSZK == 0
		Break 
	Endif 
	//Caso tenha mais de uma informação 
	While (_cAliasPesq)->(!Eof())
		SZK->(DbGoto(((_cAliasPesq)->NREGSZK)))
		//NSERIE: SQRE4T15BBBPC00001
		If !Empty(SZK->ZK_MENNOT)
			Aadd(_aAxuSZK, AllTrim(SZK->ZK_MENNOT) )
		Endif 	   
		(_cAliasPesq)->(DbSkip())
	EndDo	                
End Sequence
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _aAxuSZK
 				



/*/{Protheus.doc} ZCARREGVV0
Retornar a serie caso motor
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		/*/
Static Function ZCARREGVV0(_cObsNF)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cRet			:= ""							As Character

Default _cObsNF		:= ""

Begin Sequence
	If Empty(_cObsNF)
		Break
	Endif
	BeginSql Alias _cAliasPesq				
 	 	SELECT	YP_TEXTO 			
 	 	FROM %table:SYP% SYP		
		WHERE SYP.%NotDel%
			AND SYP.YP_FILIAL 	= %xFilial:SYP%
			AND SYP.YP_CHAVE 	= %Exp:_cObsNF%
 	EndSql		
	If (_cAliasPesq)->( Eof() )
		Break 
	Endif 	
	While (_cAliasPesq)->( !Eof() )
		_cRet += AllTrim((_cAliasPesq)->YP_TEXTO) + " "
		(_cAliasPesq)->( DbSkip() )
	EndDo

End Sequence 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _cRet


/*/{Protheus.doc} ZCARREGSD1
Retornar a serie caso motor
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		
/*/
Static Function ZCARREGSD1(_cNota, _cSerie, cCodCli, cLoja)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cRet			:= ""							As Character

Begin Sequence
 	BeginSql Alias _cAliasPesq				
 	 	SELECT	 ISNULL(SD1.R_E_C_N_O_,0) 	NREGSD1
				,ISNULL(SA1.R_E_C_N_O_,0) 	NREGSA1  			
 	 	FROM %table:SD1% SD1		
		JOIN %Table:SF2% SF2 
			ON  SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
			AND SF2.F2_DOC 		= SD1.D1_NFORI
			AND SF2.F2_SERIE 	= SD1.D1_SERIORI
			AND SF2.F2_CLIENTE 	= SD1.D1_FORNECE
			AND SF2.F2_LOJA 	= SD1.D1_LOJA
		JOIN %Table:SA1% SA1 
			ON  SA1.%notDel%
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			AND SA1.A1_COD 		= SF2.F2_CLIENT
			AND SA1.A1_LOJA 	= SF2.F2_LOJENT
		WHERE SD1.%NotDel%
			AND SD1.D1_FILIAL 	= %xFilial:SD1%
			AND SD1.D1_DOC 		= %Exp:_cNota%
			AND SD1.D1_SERIE 	= %Exp:_cSerie%
			AND SD1.D1_FORNECE 	= %Exp:cCodCli%
			AND SD1.D1_LOJA 	= %Exp:cLoja%
			AND SD1.D1_NFORI   <> ' '
 	EndSql		
	If (_cAliasPesq)->( Eof() ) .Or. (_cAliasPesq)->NREGSD1 == 0
		Break 
	Endif 	
	While (_cAliasPesq)->( !Eof() )
		SA1->( dbGoTo( (_cAliasPesq)->NREGSA1 ) )
		_cRet += Alltrim(SA1->A1_NOME) + " Local Retirada " + Alltrim(SA1->A1_END) + ;
				" Bairro "+Alltrim(SA1->A1_BAIRRO)+ " Município " + Alltrim(SA1->A1_MUN) + ;
				" Estado "+Alltrim(SA1->A1_EST) + " "
		(_cAliasPesq)->( DbSkip() )
	EndDo

End Sequence 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return Upper(_cRet)



/*/{Protheus.doc} ZCARMSGIMP
Monta mensagem específica para importação
@author 	
@since 		
@version 	 
@param 		 
@project    
@type 		Static function
@obs 
@return		Nulo
@history    DAC Denilso - 	20/05/2025 GAP383 - Incluir descricao do motor na DANFE de veículos
							Alteração na forma de erar os itens, incluído informações em Motor e deixado aberto para incluir informações em Bateria
@Obs		Foi separado a geração de importação para posterior adequação as funcionalidade incluídas no GAP183
/*/
Static Function ZCARMSGIMP(aProd, aNota, aComb, aEspVol, aDetPag, cMensCli, cMensFis, cCodCli,  cLoja )
Local _cEicMsg1     := SuperGetMv('CMV_EICMS1',.F.,"101/102/201/202/203/204/205") 	As Character
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cHawb		:= ""							As Character
Local _cCmd			:= ""							As Character
Local _cQry      	:= ""    						As Character
Local _cDesemb		:= ""							As Character
Local _cContainer   := ""							As Character
Local _cCaixas		:= ""							As Character
 
Local _nPos											As Numeric
	
Local _dDtDi 										As Date  

Begin Sequence
	BeginSql Alias _cAliasPesq
		SELECT ISNULL(SF1.R_E_C_N_O_,0) 	NREGSF1  
		FROM %table:SF1% SF1
		WHERE 	SF1.%NotDel%
			AND SF1.F1_FILIAL 	= %xFilial:SF1%
			AND SF1.F1_DOC 		= %Exp:aNota[2]%
			AND SF1.F1_SERIE 	= %Exp:aNota[1]%
			AND SF1.F1_TIPO 	= 'N'
			AND SF1.F1_FORMUL	= 'S'
			AND (SF1.F1_HAWB 	<> '      ' OR SF1.F1_XHAWB <> '      ')
	EndSql
	If (_cAliasPesq)->( Eof() ) .Or. (_cAliasPesq)->NREGSF1 == 0
		Break 
	Endif 	
	SF1->( dbGoTo( (_cAliasPesq)->NREGSF1 ) )
	// SW6 - Capa DI
	//ConOut("SW6 - Capa DI")
	if !Empty(SF1->F1_HAWB)
		_cHawb := SF1->F1_HAWB
	Else
		_cHawb := SF1->F1_XHAWB
	Endif
	/*
	//GAP432 - Atualização msg nota Entrada com dados de importação 
	SW6->(DbSetOrder(1)) // W6_FILIAL+W6_HAWB
	SYT->(DbSetOrder(1)) // YT_FILIAL+YP_COD_IMP
	If !Empty(_cHawb) .And. SW6->(DbSeek(xFilial("SW6") + _cHawb ))
		If SYT->(DbSeek(xFilial("SYT") + SW6->W6_IMPORT))
			cEntrega := " LOCAL DA ENTREGA: " + Alltrim(SYT->YT_NOME)+ "- ENDERECO: "+Alltrim(SYT->YT_ENDE)+" "+ALLTRIM(STR(SYT->YT_NR_END))+;
						", "+Alltrim(SYT->YT_BAIRRO)+","+Alltrim(SYT->YT_CIDADE)+"-"+Alltrim(SYT->YT_ESTADO) +" CEP: " +TRANSFORM(SYT->YT_CEP,"@R 99999-999") +;
						" CNPJ: "+ TRANSFORM(SYT->YT_CGC, "@R 99.999.999/9999-99") + " INSC. ESTADUAL: "+ TRANSFORM(SYT->YT_INSCR_E, "@R 999.999.999.999")
		EndIf
	Endif
	cMensCli := cMensCli + Upper(cEntrega) 
	*/
	//If SW6->(DbSeek(xFilial("SW6")+SF1->F1_HAWB))
	SW6->(DbSetOrder(1)) // W6_FILIAL+W6_HAWB
	If SW6->(DbSeek(xFilial("SW6")+_cHawb))
				//While !SW6->(eof()) .And. SW6->(W6_FILIAL+W6_HAWB) == xFilial("SW6")+SF1->F1_HAWB
		While !SW6->(eof()) .And. SW6->(W6_FILIAL+W6_HAWB) == xFilial("SW6")+_cHawb
			// N. DI.:   ; DT. DI.:
			//cMensCli += Alltrim(cMensCli)+IIF(!Empty(cMensCli)," ","") + "N. DI.: " + SW6->W6_DI_NUM
			//cMensCli += " DT. DI.: " + DTOC(SW6->W6_DTREG_D)
			// EIH - Tipo de Embalagem
			//ConOut("EIH - Tipo de Embalagem")
			//If EIH->(DbSeek(xFilial("EIH")+SF1->F1_HAWB))
			EIH->(DbSetOrder(1)) // EIH_FILIAL+EIH_HAWB+EIH_CODIGO
			SJF->(DbSetOrder(1)) // JF_FILIAL+JF_CODIGO
			If EIH->(DbSeek(xFilial("EIH")+_cHawb))
				//GAP146.Ajuste.no.complemento.da.nota.fiscal.de.importacao  implementado while caso tenha mais de um DAV 11/03/2024
				While EIH->EIH_FILIAL == FWxFilial("EIH") .And. EIH->EIH_HAWB == _cHawb
					If SJF->( dbSeek(xFilial("SJF")+EIH->EIH_CODIGO) )
						cMensCli += " EMBALAGEM: "  + ALLTRIM(SJF->JF_DESC)
						cMensCli += " QUANTIDADE: " + ALLTRIM(TRANS(EIH->EIH_QTDADE,AVSX3("EIH_QTDADE",6)))
					EndIf
					EIH->(DbSkip())
				EndDo	
			EndIf
			/* Suspense conforme solicitação Toninho comentar DAC - 31/03/2025
			If EIH->(DbSeek(xFilial("EIH")+_cHawb))
				//GAP146.Ajuste.no.complemento.da.nota.fiscal.de.importacao  implementado while caso tenha mais de um DAV 11/03/2024
				While EIH->EIH_FILIAL == FWxFilial("EIH") .And. EIH->EIH_HAWB == _cHawb
					If SJF->( dbSeek(xFilial("SJF")+EIH->EIH_CODIGO) )
						cMensCli += " EMBALAGEM: "  + ALLTRIM(SJF->JF_DESC)
						cMensCli += " QUANTIDADE: " + ALLTRIM(TRANS(EIH->EIH_QTDADE,AVSX3("EIH_QTDADE",6)))
					EndIf
					EIH->(DbSkip())
				EndDo	
			EndIf
			*/
			
			//cMensCli += " PESO BRUTO: " + ALLTRIM(TRANS(SW6->W6_PESO_BR,AVSX3("W6_PESO_BR",6)))
			//cMensCli += " PESO LIQUIDO: " + ALLTRIM(TRANS(SW6->W6_PESOL,AVSX3("W6_PESOL",6)))
			cMensCli += " PESO BRUTO: " + ALLTRIM(TRANS(SF1->F1_PBRUTO,AVSX3("F1_PBRUTO",6)))
			cMensCli += " PESO LIQUIDO: " + ALLTRIM(TRANS(SF1->F1_PLIQUI,AVSX3("F1_PLIQUI",6)))
			
			If SW6->W6_TIPODOC == "3" .And. !Empty(SW6->W6_IDEMANI)
				cMensCli += " NUMERO DTA: " + ALLTRIM(SW6->W6_IDEMANI)
			EndIf
			If !Empty(SW6->W6_HOUSE)
				cMensCli += " N BL.: " + ALLTRIM(SW6->W6_HOUSE)
			EndIf
			// SW9 - Capa de Invoices
			//ConOut("SW9 - Capa de Invoices")
			SW9->(DbSetOrder(3)) // W9_FILIAL+W9_HAWB
			If SW9->(DbSeek(xFilial("SW9")+SF1->F1_HAWB))
				cMensCli += " INVOICE: " + ALLTRIM(SW9->W9_INVOICE)
			EndIf
			// Valter Carvalho 19/10/2021
			// Alteração para mostrar somente o container da nota nas inofrmacoes complementares.
			// inicio
			// _cQry  := GetNextAlias()
			// _aCont := {}

			// _cCmd := CHAR(13) + CHAR(10) + " SELECT DISTINCT D1_XCONT,D1_XCASE FROM " + RetSqlName("SD1")
			// _cCmd += CHAR(13) + CHAR(10) + " WHERE "
			// _cCmd += CHAR(13) + CHAR(10) + "     D_E_L_E_T_= ' ' "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_FILIAL = '" + SF1->F1_FILIAL + "' "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_XCONT <> ' '  "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_SERIE  = '" + SF1->F1_SERIE  + "' "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_DOC    = '" + SF1->F1_DOC    + "' "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_FORNECE= '" + SF1->F1_FORNECE+ "' "
			// _cCmd += CHAR(13) + CHAR(10) + " AND D1_LOJA   = '" + SF1->F1_LOJA   + "' "
			// TcQuery _cCmd new Alias (_cQry)
			// (_cQry)->(DbEval({|| Aadd(_aCont, {Alltrim((_cQry)->D1_XCONT),Alltrim((_cQry)->D1_XCASE)})} , {|| .T.}))
			// (_cQry)->(DbCloseArea())
			// If Len(_aCont) > 0
			// 	_cCmd := ""
			// 	aEval(_aCont, {|it| _cCmd +=   it[1] + ", "})
			// 	_cCmd := Substr(_cCmd, 1, Len(_cCmd) -2 )
			// 	cMensCli += " Container(s): " + _cCmd + " "
			// 	_cCmd := ""
			// EndIf
			// Valter Carvalho 19/10/2021
			// Alteração para mostrar somente o container da nota nas inofrmacoes complementares.
			// fim
			// SWD - Despesas Declaração Importação
			//ConOut("SWD - Despesas Declaração Importação")
			iif("201" $ _cEicMsg1 .AND. SF1->F1_II      > 0 , cMensCli += " I.I.:"     + Alltrim(Transform(SF1->F1_II    , X3Picture("F1_II"     ))),)
			iif("202" $ _cEicMsg1 .AND. SF1->F1_IPI     > 0 , cMensCli += " I.P.I.:"   + Alltrim(Transform(SF1->F1_VALIPI  , X3Picture("F1_VALIPI"    ))),)
			iif("203" $ _cEicMsg1 .AND. SF1->F1_VALICM  > 0 , cMensCli += " I.C.M.S.:" + Alltrim(Transform(SF1->F1_VALICM  , X3Picture("F1_VALICM" ))),)
			iif("204" $ _cEicMsg1 .AND. SF1->F1_VALIMP6 > 0 , cMensCli += " PIS: "     + Alltrim(Transform(SF1->F1_VALIMP6 , X3Picture("F1_VALIMP6"))),)
			iif("205" $ _cEicMsg1 .AND. SF1->F1_VALIMP5 > 0 , cMensCli += " COFINS: "  + Alltrim(Transform(SF1->F1_VALIMP5 , X3Picture("F1_VALIMP5"))),)
			/*
			if !Empty(SF1->F1_HAWB)
				_cHawb := SF1->F1_HAWB
			Else
				_cHawb := SF1->F1_XHAWB
			endif
			*/
			//If SWD->(DbSeek(xFilial("SWD")+SF1->F1_HAWB))
			SWD->(DbSetOrder(1)) // WD_FILIAL+WD_HAWB+WD_DESPESA+DTOS(WD_DES_ADI)
			If SWD->(DbSeek(xFilial("SWD")+_cHawb))
				//While !SWD->(eof()) .And. SWD->(WD_FILIAL+WD_HAWB) == xFilial("SWD")+SF1->F1_HAWB
				While !SWD->(eof()) .And. SWD->(WD_FILIAL+WD_HAWB) == xFilial("SWD")+_cHawb
					If !SWD->WD_DESPESA $ _cEicMsg1
						cMensCli += " " + AllTrim(GetAdvFVal("SYB","YB_DESCR",xFilial("SYB")+SWD->WD_DESPESA,1,"")) + ": " + ALLTRIM(TRANS(SWD->WD_VALOR_R,AVSX3("WD_VALOR_R",6)))
					EndIf
					SWD->( dbSkip() )
				EndDo
			EndIf
			If !Empty(SW6->W6_LOCALN)
				//cMensCli += " LOCAL DA ENTREGA: " + cEicMsg2 // ALLTRIM(SW6->W6_LOCALN)
			EndIf
			SW6->( dbSkip() )
		EndDo
		// If Select(_cQry) <> 0
		// 	(_cQry)->(DbCloseArea())
		// 	Ferase(_cQry+GetDBExtension())
		// Endif  
	EndIf

	// Valter Carvalho 14/06/2021 eic 108
	// Se nota gerada por processo de importação do EIC, inserir as informações de PIS e COFINS
	// inserir mensagen de formulas nas tes
	/*
	if !Empty(SF1->F1_HAWB)
		_cHawb := SF1->F1_HAWB
	Else
		_cHawb := SF1->F1_XHAWB
	endif
	*/
	if !Vazio(_cHawb)
		_cCmd    := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DI_NUM")
		if !Empty(_cCmd)
			_dDtDi   := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DTREG_D")
			_cDesemb := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_LOCALN")
			//cMensFis += "Declaração de Importação: " + Alltrim(_cCmd) + "-" + Dtoc(_dDtDi) + '-' + alltrim(cDesemb) + '-'
		EndIf
		
		_cQry  := GetNextAlias()

		_cCmd := CHAR(13) + CHAR(10) + " SELECT DISTINCT CASE WHEN D1_TES = ' ' THEN D1_TESACLA ELSE D1_TES END AS D1_TES"
		_cCmd += CHAR(13) + CHAR(10) + " FROM " + RetSqlName("SD1") + " SD1"
		_cCmd += CHAR(13) + CHAR(10) + " WHERE  "
		_cCmd += CHAR(13) + CHAR(10) + "      D_E_L_E_T_ = ' ' "
		_cCmd += CHAR(13) + CHAR(10) + " AND  D1_FILIAL =  '" + SF1->F1_FILIAL   + "' "
		_cCmd += CHAR(13) + CHAR(10) + " AND  D1_DOC =     '" + SF1->F1_DOC      + "' "
		_cCmd += CHAR(13) + CHAR(10) + " AND  D1_SERIE =   '" + SF1->F1_SERIE    + "' "
		_cCmd += CHAR(13) + CHAR(10) + " AND  D1_FORNECE = '" + SF1->F1_FORNECE  + "' "
		_cCmd += CHAR(13) + CHAR(10) + " AND  D1_LOJA =    '" + SF1->F1_LOJA     + "' "

		TcQuery _cCmd new alias (+_cQry)
		While (_cQry)->(Eof()) = .F.
			_cCmd := Posicione("SF4", 1, FwxFilial("SF4") + (_cQry)->D1_TES, "F4_FORMULA")
			_cCmd := Posicione("SM4", 1, FwxFilial("SM4") + _cCmd, "M4_XMSG")
			cMensFis += Alltrim(_cCmd)
			(_cQry)->(DbSkip())
		EndDo
		If Select(_cQry) <> 0
			(_cQry)->(DbCloseArea())
			Ferase(_cQry+GetDBExtension())
		Endif  
						
		// tratar  o PIS eo COFINS
		cMensCli += ' PIS: '    + Alltrim(Transform(SF1->F1_VALIMP6, X3Picture("F1_VALIMP6")))
		cMensCli += ' COFINS: ' + Alltrim(Transform(SF1->F1_VALIMP5, X3Picture("F1_VALIMP5")))
		//Se é importação de CBU, tem que preencher os dados da prod / infAdProd
		//_cCmd := Posicione("SW6", 1, SF1->F1_FILIAL + SF1->F1_HAWB, "W6_XTIPIMP")
		_cCmd := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_XTIPIMP")
		If Posicione("ZZ8", 1, FwxFilial("ZZ8") + _cCmd, "ZZ8_TIPO") = "000005"
			_cCmd :=        " SELECT "
			_cCmd += CRLF + "   VE1.VE1_DESMAR,"
			_cCmd += CRLF + "   VVB.VVB_DESCRI,"
			_cCmd += CRLF + "   VVB.VVB_DESCRI,"
			_cCmd += CRLF + "   VV2.VV2_QTDPAS,"
			_cCmd += CRLF + "   VVC.VVC_DESCRI,"
			_cCmd += CRLF + "   CD9.CD9_TPCOMB,"
			_cCmd += CRLF + "   CD9.CD9_CHASSI,"
			_cCmd += CRLF + "   SWN.WN_ANOFAB ,"
			_cCmd += CRLF + "   SWN.WN_ANOMOD ,"
			_cCmd += CRLF + "   CD9.CD9_SERIAL,"
			_cCmd += CRLF + "   SW9.W9_DT_EMIS,"
			_cCmd += CRLF + "   SWN.WN_INVOICE,"
			_cCmd += CRLF + "   SW6.W6_DI_NUM, "
			_cCmd += CRLF + "   SW6.W6_DTREG_D "
			_cCmd += CRLF + "  FROM " + RetSQLName("SD1") + " SD1 "
			_cCmd += CRLF + "  INNER JOIN " + RetSQLName("CD9") + " CD9 "
			_cCmd += CRLF + "  		ON  CD9.D_E_L_E_T_ = ' ' "
			_cCmd += CRLF + "  		AND CD9.CD9_FILIAL = SD1.D1_FILIAL "
			_cCmd += CRLF + "  		AND CD9.CD9_DOC    = SD1.D1_DOC"
			_cCmd += CRLF + "        AND CD9.CD9_SERIE  = SD1.D1_SERIE "
			_cCmd += CRLF + "  		AND CD9.CD9_CLIFOR = SD1.D1_FORNECE "
			_cCmd += CRLF + "  		AND CD9.CD9_LOJA   = SD1.D1_LOJA"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("SWN") + " SWN "
			_cCmd += CRLF + " 	    ON  SWN.D_E_L_E_T_ = ' ' 
			_cCmd += CRLF + " 	    AND SWN.WN_FILIAL  = SD1.D1_FILIAL  
			_cCmd += CRLF + " 	    AND SWN.WN_DOC     = SD1.D1_DOC 
			_cCmd += CRLF + " 	    AND SWN.WN_SERIE   = SD1.D1_SERIE"
			_cCmd += CRLF + " 	    AND SWN.WN_FORNECE = SD1.D1_FORNECE 
			_cCmd += CRLF + " 	    AND SWN.WN_LOJA    = SD1.D1_LOJA 
			_cCmd += CRLF + " 	    AND SWN.WN_XVIN    = SD1.D1_CHASSI "
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("SW9") + " SW9 ON SW9.D_E_L_E_T_ = ' ' AND SW9.W9_FILIAL  = SWN.WN_FILIAL AND SW9.W9_INVOICE = SWN.WN_INVOICE"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("VV2") + " VV2 ON VV2.D_E_L_E_T_ = ' ' AND VV2.VV2_PRODUT = SD1.D1_COD"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("VE1") + " VE1 ON VE1.D_E_L_E_T_ = ' ' AND VE1.VE1_CODMAR = VV2.VV2_CODMAR"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("VVB") + " VVB ON VVB.D_E_L_E_T_ = ' ' AND VVB.VVB_CATVEI = VV2.VV2_CATVEI"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("VVC") + " VVC ON VVC.D_E_L_E_T_ = ' ' AND VVC.VVC_CODMAR = VV2.VV2_CODMAR AND VVC.VVC_CORVEI = VV2.VV2_COREXT"
			_cCmd += CRLF + "  LEFT JOIN " + RetSQLName("SW6") + " SW6 ON SW6.D_E_L_E_T_ = ' ' AND SW6.W6_HAWB    = SWN.WN_HAWB "
			_cCmd += CRLF + "  WHERE "
			_cCmd += CRLF + "           SD1.D_E_L_E_T_ = ' ' "
			_cCmd += CRLF + "       AND SD1.D1_FILIAL = '" + SF1->F1_FILIAL  + "' "
			_cCmd += CRLF + "       AND SD1.D1_DOC    = '" + SF1->F1_DOC     + "' "
			_cCmd += CRLF + "       AND SD1.D1_SERIE  = '" + SF1->F1_SERIE   + "' "
			_cCmd += CRLF + "       AND SD1.D1_FORNECE= '" + SF1->F1_FORNECE + "' "
			_cCmd += CRLF + "       AND SD1.D1_LOJA   = '" + SF1->F1_LOJA    + "' "
			_cCmd += CRLF + "       AND ROWNUM <= 1 "
			_cCmd += CRLF + "  ORDER BY D1_ITEM "

			_nPos := 1
			_cQry := GetNextAlias()
			TcQuery _cCmd new alias (_cQry)
			While (_cQry)->(Eof()) = .F.
				ConOut("SF1 - Notas de Importação "  + SF1->F1_DOC + " SERIE: " + SF1->F1_SERIE + " MONTAGEM DA TAG INFADICIONAL VEICULO" )
				aProd[_nPos, 25] := " Renavan: 0000000000"
				aProd[_nPos, 25] += " Marca:" + Alltrim( (_cQry)->VE1_DESMAR )
				aProd[_nPos, 25] += " Tipo:"  + Alltrim( (_cQry)->VVB_DESCRI )
				aProd[_nPos, 25] += " Motor:" + Alltrim( (_cQry)->CD9_SERIAL )
				aProd[_nPos, 25] += " Pass:"  + CvalTochar( (_cQry)->VV2_QTDPAS )
				aProd[_nPos, 25] += " Combu:" + Alltrim( aComb[ aScan (aComb,{ |x| x[1] == (_cQry)->CD9_TPCOMB} ) ] [ 02 ] )
				aProd[_nPos, 25] += " Cor:"   + Alltrim( (_cQry)->VVC_DESCRI )
				aProd[_nPos, 25] += " Chassi:"+ Alltrim( (_cQry)->CD9_CHASSI )
				aProd[_nPos, 25] += " Fab:"   + Substr( (_cQry)->WN_ANOFAB, 1, 4 )
				aProd[_nPos, 25] += " Mod:"   + Substr( (_cQry)->WN_ANOMOD, 1, 4 )
				aProd[_nPos, 25] += " Serie:" + Right( Alltrim( (_cQry)->CD9_CHASSI ), 8)
				aProd[_nPos, 25] += " Di:"    + Alltrim( (_cQry)->W6_DI_NUM )
				aProd[_nPos, 25] += " DtDi:"  + Dtoc( sTod( (_cQry)->W6_DTREG_D ) )
				_nPos ++
				(_cQry)->(DbSkip())
			EndDo
			If Select(_cQry) <> 0
				(_cQry)->(DbCloseArea())
				Ferase(_cQry+GetDBExtension())
			Endif  
		EndIf
	EndIf

	If !Empty(SF1->F1_XMSGADI)
		SF1->(DbSetOrder(1))
		SF1->(DbSeek(xFilial("SF1") + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))

		SD1->(DbSetOrder(1))
		SD1->(MsSeek(xFilial("SD1") + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))

		_cContainer := SD1->D1_XCONT
		_cCaixas    := SD1->D1_XCASE
		
		_cCmd := CRLF + " SELECT DISTINCT ZM_FILIAL,F1_SERIE, F1_DOC, ZM_INVOICE, W8_HAWB,ZM_CONT "
		_cCmd += CRLF + " 	FROM " + Retsqlname("SZM") + " SZM "
		_cCmd += CRLF + " 	LEFT JOIN " + Retsqlname("SW8") + " SW8 "
		_cCmd += CRLF + " 		 ON SW8.W8_FILIAL  = '" + FWxFilial('SW8') + "' "
		_cCmd += CRLF + " 		AND SW8.D_E_L_E_T_ = ' ' "
		_cCmd += CRLF + " 		AND SW8.W8_INVOICE = SZM.ZM_INVOICE "
		_cCmd += CRLF + " 		AND SW8.W8_HAWB    = '" + _cHawb + "'"
		_cCmd += CRLF + " 	LEFT JOIN " + Retsqlname("SF1") + " SF1 "
		_cCmd += CRLF + " 		 ON SF1.D_E_L_E_T_ = ' ' "
		_cCmd += CRLF + " 		AND SF1.F1_FILIAL  = '" + FWxFilial('SF1') + "'"
		_cCmd += CRLF + " 		AND SF1.F1_FORNECE = SW8.W8_FORN"
		_cCmd += CRLF + " 		AND SF1.F1_LOJA    = SW8.W8_FORLOJ"
		_cCmd += CRLF + " 		AND SF1.F1_HAWB    = '" + _cHawb + "' "
		_cCmd += CRLF + " 	WHERE "
		_cCmd += CRLF + " 			SZM.D_E_L_E_T_ = ' ' "
		_cCmd += CRLF + " 		AND SZM.ZM_FILIAL = '" + FWxFilial('SZM') + "' "
		_cCmd += CRLF + " 		AND SZM.ZM_CONT = '" + _cContainer + "' "
		_cCmd += CRLF + " 	ORDER BY F1_DOC"
		
		TcQuery _cCmd new alias (_cQry)

		(_cQry)->(DbGoTop()) = .F.

		_cCmd    := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DI_NUM")
		if !Empty(_cCmd)
			_dDtDi   := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DTREG_D")
			_cDesemb := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_LOCALN")
			//cMensFis += "Declaração de Importação: " + Alltrim(_cCmd) + "-" + Dtoc(_dDtDi) + '-' + alltrim(_cDesemb) + '-'
		EndIf

		cMensCli += "  Desembarque: " + Alltrim((_cQry)->W8_HAWB) + " Container: " + Alltrim(_cContainer) 
		cMensCli += "  Caixa: " + Alltrim(_cCaixas) + " Impostos recolhidos na(s) Nota(s) fiscal(is) Ser/Doc: "

		While (_cQry)->(Eof()) = .F.
			cMensCli += Alltrim((_cQry)->F1_SERIE) + "/" + (_cQry)->F1_DOC + "  "
			(_cQry)->(DbSkip())
		EndDo
		(_cQry)->(DbCloseArea())
		cMensCli := SubStr(cMensCli, 1, Len(cMensCli)-2)
		//cMensCli += " Valores dos impostos: " + Alltrim(SF1->F1_XMSGADI)
		aDetPag[1,1] := "90" // sem pagamento
		aEspVol := {{                    ;
			"Container"			  ,;
			1         			  ,;
			SF1->F1_PLIQUI			  ,;
			SF1->F1_PBRUTO			  ,;
			SubStr(_cContainer, 1,  4)  ,;
			SubStr(_cContainer, 5, 10)   ;
			}}
	Endif		
End Sequence
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return Nil



//Relacionamento de Combustivel VV1_CODVEI
Static Function DeParaComb( cCombVV1 )
Local cRetorno := "" 			As Character 

	Do Case
	Case cCombVV1 == "0" ; cRetorno := "02" // Gasolina
	Case cCombVV1 == "1" ; cRetorno := "01" // Alcool
	Case cCombVV1 == "2" ; cRetorno := "03" // Diesel
	Case cCombVV1 == "3" ; cRetorno := "15" // Gas Natural
	Case cCombVV1 == "4" ; cRetorno := "16" // Alcool/Gasolina
	Case cCombVV1 == "5" ; cRetorno := "17" // Alcool/Gasolina/GNV
	Case cCombVV1 == "9" ; cRetorno := ""   // Sem Combustivel
	Case cCombVV1 == "A" ; cRetorno := "04" // Gasogenio
	Case cCombVV1 == "B" ; cRetorno := "05" // Gas Metano
	Case cCombVV1 == "C" ; cRetorno := "06" // Eletrico/Fonte Interna
	Case cCombVV1 == "D" ; cRetorno := "07" // Eletrico/Fonte Externa
	Case cCombVV1 == "E" ; cRetorno := "08" // Gasol/Gas Natural Combustivel
	Case cCombVV1 == "F" ; cRetorno := "09" // Alcool/Gas Natural Combustivel
	Case cCombVV1 == "G" ; cRetorno := "10" // Diesel/Gas Natural Combustivel
	Case cCombVV1 == "H" ; cRetorno := "12" // Alcool/Gas Natural Veicular
	Case cCombVV1 == "I" ; cRetorno := "13" // Gasolina/Gas Natural Veicular
	Case cCombVV1 == "J" ; cRetorno := "14" // Diesel/Gas Natural Veicular
	Case cCombVV1 == "K" ; cRetorno := "18" // Gasolina/Eletrico
	EndCase
	//aadd(aComb, {"11"	, "VIDE/CAMPO/OBSERVACAO"})
Return cRetorno

//Carregar Matriz com Especificação de Veiculo
Static Function ZEspeciVei()
Local _aRet := {}						As Array
	
	aadd(_aRet,{"01","PASSAGEIRO"})
	aadd(_aRet,{"02","CARGA"})
	aadd(_aRet,{"03","MISTO"})
	aadd(_aRet,{"04","CORRIDA"})
	aadd(_aRet,{"05","TRACAO"})
	aadd(_aRet,{"06","ESPECIAL"})
	aadd(_aRet,{"07","COLECAO"})
Return _aRet


//Carregar matriz com informações de Combiustivel
Static Function ZCombusVei()
Local _aRet := {}						As Array

	aadd(_aRet, {"01"	, "ALCOOL"})
	aadd(_aRet, {"02"	, "GASOLINA"})
	aadd(_aRet, {"03"	, "DIESEL"})
	aadd(_aRet, {"04"	, "GASOGENIO"})
	aadd(_aRet, {"05"	, "GAS METANO"})
	aadd(_aRet, {"06"	, "ELETRICO/FONTE INTERNA"})
	aadd(_aRet, {"07"	, "ELETRICO/FONTE EXTERNA"})
	aadd(_aRet, {"08"	, "GASOL/GAS NATURAL COMBUSTIVEL"})
	aadd(_aRet, {"09"	, "ALCOOL/GAS NATURAL COMBUSTIVEL"})
	aadd(_aRet, {"10"	, "DIESEL/GAS NATURAL COMBUSTIVEL"})
	aadd(_aRet, {"11"	, "VIDE/CAMPO/OBSERVACAO"})
	aadd(_aRet, {"12"	, "ALCOOL/GAS NATURAL VEICULAR"})
	aadd(_aRet, {"13"	, "GASOLINA/GAS NATURAL VEICULAR"})
	aadd(_aRet, {"14"	, "DIESEL/GAS NATURAL VEICULAR"})
	aadd(_aRet, {"15"	, "GAS NATURAL VEICULAR"})
	aadd(_aRet, {"16"	, "ALCOOL/GASOLINA"})
	aadd(_aRet, {"17"	, "ALCOOL/GASOLINA/GNV"})
	aadd(_aRet, {"18"	, "GASOLINA/ELETRICO"})
	aadd(_aRet, {""		, "SEM COMBUSTIVEL"})
Return _aRet



//Posicionar Nota
Static Function FPosSF1(aNota, cCodCli, cLoja)
Local _cAliasPesq	:= GetNextAlias()				As Character
Local _nRegSF1		:= 0
	//F1_FILIAL+F1_DOC+F1_SERIE+F1_FORNECE+F1_LOJA+F1_TIPO                                                                                                            
	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
		SELECT ISNULL(SF1.R_E_C_N_O_,0) NREGSF1
		FROM %table:SF1% SF1
		WHERE SF1.%NotDel%
			AND SF1.F1_FILIAL 	= %XFilial:SF1%
			AND SF1.F1_DOC 		= %Exp:aNota[2]%
			AND SF1.F1_SERIE 	= %Exp:aNota[1]%
			AND SF1.F1_FORMUL 	= 'S'
			AND (SF1.F1_HAWB 	<> '      ' OR SF1.F1_XHAWB <> '      ')
	EndSql
	//		AND SF1.F1_FORNECE 	= %Exp:cCodCli%
	//		AND SF1.F1_LOJA 	= %Exp:cLoja%
	//AND (SF1.F1_HAWB 	<> '      ' OR SF1.F1_XHAWB <> '      ')
	//AND SF1.F1_TIPO 	= 'N'
	If (_cAliasPesq)->( !Eof() ) .And. (_cAliasPesq)->NREGSF1 > 0
		_nRegSF1 :=  (_cAliasPesq)->NREGSF1
	Endif 	
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _nRegSF1



//Preencher dados adicionais 
Static Function FDadoAdMsg(_nRegSF1, cMensCli, aDetPag, aEspVol)
Local _lRet := .F. 									As Logical

Local _cAliasPesq	:= GetNextAlias()				As Character
Local _cHawb										As Character
Local _cContainer 									As Character
Local _cCaixas    									As Character
Local _cDesemb    									As Character
Local _cCmd											As Character

Local _dDtDi   										As Date
		 

Default _nRegSF1 := 0

Begin Sequence
	If _nRegSF1 == 0
		Break
	Endif 

	SF1->(DbGoto(_nRegSF1))
	If Empty(SF1->F1_XMSGADI)
		Break
	Endif

	if !Empty(SF1->F1_HAWB)
		_cHawb := SF1->F1_HAWB
	Else
		_cHawb := SF1->F1_XHAWB
	endif

	//SF1->(DbSetOrder(1))
	//SF1->(DbSeek(xFilial("SF1") + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))
	SD1->(DbSetOrder(1))
	SD1->(DbSeek(xFilial("SD1") + SF1->F1_DOC + SF1->F1_SERIE + SF1->F1_FORNECE + SF1->F1_LOJA))

	_cContainer := SD1->D1_XCONT
	_cCaixas    := SD1->D1_XCASE

	BeginSql Alias _cAliasPesq //Define o nome do alias tempor?rio 
		SELECT DISTINCT F1_SERIE, F1_DOC, ZM_INVOICE, W8_HAWB
		FROM %table:SZM% SZM
		JOIN %table:SW8% SW8 
		 	ON	SW8.%NotDel% 	
			AND SW8.W8_FILIAL 	= %XFilial:SW8%
			AND SW8.W8_INVOICE 	= SZM.ZM_INVOICE 
			AND SW8.W8_HAWB   	= %Exp:_cHawb%
		LEFT JOIN %table:SF1% SF1 
		 	ON	SF1.%NotDel% 	
			AND SF1.F1_FILIAL 	= %XFilial:SF1%
			AND SF1.F1_FORNECE	= SW8.W8_FORN
			AND SF1.F1_LOJA		= SW8.W8_FORLOJ
			AND SF1.F1_HAWB 	= SW8.W8_HAWB
		WHERE SZM.%NotDel%
			AND SZM.ZM_FILIAL 	= %XFilial:SZM%
			AND SZM.ZM_CONT 	= %Exp:_cContainer%
		ORDER BY SF1.F1_DOC			
	EndSql
	If (_cAliasPesq)->( Eof() ) 
		Break
	Endif 
	(_cAliasPesq)->(DbGoTop())
	_cCmd    := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DI_NUM")
	if !Empty(_cCmd)
		_dDtDi   := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_DTREG_D")
		_cDesemb := Posicione("SW6", 1, SF1->F1_FILIAL + _cHawb, "W6_LOCALN")
		//cMensFis += "Declaração de Importação: " + Alltrim(_cCmd) + "-" + Dtoc(_dDtDi) + '-' + alltrim(_cDesemb) + '-'
	EndIf
	cMensCli += "  Desembarque: " + Alltrim((_cAliasPesq)->W8_HAWB) + " Container: " + Alltrim(_cContainer) 
	cMensCli += "  Caixa: " + Alltrim(_cCaixas) + " Impostos recolhidos na(s) Nota(s) fiscal(is) Ser/Doc: "
	While (_cAliasPesq)->(Eof()) = .F.
		cMensCli += Alltrim((_cAliasPesq)->F1_SERIE) + "/" + (_cAliasPesq)->F1_DOC + "  "
		(_cAliasPesq)->(DbSkip())
	EndDo

	cMensCli 		:= SubStr(cMensCli, 1, Len(cMensCli)-2)
	_cCmd			:= Alltrim(SF1->F1_XMSGADI)
	If SubsTr(_cCmd,Len(_cCmd),1) == ","
		_cCmd := SubsTr(_cCmd,1,Len(_cCmd)-1)
	Endif 
	cMensCli 		+= " Valores dos impostos: " + _cCmd
	
	aDetPag[1,1] 	:= "90" // sem pagamento
	aEspVol 		:= {{                    		;
						"Container"			  		,;
						1         			  		,;
						SF1->F1_PLIQUI			  	,;
						SF1->F1_PBRUTO			  	,;
						SubStr(_cContainer, 1,  4)  ,;
						SubStr(_cContainer, 5, 10)   ;
						}}
	_lRet := .T.	
End Sequence 
If Select(_cAliasPesq) <> 0
	(_cAliasPesq)->(DbCloseArea())
	Ferase(_cAliasPesq+GetDBExtension())
Endif  
Return _lRet
