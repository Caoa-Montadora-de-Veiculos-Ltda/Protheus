#INCLUDE "rwMake.ch"
#INCLUDE "PROTHEUS.CH"
#INCLUDE "RPTDEF.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "FWPrintSetup.ch"
/*
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - Nosso Numero: reserva continua do maior numero da SEE/ZEE, consumo so da
         propria configuracao, duplicidade conferida na ZEE e na SE1 e trava por empresa
*/
/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ MULTIBOL ³ Autor ³ Microsiga             ³ Data ³ 29/11/06 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DO BOLETO BANCARIO COM CODIGO DE BARRAS          ³±±
±±³          ³ Banco Santander                                            ³±±
±±³          ³ Banco do Brasil                                            ³±±
±±³          ³ Banco Bradesco                                             ³±±
±±³          ³ Banco Itau                                                 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
  
User Function MULTIBOL()

	//Local	aPergs     := {}
	Private lExec      := .F.
	Private cIndexName := ''
	Private cIndexKey  := ''
	Private cFilter    := ''
	Private lChk       := .F.
	Private cMarca  	:= GetMark()
	Private cCadastro   := 'Impressao de Boleto com Codigo de Barras'
	Private aRotina 	:= {	{ 'Imprime Boletos' , 'U_RF01BImp' , 0, 1 } }

	Tamanho            := "M"
	titulo             := "Impressao de Boleto com Codigo de Barras"
	cDesc1             := "Este programa destina-se a impressao do Boleto com Codigo de Barras."
	cDesc2             := ""
	cDesc3             := ""
	cString            := "SE1"
	wnrel              := "RFINR01"
	cPerg              := "MULTIBOL"
	aReturn            := {"Zebrado", 1,"Administracao", 2, 2, 1, "",1 }
	nLastKey           := 00
	lEnd               := .F.

	//Alert("OK FUNCIONOU - JONI")

	dbSelectArea( "SE1" )
// Trecho descontinuado BSO MigCli
//
//    ValidPerg()
	Pergunte(cPerg,.F.)

	Wnrel := SetPrint( cString,Wnrel,cPerg,@Titulo,cDesc1,cDesc2,cDesc3,.F.,,,Tamanho,, )

	If nLastKey == 27
		Set Filter to
		Return
	Endif

	SetDefault(aReturn,cString)

	If nLastKey == 27
		Set Filter to
		Return
	Endif
	cIndexName	:= GetNextAlias()	// VIRADA24X25
	cIndexKey	:= "E1_PORTADO+E1_CLIENTE+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO+DTOS(E1_EMISSAO)"
	cFilter		+= "E1_FILIAL == '" + xFilial("SE1") + "'.And. E1_SALDO > 0 .And."
	cFilter		+= "E1_PREFIXO >= '" + MV_PAR01 + "'.And.E1_PREFIXO <='" + MV_PAR02 + "'.And."
	cFilter		+= "E1_NUM >= '" + MV_PAR03 + "' .And. E1_NUM <= '" + MV_PAR04 + "' .And."
	cFilter		+= "E1_PARCELA >= '" + MV_PAR05 + "'.And. E1_PARCELA <= '" + MV_PAR06 + "' .And. "
	cFilter		+= "E1_PORTADO >= '" + MV_PAR07 + "'.And. E1_PORTADO <= '" + MV_PAR08 + "' .And. "
	cFilter		+= "E1_CLIENTE >= '" + MV_PAR09 + "'.And. E1_CLIENTE <= '" + MV_PAR10 + "' .And. "
	cFilter		+= "E1_LOJA >= '" + MV_PAR11 + "'.And. E1_LOJA <= '" + MV_PAR12 + "'.And."
	cFilter		+= "DTOS(E1_EMISSAO) >= '" + DTOS(mv_par13) + "' .and. DTOS(E1_EMISSAO) <= '" + DTOS(mv_par14) + "'.And."
	cFilter		+= 'DTOS(E1_VENCREA) >= "' + DTOS(mv_par15) + '" .and. DTOS(E1_VENCREA) <= "' + DTOS(mv_par16) + '".And.'
	cFilter		+= "E1_NUMBOR >= '" + MV_PAR17 + "' .And. E1_NUMBOR <= '" + MV_PAR18 + "' .And. "
	cFilter      += " !(E1_TIPO$MVABATIM) "
	//cFilter		+= "E1_PORTADO<>'   '"

	IndRegua("SE1", cIndexName, cIndexKey,, cFilter, "Aguarde selecionando registros....")
	dbSelectArea("SE1")
	dbGoTop()

	DbSelectArea("SE1")
// Trecho descontinuado BSO MigCli
//    #IFNDEF TOP
//    DbSetIndex(cIndexName + OrdBagExt())
//    #ENDIF
	dbGoTop()

	MarkBrow ("SE1","E1_OK",,,,cMarca,"U_RF01BMarcaT(.T.)",,,,"U_RF01BMarcaT(.F.)",,,,,,,,.F.)

	RetIndex("SE1")
	Ferase(cIndexName+OrdBagExt())

Return Nil

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±eiiiiiiiiiiÑiiiiiiiiiiËiiiiiiiÑiiiiiiiiiiiiiiiiiiiiËiiiiiiÑiiiiiiiiiiiii»±±
±±ºRotina    ³MARCATODOSºAutor  ³ Ernani Forastieri  º Data ³  27/09/04   º±±
±±ÌiiiiiiiiiiØiiiiiiiiiieiiiiiiiÏiiiiiiiiiiiiiiiiiiiieiiiiiiÏiiiiiiiiiiiii¹±±
±±ºDescricao ³ Funcao Auxiliar para marcar/desmarcar todos os itens do    º±±
±±º          ³ ListBox ativo                                              º±±
±±ÌiiiiiiiiiiØiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¹±±
±±ºUso       ³ Generico                                                   º±±
±±ÈiiiiiiiiiiÏiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function RF01BImp()
	lExec := .T.
	dbGoTop()
	If lExec
		Processa({|lEnd| U_RF01B062()})
	Endif
Return

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±eiiiiiiiiiiÑiiiiiiiiiiËiiiiiiiÑiiiiiiiiiiiiiiiiiiiiËiiiiiiÑiiiiiiiiiiiii»±±
±±ºRotina    ³MARCATODOSºAutor  ³ Ernani Forastieri  º Data ³  27/09/04   º±±
±±ÌiiiiiiiiiiØiiiiiiiiiieiiiiiiiÏiiiiiiiiiiiiiiiiiiiieiiiiiiÏiiiiiiiiiiiii¹±±
±±ºDescricao ³ Funcao Auxiliar para marcar/desmarcar todos os itens do    º±±
±±º          ³ ListBox ativo                                              º±±
±±ÌiiiiiiiiiiØiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¹±±
±±ºUso       ³ Generico                                                   º±±
±±ÈiiiiiiiiiiÏiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
User Function RF01BMarcaT( lMarkAll )

	Local aArea	:= GetArea()
	Local cMarkAll

	If lMarkAll
		dbSelectArea("SE1")
		dbGotop()
		If !SE1->(Eof())
			cMarkAll := IIf(SE1->E1_OK == cMarca ,Space(2), cMarca)
			While !SE1->(Eof())
				RecLock( "SE1", .F. )
				Replace E1_OK With cMarkAll
				MsUnLock()
				SE1->(dbSkip())
			EndDo
		EndIf
	Else
		RecLock( "SE1", .F. )
		Replace E1_OK With IIf(SE1->E1_OK == cMarca ,Space(2), cMarca)
		MsUnLock()
	EndIf

	RestArea(aArea)
	Return

Return NIL
/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ RF01B062 ³ Autor ³                       ³ Data ³ 29/11/06 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DE BOLETO LASER                                  ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

