#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#include "totvs.ch"

Static oBrowse 		:= FWMBrowse():New()
Static oZPEC08Peca  := DMS_Peca():New()

/*/{Protheus.doc} ZPECF043
Rotina para o calculo da Sugestao de Compras
@type  Function
@author Victor Gisoldi Matos
@since 13/12/2024
@version version
@param param_name, param_type, param_descr
@return return_var, return_type, return_description
@example
@see (links_or_references)
/*/
User Function ZPECF043()

Local nPos
Local cTitulo		:= "Sugestao de Compras"
Local oColumn
Local _oSay

Static aBrow 	 	:= {} // Estrutura das colunas do browse
Static _aParam	 	:= {} // parametros informados pelo usuario
Static cAliasSai	:= "" // Alias da tabela temporaria de resultados
Static _cData 		:= "" // Data de referencia

Begin Sequence

	// Executa tela de parametros e processamento principal
	If !ProcSuge( )

		Break // Sai do processamento caso usuario cancele ou haja erro

	Else

		// Seleciona a Area de trabalho da tabela temporaria
		DbSelectArea(cAliasSai)

		// Configuracoes do browse principal
		oBrowse:SetAlias(cAliasSai)
		oBrowse:SetDescription(cTitulo)

		// Cria as colunas do browse conforme estrutura definida em aBrow
		For nPos := 1 To Len(aBrow)

			_xValor := aBrow[nPos,2] // Nome do campo
			oColumn := FWBrwColumn():New()
			oColumn:SetData(&("{ ||" + _xValor + " }")) // Associa campo ao browse
			oColumn:SetTitle(aBrow[nPos,1])				// Titulo da coluna
			oColumn:SetSize(aBrow[nPos,4])				// Tamanho
			oColumn:SetDecimal(aBrow[nPos,5])			// Casas decimais
			oColumn:SetPicture(aBrow[nPos,6])			// Mascara
			oColumn:SetEdit(.F.)						// Permite edicao (se Necessario)
			oColumn:nAlign := 0 // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
			oBrowse:SetColumns({oColumn})

		Next

		// Configuracoes adicionais do browse
		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    

		// Botao para processar o calculo da Sugestao de compras
		//oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Calculando Sugestao de Compras", "Aguarde..."	)  },,,, .F., 2 )
		// Botao para historico de vendas
		oBrowse:AddButton("Pedidos de Compras"  	, { || FwMsgRun(,{ | _oSay | ProcCom( @_oSay) } , "Localizando Pedidos de Compra", "Aguarde..."	)  },,,, .F., 2 )
		//oBrowse:AddButton("Painel Consulta Pecas", { || U_ZPECF030() }, , , , .F., 2 ) // Caso queiram colocar um Botao para o Painel Consulta Pecas
		oBrowse:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
		// Botao para produtos similares
		//oBrowse:AddButton("Similares"  	, { || FWMsgRun(,{ | _oSay | ZPECF30ITS() 		}, "Itens Relacionados"	, "Localizando"				) },,,, .F., 2 )
		// Botao para salvar sugestão
		oBrowse:AddButton("Submeter Sugestão"  	, { || FWMsgRun(,{ | _oSay | ProcSubmSug(cAliasSai) 	}, "Submetendo Sugestão"	, "Aguarde..."				) },,,, .F., 2 )

		oBrowse:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		oBrowse:Activate() 		// Exibe o browse
		
	EndIf

End Sequence

Return

/*/{Protheus.doc} ProcSuge
    Realiza os calculos de Sugestao de Compras, conforme parametros informados
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 18/12/2024
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function ProcSuge( _oSay )

Local _aSays		:= {} // Mensagens exibidas na tela de parametros
Local _aButtons		:= {} // Botoes da tela de parametros
Local _cTitle  	    := OemToAnsi("Sugestao de Compras")   
Local _cCodProdDe	:= Space(TamSx3("B1_COD")[1]) 
Local _cCodProdAte	:= Space(TamSx3("B1_COD")[1]) 
Local _cMarca	    := Space(TamSx3("BM_CODMAR")[1])
Local _cGrupo		:= Space(TamSx3("BM_GRUPO")[1])
Local nDDCober		:= 000
Local nTTimeM		:= 000
Local nTTimeA		:= 000
Local _cMeses		:= ""
Local _cChave		:= ""
Local cCombo		:= ""
Local cCombo2		:= ""
Local _nRet			:= 0
Local _nPos			:= 1
//Local _dDia			:= ctod(Space(8)) // GAP517
Local _lRet			:= .T.
Local aOrdem		:= {'Em Pedido de Compras','Em Pedido de Venda','Sugestao de Compra Maritimo','Sugestao de Compra Aereo'} // Ordenacao da tabela
Local nCampMes  	:= 0
Local dStart     	:= Date()
Local dEnd       	:= 0

Static _aRet		:= {} // parametros retornados pelo FormBatch

Begin Sequence

	For nCampMes := 1 To 12
		dEnd   := dStart - 30
		// Ajusta o inicio da proxima janela (1 dia antes do inicio da atual)
    	dStart := dEnd - 1
    Next nCampMes

	//Garantir que o processamento seja unico
	_cChave	:= AllTrim(FWCodEmp())+"ZPECF043"

	If !LockByName(_cChave,.T.,.T.)  

		//tentar locar por 10 segundos caso nao consiga nao prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 3000 ) // Para o processamento por 3 segundos

			If LockByName("_cChave",.T.,.T.)

				_lRet := .T.

			EndIf

		Next	

		If !_lRet

			MSGINFO("Ja existe um processamento em execucao rotina ZPECF043, aguarde!", "[ZPECF043] - Atencao" )
			Break

		EndIf

	EndIf

	// Monta array de parametros para tela
	_aParam	 := {}
	//				{ Tipo , Descricao							  , Inicializador , Picture			 , Mascara , consulta F3 , Validacao , Tamanho , Obrigatorio }
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Produto De")			  , _cCodProdDe	  , "@!"			 , ".T."   , "SB1"	     , ".T."	 , 100	   , .F.	     } ) // [01]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Produto Ate")			  , _cCodProdAte  , "@!"			 , ".T."   , "SB1"	     , ".T."	 , 100	   , .F.	     } ) // [02]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Marca")					  , _cMarca		  , "@!"			 , ".T."   , "VE1"	     , ".T."	 , 100	   , .F.	     } ) // [03]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Grupo")					  , _cGrupo		  , "@!"			 , ".T."   , "SBM"	     , ".T."	 , 100	   , .F.	     } ) // [04]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Dias de Cobertura")		  , nDDCober	  , "@E 999"		 , ".T."   ,	         , ".T."	 , 020	   , .T.	     } ) // [05]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Transit Time Maritimo")	  , nTTimeM		  , "@E 999"		 , ".T."   ,	         , ".T."	 , 020	   , .T.	     } ) // [06]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Transit Time Aereo")	  , nTTimeA		  , "@E 999"		 , ".T."   ,	         , ".T."	 , 020	   , .T.	     } ) // [07]
	aAdd( _aParam ,	{ 1	   , OemToAnsi("Retroagir Ate o dia")	  , DtoC(dEnd)	  , ""				 , ".T."   ,	         , ".F."	 , 050	   , .T.	     } ) // [08]
	aAdd( _aParam ,	{ 2	   , OemToAnsi("Media por DIAS ou MESES") , cCombo		  , {"DIAS","MESES"} , 090	   , ".T."	     , .T.					             } ) // [09]
	aAdd( _aParam ,	{ 2	   , OemToAnsi("Ordena por")			  , cCombo2		  , aOrdem			 , 090	   , ".T."	     , .T.					             } ) // [10]

	// Monta Tela principal
	aAdd( _aSays , OemToAnsi("Este Programa tem como objetivo o Cacular a Sugestao de Compras,"	)	) 
	aAdd( _aSays , OemToAnsi("conforme definicao dos parametros."								)	) 

	aAdd( _aButtons , { 1 , .T. , {|o| FechaBatch(),_nRet:=1										} } ) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd( _aButtons , { 2 , .T. , {|o| FechaBatch()													} } ) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd( _aButtons , { 5 , .T. , {|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZPECF043",.T.,.F.)	} } ) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.

	// Exibe tela de parametros
	FormBatch( _cTitle, _aSays, _aButtons )

	If _nRet <> 1

		_lRet := .F.
		Break

	Endif

	If Len(_aRet) == 0 // Caso nao tenha sido selecionado nenhum parametro (Necessario ao menos abrir a lista dos parametros e confirmar)

		Help( , ,OemToAnsi("Atencao"),,OemToAnsi("Necessario informar os parametros"),4,1) 
		_lRet := .F.  
		Break 

	Endif

	_cCodProdDe		:= _aRet[01]
	_cCodProdAte	:= _aRet[02]
	_cMarca			:= _aRet[03]
	_cGrupo			:= _aRet[04]
	_cMeses			:= DToS(CToD(_aRet[08])) //DtoS(_aRet[8]) //

	SB1->(DbSetOrder(1))
	
	If !Empty(_cCodProdDe) .And. !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdDe))

		Help( , ,OemToAnsi("Atencao"),,OemToAnsi("Codigo Produto "+AllTrim(_cCodProdDe)+" nao cadastrado"),4,1) 
		_lRet := .F.  
		Break 

	Endif

	If !Empty(_cCodProdAte) .And. AllTrim(_cCodProdAte) <> Replicate("Z",Len(AllTrim(_cCodProdAte))) 

		If !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdAte))

			Help( , ,OemToAnsi("Atencao"),,OemToAnsi("Codigo Produto "+AllTrim(_cCodProdAte)+" nao cadastrado"),4,1) 
			_lRet := .F.  
			Break 

		Endif

	Endif

	VE1->(DbSetOrder(1))
	
	If !Empty(_cMarca) .And. !VE1->(DbSeek(FwXFilial("VE1")+_cMarca))

		Help( , ,OemToAnsi("Atencao"),,OemToAnsi("Codigo Marca "+AllTrim(_cMarca)+" nao cadastrada"),4,1)
		_lRet := .F.   
		Break 

	Endif 

	If Empty(_cMeses)

		MSGINFO("Necessario informar a data de referencia", "Atencao")
		_lRet := .F.
		Break

	Endif

	// Executa processamento principal em tela de aguarde
	FwMsgRun(,{ |_oSay| BusDad(_aRet, @_oSay ) }, "Processando a Sugestao de Compras", "Aguarde...")  

End Sequence

If !Empty(_cChave)

	UnLockByName(_cChave,.T.,.T.) //Desbloquear processamento

Endif

Return _lRet

/*/{Protheus.doc} BusDad
	Busca dados do Processamento
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 13/12/2024
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function BusDad( _aRet , _oSay )

Local _oTable
Local nPos			:= 0
Local aStru			:= {}
Local aCampos		:= {}
Local cQrySug		:= ""
Local cTable		:= ""
Local _cCodProdDe	:= ""
Local _cCodProdAte	:= ""
Local _cMarca		:= ""
Local _cGrupo		:= ""
Local cCobM			:= ""	// Dias de Cobertura + Transit Time (Maritimo)
Local cCobA			:= ""	// Dias de Cobertura + Transit Time (Aereo)
Local cOrdem		:= ""
Local nMeses		:= cValToChar(CalcMeses(CToD(_aRet[8])))	// Calculo dos meses	//calcMeses(_aRet[8])
Local dHoje     	:= Date()
Local nCampMes  	:= 0 // Contador de meses para criar os campos dinamicamente
//Local dMesRef   	:= dHoje
Local cNomeCampo	:= ""
Local cQrySugMes 	:= ""
Local cQrySlct		:= ""
Local cQryJoin		:= ""
Local cQryGroup		:= ""
Local cTpPedidos	:= AllTrim(SuperGetMV("CMV_PEC054",," '010','011','013' "				  ) ) // Não considerar como demanda pedidos do tipo: Baixa interna e simulação
Local cStatus		:= AllTrim(SuperGetMV("CMV_PEC055",," 'C' "								  ) ) // Não considerar como demanda pedidos com status cancelado
Local cCGC 		    := AllTrim(SuperGetMV("CMV_PEC056",," '03471344000410','03471344000177' " ) ) // Não considerar como demanda Motor shop: 03471344000410 | Fabrica: 03471344000177
Local cTpProdutos 	:= AllTrim(SuperGetMV("CMV_PEC057",," 'MC','SV','AI','SF','EM' "		  ) ) // Não considerar esses Tipos de Produto na Sugestao de Compras

Static _nPeriodo		:= 0
Static _cMedidaTempo	:= ""	// {"DIAS","MESES"}

