#Include "TOTVS.ch"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE "TOPCONN.CH"

User Function xPrcZ07( 	lJob		as logical		,;
						aBanco		as array		,;
						cFSOcorAlt	as character	,;
						cFSOcorExc	as character	,;																		
						aItensCTB	as array		 ;
					  )	

	Local aRet		:= {}
	
	Default lJob	:= .t.
	
	if lJob
		aRet := xPrcZ07( aBanco	,cFSOcorAlt	,cFSOcorExc		,aItensCTB  )
	Else
		MsAguarde({ || aRet := xPrcZ07( aBanco	,cFSOcorAlt	,cFSOcorExc		,aItensCTB	 ) }	,"Aguarde..."	,"Processando Registros...")
	Endif

	if !aRet[1] .and. !IsBlind() 
		msgAlert( aRet[2]	,"Atenção")
	Endif

Return(aRet)
/*/{Protheus.doc} xPrcZ07
			Função utilizada para gravar a natureza e o banco de adiantamento.
@type 		static function
@author 	TOTVS
@since 		01/05/2025
@version 	12.1.2410
@history	22/12/2026; Wanderley M Silva; Chamado 001078 - cancelamento marcado (E1_INSTR1 02 + Z20 7) aciona o envio imediato da CAOA68 (U_C68CANIM).
/*/
Static Function xPrcZ07(	aBanco		as array		,;
							cFSOcorAlt	as character	,;
							cFSOcorExc	as character	,;														
							aItensCTB	as array		 ;
						)	
	Local cNaturez 			:= ""	
	Local cCGC     			:= GetCGC()
	Local dVencTit 			:= P45->P45_VENC
	Local dVencRea			:= DataValida( dVencTit	,.T. )
	Local nAux     			:= 0
	Local cCredit  			:= ""	
	Local oZ08     	
	Local cCodRaz 			:= P45->P45_CODESP
	Local cChaveSE1			:= ""
	Local cAvisoSE1			:= ""
	Local aRet				:= {}
	Local cTpSE1			:= ""
	Local nPos1				:= 0
	Local cE1Num			:= ""
	Local cE1Pre			:= ""	
	Local nOpc				:= 0
	Local cAliasZZU			:= ""	
	Local aLogAuto			:= ""	
	Local cLogTxt 			:= ""
	Local dVenctoOld 		:= CtoD( Space(8) )
	Local aTitSE1 			:= {}	
	Local cStatPRC			:= ""
	Local cStatP45			:= ""
	Local cE1Parc			:= ""
	Local cParcSE1			:= ""
	Local cBordero			:= ""
	Local cPortado			:= ""	
	Local aRetCTB			:= {}
	Local cContaCTBD		:= ""
	Local aRetZE8			:= {}
	Local cCodEsp           := P45->P45_CODESP
	Local aVarTmp           := {}
	Local nAperg            := 0
	Local cChassi           := ""
	Local cCodBlqFin        := ""
	Local cRegCont          := ""
	Local lGerRem           := .F.
	Local nRecCanc          := 0	//Chamado 001078 - titulo marcado para o cancelamento imediato
	
	Private cMsgRet         := ""
	Private cStatCanc       := ""
	Private lInclui         := .T.
	Private lMsHelpAuto 	:= .T.
	Private lAutoErrNoFile 	:= .T.
	Private lMsErroAuto 	:= .F.	

	//Localiza dados na ZZU
	cAliasZZU	:= GetNextAlias()

	BeginSQL Alias cAliasZZU

		SELECT 	ZZU.R_E_C_N_O_ AS RECZZU
		FROM 	%table:ZZU% ZZU
		WHERE 	ZZU_FILIAL 		= %xfilial:ZZU%
			AND	ZZU_CONTA		= %exp:P45->P45_CTBRAZ%
			AND ZZU.%notdel%

	EndSQL

	If (cAliasZZU)->( EoF() )
	
		if P45->P45_TPLIN == "1" .AND. Alltrim(cCodEsp) <> "F" //Dado contábil - Memo nao gera contabil

			//INCLUSÃO ZZT_MOTOPER = 1 / CANCELAMENTO ZZT_MOTOPER = 2 / ZZT_STAPRC = AGURDANDO REMESSA
			If ZZT->ZZT_MOTOPER == "1"	.or. ZZT->ZZT_MOTOPER == "2" .AND. ZZT->ZZT_STAPRC <> "Z" 

				aRetZE8		:= BuscaZE8()
				cNaturez	:= aRetZE8[1]

				cContaCTBD  := iif(Empty(P45->P45_CGC), Padr( P45->P45_CTBRAZ    ,GetSX3Cache("CT2_CREDIT"   ,"X3_TAMANHO")), SA1->A1_CONTA)

				aRet	    := U_F0162920( 1 ,aItensCTB , cContaCTBD  )
				
			Else

				aAdd( aRet	,.t.	)		//Sucesso / Falha
				aAdd( aRet	,""		)		//Mensagem

			Endif

			cStatP45 := IIF(aRet[1],"S","E")
			cStatPRC := IIF(aRet[1],"1","9")
			cRegCont := IIF(aRet[1],"Registro Contabil incluido com sucesso !!","Falha ao incluir o Registro Contabil !!")

			GrvP45(	cStatP45, cStatPRC, cRegCont, cChaveSE1 )
			
			Return( aRet )
			
		Endif

		IF (P45->P45_VLRPAG < 0)
			cTpSE1 	:= "NCC"
		Else
			cTpSE1 	:= "NF"
		EndiF
		
		cTipo 	:= P45->P45_TIPO
		cCredit := ""

	Else

		ZZU->( dbGoTo( (cAliasZZU)->RECZZU ) )

		cTpSE1  := fGetTpSe1()
		cCredit := U_fGetConta(ZZU->ZZU_CONTA)
		cTipo 	:= ZZU->ZZU_TIPO		
		cCodRaz	:= ZZU->ZZU_CODRAZ

	Endif

	(cAliasZZU)->( dbCloseArea() )
	//-----------------------------------

	If ZZT->ZZT_MOTOPER == "1"	//INCLUSÃO MOTIVO = 1

		lInclui := fCheckZZT(ZZT->ZZT_EMP,ZZT->ZZT_FIL,ZZT->ZZT_DIVIS,ZZT->ZZT_NUMDOC,ZZT->ZZT_IDLOTE,ZZT->ZZT_MOTOPE, ZZT->(Recno()),@cMsgRet,@cStatCanc)
  
		IF lInclui

			aRetZE8		:= BuscaZE8()
			cNaturez	:= aRetZE8[1]
			cContaCTBD	:= iif(Empty(P45->P45_CGC), Padr( P45->P45_CTBRAZ    ,GetSX3Cache("CT2_CREDIT"   ,"X3_TAMANHO")), SA1->A1_CONTA)

			//Se tipo especial verifico o de/para de contas contabeis
			If !Empty(P45->P45_TIPO)
				cContaCTBD := U_fGetConta(cContaCTBD)
			Endif

			If Empty(cCGC) .or. Empty(cNaturez) .or. (Empty(cContaCTBD) .AND. Alltrim(cCodEsp) <> "F" )

				if Empty( cCGC )
					cAvisoSE1	:= 	"Não encontrado CGC para este documento" 			+ CRLF + CRLF 
				Endif

				if Empty( cNaturez )
					cAvisoSE1	+= 	"Não encontrado NATUREZA para este documento" 		+ CRLF + CRLF 
				Endif

				if Empty( cContaCTBD )
					cAvisoSE1	+= 	"Não encontrado Conta Débito para este documento"	+ CRLF + CRLF 
				Endif

				cAvisoSE1	+= "PROCESSO ABORTADO!"

				cStatP45	:= "E"
				cStatPRC	:= "9"

			Else

				nPos1	:= At( "/"	,Alltrim(P45->P45_NUMDOC) )	
				cE1Num	:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,1				,( nPos1 - 1 )	)	,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO") )
				cE1Pre	:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,(nPos1 + 1)					)	,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO") )
				
				cParcSE1   := PadR( P45->P45_PARCEL	,GetSX3Cache( "E1_PARCELA"	,"X3_TAMANHO")	)
				cChassi    := IIF(Empty(P45->P45_CHASSI), U_fGetChass(P45->P45_NUMATR), P45->P45_CHASSI)			

				IF Alltrim(P45->P45_CODESP) == "F" .AND. Alltrim(cTipo) == "TED" .AND. Empty(P45->P45_CHAVER)
					cCodBlqFin := "A"
				Else
					IF Alltrim(P45->P45_CODESP) == "F" .OR. !Empty(cCodRaz) .OR. !Empty(P45->P45_CHAVER)
						cCodBlqFin := " "	
					else
						cCodBlqFin := "A"
					Endif
				Endif				

				aTitSE1 :=	{	{ "E1_PREFIXO" 	,cE1Pre					,Nil }	,;
								{ "E1_NUM"     	,cE1Num       			,Nil }	,;
								{ "E1_PARCELA" 	,cParcSE1 				,Nil }	,;
								{ "E1_TIPO"    	,cTpSE1                 ,Nil }	,;
								{ "E1_XTPSAP"  	,P45->P45_TPDOC         ,Nil }	,;
								{ "E1_FILIAL"  	,xFilial("SE1")         ,Nil }	,;
								{ "E1_NATUREZ" 	,cNaturez               ,Nil }	,;
								{ "E1_XCHASSI" 	,cChassi        		,Nil }	,;
								{ "E1_XNUMATR" 	,P45->P45_NUMATR        ,Nil }	,;
								{ "E1_XREFER"  	,P45->P45_NUMDOC        ,Nil }	,;
								{ "E1_XFORMA"  	,cTipo            	   	,Nil }	,;
								{ "E1_XCGC"    	,SA1->A1_CGC            ,Nil }	,;
								{ "E1_XPLACA"  	,P45->P45_PLACA         ,Nil }	,;
								{ "E1_XCODRAZ" 	,cCodRaz                ,Nil }	,;
								{ "E1_NUMBCO"  	,P45->P45_CHAVER        ,Nil }	,;
								{ "E1_HIST"    	,P45->P45_HSTCNS        ,Nil }	,;
								{ "E1_XHIST2"  	,P45->P45_HIST          ,Nil }	,;					
								{ "E1_CLIENTE" 	,SA1->A1_COD            ,Nil }	,;
								{ "E1_LOJA"    	,SA1->A1_LOJA           ,Nil }	,;
								{ "E1_XVEND"   	,P45->P45_VEND          ,Nil }	,;
								{ "E1_XCONPAG" 	,P45->P45_CODPG         ,Nil }	,;
								{ "E1_EMISSAO" 	,P45->P45_DTLANC        ,Nil }	,;
								{ "E1_VENCTO"  	,dVencTit               ,Nil }	,;
								{ "E1_XEMP"    	,P45->P45_EMP           ,Nil }	,;
								{ "E1_XDIVIS"  	,P45->P45_DIVIS         ,Nil }	,;
								{ "E1_XFIL"    	,P45->P45_FIL           ,Nil }	,;
								{ "E1_CREDIT"  	,cCredit                ,Nil }	,;
								{ "E1_VENCREA" 	,dVencRea			   	,Nil }	,;
								{ "E1_VALOR"   	,Abs(P45->P45_VLRPAG)   ,Nil }	,;
								{ "E1_ORIGEM"  	,"FINA040" 		        ,Nil }	,;
								{ "E1_CLVL"  	,P45->P45_CUSTO		    ,Nil } 	,;
								{ "E1_XIDP45"  	,P45->P45_ID			,NIL }	,;
								{ "E1_EMPORI"	,P45->P45_EMPORI		,Nil }	,;
								{ "E1_LA"	    ,"S"         			,Nil }	,;
								{ "E1_XBLQREC"  ,cCodBlqFin         	,Nil }	,;
								{ "E1_XIDEXTE"  ,P45->P45_IDEXTE       	,Nil }	,;
								{ "E1_FILORI"	,P45->P45_FILORI		,Nil }   ;
							}	

				If P45->P45_CODESP == "F" .or. !Empty( P45->P45_CHAVER )
				
					oZ08 := GetZ08Obj()

					aAdd( aTitSE1	,{"E1_XBANCO"  	,oZ08["Z08_BCO"]   														,Nil } )						
					aAdd( aTitSE1	,{"E1_XAGENCI" 	,oZ08["A6_AGENCIA"]														,Nil } )
					aAdd( aTitSE1	,{"E1_XNUMCON" 	,oZ08["A6_NUMCON"] 														,Nil } )
					aAdd( aTitSE1	,{"E1_XDVCTA"  	,oZ08["A6_DVCTA"]  														,Nil } )
					aAdd( aTitSE1	,{"E1_XCONDPAG"	,oZ08["Z08_TPPAG"] 														,Nil } )
					aAdd( aTitSE1	,{"E1_XCONVEN" 	,oZ08["Z08_TPPAGD"]														,Nil } )
					aAdd( aTitSE1	,{"E1_XCARCOB" 	,oZ08["Z08_CONVEN"]														,Nil } )						
					aAdd( aTitSE1	,{"E1_XSUBCON" 	,oZ08["Z08_SUBCON"]														,Nil } )						

				Endif

				If cTipo == "RA" .AND. Len(aBanco) >= 3
					aAdd( aTitSE1	,{ "CBCOAUTO"    ,aBanco[1]           													,NIL } )
					aAdd( aTitSE1	,{ "CAGEAUTO"    ,aBanco[2]           													,NIL } )
					aAdd( aTitSE1	,{ "CCTAAUTO"    ,aBanco[3]           													,NIL } )
				Endif

				//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO
				cChaveSE1	:= 	FWxFilial("SE1")						 								+ 	;
								PadR( cE1Pre			,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO")	)	+	;
								PadR( cE1Num			,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO")	)	+	;
								PadR( cParcSE1			,GetSX3Cache( "E1_PARCELA"	,"X3_TAMANHO")	)	+	;
								PadR( cTpSE1			,GetSX3Cache( "E1_TIPO"		,"X3_TAMANHO")	)			
				
				nOpc	:= 3

				//Armazena as Perguntas FIN040
				Pergunte("FIN040",.F.)

				aVarTmp	:= {MV_PAR01,MV_PAR02,MV_PAR03}

				//Altera as Perguntas FIN040
				SetMVValue("FIN040","MV_PAR01",2)	//Mostra Lanc Contab  ?	1=Sim;2=Nao
				SetMVValue("FIN040","MV_PAR02",2)	//Contab.Tit.Provisor ?	1=Sim;2=Nao
				SetMVValue("FIN040","MV_PAR03",2)	//Contabiliza on Line ?	1=Sim;2=Nao

				aTitSE1 := FWVetByDic(aTitSE1,"SE1",.F.)
						
				//FINA040 - Inclusão de titulo 
				MSExecAuto( {|x, y| FINA040(x, y)}	,aTitSE1	,nOpc )

				//Restaura as Perguntas FIN040
				For nAperg := 1 To Len(aVarTmp)
					SetMVValue("FIN040","MV_PAR"+StrZero(nAperg,2),aVarTmp[nAperg])
				Next

				FreeObj(oZ08)

				If lMsErroAuto 
					aLogAuto := GetAutoGRLog()
					cLogTxt  := "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
					
					//Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
					For nAux := 1 To Len(aLogAuto)
						cLogTxt += aLogAuto[nAux] + CRLF
					Next

					cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"

					fErase(NomeAutoLog())

					cStatP45	:= "E"
					cStatPRC	:= "9"
					cAvisoSE1	:= cLogTxt
					cChaveSE1	:= ""
						
				Else
						
					If P45->P45_CODESP <> "F" 																
						aRetCTB	:= U_F0162920( 1	,aItensCTB	,cContaCTBD ) 
					Else
						aAdd( aRetCTB 	,.T.)
						aAdd( aRetCTB	,""	)
					Endif

					if !aRetCTB[1]								
					
						cStatP45	:= "E"
						cStatPRC	:= "9"
						cChaveSE1	:= ""

						cAvisoSE1  	:= 	"Falha na execução da Rotina Automática - CTBA102 " + CRLF + CRLF +;
										aRetCTB[2]											+ CRLF + CRLF +;
										CRLF + CRLF + "PROCESSO ABORTADO!"

					Endif
						
					if	aRetCTB[1]	//Sucesso TOTAL

						if Empty(SE1->E1_HIST)

							RecLock( "SE1"	,.F.)
								SE1->E1_HIST	:= SA1->A1_COD + "/" + SA1->A1_LOJA + " | " + SA1->A1_NOME
							SE1->( msUnlock() )

						Endif	

						cAvisoSE1	:= 	"Título Gerado com sucesso"								+ CRLF + CRLF			+;				
										"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
										"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
										"NUMERO - " 	+ cE1Num 								+ CRLF + CRLF 				
											

						cStatP45	:= "E"
						cStatPRC	:= "1"

						//Chamado 001056 (GAP 213, devolucao parcelada) - devolucao do DealerNet (DV): cancelamento bancario
						//automatico dos titulos da venda (instrucao 02, fora do bordero; MEMO excluida; NF fica para o GAP 212)
						If AllTrim(P45->P45_TPDOC) == "DV" .And. FindFunction("U_F0121390")
							cAvisoSE1 += U_F0121390(P45->P45_NUMATR, SA1->A1_COD, SA1->A1_LOJA, P45->P45_NUMDOC)
						EndIf
				
					Endif												
				Endif									
			Endif
		Else
			
			//Existe um documento de cancelamento anterior a este com erro - Não permito reprocessar
			If Alltrim(cStatCanc) == "9" 
				cStatP45	:= "9"
				cStatPRC	:= "9"
				cChaveSE1	:= ""
			Endif

			//Existe um documento de cancelamento anterior a este aguardando retorno CNAB - permito reprocessar
			If Alltrim(cStatCanc) == "Z" 
				cStatP45	:= "Z"
				cStatPRC	:= "1"
				cChaveSE1	:= ""
			Endif

			cAvisoSE1  	:= "Verifique cancelamento - Inclusão não realizada: " + CRLF + CRLF + cMsgRet + CRLF + CRLF

		Endif	

		//Atualiza dados do Processamento na tabela P45
		GrvP45(	cStatP45	,cStatPRC	,cAvisoSE1	,cChaveSE1 )

		aAdd( aRet	,iif( cStatPRC == "1"	,.t.	,.f. )		)
		aAdd( aRet	,cAvisoSE1									)		

	Elseif ZZT->ZZT_MOTOPER == "2"	//CANCELAMENTO MOTIVO = 2

		lGerRem    := .F.
		cContaCTBD := iif(Empty(P45->P45_CGC), Padr( P45->P45_CTBRAZ    ,GetSX3Cache("CT2_CREDIT"   ,"X3_TAMANHO")), SA1->A1_CONTA)

		//Se tipo especial verifico o de/para de contas contabeis
		If !Empty(P45->P45_TIPO)
			cContaCTBD := U_fGetConta(cContaCTBD)
		Endif

		nPos1		:= At( "/"	,Alltrim(P45->P45_NUMDOC) )	
		cE1Num		:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,1				,( nPos1 - 1 )	)	,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO") )
		cE1Pre		:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,(nPos1 + 1)					)	,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO") )
		cE1Parc		:= PadR( P45->P45_PARCEL	,GetSX3Cache( "E1_PARCELA"	,"X3_TAMANHO") )

		cChaveSE1	:= FWxFilial("SE1")  + cE1Pre + cE1Num + cE1Parc  + cTpSE1

		If SE1->( msSeek( cChaveSE1 ) )

			//Armazena as Perguntas FIN040
			Pergunte("FIN040",.F.)

			aVarTmp	:= {MV_PAR01,MV_PAR02,MV_PAR03}

			//Altera as Perguntas FIN040
			SetMVValue("FIN040","MV_PAR01",2)	//Mostra Lanc Contab  ?	1=Sim;2=Nao
			SetMVValue("FIN040","MV_PAR02",2)	//Contab.Tit.Provisor ?	1=Sim;2=Nao
			SetMVValue("FIN040","MV_PAR03",2)	//Contabiliza on Line ?	1=Sim;2=Nao

			RecLock('SE1', .F.)
				SE1->E1_LA := " "
			SE1->(MsUnlock())

			If !Empty( SE1->E1_NUMBOR )	//Título em borderô

				
				If Alltrim(SE1->E1_INSTR1) <> "02"

					RecLock('SE1', .F.)
						SE1->E1_INSTR1 := "02" //Habilito o titulo para geracao de remessa de cancelamento
					SE1->(MsUnlock())

					//Altera Z20 para geração de uma nova remessa contendo o cancelamento
					fAltZ20(2,P45->P45_FILIAL,P45->P45_NUMDOC,P45->P45_PARCEL,P45->P45_TIPO,SE1->E1_NUMBOR)
					nRecCanc	:= SE1->(Recno())	//Chamado 001078

					cStatPRC	:= "Z" //Aguardando geracao remessa cnab
					cStatP45	:= "Z" //Aguardando geracao remessa cnab
					cAvisoSE1	:= 	"O cancelamento deste documento está agurdando a geração de remessa CNAB"	+ CRLF + CRLF			+;				
									"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			                    + " / " 				+;
									"PREFIXO - " 	+ cE1Pre								                    + " / " 				+;
									"NUMERO - " 	+ cE1Num 								                    + " / " 				+;
									"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				                    + " / " 				+;
									"TIPO - " 		+ P45->P45_TIPO	                                            + CRLF + CRLF
				
				Else

					If Alltrim(P45->P45_STATUS) == "Z" //Aguardando geracao de remessa

						//VALIDA SE A REMESSA JA FOI GERADA
						lGerRem := fStatZ20(2,P45->P45_FILIAL,P45->P45_NUMDOC,P45->P45_PARCEL,P45->P45_TIPO,SE1->E1_NUMBOR)

						//SE GEROU A REMESSA POSSO RETIRAR DO BORDERO E EXCLUIR O TITULO
						If lGerRem

							cBanco      := ""
							cAgencia    := ""
							cConta      := ""
							cNumBco     := ""
							aTitSE1  	:= {}
							lBordero	:= .t.
							cStatP45	:= "Z"
							cStatPRC	:= ""
							cBordero	:= SE1->E1_NUMBOR
							cPortado	:= SE1->E1_PORTADO

							AAdd( aTitSE1   ,{ "E1_PREFIXO" ,SE1->E1_PREFIXO                           		,NIL } )
							AAdd( aTitSE1   ,{ "E1_NUM"     ,SE1->E1_NUM                               		,NIL } )
							AAdd( aTitSE1   ,{ "E1_PARCELA" ,SE1->E1_PARCELA                           		,NIL } )
							AAdd( aTitSE1   ,{ "E1_TIPO"   	,SE1->E1_TIPO                              		,NIL } )
							AAdd( aTitSE1	,{ "AUTDATAMOV"	,dDataBase                                   	,Nil } )
							AAdd( aTitSE1	,{ "AUTBANCO"	,PadR( cBanco   ,TamSX3("A6_COD")[1]		)   ,Nil } )
							AAdd( aTitSE1	,{ "AUTAGENCIA"	,PadR( cAgencia	,TamSX3("A6_AGENCIA")[1]	)   ,Nil } )
							AAdd( aTitSE1	,{ "AUTCONTA"	,PadR( cConta   ,TamSX3("A6_NUMCON")[1]		)   ,Nil } )
							AAdd( aTitSE1	,{ "AUTSITUACA"	,PadR( "0"      ,TamSX3("E1_SITUACA")[1]	)   ,Nil } )
							AAdd( aTitSE1	,{ "AUTNUMBCO"	,PadR( cNumBco  ,TamSX3("E1_NUMBCO")[1]		)   ,Nil } )
							//AAdd( aTitSE1	,{ "AUTGRVFI2"	,.T.											,Nil } )			
							
							MsExecAuto({|operacao, titulo| FINA060(operacao,titulo)}, 2, aTitSE1)

							If lMsErroAuto

								cStatP45	:= "E"
								cStatPRC	:= "9"

								aLogAuto 	:= GetAutoGRLog()
								cLogTxt  	:= "Falha na execução da Rotina Automática - FINA060 " + CRLF + CRLF
							
								//Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
								For nAux := 1 To Len(aLogAuto)
									cLogTxt += aLogAuto[nAux] + CRLF
								Next

								cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"

								fErase(NomeAutoLog())  

								cAvisoSE1	:= cLogTxt
							
							Else

								cStatP45	:= "E"	
								aTitSE1  	:= {}
								nOpc		:= 5
								
								AAdd( aTitSE1   	,{ "E1_PREFIXO" ,SE1->E1_PREFIXO		,NIL } )
								AAdd( aTitSE1   	,{ "E1_NUM"     ,SE1->E1_NUM    		,NIL } )
								AAdd( aTitSE1   	,{ "E1_PARCELA" ,SE1->E1_PARCELA		,NIL } )
								AAdd( aTitSE1   	,{ "E1_TIPO"   	,SE1->E1_TIPO   		,NIL } )
								AAdd( aTitSE1   	,{ "E1_NATUREZ"	,SE1->E1_NATUREZ   		,NIL } )
								AAdd( aTitSE1   	,{ "E1_CLIENTE" ,SE1->E1_CLIENTE 	 	,NIL } )
								AAdd( aTitSE1   	,{ "E1_LOJA"   	,SE1->E1_LOJA   		,NIL } )
								
								MsExecAuto( { |x,y| FINA040(x,y)}	,aTitSE1	,nOpc )  

								If lMsErroAuto

									cStatPRC	:= "9" 					

									aLogAuto 	:= GetAutoGRLog()
									cLogTxt  	:= "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
									
									//Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
									For nAux := 1 To Len(aLogAuto)
										cLogTxt += aLogAuto[nAux] + CRLF
									Next

									cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"				

									fErase(NomeAutoLog())     

									cAvisoSE1	:= cLogTxt

								Else
										
									cStatPRC	:= "1"

									cAvisoSE1	:= 	"Titulo excluído com sucesso"							+ CRLF + CRLF			+;				
													"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
													"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
													"NUMERO - " 	+ cE1Num 								+ " / " 				+;
													"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
													"TIPO - " 		+ cTpSE1	                            + CRLF + CRLF

								Endif			
							Endif
						else

							cStatPRC	:= "Z" //Aguardando geracao remessa cnab
							cStatP45	:= "Z" //Aguardando geracao remessa cnab

						EndiF
					EndiF
				Endif
			Else

				//se o titulo nao esta em bordero simplesmente excluo
				aTitSE1  	:= {}
				nOpc		:= 5
				cStatP45	:= "E"
				cStatPRC	:= "1"

				AAdd( aTitSE1   	,{ "E1_PREFIXO" ,SE1->E1_PREFIXO		,NIL } )
				AAdd( aTitSE1   	,{ "E1_NUM"     ,SE1->E1_NUM    		,NIL } )
				AAdd( aTitSE1   	,{ "E1_PARCELA" ,SE1->E1_PARCELA		,NIL } )
				AAdd( aTitSE1   	,{ "E1_TIPO"   	,SE1->E1_TIPO   		,NIL } )
				AAdd( aTitSE1   	,{ "E1_NATUREZ"	,SE1->E1_NATUREZ   		,NIL } )
				AAdd( aTitSE1   	,{ "E1_CLIENTE" ,SE1->E1_CLIENTE 	 	,NIL } )
				AAdd( aTitSE1   	,{ "E1_LOJA"   	,SE1->E1_LOJA   		,NIL } )
			
				MsExecAuto( { |x,y| FINA040(x,y)}	,aTitSE1	,nOpc )  

				If lMsErroAuto

					cStatPRC	:= "9" 					

					aLogAuto 	:= GetAutoGRLog()
					cLogTxt  	:= "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
				
					//Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
					For nAux := 1 To Len(aLogAuto)
						cLogTxt += aLogAuto[nAux] + CRLF
					Next

					cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"				

					fErase(NomeAutoLog())     

					cAvisoSE1	:= cLogTxt

				Else

					cStatPRC	:= "1"
					cAvisoSE1	:= 	"Titulo excluído com sucesso"							+ CRLF + CRLF			+;				
									"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
									"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
									"NUMERO - " 	+ cE1Num 								+ " / " 				+;
									"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
									"TIPO - " 		+ cTpSE1	                            + CRLF + CRLF 
							
				Endif

			Endif

			If cStatPRC	== "1" .AND. P45->P45_CODESP <> "F" 
				aRetCTB	   := U_F0162920( 1	,aItensCTB	,cContaCTBD ) 				
			Endif

			//Restaura as Perguntas FIN040
			For nAperg := 1 To Len(aVarTmp)
				SetMVValue("FIN040","MV_PAR"+StrZero(nAperg,2),aVarTmp[nAperg])
			Next				
		Else

			cStatP45	:= "E"
			cStatPRC	:= "9"
			cChaveSE1	:= ""

			cAvisoSE1	:=	"Titulo não localizado! "								+ CRLF + CRLF			+;
							"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
							"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
							"NUMERO - " 	+ cE1Num 								+ " / " 				+;
							"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
							"TIPO - " 		+ P45->P45_TIPO							+ CRLF + CRLF			+;
							"PROCESSO ABORTADO!"                                    + CRLF + CRLF

		Endif

		//Atualiza dados do Processamento na tabela P45
		GrvP45(	cStatP45	,cStatPRC	,cAvisoSE1	,cChaveSE1, ZZT->ZZT_MOTOPER )

		//Chamado 001078 - envia o cancelamento em segundo plano, sem esperar o Schedule da CAOA68
		If nRecCanc > 0 .And. FindFunction("U_C68CANIM")
			U_C68CANIM(nRecCanc)
		EndIf

		aAdd( aRet	,iif(  cStatPRC $ "1/Z"	,.t.	,.f. )		)
		aAdd( aRet	,cAvisoSE1									)

	Elseif ZZT->ZZT_MOTOPER == "4"	//PRORROGAÇÃO MOTIVO = 4

		nPos1		:= At( "/"	,Alltrim(P45->P45_NUMDOC) )	
		cE1Num		:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,1				,( nPos1 - 1 )	)	,GetSX3Cache( "E1_NUM"		,"X3_TAMANHO") )
		cE1Pre		:= PadR( Substr( Alltrim(P45->P45_NUMDOC)	,(nPos1 + 1)					)	,GetSX3Cache( "E1_PREFIXO"	,"X3_TAMANHO") )
		cE1Parc		:= PadR( P45->P45_PARCEL	,GetSX3Cache( "E1_PARCELA"	,"X3_TAMANHO") )
		cChaveSE1	:= FWxFilial("SE1")  + cE1Pre + cE1Num + cE1Parc  + cTpSE1

		If SE1->( msSeek( cChaveSE1 ) )

			//Independente se o titulo esta ou não em bordero eu faco a prorrogacao
			If P45->P45_VENC <> SE1->E1_VENCTO .AND. Alltrim(P45->P45_STATUS) <> "Z"

				dVenctoOld  := SE1->E1_VENCTO
				cBordero	:= SE1->E1_NUMBOR
				cPortado	:= SE1->E1_PORTADO
						
				aTitSE1 :=  {   { "E1_PREFIXO"  ,SE1->E1_PREFIXO                    ,NIL }  ,;
								{ "E1_NUM"      ,SE1->E1_NUM                        ,NIL }  ,;
								{ "E1_PARCELA"  ,SE1->E1_PARCELA                    ,NIL }  ,; 
								{ "E1_TIPO"     ,SE1->E1_TIPO                       ,NIL }  ,;
								{ "E1_NATUREZ"  ,SE1->E1_NATUREZ                    ,NIL }  ,;
								{ "E1_CLIENTE"  ,SE1->E1_CLIENTE                    ,NIL }  ,;
								{ "E1_LOJA"     ,SE1->E1_LOJA                       ,NIL }  ,;
								{ "E1_EMISSAO"  ,SE1->E1_EMISSAO                    ,NIL }  ,;
								{ "E1_VENCTO"   ,P45->P45_VENC                 		,NIL }  ,;
								{ "E1_VENCREA"  ,DataValida( P45->P45_VENC  )      	,NIL }  ,;		
								{ "E1_XIDP45"  	,P45->P45_ID    					,NIL }	 ;					
							}
				MsExecAuto( { |x,y| FINA040(x,y)} ,aTitSE1   ,4 )

				If lMsErroAuto

					cStatP45	:= "E" 		
					cStatPRC	:= "9" 					

					aLogAuto 	:= GetAutoGRLog()
					cLogTxt  	:= "Falha na execução da Rotina Automática - FINA040 " + CRLF + CRLF
								
					//Percorrendo o Log e incrementando o texto (para usar o CRLF você deve usar a include "Protheus.ch")
					For nAux := 1 To Len(aLogAuto)
						cLogTxt += aLogAuto[nAux] + CRLF
					Next

					cLogTxt	+= CRLF + CRLF + "PROCESSO ABORTADO!"				

					fErase(NomeAutoLog())     

					cAvisoSE1	:= cLogTxt

					aAdd( aRet	,.F.				)
					aAdd( aRet	,cAvisoSE1			)

					Return(aRet)

				Else

					cStatP45	:= "E" 
					cStatPRC	:= "1"
																
					cAvisoSE1	:= 	"Titulo Atualizado com sucesso"							+ CRLF + CRLF			+;				
									"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
									"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
									"NUMERO - " 	+ cE1Num 								+ " / " 				+;
									"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
									"TIPO - " 		+ P45->P45_TIPO	                        + CRLF + CRLF

					aAdd( aRet	,.t.				)
					aAdd( aRet	,cAvisoSE1			)

				Endif					
			Endif

			if !Empty( SE1->E1_NUMBOR )
			
				If Alltrim(SE1->E1_INSTR1) <> "06"

					RecLock('SE1', .F.)
						SE1->E1_INSTR1 := "06" //Habilito o titulo para geracao de remessa de prorrogacao
					SE1->(MsUnlock())

					//Altera Z20 para geração de uma nova remessa contendo a prorrogacao
					fAltZ20(2,P45->P45_FILIAL,P45->P45_NUMDOC,P45->P45_PARCEL,P45->P45_TIPO,SE1->E1_NUMBOR)

					cStatPRC	:= "Z" //Aguardando geracao remessa cnab
					cStatP45	:= "Z" //Aguardando geracao remessa cnab
					cAvisoSE1	:= 	"A prorrogaçao deste documento está agurdando a geração de remessa CNAB"	+ CRLF + CRLF			+;				
									"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			                    + " / " 				+;
									"PREFIXO - " 	+ cE1Pre								                    + " / " 				+;
									"NUMERO - " 	+ cE1Num 								                    + " / " 				+;
									"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				                    + " / " 				+;
									"TIPO - " 		+ P45->P45_TIPO	 

					aAdd( aRet	,.T.				)
					aAdd( aRet	,cAvisoSE1			)
				
				Else

					If Alltrim(P45->P45_STATUS) == "Z" //Aguardando geracao de remessa

						//VALIDA SE A REMESSA JA FOI GERADA
						lGerRem := fStatZ20(2,P45->P45_FILIAL,P45->P45_NUMDOC,P45->P45_PARCEL,P45->P45_TIPO,SE1->E1_NUMBOR)

						//SE GEROU A REMESSA POSSO SEGUIR COM A PRORROGACAO
						If !lGerRem
							
							cStatPRC	:= "Z" //Aguardando geracao remessa cnab
							cStatP45	:= "Z" //Aguardando geracao remessa cnab
							cAvisoSE1	:= 	"A prorrogaçao deste documento está agurdando a geração de remessa CNAB"	+ CRLF + CRLF			+;				
											"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			                    + " / " 				+;
											"PREFIXO - " 	+ cE1Pre								                    + " / " 				+;
											"NUMERO - " 	+ cE1Num 								                    + " / " 				+;
											"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				                    + " / " 				+;
											"TIPO - " 		+ P45->P45_TIPO	                                            + CRLF + CRLF

							aAdd( aRet	,.T.				)
							aAdd( aRet	,cAvisoSE1			)

						Else

							cStatP45	:= "E" 
							cStatPRC	:= "1"
															
							cAvisoSE1	:= 	"Titulo Atualizado com sucesso"							+ CRLF + CRLF			+;				
											"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
											"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
											"NUMERO - " 	+ cE1Num 								+ " / " 				+;
											"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
											"TIPO - " 		+ P45->P45_TIPO	                        + CRLF + CRLF

							aAdd( aRet	,.t.				)
							aAdd( aRet	,cAvisoSE1			)					

						Endif		
					Endif
				Endif
			Else

				cStatP45	:= "E" 
				cStatPRC	:= "1"
																
				cAvisoSE1	:= 	"Titulo Atualizado com sucesso"							+ CRLF + CRLF			+;				
								"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
								"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
								"NUMERO - " 	+ cE1Num 								+ " / " 				+;
								"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
								"TIPO - " 		+ P45->P45_TIPO	                        + CRLF + CRLF

				aAdd( aRet	,.t.				)
				aAdd( aRet	,cAvisoSE1			)
			Endif 
		Else

			cStatP45	:= "E"
			cStatPRC	:= "9"
			cChaveSE1	:= ""

			cAvisoSE1	:=	"Titulo não localizado! "								+ CRLF + CRLF			+;
							"FILIAL - "		+ Alltrim( FWxFilial("SE1") )			+ " / " 				+;
							"PREFIXO - " 	+ cE1Pre								+ " / " 				+;
							"NUMERO - " 	+ cE1Num 								+ " / " 				+;
							"PARCELA - " 	+ Alltrim(P45->P45_PARCEL) 				+ " / " 				+;
							"TIPO - " 		+ P45->P45_TIPO							+ CRLF + CRLF			+;
							"PROCESSO ABORTADO!"                                    + CRLF + CRLF

			aAdd( aRet	,.f.				)
			aAdd( aRet	,cAvisoSE1			)
		
		Endif

		//Atualiza dados do Processamento na tabela P45
		GrvP45(	cStatP45	,cStatPRC	,cAvisoSE1	,cChaveSE1)

	Endif
		
