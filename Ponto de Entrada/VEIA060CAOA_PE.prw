#Include "totvs.ch"
#Include 'Protheus.ch'
#Include 'Topconn.ch'

/*/{Protheus.doc} VEIA060
Ponto de Entrada MVC da rotina VEIA060
@type       function
@version  	P12.1.23
@author 	A.Carlos
@since  	29/08/2022
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@history    25/03/2024, A.Carlos, Incluido cinco campos de comissao de vendas 
/*/
User Function VEIA060()

	Local aParam     := PARAMIXB
	Local xRet       := .T.
	Local oObj 
	Local cIdPonto   := ""
	Local cIdModel   := ""
	Local cTpVdNaoPe := ""
	Local _cPgNF     := AllTrim( GetMV('CMV_FAT011') )
    Local   _cTransp    As Character    
    Local   _cTpFre     AS Character
    Local   _aTransp    AS Array 
    Local   _cPxcliTra  As Character
    Local   _aDad1Step  AS Array 
    Local   _aDad2Step  AS Array 
    Local   _cArrclTr   AS Array 
    Local   _cXClien    As Character
	Local	_cXLOja	    As Character	
    Local   _cXTrans    As Character
    Local   _cXTPfre    As Character
    Local   nxi         As Numeric
    Local   nPosCli     As Numeric
    Local   _cXcliente  As Character
    Local   _cXlojClie  As Character
    Local   _cXUfcli    As Character
    Local   _cXfat19tr  As Character
    Local   _cXTpFat19  As Character

    Local   _cPxExclTr  As Character
    Local   _aEx1Step   AS Array 
    Local   _aEx2Step   AS Array 
    Local   _cArcExUf   AS Array 
    Local   _cXCliUf    As Character


	Private _cParc   := ""
	
	if Type("_cDocRef") <> "C"
		Public _cDocRef := ""
	EndIf

	If aParam <> Nil 
		oObj      := aParam[1]
		cIdPonto  := aParam[2]
		cIdModel  := aParam[3]

		Do Case
		Case cIdPonto == "FORMLINEPRE"
			If aParam[5] == "SETVALUE"
				Do Case
				Case cIdModel == "MODEL_VRK"
					_cDocRef := FWFldGet("VRJ_PEDIDO") + FWFldGet("VRK_ITEPED")

				Case cIdModel == "MODEL_VRL"
					If aParam[6] == "VRL_XFORPA"
						SE4->(dbSetOrder(1))
						IF SE4->(MsSeek( FWxFilial("SE4") + FWFldGet("VRL_XFORPA") ))
							oObj:SetValue("VRL_XFORMA",SE4->E4_XFORMA)
							If ! Empty(FWFldGet("VRL_E1DTEM"))
								oObj:SetValue("VRL_E1DTVE",Condicao(1, SE4->E4_CODIGO , ,FWFldGet("VRL_E1DTEM"))[1,1] )
							EndIf
						EndIf
					EndIf
					If aParam[6] == "VRL_XFORMA"
						If AllTrim(FWFldGet("STATUS_FIN")) == "SEM_FINANC"
							If AllTrim(FWFldGet("VRL_XFORMA")) $ "TED/BOL/FBA/CTE/FIE/LEA"
								oObj:SetValue("VRL_GERTIT","1")
							Else
								oObj:SetValue("VRL_GERTIT","0")
							EndIf
						EndIf
					EndIf

					If aParam[6] == "VRL_E1PARC" 
						cTpVdNaoPe := SuperGetMV("MV_ZTPVDCH" , .F. , "03/05/")	// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.
						cTpVdNaoPe := AllTrim(cTpVdNaoPe)
						If AllTrim(FWFldGet("VRJ_TIPVEN")) $ cTpVdNaoPe 		// --> "03/05/"
							If Empty(FWFldGet("VRK_CHASSI")) 
								MsgInfo("O 'Tipo Venda' (VRJ_TIPVEN) esta cadastrado com um desses tipos ["+cTpVdNaoPe+"]  .e.  o campo 'Chassi' (VRK_CHASSI) nao esta preenchido !!!" + Chr(13)+Chr(10) + Chr(13)+Chr(10) + ;
										"Sera necessario o preenchimento do campo 'Chassi' para permissao da gravacao do Pedido de Venda.", "VEIA060CAOA_PE.prw - VRL_E1PARC") 
							EndIf 
						EndIf 
					EndIf 
					If aParam[6] == "VRL_E1TIPO" 
						cTpVdNaoPe := SuperGetMV("MV_ZTPVDCH" , .F. , "03/05/")	// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.
						cTpVdNaoPe := AllTrim(cTpVdNaoPe) 
						If AllTrim(FWFldGet("VRJ_TIPVEN")) $ cTpVdNaoPe 		// --> "03/05/"
							If Empty(FWFldGet("VRK_CHASSI")) 
								MsgInfo("O 'Tipo Venda' (VRJ_TIPVEN) esta cadastrado com um desses tipos ["+cTpVdNaoPe+"]  .e.  o campo 'Chassi' (VRK_CHASSI) nao esta preenchido !!!" + Chr(13)+Chr(10) + Chr(13)+Chr(10) + ;
										"Sera necessario o preenchimento do campo 'Chassi' para permissao da gravacao do Pedido de Venda.", "VEIA060CAOA_PE.prw - VRL_E1TIPO") 
							EndIf 
						EndIf 
						If Altera .or. INCLUI
							If  !Empty(FWFldGet("VRL_E1TIPO")) .and. !(Alltrim(FWFldGet("VRL_E1TIPO")) $ "PR")
								MsgInfo("Tipo de Titulo invalido no SIGAVEI, acito somente tipo PR", "[VEIA060CAOA_PE] - VRL_E1TIPO") 
								xRet :=  .F.
							EndIf
						EndIf
					EndIf 
					If aParam[6] == "VRL_E1NATU" 
						cTpVdNaoPe := SuperGetMV("MV_ZTPVDCH" , .F. , "03/05/")	// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.
						cTpVdNaoPe := AllTrim(cTpVdNaoPe) 
						If AllTrim(FWFldGet("VRJ_TIPVEN")) $ cTpVdNaoPe 		// --> "03/05/"
							If Empty(FWFldGet("VRK_CHASSI")) 
								MsgInfo("O 'Tipo Venda' (VRJ_TIPVEN) esta cadastrado com um desses tipos ["+cTpVdNaoPe+"]  .e.  o campo 'Chassi' (VRK_CHASSI) nao esta preenchido !!!" + Chr(13)+Chr(10) + Chr(13)+Chr(10) + ;
										"Sera necessario o preenchimento do campo 'Chassi' para permissao da gravacao do Pedido de Venda.", "VEIA060CAOA_PE.prw - VRL_E1NATU") 
							EndIf
						EndIf
					EndIf
					If aParam[6] == "VRL_E1VALO"
						cTpVdNaoPe := SuperGetMV("MV_ZTPVDCH" , .F. , "03/05/")	// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.
						cTpVdNaoPe := AllTrim(cTpVdNaoPe)
						If AllTrim(FWFldGet("VRJ_TIPVEN")) $ cTpVdNaoPe 		// --> "03/05/"
							If Empty(FWFldGet("VRK_CHASSI"))
								MsgInfo("O 'Tipo Venda' (VRJ_TIPVEN) esta cadastrado com um desses tipos ["+cTpVdNaoPe+"]  .e.  o campo 'Chassi' (VRK_CHASSI) nao esta preenchido !!!" + Chr(13)+Chr(10) + Chr(13)+Chr(10) + ;
										"Sera necessario o preenchimento do campo 'Chassi' para permissao da gravacao do Pedido de Venda.", "VEIA060CAOA_PE.prw - VRL_E1VALO") 
							EndIf
						EndIf
					EndIf
				EndCase

			EndIf
		
		Case cIdPonto == "FORMLINEPOS"
		//	ConOut(cIdModel + " - " + cIdPonto)
			If cIdModel == "MODEL_VRL"
				If oObj:GetValue("VRL_XFORMA") == "PUT" .And. Empty(oObj:GetValue("VRL_XPLACA"))
					Help( Nil , Nil ,"PLACAOBRIGAT" , , "Necessario informar campo PLACA quando forma de pagamento for igual a PUT.",1,0,Nil, Nil, Nil, Nil,Nil , {"Informar campo de placa de veiculo."} ) 
					Return .F. 
				EndIf 
			EndIf 

			If cIdModel == "MODEL_RESUMO" //Incluido por A.Carlos 07/04/26 p/ gatilhar a Transportadora no Orcamento

    			_cXfat19tr  := AllTrim(SuperGetMV( "MV_FAT19TR" , ,"" ))   //Pariametro para indicacao codigo transportadora e tipo de Frete
    			_cXTpFat19  :=  ""
    			_aTransp    :=  {}

				//Para pegar a Transportadoora Padrao
    			If !Empty(_cXfat19tr)
        			_aTransp := StrTokArr(_cXfat19tr,";")
        			If Len(_aTransp) > 0
            			_cXfat19tr  :=  _aTransp[1]
            			_cXTpFat19  :=  If(Len(_aTransp) > 1,_aTransp[2], "C")  //Caso nao localize trazer tipo de Frete como CIF  
        			Endif 
    			Endif

                //INC0161904
                _cPxcliTra  := AllTrim(SuperGetMV( "CMV_XCLTRA" , ,"" ))   // Seguir esse modelo, exemplo, '999999;999999;C|888888;888888;C|' para definir Cliente e Transportadora e Tipo do Frete e ao novo cliente colocar o pipeline '|' para separar
                _aDad1Step  :=  {} 
                _aDad2Step  :=  {}
                _cArrclTr   :=  {}
                _cXClien    :=  ""   //Codigo do Cliente
                _cXTrans    :=  ""   //Codigo da Transportadora
                _cXTPfre    :=  ""  //Tipo do Frete. Caso nao localize traz tipo de Frete como CIF 
				_cXLOja     :=  ""   //Loja do Cliente
                //Para pegar a Transportadora para cliente Changan
				If !Empty(_cPxcliTra)
                    _aDad1Step := StrTokArr(_cPxcliTra,"|")
        			If Len(_aDad1Step) > 0
            			For nxi := 1 To Len(_aDad1Step)
                			_aDad2Step := StrTokArr(_aDad1Step[nxi],";")
                    		_cXClien    :=  _aDad2Step[1]   //Codigo do Cliente
                    		_cXTrans    :=  Iif(Len(_aDad2Step) > 1      , _aDad2Step[2], Space(TamSX3("A4_COD")[1] ))   //Codigo da Transportadora
                    		_cXTPfre    :=  Upper(Iif(Len(_aDad2Step) > 2, _aDad2Step[3], "C"                       ))  //Tipo do Frete. Caso nao localize traz tipo de Frete como CIF  
                    		_cXLOja     :=  Iif(Len(_aDad2Step) > 3      , _aDad2Step[4], Space(TamSX3("A1_LOJA")[1]))   //Loja do Cliente
                    		AADD(_cArrclTr,{ _cXClien, _cXTrans, _cXTPfre, _cXLOja })    //  Adiciono para a Array o DE-PARA Clientes x Transportadora
            			Next nxi
        			Endif
    			Endif

    			//INC0167885 (Validar por regiao se existe uma transportadora diferente para esse cliente)
    			_cPxExclTr  := AllTrim(SuperGetMV( "CMV_XEXCTR" , ,"" ))   // Seguir esse modelo, exemplo, 'SP;999999;999999;C|RJ;999999;999999;C|' para definir Cliente e Transportadora e Tipo do Frete e UF ao novo cliente colocar o pipeline '|' para separar 'SP;000379;000025;C|'
    			_aEx1Step   :=  {} 
    			_aEx2Step   :=  {}
    			_cArcExUf   :=  {}
    			_cXCliUf    :=  ""   //UF Excecao
    			_cXClien    :=  ""   //Codigo do Cliente
    			_cXTrans    :=  ""   //Codigo da Transportadora
    			_cXTPfre    :=  ""  //Tipo do Frete. Caso nao localize traz tipo de Frete como CIF  
    			_cXLOja     :=  ""   //Loja do Cliente

                //Para pegar a Transportadora para cliente Changan Por UF
    			If !Empty(_cPxExclTr)
        			_aEx1Step := StrTokArr(_cPxExclTr,"|")
        			If Len(_aEx1Step) > 0
            			For nxi := 1 To Len(_aEx1Step)
                			_aEx2Step := StrTokArr(_aEx1Step[nxi],";")
                    		_cXCliUf    :=  _aEx2Step[1]   //UF Excecao
                    		_cXClien    :=  _aEx2Step[2]   //Codigo do Cliente
                    		_cXTrans    :=  Iif(Len(_aEx2Step) > 2      , _aEx2Step[3], Space(TamSX3("A4_COD")[1] ))   //Codigo da Transportadora
                    		_cXTPfre    :=  Upper(Iif(Len(_aEx2Step) > 3, _aEx2Step[4], "C"                       ))  //Tipo do Frete. Caso nao localize traz tipo de Frete como CIF  
                    		_cXLOja     :=  Iif(Len(_aEx2Step) > 4      , _aEx2Step[5], Space(TamSX3("A1_LOJA")[1]))   //Loja do Cliente
                    		AADD(_cArcExUf,{ _cXCliUf, _cXClien, _cXTrans, _cXTPfre, _cXLOja })    //  Adiciono para a Array o DE-PARA Clientes x Transportadora
            			Next nxi
        			Endif
    			Endif

				oModel    := FWModelActive()
				oModelVRJ := oModel:GetModel("MODEL_VRJ")

                _cXcliente  :=  oModelVRJ:GetValue("VRJ_CODCLI")
                _cXlojClie  :=  oModelVRJ:GetValue("VRJ_LOJA")

                _cTransp    :=  _cXfat19tr
                _cTpFre     :=  _cXTpFat19
                
				//INC0161904 
                //Caso o cliente seja o relacionado no parametro CMV_XCLTRA traz a transpotadora  
                If Len(_cArrclTr) > 0
                	
					nPosCli := aScan(_cArrclTr, {|x| AllTrim(Upper(x[1])) == _cXcliente .AND. AllTrim(Upper(x[4])) == _cXlojClie }) // Pesquisa a Cliente
                    
					IF nPosCli == 0
						nPosCli := aScan(_cArrclTr, {|x| AllTrim(Upper(x[1])) == _cXcliente  }) // Pesquisa a Cliente
					ENDIF

					If nPosCli > 0
                    	If .Not.Empty(_cArrclTr[nPosCli,2])
                    
					    	_cTransp    :=  _cArrclTr[nPosCli,2]
                            _cTpFre     :=  _cArrclTr[nPosCli,3]
                           
                        Endif

                        //INC0167885 (Validar por regiao se existe uma transportadora diferente para esse cliente)
                        //Inclusao de Nova Transportadora para o Cliente Changan SP  '000025'
                        If Len(_cArcExUf) > 0
                        	_cXUfcli    :=  Posicione("SA1",1,FWxFilial("SA1")+_cXcliente+_cXlojClie,"A1_EST")
                            
							nPosCli     :=  aScan(_cArcExUf, {|x| AllTrim(Upper(x[1]))+AllTrim(Upper(x[2]))+AllTrim(Upper(x[5])) == AllTrim(Upper(_cXUfcli))+AllTrim(Upper(_cXcliente)) + AllTrim(Upper(_cXlojClie)) }) // Pesquisa a Cliente
							
							IF nPosCli == 0
						    	nPosCli     :=  aScan(_cArcExUf, {|x| AllTrim(Upper(x[1]))+AllTrim(Upper(x[2])) == AllTrim(Upper(_cXUfcli))+AllTrim(Upper(_cXcliente)) }) // Pesquisa a Cliente
							EndIF
							
							If nPosCli > 0
                            	If .Not.Empty(_cArcExUf[nPosCli,3])
                                	_cTransp    :=  _cArcExUf[nPosCli,3]
                                    _cTpFre     :=  _cArcExUf[nPosCli,4]
                                Endif
                            Endif
                        Endif
                    Endif
                Endif

				oModelVRJ:SetValue("VRJ_CODTRA", _cTransp)

			Endif

			If cIdModel == "MODEL_VRK"
				//Valor de tabela igual ao valor pretendido. LoadValue grava sem disparar
				//gatilhos nem o recálculo do preço (fórmula MV_MIL0121).
				If oObj:GetValue("VRK_VALPRE") > 0 .And. oObj:GetValue("VRK_VALTAB") <> oObj:GetValue("VRK_VALPRE")
					oObj:LoadValue("VRK_VALTAB", oObj:GetValue("VRK_VALPRE"))
				EndIf
				If Funname() == "VEIA060" .and. Empty(oObj:GetValue("VRK_OPER")) .AND. !AtIsRotina('VA0600013_CONSULTAMODELO')
					Help( Nil , Nil ,"TIPOPER" , , "Obrigatorio o Preenchiemto do Tipo de Operacao",1,0,Nil, Nil, Nil, Nil,Nil , {"Informar campo de Operacao."} ) 
					Return .F. 
				EndIf 
			EndIf 
			
		Case cIdPonto == "FORMCOMMITTTSPOS"
			If cIdModel == "MODEL_VRJ" 			// "VEIA060"
				If FWIsInCallStack("VA0600183_IntegraVEIXX002") .And. !Empty( AllTrim( FWFldGet("VRJ_PEDCOM") ) )// INTEGRACAO DO VEIA060 - AVANCAR PEDIDO.
					oObj:SetValue("VRJ_XINTEG","X")
				EndIf
			EndIf

			// --> Incluso  CRISTIANO  14/12/2021   (*INICIO*) ----------------------- //
			/*
			Mensagem alerta impeditivo ao tentar gravar um pedido de vendas que nao possua o "Chassi" (VRK_CHASSI) preenchido  .E.  possua dados 
			do titulo preenchido em "Negociacao para o Veiculo selecionado" (grid com tabela VRL).
			Esta mensagem/regra impeditiva so sera considerada para os pedidos com o campo "Tipo Venda" (VRJ_TIPVEN) contido no conteudo do NOVO 
			parametro denominado "MV_ZTPVDCH".
			O conteudo deste parametro, a principio, esta cadastrado com "03/05/"
			E tambem, so sera considerada para as opcoes (menu) de "Incluir" ou "Alterar". Contempla condicional para nao passar nesta regra, caso 
			seja via opcao (meny) de "Faturar Atendimentos".
			*/
		Case cIdPonto == "MODELPOS"
			If !AtIsRotina(Upper("VA0600273_TelaFaturarAtendimentos")) 			// --> Nao entrar se estiver rodando da rotina "Faturar Atendimentos"
				cTpVdNaoPe := SuperGetMV( "MV_ZTPVDCH" , .F. , "03/05/" ) 		// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.
				cTpVdNaoPe := AllTrim(cTpVdNaoPe)
				If AllTrim(FWFldGet("VRJ_TIPVEN")) $ cTpVdNaoPe 				// --> "03/05/"
					If FWFldGet("VRL_CANCEL") <> "1" 							// --> 1 = Titulo Cancelado 
						If Empty(FWFldGet("VRK_CHASSI"))
							If FWFldGet("VRL_E1VALO")
								MsgAlert("O 'Tipo Venda' (VRJ_TIPVEN) esta cadastrado com um dos tipos ["+cTpVdNaoPe+"]  .e.  o campo 'Chassi' (VRK_CHASSI) nao esta preenchido !!!" + Chr(13)+Chr(10) + Chr(13)+Chr(10) + ;
										"Preencha o campo 'Chassi' para gravacao do Pedido de Venda.", "VEIA060CAOA_PE.prw")
								xRet := .F.
							EndIf
						EndIf
					EndIf
				EndIf
			EndIf

	// --> Incluso  CRISTIANO  14/12/2021   (*FINAL* ) ----------------------- //

		Case cIdPonto == "MODELCOMMITTTS"
			If VRJ->VRJ_FORPAG $ _cPgNF .AND. VRJ->VRJ_STATUS = 'F' .AND. SE1->E1_PARCELA <> "1" //Forcar a parcela 1 no titulo p/Atribuicao
				//SE1->(dbSetOrder(1))
				//If SE1->(dbSeek(xFilial("SE1") + '5  ' + cE1NUM  ))
					IF Empty(SE1->E1_PARCELA) .AND. SE1->(!EOF())
						RecLock("SE1",.F.)
							SE1->E1_PARCELA := "1"
						SE1->(MsUnlock())
					ENDIF
				//EndIf
			EndIf
			
			IF VRJ->VRJ_STATUS == 'F'
				fFinVei() 
			EndIf

			If FWIsInCallStack("VA0600273_TelaFaturarAtendimentos")
				fFinVeiZ7()
			EndIf

			//Luiz
			if cIdModel == "VEIA060" .AND. !EMPTY(VRJ->VRJ_DATCAN) .AND. VRJ->VRJ_DATCAN == M->VRJ_DATCAN
				//If MsgYesNo("Processando a exclusao do pedido de venda, deseja prosseguir?","Atencao")
				If !Empty(VRJ->VRJ_PEDCOM)
					Processa( {|| U_ZVEIF007(VRJ->VRJ_PEDCOM) }, 'Processando...', "Aguarde enquanto o pedido de venda e excluido")
				EndIf
				//EndIf
				//U_CMVAUT04(VRJ->VRJ_PEDIDO)
				//StartJob("U_CMVAUT04", GetEnvServer(), .F.,VRJ->VRJ_PEDIDO) -- 03/11/2025 - RETIRADO EVANDRO, SERA FEITO VIA QUERY DIRETO NO BANCO AUTOWARE
				//If VRJ->VRJ_XINTEG <> 'E'
				//	VRJ->VRJ_PEDCOM := " "
				//Endif

				MsgAlert("Pedido Cancelado","Atencao")
			endif

			_cDocRef  := ""

		EndCase
	EndIf  
	
	If (aParam <> Nil) .And. (aParam[2] <> "MODELVLDACTIVE") .And. (aParam[3] <> "VEIA060")

		LPARA := .T.

		If ((aParam[2] == "FORMPRE") .And. (aParam[3] == "MODEL_RESUMO") .And. (aParam[4] == 1) .And. ;
		   (aParam[5] == "SETVALUE") .And. (aParam[6] == "RESVALTOT"))

			oModel      := FWModelActive()
			oModelVRK   := oModel:GetModel("MODEL_VRK")
			oModelVRK:SetValue("VRK_XPECOM", VV2->&('VV2_XCOM'+StrZero(Val(VRJ_TIPVEN),1)) )
			oModelVRK:SetValue("VRK_XVLCOM", oModelVRK:GetValue("VRK_VALVDA") * VV2->&('VV2_XCOM'+StrZero(Val(VRJ_TIPVEN),1))/100)

		ElseIf ((aParam[2] == "FORMLINEPRE") .And. (aParam[3] == "MODEL_VRK") .And. (aParam[4] == 1) .And. ;
		       (aParam[5] == "SETVALUE") .And. (aParam[6] == "VRK_VALMOV"))

			oModel      := FWModelActive()
			oModelVRK   := oModel:GetModel("MODEL_VRK")
			oModelVRK:SetValue("VRK_XPECOM", VV2->&('VV2_XCOM'+StrZero(Val(VRJ_TIPVEN),1)) )
			oModelVRK:SetValue("VRK_XVLCOM", oModelVRK:GetValue("VRK_VALVDA") * VV2->&('VV2_XCOM'+StrZero(Val(VRJ_TIPVEN),1))/100)

		EndIf
	EndIf
	
