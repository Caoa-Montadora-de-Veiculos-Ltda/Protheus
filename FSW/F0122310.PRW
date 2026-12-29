//Bibliotecas
#INCLUDE "TOTVS.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} F0122310
    Inclusão/Exclusão/Visualização de Despesas de Cambio via Contas a Pagar
    E inclusão/exclusão na tabela P61

@author Gisele Morais   
@since  30/10/2026  
@see F0122320
@see F050INC      
@history 03/11/2026, Edson Bella, Incluída no browse a coluna Moeda (YF_MOEDA), conforme E2_MOEDA (SYF.YF_MOEFAT), após a coluna E2_VENCREA
@history 03/11/2026, Edson Bella, Corrigida a chamada GetSX3Cacha para GetSX3Cache
@history 03/11/2026, Edson Bella, Corrigida a tipagem da variável cF01223Hst (characeter -> character) em IncSE2
@history 03/11/2026, Edson Bella, Corrigida a acentuação do fonte (gravado em CP1252/ANSI)
@history 03/11/2026, Edson Bella, Tela ajustada para ser responsiva (monitores maiores e menores): janela usa toda a área
         disponível, altura do cabeçalho e largura das colunas calculadas pelo tamanho da tela, botões
         redistribuídos em 1, 2 ou 4 colunas conforme o espaço e textos com largura do painel
@history 09/11/2026, Joni, Retorno CAOA: coluna Tarifa/IOF (pelo histórico do título, |TARIFAS ou |IOF)
@history 09/11/2026, Joni, Retorno CAOA: títulos na ordem de inclusão (índice da temporária pelo RecNo do SE2)
@history 09/11/2026, Joni, Retorno CAOA: título em moeda estrangeira sem taxa (E2_TXMOEDA zero) mostra a taxa
         usada na conversão do Valor R$ (E2_VLCRUZ / E2_VALOR)
@history 09/12/2026, Joni, Chamado 001055 (EIC09-ID01219, Érika): no Claim, Garantia e Reembolso o cabeçalho e o
         histórico do título de Tarifas/IOF mostram o processo do lançamento posicionado (Claim Number, Referência
         ou Chassi, NF/Série do reembolso), e não mais "Repatriamento PO:"; o Repatriamento continua como era
