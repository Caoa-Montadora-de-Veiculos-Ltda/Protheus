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

Local cTitulo := "Montar Lote - Floor Plan"
Local cGrpMot := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local nPos    := 0

Static aBrow     := {}
Static cAliasTmp := ""
Static oBrowse   := FWMBrowse():New()

Begin Sequence

	If !(FwxFilial("ZB1") $ cGrpMot) // Verifica se o grupo de motivo é referente a Anápolis

		FWAlertWarning("Filial não autorizada para essa rotina","ZFATF038")
		Break
		
	EndIf

	// Executa montagem da tela de lotes e tabela temporária
	If !TempLote( )

		Break // Sai do processamento caso usuario cancele ou haja erro

	Else

		// Seleciona a Area de trabalho da tabela temporaria
		DbSelectArea(cAliasTmp)

		// Configuracoes do browse principal
		oBrowse:SetAlias(cAliasTmp)
		oBrowse:SetDescription(cTitulo)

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
			oBrowse:SetColumns({oColumn})

		Next

		// Configuracoes adicionais do browse
		oBrowse:DisableDetails()
		oBrowse:SetAmbiente(.F.)
		oBrowse:SetWalkThru(.F.)
		oBrowse:ForceQuitButton()    

		// Botao para processar
		oBrowse:AddButton( "Selecionar Notas Fiscais"   , { || FwMsgRun( , { | _oSay | U_SelNotas( @_oSay) } , "Localizando Notas Fiscais" , "Aguarde..." ) } , , , , .F. , 2 )
		oBrowse:AddButton( "Fechar"                     , { || MsAguarde( { || CloseBrowse() } , 'Encerrando...' ) } , , 2 , , .F. )

		oBrowse:Refresh(.T.)	// Executa a atualizacao das informacoes no Browse. //.T. -> Indica que deve ser posicionado no primeiro registro do browse
		oBrowse:Activate() 		// Exibe o browse
		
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
Static Function TempLote( )

Local lErro   := .T.
Local aStru   := {}
Local aCampos := {}
Local cQryTmp := ""
Local cTable  := ""
Local oTable  := Nil
Local nPos    := 0