Return xRet


/*/{Protheus.doc} VA060CR
@type  Function
@author indefinido
@since 06/12/2023
@version 1.00
@return array, lista de registros SE1
/*/
User Function VA060CR() 

	Local   oModelVRL  := PARAMIXB[1]
	Local   aSE1       := PARAMIXB[2]
	Local   cBcoAgCtSb := SuperGetMv("CAOASCBOL"  , , "237,2372,103476,001" )  // Banco Agencia Conta Subconta padrao para geracao automatica Boletos Veiculos
	Local   cFormaBol  := SuperGetMv("CAOAFRMBOL" , , "BOL,FBA,CTE,FIE,LEA" )  // Forma de pagamento (VRL) que geram boleto veiculo
	Local   cBanco     := "" 
	Local   cAgencia   := "" 
	Local   cConta     := "" 
	Local   cSubCt     := ""
	Local   nPos   	   := Nil
	Local   nX		   := 2
	Local   nSep1 , nSep2 , nSep3 := Nil
	Local   cNNumSDig  := ""
	Local   L     , D     , P     := 0

	Default cCar := ","

	// ConOut("VA060CR") 

	aAdd( aSE1 , {"E1_XCHSAP"  , _cDocRef, Nil} )
	aAdd( aSE1 , {"E1_DECRESC" , oModelVRL:GetValue("VRL_XDECRE") , Nil} ) 
	aAdd( aSE1 , {"E1_XPLACA"  , oModelVRL:GetValue("VRL_XPLACA") , Nil} )
	aAdd( aSE1 , {"E1_XFORMA"  , oModelVRL:GetValue("VRL_XFORMA") , Nil} )
	// Funcao para gravacao automatica de Boletos em Contas a Receber de Pedido Veiculos Montadora com as formas E1_XFORMA especificadas 
	nSep1    := At(cCar, cBcoAgCtSb)
	nSep2    := At(cCar, SubStr(cBcoAgCtSb,(nSep1+1),(Len(cBcoAgCtSb)-nSep1)))+nSep1
	nSep3    := RAt(cCar, cBcoAgCtSb)

	cBanco   := SubStr(cBcoAgCtSb,1,(nSep1-1)) 
	cAgencia := Padr(SubStr(cBcoAgCtSb, ((nSep1)+1), ((nSep2)-(nSep1)-1)),TamSx3("EE_AGENCIA")[1]) 
	cConta   := Padr(SubStr(cBcoAgCtSb, ((nSep2)+1), ((nSep3)-(nSep2)-1)),TamSx3("EE_CONTA")[1])  
	cSubCt   := Padr(RIGHT(cBcoAgCtSb, 3),TamSx3("EE_SUBCTA")[1]) 
	
	nPos := Len(aSE1)

	If (aSE1[nPos][nX] $ cFormaBol)	

		dbSelectArea("SEE")
		SEE->(dbSetOrder(1))
		SEE->(dbGoTop())

		If SEE->(dbSeek(xFilial("SEE")+cBanco+cAgencia+cConta+cSubCt))  
			
			cNUmBco := U_fGetNUmBco() //ESTA NO FONTE MULTIBOL.PRW
						
			cNNumSDig := SubStr(SEE->EE_CODCART,2,2)+StrZero(Val(cNUmBco),11) 
			
			L := Len(cNNumSDig) 						// REGRA DIGITO DO NOSSO NUMERO PARA 237 BRADESCO (MODULO11)
			D := 0
			P := 2
			While L > 0
				D := D + Val(SubStr(cNNumSDig, L, 1)) * P
				P := P + 1
				L := L - 1
				If P = 8
					P:= 2
				EndIf
			EndDo 
			If mod(D,11) = 0
				D := Str(0)
			Else
				D := Str(11 - (Mod(D,11)))
			EndIf 
			If D = Str(10)
				D := "P"
			EndIf 
			D := AllTrim(D)
		
			aAdd( aSE1 , {"E1_PORTADO" , cBanco   , NIL} )   						
			aAdd( aSE1 , {"E1_AGEDEP"  , cAgencia , NIL} )  						
			aAdd( aSE1 , {"E1_CONTA"   , cConta   , NIL} )
			aAdd( aSE1 , {"E1_NUMBCO"  , Substr(cNNumSDig,3,11) + D , NIL})	
	
		EndIf
		
	EndIf

