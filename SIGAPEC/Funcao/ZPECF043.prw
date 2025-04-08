#INCLUDE "PROTHEUS.CH"
#INCLUDE "FWMBROWSE.CH"
#INCLUDE "FWMVCDEF.CH"
#include "totvs.ch"

Static oBrowse	:= Nil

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

//Local aArea		:= FWGetArea()
Local nPos
Local cTitulo	:= "Sugestao de Compras"
Local oColumn
Local _oSay

Static aBrow 	 := {}
Static _aParam	 := {}
Static cAliasSai := GetNextAlias()
Static _cFil 	 := FwXFilial("SB1") 

Begin Sequence

	If !ProcSuge( )

		Break

	Else

		DbSelectArea(cAliasSai)

		oBrowse := FWMBrowse():New()
		oBrowse:SetAlias(cAliasSai)
		oBrowse:SetDescription(cTitulo)

		For nPos := 1 To Len(aBrow)

			_xValor := aBrow[nPos,2]
			oColumn := FWBrwColumn():New()
			//oColumn:SetData({||_aFil[Self:_OBrPlan:nAt,_aColuna[nPos,2]]})
			oColumn:SetData(&("{ ||" + _xValor + " }"))
			oColumn:SetTitle(aBrow[nPos,1])
			oColumn:SetSize(aBrow[nPos,4])
			oColumn:SetDecimal(aBrow[nPos,5])
			oColumn:SetPicture(aBrow[nPos,6])
			oColumn:SetEdit(.T.)
			oBrowse:SetColumns({oColumn})

		Next

		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    

		oBrowse:AddButton("Processar"  	, { || FwMsgRun(,{ | _oSay | ProcSuge( @_oSay) } , "Calculando Sugestão de Compras", "Aguarde...")  },,,, .F., 2 )  

		oBrowse:Refresh(.T.) // Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		oBrowse:Activate() 
		
	EndIf

End Sequence

Return

