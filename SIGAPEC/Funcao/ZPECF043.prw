#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#include "totvs.ch"

Static oBrowse 		:= FWMBrowse():New()
Static oZPEC08Peca  := DMS_Peca():New()

/*/{Protheus.doc} ZPECF043
Rotina para o calculo da Sugestão de Compras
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
Static _aParam	 	:= {} // Parâmetros informados pelo usuário
Static cAliasSai	:= "" // Alias da tabela temporária de resultados
Static _cData 		:= "" // Data de referência

Begin Sequence

	// Executa tela de parâmetros e processamento principal
	If !ProcSuge( )

		Break // Sai do processamento caso usuário cancele ou haja erro

	Else

		// Seleciona a área de trabalho da tabela temporária
		DbSelectArea(cAliasSai)

		// Configurações do browse principal
		oBrowse:SetAlias(cAliasSai)
		oBrowse:SetDescription(cTitulo)

		// Cria as colunas do browse conforme estrutura definida em aBrow
		For nPos := 1 To Len(aBrow)

			_xValor := aBrow[nPos,2] // Nome do campo
			oColumn := FWBrwColumn():New()
			oColumn:SetData(&("{ ||" + _xValor + " }")) // Associa campo ao browse
			oColumn:SetTitle(aBrow[nPos,1])				// Título da coluna
			oColumn:SetSize(aBrow[nPos,4])				// Tamanho
			oColumn:SetDecimal(aBrow[nPos,5])			// Casas decimais
			oColumn:SetPicture(aBrow[nPos,6])			// Máscara
			oColumn:SetEdit(.F.)						// Permite edição (se necessário)
			oColumn:nAlign := 0 // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
			oBrowse:SetColumns({oColumn})

		Next

		// Configurações adicionais do browse
		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    

		// Botão para processar o calculo da sugestão de compras
		//oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Calculando Sugestão de Compras", "Aguarde..."	)  },,,, .F., 2 )
		// Botão para histórico de vendas
		oBrowse:AddButton("Pedidos de Compra"  	, { || FwMsgRun(,{ | _oSay | ProcCom( @_oSay) } , "Localizando Pedidos de Compra", "Aguarde..."	)  },,,, .F., 2 )
		oBrowse:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
		// Botão para produtos similares
		//oBrowse:AddButton("Similares"  	, { || FWMsgRun(,{ | _oSay | ZPECF30ITS() 		}, "Itens Relacionados"	, "Localizando"				) },,,, .F., 2 )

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

Local _aSays		:= {} // Mensagens exibidas na tela de parâmetros
Local _aButtons		:= {} // Botões da tela de parâmetros
Local _cTitle  	    := OemToAnsi("Sugestão de Compras")   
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
Local _dDia			:= ctod(Space(8))
Local _lRet			:= .T.
Local aOrdem		:= {'Em Pedido de Compras','Em Pedido de Venda','Sugestao de Compra Maritimo','Sugestao de Compra Aereo'} // Ordenacao da tabela

Static _aRet		:= {} // Parâmetros retornados pelo FormBatch

Begin Sequence

	//Garantir que o processamento seja unico
	_cChave	:= AllTrim(FWCodEmp())+"ZPECF043"

	If !LockByName(_cChave,.T.,.T.)  

		//tentar locar por 10 segundos caso não consiga não prosseguir
		_lRet := .F.

		For _nPos := 1 To 10

			Sleep( 3000 ) // Para o processamento por 3 segundos

			If LockByName("_cChave",.T.,.T.)

				_lRet := .T.

			EndIf

		Next	

		If !_lRet

			MSGINFO("Já existe um processamento em execução rotina ZPECF043, aguarde!", "[ZPECF043] - Atenção" )
			Break

		EndIf

	EndIf

	// Monta array de parâmetros para tela
	_aParam	 := {}
	aAdd( _aParam,	{1	,OemToAnsi("Produto de")				,_cCodProdDe	,"@!"				,".T."	,"SB1"	,".T."	,100	,.F.	}	) // [1]
	aAdd( _aParam,	{1	,OemToAnsi("Produto ate")				,_cCodProdAte	,"@!"				,".T."	,"SB1"	,".T."	,100	,.F.	}	) // [2]
	aAdd( _aParam,	{1	,OemToAnsi("Marca")						,_cMarca		,"@!"				,".T."	,"VE1"	,".T."	,100	,.F.	}	) // [3]
	aAdd( _aParam,	{1	,OemToAnsi("Grupo")						,_cGrupo		,"@!"				,".T."	,"SBM"	,".T."	,100	,.F.	}	) // [4]
	aAdd( _aParam,	{1	,OemToAnsi("Dias de Cobertura")			,nDDCober		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	) // [5]
	aAdd( _aParam,	{1	,OemToAnsi("Transit Time Maritimo")		,nTTimeM		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	) // [6]
	aAdd( _aParam,	{1	,OemToAnsi("Transit Time Aereo")		,nTTimeA		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	) // [7]
	aAdd( _aParam,	{1	,OemToAnsi("Retroagir até o dia")		,_dDia			,"@D"				,".T."	,	    ,".T."	,100	,.T.	}	) // [8]
	aAdd( _aParam,	{2	,OemToAnsi("Media por DIAS ou MESES")	,cCombo			,{"DIAS","MESES"}	, 090	, ".T."	, .T.					}	) // [9]
	aAdd( _aParam,	{2	,OemToAnsi("Ordena por: ")				,cCombo2		,aOrdem				, 090	, ".T."	, .T.					}	) // [10]

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem como objetivo o Cacular a Sugestão de Compras,"	)	) 
	aAdd(_aSays,OemToAnsi("conforme definição dos Parametros."									)	) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZPECF043",.T.,.T.)	}	}	) // 1- Ok / 2- Cancelar / 3- Excluir / 4- Incluir / 5- Param.

	// Exibe tela de parâmetros
	FormBatch( _cTitle, _aSays, _aButtons )

	If _nRet <> 1

		_lRet := .F.
		Break

	Endif

	If Len(_aRet) == 0 // Caso não tenha sido selecionado nenhum parâmtero (Necessario ao menos abrir a lista dos parametros e confirmar)

		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Necessário informar os parâmetros"),4,1) 
		_lRet := .F.  
		Break 

	Endif

	_cCodProdDe		:= _aRet[1]
	_cCodProdAte	:= _aRet[2]
	_cMarca			:= _aRet[3]
	_cGrupo			:= _aRet[4]
	_cMeses			:= DtoS(_aRet[8])

	SB1->(DbSetOrder(1))
	
	If !Empty(_cCodProdDe) .And. !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdDe))

		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Produto "+AllTrim(_cCodProdDe)+" não cadastrado"),4,1) 
		_lRet := .F.  
		Break 

	Endif

	If !Empty(_cCodProdAte) .And. AllTrim(_cCodProdAte) <> Replicate("Z",Len(AllTrim(_cCodProdAte))) 

		If !SB1->(DbSeek(FwXFilial("SB1")+_cCodProdAte))

			Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Produto "+AllTrim(_cCodProdAte)+" não cadastrado"),4,1) 
			_lRet := .F.  
			Break 

		Endif

	Endif

	VE1->(DbSetOrder(1))
	
	If !Empty(_cMarca) .And. !VE1->(DbSeek(FwXFilial("VE1")+_cMarca))

		Help( , ,OemToAnsi("Atenção"),,OemToAnsi("Código Marca "+AllTrim(_cMarca)+" não cadastrada"),4,1)
		_lRet := .F.   
		Break 

	Endif 

	If Empty(_cMeses)

		MSGINFO("Necessário informar a data de referencia", "Atenção")
		_lRet := .F.
		Break

	Endif

	// Executa processamento principal em tela de aguarde
	FwMsgRun(,{ |_oSay| BusDad(_aRet, @_oSay ) }, "Processando a Sugestão de Compras", "Aguarde...")  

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
Local cQrySai		:= ""
Local cTable		:= ""
Local _cCodProdDe	:= ""
Local _cCodProdAte	:= ""
Local _cMarca		:= ""
Local _cGrupo		:= ""
Local cCobM			:= ""	// Dias de Cobertura + Transit Time (Maritimo)
Local cCobA			:= ""	// Dias de Cobertura + Transit Time (Aereo)
Local cOrdem		:= ""
Local nMeses		:= cValToChar(CalcMeses(_aRet[8]))	// Calculo dos meses	
Local dHoje     	:= Date()
Local nCampMes  	:= 0 // Contador de meses para criar os campos dinamicamente
Local dMesRef   	:= dHoje
Local cNomeCampo	:= ""
Local cQrySaiMes 	:= ""
Local cQrySlct		:= ""
Local cQryJoin		:= ""
Local cQryGroup		:= ""

Static _nPeriodo		:= 0
Static _cMedidaTempo	:= ""	// {"DIAS","MESES"}

Begin Sequence

	// Atribui os parametros nas respectivas variaveis
	_cCodProdDe		:= _aRet[1]
	_cCodProdAte	:= _aRet[2]
	_cMarca			:= _aRet[3]
	_cGrupo			:= _aRet[4]
	nDDCober		:= _aRet[5]
	nTTimeM			:= _aRet[6]
	nTTimeA			:= _aRet[7]
	_cData			:= DtoS(_aRet[8])
	_cMedidaTempo	:= _aRet[9]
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

		_nPeriodo	:= cValToChar(CalcDias(_aRet[8]))	// Calculo dos dias uteis

		// Mantém cálculo em dias
    	cCobM := cValToChar(nDDCober + nTTimeM)	// Dias de Cobertura + Transit Time (Maritimo)
    	cCobA := cValToChar(nDDCober + nTTimeA)	// Dias de Cobertura + Transit Time (Aereo)

	Else

		_nPeriodo	:= cValToChar(CalcMeses(_aRet[8]))	// Calculo dos meses
		
		// Converte dias para meses (aproximação: 1 mês = 30 dias)
    	cCobM := cValToChar((nDDCober + nTTimeM) / 30)	// Dias de Cobertura + Transit Time (Maritimo)
    	cCobA := cValToChar((nDDCober + nTTimeA) / 30)	// Dias de Cobertura + Transit Time (Aereo)

	EndIf

	If !Empty(cAliasSai) .And. Select((cAliasSai)) <> 0

		(cAliasSai)->(DbCloseArea())
		Ferase(cAliasSai+GetDBExtension())

	Endif

    aCampos := {}
	// Campos utilizados na consulta e no Browse
	//			   { Alias	, Campo			, Tipo	, Titulo		 														, Tamanho	, Decimal	, Pict 				   	, Browse	}
    Aadd( aCampos, { "SB1"	, "B1_COD"  	, "C"  	, "Produto"	 															, 23	  	, 0			, "@!" 				   	, .T.		})	// [1] Cod Produto
    Aadd( aCampos, { "SB1"	, "B1_DESC"  	, "C"  	, "Descricao" 															, 60	  	, 0			, "@!" 				   	, .T.		})	// [2] Descri Produto
    Aadd( aCampos, { "SB1"	, "B1_TIPO"  	, "C"  	, "Tipo"		 														, 2	   	  	, 0			, "@!" 				   	, .T.		})	// [3] Tipo Produto
	Aadd( aCampos, { "SB1"	, "B1_GRUPO"	, "C"  	, "Grupo"	 															, 4	   	  	, 0			, "@!" 				   	, .T.		})	// [4] Grupo
	Aadd( aCampos, { "SA2"  , "A2_NOME"		, "C"	, "Fornecedor"	 														, 50	   	, 0			, "@!" 				   	, .T.		})	// [5] Fornecedor
	Aadd( aCampos, { "SZO"	, "ZO_MARCA"	, "C"  	, "Marca"	 															, 3	   	  	, 0			,					   	, .T. 		})	// [6] Marca
	Aadd( aCampos, { "SZO"	, "ZO_CURVQTD"	, "C"  	, "Curva"	 															, 1	   	  	, 0			,					   	, .T.		})	// [7] Curva
    Aadd( aCampos, { "SB1"	, "B1_UM"   	, "C"  	, "Unidade"	 															, 2	   	  	, 0			,					   	, .T. 		})	// [8] Unidade de Medida
	Aadd( aCampos, { "SB1"	, "B1_XPRCFOB"	, "N"  	, "Preco FOB"															, 15	  	, 5			, "@E 999,999,999.99999", .T. 		})	// [9] Quantidade Atual
	Aadd( aCampos, { ""	 	, "QTD_ATUAL"  	, "N"  	, "Saldo Atual"															, 13	  	, 0			, 						, .T. 		})	// [10] Quantidade Atual
	Aadd( aCampos, { ""		, "SAIDAS"  	, "N"  	, "Saidas no Periodo ("+_nPeriodo+" "+Capital(_cMedidaTempo)+")"		, 13	  	, 0			, 						, .T. 		})	// [11] Quantidade Saida
	Aadd( aCampos, { ""	 	, "MEDIA"  		, "N"  	, "Media Venda no Periodo ("+_nPeriodo+" "+Capital(_cMedidaTempo)+")"	, 13	  	, 0			, 						, .T. 		})	// [12] Media Diaria
	Aadd( aCampos, { ""	 	, "DMD_MAR"		, "N"  	, "Projecao Maritima no Periodo"										, 13	  	, 0			, 						, .T. 		})	// [13] Demanda Maritimo
	Aadd( aCampos, { ""	 	, "DMD_AERO"	, "N"  	, "Projecao Aerea no Periodo"											, 13	  	, 0			, 						, .T. 		})	// [14] Demanda Aereo
	Aadd( aCampos, { ""	 	, "PEDCOM"		, "N"  	, "Em Pedido de Compras"												, 13	  	, 0			, 						, .T. 		})	// [15] Pedido de Compras
	Aadd( aCampos, { ""	 	, "PEDVEN"		, "N"  	, "B.O. Pedido de Venda"												, 13	  	, 0			, 						, .T. 		})	// [16] Pedido de Vendas
	Aadd( aCampos, { ""		, "ESTMESES"	, "N"  	, "Meses de Estoque Atual (MOS)"										, 13	  	, 0			,						, .T. 		})	// [17] Meses de estoque com a quantidade atual -> (QTD ATUAL + PEDCOM) / (SAIDA / MESES) = MESES DE ESTOQUE
	Aadd( aCampos, { ""  	, "SUGESMAR"	, "N"  	, "Sugestao de Compra Maritimo"											, 13	  	, 0			,						, .T. 		})	// [17] Sugestao Maritimo
	Aadd( aCampos, { ""		, "VLRSGMAR"	, "N"	, "Valor da Sugestao de Compra Maritimo"								, 13		, 2			, "@E 9,999,999,999.99"	, .T.		})	// [18] soma dos valores - B1_XPRCFOB * SUGESMAR
	Aadd( aCampos, { ""		, "SUGESAER"	, "N"  	, "Sugestao de Compra Aereo"											, 13	  	, 0			,						, .T. 		})	// [19] Sugestao Aereo
	Aadd( aCampos, { ""		, "VLRSGAER"	, "N"	, "Valor da Sugestao de Compra Aereo"									, 13		, 2			, "@E 9,999,999,999.99"	, .T.		})	// [20] Aadd soma dos valores - B1_XPRCFOB * SUGESAER

    For nCampMes := 1 To 12 // Cria campos de Total de Vendas dinamicamente, para os 12 meses anteriores

        // Pega o mês de referência retrocedendo nCampMes meses
		dMesRef := MonthSub(FirstDate(dHoje), nCampMes) // MonthSum(Date(), -1)  // volta 1 mês

        // Nome do campo sequencial
        cNomeCampo := "MES" + StrZero(nCampMes,2)

        // Descrição: "Histórico de Vendas MM/AAAA"
        cDescr := StrZero(Month(dMesRef),2) + "/" + StrZero(Year(dMesRef),4)

		//			  { Alias	, Campo			, Tipo	, Titulo	, Tamanho	, Decimal	, Pict	, Browse	}
        AAdd(aCampos, { "" 		, cNomeCampo	, "N"	, cDescr	, 13		, 0			,		, .T. 		}	)

		//Gera o WITH dos Meses dinamicamente
		cQrySaiMes += "	"+cNomeCampo+" AS " 														+ CRLF
		cQrySaiMes += " 	( " 																	+ CRLF
		cQrySaiMes += "		SELECT  SD2.D2_COD          AS D2_COD, "								+ CRLF
		cQrySaiMes += "			SUM(SD2.D2_QUANT)   AS D2_QUANT "									+ CRLF
		cQrySaiMes += "		FROM " + RetSqlName('SD2') + " SD2 "									+ CRLF
		cQrySaiMes += "		WHERE   SD2.D2_FILIAL = '" + FwXFilial("SD2") + "' "					+ CRLF
		cQrySaiMes += "				AND SD2.D2_EMISSAO >= '" + DtoS(FirstDate(dMesRef)) + "' "		+ CRLF
		cQrySaiMes += "				AND SD2.D2_EMISSAO <= '" + DtoS(LastDate(dMesRef)) + "' "		+ CRLF
		cQrySaiMes += "				AND SD2.D_E_L_E_T_ = ' ' "										+ CRLF
		cQrySaiMes += "		GROUP BY SD2.D2_COD "													+ CRLF
		cQrySaiMes += " 	), "																	+ CRLF

		//Gera o SELECT dos Meses dinamicamente
		cQrySlct += "	, " + cNomeCampo + ".D2_QUANT  AS " + cNomeCampo + " " 						+ CRLF

		//Gera o JOIN dos Meses dinamicamente
		cQryJoin += "    LEFT JOIN " + cNomeCampo + " "												+ CRLF
		cQryJoin += "        ON " + cNomeCampo + ".D2_COD = PRODUTO.B1_COD "						+ CRLF

		//Gera o GROUP BY dos Meses dinamicamente
		cQryGroup += "	, " + cNomeCampo + ".D2_QUANT "												+ CRLF

    Next nCampMes

	aBrow	:= {}	// Apresenta no Browse
    aStru	:= {}	// Estrutura do Banco

    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]	//Valida se a coluna irá para o Browse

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
    cQrySai := "INSERT INTO "+cTable+"	"																															+ (Chr(13)+Chr(10))
    cQrySai += "("
    For nPos := 01 To Len(aStru)
        cQrySai += aStru[nPos,1]
		If nPos < Len(aStru)
			cQrySai += ", "
		EndIf
    NEXT nPos
    cQrySai += ") "																																					+ CRLF
    cQrySai += "WITH "																																				+ CRLF
    // Consulta o Produto - PRODUTO
	cQrySai += "    PRODUTO AS "																																	+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT "																																	+ CRLF
    cQrySai += "            SB1.B1_COD      AS B1_COD, "																											+ CRLF
    cQrySai += "            SB1.B1_DESC     AS B1_DESC, "																											+ CRLF
    cQrySai += "            SB1.B1_TIPO     AS B1_TIPO, "																											+ CRLF
    cQrySai += "            SB1.B1_GRUPO    AS B1_GRUPO, "																											+ CRLF
    cQrySai += "            SB1.B1_UM       AS B1_UM, "																												+ CRLF
	cQrySai += "			SA2.A2_NOME	 	AS A2_NOME, "																											+ CRLF
	cQrySai += "			SB1.B1_XPRCFOB	AS B1_XPRCFOB " 																										+ CRLF
    cQrySai += "    	FROM " + RetSqlName('SB1') + " SB1 "																										+ CRLF
	cQrySai += "    		INNER JOIN " + RetSqlName('SA2') + " SA2 "																								+ CRLF
	cQrySai += "                ON SA2.A2_FILIAL = '" + FwXFilial("SA2") + "' "																						+ CRLF
	cQrySai += "                AND SA2.A2_COD = SB1.B1_PROC "																										+ CRLF
	cQrySai += "				AND SA2.A2_LOJA	= SB1.B1_LOJPROC "																									+ CRLF
	cQrySai += "				AND SA2.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        WHERE   SB1.B1_FILIAL = '" + FwXFilial("SB1") + "' "																						+ CRLF
    cQrySai += "                AND SB1.B1_TIPO NOT IN ('MC','SV','AI','SF','EM') "																					+ CRLF
	// Se tiver o grupo preenchido no parametro
	If !Empty(_cGrupo)
		cQrySai += "                AND SB1.B1_GRUPO = '" + _cGrupo + "' "																							+ CRLF
	EndIf
	// Se tiver o produto de e o produto ate preenchido no parametro
	If (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe <> _cCodProdAte)
		cQrySai += "                AND SB1.B1_COD BETWEEN '" + _cCodProdDe + "' AND '" + _cCodProdAte + "' "														+ CRLF
	ElseIf (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe == _cCodProdAte)
		cQrySai += "                AND SB1.B1_COD = '" + _cCodProdDe + "' "																						+ CRLF
	EndIf
    cQrySai += "                AND SB1.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "    ), "																																			+ CRLF
    // Consulta as Saidas - SAIDA
	cQrySai += "    SAIDA AS "																																		+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT  SD2.D2_COD          AS D2_COD, "																									+ CRLF
    cQrySai += "                SUM(SD2.D2_QUANT)   AS D2_QUANT "																									+ CRLF
    cQrySai += "        FROM " + RetSqlName('SD2') + " SD2 "																										+ CRLF
    cQrySai += "        WHERE   SD2.D2_FILIAL = '" + FwXFilial("SD2") + "' "																						+ CRLF
    cQrySai += "                AND SD2.D2_EMISSAO >= '" + _cData + "' "																							+ CRLF
    cQrySai += "                AND SD2.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        GROUP BY SD2.D2_COD "																														+ CRLF
    cQrySai += "    ), "																																			+ CRLF
	// Consulta as Saidas Por Mes - SAIDAMES
	cQrySai += cQrySaiMes
	// Consulta Saldo Atual Disponivel - QTD_ATUAL
	cQrySai += "    QTD_ATUAL AS "																																	+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT  SB2.B2_COD          AS B2_COD, "																									+ CRLF
    cQrySai += "                SUM(SB2.B2_QATU)    AS B2_QATU "																									+ CRLF
    cQrySai += "		FROM " + RetSqlName('SB2') + " SB2 "																										+ CRLF
    cQrySai += "		WHERE   SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "																						+ CRLF
    						//--AND SB2.B2_LOCAL IN ('11') // VERIFICAR COM A AREA, QUAL É O ESTOQUE QUE ELES AVALIAM COMO 'DISPONIVEL'
    cQrySai += "                AND SB2.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        GROUP BY SB2.B2_COD "																														+ CRLF
    cQrySai += "    ), "																																			+ CRLF
    // Consulta Pedidos de Vendas - PEDVEN
	cQrySai += "    PEDVEN AS "																																		+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT  VS3.VS3_CODITE  AS VS3_CODITE, "																									+ CRLF
    cQrySai += "                SUM(VS3_QTDITE) AS VS3_QTDITE "																										+ CRLF
    cQrySai += "        FROM " + RetSqlName('VS1') + " VS1 "																										+ CRLF
    cQrySai += "        INNER JOIN VS3020 VS3 "																														+ CRLF
    cQrySai += "                ON VS3.VS3_FILIAL = '" + FwXFilial("VS3") + "' "																					+ CRLF
    cQrySai += "                AND VS3.VS3_NUMORC = VS1.VS1_NUMORC "																								+ CRLF
    cQrySai += "                AND VS3.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        WHERE   VS1.VS1_FILIAL = '" + FwXFilial("VS1") + "' "																						+ CRLF
    cQrySai += "                AND ( "																																+ CRLF
    cQrySai += "                        (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = ' ') OR "																			+ CRLF	//EM ANALISE
    cQrySai += "                        (VS1.VS1_STATUS = '3') OR "																									+ CRLF	//BLOQ. CRED
    cQrySai += "                        (VS1.VS1_STATUS = '0' AND VS1.VS1_XBO = 'S') "																				+ CRLF	//BO
    cQrySai += "                    ) "																																+ CRLF
    cQrySai += "                AND VS1.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        GROUP BY VS3.VS3_CODITE "																													+ CRLF
    cQrySai += "    ), "																																			+ CRLF
    // Consulta Pedidos de Compras - PEDCOM -> Link com os parametros de consulta de pedidos pendentes: https://centraldeatendimento.totvs.com/hc/pt-br/articles/360025984513-Cross-Segmentos-Totvs-Backoffice-Protheus-SIGACOM-Como-filtrar-o-pedido-de-compras-para-mostrar-por-legenda-no-browser
	cQrySai += "    PEDCOM AS "																																		+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT  SC7.C7_PRODUTO      AS C7_PRODUTO, "																								+ CRLF
    cQrySai += "                SUM(SC7.C7_QUANT)   AS C7_QUANT "																									+ CRLF
    cQrySai += " 		FROM " + RetSqlName('SC7') + " SC7 "																										+ CRLF
    cQrySai += " 		WHERE   SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "																						+ CRLF
    cQrySai += "                AND SC7.C7_QUJE <> SC7.C7_QUANT "																									+ CRLF
    cQrySai += "                AND SC7.C7_QTDACLA = 0 "																											+ CRLF
    cQrySai += "                AND SC7.C7_CONAPRO <> 'B' "																											+ CRLF
    cQrySai += "                AND SC7.C7_TIPO = 1 "																												+ CRLF
    cQrySai += "                AND SC7.C7_RESIDUO = ' ' "																											+ CRLF
    cQrySai += "                AND SC7.D_E_L_E_T_ = ' ' "																											+ CRLF
    cQrySai += "        GROUP BY SC7.C7_PRODUTO "																													+ CRLF
    cQrySai += "    ), "																																			+ CRLF
    // Consulta a Marca e Curva do Produto - MARCA_CURVA
	cQrySai += "    MARCA_CURVA AS "																																+ CRLF
    cQrySai += "    ( "																																				+ CRLF
    cQrySai += "        SELECT  DISTINCT SZO.ZO_COD AS ZO_COD, "																									+ CRLF
    cQrySai += "                SZO.ZO_MARCA        AS ZO_MARCA, "																									+ CRLF
    cQrySai += "                SZO.ZO_CURVQTD      AS ZO_CURVQTD "																									+ CRLF
    cQrySai += "        FROM " + RetSqlName('SZO') + " SZO "																										+ CRLF
    cQrySai += "		WHERE   SZO.R_E_C_N_O_ =    (   SELECT MAX(SZO2.R_E_C_N_O_) "																				+ CRLF
    cQrySai += "                                        FROM " + RetSqlName('SZO') + " SZO2 "																		+ CRLF
    cQrySai += "                                        WHERE   SZO2.ZO_FILIAL = '" + FwXFilial("SZO") + "' "														+ CRLF
    cQrySai += "                                            AND SZO2.ZO_COD = SZO.ZO_COD "																			+ CRLF
	// Se tiver a marca preenchida no parametro
	If !Empty(_cMarca)
		cQrySai += "                                            AND SZO.ZO_MARCA = '" + _cMarca + "' "																+ CRLF
	EndIf
    cQrySai += "                                            AND SZO2.D_E_L_E_T_ = ' ' "																				+ CRLF
    cQrySai += "                                    ) "																												+ CRLF
    cQrySai += "    ) "																																				+ CRLF
    cQrySai += "SELECT "																																			+ CRLF
    cQrySai += "	PRODUTO.B1_COD																							AS B1_COD, "							+ CRLF
    cQrySai += "    PRODUTO.B1_DESC																							AS B1_DESC, "							+ CRLF
    cQrySai += "    PRODUTO.B1_TIPO																							AS B1_TIPO, "							+ CRLF
    cQrySai += "    PRODUTO.B1_GRUPO																						AS B1_GRUPO, "							+ CRLF
    cQrySai += "    PRODUTO.A2_NOME																							AS A2_NOME, "							+ CRLF
	cQrySai += "    MARCA_CURVA.ZO_MARCA																					AS ZO_MARCA, "							+ CRLF
    cQrySai += "	MARCA_CURVA.ZO_CURVQTD																					AS ZO_CURVQTD, "						+ CRLF
    cQrySai += "    PRODUTO.B1_UM																							AS B1_UM, "								+ CRLF
	cQrySai += "    PRODUTO.B1_XPRCFOB																						AS B1_XPRCFOB, "						+ CRLF
	cQrySai += "    NVL(QTD_ATUAL.B2_QATU, 0)																				AS QTD_ATUAL, "							+ CRLF
    cQrySai += "    NVL(SAIDA.D2_QUANT, 0)																					AS SAIDAS, "							+ CRLF
    cQrySai += "	ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 0)											AS MEDIA, "								+ CRLF // Saidas / periodo
    cQrySai += "	ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)		AS DMD_MAR, "							+ CRLF // (Saidas / periodo) * Cobertura Maritimo
    cQrySai += "	ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobA+"'), 0)		AS DMD_AERO, "							+ CRLF // (Saidas / periodo) * Cobertura Aereo
    cQrySai += "    NVL(PEDCOM.C7_QUANT,0)																					AS PEDCOM, "							+ CRLF
    cQrySai += "    NVL(PEDVEN.VS3_QTDITE,0)																				AS PEDVEN, "							+ CRLF
    If _cMedidaTempo == "DIAS"
		cQrySai += "    CASE "																																		+ CRLF
		cQrySai += "    	WHEN ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 0) > 0  "																+ CRLF
		cQrySai += "    	THEN ROUND( "																															+ CRLF
		cQrySai += "        	( ( QTD_ATUAL.B2_QATU + NVL(PEDCOM.C7_QUANT,0) ) / ( NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"') ) ) / TO_NUMBER('30') "	+ CRLF // Calcula em dias e depois divide por 30 para converter em meses
		cQrySai += "        	,0) "																																+ CRLF
		cQrySai += "    	ELSE 0 "																																+ CRLF
		cQrySai += "    END 																									AS ESTMESES, "						+ CRLF // Estoque atual em meses (MOS)
	Else
		cQrySai += "    CASE "																																		+ CRLF
		cQrySai += "    	WHEN ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+nMeses+"'), 0) > 0  "																	+ CRLF
		cQrySai += "    	THEN ROUND( "																															+ CRLF
		cQrySai += "        	( QTD_ATUAL.B2_QATU + NVL(PEDCOM.C7_QUANT,0) ) / ( NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+nMeses+"') ) "								+ CRLF
		cQrySai += "        	,0) "																																+ CRLF
		cQrySai += "    	ELSE 0 "																																+ CRLF
		cQrySai += "    END 																									AS ESTMESES, "						+ CRLF // Estoque atual em meses (MOS)
	EndIf
	cQrySai += "	(ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)) "											+ CRLF
    cQrySai += "	- NVL(QTD_ATUAL.B2_QATU, 0) "																													+ CRLF
    cQrySai += "	- NVL(PEDCOM.C7_QUANT,0) "																														+ CRLF
    cQrySai += "    + NVL(PEDVEN.VS3_QTDITE,0)																				AS SUGESMAR, "							+ CRLF	// ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda )
    cQrySai += "    PRODUTO.B1_XPRCFOB * ((ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)) "						+ CRLF
    cQrySai += "    - NVL(QTD_ATUAL.B2_QATU, 0) "																													+ CRLF
    cQrySai += "    - NVL(PEDCOM.C7_QUANT,0) "																														+ CRLF
    cQrySai += "    + NVL(PEDVEN.VS3_QTDITE,0))                                                                             AS VLRSGMAR, "							+ CRLF	// ( Media (mar) - Qtd atual - em pedido de compra + b.o. de venda ) * Preco FOB = Valor da Sugestao Maritimo
	cQrySai += "    GREATEST( "																																		+ CRLF
	cQrySai += "	(ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobA+"'), 0)) "											+ CRLF
    cQrySai += "	- NVL(QTD_ATUAL.B2_QATU, 0) "																													+ CRLF
    cQrySai += "	- NVL(PEDCOM.C7_QUANT,0) "																														+ CRLF
    cQrySai += "    + NVL(PEDVEN.VS3_QTDITE,0) "																													+ CRLF
	cQrySai += "    ,0)																										AS SUGESAER, "							+ CRLF	// ( Media (aereo) - Qtd atual - em pedido de compra + b.o. de venda )
    cQrySai += "    PRODUTO.B1_XPRCFOB * (GREATEST( "																												+ CRLF
    cQrySai += "    (ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobA+"'), 0)) "											+ CRLF
    cQrySai += "    - NVL(QTD_ATUAL.B2_QATU, 0) "																													+ CRLF
    cQrySai += "    - NVL(PEDCOM.C7_QUANT,0) "																														+ CRLF
    cQrySai += "    + NVL(PEDVEN.VS3_QTDITE,0)     ,0))                                                                     AS VLRSGAER "							+ CRLF	// ( Media (aereo) - Qtd atual - em pedido de compra + b.o. de venda ) * Preco FOB = Valor da Sugestao Aereo
	// Adiciona os campos de saida por mes
	cQrySai += cQrySlct // Adiciona os campos de saida por mes
	cQrySai += "FROM PRODUTO "																																		+ CRLF
    cQrySai += "    LEFT JOIN SAIDA "																																+ CRLF
    cQrySai += "        ON SAIDA.D2_COD = PRODUTO.B1_COD "																											+ CRLF
    cQrySai += "    JOIN QTD_ATUAL "																																+ CRLF
    cQrySai += "        ON QTD_ATUAL.B2_COD = PRODUTO.B1_COD "																										+ CRLF
    cQrySai += "    LEFT JOIN PEDVEN "																																+ CRLF
    cQrySai += "        ON PEDVEN.VS3_CODITE = PRODUTO.B1_COD "																										+ CRLF
    cQrySai += "    LEFT JOIN PEDCOM "																																+ CRLF
    cQrySai += "        ON PEDCOM.C7_PRODUTO = PRODUTO.B1_COD "																										+ CRLF
    cQrySai += " 	INNER JOIN MARCA_CURVA "																														+ CRLF
    cQrySai += "        ON MARCA_CURVA.ZO_COD = PRODUTO.B1_COD "																									+ CRLF
    // Adiciona os joins de saida por mes
	cQrySai += cQryJoin // Adiciona os joins de saida por mes
	cQrySai += "GROUP BY PRODUTO.B1_COD, PRODUTO.B1_DESC, PRODUTO.B1_TIPO, PRODUTO.B1_GRUPO, PRODUTO.A2_NOME, "														+ CRLF
    cQrySai += "         MARCA_CURVA.ZO_MARCA, MARCA_CURVA.ZO_CURVQTD, PRODUTO.B1_UM, PRODUTO.B1_XPRCFOB, PEDCOM.C7_QUANT, PEDVEN.VS3_QTDITE, QTD_ATUAL.B2_QATU, "	+ CRLF
	cQrySai += "		 SAIDA.D2_QUANT "																															+ CRLF
    // Adiciona os group by de saida por mes
	cQrySai += cQryGroup // Adiciona os group by de saida por mes
	cQrySai += "HAVING ((ROUND( ROUND(NVL(SAIDA.D2_QUANT, 0) / TO_NUMBER('"+_nPeriodo+"'), 3) * TO_NUMBER('"+cCobM+"'), 0)) "										+ CRLF
    cQrySai += "		- NVL(QTD_ATUAL.B2_QATU, 0) "																												+ CRLF
    cQrySai += "        - NVL(PEDCOM.C7_QUANT,0) "																													+ CRLF
    cQrySai += "        + NVL(PEDVEN.VS3_QTDITE,0) "																												+ CRLF
    cQrySai += "		) >= 1 "																																	+ CRLF
    cQrySai += "ORDER BY "+cOrdem+" DESC "																															+ CRLF

	nStatus := TCSqlExec(cQrySai)

    If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    

    Endif

    (cAliasSai)->(DbGoTop())

	If (cAliasSai)->(Eof())

		MSGINFO("Não existem produtos para Sugerir Compras, com os parâmetros informados", "Atenção")
		Break

	EndIf

End Sequence

Return

/*{Protheus.doc} CalcDias
Retorna a quantidade de dias úteis entre duas datas
@type Function
@author Victor Gisoldi Matos
@since 13/12/2022
@obs 
	DateWorkDay(dDataIni, dDataFim, lSabados, lDomingos, lFeriados)
	Retorna a quantidade de dias úteis entre duas datas, considerando ou não sábados, domingos e feriados.
	Por padrão, sábados e domingos são considerados dias não úteis, e feriados são considerados
        dDataIni = Data inicial
        dDataFim = Data final
        lSabados = Se irá considerar sábados (.T.) ou não (.F.)
        lDomingos = Se irá considerar domingos (.T.) ou não (.F.)
        lFeriados = Se irá considerar feriados (.T.) ou não (.F.) - conforme a tabela 63 da SX5
    Retorno
        nDiasUteis = Retorna a quantidade de dias úteis
*/ 
Static Function CalcDias(dDataIni)