Return aClone(aSE1)

/*/{Protheus.doc} VEIA060
Valida Campos de Chassi, Placa e Forma de Pagamento no Pedido de Venda de Veiculos
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/
User Function VA060ATE()

	Local cChamada      := PARAMIXB[1]
	Local oAuxModel     := PARAMIXB[2]
	Local aArrayIntegra := PARAMIXB[3]
	Local nPosaIte

	Do Case
	Case cChamada == "VS9"
		aAdd( aArrayIntegra , { "VS9_XDECRE" , oAuxModel:GetValue("VRL_XDECRE") , Nil } ) 
		aAdd( aArrayIntegra , { "VS9_XPLACA" , oAuxModel:GetValue("VRL_XPLACA") , Nil } )
		aAdd( aArrayIntegra , { "VS9_XFORMA" , oAuxModel:GetValue("VRL_XFORMA") , Nil } )

	Case cChamada == "VVA"
		nPosaIte := aScan(aArrayIntegra , { |x| x[1] == "VVA_CHASSI" })
		If nPosaIte == 0
			nPosaIte := aScan(aArrayIntegra , { |x| x[1] == "VVA_CODMAR" })
		EndIf		
		If nPosaIte > 0
			aAdd( aArrayIntegra , { Nil , Nil , Nil} ) 
			aIns(aArrayIntegra, nPosaIte)
			aArrayIntegra[nPosaIte] := {"VVA_XBASST" , oAuxModel:GetValue("VRK_XBASST") , Nil}

			++nPosaIte
			aAdd( aArrayIntegra , { Nil , Nil , Nil} ) 
			aIns(aArrayIntegra, nPosaIte)
			aArrayIntegra[nPosaIte] := {"VVA_XBASPI" , oAuxModel:GetValue("VRK_XBASPI") , Nil}

			++nPosaIte
			aAdd( aArrayIntegra , { Nil , Nil , Nil} ) 
			aIns(aArrayIntegra, nPosaIte)
			aArrayIntegra[nPosaIte] := {"VVA_XBASCO" , oAuxModel:GetValue("VRK_XBASCO") , Nil}

			++nPosaIte
			aAdd( aArrayIntegra , { Nil , Nil , Nil} ) 
			aIns(aArrayIntegra, nPosaIte)
			aArrayIntegra[nPosaIte] := {"VVA_XBASIP" , oAuxModel:GetValue("VRK_XBASIP") , Nil}
		Else
			aAdd( aArrayIntegra , { "VVA_XBASST" , oAuxModel:GetValue("VRK_XBASST") , NIL} ) 
			aAdd( aArrayIntegra , { "VVA_XBASPI" , oAuxModel:GetValue("VRK_XBASPI") , NIL} ) 
			aAdd( aArrayIntegra , { "VVA_XBASCO" , oAuxModel:GetValue("VRK_XBASCO") , NIL} ) 
			aAdd( aArrayIntegra , { "VVA_XBASIP" , oAuxModel:GetValue("VRK_XBASIP") , NIL} ) 
		EndIf
	EndCase

Return aArrayIntegra

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function VXI02CR()
// ======================================================================= //

Local aFIN040 := PARAMIXB[1]
Local aParcSE1 := PARAMIXB[2]
Local nPosE1_DECRESC

If aParcSE1[27] <> 0
	VS9->(dbGoTo(aParcSE1[27]))
	nPosE1_DECRESC := aScan(aFIN040, { |x| x[1] == "E1_DECRESC" })
	If nPosE1_DECRESC <> 0
		aFIN040[nPosE1_DECRESC,2] := VS9->VS9_XDECRE 
	Else
		aAdd( aFIN040 , { "E1_DECRESC" , VS9->VS9_XDECRE , Nil } )
	EndIf
	aAdd( aFIN040 , { "E1_XPLACA" , VS9->VS9_XPLACA , Nil } )
	aAdd( aFIN040 , { "E1_XFORMA" , VS9->VS9_XFORMA , Nil } )
	aAdd( aFIN040 , { "E1_XCHSAP" , _cDocRef, Nil } )
EndIf

Return aFIN040

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function BASSTCAOA()
// ======================================================================= //

	Local cVRKCODMAR := FWFldGet("VRK_CODMAR")
	Local cVRKMODVEI := FWFldGet("VRK_MODVEI")
	Local cVRKSEGMOD := FWFldGet("VRK_SEGMOD")
	Local cVRKFABMOD := FWFldGet("VRK_FABMOD")
	Local nBaseST    := 0
	Local cGrupo     := GetMV("MV_XVEI014",,"000003") 	// Venda de caminhao HD80, base icms st deve estar zerada
	Local cMarca     := GetMV("MV_XVEI015",,"HYU") 		// Venda de caminhao HD80, base icms st deve estar zerada
	Local cQuery     := ""

	//ConOut( " ")
	//ConOut( " BASSTCAOA ")
	//ConOut( "             Chamada    - " + ReadVar() )
	//ConOut( "             VRK_CODMAR - " + cVRKCODMAR )
	//ConOut( "             VRK_MODVEI - " + cVRKMODVEI )
	//ConOut( "             VRK_SEGMOD - " + cVRKSEGMOD )
	//ConOut( "             VRK_FABMOD - " + cVRKFABMOD )
	//ConOut( " ")
	//ConOut( "             VRJ_TIPVEN - " + FWFldGet("VRJ_TIPVEN") )
	//ConOut( "             VRK_VALTAB - " + cValToChar(FWFldGet("VRK_VALTAB")) )
	//ConOut( "             VRK_VALPRE - " + cValToChar(FWFldGet("VRK_VALPRE")) )

	If (Alltrim(FWFldGet("VRK_CODMAR")) $ Alltrim(cMarca) .And. Alltrim(FWFldGet("VRK_GRUMOD")) $ Alltrim(cGrupo))
		Return nBaseST
	EndIf 

	If     FWFldGet("VRJ_TIPVEN") $ "02/03/04/06"
		nBaseST := FWFldGet("VRK_VALPRE")
		If nBaseST == 0
			nBaseST := FWFldGet("VRK_VALTAB")
		EndIf
		If FWFldGet("VRJ_TIPVEN") $ "05/06" 			/// ALTERADO
			nBaseST := 0
		EndIf
	ElseIf FWFldGet("VRJ_TIPVEN") $ "01"
		cQuery := ;
				" SELECT   VVP.VVP_BASEST "                              + ; 
				" FROM     " + RetSqlName("VVP") + " VVP "               + ; 
				" WHERE    VVP.VVP_FILIAL  = '" + xFilial("VVP")  + "'"  + ;
				"   AND    VVP.VVP_CODMAR  = '" + cVRKCODMAR      + "' " + ;
				"   AND    VVP.VVP_MODVEI  = '" + cVRKMODVEI      + "' " + ;
				"   AND    VVP.VVP_SEGMOD  = '" + cVRKSEGMOD      + "' " + ;
				"   AND    VVP.VVP_FABMOD  = '" + cVRKFABMOD      + "' " + ;
				"   AND    VVP.VVP_DATPRC <= '" + dtos(dDataBase) + "'"  + ;
				"   AND    VVP.D_E_L_E_T_=' ' " +;
				" ORDER BY VVP.VVP_DATPRC DESC"
		nBaseST := FM_SQL(cQuery)
	EndIf

		//MsgAlert("Teste para verificar vase do ICMS " + crlf + crlf + ;
		//	"Base ST: " + cValToChar(nBaseST) + crlf + ;
		//	"Valor de Tabela: " + cValToChar(nValTab) )
		//
		//MaFisRef("IT_VALMERC" ,"VA060", nValTab )
		//ConOut( " ")
		//ConOut( "             VRK_XBASST - " + cValToChar(nBaseST))
		//ConOut( "             VRK_VALPRE - " + cValToChar(FWFldGet("VRK_VALPRE")))
		//ConOut( " ")

Return nBaseST


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function INIVALPRE()
// ======================================================================= //

//Local nValMerc := MaFisRet(,"IT_VALMERC")
//ConOut(" ")
//ConOut(" INIVALPRE - Inicializando valor pretendido")
//ConOut("                  Chamada                      - " + ReadVar() )
//ConOut("                  Valor de Tabela - VRK_VALTAB - " + cValToChar(FWFldGet("VRK_VALTAB")))
//ConOut("                  Base do ICMS ST - VRK_XBASST - " + cValToChar(FWFldGet("VRK_XBASST")))
//ConOut(" ")
//ConOut("             Ajustando Fiscal ")
//ConOut("                  -> Recalculando fiscal para buscar base de ICMS ST")
//MaFisRef("IT_VALMERC","VA060", 0 )
MaFisRecal("" , FWFldGet("ITEMFISCAL")) 
//ConOut("          -> Voltando valor de mercadoria")
//MaFisRef("IT_VALMERC","VA060",nValMerc )
//ConOut(" ")

Return FWFldGet("VRK_VALTAB")

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function VA060FIN() 
// ======================================================================= //

Local aParam     := PARAMIXB
Local cE1PREFIXO
Local cE1NUM
Local cE1PARCELA
Local cE1TIPO
Local cE1NATUREZ
Local cE1CLIENTE
Local cE1LOJA
Local lRet060F   := .T. 			// --> Incluso  CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a variavel retorno. 
//cE1PARCELA := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_PARCELA"}) , 2 ]
//Alert(cE1PARCELA +STR(aParam[1]))
If aParam[1] <> 5 //!(aParam[1] == 2 .or. aParam[1] == 3 .or.aParam[1] == 5)  //2,3,5					// --> Cancelamento PV 
 //	Return .T. 						// --> Retirado CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a variavel retorno. 
	Return lRet060F 				// --> Incluso  CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a variavel retorno. 
EndIf

cE1PREFIXO := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_PREFIXO"}) , 2 ]
cE1NUM     := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_NUM"    }) , 2 ]
cE1PARCELA := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_PARCELA"}) , 2 ]
cE1TIPO    := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_TIPO"   }) , 2 ]
cE1NATUREZ := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_NATUREZ"}) , 2 ]
cE1CLIENTE := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_CLIENTE"}) , 2 ]
cE1LOJA    := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_LOJA"   }) , 2 ]

SE1->(dbSetOrder(2))
If SE1->(dbSeek(xFilial("SE1") + cE1CLIENTE + cE1LOJA + cE1PREFIXO + cE1NUM + cE1PARCELA + cE1TIPO ))
	if aParam[1] == 5
		RecLock("SE1",.F.) 
			SE1->E1_BAIXA   := dDataBase
			SE1->E1_SALDO   := 0
			SE1->E1_MOVIMEN := dDataBase
			SE1->E1_STATUS  := "B"
			SE1->E1_HIST    := "CANCELADO"
		MsUnLock()
		U_ZFATF014(SE1->E1_CLIENTE, "", "")
	EndIf
	// Envia titulo ao SAP, como se fosse uma exclusao do titulo	
	// isso se faz necessario, pois esta alteracao tem o efeito de uma exclusao no titulo, mas como o titulo nao serah
	// efetivamentte excluido, eh forcado um envio ao SAP simulando uma exclusao do titulo.
	U_CMVSAP16(aParam[1]) 
EndIf

MsgInfo("VA060FIN - Abortando integracao de exclusao de titulo financeiro" )
	
Return .F. 



/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/


// ======================================================================= //
User Function VA06001_Chaint(cChaInt) 
// ======================================================================= //

Local cChassi := "" 

If Empty(cChaInt) 
	Return .T. 
EndIf 

cSQL := " SELECT VV1_CHASSI "                                 + ;
        " FROM   " + RetSQLName("VV1") + " VV1 "              + ;
		" WHERE  VV1.VV1_FILIAL = '" + FWxFilial("VV1") + "'" + ;
        "   AND  VV1.VV1_CHAINT = '" + cChaInt + "'"          + ;
        "   AND  VV1.D_E_L_E_T_ = ' ' "
cChassi := FM_SQL(cSQL) 
If Empty(cChassi) 
	FMX_HELP( "CAOAERR04" , "Chassi nao encontrado." + CRLF + RetTitle("VV1_CHAINT") + ": " + cChaInt ) 
	Return .F. 
EndIf 
If ! U_VA060SBF(cChassi) 
	FMX_HELP( "SaldoChassi" , "Veiculo sem saldo no estoque por endereco/numero de serie." , "Verifique se o chassi esta com saldo na tabela de Saldos por Endereco(SBF)." )
	Return .F. 
EndIf 

Return .T. 


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function VA06002_Chassi(cChassi)
// ======================================================================= //

If ! U_VA060SBF(cChassi)
	FMX_HELP( "SaldoChassi" , "Veiculo sem saldo no estoque por endereco/numero de serie." , "Verifique se o chassi esta com saldo na tabela de Saldos por Endereco(SBF)." ) 
	Return .F.
EndIf

Return .T.


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// ======================================================================= //
User Function VA060SBF(cChassi)
// ======================================================================= //

Local cSQL

	cSQL := " SELECT COUNT(*) "                                   + ;
			" FROM   " + RetSQLName("SBF") + " SBF "              + ;
			" WHERE  SBF.BF_FILIAL  = '" + FWxFilial("SBF") + "'" + ;
			"   AND  SBF.BF_NUMSERI = '" + cChassi + "'"          + ; 
			"   AND  SBF.BF_QUANT   > 0"                          + ;
			"   AND  SBF.D_E_L_E_T_ = ' ' "
	If FM_SQL(cSQL) <= 0
		Return .F.
	else
		U_VA060EMP(cChassi) //Libera o Empenho que o chassi possa ter
	EndIf

Return .T.


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/
// ======================================================================= //
User Function VA060ZF()
// ======================================================================= //

Local oModel      := FWModelActive()

Local oModelVRJ   := oModel:GetModel("MODEL_VRJ")
Local oModelVRK   := oModel:GetModel("MODEL_VRK")

Local oModelRes   := oModel:GetModel("MODEL_RESUMO")

Local nLinha
Local nTotLinha   := oModelVRK:Length()
Local nLinhaAtual := oModelVRK:GetLine()
Local aAtuResumo  := {}

CursorWait()

MaFisEnd()

VA0600023_IniFiscal(oModelVRJ:GetValue("VRJ_CODCLI"), oModelVRJ:GetValue("VRJ_LOJA"))

For nLinha := 1 to oModelRes:Length()
	oModelRes:SetValue("RESQTDEVEND", 0)
	oModelRes:SetValue("RESQTDEVINC", 0)
	oModelRes:SetValue("RESVALTOT", 0)
Next nLinha

For nLinha := 1 To nTotLinha
	oModelVRK:GoLine(nLinha)
	If oModelVRK:isDeleted()
		Loop
	EndIf

	VA0600073_FiscalAdProduto(;
	                          nLinha,;
	                          oModelVRK:GetValue("VRK_VALTAB"),;
	                          oModelVRK:GetValue("VRK_CODTES"),;
	                          oModelVRK:GetValue("B1COD")     ,;
	                          (nLinha == nTotLinha)           ,;
	                          oModelVRK:GetValue("VRK_VALMOV") )

	VA0600143_FiscalAtuCampoLinhaAtual()

	aAtuResumo := {}
	aAdd(aAtuResumo , { "RESQTDEVEND" , 1 })
	aAdd(aAtuResumo , { "RESVALTOT" , oModelVRK:GetValue("VRK_VALVDA") })
	If ! Empty( oModelVRK:GetValue("VRK_CHAINT") )
		aAdd(aAtuResumo, { "RESQTDEVINC" , 1 })
	EndIf

	VA0600253_AtualizaResumo(oModelRes,{oModelVRK:GetValue("VV2RECNO"), oModelVRK:GetValue("VRK_FABMOD")}, aAtuResumo)
Next nLinha

VA0600033_FiscalAtualizaCabecalho()

oModelVRK:GoLine(nLinhaAtual)

CursorArrow()

MsgInfo("Ambiente fiscal reprocessado.")

Return


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/


// --> Incluso  CRISTIANO  14/12/2021   (*INICIO*) ----------------------- //
// ======================================================================= //
User Function CAWHEVLR() 
// ======================================================================= //
/* Funcao para nao permitir a ALTERACAO dos dados do titulo, preenchidos 
   em "Negociacao para o Veiculo selecionado" (grid com tabela VRL). 
   Esta mensagem/regra impeditiva so sera considerada para os pedidos com 
   o campo "Tipo Venda" (VRJ_TIPVEN) contido no conteudo do NOVO parametro 
   denominado "MV_ZTPVDCH". 
   O conteudo deste parametro, a principio, esta cadastrado com "03/05/" 
   Devera ser inclusa como "U_CAWHEVLR()" no Modo Edicao (X3_WHEN) dos 
   seguintes campos da tabela tabela "VRL" - Financeiro - Montadora:
       VRL_E1PREF , VRL_E1NUM  , VRL_E1PARC , VRL_E1TIPO , VRL_E1NATU , 
       VRL_E1CLIE , VRL_E1LOJA , VRL_E1DTEM , VRL_E1DTVE , VRL_E1DTVR , 
       VRL_E1VALO , VRL_E1NBCO , VRL_GERTIT , VRL_XDECRE , VRL_XPLACA , 
       VRL_XFORPA , VRL_XFORMA , VRL_CENCUS , VRL_CONTA  , VRL_ITEMCT , 
       VRL_CLVL  
// ======================================================================= */