Return(aRet)
/*/{Protheus.doc} GetZ08Obj
			Função para obter dados da tabel Z08		
@type 		Static function
@version 	12.1.2410
@author 	Claudio Gudi 
@since 		05/05/2025
@history	11/03/2025,	Plinio Ribeiro,	Inclusao do campo Z08_SUBCON no Json - Chamado 668
@return 	oRet	,Json
/*/
Static Function GetZ08Obj()
	Local oRet   	:= JsonObject():New()
	Local cQuery	:= ""
	Local cAliasZ08	:= ""
	Local oQryZ08

	//---
	cQuery	:= " SELECT Z08_TPPAGD, Z08_TPPAG, Z08_CONVEN, Z08_BCO, Z08_SUBCON, Z08_BCOEMP "

	cQuery	+= " FROM "	+ RetSqlName("Z08") + " Z08 "

	cQuery 	+= " WHERE 	Z08_FILIAL 		= ?	"
	cQuery 	+= "	AND	Z08_EMP 		= ?	"
	cQuery 	+= "	AND Z08_TIPDOC 		= ?	"
	cQuery 	+= "	AND Z08_TPBC 		= ?	"
	cQuery 	+= "	AND Z08.D_E_L_E_T_ 	= ?	"
	//---

	cQuery 	:= ChangeQuery( cQuery )

	oQryZ08 := FWPreparedStatement():New( cQuery )

	oQryZ08:SetString( 1	,FWxFilial("Z08")	)
	oQryZ08:SetString( 2	,P45->P45_EMP		)
	oQryZ08:SetString( 3	,P45->P45_TPDOC		)
	oQryZ08:SetString( 4	,P45->P45_TIPO		)
	oQryZ08:SetString( 5	,' '				)

	cAliasZ08 := MPSYSOpenQuery( oQryZ08:GetFixQuery() )

	oRet["Z08_TPPAGD"] := (cAliasZ08)->Z08_TPPAGD
	oRet["Z08_TPPAG"]  := (cAliasZ08)->Z08_TPPAG
	oRet["Z08_CONVEN"] := (cAliasZ08)->Z08_CONVEN
	oRet["Z08_SUBCON"] := (cAliasZ08)->Z08_SUBCON
	oRet["Z08_BCO"]    := (cAliasZ08)->Z08_BCO
	oRet["A6_AGENCIA"] := ""
	oRet["A6_NUMCON"]  := ""
	oRet["A6_DVCTA"]   := ""

	SA6->(DbSetOrder(1))
	SA6->(DbSeek(xFilial("SA6")+(cAliasZ08)->Z08_BCO))

	While 	SA6->( !EoF() ) .AND.  									;
			Alltrim(SA6->A6_COD) == Alltrim((cAliasZ08)->Z08_BCO) 
	
		If Alltrim(SA6->A6_XBCOEM) ==  Alltrim((cAliasZ08)->Z08_BCOEMP)
		
			oRet["A6_AGENCIA"] := SA6->A6_AGENCIA
			oRet["A6_NUMCON"]  := SA6->A6_NUMCON
			oRet["A6_DVCTA"]   := SA6->A6_DVCTA

			Exit

		Endif

		SA6->( DbSkip() )
	EndDo
	
	(cAliasZ08)->( DbCloseArea() )
	FreeObj( oQryZ08 )