Local aAreaDias		:= FWGetArea()
Local dDataAtual	:= Date()
Local nDiasUteis	:= 0
 
//Busca quantos dias úteis há no intervalo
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

Local aAreaMeses  := FWGetArea()         // Salva área de trabalho atual
Local dDataAtual  := Date()              // Data atual do sistema
Local nAnoIni     := Year(dDataIni)      // Ano da data inicial
Local nMesIni     := Month(dDataIni)     // Mês da data inicial
Local nAnoAtual   := Year(dDataAtual)    // Ano atual
Local nMesAtual   := Month(dDataAtual)   // Mês atual
Local nMeses      := 0                   // Resultado da quantidade de meses

// Verifica se a data inicial é válida e anterior ou igual à data atual
If dDataIni > dDataAtual
    Return 0
EndIf

// Calcula a diferença total de meses (incluindo o mês atual)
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

Local cProduto	:= AllTrim((cAliasSai)->B1_COD)	// Obtém o código do produto posicionado
Local cTitulo	:= "Pedidos de Compra - Produto: " + cProduto // SC7->C7_DATPRF
Local oColumn

Local aBrow		:= {}
Local oBrowseHist
Local cAliasComp := GetNextAlias()
    
Local cQuery	:= ""
Local cTable	:= ""
Local nPos		:= 0
Local aCampos	:= {}
Local aStru		:= {}
Local oTable	:= Nil

