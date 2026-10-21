#Include "Protheus.Ch"
#Include "Totvs.Ch"
#Include 'TOPCONN.CH'
#Include "FWBROWSE.CH"

/*/{Protheus.doc} ZFATF039
    Função para montar Lote de Notas Fiscais para envio para o SAFRA (CAOA - Floor Plan)
    @type user function
    @author Victor Gisoldi Matos
    @since 03/07/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
User Function ZFATF039()

Local cGrpMot 		:= AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local nPos    		:= 0

Static aBrow     	:= {}
Static cAliasTmp 	:= ""
Static oBrwZFATF039	:= FWMBrowse():New()
Static nTotalLote	:= 0
Static cTitulo 		:= "Montar Lote: "
Static cLote	   	:= ""

Static _oMark 		:= Nil
Static _oDlgMark 	:= Nil
Static _oPanelUp 	:= Nil
Static _oTela 		:= Nil
Static _oPanelDown 	:= Nil
Static _dDataIni	:= CtoD(Space(08))
Static _dDataFim 	:= Date()
Static aStats		:= {}
Static cStats		:= 1
Static _cNotaDe	 	:= Space(TamSx3("F2_DOC")[1])
Static _cNotaAte 	:= Space(TamSx3("F2_DOC")[1])
Static _cCodCli  	:= Space(TamSx3("F2_CLIENTE")[1])
Static cCodCli		:= Space(TamSx3("F2_CLIENTE")[1])
Static cCondPgto	:= Space(TamSx3("F2_COND")[1])
//Static _cCNPJCli 	:= Space(TamSx3("A1_CGC")[1])
Static nSaldo		:= 0
Static cSaldoDisp	:= ""
Static cNomeCli		:= Space(TamSx3("ZB0_NOMCLI")[1])
Static nTotalSel	:= Space(TamSx3("F2_VALBRUT")[1])
Static lLimite		:= .F. // Variável para controlar se o limite de seleção de notas foi atingido ou não | .T. = Atingido, .F. = Não atingido
Static cFiltro		:= ""

Begin Sequence

	If !(FwxFilial("ZB1") $ cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF039")
		Break
		
	EndIf

	// Executa montagem da tela de lotes e tabela temporária
	If !TempLote()

		Break // Sai do processamento caso usuario cancele ou haja erro

	Else

		// Seleciona a Area de trabalho da tabela temporaria
		DbSelectArea(cAliasTmp)

		// Configuracoes do browse principal
		//oBrwZFATF039:SetAlias(cAliasTmp)
		//oBrwZFATF039:SetDescription(cTitulo)
		cLote := BuscaLote()
		oBrwZFATF039:SetDescription(cTitulo + cLote)

		// Cria as colunas do browse conforme estrutura definida em aBrow
		For nPos := 1 To Len(aBrow)

			_xValor := aBrow[nPos,2]                    // Nome do campo
			oColumn := FWBrwColumn():New()
			oColumn:SetData(&("{ ||" + _xValor + " }")) // Associa campo ao browse
			oColumn:SetTitle(aBrow[nPos,1])				// Titulo da coluna
			oColumn:SetSize(aBrow[nPos,4])				// Tamanho
			oColumn:SetDecimal(aBrow[nPos,5])			// Casas decimais
			oColumn:SetPicture(aBrow[nPos,6])			// Mascara
			oColumn:SetEdit(.F.)						// Permite edicao (se Necessario)
			oColumn:nAlign := 0                         // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
			oBrwZFATF039:SetColumns({oColumn})

		Next

		// Configuracoes adicionais do browse
		oBrwZFATF039:DisableDetails()
		oBrwZFATF039:SetAmbiente(.F.)
		oBrwZFATF039:SetWalkThru(.F.)
		oBrwZFATF039:ForceQuitButton()    

		// Botao para processar
		oBrwZFATF039:AddButton( "Selecionar Notas Fiscais"	, { || FwMsgRun( , { || U_SelNotas()    } , "Localizando Notas Fiscais"  , "Aguarde..." ) },,,, .F. , 2 )
		oBrwZFATF039:AddButton( "Enviar Lote Banco" 		, { || FwMsgRun( , { || EnviaArquivos() } , "Transmitindo Notas Fiscais" , "Aguarde..." ),CloseBrowse() },,,, .F. , 2 )
		oBrwZFATF039:AddButton( "Fechar"                   	, { || MsAguarde( { || CloseBrowse() } , 'Encerrando...' ) } , , 2 , , .F. )
		oBrwZFATF039:AddButton( "Planilha Financeira"		, { || FwMsgRun( , { || PlanFin()    } , "Calculando Planilha Financeira"  , "Aguarde..." ) },,,, .F. , 2 )

		oBrwZFATF039:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		oBrwZFATF039:Activate() 	// Exibe o browse
			
	EndIf

End Sequence

Return

/*/{Protheus.doc} TempLote
	Monta tabela temporaria com as notas fiscais a serem enviadas para o SAFRA (CAOA - Floor Plan)
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 06/07/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function TempLote()

Local lErro   := .T.
Local aStru   := {}
Local aCampos := {}
Local cQryTmp := ""
Local cTable  := ""
Local oTable  := Nil
Local nPos    := 0

Static cMark  := GetMark()