Return oRet
/*/{Protheus.doc} GetCGC
			Função utilizada para selecionar o Cgc para filtro
@type 		static function
@author 	TOTVS
@since 		05/05/2025
@version 	12.1.2410
/*/
Static Function GetCGC()	
	Local cRet   		:= ""
	Local cAliasCGC		:= GetNextAlias()

	BeginSQL Alias cAliasCGC

		SELECT DISTINCT P45_CGC AS CGC

		FROM 	%table:P45% P45

		WHERE	P45_FILIAL 	= %xfilial:P45%
			AND P45_IDZZT 	= %exp:ZZT->ZZT_ID%
			AND P45_CGC		<> ''
			AND P45.%notdel%

		GROUP BY P45_CGC

	EndSQL	

	cRet := (cAliasCGC)->CGC

	(cAliasCGC)->(DbCloseArea())

Return cRet
/*/{Protheus.doc} GrvP45
			
@type 		static function
@author 	Alexandre Caetano
@since 		09/12/2025
@version 	12.1.2410
/*/
Static Function GrvP45(	cStatP45	as character	,;
						cStatPRC	as character	,;
						cLog		as character	,;
						cChaveSE1	as character	,;
						cMotoper    as character     ;						
			 		  )

	Default cChaveSE1	:= ""
	Default cMotoper    := ""					  					  

	RecLock("P45",.F.)
		P45->P45_STATUS := cStatP45
		P45->P45_STAPRC	:= cStatPRC
		P45->P45_LOG 	:= cLog
		P45->P45_MSGPRC	:= P45->P45_MSGPRC 	+ U_F01DealE( ""	,""	,"xCadZ07"	,""	,.f.) + cLog
		P45->P45_DATPRC	:= date()
		P45->P45_HORPRC := time()

		If !Empty( cChaveSE1 )
			P45->P45_CHVSE1	:= cChaveSE1
		Endif

	P45->( MsUnlock() )