Begin Sequence

    // Verifica se há um produto posicionado
    If Empty(cProduto)
        MsgStop("Nenhum produto está selecionado no momento.", "Atenção")
        Return
    EndIf

	//_nPeriodo	:= DtoS(_aRet[8])	// Busca pedidos até a data...

	If !Empty(cAliasComp) .And. Select((cAliasComp)) <> 0

		(cAliasComp)->(DbCloseArea())
		Ferase(cAliasComp+GetDBExtension())

	Endif

	aCampos := {}
    // Define os campos para o browse
	//			  { Alias[1] , Campo[2]		, Tipo[3]					, Titulo[4]						, Tamanho[5]				, Decimal[6] 				, Pict[7]	, Browse[8]	}
	Aadd(aCampos, { ""		 , "PRODUTO"	, TamSx3("B1_COD")[3]		, "Produto"						, TamSx3("B1_COD")[1]		, TamSx3("B1_COD")[2]		,			, .T.		})	// [1] Produto						
	Aadd(aCampos, { ""		 , "NUM_PEDCOM"	, TamSx3("C7_NUM")[3]		, "Nº Pedido de Compra"			, TamSx3("C7_NUM")[1]		, TamSx3("C7_NUM")[2]		,			, .T.		})	// [2] Nº Pedido Compra				
	Aadd(aCampos, { ""		 , "EMISSAO_PE" , "C"						, "Emissão Pedido de Compra"	, 10						, 0							,			, .T.		})	// [3] Data Emissão Pedido Compra	
	Aadd(aCampos, { ""		 , "DATALIB"	, "C"						, "Aprovação Pedido de Compra"	, 10						, 0							,			, .T.		})	// [4] Data Entrega					
	Aadd(aCampos, { ""		 , "QTD_PEDCOM"	, TamSx3("C7_QUANT")[3]		, "Quantidade Pedido de Compra"	, TamSx3("C7_QUANT")[1]		, TamSx3("C7_QUANT")[2]		,			, .T.		})	// [5] Qtd Pedido Compra				
	Aadd(aCampos, { ""		 , "QTD_JA_ENT"	, TamSx3("C7_QUJE")[3]		, "Quantidade Entregue"			, TamSx3("C7_QUJE")[1]		, TamSx3("C7_QUJE")[2]		,			, .T.		})	// [6] Qtd Já Entregue				
	Aadd(aCampos, { ""		 , "NUM_PEDIMP"	, TamSx3("C7_NUMIMP")[3]	, "Nº P.O."						, TamSx3("C7_NUMIMP")[1]	, TamSx3("C7_NUMIMP")[2]	,			, .T.		})	// [7] Numero Pedido Importacao		

	// Criar outra tela para mostrar os dados de importação
