#Include "totvs.ch"
#Include 'Protheus.ch'
#Include 'Topconn.ch'

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Incluído cinco campos de comissão de vendas 
@history    25/11/2026 - Wanderley M Silva - Chamado 001000: VA060FIN avisa o banco (instrucao 12 + Z20 7 ou retirada do bordero) antes de marcar a MEMO como CANCELADO (fBancoPVM).
@history    30/11/2026 - Joni - Chamado 001023: VA060FIN segue a tratativa do DealerNet (U_xPrcZ07 + job U_CAO68JB): exclui o titulo pela FINA040
            ou, com remessa CNAB enviada, grava E1_INSTR1 02 + Z20 7 para o job enviar o pedido de baixa e excluir o titulo (C68DelDev).
            Deixa de zerar o saldo por RecLock (fCancTit/fZ20Tit/fExcTit substituem o fBancoPVM).
@history    22/12/2026 - Wanderley M Silva - Chamado 001078: fCancTit aciona o envio imediato do cancelamento pela CAOA68 (U_C68CANIM).
*/
User Function VEIA060()
  
	Local aParam     := PARAMIXB
	Local xRet       := .T.
	Local oObj 
	Local cIdPonto   := ""
	Local cIdModel   := ""

	Local cTpVdNaoPe := ""
	//Local _cPgNF     := AllTrim( GetMV('CMV_FAT011') )

//  Local _TCHA      := SuperGetMV('CMV_FAT020',,'000024')
// 	Local _TCHE      := SuperGetMV('CMV_FAT021',,'000005')

    Local   _cTransp    As Character    
    Local   _cTpFre     AS Character
    Local   _aTransp    AS Array 
	Local aAreaSE1	 := SE1->(FWGetArea())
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
							If  !Empty(FWFldGet("VRL_E1TIPO")) .and. !(Alltrim(FWFldGet("VRL_E1TIPO")) $ "NF")
								MsgInfo("Tipo de Titulo invalido no SIGAVEI, Somente tipo NF", "[VEIA060CAOA_PE] - VRL_E1TIPO") 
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
					FWRestArea(aAreaSE1)
					Return .F. 
				EndIf 
			EndIf 

			If cIdModel == "MODEL_RESUMO" //Incluído por A.Carlos 07/04/26 p/ gatilhar a Transportadora no Orçamento

    			_cXfat19tr  := AllTrim(SuperGetMV( "MV_FAT19TR" , ,"" ))   //Pari¢metro para indicacao codigo transportadora e tipo de Frete
    			_cXTpFat19  :=  ""
    			_aTransp    :=  {}

				//Para pegar a Transportadoora Padrão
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
                _cXClien    :=  ""   //Código do Cliente
                _cXTrans    :=  ""   //Código da Transportadora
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

    			//INC0167885 (Validar por região se existe uma transportadora diferente para esse cliente)
    			_cPxExclTr  := AllTrim(SuperGetMV( "CMV_XEXCTR" , ,"" ))   // Seguir esse modelo, exemplo, 'SP;999999;999999;C|RJ;999999;999999;C|' para definir Cliente e Transportadora e Tipo do Frete e UF ao novo cliente colocar o pipeline '|' para separar 'SP;000379;000025;C|'
    			_aEx1Step   :=  {} 
    			_aEx2Step   :=  {}
    			_cArcExUf   :=  {}
    			_cXCliUf    :=  ""   //UF Exceção
    			_cXClien    :=  ""   //Código do Cliente
    			_cXTrans    :=  ""   //Código da Transportadora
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

                        //INC0167885 (Validar por região se existe uma transportadora diferente para esse cliente)
                        //Inclusão de Nova Transportadora para o Cliente Changan SP  '000025'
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
				If Funname() == "VEIA060" .and. Empty(oObj:GetValue("VRK_OPER")) .AND. !AtIsRotina('VA0600013_CONSULTAMODELO')
					Help( Nil , Nil ,"TIPOPER" , , "Obrigatorio o Preenchiemto do Tipo de Operacao",1,0,Nil, Nil, Nil, Nil,Nil , {"Informar campo de Operacao."} ) 
					FWRestArea(aAreaSE1)
					Return .F. 
				EndIf 
			EndIf 
			
		Case cIdPonto == "FORMCOMMITTTSPOS"
			If cIdModel == "MODEL_VRJ" 			// "VEIA060"
				If FWIsInCallStack("VA0600183_IntegraVEIXX002") .And. !Empty( AllTrim( FWFldGet("VRJ_PEDCOM") ) )// INTEGRAÇÃO DO VEIA060 - AVANCAR PEDIDO.
					oObj:SetValue("VRJ_XINTEG","X")
				EndIf
			EndIf

			// --> Incluso  CRISTIANO  14/12/2021   (*INICIO*) ----------------------- //
			/*
			Mensagem alerta impeditivo ao tentar gravar um pedido de vendas que não possua o "Chassi" (VRK_CHASSI) preenchido  .E.  possua dados 
			do título preenchido em "Negociação para o Veículo selecionado" (grid com tabela VRL).
			Esta mensagem/regra impeditiva só será considerada para os pedidos com o campo "Tipo Venda" (VRJ_TIPVEN) contido no conteúdo do NOVO 
			parâmetro denominado "MV_ZTPVDCH".
			O conteúdo deste parâmetro, a principio, está cadastrado com "03/05/"
			E também, só será considerada para as opções (menu) de "Incluir" ou "Alterar". Contempla condicional para não passar nesta regra, caso 
			seja via opção (meny) de "Faturar Atendimentos".
			*/
		Case cIdPonto == "MODELPOS"
			If !AtIsRotina(Upper("VA0600273_TelaFaturarAtendimentos")) 			// --> Não entrar se estiver rodando da rotina "Faturar Atendimentos"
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
			If VRJ->VRJ_STATUS = 'F' 

				//--> Tratativa Forplan varejo faturamento via SIGAVEI - Dantas 23/02/2026
				//--> Chamado 000609 - Montilha - FSW
				//--> Já está posicionado na SE1	
				If !Empty(SE1->E1_PARCELA)

					cQuery := "SELECT C6_NOTA,C6_SERIE,C6_NUM,C6_CHASSI "
					cQuery += "FROM " + RetSqlName("SC6") + " " 
					cQuery += "WHERE C6_ENTREG >= '"+DTOS(Date())+"' "
					cQuery += "AND C6_NOTA = '"+SE1->E1_NUM+"' "

					cQuery  := ChangeQuery(cQuery)
					cTable  := MPSysOpenQuery(cQuery)	

					If (cTable)->(!(EoF()))
					
						cPed	:= (cTable)->C6_NUM
						cChassi	:= (cTable)->C6_CHASSI
						cFilAux := FWCodFil()  // Codigo completo da filial 

						RecLock("SE1",.F.)

							SE1->E1_PARCELA		:= "01"
							SE1->E1_XEMP		:= FWxFilial("SE1")
							
							If Len(AllTrim(cFilAux)) > 6
								SE1->E1_XFIL 	:= SubStr(cFilAux,7,4)
							Else
								SE1->E1_XFIL 	:= Right(AllTrim(cFilAux),4) 
							EndIf								

							SE1->E1_XDIVIS		:= fGetDivisao(cFilAux)
							SE1->E1_XNUMATR		:= cPed+SE1->E1_PARCELA
							SE1->E1_XREFER		:= SE1->E1_NUM+SE1->E1_PREFIXO
							SE1->E1_XTPSAP		:= Posicione('SED', 1, FWxFilial('SED') + SE1->E1_NATUREZ, 'ED_XTIPO')
							SE1->E1_XCHASSI 	:= cChassi

						SE1->(MsUnlock())
					ENDIF

					(cTable)->( dbCloseArea() )

				EndIf
			
				//--> FIM Chamado 000609				
				IF VRJ->VRJ_STATUS == 'F'
					fFinVei() 
				EndIf

				If FWIsInCallStack("VA0600273_TelaFaturarAtendimentos")
					fFinVeiZ7()
				EndIf
				//Luiz
				if cIdModel == "VEIA060" .AND. !EMPTY(VRJ->VRJ_DATCAN) .AND. VRJ->VRJ_DATCAN == M->VRJ_DATCAN
					//If MsgYesNo("Processando a exclusão do pedido de venda, deseja prosseguir?","Atenção")
					If !Empty(VRJ->VRJ_PEDCOM)
						Processa( {|| U_ZVEIF007(VRJ->VRJ_PEDCOM) }, 'Processando...', "Aguarde enquanto o pedido de venda e excluido")
					EndIf
					//EndIf
					//U_CMVAUT04(VRJ->VRJ_PEDIDO)
					//StartJob("U_CMVAUT04", GetEnvServer(), .F.,VRJ->VRJ_PEDIDO) -- 03/11/2025 - RETIRADO EVANDRO, SERÁ FEITO VIA QUERY DIRETO NO BANCO AUTOWARE
					//If VRJ->VRJ_XINTEG <> 'E'
					//	VRJ->VRJ_PEDCOM := " "
					//Endif
	
					MsgAlert("Pedido Cancelado","Atencao")
				endif
	
				_cDocRef  := ""
			Elseif VRJ->VRJ_STATUS == "A"
				AtuSE1PVM() 	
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
		EndCase
	EndIf  

	FWRestArea(aAreaSE1)
	