Return()



/*/{Protheus.doc} GrvP45
			
@type 		static function
@author 	Alexandre Caetano
@since 		09/12/2025
@version 	12.1.2410
/*/
Static Function BuscaZE8( )
	Local aRetCTB		as array
	Local cQuery		as characater
	Local cAliasSED		as character
	Local oQrySED		as object

	aRetCTB				:= {}

	//Localiza NATUREZA
	cQuery		:= " SELECT ED_CODIGO	,ED_CONTA																				"
	cQuery		+= " FROM " + RetSQLName("ZE8") + " ZE8 															"
	cQuery		+= " JOIN " + RetSQLName("SED") + " SED ON (														"
	cQuery		+= "                                    			ED_FILIAL		= '" + FWxFilial("SED") + "'	"
	cQuery		+= "                                    		AND ED_XTIPO		= ZE8_CODIGO					"
	cQuery		+= "											AND ED_XTIPO		<> ' '							"
	cQuery		+= "											AND ED_MSBLQL 		= '2' 							"
	cQuery		+= "											AND SED.D_E_L_E_T_ 	= ' ' 							"
	cQuery		+= "                                        ) 														"
	cQuery		+= " WHERE 																							"
	cQuery		+= "		ZE8_FILIAL 		= '" + FWxFilial("ZE8") + "' 											"
	cQuery		+= " 	AND ZE8_CODIGO 		= ? 																	"
	cQuery		+= " 	AND ZE8.D_E_L_E_T_ 	= ' ' 											 						"	

	cQuery 		:= ChangeQuery( cQuery )

	oQrySED		:= FWPreparedStatement():New( cQuery )
	
	oQrySED:SetString( 1	,P45->P45_TPDOC	)

	cAliasSED	:= MPSYSOpenQuery( oQrySED:GetFixQuery() )

	aAdd(aRetCTB	,(cAliasSED)->ED_CODIGO )
	aAdd(aRetCTB	,(cAliasSED)->ED_CONTA ) 	//"3110102001"
	
	(cAliasSED)->( dbCloseArea() )
	FreeObj(oQrySED)
	//---//