/*/{Protheus.doc} ProcSuge
    (long_description)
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

Local _aSays		:= {}
Local _aButtons		:= {}
Local _aRet			:= {}
Local _cCadastro    := OemToAnsi("Sugestão de Compras")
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
Local cCombo		:= ""//{"Dias","Meses"}
//Local nVinc 	    := 1
Local _nRet			:= 0
Local _nPos
Local _dDia			:= ctod(Space(8))
Local _lRet			:= .T.

Begin Sequence
	
	If !_lRet

		Break
	
	EndIf

	//Garantir que o processamento seja unico
	_cChave		:= AllTrim(FWCodEmp())+"ZPECF043"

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

	_aParam	 := {}

	//
	aAdd( _aParam,	{1	,OemToAnsi("Produto de")				,_cCodProdDe	,"@!"				,".T."	,"SB1"	,".T."	,100	,.F.	}	) 
	aAdd( _aParam,	{1	,OemToAnsi("Produto ate")				,_cCodProdAte	,"@!"				,".T."	,"SB1"	,".T."	,100	,.F.	}	) 
	aAdd( _aParam,	{1	,OemToAnsi("Marca")						,_cMarca		,"@!"				,".T."	,"VE1"	,".T."	,100	,.F.	}	) 
	aAdd( _aParam,	{1	,OemToAnsi("Grupo")						,_cGrupo		,"@!"				,".T."	,"SBM"	,".T."	,100	,.F.	}	)
	aAdd( _aParam,	{1	,OemToAnsi("Dias de Cobertura")			,nDDCober		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	)
	aAdd( _aParam,	{1	,OemToAnsi("Transit Time Maritimo")		,nTTimeM		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	)
	aAdd( _aParam,	{1	,OemToAnsi("Transit Time Aereo")		,nTTimeA		,"@E 999"			,".T."	,	    ,".T."	,020	,.T.	}	)
	aAdd( _aParam,	{1	,OemToAnsi("Retroagir até o dia")		,_dDia			,"@D"				,".T."	,	    ,".T."	,100	,.T.	}	)
	//aAdd( _aParam,{1,OemToAnsi("Media por Dias ou Meses") 	,				,""					,".T."	,""		,".T."	,100	,.F.	}	)
	//
	aAdd( _aParam,	{2	,OemToAnsi("Media por DIAS ou MESES")	,cCombo			,{"DIAS","MESES"}	, 090	, ".T."	, .T.	}	)

	// Monta Tela principal
	aAdd(_aSays,OemToAnsi("Este Programa tem como objetivo o Cacular a Sugestão de Compras,"	)	) 
	aAdd(_aSays,OemToAnsi("conforme definição dos Parametros."									)	) 

	aAdd(_aButtons, { 1,.T.,{|o| FechaBatch(),_nRet:=1											}	}	)
	aAdd(_aButtons, { 2,.T.,{|o| FechaBatch()													}	}	)
	aAdd(_aButtons, { 5,.T.,{|o| ParamBox(_aParam,_cTitle,@_aRet,,,.T.,,,,"ZPECF043",.T.,.T.)	}	}	)

	FormBatch( _cCadastro, _aSays, _aButtons )

	If _nRet <> 1

		_lRet := .F.
		Break

	Endif

	If Len(_aRet) == 0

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

	FwMsgRun(,{ |_oSay| BusDad(_cFil,_aRet, @_oSay ) }, "Processando a Sugestão de Compras", "Aguarde...")  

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
Static Function BusDad( _cFil , _aRet , _oSay )

Local oTable
Local nPos			:= 0
Local aStru			:= {}
Local aCampos		:= {}
Local cQrySai		:= ""
Local cTable		:= ""
Local _cCodProdDe	:= ""
Local _cCodProdAte	:= ""
Local _cMarca		:= ""
Local _cGrupo		:= ""
Local _cData
//Local nDDCober	:= SuperGetMV("CAOA_DDCOB") // Dias de cobertura
//Local nTTime		:= SuperGetMV("CAOA_TTIME") // Transit Time
Local cCobM			:= "" // Dias de Cobertura + Transit Time (Maritimo)
Local cCobA			:= "" // Dias de Cobertura + Transit Time (Aereo)
Local _nDias		:= 0

Begin Sequence

	_cCodProdDe		:= _aRet[1]
	_cCodProdAte	:= _aRet[2]
	_cMarca			:= _aRet[3]
	_cGrupo			:= _aRet[4]
	nDDCober		:= _aRet[5]
	nTTimeM			:= _aRet[6]
	nTTimeA			:= _aRet[7]
	_cData			:= DtoS(_aRet[8])

	cCobM			:= cValToChar(nDDCober + nTTimeM)	// Dias de Cobertura + Transit Time (Maritimo)
	cCobA			:= cValToChar(nDDCober + nTTimeA)	// Dias de Cobertura + Transit Time (Aereo)
	_nDias			:= cValToChar(DiaUtil(_aRet[8]))	// Calculo dos dias uteis

	If !Empty(cAliasSai) .And. Select((cAliasSai)) <> 0

		(cAliasSai)->(DbCloseArea())
		Ferase(cAliasSai+GetDBExtension())

	Endif

    aCampos := {}
	// Campos utilizados na consulta e no Browse
	//			   {Alias, Campo		, Tipo , Titulo		 					, Tamanho , Decimal , Pict 				   , Browse}
    Aadd( aCampos, {"SD2", "D2_COD"  	, "C"  , "Produto"	 					, 23	  , 0		, "@!" 				   , .T.	})	// Cod Produto
    Aadd( aCampos, {"SB1", "B1_DESC"  	, "C"  , "Descricao" 					, 60	  , 0		, "@!" 				   , .T.	})	// Descri Produto
    Aadd( aCampos, {"SB1", "B1_TIPO"  	, "C"  , "Tipo"		 					, 2	   	  , 0		, "@!" 				   , .T.	})	// Tipo Produto
	Aadd( aCampos, {"SB1", "B1_GRUPO"	, "C"  , "Grupo"	 					, 4	   	  , 0		, "@!" 				   , .T.	})	// Grupo
	Aadd( aCampos, {"SZO", "ZO_MARCA"	, "C"  , "Marca"	 					, 3	   	  , 0		,					   , .T. 	})	// Marca
	Aadd( aCampos, {"SZO", "ZO_CURVQTD"	, "C"  , "Curva"	 					, 1	   	  , 0		,					   , .T.	})	// Curva
    Aadd( aCampos, {"SB1", "B1_UM"   	, "C"  , "Unidade"	 					, 2	   	  , 0		,					   , .T. 	})	// Unidade de Medida
    Aadd( aCampos, { ""	 , "QTD_ATUAL"  , "N"  , "Qtd. Atual"					, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Quantidade Atual
	Aadd( aCampos, { ""	 , "MEDIA_DIA"  , "N"  , "Media Venda Diaria"			, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Media Diaria
	Aadd( aCampos, { ""	 , "DEMANDAM"	, "N"  , "Demanda Maritima no Periodo"	, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Demanda Maritimo
	Aadd( aCampos, { ""	 , "DEMANDAA"	, "N"  , "Demanda Aereo no Periodo"		, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Demanda Aereo
	Aadd( aCampos, { ""	 , "PEDCOM"		, "N"  , "Em Pedido de Compras"			, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Pedido de Compras
	Aadd( aCampos, { ""	 , "PEDVEN"		, "N"  , "Qtd. B.O. de Venda"			, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Pedido de Vendas
	Aadd( aCampos, { ""  , "SUGESMAR"	, "N"  , "Sugestao de Compra Maritimo"	, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Sugestao Maritimo
	Aadd( aCampos, { ""  , "SUGESAER"	, "N"  , "Sugestao de Compra Aereo"		, 13	  , 3		, "@E 999,999,999.999" , .T. 	})	// Sugestao Aereo
	//aAdd( aCampos, {"SB1", "RECNO"     	, "N"  , "Recno"     	, 10	  , 0		, "@!"				   , .F. 	})	// Recno

	aBrow	:= {}	// Apresenta no Browse
    aStru	:= {}	// Estrutura do Banco

    For nPos := 1 To Len(aCampos)

		If aCampos[nPos,Len(aCampos[nPos])]		//Valida se a coluna irá para o Browse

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

    oTable := FWTemporaryTable():New()
    oTable:SetFields(aStru)
    oTable:Create()
    cAliasSai := oTable:GetAlias()

    cTable := oTable:GetRealName()

	// Carrega campos da tabela temporaria
    cQrySai := "INSERT INTO "+cTable+"	"															+ (Chr(13)+Chr(10))
    cQrySai += "("
    For nPos := 01 To Len(aStru)

        cQrySai += aStru[nPos,1]

		If nPos < Len(aStru)

			cQrySai += ", "

		EndIf

    NEXT nPos
	//    cQrySai += "D_E_L_E_T_, R_E_C_N_O_ "  
    cQrySai += ") "																												+ CRLF
    // Consulta única para buscar a sugestão de compras
    cQrySai += "SELECT "																										+ CRLF
    cQrySai += "	SD2.D2_COD, SB1.B1_DESC, SB1.B1_TIPO, SB1.B1_GRUPO, SZO.ZO_MARCA, "											+ CRLF
	cQrySai += "	SZO.ZO_CURVQTD, SB1.B1_UM, "																				+ CRLF
	// Sub select para a quantidade atual
	cQrySai += "	(SELECT SUM(B2_QATU) "																						+ CRLF
    cQrySai += "		FROM " + RetSqlName('SB2') + " SB2 "																	+ CRLF
    cQrySai += "		WHERE SB2.D_E_L_E_T_ = ' ' " 																			+ CRLF
	cQrySai += "		AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "														+ CRLF
    cQrySai += "		AND SB2.B2_COD = SD2.D2_COD) "																			+ CRLF
	cQrySai += " 		AS QTD_ATUAL, "																							+ CRLF
	// Sub select para a Media Diaria
	cQrySai += "	ROUND(NVL(SUM(SD2.D2_QUANT), 0) / TO_NUMBER('"+_nDias+"'), 3) "												+ CRLF
	cQrySai += "		AS MEDIA_DIA, "																							+ CRLF

	// Sub select para a Media Mensal

	// Sub select para a Demanda (Maritimo)
	cQrySai += "	ROUND(NVL(SUM(SD2.D2_QUANT), 0) / TO_NUMBER('"+_nDias+"') * TO_NUMBER('"+cCobM+"'), 3) "					+ CRLF
	cQrySai += " 		AS DEMANDAM, "																							+ CRLF // o valor 90 refere-se aos 90 DD Cobertura
	
	// Sub select para a Demanda (Aereo)
	cQrySai += "	ROUND(NVL(SUM(SD2.D2_QUANT), 0) / TO_NUMBER('"+_nDias+"') * TO_NUMBER('"+cCobA+"'), 3) "					+ CRLF
	cQrySai += "		AS DEMANDAA, "																							+ CRLF // o valor 90 refere-se aos 90 DD Cobertura
	
	// Sub select para a quantidade em Pedido de Compras
	cQrySai += "    NVL((SELECT SUM(C7_QUANT) "																					+ CRLF
    cQrySai += " 		FROM " + RetSqlName('SC7') + " SC7 "																	+ CRLF
    cQrySai += " 		WHERE SC7.D_E_L_E_T_ = ' ' "																			+ CRLF
	cQrySai += "			AND SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "													+ CRLF
    cQrySai += "    		AND SC7.C7_QUJE = 0 "																				+ CRLF
    cQrySai += "    		AND SC7.C7_QTDACLA = 0 "																			+ CRLF
    cQrySai += "    		AND SC7.C7_CONAPRO <> 'B' "																			+ CRLF
    cQrySai += "    		AND SC7.C7_TIPO = 1 "																				+ CRLF
    cQrySai += "    		AND SC7.C7_RESIDUO = ' ' "																			+ CRLF
    cQrySai += "    		AND SC7.C7_PRODUTO = SD2.D2_COD),0) "																+ CRLF
	cQrySai += " 			AS PEDCOM, "																						+ CRLF
	// Sub select para a quantidade de B.O. -> Link com os parametros de consulta de pedidos pendentes: https://centraldeatendimento.totvs.com/hc/pt-br/articles/360025984513-Cross-Segmentos-Totvs-Backoffice-Protheus-SIGACOM-Como-filtrar-o-pedido-de-compras-para-mostrar-por-legenda-no-browser
	cQrySai += "	NVL((SELECT SUM(GREATEST(SB2.B2_QPEDVEN - SB2.B2_QATU, 0)) "												+ CRLF
    cQrySai += "		FROM " + RetSqlName('SB2') + " SB2 "																	+ CRLF
    cQrySai += "		WHERE SB2.D_E_L_E_T_ = ' ' "																			+ CRLF
	cQrySai += "			AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "													+ CRLF
    cQrySai += "			AND SB2.B2_COD = SD2.D2_COD), 0) "																	+ CRLF
	cQrySai += " 			AS PEDVEN, "																						+ CRLF
	// Sub select para a sugestão de compras (Maritimo)
	cQrySai += "	(ROUND((NVL(SUM(SD2.D2_QUANT), 0) / TO_NUMBER('"+_nDias+"')) * TO_NUMBER('"+cCobM+"'), 3)) "				+ CRLF // cCobM refere-se aos DD Cobertura + T.Time
    cQrySai += "	- (SELECT SUM(B2_QATU) "																					+ CRLF
    cQrySai += "		FROM " + RetSqlName('SB2') + " SB2 "																	+ CRLF
    cQrySai += "		WHERE SB2.D_E_L_E_T_ = ' ' "																			+ CRLF
	cQrySai += "			AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "													+ CRLF
    cQrySai += "			AND SB2.B2_COD = SD2.D2_COD) "																		+ CRLF
    cQrySai += "	- (NVL((SELECT SUM(C7_QUANT)  "																				+ CRLF
    cQrySai += "		FROM " + RetSqlName('SC7') + " SC7  "																	+ CRLF
    cQrySai += "		WHERE SC7.D_E_L_E_T_ = ' '  "																			+ CRLF
	cQrySai += "			AND SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "													+ CRLF
    cQrySai += "			AND SC7.C7_QUJE = 0  "																				+ CRLF
    cQrySai += "			AND SC7.C7_QTDACLA = 0  "																			+ CRLF
    cQrySai += "		   	AND SC7.C7_CONAPRO <> 'B'  "																		+ CRLF
    cQrySai += "		   	AND SC7.C7_TIPO = 1  "																				+ CRLF
    cQrySai += "		   	AND SC7.C7_RESIDUO = ' '  "																			+ CRLF
    cQrySai += "		   	AND SC7.C7_PRODUTO = SD2.D2_COD),0)) "																+ CRLF
	cQrySai += "    + NVL((SELECT SUM(GREATEST(SB2.B2_QPEDVEN - SB2.B2_QATU, 0)) "												+ CRLF
	cQrySai += "		FROM " + RetSqlName('SB2') + " SB2 "																	+ CRLF
	cQrySai += "		WHERE SB2.D_E_L_E_T_ = ' ' "																			+ CRLF
	cQrySai += "			AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "													+ CRLF
	cQrySai += "			AND SB2.B2_COD = SD2.D2_COD), 0) "																	+ CRLF
	cQrySai += " 			AS SUGESMAR "																						+ CRLF
    // Sub select para a sugestão de compras (Aereo)


	cQrySai += "FROM " + RetSqlName('SD2') + " SD2 "																			+ CRLF
	cQrySai += "	JOIN " + RetSqlName('SB1') + " SB1 "																		+ CRLF
	cQrySai += "		ON SB1.D_E_L_E_T_ = ' ' "																				+ CRLF
	cQrySai += "		AND SB1.B1_FILIAL = '" + FwXFilial("SB1") + "' "														+ CRLF
	cQrySai += "		AND SB1.B1_COD = SD2.D2_COD "																			+ CRLF
	// Se tiver o grupo preenchido no parametro
	If !Empty(_cGrupo)
		cQrySai += " 		AND SB1.B1_GRUPO = '" + _cGrupo + "' "																+ CRLF
	EndIf
	cQrySai += " 	JOIN " + RetSqlName('SZO') + " SZO "																		+ CRLF 
	cQrySai += "		ON SZO.D_E_L_E_T_ = ' ' "																				+ CRLF
	cQrySai += "		AND SZO.ZO_FILIAL = '" + FwXFilial("SZO") + "' "														+ CRLF
	cQrySai += "		AND SZO.ZO_COD = SD2.D2_COD "																			+ CRLF
	// Se tiver a marca preenchida no parametro
	If !Empty(_cMarca)
		cQrySai += "		AND SZO.ZO_MARCA = '" + _cMarca + "' "																+ CRLF
	EndIf
    cQrySai += "WHERE SD2.D_E_L_E_T_ = ' ' "																					+ CRLF
    cQrySai += "	AND SD2.D2_FILIAL = '" + FwXFilial("SD2") + "' "															+ CRLF
    cQrySai += "	AND SD2.D2_EMISSAO >= '" + _cData + "' "																	+ CRLF
	// Se tiver o produto de e o produto ate preenchido no parametro
	If (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe <> _cCodProdAte)
		cQrySai += "	AND SD2.D2_COD BETWEEN '" + _cCodProdDe + "' AND '" + _cCodProdAte + "' "								+ CRLF
	ElseIf (!Empty(_cCodProdDe) .AND. !Empty(_cCodProdAte)) .AND. (_cCodProdDe == _cCodProdAte)
		cQrySai += "	AND SD2.D2_COD = '" + _cCodProdDe + "' "																+ CRLF
	EndIf
	cQrySai += "GROUP BY SD2.D2_COD, SB1.B1_DESC, SB1.B1_TIPO, SB1.B1_GRUPO, "													+ CRLF
	cQrySai += "         SZO.ZO_MARCA, SZO.ZO_CURVQTD, SB1.B1_UM "																+ CRLF
	// Condicao HAVING para sugerir somente produtos que tenham a sugestao maior ou igual a 1
	cQrySai += "HAVING ((ROUND((NVL(SUM(SD2.D2_QUANT), 0) / TO_NUMBER('" + _nDias + "')) * TO_NUMBER('"+cCobM+"'), 3)) "		+ CRLF // cCobertura refere-se aos DD Cobertura + T.Time
	cQrySai += "        - (SELECT SUM(B2_QATU) "																				+ CRLF
	cQrySai += "           FROM " + RetSqlName('SB2') + " SB2 "																	+ CRLF
	cQrySai += "           WHERE SB2.D_E_L_E_T_ = ' ' "																			+ CRLF
	cQrySai += "			 AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "													+ CRLF
	cQrySai += "             AND SB2.B2_COD = SD2.D2_COD) "																		+ CRLF
	cQrySai += "        - (NVL((SELECT SUM(C7_QUANT) "																			+ CRLF
    cQrySai += "            FROM " + RetSqlName('SC7') + " SC7 "																+ CRLF
    cQrySai += "            WHERE SC7.D_E_L_E_T_ = ' ' "																		+ CRLF
	cQrySai += "			  AND SC7.C7_FILIAL = '" + FwXFilial("SC7") + "' "													+ CRLF
    cQrySai += "              AND SC7.C7_QUJE = 0 "																				+ CRLF
    cQrySai += "              AND SC7.C7_QTDACLA = 0 "																			+ CRLF
    cQrySai += "              AND SC7.C7_CONAPRO <> 'B' "																		+ CRLF
    cQrySai += "              AND SC7.C7_TIPO = 1 "																				+ CRLF
    cQrySai += "              AND SC7.C7_RESIDUO = ' ' "																		+ CRLF
    cQrySai += "              AND SC7.C7_PRODUTO = SD2.D2_COD), 0)) "															+ CRLF
	cQrySai += "        + NVL((SELECT SUM(GREATEST(SB2.B2_QPEDVEN - SB2.B2_QATU, 0)) "											+ CRLF
	cQrySai += "			FROM " + RetSqlName('SB2') + " SB2 "																+ CRLF
	cQrySai += "			WHERE SB2.D_E_L_E_T_ = ' ' "																		+ CRLF
	cQrySai += "				AND SB2.B2_FILIAL = '" + FwXFilial("SB2") + "' "												+ CRLF
	cQrySai += "				AND SB2.B2_COD = SD2.D2_COD), 0) "																+ CRLF
	cQrySai += "    ) >= 1 "																									+ CRLF


	cQrySai += "ORDER BY SUGESTAO DESC "																						+ CRLF

    //cQrySai := ChangeQuery(cQrySai)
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

/*{Protheus.doc} Function DiaUtil
Retorna a quantidade de dias úteis entre duas datas
@type Function
@author Victor Gisoldi Matos
@since 13/12/2022
@obs 
	DateWorkDay
        + Data inicial
        + Data final
        + Se irá considerar sábados (.T.) ou não (.F.)
        + Se irá considerar domingos (.T.) ou não (.F.)
        + Se irá considerar feriados (.T.) ou não (.F.) - conforme a tabela 63 da SX5
    Retorno
        + Retorna a quantidade de dias úteis
*/ 

Static Function DiaUtil(dDataIni)

Local aAreaDias		:= FWGetArea()
Local dDataAtual	:= Date()
Local nDiasUteis	:= 0
 
//Busca quantos dias úteis há no intervalo
nDiasUteis	:= DateWorkDay(dDataIni, dDataAtual)

FWRestArea(aAreaDias)

Return nDiasUteis


// INCLUIR VENDAS MES A MES
// SUGESTAO AEREO = 30 DIAS DE ESTOQUE + 45 DIAS DE TRANSITO + BO VENDA + DEMANDA DE VENDA (MEDIA DIARIA * 30)
// INCLUIR SUGESTÃO AEREO

// INCLUIR CÓDIGO SIMILIAR (ATUALIZAÇÃO DO CÓDIGO DE PRODUTO) -- ITENS RELACIONADOS - CADASTRO DE PRODUTO
// CALCULAR A DEMANDA UNIFICANDO OS CÓDIGOS SIMILARES