Return xRet


/*/{Protheus.doc} nomeStaticFunction
	(long_description)
	@type  Static Function
	@author user
	@since 06/12/2023
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
	@history 15/12/2026; Wanderley M Silva; Chamado 001074 - nao grava dados do boleto quando nao ha Nosso Numero livre
/*/

// ======================================================================= //
User Function VA060CR() 

	Local   oModelVRL  := PARAMIXB[1]
	Local   aSE1       := PARAMIXB[2]
	Local   cBcoAgCtSb := SuperGetMv("CAOASCBOL"  , , "237,2372,103476,001" )  // Banco Agencia Conta Subconta padrão para geração automática Boletos Veículos
	Local   cFormaBol  := SuperGetMv("CAOAFRMBOL" , , "BOL,FBA,CTE,FIE,LEA" )  // Forma de pagamento (VRL) que geram boleto veículo
	// Chamado 001012 (GAP 007): formas (VRL) que recebem a Razã¯ Especial "F" sem gerar boleto (ex.: TED)
	Local   cFormaRaz  := SuperGetMv("CAOAFRMRAZ" , , "TED" )
	Local   cBanco     := "" 
	Local   cAgencia   := "" 
	Local   cConta     := "" 
	Local   cSubCt     := ""
	Local   nPos   	   := Nil
	Local   nX		   := 2
	Local   nSep1 , nSep2 , nSep3 := Nil
	Local   cNNumSDig  := ""
	Local   L     , D     , P     := 0
	Local   cFilAux    := ""
	Local   oModel     := Nil
	Local   oModelVRJ  := Nil
	Local   oModelVRK  := Nil

	Default cCar := ","

	// ConOut("VA060CR") 

	aAdd( aSE1 , {"E1_XCHSAP"  , _cDocRef, Nil} )
	aAdd( aSE1 , {"E1_DECRESC" , oModelVRL:GetValue("VRL_XDECRE") , Nil} ) 
	aAdd( aSE1 , {"E1_XPLACA"  , oModelVRL:GetValue("VRL_XPLACA") , Nil} )
	aAdd( aSE1 , {"E1_XFORMA"  , oModelVRL:GetValue("VRL_XFORMA") , Nil} )
	
	// Patini: 29/01/2026 - Campos de Empresa, Divisao e Filial para integracao (igual MT103FIM_PE linha 352-363)
	// E1_XEMP = E1_FILIAL (ex: "2010") | E1_XFIL = SubStr(E1_FILORIG,7,4) (ex: "2001") | E1_XDIVIS = 4 ultimos CNPJ
	cFilAux := FWCodFil()  // Codigo completo da filial (ex: "2010022001")
	
	aAdd( aSE1 , {"E1_XEMP"    , FWxFilial("SE1") , Nil} )  // E1_FILIAL (ex: "2010")
	aAdd( aSE1 , {"E1_FILORIG" , cFilAux , Nil} )  // E1_FILORIG (ex: "2010022001")
	// E1_XFIL = ultimos 4 digitos da filial origem (SubStr(E1_FILORIG,7,4))
	If Len(AllTrim(cFilAux)) > 6
		aAdd( aSE1 , {"E1_XFIL", SubStr(cFilAux,7,4) , Nil} )
	Else
		aAdd( aSE1 , {"E1_XFIL", Right(AllTrim(cFilAux),4) , Nil} )
	EndIf
	aAdd( aSE1 , {"E1_XDIVIS"  , fGetDivisao(cFilAux) , Nil} )  // Right(AllTrim(CNPJ), 4)
	
	// Patini: 29/01/2026 - Campos adicionais para integracao - Titulo PVM
	// E1_XNUMATR = Numero do Pedido PVM + Parcela (VRL_E1NUM + VRL_E1PARC)
	aAdd( aSE1 , {"E1_XNUMATR" , oModelVRL:GetValue("VRL_E1NUM") + oModelVRL:GetValue("VRL_E1PARC") , Nil} )
	// E1_XREFER = Numero do titulo PVM + Prefixo (sera atualizado apos faturamento com NF)
	aAdd( aSE1 , {"E1_XREFER"  , oModelVRL:GetValue("VRL_E1NUM") + oModelVRL:GetValue("VRL_E1PREF") , Nil} )
	
	// Busca os outros modelos para pegar Chassi e Vendedor
	oModel := FWModelActive()
	If oModel <> Nil
		oModelVRK := oModel:GetModel("MODEL_VRK")
		oModelVRJ := oModel:GetModel("MODEL_VRJ")
		
		If oModelVRK <> Nil
			aAdd( aSE1 , {"E1_XCHASSI" , oModelVRK:GetValue("VRK_CHASSI") , Nil} )
		EndIf
		
		If oModelVRJ <> Nil
			aAdd( aSE1 , {"E1_VEND1"   , oModelVRJ:GetValue("VRJ_CODVEN") , Nil} )
		EndIf
	EndIf
	
	// Fun??o para grava??o autom?tica de Boletos em Contas a Receber de Pedido Ve?culos Montadora com as formas E1_XFORMA especificadas 
	nSep1    := At(cCar, cBcoAgCtSb)
	nSep2    := At(cCar, SubStr(cBcoAgCtSb,(nSep1+1),(Len(cBcoAgCtSb)-nSep1)))+nSep1
	nSep3    := RAt(cCar, cBcoAgCtSb)

	cBanco   := SubStr(cBcoAgCtSb,1,(nSep1-1)) 
	cAgencia := Padr(SubStr(cBcoAgCtSb, ((nSep1)+1), ((nSep2)-(nSep1)-1)),GetSx3Cache("EE_AGENCIA","X3_TAMANHO")) 
	cConta   := Padr(SubStr(cBcoAgCtSb, ((nSep2)+1), ((nSep3)-(nSep2)-1)),GetSx3Cache("EE_CONTA","X3_TAMANHO"))  
	cSubCt   := Padr(RIGHT(cBcoAgCtSb, 3),GetSx3Cache("EE_SUBCTA","X3_TAMANHO")) 
	
	nPos := Ascan(aSE1,{|x| AllTrim(Upper(x[1])) == "E1_XFORMA"})

	If (aSE1[nPos][nX] $ cFormaBol)	

		dbSelectArea("SEE")
		SEE->(dbSetOrder(1))
		//SEE->(dbGoTop())

		If SEE->(dbSeek(xFilial("SEE")+cBanco+cAgencia+cConta+cSubCt))  
			
			cNUmBco := U_fGetNUmBco() //ESTA NO FONTE MULTIBOL.PRW

			// Chamado 001074: sem Nosso Numero livre, o titulo nasce sem os dados do boleto
			If !Empty(cNUmBco)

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
			aAdd( aSE1 , {"E1_XCODRAZ" , "F"   	  , NIL} )
	
		EndIf
		
	EndIf

	// Chamado 001012 (GAP 007): TED (e demais formas do CAOAFRMRAZ) també­ recebe a Razã¯ Especial "F",
	// sem portador e sem nosso nÃºmero (nã¯ é ¢oleto). Nã¯ repete se o bloco do boleto já §ravou.
	If !Empty(aSE1[nPos][nX]) .And. (AllTrim(aSE1[nPos][nX]) $ cFormaRaz) .And. ;
	   Ascan(aSE1,{|x| AllTrim(Upper(x[1])) == "E1_XCODRAZ"}) == 0
		aAdd( aSE1 , {"E1_XCODRAZ" , "F"   	  , NIL} )
	EndIf