Return(aRetCTB)

/*/{Protheus.doc} fGetTpSe1

Define E1_TIPO para NF
			
@type 		static function
@author 	Gilvan Caetano
@since 		09/04/2025
@version 	12.1.2410
/*/

Static Function fGetTpSe1()

	Local cRetTpDv as characater

	IF (P45->P45_VLRPAG > 0) //DEVOLUCAO
		cRetTpDv := ZZU->ZZU_TIPODV
	Else
		cRetTpDv := ZZU->ZZU_TIPOT
	Endif

Return cRetTpDv

/*/{Protheus.doc} fGetChass

Caso não tenha chassi na geração do titulo
verifica se tem vinculo com alguma memo (proposta) para gravar o chassi

@type 		static function
@author 	Gilvan Caetano
@since 		29/05/2025
@version 	12.1.2410
/*/
User Function fGetChass(cNumAtr)

Local cCodChass  := ""
Local aDados     := StrTokArr(cNumAtr, '-')
Local cQuery 	 := ""

	If Len(aDados) > 0

		cQuery 	+= " SELECT DISTINCT P45_PLACA	,P45_CHASSI
		cQuery 	+= " FROM " + RetSQLname("P45") +" P45 "
		cQuery 	+= " WHERE 	P45_FILIAL = '" + XFILIAL("P45") + "' "
		cQuery 	+= " AND P45_NUMATR LIKE '%" + Alltrim(aDados[1])  + "%' "
		cQuery 	+= " AND P45_CODESP =	'F'					
		cQuery 	+= " AND P45.D_E_L_E_T_ = ' '

		cQuery := ChangeQuery(cQuery)
		dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),"NUMATR",.F.,.T.)

		IF NUMATR->( !EoF() )
			cCodChass := NUMATR->P45_CHASSI					
		Endif

		NUMATR->( dbCloseArea() )

	Endif
				