Local lRetY      := .T. 
Local aAreaY     := GetArea() 

Local cVRLE1PREF := "" 
Local cVRLE1NUM_ := "" 
Local cVRLE1PARC := ""
Local nVRLE1VALO := 0 

Local cTpVdNaoPe := SuperGetMV( "MV_ZTPVDCH" , .F. , "03/05/" ) 			// --> Define Tipos de Vendas com obrigatoriedade de CHASSI para gerar financeiro.

cTpVdNaoPe := AllTrim(cTpVdNaoPe) 

If ALTERA 
	If VRJ->VRJ_TIPVEN $ cTpVdNaoPe 										// --> MV_ZTPVDCH - "03/05/" 
		If VRL->( !Eof() )  .And.  ( VRL->VRL_PEDIDO == VRJ->VRJ_PEDIDO )	// --> Existe e esta posicionado no registro da tabela "VRL" 
			cVRLE1PREF := VRL->VRL_E1PREF 
			cVRLE1NUM_ := VRL->VRL_E1NUM 
			cVRLE1PARC := VRL->VRL_E1PARC
			nVRLE1VALO := VRL->VRL_E1VALO 
			If !Empty(cVRLE1PREF)  .Or.  !Empty(cVRLE1NUM_)  .Or.  !Empty(cVRLE1PARC)  .Or.  nVRLE1VALO <> 0 
				MsgAlert("Nao e permitida a alteracao dos dados financeiros para este tipo de venda !" , "Especifico") 
				lRetY := .F. 
			EndIf 
		Else 																// --> Caso nao esteja posicionado na "VRL"... posiciona para certificar se existe.
			dbSelectArea("VRL") 											// --> Tabela...: "VRL" - Financeiro - Montadora. 
			VRL->(dbSetOrder(2)) 											// --> Indice 02: VRL_FILIAL + VRL_PEDIDO + VRL_ITEPED 
			VRL->(dbSeek(VRJ->VRJ_FILIAL + VRJ->VRJ_PEDIDO)) 
			If VRL->( Eof() )  .Or.  ( VRL->VRL_PEDIDO <> VRJ->VRJ_PEDIDO )
				// --> Realmente nao existe registro gravado na base. Entao permite a digitacao dos campos.  
				lRetY := .T. 
			EndIf 
		EndIf 
	EndIf 