Return aClone(aSE1)

/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
*/

// ======================================================================= //
User Function VA060ATE()
	// ======================================================================= //

	Local cChamada      := PARAMIXB[1]
	Local oAuxModel     := PARAMIXB[2]
	Local aArrayIntegra := PARAMIXB[3]
	Local nPosaIte

	//ConOut("VA060ATE")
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
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
*/

// ======================================================================= //
User Function VXI02CR()
// ======================================================================= //

Local aFIN040 := PARAMIXB[1]
Local aParcSE1 := PARAMIXB[2]
Local nPosE1_DECRESC
Local cFilAux := ""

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
	
	// Patini: 29/01/2026 - Campos de Empresa, Divisao e Filial para integracao (igual MT103FIM_PE linha 352-363)
	// E1_XEMP = E1_FILIAL (ex: "2010") | E1_XFIL = SubStr(E1_FILORIG,7,4) (ex: "2001") | E1_XDIVIS = 4 ultimos CNPJ
	cFilAux := FWCodFil()  // Codigo completo da filial (ex: "2010022001")
	
	aAdd( aFIN040 , { "E1_XEMP"   , FWxFilial("SE1") , Nil } )  // E1_FILIAL (ex: "2010")
	aAdd( aFIN040 , { "E1_FILORIG", cFilAux , Nil } )  // E1_FILORIG (ex: "2010022001")
	// E1_XFIL = ultimos 4 digitos da filial origem (SubStr(E1_FILORIG,7,4))
	If Len(AllTrim(cFilAux)) > 6
		aAdd( aFIN040 , { "E1_XFIL", SubStr(cFilAux,7,4) , Nil } )
	Else
		aAdd( aFIN040 , { "E1_XFIL", Right(AllTrim(cFilAux),4) , Nil } )
	EndIf
	aAdd( aFIN040 , { "E1_XDIVIS" , fGetDivisao(cFilAux) , Nil } )  // Right(AllTrim(CNPJ), 4)
	
	// Patini: 29/01/2026 - Campos adicionais para integracao - Titulo PVM (busca do pedido via VS9)
	// VS9_NUMIDE = Numero de identificacao (atendimento/pedido)
	VRK->(dbSetOrder(2)) // VRK_FILIAL + VRK_NUMTRA
	VRL->(dbSetOrder(1)) // VRL_FILIAL + VRL_NUMIDE + VRL_SEQUEN
	
	// Busca VRK pelo numero do atendimento
	If VRK->(dbSeek(xFilial("VRK") + VS9->VS9_NUMIDE))
		aAdd( aFIN040 , { "E1_XCHASSI" , VRK->VRK_CHASSI , Nil } )
		
		// Busca VRJ pelo pedido
		VRJ->(dbSetOrder(1)) // VRJ_FILIAL + VRJ_PEDIDO
		If VRJ->(dbSeek(xFilial("VRJ") + VRK->VRK_PEDIDO))
			aAdd( aFIN040 , { "E1_VEND1" , VRJ->VRJ_CODVEN , Nil } )
			
			// Busca VRL pelo numero de identificacao e sequencia
			If VRL->(dbSeek(xFilial("VRL") + VS9->VS9_NUMIDE + VS9->VS9_SEQUEN))
				aAdd( aFIN040 , { "E1_XNUMATR" , VRL->VRL_E1NUM + VRL->VRL_E1PARC , Nil } )
				aAdd( aFIN040 , { "E1_XREFER"  , VRL->VRL_E1NUM + VRL->VRL_E1PREF , Nil } )
			EndIf
		EndIf
	EndIf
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
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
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
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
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
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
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
Local cAviso     := ""			// Chamado 001023
Local lRet060F   := .T. 			// --> Incluso  CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a vari?vel retorno. 
//cE1PARCELA := aParam[ 2, aScan( aParam[2], {|x| x[1] == "E1_PARCELA"}) , 2 ]
//Alert(cE1PARCELA +STR(aParam[1]))
If aParam[1] <> 5 //!(aParam[1] == 2 .or. aParam[1] == 3 .or.aParam[1] == 5)  //2,3,5					// --> Cancelamento PV 
 //	Return .T. 						// --> Retirado CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a vari?vel retorno. 
	Return lRet060F 				// --> Incluso  CRISTIANO  14/12/2021 		// --> Apenas para testar via DEBUG, alterando a vari?vel retorno. 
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
		//Chamado 001023 - mesma tratativa dos titulos do DealerNet (U_xPrcZ07 + job U_CAO68JB):
		//sem remessa CNAB exclui agora pela FINA040; com remessa enviada grava E1_INSTR1 02 + Z20 7 e o
		//job envia o pedido de baixa (instrucao 02), retira do bordero e exclui o titulo (C68DelDev).
		//Nao zera mais o saldo por RecLock: com E1_BAIXA gravada a FINA040 nao exclui mais o titulo
		//(FA040BAIXA) e o C68DelDev ignora titulo sem saldo.
		//O envio ao SAP da exclusao (U_CMVSAP16) passa a ser feito pelo FA040B01 na exclusao pela FINA040.
		cAviso := fCancTit()
		U_ZFATF014(cE1CLIENTE, "", "")
		If !Empty(cAviso)
			FWLogMsg("INFO", , "VA060FIN", "VA060FIN", "", "001023", cAviso, 0, 0, {})
			ConOut("[VA060FIN] Chamado 001023 - " + StrTran(cAviso, CRLF, " "))
			If !IsBlind()
				FWAlertInfo(cAviso, "Cancelamento da parcela")
			EndIf
		EndIf
	EndIf