Return cCodChass

/*/{Protheus.doc} fCheckZZT

Valida documentos no processamento da INCLUSAO

@type 		static function
@author 	Gilvan Caetano
@since 		25/08/2026
@version 	12.1.2410
@Obs        A Consulta faz a busca se existe um documento de mesmo numero que tenha sido recebido e
            cancelado anteriormente, valida se o cancelamento foi processado com sucesso para permitir esta nova inclusão
			
			Nao permite inclusao - lRet      = .F.
			                       cStatCanc = 9 - Cancelamento teve erro
			                                   Z - Cancelamento com titulo de cnab aguardando retorno do banco.
			
			Permite inclusao     - lRet      = .T.
/*/
Static Function fCheckZZT(cXmlEmp,cXmlFil,cXmlDiv,cXmlNum,cIdLote,cXmlMot,_RecZZT,cMsgRet,cStatCanc)

	Local cAliasZZT	:= GetNextAlias()
	Local lRet      := .T.
	
	BeginSQL Alias cAliasZZT

		SELECT ZZT.ZZT_STAREC AS STAREC,
		       ZZT.ZZT_STAPRC AS STAPRC,
			   P45.P45_STAPRC AS P45PRC,
			   P45.P45_STATUS AS P45STA
		
		FROM %table:ZZT% ZZT 
		INNER JOIN P45010 P45 ON ZZT.ZZT_ID = P45.P45_IDZZT

		WHERE ZZT.ZZT_FILIAL   = %xfilial:ZZT%
		  AND ZZT.ZZT_EMP      = %exp:cXmlEmp%
		  AND ZZT.ZZT_DIVIS    = %exp:cXmlDiv%		                            
		  AND ZZT.ZZT_NUMDOC   = %exp:cXmlNum%
		  AND ZZT.ZZT_MOTOPE   = '2'	           //CANCELAMENTO - Busca um documento com motivo de operacao de cancelamento		  		                              		   
		  AND ZZT.R_E_C_N_O_  <>  %exp:_RecZZT% 
		  AND ZZT.%notdel%    

		ORDER BY ZZT.R_E_C_N_O_ DESC        

	EndSQL
	
	/* Se encotrar valido o status do cancelamento. */

	//While (cAliasZZT)->(!EoF())
	IF (cAliasZZT)->(!EoF())

		//Cabecalho
		IF Alltrim((cAliasZZT)->STAREC) <> "1"

			lRet      := .F.
			cMsgRet   := "O processo de cancelamento referente ao documento: "+Alltrim(ZZT->ZZT_NUMDOC)+" não foi recebido corretamente pelo Protheus"
			cStatCanc := "9"
			Return lRet

		ElseIf !Alltrim((cAliasZZT)->STAPRC) $ "0/1/Z" // 0=Pendente 1=Processado Z=Aguarda remessa

			lRet      := .F.
			cMsgRet   := "O processo do cancelamento referente ao documento: "+Alltrim(ZZT->ZZT_NUMDOC)+" está com erro e não permite uma nova inclusão"
			cStatCanc := "9"
			Return lRet
		
		ElseIf Alltrim((cAliasZZT)->STAPRC) == "Z" //Aguardando remessa para permitir nova inclusão

			lRet      := .F.
			cMsgRet   := "O processo do cancelamento referente ao documento: "+Alltrim(ZZT->ZZT_NUMDOC)+" está aguardando a geração de remessa, inclusão não permitida"
			cStatCanc := "Z"
			Return lRet

		Endif

		(cAliasZZT)->(DbSkip())

	Endif
	//EndDo

	(cAliasZZT)->(DbCloseArea())