// Implementação da função
Begin Sequence

	If Empty(cMark)

		cMark  := GetMark()

	EndIf

	If !Empty(cAliasTmp) .And. Select((cAliasTmp)) <> 0

		(cAliasTmp)->(DbCloseArea())
		Ferase(cAliasTmp+GetDBExtension())

	Endif

	cAliasTmp := ""

    aCampos := {}

	// Campos utilizados na consulta e no Browse
	//			   { Alias	, Campo         , Tipo					  , Titulo          , Tamanho	              , Decimal		            , Pict                , Browse }
    Aadd( aCampos, { ""	    , "ZB1_FILIAL"  , TamSX3("ZB1_FILIAL")[3] , "Filial"        , TamSX3("ZB1_FILIAL")[1] , TamSX3("ZB1_FILIAL")[2]	, "@!" 				  , .T.    } )	// [01] Cod Produto
	Aadd( aCampos, { ""	    , "ZB1_DOC"     , TamSX3("ZB1_DOC")[3]    , "Doc"	        , TamSX3("ZB1_DOC")[1]	  , TamSX3("ZB1_DOC")[2]	, 					  , .T.    } )	// [02] Quantidade Saida
	Aadd( aCampos, { ""	    , "ZB1_SERIE"   , TamSX3("ZB1_SERIE")[3]  , "Serie"         , TamSX3("ZB1_SERIE")[1]  , TamSX3("ZB1_SERIE")[2]	, 					  , .T.    } )	// [03] Media Diaria
	//adicionar nome do cliente
	Aadd( aCampos, { ""	    , "ZB1_CLIENT"  , TamSX3("ZB1_CLIENT")[3] , "Cliente"       , TamSX3("ZB1_CLIENT")[1] , TamSX3("ZB1_CLIENT")[2]	, 					  , .T.    } )	// [04] Demanda Maritimo
	Aadd( aCampos, { ""	    , "ZB1_LOJA"    , TamSX3("ZB1_LOJA")[3]   , "Loja"          , TamSX3("ZB1_LOJA")[1]	  , TamSX3("ZB1_LOJA")[2]	, 					  , .T.    } )	// [05] Demanda Aereo
	Aadd( aCampos, { ""	    , "ZB1_CHVNFE"  , TamSX3("ZB1_CHVNFE")[3] , "Chave da Nota" , TamSX3("ZB1_CHVNFE")[1] , TamSX3("ZB1_CHVNFE")[2]	, 					  , .T.    } )	// [06] Compra em Transporte
	Aadd( aCampos, { ""	    , "ZB1_EMISSA"  , TamSX3("ZB1_EMISSA")[3] , "Emissao"       , TamSX3("ZB1_EMISSA")[1] , TamSX3("ZB1_EMISSA")[2]	, 					  , .T.    } )	// [07] Pedido de Compras
    Aadd( aCampos, { ""	    , "ZB1_CHASSI"  , TamSX3("ZB1_CHASSI")[3] , "Chassi"        , TamSX3("ZB1_CHASSI")[1] , TamSX3("ZB1_CHASSI")[2]	,					  , .T.    } )	// [08] Unidade de Medida
    Aadd( aCampos, { ""	    , "F2_VALBRUT"  , TamSX3("F2_VALBRUT")[3] , "Valor Bruto"   , TamSX3("F2_VALBRUT")[1] , TamSX3("F2_VALBRUT")[2]	, "@E 999,999,999.99" , .T.    } )	// [09] Valor Bruto

	aBrow := {}	// Apresenta no Browse
    aStru := {}	// Estrutura do Banco

    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]	//Valida se a coluna ira para o Browse

            Aadd( aBrow , { aCampos[nPos,4],;   //titulo
                            aCampos[nPos,2],;	//campo
                            aCampos[nPos,3],;	//tipo
                            aCampos[nPos,5],;	//tamanho    
                            aCampos[nPos,6],;	//decimal
                            aCampos[nPos,7],;	//pict
                            "";					//Combo
                        })

        Endif

        Aadd(aStru, { aCampos[nPos,02], aCampos[nPos,03], aCampos[nPos,05], aCampos[nPos,06] })

    Next

    oTable := FWTemporaryTable():New()
    oTable:SetFields(aStru)
    oTable:Create()
    cAliasTmp := oTable:GetAlias()
	oBrwZFATF039:SetAlias(cAliasTmp)
    cTable := oTable:GetRealName()

	// Carrega campos da tabela temporaria
    cQryTmp := "INSERT INTO " + cTable + "	"                       + (Chr(13)+Chr(10))
    cQryTmp += "("
    For nPos := 01 To Len(aStru)
        cQryTmp += aStru[nPos,1]
		If nPos < Len(aStru)
			cQryTmp += ", "
		EndIf
    NEXT nPos
    cQryTmp += ") "                                                     + CRLF
    cQryTmp += "SELECT "                                                + CRLF
    cQryTmp += "    SF2.F2_FILIAL, "                                    + CRLF
    cQryTmp += "    SF2.F2_DOC, "                                       + CRLF
    cQryTmp += "    SF2.F2_SERIE, "                                     + CRLF
    cQryTmp += "    SF2.F2_CLIENTE, "                                   + CRLF
    cQryTmp += "    SF2.F2_LOJA, "                                      + CRLF
    cQryTmp += "    SF2.F2_CHVNFE, "                                    + CRLF
    cQryTmp += "    SF2.F2_EMISSAO, "                                   + CRLF
    cQryTmp += "    SD2.D2_NUMSERI, "                                   + CRLF
    cQryTmp += "    SF2.F2_VALBRUT "                                    + CRLF
    cQryTmp += "FROM " + RetSqlName('SF2') + " SF2 "                    + CRLF
    cQryTmp += "LEFT JOIN " + RetSqlName('SD2') + " SD2 "               + CRLF
    cQryTmp += "    ON SD2.D2_FILIAL = SF2.F2_FILIAL "                  + CRLF
    cQryTmp += "    AND SD2.D2_DOC = SF2.F2_DOC "                       + CRLF
    cQryTmp += "    AND SD2.D2_SERIE = SF2.F2_SERIE "                   + CRLF
    cQryTmp += "    AND SD2.D2_CLIENTE = SF2.F2_CLIENTE "               + CRLF
    cQryTmp += "    AND SD2.D2_LOJA = SF2.F2_LOJA "                     + CRLF
    cQryTmp += "    AND SD2.D_E_L_E_T_ = ' ' "                          + CRLF
    cQryTmp += "WHERE SF2.F2_FILIAL = '" + FwXFilial("SF2") + "' "      + CRLF
    cQryTmp += "    AND SF2.F2_XMARKFP = '" + cMark + "' "     			+ CRLF // campo do markbrowse
    cQryTmp += "    AND SF2.D_E_L_E_T_ = ' ' "                          + CRLF

    nStatus := TCSqlExec(cQryTmp)

    If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

	oBrwZFATF039:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	
    /*
    (cAliasTmp)->(DbGoTop())

	If (cAliasTmp)->(Eof())

		MSGINFO("nao existem produtos para Sugerir Compras, com os parametros informados", "Atencao")
		Break

	EndIf
    */

End Sequence

Return lErro

/*/{Protheus.doc} SelNotas
	Busca NFs a serem selecionadas
	@type  User Function
	@author Victor Gisoldi Matos
	@since 24/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
User Function SelNotas()

Local _cIdCab		:= ""
Local _cIdGrid		:= ""
Local _oGroup		:= Nil
Local _oFnt10    	:= TFont():New("Courier New",10,0)
Local _aAdvSize		:= {}
Local _aInfoAdvSize	:= {}
Local _aObjSize		:= {}
Local _aObjCoords	:= {}
Local _aArea 		:= GetArea()
Local _aColumns		:= {}
Local _aCampos		:= {}
//Local aCliente 		:= {}
/*Local _nRet := 0
Local _aSays		:= {} // Mensagens exibidas na tela de parametros
Local _aButtons		:= {} // Botoes da tela de parametros*/
Local _aParam		:= {} // Parametros da tela de parametros

Static cGrpEconomico := Space(TamSx3("ZB0_GRPMON")[1]) //Local cGrpEconomico	:= cCodCli
Static _aRet		:= {} // parametros retornados pelo FormBatch
//Static aSeleciodados	:= {}