//Desta forma posso chamar direto da nota por exemplo, passando os parametros
User Function RF01B062(xBanco,xAgencia,xConta,xSubCt,lSetup,cNotIni,cNotFim,cSerie,cChvTit,lsigVei)

	Local oPrint
	Local nX := 0
	Local cNroDoc 	   :=  " "
	Local aDadosEmp

	Local aDadosTit
	Local aDadosBanco
	Local aDatSacado
	Local aBolText
	Local aDadCaoa	:= {}

	Local nI          := 1
	Local aCB_RN_NN   := {}
	Local nVlrAbat	  := 0
	Local cNUmBco     := ''
	Local cCondicao   := "SE1->(!Eof())"
	Local lGravaSE1   := .F.
	Local cAliasSE1	  := GetNextAlias()

	Private cBanco    := ""
	Private cAgencia  := ""
	Private cConta    := ""
	Private cSubCt    := ""

	Private aCabec  := {}
	Private cArq    := SE1->E1_NUM + ".rel"


	Default xBanco   := ""
	Default xAgencia := ""
	Default xConta   := ""
	Default xSubCt   := ""
	Default lSetup   := .F.	
	Default cNotIni  := ""
	Default cNotFim  := ""
	Default cSerie   := ""
	Default cChvTit  := ""
	Default lsigVei  := .F.

	/*
	@history	Alexandre Caetano	27/05/2026	- Adaptação do uso desta rotina para atualização de dados bancários e Nosso Número na SE1 na geração da NF [CHAMADO 747]
											  Mantive a geração do Nosso Número e dados bancários neste fonte mesmo SEM impressão de boletos pelo Módulo de Faturamento
											  para não espalhar a mesma tarefa em vários fontes
											  Duplicidade de código na geração do Nosso Número acontece para não haver interferências nas rotinas que ja esta em uso (SigaVei/SigaPec)
	*/
	if !IsInCallStack( "U_xGBolVei" )	//ACSJ 27/05/2026 [CHAMADO 747] 		

		aAreaAtu	:= FWGetArea()		

		BeginSQL Alias cAliasSE1

			SELECT 	SE1.R_E_C_N_O_ AS RECSE1	
			FROM 	%table:SE1% SE1
			WHERE 	E1_FILIAL 	= %xfilial:SE1%
				AND E1_NUM		= %exp:SF2->F2_DOC%
				AND E1_PREFIXO	= %exp:SF2->F2_SERIE%
				AND E1_CLIENTE	= %exp:SF2->F2_CLIENTE%
				AND E1_LOJA		= %exp:SF2->F2_LOJA%
				AND SE1.%notdel%

		EndSQL
		
		aDadosBanco	:= {}
		aCB_RN_NN	:= {}

		Do While (cAliasSE1)->( !Eof() )

			SE1->( dbGoTo( (cAliasSE1)->RECSE1 ) )

			If !SA6->( DbSeek(xFilial("SA6")+xBanco+xAgencia+xConta) )
				Aviso(OemToAnsi("ATENÇÃO"),OemToAnsi("Banco não localizado"),{"OK"})
				(cAliasSE1)->(	dbSkip() )
				Loop
			EndIf

			If !SEE->( DbSeek(xFilial("SEE")+xBanco+xAgencia+xConta+xSubCt) )
				Aviso(OemToAnsi("ATENÇÃO"),OemToAnsi("Não localizado banco no cadastro de parâmetros para envio"),{"OK"})
				(cAliasSE1)->(	dbSkip() )
				Loop
			EndIf

			//Geração do Nosso Número
			// 001074 - titulo que ja tem Nosso Numero nao consome outro; sem numero, nao grava
			cNUmBco := ""
			If Empty(SE1->E1_NUMBCO)
				cNUmBco := U_fGetNUmBco()
				If Empty(cNUmBco)
					(cAliasSE1)->(	dbSkip() )
					Loop
				EndIf
			EndIf
			
			aDadosBanco := {	SEE->EE_CODIGO  							,;		//	[1]	Numero do Banco
								SUBSTR(Alltrim(SA6->A6_NOME)	,1	,15)	,;		//	[2]	Nome do Banco
								SUBSTR(SEE->EE_AGENCIA      	,1	,04) 	,;		//	[3]	Agência
								SUBSTR(SA6->A6_NUMCON       	,1	,06) 	,;		//	[4]	Conta Corrente
								SUBSTR(SA6->A6_DVCTA        	,1	,01)	,;		//	[5]	Dígito da conta corrente
								SUBSTR(SEE->EE_CODCART      	,1	,03) 	,;
								SUBSTR(SEE->EE_DVAGE        	,1	,01) 	,;
								AllTrim(SA6->A6_NUMCON)}

			If !Empty(SE1->E1_NUMBCO) // reimpressao

				If aDadosBanco[1] == "001"
					cNroDoc	:= StrZero(Val(SE1->E1_NUMBCO),5)
				ElseIf aDadosBanco[1] = "237"					
					cNroDoc := StrZero(Val(Substr(SE1->E1_NUMBCO,1,11)),11)
				ElseIf aDadosBanco[1] == "341"
					cNroDoc := StrZero(Val(SE1->E1_NUMBCO),8)
				ElseIf aDadosBanco[1] == "033"
					cNroDoc := StrZero(Val(SE1->E1_NUMBCO),12)
				EndIf
				
			ElseIf !Empty(cNUmBco)   // a partir da 2 vez vez

				If aDadosBanco[1] == "001"
					cNroDoc	:= StrZero(Val(cNUmBco),5)
				ElseIf aDadosBanco[1] = "237"
					cNroDoc := StrZero(Val(cNUmBco),11)
				ElseIf aDadosBanco[1] == "341"
					cNroDoc := StrZero(Val(cNUmBco),8)
				ElseIf aDadosBanco[1] == "033"
					cNroDoc := StrZero(Val(cNUmBco),12)
				EndIf
			
			Else
				cNroDoc	:= StrZero(1,8)
			EndIf

			nVlrAbat := SomaAbat(SE1->E1_PREFIXO,SE1->E1_NUM,SE1->E1_PARCELA,"R",1,,SE1->E1_CLIENTE,SE1->E1_LOJA) + SE1->E1_DECRESC

			aCB_RN_NN    := Ret_cBarra(	Subs(aDadosBanco[1],1,3)+"9" 	    			,;		//	Banco
										Subs(aDadosBanco[3],1,4)						,;		//	Agencia
										aDadosBanco[4]									,;		//	Conta
										aDadosBanco[5]									,;		//	Digito da Conta
										aDadosBanco[6]									,;		//	Carteira
										AllTrim(SE1->E1_NUM)+AllTrim(SE1->E1_PARCELA)	,;		//	Documento
										(SE1->E1_SALDO-nVlrAbat)						,;		//	Valor do Titulo
										SE1->E1_VENCTO									,;		//	Vencimento               
										SEE->EE_CODEMP                      			,;		//	Convenio
										cNroDoc  										,;		//	Sequencial
										Iif(SE1->E1_DECRESC > 0,.t.,.f.)				,;		//	Se tem desconto
										SE1->E1_PARCELA									,;		//	Parcela
										aDadosBanco[3])								  			//	Agencia Completa

			If aDadosBanco[1] == "001"
				cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),1,11)+SubStr(Alltrim(aCB_RN_NN[3]),13,1)
			ElseIf aDadosBanco[1] == "237"
				cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),4,13) 
			ElseIf aDadosBanco[1] == "341"
				cNumBco := SubStr(aCB_RN_NN[3],5,8)
			ElseIf aDadosBanco[1] == "033"
				cNumBco := Right(aCB_RN_NN[3],12)
			EndIf
			//---------

			//Gravação de dados bancários
			RecLock( "SE1"	,.F. )

				If Empty( Alltrim(SE1->E1_NUMBCO) )
					SE1->E1_NUMBCO 	:= StrTran( cNumBco	,"-"	,"" ) 	//cNumBco
				Endif

				SE1->E1_PORTADO := xBanco 								//Banco
				SE1->E1_AGEDEP  := xAgencia		 						//Agencia
				SE1->E1_CONTA   := xConta		  						//Conta
				
			SE1->( msUnlock() )
			//---

			(cAliasSE1)->( dbSkip() )
		Enddo

		(cAliasSE1)->( dbCloseArea() )	
		FWRestArea( aAreaAtu )

		Return( .T. )	

	Endif
	//------
	lAdjustToLegacy := .T.

	//Se for chamado pelo SIGAVEI OU SIGAPEC nao faz a impressao do Boleto
	//apenas a geracao do E1_NUMBCO.
	//CHAMADO - INC0154190	
	If lsigVei
		lDisableSetup   := .T.
	else
		lDisableSetup   := .F.
	Endif

	oPrint := FWMSPrinter():New(cArq, IMP_PDF, lAdjustToLegacy, , lDisableSetup)// Ordem obrigatoria de configuracao do relatorio
	oPrint:SetResolution(72)
	oPrint:SetPortrait()
	oPrint:SetPaperSize(DMPAPER_LETTER)//DMPAPER_A4)
	oPrint:SetMargin(5,5,5,5) // nEsquerda, nSuperior, nDireita, nInferior
	oPrint:cPathPDF := "c:\temp\" // Caso seja utilizada impressao em IMP_PDF
	
	iF lsigVei
		oPrint:SetViewPDF(.F.)
	else
		oPrint:SetViewPDF(.T.)
	eNDIF

	If !(IsInCallStack("U_xGBolVei") .or. IsInCallStack("U_GeraBol"))   //!IsInCallStack("U_xGBolVei")
		ProcRegua(RecCount())
		SE1->(dbGoTop())
		cCondicao   := "SE1->(!Eof())"
	EndIf
	
	If isInCallStack("U_ZPECF013") .OR. isInCallStack("VEIA060") .OR. isInCallStack("MATA410")
		SE1->(DbSeek(cChvTit))
		cCondicao   := "SE1->(!Eof()) .AND. cChvTit == SE1->E1_FILIAL + SE1->E1_PREFIXO + SE1->E1_NUM "
	endif
		
	While &cCondicao //SE1->(!EOF()) .AND. cChvTit == SE1->E1_FILIAL + SE1->E1_PREFIXO + SE1->E1_NUM //SE1->E1_CLIENTE+SE1->E1_LOJA+SE1->E1_PREFIXO+SE1->E1_NUM

		If IsInCallStack("U_xGBolVei") .or. IsInCallStack("U_GeraBol")    // IsInCallStack("U_xGBolVei")
			If !(SE1->(E1_FILIAL + E1_PREFIXO + E1_NUM) == cChvTit) 
				Exit
			ELSEIF  SE1->E1_SALDO == 0
				SE1->(dbSkip())
				Loop
			EndIf
		else
			If !Marked("E1_OK") .AND. !lsigVei//Caio de Castro - 30/07/12 - Somente registro marcados
				SE1->(dbSkip())
				Loop
			EndIf
		Endif

		dbSelectArea("SA1")
		dbSetOrder(1)
		dbSeek(xFilial("SA1")+SE1->E1_CLIENTE+SE1->E1_LOJA)

		If (!(IsInCallStack("U_xGBolVei") .or. IsInCallStack("U_GeraBol")) ) .and. !lsigVei// !IsInCallStack("U_xGBolVei")

			xBanco   := SA1->A1_BCO1
			aBco	 := VerBco(Alltrim(SA1->A1_BCO1))

			xAgencia := aBco[1]
			xConta   := aBco[2]

			If !Empty(xAgencia) .and. !Empty(xConta)
				xSubct   := aBco[3]
			Else
				xSubct   := MV_PAR19
			EndIf


			If !Empty(MV_PAR20) .and. Empty(xBanco)
				xBanco := MV_PAR20
			EndIf

			If !Empty(MV_PAR21) .and. Empty(xAgencia)
				xAgencia := MV_PAR21
			EndIf

			If !Empty(MV_PAR22) .and. Empty(xConta)
				xConta := MV_PAR22
			EndIf
		EndIF

		If !lsigVei
			cBanco   := iif(xBanco	 == nil , SE1->E1_PORTADO,xBanco  )
			cAgencia := iif(xAgencia == nil , SE1->E1_AGEDEP ,xAgencia)
			cConta   := iif(xConta	 == nil , SE1->E1_CONTA  ,xConta  )
			cSubct   := iif(xSubCt	 == nil , MV_PAR19       ,xSubCt  )
		else			
			cBanco   := xBanco
			cAgencia := xAgencia
			cConta   := xConta
			cSubct   := xSubCt
		Endif

		cBanco   := PadR(xBanco  , TamSX3("EE_CODIGO" )[1])
		cAgencia := PadR(xAgencia, TamSX3("EE_AGENCIA")[1])
		cConta   := PadR(xConta  , TamSX3("EE_CONTA"  )[1])
		cSubct   := PadR(xSubCt  , TamSX3("EE_SUBCTA" )[1])	

		//uÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
		//³ Posiciona o SA6 (Bancos)    ³
		//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
		DbSelectArea("SA6")
		DbSetOrder(1)
		If !DbSeek(xFilial("SA6")+cBanco+cAgencia+cConta)
			Aviso(OemToAnsi("ATENCAO"),OemToAnsi("Banco nao localizado"),{"OK"})
			DbSelectArea("SE1")
			dbSkip()
			Loop
		EndIf

		//uÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
		//³ Posiciona na Arq de Parametros CNAB   ³
		//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
		DbSelectArea("SEE")
		DbSetOrder(1)
		If !DbSeek(xFilial("SEE")+cBanco+cAgencia+cConta+cSubCt)
			Aviso(OemToAnsi("ATENCAO"),OemToAnsi("Nao localizado banco no cadastro de parametros para envio"),{"OK"})
			DbSelectArea("SE1")
			dbSkip()
			Loop
		EndIf
		if isInCallStack("U_ZPECF013") .or. isInCallStack("MATA410")
			lGravaSE1 := .T.
		endif

		// 001074 - titulo que ja tem Nosso Numero nao consome outro; sem numero, nao grava
		cNUmBco := ""
		If Empty(SE1->E1_NUMBCO)
			cNUmBco := U_fGetNUmBco(lGravaSE1)
			If Empty(cNUmBco)
				DbSelectArea("SE1")
				dbSkip()
				Loop
			EndIf
		EndIf

		//uÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
		//³ Posiciona o SA1 (Cliente)             ³
		//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ
		DbSelectArea("SA1")
		SA1->(DbSetOrder(1))
		SA1->(DbSeek(xFilial()+SE1->E1_CLIENTE+SE1->E1_LOJA,.T.))

		DbSelectArea("SE1")

		if alltrim(see->ee_codigo) $'341'
			_cconta :=  StrZero(Val(Subs(SA6->A6_NUMCON,1,Len(AllTrim(SA6->A6_NUMCON))-1)),5)
		elseif alltrim(see->ee_codigo) $'033'
			_cconta := StrZero(Val(Subs(SA6->A6_NUMCON,1,Len(AllTrim(SA6->A6_NUMCON))-1)),Len(AllTrim(SA6->A6_NUMCON))-1)
		else
			_cconta := StrZero(Val(Subs(SA6->A6_NUMCON,1,Len(AllTrim(SA6->A6_NUMCON))-1)),7)
		endif
		
		aDadosBanco  := {	SEE->EE_CODIGO  					,;	//	[1]	Numero do Banco
							SUBSTR(Alltrim(SA6->A6_NOME), 1,15)	,;	//	[2]	Nome do Banco
							SUBSTR(SEE->EE_AGENCIA      , 1, 4) ,;	//	[3]	Agencia
							SUBSTR(SA6->A6_NUMCON       , 1, 6) ,;	//	[4]	Conta Corrente
							SUBSTR(SA6->A6_DVCTA        , 1, 1)	,;	//	[5]	Digito da conta corrente
							SUBSTR(SEE->EE_CODCART      , 1, 3) ,;
							SUBSTR(SEE->EE_DVAGE        , 1, 1) ,;
							AllTrim(SA6->A6_NUMCON)}
		
		cmsg1 := " "
		cmsg2 := " "
		cmsg3 := " "
		cmsg4 := " "

		If !Empty(SEE->EE_FORMEN1)
			cmsg1 := SEE->EE_FORMEN1
		EndIf

		If !Empty(SEE->EE_FORMEN2)
			cmsg2 := SEE->EE_FORMEN2
		EndIf

		If !Empty(SEE->EE_FOREXT1)
			cmsg3 := SEE->EE_FOREXT1
		EndIf

		If !Empty(SEE->EE_FOREXT2)
			cmsg4 := SEE->EE_FOREXT2
		EndIf

		aBolText 	:= {	cmsg1 ,; //[1] TEXTO 1
							cmsg2 ,; //[2] TEXTO 1
							cmsg3 ,; //[3] TEXTO 1
							cmsg4 }  //[4] TEXTO 1

		aDadosEmp	:= {	SM0->M0_NOMECOM															                 ,;	//	[1]	Nome da Empresa
							SM0->M0_ENDCOB																             ,;	//	[2]	Endereco
							AllTrim(SM0->M0_BAIRCOB)+", "+AllTrim(SM0->M0_CIDCOB)+", "+SM0->M0_ESTCOB                ,;	//	[3]	Complemento
							"CEP: "+Subs(SM0->M0_CEPCOB,1,5)+"-"+Subs(SM0->M0_CEPCOB,6,3)			                 ,;	//	[4]	CEP
							"PABX/FAX: "+SM0->M0_TEL													             ,;	//	[5]	Telefones
							"CNPJ: "+Subs(SM0->M0_CGC,1,2)+"."+Subs(SM0->M0_CGC,3,3)+"."+				              ;	//	[6]
							Subs(SM0->M0_CGC,6,3)+"/"+Subs(SM0->M0_CGC,9,4)+"-"+					   	              ;	//	[6]
							Subs(SM0->M0_CGC,13,2)													              	 ,;	//	[6]	CGC
							"I.E.: "+Subs(SM0->M0_INSC,1,3)+"."+Subs(SM0->M0_INSC,4,3)+"."+			                  ;	//	[7]
							Subs(SM0->M0_INSC,7,3)+"."+Subs(SM0->M0_INSC,10,3)							   }	        //	[7]	I.E


		If Empty(SA1->A1_ENDCOB)
			aDatSacado   := {	AllTrim(SA1->A1_NOME)				        	 	,;	//	[1]	Razao Social
								AllTrim(SA1->A1_COD )+"-"+SA1->A1_LOJA			 	,;	//	[2]	Codigo
								AllTrim(SA1->A1_END )+"-"+AllTrim(SA1->A1_BAIRRO)	,;	//	[3]	Endereco
								AllTrim(SA1->A1_MUN )								,;	//	[4]	Cidade
								SA1->A1_EST											,;	//	[5]	Estado
								SA1->A1_CEP											,;	//	[6]	CEP
								SA1->A1_CGC											,;	//	[7]	CGC
								SA1->A1_PESSOA										,;	//	[8]	PESSOA
								SA1->A1_EMAIL								        }	//	[9]	E-mail
		Else
			aDatSacado   := {	AllTrim(SA1->A1_NOME)				                 ,;	//	[1]	Razao Social
								AllTrim(SA1->A1_COD )+"-"+SA1->A1_LOJA				 ,;	//	[2]	Codigo
								AllTrim(SA1->A1_ENDCOB)+"-"+AllTrim(SA1->A1_BAIRROC) ,;	//	[3]	Endereco
								AllTrim(SA1->A1_MUNC)						         ,;	//	[4]	Cidade
								SA1->A1_ESTC										 ,;	//	[5]	Estado
								SA1->A1_CEPC						         		 ,;	//	[6]	CEP
								SA1->A1_CGC										     ,;	//	[7]	CGC
								SA1->A1_PESSOA										 ,;	//	[8]	PESSOA
								SA1->A1_EMAIL									     }	//	[9]	E-mail
		Endif

		nVlrAbat := SomaAbat(SE1->E1_PREFIXO,SE1->E1_NUM,SE1->E1_PARCELA,"R",1,,SE1->E1_CLIENTE,SE1->E1_LOJA)
		//Alteracao Carneiro 30/01/19  Abater o Rebate
		nVlrAbat := nVlrAbat + SE1->E1_DECRESC
		cParcel  := If(Empty(SE1->E1_PARCELA),"00",SE1->E1_PARCELA)

		If !Empty(SE1->E1_NUMBCO) // reimpressao

			If aDadosBanco[1] == "001"
				cNroDoc	:= StrZero(Val(SE1->E1_NUMBCO),5)
			ElseIf aDadosBanco[1] = "237"
				//cNroDoc := StrZero(Val(SE1->E1_NUMBCO),11) //Elton
				//cNroDoc := StrZero(Val(SE1->E1_NUMBCO),13) // Jose Carlos - Nosso Numero estava adicionando 2x digito, pois E1_NUMBCO ja o grava -> integracao SAP
				cNroDoc := StrZero(Val(Substr(SE1->E1_NUMBCO,1,11)),11)
			ElseIf aDadosBanco[1] == "341"
				cNroDoc := StrZero(Val(SE1->E1_NUMBCO),8)
			ElseIf aDadosBanco[1] == "033"
				cNroDoc := StrZero(Val(SE1->E1_NUMBCO),12)
			EndIf
			//cNroDoc := AllTrim(SE1->E1_NUMBCO)

		ElseIf !Empty(cNUmBco)   // a partir da 2 vez vez

			If aDadosBanco[1] == "001"
				cNroDoc	:= StrZero(Val(cNUmBco),5)
			ElseIf aDadosBanco[1] = "237"
				cNroDoc := StrZero(Val(cNUmBco),11)
			ElseIf aDadosBanco[1] == "341"
				cNroDoc := StrZero(Val(cNUmBco),8)
			ElseIf aDadosBanco[1] == "033"
				cNroDoc := StrZero(Val(cNUmBco),12)
			EndIf
			
		Else
			cNroDoc	:= StrZero(1,11)//STRZERO(VAL(SE1->E1_NUM),10)	// primeira vez
			If aDadosBanco[1] == "001"
				cNroDoc	:= StrZero(1,5)
			ElseIf aDadosBanco[1] = "237"
				cNroDoc := StrZero(1,11)
			ElseIf aDadosBanco[1] == "341"
				cNroDoc := StrZero(1,8)
			ElseIf aDadosBanco[1] == "033"
				cNroDoc := StrZero(1,12)
			EndIf
		EndIf

		//cNroDoc	:= STRZERO(VAL(cNroDoc),10)

		//Monta codigo de barras
		aCB_RN_NN    := Ret_cBarra(	Subs(aDadosBanco[1],1,3)+"9" 	    	,; //Banco
									Subs(aDadosBanco[3],1,4)				,;//Agencia
									aDadosBanco[4]							,;//Conta
									aDadosBanco[5]							,;//Digito da Conta
									aDadosBanco[6]							,;//Carteira
									AllTrim(SE1->E1_NUM)+AllTrim(E1_PARCELA),;//Documento
									(E1_SALDO-nVlrAbat)						,;//Valor do Titulo
									SE1->E1_VENCTO							,;//Vencimento               // ALTERADO EM 20.09.2010 ERA E1_VENCREA, MAS TAVA DANDO ERRO ERRO DE FATOR DE VENCTO
									SEE->EE_CODEMP                      	,;//Convenio
									cNroDoc  								,;//Sequencial
									Iif(SE1->E1_DECRESC > 0,.t.,.f.)		,;//Se tem desconto
									SE1->E1_PARCELA							,;//Parcela
									aDadosBanco[3])							  //Agencia Completa

		aDadosTit := {	AllTrim(SE1->E1_NUM) + AllTrim(SE1->E1_PARCELA)	,;  //	[1]	Numero do titulo
						SE1->E1_EMISSAO									,;  //	[2]	Data da emissao do titulo
						dDataBase										,;  //	[3]	Data da emissao do boleto
						SE1->E1_VENCTO									,;  //	[4]	Data do vencimento
						(SE1->E1_SALDO - nVlrAbat)						,;  //	[5]	Valor do titulo
						aCB_RN_NN[3]									,;  //	[6]	Nosso numero (Ver formula para calculo)
						SE1->E1_PREFIXO									,;  //	[7]	Prefixo da NF
						SE1->E1_TIPO									,;  //	[8]	Tipo do Titulo
						AllTrim(SE1->E1_NUM) + IIF(!Empty(SE1->E1_PARCELA)," - " + AllTrim(SE1->E1_PARCELA) ,"") }   //	[9]	Numero Titulo + - + Parcela


		//GRAVACAO DO NUMBCO COM DIGITO VERIFICADOR
		DbSelectArea("SE1")

		If aDadosBanco[1] == "001"
			cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),1,11)+SubStr(Alltrim(aCB_RN_NN[3]),13,1)
		ElseIf aDadosBanco[1] == "237"
			cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),4,13) 
		ElseIf aDadosBanco[1] == "341"
			cNumBco := SubStr(aCB_RN_NN[3],5,8)
		ElseIf aDadosBanco[1] == "033"
			cNumBco := Right(aCB_RN_NN[3],12)
		EndIf

		RecLock("SE1",.f.)
		If Empty(Alltrim(SE1->E1_NUMBCO))
			SE1->E1_NUMBCO 	:= StrTran(cNumBco,"-","") //cNumBco
		Endif

			SE1->E1_PORTADO := aDadosBanco[1] //Banco
			SE1->E1_AGEDEP  := cAgencia		  //Agencia
			SE1->E1_CONTA   := cConta		  //Conta
		SE1->(Msunlock()) 
		SE1->(DbCommit())


		//aDadCaoa := xChasTit(SE1->E1_FILIAL,SE1->E1_NUM)
		aDadCaoa := xChasTit(SE1->E1_FILORIG,SE1->E1_NUM)

		If xBanco == nil
			If Marked("E1_OK") .OR. lsigVei
				Impres2(oPrint,aDadosEmp,aDadosTit,aDadosBanco,aDatSacado,aBolText,aCB_RN_NN,aDadCaoa)
				nX := nX + 1
			EndIf
		Else
			Impres2(oPrint,aDadosEmp,aDadosTit,aDadosBanco,aDatSacado,aBolText,aCB_RN_NN,aDadCaoa)
			nX := nX + 1
		EndIf
	
		DbSelectArea("SE1")
		SE1->(dbSkip())
		IncProc()
		nI := nI + 1

	EndDo

	oPrint:EndPage()     // Finaliza a pagina
	//If MV_PAR20 == 1 //Nao manda por e-mail
	
	If !lsigVei
		oPrint:Preview()// Visualiza antes de imprimir
	Endif
	//EndIf

	FwFreeObj(oPrint)