Return lRet


/*/{Protheus.doc} fStatZ20

ESTA FUNCAO VERIFICA SE UM DOCUMENTO DE CANCELAMENTO OU PRORROGACAO GEROU A REMESSA DE CNAB 
PARA PERMITIR EXCLUIR/PRORROGAR TITULO

@type 		static function
@author 	Gilvan Caetano
@since 		16/09/2026
@version 	12.1.2410
@Obs        Regra geral: A remessa de cancelamento/prorrogacao após gerada estara com status 5 (Z20_STATUS = "5")
                         Caso não esteja não permite seguir com a inclusão do titulo.
						 Caso esteja segue com a inclusao do titulo.                         
/*/
Static Function fStatZ20(nOper,_FILIAL,_NUMDOC,_PARCEL,_TIPO,_NUMBOR)

	Local cAliasZ20	:= GetNextAlias()
	Local aTit      := {}
	Local lRet      := .F.

	aTit := StrTokArr(_NUMDOC, "/")
		
	BeginSQL Alias cAliasZ20

		SELECT Z20_STATUS STATUS
		
		FROM %table:Z20% Z20 
		
		WHERE Z20.Z20_FILIAL   = %exp:_FILIAL%		  
		  AND Z20.Z20_NUMDOC   = %exp:aTit[1]%		                            
		  AND Z20.Z20_PREFIX   = %exp:aTit[2]%
		  AND Z20.Z20_PARCEL   = %exp:_PARCEL%
		  AND Z20.Z20_BORD     = %exp:_NUMBOR%	           
		  AND Z20.%notdel%         

	EndSQL

	IF (cAliasZ20)->(!EoF())

		IF Alltrim((cAliasZ20)->STATUS) == "3" //Gerou a remessa de cancelamento ou prorrogacao?
			lRet := .T.
		Endif

	Endif

	(cAliasZ20)->(DbCloseArea())