Begin Sequence

	// Monta array de parametros para tela de seleção de clientes
	_aParam	 := {}

	//				{ Tipo , Descricao					  , Inicializador , Picture , Mascara , consulta F3 , Validacao , Tamanho , Obrigatorio }
	aAdd( _aParam,	{ 1	   , OemToAnsi("Grupo Economico") , cGrpEconomico , "@!"	, ".T."	  , "ZB0"	    , ".T."	    , 100	  , .T.	        }	) // [1]

	ParamBox(_aParam,cTitulo,@_aRet,,,.T.,,,,"ZFATF039",.T.,.F.)

	If Len(_aRet) == 0 // Caso nao tenha sido selecionado nenhum parametro (Necessario ao menos abrir a lista dos parametros e confirmar)

		_lRet := .F.  
		Break 

	Endif

	cGrpEconomico := AllTrim(_aRet[1]) // Recebe o grupo economico selecionado na tela de parametros

	// Resetar variáveis de controle
	lLimite		:= .F.
	nTotalSel	:= "0"
	cCondPgto 	:= AllTrim(SuperGetMV("CMV_FAT029",,"'005'")) 
	cFiltro		:= ""
	cCodCli     := ""
	_dDataIni	:= CtoD(Space(08))
	_dDataFim 	:= Date()
	aStats		:= { " " , "NF Não Enviada" , "NF Enviada" , "NF Na fila de Envio" }
	cStats 		:= ""
	_cNotaDe 	:= Space(TamSx3("F2_DOC")[1])
	_cNotaAte 	:= Space(TamSx3("F2_DOC")[1])

	aCliente	:= BuscaClientes(cGrpEconomico) // Busca os clientes relacionados ao grupo econômico informado
	nSaldo 		:= BuscaSaldo(cGrpEconomico) // Busca o saldo disponível para o grupo econômico informado
	cSaldoDisp	:= Transform(nSaldo, "@E 999,999,999.99")

	DbSelectArea("SF2")

	_aAdvSize		:= MsAdvSize( )
	_aInfoAdvSize	:= { _aAdvSize[1] , _aAdvSize[2] , _aAdvSize[3] , _aAdvSize[4] , 5 , 15 }
	aAdd( _aObjCoords , { 000 , 000 , .T. , .T. } )
	_aObjSize		:= MsObjSize( _aInfoAdvSize , _aObjCoords )
		
	Define MsDialog _oDlgMark From _aAdvSize[7],0 to _aAdvSize[6],_aAdvSize[5] Title "Seleção de Notas Fiscais a Transmitir" Pixel  

	// Cria o conteiner onde serao colocados os paineis
	_oTela     	:= FWFormContainer():New( _oDlgMark )
	_cIdCab	  	:= _oTela:CreateHorizontalBox( 25 )
	_cIdGrid   	:= _oTela:CreateHorizontalBox( 70 )

	_oTela:Activate( _oDlgMark, .F. )

	//Cria os paineis onde serao colocados os browses
	_oPanelUp  	:= _oTela:GeTPanel( _cIdCab )
	_oPanelDown	:= _oTela:GeTPanel( _cIdGrid )
		
	_nLinha 	:= _aObjSize[1,2]
	_nCol   	:= 70
	_nLinha2 	:= _aObjSize[1,4]
	@ 0 , _nLinha	GROUP _oGroup TO _nCol,_nLinha2  LABEL OemToAnsi("Parametros Pesquisa") OF _oPanelUp PIXEL	
		
	_nLinha := _aObjSize[1,1]*0.2
	_nCol   := _aObjSize[1,2] + 10  

	@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Emissão De") 		SIZE 038,007	OF _oPanelUp PIXEL
	@ _nLinha+6	, _nCol+1 	MSGET _dDataIni SIZE 040,007	OF _oPanelUp 			PIXEL WHEN .T. VALID .T.
	@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Emissão Até") 		SIZE 038,007	OF _oPanelUp PIXEL
	@ _nLinha+6	, _nCol+80	MSGET _dDataFim SIZE 040,007	OF _oPanelUp  			PIXEL WHEN .T. VALID !Empty(_dDataFim) .And. _dDataFim >= _dDataIni
	@ _nLinha	, _nCol+160 SAY   OemToAnsi("Nota Fiscal De") 	SIZE 038,007	OF _oPanelUp PIXEL
	@ _nLinha+6	, _nCol+160 MSGET _cNotaDe SIZE 010,007		OF _oPanelUp F3 'SF2' 	PIXEL WHEN .T. VALID .T.
	@ _nLinha	, _nCol+240 SAY   OemToAnsi("Nota Fiscal Até") 	SIZE 038,007	OF _oPanelUp PIXEL
	@ _nLinha+6	, _nCol+240	MSGET _cNotaAte SIZE 010,007	OF _oPanelUp F3 'SF2'	PIXEL WHEN .T. VALID .T.
	@ _nLinha	, _nCol+320 SAY   OemToAnsi("Status") 			SIZE 038,007	OF _oPanelUp PIXEL
	@ _nLinha+6	, _nCol+320	COMBOBOX cStats ITEMS aStats SIZE 080,012		OF _oPanelUp			PIXEL WHEN .T. VALID .T.

	_nLinha += 20
	@ _nLinha	, _nCol+1 	SAY   OemToAnsi("Grupo Economico") 		SIZE 045,007	OF _oPanelUp PIXEL
	@ _nLinha+6 , _nCol+1	MSGET cGrpEconomico SIZE 060,007	OF _oPanelUp	PIXEL WHEN .F. VALID .T.
	@ _nLinha	, _nCol+80 	SAY   OemToAnsi("Nome Grupo") 			SIZE 045,007	OF _oPanelUp PIXEL
	@ _nLinha+6 , _nCol+80	MSGET cNomeCli SIZE 060,007			OF _oPanelUp	PIXEL WHEN .F. VALID .T.
	@ _nLinha	, _nCol+160 SAY   OemToAnsi("Saldo Disponível") 	SIZE 045,007	OF _oPanelUp PIXEL
	@ _nLinha+6 , _nCol+160	MSGET cSaldoDisp SIZE 060,007		OF _oPanelUp	PIXEL WHEN .F. VALID .T.
	//@ _nLinha	, _nCol+240 SAY   OemToAnsi("Total Selecionado")	SIZE 045,007	OF _oPanelUp PIXEL
	//@ _nLinha+6 , _nCol+240	MSGET nTotalSel SIZE 060,007		OF _oPanelUp	PIXEL WHEN .F. VALID .T.

	//Preparar visualização de colunas   
	_aColumns := {}
	_aCampos  := {}

	Aadd(_aCampos,{"F2_DOC"     , PesqPict("SF2","F2_DOC")}  ) 
	Aadd(_aCampos,{"F2_SERIE"   , PesqPict("SF2","F2_SERIE")} )  
	Aadd(_aCampos,{"F2_CLIENTE" , PesqPict("SF2","F2_CLIENTE")} )  
	Aadd(_aCampos,{"F2_LOJA"    , PesqPict("SF2","F2_LOJA")} )  
	Aadd(_aCampos,{"F2_EMISSAO" , PesqPict("SF2","F2_EMISSAO")} )  
	Aadd(_aCampos,{"F2_EST"     , PesqPict("SF2","F2_EST")} )  
	aEval(_aCampos, { |e| Aadd(_aColumns, { Posicione('SX3', 2, AllTrim(e[1]), 'X3Titulo()'), e[1], SX3->X3_TIPO, SX3->X3_TAMANHO, SX3->X3_DECIMAL,e[2]} ) } )

	_oMark := FWMarkBrowse():New()
	_oMark:SetAlias( "SF2" )
	_oMark:SetFields(_aColumns)
	_oMark:SetFontBrowse(_oFnt10) 
	_oMark:SetDescription("Selecionar Notas ")  

	// Filtra somente notas autorizadas na SEFAZ
	cFiltro  +=  " F2_FILIAL = '"+xFilial('SF2')+"' AND F2_FIMP = 'S' "
	cCodCli := ArrTokStr(aCliente, ",") // Transformar array de clientes em string para filtro
	If !Empty(cCodCli)
		cFiltro += " AND F2_CLIENTE IN (" + cCodCli + ") " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	EndIf
	If !Empty(cCondPgto)
		cFiltro += " AND F2_COND IN (" + cCondPgto + ") " // FILTRO POR CONDIÇÃO DE PAGAMENTO
	EndIf
	_oMark:SetFilterDefault("@"+cFiltro)

	_oMark:SetOwner(_oPanelDown) //Indica o container onde sera criado o browse

	//Indicador do campo que sofrerá o checklist
	_oMark:SetFieldMark( 'F2_XMARKFP' ) // CRIAR CAMPO PARA MARK 
	_oMark:SetMark( cMark , "SF2", "F2_XMARKFP") //cMark, cAlias, cField 
	_oMark:ForceQuitButton()                  
	_oMark:SetMenuDef( 'ZFATF039' )
	//_oMark:SetSemaphore(.T.) // GAP764 - Desabilitado o semaforo, para poder funcionar o SetAllMark e ALLMark

	// CRIAR LEGENDA PARA O CAMPO F2_XFLOORP COM STATUS DE "TRANSMITIDOS" OU "NÃO TRANSMITIDOS" PARA O FLOOR PLAN
	_oMark:AddLegend( "F2_XFLOORP == ' '"	, "BR_CINZA"	, OemToAnsi("NF Não Enviada ao SAFRA"		)	)  
	_oMark:AddLegend( "F2_XFLOORP == 'X'"	, "DISABLE"		, OemToAnsi("NF Enviada ao SAFRA"			)	)  
	_oMark:AddLegend( "F2_XFLOORP == 'S'"	, "BR_AZUL"		, OemToAnsi("NF Na fila de Envio ao SAFRA"	)	)  

	_oMark:AddButton( "Adicionar ao Lote" 	 , { || FwMsgRun(, { || TempLote() } , "Processando Arquivo " , "Aguarde...") , FwMsgRun(, { || AtualizaTotal( /*@nTotalSel*/ ) } , "Atualizando total" , "Aguarde...")  },,,, .F., 2 )
	_oMark:AddButton( "Aplicar Filtro" 	  	 , { || FwMsgRun(, { || AtuFiltro() , _oMark:Refresh(.F.) } , "Processando Arquivo " , "Aguarde...")  },,,, .F., 2 )  
	//_oMark:AddButton( "Marca/Desmarca todos" , { || FwMsgRun(, { || MarcaTudo() } , "Marcando/Desmarcando todos Arquivos " , "Aguarde...")  },,,, .F., 2 )

	// Habilita a opção de marcar todos
	_oMark:SetAllMark({|| FwMsgRun(, { || _oMark:AllMark() } , "Selecionando Arquivos" , "Aguarde...") }) // GAP764 - Adicionado o AllMark

	//_oMark:SetAfterMark( { ||  FwMsgRun(, { || AtualizaTotal( @nTotalSel ) } , "Atualizando total" , "Aguarde...") } ) // GAP764 - A funcao SetAfterMark não funciona em conjunto com a AllMark, ele entra em loop e não executa o aftermark | AtualizaTotal movido para chamar junto com o botão Adicionar ao Lote

	_oMark:DisableReport()
	_oMark:SetInvert(.F.)
	_oMark:Activate()

	ACTIVATE MSDIALOG _oDlgMark CENTERED