/*/
User Function F0122310(	lCambio		as logical )
	Local aAreaAtu		as array
	Local cFunAtu		as array
	Local aCampos		as array	
	Local aSize			as array	
	Local aColunas		as array	
	Local cMsgErr   	as character			
	Local cMsgSol		as character	
	Local cTitWnd		as character
	Local cNomeAux		as character
	Local cLinha1A		as character
	Local cLinha2A		as character
	Local cLinha3A		as character
	Local lRet			as logical
	Local nAltDlg		as numeric
	Local nLargDlg		as numeric
	Local nPercCab		as numeric
	Local nPercDad		as numeric
	Local nLargA		as numeric
	Local nLargB		as numeric
	Local nColsBt		as numeric
	Local nLargBt		as numeric
	Local aPosBt		as array
	Local aProc			as array

	Private cAliasSE2	as character

	aAreaAtu			:= FWGetArea()
	cFunAtu				:= FunName()
	aCampos				:= {}
	aColunas			:= {}
	cAliasSE2			:= GetNextAlias()
	cMsgErr   			:= ""
	cMsgSol				:= ""
	lRet				:= .F.
	aSize	 	        := FWGetDialogSize( oMainWnd ) 	// Array com tamanho da janela.
	cTitWnd				:= "Tarifas/IOF"
	cNomeAux			:= ""
	cLinha1A			:= ""
	cLinha2A			:= ""
	cLinha3A			:= ""
	aProc				:= {}

	//Adiciona as colunas que serão criadas na temporária
    aAdd(aCampos, { "E2_NUM"    	,GetSX3Cache("E2_NUM"       ,"X3_TIPO") ,GetSX3Cache("E2_NUM"       ,"X3_TAMANHO") ,GetSX3Cache("E2_NUM"        ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_PREFIXO"	,GetSX3Cache("E2_PREFIXO"   ,"X3_TIPO") ,GetSX3Cache("E2_PREFIXO"   ,"X3_TAMANHO") ,GetSX3Cache("E2_PREFIXO"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_TIPO"    	,GetSX3Cache("E2_TIPO"      ,"X3_TIPO") ,GetSX3Cache("E2_TIPO"      ,"X3_TAMANHO") ,GetSX3Cache("E2_TIPO"       ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "TIPDSP"    	,"C"						,7								,0								}   )
	aAdd(aCampos, { "E2_EMISSAO"    ,GetSX3Cache("E2_EMISSAO"   ,"X3_TIPO") ,GetSX3Cache("E2_EMISSAO"   ,"X3_TAMANHO") ,GetSX3Cache("E2_EMISSAO"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_FORNECE"    ,GetSX3Cache("E2_FORNECE"   ,"X3_TIPO") ,GetSX3Cache("E2_FORNECE"   ,"X3_TAMANHO") ,GetSX3Cache("E2_FORNECE"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_LOJA"    	,GetSX3Cache("E2_LOJA"      ,"X3_TIPO") ,GetSX3Cache("E2_LOJA"      ,"X3_TAMANHO") ,GetSX3Cache("E2_LOJA"       ,"X3_DECIMAL")  }   )
    aAdd(aCampos, { "A2_NOME"    	,GetSX3Cache("A2_NOME"      ,"X3_TIPO") ,GetSX3Cache("A2_NOME"      ,"X3_TAMANHO") ,GetSX3Cache("A2_NOME"       ,"X3_DECIMAL")  }   )
    aAdd(aCampos, { "E2_VENCTO"     ,GetSX3Cache("E2_VENCTO"    ,"X3_TIPO") ,GetSX3Cache("E2_VENCTO"    ,"X3_TAMANHO") ,GetSX3Cache("E2_VENCTO"     ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_VENCREA"    ,GetSX3Cache("E2_VENCREA"   ,"X3_TIPO") ,GetSX3Cache("E2_VENCREA"   ,"X3_TAMANHO") ,GetSX3Cache("E2_VENCREA"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "YF_MOEDA"      ,GetSX3Cache("YF_MOEDA"     ,"X3_TIPO") ,GetSX3Cache("YF_MOEDA"     ,"X3_TAMANHO") ,GetSX3Cache("YF_MOEDA"      ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_VALOR"     	,GetSX3Cache("E2_VALOR"     ,"X3_TIPO") ,GetSX3Cache("E2_VALOR"     ,"X3_TAMANHO") ,GetSX3Cache("E2_VALOR"      ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_TXMOEDA"    ,GetSX3Cache("E2_TXMOEDA"   ,"X3_TIPO") ,GetSX3Cache("E2_TXMOEDA"   ,"X3_TAMANHO") ,GetSX3Cache("E2_TXMOEDA"    ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_VLCRUZ"     ,GetSX3Cache("E2_VLCRUZ"    ,"X3_TIPO") ,GetSX3Cache("E2_VLCRUZ"    ,"X3_TAMANHO") ,GetSX3Cache("E2_VLCRUZ"     ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "E2_BAIXA"     	,GetSX3Cache("E2_BAIXA"     ,"X3_TIPO") ,GetSX3Cache("E2_BAIXA"     ,"X3_TAMANHO") ,GetSX3Cache("E2_BAIXA"      ,"X3_DECIMAL")  }   )
	aAdd(aCampos, { "P61_RECSE2"   	,GetSX3Cache("P61_RECSE2"   ,"X3_TIPO") ,GetSX3Cache("P61_RECSE2"   ,"X3_TAMANHO") ,GetSX3Cache("P61_RECSE2"    ,"X3_DECIMAL")  }   )

	//Cria a tabela temporária
	oTempTable:= FWTemporaryTable():New(cAliasSE2)
	oTempTable:SetFields( aCampos )
	//Retorno CAOA de 09/11/2026: ordem de inclusão dos títulos (o RecNo do SE2 cresce a cada inclusão)
	oTempTable:AddIndex( "INDEX1"    ,{"P61_RECSE2"} )
	oTempTable:Create()

    FWMsgRun(,{ ||lRet := AchaSE2(lCambio) }    ,"Selecionando registros para exibição", "Aguarde...")
    
	//Dimensões úteis da janela em coordenadas de controle (metade do tamanho em pixels de tela)
	nAltDlg				:= ( aSize[3] - aSize[1] ) / 2
	nLargDlg			:= ( aSize[4] - aSize[2] ) / 2

	//Altura do cabeçalho (%): reserva ~85 pontos para título da janela, 3 linhas de texto e botões.
	//Em monitor menor o percentual aumenta, em monitor maior diminui (mínimo 18%, máximo 40%)
	nPercCab			:= Int( 85 / Max( nAltDlg, 1 ) * 100 ) + 1
	nPercCab			:= Max( 18, Min( 40, nPercCab ) )

	//Largura das colunas do cabeçalho (%): em tela estreita, divide meio a meio para caber os botões
	nPercDad			:= iif( nLargDlg < 640, 50, 60 )

	oDlgTX		:= TDialog():New(                               ;
									aSize[1]        ,           ;   // 1. nTop
									aSize[2]        ,           ;   // 2. nLeft
									aSize[3]        ,           ;   // 3. nBottom
									aSize[4]        ,           ;   // 4. nRight
									cTitWnd         ,           ;   // 5. cCaption (Título)
									Nil             ,           ;   // 6. cUdo (Vazio)
									DS_MODALFRAME   ,           ;   // 7. nStyle
									, , , , ,       ,           ;   // 8 ao 13 (Vazios)
									.T.                         ;   // 14. lPixel
								)

	//Adiciona as colunas que serão exibidas no FWBrowse
	aColunas	:= fCriaCols()

	oFwLayer    := FwLayer():New()
	oFwLayer:init(oDlgTX,.F.)
	//---

	oFWLayer:addLine(   "HEADER"	,nPercCab   ,.F.		                                                                        )

	oFWLayer:addCollumn("DADOS"		,nPercDad	,.T.	                    ,"HEADER"                                            	)
	oFWLayer:addCollumn("ACOES"		,100-nPercDad,.T.	                    ,"HEADER"                                            	)

	oFWLayer:addWindow( "DADOS"	,"WIN1"	    ,"Dados do Processo"        ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil    )
	oFWLayer:addWindow( "ACOES"	,"WIN2"	    ,"Ações"	                ,100	    ,.F.	,.T.	,{||}	,"HEADER"	    ,Nil	)
	//---

	oPanel_A            := oFWLayer:getWinPanel("DADOS"	,"WIN1"	,"HEADER"	                                                       	)

	if lCambio

		SWB->( dbSetOrder(1) )
		if SWB->( msSeek( FWxFilial("SWB")+SWA->WA_HAWB+SWA->WA_PO_DI))

			cNomeAux	:= 	Posicione("SA2"	,1	,FWxFilial("SA2")+SWB->WB_FORN+SWB->WB_LOJA	,"A2_NOME" )

			cLinha1A	:= 	'<span style="font-size: 13px; color: black;"><b>Processo de Câmbio</b></span>'

			cLinha2A	:= 	'<span style="font-size: 13px; color: black;"><b>Nr. Processo: </b></span>'	+ ;
							'<span style="font-size: 13px; color: blue ;">'+SWA->WA_HAWB+'</span>'
			
			cLinha3A	:= 	'<span style="font-size: 13px; color: black;"><b>Fornecedor:   </b></span>' 		+ ;																			 
							'<span style="font-size: 13px; color: blue ;">'+SWB->WB_FORN+'/</span>'			+ ;
							'<span style="font-size: 13px; color: blue ;">'+SWB->WB_LOJA+'-</span>'			+ ;
							'<span style="font-size: 13px; color: blue ;">'+cNomeAux+'</span>'
		Endif

	Else
		cNomeAux	:= 	Posicione("SA1"	,1	,FWxFilial("SA1")+P56->P56_E1CLIE+P56->P56_E1LOJA	,"A1_NOME" )

		//Chamado 001055: o cabeçalho mostra o processo do lançamento posicionado (Repatriamento, Claim, Garantia
		//ou Reembolso), com o dado que identifica cada um; antes era sempre "Processo de Repatriamento" e "PO:"
		aProc		:= F2310Proc()

		cLinha1A	:= 	'<span style="font-size: 13px; color: black;"><b>Processo de ' + aProc[1] + '</b></span>'

		cLinha2A	:= 	'<span style="font-size: 13px; color: black;"><b>' + aProc[2] + ':       </b></span>' + ;
						'<span style="font-size: 13px; color: blue ;">' + aProc[3] + '</span>'

		cLinha3A	:= 	'<span style="font-size: 13px; color: black;"><b>Cliente: </b></span>' 		+ ;
						'<span style="font-size: 13px; color: blue ;">'+P56->P56_E1CLIE+'/</span>'	+ ;
						'<span style="font-size: 13px; color: blue ;">'+P56->P56_E1LOJA+'-</span>'	+ ;
						'<span style="font-size: 13px; color: blue ;">'+cNomeAux+'</span>'
	Endif
	
	//Largura dos textos acompanha a largura do painel (evita corte em monitor menor)
	nLargA				:= ( oPanel_A:nClientWidth / 2 ) - 4
	if nLargA <= 0
		nLargA			:= ( nLargDlg * nPercDad / 100 ) - 10
	Endif

	TSay():New(002, 002, {|| cLinha1A} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , nLargA, 10, , , , , , .T., , )
	TSay():New(012, 002, {|| cLinha2A} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , nLargA, 10, , , , , , .T., , ) 
	TSay():New(022, 002, {|| cLinha3A} ,oPanel_A  ,"" , ,  , , , .T.,      ,            , nLargA, 10, , , , , , .T., , )

	//---
	oPanel_B    		:= oFWLayer:getWinPanel("ACOES"	,"WIN2"	,"HEADER"	                                                  		)

	//Distribui os 4 botões em 4, 2 ou 1 coluna(s) conforme a largura disponível no painel
	nLargB				:= oPanel_B:nClientWidth / 2
	if nLargB <= 0
		nLargB			:= ( nLargDlg * ( 100 - nPercDad ) / 100 ) - 10
	Endif

	Do Case
		Case nLargB >= ( 4 * 62 ) + 10
			nColsBt		:= 4
		Case nLargB >= ( 2 * 62 ) + 6
			nColsBt		:= 2
		OtherWise
			nColsBt		:= 1
	EndCase

	nLargBt				:= Min( 80, Int( ( nLargB - ( 2 * ( nColsBt + 1 ) ) ) / nColsBt ) )
	nLargBt				:= Max( 40, nLargBt )
	aPosBt				:= fPosBotoes( 4, nColsBt, nLargBt )

	oButton1			:= TButton():New( aPosBt[1][1] ,aPosBt[1][2] ,"Incluir Tarifas"		,oPanel_B	,{|| IncSE2(lCambio	,"TAX") 	}	,nLargBt,12,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton1:cToolTip   := "Exibe janela de inclusão de títulos a pagar TARIFAS"

	
	oButton1b			:= TButton():New( aPosBt[2][1] ,aPosBt[2][2] ,"Incluir IOF"		,oPanel_B	,{|| IncSE2(lCambio	,"IOF") 	}	,nLargBt,12,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton1b:cToolTip  := "Exibe janela de inclusão de títulos a pagar IOF"
	
	oButton2            := TButton():New( aPosBt[3][1] ,aPosBt[3][2] ,"Visualizar Título"	,oPanel_B	,{|| VisSE2()					}	,nLargBt,12,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton2:cToolTip   := "Exibe janela para visualização do título de Tarifas/IOF posicionado"

	if lRet
		oButton2:Enable()
	else
		oButton2:Disable()
	Endif

	oButton3            := TButton():New( aPosBt[4][1] ,aPosBt[4][2] ,"Sair"				,oPanel_B	,{|| oDlgTX:End()	}	,nLargBt,12,,,.F.,.T.,.F.,,.F.,,,.F.     )
	oButton3:cToolTip   := "Retorna a janela anterior"

	oFWLayer:addLine(   "BROWSER"	,100-nPercCab,.F.				                                                                                        )
	oFWLayer:addCollumn("BRWVINC"	,100	    ,.T.	                        ,"BROWSER"                                                                  )
	oFWLayer:addWindow( "BRWVINC"	,"WIN3"	    ,"Tarifas/IOFs"	                ,100	    ,.F.	,.T.	,{||}	,"BROWSER"  ,Nil                        )

	oPanel_C 	        := oFWLayer:getWinPanel("BRWVINC"	,"WIN3"	,"BROWSER"	                                                                            )

	oBrwTX              := FWBrowse():New()
	oBrwTX:SetDataTable( .T. )
	oBrwTX:SetAlias(cAliasSE2)
	oBrwTX:SetOwner(oPanel_C)

	oBrwTX:AddLegend("Empty(E2_BAIXA)"		,"GREEN"    ,"Em Aberto"    )
	oBrwTX:AddLegend("!Empty(E2_BAIXA)"		,"RED"    	,"Baixado"		)
	
	oBrwTX:SetColumns(aColunas)
	oBrwTX:DisableFilter()
	oBrwTX:DisableReport()
	//---

	oBrwTX:Activate()
	oDlgTX:Activate()

	RestArea(aAreaAtu)
Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} fPosBotoes
            Calcula a posição (linha/coluna) de cada botão do painel de Ações,
            distribuindo-os em grade conforme a quantidade de colunas.

@author     Edson Bella
@since      03/11/2026
@param      nQtdBt,  numeric, Quantidade de botões
@param      nColsBt, numeric, Quantidade de colunas da grade
@param      nLargBt, numeric, Largura de cada botão
@return     array, { {nLinha, nColuna}, ... }
/*/
//-------------------------------------------------------------------
Static Function fPosBotoes(	nQtdBt		as numeric	,;
							nColsBt		as numeric	,;
							nLargBt		as numeric	 ;
						  )
	Local aPos		as array
	Local nI		as numeric

	aPos			:= {}

	For nI := 1 To nQtdBt
		aAdd( aPos, {	002 + ( Int( ( nI - 1 ) / nColsBt ) * 14 )		,;	//Linha
						002 + ( Mod( nI - 1, nColsBt ) * ( nLargBt + 2 ) )	 ;	//Coluna
					} )
	Next nI