Return lRet

/*/{Protheus.doc} fStatZ20

ALTERA O STATUS DA TABELA Z20 PARA GERACAO DE UMA REMESSA DE CANCELAMENTO OU PRORROGACAO DE TITULO

@type 		static function
@author 	Gilvan Caetano
@since 		17/09/2026
@version 	12.1.2410
@Obs       
/*/

Static Function fAltZ20(nOper,cFILIAL,cNUMDOC,cPARCEL,cTIPO,cNUMBOR)

	Local cZ20Alias	:= GetNextAlias()
	Local aTit      := {}
	
	aTit := StrTokArr(cNUMDOC, "/")
		
	BeginSQL Alias cZ20Alias

		SELECT Z20.R_E_C_N_O_ AS RECZ20
		
		FROM %table:Z20% Z20 
		
		WHERE Z20.Z20_FILIAL   = %exp:cFILIAL%		  
		  AND Z20.Z20_NUMDOC   = %exp:aTit[1]%		                            
		  AND Z20.Z20_PREFIX   = %exp:aTit[2]%
		  AND Z20.Z20_PARCEL   = %exp:cPARCEL%
		  AND Z20.Z20_BORD     = %exp:cNUMBOR%	           
		  AND Z20.%notdel%         

	EndSQL

	IF (cZ20Alias)->(!EoF())
		
		dbSelectArea("Z20")
		Z20->( dbGoto( (cZ20Alias)->RECZ20 ) )

		RecLock('Z20', .F.)
			Z20->Z20_STATUS := "7" //Gera remessa de cancelamento ou prorrogacao
		Z20->(MsUnlock())

	Endif

	(cZ20Alias)->(DbCloseArea())

Return Nil