End Sequence

RestArea(_aArea)

Return Nil

/*/{Protheus.doc} AtuFiltro
	Atualiza o MarkBrowse conforme filtro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtuFiltro()

Local _cFiltro := cFiltro
Local aCliente := {}

aCliente := BuscaClientes( cGrpEconomico ) // Busca os clientes relacionados ao grupo econômico informado

//nSaldo 		:= BuscaSaldo(cGrpEconomico) // Busca o saldo disponível para o grupo econômico informado
//cSaldoDisp	:= Transform(nSaldo, "@E 999,999,999.99")

cCodCli := ArrTokStr(aCliente, ",") // Transformar array de clientes em string para filtro

_cCodCli := cCodCli

DbSelectArea("SF2")

If ! Empty(_cNotaAte)

	_cFiltro  +=  "	AND F2_DOC BETWEEN '" + _cNotaDe + "' AND '" + _cNotaAte + "' " + CRLF 

Endif

If !Empty(_dDataFim)

	_cFiltro  +=  "	AND F2_EMISSAO BETWEEN '" + DtoS(_dDataIni) + "' AND   '"+DtoS(_dDataFim)+"' " + CRLF 

Endif

Do Case // { " " , "NF Não Enviada" , "NF Enviada" , "NF Na fila de Envio" }

	Case cStats == "NF Não Enviada"

		_cFiltro  +=  "	AND F2_XFLOORP = ' ' " + CRLF // Não enviada

	Case cStats == "NF Enviada"

		_cFiltro  +=  "	AND F2_XFLOORP = 'X' " + CRLF // Enviada
	
	Case cStats == "NF Na fila de Envio"

		_cFiltro  +=  "	AND F2_XFLOORP = 'S' " + CRLF // Na fila

EndCase

If !Empty(_cCodCli)

	_cFiltro  +=  "	AND F2_CLIENTE IN (" + _cCodCli + ") " + CRLF

EndIf

If !Empty(_cFiltro)

	_oMark:SetFilterDefault("@"+_cFiltro)
    _oMark:Refresh(.F.)

Endif	

Return

/*/{Protheus.doc} ValidCli
	Efetua a validação do código do cliente informado no parâmetro
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ValidCli( _cCod , _cCnpj )