Return( aPos )
//------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Acha os dados de tarifas para o registro posicionado

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function AchaSE2(	lCambio		as logical )
	Local lRet			as logical
	Local cAliasAux		as character
	Local cQry			as character

	lRet				:= .f.
	cAliasAux			:= ""
	cQry				:= ""

	cQry	+= "SELECT	E2_NUM		,E2_PREFIXO	,E2_TIPO	,E2_EMISSAO	,E2_FORNECE	,E2_LOJA	,A2_NOME	,	"
	cQry	+= "		E2_VENCTO	,E2_VENCREA	,E2_VALOR	,E2_TXMOEDA	,E2_VLCRUZ	,E2_BAIXA	,P61_RECSE2	,	E2_MOEDA ,	"
	cQry	+= "		CASE WHEN E2_HIST LIKE '%TARIFAS%' OR E2_HIST LIKE '%TAXAS%' THEN 'Tarifa' WHEN E2_HIST LIKE '%IOF%' THEN 'IOF' ELSE ' ' END TIPDSP ,	"
	cQry	+= "		( SELECT MIN(SYF.YF_MOEDA) FROM " + RetSQLName("SYF") + " SYF "
	cQry	+= "		   WHERE SYF.YF_FILIAL = '" + FWxFilial("SYF") + "' AND SYF.YF_MOEFAT = SE2.E2_MOEDA AND SYF.D_E_L_E_T_ = ' ' ) YF_MOEDA "

	cQry	+= "FROM 	" + RetSQLName("P61") + " P61															"
	cQry	+= "JOIN	" + RetSQLName("SE2") + " SE2 ON ( E2_FILIAL = '" + FWxFilial("SE2") + "' AND SE2.R_E_C_N_O_ = P61_RECSE2 	AND SE2.D_E_L_E_T_ = ' ')								"
	cQry	+= "JOIN	" + RetSQLName("SA2") + " SA2 ON ( A2_FILIAL = '" + FWxFilial("SA2") + "' AND A2_COD = E2_FORNECE 			AND A2_LOJA = E2_LOJA	AND SA2.D_E_L_E_T_ = ' ' )		"
	
	cQry	+= "WHERE 	P61_FILIAL 	= '" + FWxFilial("P61") 	+ "' "

	IF lCambio
		cQry	+= "	AND	P61_HAWB	= '" + SWA->WA_HAWB 	+ "' "
		//cQry	+= "	AND P61_PO_DI	= '" + SWA->WA_PO_DI	+ "' "
	Else
		cQry	+= "	AND	P61_IDP56	= '" + P56->P56_ID 		+ "' "
	Endif

	cQry	+= "	AND P61.D_E_L_E_T_ = ' ' "
	cQry	+= "ORDER BY P61_RECSE2 "

	cAliasAux := MPSysOpenQuery( ChangeQuery(cQry) )

	Do While (cAliasAux)->( !EoF() )

		lRet	:= .T.

		RecLock( cAliasSE2	,.T. )
			(cAliasSE2)->E2_NUM			:= (cAliasAux)->E2_NUM			
			(cAliasSE2)->E2_PREFIXO		:= (cAliasAux)->E2_PREFIXO		
			(cAliasSE2)->E2_TIPO		:= (cAliasAux)->E2_TIPO
			(cAliasSE2)->TIPDSP			:= (cAliasAux)->TIPDSP
			(cAliasSE2)->E2_EMISSAO		:= StoD( (cAliasAux)->E2_EMISSAO )
			(cAliasSE2)->E2_FORNECE		:= (cAliasAux)->E2_FORNECE			
			(cAliasSE2)->E2_LOJA		:= (cAliasAux)->E2_LOJA			
			(cAliasSE2)->A2_NOME		:= (cAliasAux)->A2_NOME			
			(cAliasSE2)->E2_VENCTO		:= StoD( (cAliasAux)->E2_VENCTO	)
			(cAliasSE2)->E2_VENCREA		:= StoD( (cAliasAux)->E2_VENCREA )
			(cAliasSE2)->YF_MOEDA		:= (cAliasAux)->YF_MOEDA
			(cAliasSE2)->E2_VALOR		:= (cAliasAux)->E2_VALOR			
			//Sem taxa no título, o Financeiro converte pela taxa do dia: mostra a taxa do Valor R$ (retorno de 09/11/2026)
			If (cAliasAux)->E2_TXMOEDA > 0 .Or. (cAliasAux)->E2_MOEDA <= 1 .Or. (cAliasAux)->E2_VALOR <= 0
				(cAliasSE2)->E2_TXMOEDA	:= (cAliasAux)->E2_TXMOEDA
			Else
				(cAliasSE2)->E2_TXMOEDA	:= Round( (cAliasAux)->E2_VLCRUZ / (cAliasAux)->E2_VALOR	,TamSX3("E2_TXMOEDA")[2] )
			Endif
			(cAliasSE2)->E2_VLCRUZ		:= (cAliasAux)->E2_VLCRUZ				
			(cAliasSE2)->E2_BAIXA		:= StoD( (cAliasAux)->E2_BAIXA	)
			(cAliasSE2)->P61_RECSE2		:= (cAliasAux)->P61_RECSE2	
		(cAliasSE2)->( msUnLock() )
		
		(cAliasAux)->( dbSkip() )
	Enddo

	(cAliasAux)->( dbCloseArea() )