EndIf 

RestArea(aAreaY) 

Return lRetY 


/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/

// --> Incluso  CRISTIANO  14/12/2021   (*FINAL* ) ----------------------- //


// --> Incluso  Reinaldo  03/03/2022   (*INICIO*) ----------------------- //
//Funcao criada para Liberar os empenhos que possa tem na SBF.
//Para Prevenir erro na liberacao de Estoque e trave a Tabla SF2
// ======================================================================= //
User Function VA060EMP(cChassi)
// ======================================================================= //
Local cSQL
Local cSQLALIAS := "BFEMP"

	cSQL := " SELECT SBF.BF_EMPENHO, SBF.R_E_C_N_O_ BFREC "               + ;
			" FROM   " + RetSQLName("SBF") + " SBF "              + ;
			" WHERE  SBF.BF_FILIAL  = '" + FWxFilial("SBF") + "'" + ;
			"   AND  SBF.BF_NUMSERI = '" + cChassi + "'"          + ; 
			"   AND  SBF.BF_QUANT   > 0"                          + ;
			"   AND  SBF.D_E_L_E_T_ = ' ' "

	dbUseArea( .T., "TOPCONN", TcGenQry( ,, cSQL ), cSQLAlias, .F., .T. )
	DbSelectArea(cSQLALIAS)
	(cSQLALIAS)->(Dbgotop())

	DbSelectArea("SBF")
	SBF->(DbGotop())

	While (cSQLALIAS)->(!Eof())
		
		if (cSQLALIAS)->BF_EMPENHO <> 0

			SBF->(DbGoto((cSQLALIAS)->BFREC))
			RecLock('SBF',.F.)
				SBF->BF_EMPENHO := 0
			SBF->(MsUnlock())

		EndIf
		(cSQLALIAS)->(DbSkip())

	EndDo

	(cSQLAlias)->(dbCloseArea())