Local _lRet 	:= .T.
Local _cChave	:= ""

If ValType(_cCod) == "C" .And. !Empty(_cCod)

	SA1->(DbSetOrder(1))
	_cChave := XFilial("SA1")+_cCod //+_cLoja		

ElseIf ValType(_cCnpj) == "C"  .And. !Empty(_cCnpj)

	SA1->(DbSetOrder(3))
	_cChave := XFilial("SA1")+_cCnpj		

Endif

If !Empty(_cChave)

	_lRet := SA1->(DbSeek(_cChave))

	If !_lRet

		MsgInfo("Cliente Não localizado !", "Atenção")

	Endif 

Endif	

Return _lRet 

/*/{Protheus.doc} EnviaArquivos
	Envia para o Floor Plan os arquivos selecionados (chama da função ZFATF035())
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 27/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function EnviaArquivos( ) 

//Local _cMark    := _oMark:Mark()
Local cAliasEnv	  := GetNextAlias()
Local _lRet 	  := .F.
Local lReenvia	  := .F.
//Local _nRegSelect
//Local aLinha	  := {}
Local aNota		  := {} // Array para armazenar as notas selecionadas para envio ao Floor Plan
Local aLote		  := {} // Array para armazenar o lote de notas selecionadas para envio ao Floor Plan

Begin Sequence

	// ANALISA O LIMITE DE CREDITO DOS CLIENTES SELECIONADOS PARA ENVIO
	If lLimite // F= Limite não atingido, T= Limite atingido

		MsgAlert("Limite de Crédito atingido, arquivos não serão enviados!", "Atenção")
		Break

	EndIf

    //Define o nome do alias temporário
	BeginSql Alias cAliasEnv  
        %NoParser%
       	SELECT SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_XMARKFP	= %Exp:cMark%
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If (cAliasEnv)->(Eof()) .Or. (cAliasEnv)->NREGSF2 == 0

		Break

    Endif

	(cAliasEnv)->(DbGotop())

	While (cAliasEnv)->(!Eof())

		SF2->(DbGoto((cAliasEnv)->NREGSF2))

		If SF2->F2_XFLOORP	== 'X' // Verifica se a nota já foi enviada para o Floor Plan, caso tenha sido enviada, não soma o valor da nota para o total selecionado

			lReenvia := .T.

		EndIf

		(cAliasEnv)->(DbSkip()) 

    EndDo

	If lReenvia

		If !MsgYesNo("Atenção, existem notas selecionadas que já foram enviadas para o Floor Plan, deseja enviar novamente?", "Atenção")
					
			MsgInfo("Envio de arquivos cancelado!", "Atenção")
			_lRet := .F.
			Break

		EndIf
	
	EndIf

	//(cAliasEnv)->(DbGotop())
	//Count To _nRegSelect	
	(cAliasEnv)->(DbGotop())

	// JOGA NUM ARRAY OS CLIENTES E SEUS RESPECTIVOS SOMATORIOS DE VALOR DAS NOTAS PARA ANALISE DE LIMITE DE CREDITO
    While (cAliasEnv)->(!Eof())

		SF2->(DbGoto((cAliasEnv)->NREGSF2))

		aNota	:= {}

        If SF2->F2_XMARKFP == cMark

			//_oSay:SetText("Processando nota fiscal: "+SF2->F2_DOC)
			//ProcessMessage()

			// ADICIONA AS INFORMAÇÕES DAS NOTAS SELECIONADAS EM UM ARRAY PARA ENVIAR PARA A FUNCAO DE ENVIO DOS ARQUIVOS PARA O FLOOR PLAN | ZFATF035
			aAdd( aNota , { "DOCUMENTO"	, SF2->F2_DOC   	} ) // [n][1][1]
            aAdd( aNota , { "SERIE"		, SF2->F2_SERIE		} ) // [n][1][2]
			aAdd( aNota , { "CLIENTE"	, SF2->F2_CLIENTE	} ) // [n][1][3]
			aAdd( aNota , { "LOJA"		, SF2->F2_LOJA		} ) // [n][1][4]
			aAdd( aNota , { "EMISSAO"	, SF2->F2_EMISSAO	} ) // [n][1][5]
			aAdd( aNota , { "VALOR"		, SF2->F2_VALBRUT	} ) // [n][1][6]
			aAdd( aNota , { "CHAVE"		, SF2->F2_CHVNFE	} ) // [n][1][7]

			AAdd( aLote , aNota ) // Junta as notas em um unico lote

        Endif 

		(cAliasEnv)->(DbSkip()) 

    EndDo

    // CHAMA A FUNÇÃO DE ENVIO DOS ARQUIVOS PARA O FLOOR PLAN, PASSANDO O ARRAY DE NOTAS SELECIONADAS
	_lRet := U_ZFATF035(aLote) // Função que gera e envia

	If _lRet

		(cAliasEnv)->(DbGotop())

		// Atualiza campo de integração e saldo do Limite de Crédito
		While (cAliasEnv)->(!Eof())

			SF2->(DbGoto((cAliasEnv)->NREGSF2))

			If Empty(SF2->F2_XFLOORP) // Verifica se a nota já foi enviada/aprovada/recusada para o Floor Plan, caso tenha sido, não soma o valor da nota para o total selecionado

				If RecLock( "SF2", .F. )
	
					SF2->F2_XFLOORP := 'X' // Marca a nota como enviada para o Floor Plan
					//SF2->F2_XMARKFP := ' ' // Limpa o cMark para abrir o lote novo zerado

					SF2->(MsUnLock())

				EndIf

				AtualizaSaldo( SF2->F2_CLIENTE , SF2->F2_LOJA , SF2->F2_VALBRUT )	// Atualiza o saldo disponível para o cliente após o envio das notas selecionadas

			EndIf

			(cAliasEnv)->(DbSkip()) 

    	EndDo

		MsgInfo("Lote " + cLote + " gerado e enviado com sucesso!" ,"Atenção")

		cMark := "" // Limpa o cMark para abrir o lote novo zerado

	Else
				
		MsgAlert("Erro ao criar arquivo do Lote " + cLote + " !" ,"Atenção")

	EndIf

	If Select(cAliasEnv) <> 0

		(cAliasEnv)->(DbCloseArea())
		Ferase(cAliasEnv+GetDBExtension())

	Endif  

End Sequence 

//_oMark:Refresh(.F.)

Return _lRet

/*/{Protheus.doc} AtualizaTotal
	Atualiza o "Total Selecionado" conforme o usuário marcar ou desmarca as notas para envio
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtualizaTotal( /*nTotalSel*/ )