Return(lRet)
//------------------------------------------------------------------
/*/{Protheus.doc} fCriaCols
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Monta Colunas para o Browser

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function fCriaCols()
	Local nAtual   := 0
	Local aColunas := {}
	Local aEstrut  := {}
	Local oColumn

	//Adicionando campos que serão mostrados na tela
	//[1] - Campo da Temporaria
	//[2] - Titulo
	//[3] - Tipo
	//[4] - Tamanho
	//[5] - Decimais
	//[6] - Máscara

	aAdd(aEstrut, { "E2_NUM"        ,'Título'  			,GetSX3Cache("E2_NUM"       ,"X3_TIPO") ,GetSX3Cache("E2_NUM"       ,"X3_TAMANHO")  ,GetSX3Cache("E2_NUM"       ,"X3_DECIMAL")  ,GetSX3Cache("E2_NUM"       ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_PREFIXO"    ,'Prefixo'	        ,GetSX3Cache("E2_PREFIXO"   ,"X3_TIPO") ,GetSX3Cache("E2_PREFIXO"   ,"X3_TAMANHO") 	,GetSX3Cache("E2_PREFIXO"   ,"X3_DECIMAL")  ,GetSX3Cache("E2_PREFIXO"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_TIPO"   	,'Tipo'			    ,GetSX3Cache("E2_TIPO"      ,"X3_TIPO") ,GetSX3Cache("E2_TIPO"      ,"X3_TAMANHO")  ,GetSX3Cache("E2_TIPO"      ,"X3_DECIMAL")  ,GetSX3Cache("E2_TIPO"      ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "TIPDSP"		,'Tarifa/IOF'		,"C"						,7								,0								,"@!"							}	)
	aAdd(aEstrut, { "E2_EMISSAO"	,'Emissão'	        ,GetSX3Cache("E2_EMISSAO"   ,"X3_TIPO") ,GetSX3Cache("E2_EMISSAO"   ,"X3_TAMANHO")  ,GetSX3Cache("E2_EMISSAO"   ,"X3_DECIMAL")  ,GetSX3Cache("E2_EMISSAO"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_FORNECE"	,'Cod. Forn'	    ,GetSX3Cache("E2_FORNECE"   ,"X3_TIPO") ,GetSX3Cache("E2_FORNECE"   ,"X3_TAMANHO")  ,GetSX3Cache("E2_FORNECE"   ,"X3_DECIMAL")  ,GetSX3Cache("E2_FORNECE"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_LOJA"   	,'Loja'			    ,GetSX3Cache("E2_LOJA"      ,"X3_TIPO") ,GetSX3Cache("E2_LOJA"      ,"X3_TAMANHO")  ,GetSX3Cache("E2_LOJA"      ,"X3_DECIMAL")  ,GetSX3Cache("E2_LOJA"      ,"X3_PICTURE" )  }   )
    aAdd(aEstrut, { "A2_NOME"   	,'Nome Fornecedor'	,GetSX3Cache("A2_NOME"      ,"X3_TIPO") ,GetSX3Cache("A2_NOME"      ,"X3_TAMANHO")  ,GetSX3Cache("A2_NOME"      ,"X3_DECIMAL")  ,GetSX3Cache("A2_NOME"      ,"X3_PICTURE" )  }   )
    aAdd(aEstrut, { "E2_VENCTO"     ,'Vencimento'       ,GetSX3Cache("E2_VENCTO"    ,"X3_TIPO") ,GetSX3Cache("E2_VENCTO"    ,"X3_TAMANHO")  ,GetSX3Cache("E2_VENCTO"    ,"X3_DECIMAL")  ,GetSX3Cache("E2_VENCTO"    ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_VENCREA"    ,'Venc. Real'       ,GetSX3Cache("E2_VENCREA"   ,"X3_TIPO") ,GetSX3Cache("E2_VENCREA"   ,"X3_TAMANHO")  ,GetSX3Cache("E2_VENCREA"   ,"X3_DECIMAL")  ,GetSX3Cache("E2_VENCREA"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "YF_MOEDA"      ,'Moeda'            ,GetSX3Cache("YF_MOEDA"     ,"X3_TIPO") ,GetSX3Cache("YF_MOEDA"     ,"X3_TAMANHO")  ,GetSX3Cache("YF_MOEDA"     ,"X3_DECIMAL")  ,GetSX3Cache("YF_MOEDA"     ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_VALOR"      ,'Valor'            ,GetSX3Cache("E2_VALOR"     ,"X3_TIPO") ,GetSX3Cache("E2_VALOR"     ,"X3_TAMANHO")  ,GetSX3Cache("E2_VALOR"     ,"X3_DECIMAL")  ,GetSX3Cache("E2_VALOR"     ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_TXMOEDA"    ,'Taxa'             ,GetSX3Cache("E2_TXMOEDA"   ,"X3_TIPO") ,GetSX3Cache("E2_TXMOEDA"   ,"X3_TAMANHO")  ,GetSX3Cache("E2_TXMOEDA"   ,"X3_DECIMAL")  ,GetSX3Cache("E2_TXMOEDA"   ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_VLCRUZ"     ,'Valor R$'         ,GetSX3Cache("E2_VLCRUZ"    ,"X3_TIPO") ,GetSX3Cache("E2_VLCRUZ"    ,"X3_TAMANHO")  ,GetSX3Cache("E2_VLCRUZ"    ,"X3_DECIMAL")  ,GetSX3Cache("E2_VLCRUZ"    ,"X3_PICTURE" )  }   )
	aAdd(aEstrut, { "E2_BAIXA"      ,'Data Baixa'       ,GetSX3Cache("E2_BAIXA"     ,"X3_TIPO") ,GetSX3Cache("E2_BAIXA"     ,"X3_TAMANHO")  ,GetSX3Cache("E2_BAIXA"     ,"X3_DECIMAL")  ,GetSX3Cache("E2_BAIXA"     ,"X3_PICTURE" )  }   )

	//Percorrendo todos os campos da estrutura
	For nAtual := 1 To Len(aEstrut)
		//Cria a coluna
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&('{|| ' + cAliasSE2 + '->' + aEstrut[nAtual][1] +'}'))     //Campo
		oColumn:SetTitle(aEstrut[nAtual][2])                                        //Título do campo
		oColumn:SetType(aEstrut[nAtual][3])                                         //Tipo de caractere
		oColumn:SetSize(aEstrut[nAtual][4])                                         //Definição do tamanho
		oColumn:SetDecimal(aEstrut[nAtual][5])                                      //Decimais
		oColumn:SetPicture(aEstrut[nAtual][6])                                      //Máscara

		//Adiciona a coluna
		aAdd(aColunas, oColumn)
	Next

Return( aColunas ) 
//------------------------------------------------------------------
/*/{Protheus.doc} IncSE2
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Inclusão de SE2

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function IncSE2(	lCambio		as logical 		,;
						cTipo		as character	 ;
					  )	
	Local cFunAtu		as character
	Local cAliasAtu		as character
	Local lRet			as logical	
	
	Private	cF01223Hst	as character

	cFunAtu				:= FunName()
	lRet				:= .F.
	cAliasAtu			:= Alias()

	If lCambio
		cF01223Hst			:= "Processo de Câmbio: " + SWA->WA_HAWB + iif(cTipo == "TAX"	,"|TARIFAS","|IOF")
	Else
		//Chamado 001055: histórico com o processo do lançamento posicionado (antes sempre "Repatriamento PO:")
		cF01223Hst			:= F2310Hist( iif(cTipo == "TAX"	,"|TARIFAS","|IOF") )
	Endif

	SetFunName( "FINA050" )
		dbSelectArea( "SE2" )
		FinA050( ,,3 )
	SetFunName( cFunAtu )

	dbSelectArea( cAliasAtu )

	oTempTable:ZAP()

	FWMsgRun(,{ ||lRet := AchaSE2( lCambio ) }    ,"Selecionando registros para exibição", "Aguarde...")
	(cAliasSE2)->( dbGoTop() )

	if lRet
		oButton2:Enable()
	Endif

	oBrwTX:SetAlias(cAliasSE2)
	oBrwTX:Gotop(.T.)
	oBrwTX:Refresh()

	oDlgTX:Refresh()