Return nil


/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ Modulo10 ³ Autor ³                       ³ Data ³ 13/10/03 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DO BOLETO LASE DO ITAU COM CODIGO DE BARRAS      ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Especifico Del Valle                                       ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

Static Function Modulo10(cData)
	Local L,D,P := 0
	Local B     := .F.

	L := Len(cData)  //TAMANHO DE BYTES DO CARACTER
	B := .T.
	D := 0     //DIGITO VERIFICADOR
	
	While L > 0
	
		P := Val(SubStr(cData, L, 1))
		If (B)
			P := P * 2
			If P > 9
				P := P - 9
			EndiF
		EndiF
	
		D := D + P
		L := L - 1
		B := !B
	
	EndDo
	
	D := 10 - (Mod(D,10))
	
	If D == 10
		D := 0
	EndiF

Return(D)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ Modulo11 ³ Autor ³                       ³ Data ³ 29/11/06 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DO BOLETO LASER                                  ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
Static Function Modulo11(cData,cBanc)
	Local L, D, P := 0
	
	Do Case
		Case cBanc == "001"  // Banco do brasil
			L := Len(cdata)
			D := 0
			P := 10
			While L > 0
				P := P - 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 2
					P := 10
				EndiF
				L := L - 1
			EndDo
			D := mod(D,11)
			If D == 10
				D := "X"
			Else
				D := AllTrim(Str(D))
			EndIF

		Case cBanc == "341" .Or. cBanc == "453" .Or. cBanc == "399" .or. cBanc == "422" // Itau/Mercantil/Rural/HSBC/Safra

			L := Len(cdata)
			D := 0
			P := 1
			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo
			D := 11 - (mod(D,11))

			If (D == 10 .Or. D == 11) .and. (cBanc == "341" .or. cBanc == "422")
				D := 1
			EndIF
			If (D == 1 .Or. D == 0 .Or. D == 10 .Or. D == 11) .and. (cBanc == "289" .Or. cBanc == "453" .Or. cBanc == "399")
				D := 0
			EndIF
			D := AllTrim(Str(D))

		Case cBanc == "237"// Bradesco Calculo do Modulo11 base 7

			L := Len(cdata)
			D := 0
			P := 2

			While L > 0
				D := D + Val(SubStr(cdata, L, 1)) * P
				P := P + 1
				L := L - 1
				IF P = 8
					P:= 2
				EndIF
			EndDo

			If mod(D,11) = 0
				D := str(0)
			Else
				D := str(11 - (mod(D,11)))
			EndIF

			If D = str(10)
				D := "P"
			EndIF

			D := AllTrim(D)

		Case cBanc == "389" //Mercantil

			L := Len(cdata)
			D := 0
			P := 1
			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo
			D := mod(D,11)
			If D == 1 .Or. D == 0
				D := 0
			Else
				D := 11 - D
			EndIF
			D := AllTrim(Str(D))

		Case cBanc == "479"  //BOSTON

			L := Len(cdata)
			D := 0
			P := 1
			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo
			D := Mod(D*10,11)
			If D == 10
				D := 0
			EndIF
			D := AllTrim(Str(D))

		Case cBanc == "409"  //UNIBANCO

			L := Len(cdata)
			D := 0
			P := 1
			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo
			D := Mod(D*10,11)
			If D == 10 .or. D == 0
				D := 0
			EndIF
			D := AllTrim(Str(D))

		Case cBanc == "356"  //Real

			L := Len(cdata)
			D := 0
			P := 1

			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo

			D := Mod(D*10,11)

			If D == 10 .or. D == 0
				D := 0
			EndIF

			D := AllTrim(Str(D))

		Case cBanc == "748"// Sicredi Calculo do Modulo11 base 7

			L := Len(cdata)
			D := 0
			P := 2

			While L > 0
				D := D + Val(SubStr(cdata, L, 1)) * P
				P := P + 1
				L := L - 1
				IF P = 8
					P:= 2
				EndIF
			EndDo

			If mod(D,11) = 0
				D := str(0)
			Else
				D := str(11 - (mod(D,11)))
			EndIF

			If D = str(10)
				D := "P"
			EndIf

			D := AllTrim(D)

		Otherwise

			L := Len(cdata)
			D := 0
			P := 1
			While L > 0
				P := P + 1
				D := D + (Val(SubStr(cData, L, 1)) * P)
				If P = 9
					P := 1
				EndIF
				L := L - 1
			EndDo
			D := 11 - (mod(D,11))
			If (D == 10 .Or. D == 11)
				D := 1
			EndIF
			D := AllTrim(Str(D))
	EndCase

Return(D)

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³Ret_cBarra³ Autor ³                       ³ Data ³ 29/11/06 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DO BOLETO LASER                                  ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
Static Function Ret_cBarra(cBanco,cAgencia,cConta,cDacCC,cCarteira,cNroDoc,nValor,dvencimento,cConvenio,cSequencial,_lTemDesc,_cParcela,_cAgCompleta,_NSOMA,_NDVCALC,_NmULT,_CNOSSONUM,_LGEROU,_AAREA)

	Local cCodEmp         := StrZero(Val(SubStr(cConvenio,1,6)),6)
	Local cNumSeq         := strzero(val(Right(cSequencial,5)),5)
	Local blvalorfinal    := strzero((nValor*100),10)
	Local cNNumSDig       := cCpoLivre := cCBSemDig := cCodBarra := cNNum := cFatVenc := ''
	Local cNossoNum
	Local _cDigito        := ""
	Local _cSuperDig      := ""
	
	IF Substr(cBanco,1,3) == '341'
		cCarteira := Right(cCarteira,3)
	Else
		cCarteira := Right(cCarteira,2)
	Endif

	_cParcela := NumParcela(_cParcela)
	if dvencimento >= CtoD('22/02/2025')
		cFatVenc  := STRZERO(1000 + (dvencimento - CtoD("22/02/2025")),4)		//Fator Vencimento - POSICAO DE 06 A 09
	Else
		cFatVenc  := STRZERO(dvencimento - CtoD("07/10/1997"),4)		//Fator Vencimento - POSICAO DE 06 A 09
	EndIf
	//-------- Definicao da LINHA DIGITAVEL (Representacao Numerica)
	//	Campo 1			Campo 2			Campo 3			Campo 4		Campo 5
	//	AAABC.CCDDX		DDDDD.DDFFFY	FGGGG.GGHHHZ	K			UUUUVVVVVVVVVV

	//Campo Livre (Definir campo livre com cada banco)
	Do Case
	Case Substr(cBanco,1,3) == "001"  // Banco do brasil

		If Len(AllTrim(cConvenio)) == 7
			
			cNNumSDig := AllTrim(cConvenio)+strzero(val(cSequencial),10) 	// Nosso Numero sem digito
			cNNum 	  := cNNumSDig											// Nosso Numero com digito
			cNossoNum := cNNumSDig											// Nosso Numero para impressao
			cCpoLivre := "000000"+cNNumSDig+cCarteira						// cCpoLivre := "000000"+cNNumSDig+AllTrim(cConvenio)+strzero(val(cSequencial),10)+ cCarteira

		Else
			cNNumSDig := cCodEmp+cNumSeq										//Nosso Numero sem digito
			cNNum     := cNNumSDig + modulo11(cNNumSDig,SubStr(cBanco,1,3))		//Nosso Numero com digito
			cNossoNum := cNNumSDig +"-"+ modulo11(cNNumSDig,SubStr(cBanco,1,3))	//Nosso Numero para impressao
			cCpoLivre := cNNumSDig+cAgencia + StrZero(Val(cConta),8) + cCarteira

		Endif

	Case Substr(cBanco,1,3) == "033"

		cNumSeq   := strzero(val(cNumSeq),12)
		cNNumSDig := cNumSeq								//Nosso Numero sem digito
		cNNum     := cNumSeq								//Nosso Numero
		cNossoNum := cNNumSDig +"-"+ sMod11(cNNumSDig,2,9)	//Nosso Numero para impressao
		cCpoLivre := "9" + cCodEmp + cNNumSDig + sMod11(cNNumSDig,2,9) + "0" + cCarteira

	Case Substr(cBanco,1,3) == "389" // Banco mercantil
		
		cNNumSDig := "09"+cCarteira+ strzero(val(cSequencial),6)														//Nosso Numero sem digito
		cNNum     := "09"+cCarteira+ strzero(val(cSequencial),6) + modulo11(cAgencia+cNNumSDig,SubStr(cBanco,1,3))		//Nosso Numero
		cNossoNum := "09"+cCarteira+ strzero(val(cSequencial),6) + "-" + modulo11(cAgencia+cNNumSDig,SubStr(cBanco,1,3))//Nosso Numero para impressao
		cCpoLivre := cAgencia + cNNum + StrZero(Val(SubStr(cConvenio,1,9)),9)+Iif(_lTemDesc,"0","2")

		//uÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ¿
		//³Composicao do Campo Livre (25 posicoes)                              ³
		//³                                                                     ³
		//³20 a 23 - (04) - Agencia cedente (sem o digito), completar com zeros ³
		//³                 a esquerda se necessario	                        ³
		//³24 a 25 - (02) - Carteira                                            ³
		//³26 a 36 - (11) - Nosso Numero (sem o digito verificador)             ³
		//³37 a 43 - (07) - Conta do cedente, sem o digito verificador, complete³
		//³                 com zeros a esquerda, se necessario                 ³
		//³44 a 44 - (01) - Fixo "0"                                            ³
		//³                                                                     ³
		//³Composicao do Nosso Numero                                           ³
		//³01 a 02 - (02) - Numero da Carteira (SEE->EE_SUBCTA)                 ³
		//³                 06 para Sem Registro 19 para Com Registro           ³
		//³03 a 13 - (11) - Nosso Numero (SEE->EE_FAXATU)                       ³
		//³04 a 14 - (01) - Digito do Nosso Numero (Modulo 11)                  ³
		//ÀÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ

	Case Substr(cBanco,1,3) == "237" // Banco bradesco

		cNrDoc := Right(cSequencial,11)
		cNNumSDig := Right(cCarteira,2) + cNrDoc																//Nosso Numero sem digito
		cNNum := cNNumSDig + AllTrim( modulo11( cNNumSDig ) )													//Nosso Numero
		cNossoNum := Right(cCarteira,2) + '/'+ Right(cNrDoc,11) + '-' + AllTrim( modulo11( cNNumSDig,"237" ) )	//Nosso Numero para impressao
		cCpoLivre := cAgencia + Right(cCarteira,2) + cNrDoc + StrZero(Val(cConta),7) + "0"

	Case Substr(cBanco,1,3)$("341")  // Banco Itau
		
		cNNumSDig := cCarteira + strzero(val( cSequencial ), 8 )																											//Nosso Numero sem digito
		cNNum     := cCarteira + strzero(val( cSequencial ), 8 )  + AllTrim( Str( modulo10( StrZero(Val(cAgencia),4) + StrZero(Val(cConta),5)+cNNumSDig ) ) )				//Nosso Numero
		cNossoNum := cCarteira + "/" + strzero(val( cSequencial ), 8 ) + '-' + AllTrim( Str( modulo10( StrZero(Val(cAgencia),4) + StrZero(Val(cConta),5) + cNNumSDig ) ) )	//Nosso Numero para impressao
		cCpoLivre := cNNumSDig+AllTrim( Str( modulo10( StrZero(Val(cAgencia),4) + StrZero(Val(cConta),5)+cNNumSDig ) ) )+StrZero(Val(cAgencia),4) + StrZero(Val(cConta),5)+AllTrim( Str( modulo10( StrZero(Val(cAgencia),4) + StrZero(Val(cConta),5) ) ) )+"000"

	Case Substr(cBanco,1,3) == "453"  // Banco rural

		cNNumSDig := strzero(val(cSequencial),7)								//Nosso Numero sem digito
		cNNum     := cNNumSDig + AllTrim( Str( modulo10( cNNumSDig ) ) )		//Nosso Numero
		cNossoNum := cNNumSDig + "-" + AllTrim( Str( modulo10( cNNumSDig ) ) )	//Nosso Numero para impressao
		cCpoLivre := "0"+StrZero(Val(cAgencia),3) + StrZero(Val(cConta),10)+cNNum+"000"

	Case Substr(cBanco,1,3) == "399"  // Banco HSBC
		
		cNNumSDig := StrZero(Val(SubStr(cConvenio,1,5)),5)+strzero(val(cSequencial),5) 	//Nosso Numero sem digito
		cNNum     := cNNumSDig + modulo11(cNNumSDig,SubStr(cBanco,1,3))					//Nosso Numero
		cNossoNum := cNNumSDig + "-" + modulo11(cNNumSDig,SubStr(cBanco,1,3))			//Nosso Numero para impressao
		cCpoLivre := cNNum+StrZero(Val(cAgencia),4) + StrZero(Val(cConta),7)+"001"

	Case Substr(cBanco,1,3) == "422"  // Banco Safra
		
		cNNumSDig := strzero(val(cSequencial),8)								//Nosso Numero sem digito
		cNNum     := cNNumSDig + modulo11(cNNumSDig,SubStr(cBanco,1,3))			//Nosso Numero
		cNossoNum := cNNumSDig  + "-" + modulo11(cNNumSDig,SubStr(cBanco,1,3))	//Nosso Numero para impressao
		cCpoLivre := "7" + StrZero(Val(cAgencia),4) + StrZero(Val(cConta),10) + cNNum + "2"

	Case Substr(cBanco,1,3) == "479" // Banco Boston
		
		cNumSeq   := strzero(val(cSequencial),8)			//Nosso Numero sem digito
		cCodEmp   := StrZero(Val(SubStr(cConvenio,1,9)),9)	//Nosso Numero
		cNNumSDig := strzero(val(cSequencial),8)			//Nosso Numero para impressao
		cNNum     := cNNumSDig + modulo11(cNNumSDig,SubStr(cBanco,1,3))
		cNossoNum := cNNumSDig + "-" + modulo11(cNNumSDig,SubStr(cBanco,1,3))
		cCpoLivre := cCodEmp + "000000" + cNNum + "8"

	Case Substr(cBanco,1,3) == "409" // Banco UNIBANCO
		
		cNumSeq    := strzero(val(cSequencial),10)								//Nosso Numero sem digito
		cCodEmp    := StrZero(Val(SubStr(cConvenio,1,9)),9)						//Nosso Numero
		cNNumSDig  := strzero(val(cSequencial),10)								//Calculo do super digito
		_cDigito   := modulo11(cNNumSDig,SubStr(cBanco,1,3))
		_cSuperDig := modulo11("1" + cNNumSDig + _cDigito,SubStr(cBanco,1,3))
		cNNum      := "1" + cNNumSDig + _cDigito + _cSuperDig					//Nosso Numero para impressao
		cNossoNum  := "1/" + cNNumSDig + "-" + _cDigito + "/" + _cSuperDig
		cCpoLivre  := "04" + SubStr(DtoS(dvencimento),3,6) + StrZero(Val(StrTran(_cAgCompleta,"-","")),5) + cNNumSDig + _cDigito + _cSuperDig	// O codigo fixo "04" e para a combranco som registro

	Case Substr(cBanco,1,3) == "356" // Banco REAL
		
		cNumSeq   := strzero(val(cNumSeq),13)
		cNNumSDig := cNumSeq					//Nosso Numero sem digito
		cNNum     := cNumSeq					//Nosso Numero
		cNossoNum := cNNum						//Nosso Numero para impressao
		cCpoLivre := StrZero(Val(cAgencia),4) + StrZero(Val(cConta),7) + AllTrim(Str( modulo10( StrZero(Val(cAgencia),4) + StrZero(Val(cConta),7)+cNNumSDig ) ) ) + cNNumSDig


	EndCase

	cCBSemDig := cBanco + cFatVenc + blvalorfinal + cCpoLivre									//Dados para Calcular o Dig Verificador Geral
	cCodBarra := cBanco + Modulo11(cCBSemDig) + cFatVenc + blvalorfinal + cCpoLivre				//Codigo de Barras Completo

	//Digito Verificador do Primeiro Campo
	cPrCpo   := cBanco + SubStr(cCodBarra,20,5)
	cDvPrCpo := AllTrim(Str(Modulo10(cPrCpo)))

	//Digito Verificador do Segundo Campo
	cSgCpo   := SubStr(cCodBarra,25,10)
	cDvSgCpo := AllTrim(Str(Modulo10(cSgCpo)))

	//Digito Verificador do Terceiro Campo
	cTrCpo   := SubStr(cCodBarra,35,10)
	cDvTrCpo := AllTrim(Str(Modulo10(cTrCpo)))

	//Digito Verificador Geral
	cDvGeral := SubStr(cCodBarra,5,1)

	//Linha Digitavel
	cLindig := SubStr(cPrCpo,1,5) + "." + SubStr(cPrCpo,6,4) + cDvPrCpo + " "   //primeiro campo
	cLinDig += SubStr(cSgCpo,1,5) + "." + SubStr(cSgCpo,6,5) + cDvSgCpo + " "   //segundo campo
	cLinDig += SubStr(cTrCpo,1,5) + "." + SubStr(cTrCpo,6,5) + cDvTrCpo + " "   //terceiro campo
	cLinDig += " " + cDvGeral              										//dig verificador geral
	cLinDig += "  " + SubStr(cCodBarra,6,4)+SubStr(cCodBarra,10,10)  			// fator de vencimento e valor nominal do titulo
	