//Local _cMark	:= _oMark:Mark()
Local nSoma 	:= 0
Local cAliasAtu	:= GetNextAlias()
Local cWhere	:= ""

cWhere += "AND SF2.F2_CLIENTE IN ( " + cCodCli + " ) "
cWhere += "AND SF2.F2_COND IN ( " + cCondPgto + " ) "
cWhere := "%"+cWhere+"%"

Begin Sequence
 
    //Define o nome do alias temporário
	BeginSql Alias cAliasAtu  
        %NoParser%
       	SELECT SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_XMARKFP	= %Exp:cMark%
			AND SF2.F2_XFLOORP 	<> 'X' // Não soma o valor das notas que já foram enviadas para o Floor Plan
			%Exp:cWhere%
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If (cAliasAtu)->(Eof()) .Or. (cAliasAtu)->NREGSF2 == 0

		Break

    Endif

	(cAliasAtu)->(DbGotop())

	While (cAliasAtu)->(!Eof())

		SF2->(DbGoto((cAliasAtu)->NREGSF2))

	    If SF2->F2_XMARKFP == cMark
	        nSoma += SF2->F2_VALBRUT
	    EndIf

	    (cAliasAtu)->(DbSkip()) 
	EndDo

	If nSoma > nSaldo

		MsgAlert("Atenção, o total selecionado (R$"+Transform(nSoma, "@E 999,999,999.99")+") para envio é maior que o saldo disponível ("+Transform(nSaldo, "@E 999,999,999.99")+") para o cliente!", "Atenção")
		lLimite := .T. // Seta a variável de controle de limite como verdadeira para indicar que o limite foi atingido
		
	Else

		lLimite := .F. // Seta a variável de controle de limite como falsa para indicar que o limite não foi atingido

	EndIf

End Sequence 

nTotalSel := Transform(nSoma, "@E 999,999,999.99")

_oMark:Refresh()

If Select(cAliasAtu) <> 0

	(cAliasAtu)->(DbCloseArea())
	Ferase(cAliasAtu+GetDBExtension())

Endif  

Return

/*/{Protheus.doc} BuscaClientes
	Busca os códigos dos clientes relacionados ao grupo econômico informado
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BuscaClientes( cCodCli )

Local cAliasSA1		:= GetNextAlias()
Local cWhere		:= ""
Local aCliente 		:= {}
Local cGrpEconomico	:= cCodCli

Begin Sequence

	cWhere += " AND SA1.A1_CGC LIKE '" + cGrpEconomico + "%' " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasSA1  
		SELECT 
			SA1.A1_COD	AS CODSA1
			/*,SA1.A1_LOJA AS LOJASA1*/
		FROM %Table:SA1% SA1
		WHERE SA1.%notDel%
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			%Exp:cWhere%
		GROUP BY(SA1.A1_COD)	
	EndSQL

	If (cAliasSA1)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	While (cAliasSA1)->(!Eof())

		aadd(aCliente, "'" + (cAliasSA1)->CODSA1 + "'" ) // Preenche o array de Clientes com os códigos encontrados

		(cAliasSA1)->(DbSkip()) 

	EndDo

End Sequence

If Select(cAliasSA1) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasSA1)->(DbCloseArea())
	Ferase(cAliasSA1+GetDBExtension())

Endif 

Return aCliente

/*/{Protheus.doc} BuscaSaldo
	Busca o saldo disponível para o grupo econômico informado
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 31/03/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BuscaSaldo(cCodCli)

Local cAliasZB0		:= GetNextAlias()
Local cWhere		:= ""
Local cGrpEconomico	:= cCodCli

Begin Sequence

	cWhere := "" // Resetar variável de filtro para buscar o saldo do cliente
	cWhere += " AND ZB0.ZB0_GRPMON = '" + cGrpEconomico + "' " // FILTRO POR CODIGO DE CLIENTE | TALVEZ ALTERAR PELO CNPJ
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasZB0  
		SELECT 
			ZB0.ZB0_NOMCLI	AS NOMCLIZB0,
			ZB0.ZB0_SALDO	AS SALDOZB0
		FROM %Table:ZB0% ZB0
		WHERE ZB0.%notDel%
			AND ZB0.ZB0_FILIAL 	= %xFilial:ZB0%
			%Exp:cWhere%
	EndSQL

	If (cAliasZB0)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	nSaldo 	 := (cAliasZB0)->SALDOZB0  // Preenche a variável de saldo disponível para o cliente
	cNomeCli := (cAliasZB0)->NOMCLIZB0 // Preenche a variável de nome do cliente para exibir no monitor

End Sequence

If Select(cAliasZB0) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasZB0)->(DbCloseArea())
	Ferase(cAliasZB0+GetDBExtension())

Endif 

Return nSaldo

/*/{Protheus.doc} AtualizaSaldo
	Atualiza o saldo disponível na ZB0 para o cliente após o envio das notas selecionadas
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 01/04/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function AtualizaSaldo( cCliente , cLoja , nValor )

Local cAliasZB0		:= GetNextAlias()
Local cWhere		:= ""
Local cGrpEco		:= ""
Local cAliasSA1		:= GetNextAlias()

Begin Sequence

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasSA1  
		SELECT 
			SA1.A1_CGC	AS CGCSA1
		FROM %Table:SA1% SA1
		WHERE SA1.%notDel%
			AND SA1.A1_FILIAL 	= %xFilial:SA1%
			AND SA1.A1_COD		= %Exp:cCliente%
			AND SA1.A1_LOJA 	= %Exp:cLoja%	
	EndSQL

	If (cAliasSA1)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	cGrpEco := SubStr((cAliasSA1)->CGCSA1,1,8)

	If Select(cAliasSA1) <> 0 // Fecha o alias utilizado para buscar os clientes

		(cAliasSA1)->(DbCloseArea())
		Ferase(cAliasSA1+GetDBExtension())

	Endif 

	cWhere := "" // Resetar variável de filtro para buscar o saldo do cliente
	cWhere += " AND ZB0.ZB0_GRPMON = '" + cGrpEco + "' "
	cWhere := "%"+cWhere+"%"

	// Vai buscar na SA1 os códigos dos clientes, de acordo com o Grupo Econômico informado
	BeginSql Alias cAliasZB0  
		SELECT 
			ZB0.R_E_C_N_O_    AS  NREGZB0
		FROM %Table:ZB0% ZB0
		WHERE ZB0.%notDel%
			AND ZB0.ZB0_FILIAL 	= %xFilial:ZB0%
			%Exp:cWhere%
		GROUP BY(ZB0.R_E_C_N_O_)
	EndSQL

	If (cAliasZB0)->(Eof()) // Caso não encontre clientes

		Break

	Endif

	// Atualiza o saldo na tabela ZB0
	(cAliasZB0)->(DbGoTop())

	ZB0->(DbGoto((cAliasZB0)->NREGZB0)) // Busca o registro do grupo econômico na tabela ZB0

	nSaldo := ZB0->ZB0_SALDO - nValor // Atualiza a variável de saldo disponível para o cliente subtraindo o valor das notas enviadas

	If RecLock("ZB0",.F.)

		ZB0->ZB0_SALDO := nSaldo // Atualiza o campo de saldo com o novo valor
			
		ZB0->(MsUnLock())

	EndIf