Return()
//------------------------------------------------------------------
/*/{Protheus.doc} VisSE2
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Visualização da SE2

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function VisSE2()	
	Local aAreaAtu	as array		
	Local cFunAtu	as character	
	
	aAreaAtu		:= FWGetArea()
	cFunAtu			:= FunName()
	
	SetFunName( "FINA050" )
		
		dbSelectArea( "SE2" )
		SE2->( dbGoTo( (cAliasSE2)->P61_RECSE2 ) )

		FinA050(,(cAliasSE2)->P61_RECSE2	,2 )
	SetFunName( cFunAtu )

	FWRestArea( aAreaAtu )
Return()
//------------------------------------------------------------------
/*/{Protheus.doc} F2310Proc
            Chamado 001055 (EIC09-ID01219): processo do lançamento posicionado
            na P56, para o cabeçalho e o histórico do título de Tarifas/IOF.
            Repatriamento continua com o PO; Claim, Garantia e Reembolso usam o
            mesmo dado do histórico do título a receber de cada ação (F0121911
            "HIST"): Claim Number, Referência (ou Chassi, sem referência) e
            NF/Série do reembolso.

@author     Joni
@since      09/12/2026
@type       Static Function
@return     array, {cProcesso, cRotulo, cIdentificacao, cPrefixoHistorico}
/*/
//-------------------------------------------------------------------
Static Function F2310Proc()
	Local aRet			as array
	Local nAcao			as numeric
	Local cIdent		as character

	nAcao				:= 0
	cIdent				:= ""

	If FindFunction("U_F0121911")
		nAcao			:= U_F0121911("ACAOIDX", P56->P56_ACAO)
	Endif

	Do Case
		Case nAcao == 1
			If P56->( FieldPos("P56_NRCLAI") ) > 0
				cIdent	:= AllTrim( P56->P56_NRCLAI )
			Endif
			aRet		:= { "Claim"		,"Claim Number"	,cIdent	,"Claim Nr: "		}
		Case nAcao == 2
			If Empty( P56->P56_REFERE ) .And. !Empty( P56->P56_CHASSI )
				aRet	:= { "Garantia"		,"Chassi"		,AllTrim( P56->P56_CHASSI )	,"Garantia CH: "	}
			Else
				aRet	:= { "Garantia"		,"Referência"	,AllTrim( P56->P56_REFERE )	,"Garantia RF: "	}
			Endif
		Case nAcao == 3
			cIdent		:= AllTrim( P56->P56_REEMBO )
			If P56->( FieldPos("P56_REESER") ) > 0 .And. !Empty( P56->P56_REESER )
				cIdent	+= "/" + AllTrim( P56->P56_REESER )
			Endif
			aRet		:= { "Reembolso"	,"NF Reembolso"	,cIdent	,"Reembolso NF: "	}
		OtherWise
			//Repatriamento (EIC06): como era
			aRet		:= { "Repatriamento"	,"PO"		,P56->P56_PO_NUM	,"Repatriamento PO: "	}
	EndCase

Return( aRet )
//------------------------------------------------------------------
/*/{Protheus.doc} F2310Hist
            Chamado 001055: texto do histórico do título de Tarifas/IOF (variável
            cF01223Hst, que o EVSHISTOR grava no E2_HIST trocando "|" por " - " e
            acrescentando o fornecedor). A identificação é cortada para o tipo
            (TARIFAS/IOF) caber no E2_HIST: a coluna Tarifa/IOF da tela procura
            esse texto no histórico.