// Implementação da função
Begin Sequence

	If !Empty(cAliasTmp) .And. Select((cAliasTmp)) <> 0

		(cAliasTmp)->(DbCloseArea())
		Ferase(cAliasTmp+GetDBExtension())

	Endif

    aCampos := {}

	// Campos utilizados na consulta e no Browse
	//			   { Alias	, Campo         , Tipo					  , Titulo          , Tamanho	              , Decimal		            , Pict                   , Browse	}
    Aadd( aCampos, { ""	    , "ZB1_FILIAL"  , TamSX3("ZB1_FILIAL")[3] , "Filial"        , TamSX3("ZB1_FILIAL")[1] , TamSX3("ZB1_FILIAL")[2]	, "@!" 				   	 , .T.      })	// [01] Cod Produto
	Aadd( aCampos, { ""	    , "ZB1_DOC"     , TamSX3("ZB1_DOC")[3]    , "Doc"	        , TamSX3("ZB1_DOC")[1]	  , TamSX3("ZB1_DOC")[2]	, 						 , .T.      })	// [02] Quantidade Saida
	Aadd( aCampos, { ""	    , "ZB1_SERIE"   , TamSX3("ZB1_SERIE")[3]  , "Serie"         , TamSX3("ZB1_SERIE")[1]  , TamSX3("ZB1_SERIE")[2]	, 						 , .T.      })	// [03] Media Diaria
	Aadd( aCampos, { ""	    , "ZB1_CLIENT"  , TamSX3("ZB1_CLIENT")[3] , "Cliente"       , TamSX3("ZB1_CLIENT")[1] , TamSX3("ZB1_CLIENT")[2]	, 						 , .T.      })	// [04] Demanda Maritimo
	Aadd( aCampos, { ""	    , "ZB1_LOJA"    , TamSX3("ZB1_LOJA")[3]   , "Loja"          , TamSX3("ZB1_LOJA")[1]	  , TamSX3("ZB1_LOJA")[2]	, 						 , .T.      })	// [05] Demanda Aereo
	Aadd( aCampos, { ""	    , "ZB1_CHVNFE"  , TamSX3("ZB1_CHVNFE")[3] , "Chave da Nota" , TamSX3("ZB1_CHVNFE")[1] , TamSX3("ZB1_CHVNFE")[2]	, 						 , .T.      })	// [06] Compra em Transporte
	Aadd( aCampos, { ""	    , "ZB1_EMISSA"  , TamSX3("ZB1_EMISSA")[3] , "Emissao"       , TamSX3("ZB1_EMISSA")[1] , TamSX3("ZB1_EMISSA")[2]	, 						 , .T.      })	// [07] Pedido de Compras
    Aadd( aCampos, { ""	    , "ZB1_CHASSI"  , TamSX3("ZB1_CHASSI")[3] , "Chassi"        , TamSX3("ZB1_CHASSI")[1] , TamSX3("ZB1_CHASSI")[2]	,					   	 , .T.      })	// [08] Unidade de Medida
    Aadd( aCampos, { ""	    , "F2_VALBRUT"  , TamSX3("F2_VALBRUT")[3] , "Valor Bruto"   , TamSX3("F2_VALBRUT")[1] , TamSX3("F2_VALBRUT")[2]	, "@E 999,999,999.99"	 , .T.      })	// [09] Valor Bruto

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
	oBrowse:SetAlias(cAliasTmp)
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
    //cQryTmp += "LEFT JOIN " + RetSqlName('SB1') + " SB1 "               + CRLF
    //cQryTmp += "    ON SB1.B1_FILIAL = '" + FwXFilial("SB1") + "' "     + CRLF
    //cQryTmp += "    AND SB1.B1_COD = SD2.D2_COD "                       + CRLF
    //cQryTmp += "    AND SB1.D_E_L_E_T_ = ' ' "                          + CRLF
    //cQryTmp += "LEFT JOIN " + RetSqlName('SA1') + " SA1 "               + CRLF
    //cQryTmp += "    ON SA1.A1_FILIAL = '" + FwXFilial("SA1") + "' "     + CRLF
    //cQryTmp += "    AND SA1.A1_COD = SF2.F2_CLIENTE "                   + CRLF
    //cQryTmp += "    AND SA1.A1_LOJA = SF2.F2_LOJA "                     + CRLF
    //cQryTmp += "    AND SA1.D_E_L_E_T_ = ' ' "                          + CRLF
    //cQryTmp += "LEFT JOIN " + RetSqlName('VV1') + " VV1 "               + CRLF
    //cQryTmp += "    ON VV1.VV1_FILIAL = '" + FwXFilial("VV1") + "' "    + CRLF
    //cQryTmp += "    AND VV1.VV1_CHASSI = SD2.D2_NUMSERI "               + CRLF
    //cQryTmp += "    AND VV1.D_E_L_E_T_ = ' ' "                          + CRLF
    //cQryTmp += "LEFT JOIN " + RetSqlName('VE1') + " VE1 "               + CRLF
    //cQryTmp += "    ON VE1.VE1_FILIAL = '" + FwXFilial("VE1") + "' "    + CRLF
    //cQryTmp += "    AND VE1.VE1_CODMAR = VV1.VV1_CODMAR "               + CRLF
    //cQryTmp += "    AND VE1.D_E_L_E_T_ = ' ' "                          + CRLF
    cQryTmp += "WHERE SF2.F2_FILIAL = '" + FwXFilial("SF2") + "' "      + CRLF
    cQryTmp += "    AND SF2.F2_XFLOORP NOT IN (' ', 'X', 'R', 'A')"     + CRLF // X= Integrado, R= Recusado, A= Aprovado
    // CRIAR CAMPO DE MARKBROWSE
    //cQryTmp += "    AND SD2.D2_DOC = '" + %Exp:cDoc% + "' "             + CRLF
    //cQryTmp += "    AND SD2.D2_SERIE = '" + %Exp:cSerie% + "' "         + CRLF
    //cQryTmp += "    AND SD2.D2_CLIENTE = '" + %Exp:cCliente% + "' "     + CRLF
    //cQryTmp += "    AND SD2.D2_LOJA = '" + %Exp:cLoja% + "' "           + CRLF
    cQryTmp += "    AND SF2.D_E_L_E_T_ = ' ' "                          + CRLF

    nStatus := TCSqlExec(cQryTmp)

    If (nStatus < 0)

        MsgStop("TCSQLError() " + TCSQLError(), "Registros Cabecalho")
        Break    

    Endif

    (cAliasTmp)->(DbGoTop())

	If (cAliasTmp)->(Eof())

		MSGINFO("nao existem produtos para Sugerir Compras, com os parametros informados", "Atencao")
		Break

	EndIf

End Sequence

Return lErro