EndIf

//O titulo ja foi tratado acima: o VEIA060 nao executa a FINA040 (VEIA060EVDEF) e marca a parcela
//como cancelada (VRL_CANCEL = 1), como antes.
Return .F. 

/*/{Protheus.doc} fCancTit
Chamado 001023 - Cancela o titulo (MEMO/PVM) da parcela excluida no pedido de veiculo
montadora (VEIA060), com a mesma regra dos titulos do DealerNet (xCadZ07.prw, U_xPrcZ07,
linhas 415 a 593) e do cancelamento da NF (MS520DEL_PE.PRW, fCancPVM - chamado 001000):
 - Titulo com baixa: nao mexe (aviso para estornar a baixa e excluir pelo Contas a Receber).
 - Fora de bordero, ou em bordero sem remessa CNAB (Z20 sem registro, 1 ou 2): exclui
   pela FINA040 (fExcTit). Z20 2: o F040BLQ (fValidaExcCAOA) retira do bordero antes.
 - Em bordero com remessa CNAB gerada (Z20 3 em diante): E1_INSTR1 = '02' e Z20 = '7'.
   O job U_CAO68JB (fProcCancDealer) gera a instrucao 02 (FI2) na remessa e, depois da
   remessa, retira do bordero e exclui o titulo pela FINA040 (C68DelDev).
Substitui o fBancoPVM do chamado 001000, que marcava '12' (cancelamento manual: o job
envia o 02 mas mantem o titulo) e deixava o VA060FIN zerar o saldo.
Executado com a SE1 posicionada.
@type   Static Function
@author Joni
@since  30/11/2026
@return Character, aviso ao usuario (vazio quando nao ha o que avisar)
/*/
Static Function fCancTit()
	Local aArea    := FWGetArea()
	Local nRecSE1  := SE1->(Recno())
	Local cTit     := AllTrim(SE1->E1_PREFIXO) + "/" + AllTrim(SE1->E1_NUM) + "/" + AllTrim(SE1->E1_PARCELA)
	Local cStatZ20 := ""
	Local cErro    := ""
	Local cAviso   := ""

	If !Empty(SE1->E1_BAIXA) .Or. SE1->E1_SALDO <> SE1->E1_VALOR
		cAviso := "Título " + cTit + " possui baixa e não foi cancelado." + CRLF + ;
		          "Estornar a baixa e excluir o título pelo Contas a Receber."
	Else
		cStatZ20 := fZ20Tit(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO)

		If Empty(SE1->E1_NUMBOR) .Or. Empty(cStatZ20) .Or. cStatZ20 $ "1/2"
			//Sem remessa CNAB (ou ja fora do bordero): exclui agora, como o U_xPrcZ07 fora do bordero
			If fExcTit(nRecSE1, cStatZ20, @cErro)
				cAviso := "Título " + cTit + " excluído do Contas a Receber."
			Else
				cAviso := "Título " + cTit + " não foi excluído: " + cErro + CRLF + ;
				          "Excluir o título pelo Contas a Receber."
			EndIf
		ElseIf FindFunction("U_C68UPZ20")
			//Remessa CNAB ja gerada: mesma marca do DealerNet (U_xPrcZ07 + fAltZ20)
			If AllTrim(SE1->E1_INSTR1) <> "02"
				RecLock("SE1", .F.)
					SE1->E1_INSTR1 := "02"	//Habilita o titulo para a remessa de cancelamento (DealerNet)
				SE1->(MsUnlock())
			EndIf
			U_C68UPZ20(SE1->E1_FILIAL, SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, "02", "7")

			//Chamado 001078 - envia o cancelamento em segundo plano, sem esperar o Schedule da CAOA68
			If FindFunction("U_C68CANIM")
				U_C68CANIM(nRecSE1)
			EndIf

			cAviso := "Título " + cTit + " está no borderô " + AllTrim(SE1->E1_NUMBOR) + " com remessa enviada ao banco." + CRLF + ;
			          "O pedido de baixa (instrução 02) sai na próxima remessa do job, que retira o título do borderô " + ;
			          "e o exclui do Contas a Receber."
		Else
			cAviso := "Título " + cTit + " está no borderô " + AllTrim(SE1->E1_NUMBOR) + " com remessa enviada, " + ;
			          "mas a rotina de remessa (CAOA68) não está disponível. Solicitar o cancelamento pelo Contas a Receber."
		EndIf
	EndIf

	FWRestArea(aArea)

Return cAviso

/*/{Protheus.doc} fZ20Tit
Chamado 001023 - Status do controle bancario (Z20, CAOA68) do titulo.
Vazio quando o titulo nao tem registro na Z20. Mesma consulta do fZ20PVM (MS520DEL_PE).
@type   Static Function
@author Joni
@since  30/11/2026
/*/
Static Function fZ20Tit(cFilTit, cPref, cNum, cParc, cTipo)
	Local cAliasZ20 := GetNextAlias()
	Local cStatus   := ""

	BeginSql Alias cAliasZ20
		SELECT Z20.Z20_STATUS AS STATUS
		  FROM %Table:Z20% Z20
		 WHERE Z20.Z20_FILIAL = %Exp:cFilTit%
		   AND Z20.Z20_PREFIX = %Exp:cPref%
		   AND Z20.Z20_TITULO = %Exp:cNum%
		   AND Z20.Z20_PARCEL = %Exp:cParc%
		   AND Z20.Z20_TIPO   = %Exp:cTipo%
		   AND Z20.%NotDel%
	EndSql

	If (cAliasZ20)->(!Eof())
		cStatus := AllTrim((cAliasZ20)->STATUS)
	EndIf

	(cAliasZ20)->(DbCloseArea())

Return cStatus