Return({cCodBarra,cLinDig,cNossoNum})

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±eiiiiiiiiiiÑiiiiiiiiiiËiiiiiiiÑiiiiiiiiiiiiiiiiiiiiËiiiiiiÑiiiiiiiiiiiii»±±
±±ºFun‡„o    ³NumParcelaº Autor ³                    º Data ³  30/11/06   º±±
±±ÌiiiiiiiiiiØiiiiiiiiiieiiiiiiiÏiiiiiiiiiiiiiiiiiiiieiiiiiiÏiiiiiiiiiiiii¹±±
±±ºDescri‡„o ³ Ajusta a parcela.                                          º±±
±±º          ³                                                            º±±
±±ÌiiiiiiiiiiØiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¹±±
±±ºUso       ³ Generico                                                   º±±
±±ÈiiiiiiiiiiÏiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

Static Function NumParcela(_cParcela)
	Local _cRet := ""
	
	If ASC(_cParcela) >= 65 .or. ASC(_cParcela) <= 90
		_cRet := StrZero(Val(Chr(ASC(_cParcela)-16)),2)
	Else
		_cRet := StrZero(Val(_cParcela),2)
	Endif

Return(_cRet)


/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±eiiiiiiiiiiÑiiiiiiiiiiËiiiiiiiÑiiiiiiiiiiiiiiiiiiiiËiiiiiiÑiiiiiiiiiiiii»±±
±±ºFun‡„o    ³VALIDPERG º Autor ³                    º Data ³  03/05/00   º±±
±±ÌiiiiiiiiiiØiiiiiiiiiieiiiiiiiÏiiiiiiiiiiiiiiiiiiiieiiiiiiÏiiiiiiiiiiiii¹±±
±±ºDescri‡„o ³ Verifica a existencia das perguntas criando-as caso seja   º±±
±±º          ³ necessario (caso nao existam).                             º±±
±±ÌiiiiiiiiiiØiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¹±±
±±ºUso       ³ Programa principal                                         º±±
±±ÈiiiiiiiiiiÏiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiiii¼±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