//	Aadd(aCampos, {	""		 , "INVOICE"	, TamSx3("EW4_INVOIC")[3]	, "Invoice"						, TamSx3("EW4_INVOIC")[1]	, TamSx3("EW4_INVOIC")[2]	,			, .T.		})	// [8] Invoice						
//	Aadd(aCampos, { ""		 , "MODAL"		, TamSx3("W2_TIPO_EM")[3]	, "Modal"						, TamSx3("W2_TIPO_EM")[1]	, TamSx3("W2_TIPO_EM")[2]	,			, .T.		})	// [9] Modal							
//	Aadd(aCampos, { ""		 , "ETD"		, "C"						, "ETD"							, 10						, 0							,			, .T.		})	// [10] ETD							
//	Aadd(aCampos, { ""		 , "ETA"		, "C"						, "ETA"							, 10						, 0							,			, .T.		})	// [11] ETA							

	aBrow	:= {}	// Apresenta no Browse
	aStru	:= {}	// Estrutura do Banco

    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]	//Valida se a coluna irá para o Browse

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

    // Cria uma tabela temporária para o alias
    oTable := FWTemporaryTable():New()
    oTable:SetFields(aStru)
    oTable:Create()
    cAliasComp := oTable:GetAlias()

	cTable := oTable:GetRealName()

	// Carrega campos da tabela temporaria
    cQuery := " INSERT INTO "+cTable+"	"								+ (Chr(13)+Chr(10))
    cQuery += "("
    For nPos := 01 To Len(aStru)
        cQuery += aStru[nPos,1]
		If nPos < Len(aStru)
			cQuery += ", "
		EndIf
    NEXT nPos
    cQuery += ") "																							+ CRLF	
    // Monta a consulta SQL para buscar o histórico de vendas
    cQuery += "SELECT "																						+ CRLF
    cQuery += "SC7.C7_PRODUTO                                                          AS PRODUTO, "		+ CRLF // [1] Produto						
    cQuery += "SC7.C7_NUM                                                              AS NUM_PEDCOM, "		+ CRLF // [2] Nº Pedido Compra				
    cQuery += "NVL(TO_CHAR(TO_DATE(SC7.C7_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')     AS EMISSAO_PE, "		+ CRLF // [3] Data Emissão Pedido Compra	
    cQuery += "NVL(TO_CHAR(TO_DATE(SCR.CR_DATALIB,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')     AS DATALIB, "		+ CRLF // [4] Data Liberacao Pedido					
    cQuery += "SC7.C7_QUANT                                                            AS QTD_PEDCOM, "		+ CRLF // [5] Qtd Pedido Compra				
    cQuery += "SC7.C7_QUJE                                                             AS QTD_JA_ENT, "		+ CRLF // [6] Qtd Já Entregue				
    cQuery += "NVL(SC7.C7_NUMIMP, ' ')                                                 AS NUM_PEDIMP "		+ CRLF // [7] Numero Pedido Importacao		