/*/{Protheus.doc} fExcTit
Chamado 001023 - Exclui o titulo via FINA040 (opcao 5), como o U_xPrcZ07 (xCadZ07.prw)
faz com o titulo DealerNet fora de bordero e o fExcPVM (MS520DEL_PE.PRW, chamado 001000):
perguntas FIN040 sem contabilizar (MV_PAR01..03 = 2), E1_LA limpo e E1_ORIGEM = "FINA040"
antes do ExecAuto (o PVM nasce com E1_ORIGEM MATA460 - VEIA060EVDEF). Em caso de falha os
campos voltam como estavam e o titulo continua em aberto.
Titulo em bordero sem CNAB: Z20 2 e retirado pelo F040BLQ (fValidaExcCAOA); sem Z20 ou
Z20 1 e retirado aqui (U_C68CANCT) antes da exclusao.
@type   Static Function
@author Joni
@since  30/11/2026
@param  nRecSE1, Numeric, RECNO do titulo
@param  cStatus, Character, Z20_STATUS do titulo
@param  cErro, Character, (referencia) motivo da falha
@return Logical, .T. se excluiu
/*/
Static Function fExcTit(nRecSE1, cStatus, cErro)
	Local lRet     := .T.
	Local aTit     := {}
	Local aLog     := {}
	Local aParAnt  := {}
	Local aVarTmp  := {}
	Local cLAAnt   := ""
	Local cOrigAnt := ""
	Local nI       := 0
	Local oMdlAtu  := FWModelActive()

	Private lMsErroAuto    := .F.
	Private lMsHelpAuto    := .T.
	Private lAutoErrNoFile := .T.

	SE1->(DbGoTo(nRecSE1))

	//Sem controle bancario (ou pendente) mas em bordero: retira antes (mesmo recurso do C68DelDev)
	If !Empty(SE1->E1_NUMBOR) .And. Val(cStatus) < 2
		If !FindFunction("U_C68CANCT") .Or. !U_C68CANCT(SE1->E1_PREFIXO, SE1->E1_NUM, SE1->E1_PARCELA, SE1->E1_TIPO, .F.)
			cErro := "falha ao retirar o título do borderô " + AllTrim(SE1->E1_NUMBOR) + "."
			Return .F.
		EndIf
		SE1->(DbGoTo(nRecSE1))
	EndIf

	//Guarda as perguntas da rotina chamadora: o Pergunte("FIN040") sobrescreve os MV_PAR
	For nI := 1 To 60
		If Type("MV_PAR" + StrZero(nI, 2)) == "U"
			Exit
		EndIf
		AAdd(aParAnt, &("MV_PAR" + StrZero(nI, 2)))
	Next nI

	//Perguntas FIN040 sem contabilizacao, como no U_xPrcZ07 (xCadZ07.prw)
	Pergunte("FIN040", .F.)
	aVarTmp := {MV_PAR01, MV_PAR02, MV_PAR03}
	SetMVValue("FIN040", "MV_PAR01", 2)	//Mostra Lanc Contab  ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR02", 2)	//Contab.Tit.Provisor ? 1=Sim;2=Nao
	SetMVValue("FIN040", "MV_PAR03", 2)	//Contabiliza on Line ? 1=Sim;2=Nao

	cLAAnt   := SE1->E1_LA
	cOrigAnt := SE1->E1_ORIGEM

	RecLock("SE1", .F.)
		SE1->E1_LA     := " "
		SE1->E1_ORIGEM := "FINA040"	//PVM nasce com MATA460 - mesma tecnica do FValidPVM (F040BLQ_PE)
	SE1->(MsUnlock())

	AAdd(aTit, {"E1_PREFIXO", SE1->E1_PREFIXO, Nil})
	AAdd(aTit, {"E1_NUM"    , SE1->E1_NUM    , Nil})
	AAdd(aTit, {"E1_PARCELA", SE1->E1_PARCELA, Nil})
	AAdd(aTit, {"E1_TIPO"   , SE1->E1_TIPO   , Nil})
	AAdd(aTit, {"E1_NATUREZ", SE1->E1_NATUREZ, Nil})
	AAdd(aTit, {"E1_CLIENTE", SE1->E1_CLIENTE, Nil})
	AAdd(aTit, {"E1_LOJA"   , SE1->E1_LOJA   , Nil})

	lMsErroAuto := .F.
	MsExecAuto({|x, y| FINA040(x, y)}, aTit, 5)

	If lMsErroAuto
		lRet := .F.
		aLog := GetAutoGRLog()
		For nI := 1 To Len(aLog)
			cErro += AllTrim(aLog[nI]) + " "
		Next nI
		If Empty(cErro)
			cErro := "falha na exclusão (FINA040)."
		EndIf

		//Titulo continua em aberto: devolve os campos alterados acima
		SE1->(DbGoTo(nRecSE1))
		If SE1->(!EoF()) .And. SE1->(!Deleted())
			RecLock("SE1", .F.)
				SE1->E1_LA     := cLAAnt
				SE1->E1_ORIGEM := cOrigAnt
			SE1->(MsUnlock())
		EndIf
	EndIf

	//Restaura as perguntas FIN040 do usuario
	For nI := 1 To Len(aVarTmp)
		SetMVValue("FIN040", "MV_PAR" + StrZero(nI, 2), aVarTmp[nI])
	Next nI

	//Restaura as perguntas da rotina chamadora
	For nI := 1 To Len(aParAnt)
		&("MV_PAR" + StrZero(nI, 2)) := aParAnt[nI]
	Next nI

	//O VEIA060 e MVC: devolve o modelo ativo (o padrao faz o mesmo em volta da FINA040)
	If ValType(oMdlAtu) == "O"
		FWModelActive(oMdlAtu)
	EndIf

Return lRet



/*/{Protheus.doc} VEIA060
@param  	
@author 	A.Carlos
@version  	P12.1.23
@since  	29/08/2022
@return  	NIL
@obs        Ponto de entrada VEIA060CAOA_PE chamado pelo VEIA060
@project
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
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
@history    25/03/2024 - Inclu?do cinco campos de comiss?o de vendas 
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
@history    25/03/2024 - Incluído cinco campos de comissão de vendas 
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
@history    25/03/2024 - Incluído cinco campos de comissão de vendas 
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
@history    25/03/2024 - Incluído cinco campos de comissão de vendas 
*/


/*/{Protheus.doc} fGetDivisao
Busca os 4 ultimos digitos do CNPJ da filial para preencher E1_XDIVIS
@author Adaptado de MT103FIM_PE
@since 29/01/2026
@return cDivisao - 4 ultimos digitos do CNPJ
/*/
Static Function fGetDivisao(cFilBusca)
Local cDivisao := ""
Local aDadSM0  := {}

Default cFilBusca := FWxFilial("SE1")

If Empty(cFilBusca)
	cFilBusca := cFilAnt
EndIf

// Patini: 29/01/2026 - Busca os 4 ultimos digitos do CNPJ da filial (igual MT103FIM_PE)
If !Empty(cFilBusca)
	aDadSM0 := FWSM0Util():GetSM0Data(cEmpAnt, cFilBusca, {"M0_CGC"})
	If Len(aDadSM0) > 0 .And. !Empty(aDadSM0[1][2])
		cDivisao := Right(AllTrim(aDadSM0[1][2]), 4)
	EndIf
EndIf

Return cDivisao