// Static Function ValidPerg()
// Trecho descontinuado BSO MigCli
//
//    Local _sAlias := Alias()
//    Local aRegs   := {}
//    Local i,j
//
//    dbSelectArea("SX1")
//    dbSetOrder(1)
//
//    cPerg := PADR(cPerg,10)
//    aAdd(aRegs,{cPerg,"01","De Prefixo     ?","","","mv_ch1","C",TamSX3("E1_PREFIXO")[1],0,0,"G","","MV_PAR01","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"02","Ate Prefixo    ?","","","mv_ch2","C",TamSX3("E1_PREFIXO")[1],0,0,"G","","MV_PAR02","","","","ZZZ"     ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"03","De Numero      ?","","","mv_ch3","C",TamSX3("F2_DOC")[1]    ,0,0,"G","","MV_PAR03","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"04","Ate Numero     ?","","","mv_ch4","C",TamSX3("F2_DOC")[1]    ,0,0,"G","","MV_PAR04","","","","ZZZZZZ"  ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"05","De Parcela     ?","","","mv_ch5","C",TamSX3("E1_PARCELA")[1],0,0,"G","","MV_PAR05","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"06","Ate Parcela    ?","","","mv_ch6","C",TamSX3("E1_PARCELA")[1],0,0,"G","","MV_PAR06","","","","Z"       ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"07","De Portador    ?","","","mv_ch7","C",3                      ,0,0,"G","","MV_PAR07","","","",""        ,"","","","","","","","","","","","","","","","","","","","","SA6","","","",""})
//    aAdd(aRegs,{cPerg,"08","Ate Portador   ?","","","mv_ch8","C",3                      ,0,0,"G","","MV_PAR08","","","","ZZZ"     ,"","","","","","","","","","","","","","","","","","","","","SA6","","","",""})
//    aAdd(aRegs,{cPerg,"09","De Cliente     ?","","","mv_ch9","C",TamSX3("A1_COD")[1]    ,0,0,"G","","MV_PAR09","","","",""        ,"","","","","","","","","","","","","","","","","","","","","SA1","","","",""})
//    aAdd(aRegs,{cPerg,"10","Ate Cliente    ?","","","mv_cha","C",TamSX3("A1_COD")[1]    ,0,0,"G","","MV_PAR10","","","","ZZZZZZ"  ,"","","","","","","","","","","","","","","","","","","","","SA1","","","",""})
//    aAdd(aRegs,{cPerg,"11","De Loja        ?","","","mv_chb","C",TamSX3("A1_LOJA")[1]   ,0,0,"G","","MV_PAR11","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"12","Ate Loja       ?","","","mv_chc","C",TamSX3("A1_LOJA")[1]   ,0,0,"G","","MV_PAR12","","","","ZZ"      ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"13","De Emissao     ?","","","mv_chd","D",8                      ,0,0,"G","","MV_PAR13","","","","01/01/80","","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"14","Ate Emissao    ?","","","mv_che","D",8                      ,0,0,"G","","MV_PAR14","","","","31/12/03","","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"15","De Vencimento  ?","","","mv_chf","D",8                      ,0,0,"G","","MV_PAR15","","","","01/01/80","","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"16","Ate Vencimento ?","","","mv_chg","D",8                      ,0,0,"G","","MV_PAR16","","","","31/12/03","","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"17","Do Bordero     ?","","","mv_chh","C",6                      ,0,0,"G","","MV_PAR17","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"18","Ate Bordero    ?","","","mv_chi","C",6                      ,0,0,"G","","MV_PAR18","","","","ZZZZZZ"  ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"19","SubConta       ?","","","mv_chj","C",3                      ,0,1,"G","","MV_PAR19","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"20","Banco          ?","","","mv_chk","C",3                      ,0,1,"G","","MV_PAR20","","","",""        ,"","","","","","","","","","","","","","","","","","","","","SA6","","","",""})
//    aAdd(aRegs,{cPerg,"21","Agencia        ?","","","mv_chl","C",5                      ,0,1,"G","","MV_PAR21","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//    aAdd(aRegs,{cPerg,"22","Conta          ?","","","mv_chm","C",10                     ,0,1,"G","","MV_PAR22","","","",""        ,"","","","","","","","","","","","","","","","","","","","",""   ,"","","",""})
//
//    //aAdd(aRegs,{cPerg,"20","Env.E-mail     ?","","","mv_chk","N",1,0,2,"C","","MV_PAR20","Nao","","","","","Sim","","","","","","","","","","","","","","","","","","","","","","","",""})
//
//    For i:=1 to Len(aRegs)
//        If !dbSeek(cPerg+aRegs[i,2])
//            RecLock("SX1",.T.)
//            For j:=1 to FCount()
//                If j <= Len(aRegs[i])
//                    FieldPut(j,aRegs[i,j])
//                Endif
//            Next
//            MsUnlock()
//        Endif
//    Next
//
//    dbSelectArea(_sAlias)
//
// Return()

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³  Impress ³ Autor ³                       ³ Data ³ 29/11/06 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ IMPRESSAO DO BOLETO LASER                                  ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/
Static Function Impres2(oPrint,aDadosEmp,aDadosTit,aDadosBanco,aDatSacado,aBolText,aCB_RN_NN,aDadCaoa)

	LOCAL oFont8
	LOCAL oFont11c
	LOCAL oFont11
	LOCAL oFont10
	LOCAL oFont13
	LOCAL oFont16n
	LOCAL oFont15
	LOCAL oFont14n
	LOCAL oFont24
	LOCAL nI := 0
	LOCAL nLin1 := 0
	LOCAL nLin2 := 0
	LOCAL nLin3 := 0
	LOCAL nTiLin1 := 0
	LOCAL nTiLin2 := 0
	LOCAL nTiLin3 := 0
	LOCAL nz := 0

	Local cBitmap      := "\SYSTEM\001.BMP" // Logo da empresa

	//Parametros de TFont.New()
	//1.Nome da Fonte (Windows)
	//3.Tamanho em Pixels
	//5.Bold (T/F)
	oFont8   := TFont():New("Arial"      ,9,10,.T.,.F.,5,.T.,5,.T.,.F.)
	oFont10  := TFont():New("Arial"      ,9,14,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont11  := TFont():New("Arial"      ,9,16,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont11c := TFont():New("Courier New",9,12,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont13  := TFont():New("Arial"      ,9,13,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont14n := TFont():New("Arial"      ,9,14,.T.,.F.,5,.T.,5,.T.,.F.)
	oFont15  := TFont():New("Arial"      ,9,18,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont15n := TFont():New("Arial"      ,9,20,.T.,.F.,5,.T.,5,.T.,.F.)
	oFont16n := TFont():New("Arial"      ,9,16,.T.,.F.,5,.T.,5,.T.,.F.)
	oFont20  := TFont():New("Arial"      ,9,26,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont21  := TFont():New("Arial"      ,9,21,.T.,.T.,5,.T.,5,.T.,.F.)
	oFont24  := TFont():New("Arial"      ,9,24,.T.,.T.,5,.T.,5,.T.,.F.)
	oBrush1  := TBrush():New( , CLR_BLACK )

	oPrint:StartPage()   // Inicia uma nova pagina



	/******************/
	/* PRIMEIRA PARTE */
	/******************/

	nRow1   := -10
	nLin1   := 30
	nTiLin1 := 5

	tms_Line(oPrint,nRow1 + 0150,500,nRow1 + 0070, 500)
	tms_Line(oPrint,nRow1 + 0150,710,nRow1 + 0070, 710)
	tms_Line(oPrint,nRow1 + 0150,100,nRow1 + 0150,2200)

	If aDadosBanco[1] $ "237/033"
		oPrint:Say( nRow1 + nTiLin1 + 0120,100,aDadosBanco[2],oFont11 )			// [2]Nome do Banco
	Elseif aDadosBanco[1] == "001"
		oPrint:SayBitMap(nRow1 + nLin1 + 0120,100,cBitMap,0050,0050)
		oPrint:Say( nRow1 + nLin1 + 0084,170,aDadosBanco[2],oFont11 )			// [2]Nome do Banco
	Else
		oPrint:Say( nRow1 + nTiLin1 + 0084,100,aDadosBanco[2],oFont13 )			// [2]Nome do Banco
	EndIf

	If aDadosBanco[1] $ "341/033"
		oPrint:Say( nRow1 + nTiLin1 + 0140,513,aDadosBanco[1]+"-7",oFont20 )		// [1]Numero do Banco
	ElseIf aDadosBanco[1] == "409"
		oPrint:Say( nRow1 + nTiLin1 + 0140,513,aDadosBanco[1]+"-0",oFont20 )		// [1]Numero do Banco
	ElseIf aDadosBanco[1] == "237"
		oPrint:Say( nRow1 + nTiLin1 + 0140,513,aDadosBanco[1]+"-2",oFont20 )	    //	[1]Numero do Banco
	Else
		oPrint:Say( nRow1 + nTiLin1 + 0140,513,aDadosBanco[1]+"-9",oFont20 )		// [1]Numero do Banco
	Endif

	oPrint:Say( nRow1 + nTiLin1 + 0135,1830,"Comprovante de Entrega",oFont10)

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow1 + nTiLin1 + 0175,100 ,"Beneficiario",oFont8)
	Else
		oPrint:Say( nRow1 + nTiLin1 + 0175,100 ,"Cedente",oFont8)
	EndIf

	oPrint:Say( nRow1 + nLin1 + 0200,100 ,aDadosEmp[1],oFont10)				//Nome + CNPJ

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow1 + nTiLin1 + 0175,1060,"Agencia/Codigo Beneficiario",oFont8)
	Else
		oPrint:Say( nRow1 + nTiLin1 + 0175,1060,"Agencia/Codigo Cedente",oFont8)
	EndIf

	// alterado em 16.09.2010 - incluido o digito da agencia para o banco do brasil
	If aDadosBanco[1] == "001"
		//oPrint:Say( nRow1 + nTiLin1 + 0200,1060,aDadosBanco[3]+"-"+aDadosBanco[7]+"/"+STR(VAL(aDadosBanco[4]),4)+"-"+aDadosBanco[5],oFont10)
		oPrint:Say( nRow1 + nLin1 + 0200,1060,Alltrim(aDadosBanco[3]+"-"+aDadosBanco[7]+"/"+aDadosBanco[4]+"-"+aDadosBanco[5]),oFont10)
	else
		oPrint:Say( nRow1 + nLin1 + 0200,1060,aDadosBanco[3]+"/"+aDadosBanco[4]+"-"+aDadosBanco[5],oFont10)
	endif

	oPrint:Say( nRow1 + nTiLin1 + 0175,1510,"Nro.Documento",oFont8)
	oPrint:Say( nRow1 + nLin1   + 0200,1510,aDadosTit[7]+aDadosTit[1],oFont10) //Prefixo +Numero+Parcela

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow1 + nTiLin1 + 0270,100 ,"Pagador",oFont8)
	Else
		oPrint:Say( nRow1 + nTiLin1 + 0270,100 ,"Sacado",oFont8)
	EndIf

	oPrint:Say( nRow1 + nLin1 + 0300,100 ,left(aDatSacado[1],40),oFont10)				//Nome

	oPrint:Say( nRow1 + nTiLin1 + 0270,1060,"Vencimento",oFont8)
	oPrint:Say( nRow1 + nLin1 + 0300,1060,StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4),oFont10)

	oPrint:Say( nRow1 + nTiLin1 + 0270,1510,"Valor do Documento",oFont8)
	oPrint:Say( nRow1 + nLin1 + 0300,1550,AllTrim(Transform(aDadosTit[5],"@E 999,999,999.99")),oFont10)

	oPrint:Say( nRow1 + nTiLin1 + 0400,0100,"Recebi(emos) o bloqueto/titulo"	,oFont10 )
	oPrint:Say( nRow1 + nTiLin1 + 0450,0100,"com as caracteristicas acima."	    ,oFont10 )
	oPrint:Say( nRow1 + nTiLin1 + 0370,1060,"Data"								,oFont8  )
	oPrint:Say( nRow1 + nTiLin1 + 0370,1410,"Assinatura"						,oFont8  )
	oPrint:Say( nRow1 + nTiLin1 + 0470,1060,"Data"								,oFont8  )
	oPrint:Say( nRow1 + nTiLin1 + 0470,1410,"Entregador"						,oFont8  )

	tms_Line(oPrint,nRow1 + 0250, 100,nRow1 + 0250,1900 )
	tms_Line(oPrint,nRow1 + 0350, 100,nRow1 + 0350,1900 )
	tms_Line(oPrint,nRow1 + 0450,1050,nRow1 + 0450,1900 )
	tms_Line(oPrint,nRow1 + 0550, 100,nRow1 + 0550,2200 )

	tms_Line(oPrint,nRow1 + 0550,1050,nRow1 + 0150,1050 )
	tms_Line(oPrint,nRow1 + 0550,1400,nRow1 + 0350,1400 )
	tms_Line(oPrint,nRow1 + 0350,1500,nRow1 + 0150,1500 )
	tms_Line(oPrint,nRow1 + 0550,1900,nRow1 + 0150,1900 )

	oPrint:Say( nRow1 + nTiLin1 + 0185,1910,"(  )Mudou-se"					,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0220,1910,"(  )Ausente"					,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0255,1910,"(  )Nao existe nº indicado"	,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0290,1910,"(  )Recusado"					,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0325,1910,"(  )Nao procurado"				,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0360,1910,"(  )Endereco insuficiente"		,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0395,1910,"(  )Desconhecido"				,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0430,1910,"(  )Falecido"					,oFont8 )
	oPrint:Say( nRow1 + nTiLin1 + 0465,1910,"(  )Outros(anotar no verso)"	,oFont8 )

	/*****************/
	/* SEGUNDA PARTE */
	/*****************/

	nRow2   := -20
	nLin2   := 30
	nTiLin2 := 10
	
	tms_Line(oPrint,nRow2 + 0710,100,nRow2 + 0710,2200)
	tms_Line(oPrint,nRow2 + 0710,500,nRow2 + 0630, 500)
	tms_Line(oPrint,nRow2 + 0710,710,nRow2 + 0630, 710)

	If aDadosBanco[1] $ "237/033"

		oPrint:Say( nRow2 + nLin2 + 0644,100,aDadosBanco[2],oFont11 )		// [2]Nome do Banco
	
	Elseif aDadosBanco[1] == "001"
	
		oPrint:SayBitMap(nRow2 + nLin2 + 0644,100,cBitMap,0050,0050)
		oPrint:Say( nRow2 + nLin2 + 0644,170,aDadosBanco[2],oFont11 )		// [2]Nome do Banco
	
	Else
	
		oPrint:Say(0644,100,aDadosBanco[2],oFont13 )		// [2]Nome do Banco
	
	EndIf

	If aDadosBanco[1] $ "341/033"
		oPrint:Say( nRow2 + nLin2 +0670,513,aDadosBanco[1]+"-7",oFont20 )	// [1]Numero do Banco
	ElseIf aDadosBanco[1] == "409"
		oPrint:Say( nRow2 + nLin2 +0670,513,aDadosBanco[1]+"-0",oFont20 )	// [1]Numero do Banco
	ElseIf aDadosBanco[1] == "237"
		oPrint:Say( nRow2 + nLin2 +0670,513,aDadosBanco[1]+"-2",oFont20 )	// 	[1]Numero do Banco
	Else
		oPrint:Say( nRow2 + nLin2 +0670,513,aDadosBanco[1]+"-9",oFont20 )	// [1]Numero do Banco
	EndIf

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow2 + nTiLin2 +0664,1800,"Recibo do Pagador",oFont10)
	Else
		oPrint:Say( nRow2 + nTiLin2 +0664,1800,"Recibo do Sacado",oFont10)
	EndIf

	tms_Line(oPrint,nRow2 + 0810, 100, nRow2 + 0810, 2200 )
	tms_Line(oPrint,nRow2 + 0910, 100, nRow2 + 0910, 2200 )
	tms_Line(oPrint,nRow2 + 0980, 100, nRow2 + 0980, 2200 )
	tms_Line(oPrint,nRow2 + 1050, 100, nRow2 + 1050, 2200 )

	tms_Line(oPrint,nRow2 + 0910, 500 , nRow2 + 1050,  500 )
	tms_Line(oPrint,nRow2 + 0980, 750 , nRow2 + 1050,  750 )
	tms_Line(oPrint,nRow2 + 0910, 1000, nRow2 + 1050, 1000 )
	tms_Line(oPrint,nRow2 + 0910, 1300, nRow2 + 0980, 1300 )
	tms_Line(oPrint,nRow2 + 0910, 1480, nRow2 + 1050, 1480 )

	oPrint:Say( nRow2 + nTiLin2 +0725,100 ,"Local de Pagamento",oFont8)
	If aDadosBanco[1] == "237"
		oPrint:Say( nRow2 + nTiLin2 +0740,400 ,"Pagavel preferencialmente nas agencias do Bradesco",oFont10)
	Elseif aDadosBanco[1] == "341"
		oPrint:Say( nRow2 + nTiLin2 + 0740,400 ,"Ate o vencimento, preferencialmente no Itau. Apos o vencimento, somente no Itau.",oFont10)
		oPrint:Say( nRow2 + nLin2   + 0765,400 ," ",oFont10)
	Elseif aDadosBanco[1] == "033"
		oPrint:Say( nRow2 + nTiLin2 + 0740,400 ,"Pagavel preferencialmente nas agencias do Banco Santander.",oFont10)
		oPrint:Say( nRow2 + nLin2   + 0765,400 ," ",oFont10)
	else
		oPrint:Say( nRow2 + nTiLin2 + 0740,400 ,"Pagavel em qualquer Banco ate o vencimento",oFont10)
		oPrint:Say( nRow2 + nLin2   + 0765,400 ," ",oFont10)
	EndIf

	oPrint:Say( nRow2 + nTiLin2 + 0725,1810,"Vencimento",oFont8)
	cString	:= StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4)
	nCol    := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow2 + nLin2 + 0750,nCol,cString,oFont11c)
	
	If aDadosBanco[1] == "341" .or. aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"
		oPrint:Say( nRow2 + nTiLin2 +0825,100 ,"Beneficiario",oFont8)
		oPrint:Say( nRow2 + nLin2 +0850,100 ,alltrim(aDadosEmp[1])+"-"+alltrim(aDadosEmp[6]),oFont10) //Nome + CNPJ
	Else
		oPrint:Say( nRow2 + nTiLin2 +0825,100 ,"Cedente",oFont8)
		oPrint:Say( nRow2 + nLin2 +0850,100 ,alltrim(aDadosEmp[1])+"-"+alltrim(aDadosEmp[6]),oFont10) //Nome + CNPJ
	EndIf

	If aDadosBanco[1] == "341" .or. aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"
		oPrint:Say( nRow2 + nTiLin2 +0825,1810,"Agencia/Codigo Beneficiario",oFont8)
	Else
		oPrint:Say( nRow2 + nTiLin2 +0825,1810,"Agencia/Codigo Cedente",oFont8)
	EndIf
	cString := Alltrim(aDadosBanco[3]+"-"+aDadosBanco[7]+"/"+aDadosBanco[4]+"-"+aDadosBanco[5])

	nCol := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow2 + nLin2 +0850,nCol,cString,oFont11c)

	oPrint:Say( nRow2 + nTiLin2 + 0925,100 ,"Data do Documento",oFont8)
	oPrint:Say( nRow2 + nLin2   + 0940,100, StrZero(Day(aDadosTit[2]),2) +"/"+ StrZero(Month(aDadosTit[2]),2) +"/"+ Right(Str(Year(aDadosTit[2])),4),oFont10)

	oPrint:Say( nRow2 + nTiLin2 + 0925,505 ,"Nro.Documento",oFont8)
	oPrint:Say( nRow2 + nLin2   + 0940,605 ,aDadosTit[7]+aDadosTit[1],oFont10) //Prefixo +Numero+Parcela

	oPrint:Say( nRow2 + nTiLin2 + 0925,1005,"Especie Doc.",oFont8)
	oPrint:Say( nRow2 + nLin2   + 0940,1050,"DM",oFont10) //Tipo do Titulo  ALTERADO EM 16.09.2010

	oPrint:Say( nRow2 + nTiLin2 + 0925,1305,"Aceite",oFont8)
	oPrint:Say( nRow2 + nLin2   + 0940,1400,"N",oFont10)

	oPrint:Say( nRow2 + nTiLin2 + 0925,1485,"Data do Processamento",oFont8)
	oPrint:Say( nRow2 + nLin2   + 0940,1550,StrZero(Day(aDadosTit[3]),2) +"/"+ StrZero(Month(aDadosTit[3]),2) +"/"+ Right(Str(Year(aDadosTit[3])),4),oFont10) // Data impressao

	oPrint:Say( nRow2 + nTiLin2 +0925,1810,"Nosso Numero",oFont8)

	If aDadosBanco[1] == "001"
		cString := Alltrim(aCB_RN_NN[3])
	Else
		cString := Alltrim(aDadosTit[6])
	EndIf

	nCol := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow2 + nLin2   + 0940,nCol,cString,oFont11c)
	oPrint:Say( nRow2 + nTiLin2 + 0995,100 ,"Uso do Banco",oFont8)
	oPrint:Say( nRow2 + nTiLin2 + 0995,505 ,"Carteira",oFont8)

	If aDadosBanco[1] == '237'
		oPrint:Say( nRow2 + nLin2 + 1010,555 ,substr(aDadosBanco[6],2,2),oFont10)
	else
		oPrint:Say( nRow2 + nLin2 + 1010,555 ,aDadosBanco[6],oFont10)
	endif

	oPrint:Say( nRow2 + nTiLin2 + 0995,755 ,"Especie"   ,oFont8)
	oPrint:Say( nRow2 + nTiLin2 + 1025,805 ,"R$"        ,oFont10)
	oPrint:Say( nRow2 + nTiLin2 + 0995,1005,"Quantidade",oFont8)
	oPrint:Say( nRow2 + nTiLin2 + 0995,1485,"Valor"     ,oFont8)
	oPrint:Say( nRow2 + nTiLin2 + 0995,1810,"Valor do Documento",oFont8)

	cString := Alltrim(Transform(aDadosTit[5],"@E 99,999,999.99"))
	nCol := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow2 + nLin2 + 1010,nCol,cString ,oFont11c)

	If aDadosBanco[1] == "341"
		oPrint:Say( nRow2 + nTiLin2 +1065,100 ,"Instrucoes de responsabilidade do BENEFICIARIO. Qualquer duvida sobre este boleto, contade o BENEFICIARIO",oFont8)
	Elseif aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"

		oPrint:Say( nRow2 + nTiLin2 +1065,100 ,"Instrucoes (Todas informacoes deste bloqueto sao de exclusiva responsabilidade do beneficiario)",oFont8)

		If !Empty(aDadCaoa)
			oPrint:Say( nRow2 + nLin2 +1110,100 ,"Pedido: " + Alltrim(aDadosTit[9]) ,oFont8)
			nLinChassi	:= nRow2 + nLin2 +1110
			For nz:= 1 to Len(aDadCaoa)
				nLinChassi += 50
				oPrint:Say( nLinChassi,100 ,"Chassi: " + Alltrim(aDadCaoa[nz]) ,oFont8)
			Next nz
		EndIf
	Else
		oPrint:Say( nRow2 + nTiLin2 +1065,100 ,"Instrucoes (Todas informacoes deste bloqueto sao de exclusiva responsabilidade do cedente)",oFont8)
	EndIf

	oPrint:Say( nRow2 + nLin2 + 1150 , 100 , aBolText[1] /*/+" "+AllTrim(Transform((aDadosTit[5]*0.02),"@E 99,999.99"))       /*/,oFont10)
	oPrint:Say( nRow2 + nLin2 + 1200 , 100 , aBolText[2] /*/+" "+AllTrim(Transform(((aDadosTit[5]*0.01)/30),"@E 99,999.99"))  /*/,oFont10)
	oPrint:Say( nRow2 + nLin2 + 1250 , 100 , aBolText[3],oFont10)
	oPrint:Say( nRow2 + nLin2 + 1300 , 100 , aBolText[4],oFont10)

	oPrint:Say( nRow2 + nTiLin2 + 1070 , 1825 , "(-)Desconto/Abatimento" , oFont8 )
	oPrint:Say( nRow2 + nTiLin2 + 1140 , 1825 , "(-)Outras Deducoes"     , oFont8 )
	oPrint:Say( nRow2 + nTiLin2 + 1210 , 1825 , "(+)Mora/Multa"          , oFont8 )
	oPrint:Say( nRow2 + nTiLin2 + 1280 , 1825 , "(+)Outros Acrescimos"   , oFont8 )
	oPrint:Say( nRow2 + nTiLin2 + 1350 , 1825 , "(=)Valor Cobrado"       , oFont8 )

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow2 + nTiLin2 +1415,100 ,"Pagador",oFont8)
	Else
		oPrint:Say( nRow2 + nTiLin2 +1415,100 ,"Sacado",oFont8)
	EndIf

	oPrint:Say( nRow2 + nLin2 +1430,400 ,LEFT(aDatSacado[1],45)+" ("+aDatSacado[2]+")",oFont10)
	oPrint:Say( nRow2 + nLin2 +1483,400 ,aDatSacado[3],oFont10)
	oPrint:Say( nRow2 + nLin2 +1536,400 ,aDatSacado[6]+"    "+aDatSacado[4]+" - "+aDatSacado[5],oFont10) // CEP+Cidade+Estado

	if aDatSacado[8] = "J"
		oPrint:Say( nRow2 + nLin2 +1589,400 ,"CNPJ: "+TRANSFORM(aDatSacado[7],"@R 99.999.999/9999-99"),oFont10) // CGC
	Else
		oPrint:Say( nRow2 + nLin2 +1589,400 ,"CPF: "+TRANSFORM(aDatSacado[7],"@R 999.999.999-99"),oFont10) 	// CPF
	EndIf

	If aDadosBanco[1] == "409"
		oPrint:Say( nRow2 + nLin2 +1589,1850,aDadosTit[6],oFont10)
	Else
		oPrint:Say( nRow2 + nLin2 +1589,1850,Substr(aDadosTit[6],1,3)+" "+Substr(aDadosTit[6],4)  ,oFont10)
	EndIf

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow2 + nTiLin2 +1620,100 ,"Pagador/Avalista",oFont8)
	Else
		oPrint:Say( nRow2 + nTiLin2 +1620,100 ,"Sacador/Avalista",oFont8)
	EndIf

	oPrint:Say( nRow2 + nTiLin2 +1655,1515,"Autenticacao Mecanica",oFont8)

	tms_Line(oPrint, nRow2 + 0710,1800,nRow2 + 1400 , 1800 )
	tms_Line(oPrint, nRow2 + 1120,1800,nRow2 + 1120 , 2200 )
	tms_Line(oPrint, nRow2 + 1190,1800,nRow2 + 1190 , 2200 )
	tms_Line(oPrint, nRow2 + 1260,1800,nRow2 + 1260 , 2200 )
	tms_Line(oPrint, nRow2 + 1330,1800,nRow2 + 1330 , 2200 )
	tms_Line(oPrint, nRow2 + 1400,100 ,nRow2 + 1400 , 2200 )
	tms_Line(oPrint, nRow2 + 1640,100 ,nRow2 + 1640 , 2200 )


	/******************/
	/* TERCEIRA PARTE */
	/******************/

	nRow3   := -30
	nLin3   := 30
	nTiLin3 := 25

	For nI := 100 to 2200 step 50
		oPrint:Line(nRow3 + 1880, nI, nRow3 + 1880, nI+30)
	Next nI


	tms_Line(oPrint,nRow3 + 2000,100,nRow3 + 2000,2200)
	tms_Line(oPrint,nRow3 + 2000,500,nRow3 + 1920, 500)
	tms_Line(oPrint,nRow3 + 2000,710,nRow3 + 1920, 710)

	If aDadosBanco[1] $ "237/033"
		oPrint:Say( nRow3 + 1974,100,aDadosBanco[2],oFont11 )		// 	[2]Nome do Banco
	ElseIf aDadosBanco[1] == "001"
		oPrint:SayBitMap(nRow3 + 1974,100,cBitMap,0050,0050)
		oPrint:Say( nRow3 + 1974,170,aDadosBanco[2],oFont11 )
	Else
		oPrint:Say( nRow3 + 1974,100,aDadosBanco[2],oFont13 )		// 	[2]Nome do Banco
	EndIf

	If aDadosBanco[1] $ "341/033"
		oPrint:Say( nRow3 + nLin3 + 1960,513,aDadosBanco[1]+"-7",oFont20 )	// 	[1]Numero do Banco
	ElseIf aDadosBanco[1] == "409"
		oPrint:Say( nRow3 + nLin3 + 1960,513,aDadosBanco[1]+"-0",oFont20 )	// 	[1]Numero do Banco
	ElseIf aDadosBanco[1] == "237"
		oPrint:Say( nRow3 + nLin3 + 1960,513,aDadosBanco[1]+"-2",oFont20 )	// 	[1]Numero do Banco
	Else
		oPrint:Say( nRow3 + nLin3 + 1960,513,aDadosBanco[1]+"-9",oFont20 )	// 	[1]Numero do Banco
	EndIf

	oPrint:Say( nRow3 + nLin3 +1960,790,aCB_RN_NN[2],oFont15n)			//		Linha Digitavel do Codigo de Barras

	tms_Line(oPrint,nRow3 + 2100,100,nRow3 + 2100,2200 )
	tms_Line(oPrint,nRow3 + 2200,100,nRow3 + 2200,2200 )
	tms_Line(oPrint,nRow3 + 2270,100,nRow3 + 2270,2200 )
	tms_Line(oPrint,nRow3 + 2340,100,nRow3 + 2340,2200 )

	tms_Line(oPrint,nRow3 + 2200,500 ,nRow3 + 2340,500 )
	tms_Line(oPrint,nRow3 + 2270,750 ,nRow3 + 2340,750 )
	tms_Line(oPrint,nRow3 + 2200,1000,nRow3 + 2340,1000)
	tms_Line(oPrint,nRow3 + 2200,1300,nRow3 + 2270,1300)
	tms_Line(oPrint,nRow3 + 2200,1480,nRow3 + 2340,1480)

	oPrint:Say( nRow3 + nTiLin3 +2000,100 ,"Local de Pagamento",oFont8)
	If aDadosBanco[1] == "237"
		oPrint:Say( nRow3 + nTiLin3 +2015,400 ,"Pagavel preferencialmente nas agencias do Bradesco",oFont10)
	Elseif aDadosBanco[1] == "341"
		oPrint:Say( nRow3 + nTiLin3 +2015,400 ,"Ate o vencimento, preferencialmente no Itau. Apos o vencimento, somente no Itau.",oFont10)
		oPrint:Say( nRow3 + nLin3 +2055,400 ," ",oFont10)
	Elseif aDadosBanco[1] == "033"
		oPrint:Say( nRow3 + nTiLin3 +2015,400 ,"Pagavel preferencialmente nas agencias do Banco Santander.",oFont10)
		oPrint:Say( nRow3 + nLin3 +2055,400 ," ",oFont10)
	else
		oPrint:Say( nRow3 + nTiLin3 +2015,400 ,"Pagavel em qualquer Banco ate o vencimento",oFont10)
		oPrint:Say( nRow3 + nLin3 +2055,400 ," ",oFont10)
	EndIf
	
	oPrint:Say( nRow3 + nLin3 +2055,400 ," ",oFont10)

	oPrint:Say( nRow3 + nTiLin3 +2000,1810,"Vencimento",oFont8)
	cString := StrZero(Day(aDadosTit[4]),2) +"/"+ StrZero(Month(aDadosTit[4]),2) +"/"+ Right(Str(Year(aDadosTit[4])),4)
	nCol	:= 1810+(374-(len(cString)*22))
	oPrint:Say( nRow3 + nLin3 +2040,nCol,cString,oFont11c)
	
	If aDadosBanco[1] == "341" .or. aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"
		oPrint:Say( nRow3 + nTiLin3 +2100,100 ,"Beneficiario",oFont8)
	Else
		oPrint:Say( nRow3 + nTiLin3 +2100,100 ,"Cedente",oFont8)
	EndIf

	oPrint:Say( nRow3 + nLin3 +2140,100 ,alltrim(aDadosEmp[1])+"-"+alltrim(aDadosEmp[6]),oFont10) //Nome + CNPJ

	If aDadosBanco[1] == "341" .or. aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"
		oPrint:Say( nRow3 + nTiLin3 +2100,1810,"Agencia/Codigo Beneficiario",oFont8)
	Else
		oPrint:Say( nRow3 + nTiLin3 +2100,1810,"Agencia/Codigo Cedente",oFont8)
	EndIf

	cString := Alltrim(aDadosBanco[3]+"-"+aDadosBanco[7]+"/"+aDadosBanco[4]+"-"+aDadosBanco[5])
	nCol    := 1810+(374-(len(cString)*22))
	
	oPrint:Say( nRow3 + nLin3 +2140,nCol,cString ,oFont11c)

	oPrint:Say( nRow3 + nTiLin3 + 2200,100 ,"Data do Documento",oFont8)
	oPrint:Say( nRow3 + nLin3   + 2230,100, StrZero(Day(aDadosTit[2]),2) +"/"+ StrZero(Month(aDadosTit[2]),2) +"/"+ Right(Str(Year(aDadosTit[2])),4), oFont10)

	oPrint:Say( nRow3 + nTiLin3 + 2200,505 ,"Nro.Documento",oFont8)
	oPrint:Say( nRow3 + nLin3   + 2230,605 ,aDadosTit[7]+aDadosTit[1],oFont10) //Prefixo +Numero+Parcela

	oPrint:Say( nRow3 + nTiLin3 + 2200,1005,"Especie Doc.",oFont8)
	oPrint:Say( nRow3 + nLin3   + 2230,1050,"DM",oFont10) //Tipo do Titulo  -- alterado em 16.09.2010

	oPrint:Say( nRow3 + nTiLin3 + 2200,1305,"Aceite",oFont8)
	oPrint:Say( nRow3 + nLin3   + 2230,1400,"N"     ,oFont10)

	oPrint:Say( nRow3 + nTiLin3 + 2200,1485,"Data do Processamento",oFont8)
	oPrint:Say( nRow3 + nLin3   + 2230,1550,StrZero(Day(aDadosTit[3]),2) +"/"+ StrZero(Month(aDadosTit[3]),2) +"/"+ Right(Str(Year(aDadosTit[3])),4) ,oFont10) // Data impressao

	oPrint:Say( nRow3 + nTiLin3 + 2200,1810,"Nosso Numero",oFont8)

	If aDadosBanco[1] == "001"
		cString := Alltrim(aCB_RN_NN[3])
	Else
		cString := Alltrim(aDadosTit[6])
	EndIf

	nCol 	 := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow3 + nLin3 + 2230,nCol,cString,oFont11c)

	oPrint:Say( nRow3 + nTiLin3 + 2270,100 ,"Uso do Banco",oFont8)
	oPrint:Say( nRow3 + nTiLin3 + 2270,505 ,"Carteira",oFont8)

	If aDadosBanco[1] == '237'
		oPrint:Say( nRow3 + nLin3 + 2300,555 ,substr(aDadosBanco[6],2,2),oFont10)
	else
		oPrint:Say( nRow3 + nLin3 + 2300,555 ,aDadosBanco[6],oFont10)
	endif

	oPrint:Say( nRow3 + nTiLin3 + 2270,755 ,"Especie",oFont8)
	oPrint:Say( nRow3 + nTiLin3 + 2300,805 ,"R$"     ,oFont10)

	oPrint:Say( nRow3 + nTiLin3 + 2270,1005,"Quantidade",oFont8)
	oPrint:Say( nRow3 + nTiLin3 + 2270,1485,"Valor"     ,oFont8)

	oPrint:Say( nRow3 + nTiLin3 + 2270,1810,"Valor do Documento",oFont8)
	cString  := Alltrim(Transform(aDadosTit[5],"@E 99,999,999.99"))
	nCol 	 := 1810+(374-(len(cString)*22))
	oPrint:Say( nRow3 + nLin3 + 2300,nCol,cString,oFont11c)

	If aDadosBanco[1] == "341"
	
		oPrint:Say( nRow2 + nTiLin2 + 2340,100 ,"Instrucoes de responsabilidade do BENEFICIARIO. Qualquer duvida sobre este boleto, contade o BENEFICIARIO",oFont8)
	
	Elseif aDadosBanco[1] == "748" .or. aDadosBanco[1] == "237"
	
		oPrint:Say( nRow3 + nTiLin3 + 2340,100 ,"Instrucoes (Todas informacoes deste bloqueto sao de exclusiva responsabilidade do beneficiario)",oFont8)
	
		If !Empty(aDadCaoa)
	
			oPrint:Say( nRow3 + nLin3 + 2390,100 ,"Pedido: " + Alltrim(aDadosTit[9]) ,oFont8)
			nLinChassi	:= nRow3 + nLin3 + 2390
			For nz:= 1 to Len(aDadCaoa)
				nLinChassi += 50
				oPrint:Say( nLinChassi,100 ,"Chassi: " + Alltrim(aDadCaoa[nz]) ,oFont8)
			Next nz
		EndIf
	
	Else
		oPrint:Say( nRow3 + nTiLin3 +2340,100 ,"Instrucoes (Todas informacoes deste bloqueto sao de exclusiva responsabilidade do cedente)",oFont8)
	Endif

	oPrint:Say( nRow3 + nLin3 + 2440,100 ,aBolText[1] ,oFont10)
	oPrint:Say( nRow3 + nLin3 + 2490,100 ,aBolText[2] ,oFont10)
	oPrint:Say( nRow3 + nLin3 + 2540,100 ,aBolText[3] ,oFont10)
	oPrint:Say( nRow3 + nLin3 + 2590,100 ,aBolText[4] ,oFont10)

	oPrint:Say( nRow3 + nTiLin3 + 2340,1810 , "(-)Desconto/Abatimento" , oFont8 )
	oPrint:Say( nRow3 + nTiLin3 + 2410,1810 , "(-)Outras Deducoes"     , oFont8 )
	oPrint:Say( nRow3 + nTiLin3 + 2480,1810 , "(+)Mora/Multa"          , oFont8 )
	oPrint:Say( nRow3 + nTiLin3 + 2550,1810 , "(+)Outros Acrescimos"   , oFont8 )
	oPrint:Say( nRow3 + nTiLin3 + 2620,1810 , "(=)Valor Cobrado"       , oFont8 )

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow3 + nTiLin3 +2690,100 ,"Pagador",oFont8)
	Else
		oPrint:Say( nRow3 + nTiLin3 +2690,100 ,"Sacado",oFont8)
	EndIf

	oPrint:Say( nRow3 + nLin3 +2700,400 ,LEFT(aDatSacado[1],45)+" ("+aDatSacado[2]+")",oFont10)

	if aDatSacado[8] = "J"
		oPrint:Say( nRow3 + nLin3 +2700,1750,"CNPJ: "+TRANSFORM(aDatSacado[7],"@R 99.999.999/9999-99"),oFont10) // CGC
	Else
		oPrint:Say( nRow3 + nLin3 +2700,1750,"CPF: "+TRANSFORM(aDatSacado[7],"@R 999.999.999-99"),oFont10) 	// CPF
	EndIf

	oPrint:Say( nRow3 + nLin3 + 2753,400 ,aDatSacado[3],oFont10)
	oPrint:Say( nRow3 + nLin3 + 2806,400 ,aDatSacado[6]+"    "+aDatSacado[4]+" - "+aDatSacado[5],oFont10) // CEP+Cidade+Estado

	If aDadosBanco[1] == "409"
		oPrint:Say( nRow3 + nLin3 + 2806,1750,aDadosTit[6] ,oFont10)
	Else
		oPrint:Say( nRow3 + nLin3 + 2806,1850,Substr(aDadosTit[6],1,3)+" "+Substr(aDadosTit[6],4)  ,oFont10)
	EndIf

	If aDadosBanco[1] == "237" .or. aDadosBanco[1] == "341"
		oPrint:Say( nRow3 + nTiLin3 +2815,100 ,"Pagador/Avalista",oFont8)
	Else
		oPrint:Say( nRow3 + nTiLin3 +2815,100 ,"Sacador/Avalista",oFont8)
	EndIf

	oPrint:Say( nRow3 + nTiLin3 +2855,1500,"Autenticacao Mecanica - Ficha de Compensacao",oFont8)

	tms_Line(oPrint,nRow3 + 2000,1800,nRow3 + 2690, 1800)
	tms_Line(oPrint,nRow3 + 2410,1800,nRow3 + 2410, 2200)
	tms_Line(oPrint,nRow3 + 2480,1800,nRow3 + 2480, 2200)
	tms_Line(oPrint,nRow3 + 2550,1800,nRow3 + 2550, 2200)
	tms_Line(oPrint,nRow3 + 2620,1800,nRow3 + 2620, 2200)
	tms_Line(oPrint,nRow3 + 2690,100 ,nRow3 + 2690, 2200)
	tms_Line(oPrint,nRow3 + 2850,100 ,nRow3 + 2850, 2200)

	//MSBAR("INT25"  ,25,1.5, aCB_RN_NN[1] ,oPrint,.F.,,,,1.3,,,,.F.)
	oPrint:FWMSBAR("INT25" /*cTypeBar*/,61/*nRow*/ ,2/*nCol*/, aCB_RN_NN[1]/*cCode*/,oPrint/*oPrint*/,.T./*lCheck*/,/*Color*/,.T./*lHorz*/,0.0174/*74/*nWidth*/, 1/*nHeigth*/,.F./*lBanner*/,"Arial"/*cFont*/,NIL/*cMode*/,.F./*lPrint*/,1/*nPFWidth*/, 1/*nPFHeigth*/,.F./*lCmtr2Pix*/)
	//oPrint:FWMsBar("INT25",nRow3 + 2690 ,5 ,aCB_RN_NN[1] , oPrint, .F.,,.T.,0.025, 1.1,.T.,"Arial",nil,.F.,1,1,.F.)

     DbSelectArea("SE1")

    If aDadosBanco[1] == "001"
        cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),1,11)+SubStr(Alltrim(aCB_RN_NN[3]),13,1)
    ElseIf aDadosBanco[1] == "237"
        cNumBco := SubStr(Alltrim(aCB_RN_NN[3]),4,13) 
    ElseIf aDadosBanco[1] == "341"
        cNumBco := SubStr(aCB_RN_NN[3],5,8)
    ElseIf aDadosBanco[1] == "033"
        cNumBco := Right(aCB_RN_NN[3],12)
    EndIf

    RecLock("SE1",.f.)
    If Empty(Alltrim(SE1->E1_NUMBCO))
        SE1->E1_NUMBCO     := StrTran(cNumBco,"-","") //cNumBco
    Endif

        SE1->E1_PORTADO := aDadosBanco[1] //Banco
        SE1->E1_AGEDEP  := cAgencia          //Agencia
        SE1->E1_CONTA   := cConta          //Conta
    SE1->(Msunlock()) 

	oPrint:EndPage() // Finaliza a pagina