@author     Joni
@since      09/12/2026
@type       Static Function
@param      cTipo, character, "|TARIFAS" ou "|IOF"
@return     character, histórico
/*/
//-------------------------------------------------------------------
Static Function F2310Hist(	cTipo		as character )
	Local aProc			as array
	Local cIdent		as character
	Local nMax			as numeric

	aProc				:= F2310Proc()
	cIdent				:= aProc[3]

	If aProc[1] <> "Repatriamento"
		nMax			:= TamSX3("E2_HIST")[1] - Len( aProc[4] ) - Len( cTipo ) - 2
		cIdent			:= Left( cIdent, Max( 0, nMax ) )
	Endif

Return( aProc[4] + cIdent + cTipo )
//------------------------------------------------------------------
/*/{Protheus.doc} F0122311
            Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Descrição da Moeda

@author     Alexandre Caetano
@since      04/11/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
User Function F0122311(nMoeda)
	Local cDesMoe		as character
	Local cAliasSYF		as character
	Local aAreaAtu		as array
		
	cDesMoe				:= ""
	cAliasSYF			:= GetNextAlias()
	aAreaAtu			:= FWGetArea()

	Default nMoeda		:= M->E2_MOEDA

	BeginSQL Alias cAliasSYF
		SELECT 	YF_DESC_SI
		FROM 	%table:SYF% SYF
		WHERE	YF_FILIAL 		= %xfilial:SYF% 
			AND YF_MOEFAT		= %exp:nMoeda%
			AND SYF.D_E_L_E_T_ 	= ' '
	EndSQL
	
	If (cAliasSYF)->( !EoF() ) 
		cDesMoe	:= Alltrim( (cAliasSYF)->YF_DESC_SI ) 
	Endif
	
	(cAliasSYF)->( dbCloseArea() ) 


	FWRestArea( aAreaAtu )
	
Return(cDesMoe)