// --> Incluso  CRISTIANO  14/12/2021   (*INICIO*) ----------------------- //
// ======================================================================= //
User Function CAWHEVLR() 
// ======================================================================= //
/* Fun??o para n?o permitir a ALTERA??O dos dados do t?tulo, preenchidos 
   em "Negocia??o para o Ve?culo selecionado" (grid com tabela VRL). 
   Esta mensagem/regra impeditiva s? ser? considerada para os pedidos com 
   o campo "Tipo Venda" (VRJ_TIPVEN) contido no conte?do do NOVO par?metro 
   denominado "MV_ZTPVDCH". 
   O conte?do deste par?metro, a principio, est? cadastrado com "03/05/" 
   Dever? ser inclusa como "U_CAWHEVLR()" no Modo Edi??o (X3_WHEN) dos 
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
		If VRL->( !Eof() )  .And.  ( VRL->VRL_PEDIDO == VRJ->VRJ_PEDIDO )	// --> Existe e est? posicionado no registro da tabela "VRL" 
			cVRLE1PREF := VRL->VRL_E1PREF 
			cVRLE1NUM_ := VRL->VRL_E1NUM 
			cVRLE1PARC := VRL->VRL_E1PARC
			nVRLE1VALO := VRL->VRL_E1VALO 
			If !Empty(cVRLE1PREF)  .Or.  !Empty(cVRLE1NUM_)  .Or.  !Empty(cVRLE1PARC)  .Or.  nVRLE1VALO <> 0 
				MsgAlert("Nao e permitida a alteracao dos dados financeiros para este tipo de venda !" , "Especifico") 
				lRetY := .F. 
			EndIf 
		Else 																// --> Caso n?o esteja posicionado na "VRL"... posiciona para certificar se existe.
			dbSelectArea("VRL") 											// --> Tabela...: "VRL" - Financeiro - Montadora. 
			VRL->(dbSetOrder(2)) 											// --> Indice 02: VRL_FILIAL + VRL_PEDIDO + VRL_ITEPED 
			VRL->(dbSeek(VRJ->VRJ_FILIAL + VRJ->VRJ_PEDIDO)) 
			If VRL->( Eof() )  .Or.  ( VRL->VRL_PEDIDO <> VRJ->VRJ_PEDIDO )
				// --> Realmente n?o existe registro gravado na base. Ent?o permite a digita??o dos campos.  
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
@history    25/03/2024 - Incluído cinco campos de comissão de vendas 
*/

// --> Incluso  CRISTIANO  14/12/2021   (*FINAL* ) ----------------------- //


// --> Incluso  Reinaldo  03/03/2022   (*INICIO*) ----------------------- //
//Função criada para Liberar os empenhos que possa tem na SBF.
//Para Prevenir erro na liberação de Estoque e trave a Tabla SF2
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
@history    25/03/2024 - 								Incluido cinco campos de comissão de vendas 
			19/05/2026 - Alexandre Caetano [ACSJ]	-	Inclusão de gração de campos customizados - CHAMADO 731
*/

Static Function fFinVei()
	Local aArea    		:= FWGetArea()	
	Local aAreaSE1 		:= SE1->( FWGetArea() )
	Local aAreaVRL   := VRL->(GetArea())
	Local aAreaVS9   := VS9->(GetArea())
	Local aAreaSA1		:= SA1->( FWGetArea() )
	Local aAreaSA3		:= SA3->( FWGetArea() )
	Local aAreaSE4		:= SE4->( FWGetArea() )
	Local aAreaSED		:= SED->( FWGetArea() )
	Local aAreaVV0   := VV0->(GetArea())
	Local aAreaSF2   := SF2->(GetArea())
	Local cQuery     := ""
	Local _cTmpAlias := GetNextAlias()
	Local cFilUso    	:= ""
	Local cTpCaoa		:= ""
	Local cXVend1		:= ""
	Local cXHist		:= ""
	Local cXForma		:= ""
	Local aXblqPgt		:= {}
	local aKeySe1	 := {}
	Local _cParcela  := "Z0"
	Local x 		 := 1
	//Local nI         := 0
	Local cChaveZ7   := ""
	Local cChave     := ""	//Merge AMS 19/11: declarada (a AMS usa sem declarar)
	Local nRecSF2    := 0	//Merge AMS 19/11: declarada (a AMS usa sem declarar)

	cQuery += CRLF + " select "
	cQuery += CRLF + "     SE1.E1_XFORMA, "
	cQuery += CRLF + "     VRL.VRL_XFORMA, "
	cQuery += CRLF + "	   VRL.VRL_XDECRE, "
	cQuery += CRLF + "	   VRL.VRL_XPLACA, "
	cQuery += CRLF + "	   VRL.VRL_PEDIDO, "
	cQuery += CRLF + "	   VRL.VRL_ITEPED, "
	cQuery += CRLF + "	   VRL.VRL_XFORPA, "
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
	cQuery += CRLF + "     VRK.VRK_CHASSI, "
	cQuery += CRLF + "     SF2.F2_VEND1, "
	cQuery += CRLF + "     SE1.E1_FILORIG, "
	cQuery += CRLF + "     SE1.E1_FILIAL, "
	cQuery += CRLF + " 	   NVL((Select E4_XFORMA FROM " + RetSqlName("SE4") + " SE4 WHERE SE4.E4_FILIAL = '" + xFilial("SE4") + "' AND SE4.E4_CODIGO = SF2.F2_COND AND SE4.D_E_L_E_T_ = ' '),' ') AS E4_XFORMA "
	cQuery += CRLF + "     , SF2.F2_DOC||SF2.F2_SERIE||SF2.F2_CLIENTE||SF2.F2_LOJA||SF2.F2_FORMUL||SF2.F2_TIPO CHAVEZ7 "
	cQuery += CRLF + "     , SF2.R_E_C_N_O_ AS SF2RECNO "
	cQuery += CRLF + " from " + RetSqlName("VRL") + " VRL "

	cQuery += CRLF + " INNER  JOIN " + RetSqlName("VRK") + " VRK "
	cQuery += CRLF + "     ON  VRK.VRK_PEDIDO = VRL.VRL_PEDIDO "
	cQuery += CRLF + "     AND VRK.VRK_FILIAL = '" + xFilial("VRK") + "' " 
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
	cQuery += CRLF + "     AND SE1.E1_PREFIXO <> 'PVM' "	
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
If Select(_cTmpAlias) > 0 	
	(_cTmpAlias)->(DbCloseArea())  
EndIf
//MemoWrite("LAFEL_LOG_VEI_QRY.TXT", cQuery)	//Merge AMS 19/11: a AMS desligou o log em arquivo

dbUseArea( .T., "TOPCONN", TcGenQry( ,, cQuery ), _cTmpAlias , .F., .T. )

DbSelectArea("SE1")
DbSelectArea("VRL")
DbSelectArea("VS9")
	DBSelectArea("VV0")
	DBSelectArea("SF2")
SE1->(dbSetOrder(1))
	VV0->(dbSetOrder(1)) //	VV0_FILIAL+VV0_NUMNFI+VV0_SERNFI
	SF2->(DBSetOrder(1))
	SA1->(DbSetOrder(1))
	SA3->(DbSetOrder(1))
	SE4->(DbSetOrder(1))
	SED->(DbSetOrder(1))