Return Nil

////////////////////////////////////////////////////////////////////////////////

Static Function tms_Line(oPrint,n1,n2,n3,n4)

	if n1 == n3
		oPrint:FillRect( {n1,n2,n3+2,n4}, oBrush1,"-1")
	Elseif n2 == n4
		oPrint:FillRect( {n1,n2,n3  ,n4}, oBrush1,"-1")
	endif

Return (NIL)

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ sMod11   ³ Autor ³ Wanderley Monteiro    ³ Data ³ 01/08/02 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ Calcula o digito verificador com Modelo 11                 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Especifico para Clientes Microsiga                         ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
*/
static function sMod11(cStr,nPeso1,nPeso2) // modulo 11, com pesos nPeso1 (inicial) a nPeso2 (final), que
	local nTot := 0                     // serao utilizados no multiplicador dos digitos, apanhados da
	local nMul := nPeso1                 // direita para a esquerda. Tal multiplicador sera reciclado e
	local i                              // voltara para nPeso1, quando o limite (nPeso2) for atingido.

	for i := Len(cStr) to 1 step -1
		nTot += Val(SubStr(cStr,i,1)) * nMul
		nMul := if(nMul=nPeso2, nPeso1, nMul+1)
	next

return if(nTot%11 < 2, "0", Str(11-(nTot%11),1))