Return .T.
/*

Preenche o campo E1_XFORMA e reordena as Parcelas nas Tabelas SE1, VS9 e VRL

*/

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluido cinco campos de comissao de vendas 
*/
Static Function fFinVei()
	Local aArea      := GetArea()	
	Local aAreaSe1   := SE1->(GetArea())
	Local aAreaVRL   := VRL->(GetArea())
	Local aAreaVS9   := VS9->(GetArea())
	Local aAreaVV0   := VV0->(GetArea())
	Local aAreaSF2   := SF2->(GetArea())
	Local cQuery     := ""
	Local _cTmpAlias := GetNextAlias()
	local aKeySe1	 := {}
	Local _cParcela  := "Z0"
	Local x 		 := 1
	//Local nI         := 0
	Local cChaveZ7   := ""

	cQuery += CRLF + " select "
	cQuery += CRLF + "     SE1.E1_XFORMA, "
	cQuery += CRLF + "     VRL.VRL_XFORMA, "
	cQuery += CRLF + "	   VRL.VRL_XDECRE, "
	cQuery += CRLF + "	   VRL.VRL_XPLACA, "
	cQuery += CRLF + "	   VRL.VRL_PEDIDO, "
	cQuery += CRLF + "	   VRL.VRL_ITEPED, "
	cQuery += CRLF + "     SF2.F2_COND, "
	cQuery += CRLF + "     VS9.VS9_PARCEL, "
	cQuery += CRLF + "     SE1.E1_PARCELA, "
	cQuery += CRLF + "     VS9.VS9_SEQUEN, "
	cQuery += CRLF + "     SE1.R_E_C_N_O_ AS E1RECNO,  "
	cQuery += CRLF + "     VRL.R_E_C_N_O_ AS VRLRECNO, "
	cQuery += CRLF + "     VS9.R_E_C_N_O_ AS VS9RECNO, "
	cQuery += CRLF + "     SE1.E1_VALOR , "
	cQuery += CRLF + "     VRL.VRL_E1VALO, "
	cQuery += CRLF + "     SE1.E1_NUM, "
	cQuery += CRLF + "     VRL.VRL_E1PREF, "
	cQuery += CRLF + "     VRL.VRL_E1NUM, "
	cQuery += CRLF + "     VRL.VRL_E1PARC, "
	cQuery += CRLF + "     VRL.VRL_E1TIPO, "
	cQuery += CRLF + "     SE1.E1_EMISSAO, "
	cQuery += CRLF + "     VRL.VRL_E1DTVE,  "
	cQuery += CRLF + " 	   NVL((Select E4_XFORMA FROM " + RetSqlName("SE4") + " SE4 WHERE SE4.E4_FILIAL = '" + xFilial("SE4") + "' AND SE4.E4_CODIGO = SF2.F2_COND AND SE4.D_E_L_E_T_ = ' '),' ') AS E4_XFORMA "
	cQuery += CRLF + "     , SF2.F2_DOC||SF2.F2_SERIE||SF2.F2_CLIENTE||SF2.F2_LOJA||SF2.F2_FORMUL||SF2.F2_TIPO CHAVEZ7 "
	cQuery += CRLF + "     , SF2.R_E_C_N_O_ AS SF2RECNO "
	cQuery += CRLF + " from " + RetSqlName("VRL") + " VRL "

	cQuery += CRLF + " INNER  JOIN " + RetSqlName("VRK") + " VRK "
	cQuery += CRLF + "     ON  VRK.VRK_PEDIDO = VRL.VRL_PEDIDO "
	cQuery += CRLF + "     AND VRK.VRK_FILIAL = '" + xFilial("VRK") + "' " //VRL.VRL_FILIAL 
	cQuery += CRLF + "     AND VRK.VRK_ITEPED = VRL.VRL_ITEPED "
	cQuery += CRLF + "     AND VRK.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + " INNER JOIN " + RetSqlName("VV0") + " VV0 "
	cQuery += CRLF + "     ON  VV0.VV0_FILIAL = '" + xFilial("VV0") + "' "
	cQuery += CRLF + "	   AND VV0.VV0_NUMTRA = VRK.VRK_NUMTRA "
	cQuery += CRLF + "     AND VV0.VV0_CODCLI = VRL.VRL_E1CLIE "
	cQuery += CRLF + "     AND VV0.VV0_LOJA   = VRL.VRL_E1LOJA "
	cQuery += CRLF + "     AND VV0.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + " INNER JOIN  " + RetSqlName("SD2") + " SD2 "
	cQuery += CRLF + "     ON  SD2.D2_FILIAL  = '" + xFilial("SD2") + "' "
	cQuery += CRLF + "     AND SD2.D2_CLIENTE = VRL.VRL_E1CLIE "
	cQuery += CRLF + "     AND SD2.D2_LOJA    = VRL.VRL_E1LOJA "
	cQuery += CRLF + "     AND SD2.D2_DOC     = VV0.VV0_NUMNFI "
	cQuery += CRLF + "     AND SD2.D2_SERIE   = VV0.VV0_SERNFI "
	cQuery += CRLF + "     AND SD2.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + " INNER JOIN " + RetSqlName("SF2") + " SF2 "
	cQuery += CRLF + "     ON  SF2.F2_FILIAL  = SD2.D2_FILIAL "
	cQuery += CRLF + "     AND SF2.F2_DOC     = SD2.D2_DOC "
	cQuery += CRLF + "     AND SF2.F2_SERIE   = SD2.D2_SERIE "
	cQuery += CRLF + "     AND SF2.F2_CLIENTE = SD2.D2_CLIENTE "
	cQuery += CRLF + "     AND SF2.F2_LOJA    = SD2.D2_LOJA "
	cQuery += CRLF + "     AND SF2.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + " INNER JOIN " + RetSqlName("SE1") + " SE1 "
	cQuery += CRLF + "     ON  SE1.E1_FILIAL = '" + xFilial("SE1") + "' "
	cQuery += CRLF + "     AND SE1.E1_PREFIXO = SD2.D2_SERIE "
	cQuery += CRLF + "     AND SE1.E1_NUM     = SD2.D2_DOC "
	cQuery += CRLF + "     AND SE1.E1_CLIENTE = SD2.D2_CLIENTE "
	cQuery += CRLF + "     AND SE1.E1_LOJA    = SD2.D2_LOJA "
	//cQuery += CRLF + "     AND SE1.E1_VALOR   = VRL.VRL_E1VALO "
	//cQuery += CRLF + "     AND SE1.E1_PARCELA = VRL.VRL_E1PARC
	//cQuery += CRLF + "     AND SE1.E1_XFORMA  = ' ' "
	cQuery += CRLF + "     AND SE1.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + "	INNER JOIN " + RetSqlName("VS9") + " VS9  "
	cQuery += CRLF + "	    ON  VS9.VS9_FILIAL = '" + xFilial("VS9")  + "' "
	cQuery += CRLF + "	    AND VS9.VS9_NUMIDE = VRK.VRK_NUMTRA "
	cQuery += CRLF + "	    AND VS9.VS9_SEQUEN = VRL.VRL_E1PARC "
	cQuery += CRLF + "	    AND VS9.VS9_PARCEL = SE1.E1_PARCELA "
	cQuery += CRLF + "	    AND VS9.D_E_L_E_T_ = ' ' "

	cQuery += CRLF + " where  
	cQuery += CRLF + "         VRL.VRL_FILIAL = '" + xFilial("VRL")  + "' "
	cQuery += CRLF + "	   AND VRL.VRL_E1CLIE = '" + VRJ->VRJ_CODCLI + "' "
	cQuery += CRLF + "     AND VRL.VRL_E1LOJA = '" + VRJ->VRJ_LOJA   + "' "
	cQuery += CRLF + "     AND VRL.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "     and VRL.VRL_CANCEL = '0' "
	cQuery += CRLF + "     AND VRL.VRL_PEDIDO = '" + VRJ->VRJ_PEDIDO + "' "
	cQuery += CRLF + " ORDER BY VRL.VRL_E1PARC "

	If Select(_cTmpAlias) > 0 ;	(_cTmpAlias)->(DbCloseArea()) ; EndIf

	//MemoWrite("LAFEL_LOG_VEI_QRY.TXT", cQuery)

	dbUseArea( .T., "TOPCONN", TcGenQry( ,, cQuery ), _cTmpAlias , .F., .T. )

	DbSelectArea("SE1")
	DbSelectArea("VRL")
	DbSelectArea("VS9")
	DBSelectArea("VV0")
	DBSelectArea("SF2")
	SE1->(dbSetOrder(1))
	VV0->(dbSetOrder(1)) //	VV0_FILIAL+VV0_NUMNFI+VV0_SERNFI
	SF2->(DBSetOrder(1))

	Begin Transaction

		nRecSF2 := 0	

		If (_cTmpAlias)->(!EOF())
			While (_cTmpAlias)->(!EOF())
				
				SE1->(DbGoTo((_cTmpAlias)->E1RECNO))

				cChave := SE1->E1_NUM + SE1->E1_PREFIXO + SE1->E1_CLIENTE + SE1->E1_LOJA		
				
				AADD(aKeySe1,{(_cTmpAlias)->VRL_E1PREF, (_cTmpAlias)->VRL_E1NUM, (_cTmpAlias)->VRL_E1PARC, (_cTmpAlias)->VRL_E1TIPO,(_cTmpAlias)->VS9_PARCEL,(_cTmpAlias)->E1RECNO,(_cTmpAlias)->VS9RECNO})
				RecLock('SE1',.f.)

					SE1->E1_XCHSAP := (_cTmpAlias)->VRL_PEDIDO + (_cTmpAlias)->VRL_ITEPED
					
					if EMPTY(SE1->E1_XFORMA) .OR. !Empty((_cTmpAlias)->VRL_XPLACA) .OR. (_cTmpAlias)->VRL_XDECRE > 0
						//Ajusto a Forma de Recebimento dos Titulos criados pelo Faturamento
							SE1->E1_XFORMA  := IIF(!EMPTY((_cTmpAlias)->E4_XFORMA) ,(_cTmpAlias)->E4_XFORMA,(_cTmpAlias)->VRL_XFORMA)
							SE1->E1_DECRESC := (_cTmpAlias)->VRL_XDECRE
							SE1->E1_XPLACA  := (_cTmpAlias)->VRL_XPLACA
					Endif

				SE1->(MsUnlock())

				x := Len(aKeySe1)
				if (_cTmpAlias)->E1RECNO <> 0 //SE1->(DbSeek(xFilial('SE1')+aKeySe1[x,1]+aKeySe1[x,2]+aKeySe1[x,3]+aKeySe1[x,4]))
					//Altera as Parcelas da Negociacao do Financeiro temporariamente para evitar Chave Duplicada
					
					_cParcela    := SOMA1(_cParcela)  //Para evitar chave duplicada, altero para Z1,Z2,Z3,...
					RecLock('SE1',.F.)
						SE1->E1_PARCELA := _cParcela
					SE1->(MsUnlock())

				EndIf

				If Empty(cChaveZ7)
					cChaveZ7 := (_cTmpAlias)->CHAVEZ7
				EndIf

				nRecSF2 := (_cTmpAlias)->SF2RECNO
				
				(_cTmpAlias)->(DbSkip())
			EndDo
			SE1->(DbCommit())

			For x:= 1 To Len(aKeySe1)

				if aKeySe1[x,6] > 0
					SE1->(DbGoTo(aKeySe1[x,6]))
					
					//Agora confirmo a nova sequencia das Parcela da Negociacao
					RecLock('SE1',.f.)
						SE1->E1_PARCELA := aKeySe1[x,3] 
					SE1->(MsUnlock())

					VS9->(DbGoTo(aKeySe1[x,7]))
					//Agora confirmo a nova sequencia das Parcela da Negociacao
					RecLock('VS9',.f.)
						VS9->VS9_PARCEL := aKeySe1[x,3] 
					VS9->(MsUnlock())

				EndIf

			Next x
		EndIf
	End Transaction	

	RestArea(aAreaVS9)
	RestArea(aAreaVRL)
	RestArea(aAreaSe1)
	RestArea(aAreaVV0)
	RestArea(aAreaSF2)
	RestArea(aArea)