//    cQuery += "NVL(EW4.EW4_INVOIC, ' ')                                                AS INVOICE, "		+ CRLF // [8] Invoice						
//    cQuery += "SW2.W2_TIPO_EM                                                          AS MODAL, "			+ CRLF // [9] Modal							
//    cQuery += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETD,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETD, "			+ CRLF // [10] ETD							
//    cQuery += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETA,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETA "				+ CRLF // [11] ETA							
    cQuery += "FROM " + RetSqlName("SC7") + " SC7 "															+ CRLF
    cQuery += "    LEFT JOIN "																				+ CRLF
    cQuery += "        ( "																					+ CRLF
    cQuery += "            SELECT CR_NUM, MAX(CR_DATALIB) AS CR_DATALIB "									+ CRLF
    cQuery += "            FROM " + RetSqlName("SCR") + " "													+ CRLF
    cQuery += "            WHERE CR_FILIAL = '" + FwXFilial("SCR") + "' "									+ CRLF
    cQuery += "                AND D_E_L_E_T_ = ' ' "														+ CRLF
    cQuery += "            GROUP BY CR_NUM "																+ CRLF
    cQuery += "        ) SCR "																				+ CRLF
    cQuery += "        ON SCR.CR_NUM = SC7.C7_NUM "															+ CRLF