End Sequence

//_oMark:Refresh(.F.)

If Select(cAliasZB0) <> 0 // Fecha o alias utilizado para buscar os clientes

	(cAliasZB0)->(DbCloseArea())
	Ferase(cAliasZB0+GetDBExtension())

Endif 

Return 

/*/{Protheus.doc} BuscaLote
    Gera o número do lote, que é um sequencial diário
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 06/04/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function BuscaLote()

Local cAliasZB1	    := GetNextAlias()
Local dDataAtual    := Date()
Local cBuscaLote    := ""
//Local aLinha        := {}

BeginSql Alias cAliasZB1 
	SELECT 
	    MAX(ZB1.ZB1_LOTE)    AS  LOTEZB1
	FROM %Table:ZB1% ZB1
	WHERE ZB1.%notDel%
		AND ZB1.ZB1_FILIAL 	= %xFilial:ZB1%
        AND ZB1.ZB1_DTLOTE 	= %Exp:dDataAtual%
EndSQL

If (cAliasZB1)->(Eof()) // Caso não encontre registros para o dia atual

	cBuscaLote := "00000"

Else

	cBuscaLote := (cAliasZB1)->LOTEZB1

Endif

cBuscaLote := PadL( cValToChar( val( cBuscaLote ) + 1 ) , 5 , "0" ) // Incrementa o número do lote em 1 para gerar o próximo lote

Return cBuscaLote

/*/{Protheus.doc} PlanFin
	Planilha Financeira (Totalizador do Lote)
	@type  Static Function
	@author user
	@since 11/08/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
			Grupo Economico	| Total			
			00000000		| 000000000000,00

			Total Lote: R$ 000000000000,00
	@see (links_or_references)
