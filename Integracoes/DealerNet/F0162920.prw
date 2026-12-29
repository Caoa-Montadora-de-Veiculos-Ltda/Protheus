#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} F0162920
			Integrações Dealernet
			array de intes para os Lançamentos Contábeis Partida Simples [CTBA102] 

			NTIPO	- Determina o tipo de integração que esta consumindo a User Function
					    1	- Contas a Receber
					    2	- Lançamento / Fechamento Caixa
					    3	- Contas a Pagar
					    4 	- Contábil			
        			
@type 		User Function
@author 	Alexandre Caetano
@since 		19/03/2026
@version 	12.1.2410
@param 		nTipo		,numeric 	,Tipo do Movimento Contábil			
            aItensCTB   ,array      ,Itens do msexecauto

@return 	aRet		,array		,[1]=.t./.f.
									,[2]=Mensagem
/*/
User Function F0162920( nTipo	    as numeric 		,;                        
					 	aItensCTB	as array	 	,;
                        cContaCTBD  as character    ,;
                        cTpCaixa    as character    ,;                        
                        nTpLanc     as numeric      ,;
                        lEstorno    as logical       ;
					   )
	Local aRetCTB           as array
	Local cTxtOri           as character
	Local cContaD           as character
	Local cContaC           as character
	Local cItemD            as character
	Local cItemC            as character
	Local cClVlD            as character
	Local cClVlC            as character
	Local cCCD	            as character
	Local cCCC	            as character
    Local cMsgRet           as character
    Local cDC               as character 
    Local cLinCTB           as character   
    Local cHist             as character
	Local nValor            as numeric	
    Local lCtbOK            as logical
    Local cXredea           as characater

    Default cContaCTBD      := ""
    Default lEstorno        := .F.
    lCtbOK                  := .F.

	If nTipo == 1		//CONTAS A RECEBER	

        lCtbOK      := .T.
		cTxtOri		:= "Dealernet P45 - " + FWTimeStamp(2)		        
		aRetCTB		:= {}		
        cAT01DB     := P45->P45_NUMDOC
        cAT01CR     := SA1->A1_COD + "/" + SA1->A1_LOJA
        cAT02DB     := ""
        cAT02CR     := ""//P45->P45_PLACA
        cAT03CR     := P45->P45_NUMATR
        cHist       := iif( ZZT->ZZT_MOTOPE == "2"  ,"EST. ","") + "NF-" + Alltrim( P45->P45_NUMDOC ) + "|CLI-" + SA1->A1_COD + "/" + SA1->A1_LOJA + "-" + SA1->A1_NOME
        cXredea     := P45->P45_ID

        cEmpOriCTB  := P45->P45_EMPORI
        cFilOriCTB  := P45->P45_FILORI
        
		if P45->P45_VLRPAG > 0	//Valor Positivo [Débito ]
			            
            if ZZT->ZZT_MOTOPE  == "1" 

                cContaC	:= ""			
                nValor	:= Abs(P45->P45_VLRPAG)
                cItemC 	:= ""
                cItemD 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") )
                cClVlC	:= ""
                cClVlD	:= Padr( /*P45->P45_CUSTO*/ P45->P45_CLUCRO     ,GetSX3Cache("CT2_CLVLDB"   ,"X3_TAMANHO")  )
                cCCC	:= ""
                cCCD	:= ""   
                cContaD	:= cContaCTBD
                cDC     := "1"
                cAT02DB := iif(Empty(P45->P45_CHASSI), U_fGetChass(P45->P45_NUMATR), P45->P45_CHASSI)

            Else

                cContaD	:= ""
			    nValor	:= Abs(P45->P45_VLRPAG)
			    cItemC 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  )
			    cItemD 	:= ""		
			    cClVlC	:= Padr( /*P45->P45_CUSTO*/ P45->P45_CLUCRO     ,GetSX3Cache("CT2_CLVLCR"   ,"X3_TAMANHO")  )
			    cClVlD	:= ""	 
			    cCCC	:= ""
			    cCCD	:= ""			
                cContaC	:= cContaCTBD
                cDC     := "2"
                cAT02DB := iif(Empty(P45->P45_CHASSI), U_fGetChass(P45->P45_NUMATR), P45->P45_CHASSI)

            Endif

		Else					//Valor Negativo [Crédito]
						
            if ZZT->ZZT_MOTOPE == "1" 

                cContaD	:= ""
                nValor	:= Abs(P45->P45_VLRPAG)
                cItemC 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  )
                cItemD 	:= ""		
                cClVlC	:= Padr( /*P45->P45_CUSTO*/ P45->P45_CLUCRO     ,GetSX3Cache("CT2_CLVLCR"   ,"X3_TAMANHO")  )
                cClVlD	:= ""	 
                cCCC	:= ""   
                cCCD	:= ""			
                cContaC	:= cContaCTBD
                cDC     := "2"
                cAT02CR := iif(Empty(P45->P45_CHASSI), U_fGetChass(P45->P45_NUMATR), P45->P45_CHASSI)

            Else

                cContaC	:= ""			
                nValor	:= Abs(P45->P45_VLRPAG)
                cItemC 	:= ""
                cItemD 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") )
                cClVlC	:= ""
                cClVlD	:= Padr( /*P45->P45_CUSTO*/ P45->P45_CLUCRO     ,GetSX3Cache("CT2_CLVLDB"   ,"X3_TAMANHO")  )
                cCCC	:= ""
                cCCD	:= ""   
                cContaD	:= cContaCTBD
                cDC     := "1"
                cAT02CR := iif(Empty(P45->P45_CHASSI), U_fGetChass(P45->P45_NUMATR), P45->P45_CHASSI)

            Endif            

		Endif

    Elseif nTipo == 2   //CAIXA

        lCtbOK      := .T.
		cTxtOri		:= "Dealernet P46 - " + FWTimeStamp(2)		        
		aRetCTB		:= {}		
        cAT01DB     := P46->P46_NUMDOC
        cAT01CR     := ""
        cAT02DB     := ""
        cAT02CR     := ""
        cAT03CR     := ""
        cHist       := iif(Alltrim(cTpCaixa) == "LC","LANCAMENTO CAIXA / DOC: "+Alltrim(P46->P46_NUMDOC),"FECHAMENTO CAIXA - DATA: "+DTOC(P46->P46_DATA)+" / VALOR: "+Alltrim(Transform(P46->P46_VLRDOC, "@E 999,999,999.99")))
        cXredea     := P46->P46_ID

        cEmpOriCTB  := ""
        cFilOriCTB  := ""

        If Alltrim(cTpCaixa) == "LC" //Lancamento caixa

            IF !(lEstorno)

                if nTpLanc == 1	// [Débito]  
                                            
                    cContaD := cContaCTBD 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemD  := Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") ) 
                    cClVlD  := Padr( P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB"   ,"X3_TAMANHO")  ) 
                    cCCD    := "" 
                    cDC     := "1" 

                Elseif nTpLanc == 2 // [Credito]
                        
                    cContaC := Posicione("SED", 1, xFilial("SED") + "10108","ED_CONTA") 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemC  := Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  ) 
                    cClVlC  := Padr( P46->P46_CUSTO, GetSX3Cache("CT2_CLVLCR"   ,"X3_TAMANHO")  ) 
                    cCCC    := "" 
                    cDC     := "2" 

                Endif

            Else //Estorno

                cHist       := "ESTORNO LANCAMENTO CAIXA / DOC: "+Alltrim(P46->P46_NUMDOC)

                if nTpLanc == 1	// [Débito]  
                                            
                    cContaD := Posicione("SED", 1, xFilial("SED") + "10108","ED_CONTA") 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemD  := Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  )  
                    cClVlD  := Padr( P46->P46_CUSTO, GetSX3Cache("CT2_CLVLCR"   ,"X3_TAMANHO")  )  
                    cCCD    := "" 
                    cDC     := "1" 

                Elseif nTpLanc == 2 // [Credito]
                        
                    cContaC := cContaCTBD 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemC  := Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") ) 
                    cClVlC  := Padr( P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB"   ,"X3_TAMANHO")  ) 
                    cCCC    := "" 
                    cDC     := "2" 

                Endif

            Endif

        Elseif Alltrim(cTpCaixa) == "CX" //Fechamento caixa

            IF !(lEstorno)

                if nTpLanc == 1	// [Débito]

                    cContaD := P46->P46_CCTRAN 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemD  := Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") )
                    cClVlD  := iif(Empty(P46->P46_CUSTO), Alltrim( SuperGetMV( "FS_CLVLDB" ,.F. ,"1000")  ), Padr(P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) )
                    cCCD    := "" 
                    cDC     := "1"

                Elseif nTpLanc == 2 // [Credito]
                
                    cContaC := P46->P46_CODRAZ 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemC  := Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  ) 
                    cClVlC  := iif(Empty(P46->P46_CUSTO), Alltrim( SuperGetMV( "FS_CLVLCR" ,.F. ,"1000")  ), Padr(P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) )
                    cCCC    := "" 
                    cDC     := "2"

                Endif

            Else //Estorno

                cHist       := "ESTORNO FECHAMENTO CAIXA - DATA: "+DTOC(P46->P46_DATA)+" / VALOR: "+Alltrim(Transform(P46->P46_VLRDOC, "@E 999,999,999.99"))

                if nTpLanc == 1	// [Débito]

                    cContaD := P46->P46_CODRAZ 
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemD  := Padr( Alltrim( SuperGetMV( "FS_DLRNETT"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMC"   ,"X3_TAMANHO")  ) 
                    cClVlD  := iif(Empty(P46->P46_CUSTO), Alltrim( SuperGetMV( "FS_CLVLCR" ,.F. ,"1000")  ), Padr(P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) )
                    cCCD    := "" 
                    cDC     := "1"

                Elseif nTpLanc == 2 // [Credito]
                
                    cContaC := P46->P46_CCTRAN  
                    nValor  := Abs(P46->P46_VLRDOC) 
                    cItemC  := Padr( Alltrim( SuperGetMV( "FS_DLRNETS"    ,.F.   ,"OU") )   ,GetSX3Cache("CT2_ITEMD"   ,"X3_TAMANHO") ) 
                    cClVlC  := iif(Empty(P46->P46_CUSTO), Alltrim( SuperGetMV( "FS_CLVLDB" ,.F. ,"1000")  ), Padr(P46->P46_CUSTO, GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) ) 
                    cCCC    := "" 
                    cDC     := "2"

                Endif

            Endif
        Endif   
    
    Elseif nTipo == 3 //Conciliação financeira - cartoes

        lCtbOK      := .T.
		cTxtOri		:= "Conci. finan. P14 - " + FWTimeStamp(2)		        
		aRetCTB		:= {}		
        cAT01DB     := SE1->E1_NUM
        cAT01CR     := SE1->E1_CLIENTE + "/" + SE1->E1_LOJA
        cAT02DB     := ""
        cAT02CR     := ""
        cAT03CR     := ""
        cHist       := "Conciliação financeira - "+ IIF(nTpLanc == 3,"SITEF","POS") + " NSU: "+Alltrim(SE1->E1_NSUTEF)
        cEmpOriCTB  := ""
        cFilOriCTB  := ""
            
		if nTpLanc == 1	// [Débito]

            cContaD	:= cContaCTBD
		    nValor	:= Abs(SE1->E1_VALOR)
			cItemD 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETS" ,.F. ,"OU")   ) ,GetSX3Cache("CT2_ITEMD" , "X3_TAMANHO") )		
			cClVlD  := Padr( Alltrim( SuperGetMV( "FS_CLVLDB"  ,.F. ,"1000") ) ,GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) 
			cCCD	:= Padr( Alltrim( SuperGetMV( "FS_CCONCI"  ,.F. ,"1000") ) ,GetSX3Cache("CT2_CCD"   , "X3_TAMANHO")  )
            cDC     := "1"
            cAT02DB := "Conciliação financeira - Debito"

         Elseif nTpLanc == 2 // [Credito]

            cContaC	:= cContaCTBD
			nValor	:= Abs(SE1->E1_VALOR)
			cItemC 	:= Padr( Alltrim( SuperGetMV( "FS_DLRNETT" ,.F. ,"OU")   ) ,GetSX3Cache("CT2_ITEMD" , "X3_TAMANHO") )		
			cClVlC	:= Padr( Alltrim( SuperGetMV( "FS_CLVLCR"  ,.F. ,"1000") ) ,GetSX3Cache("CT2_CLVLDB", "X3_TAMANHO")  ) 
			cCCC	:= Padr( Alltrim( SuperGetMV( "FS_CCONCI"  ,.F. ,"1000") ) ,GetSX3Cache("CT2_CCD"   , "X3_TAMANHO")  )
            cDC     := "2"
            cAT02DB := "Conciliação financeira - Credito"

         endif 
                   
	Endif

    cLinCTB = Strzero( Len(aItensCTB)+1    ,3 ,0 )

    if lCtbOK
        
        aAdd(aItensCTB  ,{  {"CT2_FILIAL"       ,FWxFilial("CT2")   ,NIL    }   ,;
                            {"CT2_LINHA"      	,cLinCTB            ,NIL	}	,;
                            {"CT2_MOEDLC"      	,"01"          		,NIL	}	,;
                            {"CT2_DC"          	,cDC          		,NIL	}	,;
                            {"CT2_DEBITO"      	,cContaD   			,NIL	}	,;
                            {"CT2_CREDIT"      	,cContaC   			,NIL	}	,;
                            {"CT2_VALOR"      	,nValor          	,NIL	}	,;                               
                            {"CT2_ORIGEM"     	,cTxtOri   			,NIL	}	,;
                            {"CT2_HP"          	,""           		,NIL	}	,;
                            {'CT2_CONVER'       ,"15555"            ,NIL    }   ,;                 
                            {"CT2_HIST"       	,cHist   	        ,NIL	} 	,;				   
                            {"CT2_CCD"      	,cCCD   			,NIL	}	,;
                            {"CT2_CCC"      	,cCCC          		,NIL	}	,;
                            {"CT2_ITEMD"      	,cItemD   			,NIL	}	,;
                            {"CT2_ITEMC"      	,cItemC          	,NIL	}	,;
                            {"CT2_CLVLDB"     	,cClVlD   			,NIL	}	,;
                            {"CT2_CLVLCR"       ,cClVlC          	,NIL	}	,;                 
                            {"CT2_TPSALD"       ,"1" 				,NIL	} 	,; 
                            {"CT2_EMPORI"       ,cEmpOriCTB			,NIL	} 	,;
                            {"CT2_FILORI"      	,cFilOriCTB			,NIL	} 	,;                               
                            {"CT2_AT01DB"      	,cAT01DB			,NIL	} 	,;    
                            {"CT2_AT01CR"      	,cAT01CR			,NIL	} 	,;    
                            {"CT2_AT02DB"      	,cAT02DB			,NIL	} 	,;    
                            {"CT2_AT02CR"      	,cAT02CR			,NIL	} 	,;    
                            {"CT2_AT03CR"      	,cAT03CR			,NIL	}   ,;    
                            {"CT2_XREDEA"      	,cXredea   			,NIL	}    ;
                        } 													     ;
            )       

            aAdd( aRetCTB	,.T.)	
            aAdd( aRetCTB	,"" )     
    
    Else

        cMsgRet	:= 	"Falha no Lançamento Contábil"				                            + CRLF + CRLF			+;
                    "Tipo contábil não previsto para processamento - "  + cValtoChar(nTipo) + CRLF

        aAdd( aRetCTB	,.F.    )	
        aAdd( aRetCTB	,cMsgRet)

    Endif

Return(aRetCTB)
/*/{Protheus.doc} F0162921
			Integrações Dealernet
			Gera Lançamentos Contábeis Partida Simples [CTBA102] 

			NTIPO   - Determina o tipo de integração que esta consumindo a User Function
					    1	- Contas a Receber
					    2	- Lançamento / Fechamento Caixa
					    3	- Contas a Pagar
					    4 	- Contábil

@type 		User Function
@author 	Alexandre Caetano
@since 		19/03/2026
@version 	12.1.2410
@param 		nTipo		,numeric 	,Tipo do Movimento Contábil
		
@return 	aRet		,array		,[1]=.t./.f.
									,[2]=Mensagem
/*/
User Function F0162921( nTipo       as numeric      ,;
                        aItensCTB   as array        ,;  
                        cLoteCTB    as character    ,;
                        dDateLc     as date          ;
                      )
    Local aCab                      as array   
    Local aLogAuto                  as array
    Local aRetCTB                   as array
	Local nAux						as numeric    
    Local cMsgRet                   as character    
    Local dDiaHum                   as date 
    Local nOpcCtb                   as numeric  
    Local lOK                       as logical
    Local cTpCtb                    as character
    Local cIDRetDeal                as character
        
    Private lMsHelpAuto 	        := .T.
	Private lAutoErrNoFile 	        := .T.
	Private lMsErroAuto 	        := .F.

    Default dDateLc                 := dDataBase	

    dDiaHum                         := CtoD( "01/01/" + Alltrim( Str( Year(dDataBase) ) ) )
    aRetCTB                         := {.F. ,"" ,"" ,""}
    aCab                            := {}
    cMsgRet                         := ""
    lOK                             := .T.

    If nTipo == 1   //CONTAS A RECEBER

        nOpcCtb     := 3 
        cTpCtb      := iif( ZZT->ZZT_MOTOPE == "1"  ,"I" ,iif(ZZT->ZZT_MOTOPE == "2" ,"C"    ,"" )  ) 

        cIDRetDeal  := U_F0162922( nTipo    ,cTpCtb ) 
    
    Elseif  nTipo == 2 //LANÇAMENTO DE CAIXA
        
        nOpcCtb     := 3
    
     Elseif  nTipo == 3 //CONCILIADOR DE CARTAO
        
        nOpcCtb     := 3

    Else
        //FALHA
        lOK         :=.F.
    Endif


    if lOK
        aAdd(aCab,  {"DDATALANC"     	,dDateLc        	,NIL	} )			
        aAdd(aCab,  {"CLOTE"        	,cLoteCTB       	,NIL	} )
        aAdd(aCab,  {"CPADRAO"      	,""               	,NIL	} )
        aAdd(aCab,  {"NTOTINF"      	,0                	,NIL	} )
        aAdd(aCab,  {"NTOTINFLOT"   	,0                	,NIL	} )

        aItensCTB 	:= FWVetByDic( aItensCTB    ,"CT2"    ,.T. )

        if nOpcCtb > 0

            MSExecAuto({ |x, y,z| CTBA102( x,y,z)}	,aCab ,aItensCTB	,nOpcCtb )

            If lMsErroAuto 
                aLogAuto := GetAutoGRLog()
                cMsgRet  := "Falha na execução da Rotina Automática - CTBA102 " + CRLF + CRLF
            
                //Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
                For nAux := 1 To Len(aLogAuto)
                    cMsgRet += aLogAuto[nAux] + CRLF
                Next

                cMsgRet	+= CRLF + CRLF + "PROCESSO ABORTADO!"

                fErase(NomeAutoLog())

                aRetCTB[1]  := .F.
                aRetCTB[3]  := ""
                aRetCTB[4]  := ""
                
                
            Else					

                cMsgRet	:= 	"Lançamento Contábil Realizado com Sucesso"				+ CRLF + CRLF			+;				
                            "FILIAL - "		+ Alltrim( FWxFilial("CT2") )			+ " | " 				+;
                            "LOTE CTB - "	+ cLoteCTB								+ " | "					
                            
                aRetCTB[1]  :=  .T.
                aRetCTB[3]  :=  CT2->CT2_FILIAL         +; 
                                DTOS( CT2->CT2_DATA )   +; 
                                CT2->CT2_LOTE           +; 
                                CT2->CT2_SBLOTE         +; 
                                CT2->CT2_DOC            +; 
                                CT2->CT2_EMPORI         +; 
                                CT2_FILORI                 
                aRetCTB[4]  := cIDRetDeal

            Endif

        Else

            cMsgRet	:= 	"Falha na execução da Rotina Automática - CTBA102 "         + CRLF + CRLF +;			
                        "Motivo de Processamento inválido"                          + CRLF + CRLF +; 
                        "PROCESSO ABORTADO!"

            aRetCTB[1]  := .F.
            aRetCTB[3]  := ""
            aRetCTB[4]  := ""
            
        Endif

    Endif

    aRetCTB[2]  := cMsgRet
        
Return(aRetCTB)
/*/{Protheus.doc} F0162922
			Integrações Dealernet
			Gera ID de retorno TOTVS para retorno Dealernet

			NTIPO   - Determina o tipo de integração que esta consumindo a User Function
					    1	- Contas a Receber
					    2	- Lançamento / Fechamento Caixa
					    3	- Contas a Pagar
					    4 	- Contábil

@type 		User Function
@author 	Alexandre Caetano
@since 		01/04/2026
@version 	12.1.2410
@param 		nTipo		,numeric 	,Tipo do Movimento Contábil
		
@return 	cIDRetDeal	,character  ,Código de Retorno									
/*/
User Function F0162922( nTipo   as numeric      ,;
                        cTpCtb  as character     ;
                     )
    Local cIDRetDeal    as character
    Local cAliasAux     as character

    If nTipo == 1   //Contas a Receber

        cAliasAux   := GetNextAlias()
        BeginSQL Alias cAliasAux

            SELECT  MAX( P45_IDRET ) AS MAXIDRET

            FROM    %table:P45% P45

            WHERE   P45_FILIAL = %xFilial:P45%
                AND SUBSTR( P45_IDRET  ,1  ,1 ) = %exp:cTpCtb%
                //AND P45.%notdel%

        EndSQL
                
        If Empty( (cAliasAux)->MAXIDRET )
            cIDRetDeal  := cTpCtb + "000000001"
        Else
            cIDRetDeal  := cTpCtb + Soma1( Substr( (cAliasAux)->MAXIDRET   ,2 ) )
        Endif

        (cAliasAux)->( dbCloseArea() )

    Endif

Return(cIDRetDeal)