//    cQuery += "    LEFT JOIN " + RetSqlName("SW2") + " SW2 "												+ CRLF
//    cQuery += "        ON SW2.W2_FILIAL = '" + FwXFilial("SW2") + "' "										+ CRLF
//    cQuery += "        AND SW2.W2_PO_NUM = SC7.C7_NUMIMP "													+ CRLF
//    cQuery += "        AND SW2.D_E_L_E_T_ = ' ' "															+ CRLF
//    cQuery += "    LEFT JOIN " + RetSqlName("SW6") + " SW6 "												+ CRLF
//    cQuery += "        ON SW6.W6_FILIAL = '" + FwXFilial("SW6") + "' "										+ CRLF
//    cQuery += "        AND SW6.W6_PO_NUM = SC7.C7_NUMIMP "													+ CRLF
//    cQuery += "        AND SW6.D_E_L_E_T_ = ' ' "															+ CRLF
//    cQuery += "    LEFT JOIN " + RetSqlName("EW4") + " EW4 "												+ CRLF
//    cQuery += "        ON EW4.EW4_FILIAL = '" + FwXFilial("EW4") + "' "										+ CRLF
//    cQuery += "        AND EW4.EW4_HAWB = SW6.W6_HAWB "														+ CRLF
//    cQuery += "        AND EW4.D_E_L_E_T_ = ' ' "															+ CRLF
    cQuery += "WHERE   SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "											+ CRLF
    cQuery += "    AND SC7.C7_QUJE <> SC7.C7_QUANT "														+ CRLF
    cQuery += "    AND SC7.C7_QTDACLA = 0 "																	+ CRLF
    cQuery += "    AND SC7.C7_CONAPRO <> 'B' "																+ CRLF
    cQuery += "    AND SC7.C7_TIPO = 1 "																	+ CRLF
    cQuery += "    AND SC7.C7_RESIDUO = ' ' "																+ CRLF
    cQuery += "    AND SC7.C7_PRODUTO = '" + cProduto + "' "												+ CRLF
    cQuery += "    AND SC7.D_E_L_E_T_ = ' ' "																+ CRLF
    cQuery += "ORDER BY SC7.C7_NUM "																		+ CRLF

	nStatus := TCSqlExec(cQuery)

	If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    

    Endif

	(cAliasComp)->(DbGoTop())

	If (cAliasComp)->(Eof())

		MSGINFO("Não existem Pedidos de Compra em aberto para o produto informado", "Atenção")
		Break

	EndIf

    // Cria o browse para exibir o histórico de vendas
    oBrowseHist := FWMBrowse():New()
    oBrowseHist:SetAlias(cAliasComp)
    oBrowseHist:SetDescription(cTitulo)

	// Adiciona as colunas ao browse
	For nPos := 1 To Len(aBrow)

		_xValor := aBrow[nPos,2]
		oColumn := FWBrwColumn():New()
		oColumn:SetData(&("{ ||" + _xValor + " }"))
		oColumn:SetTitle(aBrow[nPos,1])
		oColumn:SetSize(aBrow[nPos,4])
		oColumn:SetDecimal(aBrow[nPos,5])
		oColumn:SetPicture(aBrow[nPos,6])
		oColumn:SetEdit(.T.)
		oColumn:nAlign := 0 // Alinhamento (0 = Esquerda, 1 = Centro, 2 = Direita)
		oBrowseHist:SetColumns({oColumn})

	Next

    // Configurações adicionais do browse
    oBrowseHist:DisableDetails()
    oBrowseHist:SetAmbiente(.F.)
    oBrowseHist:SetWalkThru(.F.)
    oBrowseHist:ForceQuitButton()

	// Adiciona o botão "Fechar" que simula a tecla ESC (ou Enter sobre o botão Sair)
	oBrowseHist:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	oBrowseHist:AddButton("Invoices"  	, { || FwMsgRun(,{ | _oSay | ProcInv( @_oSay, cProduto) } , "Localizando Invoices", "Aguarde..."	)  },,,, .F., 2 )

	// Ativa o browse
	oBrowseHist:Activate()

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
Static Function ProcInv(_oSay, cProduto)
	