/*/
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Programa  ³ VerBco   ³ Autor ³                       ³ Data ³  Abr/2009³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descri‡…o ³ Verifica informacoes de banco.                             ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Uso       ³ Generico                                                   ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
/*/

Static Function VerBco(cBanco)

	Local cAg		:= " "
	Local cCta		:= " "
	Local cSubCta 	:= " "
	Local cQuery	:= " "

	//Se existir mais de uma conta do mesmo banco que seja com registro, sera considerado o primeiro registro
	cQuery := "SELECT EE_AGENCIA AGENCIA,EE_CONTA CONTA,EE_SUBCTA SUBCTA "
	cQuery += " FROM "+RetSqlName("SEE")+" SEE "
	cQuery += " WHERE EE_FILIAL = '"+xFilial("SEE")+"' "
	cQuery += " AND EE_CODIGO = '"+cBanco+"' "
// Trecho descontinuado BSO MigCli
//    cQuery += " AND SEE.D_E_L_E_T_ <> '*' "
    cQuery += " AND SEE.D_E_L_E_T_ = ' ' "

	U_MONTAQRY(cQuery,"TRB")

	If Select("TRB") > 0

		cAg	:=  TRB->AGENCIA
		cCta	:= TRB->CONTA
		cSubCta := TRB->SUBCTA

		DbSelectArea("TRB")
		("TRB")->(DbCloseArea())

	EndIf

Return({cAg,cCta,cSubCta})

/*
ÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜÜ
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
±±uÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄ¿±±
±±³Fun‡„o    ³MontaQry  ³ Autor ³       TOTVS           ³ Data ³ Abr/2009  ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Descricao ³Cria tabela temporaria com Select via query.                 ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Parametros³ ExpA1: Varivel com a query desejada.                        ³±±
±±³          ³ ExpA2: Nome da tabela temporaria a ser criada.              ³±±
±±aÄÄÄÄÄÄÄÄÄÄÅÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄ´±±
±±³Retorno   ³ Numeros de registros retornados pela Select.                ³±±
±±ÀÄÄÄÄÄÄÄÄÄÄaÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÄÙ±±
±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±±
ßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßßß
Exemplo da chamada da funcao

cQuery := "SELECT COUNT(*) "
cQuery += " FROM "+RetSqlName("SA1")+" SA1 (NOLOCK) "
cQuery += " WHERE SA1.A1_FILIAL = '"+xFilial("SA1")+"' AND " // Trecho Falso positivo BSO MigCli
cQuery += " SA1.D_E_L_E_T_ <> '*' "
cQuery += " ORDER BY A1_COD DESC "

U_MONTAQRY(cQuery,"TRB")
*/
User Function MontaQry(cSql,cAliasTRB)

	Local nCnt := 0
	Local bSql := ChangeQuery( cSql )

	// Verificar se o Alias ja esta aberto.
	If Select(cAliasTRB) > 0

		DbSelectArea(cAliasTRB)
		//DbCloseArea(cAliasTRB)
		(cAliasTRB) -> (DbCloseArea())

	EndIf

	DbUseArea( .T., "TOPCONN", TcGenQry(,,bSql), cAliasTRB, .T., .F. )
	DbSelectArea(cAliasTRB)
	DbGoTop()

	// Conta quantos sao os registros retornados pelo Select.
	DbEval( {|| nCnt++ })

	DbSelectArea(cAliasTRB)
	DbGoTop()

Return(nCnt)

Static Function xChasTit(cxFil,cNum)
	Local _Query := ""
	Local _cAliasVRK:= GetNextAlias()
	Local aRet		:= {}

	_Query := " SELECT VRK_CHASSI FROM " + RetSqlName("VRK") + " VRK "
	_Query += " 	INNER JOIN " + RetSqlName("VRJ") + " VRJ "
	_Query += "		ON  VRJ.VRJ_FILIAL = VRK.VRK_FILIAL "
	_Query += "		AND VRJ.VRJ_PEDIDO = VRK.VRK_PEDIDO "
	_Query += "		AND VRJ.D_E_L_E_T_ = ' ' "
	_Query += " WHERE   VRK.VRK_FILIAL = '" + cxFil + "' "
	_Query += "		AND VRK.VRK_PEDIDO = '" + cNum  + "' "
	_Query += "		AND VRK.D_E_L_E_T_ = ' ' "
	
	dbUseArea( .T., "TOPCONN", TcGenQry( ,, _Query ), _cAliasVRK, .F., .T. )
	
	While (_cAliasVRK)->(!Eof())
		If !Empty( (_cAliasVRK)->VRK_CHASSI )
			AADD(aRet, (_cAliasVRK)->VRK_CHASSI )
		EndIf
		(_cAliasVRK)->(dbSkip())
	EndDo
	
	If Select(_cAliasVRK) <> 0
		(_cAliasVRK)->(DbCloseArea())
// Trecho descontinuado BSO MigCli
//        Ferase(_cAliasVRK+GetDBExtension())
	Endif

Return aRet

User Function xMulVei()

	Local aArea		:= GetArea()
	Local aAreaSE1 	:= SE1->(GetArea())

	dbSelectArea("SE1")
	SE1->(dbSetOrder(1))//E1_FILIAL+E1_PREFIXO+E1_NUM+E1_PARCELA+E1_TIPO

	RestArea(aAreaSE1)
	RestArea(aArea)

Return



/*/{Protheus.doc} User Function fGetNUmBco
Trava a tabela SEE para evitar que se utlize a mesma numeracao de boletos em varios boletos diferentes
@type Function
@author Rabelo
@since 14/11/2025
@see 
@obs 
     Funcao MsUnlock
    Parametros
        Funcao nao tem parametros
    Retorno
        Funcao nao tem retorno
 
    Funcao SoftLock
    Parametros
        + cAlias    , Caractere    , Indica o alias que sera verificado
    Retorno
        Retorna .T. ou .F. se conseguiu encontrar e travar
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - trava por empresa (a SEE e comum as filiais), SEE devolvida posicionada e nao grava titulo sem numero
/*/
 
User Function fGetNUmBco(lGravaSE1,lDupli, lNew )

    Local aArea    	:= FWGetArea()
	Local aAreaSEE 	:= SEE->(FWGetArea())
    Local nX       	:= 1

	Local nAno 	:=	Year(Date())
	Local cData	:=	''

	Local cNUmBco    := Alltrim(SEE->EE_FAXATU) 
	Local cFaxIni    := Alltrim(SEE->EE_FAXINI) 
	Local cFaxFim    := Alltrim(SEE->EE_FAXFIM) 
	Local cCarteira  := SubStr(SEE->EE_CODCART,2,2)
	
	Local lDuplicado := .F.
	Local cUpdate    := ""

	Default lGravaSE1 	:= .f.
	Default lDupli 		:= .T.
	Default lNew 		:= .T.

	DbSelectArea("SEE")
    SEE->(DbSetOrder(1))

If lNew
    While !LockByName("MULTIBOL", .T., .F.)	// 001074 - por empresa: a SEE e a conta sao comuns as filiais
		nX := 500
		Sleep(nX)
    EndDo

	cNUmBco := u_GetNoNumBco(SEE->EE_CODIGO, SEE->EE_AGENCIA,SEE->EE_DVAGE , SEE->EE_CONTA, SEE->EE_DVCTA, SEE->EE_SUBCTA,Str(nAno,4),SEE->EE_EXTFPRC,SEE->EE_CODCART)
	
	If !Empty(cNUmBco) .and. ((lGravaSE1 .and. Empty(SE1->E1_NUMBCO)) .or. (lDuplicado .and. !Empty(SE1->E1_NUMBCO)))	// 001074

		cNNumSDig := cCarteira+StrZero(Val(cNUmBco),11) 															//Nosso Numero sem digito
		cNUmBco   := cNNumSDig + AllTrim( modulo11( cNNumSDig,SEE->EE_CODIGO ) )													//Nosso Numero + Digito
		cNUmBco   := substr(cNUmBco,3,12)                                                         //Nosso Numero sem carteira + digito

		cUpdate := CRLF + " UPDATE " + RetSqlName("SE1") 
		cUpdate += CRLF + " SET E1_NUMBCO  = '" + cNUmBco		  + "' "    //Nosso Numero
		cUpdate += CRLF + "    ,E1_PORTADO = '" + SEE->EE_CODIGO  + "' " 	//Banco
		cUpdate += CRLF + "    ,E1_AGEDEP  = '" + SEE->EE_AGENCIA + "' "    //Agencia
		cUpdate += CRLF + "    ,E1_CONTA   = '" + SEE->EE_CONTA	  + "' "    //Conta
		cUpdate += CRLF + " WHERE R_E_C_N_O_ = " + STR(SE1->(Recno() )) + " " 

		If TcSqlExec(cUpdate) < 0
			Conout("Falha na execução do UPD da tabela SB8 dt validade, erro :" + TcSqlError() )
		EndIf
		SE1->(DbGoTo(SE1->(Recno())))	// 001074 - rele o titulo gravado pelo UPDATE
	EndIf

Else
    While !LockByName("MULTIBOL", .T., .F.)
		nX := Random(1000,8000)
		Sleep(nX)
    EndDo

	//Informação do Rabelo para limitar a partir da data 01/01 sempre do ano corrente
	//pois no banco o nosso numero não pode se repetir dentro do ano corrente
	//pois eles usam duas carteiras diferentes, mas na numeração pode repetir
	//pois estamos utilizando o campo EE_SUBCTA para identificar a carteira
	nAno 	:=	Year(Date())
	cData	:=	cValToChar(nAno) + '0101'

	cNUmBco   := iif(lDupli .And. !Empty(SE1->E1_NUMBCO) , SUBSTR(SE1->E1_NUMBCO,2,10) , Alltrim(SEE->EE_FAXATU) )
	cFaxIni	  := Alltrim(SEE->EE_FAXINI) 
	cFaxFim   := Alltrim(SEE->EE_FAXFIM) 
	cCarTeira := SubStr(SEE->EE_CODCART,2,2)

	IF lDupli .And. !Empty(SE1->E1_NUMBCO)
			_cQrySe1 := "SELECT count(E1_NUMBCO) as QTDNUM "
			_cQrySe1 += "FROM " + RetSqlName("SE1") + " SE1 "
			_cQrySe1 += "WHERE SUBSTR(SE1.E1_NUMBCO,2,10) = '" + cNUmBco + "' "
			_cQrySe1 += " 	AND SE1.E1_EMISSAO >= '" + cData           + "' "
			_cQrySe1 += "	AND SE1.E1_FILORIG  = '" + SEE->EE_EXTFPRC + "' "
			_cQrySe1 += "	AND SE1.E1_PORTADO  = '" + SEE->EE_CODIGO  + "' "
			_cQrySe1 += " 	AND SE1.E1_AGEDEP   = '" + SEE->EE_AGENCIA + "' "
			_cQrySe1 += "	AND SE1.E1_CONTA    = '" + SEE->EE_CONTA   + "' "

			If Select("SE1NBCO") > 0
				SE1NBCO->(DbCloseArea())
			Endif
			
			TcQuery _cQrySe1 New Alias "SE1NBCO"

			DbSelectArea("SE1NBCO")
			
			IF SE1NBCO->(!Eof())
				IF SE1NBCO->QTDNUM == 1
					Return Space(10)
				Else
					lDuplicado := .T.
				EndIf
			Endif
	Endif
	
	Do While .T.

		//Verifica na Sa1 se o CNPJ encontra-se Cadatrado
		_cQrySe1 := "SELECT E1_NUMBCO "
		_cQrySe1 += "FROM " + RetSqlName("SE1") + " SE1 "
		_cQrySe1 += "WHERE SUBSTR(SE1.E1_NUMBCO,2,10) = '" + cNUmBco + "' "
		_cQrySe1 += " 	AND SE1.E1_EMISSAO >= '" + cData           + "' "
		_cQrySe1 += "	AND SE1.E1_FILORIG  = '" + SEE->EE_EXTFPRC + "' "
		_cQrySe1 += "	AND SE1.E1_PORTADO  = '" + SEE->EE_CODIGO  + "' "
		_cQrySe1 += " 	AND SE1.E1_AGEDEP   = '" + SEE->EE_AGENCIA + "' "
		_cQrySe1 += "	AND SE1.E1_CONTA    = '" + SEE->EE_CONTA   + "' "

		If Select("SE1NBCO") > 0
			SE1NBCO->(DbCloseArea())
		EndIf

   		TcQuery _cQrySe1 New Alias "SE1NBCO"

		DbSelectArea("SE1NBCO")
		SE1NBCO->(DbGoTop())

		If SE1NBCO->(!Eof())
			cNUmBco := StrZero(Val(cNUmBco) + 1,10)  //ESTA NO FONTE MULTIBOL.PRW
		Else
			//OPCAO PARA VERIFICAR SE O NUMERO (E1_NUMBCO) GERADO É MAIOR QUE O DETERMINADO NA FAIXA NA TABELA SEE (EE_FAXFIM)
			//CASO SEJA REINICIA A NUMERAÇÃO E VERFICA NOVAMENTE 
			If !Empty(cFaxFim)		
				If Val(cNUmBco) > Val(cFaxFim)
					cNUmBco	:=	cFaxIni
					Loop
				Endif 
			Endif

			RecLock("SEE", .F.)
				SEE->EE_FAXATU := StrZero(Val(cNUmBco) + 1,10)  //Desta forma grava o Proximo Numero a ser utilizado na tabela SEE
			SEE->(MsUnlock())
			SEE->(DbCommit())
			
			If (lGravaSE1 .and. Empty(SE1->E1_NUMBCO)) .or. (lDuplicado .and. !Empty(SE1->E1_NUMBCO))

				cNNumSDig := cCarteira+StrZero(Val(cNUmBco),11) 															//Nosso Numero sem digito
				cNUmBco   := cNNumSDig + AllTrim( modulo11( cNNumSDig,SEE->EE_CODIGO ) )													//Nosso Numero + Digito
				cNUmBco   := substr(cNUmBco,3,12)                                                         //Nosso Numero sem carteira + digito

				cUpdate := CRLF + " UPDATE " + RetSqlName("SE1") 
				cUpdate += CRLF + " SET E1_NUMBCO  = '" + cNUmBco		  + "' "    //Nosso Numero
				cUpdate += CRLF + "    ,E1_PORTADO = '" + SEE->EE_CODIGO  + "' " 	//Banco
				cUpdate += CRLF + "    ,E1_AGEDEP  = '" + SEE->EE_AGENCIA + "' "    //Agencia
				cUpdate += CRLF + "    ,E1_CONTA   = '" + SEE->EE_CONTA	  + "' "    //Conta
				cUpdate += CRLF + " WHERE R_E_C_N_O_ = " + STR(SE1->(Recno() )) + " " 

				If TcSqlExec(cUpdate) < 0
					Conout("Falha na execução do UPD da tabela SB8 dt validade, erro :" + TcSqlError() )
				EndIf

			EndIf
			Exit
		Endif

	Enddo

	If Select("SE1NBCO") > 0
		SE1NBCO->(DbCloseArea())
	EndIf