Begin Transaction

	Do While (_cTmpAlias)->(!EOF())
		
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
						
		If Empty(SE1->E1_XEMP)
			SE1->E1_XEMP := SE1->E1_FILIAL  // E1_FILIAL
		EndIf
		
		// Prioriza E1_FILORIG, se vazio usa E1_FILIAL
		cFilUso := IIF( !Empty( (_cTmpAlias)->E1_FILORIG)	,(_cTmpAlias)->E1_FILORIG	,(_cTmpAlias)->E1_FILIAL )
		
		If Empty(SE1->E1_XFIL)
		
			If Len(AllTrim(cFilUso)) > 6
				SE1->E1_XFIL := SubStr(cFilUso,7,4)
			Else
				SE1->E1_XFIL := Right(AllTrim(cFilUso),4)
			EndIf

		Endif

		If Empty(SE1->E1_XDIVIS)
			SE1->E1_XDIVIS := fGetDivisao(cFilUso)  
		EndIf
		
	
		If Empty(SE1->E1_XNUMATR)
			SE1->E1_XNUMATR := (_cTmpAlias)->VRL_E1NUM + (_cTmpAlias)->VRL_E1PARC
		EndIf
		
		If !Empty(SE1->E1_NUM) 
			SE1->E1_XREFER := SE1->(E1_NUM + E1_PREFIXO)
		EndIf

		If Empty(SE1->E1_XCHASSI)
			SE1->E1_XCHASSI := (_cTmpAlias)->VRK_CHASSI
		EndIf

		If Empty(SE1->E1_VEND1)
			SE1->E1_VEND1   := (_cTmpAlias)->F2_VEND1
		Endif
		//----

		//ACSJ - 19/05/2026 - CHAMADO 731
		aXblqPgt	:= {}

		//Posiciona no cliente para pegar o nome
		If SA1->( MsSeek( FWxFilial("SA1") + VRJ->VRJ_CODCLI + VRJ->VRJ_LOJA ) )
			
			cXHist := "FATURAMENTO REF. NF NUM: " + Alltrim(SE1->E1_NUM ) + "/" + Alltrim(SE1->E1_PREFIXO) + " - EMISSAO: " + dToc(SE1->E1_EMISSAO) + " - CLIENTE: " + AllTrim(SA1->A1_NOME)
		
			//Posiciona no vendedor para pegar o nome
			If SA3->(MsSeek(FWxFilial("SA3")+ (_cTmpAlias)->F2_VEND1 ))
				cXVend1 := SA3->A3_NOME  
			Endif

			//Posiciona na condição de pagamento para pegar a forma de pagamento 
			//e depois buscar a regra de bloqueio de pagamento na Z08  
			If SE4->(MsSeek(FWxFilial("SE4")+ (_cTmpAlias)->VRL_XFORPA))

				cXForma := SE4->E4_XFORMA
				//Posiciona na natureza para pegar o tipo de documento e 
				//depois buscar a regra de bloqueio de pagamento na Z08

				If SED->( MsSeek( FWxFilial("SED") + SE1->E1_NATUREZ)) .And. !Empty( cXForma )

					cTpCaoa     := SED->ED_XTIPO							
					aXblqPgt    := u_BuscaZ08(	cTpCaoa			,;
												cXForma			,;
												SE1->E1_FILIAL	,;
												.F.				 ;	//Quando .F. determina geração pelo campo Z08_GERBCO
										 	 )
		
				EndIf
			EndIf
			VRL->(DbGoTo((_cTmpAlias)->VRLRECNO))
			IF VRL->(!EOF()) .AND. VRL->VRL_E1PARC <> VS9->VS9_SEQUEN
				//Ajusto as Parcelas da Negociação conforma as Geradas pelo Faturamento
				RecLock('VRL',.F.)
					VRL->VRL_E1PARC := VS9->VS9_PARCEL 
				VRL->(MsUnlock())
			
			EndIf
		EndIf
		x := Len(aKeySe1)
		if (_cTmpAlias)->E1RECNO <> 0 //SE1->(DbSeek(xFilial('SE1')+aKeySe1[x,1]+aKeySe1[x,2]+aKeySe1[x,3]+aKeySe1[x,4]))
				_cParcela    := SOMA1(_cParcela)
				SE1->E1_PARCELA := _cParcela
		EndIf
		SE1->E1_XTPSAP  := cTpCaoa
		SE1->E1_XVEND   := cXVend1
		SE1->E1_HIST    := cXHist

		If Len(aXblqPgt) > 0
			If !Empty(aXblqPgt[1]) 
				SE1->E1_XCONVEN     := aXblqPgt[1]
				SE1->E1_XBANCO      := aXblqPgt[2]
				SE1->E1_XAGENCIA    := aXblqPgt[3]
				SE1->E1_XNUMCON     := aXblqPgt[4]
				SE1->E1_XDVCTA      := aXblqPgt[5]
				SE1->E1_XCARCOB     := aXblqPgt[6]
				SE1->E1_XSUBCON     := aXblqPgt[7]
				SE1->E1_XBLQREC     := " "
			EndIf 
		Else 
			cXblqPgt        := "A" 
			SE1->E1_XBLQREC := cXblqPgt       
		EndIf   

		//----









		SE1->(MsUnlock())

		If Empty(cChaveZ7)
			cChaveZ7 := (_cTmpAlias)->CHAVEZ7
		EndIf

		nRecSF2 := (_cTmpAlias)->SF2RECNO

		(_cTmpAlias)->( DbSkip() )
		

	EndDo



	For x:= 1 To Len(aKeySe1)

		if aKeySe1[x,6] > 0
			SE1->(DbGoTo(aKeySe1[x,6]))
			
			//Agora confirmo a nova sequencia das Parcela da Negociação
			RecLock('SE1',.f.)
				SE1->E1_PARCELA := aKeySe1[x,3] 
			SE1->(MsUnlock())

			VS9->(DbGoTo(aKeySe1[x,7]))
			//Agora confirmo a nova sequencia das Parcela da Negociação
			RecLock('VS9',.f.)
				VS9->VS9_PARCEL := aKeySe1[x,3] 
			VS9->(MsUnlock())
		EndIf
	Next x

End Transaction

(_cTmpAlias)->( DbCloseArea() ) 

FWRestArea( aAreaVRL	)
FWRestArea( aAreaVS9	)
FWRestArea( aAreaSE1	)
FWRestArea( aAreaSA1	)
FWRestArea( aAreaSA3	)
FWRestArea( aAreaSE4	)
FWRestArea( aAreaSED	)
RestArea( aAreaVV0 )
RestArea( aAreaSF2 )
FWRestArea( aArea		)

Return( Nil )