Local cPrdInv	:= cProduto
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

    // Verifica se há um produto posicionado
    If Empty(cPrdInv)
        MsgStop("Nenhum produto está selecionado no momento.", "Atenção")
        Return
    EndIf

	//_nPeriodo	:= DtoS(_aRet[8])	// Busca pedidos até a data...

	If !Empty(cAliasInv) .And. Select((cAliasInv)) <> 0

		(cAliasInv)->(DbCloseArea())
		Ferase(cAliasInv+GetDBExtension())

	Endif

	aCpsInv := {}
    // Define os campos para o browse
	//			  { Alias[1] , Campo[2]		, Tipo[3]					, Titulo[4]						, Tamanho[5]				, Decimal[6] 				, Pict[7]	, Browse[8]	}
	Aadd(aCpsInv, { ""		 , "PRODUTO"	, TamSx3("B1_COD")[3]		, "Produto"						, TamSx3("B1_COD")[1]		, TamSx3("B1_COD")[2]		,			, .F.		})	// [1] Produto						
	Aadd(aCpsInv, { ""		 , "NUM_PEDIMP"	, TamSx3("C7_NUMIMP")[3]	, "Nº P.O."						, TamSx3("C7_NUMIMP")[1]	, TamSx3("C7_NUMIMP")[2]	,			, .T.		})	// [2] Numero Pedido Importacao		
	Aadd(aCpsInv, { ""		 , "EMISSAO_PE" , "C"						, "Emissão Pedido de Compra"	, 10						, 0							,			, .T.		})	// [3] Data Emissão Pedido Compra	
	Aadd(aCpsInv, { ""		 , "MODAL"		, "C"						, "Modal"						, 8							, 0							,			, .T.		})	// [4] Modal							
	Aadd(aCpsInv, {	""		 , "INVOICE"	, TamSx3("EW4_INVOIC")[3]	, "Invoice"						, TamSx3("EW4_INVOIC")[1]	, TamSx3("EW4_INVOIC")[2]	,			, .T.		})	// [5] Invoice						
	Aadd(aCpsInv, { ""		 , "ETD"		, "C"						, "ETD (Embarque)"				, 10						, 0							,			, .T.		})	// [6] ETD							
	Aadd(aCpsInv, { ""		 , "ETA"		, "C"						, "ETA (Porto)"					, 10						, 0							,			, .T.		})	// [7] ETA							

	aBrowInv	:= {}	// Apresenta no Browse
	aStrInv		:= {}	// Estrutura do Banco

    For nPosInv := 1 To Len(aCpsInv)

		If aCpsInv[nPosInv,Len(aCpsInv[nPosInv])]	//Valida se a coluna irá para o Browse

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

    // Cria uma tabela temporária para o alias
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
    // Monta a consulta SQL para buscar o histórico de vendas
    cQryInv += "SELECT "																					+ CRLF
    cQryInv += "SC7.C7_PRODUTO                                                          AS PRODUTO, "		+ CRLF // [1] Produto
    cQryInv += "NVL(SC7.C7_NUMIMP, ' ')                                                 AS NUM_PEDIMP, "	+ CRLF // [2] Numero Pedido Importacao
    cQryInv += "NVL(TO_CHAR(TO_DATE(SC7.C7_EMISSAO,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')     AS EMISSAO_PE, "	+ CRLF // [3] Data Emissão Pedido Compra
    cQryInv += "CASE "																						+ CRLF // [4] Modal
    cQryInv += "    WHEN SW2.W2_TIPO_EM = 'M' THEN 'Marítimo' "												+ CRLF // [4] Modal
    cQryInv += "    WHEN SW2.W2_TIPO_EM = 'A' THEN 'Aéreo' "												+ CRLF // [4] Modal
    cQryInv += "    ELSE ' ' "																				+ CRLF // [4] Modal
    cQryInv += "END                                                                     AS MODAL, "			+ CRLF // [4] Modal
    cQryInv += "NVL(EW4.EW4_INVOIC, ' ')                                                AS INVOICE, "		+ CRLF // [5] Invoice
    cQryInv += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETD,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETD, "			+ CRLF // [6] ETD							
    cQryInv += "NVL(TO_CHAR(TO_DATE(SW6.W6_DT_ETA,'YYYYMMDD'), 'DD/MM/YYYY'), ' ')      AS ETA "			+ CRLF // [7] ETA							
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
    cQryInv += "    AND SC7.C7_QUJE <> SC7.C7_QUANT "														+ CRLF
    cQryInv += "    AND SC7.C7_QTDACLA = 0 "																+ CRLF
    cQryInv += "    AND SC7.C7_CONAPRO <> 'B' "																+ CRLF
    cQryInv += "    AND SC7.C7_TIPO = 1 "																	+ CRLF
    cQryInv += "    AND SC7.C7_RESIDUO = ' ' "																+ CRLF
    cQryInv += "    AND SC7.C7_PRODUTO = '" + cPrdInv + "' "												+ CRLF
    cQryInv += "    AND SC7.D_E_L_E_T_ = ' ' "																+ CRLF
    cQryInv += "ORDER BY SC7.C7_NUM "																		+ CRLF

	nStatus := TCSqlExec(cQryInv)

	If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabeçalho")
        Break    

    Endif

	(cAliasInv)->(DbGoTop())

	If (cAliasInv)->(Eof())

		MSGINFO("Não existem Invoices para o produto informado", "Atenção")
		Break

	EndIf

    // Cria o browse para exibir o histórico de vendas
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

    // Configurações adicionais do browse
    oBrowseInv:DisableDetails()
    oBrowseInv:SetAmbiente(.F.)
    oBrowseInv:SetWalkThru(.F.)
    oBrowseInv:ForceQuitButton()

	// Adiciona o botão "Fechar" que simula a tecla ESC (ou Enter sobre o botão Sair)
	oBrowseInv:AddButton("Fechar",{|| MsAguarde({|| CloseBrowse() },'Encerrando...')  },,2,,.F.)
	//oBrowseInv:AddButton("Invoices"  	, { || FwMsgRun(,{ | _oSay | ProcInv( @_oSay, cProduto) } , "Localizando Invoices", "Aguarde..."	)  },,,, .F., 2 )

	// Ativa o browse
	oBrowseInv:Activate()