EndIf

// 001074 - devolve a SEE posicionada nos dois fluxos
FWRestArea(aAreaSEE)
FWRestArea(aArea)

UnLockByName("MULTIBOL", .T., .F.)

Return cNUmBco

/*/{Protheus.doc} GeraNumBco
Reserva na ZEE a proxima faixa de Nossos Numeros da SEE.
@type    User Function
@since   18/09/2026
@param   lSoAtual, Logical  , .T. = reserva so para a SEE posicionada (a trava fica com quem chama); .F. = todas com faixa cadastrada
@param   cErro   , Character, motivo da falha (por referencia)
@return  Logical , .T. se reservou
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - reserva na fResFaixa, so para SEE com faixa, e devolve a SEE posicionada
/*/
User Function GeraNumBco(lSoAtual, cErro)

	Local lRet     := .T.
	Local aAreaSEE := {}

	Default lSoAtual := .F.
	Default cErro    := ""

	If lSoAtual
		lRet := fResFaixa(@cErro)
	Else
		DbSelectArea("SEE")
		aAreaSEE := SEE->(FWGetArea())

		While !LockByName("MULTIBOL", .T., .F.)
			Sleep(500)
		EndDo

		SEE->(DbSetOrder(1))
		SEE->(DbGoTop())
		While SEE->(!Eof())
			// Subcontas de pagamento e de retorno nao tem faixa: nao reservam
			If !Empty(SEE->EE_FAXFIM)
				cErro := ""
				If !fResFaixa(@cErro)
					lRet := .F.
					Conout("[MULTIBOL > GeraNumBco] " + cErro)
				EndIf
			EndIf
			SEE->(DbSkip())
		EndDo

		UnLockByName("MULTIBOL", .T., .F.)
		FWRestArea(aAreaSEE)
	EndIf

Return lRet

/*/{Protheus.doc} fResFaixa
Reserva na ZEE ate 5000 numeros para a SEE posicionada, a partir do maior entre
a faixa atual da SEE (proximo numero), o inicio da faixa e o ultimo numero da
ZEE (usado ou nao). Nao volta ao inicio quando a faixa acaba: devolve o motivo.
@type    Static Function
@author  Wanderley M Silva
@since   15/12/2026
@param   cErro  , Character, motivo da falha (por referencia)
@return  Logical, .T. se reservou
/*/
Static Function fResFaixa(cErro)

	Local lRet    := .F.
	Local lTravou := .F.
	Local nTent   := 0
	Local nQtd    := 0
	Local nIni    := 0
	Local nFim    := 0
	Local nProx   := 0
	Local nTamZEE := GetSX3Cache("ZEE_FAXATU", "X3_TAMANHO")
	Local nTamSEE := GetSX3Cache("EE_FAXATU", "X3_TAMANHO")
	Local cAno    := StrZero(Year(Date()), 4)
	Local cCta    := AllTrim(SEE->EE_CODIGO) + "/" + AllTrim(SEE->EE_AGENCIA) + "/" + AllTrim(SEE->EE_CONTA) + "/" + AllTrim(SEE->EE_SUBCTA)

	For nTent := 1 To 100
		If SEE->(SimpleLock())
			lTravou := .T.
			Exit
		EndIf
		Sleep(500)
	Next nTent

	If !lTravou
		cErro := "Parâmetros do banco " + cCta + " em uso por outro processo. Tente novamente."
		Return .F.
	EndIf

	// Rele a SEE depois da trava: outra sessao pode ter acabado de reservar
	SEE->(DbGoTo(SEE->(Recno())))

	nIni := Val(SEE->EE_FAXINI)
	nFim := fFimFaixa()

	If nFim <= 0 .Or. nFim < nIni
		cErro := "Faixa do Nosso Número não cadastrada ou inválida nos Parâmetros de Bancos (" + cCta + ")."
	Else
		nProx := Max(Max(Val(SEE->EE_FAXATU), nIni), MaxZee(nIni, nFim) + 1)
		If nProx > nFim
			cErro := "Faixa do Nosso Número esgotada nos Parâmetros de Bancos (" + cCta + ")."
		ElseIf Len(AllTrim(Str(Min(nProx + 4999, nFim), 15, 0))) > nTamZEE
			cErro := "O campo ZEE_FAXATU não comporta os números da faixa dos Parâmetros de Bancos (" + cCta + ")."
		EndIf
	EndIf

	If Empty(cErro)
		DbSelectArea("ZEE")
		While nQtd < 5000 .And. nProx <= nFim
			RecLock("ZEE", .T.)
				ZEE->ZEE_FILIAL := FwFilial("ZEE")
				ZEE->ZEE_CODCAR := SEE->EE_CODCART
				ZEE->ZEE_EXTFPR := SEE->EE_EXTFPRC
				ZEE->ZEE_AGENCI := SEE->EE_AGENCIA
				ZEE->ZEE_DVAGE  := SEE->EE_DVAGE
				ZEE->ZEE_CONTA  := SEE->EE_CONTA
				ZEE->ZEE_DVCTA  := SEE->EE_DVCTA
				ZEE->ZEE_SUBCTA := SEE->EE_SUBCTA
				ZEE->ZEE_NUMBCO := SEE->EE_NUMBCO
				ZEE->ZEE_FAXINI := SEE->EE_FAXINI
				ZEE->ZEE_FAXFIM := SEE->EE_FAXFIM
				ZEE->ZEE_FAXATU := StrZero(nProx, nTamZEE)
				ZEE->ZEE_CODEMP := SEE->EE_CODEMP
				ZEE->ZEE_ANO    := cAno
				ZEE->ZEE_CODIGO := SEE->EE_CODIGO
			ZEE->(MsUnlock())
			nProx++
			nQtd++
		EndDo
		ZEE->(DbCommit())

		RecLock("SEE", .F.)
			SEE->EE_FAXATU := StrZero(nProx, nTamSEE)	// proximo numero a reservar
		SEE->(MsUnlock())
		SEE->(DbCommit())
		lRet := .T.
	Else
		SEE->(MsUnlock())
	EndIf

Return lRet

/*/{Protheus.doc} fFimFaixa
Fim da faixa da SEE posicionada. No Bradesco o Nosso Numero tem 11 posicoes.
@type    Static Function
@author  Wanderley M Silva
@since   15/12/2026
@return  Numeric, ultimo numero permitido
/*/
Static Function fFimFaixa()

	Local nFim := Val(SEE->EE_FAXFIM)

	If AllTrim(SEE->EE_CODIGO) == "237"
		nFim := Min(nFim, 99999999999)
	EndIf

Return nFim

/*/{Protheus.doc} GetNoNumBco
Consome da ZEE o proximo Nosso Numero livre da configuracao informada. Sem
numero livre, reserva nova faixa. Espera a SEE posicionada na configuracao.
@type    User Function
@since   18/09/2026
@return  Character, numero sem digito (vazio = falha, motivo no Help)
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - so usa registro da propria configuracao, rele depois da trava e nao fica em espera sem fim
/*/
User Function GetNoNumBco(cCODIGO, cAGENCI, cDVAGE, cCONTA, cDVCTA, cSUBCTA, cAno, cExtFpr,cCODCAR)

	Local cNossoNum := ""
	Local cErro     := ""
	Local aRecZEE   := {}
	Local nTent     := 0
	Local nX        := 0

	For nTent := 1 To 3

		aRecZEE := fQueryZee(cCODIGO, cAGENCI, cDVAGE, cCONTA, cDVCTA, cSUBCTA, cAno, cExtFpr,cCODCAR)
		DbSelectArea("ZEE")

		For nX := 1 To Len(aRecZEE)
			ZEE->(DbGoTo(aRecZEE[nX]))
			If ZEE->(SimpleLock())
				// Rele depois da trava: outra sessao pode ter usado o numero apos a consulta
				ZEE->(DbGoTo(aRecZEE[nX]))
				If Empty(ZEE->ZEE_USADO)
					cNossoNum := ZEE->ZEE_FAXATU
					RecLock("ZEE", .F.)
						ZEE->ZEE_USADO := "S"
					ZEE->(MsUnlock())
					ZEE->(DbCommit())
					Exit
				EndIf
				ZEE->(MsUnlock())
			EndIf
		Next nX

		If !Empty(cNossoNum) .Or. !U_GeraNumBco(.T., @cErro)
			Exit
		EndIf

	Next nTent

	If Empty(cNossoNum)
		If Empty(cErro)
			cErro := "Não foi possível obter um Nosso Número livre para a subconta " + AllTrim(cSUBCTA) + "."
		EndIf
		Conout("[MULTIBOL > GetNoNumBco] " + cErro)
		Help(" ", 1, "MULTIBOL", , cErro, 1, 0)
	EndIf

Return cNossoNum

/*/{Protheus.doc} fQueryZee
Numeros livres da ZEE para a configuracao informada, dentro da faixa atual da
SEE posicionada, que ainda nao foram usados em outro registro da ZEE (mesma
conta e carteira) nem em titulo da SE1 (inclusive excluido).
@type    Static Function
@since   18/09/2026
@return  Array, ate 50 RECNOs da ZEE, do menor para o maior numero
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - confere duplicidade na ZEE e na SE1 e devolve lista de candidatos da mesma configuracao
/*/
Static Function fQueryZee(cCODIGO, cAGENCI, cDVAGE, cCONTA, cDVCTA, cSUBCTA, cAno, cExtFpr,cCODCAR)

	Local cQuery    := ""
	Local cAliasZEE := GetNextAlias()
	Local aRet      := {}

	cQuery := " SELECT ZEE.R_E_C_N_O_ AS RECZEE "
	cQuery += "   FROM " + RetSqlName("ZEE") + " ZEE "
	cQuery += "  WHERE ZEE.ZEE_USADO   = ' ' "
	cQuery += "    AND ZEE.ZEE_CODIGO  = '" + cCODIGO + "' "
	cQuery += "    AND ZEE.ZEE_AGENCI  = '" + cAGENCI + "' "
	cQuery += "    AND ZEE.ZEE_DVAGE   = '" + cDVAGE  + "' "
	cQuery += "    AND ZEE.ZEE_CONTA   = '" + cCONTA  + "' "
	cQuery += "    AND ZEE.ZEE_DVCTA   = '" + cDVCTA  + "' "
	cQuery += "    AND ZEE.ZEE_SUBCTA  = '" + cSUBCTA + "' "
	cQuery += "    AND ZEE.ZEE_ANO     = '" + cAno    + "' "
	cQuery += "    AND ZEE.ZEE_EXTFPR  = '" + cExtFpr + "' "
	cQuery += "    AND ZEE.ZEE_CODCAR  = '" + cCODCAR + "' "
	cQuery += "    AND ZEE.D_E_L_E_T_  = ' ' "
	cQuery += "    AND LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0') BETWEEN '" + StrZero(Max(Val(SEE->EE_FAXINI), 1), 12) + "' AND '" + StrZero(fFimFaixa(), 12) + "' "
	cQuery += "    AND NOT EXISTS ( SELECT 1 FROM " + RetSqlName("ZEE") + " USO "
	cQuery += "                      WHERE USO.ZEE_USADO  = 'S' "
	cQuery += "                        AND USO.ZEE_CODIGO = ZEE.ZEE_CODIGO "
	cQuery += "                        AND USO.ZEE_AGENCI = ZEE.ZEE_AGENCI "
	cQuery += "                        AND USO.ZEE_CONTA  = ZEE.ZEE_CONTA "
	cQuery += "                        AND USO.ZEE_CODCAR = ZEE.ZEE_CODCAR "
	cQuery += "                        AND LPAD(TRIM(USO.ZEE_FAXATU), 12, '0') = LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0') ) "
	// Bradesco: E1_NUMBCO = numero com 11 posicoes + digito
	If AllTrim(cCODIGO) == "237"
		cQuery += "    AND NOT EXISTS ( SELECT 1 FROM " + RetSqlName("SE1") + " SE1 "
		cQuery += "                      WHERE SE1.E1_FILIAL = '" + xFilial("SE1") + "' "
		cQuery += "                        AND SUBSTR(SE1.E1_NUMBCO, 1, 11) = SUBSTR(LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0'), 2, 11) ) "
	EndIf
	cQuery += "  ORDER BY LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0'), ZEE.R_E_C_N_O_ "

	MPSysOpenQuery(cQuery, cAliasZEE)

	While (cAliasZEE)->(!Eof()) .And. Len(aRet) < 50
		aAdd(aRet, (cAliasZEE)->RECZEE)
		(cAliasZEE)->(DbSkip())
	EndDo
	(cAliasZEE)->(DbCloseArea())

Return aRet

/*/{Protheus.doc} MaxZee
Maior numero ja reservado na ZEE, usado ou nao e de qualquer ano, para a conta,
subconta e carteira da SEE posicionada, dentro da faixa informada.
@type    Static Function
@since   18/09/2026
@param   nIni   , Numeric, inicio da faixa
@param   nFim   , Numeric, fim da faixa
@return  Numeric, maior numero (0 = nenhum)
@history 15/12/2026; Wanderley M Silva; Chamado 001074 - considera tambem os numeros usados e compara com o mesmo tamanho
/*/
Static Function MaxZee(nIni, nFim)

	Local cQuery  := ""
	Local cMaxZEE := GetNextAlias()
	Local nRet    := 0

	cQuery := " SELECT MAX(LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0')) AS MAIOR "
	cQuery += "   FROM " + RetSqlName("ZEE") + " ZEE "
	cQuery += "  WHERE ZEE.ZEE_CODIGO = '" + SEE->EE_CODIGO  + "' "
	cQuery += "    AND ZEE.ZEE_AGENCI = '" + SEE->EE_AGENCIA + "' "
	cQuery += "    AND ZEE.ZEE_CONTA  = '" + SEE->EE_CONTA   + "' "
	cQuery += "    AND ZEE.ZEE_SUBCTA = '" + SEE->EE_SUBCTA  + "' "
	cQuery += "    AND ZEE.ZEE_CODCAR = '" + SEE->EE_CODCART + "' "
	cQuery += "    AND ZEE.D_E_L_E_T_ = ' ' "
	cQuery += "    AND LPAD(TRIM(ZEE.ZEE_FAXATU), 12, '0') BETWEEN '" + StrZero(nIni, 12) + "' AND '" + StrZero(nFim, 12) + "' "

	MPSysOpenQuery(cQuery, cMaxZEE)

	If (cMaxZEE)->(!Eof())
		nRet := Val(cValToChar((cMaxZEE)->MAIOR))
	EndIf
	(cMaxZEE)->(DbCloseArea())

Return nRet