Begin Sequence

	// Atribui os parametros nas respectivas variaveis
	_cCodProdDe		:= AllTrim(_aRet[01])
	_cCodProdAte	:= AllTrim(_aRet[02])
	_cMarca			:= _aRet[03]
	_cGrupo			:= _aRet[04]
	nDDCober		:= _aRet[05]
	nTTimeM			:= _aRet[06]
	nTTimeA			:= _aRet[07]
	_cData			:= DToS(CToD(_aRet[08])) //DtoS(_aRet[8]) //
	_cMedidaTempo	:= _aRet[09]
	cOrdem			:= _aRet[10]

	Do Case
		Case cOrdem == "Em Pedido de Compras"
			cOrdem := "PEDCOM"
		Case cOrdem == "Em Pedido de Venda"
			cOrdem := "PEDVEN"
		Case cOrdem == "Sugestao de Compra Maritimo"
			cOrdem := "SUGESMAR"
		Case cOrdem == "Sugestao de Compra Aereo"
			cOrdem := "SUGESAER"
	EndCase

	If _cMedidaTempo == "DIAS"

		_nPeriodo	:= cValToChar(CalcDias(CToD(_aRet[08])))	// Calculo dos dias uteis // CalcDias(_aRet[8])

		// Mantem calculo em dias
    	cCobM := cValToChar(nDDCober + nTTimeM)	// Dias de Cobertura + Transit Time (Maritimo)
    	cCobA := cValToChar(nDDCober + nTTimeA)	// Dias de Cobertura + Transit Time (Aereo)

	Else

		_nPeriodo	:= cValToChar(CalcMeses(CToD(_aRet[08])))	// Calculo dos meses // CalcMeses(_aRet[8])
		
		// Converte dias para meses (aproximacao: 1 mes = 22 dias) // GAP424 - Alterado para 22 dias, considerar dias uteis apenas
    	cCobM := cValToChar((nDDCober + nTTimeM) / 22)	// Dias de Cobertura + Transit Time (Maritimo)
    	cCobA := cValToChar((nDDCober + nTTimeA) / 22)	// Dias de Cobertura + Transit Time (Aereo)

	EndIf

	If !Empty(cAliasSai) .And. Select((cAliasSai)) <> 0

		(cAliasSai)->(DbCloseArea())
		Ferase(cAliasSai+GetDBExtension())

	Endif

    aCampos := {}
	// Campos utilizados na consulta e no Browse
	//			   { Alias	, Campo			, Tipo						, Titulo		 														, Tamanho					, Decimal					, Pict 				   	, Browse	}
    Aadd( aCampos, { "SB1"	, "B1_COD"  	, TamSX3("B1_COD")[3]		, "Produto"	 															, TamSX3("B1_COD")[1]		, TamSX3("B1_COD")[2]		, "@!" 				   	, .T.		})	// [01] Cod Produto
    Aadd( aCampos, { "SB1"	, "B1_DESC"  	, TamSX3("B1_DESC")[3]		, "Descricao" 															, TamSX3("B1_DESC")[1]	  	, TamSX3("B1_DESC")[2]		, "@!" 				   	, .T.		})	// [02] Descri Produto
    Aadd( aCampos, { "SB1"	, "B1_TIPO"  	, TamSX3("B1_TIPO")[3]		, "Tipo"		 														, TamSX3("B1_TIPO")[1]		, TamSX3("B1_TIPO")[2]		, "@!" 				   	, .T.		})	// [03] Tipo Produto
	Aadd( aCampos, { "SB1"	, "B1_GRUPO"	, TamSX3("B1_GRUPO")[3]		, "Grupo"	 															, TamSX3("B1_GRUPO")[1]		, TamSX3("B1_GRUPO")[2]		, "@!" 				   	, .T.		})	// [04] Grupo
	Aadd( aCampos, { "SA2"  , "A2_NOME"		, TamSX3("A2_NOME")[3]		, "Fornecedor"	 														, TamSX3("A2_NOME")[1]	   	, TamSX3("A2_NOME")[2]		, "@!" 				   	, .T.		})	// [05] Fornecedor
	Aadd( aCampos, { "SZO"	, "ZO_MARCA"	, TamSX3("ZO_MARCA")[3]		, "Marca"	 															, TamSX3("ZO_MARCA")[1]		, TamSX3("ZO_MARCA")[2]		,					   	, .T. 		})	// [06] Marca
	Aadd( aCampos, { "SZO"	, "ZO_CURVQTD"	, TamSX3("ZO_CURVQTD")[3]	, "Curva"	 															, TamSX3("ZO_CURVQTD")[1]	, TamSX3("ZO_CURVQTD")[2]	,					   	, .T.		})	// [07] Curva
    Aadd( aCampos, { "SB1"	, "B1_UM"   	, TamSX3("B1_UM")[3]		, "Unidade"	 															, TamSX3("B1_UM")[1]		, TamSX3("B1_UM")[2]		,					   	, .T. 		})	// [08] Unidade de Medida
	Aadd( aCampos, { "SB1"	, "B1_XPRCFOB"	, TamSX3("B1_XPRCFOB")[3]	, "Preco FOB"															, TamSX3("B1_XPRCFOB")[1]	, TamSX3("B1_XPRCFOB")[2]	, "@E 999,999,999.99999", .T. 		})	// [09] Quantidade Atual
	Aadd( aCampos, { ""	 	, "QTD_ATUAL"  	, "N"  						, "Saldo Atual"															, 13	  					, 0							, 						, .T. 		})	// [10] Quantidade Atual
	Aadd( aCampos, { ""		, "SAIDAS"  	, "N"  						, "Saidas no Periodo" /*("+_nPeriodo+" "+Capital(_cMedidaTempo)+")"*/	, 13	  					, 0							, 						, .T. 		})	// [11] Quantidade Saida
	Aadd( aCampos, { ""	 	, "MEDIA"  		, "N"  						, "Media Venda no Periodo ("+_nPeriodo+" "+Capital(_cMedidaTempo)+")"	, 13	  					, 0							, 						, .T. 		})	// [12] Media Diaria
	Aadd( aCampos, { ""	 	, "DMD_MAR"		, "N"  						, "Projecao Estoque (Maritima) no Periodo"								, 13	  					, 0							, 						, .T. 		})	// [13] Demanda Maritimo
	Aadd( aCampos, { ""	 	, "DMD_AERO"	, "N"  						, "Projecao Estoque (Aerea) no Periodo"									, 13	  					, 0							, 						, .T. 		})	// [14] Demanda Aereo
	Aadd( aCampos, { ""	 	, "PEDCOM"		, "N"  						, "Em Pedido de Compras"												, 13	  					, 0							, 						, .T. 		})	// [15] Pedido de Compras
	Aadd( aCampos, { ""	 	, "TRANSP"		, "N"  						, "Compra em Transporte"												, 13						, 0							, 						, .T. 		})	// [16] Compra em Transporte
	Aadd( aCampos, { ""	 	, "PEDVEN"		, "N"  						, "B.O. Pedido de Venda"												, 13	  					, 0							, 						, .T. 		})	// [17] Pedido de Vendas
	Aadd( aCampos, { ""		, "ESTMESES"	, "N"  						, "Dias de Estoque Atual (MOS)"											, 13	  					, 0							,						, .T. 		})	// [18] Meses de estoque com a quantidade atual -> (QTD ATUAL + PEDCOM) / (SAIDA / MESES) = MESES DE ESTOQUE
	Aadd( aCampos, { ""  	, "SUGESMAR"	, "N"  						, "Sugestao de Compra Maritimo"											, 13	  					, 0							,						, .T. 		})	// [19] Sugestao Maritimo
	Aadd( aCampos, { ""		, "VLRSGMAR"	, "N"						, "Valor da Sugestao de Compra Maritimo"								, 13						, 2							, "@E 9,999,999,999.99"	, .T.		})	// [20] soma dos valores - B1_XPRCFOB * SUGESMAR
	Aadd( aCampos, { ""		, "SUGESAER"	, "N"  						, "Sugestao de Compra Aereo"											, 13	  					, 0							,						, .T. 		})	// [21] Sugestao Aereo
	Aadd( aCampos, { ""		, "VLRSGAER"	, "N"						, "Valor da Sugestao de Compra Aereo"									, 13						, 2							, "@E 9,999,999,999.99"	, .T.		})	// [22] Aadd soma dos valores - B1_XPRCFOB * SUGESAER

    dStart := dHoje

    For nCampMes := 1 To 12 // Cria campos de Total de Vendas dinamicamente, para os 12 meses anteriores

        // Janela deslizante de 30 dias: MES01 = dHoje .. dHoje-30, MES02 = dHoje-30 .. dHoje-60, etc.
        // dStart = limite superior (data mais recente), dEnd = limite inferior (data mais antiga)
        // dStart := dHoje - ( nCampMes * 30 )           // ex: nCampMes=0 => hoje
        dEnd   := dStart - 30 //dHoje - ( (nCampMes + 1) * 30 )     // ex: nCampMes=0 => hoje-30

        // Nome do campo sequencial
        cNomeCampo := "MES" + StrZero(nCampMes,2)

		//			  { Alias	, Campo			, Tipo	, Titulo		, Tamanho	, Decimal	, Pict	, Browse	}
        AAdd(aCampos, { ""		, cNomeCampo	, "N"	, cNomeCampo	, 13		, 0			,		, .T.		} ) 

        // WITH para MESxx: soma dos itens novos e similares agrupados pelo produto final
        cQrySugMes += "    " + cNomeCampo + "_NOV AS ( "                                                					+ CRLF 
        cQrySugMes += "            SELECT " 																				+ CRLF
        cQrySugMes += "                VS3.VS3_CODITE               AS VS3_CODITE, "										+ CRLF
        cQrySugMes += "                SUM(NVL(VS3.VS3_QTDITE, 0))  AS VS3_QTDITE "											+ CRLF
        cQrySugMes += "            FROM " + RetSqlName('VS1') + " VS1 " 													+ CRLF
        cQrySugMes += "                INNER JOIN " + RetSqlName('VS3') + " VS3 "											+ CRLF
        cQrySugMes += "                    ON VS3.VS3_FILIAL = VS1.VS1_FILIAL "												+ CRLF
        cQrySugMes += "                    AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "											+ CRLF
        cQrySugMes += "                    AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
        cQrySugMes += "                INNER JOIN " + RetSqlName('SA1') + " SA1 "											+ CRLF
        cQrySugMes += "                    ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "   								+ CRLF
        cQrySugMes += "                    AND SA1.A1_COD = VS1.VS1_CLIFAT "												+ CRLF
        cQrySugMes += "                    AND SA1.A1_LOJA = VS1.VS1_LOJA "													+ CRLF
        cQrySugMes += "                    AND SA1.A1_CGC NOT IN (" + cCGC + ") "											+ CRLF
        cQrySugMes += "                    AND SA1.D_E_L_E_T_ = ' ' "														+ CRLF
        cQrySugMes += "            WHERE VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "										+ CRLF
        cQrySugMes += "                AND VS1.VS1_DATORC BETWEEN '" + DtoS(dEnd) + "' AND '" + DtoS(dStart) + "' "			+ CRLF
        cQrySugMes += "                AND VS1.VS1_XTPPED NOT IN (" + cTpPedidos + ") "										+ CRLF
        cQrySugMes += "                AND VS1.VS1_STATUS NOT IN  (" + cStatus + ") " 										+ CRLF
        cQrySugMes += "                AND VS1.D_E_L_E_T_ = ' ' "															+ CRLF
        cQrySugMes += "            GROUP BY VS3.VS3_CODITE "																+ CRLF
        cQrySugMes += "    ), "																								+ CRLF
        cQrySugMes += "    " + cNomeCampo + "_SIM AS ( "																	+ CRLF
        cQrySugMes += "            SELECT " 																				+ CRLF
        cQrySugMes += "                SIMILAR.VPD_COD              AS COD_NOVO, "											+ CRLF
        cQrySugMes += "                SUM(NVL(VS3.VS3_QTDITE, 0))  AS VS3_QTDITE "											+ CRLF
        cQrySugMes += "            FROM SIMILAR "																			+ CRLF
        cQrySugMes += "                INNER JOIN " + RetSqlName('VS3') + " VS3 " 											+ CRLF
        cQrySugMes += "                    ON VS3.VS3_FILIAL = '" + FwXFilial("VS3") + "' " 								+ CRLF
        cQrySugMes += "                    AND VS3.VS3_CODITE = SIMILAR.VPD_CODREL "										+ CRLF
        cQrySugMes += "                    AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
        cQrySugMes += "                INNER JOIN " + RetSqlName('VS1') + " VS1 " 											+ CRLF
        cQrySugMes += "                    ON VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "									+ CRLF
        cQrySugMes += "                    AND VS1.VS1_NUMORC = VS3.VS3_NUMORC "											+ CRLF
        cQrySugMes += "                    AND VS1.VS1_DATORC BETWEEN '" + DtoS(dEnd) + "' AND '" + DtoS(dStart) + "' "		+ CRLF
        cQrySugMes += "                    AND VS1.VS1_XTPPED NOT IN (" + cTpPedidos + ") "									+ CRLF
        cQrySugMes += "                    AND VS1.VS1_STATUS NOT IN  (" + cStatus + ") "									+ CRLF
        cQrySugMes += "                    AND VS1.D_E_L_E_T_ = ' ' "														+ CRLF
        cQrySugMes += "                INNER JOIN " + RetSqlName('SA1') + " SA1 "											+ CRLF
        cQrySugMes += "                    ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "   								+ CRLF
        cQrySugMes += "                    AND SA1.A1_COD = VS1.VS1_CLIFAT "												+ CRLF
        cQrySugMes += "                    AND SA1.A1_LOJA = VS1.VS1_LOJA "													+ CRLF
        cQrySugMes += "                    AND SA1.A1_CGC NOT IN (" + cCGC + ") "											+ CRLF
        cQrySugMes += "                    AND SA1.D_E_L_E_T_ = ' ' "														+ CRLF
        cQrySugMes += "            GROUP BY SIMILAR.VPD_COD "																+ CRLF
        cQrySugMes += "    ), "																								+ CRLF

        // SELECT principal: campo MESxx
		cQrySlct += "    , NVL(" + cNomeCampo + "_NOV.VS3_QTDITE,0) + NVL(" + cNomeCampo + "_SIM.VS3_QTDITE,0) AS " + cNomeCampo + " "	+ CRLF

        // JOIN
		cQryJoin += "    LEFT JOIN " + cNomeCampo + "_NOV " 								+ CRLF
		cQryJoin += "        ON " + cNomeCampo + "_NOV.VS3_CODITE = PRODUTO.B1_COD "		+ CRLF
		cQryJoin += "    LEFT JOIN " + cNomeCampo + "_SIM " 								+ CRLF
		cQryJoin += "        ON " + cNomeCampo + "_SIM.COD_NOVO = PRODUTO.B1_COD "			+ CRLF

        // GROUP BY
        cQryGroup += "    , " + cNomeCampo + "_NOV.VS3_QTDITE "		+ CRLF
        cQryGroup += "    , " + cNomeCampo + "_SIM.VS3_QTDITE "		+ CRLF

		// Ajusta o inicio da proxima janela (1 dia antes do inicio da atual)
    	dStart := dEnd - 1

    Next nCampMes

	aBrow	:= {}	// Apresenta no Browse
    aStru	:= {}	// Estrutura do Banco

    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]	//Valida se a coluna ira para o Browse

            Aadd(aBrow,{ aCampos[nPos,4],;		//titulo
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

    _oTable := FWTemporaryTable():New()
    _oTable:SetFields(aStru)
    _oTable:Create()
    cAliasSai := _oTable:GetAlias()
	oBrowse:SetAlias(cAliasSai)
    cTable := _oTable:GetRealName()

	// Carrega campos da tabela temporaria
    cQrySug := "INSERT INTO "+cTable+"	"																		+ (Chr(13)+Chr(10))
    cQrySug += "("
    For nPos := 01 To Len(aStru)
        cQrySug += aStru[nPos,1]
		If nPos < Len(aStru)
			cQrySug += ", "
		EndIf
    NEXT nPos
    cQrySug += ") "																								+ CRLF
    cQrySug += "WITH "																							+ CRLF
    // Consulta o Produto - PRODUTO
	cQrySug += "    PRODUTO AS "																				+ CRLF
    cQrySug += "    ( "																							+ CRLF
    cQrySug += "        SELECT "																				+ CRLF
    cQrySug += "            SB1.B1_COD      AS B1_COD, "														+ CRLF
    cQrySug += "            SB1.B1_DESC     AS B1_DESC, "														+ CRLF
    cQrySug += "            SB1.B1_TIPO     AS B1_TIPO, "														+ CRLF
    cQrySug += "            SB1.B1_GRUPO    AS B1_GRUPO, "														+ CRLF
    cQrySug += "            SB1.B1_UM       AS B1_UM, "															+ CRLF
	cQrySug += "			SA2.A2_NOME	 	AS A2_NOME, "														+ CRLF
	cQrySug += "			SB1.B1_XPRCFOB	AS B1_XPRCFOB " 													+ CRLF
    cQrySug += "    	FROM " + RetSqlName('SB1') + " SB1 "													+ CRLF
	cQrySug += "    		INNER JOIN " + RetSqlName('SA2') + " SA2 "											+ CRLF
	cQrySug += "                ON SA2.A2_FILIAL = '" + FwXFilial("SA2") + "' "									+ CRLF
	cQrySug += "                AND SA2.A2_COD = SB1.B1_PROC "													+ CRLF
	cQrySug += "				AND SA2.A2_LOJA	= SB1.B1_LOJPROC "												+ CRLF
	cQrySug += "				AND SA2.D_E_L_E_T_ = ' ' "														+ CRLF
    cQrySug += "        WHERE   SB1.B1_FILIAL = '" + FwXFilial("SB1") + "' "									+ CRLF
    cQrySug += "                AND SB1.B1_TIPO NOT IN (" + cTpProdutos + ") "									+ CRLF
	cQrySug += "				AND SB1.B1_DESC NOT LIKE ('%(V)%') AND SB1.B1_DESC NOT LIKE ('%( V )%') AND SB1.B1_DESC NOT LIKE ('%( V)%') AND SB1.B1_DESC NOT LIKE ('%(V )%') "	+ CRLF // GAP424 - Excluir produtos com (V) na Descricao
	// Se tiver o grupo preenchido no parametro
	If !Empty(_cGrupo)
		cQrySug += "                AND SB1.B1_GRUPO = '" + _cGrupo + "' "										+ CRLF
	EndIf
	// Se tiver o produto de e o produto ate preenchido no parametro
	If (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe <> _cCodProdAte)
		cQrySug += "                AND SB1.B1_COD BETWEEN '" + _cCodProdDe + "' AND '" + _cCodProdAte + "' "	+ CRLF
	ElseIf (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe == _cCodProdAte)
		cQrySug += "                AND SB1.B1_COD = '" + _cCodProdDe + "' "									+ CRLF
	EndIf
    cQrySug += "                AND SB1.D_E_L_E_T_ = ' ' "														+ CRLF
    cQrySug += "    ), "																						+ CRLF
	// Busca produtos SIMILARES (produtos Novos e Velhos - Substituicao do Codigo)
	cQrySug += "    SIMILAR AS ( "																				+ CRLF
	cQrySug += "        SELECT DISTINCT "																		+ CRLF
	cQrySug += "               VPD.VPD_COD      AS VPD_COD, "													+ CRLF
	cQrySug += "               VPD.VPD_CODREL   AS VPD_CODREL "													+ CRLF
	cQrySug += "        FROM " + RetSqlName('VPD') + " VPD "													+ CRLF
	cQrySug += "        WHERE VPD.VPD_FILIAL = '" + FwXFilial("VPD") + "' "										+ CRLF
	cQrySug += "          AND VPD.D_E_L_E_T_ = ' ' "															+ CRLF
	cQrySug += "    ), "																						+ CRLF
    // Consulta as Saidas do Produto NOVO - SAIDA_NOV
	cQrySug += "    SAIDA_NOV AS ( "																			+ CRLF
	cQrySug += "        SELECT  VS3.VS3_CODITE              AS VS3_CODITE, "									+ CRLF
	cQrySug += "                SUM(NVL(VS3.VS3_QTDITE,0))  AS VS3_QTDITE "										+ CRLF
	cQrySug += "        FROM " + RetSqlName('VS1') + " VS1 "													+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('VS3') + " VS3 "											+ CRLF
	cQrySug += "                ON VS3.VS3_FILIAL = VS1.VS1_FILIAL " 											+ CRLF
	cQrySug += "                AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "											+ CRLF
	cQrySug += "                AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('SA1') + " SA1 "											+ CRLF
	cQrySug += "                ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "   								+ CRLF
	cQrySug += "                AND SA1.A1_COD = VS1.VS1_CLIFAT "												+ CRLF
	cQrySug += "                AND SA1.A1_LOJA = VS1.VS1_LOJA "												+ CRLF
	cQrySug += "            	AND SA1.A1_CGC NOT IN (" + cCGC + ") "											+ CRLF
	cQrySug += "                AND SA1.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        WHERE VS1_FILIAL = '" + FwXFilial("VS1") + "' "											+ CRLF
	cQrySug += "            AND VS1.VS1_DATORC >= '" + DtoS(dEnd) + "' "										+ CRLF
	cQrySug += "            AND VS1.VS1_XTPPED NOT IN (" + cTpPedidos + ") "									+ CRLF
	cQrySug += "            AND VS1.VS1_STATUS <> " + cStatus + " "												+ CRLF
	cQrySug += "            AND VS1.D_E_L_E_T_ = ' ' "															+ CRLF
	cQrySug += "        GROUP BY VS3.VS3_CODITE "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta as Saidas do Produto VELHO - SAIDA_SIM
	cQrySug += "    SAIDA_SIM AS ( "																			+ CRLF
	cQrySug += "        SELECT  SIMILAR.VPD_COD              AS COD_NOVO, "										+ CRLF
	cQrySug += "                SUM(NVL(VS3.VS3_QTDITE, 0))  AS VS3_QTDITE "									+ CRLF
	cQrySug += "        FROM SIMILAR SIMILAR "																	+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('VS3') + " VS3 "											+ CRLF
	cQrySug += "                ON VS3.VS3_FILIAL = '" + FwXFilial("VS3") + "' "								+ CRLF
	cQrySug += "               AND VS3.VS3_CODITE = SIMILAR.VPD_CODREL "										+ CRLF
	cQrySug += "               AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('VS1') + " VS1 "											+ CRLF
	cQrySug += "                ON VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "								+ CRLF
	cQrySug += "               AND VS1.VS1_NUMORC = VS3.VS3_NUMORC "											+ CRLF
	cQrySug += "               AND VS1.VS1_DATORC >= '" + DtoS(dEnd) + "' "										+ CRLF
	cQrySug += "               AND VS1.VS1_XTPPED NOT IN (" + cTpPedidos + ") "									+ CRLF
	cQrySug += "               AND VS1.VS1_STATUS <> " + cStatus + " "											+ CRLF
	cQrySug += "               AND VS1.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('SA1') + " SA1 "											+ CRLF
	cQrySug += "                ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "									+ CRLF
	cQrySug += "               AND SA1.A1_COD = VS1.VS1_CLIFAT "												+ CRLF
	cQrySug += "               AND SA1.A1_LOJA = VS1.VS1_LOJA "													+ CRLF
	cQrySug += "               AND SA1.A1_CGC NOT IN (" + cCGC + ") "											+ CRLF
	cQrySug += "               AND SA1.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        GROUP BY SIMILAR.VPD_COD "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta as Saidas Por Mes - SAIDAMES
	cQrySug += cQrySugMes
	// Consulta Saldo Atual NOVO - QTD_NOV
	cQrySug += "    QTD_NOV AS ( "																				+ CRLF
    cQrySug += "        SELECT  SB2.B2_COD          AS B2_COD, "												+ CRLF
    cQrySug += "                SUM(SB2.B2_QATU)    AS B2_QATU "												+ CRLF
	cQrySug += "        FROM " + RetSqlName('SB2') + " SB2 "													+ CRLF
	cQrySug += "        WHERE SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "										+ CRLF
	cQrySug += "            AND SB2.B2_LOCAL <> '61' "															+ CRLF // GAP454 - Estoque 61 e estoque em Picking, Ja estara considerando nas saidas
	cQrySug += "            AND SB2.D_E_L_E_T_ = ' ' "															+ CRLF
	cQrySug += "        GROUP BY B2_COD "																		+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta Saldo Atual VELHO - QTD_SIM
	cQrySug += "    QTD_SIM AS ( "																				+ CRLF
	cQrySug += "        SELECT SIMILAR.VPD_COD          AS COD_NOVO, "											+ CRLF
	cQrySug += "               SUM(NVL(SB2.B2_QATU,0))  AS QTD_QATU "											+ CRLF
	cQrySug += "        FROM SIMILAR SIMILAR "																	+ CRLF
	cQrySug += "        LEFT JOIN " + RetSqlName('SB2') + " SB2 "												+ CRLF
	cQrySug += "               ON SB2.B2_COD = SIMILAR.VPD_CODREL "												+ CRLF
	cQrySug += "              AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "									+ CRLF
	cQrySug += "              AND SB2.B2_LOCAL <> '61' "														+ CRLF // GAP454 - Estoque 61 e estoque em Picking, Ja estara considerando nas saidas
	cQrySug += "              AND SB2.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        GROUP BY SIMILAR.VPD_COD "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
    // Consulta Pedidos de Vendas NOVO - PEDVEN_NOV
	cQrySug += "    PEDVEN_NOV AS ( "																			+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            VS3.VS3_CODITE, "																	+ CRLF
	cQrySug += "            SUM(VS3.VS3_QTDITE) AS VS3_QTDITE "													+ CRLF
	cQrySug += "        FROM " + RetSqlName('VS1') + " VS1 "													+ CRLF
	cQrySug += "        INNER JOIN " + RetSqlName('VS3') + " VS3 "												+ CRLF
	cQrySug += "                ON VS3.VS3_FILIAL = '" + FwXFilial("VS3") + "' "								+ CRLF
	cQrySug += "               AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "											+ CRLF
	cQrySug += "               AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        WHERE VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "										+ CRLF
	cQrySug += "          AND ( "																				+ CRLF
	cQrySug += "                (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = ' ') OR "								+ CRLF	//EM ANALISE
	cQrySug += "                (VS1.VS1_STATUS = '3') OR "														+ CRLF	//BLOQ. CRED
	cQrySug += "                (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = 'S') "									+ CRLF	//BO
	cQrySug += "              ) "																				+ CRLF
	cQrySug += "          AND VS1.D_E_L_E_T_ = ' ' "															+ CRLF
	cQrySug += "        GROUP BY VS3.VS3_CODITE "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta Pedidos de Vendas VELHO - PEDVEN_SIM
	cQrySug += "    PEDVEN_SIM AS ( "																			+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            SIMILAR.VPD_COD AS COD_NOVO, "														+ CRLF
	cQrySug += "            SUM(VS3.VS3_QTDITE) AS VS3_QTDITE "													+ CRLF
	cQrySug += "        FROM SIMILAR "																			+ CRLF
	cQrySug += "            LEFT JOIN " + RetSqlName('VS1') + " VS1 "											+ CRLF
	cQrySug += "                ON VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "								+ CRLF
	cQrySug += "                AND ( "																			+ CRLF
	cQrySug += "                        (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = ' ') OR "						+ CRLF	//EM ANALISE
	cQrySug += "                        (VS1.VS1_STATUS = '3') OR "												+ CRLF	//BLOQ. CRED
	cQrySug += "                        (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = 'S') "							+ CRLF	//BO
	cQrySug += "                      ) "																		+ CRLF
	cQrySug += "                AND VS1.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "            INNER JOIN " + RetSqlName('VS3') + " VS3 "											+ CRLF
	cQrySug += "                ON VS3.VS3_FILIAL = '" + FwXFilial("VS3") + "' "								+ CRLF
	cQrySug += "                AND VS3.VS3_CODITE = SIMILAR.VPD_CODREL "										+ CRLF
	cQrySug += "                AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "											+ CRLF
	cQrySug += "                AND VS3.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        GROUP BY SIMILAR.VPD_COD "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
    // Consulta Pedidos de Compras - PEDCOM_NOV -> Link com os parametros de consulta de pedidos pendentes: https://centraldeatendimento.totvs.com/hc/pt-br/articles/360025984513-Cross-Segmentos-Totvs-Backoffice-Protheus-SIGACOM-Como-filtrar-o-pedido-de-compras-para-mostrar-por-legenda-no-browser
	cQrySug += "    PEDCOM_NOV AS ( "																			+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            SC7.C7_PRODUTO, "																	+ CRLF
	cQrySug += "            SUM(SC7.C7_QUANT) - SUM(SC7.C7_QUJE) AS C7_QUANT "									+ CRLF // GAP424 - Considerar apenas a quantidade que falta atender (C7_QUANT - C7_QUJE)
	cQrySug += "        FROM " + RetSqlName('SC7') + " SC7 "													+ CRLF
	cQrySug += "        WHERE SC7.C7_FILIAL   = '" + FwXFilial("SC7") + "' "									+ CRLF
	cQrySug += "          AND ( SC7.C7_QUANT - SC7.C7_QUJE ) > 0 "												+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQrySug += "          AND SC7.C7_QTDACLA  = 0 "															+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQrySug += "          AND SC7.C7_CONAPRO <> 'B' "															+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	cQrySug += "          AND SC7.C7_TIPO     = 1 "																+ CRLF
	cQrySug += "          AND SC7.C7_RESIDUO  = ' ' "															+ CRLF
	cQrySug += "          AND SC7.D_E_L_E_T_  = ' ' "															+ CRLF
	cQrySug += "        GROUP BY SC7.C7_PRODUTO "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta Pedidos de Compras VELHO - PEDCOM_SIM
	cQrySug += "    PEDCOM_SIM AS ( "																			+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            SIMILAR.VPD_COD AS COD_NOVO, "														+ CRLF
	cQrySug += "            SUM(SC7.C7_QUANT) - SUM(SC7.C7_QUJE) AS C7_QUANT "									+ CRLF // GAP424 - Considerar apenas a quantidade que falta atender (C7_QUANT - C7_QUJE)
	cQrySug += "        FROM SIMILAR "																			+ CRLF
	cQrySug += "        LEFT JOIN " + RetSqlName('SC7') + " SC7 "												+ CRLF
	cQrySug += "            ON SC7.C7_FILIAL   = '" + FwXFilial("SC7") + "' " 									+ CRLF
	cQrySug += "            AND SC7.C7_PRODUTO = SIMILAR.VPD_CODREL "											+ CRLF
	cQrySug += "            AND ( SC7.C7_QUANT - SC7.C7_QUJE ) > 0 "											+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQrySug += "            AND SC7.C7_QTDACLA  = 0 "															+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQrySug += "            AND SC7.C7_CONAPRO <> 'B' "														+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	cQrySug += "            AND SC7.C7_TIPO     = 1 "															+ CRLF
	cQrySug += "            AND SC7.C7_RESIDUO  = ' ' "															+ CRLF
	cQrySug += "            AND SC7.D_E_L_E_T_  = ' ' "															+ CRLF
	cQrySug += "        GROUP BY SIMILAR.VPD_COD "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta Pecas em Transporte NOVO - TRANS_NOV
	cQrySug += "    TRANS_NOV AS( "																				+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            SD1.D1_COD, "																		+ CRLF
	cQrySug += "            SUM(SD1.D1_QUANT) AS D1_QUANT "														+ CRLF
	cQrySug += "        FROM " + RetSqlName('SD1') + " SD1 "													+ CRLF
	cQrySug += "            JOIN " + RetSqlName('SF4') + " SF4 "												+ CRLF
	cQrySug += "                ON SF4.F4_FILIAL = '" + FwXFilial("SF4") + "' "									+ CRLF
	cQrySug += "                AND SF4.F4_CODIGO = SD1.D1_TESACLA "											+ CRLF
	cQrySug += "                AND SF4.F4_ESTOQUE = 'S' "														+ CRLF
	cQrySug += "                AND SF4.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        WHERE SD1.D1_FILIAL = '" + FwXFilial("SD1") + "' "										+ CRLF
	cQrySug += "            AND SD1.D1_TESACLA <> ' ' "															+ CRLF
	cQrySug += "            AND SD1.D1_PEDIDO = ' ' "															+ CRLF
	cQrySug += "            AND SD1.D1_NFORI <> ' ' "															+ CRLF
	cQrySug += "            AND SD1.D1_TES = ' ' "																+ CRLF
	cQrySug += "            AND SD1.D_E_L_E_T_ = ' ' "															+ CRLF
	cQrySug += "        GROUP BY SD1.D1_COD "																	+ CRLF
	cQrySug += "    ), "																						+ CRLF
	// Consulta Pecas em Transporte VELHO - TRANS_SIM
	cQrySug += "    TRANS_SIM AS( "																				+ CRLF
	cQrySug += "        SELECT "																				+ CRLF
	cQrySug += "            SIMILAR.VPD_COD AS COD_NOVO, "														+ CRLF
	cQrySug += "            SUM(SD1.D1_QUANT) AS D1_QUANT "														+ CRLF
	cQrySug += "        FROM SIMILAR "																			+ CRLF
	cQrySug += "             LEFT JOIN " + RetSqlName('SD1') + " SD1 "											+ CRLF
	cQrySug += "                ON SD1.D1_FILIAL = '" + FwXFilial("SD1") + "' "									+ CRLF
	cQrySug += "                AND SD1.D1_COD = SIMILAR.VPD_CODREL "											+ CRLF
	cQrySug += "                AND SD1.D1_TESACLA <> ' ' "														+ CRLF
	cQrySug += "                AND SD1.D1_PEDIDO = ' ' "														+ CRLF
	cQrySug += "                AND SD1.D1_NFORI <> ' ' "														+ CRLF
	cQrySug += "                AND SD1.D1_TES = ' ' "															+ CRLF
	cQrySug += "                AND SD1.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "            JOIN " + RetSqlName('SF4') + " SF4 "												+ CRLF
	cQrySug += "                ON SF4.F4_FILIAL = '" + FwXFilial("SF4") + "' "									+ CRLF
	cQrySug += "                AND SF4.F4_CODIGO = SD1.D1_TESACLA "											+ CRLF
	cQrySug += "                AND SF4.F4_ESTOQUE = 'S' "														+ CRLF
	cQrySug += "                AND SF4.D_E_L_E_T_ = ' ' "														+ CRLF
	cQrySug += "        GROUP BY SIMILAR.VPD_COD "																+ CRLF
	cQrySug += "    ), "																						+ CRLF
    // Consulta a Marca e Curva do Produto - MARCA_CURVA
	cQrySug += "    MARCA_CURVA AS "																			+ CRLF
    cQrySug += "    ( "																							+ CRLF
    cQrySug += "        SELECT  DISTINCT SZO.ZO_COD AS ZO_COD, "												+ CRLF
    cQrySug += "                SZO.ZO_MARCA        AS ZO_MARCA, "												+ CRLF
    cQrySug += "                SZO.ZO_CURVQTD      AS ZO_CURVQTD "												+ CRLF
    cQrySug += "        FROM " + RetSqlName('SZO') + " SZO "													+ CRLF
    cQrySug += "		WHERE   SZO.R_E_C_N_O_ =    (   SELECT MAX(SZO2.R_E_C_N_O_) "							+ CRLF
    cQrySug += "                                        FROM " + RetSqlName('SZO') + " SZO2 "					+ CRLF
    cQrySug += "                                        WHERE   SZO2.ZO_FILIAL = '" + FwXFilial("SZO") + "' "	+ CRLF
    cQrySug += "                                            AND SZO2.ZO_COD = SZO.ZO_COD "						+ CRLF
	// Se tiver a marca preenchida no parametro
	If !Empty(_cMarca)
		cQrySug += "                                            AND SZO.ZO_MARCA = '" + _cMarca + "' "						+ CRLF
	EndIf
    cQrySug += "                                            AND SZO2.D_E_L_E_T_ = ' ' "										+ CRLF
    cQrySug += "                                    ) "																		+ CRLF
    cQrySug += "    ), "																									+ CRLF
    cQrySug += "    INV_45_DIAS AS ( "																						+ CRLF
    cQrySug += "        SELECT "																							+ CRLF
    cQrySug += "            W8_COD_I		AS PRODUTO, "																	+ CRLF
    cQrySug += "            SUM(W8_QTDE)	AS QTD"																			+ CRLF
    cQrySug += "        FROM " + RetSqlName('SW8') + " SW8 "																+ CRLF
    cQrySug += "            LEFT JOIN " + RetSqlName('SW6') + " SW6 "														+ CRLF
    cQrySug += "                ON SW6.W6_FILIAL = '" + FwXFilial("SW6") + "' "												+ CRLF
    cQrySug += "                AND SW6.W6_HAWB = SW8.W8_HAWB "																+ CRLF
    cQrySug += "                AND SW6.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "        WHERE   SW8.W8_FILIAL = '" + FwXFilial("SW8") + "' "												+ CRLF
    cQrySug += "                AND TO_DATE(SW6.W6_DT_ETA, 'YYYYMMDD') BETWEEN TRUNC(SYSDATE) AND TRUNC(SYSDATE) + 45 "		+ CRLF
    cQrySug += "                AND SW8.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "        GROUP BY W8_COD_I "																					+ CRLF
    cQrySug += "    ), "																									+ CRLF
    cQrySug += "    INV_AEREO AS ( "																						+ CRLF
    cQrySug += "        SELECT DISTINCT "																					+ CRLF
    cQrySug += "                SC7.C7_PRODUTO          AS PRODUTO, "														+ CRLF
    cQrySug += "                SUM(SW3.W3_QTDE)        AS QTD "															+ CRLF
    cQrySug += "        FROM " + RetSqlName('SC7') + " SC7 "																+ CRLF
    cQrySug += "            LEFT JOIN " + RetSqlName('SW6') + " SW6 "														+ CRLF
    cQrySug += "                ON SW6.W6_FILIAL = '" + FwXFilial("SW6") + "' "												+ CRLF
    cQrySug += "                AND SW6.W6_PO_NUM = SC7.C7_NUMIMP "															+ CRLF
    cQrySug += "                AND SW6.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "            LEFT JOIN " + RetSqlName('SW8') + " SW8 "														+ CRLF
    cQrySug += "                ON SW8.W8_FILIAL = '" + FwXFilial("SW8") + "' "												+ CRLF
    cQrySug += "                AND SW8.W8_HAWB = SW6.W6_HAWB "																+ CRLF
    cQrySug += "                AND SW8.W8_PO_NUM = SC7.C7_NUMIMP "															+ CRLF
    cQrySug += "                AND SW8.W8_COD_I = SC7.C7_PRODUTO "															+ CRLF
    cQrySug += "                AND SW8.W8_INVOICE = ' ' "																	+ CRLF
    cQrySug += "                AND SW8.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "            LEFT JOIN " + RetSqlName('SW2') + " SW2 "														+ CRLF
    cQrySug += "                ON SW2.W2_FILIAL = '" + FwXFilial("SW2") + "' "												+ CRLF
    cQrySug += "                AND SW2.W2_PO_NUM = SC7.C7_NUMIMP "															+ CRLF
    cQrySug += "                AND SW2.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "            LEFT JOIN " + RetSqlName('SW3') + " SW3 "														+ CRLF
    cQrySug += "                ON SW3.W3_FILIAL = '" + FwXFilial("SW3") + "' "												+ CRLF
    cQrySug += "                AND SW3.W3_PO_NUM = SC7.C7_NUMIMP "															+ CRLF
    cQrySug += "                AND SW3.W3_COD_I = SC7.C7_PRODUTO "															+ CRLF
    cQrySug += "                AND SW3.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "        WHERE   SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "												+ CRLF
    cQrySug += "                AND SC7.C7_QUJE <> SC7.C7_QUANT "															+ CRLF
    cQrySug += "                AND SC7.C7_QTDACLA = 0 "																	+ CRLF
    cQrySug += "                AND SC7.C7_CONAPRO <> 'B' "																	+ CRLF
    cQrySug += "                AND SC7.C7_TIPO = 1 "																		+ CRLF
    cQrySug += "                AND SC7.C7_RESIDUO = ' ' "																	+ CRLF
    cQrySug += "                AND SC7.D_E_L_E_T_ = ' ' "																	+ CRLF
    cQrySug += "                AND SW2.W2_TIPO_EM = 'A' "																	+ CRLF
    cQrySug += "        GROUP BY SC7.C7_PRODUTO "																			+ CRLF
    cQrySug += "    ) "																										+ CRLF
	cQrySug += "SELECT "																																				+ CRLF
    cQrySug += "    PRODUTO.B1_COD																							AS B1_COD, "								+ CRLF
    cQrySug += "    PRODUTO.B1_DESC																							AS B1_DESC, "								+ CRLF
    cQrySug += "    PRODUTO.B1_TIPO																							AS B1_TIPO, "								+ CRLF
    cQrySug += "    PRODUTO.B1_GRUPO																						AS B1_GRUPO, "								+ CRLF
    cQrySug += "    PRODUTO.A2_NOME																							AS A2_NOME, "								+ CRLF
	cQrySug += "    MARCA_CURVA.ZO_MARCA																					AS ZO_MARCA, "								+ CRLF
    cQrySug += "    MARCA_CURVA.ZO_CURVQTD																					AS ZO_CURVQTD, "							+ CRLF
    cQrySug += "    PRODUTO.B1_UM																							AS B1_UM, "									+ CRLF
	cQrySug += "    PRODUTO.B1_XPRCFOB																						AS B1_XPRCFOB, "							+ CRLF
	// Calculo Saldo Atual | Saldo Item Novo + Saldo Item Velho (Similar)
	cQrySug += "    NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0)															AS QTD_ATUAL, "								+ CRLF
    // Calculo Saidas | Saidas Item Novo + Saidas Item Velho (Similar)
	cQrySug += "    NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)														AS SAIDAS, "								+ CRLF
    // Calculo Media | (Saidas Item Novo + Saidas Item Velho) / Periodo
	cQrySug += "    ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('"+_nPeriodo+"'), 0)				AS MEDIA, "									+ CRLF // Saidas / periodo
    // Calculo Demanda Maritimo | (Saidas / periodo) * Cobertura Maritimo
	cQrySug += "    ROUND( ROUND((NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)	AS DMD_MAR, "		+ CRLF // (Saidas / periodo) * Cobertura Maritimo
    // Calculo Demanda Aereo | (Saidas / periodo) * Cobertura Aereo
	cQrySug += "    ROUND( ROUND((NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobA+"'), 0)	AS DMD_AERO, "		+ CRLF // (Saidas / periodo) * Cobertura Aereo
    // Calculo Pedidos de Compra | Pedidos de Compra Item Novo + Pedidos de Compra Item Velho (Similar)
	cQrySug += "    GREATEST(NVL(PEDCOM_NOV.C7_QUANT,0) + NVL(PEDCOM_SIM.C7_QUANT,0),0)																AS PEDCOM, "		+ CRLF
    // Calculo Pecas em Transporte (do Porto para Caoa) | Pecas em Transporte Item Novo + Pecas em Transporte Item Velho (Similar)
	cQrySug += "    NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0)                                                                           AS TRANSP, "		+ CRLF // GAP424 - Pecas em transporte, Que o pedido finalizou mas ainda nao classificaram a NF
    // Calculo Pedidos de Vendas (BackOrder) | Pedidos de Vendas Item Novo + Pedidos de Vendas Item Velho (Similar)
	cQrySug += "    NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0)																		AS PEDVEN, "		+ CRLF
	// Calculo Estoque em Dias | (Saldo Item Novo + Saldo Item Velho) / (Saidas Item Novo + Saidas Item Velho / Periodo)
	cQrySug += "    CASE "																																				+ CRLF
	cQrySug += "    	WHEN ROUND( NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0) / TO_NUMBER('"+nMeses+"'), 0) > 0  "										+ CRLF
	cQrySug += "    	THEN ROUND( "																																	+ CRLF
	cQrySug += "        	( ( ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) + ( NVL(PEDCOM_NOV.C7_QUANT,0) + NVL(PEDCOM_SIM.C7_QUANT,0) + NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) ) ) / ( ( NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0) ) / TO_NUMBER('"+_nPeriodo+"') ) ) "	+ CRLF // (SALDO + PEDIDO COMPRA) / (SAIDAS / PERIODO) - GAP454 Deixar em dias
	cQrySug += "        	,0) "																																		+ CRLF
	cQrySug += "    	ELSE 0 "																																		+ CRLF
	cQrySug += "    END 																									AS ESTMESES, "								+ CRLF // Estoque atual em DIAS (MOS)
	// Calculo Sugestao de Compra Maritimo | ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda )
	cQrySug += "    (ROUND( ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)) "			+ CRLF
    cQrySug += "    - ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) "																								+ CRLF
    cQrySug += "    - ( GREATEST(NVL(PEDCOM_NOV.C7_QUANT,0) + NVL(PEDCOM_SIM.C7_QUANT,0),0) + NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) ) "					+ CRLF
    cQrySug += "    + ( NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0) )																				AS SUGESMAR, "	+ CRLF	// ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda )
   // Calculo Valor da Sugestao de Compra Maritimo | ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda ) * Preco FOB
    cQrySug += "    PRODUTO.B1_XPRCFOB * ( (ROUND( ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)) "		+ CRLF
    cQrySug += "    - ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) "																											+ CRLF
    cQrySug += "    - ( GREATEST(NVL(PEDCOM_NOV.C7_QUANT,0) + NVL(PEDCOM_SIM.C7_QUANT,0),0) + NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) ) "								+ CRLF
    cQrySug += "    + ( NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0) ) )                                                                             AS VLRSGMAR, "	+ CRLF	// ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda ) * Preco FOB = Valor da Sugestao Maritimo
	// Calculo Sugestao de Compra Aereo | PEDVEN + MEDIA (mensal) - QTD_ATUAL - TRANSP - Pedidos (invoices) que chegarÃ£o dentro de 45 dias - Pedido Aereo sem invoice = Sugestao de compra Aerea
	cQrySug += "    GREATEST( "																																			+ CRLF
	cQrySug += "    (NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0)) " 																					+ CRLF
	cQrySug += "    + ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / 13 , 0) " 																	+ CRLF
	cQrySug += "    - ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) " 																								+ CRLF
	cQrySug += "	- NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) " 																							+ CRLF
	cQrySug += "	- NVL(INV_45_DIAS.QTD,0) "																															+ CRLF
	cQrySug += "	- NVL(INV_AEREO.QTD,0) "																															+ CRLF
	cQrySug += "    ,0)																										AS SUGESAER, "								+ CRLF
	// Calculo Valor da Sugestao de Compra Aereo | ( Media (aereo) - Qtd atual - em pedido de compra + b.o. de venda ) * Preco FOB
	cQrySug += "    PRODUTO.B1_XPRCFOB * (GREATEST( "																													+ CRLF
	cQrySug += "    (NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0)) " 																					+ CRLF
	cQrySug += "    + ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / 13 , 0) " 																	+ CRLF
	cQrySug += "    - ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) " 																								+ CRLF
	cQrySug += "	- NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) " 																							+ CRLF
	cQrySug += "	- NVL(INV_45_DIAS.QTD,0) "																															+ CRLF
	cQrySug += "	- NVL(INV_AEREO.QTD,0) "																															+ CRLF
	cQrySug += "    ,0))                                                                     AS VLRSGAER "																+ CRLF
	// Adiciona os campos de saida por mes
	cQrySug += cQrySlct // Adiciona os campos de saida por mes
	cQrySug += "FROM PRODUTO "																																			+ CRLF
	cQrySug += "    LEFT JOIN SAIDA_NOV "																																+ CRLF
	cQrySug += "        ON SAIDA_NOV.VS3_CODITE = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN SAIDA_SIM "																																+ CRLF
	cQrySug += "        ON SAIDA_SIM.COD_NOVO = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN QTD_NOV "																																	+ CRLF
	cQrySug += "        ON QTD_NOV.B2_COD = PRODUTO.B1_COD "																											+ CRLF
	cQrySug += "    LEFT JOIN QTD_SIM "																																	+ CRLF
	cQrySug += "        ON QTD_SIM.COD_NOVO = PRODUTO.B1_COD "																											+ CRLF
	cQrySug += "    LEFT JOIN PEDCOM_NOV "																																+ CRLF
	cQrySug += "        ON PEDCOM_NOV.C7_PRODUTO = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN PEDCOM_SIM "																																+ CRLF
	cQrySug += "        ON PEDCOM_SIM.COD_NOVO = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN PEDVEN_NOV "																																+ CRLF
	cQrySug += "        ON PEDVEN_NOV.VS3_CODITE = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN PEDVEN_SIM "																																+ CRLF
	cQrySug += "        ON PEDVEN_SIM.COD_NOVO = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN TRANS_NOV "																																+ CRLF
	cQrySug += "        ON TRANS_NOV.D1_COD = PRODUTO.B1_COD "																											+ CRLF
	cQrySug += "    LEFT JOIN TRANS_SIM "																																+ CRLF
	cQrySug += "        ON TRANS_SIM.COD_NOVO = PRODUTO.B1_COD "																										+ CRLF
    cQrySug += "    LEFT JOIN MARCA_CURVA "																																+ CRLF // GAP701 -- RITM0896396 ALTERADO DE INNER PARA LEFT JOIN -- SOLICITADO PARA QUE NÃO DEPENDA DA CURVA, PODE APARECER NA SUGESTAO SEM CURVA
    cQrySug += "        ON MARCA_CURVA.ZO_COD = PRODUTO.B1_COD "																										+ CRLF
    cQrySug += "    LEFT JOIN INV_45_DIAS "																																+ CRLF
	cQrySug += "        ON INV_45_DIAS.PRODUTO = PRODUTO.B1_COD "																										+ CRLF
	cQrySug += "    LEFT JOIN INV_AEREO "																																+ CRLF
	cQrySug += "        ON INV_AEREO.PRODUTO = PRODUTO.B1_COD "																											+ CRLF
	// Adiciona os joins de saida por mes
	cQrySug += cQryJoin // Adiciona os joins de saida por mes
	cQrySug += "GROUP BY PRODUTO.B1_COD, PRODUTO.B1_DESC, PRODUTO.B1_TIPO, PRODUTO.B1_GRUPO, PRODUTO.A2_NOME, MARCA_CURVA.ZO_MARCA, MARCA_CURVA.ZO_CURVQTD "			+ CRLF
    cQrySug += "         , PRODUTO.B1_UM, PRODUTO.B1_XPRCFOB, PEDCOM_NOV.C7_QUANT, PEDCOM_SIM.C7_QUANT, PEDVEN_NOV.VS3_QTDITE, PEDVEN_SIM.VS3_QTDITE "					+ CRLF
	cQrySug += "         , QTD_NOV.B2_QATU,QTD_SIM.QTD_QATU, SAIDA_NOV.VS3_QTDITE, SAIDA_SIM.VS3_QTDITE, TRANS_NOV.D1_QUANT, TRANS_SIM.D1_QUANT, INV_45_DIAS.QTD, INV_AEREO.QTD"	+ CRLF
    // Adiciona os group by de saida por mes
	cQrySug += cQryGroup // Adiciona os group by de saida por mes
	cQrySug += "HAVING (( "																																				+ CRLF
	cQrySug += "        (ROUND( ROUND( (NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0)) / TO_NUMBER('258'), 3) * TO_NUMBER('178'), 0)) "						+ CRLF
	cQrySug += "        - ( NVL(QTD_NOV.B2_QATU,0)+NVL(QTD_SIM.QTD_QATU,0) ) "																							+ CRLF
	cQrySug += "        - ( GREATEST(NVL(PEDCOM_NOV.C7_QUANT,0) + NVL(PEDCOM_SIM.C7_QUANT,0),0) + NVL(TRANS_NOV.D1_QUANT,0) + NVL(TRANS_SIM.D1_QUANT,0) ) "				+ CRLF
	cQrySug += "        + ( NVL(PEDVEN_NOV.VS3_QTDITE,0) + NVL(PEDVEN_SIM.VS3_QTDITE,0) ) "																				+ CRLF
	cQrySug += "        ) >= 1 ) " 																																		+ CRLF
	cQrySug += "        OR " 																																			+ CRLF
	cQrySug += "        ( ( "																																			+ CRLF
	cQrySug += "        NVL(SAIDA_NOV.VS3_QTDITE,0) + NVL(SAIDA_SIM.VS3_QTDITE,0) "																						+ CRLF // GAP585 - Se houver movimentacao nos ultimos 12 meses tambem aparece na sugestao de compra, solicitado pelo BI para poder calcular o kanban
	cQrySug += "        ) >= 1 ) " 																																		+ CRLF
    // Order By
	cQrySug += "ORDER BY "+cOrdem+" DESC "																																+ CRLF

	nStatus := TCSqlExec(cQrySug)

    If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

    (cAliasSai)->(DbGoTop())

	If (cAliasSai)->(Eof())

		MSGINFO("nao existem produtos para Sugerir Compras, com os parametros informados", "Atencao")
		Break

	EndIf

End Sequence

Return

/*{Protheus.doc} CalcDias
Retorna a quantidade de dias uteis entre duas datas
@type Function
@author Victor Gisoldi Matos
@since 13/12/2022
@obs 
	DateWorkDay(dDataIni, dDataFim, lSabados, lDomingos, lFeriados)
	Retorna a quantidade de dias uteis entre duas datas, considerando ou nao sÃ¡bados, domingos e feriados.
	Por padrÃ£o, sÃ¡bados e domingos sÃ£o considerados dias nao uteis, e feriados sÃ£o considerados
        dDataIni = Data inicial
        dDataFim = Data final
        lSabados = Se ira considerar sÃ¡bados (.T.) ou nao (.F.)
        lDomingos = Se ira considerar domingos (.T.) ou nao (.F.)
        lFeriados = Se ira considerar feriados (.T.) ou nao (.F.) - conforme a tabela 63 da SX5
    Retorno
        nDiasUteis = Retorna a quantidade de dias uteis
*/ 
Static Function CalcDias(dDataIni)

Local aAreaDias		:= FWGetArea()
Local dDataAtual	:= Date()
Local nDiasUteis	:= 0
 
//Busca quantos dias uteis ha no intervalo
nDiasUteis	:= DateWorkDay(dDataIni, dDataAtual)

FWRestArea(aAreaDias)

Return nDiasUteis

/*/{Protheus.doc} CalcMeses
    Calcula a quantidade de meses entre uma data passada e a data atual
    @type  Static Function
    @author Victor G. Matos
    @since 08/04/2025
    @version 1.0
    @param dDataIni, Date, Data inicial no passado
    @return nMeses, Numeric, Quantidade de meses entre dDataIni e a data atual
    @example nMeses := CalcMeses(CTOD("01/04/2024"))
/*/
Static Function CalcMeses(dDataIni)

Local aAreaMeses  := FWGetArea()         // Salva Area de trabalho atual
Local dDataAtual  := Date()              // Data atual do sistema
Local nAnoIni     := Year(dDataIni)      // Ano da data inicial
Local nMesIni     := Month(dDataIni)     // mes da data inicial
Local nAnoAtual   := Year(dDataAtual)    // Ano atual
Local nMesAtual   := Month(dDataAtual)   // mes atual
Local nMeses      := 0                   // Resultado da quantidade de meses

// Verifica se a data inicial ï¿½ valida e anterior ou igual Ã  data atual
If dDataIni > dDataAtual
    Return 0
EndIf

// Calcula a diferenca total de meses (incluindo o mes atual)
nMeses := (nAnoAtual - nAnoIni) * 12 + (nMesAtual - nMesIni) + 1

FWRestArea(aAreaMeses)

Return Max(nMeses, 0) // Garante que o retorno seja sempre 0 ou maior

/*/{Protheus.doc} ProcCom
    Procura as datas de entrega dos Pedidos de compras. SC7->C7_DATPRF
    @type  Static Function
    @author Victor Gisoldi Matos
    @since 18/12/2024
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function ProcCom(_oSay)

Local cPrdCom	:= AllTrim((cAliasSai)->B1_COD)	// Obtem o Codigo do produto posicionado
Local cTitCom	:= "Pedidos de Compra - Produto: " + cPrdCom // SC7->C7_DATPRF
Local oColCom

Local aBrwCom	:= {}
Local oBrwCom
Local cAliasComp := GetNextAlias()
    
Local cQryCom	:= ""
Local cTblCom	:= ""
Local nPosCom	:= 0
Local aCpsCom	:= {}
Local aStrCom	:= {}
Local oTblCom	:= Nil

Begin Sequence

    // Verifica se ha um produto posicionado
    If Empty(cPrdCom)
        MsgStop("Nenhum produto esta selecionado no momento.", "Atencao")
        Return
    EndIf

	//_nPeriodo	:= DtoS(_aRet[8])	// Busca pedidos Ate a data...

	If !Empty(cAliasComp) .And. Select((cAliasComp)) <> 0

		(cAliasComp)->(DbCloseArea())
		Ferase(cAliasComp+GetDBExtension())

	Endif

	aCpsCom := {}
    // Define os campos para o browse
	//			  { Alias[1] , Campo[2]		, Tipo[3]					, Titulo[4]						, Tamanho[5]				, Decimal[6] 				, Pict[7]	, Browse[8]	}
	Aadd(aCpsCom, { ""		 , "PRODUTO"	, TamSx3("B1_COD")[3]		, "Produto"						, TamSx3("B1_COD")[1]		, TamSx3("B1_COD")[2]		,			, .T.		})	// [1] Produto
	Aadd(aCpsCom, { ""		 , "NUM_PEDIMP"	, TamSx3("C7_NUMIMP")[3]	, "N P.O."						, TamSx3("C7_NUMIMP")[1]	, TamSx3("C7_NUMIMP")[2]	,			, .T.		})	// [2] Numero Pedido Importacao
	Aadd(aCpsCom, { ""		 , "MODAL"		, "C"						, "Modal"						, 8							, 0							,			, .T.		})	// [3] Modal
	Aadd(aCpsCom, { ""		 , "NUM_PEDCOM"	, TamSx3("C7_NUM")[3]		, "N Pedido de Compra"			, TamSx3("C7_NUM")[1]		, TamSx3("C7_NUM")[2]		,			, .T.		})	// [4] N Pedido Compra
	Aadd(aCpsCom, { ""		 , "EMISSAO_PE" , "C"						, "Emissao Pedido de Compra"	, 10						, 0							,			, .T.		})	// [5] Data Emissao Pedido Compra
	Aadd(aCpsCom, { ""		 , "DATALIB"	, "C"						, "Aprovacao Pedido de Compra"	, 10						, 0							,			, .T.		})	// [6] Data Entrega
	Aadd(aCpsCom, { ""		 , "QTD_PEDCOM"	, TamSx3("C7_QUANT")[3]		, "Quantidade Pedido de Compra"	, TamSx3("C7_QUANT")[1]		, TamSx3("C7_QUANT")[2]		,			, .T.		})	// [7] Qtd Pedido Compra
	Aadd(aCpsCom, { ""		 , "QTD_JA_ENT"	, TamSx3("C7_QUJE")[3]		, "Quantidade Entregue"			, TamSx3("C7_QUJE")[1]		, TamSx3("C7_QUJE")[2]		,			, .T.		})	// [8] Qtd Ja Entregue

	// Criar outra tela para mostrar os dados de importacao
//	Aadd(aCpsCom, {	""		 , "INVOICE"	, TamSx3("EW4_INVOIC")[3]	, "Invoice"						, TamSx3("EW4_INVOIC")[1]	, TamSx3("EW4_INVOIC")[2]	,			, .T.		})	// [9] Invoice
//	Aadd(aCpsCom, { ""		 , "ETD"		, "C"						, "ETD"							, 10						, 0							,			, .T.		})	// [10] ETD
//	Aadd(aCpsCom, { ""		 , "ETA"		, "C"						, "ETA"							, 10						, 0							,			, .T.		})	// [11] ETA

	aBrwCom	:= {}	// Apresenta no Browse
	aStrCom	:= {}	// Estrutura do Banco

    For nPosCom := 1 To Len(aCpsCom)

		If aCpsCom[nPosCom,Len(aCpsCom[nPosCom])]	//Valida se a coluna ira para o Browse

            Aadd(aBrwCom,{	aCpsCom[nPosCom,4],;	//titulo
                            aCpsCom[nPosCom,2],;	//campo
                            aCpsCom[nPosCom,3],;	//tipo
                            aCpsCom[nPosCom,5],;	//tamanho    
                            aCpsCom[nPosCom,6],;	//decimal
                            aCpsCom[nPosCom,7],;	//pict
                            "";						//Combo
                        })

        Endif

        Aadd(aStrCom, { aCpsCom[nPosCom,02], aCpsCom[nPosCom,03], aCpsCom[nPosCom,05], aCpsCom[nPosCom,06] })

    Next

    // Cria uma tabela temporaria para o alias
    oTblCom := FWTemporaryTable():New()
    oTblCom:SetFields(aStrCom)
    oTblCom:Create()
    cAliasComp := oTblCom:GetAlias()

	cTblCom := oTblCom:GetRealName()

	// Carrega campos da tabela temporaria
    cQryCom := " INSERT INTO "+cTblCom+"	"								+ (Chr(13)+Chr(10))
    cQryCom += "("
    For nPosCom := 01 To Len(aStrCom)
        cQryCom += aStrCom[nPosCom,1]
		If nPosCom < Len(aStrCom)
			cQryCom += ", "
		EndIf
    NEXT nPosCom
    cQryCom += ") "																							+ CRLF	
    // Monta a consulta SQL para buscar o historico de vendas
    cQryCom += "SELECT "																					+ CRLF
    cQryCom += "SC7.C7_PRODUTO                                                          AS PRODUTO, "		+ CRLF // [1] Produto
    cQryCom += "NVL(SC7.C7_NUMIMP, ' ')                                                 AS NUM_PEDIMP, "	+ CRLF // [2] Numero Pedido Importacao
    cQryCom += "CASE "																						+ CRLF // [3] Modal
    cQryCom += "    WHEN SW2.W2_TIPO_EM = 'M' THEN 'Maritimo' "												+ CRLF // [3] Modal
    cQryCom += "    WHEN SW2.W2_TIPO_EM = 'A' THEN 'Aereo' "												+ CRLF // [3] Modal
    cQryCom += "    ELSE ' ' "																				+ CRLF // [3] Modal
    cQryCom += "END                                                                     AS MODAL, "			+ CRLF // [3] Modal
    cQryCom += "SC7.C7_NUM                                                              AS NUM_PEDCOM, "	+ CRLF // [4] N Pedido Compra
    cQryCom += "TO_CHAR(TO_DATE(SC7.C7_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY')               AS EMISSAO_PE, "	+ CRLF // [5] Data Emissao Pedido Compra
    cQryCom += "CASE "																						+ CRLF
    cQryCom += "  WHEN LENGTH(TRIM(SCR.CR_DATALIB)) = 8 "													+ CRLF
    cQryCom += "    THEN TO_CHAR(TO_DATE(TRIM(SCR.CR_DATALIB), 'YYYYMMDD'), 'DD/MM/YYYY') "					+ CRLF
    cQryCom += "  ELSE ' ' "																				+ CRLF
    cQryCom += "END                                                                     AS DATALIB, "		+ CRLF // [6] Data Liberacao Pedido
    cQryCom += "SC7.C7_QUANT                                                            AS QTD_PEDCOM, "	+ CRLF // [7] Qtd Pedido Compra
    cQryCom += "SC7.C7_QUJE                                                             AS QTD_JA_ENT "		+ CRLF // [8] Qtd Ja Entregue
//    cQryCom += "NVL(EW4.EW4_INVOIC, ' ')                                                AS INVOICE, "		+ CRLF // [9] Invoice
//    cQryCom += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETD,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETD, "			+ CRLF // [10] ETD
//    cQryCom += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETA,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETA "			+ CRLF // [11] ETA
    cQryCom += "FROM " + RetSqlName("SC7") + " SC7 "														+ CRLF
    cQryCom += "    LEFT JOIN "																				+ CRLF
    cQryCom += "        ( "																					+ CRLF
    cQryCom += "            SELECT CR_NUM, MAX(CR_DATALIB) AS CR_DATALIB "									+ CRLF
    cQryCom += "            FROM " + RetSqlName("SCR") + " "												+ CRLF
    cQryCom += "            WHERE CR_FILIAL = '" + FwXFilial("SCR") + "' "									+ CRLF
    cQryCom += "                AND D_E_L_E_T_ = ' ' "														+ CRLF
    cQryCom += "            GROUP BY CR_NUM "																+ CRLF
    cQryCom += "        ) SCR "																				+ CRLF
    cQryCom += "        ON SCR.CR_NUM = SC7.C7_NUM "														+ CRLF
    cQryCom += "    LEFT JOIN " + RetSqlName("SW2") + " SW2 "												+ CRLF
    cQryCom += "        ON SW2.W2_FILIAL = '" + FwXFilial("SW2") + "' "										+ CRLF
    cQryCom += "        AND SW2.W2_PO_NUM = SC7.C7_NUMIMP "													+ CRLF
    cQryCom += "        AND SW2.D_E_L_E_T_ = ' ' "															+ CRLF
//    cQryCom += "    LEFT JOIN " + RetSqlName("SW6") + " SW6 "												+ CRLF
//    cQryCom += "        ON SW6.W6_FILIAL = '" + FwXFilial("SW6") + "' "									+ CRLF
//    cQryCom += "        AND SW6.W6_PO_NUM = SC7.C7_NUMIMP "												+ CRLF
//    cQryCom += "        AND SW6.D_E_L_E_T_ = ' ' "														+ CRLF
//    cQryCom += "    LEFT JOIN " + RetSqlName("EW4") + " EW4 "												+ CRLF
//    cQryCom += "        ON EW4.EW4_FILIAL = '" + FwXFilial("EW4") + "' "									+ CRLF
//    cQryCom += "        AND EW4.EW4_HAWB = SW6.W6_HAWB "													+ CRLF
//    cQryCom += "        AND EW4.D_E_L_E_T_ = ' ' "														+ CRLF
    cQryCom += "WHERE   SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "										+ CRLF
	cQryCom += "    AND ( SC7.C7_QUANT - SC7.C7_QUJE ) > 0 "												+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQryCom += "    AND SC7.C7_QTDACLA  = 0 "																+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQryCom += "    AND SC7.C7_CONAPRO <> 'B' "															+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
    cQryCom += "    AND SC7.C7_TIPO = 1 "																	+ CRLF
    cQryCom += "    AND SC7.C7_RESIDUO = ' ' "																+ CRLF
    cQryCom += "    AND SC7.C7_PRODUTO = '" + cPrdCom + "' "												+ CRLF
    cQryCom += "    AND SC7.D_E_L_E_T_ = ' ' "																+ CRLF
    cQryCom += "ORDER BY SC7.C7_NUM "																		+ CRLF

	nStatus := TCSqlExec(cQryCom)

	If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

	(cAliasComp)->(DbGoTop())

	If (cAliasComp)->(Eof())

		MSGINFO("nao existem Pedidos de Compra em aberto para o produto informado", "Atencao")
		Break

	EndIf

    // Cria o browse para exibir o historico de vendas
    oBrwCom := FWMBrowse():New()
    oBrwCom:SetAlias(cAliasComp)
    oBrwCom:SetDescription(cTitCom)

	// Adiciona as colunas ao browse
	For nPosCom := 1 To Len(aBrwCom)

		_xValor := aBrwCom[nPosCom,2]
		oColCom := FWBrwColumn():New()
		oColCom:SetData(&("{ ||" + _xValor + " }"))
		oColCom:SetTitle(aBrwCom[nPosCom,1])
		oColCom:SetSize(aBrwCom[nPosCom,4])
		oColCom:SetDecimal(aBrwCom[nPosCom,5])
		oColCom:SetPicture(aBrwCom[nPosCom,6])
		oColCom:SetEdit(.T.)
		oColCom:nAlign := 0 // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
		oBrwCom:SetColumns({oColCom})

	Next

    // Configuracoes adicionais do browse
    oBrwCom:DisableDetails()
    oBrwCom:SetAmbiente(.F.)
    oBrwCom:SetWalkThru(.F.)
    oBrwCom:ForceQuitButton()

	// Adiciona o Botao "Fechar" que simula a tecla ESC (ou Enter sobre o Botao Sair)
	oBrwCom:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	//oBrwCom:AddButton("Invoices"  	, { || FwMsgRun(,{ | _oSay | ProcInv( @_oSay, cPrdCom) } , "Localizando Invoices", "Aguarde..."	)  },,,, .F., 2 )
	oBrwCom:AddButton("Invoices"  	, { || FwMsgRun(,{ | _oSay | U_ZPECF027(cPrdCom) } , "Localizando Invoices", "Aguarde..."	)  },,,, .F., 2 )

	// Ativa o browse
	oBrwCom:Activate()

End Sequence

Return

/*/{Protheus.doc} ProcInv
	Procura as Invoices dos Pedidos de compras.
	@type  Static Function
	@author Victor Gisoldi Matos
	@since 01/09/2025
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ProcInv(_oSay, cPrdCom)
	
Local cPrdInv	:= cPrdCom
Local cTitInv	:= "Invoices - Produto: " + cPrdInv
Local oColInv

Local aBrowInv	:= {}
Local oBrowseInv
Local cAliasInv := GetNextAlias()
    
Local cQryInv	:= ""
Local cTblInv	:= ""
Local nPosInv	:= 0
Local aCpsInv	:= {}
Local aStrInv	:= {}
Local oTblInv	:= Nil

Begin Sequence

    // Verifica se ha um produto posicionado
    If Empty(cPrdInv)
        MsgStop("Nenhum produto esta selecionado no momento.", "Atencao")
        Return
    EndIf

	//_nPeriodo	:= DtoS(_aRet[8])	// Busca pedidos Ate a data...

	If !Empty(cAliasInv) .And. Select((cAliasInv)) <> 0

		(cAliasInv)->(DbCloseArea())
		Ferase(cAliasInv+GetDBExtension())

	Endif

	aCpsInv := {}
    // Define os campos para o browse
	//			  { Alias[1] , Campo[2]		, Tipo[3]					, Titulo[4]						, Tamanho[5]				, Decimal[6] 				, Pict[7]	, Browse[8]	}
	Aadd(aCpsInv, { ""		 , "PRODUTO"	, TamSx3("B1_COD")[3]		, "Produto"						, TamSx3("B1_COD")[1]		, TamSx3("B1_COD")[2]		,			, .F.		})	// [1] Produto						
	Aadd(aCpsInv, { ""		 , "NUM_PEDIMP"	, TamSx3("C7_NUMIMP")[3]	, "N P.O."						, TamSx3("C7_NUMIMP")[1]	, TamSx3("C7_NUMIMP")[2]	,			, .T.		})	// [2] Numero Pedido Importacao		
	Aadd(aCpsInv, { ""		 , "EMISSAO_PE" , "C"						, "Emissao Pedido de Compra"	, 10						, 0							,			, .T.		})	// [3] Data Emissao Pedido Compra	
	Aadd(aCpsInv, { ""		 , "MODAL"		, "C"						, "Modal"						, 8							, 0							,			, .T.		})	// [4] Modal							
	Aadd(aCpsInv, {	""		 , "INVOICE"	, TamSx3("EW4_INVOIC")[3]	, "Invoice"						, TamSx3("EW4_INVOIC")[1]	, TamSx3("EW4_INVOIC")[2]	,			, .T.		})	// [5] Invoice						
	Aadd(aCpsInv, { ""		 , "ETD"		, "C"						, "ETD (Embarque)"				, 10						, 0							,			, .T.		})	// [6] ETD							
	Aadd(aCpsInv, { ""		 , "ETA"		, "C"						, "ETA (Porto)"					, 10						, 0							,			, .T.		})	// [7] ETA							

	aBrowInv	:= {}	// Apresenta no Browse
	aStrInv		:= {}	// Estrutura do Banco

    For nPosInv := 1 To Len(aCpsInv)

		If aCpsInv[nPosInv,Len(aCpsInv[nPosInv])]	//Valida se a coluna ira para o Browse

            Aadd(aBrowInv,{ aCpsInv[nPosInv,4],;		//titulo
                            aCpsInv[nPosInv,2],;	//campo
                            aCpsInv[nPosInv,3],;	//tipo
                            aCpsInv[nPosInv,5],;	//tamanho    
                            aCpsInv[nPosInv,6],;	//decimal
                            aCpsInv[nPosInv,7],;	//pict
                            "";					//Combo
                        })

        Endif

        Aadd(aStrInv, { aCpsInv[nPosInv,02], aCpsInv[nPosInv,03], aCpsInv[nPosInv,05], aCpsInv[nPosInv,06] })

    Next

    // Cria uma tabela temporaria para o alias
    oTblInv := FWTemporaryTable():New()
    oTblInv:SetFields(aStrInv)
    oTblInv:Create()
    cAliasInv := oTblInv:GetAlias()

	cTblInv := oTblInv:GetRealName()

	// Carrega campos da tabela temporaria
    cQryInv := " INSERT INTO "+cTblInv+"	"								+ (Chr(13)+Chr(10))
    cQryInv += "("
    For nPosInv := 01 To Len(aStrInv)
        cQryInv += aStrInv[nPosInv,1]
		If nPosInv < Len(aStrInv)
			cQryInv += ", "
		EndIf
    NEXT nPosInv
    cQryInv += ") "																							+ CRLF	
    // Monta a consulta SQL para buscar o historico de vendas
    cQryInv += "SELECT "																					+ CRLF
    cQryInv += "SC7.C7_PRODUTO                                                          AS PRODUTO, "		+ CRLF // [1] Produto
    cQryInv += "NVL(SC7.C7_NUMIMP, ' ')                                                 AS NUM_PEDIMP, "	+ CRLF // [2] Numero Pedido Importacao
    cQryInv += "TO_CHAR(TO_DATE(SC7.C7_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY')			    AS EMISSAO_PE, "	+ CRLF // [3] Data Emissao Pedido Compra
    cQryInv += "CASE "																						+ CRLF // [4] Modal
    cQryInv += "    WHEN SW2.W2_TIPO_EM = 'M' THEN 'Maritimo' "												+ CRLF // [4] Modal
    cQryInv += "    WHEN SW2.W2_TIPO_EM = 'A' THEN 'Aereo' "												+ CRLF // [4] Modal
    cQryInv += "    ELSE ' ' "																				+ CRLF // [4] Modal
    cQryInv += "END                                                                     AS MODAL, "			+ CRLF // [4] Modal
    cQryInv += "NVL(EW4.EW4_INVOIC, ' ')                                                AS INVOICE, "		+ CRLF // [5] Invoice
    cQryInv += "CASE "																						+ CRLF
    cQryInv += "  WHEN LENGTH(TRIM(SW6.W6_DT_ETD)) = 8 "													+ CRLF
    cQryInv += "    THEN TO_CHAR(TO_DATE(TRIM(SW6.W6_DT_ETD), 'YYYYMMDD'), 'DD/MM/YYYY') "					+ CRLF
    cQryInv += "  ELSE ' ' "																				+ CRLF
    cQryInv += "END                                                                     AS ETD, "			+ CRLF // [6] ETD
    cQryInv += "CASE "																						+ CRLF
    cQryInv += "  WHEN LENGTH(TRIM(SW6.W6_DT_ETA)) = 8 "													+ CRLF
    cQryInv += "    THEN TO_CHAR(TO_DATE(TRIM(SW6.W6_DT_ETA), 'YYYYMMDD'), 'DD/MM/YYYY') "					+ CRLF
    cQryInv += "  ELSE ' ' "																				+ CRLF
    cQryInv += "END                                                                     AS ETA "			+ CRLF // [7] ETA
    cQryInv += "FROM " + RetSqlName("SC7") + " SC7 "														+ CRLF
    cQryInv += "    LEFT JOIN "																				+ CRLF
    cQryInv += "        ( "																					+ CRLF
    cQryInv += "            SELECT CR_NUM, MAX(CR_DATALIB) AS CR_DATALIB "									+ CRLF
    cQryInv += "            FROM " + RetSqlName("SCR") + " "												+ CRLF
    cQryInv += "            WHERE CR_FILIAL = '" + FwXFilial("SCR") + "' "									+ CRLF
    cQryInv += "                AND D_E_L_E_T_ = ' ' "														+ CRLF
    cQryInv += "            GROUP BY CR_NUM "																+ CRLF
    cQryInv += "        ) SCR "																				+ CRLF
    cQryInv += "        ON SCR.CR_NUM = SC7.C7_NUM "														+ CRLF
    cQryInv += "    LEFT JOIN " + RetSqlName("SW2") + " SW2 "												+ CRLF
    cQryInv += "        ON SW2.W2_FILIAL = '" + FwXFilial("SW2") + "' "										+ CRLF
    cQryInv += "        AND SW2.W2_PO_NUM = SC7.C7_NUMIMP "													+ CRLF
    cQryInv += "        AND SW2.D_E_L_E_T_ = ' ' "															+ CRLF
    cQryInv += "    LEFT JOIN " + RetSqlName("SW6") + " SW6 "												+ CRLF
    cQryInv += "        ON SW6.W6_FILIAL = '" + FwXFilial("SW6") + "' "										+ CRLF
    cQryInv += "        AND SW6.W6_PO_NUM = SC7.C7_NUMIMP "													+ CRLF
    cQryInv += "        AND SW6.D_E_L_E_T_ = ' ' "															+ CRLF
    cQryInv += "    LEFT JOIN " + RetSqlName("EW4") + " EW4 "												+ CRLF
    cQryInv += "        ON EW4.EW4_FILIAL = '" + FwXFilial("EW4") + "' "									+ CRLF
    cQryInv += "        AND EW4.EW4_HAWB = SW6.W6_HAWB "													+ CRLF
    cQryInv += "        AND EW4.D_E_L_E_T_ = ' ' "															+ CRLF
    cQryInv += "WHERE   SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "										+ CRLF
	cQryInv += "    AND ( SC7.C7_QUANT - SC7.C7_QUJE ) > 0 "												+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQryInv += "    AND SC7.C7_QTDACLA  = 0 "																+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
	//cQryInv += "    AND SC7.C7_CONAPRO <> 'B' "															+ CRLF // GAP701 - Considerar todos os pedidos, mesmo que ainda não foram aprovados
    cQryInv += "    AND SC7.C7_TIPO = 1 "																	+ CRLF
    cQryInv += "    AND SC7.C7_RESIDUO = ' ' "																+ CRLF
    cQryInv += "    AND SC7.C7_PRODUTO = '" + cPrdInv + "' "												+ CRLF
    cQryInv += "    AND SC7.D_E_L_E_T_ = ' ' "																+ CRLF
    cQryInv += "ORDER BY SC7.C7_NUM "																		+ CRLF

	nStatus := TCSqlExec(cQryInv)

	If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

	(cAliasInv)->(DbGoTop())

	If (cAliasInv)->(Eof())

		MSGINFO("nao existem Invoices para o produto informado", "Atencao")
		Break

	EndIf

    // Cria o browse para exibir o historico de vendas
    oBrowseInv := FWMBrowse():New()
    oBrowseInv:SetAlias(cAliasInv)
    oBrowseInv:SetDescription(cTitInv)

	// Adiciona as colunas ao browse
	For nPosInv := 1 To Len(aBrowInv)

		_xValor := aBrowInv[nPosInv,2]
		oColInv := FWBrwColumn():New()
		oColInv:SetData(&("{ ||" + _xValor + " }"))
		oColInv:SetTitle(aBrowInv[nPosInv,1])
		oColInv:SetSize(aBrowInv[nPosInv,4])
		oColInv:SetDecimal(aBrowInv[nPosInv,5])
		oColInv:SetPicture(aBrowInv[nPosInv,6])
		oColInv:SetEdit(.T.)
		oColInv:nAlign := 0 // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
		oBrowseInv:SetColumns({oColInv})

	Next

    // Configuracoes adicionais do browse
    oBrowseInv:DisableDetails()
    oBrowseInv:SetAmbiente(.F.)
    oBrowseInv:SetWalkThru(.F.)
    oBrowseInv:ForceQuitButton()

	// Adiciona o Botao "Fechar" que simula a tecla ESC (ou Enter sobre o Botao Sair)
	oBrowseInv:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	//oBrowseInv:AddButton("Invoices"  	, { || FwMsgRun(,{ | _oSay | ProcInv( @_oSay, cProduto) } , "Localizando Invoices", "Aguarde..."	)  },,,, .F., 2 )

	// Ativa o browse
	oBrowseInv:Activate()

End Sequence

Return 

/*/{Protheus.doc} ProcSubmSug
	Atualiza a tabela ZZS com os produtos que foram submetidos para sugestão de compra.
	@type  Static Function
	@author user
	@since 19/08/2026
	@version version
	@param param_name, param_type, param_descr
	@return return_var, return_type, return_description
	@example
	(examples)
	@see (links_or_references)
/*/
Static Function ProcSubmSug(cAliasSai)

Local nRec       := 0
Local nIncluidos := 0
//Local nAlterados := 0
//Local cCodigo    := ""
Local cDelete    := ""
Local cPCodDe	:= ""
Local cPCodAte := ""
Local cPMarca	:= ""
Local cPGrupo	:= ""
Local nPDDCob	:= 0
Local nPTTMar	:= 0
Local nPTTAer	:= 0
Local dPRetro	:= 0
Local cPTempo	:= ""
Local cPOrdem	:= ""

Begin Sequence

	// Atribui os parametros nas respectivas variaveis
	cPCodDe		:= AllTrim(_aRet[01])
	cPCodAte	:= AllTrim(_aRet[02])
	cPMarca		:= AllTrim(_aRet[03])
	cPGrupo		:= AllTrim(_aRet[04])
	nPDDCob		:= _aRet[05]
	nPTTMar		:= _aRet[06]
	nPTTAer		:= _aRet[07]
	dPRetro		:= CToD(_aRet[08])
	cPTempo		:= AllTrim(_aRet[09])
	cPOrdem		:= AllTrim(_aRet[10])

	Do Case
		Case cPOrdem == "Em Pedido de Compras"
			cPOrdem := "ZZS_PEDCOM"
		Case cPOrdem == "Em Pedido de Venda"
			cPOrdem := "ZZS_PEDVEN"
		Case cPOrdem == "Sugestao de Compra Maritimo"
			cPOrdem := "ZZS_SUGMAR"
		Case cPOrdem == "Sugestao de Compra Aereo"
			cPOrdem := "ZZS_SUGAER"
	EndCase

	cDelete := "DELETE FROM " + RetSqlName("ZZS")
		
	If TcSqlExec(cDelete) < 0

		Help( ,, "Caoa",, TcSqlError() , 1, 0)
		break

	EndIf

	DbSelectArea("ZZS")
	DbSelectArea(cAliasSai)
	(cAliasSai)->(DbGoTop())

	While !(cAliasSai)->(Eof())

		/*
		// Código do produto vindo da tabela temporária
		cCodigo := AllTrim((cAliasSai)->B1_COD)

		ZZS->(DbSetOrder(1))

		// SE JÁ EXISTE -> ATUALIZA
		If ZZS->(DbSeek(cFilial + cCodigo))
		*/
			If RecLock("ZZS", .T.)

				// Atualiza os campos desejados
				ZZS->ZZS_FILIAL	:= FWxFilial("ZZS")
				ZZS->ZZS_COD 	:= AllTrim((cAliasSai)->B1_COD)
				ZZS_DESC  		:= AllTrim((cAliasSai)->B1_DESC)
				ZZS_TIPO  		:= AllTrim((cAliasSai)->B1_TIPO)
				ZZS_GRUPO 		:= AllTrim((cAliasSai)->B1_GRUPO)
				ZZS_NOME  		:= AllTrim((cAliasSai)->A2_NOME)
				ZZS_MARCA 		:= AllTrim((cAliasSai)->ZO_MARCA)
				ZZS_CURQTD		:= AllTrim((cAliasSai)->ZO_CURVQTD)
				ZZS_UM    		:= AllTrim((cAliasSai)->B1_UM)
				ZZS_PRCFOB		:= (cAliasSai)->B1_XPRCFOB
				ZZS_QATU  		:= (cAliasSai)->QTD_ATUAL
				ZZS_SAIDAS		:= (cAliasSai)->SAIDAS
				ZZS_MEDIA		:= (cAliasSai)->MEDIA
				ZZS_DMDMAR 		:= (cAliasSai)->DMD_MAR
				ZZS_DMDAER		:= (cAliasSai)->DMD_AERO
				ZZS_PEDCOM		:= (cAliasSai)->PEDCOM
				ZZS_TRANSP		:= (cAliasSai)->TRANSP
				ZZS_PEDVEN		:= (cAliasSai)->PEDVEN
				ZZS_ESTMES		:= (cAliasSai)->ESTMESES
				ZZS_SUGMAR		:= (cAliasSai)->SUGESMAR
				ZZS_VLRMAR		:= (cAliasSai)->VLRSGMAR
				ZZS_SUGAER		:= (cAliasSai)->SUGESAER
				ZZS_VLRAER		:= (cAliasSai)->VLRSGAER
				ZZS_MES01		:= (cAliasSai)->MES01
				ZZS_MES02		:= (cAliasSai)->MES02
				ZZS_MES03		:= (cAliasSai)->MES03
				ZZS_MES04		:= (cAliasSai)->MES04
				ZZS_MES05		:= (cAliasSai)->MES05
				ZZS_MES06		:= (cAliasSai)->MES06
				ZZS_MES07		:= (cAliasSai)->MES07
				ZZS_MES08		:= (cAliasSai)->MES08
				ZZS_MES09		:= (cAliasSai)->MES09
				ZZS_MES10		:= (cAliasSai)->MES10
				ZZS_MES11		:= (cAliasSai)->MES11
				ZZS_MES12		:= (cAliasSai)->MES12
				ZZS_DATA  		:= Date()
				ZZS_HORA  		:= Time()
				ZZS_USER  		:= AllTrim(cUserName)
				ZZS_PCODDE		:= AllTrim(cPCodDe)
				ZZS_PCODAT		:= AllTrim(cPCodAte)
				ZZS_PMARCA		:= AllTrim(cPMarca)
				ZZS_PGRUPO		:= AllTrim(cPGrupo)
				ZZS_PDDCOB		:= nPDDCob
				ZZS_PTTMAR		:= nPTTMar
				ZZS_PTTAER		:= nPTTAer
				ZZS_PRETRO		:= dPRetro
				ZZS_PTEMPO		:= AllTrim(cPTempo)
				ZZS_PORDEM		:= AllTrim(cPOrdem)

				MsUnlock()

				nIncluidos++

			EndIf
		/*
		// NÃO EXISTE -> INCLUI
		Else

			If RecLock("ZZS", .T.)

				ZZS->ZZS_FILIAL := cFilial
				ZZS->ZZS_CODIGO := cCodigo

				// Outros campos da inclusão podem entrar aqui

				MsUnlock()

				nIncluidos++

			EndIf
		
		EndIf*/

		// Volta para a tabela temporária
		//DbSelectArea(cAliasSai)
		(cAliasSai)->(DbSkip())

		nRec++

	EndDo

	// Mensagem de resultado
	MsgInfo( ;
			"Processamento concluído!" + CRLF + CRLF + ;
			"Registros analisados : " + cValToChar(nRec) + CRLF + ;
			"Registros incluídos  : " + cValToChar(nIncluidos) )
			//"Registros atualizados: " + cValToChar(nAlterados);

End Sequence

Return 