/*/{Protheus.doc} AtuSE1PVM          
            Atualiza dados na tabela SE1 quando parcela = PVM 
			Esta ação ocorre na geração do Título PVM antes do faturamento
            
@author     Alexandre Caetano 
@since      20/05/2026
@version    12.1.2410
@param      
@return		Nil
@history
/*/
Static Function AtuSE1PVM()
	Local aArea   	as array
	Local aAreaSE1	as array
	Local aAreaSA1	as array
	Local aAreaSA3	as array
	Local aAreaSE4	as array
	Local aAreaSED	as array
	Local aXblqPgt	as array
	Local cQuery	as character
	Local cTpCaoa	as character
	Local cXVend1	as character
	Local cXHist	as character
	Local cXForma	as character
	Local cAliasAux	as character

	aArea    		:= FWGetArea()	
	aAreaSE1 		:= SE1->( FWGetArea() )
	aAreaSA1		:= SA1->( FWGetArea() )
	aAreaSA3		:= SA3->( FWGetArea() )
	aAreaSE4		:= SE4->( FWGetArea() )
	aAreaSED		:= SED->( FWGetArea() )
	aXblqPgt		:= {}
	cQuery			:= ""
	cTpCaoa			:= ""
	cXVend1			:= ""
	cXHist			:= ""	
	cXForma			:= ""
	cAliasAux		:= GetNextAlias()

	cQuery 			+= " SELECT  "	
	cQuery 			+= "	 VRL.VRL_E1PREF	, "
	cQuery 			+= "	 VRL.VRL_XFORPA	, "
	cQuery 			+= "     VRL.R_E_C_N_O_ AS RECVRL, "	
	cQuery 			+= "     VRK.VRK_CHASSI, "	
	cQuery 			+= "     VRK.R_E_C_N_O_ AS RECVRK, "	
	cQuery 			+= "     SE1.R_E_C_N_O_ AS RECSE1 "	
	cQuery 			+= " FROM " + RetSqlName("VRL") + " VRL "

	cQuery 			+= " INNER JOIN " + RetSqlName("VRK") + " VRK "
	cQuery 			+= "     ON  VRK.VRK_PEDIDO = VRL.VRL_PEDIDO "
	cQuery 			+= "     AND VRK.VRK_FILIAL = '" + FWxFilial("VRK") + "' " 
	cQuery 			+= "     AND VRK.VRK_ITEPED = VRL.VRL_ITEPED "
	cQuery 			+= "     AND VRK.D_E_L_E_T_ = ' ' "
	
	cQuery 			+= " INNER JOIN " + RetSqlName("SE1") + " SE1 "
	cQuery 			+= "     ON  SE1.E1_FILIAL  = '" + FWxFilial("SE1") + "' "
	cQuery 			+= "     AND SE1.E1_PREFIXO = VRL.VRL_E1PREF 	"
	cQuery 			+= "     AND SE1.E1_NUM     = VRL.VRL_E1NUM  	"
	cQuery 			+= "     AND SE1.E1_PARCELA = VRL.VRL_E1PARC  	"
	cQuery 			+= "     AND SE1.E1_CLIENTE = '" + VRJ->VRJ_CODCLI + "' "
	cQuery 			+= "     AND SE1.E1_LOJA    = '" + VRJ->VRJ_LOJA   + "' "
	cQuery 			+= "     AND SE1.D_E_L_E_T_ = ' ' "

	cQuery 			+= " WHERE  
	cQuery 			+= "         VRL.VRL_FILIAL = '" + FWxFilial("VRL")  + "' "
	cQuery 			+= "	 AND VRL.VRL_E1CLIE = '" + VRJ->VRJ_CODCLI + "' "
	cQuery 			+= "     AND VRL.VRL_E1LOJA = '" + VRJ->VRJ_LOJA   + "' "
	cQuery 			+= "     AND VRL.VRL_CANCEL = '0' "
	cQuery 			+= "     AND VRL.VRL_PEDIDO = '" + VRJ->VRJ_PEDIDO + "' "
	cQuery 			+= "     AND VRL.D_E_L_E_T_ = ' ' "

	cQuery 			+= CRLF + " ORDER BY VRL.VRL_E1PARC "	

	dbUseArea( .T.	,"TOPCONN"	,TcGenQry( ,, cQuery )	,cAliasAux ,.F.	,.T. )

	SE1->(dbSetOrder(1))
	SA1->(DbSetOrder(1))
	SA3->(DbSetOrder(1))
	SE4->(DbSetOrder(1))
	SED->(DbSetOrder(1))
	
	Do While (cAliasAux)->( !EOF() )

		if (cAliasAux)->VRL_E1PREF == "PVM"

			SE1->( DbGoTo( (cAliasAux)->RECSE1) )

			aXblqPgt	:= {}

			//Posiciona no cliente para pegar o nome
			If SA1->( MsSeek( FWxFilial("SA1") + VRJ->VRJ_CODCLI + VRJ->VRJ_LOJA ) )
				
				cXHist := "FATURAMENTO REF. NF NUM: " + Alltrim(SE1->E1_NUM ) + "/" + Alltrim(SE1->E1_PREFIXO) + " - EMISSAO: " + dToc(SE1->E1_EMISSAO) + " - CLIENTE: " + AllTrim(SA1->A1_NOME)
			
				//Posiciona no vendedor para pegar o nome
				If SA3->(MsSeek(FWxFilial("SA3")+ VRJ->VRJ_CODVEN ))
					cXVend1 := SA3->A3_NOME  
				EndIf 

				//Posiciona na condição de pagamento para pegar a forma de pagamento 
				//e depois buscar a regra de bloqueio de pagamento na Z08  
				If SE4->( MsSeek( FWxFilial("SE4")+ (cAliasAux)->VRL_XFORPA ) )

					cXForma := SE4->E4_XFORMA
					//Posiciona na natureza para pegar o tipo de documento e 
					//depois buscar a regra de bloqueio de pagamento na Z08

					If SED->(MsSeek(FWxFilial("SED")+ SE1->E1_NATUREZ)) .And. !Empty(cXForma)

						cTpCaoa     := SED->ED_XTIPO

						aXblqPgt    := u_BuscaZ08(	cTpCaoa			,;
													cXForma			,;
													SE1->E1_FILIAL	,;
													.T.				 ;	//Quando .F. determina geração pelo campo Z08_GERBCO / [.T. ATUALIZA se encontrar na Z08]
												  )

					EndIf

				EndIf 
				
			EndIf  						

			RecLock('SE1',.f.)
	
				SE1->E1_XCHASSI := (cAliasAux)->VRK_CHASSI
				SE1->E1_XTPSAP  := cTpCaoa
				SE1->E1_XVEND   := cXVend1
				SE1->E1_HIST    := cXHist
	
				If Len(aXblqPgt) > 0
	
					If !Empty(aXblqPgt[1]) 
	
						SE1->E1_XCONVEN     := aXblqPgt[1]
						SE1->E1_XBANCO      := aXblqPgt[2]
						SE1->E1_XAGENCIA    := aXblqPgt[3]
						SE1->E1_XNUMCON     := aXblqPgt[4]
						SE1->E1_XDVCTA      := aXblqPgt[5]
						SE1->E1_XCARCOB     := aXblqPgt[6]
						SE1->E1_XSUBCON     := aXblqPgt[7]
						SE1->E1_XBLQREC     := " "
	
					EndIf 
	
				Else
					
					SE1->E1_XBLQREC := "A"
	
				EndIf   
	
			SE1->( MsUnlock() )
			
		Endif

		(cAliasAux)->( DbSkip() )
	EndDo

	(cAliasAux)->( DbCloseArea() ) 

	FWRestArea( aAreaSE1	)
	FWRestArea( aAreaSA1	)
	FWRestArea( aAreaSA3	)
	FWRestArea( aAreaSE4	)
	FWRestArea( aAreaSED	)
	FWRestArea( aArea		)

Return( Nil )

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