End Sequence

Return 

/*/{Protheus.doc} ZPECF30ITS
//itens Similar 
@author DAC denilso
@since 07/07/2023
@project    GAP005 | Ajuste itens similar
@version 1.0
@parametro 				_lCarrega - indica se esta realizando o carregamento de variaveis neste momento não mostra kits utilizado para fazer atualização no browse
@return _lRet, Logico
@history    
@type Static function
/*/
Static Function ZPECF30ITS(_lCarrega)

Local _lRet			:= .T.
Local _cCodItem		:= (cAliasSai)->B1_COD // Obtém o código do produto posicionado
Local _cDescPRd		:= ""
Local _aItemSim	
Local _cCodSubst
Local _cGrupoSubst 
Local _nPos

Default _lCarrega	:= .T.

Begin Sequence
 	If !_lCarrega .Or. ValType(_cCodItem) <> "C" 
		_aPrdREL := {}
		_lRet := .F.
		Break
	Endif		
	SB1->(DbSetOrder(1))
	SB1->(DbSeek(XFilial("SB1")+AllTrim(_cCodItem)))

	oZPEC08Peca:SetGrupo(SB1->B1_GRUPO)
	oZPEC08Peca:SetCodigo(_cCodItem)
	_aItemSim := oZPEC08Peca:ItensRelacionados()
	//aAuxAtu := oZPEC08Peca:EstqSaldo(,.t.,.t.)

	If Len(_aItemSim) == 0 .or. Empty(AllTrim(_aItemSim[1,2]))
		//	"Não existe item Substitutos para o produto " +AllTrim(_cCodItem)
		_lRet := .F.
		Break	
	Endif
	_aPrdREL 	:= {}
	_cDescPRd 	:= SB1->B1_DESC
	For _nPos := 1 To Len(_aItemSim)
		_cGrupoSubst	:= _aItemSim[_nPos,1]
		_cCodSubst 		:= AllTrim(_aItemSim[_nPos,2])
		_nSaldoSB2 		:= _aItemSim[_nPos,4]
		Aadd(_aPrdREL,{	;
						FwXFilial("VPD"),;
						_cCodSubst,;
						SB1->B1_DESC,;
						_cGrupoSubst;
						})
	Next
End Sequence
If !_lRet .Or. Len(_aPrdREL) == 0
	_aPrdREL	:= {{	Space(Len(FwXFilial("VE9"))),;
						Space(Len(SB1->B1_COD)),;
						Space(Len(SB1->B1_DESC)),;
						Space(Len(SB1->B1_GRUPO));
					}}
EndIf
If Type("_oBrRelac") == "O"
	_oBrRelac:SetDescription( "Itens Relacionados Produto "+_cCodItem+" "+_cDescPRd )
	_oBrRelac:setArray(_aPrdREL)	
	_oBrRelac:GoTop(.T.)
	_oBrRelac:refresh()
	If _lCarrega
		oArea:SetWinTitle(COL_CENTER, WND_BROWSE, "Relacionamento Similar")
	Else 
		oArea:SetWinTitle(COL_CENTER, WND_BROWSE, "Relacionamento")
	Endif 
	oArea:Refresh()	
Endif	
Return _lRet