Return

/*/{Protheus.doc} fFinVeiZ7
Gera a chave Z7 para o envio do titulo ao SAP, caso o mesmo tenha sido enviado com a chave errada.
@type function
@version 1.00
@author Luiz Alves Felizardo
@since 11/17/2026
/*/
Static Function fFinVeiZ7()

	Local aArea      := GetArea()      as array
	Local aChaveZ7   := {}             as array
	Local cQuery     := ""             as character
	Local cChaveZ7   := ""             as character
	Local cAliTRB    := ""             as character
	Local _cTmpAlias := GetNextAlias() as character
	Local lEnvSAP    := .T.            as logical   
   	Local lEnvProc   := .F.            as logical
	Local nRecSF2    := 0              as numeric
	Local nI         := 0              as numeric

	cQuery := CRLF + " SELECT DISTINCT "
	cQuery += CRLF + "     SF2.R_E_C_N_O_ AS SF2RECNO "
	cQuery += CRLF + " FROM " + RetSqlName("VRJ") + " VRJ "
	cQuery += CRLF + "     INNER  JOIN " + RetSqlName("VRK") + " VRK "
	cQuery += CRLF + "     ON  VRK.VRK_PEDIDO = VRJ.VRJ_PEDIDO "
	cQuery += CRLF + "     AND VRK.VRK_FILIAL = VRJ.VRJ_FILIAL " //VRL.VRL_FILIAL 
	cQuery += CRLF + "     AND VRK.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "        INNER JOIN " + RetSqlName("VV0") + " VV0 "
	cQuery += CRLF + "        ON  VV0.VV0_FILIAL = VRK.VRK_FILIAL "
	cQuery += CRLF + "	      AND VV0.VV0_NUMTRA = VRK.VRK_NUMTRA "
	cQuery += CRLF + "        AND VV0.VV0_CODCLI = VRJ.VRJ_CODCLI "
	cQuery += CRLF + "        AND VV0.VV0_LOJA   = VRJ.VRJ_LOJA "
	cQuery += CRLF + "        AND VV0.D_E_L_E_T_ = ' ' "
	cQuery += CRLF + "        INNER JOIN  " + RetSqlName("SD2") + " SD2 "
	cQuery += CRLF + "           ON  SD2.D2_FILIAL  = VV0.VV0_FILIAL "
	cQuery += CRLF + "           AND SD2.D2_CLIENTE = VV0.VV0_CODCLI "
	cQuery += CRLF + "           AND SD2.D2_LOJA    = VV0.VV0_LOJA "
	cQuery += CRLF + "           AND SD2.D2_DOC     = VV0.VV0_NUMNFI "
	cQuery += CRLF + "           AND SD2.D2_SERIE   = VV0.VV0_SERNFI "
	cQuery += CRLF + "           AND SD2.D_E_L_E_T_ = ' ' "		
	cQuery += CRLF + "           INNER JOIN " + RetSqlName("SF2") + " SF2 "
	cQuery += CRLF + "              ON  SF2.F2_FILIAL  = SD2.D2_FILIAL "
	cQuery += CRLF + "              AND SF2.F2_DOC     = SD2.D2_DOC "
	cQuery += CRLF + "              AND SF2.F2_SERIE   = SD2.D2_SERIE "
	cQuery += CRLF + "              AND SF2.F2_CLIENTE = SD2.D2_CLIENTE "
	cQuery += CRLF + "              AND SF2.F2_LOJA    = SD2.D2_LOJA "
	cQuery += CRLF + "              AND SF2.D_E_L_E_T_ = ' ' "		
	cQuery += CRLF + " WHERE  
	cQuery += CRLF + "         VRJ.VRJ_FILIAL = '" + FWxFilial("VRJ")  + "' "
	cQuery += CRLF + "     AND VRJ.VRJ_PEDIDO = '" + VRJ->VRJ_PEDIDO + "' "
	cQuery += CRLF + "	   AND VRJ.VRJ_CODCLI = '" + VRJ->VRJ_CODCLI + "' "
	cQuery += CRLF + "     AND VRJ.VRJ_LOJA   = '" + VRJ->VRJ_LOJA   + "' "
	cQuery += CRLF + "     AND VRJ.VRJ_STATUS = 'F' "
	cQuery += CRLF + "     AND VRJ.D_E_L_E_T_ = ' ' "
	
	cQuery := ChangeQuery( cQuery )

	If Select(_cTmpAlias) > 0
		(_cTmpAlias)->(DbCloseArea())
	EndIf

	MPSysOpenQuery( cQuery, _cTmpAlias)
	DbSelectArea(_cTmpAlias)

	aChaveZ7 := {}

	While (_cTmpAlias)->(!Eof())
		SF2->(DbGoTo((_cTmpAlias)->SF2RECNO))

		cChaveZ7 := SF2->F2_DOC + SF2->F2_SERIE + SF2->F2_CLIENTE + SF2->F2_LOJA + SF2->F2_FORMUL + SF2->F2_TIPO
		nRecSF2  := SF2->(RecNo())

		aAdd(aChaveZ7, {cChaveZ7, nRecSF2})

		(_cTmpAlias)->(DbSkip())
	End

	For nI := 1 To Len(aChaveZ7)
		cAliTRB  := GetNextAlias()
		cChaveZ7 := aChaveZ7[nI, 1]

		BeginSQL Alias cAliTRB
			SELECT
				  SZ7.Z7_FILIAL
				, SZ7.R_E_C_N_O_ AS Z7RECNO
			FROM
				%Table:SZ7% SZ7
			WHERE
				    SZ7.Z7_FILIAL  = %xFilial:SZ7%
				AND SZ7.Z7_XCHAVE  = %exp:aChaveZ7[nI, 1]%
				AND SZ7.Z7_XTABELA = 'SF2'
				AND SZ7.Z7_XINDICE = '1'
				AND SZ7.%notDel%
		EndSQL

		lEnvSAP  := .T.
		lEnvProc := .F.

		DBSelectArea(cAliTRB)

		If (cAliTRB)->(!Eof())
			SZ7->(DbGoTo((cAliTRB)->Z7RECNO))
			If !Empty(SZ7->Z7_XXML) .OR. SZ7->Z7_XSTATUS != "P"
				lEnvSAP  := .F.
				lEnvProc := SZ7->Z7_XSTATUS = "P"
			EndIf
		EndIf

		(cAliTRB)->(DbCloseArea())

		If lEnvSAP
			DBSelectArea("SF2")
			SF2->(DbGoTo(aChaveZ7[nI, 2]))

			If lEnvProc
				U_ZF11GENSAP(xFilial("SZ7"),;   //Filial
							"SF2"	       ,;	//Tabela
							"1"		       ,;	//Indice Utilizado
							cChaveZ7	   ,;	//Chave
							3			   ,;	//Operação Protheus 1=Inclusao/2=Alteração/3=exclusao
							2				)	//Operação SAP 1=Inclusao;2=cancelamento
			EndIf

			U_ZF11GENSAP(xFilial("SZ7"),;   //Filial
						"SF2"	       ,;	//Tabela
						"1"		       ,;	//Indice Utilizado
						cChaveZ7	   ,;	//Chave
						1			   ,;	//Operação Protheus 1=Inclusao/2=Alteração/3=exclusao
						1				)	//Operação SAP 1=Inclusao;2=cancelamento
		EndIf
	Next

	RestArea(aArea)
Return