/*/
Static Function PlanFin()

Local oTelaPlanFin	 := Nil
Local oBrwPlanFin	 := FWMBrowse():New()
Local oDlg 			 := Nil
Local oTablePlanFin	 := Nil
Local oColumnPlanFin := Nil

Local aAdvSize		:= {}
Local aInfoAdvSize	:= {}
Local aObjCoords	:= {}
Local aObjSize		:= {}
Local aBrowPlanFin	:= {}
Local aStruPlanFin	:= {}
Local aCmpsPlanFin	:= {}

Local cIdCabPlanFin	 := ""
Local cIdGridPlanFin := ""
Local cQryTmpPlanFin := ""
Local cAliasPlanFin  := ""
Local cAliasTotPL	 := GetNextAlias()

Local oPUPPlanFin := Nil
Local oPDnPlanFin := Nil

Local nLinha 	:= 0
Local nCol   	:= 0
Local nPos		:= 0
Local nSoma		:= 0
Local nTotal	:= 0

Begin Sequence

	//Monta tela
	aAdvSize		:= MsAdvSize( )
	aInfoAdvSize	:= { aAdvSize[1] , aAdvSize[2] , aAdvSize[3] , aAdvSize[4] , 5 , 15 }
	aAdd( aObjCoords , { 000 , 000 , .T. , .T. } )
	aObjSize		:= MsObjSize( aInfoAdvSize , aObjCoords )
		
	Define MsDialog oDlg From aAdvSize[7],0 to aAdvSize[6],aAdvSize[5] Title "Planilha Financeira de Notas Fiscais a Transmitir" Pixel  

	// Cria o conteiner onde serao colocados os paineis
	oTelaPlanFin	:= FWFormContainer():New( oDlg )
	cIdCabPlanFin	:= oTelaPlanFin:CreateHorizontalBox( 15 )
	cIdGridPlanFin	:= oTelaPlanFin:CreateHorizontalBox( 70 )

	oTelaPlanFin:Activate( oDlg, .F. )

	//Cria os paineis onde serao colocados os browses
	oPUPPlanFin	:= oTelaPlanFin:GeTPanel( cIdCabPlanFin )
	oPDnPlanFin	:= oTelaPlanFin:GeTPanel( cIdGridPlanFin )

	nLinha := aObjSize[1,1] * 0.2
	nCol   := aObjSize[1,2] + 10  

	/*TOTAL*/

    //Define o nome do alias temporário
	BeginSql Alias cAliasTotPL  
       	SELECT 
			SF2.R_E_C_N_O_    AS  NREGSF2
		FROM %Table:SF2% SF2
		WHERE SF2.%notDel%
			AND SF2.F2_FILIAL 	= %xFilial:SF2%
            AND SF2.F2_XMARKFP	= %Exp:cMark%
		GROUP BY(SF2.R_E_C_N_O_)	
    EndSQL

    If !(cAliasTotPL)->(Eof()) .Or. !(cAliasTotPL)->NREGSF2 == 0

		//FWAlertWarning("Não existem Notas Fiscais neste Lote","ZFATF039")
		//oDlg:End()
		//Break

		(cAliasTotPL)->(DbGotop())

		While (cAliasTotPL)->(!Eof())

			SF2->(DbGoto((cAliasTotPL)->NREGSF2))

	    	If SF2->F2_XMARKFP == cMark
	        	nSoma += SF2->F2_VALBRUT
	    	EndIf

	    (cAliasTotPL)->(DbSkip()) 

		EndDo

		nTotal := Transform(nSoma, "@E 999,999,999.99")

    Endif
	/*TOTAL*/

	If Empty(nTotal)

		nTotal := "0,00"

	EndIf

	// Cabecalho do Browse
	@ nLinha	, nCol+1 	SAY OemToAnsi("Valor Total Lote") SIZE 220, 012 OF oPUPPlanFin PIXEL
	@ nLinha+6	, nCol+1 	SAY nTotal 					  	  SIZE 150, 012 OF oPUPPlanFin PIXEL

	//Preparar visualização de colunas   
    aCmpsPlanFin := {}

	// Campos utilizados na consulta e no Browse
	//			        { Alias , Campo        , Tipo					 , Titulo            , Tamanho	               , Decimal		          Pict                 , Browse }
    Aadd( aCmpsPlanFin, { ""    , "ZB0_GRPMON" , TamSX3("ZB0_GRPMON")[3] , "Grupo Economico" , TamSX3("ZB0_GRPMON")[1] , TamSX3("ZB0_GRPMON")[2] , "@!" 			   , .T.    } )	// [01] Cod Produto
	Aadd( aCmpsPlanFin, { ""    , "ZB0_NOMCLI" , TamSX3("ZB0_NOMCLI")[3] , "Nome do Cliente" , TamSX3("ZB0_NOMCLI")[1] , TamSX3("ZB0_NOMCLI")[2] ,      			   , .T.    } )	// [02] Quantidade Saida
    Aadd( aCmpsPlanFin, { ""    , "F2_VALBRUT" , TamSX3("F2_VALBRUT")[3] , "Valor Bruto"     , TamSX3("F2_VALBRUT")[1] , TamSX3("F2_VALBRUT")[2] , "@E 999,999,999.99" , .T.    } )	// [09] Valor Bruto

	aBrowPlanFin := {}	// Apresenta no Browse
    aStruPlanFin := {}	// Estrutura do Banco

    For nPos := 1 To Len(aCmpsPlanFin)

		If aCmpsPlanFin[nPos,Len(aCmpsPlanFin[nPos])]	//Valida se a coluna ira para o Browse

            Aadd( aBrowPlanFin , {	aCmpsPlanFin[nPos,4],;	//titulo
                            		aCmpsPlanFin[nPos,2],;	//campo
                            		aCmpsPlanFin[nPos,3],;	//tipo
                            		aCmpsPlanFin[nPos,5],;	//tamanho    
                            		aCmpsPlanFin[nPos,6],;	//decimal
                            		aCmpsPlanFin[nPos,7],;	//pict
                            		"";						//Combo
                        		})

        Endif

        Aadd(aStruPlanFin, { aCmpsPlanFin[nPos,02], aCmpsPlanFin[nPos,03], aCmpsPlanFin[nPos,05], aCmpsPlanFin[nPos,06] })

    Next

	oTablePlanFin := FWTemporaryTable():New()
    oTablePlanFin:SetFields(aStruPlanFin)
    oTablePlanFin:Create()
    cAliasPlanFin := oTablePlanFin:GetAlias()
	oBrwPlanFin:SetAlias(cAliasPlanFin)
    cTable := oTablePlanFin:GetRealName()

	// Carrega campos da tabela temporaria
    cQryTmpPlanFin := "INSERT INTO " + cTable + "	"                       + (Chr(13)+Chr(10))
    cQryTmpPlanFin += "("
    For nPos := 01 To Len(aStruPlanFin)
        cQryTmpPlanFin += aStruPlanFin[nPos,1]
		If nPos < Len(aStruPlanFin)
			cQryTmpPlanFin += ", "
		EndIf
    NEXT nPos
    cQryTmpPlanFin += ") "                                                  + CRLF
    cQryTmpPlanFin += "SELECT "                                             + CRLF
    cQryTmpPlanFin += "    SUBSTR(SA1.A1_CGC, 1, 8) AS A1_CGC, "      		+ CRLF
    cQryTmpPlanFin += "    ZB0.ZB0_NOMCLI, "      							+ CRLF
    cQryTmpPlanFin += "    SUM(SF2.F2_VALBRUT) "      						+ CRLF
    cQryTmpPlanFin += "FROM " + RetSqlName('SF2') + " SF2 "      			+ CRLF
    cQryTmpPlanFin += "LEFT JOIN " + RetSqlName('SA1') + " SA1 "      		+ CRLF
    cQryTmpPlanFin += "    ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "  + CRLF
    cQryTmpPlanFin += "    AND SA1.A1_COD = SF2.F2_CLIENTE "      			+ CRLF
    cQryTmpPlanFin += "    AND SA1.A1_LOJA = SF2.F2_LOJA "      			+ CRLF
    cQryTmpPlanFin += "    AND SA1.D_E_L_E_T_ = ' ' "      					+ CRLF
    cQryTmpPlanFin += "LEFT JOIN " + RetSqlName('ZB0') + " ZB0 "      		+ CRLF
    cQryTmpPlanFin += "    ON ZB0.ZB0_FILIAL = '" + FwXFilial("ZB0") + "' "	+ CRLF
    cQryTmpPlanFin += "    AND ZB0.ZB0_GRPMON = SUBSTR(SA1.A1_CGC, 1, 8) "	+ CRLF
    cQryTmpPlanFin += "    AND ZB0.D_E_L_E_T_ = ' ' "                       + CRLF
    cQryTmpPlanFin += "WHERE SF2.F2_FILIAL = '" + FwXFilial("SF2") + "' "   + CRLF
    cQryTmpPlanFin += "    AND SF2.F2_XMARKFP = '" + cMark + "' "     		+ CRLF // campo do markbrowse
    cQryTmpPlanFin += "    AND SF2.D_E_L_E_T_ = ' ' "                       + CRLF
    cQryTmpPlanFin += "GROUP BY SUBSTR(SA1.A1_CGC, 1, 8) , ZB0.ZB0_NOMCLI"	+ CRLF

    nStatus := TCSqlExec(cQryTmpPlanFin)

    If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

	//monta browse (painel Down)
	oBrwPlanFin:SetAlias( cAliasPlanFin )
	oBrwPlanFin:SetDescription("Planilha Financeira do Lote: " + cLote )

	oBrwPlanFin:SetOwner(oPDnPlanFin) //Indica o container onde sera criado o browse

	// Cria as colunas do browse conforme estrutura definida em aBrowPlanFin
	For nPos := 1 To Len(aBrowPlanFin)

		_xValor := aBrowPlanFin[nPos,2]                    // Nome do campo
		oColumnPlanFin := FWBrwColumn():New()
		oColumnPlanFin:SetData(&("{ ||" + _xValor + " }")) // Associa campo ao browse
		oColumnPlanFin:SetTitle(aBrowPlanFin[nPos,1])				// Titulo da coluna
		oColumnPlanFin:SetSize(aBrowPlanFin[nPos,4])				// Tamanho
		oColumnPlanFin:SetDecimal(aBrowPlanFin[nPos,5])			// Casas decimais
		oColumnPlanFin:SetPicture(aBrowPlanFin[nPos,6])			// Mascara
		oColumnPlanFin:SetEdit(.F.)						// Permite edicao (se Necessario)
		oColumnPlanFin:nAlign := 0                         // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
		oBrwPlanFin:SetColumns({oColumnPlanFin})

	Next

	// Configuracoes adicionais do browse
	oBrwPlanFin:DisableDetails()
	oBrwPlanFin:SetAmbiente(.F.)
	oBrwPlanFin:SetWalkThru(.F.)
	oBrwPlanFin:ForceQuitButton()  

	oBrwPlanFin:AddButton( "Fechar" , { || oDlg:End() } , , 2 , , .F. )

	oBrwPlanFin:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
	oBrwPlanFin:Activate() 		// Exibe o browse

	ACTIVATE MsDialog oDlg CENTERED

End Sequence

Return Nil
